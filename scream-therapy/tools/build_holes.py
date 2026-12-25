#!/usr/bin/env python3
"""The holes in the back of your hand: art/holes.png and episodes/hole_in_one/holes.json, and what skin looks like through a magnifying glass: art/skin_grain.png.
Every place where one can open is fixed, in the order they come, and the picture says for each spot of the hand which two are nearest. The rest is up to the shader
and the episode: how wide each of them is, and what is in it. Blue is how high the hand is there, for a pen or a fingertip that must not go through it.
The frame is that of the open hand: x to the little finger, y out of the back of it, -z the fingers, in metres from the middle of the wrist (a right hand)."""
import json, struct, numpy as np
from pathlib import Path
from PIL import Image
from scipy.ndimage import gaussian_filter, distance_transform_edt, map_coordinates
HERE = Path(__file__).resolve().parent; ART = HERE.parent / 'art'
X0, Z0, WX, WZ, S = -.056, -.142, .112, .140, 4000       # what the picture covers, and how many dots to a metre
W, H = round(WX * S), round(WZ * S); LOW, HIGH = -.040, .024

def mesh():
    b = (ART / 'hand.glb').read_bytes(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); d = b[28 + n:]
    def acc(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; T = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}[a['componentType']]; C = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]
        return np.frombuffer(d, T, a['count'] * C, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, C)
    q = j['meshes'][0]['primitives'][0]; return acc(q['attributes']['POSITION']).astype(float), acc(q['indices']).reshape(-1, 3), acc(q['attributes']['JOINTS_0']), acc(q['attributes']['WEIGHTS_0'])

def height():
    """The upper side of the hand, seen from straight above."""
    P, I, _, _ = mesh(); out = np.full((H, W), -9.); px = np.stack([(P[:, 0] - X0) * S - .5, (P[:, 2] - Z0) * S - .5], -1)
    for t in I:
        a, b, c = px[t]; ar = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        if abs(ar) < 1e-9: continue
        x0, y0 = np.floor(np.minimum(np.minimum(a, b), c)).astype(int); x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int); x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, W - 1), min(y1, H - 1)
        if x1 < x0 or y1 < y0: continue
        X, Y = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1)); u = ((b[0] - X) * (c[1] - Y) - (b[1] - Y) * (c[0] - X)) / ar; v = ((c[0] - X) * (a[1] - Y) - (c[1] - Y) * (a[0] - X)) / ar; w = 1 - u - v; m = (u >= -1e-6) & (v >= -1e-6) & (w >= -1e-6)
        y = u * P[t[0], 1] + v * P[t[1], 1] + w * P[t[2], 1]; q = out[y0:y1 + 1, x0:x1 + 1]; q[m] = np.maximum(q[m], y[m])
    return out

FIRST = [(.0030, -.0590, 2.0), (.0076, -.0566, 1.7), (-.0008, -.0548, 1.8), (.0046, -.0515, 1.5), (-.0014, -.0630, 1.45)]      # the five you came with: where, and how wide they get, in millimetres
THREAD = (-.0040, -.0815, 1.7)                                                                                                # and the last one, over the tendon of the middle finger

def places(top, seed=23, many=96):
    """The first five, then the others: wide and nearly touching in the middle, like the seeds in a lotus, thinner and smaller on the way to the wrist, the knuckles and the fingers."""
    r = np.random.default_rng(seed); at = lambda x, z: map_coordinates(top, [[(z - Z0) * S - .5], [(x - X0) * S - .5]], order=1, mode='nearest')[0]
    gz, gx = np.gradient(gaussian_filter(np.where(top < -1, -.03, top), 6), 1 / S); P = [np.array([*q[:2], q[2] * 1e-3]) for q in FIRST] + [np.array([*THREAD[:2], THREAD[2] * 1e-3])]; mid = np.array([.0030, -.0572]); full = 0
    out = lambda q: float(np.hypot((q[0] - mid[0]) / .90, (q[1] - mid[1]) / 1.12))
    def fits(q, gap): return all(np.hypot(*(p[:2] - q[:2])) > p[2] + q[2] + gap for p in P)
    # the middle, filled up as tightly as it goes, the big ones first
    for rad, lim, n in ((2.35, .0135, 4000), (1.9, .0160, 6000), (1.45, .0185, 9000), (1.0, .0200, 9000), (.70, .0215, 9000)):
        for _ in range(n):
            q = np.array([r.uniform(-.024, .030), r.uniform(-.086, -.030), rad * 1e-3 * r.uniform(.90, 1.08)]); f = out(q)
            if f > lim or f > .010 and r.uniform() < (f - .010) / .016: continue
            if at(*q[:2]) < -.004 or len(P) >= 62: continue
            if fits(q, .00062 + .045 * max(f - .008, 0)): P.append(q)
    tries = 0
    while len(P) < many and tries < 200000:
        tries += 1; far = .016 + abs(r.normal(0, .017)); a = r.uniform(0, 2 * np.pi); x, z = q = mid + far * np.array([np.cos(a) * .95, np.sin(a) * 1.35])
        if not (X0 + .004 < x < X0 + WX - .004 and Z0 + .004 < z < Z0 + WZ - .012): continue
        i, k = int((z - Z0) * S), int((x - X0) * S)
        if at(x, z) < -.004 or np.hypot(gx[i, k], gz[i, k]) > .75: continue                              # not down the side of it
        rad = 1e-3 * np.clip((1.9 * np.exp(-(far / .024) ** 2) + .50) * r.uniform(.62, 1.18), .45, 1.7); q = np.array([x, z, rad])
        if fits(q, .0011): P.append(q)
    head, rest = P[:6], P[6:]; rest.sort(key=lambda p: min(np.hypot(*(p[:2] - q[:2])) for q in head[:5]) + r.normal(0, .0016)); return np.array(head[:5] + rest + [head[5]])

