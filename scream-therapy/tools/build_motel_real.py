#!/usr/bin/env python3
"""The real sounds of "No Vacancy" and of the room with the windows: an old telephone, paper, pipes, a tired fridge, small dry feet.
Usage: python3 tools/build_motel_real.py [room phone feet paper bath ear basin menu]   (run after build_motel_audio.py and build_menu_audio.py, which still make the light tube, the sign and the answering machine)"""
import sys
import numpy as np
from real import *
THUD = ((401041, 3.54), (330523, .0), (389665, .46), (330523, .52))      # dull heavy knocks: this scene has its own, no other uses them
WOOD = ((330523, .0), (330523, .52), (401041, .18))

def room():
    s = 8; save('fridge_loop', ring(cut(434344, .5, 11.), s, 2.) + .7 * ring(cut(433998, 3., 12.), s, 2.))
    s = 20; x = zeros(s); [at_loop(x, cut(221599, a, d), at, 1.) for a, d, at in ((.2, 7.6, .4), (.2, 5.6, 14.))]; at_loop(x, cut(324783, 10.2, 6.0), 8.2, .8); save('tv_loop', lp(x + .1 * ring(cut(433998, 0, 24.), s, 2.), 520, 3))                             # somebody else's television, through the wall
    for i, (k, a, d) in enumerate(((34268, .41, .5), (273868, .10, .55), (34268, 8.73, .5))): x = zeros(.72); add(x, cut(k, a, d, [1., .95, 1.1][i], tidy=True, a=.002), 0); save(f'tap_drip{i}', x)
    x = zeros(1.4); [add(x, cut(84526, 0, .15, by, a=.0004), a, g) for a, g, by in ((0, 1., 1.), (.07, .6, 1.2), (.16, .8, .9))]; add(x, cut(379407, .01, .22, .9), .43, 1.5); add(x, cut(84526, .3, .7, 1.2), .47, .3); save('tube_die', x)
    x = zeros(.5); add(x, cut(84526, 0, .15, 1.2, a=.0004), 0, 1.); add(x, cut(84526, 0, .12, 1.5, a=.0004), .06, .6); save('tube_tick', x)
    x = zeros(1.8); add(x, cut(421478, .055, .6, .85, a=.0008), 0, 1.6); add(x, cut(412857, .99, .28, .9, a=.001), 0, .6); add(x, cut(128178, 1.29, .24), .05, .6); add(x, cut(*THUD[0], .3, a=.001), 0, .5); save('bathdoor_shut', wet(x, .7, .2))
    x = zeros(1.2); [add(x, cut(164649, .07, .36, by), a, g) for a, g, by in ((0, 1., 1.), (.20, .9, 1.1), (.46, 1., .95))]; [add(x, cut(*WOOD[k % 3], .12, .8), a, .6) for k, a in enumerate((.01, .21, .36, .47))]; save('bathdoor_rattle', wet(x, .5, .15))
    x = zeros(1.5); add(x, cut(104095, 0., 2., .95, tidy=True, a=.2, d=.3), 0, 1.); save('bathdoor_hinge', wet(x, .6, .2))

def phone():
    x = cut(269380, 1.38, 3.1, 1., a=.002, d=.8); save('phone_ring', wet(x, .8, .15)[:int(3.2 * SR)])
    x = zeros(.7); add(x, cut(269379, 1.05, .24), 0, 1.); add(x, cut(269379, .59, .4), .10, .7); save('phone_up', x)
    x = zeros(1.); add(x, cut(361154, .61, .28), 0, 1.2); [add(x, cut(*WOOD[k % 3], .12, 1.1), a, g) for k, (a, g) in enumerate(((.17, .7), (.29, .5), (.38, .3)))]; save('phone_drop', x)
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
    x = zeros(1.6); add(x, cut(418907, .15, .55), 0, 1.2); [add(x, cut(344433, b, .3), a, g) for a, g, b in ((.45, 1., .2), (.62, .7, 4.1), (.80, .9, 1.7))]; add(x, cut(*THUD[1], .25, a=.001), .82, .4); save('paper_fall', x)
    x = zeros(1.2); [add(x, cut(344433, b, .07, 1.1, a=.002, d=.03), a, g) for a, g, b in ((0, .5, .4), (.09, .8, 1.9), (.16, .5, 4.3), (.4, 1., 7.6), (.47, .6, 15.6), (.8, .5, 18.1))]; save('paper_tick', x)

