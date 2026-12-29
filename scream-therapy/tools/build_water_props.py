#!/usr/bin/env python3
"""What there is to look at in "Slack Water", in detail: python3 tools/build_water_props.py [boat outside buoy gull shore anchor torch]
The boat keeps the lines of boat() in build_water_models.py, because ocean.gdshader and wave.gdshader cut the water out of it by the same sum: 3.7 m long, waterline at y = 0, bow at -z. Put in place by slack_water.gd and episodes/slack_water/reef.gd."""
import os, sys
import numpy as np
from hard import *
from hard import _grime, _o, _ring
HERE = os.path.dirname(os.path.abspath(__file__)); R90 = np.pi / 2
EYES = [(x, y, z) for x in (-.35, 0, .35) for y in (.75, 1.10, 1.35) for z in (-.1, .35, .75)]                    # where a head can be: on the middle thwart

# ---------------------------------------------------------------- the lines of the boat
def wide(u): u = np.asarray(u, float); return .70 * (1 - .28 * np.clip((.42 - u) / .42, 0, 1) ** 2) * (1 - np.clip((u - .42) / .58, 0, 1) ** 2.6) + .012
def top(u): return .40 + .24 * u ** 2.5 + .07 * (1 - u) ** 3
def bot(u): return -.16 + .50 * np.clip((u - .78) / .22, 0, 1) ** 2
def at(u, a, out=0.):
    th = a * R90; x = (wide(u) + out) * np.sin(th) ** .8; return V(x, bot(u) - out * np.cos(th) + (top(u) - bot(u)) * (1 - np.cos(th)), 1.75 - 3.7 * u - .16 * np.clip((u - .8) / .2, 0, 1) * a + .06 * np.clip(.1 - u, 0, .1) * 10 * a)
def height(u, y): return float(np.arccos(np.clip(1 - (y - bot(u)) / (top(u) - bot(u)), -1, 1)) / R90)                                                  # how far round the side a height is
STRAKES = 7; RIBS = np.linspace(.055, .905, 14); JOINTS = [0, RIBS[4], RIBS[9], 1.]                  # planks are cut under a rib, so that no piece is longer than its picture is wide
def between(a, b, n): return np.r_[np.linspace(a, b, n)] if b < .95 else np.r_[np.linspace(a, .9, n - 4), np.linspace(.925, 1, 5)]
def side(p, s): return p * V(s, 1, 1)
def sweep(k, path, sec, mat, angle=40, caps=(True, True), grain=2):
    """path: (place, sideways, up). sec: outline of (sideways, up)."""
    return k.loft([[p + s_ * a + u_ * b for a, b in sec] for p, s_, u_ in path], mat, caps, angle, grain=grain)
def rounded(w, h, r, n=3):
    """An outline w by h with round corners."""
    return [(sx * (w / 2 - r) + r * np.cos(a), sy * (h / 2 - r) + r * np.sin(a)) for sx, sy, a0 in ((1, 1, 0), (-1, 1, R90), (-1, -1, np.pi), (1, -1, 3 * R90)) for a in a0 + np.arange(n) / (n - 1) * R90]
def rope(k, path, r, mat='rope', n=8, ends=True):
    """Laid rope: its own axes are the way round it and the way along it, so that the strands follow every bend."""
    path = np.asarray(path, float); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]; P, Q = [], []; x = None
    for i in range(len(path)):
        f = path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]; f = f / np.linalg.norm(f)
        if x is None: w = V(0, 1, 0) if abs(f[1]) < .9 else V(1, .1, 0); x = np.cross(f, w)
        x = x - f * (x @ f); x /= np.linalg.norm(x); y = np.cross(f, x); a = np.arange(n + 1) / n * 2 * np.pi; P.append(path[i] + r * (np.cos(a)[:, None] * x + np.sin(a)[:, None] * y)); Q.append(np.c_[a, 0 * a + r, 0 * a + L[i]])
    p = k.grid(np.array(P), mat, 80, flip=True); p['q'] = np.concatenate(Q); p['half'] = V(np.pi, r, L[-1] / 2); p['bent'] = True
    if ends:
        for i, s in ((0, -1), (-1, 1)): f = path[i] - path[1 if i == 0 else -2]; f /= np.linalg.norm(f); k.rod(path[i] - f * r * .2, path[i] + f * r * .5, r * .96, mat + 'end', 8, r * .4)
    return p
def laid(tone, strands=3, lay=7., dirt=1.):
    tone = np.asarray(tone, float); s = lambda g: np.abs(np.sin((g.q[:, 0] * strands + g.q[:, 2] / np.maximum(g.half[:, 1], 1e-4) / lay * 2 * np.pi * strands / 3) / 2))
    def c(g): a = s(g); f = fbm(np.c_[g.q[:, 0] * 3 + g.q[:, 2] * 190, g.q[:, 0] * 9 - g.q[:, 2] * 60, g.seed * 9], 3); C = tone * (.34 + .62 * a ** .7 + .34 * (f - .5))[:, None]; C = mix(C, C * V(.55, .52, .42), step(.40, .70, fbm(g.w * 9, 4))); C, r = _grime(g, C, np.full(len(a), .92), dirt * .8); return C, r, np.zeros(len(a))
    return c, lambda g: g.half[:, 1] * .42 * s(g) + .0004 * fbm(np.c_[g.q[:, 0] * 3 + g.q[:, 2] * 190, g.q[:, 0] * 9 - g.q[:, 2] * 60, g.seed * 9], 2)

# ---------------------------------------------------------------- what the boat is painted with
VARNISH = lambda: wood((.335, .200, .098), (.150, .078, .036), grey=.42, wear=.65, gloss=.42, crack=.75)
BARE = lambda: wood((.36, .275, .185), (.165, .110, .068), grey=.62, wear=.8, crack=.9)
def patchy(a, b, where):
    """Two materials in one: where(g) from 0 to 1 says how much of the second."""
    def c(g): w = clamp(where(g), 0, 1); A, r1, z1 = a[0](g); B, r2, z2 = b[0](g); return mix(A, B, w), r1 * (1 - w) + r2 * w, z1 * (1 - w) + z2 * w
    return c, lambda g: a[1](g) + (b[1](g) - a[1](g)) * clamp(where(g), 0, 1)
def inside_paint():
    P = gloss((.455, .520, .470), .56, (.335, .255, .170), (.58, .55, .44)); deep = lambda g: 1.05 * step(.16, -.10, g.w[:, 1] + .10 * (fbm(g.w * 7, 4) - .5)) * (.45 + fbm(g.w * V(16, 16, 5), 4)); return greasy(patchy(P, BARE(), lambda g: step(.60, .66, .42 * step(.10, -.12, g.w[:, 1]) + fbm(g.q * V(24, 24, 5) + g.seed[:, None] * 9, 4) * .62 + .30 * g.edge)), lambda w: .75 * step(.02, -.13, w[:, 1]) + .30 * step(.35, .0, w[:, 1]), (.060, .062, .040), .8)

def shell_of(k, out, mat):
    """One face of the planking: every plank a part of its own, standing proud of the one below."""
    J = STRAKES
    for s in (1, -1):
        for j in range(J):
            a0, a1 = j / J, (j + 1) / J; lap = .0075 if j else 0.; e = [(a0, lap), (a0 + (a1 - a0) * .5, lap * .5), (a1, 0.)]; m = mat(j, s)
            for den, us in zip((.80, 1.15, .72) if out < .01 else (1, 1, 1), (between(a, b, 11) for a, b in zip(JOINTS, JOINTS[1:]))):
                k._den = den; P = [[side(at(u, a, out + l), s) for a, l in e] for u in us]; k.grid(P, m, 25, flip=(s > 0) != (out > 0), grain=2)
                if j: k.grid([[side(at(u, a0 - .002, out), s), side(at(u, a0, out + lap), s)] for u in us], m, 25, flip=(s > 0) != (out > 0), grain=2)

