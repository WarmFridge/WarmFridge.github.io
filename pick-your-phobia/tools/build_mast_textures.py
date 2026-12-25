#!/usr/bin/env python3
"""Paints the surfaces in "Warning Light", and the countryside under it.

Usage: python3 tools/build_mast_textures.py [mast zinc cable strap canvas walkie site land cloud]
"""
import json, sys
import numpy as np
from scipy.spatial import cKDTree
import build_morgue_textures as B
from build_morgue_textures import *

def mast():
    """1 m of painted steel tube, tileable. White here, the game tints every other band red. Rust where the paint has gone."""
    B.R = np.random.RandomState(81); h = w = 512; a, b, f = fbm(h, w, 6, 6, 6), fbm(h, w, 16, 22, 5), fbm(h, w, 80, 80, 3); y, x = np.mgrid[0:h, 0:w].astype(float)
    chip = step(.60, .65, a * .55 + b * .45); run = gaussian_filter(np.roll(chip, 14, 0), (18, 1.2)) * (1 - chip)
    c = col(.80, .79, .75) * (.80 + .24 * f)[..., None]; c = mix(c, col(.55, .52, .45), step(.45, .8, b) * .45); c = mix(c, col(.46, .27, .14), cl(run * 1.3) * .7)
    c = mix(c, mix(col(.235, .120, .060), col(.40, .39, .37), step(.5, .7, f)), chip); save('mast', c, (1 - chip) * 3.5 + f * 1.2 + b * chip * 4, cl(.50 + .32 * chip), chip * .35, None, .6)

def zinc():
    """1 m of galvanised steel: spangles, scuffs, white rust."""
    B.R = np.random.RandomState(82); h = w = 512; g = B.R.rand(900, 2) * w; t = cKDTree(g, boxsize=w); y, x = np.mgrid[0:h, 0:w].astype(float); _, i = t.query(np.stack([x, y], -1)); sp = B.R.rand(900)[i]
    a, f, s = fbm(h, w, 6, 6, 5), fbm(h, w, 90, 90, 3), scratches(h, w, 160, 20, 160)
    c = col(.47, .49, .50) * (.72 + .22 * sp + .18 * f)[..., None]; c = mix(c, col(.66, .66, .63), step(.55, .85, a) * .55); c = mix(c, col(.30, .20, .13), step(.74, .92, fbm(h, w, 9, 9, 6)) * .6); c = mix(c, col(.70, .71, .71), cl(s) * .5)
    save('zinc', c, sp * .8 + f * 1.2 - s * 2, cl(.42 + .14 * sp + .25 * step(.55, .85, a) - .12 * s), .75, None, .5)

def cable():
    """Wire rope: u goes round it, v along it. Six strands of small wires."""
    B.R = np.random.RandomState(83); h = w = 256; y, x = np.mgrid[0:h, 0:w].astype(float); p = (x / w * 6 + y / h * 3) % 1; r = np.sqrt(cl(1 - ((p - .5) * 2) ** 2)); q = np.abs(np.sin((p * 4 - y / h * 9) * np.pi)) ** .6; f = fbm(h, w, 30, 30, 3)
    c = col(.40, .40, .39) * (.22 + .55 * r + .30 * q * r + .2 * f)[..., None]; c = mix(c, col(.22, .13, .07), step(.55, .8, fbm(h, w, 5, 5, 5)) * .6); save('cable', c, r * 10 + q * 5, cl(.55 - .15 * q), .6, cl(.25 + .75 * r), .5)

def strap():
    """Webbing, 45 mm wide by 180 mm, tileable along v. The stitching is drawn by the game, because it comes undone."""
    B.R = np.random.RandomState(84); H, W = 512, 128; y, x = np.mgrid[0:H, 0:W].astype(float); u = x / W; k = 11
    ch = np.abs(((u * k + (np.floor(y / H * 64) % 2) * .5) % 1) - .5) * 2; pick = np.abs(((y / H * 64) % 1) - .5) * 2; th = cl(1.1 - ch * .9) * (.55 + .45 * (1 - pick)); f, a = fbm(H, W, 90, 30, 3), fbm(H, W, 7, 2, 5)
    c = col(.80, .47, .06) * (.45 + .62 * th + .16 * f)[..., None]; e = step(.10, .05, np.minimum(u, 1 - u)); c = mix(c, col(.10, .10, .10) * (.5 + .7 * th)[..., None], e * .95); c = mix(c, col(.20, .16, .10), step(.50, .85, a) * .55); save('strap', c, th * 8 + f, cl(.85 + .1 * f), 0, cl(.5 + .5 * th), .5)

