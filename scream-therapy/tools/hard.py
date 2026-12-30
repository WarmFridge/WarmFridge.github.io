#!/usr/bin/env python3
"""Kit for hard things: lamps, cars, buildings, furniture. A prop is put together from bevelled parts, each with a material, and gets one set of textures.
Rays find the shaded joints and the exposed edges, so that dirt collects where it would and paint wears off where it would.

Needs numpy, scipy, numba, pillow, xatlas and embreex. SMALL=512 in the environment makes quick drafts."""
import json, os, struct
import numpy as np
from contextlib import contextmanager
from numba import njit
from scipy.ndimage import gaussian_filter, distance_transform_edt, map_coordinates
from sculpt import V, OUT, fbm, clamp, tangents, save_png, _noise

def noise(p): return _noise(np.asarray(p, float))
def step(a, b, x): t = clamp((np.asarray(x, float) - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def mix(a, b, w): w = np.asarray(w, float); w = w[:, None] if w.ndim == 1 else w; return np.asarray(a, float) * (1 - w) + np.asarray(b, float) * w

# ---------------------------------------------------------------- places
def T(x=0., y=0., z=0.): m = np.eye(4); m[:3, 3] = (x, y, z); return m
def S(x, y=None, z=None): m = np.eye(4); m[0, 0], m[1, 1], m[2, 2] = x, x if y is None else y, x if z is None else z; return m
def R(axis, a):
    c, s = np.cos(a), np.sin(a); m = np.eye(4); i, j = {'x': (1, 2), 'y': (2, 0), 'z': (0, 1)}[axis]; m[i, i] = m[j, j] = c; m[i, j], m[j, i] = -s, s; return m
def look(at, f, up=(0, 1, 0)):
    """Local z goes along f, local y roughly up."""
    f = np.asarray(f, float); f = f / np.linalg.norm(f); u = np.asarray(up, float); u = V(1, 0, 0) if abs(f @ u) > .98 * np.linalg.norm(u) else u
    x = np.cross(u, f); x /= np.linalg.norm(x); m = np.eye(4); m[:3, 0], m[:3, 1], m[:3, 2], m[:3, 3] = x, np.cross(f, x), f, at; return m
def put(m, v): v = np.asarray(v, float); return v @ m[:3, :3].T + m[:3, 3]

def curve(P, n=4):
    """A smooth line through the points, n steps from each to the next."""
    P = np.asarray(P, float); Q = np.concatenate([[2 * P[0] - P[1]], P, [2 * P[-1] - P[-2]]]); out = []
    for i in range(1, len(Q) - 2):
        a, b, c, d = Q[i - 1:i + 3]
        for t in np.arange(n) / n: out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out + [P[-1]])

def coons(c0, c1, d0, d1, bulge=None):
    """A skin stretched between four lines: c0 and c1 run the same way, d0 joins their beginnings and d1 their ends. bulge(u, v) lifts it off along its normal; u runs along c0, v along d0."""
    c0, c1, d0, d1 = (np.asarray(q, float) for q in (c0, c1, d0, d1)); m, n = len(c0), len(d0); u = np.linspace(0, 1, m)[None, :, None]; v = np.linspace(0, 1, n)[:, None, None]
    P = (1 - v) * c0[None] + v * c1[None] + (1 - u) * d0[:, None] + u * d1[:, None] - ((1 - u) * (1 - v) * c0[0] + u * (1 - v) * c0[-1] + (1 - u) * v * c1[0] + u * v * c1[-1])
    if bulge: N = np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1)); N /= np.maximum(np.linalg.norm(N, axis=2, keepdims=True), 1e-9); P = P + N * np.array([[bulge(a, b) for a in u.ravel()] for b in v.ravel()])[..., None]
    return P
def even(P, n):
    """The same line with n points at even distances."""
    P = np.asarray(P, float); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; t = np.linspace(0, L[-1], n); return np.stack([np.interp(t, L, P[:, k]) for k in range(P.shape[1])], -1)
def ears(P):
    """Triangles of a simple outline in the plane, counter-clockwise."""
    P = np.asarray(P, float); ix = list(range(len(P))); area = lambda a, b, c: (P[b, 0] - P[a, 0]) * (P[c, 1] - P[a, 1]) - (P[c, 0] - P[a, 0]) * (P[b, 1] - P[a, 1]); out = []
    if sum(P[i, 0] * P[(i + 1) % len(P), 1] - P[(i + 1) % len(P), 0] * P[i, 1] for i in ix) < 0: ix.reverse()
    while len(ix) > 3:
        best = None
        for k in range(len(ix)):
            a, b, c = ix[k - 1], ix[k], ix[(k + 1) % len(ix)]; A = area(a, b, c)
            if A <= 1e-14 or any(area(a, b, q) > -1e-14 and area(b, c, q) > -1e-14 and area(c, a, q) > -1e-14 for q in ix if q not in (a, b, c)): continue
            e = max(np.linalg.norm(P[a] - P[b]), np.linalg.norm(P[b] - P[c]), np.linalg.norm(P[c] - P[a])); best = max(best or (-1, 0), (A / e / e, k))
        if best is None: ix.pop(0); continue
        k = best[1]; out.append((ix[k - 1], ix[k], ix[(k + 1) % len(ix)])); ix.pop(k)
    return out + [tuple(ix)]

