#!/usr/bin/env python3
"""Signed distance field sculpting helpers and the mesh writer used by the build scripts.

Needs: numpy scipy scikit-image fast-simplification xatlas pillow, and numba if you are in a hurry. SMALL=512 bakes a quick, rough sheet to look at.
Shapes are signed distance fields. They get meshed, reduced, unwrapped and baked to textures, then saved as .glb for Godot.
"""
import json, os, struct
import numpy as np
from skimage.measure import marching_cubes
import fast_simplification

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'art')

# ---------------------------------------------------------------- SDF helpers
def V(*a): return np.array(a, dtype=np.float64)
def length(p): return np.sqrt((p * p).sum(-1))
def clamp(x, a, b): return np.minimum(np.maximum(x, a), b)
def smin(a, b, k):
    h = clamp(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)
def smax(a, b, k): return -smin(-a, -b, k)

def capsule(p, a, b, ra, rb=None):
    """Capsule whose radius changes from ra to rb."""
    rb = ra if rb is None else rb
    a, b = V(*a), V(*b)
    pa, ba = p - a, b - a
    h = clamp((pa @ ba) / (ba @ ba), 0, 1)
    return length(pa - h[..., None] * ba) - (ra + (rb - ra) * h)

def ellipsoid(p, c, r):
    r = V(*r)
    q = p - V(*c)
    k0 = length(q / r)
    k1 = length(q / (r * r))
    return k0 * (k0 - 1.0) / np.maximum(k1, 1e-9)

def sphere(p, c, r): return length(p - V(*c)) - r

def rot(p, c, axis, ang):
    """Rotate space around c, so the shape evaluated after it appears rotated by ang."""
    q = p - V(*c)
    s, co = np.sin(-ang), np.cos(-ang)
    x, y, z = q[..., 0], q[..., 1], q[..., 2]
    if axis == 'x': o = np.stack([x, y * co - z * s, y * s + z * co], -1)
    elif axis == 'y': o = np.stack([x * co + z * s, y, -x * s + z * co], -1)
    else: o = np.stack([x * co - y * s, x * s + y * co, z], -1)
    return o + V(*c)

_rng = np.random.RandomState(7)
_perm = _rng.rand(32, 32, 32)
def _noise(p):
    i = np.floor(p).astype(int); f = p - i; f = f * f * (3 - 2 * f)
    r = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (f[..., 0] if dx else 1 - f[..., 0]) * (f[..., 1] if dy else 1 - f[..., 1]) * (f[..., 2] if dz else 1 - f[..., 2])
                r = r + w * _perm[(i[..., 0] + dx) % 32, (i[..., 1] + dy) % 32, (i[..., 2] + dz) % 32]
    return r
try:                                                        # the same numbers, some twenty times sooner
    import numba
    @numba.njit(parallel=True, fastmath=False, cache=True)
    def _fast(p, perm, out):
        for k in numba.prange(p.shape[0]):
            x, y, z = p[k, 0], p[k, 1], p[k, 2]; i, j, l = np.floor(x), np.floor(y), np.floor(z); x -= i; y -= j; z -= l
            x = x * x * (3 - 2 * x); y = y * y * (3 - 2 * y); z = z * z * (3 - 2 * z); a, b, c = int(i), int(j), int(l); r = 0.0
            for dx in range(2):
                for dy in range(2):
                    for dz in range(2): r += (x if dx else 1 - x) * (y if dy else 1 - y) * (z if dz else 1 - z) * perm[(a + dx) % 32, (b + dy) % 32, (c + dz) % 32]
            out[k] = r
    def noise(p):
        q = np.ascontiguousarray(p, dtype=np.float64).reshape(-1, 3); out = np.empty(len(q)); _fast(q, _perm, out); return out.reshape(p.shape[:-1])
except ImportError: noise = _noise
def fbm(p, o=3):
    a, s = 0.5, 0
    for _ in range(o):
        s = s + a * noise(p); p = p * 2.03 + 11.3; a *= 0.5
    return s

