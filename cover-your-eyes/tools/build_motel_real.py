#!/usr/bin/env python3
"""The real sounds of "No Vacancy" and of the room with the windows: an old telephone, paper, pipes, a tired fridge, small dry feet.
Usage: python3 tools/build_motel_real.py [room phone feet paper bath ear menu]   (run after build_motel_audio.py and build_menu_audio.py, which still make the light tube, the sign and the answering machine)"""
import sys
import numpy as np
from real import *

def room():
    s = 8; save('fridge_loop', ring(cut(434344, .5, 11.), s, 2.) + .7 * ring(cut(433998, 3., 12.), s, 2.))
    s = 20; x = zeros(s); [at_loop(x, cut(221599, a, d), at, 1.) for a, d, at in ((.2, 7.6, .4), (.2, 5.6, 14.))]; at_loop(x, cut(324783, 10.2, 6.0), 8.2, .8); save('tv_loop', lp(x + .1 * ring(cut(433998, 0, 24.), s, 2.), 520, 3))                             # somebody else's television, through the wall
    for i, (k, a, d) in enumerate(((34268, .41, .5), (273868, .10, .55), (34268, 8.73, .5))): x = zeros(.72); add(x, cut(k, a, d, [1., .95, 1.1][i], tidy=True, a=.002), 0); save(f'tap_drip{i}', x)
    x = zeros(1.4); [add(x, cut(84526, 0, .15, by, a=.0004), a, g) for a, g, by in ((0, 1., 1.), (.07, .6, 1.2), (.16, .8, .9))]; add(x, cut(379407, .01, .22, .9), .43, 1.5); add(x, cut(84526, .3, .7, 1.2), .47, .3); save('tube_die', x)
    x = zeros(.5); add(x, cut(84526, 0, .15, 1.2, a=.0004), 0, 1.); add(x, cut(84526, 0, .12, 1.5, a=.0004), .06, .6); save('tube_tick', x)
    x = zeros(1.8); add(x, cut(421478, .055, .6, .85, a=.0008), 0, 1.6); add(x, cut(412857, .99, .28, .9, a=.001), 0, .6); add(x, cut(128178, 1.29, .24), .05, .6); add(x, cut(332661, .01, .3), 0, .5); save('bathdoor_shut', wet(x, .7, .2))
    x = zeros(1.2); [add(x, cut(164649, .07, .36, by), a, g) for a, g, by in ((0, 1., 1.), (.20, .9, 1.1), (.46, 1., .95))]; [add(x, cut(406270 + k, 0, .12, .8), a, .6) for k, a in enumerate((.01, .21, .36, .47))]; save('bathdoor_rattle', wet(x, .5, .15))
    x = zeros(1.5); add(x, cut(104095, 0., 2., .95, tidy=True, a=.2, d=.3), 0, 1.); save('bathdoor_hinge', wet(x, .6, .2))

def phone():
    x = cut(269380, 1.38, 3.1, 1., a=.002, d=.8); save('phone_ring', wet(x, .8, .15)[:int(3.2 * SR)])
    x = zeros(.7); add(x, cut(269379, 1.05, .24), 0, 1.); add(x, cut(269379, .59, .4), .10, .7); save('phone_up', x)
    x = zeros(1.); add(x, cut(361154, .61, .28), 0, 1.2); [add(x, cut(406270 + k, 0, .12, 1.1), a, g) for k, (a, g) in enumerate(((.17, .7), (.29, .5), (.38, .3)))]; save('phone_drop', x)
    save('dial_loop', bp(ring(cut(158427, .1, 4.8), 4, .6), 300, 3400))

def swarm(s, feet, dry, gap=(.05, .08)):
    """Every one of them walking."""
    x = zeros(s); [at_loop(x, claws(R.randint(4, 11), rnd(1.7, 2.6), gap), rnd(0, s), rnd(.3, 1.)) for k in range(feet)]; [at_loop(x, crackle(rnd(1., 1.7), rnd(.1, .4)), rnd(0, s), rnd(.15, .6)) for k in range(dry)]; return x
