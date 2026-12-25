#!/usr/bin/env python3
"""The real sounds of "Hole in One": a box of matches, fingernails on skin, a plaster that comes off, something that lets go.
Usage: python3 tools/build_skin_real.py [box skin pull thread cover spill next_door]"""
import sys
import numpy as np
from real import *
from build_clinic_real import events, zeros

def box():
    x = zeros(1.2); add(x, cut(215476, 1.16, .30, 1.9, a=.02, d=.12, lo=500), 0, .55); [add(x, cut(288936, a, .16, by, a=.002), t, g) for a, by, t, g in ((.74, 1.0, .10, .35), (1.12, 1.1, .26, .28), (1.70, .95, .36, .30))]; save('h_box', wet(x, .4, .15))
    x = zeros(1.0); add(x, cut(288936, 1.70, .16, .9, a=.002), 0, .6); add(x, cut(215476, 7.02, .20, 1.7, a=.004, lo=300), .02, .5); save('h_box_down', wet(x, .4, .15))

def skin():
    for i, (a, d, by) in enumerate(((3.80, .52, 1.), (4.28, .50, .96), (3.16, .50, 1.05), (2.34, .60, .98))): save(f'h_scratch{i}', hp(cut(402153, a, d, by, tidy=True, a=.02, d=.08), 500), .8)
    # a plaster that has been on for days
    y = zeros(1.6); add(y, cut(235499, 1.24, .42, .72, a=.02, d=.1), .0, .7); add(y, cut(235499, .34, .36, .8, a=.02, d=.1), .42, .8); add(y, cut(405586, 7.22, .5, 1.25, a=.02, d=.12), .66, .45); save('h_plaster', hp(y, 250))
    # one of them opens: lips coming apart
    for i, (k, a, by) in enumerate(((235499, 1.26, 1.5), (235499, .12, 1.4), (413645, 5.0, 1.9), (235499, .86, 1.7), (413645, 7.6, 2.1))):
        y = cut(k, a, .5, by); q = events(y); x = zeros(.28); add(x, y[max(q[0] - 300, 0):q[0] + 4200] * np.linspace(1, 0, len(y[max(q[0] - 300, 0):q[0] + 4200])), .0, 1.); save(f'h_open{i}', hp(x, 700))
    s = 6; x = zeros(s); [at_loop(x, cut(413645, a, d, by, a=.05, d=.1), t, g) for a, d, by, t, g in ((7.4, 1.6, 2., .1, .5), (8.8, 1.8, 1.8, 1.3, .7), (1.0, 2., 2.1, 2.5, .5), (3.0, 1.5, 1.9, 3.9, .7), (10.2, 1.2, 2.2, 5.0, .6))]; save('h_squirm_loop', lp(hp(x, 900), 7000))

def pull():
    s = 3; x = zeros(s); [at_loop(x, cut(235499, a, d, by, a=.04, d=.08), t, g) for a, d, by, t, g in ((.34, .36, .62, .0, 1.), (1.24, .40, .55, .7, .9), (.82, .30, .6, 1.5, 1.), (1.26, .38, .7, 2.1, .8))]; x += .35 * ring(lp(cut(347353, .80, 1.7, .55, a=.05, d=.2), 1800), s, .3); save('h_pull_loop', x)
    for i, (a, by, k2, a2) in enumerate(((8.90, 1.75, 413645, 4.9), (3.48, 1.9, 413645, 7.9), (10.42, 1.6, 328816, 9.1), (2.10, 1.85, 413645, 2.2))):
        y = cut(434143, a, .36, by, a=.002); q = int(np.argmax(np.abs(y))); x = zeros(.6); add(x, y[max(q - 200, 0):q + 5000], .0, .8); add(x, cut(k2, a2, .32, 1.25, a=.004, d=.2), .015, .9); add(x, cut(389178, .32, .10, 1.2, a=.001), .0, .35); save(f'h_pop{i}', hp(x, 140))

