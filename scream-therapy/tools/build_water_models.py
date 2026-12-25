#!/usr/bin/env python3
"""Sculpts everything in "Slack Water": your legs, the squid's arms, the wreck and the trench itself.

Usage: python3 tools/build_water_models.py [thigh shin torso boat anchor arm trench wreck]
"""
import os, sys
import numpy as np
from scipy.ndimage import gaussian_filter
import sculpt
from sculpt import *

def mix(a, b, w): return a * (1 - w[:, None]) + np.asarray(b) * w[:, None]
def step(a, b, x): t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def ridge(p, w): return np.exp(-((noise(p) - .5) / w) ** 2)

# ---------------------------------------------------------------- your legs, in oilskin trousers and rubber boots
def folds(p, f, a): return a * (np.abs(noise(p * f) - .5) * 2 - .5)
def thigh_sdf(p):
    d = capsule(p, (0, 0, .06), (0, -.004, -.40), .094, .070)
    d = smin(d, ellipsoid(p, (0, .006, -.42), (.068, .066, .072)), .03)
    k = np.exp(-((p[..., 2] + .36) / .10) ** 2)
    return d + folds(p, V(16, 16, 30), .0045) * (.35 + 1.4 * k) + folds(p + 3, V(9, 9, 13), .006)
def shin_sdf(p):
    leg = capsule(p, (0, .01, .0), (0, -.24, .010), .072, .066) + folds(p + 7, V(14, 30, 14), .006) + folds(p, V(8, 12, 8), .006)
    leg = smax(leg, -(p[..., 1] + .275), .012)
    cuff = np.abs(length((p - V(0, -.262, .010))[..., [0, 2]]) - .071) - .005; cuff = smax(cuff, np.abs(p[..., 1] + .258) - .016, .004)
    shaft = capsule(p, (0, -.22, .010), (0, -.40, .016), .060, .054) + folds(p + 5, V(10, 30, 10), .006) * np.exp(-((p[..., 1] + .36) / .05) ** 2)
    foot = smin(capsule(p, (0, -.415, .018), (0, -.425, -.070), .050, .046), ellipsoid(p, (0, -.428, -.130), (.050, .040, .070)), .03)
    boot = smin(shaft, foot, .035)
    sole = smax(np.minimum(ellipsoid(p, (0, -.468, -.110), (.056, .060, .100)), ellipsoid(p, (0, -.468, .015), (.050, .060, .062))), np.abs(p[..., 1] + .468) - .011, .004)
    sole = np.minimum(sole, smax(np.abs(p[..., 0]) - .040, np.maximum(np.abs(p[..., 2] + .045) - .05, np.abs(p[..., 1] + .466) - .008), .004))
    return np.minimum(np.minimum(leg, cuff), smin(boot, sole, .006))
def cloth_paint(p, n, ao, cav, boot):
    oil = np.tile([.640, .470, .120], (len(p), 1)) * (.80 + .35 * fbm(p * 22, 3))[:, None]
    oil = mix(oil, [.36, .30, .17], step(.42, .70, fbm(p * 11 + 4, 4)) * .55); oil = mix(oil, [.80, .66, .30], clamp((cav - 1.02) * 5, 0, 1) * .5)
    rub = np.tile([.080, .100, .085], (len(p), 1)) * (.75 + .6 * fbm(p * 30, 3))[:, None]; rub = mix(rub, [.26, .25, .21], step(.48, .72, fbm(p * 16 + 9, 4)) * .5)
    c = mix(oil, rub, boot.astype(float)); return c * (.35 + .65 * ao)[:, None], np.where(boot, .42, .48) + .12 * noise(p * 60)
def thigh():
    v, t = mesh_region(thigh_sdf, (-.12, -.12, -.52), (.12, .12, .18), .006, 2600); t, n = orient(thigh_sdf, v, t)
    bake('thigh', [(0, thigh_sdf, v, t, n)], 512, lambda p, n, ao, cav, sh: cloth_paint(p, n, ao, cav, np.zeros(len(p), bool)), lambda p, k: (noise(p * 700) - .5) * .0004, ao_scale=1.6, detail=2.5)
