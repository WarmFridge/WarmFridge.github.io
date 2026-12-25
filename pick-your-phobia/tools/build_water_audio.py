#!/usr/bin/env python3
"""Every sound in "Slack Water" that is not a voice. Usage: python3 tools/build_water_audio.py [above | wave | below]"""
import sys
import numpy as np
import build_morgue_audio as A
from build_morgue_audio import *
from build_menu_audio import bubbles, lapping

def at_loop(x, c, sec, g=1.): i = (int(sec * SR) + np.arange(len(c))) % len(x); np.add.at(x, i, c * g); return x
def wood(sec, f0, dec, hit=1.): x = modes(sec, [f0 * k for k in (1, 1.62, 2.41, 3.37, 4.9, 6.7)], dec, jit=.3); add(x, lp(N(.04), 1800) * env(int(.04 * SR), .0008, .006), 0, 1.4 * hit); return x
def groan(sec, lo, hi, seed):
    """Big steel moving against itself: stick and slip far below hearing, ringing a long hull."""
    r = np.random.RandomState(seed); n = int(sec * SR); t = np.arange(n) / SR; f = np.interp(t, np.linspace(0, sec, 7), lo + (hi - lo) * r.rand(7)); ph = np.cumsum(f) / SR; saw = 2 * (ph % 1) - 1
    x = np.zeros(n)
    for c in (1, 2.02, 2.97, 4.1, 5.3, 7.4, 9.8): w = f * c; x += np.sin(2 * np.pi * np.cumsum(w) / SR + .9 * np.sin(2 * np.pi * ph * .5)) / c ** .8 * (.5 + .5 * np.interp(t, np.linspace(0, sec, 12), r.rand(12)))
    x = np.tanh(x * 1.4 + .35 * bp(saw, 90, 900)) * np.sin(np.pi * t / sec) ** .7; return x

def above():
    A.R = np.random.RandomState(71)
    s = 14; x = .16 * loopnoise(s, 70, 420) * (1 + .4 * slow(s, .4)) + .035 * loopnoise(s, 1200, 6000) * np.maximum(1 + .6 * slow(s, .5), 0); y = lapping(s, 7, 320, 2400); x += y / np.abs(y).max() * .30
    for k in range(5): at_loop(x, wood(.4, 120 + 30 * A.R.rand(), .04, .5), (k + .7 * A.R.rand()) * s / 5, .09)
    save('sea_loop', x, .5)
    for i in range(3):                                                                           # herring gulls: a falling yelp with a rough edge
        parts = [(0, .42)] if i == 0 else [(k * (.30 + .02 * k), .20 + .02 * k) for k in range(5 if i == 1 else 7)]; x = np.zeros(int((parts[-1][0] + .9) * SR))
        for at, d in parts:
            t = T(d); u = t / d; f = (1180 + 520 * np.sin(np.pi * np.minimum(u * 1.5, 1)) - 420 * u) * (1 + .02 * A.R.randn()); ph = 2 * np.pi * np.cumsum(f) / SR; v = sum(np.sin(k * ph + .5 * np.sin(ph * .5)) / k ** .9 for k in (1, 2, 3, 4)) * (1 + .5 * np.sin(2 * np.pi * 68 * t)); add(x, bp(v, 800, 5200) * np.sin(np.pi * u) ** .6, at, .8 + .3 * A.R.rand())
        save(f'gull{i}', wet(x, .9, .18), .5)
    x = np.zeros(int(1.3 * SR)); t = T(.12); add(x, np.sin(2 * np.pi * np.cumsum(260 + 900 * (t / .12) ** 2) / SR) * env(len(t), .004, .05), .015, 1.2); add(x, bp(N(.35), 700, 6000) * env(int(.35 * SR), .002, .05), 0, .6); bubbles(x, .05 + np.abs(A.R.randn(30)) * .2, 500, 2600, .22, False); save('plop', x, .7)
    s = 3; x = np.zeros(int(s * SR))                                                             # the reel spinning on its frame, line hissing over the edge
    for k in range(int(s * 17)): at_loop(x, modes(.05, [420, 910, 1730, 2900], .007, jit=.4), k / 17 + .003 * A.R.randn(), .5 if k % 2 else .9)
    x += .20 * loopnoise(s, 1500, 6500) + .10 * loopnoise(s, 200, 900); save('line_loop', x, .5)
    x = np.zeros(int(1.5 * SR)); add(x, wood(.7, 165, .06), 0, 1.6); t = T(1.2); add(x, np.sin(2 * np.pi * np.cumsum(118 * (1 + .5 * np.exp(-t / .05))) / SR) * np.exp(-t / .22) + .5 * np.sin(2 * np.pi * np.cumsum(236 * (1 + .5 * np.exp(-t / .05))) / SR) * np.exp(-t / .12), .0, 1.0); save('line_end', x, .9)
    for i in range(2): x = np.zeros(int(.9 * SR)); add(x, wood(.4, 140 + 30 * i, .05), 0, 1.0); t = T(.7); add(x, np.sin(2 * np.pi * np.cumsum(104 * (1 + .35 * np.exp(-t / .06))) / SR) * np.exp(-t / .13), 0, .9); bubbles(x, .08 + np.abs(A.R.randn(10)) * .12, 400, 1500, .15, False); save(f'tug{i}', x, .85)
    for i in range(3): d = .8 + .4 * i; t = T(d); f = (34 + 16 * np.sin(np.pi * t / d) + 9 * slow(d, 5)); ph = np.cumsum(f) / SR; g = (np.diff(np.floor(ph), prepend=0) > 0) * (.6 + .5 * A.R.rand(len(t))); b = sum(np.exp(-np.arange(900) / SR / .005) * np.sin(2 * np.pi * F * np.arange(900) / SR) for F in (310, 720, 1180, 1900)); save(f'boat_creak{i}', wet(fftconvolve(g, b)[:len(t)] * np.sin(np.pi * t / d) ** .7, .25, .2), .5)