def feet():
    s = 6; x = zeros(s)
    for a, n in ((0, 4), (.75, 6), (2.65, 7), (3.85, 9), (4.2, 5), (5.2, 6)): at_loop(x, claws(n, 1.4, (.06, .10)), a, 1.); at_loop(x, crackle(1., .3), a + .1, .35); at_loop(x, lp(cut(431655, rnd(.1, 1.6), .35), 900), a, .4)
    save('inwall_loop', lp(x, 2600))
    s = 8; save('swarm_loop', swarm(s, 150, 110)); y = swarm(s, 260, 300); y += .8 * y.std() / .05 * .05 * ring(cut(326457, .2, 1.5, .16), s, 1.) + .5 * ring(lp(cut(199925, 3.7, 3.7, .4), 2500), s, 1.); save('swarm_big_loop', y)
    s = 6; x = swarm(s, 80, 120); x = x / x.std() * .05; [at_loop(x, cut(398886, rnd(4.4, 8.), 1.2, rnd(.9, 1.3), a=.1, d=.4), rnd(0, s), rnd(.5, 1.)) for k in range(16)]; [at_loop(x, cut([235278, 235279][k % 2], [.0, .06][k % 2], .46, rnd(.6, .9)), rnd(0, s), rnd(.3, .7)) for k in range(12)]; [at_loop(x, cut(137080 + k % 3 * 2, 0, .2, rnd(.8, 1.2)), rnd(0, s), rnd(.3, .7)) for k in range(26)]; save('pour_loop', x)      # falling into a tub
    for i in range(5): x = zeros(.35); add(x, cut([137080, 137082, 137081, 137084, 137085][i], 0, .18, [1., 1.1, .9, 1.05, .95][i], a=.0008), 0, 1.); add(x, crackle(1.2, .1), .0, .5); add(x, claws(3, 2.2, (.06, .09)), .08, .6); save(f'pat{i}', x)
    for i, d in enumerate((.8, 1.1, 1.4)): x = zeros(d); [add(x, claws(R.randint(6, 10), rnd(1.9, 2.4), (.06, .09))[:int(.6 * SR)], a, rnd(.7, 1.)) for a in np.arange(0, d - .35, .28)]; [add(x, crackle(1.4, .15), rnd(0, d - .2), .3) for _ in range(4)]; save(f'scuttle{i}', x)
    for i in range(2): x = zeros([.8, 1.3][i]); [add(x, cut(143118, a, d, .9, tidy=True, a=.02, d=.08), q, 1.) for q, a, d in (((.0, .71, .34), (.38, 5.18, .2), (.55, 1.76, .1)), ((.0, 15.66, .86), (.95, 27.86, .32)))[i]]; save(f'flutter{i}', x)

def paper():
    for i, (k, a, d) in enumerate(((397448, .10, .7), (397450, .26, 1.), (389806, .96, 1.4))): save(f'paper_rip{i}', cut(k, a, d, 1., a=.01, d=.08))
    x = zeros(1.6); add(x, cut(418907, .15, .55), 0, 1.2); [add(x, cut(344433, b, .3), a, g) for a, g, b in ((.45, 1., .2), (.62, .7, 4.1), (.80, .9, 1.7))]; add(x, cut(332661, .01, .25), .82, .4); save('paper_fall', x)
    x = zeros(1.2); [add(x, cut(344433, b, .07, 1.1, a=.002, d=.03), a, g) for a, g, b in ((0, .5, .4), (.09, .8, 1.9), (.16, .5, 4.3), (.4, 1., 7.6), (.47, .6, 15.6), (.8, .5, 18.1))]; save('paper_tick', x)

def bath():
    x = zeros(1.1); add(x, cut(104098, .2, 1.0, 1.2, tidy=True, a=.05, d=.1), 0, 1.); add(x, cut(402461, 9.8, .5), .45, .5); add(x, cut(125343, 2.33, .16), .82, .7); save('tap_turn', wet(x, .6, .2))
    x = zeros(3.4); add(x, cut(144275, 8.05, 1.4, .8, tidy=True, a=.01), 0, 1.); add(x, cut(137028, .03, .9, .7), .85, 1.5); add(x, cut(102702, 1.5, 2.2, .8, a=.1, d=.3), .4, .5); add(x, cut(144275, 2.1, .8, .75, tidy=True), 1.9, .9); add(x, cut(137028, .03, .9, .55), 2.3, .9); save('gurgle', wet(x, 1., .25, 3200))
    for i, hits in enumerate((((0, 1.4),), ((0, 1.2), (.13, .9)), ((0, 1.), (.09, 1.2), (.2, .7)))): x = zeros(1.7); [(add(x, cut([369112, 369110, 369081][i], .055 if i < 2 else .035, .6, [.75, .8, .7][i], a=.0005), a, g), add(x, cut(104370, 4.29, .6, a=.001, d=.3), a, .3 * g)) for a, g in hits]; save(f'pipe_knock{i}', wet(x, .9, .22, 3000))
    x = zeros(1.6); y = cut(167118, .28, .6, .85, a=.004, d=.4); add(x, y, 0, 1.2); add(x, cut(137028, .1, .6, 1.1, lo=200), .10, .7); [add(x, cut(34268, .41 + 1.4 * (k % 2), .2, rnd(.9, 1.2)), .40 + 1.1 * rnd(0, 1) ** 1.5, rnd(.1, .3)) for k in range(5)]; save('shower_cough', wet(x, .8, .25))
    x = zeros(1.5); add(x, cut(365569, .068, .5, .95, a=.0005), 0, 1.2); add(x, cut(259553, .39, .5, .8, a=.0005), 0, 1.); add(x, cut(259553, .15, .16, .85), .21, .8); add(x, cut(259553, .39, .3), .34, .5); add(x, cut(332661, .01, .3), 0, .5); save('head_off', wet(x, .9, .22))

