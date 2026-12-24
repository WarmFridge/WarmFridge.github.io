#!/usr/bin/env python3
"""Everything in "Birds of a Feather..." that is not a bird. Usage: python3 tools/build_field_models.py [ground hedge tree lines yard farm truck farmer sack robin wear]
You stand at the origin facing -z. The furrows run away from you to a lane at z = -24, the old school is on your right, the sea is behind you.
Also writes the places a bird can sit to episodes/birds_of_a_feather/perches.gd."""
import json, os, sys
import numpy as np
from sculpt import *
from build_mast_models import Geo
HERE = os.path.dirname(os.path.abspath(__file__)); TMP = os.path.join(HERE, 'perches.json')
def mix(a, b, w): return a * (1 - w[:, None]) + np.asarray(b, float) * w[:, None]
def step(a, b, x): t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def K(k): return ((k + .5) / 16, .5)
WOOD, WHITE, ROOF, BRICK, GLASS, IRON, RUST, TYRE, PAINT, CHROME, LAMP, DARK, LIT, STRAW, STONE, RED = range(16)
PAL = [(96, 84, 70), (188, 184, 170), (62, 60, 62), (112, 82, 70), (22, 26, 30), (84, 88, 92), (78, 62, 54), (24, 23, 23), (74, 104, 98), (150, 150, 146), (250, 240, 214), (30, 27, 24), (255, 196, 110), (176, 146, 84), (128, 124, 114), (140, 44, 34)]
SPOTS = {}
def spot(kind, *q): SPOTS.setdefault(kind, []).append([round(float(x), 3) for x in q])            # x, y, z, and which way along the perch
def keep():
    old = json.load(open(TMP)) if os.path.exists(TMP) else {}; old.update(SPOTS); json.dump(old, open(TMP, 'w')); d = os.path.join(HERE, '..', 'episodes', 'birds_of_a_feather'); os.makedirs(d, exist_ok=True)
    with open(os.path.join(d, 'perches.gd'), 'w') as f:
        f.write('## Written by tools/build_field_models.py: where a bird can sit. Four numbers each: x, y, z, and the angle of the perch.\n')
        for k, v in old.items(): f.write(f'const {k.upper()} := {json.dumps([x for q in v for x in q])}\n')
    print({k: len(v) for k, v in old.items()})

# ---------------------------------------------------------------- the land
PITCH = .76
def lay(x, z):
    """How high the ground is. The furrows are cut into it, and it is trodden flat where you stand."""
    r = np.hypot(x, z); f = .062 * np.cos(2 * np.pi * x / PITCH); f = np.where(np.abs(f) > .05, f, f * 1.05); near = step(.45, 1.15, r) * step(-21.4, -20.2, z) * (1 - step(6.0, 6.5, x)) * (1 - step(39, 41, z)); near = near * (1 - step(-6.7, -6.0, x) * (1 - step(-1.4, -.7, x)) * step(7.2, 7.9, z) * (1 - step(12.1, 12.6, z))); lump = np.stack([x, x * 0, z], -1).reshape(-1, 3)
    c = (fbm(lump * 2.6, 3) - .44).reshape(x.shape) * .075; roll = .35 * np.sin(x * .031) * np.sin(z * .027 + 1) * step(8, 60, r); return f * near + c * (.25 + .75 * near) - .006 + roll
def ground():
    a = np.arange(-9.12, 6.6, .095); far = lambda s, n, e: s * np.geomspace(1, e, n)[1:]; x = np.concatenate([(-9.12 - (far(1, 26, 420) - 1))[::-1], a, a[-1] + far(1, 26, 420) - 1]); z = np.concatenate([-(8 + (far(1, 26, 420) - 1))[::-1], np.linspace(-8, 8, 52), 8 + (far(1, 18, 41) - 1)]); z = np.unique(np.round(np.append(z, [-25.4, -22.4, -21.6, -20.2, 46, 47.5]), 3)); z = z[z < 48]
    X, Z = np.meshgrid(x, z, indexing='ij'); Y = lay(X, Z); Y = np.where(Z > 46.5, -9., Y); g = Geo(); g.grid(np.stack([X, Y, Z], -1), np.stack([X / 2, Z / 2], -1), True); g.save('field')
    r = np.random.RandomState(1); pts = []                                                # where they can stand, no two on top of each other
    for near, far_, n, gap in ((1.9, 7, 210, .42), (7, 14, 560, .46), (14, 30, 780, .66), (30, 52, 480, 1.2)):
        got = 0; tries = 0
        while got < n and tries < n * 30:
            tries += 1; q = near + (far_ - near) * r.rand() ** .8; t = r.rand() * 2 * np.pi; px, pz = q * np.sin(t), q * np.cos(t)
            if -6.2 < px < -1.1 and 8.0 < pz < 12.4: continue
            if pz > 40 or (px > 6 and pz > -21) and r.rand() < .7 or abs(pz + 24) < 1.6 and r.rand() < .3: continue
            near_ones = [k for k in pts if abs(k[0] - px) < gap and abs(k[1] - pz) < gap and np.hypot(k[0] - px, k[1] - pz) < gap]
            if near_ones: continue
            pts.append((px, pz)); got += 1
    for i in range(4000):                                                                 # and a crowd in front of the hut
        px, pz = r.uniform(-10.5, 3.4), 8.0 - 7.4 * r.rand() ** 1.25
        if np.hypot(px, pz) < 1.5 or any(abs(k[0] - px) < .43 and abs(k[1] - pz) < .43 and np.hypot(k[0] - px, k[1] - pz) < .43 for k in pts): continue
        pts.append((px, pz))
    P = np.array(pts); Y = lay(P[:, 0:1], P[:, 1:2])[:, 0]
    for (px, pz), y in zip(pts, Y): spot('ground', px, y, pz, r.rand() * 6.283)
