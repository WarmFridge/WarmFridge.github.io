#!/usr/bin/env python3
"""The machine that reads the warnings in "It Never Rains...", and its alarm: python3 tools/build_storm_voice.py [voice alarm]
Needs espeak-ng (free), numpy, scipy and ffmpeg. It is meant to sound like a machine: flat, clear and a little too slow, with every sentence put together out of the same pieces.
The alarm is made up. The real signals are for real emergencies, and may not be imitated: other pitches, another speed, another rhythm, and no message in it. Leave that so."""
import json, os, subprocess, sys, tempfile
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt, sosfiltfilt, resample_poly
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, '..', 'audio'); SR = 44100
def band(x, lo, hi, n=3): return sosfilt(butter(n, [lo, hi], 'band', fs=SR, output='sos'), x)
def save(id, x, peak=.8):
    x = np.asarray(x, float); x = x / np.abs(x).max() * peak; f = tempfile.mktemp('.wav'); wavfile.write(f, SR, (x * 32767).astype(np.int16)); subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', f, '-c:a', 'libvorbis', '-q:a', '4', os.path.join(OUT, id + '.ogg')], check=True); os.remove(f); print(id, round(len(x) / SR, 2), 's')
def say(text):
    """The voice of the weather radio of the nineties: no recordings of anybody, only a buzz and a few resonances. Flat, and every word as important as the next."""
    f = tempfile.mktemp('.wav'); subprocess.run(['espeak-ng', '-v', 'en-us+klatt2', '-s', '152', '-p', '37', '-g', '2', '-w', f, text], check=True); r, x = wavfile.read(f); x = x / 32768.; os.remove(f); return resample_poly(x, SR, r)
def count(text):
    x = np.zeros(int(10.2 * SR))
    for k, w in enumerate(text.split()): y = say(w); y = y[np.argmax(np.abs(y) > .03):]; n = min(len(y), len(x) - k * SR); x[k * SR:k * SR + n] += y[:n]          # one a second, on the second
    return x
def through(x, kind, seed):
    r = np.random.RandomState(seed); x = x / np.abs(x).max(); kind = 'tv' if kind == 'count' else kind; tail = {'tv': .30, 'radio': .42}[kind]; lead = {'tv': .02, 'radio': .20}[kind]; x = np.r_[np.zeros(int(lead * SR)), x, np.zeros(int(tail * SR))]; n = len(x); t = np.arange(n) / SR; hiss = r.randn(n)
    if kind == 'tv': y = set_(x[:n - int(.25 * SR)], 1.9, seed); y = np.r_[y, np.zeros(max(0, n - len(y)))][:n]; y = y + .006 * band(hiss, 300, 6000) + .010 * np.sin(2 * np.pi * 120 * t); y[:90] *= np.linspace(0, 1, 90)
    else:                                                                            # a voice that fades a little and comes back, with the hiss filling up where it goes
        fade = np.interp(t, np.arange(0, t[-1] + .3, .16), .78 + .22 * r.rand(len(np.arange(0, t[-1] + .3, .16)))); y = band(np.tanh(x * 3.2), 330, 3300, 4) * fade + (.052 + .085 * (1 - fade)) * band(hiss, 500, 4200); on = np.ones(n); on[:int(.02 * SR)] = 0; on[-int(.05 * SR):] = 0; y *= on
        for at in (int(.02 * SR), n - int(.05 * SR)): k = np.exp(-np.arange(600) / 60) * r.randn(600) * .5; y[at:at + 600] += k[:len(y[at:at + 600])]
        for _ in range(int(n / SR * 2.5)): at = r.randint(int(.1 * SR), n - 900); y[at:at + 260] += np.exp(-np.arange(260) / 22) * r.randn(260) * r.uniform(.05, .28)
    f = int(.02 * SR); y[-f:] *= np.linspace(1, 0, f); return y
def voice():
    for i, (id, (kind, text)) in enumerate(json.load(open(os.path.join(HERE, 'storm_lines.json')))['lines'].items()): save(id, through(say(text) if kind != 'count' else count(text), kind, i), .74 if kind == 'radio' else .8)
def set_(x, drive=2.6, seed=3):
    """Out of the loudspeaker of an old television, turned up further than it can take: one paper cone, a plastic box round it, and the living room."""
    r = np.random.RandomState(seed); n = len(x) + int(.7 * SR); x = np.r_[x, np.zeros(n - len(x))]; y = band(x, 210, 5200); y = np.tanh(y * drive) + .25 * np.tanh(y * drive * 3) ** 3; rattle = band(np.abs(y) * r.randn(n), 1700, 3600) * .10
    y = band(y, 260, 4300) + .55 * band(y, 760, 1050) + .45 * band(y, 2300, 2900) + rattle; y = y + sum(np.r_[np.zeros(d), y[:-d]] * g for d, g in ((311, .22), (709, -.15), (1303, .10)))
    t = np.arange(int(.55 * SR)) / SR; h = r.randn(len(t)) * np.exp(-t / .085) * (t > .006); h /= np.sqrt((h ** 2).sum()); room = np.fft.irfft(np.fft.rfft(y, 2 * n) * np.fft.rfft(h, 2 * n))[:n]; return y / np.abs(y).max() + .16 * band(room, 200, 3000) / np.abs(room).max()
def screech(sec, seed):
    """Something in there being told in a hurry, by one machine to another. It says nothing: the bits are dice, and the pitches and the speed are nobody's."""
    r = np.random.RandomState(seed); n = int(sec * SR); beat = SR / 286.; k = (np.arange(n) / beat).astype(int); bits = r.randint(0, 3, k[-1] + 1); bits[:18] = np.arange(18) % 2; f = np.array([1180., 1730., 2540.])[bits[k]]; ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.sign(np.sin(ph)) * .55 + np.sin(ph) * .45; e = np.minimum(1, np.minimum(np.arange(n) / 60., (n - np.arange(n)) / 60.)); return x * e
def horn(sec):
    """Three notes that cannot stand each other, switched on and off by a relay that sticks a little."""
    n = int(sec * SR); t = np.arange(n) / SR; sag = 1 - .012 * np.exp(-((t % .92) / .05)); ph = 2 * np.pi * np.cumsum(sag) / SR; x = sum(a * (2 * ((f * ph / (2 * np.pi)) % 1) - 1) for f, a in ((415.3, .5), (440., .5), (622.3, .42))) + .3 * np.sin(1244.5 * ph)
    on = ((t % .92) < .70).astype(float); m = int(.006 * SR); return x * np.convolve(on, np.ones(m) / m, 'same')
def alarm():
    """Three bursts of data, then the horn, and it goes on longer than you want it to. The wish to be let out of the room with it is all it has in common with the real one."""
    q = lambda s: np.zeros(int(s * SR)); key = np.r_[np.random.RandomState(1).randn(500) * np.exp(-np.arange(500) / 70.) * .8, q(.05)]
    save('x_alarm', set_(np.r_[key, screech(.84, 4), q(.58), key, screech(.84, 4), q(.58), key, screech(.84, 4), q(.95), key, horn(5.4) * .9, key]), .8); save('x_rasp', set_(np.r_[key, screech(.46, 9), q(.26), screech(.46, 9), key], 2.6, 5), .8)
for f in sys.argv[1:] or ('voice', 'alarm'): globals()[f]()