def thread():
    s = 3; x = ring(cut(347353, .85, 1.8, .5, a=.05, d=.2), s, .4); x += .6 * ring(cut(82802, .05, .7, .5, a=.05, d=.1), s, .3); save('h_thread_loop', lp(x, 3800))
    x = zeros(1.5); add(x, cut(82802, .92, .24, .8, a=.0006), 0, 1.); add(x, cut(389178, .32, .10, .6, a=.0006), .004, 1.); add(x, lp(cut(413645, 5.0, .5, .7, a=.004, d=.3), 2600), .03, .55); add(x, modes_low(), 0, .7); save('h_thread_snap', np.tanh(wet(x, .5, .12) * 1.6))
def modes_low(): t = T(.25); return np.sin(2 * np.pi * (62 * t + 1.2 * (1 - np.exp(-t / .02)))) * np.exp(-t / .05)

def cover():
    for i, (a, d) in enumerate(((.70, .36), (2.44, .5), (3.94, .5))): save(f'h_wind{i}', lp(hp(cut(174627, (5.0, 11.2, 20.9)[i], .55, .7, a=.12, d=.25, tidy=True), 200), 3600) + 0, .5)

def spill():
    """They all let themselves fall out of the wall."""
    d = 5.6; x = zeros(d)
    for a, by, t, g in ((2.24, 1., .25, .5), (3.34, .9, .7, .55), (4.42, 1.05, 1.1, .7), (8.68, .85, 1.5, .8), (10.80, .95, 1.9, .9), (16.62, .8, 2.4, 1.), (2.24, .75, 2.9, .9), (4.42, .8, 3.4, .7), (8.68, .7, 3.9, .5)): add(x, lp(cut(398893, a, .5, by * .7, a=.01, d=.25), 5200), t, g * .8)
    add(x, lp(cut(398886, 4.3, 5.0, .62, a=1., d=1.6), 4200), .2, .55)
    for k in range(75):
        q = rnd(0, 1) ** .8; i = R.randint(0, 5); kk, a, by = ((235499, 1.26, 1.2), (235499, .12, 1.1), (413645, 5.0, 1.4), (235499, .86, 1.25), (413645, 7.6, 1.6))[i]; y = cut(kk, a, .5, by * rnd(.7, 1.1)); e = events(y); add(x, y[max(e[0] - 300, 0):e[0] + 4600] * np.linspace(1, 0, len(y[max(e[0] - 300, 0):e[0] + 4600])), .1 + 4.4 * q, rnd(.3, .9))
    for a, t in ((7.4, .2), (8.8, 1.6), (3.0, 3.0)): add(x, lp(cut(413645, a, 1.8, 1.2, a=.2, d=.5), 3000), t, .8)
    x *= np.interp(T(d), (0, .6, 3.2, 4.4, d), (.5, 1., 1., .6, .0)); save('spill_holes', wet(x, .5, .14))

def next_door():
    """The Eye of the Needle, through the wall: the same evening, the same voices."""
    from scipy.signal import resample_poly
    s = 84; x = zeros(s); at = 1.5; gaps = dict(y32=1.2, y34=2.2, y37=3.5, y41=2.4, y44=3.4, y46=2.0, y47=3.0, y48=.2, y49=4.0)
    for k in ('y30', 'y31', 'y32', 'y33', 'y34', 'y35', 'y36', 'y37', 'y39', 'y41', 'y44', 'y45', 'y46', 'y47', 'y48', 'y49'):
        r, y = wavfile.read(os.path.join(os.environ['SPOKEN'], k + '.wav')); y = y.astype(float) / (32768 if y.dtype == np.int16 else 1); y = resample_poly(hp(y, 80), SR, r); y = np.concatenate([np.zeros(200), y / loud(y) * .22]); add(x, y[:len(x) - int(at * SR)], at, 1.); at += len(y) / SR + gaps.get(k, .7)
        if at > s - 6: break
    for t, i in ((14., 0), (33., 1), (52., 0), (66., 1)): add(x, cut(389687, (.58, 2.06)[i], .4, .7, a=.02, d=.1), t, .5)
    print('next door ends at', at); x = A.through(x, 620) + .08 * bp(x, 800, 1500); y = wet(x, 1.0, .45, 1400); y[:len(y) - len(x)] += y[len(x):]; save('h_next_loop', y[:len(x)])

if __name__ == '__main__':
    for q in sys.argv[1:] or ['box', 'skin', 'pull', 'thread', 'cover', 'spill', 'next_door']: globals()[q]()
    credits()
