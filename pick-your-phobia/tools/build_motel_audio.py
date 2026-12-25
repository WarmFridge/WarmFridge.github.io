#!/usr/bin/env python3
"""Every sound in "No Vacancy" that is not a voice. Usage: python3 tools/build_motel_audio.py [room | phone | bugs | paper | pipes | ear]"""
import sys
import numpy as np
import build_morgue_audio as A
from build_morgue_audio import *
from build_water_audio import at_loop

def wood(sec, freqs, dec): x = modes(sec, freqs, dec, jit=.3); add(x, lp(N(.04), 1800) * env(int(.04 * SR), .0008, .006), 0, 1.4); return x

def feet(sec, rate, seed, lo=2200, hi=7800, hard=1., clump=.6):
    """Dry little feet: thousands of tiny clicks that come in runs."""
    r = np.random.RandomState(seed); n = int(sec * SR); x = np.zeros(n); env_ = np.maximum(1 + clump * (lp(r.randn(n), 3) / (lp(r.randn(n), 3).std() + 1e-9)), .05); k = int(rate * sec); at = r.choice(n, k, p=env_ / env_.sum()); m = int(.0045 * SR); t = np.arange(m) / SR; bank = [np.sin(2 * np.pi * f * t + r.rand() * 6) * np.exp(-t / d) for f, d in zip(r.uniform(lo, hi, 40), r.uniform(.0003, .0012, 40))]
    for i in at: b = bank[r.randint(40)] * r.rand() ** 2 * hard; j = np.arange(i, i + m) % n; x[j] += b
    return x

def room():
    A.R = np.random.RandomState(121)
    s = 8; t = T(s); x = sum(np.sin(2 * np.pi * 50 * k * t + k) * g for k, g in ((1, .5), (2, 1), (3, .25), (4, .5), (6, .22), (8, .15))) * (1 + .08 * np.sin(2 * np.pi * .5 * t)) + .25 * loopnoise(s, 60, 400) + .05 * loopnoise(s, 1500, 5000)
    for k in range(16): at_loop(x, modes(.05, [830, 1450], .008, jit=.2), k * .5 + .02 * A.R.randn(), .12)
    save('fridge_loop', x, .4)
    s = 4; t = T(s); x = sum(np.sin(2 * np.pi * 100 * k * t + k * k) / k ** .55 for k in range(1, 40)); x = bp(x, 300, 6500, 1) * (1 + .12 * slow(s, 2)); save('tube_loop', x + .06 * loopnoise(s, 3000, 9000) * x.std(), .3)
    s = 6; t = T(s); b = sum(np.sin(2 * np.pi * 120 * k * t + k) / k for k in range(1, 30)); x = b * .5 * (1 + .2 * slow(s, 3)); [at_loop(x, hp(N(.02), 2500) * env(int(.02 * SR), .0003, .002), a, 2.2) for a in (1.1, 1.18, 1.31, 3.9, 4.6)]; save('neon_loop', bp(x, 200, 6000, 1), .3)
    s = 20; x = np.zeros(int(s * SR)); r = A.R; at = .3                                                                            # a television through the wall: two people talking, and an audience
    while at < s - 1.6:
        d = r.uniform(.6, 1.9); n = int(d * SR); t = np.arange(n) / SR; f0 = r.choice([112, 190]) * (1 + .10 * np.sin(2 * np.pi * r.uniform(.5, 1.2) * t + r.rand() * 6)); ph = 2 * np.pi * np.cumsum(f0) / SR; v = sum(np.sin(k * ph) / k for k in range(1, 12)); syl = np.maximum(np.sin(2 * np.pi * r.uniform(3.4, 4.8) * t + r.rand()), 0) ** .5; at_loop(x, v * syl * np.sin(np.pi * t / d) ** .3, at, .7); at += d + r.uniform(.15, .8)
    for q in (6.2, 14.5): n = int(2.4 * SR); at_loop(x, bp(r.randn(n), 400, 1600) * env(n, .3, .9) * (1 + .5 * np.sin(2 * np.pi * 7 * np.arange(n) / SR)), q, 1.4)
    save('tv_loop', lp(x, 480, 3), .3)
    for i in range(3): save(f'tap_drip{i}', wet(modes(.22, [f * (1 + .12 * i) for f in (980, 1660, 2900, 4300)], .018, jit=.3) + .6 * np.pad(np.sin(2 * np.pi * np.cumsum(np.linspace(900, 2100, int(.03 * SR))) / SR), (int(.03 * SR), int(.16 * SR) + 40))[:int(.22 * SR)], .5, .2), .4)
    x = np.zeros(int(1.4 * SR)); [add(x, hp(N(.03), 2000) * env(int(.03 * SR), .0003, .003), a, g) for a, g in ((0, 1.4), (.07, .8), (.16, 1.1), (.42, .9))]; t = T(1.2); add(x, bp(sum(np.sin(2 * np.pi * 100 * k * t) / k ** .5 for k in range(1, 30)), 300, 6000) * np.exp(-t / .22) * (np.sin(2 * np.pi * 13 * t) > -.2), .0, .20); add(x, modes(.4, [2100, 3900, 5200], .05, jit=.3), .45, .5); save('tube_die', x, .6)
    x = np.zeros(int(.5 * SR)); [add(x, hp(N(.02), 2000) * env(int(.02 * SR), .0003, .002), a, g) for a, g in ((0, 1.), (.06, .7))]; add(x, modes(.2, [1800, 3300], .02, jit=.3), 0, .5); save('tube_tick', x, .45)
    x = np.zeros(int(1.8 * SR)); add(x, wood(.9, [88, 172, 301, 470], .09), 0, 2.2); add(x, lp(N(.3), 700) * env(int(.3 * SR), .001, .04), 0, 2.4); add(x, modes(.3, [1400, 2600, 3900], .02, jit=.3), .02, .7); add(x, wood(.5, [130, 260, 520], .05), .09, .6); save('bathdoor_shut', np.tanh(wet(x, .7, .25)), .95)
    x = np.zeros(int(1.2 * SR)); [add(x, wood(.2, [150, 290, 510], .025) + .5 * modes(.2, [1300, 2450, 3700], .012, jit=.4), a, g) for a, g in ((0, 1.), (.11, .8), (.21, 1.1), (.36, .7), (.47, .9))]; save('bathdoor_rattle', wet(x, .5, .2), .7)
    x = np.zeros(int(1.5 * SR)); d = 1.1; ph = 2 * np.pi * np.cumsum(340 + 190 * np.sin(np.linspace(0, 2.6, int(d * SR))) + 60 * lp(N(d), 12) * 20) / SR; add(x, np.tanh(3 * np.sin(ph) + np.sin(2.02 * ph)) * np.sin(np.linspace(0, np.pi, len(ph))) ** .5 * (1 + .6 * np.sin(2 * np.pi * 31 * T(d)[:len(ph)])), .05, .3); save('bathdoor_hinge', bp(wet(x, .6, .3), 250, 4500), .5)

