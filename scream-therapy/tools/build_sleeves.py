#!/usr/bin/env python3
"""The sleeves of the doctors' gowns: real cloth, let fall over an arm while the elbow bends, and kept at six angles. Writes what tools/build_sleeve_mesh.gd turns into art/sleeve.res and art/sleeve_poses.res.
Usage: SLEEVE=where.bin python3 tools/build_sleeves.py [picture.png]
The arm lies along x, the elbow bends about z, and the point of the elbow is on the side of +y."""
import os, sys, struct, time
import numpy as np
from numba import njit
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); OUT = os.path.join(HERE, '..', 'art')
A, B = .277, .2532                                   # shoulder to elbow, elbow to wrist: as in build_morgue_models.py
NA, NL = 112, 156                                    # threads round and along
X = [float(q) for q in os.environ.get('CLOTH', '1.07,.047,.25,.08,.04,.020').split(',')]     # longer than the arm, radius at the elbow, pull towards the elbow, stiffness near and far, creases that never iron out
ANGLES = np.radians([8, 35, 62, 90, 115, 138]); CUFF = B - .058           # the knitted cuff ends inside the glove
SUB = 14

def armhole():
    """How wide the body of the gown is where the sleeve is sewn on, all the way round."""
    from build_morgue_models import gown_sdf, SH
    f = np.arange(NA) / NA * 2 * np.pi; r = np.linspace(.03, .13, 401)
    x = .010 * np.ones(NA); P = np.zeros((NA, 401, 3)); P[..., 0] = SH[0] + x[:, None]; P[..., 1] = SH[1] + np.sin(f)[:, None] * r; P[..., 2] = SH[2] - np.cos(f)[:, None] * r
    d = gown_sdf(P.reshape(-1, 3)).reshape(NA, 401); out = np.array([r[np.argmax(q > 0)] if (q > 0).any() else .1 for q in d])
    for _ in range(12): out = (np.roll(out, 1) + 2 * out + np.roll(out, -1)) / 4
    return x, np.minimum(out, .088) + .0016

def width(s):
    """Radius of the cloth laid out flat, s metres down the arm."""
    return np.interp(s, [0, .05, .16, A, A + .10, CUFF + A - .060, CUFF + A - .022, CUFF + A], [.0685, .0640, .0570, X[1], X[1] * .95, X[1] * .86, .0215, .0205])

@njit(cache=True, fastmath=True)
def hold(p, q, th, mu, rad):
    """Out of the arm, and dragged along by it."""
    ex, ey = A, 0.0; dx, dy = np.cos(th), -np.sin(th)
    ox, oy = np.sin(th * .5) * .010, np.cos(th * .5) * .010 * min(th, 1.0)
    for i in range(p.shape[0]):
        x, y, z = p[i, 0], p[i, 1], p[i, 2]
        for k in range(3):
            if k == 0: t = min(max(x / A, 0.0), 1.0); cx, cy = t * A, 0.0; r = .0445 - .0055 * t + (.0215 * max(0.0, 1.0 - x / .035))
            elif k == 1: t = min(max(((x - ex) * dx + (y - ey) * dy) / B, 0.0), 1.0); cx, cy = ex + dx * t * B, ey + dy * t * B; r = .0395 + .004 * np.sin(min(t * 3.0, 1.0) * 3.14159) - .0195 * t
            else: cx, cy = ex + ox, ey + oy; r = .0365
            vx, vy = x - cx, y - cy; l = np.sqrt(vx * vx + vy * vy + z * z); r *= rad
            if l < r and l > 1e-6:
                f = r / l; nx, ny, nz = cx + vx * f, cy + vy * f, z * f
                # what it slid, held back
                sx, sy, sz = nx - q[i, 0], ny - q[i, 1], nz - q[i, 2]; n = (sx * vx + sy * vy + sz * z) / l
                sx -= n * vx / l; sy -= n * vy / l; sz -= n * z / l
                x, y, z = nx - sx * mu, ny - sy * mu, nz - sz * mu
        p[i, 0], p[i, 1], p[i, 2] = x, y, z

