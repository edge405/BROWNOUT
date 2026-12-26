"""Plants, woven walls, thatch and curtained windows for the barangay. Run: python art/barangay.py"""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import textures as tx
R = tx.R; rng = np.random.default_rng(5)

def leafy(w, h): im = Image.new('RGBA', (w, h), (52, 74, 34, 0)); return im, ImageDraw.Draw(im)
def shade(c, k): return tuple(int(max(0, min(255, v * k))) for v in c[:3]) + (255,)

def banana(torn, dry):
    """A blade grows from the bottom edge. Rain and wind split it between the veins."""
    im, d = leafy(256, 1024); body = np.array([92, 128, 52]) if not dry else np.array([134, 104, 58])
    n = 74; gap = {k for k in range(6, n - 3) if rng.random() < torn}; drop = 0
    for side in (-1, 1):
        lean = 0.
        for k in range(n):
            t = k / n; y = 1010 - t * 985; w = 118 * math.sin(math.pi * min(1, t * .93 + .055)) ** .55
            lean = lean * .7 + (rng.uniform(6, 20) if k in gap else 0); y1 = y - 34 + lean; hh = 985 / n
            c = shade(body, rng.uniform(.86, 1.12) * (1.06 if k % 2 else .96)); cut = hh * (.55 if k in gap else 1.08)
            d.polygon([(128, y), (128 + side * w, y1), (128 + side * w * rng.uniform(.97, 1.02), y1 - cut), (128, y - hh * 1.05)], fill=c)
            d.line((128, y, 128 + side * w, y1), fill=shade(body, .80), width=1)
            if dry or rng.random() < .25: d.polygon([(128 + side * w * .82, y1 - 1 + 4), (128 + side * w, y1), (128 + side * w, y1 - cut), (128 + side * w * .86, y1 - cut)], fill=(120, 92, 50, 255))
    d.polygon([(121, 1024), (135, 1024), (130, 20), (126, 20)], fill=shade(body, 1.42 if not dry else .8)); return im

def grass():
    im, d = leafy(256, 1024)
    for i in range(120):
        x = 128 + rng.normal() * 42; h = rng.uniform(420, 1000) * (1 - abs(x - 128) / 260); bend = (x - 128) * rng.uniform(.4, 1.5) + rng.normal() * 24; w = rng.uniform(3, 7); c = shade((116, 122, 62) if rng.random() < .3 else (78, 104, 48), rng.uniform(.6, 1.2))
        L, Rr = [], []
        for t in np.linspace(0, 1, 12): px = x + bend * t ** 2; py = 1024 - h * (t - .12 * t ** 3); L.append((px - w * (1 - t), py)); Rr.append((px + w * (1 - t), py))
        d.polygon(L + Rr[::-1], fill=c)
    return im

def gabi():
    im, d = leafy(256, 1024); d.line([(128 + 14 * math.sin(t * 2), 1024 - 640 * t) for t in np.linspace(0, 1, 14)], fill=(104, 120, 70, 255), width=11)
    cx, cy = 140, 330; pts = []
    for a in np.linspace(0, 2 * math.pi, 60): r = 118 * (1 - .32 * math.sin(a)) * (1 - .55 * math.exp(-((a - math.pi * 1.5) / .22) ** 2)); pts.append((cx + r * math.cos(a) * .92, cy - r * math.sin(a) * -1.55 - 20))
    d.polygon(pts, fill=(74, 112, 54, 255))
    for a in np.linspace(.2, 2.95, 9): d.line((cx, cy - 40, cx + 100 * math.cos(a), cy + 105 * math.sin(a) - 34), fill=(122, 150, 88, 255), width=3)
    for a in (3.6, 5.8): d.line((cx, cy - 40, cx + 90 * math.cos(a), cy + 100 * math.sin(a)), fill=(122, 150, 88, 255), width=3)
    return im

def palm():
    im, d = leafy(256, 1024)
    for k in range(86):
        t = k / 86; y = 990 - t * 930; w = 124 * math.sin(math.pi * min(1, t * .9 + .09)) ** .6
        for s in (-1, 1):
            if rng.random() < .05: continue
            c = shade((86, 112, 50), rng.uniform(.7, 1.15)); tip = (128 + s * w, y - 60 + rng.uniform(-8, 26)); d.polygon([(128, y + 4), (128 + s * w * .5, y - 25), tip, (128 + s * w * .5, y - 33), (128, y - 5)], fill=c)
    d.polygon([(123, 1024), (133, 1024), (129, 40), (127, 40)], fill=(140, 134, 78, 255)); return im

