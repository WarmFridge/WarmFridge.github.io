#!/usr/bin/env python3
"""Makes every sound in "Cold Storage" from scratch and writes .ogg files to ../audio.

Usage: python3 tools/build_morgue_audio.py sfx | voice <speaker> [line ...]   (PIPER_VOICES points at the Piper models)
"""
import io, json, os, subprocess, sys, wave
import numpy as np
from scipy.signal import butter, sosfilt, sosfiltfilt, fftconvolve, resample_poly

HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, '..', 'audio')
SR = 44100
R = np.random.RandomState(11)
def T(s): return np.arange(int(s * SR)) / SR
def N(s): return R.randn(int(s * SR))
def bp(x, lo, hi, o=2): return sosfilt(butter(o, [lo, hi], 'band', fs=SR, output='sos'), x)
def lp(x, f, o=2): return sosfilt(butter(o, f, 'low', fs=SR, output='sos'), x)
def hp(x, f, o=2): return sosfilt(butter(o, f, 'high', fs=SR, output='sos'), x)
def env(n, a, d, p=1.): t = np.arange(n) / SR; return cl(t / max(a, 1e-4)) * np.exp(-np.maximum(t - a, 0) / d) ** p
def cl(x): return np.clip(x, 0, 1)
def add(b, x, at, g=1.):
    i = int(at * SR); n = min(len(x), len(b) - i)
    if n > 0: b[i:i + n] += x[:n] * g
    return b
def slow(s, f):
    """Smooth random curve with mean 0, deviation 1, that loops."""
    k = max(3, int(s * f)); p = R.randn(k); n = int(s * SR)
    x = np.arange(n) * k / n; i = x.astype(int); u = (1 - np.cos((x - i) * np.pi)) / 2
    return p[i % k] * (1 - u) + p[(i + 1) % k] * u
def loopnoise(s, lo, hi):
    """Noise that repeats without a seam, shaped in the frequency domain."""
    n = int(s * SR); f = np.fft.rfftfreq(n, 1 / SR); X = np.fft.rfft(R.randn(n))
    X *= 1 / (1 + (np.maximum(f, 1) / hi) ** 4) * (f / lo) ** 2 / (1 + (f / lo) ** 2)
    x = np.fft.irfft(X, n); return x / x.std()
def modes(s, freqs, dec, amps=None, jit=0.):
    t = T(s); x = np.zeros(len(t))
    for i, f in enumerate(freqs):
        a = (amps[i] if amps is not None else 1 / (1 + i * .35)) * (1 + jit * R.randn())
        x += a * np.sin(2 * np.pi * f * (1 + .004 * R.randn()) * t + R.rand() * 6.28) * np.exp(-t / (dec / (1 + i * .22)))
    return x
def ir(rt, pre=.008, bright=5000, dens=1.):
    t = T(rt * 1.3); x = R.randn(len(t)) * np.exp(-6.9 * t / rt); x = lp(x, bright, 1) * cl((t - pre) / .004); return x / np.sqrt((x ** 2).sum())
def wet(x, rt, mix, bright=5000):
    x = np.concatenate([x, np.zeros(int(rt * SR))]); w = fftconvolve(x, ir(rt, bright=bright))[:len(x)]; return x * (1 - mix * .4) + w * mix
def save(name, x, peak=.8, q=5):
    x = np.asarray(x, float); x = x - x.mean() if not name.endswith('_loop') else x; x = x / (np.abs(x).max() + 1e-9) * peak
    if not name.endswith('_loop'): x[-min(400, len(x)):] *= np.linspace(1, 0, min(400, len(x)))
    os.makedirs(OUT, exist_ok=True)
    b = io.BytesIO()
    with wave.open(b, 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes())
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', '-', '-c:a', 'libvorbis', '-q:a', str(q), os.path.join(OUT, name + '.ogg')], input=b.getvalue(), check=True)
    print(f'{name} {len(x) / SR:.2f}s rms {20 * np.log10(np.sqrt((x ** 2).mean()) + 1e-9):.0f} dB')

