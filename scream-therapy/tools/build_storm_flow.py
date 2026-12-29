#!/usr/bin/env python3
"""Which way water runs over the basement floor of "It Never Rains...". The slab has settled: it has dips and cracks and leans a little. Two maps of when the first of it gets anywhere (from the drain and the joints of the walls; from the foot of the stairs), and one of how high the floor is, so that the low places fill first. And how far it is to anything solid at the height the water gets to, so that nothing floats through the stairs.
Usage: python3 tools/build_storm_flow.py <out>   and then: godot --headless --path . -s tools/build_storm_flow.gd -- <out>"""
import json, os, struct, sys
import numpy as np
from scipy.ndimage import gaussian_filter as G, zoom, binary_closing, binary_fill_holes, distance_transform_edt as edt
from skimage.graph import MCP_Geometric
from skimage.draw import line as draw
X0, X1, Z0, Z1 = -2.40, 1.85, -3.70, 1.50; W, H = 340, 416; CELL = (X1 - X0) / W
def noise(cell, seed): r = np.random.RandomState(seed); a = r.rand(int(H * CELL / cell) + 4, int(W * CELL / cell) + 4); z = zoom(a, cell / CELL, order=3)[:H, :W]; return (z - z.mean()) / z.std()
def at(x, z): return int(np.clip((z - Z0) / CELL, 0, H - 1)), int(np.clip((x - X0) / CELL, 0, W - 1))
def solid(lo=.10, hi=1.10, names=('stairs', 'post', 'props', 'laundry', 'bench', 'shelf', 'heater', 'behind')):
    """Distance to whatever stands there between those two heights, below 0 inside it."""
    b = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'art', 'storm_cellar.glb'), 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); data = b[28 + n:]; pad = 40; full = np.zeros((H + 2 * pad, W + 2 * pad), bool); r = np.random.RandomState(1)
    def acc(k): a = j['accessors'][k]; v = j['bufferViews'][a['bufferView']]; t = {5126: np.float32, 5125: np.uint32, 5123: np.uint16}[a['componentType']]; c = {'SCALAR': 1, 'VEC3': 3}[a['type']]; return np.frombuffer(data, t, a['count'] * c, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, c)
    for q in j['nodes']:
        if q.get('name') not in names: continue
        one = np.zeros_like(full)
        for m in j['meshes'][q['mesh']]['primitives']:
            v = acc(m['attributes']['POSITION']) + np.array(q.get('translation', [0, 0, 0])); t = v[acc(m['indices'])[:, 0].reshape(-1, 3).astype(int)]; area = np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1) / 2; k = np.maximum((area / .010 ** 2 * 2).astype(int), 3); i = np.repeat(np.arange(len(t)), k); u = r.rand(len(i), 2); f = u.sum(1) > 1; u[f] = 1 - u[f]; at_ = t[i, 0] + (t[i, 1] - t[i, 0]) * u[:, :1] + (t[i, 2] - t[i, 0]) * u[:, 1:]
            at_ = at_[(at_[:, 1] > lo) & (at_[:, 1] < hi)]; a = ((at_[:, 2] - Z0) / CELL).astype(int) + pad; c = ((at_[:, 0] - X0) / CELL).astype(int) + pad; ok = (a >= 0) & (a < full.shape[0]) & (c >= 0) & (c < full.shape[1]); one[a[ok], c[ok]] = True
        if q['name'] == 'props': a, c = np.where(one); one[a.min():a.max() + 1, c.min():c.max() + 1] = True          # shelves: nothing gets in between the legs
        full |= binary_fill_holes(binary_closing(one, np.ones((3, 3)), iterations=24 if q['name'] == 'heater' else 9))
    full[:pad] = full[-pad:] = True; full[:, :pad] = full[:, -pad:] = True; d = (edt(~full) - edt(full)) * CELL; return d[pad:-pad, pad:-pad]
def main():
    zz, xx = np.mgrid[0:H, 0:W].astype(float); x = X0 + (xx + .5) * CELL; z = Z0 + (zz + .5) * CELL
    h = .0055 * noise(1.15, 3) + .0030 * noise(.42, 8) + .0011 * noise(.13, 5) + .0004 * noise(.05, 6) - .0030 * (z + 1.1) / 2.6 + .0026 * (x + .3) / 2.1            # it leans to where you stand
    h -= .0075 * np.exp(-((x - .78) ** 2 + (z + 1.32) ** 2) / .16 ** 2)                                                                                             # round the drain
    r = np.random.RandomState(2); crack = np.zeros((H, W))
    for a, b in (((.78, -1.32), (-.1, .35)), ((-.1, .35), (-1.3, .75)), ((-.1, .35), (.5, 1.45)), ((.78, -1.32), (-.95, -2.35)), ((-.95, -2.35), (-2.35, -1.6)), ((.78, -1.32), (1.80, -.70)), ((-.95, -2.35), (-.9, -3.6))):
        n = 16; p = np.stack([np.linspace(a[0], b[0], n), np.linspace(a[1], b[1], n)], 1); p[1:-1] += np.cumsum(r.normal(0, .030, (n - 2, 2)), 0) * np.sin(np.linspace(0, np.pi, n - 2))[:, None]
        for q, w in zip(p, p[1:]): i, j = draw(*at(*q), *at(*w)); crack[i, j] = 1
    h = h - .0065 * np.clip(G(crack, 1.1) * 3, 0, 1); h -= h.mean()
    run = h - G(h, .16 / CELL); cost = np.exp(np.clip(run / .00135 + h / .0075, -3.6, 3.2)) + .02; cost /= np.median(cost)          # it runs along whatever is lower than what is next to it
    def reach(sources):
        t = np.full((H, W), 1e9)
        for q, late in sources: c, _ = MCP_Geometric(cost).find_costs([at(*q)]); t = np.minimum(t, c * CELL + late)
        o = np.argsort(t.ravel()); q = np.empty(o.size); q[o] = np.linspace(0, 1, o.size); return G(q.reshape(H, W), .8)          # as the part of the floor that is wet by then
    joints = [((1.82, z_), l) for z_, l in ((-2.1, .30), (-1.75, .42))] + [((x_, -3.67), l) for x_, l in ((.95, .50), (1.35, .62), (-1.7, .7))] + [((-2.37, .6), .8)]
    a = reach([((.78, -1.32), 0.)] + joints); b = reach([((x_, -.74), .0) for x_ in np.linspace(-.55, .25, 9)]); d = solid(); np.stack([a, b, h, d], -1).astype(np.float16).tofile(sys.argv[1] + '.flow'); d[2::4, 2::4].astype(np.float32).tofile(sys.argv[1] + '.solid'); print('solid', d[2::4, 2::4].shape, (d < 0).mean().round(3)); print(W, H, 'drain', a.max().round(2), np.median(a).round(2), 'stairs', b.max().round(2), 'floor', h.min().round(4), h.max().round(4))
    if len(sys.argv) > 2:
        from PIL import Image
        f = [np.clip((t - a) / .004, 0, 1) for t in (.04, .10, .2, .35, .55, .8)] + [np.clip((l - h) / .002, 0, 1) for l in (-.010, .003)] + [d < 0, np.clip(d / .5, 0, 1)]; Image.fromarray((np.concatenate([np.pad(np.asarray(q, float), 3, constant_values=.5) for q in f], 1) * 255).astype(np.uint8)).save(sys.argv[2])
main()
