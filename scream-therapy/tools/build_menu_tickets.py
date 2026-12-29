#!/usr/bin/env python3
"""Tickets for the windows that are nailed shut, and what is painted on the boards.
Usage: python3 tools/build_menu_tickets.py
tickets_a.png  2 x 3: four tickets for two windows each, one for all of them, and the strip they are torn off. Clear where there is no paper.
locked_a.png   LOCKED, in white paint, brushed on in a hurry."""
import os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as G
from build_menu_title import FONTS, line, noise, rough
from build_morgue_textures import col, mix, step, cl
HERE = os.path.dirname(os.path.abspath(__file__)); BOLD = os.path.join(FONTS, 'old-standard-tt-700.ttf'); TYPED = os.path.join(FONTS, 'special-elite.ttf')
W, H = 768, 344; WIDE = .190                                                       # a ticket: 19 cm by 8.5
STOCK = dict(sea=((.46, .60, .58), (.30, .44, .43)), bugs=((.72, .58, .34), (.55, .41, .20)), needle=((.74, .50, .46), (.57, .33, .30)), birds=((.58, .54, .64), (.41, .37, .48)), all=((.62, .17, .13), (.42, .085, .07)), strip=((.76, .70, .57), (.60, .52, .38)))
TICKETS = (('sea', ('DEEP WATER', 'AND STORMS'), ('Opens Thalassophobia', 'and Astraphobia'), '4116'), ('bugs', ('BUGS', 'AND SNAKES'), ('Opens Entomophobia', 'and Ophidiophobia'), '4117'),
           ('needle', ('NEEDLES', 'AND HOLES'), ('Opens Trypanophobia', 'and Trypophobia'), '4118'), ('birds', ('BIRDS', 'AND THE DARK'), ('Opens Ornithophobia', 'and Nyctophobia'), '4119'), ('all', ('EVERY', 'WINDOW'), ('Opens all of them',), '0001'))

def put(on, g, x, y):
    x, y = int(x), int(y); a = on[max(y, 0):y + g.shape[0], max(x, 0):x + g.shape[1]]; np.maximum(a, g[max(-y, 0):max(-y, 0) + a.shape[0], max(-x, 0):max(-x, 0) + a.shape[1]], out=a)
def say(on, text, font, high, cx, base, most=9e9, tr=0.):
    g, b = line(font, text, int(high), 1., tr)
    if g.shape[1] > most: g, b = line(font, text, int(high), most / g.shape[1], tr)
    put(on, g, cx - g.shape[1] / 2, base - b); return g.shape[1]

