#!/usr/bin/env python3
"""The real sounds of "The Eye of the Needle": a wall clock, rain on a roof light, steel laid down on steel, a chair that goes up.
Usage: python3 tools/build_clinic_real.py [room chair steel eye blood mishaps]"""
import sys
import numpy as np
from real import *
THUD = ((401041, 3.54), (330523, .0), (389665, .46), (330523, .52))

def room():
    save('e_clock_loop', ring(cut(414469, .2, 11.4), 10, .35))
    s = 16; x = zeros(s); at_loop(x, cut(394934, .3, 13., a=.5, d=.6), 0, 1.); at_loop(x, cut(394936, .2, 9.2, .8, a=.5, d=.6), 6., .9); x += .30 * lp(ring(cut(398741, 1.4, 20., .85), s, 2.), 2600); save('e_rain_loop', x)
    x = zeros(.7); add(x, cut(84526, 0, .15, .9, a=.0004), 0, 1.); add(x, cut(379407, .01, .22, 1.1), .03, .9); save('e_pop', x)
    x = zeros(1.3); add(x, cut(164090, .20, .95, .72, a=.004, d=.03), 0, 1.); save('e_buzz', wet(lp(x, 1100, 2), .9, .35))                                 # through a wall
    x = zeros(.25); add(x, cut(249931, .70, .14, .9, a=.001), 0, 1.); add(x, cut(249931, 1.06, .12, 1.1, a=.001), .075, .5); save('e_button', x)

def blood():
    x = zeros(1.5); add(x, cut(405662, .60, .30, .92, a=.004), 0, .9); add(x, cut(405662, 1.22, .24, .95, a=.003), .42, 1.); add(x, cut(405664, .16, .32, .9, a=.003), .86, .8); save('e_tape', x)
    for i, (k, at, by) in enumerate(((166325, .29, .92), (166317, .26, 1.0), (351623, .505, .80))): x = zeros(.7); add(x, cut(k, at, .34, by, a=.002, d=.12), 0, 1.); save(f'e_drip{i}', wet(x, .35, .10), -4.)          # single drops, and you hear the bubble each of them leaves

def mishaps():
    x = zeros(.5); add(x, cut(322415, .0, .45, .95, a=.001), 0, 1.); save('e_snap', hp(x, 900))
    y = cut(344664, .0, 4., .9); pk = events(y); x = zeros(2.0)
    for i in range(4): k = pk[i % len(pk)]; add(x, y[max(k - 1500, 0):k + 9000], i * .5, 1. - .1 * (i % 2))
    save('e_spurt_loop', lp(hp(x, 300), 6500))
    for i, (id_, a, d) in enumerate(((411034, .0, .6), (402402, .0, .5), (411034, .05, .4))): z = cut(id_, a, 3., .9); k = events(z)[0]; x = zeros(.5); add(x, z[max(k - 900, 0):k + 16000], 0, 1.); save(f'e_splat{i}', lp(x, 5200 - 900 * i))
    for i, id_ in enumerate((418520, 418515)): z = cut(id_, .0, 3., .9); k = int(np.argmax(np.abs(z))); x = zeros(.35); add(x, z[max(k - 300, 0):k + 9000], 0, 1.); save(f'e_pick{i}', hp(x, 1500))
    z = cut(395824, .0, 5., .9); k = events(z); x = zeros(.9); add(x, z[max(k[-1] - 300, 0):k[-1] + 9000], 0, 1.); add(x, z[max(k[-2] - 300, 0):k[-2] + 7000], .16, .35); add(x, z[max(k[-1] - 300, 0):k[-1] + 5000], .25, .15); save('e_pin', hp(x, 2600))
    x = zeros(4.0); y = cut(413645, .5, 5., .9)
    for i, k in enumerate(events(y)[:6]): add(x, y[max(k - 2500, 0):k + 11000], i * .60, .8)
    save('e_draw', lp(x, 3200))
    for i in range(2): save(f'e_wipe{i}', lp(cut(405662, .60 + .62 * i, .34, .9, a=.02), 3000))

def events(y):
    """Where the loud moments are."""
    e = np.convolve(np.abs(y), np.ones(400) / 400, 'same'); out = []; hush = 0
    for i in np.argsort(-e)[:200000:40]:
        if all(abs(i - j) > 9000 for j in out): out.append(int(i))
        if len(out) >= 8: break
    return sorted(out)

