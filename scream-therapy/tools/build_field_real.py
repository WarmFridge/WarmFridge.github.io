#!/usr/bin/env python3
"""The real sounds of "Birds of a Feather...": crows, gulls, wings, wood, glass, fire and the truck, cut from public domain recordings.
Usage: python3 tools/build_field_real.py [air calls wings claws truck shelter siege ending]   (run after build_field_audio.py, which still makes the few that stay synthetic)"""
import sys
import numpy as np
from real import *
THUD = ((401198, 1.98), (401198, 3.82), (401198, 9.36), (401198, 5.68))      # dull heavy knocks: this scene has its own, no other uses them

# single caws with nothing behind them
CAWS = [(418181, .68, .44), (418181, 1.40, .54), (418181, 2.22, .50), (418181, 6.20, .44), (418181, 6.98, .48), (418181, 8.44, .48), (418181, 9.30, .50), (361470, .06, .36), (54973, 0, .42), (389609, 2.54, .48), (389609, 3.26, .48), (389609, 4.06, .44), (136259, 7.64, .48), (136259, 19.72, .46), (136259, 21.60, .48), (136259, 14.28, .54), (250094, .78, .34), (250094, 3.00, .34), (250095, 2.26, .34), (250095, 3.76, .34)]
GULLS = [(207131, 16.96, .92), (207131, 18.66, .82), (207131, 20.58, .88), (207131, 14.64, .44), (207131, 15.98, .54), (207131, 2.2, 1.4), (73497, 1.02, .32), (73497, 1.68, .68), (263786, 0, .36)]
# one bird's wings, close to the microphone
WINGS = [(120107, .78, 1.6), (120107, 2.3, 1.8), (153277, .03, 1.1), (129355, .20, 1.6), (207387, .30, .85), (94932, .20, 1.12), (415019, 1.42, .66), (415019, 12.46, .60), (415019, .86, .50)]
FLOCK = [(231270, 4.82, 2.4), (231270, 7.2, 1.1), (415019, 22.5, 1.9), (415019, 20.5, 2.0), (164475, .90, 1.2), (164476, .76, 1.2)]
def caw(by=None, i=None): k, a, s = CAWS[i] if i is not None else pick(CAWS); return cut(k, a - .02 if a > .02 else a, s + .06, by or rnd(.88, 1.12), lo=350, tidy=k in (136259, 54973, 250094, 250095))
def gull(by=None, i=None): k, a, s = GULLS[i] if i is not None else pick(GULLS); return cut(k, a, s, by or rnd(.92, 1.15), tidy=k != 263786, lo=450)
def wing(by=.8, i=None, sec=None): k, a, s = WINGS[i] if i is not None else pick(WINGS); return cut(k, a, min(s, sec) if sec else s, by, lo=70)
def flock(by=1., lo=90): k, a, s = pick(FLOCK); return cut(k, a, s, by, lo=lo)
def nails(n, by=1.): x = np.zeros(int(1.2 * SR)); at = .01; [(add(x, cut(431535, .06 + .2 * R.randint(8), .10, by * rnd(.9, 1.1), a=.001, d=.03), at + k * rnd(.09, .14), rnd(.5, 1))) for k in range(n)]; return x
def chirp(by=None): k, a, s = pick([(404453, 5.42, .48), (404453, 6.50, .58), (404453, 7.42, .24), (404453, 3.80, .40), (404453, 2.82, .20), (404453, 8.68, .22), (404453, 4.46, .22), (342161, .10, .38), (47609, .04, .36), (85408, .02, .40)]); return cut(k, a, s, by or rnd(.8, 1.25), tidy=k == 404453, lo=1200)

