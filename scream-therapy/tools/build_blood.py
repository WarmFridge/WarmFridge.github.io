#!/usr/bin/env python3
"""Blood, baked: art/spat.png, a tile of it for whatever stands in the way, and art/hurt_a.png and art/hurt_b.png, what happens to the back of the strapped hand.
The hand always lies there the same way, so tools/strapped_hand.npy holds how high its back is (a millimetre a step, x from -.090, z from -.200, -1 where there is none),
and the blood runs where it would really run: down into the gaps between the tendons."""
import sys, numpy as np
from pathlib import Path
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree
ART = Path(__file__).resolve().parent.parent / 'art'
save = lambda name, *c: Image.fromarray((np.clip(np.stack(c, -1), 0, 1) * 255 + .5).astype(np.uint8)).save(ART / name)

def spat(W=512, T=.24, seed=4):
    """T metres a side, and it repeats. Red how thick a drop lies, green which one comes when, blue what runs down from it, alpha how far down that is (1 is 110 mm)."""
    r = np.random.default_rng(seed); Y, X = np.meshgrid((np.arange(W) + .5) / W * T, (np.arange(W) + .5) / W * T, indexing='ij')
    near = lambda a, c: (a - c + T / 2) % T - T / 2
    thick = np.zeros((W, W)); run = np.zeros((W, W)); far = np.ones((W, W)); seeds = []
    def drop(x, y, rad, order, turn, long):
        dx, dy = near(X, x), near(Y, y); m = (np.abs(dx) < rad * 4) & (np.abs(dy) < rad * 6)
        if not m.any(): seeds.append((x, y, order)); return
        a, b = dx[m], dy[m]; u = a * np.cos(turn) + b * np.sin(turn); v = -a * np.sin(turn) + b * np.cos(turn)      # v: down its length, the tail is up
        q = -v / rad; w = rad * np.maximum(np.sqrt(np.clip(1 - q * q, 0, 1)), np.where(q > 0, .62 * np.exp(-q * 1.1) * np.clip(1 - q / long, 0, 1) ** .6, 0)); wob = 1 + .07 * np.sin(np.arctan2(v, u) * 3 + order * 40) + .05 * np.sin(np.arctan2(v, u) * 5 + order * 90)
        d = np.where(v > 0, np.hypot(u, v) / (rad * wob), np.abs(u) / np.maximum(w * wob, 1e-6)); d = np.where(v < -rad * max(long, 1), 9, d)
        thick[m] = np.maximum(thick[m], np.sqrt(np.clip(1 - d * d, 0, 1)) * np.clip(.35 + rad / .0045, 0, 1)); seeds.append((x, y, order)); [seeds.append((x + q * np.sin(turn) * rad, y - q * np.cos(turn) * rad, order)) for q in (1, 2)] if rad > .001 else None
    for n, lo, hi, p in ((9, .0040, .0085, 1.6), (120, .0011, .0036, 2.2), (950, .00030, .0011, 1.8)):
        for _ in range(n):
            x, y = r.random(2) * T; rad = lo + (hi - lo) * r.random() ** p; order = r.random(); turn = r.normal(0, .35); drop(x, y, rad, order, turn, r.uniform(1.2, 3.2))
            if rad > .0036:
                for _ in range(r.integers(3, 8)): a = r.normal(-np.pi / 2, .9); q = rad * r.uniform(1.25, 2.6); drop(x + q * np.cos(a), y + q * np.sin(a), rad * r.uniform(.05, .16), order, a + np.pi / 2, 2.5)
            if rad > .0019 and r.random() < .55:                                                          # too heavy to stay where it is
                L = min(.110, .012 + rad * r.uniform(5, 16)); px, wd = x, rad * r.uniform(.30, .46); sl = 0.
                for i in range(int(L / (T / W)) * 2):
                    s = i * T / W / 2; sl = sl * .96 + r.normal(0, .06); px += sl * T / W / 2; w = wd * (1 - .30 * s / L) * (1 + .07 * np.sin(s * 260 + order * 60)); e_ = np.clip((s - (L - wd * 3.6)) / (wd * 2.2), 0, 1); w += (wd * 1.10 - w) * e_ * e_ * (3 - 2 * e_); end = e_ > .6; w = max(w * np.sqrt(max(1 - (max(s - (L - wd * 1.1), 0) / (wd * 1.1)) ** 2, 0)), 1e-6)
                    j = int((y + rad * .5 + s) / T * W) % W; dx = near(X[j], px); q = np.sqrt(np.clip(1 - (dx / w) ** 2, 0, 1)) * (1. if end else .72); up = q > run[j]; run[j][up] = q[up]; far[j][np.abs(dx) < w * 2.2] = s / .110
                    if i % 6 == 0: seeds.append((px, y + rad * .5 + s, order))
    P = np.array(seeds); Q = np.concatenate([P + [a * T, b * T, 0] for a in (-1, 0, 1) for b in (-1, 0, 1)]); _, i = cKDTree(Q[:, :2]).query(np.stack([X.ravel(), Y.ravel()], -1)); order = Q[i, 2].reshape(W, W)
    save('spat.png', thick, .02 + .96 * order, run, far); print('spat.png: %d drops, %.0f%% covered, %.0f%% with what runs' % (len(P), (thick > .15).mean() * 100, (np.maximum(thick, run) > .15).mean() * 100))

