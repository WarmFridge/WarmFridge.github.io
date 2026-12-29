#!/usr/bin/env python3
"""Every sound in "It Never Rains..." that is not the machine's voice or the cartoon: a house, thunder, hail, water where it should not be, and the wind that takes the floor off.
Usage: python3 tools/build_storm_real.py [day thunder house hail flood still twister eye ending radio]"""
import os, sys
import numpy as np
from real import *
from scipy.ndimage import gaussian_filter1d
from scipy.signal import resample_poly
def swell(x, pts): t = np.arange(len(x)) / SR; return x * np.interp(t, *zip(*pts))
def rough(s, lo, hi, slow=.5, deep=.6, seed=1):
    """Air: hiss between two pitches that comes and goes."""
    r = np.random.RandomState(seed); n = int(s * SR); x = lp(hp(r.randn(n), lo), hi); g = np.interp(np.arange(n) / SR, np.arange(0, s + slow, slow), 1 - deep * r.rand(len(np.arange(0, s + slow, slow)))); return x * g

def day():
    s = 14; x = ring(cut(389739, 0., 9.2, .97, tidy=True, a=.2, d=.3), 8, .5); y = ring(cut(427435, 2., 21., 1., tidy=True, a=.4, d=.4), s, 2.); save('st_yard_loop', lp(np.tile(x, 2)[:len(y)] * .35 + y, 3200, 1), -12.)                                   # birds, through glass
    save('st_fan_loop', lp(ring(cut(219489, 2., 13., .55), 9, 1.5), 900, 1) * (1 + .22 * np.sin(2 * np.pi * np.arange(9 * SR) / SR * (18 / 9.))), -14.)
    x = zeros(4.2); f = cut(433998, 3., 2.2, 1., a=.05, d=.2); add(x, f, 0, .6); add(x, swell(cut(45198, 2., 1.5, .8, a=.03, d=.7), ((0, 1), (.5, .8), (1.9, 0))), 1.1, .9); add(x, low(52, .20, .7), 1.15, 1.); add(x, low(47, .16, .6), 1.38, .7); add(x, low(41, .14, .6), 1.72, .45); add(x, cut(249931, 1.51, .2, .7, a=.001), 2.3, .25); save('st_fridge_off', x, -3.)
    x = zeros(3.4); w = cut(219489, 2., 3.4, .55, a=.02, d=2.); add(x, lp(swell(w, ((0, 1), (3.3, 0))), 800, 1), 0, 1.); save('st_fan_stop', x, -13.)
    # A siren on a pole a few streets away. It winds up, turns round, and runs down; that is all such a thing does, so it can be worked out.
    n = int(17 * SR); t = np.arange(n) / SR; f = np.interp(t, (0, 5.5, 10.5, 17), (90, 452, 452, 120)); f = gaussian_filter1d(f, SR * .5); ph = 2 * np.pi * np.cumsum(f) / SR; y = sum(np.sin(ph * k) / k ** 1.25 for k in range(1, 7)) + .5 * np.sin(ph * 1.2 + 1); y *= np.interp(t, (0, 2.5, 5, 12, 17), (0, .5, 1, .9, 0)) * (.55 + .45 * np.sin(2 * np.pi * t * .21 - 1)); save('st_siren', wet(lp(y, 1500, 2), 2.8, .7, 1500), -9.)

