#!/usr/bin/env python3
"""The real sounds of "Cold Storage" and of your own body: breath, cloth, a trolley, steel, shoes on tile.
Usage: python3 tools/build_morgue_real.py [body room drawer steel]   (run after build_morgue_audio.py, which still makes the heart, the ears and the two electric hums)"""
import sys
import numpy as np
from real import *
THUD = ((400866, 1.72), (400866, 7.12), (400866, 3.50), (400866, 5.26))      # dull heavy knocks: this scene has its own, no other uses them

FIST = [(254981, .29, .22), (254981, .97, .30), (254981, 2.27, .22), (254981, 2.95, .30), (254981, 2.49, .20)]          # somebody knocking on a steel door
SLAB = [(235615, 1.27, .90), (209656, .03, .32), (372542, .01, .70), (426389, .93, .90)]                               # steel cabinet, locker, oven door
def fist(i, by=1.): k, a, s = FIST[i % 5]; return cut(k, a, s, by, tidy=True, a=.001)
def slab(i, by=1.): k, a, s = SLAB[i % 4]; return cut(k, a, s, by, tidy=True, a=.001)
def shoe(i): return cut(170505, [2.51, .17, 4.47, 1.71, 2.89][i % 5], .30, .95, a=.002)
def scrape(at, s, by=1.): return cut(81193, at, s, by, tidy=True, lo=900, a=.02, d=.05)

def breath():
    """Your own. Slow and soft while nothing is wrong, short and through the mouth when something is, and one sharp one when you are startled."""
    for i, (a, d, to) in enumerate(((1.55, .37, 1.15), (3.06, .60, 1.30), (4.72, .44, 1.20), (8.42, .48, 1.25))): save(f'breath_in{i}', lp(breathe(202271, a, d, to, .62), 5200, 1))
    for i, (k, a, d, to) in enumerate(((430675, .08, .62, 1.10), (430675, 2.08, .74, 1.25), (430675, 3.90, .68, 1.15), (398944, .28, 1.15, 1.30))): save(f'breath_out{i}', lp(breathe(k, a, d, to, .20), 4600, 1))
    for i, (a, da, b, db) in enumerate(((1.55, .37, 2.18, .78), (3.06, .60, 3.88, .74), (4.72, .44, 5.22, .74))): save(f'breath_fast_in{i}', breathe(202271, a, da, da, .55)); save(f'breath_fast_out{i}', breathe(202271, b, db, db, .16))
    save('breath_sharp', cut(409815, .07, .36, .94, a=.02, d=.08, tidy=True, lo=170))
def body():
    breath()
    for i, (a, s) in enumerate(((.06, .9), (.10, 1.9), (7.08, .55))): x = zeros(s); k, b = [(381656, 18.36), (97171, 4.05), (381656, 6.36)][i]; add(x, cut(k, b, s, 1., a=.05, d=.2, tidy=True), 0, 1.); add(x, cut(431655, a, s, 1., a=.05, d=.2, lo=500), 0, .3); save(f'cloth{i}', x)
    x = zeros(1.); add(x, cut(431655, 1.2, 1., 1., lo=500, a=.1, d=.3), 0, .7); add(x, cut(280205, 4.05, .8, .9, lo=700, a=.1, d=.3), .1, .8); save('skin_slide', x)

def room():
    s = 7.2; x = ring(lp(cut(243765, 7., 9.5, .9), 2600), s, 1.)                             # little hard wheels over tile
    for i in range(8): at_loop(x, cut(389687, *[(.57, .32), (1.47, .24), (2.05, .48), (3.09, .5)][i % 4], .92, tidy=True), .30 + i * .9, .22)                             # one of them squeaks
    for i in range(7): at_loop(x, cut(185838, rnd(2.8, 3.), .3, 1.1, a=.03), rnd(0, s), rnd(.10, .3))
    save('gurney_loop', x)
    x = zeros(2.6); add(x, cut(369924, .0, .95, .85, a=.001), 0, 1.6); add(x, cut(*THUD[0], .4, a=.001), 0, .8); [add(x, cut(369924, [3.86, 2.26, 6.10][k], .6, .8, a=.004), .40 + .42 * k, .5 * .55 ** k) for k in range(3)]; save('doors_bang', wet(x, 1.6, .45, 3400))
    x = zeros(1.6); add(x, cut(365569, .068, .5, .8, a=.0005), .0, 1.2); add(x, slab(0, .9), .0, 1.); add(x, cut(185838, 2.81, .5), .10, .4); save('table_clank', wet(x, .9, .3))
    x = zeros(1.); add(x, cut(249931, .69, .16, .85), 0, 1.); add(x, cut(128178, 1.29, .2, 1.1), 0, .5); add(x, cut(84526, 0, .16, 1.2), .05, .3); save('lamp_on', wet(x, .7, .2))
    s = 9; x = ring(cut(273620, 1., 11.), s, 1.5); save('room_loop', lp(x, 2400, 1))
    x = zeros(2.3); add(x, cut(173081, .40, 1.76), .02, 1.); add(x, cut(173081, .42, .6, 1.1), 1.72, .8); save('pen', x)
    x = zeros(.8); add(x, cut(211246, .3, .75), 0, 1.); add(x, cut(344433, .2, .5), .15, .5); save('paper', x)
    x = zeros(.5); add(x, cut(242866, .11, .16), 0); add(x, cut(242866, .11, .16, 1.15), .16, .7); save('penlight', x)
    for i in range(4): x = zeros(.6); add(x, shoe(i), 0, 1.); add(x, cut(218537, [2.74, 4.54, 6.12, 5.30][i], .15, 1.), .10, .10); save(f'step{i}', wet(x, .9, .16, 3200))
    save('switch', wet(cut(249931, 1.51, .26, .85, a=.001), 1., .3)); x = zeros(3.4); add(x, cut(232896, 1.445, 2., .9), .02, 1.); save('far_door', wet(lp(x, 2600), 1.5, .3, 2400))
    save('drip', wet(cut(234528, .03, .3), 1.3, .4))

