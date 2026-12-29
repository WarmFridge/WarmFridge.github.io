#!/usr/bin/env python3
"""The sound of the room with the windows: an old record playing somewhere else in the house, strings under it, and something real behind every window.
Usage: python3 tools/build_menu_real.py [record strings windows shut house spills dark needles storm snakes desk trap locked studio]"""
import sys, os, json
import numpy as np
from scipy.signal import fftconvolve
from real import *

HUSH = 2 ** (-423 / 1200)       # how slowly the record turns. The recording is 23 cents sharp, so its E lands on a true C.

def put_out(name, x, lo=62, gain=0.):
    """Save it without the part that only shakes the headphones."""
    if name.endswith('_loop'): n = len(x); x = hp(np.concatenate([x, x]), lo, 3)[n:]
    else: x = hp(x, lo, 3)
    save(name, x, gain)
def wobble(x, by, depth, rate, seed):
    """Play it back at a speed that is never quite steady."""
    n = int(len(x) / by); t = np.arange(n) / SR; r = np.random.RandomState(seed); drift = np.interp(t, np.arange(0, t[-1] + 4, 2.7), r.randn(len(np.arange(0, t[-1] + 4, 2.7))))
    v = by * (1 + depth * np.sin(2 * np.pi * rate * t) + depth * .7 * np.sin(2 * np.pi * rate * .13 * t + 1.) + depth * .6 * drift); q = np.cumsum(v) - v[0]; return np.interp(np.clip(q, 0, len(x) - 1), np.arange(len(x)), x)
def far(x, rt, mix, top, pre=.02, seed=3):
    """Through a floor and round a corner."""
    t = T(rt * 1.2); r = np.random.RandomState(seed); h = r.randn(len(t)) * np.exp(-6.9 * t / rt); h = lp(h, top, 1); h[:int(pre * SR)] = 0; h /= np.sqrt((h ** 2).sum()); return x * (1 - mix) + fftconvolve(x, h)[:len(x)] * mix * 1.3

def record():
    """Godard's lullaby, Victor, 1913, four semitones down."""
    x = disc('loc-jukebox-133778-berceuse', 'jukebox-133778_berceuse.mp3'); x = clean(x, .30, 1.25); x = hp(x, 170, 2); x = lp(x, 3400, 2)
    x = x + .55 * bp(x, 620, 1250, 1)                                                              # a tin horn likes these notes best
    x = wobble(x, HUSH, .0030, .47, 7); x /= loud(x); n = len(x); x[:int(.4 * SR)] *= np.linspace(0, 1, int(.4 * SR)); x[-int(1.5 * SR):] *= np.linspace(1, 0, int(1.5 * SR))
    s = n / SR + 9.; y = zeros(s); m = len(y); y[:n] += x
    dust = ring(lp(hp(cut(371583, .05, 4.9), 300), 5200), 4.2, .5); y += .030 * np.resize(dust, m) / loud(dust)
    for k in range(int(s / 1.0)): add(y, cut(117512, .02, .09, .8, a=.001, d=.05, lo=250, hi=3000), k * 1.002 + .1, .05 * (.6 + .8 * R.rand()))      # one scratch, once in every turn
    y = far(y, 1.5, .42, 2300); y = lp(y, 2900, 1); k = int(.5 * SR); y[:k] *= np.linspace(0, 1, k); y[-k:] *= np.linspace(1, 0, k); save('m_record_loop', y, q=3)

NOTE = {'C2': (372817, 0), 'E2': (372822, 0), 'B2': (372815, 0), 'D3': (372819, 0), 'F3': (372824, 0), 'D5': (372820, 0), 'vD3': (374444, 0), 'vF4': (374462, 0), 'vC5': (374443, .1), 'vB5': (374454, 0),
        'tD3': (372845, -.1), 'tF3': (372849, 0), 'tA3': (372853, 0), 'tC4': (372844, 0), 'tG4': (372852, -.1), 'tB4': (372855, .1), 'tF5': (372850, 0), 'uE4': (374484, 0), 'uE5': (374485, 0), 'uG5': (374476, 0), 'wA4': (374600, 0), 'wC5': (374614, -.1), 'wE5': (374606, 0), 'wG5': (374609, 0), 'wB5': (374613, 0)}
MIDI = {n: ('C C# D D# E F F# G G# A A# B'.split().index(n.lstrip('vtuw')[:-1]) + 12 * (int(n[-1]) + 1)) for n in NOTE}
def bowed(who, midi, sec, a=2.5, d=3., seed=0):
    """A section holding one note for as long as you like: every player changes bow at a different moment."""
    k, fix = NOTE[who]; r = np.random.RandomState(seed); by = 2 ** ((midi - MIDI[who] + fix) / 12); x = raw(k); x = x[int(.35 * SR):int((len(x) / SR - 1.2) * SR)]; x = pitch(x, by); x = x / np.sqrt((x ** 2).mean()); n = int(sec * SR); y = np.zeros(n); h = len(x); at = -int(r.rand() * h * .5)
    w = np.sin(np.linspace(0, np.pi, h)) ** .8
    while at < n:
        i = max(0, -at); j = min(h, n - at)
        if j > i: y[at + i:at + j] += (x * w)[i:j]
        at += int(h * (.42 + .10 * r.rand()))
    e = np.minimum(np.arange(n) / SR / a, 1) * np.minimum((n - np.arange(n)) / SR / d, 1); return y * np.sin(np.clip(e, 0, 1) * np.pi / 2) ** 2