def thunder():
    far = lambda k, a, d, by, hi: swell(lp(cut(k, a, d, by, a=.35, d=2.), hi, 2), ((0, .6), (1.2, 1), (d / by, .4)))
    save('st_far0', far(341945, 1.6, 8.6, .82, 520), -5.); save('st_far1', far(434155, .3, 8., .86, 700), -4.); save('st_far2', far(336314, 1.2, 6.5, .8, 480), -5.)
    save('st_mid0', lp(cut(253953, .7, 9., .94, a=.02, d=3.), 2600, 1), 1.); save('st_mid1', lp(cut(394959, .3, 7.5, .92, a=.02, d=3.), 2400, 1), 1.); save('st_mid2', lp(cut(243778, 1., 9.5, .92, a=.02, d=3.), 2300, 1), 1.)
    save('st_near0', cut(264826, 7.6, 8.5, .94, a=.004, d=3.), 4.); save('st_near1', cut(161491, .45, 9., .96, a=.004, d=3.), 4.); save('st_near2', cut(2689, .5, 7.5, .92, a=.004, d=3.), 4.)
    # The one that hits the house: a tick, the crack, the fuse box, and what falls down afterwards.
    x = zeros(8.5); add(x, cut(232841, 3.06, .10, 1.4, a=.0005, d=.02), 0, .5); add(x, cut(336314, 0., 7.2, .95, a=.0008, d=3.), .07, 1.15); add(x, cut(264826, 7.86, 3.4, .8, a=.0008, d=1.5), .075, .9); add(x, low(38, .5, 1.6), .08, 1.8); add(x, cut(109359, 1.04, .34, .7, a=.001), .11, .8); save('st_strike', x, 6.)
    x = zeros(2.6); add(x, cut(232841, 3.0, 1.5, .9, a=.001, d=.5), 0, 1.); add(x, cut(232841, 6.9, .6, 1.1, a=.001, d=.2), .25, .8); add(x, low(61, .08, .4), 0, 1.4); add(x, cut(249931, .69, .2, .55, a=.0006), .02, 1.); add(x, cut(163364, 1.70, .4, 1.4, tidy=True, a=.001), .05, .3); save('st_breaker', x, 1.)
    for i, (a, b) in enumerate(((3.1, .8), (6.95, .3), (5.3, .15))): x = zeros(1.); add(x, cut(232841, a, b, 1.05 + .1 * i, a=.0006, d=.05), 0, 1.); save(f'st_spark{i}', x, -4.)

