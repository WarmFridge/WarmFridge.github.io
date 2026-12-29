#!/usr/bin/env python3
"""Things you see from close by: what hard.py makes of bevelled parts, with what use and bad weather do to it.
Shop is a Kit that can print on what it makes. Boards that broke, sheets with a thickness, turned legs, cloth in folds, leaves, nails. Wood with rings and knots, cardboard, bark, plastic, the line the water left."""
import json, os, struct, sys, zlib
import numpy as np
from numba import njit
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from hard import *
from hard import OUT, _grime, _o
from sculpt import noise
tau = 2 * np.pi; HERE = os.path.dirname(os.path.abspath(__file__))
FONT = dict(hand='tools/fonts/reenie_beanie.ttf', brush='art/covered_by_your_grace.ttf', serif='art/old_standard_bold.ttf', type='tools/fonts/special-elite.ttf', italic='tools/fonts/old-standard-tt-italic.ttf')
def font(size, kind='serif'): return ImageFont.truetype(os.path.join(HERE, '..', FONT[kind]), int(size))
def lerp(a, b, t): return a + (b - a) * t
def frac(x): return x - np.floor(x)

# ---------------------------------------------------------------- drawing
_C = [(4, 1.2), (3.2, .2), (2, 0), (.8, .3), (0, 1.5), (0, 4.5), (.8, 5.7), (2, 6), (3.2, 5.8), (4, 4.8)]; _O = [(2, 0), (.8, .3), (0, 1.6), (0, 4.4), (.8, 5.7), (2, 6), (3.2, 5.7), (4, 4.4), (4, 1.6), (3.2, .3), (2, 0)]; _P = [(0, 6), (0, 0), (2.8, 0), (3.8, .6), (4, 1.6), (3.8, 2.7), (2.8, 3.3), (0, 3.3)]
GLYPH = {'A': ([(0, 6), (2, 0), (4, 6)], [(.8, 4), (3.2, 4)]), 'B': ([(0, 3), (2.6, 3), (3.5, 2.4), (3.6, 1.2), (2.7, 0), (0, 0), (0, 6), (2.8, 6), (3.9, 5.2), (3.9, 3.9), (2.8, 3)],), 'C': (_C,), 'D': ([(0, 0), (0, 6), (2, 6), (3.4, 5.4), (4, 4), (4, 2), (3.4, .6), (2, 0), (0, 0)],), 'E': ([(3.8, 0), (0, 0), (0, 6), (3.8, 6)], [(0, 3), (3.2, 3)]), 'F': ([(3.8, 0), (0, 0), (0, 6)], [(0, 3), (3.1, 3)]), 'G': (_C + [(4, 3.3), (2.4, 3.3)],), 'H': ([(0, 0), (0, 6)], [(4, 0), (4, 6)], [(0, 3), (4, 3)]), 'I': ([(0, 0), (0, 6)],), 'J': ([(3.2, 0), (3.2, 4.6), (2.6, 5.7), (1.6, 6), (.6, 5.6), (.1, 4.6)],),
    'K': ([(0, 0), (0, 6)], [(3.8, 0), (0, 3.6)], [(1.4, 2.5), (4, 6)]), 'L': ([(0, 0), (0, 6), (3.5, 6)],), 'M': ([(0, 6), (0, 0), (2.2, 3.8), (4.4, 0), (4.4, 6)],), 'N': ([(0, 6), (0, 0), (4, 6), (4, 0)],), 'O': (_O,), 'P': (_P,), 'Q': (_O, [(2.6, 4.4), (4.1, 6.2)]), 'R': (_P, [(2.2, 3.3), (4, 6)]), 'S': ([(3.8, 1.1), (3, .2), (2, 0), (.9, .25), (.2, 1.1), (.3, 2.1), (1.2, 2.7), (2.8, 3.2), (3.8, 3.9), (3.9, 4.9), (3.1, 5.8), (2, 6), (.9, 5.8), (.1, 4.9)],), 'T': ([(0, 0), (4, 0)], [(2, 0), (2, 6)]), 'U': ([(0, 0), (0, 4.5), (.7, 5.7), (2, 6), (3.3, 5.7), (4, 4.5), (4, 0)],), 'V': ([(0, 0), (2, 6), (4, 0)],),
    'W': ([(0, 0), (1.2, 6), (2.5, 1.4), (3.8, 6), (5, 0)],), 'X': ([(0, 0), (4, 6)], [(4, 0), (0, 6)]), 'Y': ([(0, 0), (2, 3.2), (4, 0)], [(2, 3.2), (2, 6)]), 'Z': ([(0, 0), (4, 0), (0, 6), (4, 6)],), '0': (_O,), '1': ([(.2, 1.2), (1.6, 0), (1.6, 6)],), '2': ([(.1, 1.3), (.9, .25), (2.1, 0), (3.4, .4), (3.8, 1.5), (3.3, 2.7), (0, 6), (4, 6)],), '3': ([(.2, .8), (1.2, 0), (2.6, 0), (3.6, .8), (3.5, 2.2), (2.4, 2.9), (1.4, 2.9)], [(2.4, 2.9), (3.8, 3.7), (3.8, 5), (2.8, 5.9), (1.2, 6), (.1, 5.1)]), '4': ([(3, 6), (3, 0), (0, 4.2), (4, 4.2)],), '5': ([(3.6, 0), (.6, 0), (.3, 2.8), (1.8, 2.3), (3.3, 2.8), (3.9, 4.1), (3.3, 5.5), (1.8, 6), (.2, 5.3)],),
    '6': ([(3.5, .4), (2.2, 0), (.8, .8), (.1, 2.8), (.1, 4.5), (.9, 5.8), (2.1, 6), (3.5, 5.5), (3.9, 4.2), (3.3, 2.9), (2, 2.5), (.8, 2.9), (.1, 4)],), '7': ([(0, 0), (4, 0), (1.4, 6)],), '8': ([(2, 2.8), (.6, 2.1), (.5, .8), (2, 0), (3.5, .8), (3.4, 2.1), (2, 2.8), (.4, 3.7), (.2, 5.1), (2, 6), (3.8, 5.1), (3.6, 3.7), (2, 2.8)],), '9': ([(.5, 5.6), (1.8, 6), (3.2, 5.2), (3.9, 3.2), (3.9, 1.5), (3.1, .2), (1.9, 0), (.5, .5), (.1, 1.8), (.7, 3.1), (2, 3.5), (3.2, 3.1), (3.9, 2)],), '-': ([(.4, 3), (2.6, 3)],), '+': ([(.4, 3), (3.6, 3)], [(2, 1.4), (2, 4.6)]), '.': ([(0, 5.9), (0, 6)],), ',': ([(.3, 5.7), (0, 6.8)],), "'": ([(0, 0), (0, 1.3)],), '/': ([(0, 6.3), (2.4, -.3)],), '!': ([(0, 0), (0, 4)], [(0, 5.9), (0, 6)]), ':': ([(0, 2), (0, 2.1)], [(0, 5), (0, 5.1)]), '%': ([(0, 6), (4, 0)], [(.6, .6), (.6, .7)], [(3.4, 5.3), (3.4, 5.4)])}
def _run(t, gap): return sum((max(x for l in GLYPH[c] for x, _ in l) if c in GLYPH else 2.) + gap for c in t) - gap
def block(d, xy, t, h, fill, pen=.95, wide=1., gap=1.7, anchor='m'):
    """Plain capitals like the ones on machines and tins, h high, drawn with one pen."""
    u = h / (6 + pen); x = xy[0] - {'l': 0, 'm': .5, 'r': 1}[anchor] * _run(t, gap) * u * wide; y = xy[1] - h / 2 + pen * u / 2; w = max(pen * u, 1)
    for c in t:
        for l in GLYPH.get(c, ()): q = [(x + a * u * wide, y + b * u) for a, b in l]; d.line(q, fill=fill, width=max(int(round(w)), 1), joint='curve'); [d.ellipse((a - w / 2, b - w / 2, a + w / 2, b + w / 2), fill=fill) for a, b in (q if len(q) > 2 else q)]
        x += ((max(a for l in GLYPH[c] for a, _ in l) if c in GLYPH else 2.) + gap) * u * wide