# ---------------------------------------------------------------- the hand
X0, Z0, WX, WZ, N = -.052, -.108, .096, .104, 256       # what the maps cover, in metres from the middle of the wrist: x towards the little finger, -z the fingers
HOLES = [(.0040, -.0600), (-.0130, -.0520), (.0030, -.0490), (-.0142, -.0600)]      # the first three are the same as VEINS in the episode, with the place where the broken piece came out in between
BUMP = (.0040, -.0500)

def hand(seed=9):
    r = np.random.default_rng(seed); H = np.load(Path(__file__).parent / 'strapped_hand.npy').astype(float); low = H < -.5; H[low] = -.03; S = gaussian_filter(H, 1.1); gz, gx = np.gradient(S, .001)
    at = lambda F, x, z: map_coordinates(F, [np.atleast_1d((z + .2) / .001), np.atleast_1d((x + .09) / .001)], order=1, mode='nearest')
    gX, gZ = np.meshgrid(X0 + (np.arange(N) + .5) / N * WX, Z0 + (np.arange(N) + .5) / N * WZ); pts = np.stack([gX.ravel(), gZ.ravel()], -1)
    def smooth(P, n=420): P = np.array(P, float); t = np.linspace(0, len(P) - 1, n); from scipy.interpolate import CubicSpline; return CubicSpline(np.arange(len(P)), P)(t)
    # The veins on the back of a hand lie between the tendons, and an arch joins them.
    veins = [([(-.0195, -.094), (-.0178, -.083), (-.0158, -.069), (-.0130, -.0525), (-.0160, -.036), (-.0215, -.021), (-.0265, -.008)], .00235, 1.), ([(.0240, -.086), (.0192, -.072), (.0160, -.057), (.0118, -.040), (.0082, -.022), (.0066, -.006)], .0020, .85),
             ([(-.0158, -.069), (-.0085, -.0745), (.0010, -.0755), (.0100, -.0720), (.0185, -.0700)], .0017, .62), ([(-.0160, -.036), (-.0060, -.0305), (.0040, -.0320), (.0112, -.0385)], .0015, .5), ([(-.0300, -.071), (-.0262, -.056), (-.0225, -.040), (-.0205, -.024)], .0014, .45)]
    V = np.zeros(N * N)
    for P, w, h in veins: C = smooth(P); C[:, 0] += .0007 * np.sin(np.arange(420) * .021 + w * 9e3); d, i = cKDTree(C).query(pts); f = np.minimum(np.minimum(i, 419 - i) / 37., 1); V = np.maximum(V, h * np.exp(-(d / w) ** 2 * 1.3) * (.35 + .65 * f))
    # It runs downhill, and it does not turn sharply.
    def flow(p, d, L, push=0., seed=1):
        r = np.random.default_rng(seed)
        p = np.array(p, float); d = np.array(d, float); d /= np.linalg.norm(d); out = [p.copy()]; w = 0.
        for i in range(int(L / .0003)):
            g = -np.array([at(gx, *p)[0], at(gz, *p)[0]]); s = np.linalg.norm(g); w = w * .93 + r.normal(0, .10); k = .14 if i * .0003 > push else .012; d = d * (1 - k) + g / max(s, .12) * k + np.array([-d[1], d[0]]) * w * .16; d /= np.linalg.norm(d); p = p + d * .0003; out.append(p.copy())
            if at(H, *p)[0] < -.012: break
        return np.array(out)
    egg = lambda X, Z: (lambda k: k * k * (.35 + .65 * k) * .0092)(np.clip(1 - (((X - .0042) / .0150) ** 2 + ((Z + .0495) / .0185) ** 2) * .62, 0, None))
    A = flow((HOLES[0][0], HOLES[0][1] - .0008), (-.25, -1), .041, seed=3); B = flow((HOLES[3][0] - .001, HOLES[3][1]), (-.95, -.10), .060, .006, 5); flat = gx, gz; gx, gz = gx + np.gradient(egg(*np.meshgrid(-.09 + .001 * np.arange(H.shape[1]), -.2 + .001 * np.arange(H.shape[0]))), .001)[1], gz; C_ = flow((HOLES[2][0] - .0008, HOLES[2][1] + .0006), (-.72, .70), .052, .024, 8); gx, gz = flat; print('runs %.0f, %.0f and %.0f mm, they end at' % (len(A) * .3, len(B) * .3, len(C_) * .3), A[-1].round(4), B[-1].round(4), C_[-1].round(4))
    thick = np.zeros(N * N); when = np.full(N * N, 1.); best = np.full(N * N, 1e9); two = np.zeros(N * N)
    for k, P in enumerate((A, C_, B)):
        s = np.arange(len(P)) / len(P); w = (.00135 + .0006 * np.exp(-s * 14)) * (1 + .20 * np.sin(np.arange(len(P)) * .11 + k) + .12 * np.sin(np.arange(len(P)) * .29 + 2 * k)); d, i = cKDTree(P).query(pts); q = np.sqrt(np.clip(1 - (d / w[i]) ** 2, 0, 1)) * (.62 + .38 * np.exp(-s[i] * 5)); up = d < best; best[up] = d[up]; when[up] = s[i][up] * .94 + .02; two[up] = k / 2.; thick = np.maximum(thick, q)
    pool = np.linalg.norm((pts - HOLES[3]) / (.0075, .0060), axis=1) + .30 * (gaussian_filter(r.random((N, N)), 7).ravel() - .5) * 14; wet = np.sqrt(np.clip(1 - pool ** 2, 0, 1)); up = wet > thick; thick[up] = wet[up]; when[up] = np.clip(pool[up] * .30, .02, 1); two[up] = 1.
    # What comes down on it when it bursts.
    drops = np.zeros(N * N); order = r.random(N * N); K = []
    for i in range(150):
        a, q = r.random() * 6.283, .004 + .050 * r.random() ** 1.3; c = np.array([-.010 + q * np.cos(a), -.066 + q * np.sin(a)]); rad = .00035 + .0021 * r.random() ** 3.2; o = r.random(); K.append((*c, o)); e = (pts - c); t = a + r.normal(0, .3); u = e[:, 0] * np.cos(t) + e[:, 1] * np.sin(t); v = -e[:, 0] * np.sin(t) + e[:, 1] * np.cos(t); l = 1 + r.random() * 1.2
        drops = np.maximum(drops, np.sqrt(np.clip(1 - (u / rad / l) ** 2 - (v / rad) ** 2, 0, 1)) * np.clip(.4 + rad / .0018, 0, 1))
        if rad > .0014: P = flow(c, (0, -1), r.uniform(.006, .020), seed=100 + i); d, i_ = cKDTree(P).query(pts); drops = np.maximum(drops, np.sqrt(np.clip(1 - (d / (rad * .55)) ** 2, 0, 1)) * .7); K += [(*x, o) for x in P[::6]]
    K = np.array(K); order = K[cKDTree(K[:, :2]).query(pts)[1], 2]
    # The bruise: darkest where he went through, and it creeps along between the tendons.
    f = lambda s: (lambda a: (a - a.mean()) / a.std())(gaussian_filter(r.random((N, N)), s)).ravel(); cloud = .55 * f(14) + .35 * f(6) + .18 * f(2.2); low_ = at(gaussian_filter(H, 7) - S, pts[:, 0], pts[:, 1]) / .0015
    b = np.exp(-(np.linalg.norm((pts - BUMP) / (.0190, .0235), axis=1) ** 2.4)) * 1.02 + .72 * np.exp(-(np.linalg.norm((pts - (np.array(HOLES[1]) + (0, .001))) / (.0105, .0190), axis=1) ** 2.2)); b = np.clip(b * (1 + .26 * cloud) + .10 * np.clip(low_, 0, 1.5) * np.clip((b - .02) / .25, 0, 1), 0, 1)
    edge = np.minimum(np.minimum(pts[:, 0] - X0, X0 + WX - pts[:, 0]), np.minimum(pts[:, 1] - Z0, Z0 + WZ - pts[:, 1])); edge = np.clip((edge - .0008) / .0025, 0, 1)      # nothing at the edge, or it would go on for ever
    web = np.clip((pts[:, 1] + .104) / .010, 0, 1); V, thick, drops, b = V * edge, thick * edge, drops * edge * web, b * edge
    G = lambda a: a.reshape(N, N)
    save('hurt_a.png', G(V), G(thick), G(when)); save('hurt_b.png', G(drops), .02 + .96 * G(order), G(b), G(two))

if __name__ == '__main__':
    for n in sys.argv[1:] or ['spat', 'hand']: globals()[n]()