def inner():
    """What you see sitting in it: the planks from inside, ribs, gunwales, stem, transom."""
    k = Kit(); us = np.r_[np.linspace(0, .9, 27), np.linspace(.925, 1, 5)]
    shell_of(k, -.0095, lambda j, s: 'paint'); k._den = 1.
    # ---- ribs, steamed and bent, riveted through every plank
    for u in RIBS:
        for s in (1, -1):
            path = []
            for a in np.linspace(.0 if u < .8 else .10, .965, 10): p, q = at(u, a, -.0075), at(u, a + .01, -.0075); f = q - p; f /= np.linalg.norm(f); n = np.cross(V(0, 0, 1), f); path.append((side(p, s), V(0, 0, 1), side(n, s)))
            sweep(k, path, [(-.0110, -.004), (.0110, -.004), (.0110, .0075), (.0080, .0105), (-.0080, .0105), (-.0110, .0075)], 'rib', 30, grain=1)
            for j in range(1, STRAKES):
                a = (j + .42) / STRAKES; i = np.argmin([abs(np.linalg.norm(q[0]) - np.linalg.norm(side(at(u, a, -.0075), s))) for q in path]); p, q = at(u, a, -.0075), at(u, a + .01, -.0075); f = (q - p) / np.linalg.norm(q - p); n = side(np.cross(V(0, 0, 1), f), s); k.loft([[side(p, s) + n * h + r_ * (np.cos(t) * V(0, 0, 1) + np.sin(t) * side(f, s)) for t in np.arange(6) / 6 * 6.283] for r_, h in ((.0062, .0095), (.0056, .0125), (.0022, .0135))], 'copper', (False, True), 60)
    # ---- the risers the thwarts sit on, and a stringer under the gunwale
    for s in (1, -1):
        for y, t, h, u0, u1 in ((.248, .016, .038, .02, RIBS[11] + .003), (.150, .010, .026, .04, RIBS[10] + .003)):
            path = []
            for u in np.linspace(u0, u1, 16): a = height(u, y); p, q = at(u, a, -.0185), at(u, a + .01, -.0185); f = (q - p) / np.linalg.norm(q - p); path.append((side(p, s), side(np.cross(V(0, 0, 1), f), s), side(f, s)))
            [sweep(k, path[i:i + 6], rounded(t, h, .003, 2), 'paint', 35) for i in (0, 5, 10)]
        # gunwale: a cap over the edge, a rubbing strake outside, an inwale on blocks inside
        path = []
        for u in us: a, b = at(u, 1), at(min(u + .01, 1), 1); f = (b - a) if u < 1 else a - at(u - .01, 1); f = f / np.linalg.norm(f); n = np.cross(V(0, 1, 0), f); n /= np.linalg.norm(n); n = n * (1 if n[0] > 0 else -1); path.append((side(a + V(-.010, .008, 0), s), side(n, s), V(0, 1, 0)))
        for lo, hi in ((0, 11), (10, 21), (20, 32)):                                                                          # in three lengths
            q = path[lo:hi]; sweep(k, q, [(-.0300, -.006), (-.0300, .010), (-.0262, .0152), (-.018, .0172), (.018, .0172), (.0262, .0152), (.0300, .010), (.0300, -.006)], 'rail', 40, grain=2); sweep(k, [(p + V(0, -.024, 0), a, b) for p, a, b in q], [(.014, -.017), (.014, .018), (.034, .018), (.0385, .008), (.0385, -.007), (.034, -.017)], 'rail', 40, grain=2); sweep(k, [(p + V(0, -.024, 0), a, b) for p, a, b in q[:-2 if hi == 32 else None]], [(-.012, -.016), (-.012, .018), (-.030, .018), (-.032, .010), (-.032, -.010), (-.030, -.016)], 'rail', 40, grain=2)
        for u in np.linspace(.09, .87, 13): p = at(u, 1); q = at(u + .01, 1); k.bolt(side(p + V(-.010, .0247, 0), s), (0, 1, 0), .0046, 'copper')
        # the pad the rowlock stands in
        u = (1.75 - .22) / 3.7; p = at(u, 1); q = at(u + .02, 1); f = side(q - p, s); yaw = np.arctan2(f[0], f[2])
        with k.at(T(*side(p + V(-.012, .0325, 0), s)) @ R('y', yaw)): k.loft([[V(x, y, z) for x, z in rounded(w, l, .010, 3)] for w, l, y in ((.058, .230, -.012), (.058, .230, .002), (.050, .215, .0085))], 'rail', (True, True), 40, grain=2)
    # ---- the transom from inside, its cap with the notch for a sculling oar, and its knees
    zt = 1.75 + .0; ta = np.linspace(0, 1, 9)
    for j in range(5):
        y0, y1 = [-.155, -.03, .095, .215, .33, .475][j], [-.155, -.03, .095, .215, .33, .475][j + 1]; ys = np.linspace(y0 + .0012, y1 - .0012, 4); w_ = [at(0, max(height(0, y), .02), -.002) for y in ys]; k.loft([[V(-w[0], y, w[2] + z), V(w[0], y, w[2] + z), V(w[0], y, w[2] + z + .008), V(-w[0], y, w[2] + z + .008)] for y, w, z in zip(ys, w_, (.0025, .0, .0, .0025))], 'paint', (True, True), 30, grain=0)
    e = at(0, 1); hx = e[0] + .012; arch = [(-hx, .0), (-hx, .020), (-.075, .034), (-.050, .034)] + [(.036 * np.cos(a), .020 + .036 * np.sin(a) - .010) for a in np.linspace(np.pi, 2 * np.pi, 7)] + [(.050, .034), (.075, .034), (hx, .020), (hx, .0), (.060, -.052), (-.060, -.052)]
    with k.at(T(0, e[1] + .006, e[2] - .004)): k.prism(arch, .040, 'rail', .005, 40, 0)
    for s in (1, -1):                                                                                                      # grown knees in both corners
        with k.at(T(s * (e[0] - .030), e[1] + .004, e[2] - .022) @ (S(1) if s > 0 else S(-1, 1, 1)) @ R('x', R90)): k.prism([(0, 0), (-.200, .004), (-.196, -.020), (-.110, -.034), (-.052, -.070), (-.034, -.125), (-.022, -.215), (.020, -.218)], .024, 'rail', .004, 40, 1)
    # ---- the bow: breasthook, stem head, a ring with the painter made fast
    tip = at(1, 1); L_, R_ = at(.905, 1, -.020), at(.955, 1, -.020); y_ = lambda q: q[1] + .012; ring = [side(L_, 1), side(R_, 1), V(.012, tip[1], tip[2] + .060), V(-.012, tip[1], tip[2] + .060), side(R_, -1), side(L_, -1), V(-.10, L_[1], L_[2] - .055), V(0, L_[1] + .002, L_[2] - .075), V(.10, L_[1], L_[2] - .055)]
    k.loft([[p + V(0, h, 0) for p in ring] for h in (-.026, .010)], 'rail', (True, True), 30, grain=2); [k.bolt(p, (0, 1, 0), .0046, 'copper') for p in (side(L_, 1) + V(-.05, .0112, -.03), side(L_, -1) + V(.05, .0112, -.03), V(0, R_[1] + .012, R_[2] - .02))]
    k.box((0, .30 + .19, tip[2] + .065), (.040, .40, .050), 'rail', .008, 1, R('x', .10))
    with k.at(T(0, L_[1] + .014, L_[2] - .105)): k.lathe([(.0, .012), (.012, .010), (.020, .003), (.021, -.002)], 'iron', 14, 50); k.tube([V(.0190 * np.sin(a), .024 - .0190 * np.cos(a), .0) for a in np.arange(14) / 14 * 6.283], .0034, 'iron', 7, closed=True)
    # ---- under the boards: the keelson, floors, and the water that is always there
    k._den = .5
    [k.box((0, -.128, z), (.090, .040, 1.35), 'bare', .006, 2) for z in (-.325, 1.025)]
    for z in np.linspace(1.45, -1.05, 11): u = (1.75 - z) / 3.7; a = height(u, -.066); w = at(u, a)[0] - .012; k.prism([(-w, -.064), (w, -.064), (w * .72, -.112), (0, -.145), (-w * .72, -.112)], .026, 'bare', .003, 40, 0); k.parts[-1]['v'] += V(0, 0, z)
    k._den = .8; zz = np.linspace(1.70, -1.12, 14); k.grid([[V(s * (at((1.75 - z) / 3.7, height((1.75 - z) / 3.7, -.088))[0] - .001), -.088, z) for s in (-1, 1)] for z in zz], 'bilge', 60, grain=2, flip=True)['stay'] = True; k._den = 1.
    return k
def tris_of(k): return np.concatenate([put(x, p['v'])[p['t']] for p in k.parts for x in p['xf'] if p['node'] == 'mesh'])
def pillow(k, w, h, d, mat, puff=3.2, n=9, wave=.0, r=None):
    """Stuffed cloth, lying on z = 0: w by h, d thick."""
    x = np.sin(np.linspace(-1, 1, n) * R90); X, Y = np.meshgrid(x, x, indexing='ij'); Z = ((1 - np.abs(X) ** puff) * (1 - np.abs(Y) ** puff)) ** .42; q = np.stack([X * w / 2 * (1 - .05 * Y ** 2), Y * h / 2 * (1 - .05 * X ** 2), 0 * X], -1)
    W_ = wave * (fbm(q.reshape(-1, 3) * 16 + 3, 3) - .5).reshape(X.shape) * Z; k.grid(q + np.stack([0 * X, 0 * X, d * (.45 + .55 * Z) * Z ** .3 + W_], -1), mat, 70); k.grid(q + np.stack([0 * X, 0 * X, d * .02 * Z], -1), mat, 70, flip=True)

