#!/usr/bin/env python3
"""Paints the surfaces in "Warning Light", and the countryside under it.

Usage: python3 tools/build_mast_textures.py [mast zinc cable strap canvas walkie land site ground cloud]
"""
import json, sys
import numpy as np
from scipy.spatial import cKDTree
from scipy.ndimage import map_coordinates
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

def walkie(name='walkie', no='04', what='WINCH', whose='MAST 1'):
    """Front of the site radio. 256 x 512."""
    B.R = np.random.RandomState(86); W, H = 256, 512; im = Image.new('RGB', (W, H), (34, 34, 31)); d = ImageDraw.Draw(im); fnt = lambda s: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', s)
    d.rounded_rectangle([26, 26, W - 26, 112], 10, fill=(10, 11, 10)); d.rounded_rectangle([38, 38, W - 38, 100], 4, fill=(112, 140, 88)); d.text((48, 40), no, font=fnt(48), fill=(20, 30, 14)); d.text((128, 42), what, font=fnt(20), fill=(26, 38, 18)); d.text((128, 70), 'TX OK', font=fnt(20), fill=(26, 38, 18))
    for r in range(9): d.rounded_rectangle([40, 150 + r * 26, W - 40, 162 + r * 26], 6, fill=(8, 8, 8))
    d.rounded_rectangle([60, 410, W - 60, 452], 8, fill=(196, 120, 20)); d.text((78, 414), whose, font=fnt(26), fill=(20, 16, 8)); a = np.asarray(im, float) / 255; f, s = fbm(H, W, 80, 40, 3), scratches(H, W, 60, 10, 80, None, 1, .5)
    c = mix(a * (.85 + .25 * f)[..., None], col(.42, .41, .38), cl(s) * .4)
    if name != 'walkie': Image.fromarray((cl(c) * 255).astype(np.uint8)).save(os.path.join(ART, name + '_a.png')); return
    save('walkie', c, gaussian_filter(a.mean(-1), 1) * 8 + f * .5, cl(.55 + .2 * f), 0, None, .4)

# ---------------------------------------------------------------- the ground. x to the right, z down the picture. The sun is behind you and to the left.
SHADE = np.array([.46, -.89])
def walkie_farm(): walkie('walkie_farm', '02', 'YARD', 'HOUSE')

def cast(m, reach):
    """The long shadow of everything in mask m."""
    o = np.zeros_like(m); y, x = np.mgrid[0:m.shape[0], 0:m.shape[1]].astype(float)
    for k in range(1, reach + 1): o = np.maximum(o, np.roll(m, (int(round(SHADE[1] * k)), int(round(SHADE[0] * k))), (0, 1)) * (1 - (k / reach) ** 2 * .6))
    return o
