#!/usr/bin/env python3
"""The real sounds of "The Bigger They Are...": gales, a lift, climbing gear, creaking steel, springs and thunder.
Usage: python3 tools/build_mast_real.py [wind lift hands steel falls storm climb drop bag]   (run after build_mast_audio.py, which still makes the radio's squelch)"""
import sys
import numpy as np
from real import *
THUD = ((401126, 1.84), (401126, 6.98), (401126, 3.54), (401126, 5.28))      # dull heavy knocks: this scene has its own, no other uses them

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
    x = zeros(2.7); add(x, clank(0, .75), 0, 1.2); add(x, cut(*THUD[0], .4, .8, a=.001), 0, 1.1); add(x, clank(1, .8), .02, .7); [add(x, cut(185838, 2.81 + .06 * k, .25, .9), .12 + .13 * k, .6 * .7 ** k) for k in range(5)]; add(x, creak(3, .5), .5, .3); save('hoist_stop', np.tanh(wet(x, .6, .18) * 1.1))
    x = zeros(3.); add(x, creak(3, .9), .02, .45); add(x, clank(5, .65), .50, 1.2); add(x, clank(0, .65), .50, 1.); add(x, cut(*THUD[1], .4, .7, a=.001), .5, 1.2); add(x, clank(4, .7), .78, .9); add(x, clank(1, .8), .98, .6); add(x, clank(2, .8), 1.12, .4); add(x, cut(185838, 2.81, .6), .55, .4); save('gate_drop', np.tanh(x * 1.1))

def hands():
    G = 405043
    x = zeros(.6); add(x, cut(G, 24.43, .3, 1.), .03, 1.); add(x, cut(364785, .49, .2, 1.4), .085, .25); save('hook_on', x); x = zeros(.7); add(x, cut(G, 10.11, .62, 1.), 0); save('hook_try', x); x = zeros(.4); add(x, cut(G, 3.95, .32, 1.05), 0); save('unclip', x)
    x = zeros(.9); add(x, cut(104094, .66, .5, 1.3, tidy=True, a=.05, d=.1), .04, .7); add(x, cut(104094, 1.6, .5, 1.5, tidy=True, a=.05, d=.1), .45, .7); add(x, cut(402461, 14.6, .7, 1., a=.05), .05, .4); add(x, cut(84526, .3, .5, 1.3, a=.05), .1, .12); save('bulb_twist', x)
    x = zeros(1.6); add(x, cut(249931, .69, .16, 1.1), 0, .7); add(x, cut(379407, .01, .2, .9), .15, 1.); y = cut(262510, 4.7, 1.3, 1., a=.05, d=1.); add(x, y, .2, .12); save('bulb_in', x)
    x = zeros(1.); add(x, cut(126465, .98, .92, 1.), .05); x = np.tanh(bp(x, 500, 3000, 3) * 8) + .03 * bp(A.N(1.), 900, 3600); save('bulb_smash', x)         # down the radio
    x = zeros(2.); add(x, cut(221650, 2.88, .42, .9), .0, .8); add(x, cut(218537, 2.73, .16, .8), .30, .5); add(x, clank(0, .8), .86, 1.); add(x, cut(*THUD[2], .4, a=.001), .86, 1.2); add(x, cut(185838, 2.81, .5), .9, .3); save('feet_go', np.tanh(x * 1.1))
    for i, (a, d) in enumerate(((.42, .9), (3.55, 1.4))): x = zeros(d); add(x, cut(97167, [4.2, 1.2][i], d * .8, .8, tidy=True, a=.08, d=.2), 0); save(f'strap_creak{i}', lp(x, 4200))
    x = zeros(1.6); add(x, cut(185838, 2.81, .8), 0, 1.); add(x, cut(259553, .39, .45, .9), .1, .6); add(x, cut(259553, .15, .15), .55, .5); add(x, clank(4), .30, .5); add(x, cut(102960, .4, .6), .75, .3); save('bag_go', x)