def air():
    s = 14; x = ring(clean(raw(431748), .3)[:int(16 * SR)], s, 1.8); add(x, ring(cut(427085, lo=300), s, 1.5), 0, .10); save('field_loop', x)          # a spring morning
    s = 16; sea = ring(lp(cut(372020, 2., lo=90), 2200, 1), s, 3.); save('still_loop', sea + .20 * ring(lp(cut(411846), 2600), s, 1.5) + .4 * np.roll(sea, 7 * SR))          # wind in the reeds, and the sea a mile off
    s = 14; x = .10 * ring(lp(cut(411846), 3000), s, 1.5)                                        # hundreds of them, sitting
    for i in range(34): at_loop(x, wing(rnd(.8, 1.1), sec=rnd(.15, .45)), rnd(0, s), rnd(.05, .30))
    for i in range(20): at_loop(x, nails(R.randint(2, 5)), rnd(0, s), rnd(.04, .22))
    for i in range(18): at_loop(x, cut(208689, pick([4.2, 7.9, 9.7, 11.3, 12.5, 13.9, 15.6]), rnd(.2, .45), rnd(.9, 1.2), lo=500), rnd(0, s), rnd(.04, .16))
    for i in range(7): at_loop(x, cut(26958, .38, 1.05, rnd(.8, 1.), tidy=True), rnd(0, s), rnd(.10, .26))
    for i in range(6): at_loop(x, lp(caw(rnd(.68, .82)), 2600), rnd(0, s), rnd(.08, .22))
    save('roost_loop', x)
    s = 9; x = zeros(s)                                                                           # and in the air
    for k, g in ((264449, 1.5), (414320, 1.2), (121142, 1.5), (391841, .9)): x += g * ring(clean(cut(k, rnd(0, 9)), .25, 1.4), s, 1.2)
    x += .8 * ring(clean(cut(207131, 1.), .3), s, 1.2)
    for i in range(9): at_loop(x, flock(rnd(.7, 1.), 220), rnd(0, s), rnd(.2, .5))
    for i in range(16): at_loop(x, wing(rnd(.68, .9)), rnd(0, s), rnd(.3, .9))
    for i in range(24): at_loop(x, caw(), rnd(0, s), rnd(.4, 1.4))
    for i in range(6): at_loop(x, gull(), rnd(0, s), rnd(.3, .9))
    save('mob_loop', x)

def calls():
    save('caw0', caw(1, 2)); x = zeros(1.6); add(x, caw(1, 0), 0); add(x, caw(1, 1), .62); save('caw1', x); save('caw2', cut(387543, .10, 1.9)); save('caw3', cut(418181, 6.14, 1.42))
    for i, (k, a, s) in enumerate(((328846, 12.7, 1.5), (135777, 1.75, 2.4), (389609, .30, 2.1))): save(f'crow{i}', wet(clean(cut(k, a, s, lo=300), .1), 1.4, .22, 2600))         # somewhere over there
    for i, (k, a, s) in enumerate(((207131, 18.6, 1.0), (207131, 16.9, 2.7), (207131, 9.0, 3.6))): save(f'gull{i}', wet(clean(cut(k, a, s, lo=400), .15), 1.2, .14, 4000))
    for i, by in enumerate((1.05, .88)): save(f'tok{i}', cut(26958, .38 + .35 * i, .68, by, tidy=True, lo=200))            # a crow talking to itself
    x = cut(434024, tidy=False); save('robin', wet(x[:int(9.6 * SR)], .8, .08, 7000)); x = zeros(.75); [add(x, chirp(1.5)[:int(.05 * SR)] * np.hanning(int(.05 * SR)), .02 + .13 * k) for k in range(4)]; save('robin_tic', x)