def sfx():
    # ---- your own body
    b = np.zeros(int(.62 * SR))
    for at, f, g, d in ((0, 52, 1, .070), (.265, 64, .62, .052)):
        t = T(.3); add(b, np.sin(2 * np.pi * (f * t + 9 * (1 - np.exp(-t / .03)) * .3)) * env(len(t), .006, d), at, g); add(b, lp(N(.05), 260) * env(int(.05 * SR), .002, .012), at, g * 1.6)
    save('heart', lp(b, 240), .9)
    for i, (dur, inh) in enumerate(((1.35, 1), (1.65, 0), (1.15, 1), (1.45, 0))):
        n = int(dur * SR); t = np.arange(n) / n; e = np.sin(np.pi * cl(t)) ** (1.1 if inh else .8) * (1 - .45 * t if not inh else .55 + .45 * t)
        x = N(dur); m = (bp(x, 420, 900) * 1.0 + bp(x, 1300, 2300) * .7 + bp(x, 3000, 5200) * (.42 if inh else .16)) if inh else (bp(x, 260, 620) * 1.4 + bp(x, 1000, 1700) * .55)
        flut = 1 + .16 * np.sin(2 * np.pi * 5.5 * t * dur + 3 * t) * (t > .3)
        save(f'breath_{["in", "out"][i % 2]}{i // 2}', m * e * flut, .5)
    s = 6; t = T(s); save('ears_loop', np.sin(2 * np.pi * 6200 * t) * (1 + .1 * slow(s, 1)) + .5 * np.sin(2 * np.pi * 7834 * t) + .18 * loopnoise(s, 5200, 7600), .25)
    # ---- corridor
    s = 7.2; x = loopnoise(s, 45, 160) * (1 + .3 * slow(s, 3)) * .55
    n = len(x); per = .6
    for k in range(int(s / per)):                                       # one bad wheel, tile joints under the rest
        for off, g in ((0, 1), (.17, .7)):
            c = modes(.16, [310, 540, 905, 1430, 2210], .028, jit=.3) * .30 + bp(N(.16), 700, 3600) * env(int(.16 * SR), .001, .014) * .55
            idx = (int((k * per + off + .012 * R.randn()) * SR) + np.arange(len(c))) % n; x[idx] += c * g * (.7 + .5 * R.rand())
        d = .23; tt = T(d); f = 1780 + 210 * np.sin(np.pi * tt / d) + 40 * R.randn(); q = np.sin(2 * np.pi * np.cumsum(np.full(len(tt), 1.) * f) / SR); q = (q + .4 * np.sin(2 * np.pi * np.cumsum(np.full(len(tt), 2.02) * f) / SR)) * np.sin(np.pi * tt / d) ** 2
        idx = (int((k * per + .30) * SR) + np.arange(len(q))) % n; x[idx] += q * .16 * (.5 + .8 * R.rand())
    save('gurney_loop', x, .8)
    x = np.zeros(int(2.4 * SR)); t = T(.6); add(x, np.sin(2 * np.pi * (62 * t)) * env(len(t), .003, .09), 0, 1.5); add(x, lp(N(.4), 900) * env(int(.4 * SR), .001, .05), 0, 2.2)
    for k in range(7): add(x, modes(.5, [143, 238, 391, 610, 1180], .10, jit=.4), .10 + k * .13 + .03 * R.rand(), .5 * .62 ** k)
    save('doors_bang', wet(x, 1.6, .55, 3200), .95)
    x = np.zeros(int(1.4 * SR)); add(x, modes(1.3, [96, 187, 341, 522, 884, 1390, 2280, 3610], .30, jit=.3), .01); add(x, modes(.9, [121, 260, 470, 1120, 1900], .16, jit=.3), .19, .6); add(x, lp(N(.2), 2500) * env(int(.2 * SR), .001, .018), .01, 1.4)
    save('table_clank', wet(x, .9, .35), .9)
    for i, d in enumerate((.9, 1.9, .55)):
        n = int(d * SR); tt = np.arange(n) / n; g = np.interp(np.arange(n), np.linspace(0, n, int(d * 34)), R.rand(int(d * 34)) ** 1.6)
        save(f'cloth{i}', (bp(N(d), 900, 6200) * .7 + bp(N(d), 250, 900) * .6) * g * np.sin(np.pi * tt) ** .6, .5)
    # ---- exam room
    x = np.zeros(int(.7 * SR)); add(x, modes(.2, [820, 1610, 2740], .02), 0); add(x, lp(N(.05), 4000) * env(int(.05 * SR), .0005, .005), 0, 2); add(x, modes(.4, [118, 236, 354], .10), .03, .8)
    save('lamp_on', wet(x, .7, .25), .85)
    s = 4; t = T(s); save('lamp_loop', sum(np.sin(2 * np.pi * 60 * k * t + k) / k ** 1.1 for k in (1, 2, 3, 4, 6, 8, 10, 14)) * (1 + .04 * slow(s, 5)) + .15 * loopnoise(s, 900, 4000), .3)
    s = 9; save('room_loop', loopnoise(s, 40, 210) * (1 + .18 * slow(s, .8)) + .11 * loopnoise(s, 300, 2600) + .35 * np.sin(2 * np.pi * 58 * T(s)) * (1 + .1 * slow(s, 1)), .5)
    d = 2.3; x = np.zeros(int(d * SR)); at = .05
    while at < d - .25:
        l = .05 + .10 * R.rand(); n = int(l * SR); add(x, bp(R.randn(n), 1800, 7500) * np.sin(np.pi * np.arange(n) / n) * (1 + .5 * np.sin(np.arange(n) * .02)), at, .6 + .5 * R.rand()); at += l + (.015 if R.rand() < .8 else .20)
    save('pen', x, .45)
    d = .8; g = np.interp(T(d) * SR, np.linspace(0, d * SR, 26), R.rand(26) ** 2); save('paper', bp(N(d), 1400, 9000) * g * np.sin(np.pi * T(d) / d), .5)
    x = np.zeros(int(.5 * SR)); add(x, modes(.12, [2300, 3900, 5600], .010), 0); add(x, modes(.12, [1900, 3300], .012), .16, .8); save('penlight', x, .4)
    # ---- the drawer
    s = 3.6; x = loopnoise(s, 60, 420) * (.8 + .25 * slow(s, 5)); n = len(x)
    for k in range(40):
        c = modes(.12, [410, 870, 1380, 2050, 3120], .020, jit=.4); idx = (int((k * s / 40 + .02 * R.rand()) * SR) + np.arange(len(c))) % n; x[idx] += c * .9 * (.4 + R.rand())
    save('rollers_loop', x, .75)
    P = [71, 128, 203, 297, 418, 566, 790, 1090, 1530]                  # the panel you are lying under
    x = np.zeros(int(1.9 * SR)); add(x, modes(1.8, [f * .8 for f in P], .42, jit=.3), .004, 1.2); add(x, lp(N(.3), 700) * env(int(.3 * SR), .001, .035), 0, 4); save('tray_stop', x, .95)
    d = 2.6; t = T(d); f = 235 + 60 * np.sin(2 * np.pi * .4 * t) + 25 * slow(d, 4); ph = np.cumsum(f) / SR; saw = 2 * (ph % 1) - 1
    grain = (np.sin(2 * np.pi * np.cumsum(17 + 9 * slow(d, 3)) / SR) > .1) * 1.; x = sum(bp(saw * (.35 + .65 * lp(grain, 90)), c * .92, c * 1.08) * g for c, g in ((470, 1), (980, .8), (1720, .55), (2900, .3)))
    save('hinge', x * np.sin(np.pi * t / d) ** .5, .5)
    x = np.zeros(int(3.0 * SR)); t = T(1.2); add(x, np.sin(2 * np.pi * (38 * t + 1.6 * (1 - np.exp(-t / .03)))) * env(len(t), .002, .16), 0, 3.4); add(x, lp(N(.4), 1300) * env(int(.4 * SR), .0008, .030), 0, 5); add(x, modes(2.9, P, .70, jit=.25), .003, 1.6); add(x, modes(.7, [133, 251, 433, 827], .09), .045, .8)
    save('door_shut', x, .98)
    x = np.zeros(int(1.7 * SR)); d = .30; n = int(d * SR); add(x, bp(R.randn(n), 600, 2600) * np.linspace(.1, 1, n) ** 2, 0, .55); add(x, modes(.35, [260, 640, 1210, 2350, 3870], .035), .30, 1.0)
    add(x, modes(1.2, [82, 164, 311, 560, 1010, 1770, 2900], .17, jit=.2), .47, 2.0); add(x, lp(N(.1), 3500) * env(int(.1 * SR), .0004, .008), .47, 4.5); add(x, modes(.4, [1450, 2600, 4100], .05), .58, .35)
    save('latch', x, .98)
    s = 5; t = T(s); z = sum(np.sin(2 * np.pi * 120 * k * t + k * k) / k ** .7 for k in range(1, 16)); crack = np.zeros(len(t))
    for _ in range(42): i = R.randint(len(t) - 300); crack[i:i + 300] += R.randn(300) * np.exp(-np.arange(300) / 40) * R.rand()
    save('bulb_loop', hp(z * (1 + .22 * slow(s, 9)), 300) + crack * 3.2, .35)
    x = np.zeros(int(1.5 * SR)); [add(x, modes(.12, [3100 + 900 * R.rand(), 5200, 7400], .012), a, g) for a, g in ((.0, 1), (.17, .5), (.42, .7), (.95, .35))]; save('bulb_cool', x, .4)
    s = 8; t = T(s); w = 1 + .10 * slow(s, 1.5); x = (sum(np.sin(2 * np.pi * 29.5 * k * t + k) * a for k, a in ((1, .8), (2, 1), (3, .5), (4, .55), (6, .28), (9, .14))) * w + .28 * loopnoise(s, 70, 500))
    n = len(x)
    for k in range(int(s * 4)): c = modes(.1, [205, 377, 690], .02); idx = (int(k / 4 * SR) + np.arange(len(c))) % n; x[idx] += c * .22 * R.rand()
    save('compressor_loop', x, .7)
    x = np.zeros(int(2 * SR)); add(x, modes(1.2, [44, 88, 171, 260], .28), 0, 1.6); add(x, lp(N(.3), 500) * env(int(.3 * SR), .002, .05), 0, 4); [add(x, modes(.3, [92, 187, 310], .06), .12 + k * .085, .7 * .8 ** k) for k in range(9)]; save('compressor_start', x, .9)
    for i in range(3):
        x = np.zeros(int(1.5 * SR)); sc = 1 + .07 * (i - 1); add(x, modes(1.4, [f * sc for f in P], .30, jit=.35), .001, 1.0); add(x, lp(N(.15), 420) * env(int(.15 * SR), .001, .022), 0, 5); save(f'thud{i}', x, .9)
    d = 1.0; t = T(d); f = 640 + 170 * slow(d, 7); q = np.sin(2 * np.pi * np.cumsum(f) / SR + 1.3 * np.sin(2 * np.pi * np.cumsum(f * 1.5) / SR)); save('skin_slide', (bp(q, 500, 2600) * .28 * cl(slow(d, 11) + .3) + bp(N(d), 700, 3800) * .5) * np.sin(np.pi * t / d) ** .7, .4)
    s = 3; x = np.zeros(int(s * SR)); at = 0.; n = len(x)
    while at < s:
        for k in range(R.randint(5, 13)):
            c = modes(.03, [2600 + 1500 * R.rand(), 4700 + 1500 * R.rand(), 8200], .0026, jit=.3); idx = (int(at * SR) + np.arange(len(c))) % n; x[idx] += c * (.35 + .65 * R.rand()); at += .021 + .013 * R.rand()
        at += .03 + .30 * R.rand() ** 2
    save('roach_loop', x + .012 * loopnoise(s, 2000, 8000), .4)
    # ---- people leaving
    for i in range(4):
        x = np.zeros(int(.6 * SR)); add(x, modes(.2, [150 + 20 * R.rand(), 320, 730, 1290], .020, jit=.4), 0); add(x, lp(N(.06), 2600) * env(int(.06 * SR), .0008, .010), 0, 2.2); add(x, bp(N(.08), 900, 4200) * env(int(.08 * SR), .004, .016), .085, .6); save(f'step{i}', wet(x, 1.1, .35, 3500), .7)
    x = np.zeros(int(.5 * SR)); add(x, modes(.3, [190, 530, 1240, 2100], .022), 0); add(x, lp(N(.05), 3000) * env(int(.05 * SR), .0005, .006), 0, 3); save('switch', wet(x, 1.0, .35), .8)
    x = np.zeros(int(2.2 * SR)); t = T(.8); add(x, np.sin(2 * np.pi * 49 * t) * env(len(t), .004, .13), 0, 2); add(x, lp(N(.4), 600) * env(int(.4 * SR), .002, .05), 0, 4); add(x, modes(.6, [212, 480, 1010], .06), .19, .7); save('far_door', wet(x, 1.9, .6, 2400), .9)
    x = np.zeros(int(.5 * SR)); t = T(.12); add(x, np.sin(2 * np.pi * np.cumsum(880 + 900 * t / .12) / SR) * env(len(t), .002, .022), 0); save('drip', wet(x, 1.3, .5), .4)

