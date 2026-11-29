"""Подбор физики зоны по калибровочным рыбам (F10 в Reelwise: первые 3 с — случайные нажатия).

Запуск:  python fit_calib.py путь\\к\\reel_log.csv
Берёт первые 3 с каждой калибровочной рыбы, прогоняет записанные нажатия через модель на 300 мс вперёд
из каждой точки и подбирает задержку, разгон и трение с наименьшей ошибкой. Пишет phys.json рядом.
"""
import itertools
import json
import os
import sys

import numpy as np

from physics import Phys, step
from reellog import load

H = 300.0


def segments(fishes):
    segs = []
    for f in fishes:
        t, zl, zr, pd, pr = f["t"], f["zl"], f["zr"], f["pred"], f["press"]
        ok = np.flatnonzero(pd == 0)
        if len(ok) < 10:
            continue
        t_start = t[ok[0]]
        c = (zl + zr) / 2
        L, R = zl.min(), zr.max()
        for i in range(len(t)):
            if t[i] - t_start > 3000 - H or pd[i]:
                continue
            k = np.searchsorted(t, t[i] + H)
            if k >= len(t) or pd[i:k + 1].any():
                continue
            w = slice(max(i - 4, 0), k + 1)
            if zl[w].min() <= L + 3 or zr[w].max() >= R - 3:
                continue                                   # без стенок
            j = max(i - 3, 0)
            if i - j < 2:
                continue
            v0 = (c[i] - c[j]) / (t[i] - t[j])
            ce = c[k - 1] + (c[k] - c[k - 1]) * (t[i] + H - t[k - 1]) / max(t[k] - t[k - 1], 1)
            segs.append((t, pr, i, c[i], v0, ce))
    return segs


def error(segs, p: Phys):
    errs = []
    for t, pr, i, c0, v0, ce in segs:
        c, v, now = c0, v0, t[i]
        while now < t[i] + H:
            j = np.searchsorted(t, now - p.lag, side="right") - 1
            c, v = step(c, v, pr[max(j, 0)] > 0, 5.0, p)
            now += 5.0
        errs.append(abs(c - ce))
    return float(np.mean(errs)), float(np.median(errs))


def fit(segs, quick=False):
    lags = (20, 40, 60, 80, 100, 130, 160) if not quick else (40, 60, 80, 100)
    accs = (300, 450, 650, 900, 1300, 1800)
    ks = (0, 1, 3, 6)
    best = None
    for lag, a_on, a_off, k in itertools.product(lags, accs, accs, ks):
        m, md = error(segs, Phys(lag, a_on, a_off, k))
        if best is None or m < best[0]:
            best = (m, md, Phys(lag, a_on, a_off, k))
    m, md, p = best
    # уточнение вокруг лучшего
    for lag, a_on, a_off, k in itertools.product((p.lag - 10, p.lag, p.lag + 10), (p.a_on * .85, p.a_on, p.a_on * 1.15),
                                                  (p.a_off * .85, p.a_off, p.a_off * 1.15), (p.k,)):
        mm, mmd = error(segs, Phys(lag, a_on, a_off, k))
        if mm < m:
            m, md, p = mm, mmd, Phys(lag, a_on, a_off, k)
    return p, m, md


if __name__ == "__main__":
    fishes = load(sys.argv[1], calib=True)
    if not fishes:
        sys.exit("Калибровочных рыб нет: нажми F10 в Reelwise перед рыбалкой (3 рыбы), потом запусти снова.")
    segs = segments(fishes)
    segs = segs[::max(1, len(segs) // 150)]          # 150 отрезков хватает, иначе подбор идёт минуты
    print(f"калибровочных рыб: {len(fishes)}, отрезков по 300 мс: {len(segs)}")
    p, m, md = fit(segs)
    print(f"задержка {p.lag:.0f} мс · разгон вправо {p.a_on:.0f} · влево {p.a_off:.0f} px/с² · трение {p.k} 1/с"
          f" — ошибка прогноза на 300 мс: средняя {m:.1f}, медиана {md:.1f} px")
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "phys.json")
    json.dump(p.__dict__, open(out, "w"), indent=1)
    print("сохранено:", out)