def wings():
    for i in range(4): x = zeros(1.4); w = wing(.80, [0, 3, 4, 8][i], .62); add(x, w, 0, .9); add(x, nails(3 + i % 2), .10 + len(w) / SR * .8, .7); add(x, cut(208689, 7.96, .3, lo=400), .5, .35); save(f'land{i}', x)
    for i in range(3):
        x = zeros(2.6); add(x, wing(.76, [2, 3, 5][i]), 0, 1.1); [add(x, wing(rnd(.7, .9)), rnd(.02, .5), rnd(.4, .9)) for k in range(1 + 2 * i)]; add(x, nails(3), 0, .4)
        if i == 2: add(x, flock(.8, 200), .1, .8)
        add(x, caw(), .30, .30); save(f'off{i}', x)
    for i in range(5):                                                                            # one of them past your ear
        x = zeros(.85); w = wing(.78, [3, 2, 0, 5, 4][i], .7); t = np.arange(len(w)) / SR; add(x, w * (.12 + np.exp(-((t - .32) / .14) ** 2)), .02, 1.4); a = cut(389170, .10, .40, .7); add(x, a, .12, 1.1)
        if i % 2: add(x, caw(1.05), .20, .45)
        save(f'pass{i}', x)
    x = zeros(6.5)                                                                                # the whole field going up at once
    for k in range(34): at = min(rnd(0, 1) ** 2.2 * 3.4, 3.8); add(x, wing(rnd(.66, .95)), at, rnd(.5, 1.2) * np.exp(-at / 2))
    for k in range(14): add(x, flock(rnd(.66, .95), 240), rnd(0, 1) ** 2 * 3.4, rnd(.5, 1.1))
    add(x, clean(cut(264449, 10.7, 5.), .2), .15, 2.2); add(x, clean(cut(121142, 14.2, 5.), .2), .1, 2.); add(x, clean(cut(207131, 3., 5.), .2), .5, 1.); [add(x, caw(), rnd(.1, 4.), rnd(.6, 1.6)) for k in range(22)]; t = np.arange(len(x)) / SR; save('lift', x * cl(t / .05) * np.minimum(1, np.exp(-(t - 3.4) / 1.5)))
    x = zeros(9)                                                                                  # and going away
    for k in range(56): at = rnd(0, 3.6); add(x, wing(rnd(.7, .95)), at, rnd(.3, .9) * np.exp(-at / 2.2))
    for k in range(26): at = rnd(0, 5); add(x, lp(flock(rnd(.75, 1.)), 6000 - 900 * at), at, rnd(.5, 1.) * np.exp(-at / 2.4))
    for k in range(36): at = rnd(0, 7.6); add(x, lp(caw(), 5200 - 560 * at), at, 1.1 * np.exp(-at / 2.6))
    save('away', wet(x, 1.6, .16, 2600))
    x = zeros(1.6); add(x, cut(389170, .10, .40, .6), .05, 1.); add(x, gull(1.12, 1), .06, .9); add(x, low(66, .07), .40, 2.2); add(x, cut(389665, .46, .42), .39, 2.4); add(x, wing(.8, 2), .40, .45); add(x, cut(208689, 11.3, .5), .42, .4); save('gull_hit', x)
    x = zeros(1.6); [add(x, wing(rnd(.7, .9)), rnd(0, .25), .9) for k in range(7)]; [add(x, flock(.8, 240), rnd(0, .15), .9) for k in range(2)]; [add(x, caw(rnd(.95, 1.2)), rnd(0, .45), 1.5) for k in range(8)]; save('all_at_once', x[:int(1.6 * SR)])

