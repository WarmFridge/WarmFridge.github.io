#!/usr/bin/env python3
"""Makes every sound in "Cold Storage" from scratch and writes .ogg files to ../audio.

Usage: python3 tools/build_morgue_audio.py sfx | metal | voice <speaker> [line ...]   (PIPER_VOICES points at the Piper models)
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

# ---- sheet steel, from the way it really vibrates
def panel(sec, where, contact, loud=1., a=.72, b=.62, h=.0011, loss=(4.8, .0046), seed=0, top=6500):
    """One riveted steel panel struck by something soft. contact = how long the blow lasts, in ms: 6 is the side of a fist, 1 is a knuckle.
    Every mode of the plate up to `top` Hz rings at its own rate; hard blows start sharp and settle, and loose edges buzz."""
    r = np.random.RandomState(seed); k = np.pi / 2 * h * 1527 * 1.9                 # 1.9: riveted edges are stiffer than free ones
    m, n = np.meshgrid(np.arange(1, 80), np.arange(1, 80), indexing='ij'); f = k * (m ** 2 / a ** 2 + n ** 2 / b ** 2)
    ok = (f < top) & (f > 38); m, n, f = m[ok], n[ok], f[ok] * (1 + .015 * r.randn(ok.sum()))
    shape = np.sin(m * np.pi * where[0]) * np.sin(n * np.pi * where[1])
    blow = lambda ms: np.abs(np.cos(np.pi * f * ms * 1e-3) / (1 - np.minimum((2 * f * ms * 1e-3) ** 2, 1e9) + 1e-3)).clip(0, 1.2)
    force = blow(contact) + .16 * loud * blow(contact * .22)
    amp = shape * force * np.sqrt(np.minimum(f, 900) / 200) * (1 + .3 * r.randn(len(f)))
    t = np.arange(int(sec * SR)) / SR; x = np.zeros(len(t)); low = np.zeros(len(t)); bend = 1 + .035 * loud * np.exp(-t / .045); ph = np.cumsum(bend) / SR
    for A, F in zip(amp, f):
        if abs(A) < .004: continue
        e = np.exp(-(loss[0] + loss[1] * F) * t); w = A * np.sin(2 * np.pi * F * ph + .3 * r.randn()) * e; x += w
        if F < 260: low += w
    x /= np.abs(x).max(); low /= np.abs(low).max() + 1e-9
    buzz = np.clip(np.abs(low) - .30, 0, 1) * bp(r.randn(len(t)), 1400, 7000); buzz /= np.abs(buzz).max() + 1e-9
    x += .30 * loud * buzz                                                           # the seam rattling
    tt = np.arange(int(.12 * SR)) / SR; add(x, np.sin(2 * np.pi * (58 * tt + 1.1 * (1 - np.exp(-tt / .02)))) * np.exp(-tt / .032) * cl(tt / .003), 0, .85)      # the fist itself
    add(x, lp(r.randn(int(.03 * SR)), 1100) * np.exp(-np.arange(int(.03 * SR)) / SR / .006), 0, 1.1)
    return x
def boxed(x, mix=.45):
    """Heard from inside a long steel box: a few strong air resonances and a very short, bright echo."""
    o = np.concatenate([x, np.zeros(int(.5 * SR))]); y = o.copy()
    for f, q, g in ((71, 9, .55), (143, 9, .40), (238, 10, .35), (390, 12, .25)): y += g * sosfilt(butter(1, [f * (1 - 1 / q), f * (1 + 1 / q)], 'band', fs=SR, output='sos'), o) * 2
    return y * (1 - mix * .4) + fftconvolve(o, ir(.42, pre=.002, bright=6500))[:len(y)] * mix
def nails(sec, seed, weight=1.):
    """Fingernails dragged over steel: they stick and slip a few hundred times a second, and the panel sings along."""
    r = np.random.RandomState(seed); n = int(sec * SR); t = np.arange(n) / SR; y = np.zeros(n)
    for finger in range(4):
        rate = 150 + 130 * r.rand() + 45 * np.interp(t, np.linspace(0, sec, 7), r.randn(7)); ph = np.cumsum(rate) / SR
        slip = (np.diff(np.floor(ph), prepend=0) > 0) * (.4 + r.rand(n)); on = np.interp(t, np.linspace(0, sec, 11), r.rand(11) ** .7)
        body = np.zeros(int(.02 * SR)); tb = np.arange(len(body)) / SR
        for F in (1150 + 500 * r.rand(), 2350 + 700 * r.rand(), 3700 + 900 * r.rand(), 5600 + 1200 * r.rand(), 8100): body += np.sin(2 * np.pi * F * tb + r.rand() * 6) * np.exp(-tb / .0022) * (2800 / F) ** .4
        y += fftconvolve(slip * on, body)[:n] * (.6 + .5 * r.rand()) + bp(r.randn(n), 2500, 9000) * on * .10
    y /= np.abs(y).max(); u = t / sec
    return (y + .5 * lp(y, 900) * weight) * np.sin(np.pi * u ** .8) ** .5
def through(x, f=700): return lp(lp(x, f, 2), f * 1.6, 1)

def metal():
    for i, (w, c, l) in enumerate((((.31, .42), 5.5, .55), ((.44, .30), 6.5, .5), ((.23, .55), 4.5, .6), ((.52, .61), 6.0, .5), ((.37, .24), 5.0, .65))): save(f'knock{i}', boxed(panel(1.25, w, c, l, seed=20 + i)), .9)
    for i, (w, c) in enumerate((((.33, .40), 4.2), ((.46, .57), 4.8), ((.27, .31), 3.8), ((.55, .45), 5.2))): save(f'bang{i}', np.tanh(boxed(panel(1.9, w, c, 1.5, loss=(3.4, .0036), seed=40 + i), .55) * 1.5), .98)
    for i in range(4): save(f'nails{i}', nails(.34 + .07 * i, 60 + i), .55)
    x = np.zeros(int(1.5 * SR))
    for k, at in enumerate((0, .46, .86)): add(x, nails(.36 + .05 * k, 70 + k), at, .8 + .1 * k)
    save('next_nails', through(x, 1500), .6)
    # the door: a heavy insulated slab, the panels round it, then the air pushed out of the box
    x = np.zeros(int(2.8 * SR)); t = T(1.0); add(x, np.sin(2 * np.pi * (34 * t + 1.8 * (1 - np.exp(-t / .03)))) * env(len(t), .002, .15), 0, 1.5)
    add(x, panel(2.6, (.37, .42), 3.4, 1.7, a=.78, b=1.15, h=.0016, loss=(3.6, .0045), seed=81), 0, 1.0); add(x, panel(1.6, (.22, .61), 1.6, 1.2, seed=82), .038, .45); add(x, lp(N(.35), 500) * env(int(.35 * SR), .02, .07), .02, 1.5)
    save('door_shut', np.tanh(boxed(x, .5) * 1.3), .98)
    x = np.zeros(int(1.9 * SR)); add(x, panel(1.7, (.5, .2), 2.6, 1.3, a=.72, b=1.2, h=.0014, seed=83), 0); save('tray_stop', boxed(x, .4), .95)

def whisper(x, k):
    """The same words with the voice taken out of them."""
    n, h = 1024, 256; w = np.hanning(n); X = np.pad(x, (n, n)); y = np.zeros(len(X)); r = np.random.RandomState(3)
    for i in range(0, len(X) - n, h): m = np.abs(np.fft.rfft(X[i:i + n] * w)); m = np.convolve(m, np.hanning(15) / np.hanning(15).sum(), 'same') * np.linspace(.35, 2.2, len(m)); y[i:i + n] += np.fft.irfft(m * np.exp(2j * np.pi * r.rand(len(m))), n) * w
    y = y[n:-n]; return (1 - k) * x + k * hp(y, 350) * (np.abs(x).max() / max(np.abs(y).max(), 1e-9)) * 1.1

def place(x, room, dry=1.):
    """Puts a voice somewhere. dry: how much of the whispering to leave out."""
    if room == 'exam': x = lp(x, 4300, 1) * .8 + bp(x, 350, 1500) * .35; x = wet(x, .85, .26, 4200)     # through a paper mask, off hard tiles
    elif room in ('radio', 'sunk'):                                                              # a cheap speaker: no lows, no highs, too loud, and a click either side
        n = int(.16 * SR); x = np.concatenate([np.zeros(n), x, np.zeros(int(.20 * SR))]); x = bp(x, 420, 3000, 3); x = np.tanh(x / np.abs(x).max() * 3.2); x = .8 * x + .30 * modes(len(x) / SR + .001, [1], .001)[:len(x)] * 0 + .030 * bp(R.randn(len(x)), 900, 3600)
        y = bp(x, 700, 3400) + .4 * bp(x, 1500, 2300); y[:60] += np.linspace(1.4, 0, 60); tail = int(.13 * SR); y[-tail:] = bp(R.randn(tail), 800, 4200) * .55 * np.linspace(1, .7, tail); y[-90:] *= np.linspace(1, 0, 90); x = y
        if room == 'sunk':                                                                       # still talking, under water, filling up
            t = np.arange(len(x)) / SR; g = .55 + .45 * np.interp(t, np.linspace(0, t[-1], int(t[-1] * 9)), R.rand(int(t[-1] * 9))); d = (np.interp(t, np.linspace(0, t[-1], int(t[-1] * 14)), R.rand(int(t[-1] * 14))) * .0035 * SR).astype(int); x = x[np.maximum(np.arange(len(x)) - d, 0)] * g; x = bp(x, 260, 1500, 1); x = x + .12 * np.abs(x).max() * lp(R.randn(len(x)), 700)
    elif room == 'phone':                                                                        # an old handset: a carbon rattle, and the line humming behind it
        x = np.concatenate([np.zeros(int(.10 * SR)), x, np.zeros(int(.25 * SR))]); x = bp(x, 330, 3300, 3); x = np.tanh(x / np.abs(x).max() * 2.2); t = np.arange(len(x)) / SR; x = bp(x, 300, 3500, 1) + .25 * bp(x, 900, 1300) + .012 * bp(R.randn(len(x)), 400, 3000) + .006 * np.sin(2 * np.pi * 120 * t)
    elif room in ('field', 'hush'):                                                              # called across open ground: no room round it, one faint answer off the barn
        if room == 'hush': x = whisper(x, .72 * dry)
        x = np.concatenate([x, np.zeros(int(.7 * SR))]); far = lp(x, 1500, 1); y = hp(lp(x, 5200, 1), 170, 1); add(y, far[:len(y) - int(.31 * SR)], .31, .075); add(y, far[:len(y) - int(.47 * SR)], .47, .035); x = y
    elif room in ('hut', 'huthush'): x = wet(lp(whisper(x, .6 * dry) if room == 'huthush' else x, 7000, 1), .42, .20, 3600)                                           # a small stone room with a low roof
    elif room == 'bed': x = wet(lp(whisper(x, .35 * dry), 7000, 1), .22, .10, 3000)                                                                                           # an arm's length away, in a bedroom full of cloth
    elif room == 'near':                                                                         # a hand's breadth from your ear: no room at all, all chest, and nothing hurried
        x = np.concatenate([x, np.zeros(int(.25 * SR))]); x = hp(x, 55, 1); x = x + 1.15 * lp(x, 210, 1) + .25 * bp(x, 2400, 5200) * .5; x = lp(x, 8200, 1); x = np.tanh(x / np.abs(x).max() * 1.5); x = wet(x, .06, .05, 2600)
    elif room == 'tile': x = wet(lp(x, 9000, 1), .50, .19, 4600)                                                                                                             # a small tiled room, no mask
    elif room == 'wall': x = np.concatenate([np.zeros(200), x]); x = wet(through(x, 640) + .10 * bp(x, 900, 1700), .9, .40, 1500)                                             # next door, through plaster
    elif room == 'next': x = np.tanh(x / np.abs(x).max() * 3); x = boxed(through(np.concatenate([np.zeros(200), x]), 820), .5)                       # shouting, through a steel wall
    elif room in ('canvas', 'tentdoor'):                                                          # out of doors, through a sheet of nylon or in at the door of the tent: one and the same voice, a little softer on top while the cloth is shut
        x = np.concatenate([x, np.zeros(int(.4 * SR))]); far = lp(x, 1300, 1); y = .8 * lp(hp(x, 140, 1), 3900 if room == 'canvas' else 5200, 1) + .2 * hp(lp(x, 5200 if room == 'canvas' else 9000, 1), 140, 1); add(y, far[:len(y) - int(.09 * SR)], .09, .05); add(y, far[:len(y) - int(.21 * SR)], .21, .03); x = y
    elif room == 'swamp':                                                                        # shouted over a hundred metres of water: thin, late, and once more off the cypresses
        x = np.tanh(x / np.abs(x).max() * 1.8); x = np.concatenate([x, np.zeros(int(1.5 * SR))]); n = len(x); b = bp(x, 380, 2300, 1); y = .75 * b
        for i in range(46): t = .05 + 1.25 * R.rand() ** 1.5; add(y, lp(b, 1700, 1)[:n - int(t * SR)], t, .085 * np.exp(-t * 1.9) * (1 if i % 2 else -1))
        for t, g in ((.42, .16), (.71, .10), (1.05, .05)): add(y, lp(b, 1200, 1)[:n - int(t * SR)], t, g)
        x = y
    elif room == 'gullet':                                                                       # shouted by somebody standing over you, and there is a snake between you and them
        x = np.tanh(x / np.abs(x).max() * 1.6); x = np.concatenate([np.zeros(300), x, np.zeros(int(.2 * SR))]); x = lp(through(x, 420), 900, 1) + .10 * bp(x, 180, 520)
    else: x = wet(lp(x, 5200, 1), 1.5, .42, 3000)
    return x

def voice(who, only=(), takes=8):
    """Records several takes of each line and keeps the one a transcriber understands best."""
    from difflib import SequenceMatcher
    from faster_whisper import WhisperModel
    from piper import PiperVoice, SynthesisConfig
    every = [json.load(open(os.path.join(HERE, f))) for f in ('morgue_lines.json', 'water_lines.json', 'mast_lines.json', 'motel_lines.json', 'field_lines.json', 'dark_lines.json') if os.path.exists(os.path.join(HERE, f))]; names = sum((list(j['lines']) for j in every), []); twice = {n for n in names if names.count(n) > 1}; assert not twice, f'two episodes use the same line names: {twice}'
    J = next(j for j in every if who in j['speakers']); sp = J['speakers'][who]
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
        x = place(x, sp['room'])
        save(k, x, .85); print(f'   {best[0]:.2f} "{text}" heard as "{heard}"')

def spoken(lines, only=()):
    """The same for lines that speak.py has already acted."""
    from scipy.io import wavfile
    j = json.load(open(os.path.join(HERE, lines)))
    for k, (who, text) in j['lines'].items():
        if only and k not in only: continue
        r, x = wavfile.read(os.path.join(os.environ['SPOKEN'], k + '.wav')); x = x.astype(float) / (32768 if x.dtype == np.int16 else 1); x = hp(resample_poly(x, int(round(SR * 2 ** (j['speakers'][who].get('down', 0) / 12))), r), 60 if 'down' in j['speakers'][who] else 80); save(k, place(x / np.abs(x).max(), j['speakers'][who]['room'], .5), .85)

if __name__ == '__main__':
    if sys.argv[1] == 'sfx': sfx(); metal()
    elif sys.argv[1] == 'metal': metal()
    elif sys.argv[1] == 'spoken': spoken(sys.argv[2], sys.argv[3:])
    else: voice(sys.argv[2], sys.argv[3:])
