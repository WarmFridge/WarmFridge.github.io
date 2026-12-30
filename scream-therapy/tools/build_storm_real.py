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
    for i, (k, a, d, by) in enumerate(((159645, .62, 1.15, .30), (273466, 1.3, 2.6, .42), (354104, .3, 1.4, .5), (159645, 5.30, .75, .28), (406093, 1.4, 1.9, .55))): x = zeros(d / by + 1.2); add(x, cut(k, a, d, by, tidy=True, a=.06, d=.4), 0, 1.); save(f'st_groan{i}', wet(lp(x, 1500, 1), 1.2, .35, 1500), 1.)
    for i, (a, d) in enumerate(((4.7, 1.3), (1.3, 1.1), (6.2, 1.2))): x = zeros(1.7); add(x, cut(51105, a, d, 1.12, a=.05, d=.5), 0, 1.); save(f'st_jars{i}', lp(x, 5200, 1), -7.)
    x = zeros(2.2); r = np.random.RandomState(4); [add(x, cut(248236, .61, .05, r.uniform(1.2, 2.6), a=.0006, d=.02), .05 + 1.7 * r.rand() ** 1.4, r.uniform(.05, .4)) for _ in range(70)]; add(x, rough(2., 1500, 6000, .2, .5, 8) * np.exp(-np.arange(2 * SR) / SR * 2.2) * .02, 0, 1.); save('st_dust', x, -12.)
    for i, (k, a, d, by) in enumerate(((128178, 3.87, .28, .5), (128178, 3.87, .28, .43))): x = zeros(1.6); add(x, cut(k, a, d, by, a=.0008), 0, 1.); add(x, low(66 - 8 * i, .09, .4), .0, 1.1); add(x, cut(249931, 1.51, .26, .6, a=.0008), .012, .5); save(f'st_slam{i}', wet(lp(x, 2600, 1), 1.1, .38, 2000), 3.)
    x = zeros(1.6); add(x, cut(328760, 9.3, .5, .8, tidy=True, a=.01, d=.1), 0, .3); add(x, cut(249931, .69, .16, .8, a=.0006), .30, .8); save('st_unlatch', x, -5.)

ICE = ((406071, .0, .28), (406073, .0, .24), (406074, .0, .36), (406076, .0, .36), (380279, .175, .13), (380273, .0, .30))      # real lumps of ice, let go of over something hard
def press_(x, drive): return press(x, drive, .16)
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
    # A stone goes through the pane and leaves a hole: windows being knocked out, only the first moment of it, with the ice in front.
    for i, (k, at, d, by) in enumerate(((173601, 0., .9, 1.06), (173600, 0., .7, 1.), (173559, .10, .9, 1.1), (173623, .05, .8, 1.), (173592, 0., .8, 1.12), (173560, 0., .9, 1.04))): x = zeros(1.3); add(x, cut(k, at, d, by, tidy=True, a=.0004, d=.4), 0, 1.); add(x, cut(*ICE[i], .72, a=.0003, d=.1), 0, .7); save(f'st_punch{i}', press_(x, 1.5), 1.)
    x = zeros(3.); add(x, cut(371786, .06, 2.4, .94, tidy=True, a=.0006, d=.6), 0, 1.); add(x, cut(173610, 0., 2.4, .92, tidy=True, a=.0006, d=.7), .02, .9); add(x, cut(163364, 3.72, 1.1, .92, tidy=True, a=.001, d=.3), .30, .5); save('st_pane_break', press_(x, 1.6), 4.)
    # It hits you: a fist on an open hand, and the ice.
    for i, (k, at, d, by) in enumerate(((413292, .56, .30, .74), (413292, 4.86, .30, .68), (395357, .07, .34, .80), (413292, 8.34, .30, .72))): x = zeros(.7); add(x, cut(k, at, d, by, tidy=True, a=.0004, d=.16), 0, 1.); add(x, cut(*ICE[(i * 2 + 1) % 6], .60, a=.0003, d=.1), .001, .45); add(x, cut(389665, .53, .5, .85, a=.001, d=.3), 0, .5); save(f'st_hitme{i}', press_(x, 1.6), 3.)
    # The lid of the machine, a jar, and a big one that goes to pieces on the floor.
    for i, (k, at, d, by) in enumerate(((340494, .11, .36, 1.05), (340494, .49, .33, .94), (340494, 1.17, .5, 1.12))): x = zeros(.8); add(x, cut(k, at, d, by, a=.0005, d=.2), 0, 1.); add(x, cut(*ICE[i], .66, a=.0003, d=.1), 0, .8); save(f'st_lid{i}', x, 1.)
    for i, (k, at, d, by) in enumerate(((430702, .46, 1.3, 1.05), (389804, .30, .6, .92), (328611, .33, .9, .95))): x = zeros(1.6); add(x, cut(k, at, d, by, tidy=True, a=.0005, d=.4), 0, 1.); add(x, cut(*ICE[i + 3], .8, a=.0003, d=.1), 0, .5); add(x, cut(ICE[0][0], 0., .2, .5, a=.002, d=.1), .06, .2); save(f'st_jar_break{i}', x, 2.)
    for i in range(3): x = zeros(.9); add(x, cut(*ICE[i], .50 + .04 * i, a=.0003, d=.12), 0, 1.); add(x, cut(*ICE[(i + 2) % 6], .62, a=.0003, d=.1), .012, .8); add(x, cut(329744, (6.35, 7.0, 9.0)[i], .5, .8, tidy=True, a=.001, d=.3), .02, .7); save(f'st_burst{i}', press_(x, 1.5), 1.)