def fittings():
    """Everything in it that is not the boat: thwarts, boards, oars, rope, bucket, box, flask, cushion. The hand reel and the torch are nodes."""
    k = Kit(); r = np.random.RandomState(8)
    # ---- bottom boards, screwed to cleats, trodden pale in the middle
    for i in range(7):
        x = (i - 3) * .112; far = 1.05 - abs(i - 3) * .12; z0, z1 = -far, 1.62 - .02 * abs(i - 3); w = .103
        for a, b in ((z0, .32), (.323, z1)): k.box((x + r.uniform(-.0015, .0015), -.050 + r.uniform(-.0012, .0012), (a + b) / 2), (w, .016, b - a), 'board', .0035, 2, R('y', r.uniform(-.002, .002)))
        for z in (-.90 + .05 * abs(i - 3), -.40, .26, .385, .95, 1.50): [k.rod((x + q, -.0424, z), (x + q, -.0412, z), .0042, 'brass', 8, .0004) for q in (-.030, .030)] if z > z0 + .03 else None
    # ---- thwarts: two boards each, their edges rounded, on turned legs, with a knee at each end
    for z, y, legs in ((.62, .285, 1), (-.45, .280, 1), (1.42, .285, 0)):
        for q in (-.5, .5):
            zc = z + q * .135; u = (1.75 - zc) / 3.7; L = at(u, height(u, y))[0] - .022; k.box((0, y, zc), (2 * L, .026, .1285), 'seat', .006, 0, R('z', r.uniform(-.001, .001)))
            for s in (-1, 1): [k.rod((s * (L - .045), y + .0128, zc + e), (s * (L - .045), y + .0140, zc + e), .0045, 'brass', 8, .0004) for e in (-.035, .035)]
        if legs:
            for s in (-1, 1):
                with k.at(T(s * .30, -.042, z)): k.lathe([(.0, y - .013 + .042), (.021, y - .013 + .042), (.021, y - .035 + .042), (.013, y - .055 + .042), (.0185, y - .10 + .042), (.0215, y - .16 + .042), (.0165, .085), (.0125, .060), (.022, .040), (.022, .004), (.021, .0), (.0, .0)], 'seat', 14, 50)
            for s in (-1, 1):
                u = (1.75 - z) / 3.7; a0 = height(u, y + .013); g = [at(u, a, -.019) for a in np.linspace(a0, .985, 6)]; p0 = g[0]; poly = [(q[0], q[1]) for q in g] + [(g[-1][0] - .024, g[-1][1] - .002), (g[3][0] - .030, g[3][1] - .002), (g[1][0] - .044, g[1][1] + .004), (p0[0] - .064, y + .034), (p0[0] - .125, y + .025), (p0[0] - .140, y + .0132)]
                with k.at(S(1) if s > 0 else S(-1, 1, 1)): k.prism(poly, .024, 'seat', .004, 40, 1); k.parts[-1]['v'] += V(0, 0, z)
                [k.bolt((s * (p0[0] - .070), y + .030, z + e), (-s * .4, 1, 0), .0045, 'copper') for e in (0,)]
    # ---- rowlocks: a horned crutch on a pin, on a lanyard
    for s in (-1, 1):
        u = (1.75 - .22) / 3.7; p = at(u, 1); q = side(p + V(-.012, .041, 0), s)
        with k.at(T(*q)):
            k.box((0, .0015, 0), (.034, .003, .088), 'galv', .0012, 2); [k.bolt((0, .0028, z), (0, 1, 0), .0042, 'galv') for z in (-.034, .034)]; k.lathe([(.0, .012), (.010, .012), (.0125, .009), (.0125, .0)], 'galv', 12, 40)
            k.rod((0, -.03, 0), (0, .034, 0), .0062, 'galv', 10); k.tube(curve([V(0, .092, -.046), V(0, .086, -.037), V(0, .066, -.0325), V(0, .046, -.026), V(0, .034, -.010), V(0, .032, 0), V(0, .034, .010), V(0, .046, .026), V(0, .066, .0325), V(0, .086, .037), V(0, .092, .046)], 2), [.0030, .0042, .0050, .0052, .0054, .0058, .0062, .0066, .0070, .0072, .0074, .0072, .0070, .0066, .0062, .0058, .0054, .0052, .0050, .0042, .0030], 'galv', 9); rope(k, curve([V(-s * .006, .022, .004), V(-s * .026, .012, .020), V(-s * .040, -.030, .030), V(-s * .048, -.085, .010), V(-s * .043, -.062, -.026), V(-s * .036, -.030, -.040), V(-s * .024, -.018, -.044)], 4), .0022, 'cord', 6)
    with k.node('loose'):                                                                                              # what falls out when it goes over
        # ---- the oars, shipped along the sides
        for s, x in ((-1, -.40), (1, .37)):
            a, b = V(x, .3185, 1.44), V(x * .78, .3125, -1.12); d = (b - a) / np.linalg.norm(b - a); at_ = lambda t: a + (b - a) * t
            ax = np.eye(4); f = -d; X = np.cross(V(0, 1, 0), f); X /= np.linalg.norm(X); ax[:3, 0], ax[:3, 1], ax[:3, 2], ax[:3, 3] = X, np.cross(f, X), f, b; L = np.linalg.norm(b - a)                                     # z back along the loom, the blade ahead of it
            with k.at(ax):
                ring = lambda z, rx, ry, oy=0.: [V(rx * np.cos(q), ry * np.sin(q) + oy, z) for q in np.arange(14) / 14 * 6.2832]
                k.loft([ring(z, q, q) for z, q in ((.0, .0150), (.35, .0170), (.75, .0185), (1.20, .0195))], 'oar', (True, True), 50, grain=2); k.loft([ring(z, q, q) for z, q in ((1.20, .0195), (1.70, .0200), (2.32, .0200), (2.345, .0175))], 'oar', (True, True), 50, grain=2)
                k.loft([ring(z, q, q) for z, q in ((2.335, .0140), (2.36, .0165), (2.42, .0175), (2.50, .0165), (2.545, .0170), (2.560, .0130))], 'grip', (True, True), 50, grain=2)
                k.loft([ring(z, q, q) for z, q in ((1.52, .0202), (1.522, .0226), (1.745, .0226), (1.747, .0202))], 'leather', (False, False), 40, grain=2); k.loft([ring(z, q, q) for z, q in ((1.700, .0222), (1.702, .0300), (1.722, .0300), (1.724, .0222))], 'leather', (False, False), 40, grain=2); [k.rod((.0226 * np.cos(q), .0226 * np.sin(q), z), (.0236 * np.cos(q), .0236 * np.sin(q), z), .0028, 'copper', 6, .0003) for z in (1.532, 1.735) for q in np.arange(5) / 5 * 6.28 + s]
                secs = [(.02, .0150, .0150, 0), (-.05, .0185, .0130, 0), (-.11, .0330, .0098, .001), (-.18, .0500, .0068, .002), (-.27, .0580, .0055, .004), (-.40, .0585, .0050, .009), (-.47, .0560, .0048, .013), (-.485, .0500, .0030, .014)]
                k.loft([[V(rx * np.sign(np.cos(q)) * abs(np.cos(q)) ** .8, ry * np.sign(np.sin(q)) * abs(np.sin(q)) ** .8 + oy + .004 * np.exp(-(rx * np.cos(q) / .010) ** 2) * (np.sin(q) > 0) * (z < -.1), z) for q in np.arange(18) / 18 * 6.2832] for z, rx, ry, oy in secs], 'blade', (True, True), 45, grain=2); k.loft([[V(rx * np.sign(np.cos(q)) * abs(np.cos(q)) ** .8, ry * np.sign(np.sin(q)) * abs(np.sin(q)) ** .8 + .0128, z) for q in np.arange(18) / 18 * 6.2832] for z, rx, ry in ((-.452, .0578, .0052), (-.476, .0566, .0052))], 'copper', (False, False), 45, grain=2)
        # ---- a bucket, dented, with its handle down
        with k.at(T(-.27, -.042, -.78) @ R('y', .5)):
            dent = lambda p: p * (1 - .07 * np.exp(-((p - V(.09, .10, .06)) ** 2).sum(1) / .003))[:, None]; k.lathe([(.1235, .2070), (.1265, .2085), (.1290, .2060), (.1280, .2020), (.1240, .2005), (.1165, .150), (.1160, .1465), (.1135, .1455), (.1010, .040), (.0975, .012), (.0985, .008), (.0985, .001), (.0960, .0), (.0, .003)], 'bucket', 30, 35, dent); k.lathe([(.1235, .2070), (.1220, .1990), (.1000, .040), (.0955, .012), (.0, .0085)][::-1], 'bucketin', 30, 35, dent)
            for s in (-1, 1): k.box((s * .1255, .186, 0), (.004, .034, .026), 'bucket', .0015, 1); k.rod((s * .120, .190, 0), (s * .135, .190, 0), .0042, 'galv', 8)
            A = np.linspace(-R90, R90, 17); k.tube([V(.1300 * np.sin(a), .190 + .020 * np.cos(a), .1335 * np.cos(a)) for a in A], .0026, 'galv', 6); k.tube([V(.1300 * np.sin(a), .190 + .020 * np.cos(a), .1335 * np.cos(a)) for a in np.linspace(-.42, .42, 6)], .0085, 'grip', 9)
            k.lathe([(.0, .021), (.070, .0205), (.0975, .0215)], 'bilge', 24, 60)
        # ---- the anchor rope: a coil made by somebody careful, the end up to the ring in the bow
        P = []
        for i in range(6 * 26): a = i / 26 * 6.2832; t = i / (6 * 26); P.append(V(.05 + (.118 + .020 * np.sin(a * .17 + 1) + .008 * np.sin(a * 2.3)) * np.cos(a), -.032 + .088 * t + .0045 * np.sin(a * 1.7), -.985 + (.118 + .020 * np.sin(a * .17 + 1) + .006 * np.sin(a * 1.9)) * np.sin(a)))
        P += curve([P[-1], V(.215, .055, -1.02), V(.150, .015, -1.20), V(.02, .070, -1.36), V(-.015, .20, -1.475), V(-.008, .44, -1.535)], 7)[1:].tolist(); rope(k, P, .0088, 'rope', 8)
        # ---- a tin box of hooks and lead, a spool, a knife, a flask, a cushion, and the life jacket nobody is wearing
        with k.at(T(.205, -.042, -.735) @ R('y', -.28)):
            k.box((0, .052, 0), (.315, .104, .165), 'tinbox', .006, 0); k.box((0, .117, 0), (.321, .026, .171), 'tinbox', .008, 0); k.box((0, .1045, 0), (.312, .004, .162), 'gap', .001, 0); [(k.box((x, .098, .0850), (.030, .034, .004), 'galv', .0015, 1), k.box((x, .108, .0885), (.018, .010, .006), 'galv', .002, 0)) for x in (-.095, .095)]
            [k.box((x, .1315, 0), (.018, .006, .020), 'galv', .002, 0) for x in (-.055, .055)]; k.tube(curve([V(-.055, .132, 0), V(-.054, .150, .004), V(-.035, .158, .006), V(.035, .158, .006), V(.054, .150, .004), V(.055, .132, 0)], 3), .0040, 'galv', 8); [k.box((s * .1575, y, z), (.004, .024, .024), 'galv', .0015, 1) for s in (-1, 1) for y in (.014, .118) for z in (-.071, .071)]
            with k.at(T(-.105, .130, -.020)): k.lathe([(.0, .034), (.026, .034), (.028, .032), (.028, .029), (.021, .028), (.0205, .006), (.028, .005), (.028, .002), (.026, .0), (.0, .0)], 'spool', 20, 40); k.lathe([(.0215, .028), (.0250, .025), (.0252, .009), (.0215, .006)], 'line', 20, 60)
            with k.at(T(.085, .1335, .035) @ R('y', .6)): k.loft([[V(x, y, z) for y, z in rounded(.0085, w, .004, 3)] for x, w in ((-.054, .012), (-.050, .018), (.0, .017), (.040, .020), (.048, .014))], 'grip', (True, True), 50, grain=0); k.box((.088, .0, .0), (.082, .0016, .015), 'steel', .0005, 0)
        with k.at(T(-.345, -.042, .06) @ R('y', .3) @ R('z', .05)): k.lathe([(.0, .292), (.030, .292), (.0355, .286), (.0360, .232), (.0340, .228), (.0340, .222), (.0385, .216), (.0445, .204), (.0455, .196), (.0455, .034), (.0465, .030), (.0465, .004), (.0440, .0), (.0, .0)], 'flask', 26, 40); k.lathe([(.0362, .286), (.0372, .284), (.0372, .278), (.0362, .276)], 'flaskband', 26, 40)
        with k.at(T(-.235, .299, 1.42) @ R('y', .10) @ R('x', -R90)): pillow(k, .37, .25, .062, 'canvas', 5., 11, .010); e = np.linspace(0, 2 * np.pi, 41)[:-1]; k.tube([V(.186 * np.sign(np.cos(a)) * abs(np.cos(a)) ** .36, .126 * np.sign(np.sin(a)) * abs(np.sin(a)) ** .36, .008) for a in e], .0045, 'piping', 6, closed=True, up=(0, 0, 1))
        with k.at(T(.215, .300, 1.415) @ R('y', -.30) @ R('x', -R90)):
            for (x, y, w, h, z, d) in ((-.105, .0, .115, .27, .0, .058), (.105, .0, .115, .27, .0, .058), (.0, .02, .098, .24, .0, .050), (-.095, -.015, .110, .23, .054, .046), (.03, .015, .125, .22, .050, .046)): k._m, was = k._m @ T(x, y, z) @ R('z', r.uniform(-.08, .08)), k._m; pillow(k, w, h, d, 'jacket', 3.6, 9, .012); k._m = was
            for y in (-.075, .075): k.grid([[V(x, y + e, .108 + .004 * np.sin(x * 40) - 6.5 * x ** 2 * (abs(x) > .06) + .02 * (abs(x) > .06)) for e in (-.013, .013)] for x in np.linspace(-.14, .15, 12)], 'webbing', 60); k.parts[-1]['stay'] = True
            k.box((.03, .075, .118), (.034, .036, .008), 'spool', .003, 0)
    # ---- the yellow torch, on the boards under the thwart: a node, because you find it again further down
    with k.node('torch'): torch_(k)
    # ---- the hand reel on the gunwale, and its bracket
    REEL = V(.60, .50, -.16)
    with k.at(T(*REEL)):
        for x in (-.0600, .0600): k.box((x, -.034, 0), (.011, .100, .030), 'seat', .003, 1)
        k.box((0, -.078, 0), (.150, .014, .046), 'seat', .003, 0); k.rod((-.088, 0, 0), (.072, 0, 0), .0050, 'galv', 10); k.rod((.066, 0, 0), (.074, 0, 0), .0095, 'galv', 6, .001); k.rod((-.088, 0, 0), (-.080, 0, 0), .0095, 'galv', 6, .001)
    with k.node('reel'), k.at(T(4., 0, 0)):
        for x in (-.0465, .0465):
            for q in range(2):
                with k.at(T(x, 0, 0) @ R('x', q * R90 + .3)): k.loft([[V(h, y, z) for y, z in [(y0 * L_, z0 * w_) for y0, z0 in ((1, -.5), (1, .5), (.75, 1), (-.75, 1), (-1, .5), (-1, -.5), (-.75, -1), (.75, -1))]] for h, L_, w_ in ((-.0052, .082, .0110), (-.0040, .085, .0130), (.0040, .085, .0130), (.0052, .082, .0110))], 'seat', (True, True), 40, grain=1)
        for q in range(4): a = q * R90 + .3; k.rod((-.0540, np.cos(a) * .068, np.sin(a) * .068), (.0540, np.cos(a) * .068, np.sin(a) * .068), .0062, 'seat', 9, .001)
        k.lathe([(.0200, .0412), (.0196, .0), (.0200, -.0412)], 'seat', 24, 50); k.parts[-1]['v'] = (k.parts[-1]['v'] - V(4., 0, 0)) @ R('z', R90)[:3, :3].T + V(4., 0, 0)      # what it is wound on: bare wood once the line is out
        k.tube([V(.054, np.cos(.3) * .068, np.sin(.3) * .068), V(.075, np.cos(.3) * .068, np.sin(.3) * .068)], .0040, 'galv', 8); k.rod((.066, np.cos(.3) * .068, np.sin(.3) * .068), (.094, np.cos(.3) * .068, np.sin(.3) * .068), .0088, 'grip', 12, .003)
    with k.node('wound'), k.at(T(6., 0, 0)):                                                                          # the line itself, which gets less
        k.lathe([(.0, .0425), (.058, .0425), (.0610, .0400), (.0630, .0300), (.0622, .0150), (.0638, .0), (.0624, -.0180), (.0630, -.0310), (.0605, -.0400), (.058, -.0425), (.0, -.0425)], 'line', 40, 70); k.parts[-1]['v'] = (k.parts[-1]['v'] - V(6., 0, 0)) @ R('z', R90)[:3, :3].T + V(6., 0, 0)
    k.pivot = {'reel': V(4., 0, 0), 'torch': V(5., 0, 0), 'wound': V(6., 0, 0)}; return k
