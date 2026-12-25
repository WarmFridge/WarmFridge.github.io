#!/usr/bin/env python3
"""The two repeating surfaces of the whale in "Slack Water": its hide, seen from an arm's length away, and the wall of its gut.

Usage: python3 tools/build_whale_textures.py [hide gut]
"""
import sys
import numpy as np
import build_morgue_textures as B
from build_morgue_textures import *

def hide():
    """3 m of old whale: soft swollen wrinkles that all run one way like the skin of a prune, thin white scars of teeth and suckers, skin coming off in sheets, pores. Middle grey, it is multiplied over the animal's own colour."""
    B.R = np.random.RandomState(81); h = w = 1024; y, x = np.mgrid[0:h, 0:w].astype(float)
    a, b, f, m, g2 = fbm(h, w, 5, 5, 6), fbm(h, w, 14, 34, 5), fbm(h, w, 130, 130, 3), fbm(h, w, 34, 34, 4), fbm(h, w, 260, 260, 2)
    big = np.abs(fbm(h, w, 5, 17, 3) - .5) * 2; big = step(0, .42, big); mid = step(0, .40, np.abs(fbm(h, w, 13, 46, 3) - .5) * 2); fine = step(0, .35, np.abs(fbm(h, w, 40, 120, 2) - .5) * 2)      # rounded backs, narrow valleys
    peel = step(.55, .56, a * .8 + m * .25 - .02); lip = np.clip(step(.535, .55, a * .8 + m * .25 - .02) - peel, 0, 1); flake = step(.60, .63, fbm(h, w, 60, 40, 3)) * step(.45, .6, a)
    pit = np.zeros((h, w)); pale = np.zeros((h, w)); ring = np.zeros((h, w))
    def at(cx, cy): return (x - cx + w / 2) % w - w / 2, (y - cy + h / 2) % h - h / 2
    for i in range(420):
        r = B.R.uniform(.9, 3.2); dx, dy = at(B.R.rand() * w, B.R.rand() * h); pit = np.maximum(pit, np.exp(-(dx * dx + dy * dy) / (r * r)))
    for i in range(22):                                                                                     # what a sucker leaves: a ring of small cuts, the skin in it healed pale
        r = B.R.choice([B.R.uniform(6, 12), B.R.uniform(13, 27)]); dx, dy = at(B.R.rand() * w, B.R.rand() * h); q = B.R.uniform(0, 3.1); e = 1 + .16 * np.sin(np.arctan2(dy, dx) * 2 + q); l = np.hypot(dx, dy) * e; an = np.arctan2(dy, dx); k = B.R.uniform(.45, 1)
        ring = np.maximum(ring, np.exp(-((l - r) / 1.5) ** 2) * (.35 + .65 * (np.sin(an * int(r * 1.1)) > -.3)) * step(.30, .50, m + .15 * f) * k); pale = np.maximum(pale, step(r, r * .6, l) * k * .30)
    rake = np.zeros((h, w))
    for i in range(15):                                                                                     # and teeth: long, thin, side by side, bent a little
        cx, cy, t, L, n = B.R.rand() * w, B.R.rand() * h, B.R.uniform(0, 3.14), B.R.uniform(70, 330), B.R.choice([1, 1, 2, 3, 4]); c0, s0 = np.cos(t), np.sin(t); dx, dy = at(cx, cy); u, v = dx * c0 + dy * s0, -dx * s0 + dy * c0; bow = B.R.uniform(-.0011, .0011); wd = B.R.uniform(.8, 1.9)
        for j in range(n): rake = np.maximum(rake, np.exp(-((v - bow * u * u - j * B.R.uniform(13, 19)) / wd) ** 2) * step(L * .5, L * .38, np.abs(u + j * 9)) * step(.28, .46, m + .1 * f) * B.R.uniform(.5, 1))
    scr = cl(scratches(h, w, 60, 60, 260, None, 1, .5))
    g = .50 * (.72 + .30 * b + .22 * (f - .5) + .16 * a + .10 * (g2 - .5)); c = np.stack([g * .97, g, g * 1.03], -1); c = mix(c, c * 1.22 + .015, peel * .6); c = mix(c, c * 1.5 + .05, cl(lip + .5 * flake)[..., :] * .7)
    c = c * (.66 + .34 * big)[..., None] * (.78 + .22 * mid)[..., None] * (.86 + .14 * fine)[..., None]
    c = mix(c, col(.62, .61, .57), pale); c = mix(c, col(.80, .79, .74), scr * .30); c = mix(c, col(.84, .82, .77), cl(ring * .75 + rake * .72)); c = c * (1 - .55 * pit)[..., None]
    save('hide', c, 11 * big + 5 * mid + 1.8 * fine + 1.0 * f + .5 * g2 + 1.8 * peel + 1.6 * lip - 2.6 * pit - .8 * scr + 1.8 * ring + 1.4 * rake, cl(.34 + .26 * f + .10 * mid), 0, None, .55)

def gut():
    """1.6 m of the inside of a throat: soft folds, a skin of slime, small vessels under it."""
    B.R = np.random.RandomState(82); h = w = 1024
    a, b, f, m = fbm(h, w, 5, 5, 6), fbm(h, w, 11, 11, 5), fbm(h, w, 110, 110, 3), fbm(h, w, 30, 30, 4)
    fold = step(.0, .42, np.abs(fbm(h, w, 5, 9, 4) - .5) * 2); small = step(0, .40, np.abs(fbm(h, w, 16, 22, 3) - .5) * 2); v1 = np.exp(-((fbm(h, w, 6, 6, 5) - .5) / .012) ** 2); v2 = np.exp(-((fbm(h, w, 15, 15, 4) - .5) / .014) ** 2); slime = step(.54, .70, b)
    c = mix(col(.50, .165, .135), col(.66, .34, .28), a) * (.72 + .46 * m)[..., None]; c = mix(c, col(.30, .040, .045), v1 * .72 + v2 * .34); c = mix(c, col(.20, .035, .035), (1 - fold) * .62); c = c * (.66 + .34 * small)[..., None]
    c = mix(c, col(.78, .66, .50), slime * .34); c = mix(c, col(.42, .30, .10), step(.66, .80, fbm(h, w, 8, 8, 5)) * .35)
    save('gut', c, 10 * fold + 3.6 * small + 1.4 * m + .5 * f + 1.6 * slime + 1.2 * v1, cl(.16 + .16 * m), 0, None, .5)

if __name__ == '__main__':
    for k in sys.argv[1:] or ['hide', 'gut']: globals()[k]()
