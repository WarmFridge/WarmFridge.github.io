#!/usr/bin/env python3
"""The machine that reads the warnings in "It Never Rains...", and the signal that goes before them.

  SPOKEN=... KOKORO=... python build_storm_voice.py speak [ids]     every sentence by itself (kokoro-onnx, Apache 2.0; its own python)
  SPOKEN=... python build_storm_voice.py [voice alarm]              the pitch taken out of it, and through the set (numpy, scipy, pyworld, ffmpeg)

The voice is made the way the weather service's own was found to be, measured on a public domain recording of a real warning: a man of about 120 Hz, hardly any melody, every word as loud as the next, and between two
sentences always exactly the same nine tenths of a second. What makes it cold is that nothing in it changes with what it says.

The signal is put together the way the encoder does it: two pitches for the ones and noughts, 520.83 of them a second, the same burst three times, a silence, and then two notes at once. It is made here from the
published format; nothing of it is recorded or copied from anybody's broadcast. The bursts carry dice and no message: no header, no place and no event, so that no receiver can take one for real. Keep that so. And keep
the sound out of anything that goes on the air: a television or radio station may not send it."""
import json, os, re, subprocess, sys, tempfile
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, '..', 'audio'); SR = 44100; SPOKEN = os.environ.get('SPOKEN', '/tmp/spoken')
LINES = json.load(open(os.path.join(HERE, 'storm_lines.json')))['lines']; GAP = .92; SLOW = {'x1': .80}
def parts(id): kind, text = LINES[id]; return [s for s in re.split(r'(?<=[.?!])\s+', text.strip()) if s]

def speak(only):
    import soundfile as sf
    from kokoro_onnx import Kokoro
    d = os.environ['KOKORO']; k = Kokoro(os.path.join(d, 'kokoro-v1.0.onnx'), os.path.join(d, 'voices-v1.0.bin'))
    for id in only or LINES:
        for i, s in enumerate(parts(id)): x, r = k.create(s, voice='am_michael', speed=SLOW.get(id, .90), lang='en-us'); sf.write(os.path.join(SPOKEN, f'm_{id}_{i}.wav'), x, r)
        print(id, i + 1, flush=True)

if __name__ == '__main__' and sys.argv[1:2] == ['speak']: speak(sys.argv[2:]); sys.exit()
import pyworld
from scipy.io import wavfile
from scipy.signal import butter, sosfilt, resample_poly
def band(x, lo, hi, n=3): return sosfilt(butter(n, [lo, hi], 'band', fs=SR, output='sos'), x)
def save(id, x, peak=.8):
    x = np.asarray(x, float); x = x / np.abs(x).max() * peak; f = tempfile.mktemp('.wav'); wavfile.write(f, SR, (x * 32767).astype(np.int16)); subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', f, '-c:a', 'libvorbis', '-q:a', '4', os.path.join(OUT, id + '.ogg')], check=True); os.remove(f); print(id, round(len(x) / SR, 2), 's')
def level(x, to=.16, slow=.12):
    """Every word as loud as the next one."""
    n = int(slow * SR); w = np.hanning(n); w /= w.sum(); e = np.sqrt(np.convolve(x * x, w, 'same')) + 1e-6; g = np.minimum(to / e, 9.0) * (1 - np.exp(-(e / (.10 * e.max())) ** 2)); return x * np.convolve(g, w, 'same')
