"""Draws the DSnes app icon as pixel art and writes every Android size.

Run from the repo root: python3 tool/make_icon.py
Needs Pillow. The art is a 36x36 grid scaled with nearest neighbour, so the
pixels stay sharp. The device is an original, generic dual-screen handheld.
"""
from pathlib import Path

from PIL import Image

G = 36  # grid size; the adaptive-icon safe zone is the middle ~24 cells

PAL = {
    'bg0': (43, 15, 84), 'bg1': (106, 27, 154), 'bg2': (194, 24, 122), 'bg3': (255, 46, 136),
    'body': (42, 34, 80), 'edge': (74, 63, 130), 'dark': (20, 15, 40), 'hinge': (28, 22, 56),
    'sky0': (12, 40, 90), 'sky1': (25, 120, 200), 'cyan': (25, 227, 255),
    'sun': (255, 214, 10), 'mount': (255, 46, 136), 'mount2': (160, 30, 110),
    'ground': (61, 255, 139), 'scr2': (14, 11, 31), 'bar': (255, 214, 10), 'bar2': (25, 227, 255),
    'pad': (230, 225, 255), 'btnA': (255, 46, 136), 'btnB': (25, 227, 255),
}


def background(img):
    # Retro sunset bands.
    px = img.load()
    for y in range(G):
        band = 'bg0' if y < 9 else 'bg1' if y < 18 else 'bg2' if y < 27 else 'bg3'
        for x in range(G):
            px[x, y] = PAL[band]


def rect(px, x0, y0, x1, y1, c):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            px[x, y] = PAL[c] if isinstance(c, str) else c


def device(img):
    px = img.load()
    # Shells with cut corners and a light top edge.
    for (y0, y1) in ((6, 17), (19, 30)):
        corners = [(x, y, px[x, y]) for (x, y) in ((7, y0), (28, y0), (7, y1), (28, y1))]
        rect(px, 7, y0, 28, y1, 'body')
        rect(px, 7, y0, 28, y0, 'edge')
        for (x, y, under) in corners:  # cut corners: keep what was below
            px[x, y] = under
    rect(px, 9, 18, 26, 18, 'hinge')
    # Top screen: sky, sun, mountains, ground.
    rect(px, 9, 8, 26, 16, 'dark')
    rect(px, 10, 9, 25, 15, 'sky0')
    rect(px, 10, 12, 25, 13, 'sky1')
    rect(px, 20, 10, 22, 11, 'sun')
    rect(px, 21, 9, 21, 12, 'sun')
    for i, h in enumerate([1, 2, 3, 4, 3, 2, 2, 3, 4, 5, 4, 3, 2, 1, 1, 2]):
        x = 10 + i
        rect(px, x, 15 - h + 1, x, 14, 'mount' if h > 2 else 'mount2')
    rect(px, 10, 15, 25, 15, 'ground')
    # Bottom screen: stat bars.
    rect(px, 12, 20, 23, 25, 'dark')
    rect(px, 13, 21, 22, 24, 'scr2')
    rect(px, 14, 21, 20, 21, 'bar')
    rect(px, 14, 23, 17, 23, 'bar2')
    rect(px, 19, 23, 21, 23, 'bar2')
    # D-pad and two buttons.
    rect(px, 10, 27, 12, 27, 'pad')
    rect(px, 11, 26, 11, 28, 'pad')
    rect(px, 25, 26, 25, 26, 'btnA')
    rect(px, 23, 28, 23, 28, 'btnB')
    rect(px, 17, 28, 18, 28, 'edge')


def render(layers, size, scale_from=G):
    img = Image.new('RGBA', (G, G), (0, 0, 0, 0))
    for layer in layers:
        layer(img)
    return img.resize((size, size), Image.NEAREST) if size % scale_from == 0 else \
        img.resize((size * 4, size * 4), Image.NEAREST).resize((size, size), Image.LANCZOS)


def main():
    root = Path(__file__).resolve().parent.parent
    res = root / 'android/app/src/main/res'
    legacy = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}
    adaptive = {'mdpi': 108, 'hdpi': 162, 'xhdpi': 216, 'xxhdpi': 324, 'xxxhdpi': 432}
    for d, s in legacy.items():
        render([background, device], s).save(res / f'mipmap-{d}/ic_launcher.png')
    for d, s in adaptive.items():
        render([device], s).save(res / f'mipmap-{d}/ic_launcher_foreground.png')
        render([background], s).save(res / f'mipmap-{d}/ic_launcher_background.png')
    any_dpi = res / 'mipmap-anydpi-v26'
    any_dpi.mkdir(exist_ok=True)
    (any_dpi / 'ic_launcher.xml').write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@mipmap/ic_launcher_background"/>\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
        '    <monochrome android:drawable="@mipmap/ic_launcher_foreground"/>\n'
        '</adaptive-icon>\n')
    branding = root / 'assets/branding'
    branding.mkdir(parents=True, exist_ok=True)
    render([background, device], 1008).save(branding / 'icon.png')   # 28 px per cell
    render([device], 288).save(branding / 'logo.png')               # app bar / bottom screen


if __name__ == '__main__':
    main()