def bath():
    for i, (k, d) in enumerate(((109826, .5), (109831, .62), (109825, .46))): x = zeros(1.2); add(x, cut(k, 0, d, .55, a=.01, d=.06), 0, 1.); add(x, lp(cut(k, 0, d, .30, a=.02, d=.1), 2600), .02, .5); add(x, cut(125343, 2.33, .16, .8), .72, .45); add(x, lp(cut(421519, .72, .7, .6, a=.2, d=.3), 900), .25, .35); save(f'tap_turn{i}', wet(x, .5, .16))      # rust, turned by hand
    x = zeros(3.4); add(x, cut(144275, 8.05, 1.4, .8, tidy=True, a=.01), 0, 1.); add(x, cut(137028, .03, .9, .7), .85, 1.5); add(x, cut(102702, 1.5, 2.2, .8, a=.1, d=.3), .4, .5); add(x, cut(144275, 2.1, .8, .75, tidy=True), 1.9, .9); add(x, cut(137028, .03, .9, .55), 2.3, .9); save('gurgle', wet(x, 1., .25, 3200))
    for i, hits in enumerate((((0, 1.4),), ((0, 1.2), (.13, .9)), ((0, 1.), (.09, 1.2), (.2, .7)))): x = zeros(1.7); [(add(x, cut([369112, 369110, 369081][i], .055 if i < 2 else .035, .6, [.75, .8, .7][i], a=.0005), a, g), add(x, cut(104370, 4.29, .6, a=.001, d=.3), a, .3 * g)) for a, g in hits]; save(f'pipe_knock{i}', wet(x, .9, .22, 3000))
    x = zeros(1.6); y = cut(167118, .28, .6, .85, a=.004, d=.4); add(x, y, 0, 1.2); add(x, cut(137028, .1, .6, 1.1, lo=200), .10, .7); [add(x, cut(34268, .41 + 1.4 * (k % 2), .2, rnd(.9, 1.2)), .40 + 1.1 * rnd(0, 1) ** 1.5, rnd(.1, .3)) for k in range(5)]; save('shower_cough', wet(x, .8, .25))
    x = zeros(1.5); add(x, cut(365569, .068, .5, .95, a=.0005), 0, 1.2); add(x, cut(259553, .39, .5, .8, a=.0005), 0, 1.); add(x, cut(259553, .15, .16, .85), .21, .8); add(x, cut(259553, .39, .3), .34, .5); add(x, cut(*THUD[2], .3, a=.001), 0, .5); save('head_off', wet(x, .9, .22))

def ear():
    near = lambda s: lp(cut(431655, rnd(.1, 1.9), s, .8, a=.01, d=.05), 3800)                      # against the drum
    d = 2.2; x = zeros(d); [add(x, claws(R.randint(4, 7), 1.5, (.06, .09))[:int(.5 * SR)], a, .9) for a in np.arange(0, 1.6, .24)]; add(x, cut(143118, 15.66, .86, .6, tidy=True, a=.1), .1, .25); x *= np.linspace(.45, 1.25, len(x)); [add(x, near(.2), a, 1.5 * g) for a, g in ((.2, .5), (.75, .7), (1.2, .9), (1.55, 1.1), (1.8, 1.5), (1.95, 1.5))]; add(x, lp(cut(382673, 2.85, .16, .8), 2400), 1.85, .9); save('ear_in', np.tanh(x * 1.2))
    # All the way across, inside your head: feet on bone, something dragging along after them, a stop to feel about, and on.
    d = 4.8; x = zeros(d); soft = zeros(d); go = lambda a: .15 if 1.75 < a < 2.15 or 3.15 < a < 3.4 else 1.
    [add(x, claws(R.randint(3, 6), rnd(1.0, 1.25), (.06, .10))[:int(.42 * SR)], a, go(a) * rnd(.8, 1.1)) for a in np.arange(0, d - .5, .17)]; [add(soft, near(rnd(.16, .34)), a, go(a) * rnd(.7, 1.2)) for a in np.arange(0, d - .4, .21)]; [add(soft, lp(cut(249811, b, .22, .9, a=.002), 1500), a, .5) for a, b in ((.62, 3.92), (1.70, .62), (2.35, 3.58), (3.10, 2.56), (4.2, 3.92))]
    [add(x, crackle(.8, .22), a, .4 * go(a)) for a in np.arange(.1, d - .4, .33)]; [add(soft, lp(cut(143118, 15.66 + rnd(0, .3), .5, .6, tidy=True), 1800), a, .6) for a in (1.85, 3.2)]; t = T(d)[:len(x)]; deep = np.sin(np.pi * cl(t / d)) ** 1.5
    save('ear_across', np.tanh(.9 * (x * (1 - .75 * deep) + 1.1 * lp(x, 1500) * deep + soft * (.7 + .5 * deep))))
    x = zeros(1.15); add(x, claws(6, 1.6, (.05, .07)), 0, .9); add(x, near(.25), .05, .9); add(x, cut(382673, 2.85, .16, 1.), .34, 1.1); add(x, cut(431448, .0, .35, 1.3, tidy=True, a=.002, d=.1), .40, .8); add(x, cut(143118, .71, .34, .9, tidy=True), .52, .7); add(x, cut(401194, 23.44, .5, 1., tidy=True, a=.05, d=.12), .60, .9); save('ear_out', x)
    save('fly_loop', ring(hp(cut(401194, 23.0, 1.9, 1., tidy=True, a=.001, d=.001), 110), 1.4, .4))

