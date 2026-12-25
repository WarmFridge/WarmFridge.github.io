#!/usr/bin/env python3
"""Every sound in "Warning Light" that is not a voice. Usage: python3 tools/build_mast_audio.py [air | hoist | steel | small]"""
import sys
import numpy as np
import build_morgue_audio as A
from build_morgue_audio import *
from build_water_audio import at_loop, groan

def whistle(s, bands, sharp=.05):
    """Wind singing in steel lattice: narrow bands of noise that swell and die."""
    x = np.zeros(int(s * SR))
    for f, g in bands:
        k = np.maximum(slow(s, .45) + .3, 0) ** 1.6; n = int(s * SR); q = np.fft.rfftfreq(n, 1 / SR); X = np.fft.rfft(A.R.randn(n)) * np.exp(-((q - f) / (f * sharp)) ** 2); y = np.fft.irfft(X, n); x += y / y.std() * k * g
    return x
def ping(f0, sec=.9, bright=1.):
    """One wire of a steel cable letting go: a crack, then the note running away down the cable, high part first."""
    n = int(sec * SR); t = np.arange(n) / SR; f = f0 * (1 + 9 * np.exp(-t / .012) + 2.2 * np.exp(-t / .07)); x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / .085) * bright; x += .5 * np.sin(2 * np.pi * np.cumsum(f * 1.51) / SR) * np.exp(-t / .05)
    add(x, hp(N(.02), 2500) * env(int(.02 * SR), .0002, .0022), 0, 2.4); add(x, modes(sec, [f0 * .41, f0 * .93, f0 * 1.78, f0 * 3.1], .16, jit=.3), 0, .35); return x
def creak(sec, rate, bodyf, seed):
    """Bolted steel under load: it sticks, slips, and the members either side ring."""
    r = np.random.RandomState(seed); n = int(sec * SR); t = np.arange(n) / SR; f = np.interp(t, np.linspace(0, sec, 9), rate * (.55 + .9 * r.rand(9))); ph = np.cumsum(f) / SR; hit = (np.diff(np.floor(ph), prepend=0) > 0) * (.4 + .8 * r.rand(n)); m = int(.09 * SR); tb = np.arange(m) / SR
    b = sum(np.sin(2 * np.pi * F * tb + r.rand() * 6) * np.exp(-tb / d) * g for F, d, g in ((bodyf, .030, 1), (bodyf * 2.3, .020, .8), (bodyf * 4.1, .012, .55), (bodyf * 7.7, .007, .3))); return fftconvolve(hit, b)[:n] * np.sin(np.pi * (t / sec) ** .8) ** .8

def air():
    A.R = np.random.RandomState(91)
    s = 14; x = .30 * loopnoise(s, 250, 1500) * np.maximum(1 + .6 * slow(s, .5), .1) + .10 * loopnoise(s, 2500, 8000) * np.maximum(1 + .7 * slow(s, .5), 0)
    for k in range(7):                                                                          # a skylark, a long way up
        at = k * 1.9 + A.R.rand(); d = 1.1 + .5 * A.R.rand(); t = T(d); f = 3400 + 900 * np.sin(2 * np.pi * 11 * t + 3 * np.sin(2 * np.pi * 2.3 * t)) + 500 * np.sin(2 * np.pi * 29 * t); at_loop(x, np.sin(2 * np.pi * np.cumsum(f) / SR) * (np.sin(2 * np.pi * 11 * t) > -.4) * np.sin(np.pi * t / d), at, .13)
    save('field_loop', lp(x, 9000), .4)
    s = 16; save('wind_loop', loopnoise(s, 35, 260) * (1 + .35 * slow(s, .5)) + .30 * loopnoise(s, 300, 1500) * np.maximum(1 + .6 * slow(s, .6), .1) + whistle(s, ((412, .12), (548, .10), (731, .06))), .7)
    s = 16; save('gale_loop', loopnoise(s, 28, 240) * (1 + .4 * slow(s, .7)) + .55 * loopnoise(s, 300, 2200) * np.maximum(1 + .7 * slow(s, .8), .1) + whistle(s, ((463, .34), (617, .30), (858, .24), (1190, .14)), .035), .8)
    s = 8; save('rush_loop', loopnoise(s, 60, 500) + .8 * loopnoise(s, 500, 5200) * (1 + .2 * slow(s, 4)), .8)
    for i, seq in enumerate((((0, .34), (.48, .32)), ((0, .30), (.42, .30), (.84, .36)), ((0, .42),))):       # carrion crows
        x = np.zeros(int((seq[-1][0] + 1.2) * SR))
        for at, d in seq: t = T(d); u = t / d; f = (560 + 130 * np.sin(np.pi * u) - 60 * u) * (1 + .05 * lp(A.R.randn(len(t)), 90) * 30); ph = 2 * np.pi * np.cumsum(f) / SR; v = np.tanh(2.2 * sum(np.sin(k * ph) / k ** .5 for k in range(1, 9)) * (1 + .7 * np.sin(2 * np.pi * 94 * t))); add(x, (bp(v, 900, 1700) * 1.2 + bp(v, 2100, 3400) * .7 + .25 * bp(N(d), 1200, 4200)) * np.sin(np.pi * u ** .7) ** .7, at, .8 + .3 * A.R.rand())
        save(f'crow{i}', wet(x, 1.1, .2, 3500), .6)