def drawer():
    s = 3.6; x = .5 * ring(lp(cut(243765, 12.4, 5., 1.), 1800), s, 1.); g = cut(165110, 8.5, 1.45, a=.2, d=.3)
    for i in range(4): at_loop(x, g * rnd(.7, 1.), i * .9, 1.)
    for i in range(6): at_loop(x, cut(185838, rnd(2.25, 2.9), .3, 1.), rnd(0, s), .3)
    save('rollers_loop', x)
    x = zeros(1.6); add(x, cut(165110, 4.19, .5, .8, a=.001), 0, 1.); add(x, slab(3, .75), 0, 1.); add(x, cut(*THUD[1], .4, a=.001), 0, .7); save('tray_stop', A.boxed(x, .35))
    x = cut(394673, 5.0, 2.35, .9, tidy=True, a=.3, d=.6); save('hinge', wet(x, .6, .2))
    x = zeros(2.8); add(x, cut(11582, .31, .6, .72, tidy=True, a=.0005), 0, 1.5); add(x, cut(214232, 3.57, 1.2, .75, tidy=True, a=.0005), .004, 1.4); add(x, slab(0, .7), .0, .5); add(x, cut(*THUD[2], .4, .8, a=.001), 0, 1.2); add(x, low(40, .14), 0, 1.6); save('door_shut', np.tanh(A.boxed(x, .4) * 1.1))
    x = zeros(1.4); add(x, cut(125343, 4.5, .28, 1.), .0, .4); add(x, cut(128178, 3.96, .3, .9), .29, .7); add(x, cut(214232, 3.57, 1.1, .85, a=.0005), .46, 1.7); add(x, cut(*THUD[3], .3, a=.001), .46, .5); save('latch', wet(x, .5, .15))
    x = zeros(1.3); [add(x, cut(84526, 0, .15, by, a=.0005), a, g) for a, g, by in ((0, 1., 1.3), (.17, .5, 1.5), (.42, .7, 1.2), (.95, .35, 1.4))]; save('bulb_cool', x)
    s = 3; x = zeros(s)                                                                             # one cockroach, very near
    for a, n in ((.0, 5), (.42, 4), (.8, 7), (1.65, 5), (1.95, 8), (2.75, 3)): at_loop(x, claws(n, 2.3, (.06, .09)), a, rnd(.7, 1.)); at_loop(x, crackle(1.7, .12), a + .1, .18)
    save('roach_loop', x)

def steel():
    for i in range(5): x = zeros(.9); add(x, fist(i, [.8, .85, .75, .8, .9][i]), 0, 1.); add(x, slab(i, 1.05)[:int(.3 * SR)], 0, .2); add(x, low(70, .04), 0, .6); save(f'knock{i}', A.boxed(x, .35))
    for i in range(4): x = zeros(1.6); add(x, slab(i, [.72, .78, .75, .7][i]), 0, 1.); add(x, fist(i, .6), .003, .9); add(x, cut(*THUD[i % 4], .4, a=.001), 0, .9); add(x, cut(185838, 2.81, .4), .03, .2); save(f'bang{i}', np.tanh(A.boxed(x, .45) * 1.4))
    for i, a in enumerate((5.4, 7.1, 9.3, 11.6)): save(f'nails{i}', scrape(a, .36 + .07 * i, 1.05))
    x = zeros(1.5); [add(x, scrape(6.2 + 1.7 * k, .42 + .05 * k, .95), at, .8 + .1 * k) for k, at in enumerate((0, .46, .92))]; save('next_nails', A.through(x, 1500))

if __name__ == '__main__':
    for f in sys.argv[1:] or ('body', 'room', 'drawer', 'steel'): globals()[f]()
    credits()
