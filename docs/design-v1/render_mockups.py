"""Static client-area mockups; does not run or modify Reelwise."""
from pathlib import Path
import importlib.util
import json
from PIL import Image, ImageDraw, ImageFont

OUT = Path(__file__).resolve().parent
ROOT = OUT.parents[1]
S = 3
C = {
    'bg': '#161B22', 'field': '#212833', 'selected': '#26313D',
    'line': '#2E3744', 'text': '#E2E8EF', 'secondary': '#BBC5D1',
    'muted': '#99A6B5', 'accent': '#5CC8B8', 'accent_hover': '#70D2C3',
    'accent_pressed': '#4FB0A1', 'on_accent': '#102A29',
    'hover': '#2A3442', 'error': '#E79A9A', 'warning': '#E3B36A',
    'track': '#344150', 'knob': '#E2E8EF', 'logo_bg': '#1C4147',
    'keycap_primary': '#49B2A3', 'sheet_bg': '#0F141A',
}
FONTS = Path('C:/Windows/Fonts')
FONT = {False: 'segoeui.ttf', True: 'seguisb.ttf'}
measurements = []


class Canvas:
    def __init__(self, width, height=570):
        self.width, self.height = width, height
        self.image = Image.new('RGB', (width*S, height*S), C['bg'])
        self.d = ImageDraw.Draw(self.image)

    def rect(self, x, y, w, h, fill, radius=0, outline=None):
        assert x >= 0 and y >= 0 and x+w <= self.width and y+h <= self.height
        box = (x*S, y*S, (x+w)*S-1, (y+h)*S-1)
        self.d.rounded_rectangle(box, radius=radius*S, fill=fill,
                                 outline=outline, width=S if outline else 1)

    def line(self, points, fill, width=1):
        self.d.line([(int(x*S), int(y*S)) for x, y in points], fill=fill, width=width*S)

    def text(self, x, y, value, size=13, color='text', bold=False, width=None, align='left', height=20):
        font = ImageFont.truetype(str(FONTS/FONT[bold]), round(size*S))
        length = self.d.textlength(value, font=font)/S
        if width is not None:
            assert length <= width, f'{value!r}: {length:.1f} > {width}'
            if align == 'center':
                x += (width-length)/2
            elif align == 'right':
                x += width-length
        # Anchor by ink top, vertically centered within a fixed control box.
        box = self.d.textbbox((0, 0), value, font=font)
        ink_height = (box[3]-box[1])/S
        top = y + (height-ink_height)/2 - box[1]/S
        self.d.text((round(x*S), round(top*S)), value, font=font, fill=C.get(color, color))
        measurements.append({'text': value, 'width': round(length, 2), 'available': width})

    def button(self, x, y, w, h, label, key=None, primary=False, selected=False):
        self.rect(x, y, w, h, C['accent' if primary else 'selected' if selected else 'field'], 6)
        color = 'on_accent' if primary else 'text'
        if key:
            font = ImageFont.truetype(str(FONTS/FONT[True]), 14*S)
            word_w = self.d.textlength(label, font=font)/S
            group_w = word_w+12+28
            sx = x+(w-group_w)/2
            self.text(sx, y, label, 14, color, True, height=h)
            self.rect(sx+word_w+12, y+(h-22)/2, 28, 22,
                      C['keycap_primary'] if primary else C['line'], 4)
            self.text(sx+word_w+12, y+(h-22)/2, key, 12, color, True, 28, 'center', 22)
        else:
            self.text(x+8, y, label, 13, color, True, w-16, 'center', h)

    def field(self, x, y, value, width=64, size=13):
        self.rect(x, y, width, 32, C['field'], 4, C['line'])
        self.text(x+8, y, value, size, 'text' if value else 'muted', False,
                  width-16, 'right', 32)

    def toggle(self, x, y, on=True):
        self.rect(x, y, 36, 20, C['accent' if on else 'track'], 10)
        kx = x+19 if on else x+3
        self.rect(kx, y+3, 14, 14, C['knob'], 7)

    def heading(self, x, y, label, width=410):
        self.text(x, y, label, 14, 'secondary', True, width, height=20)
        self.rect(x, y+28, width, 1, C['line'])

    def save(self, name):
        preview = self.image.resize((self.width, self.height), Image.Resampling.LANCZOS)
        preview.save(OUT/f'{name}.png')
        self.image.resize((self.width*2, self.height*2), Image.Resampling.LANCZOS).save(OUT/f'{name}@2x.png')
        return preview


def flat_logo():
    spec = importlib.util.spec_from_file_location('reelwise_logo', ROOT/'assets/make_logo.py')
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    mark = module.mark()
    mark.alpha_composite(module.wave())
    logo = Image.new('RGBA', (module.S, module.S), (0, 0, 0, 0))
    d = ImageDraw.Draw(logo)
    d.rounded_rectangle((0, 0, module.S-1, module.S-1), radius=module.S*0.23, fill=C['logo_bg'])
    logo.alpha_composite(mark)
    return logo


