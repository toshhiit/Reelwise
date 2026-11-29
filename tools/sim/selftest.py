"""Самопроверка тренажёра: делаем искусственный reel_log.csv с калибровочными рыбами по ИЗВЕСТНОЙ физике
(случайные нажатия, целые пиксели, кадры 15–31 мс) и смотрим, восстановит ли fit_calib.py эту физику."""
import os
import sys
import tempfile

import numpy as np

from physics import Phys, step
import fit_calib
from reellog import load

TRUE = Phys(lag=80, a_on=700, a_off=550, k=1, rest=0.5)
rng = np.random.default_rng(7)
lines = []
for n in range(3):
    lines.append(f"# рыба 01:0{n}:00 калибровка")
    lines.append("t_ms,fish,zone_l,zone_r,predicted,note_x,note_eta,target,pred_center,press,resonance,zone_start_w,note_judged")
    c, v, half, now = 960.0, 0.0, 170.0, 0.0
    hist, p, switch = [], 0, 0.0
    while now < 4000:
        if now < 3000 and now >= switch:
            p, switch = 1 - p, now + rng.uniform(40, 260)
        hist.append((now, p))
        lines.append(f"{now:.0f},960,{round(c - half)},{round(c + half)},0,,,0,0,{p},0,0,")
        dt = float(rng.choice((15, 16, 16, 31)))
        tt = now
        while tt < now + dt:
            seen = [q for ts, q in hist if ts <= tt - TRUE.lag]
            c, v = step(c, v, bool(seen[-1]) if seen else False, 2.0, TRUE, 572 + half, 1347 - half)
            tt += 2.0
        now += dt
path = os.path.join(tempfile.gettempdir(), "reelwise_selftest_log.csv")
open(path, "w", encoding="utf-8").write("\n".join(lines) + "\n")
fishes = load(path, calib=True)
segs = fit_calib.segments(fishes)
segs = segs[::max(1, len(segs) // 150)]
p, m, md = fit_calib.fit(segs)
print("задано:     ", TRUE)
print("восстановлено:", p, f"(ошибка {m:.1f} px)")
ok = abs(p.lag - TRUE.lag) <= 20 and abs(p.a_on - TRUE.a_on) / TRUE.a_on < 0.3 and abs(p.a_off - TRUE.a_off) / TRUE.a_off < 0.3
print("САМОПРОВЕРКА:", "OK" if ok else "НЕ СОШЛОСЬ")
sys.exit(0 if ok else 1)