def flood():
    save('st_gurgle', wet(cut(190594, 7.3, 3.4, .72, a=.03, d=.5), .8, .2, 2400), 0.); save('st_burp', cut(222878, 14.8, 4.2, .74, a=.03, d=.9), 0.); save('st_burp1', cut(184304, 9.0, 4.0, .74, a=.05, d=.9), -1.)
    save('st_seep_loop', ring(cut(275468, 1., 20.5, 1.05, a=.3, d=.3), 13, 2.5), -7.)
    a = ring(cut(323397, .2, 13.4, .92, a=.2, d=.2), 11, 2.); b = ring(cut(379906, 1., 26., .86, a=.3, d=.3), 11, 3.); save('st_stairs_loop', a + .8 * b, -1.)
    a = ring(cut(383732, 1., 23., .8, a=.3, d=.3), 13, 3.); save('st_pour_loop', a + .6 * ring(cut(348820, 1., 21., .7, a=.3, d=.3), 13, 3.), 0.)
    save('st_fill_loop', ring(lp(cut(143246, .9, 11.2, .62, a=.3, d=.3), 1500, 1), 12, 2.5) + .7 * ring(lp(cut(383732, 2., 20., .5, a=.3, d=.3), 420, 2), 12, 2.5), -3.)
    x = zeros(5.5); add(x, cut(163364, 3.72, 1.2, .85, tidy=True, a=.001, d=.4), 0, .9); add(x, cut(173609, .2, 1.7, .85, a=.001, d=.4), .04, .7); add(x, cut(316744, 0., 1.6, .55, a=.004, d=.6), .10, 1.2); add(x, swell(cut(383732, 5., 4.6, .8, a=.08, d=1.4), ((0, 1), (2, .8), (5, .3))), .15, .9); add(x, low(44, .4, 1.2), .08, 1.2); save('st_burst', x, 5.)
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

# ---- a house coming apart. Everything in it is a recording of something that really broke: a tree trunk split with an axe, boughs, boards thrown on a heap, a wall into a skip, a digger in a pile of old timber.
# What a house sounds like when it is pulled to pieces. Every one of these was recorded doing what it does here: trunks, branches and panels being split, planks dropped on a floor, a whole tree coming down, concrete going into a
# skip, windows being knocked out, heavy doors falling to. No engines, no voices, nothing out of a machine.
SPLIT = ((109359, 1.0, .55), (109359, 0., .5), (354104, 2.2, .7), (354104, 1.2, .45), (354099, .22, .9), (144890, .98, .35), (164472, .0, .5), (144945, .24, .5), (351422, .95, .9), (400653, .38, .30), (400653, 5.86, .34), (400653, 10.52, .40))
TRUNK = ((169127, 11.90, .30), (169127, 12.27, .28), (169127, 12.50, .32), (169127, 13.05, .42), (169127, 13.38, .40), (354104, 2.2, .9))          # the thick ones
PRISE = ((400653, .10, .75), (400653, 1.28, .6), (400653, 2.7, .7), (400653, 6.45, .8), (400653, 8.85, .75), (378292, .2, .6), (351422, .95, .6))      # a panel coming away from its nails
BOARDS = (349268, 349265, 349271, 349272, 349267, 349273, 349263, 349264)
THUDS = ((402465, 3.03, .85, .62, .85), (421487, .30, .95, .55, .8), (153362, .10, .42, .7, 1.), (332668, .015, .48, .62, .95), (406197, .30, 1.8, .7, 1.), (104003, .20, 1.9, .5, .72))
PANES = ((173610, 0., 2.3), (173621, 0., 2.6), (173608, 0., 2.2), (173606, 0., 2.3), (173585, .05, 2.2), (371786, .06, 1.6))
def many(x, r, what, n, at, to, lo, hi, g=(.4, 1.), thick=1.3, **kw):
    """n of them, thickest at the start."""
    for _ in range(n): q = what[r.randint(len(what))]; k, a, d = q if isinstance(q, tuple) else (q, .22, 1.1); add(x, cut(k, a, d, r.uniform(lo, hi), tidy=True, a=.0012, d=.15, **kw), at + (to - at) * r.rand() ** thick, r.uniform(*g))
    return x
