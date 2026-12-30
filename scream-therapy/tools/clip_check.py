#!/usr/bin/env python3
"""What cuts into what: python3 tools/clip_check.py <file from clip_dump.gd> [least depth in mm, 4] [+name ...] [-name ...]
Every edge of one thing is sent through the faces of every other thing near it. Where edges come through, that thing is cut in two there, and the piece that lies behind the other's surface is measured: its farthest corner says how deep it goes.
+name: only pairs with that name in one of them. -name: leave out things with that name. Dolls and people are also checked against themselves: a hand in their own skirt counts, an elbow does not."""
import sys, struct, re
import numpy as np
from embreex import rtcore_scene
from embreex.mesh_construction import TriangleMesh
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
NEXT = {('handL', 'foreL'), ('foreL', 'armL'), ('armL', 'chest'), ('handR', 'foreR'), ('foreR', 'armR'), ('armR', 'chest'), ('chest', 'neck'), ('neck', 'head'), ('head', 'jaw'), ('chest', 'head'), ('hips', 'chest'), ('hips', 'thighL'), ('hips', 'thighR'), ('thighL', 'shinL'), ('thighR', 'shinR'), ('shinL', 'footL'), ('shinR', 'footR'), ('neck', 'jaw'), ('thighL', 'thighR'), ('armL', 'neck'), ('armR', 'neck'), ('hips', 'shinL'), ('hips', 'shinR')}

def read(path):
    b = open(path, 'rb').read(); o = 0; out = []
    def u32(): nonlocal o; v = struct.unpack_from('<I', b, o)[0]; o += 4; return v
    def text(): nonlocal o; n = u32(); t = b[o:o + n].decode(); o += n; return t
    while o < len(b):
        name = text(); n = u32(); v = np.frombuffer(b, '<f4', n * 3, o).reshape(-1, 3).astype(float); o += n * 12; n = u32(); t = np.frombuffer(b, '<i4', n, o).reshape(-1, 3); o += n * 4; n = u32(); way = np.frombuffer(b, '<i4', n, o); o += n * 4; bones = text().split(','); out.append((name, v, t, way, bones))
    return out
class Thing:
    """Its corners welded together. Godot's faces turn clockwise, so the way out is the other way round."""
    def __init__(s, name, v, t):
        _, i, same = np.unique(np.round(v, 5), axis=0, return_index=True, return_inverse=True); v, t = v[i], same.ravel()[t]; t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 2] != t[:, 0])]; ix, t = np.unique(t, return_inverse=True); v = v[ix]; t = t.reshape(-1, 3)
        f = -np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); a = np.linalg.norm(f, axis=1); k = a > 1e-12; s.name, s.v, s.t = name, v, t[k]; s.n = f[k] / a[k][:, None]; s.a = a[k] / 2; s.lo, s.hi = (v.min(0), v.max(0)) if len(v) else (np.ones(3), -np.ones(3)); s._sc = s._e = s._k = None
    def scene(s):
        if s._sc is None: s._sc = rtcore_scene.EmbreeScene(); TriangleMesh(s._sc, s.v[s.t].astype(np.float32))
        return s._sc
    def edges(s):
        if s._e is None: s._e = np.unique(np.sort(s.t[:, [[0, 1], [1, 2], [2, 0]]].reshape(-1, 2), 1), axis=0)
        return s._e
    def skin(s, lo, hi):
        """Points all over the part of it in that box, a few millimetres apart."""
        c = s.v[s.t]; k = np.nonzero((c.min(1) < hi + .06).all(1) & (c.max(1) > lo - .06).all(1))[0]; g = np.random.RandomState(1); m = np.minimum(np.ceil(s.a[k] / (.004 ** 2)).astype(int), 6000); i = np.repeat(k, m); r = g.uniform(size=(len(i), 2)); q = np.sqrt(r[:, 0]); w = np.stack([1 - q, q * (1 - r[:, 1]), q * r[:, 1]], 1); return cKDTree((c[i] * w[..., None]).sum(1))