# ---------------------------------------------------------------- meshing
def mesh_region(f, lo, hi, step, target):
    lo, hi = V(*lo), V(*hi)
    n = np.ceil((hi - lo) / step).astype(int) + 1
    axes = [lo[i] + np.arange(n[i]) * step for i in range(3)]
    vol = np.empty(n, dtype=np.float32)
    for ix in range(0, n[0], 24):                       # slabs keep memory small
        g = np.stack(np.meshgrid(axes[0][ix:ix + 24], axes[1], axes[2], indexing='ij'), -1)
        vol[ix:ix + 24] = f(g)
    v, t, _, _ = marching_cubes(vol, 0.0, spacing=(step,) * 3)
    v = v + lo
    t = t[:, ::-1]
    if len(t) > target:
        v, t = fast_simplification.simplify(v.astype(np.float32), t.astype(np.int32), target_count=target, agg=3)
        for agg in (5, 7, 10):                          # small targets need more of a push
            if len(t) > target * 1.3: v, t = fast_simplification.simplify(np.asarray(v, np.float32), np.asarray(t, np.int32), target_count=target, agg=agg)
    v, t = np.asarray(v, float), np.asarray(t, int)
    for _ in range(3):                                  # pull the reduced mesh back onto the true surface
        v = v - grad(f, v, step * .6) * clamp(f(v), -step, step)[:, None]
    return v, t

def grad(f, v, e=8e-4):
    g = np.stack([f(v + e * np.eye(3)[i]) - f(v - e * np.eye(3)[i]) for i in range(3)], -1)
    return g / np.maximum(length(g)[:, None], 1e-9)

def orient(f, v, t):
    n = grad(f, v)
    fn = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
    if (fn * n[t[:, 0]]).sum() < 0: t = t[:, ::-1]
    return t, n

def ambient(f, v, n, scale=1.0):
    ao = np.zeros(len(v)); w = 1.0; tot = 0
    for i in range(1, 6):
        h = 0.011 * i * i * 0.55 * scale
        ao += w * clamp((h - f(v + n * h)) / h, 0, 1); tot += w; w *= 0.75
    return clamp(1 - 1.25 * ao / tot, 0, 1)

def skin(v, bones, sigma=0.03):
    d = np.stack([capsule(v, b['a'], b['b'], 0) for b in bones], -1)
    idx = np.argsort(d, -1)[:, :4]
    dd = np.take_along_axis(d, idx, -1)
    w = np.exp(-((dd - dd[:, :1]) / sigma) ** 1.3)
    w[w < 0.02] = 0
    return idx, w / w.sum(-1, keepdims=True)

# ---------------------------------------------------------------- baking and export
def unwrap(v, t, n, size):
    """Splits the mesh along UV seams. Returns the source vertex of each new vertex, new triangles and UVs."""
    import xatlas
    at = xatlas.Atlas()
    at.add_mesh(v.astype(np.float32), t.astype(np.uint32), n.astype(np.float32))
    c, p = xatlas.ChartOptions(), xatlas.PackOptions()
    c.max_iterations = 1; c.max_cost = 4.0
    p.resolution = size; p.padding = 6; p.bilinear = True
    at.generate(c, p)
    return at[0]

def tangents(v, t, uv, n):
    e1, e2 = v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]
    d1, d2 = uv[t[:, 1]] - uv[t[:, 0]], uv[t[:, 2]] - uv[t[:, 0]]
    r = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]
    r = np.where(np.abs(r) < 1e-14, 1e-14, r)
    ft = (e1 * d2[:, 1:2] - e2 * d1[:, 1:2]) / r[:, None]
    fb = (e2 * d1[:, 0:1] - e1 * d2[:, 0:1]) / r[:, None]
    T, B = np.zeros_like(v), np.zeros_like(v)
    for k in range(3): np.add.at(T, t[:, k], ft); np.add.at(B, t[:, k], fb)
    T = T - n * (T * n).sum(-1, keepdims=True)
    T /= np.maximum(length(T)[:, None], 1e-12)
    w = np.where((np.cross(n, T) * B).sum(-1) < 0, -1.0, 1.0)
    return np.concatenate([T, w[:, None]], -1)

def raster(uv, t, size):
    """Which triangle covers each texel, and where inside it."""
    tri = np.full((size, size), -1, np.int32); bar = np.zeros((size, size, 3), np.float32)
    P = uv * size
    for i, (a, b, c) in enumerate(P[t]):
        x0, y0 = np.floor(np.minimum(np.minimum(a, b), c) - 1).astype(int).clip(0, size - 1)
        x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c) + 1).astype(int).clip(0, size - 1)
        det = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(det) < 1e-9: continue
        X, Y = np.meshgrid(np.arange(x0, x1 + 1) + .5, np.arange(y0, y1 + 1) + .5)
        l0 = ((b[1] - c[1]) * (X - c[0]) + (c[0] - b[0]) * (Y - c[1])) / det
        l1 = ((c[1] - a[1]) * (X - c[0]) + (a[0] - c[0]) * (Y - c[1])) / det
        l2 = 1 - l0 - l1
        m = (l0 >= -.02) & (l1 >= -.02) & (l2 >= -.02)
        if not m.any():
            continue
        ys, xs = Y[m].astype(int), X[m].astype(int)
        tri[ys, xs] = i
        bar[ys, xs] = np.stack([l0[m], l1[m], l2[m]], -1)
    return tri, bar

