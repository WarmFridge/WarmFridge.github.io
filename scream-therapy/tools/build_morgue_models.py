#!/usr/bin/env python3
"""Sculpts and paints the cast of "Cold Storage" into ../art.

Usage: python3 tools/build_morgue_models.py [hand hand_raw head_a head_b gown roach foot]
"""
import os, sys
import numpy as np
from sculpt import *

# ---------------------------------------------------------------- hands
# Right hand, palm down, fingers towards -z: the same frame WebXR uses for its hand joints.
J = {
    'wrist': (0, 0, 0),
    'thumb-metacarpal': (-0.024, -0.014, -0.028), 'thumb-phalanx-proximal': (-0.043, -0.021, -0.058),
    'thumb-phalanx-distal': (-0.056, -0.026, -0.089), 'thumb-tip': (-0.064, -0.029, -0.114),
    'index-finger-metacarpal': (-0.017, 0.0, -0.034), 'index-finger-phalanx-proximal': (-0.026, 0.001, -0.095),
    'index-finger-phalanx-intermediate': (-0.029, 0.000, -0.135), 'index-finger-phalanx-distal': (-0.030, -0.003, -0.160), 'index-finger-tip': (-0.030, -0.007, -0.182),
    'middle-finger-metacarpal': (-0.003, 0.001, -0.034), 'middle-finger-phalanx-proximal': (-0.004, 0.003, -0.097),
    'middle-finger-phalanx-intermediate': (-0.004, 0.002, -0.142), 'middle-finger-phalanx-distal': (-0.004, -0.002, -0.171), 'middle-finger-tip': (-0.004, -0.006, -0.194),
    'ring-finger-metacarpal': (0.010, 0.0, -0.033), 'ring-finger-phalanx-proximal': (0.016, 0.001, -0.091),
    'ring-finger-phalanx-intermediate': (0.019, 0.000, -0.132), 'ring-finger-phalanx-distal': (0.020, -0.004, -0.159), 'ring-finger-tip': (0.021, -0.008, -0.181),
    'pinky-finger-metacarpal': (0.021, -0.002, -0.031), 'pinky-finger-phalanx-proximal': (0.034, -0.002, -0.082),
    'pinky-finger-phalanx-intermediate': (0.039, -0.004, -0.114), 'pinky-finger-phalanx-distal': (0.041, -0.007, -0.134), 'pinky-finger-tip': (0.043, -0.010, -0.153),
}
F = {'thumb': ('metacarpal', 'phalanx-proximal', 'phalanx-distal', 'tip')}
for f in ('index', 'middle', 'ring', 'pinky'): F[f] = ('metacarpal', 'phalanx-proximal', 'phalanx-intermediate', 'phalanx-distal', 'tip')
def chain(f): return [J[(f if f == 'thumb' else f + '-finger') + '-' + s] for s in F[f]]
R = {'thumb': (.0150, .0118, .0102, .0070), 'index': (.0110, .0104, .0088, .0077, .0058), 'middle': (.0110, .0106, .0090, .0079, .0060),
     'ring': (.0105, .0100, .0085, .0074, .0057), 'pinky': (.0100, .0088, .0073, .0064, .0050)}

def lerp(a, b, t): return tuple(np.asarray(a) * (1 - t) + np.asarray(b) * t)
def off(a, *d): return tuple(np.asarray(a) + np.asarray(d))

def hand_sdf(p, glove=False):
    # forearm stub and palm
    d = ellipsoid(p, (0.001, -0.001, 0.030), (0.0265, 0.0195, 0.075))
    d = smin(d, capsule(p, (0.0, 0, 0.01), (0.0, 0, 0.13), 0.0, 0.0) - (0.0205 + 0.004 * clamp(np.abs(p[..., 0]) / 0.02, 0, 1)), 0.012)
    d = smin(d, ellipsoid(p, (0.001, -0.006, -0.055), (0.0400, 0.0145, 0.050)), 0.014)
    for f in ('index', 'middle', 'ring', 'pinky'):
        c, r = chain(f), R[f]
        d = smin(d, capsule(p, off(c[0], 0, -.002, 0), off(c[1], 0, -.003, .006), .0115, r[1] * 1.02), 0.010)
    # heel of the hand, thumb pad
    d = smin(d, ellipsoid(p, (0.024, -0.012, -0.034), (0.0150, 0.0125, 0.033)), 0.012)
    d = smin(d, ellipsoid(p, (-0.025, -0.014, -0.040), (0.0165, 0.0140, 0.030)), 0.014)
    d = smin(d, capsule(p, J['thumb-metacarpal'], J['thumb-phalanx-proximal'], .0150, .0125), 0.012)
    d = smin(d, capsule(p, (-0.034, -0.014, -0.055), (-0.026, -0.004, -0.080), 0.007, 0.007), 0.018)       # web of the thumb
    if not glove:
        for f, k in (('index', -.007), ('middle', -.002), ('ring', .004), ('pinky', .010)):                 # tendons
            c = chain(f)
            d = smin(d, capsule(p, (k, .0125, -.012), off(c[1], 0, .0075, .004), .0026, .0034), 0.008)
    fingers = np.full(p.shape[:-1], 1.0)
    for f in F:
        c, r = chain(f), R[f]
        s = 1 if f != 'thumb' else 1
        g = np.full(p.shape[:-1], 1.0)
        for i in range(s, len(c) - 1):
            g = smin(g, capsule(p, c[i], c[i + 1], r[i] * .95, r[i + 1] * .97), 0.004)
            g = smin(g, sphere(p, off(c[i], 0, .0004, 0), r[i] * .97), 0.005)                               # knuckles
            m = lerp(c[i], c[i + 1], .5)
            g = smin(g, ellipsoid(p, off(m, 0, -r[i] * .20, 0), (r[i] * .86, r[i] * .86, r[i] * 1.5)), 0.006)                             # pads
        end = lerp(c[-2], c[-1], .80)
        g = smin(g, ellipsoid(p, off(end, 0, -.0012, 0), (r[-1] * 1.12, r[-1] * 1.0, .0105)), 0.003)
        if not glove:
            n = lerp(c[-2], c[-1], .92)
            nail = ellipsoid(p, off(n, 0, r[-1] * .62, 0), (r[-1] * .84, .0022, .0068))
            g = smin(g, nail + .0003, .0010)
        fingers = smin(fingers, g, .0022) if f != 'thumb' else np.minimum(fingers, g)
    d = smin(d, fingers, 0.0075)
    if glove:
        cuff = np.exp(-((p[..., 2] - .075) / .004) ** 2) * .0035
        wr = np.sin(p[..., 2] * 420 + 9 * noise(p * 60)) * .0006 * clamp((p[..., 2] + .02) / .05, 0, 1)
        return d - .0012 - cuff + wr
    return d

LINES = ((-.030, -.070, .012, -.050), (-.018, -.084, .034, -.068), (-.022, -.066, -.006, -.020), (.004, -.075, .010, -.030))
def hand_fine(p, _=0):
    d = np.zeros(p.shape[:-1])
    for f in F:
        c, r = chain(f), R[f]
        for i in range(1, len(c) - 1):
            ax = V(*c[i + 1]) - V(*c[i]); ax /= np.linalg.norm(ax)
            q = p - V(*c[i]); z = q @ ax; near = clamp(2.2 - length(q) / r[i], 0, 1)
            top = clamp(q[..., 1] / r[i] * 2 + .3, 0, 1)
            m = near > 0
            if not m.any(): continue
            zz = z[m] - .0022 * (noise(p[m] * V(260, 260, 40)) - .5); wide = .0006 * (noise(p[m] * V(170, 170, 90) + 40) - .5)
            for k in (-.0046, -.0026, -.0009, .0009, .0026, .0046):
                d[m] += near[m] * (.00012 * top[m] + .00007) * np.exp(-((zz - k * 1.1 - (wide if k > 0 else -wide)) / .00036) ** 2)
        n = off(lerp(c[-2], c[-1], .92), 0, r[-1] * .62, 0)
        nail = ellipsoid(p, n, (r[-1] * .84, .0022, .0068))
        d += .00030 * np.exp(-(nail / .00045) ** 2) * clamp((p[..., 1] - n[1] + r[-1] * .5) / .002, 0, 1)
    for x0, z0, x1, z1 in LINES:
        d += .0005 * np.exp(-(capsule(p, (x0, -.021, z0), (x1, -.021, z1), 0.0) / .0013) ** 2) + .00025 * np.exp(-(np.hypot(*segdist(p, x0, z0, x1, z1)) / .0007) ** 2) * (p[..., 1] < -.012)
    d += (noise(p * 1500) - .5) * .00007 + (noise(p * 3300) - .5) * .000035
    d += .00005 * np.exp(-((noise(p * V(620, 620, 340)) - .5) / .07) ** 2) + .00004 * np.exp(-((noise(p * V(980, 980, 700) + 7) - .5) / .08) ** 2)          # the tiny creases skin is made of
    return d
def segdist(p, x0, z0, x1, z1):
    a = np.array([x0, z0]); b = np.array([x1, z1]) - a
    q = p[..., [0, 2]] - a; h = clamp((q @ b) / (b @ b), 0, 1)
    r = q - h[..., None] * b
    return r[..., 0], r[..., 1]

