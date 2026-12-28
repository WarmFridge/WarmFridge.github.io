#!/usr/bin/env python3
"""The machine that reads the warnings in "It Never Rains...", and its alarm: python3 tools/build_storm_voice.py [voice alarm]
Needs flite (free, and its voices too), numpy, scipy and ffmpeg. It is meant to sound like a machine: flat, clear and a little too slow, with every sentence put together out of the same pieces.
The alarm is made up. The real signals are for real emergencies: do not make this one sound more like them."""
import json, os, subprocess, sys, tempfile
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt, sosfiltfilt, resample_poly
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, '..', 'audio'); SR = 44100
def band(x, lo, hi, n=3): return sosfilt(butter(n, [lo, hi], 'band', fs=SR, output='sos'), x)
def save(id, x, peak=.8):
    x = np.asarray(x, float); x = x / np.abs(x).max() * peak; f = tempfile.mktemp('.wav'); wavfile.write(f, SR, (x * 32767).astype(np.int16)); subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', f, '-c:a', 'libvorbis', '-q:a', '4', os.path.join(OUT, id + '.ogg')], check=True); os.remove(f); print(id, round(len(x) / SR, 2), 's')
def say(text):
    f = tempfile.mktemp('.wav'); subprocess.run(['flite', '-voice', 'kal16', '--setf', 'int_f0_target_mean=88', '--setf', 'int_f0_target_stddev=7', '--setf', 'duration_stretch=1.16', '-t', text, '-o', f], check=True); r, x = wavfile.read(f); x = x / 32768.; os.remove(f); return resample_poly(x, SR, r)
def through(x, kind, seed):
    r = np.random.RandomState(seed); x = x / np.abs(x).max(); tail = {'tv': .30, 'radio': .42}[kind]; lead = {'tv': .02, 'radio': .20}[kind]; x = np.r_[np.zeros(int(lead * SR)), x, np.zeros(int(tail * SR))]; n = len(x); t = np.arange(n) / SR; hiss = r.randn(n)
    if kind == 'tv': y = band(np.tanh(x * 2.2), 170, 5200) + .35 * band(np.tanh(x * 5), 900, 2600); box = sum(np.r_[np.zeros(d), y[:-d]] * g for d, g in ((311, .22), (709, -.15), (1303, .10))); y = y + box + .006 * band(hiss, 300, 6000) + .010 * np.sin(2 * np.pi * 120 * t); y[:90] *= np.linspace(0, 1, 90)
    else:                                                                            # a voice that fades a little and comes back, with the hiss filling up where it goes
        fade = np.interp(t, np.arange(0, t[-1] + .3, .16), .78 + .22 * r.rand(len(np.arange(0, t[-1] + .3, .16)))); y = band(np.tanh(x * 3.2), 330, 3300, 4) * fade + (.052 + .085 * (1 - fade)) * band(hiss, 500, 4200); on = np.ones(n); on[:int(.02 * SR)] = 0; on[-int(.05 * SR):] = 0; y *= on
        for at in (int(.02 * SR), n - int(.05 * SR)): k = np.exp(-np.arange(600) / 60) * r.randn(600) * .5; y[at:at + 600] += k[:len(y[at:at + 600])]
        for _ in range(int(n / SR * 2.5)): at = r.randint(int(.1 * SR), n - 900); y[at:at + 260] += np.exp(-np.arange(260) / 22) * r.randn(260) * r.uniform(.05, .28)
    f = int(.02 * SR); y[-f:] *= np.linspace(1, 0, f); return y
def voice():
    for i, (id, (kind, text)) in enumerate(json.load(open(os.path.join(HERE, 'storm_lines.json')))['lines'].items()): save(id, through(say(text), kind, i), .74 if kind == 'radio' else .8)
def alarm():
    """Three rasps, then a chord that beats against itself. Nothing like the real one but the wish to be let out of the room with it."""
    t = np.arange(int(.62 * SR)) / SR; saw = lambda f, t: 2 * ((f * t) % 1) - 1; rasp = np.tanh(2.5 * (saw(233, t) * .5 + saw(311.3, t) * .5) * (.55 + .45 * np.sign(np.sin(2 * np.pi * 31 * t)))); env = np.minimum(1, np.minimum(t / .004, (t[-1] - t) / .008)); r = rasp * env; gap = np.zeros(int(.24 * SR))
    t = np.arange(int(4.2 * SR)) / SR; c = np.tanh(1.3 * (np.sin(2 * np.pi * 587.3 * t) + np.sin(2 * np.pi * 622.3 * t) + .35 * np.sin(2 * np.pi * 1174.7 * t))) * np.minimum(1, np.minimum(t / .01, (t[-1] - t) / .02))
    for id, x in (('x_alarm', np.r_[r, gap, r, gap, r, gap * 1.5, c * .8]), ('x_rasp', np.r_[r, gap, r, gap, r])): y = band(x, 200, 5600); y = y + sum(np.r_[np.zeros(d), y[:-d]] * g for d, g in ((311, .2), (709, -.14))); save(id, y, .66)
for f in sys.argv[1:] or ('voice', 'alarm'): globals()[f]()