def canvas():
    B.R = np.random.RandomState(85); h = w = 256; y, x = np.mgrid[0:h, 0:w].astype(float); t = (np.sin(x / w * 2 * np.pi * 64) * np.sin(y / h * 2 * np.pi * 64)); a, f = fbm(h, w, 4, 4, 6), fbm(h, w, 60, 60, 3)
    c = col(.215, .225, .150) * (.75 + .2 * t + .3 * f)[..., None]; c = mix(c, col(.30, .29, .22), step(.3, .95, a) * .45); c = mix(c, col(.10, .095, .07), step(.5, 1., fbm(h, w, 7, 7, 5)) * .5); save('canvas', c, t * 2 + f * 2, .92, 0, None, .5)

def walkie():
    """Front of the site radio. 256 x 512."""
    B.R = np.random.RandomState(86); W, H = 256, 512; im = Image.new('RGB', (W, H), (34, 34, 31)); d = ImageDraw.Draw(im); fnt = lambda s: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', s)
    d.rounded_rectangle([26, 26, W - 26, 112], 10, fill=(10, 11, 10)); d.rounded_rectangle([38, 38, W - 38, 100], 4, fill=(112, 140, 88)); d.text((48, 40), '04', font=fnt(48), fill=(20, 30, 14)); d.text((128, 42), 'WINCH', font=fnt(20), fill=(26, 38, 18)); d.text((128, 70), 'TX OK', font=fnt(20), fill=(26, 38, 18))
    for r in range(9): d.rounded_rectangle([40, 150 + r * 26, W - 40, 162 + r * 26], 6, fill=(8, 8, 8))
    d.rounded_rectangle([60, 410, W - 60, 452], 8, fill=(196, 120, 20)); d.text((78, 414), 'MAST 1', font=fnt(26), fill=(20, 16, 8)); a = np.asarray(im, float) / 255; f, s = fbm(H, W, 80, 40, 3), scratches(H, W, 60, 10, 80, None, 1, .5)
    c = mix(a * (.85 + .25 * f)[..., None], col(.42, .41, .38), cl(s) * .4); save('walkie', c, gaussian_filter(a.mean(-1), 1) * 8 + f * .5, cl(.55 + .2 * f), 0, None, .4)

# ---------------------------------------------------------------- the ground. x to the right, z down the picture. The sun is behind you and to the left.
SHADE = np.array([.46, -.89])
def cast(m, reach):
    """The long shadow of everything in mask m."""
    o = np.zeros_like(m); y, x = np.mgrid[0:m.shape[0], 0:m.shape[1]].astype(float)
    for k in range(1, reach + 1): o = np.maximum(o, np.roll(m, (int(round(SHADE[1] * k)), int(round(SHADE[0] * k))), (0, 1)) * (1 - (k / reach) ** 2 * .6))
    return o