def one(x): return x / np.sqrt((x ** 2).mean())
def press(x, drive=2.2, by=.24):
    """Everything as close as it was: what is quiet comes up, and the loudest of it holds."""
    e = np.sqrt(gaussian_filter1d(x ** 2, .03 * SR) + 1e-12); x = x * (e / e.max() + .06) ** -by; x = x / np.abs(x).max(); return np.tanh(x * drive) / np.tanh(drive)
def thud(x, r, at, g=1., big=1.):
    """Something with a great deal of weight behind it: heavy doors falling to, a plank on the floor of an empty cellar."""
    for q in r.choice(len(THUDS), 2, replace=False): k, a, d, lo, hi = THUDS[q]; add(x, cut(k, a, d, r.uniform(lo, hi) / big, a=.001, d=d * .5), at + r.uniform(0, .012), g * r.uniform(.8, 1.1))
    return x
def rubble(sec, by, r, hi=6500):
    """Bricks and plaster on their way down, and what they land on."""
    x = zeros(sec); add(x, lp(cut(321143, 0., 2.6, by, a=.002, d=1.), hi, 1), 0, 1.); add(x, lp(cut(321143, .02, 1.8, by * .74, a=.01, d=.8), hi, 1), sec * .16, .8); add(x, lp(cut(321143, .9, 2.2, by * .88, a=.02, d=.9), hi, 1), sec * .34, .6); add(x, cut(132929, 1.9, 4.2, by * 1.25, a=.05, d=1.2), 0, .9); return x[:int(sec * SR)]
def crash(sec, by, r, at=14.9):
    """A big tree coming down. Slower, it is a floor."""
    return cut(169127, at, sec, by, a=.03, d=min(1.4, sec * .5), lo=40)
