#!/usr/bin/env python3
"""Every sound in "Birds of a Feather..." that is not a voice. Usage: python3 tools/build_field_audio.py [air wings calls claws truck small]"""
import sys
import numpy as np
import build_morgue_audio as A
from build_morgue_audio import *
from build_water_audio import at_loop
from build_motel_audio import wood

def rnd(a, b): return a + (b - a) * A.R.rand()
def beat(d=.10, body=1., hiss=1.):
    """One wingbeat: air pushed out of the way, then the feathers sliding shut."""
    n = int(d * 2.2 * SR); t = np.arange(n) / SR; e = np.exp(-((t - d * .55) / (d * .30)) ** 2); x = bp(A.R.randn(n), 110, 620) * e * 1.5 * body; k = np.exp(-((t - d * .95) / (d * .22)) ** 2); return x + hp(A.R.randn(n), 1900) * k * .30 * hiss + bp(A.R.randn(n), 700, 2200) * e * .55
def flap(sec, rate, g0=1., g1=1., d=.10, jit=.12):
    x = np.zeros(int((sec + .4) * SR)); t = 0.
    while t < sec: add(x, beat(d * rnd(.85, 1.15)), t, g0 + (g1 - g0) * t / sec); t += rnd(1 - jit, 1 + jit) / rate
    return x
def caw(d, f0=540, rough=1., bright=1.):
    t = T(d); u = t / d; f = (f0 * (1 + .26 * np.sin(np.pi * u ** .7) - .16 * u)) * (1 + .05 * rough * lp(A.R.randn(len(t)), 90) * 30); ph = 2 * np.pi * np.cumsum(f) / SR
    v = np.tanh(2.4 * sum(np.sin(k * ph) / k ** .45 for k in range(1, 10)) * (1 + .8 * rough * np.sin(2 * np.pi * rnd(80, 105) * t))) + .35 * rough * A.R.randn(len(t)); return (bp(v, 950, 1750) * 1.3 + bp(v, 2200, 3300) * .75 * bright + .25 * lp(v, 700)) * cl(t / .018) * cl((d - t) / .06) ** .7
def cry(d, f0=1150):
    """A gull."""
    t = T(d); u = t / d; f = f0 * (1 + .32 * np.sin(np.pi * u ** .55) - .25 * u) * (1 + .012 * np.sin(2 * np.pi * 27 * t)); ph = 2 * np.pi * np.cumsum(f) / SR; v = np.tanh(1.6 * sum(np.sin(k * ph) / k for k in range(1, 6))); return (bp(v, 900, 2600) + .4 * bp(v, 2600, 5200)) * cl(t / .03) * cl((d - t) / .08)
def tick(): return modes(.05, [rnd(1500, 2600), rnd(3000, 4600), rnd(5200, 7000)], .006, jit=.3) + .5 * np.pad(hp(N(.006), 2500) * env(int(.006 * SR), .0002, .0015), (0, int(.05 * SR) - int(.006 * SR)))
def rustle(d): n = int(d * SR); return bp(A.R.randn(n), 1300, 6500) * np.sin(np.pi * np.arange(n) / n) ** 1.5 * np.maximum(lp(A.R.randn(n), 40) / .01 * .3 + 1, .1)

