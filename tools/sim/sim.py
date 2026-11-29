"""Тренажёр Reelwise: регулятор подсечки (копия логики Reel() из Reelwise.ahk) против модели игры
на настоящих траекториях рыб из reel_log.csv. Рыба в Fisch движется сама, от зоны не зависит, поэтому
её записанный путь можно переиграть с любым регулятором.

Запуск:  python sim.py путь\\к\\reel_log.csv [рыб=300]
Физика — phys.json (из fit_calib.py), иначе предположения макроса (60 мс, ±650 px/с²).
Сравнивает регулятор без учёта стенок (до 2.2) и со стенками (2.2): % времени рыба в зоне.
"""
import json
import os
import sys

import numpy as np

from physics import Phys, step
from reellog import load

# настройки регулятора как в settings.ini по умолчанию
GAME_LAG, BAR_ACCEL, FRAME_MS = 60.0, 650.0, 17.0
STIFF, DAMP = 8.0, 3.0
CENTER_PULL, CENTER_MAX, CENTER_DEAD = 0.3, 40.0, 100.0
WALL_REST = 0.5


class Controller:
    def __init__(self, bx, bw, walls):
        self.bx, self.bw = bx, bw
        self.kp, self.kd, self.ki = STIFF * 0.5, DAMP * 0.4, 0.0001
        self.hold_bias = 0.5
        self.bv = self.fv = 0.0
        self.last = None
        self.acc = 0.0
        self.hist = []                     # (t, press)
        self.walls = walls                 # (L, R) экранные или None

    def frame(self, now, fx, zl, zr):
        c, half = (zl + zr) / 2, max((zr - zl) / 2, 8)
        if self.last:
            lt, lc, lf = self.last
            dt = max(now - lt, 1)
            self.bv = 0.55 * self.bv + 0.45 * (c - lc) / dt
            self.fv = 0.55 * self.fv + 0.45 * (fx - lf) / dt
        self.last = (now, c, fx)
        lo, hi = -1e9, 1e9
        if self.walls:
            lo, hi = self.walls[0] + half, self.walls[1] - half
            if (self.bv < 0 and c <= lo + 2) or (self.bv > 0 and c >= hi - 2):
                self.bv = 0
        vv, px, tt, k = self.bv * 1000, c, 0.0, 0
        pend = [p for t, p in self.hist if t > now - GAME_LAG]
        last_p = self.hist[-1][1] if self.hist else 0
        while tt < GAME_LAG:
            aa = BAR_ACCEL if (pend[k] if k < len(pend) else last_p) else -BAR_ACCEL
            d = min(FRAME_MS, GAME_LAG - tt) / 1000
            px += vv * d + 0.5 * aa * d * d
            vv += aa * d
            if px < lo and vv < 0:
                px, vv = lo + (lo - px) * WALL_REST, -vv * WALL_REST
            elif px > hi and vv > 0:
                px, vv = hi - (px - hi) * WALL_REST, -vv * WALL_REST
            tt += FRAME_MS
            k += 1
        dc = (self.bx + self.bw / 2) - fx
        off = 0.0
        if abs(dc) > CENTER_DEAD:
            off = max(-CENTER_MAX, min(CENTER_MAX, CENTER_PULL * (abs(dc) - CENTER_DEAD) * (1 if dc > 0 else -1)))
        tgt, tv = fx + off + self.fv * GAME_LAG, self.fv
        if hi - lo > 8:
            t2 = max(lo + 3, min(hi - 3, tgt))
            if t2 != tgt:
                tgt, tv = t2, 0.0
        e = (tgt - px) / half
        ed = (tv * 1000 - vv) / half
        raw = (fx - c) / half
        if abs(raw) < 0.6:
            self.hold_bias = max(0.35, min(0.65, self.hold_bias + self.ki * raw * FRAME_MS))
        duty = max(0.0, min(1.0, self.hold_bias + (self.kp * e + self.kd * ed) / 2))
        self.acc += duty
        press = self.acc >= 0.5
        if press:
            self.acc -= 1
        self.hist.append((now, press))
        self.hist = self.hist[-40:]
        return press


