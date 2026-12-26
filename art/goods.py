"""Prints every package in the store. Run: python art/goods.py
assets/textures/goods.png  8 x 6 cells: backstock, sachets, snacks, price cards, photographs (names in world/goods.gd)
assets/labels/<item>.png   the twelve goods a customer may ask for
Every brand here is invented."""
import math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets')
AN, BC, KB, KA = 'Anton-Regular', 'BarlowCondensed-SemiBold', 'Kalam-Bold', 'Kalam-Regular'
CW, CH = 256, 341
rg = np.random.default_rng(21)

def fit(d, text, box, font, ink, edge=None, stroke=0, tilt=0, im=None):
    """Largest text that fits the box. With `tilt`, drawn on its own layer and turned."""
    x0, y0, x1, y1 = box
    s = 300
    while s > 7:
        f = ImageFont.truetype(f'{R}/fonts/{font}.ttf', s)
        b = d.textbbox((0, 0), text, font=f, stroke_width=stroke, align='center', spacing=2)
        if b[2] - b[0] <= x1 - x0 and b[3] - b[1] <= y1 - y0:
            break
        s -= 2
    at = ((x0 + x1) / 2 - (b[0] + b[2]) / 2, (y0 + y1) / 2 - (b[1] + b[3]) / 2)
    if not tilt:
        d.multiline_text(at, text, font=f, fill=ink, stroke_width=stroke, stroke_fill=edge, align='center', spacing=2)
        return
    layer = Image.new('RGBA', im.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer).multiline_text(at, text, font=f, fill=ink, stroke_width=stroke, stroke_fill=edge, align='center', spacing=2)
    layer = layer.rotate(tilt, Image.BICUBIC, center=((x0 + x1) / 2, (y0 + y1) / 2))
    im.paste(layer, (0, 0), layer)

def tone(c, k):
    c = Image.new('RGB', (1, 1), c).getpixel((0, 0))
    return tuple(int(max(0, min(255, v * k))) for v in c)

# --- small pictures, each drawn around (x, y) at radius r
def leaf(d, x, y, r, a, c):
    p = [(x + math.cos(a) * r * 2 * t - math.sin(a) * s * r * .42 * math.sin(math.pi * t), y + math.sin(a) * r * 2 * t + math.cos(a) * s * r * .42 * math.sin(math.pi * t)) for s, ts in ((1, np.linspace(0, 1, 9)), (-1, np.linspace(1, 0, 9))) for t in ts]
    d.polygon(p, fill=c); d.line((x, y, x + math.cos(a) * r * 1.9, y + math.sin(a) * r * 1.9), fill=tone(c, .7), width=max(1, int(r * .08)))
def disc(d, x, y, r, c, w=None): d.ellipse((x - r, y - (w or r), x + r, y + (w or r)), fill=c)
def citrus(d, x, y, r, c='#f08a1c'):
    disc(d, x, y, r, c); disc(d, x, y, r * .88, '#fff0c8')
    for i in range(8): d.pieslice((x - r * .8, y - r * .8, x + r * .8, y + r * .8), i * 45 + 4, i * 45 + 41, fill=c)
    leaf(d, x + r * .5, y - r * .8, r * .5, -.5, '#3f8a3c')
def cup(d, x, y, r):
    d.ellipse((x - r * 1.35, y + r * .55, x + r * 1.35, y + r * 1.05), fill='#e8dcc0'); d.ellipse((x + r * .6, y - r * .35, x + r * 1.35, y + r * .4), outline='#f4ecd8', width=int(r * .18))
    d.pieslice((x - r, y - r * 1.1, x + r, y + r * .9), 0, 180, fill='#f4ecd8'); d.ellipse((x - r, y - r * .35, x + r, y + r * .15), fill='#f4ecd8'); d.ellipse((x - r * .85, y - r * .28, x + r * .85, y + r * .08), fill='#3c1c10')
    for k in (-.4, 0, .4): d.line([(x + k * r + math.sin(t * 5) * r * .1, y - r * (.5 + t)) for t in np.linspace(0, .9, 12)], fill='#f4ecd8', width=max(2, int(r * .08)))