def ticket(kind, name, small, no, seed):
    r = np.random.RandomState(seed); y, x = np.mgrid[0:H, 0:W].astype(float); a, b = STOCK[kind]; fibre = noise((H, W), 2.0, r) * .5 + noise((H, W), 5, r) * .5
    c = mix(col(*a), col(*b), cl(.40 + .22 * rough((H, W), 190, r) + .06 * rough((H, W), 8, r))) * (1 + .03 * fibre[..., None]); ink = np.zeros((H, W)); dark = col(.075, .05, .045) if kind != 'all' else col(.90, .80, .58)
    if kind == 'strip':
        say(ink, 'TEAR ONE OFF', BOLD, 92, W / 2, 208, W * .84, .10)
        for q in (60, 272): ink[q:q + 3, 60:W - 60] = 1
    else:
        # a frame of two lines, a stub with the number on end, and a round place for the price
        for o, w in ((20, 4), (30, 1.6)): d = np.maximum(np.abs(x - W / 2) - (W / 2 - o), np.abs(y - H / 2) - (H / 2 - o)); ink = np.maximum(ink, cl(1.2 - np.abs(d) / w * 1.0))
        s = np.zeros((W, H)); say(s, 'No. ' + no, TYPED, 34, H / 2, 72); ink = np.maximum(ink, np.rot90(s)[:H, :W]); hole = (np.abs(x - 104) < 2.2) & ((y.astype(int) // 9) % 2 == 0) & (y > 34) & (y < H - 34); ink = np.maximum(ink, hole * .8)
        mid = 338; say(ink, 'SCREAM THERAPY', TYPED, 22, mid, 70, 400, .12); say(ink, name[0], BOLD, 57, mid, 144, 415, .02); say(ink, name[1], BOLD, 57, mid, 216, 415, .02)
        for k, t in enumerate(small): say(ink, t, TYPED, 25, mid, 260 + 32 * k - (0 if len(small) > 1 else -12), 415)
        q = np.hypot(x - 650, y - H / 2); ink = np.maximum(ink, np.maximum(cl(1.3 - np.abs(q - 84) / 2.4), cl(1.2 - np.abs(q - 76) / 1.1)))
        ang = np.arctan2(y - H / 2, x - 650); ink = np.maximum(ink, cl(1.2 - np.abs(q - 91 - 3.5 * np.abs(np.sin(ang * 20))) / 1.6))
    press = cl(.86 + .14 * rough((H, W), 9, r, 2)) * cl(1.05 - .5 * cl(noise((H, W), 36, r) - 1.0)); c = mix(c, dark, cl((G(ink, .7) - .42) * 2.6 + .30) * press)
    fold = np.exp(-((x - W * .52 - .06 * y) / 2.2) ** 2) if kind in ('sea', 'needle', 'all') else np.exp(-(((x - W + 60) + (y - H + 40)) / 2.6) ** 2); c = c * (1 - .16 * fold[..., None])
    grime = step(46, 0, np.minimum(np.minimum(x, W - x), np.minimum(y, H - y)) + 16 * rough((H, W), 50, r)); c = mix(c, c * col(.70, .60, .46), grime * .6)
    # the holes it is torn along, and corners taken out
    al = np.ones((H, W)); u = (x % 24) - 12
    if kind != 'strip': al = np.minimum(al, step(5.2, 7.2, np.hypot(u, y - 0)))
    if kind in ('strip',): al = np.minimum(al, step(5.2, 7.2, np.hypot(u, y - H)))
    for cx in (0, W):
        for cy in ((H,) if kind != 'strip' else (0,)): al = np.minimum(al, step(20, 22, np.hypot(x - cx, y - cy)))
    return np.dstack((c, al))

def main():
    out = np.zeros((H * 3, W * 2, 4))
    for i, t in enumerate(TICKETS + (('strip', (), (), ''),)): out[i // 2 * H:(i // 2 + 1) * H, i % 2 * W:(i % 2 + 1) * W] = ticket(*t, seed=50 + i)
    Image.fromarray((np.clip(out, 0, 1) * 255 + .5).astype(np.uint8)).save(os.path.join(HERE, '..', 'art', 'tickets_a.png'), optimize=True)
    w, h = 1024, 192; r = np.random.RandomState(5); y, x = np.mgrid[0:h, 0:w].astype(float); g = np.zeros((h, w)); left = 81
    for k, l in enumerate('LOCKED'):
        q, b = line(BOLD, l, 132, .98, 0.); put(g, q, left, 168 + [0, 5, -4, 3, -3, 4][k] - b); left += q.shape[1] + 26
    d = 1.5 * noise((h, w), 14, r); xi = np.clip(x + d, 0, w - 1).astype(int); g = g[y.astype(int), xi]; g = G(g, 1.1); hair = G(r.randn(h, w), (1.1, 22)); hair = hair / hair.std(); a = cl((g - .46) * 5) * cl(.97 + .20 * hair + .2 * noise((h, w), 30, r))
    for at, n in ((214, 60), (446, 34), (700, 72), (892, 26)): run = np.exp(-((x - at - 1.2 * np.sin(y * .1)) / 3.0) ** 2) * step(150, 156, y) * step(158 + n, 150 + n, y); a = np.maximum(a, run * .75)
    print('LOCKED ends at', left); im = np.dstack([np.full((h, w), v) for v in (.80, .76, .68)] + [a]); Image.fromarray((np.clip(im, 0, 1) * 255 + .5).astype(np.uint8)).save(os.path.join(HERE, '..', 'art', 'locked_a.png'), optimize=True)
main()
