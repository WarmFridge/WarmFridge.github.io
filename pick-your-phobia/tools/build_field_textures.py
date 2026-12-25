#!/usr/bin/env python3
"""The surfaces in "Birds of a Feather...": ploughed soil, tweed, bark, hedge, and the coat made out of your oilskins. Usage: python3 tools/build_field_textures.py"""
import os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
import build_morgue_textures as M
from build_morgue_textures import *
def col(*c): return np.array(c, float)[None, None] / 255
ART = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'art')
def tile(seed, n, f0, octs, gain=.55):
    """Noise that repeats, from random waves."""
    r = np.random.RandomState(seed); q = np.fft.fftfreq(n, 1 / n); X, Y = np.meshgrid(q, q); k = np.hypot(X, Y); amp = np.where((k >= f0) & (k < f0 * 2 ** octs), np.maximum(k, 1) ** (np.log2(gain) - 1), 0); x = np.fft.ifft2(np.fft.fft2(r.randn(n, n)) * amp).real; x = (x - x.mean()) / x.std(); return np.clip(x * .17 + .5, 0, 1)
def clods(seed, n, count, lo, hi):
    """Lumps of earth, dropped on one another."""
    r = np.random.RandomState(seed); H = np.zeros((n, n)); I = np.zeros((n, n)); y0, x0 = np.mgrid[-64:64, -64:64]
    for i in range(count):
        s = lo * (hi / lo) ** (r.rand() ** 2.2); cx, cy = r.randint(0, n, 2); a = r.rand() * 3.14; e = r.uniform(.65, 1); u, v = (x0 * np.cos(a) + y0 * np.sin(a)) / s, (-x0 * np.sin(a) + y0 * np.cos(a)) / (s * e); an = np.arctan2(v, u); d = np.hypot(u, v) * (1 + .13 * np.sin(3 * an + r.rand() * 6) + .08 * np.sin(5 * an + r.rand() * 6)); h = np.sqrt(np.clip(1 - d * d, 0, 1)) * s * .55
        ys, xs = (np.arange(-64, 64) + cy) % n, (np.arange(-64, 64) + cx) % n; g = np.ix_(ys, xs); m = h > H[g] * .75 + .4; H[g] = np.where(m, np.maximum(h + H[g] * .25, H[g]), H[g]); I[g] = np.where(m, r.rand(), I[g])
    return H, I
def soil():
    n = 1024; H, I = clods(3, n, 5200, 2.2, 34); big = tile(4, n, 2, 4); fine = tile(5, n, 60, 3, .8); h = H / 34 + .25 * big + .12 * fine; c = col(92, 70, 50) * (.62 + .30 * I + .55 * big + .20 * fine)[..., None]; dry = step(.45, .95, H / 22); c = mix(c, col(132, 108, 82), dry * .45); c = c * (.45 + .55 * step(.0, .35, h - gaussian_filter(h, 9, mode='wrap') + .22))[..., None]
    r = np.random.RandomState(8); im = Image.fromarray(np.zeros((n, n), np.uint8)); from PIL import ImageDraw; d = ImageDraw.Draw(im)
    for i in range(170): x, y, a, L = r.randint(0, n), r.randint(0, n), r.rand() * 6.28, r.uniform(14, 74); [d.line([(x + ox, y + oy), (x + ox + L * np.cos(a), y + oy + L * np.sin(a))], fill=int(r.uniform(120, 255)), width=int(r.choice([1, 2, 2, 3]))) for ox in (-n, 0, n) for oy in (-n, 0, n)]
    st = np.asarray(im, float) / 255; c = mix(c, col(176, 150, 98) * (.7 + .5 * fine)[..., None], step(.1, .5, st) * .85); h = h + .10 * step(.1, .5, st); M.save('soil', c, h * 1.0, .90 + .08 * fine - .10 * (1 - dry), 0., None, 5.0)