def phone():
    A.R = np.random.RandomState(122)
    x = np.zeros(int(2.4 * SR)); [add(x, modes(.5, [f * (1 if k % 2 else 1.19) for f in (1190, 2380, 3510, 5120)], .16, jit=.02), .01 + k / 22., 1. if k % 2 else .85) for k in range(36)]; add(x, .10 * bp(N(1.7), 300, 1200) * (np.sin(2 * np.pi * 22 * T(1.7)) > 0), 0); save('phone_ring', wet(x, .8, .25), .75)
    x = np.zeros(int(.7 * SR)); add(x, modes(.2, [420, 980, 1870, 3100], .015, jit=.3), 0, 1.4); add(x, modes(.2, [610, 1500, 2700], .012, jit=.3), .10, .9); add(x, modes(.4, [1190, 2380], .10), .02, .15); save('phone_up', x, .6)
    x = np.zeros(int(1.0 * SR)); [add(x, wood(.2, [310, 640, 1220], .02) + modes(.2, [1900, 2900], .01, jit=.3), a, g) for a, g in ((0, 1.), (.17, .6), (.29, .4), (.38, .25))]; save('phone_drop', x, .6)
    s = 4; t = T(s); save('dial_loop', bp(np.sin(2 * np.pi * 350 * t) + np.sin(2 * np.pi * 440 * t) + .02 * loopnoise(s, 300, 3000), 300, 3400), .25)
    x = np.zeros(int(1.3 * SR)); add(x, modes(.1, [800, 1700], .01, jit=.2), 0); t = T(.7); add(x, np.sin(2 * np.pi * 1000 * t) * np.minimum(1, np.minimum(t, .7 - t) / .01), .35, .5); save('machine_beep', bp(x, 300, 3400), .4)

