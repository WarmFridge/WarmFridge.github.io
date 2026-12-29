#!/usr/bin/env python3
"""Every sound in "Don't Let It Rattle You" that is not Wes: the swamp at night, a zipper tooth by tooth, scales on nylon, a rattle, and the inside of a snake.
Usage: python3 tools/build_snake_real.py [night zipper rattle scales big inside wes torch]"""
import sys
import numpy as np
from real import *
def swell(x, pts): t = np.arange(len(x)) / SR; return x * np.interp(t, *zip(*pts))
def rough(s, lo, hi, slow=.5, deep=.6, seed=1):
    """Air: hiss between two pitches that comes and goes."""
    r = np.random.RandomState(seed); n = int(s * SR); x = lp(hp(r.randn(n), lo), hi); g = np.interp(np.arange(n) / SR, np.arange(0, s + slow, slow), 1 - deep * r.rand(len(np.arange(0, s + slow, slow)))); return x * g
def night():
    s = 22; a = ring(np.tile(clean(raw(344118)[int(.3 * SR):int(12.4 * SR)], .3, 1.0), 3), s, 2.); a = a / loud(a) * .25; b = ring(np.tile(cut(118998, .4, 24., .94, a=.3, d=.3), 1), s, 2.); c = ring(np.tile(cut(399797, .4, 17.5, .9, a=.3, d=.3), 2), s, 3.)
    save('sn_night_loop', lp(.55 * a + .8 * b + .45 * c, 5200, 1), -10.); save('sn_still_loop', lp(ring(rough(14, 90, 700, .9, .5, 3), 11, 2.) * .10 + .25 * ring(np.tile(cut(399797, 2., 14., .55, a=.3, d=.3), 1), 11, 2.), 900, 1), -24.)
    s = 15; f = ring(cut(400900, 1., 22., .92, tidy=True, a=.2, d=.3), s, 2.); save('sn_fire_loop', lp(f, 4200, 1), -12.)
def zipper():
    r = np.random.RandomState(3); k = [(97573, .10), (97573, .34), (97573, .58), (97573, .72), (393458, .55), (393458, .80)]
    for i, (c, a) in enumerate(k): x = zeros(.10); add(x, cut(c, a, .030, r.uniform(.92, 1.08), a=.0006, d=.016), 0, 1.); save(f'sn_tooth{i}', x, -11.)
    x = zeros(2.6); add(x, swell(cut(429401, .64, 1.72, .95, tidy=True, a=.02, d=.1), ((0, .5), (.4, 1), (1.8, .7))), 0, 1.); add(x, cut(97171, 4.0, .9, .8, tidy=True, a=.1, d=.4), 1.5, .5); save('sn_door', lp(x, 6500, 1), -3.)
    x = zeros(1.4); add(x, cut(97171, 11.72, 1.0, .80, tidy=True, a=.03, d=.4), 0, 1.); add(x, low(70, .06, .3), .30, .5); save('sn_flap', x, -6.)
def rattle():
    a, b = cut(387215, 3.80, 1.72, 1., tidy=True, a=.05, d=.05), cut(387215, .20, 1.42, 1., tidy=True, a=.05, d=.05); n = int(.09 * SR); w = np.linspace(0, 1, n); z = a.copy()
    for q in (b, a, b): z = np.concatenate([z[:-n], z[-n:] * (1 - w) + q[:n] * w, q[n:]])
    save('sn_rattle_loop', ring(z, 5.0, .4), -3.); x = zeros(1.9); add(x, swell(b, ((0, .0), (.10, .5), (.5, 1), (1.42, .9))), 0, 1.); save('sn_rattle_on', x, -4.)
    x = zeros(1.1); t = np.arange(int(1.0 * SR)) / SR; add(x, a[:len(t)] * np.interp(t, (0, .3, 1.), (1, .7, 0)) ** 1.5 * (.5 + .5 * np.sign(np.sin(2 * np.pi * (26 * t - 11 * t * t))) * step_(t)), 0, 1.); save('sn_rattle_off', x, -5.)
    for i, (k, at, d, by) in enumerate(((343928, .16, .70, .92), (241562, .12, .90, .85), (406089, .55, 1.6, .95))): save(f'sn_hiss{i}', cut(k, at, d, by, tidy=True, a=.05, d=.25), -6.)
    x = zeros(1.1); add(x, cut(241562, .15, .35, 1.25, tidy=True, a=.004, d=.1), 0, .8); add(x, cut(97167, 7.98, .4, 1.3, tidy=True, a=.002, d=.1), .02, .9); add(x, cut(249931, 1.51, .2, .8, a=.0008), .06, .9); save('sn_strike', x, 1.)
