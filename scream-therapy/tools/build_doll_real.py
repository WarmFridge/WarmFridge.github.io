#!/usr/bin/env python3
"""Every sound in "No Strings Attached" that is not a voice: porcelain, wood, a key, a bell, a blind, a tune in a box, and a great many very small feet.
Usage: python3 tools/build_doll_real.py [joints feet shop key fall crowd bench record]"""
import sys
import numpy as np
from real import *
def swell(x, pts): t = np.arange(len(x)) / SR; return x * np.interp(t, *zip(*pts))
def tap(k, at, by=1., s=.09): return cut(k, at, s, by, a=.001, d=.05)

LAST = 174.2                                                       # where the last line of the song begins: "You'll be sorry some day. You left behind a broken doll."
DIES = ((0, 1.), (3.2, 1.), (5., .985), (7., .94), (9., .86), (11., .74), (13., .59), (15., .42), (17., .25), (18.6, .11), (19.6, .035), (20.2, 0.))       # how fast the record turns while the spring runs down. The same numbers stand in episodes/no_strings_attached/gramophone.gd
HOP = (.795, .11)                                                  # a needle landing on a record
def record():
    """"A Broken Doll", sung by Nora Bayes, Victor, 1917. First all of it but the last line, then the last line while the gramophone stops."""
    x = disc('loc-jukebox-186281-the-broken-doll', 'jukebox-186281_the-broken-doll.mp3'); x = clean(x, .30, 1.25); x = hp(x, 200, 2); x = lp(x, 3700, 2); x = x + .45 * bp(x, 640, 1200, 1) + .20 * bp(x, 2100, 2700, 1); x /= loud(x); n = len(x); turn = 60 / 78.26
    dust = ring(lp(hp(cut(371583, .05, 4.9), 300), 5200), 4.2, .5); y = x + .050 * np.resize(dust, n) / loud(dust)
    for k in range(int(n / SR / turn)): add(y, cut(117512, .02, .09, .8, a=.001, d=.05, lo=250, hi=3000), k * turn + .1, .10 * (.6 + .8 * R.rand()))                      # one scratch, once in every turn
    i = int(LAST * SR); a = y[int(.35 * SR):i].copy(); k = int(.03 * SR); a[:k] *= np.linspace(0, 1, k); a[-k:] *= np.linspace(1, 0, k); save('dl_record', a, -9., q=3)
    # the needle jumps, and then the spring gives out. It gets quieter as well, but the voice stays until it is a groan
    t = np.arange(int(20.2 * SR)) / SR; v = np.interp(t, *zip(*DIES)); w = np.cumsum(v) / SR; ang = 2 * np.pi * w / turn; v = v * (1 + .035 * (1 - v) * np.sin(ang)); q = i + np.cumsum(v); z = np.interp(q, np.arange(n), y) * np.maximum(v, 0) ** .42; m = int(.02 * SR); z[:m] *= np.linspace(0, 1, m)
    o = zeros(21.6); hop = lp(hp(cut(431775, *HOP, a=.001, d=.05), 180), 3600); add(o, hop, .0, 1.1); add(o, z, .05); print('song used', round(w[-1], 2), 's'); save('dl_record_dies', o, -6.8, q=4)

def joints():
    # A china joint in a china socket: two saucers touching. The dummies are hollow wood.
    for i, (k, at, by) in enumerate(((391496, .565, 1.25), (391496, 2.325, 1.35), (60467, .015, 1.5), (391496, 2.065, 1.2))): x = zeros(.22); add(x, tap(k, at, by, .10), 0, 1.); add(x, tap(k, at, by * 1.3, .06), .03 + .012 * i, .35); save(f'dl_tick{i}', x, -7.)
    for i, (k, at, by) in enumerate(((103999, .015, 1.5), (103998, .78, 1.7), (103999, .445, 1.6), (103998, 1.43, 1.55))): x = zeros(.24); add(x, tap(k, at, by, .12), 0, 1.); add(x, tap(271375, 6.115, 1.2, .07), .035, .5); save(f'dl_clack{i}', x, -5.)
    for i, (at, by) in enumerate(((.015, 1.95), (.445, 2.1), (.015, 2.2))): x = zeros(.16); add(x, tap(103999, at, by, .10), 0, 1.); add(x, tap(103999, at, by * 1.4, .07), .012, .6); save(f'dl_jaw{i}', x, -3.)
    x = zeros(.5); add(x, tap(60467, .015, 1.7, .08), 0, 1.); add(x, tap(60468, .015, 1.9, .08), .045, .7); save('dl_lids', x, -4.)

