; =====================================================================
;  REELWISE — авто-рыбалка + авто-оценка (Drowned Appraiser) для Roblox Fisch
;  (бывший Fisch Macro 1.2). AutoHotkey v2. Roblox — на весь экран.
;
;  Вкладка «Рыбалка»: заброс -> Shake (Enter, навигация UI включена в игре) -> подсечка.
;  Вкладка «Оценка»:  жмёт «Can you appraise it again?», читает мутацию (Windows OCR)
;                     и останавливается на нужной.
;
;  Клавиши:  F6 — старт / пауза (после старта окно прячется, в паузе возвращается)    F8 — выход
;    Рыбалка: F1 — цвет рыбы под мышью, F7 — цвет полоски, F3 — тест зрения
;    Оценка:  F1 — точка клика, F2 — область (2 раза), F5 — стандартная область,
;             F3 — прочитать сейчас, F4 — показать рамки
;
;  Настройки сохраняются в settings.ini рядом с программой. Больше ничего на диск не пишется.
;  OCR: Lib\OCR.ahk (MIT, Descolada)
; =====================================================================

#Requires AutoHotkey v2.0
#SingleInstance Force
#Include Lib\OCR.ahk

CoordMode "Mouse", "Screen"
CoordMode "Pixel", "Screen"
CoordMode "ToolTip", "Screen"
SetWorkingDir A_ScriptDir
SendMode "Input"
SetMouseDelay -1
DllCall("SetThreadDpiAwarenessContext", "ptr", -4, "ptr")
DllCall("winmm\timeBeginPeriod", "uint", 1)      ; точный Sleep (1 мс вместо ~16 мс)

global APP_NAME := "Reelwise", APP_VER := "2.2.29"
global INI := A_ScriptDir "\settings.ini"
global ROBLOX := "ahk_exe RobloxPlayerBeta.exe"
global AutoStart := false, QuitAfter := 0, StartTab := ""
; служебные параметры (для проверки): --window заголовок --ini файл --autostart --quit-after сек --tab fish|appraise
for i, a in A_Args {
    switch a {
        case "--window": ROBLOX := A_Args[i + 1]
        case "--ini": INI := A_Args[i + 1]
        case "--autostart": AutoStart := true
        case "--quit-after": QuitAfter := Integer(A_Args[i + 1])
        case "--tab": StartTab := A_Args[i + 1]
    }
}

Ld(sec, key, def) => IniRead(INI, sec, key, def)

; ---------- тема: тёмно-графитовая + мягкая бирюза (спокойнее для глаз, чем чёрный с розовым) ----------
global C_BG := "161B22", C_FIELD := "212833", C_LINE := "2E3744", C_TXT := "E2E8EF", C_MUTED := "99A6B5"
global C_SEC := "BBC5D1", C_SEL := "26313D", C_ON_ACC := "102A29", C_KEYCAP := "49B2A3"
global C_ACC := "5CC8B8", C_ACC_HI := "70D2C3", C_ACC_DIM := "4A9E93", C_HOVER := "2A3442"
global C_WARN := "E3B36A", C_BAD := "E79A9A"

; =============================== НАСТРОЙКИ: РЫБАЛКА ===============================
global BX := Integer(Ld("Bar", "X", Round(A_ScreenWidth * 0.29)))
global BY := Integer(Ld("Bar", "Y", Round(A_ScreenHeight * 0.85)))
global BW := Integer(Ld("Bar", "W", Round(A_ScreenWidth * 0.42)))
global BH := Integer(Ld("Bar", "H", Round(A_ScreenHeight * 0.04)))
global FishColor := Integer(Ld("Colors", "Fish", "0x434B5B"))
global FishVar := Integer(Ld("Colors", "FishVariation", 8))
global BarColor := Integer(Ld("Colors", "Bar", "0xF1F1F1"))
global BarVar := Integer(Ld("Colors", "BarVariation", 18))
global EquipKey := Ld("Cast", "EquipKey", "")
global CastHoldMs := Integer(Ld("Cast", "CastHoldMs", 900))   ; запасной заброс по времени (шкалу не нашли)
global CastPower := Integer(Ld("Cast", "PowerPct", 100))       ; до какой доли шкалы бросать; 100 = Perfect
global ShakeIntervalMs := Integer(Ld("Shake", "EnterIntervalMs", 120))
global ShakeTimeoutMs := Integer(Ld("Shake", "ShakeTimeoutMs", 30000))
global Stiffness := Integer(Ld("Reel", "Stiffness", 6))        ; 1-10: как резко тянуть к рыбе
global Smooth := Integer(Ld("Reel", "Damp", 3))                ; 0-10: гашение раскачки
global AutoTuneOn := Integer(Ld("Reel", "AutoTune", 0))
global FrameMs := Integer(Ld("Reel", "FrameMs", 17))           ; кадр игры (60 FPS)
global GameLagMs := Integer(Ld("Reel", "GameLagMs", 60))       ; через сколько игра реагирует на клик
global BarAccel := Float(Ld("Reel", "BarAccelPx", 650))        ; разгон полоски, px/с²
global HoldBias := Max(0.35, Min(0.65, Float(Ld("Reel", "HoldBias", 0.5))))
global CenterPull := Float(Ld("Reel", "CenterPull", 0.3))      ; запас под рывок к центру (0 = выкл.)
global CenterMaxPx := Float(Ld("Reel", "CenterMaxPx", 40))
global CenterDeadPx := Float(Ld("Reel", "CenterDeadPx", 100))
global ReelEndMs := Integer(Ld("Reel", "ReelEndMs", 1500))
global AfterCatchMs := Integer(Ld("Reel", "AfterCatchMs", 2500))
global AriaMode := Integer(Ld("Rod", "Aria", 0))              ; Pinion's Aria: ноты, своя полоса
; какая удочка в руках: auto — макрос узнаёт сам (обычная ↔ ноты Aria, Duskwire); остальные — ищется только
; мини-игра этой удочки, режимы сами не переключаются (идея владельца 30.11 после ложных мини-игр на Duskwire)
global RODS := ["Авто — узнаёт сама", "Обычная", "Pinion's Aria (ноты)", "Duskwire", "Toxic Spire Rod", "Chasm Stalker", "Dreambreaker", "Oppressor (парирование)"]
global ROD_KEYS := ["auto", "normal", "aria", "dusk", "toxic", "chasm", "dream", "opp"]
global Rod := Ld("Rod", "Name", "auto")
if !RodIdx()
    Rod := "auto"
if (Rod != "auto")
    AriaMode := Rod = "aria" ? 1 : 0
RodIdx() {
    for i, k in ROD_KEYS
        if (k = Rod)
            return i
    return 0
}
; клавиша Special Action из настроек игры (список — как в самой игре; Command на Windows = клавиша Win).
; Нужна удочкам с особым действием (Oppressor — парирование снаряда)
global ACTION_NAMES := ["Space", "Shift (по умолчанию)", "Ctrl", "Alt", "Win (Command ⌘)", "F"]
global ACTION_KEYS := ["Space", "LShift", "LCtrl", "LAlt", "LWin", "f"]
global ActionKey := Ld("Rod", "ActionKey", "LShift")
if !ActionIdx()
    ActionKey := "LShift"
ActionIdx() {
    for i, k in ACTION_KEYS
        if (k = ActionKey)
            return i
    return 0
}
SetActionKey(k) {
    global ActionKey := k
    IniWrite(k, INI, "Rod", "ActionKey")
    try AddLog("Особое действие: " ACTION_NAMES[ActionIdx()])
}
PressAction() => Send("{" ActionKey "}")

; =============================== НАСТРОЙКИ: ОЦЕНКА ===============================
global MUTATIONS := ["Abyssal", "Albino", "Amber", "Big", "Giant", "Bioluminescent", "Boreal"
    , "Coral", "Crimson", "Darkened", "Decayed", "Electric", "Entrenched", "Fallen"
    , "Fossilized", "Frozen", "Glossy", "Greedy", "Gusty", "Hexed", "Honey", "Lunar"
    , "Midas", "Mosaic", "Mourned", "Mythical", "Negative", "Petrified", "Poisoned"
    , "Scorched", "Shiny", "Shrouded", "Silver", "Sparkling", "Spirit", "Translucent", "Vined"]
; по умолчанию — положения для 1920×1080, пересчитанные под любой экран
global ClickX := Integer(Ld("Appraise", "ClickX", Round(A_ScreenWidth * 0.530)))
global ClickY := Integer(Ld("Appraise", "ClickY", Round(A_ScreenHeight * 0.494)))
global RX := Integer(Ld("Appraise", "RegionX", Round(A_ScreenWidth * 0.878)))
global RY := Integer(Ld("Appraise", "RegionY", Round(A_ScreenHeight * 0.685)))
global RW := Integer(Ld("Appraise", "RegionW", Round(A_ScreenWidth * 0.121)))
global RH := Integer(Ld("Appraise", "RegionH", Round(A_ScreenHeight * 0.073)))
global Targets := StrSplit(Ld("Appraise", "Targets", "Mourned"), ",", " `t")
global DelayAfterClick := Integer(Ld("Appraise", "DelayAfterClickMs", 1600))
global DelayBetween := Integer(Ld("Appraise", "DelayBetweenMs", 400))
global MaxAttempts := Integer(Ld("Appraise", "MaxAttempts", 5000))
global UseKey1 := Integer(Ld("Appraise", "PressKey1InsteadOfClick", 0))

; =============================== ОКНО ===============================
global OnTop := Integer(Ld("Window", "OnTop", 1))
global GameHints := Integer(Ld("Window", "GameHints", 1))
global WinX := Ld("Window", "X", ""), WinY := Ld("Window", "Y", "")
global HideOnStart := Integer(Ld("Window", "HideOnStart", 1))   ; прятать окно после старта
; самообновление: релизы GitHub-репозитория (владелец/имя); пусто — не проверять
global UPDATE_REPO := Ld("Update", "Repo", "toshhiit/Reelwise")
global AutoUpdate := Integer(Ld("Update", "Auto", 1)), UpdBusy := false
global ShowSettings := Integer(Ld("Window", "ShowSettings", 1))  ; правая колонка с настройками
global CurTab := StartTab != "" ? StartTab : Ld("Window", "Tab", "fish")

; =============================== СОСТОЯНИЕ ===============================
global Running := false, RunMode := "", Testing := false, Holding := false
global DreamInv := false                          ; Dreambreaker: управление сейчас перевёрнуто (см. DreamFrame)
global FrameGuis := [], AFrameGuis := [], Corner1 := 0
global Casts := 0, Reels := 0, Fails := 0, Attempts := 0, Found := 0
global RunMs := 0, RunStart := 0, ErrCount := 0, TuneLast := "", TunePrev := 0
global PREVIEW_CHARS := 46
global QPF := 0
DllCall("QueryPerformanceFrequency", "int64*", &QPF)
global Cap := 0
global FISH_STD := 0x434B5B, BAR_STD := 0xF1F1F1
; рыба Chasm Stalker — тёмно-красная «таблетка» ровно 127,53,53 (стрелки на зоне 104–118,43–50 — дальше FishVar)
global FISH_CHASM := 0x7F3535, ChasmFish := false
global DuskSeen := 0, DuskStd := 0
global DuskRow := -1                              ; строка снимка, где зона Duskwire была в прошлый раз
global DuskW := 0, DuskWKey := "", DuskShots := 0, DuskLost := 0  ; ширина целой зоны Duskwire (узнаётся сама), снимки обрывков
global DuskMode := false                          ; Duskwire: зона тёмная, рыба белая — см. SenseDusk
global FISH_BLEND := -1                            ; «серый→фиолетовый» Toxic Spire Rod — см. NearFish
; края дорожки (экранные x), узнаются по ходу ловли и помнятся до смены области/режима — см. WallLearn
global WallL := "", WallR := "", WallKey := "", WallCL := 1e9, WallNL := 0, WallCR := -1e9, WallNR := 0
global WALL_REST := 0.5
global ShakeClicks := 0                            ; сколько раз кнопку SHAKE нажали мышью (см. FindShake)
global DUSK_ACCEL := 1070, DUSK_LAG_MS := 200      ; Duskwire: разгон зоны px/с² и задержка ответа игры (см. Reel)
global Decoys := [], DecoyKey := ""               ; места ложной «рыбы» (x в кадре полосы) — см. DecoyLearn
global Sess := 0                                   ; итог текущего запуска — SessionStart/SessionSummary
global CalibLeft := 0                              ; сколько рыб ещё калибровать (F10) — CalibrateNext
global LastFx := "", LastFxMiss := 99, LearnF := [], LearnB := [], LearnP := [], LearnLast := 0
global ReelStartMs := 0, AriaTrack := false                          ; дорожка Aria видна в последнем кадре
global AriaTop := 800                              ; сколько строк над полосой захватываем (до y≈120 экрана)
; строка y≈130 (dy 788) добавлена 24.11: с двумя верхними строками y≈200/350 нота подтверждалась лишь за ~0,72 с
; до приземления, и зона не успевала перегнаться на 300+ px (2 промаха). Теперь подтверждение за ~1,1 с
global NoteRows := [788, 718, 568, 418, 268, 118], NotePend := [], NotePrev := [[], [], [], [], [], []], NoteGot := 0, NoteMiss := 0, TestNow := ""
; Oppressor — см. SenseOpp / OppStep
global OppY := -1, OppLost := 0, OppLocT := 0, OppMark := 0, OppBall := [], OppRed := false, OppTall := false
global OppTL := 0, OppTR := 0, Opp := 0, OppParry := 0, OppMiss := 0, OppZW := 0, OppWhy := "", OppDbgT := 0

; самопроверка распознавания: --selftest картинка.png x y w h out.txt
if (A_Args.Length >= 7 && A_Args[1] = "--selftest") {
    SelfTest()
    ExitApp
}
; самопроверка зрения рыбалки на записанных кадрах: --fishtest список.txt out.txt
; (полоса — из settings.ini, координаты внутри картинки)
global TestMode := A_Args.Length >= 3 && A_Args[1] = "--fishtest"
if TestMode {
    FishSelfTest(A_Args[2], A_Args[3])
    ExitApp
}

global Btns := Map(), Toggles := Map(), TabCtl := Map("fish", [], "appraise", [], "common", []), RightCtl := Map(), BuildCol := "L"
BuildGui()
SaveSettings()
OnError(HandleError)
SetTimer(HoverTick, 60)
ShowTab(CurTab)
AddLog(APP_NAME " " APP_VER " запущен")
; подобранные цвета испортились (04.12: рыба 0xF1F1F1 = цвет зоны, «на рыбе» 0–40%) — вернуть стандарт
if (ColorsPoisoned(FishColor, BarColor)) {
    FishColor := FISH_STD, BarColor := BAR_STD
    SaveSettings()
    AddLog("Подобранные цвета рыбы и полоски были испорчены (рыба белая / как полоска) — вернул стандартные")
}
if AutoUpdate {
    SetTimer(() => CheckUpdate(true), -3000)      ; при запуске
    SetTimer(UpdateTick, 3 * 3600 * 1000)         ; и раз в 3 часа, если не рыбачим
}
if AutoStart
    SetTimer(ToggleRun, -1500)
if QuitAfter
    SetTimer(Quit, -QuitAfter * 1000)