def air():
    A.R = np.random.RandomState(301)
    s = 16; sea = loopnoise(s, 60, 420) * (1 + .55 * slow(s, .14)) * .5; save('still_loop', sea + .16 * loopnoise(s, 400, 2400) * np.maximum(1 + .8 * slow(s, .4), .05), .30)                    # nothing but the wind and the sea
    s = 14; x = .05 * loopnoise(s, 200, 1500)                                                    # hundreds of them, sitting
    for i in range(150): at_loop(x, rustle(rnd(.08, .35)), rnd(0, s), rnd(.10, .55))
    for i in range(80): at_loop(x, tick(), rnd(0, s), rnd(.05, .28))
    for i in range(16): d = rnd(.07, .16); at_loop(x, caw(d, rnd(300, 430), .7, .3) * .5, rnd(0, s), rnd(.08, .24))
    for i in range(7): at_loop(x, flap(rnd(.2, .5), 9, .6, .3, .06), rnd(0, s), rnd(.15, .4))
    save('roost_loop', lp(x, 7000), .45)
    s = 9; x = .35 * loopnoise(s, 90, 700)                                                       # and in the air
    for i in range(46): at_loop(x, flap(rnd(.8, 2.4), rnd(5, 8), rnd(.1, .8), rnd(.1, .8), rnd(.07, .11)), rnd(0, s), rnd(.25, .9))
    for i in range(58): at_loop(x, caw(rnd(.14, .36), rnd(430, 760), rnd(.7, 1.4)), rnd(0, s), rnd(.10, .42))
    for i in range(20): at_loop(x, cry(rnd(.25, .7), rnd(980, 1500)), rnd(0, s), rnd(.08, .26))
    for i in range(26): d = rnd(.15, .6); t = T(d); f = rnd(1700, 3600) * (1 + .5 * np.sin(2 * np.pi * rnd(9, 31) * t)) ; at_loop(x, np.tanh(3 * np.sin(2 * np.pi * np.cumsum(f) / SR)) * np.sin(np.pi * t / d) * .4, rnd(0, s), rnd(.05, .18))      # the shriek that is not quite a bird
    save('mob_loop', np.tanh(x * .55), .9)

def wings():
    A.R = np.random.RandomState(302)
    for i in range(4): x = np.zeros(int(1.4 * SR)); add(x, flap(.34 + .06 * i, 9.5, .5, 1., .075), 0); [add(x, tick(), .42 + .06 * i + .05 * k + .02 * A.R.rand(), .7) for k in range(3 + i % 2)]; add(x, rustle(.28), .55 + .06 * i, .5); save(f'land{i}', x, .7)
    for i in range(3): x = np.zeros(int(2.6 * SR)); [add(x, flap(1.7, rnd(6, 8), 1., .05, rnd(.07, .10)), rnd(0, .35), rnd(.4, 1)) for k in range(3 + 3 * i)]; [add(x, tick(), rnd(0, .2), .6) for k in range(5)]; add(x, caw(.24, 600), .25, .35); save(f'off{i}', x, .8)
    for i in range(5):                                                                           # one of them past your ear
        d = .85; t = T(d); e = np.exp(-((t - .36) / .11) ** 2); x = (bp(N(d), 160, 1500) * 1.4 + .5 * bp(N(d), 1500, 6000)) * e; add(x, flap(.62, 8 + i, .5, .4, .08), .05, .9); 
        if i % 2: add(x, caw(.2, 560 + 60 * i, 1.3), .22, .35)
        save(f'pass{i}', x, .85)
    x = np.zeros(int(6.5 * SR)); n = len(x); t = np.arange(n) / SR                                # the whole field going up at once
    for k in range(150): at = min(rnd(0, 1) ** 1.6 * 2.4, 3.6); add(x, flap(rnd(1.2, 2.6), rnd(5.5, 9), rnd(.5, 1.), .1, rnd(.07, .11)), at, rnd(.15, .55))
    x += 2.2 * bp(A.R.randn(n), 70, 900) * cl(t / .25) * np.exp(-np.maximum(t - 1.0, 0) / 1.6) + .7 * bp(A.R.randn(n), 900, 5000) * cl(t / .35) * np.exp(-np.maximum(t - .9, 0) / 1.2); [add(x, caw(rnd(.16, .34), rnd(450, 720), 1.2), rnd(.15, 4.4), rnd(.2, .6)) for k in range(44)]; save('lift', np.tanh(x * .35), .98)
    x = np.zeros(int(9 * SR))                                                                     # and going away
    for k in range(120): at = rnd(0, 3.0); add(x, flap(rnd(1.5, 3.5), rnd(5, 8), 1., .05, rnd(.07, .11)), at, rnd(.1, .5) * np.exp(-at / 2.4))
    for k in range(60): at = rnd(0, 7.4); add(x, lp(caw(rnd(.16, .34), rnd(450, 700)), 5000 - 520 * at), at, .7 * np.exp(-at / 2.2))
    n = len(x); t = np.arange(n) / SR; x += 1.6 * bp(A.R.randn(n), 70, 800) * np.exp(-t / 1.5); save('away', wet(np.tanh(x * .45), 1.6, .18, 2500), .95)
    d = 1.6; x = np.zeros(int(d * SR)); add(x, bp(N(.5), 200, 2600) * np.exp(-((T(.5) - .38) / .10) ** 2), 0, 1.6); add(x, cry(.32, 1350), .16, .9); t = T(.5); add(x, np.sin(2 * np.pi * (70 * t + 2.2 * (1 - np.exp(-t / .02)))) * env(len(t), .002, .07), .40, 2.8); add(x, modes(.2, [210, 430, 760, 1300], .02, jit=.3), .40, 1.6); add(x, flap(.6, 9, 1, .3, .08), .42, 1.1); add(x, rustle(.3), .43, 1.2); save('gull_hit', np.tanh(x), .98)
    x = np.zeros(int(3.4 * SR)); [add(x, flap(1.2, rnd(6, 9), 1, .6, .08), rnd(0, .3), .7) for k in range(6)]; [add(x, caw(rnd(.2, .4), rnd(520, 800), 1.5, 1.4), rnd(0, .5), .9) for k in range(7)]; add(x, bp(N(1.2), 80, 1400) * np.exp(-((T(1.2) - .5) / .3) ** 2), 0, 2.5); save('all_at_once', np.tanh(x * .9)[:int(1.6 * SR)], .99)