def steel():
    for i, by in enumerate((1.1, 1.3, .9, 1.5)): x = zeros(1.7); add(x, cut(33835, 0, .12, .8, a=.0003), 0, 1.2); add(x, cut(119482, [.50, 3.52][i % 2], [1.5, .8][i % 2], by, tidy=True, a=.001, d=.4), .005, 1.); add(x, ping(0, by * 1.4), 0, .6); save(f'strand{i}', wet(x, 1.4, .25, 6000))          # one wire out of the rope
    for i, (d, by, k) in enumerate(((2.2, .75, 1), (3.4, .5, 4), (1.6, .8, 5), (4.2, .45, 6), (2.8, .5, 1))): x = zeros(d); add(x, creak(k, by, min(d, CREAK[k][2] / by)), .0, 1.); add(x, creak([4, 2, 1, 5, 2][i], by * .8, d * .7), d * .2, .5); save(f'mast_creak{i}', wet(x, 1.6, .28, 2800))
    for i in range(3): save(f'mast_ping{i}', wet(ping([1, 0, 3][i], [.8, .75, .7][i])[:int(1.2 * SR)], 1.5, .35, 4000))
    x = zeros(6.); add(x, cut(33835, 0, .12, .6, a=.0003), 0, 2.); add(x, clank(5, .5), 0, 1.6); add(x, cut(200990, .54, 3., 1.3, a=.002, d=1.), 0, 1.3); add(x, low(32, .3, 1.6), 0, 2.4); [add(x, cut(119482, .50, 1.5, by, tidy=True, a=.001, d=.6), .02 * k, .8) for k, by in enumerate((.5, .7, 1.))]      # the big one
    [add(x, cut(191766, .14, .8, by, a=.02), at, g) for at, by, g in ((.18, 1., 2.2), (.75, .7, 1.8), (1.4, .5, 1.2))]; add(x, cut(147589, .2, .4, .8), 1.7, .5); add(x, clank(4, .6), 2.1, .4); save('stay_go', np.tanh(wet(x, 2.8, .3, 3000) * .9)); save('stay_go_far', lp(wet(x, 3., .7, 1600), 1300))

def bend(x, n, far=1., d=.35):
    """What a long steel cable does to a knock: the high notes run along it faster than the low ones, so it comes back as a falling "peeow", again and again between its two ends."""
    m = len(x) + int(n * SR); m2 = 1 << int(np.ceil(np.log2(m))); f = np.fft.rfftfreq(m2, 1 / SR); X = np.fft.rfft(x, m2); y = np.zeros(m2)
    for k in range(1, 6):
        delay = .058 * far * k * np.sqrt(4000. / np.maximum(f, 160.)); ph = -2 * np.pi * np.cumsum(delay) * (f[1] - f[0]); y += np.fft.irfft(X * np.exp(1j * ph) * np.exp(-f / 9000. * k * d) * (f > 220), m2) * .72 ** k
    return y[:m]

def snap():
    """A stay lets go, close enough to touch: it strains, there is a crack like a rifle, the wire sings and whips past you, and its end beats against the mast."""
    x = zeros(1.9); [add(x, creak(k, by, .7) * np.linspace(.3, 1., len(creak(k, by, .7))), at, g) for k, by, at, g in ((3, .9, 0., .8), (0, 1.3, .30, .7), (3, 1.15, .62, .9), (6, 1.5, .85, .8), (3, 1.45, 1.10, 1.1))]; [add(x, cut(33835, 0, .12, by, a=.0003), at, .9) for by, at in ((1.2, .5), (1.4, .95), (1.1, 1.22), (1.5, 1.40), (1.3, 1.52), (1.6, 1.60))]; save('wire_strain', wet(hp(x, 180), .8, .12, 6000))
    for name, dull, far in (('wire_snap', 15000, 1.), ('wire_snap2', 9000, 1.5)):
        x = zeros(5.4); hit = zeros(.5); add(hit, cut(33835, 0, .02, .7, a=.0002, d=.012), 0, 2.2); add(hit, cut(340636, .075, .03, .8, a=.0002, d=.02), 0, 1.4)
        add(x, cut(67556, 2.085, .30, .9, a=.0004, d=.2), 0, 3.4); add(x, cut(33835, 0, .12, .55, a=.0003), 0, 3.2); add(x, cut(392229, .025, .26, .85, a=.0006, d=.2), .001, 2.0); add(x, cut(394099, .155, .2, .8, a=.0006, d=.1), .012, 1.6); add(x, low(46, .22, 1.2), 0, 1.6)
        s = bend(hit, 3.2, far); add(x, s / loud(s) * .25, .02, 2.6); s = bend(hit, 2.6, far * 1.7, .8); add(x, s / loud(s) * .25, .16, 1.3)
        [add(x, cut(191766, .14, .8, by, a=.02), at, g) for at, by, g in ((.34, 1.3, .8), (.75, 1., 1.3), (1.25, .8, .9))]                                                           # the loose end comes round
        [add(x, clank(k, by), at, g) for k, by, at, g in ((2, .8, 1.05, 1.0), (0, .75, 1.55, .8), (4, .8, 1.86, .5), (2, .9, 2.10, .4), (0, .9, 2.35, .25))]; save(name, np.tanh(lp(wet(x, 1.8, .07, 5000), dull) * 1.5))