def shin():
    v, t = mesh_region(shin_sdf, (-.10, -.50, -.23), (.10, .10, .11), .0045, 4200); t, n = orient(shin_sdf, v, t)
    bake('shin', [(0, shin_sdf, v, t, n)], 1024, lambda p, n, ao, cav, sh: cloth_paint(p, n, ao, cav, (p[:, 1] < -.281) | ((p[:, 1] < -.24) & (length(p[:, [0, 2]] - V(0, .010)) < .0635))), lambda p, k: (noise(p * 700) - .5) * .0004, ao_scale=1.2, detail=2)

# ---------------------------------------------------------------- one arm of the squid. The squid and the whale are in build_whale_models.py
def arm():
    """One arm, 2.6 m, along +z, suckers on the underside. The game bends it."""
    L, N, S = 2.6, 46, 14; V_, T_, U_ = [], [], []
    def rad(s): return .088 * (1 - s) ** .85 + .006
    for i in range(N + 1):
        s = i / N; r = rad(s)
        for j in range(S + 1):
            a = j / S * 2 * np.pi; V_.append((r * np.sin(a), r * np.cos(a) * (1.0 if np.cos(a) > 0 else .72), s * L)); U_.append((j / S * .5, s * 6))
    for i in range(N):
        for j in range(S): a = i * (S + 1) + j; b = a + S + 1; T_ += [(a, b, a + 1), (a + 1, b, b + 1)]
    k = 0; s = .04
    while s < .97:
        r = rad(s); w = r * .50; cx = (1 if k % 2 else -1) * r * .52; o = len(V_); M = 12
        prof = ((.62, .0), (1.0, .55), (.86, .80), (.60, .62), (.42, .30))
        for (q, h) in prof:
            for j in range(M): a = j / M * 2 * np.pi; V_.append((cx + w * q * np.cos(a), -r * .60 - w * h, s * L + w * q * np.sin(a))); U_.append((.55 + .40 * h * (1 if q > .7 else .6), a / 6.283))
        V_.append((cx, -r * .60 - w * .22, s * L)); U_.append((.52, 0))
        for a in range(len(prof) - 1):
            for j in range(M): x, y = o + a * M + j, o + a * M + (j + 1) % M; T_ += [(x, x + M, y), (y, x + M, y + M)]
        for j in range(M): T_.append((o + 4 * M + j, o + 5 * M, o + 4 * M + (j + 1) % M))
        s += .0125 + .030 * (1 - s) ** .9 * .75; k += 1
    save_poly('arm', V_, T_, U_)

# ---------------------------------------------------------------- plain polygon models: the texture coordinate carries (shade, kind) instead
def save_poly(name, v, t, uv, flat=False):
    v, t, uv = np.asarray(v, float), np.asarray(t, int), np.asarray(uv, float)
    if flat: v, uv, t = v[t].reshape(-1, 3), uv[t].reshape(-1, 2), np.arange(t.size).reshape(-1, 3)
    fn = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); n = np.zeros_like(v)
    for k in range(3): np.add.at(n, t[:, k], fn)
    n /= np.maximum(length(n)[:, None], 1e-12); tg = np.tile([1., 0, 0, 1.], (len(v), 1))
    write_glb(name, v, t, n, tg, uv); print(f'{name}: {len(v)} verts, {len(t)} tris')

def rock(p, big=1.):
    """Displacement of the cliff, metres: buttresses, ledges, blocks."""
    d = 9.0 * (fbm(p * V(.022, .012, .022) + 3, 3) - .45) * 2 + 3.2 * (fbm(p * V(.085, .050, .085) + 7, 3) - .45) * 2
    y = p[..., 1] + 5 * (fbm(p * .05 + 5, 2) - .4) * 2; led = (y / 11.0) % 1.0; d = d + 2.6 * (1 - step(.0, .75, led)) * step(.0, .05, led) * (.4 + 1.2 * noise(p * .06 + 9))
    return d + 1.15 * (fbm(p * .30 + 1, 3) - .45) * 2 * big