FEET = (.14, .275, .465, .715, .855, .955, 1.105, 1.385, 1.495, 1.745, 1.895, 1.995)
SHOES = (1.64, 2.07, 2.45, 2.76, 3.54, 4.10, 4.69, 6.48, 8.10, 9.92, 10.34)
def china(by=1.): return tap(392482, pick(FEET), by * rnd(.93, 1.08), .10)
def shoe(by=1.): return tap(370314, pick(SHOES), by * rnd(.93, 1.08), .12)
def run(s, gap, w=.5, by=1., end=None):
    """Small feet going somewhere: always two and two, one a little harder than the other."""
    x = zeros(s + .3); t = .02; i = 0
    while t < s: add(x, shoe(1.15 * by) if R.rand() < w else china(by), t, (1. if i % 2 else .72) * (np.interp(t, *zip(*end)) if end else 1.)); t += gap * rnd(.88, 1.14); i += 1
    return x
def feet():
    for i in range(6): x = zeros(.25); add(x, china(), 0, 1.); add(x, shoe(1.35), .004, .5); save(f'dl_foot{i}', x, -8.)
    for i in range(4): x = zeros(.25); add(x, shoe(.9), 0, 1.); add(x, tap(103999, .015, 1.4, .10), .006, .4); save(f'dl_shoe{i}', x, -7.)
    save('dl_run0', run(.95, .105), -6.); save('dl_run1', run(1.35, .098, .8), -6.); save('dl_run2', run(.62, .092, .2, 1.1), -7.); save('dl_run3', run(1.9, .11, .4, 1., ((0, 1), (1.2, .7), (1.9, .15))), -6.)
    x = zeros(2.6)
    for q in range(5): add(x, run(1.5, .10, .5, rnd(.85, 1.15), ((0, .5), (.5, 1), (1.5, .4))), .18 * q, rnd(.5, 1.))
    save('dl_run_all', x, -2.)

def shop():
    x = zeros(2.6); b = cut(192761, .09, .8, 1., a=.002, d=.35); add(x, b, 0, 1.); add(x, cut(192761, .09, .8, 1.06, a=.002, d=.3), .19, .55); add(x, cut(192761, .09, .8, .98, a=.002, d=.4), .43, .35); save('dl_bell', x, -4.)
    x = zeros(12.); [add(x, tap(260568, .505 + (i % 2) * 1.0, .92 if i % 2 else 1., .20), i * 1. + .02, .9 if i % 2 else 1.) for i in range(12)]; [add(x, tap(103999, .12, .8, .10), i * 1. + .024, .25) for i in range(12)]; save('dl_clock_loop', lp(x[:int(12 * SR)], 5200, 1), -22.)
    # The spring in the roller, one pawl after the other, and the linen. Then the batten on the sill.
    for i in range(3): x = zeros(.55); [add(x, tap(375709, (.395, .645, .785, .875, 1.305)[(i + j) % 5], .7, .05), .03 + .075 * j, rnd(.5, 1.)) for j in range(6)]; add(x, swell(lp(cut(204948, 6.45 + .3 * i, .5, .8, a=.05, d=.2, tidy=True), 2600, 1), ((0, .2), (.2, 1), (.5, 0))), 0, .35); save(f'dl_blind{i}', x, -10.)
    x = zeros(.6); add(x, tap(103998, .095, .85, .14), 0, 1.); add(x, tap(103998, .78, 1.05, .10), .11, .3); save('dl_blind_end', x, -9.)
    x = zeros(.5); add(x, tap(103999, .445, 1.9, .07), 0, .8); add(x, tap(103999, .015, 1.7, .07), .10, .5); add(x, tap(103999, .885, 1.8, .07), .19, .3); save('dl_sign', x, -9.)
    save('dl_till', cut(191436, 17.60, 1.9, 1., a=.002, d=.5), -5.)
    for i, (at, by) in enumerate(((.065, .7), (.38, .72), (1.08, .66))): x = zeros(.8); add(x, tap(104001, at, by, .3), 0, 1.); add(x, cut(370732, .06, .28, .9, a=.002, d=.1), .02, .55); add(x, low(70, .09, .4), 0, .7); save(f'dl_push{i}', x, -1.)
    x = zeros(1.4); [add(x, tap(103998, at, by, .16), t, g) for t, at, by, g in ((0, .095, .62, 1.), (.02, .78, .8, .7), (.16, .40, .9, .25), (.27, .78, 1., .12))]; add(x, cut(345312, 3.595, .10, 1., a=.001, d=.04), .015, .4); save('dl_cab_shut', x, 0.)
    x = zeros(1.5); add(x, swell(cut(159645, .68, .62, .62, a=.06, d=.3), ((0, .3), (.5, 1), (1., 0))), 0, 1.); save('dl_cab_open', lp(x, 4200, 1), -8.)