def land():
    """3 km square of fields, tileable, 1.46 m to the pixel. Alpha is where lights come on at night. Also writes tools/land.json: where the trees stand."""
    B.R = r = np.random.RandomState(88); n = 2048; y, x = np.mgrid[0:n, 0:n].astype(float); g = 22
    wx, wy = fbm(n, n, 5, 5, 4) - .5, fbm(n, n, 6, 6, 4) - .5; px, py = (x + 150 * wx) % n, (y + 150 * wy) % n
    cell = np.zeros((n, n), int); edge = np.full((n, n), 99.); count = [0]                                       # cut the square in two, again and again
    def cut(x0, y0, x1, y1, m):
        w, h = x1 - x0, y1 - y0
        if min(w, h) < 95 or (w * h < 26000 and r.rand() < .6) or w * h < 12000:
            cell[m] = count[0]; count[0] += 1; edge[m] = np.minimum.reduce([px[m] - x0, x1 - px[m], py[m] - y0, y1 - py[m]]); return
        q = r.uniform(.34, .66)
        if w > h * r.uniform(.75, 1.3): c0 = x0 + w * q; cut(x0, y0, c0, y1, m & (px < c0)); cut(c0, y0, x1, y1, m & (px >= c0))
        else: c0 = y0 + h * q; cut(x0, y0, x1, c0, m & (py < c0)); cut(x0, c0, x1, y1, m & (py >= c0))
    cut(0, 0, n, n, np.ones((n, n), bool))
    N = count[0]; kind = r.choice(6, N, p=[.36, .20, .15, .12, .09, .08]); an = r.rand(N) * np.pi; per = r.choice([5.5, 7, 9], N); tone = .84 + .32 * r.rand(N)
    P = np.array([[.200, .245, .105], [.500, .420, .225], [.315, .310, .155], [.250, .185, .130], [.265, .305, .140], [.080, .115, .060]]); A = np.array([.05, .10, .09, .16, .06, 0]); u = (x * np.cos(an[cell]) + y * np.sin(an[cell])) / per[cell]
    f, m, big = fbm(n, n, 500, 500, 2), fbm(n, n, 60, 60, 4), fbm(n, n, 9, 9, 5)
    c = P[kind[cell]] * (tone[cell] * (.78 + .22 * f + .22 * m) * (1 + A[kind[cell]] * np.sign(np.sin(u * 2 * np.pi)) * (.5 + .5 * m)))[..., None]; c = mix(c, c * col(1.25, 1.12, .8), step(.5, .8, big) * .5)
    wood = (kind[cell] == 5) * step(3, 9, edge); c = mix(c, col(.080, .115, .050) * (.5 + 1.2 * fbm(n, n, 420, 420, 2))[..., None], wood)
    gap = step(.30, .36, fbm(n, n, 40, 40, 3)); hedge = step(2.4, 1.0, edge + 1.2 * (f - .5)) * gap
    # lanes: one passes close by, one further off; and the track up to the mast
    road = np.zeros((n, n)); cy = lambda q, a, b, k: a + b * np.sin(q / n * 2 * np.pi * k + 1) + 14 * np.sin(q / n * 2 * np.pi * 3 * k + 2)
    road = np.maximum(road, step(2.6, 1.5, np.abs(y - cy(x, 1190, 60, 1)))); road = np.maximum(road, step(2.2, 1.2, np.abs(x - cy(y, 640, 90, 1)))); road = np.maximum(road, step(2.2, 1.2, np.abs(y - cy(x, 420, 120, 1))))
    t = cl((y - 1036) / 130); trk = np.abs(x - (1010 - 30 * np.sin(t * 2.4))); track = step(2.0, 1.0, trk) * (y > 1030) * (y < cy(x, 1190, 60, 1)); hedge *= (1 - gaussian_filter(np.maximum(road, track), 2) * 3).clip(0, 1); yard = step(46, 40, np.hypot(x - 1024, y - 1024)); hedge *= 1 - yard; wood *= 1 - yard
    c = mix(c, col(.080, .110, .048) * (.6 + .9 * f)[..., None], hedge); c = mix(c, col(.415, .400, .370) * (.8 + .3 * f)[..., None], road); c = mix(c, col(.40, .345, .245), track * .8)
    # trees: along hedges, and all through the woods
    trees = []; cand = np.argwhere((hedge > .6) & (r.rand(n, n) < .012)); trees += [(b, a, 3.4 + 3.2 * r.rand()) for a, b in cand]; cand = np.argwhere((wood > .7) & (r.rand(n, n) < .030)); trees += [(b, a, 3.2 + 2.6 * r.rand()) for a, b in cand]
    im = Image.new('L', (n, n)); d = ImageDraw.Draw(im)
    for a, b, q in trees: q /= 1.46; d.ellipse([a - q, b - q, a + q, b + q], fill=255)
    tm = np.asarray(im, float) / 255; c = mix(c, col(.075, .105, .045) * (.55 + f)[..., None], tm)
    # houses: a village on the far lane, a farm or two, all lit later
    town = np.zeros((n, n)); lights = np.zeros((n, n))
    for (a, b, k, sp) in ((700, 560, 46, 74), (1420, 1160, 8, 26), (1750, 300, 20, 48), (240, 1500, 16, 44), (1180, 1700, 12, 40), (380, 260, 14, 44)):
        for _ in range(k): u0, v0 = a + r.randn() * sp, b + r.randn() * sp * .6; town[int(v0) % n, int(u0) % n] = 1; lights[int(v0) % n, int(u0) % n] = 1
    ht = gaussian_filter(town, 1.5, mode='wrap'); ht = step(.02, .05, ht); c = mix(c, col(.34, .22, .17), ht * .8); lights = np.maximum(lights, road * (r.rand(n, n) < .004)); L = gaussian_filter(lights, 1.1, mode='wrap'); L = cl(L / L.max() * 1.6)
    sh = np.maximum.reduce([cast(hedge, 8), cast(np.maximum(tm, wood), 22), cast(ht, 12)]) * (1 - np.maximum(tm, hedge * .6)); sh = gaussian_filter(sh, .7, mode='wrap'); c = c * (1 - .52 * sh)[..., None] * (1 - sh * .25)[..., None] ** np.array([1.3, 1.0, .55]); lit = np.maximum(tm, hedge); c = c * (1 + .35 * lit * step(.4, .6, f))[..., None]
    out = np.dstack([cl(c * 1.12), L]); Image.fromarray(np.round(out * 255).astype(np.uint8), 'RGBA').save(os.path.join(ART, 'land_a.png'), optimize=True)
    K = 3000 / n; near = [(round((a - 1024) * K, 1), round((b - 1024) * K, 1), round(q, 1)) for a, b, q in trees if np.hypot(a - 1024, b - 1024) * K < 620]; r.shuffle(near); hs = np.argwhere(town > 0); houses = [(round((b - 1024) * K, 1), round((a - 1024) * K, 1)) for a, b in hs]
    json.dump({'trees': near[:900], 'houses': houses}, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'land.json'), 'w')); print('land', len(trees), 'trees,', len(near), 'close by,', len(houses), 'houses')

