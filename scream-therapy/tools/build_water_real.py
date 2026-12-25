#!/usr/bin/env python3
"""The real sounds of "Slack Water": a lake against a hull, a harbour full of groaning ships, breaking waves, a microphone under water.
Usage: python3 tools/build_water_real.py [boat wave under deep]   (run after build_water_audio.py, which still makes the whale's clicks)"""
import sys
import numpy as np
from real import *
THUD = ((400997, 13.52), (400997, 11.06), (400997, 6.02), (400997, 3.08))      # dull heavy knocks: this scene has its own, no other uses them
WOOD = ((207824, .12), (133282, .08), (332668, .04))

SHIP = [(6.48, 1.76), (17., 1.9), (14.32, 2.3), (9.08, 1.34)]
def ship(i, by=1., s=None): a, d = SHIP[i % 4]; return cut(73257, a, s or d, by, tidy=True, a=.15, d=.3)
def bubbles(at, s, by=1.): return lp(cut(139769, at, s * by, by, tidy=True, a=.01, d=.3), 2600)
def rope(i): return cut(104094, *[(.66, .3), (1.6, .3), (.66, .5), (0, .5)][i % 4], .65, tidy=True, a=.03, d=.1)
def swell(x, up, down): t = np.arange(len(x)) / SR; return x * cl(t / up) * np.exp(-np.maximum(t - up, 0) / down)

def boat():
    s = 14; save('sea_loop', ring(cut(390287, 5., 16.5), s, 2.) + .6 * ring(cut(323781, 3., 17.), s, 2.5) + .3 * ring(cut(254130, 2., 17.), s, 2.5))
    x = zeros(1.3); add(x, cut(399577, .64, .9, 1.25, tidy=True, a=.002), 0, 1.); add(x, cut(162208, .10, .12), .25, .4); add(x, cut(273868, .10, .5), .34, .3); save('plop', x)
    y = pitch(raw(274481), 4 / 3); s = 1.5; save('line_loop', np.tile(ring(np.tile(y, 2), s, .2), 2))                      # the line running out
    x = zeros(1.4); add(x, cut(*WOOD[0], .15, .7, a=.0005), 0, 1.2); add(x, cut(187136, .35, .3, .9), 0, .8); add(x, cut(193058, .07, .3, .9), 0, .5); add(x, rope(2), .05, .5); add(x, cut(398038, .02, .8, .8), .10, .35); save('line_end', x)
    for i in range(2): x = zeros(.92); add(x, cut(*WOOD[i + 1], .15, .65, a=.0005), 0, 1.); add(x, cut(*THUD[i % 4], .3, a=.001), 0, .5); add(x, rope(i), .03, .35); add(x, cut(398038, .02, .7, .75), .10, .3); save(f'tug{i}', x)
    for i, d in enumerate((1.05, 1.45, 1.85)): x = zeros(d); add(x, cut(125956, [.35, 2.1, 4.1][i], d * .85, .85, tidy=True, a=.15, d=.3), 0); save(f'boat_creak{i}', wet(x, .25, .12))

def wave():
    s = 12; save('wave_far_loop', lp(ring(cut(82270, 3., 16., .95), s, 3.), 420) + .35 * lp(ring(cut(418366, 0, 11.4, .8), s, 1.5), 900))
    s = 10; save('wave_near_loop', ring(cut(82270, 6., 14.), s, 3.) + .8 * ring(cut(418366, 0, 11.4, .9), s, 1.5) + .3 * ring(lp(cut(82270, 2., 12., .6), 300), s, 2.))
    d = 6.5; x = zeros(d); add(x, cut(376799, 18.75, 2.6, .9, a=.3, lo=90), .12, 1.5); add(x, cut(376799, 5.0, 2.4, .8, a=.2, lo=90), .25, 1.2); add(x, cut(320330, 2.27, 2.7, .8, a=.01), .42, 2.2); add(x, cut(320330, 6.33, 2.7, .7, a=.01), .55, 1.8); add(x, cut(376799, .3, 2.9, .75, a=.2, lo=90), 1.0, .9); add(x, bubbles(.2, 4., .8), 1.6, .5)
    t = np.arange(len(x)) / SR; under = lp(x, 520); w = cl((t - .7) / 1.2); x = x * (1 - w) + under * w * 1.4; add(x, low(38, .5, 1.5), .42, 1.1); add(x, cut(*THUD[0], .4, .7, a=.001), .46, .5); [add(x, cut(*WOOD[k % 3], .15, .6), .5 + .3 * k, .7) for k in range(3)]; save('wave_crash', np.tanh(x * np.minimum(1, np.exp(-(t - 1.6) / 2.)) * .9))      # and the top end goes as the water closes over your ears
    # the flat bottom of a small boat coming down on hard water, and what that does to the planks
    for i, (k, at, d, by) in enumerate(((417992, .08, 1.5, .62), (417752, .22, 1.4, .70), (417992, .9, 1.4, .55))):
        x = zeros(1.9); add(x, cut(*THUD[i], .45, [.8, .7, .9][i], a=.001), 0, 1.5); add(x, cut(420223, .02, .5, .7, a=.002, d=.2), 0, .8); add(x, cut(k, at, d, by, a=.01, d=.5), .03, 1.1); add(x, cut(*WOOD[i], .2, .7, a=.0008), .004, .8); add(x, cut(400653, [.34, 5.70, 9.28][i], .3, .7, tidy=True, a=.002), .05, .5); [add(x, cut(398038, .02, .4, rnd(.8, 1.2)), a, rnd(.2, .5)) for a in (.35, .6, .95)]; save(f'slam{i}', np.tanh(x * 1.1))
    x = zeros(1.7); add(x, cut(183453, 1.0, .28, .7, a=.001), .0, 1.3); add(x, cut(109359, 1.04, .34, .65, a=.001), .16, 1.2); add(x, cut(354104, 2.28, .3, .7, a=.002), .42, .9); add(x, cut(183451, .48, .7, .75, a=.004), .5, .9); add(x, cut(144890, 1.0, .22, .7, a=.001), .95, .7); add(x, rope(0), .3, .3); save('hull_crack', x)