def nail_mask(v):
    m = np.zeros(len(v))
    for f in F:
        c, r = chain(f), R[f]
        n = off(lerp(c[-2], c[-1], .92), 0, r[-1] * .62, 0)
        m = np.maximum(m, clamp(1.6 - length((v - V(*n)) / V(r[-1] * .84, .0060, .0068)), 0, 1))
    return m

def mix(a, b, w): return a * (1 - w[:, None]) + np.asarray(b) * w[:, None]
def ridge(p, w): return np.exp(-((noise(p) - .5) / w) ** 2)

def dead_skin(p, n, ao, cav, red, extra=0):
    """Cold, waterlogged and grubby."""
    big = fbm(p * 28 + 3, 3); mid = fbm(p * 120, 3); hi = noise(p * 900)
    c = mix(np.tile([.655, .560, .500], (len(p), 1)), [.560, .515, .505], clamp((big - .30) * 3, 0, 1))
    c = mix(c, [.455, .365, .415], clamp((fbm(p * 19 + 9, 3) - .47) * 5, 0, .55))              # pooled blood
    c = mix(c, [.600, .385, .365], clamp(red, 0, 1) * .42)
    vein = ridge(p * V(62, 62, 34) + .8 * noise(p * 90)[:, None], .035) * clamp(n[:, 1] * 2, 0, 1) * clamp((p[:, 2] + .10) / .03, 0, 1)
    c = mix(c, [.400, .455, .490], vein * .34)
    c *= (1 + (mid - .45) * .35 + (hi - .5) * .10)[:, None]
    dirt = clamp((fbm(p * 34 + 21, 4) - .46) * 1.5, 0, 1) * .30 + clamp((.93 - cav) * 4, 0, 1) * .55
    c = mix(c, [.205, .165, .125], clamp(dirt, 0, .8))
    return c * (.42 + .58 * ao)[:, None], .56 + .16 * dirt - .08 * vein

def hand():
    f = lambda p: hand_sdf(p)
    v, t = mesh_region(f, (-.085, -.050, -.212), (.066, .040, .118), 0.00130, 9000)
    t, n = orient(f, v, t)
    names = list(J); bones = []
    for i, k in enumerate(names):
        nxt = names[i + 1] if i + 1 < len(names) and k != 'wrist' and 'tip' not in k else None
        b = J[nxt] if nxt else (off(J[k], 0, 0, .10) if k == 'wrist' else off(J[k], 0, -.001, -.004))
        bones.append({'n': k, 'p': -1 if i == 0 else (0 if 'metacarpal' in k else i - 1), 'a': J[k], 'b': b})
    def paint(p, n, ao, cav, sh):
        red = np.zeros(len(p))
        for k, q in J.items():
            if 'wrist' in k or 'metacarpal' in k: continue
            red = np.maximum(red, clamp(1 - length(p - V(*q)) / .015, 0, 1) * (1 if 'tip' in k else .7))
        c, r = dead_skin(p, n, ao, cav, red)
        for f in F:
            ch, rr = chain(f), R[f]
            nc = off(lerp(ch[-2], ch[-1], .92), 0, rr[-1] * .62, 0)
            q = (p - V(*nc)) / V(rr[-1] * .84, .0060, .0068)
            inn = clamp((1.0 - length(q)) * 9, 0, 1) * (n[:, 1] > .1)
            nail = np.tile([.585, .505, .530], (len(p), 1)) * (.9 + .2 * noise(p * V(1800, 300, 120)))[:, None]
            nail = mix(nail, [.70, .64, .60], clamp((-q[:, 2] - .55) * 6, 0, 1))
            nail = mix(nail, [.12, .09, .07], clamp((-q[:, 2] - .74) * 9, 0, 1) * clamp(noise(p * 700) * 1.6, 0, 1))
            c = c * (1 - inn[:, None]) + nail * inn[:, None]; r = r * (1 - inn) + .30 * inn
        for (a, b) in (((-.012, -.040), (.010, -.062)), ((-.008, -.036), (.016, -.057)), ((.020, -.070), (.024, -.050))):     # scrapes
            w = np.exp(-(np.hypot(*segdist(p, a[0], a[1], b[0], b[1])) / .0007) ** 2) * (n[:, 1] > .2) * clamp(noise(p * 500) * 2.2 - .4, 0, 1)
            c = mix(c, [.30, .08, .07], w * .85)
        return c, r
    bake('hand', [(0, f, v, t, n)], 2048, paint, hand_fine, bones, .0075, .35, detail=.6)

def hand_raw():
    """What scratching at steel does to a hand. Colour of the wound, and in alpha how early each spot goes (1 = first). Uses the finished hand."""
    import json, struct
    from PIL import Image
    d = open(os.path.join(OUT, 'hand.glb'), 'rb').read(); jl = struct.unpack('<I', d[12:16])[0]; g = json.loads(d[20:20 + jl]); b = d[28 + jl:]
    def acc(i):
        a = g['accessors'][i]; o = g['bufferViews'][a['bufferView']]; ty = {5126: '<f4', 5123: '<u2', 5125: '<u4'}[a['componentType']]
        k = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]; return np.frombuffer(b, ty, a['count'] * k, o['byteOffset']).reshape(-1, k)
    pr = g['meshes'][0]['primitives'][0]; v = acc(pr['attributes']['POSITION']).astype(float); n = acc(pr['attributes']['NORMAL']).astype(float); uv = acc(pr['attributes']['TEXCOORD_0']).astype(float); t = acc(pr['indices']).reshape(-1, 3).astype(int)
    size = 1024; tri, bar = raster(uv, t, size); m = tri >= 0; ti, w = t[tri[m]], bar[m][..., None]
    p = (v[ti] * w).sum(1); nn = (n[ti] * w).sum(1); under = clamp(.55 - nn[:, 1], 0, 1)                    # the palm side
    early = np.zeros(len(p)); nail = np.zeros(len(p)); run = np.zeros(len(p))
    for f in F:
        c, r = chain(f), R[f]; tip = np.asarray(c[-1]); base = np.asarray(c[1]); ax = (tip - np.asarray(c[-2])); ax /= np.linalg.norm(ax)
        q = p - tip; near = length(q); side = length(p - (np.asarray(c[-2]) + np.outer(((p - np.asarray(c[-2])) @ ax), ax)))
        early = np.maximum(early, clamp(1.08 - near / .026, 0, 1) * (.62 + .38 * under))
        nc = off(lerp(c[-2], c[-1], .92), 0, r[-1] * .62, 0); e = (p - V(*nc)) / V(r[-1] * .84, .0060, .0068); on = clamp((1.15 - length(e)) * 6, 0, 1) * (nn[:, 1] > .05)
        nail = np.maximum(nail, on * clamp((-e[:, 2] + .55) * 1.4 + 1.3 * (noise(p * 900) - .5), 0, 1))
        full = np.asarray(base) - tip; L = np.linalg.norm(full); full /= L; s = q @ full; d2 = length(q - np.outer(s, full))
        run = np.maximum(run, clamp(1 - d2 / (r[1] * 1.7), 0, 1) ** .5 * clamp(1 - s / (L * 1.25), 0, 1))    # what runs down the fingers
    lines = clamp((fbm(p * V(420, 420, 26) + 5, 3) - .47) * 9, 0, 1); spots = fbm(p * 210 + 8, 3)
    order = np.maximum.reduce([early * (.80 + .4 * (spots - .35)), nail * .93, run * lines * .80, .34 * clamp((fbm(p * 90 + 31, 3) - .50) * 7, 0, 1) * under])
    wet = mix(np.tile([.42, .045, .035], (len(p), 1)), [.20, .012, .012], clamp((spots - .38) * 4, 0, 1)); wet = mix(wet, [.62, .20, .16], clamp((noise(p * 1300) - .62) * 5, 0, 1) * (early > .5))
    wet = mix(wet, [.085, .008, .010], nail * .6)
    im = np.zeros((size, size, 4), np.float32); im[m] = np.concatenate([wet, clamp(order, 0, 1)[:, None]], 1); im = dilate(im, m)
    Image.fromarray(np.round(clamp(im, 0, 1) * 255).astype(np.uint8), 'RGBA').save(os.path.join(OUT, 'hand_w.png'), optimize=True); print('hand_w', m.mean())

def hand_glb(path):
    import json, struct
    d = open(path, 'rb').read(); jl = struct.unpack('<I', d[12:16])[0]; g = json.loads(d[20:20 + jl]); b = d[28 + jl:]
    def acc(i):
        a = g['accessors'][i]; o = g['bufferViews'][a['bufferView']]; ty = {5126: '<f4', 5123: '<u2', 5125: '<u4', 5121: 'u1'}[a['componentType']]
        k = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[a['type']]; return np.frombuffer(b, ty, a['count'] * k, o.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, k).copy()
    return g, [acc(i) for i in range(len(g['accessors']))]