def shade(v, t, far=(1.6, 13.), rays=40):
    """How open each corner of a mesh is: to what is right beside it, and to what is all round it."""
    from embreex import rtcore_scene; from embreex.mesh_construction import TriangleMesh
    f32 = lambda a: np.ascontiguousarray(a, np.float32); sc = rtcore_scene.EmbreeScene(); TriangleMesh(sc, v[t].astype(np.float32)); fn = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); n = np.zeros_like(v); [np.add.at(n, t[:, k], fn) for k in range(3)]; n /= np.maximum(length(n)[:, None], 1e-12); r = np.random.RandomState(4); o = np.zeros((2, len(v)))
    for _ in range(rays):
        d = r.normal(size=v.shape); d /= length(d)[:, None]; d += n * 1.02; d /= np.maximum(length(d), 1e-6)[:, None]; h = np.asarray(sc.run(f32(v + n * .06), f32(d), dists=np.full(len(v), far[1], np.float32), query='DISTANCE'))
        for k in (0, 1): o[k] += np.minimum(h, far[k]) / far[k] / rays
    return clamp(1.35 * (.55 + .45 * o[0]) * (.10 + .90 * o[1] ** 1.3), .10, 1.1)
def trench():
    """The near wall: a notch bitten out of the edge of the shelf, with you hanging in the mouth of it. x along the edge, y up, -z out over the trench."""
    s = np.linspace(-1, 1, 171); x = np.sign(s) * (np.abs(s) * 34 + np.abs(s) ** 3.4 * 300)
    top = np.linspace(0, 1, 26) ** 1.7; up = -20 - .5 * (1 - top) * 0
    down = np.concatenate([np.full(76, 1.25), np.full(4, .5), np.full(30, .1), np.full(6, .5), np.full(29, 1.25), np.linspace(1.3, 9, 46)]); ys = np.concatenate([np.full(25, 0.), -np.cumsum(down)]); shelf = np.concatenate([(1 - np.linspace(0, 1, 26)[:-1]) ** 1.6 * 120, np.zeros(len(down))])      # closest together where the ledge is
    X, Y = np.meshgrid(x, ys, indexing='ij'); H = np.broadcast_to(shelf, X.shape).copy()
    wall = 3.5 + 15.5 * np.exp(-(X / 27) ** 2) - 4 * np.exp(-((np.abs(X) - 46) / 16) ** 2)                       # behind you, and coming round on both sides
    wall = wall + 70 * step(-172, -215, Y) ** 1.3                                                              # deep down it falls away from under itself
    P = np.stack([X, Y, wall], -1); d = rock(P); edge = step(0, -9, Y)
    Z = wall - d * (.25 + .75 * edge) + H; YY = Y - 20 + (1 - edge) * (1.6 * (fbm(np.stack([X, H, Y], -1) * .09, 3) - .45) * 2 + np.maximum(0, 0)) - H * .02
    YY = YY - 1.6 * step(1.5, 0, H) * step(-3, 0, Y)
    # a ledge on the right, a hundred metres down, for the wreck to lie on
    on = step(4, 16, X) * step(98, 80, X);
    yr = YY + 119; prof = step(1.0, -1.0, yr) * step(-34, -4, yr); Z = Z - on * prof * (19 + 2.5 * (fbm(P * .12 + 8, 3) - .45) * 2)
    rough = lambda P: .75 * np.maximum(fbm(P * V(.55, .2, .55) + 6, 3) - .46, 0) * 2 + .30 * (fbm(P * 1.6 + 2, 2) - .5) + .18 * (fbm(P * 3.7 + 8, 2) - .5)
    P = np.stack([X, YY, Z], -1); YY = YY + on * step(1.4, .6, np.abs(yr + .1)) * rough(P) * 1.3; Z = Z - .55 * (fbm(P * .9 + 4, 3) - .5) * edge; YY = YY + (1 - edge) * step(14, 0, H) * .8 * (fbm(P * .5 + 1, 3) - .5)                                            # stones and dirt on the ledge, and a rougher edge
    nx, ny = X.shape; v = np.stack([X, YY, Z], -1).reshape(-1, 3); i = np.arange(nx * ny).reshape(nx, ny)
    a, b, c, e = i[:-1, :-1].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(), i[:-1, 1:].ravel(); t = np.concatenate([np.stack([a, b, e], -1), np.stack([b, c, e], -1)])
    fn = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); t = t if fn[:, 2].mean() < 0 else t[:, ::-1]; save_poly('trench', v, t, np.stack([shade(v, t), np.zeros(len(v))], -1))
    # the far side, a hundred and seventy metres off
    x = np.linspace(-420, 420, 90); y = np.concatenate([[0.], -np.cumsum(np.linspace(4, 14, 40))]); X, Y = np.meshgrid(x, y, indexing='ij'); P = np.stack([X, Y, np.full_like(X, 400.)], -1)
    Z = -175 + rock(P, .3) * 1.9 + 26 * (fbm(P * V(.008, .004, 1) + 2, 3) - .45) * 2 - 60 * step(0, 1, (Y + 0) * 0); Z[:, 0] = -320; nx, ny = X.shape
    v = np.stack([X, Y - 26 + 14 * (fbm(P * V(.012, 0, 0) + 4, 3) - .45) * 2 * step(-60, 0, Y), Z], -1).reshape(-1, 3); uv = np.stack([np.full(nx * ny, .8), np.zeros(nx * ny)], -1); i = np.arange(nx * ny).reshape(nx, ny)
    a, b, c, e = i[:-1, :-1].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(), i[:-1, 1:].ravel(); t = np.concatenate([np.stack([a, b, e], -1), np.stack([b, c, e], -1)]); fn = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); t = t if fn[:, 2].mean() > 0 else t[:, ::-1]
    save_poly('trench_far', v, t, uv)