def claws():
    for i in range(4): save(f'claw{i}', nails(3 + i)[:int(.8 * SR)])
    for i in range(3): x = zeros(.7); add(x, lp(cut(332667, .06, .3), 420), .0, .7); add(x, cut(208689, [4.22, 11.32, 13.94][i], .42, lo=300), .01, 1.); add(x, wing(.85, 8, .3), 0, .5); save(f'cuff{i}', x)            # and its weight on your sleeve
    for i in range(3): x = zeros(.35); add(x, cut([406277, 406278, 406276][i], 0, .16, .8, a=.0005), .01, 1.); add(x, cut(208689, [12.6, 7.98, 15.6][i], .16, 1.2, a=.002), .012, .55); add(x, low(120, .02, .1), .01, .8); save(f'peck{i}', x)
    for i in range(2): save(f'cloth_rip{i}', cut([221678, 172625][i], [1.82, .80][i], [.42, .80][i]))
    x = zeros(1.1); add(x, cut(389170, .1, .4, .8), 0, 1.); add(x, wing(.85, 4), .02, .8); add(x, cut(208689, 9.76, .5), .12, .7); save('hat_off', x)
    for i in range(4): x = zeros(.5); add(x, cut([380642, 380643, 406273, 406272][i], 0, .3, 1.02, a=.0004), 0, 1.); add(x, cut([406272, 406271, 380642, 380643][i], 0, .28, .97, a=.0004), .055, .7); save(f'clap{i}', wet(x, .5, .06, 5000))

def truck():
    idle = cut(134897, 5., 8.8, 1.08); s = 4.; save('truck_idle_loop', ring(idle, s, 1.))
    x = zeros(4.); add(x, cut(405322, .10, 2.9, .85), .05, 1.); i = idle[:int(1.9 * SR)]; add(x, i * cl(np.arange(len(i)) / SR / .6), 2.1, .8); save('truck_start', x)
    x = zeros(9.5); i = idle[:int(3 * SR)]; add(x, i * cl((3 - np.arange(len(i)) / SR) / 1.5), 0, .45); add(x, cut(406194, 5.9, 9., .95, d=3., a=.3), .25, 1.); save('truck_go', x); x = cut(406889, 4.4, 4.7, a=.4, d=.8); add(x, cut(401346, 4.7, .62, .7), 2.9, .7); save('truck_come', x)
    x = zeros(8.); add(x, np.tile(ring(idle, 4., 1.), 2), 0, .5); add(x, cut(433866, 4.0, 6.9, .88, a=.3, d=1.2), .1, 1.); save('truck_turn', x * cl((8 - np.arange(len(x)) / SR) / .8)); y = cut(134897, .3, 13.2, 1.1)[:12 * SR]; t = np.arange(len(y)) / SR; save('truck_creep', (y + .30 * np.tile(ring(cut(422854, 0, 2.4), 2., .4), 6)[:len(y)]) * cl((12 - t) / 1.5))
    x = zeros(5.); h = cut(331542, 15.78, 1.92, .84); add(x, h, 0, 1.); add(x, cut(331542, 13.36, 1.08, .84), 2.45, 1.); save('horn', wet(x[:int(4 * SR)], 1.5, .20, 2600))
    save('truck_door', cut(379916, 3.90, .95)); x = cut(405322, 10.0, 2.2, .82, d=.4); save('engine_dies', lp(x, 1600))
    x = zeros(3.6); [add(x, cut(422854, [.0, .56, 1.14, 1.6][k % 4], .42, rnd(.92, 1.06)), .06 + .53 * k, rnd(.7, 1)) for k in range(6)]; add(x, cut(429802, 3.4, 3.2), 0, .25); save('soil_steps', x)
    save('school_bell', wet(cut(200318, .1, 4.6), 1.6, .20, 3400))

