"""Модель движения зоны в мини-игре Fisch (для тренажёра Reelwise).

dv/dt = (нажатие, отправленное lag мс назад ? +a_on : -a_off) - k*v;  у стенки — отскок с долей rest.
Единицы: px, мс; a_on/a_off в px/с², k в 1/с (как в настройках Reelwise).
"""
from dataclasses import dataclass


@dataclass
class Phys:
    lag: float = 60.0       # мс: через сколько игра видит нажатие
    a_on: float = 650.0     # px/с²: разгон вправо при зажатой ЛКМ
    a_off: float = 650.0    # px/с²: разгон влево, когда ЛКМ отпущена
    k: float = 0.0          # 1/с: трение
    rest: float = 0.5       # доля скорости после удара о стенку


def step(c, v, pressed, dt, p: Phys, lo=-1e9, hi=1e9, sub=2.0):
    """Сдвинуть центр зоны c (px) со скоростью v (px/мс) на dt мс; pressed — что игра применяет сейчас."""
    a = (p.a_on if pressed else -p.a_off) / 1e6
    k = p.k / 1000
    t = 0.0
    while t < dt:
        d = min(sub, dt - t)
        acc = a - k * v
        c += v * d + 0.5 * acc * d * d
        v += acc * d
        if c < lo:
            c, v = lo + (lo - c) * p.rest, -v * p.rest if v < 0 else v
        elif c > hi:
            c, v = hi - (c - hi) * p.rest, -v * p.rest if v > 0 else v
        t += d
    return c, v