def bend(x, semis):
    """Everybody sliding the same way, very slowly."""
    v = 2 ** (np.linspace(0, semis, len(x)) / 12); q = np.cumsum(v) - v[0]; return np.interp(np.clip(q, 0, len(x) - 1), np.arange(len(x)), x)

def strings():
    """A hundred seconds of strings that never settle, in C so that they sit under the record."""
    s = 104; Lf, Rg = zeros(s), zeros(s)
    def put(x, at, g, pan):
        for b, w, late in ((Lf, np.cos((pan + 1) * np.pi / 4), 0.), (Rg, np.sin((pan + 1) * np.pi / 4), .013)): at_loop(b, x, at + late, g * w)
    m = lambda n: 'C C# D D# E F F# G G# A A# B'.split().index(n[:-1]) + 12 * (int(n[-1]) + 1)
    for i, pan in enumerate((-.5, .4)): put(lp(bowed('C2', m('C2'), s - .1, .1, .1, 20 + i), 900), 0, .50, pan)                                   # the floor
    put(lp(bowed('E2', m('G2'), 46, 9, 12, 31), 900), 6, .34, .3); put(lp(bowed('E2', m('F#2'), 40, 10, 12, 32), 900), 58, .34, -.3)               # a fifth, and later the note next to it
    put(bowed('tF3', m('D#3'), 30, 9, 10, 41), 14, .13, -.6); put(bowed('vD3', m('C3'), 34, 9, 10, 42), 12, .16, .5)
    put(bend(bowed('tC4', m('C4'), 30, 9, 11, 43), -1.), 40, .10, .7); put(bend(bowed('uE4', m('D#4'), 28, 8, 11, 44), 1.), 43, .08, -.7)          # two notes sliding into each other
    for w, n, at, sec, g, pan in (('wC5', 'C5', 27, 15, .050, -.8), ('wC5', 'C#5', 30, 14, .046, .8), ('wB5', 'B5', 72, 16, .030, .6), ('wB5', 'C6', 75, 15, .030, -.6), ('wG5', 'F#5', 77, 13, .026, .1)): put(hp(bowed(w, m(n), sec, 6, 7, hash(n) % 97), 400), at, g, pan)
    for at, k, by, g, pan in ((50.5, 375552, .5, .55, -.2), (91., 375550, .42, .45, .4)): z = pitch(raw(k), by)[:int(9 * SR)]; z = z / loud(z) * .25; put(z[::-1] * np.linspace(0, 1, len(z)) ** 1.5, at - len(z) / SR, g * .5, pan); put(z, at, g * .35, -pan)       # a gong, scraped, backwards into itself
    z = pitch(raw(396536), .5); put(z / loud(z) * .25, 64.5, .30, .7); z = pitch(raw(396536), .42); put(z / loud(z) * .25, 98., .22, -.7)          # a wet finger on a glass
    z = pitch(raw(274121)[:int(3.2 * SR)], .5); z = z / loud(z) * .25; put(np.sin(np.linspace(0, np.pi, len(z))) * z, 33., .32, 0.); put(np.sin(np.linspace(0, np.pi, len(z))) * z[::-1], 82., .28, .2)            # voices, much too low
    out = []
    for b, sd in ((Lf, 11), (Rg, 12)): r = np.random.RandomState(sd); t = T(6.5); h = r.randn(len(t)) * np.exp(-6.9 * t / 5.2); h = lp(h, 3200, 1) * cl(t / .03); h /= np.sqrt((h ** 2).sum()); w = fftconvolve(np.concatenate([b, b]), h)[len(b):2 * len(b)]; out.append(.55 * b + .75 * w)
    save2('m_strings_loop', out[0], out[1], .050)