def art(W, H, f, bg=(0, 0, 0, 0), up=2):
    """A picture with see-through parts, drawn at twice the size. f(d, W, H) draws it, and may give back another one."""
    im = Image.new('RGBA', (W * up, H * up), bg); d = ImageDraw.Draw(im); r = f(d, W * up, H * up); return (r if isinstance(r, Image.Image) else im).resize((W, H), Image.LANCZOS)
def turn(im, a): return im.rotate(a, expand=True, resample=Image.BICUBIC)

# ---------------------------------------------------------------- the workshop
def P_(im, w, h, at=None, **k):
    """A print: w by h metres, flat on its place (out along z), or round an upright y with r. Wears off with age; tall makes it stand out (or in)."""
    return dict(im=im, w=w, h=h, at=np.eye(4) if at is None else at, **k)
class Shop(Kit):
    def __init__(s, **mats): super().__init__(); s.mats = {**MATS, **mats}
    def here(s): return (s._xf[0] if s._xf else np.eye(4)) @ s._m
    def mat(s, m, name='m'): name = f'{name}~{len(s.mats)}'; s.mats[name] = m; return name
    def on(s, base, *prints):
        """The same stuff with prints on it. Their places are measured from where the kit is now."""
        L = [{'rough': None, 'age': .35, 'tall': 0., 'deep': .02, 'r': None, 'metal': None, **p, 'inv': np.linalg.inv(s.here() @ p['at']), 'A': np.asarray(p['im'].convert('RGBA'), float) / 255.} for p in prints]
        def look(g, p):
            q = put(p['inv'], g.w); n = g.n @ np.linalg.inv(p['inv'])[:3, :3]; A = p['A']
            if p['r']: a = np.arctan2(q[:, 0], q[:, 2]); u = a * p['r'] / p['w'] + .5; ok = (n[:, 0] * np.sin(a) + n[:, 2] * np.cos(a) > .25) & (np.abs(np.hypot(q[:, 0], q[:, 2]) - p['r']) < p['deep'])
            else: u = q[:, 0] / p['w'] + .5; ok = (np.abs(q[:, 2]) < p['deep']) & (n[:, 2] > .2)
            v = .5 - q[:, 1] / p['h']; ok &= (u > 0) & (u < 1) & (v > 0) & (v < 1); a = np.zeros(len(u)); C = np.zeros((len(u), 3))
            if ok.any(): at_ = [clamp(v[ok] * A.shape[0] - .5, 0, A.shape[0] - 1), clamp(u[ok] * A.shape[1] - .5, 0, A.shape[1] - 1)]; a[ok] = map_coordinates(A[..., 3], at_, order=1); C[ok] = np.stack([map_coordinates(A[..., k] * A[..., 3], at_, order=1) for k in range(3)], -1) / np.maximum(a[ok], 1e-4)[:, None]
            return C, a
        def c(g):
            C, r, z = s.mats[base][0](g)
            for p in L:
                D, a = look(g, p); w = a * (1 - step(.52, .66, fbm(_o(g) * 46, 4) + .35 * g.edge + .30 * (p['age'] - .6)) * min(p['age'] * 2, 1)); C = mix(C, D * (.86 + .22 * fbm(_o(g) * 30, 3))[:, None], w)
                if p['rough'] is not None: r = r * (1 - w) + p['rough'] * w
                if p['metal'] is not None: z = z * (1 - w) + p['metal'] * w
            return C, r, z
        def h(g):
            m = s.mats[base][1]; y = m(g) if m else np.zeros(len(g.q))
            for p in L: y = y + (p['tall'] * look(g, p)[1] if p['tall'] else 0)
            return y
        return s.mat((c, h if s.mats[base][1] or any(p['tall'] for p in L) else None), base.split('~')[0])
    def shares(s, top=30):
        """Who takes up the texture, and who the triangles."""
        L = {}; [L.__setitem__(q, L.get(q, 0) + np.linalg.norm(np.cross(p['v'][p['t'][:, 1]] - p['v'][p['t'][:, 0]], p['v'][p['t'][:, 2]] - p['v'][p['t'][:, 0]]), axis=1).sum() / 2 * p['den'] ** 2) for p in s.parts for q in [(p['node'], p['mat'].split('~')[0])]]; a = sum(L.values()); N = {}; [N.__setitem__((p['node'], p['mat'].split('~')[0]), N.get((p['node'], p['mat'].split('~')[0]), 0) + len(p['t'])) for p in s.parts]; print('triangles, before the hidden ones go:', sum(N.values()), '  '.join(f'{n}/{m} {t}' for (n, m), t in sorted(N.items(), key=lambda q: -q[1])[:top])); print('  '.join(f'{n}/{m} {100 * x / a:.1f}%' for (n, m), x in sorted(L.items(), key=lambda q: -q[1])[:top]), f'of {a:.2f}')
    def bake(s, name, size=1024, mats=None, *a, fine_n=2, **k):
        if 'SHARES' in os.environ: s.shares(); return
        import xatlas
        s.parts = chop(s.parts); was, xatlas.Atlas = xatlas.Atlas, _Tight
        try: super().bake(name, size, {**s.mats, **(mats or {})}, *a, **k)
        finally: xatlas.Atlas = was
        pack(name, fine_n)
class _Tight:
    """xatlas, made to fill the square: it lays things out on a sheet of any shape, which is then squeezed. Here it may try a few sizes, and the best goes: many texels, and nearly as many one way as the other."""
    Plain = __import__('xatlas').Atlas
    def __init__(s): s.m, s.a = [], None
    def add_mesh(s, *q): s.m.append(q)
    def __getitem__(s, i): return s.a[i]
    def go(s, c, o, brute, scale): a = s.Plain(); [a.add_mesh(*q) for q in s.m]; o.bruteForce = brute; o.resolution = 0; o.padding = 3; o.texels_per_unit = scale; a.generate(c, o); return a
    def generate(s, c, o):
        z = o.resolution; a = s.go(c, o, False, 300.); k = 300. * z / max(a.width, a.height); s.a = s.go(c, o, False, k); best = k * z / max(s.a.width, s.a.height)
        if 'SMALL' in os.environ: return
        for f in (.96, 1., 1.04, 1.08, 1.12):
            a = s.go(c, o, True, k * f); long = max(a.width, a.height) / min(a.width, a.height); v = k * f * z / np.sqrt(a.width * a.height) / max(1, long / 1.18)
            if a.atlas_count == 1 and v > best: s.a, best = a, v
        print('sheet', s.a.width, 'by', s.a.height, s.a.chart_count, 'charts', f'filled {s.a.utilization:.2f}', f'{1000 / best:.2f} mm a texel, before what is finer or coarser')