def wave():
    A.R = np.random.RandomState(72)
    s = 12; save('wave_far_loop', loopnoise(s, 24, 70) * (1 + .15 * slow(s, .6)) + .30 * loopnoise(s, 90, 380) * (1 + .3 * slow(s, .8)), .8)
    s = 10; save('wave_near_loop', .8 * loopnoise(s, 40, 260) * (1 + .2 * slow(s, 1)) + .55 * loopnoise(s, 500, 5200) * (1 + .3 * slow(s, 2)), .8)
    d = 6.5; n = int(d * SR); t = np.arange(n) / SR; e = cl(t / .05) * np.exp(-np.maximum(t - .5, 0) / 1.3); cut = 200 + 6500 * np.exp(-np.maximum(t - .35, 0) / .5)
    w = N(d); y = np.zeros(n); lo = 0.
    a = 1 - np.exp(-2 * np.pi * cut / SR); z = 0.; z2 = 0.
    for i in range(n): z += a[i] * (w[i] - z); z2 += a[i] * (z - z2); y[i] = z2                  # the top end goes as the water closes over your ears
    y /= np.abs(y).max(); b = lp(N(d), 90); b /= np.abs(b).max(); x = y * e * 1.6 + b * cl(t / .1) * np.exp(-np.maximum(t - .8, 0) / 1.6) * 1.4; add(x, wood(1.2, 88, .12), .28, 1.0); add(x, wood(1.0, 131, .09), .52, .8); add(x, wood(.8, 104, .07), .95, .5)
    save('wave_crash', np.tanh(x * 1.5), .99)