def chair():
    s = 2.4; x = ring(cut(116608, 16.5, 1.3, .30), s, .4) + .5 * ring(lp(cut(271069, 2.2, 1.9, .55), 1600), s, .4); save('e_motor_loop', lp(x, 2400))
    for i, (a, d, by) in enumerate(((.58, .30, .62), (2.06, .46, .7))):
        x = zeros(1.1); add(x, lp(cut(105069, 0, .48, .55, a=.05, d=.2), 2200), 0, 1.2); add(x, lp(cut(105069, 0, .48, .7, a=.05, d=.2), 2000), .35, .7); add(x, cut(389687, a, d, by, a=.02, d=.1), .12, .30); add(x, cut(*THUD[1], .2, 1.2, a=.001), .78, .35); save(f'e_stool{i}', x)
    x = zeros(1.2); [add(x, cut(386207, a, .09, by, a=.0008), t, g) for a, by, t, g in ((.0, 1., 0, .6), (.0, 1.1, .11, .7), (.48, 1., .21, .8), (.66, 1., .30, .9), (.48, 1.1, .38, 1.))]; add(x, lp(cut(128331, .76, .5, .8, a=.05, d=.2), 1800), .05, .5); add(x, cut(*THUD[2], .2, a=.001), .40, .7); save('e_strap', x)
    for i, (k, a, d, by) in enumerate(((386207, .0, .12, .8), (386207, .66, .08, .75), (386207, .48, .08, .7))):
        x = zeros(.5); add(x, cut(k, a, d, by, a=.0006), 0, 1.); add(x, cut(249931, .70, .14, .7, a=.001), .018, .7); add(x, cut(*THUD[3], .14, 1.5, a=.001), 0, .5); add(x, cut(406428, .02, .16, .8), .02, .25); save(f'e_click{i}', x)

def steel():
    for i, (k, a, d, by) in enumerate(((406427, .02, .2, .9), (406428, .02, .16, .85), (406429, .04, .2, .95), (155903, .22, .2, .8), (155903, 2.22, .3, .9))):
        x = zeros(1.1); add(x, cut(k, a, d, by, a=.0008), 0, 1.); add(x, cut(418520, 2.04, .22, 1.2 + .1 * i, a=.001, d=.1), .01, .45); add(x, cut(k, a, d * .6, by * 1.1, a=.0008), .07 + .02 * i, .35); save(f'e_steel{i}', wet(x, .5, .12))
    x = zeros(1.8); add(x, cut(155903, 3.36, .76, .85), 0, 1.); add(x, cut(155903, .88, .42, .75), .55, .7); add(x, cut(418520, 2.04, .22, .8), .9, .8); save('e_tray', wet(x, .5, .12))
    x = zeros(1.1); [add(x, cut(418520, 2.04, .09, by, a=.0008, d=.05), t, g) for t, by, g in ((0, 2.1, .8), (.24, 2.2, 1.), (.46, 2.1, .9))]; save('e_flick', x)
    x = zeros(1.4); add(x, cut(128331, .80, 1.2, 1.25, a=.08, d=.3), 0, 1.); add(x, cut(128331, .30, .26, 1.4), .9, .7); save('e_glove', x)
    x = zeros(.8); add(x, cut(426268, .90, .08, .9, a=.001), 0, 1.); add(x, cut(406428, .02, .16, 1.2), .02, .5); add(x, cut(426268, 2.18, .08, 1.1, a=.001), .22, .8); save('e_clip', x)
    x = zeros(.5); add(x, hp(cut(431448, .0, .30, 1.5, tidy=True, a=.002, d=.12), 200), 0, 1.); add(x, cut(406428, .02, .16, 1.9), .015, .18); save('e_cap', x)

def eye():
    x = zeros(1.1); add(x, cut(166316, .165, .22, .94, a=.002, d=.09), 0, 1.); add(x, cut(351623, 1.075, .30, .82, a=.002, d=.12), .012, .30); save('e_drop', wet(x, .30, .08), -1.)          # in your own eye: big, round and near
    for i, (at, by) in enumerate(((.165, 1.), (3.355, 1.04), (2.075, .97))): x = zeros(.5); add(x, cut(351623, at, .28, by, a=.0015, d=.10), 0, 1.); save(f'e_plip{i}', wet(x, .30, .08), -6.)          # off the point of a needle
    x = zeros(1.2); add(x, lp(cut(382673, 2.85, .16, .8, a=.001), 1700), 0, 1.); add(x, lp(cut(431448, .0, .35, .6, tidy=True, a=.02, d=.2), 1200), .05, .9); add(x, low(62, .10, .4), 0, .8); save('e_prick', x)
    x = zeros(3.4); add(x, lp(cut(137028, .03, .9, .42, a=.2, d=.8), 800), 0, 1.); add(x, lp(cut(137028, .2, .7, .34, a=.3, d=.8), 600), 1.1, .9); save('e_fill', x)

if __name__ == '__main__':
    for q in sys.argv[1:] or ['room', 'chair', 'steel', 'eye', 'blood', 'mishaps']: globals()[q]()
    credits()