def slim(name):
    """The same model in little more than half the space: which way a corner looks and where it is on the texture need no more than 16 bits."""
    f = os.path.join(OUT, name + '.glb'); b = open(f, 'rb').read(); L = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + L]); d = b[28 + L:]; out, views = b'', []; want = {}
    if 'extensionsUsed' in j: return
    for m in j['meshes']:
        for p in m['primitives']: want.update({p['attributes'][k]: k for k in p['attributes']})
    for i, a in enumerate(j['accessors']):
        v = j['bufferViews'][a['bufferView']]; c = dict(SCALAR=1, VEC2=2, VEC3=3, VEC4=4)[a['type']]; k = want.get(i); o = v.get('byteOffset', 0) + a.get('byteOffset', 0); new = dict(buffer=0, target=v['target'])
        if a['componentType'] != 5126 or k == 'POSITION': raw = d[o:o + a['count'] * c * {5126: 4, 5125: 4, 5123: 2}[a['componentType']]]
        else:
            q = np.frombuffer(d, '<f4', a['count'] * c, o).reshape(-1, c); t, code, top = dict(NORMAL=('<i2', 5122, 32767), TANGENT=('i1', 5120, 127), TEXCOORD_0=('<u2', 5123, 65535))[k]; q = np.round(np.clip(q, 0 if t == '<u2' else -1, 1) * top).astype(t); q = np.c_[q, np.zeros(len(q), t)] if c == 3 else q; raw = np.ascontiguousarray(q).tobytes(); a.update(componentType=code, normalized=True); new.update(byteStride=q.shape[1] * q.itemsize) if c == 3 else None
        raw += b'\0' * (-len(raw) % 4); a.pop('byteOffset', None); a['bufferView'] = len(views); views.append({**new, 'byteOffset': len(out), 'byteLength': len(raw)}); out += raw
    j['bufferViews'] = views; j['buffers'] = [dict(byteLength=len(out))]; j['extensionsUsed'] = ['KHR_mesh_quantization']; js = json.dumps(j, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4)
    with open(f, 'wb') as h: h.write(struct.pack('<4sII', b'glTF', 2, 28 + len(js) + len(out)) + struct.pack('<I4s', len(js), b'JSON') + js + struct.pack('<I4s', len(out), b'BIN\0') + out)
@njit(cache=False)
def near(A, T):
    """Every number is what its neighbours foretell, or a whole number of steps beside that, and never more than T off. What is left over packs very small."""
    H, W, C = A.shape; O = np.zeros((H, W, C), np.uint8); R = np.zeros((H, W, C), np.uint8)
    for y in range(H):
        for x in range(W):
            for c in range(C):
                a = int(O[y, x - 1, c]) if x else 0; b = int(O[y - 1, x, c]) if y else 0; e = int(O[y - 1, x - 1, c]) if x and y else 0; p = a + b - e; pa, pb, pc = abs(p - a), abs(p - b), abs(p - e); q = a if pa <= pb and pa <= pc else (b if pb <= pc else e)
                s = 2 * T[c] + 1; d = int(A[y, x, c]) - q; k = (abs(d) + T[c]) // s; v = min(max(q + (k * s if d > 0 else -k * s), 0), 255); O[y, x, c] = v; R[y, x, c] = (v - q) & 255
    return R
def pack(name, n=2):
    """The last bits of a texture are noise that nobody sees, not even the graphics chip: without them the files are half as big. The third number of a normal map is not used at all."""
    for k, st in (('a', 1), ('n', n), ('r', 4)):
        f = os.path.join(OUT, f'{name}_{k}.png'); A = np.asarray(Image.open(f).convert('RGB')).copy(); T = [st] * 3
        if k == 'n': A[..., 2] = 255; T[2] = 0
        R = near(A, np.array(T)); H, W, C = R.shape; B = np.full((H, W * C + 1), 4, np.uint8); B[:, 1:] = R.reshape(H, -1); z = min(((lambda c: c.compress(B.tobytes()) + c.flush())(zlib.compressobj(9, 8, 15, 9, s)) for s in (0, 1)), key=len)
        part = lambda t, d: struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
        with open(f, 'wb') as h: h.write(b'\x89PNG\r\n\x1a\n' + part(b'IHDR', struct.pack('>IIBBBBB', W, H, 8, 2, 0, 0, 0)) + part(b'IDAT', z) + part(b'IEND', b''))
    slim(name)

# ---------------------------------------------------------------- shapes
def board(k, L, w, t, mat, raw, ends=(.05, .05), split=(.35, .10), n=9, m=7, seed=0, bow=.006, b=.003):
    """Along x, its middle at the origin. ends: how ragged each end is. split: where across it a crack runs in from the far end, and how far. raw: what it is like inside."""
    r = np.random.RandomState(seed); z = np.linspace(-w / 2 + b, w / 2 - b, n); s0 = lerp(z[0], z[-1], split[0]); j = int(np.argmin(np.abs(z[1:-1] - s0))) + 1; z = np.sort(np.r_[np.delete(z, j), s0 - .0012, s0 + .0012]); n = len(z)
    top = [(-w / 2, t / 2 - b)] + [(q, t / 2) for q in z] + [(w / 2, t / 2 - b)]; ring = top + [(q, -y) for q, y in top[::-1]]
    def far(e, side): f = lambda q: (.75 * noise(V(q * 55 + seed * 7.1, side * 3.7, .5)[None])[0] + .5 * noise(V(q * 240, side * 5.3 + seed, .2)[None])[0]) * e; return [f(q) + .25 * e * noise(V(q * 90, y * 60, side * 9.)[None])[0] for q, y in ring]
    a, c = far(ends[0], 0), far(ends[1], 1); jag = [np.zeros(len(ring)), np.zeros(len(ring))]
    for i, (q, y) in enumerate(ring): c[i] += split[1] * max(0, 1 - abs(q - s0) / .0013) if abs(q - s0) < .0016 else 0
    xs = np.r_[-L / 2, -L / 2 + ends[0] * 1.3 + .02, np.linspace(-L * .30, L * .30, max(m - 4, 1)), L / 2 - max(ends[1] * 1.3, split[1]) - .02, L / 2]; R_ = []
    for i, x in enumerate(xs):
        o = np.array(a) if i == 0 else -np.array(c) if i == len(xs) - 1 else np.zeros(len(ring)); u = x / L; dent = [.0022 * (noise(V(x * 9, q * 30, y * 40)[None])[0] - .5) * (abs(q) > w * .45) for q, y in ring]
        R_.append([V(x + o[e], y + bow * (1 - 4 * u * u) + .0025 * u * q / w * 8 + dent[e], q + .004 * np.sin(u * 5 + seed)) for e, (q, y) in enumerate(ring)])
    k.loft(R_, mat, (False, False), 40, grain=0); q = k.parts[-1]; q['t'] = q['t'] if np.einsum('ij,ij->i', q['v'][q['t'][:, 0]] - q['v'].mean(0), np.cross(q['v'][q['t'][:, 1]] - q['v'][q['t'][:, 0]], q['v'][q['t'][:, 2]] - q['v'][q['t'][:, 0]])).sum() > 0 else q['t'][:, ::-1]
    for s, Q in ((-1, R_[0]), (1, R_[-1])): u, l = np.array(Q[:n + 2]), np.array(Q[n + 2:][::-1]); k.grid([u, u * .6 + l * .4 - V(s * .004, 0, 0), l], raw, 30, flip=s > 0, grain=1)
    return z
def slivers(k, places, mat, seed=0, n=4):
    """Long thin splinters: (where it is rooted, where it points, how thick)."""
    r = np.random.RandomState(seed)
    for a, b, th in places: a, b = V(*a), V(*b); f = b - a; ln = np.linalg.norm(f); x = np.cross(f / ln, V(.2, 1, .1)); x /= np.linalg.norm(x); y = np.cross(f / ln, x); k.loft([[a + f * t + s * th * (np.cos(q) * x + .55 * np.sin(q) * y) + V(*r.randn(3)) * ln * .008 * (t > 0) for q in np.arange(n) / n * tau] for t, s in ((0, 1.), (.55, .7), (1, .04))], mat, (False, True), 30)