def calls():
    A.R = np.random.RandomState(303)
    for i, seq in enumerate((((0, .30, 520),), ((0, .22, 610), (.34, .26, 590)), ((0, .42, 470),), ((0, .19, 660), (.27, .19, 670), (.54, .28, 640)))):
        x = np.zeros(int((seq[-1][0] + .9) * SR)); [add(x, caw(d, f, 1.), at) for at, d, f in seq]; save(f'caw{i}', wet(x, .8, .10, 4000), .7)
    for i in range(2): x = np.zeros(int(.7 * SR)); [add(x, modes(.09, [640 + 40 * i, 1310, 2350], .012, jit=.1), .02 + .085 * k, 1 - .12 * k) for k in range(3 + i)]; save(f'tok{i}', x, .5)         # a crow talking to itself
    x = np.zeros(int(9.5 * SR)); at = .1                                                          # a robin
    for ph in range(5):
        for k in range(int(rnd(4, 9))):
            d = rnd(.05, .24); t = T(d); f0 = rnd(2700, 6400); kind = A.R.randint(3); f = f0 * (1 + (.10 * np.sin(2 * np.pi * rnd(18, 42) * t) if kind == 0 else .22 * (t / d - .5) * A.R.choice([-1, 1]) if kind == 1 else 0 * t)); add(x, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / d) ** .6, at, rnd(.35, 1) * (1.1 if f0 < 4500 else .7)); at += d + rnd(.0, .05)
        at += rnd(.5, 1.05)
        if at > 8.6: break
    save('robin', wet(x, .9, .12, 7000), .45)
    x = np.zeros(int(.8 * SR)); t = T(.045); [add(x, np.sin(2 * np.pi * (5200 - 9000 * t) * t) * np.sin(np.pi * t / .045), .02 + .11 * k, 1) for k in range(4)]; save('robin_tic', x, .4)