def voice(who, only=(), takes=8):
    """Records several takes of each line and keeps the one a transcriber understands best."""
    from difflib import SequenceMatcher
    from faster_whisper import WhisperModel
    from piper import PiperVoice, SynthesisConfig
    J = json.load(open(os.path.join(HERE, 'morgue_lines.json'))); sp = J['speakers'][who]
    v = PiperVoice.load(os.path.join(os.environ['PIPER_VOICES'], sp['voice'] + '.onnx'))
    asr = WhisperModel('base.en', device='cpu', compute_type='int8', cpu_threads=1)
    key = lambda t: ''.join(c for c in t.lower().replace('23.10', 'twentythreeten').replace('23 10', 'twentythreeten') if c.isalnum())
    for k, (w, text) in J['lines'].items():
        if w != who or (only and k not in only): continue
        best = None
        for take in range(takes):
            b = io.BytesIO()
            with wave.open(b, 'wb') as f: v.synthesize_wav(text, f, syn_config=SynthesisConfig(length_scale=sp['pace'] * 2 ** (sp['pitch'] / 12) * (1 + .03 * (take % 3 - 1)), noise_scale=(.70, .55, .62)[take % 3], noise_w_scale=(.90, .7, .8)[take % 3]))
            b.seek(0)
            with wave.open(b) as f: x = np.frombuffer(f.readframes(f.getnframes()), '<i2') / 32768.; sr = f.getframerate()
            up = int(round(44100 / sr * 1000 / 2 ** (sp['pitch'] / 12))); x = resample_poly(x, up, 1000)
            x = hp(x, 90); on = np.abs(x) > .012; i = np.argmax(on); j = len(x) - np.argmax(on[::-1]); x = x[max(0, i - 600):j + 1500]
            heard = ' '.join(s.text.strip() for s in asr.transcribe(resample_poly(x, 160, 441).astype(np.float32), beam_size=1)[0])
            score = SequenceMatcher(None, key(heard), key(text)).ratio() - .04 * max(0, len(x) / SR - (.75 + .085 * len(text)))
            if best is None or score > best[0]: best = (score, x, heard)
            if score > .985: break
        _, x, heard = best
        if sp['room'] == 'exam': x = lp(x, 4300, 1) * .8 + bp(x, 350, 1500) * .35; x = wet(x, .85, .26, 4200)     # through a paper mask, off hard tiles
        else: x = wet(lp(x, 5200, 1), 1.5, .42, 3000)
        save(k, x, .85); print(f'   {best[0]:.2f} "{text}" heard as "{heard}"')

if __name__ == '__main__':
    if sys.argv[1] == 'sfx': sfx()
    else: voice(sys.argv[2], sys.argv[3:])
