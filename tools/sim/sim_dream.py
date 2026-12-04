"""Тренажёр Dreambreaker: после 40% прогресса игра инвертирует нажатия (ЛКМ ведёт зону влево).
Регулятор — Controller из sim.py + детектор инверсии (копия InvSense из Reelwise.ahk).

Запуск:  python sim_dream.py путь\\к\\reel_log.csv [рыб=300]
Печатает: % на рыбе без детектора / с детектором на Dreambreaker и ложные срабатывания
детектора на обычной удочке.
"""
import math
import sys

import numpy as np

from physics import Phys, step
from reellog import load
from sim import Controller

STEP, TAU, THR, MINW, CLIP, SKIP, LAG = 100.0, 1500.0, -0.6, 30.0, 25.0, 600.0, 60.0


class InvSense:
    """Зона едет против того, что макрос думает, что нажал → инверсия. Сам и обратно."""

    def __init__(self, t0):
        self.t0, self.h, self.E, self.N, self.inv, self.last, self.flips = t0, [], 0.0, 0.0, False, None, []

    def c_at(self, t):
        for tt, c in reversed(self.h):
            if tt <= t:
                return c if t - tt < 40 else None
        return None

    def frame(self, now, c, near_wall, cmd_hist):
        """c — центр зоны (None, если не видна); cmd_hist — [(t, физическая ЛКМ)]. -> inv
        Ожидаемое направление старого нажатия считаем по ТЕКУЩЕЙ догадке inv: иначе сразу после
        переключения окно из нажатий «до» снова голосует против, и детектор дёргается туда-обратно"""
        self.h.append((now, None if (c is None or near_wall) else c))
        self.h = [x for x in self.h if x[0] >= now - 2 * STEP - 60]
        if now - self.t0 < SKIP:
            return self.inv
        c2, c1, c0 = self.c_at(now), self.c_at(now - STEP), self.c_at(now - 2 * STEP)
        if None in (c2, c1, c0) or abs(c2 - c1) > 120 or abs(c1 - c0) > 120:
            return self.inv
        a = max(-CLIP, min(CLIP, c2 - 2 * c1 + c0))
        # доля «вправо» среди логических нажатий, которые игра применяла в этом окне
        n = on = 0
        for t, p in cmd_hist:
            if now - 2 * STEP - LAG <= t < now - LAG:
                n += 1
                on += p != self.inv
        if not n:
            return self.inv
        u = 2 * on / n - 1
        dt = now - self.last if self.last is not None else 17.0
        self.last = now
        k = math.exp(-dt / TAU)
        self.E, self.N = self.E * k + u * a, self.N * k + abs(u * a)
        if self.N > MINW and self.E / self.N < THR:
            self.inv, self.E, self.N = not self.inv, 0.0, 0.0
            self.flips.append(now)
        return self.inv


def run(f, phys, walls, rng, dream, detect, trace=None):
    """trace — список: (t, центр зоны или None, физическая ЛКМ, переключился ли детектор) по кадрам"""
    t, fish = f["t"], f["fish"]
    ok = ~np.isnan(fish)
    if ok.sum() < 30:
        return None
    tf, xf = t[ok], fish[ok]
    w = float(np.median((f["zr"] - f["zl"])[ok]))
    L, R = walls
    half = w / 2
    c, v = float(f["zl"][ok][0] + f["zr"][ok][0]) / 2, 0.0
    ctl = Controller(bx=L - 15, bw=(R - L) + 31, walls=(L, R))
    det = InvSense(tf[0])
    t_inv = tf[0] + 0.4 * (tf[-1] - tf[0])          # «40% прогресса» ≈ 40% времени рыбы
    applied, j = [], -1
    now, inside, n, inv = tf[0], 0, 0, False
    full_hist = []
    while now < tf[-1]:
        fx = float(np.interp(now, tf, xf))
        zl, zr = round(c - half), round(c + half)
        if detect:
            nf = len(det.flips)
            near = zl <= L + 6 or zr >= R - 6
            inv = det.frame(now, (zl + zr) / 2, near, full_hist)
        press = ctl.frame(now, fx, zl, zr)          # логическое: «вправо»
        full_hist.append((now, press != inv))       # физическая ЛКМ
        if trace is not None:
            trace.append((now, None if near else (zl + zr) / 2, press != inv, len(det.flips) > nf))
        full_hist = full_hist[-60:]
        applied.append((now, press != inv))
        n += 1
        inside += zl <= fx <= zr
        dt = float(rng.choice((15.0, 16.0, 16.0, 31.0)))
        t_end, tt = now + dt, now
        while tt < t_end:
            while j + 1 < len(applied) and applied[j + 1][0] <= tt - phys.lag:
                j += 1
            p = applied[j][1] if j >= 0 else False
            if dream and tt >= t_inv:
                p = not p                            # игра: после 40% ЛКМ двигает влево
            c, v = step(c, v, p, min(4.0, t_end - tt), phys, L + half, R - half)
            tt += 4.0
        now = t_end
    return inside / max(n, 1), det.flips, t_inv


if __name__ == "__main__":
    path = sys.argv[1]
    nfish = int(sys.argv[2]) if len(sys.argv) > 2 else 300
    fishes = load(path, last=nfish, calib=False)
    vals_l = np.round([f["zl"].min() for f in fishes]).astype(int)
    vals_r = np.round([f["zr"].max() for f in fishes]).astype(int)
    L = float(np.bincount(vals_l - vals_l.min()).argmax() + vals_l.min())
    R = float(np.bincount(vals_r - vals_r.min()).argmax() + vals_r.min())
    fishes = [f for f in fishes if f["zl"].min() >= L - 3 and f["zr"].max() <= R + 3]
    fishes = [f for f in fishes if f["t"][-1] - f["t"][0] >= 3000]
    phys = Phys()
    print(f"рыб: {len(fishes)}, дорожка {L:.0f}…{R:.0f}")
    for name, dream, detect in (("обычная, детектор выкл", False, False),
                                ("обычная, детектор вкл", False, True),
                                ("Dreambreaker, детектор выкл", True, False),
                                ("Dreambreaker, детектор вкл", True, True)):
        rng = np.random.default_rng(1)
        res, false_f, delays, miss = [], 0, [], 0
        for f in fishes:
            r = run(f, phys, (L, R), rng, dream, detect)
            if r is None:
                continue
            frac, flips, t_inv = r
            res.append(frac)
            if detect:
                if any(x < t_inv for x in flips):
                    false_f += 1
                if dream:
                    after = [x for x in flips if x >= t_inv]
                    if after:
                        delays.append(after[0] - t_inv)
                    else:
                        miss += 1
        res = np.array(res)
        line = f"{name}: на рыбе {100 * res.mean():.1f}% · рыб < 50%: {(res < .5).sum()} из {len(res)}"
        if detect:
            line += f" · ложных переключений до 40%: {false_f}"
        if dream and detect:
            d = sorted(delays)
            line += f" · заметил инверсию через {d[len(d) // 2]:.0f} мс (90%: {d[int(len(d) * .9)]:.0f}) · не заметил {miss}"
        print(line)