def claws():
    A.R = np.random.RandomState(304)
    for i in range(4): x = np.zeros(int(.8 * SR)); at = .01; [add(x, tick() + .4 * wood(.05, [420, 910], .008)[:int(.05 * SR)], .01 + k * rnd(.09, .13), rnd(.5, 1)) for k in range(3 + i)]; save(f'claw{i}', x, .5)
    for i in range(3): x = np.zeros(int(.7 * SR)); [add(x, bp(N(.05), 900, 5200) * env(int(.05 * SR), .002, .010), .02 + k * rnd(.08, .15), rnd(.5, 1)) for k in range(3 + i)]; add(x, lp(N(.1), 300) * env(int(.1 * SR), .004, .02), 0, 2.4); save(f'cuff{i}', x, .5)
    for i in range(3): x = np.zeros(int(.35 * SR)); add(x, modes(.1, [380, 820, 1700], .012, jit=.3), .01, 1); add(x, lp(N(.05), 700) * env(int(.05 * SR), .001, .010), .01, 3); add(x, bp(N(.12), 1200, 6000) * env(int(.12 * SR), .004, .025), .02, .8); save(f'peck{i}', x, .75)
    for i in range(2): d = .55 + .2 * i; x = np.zeros(int((d + .2) * SR)); n = int(d * SR); r = (A.R.rand(n) < np.linspace(.004, .018, n)) * A.R.randn(n); add(x, bp(r, 900, 6500) * 6 + .4 * bp(A.R.randn(n), 1500, 6000) * np.linspace(.2, 1, n), 0); save(f'cloth_rip{i}', x, .7)
    x = np.zeros(int(1.1 * SR)); add(x, bp(N(.4), 250, 3000) * np.exp(-((T(.4) - .12) / .06) ** 2), 0, 1.4); add(x, rustle(.35), .1, 1); add(x, lp(N(.2), 500) * env(int(.2 * SR), .003, .04), .62, 2); save('hat_off', x, .7)
    for i in range(4): x = np.zeros(int(.5 * SR)); add(x, wood(.20, [510 + 30 * i, 980, 1720, 2900], .022), .00, 1); add(x, wood(.20, [560, 1130 + 40 * i, 2100], .018), .045, .7); add(x, hp(N(.01), 1500) * env(int(.01 * SR), .0002, .0015), 0, 2); save(f'clap{i}', x, .85)

def motor(sec, rpm, load):
    """An old four with a hole in the silencer."""
    n = int(sec * SR); t = np.arange(n) / SR; f = np.interp(t, np.linspace(0, sec, len(rpm)), rpm) / 60 * 2 * (1 + .012 * lp(A.R.randn(n), 6) * 200); ph = np.cumsum(f) / SR; hit = np.diff(np.floor(ph), prepend=0) > 0; h = hit * (.75 + .5 * A.R.rand(n)); m = int(.09 * SR); tb = np.arange(m) / SR
    b = sum(np.sin(2 * np.pi * F * tb + p) * np.exp(-tb / d) * g for F, d, g, p in ((52, .040, 1.2, 0), (96, .026, 1., 1), (187, .016, .6, 2), (410, .009, .35, 3), (960, .005, .18, 1))); x = fftconvolve(h, b)[:n]; g = np.interp(t, np.linspace(0, sec, len(load)), load); x = x / np.abs(x).max(); return np.tanh(x * (1.2 + 1.6 * g)) * (.5 + .5 * g) + .12 * bp(A.R.randn(n), 200, 2600) * g + .05 * np.sin(2 * np.pi * np.cumsum(f * 7.3) / SR) * g
def truck():
    A.R = np.random.RandomState(305)
    s = 4.; x = motor(s + .5, [640, 640], [.12, .12]); k = int(.5 * SR); x[:k] = x[:k] * np.linspace(0, 1, k) + x[-k:] * np.linspace(1, 0, k); save('truck_idle_loop', x[:int(s * SR)], .6)
    x = np.zeros(int(4 * SR)); t = T(1.1); add(x, (np.sin(2 * np.pi * 86 * t) + .6 * np.sin(2 * np.pi * 173 * t)) * (1 + .6 * np.sin(2 * np.pi * 7.5 * t)) * .5 + .25 * bp(N(1.1), 300, 1800), .1, .5); add(x, motor(2.7, [300, 1500, 900, 660], [.6, .9, .3, .12]), 1.15); save('truck_start', x, .8)
    d = 9; save('truck_go', motor(d, [660, 1500, 2200, 1500, 2300, 2500, 1700, 2200, 2100], [.2, .8, .9, .3, .8, .8, .3, .6, .5]) * np.linspace(1, .75, int(d * SR)), .85)
    d = 5; save('truck_come', motor(d, [2400, 2700, 2600, 1800, 1100, 680], [.8, .9, .8, .3, .2, .12]) + np.pad(bp(N(1.0), 300, 2500) * np.exp(-((T(1.) - .4) / .2) ** 2) * .7, (int(2.8 * SR), int(d * SR) - int(2.8 * SR) - len(T(1.0)))), .9)
    d = 8; save('truck_turn', motor(d, [660, 1250, 900, 700, 1300, 1100, 800, 660], [.15, .6, .3, .15, .6, .5, .2, .12]), .7); d = 12; save('truck_creep', motor(d, [640, 700, 690, 720, 700, 690, 700], [.12, .2, .18, .2, .18, .16, .15]), .55)
    d = 3.2; t = T(d); x = sum(np.tanh(2.2 * np.sin(2 * np.pi * f * t + .3 * np.sin(2 * np.pi * 3 * f * t))) for f in (349, 440)); x = bp(x, 300, 3400) * cl(t / .02) * cl((d - t) / .05); save('horn', wet(np.concatenate([x, np.zeros(int(.8 * SR))]), 1.5, .22, 2600), .95)
    x = np.zeros(int(1.2 * SR)); add(x, modes(.5, [92, 164, 311, 590], .06, jit=.3), .02, 1.6); add(x, modes(.3, [810, 1490, 2600], .015, jit=.4), .0, .8); add(x, lp(N(.2), 400) * env(int(.2 * SR), .002, .04), .02, 3); save('truck_door', x, .7)
