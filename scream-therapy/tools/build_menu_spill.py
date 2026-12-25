#!/usr/bin/env python3
"""The small fish that comes in over the sill with the sea: a 19 cm herring with its own skin.
Usage: python3 tools/build_menu_spill.py [model skin]"""
import os, sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as G
from build_morgue_textures import ART, save, col, mix, step, cl
from build_menu_title import rough
from build_mast_models import Geo

L = .19                                  # nose at z = -L/2, tail at +L/2, belly down
def shape(s):
    """Half height, half width and the height of the middle line at a share s of the length, nose to tail root."""
    h = np.interp(s, [0, .03, .10, .22, .38, .55, .72, .88, 1], [.0015, .0058, .0118, .0180, .0205, .0182, .0122, .0068, .0056]); w = np.interp(s, [0, .03, .10, .22, .38, .55, .72, .88, 1], [.0012, .0036, .0068, .0088, .0094, .0082, .0054, .0026, .0014])
    return h, w, np.interp(s, [0, .10, .38, 1], [.0010, .0012, -.0012, .0010])
def model():
    g = Geo(); n, k = 34, 14; ss = np.linspace(0, 1, n) ** 1.15; P, U = [], []
    for s in ss:
        h, w, m = shape(s); a = np.linspace(0, 2 * np.pi, k * 2 + 1); q = 1.12
        P.append([(np.sign(np.sin(t)) * abs(np.sin(t)) ** q * w, m + np.sign(np.cos(t)) * abs(np.cos(t)) ** (1 / q) * h, -L / 2 + s * L * .84) for t in a]); U.append([(s * .84, (1 - abs(t / np.pi - 1)) * .60) for t in a])
    g.grid(P, U, True)
    def fin(root0, root1, tip1, tip0, u, rows=5, cols=7, belly=0.):
        """A thin sheet of skin between two edges, seen from both sides."""
        r0, r1, t0, t1 = (np.asarray(q, float) for q in (root0, root1, tip0, tip1)); P, U = [], []
        for i in range(rows):
            v = i / (rows - 1); P.append([(r0 + (r1 - r0) * c) * (1 - v) + (t0 + (t1 - t0) * c) * v + np.array([belly * np.sin(v * 3.1) * np.sin(c * 3.1), 0, 0]) for c in np.linspace(0, 1, cols)]); U.append([(u[0] + (u[1] - u[0]) * c, .66 + .32 * v) for c in np.linspace(0, 1, cols)])
        g.grid(P, U); g.grid(P, U, True)
    z = lambda s: -L / 2 + s * L; top = lambda s: shape(s / .84)[2] + shape(s / .84)[0] - .0012; low = lambda s: shape(s / .84)[2] - shape(s / .84)[0] + .0012
    fin((0, top(.40), z(.40)), (0, top(.53), z(.53)), (0, top(.53) + .004, z(.585)), (0, top(.40) + .0175, z(.475)), (0, .22)); fin((0, low(.60), z(.60)), (0, low(.76), z(.76)), (0, low(.76) - .004, z(.80)), (0, low(.60) - .0085, z(.655)), (.24, .46))
    for sd in (-1, 1): fin((sd * .0066, -.0085, z(.205)), (sd * .0068, -.0125, z(.225)), (sd * .0145, -.0205, z(.315)), (sd * .0160, -.0125, z(.335)), (.48, .62), belly=sd * .0015); fin((sd * .0020, low(.44) + .001, z(.44)), (sd * .0020, low(.47) + .001, z(.47)), (sd * .0050, low(.47) - .0075, z(.53)), (sd * .0060, low(.44) - .0080, z(.515)), (.48, .62))
    fin((0, .0056, z(.835)), (0, .0004, z(.852)), (0, .0040, z(.935)), (0, .0290, z(.995)), (.64, .98), 6, 8); fin((0, .0004, z(.852)), (0, -.0048, z(.835)), (0, -.0270, z(.995)), (0, -.0030, z(.935)), (.98, .64), 6, 8)
    g.save('fish'); print('fish', len(g.t), 'triangles')
def skin():
    W, H = 1024, 512; r = np.random.RandomState(3); y, x = np.mgrid[0:H, 0:W].astype(float); s = x / W; v = y / H / .60; c = np.zeros((H, W, 3))
    n1 = rough((H, W), 90, r); n2 = rough((H, W), 14, r); back = col(.055, .105, .135); mid = col(.23, .36, .40); side = col(.68, .72, .72); belly = col(.86, .86, .83)
    c = mix(back, mid, step(.16, .30, v + .015 * n1)); c = mix(c, side, step(.27, .42, v + .018 * n1)); c = mix(c, belly, step(.66, .86, v + .02 * n1)); c = mix(c, col(.70, .66, .46), np.exp(-((v - .36) / .045) ** 2) * .30)
    # scales, in rows like tiles, each with its own shine
    a, b = 15., 12.; row = np.floor(y / b); X = x / a + (row % 2) * .5; k = np.floor(X); fx, fy = X - k - .5, y / b - row; d = np.hypot(fx * 1.0, (fy - .05) * .95); rnd = np.modf(np.abs(np.sin(k * 12.9898 + row * 78.233) * 43758.5453))[0]; onto = step(.21, .26, s) * step(.835, .80, s) * step(1.0, .96, v)
    c = c * (1 + onto * (.34 * (rnd - .5) + .16 * step(.62, .30, d) - .30 * step(.52, .66, d)))[..., None]
    gill = np.abs(s - .205 + .055 * (v - .48) ** 2 * 4); c = c * (1 - .62 * step(.0055, .0012, gill) * step(.14, .24, v) * step(1.0, .90, v))[..., None]; plate = step(.205, .195, s) * step(.055, .10, s); c = mix(c, col(.74, .75, .72), plate * step(.30, .5, v) * .45)
    mouth = np.abs(v - .52 - 2.4 * s); c = c * (1 - .7 * step(.022, .006, mouth) * step(.062, .048, s))[..., None]
    e = np.hypot((s - .082) * W, (v - .385) * H * .60); c = mix(c, col(.62, .58, .42), step(27, 25, e)); c = mix(c, col(.80, .77, .62), step(25, 20, e) * (.5 + .5 * n2 * .4)); c = mix(c, col(.010, .011, .014), step(15.5, 13.5, e)); c = c * (1 - .55 * np.exp(-((e - 27) / 2.) ** 2))[..., None]
    blood = step(1.1, 2.0, n1 + .4 * n2) * step(.17, .23, s) * step(.31, .24, s) * step(.5, .8, v); c = mix(c, col(.34, .05, .05), blood * .6)
    fins = v > 1.07; t = cl((y / H - .66) / .32); rays = .5 + .5 * np.sin((s * W) * .42 + 1.6 * np.sin(t * 2.)); f = mix(col(.36, .43, .44), col(.13, .17, .19), cl(.45 * rays + .45 * t)); c = np.where(fins[..., None], f, c)
    height = np.where(fins, .10 * rays, onto * (.30 * step(.66, .20, d)) + .5 * step(26, 16, e) - .5 * step(.006, .001, gill)); save('fish', cl(c), G(height, .7), k=3.0)
if __name__ == '__main__':
    for f in sys.argv[1:] or ('model', 'skin'): globals()[f]()