@njit(cache=True, fastmath=True)
def pull(p, w, I, J, L, K, lo):
    for c in range(I.shape[0]):
        i, j = I[c], J[c]; a, b = w[i], w[j]
        if a + b == 0.0: continue
        x, y, z = p[i, 0] - p[j, 0], p[i, 1] - p[j, 1], p[i, 2] - p[j, 2]; l = np.sqrt(x * x + y * y + z * z) + 1e-12
        d = l - L[c]
        f = K[c] * d / l / (a + b)
        if d < 0.0: f *= lo[c]
        p[i, 0] -= x * f * a; p[i, 1] -= y * f * a; p[i, 2] -= z * f * a; p[j, 0] += x * f * b; p[j, 1] += y * f * b; p[j, 2] += z * f * b

@njit(cache=True)
def apart(p, w, rest, thick, near):
    """The cloth does not go through itself."""
    n = p.shape[0]; h = thick; M = 1 << 17; head = np.full(M, -1, np.int32); nxt = np.empty(n, np.int32); c = np.empty((n, 3), np.int64)
    for i in range(n):
        for k in range(3): c[i, k] = int(np.floor(p[i, k] / h))
        g = ((c[i, 0] * 73856093) ^ (c[i, 1] * 19349663) ^ (c[i, 2] * 83492791)) & (M - 1); nxt[i] = head[g]; head[g] = i
    for i in range(n):
        for dx in range(-1, 2):
            for dy in range(-1, 2):
                for dz in range(-1, 2):
                    g = (((c[i, 0] + dx) * 73856093) ^ ((c[i, 1] + dy) * 19349663) ^ ((c[i, 2] + dz) * 83492791)) & (M - 1); j = head[g]
                    while j >= 0:
                        if j > i and w[i] + w[j] > 0:
                            x, y, z = p[i, 0] - p[j, 0], p[i, 1] - p[j, 1], p[i, 2] - p[j, 2]; d = x * x + y * y + z * z
                            if d < thick * thick and d > 1e-14:
                                a, b, e = rest[i, 0] - rest[j, 0], rest[i, 1] - rest[j, 1], rest[i, 2] - rest[j, 2]
                                if a * a + b * b + e * e > near * near:
                                    l = np.sqrt(d); f = .5 * (thick - l) / l / (w[i] + w[j])
                                    p[i, 0] += x * f * w[i]; p[i, 1] += y * f * w[i]; p[i, 2] += z * f * w[i]; p[j, 0] -= x * f * w[j]; p[j, 1] -= y * f * w[j]; p[j, 2] -= z * f * w[j]
                        j = nxt[j]

@njit(cache=True, fastmath=True)
def run(p, v, w, rest, pins, pinned, cuff, I, J, L, K, lo, th0, th1, frames, sub, grav, mu, rad):
    dt = 1.0 / 60.0 / sub
    for f in range(frames):
        for s in range(sub):
            t = (f + (s + 1) / sub) / frames; t = t * t * (3 - 2 * t); th = th0 + (th1 - th0) * t; cs, sn = np.cos(th), np.sin(th)
            q = p.copy()
            for i in range(p.shape[0]):
                if w[i] > 0:
                    for k in range(3): v[i, k] = v[i, k] * .994 + grav[k] * dt; p[i, k] += v[i, k] * dt
            for n in range(pinned.shape[0]):
                i = pinned[n]; x, y = pins[n, 0], pins[n, 1]
                if cuff[n]: p[i, 0] = A + x * cs + y * sn; p[i, 1] = -x * sn + y * cs
                else: p[i, 0] = x; p[i, 1] = y
                p[i, 2] = pins[n, 2]
            pull(p, w, I, J, L, K, lo)
            if s % 2 == 0: apart(p, w, rest, .0042, .0125)
            hold(p, q, th, mu, rad)
            for i in range(p.shape[0]):
                if w[i] > 0:
                    d = 0.0
                    for k in range(3): v[i, k] = (p[i, k] - q[i, k]) / dt; d += v[i, k] * v[i, k]
                    if d > 9.0:
                        d = 3.0 / np.sqrt(d)
                        for k in range(3): v[i, k] *= d