def small():
    A.R = np.random.RandomState(306)
    x = np.zeros(int(3.6 * SR)); [add(x, lp(N(.16), 900) * env(int(.16 * SR), .012, .035) + .5 * bp(N(.16), 1500, 5000) * env(int(.16 * SR), .02, .03), .1 + .52 * k + .03 * A.R.randn(), rnd(.7, 1)) for k in range(6)]; save('soil_steps', x, .5)
    x = np.zeros(int(3.5 * SR)); add(x, modes(3.2, [523, 1046 * 1.19, 1046 * 1.5, 1046 * 2.02, 1046 * 2.9], .9, jit=.02), 0); save('school_bell', wet(x, 2, .2, 3000), .5)

def peck(hard=1.):
    """A beak on a plank."""
    x = wood(.22, [rnd(330, 470), rnd(760, 980), rnd(1500, 1900), rnd(2700, 3300)], rnd(.020, .034)); add(x, hp(N(.012), 2200) * env(int(.012 * SR), .0002, .0022), 0, 1.3 * hard); return x
def tin(hard=1.): x = modes(.5, [rnd(420, 700), rnd(900, 1300), rnd(1700, 2300), rnd(3100, 4100), rnd(5200, 6400)], rnd(.05, .12), jit=.3); add(x, hp(N(.01), 3000) * env(int(.01 * SR), .0002, .002), 0, 1.2 * hard); return x
def chirp(d, f0): t = T(d); return np.sin(2 * np.pi * np.cumsum(f0 * (1 + .35 * np.sin(np.pi * t / d) - .3 * t / d) * (1 + .10 * np.sin(2 * np.pi * rnd(30, 70) * t))) / SR) * np.sin(np.pi * t / d) ** .6
def crack(sec, seed): x = np.zeros(int(sec * SR)); [add(x, bp(N(.03), rnd(500, 1500), rnd(2500, 7000)) * env(int(.03 * SR), .0003, rnd(.002, .008)), rnd(0, 1) ** 1.8 * sec * .5, rnd(.3, 1.4)) for k in range(26)]; add(x, wood(.3, [180, 420, 900], .04), 0, 2.2); return x
def glass(d, f0): return modes(d, [f0 * k for k in (1, 1.51, 2.27, 2.9, 3.7)], d * .16, jit=.4)