def track_x(z):
    """The middle of the track, in metres from the foot of the mast: from the yard, out through the gate, down to the lane."""
    z = np.asarray(z, float); return -3.4 - 2.6 * step(19, 11, z) - 40 * np.sin(cl((z - 21) / 190) * 2.4) * step(21, 30, z)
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
    trk = np.abs(x - 1024 - track_x((y - 1024) * 3000 / n) * n / 3000); track = step(2.0, 1.0, trk) * (y > 1030) * (y < cy(x, 1190, 60, 1)); hedge *= (1 - gaussian_filter(np.maximum(road, track), 2) * 3).clip(0, 1); yard = step(46, 40, np.hypot(x - 1024, y - 1024)); hedge *= 1 - yard; wood *= 1 - yard
    c = mix(c, col(.080, .110, .048) * (.6 + .9 * f)[..., None], hedge); c = mix(c, col(.415, .400, .370) * (.8 + .3 * f)[..., None], road); c = mix(c, col(.40, .345, .245), track * .8)
    FX, FZ = 1024 - 62 / 1.4648, 1024 - 168 / 1.4648; worn = np.zeros((n, n))
    for b in ((.2, .9798), (-.9485, -.3167), (.7485, -.6631)):
        for q in (108., 196.): X_, Z_ = (x + .5 - n / 2) * 3000 / n - b[0] * q, (y + .5 - n / 2) * 3000 / n - b[1] * q; u_, v_ = X_ * b[0] + Z_ * b[1], X_ * b[1] - Z_ * b[0]; worn = np.maximum(worn, step(7.6, 4.6, np.hypot(u_, v_ * 1.25) + 3 * (m - .5)))
        X_, Z_ = (x + .5 - n / 2) * 3000 / n, (y + .5 - n / 2) * 3000 / n; u_, v_ = X_ * b[0] + Z_ * b[1], X_ * b[1] - Z_ * b[0] + 2.2 * np.sin((X_ * b[0] + Z_ * b[1]) * .05); worn = np.maximum(worn, .55 * step(1.7, .4, np.abs(v_)) * (u_ > 22) * (u_ < 194))
    c = mix(c, col(.315, .255, .175) * (.75 + .5 * f)[..., None], worn * .85); hedge *= 1 - step(.3, .6, worn); wood *= 1 - step(.3, .6, worn); t2 = cl((y - FZ) / 280); track = np.maximum(track, step(1.8, .9, np.abs(x - FX + 26 * np.sin(t2 * 3.0) - 10 * np.sin(t2 * 8))) * (y > FZ) * (y < cy(x, 1190, 60, 1)) * .8); c = mix(c, col(.40, .345, .245), track * .8); hedge *= (1 - gaussian_filter(track, 1.5) * 3).clip(0, 1); fy = step(1.15, .85, np.hypot((x - FX) / 24, (y - FZ) / 17) + .5 * (m - .5)); hedge *= 1 - fy; wood *= 1 - fy; c = mix(c, col(.37, .335, .27) * (.7 + .6 * f)[..., None], fy * .9)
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
    bush = np.argwhere((hedge > .55) & (np.hypot(x - 1024, y - 1024) * K < 330)); r.shuffle(bush); keep = []
    for a, b in bush:
        if all((a - p) ** 2 + (b - q) ** 2 > 5.2 for p, q in keep[-4000:]): keep.append((a, b))
    bushes = [(round((b - 1024 + r.uniform(-.3, .3)) * K, 1), round((a - 1024 + r.uniform(-.3, .3)) * K, 1), round(r.uniform(1.2, 2.3), 2)) for a, b in keep]; print(len(bushes), 'bushes')
    json.dump({'trees': near[:900], 'houses': houses, 'bushes': bushes}, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'land.json'), 'w')); print('land', len(trees), 'trees,', len(near), 'close by,', len(houses), 'houses')

