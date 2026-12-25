#!/usr/bin/env python3
"""The real sounds of "The Bigger They Are...": gales, a lift, climbing gear, creaking steel, springs and thunder.
Usage: python3 tools/build_mast_real.py [wind lift hands steel falls]   (run after build_mast_audio.py, which still makes the radio's squelch)"""
import sys
import numpy as np
from real import *

CREAK = [(125956, .3, 2.8), (429130, 2.95, 2.1), (390124, .06, 2.3), (340636, .03, .25), (73257, 17., 1.9), (402464, .08, 1.7), (125956, 3.1, 2.9)]
def creak(i, by=.5, s=None): k, a, d = CREAK[i % 7]; return cut(k, a, s * by if s else d, by, tidy=True, a=.08, d=.25)
def clank(i, by=1.): k, a, s = [(340632, .23, .95), (235615, 1.27, .9), (209656, .03, .32), (340633, .13, .68), (365569, .068, .5), (214232, 3.57, 1.2)][i % 6]; return cut(k, a, s, by, tidy=True, a=.0008)
def ping(i, by=1.): k, a, s = [(364785, .49, .8), (369112, .055, .6), (392070, 4.49, .3), (340564, .05, .3)][i % 4]; return cut(k, a, s, by, tidy=True, a=.0005)

def wind():
    s = 16; whistle = lambda x, g, n: [at_loop(x, cut(407024, .02, 7.2, by, a=1.2, d=2.), at, g) for at, by in ((1., .92), (8.6, .8), (12., 1.05))[:n]]
    x = ring(cut(422859, .5, 10.4, .55, a=.4, d=.4), s, 2.) + .7 * ring(np.tile(cut(425044, .7, 3.9, .7, a=.8, d=.8, lo=120), 4), s, 2.) + .25 * ring(lp(cut(256862, 5., 19.), 2200), s, 3.); whistle(x, .45, 2); save('wind_loop', x)
    x = ring(cut(256862, 2., 20., lo=160), s, 3.5) * .5 + 1.1 * ring(cut(422859, .5, 10.4, .56, a=.4, d=.4), s, 2.) + 1. * ring(np.tile(cut(425044, .7, 3.9, .8, a=.8, d=.8, lo=120), 5), s, 2.); whistle(x, .9, 3); save('gale_loop', x)
    s = 8; save('rush_loop', ring(cut(344887, 4., 14., 1.4), s, 1.8) + .8 * ring(cut(256862, 9.5, 13., 1.25), s, 2.) + .25 * ring(cut(76404, .1, 4.1, .43), s, 1.4))

def lift():
    s = 4; x = ring(cut(117620, 14., 6.6), s, 1.2) + .5 * ring(cut(340633, .2, 8., 1.), s, 1.); [at_loop(x, cut(386172, 0, .5, .8), at, .4) for at in (.3, 1.32, 2.28, 3.3)]; save('hoist_loop', x)
    x = zeros(2.1); add(x, clank(0, .9), 0, 1.1); add(x, clank(3), .16, .6); add(x, cut(117620, 13.5, 1.8, 1., a=.3, d=.6), .1, .6); save('hoist_go', wet(x, .5, .12))
    x = zeros(2.7); add(x, clank(0, .75), 0, 1.2); add(x, cut(332661, .01, .4, .8), 0, 1.1); add(x, clank(1, .8), .02, .7); [add(x, cut(185838, 2.81 + .06 * k, .25, .9), .12 + .13 * k, .6 * .7 ** k) for k in range(5)]; add(x, creak(3, .5), .5, .3); save('hoist_stop', np.tanh(wet(x, .6, .18) * 1.1))
    x = zeros(3.); add(x, creak(3, .9), .02, .45); add(x, clank(5, .65), .50, 1.2); add(x, clank(0, .65), .50, 1.); add(x, cut(332661, .01, .4, .7), .5, 1.2); add(x, clank(4, .7), .78, .9); add(x, clank(1, .8), .98, .6); add(x, clank(2, .8), 1.12, .4); add(x, cut(185838, 2.81, .6), .55, .4); save('gate_drop', np.tanh(x * 1.1))

def hands():
    G = 405043
    x = zeros(.6); add(x, cut(G, 24.43, .3, 1.), .03, 1.); add(x, cut(364785, .49, .2, 1.4), .085, .25); save('hook_on', x); x = zeros(.7); add(x, cut(G, 10.11, .62, 1.), 0); save('hook_try', x); x = zeros(.4); add(x, cut(G, 3.95, .32, 1.05), 0); save('unclip', x)
    x = zeros(.9); add(x, cut(104094, .66, .5, 1.3, tidy=True, a=.05, d=.1), .04, .7); add(x, cut(104094, 1.6, .5, 1.5, tidy=True, a=.05, d=.1), .45, .7); add(x, cut(402461, 14.6, .7, 1., a=.05), .05, .4); add(x, cut(84526, .3, .5, 1.3, a=.05), .1, .12); save('bulb_twist', x)
    x = zeros(1.6); add(x, cut(249931, .69, .16, 1.1), 0, .7); add(x, cut(379407, .01, .2, .9), .15, 1.); y = cut(262510, 4.7, 1.3, 1., a=.05, d=1.); add(x, y, .2, .12); save('bulb_in', x)
    x = zeros(1.); add(x, cut(126465, .98, .92, 1.), .05); x = np.tanh(bp(x, 500, 3000, 3) * 8) + .03 * bp(A.N(1.), 900, 3600); save('bulb_smash', x)         # down the radio
    x = zeros(2.); add(x, cut(221650, 2.88, .42, .9), .0, .8); add(x, cut(218537, 2.73, .16, .8), .30, .5); add(x, clank(0, .8), .86, 1.); add(x, cut(332661, .01, .4), .86, 1.2); add(x, cut(185838, 2.81, .5), .9, .3); save('feet_go', np.tanh(x * 1.1))
    for i, (a, d) in enumerate(((.42, .9), (3.55, 1.4))): x = zeros(d); add(x, cut(97167, [4.2, 1.2][i], d * .8, .8, tidy=True, a=.08, d=.2), 0); save(f'strap_creak{i}', lp(x, 4200))
    x = zeros(1.6); add(x, cut(185838, 2.81, .8), 0, 1.); add(x, cut(259553, .39, .45, .9), .1, .6); add(x, cut(259553, .15, .15), .55, .5); add(x, clank(4), .30, .5); add(x, cut(102960, .4, .6), .75, .3); save('bag_go', x)

