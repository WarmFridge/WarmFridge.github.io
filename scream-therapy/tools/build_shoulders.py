#!/usr/bin/env python3
"""Sets the sleeves of the gowns in where a tailor would: from the top of the shoulder down to the arm pit. Everything of the gown beyond that seam goes in under the sleeve, and no longer goes along with the arm.
Changes art/gown.glb where it lies (once), makes art/apron.glb again, and writes where the seam runs for tools/build_shoulder_seam.gd, which adds it to art/sleeve_poses.res.
Usage: python3 tools/build_shoulders.py seam.bin"""
import os, sys, struct
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from build_morgue_models import raw, bones_of, mark, four, apron, SH
from sculpt import OUT, write_glb
N = 56                                               # threads round, as in the sleeve
f = os.path.join(OUT, 'gown.glb'); (v, n, tg, uv, idx, w, t), j = raw(f); first = j.get('extras', {}).get('collar', len(v))
seam_x = lambda s: .146 - .030 * s                   # s: the sine of the way round, 1 at the top. Up there it is further in
st = lambda a, b, z: np.clip((z - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((z - a) / (b - a), 0, 1))
MID = np.array([SH[1] - .006, SH[2]])
if 'shoulders' not in j.get('extras', {}):
    np.savez(os.path.join(os.path.dirname(sys.argv[1]) or '.', 'gown_before.npz'), v=v, idx=idx, w=w)
    from embreex import rtcore_scene as rs; from embreex.mesh_construction import TriangleMesh
    sc = rs.EmbreeScene(); TriangleMesh(sc, v[t].astype(np.float32)); a = np.arange(N) / N * 2 * np.pi; d = np.stack([0 * a, np.sin(a), -np.cos(a)], 1); ring = []
    for dx in (-.012, 0., .012):                     # the surface just before the seam, on it, and just after
        o = np.stack([seam_x(np.sin(a)) + dx, np.full(N, MID[0]), np.full(N, MID[1])], 1); h = sc.run(o.astype(np.float32), d.astype(np.float32), query='DISTANCE'); h = np.minimum(np.where(h > .5, np.nan, h), .098); h = np.where(np.isnan(h), np.nanmean(h), h)
        for _ in range(3): h = (np.roll(h, 1) + 2 * h + np.roll(h, -1)) / 4
        ring.append(o + d * h[:, None])
    way = ring[2] - ring[0]; way /= np.linalg.norm(way, axis=1)[:, None]; P = ring[1] + d * .0022; print('ring', P.min(0).round(3), P.max(0).round(3))
    names = [q['name'] for q in j['nodes'][1:]]; W = np.zeros((len(v), len(names)))
    for q in range(4): np.add.at(W, (np.arange(len(v)), idx[:, q]), w[:, q])
    q = v.copy(); gone = np.zeros(len(v), bool)
    for s, k in ((1, 'L'), (-1, 'R')):
        x, y, z = v[:, 0] * s, v[:, 1] - MID[0], v[:, 2] - MID[1]; r = np.hypot(y, z); body = (x > 0) & (x < .23) & (v[:, 1] > 1.05); A, C = names.index('arm' + k), names.index('clav' + k); near = body & (v[:, 1] > 1.30)
        W[body, C] += W[body, A]; W[body, A] = 0     # it is sewn to the body now, not to the arm
        chest = names.index('chest'); low = st(1.42, 1.32, v[:, 1]) * body; W[:, chest] += W[:, C] * low; W[:, C] *= 1 - low
        past = np.clip(x - seam_x(np.clip(y / np.maximum(r, .01), -1, 1)), 0, None); side = near & ((r < .105) | (x > .186)); m = side & (past > 0); gone |= side & (past > .002); g = 1 - .46 * st(-.001, .009, past); q[m, 1] = (MID[0] + y * g)[m]; q[m, 2] = (MID[1] + z * g)[m]; q[m, 0] = (s * (x - past * .55))[m]
    t = t[~gone[t].all(1)]; used = np.unique(t); to = np.full(len(v), -1); to[used] = np.arange(len(used)); t = to[t]; first = int((used < first).sum()); print('gown', len(v), '->', len(used), 'points,', len(t), 'triangles')        # what is wholly under the sleeve is not needed
    i4, w4 = four(W[used]); write_glb('gown', q[used], t, n[used], tg[used], uv[used], bones_of(j), (i4, w4)); mark('gown', collar=first, shoulders=1); np.savez(os.path.join(os.path.dirname(sys.argv[1]) or '.', 'seam.npz'), P=P, way=way)
    # how much of each point of the seam goes with the collar bone, the rest with the chest
clav = st(1.32, 1.42, (Q := np.load(os.path.join(os.path.dirname(sys.argv[1]) or '.', 'seam.npz')))['P'][:, 1]); P, way = Q['P'], Q['way']
C = v[:first]; from scipy.spatial import cKDTree
(v2, *_), j2 = raw(f); names = [q['name'] for q in j2['nodes'][1:]]; (v2, n2, _, _, i2, w2, _), _ = raw(f); D, near = cKDTree(v2[:first]).query(P, k=6); share = np.zeros(N)
for a in range(6):
    for q in range(4): share += np.where(i2[near[:, a], q] == names.index('clavL'), w2[near[:, a], q], 0) / 6
local = np.stack([P[:, 0] - SH[0], -(P[:, 2] - SH[2]), P[:, 1] - SH[1]], 1); lw = np.stack([way[:, 0], -way[:, 2], way[:, 1]], 1); s = np.sin(np.arange(N) / N * 2 * np.pi)
lit = .42 + .58 * st(-.75, .35, s); data = np.stack([np.c_[local, share], np.c_[lw, lit]]).astype('<f2'); open(sys.argv[1], 'wb').write(data.tobytes()); print('collar bone share', share.round(2)[::7]); apron(False)