def simulate():
    hx, hr = armhole(); f = np.arange(NA) / NA * 2 * np.pi; total = A + CUFF; S = np.linspace(0, 1, NL) * total; R = width(S)
    # laid out flat, a sleeve is longer than the arm in it
    more = np.interp(S, [0, .03, A * .6, A + .03, total - .03, total], [1.0, 1.0 + (X[0] - 1) * .9, X[0], X[0], X[0], 1.0]); rng = np.random.default_rng(5); p = np.zeros((NL, NA, 3)); rest = np.zeros((NL, NA, 3)); along = np.concatenate([[0], np.cumsum(np.diff(S) * (more[1:] + more[:-1]) / 2)])
    first = hr[None] * np.interp(S, [0, .05], [1, 0])[:, None] + R[:, None] * np.interp(S, [0, .05], [0, 1])[:, None]
    p[..., 0] = S[:, None] + hx[None] * np.interp(S, [0, .06], [1, 0])[:, None]; p[..., 1] = np.cos(f) * np.maximum(first, .045 * 0 + first); p[..., 2] = np.sin(f) * first
    rest[..., 0] = along[:, None]; rest[..., 1] = np.cos(f) * R[:, None]; rest[..., 2] = np.sin(f) * R[:, None]
    p[2:-6] += rng.normal(0, .0006, p[2:-6].shape); idx = np.arange(NL * NA).reshape(NL, NA); I, J, L, K, lo = [], [], [], [], []
    def link(a, b, k, low=1.0, l=None):
        I.append(a.ravel()); J.append(b.ravel()); l = np.linalg.norm(rest.reshape(-1, 3)[a.ravel()] - rest.reshape(-1, 3)[b.ravel()], axis=1) if l is None else l.ravel(); L.append(l); K.append(np.full(a.size, k)); lo.append(np.full(a.size, low))
    # cloth widths come from the pattern, not from the round tube: gathered into the cuff it is as wide as ever
    W = np.where(S < total - .021, np.interp(S, [0, .05, .16, A, A + .10, total], [.0705, .0650, .0580, X[1], X[1] * .95, .034]), R); arc = lambda n: np.repeat((2 * np.pi * W / NA * n)[:, None], NA, 1)
    from scipy.ndimage import gaussian_filter
    worn = lambda k, a, b: (lambda q: q / q.std())(gaussian_filter(np.random.default_rng(k).normal(size=(NL, NA)), (a, b), mode=('nearest', 'wrap'))) * X[5]      # it has been worn, washed and slept in
    link(idx[:-1], idx[1:], 1.0); L[-1] = L[-1] * (1 + worn(3, 5, 4)[1:].ravel()); link(idx, np.roll(idx, -1, 1), 1.0, l=arc(1) * (1 + worn(4, 4, 6))); dg = np.sqrt(np.diff(along)[:, None] ** 2 + arc(1)[1:] ** 2)
    link(idx[:-1], np.roll(idx, -1, 1)[1:], .25, l=dg); link(np.roll(idx, -1, 1)[:-1], idx[1:], .25, l=dg)
    for n, k in ((2, BEND[0]), (4, BEND[1])): link(idx[:-n], idx[n:], k); link(idx, np.roll(idx, -n, 1), k, l=arc(n) * .985)
    order = np.random.default_rng(1).permutation(sum(len(q) for q in I)); I, J, L, K, lo = (np.concatenate(q)[order] for q in (I, J, L, K, lo))
    w = np.ones(NL * NA); top, low = idx[0], idx[-7:].ravel(); w[top] = 0; w[low] = 0; pinned = np.concatenate([top, low]); cuff = np.concatenate([np.zeros(len(top), bool), np.ones(len(low), bool)])
    pins = p.reshape(-1, 3)[pinned].copy(); pins[cuff, 0] -= A; P = p.reshape(-1, 3).copy(); v = np.zeros_like(P); grav = np.array([.32, X[2], .08]) * 9.8; out = []; th = 0.0
    for a in ANGLES:
        run(P, v, w, rest.reshape(-1, 3), pins, pinned, cuff, I, J, L, K, lo, th, a, 34, SUB, grav, .30, 1.0); run(P, v, w, rest.reshape(-1, 3), pins, pinned, cuff, I, J, L, K, lo, a, a, 14, SUB, grav, .55, 1.0); v *= 0; th = a; out.append(P.reshape(NL, NA, 3).copy())
    return S, np.array(out)
