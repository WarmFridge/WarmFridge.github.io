#!/usr/bin/env python3
"""The last five minutes of "Slack Water" in sound: the wave landing on you, a beak, a whale with its mouth open, and the inside of it. All cut from public domain recordings.
Usage: python3 tools/build_whale_real.py [hit bite throat stomach end]"""
import sys
import numpy as np
from real import *

def swell(x, up, down): t = np.arange(len(x)) / SR; return x * cl(t / up) * np.exp(-np.maximum(t - up, 0) / down)
def wet_bits(n, d, by=(.55, .9), hi=1700):
    """Something soft and wet folding over itself: slurps, pickles and slime, slowed down."""
    x = zeros(d)
    for k in range(n):
        i, a, b, s = pick(((167454, 1., 4.2, .45), (413645, .5, 5.5, .30), (413645, 8., 11., .35), (365844, 8.2, 9.2, .3), (365844, 1., 2., .3))); add(x, lp(cut(i, rnd(a, b), s, rnd(*by), tidy=True, a=.03, d=.12), hi), rnd(0, max(.01, d - .8)), rnd(.4, 1.))
    return x
def splinter(d, n):
    x = zeros(d)
    for k in range(n): i, a = pick(((400653, 0.), (400653, 5.70), (400653, 6.6), (400653, 8.8), (400653, 10.5), (386224, 0.), (349268, .1), (349267, .1))); add(x, cut(i, a, .4, rnd(.45, .9), a=.001, d=.1), rnd(0, .6) ** 1.4 * d * .8, rnd(.4, 1.))
    return x

def hit():
    d = 4.5; x = zeros(d); add(x, cut(417752, .3, 2.2, .55, a=.004, d=.8), .0, 1.6); add(x, cut(417752, .3, 2.0, .8, a=.004, d=.6), .12, 1.0); add(x, swell(cut(406065, 2., 3.6, .8, lo=60), .05, .9), 0, 1.4); add(x, low(33, .9, 2.4), .02, 3.2); add(x, splinter(1.4, 7), .10, .9); add(x, low(52, .25, .8), .48, 1.6)
    t = np.arange(len(x)) / SR; w = cl((t - .7) / .8); save('wave_slam', np.tanh((x * (1 - w) + lp(x, 480) * w * 1.5) * 1.1))

def bite():
    x = zeros(.9); add(x, cut(386224, 0, .16, .8, a=.0005), .012, 1.2); add(x, cut(400653, 0, .20, .62, a=.0005), .0, 1.0); add(x, cut(398764, .7, .3, .55, a=.001), .015, .45); add(x, low(92, .05, .25), 0, .9); add(x, wet_bits(3, .8), .05, .35); save('beak_snap', lp(wet(x, .5, .16), 5200))
    # a click from a sperm whale at arm's length. It is the loudest noise any animal makes
    x = zeros(3.8); add(x, cut(406197, .25, .7, .5, a=.0005, d=.4), 0, 1.2); add(x, cut(386224, 0, .05, 1.2, a=.0003, d=.02), 0, 1.6); add(x, cut(386224, 0, .05, 1.0, a=.0003, d=.02), .013, 1.0); add(x, low(41, .5, 1.8), 0, 3.0); add(x, low(66, .2, .8), .01, 1.4); save('whale_bang', np.tanh(wet(lp(x, 3600), 3.0, .4, 1100)[:int(3.8 * SR)] * 1.2))
    d = 4.; t = T(d); x = zeros(d); add(x, lp(cut(406065, 3., d * .5, .5, lo=30), 420) * (cl(t[:int(d * SR)] / 2.4) ** 2 * np.exp(-np.maximum(t - 2.4, 0) / .5))[:len(lp(cut(406065, 3., d * .5, .5, lo=30), 420))], 0, 2.); add(x, lp(cut(172407, .5, 2.6, .55, tidy=True, a=.6, d=.6), 700), .2, .8); add(x, low(29, 2.0, d) * cl(T(d) / 1.8), 0, 2.4); save('whale_rise', x)
    d = 3.2; x = zeros(d); add(x, cut(406197, .25, .9, .42, a=.0005, d=.5), 0, 1.4); add(x, low(36, .6, 2.), 0, 3.0); add(x, low(61, .22, .8), .02, 1.6); add(x, lp(cut(417752, .5, 1.6, .5, a=.01, d=.7), 900), .03, 1.2); add(x, splinter(.5, 3), .03, .5); add(x, wet_bits(6, 1.6, (.4, .6), 1100), .3, .6); save('jaw_shut', np.tanh(lp(x, 2600) * 1.2))

