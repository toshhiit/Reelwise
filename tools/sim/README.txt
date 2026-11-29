Тренажёр Reelwise (Python 3, numpy)

1. В игре нажми F10 в Reelwise перед рыбалкой — у 3 рыб первые 3 с будут случайные нажатия.
2. python fit_calib.py "%LOCALAPPDATA%\Programs\Reelwise\reel_log.csv"
   -> задержка игры, разгон, трение зоны; сохраняет phys.json.
3. python sim.py "%LOCALAPPDATA%\Programs\Reelwise\reel_log.csv" 300
   -> регулятор (копия Reel() из Reelwise.ahk) на настоящих путях рыб: % времени рыба в зоне,
      без учёта стенок и со стенками. Меняешь регулятор — меняешь класс Controller в sim.py.
selftest.py — проверка, что fit_calib восстанавливает заранее заданную физику.

Ограничение: без калибровки (phys.json) физика = предположения макроса, и тренажёр слишком
оптимистичен (~99,9% на рыбе, в игре 95–100%).