def under():
    s = 14; save('under_loop', lp(ring(cut(82270, 2., 12., .6), s, 3.), 170) + .25 * lp(ring(cut(190916, .9, 10.5, .62), s, 2.), 600))
    for i, (a, d) in enumerate(((.1, 3.), (3.4, 1.8), (5.6, 1.4))): x = zeros(d); add(x, bubbles(a, d, 1.), 0, 1.); y = lp(cut(363150, .06, 1.6, .8), 1800); add(x, y, 0, .5); save(f'bubbles{i}', x)
    s = 6; x = lp(ring(cut(190916, 1., 9.), s, 1.5), 1500) + .5 * ring(bubbles(.1, 7.3), s, 1.) + .6 * lp(ring(cut(82270, 6., 8.), s, 1.5), 400); save('dive_loop', x)
    s = 3; save('rope_loop', lp(ring(cut(349847, .5, 3.2, .85), s, .5) + .5 * ring(cut(349847, 5.1, 3.4, .9), s, .5), 2600))
    x = zeros(1.6); add(x, low(46, .16, .9), 0, 1.8); add(x, lp(cut(187136, .35, .5, .7), 700), 0, 1.6); add(x, lp(rope(3), 1100), .02, .8); add(x, bubbles(1., 1.2), .08, .6); save('yank', x)

def deep():
    for i, (d, by, k) in enumerate(((5.5, .36, 0), (4.2, .5, 1), (6., .3, 2))):                    # the same ships in the same harbour, a great deal bigger
        x = zeros(d + 1.); add(x, ship(k, by), .3, 1.); add(x, ship(k + 1, by * 1.2), d * .35, .7); add(x, cut(172407, .5, 3.4, by * 1.3, tidy=True, a=.3, d=.5)[:int((d - .4) * SR)], .4, .4); save(f'groan{i}', wet(lp(x, 1500), 2.6, .5, 1000)[:int((d + 2.6) * SR)])
    d = 5.; x = zeros(d); y = lp(cut(82270, 8., d * .6, .6), 380); t = np.arange(len(y)) / SR; add(x, y * np.sin(np.pi * cl(t / d) ** .6) ** 1.5, 0, 1.6); add(x, bubbles(.2, 4.6, .6), .2, .6); add(x, lp(cut(190916, 2., 3., .7), 700), .4, .5); save('whale_go', x)
    x = zeros(1.3); [add(x, cut(242866, .11, .15, by), a, g) for a, g, by in ((0, 1, 1.), (.09, .6, 1.2), (.13, .9, .9), (.31, .5, 1.1), (.36, .9, 1.), (.71, .4, 1.2))]; save('torch_flick', lp(x, 3800))
    x = zeros(1.5); y = lp(cut(382673, 2.0, 1.4, .8, a=.3, d=.4), 1400); add(x, y, 0, .5); [add(x, lp(cut(406757, .04, .12, rnd(.7, 1.)), 1800), .35 + .04 * k, 1.) for k in range(14)]; add(x, lp(cut(148972, .15, .36, .8), 1600), .5, .9); save('arm_touch', x)
    d = 3.2; x = zeros(d); add(x, low(34, .6, 2.), 0, 2.6); add(x, swell(lp(cut(320330, 2.28, 2.6, .8), 700), .02, .9), 0, 2.); add(x, bubbles(.1, 2.8, .8), .05, 1.); add(x, bubbles(3., 2.4, .6), .2, .8); add(x, lp(cut(82270, 8., 3., 1.), 400), 0, .6); t = np.arange(len(x)) / SR; save('taken', np.tanh(x * np.exp(-t / 1.6)))

if __name__ == '__main__':
    for f in sys.argv[1:] or ('boat', 'wave', 'under', 'deep'): globals()[f]()
    credits()