def dilate(img, mask):
    from scipy.ndimage import distance_transform_edt
    ix = distance_transform_edt(~mask, return_distances=False, return_indices=True)
    return img[ix[0], ix[1]]

def save_png(path, a):
    from PIL import Image
    Image.fromarray(np.round(clamp(a, 0, 1) * 255).astype(np.uint8)).save(path, optimize=True)

def chunked(f, p, size=400000):
    return np.concatenate([f(p[i:i + size]) for i in range(0, len(p), size)])

def bake(name, shells, size, paint, fine=None, bones=None, sigma=.03, ao_scale=1.0, weights=None, detail=1.0, more={}, room={}):
    """shells: list of (id, sdf, v, t, n). fine: extra surface detail that only goes into the normal map.
    paint(p, n, ao, cavity, shell id) returns linear-ish sRGB albedo and roughness."""
    size = min(size, int(os.environ.get('SMALL', size)))
    v = np.concatenate([s[2] for s in shells]); n = np.concatenate([s[4] for s in shells])
    off, t, sid = 0, [], []
    for i, s in enumerate(shells):
        t.append(s[3] + off); sid.append(np.full(len(s[2]), i)); off += len(s[2])
    t, sid = np.concatenate(t), np.concatenate(sid)
    src, t, uv = unwrap(v * np.array([room.get(s[0], 1.) for s in shells])[sid][:, None], t, n, size)        # room: how much more of the sheet this part gets than its size would give it
    src, t, uv = np.asarray(src), np.asarray(t).astype(int), np.asarray(uv, float)
    v, n, sid = v[src], n[src], sid[src]
    tg = tangents(v, t, uv, n)
    allsdf = lambda p: np.min(np.stack([s[1](p) for s in shells]), 0)
    tri, bar = raster(uv, t, size)
    m = tri >= 0
    ti, b = t[tri[m]], bar[m][..., None]
    P = (v[ti] * b).sum(1); N = (n[ti] * b).sum(1); N /= length(N)[:, None]
    T = (tg[ti] * b).sum(1); sh = sid[ti[:, 0]]
    W = np.sign(T[:, 3:]); T = T[:, :3]; T -= N * (T * N).sum(-1, keepdims=True); T /= np.maximum(length(T)[:, None], 1e-9)
    B = np.cross(N, T) * W
    G = np.zeros_like(P); ao = np.zeros(len(P)); cav = np.zeros(len(P))
    for i, s in enumerate(shells):
        k = sh == i
        if not k.any(): continue
        p = P[k]
        f0 = getattr(s[1], 'face', s[1]); g = (lambda q, f=f0, j=s[0]: f(q) + fine(q, j)) if fine else f0        # a sheet has a face of its own: a thin thing is on both sides of itself
        e = 2.2e-4 * detail
        G[k] = np.stack([chunked(lambda q: g(q + e * np.eye(3)[a]) - g(q - e * np.eye(3)[a]), p) for a in range(3)], -1)
        cav[k] = chunked(lambda q: g(q), p + N[k] * 1.2e-3 * detail) / (1.2e-3 * detail)
    G /= np.maximum(length(G)[:, None], 1e-9)
    bad = (G * N).sum(-1) < .25; G[bad] = N[bad]
    # occlusion is smooth, so the per-vertex version is enough
    av = ambient(allsdf, v, n, ao_scale); ao = (av[ti] * b[..., 0]).sum(1)
    got = paint(P, N, ao, clamp(cav, 0, 2), sh); col, rough = got[:2]; third = got[2] if len(got) > 2 else np.zeros_like(ao)
    def tex(vals, ch):
        im = np.zeros((size, size, ch), np.float32); im[m] = vals; return dilate(im, m)
    os.makedirs(OUT, exist_ok=True)
    save_png(os.path.join(OUT, name + '_a.png'), tex(col, 3))
    for other, f in more.items(): save_png(os.path.join(OUT, other + '_a.png'), tex(f(P, N, ao, clamp(cav, 0, 2), sh)[0], 3))        # the same shape in other colours
    ts = np.stack([(G * T).sum(-1), (G * B).sum(-1), (G * N).sum(-1)], -1)
    save_png(os.path.join(OUT, name + '_n.png'), tex(ts * .5 + .5, 3) )
    save_png(os.path.join(OUT, name + '_r.png'), tex(np.stack([ao, rough, third], -1), 3))
    skinning = None
    if bones:
        skinning = weights(v, bones, sid) if weights else skin(v, bones, sigma)
    write_glb(name, v, t, n, tg, uv, bones, skinning)
    print(f'{name}: {len(v)} verts, {len(t)} tris, {size}px, {100 * m.mean():.0f}% of the texture used')