def clicks(start, n, gap=.105, by=1., slow=0.):
    at = (.135, .235, .315, .385, .455, .525, .595, .665, .765, 1.725, 1.805, 1.875, 1.975, 2.175, 3.095, 3.165, 3.285, 3.375); x = zeros(start + n * (gap + slow * n) + .4); t = start
    for i in range(n): add(x, tap(171233, at[i % len(at)], by * rnd(.96, 1.04), .06), t, rnd(.7, 1.)); t += (gap + slow * i) * rnd(.93, 1.07)
    return x[:int((t + .25) * SR)]
NOTE = {'D3': 348875, 'E3': 348876, 'F3': 348880, 'F#3': 348888, 'G3': 348884, 'A3': 348893, 'Bb3': 348896, 'B3': 348904, 'C4': 348908, 'D4': 348917, 'E4': 348920, 'F4': 348922}
TUNE = ['A3 C4 C4', 'D4 C4 A3', 'G3 A3 Bb3', 'A3 - -', 'A3 C4 C4', 'D4 C4 F4', 'E4 D4 E4', 'F4 - -', 'F4 E4 D4', 'A3 - F3', 'G3 Bb3 A3', 'G3 - -', 'A3 C4 C4', 'D4 C4 A3', 'G3 A3 G3', 'F3 - -']
BASS = ['F3', 'D3', 'E3', 'F3', 'F3', 'D3', 'G3', 'A3', 'D3', 'D3', 'G3', 'E3', 'F3', 'D3', 'E3', 'D3']
def pin(note, g):
    """One tooth of the comb: the bar of a glockenspiel, shorter, and the pin that lets go of it."""
    x = cut(NOTE[note], 0, 1.7, 1., a=.0008, d=1.2, norm=False); x = x / np.abs(x).max(); x = hp(x, 500) * np.exp(-T(len(x) / SR)[:len(x)] * 2.4); y = zeros(len(x) / SR + .05); add(y, x, .012, g); add(y, tap(171233, .235, 1.1, .03), 0, .05); return y
def tune(bars, beat=.42, slow=0., off=0.):
    """slow: the spring runs down, and every note takes that much longer than the one before."""
    o = []; t = .05; k = 0
    for b in bars:
        for i, n in enumerate(TUNE[b].split()):
            if n != '-': o.append((t + rnd(0, .012), pin(n, 1. * rnd(.85, 1.))))
            if i == 0: o.append((t + rnd(0, .012), pin(BASS[b], .45)))
            t += beat * (1 + slow * k); k += 1
    x = zeros(t + 2.); [add(x, y, a, 1.) for a, y in o]; w = clicks(0., int(t / .16), .16, .8); add(x, w * .06, 0, 1.); return x[:int((t + 1.8) * SR)], t
def key():
    # Winding her: the ratchet, a handful of teeth a turn. And the key going round by itself, which is the same thing backwards, slower and softer.
    for i in range(3): save(f'dl_wind{i}', clicks(.01 + .0 * i, 7 + i, .062, .92 + .05 * i), -5.)
    x = zeros(1.); add(x, tap(171233, 2.435, .8, .08), 0, 1.); add(x, tap(103999, .015, 2.4, .05), .02, .4); save('dl_wound', x, -6.)
    x = clicks(0., 40, .21, .74); save('dl_key_loop', ring(x, 7., .3), -17.)
    x, t = tune(range(16)); y = x[:int(t * SR)].copy(); y[:len(x) - len(y)] += x[len(y):]; save('dl_tune_loop', y, -15.)
    x, _ = tune(range(8, 16), .46, .075); save('dl_tune_ends', x, -8.); x, _ = tune(range(4), .62, .03); save('dl_tune_slow', x, -9.)