def hand_cut(at=.007):
    """Your hand ends just behind the wrist, with a clean flat cut, closed and solid. There is no arm behind it: the game does not know where your elbow is. Run after hand()."""
    import json, struct
    path = os.path.join(OUT, 'hand.glb'); g, A = hand_glb(path); pr = g['meshes'][0]['primitives'][0]; at_ = pr['attributes']; keys = list(at_); X = {k: A[at_[k]] for k in keys}; T = A[pr['indices']].reshape(-1, 3).astype(int)
    if X["POSITION"][:, 2].max() < .06: print('the hand is already cut'); return
    z = X['POSITION'][:, 2]; T = T[(z[T] < at).any(1)]; far = z > at; X['POSITION'][far, 2] = at
    # the open edge: sides that belong to one triangle only. Corners that sit in the same place count as one
    key = {}; same = np.array([key.setdefault(tuple(np.round(q, 6)), len(key)) for q in X['POSITION']]); seen = {}
    for t in T:
        for i in range(3): e = (t[i], t[(i + 1) % 3]); seen.setdefault(tuple(sorted((same[e[0]], same[e[1]]))), []).append(e)
    edge = [e[0] for e in seen.values() if len(e) == 1 and X['POSITION'][e[0][0], 2] > at - .001 and X['POSITION'][e[0][1], 2] > at - .001]
    mid = X['POSITION'][[a for a, _ in edge]].mean(0); add = {k: [] for k in keys}; tri = []; n0 = len(X['POSITION']); rings = 6; UV2 = 'TEXCOORD_1'; keys.append(UV2); X[UV2] = np.stack([np.clip((X['POSITION'][:, 2] + .012) / (at + .012), 0, 1), np.zeros(n0)], 1).astype('<f4'); add[UV2] = []                # y: 1 on the cut, which is plain skin
    for a, c in edge:
        for r in range(rings + 1):
            th = min(r / (rings - 1), 1) * np.pi / 2; b = .0032                                                        # a small round edge, and flat inside it
            for v in (a, c):
                q = X['POSITION'][v]; out = (q - mid) * np.array([1, 1, 0]); L = max(np.linalg.norm(out), 1e-6); out = out / L; nn = out * np.cos(th) + np.array([0, 0, np.sin(th)])
                add['POSITION'].append(mid + out * (0 if r == rings else L - b * (1 - np.cos(th))) + np.array([0, 0, b * np.sin(th)])); add['NORMAL'].append(nn); add[UV2].append((1, min(r / 2, 1)))
                for k in keys:
                    if k not in ('POSITION', 'NORMAL', UV2): add[k].append(X[k][v])
        o = n0 + len(tri) // (2 * rings) * 2 * (rings + 1)
        for r in range(rings): q = o + 2 * r; tri += [(q, q + 2, q + 1), (q + 1, q + 2, q + 3)]
    for k in keys: X[k] = np.concatenate([X[k], np.array(add[k])]).astype(X[k].dtype)
    T = np.concatenate([T, np.array(tri)]); used = np.unique(T); to = np.full(len(X['POSITION']), -1); to[used] = np.arange(len(used)); T = to[T]
    at_[UV2] = len(A); A.append(None); g['accessors'].append({'bufferView': g['accessors'][at_['TEXCOORD_0']]['bufferView'], 'componentType': 5126, 'count': 0, 'type': 'VEC2'})
    for k in keys: A[at_[k]] = X[k][used]
    a = A[at_['POSITION']]; g['accessors'][at_['POSITION']].update(min=a.min(0).tolist(), max=a.max(0).tolist()); A[pr['indices']] = T.reshape(-1, 1).astype({5123: '<u2', 5125: '<u4'}[g['accessors'][pr['indices']]['componentType']])
    out = b''; views = []
    for i, q in enumerate(A):
        raw = q.tobytes(); old = g['bufferViews'][g['accessors'][i]['bufferView']]; views.append({'buffer': 0, 'byteOffset': len(out), 'byteLength': len(raw), **({'target': old['target']} if 'target' in old else {})}); g['accessors'][i].update(bufferView=i, count=len(q)); g['accessors'][i].pop('byteOffset', None); out += raw + b'\0' * (-len(raw) % 4)
    g['bufferViews'] = views; g['buffers'] = [{'byteLength': len(out)}]; js = json.dumps(g, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4)
    open(path, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(js) + len(out)) + struct.pack('<I4s', len(js), b'JSON') + js + struct.pack('<I4s', len(out), b'BIN\0') + out); print('hand cut at the wrist:', len(used), 'corners', len(T), 'triangles', len(edge), 'round the edge')

