#!/usr/bin/env python3
"""Every sound in "Meet Your Match" that is not a voice: matches, rain, a wooden house at night, and somebody walking about in it.
Usage: python3 tools/build_dark_real.py [matches night stairs room breaker him]"""
import sys
import numpy as np
from real import *

def matches():
    for i, (k, a, d, by) in enumerate(((189299, 1.36, 1.9, 1.), (424383, 1.68, 1.4, 1.), (423809, .055, 1.1, .95), (424383, 3.05, 1.1, .95))):          # the scrape, the flare, and the first breath of the flame
        x = zeros(2.4); add(x, cut(k, a, d, by, a=.001, d=.4), 0, 1.); add(x, cut(237402, .1, 2., 1., a=.2, d=.8), .2, .10); save(f'match_light{i}', x, 1.)
    for i, (k, a, d) in enumerate(((237391, 0, .16), (248236, .61, .16), (205096, .61, .14))): x = zeros(.4); add(x, cut(k, a, d, .95, a=.001), 0, 1.); add(x, cut(248241, .21, .16, 1., a=.002), .03, .4); save(f'match_miss{i}', x, -1.)
    s = 6; save('match_loop', ring(cut(237402, .1, 3.2, 1., lo=600), 2.4, .7), -14.)
    x = zeros(1.1); add(x, cut(237406, 0, .9, 1.1, a=.002, d=.4), 0, .8); add(x, cut(237391, .53, .10, .8), .02, .5); save('match_ends', x, -3.)                # it has reached your fingers
    x = zeros(1.5); add(x, cut(242867, .24, .30, .95, a=.01, d=.1), 0, 1.); add(x, cut(204531, 2.7, 1.2, 1., a=.05, d=.5), .18, .35); save('blow', x, 1.)
    x = zeros(1.0); add(x, cut(406645, 2.84, .36, 1., a=.01, d=.1, tidy=True), 0, 1.); add(x, cut(237406, .3, .5, 1.3, a=.01, d=.3), .16, .12); save('match_out', x, -5.)
    x = zeros(.9); add(x, cut(245856, .33, .75, 1., a=.004), 0, 1.); save('box_full', x)
    x = zeros(.9); add(x, cut(245856, 3.93, .80, 1., tidy=True, a=.004), 0, 1.); save('box_few', x, -2.)
    x = zeros(.8); add(x, cut(288936, 2.97, .28, 1., tidy=True, a=.004), 0, 1.); add(x, cut(288936, 3.51, .22, 1.05, tidy=True, a=.004), .33, .8); save('box_one', x, -4.)
    x = zeros(.7); add(x, cut(245856, 2.45, .50, 1.1, a=.004), 0, .8); add(x, cut(249931, .69, .15, .8), .28, .5); save('box_up', x, -2.)
    x = zeros(1.4); add(x, cut(370362, 0, .9, .9, a=.004, d=.4), 0, 1.); save('candle_on', x, -5.)
    x = zeros(.5); add(x, cut(237391, .53, .10, .7, a=.0005), 0, 1.); add(x, cut(249931, 1.05, .12, 1.6, a=.0005), .0, .7); save('match_snaps', x, -2.)

def night():
    s = 18; save('window_rain_loop', ring(cut(54964, 0., 13., .72, a=.3, d=.3), s, 1.) * 1. + .8 * ring(cut(398741, 1., 21.8, 1.), s, 2.5), -5.)
    save('clock_loop', ring(cut(116636, 3.86, 8.4, 1., tidy=True), 8, .10), -9.)
    x = cut(187772, 4.8, 9.6, .95, a=.5, d=3.); save('thunder0', lp(x, 1400, 1), 1.); x = cut(200990, .5, 9.4, .85, a=.3, d=3.); save('thunder1', lp(x, 900, 1), 1.)
    # Downstairs, in the cupboard: somebody pulls the big switch, and the house runs down.
    x = zeros(1.6); add(x, cut(128178, 3.87, .28, .62, a=.0008), 0, 1.); add(x, cut(249931, 1.51, .26, .6, a=.0008), .015, .8); add(x, low(74, .05), 0, .5); save('big_switch', wet(lp(x, 1700, 1), 1.2, .40, 1800), 0.)
    x = zeros(.6); add(x, cut(249931, .69, .16, .9, a=.0006), 0, 1.); save('lamp_click', x, -3.)

