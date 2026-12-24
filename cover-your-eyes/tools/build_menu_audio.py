#!/usr/bin/env python3
"""Sounds of the room with the windows. Usage: python3 tools/build_menu_audio.py"""
import numpy as np
import build_morgue_audio as A
from build_morgue_audio import *

def bubbles(x, times, lo, hi, g=1., loop=True):
    """Water is mostly the sound of bubbles: each one rings at a pitch set by its size, rising as it nears the surface."""
    n = len(x)
    for at in times:
        f = np.exp(np.log(lo) + (np.log(hi) - np.log(lo)) * A.R.rand()); d = .09 * (lo / f) ** .6 + .012; t = T(d * 4)
        b = np.sin(2 * np.pi * f * (t + .5 * (.15 + .5 * A.R.rand()) * t ** 2 / d)) * np.exp(-t / d) * cl(t / .0015) * (lo / f) ** .35 * (.3 + A.R.rand())
        i = int(at * SR) + np.arange(len(b)); k = np.ones(len(i), bool) if loop else i < n; np.add.at(x, i[k] % n, b[k] * g)
    return x
def lapping(s, waves, lo=260, hi=2600):
    x = np.zeros(int(s * SR)); n = len(x)
    for w in range(waves):
        c = (w + .5 * A.R.rand()) * s / waves; m = A.R.randint(28, 60); bubbles(x, c + np.abs(A.R.randn(m)) * .16 + np.arange(m) * .006, lo, hi, .5 + .5 * A.R.rand())
        d = .9; sw = bp(N(d), 300, 1900) * np.sin(np.pi * cl(T(d) / d)) ** 2 * .22; i = (int(c * SR) + np.arange(len(sw))) % n; x[i] += sw * (.5 + .7 * A.R.rand())
    return x + .05 * loopnoise(s, 90, 500)

if __name__ == '__main__':
    A.R = np.random.RandomState(51)
    d = 1.5; g = np.interp(T(d), np.linspace(0, d, 40), A.R.rand(40) ** .6); x = (bp(N(d), 120, 700) * 1.2 + bp(N(d), 900, 2600) * .35) * g
    for k in range(26): add(x, modes(.12, [170 + 50 * A.R.rand(), 410, 880, 1500], .016, jit=.4), d * A.R.rand() * .92, .35 * A.R.rand())
    t = T(.5); f = 900 + 260 * np.sin(np.pi * t / .5); add(x, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / .5) ** 2 * (.6 + .4 * np.sin(2 * np.pi * 34 * t)), .25, .16)
    save('sash_up', x * np.sin(np.pi * cl(T(d) / d)) ** .3, .7)
    x = np.zeros(int(.9 * SR)); add(x, modes(.5, [112, 205, 388, 730, 1310], .055, jit=.3), .002, 1.5); add(x, lp(N(.1), 1500) * env(int(.1 * SR), .0008, .010), 0, 3); [add(x, modes(.1, [2100 + 900 * A.R.rand(), 3900, 6100], .02), .012 + .03 * k, .35 * .7 ** k) for k in range(6)]; save('sash_drop', wet(x, .5, .25), .85)
    for i in range(2):
        x = np.zeros(int(1.1 * SR)); at = .0
        for k in range(5 + i * 2): add(x, modes(.12, [260 + 60 * A.R.rand(), 610, 1240, 2300], .014, jit=.4), at, .5 + .5 * A.R.rand()); add(x, lp(N(.03), 2600) * env(int(.03 * SR), .0006, .004), at, .8); at += .05 + .09 * A.R.rand()
        save(f'shutter{i}', wet(x, .5, .3), .6)
    s = 16; w = 1 + .75 * slow(s, .35); w = np.maximum(w, .05); x = loopnoise(s, 60, 260) * w * .6 + loopnoise(s, 380, 620) * np.maximum(slow(s, .5), 0) ** 1.5 * .20
    n = len(x)
    for k in range(4):                                                  # the house settling
        d = .7 + .5 * A.R.rand(); t = T(d); f = 150 + 70 * A.R.rand() + 60 * t; ph = np.cumsum(f * .22) / SR; c = bp((np.diff(np.floor(ph * 1.0), prepend=0) > 0) * (1.), 300, 1500) * np.sin(np.pi * t / d) ** 2; i = (int((k + A.R.rand() * .7) * s / 4 * SR) + np.arange(len(c))) % n; x[i] += c / (np.abs(c).max() + 1e-9) * .7
    save('attic_loop', x, .5)
    save('lap_loop', lapping(12, 9), .6)
    s = 9; x = .5 * loopnoise(s, 50, 160) + .06 * sum(np.sin(2 * np.pi * 60 * k * T(s) + k) / k for k in (1, 2, 4, 6)); n = len(x)        # behind the brick: a cold hum and somebody breathing
    for k in range(3):
        for off, inh in ((0, 1), (1.35, 0)):
            d = 1.2; t = T(d); b = (bp(N(d), 420, 900) + .7 * bp(N(d), 1300, 2300)) if inh else (bp(N(d), 260, 620) * 1.4 + .5 * bp(N(d), 1000, 1700)); i = (int((k * 3 + off) * SR) + np.arange(len(b))) % n; x[i] += lp(b, 1400) * np.sin(np.pi * t / d) ** 1.2 * .5
    save('brick_loop', x, .5)
