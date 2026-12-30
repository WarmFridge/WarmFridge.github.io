"""Real recordings. Each one is a public domain (CC0) clip from freesound.org, fetched by its number from the FSD50K collection and kept outside the repository.
This file only holds the scissors and the glue; what gets cut from where is in the build_*_real.py files, and CREDITS-SOUNDS.md lists every recording that ended up in the game."""
import os, sys, json, fcntl, subprocess
from fractions import Fraction
import numpy as np
from scipy.io import wavfile
from scipy.signal import resample_poly, stft, istft
import build_morgue_audio as A
from build_morgue_audio import SR, bp, lp, hp, env, cl, add, T, wet
HERE = os.path.dirname(os.path.abspath(__file__)); CLIPS = os.environ.get('CLIPS', os.path.expanduser('~/.cache/scream-therapy-clips')); BASE = 'https://huggingface.co/datasets/Fhrozen/FSD50k/resolve/main/'
_raw, used, R = {}, {}, np.random.RandomState(5)
def rnd(a, b): return a + (b - a) * R.rand()
def pick(q): return q[R.randint(len(q))]

def _get(url, f):
    if not os.path.exists(f): os.makedirs(os.path.dirname(f), exist_ok=True); subprocess.run(['curl', '-s', '-L', '--fail', '--retry', '3', '-A', 'sound-build/1.0', '-o', f, BASE + url], check=True)
    return f
def about():
    m = {}
    for s in ('dev', 'eval'): m.update({k: dict(v, set=s) for k, v in json.load(open(_get(f'labels/{s}_clips_info_FSD50K.json', f'{CLIPS}/{s}_clips_info_FSD50K.json'))).items()})
    return m
ABOUT = None
def raw(k):
    global ABOUT
    k = str(k)
    if k not in _raw:
        ABOUT = ABOUT or about(); v = ABOUT[k]; assert 'publicdomain/zero' in v['license'], f'{k} is not public domain'
        r, x = wavfile.read(_get(f"clips/{v['set']}/{k}.wav", f'{CLIPS}/raw/{k}.wav')); x = x.astype(float) / 32768; x = x.mean(1) if x.ndim > 1 else x; _raw[k] = x if r == SR else resample_poly(x, SR, r)
    used[k] = 1; return _raw[k]
def loud(x, h=.1):
    """How loud the loudest tenth of a second is."""
    y = hp(x, 120); n = int(h * SR); y = np.pad(y, (0, max(0, n - len(y)))); c = np.cumsum(np.concatenate([[0], y ** 2])); return np.sqrt((c[n:] - c[:-n]).max() / n) + 1e-9
def pitch(x, by):
    """by 2 is an octave up and half as long."""
    f = Fraction(1 / by).limit_denominator(60); return x if f == 1 else resample_poly(x, f.numerator, f.denominator)
def clean(x, floor=.12, hard=1.8, like=None):
    """Take the hiss of the place it was recorded in back out."""
    f, t, Z = stft(x, SR, nperseg=1024, noverlap=768); M = np.abs(Z); E = M.sum(0); q = M[:, E <= np.quantile(E, .12)] if like is None else np.abs(stft(like, SR, nperseg=1024, noverlap=768)[2]); n = q.mean(1, keepdims=True) * hard
    g = np.maximum(1 - (n / (M + 1e-9)) ** 1.5, floor); k = np.ones(5) / 5; g = np.apply_along_axis(lambda v: np.convolve(v, k, 'same'), 1, g); return istft(Z * g, SR, nperseg=1024, noverlap=768)[1][:len(x)]