def hand_tone():
    """What tells one skin from another: in red the palm, in green the nails, in blue the knuckles and creases."""
    from PIL import Image
    g, A = hand_glb(os.path.join(OUT, 'hand.glb')); pr = g['meshes'][0]['primitives'][0]; v, n, uv = (A[pr['attributes'][k]].astype(float) for k in ('POSITION', 'NORMAL', 'TEXCOORD_0')); t = A[pr['indices']].reshape(-1, 3).astype(int)
    size = 512; tri, bar = raster(uv, t, size); m = tri >= 0; ti, w = t[tri[m]], bar[m][..., None]; p = (v[ti] * w).sum(1); nn = (n[ti] * w).sum(1); nn /= np.linalg.norm(nn, axis=1)[:, None]
    palm = clamp(.52 - nn[:, 1] * 1.5 + .22 * (noise(p * 160) - .5), 0, 1); palm = palm * palm * (3 - 2 * palm) * clamp((.034 - p[:, 2]) / .03, 0, 1); nail = np.zeros(len(p)); fold = np.zeros(len(p))
    for f in F:
        ch, r = chain(f), R[f]; nc = off(lerp(ch[-2], ch[-1], .92), 0, r[-1] * .62, 0); nail = np.maximum(nail, clamp((1.02 - length((p - V(*nc)) / V(r[-1] * .84, .0060, .0068))) * 9, 0, 1) * (nn[:, 1] > .1))
        for q in ch[1:-1]: fold = np.maximum(fold, np.exp(-(length(p - V(*q)) / .0105) ** 2) * clamp(nn[:, 1] * 1.6, 0, 1))
    im = np.zeros((size, size, 3), np.float32); im[m] = np.stack([palm, nail, fold], 1); im = dilate(im, m); Image.fromarray(np.round(clamp(im, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, 'hand_t.png'), optimize=True); print('hand_t', m.mean())

# ---------------------------------------------------------------- masked doctors
# Head frame: origin between the ears, +z is the face. Colour: x occlusion, y cloth (0 skin, .5 mask, 1 cap), z brow and flush.
EYE = (0.0315, 0.0080, 0.0745)
def head_sdf(p, age=0.0, seed=0.0):
    q = p.copy(); q[..., 0] = np.abs(q[..., 0])
    d = ellipsoid(p, (0, 0.042, -0.016), (0.0745, 0.0850, 0.0960))
    d = smin(d, ellipsoid(p, (0, -0.022, 0.028), (0.0600, 0.0820, 0.0600)), 0.03)
    d = smin(d, capsule(q, (0.054, -0.040, 0.004), (0.020, -0.099, 0.062), 0.016, 0.017), 0.025)
    d = smin(d, sphere(p, (0, -0.101, 0.067), 0.0175), 0.02)
    # brow, bridge, cheekbones
    d = smin(d, capsule(q, (0.010, 0.0275, 0.0845), (0.050, 0.0265, 0.0640), 0.0092, 0.0098), 0.014)
    d = smin(d, capsule(p, (0, 0.022, 0.0850), (0, -0.020, 0.1060), 0.0068, 0.0115), 0.013)
    d = smin(d, capsule(q, (0.036, -0.020, 0.0720), (0.064, -0.006, 0.0350), 0.0120, 0.0110), 0.022)
    # sockets are left open: the game adds eyeballs and lids that can blink
    d = smax(d, -ellipsoid(q, (0.0320, 0.0085, 0.0960), (0.0190, 0.0120, 0.0160)), 0.010)
    d = smax(d, -sphere(q, EYE, 0.0139), 0.0030)
    # folds: lid crease, bags, forehead
    crease = np.abs(length(q - V(EYE[0], EYE[1] - 0.001, EYE[2] - 0.002)) - 0.0188)
    d = d + 0.0011 * np.exp(-(crease / 0.0011) ** 2) * (q[..., 1] > EYE[1] + 0.004) * (q[..., 2] > 0.06)
    bag = np.abs(length((q - V(EYE[0], EYE[1] + 0.002, EYE[2])) / V(1.1, 1, 1)) - 0.0195)
    d = d + (0.0006 + 0.0010 * age) * np.exp(-(bag / 0.0012) ** 2) * (q[..., 1] < EYE[1] - 0.004) * (q[..., 2] > 0.06)
    for i, y in enumerate((0.042, 0.049, 0.056)):
        w = np.abs(p[..., 1] - y - 0.0025 * np.cos(p[..., 0] * 60 + i))
        d = d + 0.0008 * age * np.exp(-(w / 0.0009) ** 2) * (p[..., 2] > 0.05)
    for k in (0.55, 0.0, -0.55):
        w = capsule(q, (0.051, 0.006, 0.062), (0.066, 0.006 + 0.012 * k, 0.046), 0.0)
        d = d + 0.0007 * age * np.exp(-(w / 0.0009) ** 2)
    # ears and neck
    ear = smax(ellipsoid(q, (0.0790, -0.002, -0.012), (0.0085, 0.0310, 0.0190)), -ellipsoid(q, (0.0880, 0.001, -0.007), (0.0080, 0.0200, 0.0110)), 0.004)
    d = smin(d, ear, 0.005)
    d = smin(d, capsule(p, (0, -0.050, -0.022), (0, -0.20, -0.040), 0.0540, 0.0580), 0.03)
    d = smin(d, capsule(q, (0.052, -0.060, -0.030), (0.018, -0.185, 0.012), 0.0095, 0.0105), 0.014)
    return d

def brows(v):
    q = v.copy(); q[:, 0] = np.abs(q[:, 0])
    return clamp(1.35 - capsule(q, (0.013, 0.0265, 0.0930), (0.050, 0.0300, 0.0760), 0.0) / 0.0072, 0, 1)

def mask_sdf(p):
    y = p[..., 1]
    q = p.copy(); q[..., 0] = np.abs(q[..., 0])
    d = ellipsoid(p, (0, -0.050, 0.052), (0.0610, 0.0600, 0.0630))
    d = smin(d, capsule(p, (0, -0.004, 0.0960), (0, -0.030, 0.1100), 0.0100, 0.0150), 0.02)
    d = smin(d, ellipsoid(p, (0, -0.098, 0.058), (0.0360, 0.0220, 0.0330)), 0.02)
    pleat = np.abs(((y + 0.112) % 0.0215) / 0.0215 - .5) * 2
    d = d - 0.0012 * pleat ** 2 * clamp((0.060 - np.abs(y + 0.055)) / 0.02, 0, 1)
    d = d + 0.0016 * np.sin(q[..., 0] * 210 + y * 60) * clamp((q[..., 0] - 0.030) / 0.02, 0, 1)
    d = d - 0.0016                                            # sits proud of the chin and cheeks
    top = y - (0.0010 - 0.55 * np.maximum(q[..., 0] - 0.010, 0))
    d = smax(d, top, 0.003)
    d = smax(d, 0.018 - p[..., 2], 0.004)
    for a, b in (((0.055, -0.026, 0.050), (0.081, 0.018, -0.010)), ((0.052, -0.086, 0.034), (0.080, -0.030, -0.016))):
        d = np.minimum(d, capsule(q, a, b, 0.0016))
    return d

def cap_sdf(p):
    d = ellipsoid(p, (0, 0.048, -0.020), (0.0830, 0.0930, 0.1050))
    fold = np.sin(np.arctan2(p[..., 0], p[..., 2] + .02) * 17 + 3 * noise(p * 22)) * 0.0021 * clamp((0.125 - p[..., 1]) / 0.05, 0, 1)
    d = d + fold + (fbm(p * 30, 2) - .4) * 0.006
    edge = 0.066 + 0.40 * (p[..., 2] - 0.08)
    d = smax(d, edge - 0.022 - p[..., 1] - 0.018 * (p[..., 2] > .02), 0.004)
    band = np.exp(-((p[..., 1] - edge + 0.018) / 0.005) ** 2) * 0.0022
    return d - band

def head_fine(p, k):
    if k == 0:
        d = (noise(p * 1700) - .5) * .00010 + (noise(p * 3600) - .5) * .00005
        w = clamp((brows(p.reshape(-1, 3)).reshape(p.shape[:-1])) * 1.4, 0, 1)
        return d - w * .0007 * np.maximum(np.sin((p[..., 1] - .45 * np.abs(p[..., 0])) * 5200 + 7 * noise(p * 420)), 0)
    f = 2600 if k == 1 else 2200                                                                 # woven or spun fibre
    return .00006 * np.sin(p[..., 0] * f) * np.sin(p[..., 1] * f) + (noise(p * V(500, 1500, 500)) - .5) * .00012

def head(name, age, seed, hair, tone):
    sk = lambda p: head_sdf(p, age, seed)
    shells = []
    for k, f, lo, hi, st, tgt in ((0, sk, (-.092, -.19, -.13), (.092, .080, .125), .0019, 8000),
                                  (1, mask_sdf, (-.092, -.13, -.03), (.092, .030, .135), .0019, 4000),
                                  (2, cap_sdf, (-.100, -.05, -.145), (.100, .155, .105), .0026, 3000)):
        v, t = mesh_region(f, lo, hi, st, tgt)
        t, n = orient(f, v, t); shells.append((k, f, v, t, n))
    def paint(p, n, ao, cav, sh):
        e = p.copy(); e[:, 0] = np.abs(e[:, 0])
        big, mid = fbm(p * 30 + seed, 3), fbm(p * 140 + seed, 3)
        c = np.tile(tone, (len(p), 1)) * (1 + (big - .45) * .22 + (mid - .45) * .26)[:, None]
        nose = clamp(1.1 - length(p - V(0, -.010, .100)) / .030, 0, 1); cheek = clamp(1 - length(e - V(.048, -.020, .070)) / .034, 0, 1)
        ear = clamp((e[:, 0] - .073) / .006, 0, 1)
        c = mix(c, [.62, .30, .25], clamp(nose * .30 + cheek * .22 + ear * .34, 0, 1) * (.6 + .4 * age))
        rim = clamp(1 - np.abs(length(e - V(*EYE)) - .0150) / .0075, 0, 1)
        c = mix(c, [.50, .24, .23], rim * (.30 + .30 * age))
        bag = clamp(1 - np.abs(length(e - V(EYE[0], EYE[1] - .003, EYE[2])) - .0205) / .006, 0, 1) * (p[:, 1] < EYE[1])
        c = mix(c, [.38, .27, .30], bag * .35)
        spots = clamp((noise(p * 210 + seed) - .80) * 9, 0, 1) * clamp((fbm(p * 40, 2) - .3) * 4, 0, 1)
        c = mix(c, [.40, .25, .17], spots * (.25 + .5 * age))
        hb = brows(p); strand = np.maximum(np.sin((p[:, 1] - .45 * e[:, 0]) * 5200 + 7 * noise(p * 420)), 0)
        c = mix(c, hair, clamp(hb * 1.6 - .15, 0, 1) * (.55 + .45 * strand))
        sb = clamp(1.3 - length((e - V(.0745, .012, .012)) / V(1, 2.4, 1)) / .012, 0, 1)
        c = mix(c, hair, sb * (.45 + .5 * np.maximum(np.sin(p[:, 2] * 4200 + 5 * noise(p * 300)), 0)))
        c = mix(c, [.25, .13, .11], clamp((.92 - cav) * 3, 0, .6))
        r = .50 + .10 * mid
        damp = clamp(1 - p[:, 2] / .12, 0, 1)
        m = np.tile([.555, .665, .675], (len(p), 1)) * (.93 + .16 * fbm(p * V(60, 260, 60), 3))[:, None]
        m = mix(m, [.44, .50, .50], clamp(1 - np.abs(p[:, 1] + .036) / .03, 0, 1) * .22)
        k2 = np.tile([.165, .325, .335], (len(p), 1)) * (.85 + .35 * fbm(p * V(80, 200, 80) + 4, 3))[:, None]
        c = np.where((sh == 1)[:, None], m, np.where((sh == 2)[:, None], k2, c)); r = np.where(sh == 0, r, .92)
        return c * (.38 + .62 * ao)[:, None], r
    bake(name, shells, 2048, paint, head_fine, ao_scale=.9, detail=.8)
def head_a(): head('head_a', 1.0, 0.0, [.42, .40, .38], [.735, .535, .435])
def head_b(): head('head_b', 0.12, 9.0, [.105, .070, .055], [.640, .435, .335])
def head_c(): head('head_c', 1.25, 4.0, [.62, .60, .56], [.700, .520, .440])          # Dr. Amory
def head_d(): head('head_d', 0.40, 6.5, [.060, .042, .036], [.455, .290, .205])          # Nurse Bell

# Surgical gown with gloved hands, and no sleeves: those are real cloth, tools/build_sleeves.py. T-pose, 1.78 m, facing +z.
SH, EL, WR = (0.185, 1.445, -0.02), (0.462, 1.445, -0.025), (0.715, 1.445, -0.015)
def to_hand(q): return np.stack([-(q[..., 2] - WR[2]), q[..., 1] - WR[1], -(q[..., 0] - WR[0])], -1)
def from_hand(j): return (WR[0] - j[2], WR[1] + j[1], WR[2] - j[0])

def gown_sdf(p):
    q = p.copy(); q[..., 0] = np.abs(q[..., 0]); y = p[..., 1]
    d = ellipsoid(p, (0, 1.29, -0.012), (0.182, 0.225, 0.128))
    d = smin(d, capsule(p, (0, 1.10, 0.0), (0, 0.55, 0.01), 0.150, 0.205) * .9, 0.09)
    d = smin(d, capsule(q, (0.05, 1.455, -0.02), SH, 0.066, 0.068), 0.06)
    d = smin(d, capsule(p, (0, 1.44, -0.025), (0, 1.515, -0.012), 0.074, 0.066), 0.045)
    d = smax(d, -capsule(p, (0, 1.50, -0.010), (0, 1.62, 0.01), 0.056, 0.062), 0.006)
    arm = capsule(q, SH, EL, 0.066, 0.056)
    arm = smin(arm, capsule(q, EL, WR, 0.056, 0.036), 0.03)
    x = q[..., 0]
    fold = np.sin((x + .35 * y + .25 * p[..., 2]) * 105 + 5 * noise(p * 9)) * (.0055 * np.exp(-((x - .462) / .085) ** 2) + .0030 * np.exp(-((x - .22) / .06) ** 2))
    d = smin(d, arm + fold, 0.05)
    drape = np.sin(np.arctan2(p[..., 0], p[..., 2]) * 11 + 4 * noise(p * V(3, 1.1, 3))) * .012 * clamp((1.20 - y) / .5, 0, 1)
    d = d + drape + (fbm(p * V(13, 7, 13), 3) - .45) * .021 * clamp((1.62 - y) / .1, 0, 1)
    tie = np.exp(-((y - 1.075) / .010) ** 2) * .006
    d = d + tie
    neckband = np.exp(-((length(np.stack([p[..., 0], (p[..., 2] + .012) * 1.05], -1)) - .066) / .006) ** 2) * np.exp(-((y - 1.512) / .012) ** 2) * .004
    cuff = np.exp(-((x - .690) / .014) ** 2) * .003
    return smax(d - neckband - cuff, .42 - y, .01)

def gown():
    def glove(p):                                                  # pulled up over the cuff of the sleeve (tools/build_sleeves.py), with a rolled edge
        q = to_hand(np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1)); s = clamp((q[..., 2] - .030) / .035, 0, 1)
        return smax(hand_sdf(q, True) - .0026 * s * s * (3 - 2 * s), q[..., 2] - .0785, .0015)
    shells = []
    for k, f, lo, hi, st, tgt in [(0, gown_sdf, (-.214, .40, -.26), (.214, 1.58, .28), .0085, 7000),
                                  (1, glove, (.630, 1.38, -.09), (.94, 1.50, .09), .0021, 4200), (1, glove, (-.94, 1.38, -.09), (-.630, 1.50, .09), .0021, 4200)]:
        v, t = mesh_region(f, lo, hi, st, tgt)
        t, n = orient(f, v, t); shells.append((k, f, v, t, n))
    b = []
    def add(nm, p, a, z): b.append({'n': nm, 'p': p, 'a': tuple(a), 'b': tuple(z)}); return len(b) - 1
    hips = add('hips', -1, (0, .95, 0), (0, 1.08, 0)); spine = add('spine', hips, (0, 1.08, 0), (0, 1.25, -.01))
    chest = add('chest', spine, (0, 1.25, -.01), (0, 1.45, -.02)); neck = add('neck', chest, (0, 1.46, -.02), (0, 1.54, -.01))
    add('head', neck, (0, 1.665, .02), (0, 1.75, .02))
    for s, k in ((1, 'L'), (-1, 'R')):
        m = lambda a: (a[0] * s, a[1], a[2])
        cl = add('clav' + k, chest, m((.03, 1.45, -.02)), m((.15, 1.45, -.02)))
        ua = add('arm' + k, cl, m(SH), m(EL)); fa = add('fore' + k, ua, m(EL), m(WR))
        ha = add('hand' + k, fa, m(WR), m(from_hand((0, 0, -.07))))
        for f in F:
            ch = chain(f); prev = ha
            for i in range(0 if f == 'thumb' else 1, len(ch) - 1):
                prev = add(f'{f}{i}{k}', prev, m(from_hand(ch[i])), m(from_hand(ch[i + 1])))
    def weights(v, bones, sid):
        idx, w = skin(v, bones, .034); i2, w2 = skin(v, bones, .009)
        hv = np.abs(v[:, 0]) > .70
        idx[hv] = i2[hv]; w[hv] = w2[hv]
        return idx, w
    def paint(p, n, ao, cav, sh):
        g = np.tile([.150, .310, .318], (len(p), 1)) * (.78 + .5 * fbm(p * V(24, 9, 24), 4))[:, None]
        g = mix(g, [.10, .15, .14], clamp((fbm(p * 7 + 5, 3) - .50) * 5, 0, .45))
        seam = np.exp(-(np.abs(np.abs(p[:, 0]) - .185) / .0025) ** 2) * (p[:, 1] > 1.30)
        g *= (1 - .35 * seam)[:, None]
        l = np.tile([.735, .705, .640], (len(p), 1)) * (.88 + .24 * fbm(p * 60, 3))[:, None]
        l = mix(l, [.56, .45, .38], clamp(.75 - ao, 0, 1) * .8)
        k = sh >= 1
        c = np.where(k[:, None], l, g); r = np.where(k, .38, .90)
        return c * (.36 + .64 * ao)[:, None], r
    def fine(p, k):
        if k == 1: return (noise(p * 420) - .5) * .00022
        return (noise(p * V(90, 45, 90)) - .5) * .0030 + (noise(p * V(210, 100, 210)) - .5) * .0010
    bake('gown', shells, 2048, paint, fine, b, .034, 1.0, weights, detail=2.0)
    tuck(); collar()

