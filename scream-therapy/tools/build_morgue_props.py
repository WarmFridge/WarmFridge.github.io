#!/usr/bin/env python3
"""The mortuary of "Cold Storage", in detail: python3 tools/build_morgue_props.py [skins cards lamp front drawer room (or room:morgue_things) shell]
Same frame as cold_storage.gd: y = 0 is the floor, the drawers are in the wall at z = -1.35, your feet point along +z, +x is your left. Put in place by the _build functions there.
skins: what walls, ceiling and floor are covered with. shell (last): the walls, ceiling and floor themselves, darker where things stand in the light."""
import os, sys
import numpy as np
from scipy.spatial import cKDTree
import hard
from hard import *
from hard import _grime, _o
from build_motel_props import quad, rrect, slab, coil, crumple, hinge, steel, china, plated, blob, load_tris, bowl
from build_reef import field
HERE = os.path.dirname(os.path.abspath(__file__)); TILE = 1.40; HIGH = 2.80; WZ = -1.35
X0, X1, Z0, Z1 = -2.1, 2.9, WZ, 4.0
# the grid the ceiling hangs in; the two tiles that are gone, the one with the fan in it, the one about to come down
GX = tuple(np.round(np.arange(X0 + .315, X1 - .2, .61), 4)); GZ = tuple(np.round(np.arange(Z0 + .24, Z1 - .15, .61), 4)); GONE = ((6, 6), (2, 7)); VENT = (7, 3); SAG = (3, 5)
LYING = [(x, y, z) for x in (-.15, 0, .15) for y in (1.0, 1.15, 1.3) for z in (-.9, -.2, .15)] + [(-.9, 1.6, 1.4), (.9, 1.6, 1.4), (0, 1.5, 3.0), (1.0, 1.5, -.6), (-1.0, 1.5, -.7)]

class Kit(hard.Kit):
    """There are hundreds of rivets in here and thousands of thin strips: these cost a third, and nobody lies close enough to miss the rest."""
    def bolt(s, at, n, r, mat, head='dome'):
        a = np.arange(6) / 6 * 2 * np.pi
        with s.at(hard.look(at, n)): s.loft([[V(r * c * np.cos(q), r * c * np.sin(q), z) for q in a] for c, z in (((1, -r * .1), (1, r * .6)) if head == 'hex' else ((1.02, -r * .1), (.70, r * .5)))], mat, (False, True), 40 if head == 'hex' else 75)
    def box(s, c, size, mat, b=.004, grain=None, m=None, taper=1.): return super().box(c, size, mat, 0 if min(size) < .0045 or b < .0011 else b, grain, m, taper)
def room_tris():
    """The room as something that keeps light and looks in. The ceiling is open where tiles are gone."""
    gx, gz = (X0, *GX, X1), (Z0, *GZ, Z1); t = quad((X0, 0, Z0), (X1, 0, Z0), (X1, 0, Z1), (X0, 0, Z1)) + quad((X0, 0, Z0), (X0, 0, Z1), (X0, HIGH, Z1), (X0, HIGH, Z0)) + quad((X1, 0, Z0), (X1, 0, Z1), (X1, HIGH, Z1), (X1, HIGH, Z0)) + quad((X0, 0, Z1), (X1, 0, Z1), (X1, HIGH, Z1), (X0, HIGH, Z1)) + quad((X0, 0, Z0), (X1, 0, Z0), (X1, HIGH, Z0), (X0, HIGH, Z0))
    for i in range(len(gx) - 1):
        for j in range(len(gz) - 1): y = HIGH + (.32 if (i, j) in GONE or (i, j) == VENT else .003); t += quad((gx[i], y, gz[j]), (gx[i + 1], y, gz[j]), (gx[i + 1], y, gz[j + 1]), (gx[i], y, gz[j + 1]))
    return np.array(t)

# ---------------------------------------------------------------- walls, ceiling, floor
def put_out(name, C, h, ro, metre, tall=None, strong=1.):
    """Colour, relief in metres and roughness of a surface that repeats sideways. metre: how many of its texels go into one."""
    from PIL import Image
    g = lambda a, ax: (np.roll(a, -1, ax) - np.roll(a, 1, ax)) * .5 * metre * strong
    N = np.stack([-g(h, 1), g(h, 0), np.ones_like(h)], -1); N[..., :2] = clamp(N[..., :2], -1.6, 1.6); N /= np.linalg.norm(N, axis=-1, keepdims=True); H = gaussian_filter(h, metre * .018, mode='wrap'); cav = clamp(1 + (h - H) * 150, .35, 1)
    for e, q in (('a', C), ('n', N * .5 + .5), ('r', np.stack([cav, ro, 0 * ro], -1))):
        im = Image.fromarray(np.round(clamp(q, 0, 1) * 255).astype(np.uint8)); im = im.resize((im.width // 2, im.height // 2), Image.BOX) if e == 'r' else im; im.save(os.path.join(HERE, '..', 'art', f'{name}_{e}.png'), optimize=True)
    print(name, C.shape, C.mean((0, 1)).round(3))
def lay(C, c, w): return C * (1 - w[..., None]) + np.asarray(c, float) * w[..., None]
def noisy(h, w, slope, seed, lo, hi, stretch=1.): return field(max(h, w), slope, seed, lo, hi, stretch)[:h, :w] if h != w else field(h, slope, seed, lo, hi, stretch)
def cells(h, w, metre, size, seed, wob=0., flat_=1.):
    """Broken pieces of about this size: which one each spot belongs to, how far it is from the crack, and a number of its own."""
    r = np.random.RandomState(seed); W_, H_ = w / metre, h / metre; n = int(W_ * H_ / size ** 2); p = r.rand(n, 2) * V(W_, H_); P = np.concatenate([p + V(a * W_, b * H_) for a in (-1, 0, 1) for b in (-1, 0, 1)]); yy, xx = np.mgrid[:h, :w] / metre
    if wob: xx, yy = xx + wob * (noisy(h, w, 1.6, seed + 50, 4, 200) - .5), yy + wob * (noisy(h, w, 1.6, seed + 51, 4, 200) - .5)
    q = np.stack([xx, yy], -1).reshape(-1, 2); d, i = cKDTree(P * V(1, flat_)).query(q * V(1, flat_), 2, workers=2); return (i[:, 0] % n).reshape(h, w), (d[:, 1] - d[:, 0]).reshape(h, w), r.rand(n), p
def streaks(h, w, seed, thin=90, long_=5):
    """Things that ran down: 0 to 1."""
    r = np.random.RandomState(seed); f = np.fft.fftfreq(h, 1 / h)[:, None], np.fft.fftfreq(w, 1 / w)[None]; k = np.exp(-(f[0] / long_) ** 2) * np.exp(-(f[1] / thin) ** 2); q = np.fft.ifft2(np.fft.fft2(r.normal(size=(h, w))) * k).real; return q / q.std()
def skin_wall():
    """5.6 m by 2.8 m: white tiles up to 1.4 m, and above them green gloss paint that is coming off the plaster in scales."""
    w, h = 2048, 1024; m = w / 5.6; yy, xx = (np.mgrid[:h, :w] + .5) / m; up = HIGH - yy; r = np.random.RandomState(2); f = [noisy(h, w, s, i, a, b) for i, (s, a, b) in enumerate(((1.6, 1, 60), (1.3, 6, 300), (.8, 60, 900), (1.7, 2, 40), (1.5, 3, 90), (1.0, 20, 500)))]
    # tiles
    s = .140; i, j = np.floor(xx / s).astype(int), np.floor(up / s).astype(int); u, v = xx / s - i, up / s - j; e = np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v)) * s; own = r.rand(64, 64)[j.clip(0, 63), i % 40]; tilt = r.normal(size=(2, 64, 64))[:, j.clip(0, 63), i % 40]; warm = r.rand(64, 64)[j.clip(0, 63), i % 40]
    glaze = step(.0022, .0050, e); T_ = np.array([.62, .645, .60]) * (.86 + .16 * own + .05 * f[2])[..., None]; T_ = lay(T_, (.60, .57, .46), step(.55, 1., warm) * .5); T_ = lay(T_, T_ * V(.80, .70, .50), step(.42, .75, f[3]) * .55)
    _, crack, _, _ = cells(h, w, m, .019, 5, .012); craze = step(.0011, .0002, crack) * step(.52, .62, f[4]) * glaze; T_ = lay(T_, (.27, .21, .14), craze * .55)
    lost = (r.rand(64, 64) < .035 + .05 * (np.arange(64) < 3)[:, None])[j.clip(0, 63), i % 40]; ridge = .5 + .5 * np.sin(xx * 520 + 9 * f[1] + tilt[0] * 9)
    broken = (r.rand(64, 64) < .10)[j.clip(0, 63), i % 40]; cut = (u - .5) * tilt[0] + (v - .5) * tilt[1] + .10 * (f[1] - .5); gone = lost | broken & (cut > .55); rim = np.abs(cut - .55) * s; line = broken & (cut < .55) & (rim < .0016)
    M_ = np.array([.33, .30, .25]) * (.7 + .5 * f[1] + .25 * ridge)[..., None]; grout = np.array([.20, .185, .15]) * (.6 + .7 * f[1])[..., None]; T_ = T_ * glaze[..., None] + grout * (1 - glaze[..., None]); T_ = lay(T_, (.14, .11, .08), line * .8); T_ = np.where(gone[..., None], M_ * (.62 + .38 * step(0, .012, np.where(lost, e, rim)))[..., None], T_)
    hT = .0022 * glaze + .0016 * (1 - np.exp(-e / .003)) + (tilt[0] * (u - .5) + tilt[1] * (v - .5)) * .0011 + .0002 * f[1]; hT = np.where(gone, -.0045 + .0012 * ridge, hT) - .0006 * craze - .001 * line; rT = np.where(gone, .95, .17 + .25 * f[3] + .55 * (1 - glaze))
    # paint
    g, d, mine, _ = cells(h, w, m, .034, 8, .030, .8); g2, d2, mine2, _ = cells(h, w, m, .012, 9, .012); big = noisy(h, w, 1.7, 21, 1, 30); wet = noisy(h, w, 1.9, 22, 1, 10); near = np.exp(-((up - TILE) / .16) ** 2) * .10 + np.exp(-((up - 2.8) / .30) ** 2) * .10; bad = big + near; off = bad + .20 * (mine[g] - .5) + .05 * (mine2[g2] - .5) > .655; loose = (bad + .20 * (mine[g] - .5) > .575) & ~off
    under = bad + .16 * (mine[g] - .5) + .10 * (mine2[g2] - .5) > .735; P_ = np.array([.215, .345, .305]) * (.80 + .22 * f[0] + .16 * f[2] + .10 * mine[g] * loose)[..., None]; P_ = lay(P_, P_ * V(1.35, 1.12, .82), step(.45, .75, f[3]) * .7); first = np.array([.47, .455, .36]) * (.75 + .3 * f[1] + .1 * f[2])[..., None]; plaster = np.array([.46, .425, .365]) * (.62 + .45 * f[1] + .25 * f[5])[..., None]
    crk = step(.0022, .0004, d) * loose; P_ = lay(P_, (.05, .06, .05), crk * .85); C = np.where(off[..., None], np.where(under[..., None], plaster, first), P_); soft = gaussian_filter(off.astype(float), 2.2); C = C * (1 - .50 * (soft * (1 - soft) * 4) * off)[..., None]; edge = (soft * (1 - soft) * 4) * ~off; C = lay(C, (.50, .56, .50), edge * .28)
    curl = gaussian_filter(off.astype(float), 7) * ~off; hP = .0011 * ~off + .0022 * curl + .0005 * (loose * (1 - np.exp(-d / .004))) - .0007 * under + .0009 * f[1] * (.2 + off) + .0003 * f[5] - .0006 * crk; rP = np.where(off, .93, .34 + .22 * f[3] + .15 * loose)
    # what ran down over both
    tile = up < TILE; C = np.where(tile[..., None], T_, C); H = np.where(tile, hT, hP); ro = np.where(tile, rT, rP); run = streaks(h, w, 31, 120, 6); src = step(.4, 1.9, run) * step(.45, .7, noisy(h, w, 1.6, 32, 1, 24)); C = lay(C, C * V(.50, .33, .20), src * .8); ro = clamp(ro + .25 * src, 0, 1)
    low = np.exp(-up / .22) * (.45 + .9 * f[4]); C = lay(C, (.075, .062, .045), clamp(low, 0, .85)); damp = step(.60, .78, wet) * ~tile; C = lay(C, C * V(.62, .56, .42), damp * .8); mould = step(.60, .74, f[5]) * step(.52, .72, wet); C = lay(C, (.035, .04, .03), mould * .55); black = streaks(h, w, 33, 260, 14); C = lay(C, C * .45, step(1.6, 2.6, black) * .6); soot = np.exp(-(HIGH - up) / .16) * .5; C = C * (1 - soot * f[1])[..., None]; C[:6] = C[6]; put_out('morgue_wall', C, H, ro, m)