def step_(t): return np.clip((t - .35) / .3, 0, 1) * .9
def scales():
    src = [(97167, 3.9, 2.0), (97171, 4.05, 2.3), (97167, 1.2, 1.2), (190463, 5.35, 1.7), (97171, 11.8, 1.5)]
    for i, (k, a, d) in enumerate(src): save(f'sn_slide{i}', swell(lp(hp(cut(k, a, d, .80, tidy=True, a=.25, d=.5), 350), 4200, 1), ((0, .3), (.8, 1), (d / .8, .2))), -13.)
    # one body moving over nylon: many small scales catching, never the same twice
    s = 9; x = np.zeros(int(s * SR)); r = np.random.RandomState(8)
    for i in range(26): k, a, d = src[r.randint(5)]; q = d * r.uniform(.4, .8); at_loop(x, hp(cut(k, a + r.rand() * (d - q), q, r.uniform(.62, .95), tidy=True, a=q * .35, d=q * .4), 500), r.uniform(0, s), r.uniform(.3, .9))
    save('sn_crawl_loop', lp(x, 4800, 1), -12.)
    # the same with an ear right on it
    y = np.zeros(int(7 * SR))
    for i in range(30): k, a, d = src[r.randint(5)]; q = d * r.uniform(.3, .6); at_loop(y, cut(k, a + r.rand() * (d - q), q, r.uniform(.45, .70), tidy=True, a=q * .35, d=q * .4), r.uniform(0, 7), r.uniform(.4, .9))
    n = np.arange(len(y)) / SR; y = y * (.72 + .28 * np.sin(2 * np.pi * 6 / 7 * n * 1.0) * np.sin(2 * np.pi * n * 23)) ; save('sn_ear_loop', hp(lp(y, 7000, 1), 140), -9.)
    for i, (k, a, d) in enumerate(((97171, 6.68, .36), (97167, 7.96, .50), (97171, 10.40, .28))): x = zeros(.8); add(x, cut(k, a, d, .75, tidy=True, a=.004, d=.15), 0, .9); add(x, low(95 - 12 * i, .045, .25), .0, 1.); save(f'sn_drop{i}', lp(x, 3000, 1), -2.)
    z = np.zeros(int(6.5 * SR))
    for i in range(120): k, a, d = src[r.randint(5)]; q = d * r.uniform(.15, .4); t = 5.6 * r.rand() ** 1.35; add(z, cut(k, a + r.rand() * (d - q), q, r.uniform(.8, 1.5), tidy=True, a=q * .2, d=q * .5), t, r.uniform(.3, .9) * np.interp(t, (0, .5, 3, 6), (.3, 1, .8, .1)))
    save('sn_leave', lp(z, 6000, 1), 1.)
def big():
    s = 12; x = np.zeros(int(s * SR)); r = np.random.RandomState(2)
    for i in range(20): k, a, d = [(97167, 3.9, 2.0), (97171, 4.05, 2.3), (190463, 5.35, 1.7), (97171, 11.8, 1.5)][r.randint(4)]; at_loop(x, lp(cut(k, a, d, r.uniform(.30, .42), tidy=True, a=.6, d=1.2), 1500, 1), r.uniform(0, s), r.uniform(.4, .9))
    x += .8 * ring(rough(s + 3, 30, 130, .8, .7, 6), s, 2.) * .4; save('sn_big_loop', hp(x, 45), -6.)
    x = zeros(4.6); add(x, lp(cut(97167, 3.9, 2.1, .46, tidy=True, a=.8, d=1.2), 900, 1), 0, 1.); add(x, low(41, .9, 2.6), .5, 1.2); add(x, cut(395562, 9.5, 1.3, .55, tidy=True, a=.3, d=.6), 1.1, .35); save('sn_root', x, 0.)
    for i, (k, a, d, by) in enumerate(((151892, 1.28, .74, .52), (128316, .2, 1.1, .42), (151892, .58, .9, .45), (97167, 1.2, 1.2, .40))): x = zeros(d / by + .3); add(x, lp(cut(k, a, d, by, tidy=True, a=.10, d=.4), 1700, 1), 0, 1.); add(x, low(52, .3, 1.0), .05, .6); save(f'sn_squeeze{i}', x, -1.)
    x = zeros(1.); add(x, lp(cut(144159, .155, .30, .62, a=.0006, d=.1), 1500, 1), 0, 1.); add(x, low(75, .05, .3), 0, .8); save('sn_rib', x, -3.)
    x = zeros(5.2); add(x, swell(cut(406089, .55, 3.9, .80, tidy=True, a=.7, d=1.4), ((0, .2), (1.6, 1), (4.8, .1))), 0, 1.); add(x, swell(lp(cut(406089, .55, 2.4, .5, tidy=True, a=.7, d=1.2), 1400, 1), ((0, .3), (2, 1), (4.6, .1))), .1, .8); save('sn_big_hiss', x, 0.)
def bits(n, s, by, hi, seed):
    r = np.random.RandomState(seed); x = zeros(s); q = [(328816, .46, .26), (328816, 9.08, .16), (328816, 9.42, .28), (328816, 4.90, .40), (402402, .02, .30), (328816, 5.84, .6), (328816, 12.26, .44)]
    for i in range(n): k, a, d = q[r.randint(len(q))]; add(x, lp(cut(k, a, d, r.uniform(*by), tidy=True, a=.01, d=d * .4), hi, 1), r.rand() * (s - 1.2), r.uniform(.3, 1.))
    return x
