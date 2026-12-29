#!/usr/bin/env python3
"""The note on the post in the basement of "It Never Rains...": a sheet off a yellow pad, written with a marker, damp once and dry again. By itself, because you stand right in front of it.
Usage: python3 tools/build_storm_note.py"""
import os
import numpy as np
from scipy.ndimage import gaussian_filter as G
from build_menu_title import FONTS, line, noise, rough
from build_morgue_textures import save, col, mix, step, cl
W, H = 1024, 1380; WIDE = .120                                          # metres
HAND = os.path.join(FONTS, '..', '..', 'art', 'covered_by_your_grace.ttf')
def main():
    r = np.random.RandomState(21); y, x = np.mgrid[0:H, 0:W].astype(float); a = np.zeros((H, W)); px = W / WIDE
    c = mix(col(.90, .80, .43), col(.83, .69, .33), cl(.42 + .22 * rough((H, W), 380, r) + .05 * rough((H, W), 9, r))); fibre = noise((H, W), 2.2, r) * .5 + noise((H, W), 5, r) * .5; c = c * (1 + .022 * fibre[..., None])
    rule = np.zeros((H, W)); wob = 1.2 * noise((H, W), 200, r)
    for q in range(210, H - 40, 76): rule = np.maximum(rule, np.exp(-((y - q - wob) / 1.5) ** 2))
    c = mix(c, col(.42, .55, .66), rule * (.55 + .12 * noise((H, W), 14, r))); m = np.maximum(np.exp(-((x - 128 - wob) / 1.6) ** 2), np.exp(-((x - 138 - wob) / 1.6) ** 2)); c = mix(c, col(.72, .28, .26), m * .55)
    # damp got into the bottom corner, and dried with an edge
    d = np.hypot((x - W * 1.00) / 1.15, y - H * 1.04) - 265 + 34 * rough((H, W), 170, r) + 5 * noise((H, W), 18, r); damp = step(4, -60, d); edge = np.exp(-(d / 7.) ** 2) * .7 + np.exp(-np.maximum(-d, 0) / 46.) * step(3, -3, d) * .35; c = mix(c, c * col(.86, .80, .68), damp * .55); c = mix(c, col(.42, .29, .13), cl(edge) * .62)
    fold = np.exp(-((y - H * .52 - .02 * x) / 2.6) ** 2); c = c * (1 - .17 * fold[..., None]); crease = np.exp(-(np.abs((x - 90) * .7 + (y - 1220) * .7) / 2.4) ** 2) * step(1100, 1180, y) * step(330, 260, x); c = c * (1 - .14 * crease[..., None])
    grime = cl(rough((H, W), 70, r) - 1.2) * .22 + step(40, 0, np.minimum(np.minimum(x, W - x), np.minimum(y, H - y)) + 14 * rough((H, W), 60, r)) * .30; c = mix(c, col(.36, .28, .18), cl(grime))
    # written by somebody in a hurry who had written it before
    ink = np.zeros((H, W))
    for k, (t, h, left, lean) in enumerate((('Basement door', 86, 150, -.012), ("won't catch!", 86, 150, -.018), ('PULL THE CORD', 98, 150, .004), ('hang it on', 88, 150, -.010), ('the nail!', 92, 176, -.016))):
        base = (318, 520, 748, 968, 1160)[k]
        g, b = line(HAND, t, h, 1., .02); w = min(g.shape[1], W - left - 24); g = line(HAND, t, h, w / g.shape[1], .02)[0]
        for j in range(g.shape[1]):
            q = left + j; o = int(base - b + lean * j + 3 * np.sin(j * .013 + k)); s = max(0, -o); ink[max(o, 0):o + g.shape[0], q] = np.maximum(ink[max(o, 0):o + g.shape[0], q], g[s:, j][:H - max(o, 0)]) if q < W else 0
    for q in (0, 26): o = (y - (752 + q) + .006 * (x - 160) + 5 * np.sin(x * .011 + q)); ink = np.maximum(ink, np.exp(-(o / 6.) ** 4) * step(150, 165, x) * step(910, 880, x))          # twice, so that you do
    ink = cl((G(ink, 1.1) - .5) * 3.2 + .62); soak = G(ink, 3.2); run = G(ink * damp, (22, 2)); press = cl(.90 + .10 * noise((H, W), 26, r)); c = mix(c, col(.10, .13, .34), cl(soak * .25 + run * .8)); c = mix(c, col(.045, .055, .17), ink * press * .97)
    # the hole the string goes through, torn a little
    hole = np.hypot(x - W * .5, (y - 74) * 1.05) - 19 - 2.5 * noise((H, W), 9, r); c = mix(c, col(.03, .025, .02), step(1.5, -1.5, hole)); c = c * (1 - .25 * np.exp(-np.maximum(hole, 0) / 9.)[..., None])
    bumps = .55 * rough((H, W), 260, r) + .06 * fibre + 1.3 * damp * noise((H, W), 60, r) * .5 - 1.7 * G(fold, 2) - 1.2 * G(crease, 2) - .25 * G(ink, 1.5); save('storm_note', c, bumps * .45, k=2.)
main()