def bugs():
    A.R = np.random.RandomState(123)
    s = 6; save('inwall_loop', lp(feet(s, 260, 1, 900, 4200, 1., .9), 2600) + .3 * bp(feet(s, 60, 2, 500, 1500), 300, 1500), .5)
    s = 8; x = feet(s, 2600, 3, 2000, 8200, 1., .25); x = x / x.std() + .55 * loopnoise(s, 2500, 9000) * np.maximum(1 + .4 * slow(s, 2), .2) + .35 * loopnoise(s, 500, 1800); save('swarm_loop', x, .6)
    s = 8; x = feet(s, 5200, 4, 1500, 7000, 1., .15); x = x / x.std() + .8 * loopnoise(s, 1200, 6500) + .5 * loopnoise(s, 200, 900); save('swarm_big_loop', x, .7)
    s = 6; x = np.zeros(int(s * SR)); r = A.R
    for k in range(int(s * 95)): f = r.uniform(180, 620); at_loop(x, modes(.05, [f, f * 2.3, f * 4.1], .007, jit=.2) + .6 * np.pad(bp(r.randn(int(.012 * SR)), 700, 5000), (0, int(.05 * SR) - int(.012 * SR))) * np.exp(-np.linspace(0, 6, int(.05 * SR))), r.rand() * s, r.rand() ** 2)
    f = feet(s, 2400, 5); save('pour_loop', x / x.std() + .6 * f / f.std(), .75)
    for i in range(5): f = 130 + 45 * i; x = np.zeros(int(.35 * SR)); add(x, modes(.12, [f, f * 2.1, f * 3.7], .018, jit=.3), 0, 1.4); add(x, bp(N(.05), 600, 5200) * env(int(.05 * SR), .0008, .008), 0, 1.); add(x, feet(.25, 130, 20 + i, 2500, 8000), .06, .9); save(f'pat{i}', x, .7)
    for i in range(3): x = feet(.8 + .3 * i, 210, 30 + i, 2400, 7600, 1., .5) * np.sin(np.linspace(0, np.pi, int((.8 + .3 * i) * SR))) ** .4; save(f'scuttle{i}', x, .5)
    for i in range(2): d = .8 + .5 * i; t = T(d); fl = np.maximum(np.sin(2 * np.pi * (38 + 7 * i) * t), 0) ** 2 * bp(N(d), 250, 3200) * np.maximum(lp(N(d), 7) * 40 + .5, 0); save(f'flutter{i}', fl, .6)

def paper():
    A.R = np.random.RandomState(124)
    def rip(d, seed, rate=900):
        r = np.random.RandomState(seed); n = int(d * SR); w = np.maximum(.3 + lp(r.randn(n), 9) / (lp(r.randn(n), 9).std() + 1e-9) * .5, .04); x = np.zeros(n); at = r.choice(n, int(rate * d), p=w / w.sum()); x[at] = r.randn(len(at)) * r.rand(len(at)) ** 2; return bp(x, 900, 9500, 1) * 3 + .10 * bp(r.randn(n), 1200, 7000) * w + .5 * bp(x, 180, 700)
    for i, d in enumerate((.7, 1.0, 1.4)): save(f'paper_rip{i}', rip(d, 40 + i) * np.sin(np.linspace(.15, np.pi, int(d * SR))) ** .4, .8)
    x = np.zeros(int(1.6 * SR)); add(x, rip(.5, 50, 1400), 0, 1.2); [add(x, bp(N(.12), 300, 3800) * env(int(.12 * SR), .004, .03), a, g) for a, g in ((.45, 1.), (.62, .6), (.8, .5))]; add(x, lp(N(.2), 500) * env(int(.2 * SR), .002, .03), .82, 2.); save('paper_fall', x, .8)
    x = np.zeros(int(1.2 * SR)); [add(x, bp(N(.05), 1500, 6500) * env(int(.05 * SR), .001, .007), a, g) for a, g in ((0, .5), (.09, .8), (.16, .5), (.4, 1.), (.47, .6), (.8, .5))]; save('paper_tick', x, .4)

