#!/usr/bin/env python3
"""Paints the set textures for "Cold Storage" into ../art: *_a colour, *_n normal, *_r (occlusion, roughness, metal).

Usage: python3 tools/build_morgue_textures.py [wall ceiling floor door inside sheet tag]
"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.ndimage import gaussian_filter, zoom, map_coordinates

ART = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'art')
R = np.random.RandomState(4)
cl = lambda x, a=0., b=1.: np.clip(x, a, b)
def step(a, b, x): t = cl((x - a) / (b - a)); return t * t * (3 - 2 * t)

def layer(h, w, cy, cx):
    """Smooth value noise with cy by cx cells, tileable."""
    g = R.rand(cy, cx)
    y, x = np.mgrid[0:h, 0:w]
    return map_coordinates(g, [y * cy / h, x * cx / w], order=3, mode='grid-wrap')
def fbm(h, w, cy, cx, o=5):
    s, a, t = 0, 1., 0
    for _ in range(o):
        s = s + a * layer(h, w, min(cy, h // 2), min(cx, w // 2)); t += a; a *= .55; cy *= 2; cx *= 2
    s = s / t
    return cl((s - s.mean()) / (s.std() * 5) + .5)
def drips(h, w, n, y0=0., lo=.15, hi=.8, width=6):
    """Streaks running down from random points."""
    m = np.zeros((h, w))
    for _ in range(n):
        x, top, ln, wd = R.rand() * w, (y0 + R.rand() * .12) * h, (lo + R.rand() ** 2 * (hi - lo)) * h, width * (.4 + R.rand())
        ys = np.arange(int(top), int(min(h, top + ln)))
        if len(ys) < 4: continue
        cx = x + np.cumsum(R.randn(len(ys))) * .12
        f = 1 - (ys - top) / ln
        for k in range(-int(wd * 2), int(wd * 2) + 1):
            m[ys, (cx + k).astype(int) % w] = np.maximum(m[ys, (cx + k).astype(int) % w], f ** .7 * np.exp(-(k / wd) ** 2) * (.5 + .5 * R.rand()))
    return gaussian_filter(m, 1)
def scratches(h, w, n, lmin, lmax, ang=None, spread=.3, soft=.6):
    im = Image.new('L', (w * 2, h * 2)); d = ImageDraw.Draw(im)
    for _ in range(n):
        x, y, l = R.rand() * w * 2, R.rand() * h * 2, (lmin + R.rand() ** 2 * (lmax - lmin)) * 2
        a = R.rand() * np.pi if ang is None else ang + R.randn() * spread
        d.line([x, y, x + np.cos(a) * l, y + np.sin(a) * l], fill=int(60 + 195 * R.rand()), width=1 + (R.rand() > .85))
    return gaussian_filter(np.asarray(im.resize((w, h), Image.LANCZOS), float) / 255, soft)
def col(*c): return np.array(c, float)[None, None]
def mix(a, b, m): m = m[..., None]; return a * (1 - m) + b * m

def save(name, a, height=None, rough=None, metal=0., ao=None, k=2.0):
    h, w = a.shape[:2]
    out = lambda s, x: Image.fromarray(np.round(cl(x) * 255).astype(np.uint8)).save(os.path.join(ART, f'{name}_{s}.png'), optimize=True)
    out('a', a)
    if height is not None:
        gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * k; gy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * k
        n = np.stack([-gx, gy, np.ones_like(gx)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
        out('n', n * .5 + .5)
    if rough is not None:
        one = np.ones((h, w)); out('r', np.stack([one if ao is None else ao, one * rough, one * metal], -1))
    print(name, a.shape[:2])

def cracks(h, w, n, reach):
    im = Image.new('L', (w, h)); d = ImageDraw.Draw(im)
    for _ in range(n):
        x, y, a = R.rand() * w, R.rand() * h, R.rand() * 6.3
        for _ in range(int(reach * (.4 + R.rand()))):
            a += R.randn() * .5; nx, ny = x + np.cos(a) * 9, y + np.sin(a) * 9
            d.line([x, y, nx, ny], fill=255, width=1); x, y = nx, ny
            if R.rand() < .05: a += R.choice([-1, 1]) * 1.1
    return np.asarray(im, float) / 255

# ---------------------------------------------------------------- 4.8 m x 2.4 m of old mortuary wall: tiles below, peeling paint above
def wall():
    h, w = 1024, 2048
    y, x = np.mgrid[0:h, 0:w].astype(float)
    T = 64; split = 384                                                         # 15 cm tiles up to 1.5 m
    ty, tx = (y - split) // T, x // T
    fy, fx = ((y - split) % T) / T, (x % T) / T
    edge = np.minimum(np.minimum(fx, 1 - fx), np.minimum(fy, 1 - fy)) * T
    rnd = R.rand(40, 40); tone = rnd[(ty % 40).astype(int), (tx % 40).astype(int)]
    grime, big, fine = fbm(h, w, 6, 12), fbm(h, w, 3, 5), fbm(h, w, 60, 120, 3)
    tile = col(.545, .600, .560) * (.86 + .20 * tone)[..., None]
    tile = mix(tile, col(.40, .37, .27), step(.50, .82, grime) * .8)
    gone = (tone > .965)
    ck = gaussian_filter(cracks(h, w, 26, 26), .55) * (tone > .55)
    tile = mix(tile, col(.10, .10, .085), cl(ck * 1.6))
    grout = 1 - step(1.2, 3.2, edge)
    c = mix(tile, col(.150, .145, .120), grout)
    c = mix(c, col(.235, .215, .180) * (.7 + .6 * fine)[..., None], gone * step(2, 5, edge))
    height = step(0, 5, edge) * 3 * (1 - gone) - ck * 1.4
    # paint above
    peel = step(.50, .525, fbm(h, w, 9, 18, 6) * .8 + big * .3 - .02); lip = np.abs(gaussian_filter(peel, 1.2) - gaussian_filter(peel, 3))
    paint = mix(col(.300, .385, .365) * (.8 + .4 * grime)[..., None], col(.430, .400, .335) * (.65 + .6 * fine)[..., None], peel)
    paint = mix(paint, col(.10, .11, .10), cl(lip * 3.2))
    up = y < split
    c = np.where(up[..., None], paint, c); height = np.where(up, (1 - peel) * 2.2 + fine * 1.2, height)
    rail = np.exp(-((y - split) / 7) ** 2); c = mix(c, col(.17, .20, .19), rail * .85); height = height + rail * 4
    run = drips(h, w, 95, 0, .15, .8, 7) + drips(h, w, 50, .38, .1, .5, 4)
    c = mix(c, col(.175, .125, .075), cl(run * .72))
    c = c * (1 - .62 * step(.70, 1.0, y / h + .12 * grime) - .38 * step(.16, 0, y / h))[..., None]
    ro = np.where(up, .85, .28 + .45 * step(.4, .8, grime)) + grout * .4
    save('wall', c, height, cl(ro), 0, cl(.55 + .45 * step(0, 6, edge)) * np.where(up, 1, 1), .55)

def ceiling():
    h = w = 1024                                                                # 2.4 m square, 60 cm panels
    y, x = np.mgrid[0:h, 0:w].astype(float); T = 256
    e = np.minimum(np.minimum(x % T, T - x % T), np.minimum(y % T, T - y % T))
    b, f = fbm(h, w, 5, 5, 6), fbm(h, w, 90, 90, 2)
    c = col(.500, .510, .470) * (.80 + .25 * b)[..., None]
    holes = step(.74, .80, f); c = mix(c, col(.12, .12, .10), holes * .55)
    st = fbm(h, w, 3, 3, 6); ring = np.exp(-((st - .60) / .020) ** 2); inside = step(.59, .66, st)
    c = mix(c, col(.36, .26, .13), inside * .55); c = mix(c, col(.22, .14, .065), ring * .8)
    bar = 1 - step(5, 7.5, e); c = mix(c, col(.42, .43, .41) * (.6 + .6 * b)[..., None], bar)
    c = c * (.45 + .55 * step(6, 34, e) * (1 - bar) + .55 * bar)[..., None]
    save('ceiling', c, bar * 5 - holes * 1.3 + f, cl(.92 - bar * .4), 0, None, .6)

def floor():
    h = w = 1024
    b, f = fbm(h, w, 6, 6, 6), fbm(h, w, 70, 70, 3)
    c = col(.215, .235, .225) * (.55 + .8 * b)[..., None] * (.85 + .3 * f)[..., None]
    ck = gaussian_filter(cracks(h, w, 10, 60), .7); c = mix(c, col(.03, .03, .03), cl(ck * 1.6))
    wet = step(.56, .66, fbm(h, w, 4, 4, 4)); c = c * (1 - .45 * wet)[..., None]
    save('floor', c, f * 2 - ck * 3, cl(.80 - .62 * wet), 0, None, .5)

# ---------------------------------------------------------------- steel
def steel_base(h, w, seed_cells=(26, 60)):
    """Galvanised sheet: soft crystals, rolling marks, handling scratches."""
    cy, cx = seed_cells
    py, px = (np.arange(cy)[:, None] + R.rand(cy, cx)) * h / cy, (np.arange(cx)[None] + R.rand(cy, cx)) * w / cx
    from scipy.spatial import cKDTree
    yy, xx = np.mgrid[0:h, 0:w]
    wob = (fbm(h, w, 40, 90, 3) - .5) * 26
    _, i = cKDTree(np.stack([py.ravel(), px.ravel()], -1)).query(np.stack([(yy + wob).ravel(), (xx + wob).ravel()], -1), workers=-1)
    sp = R.rand(cy * cx)[i].reshape(h, w)
    roll = gaussian_filter(R.rand(h, w), (.6, 22)); roll = (roll - roll.mean()) / roll.std()
    sc = scratches(h, w, 900, 10, 160, 0, .35) + scratches(h, w, 420, 6, 60)
    c = col(.455, .475, .470) * (.86 + .20 * gaussian_filter(sp, .8) + .028 * roll)[..., None]
    c = mix(c, col(.72, .74, .73), cl(sc * .40))
    rough = .36 + .16 * sp + .03 * roll + sc * .16
    return c, sc * -.7 + roll * .05 + sp * .12, rough, sc

def rusted(c, hgt, ro, amount, h, w, cells=(8, 14)):
    """Rust eats in where amount is high. Returns colour, height, roughness and metal."""
    n, f = fbm(h, w, *cells, 7), fbm(h, w, 120, 200, 3)
    a = step(.56, .74, n * .62 + amount * .62)
    halo = step(.42, .70, n * .62 + amount * .62)
    c = mix(c, col(.330, .215, .115), halo * .50)
    r = col(.270, .115, .042) * (.45 + 1.1 * f)[..., None]
    r = mix(r, col(.085, .040, .026), step(.62, .9, n * .7 + amount * .45))
    return mix(c, r, a), hgt + a * (f * 3.4 - .6), cl(ro * (1 - a) + a * .95), cl(1 - a * .95 - halo * .25)

def door():
    h, w = 832, 1024                                                            # 0.74 m x 0.60 m drawer front
    y, x = np.mgrid[0:h, 0:w].astype(float)
    e = np.minimum(np.minimum(x, w - 1 - x), np.minimum(y, h - 1 - y))
    c, hg, ro, _ = steel_base(h, w, (18, 22))
    c = c * col(.86, .95, .95)
    ridge = np.exp(-((e - 58) / 5) ** 2); hg = hg + ridge * 5
    am = step(95, 0, e) * .55 + step(.55, 1, y / h) * .20 + drips(h, w, 14, .05, .3, .9, 6) * .5
    c, hg, ro, me = rusted(c, hg, ro, am, h, w)
    for bx in (30, w - 30):
        for by in np.linspace(40, h - 40, 6):
            d = np.hypot(x - bx, y - by); c = mix(c, col(.10, .09, .08), np.exp(-((d - 12) / 3) ** 2) * .8); hg += np.exp(-(d / 9) ** 2) * 7
    hand = step(.50, .7, fbm(h, w, 7, 7, 4)) * np.exp(-(((x - w * .5) / 260) ** 2 + ((y - h * .52) / 150) ** 2))
    c = mix(c, col(.16, .15, .12), hand * .7)
    c = c * (.40 + .60 * step(0, 46, e))[..., None]
    save('door', c, hg, ro, me, cl(.5 + .5 * step(0, 40, e)), .5)

def inside():
    """The drawer. Texture x runs head to feet (2.36 m). Rows: ceiling 0.70 m, side wall 0.48 m, tray and end."""
    h, w = 1024, 2048
    y, x = np.mgrid[0:h, 0:w].astype(float)
    c, hg, ro, sc = steel_base(h, w, (30, 60))
    A, B = 608, 1024                                                            # ceiling rows 0..608, wall rows 608..1024
    ec = np.minimum(y, A - y); ew = np.minimum(y - A, B - y); e = np.where(y < A, ec, ew); ex = np.minimum(x, w - x)
    seam = np.minimum(np.abs(x - 690), np.abs(x - 1390))
    am = step(70, 0, e) * .50 + step(120, 0, ex) * .35 + step(36, 0, seam) * .42
    wall_run = np.zeros((h, w)); wall_run[A:] = drips(B - A, w, 70, 0, .2, 1.0, 6)
    pud = np.zeros((h, w)); 
    for px, py, r in ((1500, 300, 190), (520, 470, 130), (1840, 180, 150), (980, 120, 120)):
        d = np.hypot((x - px), (y - py) * 1.15) / r + (fbm(h, w, 9, 18, 4) - .5) * 1.1
        pud = np.maximum(pud, np.exp(-((d - 1) / .10) ** 2) * .9 + step(1, .6, d) * .35)
    am = am + wall_run * .45 + pud * .22 * (y < A)
    c, hg, ro, me = rusted(c, hg, ro, am, h, w, (9, 18))
    c = mix(c, col(.165, .115, .062), cl(pud * .62 * (y < A) + wall_run * .66))
    # greasy bloom, mould near the head, old wipe marks
    g = fbm(h, w, 5, 10, 6); c = mix(c, col(.145, .140, .105), step(.48, .78, g) * .62); ro = cl(ro + step(.5, .8, g) * .2)
    mo = step(.61, .70, fbm(h, w, 50, 100, 4) * .7 + g * .35); c = mix(c, col(.045, .052, .040), mo * .85 * (.35 + .65 * step(80, 0, e)))
    # tray scrapes along the length, and four short sets of nail marks over the face
    sl = gaussian_filter(scratches(h, w, 150, 160, 900, 0, .012, .5), .4) * (y > 60) * (y < A - 60)
    im = Image.new('L', (w * 2, h * 2)); d = ImageDraw.Draw(im)
    for (sx, sy, a, ln) in ((300, 235, 1.12, 74), (356, 330, 1.35, 60), (268, 372, .92, 88), (420, 262, 1.75, 52)):
        for k in range(4):
            ox, oy = sx + k * 15 * np.sin(a) + R.randn() * 2, sy - k * 15 * np.cos(a) + R.randn() * 2
            pts = [(2 * (ox + np.cos(a + .06 * np.sin(t * 5 + k)) * ln * t * (.8 + .1 * k)), 2 * (oy + np.sin(a + .06 * np.sin(t * 5 + k)) * ln * t * (.8 + .1 * k))) for t in np.linspace(0, 1, 12)]
            d.line(pts, fill=235, width=4)
    nails = gaussian_filter(np.asarray(im.resize((w, h), Image.LANCZOS), float) / 255, .5)
    c = mix(c, col(.66, .67, .64), cl(sl * .45 + nails * .80)); hg = hg - sl * .8 - nails * 2.6
    c = mix(c, col(.05, .03, .02), cl(np.roll(nails, 2, 0) - nails) * .7)
    sm = np.maximum(seam < 1.6, 0) * 1.; c = mix(c, col(.03, .03, .03), gaussian_filter(sm, .8)); hg = hg - gaussian_filter(sm, 1) * 5
    for sx in (690, 1390):
        for oy in np.linspace(40, h - 40, 16):
            for ox in (-22, 22):
                dd = np.hypot(x - sx - ox, y - oy); hg += np.exp(-(dd / 6) ** 2) * 5; c = mix(c, col(.10, .08, .06), np.exp(-((dd - 8) / 2.5) ** 2) * .75)
    c = c * (.30 + .70 * step(0, 60, e) * step(0, 70, ex) ** .6)[..., None]
    save('inside', c, hg, ro, me, None, .55)

def sheet():
    h = w = 1024
    y, x = np.mgrid[0:h, 0:w].astype(float)
    b = fbm(h, w, 3, 3, 6); f = fbm(h, w, 50, 50, 3)
    c = col(.690, .700, .665) * (.90 + .10 * b + .06 * f)[..., None]
    st = fbm(h, w, 3, 4, 6); ring = np.exp(-((st - .635) / .014) ** 2); ins = step(.62, .70, st)
    c = mix(c, col(.52, .43, .27), cl(ins * .30 + ring * .42))
    ys, xs = np.mgrid[0:512, 0:512] / 512.
    warp, weft = np.sin(xs * 2 * np.pi * 64), np.sin(ys * 2 * np.pi * 64)
    over = (np.floor(xs * 64) + np.floor(ys * 64)) % 2
    slub = 1 + .5 * (layer(512, 512, 4, 128) - .5) * 2
    th = np.where(over > 0, np.abs(warp) * slub, np.abs(weft) * (1 + .5 * (layer(512, 512, 128, 4) - .5) * 2))
    save('sheet', c, None, None)
    Image.fromarray(np.round(cl(th / 1.5) * 255).astype(np.uint8)).save(os.path.join(ART, 'weave.png'), optimize=True)

def tag():
    """The toe tag, both sides, 2048 x 1024 for a card 17 cm long. Every letter is at least a degree tall when it is held up to you."""
    W, H = 2048, 1024
    y, x = np.mgrid[0:H, 0:W].astype(float)
    # paper: cloudy pulp, a fine tooth, and fibres pressed into it
    cloud, tooth, mid = fbm(H, W, 3, 6, 5), fbm(H, W, 330, 660, 2), fbm(H, W, 40, 80, 3)
    fib = Image.new('L', (W, H), 128); fd = ImageDraw.Draw(fib)
    for _ in range(5200):
        fx, fy, an, ln = R.uniform(0, W), R.uniform(0, H), R.uniform(0, 6.28), R.uniform(8, 46); bend = R.uniform(-.5, .5)
        pts = [(fx + np.cos(an + bend * t) * ln * t, fy + np.sin(an + bend * t) * ln * t) for t in (0, .33, .66, 1)]
        fd.line(pts, fill=int(R.choice([70, 90, 100, 160, 180, 200])), width=1 if R.random() < .85 else 2)
    fib = np.asarray(fib.filter(ImageFilter.GaussianBlur(.6)), float) / 255 - .5
    crease = np.zeros((H, W))
    for (x0, y0, an, wd, st) in ((1730, 180, 2.28, 5, 1.0), (1180, 1024, 1.30, 4, .55), (520, 0, 1.72, 4, .4)):
        n = (x - x0) * -np.sin(an) + (y - y0) * np.cos(an) + 14 * (fbm(H, W, 5, 9, 3) - .5)
        along = (x - x0) * np.cos(an) + (y - y0) * np.sin(an)
        crease += st * np.exp(-(n / wd) ** 2) * step(-40, 160, along + 700 * (st > .9)) * step(900, 500, np.abs(along))
    # shape: clipped corners at the string end, a little ragged everywhere
    rag = 5 * (fbm(H, W, 60, 120, 3) - .5)
    edge = np.minimum(np.minimum(x, W - 1 - x), np.minimum(y, H - 1 - y)) + rag
    edge = np.minimum(edge, (x - (np.abs(y - H / 2) - 300)) * .7071 + rag)
    hx, hy = 190, H / 2; dh = np.hypot(x - hx, y - hy); hole = dh - 52
    alpha = (edge > 2.5) & (hole > 0)
    ring = step(4, 0, np.abs(dh - 88) - 34 + rag * .4)                              # the red-brown reinforcing washer
    for back in (False, True):
        c = col(.775, .665, .490) * (.90 + .17 * cloud + .10 * (mid - .5) + .10 * (tooth - .5))[..., None] * (1 + .30 * fib)[..., None]
        c = mix(c, col(.52, .40, .25), step(70, 0, edge + 50 * (cloud - .5)) * .45)
        c = mix(c, col(.93, .86, .72), step(7, 2, edge) * .55)
        c = mix(c, col(.50, .385, .25), np.clip(crease, 0, 1) * .55)
        c = mix(c, col(.52, .39, .24), (np.exp(-((np.hypot(x - 1720, (y - 1010) * 1.05) / 300 - 1) / .022) ** 2) * (.4 + .9 * mid) + step(1.0, .7, np.hypot(x - 1720, (y - 1010) * 1.05) / 300) * .16) * .55)   # a cup stood here
        c = mix(c, col(.42, .20, .12) * (.85 + .4 * mid)[..., None], ring * .92)
        if not back:
            ink = Image.new('L', (W, H), 0); d = ImageDraw.Draw(ink); pen = Image.new('L', (W, H), 0)
            pr = lambda n: ImageFont.truetype('/usr/share/fonts/truetype/crosextra/Caladea-Bold.ttf', n)
            hw = ImageFont.truetype(os.path.join(ART, 'covered_by_your_grace.ttf'), 208)
            d.text((400, 42), 'COUNTY MORTUARY', font=pr(126), fill=255)
            d.rectangle([400, 206, 1968, 216], fill=255); d.rectangle([400, 224, 1968, 228], fill=255)
            for i, (a, b) in enumerate((('NAME', 'Unknown'), ('FOUND', 'Lake Road'), ('DIED', '23:10'), ('DRAWER', '9'))):
                yy = 262 + i * 188
                d.text((400, yy + 70), a, font=pr(82), fill=255, anchor='lt'); d.rectangle([860, yy + 160, 1968, yy + 164], fill=190)
                t = Image.new('L', (1160, 260)); ImageDraw.Draw(t).text((24, 14), b, font=hw, fill=255, stroke_width=2, stroke_fill=255)
                t = t.rotate(R.uniform(-1.2, 1.8), resample=Image.BICUBIC); pen.paste(255, (870, yy - 42), t)
            ink = np.asarray(ink.filter(ImageFilter.GaussianBlur(.8)), float) / 255; pen = np.asarray(pen.filter(ImageFilter.GaussianBlur(.9)), float) / 255
            c = mix(c, col(.085, .065, .055), ink * np.clip(.80 + .5 * (tooth - .35), 0, 1))              # letterpress skips on the tooth
            c = mix(c, col(.030, .035, .085), pen * (.93 + .07 * mid))
        height = .55 * tooth + .9 * fib + .5 * mid - 2.6 * crease - 1.6 * step(9, 0, edge) + 1.2 * ring
        out = np.concatenate([c, alpha[..., None] * 1.], -1)
        Image.fromarray(np.round(cl(out) * 255).astype(np.uint8)).save(os.path.join(ART, 'tag_b.png' if back else 'tag_a.png'), optimize=True)
    gy, gx = np.gradient(np.asarray(Image.fromarray((height * 40 + 120).clip(0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.8)), float) / 40)
    n = np.stack([-gx * 1.6, gy * 1.6, np.ones_like(gx)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    Image.fromarray(np.round((n * .5 + .5) * 255).astype(np.uint8)).resize((1024, 512), Image.LANCZOS).save(os.path.join(ART, 'tag_n.png'), optimize=True); print('tag')

if __name__ == '__main__':
    for k in sys.argv[1:] or ['wall', 'ceiling', 'floor', 'door', 'inside', 'sheet', 'tag']:
        R.seed(sum(map(ord, k))); globals()[k]()