def leaf(d, x, y, a, l, w, c):
    u = np.array([math.cos(a), math.sin(a)]); v = np.array([-u[1], u[0]]); p = np.array([x, y])
    d.polygon([tuple(p + u * l * t + v * w * s * math.sin(math.pi * t ** .8)) for s, ts in ((1, np.linspace(0, 1, 7)), (-1, np.linspace(1, 0, 7))) for t in ts], fill=c); d.line((*p, *(p + u * l * .9)), fill=shade(c, 1.25), width=2)

def shrub():
    im, d = leafy(256, 1024)
    for i in range(9):
        x = 128.; y = 1024.; a = -math.pi / 2 + rng.normal() * .16
        for k in range(17):
            nx, ny = x + 56 * math.cos(a), y + 56 * math.sin(a); d.line((x, y, nx, ny), fill=(84, 66, 44, 255), width=max(2, 9 - k // 2)); x, y = nx, ny; a += rng.normal() * .16 - (x - 128) * .0011
            if y < 60 or not 24 < x < 232: break
            if k > 2:
                for s in (-1, 1): leaf(d, x, y, a + s * rng.uniform(.5, 1.3), rng.uniform(36, 60), rng.uniform(13, 21), shade((62, 98, 46), rng.uniform(.65, 1.25)))
    for x, y in ((92, 250), (168, 380), (120, 560), (178, 690), (74, 440)):
        for k in range(5): a = k * 1.257 + x; d.ellipse((x + 19 * math.cos(a) - 17, y + 19 * math.sin(a) - 17, x + 19 * math.cos(a) + 17, y + 19 * math.sin(a) + 17), fill=(176, 36, 38, 255))
        d.line((x, y, x + 26, y - 26), fill=(236, 186, 84, 255), width=5)
    return im

def vine():
    im, d = leafy(256, 1024)
    for i in range(15):
        x = rng.uniform(16, 240); end = rng.uniform(.35, 1.)
        for t in np.linspace(0, end, int(34 * end)):
            y = 1010 - t * 1000; x += rng.normal() * 4; x = min(246, max(10, x)); d.ellipse((x - 2, y - 16, x + 2, y + 16), fill=(74, 66, 42, 255)); leaf(d, x, y, rng.uniform(0, 6.28), rng.uniform(20, 38), rng.uniform(8, 15), shade((70, 102, 52), rng.uniform(.6, 1.2)))
    return im

def papaya():
    im, d = leafy(256, 1024); d.line((128, 1024, 128, 330), fill=(150, 158, 104, 255), width=9)
    for k in range(9):
        a = -math.pi / 2 + (k - 4) * .62; l = 118 if k in (0, 8) else 150 + (290 - 150) * math.exp(-((k - 4) / 1.3) ** 2); c = shade((88, 124, 60), rng.uniform(.85, 1.12)); leaf(d, 128, 330, a, l * .95, 24, c)
        for q in (.45, .65, .82):
            for s in (-1, 1): leaf(d, 128 + math.cos(a) * l * q, 330 + math.sin(a) * l * q, a + s * .8, l * .27, 9, c)
    return im

def plants():
    sheet = Image.new('RGBA', (2048, 1024), (58, 80, 38, 0))
    for i, im in enumerate((banana(.16, False), banana(.42, True), grass(), gabi(), palm(), shrub(), vine(), papaya())):
        a = np.asarray(im, float); m = a[..., 3:] / 255; mean = (a[..., :3] * m).sum((0, 1)) / m.sum()   # leaf-coloured margins, so far mipmaps do not go dark
        a[..., :3] = a[..., :3] * m + mean * (1 - m); a[..., :3] *= (1 + .10 * tx.fbm(1024, 1.2)[:, :256, None] * .5); sheet.paste(Image.fromarray(np.clip(a, 0, 255).astype('uint8'), 'RGBA'), (i * 256, 0))
    sheet.save(R + '/textures/plants.png')

def surfaces():
    n = 512; yy, xx = np.mgrid[0:n, 0:n]
    # sawali: split bamboo in a two-by-two twill
    s = 16; cx, cy = xx // s, yy // s; over = ((cx + cy) // 2) % 2 == 0; u = np.where(over, (xx % s) / s, (yy % s) / s); along = np.where(over, yy, xx); tint = np.random.default_rng(2).uniform(.80, 1.08, (2, 64)); strip = np.where(over, tint[0][cx % 32], tint[1][cy % 32])
    dome = np.sin(np.pi * u) ** .5; end = np.sin(np.pi * ((along % (s * 2)) / (s * 2))); v = .66 * strip * (.62 + .38 * dome) * (.86 + .14 * end) + .03 * tx.fbm(n, .8, 30); damp = tx.ss(.4, 2., tx.fbm(n, 2.4))
    tx.save('sawali', (v * (1 - .30 * damp))[..., None] * np.array([1., .84, .58]), dome * 2.2 + end * .8, 1.1, .82 - .1 * damp)
    # nipa: layers of long leaf, stitched row over row
    row = 128; t = (yy % row) / row; f = tx.fbm(n, .6, ax=14, ay=.8); g = tx.fbm(n, 1.4, ax=9, ay=1); edge = tx.ss(.80, 1., t + .10 * f); v = .44 + .07 * f + .05 * g - .26 * tx.ss(.0, .16, .16 - t) - .12 * edge
    tx.save('nipa', np.clip(v, .05, 1)[..., None] * np.array([1., .86, .66]), t * 5 + f * .8, 1.3, .92 + 0 * f)

def panes():
    """What a lit room looks like from the road: lamp behind cloth. Four windows across."""
    W, H = 256, 256; out = Image.new('RGB', (W * 4, H)); yy, xx = np.mgrid[0:H, 0:W] / H
    for i in range(4):
        lamp = np.exp(-(((xx - (.35, .6, .5, .7)[i]) / .45) ** 2 + ((yy - .25) / .55) ** 2)); a = np.ones((H, W, 3)) * np.array([1., .74, .42]) * (.32 + .75 * lamp)[..., None]
        fold = .5 + .5 * np.sin(xx * (34, 26, 0, 40)[i] + np.sin(yy * 3) * .8); cover = np.ones((H, W)) if i in (1, 3) else (np.abs(xx - .5) > (.18 + .10 * yy)) * 1. if i == 0 else np.zeros((H, W)); cloth = np.array([(1., .86, .62), (.96, .62, .50), (1, 1, 1), (.70, .84, .62)][i])
        a = a * (1 - cover[..., None]) + a * cloth * (.55 + .4 * fold)[..., None] * cover[..., None]; im = tx.img(a); d = ImageDraw.Draw(im)
        if i == 1:
            for k in range(46): x, y = rng.integers(0, W, 2); d.ellipse((x - 5, y - 5, x + 5, y + 5), fill=(150, 62, 44))
        if i == 0: d.rectangle((108, 196, 150, 256), fill=(38, 24, 16)); d.ellipse((112, 160, 146, 204), fill=(38, 24, 16))           # a jar on the sill
        if i == 2: d.rectangle((30, 40, 96, 128), outline=(60, 36, 20), width=7); d.rectangle((150, 120, 236, 256), fill=(58, 34, 20)); d.line((150, 160, 236, 160), fill=(90, 56, 32), width=3)  # frame, cupboard
        out.paste(im.filter(ImageFilter.GaussianBlur(1.6)), (i * W, 0))
    out.save(R + '/textures/panes.png')

if __name__ == '__main__':
    plants(); surfaces(); panes()
    W = Image.new('RGB', (1800, 1100), '#26303a'); p = Image.open(R + '/textures/plants.png').resize((1800, 640)); W.paste(p, (0, 0), p)
    for i, n in enumerate(('sawali_a', 'nipa_a')): W.paste(Image.open(f'{R}/textures/{n}.png').resize((440, 440)), (i * 450, 650))
    W.paste(Image.open(R + '/textures/panes.png').resize((880, 220)), (910, 650)); W.save(R + '/../build/barangay.jpg')