def pipes():
    A.R = r = np.random.RandomState(125)
    d = .8; ph = 2 * np.pi * np.cumsum(620 + 260 * np.sin(np.linspace(0, 3.0, int(d * SR)))) / SR; x = np.zeros(int(1.1 * SR)); add(x, (np.tanh(2.5 * np.sin(ph)) + .4 * np.sin(2.7 * ph)) * np.sin(np.linspace(0, np.pi, int(d * SR))) ** .6, 0, .35); add(x, modes(.2, [700, 1650, 2900], .02, jit=.3), .82, .8); save('tap_turn', bp(wet(x, .6, .25), 350, 6000), .55)
    s = 3.4; x = np.zeros(int(s * SR))                                                                                                              # a pipe with something in it
    for k in range(34):
        at = .15 + 2.7 * r.rand(); q = r.uniform(.07, .22); t = T(q); f = r.uniform(95, 260) * (1 + r.uniform(.4, 1.6) * t / q); add(x, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / q) ** .7, at, r.uniform(.4, 1.1))
    for at in (.0, .22, .31, .9, 1.02, 1.6, 2.05, 2.12, 2.2): add(x, modes(.7, [78, 163, 337, 702, 1290], .09, jit=.3), at, r.uniform(.6, 1.5))
    x += .30 * bp(r.randn(len(x)), 300, 1500) * np.maximum(lp(r.randn(len(x)), 5) * 70 + .3, 0) * np.linspace(.3, 1, len(x)); save('gurgle', np.tanh(wet(x, 1.0, .3, 3000) * 1.1), .9)
    for i in range(3): x = np.zeros(int(1.3 * SR)); [add(x, modes(.8, [f * (1 + .1 * i) for f in (84, 171, 352, 730, 1380)], .10, jit=.3), a, g) for a, g in (((0, 1.4),), ((0, 1.2), (.13, .9)), ((0, 1.), (.09, 1.2), (.2, .7)))[i]]; save(f'pipe_knock{i}', wet(x, .9, .3, 3000), .85)
    d = .7; x = np.zeros(int(1.6 * SR)); add(x, bp(N(d), 250, 4200) * env(int(d * SR), .004, .11) * (1 + .8 * np.sin(2 * np.pi * 27 * T(d))), 0, 2.2); add(x, modes(.5, [140, 290, 610], .05, jit=.3), 0, 1.6); [add(x, modes(.1, [r.uniform(700, 1900)], .01), .3 + 1.1 * r.rand(), .35) for _ in range(16)]; save('shower_cough', wet(x, .8, .3), .85)
    x = np.zeros(int(1.4 * SR)); add(x, modes(1.0, [310, 742, 1390, 2510, 3980], .14, jit=.2), 0, 1.5); add(x, modes(.6, [290, 811, 1720, 3300], .08, jit=.2), .21, .8); add(x, modes(.4, [350, 905, 2100], .06, jit=.2), .34, .5); add(x, lp(N(.1), 800) * env(int(.1 * SR), .001, .02), 0, 2.); save('head_off', wet(x, .9, .3), .85)

def ear():
    """Right inside your head: everything low is far too loud."""
    A.R = r = np.random.RandomState(126)
    def legs(d, rate, seed): f = feet(d, rate, seed, 300, 3600, 1., .7); q = lp(feet(d, rate * .5, seed + 1, 60, 220, 1., .7), 260); return f / f.std() + 1.7 * q / q.std()
    d = 2.2; x = legs(d, 190, 60) * np.linspace(.35, 1.25, int(d * SR)); [add(x, bp(N(.10), 90, 1900) * env(int(.10 * SR), .008, .03), a, 5. * g) for a, g in ((.2, .5), (.75, .7), (1.2, .9), (1.55, 1.1), (1.8, 1.4), (1.98, 1.6))]; save('ear_in', np.tanh(x * .45), .9)
    s = 6; x = legs(s, 60, 62) * np.maximum(.55 + .9 * slow(s, .9), .04)
    for a in (.7, 2.6, 2.9, 4.4): at_loop(x, bp(N(.22), 60, 700) * env(int(.22 * SR), .02, .06), a, 4.5)
    t = T(.5); [at_loop(x, bp(r.randn(len(t)), 50, 500) * np.maximum(np.sin(2 * np.pi * 34 * t), 0) ** 2 * np.sin(np.pi * t / .5), a, 7.) for a in (1.5, 3.6, 5.2)]; save('ear_loop', np.tanh(x * .4), .8)
    x = np.zeros(int(.5 * SR)); add(x, legs(.22, 160, 64), 0, .5); save('ear_tick', x, .6)

if __name__ == '__main__':
    for k in sys.argv[1:] or ['room', 'phone', 'bugs', 'paper', 'pipes', 'ear']: globals()[k]()