def torch_(k):
    """In its own axes: the light comes out at -z. As long and as thick as the one the script puts in your hand."""
    with k.at(T(5., 0, 0) @ R('x', R90)):                                                                             # turned about z: y up here is +z there... from the tail to the glass
        k.lathe([(.0, .1120), (.0100, .1118), (.0150, .1090), (.0165, .1040), (.0165, .0960), (.0190, .0940), (.0190, .0880)], 'rubber', 22, 45); k.lathe([(.0190, .0880), (.0186, .0860), (.0186, -.0480), (.0200, -.0500)], 'yellow', 24, 45)
        for y in np.linspace(-.010, .070, 9): k.lathe([(.0186, y + .0030), (.0202, y + .0018), (.0202, y - .0018), (.0186, y - .0030)], 'yellow', 24, 40)
        k.lathe([(.0200, -.0500), (.0275, -.0600), (.0292, -.0640), (.0292, -.0870)], 'yellow', 26, 45); k.lathe([(.0292, -.0860), (.0318, -.0870), (.0322, -.0890), (.0322, -.0985), (.0310, -.0998), (.0270, -.0998), (.0262, -.0960), (.0262, -.0930)], 'rubber', 28, 40); [k.box((.0318 * np.cos(a), -.0935, .0318 * np.sin(a)), (.0030, .0090, .0040), 'rubber', .0008, 1, R('y', -a)) for a in np.arange(14) / 14 * 6.2832]
        k.lathe([(.0, -.0910), (.0265, -.0905)][::-1], 'glassy', 24, 60, None)
    with k.at(T(5., 0, 0)): k.box((0, .0208, -.030), (.0150, .0060, .0340), 'rubber', .0025, 2); k.box((0, .0245, -.026), (.0090, .0050, .0140), 'yellow', .0018, 2); k.tube([V(.0145 * np.sin(a), .0, .1120 + .0100 - .0100 * np.cos(a)) for a in np.arange(14) / 14 * 6.283], .0014, 'steel', 5, closed=True)

def torch():
    """The torch again, on its own and with everything on it: it is in your hand for a third of the episode. Same size, same axes: the light comes out at -z."""
    k = Kit(); r = np.random.RandomState(12); W = np.arange
    with k.at(R('x', R90)):                                                                                          # y runs from the tail (+) to the glass (-)
        k.lathe([(.0, .1125), (.0095, .1125), (.0128, .1112), (.0150, .1085), (.0156, .1040), (.0156, .1010)], 'rubber', 32, 45)
        k.lathe([(.0156, .1012), (.0178, .1004), (.0192, .0985), (.0192, .0895), (.0184, .0880)], 'rubber', 32, 40)
        for a in W(26) / 26 * 6.2832: k.box((.0193 * np.cos(a), .0940, .0193 * np.sin(a)), (.0018, .0085, .0022), 'rubber', .0006, 1, R('y', -a))
        k.lathe([(.0180, .0882), (.0180, .0868), (.0186, .0860), (.0186, .0812), (.0178, .0804), (.0178, -.0170), (.0186, -.0178), (.0186, -.0478), (.0194, -.0496)], 'yellow', 36, 40)
        for y in np.linspace(-.0120, .0755, 15): k.lathe([(.0177, y + .0026), (.0192, y + .0020), (.0200, y + .0008), (.0200, y - .0008), (.0192, y - .0020), (.0177, y - .0026)], 'sleeve', 32, 50)
        k.lathe([(.0194, -.0494), (.0202, -.0520), (.0228, -.0562), (.0262, -.0602), (.0286, -.0636), (.0292, -.0668), (.0292, -.0800), (.0286, -.0806), (.0286, -.0822)], 'yellow', 40, 40)
        for a in W(12) / 12 * 6.2832 + .13: k.tube([V(np.cos(a) * q, y, np.sin(a) * q) for q, y in ((.0196, -.0516), (.0226, -.0562), (.0258, -.0600), (.0283, -.0638), (.0290, -.0672))], .0013, 'yellow', 6)
        k.lathe([(.0284, -.0812), (.0310, -.0818), (.0318, -.0830), (.0318, -.0962), (.0312, -.0984), (.0296, -.0998), (.0280, -.0998), (.0272, -.0984), (.0268, -.0940)], 'rubber', 40, 35)
        for a in W(20) / 20 * 6.2832: k.box((.0319 * np.cos(a), -.0894, .0319 * np.sin(a)), (.0026, .0118, .0046), 'rubber', .0010, 2, R('y', -a))
        q = np.linspace(.0268, .0052, 12); k.lathe([(x, -.0945 + .0270 * (1 - (x / .0268) ** 2)) for x in q], 'mirror', 40, 70, None)       # the mirror, and the bulb in it
        k.lathe([(.0056, -.0680), (.0050, -.0700), (.0036, -.0712), (.0036, -.0745)], 'brass', 18, 40); k.lathe([(.0, -.0828), (.0016, -.0824), (.0027, -.0812), (.0031, -.0795), (.0029, -.0775), (.0022, -.0755), (.0020, -.0742)][::-1], 'bulb', 18, 60)
    for a in (-1, 1): k.box((a * .0186, 0, -.0330), (.0010, .0012, .0280), 'yellow', .0004, 2)                              # where the two halves of the mould met
    # the switch, in its raised bed
    k.box((0, .0190, -.0330), (.0150, .0056, .0300), 'yellow', .0024, 2); k.box((0, .0216, -.0330), (.0112, .0014, .0250), 'rubber', .0005, 2); k.box((0, .0234, -.0385), (.0092, .0040, .0120), 'red', .0015, 2)
    [k.box((0, .0256, -.0385 + z), (.0086, .0012, .0012), 'red', .0004, 0) for z in (-.0036, -.0012, .0012, .0036)]
    k._den = 4.; th = np.linspace(-.80, .80, 15); k.grid([[V(np.sin(a) * .01865, -np.cos(a) * .01865, z) for a in th] for z in (-.0462, -.0192)], 'label', 60, flip=True); k.parts[-1]['stay'] = True; k._den = 1.
    k.tube([V(np.cos(a) * .0062, 0, .1150 + np.sin(a) * .0062 + .0012) for a in W(18) / 18 * 6.2832], .0011, 'steel', 6, closed=True)
    A = W(34) / 33 * 6.2832; loop = [V(.0008 + .0170 * np.sin(a) * (1 - .25 * np.cos(a)), .0040 * np.sin(a * .5) - .0020 * np.sin(2 * a), .1235 + .0360 * (1 - np.cos(a))) for a in A]; rope(k, loop, .0017, 'cord', 7, False); k.tube([V(-.0024, 0, .1262), V(.0, .001, .1262), V(.0030, 0, .1262)], .0030, 'cordend', 8)
    k.pivot = {}; 
    def tag(im, d):
        W_, H = im.size; d.rectangle((0, 0, W_, H), fill=(28, 40, 58)); d.rectangle((10, 10, W_ - 10, H - 10), outline=(214, 208, 188), width=5); d.text((W_ / 2, H * .30), 'SEA-LITE', fill=(232, 226, 204), font=letters(104), anchor='mm'); d.text((W_ / 2, H * .60), 'WATERPROOF  ·  FLOATS', fill=(214, 120, 60), font=letters(44, True, 'Sans'), anchor='mm'); d.text((W_ / 2, H * .82), '2 x C  1.5V      + ->', fill=(214, 208, 188), font=letters(38, False, 'Sans'), anchor='mm')
    def around(m):                                                                                                   # a print bent round the underside
        def c(g): d = dict(g.__dict__); d['q'] = np.c_[0 * g.w[:, 0], np.arctan2(g.w[:, 0], -g.w[:, 1]), g.w[:, 2] + .0327]; d['half'] = np.tile(V(0, .80, .0135), (len(g.w), 1)); return m[0](type(g)(**d))
        return c, None
    YEL = lambda: patchy(greasy(flat((.70, .43, .030), .36, 0, 1.2, .5), lambda w: .35 + .8 * step(.0, .05, w[:, 2]), (.12, .075, .020), .75), flat((.50, .36, .12), .62, 0, .8), lambda g: step(.60, .68, .62 * g.edge + .55 * fbm(g.w * V(160, 160, 40), 3) + .16 * step(.5, .7, fbm(g.w * 60, 3))))
    k.bake('torch', 1024, dict(yellow=YEL(), sleeve=rubber((.036, .036, .037), .8), rubber=rubber((.030, .030, .031), .7), red=paint((.42, .040, .022), .6, (.25, .06, .04), 0., .42, metal=0.), mirror=chrome(.12), brass=brass((.44, .31, .13), (.12, .08, .04), .5, .1), bulb=flat((.62, .62, .58), .08, 0, .2, .0), steel=tin((.40, .41, .42), .35), label=around(image((640, 420, tag), .42, .75)), cord=laid((.46, .43, .33), 3, 6), cordend=flat((.30, .27, .20), .8)), 48, .0035, .05, floor=None)