def falls():
    x = zeros(5.); add(x, creak(5, .4, 3.8), 0, 1.); add(x, creak(4, .4, 4.), .5, 1.); add(x, creak(1, .4, 4.6), .2, .9); add(x, creak(5, .3, 3.5), 1.2, .5); [add(x, [ping(1, .8), clank(1, .7), ping(1, 1.1), clank(0, .6), ping(0, .7)][k], at, .8) for k, at in enumerate((.2, .5, 1.3, 2.2, 2.6))]; save('lurch', np.tanh(wet(x, 2.2, .35, 2400)))
    d = 21.; x = zeros(d); t = np.arange(len(x)) / SR; e = .10 + .90 * (t / d) ** 1.5; at = 0.                                  # the whole thing going over
    while at < d - 1: q = at / d; y = creak(R.randint(7), rnd(.28, .5) + .15 * q); add(x, y[:max(1, len(x) - int(at * SR))], at, rnd(.6, 1.)); at += rnd(.9, 1.5) * (1.25 - q)
    for k in range(52): at = d * (1 - (1 - (k + R.rand()) / 52) ** 1.6); y = clank(R.randint(6), rnd(.5, 1.)) if R.rand() < .5 else ping(R.randint(4), rnd(.6, 1.2)); at = min(at, d - .6); add(x, y[:max(1, len(x) - int(at * SR) - 1)], at, .25 + .6 * at / d)
    for a in (4.6, 9.4, 13.1, 16.2, 18.6): add(x, cut(33835, 0, .12, .6, a=.0003), a, 1.4); add(x, cut(119482, .50, 1.5, .8, tidy=True, a=.001), a, .8); add(x, cut(191766, .14, .8, .8, a=.02), a + .2, 1.1)
    x = x * e + ring(cut(344887, 0, 19., .8), d, 2.) * e ** 1.8 * 1.3; save('mast_falls', np.tanh(x * 1.5))