def through(x, top, rt=.5, mix=.25): return wet(np.concatenate([x[-int(1.2 * SR):], x]), rt, mix)[int(1.2 * SR):int(1.2 * SR) + len(x)] if top is None else lp(wet(np.concatenate([x[-int(1.2 * SR):], x]), rt, mix)[int(1.2 * SR):int(1.2 * SR) + len(x)], top)
def windows():
    s = 17; x = zeros(s); [at_loop(x, breathe(k, a, d, to, top), at, g) for q, by in ((.6, 1.), (5.0, .92), (9.3, 1.04), (13.4, .96)) for k, a, d, to, top, at, g in ((202271, 3.06, .60, 1.7 * by, .62, q, .75), (430675, 2.08, .74, 1.9 * by, .22, q + 1.8 * by, .9))]                                    # behind the bricks: somebody breathing slowly, and three dull knocks
    x = lp(x, 1500); [at_loop(x, lp(cut(k, a, .6, by, a=.001, d=.2), 700), at, g) for k, a, by, at, g in ((233795, .0, .8, 5.1, .9), (233795, .0, .76, 5.75, .8), (233795, .0, .8, 6.4, .9), (233795, .0, .7, 14.2, .7))]
    [at_loop(x, lp(cut(390858, a, .5, .7, tidy=True, a=.05, d=.2), 1700), at, .42) for a, at in ((.45, 9.6), (.8, 10.4), (1.2, 10.9), (.5, 12.1))]; put_out('w_brick_loop', through(x, 2600, .6, .25))
    s = 19; x = ring(cut(364694, .2, 21.), s, 1.8); [at_loop(x, lp(cut(31107, a, 2.6, .9, a=.3, d=1.2), 1500), at, .16) for a, at in ((3.2, 3.5), (6.1, 11.8))]; at_loop(x, lp(cut(128093, 6., 4.6, .8, a=1., d=1.6), 700), 13.2, .20); put_out('w_sea_loop', x)
    s = 19; x = .8 * ring(hp(cut(256862, 1., 22.), 90), s, 2.5) + .28 * ring(cut(113175, .1, 7.6, .8, a=.6, d=.6), 9.5 / 1, .6)[np.arange(int(s * SR)) % int(9.5 * SR)] + .5 * ring(hp(cut(352421, 2., 14.5), 140), s, 1.5)      # a long way up: wind, and a rope end knocking on hollow steel
    [at_loop(x, cut(181895, a, .5, by, tidy=True, a=.002, d=.3), at, g) for a, by, at, g in ((1.6, 1., 2.2, .5), (3.05, .95, 3.0, .7), (1.6, .9, 8.7, .5), (3.05, 1.05, 9.3, .4), (1.6, 1., 15.8, .6))]; put_out('w_height_loop', x)
    s = 21; x = ring(lp(cut(134772, .3, 22.), 7000), s, 1.2) * .55; [at_loop(x, cut(278985, a, d, 1., tidy=True, a=.25, d=.3), at, g) for a, d, at, g in ((8.8, 2.2, 1.6, .55), (14.1, 3.2, 8.2, .8), (1., 1.4, 15., .45))]      # night outside a motel: crickets, and a fly on the wrong side of the glass
    [at_loop(x, cut(84526, 0, .10, rnd(1.2, 1.6), a=.0004, d=.04), at, .35) for at in (4.1, 4.32, 12.9, 13.0, 18.6)]; put_out('w_neon_loop', x)
    s = 21; x = ring(cut(121142, .2, 21.2), s, .8) * .7; [at_loop(x, hp(cut(120107, a, d, 1.), 120), at, g) for a, d, at, g in ((.5, 1.6, 4.6, .8), (2.4, 1.5, 13.4, .7))]; x += .22 * ring(hp(cut(352421, 2., 14.5), 160), s, 1.5); put_out('w_birds_loop', x)

def shut():
    """The windows that are still nailed shut. One hint each."""
    s = 15; x = zeros(s); [at_loop(x, bp(cut(193059, a, d, .82, a=.12, d=.25), 900, 5200), at, .45) for a, d, at in ((.7, 2.9, 1.2), (6.9, 3.4, 7.4))]                     # needles: a drill at the end of a corridor, and steel on a tray
    [at_loop(x, cut(406270 + k % 4, 0, .16, 1.35 + .1 * k, a=.0008, d=.1), at, .5) for k, at in enumerate((5.6, 5.75, 6.3, 12.8, 13.3))]; put_out('w_needles_loop', through(x, 2600, 1.3, .5))
    s = 15; x = ring(cut(201613, 1., 15.8), s, 1.) + .35 * ring(lp(cut(345793, .2, 7.6, .7), 1500), s, 1.); put_out('w_holes_loop', through(x, 2400, .4, .2))             # holes: a hive in the wall
    s = 16; x = .30 * ring(lp(cut(256862, 2., 22.), 380), s, 2.); [at_loop(x, lp(cut(117512, .02, .09, .55 + .04 * (k % 2), a=.001, d=.06), 1500), .5 + k, .16) for k in range(16)]             # the dark: a clock, boards, and nothing else
    [at_loop(x, cut(*q, .8, tidy=True, a=.05), at, .55) for q, at in (((248258, .07, 1.), 3.6), ((164494, .87, .75), 8.1))]; put_out('w_dark_loop', through(x, None, .7, .25))
    s = 17; x = zeros(s); at_loop(x, cut(336606, .02, 1.5, .9), .6, .35); [at_loop(x, cut(157263, .0, 1.5, 2 ** (n / 12), a=.001, d=.8), at, g) for n, at, g in ((-3, 2.6, .5), (0, 3.2, .5), (4, 3.8, .5), (0, 4.4, .45), (-3, 5.1, .5), (-4, 5.9, .5), (-4, 6.9, .4), (-3, 8.3, .4))]      # clowns: a musical box that gives up, and a laugh from the next room
    at_loop(x, lp(cut(184616, .1, 1.4, .86), 1700), 11.2, .42); put_out('w_clowns_loop', through(x, 3200, 1.1, .4))
    s = 15; x = zeros(s); [at_loop(x, cut(387215, a, d, 1.15, a=.35, d=.5), at, g) for a, d, at, g in ((0., 2.6, 1., .7), (2.4, 3.2, 6.2, .9))]; [at_loop(x, cut(406089, a, d, .8, a=.3, d=.5), at, .32) for a, d, at in ((.5, 1.7, 4.2), (2.2, 1.9, 11.2))]; at_loop(x, lp(cut(426815, .3, 3.6, .5, a=.6, d=.9), 2600), 9.2, .3); put_out('w_snakes_loop', through(x, 4200, .4, .18))
    s = 14; x = zeros(s); [at_loop(x, claws(R.randint(8, 15), rnd(1.0, 1.5), (.07, .11)), at, rnd(.6, 1.)) for at in (.4, 1.3, 4.1, 4.9, 5.3, 8.8, 9.2, 11.9)]; [at_loop(x, hp(cut(253638, a, d, 1.15, a=.08, d=.25), 300), at, .55) for a, d, at in ((.6, 1.1, 1.9), (4.2, .8, 6.3), (7.7, 1.5, 10.0))]; [at_loop(x, crackle(.8, .3), at, .28) for at in (2.4, 6.9, 7.1, 12.8)]; put_out('w_spiders_loop', through(x, 5200, .5, .22))
    s = 18; x = zeros(s); [at_loop(x, lp(cut(403600, a, .55, .8, a=.01, d=.2), 380), at, 1.) for a, at in ((9.7, 1.), (11.8, 1.95), (9.7, 2.9), (11.8, 3.9), (9.7, 4.95))]; [at_loop(x, lp(cut(*q, .7, tidy=True, a=.05), 1500), at, .7) for q, at in (((248258, 1.75, .65), 5.6), ((164494, .87, .75), 12.7))]      # being watched: footsteps overhead. They stop when they are above you.
    at_loop(x, lp(cut(402461, 9.8, .5), 1800), 15.6, .35); put_out('w_watched_loop', through(x, None, .8, .3))

