"""Gera o ícone do Meu Foco (broto do Font Awesome 5 em fundo musgo) para o Android.

Uso, na pasta app:  python tool/gerar_icone.py
Gera os PNGs nos mipmap-*, o ícone adaptativo (Android 8+) e assets/icon/icon-512.png.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

APP = Path(__file__).resolve().parent.parent
RES = APP / 'android/app/src/main/res'
FONT = APP / 'assets/fonts/fa-solid-900.ttf'
MOSS = (0x1F, 0x3D, 0x2B, 255)
LEAF = (0x9B, 0xC9, 0xA8, 255)
SEEDLING = ''

# densidade -> (ícone legado 48dp, foreground adaptativo 108dp)
DENSITIES = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}


def glyph(size: int, glyph_ratio: float) -> Image.Image:
    """Broto centralizado numa imagem transparente; glyph_ratio = altura do broto / lado."""
    scale = 4  # desenha grande e reduz, para bordas suaves
    big = size * scale
    img = Image.new('RGBA', (big, big), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    font = ImageFont.truetype(str(FONT), int(big * glyph_ratio))
    l, t, r, b = draw.textbbox((0, 0), SEEDLING, font=font)
    draw.text(((big - (r - l)) / 2 - l, (big - (b - t)) / 2 - t), SEEDLING, font=font, fill=LEAF)
    return img.resize((size, size), Image.LANCZOS)


def legacy(size: int) -> Image.Image:
    scale = 4
    big = size * scale
    bg = Image.new('RGBA', (big, big), (0, 0, 0, 0))
    ImageDraw.Draw(bg).rounded_rectangle((0, 0, big - 1, big - 1), radius=int(big * 0.23), fill=MOSS)
    bg = bg.resize((size, size), Image.LANCZOS)
    return Image.alpha_composite(bg, glyph(size, 0.52))


for name, d in DENSITIES.items():
    folder = RES / f'mipmap-{name}'
    folder.mkdir(parents=True, exist_ok=True)
    legacy(round(48 * d)).save(folder / 'ic_launcher.png')
    # Só os 66dp centrais do foreground aparecem garantidos; o broto ocupa ~36dp.
    glyph(round(108 * d), 0.34).save(folder / 'ic_launcher_foreground.png')

anydpi = RES / 'mipmap-anydpi-v26'
anydpi.mkdir(exist_ok=True)
(anydpi / 'ic_launcher.xml').write_text(
    '<?xml version="1.0" encoding="utf-8"?>\n'
    '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
    '    <background android:drawable="@color/ic_launcher_background" />\n'
    '    <foreground android:drawable="@mipmap/ic_launcher_foreground" />\n'
    '    <monochrome android:drawable="@mipmap/ic_launcher_foreground" />\n'
    '</adaptive-icon>\n', encoding='utf-8')
(RES / 'values/ic_launcher_background.xml').write_text(
    '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
    '    <color name="ic_launcher_background">#1F3D2B</color>\n</resources>\n', encoding='utf-8')

(APP / 'assets/icon').mkdir(parents=True, exist_ok=True)
legacy(512).save(APP / 'assets/icon/icon-512.png')
print('Ícones gerados.')