def storm():
    """Rain on steel, hard, and thunder from three distances."""
    s = 12; x = np.tile(ring(cut(415236, 0, 9.9), 9., .8), 2)[:int(14 * SR)]
    y = ring(x, s, 1.8) * .7 + ring(cut(243774, 2., 14., 1., lo=220), s, 1.8) + .55 * ring(cut(420469, 5., 14., 1.15, lo=260), s, 1.8)
    for k in range(70): at_loop(y, ping(R.randint(4), rnd(1.5, 2.6))[:int(.3 * SR)], rnd(0, s), rnd(.03, .13))                                                                          # drops on the rungs
    save('rain_loop', y)
    x = zeros(11.); add(x, cut(399326, 5., 9., .9, a=.8, d=3.), 0, 1.); add(x, low(38, 3.5, .5), 1.9, .5); save('thunder0', lp(x, 900))                                                       # miles off
    x = zeros(12.); add(x, cut(394071, 1.7, 9., .85, a=.05, d=3.), 0, 1.); add(x, cut(432163, .8, 7., .8, a=.2, d=3.), 1.2, .7); add(x, low(34, 4., 1.), .4, .9); save('thunder1', lp(x, 2600))
    x = zeros(9.); add(x, cut(243757, 6.3, 7.5, .8, a=.004, d=3.), .05, .9); add(x, cut(240791, .4, 4.5, .75, a=.002, d=2.), 0, 1.2); add(x, low(40, 2.5, 1.), .05, 1.2); save('thunder2', np.tanh(x * 1.2))
    x = zeros(8.); add(x, cut(430977, 0, 4., .8, a=.0004, d=2.), 0, 1.4); add(x, cut(394070, .85, 3.4, 1., a=.0004, d=1.5), .0, 1.6); add(x, cut(426021, 1.0, .9, 1.7, a=.0004, d=.5), 0, .9); add(x, cut(243757, 6.3, 6., .7, a=.01, d=3.), .25, 1.); add(x, low(30, 2.8, 1.8), 0, 2.); add(x, ping(1, .6), .02, .8); add(x, creak(5, .4, 3.), .6, .5); save('strike', np.tanh(x * 1.3))      # this one hits the mast

def climb():
    for i in range(3): x = zeros(.7); add(x, cut(*THUD[i % 4], .3, [1.5, 1.7, 1.4][i], a=.001), 0, .55); add(x, ping([0, 3, 1][i], [.7, .8, .6][i])[:int(.6 * SR)], .004, .45); add(x, cut(97167, [4.2, 1.2, 2.2][i], .25, 1.4, tidy=True, a=.02, d=.1), .01, .25); save(f'grab{i}', lp(x, 5200))      # a hand closing on wet steel
    for i in range(4): x = zeros(.8); add(x, cut(*THUD[i % 4], .4, [1., .9, 1.1, .95][i], a=.001), 0, .8); add(x, clank([0, 3, 0, 4][i], [.75, .8, .85, .7][i])[:int(.7 * SR)], .003, .35); save(f'rung{i}', lp(x, 3000))                  # a boot on the next one
    x = zeros(1.); add(x, cut(391767, .05, .7, .8, a=.02, d=.2), 0, .5); add(x, cut(97167, 4.2, .6, 1.2, tidy=True, a=.02, d=.2), .05, .6); save('grip_slip', x)
    G = 405043; x = zeros(.9); add(x, cut(G, 24.43, .3, .95), .02, 1.); add(x, ping(0, 1.1)[:int(.5 * SR)], .07, .5); add(x, cut(364785, .49, .2, 1.2), .08, .3); save('ring_on', x)
    x = zeros(1.2); add(x, cut(378297, .4, .9, 1.2, a=.01, d=.3), 0, 1.); add(x, cut(172624, 3.6, .8, 1.3, a=.01, d=.3), .05, .6); save('strap_rip', x)
    x = zeros(2.2); add(x, cut(172624, 3.7, 1.6, 1., a=.004, d=.4), 0, 1.); add(x, cut(33835, 0, .12, .8, a=.0003), .55, 1.6); add(x, clank(4, .8), .57, .5); add(x, cut(191766, .14, .8, 1., a=.02), .62, 1.); save('strap_part', np.tanh(x * 1.2))
    for i, (a, by) in enumerate(((1.2, .75), (4.8, .62), (9., .7))): x = cut(422859, a % 7, 4., by, a=1.3, d=2.2, lo=60); y = np.zeros(int(4.6 * SR)); add(y, x[:len(y)], 0, 1.); save(f'gust{i}', y)