def skin_ceiling():
    """Sixteen tiles of 61 cm that hang in a grid, each with its own past."""
    n = 512; m = n / .61; r = np.random.RandomState(6); C, H, Ro = (np.zeros((4 * n, 4 * n, *k)) for k in ((3,), (), ())); yy, xx = (np.mgrid[:n, :n] + .5) / m; e = np.minimum(np.minimum(xx, .61 - xx), np.minimum(yy, .61 - yy))
    wetness = [0, .9, 0, .55, .3, 0, 1.15, 0, 0, .75, 0, 1.0, .45, 0, 0, .65]
    for k in range(16):
        f = [field(n, s, 100 * k + i, a, b) for i, (s, a, b) in enumerate(((1.6, 1, 50), (.6, 40, 250), (1.8, 1, 10), (1.2, 8, 200)))]; yk, xk = r.rand(2, 900) * .61; hole = np.zeros((n, n)); ix = lambda q: (q * m).astype(int).clip(1, n - 2); hole[ix(yk), ix(xk)] = r.uniform(.6, 2.6, 900); hole = gaussian_filter(hole, .75) * 6
        for _ in range(420):                                                          # the worm tracks
            x, y = r.rand(2) * .61; a = r.uniform(-.7, .7) + (np.pi if r.rand() < .5 else 0); L = r.uniform(.003, .017)
            for t in np.linspace(0, 1, 9): a += r.uniform(-.55, .55); x += np.cos(a) * L / 9; y += np.sin(a) * L / 9; hole[int(y * m) % n, int(x * m) % n] = max(hole[int(y * m) % n, int(x * m) % n], r.uniform(.6, 1.2))
        deep = clamp(gaussian_filter(hole, .7) * 1.6, 0, 1); c = np.array([.60, .59, .53]) * (.84 + .14 * f[0] + .10 * f[1] + .07 * r.rand())[..., None]; w = wetness[k]
        if w:                                                                          # water came through, dried, and came again
            cx, cy = r.uniform(.1, .5, 2); q = np.hypot(xx - cx, yy - cy) / .30 + 1.5 * (f[2] - .5) + .24 * (f[0] - .5) + .03 * (f[3] - .5)
            for t, a in ((1.0, .8), (.78, .55), (.60, .75), (.36, .5)):
                t = t * w; c = lay(c, c * V(.88, .77, .60), step(t + .02, t - .10, q) * .55); c = lay(c, (.21, .125, .055), np.exp(-((q - t) / .016) ** 2) * a * (.35 + .9 * f[3])); c = lay(c, (.27, .195, .115), np.where(q < t, np.exp((q - t) / .07), 0) * a * .45)
            if w > .9: c = lay(c, (.05, .05, .038), step(.55, .72, f[3]) * step(t * 2.2, t, q) * .8)
        c = lay(c, (.06, .055, .045), deep * .85); c = c * (.55 + .45 * step(0, .035, e + .012 * (f[3] - .5)))[..., None]; h = -.0022 * deep + .0007 * f[1] + .0012 * f[0] - .004 * step(.010, .004, e)
        if k == 6: b = xx + yy + .05 * (f[3] - .5) - 1.03; g = step(-.004, .004, b); c = lay(c, np.array([.36, .30, .20]) * (.6 + .7 * f[1])[..., None], g); h = h - .009 * g; c = lay(c, (.10, .08, .06), np.exp(-(b / .0022) ** 2) * .7)
        s = np.s_[(k // 4) * n:(k // 4 + 1) * n, (k % 4) * n:(k % 4 + 1) * n]; C[s], H[s], Ro[s] = c, h, .93
    put_out('morgue_ceil', C, H, Ro, m, strong=.9)
def skin_floor():
    """2.7 m of terrazzo in brass strips, worn, stained and never quite dry."""
    n = 1024; m = n / 2.7; f = [field(n, s, 60 + i, a, b) for i, (s, a, b) in enumerate(((1.7, 1, 40), (1.2, 10, 300), (1.9, 1, 9), (.9, 60, 500), (1.6, 2, 60)))]; yy, xx = (np.mgrid[:n, :n] + .5) / m; C = np.array([.235, .245, .235]) * (.80 + .35 * f[1] + .15 * f[3])[..., None]; h = .0005 * f[1]
    for size, seed, k, w in ((.020, 1, .55, .75), (.010, 2, .45, .7)):
        g, d, a, _ = cells(n, n, m, size, seed, .004); on = step(.0012, .0030, d) * (a[g] < k); b = np.random.RandomState(seed).rand(len(a))[g]; tone = lay(lay(np.tile(np.array([.44, .43, .39]), (n, n, 1)), (.10, .105, .10), (b < .35) * 1.), (.36, .22, .17), (b > .82) * 1.); C = lay(C, tone * (.75 + .5 * a[g] / k)[..., None], on * w)
    ln = np.minimum(np.abs((xx + .3) % .9 - .45), np.abs((yy + .3) % .9 - .45)); C = lay(C, (.26, .19, .09), step(.0032, .0018, ln)); C = lay(C, (.05, .045, .04), np.exp(-((ln - .004) / .0018) ** 2) * .5); _, cr, _, _ = cells(n, n, m, .62, 7, .16); cr = step(.0022, .0005, cr) * step(.45, .55, f[4]); C = lay(C, (.03, .028, .025), cr * .85); h = h - .0016 * cr
    C = lay(C, C * V(.55, .47, .36), step(.45, .75, f[0]) * .7); tide = np.exp(-((f[2] - .62) / .006) ** 2) + .7 * np.exp(-((f[2] - .60) / .004) ** 2); C = lay(C, (.075, .055, .035), clamp(tide, 0, 1) * .55); C = lay(C, (.10, .035, .02), step(.66, .72, f[4]) * step(.5, .6, f[1]) * .5); wet = step(.61, .66, f[2]); C = C * (1 - .38 * wet)[..., None]; put_out('morgue_floor', C, h * (1 - wet), clamp(.46 + .4 * f[0] - .38 * wet, .07, 1), m)
def skins(): skin_wall(); skin_ceiling(); skin_floor()

def cards():
    """The eighteen numbers, on cards that have been in their holders for years: art/morgue_cards_a.png, 6 by 3."""
    from PIL import Image, ImageDraw, ImageFont
    W, H = 170, 114; im = Image.new('RGB', (W * 6, H * 3)); f = ImageFont.truetype(os.path.join(HERE, '..', 'art', 'covered_by_your_grace.ttf'), 116); r = np.random.RandomState(4)
    for i in range(18):
        c = Image.new('RGB', (W, H), tuple(int(q * r.uniform(.9, 1.)) for q in (206, 196, 160))); d = ImageDraw.Draw(c); [d.line((10, y, W - 10, y), fill=(150, 160, 160), width=1) for y in (30, 86)]; d.text((W / 2 + r.uniform(-9, 9), 59), str(i + 1), font=f, fill=(24, 24, 40), anchor='mm'); im.paste(c.rotate(r.uniform(-2, 2), fillcolor=(196, 184, 146)), ((i % 6) * W, i // 6 * H))
    A = np.asarray(im, float) / 255; h, w = A.shape[:2]; q = field(1024, 1.5, 5, 2, 200)[:h, :w]; g = field(1024, .8, 6, 40, 500)[:h, :w]; A = lay(A, A * V(.70, .55, .34), step(.40, .72, q) * .8); A = A * (.88 + .2 * g)[..., None]; x, y = np.mgrid[:h, :w][::-1]; e = np.minimum(np.minimum(x % W, W - x % W), np.minimum(y % H, H - y % H)); A = A * (.55 + .45 * step(0, 12, e))[..., None]
    Image.fromarray(np.round(clamp(A, 0, 1) * 255).astype(np.uint8)).resize((1024, 342), Image.LANCZOS).save(os.path.join(HERE, '..', 'art', 'morgue_cards_a.png'), optimize=True); print('cards')

# ---------------------------------------------------------------- stuff
def rusted(m, tree, reach=.010, run=.09, k=.9):
    """The same stuff with rust round every screw in tree, and running down from it where the wall is upright."""
    T_ = cKDTree(np.asarray(tree, float)); P = np.asarray(tree, float)
    def where(g):
        d, i = T_.query(g.w, 4); n = fbm(g.w * 90, 3); o = np.exp(-(d[:, 0] / (reach * (.5 + n))) ** 2) * .9; up = np.abs(g.n[:, 1]) < .5
        for j in range(4): q = g.w - P[i[:, j] % len(P)]; o = np.maximum(o, up * (q[:, 1] < 0) * np.exp(q[:, 1] / (run * (.3 + 1.4 * fbm(P[i[:, j] % len(P)] * 31, 2)))) * np.exp(-((q[:, 0] ** 2 + q[:, 2] ** 2) / .0045 ** 2)) * .75)
        return clamp(o * (.4 + 1.2 * n), 0, 1) * k
    def c(g): C, r, z = m[0](g); w = where(g); return mix(C, mix(np.tile((.10, .038, .014), (len(C), 1)), (.30, .125, .04), fbm(g.w * 160, 2)), w), clamp(r + .4 * w, 0, 1), z * (1 - w)
    return c, m[1]
CUTS = (-3.75, -3.02, -2.18, -1.37)                                            # where one sheet of the drawer ends and the next begins
def scored():
    """Every scratch in the drawer as a row of points with a strength: what trays and boxes did, and in fours, what somebody did."""
    r = np.random.RandomState(21); P, K = [], []; x0, x1, y0, y1 = -.355, .355, .955, 1.345; on = dict(roof=lambda a, b: V(a, y1, b), left=lambda a, b: V(x1, a, b), right=lambda a, b: V(x0, a, b), back=lambda a, b: V(b, a, -3.75))
    def line(f, a, b, da, db, L, k, bend):
        n = int(L / .0012); t = np.arange(n) * .0012; h = np.arctan2(da, db) + bend * t / max(L, 1e-6); P.append(np.array([on[f](u, v) for u, v in zip(a + np.cumsum(np.sin(h)) * .0012, b + np.cumsum(np.cos(h)) * .0012)])); K.append(k * np.minimum(1, np.minimum(np.arange(n), n - np.arange(n)) / 12.) * (.75 + .25 * np.sin(t * 90 + r.rand() * 6)))
    for f, n in (('roof', 70), ('left', 60), ('right', 60), ('back', 14)):
        for _ in range(n): lo, hi = ((-.33, .33) if f == 'roof' else (y0, y1 - .02)); z = r.uniform(-3.72, -1.45) if f != 'back' else r.uniform(-.3, .3); line(f, r.uniform(lo, hi), z, r.normal() * (.16 if r.rand() < .75 else .9), 1. if r.rand() < .5 else -1., r.uniform(.02, .26) ** 1.0, r.uniform(.15, .75), r.normal() * .10)
    for f, a, b, da, db, L, n in (('left', 1.235, -3.18, -1, .10, .10, 4), ('left', 1.215, -3.10, -1, -.05, .13, 4), ('right', 1.265, -3.22, -1, .25, .09, 3), ('right', 1.20, -3.05, -1, .10, .12, 4), ('right', 1.24, -2.97, -1, -.2, .07, 4), ('left', 1.12, -2.86, -.7, .7, .10, 4)):
        for i in range(n): line(f, a - .010 * abs(i - 1.4) + .004 * r.normal(), b + .0185 * i, da, db, L * r.uniform(.7, 1.1), r.uniform(.8, 1.), .15 * r.normal())
    return np.concatenate(P), np.concatenate(K)
def prints():
    """Hands that were pressed against the steel: (centre, along the fingers, across them)."""
    return [(V(-.115, 1.345, -3.10), V(.10, 0, 1.), V(1., 0, -.10)), (V(.085, 1.345, -3.06), V(-.22, 0, 1.), V(-1., 0, -.22)), (V(.02, 1.345, -2.84), V(.5, 0, .85), V(.85, 0, -.5)), (V(.355, 1.16, -2.94), V(0, .95, .30), V(0, .30, -.95)), (V(-.355, 1.13, -3.30), V(0, .97, -.2), V(0, .2, .97)), (V(-.355, 1.22, -2.62), V(0, .7, .7), V(0, .7, -.7))]
def sheeted(tone=(.375, .405, .405), age=1., inside=True):
    """Galvanised sheet: crystals, a little brushed, stains that ran and dried, scratches, rust along the seams and where it was pierced."""
    tone = np.asarray(tone, float); S_ = scored(); Tr = cKDTree(S_[0]); H = prints(); C_ = cKDTree(np.random.RandomState(3).uniform((-.45, .85, -3.9), (.45, 1.42, -1.3), (26000, 3))); lean = np.random.RandomState(4).rand(26000)
    def hurt(g): d, i = Tr.query(g.w, 2, distance_upper_bound=.004); i = np.minimum(i, len(S_[1]) - 1); return (np.exp(-(np.minimum(d, .01) / .00075) ** 2) * S_[1][i]).max(1)
    def grease(g):
        o = np.zeros(len(g.w))
        for c_, f, a in H:
            f, a = f / np.linalg.norm(f), a / np.linalg.norm(a); q = g.w - c_; n = np.cross(f, a); u, v, d = q @ a, q @ f, np.abs(q @ n); k = d < .01
            if not k.any(): continue
            u, v = u[k], v[k]; m = np.exp(-(((u - .003) / .036) ** 2 + ((v + .012) / .040) ** 2) ** 2) * (1 - .55 * np.exp(-((u / .020) ** 2 + ((v + .010) / .018) ** 2)))
            for x, y, L, t in ((-.030, .034, .052, -.12), (-.010, .040, .060, -.03), (.010, .038, .056, .05), (.029, .028, .044, .16), (-.050, -.012, .040, -.75)): uu, vv = (u - x) * np.cos(t) - (v - y) * np.sin(t), (u - x) * np.sin(t) + (v - y) * np.cos(t); m = np.maximum(m, np.exp(-((uu / .0075) ** 2 + (np.maximum(np.abs(vv - L / 2) - L / 2, 0) / .006) ** 2)))
            o[k] = np.maximum(o[k], m * (.35 + .9 * fbm(g.w[k] * 160, 3)))
        return clamp(o, 0, 1)
    def seam(w):
        back = np.abs(w[:, 2] + 3.75) < .012; d = np.min(np.abs(w[:, 2:] - np.array(CUTS)), 1); s_ = np.abs(np.abs(w[:, 0]) - .355); t = np.abs(w[:, 1] - 1.345); low = np.where(s_ < .012, np.maximum(w[:, 1] - .952, 0), 9); grate = np.maximum(np.abs(w[:, 0]) - .171, np.abs(w[:, 1] - 1.21) - .081)
        return np.where(back, np.minimum(np.minimum(np.minimum(s_, t), np.maximum(w[:, 1] - .93, 0)), np.maximum(grate, 0)), np.minimum(np.minimum(d, np.maximum(s_, t)), low))
    def c(g):
        w = g.w; p = _o(g); big = fbm(w * 2.6 + 3, 5); mid = fbm(w * 9 + 1, 5); f = fbm(p * 260, 2); br = fbm(p * V(420, 420, 5), 2); br2 = fbm(p * V(130, 130, 2.2) + 9, 2); at = w if inside else V(-.45, .85, -3.9) + (w + V(.45, .29, .75)) % V(.9, .57, 2.6); d_, i_ = C_.query(at + .010 * (fbm(w * 45, 3)[:, None] - .5), 2, workers=2); cry = lean[i_[:, 0]]; C = tone * (.52 + (.26 if inside else .14) * cry + .22 * br + .26 * br2 + .30 * (big - .4) + .08 * f)[:, None]
        if inside: C = C * (.62 + .38 * step(.93, 1.10, w[:, 1] + .10 * (mid - .5)))[:, None]                                                                                                                             # nobody has wiped the bottom of the walls
        C = mix(C, tone * V(.40, .36, .30), step(.38, .72, big * .7 + mid * .3) * .75 * age); C = mix(C, V(.40, .41, .39) * (.7 + .5 * f)[:, None], step(.60, .74, mid) * step(.40, .60, fbm(w * 70, 3)) * .55 * age)      # a brown film, and the white bloom zinc gets in the damp
        up = np.abs(g.n[:, 1]) < .5; run = step(.52, .74, fbm(w * V(62, 1.7, 62) + 5, 4)) * up * step(.93, 1.02, w[:, 1] + .20 * (big - .5)); C = mix(C, C * V(.40, .30, .22), run * .8 * age)
        e = fbm(w * 1.9 + 23, 4) - .55; tide = step(.045, .0, e) * step(-.002, .003, e) * (.35 + .65 * fbm(w * 30, 3)); C = mix(C, C * V(.55, .46, .36), tide * .55 * age)
        d = seam(w) if inside else np.full(len(w), .05); ru = step(.62, .80, .60 * fbm(w * 30 + 11, 5) + .30 * fbm(w * 7 + 2, 3) + .46 * np.exp(-d / .020) + .16 * (1 - g.cav) - .10); pit = step(.68, .76, fbm(w * 110 + 4, 3)) * step(.48, .62, mid); halo = clamp(np.exp(-d / .030) * (.4 + .9 * mid), 0, 1); C = mix(C, C * V(.62, .42, .27), halo * .8 * age)
        C = mix(C, mix(np.tile((.050, .024, .013), (len(C), 1)), (.175, .078, .032), step(.25, .75, fbm(w * 150, 3))), clamp(ru * .94 + pit * .7, 0, 1))
        gr = grease(g); C = mix(C, C * V(.34, .30, .25), gr * .9); sc = hurt(g); C = mix(C, (.50, .52, .51), sc * .75 * (1 - ru)); C, r = _grime(g, C, .30 + .16 * br + .16 * br2 + .10 * (1 - cry) + .24 * step(.4, .8, mid) - .12 * gr + .45 * ru + .1 * run, 1.05); return C, clamp(r, .16, 1), clamp(.80 - .8 * ru - .3 * run - .3 * tide, 0, 1)
    return c, lambda g: .0009 * fbm(g.w * 11, 2) + .00010 * fbm(_o(g) * V(420, 420, 5), 2) - .00045 * hurt(g) + .00030 * step(.60, .80, fbm(g.w * 30 + 11, 5)) * fbm(g.w * 200, 2)
def lagged(): return cloth((.40, .375, .30), 0., .95)
def lenses(at_, M):
    """The glass of the seven lights: rings, the bright heart, a fly or two."""
    I = np.linalg.inv(M)
    def c(g):
        q = put(I, g.w)[:, [0, 2]]; d = np.sqrt(((q[:, None] - at_[None]) ** 2).sum(2)); i = d.argmin(1); r = d.min(1); b = 1 - .16 * step(.028, .070, r) - .10 * (.5 + .5 * np.sin(r * 1150)) * step(.010, .020, r); C = np.tile((1., .985, .94), (len(q), 1)) * b[:, None]; C = mix(C, (.62, .50, .36), step(.060, .070, r) * .55)
        s = step(.60, .74, fbm(g.w * 55 + i[:, None] * 3.1, 3)); C = mix(C, C * V(.84, .74, .58), s * .7); fly = np.zeros(len(q)); R_ = np.random.RandomState(3)
        for j, n in ((0, 2), (2, 3), (3, 1), (5, 2)):
            for _ in range(n): a, k = R_.uniform(0, 6.28), .062 - .012 * R_.rand(); e = q - at_[j] - k * V(np.cos(a), np.sin(a)); t = R_.uniform(0, 3.1); u = e @ V(np.cos(t), np.sin(t)); w = e @ V(-np.sin(t), np.cos(t)); fly = np.maximum(fly, step(1.15, .85, np.hypot(u / .0036, w / .0016)) + .5 * step(1.1, .9, np.hypot((u + .002) / .003, w / .0034)))
        return mix(C, (.10, .075, .05), clamp(fly, 0, 1) * .9), np.full(len(q), .2), np.zeros(len(q))
    return c, None

# ---------------------------------------------------------------- the lamp over the table
def turned(at_, aim):
    """The same turn as in _build_lamp(): local +y points away from what it lights."""
    z = V(*at_) - V(*aim); z /= np.linalg.norm(z); x = np.cross(V(0, 0, -1), z); x /= np.linalg.norm(x); y = np.cross(z, x); m = np.eye(4); m[:3, 0], m[:3, 1], m[:3, 2], m[:3, 3] = x, z, -y, at_; return m
def lamp():
    k = Kit(); at_ = V(.10, 2.12, .16); M = turned(at_, (0, 1.0, .12)); spots = np.array([(np.cos(i * np.pi / 3) * .245, np.sin(i * np.pi / 3) * .245) for i in range(6)] + [(0, 0)])
    with k.at(M):
        with k.fine(.8): k.lathe([(.0, .178), (.085, .176), (.120, .168), (.176, .158), (.184, .148), (.260, .122), (.385, .034), (.398, .020), (.4105, .012), (.4150, .0), (.4105, -.010), (.402, -.0125), (.396, -.009)], 'coat', 56, 32)
        for a in np.arange(8) / 8 * 2 * np.pi + .2: k.bolt((np.cos(a) * .340, .068, np.sin(a) * .340), (np.cos(a) * .56, .83, np.sin(a) * .56), .006, 'chrome')
        k.lathe([(.060, .182), (.060, .215), (.052, .222), (.0, .222)][::-1], 'coat', 24, 40); [k.box((np.cos(a) * .115, .172, np.sin(a) * .115), (.040, .006, .009), 'gap', .002, 0, R('y', -a)) for a in np.arange(9) / 9 * 2 * np.pi]                                                # the vents on top
        # the plate the cups sit in, dished a little, with a hole for each
        R_ = np.linspace(0, .398, 26); n = 96; A = np.arange(n) / n * 2 * np.pi
        P = np.array([[V(q * np.cos(a), -.004 + .038 * (1 - (q / .398) ** 2), q * np.sin(a)) for a in A] for q in R_]); g = P.reshape(-1, 3); d = np.sqrt(((g[:, None, [0, 2]] - spots[None]) ** 2).sum(2)); i = d.argmin(1); near = d[np.arange(len(g)), i]; pull_ = (near > .0) & (near < .0955); g[pull_, 0] = (spots[i] + (g[:, [0, 2]] - spots[i]) / np.maximum(near, 1e-6)[:, None] * np.maximum(near, .086)[:, None])[pull_, 0]; g[pull_, 2] = (spots[i] + (g[:, [0, 2]] - spots[i]) / np.maximum(near, 1e-6)[:, None] * np.maximum(near, .086)[:, None])[pull_, 1]
        t = [(a * n + b, a * n + (b + 1) % n, (a + 1) * n + (b + 1) % n) for a in range(25) for b in range(n)] + [(a * n + b, (a + 1) * n + (b + 1) % n, (a + 1) * n + b) for a in range(25) for b in range(n)]; t = np.array(t); mid = g[t].mean(1)[:, [0, 2]]; t = t[np.sqrt(((mid[:, None] - spots[None]) ** 2).sum(2)).min(1) > .0835]; fn = np.cross(g[t[:, 1]] - g[t[:, 0]], g[t[:, 2]] - g[t[:, 0]]); t = np.where((fn[:, 1] > 0)[:, None], t[:, ::-1], t); k.add(g, t, 'inner', 60, 1)
        for j, (x, z) in enumerate(spots):
            y = .034 * (1 - (np.hypot(x, z) / .398) ** 2) - .004
            with k.at(T(x, y, z) @ R('y', j * 1.3)):
                k.lathe([(.0895, .004), (.0890, -.006), (.0845, -.0105), (.0755, -.0095), (.0730, -.004), (.0725, .034)], 'chrome', 30, 45)                                               # the ring that holds the glass
                with k.node('lens'), k.fine(1.5): k.lathe([(.0735, .0045), (.060, .0005), (.040, -.0030), (.0, -.0055)], 'lens', 24, 60)
                for a in (0, 2.094, 4.189): k.bolt((np.cos(a) * .0805, -.0105, np.sin(a) * .0805), (0, -1, 0), .0036, 'chrome'); k.box((np.cos(a + 1.05) * .0835, -.0105, np.sin(a + 1.05) * .0835), (.016, .0035, .010), 'chrome', .001, 0, R('y', -a - 1.05))
        # a rail all round for whoever turns it, and a handle that can be boiled
        k.tube([V(.447 * np.cos(a), .016, .447 * np.sin(a)) for a in np.arange(44) / 44 * 2 * np.pi], .0085, 'chrome', 7, closed=True)
        for a in (.5, 2.07, 3.64, 5.21): k.rod((np.cos(a) * .405, .010, np.sin(a) * .405), (np.cos(a) * .447, .016, np.sin(a) * .447), .0065, 'chrome', 9); k.box((np.cos(a) * .4135, .010, np.sin(a) * .4135), (.008, .030, .022), 'chrome', .002, 1, R('y', -a))
        x, z = .1225 * np.cos(np.pi / 6), .1225 * np.sin(np.pi / 6)
        with k.at(T(x, .030, z)): k.lathe([(.0, -.132), (.0115, -.130), (.0165, -.120), (.0175, -.095), (.0150, -.060), (.0165, -.030), (.0180, -.022), (.0230, -.018), (.0235, -.008), (.0, -.008)][::-1], 'chrome', 20, 45)
        with k.at(R('y', 2.62) @ T(.338, .0065, 0) @ R('x', np.pi)): k.box((0, 0, 0), (.040, .0016, .092), 'plate', .0004, 0); [k.bolt((0, .0008, q * .040), (0, 1, 0), .0026, 'chrome') for q in (-1, 1)]
        # the fork: from the hub down both sides of the dish to its two pins
        for s in (-1, 1):
            C_ = curve([V(0, .262, 0), V(s * .20, .258, 0), V(s * .37, .215, 0), V(s * .455, .130, 0), V(s * .470, .052, 0), V(s * .466, .018, 0)], 5); k.tube(C_, .0145, 'coat', 10, flat=.75); k.rod((s * .398, .020, 0), (s * .478, .020, 0), .0125, 'chrome', 14)
            with k.at(T(s * .484, .020, 0) @ R('z', -s * np.pi / 2)): k.lathe([(.0, .030), (.018, .029), (.022, .024), (.0225, .008), (.018, .002), (.0, .002)], 'black', 14, 45); [k.rod((np.cos(a) * .0225, .009, np.sin(a) * .0225), (np.cos(a) * .0225, .023, np.sin(a) * .0225), .0035, 'black', 6) for a in np.arange(7) / 7 * 6.283]
    # the stem, both arms and the plate on the ceiling
    hub = at_ + M[:3, 1] * .262; k.rod(at_ + M[:3, 1] * .235, at_ + M[:3, 1] * .300, .030, 'coat', 18, .004); a, b, c = V(.10, 2.44, .16), V(.75, 2.52, .60), V(.75, 2.80, .60)
    k.rod(hub, a + V(0, .032, 0), .0215, 'coat', 16, .003); f = (b - a) / np.linalg.norm(b - a)
    for p, r_, h in ((a, .042, .060), (b, .046, .074)):
        with k.at(T(*p)): k.lathe([(.0, h), (r_ * .72, h), (r_, h - .010), (r_, -h + .010), (r_ * .72, -h), (.0, -h)], 'coat', 22, 40); k.lathe([(r_ * 1.03, .006), (r_ * 1.03, -.006)], 'gap', 22, 40)
        k.bolt(p + V(0, -h - .001, 0), (0, -1, 0), .012, 'chrome', 'hex'); k.rod(p + V(0, h * .3, 0) - V(f[2], 0, -f[0]) * (r_ - .005), p + V(0, h * .3, 0) - V(f[2], 0, -f[0]) * (r_ + .030), .008, 'chrome', 10); k.rod(p + V(0, h * .3, 0) - V(f[2], 0, -f[0]) * (r_ + .024), p + V(0, h * .3, 0) - V(f[2], 0, -f[0]) * (r_ + .040), .015, 'black', 10)
    k.rod(a + f * .036, b - f * .040, .0255, 'coat', 18, .002); k.rod(a - f * .036, a - f * .24, .018, 'coat', 14, .002); k.rod(a - f * .13, a - f * .245, .048, 'iron', 22, .008); k.rod(a - f * .245, a - f * .262, .016, 'chrome', 10); [k.rod(a + f * q, a + f * (q + .022), .030, 'coat', 18, .003) for q in (.09, .62)]
    k.rod(b, c - V(0, .012, 0), .031, 'coat', 18, .002)
    with k.at(T(*c)): k.lathe([(.0, 0.), (.115, 0.), (.118, -.006), (.112, -.022), (.070, -.040), (.040, -.052), (.036, -.070), (.0, -.070)], 'coat', 28, 35); [k.bolt((np.cos(q) * .096, -.027, np.sin(q) * .096), (np.cos(q) * .3, -.95, np.sin(q) * .3), .008, 'chrome', 'hex') for q in np.arange(6) / 6 * 6.283]
    r = np.random.RandomState(2); side = V(f[2], 0, -f[0]); W_ = [at_ + M[:3, 1] * .20 + side * .062, at_ + M[:3, 1] * .27 + side * .105 + f * .02, a + side * .085 + V(0, -.05, 0), a + side * .06 + f * .10 + V(0, -.028, 0), a + side * .035 + f * .16 + V(0, -.032, 0), a + f * .40 + V(0, -.050, 0) + side * .01, a + f * .60 + V(0, -.034, 0), b - f * .06 + V(0, -.075, 0) + side * .02, b + side * .062 + V(0, .02, 0), b + side * .040 + V(0, .14, 0), c + side * .040 + V(0, -.045, 0)]; k.tube(curve(W_, 6), .0055, 'rubber', 7); [k.rod(a + f * q + V(0, -.034, 0), a + f * (q + .012) + V(0, -.034, 0), .012, 'black', 8) for q in (.16, .60)]
    MAT = dict(coat=paint((.40, .445, .405), .52, (.13, .13, .125), .7, .30, .15, 1.2, .5, .6), inner=paint((.60, .60, .535), .40, (.20, .16, .11), .9, .26, .0, 1.3, .3, .2), chrome=plated(.6), lens=lenses(spots, M), gap=flat((.012, .012, .012), .9, 0, .2), black=flat((.03, .029, .028), .45, 0, .8), rubber=rubber((.028, .027, .026), .7), plate=image((380, 160, plate_), .35, .5, .4))
    eyes = LYING + [(.5, 1.6, .1), (-.5, 1.6, .1)]; k.bake('morgue_lamp', 2048, MAT, 40, .008, .30, eyes=eyes, away=.35, walls=room_tris())
def plate_(im, d): W, H = im.size; d.rectangle((0, 0, W, H), fill=(168, 160, 134)); d.rectangle((6, 6, W - 6, H - 6), outline=(40, 36, 30), width=3); write_lines(d, W, [(38, 'HALBERD & SONS', 34), (76, 'SHADOWLESS No. 7', 28), (112, '110 V   7 x 60 W', 24), (140, 'DO NOT COVER', 20, (140, 30, 20))])

# ---------------------------------------------------------------- the drawers from outside
def front():
    """One place in the wall, .82 by .68, is the frame; the door is made three times, each with its own dents and dirt. The middle of the door is at the origin and the wall at z = 0. They stand 2 m apart while they are painted."""
    k = Kit(); r = np.random.RandomState(12); w, h = .73, .60; tree = []
    def door(n):
        dent = [(r.uniform(-.25, .20), r.uniform(-.24, .20), r.uniform(.03, .09), r.uniform(.0012, .0032)) for _ in range(4)]
        def skin(P): P = np.asarray(P, float); return P - np.stack([0 * P[..., 0], 0 * P[..., 0], sum(d * np.exp(-(((P[..., 0] - x) ** 2 + (P[..., 1] - y) ** 2) / s ** 2)) for x, y, s, d in dent)], -1)
        slab(k, w, h, .022, [(.004, -.006), (0, -.001), (0, .021), (.003, .0275), (.0105, .0325), (.020, .0345), (.030, .0350)], 'coat', 3, False, 30); U = np.linspace(-1, 1, 10)
        # the pressed panel on it
        slab(k, w - .062, h - .062, .016, [(-.002, .0340), (.003, .0385), (.0085, .0412), (.0140, .0390)], 'coat', 3, False, 25); k.grid(skin([[V(x * (w - .092) / 2, y * (h - .092) / 2, .0392) for x in U] for y in U]), 'coat', 40, flip=True)
        if n == 0:                                                                                                       # what you see of the door of number nine when it is your own
            L = np.linspace(-1, 1, 9)
            with k.at(R('y', np.pi)): slab(k, w - .030, h - .030, .018, [(0, .004), (0, .0065), (.004, .0085), (.030, .0085), (.036, .0060)], 'liner', 4, False, 30); k.grid([[V(x * (w - .098) / 2, y * (h - .098) / 2, .0062 + .0008 * np.sin(3 * x + 1) * np.cos(2 * y)) for x in L] for y in L], 'liner', 40, flip=True); k.trim([(-.33, -.265), (-.33, .265), (.33, .265), (.33, -.265)][::-1], [(-.004, .006), (-.004, .0125), (.001, .0150), (.006, .0125), (.006, .006)], 'rubber', True, 50); [k.bolt((x, y, .0085), (0, 0, 1), .0042, 'chrome') for x in (-.345, -.15, .15, .345) for y in (-.282, .282)]
            with k.at(R('y', np.pi)):                                                                                    # a rib pressed into the sheet, and a plate over the place where there might have been a handle on this side too
                k.trim([(x, y + .050) for x, y in rrect(.40, .27, .045, 4)][::-1], [(-.010, .0066), (-.006, .0092), (.0, .0106), (.006, .0092), (.010, .0066)], 'liner', True, 60)
                with k.at(T(.272, .035, .0094)): k.prism(rrect(.074, .108, .012, 3), .0026, 'blank', .0008)
                [k.bolt((.272 + a, .035 + b, .0106), (0, 0, 1), .0040, 'chrome') for a in (-.027, .027) for b in (-.044, .044)]
        # two hinges with straps, on the left; the lever on the right
        for y in (.18, -.18):
            k.box((-.285, y, .0395), (.150, .046, .0055), 'steel', .002, 0); k.prism([(-.21, y - .023), (-.21, y + .023), (-.180, y + .012), (-.172, y), (-.180, y - .012)], .0055, 'steel', .0015); k.parts[-1]['v'][:, 2] += .0395; k.rod((-.376, y - .034, .040), (-.376, y + .034, .040), .0095, 'steel', 9, .002); [k.tube([(-.376, y + q, .040), (-.376, y + q + .0012, .040)], .0099, 'gap', 9) for q in (-.012, .011)]; k.box((-.366, y, .0385), (.022, .044, .007), 'steel', .001, 1)
            for x in (-.335, -.275, -.215): k.bolt((x, y + .010 * (1 if x == -.275 else -1), .0420), (0, 0, 1), .0055, 'chrome', 'hex' if n else 'dome'); tree.append(put(k._m, (x, y, .042)))
        slab_ = lambda x, y, a, b, z0, z1, m_: [k.prism([(x + p, y + q) for p, q in rrect(a, b, .010, 3)], z1 - z0, m_, .0025), k.parts[-1]['v'].__setitem__((slice(None), 2), k.parts[-1]['v'][:, 2] + (z0 + z1) / 2)]
        slab_(.275, 0, .078, .160, .037, .050, 'steel'); [k.bolt((.275 + a, b, .050), (0, 0, 1), .0050, 'chrome') for a in (-.026, .026) for b in (-.067, .067)]; tree.extend(put(k._m, (.275 + a, b, .05)) for a in (-.026, .026) for b in (-.067, .067)); k.rod((.275, .030, .050), (.275, .030, .078), .0190, 'chrome', 18, .003); k.rod((.275, .030, .078), (.275, .030, .083), .012, 'chrome', 6, .001)
        k.tube(curve([V(.275, .030, .066), V(.235, .031, .076), V(.180, .031, .084), V(.130, .030, .084), V(.112, .030, .081)], 4), np.r_[np.linspace(.0115, .0095, 12), np.linspace(.0105, .0125, 5)], 'chrome', 10, flat=.7)
        k.box((.345, 0, .040), (.062, .034, .020), 'steel', .003, 0); k.box((.392, 0, .030), (.030, .066, .036), 'steel', .004, 1); [k.bolt((.392, q, .048), (0, 0, 1), .0045, 'chrome') for q in (-.024, .024)]; tree.append(put(k._m, (.392, -.02, .04)))
        # the holder for the card
        for a, b, c, d in ((-.02, .160 - .041, .134, .010), (-.02, .160 + .041, .134, .010), (-.02 - .063, .160, .008, .090), (-.02 + .063, .160, .008, .090)): k.box((a, b, .0425), (c, d, .0050), 'brass', .001)
        [k.bolt((a, b, .045), (0, 0, 1), .0026, 'brass') for a in (-.083, .043) for b in (.119, .201)]; k.box((-.02, .160, .0405), (.120, .078, .0012), 'gap', 0)
    for n in range(3):
        with k.node(f'door{n}'), k.at(T(2 * n, 0, 0)): door(n)
        k.pivot[f'door{n}'] = V(2 * n, 0, 0)
    with k.node('frame'), k.at(T(6, 0, 0)), k.fine(.8):
        for s in (-1, 1):                                                                                                 # uprights and rails, lapped, with a dark joint round the door
            k.box((s * .3925, 0, -.012), (.035, .680, .024), 'frame', .003, 1); k.box((0, s * .3245, -.010), (.750, .031, .024), 'frame', .003, 0); k.box((s * .371, 0, -.012), (.010, .60, .010), 'rubber', .002, 1); k.box((0, s * .305, -.012), (.735, .010, .010), 'rubber', .002, 0)
            for y in (-.30, -.10, .10, .30): k.bolt((s * .397, y, 0), (0, 0, 1), .0045, 'steel'); tree.append(put(k._m, (s * .397, y, 0)))
    k.pivot['frame'] = V(6, 0, 0)
    with k.node('dark'), k.at(T(8, 0, 0)), k.fine(.06): k.box((0, 0, -.024), (.80, .66, .004), 'gap', 0)
    k.pivot['dark'] = V(8, 0, 0)
    coat = rusted(paint((.445, .505, .470), .40, (.165, .155, .145), .55, .30, .10, 1.25, .5, 1.), tree, .012, .13); hand = lambda w: .85 * blob(np.c_[(w[:, 0] + 1) % 2 - 1, w[:, 1:]], (.20, .02, .04), (.11, .10, .5))
    k.bake('morgue_front', 2048, dict(coat=greasy(coat, hand, (.10, .065, .035), .7), frame=rusted(paint((.255, .285, .270), .5, (.14, .13, .12), 1., .42, .1, 1.3, .5, .8), tree, .010, .10), steel=rusted(steel((.40, .405, .39), .9), tree, .006, .03), chrome=plated(.8), liner=sheeted((.37, .39, .385), 1., False), blank=rusted(steel((.36, .37, .36), .7), tree, .008, .04), rubber=rubber((.030, .029, .028), .5), gap=flat((.012, .012, .012), .9, 0, .3), brass=brass(shine=.35)), 40, .010, .10, eyes=[(x + a, y, z) for x in (0, 2, 4, 6, 8) for a in (-1.2, 0, 1.2) for y in (-.6, 0, .9) for z in (.9, 1.6)] + [(x, y, -1.2) for x in (-.2, .2) for y in (-.05, .15)], away=.6)

# ---------------------------------------------------------------- the drawer from inside, and the tray
A, B_ = V(-.355, .905, -3.75), V(.355, 1.345, -1.37)
def drawer():
    """The faces lie where IN_MIN and IN_MAX say, because hands, scratches and the roach go by that: what stands out does so by a millimetre or two."""
    k = Kit(); r = np.random.RandomState(7); tree = []; L = B_[2] - A[2]; cut = CUTS                                          # where one sheet laps over the next
    def rivet(p, n, q=.0036): k.bolt(p, n, q, 'rivet'); tree.append(V(*p))
    for i in range(3):
        z0, z1 = cut[i] - (.012 if i else 0), cut[i + 1]; Zs = np.linspace(z0, z1, 9); den = 1.9 if z1 < -2.9 else 1.35 if i == 1 else .75; off = .0006 * (i % 2)
        with k.fine(den):
            swell = lambda u, v, s_: .0016 * np.sin(u * np.pi) * np.sin(v * np.pi) * s_
            k.grid([[V(A[0] + (B_[0] - A[0]) * u, B_[1] - off + swell((z - z0) / (z1 - z0), u, 1), z) for u in np.linspace(0, 1, 7)] for z in Zs], 'sheet', 50, flip=True, grain=2)
            for s, x in ((1, B_[0]), (-1, A[0])): k.grid([[V(x - s * off + s * swell((z - z0) / (z1 - z0), v, 1.4), A[1] - .012 + (B_[1] - A[1] + .012) * v, z) for v in np.linspace(0, 1, 5)] for z in Zs], 'sheet', 50, flip=s < 0, grain=2)
        with k.fine(.6): k.grid([[V(A[0] + (B_[0] - A[0]) * u, A[1] - .012, z) for u in (0, .5, 1)] for z in (z0, z1)], 'sheet', 50, grain=2)
        if i:                                                                                                             # rivets on both sides of the lap
            for z in (cut[i] - .0055,): k.box((0, B_[1] - .0004, z), (B_[0] - A[0], .0014, .017), 'sheet', .0004, 0); [k.box((s * (B_[0] - .0004), (A[1] + B_[1]) / 2, z), (.0014, B_[1] - A[1], .017), 'sheet', .0004, 1) for s in (-1, 1)]
            [rivet((x, B_[1] - .0011, cut[i] - .0055), (0, -1, 0)) for x in np.linspace(-.325, .325, 14)]; [rivet((s * (B_[0] - .0011), y, cut[i] - .0055), (-s, 0, 0)) for s in (-1, 1) for y in np.linspace(.965, 1.325, 7)]
    for s in (-1, 1):                                                                                                     # angle along the upper corners, and up the back
        with k.fine(1.3): k.box((s * (B_[0] - .011), B_[1] - .0007, (A[2] + B_[2]) / 2), (.022, .0016, L), 'angle', .0005, 2); k.box((s * (B_[0] - .0007), B_[1] - .011, (A[2] + B_[2]) / 2), (.0016, .022, L), 'angle', .0005, 2)
        for z in np.arange(A[2] + .05, B_[2] - .02, .115): rivet((s * (B_[0] - .012), B_[1] - .0015, z), (0, -1, 0), .0030); rivet((s * (B_[0] - .0015), B_[1] - .012, z + .05), (-s, 0, 0), .0030)
        k.box((s * (B_[0] - .010), (A[1] + B_[1]) / 2, A[2] + .0007), (.020, B_[1] - A[1], .0016), 'angle', .0005, 1); [rivet((s * (B_[0] - .010), y, A[2] + .0015), (0, 0, 1), .0030) for y in np.linspace(.96, 1.32, 6)]
        # the runner the tray rolls on
        k.box((s * .3490, .930, (A[2] + B_[2]) / 2), (.012, .034, L), 'runner', .002, 2); k.box((s * .3400, .9145, (A[2] + B_[2]) / 2), (.028, .004, L), 'runner', .001, 2); k.box((s * .3410, .9455, (A[2] + B_[2]) / 2), (.024, .003, L), 'runner', .001, 2)
        for z in np.arange(A[2] + .12, B_[2], .30): k.rod((s * .3300, .930, z), (s * .3425, .930, z), .0125, 'rubber', 14, .002); k.rod((s * .3285, .930, z), (s * .3310, .930, z), .0050, 'rivet', 8); rivet((s * .3425, .941, z + .06), (-s, 0, 0), .0032)
    # what fills the opening round the box, seen when the door is open and you are not in there yet
    with k.fine(.8): [k.box((x, y, B_[2] - .003), (w, h, .0046), 'angle', .001, 0 if w > h else 1) for x, y, w, h in ((0, 1.3755, .80, .061), (0, .845, .80, .096), (.3705, 1.119, .031, .452), (-.3705, 1.119, .031, .452))]; [rivet((x, y, B_[2] - .0005), (0, 0, 1)) for x in np.linspace(-.32, .32, 6) for y in (1.372, .870)]
    # the back: a grating, and nothing to see behind it
    g0, g1, y0, y1 = -.155, .155, 1.145, 1.275; zb = A[2]
    for a, b, c, d in ((A[0], g0, A[1] - .012, B_[1]), (g1, B_[0], A[1] - .012, B_[1]), (g0, g1, A[1] - .012, y0), (g0, g1, y1, B_[1])): k.grid([[V(x, y, zb) for y in (c, d)] for x in np.linspace(a, b, 4)], 'sheet', 50, grain=0)
    k.trim([(g0, y0), (g1, y0), (g1, y1), (g0, y1)], [(-.016, zb), (-.016, zb + .0020), (.0, zb + .0030), (.003, zb + .001), (.003, zb - .012), (.0, zb - .012)], 'angle', True, 40); [rivet((x, y, zb + .0022), (0, 0, 1), .0034) for x in (g0 - .009, 0, g1 + .009) for y in (y0 - .009, y1 + .009)]
    for i, y in enumerate(np.arange(y0 + .010, y1, .0165)):
        if i == 4: k.box(((g0 + g1) / 2 + .01, y - .005, zb - .010), (g1 - g0 - .02, .0012, .016), 'angle', .0003, 0, R('z', -.055) @ R('x', .95)); continue
        k.box(((g0 + g1) / 2, y, zb - .008), (g1 - g0, .0012, .016), 'angle', .0003, 0, R('x', .75))
    k.box((0, 1.21, zb - .055), (.32, .14, .004), 'gap', 0)
    # the lamp in its cage
    at_ = V(.20, B_[1] - .045, -2.58)
    with k.at(T(*at_)):
        k.lathe([(.0, .0452), (.052, .0452), (.052, .041), (.046, .036), (.044, .027), (.030, .024), (.0195, .0225), (.0185, .012), (.0, .012)], 'iron', 26, 40); [k.bolt((np.cos(a) * .0485, .0408, np.sin(a) * .0485), (0, -1, 0), .0032, 'rivet') for a in (.6, 2.7, 4.8)]
        for i in range(6): a = i * np.pi / 3; o = V(np.cos(a), 0, np.sin(a)); k.tube(curve([o * .0385 + V(0, .029, 0), o * .0400 + V(0, .012, 0), o * .0385 + V(0, -.012, 0), o * .0300 + V(0, -.030, 0), o * .0120 + V(0, -.0400, 0), V(0, -.0415, 0)], 3), .0017, 'wire', 6)
        for y, q in ((.010, .0402), (-.014, .0382)): k.tube([V(np.cos(a) * q, y, np.sin(a) * q) for a in np.arange(22) / 22 * 2 * np.pi], .0014, 'wire', 5, closed=True)
        k.rod((0, -.0385, 0), (0, -.0435, 0), .0050, 'wire', 8)
    cz = B_[2] - .02; k.tube(curve([at_ + V(.040, .036, .012), V(.275, B_[1] - .0085, -2.50), V(.300, B_[1] - .0085, -2.44), V(.302, B_[1] - .0085, -2.36)], 4), .0065, 'pipe', 8); k.rod((.302, B_[1] - .0085, -2.36), (.302, B_[1] - .0085, cz), .0065, 'pipe', 8)
    for z in (-2.28, -1.95, -1.60): k.box((.302, B_[1] - .0015, z), (.040, .0022, .012), 'angle', .0006, 0); k.tube([V(.302 + .0085 * np.cos(a), B_[1] - .0085 + .0085 * np.sin(a), z) for a in np.linspace(-.3, -2.84, 7)], .0013, 'angle', 5, flat=3.5); [rivet((.302 + q, B_[1] - .0026, z), (0, -1, 0), .0026) for q in (-.015, .015)]
    k.box((.302, B_[1] - .016, cz), (.046, .030, .034), 'iron', .003); k.rod((.302, B_[1] - .018, cz + .015), (.302, B_[1] - .018, cz + .030), .0060, 'rivet', 10)                                               # the switch the door leans on
    # the mouth, with its seal
    for s in (-1, 1): k.box((s * (B_[0] - .002), (A[1] + B_[1]) / 2, B_[2] + .006), (.010, B_[1] - A[1] + .02, .022), 'rubber', .003, 1)
    k.box((0, B_[1] - .002, B_[2] + .006), (B_[0] - A[0], .010, .022), 'rubber', .003, 0); k.box((0, A[1] - .012, B_[2] + .006), (B_[0] - A[0], .010, .022), 'rubber', .003, 0)
    # the tray: goes with you
    with k.node('tray'), k.at(T(0, .905, .86)):
        k.grid([[V(x, -.0002 - .004 * np.cos(x / .33 * np.pi / 2) * np.cos(z / 1.14 * np.pi / 2), z) for x in np.linspace(-.335, .335, 7)] for z in np.linspace(-1.14, 1.14, 9)], 'pan', 50, grain=2); P = [(-.336, -1.14), (.336, -1.14), (.336, 1.14), (-.336, 1.14)]
        for i in range(4):                                                                                                # a rolled edge
            a, b = V(P[i][0], 0, P[i][1]), V(P[(i + 1) % 4][0], 0, P[(i + 1) % 4][1]); f = (b - a) / np.linalg.norm(b - a); o = V(f[2], 0, -f[0]); prof = [(-.002, -.001), (.004, .002), (.008, .010), (.011, .0175), (.0165, .0195), (.0215, .0170), (.0225, .008), (.0215, -.016), (.0195, -.0175), (.0190, .006)]; k.grid([[q + o * u + f * e * u + V(0, v, 0) for u, v in prof] for q, e in ((a, -1), (b, 1))], 'pan', 60)
        for s in (-1, 1): k.box((s * .345, -.026, 0), (.016, .022, 2.26), 'runner', .002, 2); k.tube(curve([V(s * .16, -.012, 1.162), V(s * .16, -.012, 1.195), V(s * .13, -.012, 1.212), V(0, -.012, 1.214)], 3), .0085, 'steel', 9)
        [k.bolt((s * .354, .003, z), (s, 0, 0), .0040, 'rivet') for s in (-1, 1) for z in np.arange(-1.05, 1.1, .21)]
    base = sheeted(); k.bake('morgue_drawer', 2048, dict(sheet=rusted(base, tree, .008, .09), angle=rusted(sheeted((.33, .35, .345), .8), tree, .007, .04), rivet=tin((.33, .335, .32), .45), runner=rusted(tin((.29, .29, .28), .35), tree, .010, .02), iron=paint((.20, .22, .20), .8, (.10, .09, .08), 1., .5, 0, 1.2), wire=iron((.13, .12, .11), .75), pipe=tin((.33, .33, .32), .5), rubber=rubber((.030, .029, .028), .7), steel=steel((.42, .425, .41), .8), pan=sheeted((.36, .385, .385), .7, False), gap=flat((.004, .004, .004), .98, 0, 0)), 44, .008, .16,
        eyes=[(x, y, z) for x in (-.2, 0, .2) for y in (.97, 1.12, 1.25) for z in (-3.62, -3.30, -3.0, -2.5, -2.0, -1.5)], away=.6, loose=('tray',))

# ---------------------------------------------------------------- everything else in the room
def door_sign(im, d): W, H = im.size; d.rectangle((0, 0, W, H), fill=(206, 200, 176)); d.rectangle((10, 10, W - 10, H - 10), outline=(130, 30, 24), width=7); write_lines(d, W, [(62, 'WAY OUT', 62, (130, 30, 24), 'Sans'), (116, 'KEEP THESE DOORS SHUT', 26, (40, 36, 32), 'Sans')])
def dial(im, d):
    W, H = im.size; c = W / 2; d.rectangle((0, 0, W, H), fill=(198, 192, 168))
    for i in range(60): a = i / 60 * 6.28318; q = .84 if i % 5 else .78; d.line((c + np.sin(a) * c * q, c - np.cos(a) * c * q, c + np.sin(a) * c * .90, c - np.cos(a) * c * .90), fill=(30, 28, 26), width=3 if i % 5 else 7)
    [d.text((c + np.sin(i / 12 * 6.28318) * c * .62, c - np.cos(i / 12 * 6.28318) * c * .62), str(i), fill=(30, 28, 26), font=letters(50, True, 'Sans'), anchor='mm') for i in range(1, 13)]; d.text((c, c * .66), 'Standard', fill=(70, 60, 50), font=letters(22), anchor='mm')
def board(im, d):
    """Who is in, and who has gone. Nine has been rubbed out more often than the others."""
    from PIL import ImageFont
    W, H = im.size; r = np.random.RandomState(5); f = ImageFont.truetype(os.path.join(HERE, '..', 'art', 'covered_by_your_grace.ttf'), 50); d.rectangle((0, 0, W, H), fill=(34, 42, 38)); [d.ellipse((x, y, x + q, y + q * .4), fill=tuple(int(38 + 16 * r.rand()) for _ in range(3))) for x, y, q in zip(r.rand(90) * W, r.rand(90) * H, r.uniform(40, 220, 90))]
    ink = lambda: tuple(int(q * r.uniform(.72, 1)) for q in (214, 214, 204)); d.text((W / 2, 40), 'COLD STORE', fill=(196, 190, 170), font=letters(42, True, 'Sans'), anchor='mm'); [d.line((x, 78, x, H - 16), fill=(150, 150, 140), width=2) for x in (W // 2, 92, W // 2 + 92, W // 2 - 110, W - 110)]; d.line((16, 78, W - 16, 78), fill=(150, 150, 140), width=2)
    for i in range(18):
        x, y = (W // 2) * (i // 9), 108 + (i % 9) * 52; d.text((x + 50, y), str(i + 1), fill=ink(), font=f, anchor='mm')
        if i == 8: [d.ellipse((x + 100 + a, y - 26 + b, x + 230 + a, y + 20 + b), fill=(74, 82, 76)) for a, b in ((0, 0), (60, 8), (120, -4))]; continue
        if r.rand() < .72: z = [x + 118]; [d.line([(z[0] + j * 13, y + r.uniform(-15, 12)) for j in range(int(r.uniform(5, 13)))], fill=ink(), width=4, joint='curve')]; d.line((x + W // 2 - 84, y, x + W // 2 - 70, y + 14, x + W // 2 - 44, y - 18), fill=ink(), width=5)
def film(im, d):
    """A chest, held up to a light that no longer works."""
    W, H = im.size; yy, xx = np.mgrid[:H, :W]; u, v = (xx / W - .5) * 2, yy / H; a = np.full((H, W), .10); lung = lambda cx: np.exp(-(((u - cx) / .30) ** 2 + ((v - .48) / .30) ** 2) ** 2); body = np.exp(-(np.abs(u) / .86) ** 8) * step(.02, .16, v); a = .10 + .40 * body - .30 * (lung(-.40) + lung(.38)) + .28 * np.exp(-(u / .075) ** 2) * (.75 + .25 * np.sin(v * 95)) + .24 * np.exp(-(((u - .14) / .26) ** 2 + ((v - .64) / .15) ** 2))
    for i in range(9):
        for s in (-1, 1): c = .15 + .072 * i + .20 * (np.abs(u)) ** 1.6 - .045 * np.sin(np.abs(u) * 3); a += .15 * np.exp(-((v - c) / .013) ** 2) * (u * s > .05) * (np.abs(u) < .80)
    a += .16 * np.exp(-((v - .115 - .10 * np.abs(u)) / .018) ** 2) * (np.abs(u) < .7); im.paste(__import__('PIL.Image', fromlist=['x']).fromarray(np.round(clamp(np.stack([a * .72, a * .86, a * .92], -1), 0, 1) * 255).astype(np.uint8))); d.text((W - 40, 34), 'R', fill=(200, 214, 214), font=letters(40, True, 'Sans'), anchor='mm'); d.text((60, H - 24), 'No. 9', fill=(180, 196, 196), font=letters(24, True, 'Sans'), anchor='mm')
def scale_(im, d): W, H = im.size; c = W / 2; d.rectangle((0, 0, W, H), fill=(196, 190, 168)); [d.line((c + np.sin(a) * c * .74, c - np.cos(a) * c * .74, c + np.sin(a) * c * .9, c - np.cos(a) * c * .9), fill=(30, 28, 26), width=5) for a in np.arange(20) / 20 * 6.28318]; [d.text((c + np.sin(i / 10 * 6.28318) * c * .54, c - np.cos(i / 10 * 6.28318) * c * .54), str(i), fill=(30, 28, 26), font=letters(38, True, 'Sans'), anchor='mm') for i in range(10)]; d.line((c, c, c + 14, 40), fill=(150, 30, 20), width=8)
def label(word, bg=(196, 184, 146), ink=(46, 34, 26)): return image((256, 128, lambda im, d: (d.rectangle((0, 0, 256, 128), fill=bg), [(d.rectangle((x + 10, 14, x + 118, 114), outline=ink, width=3), d.text((x + 64, 50), word, fill=ink, font=letters(26), anchor='mm'), d.text((x + 64, 88), 'POISON', fill=(150, 30, 20), font=letters(20, True, 'Sans'), anchor='mm')) for x in (0, 128)])), .6, .7)
def pipe(k, a, b, r_, mat, joints=(), clips=(), top=HIGH):
    a, b = V(*a), V(*b); f = (b - a) / np.linalg.norm(b - a); k.rod(a, b, r_, mat, 14, .001)
    for t in joints: p = a + f * t; k.rod(p - f * .032, p + f * .032, r_ * 1.16, 'joint', 14, .004); k.rod(p - f * .046, p - f * .032, r_ * 1.34, 'joint', 8, .003); k.rod(p + f * .032, p + f * .046, r_ * 1.34, 'joint', 8, .003)
    for t in clips:                                                                                                      # a ring in two halves, on a threaded rod from the ceiling
        p = a + f * t; s = np.cross(f, V(0, 1, 0)); k.tube([p + (r_ + .004) * (np.cos(q) * s + np.sin(q) * V(0, 1, 0)) for q in np.arange(16) / 16 * 2 * np.pi], .0042, 'joint', 6, closed=True, flat=1., up=f); [k.box(p + s * e * (r_ + .013), (.020, .012, .020), 'joint', .002) for e in (-1, 1)]; k.rod(p + V(0, r_, 0), V(p[0], top, p[2]), .0055, 'joint', 7); k.rod(V(p[0], top - .010, p[2]), V(p[0], top, p[2]), .026, 'joint', 12, .002)
def room(*only):
    """In two sets: what is built in, and the things. Each keeps the light off the other."""
    k = Kit(); r = np.random.RandomState(9); cut = []; part = lambda name: cut.append((len(k.parts), name)); part('morgue_room')
    # ---- the grid the ceiling tiles lie in, one or two of them gone
    with k.fine(.45):
        for x in GX: k.box((x, HIGH - .004, (Z0 + Z1) / 2), (.024, .010, Z1 - Z0), 'bar', .001, 2)
        for z in GZ:
            for a, b in zip((X0, *GX), (*GX, X1)): k.box(((a + b) / 2, HIGH - .0035, z), (b - a - .024, .009, .024), 'bar', .001, 0)
        for x in (X0 + .011, X1 - .011): k.box((x, HIGH - .004, (Z0 + Z1) / 2), (.022, .009, Z1 - Z0), 'bar', .001, 2)
        for z in (Z0 + .011, Z1 - .011): k.box(((X0 + X1) / 2, HIGH - .004, z), (X1 - X0, .009, .022), 'bar', .001, 0)
    for i, j in GONE:                                                                                                    # what is above it: a joist, laths, an old wire that hangs out
        x0, x1, z0, z1 = (([X0, *GX, X1])[i], ([X0, *GX, X1])[i + 1], ([Z0, *GZ, Z1])[j], ([Z0, *GZ, Z1])[j + 1]); xm, zm = (x0 + x1) / 2, (z0 + z1) / 2
        with k.fine(.7):
            for a, b in ((V(x0, 0, z0), V(x1, 0, z0)), (V(x1, 0, z0), V(x1, 0, z1)), (V(x1, 0, z1), V(x0, 0, z1)), (V(x0, 0, z1), V(x0, 0, z0))): k.grid([[q + V(0, y, 0) for y in (HIGH, HIGH + .30)] for q in (a, b)], 'soot', 40)
            [k.box((xm, HIGH + .29, z0 + (q + .5) * (z1 - z0) / 9), (x1 - x0, .012, .050), 'lath', .002, 0) for q in range(9)]; k.box((xm + .10, HIGH + .19, zm), (.055, .17, z1 - z0), 'lath', .004, 2)
        k.tube(curve([V(xm - .20, HIGH + .27, zm - .1), V(xm - .16, HIGH + .10, zm - .05), V(xm - .08, HIGH - .06, zm + .02), V(xm - .03, HIGH - .19, zm + .05), V(xm - .05, HIGH - .27, zm + .055)], 5), .0042, 'rubber', 6); k.rod((xm - .05, HIGH - .268, zm + .055), (xm - .051, HIGH - .285, zm + .056), .0018, 'copper', 5)
        crumple(k, (xm + .02, HIGH + .075, zm + .17), (.20, .055, .09), 'lag', r, 14, 10, .3)
    # ---- pipes, where the old ones were
    pipe(k, (X0, 2.55, -.55), (X1, 2.55, -.55), .040, 'lead', (), (.70, 2.60, 4.30))
    for a, b in ((-2.09, -.62), (-.50, .92), (1.44, 2.89)):                                                              # lagging, in lengths, with tin bands
        n = int((b - a) / .055); k.tube([V(q, 2.55 + .0025 * np.sin(q * 41), -.55 + .002 * np.cos(q * 33)) for q in np.linspace(a, b, n)], .0565 + .0022 * r.rand(n) * np.r_[0, np.ones(n - 2), 0], 'lag', 14); [k.rod((q, 2.55, -.55), (q + .016, 2.55, -.55), .0600, 'tin', 14, .001) for q in np.arange(a + .16, b - .05, .34)]
    crumple(k, (-.575, 2.500, -.545), (.045, .030, .030), 'lag', r, 9, 7, .35); k.tube(curve([V(.95, 2.50, -.53), V(.97, 2.44, -.525), V(.955, 2.39, -.52), V(.975, 2.345, -.53)], 3), .010, 'lag', 6, flat=.25)
    pipe(k, (X0, 2.62, -.72), (X1, 2.62, -.72), .030, 'rusty', (.62, 1.95, 3.4, 4.5), (1.20, 3.0)); pipe(k, (1.35, 2.58, WZ), (1.35, 2.58, Z1), .042, 'green', (.79, 2.2, 3.9), (1.6, 3.1, 4.7)); k.rod((1.35, 2.565, -.62), (1.35, 2.565, -.48), .058, 'joint', 14, .006)
    with k.at(T(.33, 2.62, -.72)): k.rod((0, -.035, 0), (0, .035, 0), .040, 'joint', 14, .008); k.rod((0, -.030, 0), (0, -.105, 0), .017, 'joint', 12); k.rod((0, -.050, 0), (0, -.064, 0), .027, 'joint', 6, .003); k.rod((0, -.105, 0), (0, -.150, 0), .0065, 'joint', 8); k.tube([V(.058 * np.cos(a), -.138 + .0035 * np.sin(a * 5), .058 * np.sin(a)) for a in np.arange(30) / 30 * 2 * np.pi], .0070, 'red', 8, closed=True); [k.tube(curve([V(0, -.146, 0), V(.03 * np.cos(a), -.143, .03 * np.sin(a)), V(.056 * np.cos(a), -.138, .056 * np.sin(a))], 2), .0052, 'red', 7) for a in np.arange(5) / 5 * 6.283]
    # ---- the light that is out
    with k.at(T(-1.0, HIGH, 1.6)):
        k.box((0, -.022, 0), (.105, .044, 1.25), 'white', .006, 2)
        for s in (-1, 1): k.loft([[V(s * x, y, z) for x, y in ((.050, -.030), (.112, -.012), (.114, -.015), (.052, -.036))][::s] for z in (-.62, .62)], 'white', (True, True), 30); k.box((0, -.062, s * .607), (.135, .046, .030), 'white', .005, 0)
        for x in (-.034, .034): k.rod((x, -.064, -.590), (x, -.064, .590), .0128, 'tube', 14, .001); [k.rod((x, -.064, s * .568), (x, -.064, s * .592), .0133, 'tin', 14, .001) for s in (-1, 1)]
        [k.tube(curve([V(-.105, -.018, z), V(-.080, -.085, z), V(0, -.102, z), V(.080, -.085, z), V(.105, -.018, z)], 4), .0018, 'joint', 5) for z in np.linspace(-.55, .55, 9)]; [k.tube([V(x, y, -.58), V(x, y, .58)], .0018, 'joint', 5) for x, y in ((0, -.1035), (-.062, -.092), (.062, -.092))]
    k.rod((-1.0, HIGH - .016, 2.225), (-1.0, HIGH - .016, Z1), .0095, 'tin', 9); k.rod((-1.0, HIGH - .016, .975), (-1.0, HIGH - .016, WZ), .0095, 'tin', 9); [k.box((-1.0, HIGH - .006, z), (.045, .004, .014), 'tin', .001, 0) for z in (-.9, -.2, .5, 2.7, 3.4)]
    # ---- an extractor, in the place of one tile
    i, j = VENT; x0, x1, z0, z1 = ([X0, *GX, X1])[i], ([X0, *GX, X1])[i + 1], ([Z0, *GZ, Z1])[j], ([Z0, *GZ, Z1])[j + 1]
    with k.at(T((x0 + x1) / 2, HIGH - .012, (z0 + z1) / 2) @ R('x', np.pi / 2)):
        w = x1 - x0 - .02; k.trim([(-w / 2, -w / 2), (w / 2, -w / 2), (w / 2, w / 2), (-w / 2, w / 2)], [(0, -.012), (0, .004), (.030, .012), (.050, .008), (.056, -.012)], 'vent', True, 40); k.box((0, 0, -.05), (w, w, .004), 'gap', 0); [k.box((0, q, -.004), (w - .10, .046, .0022), 'vent', .0008, 0, R('x', .75)) for q in np.linspace(-w / 2 + .075, w / 2 - .075, 11)]; [k.bolt((a * (w / 2 - .02), b * (w / 2 - .02), .009), (0, 0, 1), .006, 'chrome') for a in (-1, 1) for b in (-1, 1)]
    # ---- the edge of the tiles and the foot of the walls
    with k.fine(.40):
        cap = [(0, 0), (.0, .046), (.006, .052), (.014, .050), (.019, .040), (.019, .008), (.015, .0)]; foot = [(0, 0), (0, .118), (.010, .120), (.014, .112), (.016, .050), (.030, .018), (.052, .004), (.054, 0)]
        for a, b, n in ((V(X1, 0, Z0), V(X1, 0, Z1), V(-1, 0, 0)), (V(X0, 0, Z1), V(X0, 0, Z0), V(1, 0, 0)), (V(X1, 0, Z1), V(X0, 0, Z1), V(0, 0, -1))):
            f = (b - a) / np.linalg.norm(b - a); L = np.linalg.norm(b - a); cuts = np.arange(0, L, .28)
            for q in cuts:
                e = min(q + .28, L)
                if abs(n[2]) and any(a[0] - e < h1 and a[0] - q > h0 for h0, h1 in ((-1.92, -.28),)): continue
                if r.rand() > .03: k.loft([[a + f * z + n * (x + .0008 * r.rand()) + V(0, TILE + y, 0) for x, y in cap] for z in (q + .0012, e - .0012)], 'cap', (True, True), 45, grain=None)
            for h0, h1 in (((0, 3.18), (4.82, L)) if abs(n[2]) else ((0, L),)): k.loft([[a + f * z + n * x + V(0, y, 0) for x, y in foot] for z in (h0, h1)], 'cove', (True, True), 45)
    k.box(((X0 + X1) / 2, .040, WZ - .012), (X1 - X0, .080, .040), 'frame', .004, 0); k.box((X0 + .025, 1.10, WZ - .010), (.050, 2.04, .030), 'frame', .003, 1); k.box((X1 - .015, 1.10, WZ - .010), (.030, 2.04, .030), 'frame', .003, 1)
    # ---- the doors at the far end, both shut
    with k.at(T(-1.10, 0, Z1) @ R('y', np.pi)):
        for s in (-1, 1): k.box((s * .785, 1.055, .010), (.070, 2.11, .090), 'frame', .006, 1)
        k.box((0, 2.115, .010), (1.64, .075, .090), 'frame', .006, 0); k.box((0, 1.04, -.030), (1.52, 2.08, .010), 'gap', 0)
        for s in (-1, 1):
            c = s * .376
            with k.at(T(c, 1.045, .012)):
                n = 28; O = rrect(.740, 2.060, .004, 6); C_ = np.array([(.135 * np.cos(q), .47 + .135 * np.sin(q)) for q in np.arctan2(O[:, 1] - .47, O[:, 0])]); k.grid([[V(x, y, .020) for x, y in np.r_[R_, R_[:1]]] for R_ in (O, C_)], 'leaf', 30, flip=True, grain=1); k.box((-s * .372, 0, 0), (.004, 2.06, .040), 'rubber', .001, 1)
                with k.at(T(0, .47, .020)): k.grid([[V(q * np.cos(a), q * np.sin(a), z) for a in np.linspace(0, 2 * np.pi, 33)] for q, z in ((.158, 0), (.157, .006), (.148, .0105), (.138, .009), (.130, .002), (.128, -.012))], 'tin', 45, flip=True); [k.bolt((np.cos(a) * .1475, np.sin(a) * .1475, .010), (0, 0, 1), .0045, 'chrome') for a in np.arange(8) / 8 * 6.283]; k.grid([[V(q * np.cos(a), q * np.sin(a), -.010) for a in np.linspace(0, 2 * np.pi, 25)] for q in (.131, .0)], 'pane', 40, flip=True)
                k.box((0, -.900, .0215), (.700, .230, .003), 'steel', .001, 0); [k.bolt((a, b, .023), (0, 0, 1), .004, 'chrome') for a in (-.335, 0, .335) for b in (-1.000, -.800)]; k.box((-s * .285, .09, .0215), (.095, .340, .003), 'steel', .001, 1); [k.bolt((-s * .285 + a, .09 + b, .023), (0, 0, 1), .0035, 'chrome') for a in (-.037, .037) for b in (-.155, .155)]
                k.box((0, -.235, .030), (.735, .150, .022), 'rubber', .006, 0); [k.box((s * .385, y, .018), (.026, .100, .030), 'steel', .003, 1) for y in (-.85, .10, .85)]
        for s in (-1, 1): k.box((s * .52, 2.030, .050), (.240, .060, .055), 'iron', .008, 0); k.tube([V(s * .46, 2.020, .080), V(s * .34, 2.035, .150), V(s * .18, 2.075, .070)], .0075, 'iron', 7)
        with k.fine(1.3): k.box((0, 2.285, .008), (.46, .165, .012), 'waysign', .002, 1)
    # ---- the clock: ten past eleven
    part('morgue_things')
    with k.at(T(.45, 2.15, Z1) @ R('y', np.pi)):
        with k.fine(1.6): k.grid([[V(q * np.cos(a), q * np.sin(a), .030) for a in np.linspace(0, 2 * np.pi, 41)] for q in (.166, .0)], 'dial', 40, flip=True, grain=2)
        k.grid([[V(q * np.cos(a), q * np.sin(a), z) for a in np.linspace(0, 2 * np.pi, 41)] for q, z in ((.182, 0), (.187, .010), (.186, .038), (.180, .046), (.170, .046), (.165, .034), (.165, .028))], 'black', 40, flip=True)
        for a, L, w in ((335., .088, .014), (60., .130, .009)):
            with k.at(R('z', -np.radians(a))): k.prism([(-w / 2, -.022), (w / 2, -.022), (w * .3, L), (0, L + .008), (-w * .3, L)], .0025, 'gap', .0006) + V(0, 0, -.036 if a > 100 else -.039)
        k.rod((0, 0, .030), (0, 0, .043), .008, 'chrome', 12)
    # ---- the slate, with chalk on its ledge
    with k.at(T(1.72, 1.74, Z1) @ R('y', np.pi)):
        with k.fine(1.2): k.box((0, 0, .012), (1.24, .74, .010), 'black', 0); k.add([V(-.61, -.36, .0175), V(.61, -.36, .0175), V(.61, .36, .0175), V(-.61, .36, .0175)], [(0, 1, 2), (0, 2, 3)], 'slate', 40, 1)
        k.trim([(-.64, -.39), (.64, -.39), (.64, .39), (-.64, .39)], [(0, 0), (0, .022), (.008, .028), (.030, .026), (.036, .016), (.036, 0)], 'wood', True, 40); k.box((0, -.405, .040), (1.10, .014, .070), 'wood', .004, 0); [k.rod((x, -.394, .045), (x + L, -.394, .045 + q), .0055, 'chalk', 8) for x, L, q in ((-.30, .05, .008), (-.12, .03, -.01), (.22, .06, .004))]; k.box((.38, -.385, .045), (.13, .028, .045), 'wood', .004, 0); k.box((.38, -.402 + .004, .045), (.128, .010, .044), 'lag', .003, 0)
    # ---- a sink you work with your elbows, on the wall to your left
    with k.at(T(X1, 0, 2.02) @ R('y', -np.pi / 2)), k.fine(.85):
        w, d, y = .92, .50, .90; O = rrect(w, d, .05, 5); up = lambda a, b, r_, yy: [V(x, yy, z + d / 2 + .01) for x, z in rrect(a, b, r_, 5)]
        k.grid([up(w - .13, d - .13, .035, y - .0), up(w - .15, d - .15, .04, y - .020), up(w - .17, d - .17, .05, y - .165), up(w - .22, d - .22, .06, y - .190), np.repeat(V(0, y - .196, d / 2 + .01)[None], len(O), 0)], 'china', 50, True)['stay'] = True; k.grid([up(w - .13, d - .13, .035, y), up(w - .115, d - .115, .04, y + .007), up(w - .02, d - .02, .05, y + .007), up(w, d, .055, y - .003), up(w, d, .055, y - .20), up(w - .03, d - .03, .05, y - .235), up(w - .30, d - .24, .05, y - .245)], 'china', 45, True, True)
        k.box((0, y + .13, .011), (w, .25, .022), 'china', .008, 0); k.rod((0, y - .245, .26), (0, y - .33, .26), .024, 'chrome', 14); k.tube(curve([V(0, y - .33, .26), V(0, y - .46, .26), V(0, y - .53, .22), V(0, y - .46, .15), V(0, y - .40, .08), V(0, y - .40, .0)], 5), .021, 'lead', 11); [k.tube([V(s * .36, y - .235, .02), V(s * .36, y - .235, .36), V(s * .36, y - .50, .02)], .012, 'white', 8) for s in (-1, 1)]
        for s in (-1, 1): k.rod((s * .105, y + .17, .018), (s * .105, y + .17, .075), .017, 'chrome', 14); k.rod((s * .105, y + .14, .070), (s * .105, y + .205, .070), .020, 'chrome', 14, .004); k.tube(curve([V(s * .105, y + .205, .072), V(s * .118, y + .222, .10), V(s * .150, y + .226, .17), V(s * .165, y + .222, .245)], 4), np.linspace(.0085, .0110, 13), 'chrome', 9, flat=.6)
        k.rod((-.105, y + .17, .070), (.105, y + .17, .070), .013, 'chrome', 12); k.tube(curve([V(0, y + .17, .070), V(0, y + .30, .085), V(0, y + .365, .16), V(0, y + .33, .245), V(0, y + .255, .262)], 6), .0115, 'chrome', 11); k.rod((0, y + .262, .262), (0, y + .240, .263), .0145, 'chrome', 12)
        with k.at(T(.62, 1.42, 0)): k.box((0, 0, .055), (.27, .33, .11), 'white', .012, 1); k.box((0, -.160, .058), (.20, .012, .060), 'gap', .002); k.grid([[V(x, -.150 - .085 * q, .062 + .018 * np.sin(q * 3 + x * 9)) for x in np.linspace(-.09, .09, 5)] for q in np.linspace(0, 1, 5)], 'paper', 60, flip=True); k.parts.append({**k.parts[-1], 't': k.parts[-1]['t'][:, ::-1]})
        for s in (-1, 1): k.box((s * .34, 1.50, .070), (.010, .030, .14), 'white', .003, 2); k.box((s * .34, 1.44, .012), (.010, .11, .016), 'white', .003, 1)
        k.box((0, 1.520, .082), (.86, .010, .150), 'steel', .003, 0)
        for x, r_, h, m_, l in ((-.36, .040, .175, 'amber', 'phenol'), (-.265, .034, .150, 'glassy', 'spirit'), (-.18, .040, .180, 'amber', 'formal'), (-.02, .046, .120, 'white', None), (.10, .034, .165, 'glassy', None), (.29, .040, .185, 'amber', 'phenol')):
            with k.at(T(x, 1.525, .085 + r.uniform(-.015, .015)) @ R('y', r.uniform(-.5, .5) + np.pi / 2)): k.lathe([(.0, h), (r_ * .40, h), (r_ * .42, h * .93), (r_ * .40, h * .82), (r_ * .75, h * .75), (r_ * .98, h * .66), (r_, h * .58), (r_, h * .05), (r_ * .9, 0), (.0, 0)], m_, 16, 40); k.rod((0, h - .004, 0), (0, h + .018, 0), r_ * .46, 'black', 12); l and k.lathe([(r_ * 1.012, h * .55), (r_ * 1.012, h * .16)], l, 16, 60)
    # ---- the glass cupboard beside it
    with k.at(T(X1, 0, 3.10) @ R('y', -np.pi / 2)):
        w, h, d = .94, 1.86, .36; k.box((0, .10, d / 2), (w - .06, .06, d - .06), 'white', .004, 0); [k.box((s * (w / 2 - .035), .05, z), (.030, .10, .030), 'white', .004, 1) for s in (-1, 1) for z in (.04, d - .05)]; k.box((0, .13, d / 2), (w, .022, d), 'white', .006, 0); k.box((0, h, d / 2), (w + .02, .030, d + .02), 'white', .010, 0); k.box((0, h / 2 + .06, .006), (w - .01, h - .13, .010), 'inside', .001, 1); [k.box((s * (w / 2 - .008), h / 2 + .06, d / 2), (.016, h - .13, d - .01), 'white', .004, 1) for s in (-1, 1)]
        for s in (-1, 1):
            c = s * .2325
            for x in (-.215, .215): k.box((c + x, h / 2 + .06, d - .006), (.036, h - .155, .022), 'white', .004, 1)
            for y in (.170, .72, h - .045): k.box((c, y, d - .006), (.40, .052 if y != .72 else .030, .020), 'white', .004, 0)
            [k.rod((s * .458, y - .03, d + .004), (s * .458, y + .03, d + .004), .006, 'chrome', 9) for y in (.42, 1.55)]
        k.rod((.030, 1.00, d + .004), (.030, 1.00, d + .030), .008, 'chrome', 10); k.box((.030, 1.00, d + .034), (.013, .075, .010), 'chrome', .003, 1); [k.box((0, y, d / 2 - .01), (w - .04, .008, d - .05), 'steel', .001, 0) for y in (.45, .78, 1.10, 1.42)]
        jars = [(-.36, 1.424, .062, .21, 'murk'), (-.20, 1.424, .050, .17, 'murk'), (-.05, 1.424, .062, .23, 'murk'), (.13, 1.424, .045, .15, 'amber'), (.25, 1.424, .045, .15, 'amber'), (.37, 1.424, .050, .18, 'glassy'), (-.38, 1.104, .040, .15, 'amber'), (-.28, 1.104, .040, .15, 'amber'), (-.17, 1.104, .036, .13, 'glassy'), (.33, 1.104, .062, .20, 'murk')]
        for x, y, r_, h_, m_ in jars:
            with k.at(T(x, y, .17 + r.uniform(-.03, .04))): k.lathe([(.0, h_), (r_ * .92, h_), (r_ * .95, h_ * .96), (r_ * .90, h_ * .92), (r_, h_ * .86), (r_, .008), (r_ * .93, 0), (.0, 0)] if m_ == 'murk' else [(.0, h_), (r_ * .42, h_), (r_ * .42, h_ * .82), (r_ * .95, h_ * .68), (r_, h_ * .6), (r_, 0), (.0, 0)], m_, 18, 40); m_ == 'murk' and k.rod((0, h_, 0), (0, h_ + .012, 0), r_ * .98, 'black', 18, .003)
        for x in (-.02, .10, .21): k.box((x, 1.128, .16), (.075, .048, .20), 'steel', .006, 2)
        with k.at(T(-.22, .784, .17)): k.lathe([(.125, .085), (.130, .088), (.132, .084), (.122, .010), (.105, .0), (.0, .0)], 'white', 26, 40); k.lathe([(.0, .012), (.100, .014), (.118, .040), (.125, .085)], 'white', 26, 40)['stay'] = True
        with k.at(T(.20, .784, .17)): [k.box((.0, .014 + .026 * q, 0), (.30 - .01 * q, .024, .20), 'linen', .010, 0, R('y', .03 * (q - 1.5))) for q in range(5)]
        [k.box((x, .50 + .02 * (q % 2), .17), (.20, .10 + .04 * (q % 2), .24), 'steel' if q % 2 else 'linen', .012, 0) for q, x in enumerate((-.30, -.02, .28))]
    # ---- the wall to your right: a light box with a chest on it, aprons
    with k.at(T(X0, 1.78, .60) @ R('y', np.pi / 2)):
        k.box((0, 0, .045), (.96, .62, .090), 'white', .012, 0); k.box((0, .010, .0905), (.90, .50, .003), 'opal', .001, 0); k.box((0, .262, .098), (.92, .030, .018), 'tin', .004, 0); [k.box((x, .245, .108), (.030, .040, .006), 'chrome', .002, 1) for x in (-.36, -.08, .20)]; k.rod((.42, -.285, .088), (.42, -.285, .104), .008, 'black', 10)
        with k.fine(1.4): k.add([V(-.40, -.22, .0935), V(-.04, -.225, .0975), V(-.045, .255, .0945), V(-.405, .260, .0930)], [(0, 1, 2), (0, 2, 3)], 'film', 40, 1)
        k.tube(curve([V(.44, -.30, .03), V(.45, -.42, .012), V(.45, -.75, .010), V(.45, -1.30, .010)], 4), .0055, 'rubber', 6)
    with k.at(T(X0, 0, 2.75) @ R('y', np.pi / 2)):
        k.box((0, 1.98, .012), (1.10, .085, .024), 'wood', .005, 0); [k.tube(curve([V(x, 1.985, .024), V(x, 1.980, .070), V(x, 1.995, .092), V(x, 2.020, .094)], 4), .0050, 'chrome', 7) for x in (-.42, -.14, .14, .42)]
        for x, L, m_ in ((-.42, 1.16, 'apron'), (.14, 1.10, 'apron2')):
            rows, n = 13, 17; P = []
            for i in range(rows):
                v = i / (rows - 1); half = np.interp(v, (0, .05, .28, .40, 1), (.012, .080, .125, .235, .255)); P.append([V(x + half * u * (1 - .10 * v), 1.985 - L * v - .035 * u * u * (1 - v), .050 + .020 * np.sin(u * 8.2 + x * 9) * min(v * 3, 1) * (.6 + .7 * v) + .012 * np.sin(u * 17 + v * 2) * v + .018 * v) for u in np.linspace(-1, 1, n)])
            k.grid(P, m_, 60, flip=True); q = k.parts[-1]; k.parts.append({**q, 't': q['t'][:, ::-1]}); [k.tube(curve([V(x, 1.990, .088), V(x + s * .045, 1.965, .060), V(x + s * .082, 1.930, .050)], 3), .004, m_, 5) for s in (-1, 1)]
    # ---- the scale over the other table
    with k.at(T(-1.62, 0, .16)):
        k.rod((0, HIGH - .02, 0), (0, HIGH, 0), .034, 'joint', 14); k.tube([V(0, y, 0) for y in np.linspace(HIGH - .02, 2.05, 5)], .0045, 'joint', 6); k.tube([V(.016 * np.cos(a), 2.035 + .022 * np.sin(a), 0) for a in np.arange(14) / 14 * 6.283], .0035, 'chrome', 6, closed=True)
        with k.at(T(0, 1.895, 0) @ R('y', .9) @ R('x', np.pi / 2)): k.lathe([(.0, .036), (.112, .036), (.124, .030), (.128, .018), (.128, -.018), (.124, -.030), (.112, -.036), (.0, -.036)], 'white', 30, 40)
        with k.at(T(0, 1.895, 0) @ R('y', .9)):
            for s in (0, np.pi):
                with k.at(R('y', s)), k.fine(1.3): k.grid([[V(q * np.cos(a), q * np.sin(a), .0372) for a in np.linspace(0, 2 * np.pi, 31)] for q in (.111, .0)], 'weigh', 40, flip=True, grain=2)
        k.rod((0, 1.775, 0), (0, 1.735, 0), .010, 'chrome', 10); k.tube([V(.045 * np.cos(a), 1.725, .045 * np.sin(a)) for a in np.arange(16) / 16 * 6.283], .004, 'chrome', 6, closed=True); [k.rod((-.045, 1.725, 0), (.045, 1.725, 0), .004, 'chrome', 6)]
        for a in (.5, 2.6, 4.7): k.tube([V(.045 * np.cos(a), 1.725, .045 * np.sin(a)), V(.168 * np.cos(a), 1.400, .168 * np.sin(a))], .0024, 'chrome', 5)
        with k.at(T(0, 1.345, 0) @ R('z', .035)): k.lathe([(.170, .055), (.176, .058), (.179, .053), (.160, .020), (.120, .003), (.0, .0)], 'steel', 32, 45); k.lathe([(.0, .004), (.118, .007), (.156, .023), (.170, .055)], 'bloody', 32, 45)
    # ---- the other table
    part('morgue_room')
    with k.at(T(-1.62, 0, 1.1)):
        k.box((0, .853, 0), (.70, .040, 2.08), 'steel', .008, 2); O = [(-.36, -1.05), (.36, -1.05), (.36, 1.05), (-.36, 1.05)]
        for i in range(4): a, b = V(O[i][0], .882, O[i][1]), V(O[(i + 1) % 4][0], .882, O[(i + 1) % 4][1]); k.rod(a, b, .013, 'steel', 10, .001)
        k.box((0, .56, -.25), (.20, .56, .36), 'steel', .020, 1); k.box((0, .20, -.25), (.26, .22, .46), 'steel', .012, 1); k.box((0, .055, -.25), (.40, .11, .66), 'white', .012, 0); k.tube(curve([V(.0, .83, .92), V(.0, .70, .92), V(.0, .55, .75), V(0, .30, .30), V(0, .12, .10)], 5), .024, 'lead', 10); k.tube(curve([V(.30, .87, .95), V(.34, .97, .99), V(.31, 1.06, .97), V(.22, 1.08, .92), V(.18, 1.04, .89)], 5), .010, 'chrome', 9)
        k.tube(curve([V(-.20, .05, .2), V(-.32, .02, .40), V(-.24, .015, .75), V(.05, .015, .82), V(.22, .015, .60), V(.05, .015, .42), V(-.18, .03, .55)], 7), .012, 'hose', 8)
    # ---- the frame your own tray stands on
    for s in (-1, 1): k.box((s * .335, .850, .86), (.030, .050, 2.20), 'steel', .004, 2); [k.box((s * .335, .47, z), (.034, .72, .034), 'steel', .004, 1) for z in (-.10, 1.82)]; k.box((s * .335, .22, .86), (.024, .030, 1.90), 'steel', .004, 2)
    for z in (-.10, .86, 1.82): k.box((0, .845, z), (.64, .036, .030), 'steel', .004, 0)
    for x in (-.335, .335):
        for z in (-.10, 1.82): castor(k, x, z, r)
    # ---- the trolley, and what is laid out on it
    part('morgue_things')
    with k.at(T(1.55, 0, .55)):
        for x in (-.225, .225):
            for z in (-.345, .345): k.rod((x, .105, z), (x, .935, z), .0115, 'chrome', 10); castor(k, x, z, r, .075)
        for z in (-.345, .345): k.rod((-.225, .930, z), (.225, .930, z), .0095, 'chrome', 9)
        for y in (.870, .330):
            k.box((0, y + .004, 0), (.476, .010, .716), 'steel', .003, 2); O = [(-.238, -.358), (.238, -.358), (.238, .358), (-.238, .358)]
            for i in range(4): a, b = V(O[i][0], y + .018, O[i][1]), V(O[(i + 1) % 4][0], y + .018, O[(i + 1) % 4][1]); c = (a + b) / 2; k.box(c, (abs(b[0] - a[0]) + .004, .030, .0045) if i % 2 == 0 else (.0045, .030, abs(b[2] - a[2]) + .004), 'steel', .0015)
        with k.at(T(0, .8795, 0)), k.fine(1.7): tools_(k, r)
        k.box((-.05, .42, .10), (.30, .15, .34), 'linen', .02, 2)
        with k.at(T(.10, .340, -.20)): k.lathe([(.105, .20), (.110, .203), (.112, .198), (.098, .010), (.090, .0), (.0, .0)], 'white', 24, 40); k.lathe([(.0, .012), (.092, .014), (.105, .20)], 'white', 24, 40)
    part('morgue_room')
    # ---- a drain, a bucket, a mop that has not been wrung out
    with k.at(T(-.95, .003, 2.55)): k.box((0, 0, 0), (.24, .008, .24), 'iron', .002, 0); [k.box((0, .0045, q), (.17, .003, .012), 'gap', .001, 0) for q in np.linspace(-.08, .08, 7)]
    with k.at(T(2.35, 0, 1.15)): k.lathe([(.150, .285), (.155, .290), (.158, .284), (.150, .268), (.112, .012), (.106, .0), (.0, .0)], 'tin', 26, 40); k.lathe([(.0, .15), (.129, .152), (.150, .285)], 'tin', 26, 40); k.tube(curve([V(-.152, .27, 0), V(-.165, .20, .07), V(-.10, .12, .165), V(.05, .10, .18), V(.155, .19, .08), V(.152, .27, 0)], 4), .0035, 'joint', 6)
    k.rod((2.46, .20, 1.18), (2.86, 1.42, .92), .0135, 'wood', 10); crumple(k, (2.44, .175, 1.185), (.075, .055, .075), 'lag', r, 12, 9, .4)
    MAT = dict(bar=paint((.50, .49, .43), .35, (.20, .19, .17), .9, .55, 0, 1.2, .3, .3), soot=flat((.030, .028, .025), .95), lath=wood((.26, .19, .12), (.10, .07, .045), grey=.3), rubber=rubber((.030, .028, .027), .7), copper=flat((.50, .24, .11), .35, .6), lag=lagged(), lead=tin((.27, .275, .27), .25), tin=tin((.42, .42, .40), .3), rusty=iron((.10, .065, .045), .95), green=paint((.20, .29, .24), .6, (.16, .10, .07), 1., .4, .1, 1.3), joint=iron((.13, .125, .12), .7), red=paint((.36, .075, .050), .6, (.13, .10, .08), .8, .4, .1, 1.2), white=enamel((.555, .56, .51), .42), tube=glassy_((.40, .41, .385)), chrome=plated(.7), vent=paint((.42, .42, .38), .4, (.18, .16, .14), .9, .5, 0, 1.8), gap=flat((.010, .010, .010), .95, 0, .2), cap=china((.20, .27, .235), .9, .4), cove=china((.17, .185, .17), 1.3, .4),
        frame=paint((.33, .36, .325), .55, (.20, .17, .13), .6, .36, .1, 1.3), leaf=greasy(paint((.36, .405, .365), .36, (.22, .18, .13), .6, .32, .1, 1.3, .2, .8), lambda w: .9 * np.exp(-((w[:, 1] - 1.12) / .22) ** 2) * np.exp(-((w[:, 0] + 1.10) / .20) ** 2)), pane=pane((.030, .036, .038), .7), steel=steel((.44, .45, .43), .75), iron=iron(), waysign=image((720, 260, door_sign), .3, .7), dial=roundpic((560, 560, dial)), black=flat((.028, .027, .026), .38, 0, .9), slate=flatpic((1180, 700, board), 1.), wood=wood((.27, .175, .10), (.10, .062, .036), wear=.6), chalk=flat((.72, .71, .66), .95, 0, .3), china=china((.66, .66, .60), 1.1, .6), paper=flat((.52, .48, .38), .95, 0, .5), inside=enamel((.40, .41, .37), .3), opal=glassy_((.36, .375, .35)), film=flatpic((560, 740, film), .3, .22), apron=draped((.135, .085, .058)), apron2=draped((.30, .29, .235)), weigh=roundpic((420, 420, scale_)), hose=rubber((.20, .075, .055), .6), linen=cloth((.50, .50, .46), 0.), amber=glassy_((.12, .050, .014)), glassy=glassy_((.17, .20, .185)), murk=jarred(), phenol=label('Phenol'), spirit=label('Spirit', (188, 190, 170)), formal=label('Formalin', (200, 176, 120)),
        bloody=stained(steel((.44, .45, .43), .75), .55), swab=stained(cloth((.62, .60, .54), 0.), .9), gauze=stained(cloth((.36, .47, .42), 0.), .30), blade=steel((.60, .61, .59), .35), kidney=stained(enamel((.60, .60, .55), .16), .45))
    all_ = k.parts; ends = [i for i, _ in cut[1:]] + [len(all_)]; own = [next(n for (i, n), e in zip(cut, ends) if i <= q < e) for q in range(len(all_))]; tris = lambda n: np.concatenate([put(x, p['v'])[p['t']] for p, o in zip(all_, own) if o != n and len(p['t']) for x in p['xf']])
    for p in all_:                                                                                                         # what lies beyond your feet is a mesh of its own: looking back at the drawers, you do not pay for it
        if min(put(x, p['v'])[:, 2].min() for x in p['xf']) > .95: p['node'] = 'far'
    for n in only or ('morgue_room', 'morgue_things'): k.parts = [p for p, o in zip(all_, own) if o == n]; k.bake(n, 2048, MAT, 40, .010, .45, eyes=LYING, away=.35, walls=np.concatenate([room_tris(), tris(n)]))
def castor(k, x, z, r, R_=.10):
    a = r.uniform(0, 6.28)
    with k.at(T(x, 0, z) @ R('y', a)): k.rod((-.014, R_ * .42, .018), (.014, R_ * .42, .018), R_ * .42, 'rubber', 16, .004); k.rod((-.016, R_ * .42, .018), (.016, R_ * .42, .018), R_ * .16, 'chrome', 10); [k.box((s * .019, R_ * .72, .010), (.0035, R_ * .72, .026), 'joint', .001, 1) for s in (-1, 1)]; k.box((0, R_ * 1.05, .004), (.042, .008, .042), 'joint', .002)
def tools_(k, r):
    """Laid out on a green cloth by somebody careful."""
    n = 11; m = 15; k.grid([[V(-.205 + .41 * i / (n - 1) + .004 * np.sin(j), .0022 + .0016 * fbm(V(i * .5, j * .5, 3)[None], 3)[0], -.33 + .50 * j / (m - 1) + .006 * np.sin(i * 1.3)) for j in range(m)] for i in range(n)], 'gauze', 60, flip=True); y = .0062
    def rings(z, w): [k.tube([V(s * (w + .010) + .0125 * np.cos(a), y, z + .0155 * np.sin(a)) for a in np.arange(14) / 14 * 6.283], .0024, 'blade', 6, closed=True) for s in (-1, 1)]
    def clamp_(L=.17, w=.008):
        rings(L * .5, w)
        for s in (-1, 1): k.tube(curve([V(s * (w + .003), y, L * .5 - .014), V(s * .006, y, L * .10), V(-s * .0012, y + s * .001, -L * .12), V(-s * .0030, y, -L * .28), V(-s * .0012, y, -L * .48)], 4), np.linspace(.0026, .0014, 17), 'blade', 6)
        k.rod((0, y - .002, -L * .12), (0, y + .0045, -L * .12), .0042, 'blade', 9)
    for x, a, f in ((-.165, .02, 's'), (-.130, -.03, 's'), (-.090, .04, 'c'), (-.040, -.02, 'c'), (.010, .05, 'c'), (.060, -.04, 'c')):
        with k.at(T(x, 0, -.20 + r.uniform(-.01, .01)) @ R('y', a)):
            if f == 's': k.box((0, y, .035), (.0095, .0045, .105), 'blade', .0015, 2); k.loft([[V(-.0042, y - .0007, -.018), V(.0042, y - .0007, -.018), V(.0042, y + .0007, -.018), V(-.0042, y + .0007, -.018)], [V(-.0042, y - .0006, -.040), V(.0050, y - .0004, -.036), V(.0050, y + .0004, -.036), V(-.0042, y + .0006, -.040)], [V(-.0040, y - .0002, -.056), V(-.0030, y - .0002, -.055), V(-.0030, y + .0002, -.055), V(-.0040, y + .0002, -.056)]], 'blade', (True, True), 40)
            else: clamp_(r.uniform(.15, .19), .007 + .003 * r.rand())
    with k.at(T(.150, 0, -.18) @ R('y', .06)):                                                                          # the saw
        k.box((0, y + .020, -.065), (.0012, .042, .23), 'blade', .0003, 2); k.box((0, y + .0415, -.065), (.0050, .0045, .23), 'steel', .001, 2); [k.box((0, y - .001, q), (.0012, .0035, .0030), 'blade', .0002, 1) for q in np.arange(-.176, .046, .0062)]; k.loft([[V(.0105 * np.cos(a) * s, y + .021 + .021 * np.sin(a) * s, z) for a in np.arange(10) / 10 * 6.283] for z, s in ((.050, .85), (.065, 1.0), (.105, .80), (.150, 1.05), (.165, .7))], 'black', (True, True), 60)
    with k.at(T(-.10, 0, .015) @ R('y', 1.45)):                                                                         # rib shears
        for s in (-1, 1): k.tube(curve([V(s * .032, y + .002, .150), V(s * .020, y + .002, .085), V(s * .004, y + .002, .012), V(-s * .006, y + .002, -.020), V(-s * .012, y + .002, -.055), V(-s * .003, y + .002, -.090)], 4), np.r_[np.linspace(.0058, .0050, 13), np.linspace(.0062, .0018, 8)], 'blade', 8)
        k.rod((0, y - .004, 0), (0, y + .010, 0), .0075, 'blade', 10)
    def dish(cx, cz, turn, inside):                                                                                     # a kidney dish
        with k.at(T(cx, .0045, cz) @ R('y', turn)):
            O = lambda s, y_: [V((.115 * np.cos(a)) * s, y_, (.055 * np.sin(a) - .030 * np.cos(2 * a) + .022) * s) for a in np.arange(26) / 26 * 2 * np.pi]; k.grid([O(1., .044), O(1.03, .046), O(1.035, .043), O(.90, .006), O(.84, .0), O(0., .0)], 'kidney', 45, True, True); k.grid([O(1., .044), O(.90, .010), O(.84, .004), O(0., .003)], inside, 45, True)
    dish(.075, .075, .25, 'bloody'); [crumple(k, (.075 + a, .020, .072 + b), (.022, .012, .020), 'swab', r, 10, 7, .4) for a, b in ((-.045, .0), (.0, .008), (.035, -.008))]
    dish(-.075, .215, -.15, 'kidney'); k.rod((-.13, .016, .215), (-.035, .022, .235), .0070, 'glassy', 10); k.rod((-.035, .022, .235), (-.018, .023, .2385), .0025, 'blade', 6); k.rod((-.018, .023, .2385), (.010, .0245, .244), .0006, 'blade', 5); k.rod((-.13, .016, .215), (-.158, .0145, .209), .0030, 'blade', 6); k.rod((-.160, .0143, .2088), (-.163, .0140, .208), .0085, 'blade', 10)
    for x, z, r_, h, m_, l in ((.165, .255, .034, .145, 'amber', 'phenol'), (.090, .275, .028, .110, 'glassy', 'spirit')):
        with k.at(T(x, .001, z) @ R('y', .3 + r.rand())): k.lathe([(.0, h), (r_ * .40, h), (r_ * .42, h * .93), (r_ * .40, h * .82), (r_ * .75, h * .75), (r_ * .98, h * .66), (r_, h * .58), (r_, h * .05), (r_ * .9, 0), (.0, 0)], m_, 18, 40); k.rod((0, h - .004, 0), (0, h + .016, 0), r_ * .46, 'black', 12); k.lathe([(r_ * 1.012, h * .55), (r_ * 1.012, h * .16)], l, 18, 60)

# paint for these
def glassy_(tone):
    """Glass that you cannot see into: dark at the heart, light where it turns away."""
    tone = np.asarray(tone, float)
    def c(g): p = _o(g); d = step(.52, .80, fbm(p * 30, 4)) * .5 + .25 * clamp(g.n[:, 1], 0, 1); C = tone * (.75 + .5 * fbm(p * 7, 3))[:, None]; C = mix(C, (.24, .22, .18), d * .55); C, r = _grime(g, C, .10 + .6 * d, .8); return C, clamp(r, .06, 1), np.zeros(len(p))
    return c, None
def jarred():
    def c(g):
        v = g.q[:, 2] / np.maximum(g.half[:, 2], 1e-6); f = fbm(g.q * 38 + g.seed[:, None] * 60, 4); liquid = step(.72, .69, v); C = mix(np.tile((.34, .35, .32), (len(v), 1)), mix(np.tile((.30, .24, .085), (len(v), 1)), (.16, .12, .045), step(.3, -.9, v)), liquid); thing = step(.47, .56, f + .30 * (1 - np.abs(v + .15)) - .10) * liquid; C = mix(C, (.50, .37, .26), thing * .75); C = mix(C, (.24, .10, .07), thing * step(.55, .7, fbm(g.q * 90 + 5, 3)) * .6); C, r = _grime(g, C, np.full(len(v), .10), .8); return C, clamp(r, .06, 1), np.zeros(len(v))
    return c, None
def stained(m, k=.5):
    """The same stuff after use."""
    def c(g): C, r, z = m[0](g); a = fbm(g.w * 21 + 3, 4); b = fbm(g.w * 90 + 9, 3); w = step(.66 - .30 * k, .72 - .30 * k, a + .10 * (b - .5)); e = np.exp(-((a + .10 * (b - .5) - (.69 - .30 * k)) / .010) ** 2); C = mix(C, mix(np.tile((.17, .022, .012), (len(C), 1)), (.075, .012, .008), step(.4, .7, b)), w * .88); return mix(C, (.10, .018, .010), e * .7), clamp(r + .12 * w, .08, 1), z * (1 - w)
    return c, m[1]
def draped(tone):
    """Rubber cloth, wiped down but never well."""
    B = rubber(tone, .35)
    def c(g): C, r, z = B[0](g); run = step(.55, .80, fbm(g.w * V(34, 2.4, 34) + 8, 4)); C = mix(C, C * V(.45, .30, .25), run * .7); C = mix(C, (.13, .022, .014), step(.62, .70, fbm(g.w * V(16, 9, 16) + 2, 4)) * step(1.5, 1.2, g.w[:, 1]) * .75); return C, clamp(.42 + .2 * fbm(_o(g) * 20, 3) - .1 * run, .1, 1), z
    return c, lambda g: .0010 * fbm(g.w * 24, 3)
def flatpic(img, rough=.7, shine=None):
    """A picture on a flat face that looks along z, upright."""
    from PIL import Image, ImageDraw
    W, H, f = img; im = Image.new('RGB', (W, H)); f(im, ImageDraw.Draw(im)); A_ = np.asarray(im, float) / 255.
    def c(g): u, v = .5 + .5 * g.q[:, 1] / g.half[:, 1], .5 - .5 * g.q[:, 2] / g.half[:, 2]; C = np.stack([map_coordinates(A_[..., i], [clamp(v * H - .5, 0, H - 1), clamp(u * W - .5, 0, W - 1)], order=1) for i in range(3)], -1); a = fbm(g.w * 30, 4); C = C * (.80 + .3 * a)[:, None]; C, r = _grime(g, C, np.full(len(u), shine or rough), .7); return C, r, np.zeros(len(u))
    return c, None
def roundpic(img):
    """A dial: a picture on a disc that faces z."""
    from PIL import Image, ImageDraw
    W, H, f = img; im = Image.new('RGB', (W, H)); f(im, ImageDraw.Draw(im)); A_ = np.asarray(im, float) / 255.
    def c(g): x, y = g.q[:, 0], g.q[:, 1]; r_ = g.half.max(1); u, v = .5 + .5 * x / r_, .5 - .5 * y / r_; C = np.stack([map_coordinates(A_[..., i], [clamp(v * H - .5, 0, H - 1), clamp(u * W - .5, 0, W - 1)], order=1) for i in range(3)], -1); a = fbm(g.w * 26, 4); C = mix(C, C * V(.75, .60, .38), step(.4, .8, a) * .8); C, r = _grime(g, C, np.full(len(x), .16), 1.); return C, r, np.zeros(len(x))
    return c, None

# ---------------------------------------------------------------- the walls themselves
def shell():
    """Walls, ceiling and floor as nets with the shade in their corners. The tiles of the ceiling lie one by one in their grid and are cut where they meet the wall."""
    from embreex import rtcore_scene; from embreex.mesh_construction import TriangleMesh
    f32 = lambda a: np.ascontiguousarray(a, np.float32); fr = [load_tris('morgue_front', only=('door1',)) + V(X0 + .46 + .82 * c, 1.78 - .68 * q, WZ) for c in range(6) for q in range(3)]; sc = rtcore_scene.EmbreeScene(); TriangleMesh(sc, f32(np.concatenate([load_tris('morgue_room'), load_tris('morgue_things'), load_tris('morgue_lamp'), room_tris() + np.array([0, 0, 0]), *fr]))); g = np.random.RandomState(4)
    def ao(P, N, far=.8, n=128):
        o = 0; O = P + N * .004
        for _ in range(n): d = g.normal(size=P.shape); d /= np.linalg.norm(d, axis=1)[:, None]; d = d + N; d /= np.maximum(np.linalg.norm(d, axis=1), 1e-6)[:, None]; o = o + (np.minimum(np.asarray(sc.run(f32(O), f32(d), dists=np.full(len(P), far, np.float32), query='DISTANCE')), far) / far) ** .6 / n
        return clamp(o / .97, 0, 1) ** 1.5
    nodes = {}
    def sheet(name, at_, uv, N, nu, nv, inn=0.):
        """at_(a, b) and uv(a, b) for a, b in 0..1"""
        a, b = np.meshgrid(np.linspace(0, 1, nu + 1), np.linspace(0, 1, nv + 1)); a, b = a.ravel(), b.ravel(); P = at_(a, b); W_ = nu + 1; t = np.array([q for i in range(nv) for j in range(nu) for q in ((i * W_ + j, i * W_ + j + 1, (i + 1) * W_ + j + 1), (i * W_ + j, (i + 1) * W_ + j + 1, (i + 1) * W_ + j))]); n = np.cross(P[t[0, 1]] - P[t[0, 0]], P[t[0, 2]] - P[t[0, 0]]); t = t if n @ N > 0 else t[:, ::-1]; L = nodes.setdefault(name, []); L.append((P, t, np.tile(N, (len(P), 1)), np.stack(uv(a, b), -1), at_(inn + a * (1 - 2 * inn), inn + b * (1 - 2 * inn))))
    X, Z = X1 - X0, Z1 - Z0; sheet('wall', lambda a, b: np.c_[0 * a + X1, b * HIGH, Z0 + a * Z], lambda a, b: (a * Z / 5.6, 1 - b), V(-1., 0, 0), 40, 22); sheet('wall', lambda a, b: np.c_[0 * a + X0, b * HIGH, Z0 + a * Z], lambda a, b: (.37 - a * Z / 5.6, 1 - b), V(1., 0, 0), 40, 22); sheet('wall', lambda a, b: np.c_[X0 + a * X, b * HIGH, 0 * a + Z1], lambda a, b: (.70 - a * X / 5.6, 1 - b), V(0, 0, -1.), 38, 22)
    sheet('wall', lambda a, b: np.c_[X0 + a * X, 2.10 + b * (HIGH - 2.10), 0 * a + WZ], lambda a, b: (.15 + a * X / 5.6, (HIGH - 2.10) / HIGH * (1 - b)), V(0, 0, 1.), 38, 6); sheet('floor', lambda a, b: np.c_[X0 + a * X, 0 * a, Z0 + b * Z], lambda a, b: (a * X / 2.7, b * Z / 2.7), V(0, 1., 0), 38, 40)
    gx, gz = (X0, *GX, X1), (Z0, *GZ, Z1); r = np.random.RandomState(8); last = -1
    for i in range(len(gx) - 1):
        for j in range(len(gz) - 1):
            if (i, j) in GONE or (i, j) == VENT: continue
            x0, x1, z0, z1 = gx[i], gx[i + 1], gz[j], gz[j + 1]; s = r.randint(16); dark = r.rand() < .55
            while s == last or (s in (1, 3, 6, 9, 11, 15) and dark): s = r.randint(16)
            last = s; q = r.randint(4); w, d = min((x1 - x0) / .61, 1), min((z1 - z0) / .61, 1); down = lambda a, b: (.105 * a ** 1.4 * b ** 1.4 if (i, j) == SAG else .006 * np.sin(a * np.pi) * np.sin(b * np.pi) * r_)
            r_ = r.uniform(.1, 1.); rot = lambda u, v: ((u, v), (1 - v, u), (1 - u, 1 - v), (v, 1 - u))[q]; at_ = lambda a, b: np.c_[x0 + a * (x1 - x0), HIGH + .003 - down(a, b), z0 + b * (z1 - z0)]; sheet('ceil', at_, lambda a, b: tuple(((s % 4, s // 4)[e] + .004 + .992 * h) / 4 for e, h in enumerate(rot(a * w, b * d))), V(0, -1., 0), 4, 4, .07)
    out = []
    for name, L in nodes.items():
        o = np.cumsum([0] + [len(l[0]) for l in L]); P, N, uv, N2 = (np.concatenate([l[i] for l in L]) for i in (0, 2, 3, 4)); t = np.concatenate([l[1] + a for l, a in zip(L, o)])
        m = V((X0 + X1) / 2, HIGH / 2, (Z0 + Z1) / 2); inn = N2 + np.sign(m - P) * np.minimum(np.abs(m - P), .012) * (np.abs(N) < .5); w = ao(inn, N); nn = N
        if name == 'ceil': fn = np.cross(P[t[:, 1]] - P[t[:, 0]], P[t[:, 2]] - P[t[:, 0]]); nn = np.zeros_like(P); [np.add.at(nn, t[:, i], fn) for i in range(3)]; nn /= np.maximum(np.linalg.norm(nn, axis=1), 1e-12)[:, None]
        # tangents along u
        e1, e2 = P[t[:, 1]] - P[t[:, 0]], P[t[:, 2]] - P[t[:, 0]]; d1, d2 = uv[t[:, 1]] - uv[t[:, 0]], uv[t[:, 2]] - uv[t[:, 0]]; det = d1[:, 0] * d2[:, 1] - d1[:, 1] * d2[:, 0]; Tn = (e1 * d2[:, 1:] - e2 * d1[:, 1:]) / det[:, None]; Bn = (e2 * d1[:, :1] - e1 * d2[:, :1]) / det[:, None]; T_, B2 = np.zeros_like(P), np.zeros_like(P); [(np.add.at(T_, t[:, i], Tn), np.add.at(B2, t[:, i], Bn)) for i in range(3)]; T_ = T_ - nn * (T_ * nn).sum(1, keepdims=True); T_ /= np.maximum(np.linalg.norm(T_, axis=1), 1e-9)[:, None]; hand = np.where((np.cross(nn, T_) * B2).sum(1) < 0, 1., -1.)
        out.append((name, P, t, nn, np.c_[T_, hand], uv, np.c_[np.repeat(w[:, None], 3, 1), np.ones(len(w))])); print(name, len(t), 'tris', 'light', w.min().round(2), w.mean().round(2))
    write('morgue_shell', out)

if __name__ == '__main__':
    for q in sys.argv[1:] or ['skins', 'cards', 'lamp', 'front', 'drawer', 'room', 'shell']: f, _, a = q.partition(':'); globals()[f](*([a] if a else []))
