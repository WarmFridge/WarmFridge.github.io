#!/usr/bin/env python3
"""The two repeating surfaces of the whale in "Slack Water": its hide, seen from an arm's length away, and the wall of its gut.

Usage: python3 tools/build_whale_textures.py [hide gut]
"""
import sys
import numpy as np
import build_morgue_textures as B
from build_morgue_textures import *

def hide():
    """3 m of old whale: shallow wrinkles all running one way, scratches, pits, skin coming off in sheets. Middle grey, it is multiplied over the animal's own colour."""
    B.R = np.random.RandomState(81); h = w = 1024; y, x = np.mgrid[0:h, 0:w].astype(float)
    a, b, f, m = fbm(h, w, 5, 5, 6), fbm(h, w, 14, 34, 5), fbm(h, w, 130, 130, 3), fbm(h, w, 34, 34, 4)
    wr = np.abs(fbm(h, w, 7, 26, 4) - .5) * 2; wr = step(.0, .30, wr); fine = step(0, .35, np.abs(fbm(h, w, 26, 90, 3) - .5) * 2); peel = step(.55, .565, a * .8 + m * .25 - .02)
    pit = np.zeros((h, w))
    for i in range(260):
        cx, cy, r = B.R.rand() * w, B.R.rand() * h, B.R.uniform(1.6, 6.5); dx, dy = (x - cx + w / 2) % w - w / 2, (y - cy + h / 2) % h - h / 2; pit = np.maximum(pit, np.exp(-(dx * dx + dy * dy) / (r * r)))
    scr = cl(scratches(h, w, 60, 60, 420, None, 1, .6)); ring = np.zeros((h, w))
    for i in range(16):
        cx, cy, r = B.R.rand() * w, B.R.rand() * h, B.R.uniform(12, 34); dx, dy = (x - cx + w / 2) % w - w / 2, (y - cy + h / 2) % h - h / 2; l = np.hypot(dx, dy); an = np.arctan2(dy, dx); ring = np.maximum(ring, np.exp(-((l - r) / 2.4) ** 2) * (.45 + .55 * (np.sin(an * 22) > -.2)) * step(.35, .6, m))
    g = .50 * (.62 + .42 * b + .30 * (f - .5) + .16 * a); c = np.stack([g * .98, g, g * 1.03], -1); c = mix(c, c * 1.30 + .02, peel * .55); c = c * (.42 + .58 * wr)[..., None] * (.72 + .28 * fine)[..., None]
    c = mix(c, col(.80, .79, .74), scr * .55); c = mix(c, col(.82, .81, .77), ring * .60); c = c * (1 - .65 * pit)[..., None]
    save('hide', c, 7 * wr + 2.6 * fine + 1.2 * f + 1.5 * peel - 4 * pit - 1.2 * scr + 1.6 * ring, cl(.5 + .3 * f), 0, None, .55)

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
