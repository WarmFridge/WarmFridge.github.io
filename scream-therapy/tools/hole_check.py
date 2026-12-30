#!/usr/bin/env python3
"""Where you can look through something: python3 tools/hole_check.py <file from clip_dump.gd> x,y,z [x,y,z ...] [rays=200000] [-name ...]
From every eye given, rays go out in all directions. A ray that first meets the back of a face sees a hole there, because the game does not draw backs. Things with both sides drawn count as solid, and what is made to be looked through is left out."""
import sys
import numpy as np
from embreex import rtcore_scene
from embreex.mesh_construction import TriangleMesh
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from clip_check import read
def main():
    a = sys.argv[1:]; eyes = [np.array([float(q) for q in x.split(',')]) for x in a[1:] if ',' in x]; n = int(next((x[5:] for x in a if x.startswith('rays=')), 200000)); less = [x[1:] for x in a[1:] if x[0] == '-' and ',' not in x]; tris, who, both, names = [], [], [], []
    for name, v, t, way, bones in read(a[0]):
        kind = name.split('#')[-1].lstrip('0123456789'); short = '/'.join(q for q in name.split('#')[0].split('/') if q and q != 'root')
        if not len(t) or 't' in kind or any(q in name for q in less): continue
        c = v[t]; c = c[:, ::-1] if ('m' in kind) != ('f' in kind) else c; tris.append(c); who.append(np.full(len(t), len(names))); both.append(np.full(len(t), 's' in kind)); names.append(short + (' (moved by its shader)' if 'v' in kind else ''))
    tris, who, both = np.concatenate(tris), np.concatenate(who), np.concatenate(both); N = -np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0]); sc = rtcore_scene.EmbreeScene(); TriangleMesh(sc, tris.astype(np.float32))
    i = np.arange(n) + .5; ph = np.arccos(1 - 2 * i / n); th = np.pi * (1 + 5 ** .5) * i; d = np.stack([np.cos(th) * np.sin(ph), np.cos(ph), np.sin(th) * np.sin(ph)], 1).astype(np.float32); found = {}
    for e in eyes:
        r = sc.run(np.tile(e.astype(np.float32), (n, 1)), d, output=True); p = r['primID']; hit = p >= 0; back = hit & ~both[p] & (np.einsum('ij,ij->i', N[p], d) > 0)
        at = e + d * r['tfar'][:, None]; back &= r['tfar'] < 60
        for w in np.unique(who[p[back]]):                                                # neighbours in the sky of this eye, about 3 degrees apart at most
            k = np.nonzero(back & (who[p] == w))[0]; q = at[k]; cell = np.floor(np.c_[th[k] % (2 * np.pi) / .052 * np.maximum(np.sin(ph[k]), .05), ph[k] / .052]).astype(int); u, g = np.unique(cell, axis=0, return_inverse=True); g = g.ravel(); near = cKDTree(u).query_pairs(1.5, output_type='ndarray'); c = connected_components(coo_matrix((np.ones(len(near)), (near[:, 0], near[:, 1])), (len(u), len(u))), False)[1][g]
            for g in range(c.max() + 1): z = q[c == g]; m = z.mean(0); found.setdefault((w, *np.round(m / .12).astype(int)), []).append((len(z), e, m, z.max(0) - z.min(0)))
    m = {w: max(L, key=lambda x: x[0]) for w, L in found.items()}; m = {w: x for w, x in m.items() if x[0] >= 4}; print(f'{len(names)} things, {len(eyes)} eyes, {len(m)} places with holes')
    for (w, *_), (k, e, q, s) in sorted(m.items(), key=lambda x: -x[1][0])[:40]: print(f'{k / n * 41253:8.1f} square degrees  {names[w][-74:]}  at ({q[0]:.2f}, {q[1]:.2f}, {q[2]:.2f}), {s[0] * 1000:.0f} x {s[1] * 1000:.0f} x {s[2] * 1000:.0f} mm, seen from ({e[0]:.2f}, {e[1]:.2f}, {e[2]:.2f})')
if __name__ == '__main__': main()