def hoist():
    A.R = np.random.RandomState(92)
    s = 4; t = T(s); x = sum(np.sin(2 * np.pi * 47 * k * t + k * k) / k ** .9 for k in range(1, 9)) * .30 + .16 * np.sin(2 * np.pi * 611 * t + 3 * np.sin(2 * np.pi * 6 * t)) + .30 * loopnoise(s, 90, 700)
    for k in range(int(s * 7)): at_loop(x, modes(.14, [286, 611, 1130, 1980, 3300], .020, jit=.4), k / 7 + .012 * A.R.randn(), .55 if k % 4 else 1.2)       # rollers over the joints
    save('hoist_loop', x, .7)
    x = np.zeros(int(2.0 * SR)); add(x, panel(1.4, (.3, .4), 4, 1.2, seed=101), .0, .8); add(x, modes(.9, [74, 131, 262, 480], .20, jit=.3), .0, 1.2); add(x, panel(.9, (.6, .3), 3, .7, seed=102), .17, .45); save('hoist_go', wet(x, .5, .15), .9)
    x = np.zeros(int(2.6 * SR)); add(x, panel(1.9, (.35, .45), 5, 1.6, loss=(3.4, .004), seed=103), 0, 1.2); add(x, modes(1.4, [58, 97, 188, 371], .30, jit=.2), 0, 1.5); [add(x, panel(.7, (.2 + .1 * k, .5), 3.5, .8, seed=104 + k), .11 + .13 * k, .5 * .7 ** k) for k in range(5)]; save('hoist_stop', np.tanh(wet(x, .6, .2) * 1.2), .95)
    x = np.zeros(int(3.2 * SR)); d = .5; add(x, creak(.55, 60, 420, 5), 0, .5); add(x, panel(2.4, (.28, .33), 5.5, 1.9, a=.95, b=1.0, loss=(2.8, .003), seed=110), .50, 1.3); add(x, panel(1.6, (.6, .5), 5, 1.4, seed=111), .78, .8); add(x, panel(1.2, (.4, .2), 4, 1., seed=112), .98, .5); add(x, panel(.9, (.3, .6), 4, .8, seed=113), 1.12, .3); save('gate_drop', np.tanh(x * 1.3), .98)

def steel():
    A.R = np.random.RandomState(93)
    for i, f in enumerate((640, 815, 560, 940)): save(f'strand{i}', wet(ping(f), 1.4, .30, 6000), .8)
    for i, (d, rt, F, lo, hi) in enumerate(((2.2, 34, 230, 60, 95), (3.4, 22, 170, 42, 70), (1.6, 52, 310, 80, 130), (4.2, 17, 140, 34, 60), (2.8, 40, 205, 50, 88))): a = creak(d, rt, F, 200 + i); b = groan(d, lo, hi, 210 + i); save(f'mast_creak{i}', wet(a / np.abs(a).max() + .8 * b / np.abs(b).max(), 1.6, .35, 2600), .8)
    for i in range(3): save(f'mast_ping{i}', wet(modes(1.2, [f * (1 + .1 * i) for f in (197, 431, 902, 1604, 2710)], .20, jit=.4), 1.5, .4, 4000), .6)
    x = np.zeros(int(6.0 * SR)); add(x, hp(N(.05), 1500) * env(int(.05 * SR), .0003, .006), 0, 5); add(x, lp(N(1.2), 900) * env(int(1.2 * SR), .001, .10), 0, 9); t = T(1.6); add(x, np.sin(2 * np.pi * (30 * t + 2.2 * (1 - np.exp(-t / .04)))) * env(len(t), .002, .30), 0, 3.5)      # the big one
    for k, f in enumerate((330, 470, 720, 1050)): p = ping(f, 3.0, 1.2); add(x, p, .02 * k, .8)
    d = 2.4; t = T(d); w = bp(N(d), 300, 5200) * np.exp(-((t - .42) / .16) ** 2) + .8 * bp(N(d), 200, 2400) * np.exp(-((t - 1.05) / .28) ** 2) + .5 * bp(N(d), 120, 900) * np.exp(-((t - 1.8) / .4) ** 2); add(x, w, .06, 2.6); save('stay_go', np.tanh(wet(x, 2.8, .4, 3000) * .8), .99)
    save('stay_go_far', lp(wet(x, 3.0, .8, 1600), 1400), .9)
    d = 5; x = groan(d, 30, 52, 230) + .8 * groan(d, 44, 80, 231); c = creak(d, 26, 150, 232); add(x, c / np.abs(c).max(), 0, 1.4); [add(x, modes(1.0, [160 + 40 * k, 377, 811, 1490], .16, jit=.4), at, .7) for k, at in enumerate((.2, .5, 1.3, 2.2, 2.6))]; save('lurch', np.tanh(wet(x, 2.2, .4, 2200)), .95)
    d = 21.; n = int(d * SR); t = np.arange(n) / SR; e = (.10 + .90 * (t / d) ** 1.5); x = sum(groan(d, 24 * k, 46 * k, 240 + k) / k ** .5 for k in (1, 2, 3)); x = x / np.abs(x).max() * e; c = creak(d, 30, 150, 250) + creak(d, 47, 290, 251); x += c / np.abs(c).max() * e * .8                      # the whole thing going over
    for k in range(46): at = d * (1 - (1 - (k + A.R.rand()) / 46) ** 1.6); add(x, modes(.8, [f * (.7 + .7 * A.R.rand()) for f in (143, 331, 702, 1330, 2480)], .10, jit=.4) + 1.5 * np.pad(hp(N(.02), 1200) * env(int(.02 * SR), .0003, .003), (0, int(.8 * SR) - int(.02 * SR))), min(at, d - 1), .10 + .45 * (at / d) ** 1.4)
    x += .55 * lp(A.R.randn(n), 120) / lp(A.R.randn(n), 120).std() * .35 * e ** 1.6; save('mast_falls', np.tanh(x * 1.5), .98)