MID, SPAN = (-3., 4.), 48.                                                                           # what the pictures of the site cover: its middle, and how many metres
def site():
    """The compound at the foot of the mast. site_a: colour, and how far it hides the fields (alpha). site_b: gravel (red), concrete (green), sun that gets there past the things that stand about (blue), puddles (alpha)."""
    import build_mast_props as Q
    B.R = r = np.random.RandomState(89); n = 1024; K = SPAN / n; y, x = np.mgrid[0:n, 0:n].astype(float); X, Z = (x + .5 - n / 2) * K + MID[0], (y + .5 - n / 2) * K + MID[1]; f, g, m, big = fbm(n, n, 450, 450, 2), fbm(n, n, 130, 130, 3), fbm(n, n, 30, 30, 4), fbm(n, n, 6, 6, 5)
    c = mix(col(.150, .185, .070), col(.265, .275, .115), step(.1, .9, m)) * (.62 + .55 * f + .25 * g)[..., None]; c = mix(c, col(.40, .36, .19) * (.6 + .6 * f)[..., None], step(.42, .95, big * .6 + m * .4) * .55); c = mix(c, col(.12, .165, .05), step(.62, .8, fbm(n, n, 11, 11, 4)) * .6)
    tx = track_x(Z); trk = step(1.75, 1.05, np.abs(X - tx) + .7 * (m - .5)) * step(8, 10, Z); rut = np.minimum(np.abs(X - tx - .78), np.abs(X - tx + .78)); ruts = step(.34, .10, rut + .22 * (m - .5)) * step(8, 11, Z)
    rect = lambda cx, cz, hx, hz: np.maximum(np.abs(X - cx) - hx, np.abs(Z - cz) - hz); yard = step(.9, -.5, np.minimum(rect(-5.2, 7.6, 3.9, 5.2), rect(-3.2, 4.9, 6.4, 2.4)) + 2.4 * (m - .5) + 1.2 * (big - .5)); path = step(.5, -.1, rect(2.2, 4.3, 2.2, 1.6) + 1.2 * (m - .5)); walk_ = np.maximum(yard, path); grav = np.maximum(walk_ * step(.12, .42, g + .25 * walk_), trk * (.55 + .45 * step(.3, .6, g)))
    stones = mix(col(.35, .325, .275), col(.46, .43, .37), g) * (.55 + .75 * f)[..., None]; c = mix(c, stones, grav); c = mix(c, col(.235, .185, .125) * (.6 + .7 * g)[..., None], np.maximum(ruts * .9, walk_ * step(.55, .78, big + .5 * (m - .5)) * .75))
    con = (rect(-.32, .55, 4.23, 3.30) < 0).astype(float); pud = step(.73, .77, fbm(n, n, 13, 13, 4) + .16 * ruts + .05 * walk_) * np.maximum(walk_, ruts) * (1 - con); c = mix(c, col(.13, .115, .09), pud * .8)
    # shadows and grime from everything that stands here
    tri = Q.near_things(('mesh', 'hole'), ('mast_hut', 'mast_car', 'mast_site')); s_ = Q.SUN
    def cast(n, k2, K, M_):
        im = Image.new('L', (n * k2, n * k2)); d = ImageDraw.Draw(im); foot_ = Image.new('L', (n, n)); e = ImageDraw.Draw(foot_); pix = lambda P, k_: [((a - M_[0]) / K * k_ + n * k_ / 2, (b - M_[1]) / K * k_ + n * k_ / 2) for a, b in P]
        for t in tri:
            w = np.c_[t[:, 0] - s_[0] / s_[1] * t[:, 1], t[:, 2] - s_[2] / s_[1] * t[:, 1]]; d.polygon(pix(w, k2), fill=255)
            if t[:, 1].min() < .35: e.polygon(pix(t[:, [0, 2]], 1), fill=255)
        a, b = np.asarray(im, float).reshape(n, k2, n, k2).mean((1, 3)) / 255, np.asarray(foot_, float) / 255; return gaussian_filter(a, .7 * (1 if K > .02 else 1.6)), np.maximum(gaussian_filter(b, .165 / K) * 1.1, gaussian_filter(b, .42 / K) * .9)
    sh, ao = cast(n, 2, K, MID); pc, pw, pa = pad(c, grav * (1 - con), pud, X, Z, K, cast(1024, 2, PAD[1] / 1024, PAD[0])); c = c * (1 - .62 * cl(ao))[..., None]
    # and from further off the slab is the same picture, only smaller
    xs, zs = ((X - PAD[0][0]) / PAD[1] + .5) * 1024 - .5, ((Z - PAD[0][1]) / PAD[1] + .5) * 1024 - .5; low = lambda a: map_coordinates(gaussian_filter(a, 2.2), [zs, xs], order=1, mode='constant'); k_ = low(pa); c = c * (1 - k_)[..., None] + np.stack([low(pc[..., i] * pa) for i in range(3)], -1)
    al = step(23.5, 17.5, np.maximum(np.abs(X - MID[0]), np.abs(Z - MID[1])) + 5 * (big - .5)); al = np.maximum(al, trk * step(23.8, 23., Z - MID[1])); save = lambda a, k_: Image.fromarray(np.round(cl(a) * 255).astype(np.uint8), 'RGBA').save(os.path.join(ART, k_), optimize=True)
    save(np.dstack([c * 1.10, al]), 'site_a.png'); save(np.dstack([cl(np.maximum(grav, ruts * .5)) * (1 - con), con, 1 - sh, pud]), 'site_b.png'); save(np.dstack([pc * 1.10, pa]), 'pad_a.png'); save(pw.reshape(512, 2, 512, 2, 4).mean((1, 3)), 'pad_b.png'); print('site')