def boat():
    """A 3.7 m rowing boat. Waterline at y = 0, bow at -z. Two files: painted boards and bare wood."""
    N, J = 28, 6; us = np.linspace(0, 1, N + 1)
    w = lambda u: .70 * (1 - .28 * np.clip((.42 - u) / .42, 0, 1) ** 2) * (1 - np.clip((u - .42) / .58, 0, 1) ** 2.6) + .012
    top = lambda u: .40 + .24 * u ** 2.5 + .07 * (1 - u) ** 3; bot = lambda u: -.16 + .50 * np.clip((u - .78) / .22, 0, 1) ** 2
    def at(u, a, out=0.):
        th = a * np.pi / 2; x = (w(u) + out) * np.sin(th) ** .8; return V(x, bot(u) - out * np.cos(th) + (top(u) - bot(u)) * (1 - np.cos(th)), 1.75 - 3.7 * u - .16 * np.clip((u - .8) / .2, 0, 1) * a + .06 * np.clip(.1 - u, 0, .1) * 10 * a)
    VV, TT, UU = [], [], []
    def quad(q, uv):
        o = len(VV); VV.extend(q); UU.extend(uv); TT.extend([(o, o + 1, o + 2), (o, o + 2, o + 3)])
    def grid(P, U, flip):
        P = np.asarray(P); n, m = P.shape[:2]; o = len(VV); VV.extend(P.reshape(-1, 3)); UU.extend(np.asarray(U).reshape(-1, 2))
        for i in range(n - 1):
            for j in range(m - 1): a, b, c, d = o + i * m + j, o + (i + 1) * m + j, o + (i + 1) * m + j + 1, o + i * m + j + 1; TT.extend([(a, b, c), (a, c, d)] if not flip else [(a, c, b), (a, d, c)])
    for sx in (1, -1):
        for out in (0., -.020):
            for j in range(J):
                k = (j * 3 + (2 if sx > 0 else 5) + (1 if out else 0)) % 8; lap = .010 if not out else 0.
                P = [[at(u, (j + (0 if q == 0 else 1)) / J, out + (lap if q == 0 and j else 0)) * V(sx, 1, 1) for q in (0, 1)] for u in us]; U = [[((k + (.06 if q == 0 else .94)) / 8, u * 3.1 + .37 * k) for q in (0, 1)] for u in us]
                grid(P, U, (sx > 0) == (out == 0.))
    for z, out, fl in ((0., .0, False), (-.022, -.02, True)):                                        # transom
        for j in range(J):
            a, b = at(0, j / J, out), at(0, (j + 1) / J, out); q = [(-a[0], a[1], a[2] + z), (a[0], a[1], a[2] + z), (b[0], b[1], b[2] + z), (-b[0], b[1], b[2] + z)]; uv = [((q[i][1] + .2) * 1.2 % 1, q[i][0]) for i in range(4)]; quad(q if not fl else q[::-1], uv if not fl else uv[::-1])
    save_poly('boat_hull', VV, TT, UU); VV.clear(); TT.clear(); UU.clear()
    def sweep(path, side, up, board):
        """A square section bent along a path. side and up: half sizes along the given directions at each point."""
        P = [p for p, _, _ in path]; L = np.concatenate([[0], np.cumsum(length(np.diff(np.array(P), axis=0)))])
        for e in range(4):
            g, uv = [], []
            for i, (p, s, t) in enumerate(path):
                c = [-1, 1, 1, -1]; d = [-1, -1, 1, 1]; g.append([p + s * side * c[e] + t * up * d[e], p + s * side * c[(e + 1) % 4] + t * up * d[(e + 1) % 4]]); uv.append([((board + .2) / 8, L[i] / 1.2), ((board + .55) / 8, L[i] / 1.2)])
            grid(g, uv, False); 
        for i, r in ((0, 1), (-1, -1)): p, s, t = path[i]; q = [p - s * side - t * up, p + s * side - t * up, p + s * side + t * up, p - s * side + t * up]; quad(q[::r], [((board + .3) / 8, .1)] * 4)
    for sx in (1, -1):
        path = []
        for u in us: a, b = at(u, 1), at(min(u + .01, 1), 1); f = (b - a) if u < 1 else a - at(u - .01, 1); f = f / np.linalg.norm(f); s = np.cross(V(0, 1, 0), f); s /= np.linalg.norm(s); path.append(((a + V(-.010, .008, 0)) * V(sx, 1, 1), s * V(-1 if sx < 0 else 1, 1, 1), V(0, 1, 0)))
        sweep(path if sx > 0 else path, .030, .017, 3 if sx > 0 else 6)
        for u in np.linspace(.10, .86, 9):                                                             # ribs
            path = [];
            for a in np.linspace(.12, .97, 12): p = at(u, a, -.028); q = at(u, a + .01, -.028); f = q - p; f /= np.linalg.norm(f); path.append((p * V(sx, 1, 1), V(0, 0, 1) * sx, np.cross(V(0, 0, 1), f) * V(sx, 1, 1)))
            sweep(path, .014, .010, int(u * 40) % 8)
    path = [(V(0, bot(u) - .022, 1.75 - 3.7 * u), V(1, 0, 0), V(0, 1, 0)) for u in us]; sweep(path, .018, .026, 1)
    path = [(at(1, a) * V(0, 1, 1) + V(0, 0, -.014), V(1, 0, 0), V(0, 0, 1)) for a in np.linspace(0, 1.06, 9)]; sweep(path, .022, .026, 2)
    save_poly('boat_wood', VV, TT, UU)