def small():
    A.R = np.random.RandomState(94)
    x = np.zeros(int(.6 * SR)); add(x, modes(.25, [1240, 2310, 3860, 5900], .018, jit=.3), .0); add(x, modes(.35, [980, 1890, 3120, 4700], .035, jit=.3), .085, 1.3); add(x, hp(N(.02), 2000) * env(int(.02 * SR), .0003, .003), .085, 1.2); save('hook_on', x, .75)
    x = np.zeros(int(.7 * SR)); [add(x, modes(.2, [1100 + 90 * k, 2210, 3650], .016, jit=.4), at, .8) for k, at in enumerate((0, .07, .13, .24, .30))]; save('hook_try', x, .5)
    d = .9; x = creak(d, 95, 1500, 30) + .5 * creak(d, 60, 2600, 31); x = x / np.abs(x).max() + .10 * bp(N(d), 2500, 8000) * np.sin(np.pi * T(d) / d); save('bulb_twist', x, .4)
    x = np.zeros(int(1.6 * SR)); add(x, modes(.3, [890, 1720, 2950, 4600], .02, jit=.3), .0); add(x, modes(.3, [610, 1330, 2400], .03, jit=.3), .16, 1.1); t = T(1.3); add(x, sum(np.sin(2 * np.pi * 100 * k * t) / k for k in range(1, 9)) * cl(t / .02) * np.exp(-t / .45), .2, .22); save('bulb_in', x, .6)
    x = np.zeros(int(1.0 * SR)); add(x, hp(N(.03), 1500) * env(int(.03 * SR), .0003, .004), .06, 2); [add(x, modes(.3, [2100 * q, 3300 * q, 5200 * q], .03, jit=.4), .06 + .02 * abs(A.R.randn()) + .012 * k, .5) for k, q in enumerate(A.R.uniform(.7, 1.4, 14))]; x = np.tanh(bp(x, 500, 3000, 3) * 2) + .03 * bp(N(1.0), 900, 3600); save('bulb_smash', x, .7)
    n = int(.30 * SR); x = bp(A.R.randn(n), 800, 4200) * np.concatenate([np.ones(n - 200), np.linspace(1, 0, 200)]) * .5; x[:80] += np.linspace(1.4, 0, 80); save('squelch', x, .4)
    x = np.zeros(int(.4 * SR)); add(x, modes(.1, [700, 1500, 2700], .010), 0); add(x, bp(N(.2), 700, 4500) * env(int(.2 * SR), .01, .04), .03, .6); add(x, modes(.1, [900, 2100], .008), .14, .6); save('unclip', x, .5)
    d = 1.1; x = np.zeros(int(2.0 * SR)); add(x, creak(d, 70, 520, 33) / 3 + .5 * bp(N(d), 500, 3800) * np.sin(np.pi * T(d) / d), 0, 1); t = T(.5); add(x, np.sin(2 * np.pi * (48 * t + 1.6 * (1 - np.exp(-t / .03)))) * env(len(t), .003, .09), .86, 2.6); add(x, bp(N(.3), 250, 2600) * env(int(.3 * SR), .003, .05), .86, 1.8); save('feet_go', np.tanh(x * 1.1), .95)
    for i in range(2): d = .9 + .5 * i; x = creak(d, 120 - 30 * i, 340, 36 + i) + .8 * creak(d, 75, 610, 38 + i); save(f'strap_creak{i}', lp(x, 2600), .45)
    x = np.zeros(int(1.6 * SR)); [add(x, panel(.7, (.2 + .1 * (k % 5), .4), 4, .8, seed=130 + k), .02 + .13 * k ** 1.1, .8 * .75 ** k) for k in range(8)]; save('bag_go', x, .8)

if __name__ == '__main__':
    for k in sys.argv[1:] or ['air', 'hoist', 'steel', 'small']: globals()[k]()