PAD = ((-.32, .55), 10.24)                                                                                # the picture of the slab: its middle and its size
JOINTS = (-1.71, 1.01)
def pad(site_c, grav, pud, SX, SZ, K, shade):
    """The slab under the mast and what lies round it. Three bays cast one after the other, brushed, cracked, stained, mossy at the joints, spattered with the mast's own paint."""
    import build_mast_props as Q
    r = np.random.RandomState(47); B.R = r; n = 1024; px = PAD[1] / n; y, x = np.mgrid[0:n, 0:n].astype(float); X, Z = (x + .5 - n / 2) * px + PAD[0][0], (y + .5 - n / 2) * px + PAD[0][1]; F = lambda a, b, o=3: fbm(n, n, a, b, o); fine, g, m, big, big2 = F(500, 500, 2), F(110, 110), F(26, 26, 4), F(6, 6, 5), F(9, 9, 5)
    at_ = [(Z - SZ[0, 0]) / K, (X - SX[0, 0]) / K]; up = lambda a: map_coordinates(a, at_, order=1, mode='nearest'); c = np.stack([up(gaussian_filter(site_c[..., i], .8)) for i in range(3)], -1) * (.70 + .34 * fine + .26 * g)[..., None]; gr = up(grav); gr = cl(gr + .5 * (g - .5) * (gr > .05)); SL = np.maximum(np.abs(X + .32) - 4.23, np.abs(Z - .55) - 3.30); con = step(.008, -.008, SL)
    bay = (X > JOINTS[0]).astype(int) + (X > JOINTS[1]); tone = np.array([.96, 1.05, .90])[bay]; shift = np.array([0, .2, .37])[bay]; q = np.stack([.505 + 0 * X, .480 - .008 * shift, .425 - .03 * shift], -1) * (tone * (.80 + .26 * big + .14 * (m - .5) + .07 * (fine - .5) + .10 * (F(7, 620) - .5)))[..., None]
    edge = np.minimum(-SL, np.min([np.abs(X - j) for j in JOINTS], 0)); q *= (1 - .20 * step(.012, .0, np.abs(edge - .055)) + .05 * step(.055, .03, edge))[..., None]                   # the trowelled margin of every bay
    for a, lv, w in ((big2, .60, .010), (F(7, 7, 5), .57, .008), (F(12, 12, 4), .66, .010)): q = mix(q, q * V3(.80, .77, .72), step(lv - .02, lv + .07, a) * .50); q = mix(q, q * V3(.62, .57, .50), np.exp(-((a - lv) / w) ** 2) * .30 * step(.35, .7, g + .3 * (m - .5)))                                  # old puddles, and the tide marks they left
    damp = step(.42, .02, edge + .35 * (m - .5)) * step(.36, .62, big2 + .25 * (m - .5)); q = mix(q, V3(.175, .185, .125) * (.7 + .6 * g)[..., None], damp * .72); q = mix(q, V3(.30, .33, .13) * (.6 + .8 * fine)[..., None], damp * step(.60, .74, g + .3 * (m - .5)) * .7)
    for i, l in enumerate(Q.LEGS):                                                                       # rust that ran off the feet, and paint that dripped from the mast
        dx, dz = X - l[0], Z - l[2]; an = np.arctan2(dz, dx); d = np.hypot(dx, dz); run = step(.95, .20, d * (1.35 + .55 * np.sin(an * 3 + i * 2) + .7 * (F(30, 30) - .5))); q = mix(q, V3(.27, .165, .095) * (.75 + .5 * g)[..., None], run * step(.30, .75, m + .2 * g) * .55)
    im = Image.new('RGBA', (n * 2, n * 2)); d = ImageDraw.Draw(im); P = lambda a, b: ((a - PAD[0][0]) / px * 2 + n, (b - PAD[0][1]) / px * 2 + n); blot = lambda a, b, s_, f, e=1.: d.ellipse([*P(a - s_ * e, b - s_), *P(a + s_ * e, b + s_)], fill=f)
    for _ in range(420): l = Q.LEGS[r.randint(3)]; a = r.uniform(0, 6.283); e = abs(r.normal(0, .75)); blot(l[0] + e * np.cos(a), l[2] + e * np.sin(a), r.uniform(.003, .011) * (1 if r.rand() < .93 else 2.2), ((214, 210, 198), (150, 34, 22))[r.randint(2)] + (r.randint(120, 235),))
    for _ in range(46): blot(2.1 + r.normal(0, .45), 3.1 + r.normal(0, .35), r.uniform(.006, .045) * (1 if r.rand() < .8 else 1.8), (26, 23, 19, r.randint(110, 215)), r.uniform(.8, 1.2))                      # oil from the winch
    crack = Image.new('L', (n * 2, n * 2)); e = ImageDraw.Draw(crack)
    def split(a, b, an, L, w):
        p = [(a, b)]
        while L > 0: h = r.uniform(.03, .09); an += r.normal(0, .30); a += h * np.cos(an); b += h * np.sin(an); L -= h; p.append((a, b)); r.rand() < .035 and w > 1 and split(a, b, an + r.choice((-1, 1)) * r.uniform(.5, 1.1), L * .5, w - 1)
        e.line([P(*q_) for q_ in p], fill=255, width=w)
    split(-4.55, 1.2, -.15, 3.0, 4); split(1.01, -1.3, .25, 2.4, 3); split(3.9, 1.9, 2.75, 2.1, 3); split(-.6, .95, 1.75, 2.6, 3); split(-3.2, -2.75, 1.2, 1.6, 3)
    ck = np.asarray(crack.resize((n, n), Image.LANCZOS), float) / 255; ink = np.asarray(im.resize((n, n), Image.LANCZOS), float) / 255
    fix = np.maximum(np.abs(X - 2.75) - .52, np.abs(Z + 1.35) - .37); q = mix(q, V3(.40, .395, .385) * (.86 + .16 * F(5, 60) + .10 * m)[..., None], step(.008, -.008, fix) * .92); q *= (1 - .5 * step(.016, .004, np.abs(fix)))[..., None]                   # a hole that was filled later
    rect_ = np.abs(np.maximum(np.abs(X + 1.62) - .98, np.abs(Z) - 1.32)); line = step(.045, .037, rect_) * (X < -.70); q = mix(q, V3(.60, .43, .075) * (.75 + .4 * g)[..., None], line * step(.40, .60, F(60, 60) * .6 + big2 * .55 + .10 * fine) * .80)                      # keep off: this is where the lift lands
    mud = step(1.25, .0, 3.85 - Z + 1.3 * (m - .5) + .7 * (big - .5)) * step(.35, .6, m) * step(3.4, 2., np.abs(X - .3)); q = mix(q, V3(.33, .265, .185) * (.65 + .6 * g)[..., None], mud * .6); q = mix(q, ink[..., :3], ink[..., 3] * .85)
    q = mix(q, V3(.085, .080, .062), gaussian_filter(ck, .5) * .9); q = mix(q, V3(.17, .20, .075), step(.05, .35, gaussian_filter(ck, 1.6)) * step(.56, .68, m) * .85)
    for j in JOINTS: tar = step(.020, .012, np.abs(X - j + .006 * (F(60, 60) - .5))); q = mix(q, V3(.055, .054, .050) * (.8 + .7 * g)[..., None], tar); q = mix(q, V3(.16, .20, .065) * (.6 + .8 * fine)[..., None], step(.05, .01, np.abs(X - j) + .05 * (g - .5)) * step(.56, .70, F(16, 16)) * .9)
    c = mix(c, q, con); over = step(.09, .0, np.abs(SL) + .16 * (F(34, 34) - .5) + .05 * (g - .5)) * step(.7, .2, gr); c = mix(c, V3(.120, .150, .052) * (.55 + .9 * fine)[..., None], over); con = con * (1 - over)
    lf = Image.new('RGBA', (n * 2, n * 2)); d = ImageDraw.Draw(lf)
    for _ in range(150):                                                                                 # leaves that blew in and stuck
        a, b = (r.uniform(-4.6, 3.95), r.uniform(-2.8, 3.9)) if r.rand() < .5 else (r.choice((-4.45, 3.78, JOINTS[0], JOINTS[1])) + r.normal(0, .09), r.uniform(-2.7, 3.8)); t = r.uniform(0, 6.283); L = r.uniform(.018, .036); w = L * r.uniform(.3, .5); u, v = np.array([np.cos(t), np.sin(t)]), np.array([-np.sin(t), np.cos(t)]); o = np.array([a, b]); pts = [o + u * L * np.cos(k) + v * w * np.sin(k) * (1 - .35 * np.cos(k)) for k in np.linspace(0, 6.2, 12)]; f = tuple(int(i_ * r.uniform(.7, 1.2)) for i_ in ((112, 74, 30), (92, 52, 24), (128, 98, 40), (70, 48, 28))[r.randint(4)])
        d.polygon([P(*(p + .006)) for p in pts], fill=(20, 18, 14, 120)); d.polygon([P(*p) for p in pts], fill=f + (245,)); d.line([P(*(o - u * L * 1.35)), P(*(o + u * L * .9))], fill=tuple(int(i_ * .6) for i_ in f) + (255,), width=1)
    lf = np.asarray(lf.resize((n, n), Image.LANCZOS), float) / 255; c = mix(c, lf[..., :3], lf[..., 3]); c = c * (1 - .62 * cl(shade[1]))[..., None]
    rim = np.maximum(np.abs(X - PAD[0][0]), np.abs(Z - PAD[0][1])); al = step(5.05, 4.55, rim + .5 * (m - .5)); return c, np.dstack([gr * (1 - con), con, 1 - shade[0], np.maximum(up(pud) * (1 - con), con * step(.60, .70, big2) * .9)]), al