def anchor():
    """A small fisherman's anchor, ring at the origin, hanging down."""
    VV, TT, UU = [], [], []
    def tube(pts, rs, n=9):
        pts = np.asarray(pts, float); o = len(VV); L = np.concatenate([[0], np.cumsum(length(np.diff(pts, axis=0)))])
        for i, p in enumerate(pts):
            d = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]; d = d / np.linalg.norm(d) if np.linalg.norm(d) > 1e-6 else (V(0, 1, 0) if abs(pts[0][1] - pts[-1][1]) > .1 else V(0, 0, 1)); u = np.cross(d, V(0, 0, 1) if abs(d[2]) < .9 else V(1, 0, 0)); u /= np.linalg.norm(u); w = np.cross(d, u)
            for k in range(n + 1): a = k / n * 2 * np.pi; VV.append(p + (u * np.cos(a) + w * np.sin(a)) * rs[i]); UU.append((k / n * .12, L[i] * 1.2))
        for i in range(len(pts) - 1):
            for k in range(n): a = o + i * (n + 1) + k; b = a + n + 1; TT.extend([(a, a + 1, b), (a + 1, b + 1, b)])
    tube([(0, 0, 0), (0, 0, 0), (0, -.30, 0), (0, -.56, 0), (0, -.56, 0)], [0, .014, .016, .020, 0]); a = np.linspace(-1.05, 1.05, 13); tube([(np.sin(x) * .24, -.33 - np.cos(x) * .24, 0) for x in a], [.004] + [.012 + .007 * np.cos(x) for x in a[1:-1]] + [.004]); tube([(0, -.07, -.24), (0, -.07, -.23), (0, -.07, .23), (0, -.07, .24)], [0, .011, .011, 0])
    t = np.linspace(0, 2 * np.pi, 15); tube([(np.sin(x) * .030, .028 - np.cos(x) * .030, 0) for x in t], [.006] * 15, 7)
    for s in (1, -1):
        c = V(s * .205, -.435, 0); q = [c + V(s * .055, .085, 0), c + V(-s * .02, -.01, .062), c + V(-s * .02, -.01, -.062)]; f = np.cross(q[1] - q[0], q[2] - q[0]); f = f / np.linalg.norm(f) * .006
        o = len(VV); VV.extend([p + f for p in q] + [p - f for p in q]); UU.extend([(.02, .1), (.1, .2), (.0, .3)] * 2); TT.extend([(o, o + 1, o + 2), (o + 3, o + 5, o + 4)] + [x for i in range(3) for x in ((o + i, o + 3 + i, o + (i + 1) % 3), (o + (i + 1) % 3, o + 3 + i, o + 3 + (i + 1) % 3))])
    save_poly('anchor', VV, TT, UU)