def basin():
    """The pipe under the washbasin, the china, and what was in there."""
    for i, (a, by) in enumerate(((.41, .85), (1.81, .95))): x = zeros(.9); add(x, cut(34268, a, .5, by, tidy=True, a=.002), 0, 1.); save(f'basin_drip{i}', wet(x, .5, .35, 4000))
    x = zeros(4.6); add(x, cut(222879, 16.3, 4.18, .82, a=.1, d=.5), 0, 1.); add(x, cut(268340, 2.12, 3.2, .7, a=.05, d=.6), .2, .8); add(x, cut(137028, .03, .9, .5), 2.9, .9); save('basin_gurgle', wet(x, .9, .2, 3400))
    for i in range(3): x = zeros(.6); [add(x, cut(418513, 2.20 + rnd(0, .9), rnd(.05, .10), rnd(1.1, 1.5), a=.002, d=.03), a, rnd(.4, 1.)) for a in np.cumsum(np.full(5, .09) + .04 * R.rand(5))]; add(x, crackle(1.1, .2), .1, .35); save(f'feel{i}', wet(x, .4, .2))
    x = zeros(.7); add(x, cut(418513, 2.2, 1.0, 1.9, a=.002, d=.1), 0, 1.); add(x, crackle(1.2, .25), .05, .6); add(x, cut(137028, .1, .4, .8), .25, .5); save('feel_gone', wet(x, .5, .22))
    for i, (g, by) in enumerate(((.8, .80), (1., .70))): x = zeros(1.4); add(x, cut(418523, 2.18, .36, by, a=.0006, d=.12), 0, 1.2); add(x, cut(401041, 3.54, .5, .7, a=.0008, d=.2), 0, .9); add(x, cut(208696, 2.54, .3, 1.1, a=.001), .10, .15 + .2 * i); add(x, cut(104370, 4.29, .6, .8, a=.001, d=.3), .01, .4); save(f'china_hit{i}', wet(x, .8, .2) * g)
    x = zeros(2.8); add(x, cut(430702, .36, 1.8, .85, a=.0006, d=.4), 0, 1.4); add(x, cut(401041, 3.54, .6, .6, a=.0008, d=.25), 0, 1.); add(x, cut(208696, 2.54, .7, .9, a=.001, d=.2), .16, .8); add(x, cut(208696, 3.62, .7, 1.1, a=.001, d=.2), .46, .7); [add(x, cut(369981, rnd(.2, 1.5), .16, rnd(1.2, 1.6), a=.002), a, rnd(.2, .6)) for a in (.55, .68, .84, 1.0, 1.3, 1.62)]; save('china_break', wet(x, .9, .2))
    # its weight, its shell, its breath
    for i, (k, a) in enumerate(((330523, 0.), (330523, .52), (405705, 0.))): x = zeros(.5); add(x, cut(418523, 2.18, .20, 1.25, a=.0006, d=.05), 0, .8); add(x, cut(k, a, .22, 1.1, a=.001, d=.08), 0, .7); add(x, cut(418513, 2.4 + .2 * i, .16, 1., a=.002), .05, .7); save(f'big_step{i}', wet(x, .4, .15))
    x = zeros(1.9); [add(x, cut(k, a, sec, by, a=.04, d=.15), at, g) for k, a, sec, by, at, g in ((378288, .3, 1.2, .8, 0, .8), (379012, .3, .9, .75, .5, .9), (336625, .2, .8, .8, 1.0, .7))]; [add(x, cut(249811, b, .3, .8, a=.002), a, .7) for a, b in ((.25, 3.92), (.8, .62), (1.35, 3.58))]; [add(x, crackle(.7, .35), a, .6) for a in (.1, .6, 1.2)]; [add(x, cut(418513, 2.3 + .3 * k, .3, .8, a=.01), a, .6) for k, a in enumerate((.35, .9, 1.4))]; save('big_haul', wet(x, .5, .15))
    x = zeros(2.); add(x, cut(398077, .52, 1.9, .8, a=.04, d=.3), 0, 1.); add(x, cut(363103, 13.64, .54, .6, a=.03, d=.2), .1, .7); add(x, crackle(.6, .5), .3, .5); save('big_hiss', x)
    x = zeros(1.1); add(x, cut(117146, 1.92, .9, 1.1, a=.01, d=.2), 0, 1.); add(x, cut(429899, 6.10, 1.0, .6, tidy=True, a=.03, d=.2), 0, .9); add(x, cut(401194, 23.44, 1.0, .55, tidy=True, a=.03, d=.2), 0, .9); save('big_wings', x)
    x = zeros(1.); add(x, cut(401041, 3.54, .5, .75, a=.0008, d=.2), 0, 1.1); add(x, cut(389665, .46, .4, .9, a=.001, d=.15), 0, .9); add(x, cut(249811, .62, .3, .8, a=.001), .03, .7); add(x, cut(418513, 2.2, .6, 1.1, a=.004), .06, .8); save('big_land', x)
    s = 3; x = zeros(s); [at_loop(x, cut(418513, 2.2 + rnd(0, .9), rnd(.08, .2), rnd(.9, 1.3), a=.004), rnd(0, s), rnd(.3, .9)) for _ in range(22)]; [at_loop(x, crackle(rnd(.7, 1.1), rnd(.2, .4)), rnd(0, s), rnd(.3, .8)) for _ in range(14)]; [at_loop(x, cut(249811, pick((3.92, .62, 3.58, 2.56)), .25, rnd(.9, 1.2), a=.002), rnd(0, s), rnd(.3, .7)) for _ in range(9)]; [at_loop(x, cut(382673, 2.85, .16, rnd(.7, 1.)), rnd(0, s), rnd(.3, .6)) for _ in range(6)]; x += .5 * ring(cut(401194, 22.9, 1.9, .55, tidy=True, a=.001, d=.001), s, .4); save('big_face_loop', np.tanh(x))
    x = zeros(1.2); add(x, cut(379343, 0, .5, .8, a=.0008, d=.15), 0, 1.1); add(x, cut(413645, .05, .5, .8, a=.001, d=.15), .03, .9); add(x, cut(249811, .62, .35, .7, a=.0008), .02, 1.); add(x, cut(382673, 2.85, .3, .7), .10, .9); save('big_bite', x)
    # hundreds of them leaving at once
    x = swarm(4.2, 190, 200, (.035, .055)); t = T(4.2)[:len(x)]; save('scatter', x[:len(t)] * cl(t / .25) * cl((4.2 - t) / 2.4) ** 1.3)