def ending():
    """What a beak does, and what you do."""
    A.R = np.random.RandomState(777)
    for i in range(2):
        n = int(.9 * SR); x = np.zeros(n); t = T(.14); add(x, np.sin(2 * np.pi * (95 - 180 * t) * t) * env(len(t), .001, .035), .0, 3.); add(x, hp(N(.010), 1800) * env(int(.010 * SR), .0002, .002), 0, 1.6)
        for k in range(9): m = int(rnd(.02, .07) * SR); add(x, bp(A.R.randn(m), rnd(300, 700), rnd(1500, 4200)) * np.hanning(m), .012 + rnd(0, .30) * (k / 9.) ** .7, rnd(.5, 1.5))
        for k in range(5): add(x, chirp(rnd(.02, .05), rnd(260, 620)) * .5, .05 + .05 * k, rnd(.3, .9))
        save(f'eye{i}', np.tanh(x * 1.1), .98)
    for i in range(2):
        s = [1.5, 2.6][i]; n = int(s * SR); t = np.arange(n) / SR; e = np.clip(t / .05, 0, 1) * np.exp(-np.maximum(t - .34, 0) / .07) + .55 * np.clip((t - .62) / .1, 0, 1) * np.exp(-np.maximum(t - .8, 0) / (.35 + .4 * i)) * (1 + .5 * np.sin(2 * np.pi * 8.5 * t)); w = A.R.randn(n); x = sum(g * bp(w, f * .85, f * 1.15) for f, g in ((560, 1.), (1080, 1.1), (2500, .8), (3600, .4))) * e; v = np.cumsum(170 + 60 * np.exp(-t * 5) - 25 * t + 5 * np.sin(2 * np.pi * 7 * t)) / SR; x += .30 * bp(np.where(v % 1 < .3, 1., -.4), 300, 1900) * np.clip((t - .60) / .06, 0, 1) * np.exp(-np.maximum(t - .75, 0) / (.2 + .35 * i)); save(f'gasp{i}', x, .8)
    s = 6; t = T(s); save('ringing', (np.sin(2 * np.pi * 5230 * t) + .6 * np.sin(2 * np.pi * 5247 * t) + .10 * lp(N(s), 200) * 8) * np.clip(t / .02, 0, 1) * np.exp(-t / 2.2), .25)