def house():
    s = 24; x = ring(lp(cut(256862, 2., 22.), 380), s, 3.) + .16 * ring(lp(cut(352421, 2., 14.), 900), s, 2.); put_out('attic_loop', x)
    for i, (k, a, d, by) in enumerate(((248258, .07, 1., .74), (164494, .87, .75, .70), (248258, 1.75, .65, .66), (379288, 3.6, 1.1, .62), (265754, 6.7, 1.0, .72), (248258, .07, .9, .60))): put_out(f'm_creak{i}', wet(cut(k, a, d, by, tidy=True, a=.05, d=.15), .9, .28))
    for i, a in enumerate((4.4, 1.6)): put_out(f'm_lamp{i}', wet(cut([104098, 104095][i], [.2, .4][i], .9, [1.1, 1.25][i], tidy=True, a=.08, d=.25), .6, .2))                         # the lamp on its hook

def spills():
    d = 6.; x = zeros(d); add(x, cut(224011, .05, 2.7, .82, a=.02, d=1.2), .0, 1.2); add(x, cut(364694, 12.3, 5., .9, a=.3, d=1.8), .3, .8); add(x, cut(143247, 6.4, 5.6, .85, a=.4, d=1.6), .25, .75)          # over the sill and onto the boards
    for a, g in ((.35, 1.), (.62, .8), (1.0, .7), (1.7, .5), (2.6, .4)): add(x, cut([269007, 269010, 189504][int(a * 10) % 3], .0, .7, rnd(.6, .85), a=.002), a, g)
    put_out('spill_sea', wet(x, .6, .16)); x = zeros(.5); add(x, lp(cut(269010, .12, .3, .9, a=.001), 3500), 0, .8); add(x, lp(cut(137080, 0, .18, .7, a=.0008), 1600), 0, .9); put_out('fish_slap0', x); x = zeros(.45); add(x, lp(cut(189504, 0., .2, .8, a=.001), 3000), 0, .8); add(x, lp(cut(137082, 0, .18, .8, a=.0008), 1800), 0, .9); put_out('fish_slap1', x)
    d = 5.5; x = zeros(d)
    for k in range(120): at = d * rnd(0, .93) ** 1.2; add(x, claws(R.randint(4, 9), rnd(1.6, 2.4), (.05, .08)), at, rnd(.35, .9))
    for k in range(70): add(x, crackle(rnd(1., 1.6), rnd(.1, .35)), d * rnd(0, .92), rnd(.2, .6))
    [add(x, cut([137080, 137082, 137081, 137084, 137085][k % 5], 0, .18, rnd(.9, 1.15), a=.0008), rnd(.2, 2.8), rnd(.5, 1.)) for k in range(14)]; x *= np.interp(T(d), (0, .5, 2.6, d), (.4, 1., .9, .15)); put_out('spill_bugs', wet(x, .4, .12))
    d = 6.; x = zeros(d); y = hp(cut(256862, 5.6, 5.8), 110); add(x, y * np.interp(np.arange(len(y)) / SR, (0, .35, 1.6, 4., 5.8), (.1, 1.3, 1., .8, .1)), 0, 1.3); add(x, cut(113173, .4, 5., 1.15, a=.4, d=1.2), .2, .35); add(x, cut(427549, .3, 5.2, 1., a=.3, d=1.), .3, .6)            # a gust, rain on the floor, and every sheet of paper in the room
    for a, b in ((.3, 8.6), (.9, 12.9), (1.5, 15.2), (2.4, 9.0), (3.2, 13.4)): add(x, cut(382654, b, 1.1, rnd(.95, 1.2), a=.03, d=.3), a, .7)
    [add(x, cut(332661, .01, .25, rnd(.9, 1.2)), a, .5) for a in (.25, .38, .55, .8, 1.9, 2.0)]; put_out('spill_gust', x)
    d = 5.; x = zeros(d)                                                                                        # wings, close
    for a, k, b, s, g in ((.0, 153277, .0, 1.1, .5), (.25, 94932, .1, 1.3, 1.), (.9, 94932, .2, 1.2, .8), (.5, 153277, .1, 1., .4), (1.7, 94932, .1, 1.3, .6), (.1, 207387, .15, 1.2, .5), (1.3, 207387, .15, 1.6, .4)): add(x, hp(cut(k, b, s, rnd(.95, 1.1), a=.02, d=.2), 110), a, g)
    for a, b, g in ((.6, 1.5, .8), (2.2, 3.0, .5), (3.1, 3.4, .35)): add(x, cut(129264, b, .9, rnd(.92, 1.02), a=.02, d=.2), a, g)
    put_out('spill_birds', wet(x, .6, .16))
    d = 6.; x = zeros(d); add(x, cut(379288, .2, 3.6, .60, a=.2, d=.6), .0, 1.1); add(x, cut(379288, 3.8, 3.2, .52, a=.3, d=.8), 1.5, .9); add(x, cut(265754, 6.6, 1.8, .55, a=.1, d=.5), 2.0, .8); add(x, lp(cut(431390, .2, 2.4, .9, a=.3, d=.8), 420), .1, .5); add(x, lp(cut(431390, .2, 2.4, .8, a=.3, d=.8), 400), 2.3, .45)      # the walls making up their mind
    for k in range(5): add(x, hp(cut(390858, .3 + .1 * k, 1.1, .45, tidy=True, a=.1, d=.4), 200), .4 + .9 * k, .7)
    grit = hp(lp(cut(426815, .2, 4., 1.6, a=.3, d=1.), 7000), 1800); add(x, grit, .8, .35); add(x, grit[::-1], 2.6, .3); put_out('spill_brick', wet(x, .8, .2))
    x = zeros(1.6); add(x, lp(cut(400997, .02, .9, .8), 500), 0, 1.2); add(x, cut(421478, .055, .5, .8, a=.0008), 0, .6); add(x, cut(379407, .01, .25, .7), .02, .5); put_out('m_thud', wet(x, 1.1, .3))