def throat():
    x = zeros(1.5); add(x, lp(cut(167454, 1.0, 1.0, .42, tidy=True, a=.12, d=.5), 1100), 0, 1.3); add(x, low(48, .22, .9), .28, 1.5); add(x, lp(cut(413645, 4.7, .5, .45, tidy=True, a=.05, d=.2), 900), .35, .9); save('gulp', wet(x, .5, .18))
    s = 9; x = lp(ring(np.tile(cut(167454, .2, 4.6, .5, tidy=True, a=.3, d=.5), 2), s, 1.5), 900) + .7 * lp(ring(cut(413645, .4, 11., .7, tidy=True), s, 1.5), 1300)
    for k in range(6): at_loop(x, low(38, .28, 1.0), k * s / 6, 1.0)
    save('gullet_loop', x)

def stomach():
    d = 2.6; x = zeros(d); add(x, cut(417752, .25, 1.8, .62, a=.004, d=.8), 0, 1.4); add(x, low(58, .16, .6), .0, 1.4); add(x, wet_bits(5, 1.8), .25, .45); save('gut_splash', wet(lp(x, 3200), 1.1, .22))
    s = 13; x = .8 * lp(ring(cut(411761, 1., 12.5, .62), s, 2.), 800) + .5 * lp(ring(cut(167454, .1, 6.8, .4, tidy=True), s, 2.), 500) + .25 * lp(ring(cut(82270, 2., 12., .6), s, 3.), 160)
    for k in range(5): at_loop(x, lp(cut(*pick(((426740, 0.), (426739, 0.))), .6, .35, tidy=True, a=.08, d=.3), 420), (k + .7 * R.rand()) * s / 5, .8)
    save('gut_loop', wet(x, 1.4, .25)[:int(s * SR)])

def end():
    """The set coming back to life, and the set giving up. Static is only noise, so this is only noise, through the same small loudspeaker as his voice."""
    n = lambda d: bp(R.randn(int(d * SR)), 500, 3200); x = zeros(1.); add(x, n(.65) * cl(np.arange(int(.65 * SR)) / SR / .02) * (.4 + .6 * (np.repeat(R.rand(66), int(.01 * SR))[:int(.65 * SR)] > .35)), .03, .5); add(x, cut(386224, 0, .03, 1.6, a=.0003, d=.01), 0, .5); add(x, cut(386224, 0, .03, 1.5, a=.0003, d=.01), .69, .5); save('radio_wake', x)
    x = zeros(1.2); q = n(.9); add(x, np.tanh(3 * q * np.exp(-np.arange(len(q)) / SR / .25)), 0, .6); add(x, cut(400653, 0, .2, 1.3, a=.0003), 0, .8); save('radio_die', x)
    # what that sounded like from underneath: a boat, and a man in it
    d = 6.; x = zeros(d); add(x, cut(417752, .3, 2.4, .45, a=.004, d=.9), .25, 1.6); add(x, swell(cut(406065, 1., 5., .75, lo=40), .5, 1.5), .1, 1.5); add(x, splinter(2.2, 22), 0, 1.5); add(x, cut(406197, .25, .8, .5, a=.0005, d=.4), 0, 1.3); add(x, low(31, 1.1, 3.), 0, 3.2); add(x, low(47, .4, 1.4), .32, 1.8); t = np.arange(len(x)) / SR; save('breach', np.tanh(lp(x, 3400) * 1.1) * np.exp(-np.maximum(t - 3.4, 0) / .7))

if __name__ == '__main__':
    for f in sys.argv[1:] or ('hit', 'bite', 'throat', 'stomach', 'end'): globals()[f]()
    credits()