def boat():
    a, b = inner(), fittings(); ta, tb = tris_of(a), tris_of(b); hands = lambda w: .8 * np.exp(-((w[:, 2] - .15) / .28) ** 2) * step(.40, .46, w[:, 1]); part = sys.argv[2:3] or ['in', 'gear']
    BOARD = patchy(wood((.300, .215, .140), (.125, .080, .048), grey=.55, wear=.9, gloss=.80, crack=.9), flat((.055, .060, .040), .5, 0, .6), lambda g: .85 * step(.50, .68, fbm(g.w * V(9, 9, 5) + 7, 4) + .20 * step(.16, .36, np.abs(g.w[:, 0]))))
    if 'in' in part: a.bake('boat', 2048, dict(paint=inside_paint(), rib=VARNISH(), rail=greasy(patchy(VARNISH(), BARE(), lambda g: step(.52, .60, .75 * fbm(g.w * V(9, 9, 3) + 3, 4) + .30 * step(.3, .9, g.n[:, 1]) - .06)), hands, (.10, .065, .035), .6), copper=brass((.40, .235, .125), (.10, .17, .135), .3, .55), iron=iron((.10, .085, .075), .75), bare=BARE(), bilge=(lambda g: (np.tile(V(.030, .034, .024), (len(g.q), 1)) * (.7 + .8 * fbm(g.w * 8, 4))[:, None], np.full(len(g.q), .34), np.zeros(len(g.q))), lambda g: .0006 * fbm(g.w * 14, 3))), 48, .012, .45, eyes=EYES, away=.45, walls=tb)
    if 'gear' in part: b.bake('boat_gear', 2048, dict(board=BOARD, seat=greasy(patchy(VARNISH(), BARE(), lambda g: step(.50, .60, .70 * fbm(g.w * V(5, 9, 11) + 3, 4) + .34 * step(.3, .9, g.n[:, 1]) * np.exp(-(g.w[:, 0] / .34) ** 2) - .06)), lambda w: .25 + 0 * w[:, 0], (.08, .055, .03), .5), oar=wood((.42, .290, .165), (.21, .125, .066), grey=.30, wear=.6, gloss=.46, crack=.4), blade=patchy(gloss((.50, .47, .38), .6, (.42, .30, .18), (.22, .30, .33)), BARE(), lambda g: step(.60, .66, fbm(g.w * V(20, 20, 6), 4) + .2 * g.edge)), grip=wood((.30, .19, .105), (.13, .075, .04), grey=.1, gloss=.35), leather=flat((.135, .070, .038), .55, 0, 1.1, .4, .0012), copper=brass((.40, .235, .125), (.10, .17, .135), .3, .55), brass=brass((.36, .27, .12), shine=.3), galv=patchy(tin((.40, .41, .41), .25), iron((.10, .07, .055), .9), lambda g: step(.56, .66, fbm(g.w * 34, 4))), steel=tin((.46, .47, .47), .2),
        bucket=paint((.135, .245, .285), .75, rust=1., gloss=.42, dirt=1.2), bucketin=paint((.33, .33, .30), .9, rust=1., gloss=.6, dirt=1.4), bilge=flat((.030, .034, .024), .05, 0, .2), rope=laid((.50, .385, .225)), ropeend=flat((.30, .22, .13), .95), cord=laid((.42, .40, .33), 3, 6), cordend=flat((.3, .28, .22), .95), tinbox=paint((.085, .155, .105), .7, rust=.9, gloss=.36, dirt=1.2), gap=flat((.012, .011, .010), .9, 0, .2), spool=flat((.40, .115, .065), .4, 0, 1.), line=(lambda g: (np.tile(V(.44, .49, .36), (len(g.q), 1)) * (.62 + .38 * np.abs(np.sin(g.w @ V(1600, 420, 90))) * (.6 + .4 * np.abs(np.sin(g.w @ V(-1500, 300, 500)))))[:, None] * clamp(.35 + g.cav * .65, 0, 1)[:, None], np.full(len(g.q), .45), np.zeros(len(g.q))), lambda g: .0006 * np.abs(np.sin(g.w @ V(1600, 420, 90)))), flask=image((900, 900, tartan), .32, .5, .25), flaskband=tin((.5, .5, .5), .1), canvas=greasy(cloth((.225, .270, .230), 1500., .95), lambda w: .5 * step(.45, .7, fbm(w * 13, 3)), (.10, .085, .06), .7), piping=cloth((.46, .42, .32), 1500.), jacket=greasy(cloth((.52, .165, .042), 1700., .9), lambda w: .55 * step(.40, .72, fbm(w * 11 + 2, 4)), (.20, .10, .05), .7), webbing=cloth((.47, .44, .36), 2400.), yellow=flat((.72, .47, .035), .38, 0, 1.1, .3), rubber=rubber((.028, .028, .029)), glassy=flat((.30, .32, .33), .10, .3, .3)), 48, .010, .40, eyes=EYES, away=.45, walls=ta, loose=('reel', 'torch'))
def tartan(im, d):
    W, H = im.size; a = np.zeros((H, W, 3)) + V(150, 26, 24); st = ((.0, .16, V(20, 46, 34)), (.30, .36, V(20, 24, 56)), (.44, .60, V(20, 46, 34)), (.505, .525, V(214, 180, 70)), (.78, .80, V(226, 220, 204))); x, y = (np.arange(W) / W * 9) % 1, (np.arange(H) / H * 9) % 1
    for lo, hi, c in st: m = (x >= lo) & (x < hi); a[:, m] = a[:, m] * .45 + c * .55; n = (y >= lo) & (y < hi); a[n] = a[n] * .45 + c * .55
    a[int(H * .02):int(H * .27)] = V(168, 158, 128); a[int(H * .88):] = V(120, 118, 112); from PIL import Image; im.paste(Image.fromarray(a.astype(np.uint8)))

