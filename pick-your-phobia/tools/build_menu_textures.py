#!/usr/bin/env python3
"""Paints the room with the windows (the main menu). The planks are also used for the boat.

Usage: python3 tools/build_menu_textures.py [planks paper brick glass]
"""
import sys
import numpy as np
import build_morgue_textures as B
from build_morgue_textures import *

def planks():
    """Eight boards side by side, 1.2 m square, grain running down the picture. Any one board can be used by itself."""
    B.R = np.random.RandomState(31); h = w = 1024; n = 8; pw = w // n
    y, x = np.mgrid[0:h, 0:w].astype(float); k = (x // pw).astype(int); u = (x % pw) / pw
    rnd = B.R.rand(n, 6); wob = fbm(h, w, 3, 24, 3)
    # grain: long stretched noise, with rings bending round the knots
    g = np.zeros((h, w)); knots = np.zeros((h, w))
    warp = np.zeros((h, w))
    for i in range(n):
        for _ in range(B.R.randint(1, 3)):
            cx, cy, r = (i + .2 + .6 * B.R.rand()) * pw, B.R.rand() * h, 6 + 9 * B.R.rand()
            dy = (y - cy + h / 2) % h - h / 2; d = np.hypot((x - cx) * 1.0, dy * .42); on = (k == i)
            warp += on * np.sign(x - cx) * 26 * np.exp(-d / (r * 2.2)); knots = np.maximum(knots, on * step(r * 1.1, r * .75, d))
    gx = x + warp + 9 * (wob - .5)
    lines = lambda f, a: .5 + .5 * np.sin(gx * f + 5 * fbm(h, w, 2, 40, 3) + a)
    fine = fbm(h, w, 5, 260, 2); long = fbm(h, w, 3, 70, 4)
    g = .45 * lines(.34, 0) * long + .30 * fine + .25 * long
    base = np.array([[.330, .235, .150], [.300, .205, .130], [.365, .265, .175], [.275, .195, .125], [.340, .230, .140], [.310, .225, .150], [.285, .190, .115], [.350, .250, .160]])[k]
    c = base * (.55 + .85 * g)[..., None]; c = mix(c, col(.085, .050, .028), cl(knots * .85))
    worn = fbm(h, w, 7, 9, 5); c = mix(c, col(.40, .36, .30) * (.6 + .6 * fine)[..., None], step(.55, .85, worn) * .42)
    dirt = fbm(h, w, 5, 6, 6); c = c * (1 - .45 * step(.5, .85, dirt))[..., None]
    split = gaussian_filter((B.R.rand(h, w) > .99985) * 1., (38, .5)) * 60; split = cl(split) * (np.minimum(u, 1 - u) > .06)
    c = mix(c, col(.03, .02, .012), cl(split))
    gap = step(.030, .008, np.minimum(u, 1 - u)); c = mix(c, col(.022, .016, .010), gap)
    round_ = step(0, .09, np.minimum(u, 1 - u))
    nails = np.zeros((h, w))
    for i in range(n):
        for yy in (h * .04, h * .54):
            for s in (.22, .78): nails = np.maximum(nails, step(5.2, 3.6, np.hypot(x - (i + s) * pw, y - yy - 6 * B.R.rand())))
    c = mix(c, col(.10, .085, .075), nails)
    save('planks', c, round_ * 5 + g * 2.6 - split * 3 - nails * 1.5, cl(.80 - .22 * step(.55, .85, worn) + .1 * dirt - .25 * nails), 0, cl(.35 + .65 * round_), .55)

def paper():
    """A 1.2 m square of old wallpaper: a repeating flower, damp, and the seams letting go."""
    B.R = np.random.RandomState(32); h = w = 1024; y, x = np.mgrid[0:h, 0:w].astype(float)
    P = 256.; m = np.zeros((h, w))
    for oy, ox in ((0, 0), (P / 2, P / 2)):
        X = ((x + ox) % P) / P * 2 - 1; Y = ((y + oy) % P) / P * 2 - 1; r = np.hypot(X, Y); a = np.arctan2(X, -Y)
        pet = step(.03, -.01, r - .30 * (.55 + .45 * np.abs(np.cos(a * 2.5)) ** .7)); core = step(.02, 0, r - .075)
        stem = step(.03, .012, np.abs(X - .10 * np.sin(Y * 5))) * step(.28, .34, Y) * step(.98, .9, Y)
        leaf = np.maximum.reduce([step(.02, -.01, np.hypot((X - sx * .22 - .02) * 1.0 + sx * (Y - .58) * .9, (Y - .58) * 1.0) - .15 * (1 - np.abs((X - sx * .22))) ) for sx in (-1, 1)])
        m = np.maximum(m, np.maximum(np.maximum(pet - core, stem * .9), leaf * .85))
    m = gaussian_filter(m, .8)
    f, b, big = fbm(h, w, 90, 90, 3), fbm(h, w, 6, 6, 6), fbm(h, w, 3, 3, 5)
    c = mix(col(.150, .175, .150), col(.285, .265, .185), m * .72) * (.82 + .3 * f)[..., None]
    stripe = .5 + .5 * np.sign(np.sin(x / P * 2 * np.pi * 4)); c = c * (.94 + .06 * stripe)[..., None]
    c = mix(c, col(.245, .185, .100), step(.52, .80, b) * .55); ring = np.exp(-((big - .62) / .018) ** 2); c = mix(c, col(.13, .085, .045), ring * .7)
    run = drips(h, w, 34, 0, .2, .9, 7); c = mix(c, col(.10, .075, .045), cl(run * .6))
    seam = np.minimum(x % 512, 512 - x % 512); peel = step(16, 8, seam - 26 * step(.50, .75, fbm(h, w, 12, 3, 4))); lip = np.abs(gaussian_filter(peel, 1) - gaussian_filter(peel, 3.5))
    c = mix(c, col(.330, .300, .240) * (.6 + .5 * f)[..., None], peel * .9); c = mix(c, col(.03, .03, .025), cl(lip * 3))
    save('paper', c * .92, (1 - peel) * 2.4 + m * .7 + f * .5, cl(.88 - m * .2), 0, None, .6)

def brick():
    """1.2 m square, 5 bricks by 16 courses."""
    B.R = np.random.RandomState(33); h = w = 1024; y, x = np.mgrid[0:h, 0:w].astype(float); ch, bw = h / 16, w / 5
    f, b, wx, wy = fbm(h, w, 80, 80, 4), fbm(h, w, 6, 6, 6), fbm(h, w, 24, 24, 3), fbm(h, w, 24, 24, 3)
    yy = y + 9 * (wy - .5); row = np.floor(yy / ch).astype(int); xx = x + 9 * (wx - .5) + (row % 2) * bw / 2 + 6 * B.R.randn(20)[row % 16]
    bx = np.floor(xx / bw).astype(int) % 5; fy = yy % ch; fx = xx % bw
    e = np.minimum(np.minimum(fx, bw - fx), np.minimum(fy, ch - fy)); face = step(4.5, 11, e + 5 * (f - .5))
    t = B.R.rand(16, 5); tone = t[row % 16, bx]; t2 = B.R.rand(16, 5)[row % 16, bx]
    c = mix(col(.330, .165, .110), col(.225, .125, .100), tone) * (.66 + .62 * f)[..., None]; c = mix(c, col(.110, .090, .085), step(.80, .84, t2) * .7)
    mort = col(.300, .285, .250) * (.55 + .7 * f)[..., None]; c = mix(mort, c, face)
    c = mix(c, col(.36, .35, .32), step(.60, .85, b) * .30 * face)                                                                      # salts
    ooze = step(.72, .86, fbm(h, w, 14, 14, 4)) * (1 - face); c = mix(c, col(.40, .385, .345), ooze * .7)                                   # whoever laid them was on the far side
    c = c * (.62 + .38 * step(2, 15, e))[..., None]
    save('brick', c, face * (4 + 3 * tone) + f * 2.4 + ooze * 6, cl(.93 - .1 * f), 0, cl(.35 + .65 * step(0, 12, e)), .8)

def glass():
    """Dirt on old window glass. Alpha only matters: thick in the corners, wiped in the middle."""
    B.R = np.random.RandomState(34); h, w = 512, 512; y, x = np.mgrid[0:h, 0:w].astype(float); u, v = x / w, y / h
    e = np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v)); f, b = fbm(h, w, 60, 60, 3), fbm(h, w, 5, 5, 5)
    a = .50 * step(.16, 0, e + .10 * (b - .5)) + .10 * f + .16 * step(.5, .9, b) + .20 * drips(h, w, 26, 0, .2, .9, 3) + .30 * scratches(h, w, 30, 10, 90, 1.2, .6)
    im = np.concatenate([np.ones((h, w, 1)) * col(.46, .45, .40) * (.7 + .5 * f)[..., None], cl(a)[..., None]], -1)
    Image.fromarray(np.round(cl(im) * 255).astype(np.uint8), 'RGBA').save(os.path.join(ART, 'glass_a.png'), optimize=True); print('glass')

if __name__ == '__main__':
    for k in sys.argv[1:] or ['planks', 'paper', 'brick', 'glass']: globals()[k]()