def bowl(d, x, y, r):
    d.pieslice((x - r * 1.2, y - r, x + r * 1.2, y + r), 0, 180, fill='#b3241b'); d.ellipse((x - r * 1.2, y - r * .35, x + r * 1.2, y + r * .35), fill='#fff0c8')
    for i in range(16): d.arc((x - r * 1.05 + i * r * .12, y - r * .32, x - r * .55 + i * r * .12, y + r * .24), 180 * (i % 2), 180 + 180 * (i % 2), fill='#e2a52a', width=max(2, int(r * .07)))
    disc(d, x + r * .45, y - r * .08, r * .24, '#fffaf0', r * .17); disc(d, x + r * .45, y - r * .08, r * .12, '#f0a020', r * .09); leaf(d, x - r * .7, y - r * .02, r * .24, -.2, '#3f8a3c')
def fish(d, x, y, r, c='#8fa6b4'):
    d.polygon([(x + r * .9, y), (x + r * 1.6, y - r * .5), (x + r * 1.45, y), (x + r * 1.6, y + r * .5)], fill=tone(c, .85)); disc(d, x, y, r * 1.15, c, r * .48); d.chord((x - r * 1.15, y - r * .48, x + r * 1.15, y + r * .48), 10, 170, fill='#e9ecea')
    disc(d, x - r * .7, y - r * .08, r * .1, '#fff'); disc(d, x - r * .7, y - r * .08, r * .055, '#111'); d.arc((x - r * .75, y - r * .4, x - r * .2, y + r * .4), -70, 70, fill=tone(c, .6), width=3)
def flower(d, x, y, r, c='#e7567e'):
    for i in range(6): a = i * math.pi / 3; disc(d, x + math.cos(a) * r * .55, y + math.sin(a) * r * .55, r * .42, c)
    disc(d, x, y, r * .3, '#ffd34d')
def bubbles(d, x, y, r, c='#ffffff'):
    for a, b, k in ((-.6, .1, .42), (.1, -.35, .55), (.65, .25, .36), (.05, .45, .3), (-.35, -.6, .22)):
        disc(d, x + a * r, y + b * r, k * r, c); disc(d, x + a * r, y + b * r, k * r * .84, '#bfe3f2'); disc(d, x + (a - k * .35) * r, y + (b - k * .35) * r, k * r * .2, '#ffffff')
def drop(d, x, y, r, c='#3b2212'): d.polygon([(x, y - r * 1.2), (x + r * .6, y + r * .1), (x - r * .6, y + r * .1)], fill=c); disc(d, x, y + r * .25, r * .66, c); disc(d, x - r * .22, y + r * .2, r * .14, '#ffffff')
def corn(d, x, y, r):
    disc(d, x, y, r * .5, '#f7c62f', r)
    for i in range(-3, 4):
        for j in range(-6, 7):
            if (i / 3.6) ** 2 + (j / 7) ** 2 < .85: disc(d, x + i * r * .13, y + j * r * .135, r * .055, '#e29a16')
    leaf(d, x - r * .1, y + r, r * .8, -2.1, '#4c8f3a'); leaf(d, x + r * .1, y + r, r * .8, -1.0, '#4c8f3a')
def shrimp(d, x, y, r):
    d.arc((x - r, y - r, x + r, y + r), 150, 400, fill='#ef7b4a', width=int(r * .52))
    for a in range(170, 390, 28): t = math.radians(a); d.line((x + math.cos(t) * r * .5, y + math.sin(t) * r * .5, x + math.cos(t) * r, y + math.sin(t) * r), fill='#c9502a', width=3)
    d.polygon([(x + r * .5, y + r * .35), (x + r * 1.1, y + r * .5), (x + r * .55, y + r * .85)], fill='#ef7b4a'); disc(d, x - r * .72, y + r * .2, r * .07, '#1b1b1b')
def chili(d, x, y, r): d.chord((x - r, y - r * 1.2, x + r, y + r * .7), 20, 160, fill='#c9241a'); leaf(d, x + r * .8, y - r * .15, r * .3, -1.0, '#3f8a3c')
def cow(d, x, y, r):
    for s in (-1, 1): d.ellipse((x + s * r * .95 - r * .4, y - r * .45, x + s * r * .95 + r * .4, y - r * .05), fill='#4b3428')
    d.rounded_rectangle((x - r * .7, y - r * .8, x + r * .7, y + r * .8), int(r * .5), fill='#fbf6ea'); d.pieslice((x - r * .7, y - r * .8, x + r * .3, y + r * .2), 170, 300, fill='#4b3428'); disc(d, x, y + r * .5, r * .55, '#e7a49a', r * .33)
    for s in (-1, 1): disc(d, x + s * r * .32, y - r * .1, r * .1, '#1d1512'); disc(d, x + s * r * .2, y + r * .5, r * .08, '#7e4038')
