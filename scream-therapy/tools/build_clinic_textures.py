#!/usr/bin/env python3
"""Surfaces of the eye clinic ("The Eye of the Needle"). Old, but somebody washes them every evening.

Usage: python3 tools/build_clinic_textures.py [tile plaster lino ceiling]
"""
import sys
import numpy as np
import build_morgue_textures as B
from build_morgue_textures import *
from build_motel_textures import grid

def tile():
    """1.0 m of wall: glazed tiles, ten centimetres, cream, with a net of fine cracks under the glaze."""
    B.R = r = np.random.RandomState(301); h = w = 1024; e, t = grid(h, w, 102.4, 102.4, 2.2, r); a, f, m = fbm(h, w, 3, 3, 5), fbm(h, w, 120, 120, 2), fbm(h, w, 22, 22, 4)
    c = col(.565, .570, .500) * (.86 + .16 * t + .05 * f + .10 * (a - .5))[..., None]; c = mix(c, col(.47, .43, .30), step(.50, .85, a) * .40); q = fbm(h, w, 34, 34, 2); net = step(.030, .008, np.abs(q - .5)) * step(.45, .62, fbm(h, w, 6, 6, 3)); c = mix(c, col(.22, .18, .12), net * .45)
    ck = gaussian_filter(cracks(h, w, 9, 24), .6) * (t > .72); c = mix(c, col(.12, .10, .08), cl(ck * 1.5)); g = step(3.6, 1.8, e); c = mix(c, col(.29, .275, .225) * (.7 + .5 * m)[..., None], g); chip = step(.90, .93, m + .20 * step(9, 0, e) + .10 * t); c = mix(c, col(.40, .345, .275), chip)
    save('clinic_tile', c, step(1.2, 6.5, e) * 5 * (1 - .8 * chip) - ck * 1.5 + 1.1 * (t - .5) * step(4, 10, e), cl(.13 + .55 * g + .12 * a + .5 * chip + .15 * net), 0, cl(.62 + .38 * step(0, 8, e)), .55)

def plaster():
    """2.0 m of wall above the tiles: many coats of eggshell paint, hairline cracks, places that were filled and painted over."""
    B.R = r = np.random.RandomState(302); h = w = 1024; a, b, f, m = fbm(h, w, 3, 3, 6), fbm(h, w, 9, 9, 5), fbm(h, w, 200, 200, 2), fbm(h, w, 46, 46, 3)
    c = col(.405, .450, .395) * (.84 + .16 * a + .10 * m + .05 * f)[..., None]; c = mix(c, col(.46, .48, .405), step(.56, .60, b) * .35); c = mix(c, col(.35, .32, .215), step(.55, .9, a) * .45); run = drips(h, w, 16, 0, .15, .7, 5); c = mix(c, col(.27, .25, .17), cl(run * .28))
    ck = gaussian_filter(cracks(h, w, 7, 60), .7); c = mix(c, col(.13, .13, .10), cl(ck * 1.3)); fl = step(.735, .75, b * .75 + .25 * m); c = mix(c, col(.55, .53, .46), fl); lip = np.clip(gaussian_filter(fl, 1.5) - fl, 0, 1); c = mix(c, col(.15, .15, .12), lip * .8)
    save('clinic_plaster', c, m * 1.6 + b * 5 - ck * 3 - fl * 3 + f * .5, cl(.52 + .25 * a + .2 * fl), 0, None, .55)

def lino():
    """1.6 m of floor: big squares, dark green and bone, speckled, polished down the middle."""
    B.R = r = np.random.RandomState(303); h = w = 1024; y, x = np.mgrid[0:h, 0:w].astype(float); T = 256; k = (x // T + y // T) % 2; f, m, a = fbm(h, w, 190, 190, 2), fbm(h, w, 60, 60, 3), fbm(h, w, 4, 4, 5)
    c = np.where((k > 0)[..., None], col(.070, .125, .100), col(.420, .405, .320)) * (.80 + .3 * m)[..., None]; sp = step(.60, .66, f); c = mix(c, np.where((k > 0)[..., None], col(.30, .33, .27), col(.16, .15, .12)), sp * .45)
    e = np.minimum(np.minimum(x % T, T - x % T), np.minimum(y % T, T - y % T)); c = mix(c, col(.03, .03, .025), step(2.2, .8, e) * .85); sc = scratches(h, w, 420, 8, 120); c = mix(c, col(.36, .35, .29), cl(sc * .5) * .4); c = mix(c, c * col(.70, .62, .46), step(.5, .85, a) * .6)
    save('clinic_lino', c, -step(2.5, .8, e) * 3 + m * .8 - sc * .8, cl(.16 + .22 * a + .15 * m + .3 * cl(sc)), 0, None, .45)

def ceiling():
    """2.4 m of ceiling: distemper, a tide mark round the roof light."""
    B.R = np.random.RandomState(304); h = w = 1024; a, b, m = fbm(h, w, 3, 3, 6), fbm(h, w, 14, 14, 5), fbm(h, w, 90, 90, 3); c = col(.50, .495, .440) * (.84 + .16 * a + .10 * m)[..., None]; s = fbm(h, w, 4, 4, 6)
    for q, v in ((.60, .010), (.635, .008), (.67, .014)): c = mix(c, col(.28, .20, .105), np.exp(-((s - q) / v) ** 2) * .55)
    c = mix(c, col(.38, .31, .20), step(.58, .75, s) * .35); ck = gaussian_filter(cracks(h, w, 10, 50), .8); c = mix(c, col(.15, .13, .10), cl(ck * 1.3)); save('clinic_ceiling', c, b * 6 + m * 1.5 - ck * 3, cl(.80 + .1 * m), 0, None, .55)

if __name__ == '__main__':
    for q in sys.argv[1:] or ['tile', 'plaster', 'lino', 'ceiling']: globals()[q]()