def tuck():
    """The edge of each arm hole goes in under the sleeve that is sewn over it, and where the box cut a nick in the skirt it is drawn shut. Changes art/gown.glb where it lies, once."""
    import json, struct
    from sculpt import OUT
    f = os.path.join(OUT, 'gown.glb'); b = bytearray(open(f, 'rb').read()); L = struct.unpack('<I', b[12:16])[0]; j = json.loads(bytes(b[20:20 + L])); off = 28 + L
    def acc(i, k, ty):
        a = j['accessors'][i]; return np.frombuffer(b, ty, a['count'] * k, off + j['bufferViews'][a['bufferView']].get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, k)
    pr = j['meshes'][0]['primitives'][0]; v = acc(pr['attributes']['POSITION'], 3, np.float32); ia = j['accessors'][pr['indices']]; t = acc(pr['indices'], 1, {5123: np.uint16, 5125: np.uint32}[ia['componentType']]).reshape(-1, 3).astype(int)
    if j.get('extras', {}).get('tucked') or np.abs(v[(np.abs(v[:, 0]) < .23) & (v[:, 1] > 1.3), 0]).max() < .2135: print('already tucked'); return
    _, inv = np.unique(np.round(v * 1e5).astype(int), axis=0, return_inverse=True); inv = inv.ravel(); T = inv[t]; e = np.sort(np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]), axis=1); u, c = np.unique(e, axis=0, return_counts=True); q = v.copy()
    cut = np.isin(inv, np.unique(u[c == 1])) & (np.abs(v[:, 0]) < .23) & (v[:, 1] < 1.3)
    for s in (1, -1):
        k = cut & (v[:, 0] * s > 0)
        if k.any(): q[k] = v[k].mean(0)
        y, z = v[:, 1] - SH[1], v[:, 2] - SH[2]; r = np.hypot(y, z); x = np.clip((v[:, 0] * s - (SH[0] + .007)) / .020, 0, 1); near = (v[:, 0] * s > 0) & (np.abs(v[:, 0]) < .23) & (v[:, 1] > 1.3) & (r < .12); g = np.where(near, 1 - .024 * x * x * (3 - 2 * x) / np.maximum(r, .02), 1.0); q[:, 1] += y * (g - 1); q[:, 2] += z * (g - 1)
        q[near, 0] = np.where(np.abs(v[near, 0]) > .213, s * .213, v[near, 0])
    v[:] = q; open(f, 'wb').write(b); print('tucked', int(cut.sum()), 'points of a nick closed')

def raw(f):
    """A model written by sculpt.py, as numbers: points, normals, tangents, uv, bones, weights, triangles, and its description."""
    import json, struct
    b = open(f, 'rb').read(); L = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + L]); off = 28 + L
    def acc(i):
        a = j['accessors'][i]; bv = j['bufferViews'][a['bufferView']]; n = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]; return np.frombuffer(b, {5126: np.float32, 5121: np.uint8, 5123: np.uint16, 5125: np.uint32}[a['componentType']], a['count'] * n, off + bv.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, n)
    pr = j['meshes'][0]['primitives'][0]; at = pr['attributes']; w = [acc(at['JOINTS_0']), acc(at['WEIGHTS_0']) / 255.] if 'JOINTS_0' in at else [None, None]
    return [acc(at['POSITION']).astype(float), acc(at['NORMAL']).astype(float), acc(at['TANGENT']).astype(float), acc(at['TEXCOORD_0']).astype(float), *w, acc(pr['indices']).reshape(-1, 3).astype(int)], j

def over(v, t, xz):
    """How high something is, from above."""
    from embreex import rtcore_scene as rs
    from embreex.mesh_construction import TriangleMesh
    sc = rs.EmbreeScene(); TriangleMesh(sc, v[t].astype(np.float32)); o = np.stack([xz[:, 0], np.full(len(xz), 1.9), xz[:, 1]], 1).astype(np.float32); h = sc.run(o, np.tile(np.array([0, -1, 0], np.float32), (len(xz), 1)), query='DISTANCE'); return 1.9 - np.where(h > 1.5, np.nan, h)

def strip(rows, uv):
    """Rows of points to a surface with smooth normals. Every row the same length; closed the long way when the first and the last row are the same."""
    P = np.asarray(rows, float); A, B = P.shape[:2]; ring = np.abs(P[0] - P[-1]).max() < 1e-6; along = np.gradient(P, axis=0)
    if ring: along[0] = along[-1] = (P[1] - P[-2]) / 2
    n = np.cross(np.gradient(P, axis=1), along); n /= np.linalg.norm(n, axis=-1, keepdims=True) + 1e-12; tg = along - n * (along * n).sum(-1, keepdims=True); tg /= np.linalg.norm(tg, axis=-1, keepdims=True) + 1e-12
    i, k = np.meshgrid(np.arange(A - 1), np.arange(B - 1), indexing='ij'); a = (i * B + k).ravel(); t = np.concatenate([np.stack([a, a + 1, a + B], 1), np.stack([a + 1, a + B + 1, a + B], 1)])
    fn = np.cross(P.reshape(-1, 3)[t[:, 1]] - P.reshape(-1, 3)[t[:, 0]], P.reshape(-1, 3)[t[:, 2]] - P.reshape(-1, 3)[t[:, 0]])
    if (fn * n.reshape(-1, 3)[t[:, 0]]).sum() < 0: t = t[:, [0, 2, 1]]
    return P.reshape(-1, 3), n.reshape(-1, 3), np.c_[tg.reshape(-1, 3), np.ones(A * B)], np.asarray(uv, float).reshape(-1, 2), t