def site():
    """The compound at the foot of the mast, 96 m square. Alpha fades it into the fields."""
    B.R = r = np.random.RandomState(89); n = 2048; K = 96 / n; y, x = np.mgrid[0:n, 0:n].astype(float); X, Z = (x - n / 2) * K, (y - n / 2) * K; f, g, m, big = fbm(n, n, 900, 900, 2), fbm(n, n, 260, 260, 3), fbm(n, n, 60, 60, 4), fbm(n, n, 10, 10, 5)
    c = mix(col(.205, .245, .105), col(.285, .300, .140), step(.1, .9, m)) * (.45 + .75 * f + .30 * g)[..., None]; c = mix(c, col(.42, .39, .22) * (.6 + .6 * f)[..., None], step(.45, .95, big * .6 + m * .4) * .55)
    ex = Z - 12; tx = -6 - 6 * np.sin(cl(ex / 40) * 2.4); rut = np.minimum(np.abs(X - tx - .85), np.abs(X - tx + .85)); trk = step(.55, .20, rut + .35 * (m - .5)) * (Z > 2); yard = step(1.0, -.6, np.maximum(np.abs(X + 4) - 8.5, np.abs(Z - 6) - 6) + 2.4 * (m - .5)); mud = np.maximum(trk, yard)
    grav = col(.40, .375, .325) * (.45 + .95 * f)[..., None]; c = mix(c, grav, mud * step(.25, .5, g + .3)); pud = step(.70, .76, big) * mud; c = mix(c, col(.13, .125, .11), pud * .8)
    con = step(.05, -.05, np.maximum(np.abs(X - 1.0) - 3.6, np.abs(Z) - 2.6)); st = fbm(n, n, 40, 40, 5); q = col(.50, .49, .455) * (.72 + .30 * g + .12 * f)[..., None]; q = mix(q, col(.27, .26, .22), step(.5, .8, st) * .6); q = mix(q, col(.36, .20, .11), step(.60, .85, st) * step(1.6, .4, np.abs(np.hypot(X - 1.9, Z) - 1.0)) * .8); joint = step(.05, .02, np.minimum(np.abs(X - 1), np.abs(np.abs(Z) - 1.3) + 0)); q = q * (1 - .5 * joint)[..., None]; c = mix(c, q, con)
    al = step(46, 30, np.hypot(X, Z) + 9 * (big - .5)); out = np.dstack([cl(c * 1.12), al]); Image.fromarray(np.round(out * 255).astype(np.uint8), 'RGBA').save(os.path.join(ART, 'site_a.png'), optimize=True); print('site')

def cloud():
    """Cloud shapes, tileable: red is the big shapes, green the ragged edges, blue fine grain for the ground up close."""
    B.R = np.random.RandomState(90); n = 512; a, b, c = fbm(n, n, 4, 4, 7), fbm(n, n, 9, 9, 6), fbm(n, n, 64, 64, 4); r = lambda x: (x - x.min()) / np.ptp(x); Image.fromarray(np.round(np.dstack([r(a), r(np.abs(b - .5)), r(c)]) * 255).astype(np.uint8)).save(os.path.join(ART, 'cloud.png'), optimize=True); print('cloud')

if __name__ == '__main__':
    for k in sys.argv[1:] or ['mast', 'zinc', 'cable', 'strap', 'canvas', 'walkie', 'site', 'land', 'cloud']: globals()[k]()