def ear():
    near = lambda s: lp(cut(431655, rnd(.1, 1.9), s, .8, a=.01, d=.05), 3800)                      # against the drum
    d = 2.2; x = zeros(d); [add(x, claws(R.randint(4, 7), 1.5, (.06, .09))[:int(.5 * SR)], a, .6) for a in np.arange(0, 1.6, .24)]; add(x, cut(143118, 15.66, .86, .6, tidy=True, a=.1), .1, .25); x *= np.linspace(.35, 1.25, len(x)); [add(x, near(.2), a, 1.5 * g) for a, g in ((.2, .5), (.75, .7), (1.2, .9), (1.55, 1.1), (1.8, 1.5), (1.95, 1.5))]; add(x, lp(cut(382673, 2.85, .16, .8), 2400), 1.85, .9); save('ear_in', np.tanh(x * 1.2))
    s = 6; x = zeros(s)
    for a in (.6, .85, 1.1, 2.2, 2.45, 3.35, 4.4, 4.65): at_loop(x, claws(4, 1.4, (.05, .08)), a, .7); at_loop(x, near(.18), a, .8)
    for a in (1.5, 3.6, 5.2): at_loop(x, lp(cut(143118, 15.66 + rnd(0, .4), .4, .7, tidy=True), 2200), a, .35)
    save('ear_loop', np.tanh(x)); x = zeros(.5); add(x, claws(3, 1.7, (.05, .07)), 0, 1.); add(x, near(.1), 0, .5); save('ear_tick', x)

def menu():
    x = zeros(1.5); y = cut(188204, 21.2, 1.45, 1., tidy=True, a=.25, d=.3); add(x, y, 0, 1.); add(x, cut(119141, 1.05, 1.3, .95, a=.1, d=.2), .1, .7); t = T(1.5); save('sash_up', x[:len(t)] * np.sin(np.pi * cl(t / 1.5)) ** .3)
    x = zeros(.9); add(x, cut(412857, .99, .28, .85, a=.0008), 0, 1.); add(x, cut(421478, .055, .4, .9, a=.0008), 0, .7); add(x, cut(84526, 0, .2), .012, .25); add(x, cut(84526, 0, .2, 1.2), .05, .15); save('sash_drop', wet(x, .5, .2))
    for i in range(2): x = zeros(1.1); add(x, cut([398749, 398746][i], [.18, 7.1][i], .7, 1.1, tidy=True, a=.05), .05, .3); [add(x, cut(406270 + k % 4, 0, .12, .75 + .06 * k, a=.0008), a, g) for k, (a, g) in enumerate(((0, .9), (.10, 1.), (.21, .6), (.33, .8)))]; save(f'shutter{i}', wet(x, .5, .22))
    s = 16; x = ring(lp(cut(256862, 4., 20., 1.), 420), s, 4.) + .10 * ring(cut(422863, .3, 7.4, .4, a=.5), s, 2.)
    for k, (a, i) in enumerate(((1.4, 0), (5.6, 1), (9.9, 2), (13.3, 0))): at_loop(x, wet(cut(*[(248258, .07, 1.), (164494, .87, .75), (248258, 1.75, .65)][i], .8, tidy=True, a=.05), .8, .25)[:int(1.8 * SR)], a, .45)
    save('attic_loop', x)

if __name__ == '__main__':
    for f in sys.argv[1:] or ('room', 'phone', 'feet', 'paper', 'bath', 'ear', 'menu'): globals()[f]()
    credits()