def inside():
    x = zeros(3.6); add(x, bits(9, 3.4, (.45, .75), 2600, 1), 0, 1.); add(x, lp(cut(151892, 1.28, .74, .32, tidy=True, a=.3, d=.8), 1200, 1), .3, .8); add(x, low(48, .5, 1.6), .5, .8); save('sn_gape', x, 0.)
    for i in range(5): x = bits(5, 1.9, (.40, .70), 1900, 10 + i); add(x, low(60 - 4 * i, .16, .6), .1, .9); add(x, lp(cut(128316, .2, .9, .40, tidy=True, a=.2, d=.6), 800, 1), 0, .5); save(f'sn_pull{i}', x, 1.)
    s = 12; x = ring(np.tile(bits(40, 14., (.35, .6), 1100, 30), 1), s, 1.5) * .6; n = np.arange(len(x)) / SR; g = np.maximum(np.sin(2 * np.pi * n / 4.0), 0) ** 2; x += .9 * lp(ring(rough(s + 3, 40, 420, .5, .5, 12), s, 2.), 420, 1) * (.25 + g) * .35
    for k in range(9): at_loop(x, low(44, .14, .7), k * s / 9, .8); at_loop(x, low(39, .12, .5), k * s / 9 + .30, .5)
    save('sn_in_loop', hp(lp(x, 1500, 1), 38), -6.)
def wes():
    st = [(395562, 2.22, .30), (395562, 5.60, .30), (335176, .64, .40), (335176, 2.10, .40), (335176, 4.62, .40)]
    for i, (k, a, d) in enumerate(st): x = zeros(.7); add(x, cut(k, a, d, .9, tidy=True, a=.02, d=.12, lo=160), 0, .8); add(x, low(80, .04, .2), .03, .6); save(f'sn_step{i}', lp(x, 3200, 1), -8.)
    # he runs: grass first, then water up to his knees, until you cannot hear him any more
    x = zeros(13.); r = np.random.RandomState(6); t = .1; i = 0; w = [(162892, 3.26, .5), (162892, 9.60, .4), (162892, 7.80, .4), (162892, 11.02, .5), (162892, 11.6, .5), (382649, 7.75, .5), (382649, 5.95, .5)]
    while t < 11.5:
        g = np.interp(t, (0, 2, 6, 11.5), (1, .8, .30, .03)); f = np.interp(t, (0, 3, 11), (4500, 2600, 700))
        if t < 2.3: k, a, d = st[i % 5]; add(x, lp(cut(k, a, d, 1.05, tidy=True, a=.005, d=.1, lo=160), f, 1), t, g); add(x, low(85, .03, .15), t, g * .5)
        else: k, a, d = w[r.randint(7)]; add(x, lp(cut(k, a, d, r.uniform(.85, 1.1), tidy=True, a=.02, d=.2), f, 1), t, g * r.uniform(.7, 1.))
        t += r.uniform(.29, .36) if t < 2.3 else r.uniform(.42, .56); i += 1
    save('sn_run', x, 0.); x = zeros(6.); t = .1
    while t < 4.6: k, a, d = w[r.randint(7)]; g = np.interp(t, (0, 4.6), (.15, 1)); add(x, lp(cut(k, a, d, r.uniform(.8, 1.05), tidy=True, a=.02, d=.2), np.interp(t, (0, 4.6), (700, 2600)), 1), t, g * r.uniform(.7, 1.)); t += r.uniform(.34, .46)
    save('sn_run_back', x, -1.)
def torch():
    x = zeros(.7); add(x, cut(249931, .69, .14, .9, a=.0006), .02, .9); add(x, cut(97171, 6.68, .3, .9, tidy=True, a=.005, d=.1), 0, .6); save('sn_torch_set', lp(x, 4000, 1), -8.)
    x = zeros(3.0); r = np.random.RandomState(4); add(x, cut(249931, 1.51, .2, .8, a=.0008), 0, 1.); add(x, low(90, .04, .2), 0, .8); t = .25; k = .16
    while t < 2.4: add(x, lp(cut(249931, .69, .06, r.uniform(.6, .8), a=.001, d=.03), 1500, 1), t, .5 * np.exp(-t * .7)); add(x, lp(cut(97171, 6.68, .3, .6, tidy=True, a=.05, d=.1), 1600, 1), t, .35 * np.exp(-t * .5)); t += k; k *= 1.16
    save('sn_torch_roll', x, -3.); x = zeros(.4); add(x, cut(249931, .69, .08, 1.6, a=.0005), 0, 1.); add(x, cut(249931, 1.51, .06, 1.8, a=.0005), .09, .6); save('sn_click', x, -10.)
if __name__ == '__main__':
    for f in sys.argv[1:] or ('night', 'zipper', 'rattle', 'scales', 'big', 'inside', 'wes', 'torch'): globals()[f]()
    credits()