; ============================================================================
;                                   ОКНО
; ============================================================================
BuildGui() {
    global G, StatusTxt, StatusDot, StatsTxt, BtnStart, BtnTest, TabFish, TabApp, TabIndF, TabIndA, LogBox, FooterTxt, BtnGear, ColLine
    global PrevFish, PrevBar, SeeTxt, RegionTxt, DdRod, AriaHint
    global EdCast, EdKp, EdKd, EdShake, EdAfter, EdLag, EdEquip, TgAuto, SlPower, PowerTxt
    global ATextTxt, AMutTxt, AInfoTxt, ACoordTxt, EdTargets, EdDelay1, EdDelay2, EdMax, TgKey1
    global TgTop, TgHints, TgHide, TgUpd, BuildCol

    ; Дизайн v1 (docs/design-v1, 30.11): колонки по 450 px, поля 20 px, сетка 4 px. Координаты — клиентская область.
    ; Слева — главное: вкладки, статус, Старт/Тест, удочка, что видит макрос, журнал.
    ; Справа — настройки; «Настройки» прячет правую колонку, и окно становится узким.
    L := 20, CW := 410, R := 470, RW := 410, R2 := 682
    G := Gui((OnTop ? "+AlwaysOnTop " : "") "-MaximizeBox -DPIScale", APP_NAME)
    G.BackColor := C_BG
    G.MarginX := 20, G.MarginY := 16
    G.OnEvent("Close", (*) => Quit())
    G.SetFont("s10 c" C_TXT, "Segoe UI")

    ; ===================== левая колонка =====================
    BuildCol := "L"
    logo := A_ScriptDir "\assets\logo36.png"
    if FileExist(logo)
        G.Add("Picture", "x" L " y20 w36 h36", logo)
    G.SetFont("s16 norm c" C_TXT, "Segoe UI Semibold")
    G.Add("Text", "x68 y14 w220 h28 BackgroundTrans", APP_NAME)
    G.SetFont("s9 norm c" C_MUTED, "Segoe UI")
    G.Add("Text", "x68 y42 w220 h18 BackgroundTrans", "для Fisch · v" APP_VER)
    G.SetFont("s10 norm", "Segoe UI Semibold")
    BtnGear := MkBtn(310, 20, 120, 32, "Настройки", (*) => ToggleSettings(), "ghost")

    ; вкладки: выбранная — подложка полей и бирюзовая линия 2 px под ней (линия отдельно, не поверх кнопки)
    TabFish := MkBtn(L, 76, 202, 34, "Рыбалка", (*) => ShowTab("fish"), "tab")
    TabApp := MkBtn(228, 76, 202, 34, "Оценка", (*) => ShowTab("appraise"), "tab")
    TabIndF := G.Add("Text", "x" (L + 12) " y110 w178 h2 Background" C_ACC, "")
    TabIndA := G.Add("Text", "x240 y110 w178 h2 Background" C_ACC, "")

    StatusDot := G.Add("Text", "x" L " y140 w6 h6 Background" C_MUTED, "")
    RoundCorners(StatusDot, 6)
    G.SetFont("s12 norm c" C_TXT, "Segoe UI Semibold")
    StatusTxt := G.Add("Text", "x36 y128 w394 h28 +0x200 BackgroundTrans", "")
    G.SetFont("s9 norm c" C_MUTED, "Segoe UI")
    StatsTxt := G.Add("Text", "x" L " y164 w" CW " h16 BackgroundTrans", "")
    G.SetFont("s10 norm", "Segoe UI Semibold")
    BtnStart := MkBtn(L, 192, 278, 48, "Старт", (*) => ToggleRun(), "main", "F6")
    BtnTest := MkBtn(310, 192, 120, 48, "Тест", (*) => (CurTab = "fish" ? ToggleTest() : ATest()), "ghost", "F3")

    T := "fish"
    G.SetFont("s10 norm c" C_TXT, "Segoe UI")
    Add(T, "Text", "x" L " y260 w64 h32 +0x200 BackgroundTrans", "Удочка")
    DdRod := Add(T, "DropDownList", "x96 y260 w334 R8 Choose" RodIdx() " Background" C_FIELD, RODS)
    DdRod.OnEvent("Change", (*) => SetRod(ROD_KEYS[DdRod.Value]))
    try DllCall("uxtheme\SetWindowTheme", "ptr", DdRod.Hwnd, "str", "DarkMode_CFD", "ptr", 0)   ; тёмный список (Win 10/11)
    try SendMessage(0x153, -1, 24, DdRod)            ; CB_SETITEMHEIGHT: высота закрытого списка ~32 px
    G.SetFont("s9 norm c" C_MUTED, "Segoe UI")
    AriaHint := Add(T, "Text", "x" L " y300 w" CW " h16 BackgroundTrans", "")
    UpdateAriaHint()
    Hdr(T, "Что видит макрос", L, 324, CW, false)
    G.SetFont("s9 norm c" C_MUTED, "Segoe UI")
    Add(T, "Text", "x" L " y348 w56 h16 BackgroundTrans", "Рыба")
    Add(T, "Text", "x" L " y372 w56 h16 BackgroundTrans", "Полоса")
    ; полоски — по три куска встык (фон | метка | фон), без наложения элементов друг на друга
    PrevFish := PrevStrip(T, 352, C_ACC), PrevBar := PrevStrip(T, 376, C_SEC)
    G.SetFont("s9 norm c" C_MUTED, "Segoe UI")
    SeeTxt := Add(T, "Text", "x" L " y396 w" CW " h16 BackgroundTrans", "Нет данных · F3 во время мини-игры")
    UpdatePreview("", 0)

    T := "appraise"
    Hdr(T, "Что прочитано", L, 260, CW, false)
    G.SetFont("s10 norm c" C_TXT, "Segoe UI")
    ATextTxt := Add(T, "Text", "x" L " y292 w" CW " h36 +0x200 Background" C_FIELD, "   —")
    RoundCorners(ATextTxt, 8)
    G.SetFont("s16 norm c" C_TXT, "Segoe UI Semibold")
    AMutTxt := Add(T, "Text", "x" L " y344 w" CW " h32 BackgroundTrans", "Мутация: —")
    G.SetFont("s9 norm c" C_MUTED, "Segoe UI")
    AInfoTxt := Add(T, "Text", "x" L " y388 w" CW " h20 BackgroundTrans", "")

    Hdr("", "Журнал", L, 428, CW, false)
    G.SetFont("s9 norm", "Segoe UI")
    ; время и сообщение — колонками через табуляцию (LBS_USETABSTOPS)
    LogBox := G.Add("ListBox", "x" L " y456 w" CW " h80 0x100 0x80 -E0x200 Background" C_FIELD " c" C_SEC)
    try SendMessage(0x1A0, 0, 20, LogBox)            ; LB_SETITEMHEIGHT: строка 20 px
    stops := Buffer(8), NumPut("int", 6, stops, 0), NumPut("int", 44, stops, 4)
    SendMessage(0x192, 2, stops.Ptr, LogBox)         ; LB_SETTABSTOPS (диалоговые единицы)
    RoundCorners(LogBox, 8)
    G.SetFont("s9 norm c" C_MUTED, "Segoe UI")
    FooterTxt := G.Add("Text", "x" L " y548 w" CW " h16 BackgroundTrans", "")

    ; ===================== правая колонка (настройки) =====================
    BuildCol := "R"
    ColLine := Add("common", "Text", "x450 y20 w1 h540 Background" C_LINE, "")

    T := "fish"
    Hdr(T, "Полоса мини-игры", R, 20, RW)
    G.SetFont("s10 norm", "Segoe UI Semibold")
    Push(T, MkBtn(R, 60, 198, 32, "Выделить полосу", (*) => SelectRegion(), "ghost"))
    Push(T, MkBtn(R2, 60, 198, 32, "По умолчанию", (*) => DefaultRegion(), "ghost"))
    G.SetFont("s9 norm c" C_MUTED, "Segoe UI")
    RegionTxt := Add(T, "Text", "x" R " y104 w" RW " h16 BackgroundTrans", "")
    Add(T, "Text", "x" R " y124 w" RW " h16 BackgroundTrans", "Цвета подбираются автоматически")

    Hdr(T, "Параметры", R, 148, RW)
    EdCast := Field(T, R, 188, "Заброс, мс", CastHoldMs)
    EdAfter := Field(T, R2, 188, "После улова, мс", AfterCatchMs)
    EdKp := Field(T, R, 228, "Жёсткость (1–10)", Stiffness)
    EdKd := Field(T, R2, 228, "Гашение (0–10)", Smooth)
    EdShake := Field(T, R, 268, "Ждать Shake, с", ShakeTimeoutMs // 1000)
    EdLag := Field(T, R2, 268, "Задержка игры, мс", GameLagMs)
    EdEquip := Field(T, R, 308, "Слот удочки", EquipKey, false)
    TgAuto := MkToggle(T, R2, 308, 198, "Автоподстройка", AutoTuneOn, (*) => ApplySettings(), 32)
    G.SetFont("s9 norm c" C_TXT, "Segoe UI")
    Add(T, "Text", "x" R " y348 w126 h32 +0x200 BackgroundTrans", "Особое действие")
    G.SetFont("s10 norm c" C_TXT, "Segoe UI")
    DdAction := Add(T, "DropDownList", "x" (R + 134) " y348 w" (RW - 134) " R6 Choose" ActionIdx() " Background" C_FIELD, ACTION_NAMES)
    DdAction.OnEvent("Change", (*) => SetActionKey(ACTION_KEYS[DdAction.Value]))
    try DllCall("uxtheme\SetWindowTheme", "ptr", DdAction.Hwnd, "str", "DarkMode_CFD", "ptr", 0)
    try SendMessage(0x153, -1, 24, DdAction)
    G.SetFont("s9 norm c" C_MUTED, "Segoe UI")
    Add(T, "Text", "x" R " y388 w" RW " h16 BackgroundTrans", "Shake: Enter, навигация — \ · пустой слот — удочка уже в руке")
    ; сила заброса: макрос смотрит на шкалу и отпускает на нужной доле; 100% = Perfect
    G.SetFont("s10 norm c" C_TXT, "Segoe UI Semibold")
    Add(T, "Text", "x" R " y412 w200 h20 BackgroundTrans", "Сила заброса")
    G.SetFont("s9 norm c" C_SEC, "Segoe UI")
    PowerTxt := Add(T, "Text", "x680 y412 w200 h20 Right BackgroundTrans", "")
    SlPower := Add(T, "Slider", "x" (R - 4) " y434 w" (RW + 8) " h24 Range10-100 TickInterval10 Line5 Page10 NoTicks Background" C_BG, CastPower)
    SlPower.OnEvent("Change", (*) => (ApplySettings(), UpdatePowerTxt()))
    UpdatePowerTxt()

    T := "appraise"
    Hdr(T, "Область оценки", R, 20, RW)
    G.SetFont("s10 norm", "Segoe UI Semibold")
    Push(T, MkBtn(R, 60, 198, 32, "Точка клика  F1", (*) => AHint("click"), "ghost"))
    Push(T, MkBtn(R2, 60, 198, 32, "Область текста  F2", (*) => AHint("region"), "ghost"))
    Push(T, MkBtn(R, 104, 198, 32, "По умолчанию  F5", (*) => ADefaultRegion(), "ghost"))
    Push(T, MkBtn(R2, 104, 198, 32, "Показать рамки  F4", (*) => AToggleFrames(), "ghost"))
    G.SetFont("s9 norm c" C_MUTED, "Segoe UI")
    ACoordTxt := Add(T, "Text", "x" R " y148 w" RW " h16 BackgroundTrans", "")
    Add(T, "Text", "x" R " y168 w" RW " h16 BackgroundTrans", "F2: левый верхний → правый нижний угол «Mutation Changed»")
    Hdr(T, "Параметры", R, 204, RW)
    G.SetFont("s9 norm c" C_TXT, "Segoe UI")
    Add(T, "Text", "x" R " y244 w" RW " h16 BackgroundTrans", "Искать мутации через запятую")
    G.SetFont("s10 norm c" C_TXT, "Segoe UI")
    EdTargets := Add(T, "Edit", "x" R " y268 w" RW " h32 Multi -WantReturn -VScroll -E0x200 Background" C_FIELD " c" C_TXT, JoinArr(Targets, ", "))
    PadEdit(EdTargets, 12)
    RoundCorners(EdTargets, 8)
    EdTargets.OnEvent("Change", (*) => ApplySettings())
    EdDelay1 := Field(T, R, 320, "Пауза после клика", DelayAfterClick)
    EdDelay2 := Field(T, R2, 320, "Пауза между, мс", DelayBetween)
    EdMax := Field(T, R, 360, "Лимит попыток", MaxAttempts)
    TgKey1 := MkToggle(T, R2, 360, 198, "Жать 1 вместо клика", UseKey1, (*) => ApplySettings(), 32)
    G.SetFont("s9 norm c" C_MUTED, "Segoe UI")
    Add(T, "Text", "x" R " y408 w" RW " h16 BackgroundTrans", "Паузы указаны в миллисекундах")

    T := "common"
    Hdr(T, "Окно", R, 472, RW)
    TgHide := MkToggle(T, R, 508, 198, "Прятать после старта", HideOnStart, (*) => ApplySettings())
    TgTop := MkToggle(T, R2, 508, 198, "Поверх игры", OnTop, (*) => ApplySettings())
    TgHints := MkToggle(T, R, 540, 198, "Подсказки в игре", GameHints, (*) => ApplySettings())
    TgUpd := MkToggle(T, R2, 540, 198, "Автообновление", AutoUpdate, (*) => ApplySettings())
    BuildCol := "L"

    UpdateCalibInfo(), UpdateACoords()
    pos := (WinX != "" && WinY != "") ? "x" Max(0, Min(Integer(WinX), A_ScreenWidth - 460)) " y" Max(0, Min(Integer(WinY), A_ScreenHeight - 600)) " " : ""
    G.Show(pos "w" (ShowSettings ? 900 : 450) " h570")
    BtnLabel(BtnStart, "Старт"), BtnLabel(BtnTest, "Тест")     ; плашки F6/F3 — по ширине текста (после Show)
    SetAppIcon()
    ; тёмный заголовок окна и бирюзовая рамка (Windows 10/11; цвет в DWM — 0x00BBGGRR)
    DllCall("dwmapi\DwmSetWindowAttribute", "ptr", G.Hwnd, "int", 20, "int*", 1, "int", 4)
    DllCall("dwmapi\DwmSetWindowAttribute", "ptr", G.Hwnd, "int", 34, "int*", 0x93A04A, "int", 4)
    DllCall("dwmapi\DwmSetWindowAttribute", "ptr", G.Hwnd, "int", 35, "int*", 0x221B16, "int", 4)
    DllCall("dwmapi\DwmSetWindowAttribute", "ptr", G.Hwnd, "int", 33, "int*", 2, "int", 4)   ; скруглённые углы окна (Win 11)
    LogBox.Focus()                                   ; чтобы поле ввода не было выделено при старте
    Repaint()
}
; перерисовать окно целиком: после показа/скрытия элементов и плашек F6/F3 оставались следы старой отрисовки
Repaint() => DllCall("RedrawWindow", "ptr", G.Hwnd, "ptr", 0, "ptr", 0, "uint", 0x0485)
; полоска «что видит макрос» 346×8 из трёх кусков: фон | метка | фон
PrevStrip(tab, y, col) {
    a := Add(tab, "Text", "x84 y" y " w346 h8 Background" C_FIELD, "")
    m := Add(tab, "Text", "x430 y" y " w0 h8 Background" col, "")
    b := Add(tab, "Text", "x430 y" y " w0 h8 Background" C_FIELD, "")
    return {a: a, m: m, b: b, y: y}
}
SetStrip(s, l, r) {                                  ; метка от l до r (0…346), l = -1 — пусто
    if (l < 0)
        l := 346, r := 346
    l := Max(0, Min(346, Round(l))), r := Max(l, Min(346, Round(r)))
    s.a.Move(84, s.y, l, 8), s.m.Move(84 + l, s.y, r - l, 8), s.b.Move(84 + r, s.y, 346 - r, 8)
}
; поле ввода с отступами (многострочное без переноса: так можно задать отступ и выровнять текст по середине)
PadEdit(e, padX) {
    e.GetPos(, , &w, &h)
    rc := Buffer(16), NumPut("int", padX, "int", (h - 20) // 2, "int", w - padX, "int", h, rc)
    SendMessage(0xB3, 0, rc.Ptr, e)                  ; EM_SETRECT
}
; ширина текста шрифтом элемента, px
TextW(ctl, s) {
    hdc := DllCall("GetDC", "ptr", ctl.Hwnd, "ptr")
    old := DllCall("SelectObject", "ptr", hdc, "ptr", SendMessage(0x31, 0, 0, ctl), "ptr")   ; WM_GETFONT
    sz := Buffer(8, 0)
    DllCall("GetTextExtentPoint32W", "ptr", hdc, "str", s, "int", StrLen(s), "ptr", sz)
    DllCall("SelectObject", "ptr", hdc, "ptr", old), DllCall("ReleaseDC", "ptr", ctl.Hwnd, "ptr", hdc)
    return NumGet(sz, 0, "int")
}
; подпись кнопки с плашкой клавиши: «слово  [F6]» по центру кнопки (разрыв 12 px, плашка 28×22)
BtnLabel(btn, word) {
    b := Btns[btn.Hwnd]
    if !b.kids.Length {
        btn.Text := word
        return
    }
    k := b.kids[1], sp := Max(1, TextW(btn, " ")), n := Ceil(40 / sp)
    pad := ""
    loop n
        pad .= " "
    btn.Text := word pad
    btn.GetPos(&bx, &by, &bw, &bh)
    tw := TextW(btn, word)
    k.Move(bx + (bw - tw - n * sp) // 2 + tw + 12, by + (bh - 22) // 2)
    k.Redraw()
}

UpdateAriaHint() {
    AriaHint.Text := Rod = "auto" ? "Сама: обычная, ноты Aria, Duskwire" (AriaMode ? " · сейчас ноты" : DuskMode ? " · сейчас Duskwire" : "")
        : Rod = "aria" ? "Зона ловит падающие ноты, рыба — ближе к центру зоны."
        : Rod = "dusk" ? "Зона тёмная, рыба белая."
        : Rod = "toxic" ? "Рыба бывает фиолетовой — узнаю весь перелив."
        : Rod = "chasm" ? "Зона красная, рыба тёмно-красная."
        : Rod = "dream" ? "После 40% кнопка работает наоборот — замечаю сам и жму наоборот."
        : Rod = "opp" ? "Отбиваю снаряды клавишей «Особое действие» (Настройки)."
        : "Обычная подсечка: зона держится на рыбе."
}
; выбор удочки в окне
SetRod(k) {
    global Rod, DuskMode
    Rod := k, DuskMode := false
    if (k != "auto")
        SetAriaMode(k = "aria")
    IniWrite(k, INI, "Rod", "Name")
    UpdateAriaHint()
    try AddLog("Удочка: " RODS[RodIdx()])
}

; «⚙ Настройки»: показать/спрятать правую колонку (окно 900 ↔ 460 px)
ToggleSettings() {
    global ShowSettings
    ShowSettings := !ShowSettings
    ShowTab(CurTab)
    G.Show("NA w" (ShowSettings ? 900 : 450))
    Repaint()
    try IniWrite(ShowSettings, INI, "Window", "ShowSettings")
}

; иконка окна и трея; в трее — «Показать окно» (окно прячется после старта)
SetAppIcon() {
    ico := A_ScriptDir "\assets\reelwise.ico"
    if FileExist(ico) {
        TraySetIcon(ico)
        for sz in [[16, 0], [32, 1]] {
            h := DllCall("LoadImage", "ptr", 0, "str", ico, "uint", 1, "int", sz[1], "int", sz[1], "uint", 0x10, "ptr")
            if h
                SendMessage(0x80, sz[2], h, G)           ; WM_SETICON: 0 — маленькая, 1 — большая
        }
    }
    A_IconTip := APP_NAME
    A_TrayMenu.Delete()
    A_TrayMenu.Add("Показать окно", (*) => ShowWindow())
    A_TrayMenu.Add("Старт / пауза   F6", (*) => ToggleRun())
    A_TrayMenu.Add("Проверить обновления", (*) => CheckUpdate(false))
    A_TrayMenu.Add()
    A_TrayMenu.Add("Выход   F8", (*) => Quit())
    A_TrayMenu.Default := "Показать окно"
    A_TrayMenu.ClickCount := 1
}
ShowWindow() {
    G.Show("NA")                                     ; без фокуса: не отнимать клавиатуру у игры
}

; --- элементы оформления ---
Add(tab, type, opts, text := "") {
    c := G.Add(type, opts, text)
    Push(tab, c)
    return c
}
; tab: "fish" / "appraise" — видно на своей вкладке, "common" — всегда; "" — не прячется никогда.
; Всё, что создано в правой колонке, прячется вместе с настройками
Push(tab, c) {
    if (tab != "")
        TabCtl[tab].Push(c)
    if (BuildCol = "R")
        RightCtl[c.Hwnd] := true
    return c
}
Hdr(tab, title, x, y, w, line := true) {
    G.SetFont("s10 norm c" C_SEC, "Segoe UI Semibold")
    Add(tab, "Text", "x" x " y" y " w" w " h20 BackgroundTrans", title)
    if line
        Add(tab, "Text", "x" x " y" (y + 28) " w" w " h1 Background" C_LINE, "")
}
; скруглить углы элемента (регион окна элемента; фон под ним — фон окна)
RoundCorners(c, r) {
    c.GetPos(, , &w, &h)
    rgn := DllCall("CreateRoundRectRgn", "int", 0, "int", 0, "int", w + 1, "int", h + 1, "int", r, "int", r, "ptr")
    DllCall("SetWindowRgn", "ptr", c.Hwnd, "ptr", rgn, "int", 1)
}
; подпись + поле ввода (числовое по умолчанию)
Field(tab, x, y, label, value, numeric := true) {
    G.SetFont("s9 norm c" C_TXT, "Segoe UI")
    Add(tab, "Text", "x" x " y" y " w126 h32 +0x200 BackgroundTrans", label)
    G.SetFont("s10 norm c" C_TXT, "Segoe UI")
    e := Add(tab, "Edit", "x" (x + 134) " y" y " w64 h32 Multi -WantReturn -VScroll Right -E0x200 " (numeric ? "Number " : "Limit1 ")
        . "Background" C_FIELD " c" C_TXT, value)
    PadEdit(e, 8)
    RoundCorners(e, 8)
    e.OnEvent("Change", (*) => ApplySettings())
    return e
}
; плоская кнопка со скруглёнными углами: main — акцентная, ghost — тёмная, tab — вкладка
MkBtn(x, y, w, h, label, fn, kind, key := "") {
    bg := kind = "main" ? C_ACC : kind = "tab" ? C_BG : C_FIELD
    fg := kind = "main" ? C_ON_ACC : kind = "tab" ? C_MUTED : C_TXT
    hov := kind = "main" ? C_ACC_HI : C_HOVER
    c := G.Add("Text", Format("x{} y{} w{} h{} Center +0x200 Background{} c{}", x, y, w, h, bg, fg), label)
    c.OnEvent("Click", fn)
    RoundCorners(c, 12)
    b := {ctl: c, bg: bg, hov: hov, fg: fg, kids: []}
    Btns[c.Hwnd] := b
    if (key != "") {
        c.Opt("+0x4000000")                          ; WS_CLIPSIBLINGS: кнопка не закрашивает плашку
        G.SetFont("s9 norm c" (kind = "main" ? C_ON_ACC : C_TXT), "Segoe UI Semibold")
        k := G.Add("Text", Format("x{} y{} w28 h22 Center +0x200 Background{}", x + w - 40, y + (h - 22) // 2
            , kind = "main" ? C_KEYCAP : C_LINE), key)
        RoundCorners(k, 8)
        k.OnEvent("Click", fn)
        DllCall("SetWindowPos", "ptr", k.Hwnd, "ptr", 0, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x13)   ; наверх
        b.kids.Push(k), Btns[k.Hwnd] := b
    }
    return c
}
SetBtnColors(c, bg, fg, hov) {
    b := Btns[c.Hwnd]
    b.bg := bg, b.fg := fg, b.hov := hov
    c.Opt("+Background" bg " c" fg), c.Redraw()
    for k in b.kids
        k.Redraw()
}
; переключатель: подпись слева, тумблер справа (картинки assets\switch_on/off.png); клик по любому
MkToggle(tab, x, y, w, label, val, fn, h := 20) {
    G.SetFont("s9 norm c" C_TXT, "Segoe UI")
    lbl := Add(tab, "Text", Format("x{} y{} w{} h{} +0x200 BackgroundTrans", x, y, w - 44, h), label)
    pic := Add(tab, "Picture", Format("x{} y{} w36 h20", x + w - 36, y + (h - 20) // 2), SwitchImg(val))
    t := {lbl: lbl, pic: pic, val: val ? 1 : 0}
    Toggles[lbl.Hwnd] := t, Toggles[pic.Hwnd] := t
    lbl.OnEvent("Click", (*) => (FlipToggle(lbl), fn()))
    pic.OnEvent("Click", (*) => (FlipToggle(lbl), fn()))
    return lbl
}
SwitchImg(on) => A_ScriptDir "\assets\sw36_" (on ? "on" : "off") ".png"
FlipToggle(c) {
    t := Toggles[c.Hwnd]
    t.val := !t.val
    t.pic.Value := SwitchImg(t.val)
}
TgVal(c) => Toggles[c.Hwnd].val

; Края дорожки. Стенка = место, где зона стоит (±2 px), хотя последние 6 кадров макрос давил в её сторону
; (к левой — отпущено ≥5 из 6, к правой — нажато ≥5 из 6); 4 таких кадра — стенка. Помним на весь запуск:
; проверка на 400 записанных рыбах (29.11) — так 0 ложных стенок, а «с нуля в каждой рыбе» 36% ложных
; (в начале подсечки зона стоит на месте). Предохранитель: рыба всегда внутри дорожки — рыба дальше
; «стенки» значит стенка ложная, забываем её.
WallLearn(fx, bar, hist) {
    global WallL, WallR, WallKey, WallCL, WallNL, WallCR, WallNR
    static zls := [], zrs := []
    k := BX "_" BW "_" AriaMode
    if (k != WallKey)
        WallKey := k, WallL := "", WallR := "", WallCL := 1e9, WallNL := 0, WallCR := -1e9, WallNR := 0, zls := [], zrs := []
    if (WallL != "" && fx < WallL - 4)
        WallL := "", WallCL := 1e9, WallNL := 0
    if (WallR != "" && fx > WallR + 4)
        WallR := "", WallCR := -1e9, WallNR := 0
    zl := bar[1], zr := bar[2]
    zls.Push(zl), zrs.Push(zr)
    if (zls.Length > 4)
        zls.RemoveAt(1), zrs.RemoveAt(1)
    if (zl < WallCL - 2)
        WallCL := zl, WallNL := 0
    if (zr > WallCR + 2)
        WallCR := zr, WallNR := 0
    n := hist.Length
    if (n < 6 || zls.Length < 4)
        return
    pressed := 0
    Loop 6
        pressed += hist[n - A_Index + 1][2]
    known := WallL != "" && WallR != ""
    if (zl <= WallCL + 2 && pressed <= 1 && Abs(zl - zls[1]) <= 1 && ++WallNL >= 4 && WallL != WallCL)
        WallL := WallCL
    if (zr >= WallCR - 2 && pressed >= 5 && Abs(zr - zrs[1]) <= 1 && ++WallNR >= 4 && WallR != WallCR)
        WallR := WallCR
    if (!known && WallL != "" && WallR != "")
        AddLog("Края дорожки найдены: " Round(WallL) "–" Round(WallR) " (зона больше не бьётся о стенки)")
}

; Ложная «рыба» — край дорожки того же цвета, что рыба. Ночь 30.11 (фиолетовая локация): подобранный
; цвет рыбы «уехал» к фиолетовому, рыбой стал край дорожки (x≈1355), 12 рыб сорвались с «на рыбе» 1–15%.
; Настоящая рыба не бывает за зоной, когда зона 600 мс стоит у стенки и макрос всё это время давит в её
; сторону. Такое место запоминаем до смены области/режима и рыбой больше не считаем — тогда рыбы «нет»,
; и цвет подбирается заново по линии внутри зоны. Проверка на 341 записанной рыбе: 0 срабатываний
; на 299 хороших (на рыбе ≥80%), 36 из 42 плохих (<30%).
DecoyLearn(fx, bar, hist, now, t0) {
    global Decoys, DecoyKey
    static buf := [], fishT := ""
    if (t0 != fishT)
        fishT := t0, buf := []
    IsDecoy(0)                                       ; сброс при смене области/режима
    buf.Push([now, fx, bar[1], bar[2]])
    while (buf[1][1] < now - 600)
        buf.RemoveAt(1)
    n := hist.Length
    if (n < 6 || buf.Length < 6 || buf[1][1] > now - 520)
        return
    zmin := 1e9, zmax := -1e9, fmin := 1e9, fmax := -1e9, outR := true, outL := true
    for b in buf {
        zmin := Min(zmin, b[3]), zmax := Max(zmax, b[3]), fmin := Min(fmin, b[2]), fmax := Max(fmax, b[2])
        outR := outR && b[2] > b[4] + 2, outL := outL && b[2] < b[3] - 2
    }
    if (zmax - zmin > 2 || fmax - fmin > 3)
        return
    pr := 0
    Loop 6
        pr += hist[n - A_Index + 1][2]
    if (!((pr = 6 && outR) || (pr = 0 && outL)) || IsDecoy(fx - BX))
        return
    Decoys.Push(fx - BX), buf := []
    AddLog("Ложная «рыба» у края дорожки (x " Round(fx) ") — больше её рыбой не считаю")
}
IsDecoy(x) {
    global Decoys, DecoyKey
    k := BX "_" BW "_" AriaMode "_" (Rod = "dusk" || DuskMode)
    if (k != DecoyKey)
        DecoyKey := k, Decoys := []
    for d in Decoys
        if (Abs(x - d) <= 5)
            return true
    return false
}

; снимок всего экрана в PNG (GDI+) — чтобы потом увидеть, что мешало
SaveScreen(path) {
    w := A_ScreenWidth, h := A_ScreenHeight
    sdc := DllCall("GetDC", "ptr", 0, "ptr"), mdc := DllCall("CreateCompatibleDC", "ptr", sdc, "ptr")
    hb := DllCall("CreateCompatibleBitmap", "ptr", sdc, "int", w, "int", h, "ptr")
    old := DllCall("SelectObject", "ptr", mdc, "ptr", hb, "ptr")
    DllCall("BitBlt", "ptr", mdc, "int", 0, "int", 0, "int", w, "int", h, "ptr", sdc, "int", 0, "int", 0, "uint", 0xCC0020)
    DllCall("SelectObject", "ptr", mdc, "ptr", old)
    DllCall("DeleteDC", "ptr", mdc), DllCall("ReleaseDC", "ptr", 0, "ptr", sdc)
    DllCall("LoadLibrary", "str", "gdiplus", "ptr")
    si := Buffer(24, 0), NumPut("uint", 1, si), tok := 0, bmp := 0
    DllCall("gdiplus\GdiplusStartup", "ptr*", &tok, "ptr", si, "ptr", 0)
    DllCall("gdiplus\GdipCreateBitmapFromHBITMAP", "ptr", hb, "ptr", 0, "ptr*", &bmp)
    clsid := Buffer(16), DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)
    r := DllCall("gdiplus\GdipSaveImageToFile", "ptr", bmp, "wstr", path, "ptr", clsid, "ptr", 0)
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp), DllCall("gdiplus\GdiplusShutdown", "ptr", tok)
    DllCall("DeleteObject", "ptr", hb)
    return r = 0 && FileExist(path) != ""
}

; Калибровка для тренажёра (F10): у следующих 3 рыб первые 3 с полоской управляет не регулятор, а случайный
; рисунок нажатий 40–260 мс. Так нажатия не зависят от положения зоны, и по reel_log.csv можно честно
; измерить задержку игры, разгон и трение зоны (по обычным записям нельзя — регулятор сам реагирует на зону)
CalibrateNext() {
    global CalibLeft := 3
    SoundBeep(1000, 120)
    AddLog("Калибровка: у следующих 3 рыб первые 3 с — случайные нажатия (рыба может сорваться). "
        . "Запись — reel_log.csv, строки «# рыба … калибровка»")
}

; ---------------------------------------------------------------------
;  Perfect cast: шкала силы заброса (перенос fisch_macro/cast.py из Python 2.5, калибровка 21–23.11).
;  Шкала — вертикальная, по бокам чёрные столбцы рамки (1–2 px), внутри снизу белая заливка (>160),
;  пустая часть серая/тёмная. Высота 77–215 px (зависит от камеры). Заливка качается: ~0,6 с до полной.
;  Функции работают с буфером BGRA (w×h, строки сверху вниз) — так их можно проверить на сохранённых кадрах.
; ---------------------------------------------------------------------
CastDark(p) => ((p >> 16) & 0xFF) < 40 && ((p >> 8) & 0xFF) < 40 && (p & 0xFF) < 40
CastLum(p) => (((p >> 16) & 0xFF) + ((p >> 8) & 0xFF) + (p & 0xFF)) / 3

; найти шкалу: -> {xl, xr, y0, y1} (рамка слева/справа, верх/низ внутри буфера) или 0
CastFind(bits, w, h, minH := 40) {
    hits := Map()
    y := 2
    while (y < h - 2) {
        base := bits + y * w * 4, x := 0
        while (x < w - 16) {
            if CastDark(NumGet(base, x * 4, "uint")) && !CastDark(NumGet(base, (x + 1) * 4, "uint")) {
                dx := 2
                while (dx <= 14 && !CastDark(NumGet(base, (x + dx) * 4, "uint")))
                    dx++
                if (dx >= 3 && dx <= 14) {
                    ; внутри — светлое (заливка) или серое (пусто), не цветное и не тёмное
                    q := NumGet(base, (x + dx // 2) * 4, "uint")
                    if (CastLum(q) >= 90) {
                        k := x "_" dx
                        hits[k] := (hits.Has(k) ? hits[k] : 0) + 1
                        if (hits[k] >= 3) {
                            g := CastGeom(bits, w, h, x, x + dx, y, minH)
                            if g
                                return g
                        }
                    }
                }
                x += dx
                continue
            }
            x++
        }
        y += 4
    }
    return 0
}

; по найденной паре столбцов рамки — высота шкалы: оба столбца тёмные подряд (дырки до 2 px — буквы поверх)
CastGeom(bits, w, h, xl, xr, y, minH) {
    run(x, dir) {
        yy := y, gap := 0, last := y
        while (yy >= 0 && yy < h) {
            if CastDark(NumGet(bits, (yy * w + x) * 4, "uint"))
                last := yy, gap := 0
            else if (++gap > 2)
                break
            yy += dir
        }
        return last
    }
    t1 := run(xl, -1), b1 := run(xl, 1), t2 := run(xr, -1), b2 := run(xr, 1)
    y0 := Max(t1, t2), y1 := Min(b1, b2)
    if (Abs(t1 - t2) > 4 || Abs(b1 - b2) > 4 || y1 - y0 < minH || xr - xl > Max(9, 0.09 * (y1 - y0)) + 1)
        return 0
    return {xl: xl, xr: xr, y0: y0, y1: y1}
}

; доля заливки 0..1 снизу вверх; тёмные строки до 2 подряд (контуры букв поверх) пропускаем,
; серая строка = пустая часть → конец заливки (после улова белые буквы фразы персонажа в пустой части
; иначе «продлевали» бы заливку — Python 2.5, 23.11)
CastFill(bits, w, g) {
    n := 0, miss := 0, rows := g.y1 - g.y0 - 1
    if (rows < 10)
        return ""
    yy := g.y1 - 1
    while (yy > g.y0) {
        s := 0, c := 0, x := g.xl + 1
        while (x < g.xr) {
            s += CastLum(NumGet(bits, (yy * w + x) * 4, "uint")), c++, x++
        }
        v := c ? s / c : 0
        if (v > 160)
            n += 1 + miss, miss := 0
        else if (v < 60 && miss < 2)
            miss++
        else
            break
        yy--
    }
    return n / rows
}

; когда отпускать. st — состояние одного заброса {prev, tRise}; target — доля шкалы (1.0 = Perfect).
; Perfect (калибровка 23.11): отпустить на первом кадре верха (≥0,995) или когда заливка ≥0,90 перестала
; расти дольше 24 мс (верх закрыт фразой персонажа после улова); проскочили верх — ждём следующий (>2 с).
; target < 1: отпустить на подъёме, как только заливка дошла до target (игра видит отпускание на ~80–110 мс
; позже — заливка за это время растёт ещё на ~15%, поэтому берём на 0,15 раньше)
CastRelease(st, tMs, ratio, target := 1.0) {
    if (ratio = "")
        return false
    prev := st.prev, st.prev := ratio
    if (prev = "")
        return false
    if (target < 0.99)
        return ratio > prev && ratio >= Max(0.05, target - 0.15)
    if (ratio >= prev - 0.03) {
        if (ratio >= 0.995)
            return true
        if (ratio > prev || st.tRise = "")
            st.tRise := tMs
        return ratio >= 0.90 && tMs - st.tRise >= 24
    }
    return ratio >= 0.90 && tMs > 2000
}

; Вылет из игры: окно Roblox «Disconnected … (Error Code: …)» с кнопками Leave / Reconnect.
; Читаем текст в центре экрана (распознавание Windows, нужен английский язык в Windows — см. README).
; Нашли «Reconnect» рядом со словами про отключение — жмём, ждём загрузку, включаем навигацию «\».
; Персонаж после перезахода стоит на точке появления: если там нет воды, забросы не пойдут и макрос
; остановится сам после 6 пустых (возврат на место ловли не автоматизирован).
CheckDisconnect() {
    s := A_ScreenHeight / 1080
    x := A_ScreenWidth // 2 - Round(450 * s), y := A_ScreenHeight // 2 - Round(300 * s)
    try res := OCR.FromRect(x, y, Round(900 * s), Round(600 * s), "en-US")
    catch
        return false
    if !RegExMatch(res.Text, "i)disconnect|error code|lost connection|kicked")
        return false
    ; «reconnect» бывает и в тексте («please reconnect») — кнопка ниже текста: берём самое нижнее совпадение
    btn := 0
    for wd in res.Words
        if (RegExMatch(wd.Text, "i)^reconnect") && (!btn || wd.y > btn.y))
            btn := wd
    if btn {
        wd := btn
        {
            AddLog("Вылет из игры: «" SubStr(RegExReplace(res.Text, "\s+", " "), 1, 90) "» — жму Reconnect")
            ReleaseMouse()
            res.Click(wd)
            Sleep 45000                                   ; загрузка сервера и персонажа
            if !Running
                return true
            WinActivate(ROBLOX)
            Sleep 500
            Send "{vkDC}"                                 ; после перезахода навигация «\» выключена
            AddLog("Перезашёл, включил навигацию «\» — продолжаю. Если персонаж не у воды — остановлюсь сам")
            if Sess
                Sess.rejoin := (Sess.HasOwnProp("rejoin") ? Sess.rejoin : 0) + 1
            return true
        }
    }
    AddLog("Похоже на вылет из игры, но кнопку Reconnect не вижу: «" SubStr(RegExReplace(res.Text, "\s+", " "), 1, 90) "»")
    return false
}

; учёт забросов для итога: сколько раз отпустили по шкале и на какой заливке (первые 3 — в журнал)
CastStat(how, r) {
    static logged := 0
    if Sess {
        Sess.casts2 := (Sess.HasOwnProp("casts2") ? Sess.casts2 : 0) + 1
        if (how = "по шкале")
            Sess.bar := (Sess.HasOwnProp("bar") ? Sess.bar : 0) + 1
    }
    if (logged < 3) {
        logged++
        AddLog("Заброс " how (r != "" ? " · заливка " Round(r * 100) "%" : "") " · цель " CastPower "%"
            . (logged = 3 ? " (дальше — только в итоге)" : ""))
    }
}

UpdatePowerTxt() {
    PowerTxt.Text := CastPower "%" (CastPower >= 100 ? " · Perfect" : "")
}

; снимок прямоугольника экрана в буфер BGRA (буферы кэшируются по размеру) -> адрес пикселей или 0
GrabRect(x, y, w, h) {
    static cache := Map(), scr := 0
    if !scr
        scr := DllCall("GetDC", "ptr", 0, "ptr")
    k := w "x" h
    if !cache.Has(k) {
        mdc := DllCall("CreateCompatibleDC", "ptr", scr, "ptr")
        bi := Buffer(40, 0)
        NumPut("uint", 40, bi, 0), NumPut("int", w, bi, 4), NumPut("int", -h, bi, 8)
        NumPut("ushort", 1, bi, 12), NumPut("ushort", 32, bi, 14)
        hbm := DllCall("CreateDIBSection", "ptr", mdc, "ptr", bi, "uint", 0, "ptr*", &bits := 0, "ptr", 0, "uint", 0, "ptr")
        DllCall("SelectObject", "ptr", mdc, "ptr", hbm, "ptr")
        cache[k] := {mdc: mdc, bits: bits}
    }
    c := cache[k]
    if !DllCall("BitBlt", "ptr", c.mdc, "int", 0, "int", 0, "int", w, "int", h, "ptr", scr, "int", x, "int", y, "uint", 0xCC0020)
        return 0
    return c.bits
}

; найти шкалу заброса на экране (та же область, что у CastBarSeen) -> геометрия в экранных координатах или 0
CastLocate() {
    s := A_ScreenHeight / 1080
    x0 := A_ScreenWidth // 2 - Round(300 * s), y0 := Round(A_ScreenHeight * 0.25)
    w := Round(600 * s), h := Round(A_ScreenHeight * 0.55)
    bits := GrabRect(x0, y0, w, h)
    if !bits
        return 0
    g := CastFind(bits, w, h, Round(40 * s))
    return g ? {xl: x0 + g.xl, xr: x0 + g.xr, y0: y0 + g.y0, y1: y0 + g.y1} : 0
}

; доля заливки шкалы сейчас (снимок только самой шкалы — пара миллисекунд)
CastRead(g) {
    w := g.xr - g.xl + 1, h := g.y1 - g.y0 + 1
    bits := GrabRect(g.xl, g.y0, w, h)
    return bits ? CastFill(bits, w, {xl: 0, xr: w - 1, y0: 0, y1: h - 1}) : ""
}

; включить/выключить режим нот из кода (тумблер в окне тоже переключается, высота захвата меняется)
SetAriaMode(on) {
    global AriaMode
    if (AriaMode != (on ? 1 : 0))
        AriaMode := on ? 1 : 0                ; захват нужной высоты пересоздаст CapInit на следующем кадре
    UpdateAriaHint()
    IniWrite(AriaMode, INI, "Rod", "Aria")
}

; подсветка кнопки под мышью
HoverTick() {
    static cur := 0
    try MouseGetPos(, , &win, &hw, 2)
    catch
        return
    ; плашка F6/F3 — часть своей кнопки: наведение на неё подсвечивает кнопку
    nb := (hw && Btns.Has(hw) && win = G.Hwnd) ? Btns[hw] : 0
    if (cur && (!nb || nb != Btns[cur])) {
        b := Btns[cur]
        try b.ctl.Opt("+Background" b.bg), b.ctl.Redraw()
        for k in b.kids
            try k.Redraw()
        cur := 0
    }
    if (nb && !cur) {
        try nb.ctl.Opt("+Background" nb.hov), nb.ctl.Redraw()
        for k in nb.kids
            try k.Redraw()
        cur := hw
    }
}

ShowTab(tab) {
    global CurTab
    if Running && tab != RunMode {
        SetState("Сначала останови текущий режим (F6)", C_WARN)
        return
    }
    if Testing
        ToggleTest()
    CurTab := (tab = "appraise") ? "appraise" : "fish"
    for name, list in TabCtl
        for c in list
            c.Visible := (name = CurTab || name = "common") && (ShowSettings || !RightCtl.Has(c.Hwnd))
    SetBtnColors(TabFish, CurTab = "fish" ? C_FIELD : C_BG, CurTab = "fish" ? C_TXT : C_MUTED, C_HOVER)
    SetBtnColors(TabApp, CurTab = "appraise" ? C_FIELD : C_BG, CurTab = "appraise" ? C_TXT : C_MUTED, C_HOVER)
    TabIndF.Visible := CurTab = "fish", TabIndA.Visible := CurTab = "appraise"
    SetBtnColors(BtnGear, ShowSettings ? C_SEL : C_FIELD, C_TXT, C_HOVER)
    FooterTxt.Text := CurTab = "fish"
        ? "F6 старт / пауза   ·   F3 тест   ·   F8 выход"
        : "F6 старт   ·   F1 точка   ·   F2 область   ·   F3 тест   ·   F8 выход"
    if !Running
        SetState(CurTab = "fish" ? "Готов к рыбалке" : "Готов к оценке", C_MUTED)
    UpdateStats()
    Repaint()
    try IniWrite(CurTab, INI, "Window", "Tab")
}

; ============================================================================
;                              ГОРЯЧИЕ КЛАВИШИ
; ============================================================================
F6:: ToggleRun()
F8:: Quit()
F3:: (CurTab = "fish") ? ToggleTest() : ATest()
F10:: CalibrateNext()
#HotIf CurTab = "appraise"
F1:: APickClick()
#HotIf
#HotIf CurTab = "appraise"
F2:: ARegionCorner()
F4:: AToggleFrames()
F5:: ADefaultRegion()
#HotIf

ToggleRun() {
    global Running, RunStart, RunMs, ErrCount, RunMode
    if Running {
        Running := false
        RunMs += A_TickCount - RunStart
        ReleaseMouse()
        SetTimer(UpdateStats, 0)
        BtnLabel(BtnStart, "Старт")
        SetState("Пауза", C_WARN)
        AddLog("Пауза")
        SessionSummary()
        UpdateStats()
        SaveSettings()
        ShowWindow()                                 ; окно было спрятано на время работы
        return
    }
    if !WinExist(ROBLOX) {
        SetState("Roblox не запущен — открой Fisch", C_BAD)
        return
    }
    if (CurTab = "appraise" && (!ClickX || !RW)) {
        SetState("Сначала настрой точку клика (F1) и область (F2)", C_BAD)
        return
    }
    if Testing
        ToggleTest()
    ApplySettings()
    RunMode := CurTab
    Running := true, RunStart := A_TickCount, ErrCount := 0
    SessionStart()
    BtnLabel(BtnStart, "Пауза")
    SetState(RunMode = "fish" ? "Рыбачу…" : "Оцениваю…", C_ACC)
    AddLog(RunMode = "fish" ? "Старт: рыбалка" : "Старт: оценка, ищу " JoinArr(Targets, ", "))
    if HideOnStart
        G.Hide()                                     ; не мешать игре; вернётся по F6 (пауза) или из трея
    WinActivate(ROBLOX)
    SetTimer(UpdateStats, 1000)
    SetTimer(MainLoop, -300)
}

; общий цикл: ошибка -> в журнал, отпустить мышь и продолжить
MainLoop() {
    global Running, ErrCount
    while Running {
        try {
            if (RunMode = "fish")
                FishLoop()
            else
                AppraiseLoop()
            break
        } catch as e {
            ReleaseMouse()
            ErrCount++
            LogError(e)
            if (ErrCount >= 5) {
                StopRun("Остановлен: 5 ошибок подряд", C_BAD)
                break
            }
            SetState("Была ошибка — продолжаю (" ErrCount "/5)", C_WARN)
            Sleep 1500
        }
    }
    ReleaseMouse()
}

StopRun(msg, color) {
    global Running, RunMs
    if Running
        RunMs += A_TickCount - RunStart
    Running := false
    ReleaseMouse()
    SetTimer(UpdateStats, 0)
    BtnLabel(BtnStart, "Старт")
    SetState(msg, color)
    AddLog(msg)
    SessionSummary()
    UpdateStats()
    ShowWindow()
}

; ============================================================================
;                                РЫБАЛКА
; ============================================================================
; кнопка SHAKE на экране: тонкое голубое кольцо (~0x6CC4FC) с тёмной серединой и светлыми буквами SHAKE.
; Живая игра 01.12, 12:22 (Toxic Spire Rod): Enter через навигацию «\» перестал нажимать Shake — 30 с
; без мини-игры, дальше удочка ждала Shake и ни один заброс не проходил: 6 пустых забросов и стоп.
; Проверка на 63 снимках экрана: настоящая кнопка найдена, ложных находок в Fisch нет
; (голубое небо, вода, аура персонажа — не кольцо). Возвращает [x, y] центра или 0
FindShake() {
    static SKY := 0x6CC4FC, V := 58
    W := A_ScreenWidth, H := A_ScreenHeight
    x1 := W * 22 // 100, y1 := Round(H * 0.08), x2 := W * 4 // 5, y2 := Round(H * 0.75)   ; левее — чат с голубыми никами
    sx := x1, sy := y1
    loop 12 {
        hit := false
        if (sx > x1 && sx <= x2)
            hit := PixelSearch(&hx, &hy, sx, sy, x2, sy, SKY, V)
        if !hit
            hit := PixelSearch(&hx, &hy, x1, sy + (sx > x1), x2, y2, SKY, V)
        if !hit
            return 0
        sx := hx + 8, sy := hy
        if !PixelSearch(&bx, &by, hx - 4, hy + Round(H * 0.07), hx + 4, Min(H - 1, hy + Round(H * 0.17)), SKY, V)
            continue
        d := by - hy, cy := (hy + by) // 2, r := d // 2, t := Max(6, d // 10), k := Round(r * 0.707)
        ; кольцо: голубое слева, справа и на 4 диагоналях, а в центре — нет
        if (!ShakeSky(hx - r, cy, t) || !ShakeSky(hx + r, cy, t) || ShakeSky(hx, cy, 3)
            || !ShakeSky(hx - k, cy - k, t) || !ShakeSky(hx + k, cy - k, t)
            || !ShakeSky(hx - k, cy + k, t) || !ShakeSky(hx + k, cy + k, t))
            continue
        ; тонкое: над верхней точкой и чуть ниже неё (внутри) — не голубое
        if (IsSkyCol(PixelGetColor(hx, Max(0, hy - 8))) || IsSkyCol(PixelGetColor(hx, hy + Max(10, d // 9))))
            continue
        ; внутри тёмно
        dark := 0
        for e in [[-1, 0], [1, 0], [0, -1], [0, 1]] {
            q := PixelGetColor(hx + Round(e[1] * r * 0.55), cy + Round(e[2] * r * 0.55))
            dark += Max(q >> 16 & 255, q >> 8 & 255, q & 255) < 0x80 && !IsSkyCol(q)
        }
        if (dark < 3)
            continue
        ; светлые буквы SHAKE у центра
        if PixelSearch(&tx, &ty, hx - Round(d * 0.35), cy - d // 10, hx + Round(d * 0.35), cy + d // 10, 0xB8B8B8, 0x38)
            return [hx, cy]
    }
    return 0
}
ShakeSame(a, b) => Abs(a[1] - b[1]) <= 12 && Abs(a[2] - b[2]) <= 12
ShakeSky(x, y, t) => PixelSearch(&_x, &_y, x - t, y - t, x + t, y + t, 0x6CC4FC, 58)
IsSkyCol(c) => Abs((c >> 16 & 255) - 0x6C) <= 58 && Abs((c >> 8 & 255) - 0xC4) <= 58 && Abs((c & 255) - 0xFC) <= 58

FishLoop() {
    global Casts, Reels, Fails, ErrCount, ShakeClicks
    ; живая проверка 29.11: режим нот Aria остался включён, а в руках была Chasm Stalker — ~100 забросов
    ; подряд «дорожку видел — не узнал рыбу/зону», почти час впустую. Теперь режим переключается сам
    ; (см. ниже), а 6 забросов подряд без мини-игры — стоп с сигналом
    failRow := 0, navToggled := false
    while Running {
        if !WaitRoblox()
            break
        ; мини-игра уже идёт (макрос запущен посреди подсечки) — не бросать, а сразу вести рыбу
        if ReelVisible() {
            AddLog("Мини-игра уже идёт — веду рыбу без заброса")
            global LastFxMiss := 99
            ResetNotes()
            r := Reel()
            Reels++, SessReel(r)
            AddLog("Рыба #" Reels ": " Round(r.ms / 1000, 1) " с · на рыбе " r.onPct "%"
                . (AriaMode ? " · ноты " NoteGot " из " (NoteGot + NoteMiss) : ""))
            UpdateStats()
            Sleep AfterCatchMs
            continue
        }
        ; 1. заброс
        if (EquipKey != "") {
            Send "{" EquipKey "}"
            Sleep 400
        }
        ; заброс с проверкой: пока ЛКМ зажата, у персонажа должна появиться шкала силы заброса.
        ; Нет шкалы — удочка не закинута (клик ушёл в анимацию улова или удочка уже была в воде и
        ; этим нажатием смоталась) — сразу бросаем ещё раз, а не ждём мини-игру 30 с (живая проверка 24.11)
        castOk := false, barKnown := false, bite := false
        Loop 3 {
            if (!WinActive(ROBLOX) && !WaitRoblox())      ; клик заброса — только в Roblox
                break
            MouseMove(A_ScreenWidth // 2, A_ScreenHeight // 3, 0)
            Sleep 50
            Click "Down"
            ; шкалу ищем с 250 мс (появляется ~350 мс); нашли — читаем заливку каждый кадр и отпускаем
            ; по правилу Perfect (или на CastPower %), не нашли к CastHoldMs — отпускаем по времени, как раньше
            tc := A_TickCount, seen := false, cg := 0, st := {prev: "", tRise: ""}, how := "по времени", lastR := ""
            cgT := 0, cgFill := false, falseBars := 0
            while (A_TickCount - tc < 2600) {
                el := A_TickCount - tc
                if (!cg && el >= 250 && el < CastHoldMs && falseBars < 2)
                    cg := CastLocate(), seen := seen || cg != 0, cgT := A_TickCount, cgFill := false
                if cg {
                    lastR := CastRead(cg)
                    cgFill := cgFill || (lastR != "" && lastR > 0.02)
                    ; живая проверка 30.11 (фиолетовая локация): «шкалой» оказалось что-то из сцены — заливка
                    ; всё время 0, кнопку держали 2,6 с. Нет заливки 350 мс — не шкала, ищем ещё раз / по времени
                    if (!cgFill && A_TickCount - cgT > 350) {
                        cg := 0, lastR := "", falseBars++
                        continue
                    }
                    if CastRelease(st, el, lastR, CastPower / 100) {
                        how := "по шкале"
                        break
                    }
                } else if (el >= CastHoldMs)
                    break
                Sleep 1
            }
            Click "Up"
            if !seen
                seen := CastBarSeen()                  ; шкала другого вида — хотя бы проверим, что заброс был
            CastStat(how, lastR)
            if seen {
                castOk := true
                break
            }
            if !Running
                break
            ; шкалу не узнали, а удочка в воде и рыба клюнула сразу (живая игра 30.11, 23:06: макрос ещё ~7 с
            ; «перебрасывал» поверх идущей мини-игры, зона ушла к стенке, рыба сорвалась) — сначала смотрим, не идёт ли она
            t1 := A_TickCount
            while (A_TickCount - t1 < 1200 && !bite) {
                bite := ReelVisible()
                if !bite
                    Sleep 50
            }
            if bite
                break
            AddLog("Заброс: шкала силы не появилась — удочка не закинута, бросаю ещё раз (" A_Index "/3)")
        }
        if bite {
            AddLog("Поклёвка сразу после заброса — веду рыбу")
            Casts++
            continue                                   ; наверху цикла мини-игру увидят и поведут
        }
        if !castOk && Running
            AddLog("Заброс: шкалу так и не увидел — жду мини-игру как обычно")
        Casts++
        SetState("Заброс #" Casts " — жду поклёвку", C_ACC)
        Sleep 600
        ; 2. shake: навигация по UI включена в игре — просто Enter до начала мини-игры
        t0 := A_TickCount, started := false, trackFrames := 0, shT := 0, shPrev := 0
        while Running && (A_TickCount - t0 < ShakeTimeoutMs) {
            if ReelVisible() {
                started := true
                break
            }
            trackFrames += AriaMode && AriaTrack
            OppDiag()
            if (!WinActive(ROBLOX) && !WaitRoblox())    ; Enter — только в Roblox (не в чужое окно)
                break
            ; кнопку SHAKE Enter не берёт (навигация «\» слетела) — жмём её мышью. Только если она
            ; простояла на одном месте ≥ 0,5 с под Enter и всё ещё там прямо перед кликом: 2.2.17 кликал
            ; по найденной кнопке, а Enter успевал нажать её раньше — клик уходил в мир игры, персонаж
            ; поворачивался к точке клика и дальше забрасывал не в воду (живая игра 05.12, 00:55)
            if (A_TickCount - shT >= 500 && A_TickCount - t0 >= 800) {
                shT := A_TickCount
                sp := FindShake()
                if (sp && shPrev && ShakeSame(sp, shPrev) && (sp2 := FindShake()) && ShakeSame(sp2, sp)) {
                    MouseMove(sp2[1], sp2[2], 0)
                    Click
                    ShakeClicks++
                    AddLog("Кнопка SHAKE стоит, Enter её не жмёт — нажал мышью (" sp2[1] ", " sp2[2] ")")
                    sp := 0
                }
                shPrev := sp
            }
            Send "{Enter}"
            Sleep ShakeIntervalMs
        }
        if !Running
            break
        if !started {
            Fails++
            ; диагностика (24.11: 4 таких заброса подряд, на экране «It got away..»): видна ли была дорожка
            ; мини-игры — тогда не узнал рыбу/зону; не видна — Shake не сработал (навигация «\» слетела?)
            AddLog("Заброс #" Casts ": мини-игра не началась — перезаброс"
                . (AriaMode ? (trackFrames ? " (дорожку видел " trackFrames " раз — не узнал рыбу/зону)"
                    : " (дорожки не было — Shake не нажался? проверь навигацию «\»)") : ""))
            failRow++
            ; вылет из игры (окно Disconnected/Reconnect) — перезаходим и начинаем счёт заново
            if CheckDisconnect() {
                failRow := 0, navToggled := false
                continue
            }
            ; навигация «\» слетела (после перезахода, alt-tab) — Enter не жмёт Shake. Дорожки не было —
            ; жмём «\» сами; не помогло — на следующем пустом забросе возвращаем как было
            if (navToggled) {
                AddLog("«\» не помог — нажимаю «\» ещё раз (возвращаю как было)")
                Send("{vkDC}"), navToggled := false
            } else if (!trackFrames && failRow != 2 && failRow != 4 && failRow < 6) {
                AddLog("Дорожки не было — похоже, слетела навигация «\». Нажимаю «\»")
                Send("{vkDC}"), navToggled := true
            }
            ; режим удочки выбирается сам: 2 пустых заброса подряд — пробуем другой режим (обычная ↔ Aria),
            ; ещё 2 — возвращаем прежний (дело не в режиме: Shake, навигация «\», место), 6 — стоп
            if (Rod = "auto" && (failRow = 2 || failRow = 4)) {
                AddLog(failRow = 2
                    ? (AriaMode ? "Режим нот Pinion's Aria, но мини-игру не узнаю 2 заброса — пробую обычный режим"
                        : "Мини-игру не узнаю 2 заброса — пробую режим нот Pinion's Aria")
                    : "Другой режим тоже не помог — возвращаю " (AriaMode ? "обычный" : "режим нот Aria"))
                SetAriaMode(!AriaMode)
            } else if (failRow >= 6) {
                SoundBeep(900, 300), SoundBeep(700, 300)
                ; ночь 30.11: стоп в 05:20, а что было на экране — не узнать. Теперь снимок экрана рядом с журналом
                shot := A_ScriptDir "\stop_" FormatTime(, "dd.MM_HH-mm-ss") ".png"
                try AddLog(SaveScreen(shot) ? "Снимок экрана: " shot : "Снимок экрана не сохранился")
                StopRun("Стоп: " failRow " забросов подряд без мини-игры. Проверь удочку, навигацию «\» "
                    . "и выбор удочки", C_BAD)
                break
            }
            Click
            Sleep 1500
            continue
        }
        if (failRow >= 2)
            AddLog("Мини-игра узнана в режиме " (AriaMode ? "нот Pinion's Aria" : "обычной удочки") " — оставляю его")
        if navToggled
            AddLog("После «\» мини-игра пошла — навигация снова включена")
        navToggled := false
        failRow := 0
        ; 3. подсечка
        SetState("Заброс #" Casts " — подсекаю", C_ACC)
        global LastFxMiss := 99                    ; новая рыба — не держаться за прошлую
        ResetNotes()
        r := Reel()
        Reels++, ErrCount := 0, SessReel(r)
        AddLog("Рыба #" Reels ": " Round(r.ms / 1000, 1) " с · на рыбе " r.onPct "% · по центру " r.centerPct "%"
            . (AriaMode ? " · ноты " NoteGot " из " (NoteGot + NoteMiss)
                . (r.resTimes ? " · Resonance " Round(r.resMs / 1000, 1) " с" : "") : "")
            . (r.flips ? " · инверсия ×" r.flips : "")
            . (r.parry || r.miss ? " · отбито " r.parry ", промахов " r.miss : ""))
        if !r.flips                                    ; рыба с перевёрнутым управлением — не повод менять жёсткость
            AutoTune(r)
        UpdateStats()
        SetState("Рыба #" Reels " поймана", C_ACC)
        Sleep AfterCatchMs
    }
    ReleaseMouse()
}

; ---------------------------------------------------------------------
;  Подсечка. Физика измерена по записям настоящей игры:
;   - ЛКМ зажата -> полоска разгоняется вправо, отпущена -> влево (±BarAccel)
;   - игра видит клик с опозданием ~60 мс (GameLagMs)
;  Регулятор ПРЕДСКАЗЫВАЕТ, где окажется полоска, когда сработают уже отправленные клики,
;  и управляет этим будущим положением. Каждый кадр игры — одно решение (частые клики).
; ---------------------------------------------------------------------
Reel() {
    global HoldBias, CalibLeft, DreamInv, WallL, WallR
    ; у Pinion's Aria зона разгоняется вдвое быстрее — те же нажатия дают вдвое больше, усиление меньше
    ; Duskwire: своя физика зоны. Подгонка по 8 рыбам 30.11–01.12 (23:50–00:05, рыбы бегают по всей дорожке):
    ; разгон ~1070 px/с² (а не 650), игра отвечает на клик через ~140–200 мс (а не 60). Со старыми числами макрос
    ; перелетал рыбу на 100–200 px туда-обратно («на рыбе» 35–49%). Симулятор на этих рыбах: задержка 200 мс и
    ; жёсткость ×0,75 держат рыбу при реальной задержке 140–260 мс («на рыбе» 82–98%, было 29–84%)
    duskR := (Rod = "dusk" || DuskMode) && !AriaMode
    oppR := Rod = "opp"                              ; вики: полоса Oppressor в 1,3 раза быстрее
    accel := AriaMode ? BarAccel * 2 : duskR ? DUSK_ACCEL : oppR ? BarAccel * 1.3 : BarAccel, f := duskR ? 1 : BarAccel / accel
    lagMs := duskR ? DUSK_LAG_MS : GameLagMs
    Kp := Stiffness * 0.5 * f * (duskR ? 0.75 : 1), Kd := Smooth * 0.4 * Sqrt(f), Ki := 0.0001
    hist := []
    t0 := QpcMs(), lastSeen := t0, lastT := 0, lastC := "", lastF := "", dbg := ""   ; dbg — покадровый журнал (reel_log.csv)
    calib := CalibLeft > 0, calibP := 0, calibSwitch := 0, calibStart := ""
    if calib
        CalibLeft--
    bv := 0, fv := 0, lastDraw := 0, acc := 0
    frames := 0, onFish := 0, centered := 0, sumAbsE := 0, crossings := 0, lastSign := 0, lastHalf := 40
    ; Pinion's Aria: стартовая ширина зоны этой рыбы и Resonance (зона сжалась — рыба сама идёт за зоной)
    firstBar := 0, wStart := [], baseW := 0, reson := false, resCnt := 0, resSince := 0, resMs := 0, resTimes := 0, loopPrev := t0, jd := ""
    streak := 0, wLast := [], maxW := 0, minW := 0, everBar := false, zStart := "", zMoved := false, lastZc := ""
    drT := "", drC := 0, drV := 0                    ; Duskwire: зона, рассчитанная по нажатиям, пока её не видно
    DreamInv := false
    dream := Rod = "dream", ds := DreamNew(t0), phist := []
    OppReset()
    if oppR
        WallL := "", WallR := ""
    while Running {
        ; Roblox потерял фокус (вышло другое окно) — отпустить мышь и ждать: иначе клики уйдут в чужое окно
        if !WinActive(ROBLOX) {
            ReleaseMouse()
            if !WaitRoblox()
                break
        }
        now := QpcMs()
        sn := Sense(), fx := sn.fx, bar := sn.bar
        otx := oppR ? OppStep(now) : ""
        if (fx = "") {
            if (now - lastSeen > ReelEndMs)
                break
            SetHold(false)
            WaitUntil(now + 5)
            continue
        }
        ; конец подсечки — когда пропала РЫБА ИЛИ ПОЛОСКА: живая проверка 23.11 — тёмные швы досок моста
        ; похожи на линию рыбы, после улова «рыба» не пропадала и макрос вечно стоял в подсечке
        ; полоску ещё ни разу не видели, а рыба есть — цвет зоны новой удочки подбирается (до ~3 с):
        ; не бросать подсечку раньше времени (живая проверка 29.11, Chasm Stalker: первая рыба срывалась за 2 с)
        if bar
            lastSeen := now, everBar := true
        else if (now - lastSeen > (everBar ? ((Rod = "dusk" || DuskMode) ? 5000 : ReelEndMs) : Max(ReelEndMs, 6000)))
            break
        predicted := false
        if !bar {
            dusk := Rod = "dusk" || DuskMode
            if (lastC != "" && now - lastT < (dusk ? 1500 : 300)) {
                if dusk {
                    ; Duskwire: зона пропадает до ~0,6 с (живая игра 30.11, 22:34). Раньше макрос в это время жал к рыбе
                    ; без остановки — зона разгонялась до ~1100 px/с и пролетала мимо. Теперь зона считается по своим
                    ; нажатиям: разгон вправо при зажатой, влево при отпущенной, отскок от стенок
                    if (drT = "")
                        drC := lastC, drV := bv * 1000, drT := lastT
                    dt := Max(0, now - drT) / 1000
                    held := hist.Length ? hist[hist.Length][2] : 0
                    drV += (held ? accel : -accel) * dt, drC += drV * dt, drT := now
                    zlo := (WallL != "" ? WallL : BX) + lastHalf, zhi := (WallR != "" ? WallR : BX + BW) - lastHalf
                    if (drC < zlo)
                        drC := zlo, drV := Max(0, -drV * WALL_REST)
                    else if (drC > zhi)
                        drC := zhi, drV := Min(0, -drV * WALL_REST)
                    pc := drC
                } else
                    pc := lastC + bv * (now - lastT)          ; полоска на миг пропала — ведём по инерции
                bar := [pc - lastHalf, pc + lastHalf], predicted := true
            } else {
                ; зоны давно не видно. Duskwire: держим зону на месте (нажатия с равновесной долей HoldBias), а не гоним
                ; её в одну сторону; остальные удочки — как раньше, жмём в сторону рыбы от последнего центра зоны
                if dusk {
                    acc += HoldBias, hp := acc >= 0.5
                    if hp
                        acc -= 1
                    SetHold(hp), hist.Push([now, hp])
                    if (hist.Length > 40)
                        hist.RemoveAt(1)
                } else
                    SetHold((otx != "" ? otx : fx) > (lastZc != "" ? lastZc : BX + BW / 2))
                lastC := ""
                WaitUntil(now + FrameMs)
                continue
            }
        }
        c := (bar[1] + bar[2]) / 2
        half := Max((bar[2] - bar[1]) / 2, 8)
        if !predicted {
            if (lastC != "") {
                dt := Max(now - lastT, 1)
                bv := 0.55 * bv + 0.45 * (c - lastC) / dt
                fv := 0.55 * fv + 0.45 * (fx - lastF) / dt
            }
            lastT := now, lastC := c, lastF := fx, lastHalf := half, lastZc := c, drT := ""
            ; первые ~2 с подсечки зона стоит по центру, что ни жми — это не стенка (ночь 30.11: ложная стенка 727)
            if (zStart = "")
                zStart := bar[1]
            ; > 25 px: зона «оттаивает» медленно, и при зажатой кнопке первые полсекунды почти стоит — это не стенка
            ; (30.11, 23:09, Duskwire: ложная стенка ~1001 у самого центра, цель упёрлась в неё и рыба ушла)
            if (!zMoved && Abs(bar[1] - zStart) > 25)
                zMoved := true
            ; Oppressor: после промаха зона оглушена 2 с и стоит, что ни жми, — это читалось как стенки дорожки
            ; (живая игра 08.12: «края 621–973» посреди дорожки, зона не могла дойти до метки на x 1296)
            if (zMoved && !oppR) {
                WallLearn(fx, bar, hist)
                ; не на Duskwire: рыба там белая (цвет не подбирается), а «рыба у стоящей зоны» — это старт подсечки.
                ; 01.12, 00:05: настоящая рыба у центра (x 961, 949) стала «ложной», дальше 30 рыб сорвались
                if !duskR
                    DecoyLearn(fx, bar, hist, now, t0)
            }
        }
        ; края дорожки (центр зоны не может выйти за lo..hi). Зона у стенки и «едет» в неё — на деле стоит
        lo := WallL != "" ? WallL + half : -1e9, hi := WallR != "" ? WallR - half : 1e9
        if ((bv < 0 && c <= lo + 2) || (bv > 0 && c >= hi - 2))
            bv := 0
        ; прогноз положения полоски через GameLagMs от уже отправленных кликов
        vv := bv * 1000, px := c, tt := 0, k := 1
        pend := []
        for h in hist
            if (h[1] > now - lagMs)
                pend.Push(h[2])
        lastP := hist.Length ? hist[hist.Length][2] : 0
        while (tt < lagMs) {
            aa := (k <= pend.Length ? pend[k] : lastP) ? accel : -accel
            d := Min(FrameMs, lagMs - tt) / 1000
            px += vv * d + 0.5 * aa * d * d, vv += aa * d
            ; удар о стенку: зона отскакивает с ~половиной скорости (записи 29.11: 381 удар, медиана 0.49)
            if (px < lo && vv < 0)
                px := lo + (lo - px) * WALL_REST, vv := -vv * WALL_REST
            else if (px > hi && vv > 0)
                px := hi - (px - hi) * WALL_REST, vv := -vv * WALL_REST
            tt += FrameMs, k++
        }
        ; у края дорожки рыба чаще рвёт к центру — держим там небольшой запас
        dc := (BX + BW / 2) - fx
        off := 0
        ; запас не больше 20% полузоны: у обычной зоны (~425 px) это те же 40 px, а у узкой Duskwire (76 px)
        ; 27 px держали рыбу у самого края зоны («по центру» 51%, живая игра 30.11)
        offMax := Min(CenterMaxPx, 0.2 * half)
        if (Abs(dc) > CenterDeadPx)
            off := Max(-offMax, Min(offMax, CenterPull * (Abs(dc) - CenterDeadPx) * (dc > 0 ? 1 : -1)))
        tgt := fx + off + fv * lagMs, tv := fv
        hn := half
        if AriaMode {
            jd := JudgeNotes(now, predicted ? 0 : bar)
            ; серия пойманных нот подряд (в игре 7 подряд = Resonance, промах обнуляет)
            if InStr(jd, "-")
                streak := 0, maxW := 0
            else
                Loop Parse jd, " "
                    streak += SubStr(A_LoopField, 1, 1) = "+"
            ; Resonance — по ширине зоны относительно стартовой этой же рыбы (без пикселей: у зачарованных
            ; удочек зона шире). Видео 24.11: каждая нота +~8% ширины, Resonance сжимает зону за ~5 с до ~35%,
            ; промах ноты — скачком снова стартовая ширина. Стартовая = медиана ширины 0,4–1,2 с после появления
            if !predicted {
                zw := bar[2] - bar[1]
                if !firstBar
                    firstBar := now
                if (!baseW && now - firstBar >= 400)
                    wStart.Push(zw)
                if (!baseW && now - firstBar >= 1200 && wStart.Length >= 5)
                    baseW := Median(wStart)
                ; сглаженная ширина (медиана 5 кадров — одиночные ошибки зрения не в счёт), её максимум и минимум
                wLast.Push(zw)
                if (wLast.Length > 5)
                    wLast.RemoveAt(1)
                zm := Median(wLast)
                if baseW
                    maxW := Max(maxW, zm), minW := reson ? Min(minW, zm) : zm
                if baseW {
                    ; вход: (а) зона уже 80% стартовой после ≥3 нот; (б) живая проверка 24.11 — после 7-й ноты зона
                    ; плавно сужается от своего максимума (357→341→327→303), а рыба часто ловится раньше, чем
                    ; зона станет уже стартовой: серия ≥6 нот и зона ≤92% максимума, но шире стартовой (при промахе
                    ; она скачком стала бы стартовой). Выход: зона снова ≥90% стартовой и выросла от минимума на 30%
                    if (reson ? zm >= 0.9 * baseW && zm > 1.3 * minW
                        : (zm < 0.8 * baseW && NoteGot >= 3) || (streak >= 6 && zm <= 0.92 * maxW && zm > 1.05 * baseW)) {
                        if !resCnt++
                            resSince := now
                    } else
                        resCnt := 0
                    ; не меньше 5 кадров и 0,4 с подряд: живая проверка 24.11 — зона «мигнула» узкой на 5 кадров
                    ; (~0,1 с) и дала ложный Resonance; настоящее сжатие длится секунды
                    if (resCnt >= 5 && now - resSince >= 400) {
                        reson := !reson, resCnt := 0, resTimes += reson, minW := zm
                        if !reson
                            maxW := zm, streak := 0
                        AddLog(reson ? "Resonance: зона " Round(zw) " из " Round(baseW) " — рыба идёт за зоной, ловлю только ноты"
                            : "Resonance закончился (нота пропущена?) — зона снова " Round(zw))
                    }
                }
            }
            if reson
                resMs += Min(now - loopPrev, 100)
            loopPrev := now
            ; узкая зона (Resonance) не должна делать регулятор резче: ошибка в долях не меньше стартовой зоны
            if baseW
                hn := Max(half, baseW * 0.3)
            if (n := NextNote(now)) {
                ; нота важнее рыбы (пропуск = нет Perfect Catch). Зона под ноту, рыба — как можно ближе к центру
                m := Max(half - Max(12, half * 0.3), 4)
                nt := Max(n.x - m, Min(n.x + m, fx))
                ; вне Resonance, пока зона не на рыбе, прогресс падает — уходим к ноте не раньше, чем нужно:
                ; время перегона d px с разгоном и торможением 2·√(d/a), с запасом ×1,3 + задержка игры.
                ; В Resonance рыба идёт за зоной сама — встаём под ноту сразу
                d := Abs(nt - c)
                if (reson || n.t - now <= GameLagMs + 120 + 2600 * Sqrt(d / accel))
                    tgt := nt, tv := 0
            }
        }
        if (oppR && otx != "") {                     ; метка внутри зоны с запасом, рыба — как можно ближе к центру
            mm := Max(half - Max(12, half * 0.3), 4)
            tgt := Max(otx - mm, Min(otx + mm, fx)), tv := 0
        }
        ; рыба у самого края: зону дальше стенки не загнать — цель у стенки с запасом 3 px, без скорости.
        ; Раньше регулятор давил в стенку, зона билась и отскакивала (≈20% времени у стенки, 2/3 ударов с отскоком)
        if (hi - lo > 8) {
            t2 := Max(lo + 3, Min(hi - 3, tgt))
            if (t2 != tgt)
                tgt := t2, tv := 0
        }
        e := (tgt - px) / hn
        ed := (tv * 1000 - vv) / hn
        ; статистика
        raw := (fx - c) / half
        frames++, sumAbsE += Abs(raw)
        onFish += Abs(raw) <= 1
        centered += Abs(raw) <= 0.2
        s := raw > 0.1 ? 1 : raw < -0.1 ? -1 : 0
        if (s && lastSign && s != lastSign)
            crossings++
        if s
            lastSign := s
        if (Abs(raw) < 0.6)
            HoldBias := Max(0.35, Min(0.65, HoldBias + Ki * raw * FrameMs))
        ; желаемое ускорение -> доля нажатых кадров; сигма-дельта по кадрам
        duty := Max(0, Min(1, HoldBias + (Kp * e + Kd * ed) / 2))
        acc += duty
        press := acc >= 0.5
        if press
            acc -= 1
        if (calib && !predicted) {                 ; калибровка (F10): первые 3 с — случайный рисунок нажатий
            if (calibStart = "")
                calibStart := now
            if (now - calibStart < 3000) {
                if (now >= calibSwitch)
                    calibP := !calibP, calibSwitch := now + Random(40, 260)
                press := calibP, acc := 0
            }
        }
        if dream {
            nearWall := (WallL != "" && bar[1] <= WallL + 6) || (WallR != "" && bar[2] >= WallR - 6)
            DreamFrame(ds, now, predicted || nearWall ? "" : c, phist, lagMs)
        }
        SetHold(press)
        if dream {
            phist.Push([now, press != DreamInv])
            if (phist.Length > 60)
                phist.RemoveAt(1)
        }
        nn := AriaMode ? NextNote(now) : 0
        dbg .= Round(now - t0) "," Round(fx) "," Round(bar[1]) "," Round(bar[2]) "," predicted ","
            . (oppR ? (OppMark ? Round(OppMark.c) : OppBall.Length ? Round(OppBall[1].x) : "") "," Opp.ph Opp.ev : nn ? Round(nn.x) "," Round(nn.t - now) : ",")
            . "," Round(tgt) "," Round(px) "," press "," (reson ? 1 : 0) "," Round(baseW) "," jd "`n"
        hist.Push([now, press])
        if (hist.Length > 40)
            hist.RemoveAt(1)
        WaitUntil(now + FrameMs)
        if (now - lastDraw > 150) {
            UpdatePreview(fx, bar)
            SeeTxt.Text := "На рыбе: " Round(onFish * 100 / frames) "%   ·   по центру: " Round(centered * 100 / frames) "%"
            lastDraw := now
        }
    }
    ReleaseMouse()
    if (oppR && Opp.keyUp)
        OppKey(false), Opp.burst := 0
    DreamInv := false
    UpdatePreview("", 0)
    try FileAppend("# рыба " FormatTime(, "HH:mm:ss") (calib ? " калибровка" : "") "`nt_ms,fish,zone_l,zone_r,predicted,note_x,note_eta,target,pred_center,press,resonance,zone_start_w,note_judged`n" dbg
        , A_ScriptDir "\reel_log.csv", "UTF-8")
    secs := Max((QpcMs() - t0) / 1000, 0.1)
    return {ms: QpcMs() - t0, frames: frames
        , onPct: frames ? Round(onFish * 100 / frames) : 0
        , centerPct: frames ? Round(centered * 100 / frames) : 0
        , meanE: frames ? sumAbsE / frames : 1
        , swingsPerSec: crossings / secs, resMs: resMs, resTimes: resTimes, flips: ds.flips
        , parry: oppR ? OppParry : 0, miss: oppR ? OppMiss : 0}
}

; пробуем шаг жёсткости/гашения; если следующая рыба вышла хуже — откатываем
AutoTune(r) {
    global Stiffness, Smooth, TuneLast, TunePrev
    static S_MIN := 3, S_MAX := 8, D_MIN := 3, D_MAX := 9
    if !AutoTuneOn || (r.frames < 40)
        return
    score := r.centerPct + r.onPct / 2
    msg := ""
    if (TuneLast != "" && score < TunePrev - 2) {
        switch TuneLast {
            case "S+": Stiffness--
            case "S-": Stiffness++
            case "D+": Smooth--
            default: Smooth++
        }
        msg := "откат → жёсткость " Stiffness ", гашение " Smooth
        TuneLast := ""
    } else {
        TunePrev := score, TuneLast := ""
        if (r.swingsPerSec > 2.5 && r.meanE > 0.12) {
            if (Smooth < D_MAX)
                Smooth++, TuneLast := "D+"
            else if (Stiffness > S_MIN)
                Stiffness--, TuneLast := "S-"
        } else if (r.meanE > 0.22 && r.swingsPerSec < 1.2) {
            if (Stiffness < S_MAX)
                Stiffness++, TuneLast := "S+"
            else if (Smooth > D_MIN)
                Smooth--, TuneLast := "D-"
        }
        if (TuneLast != "")
            msg := "пробую жёсткость " Stiffness ", гашение " Smooth
    }
    if (msg != "") {
        EdKp.Value := Stiffness, EdKd.Value := Smooth
        AddLog("Автоподстройка: " msg)
    }
    SaveSettings()
}

; want — «зону вправо». Dreambreaker после 40% прогресса: ЛКМ ведёт зону влево (DreamInv) — жмём наоборот.
; Holding — что реально нажато
SetHold(want) {
    global Holding
    phys := want != DreamInv
    if (phys = Holding)
        return
    Click(phys ? "Down" : "Up")
    Holding := phys
}

; Dreambreaker (вики: «после 40% прогресса края экрана темнеют, ввод мини-игры инвертируется»).
; Прогресс не читаем — смотрим, куда реально едет зона: ускорение центра зоны (вторая разность за 2×100 мс)
; против доли нажатий, которые игра применяла в это время (с задержкой игры), по текущей догадке DreamInv.
; Долго (≈1,5 с) «едет против» — меняем догадку; сам вернётся, если прогресс упадёт ниже 40%.
; Ожидание считаем по НАСТОЯЩИМ нажатиям и текущей догадке: иначе сразу после смены окно из нажатий «до»
; снова голосует против и детектор дёргается туда-обратно. Подбор и проверка — tools/sim/sim_dream.py
; на 245 рыбах из reel_log: Dreambreaker 70% → 96% на рыбе, замечает за ~0,55 с; обычная — 0 ложных
DreamNew(t0) => {t0: t0, h: [], E: 0.0, N: 0.0, last: "", flips: 0}
DreamC(ds, t) {
    i := ds.h.Length
    while (i >= 1) {
        if (ds.h[i][1] <= t)
            return (t - ds.h[i][1] < 40) ? ds.h[i][2] : ""
        i--
    }
    return ""
}
DreamFrame(ds, now, c, phist, lagMs) {
    global DreamInv
    static STEP := 100, TAU := 1500, THR := -0.6, MINW := 30, CLIP := 25, SKIP := 600
    ds.h.Push([now, c])
    while (ds.h.Length && ds.h[1][1] < now - 2 * STEP - 60)
        ds.h.RemoveAt(1)
    if (now - ds.t0 < SKIP)
        return
    c2 := DreamC(ds, now), c1 := DreamC(ds, now - STEP), c0 := DreamC(ds, now - 2 * STEP)
    if (c2 = "" || c1 = "" || c0 = "" || Abs(c2 - c1) > 120 || Abs(c1 - c0) > 120)
        return
    a := Max(-CLIP, Min(CLIP, c2 - 2 * c1 + c0))
    n := 0, on := 0
    for h in phist
        if (h[1] >= now - 2 * STEP - lagMs && h[1] < now - lagMs)
            n++, on += (h[2] != DreamInv)
    if !n
        return
    u := 2 * on / n - 1
    dt := ds.last != "" ? now - ds.last : 17, ds.last := now
    k := Exp(-dt / TAU)
    ds.E := ds.E * k + u * a, ds.N := ds.N * k + Abs(u * a)
    if (ds.N > MINW && ds.E / ds.N < THR) {
        DreamInv := !DreamInv, ds.E := 0.0, ds.N := 0.0, ds.flips++
        AddLog(DreamInv ? "Dreambreaker: управление перевернулось — жму наоборот" : "Dreambreaker: управление снова обычное")
    }
}

QpcMs() {
    DllCall("QueryPerformanceCounter", "int64*", &t := 0)
    return t * 1000 / QPF
}

WaitUntil(t) {
    rem := t - QpcMs()
    if (rem >= 1)
        Sleep Floor(rem)
}

; ---------------------------------------------------------------------
;  Pinion's Aria (переключатель на вкладке «Рыбалка»). Измерено по записи живой игры 23.11:
;   - полоса на ~15 px выше обычной: дорожка серо-сиреневая (синий ~185–210), зона ярко-сиреневая
;     (синий ≥ 240), ширина зоны ~256 px; зона разгоняется вдвое быстрее обычной;
;   - рыба — бирюзовая линия, над ней всегда белое пёрышко (~33 px) — по нему и ищем рыбу;
;   - ноты (♪/♫, бело-сиреневые, 20–60 px) появляются ~310 px над полосой и падают прямо вниз
;     ~0,78 px/мс: от появления до полосы ~350 мс. Пойманная нота = зона под ней в момент падения.
;  Ноты замечаем на трёх строках над полосой; первая встреча ноты со строкой даёт время приземления
;  (проверено на записи: ошибка прогноза ±50 мс). Перед приземлением зона ведётся так, чтобы нота
;  оказалась внутри неё, а рыба — как можно ближе к центру.
; ---------------------------------------------------------------------

NowMs() => TestNow != "" ? TestNow : QpcMs()

; строка y (в захвате): отрезки пикселей нужного вида с дырками до gap -> [[a, b], ...]
; каждый второй пиксель и без вызовов функций на пиксель: захват экрана и так занимает 12–17 мс на кадр
; (замер 23.11), первый вариант с Px() на каждый пиксель опускал рыбалку до 32–39 кадров/с
AriaRuns(y, kind, gap) {
    if (!Cap || y < 0 || y >= Cap.h)                ; снимок другой высоты (режим только что переключили)
        return []
    w := Cap.w, out := [], a := -1, b := -1000, base := Cap.bits + y * w * 4, x := 0
    while (x < w) {
        p := NumGet(base, x * 4, "uint"), r := (p >> 16) & 0xFF, g := (p >> 8) & 0xFF, bl := p & 0xFF
        if (kind = 1)                                   ; зона: обычная (синий ≥ 232) или покрасневшая
            ; (рыба вне зоны). Живая проверка 24.11: красная зона бывает и (193,72,81)/(172,105,115)
            hit := bl >= 232 || (r >= 130 && bl >= 140 && bl <= 175 && g <= 160) || (r >= 150 && r - g >= 50 && r - bl >= 40)
        else if (kind = 4)                              ; дорожка (серо-сиреневая ~170/185/215) или зона
            hit := (bl >= 195 && g >= 160 && r >= 145) || bl >= 232 || (r >= 130 && bl >= 140 && bl <= 175 && g <= 160)
                || (r >= 150 && r - g >= 50 && r - bl >= 40)
        else if (kind = 2)                              ; рамка зоны / пёрышко: светлое с синим
            hit := bl >= 235 && g >= 195 && r >= 150
        else      ; нота: бело-сиреневая (231,204,249) или бирюзово-голубая (177,208,255) — зависит от места;
                  ; синий заметно больше красного — так не проходит белая пена на воде (240,245,250)
            hit := bl >= 225 && r >= 150 && g >= 165 && bl - r >= 15
        if hit {
            if (x - b > gap) {
                if (a >= 0)
                    out.Push([a, b])
                a := x
            }
            b := x
        }
        x += 2
    }
    if (a >= 0)
        out.Push([a, b + 1])
    return out
}

SenseAria() {
    global LastFx, LastFxMiss, NotePend, NotePrev
    static frameNo := 0
    CapInit()
    ; захват экрана — самое дорогое (живая проверка 24.11: 26–40 кадров/с, когда каждый кадр брали высоту
    ; ~760 строк). Высокую область с нотами берём через кадр, в остальных — только полосу (~100 строк)
    tall := TestMode || Mod(++frameNo, 2) = 1
    y0 := tall ? 0 : AriaTop - 60
    if !DllCall("BitBlt", "ptr", Cap.mdc, "int", 0, "int", y0, "int", Cap.w, "int", Cap.h - y0
        , "ptr", Cap.scr, "int", BX, "int", BY - AriaTop + y0, "uint", 0xCC0020)
        return {fx: "", bar: 0}
    now := NowMs(), w := Cap.w
    ; есть ли мини-игра вообще: дорожка вместе с зоной — сплошная полоса почти во всю ширину (видео: ~97%).
    ; Живая проверка 24.11: после улова предметы сцены читались как неподвижная «рыба» и узкая «зона»,
    ; подсечка тянулась ещё ~10 с и включался ложный Resonance
    tr := 0
    for r in AriaRuns(AriaTop + 6, 4, 20)
        tr := Max(tr, r[2] - r[1])
    global AriaTrack := tr >= w * 0.6
    if !AriaTrack {
        LastFxMiss++
        return {fx: "", bar: 0}
    }
    ; зона: по цвету на строке BY+6 и по светлой рамке на строке BY-15 (рамка видна, даже когда зона
    ; покраснела, — рыба вышла из неё); берём более широкую. Дырки до 20 px — линия рыбы посреди зоны
    ; (живая проверка 24.11: с дырками до 8 px зона «укорачивалась» до 74–144 px из ~200)
    bar := LongestRun(AriaRuns(AriaTop + 6, 1, 20), w)
    b2 := LongestRun(AriaRuns(AriaTop - 15, 2, 32), w)   ; рамку рвут ноты/пёрышко: дырки до ~26 px (24.11)
    ; ширина зоны не ограничена в пикселях: она растёт с каждой пойманной нотой (+~8%), в Resonance сжимается
    ; до ~35%, а у зачарованных удочек и сама больше (видео 24.11: 237 -> 360 px, в Resonance 83 px)
    if (b2 && b2[2] - b2[1] <= w * 0.92 && (!bar || b2[2] - b2[1] > bar[2] - bar[1]))
        bar := b2
    ; рыба: пёрышко на строке BY-53; из нескольких — ближайшее к прошлой рыбе
    ref := (LastFx != "" && LastFxMiss < 18) ? LastFx : bar ? (bar[1] + bar[2]) / 2 : w / 2
    fx := "", best := 1e9
    for r in AriaRuns(AriaTop - 53, 2, 4)
        if (r[2] - r[1] >= 6 && r[2] - r[1] <= 50 && Abs((r[1] + r[2]) / 2 - ref) < best)
            fx := (r[1] + r[2]) / 2, best := Abs(fx - ref)
    if (fx = "")
        LastFxMiss++
    else
        LastFx := fx, LastFxMiss := 0
    ; ноты: 5 строк от y≈200 экрана до полосы; нота только что пересекла строку -> время приземления
    ; по закону падения (запись всего экрана 23.11: нота появляется у верха экрана и падает ~1,4 с с ускорением)
    for i, dy in NoteRows {
        if !tall                                       ; строки нот в этом кадре не обновлялись
            break
        cur := []
        for r in AriaRuns(AriaTop - dy, 3, 4) {
            x := (r[1] + r[2]) / 2
            if (r[2] - r[1] < 2 || r[2] - r[1] > 80 || (dy < 60 && fx != "" && Abs(x - fx) < 35))
                continue
            cur.Push(x)
            seen := false
            for px in NotePrev[i]
                seen := seen || Abs(px - x) < 30
            if seen
                continue
            tl := now + NoteFallMs(BY - dy)
            ; нота падает ~1,44 с от верха экрана; если по закону падения она «появилась» раньше начала мини-игры —
            ; это не нота (живая проверка 24.11, тёмная пещера: через 0,26 с после старта «нота» с ETA 0,56 с,
            ; зона уезжала к ней через всю дорожку и возвращалась к рыбе)
            if (ReelStartMs && tl - NoteFallMs(80) < ReelStartMs - 250)
                continue
            ; та же нота, замеченная на строке выше раньше, — подтверждение падения. Персонаж (белые и сиреневые
            ; части тела) пересекает строки одновременно и не «падает» по закону — подтверждения не получит
            hits := 1, first := now, keep := []
            for n in NotePend
                if (Abs(n.x - (BX + x)) < 45 && Abs(n.t - tl) < 150 && now - n.first >= 60 && n.row < i)
                    hits := n.hits + 1, first := n.first
                else
                    keep.Push(n)
            keep.Push({x: BX + x, t: tl, hits: hits, first: first, row: i, judged: false})
            NotePend := keep
        }
        NotePrev[i] := cur
    }
    return {fx: fx = "" ? "" : BX + fx, bar: bar ? [BX + bar[1], BX + bar[2]] : 0}
}

Median(arr) {
    s := ""
    for v in arr
        s .= (s = "" ? "" : "`n") Round(v)
    s := StrSplit(Sort(s, "N"), "`n")
    return Integer(s[(s.Length + 1) // 2])
}
LongestRun(rr, w) {
    best := 0
    for r in rr
        if (r[2] - r[1] >= w * 0.035 && !(r[1] <= 2 && r[2] >= w - 3) && (!best || r[2] - r[1] > best[2] - best[1]))
            best := r
    return best
}
; ближайшая нота, которая ещё не упала (или падает прямо сейчас)
; закон падения ноты (подгонка по записи всего экрана, 1920×1080): y = 80 + 0,3255·t + 0,00017·t² (y — низ ноты,
; t — мс от появления), до полосы (y = 905) ~1440 мс. -> сколько мс ноте осталось падать с высоты y
NoteFallMs(y) {
    static a := 0.00017, b := 0.3255, c := 80.2
    T(yy) => (-b + Sqrt(b * b - 4 * a * (c - Min(yy, 905)))) / (2 * a)
    return T(905) - T(y)
}
; ближайшая нота из ещё не упавших; замеченная на одной строке — не нота (персонаж, свет).
; Когда именно вести под неё зону, решает Reel(): по расстоянию (вне Resonance) или сразу (в Resonance)
NextNote(now) {
    best := 0
    for n in NotePend
        if (n.hits >= 2 && n.t >= now - 30 && (!best || n.t < best.t))
            best := n
    return best
}
; итог по нотам: в момент падения нота над зоной? (для журнала)
; Судим только по кадру, где зона действительно видна (живая проверка 24.11: на последней ноте рыба
; ловилась, мини-игра исчезала, и нота считалась пропущенной, хотя зона стояла под ней).
; Одна нота, замеченная дважды (x отличается до ~45 px), засчитывается один раз.
; -> строка для журнала: "+x" поймана, "-x" пропущена
JudgeNotes(now, bar) {
    global NotePend, NoteGot, NoteMiss
    keep := [], out := ""
    for n in NotePend {
        if (bar && !n.judged && n.hits >= 2 && n.t <= now && now - n.t < 150) {
            n.judged := true
            dup := false
            for o in NotePend
                if (o != n && o.judged && Abs(o.x - n.x) < 60 && Abs(o.t - n.t) < 300)
                    dup := true
            if !dup {
                ; игра ловит ноту шире видимой зоны: живая проверка 24.11 — центр ноты в 7–44 px за краем,
                ; а зона после неё всё равно выросла (нота засчитана)
                ok := n.x >= bar[1] - 50 && n.x <= bar[2] + 50
                ok ? NoteGot++ : NoteMiss++
                out .= (ok ? "+" : "-") Round(n.x) " "
            }
        }
        if (n.t > now - 600)
            keep.Push(n)
    }
    NotePend := keep
    return out
}
NoteDump() {
    s := ""
    for n in NotePend
        s .= Round(n.x) "/" Round(n.t) "/" n.hits "/r" n.row " "
    return s
}
ResetNotes() {
    global NotePend := [], NotePrev := [[], [], [], [], [], []], NoteGot := 0, NoteMiss := 0
    global ReelStartMs := NowMs()                   ; начало мини-игры (ResetNotes зовут, как только её увидели)
}

; ---------------------------------------------------------------------
;  Oppressor (запись всего экрана 07.12, 9 снарядов: 5 отбито, 4 промаха; rec_oppressor, 1920×1080).
;  Дорожка: стальная рамка сверху, под ней чёрная полоса с тонкими стальными перегородками; зона стальная
;  (97,105,128), а пока рыба вне зоны — тёмная (30,40,32); рыба — светлый стальной «штырь» (161,186,208),
;  торчит выше и ниже дорожки (перегородки — только внутри неё). После промаха всё красное ~2 с.
;  Снаряд: на дорожке появляется рамка из белых уголков 146 px с ромбом «!» в центре — место падения.
;  Рамка 0,3 с стоит, потом сжимается к ромбу (до 53 px) и на ~1,5 с пропадает — шар упал.
;  Зоны нет на метке к ~1,27 с — шар срывается раньше и сразу MISS (2 случая). Зона на метке, а клавишу
;  не нажали до ~1,67 с — MISS (2 случая). Отбитые: отскок через 1,55–1,62 с после появления рамки.
;  После парирования шар летит по дуге без метки: 1,4 с, вершина на 640 px выше дорожки, по горизонтали
;  равномерно (3 дуги: 1384–1436 мс) — место второго падения считается по первым кадрам полёта.
;  Шар — чёрный круг ~110 px. Все размеры — доли ширины области (806 px в записи).
; ---------------------------------------------------------------------
OppK() => BW / 806
OppTop() => Rod = "opp" ? Round(700 * OppK()) : 0
; рамка метки у края дорожки выходит за неё на ~35 px — снимок шире области на OppPad с каждой стороны
OppPad() => Rod = "opp" ? Round(48 * OppK()) : 0
OppX0() => BX - OppPad()
OppReset() {
    global Opp := {ph: 0, t0: 0, mx: 0, seen: 0, gone: 0, wmin: 1, t1: 0, obs: [], x2: "", t2: 0, retry: false
        , keyUp: 0, cool: 0, ev: "", got: false, prev: [], bt: 0, burst: 0, glow: 0, taps: ""}
    global OppTall := false, OppParry := 0, OppMiss := 0
}
OppKey(down) {
    if !TestMode
        Send("{" ActionKey (down ? " down" : " up") "}")
}
; Нажатие с удержанием 120 мс, как у человека. Живая игра 07.12: нажатия на 30–35 мс игра не засчитала ни разу
; (за 0,1 с до падения, в момент пропажи рамки, серией) — MISS приходил, как без нажатия
OppPress(now) {
    o := Opp
    if !o.keyUp
        OppKey(true)
    o.keyUp := now + 120, o.taps .= Round(now - o.t0) " "
}
OppTap(now) {
    o := Opp
    if (o.keyUp && now >= o.keyUp)
        OppKey(false), o.keyUp := 0
}
; рамка дорожки на строке y: стальная (и над зоной тоже) или красная после промаха. -> {l, r, red} или 0
OppBorder(y) {
    if (y < 0 || y >= Cap.h)
        return 0
    w := Cap.w, base := Cap.bits + y * w * 4, x := 0, n := 0, red := 0, l := -1, r2 := -1, run := 0
    while (x < w) {
        p := NumGet(base, x * 4, "uint"), r := (p >> 16) & 0xFF, g := (p >> 8) & 0xFF, b := p & 0xFF
        isRed := r >= 110 && r - g >= 40 && r - b >= 35
        if (isRed || (b >= 45 && g >= r - 4 && b >= g - 10 && b - r <= 60)) {
            n++, red += isRed, run++
            if (run >= 5) {
                if (l < 0)
                    l := x - 8
                r2 := x
            }
        } else
            run := 0
        x += 2
    }
    if (n * 2 < w * 0.5 || l < 0)
        return 0
    return {l: l, r: r2, red: red * 3 > n}
}
; строка y — верх дорожки: рамка, а на 5 px ниже не меньше 20% чёрного (сама дорожка)
OppRowOK(y) {
    br := OppBorder(y)
    if (!br || y + 5 >= Cap.h)
        return 0
    ; рамка — линия в 2–3 px: строкой выше её уже нет. Живая игра 07.12 (камера в пол): доски пола того же
    ; серо-сиреневого цвета на 30 px выше дорожки принимались за рамку — 3 мини-игры подряд не узнаны
    if OppBorder(y - 3)
        return 0
    w := Cap.w, base := Cap.bits + (y + 5) * w * 4, x := br.l, n := 0, t := 0
    while (x <= br.r) {
        p := NumGet(base, x * 4, "uint")
        n += ((p >> 16) & 0xFF) < 26 && ((p >> 8) & 0xFF) < 16 && (p & 0xFF) < 16, t++
        x += 4
    }
    return n >= t * 0.2 ? br : 0
}
; сколько тонких светлых перегородок (2–10 px) на строке внутри дорожки — у дорожки их 5 и торцы
OppSeps(y, l, r) {
    if (y < 0 || y >= Cap.h)
        return 0
    base := Cap.bits + y * Cap.w * 4, x := Max(0, l), a := -1, n := 0
    while (x <= r + 1 && x <= Cap.w) {
        hit := false
        if (x <= r && x < Cap.w) {
            p := NumGet(base, x * 4, "uint")
            hit := Max((p >> 16) & 0xFF, (p >> 8) & 0xFF, p & 0xFF) >= 110
        }
        if hit {
            if (a < 0)
                a := x
        } else if (a >= 0) {
            n += x - a >= 2 && x - a <= 10
            a := -1
        }
        x++
    }
    return n
}
OppPin(p) {
    r := (p >> 16) & 0xFF, g := (p >> 8) & 0xFF, b := p & 0xFF
    return (r >= 120 && r <= 205 && g - r >= 10 && b - r >= 22 && b >= 170) || (r >= 150 && r - g >= 80 && r - b >= 80)
}
; рыба: узкий «штырь» на строке внутри дорожки, который продолжается над рамкой (перегородки там кончаются)
OppFindFish(ref) {
    k := OppK(), w := Cap.w, y := OppY + 5, ya := OppY - 9, yb := OppY + 48
    if (ya < 0)
        return ""
    base := Cap.bits + y * w * 4, x := OppTL + 6, a := -1, best := "", bestD := 1e9, x1 := OppTR - 6
    while (x <= x1 + 1) {
        hit := x <= x1 && OppPin(NumGet(base, x * 4, "uint"))
        if hit {
            if (a < 0)
                a := x
        } else if (a >= 0) {
            wd := x - a, c := (a + x - 1) // 2
            if (wd >= 4 && wd <= 24 * k) {
                ok := false
                for d in [-1, 0, 1]
                    ok := ok || OppPin(NumGet(Cap.bits, (ya * w + c + d) * 4, "uint"))
                if (ok && Abs(c - ref) < bestD)
                    best := c, bestD := Abs(c - ref)
            }
            a := -1
        }
        x++
    }
    return best
}
; зона: самый длинный не чёрный и не яркий отрезок строки (яркое — рыба, перегородки, уголки метки;
; чёрная дырка до 70 px — ромб «!» поверх зоны)
OppFindZone(mc) {
    global OppZW
    static cand := 0, cn := 0
    zw := OppZW
    k := OppK(), w := Cap.w, base := Cap.bits + (OppY + 14) * w * 4, gap := 70 * k, mh := 74 * k
    x := OppTL + 6, x1 := OppTR - 6, a := -1, b := -1000, bl := -1, br := -1, cc := 0
    while (x <= x1) {
        p := NumGet(base, x * 4, "uint"), m := Max((p >> 16) & 0xFF, (p >> 8) & 0xFF, p & 0xFF)
        ; не меньше 8 px подряд: размытые края перегородок и штыря рыбы — не зона
        ; поле метки (146 px) подкрашено и похоже на зону: сквозь него зона «продолжается», лишнее срежем ниже
        if (Abs(x - mc) <= mh) {
            if (a >= 0 && x - b <= gap)
                b := x
            cc := 0
        } else if (m >= 18 && m <= 150) {
            if (++cc >= 4) {
                if (x - b > gap) {
                    if (a >= 0 && b - a > br - bl)
                        bl := a, br := b
                    a := (x - 6 - (mc + mh) <= 4 && x > mc) ? Round(mc - mh) : x - 6    ; сразу за меткой — начало под ней
                }
                b := x
            }
        } else
            cc := 0
        x += 2
    }
    if (a >= 0 && b - a > br - bl)
        bl := a, br := b
    if (bl < 0 || br - bl < w * 0.04)
        return 0
    ; ширина зоны почти постоянна (после промаха чуть меньше). Вспышка парирования и шар рвут зону на куски —
    ; такой кадр не в счёт; новая ширина принимается, когда держится 8 кадров подряд
    zn := br - bl
    ; край зоны спрятан под меткой — достраиваем по известной ширине
    if (zw && mc > -500 && Abs(zn - zw) > 6) {
        if (bl < mc - mh - 4 && br >= mc - mh - 4 && br <= mc + mh + 14)    ; правый край зоны под меткой
            br := bl + zw, zn := zw
        else if (br > mc + mh + 4 && bl >= mc - mh - 14 && bl <= mc + mh + 4)   ; левый край под меткой
            bl := br - zw, zn := zw
    }
    if (zw && Abs(zn - zw) <= Max(8, zw * 0.06))
        return [bl, br]
    if (Abs(zn - cand) <= 12)
        cn++
    else
        cand := zn, cn := 1
    if (cn >= 6 || !zw && cn >= 2)
        zw := zn, OppZW := zn
    ; после промаха зона уже на ~15% (308 → 260 px) — это всё ещё зона; куски и склейки с меткой отличаются сильнее
    return (zw && zn >= zw * 0.7 && zn <= zw * 1.12) ? [bl, br] : 0
}
OppWhiteRuns(y) {
    out := []
    if (y < 0 || y >= Cap.h)
        return out
    w := Cap.w, base := Cap.bits + y * w * 4, x := 0, a := -1, mx := Max(8, 9 * OppK())
    while (x <= w) {
        hit := false
        if (x < w) {
            p := NumGet(base, x * 4, "uint")
            hit := ((p >> 16) & 0xFF) >= 232 && ((p >> 8) & 0xFF) >= 232 && (p & 0xFF) >= 232
        }
        if hit {
            if (a < 0)
                a := x
        } else if (a >= 0) {
            if (x - a >= 3 && x - a <= mx)
                out.Push([a, x - 1])
            a := -1
        }
        x++
    }
    return out
}
; метка падения: два белых уголка, оба видны на двух строках внутри дорожки. -> {l, r, c} (в кадре) или 0
OppFindMark() {
    k := OppK(), A := OppWhiteRuns(OppY + 5), B := OppWhiteRuns(OppY + 33), C := []
    for a in A
        for b in B
            if (Abs(a[1] - b[1]) <= 2 && Abs(a[2] - b[2]) <= 2) {
                C.Push(a)
                break
            }
    best := 0, bd := 0
    for i, a in C
        for j, b in C
            if (j > i && (d := b[2] - a[1]) >= 46 * k && d <= 152 * k && d > bd)
                bd := d, best := {l: a[1], r: b[2], c: (a[1] + b[2]) / 2}
    ; поле внутри рамки за ~0,25 с до её пропажи вспыхивает светло-голубым (161,192,220) — по этой смене цвета
    ; владелец и жмёт парирование. Смотрим сразу за обоими уголками (штырь рыбы того же цвета, но он один)
    if best
        best.glow := OppGlowAt(best.l + 10) && OppGlowAt(best.r - 10)
    return best
}
OppGlowAt(x) {
    n := 0
    for dy in [7, 9, 11]
        for dx in [-2, 0, 2] {
            p := NumGet(Cap.bits, ((OppY + dy) * Cap.w + Max(0, Min(Cap.w - 1, x + dx))) * 4, "uint")
            r := (p >> 16) & 0xFF, g := (p >> 8) & 0xFF, b := p & 0xFF
            n += b >= 150 && g >= 135 && b - r >= 20
        }
    return n >= 6
}
OppDark(x, y) {
    if (x < 0 || y < 0 || x >= Cap.w || y >= Cap.h)
        return false
    p := NumGet(Cap.bits, (y * Cap.w + x) * 4, "uint")
    return ((p >> 16) & 0xFF) < 46 && ((p >> 8) & 0xFF) < 46 && (p & 0xFF) < 46
}
; насколько тянется чёрное от точки в обе стороны по оси (dx, dy); дырки до 4 px — не обрыв
OppSpan(x, y, dx, dy, lim) {
    lo := 0, hi := 0
    for s in [-1, 1] {
        d := 0, miss := 0, last := 0
        while (d < lim && miss < 3) {
            d += 2
            if OppDark(x + s * d * dx, y + s * d * dy)
                last := d, miss := 0
            else
                miss++
        }
        if (s < 0)
            lo := -last
        else
            hi := last
    }
    return [lo, hi]
}
OppBallAt(cx, y, dmin, dmax) {
    v := OppSpan(cx, y, 0, 1, dmax)
    if (v[2] - v[1] < dmin || v[2] - v[1] > dmax)
        return 0
    cy := y + (v[1] + v[2]) // 2
    h := OppSpan(cx, cy, 1, 0, dmax)
    if (h[2] - h[1] < dmin || h[2] - h[1] > dmax)
        return 0
    cx += (h[1] + h[2]) // 2
    d := Round(0.42 * (h[2] - h[1])), n := 0      ; углы квадрата вокруг круга — не чёрные
    for s in [[-1, -1], [1, -1], [-1, 1], [1, 1]]
        n += !OppDark(cx + s[1] * d, cy + s[2] * d)
    return n >= 3 ? {x: cx, y: cy} : 0
}
; шар — чёрный круг ~110 px над дорожкой (чёрные питомцы игроков ~65 px и большие тени не подходят по размеру)
OppFindBalls() {
    out := []
    k := OppK(), w := Cap.w, dmin := 88 * k, dmax := 140 * k, cmin := 56 * k
    y := Max(2, OppY - Round(690 * k)), yEnd := OppY - Round(70 * k), stepY := Max(8, Round(26 * k))
    while (y < yEnd) {
        base := Cap.bits + y * w * 4, x := 0, a := -1, b := 0, miss := 0
        while (x < w + 12) {
            dark := false
            if (x < w) {
                p := NumGet(base, x * 4, "uint")
                dark := ((p >> 16) & 0xFF) < 46 && ((p >> 8) & 0xFF) < 46 && (p & 0xFF) < 46
            }
            if dark {
                if (a < 0)
                    a := x
                b := x, miss := 0
            } else if (a >= 0 && ++miss > 1) {
                if (b - a >= cmin && b - a <= dmax && (r := OppBallAt((a + b) // 2, y, dmin, dmax))) {
                    dup := false
                    for q in out
                        dup := dup || (Abs(q.x - r.x) < 40 && Abs(q.y - r.y) < 40)
                    if (!dup && out.Length < 4)
                        out.Push(r)
                }
                a := -1
            }
            x += 6
        }
        y += stepY
    }
    return out
}

; строка почти вся красная (вспышка промаха)
OppGlow(y) {
    w := Cap.w, base := Cap.bits + y * w * 4, x := 0, n := 0, t := 0
    while (x < w) {
        p := NumGet(base, x * 4, "uint"), r := (p >> 16) & 0xFF
        n += r >= 80 && r - ((p >> 8) & 0xFF) >= 40 && r - (p & 0xFF) >= 40, t++
        x += 4
    }
    return n * 2 >= t
}
SenseOpp() {
    global OppY, OppLost, OppLocT, OppMark, OppBall, OppRed, OppTL, OppTR, LastFx, LastFxMiss, OppZW, OppWhy
    CapInit()
    k := OppK(), top := OppTop()
    tall := TestMode || OppTall
    y0 := tall ? 0 : Max(0, top - Round(70 * k))
    OppMark := 0, OppBall := []
    if !DllCall("BitBlt", "ptr", Cap.mdc, "int", 0, "int", y0, "int", Cap.w, "int", Cap.h - y0
        , "ptr", Cap.scr, "int", OppX0(), "int", BY - top + y0, "uint", 0xCC0020)
        return {fx: "", bar: 0}
    ; верх дорожки: где была в прошлый раз, иначе ищем около области (не чаще 8 раз/с — поиск дорогой)
    br := 0
    if (OppY >= 0)
        for d in [0, -1, 1, -2, 2]
            if (br := OppRowOK(OppY + d)) {
                OppY += d
                break
            }
    ; Живая игра 08.12 (02:33:59–02:34:12): мини-игра шла 13 с, а строка оставалась 699 (настоящая рамка — 685):
    ; поиск запускался лишь после 20 неудач подряд и брал первую подходящую строку сверху. Теперь ищем сразу,
    ; как только прошлая строка не подошла, и берём строку, под которой видны перегородки дорожки
    if (!br && (TestMode || A_TickCount - OppLocT > 120)) {
        OppLocT := A_TickCount
        y := Max(y0 + 12, top - Round(45 * k)), y1 := Min(Cap.h - 40, top + BH - 12)
        while (y <= y1) {
            if ((b2 := OppRowOK(y)) && OppSeps(y + 5, b2.l, b2.r) >= 3) {
                br := b2, OppY := y
                break
            }
            y++
        }
    }
    ; рамка — 3–4 строки; все отступы считаем от её верхней строки (иначе строки зоны/уголков/вспышки плывут на 1–2 px)
    if br {
        loop 4 {
            if !(b2 := OppBorder(OppY - 1))
                break
            OppY--, br := b2
        }
    }
    static keepFx := "", keepBar := 0, keepT := 0
    x0 := OppX0()
    if !br {
        ; сразу после промаха вся дорожка ~0,4 с светится красным и не похожа на себя — мини-игра не кончилась:
        ; отдаём прошлые рыбу и зону (полоса всё равно оглушена)
        if (OppY >= 0 && keepFx != "" && NowMs() - keepT < 700 && OppGlow(OppY + 5)) {
            OppRed := true
            return {fx: keepFx, bar: keepBar}
        }
        OppLost++, LastFxMiss++
        if (OppLost > 30)
            OppZW := 0                               ; мини-игры нет — у следующей рыбы ширина зоны может быть другой
        OppWhy := "нет рамки дорожки (строка " OppY ", неудач подряд " OppLost ")"
        return {fx: "", bar: 0}
    }
    OppLost := 0, OppTL := br.l, OppTR := br.r, OppRed := br.red
    ref := (LastFx != "" && LastFxMiss < 25) ? LastFx : Cap.w / 2
    fx := OppFindFish(ref)
    ; вспышка парирования даёт ложный «штырь» далеко от рыбы — рыба за кадр так не прыгает
    if (fx != "" && LastFx != "" && LastFxMiss < 6 && Abs(fx - LastFx) > 120 * k)
        fx := ""
    if (fx = "") {
        LastFxMiss++
        if (LastFx != "" && LastFxMiss < 25)      ; штырь на миг закрыт шаром/вспышкой — рыба там же
            fx := LastFx
    } else
        LastFx := fx, LastFxMiss := 0
    if (m := OppFindMark())
        OppMark := {l: x0 + m.l, r: x0 + m.r, c: x0 + m.c, glow: m.glow}
    bar := OppFindZone(m ? m.c : -1000)
    ; шары: чёрные круги, кроме почти неподвижных (чёрная причёска персонажа и питомцы игроков того же размера
    ; качаются на месте; шар за 0,1 с пролетает десятки пикселей, кроме самой вершины дуги)
    static hist := []
    OppBall := []
    if tall {
        now := NowMs(), keep := []
        for h in hist
            if (now - h[1] < 400 && now >= h[1])
                keep.Push(h)
        hist := keep
        for b in OppFindBalls() {
            still := false
            for h in hist
                still := still || (now - h[1] >= 90 && Abs(h[2] - b.x) <= 14 && Abs(h[3] - b.y) <= 14)
            hist.Push([now, b.x, b.y])
            if !still
                OppBall.Push({x: x0 + b.x, y: b.y})
        }
    }
    res := {fx: fx = "" ? "" : x0 + fx, bar: bar ? [x0 + bar[1], x0 + bar[2]] : 0}
    OppWhy := fx = "" ? "дорожка есть (строка " OppY ", x " OppTL "–" OppTR "), рыбу не вижу" (bar ? "" : ", зону тоже")
        : bar ? "" : "дорожка и рыба есть, зону не вижу (ширина в памяти " OppZW ")"
    if (res.fx != "")
        keepFx := res.fx, keepT := NowMs()
    if res.bar
        keepBar := res.bar
    return res
}

; Диагностика «мини-игра идёт, а макрос ждёт поклёвку» (живая игра 08.12): раз в 2 с, пока ждём, пишем в журнал,
; что именно не узнано, и кладём снимок области в opp_debug (последние 40) — чтобы разобрать потом
OppDiag() {
    global OppDbgT
    static n := 0, last := ""
    if (Rod != "opp" || !Cap || A_TickCount - OppDbgT < 2000)
        return
    OppDbgT := A_TickCount
    dir := A_ScriptDir "\opp_debug"
    try DirCreate(dir)
    n := Mod(n, 40) + 1
    try SaveCap(dir "\wait_" Format("{:02}", n) ".png")
    if (OppWhy != last && OppWhy != "")
        try AddLog("Oppressor, жду поклёвку: " OppWhy " · снимок wait_" Format("{:02}", n) ".png")
    last := OppWhy
}
; сколько мс назад появилась рамка, если её ширина уже frac от начальной (сжатие неравномерное — таблица из записи)
OppAge(frac) {
    static T := [[0.97, 300], [0.89, 440], [0.76, 570], [0.66, 700], [0.57, 830], [0.49, 970], [0.44, 1100], [0.40, 1230], [0.37, 1380]]
    if (frac >= T[1][1])
        return 0
    for i, p in T
        if (frac >= p[1])
            return T[i - 1][2] + (T[i - 1][1] - frac) / (T[i - 1][1] - p[1]) * (p[2] - T[i - 1][2])
    return 1420
}
; по замеченным положениям шара: когда он отскочил (дуга известна — 1,4 с, вершина 640 px над дорожкой),
; его скорость по горизонтали от места первого падения -> где и когда упадёт второй раз
OppFit(o) {
    k := OppK(), H := 640 * k, k2 := H / 490000, ya := OppY + 21 - H, n := o.obs.Length, tls := []
    for i, p in o.obs {
        dir := i > 1 ? p[3] - o.obs[i - 1][3] : n > 1 ? o.obs[2][3] - p[3] : (p[1] - o.t1 < 600 ? -1 : 1)
        if (Abs(dir) < 1)
            continue
        tau := Sqrt(Max(0, p[3] - ya) / k2)
        tls.Push(dir < 0 ? p[1] - (700 - tau) : p[1] - (700 + tau))
    }
    if !tls.Length
        return
    tl := Median(tls), last := o.obs[n]
    if (last[1] - tl < 120)
        return
    x2 := o.mx + (last[2] - o.mx) / (last[1] - tl) * 1400
    o.x2 := Max(OppX0() + OppTL + 20, Min(OppX0() + OppTR - 20, x2)), o.t2 := tl + 1400
}
; шаг режима (каждый кадр, даже когда зону не видно — нажатия по времени):
; -> какую точку держать в зоне (экранный x) или "" — вести рыбу как обычно
OppStep(now) {
    global OppTall, OppParry, OppMiss
    o := Opp, k := OppK(), m := OppMark, o.ev := ""
    OppTap(now)
    if (o.ph && OppRed && now - (o.ph = 1 ? o.t0 : o.t1) > 250) {
        OppMiss++, o.ev := "miss" o.ph, o.ph := 0, o.cool := now + 2500, OppTall := false, o.burst := 0
        try AddLog("Oppressor: промах (MISS) через " Round(now - o.t0) " мс после рамки; нажатия на " o.taps "мс")
    }
    switch o.ph {
        case 0:
            if (m && now >= o.cool && !OppRed) {
                if (++o.seen >= 2) {
                    f := (m.r - m.l) / (146 * k)
                    o.ph := 1, o.t0 := now - OppAge(f) - 20, o.mx := m.c, o.gone := 0, o.wmin := f, o.prev := [], o.bt := 0, o.glow := 0, o.ev := "mark"
                    try AddLog("Oppressor: снаряд летит в x " Round(m.c) " — веду туда зону")
                }
            } else
                o.seen := 0
        case 1:
            if m
                o.mx := m.c, o.gone := 0, o.wmin := Min(o.wmin, (m.r - m.l) / (146 * k))
            else
                o.gone++
            el := now - o.t0
            ; шар пикирует к метке последние ~0,3 с. В записи парирование срабатывало ровно в момент падения,
            ; а без нажатия MISS приходил через ~0,1 с после него — значит клавишу надо нажать ДО падения:
            ; жмём, когда шар в 400 px над дорожкой (~0,1 с до удара). Запасной сигнал — рамка пропала
            ; Живая проверка 07.12 (14:52): нажал за ~0,1 с ДО падения (по пикирующему шару) — MISS. Сжимающаяся рамка —
            ; это подсказка времени: жать, когда она схлопнулась и пропала (в записи удачные парирования срабатывали
            ; через 60–100 мс после пропажи рамки, а без нажатия MISS приходил через ~165 мс)
            ; жмём по вспышке поля (2 кадра подряд); запасные сигналы — рамка пропала / вышло время
            o.glow := m && m.glow ? o.glow + 1 : 0
            if ((o.glow >= 2 && el >= 900) || (o.gone >= 2 && o.wmin <= 0.40 && el >= 1250) || (o.gone >= 3 && el >= 1380) || el >= 1540) {
                o.taps := ""
                OppPress(now)
                o.ph := 2, o.t1 := now, o.obs := [], o.x2 := "", o.got := false, o.ev := o.glow >= 2 ? "press1" : "press1g"
                OppTall := true
            }
        case 2:
            el := now - o.t1, n := o.obs.Length, best := 0, bd := 1e9
            for b in OppBall {
                if (b.y >= OppY - 90 * k)
                    continue
                if n {
                    q := o.obs[n], d := Sqrt((b.x - q[2]) ** 2 + (b.y - q[3]) ** 2)
                    if (d > 40 + 0.9 * (now - q[1]))
                        continue
                } else {
                    d := Abs(b.x - o.mx)
                    if (el < 140 || d > 160 * k)       ; раньше ~0,18 с шар после отскока не видно — это ещё первое падение
                        continue
                }
                if (d < bd)
                    best := b, bd := d
            }
            if best {
                o.obs.Push([now, best.x, best.y])
                ; отскок — это когда круг два кадра подряд летит вверх (после промаха мимо пролетает что угодно)
                if (!o.got && o.obs.Length >= 2 && best.y < o.obs[o.obs.Length - 1][3] - 4) {
                    o.got := true, OppParry++
                    try AddLog("Oppressor: отбил — шар отскочил (нажатия на " o.taps "мс после рамки), слежу, куда упадёт")
                }
                if o.got
                    OppFit(o)
                else if (o.obs.Length >= 4)
                    o.obs := []
            }
            if (!o.got && el > 800)
                o.ph := 0, o.cool := now + 500, OppTall := false, o.ev := "nobounce"
            else if (o.x2 != "" && now >= o.t2 - 250) {     ; как первое: за ~0,25 с до падения
                OppPress(now)
                o.ph := 3, o.cool := now + 1200, OppTall := false, o.ev := "press2"
                try AddLog("Oppressor: второе падение в x " Round(o.x2) " — парирую")
            }
        case 3:
            if (now >= o.cool)
                o.ph := 0
            else if (now > o.t2 + 300)
                return ""
    }
    return o.ph = 1 ? o.mx : o.ph >= 2 ? (o.x2 != "" ? o.x2 : o.mx) : ""
}

; --- зрение рыбалки: один захват полосы за шаг, поиск в памяти ---
CapInit() {
    global Cap
    h := BH + (AriaMode ? AriaTop : 0) + OppTop() + 2 * DuskPad()
    cw := BW + 2 * OppPad()
    if Cap && Cap.w = cw && Cap.h = h
        return
    CapFree()
    scr := DllCall("GetDC", "ptr", 0, "ptr")
    mdc := DllCall("CreateCompatibleDC", "ptr", scr, "ptr")
    bi := Buffer(40, 0)
    NumPut("uint", 40, bi, 0), NumPut("int", cw, bi, 4), NumPut("int", -h, bi, 8)
    NumPut("ushort", 1, bi, 12), NumPut("ushort", 32, bi, 14)
    hbm := DllCall("CreateDIBSection", "ptr", mdc, "ptr", bi, "uint", 0, "ptr*", &bits := 0, "ptr", 0, "uint", 0, "ptr")
    old := DllCall("SelectObject", "ptr", mdc, "ptr", hbm, "ptr")
    Cap := {scr: scr, mdc: mdc, hbm: hbm, old: old, bits: bits, w: cw, h: h}
}
CapFree() {
    global Cap
    if !Cap
        return
    DllCall("SelectObject", "ptr", Cap.mdc, "ptr", Cap.old)
    DllCall("DeleteObject", "ptr", Cap.hbm)
    DllCall("DeleteDC", "ptr", Cap.mdc)
    DllCall("ReleaseDC", "ptr", 0, "ptr", Cap.scr)
    Cap := 0
}
; ---------------------------------------------------------------------
;  Зрение 1.2 = зрение 1.0 (цвет рыбы и цвет полоски на средней строке) + три правки,
;  проверенные на записях игры (dist\debug_frames, ~29 тыс. кадров):
;   1. Полоска шире 70% области больше не отбрасывается (широкая зона удочек ~700 px была
;      «не видна» в половине кадров). Отбрасывается только яркое «на всю строку» (фон).
;   2. Рыба — узкий отрезок цвета рыбы, который продолжается вверх и вниз (линия рыбы).
;      Тёмная вода рядом с дорожкой того же цвета больше не принимается за рыбу.
;      Если отрезков несколько — берётся ближайший к прошлой рыбе (рыба не прыгает).
;   3. Цвета подбираются сами: если видна полоска, а рыба нет — цвет рыбы берётся с узкой
;      вертикальной линии; если видна рыба, а полоски нет — цвет полоски берётся вокруг рыбы.
;      Новый цвет принимается после 3 одинаковых находок подряд. Стандартные цвета игры
;      проверяются всегда, так что неудачный подбор ничего не ломает.
; ---------------------------------------------------------------------

Px(x, y) => NumGet(Cap.bits, (y * Cap.w + x) * 4, "uint") & 0xFFFFFF
Near(p, col, v) => Abs(((p >> 16) & 0xFF) - ((col >> 16) & 0xFF)) <= v
    && Abs(((p >> 8) & 0xFF) - ((col >> 8) & 0xFF)) <= v && Abs((p & 0xFF) - (col & 0xFF)) <= v
; Toxic Spire Rod: рыба с шансом становится фиолетовой и переливается из серой 0x7B8AAA в 0x430199
; (сказал владелец 30.11; все 99 подобранных за ночь цветов лежат на этой прямой, отклонение ≤ 9).
; col = FISH_BLEND — «любой цвет на этой прямой», иначе обычное сравнение с одним цветом
NearFish(p, col, v) {
    if (col != FISH_BLEND)
        return Near(p, col, v)
    r := (p >> 16) & 0xFF, g := (p >> 8) & 0xFF, b := p & 0xFF
    t := Max(0, Min(1, ((r - 123) * -56 + (g - 138) * -137 + (b - 170) * -17) / 22194))
    v += 2
    return Abs(r - 123 + 56 * t) <= v && Abs(g - 138 + 137 * t) <= v && Abs(b - 170 + 17 * t) <= v
}
OnBlend(c) => NearFish(c, FISH_BLEND, 4)
ColDiff(p, q) => Max(Abs(((p >> 16) & 0xFF) - ((q >> 16) & 0xFF)), Abs(((p >> 8) & 0xFF) - ((q >> 8) & 0xFF))
    , Abs((p & 0xFF) - (q & 0xFF)))
Lum(p) => ((p >> 16) & 0xFF) + ((p >> 8) & 0xFF) + (p & 0xFF)

; {fx: центр рыбы или "", bar: [левый, правый] или 0}
Sense() {
    global LastFx, LastFxMiss, DuskMode, DuskSeen, DuskStd, FishColor, BarColor
    if (Rod = "opp")
        return SenseOpp()
    if AriaMode
        return SenseAria()
    CapInit()
    if !DllCall("BitBlt", "ptr", Cap.mdc, "int", 0, "int", 0, "int", Cap.w, "int", Cap.h
        , "ptr", Cap.scr, "int", BX, "int", BY - DuskPad(), "uint", 0xCC0020)
        return {fx: "", bar: 0}
    mid := Cap.h // 2
    ; Duskwire ищем первым: на его кадрах обычные цвета дают ложное (белая рыба = «зона» 12–15 px,
    ; подобранные с фона цвета) — живая игра 30.11: «рыбы» по 50–240 с и «на рыбе 0%»
    if (Rod = "dusk")
        return SenseDusk(mid, true) || {fx: "", bar: 0}
    if (Rod = "auto" && (d := SenseDusk(mid, DuskMode))) {
        if !DuskMode {
            DuskMode := true
            try AddLog("Удочка Duskwire: зона тёмная, рыба белая — веду по ним")
            try UpdateAriaHint()
            if (FishColor != FISH_STD || BarColor != BAR_STD) {
                FishColor := FISH_STD, BarColor := BAR_STD     ; подобранное на этом фоне — мусор
                try SaveSettings()
                try AddLog("Подобранные цвета сброшены на стандартные")
            }
        }
        DuskSeen := A_TickCount, DuskStd := 0
        return d
    }
    ; режим держится, пока не появится настоящая обычная мини-игра (зона стандартного цвета ≥ 40 px,
    ; сплошная, и тёмная рыба — 30 кадров подряд) или Duskwire не видно минуту
    if DuskMode {
        b := FindBar(mid, BAR_STD)
        f := b && b[3] >= 0.85 && b[2] - b[1] >= 40 ? FindFish(mid, FISH_STD, (b[1] + b[2]) / 2) : ""
        DuskStd := f != "" ? DuskStd + 1 : 0
        if (DuskStd < 30 && A_TickCount - DuskSeen < 60000)
            return {fx: "", bar: 0}
        DuskMode := false, DuskStd := 0
        try AddLog("Duskwire больше не видно — обычный режим")
        try UpdateAriaHint()
    }
    ; сначала стандартные цвета игры, потом подобранные/выбранные: неудачный подбор не перебьёт стандарт
    bar := FindBar(mid, BAR_STD)
    if (!bar && BarColor != BAR_STD)
        bar := FindBar(mid, BarColor)
    ref := (LastFx != "" && LastFxMiss < 18) ? LastFx : bar ? (bar[1] + bar[2]) / 2 : Cap.w / 2
    fx := FindFish(mid, FISH_STD, ref)
    ; Chasm Stalker: рыба 127–128,53–54,53–54 — подобранный цвет может быть 0x803535, не ровно FISH_CHASM
    chasmCol := Near(FishColor, FISH_CHASM, 6)
    if (fx = "" && Rod = "toxic")
        fx := FindFish(mid, FISH_BLEND, ref)
    global ChasmFish := false
    ; подобранный цвет лежит на переливе Toxic Spire — ищем сразу весь перелив, а не один его оттенок
    ; (иначе цвет «уезжает» и подбирается заново раз в секунду: 61 раз за 2,5 мин 30.11)
    if (fx = "" && FishColor != FISH_STD)
        fx := FindFish(mid, OnBlend(FishColor) ? FISH_BLEND : FishColor, ref), ChasmFish := chasmCol && fx != ""
    if (fx = "" && !chasmCol)
        fx := FindFish(mid, FISH_CHASM, ref), ChasmFish := fx != ""
    ; Chasm Stalker: зона красная с переливом (0x913B3B…0xB44B4B), а над украшением в центре шкалы —
    ; розоватая (0xA3555A); по одному цвету она рвётся на куски (живая запись 29.11) → правило «яркий красный»
    if ChasmFish {
        rb := FindBarRed(mid)
        if (rb && (!bar || rb[2] - rb[1] > bar[2] - bar[1]))
            bar := rb
    }
    if (fx = "")
        LastFxMiss++
    else
        LastFx := fx, LastFxMiss := 0
    if ((fx = "") != (!bar))                      ; видно одно из двух — подбираем цвет второго
        LearnColors(mid, fx, bar)
    else if (fx = "")                             ; не видно ничего — может, у удочки оба цвета свои
        LearnPair(mid)
    return {fx: fx = "" ? "" : BX + fx, bar: bar ? [BX + bar[1], BX + bar[2]] : 0}
}

; Duskwire (кадр владельца 30.11): зона непрозрачная серая, слева направо темнеет 0x363636 → 0x000000,
; рыба — белая линия 0xFFFFFF. Включается сам, когда обычные цвета не видны, а такая пара видна;
; в режиме (keep) зона без рыбы тоже годится — рыба на миг пропадает под украшениями
; Duskwire: полоса прыгает вверх-вниз (кадры dusk_frames 30.11: дорожка то в строках 0–22 области, то ниже на ~30 px),
; а одна средняя строка проходила по краю дорожки или мимо неё — зона «пропадала», макрос вёл вслепую.
; Снимок на Duskwire выше и ниже области на DuskPad, зона ищется сначала на прошлой строке, потом ±3, ±6 … ±30
DuskPad() => (Rod = "dusk" || DuskMode) && !AriaMode ? 32 : 0
SenseDusk(mid, keep) {
    global LastFx, LastFxMiss, DuskShots, DuskRow
    r0 := (DuskRow >= 2 && DuskRow < Cap.h - 2) ? DuskRow : mid
    z := 0, zr := r0
    loop 21 {
        i := A_Index - 1, y := r0 + (Mod(i, 2) ? -1 : 1) * ((i + 1) // 2) * 3
        if (y < 2 || y > Cap.h - 3)
            continue
        if !(c := FindBarDusk(y, keep))
            continue
        ; та же строка, что в прошлом кадре, и зона с видимым левым краем нужной ширины — верим без перепроверки:
        ; перепроверка каждого кадра замедлила цикл с ~40 до ~26 кадров/с, и зону стало раскачивать (30.11, 23:09)
        if (!i && (c[4] || c[5]) && DuskW && Abs(c[2] - c[1] - DuskW) <= 4) {
            z := c, zr := y
            break
        }
        c2 := y + 3 <= Cap.h - 3 ? FindBarDusk(y + 3, keep) : 0
        if (!c2 || Abs(c2[1] - c[1]) > 6)
            c2 := y - 3 >= 2 ? FindBarDusk(y - 3, keep) : 0
        if (!c2 || Abs(c2[1] - c[1]) > 6)
            continue
        if (!z || (c[4] && !z[4]) || (c[5] && !z[5]))
            z := c, zr := y
        if c[4]                                    ; целая зона — дальше не ищем
            break
    }
    if z
        DuskRow := zr
    mid := zr
    if !z {
        if !keep
            return 0
        ; зоны не видно, а рыба есть — ведём по рыбе (Reel сам держит прогноз зоны), а не бросаем подсечку
        ref := (LastFx != "" && LastFxMiss < 18) ? LastFx : Cap.w / 2
        fx := FindFish(mid, 0xFFFFFF, ref)
        if (fx = "")
            return 0
        DuskLostShot("zone")
        LastFx := fx, LastFxMiss := 0
        return {fx: BX + fx, bar: 0}
    }
    ; обрывок зоны — сохранить кадр (до 40 за запуск), чтобы потом понять, откуда они берутся
    if (!z[5] && DuskW && !TestMode && DuskShots < 40) {     ; левый край виден — достройка точная, кадр не нужен
        dir := A_ScriptDir "\dusk_frames"
        if !DuskShots++ {
            try DirCreate(dir)
            try AddLog("Зона Duskwire видна обрывком — достраиваю по ширине " DuskW " px; кадры сохраняю в dusk_frames (до 40)")
        }
        try SaveCap(dir "\" FormatTime(, "HHmmss") "_" A_MSec "_" z[1] "-" z[2] ".png")
    }
    ref := (LastFx != "" && LastFxMiss < 18) ? LastFx : (z[1] + z[2]) / 2
    fx := FindFish(mid, 0xFFFFFF, ref)
    if (fx = "") {
        if !keep
            return 0
        DuskLostShot("fish")
        LastFxMiss++
    } else
        LastFx := fx, LastFxMiss := 0
    return {fx: fx = "" ? "" : BX + fx, bar: [BX + z[1], BX + z[2]]}
}
; во время подсечки на Duskwire что-то пропало — снимок кадра (до 40 за запуск, не чаще 10 раз/с): живая игра 30.11,
; рыбы по ~4 с — макрос на 2,5–3-й секунде перестал видеть зону или рыбу, бросил подсечку и стал забрасывать
DuskLostShot(why) {
    global DuskLost
    static lostT := 0, files := []
    if (TestMode || !Running || A_TickCount - lostT < 100)
        return
    lostT := A_TickCount
    dir := A_ScriptDir "\dusk_frames"
    if !DuskLost++ {
        try DirCreate(dir)
        try AddLog("Duskwire: во время подсечки пропадает " (why = "zone" ? "зона" : "рыба") " — последние 80 таких кадров храню в dusk_frames (lost_…)")
    }
    f := dir "\lost_" FormatTime(, "HHmmss") "_" A_MSec "_" why ".png"
    try {
        if SaveCap(f)
            files.Push(f)
    }
    while (files.Length > 80)
        try FileDelete(files.RemoveAt(1))
}
; серая (R≈G≈B) тёмная полоса ≥ 30 px, которая слева направо только темнеет: от ≥ 0x18 выше конца до ≤ 0x0C;
; светлые куски до 14 px внутри (рыба, её сглаженные края) пропускаются.
; Целая зона (от 0x30+ до 0x00, не упирается в рыбу) берётся как есть и даёт ширину DuskW. Обрывок (живая игра
; 30.11: в первые ~0,5 с движения зона видна кусками по 40–48 px, рыба «вне зоны» — макрос жал не туда)
; достраивается: по яркости первой точки видно, где она в зоне (таблица перехода с кадра владельца), ширина — DuskW
FindBarDusk(row, dim := true) {
    global DuskW, DuskWKey
    if (DuskWKey != BX "_" BW)
        DuskW := 0, DuskWKey := BX "_" BW
    w := Cap.w, best := 0, dz := 0, l := -1, r := -1, sv := 0, pv := 0, gap := 0, lb := -99, lw := -99, sb := false
    loop w + 1 {
        x := A_Index - 1
        if (x < w) {
            p := Px(x, row), cr := (p >> 16) & 0xFF, cg := (p >> 8) & 0xFF, cb := p & 0xFF
            ; серая — или красновато-бурая: рыба вне зоны, зона тускнеет и краснеет (кадры 30.11, 22:39:
            ; 0x0F0C09 → 0x000000, далеко — 0x110707 → 0x050202). Дорожка синеватая (0x0F141B) — не подходит
            v := Max(cr, cg, cb)
            dark := v <= 0x40 && (v - Min(cr, cg, cb) <= 4 || (dim && v <= 0x18 && cr >= cg && cg >= cb && cr - cb <= 0x12))
            if (cg >= 0xC0)
                lw := x                            ; белое — рыба (светлая рамка зоны 0x59 не в счёт)
        } else
            dark := false, cg := 0, v := 0
        if (l >= 0 && dark && x - lb <= 3 && v <= pv + 12) {   ; сглаженный край рыбы (0x06, 0x0E) — не в счёт
            gap := 0
            continue
        }
        if (l >= 0 && dark && v <= pv + 3) {     ; продолжается
            r := x, pv := Min(pv, v), gap := 0
            continue
        }
        if (l >= 0 && !dark && x < w && gap < 14 && cg > 0x40) {   ; светлое внутри — рыба
            if (r - l < 4 && !gap) {               ; перед рыбой 1–3 px дорожки — это не зона, начать заново за рыбой
                l := -1
                continue
            }
            gap++, lb := x
            continue
        }
        if (l >= 0 && r - l >= 30 && sv - pv >= 0x18 && pv <= 0x0C && sv <= 0x48) {
            eb := x - lw <= 4 || (x < w && cg >= 0xC0)          ; упёрлась в рыбу справа
            whole := sv >= 0x30 && pv <= 0x02 && !sb && !eb
            if (whole && r - l >= 40 && r - l <= w * 0.6)
                DuskW := DuskW ? Round(0.8 * DuskW + 0.2 * (r - l)) : r - l
            if whole
                zl := l, zr := r
            else if (DuskW && sv >= 0x08)
                zl := l - DuskOff(sv) * DuskW / 76, zr := zl + DuskW
            else if (DuskW && pv <= 0x02)
                zr := r + (eb ? 6 : 0), zl := zr - DuskW
            else {
                k := (sv - pv) / (r - l)
                zl := l - Min(20, Max(0, (0x36 - sv) / k)), zr := r + Min(20, Max(0, pv / k))
            }
            c := [Max(0, Round(zl)), Min(w - 1, Round(zr)), 1.0, whole, whole || (sv >= 0x30 && !sb)]   ; 5-е: левый край виден
            if (!best || (whole && !best[4]) || (whole = best[4] && zr - zl > best[2] - best[1]))
                best := c
        } else if (dim && l >= 0 && !best && sv >= 0x0A && sv < 0x18 && pv <= 0x02 && r - l >= (DuskW ? DuskW * 0.8 : 50)
            && r - l <= (DuskW ? DuskW * 1.15 : 120) && !sb) {
            ; рыба далеко вне зоны — зона тускнеет ~втрое (кадры dusk_frames 30.11: 0x10 → 0x00 на всю ширину).
            ; Левый край тусклой зоны — это и есть её начало (0x36 × 0,3 ≈ 0x10)
            if (!dz || r - l > dz[2] - dz[1])
                dz := [l, Min(w - 1, DuskW ? l + DuskW : r), 1.0, false, true]
        }
        l := -1, gap := 0
        if dark
            l := x, r := x, sv := v, pv := v, sb := x - lw <= 4    ; началась сразу за рыбой
    }
    return best ? best : dz
}
; где в зоне Duskwire точка такой яркости: px от левого края при ширине 76 (кадр владельца 30.11, строка 108)
DuskOff(v) {
    static DV := [0x36, 0x2E, 0x2C, 0x2A, 0x28, 0x26, 0x24, 0x22, 0x20, 0x1F, 0x1D, 0x1B, 0x19, 0x17, 0x15, 0x14
        , 0x13, 0x12, 0x11, 0x10, 0x0F, 0x0E, 0x0D, 0x0C, 0x0B, 0x0A, 0x09, 0x08]
    static DO := [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15.5, 17.5, 19, 20.5, 22, 23, 24.5, 26, 27.5, 29, 30.5, 32, 33]
    if (v >= DV[1])
        return 0
    loop DV.Length - 1
        if (v >= DV[A_Index + 1])
            return DO[A_Index] + (DO[A_Index + 1] - DO[A_Index]) * (DV[A_Index] - v) / (DV[A_Index] - DV[A_Index + 1])
    return DO[DO.Length]
}
; кадр полосы (снимок Cap) в PNG — для разбора обрывков зоны Duskwire
SaveCap(path) {
    DllCall("LoadLibrary", "str", "gdiplus", "ptr")
    si := Buffer(24, 0), NumPut("uint", 1, si), tok := 0, bmp := 0
    DllCall("gdiplus\GdiplusStartup", "ptr*", &tok, "ptr", si, "ptr", 0)
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", Cap.w, "int", Cap.h, "int", Cap.w * 4, "int", 0x22009, "ptr", Cap.bits, "ptr*", &bmp)
    clsid := Buffer(16), DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)
    r := DllCall("gdiplus\GdipSaveImageToFile", "ptr", bmp, "wstr", path, "ptr", clsid, "ptr", 0)
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp), DllCall("gdiplus\GdiplusShutdown", "ptr", tok)
    return r = 0
}

; самый длинный отрезок цвета полоски (дырки до 40 px — иконка рыбы); «на всю строку» = фон
FindBar(row, col) {
    w := Cap.w, curL := -1, lastB := -1000, bestL := -1, bestR := -1, cnt := 0, bestN := 0
    loop w {
        x := A_Index - 1
        p := Px(x, row)
        if (Near(p, col, BarVar) && !Near(p, FishColor, FishVar)) {
            if (x - lastB > 40) {
                if (curL >= 0 && lastB - curL > bestR - bestL)
                    bestL := curL, bestR := lastB, bestN := cnt
                curL := x, cnt := 0
            }
            lastB := x, cnt++
        }
    }
    if (curL >= 0 && lastB - curL > bestR - bestL)
        bestL := curL, bestR := lastB, bestN := cnt
    if (bestL < 0 || bestR - bestL < 12 || (bestL <= 2 && bestR >= w - 3))
        return 0
    return [bestL, bestR, bestN / (bestR - bestL + 1)]     ; третье — доля закрашенного (буквы ~0,5, зона ~1)
}

; зона Chasm Stalker: R ≥ 136 и R заметно больше G и B (тёмная дорожка, фон и рыба 128,53,53 не подходят);
; провалы до 80 px — рыба и кружок-украшение в центре шкалы
FindBarRed(row) {
    w := Cap.w, curL := -1, lastB := -1000, bestL := -1, bestR := -1, cnt := 0, bestN := 0
    loop w {
        x := A_Index - 1
        p := Px(x, row), r := (p >> 16) & 0xFF, g := (p >> 8) & 0xFF, b := p & 0xFF
        if (r >= 136 && r - g >= 45 && r - b >= 35) {
            if (x - lastB > 80) {                   ; над кружком в центре шкалы зона серо-розовая ~65 px
                if (curL >= 0 && lastB - curL > bestR - bestL)
                    bestL := curL, bestR := lastB, bestN := cnt
                curL := x, cnt := 0
            }
            lastB := x, cnt++
        }
    }
    if (curL >= 0 && lastB - curL > bestR - bestL)
        bestL := curL, bestR := lastB, bestN := cnt
    if (bestL < 0 || bestR - bestL < 12 || (bestL <= 2 && bestR >= w - 3))
        return 0
    return [bestL, bestR, bestN / (bestR - bestL + 1)]
}

; рыба: узкий отрезок цвета рыбы, подтверждённый строками выше и ниже; ближайший к ref
FindFish(mid, col, ref) {
    w := Cap.w, h := Cap.h
    for off in [0, -4, 4, -8, 8] {
        row := mid + off
        if (row < 0 || row >= h)
            continue
        best := "", bestD := 1e9, a := -1, b := -1
        loop w {
            x := A_Index - 1
            if NearFish(Px(x, row), col, FishVar) {
                if (a >= 0 && x - b <= 3)
                    b := x
                else {
                    if (a >= 0)
                        FishCand(a, b, row, col, ref, &best, &bestD)
                    a := x, b := x
                }
            }
        }
        if (a >= 0)
            FishCand(a, b, row, col, ref, &best, &bestD)
        if (best != "")
            return best
    }
    return ""
}
FishCand(a, b, row, col, ref, &best, &bestD) {
    if (b - a > 30 || a <= 1 || b >= Cap.w - 2 || IsDecoy((a + b) / 2))
        return
    c := (a + b) // 2, sup := 0, v := FishVar + 6
    for d in [-6, -3, 3, 6] {
        y := Max(0, Min(Cap.h - 1, row + d))
        if (NearFish(Px(c - 1, y), col, v) || NearFish(Px(c, y), col, v) || NearFish(Px(c + 1, y), col, v))
            sup++
    }
    if (sup < 3)
        return
    if (Abs((a + b) / 2 - ref) < bestD)
        best := (a + b) / 2, bestD := Abs(best - ref)
}

; --- автоподбор цветов (не чаще 10 раз/с) ---
LearnColors(mid, fx, bar) {
    global LearnLast, LearnF, LearnB
    t := A_TickCount
    if (t - LearnLast < 100 && !TestMode)
        return
    LearnLast := t
    if bar {
        ; только сплошная зона (не надпись «Click & Hold Anywhere!») и линия внутри неё
        ; (светящийся белый предмет ~20 px у края экрана — тоже не зона: настоящая шире 40 px)
        f := bar[3] >= 0.85 && bar[2] - bar[1] >= 40 ? FindFishLine(mid, [bar[1] - 8, bar[2] + 8]) : ""
        LearnF := Remember(LearnF, f)
        if Settled(LearnF)
            Adopt("fish", LearnF[3][1]), LearnF := []
    } else {
        c := BarAround(mid, fx)
        LearnB := Remember(LearnB, c = "" ? "" : [c, fx])
        if Settled(LearnB)
            Adopt("bar", LearnB[3][1]), LearnB := []
    }
}
; находки [цвет, x]: подряд одного цвета; принимаем после 3, если рыба за это время сдвинулась
; (у мини-игры рыба всё время движется, у неподвижного фона — нет)
Remember(arr, c) {
    if (c = "")
        return []
    if (arr.Length && ColDiff(arr[arr.Length][1], c[1]) > 16)
        return [c]
    arr.Push(c)
    if (arr.Length > 3)
        arr.RemoveAt(1)
    return arr
}
Settled(arr) => arr.Length >= 3 && (Abs(arr[3][2] - arr[1][2]) >= 2 || Abs(arr[2][2] - arr[1][2]) >= 2)
; рыба белая (как зона) или цвета рыбы и полоски почти одинаковые — подбор ошибся
; (04.12: полоска подобралась 0xD0D0D0, и белые куски зоны стали «рыбой» 0xF1F1F1)
ColorsPoisoned(f, b) => ColDiff(f, b) <= 20 || ColDiff(f, BAR_STD) <= 40 || ColDiff(b, FISH_STD) <= 20
Adopt(which, c) {
    global FishColor, BarColor
    if (which = "fish" ? ColorsPoisoned(c, BarColor) : ColorsPoisoned(FishColor, c))
        return
    if (which = "fish")
        FishColor := c
    else
        BarColor := c
    SaveSettings()
    try UpdateCalibInfo()
    try AddLog("Цвет " (which = "fish" ? "рыбы" : "полоски") " подобран сам: " Format("0x{:06X}", c))
}
FishSelfTest(list, out) {
    global Cap
    CapInit()
    scr := Cap.scr, mdc := DllCall("CreateCompatibleDC", "ptr", scr, "ptr"), res := ""
    for path in StrSplit(FileRead(list, "UTF-8"), "`n", "`r") {
        if (path = "")
            continue
        if (path = "RESET") {                      ; новая мини-игра — забыть прошлую рыбу
            global LastFxMiss := 99
            continue
        }
        if InStr(path, "|") {
            pt := StrSplit(path, "|"), path := pt[1]
            global TestNow := Float(pt[2])
        }
        hb := LoadPicture(path)
        old := DllCall("SelectObject", "ptr", mdc, "ptr", hb, "ptr")
        Cap.scr := mdc
        s := Sense()
        oppOut := ""
        if (Rod = "opp") {
            if !Opp
                OppReset()
            ot := OppStep(TestNow)
            oppOut := ";" (OppMark ? Round(OppMark.l - BX) ";" Round(OppMark.r - BX) : ";") ";" (OppBall.Length ? Round(OppBall[1].x - BX) ";" OppBall[1].y : ";")
                . ";" Opp.ph ";" Opp.ev ";" (ot = "" ? "" : Round(ot - BX)) ";" (Opp.x2 = "" ? "" : Round(Opp.x2 - BX)) ";" Round(Opp.t2) ";" OppRed ";" OppY ";" OppWhy ";" OppZW ";" OppTL ";" OppTR
        }
        Cap.scr := scr
        DllCall("SelectObject", "ptr", mdc, "ptr", old)
        DllCall("DeleteObject", "ptr", hb)
        res .= (s.fx = "" ? "" : Round(s.fx - BX, 1)) ";" (s.bar ? (s.bar[1] - BX) ";" (s.bar[2] - BX) : ";")
            . ";" Format("0x{:06X}", FishColor) ";" Format("0x{:06X}", BarColor)
            . ";" ((n := AriaMode ? NextNote(NowMs()) : 0) ? Round(n.x - BX) ";" Round(n.t) : ";")
            . ";" NoteDump() oppOut "`n"
    }
    DllCall("DeleteDC", "ptr", mdc)
    FileAppend(res, out, "UTF-8")
}
; узкая (2–16 px) ровная линия, заметно отличная от соседей слева и справа и того же цвета выше и ниже;
; ищется внутри полоски и рядом с ней
; оба цвета неизвестны: светлая ровная полоса + линия рыбы рядом, 3 раза подряд одинаковые цвета,
; и рыба за это время сдвинулась (неподвижный фон за мини-игру не примется)
LearnPair(mid) {
    global LearnLast, LearnP
    if (A_TickCount - LearnLast < 100 && !TestMode)
        return
    LearnLast := A_TickCount
    z := FlatBright(mid)
    f := z ? FindFishLine(mid, [z[1] - 60, z[2] + 60]) : ""
    if !f {
        LearnP := []
        return
    }
    zc := Px(z[1] + 3, mid)
    if (LearnP.Length && (ColDiff(LearnP[1][1], zc) > 16 || ColDiff(LearnP[1][2], f[1]) > 16))
        LearnP := []
    LearnP.Push([zc, f[1], f[2]])
    if (LearnP.Length < 3)
        return
    moved := Abs(LearnP[3][3] - LearnP[1][3]) >= 2 || Abs(LearnP[2][3] - LearnP[1][3]) >= 2
    if (moved && !ColorsPoisoned(LearnP[3][2], LearnP[3][1])) {
        global FishColor := FISH_STD, BarColor := BAR_STD     ; новая пара целиком, без смеси со старой
        Adopt("bar", LearnP[3][1]), Adopt("fish", LearnP[3][2])
        LearnP := []
    } else
        LearnP.RemoveAt(1)
}
; самый длинный ровный кусок строки (≥ 40 px), заметно светлее того, что за его краями
FlatBright(mid) {
    w := Cap.w, best := 0, l := 0, prev := Px(0, mid)
    loop w {
        x := A_Index
        p := x < w ? Px(x, mid) : -1
        if (x < w && ColDiff(p, prev) <= 10) {
            prev := p
            continue
        }
        r := x - 1
        if (r - l >= 40 && !(l <= 2 && r >= w - 3) && r - l <= w * 0.95 && (!best || r - l > best[2] - best[1])) {
            c := Px(l + 3, mid)
            outL := l > 3 ? Lum(Px(l - 3, mid)) : 9999, outR := r < w - 4 ? Lum(Px(r + 3, mid)) : 9999
            if (Lum(c) >= 360 && Lum(c) - Min(outL, outR) >= 60)
                best := [l, r]
        }
        l := x, prev := p
    }
    return best
}
FindFishLine(mid, bar) {
    w := Cap.w, h := Cap.h
    x0 := Max(6, bar[1]), x1 := Min(w - 7, bar[2])
    x := x0
    while (x <= x1) {
        p := Px(x, mid)
        if (ColDiff(p, Px(x - 4, mid)) < 45) {
            x++
            continue
        }
        e := x                                     ; конец ровного куска того же цвета
        while (e + 1 <= x1 && ColDiff(Px(e + 1, mid), p) <= 18 && e - x < 17)
            e++
        if (e - x >= 1 && e - x <= 15 && ColDiff(p, Px(Min(w - 1, e + 4), mid)) >= 45 && !Near(p, BarColor, BarVar)
            && ColDiff(p, BAR_STD) > 40) {
            c := (x + e) // 2, pc := Px(c, mid), ok := 0
            for d in [-6, -3, 3, 6]
                ok += ColDiff(Px(c, Max(0, Min(h - 1, mid + d))), pc) <= 20
            if (ok >= 3 && !IsDecoy(c))
                return [pc, c]
        }
        x := e + 1
    }
    return ""
}
; рыба внутри полоски: слева и справа от рыбы один и тот же ровный цвет, светлее того, что за краями полоски
BarAround(mid, fx) {
    w := Cap.w
    xl := Round(fx) - 8, xr := Round(fx) + 8
    if (xl < 2 || xr > w - 3)
        return ""
    pl := Px(xl, mid), pr := Px(xr, mid)
    if (ColDiff(pl, pr) > 16)
        return ""
    l := xl                                        ; ровный кусок влево и вправо
    while (l > 0 && ColDiff(Px(l - 1, mid), pl) <= 16)
        l--
    r := xr
    while (r < w - 1 && ColDiff(Px(r + 1, mid), pr) <= 16)
        r++
    if (r - l < 30 || (l <= 2 && r >= w - 3) || r - l > w * 0.95)
        return ""
    outL := l > 3 ? Lum(Px(l - 3, mid)) : 9999, outR := r < w - 4 ? Lum(Px(r + 3, mid)) : 9999
    ; полоска светлая и заметно светлее дорожки (у Chasm Stalker зона тёмно-красная, яркость ~190–330)
    if (Lum(pl) < (ChasmFish || Near(FishColor, FISH_CHASM, 6) ? 170 : 360) || Lum(pl) - Min(outL, outR) < 60)
        return ""
    return pl
}

; Шкала силы заброса. Живая проверка 24.11 (Pinion's Aria, Crystal Cove, снимки при зажатой ЛКМ):
; вертикальная шкала ~215 px в ~150 px левее центра экрана; рамка — две чёрные колонки по 1 px
; (0–14 яркости) на расстоянии ~9 px, внутри белая заливка снизу (186–254), пустая часть тёмная.
; (Python 2.5: шкала 77–120 px, рамка шире, пустое серое — правило ниже подходит и туда.)
; Ищем на строках через 8 px узор «чёрный | 2–12 px белого | чёрный»; шкала — если такой узор
; на одном x (±2) нашёлся хотя бы на 4 строках (заливка ≥ ~30 px). Снимки: 9–27 строк из 5 кадров.
CastBarSeen() {
    static g := 0
    s := A_ScreenHeight / 1080
    x0 := A_ScreenWidth // 2 - Round(300 * s), y0 := Round(A_ScreenHeight * 0.25)
    w := Round(600 * s), h := Round(A_ScreenHeight * 0.55)
    if !g {
        scr := DllCall("GetDC", "ptr", 0, "ptr"), mdc := DllCall("CreateCompatibleDC", "ptr", scr, "ptr")
        bi := Buffer(40, 0)
        NumPut("uint", 40, bi, 0), NumPut("int", w, bi, 4), NumPut("int", -h, bi, 8)
        NumPut("ushort", 1, bi, 12), NumPut("ushort", 32, bi, 14)
        hbm := DllCall("CreateDIBSection", "ptr", mdc, "ptr", bi, "uint", 0, "ptr*", &bits := 0, "ptr", 0, "uint", 0, "ptr")
        DllCall("SelectObject", "ptr", mdc, "ptr", hbm, "ptr")
        g := {scr: scr, mdc: mdc, bits: bits}
    }
    if !DllCall("BitBlt", "ptr", g.mdc, "int", 0, "int", 0, "int", w, "int", h
        , "ptr", g.scr, "int", x0, "int", y0, "uint", 0xCC0020)
        return false
    hits := Map()                                   ; x -> сколько строк с узором
    y := 0
    while (y < h) {
        base := g.bits + y * w * 4, x := 0
        while (x < w - 14) {
            p := NumGet(base, x * 4, "uint")
            if (((p >> 16) & 0xFF) < 25 && ((p >> 8) & 0xFF) < 25 && (p & 0xFF) < 25) {
                q := NumGet(base, (x + 1) * 4, "uint")
                if (((q >> 16) & 0xFF) > 165 && ((q >> 8) & 0xFF) > 165 && (q & 0xFF) > 165) {
                    dx := 2, ok := false
                    while (dx <= 13) {
                        q := NumGet(base, (x + dx) * 4, "uint"), r := (q >> 16) & 0xFF, gg := (q >> 8) & 0xFF, b := q & 0xFF
                        if (r < 25 && gg < 25 && b < 25) {
                            ok := dx >= 3          ; отдалённая камера (24.11): рамка через 3 px, внутри 2 px
                            break
                        }
                        if (r <= 165 || gg <= 165 || b <= 165)
                            break
                        dx++
                    }
                    if ok {
                        k := x // 3
                        hits[k] := (hits.Has(k) ? hits[k] : 0) + 1
                        n := hits[k] + (hits.Has(k - 1) ? hits[k - 1] : 0) + (hits.Has(k + 1) ? hits[k + 1] : 0)
                        if (n >= 4)
                            return true
                    }
                }
            }
            x++
        }
        y += 8
    }
    return false
}

ReelVisible() {
    static n := 0
    s := Sense()
    ok := s.fx != "" && s.bar
    if (Rod != "opp")
        return ok
    n := ok ? n + 1 : 0                              ; Oppressor: два кадра подряд — одиночный кадр бывает ложным
    return n >= 2
}

; --- тест и настройка рыбалки ---
ToggleTest() {
    global Testing
    if Running
        return
    Testing := !Testing
    if Testing {
        BtnLabel(BtnTest, "Стоп")
        SetState("Тест: открой мини-игру — видит ли макрос рыбу и полоску", C_ACC)
        ShowFrame(-1)
        SetTimer(TestTick, 60)
    } else {
        SetTimer(TestTick, 0)
        BtnLabel(BtnTest, "Тест")
        ShowFrame(0)
        UpdatePreview("", 0)
        SetState("Готов к рыбалке", C_MUTED)
    }
}
TestTick() {
    sn := Sense(), fx := sn.fx, bar := sn.bar
    UpdatePreview(fx, bar)
    SeeTxt.Text := "Рыба: " (fx != "" ? "вижу" : "не вижу") " · Полоса: " (bar ? "вижу" : "не вижу")
        . "`n" ((fx != "" && bar) ? "Всё в порядке — можно запускать." : "Если «не вижу» — выдели полосу или возьми цвет заново.")
}
DefaultRegion() {
    global BX, BY, BW, BH, FishColor, BarColor
    BX := Round(A_ScreenWidth * 0.29), BY := Round(A_ScreenHeight * 0.85)
    BW := Round(A_ScreenWidth * 0.42), BH := Round(A_ScreenHeight * 0.04)
    FishColor := FISH_STD, BarColor := BAR_STD
    SaveSettings(), UpdateCalibInfo()
    AddLog("Полоса и цвета: стандартные")
    ShowFrame(2500)
}
; затемнить экран и обвести полосу мышью (Esc — отмена)
SelectRegion() {
    global BX, BY, BW, BH
    if Running
        return
    G.Hide()
    if WinExist(ROBLOX)
        WinActivate(ROBLOX)
    Sleep 200
    ov := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale")
    ov.BackColor := "000000"
    ov.Show("x0 y0 w" A_ScreenWidth " h" A_ScreenHeight)
    WinSetTransparent(70, ov)
    ToolTip("Обведи мышью полосу подсечки (зажми ЛКМ и тяни).  Esc — отмена", A_ScreenWidth // 2 - 200, 40)
    ok := false, box := 0
    loop {
        if GetKeyState("Escape", "P")
            break
        if GetKeyState("LButton", "P") {
            MouseGetPos(&x1, &y1)
            x2 := x1, y2 := y1
            box := MakeBox(x1, y1, 4, 4, C_ACC, 2)
            while GetKeyState("LButton", "P") {
                MouseGetPos(&x2, &y2)
                MoveBox(box, Min(x1, x2), Min(y1, y2), Max(Abs(x2 - x1), 4), Max(Abs(y2 - y1), 4), 2)
                Sleep 15
            }
            if (Abs(x2 - x1) >= 100 && Abs(y2 - y1) >= 4)
                BX := Min(x1, x2), BY := Min(y1, y2), BW := Abs(x2 - x1), BH := Abs(y2 - y1), ok := true
            break
        }
        Sleep 15
    }
    ToolTip()
    try box.Destroy()
    ov.Destroy()
    G.Show()
    if ok {
        SaveSettings(), UpdateCalibInfo()
        AddLog("Полоса выделена: " BX "," BY "  " BW "×" BH)
        ShowFrame(2000)
    } else
        AddLog("Выделение отменено")
}
PickColorCountdown(which) {
    loop 3 {
        MouseGetPos(&mx, &my)
        ToolTip("Наведи на " (which = "fish" ? "РЫБУ" : "БЕЛУЮ ПОЛОСКУ") "…  " (4 - A_Index), mx + 20, my + 20)
        Sleep 1000
    }
    ToolTip()
    PickColor(which)
}
PickColor(which) {
    global FishColor, BarColor
    MouseGetPos(&mx, &my)
    ToolTip()
    c := PixelGetColor(mx, my)
    if (which = "fish")
        FishColor := c
    else
        BarColor := c
    SaveSettings(), UpdateCalibInfo()
    AddLog("Цвет " (which = "fish" ? "рыбы" : "полоски") ": " c)
}
UpdateCalibInfo() {
    RegionTxt.Text := "x " BX " · y " BY " · " BW " × " BH " px"
}
; текстовая картинка полосы: ▼ — рыба, █ — полоска
UpdatePreview(fx, bar) {
    k := 346 / Max(1, BW)
    SetStrip(PrevBar, bar ? (bar[1] - BX) * k : -1, bar ? (bar[2] - BX) * k : -1)
    SetStrip(PrevFish, fx != "" ? (fx - BX) * k - 2 : -1, fx != "" ? (fx - BX) * k + 2 : -1)
}
PrevCol(x, n) => Max(1, Min(n, Round((x - BX) / BW * (n - 1)) + 1))

ShowFrame(ms) {
    global FrameGuis
    for fg in FrameGuis
        try fg.Destroy()
    FrameGuis := []
    if (ms = 0)
        return
    FrameGuis.Push(MakeBox(BX - 2, BY - 2, BW + 4, BH + 4, C_ACC, 2))
    if (ms > 0)
        SetTimer(() => ShowFrame(0), -ms)
}

; ============================================================================
;                               ОЦЕНКА (APPRAISE)
; ============================================================================
AppraiseLoop() {
    global Attempts, Found
    lastMut := ""
    while Running {
        if !WaitRoblox()
            break
        if (Attempts >= MaxAttempts) {
            StopRun("Достигнут лимит попыток (" MaxAttempts ")", C_WARN)
            break
        }
        DoClick()
        Attempts++
        Sleep DelayAfterClick
        if !Running
            break
        res := ReadResult()
        DllCall("DeleteObject", "ptr", res.raw)
        ShowReading(res)
        if (res.mutation != "" && res.mutation != lastMut)
            AddLog("#" Attempts ": " res.mutation), lastMut := res.mutation
        hit := FindTarget(res)
        if (hit != "") {
            Found++
            StopRun("НАЙДЕНО: " hit " (попытка #" Attempts ")", C_ACC)
            Loop 5 {
                SoundBeep(1200, 200)
                Sleep 80
            }
            WinActivate(G)
            return
        }
        UpdateStats()
        Sleep DelayBetween
    }
}

DoClick() {
    if UseKey1 {
        Send "{1}"
        return
    }
    ; Roblox нужен «ховер», поэтому чуть шевелим мышь перед кликом
    MouseMove(ClickX, ClickY, 0)
    Sleep 40
    MouseMove(ClickX + 2, ClickY, 0)
    Sleep 40
    MouseMove(ClickX, ClickY, 0)
    Sleep 40
    Click
}

ShowReading(res) {
    ATextTxt.Text := "   " (res.text != "" ? StrReplace(res.text, " | ", "  ·  ") : "—")
    m := res.mutation = "" ? "—" : res.mutation = "removed" ? "мутация снята" : res.mutation
    AMutTxt.Text := "Мутация: " m
    AInfoTxt.Text := "Попыток: " Attempts " · ищу: " JoinArr(Targets, ", ")
    AMutTxt.SetFont("c" (m != "—" && FindTarget(res) != "" ? C_ACC : C_TXT))
}

ATest() {
    if Running
        return
    if !RW {
        SetState("Сначала выдели область (F2, F2)", C_BAD)
        return
    }
    SetState("Читаю…", C_ACC)
    res := ReadResult()
    DllCall("DeleteObject", "ptr", res.raw)
    ShowReading(res)
    hit := FindTarget(res)
    SetState(hit != "" ? "Цель найдена: " hit : "Прочитано (цель не найдена)", hit != "" ? C_ACC : C_MUTED)
    AShowFrames(1500)
}

APickClick() {
    global ClickX, ClickY
    MouseGetPos(&ClickX, &ClickY)
    SaveSettings(), UpdateACoords()
    AddLog("Точка клика: " ClickX ", " ClickY)
    AShowFrames(1500)
}

ARegionCorner() {
    global Corner1, RX, RY, RW, RH
    MouseGetPos(&mx, &my)
    if !Corner1 {
        Corner1 := [mx, my]
        SetState("Левый-верхний угол запомнен. Теперь правый-нижний — F2", C_ACC)
        return
    }
    x1 := Min(Corner1[1], mx), y1 := Min(Corner1[2], my), w := Abs(mx - Corner1[1]), h := Abs(my - Corner1[2])
    Corner1 := 0
    if (w < 20 || h < 10) {
        SetState("Область слишком маленькая — ещё раз F2, F2", C_BAD)
        return
    }
    RX := x1, RY := y1, RW := w, RH := h
    SaveSettings(), UpdateACoords()
    SetState("Область сохранена — F3 проверить чтение", C_ACC)
    AddLog("Область: " RX "," RY "  " RW "×" RH)
    AShowFrames(2000)
}

ADefaultRegion() {
    global RX, RY, RW, RH
    RX := Round(A_ScreenWidth * 0.878), RY := Round(A_ScreenHeight * 0.685)
    RW := Round(A_ScreenWidth * 0.121), RH := Round(A_ScreenHeight * 0.073)
    SaveSettings(), UpdateACoords()
    AddLog("Область: стандартная")
    AShowFrames(2500)
}

AHint(what) {
    if (what = "click")
        SetState("Наведи мышь на «Can you appraise it again?» и нажми F1", C_ACC)
    else
        SetState("Наведи на левый-верхний угол текста — F2, потом на правый-нижний — F2", C_ACC)
}

AToggleFrames() => AShowFrames(AFrameGuis.Length ? 0 : -1)

; ms > 0 — скрыть через ms, -1 — держать, 0 — скрыть
AShowFrames(ms) {
    global AFrameGuis
    for fg in AFrameGuis
        try fg.Destroy()
    AFrameGuis := []
    if (ms = 0)
        return
    if RW
        AFrameGuis.Push(MakeBox(RX - 2, RY - 2, RW + 4, RH + 4, C_ACC, 2))
    if ClickX
        AFrameGuis.Push(MakeBox(ClickX - 7, ClickY - 7, 14, 14, C_ACC_HI, 3))
    if (ms > 0)
        SetTimer(() => AShowFrames(0), -ms)
}

UpdateACoords() {
    ACoordTxt.Text := "Точка: " ClickX ", " ClickY " · текст: " RX ", " RY " · " RW " × " RH
    AInfoTxt.Text := "Попыток: " Attempts " · ищу: " JoinArr(Targets, ", ")
}

; --- чтение уведомления «Mutation Changed → …» ---
;   1. Экран снимается один раз.
;   2. Белый текст выделяется маской и читается — так находится слово "Changed".
;   3. Справа от "Changed" пропускается стрелка, вырезается только название мутации.
;   4. Название читается ~30 способами, побеждает мутация с наибольшим числом голосов.
ReadResult() {
    raw := CaptureRaw(RX, RY, RW, RH)
    res := {text: "", mutation: "", detail: "", raw: raw.hbm}
    hitWord := 0
    for cfg in [[170, 3], [150, 3], [190, 3], [170, 2], [170, 4], [130, 3]] {
        wm := BuildVariant(raw, 0, 0, raw.w, raw.h, "white", cfg[1])
        words := OcrWords(wm, cfg[2])
        if (A_Index = 1)
            res.text := WordsText(words)
        for w in words {
            if (StrLen(Letters(w.text)) >= 5 && Similarity(Letters(w.text), "changed") >= 0.7) {
                hitWord := w
                break
            }
        }
        if hitWord {
            crop := MutationBox(raw, wm, hitWord)
            DllCall("DeleteObject", "ptr", wm.hbm)
            break
        }
        DllCall("DeleteObject", "ptr", wm.hbm)
        if (A_Index = 1 && !RegExMatch(res.text, "i)mutat|chang|utati"))
            break
    }
    if !hitWord {
        if RegExMatch(res.text, "i)remov")
            res.mutation := "removed"
        return res
    }
    if (crop.x1 - crop.x0 < 6) {
        res.mutation := "?"
        return res
    }
    votes := Map(), readings := Map(), order := []
    for v in [["rgb", 0], ["inv", 0], ["L", 0], ["R", 0], ["G", 0], ["B", 0]
            , ["max", 150], ["max", 180], ["max", 210], ["dist", 45]] {
        img := BuildVariant(raw, crop.x0, crop.y0, crop.x1, crop.y1, v[1], v[2])
        for sc in [3, 4, 6] {
            txt := Letters(WordsText(OcrWords(img, sc)))
            if (StrLen(txt) < 3)
                continue
            if !readings.Has(txt)
                readings[txt] := 0, order.Push(txt)
            readings[txt] += 1
            best := BestMutation(txt, &score)
            if (score >= 0.7)
                votes[best] := (votes.Has(best) ? votes[best] : 0) + score
        }
        DllCall("DeleteObject", "ptr", img.hbm)
    }
    top := "", topScore := 0
    for name, scv in votes
        if (scv > topScore)
            top := name, topScore := scv
    if (top != "")
        res.mutation := top
    else {
        common := "", cnt := 0
        for txt in order
            if (readings[txt] > cnt)
                common := txt, cnt := readings[txt]
        res.mutation := "? " common
    }
    res.detail := JoinArr(order, ", ")
    return res   ; вызывающий освобождает res.raw
}

Letters(s) => StrLower(RegExReplace(s, "[^A-Za-z]"))

WordsText(words) {
    s := ""
    for w in words
        s .= (A_Index > 1 ? (w.newline ? " | " : " ") : "") w.text
    return s
}

; прямоугольник с названием мутации: справа от "Changed", стрелка пропущена
MutationBox(raw, wm, w) {
    y0 := Max(0, Floor(w.y - w.h * 0.12)), y1 := Min(raw.h, Ceil(w.y + w.h * 1.35))
    cx := Max(0, Round(w.x + w.w))
    colInk(x) {
        Loop y1 - y0
            if !(NumGet(wm.bits, ((y0 + A_Index - 1 + wm.pad) * wm.w + x + wm.pad) * 4, "uint") & 0xFF)
                return true
        return false
    }
    while (cx < raw.w && !colInk(cx))
        cx++
    start := cx
    while (cx < raw.w && colInk(cx) && cx - start < w.h * 0.95)
        cx++
    return {x0: Min(raw.w, cx + 1), y0: y0, x1: raw.w, y1: y1}
}

; вариант обработки участка снимка (white/max/dist — маски, rgb/inv/L/R/G/B — как есть)
BuildVariant(raw, x0, y0, x1, y1, mode, t) {
    static PAD := 16
    cw := x1 - x0, ch := y1 - y0, W := cw + 2 * PAD, H := ch + 2 * PAD
    hbm := NewDib(W, H, &dst)
    src := raw.bits
    sr := 0, sg := 0, sb := 0, n := 0
    Loop ch {
        row := (y0 + A_Index - 1) * raw.w
        Loop cw {
            p := NumGet(src, (row + x0 + A_Index - 1) * 4, "uint")
            sb += p & 0xFF, sg += (p >> 8) & 0xFF, sr += (p >> 16) & 0xFF, n++
        }
    }
    mr := sr // Max(n, 1), mg := sg // Max(n, 1), mb := sb // Max(n, 1)
    switch mode {
        case "rgb":  fill := (mr << 16) | (mg << 8) | mb
        case "inv":  fill := ((255 - mr) << 16) | ((255 - mg) << 8) | (255 - mb)
        case "L":    l := (mr * 299 + mg * 587 + mb * 114) // 1000, fill := (l << 16) | (l << 8) | l
        case "R":    fill := (mr << 16) | (mr << 8) | mr
        case "G":    fill := (mg << 16) | (mg << 8) | mg
        case "B":    fill := (mb << 16) | (mb << 8) | mb
        default:     fill := 0xFFFFFF
    }
    fill |= 0xFF000000
    Loop W * H
        NumPut("uint", fill, dst, (A_Index - 1) * 4)
    Loop ch {
        yy := A_Index - 1
        srow := (y0 + yy) * raw.w + x0, drow := (yy + PAD) * W + PAD
        Loop cw {
            p := NumGet(src, (srow + A_Index - 1) * 4, "uint")
            b := p & 0xFF, g := (p >> 8) & 0xFF, r := (p >> 16) & 0xFF
            switch mode {
                case "white":
                    v := (r < g ? (r < b ? r : b) : (g < b ? g : b)) > t ? 0 : 0xFFFFFF
                case "max":
                    v := (r > g ? (r > b ? r : b) : (g > b ? g : b)) > t ? 0 : 0xFFFFFF
                case "dist":
                    v := Max(Abs(r - mr), Abs(g - mg), Abs(b - mb)) > t ? 0 : 0xFFFFFF
                case "rgb":  v := p & 0xFFFFFF
                case "inv":  v := ~p & 0xFFFFFF
                case "L":    l := (r * 299 + g * 587 + b * 114) // 1000, v := (l << 16) | (l << 8) | l
                case "R":    v := (r << 16) | (r << 8) | r
                case "G":    v := (g << 16) | (g << 8) | g
                case "B":    v := (b << 16) | (b << 8) | b
            }
            NumPut("uint", v | 0xFF000000, dst, (drow + A_Index - 1) * 4)
        }
    }
    return {hbm: hbm, bits: dst, w: W, h: H, pad: PAD}
}

; OCR варианта с увеличением; координаты слов — в пикселях снимка
OcrWords(img, scale) {
    big := ScaleHbm(img.hbm, img.w, img.h, scale)
    out := []
    try {
        r := OCR.FromBitmap(big, "en-US")
        for line in r.Lines {
            first := true
            for w in line.Words {
                out.Push({text: w.Text, x: w.x / scale - img.pad, y: w.y / scale - img.pad
                    , w: w.w / scale, h: w.h / scale, newline: first && out.Length > 0})
                first := false
            }
        }
    }
    DllCall("DeleteObject", "ptr", big)
    return out
}

GdipInit() {
    static token := 0
    if !token {
        DllCall("LoadLibrary", "str", "gdiplus", "ptr")
        si := Buffer(24, 0), NumPut("uint", 1, si)
        DllCall("gdiplus\GdiplusStartup", "ptr*", &token, "ptr", si, "ptr", 0)
    }
}

ScaleHbm(hbm, w, h, scale) {
    GdipInit()
    W := w * scale, H := h * scale
    DllCall("gdiplus\GdipCreateBitmapFromHBITMAP", "ptr", hbm, "ptr", 0, "ptr*", &src := 0)
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", W, "int", H, "int", 0, "int", 0x22009, "ptr", 0, "ptr*", &dst := 0)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", dst, "ptr*", &gr := 0)
    DllCall("gdiplus\GdipSetInterpolationMode", "ptr", gr, "int", 7)
    DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", gr, "int", 4)
    DllCall("gdiplus\GdipDrawImageRectI", "ptr", gr, "ptr", src, "int", 0, "int", 0, "int", W, "int", H)
    DllCall("gdiplus\GdipCreateHBITMAPFromBitmap", "ptr", dst, "ptr*", &out := 0, "uint", 0xFFFFFFFF)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", gr)
    DllCall("gdiplus\GdipDisposeImage", "ptr", dst)
    DllCall("gdiplus\GdipDisposeImage", "ptr", src)
    return out
}

NewDib(w, h, &pBits) {
    bi := Buffer(40, 0)
    NumPut("uint", 40, bi, 0), NumPut("int", w, bi, 4), NumPut("int", -h, bi, 8)
    NumPut("ushort", 1, bi, 12), NumPut("ushort", 32, bi, 14)
    return DllCall("CreateDIBSection", "ptr", 0, "ptr", bi, "uint", 0, "ptr*", &pBits := 0, "ptr", 0, "uint", 0, "ptr")
}

CaptureRaw(x, y, w, h) {
    hdcScreen := DllCall("GetDC", "ptr", 0, "ptr")
    hdc := DllCall("CreateCompatibleDC", "ptr", hdcScreen, "ptr")
    hbm := NewDib(w, h, &pBits)
    obm := DllCall("SelectObject", "ptr", hdc, "ptr", hbm, "ptr")
    DllCall("BitBlt", "ptr", hdc, "int", 0, "int", 0, "int", w, "int", h, "ptr", hdcScreen, "int", x, "int", y, "uint", 0x00CC0020)
    DllCall("SelectObject", "ptr", hdc, "ptr", obm)
    DllCall("DeleteDC", "ptr", hdc)
    DllCall("ReleaseDC", "ptr", 0, "ptr", hdcScreen)
    return {hbm: hbm, bits: pBits, w: w, h: h}
}

; цель найдена, если прочитанная мутация совпала с одной из Targets
FindTarget(res) {
    for tg in Targets
        if (tg != "" && StrLower(res.mutation) = StrLower(tg))
            return tg
    if (res.mutation = "" || res.mutation = "?")
        for tg in Targets
            if (tg != "" && InStr(Letters(res.text), "changed" StrLower(tg)))
                return tg
    return ""
}

BestMutation(word, &score := 0) {
    best := "", score := 0
    for mu in MUTATIONS {
        s := Similarity(word, StrLower(mu))
        if (s > score)
            score := s, best := mu
    }
    return best
}

Similarity(a, b) {
    la := StrLen(a), lb := StrLen(b)
    if !la || !lb
        return 0
    prev := []
    Loop lb + 1
        prev.Push(A_Index - 1)
    Loop la {
        i := A_Index, ca := SubStr(a, i, 1)
        cur := [i]
        Loop lb {
            j := A_Index
            cost := (ca = SubStr(b, j, 1)) ? 0 : 1
            cur.Push(Min(prev[j + 1] + 1, cur[j] + 1, prev[j] + cost))
        }
        prev := cur
    }
    return 1 - prev[lb + 1] / Max(la, lb)
}

; самопроверка распознавания на картинке (для разработчика)
SelfTest() {
    global RX, RY, RW, RH
    out := A_Args[7]
    OnError((e, *) => (FileAppend("ERROR line " e.Line ": " e.Message "`n", out, "UTF-8"), ExitApp(3), 1))
    pg := Gui("+AlwaysOnTop -Caption -DPIScale")
    pg.MarginX := 0, pg.MarginY := 0
    pg.Add("Picture", , A_Args[2])
    pg.Show("x0 y0 NA")
    Sleep 500
    RX := Integer(A_Args[3]), RY := Integer(A_Args[4]), RW := Integer(A_Args[5]), RH := Integer(A_Args[6])
    t0 := A_TickCount
    res := ReadResult()
    DllCall("DeleteObject", "ptr", res.raw)
    FileAppend(res.text "`nMUTATION=" res.mutation "`nMS=" (A_TickCount - t0) "`n", out, "UTF-8")
}

; ============================================================================
;                                  ОБЩЕЕ
; ============================================================================
ApplySettings() {
    global CastHoldMs, Stiffness, Smooth, ShakeTimeoutMs, AfterCatchMs, EquipKey, GameLagMs, AutoTuneOn, CastPower
    global Targets, DelayAfterClick, DelayBetween, MaxAttempts, UseKey1, OnTop, GameHints, HideOnStart, AutoUpdate
    CastHoldMs := Clamp(EdCast.Value, 100, 5000, CastHoldMs)
    Stiffness := Clamp(EdKp.Value, 1, 10, Stiffness)
    Smooth := Clamp(EdKd.Value, 0, 10, Smooth)
    ShakeTimeoutMs := Clamp(EdShake.Value, 5, 180, ShakeTimeoutMs // 1000) * 1000
    AfterCatchMs := Clamp(EdAfter.Value, 0, 15000, AfterCatchMs)
    GameLagMs := Clamp(EdLag.Value, 0, 300, GameLagMs)
    EquipKey := Trim(EdEquip.Value)
    AutoTuneOn := TgVal(TgAuto)
    CastPower := Clamp(SlPower.Value, 10, 100, CastPower)
    ; режим нот меняет SetAriaMode (выбор удочки). Не CapFree() там: 30.11 клик по тумблеру во время
    ; «Теста» освободил снимок, который тест ещё читал (SenseAria) → «Invalid memory read/write»
    t := []
    for s in StrSplit(EdTargets.Value, ",", " `t")
        if (s != "")
            t.Push(s)
    Targets := t
    DelayAfterClick := Clamp(EdDelay1.Value, 100, 20000, DelayAfterClick)
    DelayBetween := Clamp(EdDelay2.Value, 0, 20000, DelayBetween)
    MaxAttempts := Clamp(EdMax.Value, 1, 1000000, MaxAttempts)
    UseKey1 := TgVal(TgKey1)
    OnTop := TgVal(TgTop), GameHints := TgVal(TgHints), HideOnStart := TgVal(TgHide), AutoUpdate := TgVal(TgUpd)
    G.Opt((OnTop ? "+" : "-") "AlwaysOnTop")
    if !GameHints
        ToolTip()
    SaveSettings()
}

Clamp(v, lo, hi, def) => IsInteger(v) ? Max(lo, Min(hi, Integer(v))) : def

WaitRoblox() {
    warned := false
    while Running && !WinActive(ROBLOX) {
        ReleaseMouse()
        if !warned {
            SetState("Жду, пока окно Roblox станет активным…", C_WARN)
            warned := true
        }
        Sleep 500
    }
    return Running
}

ReleaseMouse() {
    global Holding
    if Holding || GetKeyState("LButton")
        Click "Up"
    Holding := false
}

SetState(msg, color) {
    StatusTxt.SetFont("c" (color = C_BAD || color = C_WARN ? color : C_TXT))
    StatusTxt.Text := msg
    try StatusDot.Opt("+Background" color), StatusDot.Redraw()
    if GameHints && (Running || Testing) && WinActive(ROBLOX)
        ToolTip(APP_NAME ": " msg "`n(F6 — пауза)", 10, 10)
    else
        ToolTip()
}

; итог одного запуска (F6 … пауза/стоп) в журнал — чтобы сравнивать версии по цифрам, а не на глаз
SessionStart() {
    global Sess := {t: A_TickCount, casts: Casts, reels: Reels, fails: Fails, on: 0, low: 0, mode: CurTab}
}
SessReel(r) {
    if Sess
        Sess.on += r.onPct, Sess.low += r.onPct < 50
}
SessionSummary() {
    global Sess
    if (!Sess || Sess.mode != "fish")
        return
    ; имена в AHK без учёта регистра: локальные nC/nR, а не casts/reels (иначе перекрыли бы Casts/Reels)
    s := (A_TickCount - Sess.t) // 1000, nC := Casts - Sess.casts, nR := Reels - Sess.reels
    if (nC + nR = 0)
        return
    t := s >= 3600 ? (s // 3600) " ч " Format("{:02}", Mod(s // 60, 60)) " мин" : (s // 60) " мин " Mod(s, 60) " с"
    AddLog("Итог запуска (" APP_NAME " " APP_VER "): " t " · забросов " nC " · рыб " nR
        . (s >= 60 ? " (" Round(nR * 3600 / s) " в час)" : "") " · пустых " (Fails - Sess.fails)
        . (nR ? " · на рыбе в среднем " Round(Sess.on / nR) "% · рыб с «на рыбе» < 50%: " Sess.low
            . (Sess.low ? " (похоже, сорвались)" : "") : "")
        . (Sess.HasOwnProp("casts2") ? " · заброс по шкале " (Sess.HasOwnProp("bar") ? Sess.bar : 0) " из " Sess.casts2 : "")
        . (Sess.HasOwnProp("rejoin") ? " · перезаходов после вылета " Sess.rejoin : ""))
    Sess := 0
}

UpdateStats() {
    ms := RunMs + (Running ? A_TickCount - RunStart : 0)
    s := Integer(ms // 1000)
    t := Format("{:02}:{:02}:{:02}", s // 3600, Mod(s // 60, 60), Mod(s, 60))
    if (CurTab = "fish") {
        perH := s >= 60 ? Round(Reels * 3600 / s) : 0
        StatsTxt.Text := "Забросы " Casts " · Рыбы " Reels " · Пусто " Fails " · " t " · " perH "/ч"
    } else
        StatsTxt.Text := "Попытки " Attempts " · Найдено " Found " · Время " t
}

AddLog(msg) {
    LogBox.Add(["`t" FormatTime(, "HH:mm:ss") "`t" msg])
    try FileAppend(FormatTime(, "dd.MM HH:mm:ss") "   " msg "`n", A_ScriptDir "\macro_log.txt", "UTF-8")
    cnt := SendMessage(0x18B, 0, 0, LogBox)        ; LB_GETCOUNT
    if (cnt > 300)
        LogBox.Delete(1), cnt--
    SendMessage(0x197, Max(cnt - 6, 0), 0, LogBox)   ; LB_SETTOPINDEX — показать последние строки без выделения
}

HandleError(e, mode) {
    try ReleaseMouse()
    LogError(e)
    return 1
}
LogError(e) {
    try AddLog("Ошибка (строка " e.Line "): " e.Message)
}

Quit() {
    global WinX, WinY
    ReleaseMouse()
    try {
        WinGetPos(&x, &y, , , G)
        if (x > -10000)
            WinX := x, WinY := y
    }
    SaveSettings()
    try CapFree()
    DllCall("winmm\timeEndPeriod", "uint", 1)
    ExitApp
}

; рамка: окно с вырезанной серединой, клики проходят насквозь
MakeBox(x, y, w, h, color, d) {
    bg := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x20")
    bg.BackColor := color
    bg.Show(Format("x{} y{} w{} h{} NA", x, y, w, h))
    MoveBox(bg, x, y, w, h, d)
    return bg
}
MoveBox(bg, x, y, w, h, d) {
    bg.Move(x, y, w, h)
    WinSetRegion(Format("0-0 {1}-0 {1}-{2} 0-{2} 0-0  {3}-{3} {4}-{3} {4}-{5} {3}-{5} {3}-{3}"
        , w, h, d, w - d, h - d), bg)
}

JoinArr(arr, sep := ", ") {
    s := ""
    for v in arr
        s .= (A_Index > 1 ? sep : "") v
    return s
}

SaveSettings() {
    IniWrite(BX, INI, "Bar", "X"), IniWrite(BY, INI, "Bar", "Y")
    IniWrite(BW, INI, "Bar", "W"), IniWrite(BH, INI, "Bar", "H")
    IniWrite(Format("0x{:06X}", FishColor), INI, "Colors", "Fish")
    IniWrite(FishVar, INI, "Colors", "FishVariation")
    IniWrite(Format("0x{:06X}", BarColor), INI, "Colors", "Bar")
    IniWrite(BarVar, INI, "Colors", "BarVariation")
    IniWrite(EquipKey, INI, "Cast", "EquipKey")
    IniWrite(CastHoldMs, INI, "Cast", "CastHoldMs")
    IniWrite(CastPower, INI, "Cast", "PowerPct")
    IniWrite(ShakeIntervalMs, INI, "Shake", "EnterIntervalMs")
    IniWrite(ShakeTimeoutMs, INI, "Shake", "ShakeTimeoutMs")
    IniWrite(Stiffness, INI, "Reel", "Stiffness")
    IniWrite(Smooth, INI, "Reel", "Damp")
    IniWrite(AutoTuneOn, INI, "Reel", "AutoTune")
    IniWrite(AriaMode, INI, "Rod", "Aria")
    IniWrite(FrameMs, INI, "Reel", "FrameMs")
    IniWrite(GameLagMs, INI, "Reel", "GameLagMs")
    IniWrite(Round(BarAccel), INI, "Reel", "BarAccelPx")
    IniWrite(Round(HoldBias, 3), INI, "Reel", "HoldBias")
    IniWrite(Round(CenterPull, 3), INI, "Reel", "CenterPull")
    IniWrite(Round(CenterMaxPx), INI, "Reel", "CenterMaxPx")
    IniWrite(Round(CenterDeadPx), INI, "Reel", "CenterDeadPx")
    IniWrite(ReelEndMs, INI, "Reel", "ReelEndMs")
    IniWrite(AfterCatchMs, INI, "Reel", "AfterCatchMs")
    IniWrite(ClickX, INI, "Appraise", "ClickX"), IniWrite(ClickY, INI, "Appraise", "ClickY")
    IniWrite(RX, INI, "Appraise", "RegionX"), IniWrite(RY, INI, "Appraise", "RegionY")
    IniWrite(RW, INI, "Appraise", "RegionW"), IniWrite(RH, INI, "Appraise", "RegionH")
    IniWrite(JoinArr(Targets, ","), INI, "Appraise", "Targets")
    IniWrite(DelayAfterClick, INI, "Appraise", "DelayAfterClickMs")
    IniWrite(DelayBetween, INI, "Appraise", "DelayBetweenMs")
    IniWrite(MaxAttempts, INI, "Appraise", "MaxAttempts")
    IniWrite(UseKey1, INI, "Appraise", "PressKey1InsteadOfClick")
    IniWrite(OnTop, INI, "Window", "OnTop")
    IniWrite(GameHints, INI, "Window", "GameHints")
    IniWrite(HideOnStart, INI, "Window", "HideOnStart")
    IniWrite(AutoUpdate, INI, "Update", "Auto"), IniWrite(UPDATE_REPO, INI, "Update", "Repo")
    IniWrite(WinX, INI, "Window", "X"), IniWrite(WinY, INI, "Window", "Y")
}

; ============================================================================
;                              САМООБНОВЛЕНИЕ
;  Последняя версия — релиз на GitHub (UPDATE_REPO). В релизе файл Reelwise-update.zip —
;  те же файлы, что ставит установщик (без settings.ini и журналов). Проверка при запуске и раз
;  в 3 часа, только когда рыбалка/оценка не идёт. Новая версия ставится, только если её скрипт
;  проходит проверку AutoHotkey (/validate), иначе остаётся текущая.
; ============================================================================
CheckUpdate(auto := true) {
    global UpdBusy
    if UpdBusy || Running || Testing || (UPDATE_REPO = "")
        return
    UpdBusy := true
    try {
        req := ComObject("WinHttp.WinHttpRequest.5.1")
        req.Open("GET", "https://api.github.com/repos/" UPDATE_REPO "/releases/latest", false)
        req.SetRequestHeader("User-Agent", "Reelwise-updater")
        req.SetRequestHeader("Accept", "application/vnd.github+json")
        req.SetTimeouts(5000, 5000, 8000, 8000)
        req.Send()
        if (req.Status = 404)
            throw Error("релизов пока нет")
        if (req.Status != 200)
            throw Error("GitHub ответил " req.Status)
        js := req.ResponseText
        if !RegExMatch(js, '"tag_name"\s*:\s*"v?([0-9][0-9.]*)"', &m)
            throw Error("в ответе нет номера версии")
        ver := m[1]
        if (VerCmp(ver, APP_VER) <= 0) {
            if !auto
                AddLog("Обновлений нет: " APP_VER " — последняя версия")
            UpdBusy := false
            return
        }
        if !RegExMatch(js, '"browser_download_url"\s*:\s*"([^"]+/Reelwise-update\.zip)"', &u)
            throw Error("в релизе " ver " нет Reelwise-update.zip")
        AddLog("Есть версия " ver " — скачиваю и ставлю…")
        ApplyUpdate(u[1], ver)
    } catch as e {
        AddLog("Обновление: " e.Message)
    }
    UpdBusy := false
}

ApplyUpdate(url, ver) {
    q(x) => "'" StrReplace(x, "'", "''") "'"
    tmp := A_Temp "\reelwise-update"
    try DirDelete(tmp, true)
    DirCreate(tmp)
    zip := tmp "\update.zip", new := tmp "\new"
    Download(url, zip)
    code := RunWait('powershell -NoProfile -ExecutionPolicy Bypass -Command "Expand-Archive -LiteralPath '
        . q(zip) ' -DestinationPath ' q(new) ' -Force"', , "Hide")
    if (code || !FileExist(new "\Reelwise.ahk"))
        throw Error("архив обновления повреждён — оставляю " APP_VER)
    ; новая версия должна хотя бы загружаться (синтаксис, файлы Lib) — иначе не трогаем рабочую
    if RunWait('"' A_AhkPath '" /ErrorStdOut /validate "' new '\Reelwise.ahk"', new, "Hide")
        throw Error("версия " ver " не прошла проверку — оставляю " APP_VER)
    if Running
        throw Error("рыбалка уже идёт — поставлю при следующей проверке")
    SaveSettings()
    exeNew := false
    Loop Files new "\*", "FR" {
        rel := SubStr(A_LoopFileFullPath, StrLen(new) + 2)
        if (rel = "settings.ini")
            continue
        if (rel = "Reelwise.exe") {                  ; сам себя не перезапишешь, пока запущен
            exeNew := FileGetSize(A_LoopFileFullPath) != FileGetSize(A_AhkPath)
            if exeNew
                FileCopy(A_LoopFileFullPath, A_ScriptDir "\Reelwise.exe.new", true)
            continue
        }
        dst := A_ScriptDir "\" rel
        SplitPath(dst, , &dir)
        DirCreate(dir)
        FileCopy(A_LoopFileFullPath, dst, true)
    }
    try DirDelete(tmp, true)
    AddLog("Обновлено до " ver " — перезапускаюсь")
    if exeNew {
        exe := A_ScriptDir "\Reelwise.exe"
        Run(A_ComSpec ' /c timeout /t 2 /nobreak >nul & move /y "' exe '.new" "' exe '" & start "" "' exe '"', A_ScriptDir, "Hide")
        ExitApp
    }
    Reload()
}

; "2.10" > "2.9": сравнение по числам через точку
VerCmp(a, b) {
    pa := StrSplit(a, "."), pb := StrSplit(b, ".")
    Loop Max(pa.Length, pb.Length) {
        x := A_Index <= pa.Length ? Integer(pa[A_Index]) : 0
        y := A_Index <= pb.Length ? Integer(pb[A_Index]) : 0
        if (x != y)
            return x > y ? 1 : -1
    }
    return 0
}

UpdateTick() {
    if AutoUpdate && !Running && !Testing
        CheckUpdate(true)
}