def torso_sdf(p):
    d = smin(ellipsoid(p, (0, -.42, .02), (.185, .17, .118)), ellipsoid(p, (0, -.62, .0), (.165, .19, .120)), .06); d = smin(d, ellipsoid(p, (0, -.79, .0), (.180, .105, .128)), .05)
    q = p.copy(); q[..., 0] = np.abs(q[..., 0]); d = smin(d, capsule(q, (.10, -.275, .035), (.185, -.33, .035), .062, .070), .05); d = smin(d, capsule(p, (0, -.30, .045), (0, -.215, .035), .070, .064), .03)
    d = smax(d, -capsule(p, (0, -.10, .02), (0, -.245, .035), .056), .012)
    d = d + folds(p + 2, V(9, 22, 9), .010) * .8
    bib = (np.abs(p[..., 0]) < .125 + .25 * np.maximum(-.50 - p[..., 1], 0)) & (p[..., 2] < 0); edge = np.maximum(np.abs(p[..., 0]) - (.120 + .25 * np.maximum(-.50 - p[..., 1], 0)), p[..., 1] + .395); front = np.maximum(edge, p[..., 2] - .01); strap = np.maximum(np.abs(np.abs(p[..., 0]) - .088) - .019, np.maximum(-.42 - p[..., 1], p[..., 1] + .10))
    low = np.maximum(p[..., 1] + .60, -9.); wear = np.minimum(np.minimum(front, strap), low); return d - .006 * step(.006, -.006, wear)
def torso():
    v, t = mesh_region(torso_sdf, (-.30, -.93, -.19), (.30, -.12, .20), .009, 3600); t, n = orient(torso_sdf, v, t)
    def paint(p, n, ao, cav, sh):
        edge = np.maximum(np.abs(p[:, 0]) - (.120 + .25 * np.maximum(-.50 - p[:, 1], 0)), p[:, 1] + .395); front = np.maximum(edge, p[:, 2] - .01); strap = np.maximum(np.abs(np.abs(p[:, 0]) - .088) - .019, np.maximum(-.42 - p[:, 1], p[:, 1] + .10)); wear = np.minimum(np.minimum(front, strap), p[:, 1] + .60) < 0
        c, r = cloth_paint(p, n, np.ones(len(p)), cav, np.zeros(len(p), bool)); rib = .5 + .5 * np.sin((np.arctan2(p[:, 0], -p[:, 2]) * .15) * 2 * np.pi * 170); rows = .5 + .5 * np.sin(p[:, 1] * 2 * np.pi * 190); wool = np.tile([.070, .092, .135], (len(p), 1)) * (.55 + .45 * rib * (.6 + .4 * rows) + .35 * fbm(p * 24, 3))[:, None]
        hole = step(.066, .050, length(p[:, [0, 2]] - V(0, .035))) * (p[:, 1] > -.32); c = np.where(wear[:, None], c, wool); c = mix(c, [.012, .012, .014], hole); return c * (.35 + .65 * ao)[:, None], np.where(wear, r, .95)
    bake('torso', [(0, torso_sdf, v, t, n)], 1024, paint, lambda p, k: (noise(p * 500) - .5) * .0006, ao_scale=2, detail=2.5)

if __name__ == '__main__':
    for k in sys.argv[1:] or ['thigh', 'shin', 'torso', 'boat', 'anchor', 'arm', 'trench']: globals()[k]()                       # the wreck is in build_reef.py