def siege():
    """Inside the hut."""
    A.R = np.random.RandomState(311)
    for i in range(3): x = np.zeros(int(1.1 * SR)); t = T(.4); add(x, np.sin(2 * np.pi * (62 + 8 * i) * t) * env(len(t), .003, .06), .02, 3.2); add(x, wood(.5, [96 + 9 * i, 210, 390, 640], .06), .02, 1.9); add(x, wood(.3, [240, 520, 1100], .03), .09 + .02 * i, .8); add(x, flap(.5, 10, .8, .2, .07), .04, .8); save(f'thump{i}', wet(x, .35, .15, 3000), .95)
    for i in range(4): x = np.zeros(int(.6 * SR)); [add(x, peck(1.2), .01 + rnd(.10, .14) * k, 1. - .15 * k) for k in range(1 + i % 3)]; save(f'peckw{i}', wet(x, .3, .12, 4500), .85)
    s = 11; x = np.zeros(int(s * SR))                                                            # hundreds of beaks at the wood, in bursts
    for i in range(150):
        at, g, q = rnd(0, s), rnd(.10, .8) ** 1.4, rnd(.045, .13)
        for k in range(A.R.randint(2, 8)): at_loop(x, peck(rnd(.5, 1.2)), at + k * q, g)
    for i in range(24): at_loop(x, lp(caw(rnd(.14, .3), rnd(430, 700)), 1500), rnd(0, s), rnd(.1, .3))
    x += .10 * loopnoise(s, 90, 500); save('peck_loop', np.tanh(x * .5), .9)
    s = 9; x = np.zeros(int(s * SR))                                                             # claws and beaks on corrugated iron
    for i in range(130): at_loop(x, tin(rnd(.4, 1)), rnd(0, s), rnd(.05, .55) ** 1.5)
    for i in range(170): at_loop(x, bp(N(rnd(.03, .16)), 1800, 6800) * .5, rnd(0, s), rnd(.05, .4))
    save('tin_loop', np.tanh(x * .8), .6)
    for i in range(3): x = crack(.9, i); add(x, peck(1.5), 0, 1.6); save(f'splint{i}', wet(x, .3, .10, 6000), .9)
    for i in range(3): x = np.zeros(int(.5 * SR)); [add(x, glass(.16, rnd(1900, 2300)) + .5 * np.pad(hp(N(.004), 3000), (0, int(.16 * SR) - int(.004 * SR))), .01 + .13 * k, 1 - .2 * k) for k in range(1 + i)]; save(f'glass_tap{i}', x, .55)
    for i in range(2): x = np.zeros(int(.9 * SR)); [add(x, hp(N(.02), 2500) * env(int(.02 * SR), .0002, .003), rnd(0, 1) ** 2 * .35, rnd(.4, 1.3)) for k in range(12)]; add(x, glass(.4, 1500), 0, .8); save(f'glass_crack{i}', wet(x, .3, .12, 7000), .8)
    x = np.zeros(int(2.8 * SR)); add(x, hp(N(.25), 900) * env(int(.25 * SR), .0005, .05), 0, 2.4); [add(x, glass(rnd(.1, .5), rnd(1600, 5200)), rnd(0, 1) ** 2.2 * 1.6, rnd(.12, .7)) for k in range(120)]; add(x, flap(1., 9, 1, .4, .08), .08, 1.2); add(x, caw(.3, 700, 1.4, 1.3), .15, .8); save('glass_smash', wet(np.tanh(x), .35, .12, 8000), .98)
    n = int(4.2 * SR); x = np.zeros(n)                                                             # something in the flue, and what it dislodges
    [add(x, bp(N(.12), 300, 1500) * np.hanning(int(.12 * SR)), rnd(0, 3.2), rnd(.1, .7)) for k in range(34)]; [add(x, flap(rnd(.2, .5), 13, .5, .3, .05), rnd(.4, 3.0), rnd(.2, .6)) for k in range(9)]; x += bp(A.R.randn(n), 900, 5200) * np.exp(-((np.arange(n) / SR - 2.5) / .7) ** 2) * .7; save('soot', wet(x, .9, .5, 1800), .8)
    s = 7; x = .2 * loopnoise(s, 120, 600); [at_loop(x, flap(rnd(.3, 1.1), rnd(11, 15), .8, .4, .045), rnd(0, s), rnd(.2, .8)) for k in range(46)]; [at_loop(x, chirp(rnd(.03, .09), rnd(2600, 4600)), rnd(0, s), rnd(.05, .3)) for k in range(70)]; d = int(.0046 * SR); y = x + .75 * np.roll(x, d) + .5 * np.roll(x, 2 * d) + .35 * np.roll(x, 3 * d); save('flue_loop', lp(y, 2600), .8)
    x = np.zeros(int(4.5 * SR)); t = T(1.2); add(x, bp(N(1.2), 60, 900) * env(len(t), .05, .3), 0, 4.0); [add(x, flap(rnd(.5, 1.6), rnd(12, 17), 1., .3, .045), rnd(0, 2.2), rnd(.2, .7)) for k in range(90)]; [add(x, chirp(rnd(.04, .14), rnd(2300, 5200)), rnd(.05, 3.4), rnd(.15, .6)) for k in range(150)]; [add(x, bp(N(.03), 600, 5000) * env(int(.03 * SR), .001, .008), rnd(0, 1.2), rnd(.3, 1)) for k in range(30)]; save('burst', wet(np.tanh(x * .5), .4, .16, 5000), .98)
    s = 9; x = .35 * loopnoise(s, 140, 1100)                                                      # and in the room with you
    for i in range(80): at_loop(x, flap(rnd(.6, 2.), rnd(11, 16), rnd(.2, 1), rnd(.2, 1), .045), rnd(0, s), rnd(.2, .8))
    for i in range(210): at_loop(x, chirp(rnd(.04, .16), rnd(2100, 5400)), rnd(0, s), rnd(.08, .42))
    for i in range(16): at_loop(x, flap(rnd(.6, 1.4), rnd(6, 9), 1, .5, .085), rnd(0, s), rnd(.4, 1.))
    for i in range(22): at_loop(x, caw(rnd(.14, .34), rnd(520, 820), 1.4, 1.2), rnd(0, s), rnd(.15, .5))
    w = np.tile(x, 2); w = wet(w, .4, .22, 5000)[len(x):2 * len(x)]; save('inside_loop', np.tanh(w * .5), .95)
    x = np.zeros(int(5.2 * SR)); [add(x, lp(N(.10), 900) * env(int(.10 * SR), .004, .03) * 5 + bp(N(.10), 900, 4000) * env(int(.10 * SR), .01, .02), .05 + .30 * k, rnd(.7, 1.)) for k in range(11)]; [add(x, flap(rnd(.4, 1.), 8, 1, .3, .08), rnd(0, 3.2), rnd(.4, .9)) for k in range(12)]; [add(x, caw(rnd(.18, .32), rnd(520, 760), 1.4), rnd(0, 3.1), rnd(.3, .7)) for k in range(12)]
    n = int(3.45 * SR); x[:n] = x[:n]; x[n:] = lp(x, 500)[n:] * .5; y = np.zeros(len(x)); add(y, wood(.8, [74, 150, 290, 520], .09), 3.42, 6.); add(y, lp(N(.08), 1200) * env(int(.08 * SR), .001, .02), 3.42, 5.); add(y, modes(.4, [900, 2100, 3300], .02, jit=.3), 3.62, 1.2); save('run_in', wet(np.tanh(x * .6) + np.tanh(y * .6), .35, .12, 3500), .98)
    x = np.zeros(int(1. * SR)); add(x, wood(.5, [160, 330, 700, 1300], .05), .02, 1.6); add(x, modes(.3, [1200, 2600, 4100], .03, jit=.3), .02, .6); add(x, wood(.4, [190, 400, 820], .04), .13, 1.2); save('bar_in', wet(x, .3, .12, 4000), .8)
    x = np.zeros(int(1.6 * SR)); add(x, hp(N(.12), 1500) * env(int(.12 * SR), .0005, .03), 0, 1.8); [add(x, glass(rnd(.08, .3), rnd(2400, 5600)), rnd(0, 1) ** 2 * .8, rnd(.2, .6)) for k in range(30)]; add(x, modes(.5, [310, 720, 1450], .06, jit=.3), .01, 1.4); add(x, lp(N(.6), 500) * env(int(.6 * SR), .02, .18), .05, 1.6); save('lamp_out', x, .85)
    s = 8; x = .30 * loopnoise(s, 60, 260) * np.maximum(1 + .4 * slow(s, 3), 0); [at_loop(x, bp(N(.02), rnd(600, 1600), rnd(2600, 7000)) * env(int(.02 * SR), .0002, rnd(.001, .004)), rnd(0, s), rnd(.1, 1.) ** 2 * 2) for k in range(70)]; save('fire_loop', x, .5)
    x = np.zeros(int(2.2 * SR)); t = T(1.3); f = 190 + 130 * np.sin(np.pi * t / 1.3) + 30 * np.sin(2 * np.pi * 5 * t); saw = np.cumsum(f) / SR % 1; add(x, bp(np.where(saw < .06, 1, 0) - .06, 300, 2600) * np.sin(np.pi * t / 1.3) ** .5, .02, 2.2); add(x, wood(.5, [110, 230, 480], .06), 1.35, .9); save('hut_door', wet(x, .4, .16, 3600), .7)
    x = np.zeros(int(1.3 * SR)); t = T(.7); f = 330 + 210 * np.sin(np.pi * t / .7); saw = np.cumsum(f) / SR % 1; add(x, bp(np.where(saw < .08, 1, 0) - .08, 400, 3200) * np.sin(np.pi * t / .7) ** .5, .02, 1.3); add(x, wood(.4, [170, 350, 700], .05), .75, 1.); save('shutter', wet(x, .35, .12, 4000), .6)
    x = np.zeros(int(2.6 * SR)); t = T(2.4); r = np.cumsum(np.maximum(13 * (1 - t / 1.5), 1.5)) / SR; add(x, (lp(N(2.4), 260) * 5) * np.maximum(np.sin(2 * np.pi * r), 0) ** 2 * cl((1.6 - t) / .4), 0, 1.); add(x, glass(.4, 1700), 1.2, .5); save('engine_dies', lp(np.tanh(x), 900), .7)

if __name__ == '__main__':
    for k in sys.argv[1:] or ['air', 'wings', 'calls', 'claws', 'truck', 'small', 'siege', 'ending']: globals()[k]()
