#!/usr/bin/env python3
"""Grandmother's shawl round a dummy that is far too small for it ("No Strings Attached"). It hangs on him the way he stands, so it is made round a dump of him
(clip_dump.gd: doll_dummy, 1.5 high, standing): build_doll_shawl.py <dump>"""
import sys, numpy as np
from scipy.ndimage import map_coordinates, gaussian_filter1d
from sculpt import *
from build_people import step
from build_gran import _cut, wool, stitch
from clip_check import read
Y0, Y1, NY, NT = .50, 1.215, 72, 180
def around():
    v = []
    for n, p, t, w, b in read(sys.argv[1]):
        if 'dummy' not in n: continue
        a, b_, c = (p[t[:, i]] for i in range(3))
        for i in np.linspace(0, 1, 7):
            for j in np.linspace(0, 1 - i, 5): v.append(a + (b_ - a) * i + (c - a) * j)
    v = np.concatenate(v); th = np.linspace(-np.pi, np.pi, NT, endpoint=False); d = np.stack([np.sin(th), np.cos(th)], 1); R = np.zeros((NY, NT)); ys = np.linspace(Y0, Y1, NY)
    for i, y in enumerate(ys):
        q = v[np.abs(v[:, 1] - y) < .012][:, [0, 2]] - V(0, -.004); q = q[np.abs(q[:, 0]) < .30]
        h = (q @ d.T).max(0) if len(q) else np.zeros(NT)                                    # how far he goes in every direction: cloth is drawn straight across the hollows
        R[i] = np.min([h[(np.arange(NT) + k) % NT] / np.cos(2 * np.pi * k / NT) for k in range(-40, 41)], 0)
    top = np.interp(ys, (1.13, 1.175, 1.215), (0, .092, .084)); R = np.where((ys > 1.16)[:, None], np.maximum(np.minimum(R, .100), top[:, None]), R)
    for i in range(NY - 2, -1, -1): R[i] = np.maximum(R[i], R[i + 1] - .20 * (ys[1] - ys[0]))                 # and it hangs down from the widest place
    R = gaussian_filter1d(gaussian_filter1d(R, 3.0, axis=1, mode='wrap'), 1.6, axis=0, mode='nearest'); return R + .016
R = around()
def edge(p): a = np.abs(np.arctan2(p[..., 0], p[..., 2] - .004)); return .575 + .30 * step(2.9, .6, a)                # the point of it is down his back
def out(p):
    x, y, z = p[..., 0], p[..., 1], p[..., 2] - .004; th = np.arctan2(x, z); i = (y - Y0) / (Y1 - Y0) * (NY - 1); j = (th + np.pi) / (2 * np.pi) * NT; r = map_coordinates(np.concatenate([R, R[:, :2]], 1), [np.clip(np.ravel(i), 0, NY - 1), np.ravel(j)], order=1, mode='nearest').reshape(x.shape)
    low = step(1.10, .70, y); return np.hypot(x, z) - r - low * (.012 + .013 * np.sin(th * 13 + 2.0 * np.sin(th * 3) + 3 * y)) - .004 * noise(p * 14)
def shawl(p): return smax(np.abs(out(p)) * .9 - .0052, np.maximum(edge(p) - p[..., 1], p[..., 1] - 1.205 - .008 * np.sin(np.arctan2(p[..., 0], p[..., 2]) * 5)), .004)
def tassels(p): y = p[..., 1]; th = np.arctan2(p[..., 0], p[..., 2] - .004); e = edge(p); return smax(smax(np.abs(out(p) + .002 * np.sin(th * 31)) * .9 - .0042, np.maximum(e - .062 + .008 * np.sin(th * 47) - y, y - e - .004), .003), -.0028 * 1.2 - .0045 * np.sin(th * 74), .003)
sh = [_cut(0, shawl, (-.40, .52, -.32), (.40, 1.23, .36), .0052, 9000), _cut(1, tassels, (-.40, .48, -.32), (.40, .92, .36), .0046, 6000)]
def outer(s): k, f, v, t, n = s; t = t[(out(v)[t] > -.001).all(1)]; u, i = np.unique(t, return_inverse=True); return k, f, v[u], i.reshape(-1, 3), n[u]          # one sheet, seen from both sides: two of them so close together would come through each other
sh = [outer(s) for s in sh]
def fine(p, k): return stitch(p) * .0012 + (noise(p * 500) - .5) * .0010
def paint(p, n, ao, cav, s): return wool(p, ao, cav)
bake('doll_shawl', sh, 1024, paint, fine, ao_scale=1.3, detail=1.0)