LOGO = flat_logo()


def main_column(c, tab, expanded):
    c.image.paste(LOGO.resize((36*S, 36*S), Image.Resampling.LANCZOS), (20*S, 20*S),
                  LOGO.resize((36*S, 36*S), Image.Resampling.LANCZOS))
    c.text(68, 14, 'Reelwise', 22, bold=True, height=28)
    c.text(68, 42, 'для Fisch · v2.2.4', 12, 'muted', height=18)
    c.button(310, 20, 120, 32, 'Настройки', selected=expanded)
    for x, name, key in [(20, 'Рыбалка', 'fish'), (228, 'Оценка', 'appraise')]:
        active = tab == key
        c.rect(x, 76, 202, 36, C['field'] if active else C['bg'], 6)
        c.text(x, 76, name, 14, 'text' if active else 'muted', active, 202, 'center', 36)
        if active:
            c.rect(x+12, 110, 178, 2, C['accent'])
    c.rect(20, 140, 6, 6, C['muted'], 3)
    c.text(36, 128, 'Готов к рыбалке' if tab == 'fish' else 'Готов к оценке', 16, bold=True, height=28)
    stats = 'Забросы 0 · Рыбы 0 · Пусто 0 · 00:00:00 · 0/ч' if tab == 'fish' else 'Попытки 0 · Найдено 0 · Время 00:00:00'
    c.text(20, 164, stats, 12, 'muted', width=410, height=16)
    c.button(20, 192, 278, 48, 'Старт', 'F6', primary=True)
    c.button(310, 192, 120, 48, 'Тест', 'F3')

    if tab == 'fish':
        c.text(20, 260, 'Удочка', 13, width=64, height=32)
        c.rect(96, 260, 334, 32, C['field'], 4, C['line'])
        c.text(108, 260, 'Авто — узнаёт сама', 13, width=280, height=32)
        c.line([(410, 274), (414, 278), (418, 274)], C['muted'])
        c.text(20, 300, 'Авто: обычная, ноты Aria, Duskwire', 12, 'muted', width=410, height=16)
        c.text(20, 324, 'Что видит макрос', 14, 'secondary', True, height=20)
        for y, label in [(352, 'Рыба'), (376, 'Полоса')]:
            c.text(20, y-4, label, 12, 'muted', width=56, height=16)
            c.rect(84, y, 346, 8, C['field'], 2)
        c.text(20, 396, 'Нет данных · F3 во время мини-игры', 12, 'muted', width=410, height=16)
        logs = [('15:25:57', 'Reelwise 2.2.4 запущен'), ('15:25:57', 'Удочка: автоматическое определение'),
                ('15:25:58', 'Готов к рыбалке')]
    else:
        c.text(20, 260, 'Что прочитано', 14, 'secondary', True, height=20)
        c.rect(20, 292, 410, 36, C['field'], 4)
        c.text(32, 292, 'Mutation Changed: Glossy', 13, 'secondary', width=386, height=36)
        c.text(20, 344, 'Мутация: Glossy', 22, bold=True, width=410, height=32)
        c.text(20, 388, 'Попыток: 0 · ищу: Mourned', 13, 'muted', width=410, height=20)
        logs = [('15:25:57', 'Reelwise 2.2.4 запущен'), ('15:26:04', 'Прочитана мутация: Glossy'),
                ('15:26:04', 'Искомая мутация: Mourned')]

    c.text(20, 428, 'Журнал', 14, 'secondary', True, height=20)
    c.rect(20, 456, 410, 80, C['field'], 4)
    for i, (stamp, value) in enumerate(logs):
        c.text(32, 464+i*20, stamp, 12, 'muted', width=56, height=20)
        c.text(100, 464+i*20, value, 12, 'secondary', width=318, height=20)
    c.text(20, 548, 'F6 старт / пауза    ·    F3 тест    ·    F8 выход', 12, 'muted', width=410, height=16)


def common_window(c):
    c.heading(470, 472, 'Окно')
    for x, tx, y, label in [(470, 632, 508, 'Прятать после старта'),
                           (682, 844, 508, 'Поверх игры'),
                           (470, 632, 540, 'Подсказки в игре'),
                           (682, 844, 540, 'Автообновление')]:
        c.text(x, y, label, 12, width=154, height=20)
        c.toggle(tx, y)