class Kit:
    def __init__(s): s.parts, s._m, s._den, s._xf, s._node, s._r, s.pivot = [], np.eye(4), 1., None, 'mesh', np.random.RandomState(1), {}
    # ---- where the next parts go
    @contextmanager
    def at(s, *m):
        was = s._m
        for q in m: s._m = s._m @ q
        yield s; s._m = was
    def to(s, *m):
        """Like at, but until the next end of an at."""
        for q in m: s._m = s._m @ q
    @contextmanager
    def fine(s, k): was, s._den = s._den, s._den * k; yield s; s._den = was                  # more (or fewer) texels a metre
    @contextmanager
    def node(s, n): was, s._node = s._node, n; yield s; s._node = was
    @contextmanager
    def many(s, places):
        """The same thing in several places, painted once."""
        was, m = s._xf, s._m; s._xf = [m @ q for q in places]; s._m = np.eye(4); yield s; s._xf, s._m = was, m
    # ---- parts
    def add(s, v, t, mat, angle=50, grain=None, flip=False):
        v, t = np.asarray(v, float).reshape(-1, 3), np.asarray(t, int).reshape(-1, 3); a = np.linalg.norm(np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]), axis=1); t = t[a > 1e-12]; t = t[:, ::-1] if flip else t
        if np.linalg.det(s._m[:3, :3]) < 0: t = t[:, ::-1]
        lo, hi = v.min(0), v.max(0); ax = int(np.argmax(hi - lo)) if grain is None else grain; k = [(ax + 1) % 3, (ax + 2) % 3, ax]                    # local z runs along the grain
        s.parts.append(dict(v=put(s._m, v), t=t, q=(v - (lo + hi) / 2)[:, k], half=(hi - lo)[k] / 2, mat=mat, angle=angle, den=s._den, xf=s._xf or [np.eye(4)], node=s._node, seed=s._r.rand())); return s.parts[-1]
    def box(s, c, size, mat, b=.004, grain=None, m=None, taper=1.):
        """Bevelled. taper narrows the top."""
        h = np.asarray(size, float) / 2; b = min(b, h.min() * .9); v = []; ix = {}
        for sg in np.ndindex(2, 2, 2):
            g = np.array(sg) * 2 - 1
            for ax in range(3): q = g * (h - b); q[ax] = g[ax] * h[ax]; ix[(sg, ax)] = len(v); v.append(q)
        v = np.array(v); t = []; k = lambda *a: ix[a]
        def poly(p):
            q = v[p]; n = np.cross(q[1] - q[0], q[2] - q[0]); p = p if n @ q.mean(0) > 0 else p[::-1]; t.extend((p[0], p[i], p[i + 1]) for i in range(1, len(p) - 1))
        def cor(**e): g = [0] * 3; [g.__setitem__(int(a[1]), x) for a, x in e.items()]; return tuple(g)
        for ax in range(3):
            a1, a2 = (ax + 1) % 3, (ax + 2) % 3
            for e in (0, 1):
                poly([k(cor(**{f'a{ax}': e, f'a{a1}': x, f'a{a2}': y}), ax) for x, y in ((0, 0), (1, 0), (1, 1), (0, 1))])
                for f in (0, 1): lo, hi = (cor(**{f'a{ax}': e, f'a{a1}': f, f'a{a2}': z}) for z in (0, 1)); poly([k(lo, ax), k(hi, ax), k(hi, a1), k(lo, a1)])       # the edge between two faces
        for g in np.ndindex(2, 2, 2): poly([k(g, 0), k(g, 1), k(g, 2)])
        if taper != 1.: f = 1 + (taper - 1) * (v[:, 1] + h[1]) / (2 * h[1]); v[:, 0] *= f; v[:, 2] *= f
        if m is not None: v = v @ np.asarray(m)[:3, :3].T
        return s.add(v + np.asarray(c, float), t, mat, 50, grain)
    def grid(s, P, mat, angle=50, wrap=False, flip=False, grain=None):
        """P[i][j]; the outside is where i x j points out."""
        P = np.asarray(P, float); a, b = P.shape[:2]; t = []; k = lambda i, j: i * b + (j % b)
        for i in range(a - 1):
            for j in range(b if wrap else b - 1): t += [(k(i, j), k(i + 1, j), k(i + 1, j + 1)), (k(i, j), k(i + 1, j + 1), k(i, j + 1))]
        return s.add(P.reshape(-1, 3), t, mat, angle, grain, flip)
    def loft(s, rings, mat, caps=(True, True), angle=50, flip=False, grain=None):
        """Closed outlines one after another, counter-clockwise seen from the end they run towards."""
        P = np.asarray(rings, float); a, b = P.shape[:2]; t = []; k = lambda i, j: i * b + (j % b)
        for i in range(a - 1):
            for j in range(b): t += [(k(i, j), k(i, j + 1), k(i + 1, j + 1)), (k(i, j), k(i + 1, j + 1), k(i + 1, j))]
        for e, i in ((0, 0), (1, a - 1)):
            if not caps[e]: continue
            q = P[i]; n = sum(np.cross(q[j] - q[0], q[(j + 1) % b] - q[0]) for j in range(b)); L = np.linalg.norm(n)
            if L < 1e-12: continue
            n /= L; x = q[1] - q[0]; j = 1
            while np.linalg.norm(x) < 1e-9 and j < b - 1: j += 1; x = q[j] - q[0]
            x /= np.linalg.norm(x); y = np.cross(n, x); t += [(k(i, a_), k(i, b_), k(i, c_)) if e else (k(i, a_), k(i, c_), k(i, b_)) for a_, b_, c_ in ears(np.stack([(q - q[0]) @ x, (q - q[0]) @ y], -1))]
        if any(caps) or np.allclose(P[0], P[-1]): q = P.reshape(-1, 3) - P.reshape(-1, 3).mean(0); i = np.array(t); flip = np.einsum('ij,ij->i', q[i[:, 0]], np.cross(q[i[:, 1]], q[i[:, 2]])).sum() < 0
        return s.add(P.reshape(-1, 3), t, mat, angle, grain, flip)
    def trim(s, path, prof, mat, closed=False, angle=40, grain=None):
        """A moulding along a line in x and y, mitred at the corners. prof: closed outline of (to the left of the way it runs, z)."""
        P = np.asarray(path, float); n = len(P); e = (np.roll(P, -1, 0) - P); e /= np.maximum(np.linalg.norm(e, axis=1), 1e-9)[:, None]; N = np.stack([-e[:, 1], e[:, 0]], -1); m = N + np.roll(N, 1, 0)
        if not closed: m[0], m[-1] = 2 * N[0], 2 * N[-2]; N[-1] = N[-2]
        m = m / np.maximum((m * N).sum(1), .4)[:, None]; r = [[V(*(P[i] + m[i] * a), z) for a, z in prof] for i in range(n)]; return s.loft(r + r[:1] if closed else r, mat, (not closed,) * 2, angle, False, grain)
    def lathe(s, prof, mat, n=24, angle=40, wob=None):
        """(radius, height) from the top down, turned round y: the outside is on the left hand going down. wob(p) moves the points, for dents."""
        a = np.arange(n) / n * 2 * np.pi; P = np.array([[V(max(r, 1e-5) * np.cos(b), y, max(r, 1e-5) * np.sin(b)) for b in a] for r, y in prof]); P = wob(P.reshape(-1, 3)).reshape(P.shape) if wob else P; return s.grid(P, mat, angle, True, True, 1)
    def tube(s, path, r, mat, n=8, caps=True, angle=70, up=(0, 1, 0), flat=1., closed=False):
        path = np.asarray(path, float); L = len(path); r = np.broadcast_to(r, L); P = []; x = None
        for i in range(L):
            f = path[(i + 1) % L] - path[i - 1] if closed else path[min(i + 1, L - 1)] - path[max(i - 1, 0)]; f = f / np.linalg.norm(f)
            if x is None: w = np.asarray(up, float); w = w if abs(f @ w) < .95 else V(1, .1, .05); x = np.cross(f, w)
            x = x - f * (x @ f); x /= np.linalg.norm(x); y = np.cross(f, x); P.append([path[i] + r[i] * (np.cos(a) * x + np.sin(a) * y * flat) for a in np.arange(n) / n * 2 * np.pi])
        if closed: P.append(P[0])
        return s.loft(P, mat, (caps and not closed,) * 2, angle)
    def rod(s, a, b, r, mat, n=12, bev=None, r2=None):
        """A straight round bar with its ends taken off."""
        a, b = V(*a), V(*b); L = np.linalg.norm(b - a); f = (b - a) / L; r2 = r if r2 is None else r2; c = min(min(r, r2) * .25 if bev is None else bev, L * .3); return s.tube([a, a + f * c, b - f * c, b], [r - c, r, r2, r2 - c], mat, n, True, 50)
    def prism(s, poly, d, mat, b=.003, angle=50, grain=None):
        """An outline in x and y, d thick along z."""
        P = np.asarray(poly, float); A = sum(P[i, 0] * P[(i + 1) % len(P), 1] - P[(i + 1) % len(P), 0] * P[i, 1] for i in range(len(P))); P = P if A > 0 else P[::-1]
        e = np.roll(P, -1, 0) - P; e /= np.maximum(np.linalg.norm(e, axis=1), 1e-9)[:, None]; n = np.stack([-e[:, 1], e[:, 0]], -1); m = n + np.roll(n, 1, 0); m = m / np.maximum((m * n).sum(1), .25)[:, None]; I = P + m * b
        lay = lambda q, z: np.concatenate([q, np.full((len(q), 1), z)], 1); return s.loft([lay(I, -d / 2), lay(P, -d / 2 + b), lay(P, d / 2 - b), lay(I, d / 2)] if b else [lay(P, -d / 2), lay(P, d / 2)], mat, (True, True), angle, False, grain)
    def bolt(s, at, n, r, mat, head='dome'):
        with s.at(look(at, n)):
            if head == 'hex': s.loft([[V(r * c * np.cos(a), r * c * np.sin(a), z) for a in np.arange(6) / 6 * 2 * np.pi] for c, z in ((1, -r * .3), (1, r * .55), (.86, r * .7))], mat, (False, True), 40)
            else: s.loft([[V(r * c * np.cos(a), r * c * np.sin(a), z) for a in np.arange(8) / 8 * 2 * np.pi] for c, z in ((1, -r * .2), (.94, r * .26), (.55, r * .55))], mat, (False, True), 70)
    # ---- out
    def bake(s, name, size=1024, mats=None, rays=40, near=.012, far=None, tone=None, floor=None, eyes=None, away=.25, keep=(), sun=None, room=None, walls=None, loose=()):
        """Writes art/<name>.glb and its textures. near is how wide the worn edges and the dirt in the joints are, in metres. floor: the height of the ground it stands on.
        Triangles that cannot be seen from anywhere are left out (not in the nodes named in keep). Whatever is in the nodes glass and lens lets everything through. eyes: where people look at it from; what is turned away from all of them gets fewer texels.
        sun: the way to a low sun that never moves, for things that stand still. How much of it gets through then takes the place of the metal in <name>_r.png. room: triangles of whatever else could stand in its way.
        walls: triangles of the room it stands in: they shade it and hide its back, but are not part of it. Then give eyes too: only what one of them can see is kept. loose: nodes that move, which are looked at from all sides instead."""
        import xatlas
        mats = {**MATS, **(mats or {})}; size = min(size, int(os.environ.get('SMALL', size))); at = xatlas.Atlas(); s.parts = [p for p in s.parts if len(p['t'])]
        for p in s.parts:
            v, t = p['v'], p['t']; f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); u = f / np.maximum(np.linalg.norm(f, axis=1), 1e-14)[:, None]; same = np.unique(np.round(v, 6), axis=0, return_inverse=True)[1].ravel(); by, key, N, sv, tn = {}, {}, [], [], []
            for i, q in enumerate(t):
                for c in q: by.setdefault(same[c], []).append(i)
            cs = np.cos(np.radians(p['angle']))
            for i, q in enumerate(t):
                r = []
                for c in q:
                    k = [j for j in by[same[c]] if u[j] @ u[i] > cs] or [i]; n = f[k].sum(0); n = n / max(np.linalg.norm(n), 1e-14); h = (c, tuple(np.round(n, 3)))
                    if h not in key: key[h] = len(N); N.append(n); sv.append(c)
                    r.append(key[h])
                tn.append(r)
            p['N'], p['V'], p['Q'], p['T'] = np.array(N), v[sv], p['q'][sv], np.array(tn)
        # everything the rays can hit
        from embreex import rtcore_scene; from embreex.mesh_construction import TriangleMesh
        tris = np.concatenate([put(x, p['v'])[p['t']] for p in s.parts if p['node'] not in ('glass', 'lens') for x in p['xf']]); tris = tris if walls is None else np.concatenate([tris, np.asarray(walls, float)]); tris = tris if floor is None else np.concatenate([tris, [[V(-1e3, floor, -1e3), V(0, floor, 2e3), V(2e3, floor, -1e3)]]]); sc = rtcore_scene.EmbreeScene(); TriangleMesh(sc, tris.astype(np.float32)); q3 = np.concatenate([p['v'] for p in s.parts]); ext = float((q3.max(0) - q3.min(0)).max()); far = far or min(ext * .35, 1.5)
        if loose: q3 = np.concatenate([put(x, p['v'])[p['t']] for p in s.parts if p['node'] in loose for x in p['xf']]); own = rtcore_scene.EmbreeScene(); TriangleMesh(own, q3.astype(np.float32))
        parts, was = [], sum(len(p['t']) * len(p['xf']) for p in s.parts)
        for p in s.parts:                                                             # leave out what nobody can see, and split off what is turned away
            open_, near_ = (np.ones(len(p['T']), bool), np.ones(len(p['T']), bool)) if p.get('stay') else _seen(own, p, None) if p['node'] in loose else _seen(sc, p, eyes) if p['node'] not in keep else (np.ones(len(p['T']), bool), np.ones(len(p['T']), bool))
            for k, d in ((open_ & near_, 1.), (open_ & ~near_, away)):
                if not k.any(): continue
                ix, tt = np.unique(p['T'][k], return_inverse=True); parts.append({**p, 'V': p['V'][ix], 'N': p['N'][ix], 'Q': p['Q'][ix], 'T': tt.reshape(-1, 3), 'den': p['den'] * d})
        s.parts = parts
        for p in s.parts: at.add_mesh((p['V'] * p['den']).astype(np.float32), p['T'].astype(np.uint32), p['N'].astype(np.float32))
        c, o = xatlas.ChartOptions(), xatlas.PackOptions(); c.max_iterations = 1; c.max_cost = 3.0; o.resolution = size; o.padding = max(2, size // 512); o.bilinear = True; at.generate(c, o)
        v, n, q, t, uv, pid, off = [], [], [], [], [], [], 0
        for i, p in enumerate(s.parts): a, b, w = at[i]; a = np.asarray(a); v.append(p['V'][a]); n.append(p['N'][a]); q.append(p['Q'][a]); uv.append(np.asarray(w, float)); t.append(np.asarray(b).astype(int).reshape(-1, 3) + off); pid.append(np.full(len(a), i)); off += len(a)
        v, n, q, t, uv, pid = (np.concatenate(k) for k in (v, n, q, t, uv, pid)); tg = tangents(v, t, uv, n); unit = lambda a: a / np.maximum(np.linalg.norm(a, axis=1), 1e-9)[:, None]
        first = np.array([p['xf'][0] for p in s.parts]); wv = np.einsum('nij,nj->ni', first[pid][:, :3, :3], v) + first[pid][:, :3, 3]; wn = unit(np.einsum('nij,nj->ni', first[pid][:, :3, :3], n))
        if sun is not None:
            far_ = rtcore_scene.EmbreeScene(); TriangleMesh(far_, np.concatenate([tris] + ([np.asarray(room, float)] if room is not None and len(room) else [])).astype(np.float32))
        half = max(size // 2, 256); tri, bar = _raster(uv * half, t, half); m = tri >= 0; ti, b = t[tri[m]], bar[m][..., None]; got = _shine(sc, (wv[ti] * b).sum(1), unit((wn[ti] * b).sum(1)), rays, near, far); maps = []; w = np.maximum(gaussian_filter(m.astype(float), .8), 1e-6); ix = distance_transform_edt(~m, return_distances=False, return_indices=True)
        if sun is not None: got = (*got, _sunny(far_, (wv[ti] * b).sum(1), unit((wn[ti] * b).sum(1)), sun))
        for k in got: im = np.zeros((half, half)); im[m] = k; maps.append(np.where(m, gaussian_filter(im, .8) / w, 0)[ix[0], ix[1]])
        tri, bar = _raster(uv * size, t, size); m = tri >= 0; ti, b = t[tri[m]], bar[m][..., None]; ys, xs = np.nonzero(m); part = pid[ti[:, 0]]; ao, cav, edge, *lit = (map_coordinates(k, [(ys + .5) * half / size - .5, (xs + .5) * half / size - .5], order=1, mode='nearest') for k in maps)
        P = (wv[ti] * b).sum(1); N = unit((wn[ti] * b).sum(1)); Q = (q[ti] * b).sum(1); T0 = (tg[ti] * b).sum(1); W = np.where(T0[:, 3:] < 0, -1., 1.); N0 = unit((n[ti] * b).sum(1)); T0 = T0[:, :3]; T0 = unit(T0 - N0 * (T0 * N0).sum(1, keepdims=True)); B0 = np.cross(N0, T0) * W
        J = np.array([np.linalg.lstsq(np.c_[p['v'], np.ones(len(p['v']))], p['q'], rcond=None)[0][:3] for p in s.parts])                                      # how a part's own axes change along the prop's
        bent = np.array([bool(p.get('bent')) for p in s.parts]); JT = None                                                                                     # ... and for something bent, like a rope whose own axes run along it, triangle by triangle
        if bent.any(): e1, e2, f1, f2 = v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]], q[t[:, 1]] - q[t[:, 0]], q[t[:, 2]] - q[t[:, 0]]; fn = np.cross(e1, e2); fn /= np.maximum(np.linalg.norm(fn, axis=1), 1e-12)[:, None]; JT = np.linalg.pinv(np.stack([e1, e2, fn], 1), 1e-4) @ np.stack([f1, f2, 0 * f1], 1)
        cr = lambda a, k: a[t[:, k]] - a[t[:, 0]]; A3 = np.linalg.norm(np.cross(cr(v, 1), cr(v, 2)), axis=1).sum(); d1, d2 = cr(uv, 1), cr(uv, 2); A2 = np.abs(d1[:, 0] * d2[:, 1] - d1[:, 1] * d2[:, 0]).sum(); texel = np.sqrt(A3 / A2) / size; a3, a2 = (np.bincount(pid[t[:, 0]], k, len(s.parts)) for k in (np.linalg.norm(np.cross(cr(v, 1), cr(v, 2)), axis=1), np.abs(d1[:, 0] * d2[:, 1] - d1[:, 1] * d2[:, 0]))); step_ = np.maximum(np.sqrt(a3 / np.maximum(a2, 1e-12)) / size * .7, 1.5e-4)                      # the relief is felt out over the width of a texel, which is not the same for every part
        C = np.zeros((len(P), 3)); Ro, Me = np.zeros(len(P)), np.zeros(len(P)); Nn = np.zeros((len(P), 3)); Nn[:, 2] = 1; names = [p['mat'] for p in s.parts]; seeds = np.array([p['seed'] for p in s.parts]); halves = np.array([p['half'] for p in s.parts])
        for nm in dict.fromkeys(names):
            k = np.isin(part, [i for i, x in enumerate(names) if x == nm]); ma = mats[nm]
            for lot in np.array_split(np.nonzero(k)[0], max(1, k.sum() // 400000)):
                if not len(lot): continue
                pi = part[lot]; e = step_[pi][:, None]; Jx = J[pi] if JT is None else np.where(bent[pi][:, None, None], JT[tri[m][lot]], J[pi]); spot = lambda d=0.: Spot(q=Q[lot] + (np.einsum('nij,ni->nj', Jx, d * e) if np.ndim(d) else 0), w=P[lot] + d * e, n=N[lot], ao=ao[lot], cav=cav[lot], edge=edge[lot], seed=seeds[pi], half=halves[pi]); C[lot], Ro[lot], Me[lot] = ma[0](spot())
                ma = ma if ma[1] else (ma[0], lambda g: np.zeros(len(g.q))); h0 = ma[1](spot()); Nn[lot, 0] = -(ma[1](spot(T0[lot])) - h0) / e[:, 0]; Nn[lot, 1] = -(ma[1](spot(B0[lot])) - h0) / e[:, 0]
        Nn[:, :2] = clamp(Nn[:, :2], -1.6, 1.6); Nn = unit(Nn); C = tone(C, P, N, ao) if tone else C; ix = distance_transform_edt(~m, return_distances=False, return_indices=True)
        def tex(vals, ch): im = np.zeros((size, size, ch), np.float32); im[m] = vals; return im[ix[0], ix[1]]
        os.makedirs(OUT, exist_ok=True); save_png(os.path.join(OUT, name + '_a.png'), tex(C, 3)); save_png(os.path.join(OUT, name + '_n.png'), tex(Nn * .5 + .5, 3)); save_png(os.path.join(OUT, name + '_r.png'), _small(tex(np.stack([ao, Ro, lit[0] if lit else Me], -1), 3))); out = {}
        for i, p in enumerate(s.parts):
            k = pid == i; tt = t[k[t[:, 0]]] - np.nonzero(k)[0][0]
            for x in p['xf']: A = x[:3, :3]; fl = np.linalg.det(A) < 0; out.setdefault(p['node'], []).append((put(x, v[k]), tt[:, ::-1] if fl else tt, unit(n[k] @ np.linalg.inv(A)), np.c_[unit(tg[k][:, :3] @ A.T), tg[k][:, 3:] * (-1 if fl else 1)], uv[k]))
        nodes = []
        for nm, L in out.items(): o_ = np.cumsum([0] + [len(l[0]) for l in L]); nodes.append((nm, np.concatenate([l[0] for l in L]), np.concatenate([l[1] + a for l, a in zip(L, o_)]), *(np.concatenate([l[j] for l in L]) for j in (2, 3, 4))))
        write(name, nodes, s.pivot); print(f'{name}: {sum(len(k[1]) for k in nodes)} verts, {sum(len(k[2]) for k in nodes)} tris, {len(s.parts)} parts, {was} tris before the hidden ones went, {size}px, {100 * m.mean():.0f}% used, {texel * 1000:.1f} mm a texel' + ''.join(f'\n    {k[0]}: {len(k[2])} tris' for k in nodes if len(nodes) > 1), flush=True)

class Spot:
    """What a material knows about each place: q in the part's own axes (z along the grain), w in the prop, normal, occlusion, open joints, worn edges."""
    def __init__(s, **k): s.__dict__.update(k)

@njit(cache=True)
def _raster(P, t, size):
    tri = np.full((size, size), -1, np.int32); bar = np.zeros((size, size, 3), np.float32); best = np.full((size, size), -9., np.float32)
    for i in range(len(t)):
        a, b, c = P[t[i, 0]], P[t[i, 1]], P[t[i, 2]]; det = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(det) < 1e-9: continue
        x0, x1 = max(0, int(min(a[0], b[0], c[0]) - 1)), min(size - 1, int(max(a[0], b[0], c[0]) + 1)); y0, y1 = max(0, int(min(a[1], b[1], c[1]) - 1)), min(size - 1, int(max(a[1], b[1], c[1]) + 1))
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                X, Y = x + .5, y + .5; l0 = ((b[1] - c[1]) * (X - c[0]) + (c[0] - b[0]) * (Y - c[1])) / det; l1 = ((c[1] - a[1]) * (X - c[0]) + (a[0] - c[0]) * (Y - c[1])) / det; l2 = 1 - l0 - l1; d = 1.
                if min(l0, l1, l2) < 0:                                               # just outside: take a place on its rim, so that thin things still get their texels
                    l0, l1, l2 = max(l0, 0.), max(l1, 0.), max(l2, 0.); k = l0 + l1 + l2; l0, l1, l2 = l0 / k, l1 / k, l2 / k; dx, dy = l0 * a[0] + l1 * b[0] + l2 * c[0] - X, l0 * a[1] + l1 * b[1] + l2 * c[1] - Y; d = -(dx * dx + dy * dy) ** .5
                    if d < -.75: continue
                if d > best[y, x]: best[y, x] = d; tri[y, x] = i; bar[y, x, 0], bar[y, x, 1], bar[y, x, 2] = l0, l1, l2
    return tri, bar

def _small(a): a = np.asarray(a); n = a.shape[0] // 2; return a.reshape(n, 2, n, 2, -1).mean((1, 3)).astype(a.dtype)          # roughness and metal do with half the size

def _seen(sc, p, eyes):
    """For each triangle: can it be seen from outside at all, and can one of the eyes see it?"""
    few = np.array([(1/3, 1/3, 1/3), (.86, .07, .07), (.07, .86, .07), (.07, .07, .86), (.48, .48, .04), (.04, .48, .48), (.48, .04, .48)]); out, near = _peek(sc, p, eyes, few, np.arange(len(p['T'])), 48)
    # a big one may show only a narrow strip between two other things (the front of a chest behind its drawers): look at it in many more places before it goes
    A = p['V'][p['T']]; big = np.linalg.norm(A - np.roll(A, 1, 1), axis=2).max(1) > .12; left = np.flatnonzero(big & ~(out & near))
    if len(left): m = 16; many = np.array([(i + 1/3, j + 1/3, m - i - j - 2/3) for i in range(m) for j in range(m - i)]) / m; o, e = _peek(sc, p, eyes, many, left, 20); out[left] |= o; near[left] |= e
    return out, near
def _peek(sc, p, eyes, W, which, rays):
    t = p['T'][which]; n = len(t); out, near = np.zeros(n, bool), np.zeros(n, bool); f32 = lambda q: np.ascontiguousarray(q, np.float32)
    for x in p['xf']:
        v = put(x, p['V']); A = v[t]; N = np.cross(A[:, 1] - A[:, 0], A[:, 2] - A[:, 0]) * np.sign(np.linalg.det(x[:3, :3])); N /= np.maximum(np.linalg.norm(N, axis=1), 1e-14)[:, None]; P = np.einsum('ki,nij->nkj', W, A).reshape(-1, 3) + np.repeat(N, len(W), 0) * 1.5e-3; M = np.repeat(N, len(W), 0); X = np.cross(M, np.where(np.abs(M[:, :1]) < .8, V(1, 0, 0), V(0, 1, 0))); X /= np.linalg.norm(X, axis=1)[:, None]; Y = np.cross(M, X); ph = np.random.RandomState(2).rand(len(P)) * 6.283
        go = lambda O, D, L: np.asarray(sc.run(f32(O), f32(D), dists=np.full(len(O), L, np.float32), query='DISTANCE'))
        for i in range(rays): u = (i + .5) / rays; w = ph + i * 2.39996; r = np.sqrt(u) * .995; D = X * (r * np.cos(w))[:, None] + Y * (r * np.sin(w))[:, None] + M * np.sqrt(1 - r * r); out |= (go(P, D, 500.) > 499).reshape(n, -1).any(1)
        if eyes is None: near[:] = True
        else:
            for e in np.asarray(eyes, float): D = e - P; L = np.linalg.norm(D, axis=1); D /= L[:, None]; k = (D * M).sum(1) > .01; o = np.zeros(len(P), bool); o[k] = np.asarray(sc.run(f32(P[k]), f32(D[k]), dists=np.full(k.sum(), 1e4, np.float32), query='DISTANCE')) > L[k] * .999 if k.any() else False; near |= o.reshape(n, -1).any(1)
    return out | (near if eyes is not None else False), near

def _shine(sc, P, N, rays, near, far):
    """Occlusion, open joints (1 open, 0 deep in a corner) and exposed edges (0 to 1), for each place."""
    n = len(P); a, c, e = np.zeros(n), np.zeros(n), np.zeros(n); X = np.cross(N, np.where(np.abs(N[:, :1]) < .8, V(1, 0, 0), V(0, 1, 0))); X /= np.linalg.norm(X, axis=1)[:, None]; Y = np.cross(N, X); ph = np.random.RandomState(0).rand(n) * 2 * np.pi; f32 = lambda q: np.ascontiguousarray(q, np.float32)
    def go(O, D, reach): return np.minimum(np.asarray(sc.run(f32(O), f32(D), dists=np.full(n, reach, np.float32), query='DISTANCE')), reach)
    for i in range(rays): u = (i + .5) / rays; w = ph + i * 2.39996; r = np.sqrt(u); D = X * (r * np.cos(w))[:, None] + Y * (r * np.sin(w))[:, None] + N * np.sqrt(1 - u); d = go(P + N * 2e-4, D, far); a += np.minimum(d / far, 1) ** .6; c += np.minimum(d / (near * 2.5), 1)
    for i in range(16): u = (i + .5) / 16; w = ph + i * 2.39996; r = np.sqrt(u); D = X * (r * np.cos(w))[:, None] + Y * (r * np.sin(w))[:, None] - N * np.sqrt(1 - u); e += np.minimum(go(P - N * 2e-4, D, near * 2) / near, 1)
    return a / rays, c / rays, clamp(1 - e / 16, 0, 1)

def _sunny(sc, P, N, sun, n=20, wide=.035):
    """How much of the sun gets to each place past everything in the way, with a soft rim. Which way the place faces is not in it."""
    s = np.asarray(sun, float); s = s / np.linalg.norm(s); x = np.cross(s, (0, 1, 0)); x /= np.linalg.norm(x); y = np.cross(x, s); o = np.zeros(len(P)); f32 = lambda q: np.ascontiguousarray(q, np.float32); O = f32(P + N * 6e-3)
    for i in range(n): r, w = wide * np.sqrt((i + .5) / n), i * 2.39996; D = s + x * r * np.cos(w) + y * r * np.sin(w); o += np.asarray(sc.run(O, f32(np.tile(D / np.linalg.norm(D), (len(P), 1))), dists=np.full(len(P), 80, np.float32), query='DISTANCE')) > 79.9
    return o / n

def write(name, nodes, pivot={}):
    """nodes: (name, vertices, triangles, normals, tangents, uv, and if you like a colour of four per vertex). Without a normal map the tangents can be None. pivot: where a node has its origin."""
    buf, views, acc = b'', [], []
    def put_(a, comp, typ, target, mm=False, norm=False):
        nonlocal buf; buf += b'\0' * (-len(buf) % 4); views.append({'buffer': 0, 'byteOffset': len(buf), 'byteLength': a.nbytes, 'target': target}); buf += a.tobytes(); d = {'bufferView': len(views) - 1, 'componentType': comp, 'count': len(a), 'type': typ}
        if norm: d['normalized'] = True
        if mm: d['min'], d['max'] = a.min(0).tolist(), a.max(0).tolist()
        acc.append(d); return len(acc) - 1
    g = {'asset': {'version': '2.0', 'generator': 'hard.py'}, 'scene': 0, 'scenes': [{'nodes': list(range(len(nodes)))}], 'nodes': [], 'meshes': []}
    for i, (nm, v, t, n, tg, uv, *col) in enumerate(nodes):
        v = v - pivot.get(nm, np.zeros(3)); big = len(v) > 65535; at = {'POSITION': put_(v.astype(np.float32), 5126, 'VEC3', 34962, True), 'NORMAL': put_(n.astype(np.float32), 5126, 'VEC3', 34962), **({} if tg is None else {'TANGENT': put_(tg.astype(np.float32), 5126, 'VEC4', 34962)}), 'TEXCOORD_0': put_(uv.astype(np.float32), 5126, 'VEC2', 34962), **({'COLOR_0': put_(np.round(clamp(np.asarray(col[0], float), 0, 1) * 255).astype(np.uint8), 5121, 'VEC4', 34962, norm=True)} if col else {})}
        g['meshes'].append({'name': nm, 'primitives': [{'attributes': at, 'indices': put_(t.astype(np.uint32 if big else np.uint16).reshape(-1), 5125 if big else 5123, 'SCALAR', 34963)}]}); g['nodes'].append({'name': nm, 'mesh': i, **({'translation': [float(x) for x in pivot[nm]]} if nm in pivot else {})})
    g.update(accessors=acc, bufferViews=views, buffers=[{'byteLength': len(buf)}]); js = json.dumps(g, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4); buf += b'\0' * (-len(buf) % 4)
    with open(os.path.join(OUT, name + '.glb'), 'wb') as fh: fh.write(struct.pack('<4sII', b'glTF', 2, 28 + len(js) + len(buf)) + struct.pack('<I4s', len(js), b'JSON') + js + struct.pack('<I4s', len(buf), b'BIN\0') + buf)

# ---------------------------------------------------------------- what things are made of: (colour, roughness, metal), and the relief in metres
def _o(g): return g.q + g.seed[:, None] * V(17.3, 31.7, 11.9)                    # so that no two parts are alike
def _grime(g, c, r, k=1., tint=(.05, .040, .030)): d = clamp((1 - g.cav) * 1.25 + (1 - g.ao) * .55 - .18 + .5 * (fbm(g.w * 9 + 4, 3) - .5), 0, 1) * k; return mix(c, tint, d * .85), r + (.92 - r) * d * .8
def brass(tone=(.52, .37, .15), dark=(.13, .085, .045), shine=.5, green=.25):
    def c(g):
        p = _o(g); a = fbm(p * 22, 4); b = fbm(p * 90 + 3, 3); w = clamp(shine * .55 + g.edge * 1.1 - (1 - g.cav) * .9 + (a - .5) * 1.5, 0, 1); C = mix(np.tile(dark, (len(p), 1)), tone, w) * (.80 + .4 * b)[:, None]; v = clamp(step(.60, .80, fbm(p * 34 + 9, 3)) * step(.95, .55, g.cav + g.edge) * green * 2, 0, .8); C = mix(C, (.12, .24, .19), v)
        r = .62 - .30 * w + .18 * (b - .5) + .3 * v; C, r = _grime(g, C, r, .8); return C, clamp(r, .18, 1), clamp(.95 - .6 * v - .25 * (1 - w), 0, 1)
    return c, lambda g: .00022 * fbm(_o(g) * 60, 3) + .0009 * fbm(_o(g) * 13 + 5, 2)
def iron(tone=(.052, .050, .050), rust=.35):
    def c(g):
        p = _o(g); a = fbm(p * 26, 4); b = fbm(p * 110, 3); s = clamp(rust * 1.5 + (a - .62) * 2.4 + (1 - g.cav) * rust, 0, 1); C = np.asarray(tone) * (.7 + .6 * b)[:, None]; C = mix(C, mix(np.tile((.17, .070, .028), (len(p), 1)), (.30, .14, .055), b), s * .85); w = step(.35, .8, g.edge + .35 * (a - .5)) * (1 - s * .7)
        C = mix(C, (.20, .19, .185), w * .7); C, r = _grime(g, C, .58 + .35 * s - .2 * w, .6); return C, clamp(r, .25, 1), clamp(.55 + .4 * w - .5 * s, 0, 1)
    return c, lambda g: .0006 * fbm(_o(g) * 70, 3) + .0008 * fbm(_o(g) * 18, 2)
def paint(tone, chip=.5, under=(.20, .19, .18), rust=.6, gloss=.38, fade=.25, dirt=1., metal=.7, streak=.5):
    """Paint on steel: bleached on top, worn off at the edges, rust running down."""
    tone = np.asarray(tone, float)
    def m(g): p = _o(g); a = fbm(p * 20, 4); return step(.56, .64, g.edge * chip * 1.25 + (a - .5) * (.55 + .5 * chip) + .22 * chip + .10 * (fbm(p * 120, 2) - .5))
    def c(g):
        p = _o(g); b = fbm(p * 7 + 2, 3); f = fbm(p * 140, 2); w = m(g); up = clamp(g.n[:, 1], 0, 1); C = tone * (.86 + .28 * b)[:, None]; C = mix(C, tone * .55 + .45 * tone.mean() + .06, clamp(fade * (.4 + up) + (b - .5) * .5 * fade, 0, 1)); bare = mix(np.tile(under, (len(p), 1)), mix(np.tile((.15, .060, .025), (len(p), 1)), (.33, .15, .055), f), clamp(rust * 1.2 + (fbm(p * 45, 3) - .5) * 2, 0, 1)); C = mix(C, bare, w)
        s = step(.56, .86, fbm(g.w * V(30, 2.2, 30) + 7, 3)) * step(.25, .0, np.abs(g.n[:, 1])) * streak * rust; C = mix(C, C * V(.62, .42, .30), s * .8); C, r = _grime(g, C, gloss + .16 * (f - .5) + .42 * w + .2 * s + .22 * up * fade, dirt); return C, clamp(r, .08, 1), clamp(metal * w * (1 - rust * .8), 0, 1)
    return c, lambda g: -.00035 * m(g) + .00012 * fbm(_o(g) * 160, 2)
def chrome(age=.4):
    def c(g): p = _o(g); s = step(.62, .74, fbm(p * 40, 4) + .25 * age - .06 + .3 * (1 - g.cav) * age); C = mix(np.full((len(p), 3), .62), (.24, .13, .070), s * .9); C, r = _grime(g, C, .16 + .32 * fbm(p * 15, 3) * age + .5 * s, .7); return C, clamp(r, .08, 1), clamp(1 - .8 * s, 0, 1)
    return c, lambda g: -.0002 * step(.62, .74, fbm(_o(g) * 40, 4) + .25 * age - .06)
def tin(tone=(.36, .37, .38), rust=.3):
    def c(g):
        p = _o(g); a = fbm(p * 14, 4); b = np.abs(noise(p * 46) - .5) * 2; C = np.asarray(tone) * (.72 + .34 * a + .16 * b)[:, None]; s = step(.60, .80, a * .5 + fbm(p * 60, 3) * .5 + rust * .38 + (1 - g.cav) * .25 - .10); C = mix(C, mix(np.tile((.16, .066, .028), (len(p), 1)), (.32, .15, .06), fbm(p * 90, 2)), s * .9)
        w = step(.4, .9, g.edge) * (1 - s); C = mix(C, (.55, .56, .57), w * .6); C, r = _grime(g, C, .50 + .4 * s - .12 * w, .8); return C, clamp(r, .2, 1), clamp(.85 - .75 * s, 0, 1)
    return c, lambda g: .0004 * fbm(_o(g) * 50, 3) + .0016 * fbm(_o(g) * 9 + 3, 2)
def rubber(tone=(.035, .035, .036), dust=.5):
    def c(g): p = _o(g); C = np.asarray(tone) * (.7 + .6 * fbm(p * 30, 3))[:, None]; d = clamp(dust * (fbm(p * 9, 3) + .8 * (1 - g.cav)), 0, 1); return mix(C, (.16, .135, .105), d * .8), .86 + .1 * d, np.zeros(len(p))
    return c, lambda g: .0004 * fbm(_o(g) * 90, 3)
def _ring(g): p = g.q * V(1, 1, .055) + g.seed[:, None] * V(3.1, 5.7, 9.3); return p, fbm(p * 11, 3)
def wood(tone=(.30, .205, .125), dark=(.115, .072, .042), grey=.0, wear=.5, gloss=.72, fine=1., crack=.5):
    """Grain along the part. grey weathers it."""
    tone, dark = np.asarray(tone, float), np.asarray(dark, float)
    def l(g): p, w = _ring(g); return .5 + .5 * np.sin((p[:, 0] * 46 + p[:, 1] * 34) * fine + 13 * w + 6.3 * g.seed)
    def k(g): p, w = _ring(g); return step(.80, .90, 1 - np.abs(fbm(p * 60 + 5, 2) - .5) * 5.2 * (1.25 - .5 * crack)) * step(.42, .62, fbm(p * 7 + 21, 2)) * crack
    def c(g):
        p, w = _ring(g); a = l(g); f = fbm(p * V(210, 210, 330), 2); C = mix(np.tile(dark, (len(p), 1)), tone, clamp(.30 + .62 * a * (.55 + .5 * w) + .55 * (f - .5) + .25 * (g.seed - .5), 0, 1)); C = mix(C, V(.27, .255, .235) * (.65 + .6 * f)[:, None], grey * clamp(.55 + .8 * (w - .4) + .3 * a, 0, 1)); C = mix(C, C * .22, k(g))
        e = step(.30, .85, g.edge + .3 * (fbm(g.q * 40, 3) - .5)); C = mix(C, tone * 1.18 + .02, e * wear * .6); C, r = _grime(g, C, gloss + .2 * (f - .5) - .10 * e, .9); return C, clamp(r, .2, 1), np.zeros(len(p))
    return c, lambda g: .0007 * l(g) * (.4 + grey) + .0006 * fbm(_ring(g)[0] * V(210, 210, 330), 2) - .0022 * k(g) - .0012 * step(.5, 1., g.edge) * fbm(g.q * 45, 2)
def flaky(tone, bare=None, flake=.5, dirt=1.):
    """Old paint coming off wood."""
    tone = np.asarray(tone, float); B = bare or wood(grey=.75, crack=.8)
    def m(g): return step(.50, .53, flake * .62 + .85 * (fbm(g.q * V(26, 26, 7) + g.seed[:, None] * 9, 4) - .5) + .45 * g.edge * flake + .10 * (fbm(_ring(g)[0] * V(90, 90, 160), 2) - .5))
    def c(g): C, r, z = B[0](g); w = m(g); D, r2 = _grime(g, tone * (.82 + .32 * fbm(_o(g) * 6, 3))[:, None], .55, dirt); return mix(D, C, w), r2 * (1 - w) + r * w, z
    return c, lambda g: .0009 * (1 - m(g)) + B[1](g) * (.25 + .75 * m(g))
def stone(tone=(.36, .345, .32), moss=.3, rough=1.):
    tone = np.asarray(tone, float)
    def c(g):
        p = _o(g); C = tone * (.62 + .45 * fbm(p * 5, 4) + .35 * fbm(p * 38, 4) + .22 * (g.seed - .5))[:, None]; C = mix(C, C * V(1.10, .98, .80), step(.4, .7, fbm(p * 3 + 8, 3))); k = moss * step(.45, .75, fbm(g.w * 2.3 + 5, 4) + .25 * clamp(g.n[:, 1], 0, 1) + .2 * (1 - g.cav)); C = mix(C, (.13, .145, .07), k * .8); C = mix(C, (.46, .45, .36), moss * step(.66, .72, fbm(g.w * 11 + 2, 3)) * .6)
        C, r = _grime(g, C, np.full(len(p), .93), .8); return mix(C, C * 1.25 + .02, step(.3, .9, g.edge) * .5), r, np.zeros(len(p))
    return c, lambda g: rough * (.010 * fbm(_o(g) * 12, 3) + .004 * fbm(_o(g) * 60, 3))
def cloth(tone, weave=900., rough=.95):
    tone = np.asarray(tone, float)
    def c(g): p = _o(g); C = tone * (.70 + .5 * fbm(p * 12, 4) + .12 * np.sin(p[:, 0] * weave) * np.sin(p[:, 2] * weave))[:, None]; C, r = _grime(g, C, np.full(len(p), rough), .8); return C, r, np.zeros(len(p))
    return c, lambda g: .0025 * fbm(_o(g) * 24, 3) + .0002 * np.sin(g.q[:, 0] * weave) * np.sin(g.q[:, 2] * weave)
def flat(tone, rough=.5, metal=0., dirt=.7, spots=0., bump=.0002):
    """Anything plain: china, wax, paper, leather, plastic."""
    tone = np.asarray(tone, float)
    def c(g): p = _o(g); a = fbm(p * 14, 4); C = tone * (.86 + .26 * a)[:, None]; C = mix(C, (.10, .065, .040), step(.70, .76, fbm(p * 34 + 7, 3) + .10 * g.edge) * spots); C, r = _grime(g, C, rough + .15 * (a - .5), dirt); return C, clamp(r, .05, 1), np.full(len(p), float(metal))
    return c, lambda g: bump * fbm(_o(g) * 40, 3)
def enamel(tone=(.55, .55, .50), chip=.35):
    """Glass on iron: smooth, with black chips that have rusted at the rim."""
    tone = np.asarray(tone, float)
    def m(g, d=0.): p = _o(g); return step(.60 - d, .625 - d, 1.0 * chip * g.edge + .42 * fbm(p * 62, 3) + .34 * fbm(p * 11 + 4, 2) + .16 * chip)
    def c(g): p = _o(g); C = tone * (.90 + .18 * fbm(p * 9, 3))[:, None]; C = mix(C, (.27, .13, .055), m(g, .025) * .8); C = mix(C, (.035, .030, .028), m(g)); C, r = _grime(g, C, .22 + .5 * m(g, .03), .75); return C, clamp(r, .1, 1), np.zeros(len(p))
    return c, lambda g: -.0007 * m(g)
def shingle(tone=(.235, .215, .195), wide=.19, moss=.4, gap=.05):
    """One course of wooden shingles or slates, told apart along the grain."""
    tone = np.asarray(tone, float)
    def cell(g): x = g.q[:, 2] / wide + g.seed * 37; x = x + .22 * np.sin(np.floor(x) * 12.9 + g.seed * 78); i = np.floor(x); h = np.sin(i * 127.1 + np.floor(g.seed * 999) * 31.7) * 43758.5; return x - i, h - np.floor(h)
    def c(g):
        f, h = cell(g); p = _o(g); C = tone * (.55 + .75 * h + .5 * (fbm(p * V(60, 60, 9), 3) - .5))[:, None]; C = mix(C, C * V(1.18, 1.0, .80), step(.6, .9, h) * .7); C = mix(C, (.030, .027, .024), step(gap, gap * .4, np.minimum(f, 1 - f)) * .9); k = moss * step(.50, .78, fbm(g.w * 1.7 + 3, 4) + .22 * (h - .5)); C = mix(C, (.15, .155, .075), k * .8); C, r = _grime(g, C, .84 + .1 * (h - .5), .7); return C, clamp(r, .3, 1), np.zeros(len(p))
    return c, lambda g: .006 * cell(g)[1] - .010 * step(gap, gap * .3, np.minimum(cell(g)[0], 1 - cell(g)[0])) + .0015 * fbm(_o(g) * V(90, 90, 14), 2)
def pane(tone=(.055, .065, .075), dust=.5):
    """Window glass with nothing lit behind it."""
    tone = np.asarray(tone, float)
    def c(g): p = _o(g); a = fbm(p * V(3, 3, 1.2), 3); C = tone * (.5 + 1.1 * a)[:, None]; d = clamp(dust * (.25 + .9 * (fbm(p * 11, 4) - .45) + 1.6 * (1 - g.cav)), 0, .8); C = mix(C, (.21, .19, .16), d); return C, clamp(.07 + .9 * d, .05, 1), np.zeros(len(p))
    return c, lambda g: .0012 * fbm(_o(g) * 5, 2)
def greasy(m, where, tint=(.13, .085, .040), k=.8):
    """The same stuff with a dirty patch on it: where(w) says how dirty each place is."""
    def c(g): C, r, z = m[0](g); d = clamp(where(g.w) * (.45 + 1.1 * fbm(g.w * 22, 4)), 0, 1) * k; return mix(C, tint, d), clamp(r * (1 - .35 * d), .05, 1), z * (1 - d)
    return c, m[1]
def gloss(tone=(.555, .515, .385), chip=.5, under=(.30, .20, .12), first=(.42, .41, .32)):
    """Many coats of gloss paint: brush lines, yellow where hands and smoke have been, runs, a net of cracks, and chips down to the first coat and the wood."""
    tone = np.asarray(tone, float); W_ = wood(under, tuple(np.asarray(under) * .42), grey=.15, crack=.5)
    def m(g): p = _o(g); a = fbm(p * V(17, 17, 9), 5); return a * .62 + .55 * g.edge * chip * 1.5 + .16 * (fbm(p * 70, 3) - .5) + .13 * (chip - .5) + .12 * step(.62, .8, fbm(g.w * 3.1 + 5, 3))
    def net(g): p = _o(g); q = p * V(60, 60, 36) + 1.3 * fbm(p * 40, 2)[:, None]; return step(.034, .008, np.abs(noise(q) - .5)) * step(.56, .74, fbm(g.w * 5 + 2, 4))
    def c(g):
        p = _o(g); b = fbm(p * V(330, 330, 9), 2); a = fbm(g.w * 4.5, 5); C = tone * (.84 + .20 * b + .16 * (fbm(p * 5, 3) - .3))[:, None]; C = mix(C, C * V(.80, .62, .36), step(.38, .80, a) * .85); run = step(.60, .82, fbm(g.w * V(38, 1.6, 38) + 3, 3)) * step(.35, .1, np.abs(g.n[:, 1])); C = mix(C, C * V(.52, .37, .22), run * .75); C = mix(C, C * .30, net(g) * .8)
        k = m(g); w1, w2 = step(.545, .560, k), step(.590, .605, k); C = mix(C, np.asarray(first) * (.75 + .4 * b)[:, None], w1); D, r2, _ = W_[0](g); C = mix(C, D * .8, w2); C = mix(C, C * .45, step(.520, .545, k) * (1 - w1) * .7); C, r = _grime(g, C, .30 + .30 * step(.4, .8, a) + .12 * (b - .5) + .30 * w1, 1.35); return C, clamp(r, .1, 1), np.zeros(len(p))
    def h(g): k = m(g); return .00018 * fbm(_o(g) * V(330, 330, 9), 2) + .0012 * fbm(_o(g) * 9, 2) - .0008 * step(.545, .560, k) - .0007 * step(.590, .605, k) - .0004 * net(g)
    return c, h
def image(img, rough=.7, age=.5, metal=0., turn=0., cover=1.):
    """A print: on the face of a box (grain up, facing z), or wrapped round a turned part. img: a picture, or a size and a drawing function."""
    if isinstance(img, tuple):
        from PIL import Image, ImageDraw
        W, H, f = img; im = Image.new('RGB', (W, H), (226, 214, 186)); f(im, ImageDraw.Draw(im)); img = im
    A = np.asarray(img.convert('RGB'), float) / 255.
    def c(g):
        r = np.hypot(g.q[:, 0], g.q[:, 1]); flat_ = g.half[:, 0] < g.half[:, 1] * .3; u = np.where(flat_, g.q[:, 1] / g.half[:, 1] * .5 + .5, (np.arctan2(g.q[:, 1], g.q[:, 0]) / 6.2832 * cover + .5 + turn) % 1.); v = .5 - g.q[:, 2] / g.half[:, 2] * .5
        x, y = clamp(u * A.shape[1] - .5, 0, A.shape[1] - 1), clamp(v * A.shape[0] - .5, 0, A.shape[0] - 1); C = np.stack([map_coordinates(A[..., k], [y, x], order=1) for k in range(3)], -1)
        p = _o(g); a = fbm(p * 14, 4); b = fbm(p * 60, 3); C = mix(C, C * V(.80, .70, .50), age * (.3 + .7 * a)); C = C * (1 - age * .35 * step(.55, .75, b))[:, None]; w = step(.45, .9, g.edge) * age; C = mix(C, C * .5 + .30, w * .6); C, ro = _grime(g, C, np.full(len(p), rough), .6 + age * .5); return C, ro, np.full(len(p), metal)
    return c, None
def letters(size, bold=True, kind='Serif'):
    from PIL import ImageFont
    return ImageFont.truetype(f"/usr/share/fonts/truetype/liberation/Liberation{kind}-{'Bold' if bold else 'Regular'}.ttf", size)
def write_lines(d, W, lines, ink=(40, 32, 26)):
    """[(y, text, size)] in the middle of a print."""
    for y, tx, z, *k in lines: d.text((W / 2, y), tx, fill=k[0] if k else ink, font=letters(z, True, k[1] if len(k) > 1 else 'Serif'), anchor='mm')
MATS = dict(brass=brass(), iron=iron(), rusty=iron(rust=.8), chrome=chrome(), tin=tin(), rubber=rubber(), wood=wood(), oak=wood((.215, .140, .082), (.075, .046, .027), wear=.35), grey_wood=wood((.30, .25, .19), (.12, .095, .07), grey=.7, crack=.9), stone=stone(), soot=flat((.022, .020, .018), .96), black=flat((.02, .02, .022), .8))