def fall():
    # China on boards, in a dress: it does not break. A hairline does.
    x = zeros(1.6); add(x, tap(104002, .265, 1.05, .22), 0, .9); add(x, tap(214186, .235, .72, .16), .004, .8); add(x, tap(104002, .345, 1.1, .16), .13, .5); add(x, tap(214192, .335, .85, .12), .15, .45); add(x, tap(391496, 2.32, .8, .10), .29, .28); add(x, tap(391496, 2.06, .9, .10), .38, .16); add(x, low(82, .07, .3), 0, .8); add(x, tap(172000, 1.21, 1.4, .05), .012, .25); save('dl_fall', x, 0.)
    x = zeros(.7); add(x, tap(214193, .035, .9, .12), 0, .7); add(x, tap(104002, .265, 1.3, .14), .003, .6); add(x, tap(60467, .015, 1., .10), .10, .25); save('dl_set', x, -9.)
    x = zeros(3.); add(x, cut(233606, .18, 1.7, .92, a=.0006, d=.9), 0, 1.); add(x, cut(172000, .575, 2.1, .84, a=.0006, d=.8), .008, .8); add(x, low(66, .10, .4), 0, 1.1); add(x, tap(104002, .265, .9, .25), 0, .8); [add(x, tap(391496, pick((.565, 2.065, 2.325)), rnd(1., 1.7), .06), rnd(.7, 2.4), rnd(.05, .22)) for _ in range(9)]; save('dl_smash', x, 3.)
    x = zeros(1.2); add(x, tap(103998, .095, .8, .2), 0, 1.); add(x, tap(271375, 6.115, .9, .12), .07, .8); add(x, tap(271375, 7.455, 1., .12), .19, .5); add(x, tap(271375, 5.585, 1., .10), .33, .3); add(x, low(75, .08, .3), 0, .8); save('dl_fall_wood', x, 0.)
    x = zeros(.5); add(x, swell(lp(cut(280205, .4, .3, 1.1, a=.02, d=.12), 3800, 1), ((0, .4), (.08, 1), (.3, 0))), 0, 1.); [add(x, china(1.2), .02 + .035 * i, .4) for i in range(3)]; save('dl_grab', x, -4.)

def crowd():
    save('dl_laugh', swell(cut(405602, .36, 2.9, .92, a=.01, d=.3), ((0, 1), (3.1, .7))), -4.)
    x = zeros(3.8); [add(x, cut(405602, .36, 2.9, by, a=.02, d=.3), t, g) for by, t, g in ((.92, 0, 1.), (1.12, .22, .7), (.80, .4, .8), (1.3, .55, .4))]; save('dl_laugh_all', x, 0.)
    x = zeros(1.9)                                      # nine necks, one after the other
    for i in range(16): add(x, tap(*pick(((391496, .565), (60467, .015), (103999, .445))), rnd(1.2, 1.9), .07), .05 + .10 * i * rnd(.8, 1.2), rnd(.4, 1.))
    save('dl_necks', x, -4.)
    # Children in the dark, or nearly: many small hands on wood.
    n = 9; x = zeros(n + 1.5)
    for q in range(26): add(x, run(rnd(.5, 1.6), rnd(.09, .13), rnd(0, 1), rnd(.8, 1.2)), rnd(0, n - .4), rnd(.15, .8))
    save('dl_crowd_loop', ring(x, n, 1.2), -8.)

def bench():
    # What is done to you in the dark. A hand saw, sandpaper, a small brush in a jar.
    x = zeros(5.4); t = .1
    for i in range(5): add(x, swell(cut(118031, (.95, 1.65, 2.6, 2.85, 3.35)[i], .5, .86, a=.05, d=.16), ((0, .3), (.2, 1), (.55, .1))), t, rnd(.8, 1.)); t += rnd(.78, .92)
    save('dl_saw', x, -2.)
    x = cut(204948, 15.62, 4.6, .92, a=.2, d=.7, tidy=True); save('dl_sand', x, -7.)
    x = zeros(3.); [add(x, tap(214189, .035, rnd(1.3, 1.6), .10), .1 + .14 * i, rnd(.4, 1.)) for i in range(5)]; add(x, swell(hp(cut(204948, 14.62, .8, 1.4, a=.1, d=.3, tidy=True), 1800), ((0, .2), (.3, 1), (.8, 0))), 1.1, .35); add(x, swell(hp(cut(204948, 14.62, .8, 1.3, a=.1, d=.3, tidy=True), 1800), ((0, .2), (.3, 1), (.8, 0))), 1.9, .3); save('dl_brush', x, -9.)

if __name__ == '__main__':
    for k in sys.argv[1:] or ['joints', 'feet', 'shop', 'key', 'fall', 'crowd', 'bench', 'record']: globals()[k]()
    credits()