def nail(k, at, way, L=.03, bend=0., mat='nail', r=.0018, head=.0046, side=(1, 0, 0)):
    """Sticking out of something, bent over or not."""
    f = V(*way) / np.linalg.norm(way); s = V(*side); at = V(*at); P = [at - f * .003, at + f * L * .45, at + f * L * (.80 - .12 * abs(bend)) + s * bend * L * .30, at + f * L * (1 - .45 * abs(bend)) + s * bend * L * .75]; k.tube(P, r, mat, 5, False); d = P[-1] - P[-2]; d /= np.linalg.norm(d); k.rod(P[-1] - d * .0004, P[-1] + d * .0010, head, mat, 8, .0003)
def nails(k, spots, mat='nail', n=(0, 1, 0), r=.0042): [k.bolt(q, n, r, mat) for q in spots]
def sheet(k, P, th, mat, edge=None, back=None, angle=60, sides=(1, 1, 1, 1), grain=None, less=1., out=None):
    """A grid of points with a thickness. The front is where i x j points. sides: which edges it shows (first i, last i, first j, last j). less: how much finer or coarser its back is painted. out: a way its front looks, if you do not want to count."""
    P = np.asarray(P, float); N = np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1)); P, N = (P[::-1], -N[::-1]) if out is not None and (N @ V(*out)).sum() < 0 else (P, N); N /= np.maximum(np.linalg.norm(N, axis=2, keepdims=True), 1e-9); A, B = P + N * th / 2, P - N * th / 2; k.grid(A, mat, angle, grain=grain); q = k.parts[-1]
    with k.fine(less): k.grid(B, back or mat, angle, flip=True, grain=grain)
    for s, a, b in zip(sides, (A[0], A[-1][::-1], A[::-1, 0], A[:, -1]), (B[0], B[-1][::-1], B[::-1, 0], B[:, -1])):
        if s: k.grid([b, a], edge or mat, 40)
    return q
def turned(k, a, b, prof, mat, n=12, up=(0, 0, 1), angle=66):
    """A leg from a to b, turned: (how far along, how thick)."""
    a, b = V(*a), V(*b); L = np.linalg.norm(b - a)
    with k.at(look(a, b - a, up)): k.loft([[V(r * np.cos(q), r * np.sin(q), t * L) for q in np.arange(n) / n * tau] for t, r in prof], mat, (True, True), angle, grain=2)
def folds(p, k=1.): a = noise(p); b = noise(p * 2.1 + 7); f = lambda q: np.exp(-((q - .5) / .13) ** 2); return k * (f(a) + .40 * f(b))
def heap(k, at, size, mat, seed=0, n=26, m=9, sink=.35, fold=.35, freq=1.7):
    """Cloth somebody dropped: it lies in soft folds, and its rim lies on what is under it."""
    c = np.random.RandomState(seed).rand(3) * 9; P = []; at, size = V(*at), V(*size)
    for i in range(m + 1):
        r = i / m; ring = []
        for j in range(n):
            a = j / n * tau; e = 1 + .22 * (noise(V(np.cos(a) * 1.7 + c[0], np.sin(a) * 1.7 + c[1], c[2])[None])[0] - .5) * 2; d = V(np.cos(a) * r * e, 0, np.sin(a) * r * e); y = np.sqrt(max(1 - r ** 2.4, 0)) * (1 - sink) + sink * (1 - r); w = d * freq + c + .5 * noise((d * 2.1 + c)[None])[0]; y = y * (.72 + .3 * fold) + fold * (folds(w[None])[0] - .5) * min(1, (1 - r) * 3 + .15); ring.append(at + size * V(d[0], max(y, 0) if r < 1 else -.10, d[2]))
        P.append(ring)
    P = np.array(P); [P[1:-1].__setitem__((..., 1), (P[:-2, :, 1] + P[2:, :, 1] + 2 * P[1:-1, :, 1] + np.roll(P, 1, 1)[1:-1, :, 1] + np.roll(P, -1, 1)[1:-1, :, 1]) / 6) for _ in range(2)]; P[0] = P[1].mean(0) * V(0, 1, 0) + P[0] * V(1, 0, 1); return k.grid(P, mat, 85, True, True)
LEAF = [(0, .16), (.12, .30), (.32, .46), (.55, .48), (.78, .30), (1., .0)]
def leaf(k, at, way, up, L, mat, curl=.25, wide=1., n=5):
    """One leaf, folded along its rib, seen from both sides."""
    f = V(*way); f = f / np.linalg.norm(f); u = V(*up); s = np.cross(f, u); s /= np.linalg.norm(s); u = np.cross(s, f); T_ = np.linspace(0, 1, n); W = np.interp(T_, *zip(*[(a, b) for a, b in LEAF])); P = [[V(*at) + L * (f * t + u * (-curl * t * t + (.10 if e else 0)) + s * e * w * wide * .62) for e in (-1, 0, 1)] for t, w in zip(T_, W)]
    k.grid(P, mat, 80, grain=2); p = k.parts[-1]; q = np.array([[e * w * wide * .62 * L, 0, (t - .5) * L] for t, w in zip(T_, W) for e in (-1, 0, 1)]); p['q'] = q; p['half'] = V(L * .3, .001, L / 2); k.parts.append({**p, 't': p['t'][:, ::-1], 'v': p['v'] - u * .0004})

def ribbon(k, C, N, X, mat, angle=60, closed=False):
    """A strip along a line. C: where it runs, N: which way it looks there, X: its outline across: (how far to its right, how far out). Its own z is how far along it you are, so that stitches and teeth follow it."""
    C, N = np.asarray(C, float), np.broadcast_to(np.asarray(N, float), np.shape(C)); f = np.gradient(C, axis=0)
    if closed: f[0] = f[-1] = C[1] - C[-2]
    f /= np.maximum(np.linalg.norm(f, axis=1), 1e-9)[:, None]; sd = np.cross(f, N); sd /= np.maximum(np.linalg.norm(sd, axis=1), 1e-9)[:, None]; n = np.cross(sd, f); arc = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; arc = arc - arc[-1] / 2
    p = k.grid([[c + s_ * x + n_ * y for x, y in X] for c, s_, n_ in zip(C, sd, n)], mat, angle, flip=True, grain=2); p['q'] = np.array([[x, y, a] for a in arc for x, y in X], float); p['half'] = V(max(abs(x) for x, _ in X), .001, arc[-1]); p['bent'] = True; return p
def spun(path, r, k, mat, n=8, flat=1., up=(0, 1, 0), caps=True, turns=0.):
    """A rope or a sleeve: a tube whose own z runs along it."""
    path = np.asarray(path, float); p = k.tube(path, r, mat, n, caps, 70, up, flat); arc = np.r_[0, np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]; r = np.broadcast_to(r, len(path)); p['q'] = np.array([[r[i] * np.cos(a), r[i] * np.sin(a), arc[i] - arc[-1] / 2] for i in range(len(path)) for a in np.arange(n) / n * tau]); p['half'] = V(r.max(), r.max(), arc[-1] / 2); p['bent'] = True; return p

def decal(k, base, f, mat, n=(9, 5), den=4.):
    """A piece of the surface of the part base, painted finer, for what is printed on it. f(u, v): where, a hair above it, u to the right and v up, from -.5 to .5."""
    m = k.mats[mat]; g_ = lambda g: Spot(**{**g.__dict__, 'edge': 0 * g.edge, 'cav': 0 * g.cav + 1}); mat = k.mat((lambda g: m[0](g_(g)), (lambda g: m[1](g_(g))) if m[1] else None), mat.split('~')[0])                   # its rim is not an edge that anything wears off
    with k.fine(den): p = k.grid([[V(*f(u, v)) for u in np.linspace(-.5, .5, n[0])] for v in np.linspace(.5, -.5, n[1])], mat, 60)
    if base is not None: A = np.linalg.lstsq(np.c_[base['v'], np.ones(len(base['v']))], base['q'], rcond=None)[0]; p.update(q=np.c_[p['v'], np.ones(len(p['v']))] @ A, seed=base['seed'], half=base['half'])
    return p