def below():
    A.R = np.random.RandomState(73)
    s = 14; save('under_loop', loopnoise(s, 30, 120) * (1 + .25 * slow(s, .5)) + .16 * loopnoise(s, 160, 520) * (1 + .5 * slow(s, .7)) + .10 * np.sin(2 * np.pi * 41 * np.round(T(s) * 1) * 0 + 2 * np.pi * round(47 * s) / s * T(s)), .55)
    for i, (d, m) in enumerate(((2.6, 170), (1.4, 60), (1.0, 26))): x = np.zeros(int((d + .4) * SR)); bubbles(x, d * A.R.rand(m) ** 1.5, 170, 1500, .5, False); save(f'bubbles{i}', lp(x, 2600), .7)
    s = 6; x = loopnoise(s, 60, 420) * (1 + .3 * slow(s, 3)) + .22 * loopnoise(s, 500, 1600) * (1 + .4 * slow(s, 5)); bubbles(x, s * A.R.rand(90), 220, 1300, 1.2); save('dive_loop', x, .8)
    s = 3; x = .5 * loopnoise(s, 220, 1100) * (1 + .5 * slow(s, 9)); [at_loop(x, bp(N(.05), 300, 1600) * env(int(.05 * SR), .004, .012), k * s / 34 + .02 * A.R.rand(), 1.2) for k in range(34)]; save('rope_loop', x, .5)
    x = np.zeros(int(1.6 * SR)); t = T(1.2); add(x, np.sin(2 * np.pi * np.cumsum(46 * (1 + .9 * np.exp(-t / .05))) / SR) * np.exp(-t / .20), 0, 2.0); add(x, lp(N(.3), 700) * env(int(.3 * SR), .002, .04), 0, 3); add(x, bp(N(.5), 200, 900) * env(int(.5 * SR), .01, .12), .02, .8); bubbles(x, .1 + np.abs(A.R.randn(24)) * .25, 200, 1200, .3, False); save('yank', np.tanh(x * 1.2), .95)
    for i, (d, lo, hi) in enumerate(((5.5, 46, 74), (4.2, 66, 118), (6.0, 34, 52))): save(f'groan{i}', wet(lp(groan(d, lo, hi, 90 + i), 1500), 2.6, .6, 900), .8)
    def click(g=1.): x = np.zeros(int(.05 * SR)); [add(x, bp(A.R.randn(int(.004 * SR)), 1800, 9000) * np.exp(-np.arange(int(.004 * SR)) / SR / .0007), k * .0052, g * .5 ** k) for k in range(4)]; add(x, modes(.04, [95, 210], .010), 0, .55 * g); return x      # each click is several pulses, echoing inside the head
    for i, pat in enumerate(((0, .22, .44, .66, 1.02), (0, .30, .60, .72, .84), (0, .19, .38, .57, .76, .95, 1.14))): x = np.zeros(int(2.0 * SR)); [add(x, click(), at) for at in pat]; save(f'coda{i}', wet(x, 1.8, .30, 3500), .9)
    x = np.zeros(int(2.6 * SR)); at = 0.; gap = .34
    while at < 2.2: add(x, click(.5 + .5 * at / 2.2), at); at += gap; gap = max(gap * .90, .011)
    save('creak_clicks', wet(x, 1.2, .2, 4000), .95)
    d = 5; t = T(d); x = loopnoise(d, 25, 160) * np.sin(np.pi * (t / d) ** .6) ** 1.5; b = np.zeros(len(t)); bubbles(b, d * A.R.rand(120), 90, 600, 1., False); save('whale_go', x / np.abs(x).max() + .35 * b / np.abs(b).max(), .9)
    x = np.zeros(int(1.3 * SR)); [add(x, modes(.02, [2100, 3900, 6200], .0022, jit=.4), a, g) for a, g in ((0, 1), (.09, .6), (.13, .9), (.31, .5), (.36, .9), (.71, .4))]; add(x, sum(np.sin(2 * np.pi * 120 * k * T(.5) + k) / k for k in range(1, 12)) * (slow(.5, 24) > .2), .05, .10); save('torch_flick', lp(x, 3800), .5)
    d = 1.5; x = np.zeros(int(d * SR)); add(x, lp(N(d), 240) * np.sin(np.pi * T(d) / d) ** 2, 0, 3); [add(x, bp(N(.03), 260, 1500) * env(int(.03 * SR), .002, .006), .35 + .035 * k + .01 * A.R.rand(), 1.3) for k in range(16)]; save('arm_touch', x, .8)
    d = 3.2; x = np.zeros(int(d * SR)); t = T(d); add(x, np.sin(2 * np.pi * np.cumsum(30 + 22 * np.exp(-t / .3)) / SR) * np.exp(-t / .7), 0, 2.2); add(x, lp(N(d), 420) * cl(t / .06) * np.exp(-t / .8), 0, 3.0); b = np.zeros(int(d * SR)); bubbles(b, .1 + 1.4 * A.R.rand(150), 130, 900, 1., False); save('taken', np.tanh((x / np.abs(x).max() + .5 * b / np.abs(b).max()) * 1.6), .99)

if __name__ == '__main__':
    for k in sys.argv[1:] or ['above', 'wave', 'below']: globals()[k]()