def house():
    # A house by the sea in a winter gale, recorded at its windows, and nothing made up: this is how it sounds to be inside one.
    s = 18; n = int(s * SR); q = [ring(cut(k, .2, d, 1., a=.3, d=.4), w, 1.6) for k, d, w in ((182912, 14.8, 13), (182910, 10.6, 9), (182904, 7., 5.4), (182915, 7., 5.4), (361414, 20., 18))]; go = lambda x, by=0: np.roll(np.tile(x, 1 + n // len(x) + 1)[:n + 2 * SR], int(by * SR)); one = lambda x: x / np.std(x)
    save('st_gale_loop', ring(1. * one(go(q[0])) + .8 * one(go(q[1], 3)) + .7 * one(go(q[2], 1)) + .6 * one(go(q[3], 4)) + .5 * one(go(q[4])), s, 1.8), -1.)
    a, b, c, d = (ring(cut(k, at, sec, by, a=.4, d=.5), w, 1.8) for k, at, sec, by, w in ((344887, .3, 19., 1., 17), (113175, .2, 7.4, 1.06, 5.4), (45642, .3, 10.5, .94, 9), (400992, .3, 10., 1., 8))); save('st_howl_loop', ring(one(go(a)) + .55 * one(go(b)) + .30 * one(go(c, 2)) + .55 * one(go(d, 5)) + .5 * one(go(q[1], 6)), s, 1.8), -4.)
    save('st_rain_loop', ring(cut(398741, 1., 21.8, 1.), 14, 2.5) + .5 * ring(cut(54964, 0., 13., .8, a=.3, d=.3), 14, 1.), -6.)
    # The house leaning on its nails.
    for i, (k, a, d, by) in enumerate(((172407, .5, 3.4, .42), (175410, .02, 1.25, .38), (354104, .3, 1.4, .5), (172407, 4.1, .95, .36), (406093, 1.4, 1.9, .55))): x = zeros(d / by + 1.2); add(x, cut(k, a, d, by, tidy=True, a=.06, d=.4), 0, 1.); save(f'st_groan{i}', wet(lp(x, 1500, 1), 1.2, .35, 1500), 1.)
    for i, (a, d) in enumerate(((4.7, 1.3), (1.3, 1.1), (6.2, 1.2))): x = zeros(1.7); add(x, cut(51105, a, d, 1.12, a=.05, d=.5), 0, 1.); save(f'st_jars{i}', lp(x, 5200, 1), -7.)
    x = zeros(2.2); r = np.random.RandomState(4); [add(x, cut(248236, .61, .05, r.uniform(1.2, 2.6), a=.0006, d=.02), .05 + 1.7 * r.rand() ** 1.4, r.uniform(.05, .4)) for _ in range(70)]; add(x, rough(2., 1500, 6000, .2, .5, 8) * np.exp(-np.arange(2 * SR) / SR * 2.2) * .02, 0, 1.); save('st_dust', x, -12.)
    for i, (k, a, d, by) in enumerate(((128178, 3.87, .28, .5), (128178, 3.87, .28, .43))): x = zeros(1.6); add(x, cut(k, a, d, by, a=.0008), 0, 1.); add(x, low(66 - 8 * i, .09, .4), .0, 1.1); add(x, cut(249931, 1.51, .26, .6, a=.0008), .012, .5); save(f'st_slam{i}', wet(lp(x, 2600, 1), 1.1, .38, 2000), 3.)
    x = zeros(1.6); add(x, cut(328760, 9.3, .5, .8, tidy=True, a=.01, d=.1), 0, .3); add(x, cut(249931, .69, .16, .8, a=.0006), .30, .8); save('st_unlatch', x, -5.)

ICE = ((406071, .0, .28), (406073, .0, .24), (406074, .0, .36), (406076, .0, .36), (380279, .175, .13), (380273, .0, .30))      # real lumps of ice, let go of over something hard
def hail():
    """Hail on a roof, as it was recorded, three times over so that it is as thick as it gets; and out of the same storm and a bag of ice, the ones that hit close by. No two hits next to each other are the same one."""
    s = 14; r = np.random.RandomState(9); a = cut(232288, .4, 16.8, 1., a=.2, d=.2); b = cut(232288, .4, 16.8, .84, a=.2, d=.2); c = cut(232288, .4, 16.8, 1.13, a=.2, d=.2)
    x = ring(a, s, 1.2); x = x + .9 * np.roll(ring(b, s, 1.2), int(4.7 * SR)) + .6 * np.roll(ring(c, s, .8)[:len(x)], int(9.1 * SR)); x = hp(x, 90, 1); x /= np.std(x)
    last = -1
    for _ in range(150):
        i = r.randint(len(ICE)); i = (i + 1) % len(ICE) if i == last else i; last = i; k, at, d = ICE[i]; y = cut(k, at, min(d, .16), r.uniform(.80, 1.25), a=.0004, d=.05); y = lp(y, r.uniform(2600, 9000), 1); at_loop(x, y / np.abs(y).max(), r.uniform(0, s), 1.2 + 5.5 * r.rand() ** 3)
    save('st_hail_loop', np.tanh(x / 9) * 9, 1.)
    for i, (k, at, d) in enumerate(ICE): x = zeros(.6); add(x, cut(k, at, d, 1. - .03 * i, a=.0003, d=.08), 0, 1.); save(f'st_stone{i}', x, -3.)
    x = zeros(1.2); add(x, cut(173591, 0., .25, 1.1, tidy=True, a=.0006, d=.1), 0, .8); add(x, cut(406073, 0., .24, .8, a=.0003, d=.06), 0, .9); save('st_pane_crack', x, -2.)
    x = zeros(2.8); add(x, cut(163364, 3.72, 1.1, .92, tidy=True, a=.001, d=.3), 0, 1.); add(x, cut(173609, .2, 1.7, .95, tidy=True, a=.001, d=.4), .05, .7); save('st_pane_break', x, 2.)

def flood():
    save('st_gurgle', wet(cut(190594, 7.3, 3.4, .72, a=.03, d=.5), .8, .2, 2400), 0.); save('st_burp', cut(222878, 14.8, 4.2, .74, a=.03, d=.9), 0.); save('st_burp1', cut(184304, 9.0, 4.0, .74, a=.05, d=.9), -1.)
    save('st_seep_loop', ring(cut(275468, 1., 20.5, 1.05, a=.3, d=.3), 13, 2.5), -7.)
    a = ring(cut(323397, .2, 13.4, .92, a=.2, d=.2), 11, 2.); b = ring(cut(379906, 1., 26., .86, a=.3, d=.3), 11, 3.); save('st_stairs_loop', a + .8 * b, -1.)
    a = ring(cut(383732, 1., 23., .8, a=.3, d=.3), 13, 3.); save('st_pour_loop', a + .6 * ring(cut(348820, 1., 21., .7, a=.3, d=.3), 13, 3.), 0.)
    save('st_fill_loop', ring(lp(cut(143246, .9, 11.2, .62, a=.3, d=.3), 1500, 1), 12, 2.5) + .7 * ring(lp(cut(383732, 2., 20., .5, a=.3, d=.3), 420, 2), 12, 2.5), -3.)
    x = zeros(5.5); add(x, cut(163364, 3.72, 1.2, .85, tidy=True, a=.001, d=.4), 0, .9); add(x, cut(173609, .2, 1.7, .85, a=.001, d=.4), .04, .7); add(x, cut(316744, 0., 1.6, .55, a=.004, d=.6), .10, 1.2); add(x, swell(cut(383732, 5., 4.6, .8, a=.08, d=1.4), ((0, 1), (2, .8), (5, .3))), .15, .9); add(x, low(44, .4, 1.2), .08, 1.2); save('st_burst', x, 5.)
    x = zeros(5.); add(x, cut(354104, 2.2, .6, .5, tidy=True, a=.001), 0, .8); [add(x, cut(128178, 3.87, .28, q, a=.0008), t_, g) for t_, q, g in ((.18, .40, .9), (.33, .55, .7), (.42, .34, 1.), (.71, .6, .5))]; add(x, cut(316744, 0., 1.6, .5, a=.004, d=.6), .35, 1.1); add(x, cut(383732, 9., 3.8, .75, a=.1, d=1.5), .3, .8); add(x, low(36, .5, 1.4), .2, 1.4); save('st_wall_go', x, 5.)
    x = zeros(.9); add(x, cut(175410, .02, .25, 1.5, tidy=True, a=.002, d=.05), 0, .6); add(x, cut(249931, .69, .16, 1.7, a=.0004), .16, 1.); t = T(.6); add(x, np.sin(2 * np.pi * 2870 * t) * np.exp(-t * 9) + .6 * np.sin(2 * np.pi * 4410 * t) * np.exp(-t * 14), .165, .10); save('st_nail', x, 0.)
    for i, (k, a, d, by) in enumerate(((382649, 7.75, .95, .8), (382649, 5.95, .95, .74), (382649, 4.1, .95, .82), (382649, 2., 1.3, .7), (162892, 11.0, 1.4, .8))): save(f'st_slosh{i}', wet(cut(k, a, d, by, tidy=True, a=.02, d=.3), .8, .16, 2600), -1.)
    for i, (a, d, by) in enumerate(((.05, .5, 1.15), (4.15, .5, 1.25), (6.0, .45, 1.2), (1.1, .25, 1.05))): save(f'st_dip{i}', cut(382649, a, d, by, tidy=True, a=.008, d=.2), -7.)

def still():
    s = 15; x = zeros(s); r = np.random.RandomState(3)
    for k in range(26): at_loop(x, wet(cut(275468, (.44, 11.78, 7.44, 12.44, 8.70)[k % 5], .16, r.uniform(1.2, 2.1), a=.001, d=.05, tidy=True), 1.4, .5, 3000), k * s / 26 + r.uniform(-.2, .2), r.uniform(.12, .6))
    y = ring(lp(cut(235625, .3, 7.4, .6, tidy=True, a=.3, d=.4), 1200, 1), 7.5, 1.6); save('st_still_loop', x + .16 * np.tile(y, 2)[:len(x)], -13.)
    for i, (by, g) in enumerate(((.55, 1.), (.72, .8), (.45, .9))): x = zeros(1.1); add(x, lp(cut(128178, 3.87, .22, by * 1.5, a=.002, d=.05), 900, 1), 0, g); add(x, cut(235625, 4.94, .2, .8, tidy=True, a=.01), .05, .4); save(f'st_knock{i}', x, -8.)

def twister():
    s = 15; tr = ring(cut(417660, 3.2, 6.6, .46, a=.3, d=.3), 11, 2.2); fr = ring(cut(434714, 2.2, 12.6, .62, a=.3, d=.3), s, 3.); n = int(s * SR); a = np.tile(tr, 2)[:n + 2 * SR]; w = np.r_[np.sin(np.linspace(0, np.pi / 2, SR)), np.ones(n - SR)]
    base = lp(ring(a, s, 1.5), 1100, 1) + .8 * lp(fr, 900, 1); air = ring(hp(cut(256862, 3., 21., .8, a=.4, d=.5), 28), s, 2.5); save('st_train_loop', base / np.std(base) + .9 * air / np.std(air), 4.)
    # Real wind again, the hardest there is: it tears at the microphone, and it howls over an opening.
    one = lambda x: x / np.std(x); go = lambda x, by=0: np.roll(np.tile(x, 2 + n // len(x))[:n + 2 * SR], int(by * SR)); g = ring(cut(27738, 1.2, 6.2, .92, tidy=True, a=.3, d=.4), 5., 1.2); h = ring(cut(344887, 4., 15., 1.28, a=.3, d=.4), 10, 1.5); u = ring(cut(182904, .3, 6.6, 1.2, a=.3, d=.4), 4.6, .8); v = ring(hp(cut(417998, 1., 13.5, 1.1, a=.3, d=.4), 60), 10.5, 1.6)
    save('st_scream_loop', ring(one(go(g)) + .7 * one(go(h, 3)) + .7 * one(go(u, 1)) + .5 * one(go(v, 6)), s, 1.6), 2.)
    for i, (k, a, d, by) in enumerate(((109359, 1.0, .5, .62), (354104, 2.2, .5, .5), (144890, .98, .3, .5), (109359, 0., .5, .5), (406093, 2.7, 1., .55), (354097, .46, .9, .5))):
        x = zeros(2.4); add(x, cut(k, a, d, by, tidy=True, a=.001, d=.15), 0, 1.); add(x, cut(175410, .1, .5, .7 + .06 * i, tidy=True, a=.01, d=.15), .02, .35); add(x, low(58 + 5 * i, .10, .4), .0, .8); save(f'st_rip{i}', x, 3.)
    x = zeros(6.5); r = np.random.RandomState(6)
    for k in range(34): q = ((109359, 1.0, .5), (354104, 2.2, .5), (144890, .98, .3), (406093, 2.7, 1.), (354097, .46, .9), (354104, 1.2, .4))[r.randint(6)]; add(x, cut(*q, r.uniform(.4, .75), tidy=True, a=.001, d=.15), 3.6 * r.rand() ** 1.2, r.uniform(.4, 1.))
    add(x, swell(cut(172407, .5, 3.4, .5, a=.1, d=1.), ((0, 1), (6, .3))), .1, .8); add(x, low(33, .9, 2.6), .2, 2.); add(x, cut(51105, 1.2, 3.2, .8, a=.05, d=1.), .8, .5); save('st_house_go', x, 7.)
    x = zeros(1.8); add(x, cut(175410, .02, .5, 1.3, tidy=True, a=.002), 0, .7); add(x, cut(109359, 1.04, .34, .8, a=.001), .10, 1.); add(x, cut(248236, .61, .1, .8, a=.0006), .12, .6); save('st_hinges_go', x, 4.)

def eye():
    s = 14; y = ring(cut(427435, 2., 21., 1.04, tidy=True, a=.4, d=.4), s, 2.); w = ring(lp(cut(235625, .3, 7.4, .7, tidy=True, a=.3, d=.4), 1800, 1), s / 2, 1.4); f = ring(lp(cut(417660, 3.2, 6.6, .3, a=.4, d=.4), 170, 2), s, 3.); save('st_eye_loop', y + .20 * np.tile(w, 2)[:len(y)] + .25 * f / np.std(f) * np.std(y), -9.)
    x = zeros(9.); a = cut(417660, .8, 5.2, .55, a=1., d=.2); add(x, swell(a, ((0, .1), (5, .5), (9, 1.6))), 0, 1.); add(x, swell(cut(182912, 1., 9., 1., a=.8, d=.1), ((0, .05), (5, .4), (9, 1.4))), 0, .9); add(x, swell(cut(344887, 2., 8.6, .85, a=.8, d=.1), ((0, 0), (5, .15), (9, 1.))), .2, .8); save('st_wall_comes', x, 6.)
    x = zeros(3.2); add(x, cut(175410, .02, 1.2, .6, tidy=True, a=.01, d=.2), 0, .7); add(x, cut(173591, 0., 1.6, .8, a=.001, d=.4), 1.05, .9); add(x, cut(316744, 0., 1.6, .55, a=.004, d=.6), 1.06, 1.2); add(x, low(40, .35, 1.), 1.05, 1.6); save('st_tv_falls', x, 6.)

def ending():
    save('st_horn_loop', ring(cut(83465, .5, 3.4, .93, a=.05, d=.05), 2.6, .5), -8.)                                                                      # the horn of a car that nobody is in, stuck
    x = zeros(1.5); add(x, cut(403646, .0, .8, .72, a=.0006, d=.2), .0, 1.3); add(x, cut(395423, .0, .5, .8, a=.0006, d=.1), .02, 1.1); add(x, cut(234237, 2.0, .7, .8, a=.002, d=.4), .05, 1.); add(x, low(58, .09, .5), .0, 2.2); add(x, cut(354097, .3, .5, 1.1, a=.001, d=.2), .0, .5); save('st_stab', x, 5.)
    x = zeros(1.2); add(x, cut(346299, 2.54, .85, .92, a=.0004, d=.25), 0, 1.4); add(x, cut(367624, .06, .6, .9, a=.0005, d=.2), .03, .8); add(x, low(44, .22, .7), 0, 2.6); add(x, cut(355052, .0, .6, .8, a=.001, d=.2), .02, .9); add(x, cut(403646, .0, .5, .6, a=.0006, d=.1), .04, .8); save('st_smash', x, 7.)
    x = zeros(1.6); add(x, cut(144159, .155, .42, .88, a=.0003, d=.12), 0, 1.5); add(x, cut(134025, .535, .56, .92, a=.0004, d=.15), .012, 1.1); add(x, cut(355052, .0, .6, .74, a=.0004, d=.2), .006, 1.1); add(x, cut(346695, .615, .5, .8, a=.0004, d=.3), .0, 1.5); add(x, cut(187136, .355, .5, .72, a=.0004, d=.3), .004, 1.); add(x, low(46, .20, .8), 0, 2.4); add(x, cut(160828, 6.84, .3, .8, a=.002, d=.15), .19, .5); save('st_crack', x, 7.)                      # you, and the ground

def forecast():
    """The other channel: a man who is pleased about the weather, and a tune under him that never gets anywhere."""
    from scipy.io import wavfile
    s = 21.; x = zeros(s); at = .5
    for k in ('st_fc1', 'st_fc2', 'st_fc3'): r, v = wavfile.read(os.path.join(os.environ['SPOKEN'], k + '.wav')); v = v.astype(float) / (32768 if v.dtype == np.int16 else 1); v = resample_poly(v, SR, r); v = v / np.abs(v).max(); add(x, v, at, 1.); at += len(v) / SR + .55
    n = int((at + .6) * SR); x = x[:n]; t = np.arange(n) / SR; bar = 1.72; tune = zeros(n / SR + 3)
    def bell(f, sec): q = np.arange(int(sec * SR)) / SR; return (np.sin(2 * np.pi * f * q) + .35 * np.sin(4 * np.pi * f * q) * np.exp(-q * 3) + .10 * np.sin(6 * np.pi * f * q) * np.exp(-q * 6)) * np.exp(-q * 1.5) * (1 + .25 * np.sin(2 * np.pi * 5.2 * q)) * np.minimum(1, q / .004)
    for i in range(int(n / SR / bar) + 1):
        for j, m in enumerate(((0, 4, 7, 11), (9, 12, 16, 19), (2, 5, 9, 12), (7, 11, 14, 17))[i % 4]): add(tune, bell(220 * 2 ** (m / 12), 2.4), i * bar + j * bar / 4, .16); add(tune, bell(220 * 2 ** (m / 12) * 2, 1.2), i * bar + j * bar / 4 + bar / 8, .05)
    y = x + .55 * tune[:n]; save('st_forecast_loop', bp(np.tanh(y * 1.4), 240, 4600), -6.)

def sharp():
    """Things with a point: past your ear, into the post, and glass."""
    for i, (k, at, sec, by) in enumerate([(394004, .42, .30, .80), (394004, 1.26, .26, .72), (394004, 2.02, .46, .78), (394004, .88, .26, .66)]): x = cut(k, at, sec / by, by, a=.02, d=.12); save('st_fly%d' % i, x + .5 * lp(x, 500), 0.)
    for i, (k, at, sec, by) in enumerate([(196562, .07, .70, .80), (196563, .21, .45, .78), (181679, .0, .9, .74)]): x = cut(k, at, sec / by, by, a=.002, d=.25); add(x, low(92, .12, .5), 0., .7); save('st_stick%d' % i, x, 1.)
    x = zeros(1.1); add(x, cut(127543, .05, .5, .9, a=.002, d=.2), 0., 1.); add(x, cut(203380, .0, .45, 1., a=.002, d=.2), .06, .7); add(x, cut(196563, .21, .4, .9, a=.002, d=.2), 0., .5); save('st_shatter', x, 0.)

def radio():
    save('st_crank_loop', ring(cut(395042, .1, 6.4, 1.3, tidy=True, a=.02, d=.05), 4.2, .35) + .6 * ring(cut(328760, .6, 5.3, 1.1, tidy=True, a=.05, d=.05), 4.2, .4), -7.)
    s = 9; x = rough(s + 2, 500, 3600, .22, .45, 31) * .10; r = np.random.RandomState(5); [add(x, cut(232841, 3.1 + r.rand(), .04, 1.5, a=.0004, d=.01), r.uniform(0, s), r.uniform(.05, .3)) for _ in range(40)]; save('st_static_loop', ring(x, s, 1.), -13.)
    x = zeros(.6); add(x, cut(249931, .69, .14, 1.3, a=.0005), 0, 1.); add(x, rough(.4, 600, 4000, .1, .3, 5) * .1, .05, .5); save('st_radio_on', x, -6.)
    x = zeros(.5); add(x, cut(249931, .69, .10, 1.9, a=.0005), 0, 1.); add(x, cut(249931, .69, .05, 2.5, a=.0004, d=.02), .085, .6); save('st_remote', x, -2.)
for f in sys.argv[1:] or ('day', 'thunder', 'house', 'hail', 'flood', 'still', 'twister', 'eye', 'ending', 'sharp', 'radio'): globals()[f]()
credits()