def dark():
    """A breath of cold air from inside, and after that nothing but the size of the dark. And a small thing that lands on the boards."""
    d = 5.4; x = zeros(d); y = hp(cut(256862, 5.6, 3.2), 90); add(x, y * np.interp(np.arange(len(y)) / SR, (0, .30, .62, 1.6, 3.2), (.05, 1.3, .55, .14, .0)), 0, 1.2); add(x, lp(cut(379288, .2, 4.4, .55, a=1.2, d=.5), 420), .7, .75); put_out('spill_dark', wet(x, .9, .22))
    x = zeros(.22); add(x, hp(cut(137081, 0, .16, 1.9, a=.0005, d=.05), 500), 0, 1.); put_out('m_tick', x)

def needles():
    """The syringes. What hits what, when and how hard comes out of the fall itself (tools/needle_fall.json, written by fall_menu_needles.gd)."""
    d = 4.9; x = zeros(d); SMALL = ((406443, .04, .18), (406441, .02, .20), (406437, .10, .18), (406436, .02, .18), (406445, .04, .22), (406438, .02, .22), (406433, .04, .18), (406432, .04, .14), (406431, .04, .18), (406427, .02, .20), (406428, .02, .16), (406429, .04, .20)); BOARD = (137080, 137081, 137082, 137084, 137085); DISH = ((155903, .22, .2), (155903, 2.22, .3), (155903, .88, .42))
    def steel(by): k, a, l = pick(SMALL); return hp(cut(k, a, l, by, a=.0008, d=.08), 500)
    for t, j, what, who in (h[:4] for h in json.load(open(os.path.join(HERE, 'needle_fall.json')))['hits']):
        g = min((j / .05) ** .60, 1.6)
        if t > d - .5 or what == 'stuck': continue
        if who == 'dish': add(x, cut(155903, 3.36, .76, .78 if j > .2 else rnd(.9, 1.05), a=.001), t, .9 * g) if j > .02 else None; add(x, lp(cut(BOARD[1], 0, .18, .6, a=.0008), 900), t, .8 * g)
        elif what == 'dish': add(x, cut(*pick(DISH), rnd(1., 1.2), a=.001, d=.1), t, .7 * g); add(x, steel(rnd(1.3, 1.8)), t, .4 * g)
        elif what == 'needle': add(x, steel(rnd(1.35, 2.1)), t, .55 * g)
        else: add(x, hp(cut(pick(BOARD), 0, .18, rnd(1.2, 1.7), a=.0006, d=.06), 160), t, (.75 if what == 'floor' else .45) * g); add(x, steel(rnd(1.2, 1.9)), t, .36 * g)
    add(x, cut(405761, .10, 2.10, .92, a=.004, d=.5), .73, .55)                                                       # the dish spins itself to rest
    bed = cut(377982, 1.20, 2.2, 1.25, a=.10, d=.6); add(x, hp(bed, 400), .36, .28)                                   # and the rest of them, sliding
    for a, l, by, at, g in ((1.16, .36, .55, .02, .40), (.02, .26, .60, .30, .22), (2.62, .26, .42, 2.86, .20), (1.16, .36, .40, 3.22, .22)): add(x, hp(cut(412430, a, l, by, a=.02, d=.08), 300), at, g)
    add(x, cut(345102, .78, .9, .9, a=.01, d=.3), .0, .50); add(x, lp(cut(367328, 2.96, 1.0, 1., a=.05, d=.4), 2600), .0, .40); add(x, lp(cut(367328, 5.18, 1.0, .95, a=.05, d=.4), 2200), 2.3, .25)
    put_out('spill_needles', wet(x, .7, .14), 90)
    for i in range(3): y = zeros(.9); add(y, cut(BOARD[i], 0, .18, [1.0, 1.15, .92][i], a=.0005), 0, 1.); add(y, hp(cut(259559, [1.06, 1.84, .20][i], .12, 1.1, a=.0008), 900), 0, .35); add(y, hp(cut(82801, .92, .36, [2.3, 2.6, 2.1][i], a=.001, d=.12), 300), .004, .30); add(y, steel(1.4), .002, .25); put_out(f'stick{i}', wet(y, .4, .12), 90)
    y = zeros(2.6); add(y, cut(BOARD[2], 0, .18, .72, a=.0005), 0, 1.); add(y, lp(cut(400997, .02, .5, .9), 500), 0, .5); add(y, hp(cut(259559, 1.06, .12, .8, a=.0008), 700), 0, .4)
    hum = cut(82801, .92, .36, 1.35, a=.001, d=.10); [add(y, hum, .004 + .085 * k, .42 * .62 ** k) for k in range(8)]; add(y, steel(1.1), .002, .3); put_out('stick_last', wet(y, 1.5, .30), 70)