def menu():
    x = zeros(1.5); y = cut(188204, 21.2, 1.45, 1., tidy=True, a=.25, d=.3); add(x, y, 0, 1.); add(x, cut(119141, 1.05, 1.3, .95, a=.1, d=.2), .1, .7); t = T(1.5); save('sash_up', x[:len(t)] * np.sin(np.pi * cl(t / 1.5)) ** .3)
    x = zeros(.9); add(x, cut(412857, .99, .28, .85, a=.0008), 0, 1.); add(x, cut(421478, .055, .4, .9, a=.0008), 0, .7); add(x, cut(84526, 0, .2), .012, .25); add(x, cut(84526, 0, .2, 1.2), .05, .15); save('sash_drop', wet(x, .5, .2))
    for i in range(2): x = zeros(1.1); add(x, cut([398749, 398746][i], [.18, 7.1][i], .7, 1.1, tidy=True, a=.05), .05, .3); [add(x, cut(406270 + k % 4, 0, .12, .75 + .06 * k, a=.0008), a, g) for k, (a, g) in enumerate(((0, .9), (.10, 1.), (.21, .6), (.33, .8)))]; save(f'shutter{i}', wet(x, .5, .22))
    s = 16; x = ring(lp(cut(256862, 4., 20., 1.), 420), s, 4.) + .10 * ring(cut(422863, .3, 7.4, .4, a=.5), s, 2.)
    for k, (a, i) in enumerate(((1.4, 0), (5.6, 1), (9.9, 2), (13.3, 0))): at_loop(x, wet(cut(*[(248258, .07, 1.), (164494, .87, .75), (248258, 1.75, .65)][i], .8, tidy=True, a=.05), .8, .25)[:int(1.8 * SR)], a, .45)
    save('attic_loop', x)

if __name__ == '__main__':
    for f in sys.argv[1:] or ('room', 'phone', 'feet', 'paper', 'bath', 'ear', 'basin', 'menu'): globals()[f]()
    credits()