BEND = (X[3], X[4])

def normals(P):
    a = np.roll(P, -1, 1) - np.roll(P, 1, 1); b = np.gradient(P, axis=0); n = np.cross(a, b); n /= np.linalg.norm(n, axis=-1, keepdims=True) + 1e-12; c = P.mean(1, keepdims=True); return n if ((P - c) * n).sum() > 0 else -n

def picture(shots, path):
    """Six angles, seen from both sides."""
    from embreex import rtcore_scene as rs; from embreex.mesh_construction import TriangleMesh; from PIL import Image
    g = np.arange(NL * NA).reshape(NL, NA); a, b = g[:-1], np.roll(g, -1, 1)[:-1]; c, d = g[1:], np.roll(g, -1, 1)[1:]; T = np.concatenate([np.stack([a, b, c], -1).reshape(-1, 3), np.stack([b, d, c], -1).reshape(-1, 3)]).astype(np.int32); rows = []
    for P in shots:
        N = normals(P).reshape(-1, 3); V = P.reshape(-1, 3).astype(np.float32); sc = rs.EmbreeScene(); TriangleMesh(sc, V, T); row = []
        for side in (1, -1):
            H, W = 380, 380; xx, yy = np.meshgrid(np.linspace(-.04, .52, W), np.linspace(.12, -.44, H)); o = np.stack([xx if side > 0 else xx, yy, np.full_like(xx, .5 * side)], -1).reshape(-1, 3).astype(np.float32); r = np.tile(np.array([0, 0, -side], np.float32), (H * W, 1)); q = sc.run(o, r, output=1); hit = q['primID'] >= 0; t = T[q['primID']]; u, v_ = q['u'][:, None], q['v'][:, None]
            n = N[t[:, 0]] * (1 - u - v_) + N[t[:, 1]] * u + N[t[:, 2]] * v_; n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9; l1 = np.array([-.5, .6, .62 * side]); l1 /= np.linalg.norm(l1); s = np.clip(n @ l1, 0, 1) * .85 + .10 + .10 * np.clip(-n @ l1, 0, 1); im = np.where(hit[:, None], s[:, None] * [.45, .85, .80], [.12, .12, .14]); row.append(im.reshape(H, W, 3))
        rows.append(np.concatenate(row, 0))
    Image.fromarray((np.clip(np.concatenate(rows, 1), 0, 1) ** .6 * 255).astype(np.uint8)).save(path)

def shade(P, T, N):
    """How much of the light in the room gets to each point."""
    from embreex import rtcore_scene as rs; from embreex.mesh_construction import TriangleMesh
    V = P.reshape(-1, 3).astype(np.float32); sc = rs.EmbreeScene(); TriangleMesh(sc, V, T); rng = np.random.default_rng(2); got = np.zeros(len(V)); R = 72
    for _ in range(R):
        d = rng.normal(size=V.shape); d /= np.linalg.norm(d, axis=1, keepdims=True); d = d + N * 1.001; d /= np.linalg.norm(d, axis=1, keepdims=True)
        hit = sc.run((V + N.astype(np.float32) * .0012).astype(np.float32), d.astype(np.float32), output=1); far = np.where(hit['primID'] >= 0, hit['tfar'], 9.); got += np.clip(far / .09, 0, 1)
    return got / R