def grain(n=512, cells=1050, seed=3):
    """What skin looks like from very near: little fields with furrows between them, and pores where the furrows meet. It repeats. Red and green how it slopes, blue the furrows, alpha blotches."""
    from scipy.spatial import cKDTree
    g = np.random.default_rng(seed); k = int(np.sqrt(cells)); P = (np.stack(np.meshgrid(np.arange(k), np.arange(k)), -1).reshape(-1, 2) + .5 + g.uniform(-.42, .42, (k * k, 2))) / k; W_ = np.concatenate([P + (i, j) for i in (-1, 0, 1) for j in (-1, 0, 1)]); u = (np.arange(n) + .5) / n; X, Y = np.meshgrid(u, u)
    def soft(m, s): f = np.fft.fft2(g.normal(size=(n, n))); q = np.hypot(*np.meshgrid(np.fft.fftfreq(n), np.fft.fftfreq(n))); a = np.real(np.fft.ifft2(f * np.exp(-(q * n / m) ** 2 / 2))); a = (a - a.mean()) / a.std(); return np.clip(.5 + a * s, 0, 1)
    wx, wy = (soft(9, .25) - .5) * .020, (soft(9, .25) - .5) * .020; d, i = cKDTree(W_ * (1.0, 1.25)).query(np.stack([(X + wx) % 1, ((Y + wy) % 1) * 1.25], -1), k=3); edge = (d[..., 1] - d[..., 0]) * k; three = (d[..., 2] - d[..., 0]) * k
    fur = np.exp(-(edge / .15) ** 2) * (.45 + .75 * soft(26, .3)); pore = np.exp(-(three / .20) ** 2) * (np.random.default_rng(9).uniform(size=len(W_))[i[..., 0] % len(P)] > .55); f = g.normal(size=(n, n)); fine = gaussian_filter(f, 1.1, mode='wrap'); fine /= fine.std()
    h = -1.0 * fur - 1.5 * pore + .10 * fine + .25 * soft(16, .3); h = gaussian_filter(h, .8, mode='wrap'); sx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2; sy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2; e = 2.2
    Image.fromarray(np.round(255 * np.clip(np.stack([.5 - sx * e, .5 - sy * e, np.clip(.75 * fur + .9 * pore, 0, 1), soft(7, .24)], -1), 0, 1)).astype(np.uint8), 'RGBA').save(ART / 'skin_grain.png', optimize=True)

def main():
    grain(); top = height(); P = places(top); X, Z = np.meshgrid(X0 + (np.arange(W) + .5) / S, Z0 + (np.arange(H) + .5) / S)
    D = np.stack([np.hypot(X - x, Z - z) / (rad + .0009) for x, z, rad in P]); o = np.argsort(D, 0)[:2]                         # nearest counted in widths, so that a big one gets more room
    ok = top > -1; miss = distance_transform_edt(~ok, return_distances=False, return_indices=True); y = np.where(ok, top, top[tuple(miss)])
    Image.fromarray(np.stack([o[0], o[1], np.clip((y - LOW) / (HIGH - LOW) * 255 + .5, 0, 255), np.where(ok, 255, 0)], -1).astype(np.uint8), 'RGBA').save(ART / 'holes.png')
    ys = [float(map_coordinates(y, [[(z - Z0) * S - .5], [(x - X0) * S - .5]], order=1)[0]) for x, z, _ in P]
    (HERE.parent / 'episodes/hole_in_one/holes.json').write_text(json.dumps({'about': 'made by tools/build_holes.py: x, z and radius of every hole in metres, in the order they come, how high the hand is there, and what the map covers', 'map': [X0, Z0, WX, WZ], 'high': [LOW, HIGH], 'at': [[round(float(v), 5) for v in p] + [round(h, 5)] for p, h in zip(P, ys)]}) + '\n')
    print('%d holes, %d x %d, radius %.2f to %.2f mm' % (len(P), W, H, P[:, 2].min() * 1e3, P[:, 2].max() * 1e3))
if __name__ == '__main__': main()