def outside():
    """The same planks from the water: what you see over the side, and when it lies bottom up above you."""
    k = Kit(); shell_of(k, .013, lambda j, s: 'topstrake' if j == STRAKES - 1 else 'planks')
    # ---- keel, skeg, stem
    us = np.linspace(0, .97, 26); path = [(V(0, bot(u) - .020, 1.75 - 3.7 * u), V(1, 0, 0), V(0, 1, 0)) for u in us if u < .80]; h = lambda z: .050 + .060 * step(.7, 1.75, z)
    k.loft([[p + V(x, y * (h(p[2]) if y < 0 else 1), 0) for x, y in ((-.016, .012), (.016, .012), (.014, -.94), (.010, -1.), (-.010, -1.), (-.014, -.94))] for p, _, _ in path], 'planks', (True, True), 40, grain=2)
    st = [at(u, 0) + V(0, -.020, 0) for u in np.linspace(.78, .985, 9)] + [at(1, a) + V(0, 0, -.020) for a in np.linspace(.25, 1, 5)] + [at(1, 1) + V(0, .055, -.030)]; st = np.array([q * V(0, 1, 1) for q in st]); sec = []
    for i, q in enumerate(st): f = st[min(i + 1, len(st) - 1)] - st[max(i - 1, 0)]; f /= np.linalg.norm(f); n = np.cross(V(1, 0, 0), f); n = n * (1 if n[2] < 0 or n[1] < 0 else -1); sec.append([q + V(x, 0, 0) + n * d for x, d in ((-.018, -.030), (.018, -.030), (.0165, .036), (.010, .046), (-.010, .046), (-.0165, .036))])
    k.loft(sec, 'stem', (True, True), 40, grain=1); k.box((0, st[-1][1] + .003, st[-1][2] + .004), (.030, .006, .070), 'galv', .002, 2, R('x', .1))
    # ---- transom, name and all
    ys = [-.176, -.03, .095, .215, .33, .470]
    for j in range(5):
        yy = np.linspace(ys[j] + .0010, ys[j + 1] - .0010, 5); w_ = [at(0, max(height(0, y), .02), .017) for y in yy]; k.loft([[V(w[0], y, w[2] + .012), V(-w[0], y, w[2] + .012), V(-w[0], y, w[2] + z), V(w[0], y, w[2] + z)] for y, w, z in zip(yy, w_, (.020, .024, .024, .024, .020))], 'planks' if j < 4 else 'topstrake', (True, True), 30, grain=0)
    with k.at(T(0, .275, at(0, .8)[2] + .0245)), k.fine(1.6): k.box((0, 0, 0), (.62, .105, .0012), 'name', 0, 1)
    for x in (-.17, .17): k.tube([V(x, -.13, 1.775), V(x, -.13, 1.790)], .006, 'galv', 8)
    k.box((0, -.02, 1.782), (.034, .28, .016), 'stem', .004, 1)
    WHITE, BLUE, RED = gloss((.60, .585, .515), .56, (.33, .25, .165), (.46, .52, .47)), gloss((.075, .155, .235), .60, (.33, .25, .165), (.56, .55, .47)), flaky((.245, .070, .046), wood((.30, .23, .16), (.13, .09, .06), grey=.5, crack=.7), .42, 1.1); line = lambda g: g.w[:, 1] + .012 * (fbm(g.w * V(6, 1, 6), 3) - .5)
    def scum(m):
        def c(g): C, r_, z = m[0](g); y = g.w[:, 1]; a = fbm(g.w * V(24, 60, 24), 4); w = np.exp(-((y - .012) / .030) ** 2) * (.45 + .9 * a); C = mix(C, V(.115, .125, .050), clamp(w, 0, 1) * .85); b = step(.66, .72, fbm(g.w * 75, 3)) * step(.02, -.06, y) * step(.45, .60, fbm(g.w * 5 + 3, 4)); C = mix(C, V(.46, .44, .37), b * .85); C = mix(C, V(.070, .090, .040), step(.02, -.05, y) * step(.42, .66, fbm(g.w * 8 + 9, 4)) * .65); return C, clamp(r_ - .15 * step(.03, -.01, y), .15, 1), z
        return c, lambda g: m[1](g) + .0022 * step(.62, .74, fbm(g.w * 75, 3)) * step(.02, -.06, g.w[:, 1]) * step(.45, .60, fbm(g.w * 5 + 3, 4))
    HULL = scum(patchy(WHITE, RED, lambda g: step(.004, -.002, line(g))))
    def name(im, d): W, H = im.size; d.rectangle((0, 0, W, H), fill=(150, 146, 129)); d.text((W / 2, H * .50), 'MARIGOLD', fill=(22, 40, 60), font=letters(118), anchor='mm')
    k.bake('boat_out', 1024, dict(planks=HULL, topstrake=BLUE, stem=scum(patchy(VARNISH(), RED, lambda g: step(.004, -.002, line(g)))), galv=tin((.36, .37, .37), .6), name=image((900, 152, name), .45, .9)), 40, .012, .35, floor=None)

# ---------------------------------------------------------------- what else is up there: a buoy, gulls, the shore behind you
def buoy():
    """A channel buoy, 1.9 m across and 3.4 m high. Waterline at y = 0."""
    k = Kit(); r = np.random.RandomState(4)
    k.lathe([(.0, .930), (.375, .925), (.385, .900), (.62, .820), (.90, .600), (.955, .565), (.985, .555), (.985, .535), (.950, .525), (.950, .33), (.968, .32), (.968, .27), (.950, .26), (.950, -.10), (.985, -.115), (.985, -.140), (.950, -.150), (.93, -.33), (.80, -.40), (.0, -.42)], 'red', 40, 35, lambda p: p * (1 - .035 * np.exp(-((p - V(.75, .25, .55)) ** 2).sum(1) / .05) - .03 * np.exp(-((p - V(-.9, .35, .1)) ** 2).sum(1) / .04))[:, None])
    for a in np.arange(12) / 12 * 6.2832 + .1: k.bolt((.967 * np.cos(a), .556, .967 * np.sin(a)), (0, 1, 0), .017, 'rusty', 'hex')
    for a in (.6, .6 + np.pi): d = V(np.cos(a), 0, np.sin(a)); c = d * .78 + V(0, .715, 0); k.tube(curve([c - V(d[2], 0, -d[0]) * .07 - V(0, .03, 0), c - V(d[2], 0, -d[0]) * .06 + V(0, .10, 0), c + V(0, .13, 0), c + V(d[2], 0, -d[0]) * .06 + V(0, .10, 0), c + V(d[2], 0, -d[0]) * .07 - V(0, .03, 0)], 3), .018, 'rusty', 8)
    leg = lambda a, t: V(np.cos(a) * (.55 - .35 * t), .80 + 2.10 * t, np.sin(a) * (.55 - .35 * t)); A = np.arange(4) * R90 + np.pi / 4
    for i, a in enumerate(A):
        k.rod(leg(a, -.02), leg(a, 1.), .034, 'red', 10, .002); k.box(leg(a, 0) + V(0, .012, 0), (.15, .02, .15), 'red', .004, 1, R('y', -a)); b = A[(i + 1) % 4]
        for t0, t1 in ((.02, .32), (.32, .62)): k.rod(leg(a, t0), leg(b, t1), .015, 'red', 7, .001); k.rod(leg(b, t0), leg(a, t1), .015, 'red', 7, .001)
        for t in (.32, .62, .98): k.rod(leg(a, t), leg(b, t), .022, 'red', 8, .001)
    for t in np.linspace(.08, .90, 9): p, q = leg(A[0], t), leg(A[1], t); m = (p + q) / 2; d = (q - p) / np.linalg.norm(q - p); w = min(.15, np.linalg.norm(q - p) * .42); o = m / np.linalg.norm(m * V(1, 0, 1)) * V(1, 0, 1) * .03; k.rod(m - d * w + o, m + d * w + o, .011, 'rusty', 7, .001)
    with k.at(T(0, 1.30, 0)):                                                                                              # the bell, and what the sea strikes it with
        k.rod((0, .26, 0), (0, .172, 0), .020, 'rusty', 8); k.box((0, .275, 0), (.62, .035, .05), 'red', .004, 0, R('y', np.pi / 4)); k.lathe([(.0, .185), (.050, .180), (.080, .160), (.098, .110), (.112, .04), (.135, -.04), (.172, -.085), (.180, -.10), (.170, -.105), (.150, -.085), (.118, -.03), (.0, .12)], 'bronze', 28, 55)
        for a in A + np.pi / 4: d = V(np.cos(a), 0, np.sin(a)); k.rod(d * .27 + V(0, .22, 0), d * .235 + V(0, -.05, 0), .011, 'rusty', 7, .001); k.lathe([(.0, .045), (.030, .036), (.042, .0), (.030, -.036), (.0, -.045)], 'rusty', 12, 60); k.parts[-1]['v'] += d * .235 + V(0, -.08, 0)
    with k.at(T(0, 2.36, 0) @ R('y', np.pi / 4)):                                                                         # the radar reflector
        for i in range(3): k.box((0, 0, 0), (.62, .62, .010) if i == 0 else (.010, .62, .62) if i == 1 else (.62, .010, .62), 'plate', .002, 1)
        for i in range(8): s_ = [1 if i & (1 << q) else -1 for q in range(3)]; k.rod((.31 * s_[0], 0, 0), (0, .31 * s_[1], 0), .007, 'rusty', 6, .001) if s_[2] > 0 else None
    k.lathe([(.0, 2.955), (.22, 2.95), (.24, 2.94), (.24, 2.915), (.0, 2.91)], 'red', 24, 40)
    with k.at(T(0, 2.95, 0)):
        k.lathe([(.0, .385), (.030, .384), (.090, .355), (.112, .330), (.112, .318), (.098, .315)], 'dark', 22, 45); k.lathe([(.090, .318)] + [(.088 + .010 * (i % 2), .31 - .012 * i) for i in range(17)] + [(.090, .108)], 'lens', 22, 25); k.lathe([(.100, .112), (.118, .108), (.118, .085), (.105, .080), (.098, .02), (.13, .010), (.13, .0)], 'dark', 22, 40); [k.rod((.118 * np.cos(a), .095, .118 * np.sin(a)), (.112 * np.cos(a), .325, .112 * np.sin(a)), .005, 'rusty', 6, .0005) for a in np.arange(6) / 6 * 6.283]; [k.rod((.045 * np.cos(a), .37, .045 * np.sin(a)), (.085 * np.cos(a), .47, .085 * np.sin(a)), .0025, 'rusty', 5, .0003) for a in np.arange(7) / 7 * 6.283]
    with k.at(R('y', np.pi / 4) @ T(0, 1.86, .315) @ R('x', -.17)): k.box((0, 0, 0), (.40, .42, .012), 'number', .002, 1)
    for a in np.sort(r.uniform(0, 6.283, 90)): L = r.uniform(.08, .32); x, z = .955 * np.cos(a), .955 * np.sin(a); k.grid([[V(x * (1.0 + .02 * j), -.02 - L * j / 3, z * (1 + .02 * j)) + V(-np.sin(a), 0, np.cos(a)) * q * .018 * (1 - .25 * j) + V(.03 * np.sin(j * 2 + a * 9), 0, .03 * np.cos(j * 2 + a * 7)) for q in (-1, 1)] for j in range(4)], 'weed', 60, flip=True); k.parts[-1]['stay'] = True
    RED = paint((.52, .060, .035), .62, (.34, .30, .27), rust=1., gloss=.42, fade=.5, dirt=1.1, metal=.2, streak=1.)
    def sea(m):
        def c(g): C, q, z = m[0](g); y = g.w[:, 1]; a = fbm(g.w * V(7, 14, 7), 4); C = mix(C, V(.060, .072, .030), clamp(step(.16, .02, y + .16 * (a - .5)) * (.6 + a * .8), 0, 1)); C = mix(C, V(.62, .60, .53), step(.60, .70, fbm(g.w * V(9, 3.2, 9) + 4, 4)) * step(.35, .85, g.n[:, 1]) * step(.3, .6, y) * .85); C = mix(C, V(.42, .40, .33), step(.66, .72, fbm(g.w * 26, 3)) * step(.10, .0, y)); return C, q, z
        return c, m[1]
    k.bake('buoy', 1024, dict(red=sea(RED), rusty=sea(iron((.13, .075, .050), 1.)), bronze=brass((.24, .20, .105), (.09, .16, .125), .25, .8), plate=sea(tin((.38, .38, .36), .6)), dark=paint((.05, .05, .05), .4), lens=flat((.55, .16, .05), .15, 0, .8), number=image((300, 315, lambda im, d: (d.rectangle((0, 0, 300, 315), fill=(204, 196, 170)), d.text((150, 158), '16', fill=(28, 26, 24), font=letters(230, True, 'Sans'), anchor='mm'))), .6, .9), weed=flat((.060, .075, .026), .6, 0, .3)), 40, .03, .7, floor=None)

