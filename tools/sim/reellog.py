"""Чтение reel_log.csv из Reelwise: список рыб с покадровыми данными."""
import numpy as np


def load(path, last=None, normal_only=True, calib=None):
    """calib: None — все рыбы, True — только калибровочные (F10), False — без калибровочных."""
    fishes, cur, name = [], None, ""
    with open(path, encoding="utf-8-sig", errors="replace") as f:
        for line in f:
            line = line.rstrip("\n")
            if line.startswith("#"):
                if cur:
                    fishes.append((name, cur))
                cur, name = [], line[1:].strip()
                continue
            if not line or line.startswith("t_ms") or cur is None:
                continue
            p = line.split(",")
            try:
                row = (float(p[0]), float(p[1]) if p[1] else np.nan, float(p[2]), float(p[3]),
                       int(p[4] or 0), int(p[9] or 0) if len(p) > 9 else 0, 1 if (len(p) > 5 and p[5]) else 0)
            except (ValueError, IndexError):
                continue
            cur.append(row)
    if cur:
        fishes.append((name, cur))
    out = []
    for name, rows in fishes:
        a = np.array(rows, dtype=float)
        if len(a) < 60:
            continue
        if normal_only and a[:, 6].any():
            continue
        is_cal = "калибровка" in name
        if calib is not None and is_cal != calib:
            continue
        out.append(dict(name=name, calib=is_cal, t=a[:, 0], fish=a[:, 1], zl=a[:, 2], zr=a[:, 3],
                        pred=a[:, 4].astype(int), press=a[:, 5].astype(int)))
    return out[-last:] if last else out