def borrow(v, idx, w, at, names):
    """The bones of whatever is nearest."""
    from scipy.spatial import cKDTree
    d, i = cKDTree(v).query(at, k=12); g = 1 / (d + .004); W = np.zeros((len(at), names))
    for a in range(12):
        for q in range(4): np.add.at(W, (np.arange(len(at)), idx[i[:, a], q]), w[i[:, a], q] * g[:, a])
    return W / W.sum(1, keepdims=True)
def four(W): i = np.argsort(-W, axis=1)[:, :4]; w = np.take_along_axis(W, i, 1); return i, w / w.sum(1, keepdims=True)

NECK = V(0, 0, -.012)
def collar():
    """A bound neckline, sewn on top of the hole in the gown. Its inner edge goes with the neck and its outer edge with the shoulders. Changes art/gown.glb where it lies."""
    from sculpt import OUT, write_glb
    from scipy.ndimage import gaussian_filter1d as soft
    f = os.path.join(OUT, 'gown.glb'); (v, n, tg, uv, idx, w, t), j = raw(f); first = j.get('extras', {}).get('collar', len(v)); keep = (t < first).all(1); v, n, tg, uv, idx, w, t = v[:first], n[:first], tg[:first], uv[:first], idx[:first], w[:first], t[keep]
    A = 56; th = np.linspace(0, 2 * np.pi, A + 1); d = np.stack([np.sin(th), np.cos(th)], 1); R = np.linspace(.061, .112, 40); hi = np.stack([over(v, t, d * r + NECK[[0, 2]]) for r in R]); hi = np.where(np.isnan(hi), np.nanmin(hi, 0), hi)
    S = np.stack([soft(np.r_[q[:-1], q[:-1], q[:-1]], 1.5)[A:2 * A + 1] for q in hi])
    top = S[R < .080].max(0) + .0045; top = soft(np.r_[top[:-1], top[:-1], top[:-1]], 2.)[A:2 * A + 1]; rows = []; tape = [(.0570, -.0130), (.0600, -.0015), (.0622, .0012), (.0650, .0022), (.0680, .0014), (.0700, -.0008), (.0708, -.0030), (.0716, -.0036)]
    for a in range(A + 1):                                         # over the edge of the hole, and then 18 mm down the gown, a cloth's thickness above it
        P = [(r, top[a] + y) for r, y in tape]; g = np.stack([R, S[:, a]], 1); dn = np.gradient(g, axis=0); nn = np.stack([-dn[:, 1], dn[:, 0]], 1); nn /= np.linalg.norm(nn, axis=1)[:, None]; g = np.r_[[P[-1]], (g + nn * .0026)[R > P[-1][0] + .004]]
        far = np.r_[0, np.cumsum(np.linalg.norm(np.diff(g, axis=0), axis=1))]; k = np.linspace(0, .020, 8)[1:]; P += [(np.interp(q, far, g[:, 0]), np.interp(q, far, g[:, 1])) for q in k]; r, y = P[-1]; q = np.argmin(np.abs(R - r)); P += [(r - nn[q, 0] * .0022 + dn[q, 0] * .2, y - nn[q, 1] * .0022 + dn[q, 1] * .2), (r - nn[q, 0] * .0080, y - nn[q, 1] * .0080)]
        rows.append(P)
    rows = np.array(rows); rows[:-1, 8:] = np.stack([soft(np.concatenate([rows[:-1, 8:, c]] * 3), 1.2, axis=0)[A:2 * A] for c in (0, 1)], -1); rows[-1] = rows[0]; rows = np.stack([d[:, None, 0] * rows[..., 0], rows[..., 1], d[:, None, 1] * rows[..., 0] + NECK[2]], -1)
    s = np.linspace(0, 1, A + 1) * 6; back_forth = np.abs((s % 2) - 1); across = np.r_[0, np.cumsum(np.linalg.norm(np.diff(rows[0], axis=0), axis=1))]; uv2 = np.stack(np.broadcast_arrays(.180 + .095 * back_forth[:, None], .335 + across[None, :] / 1.57), -1)
    P, N, T, U, F2 = strip(rows, uv2); names = len(j['nodes']) - 1; node = [q['name'] for q in j['nodes'][1:]]; W = borrow(v, idx, w, P, names); r = np.hypot(P[:, 0], P[:, 2] - NECK[2]); y = P[:, 1] - 1.665
    st = lambda a, b, z: np.clip((z - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((z - a) / (b - a), 0, 1)); hug = 1 - st(.066, .092, r); low_ = NECK_W(y); W0 = np.zeros_like(W); W0[:, node.index('neck')] = low_; W0[:, node.index('head')] = 1 - low_; i4, w4 = four(W * (1 - hug)[:, None] + W0 * hug[:, None])
    m = len(v); write_glb('gown', np.r_[v, P], np.r_[t, F2 + m], np.r_[n, N], np.r_[tg, T], np.r_[uv, U], bones_of(j), (np.r_[idx, i4], np.r_[w, w4])); mark('gown', collar=m); print('collar', len(P), 'points', len(F2), 'triangles, top at', top.min().round(3), top.max().round(3))

def NECK_W(y): k = np.clip((y + .092) / -.073, 0, 1); return k * k * (3 - 2 * k)          # the same as in core/head.gdshader
def mark(name, **what):
    """Leaves a word in the model's own description."""
    import json, struct
    from sculpt import OUT
    f = os.path.join(OUT, name + '.glb'); b = open(f, 'rb').read(); L = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + L]); j.setdefault('extras', {}).update(what); d = json.dumps(j, separators=(',', ':')).encode(); d += b' ' * (-len(d) % 4); rest = b[20 + L:]; open(f, 'wb').write(b[:8] + struct.pack('<I', 20 + len(d) + len(rest)) + struct.pack('<I', len(d)) + b[16:20] + d + rest)

def gown_cloth(to=None):
    """Paints the cloth of the finished gown again, where it lies: washed cotton with the folds it was pressed in, drawn into creases under the arms and over the belly. The weave itself is too fine for the picture: core/gown.gdshader lays it on. Gloves and shapes stay as they are."""
    from sculpt import OUT, raster, dilate, save_png, chunked; from PIL import Image; Image.MAX_IMAGE_PIXELS = None
    pic = lambda k: np.asarray(Image.open(os.path.join(OUT, f'gown_{k}.png')).convert('RGB')).astype(np.float32) / 255
    (v, n, tg, uv, idx, w, t), j = raw(os.path.join(OUT, 'gown.glb')); first = j.get('extras', {}).get('collar', len(v)); t = t[(t < first).all(1)]; A, R, Nm = pic('a'), pic('r'), pic('n'); size = len(A); tri, bar = raster(uv, t, size); m = tri >= 0; cloth = m & (A[..., 2] > A[..., 0] + .01); m = cloth
    ti, b = t[tri[m]], bar[m][..., None]; P = (v[ti] * b).sum(1); N = (n[ti] * b).sum(1); N /= length(N)[:, None]; T = (tg[ti] * b).sum(1); W = np.sign(T[:, 3:]); T = T[:, :3]; T -= N * (T * N).sum(-1, keepdims=True); T /= np.maximum(length(T)[:, None], 1e-9); B = np.cross(N, T) * W; ao = R[m][:, 0]
    st = lambda a, c, z: clamp((z - a) / (c - a), 0, 1) ** 2 * (3 - 2 * clamp((z - a) / (c - a), 0, 1))
    def pressed(p):                                                 # it lay folded in a cupboard: once down the middle, and across every 23 cm
        y = p[..., 1]; far = np.abs((y - .80) / .23 - np.round((y - .80) / .23)) * .23 + .0012 * (noise(p * 14) - .5) * 4; return np.exp(-(far / .0016) ** 2) * .55 + np.exp(-((p[..., 0] + .0016 * (noise(p * 11 + 3) - .5) * 4) / .0017) ** 2)
    def crease(p):                                                  # long, thin, and only here and there. Under the arms they run down to the belly, further down they hang
        x = np.abs(p[..., 0]); y = p[..., 1]; up = st(1.02, 1.30, y); a = .75 * up; u = (x - .19) * np.cos(a) + (y - 1.36) * np.sin(a); l = -(x - .19) * np.sin(a) + (y - 1.36) * np.cos(a); q = np.stack([u * 30 + 1.2 * noise(p * 11), l * 4.5, p[..., 2] * 20 + 9 * np.sign(p[..., 0])], -1)
        r = np.exp(-((noise(q) - .5) / .095) ** 2); q2 = np.stack([p[..., 0] * 9 + 3, y * 52 + 2.2 * noise(p * 9 + 2), p[..., 2] * 9], -1); belly = np.exp(-((y - 1.055) / .050) ** 2) + .5 * np.exp(-((y - 1.40) / .035) ** 2)
        return r * st(.46, .62, noise(p * 5.5 + 4)) * (.45 + .75 * np.exp(-(length(np.stack([x - .185, y - 1.35], -1)) / .13) ** 2)) + .8 * np.exp(-((noise(q2) - .5) / .11) ** 2) * belly
    seam = lambda p: np.exp(-(np.abs(np.abs(p[..., 0]) - .185) / .0022) ** 2) * (p[..., 1] > 1.30)
    deep = lambda p: -(.0011 * pressed(p) + .0046 * crease(p) + .0010 * (fbm(p * V(7, 5, 7), 2) - .5) * 4 - .0010 * seam(p))          # outwards is less
    e = 7e-4; g = lambda q: gown_sdf(q) + deep(q); G = np.stack([chunked(lambda q: g(q + e * np.eye(3)[a]) - g(q - e * np.eye(3)[a]), P) for a in range(3)], -1); G /= np.maximum(length(G)[:, None], 1e-9); bad = (G * N).sum(-1) < .35; G[bad] = N[bad]
    old = chunked(lambda q: fbm(q * 19, 4), P); big = chunked(lambda q: fbm(q * 6 + 5, 3), P); c = np.tile([.150, .310, .318], (len(P), 1)) * (.93 + .16 * old)[:, None]; c = mix(c, [.215, .360, .360], clamp(chunked(pressed, P), 0, 1) * .35); c = mix(c, [.130, .265, .272], clamp(chunked(crease, P), 0, 1) * .30); c = mix(c, [.120, .190, .180], clamp((big - .54) * 5, 0, .35)); c *= (1 - .30 * seam(P))[:, None]
    out = os.path.dirname(os.path.join(to, '')) if to else OUT
    def put(im, vals, name): im = im.copy(); im[m] = vals; save_png(os.path.join(out, f'gown_{name}.png'), dilate(im * (tri >= 0)[..., None], tri >= 0))
    put(A, c * (.36 + .64 * ao)[:, None], 'a'); put(Nm, np.stack([(G * T).sum(-1), (G * B).sum(-1), (G * N).sum(-1)], -1) * .5 + .5, 'n'); print('gown cloth: %.0f%% of the picture' % (100 * m.mean()))