STAIR = ((5.32, .36), (5.73, .28), (4.19, .8), (6.31, .48), (10.80, .52), (12.18, .62), (11.51, .44), (8.92, .85))
def stairs():
    for i, (a, d) in enumerate(STAIR): x = zeros(1.5); add(x, cut(265754, a, d, .86, tidy=True, a=.004, d=.08), 0, 1.); save(f'tread{i}', wet(lp(x, 2600, 1), 1.0, .32, 2200), 0.)
    for i, (k, a, d, by) in enumerate(((248258, .07, 1.05, .9), (164494, .87, .75, .85), (248258, 1.76, .64, .8))): x = zeros(1.7); add(x, cut(k, a, d, by, tidy=True, a=.02, d=.1), 0, 1.); save(f'board{i}', wet(x, .5, .14), 0.)

def room():
    x = zeros(1.3); add(x, cut(345312, 4.45, .66, .85, tidy=True, a=.003), 0, 1.); save('bedroom_knob', wet(x, .4, .12), 0.)
    x = zeros(6.); add(x, cut(125956, .2, 5.4, .92, tidy=True, a=.3, d=.6), 0, 1.); save('bedroom_door', wet(x, .5, .14), 0.)
    x = zeros(1.8); add(x, cut(125956, 4.2, 1.2, 1., tidy=True, a=.2, d=.1), 0, .45); add(x, cut(128178, 1.27, .26, .75, a=.001), .95, 1.); add(x, low(90, .04), .95, .3); save('bedroom_shut', wet(x, .5, .14), 0.)
    x = zeros(1.4); add(x, cut(232918, 5.12, .5, 1., tidy=True, a=.01), 0, .35); add(x, cut(128178, 3.87, .28, .95, a=.001), .52, 1.); save('key_turns', wet(x, .4, .12), 0.)
    x = zeros(1.5); add(x, cut(345102, .76, .95, .9, tidy=True, a=.02), 0, 1.); add(x, cut(97167, 1.16, 1.2, .8, tidy=True, a=.1), 0, .5); save('curtain_pulled', wet(x, .3, .10), 0.)
    x = zeros(1.); add(x, cut(361154, .61, .28, .9), 0, 1.); add(x, cut(269379, 1.05, .24, .9), .05, .8); save('cord_pulled', x, 0.)
    x = zeros(.5); add(x, bp(cut(269379, 1.05, .24), 330, 3300), .02, 1.); save('extension', x, 0.); save('lamp_flick', cut(84526, 0, .15, 1.1, a=.0004), -4.)