def weave(name, a, b, fleck, k):
    n = 512; y, x = np.mgrid[0:n, 0:n]; z = np.where((x // 32) % 2 == 0, x + y, x - y); w = np.sin(z * 2 * np.pi / 8); f = tile(11, n, 24, 4, .8); g = tile(12, n, 3, 4); c = mix(np.ones((n, n, 1)) * col(*a), col(*b), step(-.3, .5, w + (f - .5) * 2)); c = c * (.70 + .6 * g)[..., None]; q = tile(13, n, 70, 2, .9); c = mix(c, col(*fleck), step(.80, .92, q) * .7); M.save(name, c, .5 + .20 * w + .8 * (f - .5) + .5 * (g - .5), .92 * np.ones((n, n)), 0., None, k)
def bark(): n = 512; y, x = np.mgrid[0:n, 0:n]; w = tile(21, n, 3, 4); r = np.abs(np.sin(x * 2 * np.pi / n * 9 + 5 * (w - .5) * 2 + 1.5 * np.sin(y * 2 * np.pi / n * 3))) ** .6; f = tile(22, n, 20, 4, .7); c = col(104, 96, 86) * (.35 + .55 * r + .45 * f)[..., None]; c = mix(c, col(120, 126, 96), step(.60, .75, tile(23, n, 5, 4)) * .35); M.save('bark', c, r + .35 * f, .92 * np.ones((n, n)), 0., None, 5.)
def leaf(): n = 512; H, I = clods(31, n, 9000, 3, 13); f = tile(32, n, 3, 4); c = mix(np.ones((n, n, 1)) * col(54, 58, 34), col(86, 74, 44), step(.45, .85, I)) * (.35 + .75 * np.clip(H / 8, 0, 1) + .4 * f)[..., None]; M.save('hedge', c, H / 10, .9 * np.ones((n, n)), 0., None, 4.)
def coat():
    """The same shapes as your oilskins, in old brown tweed."""
    for k in ('torso', 'thigh', 'shin'):
        a = np.asarray(Image.open(f'{ART}/{k}_a.png').convert('RGB'), float) / 255; l = a @ np.array([.3, .59, .11]); yellow = np.clip((a[..., 0] - a[..., 2] * 1.5) * 6, 0, 1); n = a.shape[0]; y, x = np.mgrid[0:n, 0:n]; w = np.sin(np.where((x // 20) % 2 == 0, x + y, x - y) * 2 * np.pi / 5.3) * .10; m = tile(41, n, 24, 4, .8) - .5
        base = np.array([.30, .235, .165]) if k == 'torso' else np.array([.215, .205, .185]); c = base * (l * 2.1 + w + m * .7)[..., None]; out = a * (1 - yellow[..., None]) + c * yellow[..., None]; Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8)).save(f'{ART}/tweed_{k}_a.png')
def stone():
    """A wall of field stones, laid in rough courses, under many coats of old whitewash."""
    from scipy.spatial import cKDTree
    n = 1024; r = np.random.RandomState(51); y, x = np.mgrid[0:n, 0:n] / n; wx, wy = tile(57, n, 5, 4), tile(58, n, 5, 4); fx, fy = tile(59, n, 28, 3), tile(60, n, 28, 3); C, R = 6, 10; P = []
    for i in range(R):
        x0 = r.rand(); w = r.uniform(.6, 1.5, C); w = np.cumsum(w / w.sum()); P += [((x0 + (w[k] + (w[k - 1] if k else 0)) / 2) % 1, (i + .5 + r.uniform(-.24, .24)) / R) for k in range(C)]
    P = np.array(P); A = np.array([1., 1.55]); Q = np.concatenate([P + (a, b) for a in (-1, 0, 1) for b in (-1, 0, 1)]); at = np.stack([x + .050 * (wx - .5) + .007 * (fx - .5), y + .040 * (wy - .5) + .007 * (fy - .5)], -1).reshape(-1, 2)
    d, k = cKDTree(Q * A).query(at * A, k=2); a, b = Q[k[:, 0]] * A, Q[k[:, 1]] * A; e = ((((a + b) / 2 - at * A) * (b - a)).sum(1) / np.linalg.norm(b - a, axis=1)).reshape(n, n); who = (k[:, 0] % len(P)).reshape(n, n); off = (at - Q[k[:, 0]]).reshape(n, n, 2)                    # e: how far to the joint
    one = lambda s: np.random.RandomState(s).rand(len(P))[who]; f = tile(52, n, 40, 3, .75); big = tile(53, n, 2, 3); lump = tile(61, n, 9, 4); face = step(.0, .046, e); tilt = (one(62) - .5) * off[..., 0] * 5 + (one(63) - .5) * off[..., 1] * 7
    h = face * (.72 + .30 * one(64) + tilt) + .34 * (lump - .5) * face + .10 * lump; joint = 1 - step(.0, .020, e)
    wash = mix(np.ones((n, n, 1)) * col(170, 160, 138), col(206, 197, 174), np.clip(.55 * one(65) + .6 * (big - .2), 0, 1)); c = wash * (.58 + .30 * np.clip(h, 0, 1.2) + .24 * f)[..., None]; c = mix(c, col(92, 80, 64), joint * (.42 + .4 * big))
    worn = step(.60, .74, .50 * lump + .32 * f + .30 * one(66)) * face; rim = step(.55, .60, .50 * lump + .32 * f + .30 * one(66)) * face * (1 - worn); rock = mix(np.ones((n, n, 1)) * col(96, 92, 88), col(120, 100, 80), one(67)) * (.60 + .7 * f)[..., None]; c = mix(c, rock, worn * .86); c = c * (1 + .10 * rim)[..., None]
    crack = 1 - step(.0, .016, np.abs(tile(68, n, 4, 5, .62) - .5)); crack = crack * step(.52, .66, tile(69, n, 3, 2)); c = mix(c, col(66, 57, 46), crack * .55); c = mix(c, col(74, 62, 48), step(.60, .95, tile(70, n, 3, 5)) * .34)
    M.save('stone', c, gaussian_filter(h, 1.6, mode='wrap') * 2.3 - .16 * worn - .22 * crack + .20 * f + .10 * tile(56, n, 90, 2), .93 * np.ones((n, n)), 0., None, 5.)
def cracks():
    """Two stages of a broken pane. Only the opacity matters."""
    n = 512; r = np.random.RandomState(61); from PIL import ImageDraw
    for k, (cx, cy, m) in enumerate(((300, 210, 9), (230, 280, 21))):
        im = Image.new('L', (n * 2, n * 2), 0); d = ImageDraw.Draw(im); A = np.sort(r.rand(m) * 6.283); R = []
        for a in A:
            p = np.array([cx, cy], float) * 2; pts = [p]; L = r.uniform(.5, 1.) * n * (1 + .8 * k); b = a
            for i in range(14): b += r.randn() * .07; p = p + np.array([np.cos(b), np.sin(b)]) * L / 14; pts.append(p)
            d.line([tuple(q) for q in pts], fill=235, width=3); R.append(pts)
        for ring in ((2, 5, 9) if k else (3,)):
            for i in range(m):
                if r.rand() < .72: d.line([tuple(R[i][ring]), tuple(R[(i + 1) % m][ring])], fill=190, width=2)
        a = np.asarray(im.resize((n, n), Image.LANCZOS), float); y, x = np.mgrid[0:n, 0:n]; a = np.maximum(a, 200 * np.exp(-(np.hypot(x - cx, y - cy) / (9 + 9 * k)) ** 2)); out = np.dstack([np.full((n, n, 3), 225.), a]).astype(np.uint8); Image.fromarray(out).save(f'{ART}/crack{k}_a.png')
if __name__ == '__main__':
    import sys
    if len(sys.argv) > 1: [globals()[k]() for k in sys.argv[1:]]; sys.exit()
    soil(); weave('tweed', (92, 72, 50), (58, 46, 36), (150, 120, 74), 2.2); bark(); leaf(); coat()