def gull():
    """A gull on the glide, head at -z, 1.36 m across. First texture place: how light it is from 0 to 1, second: what it is (0 white, .25 grey back, .5 black tip, .75 yellow). The shader moves the wings by how far out they are."""
    VV, TT, UU = [], [], []
    def grid(P, U, flip=False):
        P = np.asarray(P, float); n, m = P.shape[:2]; o = len(VV); VV.extend(P.reshape(-1, 3)); UU.extend(np.asarray(U, float).reshape(-1, 2))
        for i in range(n - 1):
            for j in range(m - 1): a, b, c, d = o + i * m + j, o + (i + 1) * m + j, o + (i + 1) * m + j + 1, o + i * m + j + 1; TT.extend([(a, b, c), (a, c, d)] if not flip else [(a, c, b), (a, d, c)])
    body = [(-.285, .004, .004, -.012), (-.262, .011, .010, -.008), (-.245, .024, .025, .000), (-.215, .031, .033, .004), (-.180, .033, .034, .002), (-.120, .050, .048, -.004), (-.040, .060, .056, -.008), (.050, .052, .046, -.004), (.130, .034, .026, .004), (.190, .022, .012, .008)]
    grid([[V(rx * np.cos(a), oy + ry * np.sin(a), z) for a in np.linspace(0, 2 * np.pi, 13)] for z, rx, ry, oy in body], [[(.9, .75 if z < -.25 else (.25 if np.sin(a) > .35 and z > -.15 else 0)) for a in np.linspace(0, 2 * np.pi, 13)] for z, *_ in body], True)
    fan = np.linspace(-1, 1, 7); grid([[V(x * w, .008 - .010 * x * x, z + dz * (1 - .35 * x * x)) for x in fan] for z, w, dz in ((.150, .022, 0), (.235, .052, .01), (.300, .078, .022))], [[(.9, 0)] * 7, [(.95, 0)] * 7, [(.8, 0)] * 7]); n0 = len(VV)
    lead = np.array([(.035, -.105), (.12, -.135), (.22, -.170), (.33, -.178), (.44, -.128), (.55, -.050), (.63, .020), (.685, .078)]); trail = np.array([(.035, .070), (.12, .062), (.22, .030), (.33, .010), (.44, .032), (.55, .072), (.63, .092), (.685, .084)])
    for s in (-1, 1):
        for up in (1, -1):
            P, U = [], []
            for i, (l, t) in enumerate(zip(lead, trail)):
                q = np.array([0, .12, .35, .70, 1.]); x, y = l[0], .018 + .045 * np.sin(min(l[0] / .33, 1) * R90) - .05 * max(l[0] - .33, 0); th = .016 * (1 - l[0] / .75); z = l[1] + (t[1] - l[1]) * q; zig = .010 * (i % 2) * (q == 1); P.append([V(s * x, y + up * th * h - .012 * k_ ** 2 * (1 - x), zz + zg) for k_, zz, h, zg in zip(q, z, (0, 1, .8, .35, 0), zig)]); U.append([((.92 if k_ > .85 else .80), .5 if x > .56 else (.25 if up > 0 else .0)) for k_ in q])
            grid(P, U, (s > 0) != (up > 0))
    v, t, uv = np.array(VV), np.array(TT), np.array(UU); fn = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); n = np.zeros_like(v); [np.add.at(n, t[:, i], fn) for i in range(3)]; n /= np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None]; write('gull', [('mesh', v, t, n, np.tile([1., 0, 0, 1.], (len(v), 1)), uv)]); print('gull', len(t), 'tris')

