#!/usr/bin/env python3
"""The surfaces in "It Never Rains...": python3 tools/build_storm_textures.py [block slab panel wall]"""
import sys
import numpy as np
import build_morgue_textures as B
from build_morgue_textures import *

def block():
    """1.2 m of concrete block, painted white a long time ago. Salt comes through it, and it is always a little wet at the joints."""
    B.R = r = np.random.RandomState(301); h = w = 1024; y, x = np.mgrid[0:h, 0:w].astype(float); f, g, a, b = fbm(h, w, 220, 220, 2), fbm(h, w, 60, 60, 4), fbm(h, w, 7, 7, 5), fbm(h, w, 3, 3, 5); ch, cw = h / 6., w / 3.
    row = np.floor(y / ch); u = (x + (row % 2) * cw / 2) % w; cell = np.floor(u / cw) + row * 3; e = np.minimum(np.minimum(u % cw, cw - u % cw), np.minimum(y % ch, ch - y % ch)) + (g - .5) * 5; joint = step(9, 5, e); tone = r.rand(64)[cell.astype(int) % 64]
    bare = mix(np.ones((h, w, 3)) * col(.455, .440, .400), col(.345, .330, .300), step(.35, .75, g)); pit = step(.66, .74, fbm(h, w, 150, 150, 2)); bare = mix(bare, col(.235, .225, .205), pit * .7)
    paint = np.ones((h, w, 3)) * col(.600, .585, .530); paint = paint * (.86 + .10 * tone + .16 * (a - .4) + .08 * f)[..., None]; off = step(.565, .600, a * .66 + g * .26 + .07 * joint + .05 * (tone - .5)); c = mix(paint, bare, off); c = mix(c, col(.250, .235, .205), joint * (.55 + .35 * off))
    damp = step(.50, .74, b); c = mix(c, c * col(.62, .60, .50), damp * .60); salt = step(.60, .74, fbm(h, w, 26, 26, 4)) * step(.42, .52, b) * step(.66, .56, b); c = mix(c, col(.720, .720, .690), salt * .7); run = step(.60, .82, fbm(h, w, 5, 44, 3)) * damp; c = mix(c, col(.300, .205, .120), run * .45)
    save('storm_block', c, -joint * 9 + (1 - off) * 2.2 + g * 3.5 + f * 1.2 - pit * off * 4 + salt * 2, cl(.80 + .14 * off - .34 * damp + .1 * f), 0, None, .8)

def slab():
    """2 m of cellar floor: poured, trowelled, cracked, and stained by everything that ever leaked."""
    B.R = r = np.random.RandomState(302); h = w = 1024; y, x = np.mgrid[0:h, 0:w].astype(float); f, g, a, b = fbm(h, w, 240, 240, 2), fbm(h, w, 40, 40, 4), fbm(h, w, 6, 6, 5), fbm(h, w, 3, 3, 5); c = mix(np.ones((h, w, 3)) * col(.330, .315, .285), col(.215, .200, .175), step(.30, .72, a)); c = c * (.82 + .16 * g + .20 * f)[..., None]
    n = np.abs(fbm(h, w, 2, 2, 6) - .5); crack = step(.0050, .0016, n) * step(.36, .52, fbm(h, w, 3, 4, 3)); stain = step(.55, .70, b); c = mix(c, c * col(.55, .46, .36), stain * .8); ring = step(.030, .008, np.abs(b - .56)); c = mix(c, col(.170, .110, .065), ring * .5); c = mix(c, col(.045, .040, .036), crack * .9)
    swirl = np.sin((np.hypot(x % 512 - 256, y % 512 - 256) + 30 * a) * .11) * .5 + .5; c = c * (.96 + .06 * swirl)[..., None]; save('storm_slab', c, a * 4 + g * 1.5 + swirl * .7 + f * .6 - crack * 9, cl(.74 - .30 * stain + .10 * f + .1 * g), 0, None, .7)

def panel():
    """1.2 m of dark wood panelling, the kind that comes in sheets and went up in every den one summer."""
    B.R = r = np.random.RandomState(303); h = w = 1024; y, x = np.mgrid[0:h, 0:w].astype(float); edges = np.array([0, 110, 246, 330, 470, 590, 664, 800, 905, 1024]); k = np.searchsorted(edges, x[0], 'right') - 1; k = np.clip(k, 0, 8); lo, hi = edges[k], edges[k + 1]; e = np.tile(np.minimum(x[0] - lo, hi - x[0]), (h, 1)); tone = np.tile(r.rand(9)[k], (h, 1)); sh = np.tile((r.rand(9) * 977)[k], (h, 1))
    n = np.stack([np.roll(fbm(h, w, 2, 5, 5), int(q * 97), 0) for q in range(9)])[np.tile(k, (h, 1)), y.astype(int), x.astype(int)]; q = (x + sh) / 62. + 2.6 * n + .15 * np.sin(y / h * 2 * np.pi + sh); g = np.abs((q * 2) % 2 - 1); f = fbm(h, w, 8, 200, 3); f2 = fbm(h, w, 200, 200, 2)
    c = mix(np.ones((h, w, 3)) * col(.400, .245, .130), col(.235, .130, .066), g ** 1.5); c = c * (.80 + .24 * tone + .26 * f)[..., None]; groove = step(5.5, 2.5, e); c = mix(c, col(.050, .028, .018), groove * .92); wear = fbm(h, w, 4, 4, 5); c = c * (.90 + .20 * wear)[..., None]
    save('storm_panel', c, f * .8 - g * .5 - groove * 9 + f2 * .2, cl(.40 + .22 * wear + .10 * f + .3 * groove), 0, None, .6)

def wall():
    """2 m of painted plaster in a house that people live in: roller marks, a hair crack or two, and where hands and chairs have been."""
    B.R = r = np.random.RandomState(304); h = w = 1024; y, x = np.mgrid[0:h, 0:w].astype(float); f, g, a, b = fbm(h, w, 260, 260, 2), fbm(h, w, 90, 64, 3), fbm(h, w, 6, 6, 4), fbm(h, w, 3, 3, 5); c = np.ones((h, w, 3)) * col(.610, .585, .510); c = c * (.93 + .05 * g + .05 * f + .10 * (a - .5))[..., None]
    n = np.abs(fbm(h, w, 2, 3, 6) - .5); crack = step(.0022, .0006, n) * step(.52, .62, fbm(h, w, 3, 3, 3)); c = mix(c, col(.300, .270, .225), crack * .6); scuff = step(.70, .80, fbm(h, w, 34, 9, 3)) * step(.52, .64, b); c = mix(c, c * col(.80, .77, .72), scuff * .5); c = mix(c, c * col(.94, .91, .84), step(.45, .75, b) * .7)
    save('storm_wall', c, g * 1.6 + f * .7 + a * 1.2 - crack * 2.5, cl(.72 + .10 * f + .06 * a), 0, None, .6)
for f in sys.argv[1:] or ('block', 'slab', 'panel', 'wall'): globals()[f]()