# An apron for a man who expects to be splashed: the front of the gown, a little further out, with the same bones. Its outline is in the picture.
def apron(picture=True):
    from sculpt import OUT, write_glb, save_png
    (v, n, _, _, idx, w, t), j = raw(os.path.join(OUT, 'gown.glb')); whole = (v, t, idx, w); first = j.get('extras', {}).get('collar', len(v)); t = t[(t < first).all(1)]; v, n, idx, w = v[:first], n[:first], idx[:first], w[:first]; idx0, w0 = idx, w
    # the same point can be several corners: weld them, then smooth, so that it hangs like one stiff sheet
    key = np.round(v * 5e3).astype(int); _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); inv = inv.ravel(); V_, N_ = v[first], np.zeros((len(first), 3)); np.add.at(N_, inv, n); N_ /= np.linalg.norm(N_, axis=1)[:, None] + 1e-9; F_ = inv[t]; F_ = F_[(F_[:, 0] != F_[:, 1]) & (F_[:, 1] != F_[:, 2]) & (F_[:, 0] != F_[:, 2])]
    keep = (np.abs(V_[:, 0]) < .262) & (V_[:, 1] > .44) & (V_[:, 1] < 1.41) & (N_[:, 2] > -.15) & (V_[:, 2] > -.10); F_ = F_[keep[F_].all(1)]; used = np.unique(F_); m = np.full(len(V_), -1); m[used] = np.arange(len(used)); V_, N_, F_ = V_[used], N_[used], m[F_]; idx, w = idx[first][used], w[first][used]
    e = np.concatenate([F_[:, [0, 1]], F_[:, [1, 2]], F_[:, [2, 0]]]); e = np.concatenate([e, e[:, ::-1]]); deg = np.bincount(e[:, 0], minlength=len(V_))[:, None]
    base = V_.copy()
    for i in range(26): s = np.zeros_like(V_); np.add.at(s, e[:, 0], V_[e[:, 1]]); V_ = V_ * .45 + .55 * s / deg
    V_[:, [0, 1]] = base[:, [0, 1]]; V_[:, 2] = np.maximum(V_[:, 2], base[:, 2]) + .007; V_[:, 0] *= 1.02
    fn = np.cross(V_[F_[:, 1]] - V_[F_[:, 0]], V_[F_[:, 2]] - V_[F_[:, 0]]); N_ = np.zeros_like(V_); [np.add.at(N_, F_[:, i], fn) for i in range(3)]; N_ /= np.linalg.norm(N_, axis=1)[:, None]
    uv = np.stack([V_[:, 0] / .56 + .5, (1.53 - V_[:, 1]) / 1.12], 1); tg = V(1, 0, 0) - N_ * N_[:, :1]; tg /= np.linalg.norm(tg, axis=1)[:, None]; tg = np.c_[tg, np.full(len(tg), -1.) if False else np.ones(len(tg))]
    # ---- the strap: from the corner of the bib up the chest, over the shoulder, round behind the neck, and down the other side. It lies on whatever is there
    PUSH = .011; ends = V_ + N_ * PUSH; from scipy.ndimage import gaussian_filter1d as soft
    from embreex import rtcore_scene as rs
    from embreex.mesh_construction import TriangleMesh
    sc = rs.EmbreeScene(); TriangleMesh(sc, whole[0][whole[1]].astype(np.float32)); s2 = rs.EmbreeScene(); TriangleMesh(s2, ends[F_].astype(np.float32)); wide = np.linspace(-.0128, .0128, 5); st = lambda a, b, z: np.clip((z - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((z - a) / (b - a), 0, 1))
    mid = lambda Y: .098 - .020 * st(1.37, 1.52, Y); pts = [(mid(y), y, -.02, 1., 0., 0.) for y in np.linspace(1.345, 1.440, 10)[:-1]]                       # a point inside, which way out of it, and which way is along
    pts += [(.0835 - .0015 * k, 1.440, -.02, np.cos(q), np.sin(q), 0.) for k, q in zip(np.linspace(0, 1, 13), np.linspace(0, np.pi / 2, 13))]
    ring = np.array([(.0820, -.020), (.0815, -.038), (.0770, -.056), (.0680, -.072), (.0545, -.0845), (.0370, -.0925), (.0190, -.0965), (0., -.0975)]); pts += [(x, 1.42, z, 0., 1., 1.) for x, z in np.stack([np.interp(np.linspace(0, 7, 22)[1:], np.arange(8), ring[:, i]) for i in (0, 1)], 1)]
    pts = np.array(pts); pts[:, 0] = np.r_[soft(pts[:, 0], 4., mode='nearest')[:-6], pts[-6:, 0]]; go = np.gradient(pts[:, [0, 2]], axis=0); go[pts[:, 5] < 1] = (0, -1); go /= np.linalg.norm(go, axis=1)[:, None]; side = np.stack([-go[:, 1], go[:, 0]], 1); side = soft(side, 1.2, axis=0, mode='nearest'); side[-1] = (0, side[-1, 1]); out = np.stack([0 * pts[:, 3], pts[:, 4], pts[:, 3]], 1)
    inside = np.stack([pts[:, None, 0] + side[:, None, 0] * wide[None], np.repeat(pts[:, 1:2], 5, 1), pts[:, None, 2] + side[:, None, 1] * wide[None]], -1); O = (inside + out[:, None] * .5).reshape(-1, 3).astype(np.float32); D = np.repeat(-out, 5, 0).astype(np.float32); far = np.minimum(sc.run(O, D, query='DISTANCE'), np.where(np.repeat(pts[:, 1] < 1.52, 5) & (np.repeat(pts[:, 5], 5) < 1), s2.run(O, D, query='DISTANCE'), 9.)).reshape(-1, 5)
    h = .5 - far; h = np.maximum(h, soft(h, 1.5, axis=0, mode='nearest')); h = np.maximum(h, h.mean(1, keepdims=True) - .002); h = soft(h, 2.4, axis=0, mode='nearest') + .0058; h[0] -= .0030; one = inside + out[:, None] * h[..., None]; rows = np.concatenate([one, (one * V(-1, 1, 1))[-2::-1]])
    far = np.r_[0, np.cumsum(np.linalg.norm(np.diff(rows[:, 2], axis=0), axis=1))]; Y = 1.515 - np.abs((far / .112) % 2 - 1) * .112
    P, N, T, U, F2 = strip(rows, np.stack([.5 + (mid(Y)[:, None] + wide[None] * .84) / .56, np.repeat(((1.53 - Y) / 1.12)[:, None], 5, 1)], -1)); P -= N * PUSH; m = len(V_)
    W = borrow(v, idx0, w0, P, len(j['nodes']) - 1)          # it goes with the gown under it, only stiffer
    W = W.reshape(len(rows), 5, -1); W = soft(W * .75 + W.mean(1, keepdims=True) * .25, 1.8, axis=0, mode='nearest').reshape(len(P), -1); i4, w4 = four(W)
    write_glb('apron', np.r_[V_, P], np.r_[F_, F2 + m], np.r_[N_, N], np.r_[tg, T], np.r_[uv, U], bones_of(j), (np.r_[idx, i4], np.r_[w, w4])); print('apron', m + len(P), 'verts', len(F_) + len(F2), 'tris')
    if not picture: return
    # ---- the picture: thick black rubber, gone brown at the folds, wiped but not washed
    W, H = 512, 1024; y, x = np.mgrid[:H, :W].astype(float); X, Y = (x / W - .5) * .56, 1.53 - y / H * 1.12; q = np.stack([X, Y, 0 * X], -1).reshape(-1, 3); f = lambda k, o=5: fbm(q * k, o).reshape(H, W); st = lambda a, b, z: np.clip((z - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((z - a) / (b - a), 0, 1))
    half = np.where(Y > 1.10, .118 + .115 * st(1.30, 1.08, Y), .233); d = np.minimum(half - np.abs(X), np.minimum(1.375 - Y, Y - .47)); strap = .013 - np.abs(np.abs(X) - (.098 - .020 * st(1.37, 1.52, Y))); strap = np.where(Y > 1.36, strap, -1); tie = np.where(np.abs(X) > .20, .011 - np.abs(Y - 1.085), -1); d = np.maximum(np.maximum(d, strap), tie)
    a = np.clip(d / .0030 + .5, 0, 1); hem = np.exp(-((d - .011) / .0012) ** 2); big, mid, fin = f(5.), f(V(26, 9, 26)), f(170., 3); c = np.array([.030, .027, .026]) * (.75 + .6 * big)[..., None]; mix_ = lambda p, r, k: p * (1 - k[..., None]) + np.array(r) * k[..., None]
    c = mix_(c, (.120, .080, .052), .55 * st(.52, .72, mid)); c = mix_(c, (.30, .27, .23), .16 * st(.60, .74, f(V(60, 14, 60), 4))); c = mix_(c, (.010, .009, .009), .8 * hem)
    run = st(.56, .70, f(V(30, 2.2, 30), 4)) * st(1.34, 1.18, Y) * st(.60, .95, Y); spl = st(.655, .70, f(46., 4)) * np.exp(-((X - .03) / .13) ** 2 - ((Y - 1.10) / .20) ** 2); old = np.clip(.75 * run * np.exp(-((X + .02) / .12) ** 2) + spl, 0, 1); c = mix_(c, (.085, .018, .010), .85 * old)
    h_ = .0016 * mid + .0004 * fin + .0010 * hem - .0015 * st(.012, .0, d); gx = np.gradient(h_, .56 / W, axis=1); gy = np.gradient(h_, 1.12 / H, axis=0); nn = np.stack([-gx * 1.3, gy * 1.3, np.ones_like(gx)], -1); nn /= np.linalg.norm(nn, axis=-1, keepdims=True)
    from PIL import Image; srgb = np.clip(c, 0, 1) ** (1 / 2.2); Image.fromarray((np.dstack([srgb, a]) * 255).round().astype(np.uint8)).save(os.path.join(OUT, 'apron_a.png'), optimize=True); save_png(os.path.join(OUT, 'apron_n.png'), nn * .5 + .5); save_png(os.path.join(OUT, 'apron_r.png'), np.stack([np.ones((H, W)) * .95, np.clip(.30 + .25 * mid - .12 * old + .12 * fin, .12, 1), 0 * X], -1))

def bones_of(j):
    """The bones of a model written by sculpt.py, back in the shape write_glb() wants them."""
    N = j['nodes'][1:]; up = {c - 1: i for i, q in enumerate(N) for c in q.get('children', [])}; at = {}
    for i, q in enumerate(N): at[i] = np.array(q['translation'], float) + (at[up[i]] if i in up else 0)
    return [dict(n=q['name'], p=up.get(i, -1), a=tuple(at[i])) for i, q in enumerate(N)]

# ---------------------------------------------------------------- the roach (centimetres, head towards +z). Colour: y leg weight, z leg phase, w wing case
def roach_parts(p):
    q = p.copy(); q[..., 0] = np.abs(q[..., 0])
    body = ellipsoid(p, (0, .50, -.35), (.78, .34, 1.75))
    wings = ellipsoid(p, (0, .64, -.55), (.80, .30, 1.85)) - .012 * np.sin(q[..., 0] * 34 + p[..., 2] * 2) - .03 * np.exp(-(p[..., 0] / .03) ** 2) * -1
    shield = smax(ellipsoid(p, (0, .70, 1.05), (.72, .24, .56)), -(np.abs(length((q - V(.30, .92, 1.05)) / V(1, 1, 1.3)) - .22) - .004) * .5, .05)
    hd = ellipsoid(p, (0, .46, 1.62), (.34, .28, .24))
    d = smin(smin(body, wings, .05), smin(shield, hd, .06), .04)
    legs = np.full(p.shape[:-1], 9.0); which = np.zeros(p.shape[:-1])
    for i, (z0, x1, z1, x2, z2) in enumerate(((.95, 1.15, 1.55, 1.75, 2.25), (.25, 1.50, .15, 2.25, -.20), (-.35, 1.45, -1.05, 2.15, -2.35))):
        a, b, e = (.42, .38, z0), (x1, .86, z1), (x2, .05, z2)
        g = smin(capsule(q, a, b, .115, .085), capsule(q, b, e, .070, .030), .04)
        for k in np.linspace(.15, .85, 5):
            m = lerp(b, e, k); g = np.minimum(g, capsule(q, m, off(m, .10, .10, -.16), .020, .006))
        which = np.where(g < legs, i, which); legs = np.minimum(legs, g)
    return d, legs, which
def roach_sdf(p):
    d, l, _ = roach_parts(p)
    return smin(d, l, .05)
def roach():
    v, t = mesh_region(roach_sdf, (-2.6, -.1, -2.7), (2.6, 1.4, 2.5), .030, 5200)
    t, n = orient(roach_sdf, v, t)
    def paint(p, n, ao, cav, sh):
        d, l, _ = roach_parts(p); leg = l < d + .02
        q = p.copy(); q[:, 0] = np.abs(q[:, 0])
        wing = np.tile([.245, .095, .036], (len(p), 1)) * (.75 + .5 * fbm(p * V(3, 3, .8), 3))[:, None]
        wing = mix(wing, [.13, .045, .02], ridge(p * V(7, 2, 1.3), .05) * .6)
        ring = clamp(1 - np.abs(length((q - V(0, .7, 1.05)) / V(1.25, 1, 1)) - .46) / .16, 0, 1) * (p[:, 2] > .62) * (p[:, 1] > .5)
        wing = mix(wing, [.52, .335, .135], ring * .85)
        lg = np.tile([.330, .150, .060], (len(p), 1)); lg = mix(lg, [.12, .05, .025], clamp((q[:, 0] - 1.3), 0, 1))
        c = np.where(leg[:, None], lg, wing); c = mix(c, [.05, .02, .012], clamp((p[:, 2] - 1.55) * 4, 0, .8))
        return c * (.35 + .65 * ao)[:, None], np.where(leg, .42, .20 + .1 * noise(p * 6))
    bake('roach', [(0, roach_sdf, v, t, n)], 1024, paint, lambda p, k: (noise(p * V(26, 26, 9)) - .5) * .012, ao_scale=6, detail=40)

# ---------------------------------------------------------------- your feet, sole towards +z of the drawer, toes up. One foot, mirrored in the game.
def foot_sdf(p):
    d = capsule(p, (0, -.02, -.16), (0, .0, -.02), .046, .036)
    d = smin(d, ellipsoid(p, (0, -.012, .012), (.033, .036, .038)), .02)
    d = smin(d, capsule(p, (0, .01, .010), (.004, .130, .028), .033, .026), .03)
    d = smin(d, ellipsoid(p, (.004, .128, .030), (.046, .030, .020)), .02)
    d = smin(d, sphere(p, (.034, .000, -.030), .013), .012); d = smin(d, sphere(p, (-.034, -.004, -.034), .013), .012)
    for i, (x, r, h) in enumerate(((-.034, .0145, .205), (-.012, .0098, .203), (.0075, .0092, .196), (.025, .0088, .187), (.0405, .0086, .176))):
        d = smin(d, smin(capsule(p, (x * .85, .150, .024), (x, h - .016, .012), r * .9, r * .86), sphere(p, (x, h - .012, .014), r), .005), .006)
        d = smin(d, ellipsoid(p, (x, h - .007, .014 - r * .80), (r * .72, r * .80, .0024)), .0012)
    return d
def foot():
    v, t = mesh_region(foot_sdf, (-.06, -.06, -.17), (.062, .225, .065), .0018, 5200)
    t, n = orient(foot_sdf, v, t)
    def paint(p, n, ao, cav, sh):
        return dead_skin(p, n, ao, cav, clamp((p[:, 1] - .13) / .07, 0, 1))
    bake('foot', [(0, foot_sdf, v, t, n)], 1024, paint, lambda p, k: (noise(p * 900) - .5) * .00016, ao_scale=.7)

if __name__ == '__main__':
    for k in sys.argv[1:] or ['hand', 'hand_cut', 'hand_raw', 'hand_tone', 'head_a', 'head_b', 'gown', 'roach', 'foot']: globals()[k]()