TURN = np.radians(28); SUN = V(.2196, .4990, -.8385) @ R('y', TURN)[:3, :3]                                          # reef.gd turns the picture this far to your right, so here the sun is turned back
def shore():
    """The coast behind you with the lookout on it, seen from the boat and worked out ray by ray: art/shore.png, two rows of 55 degrees, from 1 degree under the horizon to 6.5 over it. The fourth channel is what is not sky."""
    from PIL import Image
    from embreex import rtcore_scene; from embreex.mesh_construction import TriangleMesh
    f32 = lambda a: np.ascontiguousarray(a, np.float32); n = 1500; az = np.radians(np.linspace(-62, 62, n)); high = 34 + 26 * fbm(np.c_[az * 2.6 + 3, 0 * az, 0 * az], 4) + 16 * np.exp(-((az - .23) / .11) ** 2) - 20 * np.exp(-((az + .42) / .07) ** 2) - 18 * np.exp(-((az - .72) / .06) ** 2); fade = step(np.radians(61), np.radians(44), np.abs(az)); high = np.maximum(high * fade, .5); far = 760 + 260 * (fbm(np.c_[az * 3.1 + 9, 0 * az, 0 * az + 4], 3) - .4) * 2 - 90 * np.exp(-((az - .23) / .13) ** 2) + 500 * (1 - fade)
    v = np.concatenate([np.linspace(0, 1, 46), 1 + np.linspace(.06, 1, 26) ** 1.7 * 6]); P = []
    for t in v:
        if t <= 1: h = high * t - 2; back = 16 * t ** .8 + 7 * np.exp(-t * 9) * -2.5
        else: h = high * (1 + .10 * np.log1p((t - 1) * 3)) + 9 * (fbm(np.c_[az * 9, 0 * az + t * .8, 0 * az], 4) - .45) * min((t - 1) * 1.2, 1) - 2; back = 16 + 60 * (t - 1)
        R_ = far + back; w = 1 if t <= 1 else max(0, 1 - (t - 1) * 4); q = V(0, 0, 0) + np.c_[az * 800, h, 0 * az]; warp = q + 9 * np.c_[fbm(q * .05 + 3, 3) - .5, .6 * (fbm(q * .05 + 9, 3) - .5), 0 * az]                                                                  # q: metres along the coast and up it
        gully = np.abs(fbm(warp * V(.020, .006, 1), 3) - .48) * 2; butt = fbm(warp * V(.011, .005, 1) + 5, 3) - .45; block = fbm(warp * V(.085, .060, 1) + 2, 3) - .45; fine = fbm(warp * V(.30, .26, 1) + 8, 3) - .45; bed = q[:, 1] * .9 + q[:, 0] * .045 + 5 * (fbm(q * V(.015, .03, 1), 3) - .5); ledge = noise(np.c_[bed * .62, q[:, 0] * .010, 0 * az]) - .5
        d = (30 * butt - 26 * step(.22, .0, gully) + 9 * block + 3.4 * fine + 2.6 * ledge) * w * min(1, .35 + t * 2 if t <= 1 else 1); P.append(np.c_[np.sin(az) * (R_ + d), h + (2.4 * (fbm(q * .06 + 4, 3) - .5) + (-7 * step(.20, .0, gully) + 1.5 * block) * fade) * step(.6, 1., min(t, 1)) * max(0, 1 - max(t - 1, 0) * 1.5), np.cos(az) * (R_ + d)])
    P = np.array(P); a, b = P.shape[:2]; ix = np.arange(a * b).reshape(a, b); Q = lambda i, j: ix[i, j].ravel(); s0, s1 = slice(None, -1), slice(1, None); T_ = np.concatenate([np.stack([Q(s0, s0), Q(s0, s1), Q(s1, s1)], 1), np.stack([Q(s0, s0), Q(s1, s1), Q(s1, s0)], 1)]); tri = P.reshape(-1, 3)[T_]; kind = np.zeros(len(tri), int)
    k = Kit(); g0 = np.argmin(np.abs(az - .23)); base = P[46 + 5, g0]; top_ = P[46:46 + 9, g0 - 10:g0 + 10, 1].max()
    with k.at(T(base[0], top_ - 2.2, base[2]) @ R('y', .23)):                                                             # the lookout: a white box with a room of glass on it, a mast, a wall, a flag
        k.box((0, 2.2, 0), (9, 4.4, 6), 'white', .05); k.box((0, 4.5, 0), (9.6, .35, 6.6), 'grey', .05); k.box((-1.6, 5.9, 0), (5.2, 2.6, 4.8), 'white', .05); k.box((-1.6, 6.2, -.05), (5.3, 1.3, 4.95), 'glass', .02); [k.box((-1.6 + x, 6.2, -2.5), (.18, 1.4, .10), 'white', .02) for x in (-2.6, -1.3, 0, 1.3, 2.6)]; k.box((-1.6, 7.35, 0), (6.0, .3, 5.6), 'grey', .05); [k.box((x, 2.4, -3.0), (1.1, 1.3, .1), 'glass', .02) for x in (-3, -1, 1.2)]; k.box((3.4, 1.2, -3.0), (1.1, 2.2, .1), 'red', .02)
        k.rod((3.2, 4, 0), (3.2, 15, 0), .10, 'white', 8); k.rod((1.4, 11.5, 0), (5.0, 11.5, 0), .06, 'white', 6); k.box((4.3, 13.9, 0), (2.1, 1.2, .05), 'red', .01); k.rod((-3.4, 7.4, 1), (-3.4, 10.4, 1), .07, 'grey', 6); k.box((-3.4, 10.4, 1), (2.2, .25, .3), 'grey', .03); [k.box((x, .4, -7), (.25, 1.6, .25), 'white', .03) for x in np.arange(-11, 11, 2.7)]; k.rod((-11, .9, -7), (11, .9, -7), .07, 'white', 6); k.box((0, -4.6, 0), (15, 8.6, 13), 'stone', .4)
    r = np.random.RandomState(7)
    for i in range(26):
        c = r.choice((-.62, -.30, .02, .46, .60)) + r.uniform(-.05, .05); j = int(np.argmin(np.abs(az - c))); q = P[46 + r.randint(6, 16), j]; w, h = r.uniform(6, 11), r.uniform(3, 4.5)
        with k.at(T(q[0], q[1], q[2]) @ R('y', c + r.uniform(-.6, .6))): k.box((0, h / 2, 0), (w, h + 1, 6), 'white' if r.rand() < .7 else 'stone', .05); k.loft([[V(-w / 2 - .3, h, -3.4), V(w / 2 + .3, h, -3.4), V(w / 2 + .3, h, 3.4), V(-w / 2 - .3, h, 3.4)], [V(-w / 2, h + 2.4, -.1), V(w / 2, h + 2.4, -.1), V(w / 2, h + 2.4, .1), V(-w / 2, h + 2.4, .1)]], 'grey', (True, True), 20); [k.box((x, h * .55, -3.02), (.9, 1.1, .1), 'glass', .01) for x in np.linspace(-w / 3, w / 3, 3)]
    names = ['white', 'grey', 'glass', 'red', 'stone']; tone = dict(white=(.80, .79, .74), grey=(.24, .24, .25), glass=(.05, .07, .08), red=(.46, .06, .04), stone=(.42, .39, .33)); tri = np.concatenate([tri, *(p['v'][p['t']] for p in k.parts)]); kind = np.concatenate([kind, *(np.full(len(p['t']), 1 + names.index(p['mat'])) for p in k.parts)]); nn = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]); nn /= np.maximum(np.linalg.norm(nn, axis=1), 1e-9)[:, None]
    sc = rtcore_scene.EmbreeScene(); TriangleMesh(sc, tri.astype(np.float32)); W, H, ss = 4096, 256, 2; A = np.radians((np.arange(W * ss) + .5) / (W * ss) * 110 - 55); E_ = np.radians(6.5 - (np.arange(H * ss) + .5) / (H * ss) * 7.5); im = np.zeros((H, W, 4)); g = np.random.RandomState(2)
    for y0 in range(0, H, 16):
        AA, EE = np.meshgrid(A, E_[y0 * ss:(y0 + 16) * ss]); D = np.stack([np.sin(AA) * np.cos(EE), np.sin(EE), np.cos(AA) * np.cos(EE)], -1).reshape(-1, 3); O = np.tile(V(0, 2., 0), (len(D), 1)); h = sc.run(f32(O), f32(D), output=True); m = h['primID'] >= 0; out = np.zeros((len(D), 4)); out[:, :3] = (.40, .42, .36)
        if m.any():
            id_ = h['primID'][m]; p = O[m] + D[m] * h['tfar'][m, None]; N = nn[id_]; N = np.where((N * D[m]).sum(1, keepdims=True) > 0, -N, N); lit = np.asarray(sc.run(f32(p + N * .05), f32(np.tile(SUN, (len(p), 1))), query='OCCLUDED')); lit = ~(lit >= 0) if lit.dtype.kind == 'i' else ~lit.astype(bool); ao = 0
            for _ in range(16): d = g.normal(size=p.shape); d /= np.linalg.norm(d, axis=1)[:, None]; d = d + N; d /= np.maximum(np.linalg.norm(d, axis=1), 1e-6)[:, None]; o_ = np.asarray(sc.run(f32(p + N * .05), f32(d), dists=np.full(len(p), 25., np.float32), query='DISTANCE')); ao = ao + np.minimum(o_, 25) / 25 / 10
            y = p[:, 1]; f = fbm(p * .11, 4); f2 = fbm(p * .55, 3); arc = np.arctan2(p[:, 0], p[:, 2]) * 800; bed = y * .9 + arc * .045 + 5 * (fbm(np.c_[arc, y, 0 * y] * V(.015, .03, 1), 3) - .5); lay_ = noise(np.c_[bed * .62, arc * .010, 0 * y]) * .7 + .3 * noise(np.c_[bed * 2.4, arc * .03, 0 * y + 3]); C = mix(V(.375, .335, .265), V(.205, .175, .150), clamp(lay_ * .8 + (f - .45) * 1.6, 0, 1)); C = mix(C, V(.42, .27, .15), step(.55, .75, fbm(p * .035 + 7, 3)) * .5); C = mix(C, V(.070, .070, .058), step(7, 1.5, y + 5 * (f - .5)))
            brow = P[45][np.clip(np.searchsorted(az, arc / 800), 0, n - 1), 1]; grass = np.maximum(step(-2.5, 1.0, y - brow + 7 * (f - .5)) * step(.10, .30, N[:, 1] + .3 * (f2 - .5)), step(.50, .70, N[:, 1] + .5 * (f - .5)) * step(.44, .58, fbm(p * .05 + 2, 3)) * step(6, 14, y)); C = mix(C, mix(V(.150, .180, .066), V(.270, .240, .110), clamp(f2 * 1.5 - .25 + .5 * (f - .5), 0, 1)), grass); C = mix(C, V(.055, .075, .035), grass * step(.52, .60, fbm(p * .06 + 4, 4)) * .85); C = mix(C, V(.75, .78, .78), step(1.7, .4, y + 2.6 * (f2 - .5) + 3.4 * (f - .5)) * .85)
            K_ = kind[id_]; C = np.where(K_[:, None] > 0, np.array([V(0, 0, 0)] + [V(*tone[q]) for q in names])[K_], C); C = C * (.80 + .4 * f2 * (K_ == 0))[:, None]; c = C * (np.clip((N * SUN).sum(1), 0, 1) * lit)[:, None] * V(1.25, 1.16, 1.0) + C * (ao * (.55 + .45 * N[:, 1]))[:, None] * V(.40, .47, .56); hz = 1 - np.exp(-np.maximum(h['tfar'][m] - 500, 0) / 1300); out[m, :3] = mix(c, V(.46, .60, .69), hz); out[m, 3] = 1
        o = out.reshape(16, ss, W, ss, 4); al = o[..., 3].mean((1, 3)); im[y0:y0 + 16, :, :3] = (o[..., :3] * o[..., 3:]).sum((1, 3)) / np.maximum(o[..., 3:].sum((1, 3)), 1e-6) + (al == 0)[..., None] * .35; im[y0:y0 + 16, :, 3] = al
    e = distance_transform_edt(im[..., 3] == 0, return_distances=False, return_indices=True); im[..., :3] = im[..., :3][e[0], e[1]]; im[..., :3] = clamp(im[..., :3], 0, 1) ** (1 / 2.2); im = np.concatenate([im[:, :W // 2], im[:, W // 2:]]); Image.fromarray(np.round(clamp(im, 0, 1) * 255).astype(np.uint8), 'RGBA').save(os.path.join(OUT, 'shore.png'), optimize=True); print('shore', im.shape, len(tri))

def anchor():
    """The fisherman's anchor on the end of your line: its ring at the origin, hanging down."""
    k = Kit(); w = lambda t: .0115 + .0075 * t
    k.loft([[V(sx * w(t), -.045 - .505 * t, sz * w(t) * .72) for sx, sz in ((-1, -.55), (-.55, -1), (.55, -1), (1, -.55), (1, .55), (.55, 1), (-.55, 1), (-1, .55))] for t in np.linspace(0, 1, 5)], 'iron', (True, True), 40)
    k.tube([V(.031 * np.sin(a), .004 - .031 * np.cos(a), 0) for a in np.arange(18) / 18 * 6.283], .0058, 'iron', 8, closed=True); k.rod((-.016, -.030, 0), (.016, -.030, 0), .0065, 'iron', 10); [k.box((s * .012, -.036, 0), (.007, .032, .022), 'iron', .003, 1) for s in (-1, 1)]
    k.tube(curve([V(0, -.115, z) for z in (-.235, -.12, 0, .12)] + [V(0, -.112, .200), V(.012, -.098, .232), V(.045, -.088, .240)], 3), np.r_[np.linspace(.0075, .0095, 7), np.linspace(.0095, .0070, 12)], 'iron', 9)                   # the stock, one end bent so that it can be folded away
    for c in ((0, -.115, -.240), (.050, -.088, .240)):
        with k.at(T(*c)): k.lathe([(.0001, .0165), (.0095, .0135), (.0155, .0060), (.0165, .0), (.0155, -.0060), (.0095, -.0135), (.0001, -.0165)], 'iron', 12, 80)
    k.rod((0, -.115, -.030), (0, -.115, .030), .0165, 'iron', 12, .003); k.box((0, -.115, .040), (.036, .006, .004), 'iron', .001, 0)
    for s in (-1, 1):
        A = np.linspace(0, 1.12, 9); C = lambda a, q=0.: V(s * np.sin(a) * (.245 + q), -.315 - np.cos(a) * (.245 + q), 0); R_ = [.021 - .0125 * a / 1.12 for a in A]; k.tube([C(a) for a in A], R_, 'iron', 9, flat=.72)
        b = C(.93, -.010); f = C(1.12) - C(.72); f /= np.linalg.norm(f); up = np.cross(f, V(0, 0, 1)) * s; m = np.eye(4); m[:3, 0], m[:3, 1], m[:3, 2], m[:3, 3] = V(0, 0, 1), f, np.cross(V(0, 0, 1), f), b
        with k.at(m): k.prism([(0, .088), (.018, .060), (.052, -.010), (.047, -.036), (.020, -.047), (-.020, -.047), (-.047, -.036), (-.052, -.010), (-.018, .060)], .0085, 'iron', .003, 35); k.bolt((0, -.012, .004), (0, 0, 1), .007, 'iron'); k.bolt((0, -.012, -.004), (0, 0, -1), .007, 'iron')
    k.lathe([(.0001, -.538), (.020, -.542), (.026, -.560), (.020, -.578), (.0001, -.584)], 'iron', 12, 60)
    for i in range(5): k.tube([V(.0105 * np.cos(a), .036 + .0085 * i + .002 * np.sin(a), .0105 * np.sin(a)) for a in np.arange(12) / 12 * 6.283], .0046, 'rope', 6, closed=True)
    k.tube(curve([V(0, .080, 0), V(.016, .050, 0), V(.024, .010, .002), V(0, -.016, .003), V(-.024, .010, .002), V(-.016, .050, 0), V(0, .080, 0)], 4), .0052, 'rope', 7)
    k.bake('sea_anchor', 512, dict(iron=paint((.165, .17, .165), .75, (.10, .085, .075), 1.1, .6, 0, 1.2, .5, 1.), rope=laid((.44, .35, .21))), 40, .006, .10)


if __name__ == '__main__':
    for q in sys.argv[1:2] or ['boat', 'outside', 'buoy', 'gull', 'shore', 'anchor', 'torch']: globals()[q]()