def chop(parts, L=.40):
    """Long strips in pieces, because a long bent one leaves holes in the texture that nothing fits into."""
    out = []
    for p in parts:
        z = np.unique(np.round(p['q'][:, 2], 6)) if p.get('bent') else np.zeros(1); n = int(np.ceil((z[-1] - z[0]) / L))
        if n < 2 or len(z) < n + 1: out.append(p); continue
        c = z[np.round(np.linspace(0, len(z) - 1, n + 1)).astype(int)]; m = p['q'][p['t']][:, :, 2].mean(1); out += [{**p, 't': p['t'][w]} for a, b in zip(c, c[1:]) for w in [(m >= a - 1e-5) & (m <= b + 1e-5)] if w.any()]
    return out

# ---------------------------------------------------------------- breaking things
def crisp(p, part):
    """Its vertices, each only once, and only those that are used."""
    ix, tt = np.unique(p['t'], return_inverse=True); part.update(v=p['v'][ix], q=p['q'][ix], t=tt.reshape(-1, 3)); return part
def smash(k, part, f, th=.003, inner=None, raw=None, size=.03, depth=.12, rough=.0):
    """Takes away what lies where f(points) < 0, and gives what is left a thickness: its inside, down to depth from the break, and the raw broken rim. size: how finely the break is cut."""
    v, t, q = part['v'], part['t'], part['q']
    for _ in range(9):                                                               # smaller triangles, but only where the break runs
        F = f(v)[t]; e = np.stack([np.linalg.norm(v[t[:, (i + 1) % 3]] - v[t[:, i]], axis=1) for i in range(3)], 1); long = e.max(1); near = (np.abs(F).min(1) < long * .8) | ((F > 0).any(1) & (F <= 0).any(1)); go = near & (long > size)
        if not go.any(): break
        nv, nq, nt, mid = list(v), list(q), [], {}
        for i, tr in enumerate(t):
            if not go[i]: nt.append(tr); continue
            j = int(np.argmax(e[i])); a_, b_, c_ = tr[j], tr[(j + 1) % 3], tr[(j + 2) % 3]; h = tuple(sorted((tuple(np.round(v[a_], 6)), tuple(np.round(v[b_], 6))))) + (min(a_, b_), max(a_, b_))
            if h not in mid: mid[h] = len(nv); nv.append((v[a_] + v[b_]) / 2); nq.append((q[a_] + q[b_]) / 2)
            m = mid[h]; nt += [(a_, m, c_), (m, b_, c_)]
        v, q, t = np.array(nv), np.array(nq), np.array(nt, int)
    F = f(v); f3 = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); same = np.unique(np.round(v, 6), axis=0, return_inverse=True)[1].ravel(); N = np.zeros((same.max() + 1, 3)); [np.add.at(N, same[t[:, i]], f3) for i in range(3)]; N = N[same]; N /= np.maximum(np.linalg.norm(N, axis=1), 1e-12)[:, None]
    nv, nq, nn, nf, nt, cut, rim = list(v), list(q), list(N), list(F), [], {}, []
    def at(a, b):
        h = (min(a, b), max(a, b))
        if h not in cut: w = F[a] / (F[a] - F[b]); cut[h] = len(nv); nv.append(v[a] + (v[b] - v[a]) * w); nq.append(q[a] + (q[b] - q[a]) * w); nn.append(N[a] + (N[b] - N[a]) * w); nf.append(0.)
        return cut[h]
    for tr in t:
        s = F[tr] > 0; c = int(s.sum())
        if c == 3: nt.append(tuple(tr))
        elif c: j = int(np.argmax(s)) if c == 1 else (int(np.argmin(s)) + 1) % 3; a_, b_, c_ = tr[j], tr[(j + 1) % 3], tr[(j + 2) % 3]; x, y = (at(a_, b_), at(c_, a_)) if c == 1 else (at(b_, c_), at(c_, a_)); nt += [(a_, x, y)] if c == 1 else [(a_, b_, x), (a_, x, y)]; rim.append((x, y))
    v, q, N, F, t = np.array(nv), np.array(nq), np.array(nn), np.array(nf), np.array(nt, int).reshape(-1, 3); crisp(dict(v=v, q=q, t=t), part)
    if not len(rim): return part
    was, xf = k._m, k._xf; k._m, k._xf = np.eye(4), None; low = v - N * th; near = F[t].min(1) < depth; ix, tt = np.unique(t[near], return_inverse=True); p = k.add(low[ix], tt.reshape(-1, 3)[:, ::-1], inner or part['mat'], part['angle'])
    a, b = np.array(rim).T; w = np.random.RandomState(len(rim)).rand(len(v), 3) - .5; mid_ = (v + low) / 2 + w * rough; P = np.concatenate([v[a], v[b], mid_[a], mid_[b], low[a], low[b]]); n = len(a); i = np.arange(n); T_ = np.concatenate([np.stack(z, 1) for z in ((i + n, i, i + 2 * n), (i + n, i + 2 * n, i + 3 * n), (i + 3 * n, i + 2 * n, i + 4 * n), (i + 3 * n, i + 4 * n, i + 5 * n))]); k.add(P, T_, raw or inner or part['mat'], 50); k._m, k._xf = was, xf; return part
def warp(parts, f):
    for p in parts: p['v'] = f(p['v'])