def keep(S, shots, path):
    """Every other thread, straightened out again at the elbow, so that what is in between two angles can be had by going round and not across."""
    from build_morgue_models import SH, EL, V as vec, clamp, mix, noise, fbm; from sculpt import skin
    g = np.arange(NL * NA).reshape(NL, NA); a, b = g[:-1], np.roll(g, -1, 1)[:-1]; c, d = g[1:], np.roll(g, -1, 1)[1:]; T = np.concatenate([np.stack([a, b, c], -1).reshape(-1, 3), np.stack([b, d, c], -1).reshape(-1, 3)]).astype(np.int32)
    rows = np.unique(np.concatenate([np.arange(0, NL, 2), [NL - 1]])); r, n_ = len(rows), NA // 2; x = np.clip((S - (A - .045)) / .090, 0, 1); fold = x * x * (3 - 2 * x); turn = np.clip((S - A - .02) / (B - .06), 0, 1); out = []
    for th, P in zip(ANGLES, shots):
        N = normals(P); ao = shade(P, T, N.reshape(-1, 3)).reshape(NL, NA); ao[0] *= .55; ao = (ao + np.roll(ao, 1, 1) + np.roll(ao, -1, 1)) / 3; t = (fold * th)[:, None]; cs, sn = np.cos(t), np.sin(t)
        q = P - [A, 0, 0]; Q = np.stack([A + q[..., 0] * cs - q[..., 1] * sn, q[..., 0] * sn + q[..., 1] * cs, q[..., 2]], -1); M = np.stack([N[..., 0] * cs - N[..., 1] * sn, N[..., 0] * sn + N[..., 1] * cs, N[..., 2]], -1)
        out.append(np.concatenate([np.concatenate([Q, ao[..., None]], -1)[rows][:, ::2], np.concatenate([M, ao[..., None]], -1)[rows][:, ::2]], 0))
    # sewn to the gown: the same shares of shoulder and chest as the cloth it is sewn to
    first = out[0][:r, :, :3]; rest = np.stack([SH[0] + first[..., 0], SH[1] + first[..., 2], SH[2] - first[..., 1]], -1).reshape(-1, 3)
    bones = [{'a': (0, 1.25, -.01), 'b': (0, 1.45, -.02)}, {'a': (.03, 1.45, -.02), 'b': (.15, 1.45, -.02)}, {'a': SH, 'b': EL}, {'a': (0, 1.08, 0), 'b': (0, 1.25, -.01)}]; i, w = skin(rest, bones, .034); W = np.zeros((len(rest), 4)); np.put_along_axis(W, i, w, 1)
    off = np.clip((S[rows] - .02) / .06, 0, 1)[:, None]; off = off * off * (3 - 2 * off); chest = (W[:, 0] + W[:, 3]).reshape(r, n_) * (1 - off); clav = W[:, 1].reshape(r, n_) * (1 - off)
    how = np.stack([np.repeat(fold[rows][:, None], n_, 1), np.repeat(turn[rows][:, None], n_, 1), clav, chest], -1)
    g = np.array([.150, .310, .318]) * (.78 + .5 * fbm(rest * vec(24, 9, 24), 4))[:, None]; g = mix(g, [.10, .15, .14], clamp((fbm(rest * 7 + 5, 3) - .50) * 5, 0, .45)); print('average colour', g.mean(0).round(3), 'light', out[3][:r, :, 3].mean().round(3), 'pieces', r, n_)
    with open(path, 'wb') as f: f.write(struct.pack('<4i', r, n_, len(ANGLES), 0) + ANGLES.astype('<f4').tobytes() + how.astype('<f4').tobytes() + g.astype('<f4').tobytes() + np.array(out).astype('<f2').tobytes())

if __name__ == '__main__':
    t = time.time(); S, shots = simulate(); print('cloth %.0f s' % (time.time() - t), 'widest', np.abs(shots).max((1, 2)).round(3)[:, 1:].tolist())
    keep(S, shots, os.environ.get('SLEEVE', '/tmp/sleeve.bin'))
    if len(sys.argv) > 1: picture(shots, sys.argv[1])