def breaker():
    """The box in the basement: a big handle, china fuses, and what happens when it is made to hold."""
    x = zeros(1.4); add(x, cut(128178, 3.87, .28, .70, a=.0008), .02, 1.); add(x, cut(249931, 1.51, .26, .62, a=.0008), 0, .8); add(x, cut(94131, .02, .5, .8, a=.002), .03, .35); add(x, low(82, .05), .02, .5); save('lever_up', wet(lp(x, 5200, 1), .7, .20), 0.)
    x = zeros(1.4); add(x, cut(94131, .02, .5, .9, a=.002), 0, .6); add(x, cut(249931, .69, .16, .7, a=.0008), .10, .9); add(x, cut(249931, .69, .16, .85, a=.0008), .19, .45); add(x, low(95, .04), .10, .4); save('lever_falls', wet(lp(x, 5200, 1), .7, .20), 0.)
    x = zeros(.7); add(x, cut(35837, 0., .36, .8, a=.004), 0, .8); add(x, cut(249931, .69, .12, 1.3, a=.0005), .20, .5); save('fuse_out', wet(x, .4, .10), 0.)
    x = zeros(.8); add(x, cut(35837, 0., .30, .9, a=.004), 0, .6); add(x, cut(214192, .34, .20, .8, a=.0006), .20, .7); add(x, cut(249931, .69, .14, .95, a=.0005), .21, .8); save('fuse_in', wet(x, .4, .10), 0.)
    x = zeros(.8); add(x, cut(214192, .74, .16, .75, a=.0008), 0, 1.); add(x, cut(249931, .69, .12, .6, a=.001), .004, .4); save('fuse_down', wet(x, .5, .14), 0.)
    x = zeros(4.); add(x, cut(262510, .54, 3.0, .85, tidy=True, a=.01, d=.5), 0, .9); t = T(4.); add(x, (np.sin(2 * np.pi * 50 * t) + .7 * np.sin(2 * np.pi * 100 * t + 1) + .3 * np.sin(2 * np.pi * 200 * t) + .15 * np.sign(np.sin(2 * np.pi * 100 * t))) * .10 * np.minimum(t / .5, 1), 0, 1.); save('breaker_hum', x, -3.)
    x = zeros(2.6); add(x, cut(171378, 13.0, 1.2, .8, a=.0004, d=.3), .0, .9); add(x, cut(396240, .12, 1.0, .75, a=.0004, d=.4), 0, 1.); add(x, cut(249931, 1.51, .26, .5, a=.0004), 0, 1.); add(x, low(58, .12, .6), 0, 1.); save('breaker_blows', wet(x, 1.1, .30, 3000), 3.)
    x = zeros(3.); add(x, cut(262510, 8.78, .3, .9, a=.0006), 0, .5); add(x, cut(262510, .54, 2.2, 1., tidy=True, a=.02, d=.6), .05, .8); save('light_on', x, -3.)
    x = zeros(3.6); add(x, cut(188204, 3.42, 1.9, .8, tidy=True, a=.03, d=.2), 0, 1.); add(x, cut(128178, 1.27, .24, .8, a=.001), 1.95, .5); save('chair_drawn', wet(x, .9, .24), 0.); x = zeros(2.4); add(x, cut(159645, .60, 1.2, .8, tidy=True, a=.03, d=.3), .1, .9); add(x, cut(188204, 20.26, .4, .85, tidy=True), 0, .5); save('chair_sat', wet(x, .8, .2), 0.)

def him():
    for i, (a, d) in enumerate(((.97, .8), (4.95, .5), (5.53, .5), (2.11, .24))): x = zeros(1.1); add(x, cut(369835, a, d, .82, tidy=True, a=.006, d=.06), 0, 1.); add(x, cut(97167, 3.86, .5, .85, tidy=True, a=.05), 0, .18); save(f'sock{i}', wet(x, .3, .10), 0.)
    for i, (k, a, d) in enumerate(((97171, 4.05, 2.2), (97167, 3.86, 2.1))): save(f'robe{i}', cut(k, a, d, .85, tidy=True, a=.2, d=.4), -2.)
    x = zeros(2.6); add(x, cut(159645, .60, 1.36, .62, tidy=True, a=.05, d=.3), 0, .8); add(x, cut(159645, 4.2, 1.16, .55, tidy=True, a=.05, d=.3), .25, .5); add(x, cut(97171, 11.72, 1.6, .7, tidy=True, a=.1, d=.3), 0, .7); add(x, low(48, .20, .8), .05, .6); save('mattress', x, 0.)
    save('man_in', cut(394732, .3, 1.7, .72, tidy=True, a=.2, d=.3), 0.); save('man_out', cut(398944, .2, 1.45, .70, tidy=True, a=.1, d=.5), 0.)
    x = zeros(4.6); add(x, cut(202606, .5, 1.6, .9, tidy=True, a=.2, d=.3), 0, .7); add(x, cut(202606, 2.36, 2.2, .9, tidy=True, a=.2, d=.6), 2.0, 1.); save('man_line', bp(x, 330, 3300), 0.)
    save('shush', cut(240381, .03, 1.1, .86, a=.05, d=.25), 0.)

if __name__ == '__main__':
    for f in sys.argv[1:] or ('matches', 'night', 'stairs', 'room', 'breaker', 'him'): globals()[f]()
    credits()