def flame(d, x, y, r): d.polygon([(x, y - r * 1.4), (x + r * .55, y - r * .1), (x - r * .55, y - r * .1)], fill='#f3872a'); disc(d, x, y + r * .1, r * .58, '#f3872a'); disc(d, x, y + r * .25, r * .32, '#ffe07a', r * .42)
def candle(d, x, y, r): d.rectangle((x - r * .22, y - r * .1, x + r * .22, y + r * 1.1), fill='#f6efdc'); flame(d, x, y - r * .45, r * .34)
def bolt(d, x, y, r, c='#ffd23c'): d.polygon([(x + r * .2, y - r), (x - r * .55, y + r * .15), (x - r * .05, y + r * .15), (x - r * .25, y + r), (x + r * .55, y - r * .2), (x + r * .05, y - r * .2)], fill=c)
def star(d, x, y, r, c='#ffd23c'): d.polygon([(x + math.cos(i * math.pi / 5 - math.pi / 2) * r * (1 if i % 2 == 0 else .42), y + math.sin(i * math.pi / 5 - math.pi / 2) * r * (1 if i % 2 == 0 else .42)) for i in range(10)], fill=c)
def nuts(d, x, y, r):
    for a, b in ((-.5, -.1), (.35, -.3), (0, .4)): disc(d, x + a * r - r * .13, y + b * r, r * .26, '#c98f4c'); disc(d, x + a * r + r * .16, y + b * r, r * .23, '#d9a05a')
def rind(d, x, y, r):
    for a, b, t in ((-.5, -.2, 20), (.4, -.35, 140), (.05, .35, 80), (.65, .35, 10), (-.6, .5, 200)): d.arc((x + a * r - r * .4, y + b * r - r * .3, x + a * r + r * .4, y + b * r + r * .3), t, t + 220, fill='#e8b45c', width=int(r * .2))
def coco(d, x, y, r): disc(d, x, y, r, '#5b3a22'); disc(d, x, y, r * .84, '#fbf8ee'); disc(d, x, y + r * .06, r * .6, '#e4e6dc'); leaf(d, x + r * .4, y - r * .9, r * .7, -.5, '#3f8a3c')
def tamarind(d, x, y, r):
    for i in range(4): disc(d, x + (i - 1.5) * r * .45, y + math.sin(i * 1.2) * r * .2, r * .3, '#8a5a2c')
    leaf(d, x + r * .7, y - r * .2, r * .5, -.9, '#4c8f3a')
def ham(d, x, y, r): disc(d, x, y, r, '#a8432f', r * .72); disc(d, x, y, r * .86, '#d4705a', r * .58); disc(d, x - r * .3, y - r * .1, r * .16, '#f0c8b4'); disc(d, x + r * .3, y + r * .15, r * .12, '#f0c8b4')
def hair(d, x, y, r):
    for i in range(13): d.line([(x + (i - 6) * r * .13 + math.sin(t * 4 + i * .2) * r * .16, y - r + t * r * 2) for t in np.linspace(0, 1, 16)], fill=tone('#4a2f22', .7 + .05 * i), width=max(2, int(r * .13)))
def none(d, x, y, r): pass

# --- layouts
def rays(d, w, h, x, y, a, b, n=22):
    d.rectangle((0, 0, w, h), fill=a)
    for i in range(n): t = i * 2 * math.pi / n; d.polygon([(x, y), (x + 900 * math.cos(t), y + 900 * math.sin(t)), (x + 900 * math.cos(t + math.pi / n), y + 900 * math.sin(t + math.pi / n))], fill=b)
def crimp(d, w, h, c, k=18):
    for y0 in (0, h - k):
        d.rectangle((0, y0, w, y0 + k), fill=tone(c, .82))
        for x in range(0, w, 6): d.line((x, y0, x, y0 + k), fill=tone(c, 1.12), width=2)