def torn():
    # Before it goes: the timber bends, nails give, and the cracks come faster and faster. This is the slow part. The recording of the tree does it by itself: every crack of a trunk that is not going to hold.
    for i, (k, a, d, by, k2, a2, d2, by2) in enumerate(((159645, .62, 1.15, .36, 273466, .9, 3.4, .62), (273466, 1.3, 3.4, .55, 159645, 5.30, .75, .34), (159645, 4.05, 1.15, .33, 219499, .1, 2.2, .55), (273466, .4, 3.8, .66, 159645, 1.25, .55, .30))):
        r = np.random.RandomState(40 + i); s = 4.6; x = zeros(s + 1.); rise = ((0, .30), (s * .5, .65), (s * .92, 1.25), (s, .9), (s + 1., 0))
        add(x, one(cut(k, a, d, by, tidy=True, a=.12, d=.4)) * .25, 0, 1.); add(x, one(cut(k2, a2, d2, by2, tidy=True, a=.3, d=.5)) * .25, .5 + .5 * (i % 2), .9); add(x, one(cut(95264, 7.6 + i * .4, 2.6, .55, tidy=True, a=.2, d=.6, lo=220)) * .25, .2, .5)
        add(x, cut(169127, 11.85, 3.2, .74 + .03 * i, tidy=True, a=.01, d=.3, lo=60), .15, 1.); add(x, cut(400653, (.0, 5.4, 8.4, 1.2)[i], 3.6, .86, tidy=True, a=.02, d=.4), .8, .7)
        for j in range(12): t = s * (1 - r.rand() ** 1.9 * .97); q = SPLIT[r.randint(len(SPLIT))]; add(x, cut(*q, r.uniform(.5, .95), tidy=True, a=.001, d=.1), t, r.uniform(.3, .9) * (.4 + .7 * t / s))
        save(f'st_strain{i}', press(swell(x, rise), 1.6), 5.)
    # One nail, one board: what you hear while a piece is worked loose, each time it moves a little further.
    for i in range(6): r = np.random.RandomState(20 + i); x = zeros(.9); add(x, cut(*PRISE[i % 7], r.uniform(.62, .85), tidy=True, a=.0008, d=.12), 0, 1.); add(x, cut(*TRUNK[i % 6], r.uniform(.7, .95), tidy=True, a=.0008, d=.12), .004, .8); add(x, cut(*SPLIT[(i * 5 + 2) % 12], r.uniform(.6, .9), tidy=True, a=.001, d=.12), .05 + .05 * r.rand(), .5); save(f'st_pop{i}', press(x, 1.8), 2.)
    # One joist, by itself, somewhere over you.
    r = np.random.RandomState(31); x = zeros(2.6); add(x, cut(*TRUNK[3], .60, tidy=True, a=.0008, d=.2), 0, 1.1); thud(x, r, .005, .8, 1.1); add(x, cut(*TRUNK[5], .62, tidy=True, a=.001, d=.3), .03, 1.); many(x, r, SPLIT, 6, .1, 1.1, .5, .8, (.3, .7)); add(x, cut(400653, 5.7, 1.4, .7, tidy=True, a=.01, d=.4), .35, .6); save('st_joist', press(swell(x, ((0, 1.1), (1., .8), (2.6, 0))), 2.), 7.)
    # And then it goes: the joist breaks, the boards come away one over the other, and what was on them falls.
    for i in range(6):
        r = np.random.RandomState(60 + i); s = 4.2; x = zeros(s); thud(x, r, .01, 1.2); add(x, cut(*TRUNK[i], .58 + .03 * i, tidy=True, a=.0008, d=.25), 0, 1.2); add(x, crash(3.6, .74 + .05 * (i % 3), r, 14.7 + .35 * (i % 4)), .05, 1.15)
        many(x, r, SPLIT + TRUNK, 10, 0., .6, .42, .75, (.7, 1.2), 1.); many(x, r, PRISE, 9, .2, 2.2, .55, .9, (.4, .9)); many(x, r, BOARDS, 9, .12, 2.6, .45, .8, (.4, 1.)); add(x, rubble(3.4, .62 + .04 * i, r), .18, .8); thud(x, r, .55 + .3 * r.rand(), .7, 1.15)
        save(f'st_rip{i}', press(swell(x, ((0, 1.15), (.8, 1.), (2.4, .7), (s, 0))), 2.4), 8.)
    # Concrete blocks. They hold, they grind on each other, and then the whole side of the basement is not there.
    for i in range(3):
        r = np.random.RandomState(80 + i); s = 6.; x = zeros(s); g = cut((340510, 340512, 340510)[i], (.05, .05, .4)[i], .9, .42, a=.15, d=.4, hi=2600); add(x, one(g) * .25, 0, .55); add(x, one(cut(321143, .6, 1.1, .40, a=.3, d=.4, hi=1800)) * .25, .15, .6)
        for t, g in ((.10, .7), (.85, .9), (1.2, 1.4), (1.65, 1.), (2.3, .9)): thud(x, r, t + .1 * r.rand(), g, r.uniform(1., 1.25))
        add(x, rubble(4.6, .55, r), 1.1, 1.4); add(x, rubble(3.4, .70, r), 1.9, 1.); add(x, crash(4., .60, r, 15.4), 1.15, .9)
        for _ in range(18): q = ((321143, .0, .30), (104003, .20, .5), (421487, .30, .4))[r.choice(3, p=(.5, .25, .25))]; add(x, cut(*q, r.uniform(.42, .75), a=.0008, d=.12), 1.0 + 3.6 * r.rand() ** 1.5, r.uniform(.4, .9))
        many(x, r, SPLIT, 8, 1., 2.6, .4, .7); save(f'st_wall_torn{i}', press(swell(x, ((0, .5), (1., .8), (1.3, 1.2), (3., .8), (s, 0))), 2.4), 8.)
    # The same behind the water: one wall that gives and does not go.
    x = zeros(5.); r = np.random.RandomState(8); thud(x, r, .02, 1.3, 1.2); thud(x, r, .5, .8, 1.3); add(x, rubble(4., .55, r, 3600), .10, 1.1); many(x, r, ((104003, .20, .8), (321143, 0., .4)), 7, .1, 1.4, .42, .7, (.5, 1.)); many(x, r, TRUNK, 5, 0., .8, .5, .7); add(x, cut(316744, 0., 1.6, .5, a=.004, d=.6), .35, .9); add(x, cut(383732, 9., 3.8, .75, a=.1, d=1.5), .3, .6); save('st_wall_go', press(swell(x, ((0, 1.1), (1.5, .8), (5, 0))), 2.), 7.)
    # The door at the top of the stairs: the wood splits round the hinges, the screws come out, and it is gone.
    r = np.random.RandomState(12); x = zeros(2.8); add(x, cut(219499, .1, .7, 1.2, tidy=True, a=.002, d=.1), 0, .5); add(x, cut(*TRUNK[5], .72, tidy=True, a=.0008, d=.3), .10, 1.2); many(x, r, PRISE, 6, .08, .7, .7, 1., (.6, 1.)); thud(x, r, .11, .9); many(x, r, BOARDS, 4, .4, 1.5, .6, .9, (.3, .8)); add(x, rubble(1.8, .9, r), .3, .35); save('st_hinges_go', press(swell(x, ((0, 1.), (1., .8), (2.8, 0))), 2.), 7.)
    # The house. Joists first, then all of it at once, and it goes on for as long as there is any of it left.
    r = np.random.RandomState(6); s = 10.; x = zeros(s)
    for t, by, at, g in ((0., .52, 14.6, 1.3), (1.4, .62, 15.0, 1.1), (3.1, .56, 14.4, 1.1), (4.9, .72, 15.2, .8)): add(x, crash(4., by, r, at), t, g)
    for t in (.0, .55, 1.3, 1.9, 2.8, 3.9, 5.2): thud(x, r, t + .2 * r.rand(), r.uniform(.7, 1.3), r.uniform(1., 1.3))
    many(x, r, SPLIT + TRUNK, 56, 0., 7.5, .38, .8, (.4, 1.2), 1.2); many(x, r, BOARDS, 34, .2, 8., .4, .8, (.4, 1.), 1.2); many(x, r, PRISE, 16, .2, 6., .5, .8, (.4, .9)); add(x, rubble(6., .5, r), .5, 1.3); add(x, rubble(5., .6, r), 2.6, 1.2); add(x, rubble(4., .55, r), 5., .9); add(x, cut(51105, 1.2, 3.2, .8, a=.05, d=1.), 1., .5); many(x, r, PANES, 5, .3, 4.5, .7, .95, (.35, .6))
    for t in (1.1, 2.9, 4.4): add(x, cut(340494, .0, 1.6, r.uniform(.45, .7), a=.002, d=.6), t, .45)
    save('st_house_go', press(swell(x, ((0, 1.1), (4, 1.), (7, .75), (s, 0))), 2.4), 10.)