def storm():
    """The ninth window: a garden on a fine day with something a long way off, and what comes in when it is opened."""
    s = 19; x = .55 * ring(cut(427435, 2., 21., 1., tidy=True, a=.4, d=.4), s, 2.) + .16 * ring(cut(389739, 0., 9.2, .97, tidy=True, a=.2, d=.3), 9.5, .5)[np.arange(int(s * SR)) % int(9.5 * SR)] + .22 * ring(hp(cut(361414, 2., 20., .8, a=.4, d=.4), 90), s, 2.5)
    [at_loop(x, lp(cut(k, a, d, by, a=.5, d=2.), hi), at, g) for k, a, d, by, hi, at, g in ((341945, 1.6, 8.6, .82, 520, 3.5, 1.1), (434155, .3, 8., .86, 700, 11.5, 1.3))]; put_out('w_storm_loop', x, 48, -15.)
    d = 6.4; x = zeros(d); g = cut(361414, 6., 5.8, .8, a=.02, d=1.8); add(x, g * np.interp(np.arange(len(g)) / SR, (0, .35, .7, 3., 7.), (.15, .3, 1., .8, .2)), 0, 1.1); add(x, cut(232841, 3.06, .10, 1.4, a=.0005, d=.02), .36, .5); add(x, cut(264826, 7.6, 5.6, .94, a=.002, d=2.4), .38, 1.5); add(x, low(40, .4, 1.2), .39, 1.1)
    h = cut(232288, .5, 4.4, .9, a=.12, d=1.4); add(x, h, .62, .8); add(x, cut(163364, 3.72, .5, 1.2, tidy=True, a=.001, d=.2), .66, .22); add(x, lp(cut(394959, .3, 3.6, .92, a=.05, d=2.), 1600), 2.4, .5); put_out('spill_storm', x, 40)
    for i, (k, a) in enumerate(((341945, 1.6), (336314, 1.2))): put_out(f'm_far{i}', lp(cut(k, a, 5.6, .86, a=.12, d=2.6), 900), 42)
    for i in range(3): y = zeros(.45); add(y, cut(248236, .61, .10, .62 + .13 * i, a=.0005, d=.04), 0, 1.); add(y, cut(248236, .61, .06, .95 + .1 * i, a=.0005, d=.03), .10 + .02 * i, .35); put_out(f'm_stone{i}', wet(y, .35, .10), 90)