def right_fish(c):
    c.heading(470, 20, 'Полоса мини-игры')
    c.button(470, 60, 198, 32, 'Выделить полосу')
    c.button(682, 60, 198, 32, 'По умолчанию')
    c.text(470, 104, 'x 557 · y 918 · 806 × 43 px', 12, 'muted', width=410, height=16)
    c.text(470, 124, 'Цвета подбираются автоматически', 12, 'muted', width=410, height=16)
    c.heading(470, 148, 'Параметры')
    fields = [(470, 604, 188, 'Заброс, мс', '900'), (682, 816, 188, 'После улова, мс', '2500'),
              (470, 604, 228, 'Жёсткость (1–10)', '8'), (682, 816, 228, 'Гашение (0–10)', '3'),
              (470, 604, 268, 'Ждать Shake, с', '30'), (682, 816, 268, 'Задержка игры, мс', '60'),
              (470, 604, 308, 'Слот удочки', '')]
    assert len(fields) == 7
    for x, fx, y, label, value in fields:
        c.text(x, y, label, 12, width=126, height=32)
        c.field(fx, y, value)
    c.text(682, 308, 'Автоподстройка', 12, width=154, height=32)
    c.toggle(844, 314)
    c.text(470, 360, 'Shake: Enter; навигация в игре — клавиша \\.', 12, 'muted', width=410, height=16)
    c.text(470, 380, 'Пустой слот — удочка уже в руке', 12, 'muted', width=410, height=16)
    c.text(470, 412, 'Сила заброса', 13, width=200, height=20)
    c.text(680, 412, '100% · Perfect', 13, 'secondary', width=200, align='right', height=20)
    c.rect(474, 444, 398, 4, C['accent'], 2)
    c.rect(864, 438, 16, 16, C['text'], 8)


def right_appraise(c):
    c.heading(470, 20, 'Область оценки')
    c.button(470, 60, 198, 32, 'Точка клика  F1')
    c.button(682, 60, 198, 32, 'Область текста  F2')
    c.button(470, 104, 198, 32, 'По умолчанию  F5')
    c.button(682, 104, 198, 32, 'Показать рамки  F4')
    c.text(470, 148, 'Точка: 1018, 534 · текст: 1686, 740', 12, 'muted', width=410, height=16)
    c.text(470, 168, 'F2: левый верхний → правый нижний угол', 12, 'muted', width=410, height=16)
    c.heading(470, 204, 'Параметры')
    c.text(470, 244, 'Искать мутации через запятую', 13, width=410, height=16)
    c.rect(470, 268, 410, 32, C['field'], 4, C['line'])
    c.text(482, 268, 'Mourned', 13, width=386, height=32)
    fields = [(470, 604, 320, 'Пауза после клика', '1600'), (682, 816, 320, 'Пауза между, мс', '400'),
              (470, 604, 360, 'Лимит попыток', '5000')]
    assert len(fields) == 3
    for x, fx, y, label, value in fields:
        c.text(x, y, label, 12, width=126, height=32)
        c.field(fx, y, value)
    c.text(682, 360, 'Жать 1 вместо клика', 12, width=154, height=32)
    c.toggle(844, 366, False)
    c.text(470, 408, 'Паузы указаны в миллисекундах', 12, 'muted', width=410, height=16)


def main():
    images = {}
    for tab in ('fish', 'appraise'):
        for width in (450, 900):
            c = Canvas(width)
            main_column(c, tab, width == 900)
            if width == 900:
                c.rect(450, 20, 1, 540, C['line'])
                (right_fish if tab == 'fish' else right_appraise)(c)
                common_window(c)
            name = f'reelwise-{tab}-{width}'
            images[tab, width] = c.save(name)
            assert Image.open(OUT/f'{name}.png').size == (width, 570)
        # Exclude the settings-button state and three pixels beside the antialiased divider.
        a, b = images[tab, 450], images[tab, 900]
        assert a.crop((0, 60, 447, 570)).tobytes() == b.crop((0, 60, 447, 570)).tobytes()
        sheet = Image.new('RGB', (1398, 634), C['sheet_bg'])
        draw = ImageDraw.Draw(sheet)
        font = ImageFont.truetype(str(FONTS/'segoeui.ttf'), 14)
        label = 'Рыбалка' if tab == 'fish' else 'Оценка'
        draw.text((16, 14), f'{label} · 450 × 570', font=font, fill=C['secondary'])
        draw.text((482, 14), f'{label} · 900 × 570', font=font, fill=C['secondary'])
        sheet.paste(a, (16, 48))
        sheet.paste(b, (482, 48))
        sheet.save(OUT/f'reelwise-{tab}-comparison.png')
    (OUT/'tokens.json').write_text(json.dumps(C, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')
    LOGO.resize((72, 72), Image.Resampling.LANCZOS).save(OUT/'logo-flat@2x.png')
    (OUT/'verification.json').write_text(json.dumps({
        'sizes': ['450x570', '900x570'], 'tabs': ['fish', 'appraise'],
        'text_fits': True, 'main_column_stable': True,
        'fish_fields': 7, 'appraise_fields': 3,
        'measured_text_count': len(measurements),
    }, indent=2)+'\n', encoding='utf-8')
    print(f'Created 4 mockups and 2 comparison sheets in {OUT}')
    print(f'Checked {len(measurements)} text placements; dimensions and fixed main column passed.')


if __name__ == '__main__':
    main()