def quake():
    """The ground moves, and then the wind has the house. What you hear of it indoors is the house itself: desks and doors and drawers that were shaken in front of a microphone, plates in a cupboard, and under it the slow part of a far explosion."""
    s = 9.; r = np.random.RandomState(3); low_ = ring(cut(383220, 3.3, 3.4, .42, a=.4, d=.5), s if False else 6.2, .9); low_ = np.tile(low_, 2)[:int(s * SR)]; desk = ring(cut(344610, .5, 8., .78, a=.2, d=.3), s, 1.1); body = ring(lp(hp(cut(341945, 2.6, 5., .50, a=.3, d=.5), 40), 700, 1), 8.4, 1.4); body = np.tile(body, 2)[:int(s * SR)]
    f = np.ones(int(s * SR)); k = int(.12 * SR); f[:k] = np.linspace(0, 1, k); f[-k:] = np.linspace(1, 0, k)          # the slow parts are not nine seconds long: they dip where they are joined
    x = one(low_) * .20 * (.35 + .65 * f) + one(desk) * .20 + one(body) * .15 * (.35 + .65 * f); save('st_quake_loop', press(x, 1.5), -3.)
    a = ring(cut(370732, .05, 1.1, .9, tidy=True, a=.02, d=.05), .92, .15); a = np.tile(a, 12)[:int(s * SR)] * np.interp(np.arange(int(s * SR)) / SR, np.arange(0, s + .5, .5), np.r_[.4, .3 + .7 * r.rand(int(s / .5) - 1), .4]); b = ring(cut(434333, .7, 12., 1.05, tidy=True, a=.1, d=.2), s, 1.); c = ring(cut(345312, 1., 12., .95, tidy=True, a=.1, d=.2), s, 1.)
    save('st_rattle_loop', press(one(a) * .10 + one(b) * .16 + one(c) * .14, 1.4), -7.)
    a = ring(cut(322407, .4, 6.4, .92, tidy=True, a=.1, d=.2), 5.6, .6); a = np.tile(a, 2)[:int(s * SR)]; b = ring(cut(316643, 5., 10.2, .95, tidy=True, a=.1, d=.2), s, 1.); c = ring(cut(51105, .0, 8., .8, tidy=True, a=.1, d=.2), s, .9); save('st_dishes_loop', press(one(a) * .16 + one(b) * .13 + one(c) * .05, 1.5), -8.)
    # the first one that is not a tremble any more
    x = zeros(4.4); thud(x, r, .0, 1.3, 1.2); thud(x, r, .34, .8, 1.); add(x, cut(383220, 3.7, 1.6, .6, a=.01, d=1.4), 0, 1.); add(x, cut(127200, 1.74, 1.7, .9, tidy=True, a=.002, d=.6), .05, .22); add(x, cut(344610, 3., 3., .8, a=.02, d=1.4), .04, .8); add(x, cut(400653, 5.7, 1.4, .62, tidy=True, a=.01, d=.4), .25, .8); many(x, r, SPLIT, 5, .1, 1.4, .5, .8, (.3, .7)); add(x, lp(rubble(2.4, .8, r), 2600, 1), .5, .35); save('st_quake_hit', press(x, 2.), 5.)
    for i, (k, at) in enumerate(((406717, .42), (406718, 1.05), (406716, .69))): x = zeros(.4); add(x, cut(k, at, .22, (.80, .72, .9)[i], tidy=True, a=.0006, d=.1), 0, 1.); add(x, cut(11592, .59, .16, 1. + .1 * i, tidy=True, a=.0006, d=.08), .05 + .02 * i, .35); save(f'st_spoon{i}', x, -13.)
    # a full bowl on a wooden table: it knocks round on its foot, goes over, and what was in it goes with it
    x = zeros(2.6); [add(x, cut(272022, .17, .16, .9 + .06 * j, tidy=True, a=.0008, d=.08), t, .35 + .08 * j) for j, t in enumerate((.0, .13, .25, .35, .43))]; add(x, cut(406720 if False else 389432, .27, .45, .62, tidy=True, a=.0008, d=.3), .52, .9); add(x, low(118, .05, .3), .52, .5); add(x, cut(417724, .10, 1.0, .85, tidy=True, a=.02, d=.5), .60, .30); add(x, cut(419972, 1.95, .75, .9, tidy=True, a=.001, d=.3), .62, .5); save('st_bowl_over', x, -1.)
    x = zeros(3.4); add(x, cut(165197, 9.4, 3.2, .92, tidy=True, a=.02, d=.8, lo=220), 0, .8); add(x, cut(388014, .9, 1.3, 1.05, tidy=True, a=.01, d=.6, lo=250), .02, .6); add(x, cut(154645, 5.0, 2.4, 1., tidy=True, a=.3, d=1.2), .8, .35); save('st_pour', swell(x, ((0, 1), (.7, .8), (1.8, .4), (3.4, 0))), -6.)
    for i, at in enumerate((.41, 1.83, 3.27, 6.13)): x = zeros(.3); add(x, lp(cut(34267, at, .12, .55, tidy=True, a=.001, d=.06), 1500, 2), 0, .8); add(x, low(150 - 14 * i, .018, .12), 0, .8); add(x, lp(cut(388014, 1.2 + i * .7, .10, .7, a=.004, d=.07), 900, 1), .004, .5); save(f'st_pat{i}', x, -13.)          # on wool
    for i, (k, at, by) in enumerate(((272022, .17, .84), (272022, .065, .80), (272022, .17, .74))): x = zeros(.5); add(x, cut(k, at, .22, by, tidy=True, a=.0006, d=.12), 0, 1.); add(x, cut(323419, .3 + .2 * i, .16, .9, tidy=True, a=.02, d=.08), .03, .35); save(f'st_mug{i}', x, -7.)
    x = zeros(1.1); add(x, lp(cut(272022, .17, .3, .66, tidy=True, a=.0008, d=.15), 1700, 1), 0, 1.); add(x, cut(406197, .30, .6, .85, a=.001, d=.3, hi=900), 0, .55); add(x, low(92, .05, .3), 0, .7); add(x, lp(cut(272022, .065, .3, .72, tidy=True, a=.001, d=.12), 1500, 1), .21, .45); add(x, lp(cut(388014, 1.0, .5, 1., a=.01, d=.3), 2400, 1), .02, .35); save('st_mug_floor', x, 0.)
    for i, (k, at) in enumerate(((119848, .98), (316956, .025), (119848, 3.87))): x = zeros(.4); add(x, cut(k, at, .08, .95 - .08 * i, tidy=True, a=.0004, d=.05), 0, 1.); add(x, cut(119848, 4.56, .06, 1.15, tidy=True, a=.0004, d=.04), .07 + .03 * i, .4); add(x, cut(119848, 5.28, .05, 1.2, tidy=True, a=.0004, d=.03), .13 + .04 * i, .22); save(f'st_crayon{i}', x, -13.)
    # a thick book, flat on the floor of a living room, and the pages of it
    for i in range(3): x = zeros(.9); add(x, cut(*((332668, .015, .40), (153362, .10, .36), (406197, .30, .5))[i], (.95, .9, 1.)[i], a=.0008, d=.2, hi=2600), 0, 1.); add(x, low(74 - 6 * i, .07, .4), 0, .9); add(x, cut(150369, .19, .18, .8 + .1 * i, a=.001, d=.1), .002, .6); add(x, cut(79386, .04, .12, .9, tidy=True, a=.001, d=.08), .16 + .05 * i, .3); save(f'st_book{i}', x, 1.)
    x = zeros(2.6); add(x, cut(150369, .19, .2, .7, a=.001, d=.12), 0, .45); add(x, cut(156578, .015, 1.4, .86, a=.0006, d=.5), .0, 1.25); add(x, cut(156578, .10, .9, 1.12, a=.002, d=.5), .085, .55); add(x, cut(332668, .015, .4, .8, a=.001, d=.2, hi=2200), 0, .32); add(x, cut(79386, 1.26, .3, .8, tidy=True, a=.001, d=.2), .42, .55); save('st_frame', x, 1.)
    x = zeros(2.4); add(x, cut(172000, .575, 1.5, .84, a=.0006, d=.6), 0, 1.); add(x, cut(214336, .0, .8, .8, tidy=True, a=.001, d=.4), .004, .5); add(x, cut(147867, .94, .62, .9, tidy=True, a=.001, d=.3), .40, .35); add(x, low(104, .04, .3), 0, .5); save('st_vase', x, 1.)
    for i, (k, at) in enumerate(((79386, .035), (79386, 1.255), (214194, .015))): x = zeros(.7); add(x, cut(k, at, .30, (.92, .86, .8)[i], tidy=True, a=.0008, d=.15), 0, 1.); add(x, cut(150369, .19, .2, .9 + .05 * i, a=.001, d=.12), .001, .45); save(f'st_cup_bang{i}', x, -3.)
    x = zeros(4.6); add(x, cut(127200, 1.55, 2.7, .9, tidy=True, a=.002, d=.8), 0, 1.); add(x, cut(233606, .05, 1.1, .85, a=.001, d=.5), .30, .6); add(x, cut(147867, .01, 1.5, .8, tidy=True, a=.001, d=.4), .95, .6); add(x, cut(172000, .96, 1., .95, tidy=True, a=.001, d=.4), 1.7, .4); add(x, cut(322407, 2.7, 1.8, .9, tidy=True, a=.01, d=.8), 1.9, .5); save('st_dishes_break', x, 1.)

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
for f in sys.argv[1:] or ('day', 'thunder', 'house', 'hail', 'flood', 'still', 'twister', 'torn', 'quake', 'eye', 'ending', 'sharp', 'radio'): globals()[f]()
credits()
