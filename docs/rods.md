# Удочки Fisch: что нужно знать макросу о мини-игре

Справочник для Reelwise: какие удочки меняют мини-игру вытягивания (reel), какие у них цвета зоны и рыбы, что появляется на экране и какие клавиши нужны. Собран 30.11.2026. Fisch часто обновляется: перед тем как полагаться на цвет, проверь его в игре через F3.

Машиночитаемая версия лежит в `data/rods_minigame.tsv`: 278 удочек из `rods.tsv` плюс 13 строк со скинами и вариантами.

## Как читать таблицу

| Колонка | Что значит |
|---|---|
| Name | Название как в `rods.tsv`. Скины и варианты записаны как `Удочка [skin X]` или `Удочка [variant X]` |
| Kind | `normal`: обычная мини-игра (цвета или ширина могут отличаться). `notes`: падающие ноты (Pinion's Aria). `drops`: падающие предметы. `dual`: две рыбы на одной полосе. `rhythm`: ритм-ввод. `charge`: шкала заряда. `other(…)`: особая механика, в скобках короткое имя |
| Control | Из `rods.tsv`, совпадает с вики, кроме Black Fairy (на вики 0.08) |
| ZoneColor / FishColor | Цвета `0xRRGGBB`, несколько через запятую. **Пусто = стандартные цвета игры** (ниже) или источника нет. Цвета не придуманы: каждый взят из конфига Solar Fishing или DeepFish |
| TrackColor | Почти везде пусто: ни один источник не даёт цвет дорожки, кроме примеров DeepFish для Tryhard (они в Notes) |
| SpecialObjects | Что ещё появляется на экране |
| Keys | Что нажимать. «Special Action» — это настраиваемая в игре клавиша особого действия: по умолчанию Shift, можно поставить Ctrl/Alt/Space/ПКМ |
| Source | `wiki` = Fischipedia; `Solar cfg` = конфиг удочки в Solar Fishing; `Solar code` = логика в SolarFishingV5.py; `DeepFish v1.2.0` = пресет или логика в DeepFish; `ReelProfiles(lead)` = подсказка из ReelProfiles.ahk, не подтверждена |
| Confidence | По правилу задачи: `high` = 2+ источника или цвет из конфига макроса; `medium` = один источник (обычно вики); `low` = только подсказка ReelProfiles или вики сама неясна. Для строк с цветами уверенность относится к цветам, для остальных к механике |

**Оговорка про `high` для цветов.** Конфиги Solar собраны пипеткой у разных людей, при неизвестном разрешении и скине. FAQ Solar прямо пишет: «The colors on the built-in configs might be wrong». Действительно независимо совпадают в двух макросах только: стандартные цвета, Astraeus Serenade, Halibut Harpoon и Remembrance (Departed). Остальные `high` — это один конфиг.

## Общие факты для макроса

* **Ширина зоны = (Control + 0.3) × ширина дорожки.** При Control 0 зона занимает 30%, при 0.7 и выше — всю дорожку, минимум около 0.5% (Control −0.295). Это формула из Module:Control Preview на вики. Энчанты, наживка и пассивки меняют Control, поэтому ширину лучше мерить, а не вычислять.
* **Стандартные цвета** (одинаковы в Solar и в DeepFish): зона `0xF1F1F1` (и `0xFFFFFF`), рыба `0x434B5B`, стрелка внутри зоны `0x848587`. Стрелку оба макроса используют как запасной ориентир, когда край зоны не виден.
* **Вики помечает 63 удочки флагом `ui = 1`** («This rod provides a custom UI to the fishing minigame»): у них своя раскраска мини-игры. Для 16 из них цвета нигде не нашлись (`custom UI … цвета не найдены` в Notes). Их надо калибровать.
* **Скины меняют цвета.** На вики 104 скина удочек с `ui = 1`, они перекрашивают мини-игру (список ниже). DeepFish прямо требует «Use the DEFAULT rod skin». Значит, определять цвета по названию удочки ненадёжно, если у игрока скин.
* **Ввод:** ЛКМ или Space ведут зону вправо, отпускание — влево. На заряжаемых удочках (charge, squeeze) удержание одновременно двигает зону, поэтому цели конфликтуют.
* **Затемнение экрана:** у Pinion's Aria и Astraeus Serenade экран темнеет во время ловли. У Dreambreaker после 40% прогресса темнеют края экрана. Darkheart периодически даёт почти чёрные кадры. Порог яркости и поиск цвета от этого «плывут».
* Области экрана в Solar (доли экрана, 16:9): дорожка x 0.284–0.714, y 0.838–0.875. Bellona: две дорожки, x 0.082–0.477 и 0.514–0.909. Tranquility: x 0.312–0.689, y 0.197–0.853. Фигура Noiseform: x 0.422–0.628, y 0.369–0.656. Метроном Lullaby: y 0.733–0.874. Знаки Stellarwave: y 0.752–0.794.

## Источники

* **Fischipedia**, https://fischipedia.org: все 278 страниц с шаблоном RodInfobox (через API), страницы Fishing, Control, Module:Control Preview, 606 страниц скинов. Правки страниц удочек датированы 20–29.11.2026.
* **Solar Fishing V5**, https://github.com/Catman2608/Solar-Fishing: 73 файла `configs/*/config.json`, `SolarFishingV5.py`, `ui/index.html` (FAQ). Последний push 25.11.2026. Это Python-макрос; у каждой удочки свои цвета zone/fish/arrow; особые режимы: pinion, dreambreaker, bellona, tranquility, lullaby, noiseform, stellarwave, и yolo для Tryhard.
* **DeepFish**, https://github.com/yatonomacro/DeepFish: файл `DeepFish BETA v1.2.0.ahk` (последний push 07.11.2026). Пресеты цветов, FAQ по особым удочкам: Pinions Aria, Requiem, Darkheart, Bellona's Waraxe, Dreambreaker, Tranquility, Noiseform, Verdant Oath, Lullaby, Castbound, Remembrance, MiguRod, Halibut Harpoon, Splitbranch Twig, Tryhard, Stellarwave, Black Fairy, Recordbreaker.
* **Reelwise-3.0** (локально): `Lib/ReelProfiles.ahk` и `README.txt`. Это только подсказки, все помечены как lead.
* YouTube и Discord не использовались: текста, который можно прочитать, не нашлось. Числа в таблице взяты с вики и из кода макросов.

---

## Особые мини-игры

### А. Меняют цель или управление (без отдельной логики макрос проиграет)

#### Pinion's Aria — `notes`
* **На экране:** зона светло-голубая (Solar `0xB8DDFD`, а не белая), рыба `0x9DC8FC`. Ноты падают сверху через весь экран к дорожке. Цвет нот: Solar `0xD2C5FF` (держится во всех версиях конфига), DeepFish `0xB2CFFF` с допуском 15 (при допуске выше 25 значок рыбы тоже считается нотой). Экран темнеет.
* **Что делать:** ловить ноты зоной. Ноты идут каждые 2 с и ускоряются до 1 с. Каждая пойманная нота даёт +0.025 Control (до +0.2, зона шире), +3% прогресса и −10% к скорости рыбы. Промах (или любой слэш) даёт −15% Control, −10% прогресса и +50% к скорости рыбы. **7 нот подряд → Resonance:** рыба сама идёт за зоной, способности рыбы отключены, Control падает на 0.075 в секунду до −0.2 (зона сужается). Промах ноты заканчивает Resonance и сбрасывает Control. Ловля без промахов засчитывается как Perfect Catch.
* **Зона движется в 2 раза быстрее** (+100% Fishing Bar Movement Speed): регулятор нужно подстроить. Внешние бусты Control работают вполовину.
* DeepFish: уходить к ноте только если хватает прогресса. «Note priority 100», а при потерях 80 или 60. В Resonance ноты падают по две; «hand-off» 50 px — заранее уходить ко второй ноте. Solar: идёт к ноте, когда она опустилась ниже 0.3 высоты области (`pinion_note_ratio`).
* Клавиши: обычный ввод. Источники: wiki, Solar code и cfg, DeepFish. **high**.

#### Tranquility Rod — `rhythm`
* **На экране:** обычной полосы нет. Вместо неё ритм-игра на 4 вертикальные дорожки. Ноты падают к кольцам (по умолчанию сверху вниз, в настройках можно включить Upscroll). Оценки: SICK!! / Good! / Bad / Miss. Энчанты добавляют цветные ноты (slash и freeze).
* **Что делать:** нажимать клавишу дорожки, когда нота доходит до кольца. Прогресс медленно уходит сам, промах отнимает прогресс. Control расширяет окно попадания, Resilience замедляет ноты. С шансом 1% выпадает «спец-чарт» с более узкими окнами.
* **Клавиши:** D F J K (Solar, DeepFish и ReelProfiles). На вики порядок записан как «D, J, F, K (default)», плюс раскладки A S D F, Q W O P, Z X ., стрелки. Проверь в игре.
* Тайминг: опережение около 45 мс (Solar и DeepFish), скорость нот считается по их движению. Solar находит кольца по кругам в первых 8 кадрах.
* Цвета (Solar): зона `0x86E9EB`/`0x856ED1`, рыба `0xED87C5`, стрелка `0xFEFDBF`. Это цвета обычной полосы этой удочки; для ритм-игры они не нужны. Цвета дорожек в Solar (`#00FF99`, `#6600FF`, `#FFFF00`, `#FF00CC`) — это только подсветка оверлея, их нет в игре. **high**.

#### Requiem — `rhythm`
* **Что делать:** пока рыба в зоне, каждое нажатие **и** каждое отпускание дают +5% прогресса. Против рыбы с Forced Progress ≤ −50% — по +2%, а порог клика выше. Слишком частые нажатия рвут леску.
* DeepFish: минимум 200 мс удержания и 200 мс паузы. Если леска рвётся, эти значения поднимают.
* Цвета (Solar): зона `0x30836A`, рыба `0x0F2921`, стрелка `0x040404`. Solar сканирует медленнее (0.2 с). **high**.

#### Lullaby — `other(metronome)`
* **На экране:** над рыбой (дорожкой) метроном: маятник и подсвеченные секции. Есть 6 режимов-баффов, Q переключает их по кругу. Скорость маятника зависит от режима (0.5 или 1).
* **Что делать:** клик ЛКМ, когда маятник над секцией: +1–2% прогресса и продление баффа. Клик мимо: −5% прогресса. Можно вообще не кликать: промахи считаются только за клики. Каждые 2–4 такта Moonlight Ray бросает рыбу в центр. Полосу вести как обычно.
* Solar: короткий клик 50 мс в момент входа маятника в подсветку («Mask Lost Ratio» 0.2, padding 20 px). Цвета (Solar): зона `0xFDD9D2`/`0xDDF6FA`, рыба `0x1C181A`, стрелка `0xFCE8DC`. **high**.

#### Record Breaker — `other(timing-key)`
* **На экране:** над персонажем пластинка с иглой и жёлтым сектором.
* **Что делать:** нажать Special Action, когда игла проходит жёлтый сектор. Первая проверка через 1.5 с, дальше каждые 10 с, не больше 12 за ловлю. Окно 2.5 с, без нажатия засчитывается промах. Crit: +2 очка и +15%. Hit: +1 и +10%. Промах: −1 очко, −9% прогресса и −27% скорости полосы. 7 очков: состояние Locked In. Ловля полосой идёт параллельно.
* **Клавиша:** вики (правка 29.11.2026) — Special Action, по умолчанию Shift. DeepFish жмёт **F** и предупреждает, что клик мышью по пластинке тоже считается нажатием (курсор держать в стороне). ReelProfiles тоже пишет F. Вероятно, F устарела или это чья-то привязка; надо проверить.
* Цвета зоны (DeepFish, красные оттенки): `0x9E3030, 0xDF6E6E, 0xDC4A4A, 0x661212, 0x571A1A, 0x7A3C3C, 0x792929, 0x380A0A`, рыба стандартная `0x434B5B`. Control ограничен 0.3. **high** по механике; клавиша спорная.

#### Black Fairy — `other(timing-key)`
* **На экране:** каждые 5–8 с над полосой появляется «нож» с иглой и звездой в центре (Soul Judgement).
* **Что делать:** нажать, когда игла дошла до звезды. В центр: +55% прогресса и стан рыбы на 4 с. Мимо центра: +10%. Полосу вести как обычно.
* **Клавиша:** вики — Special Action или ПКМ. DeepFish жмёт Space (у него есть поправка «Key timing ms»).
* Цвета (Solar): зона `0x2C3230`/`0x4A5A51` (тёмная), рыба `0x525252`. **high**.

#### Jinglestar Rod — `other(bell)`
* **На экране:** над полосой колокольчик со счётчиком звонков, счётчик начинается с 0.
* **Что делать:** каждый ввод игрока звонит один раз. Нужно 10 звонков подряд «в правильный момент»: +20% прогресса, затем перезарядка 2 с. Ошибка обнуляет счётчик. Как выглядит правильный момент, вики не описывает. ReelProfiles: «звонок по цвету сигнала на кольце», это не подтверждено. Ввод тот же, что ведёт полосу, так что звонки сдвигают зону. Цветов нет. **medium** (вики), детали **low**.

#### Oppressor — `other(parry)`
* **На экране:** снаряд летит в случайную точку дорожки, точка приземления светится.
* **Что делать:** держать зону на светящейся точке и нажать Special Action, пока она светится: +25%. Снаряд отскакивает, второе парирование даёт +10%. Промах: Control ×0.85, прогресс ×0.88, полоса оглушена на 2 с. Первый снаряд прилетает в начале, дальше каждые 8–15 с. Полоса в 1.3 раза быстрее, Control ограничен 0.15.
* **Клавиша:** Special Action из настроек игры (Space, Shift по умолчанию, Ctrl, Alt, Command, F) — в Reelwise выбирается в настройках. ReelProfiles ставит `ActionKey=q`, это не подтвердилось.
* **Запись владельца 07.12.2026** (весь экран, 9 снарядов: 5 отбито, 4 промаха), режим в Reelwise с 2.2.22:
  * Метка — рамка из белых уголков 146 px (19% дорожки) с ромбом «!»; поле под ней подкрашено. Рамка 0,3 с стоит, потом сжимается до 53 px и пропадает примерно через 1,4–1,5 с; шар падает через 40–80 мс после этого. Метка может выходить за край дорожки на ~35 px.
  * Зоны нет на метке к ~1,27 с — шар срывается раньше и MISS сразу. Зона на метке, клавиша не нажата — MISS через ~0,1 с после падения. Парирование срабатывает в момент падения, то есть клавиша нажимается до него.
  * После парирования шар отскакивает и падает второй раз **без метки**: дуга 1,4 с, вершина на 640 px выше дорожки, по горизонтали равномерно. Место падения считается по первым кадрам полёта.
  * Цвета: зона стальная (97,105,128), вне рыбы тёмная (30,40,32); рыба — светлый стальной «штырь» (161,186,208), торчит выше и ниже дорожки; после MISS всё красное ~2 с, зона сужается на ~15%. Шар — чёрный круг ~110 px.
  * Не проверено в живой игре: точные окна нажатия, нужно ли второе парирование жать так же, разгон полосы ×1,3.

#### Noiseform — `other(zones)`
* **На экране:** с шансом 50% каждые 3.5 с появляются 3 зоны по 12% дорожки. 3 вспышки-предупреждения показывают верную, затем луч на 0.15 с. По версии Solar, в рамке по центру экрана (x 0.42–0.63, y 0.37–0.66) показана фигура (круг, треугольник или квадрат), а такие же фигуры стоят на дорожке. Ещё бывает Arrow Barrage: 10 стрел за 2.25 с, по +2%. Зелёный градиент внизу означает шанс мутации Rhythmic.
* **Что делать:** к моменту луча увести зону на верную зону. Верная: +20%. Неверная: −28% Control. **После 4 ошибок мини-игра заканчивается.** Пока зоны активны, потеря прогресса на 33% меньше.
* Цвета расходятся. Solar: зона `0x4FD187`, рыба `0xA3F7D0`, стрелка `0x000000`. DeepFish: зона `0x33A95F`/`0x2C894D`, рыба `0x0C4125`, стрелка `0x000000`, а также Kp 0.3, Kd 0.3, stopping distance 5. Скины Ecosync и Kaboom! перекрашивают всё (таблица скинов). Скин Chromatic меняет цвет вслед за Supporter Halo. **high** по механике, цвета спорные.

#### Stellarwave Melody — `other(click-signs)`
* **На экране:** после подсечки 12 знаков зодиака: ряд над полосой в порядке Aries → Pisces и знаки на самой полосе в случайном порядке.
* **Что делать:** кликать мышью знаки на полосе в порядке ряда и одновременно вести рыбу. Каждый верный знак: +2%. Пока идёт эта часть, Control +0.3. Бонусы за 4-й, 8-й и 12-й знаки. Когда знаки пропали, ловля обычная. Курсор должен быть свободен: без shift-lock, без первого лица, без camera mode.
* Цвета. DeepFish: тонкая фиолетовая **рамка** зоны `0x55446D` (не цветная середина), рыба (голубая линия) `0xAFDAE8`, белая головка ноты над полосой `0xFFFFFF`. Solar: зона `0xCDC4DF`/`0x6C6691`, рыба `0xFFFEFF`. **high**.

#### Halibut Harpoon — `other(targets)`
* **На экране:** «!» отмечают места, куда сейчас прилетят гарпуны (15–35 штук): при подсечке и потом каждые 5 с.
* **Что делать:** гарпун засчитывается, если и рыба, и точка «!» внутри зоны: +1% за каждый, 5% шанс крита. В DeepFish можно выключить («Play minigame») и просто держать рыбу.
* Цвета (Solar и DeepFish совпадают): зона `0x5D52A8`, рыба `0x0D0B0B`, стрелка `0x413A76`. Скин Pufferfish Harpoon: зона `0xCFCFCF`/`0xC8C8C8`, рыба `0x100F0F`. Control ограничен 0.15. Q (вне ловли) превращает удочку в гарпун-пушку. **high**.

#### D.R.E.D. — `dual`
* **На экране:** две рыбы на одной дорожке (вторая «из другого измерения»).
* **Что делать:** держать обе в зоне: ×1.2 прогресса. Если в зоне одна: ×0.6. Каждые 4 с с обеими рыбами в зоне: +10%, рыбы «прилипают» к зоне на 1 с и добавляется заряд. На 3 зарядах OVERDRIVE: +30% и прилипание на 3.33 с. Цветов нет (custom UI). **medium**.

#### Remembrance — `dual`
* **На экране:** белая рыба (цель) и тёмная (её избегать). В режиме Departed на полосу садится бабочка (60% каждые 1.5 с, перезарядка 8 с): полоса −35% скорости, рыба −85% на 3 с.
* **Что делать:** держать в зоне только белую. Тёмная в зоне отнимает прогресс (×−1.0, в Departed ×−1.25). Living: обе в зоне = пауза, белую брать даже рядом с тёмной. Departed: тёмная преследует полосу вдвое быстрее, её нужно избегать, даже если ненадолго теряешь белую.
* Цвета. DeepFish: Departed — зона `0x474747`, Living — зона `0xB5B5B5`, рыба `0xFFFFFF`. Solar: зона `0x474747`, рыба `0xFFFFFF`, стрелка `0xDBDDE0`. Вариант Solar «Black» — зона `0x9B9B9B`/`0x9D9D9D`. Вариант «DRED» — зона `0xC60003, 0xF0C42E, 0x003C0A`, рыба `0x8893A6` (что это за вид, неизвестно). Тёмная рыба поддаётся заморозке. **high**.

#### Bellona's Waraxe — `other(two-bars)`
* **На экране:** две мини-игры сразу, левая и правая полосы. Каждый заброс цепляет 2 рыбы; мини-игра идёт, пока обе не пойманы.
* **Клавиши:** левая полоса — ЛКМ, правая — ПКМ (Solar держит `hold_mouse(False/True)` отдельно; DeepFish тоже отпускает RButton). Области в Solar: x 0.082–0.477 и 0.514–0.909, y 0.849–0.889. Цветов нет. Скины Gloombear и Gruuther меняют UI. **high**.

#### Dreambreaker — `other(inverted)`
* **Что делать:** после 40% прогресса края экрана темнеют и **управление инвертируется**: полоса сама едет вправо, нажатие двигает её влево (DeepFish). DeepFish переключается сам примерно через 1.5 с после начала движения полосы. Ночью добавляются частые слэши. **high**.

#### Darkheart — `other(dark-flash)`
* **На экране:** кадры мини-игры периодически почти чёрные. DeepFish считает кадр тёмным при средней яркости ниже 40 и держит последнее состояние до 45 кадров.
* Цвета (Solar): зона почти чёрная `0x030303`, рыба `0x111111`, стрелка светлая `0xE8EAED`. Это инверсия стандарта: зона тёмная, стрелка светлая. Порвать леску = потерять стак и откатиться к 20% прогресса. **high**.

#### Verdant Oath — `other(subzone)`
* **На экране:** в начале полоса ломается: в середине зелёная под-зона, по краям коричневое «дерево».
* **Что делать:** держать рыбу в зелёной части. Если рыба касается коричневого края: **сразу −20% прогресса**. Зелёная часть растёт от Control −0.1 до 0.3. Вся полоса залочена на 0.1 и не меняется от бонусов. После 70% рыба останавливается.
* Цвета. Solar ищет зелёную середину `0x255B04`. DeepFish ищет коричневые края `0x67512C`/`0x65502D` (допуск 3). Рыба у обоих стандартная `0x434B5B`. **high**.

#### MiguRod — `other(slashes)`
* **На экране:** Chimera's Wrath — 3 красных «!»-удара по дорожке (41% на каждое движение рыбы).
* **Что делать:** уворачиваться (+4% за каждый). Попавший удар **режет полосу**, и она становится короче. DeepFish не уворачивается, просто ведёт рыбу; полосу находит сам.
* Цвета. DeepFish: зона `0xE9B681, 0xE0A66F, 0xD1935B`, рыба `0xF9D9D4, 0xFAD6CE, 0xF9D4C7, 0xF9D2C4, 0xF8D0B7`. Solar: зона `0xF8DCB3`, рыба `0xFCD6C4`. Цвета близкие, персиковые. **high**.

#### Chasm-Stalker — `other(whirlpool)`
* **На экране:** водоворот на дорожке: с шансом 50% каждые 4 с, держится 2 с.
* **Что делать:** рыбу тянет к водовороту (+15% Forced Progress). Пока зона на водовороте, Control постепенно падает до −0.1 (зона сужается). Уход с водоворота останавливает падение, а когда водоворот исчезает, возвращается 25% потерянного Control. Своя серия Perfect Catch (streak).
* Цвета (Solar): зона `0x8C3A3A` плюс `0xB64C4C`, `0xB24A4A`, `0xB24B4B` (8 записей), рыба `0x7F3535` (допуск 0), стрелка `0x692B2B`. DeepFish особого режима не имеет и переводит Chasm Stalker в «None». **high**.

#### Floatie Rod — `other(moving-bar)`
* Пока рыба в зоне, **вся полоса поднимается вверх по экрану** (растёт Progress Speed). Если рыба вне зоны, полоса опускается обратно. Против Progress Locked рыб — медленнее в обе стороны. Строку поиска по Y нужно отслеживать. Цветов нет (custom UI). **medium**.

#### Silly Fun Happy Rod — `other(random)`
* Каждая ловля — одна из 5 вариаций: **вращающаяся полоса**; **полоса хаотично летает по экрану**; фейковое уведомление о Nessie; скример после ловли; **Bossfight** (Control −0.29, зона около 1%). Вне зоны прогресс падает очень быстро. Control ограничен 0.19. Zone (Solar) жёлтая `0xFFFF00`, рыба стандартная. По ReelProfiles вращающийся вариант не автоматизирован. **high**.

#### Splitbranch Twig — `other(choose-fish)`
* Перед мини-игрой на 5 с показываются 2 рыбы на выбор (клик по карточке). Сама мини-игра не меняется (DeepFish). Ночью perfect catch даёт обе рыбы. **high**.

#### Заряд: Apollo's Sunshot, Sand Castle Caster, Cupid's Bow, Maelstrom, Acidgrinder — `charge`
Над полосой шкала заряда; удержание ввода её заряжает. **Удержание одновременно ведёт полосу вправо**, поэтому заряд и слежение за рыбой конфликтуют.
* **Apollo's Sunshot:** на 100% нажатие, пока зона над рыбой, даёт +9% и 40% шанс поджечь рыбу (−50% её скорости на 3 с). Днём заряд ×1.5 и копится сам, ночью ×0.5. Solar: зона `0x422A20`/`0x40281E` (тёмно-коричневая), рыба `0x3B261E`, стрелки `0xE88842`/`0xE8D35D`.
* **Sand Castle Caster:** на 100% рыба полностью замерзает. Solar: зона `0xAE9251`/`0xB7A16F`, рыба `0xEFC054`.
* **Cupid's Bow:** заряд растёт со случайной скоростью, на 100% начинает падать, отпускание сбрасывает. Отпустить при >80% с рыбой в зоне: +7%. Цветов нет.
* **Maelstrom:** то же, что Cupid's Bow; отпускание при >80% даёт +15% и 25% шанс заморозить рыбу на 2–4 с. Solar: зона `0xB8DDFD` (как у Pinion), рыба `0x555B71`, стрелка `0x7E7DB8`.
* **Acidgrinder** (в ReelProfiles нет): удержание линейно поднимает Progress Speed и Forced до +35%, отпускание снижает.
* Источники: wiki, Solar cfg, ReelProfiles. **medium**, Acidgrinder тоже **medium**.

#### Lemonade Serenade — `other(squeeze)`
* Удержание до 2.5 с «сжимает» полосу. Каждые 0.5 с выжимается капля, до 5 штук. После отпускания капли падают: на зону +5%, мимо +1%.
* Цвета зависят от формы (Solar). Обычная: зона `0xFEF16C`/`0xFFBC4B`, стрелка `0xB19641`. Berrynade: `0xC699C0`. Limenade: `0x7CAF4D`/`0x6EA13D`. Final Form: `0xFFF89D`. Рыба везде стандартная `0x434B5B`. **high**.

#### Meteoric Rod — `other(dodge)` (в ReelProfiles нет)
* Каждые 4–6.5 с на мини-игру падает метеор шириной 13% дорожки, до 5 за ловлю. **От него надо увернуться зоной:** уклон даёт +10% и вес ×1.05; попадание в зону даёт **−15%**. Solar: зона фиолетовая `0x6C15B3`/`0x7818C4`, рыба `0x311444`, стрелка `0xD7B8ED`. **medium** по механике.

### Б. Падающие предметы (`drops`): мини-игра обычная, предметы бонусные

* **Santa's Miracle Rod:** падающие подарки; поймать зоной = +10%. Цветов нет. **medium**.
* **Starshell Rod:** ракушка каждые 4 с, схватить = +6%. Поверх полосы ходит волна и раз в 2 прохода толкает рыбу в сторону. Custom UI, цветов нет. **medium**.
* **Astraeus Serenade:** каждые 2.25–10 с звездопад, 10 звёзд за 2.25 с, по +3%. Нужно ли ловить их зоной, вики не говорит. Экран темнеет. Цвета **совпадают в двух макросах**: зона-градиент, левый край жёлтый (Solar `0xD5C25B`, DeepFish `0xD8C55B`), правый фиолетовый (`0x9C58FB` / `0x9E59FF`); рыба `0x948064` / `0x98816E` (допуск DeepFish 20). **high**.
* **Fruitline** (в ReelProfiles нет): фрукт каждые 0.45 с, сбор = +1.2%, фрукт исчезает через 5 с. **medium**.
* **Astralhook Rod:** «звёзды падают каждые 2–4 с, +15%». По вики похоже на пассив, ловить не нужно. **low**.
* **Liberty-Line:** фейерверк падает **на** полосу (+30% в начале, потом +5%). Похоже, ловить не нужно. **low**.
* **Beach Ball Rod:** мяч прыгает по полосе, каждый отскок +5% Progress Speed. Нужно ли держать мяч, неясно. **low**.
* **Tiki Rod:** маска в центре дорожки; рыба, проходящая под ней, = +15%. Маска может закрыть рыбу при поиске цвета. Solar: зона `0xDDB174`, рыба `0x773819`, стрелка `0x6C3317`. **medium**.

### В. Та же мини-игра, но другие ширина, скорость или вид зоны

| Удочка | Что меняется | Цвета (Solar) | Увер. |
|---|---|---|---|
| Tryhard Rod | Control ≤ −0.13 (зона ≤ 17%). Зона **ярко-красная, когда рыба внутри, и тёмно-красная (почти как дорожка), когда снаружи**. Solar использует нейросетевой режим yolo. Примеры DeepFish: зона `0x9E0406`/`0x37080C`, рыба `0x30070C`, дорожка `0x1F121A` | зона `0xC80000`, рыба `0x000000`, стрелка `0xDFACAE` | high |
| Duskwire | Control ≤ −0.15 (зона ≤ 15%). Инверсия: зона тёмная (переход 0x363636→0x000000 слева направо, кадр 30.11), рыба белая. Поддержана в 2.2.3 | зона `0x2F2F2F`/`0x050506`, рыба `0xFFFFFF` | high |
| Wingripper | ночью базовый Control −0.2 (зона 10%); полоса быстрее к рыбе, медленнее от неё | зона `0x151515`, рыба `0x707777` | high |
| Luminescent Oath | во время Perfect Catch зона постепенно сужается | зона `0xF1F1F1`/`0x0000FF` (синий похож на заглушку), рыба стандартная | high |
| Ruinous Oath | то же сужение при Perfect Catch; Resilience до ×1.5 | стандартные; Solar использует predictive-регулятор | high |
| Castbound | вместо рыбы фиолетовый «меч», фиолетовая дорожка; зона сжимается и растёт; игра иногда замораживает мини-игру примерно на 1 с; после потери Perfect Catch Control = −0.15 | зона `0xEBFF6E`/`0x4894F2`, рыба `0x511098` (DeepFish: `0x5522A3`), стрелка `0x4BB090` | high |
| Creamsicle Rod | −35% трения полосы (полоса скользит дальше); рыба «замерзает» через 8 с | нет (custom UI) | medium |
| Rod of the Singularity | зона стартует в случайном месте; когда рыба в зоне, полоса −90% скорости, вне зоны +50% | зона `0x8C3387`/`0xFECE5A`, рыба `0x0E0A26` | high |
| Precision Rod | полоса +40% скорости, когда рыба вне зоны, −40%, когда внутри | — | medium |
| Wingkeeper | днём −0.1 Control и асимметричная скорость полосы | — | medium |
| Fangsplitter | каждая летучая мышь (до 15) сужает зону на 0.02 Control (до −0.3) | нет (custom UI) | medium |
| Breeze Caster | +80% скорости полосы, мини-игра постоянно трясётся | — | medium |
| Soulseamed Felina | зона залочена на Control 0 (30%) | нет (custom UI) | medium |
| Plaguereaver / Polaris Serenade / Marrow Rod | Control ограничен 0.6 / 0.6 / 0.4 | Polaris: зона `0x7BE5D8`, рыба `0x1F6FB0` | medium/high |

### Г. Лишние объекты и вспышки на дорожке (может сбить поиск рыбы)

* **Doomsekkar Rod:** до 6 тыкв-бомб на дорожке; взрываются, когда в них входит рыба. Solar: зона `0x9064C0` и ещё 5 фиолетовых оттенков, рыба `0x0C080F`/`0x110C16`.
* **Blade Of Glorp:** лазер после 2 пульсов-предупреждений, −66% Control на 0.3 с. Solar: зона `0x9BD878`/`0xDEFF70`, рыба `0x546A3C`, стрелка `0x81A161`, predictive-регулятор.
* **Boglin Branch:** ловушка падает на дорожку на 4 с, рыба через неё не проходит. Custom UI.
* **Ancient Idol Rod:** шкала окаменения над полосой. Curse: Control ×0.5, прогресс идёт назад. Blessing: Control ×0.65.
* **Xorcist:** шкала Static над мини-игрой; ПКМ тратит 25% (+8%), это необязательно. Solar: зона `0x060606`/`0x484848`, рыба `0x9A9A9A`.
* **Dutchman's Rod:** Special Action стреляет рыбой (необязательно). Solar: зона в 6 зелёных оттенках `0x3E8A67…`, рыба `0xAFD6C0` и ещё 3.
* **Poseidon's Lance:** подсвеченная середина зоны (там рыбу пронзает), волны +22%. Q переключает в режим копья. Custom UI.
* **Steampunk Rod:** Kinetic Meter, сброс ЛКМ+ПКМ (необязательно).
* Слэши, лучи и укусы (Masterline, Hammyshork, Omniscient Spinecaster, Cusk Purger, Olympian Godbreaker и др.) — это визуальные эффекты и рывки рыбы к зоне; мини-игра обычная.

### Скины и варианты с другими цветами (Solar)

| Вариант | Зона | Рыба | Примечание |
|---|---|---|---|
| Olympian Godbreaker [skin Amouria] | `0xFF4FB9` | `0xFF83DA` | скин из магазина, на вики ui=1 |
| Olympian Godbreaker [skin Fishi Citrus] | `0xFFB237`, `0xFFBD3D` | `0xFFE453` | стрелка `0xFC9A2A` |
| Halibut Harpoon [skin Pufferfish Harpoon] | `0xCFCFCF`, `0xC8C8C8` | `0x100F0F` | стрелка `0x929292` |
| Lemonade Serenade [variant Berrynade] | `0xC699C0` | `0x434B5B` | |
| Lemonade Serenade [variant Limenade] | `0x7CAF4D`, `0x6EA13D` | `0x434B5B` | стрелка `0x5B803B` |
| Lemonade Serenade [variant Final Form] | `0xFFF89D` | `0x434B5B` | стрелка `0xB3AD82` |
| Masterline Rod [skin Final Census] | `0xCECECE` | `0xFF000B` | стрелка `0x9F9F9F` |
| Nates Blade [old look] | `0xF2B82A` | `0xFF0101` | текущий вид: зона `0xB02727`, рыба `0xFFDF3E`/`0x860502`/`0xFFC337` |
| Noiseform [skin Ecosync] | `0xDAFDF3`, `0xD8FDF2` | `0x63D9FA` | |
| Noiseform [skin Kaboom!] | `0x121212`, `0x282828` | `0xD55F1B` | стрелка `0xECE0D9` |
| Polaris Serenade [old look] | `0xF1F1F1`, `0xFFFFFF` | `0x29CAF5` | |
| Remembrance [variant Black] | `0x9B9B9B`, `0x9D9D9D` | `0xFFFFFF` | стрелка `0xDBDDE0` |
| Remembrance [variant DRED] | `0xC60003`, `0xF0C42E`, `0x003C0A` | `0x8893A6` | неясно, что это |

Конфиги Solar, которые не удалось сопоставить с удочкой (вероятно, коллаб-скины; в TSV не включены). **Grand Blue:** зона `0xFFFFFF`/`0x313131`/`0x202020`, рыба `0xF30000`/`0x5AFF00`/`0x3CAB00`/`0xBC0102`. **King Legacy:** рыба `0xE77BC1`, стрелка `0x010000`, зона не указана. **Blox Fruits:** зона `0x11880F`, рыба `0x2E86FE`, стрелка `0xD9D9D8`. **Rod Of Shadow:** зона `0x171716`, рыба `0x000000`; у Sword of Darkness в Solar те же цвета.

**Скины с custom UI по вики** (104 шт., перекрашивают мини-игру; цветов нет). Astraeus Serenade: Stars Highways. Bellona's Waraxe: Gloombear, Gruuther. Black Fairy: Bitter Bass, Sweet Symphony, Zanshin Zen. Castbound: Burgerbound, RoboChomp!, ULemon. Chasm-Stalker: Centicutie, Ghouly Orange. Crew Rod: Blackout Crusher, Deceptive Shears. Crowbar: Exclamatorius, Joyous Lollipop. D.R.E.D.: N.I.C.O. Dead Man's Rod: Ghouly Pink. Doomsekkar Rod: Dusekkar, Ghostdeeri, Specimen of the Skeleton. Duskwire: Spinal Scythia. Fabulous Rod: Caelinfernum, Capella Vitrea, Fierce Sushi, Martyr's Battleaxe, Nekobura, Trickordool. Halibut Harpoon: Crimson Excision, Fine Offering, Flak Krakenling, Party Puffer, Pufferfish Harpoon, Salty Sardines. Lemonade Serenade: Boukaloid, Lemeownade, Mango Tango!. Lullaby: Hollowed Harp, Nameless Illuminator. Masterline Rod: AntiMatter, Brutal Redemption, Final Census, Gummy Bam!, John Reaper, Malisteel, Meispear, Sanctuarium Lucis Seraphim, Zombygdala. MiguRod: Boukar, Golden MiguRod, Makhroing, Melodii, Time Reaper. Nates Blade: Never After. Noiseform: Ecosync, Infrared Tunes, Kaboom!, Petrichor, Ravereign, Rawrboard. Olympian Godbreaker: Amouria, Angel's Minigame, Fishi Citrus, Fishymotion, Platinum Menace, Prismatic Parasite, Soapy Pibble, Surgeon's Sword. Omniscient Spinecaster: Pawsome Ghoulfestation, Petrified Pumpkin. Oppressor: Kurohane. Pinion's Aria: Meanie Dog, Nessiegg, Sterling Parasol, Triple Fishstaff, Weeping Mumster. Plaguereaver: Crest of Galactica, Plushreaver Batty, Plushreaver Ghosty, Poltergeist, Talismania, Undead Ruin. Poseidon Rod: Caeruleus Reliquiarium. Remembrance: Cherry Boom, Solstice Partners. Requiem: Cathedra Requiei, Dovepoint, Pow-Nom. Rod of the Singularity: Bubblecrest Sceptre. Ruinous Oath: Onslaught, Ruptor Derelictus. SOULREAPER: Archangelite, Shrimply Delicious. Seraphic Rod: Bandit Squid, Crucifix. Stellarwave Melody: Kitty Keys, Ominous Ouija, Toothly Interstellar, Whiteout Maul. Toxinburst Rod: Luxcutter. Tranquility Rod: Fishcake Snack, Whalesong Orcarina. Tryhard Rod: Mighty Pencil. Verdant Oath: Chromancer. Webweaver Rod: Fangtearer.

---

## Остальные удочки (обычная мини-игра)

Ширина зоны «≈» посчитана по формуле (Control + 0.3) для базового Control без энчантов. Пустой цвет означает стандартные цвета (`0xF1F1F1` / `0x434B5B`), если в Notes не сказано «custom UI»: у таких цвета другие, но неизвестны.

| Удочка | Control | Зона ≈ | Зона (цвет) | Рыба (цвет) | Заметки |
|---|---|---|---|---|---|
| Abaia's Spite | 0.35 | 65% |  |  |  |
| Abyssal Specter Rod | 0.3 | 60% |  |  |  |
| Adventurer's Rod | 0 | 30% |  |  |  |
| Anchor n' Chain | 0.5 | 80% |  |  |  |
| Antler Rod | 0.02 | 32% |  |  |  |
| Arctic Rod | 0.06 | 36% |  |  |  |
| Artisan Rod | 0.15 | 45% |  |  |  |
| Astral Rod | 0.05 | 35% |  |  |  |
| Auric Rod | 0.05 | 35% |  |  |  |
| Aurora Rod | 0.06 | 36% |  |  |  |
| Avalanche Rod | 0.15 | 45% |  |  |  |
| Axe of Rhoads | 0.25 | 55% |  |  | вики: своя раскраска мини-игры (custom UI), цвета не найдены — калибровать |
| Azure Of Lagoon | -0.01 | 29% |  |  |  |
| Bat Whisperer Rod | 0.15 | 45% |  |  |  |
| Birthday Candle Rod | 0 | 30% |  |  |  |
| Blazebringer Rod | 0.15 | 45% |  |  |  |
| Bloomspire | 0 | 30% |  |  |  |
| Bloomspire: Blooming Splendor | 0.2 | 50% |  |  |  |
| Bloomspire: Slumbering Elegance | 0.1 | 40% |  |  |  |
| Bloomspire: Twisted Toxins | -0.04 | 26% |  |  |  |
| Bone Blade | -0.2 | 10% |  |  |  |
| Boreal Rod | 0.05 | 35% |  |  |  |
| Brick Built Rod | 0.1 | 40% |  |  |  |
| Brick Rod | 0.35 | 65% |  |  |  |
| Brine-Infused Rod | 0 | 30% |  |  |  |
| Brother's Rod | 0.1 | 40% |  |  |  |
| Buddy Bond Rod | 0 | 30% |  |  |  |
| Bunnybloom Caster | -0.1 | 20% |  |  |  |
| Candy Cane Rod | 0.01 | 31% |  |  |  |
| Carbon Rod | 0.05 | 35% |  |  |  |
| Carrot Rod | 0.15 | 45% |  |  |  |
| Celestial Rod | 0.21 | 51% |  |  |  |
| Cerebra | 0.2 | 50% | 0xFF5FC2 | 0xEA0092 |  |
| Cerulean Fang Rod | 0.25 | 55% |  |  |  |
| Challenger's Rod | 0.2 | 50% |  |  |  |
| Champions Rod | 0.25 | 55% |  |  |  |
| Cheeto Rod | -0.1 | 20% |  |  | вики: своя раскраска мини-игры (custom UI), цвета не найдены — калибровать |
| Christmas Tree Rod | 0.1 | 40% |  |  |  |
| Chrysalis | 0.1 | 40% | 0xEBADF6 | 0x000000 |  |
| Cinder Block Rod | 0.7 | 100% |  |  |  |
| Cinderstring | 0.05 | 35% |  |  |  |
| Clickbait Caster | 0.25 | 55% |  |  |  |
| Clover Rod | -0.14 | 16% |  |  |  |
| Coral Rod | 0.02 | 32% |  |  |  |
| Cornucopia Rod | 0.05 | 35% |  |  |  |
| Crew Rod | -0.1 | 20% |  |  |  |
| Crimsonwrath | -0.1 | 20% |  |  |  |
| Crowbar | 0.15 | 45% | 0x2D0100 | 0x888888 | вики: custom UI |
| Cryolash | -0.05 | 25% |  |  |  |
| Crystalized Rod | 0.15 | 45% |  |  |  |
| Cupid's Embrace | 0.1 | 40% |  |  |  |
| Cusk Purger | -0.05 | 25% |  |  |  |
| Dave Rod | 0.7 | 100% |  |  |  |
| Daybreaker Rod | -0.05 | 25% |  |  |  |
| Dead Man's Rod | 0.1 | 40% |  |  |  |
| Decayed Rod | -0.05 | 25% |  |  |  |
| Demon-Slayer | 0 | 30% |  |  |  |
| Depthseeker Rod | 0.17 | 47% |  |  |  |
| Destiny Rod | 0.2 | 50% |  |  |  |
| Dusekkar Rod | 0.05 | 35% |  |  |  |
| Eardrum | 0.3 | 60% |  |  |  |
| Egg Rod | 0.15 | 45% |  |  |  |
| Eidolon Rod | 0.25 | 55% |  |  |  |
| Elder Mossripper | 0.2 | 50% |  |  |  |
| Eldritch Rod | 0.05 | 35% | 0x6E1A85, 0x831798 | 0xB635BD | вики: custom UI |
| Electric Guitar | 0.14 | 44% |  |  |  |
| Ethereal Prism Rod | 0.25 | 55% |  |  |  |
| Event Horizon Rod | 0.05 | 35% |  |  |  |
| Evil Pitchfork | -0.1 | 20% | 0xF1F1F1, 0xFFFFFF | 0x671515 | стрелка(Solar)=0x848587; вики: custom UI |
| Experimental Rod | 0.123 | 42% |  |  | вики: своя раскраска мини-игры (custom UI), цвета не найдены — калибровать |
| Fabulous Rod | 0 | 30% | 0xF6E8F7, 0xF7E8F6 | 0xE8C1D1 | стрелка(Solar)=0xA695A4; вики: custom UI |
| Fallen Rod | 0.12 | 42% |  |  |  |
| Fallen Snowblade | 0.39 | 69% |  |  |  |
| Fang of the Eclipse | 0.15 | 45% |  |  |  |
| Fast Rod | 0.05 | 35% |  |  |  |
| Firefly Rod | -0.01 | 29% |  |  |  |
| Firework Rod | 0.15 | 45% |  |  |  |
| Fischer's Rod | 0.05 | 35% |  |  |  |
| Fischmas Rod | 0.05 | 35% |  |  |  |
| Fish Photographer | 0.3 | 60% |  |  |  |
| Fixer's Rod | 0.3 | 60% |  |  |  |
| Flimsy Rod | 0 | 30% |  |  |  |
| Fortune Rod | 0.05 | 35% |  |  |  |
| Free Spirit Rod | 0.15 | 45% |  |  |  |
| Friendly Rod | 0.05 | 35% |  |  |  |
| Frog Rod | 0.15 | 45% |  |  |  |
| Frost Warden Rod | 0.05 | 35% |  |  |  |
| Frostbane Rod | 0.05 | 35% |  |  | вики: своя раскраска мини-игры (custom UI), цвета не найдены — калибровать |
| Frostfire Rod | 0.08 | 38% |  |  |  |
| Fungal Rod | 0 | 30% |  |  |  |
| Gardenkeeper Rod | 0.25 | 55% |  |  |  |
| Gingerbread Rod | 0.1 | 40% |  |  |  |
| Great Dreamer Rod | 0.17 | 47% |  |  |  |
| Great Rod of Oscar | 0.1 | 40% |  |  |  |
| Hades' Soul-Scythe | 0.1 | 40% |  |  |  |
| Hammyshork | 0.15 | 45% | 0x969696, 0x7A7A7A | 0x434B5B | стрелка(Solar)=0x404041; вики: custom UI |
| Haunted Rod | 0.05 | 35% |  |  |  |
| Heaven's Rod | 0.2 | 50% |  |  |  |
| Ice Warpers Rod | 0.15 | 45% |  |  |  |
| Igneous Rupturer | 0.3 | 60% |  |  |  |
| Jack-o-Blazer | 0.16 | 46% |  |  |  |
| Katana Rod | 0.15 | 45% |  |  |  |
| Kings Rod | 0.15 | 45% |  |  |  |
| Kraken Rod | 0.2 | 50% |  |  |  |
| Krampus's Rod | 0.15 | 45% |  |  |  |
| Leprechaun Line | 0 | 30% |  |  |  |
| Leviathan's Fang Rod | 0.1 | 40% |  |  |  |
| Lobster Rod | 0.3 | 60% |  |  |  |
| Long Rod | -0.1 | 20% |  |  |  |
| Lucid Rod | -0.05 | 25% |  |  |  |
| Lucky Rod | 0.07 | 37% |  |  |  |
| Luminous Rod | 0.1 | 40% |  |  |  |
| Magma Rod | 0.15 | 45% |  |  |  |
| Magnet Rod | 0.05 | 35% |  |  |  |
| Marrow Rod | 0.1 | 40% |  |  | Control cap 0.4 |
| Masterline Rod | 0.2 | 50% | 0x47DCED | 0xFFFFFF | стрелка(Solar)=0x47DCED; вики: custom UI |
| Merchant Rod | 0.05 | 35% |  |  |  |
| Merlin's Staff | 0.1 | 40% | 0xF1F1F1 | 0x434B5B | стрелка(Solar)=0x848587 |
| Microphone Rod | 0 | 30% |  |  |  |
| Midas Rod | 0.2 | 50% |  |  |  |
| Mission Specialist's Rod | 0.1 | 40% |  |  |  |
| Moonlit Rod | 0.05 | 35% |  |  |  |
| Mythical Rod | 0.05 | 35% |  |  |  |
| Nates Blade | 0 | 30% | 0xB02727 | 0xFFDF3E, 0x860502, 0xFFC337 | стрелка(Solar)=0x942121 |
| Necrotic Rod | 0.05 | 35% |  |  |  |
| New Years Rod | 0.26 | 56% |  |  |  |
| Nico's Yarncaster | 0.1 | 40% | 0xF98FA7, 0xF7D09A | 0xFC8CA4 | стрелка(Solar)=0x848587; вики: custom UI |
| NilCaster | 0.101 | 40% |  |  |  |
| No-Life Rod | 0.28 | 58% |  |  |  |
| Noctone | 0.25 | 55% |  |  |  |
| Nocturnal Rod | 0.1 | 40% |  |  |  |
| North Pole | 0 | 30% |  |  |  |
| North-Star Rod | 0.04 | 34% |  |  |  |
| Olympian Godbreaker | 0.18 | 48% |  |  |  |
| Omniscient Spinecaster | 0.05 | 35% | 0x766964, 0xB2ADED, 0xBBB4F4, 0x817CA1, 0xC4BAA5, 0xFDFBF5, 0xFFFDF8 | 0xD9DAF2, 0x9A9EDC, 0x8285D4, 0xBABCE8 | стрелка(Solar)=0x826D3C,0xFFFDF8,0xC4B9A0,0xF1ECE4; вики: custom UI |
| Onirifalx | 0.17 | 47% | 0xB4DEF6, 0x6688B5 | 0x000000 | стрелка(Solar)=0x848587; вики: custom UI |
| Original No-Life Rod | 0.2 | 50% |  |  |  |
| Paintbrush | 0.123 | 42% |  |  |  |
| Paleontologist's Rod | 0.1 | 40% |  |  |  |
| Paper Fan Rod | -0.05 | 25% |  |  |  |
| Part | 0 | 30% | 0xFFFFFF, 0xF1F1F1 | 0x7A7A7A | вики: custom UI |
| Patriot Rod | 0.04 | 34% |  |  |  |
| Pen Rod | 0.15 | 45% |  |  |  |
| Peppermint Rod | 0.12 | 42% |  |  |  |
| Phoenix Rod | 0.02 | 32% |  |  |  |
| Plaguereaver | 0.4 | 70% |  |  | Control cap 0.6 |
| Plastic Rod | 0 | 30% |  |  |  |
| Polaris Serenade | 0.4 | 70% | 0x7BE5D8 | 0x1F6FB0 | стрелка(Solar)=0x021525; вики: custom UI; Control cap 0.6 |
| Pool Noodle Rod | 0.05 | 35% |  |  | вики: своя раскраска мини-игры (custom UI), цвета не найдены — калибровать |
| Popsicle Rod | 0 | 30% |  |  |  |
| Poseidon Rod | 0.2 | 50% |  |  |  |
| Rainbow Cluster Rod | 0 | 30% | 0xF68A8A, 0x9369B6 | 0xEAEAEA | вики: custom UI |
| Random Rod | 0.1 | 40% | 0xF1F1F1, 0xFFFFFF | 0x000000 | стрелка(Solar)=0x020202,0x0E0E0E; вики: custom UI |
| Rapid Rod | 0 | 30% |  |  |  |
| Reinforced Rod | 0.1 | 40% |  |  |  |
| Relic Rod | -0.1 | 20% |  |  |  |
| Resourceful Rod | -0.01 | 29% |  |  |  |
| Riptide Rod | 0.05 | 35% |  |  |  |
| Rod of the Cosmos | 0.1 | 40% |  |  |  |
| Rod Of The Depths | 0.15 | 45% |  |  |  |
| Rod Of The Eternal King | 0.175 | 48% |  |  |  |
| Rod Of The Exalted One | 0.15 | 45% |  |  |  |
| Rod Of The Forgotten Fang | 0.22 | 52% |  |  |  |
| Rod Of The Zenith | -0.1 | 20% |  |  |  |
| Rod Of Time | 0.05 | 35% |  |  |  |
| Rose Rend | 0.15 | 45% |  |  |  |
| Rose Rod | 0.14 | 44% |  |  |  |
| Sanguine Spire | 0.125 | 42% | 0x540000 | 0x44110F | вики: custom UI |
| Scalding Hook | 0.12 | 42% |  |  |  |
| Scarlet Ravager | 0.2 | 50% |  |  |  |
| Scarlet Spincaster Rod | -0.2 | 10% |  |  |  |
| Scavenger Rod | 0.1 | 40% |  |  |  |
| Scurvy Rod | 0 | 30% |  |  |  |
| Seasons Rod | 0.03 | 33% |  |  |  |
| Seraphic Rod | 0.25 | 55% |  |  |  |
| Shady Rod | 0.08 | 38% |  |  |  |
| Shamrock Rod | 0.15 | 45% |  |  |  |
| Smurf Rod | 0.1 | 40% |  |  |  |
| SOULREAPER | 0.177 | 48% |  |  |  |
| Sovereign Doombringer | 0.15 | 45% |  |  |  |
| Spirit of the Forest | -0.02 | 28% |  |  |  |
| Spiritbinder | 0.03 | 33% |  |  |  |
| Spooky Rod | 0.2 | 50% |  |  |  |
| Steady Rod | 0.1 | 40% |  |  |  |
| Stone Hammer | 0.5 | 80% |  |  |  |
| Stone Rod | 0.2 | 50% |  |  |  |
| Summit Rod | 0.25 | 55% |  |  |  |
| Sunken Rod | 0.15 | 45% |  |  |  |
| Superstar Rod | 0.1 | 40% |  |  |  |
| Sweet-Stinger | 0.14 | 44% |  |  |  |
| Sword of Darkness | -0.17 | 13% | 0x171716 | 0x000000 | вики: custom UI |
| Sword of Light | 0.17 | 47% | 0xCACACA | 0xFFECC5 | вики: custom UI |
| Tempest Rod | 0.15 | 45% |  |  |  |
| Terrotrapper | 0.05 | 35% |  |  |  |
| Test Rod | 0.15 | 45% |  |  |  |
| Thalassar's Ruin | -0.2 | 10% | 0x8E3D3D, 0x481F1F | 0x5C2729 | стрелка(Solar)=0x000000; вики: custom UI |
| The Boom Ball | 0.5 | 80% |  |  |  |
| The Lost Rod | 0.08 | 38% |  |  |  |
| Tidal Wave Rod | 0.1 | 40% |  |  |  |
| Tidemourner | 0.4 | 70% |  |  |  |
| Titanium Rod | 0.3 | 60% |  |  |  |
| Toxic Spire Rod | 0.3 | 60% |  | 0x7B8AAA → 0x430199 | с шансом рыба фиолетовая, переливается (живая игра 30.11) |
| Toxinburst Rod | -0.02 | 28% | 0xF1F1F1, 0xB869FD | 0x434B5B | стрелка(Solar)=0x848587 |
| Training Rod | 0.2 | 50% |  |  |  |
| Treasure Rod | 0.12 | 42% |  |  |  |
| Trident Rod | 0.05 | 35% |  |  |  |
| Upside-Down Rod | 0 | 30% |  |  |  |
| Verdant Shear Rod | 0.1 | 40% |  |  |  |
| View Smasher | 0.25 | 55% |  |  |  |
| Vinefang Rod | -0.11 | 19% |  |  |  |
| Vineweaver Rod | 0.1 | 40% |  |  |  |
| Volcanic Rod | 0.1 | 40% |  |  |  |
| Voyager Rod | 0.08 | 38% |  |  |  |
| Webweaver Rod | 0.03 | 33% |  |  | вики: своя раскраска мини-игры (custom UI), цвета не найдены — калибровать |
| Wicked Fang Rod | 0 | 30% |  |  |  |
| Wildflower Rod | 0.17 | 47% |  |  |  |
| Wind Elemental | 0.055 | 36% |  |  |  |
| Wisdom Rod | -0.02 | 28% |  |  |  |
| Zeus Rod | 0.13 | 43% |  |  |  |
| Zeus's Thundermaul | 0.08 | 38% |  |  |  |