def cut(k, at=0., sec=None, by=1., tidy=False, a=.006, d=.04, norm=True, lo=None, hi=None):
    """A piece of a recording, at a common loudness."""
    x = raw(k); y = clean(x) if tidy else x; i = int(at * SR); y = y[i:i + int(sec * SR)] if sec else y[i:]; y = y.copy(); n = int(a * SR); m = min(int(d * SR), len(y) // 2); y[:n] *= np.linspace(0, 1, n); y[-m:] *= np.linspace(1, 0, m)
    if lo: y = hp(y, lo)
    if hi: y = lp(y, hi)
    y = pitch(y, by); return y / loud(y) * .25 if norm else y
def ring(x, s, fade=1.2):
    """Make it go round without a seam."""
    n, m = int(s * SR), int(fade * SR); x = np.pad(x, (0, max(0, n + m - len(x)))); y = x[:n].copy(); w = np.linspace(0, np.pi / 2, m); y[:m] = y[:m] * np.sin(w) + x[n:n + m] * np.cos(w); return y
def at_loop(x, c, sec, g=1.):
    i = int(sec * SR) % len(x); c = c[:len(x)]; k = min(len(c), len(x) - i); x[i:i + k] += c[:k] * g; x[:len(c) - k] += c[k:] * g; return x
def tame(x, top=.96):
    """Hold the peaks down without squashing the rest."""
    n = int(.004 * SR); e = np.abs(x); e = np.max(np.lib.stride_tricks.sliding_window_view(np.pad(e, (n, n)), 2 * n + 1)[:len(x)], 1) if len(x) < 30 * SR else e; g = np.minimum(1, top / (e + 1e-9)); k = np.hanning(2 * n + 1); k /= k.sum(); return np.clip(x * np.convolve(np.pad(g, n, 'edge'), k, 'valid'), -top, top)
def breathe(k, at, sec, to, top=.4, keep=.35):
    """A real breath, made slower without making it lower. Air is all hiss, so its colour can be drawn out in time; the narrow peaks in it are ironed out, because those are what makes a breath wheeze.
    top is how far into it the breath is at its fullest."""
    from scipy.ndimage import gaussian_filter1d as soft, map_coordinates
    x = cut(k, at, sec, tidy=True, a=.03, d=.08, lo=150); N = 2048; H = 256; w = np.hanning(N); f = np.fft.rfftfreq(N, 1 / SR); y = np.pad(x, (N // 2, N)); M = np.abs(np.stack([np.fft.rfft(y[i:i + N] * w) for i in range(0, len(x), H)]))
    g = np.geomspace(100, 18000, 500); G = soft(np.log(np.stack([np.interp(g, f, m) for m in M]) + 1e-5), 13, axis=1); G = soft(G, 1.2, axis=0); n = int(to * SR / H); r = np.linspace(0, len(G) - 1, n); L = np.stack([np.interp(f, g, np.exp(q)) for q in map_coordinates(G, np.meshgrid(r, np.arange(500), indexing='ij'), order=1)]); L[:, f < 100] = 0
    z = np.zeros(n * H + N)
    for i in range(n): z[i * H:i * H + N] += np.fft.irfft(L[i] * np.exp(2j * np.pi * R.rand(len(f)))) * w
    z = z[N // 2:N // 2 + n * H]; u = np.linspace(0, 1, len(z)); e = np.where(u < top, np.sin(np.pi / 2 * u / top), np.cos(np.pi / 2 * (u - top) / (1 - top))) ** .8; have = np.sqrt(np.convolve(z ** 2, np.hanning(int(.12 * SR)) / (.06 * SR), 'same')) + 1e-6; z = z * e * (have.max() / (have + .15 * have.max())) ** (1 - keep); return z / loud(z) * .25
def zeros(s): return np.zeros(int(s * SR))
def low(f0, d, s=.4): t = T(s); return np.sin(2 * np.pi * f0 * t) * env(len(t), .003, d)
def claws(n, by=1., gap=(.09, .14)):
    """n small hard feet on wood."""
    x = zeros(max(.4, n * gap[1] / by + .3)); [add(x, cut(431535, .06 + .2 * R.randint(8), .10, by * rnd(.9, 1.1), a=.001, d=.03), .01 + k * rnd(*gap) / by, rnd(.5, 1)) for k in range(n)]; return x
def crackle(by=1., sec=.2):
    """Something dry moving: foil, leaves, bubble wrap."""
    k, a, b = pick(((278113, 3.3, 7.2), (278113, 11.5, 14.), (326457, .3, 1.5), (326457, 2., 2.9), (378284, 2.3, 4.6), (378284, 6.9, 8.), (199925, 3.8, 7.))); return cut(k, rnd(a, b), sec * by, by, a=.004, d=.03, lo=900)
LEVELS = os.path.join(HERE, 'sound_levels.json')
def save(name, x, gain=0., q=5):
    """At the loudness the mix was made for."""
    want = json.load(open(LEVELS)).get(name, .2); x = np.asarray(x, float); x = hp(x, 28) if not name.endswith('_loop') else x; have = np.sqrt((hp(x, 120) ** 2).mean()) if name.endswith('_loop') else loud(x); x = tame(x * want / have * 10 ** (gain / 20)); A.save(name, x, np.abs(x).max(), q)
def save2(name, L, Rt, rms, q=4):
    """The same in stereo, for music that does not come from anywhere in particular."""
    import io, wave
    x = np.stack([np.asarray(L, float), np.asarray(Rt, float)], 1); x *= rms / np.sqrt((x ** 2).mean()); top = np.abs(x).max(); x = np.tanh(x / top * 1.2) / np.tanh(1.2) * min(top, .95); b = io.BytesIO()
    with wave.open(b, 'wb') as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes())
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', '-', '-c:a', 'libvorbis', '-q:a', str(q), os.path.join(A.OUT, name + '.ogg')], input=b.getvalue(), check=True); print(f'{name} {len(x) / SR:.1f}s stereo')
def disc(item, file):
    """An old gramophone record from the Library of Congress National Jukebox, by way of archive.org. Published before 1926, so it belongs to everybody."""
    f = f'{CLIPS}/disc/{file}'
    if not os.path.exists(f): os.makedirs(os.path.dirname(f), exist_ok=True); subprocess.run(['curl', '-s', '-L', '--fail', '--retry', '3', '-A', 'sound-build/1.0', '-o', f, f'https://archive.org/download/{item}/{file}'], check=True)
    return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f, '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, 'f4').astype(float)
RECORDS = """
## The gramophone in the menu

"Berceuse" from the opera Jocelyn by Benjamin Godard (1849 to 1895), played by the Venetian Trio (Howard Rattay, Rosario Bourdon, Francis J. Lapitino) for the Victor Talking Machine Company on 23 September 1913. Digitized by the Library of Congress for the National Jukebox, and in the public domain. The copy used here is [loc-jukebox-133778-berceuse](https://archive.org/details/loc-jukebox-133778-berceuse) on the Internet Archive. It has been slowed down and moved to another room.

## The gramophone in the doll shop

"A Broken Doll" by James W. Tate (1875 to 1922) and F. Clifford Harris (1875 to 1949), sung by Nora Bayes for the Victor Talking Machine Company on 24 July 1917, Rosario Bourdon conducting. Digitized by the Library of Congress for the National Jukebox, and in the public domain. The copy used here is [loc-jukebox-186281-the-broken-doll](https://archive.org/details/loc-jukebox-186281-the-broken-doll) on the Internet Archive. Its last line runs down with the spring of the gramophone.
"""
def credits():
    lock = open(os.path.join(CLIPS, 'lock'), 'w'); fcntl.flock(lock, fcntl.LOCK_EX); p = os.path.join(HERE, 'sound_credits.json'); have = json.load(open(p)) if os.path.exists(p) else {}; job = os.path.basename(sys.argv[0]); have[job] = sorted(set(have.get(job, []) if len(sys.argv) > 1 else []) | set(used), key=int); json.dump(have, open(p, 'w'), indent=1)
    ids = sorted(set(sum(have.values(), [])), key=int); m = ABOUT or about()
    with open(os.path.join(HERE, '..', 'CREDITS-SOUNDS.md'), 'w') as f:
        f.write('# Where the recorded sounds come from\n\nEvery recording below was put in the public domain (CC0) by the person who made it, on freesound.org. They were fetched through the FSD50K collection (Fonseca, Favory, Pons, Font, Serra: "FSD50K: an open dataset of human-labeled sound events"). They have been cut, layered and mixed for the game. Thank you to everyone on this list.\n\n| Recording | Made by |\n| --- | --- |\n')
        for k in ids: t = m[k]['title'].replace('|', '/').strip(); f.write(f"| [{t}](https://freesound.org/s/{k}/) | {m[k]['uploader']} |\n")
        f.write(RECORDS)