def shelter():
    """Getting in, and shutting yourself in."""
    x = zeros(5.2); r = cut(395564, 21.5, 3.4); add(x, r, 0, 1.3); add(x, cut(429802, 3.4, 3.3), 0, .5); [add(x, wing(rnd(.7, .9)), rnd(0, 3.), rnd(.3, .8)) for k in range(7)]; add(x, clean(cut(264449, 21.4, 3.4), .2), 0, 1.); [add(x, caw(), rnd(0, 3.), rnd(.4, 1.)) for k in range(7)]
    n = int(3.42 * SR); m = int(.03 * SR); x[n:n + m] *= np.linspace(1, .06, m); x[n + m:] = lp(x[n + m:], 700) * .3; add(x, cut(421478, .05, .8, .82), 3.36, 2.4); add(x, low(58, .09), 3.42, 2.2); add(x, cut(334683, 3.44, .4), 3.86, .4); save('run_in', wet(x, .35, .10, 3500))
    x = zeros(1.1); add(x, cut(349268, .28, .60, .85), 0, 1.); add(x, cut(103998, .08, .28, .8), .10, .6); add(x, cut(334683, 3.46, .2), .02, .35); save('bar_in', wet(x, .3, .10, 4000))
    x = zeros(2.6); add(x, cut(402464, .08, 1.7, .92), 0, 1.); add(x, cut(413274, .52, .5, .85), 1.72, .9); save('hut_door', wet(x, .4, .12, 3800)); x = zeros(1.4); add(x, cut(398919, 4.50, .74, .9), 0, .8); add(x, cut(421478, .05, .5, .95), .70, 1.); save('shutter', wet(x, .35, .10, 4500))
    s = 8; x = ring(clean(cut(400414, 4.), .35, 1.4), s, 1.5); [at_loop(x, cut(*pick([(422851, .48, .6), (422850, 0, 1.6), (422742, .06, .5), (422741, .32, .7), (410404, 3.1, .2), (410404, 6.5, .2)])), rnd(0, s), rnd(.3, 1.2)) for i in range(13)]; save('fire_loop', x)
    x = zeros(1.9); add(x, cut(389793, .10, 1.9, 1.15), 0, 1.); add(x, cut(334683, .80, .4, 1.3), .0, .5); add(x, cut(406648, 2.28, .34, .8, tidy=True), .10, .5); save('lamp_out', x)