def write_glb(name, v, t, n, tg, uv, bones=None, skinning=None):
    buf, views, acc = b'', [], []
    def put(a, comp, typ, target=None, norm=False, mm=False):
        nonlocal buf
        buf += b'\0' * (-len(buf) % 4)
        views.append({'buffer': 0, 'byteOffset': len(buf), 'byteLength': a.nbytes, **({'target': target} if target else {})})
        buf += a.tobytes()
        d = {'bufferView': len(views) - 1, 'componentType': comp, 'count': len(a), 'type': typ}
        if norm: d['normalized'] = True
        if mm: d['min'], d['max'] = a.min(0).tolist(), a.max(0).tolist()
        acc.append(d); return len(acc) - 1
    at = {'POSITION': put(v.astype(np.float32), 5126, 'VEC3', 34962, mm=True), 'NORMAL': put(n.astype(np.float32), 5126, 'VEC3', 34962),
          'TANGENT': put(tg.astype(np.float32), 5126, 'VEC4', 34962), 'TEXCOORD_0': put(uv.astype(np.float32), 5126, 'VEC2', 34962)}
    g = {'asset': {'version': '2.0', 'generator': 'sculpt.py'}, 'scene': 0}
    nodes = []
    if bones:
        idx, w = skinning
        at['JOINTS_0'] = put(idx.astype(np.uint8), 5121, 'VEC4', 34962)
        q = np.floor(w * 255).astype(int); q[:, 0] += 255 - q.sum(-1)
        at['WEIGHTS_0'] = put(q.astype(np.uint8), 5121, 'VEC4', 34962, norm=True)
    ix = put(t.astype(np.uint16 if len(v) < 65536 else np.uint32).reshape(-1), 5123 if len(v) < 65536 else 5125, 'SCALAR', 34963)
    g['meshes'] = [{'name': name, 'primitives': [{'attributes': at, 'indices': ix}]}]
    if bones:
        nodes.append({'name': 'mesh', 'mesh': 0, 'skin': 0})
        for i, bn in enumerate(bones):
            pa = np.asarray(bones[bn['p']]['a']) if bn['p'] >= 0 else np.zeros(3)
            nd = {'name': bn['n'], 'translation': (np.asarray(bn['a']) - pa).tolist()}
            ch = [j + 1 for j, o in enumerate(bones) if o['p'] == i]
            if ch: nd['children'] = ch
            nodes.append(nd)
        ib = np.tile(np.eye(4, dtype=np.float32), (len(bones), 1, 1))
        for i, bn in enumerate(bones): ib[i, 3, :3] = -np.asarray(bn['a'])          # column-major translation
        g['skins'] = [{'joints': list(range(1, len(bones) + 1)), 'skeleton': 1, 'inverseBindMatrices': put(ib.reshape(-1, 16), 5126, 'MAT4')}]
        g['scenes'] = [{'nodes': [0, 1]}]
    else:
        nodes.append({'name': 'mesh', 'mesh': 0}); g['scenes'] = [{'nodes': [0]}]
    g.update(nodes=nodes, accessors=acc, bufferViews=views, buffers=[{'byteLength': len(buf)}])
    js = json.dumps(g, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4); buf += b'\0' * (-len(buf) % 4)
    with open(os.path.join(OUT, name + '.glb'), 'wb') as fh:
        fh.write(struct.pack('<4sII', b'glTF', 2, 28 + len(js) + len(buf)) + struct.pack('<I4s', len(js), b'JSON') + js + struct.pack('<I4s', len(buf), b'BIN\0') + buf)

def join(parts):
    v, t, n, c, o = [], [], [], [], 0
    for pv, pt, pn, pc in parts:
        v.append(pv); t.append(pt + o); n.append(pn); c.append(pc); o += len(pv)
    return np.concatenate(v), np.concatenate(t), np.concatenate(n), np.concatenate(c)