def run_fish(f, phys, walls_known, true_walls, rng):
    """Переиграть одну рыбу: путь рыбы из записи, зона — по модели. -> доля кадров, где рыба в зоне."""
    t, fish = f["t"], f["fish"]
    ok = ~np.isnan(fish)
    if ok.sum() < 30:
        return None
    tf, xf = t[ok], fish[ok]
    w = float(np.median((f["zr"] - f["zl"])[ok]))
    L, R = true_walls
    half = w / 2
    c, v = float(f["zl"][ok][0] + f["zr"][ok][0]) / 2, 0.0
    ctl = Controller(bx=L - 15, bw=(R - L) + 31, walls=(L, R) if walls_known else None)
    applied = []                                    # (t, press) — что отправлено
    j = -1                                          # последнее нажатие, которое игра уже «увидела»
    now, inside, n = tf[0], 0, 0
    while now < tf[-1]:
        fx = float(np.interp(now, tf, xf))
        zl, zr = round(c - half), round(c + half)   # макрос видит целые пиксели
        press = ctl.frame(now, fx, zl, zr)
        applied.append((now, press))
        n += 1
        inside += zl <= fx <= zr
        dt = float(rng.choice((15.0, 16.0, 16.0, 31.0)))   # как в записях: кадры по 15–31 мс
        # игра применяет нажатия с задержкой phys.lag
        t_end, tt = now + dt, now
        while tt < t_end:
            while j + 1 < len(applied) and applied[j + 1][0] <= tt - phys.lag:
                j += 1
            c, v = step(c, v, applied[j][1] if j >= 0 else False, min(4.0, t_end - tt), phys, L + half, R - half)
            tt += 4.0
        now = t_end
    return inside / max(n, 1)


if __name__ == "__main__":
    path = sys.argv[1]
    nfish = int(sys.argv[2]) if len(sys.argv) > 2 else 300
    pj = os.path.join(os.path.dirname(os.path.abspath(__file__)), "phys.json")
    phys = Phys(**json.load(open(pj))) if os.path.exists(pj) else Phys()
    src = "(из phys.json)" if os.path.exists(pj) else "(предположения макроса — нужна калибровка F10)"
    if os.environ.get("PHYS"):                      # для опытов: PHYS="lag,a_on,a_off,k"
        lag, a_on, a_off, k = (float(x) for x in os.environ["PHYS"].split(","))
        phys, src = Phys(lag, a_on, a_off, k), "(задано PHYS)"
    print("физика:", phys, src)
    fishes = load(path, last=nfish, calib=False)
    # стенки — самые частые крайние положения зоны (зона у стенки часто стоит, а до стенки доходит не в каждой рыбе)
    vals_l = np.round([f["zl"].min() for f in fishes]).astype(int)
    vals_r = np.round([f["zr"].max() for f in fishes]).astype(int)
    L = float(np.bincount(vals_l - vals_l.min()).argmax() + vals_l.min())
    R = float(np.bincount(vals_r - vals_r.min()).argmax() + vals_r.min())
    fishes = [f for f in fishes if f["zl"].min() >= L - 3 and f["zr"].max() <= R + 3]   # та же дорожка
    # рыбы, где макрос вживую почти не видел рыбу в зоне (< 20%), — это сбой зрения (напр. 29.11 14:26–14:34:
    # «рыба» стоит на краю дорожки), а не регулятора; их путь рыбы недостоверен
    n0 = len(fishes)
    fishes = [f for f in fishes if np.nanmean(np.where(np.isnan(f["fish"]), np.nan,
                                                         (f["fish"] >= f["zl"]) & (f["fish"] <= f["zr"]))) >= 0.2]
    if n0 - len(fishes):
        print(f"пропущено {n0 - len(fishes)} рыб со сбоем зрения (вживую рыба в зоне < 20%)")
    print(f"рыб: {len(fishes)}, стенки дорожки ≈ {L:.0f}…{R:.0f}")
    for walls in (False, True):
        rng = np.random.default_rng(1)
        res = [r for r in (run_fish(f, phys, walls, (L, R), rng) for f in fishes) if r is not None]
        res = np.array(res)
        near = []
        print(("со стенками (2.2)" if walls else "без стенок (до 2.2)")
              + f": рыба в зоне в среднем {100 * res.mean():.1f}% · рыб с < 50%: {(res < .5).sum()} из {len(res)}")