def home(name, *nodes):
    """Modelled apart from each other, but their origins are where the model's is."""
    import struct
    f = os.path.join(OUT, name + '.glb'); b = open(f, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; g = json.loads(b[20:20 + n]); [q.pop('translation', None) for q in g['nodes'] if q['name'] in nodes]; js = json.dumps(g, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4)
    open(f, 'wb').write(struct.pack('<4sII', b'glTF', 2, len(b) - n + len(js)) + struct.pack('<I4s', len(js), b'JSON') + js + b[20 + n:])
def jag(p, seed=0, big=9., small=45., k=.5): p = p + seed * 3.17; return (noise(p * big) - .5) * 2 + k * (noise(p * small + 5) - .5) * 2

# ---------------------------------------------------------------- what things are made of
def _sh(g, a=1.): return g.seed[:, None] * V(17.3, 31.7, 11.9) * a
def timber(tone=(.30, .205, .125), dark=(.120, .070, .038), ring=.0055, grey=0., gloss=.78, crack=.5, knots=2, saw=0., raw=0., dirt=.9, wear=.4, pale=(.560, .430, .265), holes=(), dents=.5):
    """Sawn wood: rings cut lengthways, knots the rings go round, fibres, checks, and pale where it broke. holes: (along, across) in metres from the middle, where nails were."""
    tone, dark, pale = (np.asarray(q, float) for q in (tone, dark, pale))
    def grain(g):
        q, s = g.q, g.seed; z = q[:, 2]; hz, wide = g.half[:, 2], g.half[:, 0] > g.half[:, 1]; w = np.where(wide, q[:, 0], q[:, 1]); hw = np.maximum(g.half[:, 0], g.half[:, 1]); wob = fbm(q * V(9, 9, 1.7) + _sh(g), 3) - .44; a = s * 6.283; far = .035 + .09 * frac(s * 7.77); rr = np.hypot(q[:, 0] + np.cos(a) * far, q[:, 1] + np.sin(a) * far) + .024 * wob; kd = np.full(len(z), 9.)
        for i in range(knots): d = np.hypot(w - (frac(s * (31.1 + 9.1 * i)) * 2 - 1) * hw * .75, (z - (frac(s * (13.7 + 5.3 * i)) * 2 - 1) * hz * .85) * .62) * (1 + 1.2 * frac(s * 3.3 + i * .37)); kd = np.minimum(kd, d); rr = rr + .011 * np.exp(-(d / .017) ** 2)
        f = frac(rr / ring); late = step(.30, .92, f) * step(1., .955, f); fib = fbm(q * V(430, 430, 15) + _sh(g), 2); ck = step(.78, .90, 1 - np.abs(fbm(q * V(70, 70, 3.2) + _sh(g) + 5, 2) - .5) * 5.2 * (1.3 - .55 * crack)) * step(.40, .62, fbm(q * V(9, 9, 5) + _sh(g) + 21, 2)) * crack; return late, wob, fib, kd, ck
    def bare(g): return step(raw, raw * .35, g.half[:, 2] - np.abs(g.q[:, 2]) + raw * 1.1 * (fbm(g.q * V(160, 160, 9) + _sh(g), 3) - .45)) if raw else np.zeros(len(g.q))
    def hole(g):
        if not len(holes): return np.zeros(len(g.q)), np.zeros(len(g.q))
        w = np.where(g.half[:, 0] > g.half[:, 1], g.q[:, 0], g.q[:, 1]); d = np.min([np.hypot(g.q[:, 2] - a, w - b) for a, b in holes], 0); e = np.min([np.hypot((g.q[:, 2] - a) * .28, w - b) for a, b in holes], 0); return step(.0034, .0020, d), step(.013, .002, e + .006 * (fbm(g.q * 160, 2) - .4))
    def c(g):
        late, wob, fib, kd, ck = grain(g); C = mix(np.tile(tone, (len(fib), 1)), dark, clamp(.62 * late * (.65 + wob) + .85 * (fib - .40) + .10 * (g.seed - .5), 0, 1)); C = C * (.78 + .46 * fbm(g.q * V(11, 11, 1.8) + _sh(g) + 3, 3))[:, None]; C = mix(C, dark * .55, step(.0125, .0060, kd)); C = mix(C, dark * .30, step(.0018, .0006, np.abs(kd - .0100)) * .8); C = mix(C, V(.285, .270, .245) * (.62 + .75 * fib)[:, None], grey * clamp(.75 + 1.2 * wob - .4 * late, 0, 1)); C = mix(C, C * .20, ck)
        b = bare(g); C = mix(C, pale * (.70 + .45 * fib + .15 * late)[:, None], b); e = step(.30, .85, g.edge + .4 * (fbm(g.q * V(60, 60, 25), 3) - .45)); C = mix(C, tone * 1.12 + .02, e * wear * .6 * (1 - b)); H, u = hole(g); C = mix(C, V(.115, .050, .024), u * .72); C = mix(C, .010, H); C, r = _grime(g, C, gloss + .20 * (fib - .45) + .10 * b, dirt); return C, clamp(r, .2, 1), np.zeros(len(r))
    def h(g):
        late, wob, fib, kd, ck = grain(g); b = bare(g); y = (.00022 + .0005 * grey) * late + (.00035 + .0012 * b) * fib - .0024 * ck + .0006 * step(.012, .008, kd) - .0014 * dents * step(.60, .70, fbm(g.q * V(34, 34, 22) + _sh(g), 3)) - .0010 * step(.5, 1., g.edge) * fbm(g.q * V(70, 70, 30), 2) - .003 * hole(g)[0]
        return y + (saw * .00022 * np.sin(g.q[:, 2] / .0042 + 5 * wob) if saw else 0)
    return c, h
def coated(tone, base, much=.45, first=None, gloss=.45, brush=1., bald=None, dirt=1., size=1.):
    """Paint on something: brush lines, chips with an older coat at their rim, and bare where it was used. bald(w): how much it was rubbed there. size: of the chips."""
    tone = np.asarray(tone, float); first = None if first is None else np.asarray(first, float)
    def m(g): p = g.q * V(26, 26, 9) / size + _sh(g); return .60 * fbm(p, 4) + .22 * fbm(g.q * V(150, 150, 60) + _sh(g), 2) + .62 * g.edge * much + .20 * (much - .5) + (.30 * bald(g.w) if bald else 0)
    def c(g):
        C, r, z = base[0](g); k = m(g); f = fbm(g.q * V(300, 300, 7) + _sh(g), 2); D = tone * (.80 + .22 * f * brush + .26 * fbm(_o(g) * 5, 3))[:, None]; D = mix(D, D * V(.86, .74, .52), step(.45, .8, fbm(g.w * 6 + 2, 4)) * .5); D, r2 = _grime(g, D, gloss + .22 * (f - .4), dirt); w1, w2 = step(.500, .512, k), step(.535, .550, k); D = mix(D, D * .5, step(.482, .500, k) * (1 - w1) * .6)
        if first is not None: D = mix(D, first * (.8 + .3 * f)[:, None], w1)
        w = w2 if first is not None else w1; return mix(D, C, w), r2 * (1 - w) + r * w, z * w
    def h(g): k = m(g); return .00016 * brush * fbm(g.q * V(300, 300, 7) + _sh(g), 2) - .00045 * step(.500, .512, k) - .00035 * step(.535, .550, k) + (base[1](g) if base[1] else 0) * (.20 + .8 * step(.51, .54, k))
    return c, h
def plastic(tone, rough=.42, scuff=.5, grain=.5, dirt=.8, old=.2):
    """Moulded: a fine grain, yellowed, white where it was bent or dragged over concrete."""
    tone = np.asarray(tone, float); y = np.asarray(tone) * V(1.0, .88, .62) + V(.05, .035, .0)
    def sc(g): p = _o(g); return sum(step(.030, .006, np.abs(noise(np.stack([p @ V(np.cos(a), .3, np.sin(a)) * 260, p @ V(-np.sin(a), .5, np.cos(a)) * 9, p[:, 1] * 9 + a], -1)) - .5)) for a in (.4, 1.7, 2.6)) * step(.56, .72, fbm(p * 13 + 5, 3))
    def c(g): p = _o(g); f = fbm(p * 9, 3); s = clamp(sc(g) * scuff + step(.45, .95, g.edge) * scuff * .55 * fbm(p * 60, 2) * 2, 0, 1); C = mix(tone * (.86 + .28 * f)[:, None], y, old * step(.3, .7, fbm(g.w * 5 + 3, 3))); C = mix(C, tone * .45 + .40, s * .55); C, r = _grime(g, C, rough + .16 * (f - .44) + .25 * s, dirt); return C, clamp(r, .06, 1), np.zeros(len(p))
    return c, lambda g: grain * .00010 * fbm(_o(g) * 420, 2) + .0007 * fbm(_o(g) * 12, 2) - .00012 * clamp(sc(g), 0, 1) * scuff
def carton(tone=(.345, .245, .145), damp=.6, y=None):
    """Corrugated cardboard, its ribs standing up the sides, stained where it got wet. Set grain so that z runs with the ribs."""
    tone = np.asarray(tone, float)
    def ribs(g): w = np.where(g.half[:, 0] > g.half[:, 1], g.q[:, 0], g.q[:, 1]); return np.sin(w / .0068 * tau)
    def crease(p): return step(.055, .012, np.abs(noise(p * 11) - .5)) * step(.45, .7, fbm(p * 5 + 9, 2))
    def c(g):
        p = _o(g); f = fbm(p * V(260, 260, 90), 2); C = tone * (.80 + .20 * f + .16 * fbm(p * 4, 3) + .022 * ribs(g))[:, None]; C = mix(C, C * .55, step(.70, .76, fbm(p * 210 + 3, 2)) * .6); a = fbm(g.w * 7 + 3, 4) + (0 if y is None else .55 * step(.10, -.03, g.w[:, 1] - y)); st = step(.50, .56, a) * damp; C = mix(C, C * V(.62, .55, .48), st); C = mix(C, C * .50, damp * np.exp(-((a - .505) / .012) ** 2) * .8)
        C = mix(C, C * 1.35 + .05, (step(.45, .95, g.edge) * .6 + crease(p) * .4) * (1 - .6 * st)); C, r = _grime(g, C, .90 - .25 * st, .9); return C, clamp(r, .3, 1), np.zeros(len(p))
    return c, lambda g: .00016 * ribs(g) + .00025 * fbm(_o(g) * 200, 2) + .0014 * fbm(_o(g) * 13, 3) - .0010 * crease(_o(g))
def flute():
    """The cut edge of it: a wave between two sheets."""
    def c(g): t = g.q[:, 0] / np.maximum(g.half[:, 0], 1e-6) * .5 + .5; t = np.where(g.half[:, 0] < g.half[:, 1], t, g.q[:, 1] / np.maximum(g.half[:, 1], 1e-6) * .5 + .5); w = np.abs(t - .5 - .34 * np.sin(g.q[:, 2] / .0062 * tau)); s = clamp(step(.16, .07, w) + step(.13, .08, np.minimum(t, 1 - t)), 0, 1); C = mix(np.tile(V(.050, .034, .020), (len(t), 1)), V(.42, .31, .19), s); return C, np.full(len(t), .95), np.zeros(len(t))
    return c, None
def bark(tone=(.155, .125, .098), size=1., moss=.35):
    """Furrows along the branch, plates between them, a little green on top."""
    tone = np.asarray(tone, float)
    def f(g): p = g.q * V(1, 1, .24) / size + _sh(g) + .02 * noise(g.q * 14 / size)[:, None]; a = np.abs(noise(p * 62) - .5) * 2; b = np.abs(noise(p * 150 + 9) - .5) * 2; return step(.02, .42, a) * (.7 + .3 * step(.03, .5, b)), b
    def c(g): d, b = f(g); p = _o(g); C = tone * (.35 + .75 * d + .35 * (fbm(p * 120, 2) - .4) + .30 * (fbm(p * 7, 3) - .4))[:, None]; C = mix(C, V(.235, .240, .205), step(.60, .70, fbm(g.w * 26 + 3, 4)) * d * .7); C = mix(C, V(.070, .092, .030), moss * step(.35, .6, fbm(g.w * 9, 3) + .28 * g.n[:, 1]) * .8); C, r = _grime(g, C, .92 - .1 * b, .7); return C, r, np.zeros(len(p))
    return c, lambda g: .0042 * size * f(g)[0] + .0008 * fbm(_o(g) * 130, 2)
def leaves(tone=(.175, .255, .070), brown=.35):
    """Veins, holes at the rim, some already brown. For leaf(): z runs along the rib."""
    tone = np.asarray(tone, float)
    def v(g): z = g.q[:, 2] / g.half[:, 2]; x = np.abs(g.q[:, 0]) / g.half[:, 2]; s = frac((z - x * 1.1) * 4.2); return np.maximum(step(.045, .012, x), step(.10, .03, np.minimum(s, 1 - s)) * step(.02, .10, x) * .8), x, z
    def c(g): e, x, z = v(g); p = _o(g); C = tone * (.70 + .8 * fbm(p * 40, 3))[:, None]; C = mix(C, V(.285, .315, .130), e * .7); C = mix(C, V(.245, .150, .058), step(.70 - .3 * brown, .90 - .3 * brown, fbm(p * 30 + 5, 3) + .35 * x + .15 * np.abs(z)) * .9); return C * (.6 + .4 * g.ao)[:, None], .55 + .25 * fbm(p * 60, 2), np.zeros(len(p))
    return c, lambda g: -.0011 * v(g)[0] + .0006 * fbm(_o(g) * 90, 2)
def textile(paint, weave=.0016, crumple=1., rough=.95, dirt=.7, terry=0.):
    """Woven cloth. paint(q): the colour of a place in the part's own measure; q[:, 0] and q[:, 2] are its width and length."""
    f_ = paint if callable(paint) else lambda q: np.tile(np.asarray(paint, float), (len(q), 1))
    def cr(g): p = _o(g); return folds(p * 17 + .6 * noise(p * 6)[:, None]) + .5 * folds(p * 41 + 3)
    def c(g): p = _o(g); C = f_(g.q) * (.74 + .24 * fbm(p * 300, 2) + .30 * fbm(p * 11, 4) - .06 * cr(g) * crumple)[:, None]; C = mix(C, C * V(.72, .62, .46), step(.42, .75, fbm(g.w * 8 + 1, 4)) * .55 * dirt); C, r = _grime(g, C, np.full(len(p), rough), dirt); return C, r, np.zeros(len(p))
    return c, lambda g: .0030 * crumple * cr(g) + (.00022 + .0008 * terry) * fbm(_o(g) * (420 if terry else 700), 2) + .00012 * np.sin(g.q[:, 0] / weave * tau) * np.sin(g.q[:, 2] / weave * tau)
def zinc(tone=(.34, .355, .36), rust=.5, holes=()):
    """Galvanised iron: flowers in the zinc, white bloom, rust from the edges and from every nail hole down."""
    tone = np.asarray(tone, float)
    def cell(p): q = p * 62; i = np.floor(q + .6 * noise(p * 90)[:, None]); return frac(np.sin(i @ V(12.9898, 78.233, 37.719)) * 43758.5453)
    def rt(g): p = _o(g); d = step(.030, .0, np.min([np.hypot((g.q[:, 2] - a) * .55, g.q[:, 0] - b) for a, b in holes], 0)) if len(holes) else 0.; return clamp(step(.52, .66, fbm(p * 7, 5) + .30 * (rust - .5) + .22 * g.edge + .10 * (1 - g.cav)) + d * .9 * fbm(p * 50, 3) * 1.8, 0, 1)
    def c(g):
        p = _o(g); k = cell(p); C = tone * (.78 + .30 * k + .22 * (fbm(p * 5, 3) - .4))[:, None]; C = mix(C, V(.50, .51, .50), step(.55, .75, fbm(p * 18 + 7, 4)) * .45); s = rt(g); f = fbm(p * 70, 3); C = mix(C, mix(np.tile(V(.105, .045, .022), (len(p), 1)), V(.33, .155, .060), f * 1.6 - .2), s); H = step(.0042, .0030, np.min([np.hypot(g.q[:, 2] - a, g.q[:, 0] - b) for a, b in holes], 0)) if len(holes) else np.zeros(len(p)); C = mix(C, .008, H)
        C, r = _grime(g, C, .44 + .14 * k + .42 * s, .7); return C, clamp(r, .2, 1), clamp(.80 - .8 * s - H, 0, 1)
    return c, lambda g: .0007 * rt(g) * fbm(_o(g) * 90, 3) + .0016 * fbm(_o(g) * 8, 2)
def soaked(m, y=0., mud=.7, deep=.10):
    """What has been floating: dark and filmed below the line, and at the line a rim of silt, more than one where the water has been falling."""
    def d_(g): return g.w[:, 1] - y - .010 * (fbm(g.w * V(8, 8, 8) + 3, 3) - .44) - .004 * (noise(g.w * 60) - .5)
    def c(g):
        C, r, z = m[0](g); d = d_(g); u = step(.004, -.006, d); f = fbm(g.w * V(26, 60, 26) + 9, 4); C = C * (1 - .30 * u - .14 * step(.030, .0, d) * (1 - u))[:, None]; C = mix(C, V(.125, .098, .064) * (.7 + .7 * f)[:, None], mud * clamp(u * (.10 + 1.1 * step(.42, .72, f)) * step(-deep * 3, -.0, d) + step(-.05, -deep, d) * .25, 0, .85)); s = sum(k * np.exp(-((d - o) / .0020) ** 2) * step(.30, .50, fbm(g.w * V(34, 5, 34) + o * 900, 3)) for o, k in ((.001, 1.), (.0085, .6), (.021, .4)))
        C = mix(C, V(.240, .195, .130), clamp(s, 0, 1) * mud); return C, clamp(r * (1 - .35 * u) + .25 * clamp(s, 0, 1), .08, 1), z * (1 - .6 * clamp(s + u * .5, 0, 1) * mud)
    return c, m[1]
def scored(m, much=.5, tone=.45, wide=1.):
    """Long scratches, mostly along the thing."""
    def s(g): p = _o(g); return clamp(sum(step(.018 * wide, .004, np.abs(noise(np.stack([(p[:, 0] + a * p[:, 2]) * 150, p[:, 1] * 150, (p[:, 2] - a * p[:, 0]) * 5 + 9 * a], -1)) - .5)) * step(.50, .62, fbm(p * 8 + 7 * a, 3)) for a in (.12, -.35, .9)), 0, 1) * much
    def c(g): C, r, z = m[0](g); k = s(g); return mix(C, C * .5 + tone * .5, k * .7), clamp(r + .2 * k, .05, 1), z
    return c, lambda g: (m[1](g) if m[1] else 0) - .0003 * s(g)
def chipboard(tone=(.420, .305, .185)):
    """Glued flakes, as it looks where it broke or got wet."""
    def fl(g): p = _o(g); a = noise(p * V(210, 420, 210)); b = noise(p * V(420, 210, 300) + 9); return a, b
    def c(g): a, b = fl(g); C = np.asarray(tone) * (.45 + .75 * a + .35 * b)[:, None]; C = mix(C, V(.150, .090, .045), step(.62, .75, b) * .7); C = mix(C, V(.56, .45, .30), step(.66, .78, a) * .6); C, r = _grime(g, C, np.full(len(a), .95), .7); return C, r, np.zeros(len(a))
    return c, lambda g: .0022 * fl(g)[0] + .0014 * fl(g)[1]
def muddy(m, much=.5, lie=.6, tint=(.128, .098, .062), low=None):
    """Thrown mud: spots and runs, and more of it where it can lie. low: the height below which it was dragged through it."""
    def d(g): p = g.w; s = step(.60, .72, fbm(p * 38, 3) + .10 * much) * .9; b = step(.52, .62, fbm(p * V(7, 5, 7) + 4, 5) + .22 * (much - .5) + lie * .10 * (g.n[:, 1] - .3) + (0 if low is None else .5 * step(.10, 0, p[:, 1] - low))); r = step(.60, .70, fbm(p * V(60, 3.5, 60) + 7, 2)) * step(.46, .56, fbm(p * 6 + 4, 4)) * (np.abs(g.n[:, 1]) < .6); return clamp(np.maximum(np.maximum(s * step(.40, .55, fbm(p * 5 + 9, 3)), b), r * .8), 0, 1) * min(1, much * 1.7)
    def c(g): C, r, z = m[0](g); k = d(g); return mix(C, np.asarray(tint) * (.65 + .8 * fbm(g.w * 50, 3))[:, None], k * .92), r * (1 - k) + (.62 + .3 * fbm(g.w * 20, 2)) * k, z * (1 - k)
    return c, lambda g: (m[1](g) if m[1] else 0) * (1 - .7 * d(g)) + .0011 * d(g) * (.5 + fbm(g.w * 70, 3))
def batt(tone=(.480, .385, .190)):
    """Glass wool that got wet: matted fibres, tufts, dirt that ran down it."""
    def f(g): p = _o(g); a = np.abs(noise(p * V(34, 150, 150) + 2 * noise(p * 21)[:, None]) - .5) * 2; b = np.abs(noise(p * V(150, 40, 150) + 7 + 2 * noise(p * 17)[:, None]) - .5) * 2; return np.minimum(a, b), fbm(p * 30, 4)
    def c(g): a, b = f(g); C = np.asarray(tone) * (.62 + .55 * a + .5 * (b - .4))[:, None]; C = mix(C, V(.56, .50, .36) * (.8 + .4 * a)[:, None], step(.45, .7, b) * .6); C = mix(C, V(.140, .105, .068) * (.7 + .6 * a)[:, None], step(.46, .70, fbm(g.w * 11 + 4, 4)) * .85); C, r = _grime(g, C, np.full(len(a), .98), 1.1); return C, r, np.zeros(len(a))
    return c, lambda g: .0030 * f(g)[0] + .0100 * f(g)[1]
def stitched(m, rows, pitch=.0046, tone=(.46, .42, .33), wide=.0009, sink=.0007):
    """Sewn down along these lines (how far to the side): the thread goes in and out, and the cloth is pulled in."""
    def d(g): x = np.min([np.abs(g.q[:, 0] - r) for r in rows], 0); return x, step(wide * 1.5, wide * .5, x) * step(.38, .26, np.abs(frac(g.q[:, 2] / pitch) - .5))
    def c(g): C, r, z = m[0](g); x, on = d(g); C = mix(C, C * .62, step(.0032, .0006, x) * .7); return mix(C, np.asarray(tone) * (.75 + .4 * fbm(_o(g) * 300, 2))[:, None], on), r * (1 - on) + .8 * on, z * (1 - on)
    return c, lambda g: (m[1](g) if m[1] else 0) - sink * step(.0040, .0004, d(g)[0]) + .0006 * d(g)[1]
def zipper(pitch=.0050, half=.0036, tooth=(.50, .47, .40), tape=(.040, .042, .042), rows=(.0105,), metal=.35):
    """Teeth down the middle, one side between the other's, on a woven tape that is sewn down. For ribbon()."""
    base = stitched(textile(tape, .0012, .15, .9, .8), [q for r in rows for q in (-r, r)], .0042, tuple(np.array(tape) * 1.6 + .05))
    def t(g): x, z = g.q[:, 0], g.q[:, 2]; a = np.abs(frac(z / pitch + .5 * (x > 0)) - .5); return step(half * 1.15, half * .85, np.abs(x)) * step(.36, .22, a + .10 * step(.4, .0, np.abs(x) / half)), step(.0009, .0, np.abs(np.abs(x) - half * 1.35))
    def c(g): C, r, z = base[0](g); k, b = t(g); C = mix(C, C * .35, step(half * 1.5, half, np.abs(g.q[:, 0])) * .8); C = mix(C, np.asarray(tooth) * (.72 + .5 * fbm(_o(g) * 160, 2))[:, None], k); return C, r * (1 - k) + .34 * k, z * (1 - k) + metal * k
    return c, lambda g: base[1](g) + .0013 * t(g)[0] + .0005 * t(g)[1]
def ribbed(m, n, deep=.0008, wide=.5):
    """Grooves along a round thing, all the way round it."""
    f = lambda g: step(-.25, .25, np.cos(np.arctan2(g.q[:, 1], g.q[:, 0]) * n) + (wide - .5) * 2)
    def c(g): C, r, z = m[0](g); return C * (.62 + .38 * f(g))[:, None], r, z
    return c, lambda g: (m[1](g) if m[1] else 0) + deep * f(g)
def smudged(m, much=.6, tone=(.16, .15, .13)):
    """Glass that was in somebody's hand: greasy where the fingers went."""
    def s(g): p = _o(g); return clamp(step(.42, .70, fbm(p * V(60, 60, 34), 3)) * .7 + step(.05, .0, np.abs(frac(noise(p * 55) * 9) - .5) - .25) * step(.5, .62, fbm(p * 40 + 7, 2)) * .5, 0, 1) * much
    def c(g): C, r, z = m[0](g); k = s(g); return mix(C, tone, k * .10), clamp(r + .34 * k, .03, 1), z
    return c, m[1]