def snakes():
    """The tenth window: what comes over the sill. One drop after another onto the boards, and scales on wood."""
    d = 6.4; x = zeros(d); add(x, cut(97167, 3.9, 2.0, .85, tidy=True, a=.1, d=.6), .0, .9); add(x, lp(hp(cut(97171, 4.05, 2.3, .8, tidy=True, a=.2, d=.8), 300), 4200), .5, .8)
    for i in range(8):
        at = .08 + .26 * i + .05 + .47; k = BOARDS[i % len(BOARDS)]; add(x, lp(cut(k, 0, .18, rnd(.50, .72), a=.0008, d=.07), 1300), at, rnd(.45, .75)); add(x, low(rnd(60, 80), .05, .25), at, .28); add(x, hp(cut(97167, 7.98, .35, rnd(.8, 1.1), tidy=True, a=.002, d=.15), 250), at + .01, .5); add(x, lp(hp(cut(190463, 5.35, 1.5, rnd(.85, 1.05), tidy=True, a=.2, d=.6), 400), 5000), at + .1, .34)
    add(x, cut(343928, .16, .70, .92, tidy=True, a=.05, d=.25), 4.1, .55); put_out('spill_snakes', wet(x, .6, .13), 45)

BOARDS = (137080, 137081, 137082, 137084, 137085)
def desk():
    """The consent form: a pen on paper, the board it lies on, and the catches of the windows when you have signed."""
    x = ring(np.concatenate([cut(392153, 7.4, 2.7, tidy=True, a=.02, d=.02), cut(392153, 9.2, 2.2, .94, tidy=True, a=.02, d=.02)]), 3.4, .4); put_out('pen_loop', x, 150)
    x = zeros(2.0); [add(x, cut(392153, a, d, by, tidy=True, a=.012, d=.03), at, g) for a, d, by, at, g in ((4.5, .45, 1., .10, .9), (7.44, .75, 1.05, .58, 1.), (2.70, .08, 1., 1.38, .8), (8.9, .38, .95, 1.50, 1.))]; put_out('pen_sign', x, 150)
    x = zeros(.5); add(x, cut(119848, 1.68, .16, .9, a=.001), .02, .6); add(x, cut(366897, 12.12, .1, .8, a=.001), .09, .25); put_out('pen_up', x, 120)
    x = zeros(.6); [add(x, cut(119848, a, .15, by, a=.0008), at, g) for a, by, at, g in ((3.10, .8, .01, 1.), (5.94, .85, .10, .5), (6.64, .9, .16, .25))]; put_out('pen_down', x, 120)
    x = zeros(1.1); [add(x, cut(119848, [1.68, 3.10, 5.94, 6.64, 5.26][k % 5], .12, .82 + .03 * k, a=.0008), at, g) for k, (at, g) in enumerate(((.02, .7), (.13, .6), (.23, .55), (.34, .6), (.47, .5), (.62, .4), (.80, .3)))]; put_out('pen_roll', x, 120)
    x = zeros(.8); add(x, cut(364106, .05, .55, 1.25, a=.02, d=.2), 0, .5); add(x, cut(386203, 0, .12, .8, a=.001), .06, .35); add(x, hp(cut(392153, 9.4, .4, .7, tidy=True, a=.03, d=.1), 700), .14, .3); put_out('board_up', x, 100)
    x = zeros(.7); add(x, cut(316956, .02, .5, .62, a=.001, d=.2), 0, 1.); add(x, cut(386203, 0, .12, .9, a=.001), .012, .28); add(x, cut(364106, 3.92, .2, 1.1, a=.002), .03, .5); put_out('board_down', x, 90)
    for i, (k, a, d, by) in enumerate(((235661, 1.46, .5, .72), (181160, 4.10, .55, .78), (235661, .48, .45, .68))):                       # an iron catch that has not moved for a while, and the sash settling under it
        x = zeros(1.1); add(x, cut(k, a, d, by, tidy=True, a=.002, d=.1), 0, .9); add(x, cut(421030, [5.0, 7.94, 3.42][i], .3, .8, tidy=True, a=.002, d=.15), [.36, .30, .34][i], .8); put_out(f'latch{i}', x, 90)

def trap():
    """The stand goes down through the floor: a bolt, an old motor under the boards that has to get going first, and a hatch that slides shut and locks."""
    x = zeros(1.0); add(x, cut(176227, 0, .8, .62, tidy=True, a=.001, d=.4), .0, 1.); add(x, cut(316956, .02, .5, .55, a=.001, d=.2), .012, .8); add(x, cut(176227, 1.25, .6, .8, tidy=True, a=.001, d=.3), .20, .35); put_out('trap_latch', lp(wet(x, .5, .14), 6500), 45)
    n = int(5.3 * SR); t = np.arange(n) / SR; m = cut(28008, .4, 9.6, 1., tidy=True, a=.05, d=.2); v = .50 * np.clip(t / .7, .15, 1) ** .6 * (1 - .75 * np.clip((t - 4.35) / .9, 0, 1) ** 1.5) * (1 + .012 * np.sin(2 * np.pi * 1.1 * t)); q = np.cumsum(v); m = np.interp(np.clip(q, 0, len(m) - 1), np.arange(len(m)), m)
    x = lp(m, 1500) * np.clip(t / .25, 0, 1) * np.clip((5.25 - t) / .9, 0, 1) ** 1.3; x = x / np.abs(x).max() * .62
    for at, k, a, d, by, g in ((.12, 214877, .3, 1.3, .55, .34), (1.7, 214877, .5, 1.2, .48, .26), (3.0, 214877, .3, 1.3, .62, .20), (4.55, 176227, 5.0, .9, .55, .5)): add(x, cut(k, a, d, by, tidy=True, a=.02 if k == 214877 else .001, d=.3), at, g)
    put_out('trap_down', wet(x, .7, .16), 40)
    x = zeros(1.5); add(x, cut(364106, .05, .6, .55, a=.05, d=.2), .0, .7); add(x, lp(cut(28008, 2., 1.0, .62, tidy=True, a=.3, d=.2), 1800), .0, .5); put_out('trap_slide', wet(x, .5, .12), 60)
    x = zeros(1.6); add(x, cut(316956, .02, .5, .42, a=.001, d=.2), .0, 1.); add(x, cut(BOARDS[1], 0, .8, .6, a=.001, d=.3), .004, .9); add(x, cut(176227, 5.0, .8, .7, tidy=True, a=.001, d=.4), .055, .4); put_out('trap_shut', wet(x, .9, .22), 36)