def hedge():
    g = Geo(); r = np.random.RandomState(2)
    def run(x0, z0, x1, z1, h, w):
        L = np.hypot(x1 - x0, z1 - z0); n = int(L / .55); d = V((x1 - x0) / L, 0, (z1 - z0) / L); s = V(-d[2], 0, d[0]); P, U = [], []
        for i in range(n + 1):
            c = V(x0, 0, z0) + d * L * i / n; row = []
            for j, a in enumerate(np.linspace(0, np.pi, 8)): q = c + s * w * np.cos(a) * (1.15 - .3 * np.sin(a)) + V(0, h * np.sin(a) ** .6, 0); k = noise(np.array([q * 1.9 + j]))[0] - .5; row.append(q + s * k * .55 * np.cos(a) + V(0, k * .75 * np.sin(a) - .05, 0) + d * (r.rand() - .5) * .25)
            P.append(row); U.append([(L * i / n / 1.4, j * .23) for j in range(8)])
            if i % 2 and h > 1: spot('hedge', *(row[4] + V(0, .02, 0)), np.arctan2(d[0], d[2]))
        g.grid(P, U, True)
    run(-70, -28.6, 60, -28.6, 1.7, .8); run(-46, 44, 46, 44, 1.5, .9); run(-32, -21.5, -32, 44, 1.7, .8); g.save('hedge')
def tree():
    """The dead elm behind you on the left."""
    g = Geo(); r = np.random.RandomState(11); at = V(-9.6, -.1, 8.2)
    def grow(p, d, L, w, depth):
        n = 5 if depth < 2 else 4; pts, q, v = [p], p, d
        for i in range(n): v = v + V(*(r.randn(3) * (.16 + .05 * depth))) + V(0, .07 if depth < 2 else -.015, 0); v /= np.linalg.norm(v); q = q + v * L / n; pts.append(q)
        e = w * (.62 if depth < 5 else .25); g.sweep(pts, np.linspace(w, e, n + 1), max(3, 9 - 2 * depth), lambda i, j, l: (j * .5, l * .5))
        if depth >= 2:
            for i in range(1, n + 1):
                if abs(v[1]) < .72 and r.rand() < (.75 if depth < 4 else .55): spot('tree', *(pts[i] + V(0, w * .7, 0)), np.arctan2(v[0], v[2]))
        if depth == 5: return
        for k in range(2 if depth else 3): s = V(*r.randn(3)); s -= v * (s @ v); s /= np.linalg.norm(s); b = v * r.uniform(.5, .9) + s * r.uniform(.5, .85) + V(0, .10, 0); grow(q if k < 2 else pts[-2], b / np.linalg.norm(b), L * r.uniform(.62, .84), e, depth + 1)
        if 0 < depth < 4: s = V(*r.randn(3)); b = v * .5 + s / np.linalg.norm(s); grow(pts[2], b / np.linalg.norm(b), L * .5, e * .7, depth + 1)
    grow(at, V(.06, 1, -.05), 2.7, .27, 0); g.save('elm')
def sag(a, b, n, drop): t = np.linspace(0, 1, n + 1)[:, None]; return a + (b - a) * t - V(0, 1, 0) * 4 * drop * t * (1 - t)
def lines():
    """Telegraph poles along the lane, and a pair of wires that comes across the field past your left shoulder."""
    g, W = Geo(), ([], [], [], []); r = np.random.RandomState(3); row = [V(x, 0, -27.1) for x in (-62, -35, -8, 19, 46)]; spur = [V(-8, 0, -27.1), V(-6.6, 0, 3.6), V(-5.2, 0, 34)]
    def pole(p, h, arm, yaw): g.sweep([p - V(0, .3, 0), p + V(0, h * .5, 0), p + V(.04, h, 0)], [.135, .12, .10], 8, lambda i, j, L: K(WOOD)); d = V(np.cos(yaw), 0, np.sin(yaw)); g.box(p + V(.04, h - .35, 0), (arm * 2, .10, .09), K(WOOD), -yaw); [g.sweep([p + d * k * arm * .86 + V(.04, h - .30, 0), p + d * k * arm * .86 + V(.04, h - .16, 0)], [.035, .028], 6, lambda i, j, L: K(CHROME)) for k in (-1, -.36, .36, 1)]
    for p in row: pole(p, 7.2, .95, np.pi / 2)
    for p in spur[1:]: pole(p, 6.2, .60, 0)
    def wire(a, b, n, drop, every, kind):
        pts = sag(a, b, n, drop); f = (b - a) / np.linalg.norm(b - a); s = np.cross(f, V(0, 1, 0)); s /= np.linalg.norm(s); L = np.linalg.norm(b - a)
        o = len(W[0]); W[0].extend([tuple(q) for q in pts for _ in (0, 1)]); W[1].extend([tuple(f)] * (2 * len(pts))); W[2].extend([(0, 0), (1, 0)] * len(pts)); W[3].extend([(o + 2 * i + k[0], o + 2 * i + k[1], o + 2 * i + k[2]) for i in range(len(pts) - 1) for k in ((0, 1, 2), (1, 3, 2))])       # a ribbon: the normal says which way the wire runs
        for d in np.arange(.8, L - .8, every): t = d / L; k = a + (b - a) * t - V(0, 1, 0) * 4 * drop * t * (1 - t); spot(kind, *(k + V(0, .004, 0) + f * r.uniform(-.09, .09)), np.arctan2(f[0], f[2]))
    for a, b in zip(row, row[1:]):
        for i, k in enumerate((-1, -.36, .36, 1)): o = V(.04, 7.04, k * .95 * .86); wire(a + o, b + o, 14, .55, .34 if i in (0, 2) else .50, 'lane')
    for k in (-1, 1): wire(spur[0] + V(k * .5, 6.6, 0), spur[1] + V(k * .5, 6.04, 0), 18, .75, .31, 'wire'); wire(spur[1] + V(k * .5, 6.04, 0), spur[2] + V(k * .5, 6.04, 0), 18, .70, .31, 'wire')
    g.save('poles'); v, n, u, t = (np.array(q) for q in W); write_glb('wires', v, t, n, np.tile([1., 0, 0, 1.], (len(v), 1)), u)