V3 = lambda *a: np.array(a, float)
def ground():
    """What the ground is made of up close, 1.6 m square and tileable: how high it is in gravel (red), grass (green) and concrete (blue); alpha is how dry a blade is."""
    r = np.random.RandomState(92); B.R = r; n = 1024; y, x = np.mgrid[0:n, 0:n].astype(float); grav = .10 + .16 * fbm(n, n, 180, 180, 3)
    for size, count in ((6.4, 5200), (12., 2300), (21., 420)):                                            # loose stones lying over each other, each a lump with its own shade
        for _ in range(count):
            a, b = r.rand(2) * n; s = size * r.uniform(.7, 1.3); e = r.uniform(.55, .95); q = r.uniform(0, 3.1416); w = int(s * 1.5) + 2; ii, jj = np.arange(int(b) - w, int(b) + w + 1), np.arange(int(a) - w, int(a) + w + 1); Y, X = np.meshgrid(ii - b, jj - a, indexing='ij'); u, v = X * np.cos(q) + Y * np.sin(q), (Y * np.cos(q) - X * np.sin(q)) / e; an = np.arctan2(v, u); d = np.hypot(u, v) / (s * (1 + .13 * np.sin(an * 3 + q * 7) + .09 * np.sin(an * 5 + q * 3))); m = d < 1; t = r.uniform(.42, 1.); h = t * (1 - .75 * d ** 3.2); g = np.ix_(ii % n, jj % n); z = grav[g]; z[m] = h[m]; z[(d >= 1) & (d < 1.22)] *= .62; grav[g] = z
    # grass: every tuft leans its own way, and the last blades to be drawn lie on top. alpha: which blades are dry
    N = n * 2; im = Image.new('L', (N, N), 34); hue = Image.new('L', (N, N), 90); d, e = ImageDraw.Draw(im), ImageDraw.Draw(hue); T_ = [(r.rand() * N, r.rand() * N, r.uniform(0, 6.283), r.uniform(0, 1)) for _ in range(900)]
    for lay in range(4):
        for a, b, lean, dry in T_:
            for _ in range(7):
                t = lean + r.normal(0, 1.1); L = r.uniform(45, 135); o = r.uniform(-18, 18, 2); bend = r.uniform(-.6, .6); k = int(np.clip((52 + 44 * lay) * r.uniform(.70, 1.30), 0, 255)); h_ = int(np.clip(255 * (dry ** 2 * .75 + (r.rand() < .10) * .5 + r.uniform(-.1, .1)), 0, 255)); pts = [np.array([a, b]) + o + L * s_ * np.array([np.cos(t + bend * s_), np.sin(t + bend * s_)]) for s_ in (0, .35, .7, 1.)]; w = r.randint(4, 8)
                for ox in (-N, 0, N):
                    for oy in (-N, 0, N):
                        if not (-140 < a + ox < N + 140 and -140 < b + oy < N + 140): continue
                        for i_ in range(3): seg = [(pts[i_][0] + ox, pts[i_][1] + oy), (pts[i_ + 1][0] + ox, pts[i_ + 1][1] + oy)]; d.line(seg, fill=int(k * (.62 + .19 * i_)), width=max(w - 2 * i_, 2)); e.line(seg, fill=h_, width=max(w - 2 * i_, 2))
    grass, dry_ = [np.asarray(q.resize((n, n), Image.LANCZOS), float) / 255 for q in (im, hue)]
    # concrete: the strokes of the broom, sand, a few pits and stones that show through
    con = .60 + .11 * (fbm(n, n, 14, 420, 3) - .5) + .10 * (fbm(n, n, 260, 260, 3) - .5) + .10 * (fbm(n, n, 12, 12, 4) - .5)
    for size, count, k in ((2.6, 230, -.34), (4.5, 60, -.30), (5.5, 90, .16)):
        for _ in range(count): a, b = r.rand(2) * n; s = size * r.uniform(.6, 1.4); w = int(s) + 2; ii, jj = np.arange(int(b) - w, int(b) + w + 1), np.arange(int(a) - w, int(a) + w + 1); Y, X = np.meshgrid(ii - b, jj - a, indexing='ij'); con[np.ix_(ii % n, jj % n)] += k * r.uniform(.5, 1) * step(1., .7, np.hypot(X, Y * r.uniform(.8, 1.3)) / s)
    soil = dry_
    Image.fromarray(np.round(cl(np.dstack([grav, grass, con, soil])) * 255).astype(np.uint8), 'RGBA').save(os.path.join(ART, 'ground_h.png'), optimize=True); print('ground')

def cloud():
    """Cloud shapes, tileable: red is the big shapes, green the ragged edges, blue fine grain for the ground up close."""
    B.R = np.random.RandomState(90); n = 512; a, b, c = fbm(n, n, 4, 4, 7), fbm(n, n, 9, 9, 6), fbm(n, n, 64, 64, 4); r = lambda x: (x - x.min()) / np.ptp(x); Image.fromarray(np.round(np.dstack([r(a), r(np.abs(b - .5)), r(c)]) * 255).astype(np.uint8)).save(os.path.join(ART, 'cloud.png'), optimize=True); print('cloud')

if __name__ == '__main__':
    for k in sys.argv[1:] or ['mast', 'zinc', 'cable', 'strap', 'canvas', 'walkie', 'land', 'site', 'ground', 'cloud']: globals()[k]()