def locked():
    """Boards nailed over a window: somebody tries it, the nails come out of the wood, the boards land on the floor. And the sign with the tickets, on its ropes."""
    WOOD = (349273, 349266, 349271, 349263)
    for k in (0, 1):
        x = zeros(1.1); [add(x, cut(BOARDS[(k + j) % 5], 0, .35, by, tidy=True, a=.001, d=.2), at, g) for j, (at, by, g) in enumerate(((0., .74, 1.), (.105, .82, .75), (.19, .70, .85), (.31, .9, .35)))]; add(x, cut(214877, .75, .4, .9, tidy=True, a=.02, d=.2), .02, .16); put_out('boards_rattle%d' % k, wet(x, .6, .14), 60)
    for k, (i, at, sec, by) in enumerate(((104094, .55, .45, .78), (104097, .60, .75, 1.25), (104094, 1.55, .40, .70))):
        x = zeros(1.2); add(x, cut(i, at, sec, by, tidy=True, a=.004, d=.05), 0, .55); n = min(sec / by, .55); add(x, cut(354104, 2.28, .28, .9 + .1 * k, tidy=True, a=.001, d=.15), n - .02, .8); add(x, cut(BOARDS[k], 0, .3, .8, tidy=True, a=.001, d=.2), n, .5); put_out('plank_nail%d' % k, wet(x, .6, .16), 90)
    for k, i in enumerate((349273, 349266, 349271)):
        x = zeros(1.5); at = {349273: .38, 349266: .28, 349271: .50}[i]; add(x, cut(i, at, .9, .72, tidy=True, a=.001, d=.3), 0, 1.); add(x, lp(cut(BOARDS[k + 1], 0, .4, .5, a=.001, d=.25), 420), 0, .8); put_out('plank_fall%d' % k, wet(x, .7, .18), 45)
    x = zeros(1.1); [add(x, cut(386173, .0, .62, .86 + .10 * j, a=.02, d=.12), .26 * j, .30 + .1 * j) for j in range(3)]; put_out('sign_run', lp(wet(x, .6, .16), 7000), 150)
    x = zeros(1.3); add(x, cut(349263, .37, .5, .9, tidy=True, a=.001, d=.3), 0, .9); add(x, cut(BOARDS[2], 0, .4, .9, a=.001, d=.25), .0, .5); add(x, cut(214877, .75, .5, 1.25, tidy=True, a=.02, d=.2), .08, .28); add(x, cut(349266, .28, .4, 1.1, tidy=True, a=.001, d=.2), .26, .18); put_out('sign_catch', wet(x, .6, .14), 70)
    x = zeros(1.4); [add(x, cut(386172, .0, .45, .84 + .06 * j, a=.02, d=.1), .24 * j, .55 - .09 * j) for j in range(4)]; put_out('sign_up', lp(wet(x, .6, .18), 6500), 150)

def studio():
    """The fridge in the studio's picture: it hums, the seal lets go, the hinge gives, and somebody pulls it shut again from the inside. The times are those in core/studio.gd."""
    x = zeros(6.); h = cut(433860, 2., 5.2, .82, a=.9, d=.05); h = h / loud(h); n = min(len(h), int(4.25 * SR)); h = h[:n]; h[-int(.03 * SR):] *= np.linspace(1, 0, int(.03 * SR)); add(x, h, 0, .10)
    add(x, cut(209533, .12, .55, .82, tidy=True, a=.002, d=.3), 1.78, .60); add(x, cut(394673, 5.0, 1.9, .95, tidy=True, a=.2, d=.6), 1.95, .30)
    add(x, cut(212956, 4.98, 1.7, .80, tidy=True, a=.0004, d=.9), 4.22, 1.25); add(x, lp(cut(212956, 4.98, 1.2, .5, a=.0004, d=.6), 300), 4.22, .9)
    put_out('studio', wet(x, 1.3, .20), 38)

if __name__ == '__main__':
    for f in sys.argv[1:] or ('record', 'strings', 'windows', 'shut', 'house', 'spills', 'needles', 'storm', 'snakes', 'desk', 'trap', 'locked', 'studio'): globals()[f]()
    credits()