def flat(f, mid=118., keep=.34, fall=3.4):
    """One sentence with its melody taken out: a straight line from a little above the middle to a little below, the same one under every sentence, and a third of what was there on top of it."""
    r, x = wavfile.read(f); x = x.astype(float) / (32768. if x.dtype == np.int16 else 1.); r = int(r); a = np.flatnonzero(np.abs(x) > .02 * np.abs(x).max()); x = x[max(0, a[0] - r // 100):a[-1] + r // 40].copy(order='C')
    f0, t = pyworld.harvest(x, r, 60, 320); f0 = pyworld.stonemask(x, f0, t, r); sp = pyworld.cheaptrick(x, f0, t, r); ap = pyworld.d4c(x, f0, t, r); v = f0 > 0; st = 12 * np.log2(f0[v] / np.median(f0[v])); q = np.linspace(0, 1, len(f0))
    k = np.polyfit(q[v], st, 1); new = np.zeros(len(f0)); new[v] = mid * 2 ** ((keep * (st - np.polyval(k, q[v])) + 1.5 - fall * q[v] - 1.3 * np.clip((q[v] - .86) / .14, 0, 1)) / 12); y = pyworld.synthesize(new, sp, ap, r); return resample_poly(y, SR // 300, r // 300)
def say(id):
    q = np.zeros(int(GAP * SR)); out = []
    for i in range(len(parts(id))): out += [level(flat(os.path.join(SPOKEN, f'm_{id}_{i}.wav'))), q]
    return np.concatenate(out[:-1])
def count(id):
    x = np.zeros(int(10.2 * SR))
    for k in range(len(parts(id))): y = level(flat(os.path.join(SPOKEN, f'm_{id}_{k}.wav'), fall=2.2)); n = min(len(y), len(x) - k * SR); x[k * SR:k * SR + n] += y[:n]          # one a second, on the second
    return x
def set_(x, drive=1.5, seed=3, room_=.13, rest=.45):
    """Out of the loudspeaker of an old television with the sound turned right up: one paper cone in a plastic box, and the living room round it."""
    r = np.random.RandomState(seed); n = len(x) + int(rest * SR); x = np.r_[x, np.zeros(n - len(x))]; x = x / np.abs(x).max(); y = np.tanh(band(x, 170, 6500, 2) * drive) + .10 * np.tanh(band(x, 200, 3000) * drive * 3) ** 2; y = band(y, 190, 5600, 2) + .35 * band(y, 850, 1150) + .30 * band(y, 2300, 3100)
    y = y + sum(np.r_[np.zeros(d), y[:-d]] * g for d, g in ((311, .16), (709, -.11), (1303, .07))); t = np.arange(int(.45 * SR)) / SR; h = r.randn(len(t)) * np.exp(-t / .070) * (t > .006); h /= np.sqrt((h ** 2).sum()); room = np.fft.irfft(np.fft.rfft(y, 2 * n) * np.fft.rfft(h, 2 * n))[:n]; return y / np.abs(y).max() + room_ * band(room, 200, 3400) / np.abs(room).max()
def line(n, seed, much=1.0):
    """What is on the line while nobody speaks: never quite silence. The whistles are where the receiver of the real recording has them."""
    r = np.random.RandomState(seed); t = np.arange(n) / SR; return much * (.0042 * band(r.randn(n), 300, 5000) + .0035 * np.sin(2 * np.pi * 606 * t) + .0026 * np.sin(2 * np.pi * 1141 * t + 1) + .004 * np.sin(2 * np.pi * 120 * t))
def through(x, kind, seed):
    r = np.random.RandomState(seed); x = x / np.abs(x).max()
    if kind != 'radio':
        lead = np.zeros(int(.03 * SR)); x = np.r_[lead, x, np.zeros(int(.10 * SR))]; x = band(np.clip(x * 1.5, -.92, .92), 230, 4300, 4); y = set_(x + line(len(x), seed) * 1.0, 1.35, seed, .10, .30); y[-int(.05 * SR):] *= np.linspace(1, 0, int(.05 * SR)); return y
    x = np.r_[np.zeros(int(.20 * SR)), x, np.zeros(int(.42 * SR))]; n = len(x); t = np.arange(n) / SR; hiss = r.randn(n)                                                            # a voice that fades a little and comes back, with the hiss filling up where it goes
    fade = np.interp(t, np.arange(0, t[-1] + .3, .16), .80 + .20 * r.rand(len(np.arange(0, t[-1] + .3, .16)))); y = band(np.tanh(x * 2.6), 320, 3600, 4) * fade + (.040 + .080 * (1 - fade)) * band(hiss, 500, 4600); on = np.ones(n); on[:int(.02 * SR)] = 0; on[-int(.05 * SR):] = 0; y *= on
    for at in (int(.02 * SR), n - int(.05 * SR)): k = np.exp(-np.arange(600) / 60) * r.randn(600) * .4; y[at:at + 600] += k[:len(y[at:at + 600])]
    for _ in range(int(n / SR * 2.5)): at = r.randint(int(.1 * SR), n - 900); y[at:at + 260] += np.exp(-np.arange(260) / 22) * r.randn(260) * r.uniform(.05, .22)
    f = int(.02 * SR); y[-f:] *= np.linspace(1, 0, f); return y
def voice():
    for i, (id, (kind, text)) in enumerate(LINES.items()): save(id, through(count(id) if kind == 'count' else say(id), kind, i), .74 if kind == 'radio' else .8)

def burst(chars, seed):
    """Sixteen times the same byte, for the machine at the other end to find the beat, and then dice."""
    r = np.random.RandomState(seed); b = [0xAB] * 16 + [int(c) for c in r.randint(33, 126, chars)]; assert bytes(b[16:20]) not in (b'ZCZC', b'NNNN'); bits = np.array([(c >> k) & 1 for c in b for k in range(8)]); n = int(len(bits) * SR / 520.8333); f = np.where(bits[np.minimum((np.arange(n) * 520.8333 / SR).astype(int), len(bits) - 1)], 2083.3333, 1562.5)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR); m = int(.002 * SR); x[:m] *= np.linspace(0, 1, m); x[-m:] *= np.linspace(1, 0, m); return x * .68
def notes(sec, *f):
    n = int(sec * SR); t = np.arange(n) / SR; x = sum(np.sin(2 * np.pi * q * t + i) for i, q in enumerate(f)) / len(f); m = int(.004 * SR); x[:m] *= np.linspace(0, 1, m); x[-m:] *= np.linspace(1, 0, m); return x
def alarm():
    """x_alarm: the whole of it. x_call: the short one at the end. x_over: three little ones, a warning is finished. x_wake: what switches the radio in the basement on."""
    q = lambda s: np.zeros(int(s * SR)); air = lambda x, seed: x + line(len(x), seed, 1.6); three = lambda n, seed, gap: np.concatenate([p for k in range(3) for p in (burst(n, seed), q(gap))][:-1])
    save('x_alarm', set_(air(np.r_[q(.12), three(42, 5, .86), q(1.0), notes(7.6, 853., 960.), q(.05)], 1), 1.5), .8); save('x_call', set_(air(np.r_[q(.05), three(34, 6, .46), q(.42), notes(2.1, 853., 960.)], 2), 1.7, rest=.30), .8); save('x_over', set_(air(np.r_[q(.05), three(4, 7, .62)], 3), 1.5), .8)
    save('x_wake', through(notes(2.6, 1050.), 'radio', 9), .62)
if __name__ == '__main__':
    for f in sys.argv[1:] or ('voice', 'alarm'): globals()[f]()