def rails(g, a, b, kind, h=1.15, gap=2.2, seed=0):
    r = np.random.RandomState(seed); a, b = V(*a), V(*b); L = np.linalg.norm(b - a); n = int(L / gap); f = (b - a) / L; yaw = np.arctan2(f[0], f[2])
    for i in range(n + 1): p = a + f * L * i / n; H = h + r.uniform(-.06, .08); g.box(p + V(0, H / 2, 0), (.10, H, .11), K(WOOD), yaw + r.uniform(-.1, .1), ((1, -1),)); spot(kind, *(p + V(0, H, 0)), yaw)
    for i in range(n):
        p, q = a + f * L * i / n, a + f * L * (i + 1) / n
        for y in (.45, .92): m = (p + q) / 2 + V(0, y + r.uniform(-.03, .03), 0); g.box(m, (.035, .10, L / n), K(WOOD), yaw)
        for t in (.3, .62): spot(kind, *(p + (q - p) * t + V(0, .985, 0)), yaw)
def yard():
    """The old school: its fence, the climbing frame, and the building itself."""
    g = Geo(); rails(g, (-31, 0, -21.6), (-3.9, 0, -21.6), 'fence', seed=1); rails(g, (-.5, 0, -21.6), (6.6, 0, -21.6), 'fence', seed=2); rails(g, (6.6, 0, -21.6), (6.6, 0, 14), 'fence', seed=3); rails(g, (6.6, 0, -21.6), (32, 0, -21.6), 'fence', seed=4)
    for x in (-3.9, -.5): g.box((x, .75, -21.6), (.17, 1.5, .17), K(WOOD))
    c, u = V(10.4, 0, -6.6), 1.05; X = lambda i, j, k: c + V((i - 1.5) * u * (1 - .10 * j), j * .78, (k - 1.5) * u * (1 - .10 * j))              # the climbing frame, four by four by four, narrower at the top
    tube = lambda a, b: g.sweep([a, b], .021, 6, lambda i, j, L: K(IRON if (hash((round(a[0], 1), round(a[2], 1))) % 5) else RUST))
    lv = lambda i, k: 4 if i in (1, 2) and k in (1, 2) else 3
    for i in range(4):
        for k in range(4):
            for j in range(lv(i, k)): tube(X(i, j, k), X(i, j + 1, k))
            for j in range(1, 5):
                for di, dk in ((1, 0), (0, 1)):
                    if i + di < 4 and k + dk < 4 and j <= min(lv(i, k), lv(i + di, k + dk)):
                        a, b = X(i, j, k), X(i + di, j, k + dk); tube(a, b)
                        if j >= 2 or i in (0, 3) or k in (0, 3): [spot('frame', *(a + (b - a) * t + V(0, .02, 0)), np.arctan2(b[0] - a[0], b[2] - a[2])) for t in ((.28, .72) if j > 2 else (.5,))]
    # the schoolhouse
    x, z, w, d, h = 21., -12., 7.4, 11., 4.0; e = h + 2.7
    g.box((x, h / 2 + .25, z), (w, h + .5, d), K(WHITE), 0, ((1, -1), (1, 1))); g.box((x, .2, z), (w + .15, .5, d + .15), K(STONE))
    for i in range(18): y = .55 + i * .22; g.box((x - w / 2 - .012, y, z), (.03, .018, d), K(STONE)); g.box((x, y, z + d / 2 + .012), (w, .018, .03), K(STONE))
    for s in (-1, 1): p = [V(x + s * (w / 2 + .45), h + .15, z - d / 2 - .4), V(x + s * (w / 2 + .45), h + .15, z + d / 2 + .4), V(x, e + .3, z + d / 2 + .4), V(x, e + .3, z - d / 2 - .4)]; g.add(p, [(0, 2, 1), (0, 3, 2)] if s > 0 else [(0, 1, 2), (0, 2, 3)], [K(ROOF)] * 4); g.tri(*([V(x - w / 2, h + .4, z + s * d / 2), V(x + w / 2, h + .4, z + s * d / 2), V(x, e + .25, z + s * d / 2)][::s]), K(WHITE))
    for i in range(3): zz = z - 3.4 + 3.4 * i; g.box((x - w / 2 - .02, 2.35, zz), (.06, 2.2, 1.25), K(DARK)); g.box((x - w / 2 - .05, 2.35, zz), (.05, 2.0, 1.05), K(GLASS)); g.box((x - w / 2 - .08, 2.35, zz), (.03, .05, 1.05), K(WHITE)); g.box((x - w / 2 - .08, 2.35, zz), (.03, 2.0, .05), K(WHITE))
    g.box((x, 1.3, z + d / 2 + .02), (1.3, 2.4, .08), K(RED)); t = V(x, e + .3, z + d / 2 - 1.4); g.box(t + V(0, .7, 0), (1.5, 1.6, 1.5), K(WHITE)); [g.box(t + V(a * .62, 2.1, b * .62), (.14, 1.3, .14), K(WHITE)) for a in (-1, 1) for b in (-1, 1)]; g.sweep([t + V(0, 2.6, 0), t + V(0, 2.3, 0), t + V(0, 2.0, 0)], [.05, .22, .32], 10, lambda i, j, L: K(RUST))
    q = [t + V(a * .95, 2.75, b * .95) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; [g.tri(q[i], t + V(0, 4.3, 0), q[(i + 1) % 4], K(ROOF)) for i in range(4)]
    for i in range(30): spot('roof', x, e + .32, z - d / 2 + .1 + i * .36, 0.); spot('roof', x - w / 2 - .42, h + .20, z - d / 2 + i * .37, 0.)
    g.save('yard', True)
def farm():
    """Across the lane: the farmhouse with one lit window, and the barn."""
    g = Geo(); r = np.random.RandomState(7)
    def house(x, z, w, d, h, rise, wall, roof, kind):
        e = h + rise; g.box((x, h / 2, z), (w, h, d), K(wall), 0, ((1, -1), (1, 1)))
        for s in (-1, 1): p = [V(x - w / 2 - .4, h - .1, z + s * (d / 2 + .4)), V(x + w / 2 + .4, h - .1, z + s * (d / 2 + .4)), V(x + w / 2 + .4, e, z), V(x - w / 2 - .4, e, z)]; g.add(p, [(0, 1, 2), (0, 2, 3)] if s > 0 else [(0, 2, 1), (0, 3, 2)], [K(roof)] * 4); g.tri(*([V(x + s * w / 2, h, z - d / 2), V(x + s * w / 2, h, z + d / 2), V(x + s * w / 2, e, z)][::-s]), K(wall))
        for i in range(int(w / .5)): spot(kind, x - w / 2 + i * .5, e + .02, z, 1.571)
    house(-15, -49, 12, 8, 5.4, 3.0, STONE, ROOF, 'roof'); [g.box((-15 + dx, 9.0, -49), (.9, 2.2, .8), K(BRICK)) for dx in (-5.2, 5.2)]
    for i, dx in enumerate((-4, -1.4, 1.4, 4)): g.box((-15 + dx, 4.1, -44.98), (1.0, 1.3, .06), K(GLASS)); g.box((-15 + dx, 1.7, -44.98), (1.0, 1.5, .06), K(LIT if i == 2 else GLASS))
    house(12, -56, 20, 11, 6.2, 4.2, DARK, RUST, 'roof'); g.box((9, 2.3, -50.4), (4.4, 4.6, .1), K(WOOD))
    for i in range(24): a = i / 24 * 6.283; x, z = -15 + 16 * np.cos(a) + r.uniform(-2, 2), -62 + 7 * np.sin(a); P = [[V(x + 2.6 * np.sin(t) * np.cos(b) * r.uniform(.8, 1.1), 4.5 - 3.4 * np.cos(t), z + 2.6 * np.sin(t) * np.sin(b)) for b in np.linspace(0, 2 * np.pi, 7)] for t in np.linspace(0, np.pi, 5)]; [row.__setitem__(-1, row[0]) for row in P]; g.grid(P, [[K(DARK)] * 7] * 5, True)
    g.save('farm', True)

# ---------------------------------------------------------------- the hut: you stand at its origin, the shutters are in front of you
HUT = V(-3.6, .10, 9.0); X0, X1, Z0, Z1, EAVE, RIDGE, ZR = -1.95, 1.75, -.62, 2.45, 2.08, 2.92, .915
def hut():
    """Rough stone walls with deep openings, inside and out. The wood in it is put together in hut.gd."""
    g = Geo(); top = lambda z: EAVE + (RIDGE - EAVE) * (1 - abs(z - ZR) / (ZR - Z0)); T = .34
    def face(o, u, v, n, W, H, holes, lid=None, push=.022):
        """A wall from o along u and up v, looking along n, with rectangles cut out of it."""
        o, u, v, n = (np.asarray(q, float) for q in (o, u, v, n)); xs, ys = {0., W}, {0., H}
        for a, b, c, d in holes: xs |= {a, b}; ys |= {c, d}
        def fill(q, h): q = sorted(q); return np.unique(np.round(np.concatenate([np.linspace(a, b, max(2, int((b - a) / h) + 1)) for a, b in zip(q, q[1:]) if b - a > .001]), 4))
        xs, ys = fill(xs, .16), fill(ys, .16); edge = lambda s, t: any(a - .001 <= s <= b + .001 and c - .001 <= t <= d + .001 for a, b, c, d in holes) or s in (0, W) or t in (0, H)
        def at(s, t):
            if lid: t = min(t, lid(s))
            p = o + u * s + v * t; k = 0 if edge(s, t) else noise(np.array([p * 3.1 + 5]))[0] - .5; return p + n * k * push * 2, (s / 1.25 + n[0] * .3, 1 - t / 1.25)
        for i in range(len(xs) - 1):
            for j in range(len(ys) - 1):
                cx, cy = (xs[i] + xs[i + 1]) / 2, (ys[j] + ys[j + 1]) / 2
                if any(a < cx < b and c < cy < d for a, b, c, d in holes) or (lid and ys[j] >= max(lid(xs[i]), lid(xs[i + 1]))): continue
                q = [at(xs[i], ys[j]), at(xs[i + 1], ys[j]), at(xs[i + 1], ys[j + 1]), at(xs[i], ys[j + 1])]; ccw = np.dot(np.cross(u, v), n) > 0; g.add([k[0] for k in q], [(0, 1, 2), (0, 2, 3)] if ccw else [(0, 2, 1), (0, 3, 2)], [k[1] for k in q])
    def reveal(o, u, v, n, holes, depth):
        """The thickness of the wall, seen in the openings. n points out of the room."""
        o, u, v, n = (np.asarray(q, float) for q in (o, u, v, n))
        for a, b, c, d in holes:
            m = u * (a + b) / 2 + v * (c + d) / 2 + o
            for p, q in (((a, c), (b, c)), ((b, c), (b, d)), ((b, d), (a, d)), ((a, d), (a, c))):
                A, B = o + u * p[0] + v * p[1], o + u * q[0] + v * q[1]; L = np.linalg.norm(B - A); Q = [A, B, B + n * depth, A + n * depth]; N = np.cross(Q[1] - Q[0], Q[2] - Q[0]); g.add(Q, [(0, 1, 2), (0, 2, 3)] if np.dot(N, m - (A + B) / 2) > 0 else [(0, 2, 1), (0, 3, 2)], [(0, 0), (L / 1.25, 0), (L / 1.25, depth / 1.25), (0, depth / 1.25)])
    W, D = X1 - X0, Z1 - Z0; front = [(-.40 - X0, .40 - X0, .98, 1.80), (.90 - X0, 1.62 - X0, 0, 1.93)]; right = [(.30 - Z0, .82 - Z0, 1.12, 1.64)]; hearth = [(-.34 - Z0, .62 - Z0, 0, .90)]
    lid = lambda s: top(Z0 + s)
    face((X0, 0, Z0), (1, 0, 0), (0, 1, 0), (0, 0, 1), W, EAVE, front); face((X0, 0, Z1), (1, 0, 0), (0, 1, 0), (0, 0, -1), W, EAVE, [])
    face((X0, 0, Z0), (0, 0, 1), (0, 1, 0), (1, 0, 0), D, RIDGE, hearth, lid); face((X1, 0, Z0), (0, 0, 1), (0, 1, 0), (-1, 0, 0), D, RIDGE, right, lid)
    reveal((X0, 0, Z0), (1, 0, 0), (0, 1, 0), (0, 0, -1), front, T); reveal((X1, 0, Z0), (0, 0, 1), (0, 1, 0), (1, 0, 0), right, T); reveal((X0, 0, Z0), (0, 0, 1), (0, 1, 0), (-1, 0, 0), hearth, .52)
    face((X0 - .52, 0, -.34), (0, 0, 1), (0, 1, 0), (1, 0, 0), .96, .90, [])                                                                          # the back of the fireplace
    ex = lambda q: [(a + T, b + T, c, d) for a, b, c, d in q]; o2 = lambda s: top(Z0) if s < T else top(Z1) if s > D + T else top(Z0 + s - T)
    face((X0 - T, 0, Z0 - T), (1, 0, 0), (0, 1, 0), (0, 0, -1), W + 2 * T, EAVE, ex(front), None, .04); face((X0 - T, 0, Z1 + T), (1, 0, 0), (0, 1, 0), (0, 0, 1), W + 2 * T, EAVE, [], None, .04)
    face((X1 + T, 0, Z0 - T), (0, 0, 1), (0, 1, 0), (1, 0, 0), D + 2 * T, RIDGE, ex(right), o2, .04); face((X0 - T, 0, Z0 - T), (0, 0, 1), (0, 1, 0), (-1, 0, 0), D + 2 * T, RIDGE, [], o2, .04)
    cx, cz, w = X0 - .92, .14, .36                                                                                                               # the stack
    for u, n, o in (((0, 0, 1), (-1, 0, 0), (cx - w, 0, cz - w * 1.3)), ((0, 0, 1), (1, 0, 0), (cx + w, 0, cz - w * 1.3))): face(o, u, (0, 1, 0), n, w * 2.6, 3.75, [], None, .03)
    for n, z in (((0, 0, -1), cz - w * 1.3), ((0, 0, 1), cz + w * 1.3)): face((cx - w, 0, z), (1, 0, 0), (0, 1, 0), n, w * 2, 3.75, [], None, .03)
    g.save('hut')
    for i in range(9): x = X0 + .2 + i * .42; spot('hutroof', *(HUT + V(x, RIDGE + .10, ZR)), 1.571)
    r = np.random.RandomState(5)
    for i in range(16): z = r.uniform(Z0 - .2, ZR - .2); spot('hutroof', *(HUT + V(r.uniform(X0, X1), top(z) + .12, z)), r.rand() * 6.28)
    S = lambda x, y, z, a: spot('room', *(HUT + V(x, y, z)), a)                              # inside, for later
    for x in (-.42, -.20, .02, .24, .42): S(x, .985, Z0 - .15 - r.rand() * .08, 1.571)                          # the sill
    for z in np.arange(-.36, .66, .16): S(X0 + .10 + r.rand() * .04, 1.035, z, 0.)                                       # the mantel
    for x in (-.75, .62):
        for z in np.arange(-.40, 2.3, .22): S(x, 2.115, z + r.rand() * .05, 0.)                                          # the tie beams
    for i in range(12): a = r.rand() * 6.28; S(-1.05 + r.uniform(-.40, .40), .755, 1.95 + r.uniform(-.28, .28), a)       # the table
    for x in np.arange(.55, 1.6, .17): S(x, 1.415, Z1 - .13, 1.571)                                                      # the shelf
    for x in np.arange(.55, 1.6, .19): S(x, .975, Z1 - .13, 1.571)
    S(-.15, .475, 1.45, .4); S(-.02, .475, 1.33, 1.2)                                                                       # the stool
    got = []
    while len(got) < 46:
        x, z = r.uniform(X0 + .2, X1 - .2), r.uniform(Z0 + .15, Z1 - .2)
        if np.hypot(x, z) < .52 or (x < -.5 and z > 1.55) or any(np.hypot(a - x, b - z) < .27 for a, b in got): continue
        got.append((x, z)); S(x, .012, z, r.rand() * 6.28)
# ---------------------------------------------------------------- the truck, nose towards -z, wheels on y = 0
def truck():
    g = Geo()
    def hull(sec, uv, close=True):
        """Rounded boxes strung along z: each is (z, half width, bottom, top, corner)."""
        P = []
        for z, w, b, t, c in sec:
            r = []
            for cx, cy, a0 in ((w - c, t - c, 0), (-w + c, t - c, np.pi / 2), (-w + c, b + c, np.pi), (w - c, b + c, np.pi * 1.5)): r += [V(cx + c * np.cos(a), cy + c * np.sin(a), z) for a in np.linspace(a0, a0 + np.pi / 2, 4)]
            P.append(r + [r[0]])
        g.grid(P, [[K(uv)] * len(P[0])] * len(P), True)
        if close:
            for r, s in ((P[0], 1), (P[-1], -1)): c = np.mean(r[:-1], 0); [g.tri(*([r[i], c, r[i + 1]][::s]), K(uv)) for i in range(len(r) - 1)]
    hull([(-2.36, .56, .62, 1.05, .12), (-2.28, .66, .56, 1.14, .14), (-1.7, .70, .54, 1.20, .15), (-.98, .74, .52, 1.24, .15)], PAINT); hull([(-.98, .80, .50, 1.22, .10), (.42, .80, .50, 1.22, .10)], PAINT)
    hull([(-.86, .72, 1.18, 1.24, .02), (-.52, .66, 1.20, 1.74, .10), (-.40, .66, 1.20, 1.80, .13), (.28, .66, 1.20, 1.80, .13), (.42, .68, 1.20, 1.72, .10)], PAINT)
    p = [V(-.58, 1.27, -.855), V(.58, 1.27, -.855), V(.53, 1.68, -.60), V(-.53, 1.68, -.60)]; g.add([q + V(0, .010, -.018) for q in p], [(0, 2, 1), (0, 3, 2)], [K(GLASS)] * 4)
    for s in (-1, 1):
        q = [V(s * .725, 1.28, -.62), V(s * .725, 1.28, .22), V(s * .690, 1.68, .18), V(s * .690, 1.68, -.40)]; g.add(q, [(0, 1, 2), (0, 2, 3)] if s < 0 else [(0, 2, 1), (0, 3, 2)], [K(GLASS)] * 4)
        for z in (-1.62, 1.36):
            for rr, x, k in ((.36, .20, TYRE), (.20, .21, CHROME)): P = [[V(s * (.62 + a), .36 + rr * R * np.cos(t), z + rr * R * np.sin(t)) for t in np.linspace(0, 2 * np.pi, 15)] for a, R in ((0, 1), (x - .02, 1), (x, .9), (x, .01))]; g.grid(P, [[K(k)] * 15] * 4, s < 0)
            A = np.linspace(-.2, np.pi + .2, 10); P = [[V(s * x, .36 + r * np.sin(a), z - r * np.cos(a)) for a in A] for x, r in ((.60, .47), (.84, .46), (.88, .42), (.88, .40))]; g.grid(P, [[K(PAINT)] * 10] * 4, s < 0)
        g.box((s * .86, .52, -.28), (.16, .06, 1.9), K(DARK)); g.box((s * .80, .98, 1.40), (.05, .50, 1.98), K(PAINT)); L = V(s * .56, .92, -2.30); P = [[L + V(r * np.cos(t), r * np.sin(t), dz) for t in np.linspace(0, 2 * np.pi, 13)] for r, dz in ((.17, .20), (.165, -.06), (.145, -.08))]; g.grid(P, [[K(CHROME)] * 13] * 3, True); g.grid([[L + V(r * np.cos(t), r * np.sin(t), dz) for t in np.linspace(0, 2 * np.pi, 13)] for r, dz in ((.145, -.075), (.001, -.095))], [[K(LAMP)] * 13] * 2, True)
        g.box((s * .74, .80, 2.40), (.10, .16, .04), K(RED)); g.sweep([V(s * .74, 1.30, -.70), V(s * .95, 1.38, -.74)], .012, 5, lambda i, j, l: K(CHROME)); g.box((s * .98, 1.42, -.74), (.04, .20, .14), K(CHROME))
    g.box((0, .74, 1.40), (1.56, .05, 1.98), K(WOOD)); g.box((0, .98, 2.38), (1.6, .50, .05), K(PAINT)); g.box((0, .98, .46), (1.6, .50, .05), K(PAINT)); g.box((0, .46, -2.44), (1.62, .17, .09), K(CHROME)); g.box((0, .48, 2.46), (1.60, .14, .08), K(CHROME)); g.box((0, .45, 0), (1.0, .14, 4.4), K(DARK))
    for i in range(7): g.box((0, .66 + i * .062, -2.335 - .012 * (3 - abs(3 - i))), (.78, .022, .05), K(CHROME))
    g.box((0, .84, -2.32), (.80, .42, .03), K(DARK)); g.save('truck')

# ---------------------------------------------------------------- people and things you see close to
def crease(p, f, a): return a * (np.abs(noise(p * f) - .5) * 2 - .5)
def farmer_sdf(p):
    q = p.copy(); q[..., 0] = np.abs(q[..., 0]); z = p * V(1, 1, 1.32)
    coat = capsule(z, (0, 1.26, 0), (0, .62, .01), .155, .225); coat = smin(coat, capsule(z, (-.13, 1.34, 0), (.13, 1.34, 0), .085, .085), .08); coat = smax(coat, .60 - p[..., 1], .02) + crease(p, V(9, 3.5, 9), .024) * step(1.30, .9, p[..., 1]) + crease(p + 2, V(16, 12, 16), .010)
    d = np.minimum(coat, capsule(p, (.185, 1.36, 0), (.245, 1.06, .02), .066, .056) + crease(p, V(18, 9, 18), .010)); d = smin(d, capsule(p, (.245, 1.06, .02), (.215, .82, -.07), .056, .047) + crease(p, V(18, 9, 18), .008), .02)
    d = np.minimum(d, capsule(q, (.095, .62, .01), (.10, .10, .01), .075, .062)); d = np.minimum(d, smax(ellipsoid(q, (.105, .055, -.045), (.062, .070, .150)), -p[..., 1], .01))
    head = ellipsoid(p, (0, 1.545, -.012), (.078, .105, .092)); head = smin(head, capsule(p, (0, 1.525, -.095), (0, 1.505, -.115), .012, .015), .02); head = smin(head, capsule(p, (0, 1.40, .0), (0, 1.48, 0), .052, .052), .03)
    scarf = smax(ellipsoid(p, (0, 1.562, .012), (.096, .118, .108)), -(ellipsoid(p, (0, 1.530, -.125), (.066, .094, .090))), .012); scarf = smin(scarf, capsule(p, (0, 1.435, -.075), (0, 1.385, -.085), .028, .016), .03) + crease(p, V(26, 26, 26), .006); hand = ellipsoid(p, (.212, .765, -.085), (.036, .062, .036))
    return np.minimum(np.minimum(d, hand), np.minimum(head, scarf))
def cloth_of(p, c, f=1.): return np.tile(c, (len(p), 1)) * (.72 + .55 * fbm(p * 24 * f, 3))[:, None]
def farmer():
    def paint(p, n, ao, cav, sh):
        y = p[:, 1]; c = cloth_of(p, [.20, .215, .155]); hd = (y > 1.385); scarf = hd & (length((p - V(0, 1.530, -.125)) / V(.066, .094, .090)) > 1.02); c = np.where(hd[:, None], cloth_of(p, [.60, .42, .33]), c); sc = cloth_of(p, [.36, .16, .15]); dots = step(.72, .80, noise(p * 95)); sc = mix(sc, [.62, .56, .48], dots * .7); c = np.where(scarf[:, None], sc, c)
        for s in (-1, 1): c = mix(c, [.10, .06, .05], np.exp(-(length((p - V(s * .028, 1.552, -.092)) * V(.7, 1.3, .5)) / .0085) ** 2) * (hd & ~scarf))
        c = mix(c, [.40, .17, .15], np.exp(-(length((p - V(0, 1.482, -.085)) * V(.45, 1.6, .5)) / .008) ** 2) * (hd & ~scarf)); boot = y < .36; c = np.where(boot[:, None], cloth_of(p, [.07, .10, .075]), c); c = np.where(((length(p - V(.212, .755, -.085)) < .068) & (y < .81))[:, None], cloth_of(p, [.58, .40, .32]), c); mud = step(.30, .02, y) * step(.35, .6, fbm(p * 20, 3)); c = mix(c, [.24, .18, .12], mud * .8); return c * (.4 + .6 * ao)[:, None], np.where(boot, .45, .80)
    v, t = mesh_region(farmer_sdf, (-.34, -.01, -.24), (.34, 1.70, .24), .011, 3000); t, n = orient(farmer_sdf, v, t); bake('farmer', [(0, farmer_sdf, v, t, n)], 1024, paint, ao_scale=2.4, detail=5)
    arm = lambda p: np.minimum(smin(capsule(p, (0, 0, 0), (0, -.29, .0), .068, .056) + crease(p, V(18, 9, 18), .010), capsule(p, (0, -.29, 0), (0, -.53, -.06), .056, .047) + crease(p, V(18, 9, 18), .008), .02), smin(ellipsoid(p, (0, -.60, -.078), (.030, .062, .040)), capsule(p, (0, -.63, -.09), (0, -.70, -.10), .020, .014), .02))
    v, t = mesh_region(arm, (-.09, -.73, -.16), (.09, .08, .09), .007, 700); t, n = orient(arm, v, t); bake('farmer_arm', [(0, arm, v, t, n)], 256, lambda p, n, ao, cav, sh: (np.where((p[:, 1] < -.555)[:, None], cloth_of(p, [.58, .40, .32]), cloth_of(p, [.20, .215, .155])) * (.4 + .6 * ao)[:, None], np.full(len(p), .8)), ao_scale=2, detail=5)
def sack():
    """What is left of the last one: a sack with a face."""
    def f(p):
        d = ellipsoid(p, (0, .092, 0), (.128, .098, .150)); d = smin(d, capsule(p, (0, .070, .13), (0, .050, .20), .050, .030), .05); d = smin(d, smax(length((p - V(0, .045, .235)) * V(1, 1.5, 1)) - .085, -(p[..., 2] - .205), .02), .02); d = d + crease(p, V(11, 11, 6), .022) + crease(p + 3, V(26, 30, 14), .006) * step(.05, .14, p[..., 2])
        d = smax(d, .002 - p[..., 1], .02)
        for s, r in ((-1, .021), (1, .026)): d = smax(d, -sphere(p, (s * .050, .168 + .006 * s, -.055), r), .004)
        return d
    def paint(p, n, ao, cav, sh):
        w = np.sin(p[:, 0] * 1900) * np.sin(p[:, 2] * 1900); c = np.tile([.47, .385, .26], (len(p), 1)) * (.72 + .5 * fbm(p * 30, 3) + .10 * w)[:, None]; c = mix(c, [.20, .15, .10], step(.46, .72, fbm(p * 15 + 2, 4)) * .7); c = mix(c, [.22, .17, .12], step(.05, .0, p[:, 1]) * .8)
        up = step(.05, .30, n[:, 1])
        for s, r in ((-1, .021), (1, .026)): q = length((p - V(s * .050, .165, -.055)) * V(1, .4, 1)); c = mix(c, [.012, .010, .010], step(r + .003, r - .004, q)); c = mix(c, [.10, .07, .05], np.exp(-((q - r - .006) / .006) ** 2) * .7)
        m = np.abs(p[:, 2] - .035 - 3.0 * (p[:, 0]) ** 2 * -1) ; line = np.exp(-(m / .0022) ** 2) * (np.abs(p[:, 0]) < .062) * up; st = np.exp(-((np.mod(p[:, 0] / .017, 1) - .5) / .12) ** 2) * (m < .011) * (np.abs(p[:, 0]) < .062) * up; c = mix(c, [.06, .045, .04], np.clip(line + st, 0, 1)); c = mix(c, [.30, .23, .13], np.exp(-((p[:, 2] - .172) / .008) ** 2) * .8); return c * (.3 + .7 * ao)[:, None], np.full(len(p), .92)
    v, t = mesh_region(f, (-.17, -.01, -.18), (.17, .21, .28), .005, 2200); t, n = orient(f, v, t); bake('sack', [(0, f, v, t, n)], 1024, paint, lambda p, k: .0007 * np.sin(p[..., 0] * 1900) * np.sin(p[..., 2] * 1900), ao_scale=1.2, detail=1.6)
def robin():
    """Fourteen centimetres of good news."""
    from build_birds import rows
    f = lambda p: smin(smin(ellipsoid(p, (0, .052, -.002), (.0245, .0255, .031)), ellipsoid(p, (0, .0775, -.019), (.0165, .0160, .0175)), .012), smax(np.abs((p[..., 1] - .040) + (p[..., 2] - .030) * .22) - .0030, np.maximum(np.abs(p[..., 0]) - .0080, np.maximum(p[..., 2] - .076, -p[..., 2])), .003), .006)
    wing = lambda p: smin(f(p), ellipsoid(rot(side_(p), (.022, .055, .0), 'x', -.22), (.0205, .054, .014), (.0060, .0145, .031)), .0015)
    beak = lambda p: capsule(p, (0, .0765, -.034), (0, .0750, -.0465), .0026, .0005); legs = lambda p: np.min(np.stack([capsule(side_(p), a, b, r, r * .8) for a, b, r in (((.009, .032, .002), (.0100, .003, -.001), .0011), ((.0100, .0024, -.001), (.0100, .0014, -.0125), .0010), ((.0100, .0024, -.001), (.0155, .0014, -.0105), .0010), ((.0100, .0024, -.001), (.0050, .0014, -.0105), .0010), ((.0100, .0024, -.001), (.0095, .0014, .0085), .0010))]), 0); eye = lambda p: sphere(side_(p), (.0135, .0800, -.0265), .0030)
    def coat(p): a = np.arctan2(p[..., 0], p[..., 1] - .05) * .026; s = p[..., 2] - .7 * (p[..., 1] - .05); return rows(s / .0042, a, 1.0, .0048, .5)
    def paint(p, n, ao, cav, sh):
        t, r, fu = coat(p); c = np.tile([.27, .215, .145], (len(p), 1)) * (.85 + .3 * r)[:, None]; low = step(.048, .036, p[:, 1]); c = mix(c, [.66, .62, .55], low * step(.0, .5, -n[:, 1] + .3)); d = length((p - V(0, .064, -.034)) * V(1.05, .80, 1)); red = step(.0255, .0205, d + .003 * (noise(p * 300) - .5)); c = mix(c, [.68, .235, .055], red); c = mix(c, [.42, .43, .44], np.exp(-((d - .0265) / .0026) ** 2) * .7); c = mix(c, [.12, .09, .06], step(.75, 1., t) * .20)
        c = np.where((sh == 1)[:, None], V(.10, .08, .07), c); c = np.where((sh == 2)[:, None], V(.28, .17, .11), c); c = np.where((sh == 3)[:, None], V(.010, .008, .008), c); return c * (.45 + .55 * ao)[:, None], np.where(sh == 3, .05, np.where(sh == 1, .35, .85)), (sh == 3).astype(float)
    sh = []
    for i, h, lo, hi, st, k in ((0, wing, (-.034, .018, -.044), (.034, .098, .080), .0014, 1500), (1, beak, (-.005, .070, -.049), (.005, .081, -.030), .0004, 60), (2, legs, (-.020, -.001, -.016), (.020, .035, .012), .0005, 400), (3, eye, (-.018, .075, -.031), (.018, .084, -.022), .0005, 80)): v, t = mesh_region(h, lo, hi, st, k); t, n = orient(h, v, t); sh.append((i, h, v, t, n))
    sh = [(i, (lambda p, h=h: h(p / 10) * 10), v * 10, t, n) for i, h, v, t, n in sh]                 # ten times too big, so that there is room for it on its sheet. The game shrinks it
    bake('robin', sh, 1024, lambda p, *a: paint(p / 10, *a), lambda p, k: -.0022 * coat(p / 10)[0] if k == 0 else np.zeros(p.shape[:-1]), ao_scale=2.5, detail=6)
def side_(p): q = p.copy(); q[..., 0] = np.abs(q[..., 0]); return q
def wear():
    """The scarecrow's coat sleeves (they hang down -y from the joint), the straw in them, and his hat."""
    N = 22; r = np.random.RandomState(9)
    def tube(name, prof, L):
        g = Geo(); ys = np.linspace(0, 1, 26); P = []
        for t in ys: P.append([V(np.cos(a), 0, np.sin(a)) * (np.interp(t, *prof) * (1 + .10 * np.sin(3 * a + 17 * t) * np.sin(9 * t + 1) + .055 * np.sin(5 * a - 31 * t) + .03 * np.sin(2 * a + 60 * t))) + V(0, -L * t, 0) for a in np.linspace(0, 2 * np.pi, N + 1)])
        g.grid(P, [[(j / N * 1.5, t * L * 3.6) for j in range(N + 1)] for t in ys]); g.save(name)
    tube('sleeve_up', ([0, .1, .8, 1.], [.060, .071, .062, .055]), .30); tube('sleeve_low', ([0, .15, .74, .80, .97, 1.], [.055, .062, .058, .064, .064, .054]), .275)
    g = Geo()                                                                                    # straw, round a cuff at the origin, pointing down -y
    for i in range(64):
        a = r.rand() * 6.283; b = V(np.cos(a), 0, np.sin(a)) * r.uniform(.028, .044); d = V(np.cos(a) * r.uniform(.05, .9), -1, np.sin(a) * r.uniform(.05, .9)); d /= np.linalg.norm(d); L = r.uniform(.035, .10); s = np.cross(d, V(np.cos(a), .2, np.sin(a))); s *= .0011 / np.linalg.norm(s); m = b + d * L * .5 + V(*r.randn(3)) * .004; e = b + d * L + V(*r.randn(3)) * .012; u = ((i % 5) / 5 + .1, .5)
        for k in (1, -1): g.grid([[b - s, b + s], [m - s, m + s], [e - s * .7, e + s * .7]], [[u, u]] * 3, k < 0)
    g.save('cuff_straw'); g = Geo()
    for i in range(420):                                                                         # and all over the ground, one metre round
        a = r.rand() * 6.283; q = r.rand() ** .7; b = V(np.cos(a) * q, r.uniform(.0, .025), np.sin(a) * q); y = r.rand() * 3.14; d = V(np.cos(y), r.uniform(-.15, .22), np.sin(y)); L = r.uniform(.06, .22); s = np.cross(d, V(0, 1, 0)); s *= .0016 / np.linalg.norm(s); u = ((i % 5) / 5 + .1, .5); m = b + d * L * .5 + V(0, r.uniform(0, .02), 0); g.grid([[b - s, b + s], [m - s, m + s], [b + d * L - s, b + d * L + s]], [[u, u]] * 3, False)
    g.save('straw'); g = Geo(); f = lambda a, t: .014 * np.sin(2 * a + .6) * t + .008 * np.sin(5 * a + 2) * t                                         # hat: y = 0 is the brim
    pr = [(.002, .118), (.045, .122), (.075, .116), (.090, .095), (.096, .050), (.100, .010), (.104, .001), (.130, -.003), (.160, -.006), (.186, -.004), (.192, -.002), (.186, -.008), (.160, -.012), (.130, -.009), (.104, -.004), (.098, .008), (.092, .050), (.086, .090), (.002, .112)]
    g.grid([[V(q * np.cos(a) * .93, y + f(a, max(q - .10, 0) / .09), q * np.sin(a) * 1.05) for a in np.linspace(0, 2 * np.pi, 73)] for q, y in pr], [[(j / 72 * 3, i * .16) for j in range(73)] for i in range(len(pr))], False); g.save('hat')

if __name__ == '__main__':
    for k in sys.argv[1:] or ['ground', 'hedge', 'tree', 'lines', 'yard', 'farm', 'hut', 'truck', 'farmer', 'sack', 'robin', 'wear']: globals()[k]()
    if SPOTS: keep()
    if 'truck' in sys.argv or len(sys.argv) == 1:
        from PIL import Image
        Image.fromarray(np.repeat(np.repeat(np.array([PAL], np.uint8), 16, 0), 16, 1)).save(os.path.join(HERE, '..', 'art', 'field_colours.png'))