def sachet(im, d, name, sub, a, b, ink, pic, style=0):
    w, h = im.size
    if style == 0: rays(d, w, h, w / 2, h * .66, a, tone(a, 1.18)); d.ellipse((w * .1, h * .40, w * .9, h * .93), fill=b)
    elif style == 1: d.rectangle((0, 0, w, h), fill=a); d.polygon([(0, h * .52), (w, h * .36), (w, h), (0, h)], fill=b); d.polygon([(0, h * .49), (w, h * .33), (w, h * .36), (0, h * .52)], fill='#ffffff')
    else:
        d.rectangle((0, 0, w, h), fill=b); d.rectangle((0, 0, w, h * .42), fill=a)
        for i in range(9): d.ellipse((i * w / 8 - w * .08, h * .37, i * w / 8 + w * .08, h * .47), fill=a)
    pic(d, w * .5, h * .68, w * .23); fit(d, name, (w * .06, h * .09, w * .94, h * .36), AN, ink, tone(a, .45) if sum(tone(ink, 1)) > 400 else '#fff6dc', max(2, w // 60), 5 if style == 1 else 0, im); fit(d, sub, (w * .12, h * .865, w * .88, h * .935), BC, '#1d1a18' if sum(tone(b, 1)) > 330 else '#fff6de'); crimp(d, w, h, a)
def tin(im, d, name, sub, a, b, ink, pic, _=0):
    w, h = im.size; d.rectangle((0, 0, w, h), fill=a); d.rectangle((0, h * .30, w, h * .62), fill=b); d.line((0, h * .285, w, h * .285), fill='#f4e6bc', width=4); d.line((0, h * .635, w, h * .635), fill='#f4e6bc', width=4)
    fit(d, name, (w * .06, h * .325, w * .94, h * .60), AN, ink); pic(d, w * .5, h * .80, w * .16); star(d, w * .5, h * .14, w * .1, '#f4e6bc'); fit(d, sub, (w * .1, h * .215, w * .9, h * .275), BC, '#f4e6bc')
def carton(im, d, name, sub, a, b, ink, pic, _=0):
    w, h = im.size; d.rectangle((0, 0, w, h), fill=b); d.polygon([(0, 0), (w, 0), (w, h * .30), (0, h * .46)], fill=a); d.rectangle((0, h * .88, w, h), fill=a); fit(d, name, (w * .06, h * .05, w * .94, h * .30), AN, ink); pic(d, w * .5, h * .64, w * .24); fit(d, sub, (w * .08, h * .90, w * .92, h * .98), BC, ink)
def card(im, d, name, sub, a, b, ink, *_):
    w, h = im.size; d.rectangle((0, 0, w, h), fill=a)
    for y in range(6, h, 9): d.line((0, y, w, y), fill=tone(a, .95), width=2)
    fit(d, name, (w * .1, h * .10, w * .9, h * .62), KB, ink, tilt=4, im=im); fit(d, sub, (w * .08, h * .66, w * .92, h * .90), KB, b, tilt=3, im=im)
def photo(im, d, who, *_):
    w, h = im.size; d.rectangle((0, 0, w, h), fill='#d8cbb0'); g = 26; back = Image.new('RGB', (w - g * 2, h - g * 2), '#7d7161'); k = ImageDraw.Draw(back); W, H = back.size
    for y in range(H): k.line((0, y, W, y), fill=tone('#8d806c', .7 + .5 * y / H))
    def head(x, y, r, hair, cloth, old=False, bare=False):
        k.pieslice((x - r * 2, y + r * .9, x + r * 2, y + r * 5), 180, 360, fill=cloth); k.rectangle((x - r * .32, y + r * .6, x + r * .32, y + r * 1.4), fill='#a08a72')
        if hair: disc(k, x, y - r * .16, r * 1.02, hair, r * 1.16)
        disc(k, x, y + r * .1, r * .8, '#b8a288', r)
        if bare: return      # the face has been rubbed away
        for s in (-1, 1): disc(k, x + s * r * .32, y, r * .09, '#2a211a', r * .07); k.line((x + s * r * .18, y - r * .2, x + s * r * .48, y - r * .22), fill='#3a2e24', width=2)
        k.line((x, y + r * .05, x - r * .08, y + r * .35), fill='#8d765e', width=2); k.line((x - r * .22, y + r * .58, x + r * .22, y + r * .57), fill='#7a5548', width=3)
        if old:
            for s in (-1, 1): k.arc((x + s * r * .35 - r * .2, y + r * .1, x + s * r * .35 + r * .2, y + r * .6), 200, 340, fill='#94806a', width=2)
    if who == 'lola': head(W * .5, H * .42, W * .24, '#8d877e', '#4a4f58', True)
    elif who == 'lolo': (head(W * .5, H * .40, W * .24, None, '#e4dcc8', True), k.chord((W * .27, H * .17, W * .73, H * .47), 185, 355, fill='#4a443c'))
    else: head(W * .30, H * .40, W * .15, '#2c2620', '#c9bfa8'); head(W * .70, H * .37, W * .16, '#2c2620', '#4a4238'); head(W * .5, H * .60, W * .12, '#2c2620', '#d9d2c0', bare=True)
    back = back.filter(ImageFilter.GaussianBlur(.8)); im.paste(back, (g, g))
def plain(im, d, _n, _s, a, b, ink, *_):
    w, h = im.size; d.rectangle((0, 0, w, h), fill=a)
    for i in range(26): x, y = rg.integers(0, w), rg.integers(0, h); d.line((x, y, x + rg.integers(-60, 60), y + rg.integers(-60, 60)), fill=tone(a, rg.uniform(.85, 1.2)), width=3)
    crimp(d, w, h, a)

GOODS = [
 # shampoo, coffee, drinks
 (sachet, 'GUGO', 'Shampoo · itim na buhok', '#1c2430', '#d8b46a', '#ffe9b0', hair, 1), (sachet, 'LUNTI', 'Shampoo · kalamansi', '#2f8a3f', '#d9f0b8', '#ffffff', lambda d, x, y, r: citrus(d, x, y, r, '#8fc43a'), 0), (sachet, 'ROSAS', 'Conditioner', '#d2487c', '#ffe1ea', '#ffffff', flower, 2), (sachet, 'NIYOG', 'Shampoo', '#23698c', '#e8f1ec', '#ffffff', coco, 1),
 (sachet, 'BARAKO', '3-in-1 · matapang', '#6b1b14', '#e8c98c', '#ffe3a0', cup, 0), (sachet, 'TSOKO', 'Tsokolate', '#4a2614', '#f0c890', '#ffd98a', cup, 2), (sachet, 'DALANDAN', 'Inuming pulbos', '#e8701a', '#fff0c0', '#ffffff', citrus, 0), (sachet, 'MANGGA', 'Inuming pulbos', '#e5a512', '#fff6cf', '#8d1f14', lambda d, x, y, r: (disc(d, x, y, r, '#f6b51e', r * .72), leaf(d, x, y - r * .7, r * .6, -.4, '#3f8a3c')), 1),
 # washing and cooking
 (sachet, 'BULA', 'Sabong pulbos', '#1c56b0', '#eaf4fb', '#ffe14d', bubbles, 1), (sachet, 'KISLAP', 'Panlaba · 65 g', '#c21f2b', '#f6f3e6', '#ffffff', lambda d, x, y, r: star(d, x, y, r, '#f2b71c'), 0), (sachet, 'LINIS', 'Fabcon · bulaklak', '#6a3fa0', '#efe2fb', '#ffffff', flower, 2), (sachet, 'NGITI', 'Toothpaste', '#e9efec', '#1e8f94', '#c21f2b', bubbles, 1),
 (sachet, 'SINIGANG', 'sa sampalok', '#3d7f34', '#f3e9bd', '#fff3b0', tamarind, 2), (sachet, 'ADOBO', 'Halo na', '#8a3a16', '#f6d79a', '#ffe9b0', chili, 0), (sachet, 'GATA', 'Pulbos', '#e6e9dc', '#3a7d4a', '#23613a', coco, 1), (sachet, 'GATAS', 'Pulbos · 33 g', '#f0eee2', '#2f63a8', '#c21f2b', cow, 1),
 # snacks
 (sachet, 'KROPEK', 'Lasang hipon', '#d9341f', '#ffd75a', '#fff3c4', shrimp, 0), (sachet, 'MAIS KRAK', 'Keso', '#f0a818', '#fff2b8', '#b3201a', corn, 1), (sachet, 'BALAT', 'Chicharon · suka', '#7d1e3c', '#f7dba0', '#ffe28a', rind, 0), (sachet, 'MANI', 'Bawang', '#b3221b', '#f5e2b4', '#ffffff', nuts, 2),
 (sachet, 'KORNIK', 'Maanghang', '#1f1b1a', '#f2b030', '#ff6a2a', corn, 0), (sachet, 'HIPON', 'Krispi', '#e2602a', '#fde4c0', '#ffffff', shrimp, 2), (sachet, 'KULOT', 'Keso', '#2470b8', '#ffd84a', '#ffe14d', rind, 1), (sachet, 'UBE POP', 'Matamis', '#5c2f8f', '#e6d3f5', '#ffffff', lambda d, x, y, r: star(d, x, y, r, '#8b55c4'), 0),
 # tins and cartons
 (tin, 'KARNE NORTE', 'Giniling', '#8d1b14', '#f2dca4', '#6b1510', ham), (tin, 'TUNA', 'sa mantika', '#1d4f7c', '#f3ecd2', '#1d4f7c', fish), (tin, 'KONDENSADA', 'Matamis', '#2f63a8', '#fbf6ea', '#b3221b', cow), (tin, 'MAKEREL', 'Natural', '#23613a', '#f2dca4', '#23613a', fish), (tin, 'PATE', 'Atay', '#c98a1c', '#5a2a14', '#ffe3a0', ham),
 (carton, 'GAWGAW', 'Almirol · 200 g', '#1f6fa0', '#f1efe2', '#ffffff', none), (carton, 'HARINA', 'Trigo', '#b3221b', '#efe3c4', '#ffe9b0', lambda d, x, y, r: [leaf(d, x + i * r * .3, y + r * .8, r * .8, -math.pi / 2 + i * .3, '#c9952c') for i in (-2, -1, 0, 1, 2)]), (carton, 'GATAS', 'Buo · 150 g', '#23698c', '#f7f3e6', '#ffffff', cow),
 # bottles and drinks
 (tin, 'PATIS', 'Malinamnam', '#8a4a16', '#fff0c4', '#8a2c14', fish), (tin, 'KETSUP', 'Saging', '#b51d18', '#ffd75a', '#a01712', chili), (tin, 'MANTIKA', 'Niyog', '#d6a51c', '#fff6d2', '#2a6b34', coco), (tin, 'KOLA', 'Malamig na', '#a3171b', '#f6ead0', '#a3171b', lambda d, x, y, r: star(d, x, y, r)), (tin, 'DALANDAN', 'Softdrink', '#d9691a', '#fff0c4', '#23613a', citrus), (tin, 'ALKOHOL', '70%', '#e9eef0', '#1f6fa0', '#ffffff', lambda d, x, y, r: drop(d, x, y, r, '#1f6fa0')),
 (tin, 'PAMAHID', 'Langis · init', '#23613a', '#f0e6c0', '#b3221b', lambda d, x, y, r: leaf(d, x - r, y, r, 0, '#7fb04a')), (sachet, 'POSPAS', 'Lugaw agad', '#e2b43a', '#fff4d4', '#7a2a14', bowl, 2),
 # paper
 (card, 'P1', 'isa', '#d9c08c', '#22283a', '#a01f18'), (card, 'P3', 'tingi', '#e4d8b4', '#22283a', '#1d3d86'), (card, 'P5', 'dalawa', '#cbb083', '#a01f18', '#22283a'), (card, 'P28', 'salop', '#e9e0c6', '#1f6b3a', '#a01f18'),
 (plain, '', '', '#b9bcb8', '', ''), (photo, 'lola'), (photo, 'lolo'), (photo, 'mag-anak'),
]

def wear(im, k=.10):
    """Grease, scuffs and faded ink."""
    a = np.asarray(im.convert('RGB'), float) / 255; h, w = a.shape[:2]
    n = Image.fromarray((rg.random((h // 24 + 2, w // 24 + 2)) * 255).astype('uint8')).resize((w, h), Image.BICUBIC); m = np.asarray(n, float) / 255
    f = np.asarray(Image.fromarray((rg.random((h, w)) * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(1)), float) / 255 - .5
    a = a * (1 - k * m[..., None]) + f[..., None] * .10; g = a.mean(-1, keepdims=True); a = a * .90 + g * .06 + .012
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8'))

def atlas():
    assert len(GOODS) == 48, len(GOODS)
    sheet = Image.new('RGB', (CW * 8, CH * 6))
    for i, (draw, *what) in enumerate(GOODS):
        im = Image.new('RGB', (CW, CH)); draw(im, ImageDraw.Draw(im), *what); sheet.paste(wear(im), (i % 8 * CW, i // 8 * CH))
    sheet.resize((2048, 2048), Image.LANCZOS).save(R + '/textures/goods.png')

# file, word, line, ground, second, ink, edge, picture, layout
ITEMS = [
 ('kape', 'KAPE', 'BARAKO · 3-IN-1', '#6b1b14', '#8a2a1c', '#ffe3a0', '#2c0c08', cup, 'rays'), ('gatas', 'GATAS', 'EVAPORADA', '#f1ecdc', '#2f63a8', '#c21f2b', '#ffffff', cow, 'split'),
 ('asin', 'ASIN', 'PINO · 250 G', '#1d6f94', '#eef3ee', '#ffffff', '#0f3d54', lambda d, x, y, r: [d.polygon([(x + a * r, y + b * r - k * r), (x + a * r + k * r, y + b * r), (x + a * r, y + b * r + k * r), (x + a * r - k * r, y + b * r)], fill=c) for a, b, k, c in ((-.4, .1, .5, '#cfe0e4'), (.45, .2, .42, '#b9d2da'), (.05, -.3, .4, '#e2ecec'))], 'wave'),
 ('suka', 'SUKA', 'SUKANG PUTI', '#f3edd8', '#2e7a3b', '#23613a', '#ffffff', chili, 'split'), ('toyo', 'TOYO', 'TATAK LINA', '#e5b52c', '#7c1f16', '#7c1f16', '#fff0c4', drop, 'wave'),
 ('sardinas', 'SARDINAS', 'SA TOMATO SAUCE', '#b8231a', '#d8402a', '#ffd84a', '#5c0f0a', fish, 'rays'), ('pancit', 'PANCIT', 'CANTON · KALAMANSI', '#e98a1c', '#fff0c4', '#ffffff', '#8c2f0e', bowl, 'wave'),
 ('kandila', 'KANDILA', '6 PIRASO', '#3a2263', '#523286', '#f8e7b8', '#1c0f36', candle, 'rays'), ('posporo', 'POSPORO', 'SINDI AGAD', '#d8b968', '#a11f1c', '#a11f1c', '#fff0c8', flame, 'split'),
 ('sabon', 'SABON', 'PANLABA', '#1d5fae', '#ffe14d', '#ffffff', '#0f2f66', bubbles, 'wave'), ('baterya', 'BATERYA', 'LAKI D', '#1c2026', '#c9482a', '#ffffff', '#0c0d10', bolt, 'split'), ('noodles', 'MAMI', 'LASANG MANOK', '#f0c232', '#f7d864', '#b3201a', '#fff3cf', bowl, 'rays'),
]
def items():
    w, h = 512, 384
    for name, word, line, a, b, ink, edge, pic, how in ITEMS:
        im = Image.new('RGB', (w, h), a); d = ImageDraw.Draw(im)
        if how == 'rays': rays(d, w, h, w / 2, h * .74, a, b, 26)
        elif how == 'split': d.rectangle((0, h * .56, w, h), fill=b); d.line((0, h * .56, w, h * .56), fill='#f4e6bc', width=8)
        else: d.polygon([(x, h * .60 + math.sin(x / w * 6.28) * 22) for x in range(0, w + 1, 16)] + [(w, h), (0, h)], fill=b)
        # The word stays the largest thing on the pack: it is read across a dark room.
        pic(d, w * .5, h * .765, h * .15); fit(d, word, (18, 14, w - 18, h * .545), AN, ink, edge, 6)
        pale = sum(tone(b, 1)) > 420
        for x0, x1, t in ((14, 176, line.split(' · ')[0]), (w - 176, w - 14, line.split(' · ')[-1] if ' · ' in line else 'TATAK LINA')): fit(d, t, (x0, h * .70, x1, h * .84), BC, '#2a1712' if pale else '#fff0cc')
        wear(im, .08).save(f'{R}/labels/{name}.png')

if __name__ == '__main__':
    atlas(); items()
    W = Image.new('RGB', (1600, 1000)); s = Image.open(R + '/textures/goods.png').resize((1000, 1000)); W.paste(s, (0, 0))
    for i, it in enumerate(ITEMS): W.paste(Image.open(f'{R}/labels/{it[0]}.png').resize((290, 160)), (1005 + i % 2 * 295, i // 2 * 166))
    os.makedirs(R + '/../build', exist_ok=True); W.save(R + '/../build/goods.jpg')