def cut(A, B, lo, hi):
    """Where edges of A come through B, and how deep the pieces behind it go."""
    E = A.edges(); p, q = A.v[E[:, 0]], A.v[E[:, 1]]; k = np.nonzero((np.minimum(p, q) < hi).all(1) & (np.maximum(p, q) > lo).all(1))[0]
    if not len(k): return np.zeros((0, 3)), 0.
    p, q = p[k], q[k]; d = q - p; L = np.linalg.norm(d, axis=1); d = d / L[:, None]; f32 = lambda x: np.ascontiguousarray(x, np.float32); marks = []; spots = None; hit = np.zeros(len(k), bool)
    for s_, (o, w, at) in enumerate(((p, d, 0), (q, -d, 1))):
        r = B.scene().run(f32(o), f32(w), dists=f32(L), output=True); h = (r['primID'] >= 0) & (r['tfar'] > 2e-5) & (r['tfar'] < L - 2e-5); i = np.nonzero(h)[0]; hit |= h; front = np.einsum('ij,ij->i', -w[i], B.n[r['primID'][i]]) > 0; marks.append((E[k[i], at], np.where(front, 1, -1)))
        if s_ == 0: spots = o[i] + w[i] * r['tfar'][i][:, None]
    if not hit.any(): return np.zeros((0, 3)), 0.
    keep = np.ones(len(E), bool); keep[k[hit]] = False; n = len(A.v); c = connected_components(coo_matrix((np.ones(keep.sum()), (E[keep, 0], E[keep, 1])), (n, n)), False)[1]; m = np.zeros(c.max() + 1)
    for v, s_ in marks: np.add.at(m, c[v], s_)
    bad = np.nonzero(m < 0)[0]; inn = np.isin(c, bad)
    if not inn.any(): return spots, 0.
    v = A.v[inn]; v = v[((v > B.lo - .001) & (v < B.hi + .001)).all(1)]
    return spots, float(B.skin(v.min(0), v.max(0)).query(v)[0].max()) if len(v) else 0.
def main():
    a = sys.argv[1:]; only = [x[1:] for x in a if x[0] == '+']; less = [x[1:] for x in a if x[0] == '-']; a = [x for x in a if x[0] not in '+-']; least = float(a[1]) if len(a) > 1 else 4.; whole, parts = {}, {}
    def tidy(n): L = [q for q in n.split('#')[0].replace('/Skeleton3D', '').split('/') if q and q != 'root']; k = [q for q in L if not q.startswith('@') and q != 'mesh']; return '/'.join(k + ([L[-1].replace('MeshInstance3D', '')] if L[-1].startswith('@') and (len(k) < 2) else [])) or n.split('/')[-1]
    for name, v, t, way, bones in read(a[0]):
        if any(q in name for q in less) or not len(t): continue
        b = tidy(name); whole.setdefault(b, []).append((v, t))
        if len(way):
            L = np.array(bones)[way][t]
            for x in dict.fromkeys(L[:, 0]): k = (L == x).all(1); parts.setdefault(b, {}).setdefault(x, []).append((v, t[k])) if k.any() else None
    def join(name, L): o = np.cumsum([0] + [len(q[0]) for q in L]); return Thing(name, np.concatenate([q[0] for q in L]), np.concatenate([q[1] + i for q, i in zip(L, o)]))
    W = [join(n, L) for n, L in whole.items()]; bad = []; pairs = [(x, y, '') for i, x in enumerate(W) for y in W[i + 1:]]
    for f, P in parts.items(): B = {b: join(f'{f}|{b}', L) for b, L in P.items()}; K = list(B); pairs += [(B[x], B[y], 'itself') for i, x in enumerate(K) for y in K[i + 1:] if (x, y) not in NEXT and (y, x) not in NEXT]
    n = 0
    for x, y, own in pairs:
        if only and not any(q in x.name or q in y.name for q in only): continue
        lo, hi = np.maximum(x.lo, y.lo), np.minimum(x.hi, y.hi)
        if (lo > hi).any(): continue
        n += 1; (p1, d1), (p2, d2) = cut(x, y, lo, hi), cut(y, x, lo, hi); p = np.concatenate([p1, p2]); d = max(d1, d2) * 1000
        if len(p) > 2 and d >= least: bad.append((d, np.linalg.norm(p.max(0) - p.min(0)) * 1000, len(p), x.name, y.name, own, p.mean(0)))
    print(f'{len(W)} things, {n} pairs near each other, {len(bad)} cut deeper than {least:g} mm')
    for d, size, m, x, y, own, c in sorted(bad, key=lambda q: -q[0])[:70]: print(f'{d:6.1f} mm deep {size:5.0f} mm long {m:5d} cuts  {x}  <->  {y}  at ({c[0]:.2f}, {c[1]:.2f}, {c[2]:.2f})')
if __name__ == '__main__': main()