def steel():
    for i, by in enumerate((1.1, 1.3, .9, 1.5)): x = zeros(1.7); add(x, cut(33835, 0, .12, .8, a=.0003), 0, 1.2); add(x, cut(119482, [.50, 3.52][i % 2], [1.5, .8][i % 2], by, tidy=True, a=.001, d=.4), .005, 1.); add(x, ping(0, by * 1.4), 0, .6); save(f'strand{i}', wet(x, 1.4, .25, 6000))          # one wire out of the rope
    for i, (d, by, k) in enumerate(((2.2, .75, 1), (3.4, .5, 4), (1.6, .8, 5), (4.2, .45, 6), (2.8, .5, 1))): x = zeros(d); add(x, creak(k, by, min(d, CREAK[k][2] / by)), .0, 1.); add(x, creak([4, 2, 1, 5, 2][i], by * .8, d * .7), d * .2, .5); save(f'mast_creak{i}', wet(x, 1.6, .28, 2800))
    for i in range(3): save(f'mast_ping{i}', wet(ping([1, 0, 3][i], [.8, .75, .7][i])[:int(1.2 * SR)], 1.5, .35, 4000))
    x = zeros(6.); add(x, cut(33835, 0, .12, .6, a=.0003), 0, 2.); add(x, clank(5, .5), 0, 1.6); add(x, cut(200990, .54, 3., 1.3, a=.002, d=1.), 0, 1.3); add(x, low(32, .3, 1.6), 0, 2.4); [add(x, cut(119482, .50, 1.5, by, tidy=True, a=.001, d=.6), .02 * k, .8) for k, by in enumerate((.5, .7, 1.))]      # the big one
    [add(x, cut(191766, .14, .8, by, a=.02), at, g) for at, by, g in ((.18, 1., 2.2), (.75, .7, 1.8), (1.4, .5, 1.2))]; add(x, cut(147589, .2, .4, .8), 1.7, .5); add(x, clank(4, .6), 2.1, .4); save('stay_go', np.tanh(wet(x, 2.8, .3, 3000) * .9)); save('stay_go_far', lp(wet(x, 3., .7, 1600), 1300))

def falls():
    x = zeros(5.); add(x, creak(5, .4, 3.8), 0, 1.); add(x, creak(4, .4, 4.), .5, 1.); add(x, creak(1, .4, 4.6), .2, .9); add(x, creak(5, .3, 3.5), 1.2, .5); [add(x, [ping(1, .8), clank(1, .7), ping(1, 1.1), clank(0, .6), ping(0, .7)][k], at, .8) for k, at in enumerate((.2, .5, 1.3, 2.2, 2.6))]; save('lurch', np.tanh(wet(x, 2.2, .35, 2400)))
    d = 21.; x = zeros(d); t = np.arange(len(x)) / SR; e = .10 + .90 * (t / d) ** 1.5; at = 0.                                  # the whole thing going over
    while at < d - 1: q = at / d; y = creak(R.randint(7), rnd(.28, .5) + .15 * q); add(x, y[:max(1, len(x) - int(at * SR))], at, rnd(.6, 1.)); at += rnd(.9, 1.5) * (1.25 - q)
    for k in range(52): at = d * (1 - (1 - (k + R.rand()) / 52) ** 1.6); y = clank(R.randint(6), rnd(.5, 1.)) if R.rand() < .5 else ping(R.randint(4), rnd(.6, 1.2)); at = min(at, d - .6); add(x, y[:max(1, len(x) - int(at * SR) - 1)], at, .25 + .6 * at / d)
    for a in (4.6, 9.4, 13.1, 16.2, 18.6): add(x, cut(33835, 0, .12, .6, a=.0003), a, 1.4); add(x, cut(119482, .50, 1.5, .8, tidy=True, a=.001), a, .8); add(x, cut(191766, .14, .8, .8, a=.02), a + .2, 1.1)
    x = x * e + ring(cut(344887, 0, 19., .8), d, 2.) * e ** 1.8 * 1.3; save('mast_falls', np.tanh(x * 1.5))

if __name__ == '__main__':
    for f in sys.argv[1:] or ('wind', 'lift', 'hands', 'steel', 'falls'): globals()[f]()
    credits()