def siege():
    HIT = [406270, 406271, 406272, 406273, 406275, 406276, 406277, 406278]
    peck = lambda by=1.: cut(pick(HIT), 0, .16, by * rnd(.86, 1.25), a=.0004)
    for i in range(3):                                                                            # a body against the shutters
        x = zeros(1.1); add(x, cut(412857, [1.0, 1.52, 2.1][i], .42, .8, a=.002), .01, 1.4); add(x, cut(*THUD[0], .36, .9, a=.001), .01, .9); add(x, wing(.8, None, .5), .05, .8); add(x, cut(349268, .5, .3, .8), .10, .3); save(f'thump{i}', wet(x, .35, .12, 3200))
    for i in range(4): x = zeros(.7); q = rnd(.11, .15); [add(x, peck(.95), .01 + q * k, 1. - .15 * k) for k in range(1 + i % 3)]; save(f'peckw{i}', wet(x, .3, .10, 5000))
    s = 11; x = zeros(s)                                                                           # hundreds of beaks at the wood, in bursts
    for i in range(74):
        at, g, q = rnd(0, s), rnd(.15, 1.) ** 1.6, rnd(.07, .16); by = rnd(.75, 1.25)
        for k in range(R.randint(2, 8)): at_loop(x, peck(by), at + k * q, g)
    for i in range(16): at_loop(x, lp(caw(), 1600), rnd(0, s), rnd(.2, .6))
    for i in range(16): at_loop(x, lp(wing(), 1800), rnd(0, s), rnd(.2, .5))
    save('peck_loop', x)
    s = 9; x = zeros(s); TIN = [(392070, a) for a in (7.98, 1.88, 1.26, 4.50, 2.80, 2.16, 6.62)] + [(364785, .5), (340564, .06), (340564, 1.46), (340564, .62)]      # claws and beaks on corrugated iron
    for i in range(120): k, a = pick(TIN); at_loop(x, cut(k, a, .22, rnd(.6, 1.1), a=.0005), rnd(0, s), rnd(.1, .7) ** 1.6)
    for i in range(60): at_loop(x, nails(R.randint(2, 6), rnd(1., 1.4)), rnd(0, s), rnd(.1, .5))
    x = x + .35 * np.roll(lp(x, 2200), int(.021 * SR)); save('tin_loop', x)
    for i, (k, a, q) in enumerate(((183453, 1.0, .34), (164472, .08, .5), (183453, .05, .55))): x = zeros(1.2); add(x, peck(.8), 0, .9); add(x, cut(k, a, q, .92), .01, 1.3); add(x, cut(400653, [.32, 8.80, 5.70][i], .5), .05, .8); add(x, cut(354097, .46, .7), .12, .4); save(f'splint{i}', wet(x, .3, .08, 6500))
    for i in range(3): x = zeros(.7); q = rnd(.13, .17); [add(x, cut(427389, .075, .28, rnd(.96, 1.04), a=.0005), .01 + q * k, 1 - .2 * k) for k in range(1 + i)]; save(f'glass_tap{i}', x)
    for i in range(2): x = zeros(1.1); add(x, cut(177214, [.58, .86][i], [.4, .8][i], 1.15), .02, 1.); add(x, cut(262635, [.13, .50][i], .3), 0, .8); add(x, cut(427389, .075, .28), 0, .5); save(f'glass_crack{i}', wet(x, .3, .08, 7500))
    x = zeros(3.); add(x, cut(173601, 0, 2.2), 0, 2.4); add(x, cut(173600, .01, .8), 0, 1.6); add(x, cut(389793, .1, 2.1), .05, .5); add(x, cut(378321, 1.0, 2.2), .25, .45); add(x, wing(.8, 2), .06, 1.); add(x, wing(.75, 3), .2, .8); add(x, caw(1.05, 5), .16, .8); save('glass_smash', wet(x, .35, .09, 8000))
    tube = lambda x: sum(g * np.roll(x, int(k * .0046 * SR)) for k, g in enumerate((1, .7, .5, .33, .2)))
    x = zeros(4.2); [add(x, cut(386145, .06, .40, rnd(.8, 1.4)), rnd(0, 3.1), rnd(.1, .5)) for k in range(14)]; [add(x, cut(390858, .4, 1.2, rnd(.8, 1.2), tidy=True), rnd(0, 2.4), rnd(.2, .5)) for k in range(4)]; [add(x, wing(rnd(1.3, 1.7), None, .5), rnd(.4, 3.), rnd(.3, .8)) for k in range(9)]; add(x, cut(132929, .6, 2.6), 1.5, .5); save('soot', wet(lp(.6 * x + .4 * tube(x), 4200), .7, .22, 2400))
    s = 7; x = zeros(s); [at_loop(x, wing(rnd(1.3, 1.8), None, rnd(.4, 1.)), rnd(0, s), rnd(.3, .9)) for k in range(34)]; [at_loop(x, chirp(), rnd(0, s), rnd(.1, .5)) for k in range(40)]; save('flue_loop', lp(tube(x), 2400))
    x = zeros(4.5); add(x, cut(332658, 0, .5, .8), 0, 1.8); add(x, cut(132929, .3, 3.), 0, .8); [add(x, wing(rnd(1.3, 1.9)), rnd(0, 2.4), rnd(.4, 1.)) for k in range(44)]; [add(x, flock(rnd(1.1, 1.4)), rnd(0, 1.6), rnd(.5, .9)) for k in range(8)]; [add(x, chirp(), rnd(.05, 3.5), rnd(.3, 1.)) for k in range(90)]; save('burst', wet(x, .4, .10, 5500))
    s = 9; x = zeros(s)                                                                            # and in the room with you
    for i in range(52): at_loop(x, wing(rnd(1.2, 1.8)), rnd(0, s), rnd(.3, 1.))
    for i in range(18): at_loop(x, wing(rnd(.7, .9)), rnd(0, s), rnd(.5, 1.2))
    for i in range(12): at_loop(x, flock(rnd(.9, 1.3)), rnd(0, s), rnd(.4, .8))
    for i in range(120): at_loop(x, chirp(), rnd(0, s), rnd(.15, .7))
    for i in range(24): at_loop(x, caw(rnd(.95, 1.2)), rnd(0, s), rnd(.3, 1.))
    for i in range(5): at_loop(x, gull(), rnd(0, s), rnd(.3, .7))
    w = wet(np.tile(x, 2), .4, .16, 5500)[len(x):2 * len(x)]; save('inside_loop', w)