def drop():
    """The lift comes to life, slips its brake, breaks its rope, and goes all the way down."""
    x = zeros(3.2); add(x, clank(0, .8), 0, 1.); add(x, clank(3, .9), .2, .7); add(x, cut(117620, 13.5, 1.8, 1.1, a=.3, d=.4), .1, .9); add(x, cut(394673, .2, 1.4, .8, a=.05, d=.3), 1.1, 1.1); add(x, creak(3, .8), 1.7, .8); add(x, cut(33835, 0, .12, .7, a=.0003), 2.25, 1.8); add(x, cut(119482, .5, 1.5, .8, tidy=True, a=.001, d=.4), 2.25, 1.); add(x, ping(1, .8), 2.5, .7); save('lift_slips', np.tanh(x * 1.1))
    x = zeros(2.6); add(x, cut(33835, 0, .12, .5, a=.0003), 0, 2.4); add(x, cut(191766, .14, .8, .8, a=.004), .02, 2.); add(x, clank(5, .5), 0, 1.6); add(x, cut(200990, .54, 2., 1.4, a=.002, d=.8), 0, 1.); add(x, low(36, .4, 1.), 0, 1.6); save('rope_goes', np.tanh(wet(x, 1.8, .2, 3400) * 1.1))
    d = 9.; x = zeros(d); a = cut(406883, 1., 7., 1.1, a=.02, d=.4); a = np.tile(a, 3)[:int(d * SR)]; t = np.arange(len(x)) / SR; add(x, a, 0, 1.); add(x, np.tile(cut(392055, .1, 1.6, .9, a=.1, d=.3), 6)[:int(d * SR)], 0, .8)
    at = 0.
    while at < d - .8: add(x, clank(R.randint(6), rnd(.8, 1.3))[:int(.6 * SR)], at, rnd(.5, 1.1)); at += rnd(.08, .16) + .25 * (1 - min(at / 1.5, 1))                     # over the joints in the rails, faster and faster
    e = np.exp(-t * .52); y = np.zeros_like(x); n = 16
    for k in range(n): i, j = len(x) * k // n, min(len(x) * (k + 1) // n + 2000, len(x)); w = np.ones(j - i); w[:min(2000, j - i)] *= np.linspace(0, 1, 2000) if k else 1; w[-2000:] *= np.linspace(1, 0, 2000) if k < n - 1 else 1; y[i:j] += lp(x, 9000 * np.exp(-3.1 * k / n) + 300)[i:j] * w
    save('lift_falls', y * e)
    x = zeros(5.); add(x, cut(430977, 0, 4.5, .7, a=.002, d=2.), 0, 1.); [add(x, clank(k % 6, rnd(.5, .8)), .02 + .11 * k + .03 * k * k, .7 * .85 ** k) for k in range(8)]; add(x, cut(411691, .05, 1.2, .8, a=.004, d=.4), .02, .8); add(x, low(32, .9, 1.4), 0, 2.); save('lift_lands', lp(wet(x, 3.5, .5, 1500), 1100))
    x = zeros(6.); add(x, cut(430977, 0, 4.5, .6, a=.0005, d=2.), 0, 1.4); add(x, cut(426021, 1., 1.4, .7, a=.0005, d=.6), 0, 1.); [add(x, clank(k % 6, rnd(.4, .7)), .03 + .14 * k + .04 * k * k, 1. * .85 ** k) for k in range(9)]; add(x, low(28, 1.4, 2.), 0, 2.4); save('it_lands', np.tanh(x * 1.2))      # and at the very end, you

def bag():
    """Glass bulbs knocking together in a canvas bag: short, and dulled by the cloth."""
    hit = lambda i, by: cut(*[(346696, .135, .16), (346697, .055, .2), (346699, .015, .2)][i % 3], by, a=.0005)
    for i, hits in enumerate((((.0, 0, .92, 1.),), ((.0, 1, 1.05, .8), (.085, 0, .97, .45)), ((.0, 2, 1.1, .7), (.06, 1, .95, .8), (.17, 2, 1.0, .3)))):
        x = zeros(.6); [add(x, hit(k, by), at, g) for at, k, by, g in hits]; add(x, cut(402461, 14.6, .4, 1.1, a=.03), 0, .12); save(f'bulb_clink{i}', lp(x, 5200))

if __name__ == '__main__':
    for f in sys.argv[1:] or ('wind', 'lift', 'hands', 'steel', 'falls', 'storm', 'climb', 'drop', 'bag'): globals()[f]()
    credits()