def ending():
    """What a beak does, and what you do."""
    for i in range(2):
        x = zeros(1.); add(x, low(88, .035, .2), 0, 1.4); add(x, cut(159663, .10, .24, .75), .0, 1.2); add(x, cut(148972, .14, .40, [.8, .7][i]), .02, 1.2); add(x, cut(382673, [4.28, 2.84][i], .42, .75), .10, .6); add(x, lp(cut(360791, [1.14, 4.66][i], .5, .7), 2600), .05, .5); add(x, cut(365844, [16.56, 11.16][i], .5, .7), .25, .4); save(f'eye{i}', lp(x, 4800))
    save('gasp0', cut(401333, .26, .62, 1.06)); x = zeros(2.7); add(x, cut(389996, 1.10, .84, 1.06, tidy=True), 0, 1.); [add(x, cut(434548, a, s, tidy=True), at, g) for a, s, at, g in ((6.14, .72, .95, .6), (2.28, .54, 1.75, .5))]; save('gasp1', x)

def her():
    """What happens to the farmer. Women screaming, a little lower than they did it, in a small stone room."""
    for i, bits in enumerate((((384213, 1.88, 1.5, .95, 0, 1.),), ((406088, 1.0, 1.0, .84, 0, 1.), (384213, 3.90, 1.95, .90, 1.02, .85)), ((384213, 19.0, 1.5, .86, 0, 1.), (384213, 24.15, .85, .88, 2.05, .45), (384213, 21.75, .40, .88, 3.2, .35)), ((384213, .65, .55, .92, 0, 1.),), ((384213, 10.88, 1.55, .92, 0, 1.),))):
        x = zeros(max(at + q / by for _, _, q, by, at, _ in bits) + .4); [add(x, cut(k, a, q, by, tidy=True, a=.01, d=.12), at, g) for k, a, q, by, at, g in bits]; save(f'scream{i}', wet(lp(x, 7500, 1), .42, .20, 3600))
    x = zeros(2.6); add(x, cut(187136, .25, .7, .8), .0, .9); add(x, cut(346692, .30, .9, 1.), .06, .8); [add(x, cut(k, a, q, .85, a=.05, d=.2, lo=250), at, g) for k, a, q, at, g in ((381656, 18.36, .9, .30, .5), (97171, 4.05, 1.2, .55, .45))]; add(x, cut(346693, .70, 1., .95), 1.05, .8); add(x, nails(3, .6), 1.2, .15); save('fall0', wet(x, .3, .12, 3600))
    for i, (k, a, q) in enumerate(((404453, 5.42, .48), (404453, 7.42, .24), (404453, 3.80, .40))): save(f'chirp{i}', wet(cut(k, a, q, 1.05, tidy=k == 404453), .35, .10, 6000))
    x = zeros(.6); add(x, cut(382673, 4.40, .22, 1.1), 0, .8); add(x, cut(148972, .16, .20, 1.1), .02, .5); add(x, cut(360791, 1.14, .25, .9), .05, .4); save('squelch_eye', lp(x, 5200))
    x = zeros(.6); add(x, low(150, .022, .15), 0, .8); add(x, cut(402402, .05, .18, .7), .004, .7); add(x, cut(382673, 4.44, .16, 1.3), .01, .6); add(x, cut(146977, .16, .20, 1.7), 0, .35); save('eye_drop', wet(lp(x, 5600), .25, .09, 4200))

if __name__ == '__main__':
    for k in sys.argv[1:] or ['air', 'calls', 'wings', 'claws', 'truck', 'shelter', 'siege', 'ending', 'her']: globals()[k]()
    credits()
