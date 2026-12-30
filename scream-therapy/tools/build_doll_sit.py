#!/usr/bin/env python3
"""The porcelain dolls sitting down ("No Strings Attached"): python3 tools/build_doll_sit.py [rose curls bonnet]. After tools/build_dolls.py.
A skirt that was sculpted standing cannot sit. So here it is cloth: tools/drape.py lets it fall over her legs and the shelf, with all its lace, and that is what gets baked.
The model has two surfaces: everything above the waist as it was, with the sheets of the doll that stands, and her lap, legs and boots with sheets of their own (doll_*_sit).
Same bones as before. Her lap hangs on the hips, and those belong SEAT above the board."""
import sys, json, struct
import numpy as np
import build_dolls as D
from build_dolls import *
from drape import drape
SEAT = .105; BOARD = .660 - SEAT                                      # the hips are at .66 when she stands, and stay there: it is the shelf that comes up from below
ART = OUT

# ---------------------------------------------------------------- how each of them sits
def unit(a): a = V(*a); return a / np.linalg.norm(a)
def frame(a, f): a = unit(a); f = V(*f); f = unit(f - a * (f @ a)); return np.stack([a, f, np.cross(a, f)], -1)
LEGS = {  # knee and ankle of her left leg, then of her right one; how far the foot is stretched; which way the front of a straight leg looks
    'bonnet': dict(L=((.055, .630, .278), (-.026, .668, .546)), R=((-.058, .612, .279), (.026, .606, .553)), foot=(24, 32), front=((.25, 1, 0), (-.42, 1, 0)), edge=.60, back=-.195, flare=21.),      # straight out, one ankle over the other
    'curls': dict(L=((.046, .614, .278), (.030, .345, .318)), R=((-.050, .612, .278), (-.022, .338, .300)), foot=(12, 26), front=(None, None), turn=(-.30, .42), edge=.222, back=-.52, flare=44., pin=.824),     # on the edge, her toes turned in
    'rose': dict(L=((.262, .700, .190), (.400, .601, -.020)), R=((.032, .612, .260), (.2575, .600, .103)), foot=(40, 44), front=(None, None), edge=.58, back=-.215, flare=17.)}                      # both legs to one side, under her
def legs(o, t=1.):
    """Where the legs are at 0 (standing) to 1 (sat down): for each side three turns and the points they turn about."""
    out = []
    for i, m in enumerate((1, -1)):
        hi, kn, an = HI * V(m, 1, 1), KN * V(m, 1, 1), AN * V(m, 1, 1); k, a = map(lambda q: V(*q), o['LR'[i]]); d1, d2 = unit(k - hi), unit(a - k); s1, s2 = unit(kn - hi), unit(an - kn); l1, l2 = np.linalg.norm(kn - hi), np.linalg.norm(an - kn)
        f = o['front'][i]; straight = f is not None; f1 = V(*f) if straight else -(d2 - d1 * (d2 @ d1)); f2 = V(*f) if straight else d1 - d2 * (d1 @ d2)
        A1, A2 = frame(d1, f1) @ frame(s1, (0, 0, 1)).T, frame(d2, f2) @ frame(s2, (0, 0, 1)).T; ph = np.radians(o['foot'][i]); f2 = unit(f2 - d2 * (f2 @ d2)); toe = np.cos(ph) * f2 + np.sin(ph) * d2; sole = np.cos(ph) * d2 - np.sin(ph) * f2
        if 'turn' in o: q = o['turn'][i]; toe = np.array([toe[0] * np.cos(q) + toe[2] * np.sin(q), toe[1], toe[2] * np.cos(q) - toe[0] * np.sin(q)]); sole = np.array([sole[0] * np.cos(q) + sole[2] * np.sin(q), sole[1], sole[2] * np.cos(q) - sole[0] * np.sin(q)])
        A3 = frame(sole, toe) @ frame((0, -1, 0), (0, 0, 1)).T
        if t < 1: A1, A2, A3 = (part(q, t) for q in (A1, A2, A3))
        k = hi + A1 @ (kn - hi); a = k + A2 @ (an - kn); out.append((hi, kn, an, A1, A2, A3, k, a))
    return out
def part(A, t):
    from scipy.spatial.transform import Rotation as Q
    return Q.from_rotvec(Q.from_matrix(A).as_rotvec() * t).as_matrix()
def solids(o):
    def f(t):
        c = [((0, .860, 0), (0, .720, -.004), .094, .092), ((-.052, .655, -.010), (.052, .655, -.010), .080, .080)]
        for hi, kn, an, A1, A2, A3, k, a in legs(o, t):
            foot = lambda q: a + A3 @ V(*q); c += [(hi, k, .054, .043), (k, a, .042, .031), (foot((0, .01, -.005)), foot((0, -.050, -.014)), .032, .032), (foot((0, -.050, -.010)), foot((.003, -.050, .092)), .031, .028)]
        return np.array([q[0] for q in c], float), np.array([q[1] for q in c], float), np.array([q[2] for q in c]), np.array([q[3] for q in c])
    return f

# ---------------------------------------------------------------- the cloth
TOP = .905
def rest(dress, low, R, C):
    y = np.linspace(TOP, low, R)[:, None]; a = np.arange(C)[None] * TAU / C; q = dress.get('squash', .86); d = np.stack([np.sin(a) + 0 * y, y + 0 * a, np.cos(a) * q + 0 * y], -1); r = fold(d, **dress) + .0035 * step(.84, .87, y); return np.stack([d[..., 0] * r, d[..., 1], d[..., 2] * r], -1)
def fall(name, dress, low, R=60, C=150):
    o = LEGS[name]; X = rest(dress, low, R, C); pin = np.zeros((R, C), bool); pin[X[..., 1] > o.get('pin', .872)] = True
    keep = os.environ.get('KEEP', ''); keep = keep and f'{keep}/fall_{name}.npy'                                   # KEEP=folder: don't let it fall anew every time
    if keep and os.path.exists(keep): return X, np.load(keep)
    p = drape(X, pin, solids(o), lambda t: -.02 + (BOARD + .02) * t, o['edge'], o['back'], pleat=dress['folds'], flare=o.get('flare', 26.), say=True)
    if keep: np.save(keep, p)
    return X, p

def look_at(tris, cols, eye, to, fov, W=480, H=520):
    """A quick look, without the game."""
    from embreex import rtcore_scene; from embreex.mesh_construction import TriangleMesh
    s = rtcore_scene.EmbreeScene(); T_ = np.concatenate(tris).astype(np.float32); TriangleMesh(s, T_); own = np.concatenate([np.full(len(t), i) for i, t in enumerate(tris)]); f = unit(V(*to) - V(*eye)); r = unit(np.cross(f, (0, 1, 0))); u = np.cross(r, f); k = np.tan(np.radians(fov) / 2)
    x, y = np.meshgrid((np.arange(W) + .5) / W * 2 - 1, 1 - (np.arange(H) + .5) / H * 2); d = f + (x[..., None] * r * W / H + y[..., None] * u) * k; d = (d / np.linalg.norm(d, axis=-1, keepdims=True)).reshape(-1, 3).astype(np.float32); o = np.tile(np.float32(eye), (len(d), 1)); q = s.run(o, d, output=1); hit = q['primID']; ok = hit >= 0
    n = np.cross(T_[:, 1] - T_[:, 0], T_[:, 2] - T_[:, 0]); n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9; c = np.full((len(d), 3), .10); N = n[hit[ok]]; N = N * np.where((N * d[ok]).sum(1) > 0, -1, 1)[:, None]; L = unit((.6, .9, .7)); P = o[ok] + d[ok] * q['tfar'][ok][:, None]; sh = s.run((P + N * 2e-3).astype(np.float32), np.tile(np.float32(L), (len(P), 1)), output=1)['primID'] >= 0
    c[ok] = np.array(cols)[own[hit[ok]]] * (.30 + .20 * N[:, 1] + .75 * np.maximum(N @ L, 0) * ~sh)[:, None]; return clamp(c.reshape(H, W, 3), 0, 1)
def weave(p):
    """Triangles between the threads, every square cut along its shorter diagonal. Numbers of the knots."""
    R, C = p.shape[:2]; ix = np.arange(R * C).reshape(R, C); r = lambda q: np.roll(q, -1, 1); a, b, c, d = (q.ravel() for q in (ix[:-1], r(ix)[:-1], ix[1:], r(ix)[1:])); f = p.reshape(-1, 3); s = (np.linalg.norm(f[a] - f[d], axis=1) < np.linalg.norm(f[b] - f[c], axis=1))[:, None]
    return np.concatenate([np.where(s, np.stack([a, b, d], 1), np.stack([a, b, c], 1)), np.where(s, np.stack([a, d, c], 1), np.stack([b, d, c], 1))])
def quads(p): return p.reshape(-1, 3)[weave(p)]
def posed(o, v, w):
    """The legs, sculpted straight, bent the way they are now: w is how much of each piece (thigh, shin, foot)."""
    L = legs(o); out = np.zeros_like(v); M = np.zeros((len(v), 3, 3))
    for side, (hi, kn, an, A1, A2, A3, k, a) in enumerate(L):
        s = (v[:, 0] > 0) == (side == 0)
        for j, (A, c, to) in enumerate(((A1, hi, hi), (A2, kn, k), (A3, an, a))): out[s] += w[s, j:j + 1] * ((v[s] - c) @ A.T + to); M[s] += w[s, j][:, None, None] * A
    return out, M
def board(o):
    x, z, y = 1.2, o['edge'], BOARD; b = max(o['back'], -1.2);
    q = lambda a, b_, c, d: [[a, b_, c], [a, c, d]]; return np.array(q((-x, y, b), (-x, y, z), (x, y, z), (x, y, b)) + q((-x, y, z), (-x, y - .07, z), (x, y - .07, z), (x, y, z)), float)
SKIRT = {'rose': (ROSE, .068), 'curls': (CURLS, .098), 'bonnet': (GOWN, .020)}

# ---------------------------------------------------------------- from the cloth to a model
from scipy.ndimage import map_coordinates, spline_filter, gaussian_filter, gaussian_filter1d
class Weave:
    """A sheet that was drawn standing (rest) and has fallen (pos): u goes down, v goes round, both 0..1."""
    def __init__(o, X, p): o.R, o.C = X.shape[:2]; o.pad = 6; w = lambda q: np.stack([spline_filter(np.concatenate([q[:, -o.pad:, k], q[:, :, k], q[:, :o.pad, k]], 1), 3) for k in range(3)]); o.X, o.P = w(X), w(p); m = p; m = gaussian_filter1d(gaussian_filter1d(m, 1.6, 0, mode='nearest'), 1.6, 1, mode='wrap'); o.S = w(m)
    def at(o, K, u, v): r = clamp(u, 0, 1) * (o.R - 1); c = np.mod(v, 1) * o.C + o.pad; return np.stack([map_coordinates(q, [r, c], order=3, prefilter=False, mode='nearest') for q in K], -1)
    def rest(o, u, v): return o.at(o.X, u, v)
    def pos(o, u, v): return o.at(o.P, u, v)
    def out(o, u, v, K=None):
        """Which way is outwards here."""
        K = o.P if K is None else K; e = .35 / o.R; f = .35 / o.C; n = np.cross(o.at(K, u, v + f) - o.at(K, u, v - f), o.at(K, np.minimum(u + e, 1), v) - o.at(K, np.maximum(u - e, 0), v)); return -n / np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-12)
    def grid(o): return np.linspace(0, 1, 22), np.arange(75) / 75
class Ruffle:
    """Lace, sewn on the cloth and lying where it lies."""
    def __init__(o, w, f, low, edge): o.w, o.f, o.low, o.edge = w, f, low, edge
    def _a(o, v): return v * TAU
    def rest(o, u, v): u = clamp(u, 0, 1); a = o._a(v); y = o.f.y0 - u * o.f.edge(a); d = np.stack([np.sin(a), y, np.cos(a) * o.f.sq], -1); r = o.f.at(a, u, d); return np.stack([np.sin(a) * r, y, np.cos(a) * o.f.sq * r], -1)
    def pos(o, u, v):
        u = clamp(u, 0, 1); a = o._a(v); y = o.f.y0 - u * o.f.edge(a); q = (TOP - y) / (TOP - o.low); n = o.w.out(q, v, o.w.S); f = o.f; k = .0045 + f.out * .55 * u ** .6 + .80 * f.amp * u * np.sin(a * f.n + 1.2 * np.sin(a * 5)); p = o.w.pos(q, v) + n * k[..., None]; on = p[..., 2] < o.edge; p[..., 1] = np.where(on & (p[..., 1] > BOARD - .03), np.maximum(p[..., 1], BOARD + .002 + .0016 * (1 + np.sin(a * f.n))), p[..., 1]); return p
    def grid(o): return np.array((0, .5, 1.)), np.arange(o.f.n * 4) / (o.f.n * 4)
def net(s):
    """The threads of a sheet that go into the model, and the triangles between them. The seam is there twice."""
    u, v = s.grid(); v = np.append(v, 1.); U, V_ = np.meshgrid(u, v, indexing='ij'); p = s.pos(U, V_); R, C = U.shape; ix = np.arange(R * C).reshape(R, C); a, b, c, d = (q.ravel() for q in (ix[:-1, :-1], ix[:-1, 1:], ix[1:, :-1], ix[1:, 1:])); f = p.reshape(-1, 3); k = (np.linalg.norm(f[a] - f[d], axis=1) < np.linalg.norm(f[b] - f[c], axis=1))[:, None]
    t = np.concatenate([np.where(k, np.stack([a, b, d], 1), np.stack([a, b, c], 1)), np.where(k, np.stack([a, d, c], 1), np.stack([b, d, c], 1))]); return U.ravel(), V_.ravel(), f, t
def slope(s, u, v, bump=None):
    e, f = .004, .0012; du = (s.pos(np.minimum(u + e, 1), v) - s.pos(np.maximum(u - e, 0), v)) / (np.minimum(u + e, 1) - np.maximum(u - e, 0))[:, None]; dv = (s.pos(u, v + f) - s.pos(u, v - f)) / (2 * f); n = np.cross(du, dv); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    if bump is not None:
        e, f = .0012, .0005; bu = (bump(s.rest(np.minimum(u + e, 1), v)) - bump(s.rest(np.maximum(u - e, 0), v))) / (2 * e); bv = (bump(s.rest(u, v + f)) - bump(s.rest(u, v - f))) / (2 * f); n = n - (bu / np.maximum((du ** 2).sum(1), 1e-9))[:, None] * du - (bv / np.maximum((dv ** 2).sum(1), 1e-9))[:, None] * dv; n /= np.linalg.norm(n, axis=1, keepdims=True)
    return n
def load(name):
    raw = open(f'{ART}/{name}.glb', 'rb').read(); n = struct.unpack('<I', raw[12:16])[0]; g = json.loads(raw[20:20 + n]); b = raw[28 + n:]; pr = g['meshes'][0]['primitives'][0]; o = {}
    for k, i in list(pr['attributes'].items()) + [('I', pr['indices'])]: a = g['accessors'][i]; w = g['bufferViews'][a['bufferView']]; c = {'VEC3': 3, 'VEC4': 4, 'VEC2': 2, 'SCALAR': 1}[a['type']]; d = {5126: '<f4', 5121: 'u1', 5123: '<u2', 5125: '<u4'}[a['componentType']]; o[k] = np.frombuffer(b, d, a['count'] * c, w.get('byteOffset', 0)).reshape(-1, c)
    return o
def above(name):
    """What stays as it was: all of her above the waist, and her arms."""
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    o = load('doll_' + name); v = o['POSITION'].astype(float); t = o['I'].reshape(-1, 3).astype(int); nm = [b['n'] for b in bones()]; W = o['WEIGHTS_0'] / 255.; J = o['JOINTS_0']; arm_ = np.isin(J, [nm.index(k + s) for k in ('arm', 'fore', 'hand') for s in 'LR']); leg_ = np.isin(J, [nm.index(k + s) for k in ('thigh', 'shin', 'foot') for s in 'LR']); wa, wl = (W * arm_).sum(1), (W * leg_).sum(1)
    u, inv = np.unique(np.round(v, 5), axis=0, return_inverse=True); inv = inv.ravel(); w = inv[t]; _, l = connected_components(coo_matrix((np.ones(len(w) * 2), (np.r_[w[:, 0], w[:, 1]], np.r_[w[:, 1], w[:, 2]])), (len(u), len(u))), False); l = l[inv]; hi = np.full(l.max() + 1, -9.); np.maximum.at(hi, l, v[:, 1]); lw = np.bincount(l, wl) / np.maximum(np.bincount(l), 1)
    gone = (hi[l] < .70) & (lw[l] > .5) | (hi[l] > 1.0) & (hi[l] < 1.18) & (v[:, 1] < .862) & (wa < .5) & (lw[l] > .15); t = t[~gone[t].any(1)]; k = np.unique(t); m = np.zeros(len(v), int); m[k] = np.arange(len(k)); return {q: a[k] for q, a in o.items() if q != 'I'}, m[t]
def seen(tri, extra, dirs=40):
    """Which triangles can be seen from anywhere at all, from either side. How much of the sky reaches a point is worked out with the same rays."""
    s = scene(np.concatenate([tri, extra])); e1, e2 = tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]; n = np.cross(e1, e2); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12); ok = np.zeros(len(tri), bool)
    for a, b in ((1 / 3, 1 / 3), (.1, .1), (.8, .1), (.1, .8)):
        for m in (1, -1): q = tri[:, 0] + a * e1 + b * e2; ok |= sky(s, q + n * m * 1.2e-3, n * m, dirs) > 0
    return ok
def scene(tri):
    from embreex import rtcore_scene; from embreex.mesh_construction import TriangleMesh
    s = rtcore_scene.EmbreeScene(); TriangleMesh(s, np.ascontiguousarray(tri, np.float32)); return s
def sky(s, p, n, k=48, far=1e9, seed=0):
    rs = np.random.default_rng(seed); g = (np.arange(k) + .5) / k; ph = np.arange(k) * 2.39996; r = np.sqrt(g); d = np.stack([r * np.cos(ph), r * np.sin(ph), np.sqrt(1 - g)], -1); x = np.cross(n, np.where(np.abs(n[:, :1]) < .7, V(1, 0, 0), V(0, 1, 0))); x /= np.linalg.norm(x, axis=1, keepdims=True); y = np.cross(n, x); out = np.zeros(len(p))
    for q in d: D_ = (x * q[0] + y * q[1] + n * q[2]).astype(np.float32); h = s.run(np.ascontiguousarray(p, np.float32), D_, output=1); out += (h['primID'] < 0) | (h['tfar'] > far)
    return out / k
def sit(name):
    got = {}; D.make = lambda n, parts, paint, fine, rigid, skirt_=(), size=1024, more={}, *a, **k: got.update(parts=parts, paint=paint, fine=fine, more=more); getattr(D, name)(); o = LEGS[name]; dress, low = SKIRT[name]; size = min(1024, int(os.environ.get('SMALL', 1024)))
    ids = {'bonnet': (4, 5, 7), 'curls': (3, 4, 7), 'rose': (4, 5, 8)}[name]; frills = [f for f in next(q[1] for q in got['parts'] if len(q) == 2)() if type(f) is Frill and f.y0 < .75]
    X, p = fall(name, dress, low); w = Weave(X, p); sheets_ = [(ids[0], w)] + [(ids[1], Ruffle(w, f, low, o['edge'])) for f in frills]
    v, t = mesh_region(leg, (-.13, -.005, -.07), (.13, .66, .16), .0042, 1500); t, n = orient(leg, v, t); lw = LEG(v, [b['n'] for b in bones()])[1][:, :3]; q, M = posed(o, v, lw); ln = np.einsum('nij,nj->ni', M, n); ln /= np.linalg.norm(ln, axis=1, keepdims=True)
    P, N, T_, K, UV_, off = [q], [ln], [t], [np.full(len(q), -1)], [np.zeros((len(q), 2))], len(q); RP = [v]
    for i, (k, s) in enumerate(sheets_): u, v_, f, tt = net(s); n_ = slope(s, u, v_) if i else -w.out(u, v_, w.S) * -1; g = np.cross(f[tt[:, 1]] - f[tt[:, 0]], f[tt[:, 2]] - f[tt[:, 0]]); tt = tt[:, ::-1] if (g * n_[tt[:, 0]]).sum() < 0 else tt; P.append(f); N.append(n_); T_.append(tt + off); K.append(np.full(len(f), i)); UV_.append(np.stack([u, v_], -1)); RP.append(s.rest(u, v_)); off += len(f)
    P, N, T_, K, UV_, RP = map(np.concatenate, (P, N, T_, K, UV_, RP)); up, ut = above(name); nm = [b['n'] for b in bones()]; body = ut[~np.isin(up['JOINTS_0'][ut[:, 0], 0], [nm.index(a + s) for a in ('arm', 'fore', 'hand') for s in 'LR'])]; block = np.concatenate([board(o), up['POSITION'][body].astype(float)])
    under = (K[T_] == 0).all(1) & (RP[T_][:, :, 1] < max(f.y0 for f in frills) - .010).all(1); T_ = T_[~under]                          # the dress under the lace: it would only come through
    ok = seen(P[T_], block); print(name, 'triangles', len(T_), 'that can be seen', ok.sum(), 'above the waist', len(ut), flush=True); T_ = T_[ok]; k = np.unique(T_); m = np.zeros(len(P), int); m[k] = np.arange(len(k)); T_ = m[T_]; P, N, K, UV_, RP = (a[k] for a in (P, N, K, UV_, RP))
    src, T_, uv = unwrap(P * np.where(K < 0, 1.15, np.where(K == 0, 1., .8))[:, None], T_, N, size); src, T_, uv = np.asarray(src), np.asarray(T_).astype(int), np.asarray(uv, float); P, N, K, UV_, RP = (a[src] for a in (P, N, K, UV_, RP)); tg = tangents(P, T_, uv, N)
    tri, bar = raster(uv, T_, size); on = tri >= 0; ti, b = T_[tri[on]], bar[on][..., None]; mix_ = lambda a: (a[ti] * b).sum(1); Pp, Nn = mix_(P), mix_(N); Nn /= np.linalg.norm(Nn, axis=1, keepdims=True); kk = K[ti[:, 0]]; uu = mix_(UV_); rp = mix_(RP); G = Nn.copy(); f_ = got['fine']
    for i in range(-1, len(sheets_)):
        z = kk == i
        if not z.any(): continue
        if i < 0: g = grad(lambda q: leg(q) + f_(q, ids[2]), rp[z], 3e-4); G[z] = np.einsum('nij,nj->ni', posed(o, rp[z], LEG(rp[z], nm)[1][:, :3])[1], g)
        else: s = sheets_[i][1]; rp[z] = s.rest(uu[z, 0], uu[z, 1]); g = slope(s, uu[z, 0], uu[z, 1], lambda q: f_(q, sheets_[i][0])); G[z] = g * np.sign((g * Nn[z]).sum(1, keepdims=True) + 1e-9)
    G /= np.maximum(np.linalg.norm(G, axis=1, keepdims=True), 1e-9); bad = (G * Nn).sum(1) < .2; G[bad] = Nn[bad]; tw = mix_(tg[:, :3]); tw -= Nn * (tw * Nn).sum(1, keepdims=True); tw /= np.maximum(np.linalg.norm(tw, axis=1, keepdims=True), 1e-9); B = np.cross(Nn, tw) * np.sign(tg[ti[:, 0], 3:])
    st = 3; yy, xx = np.nonzero(on); few = (yy % st == 1) & (xx % st == 1); sc = scene(np.concatenate([P[T_], block])); a = np.zeros((size // st + 1,) * 2); ma = np.zeros_like(a, bool); a[yy[few] // st, xx[few] // st] = sky(sc, Pp[few] + Nn[few] * 1.6e-3, Nn[few], 72, .45); ma[yy[few] // st, xx[few] // st] = True; a = gaussian_filter(dilate(a, ma), .7); ao = map_coordinates(a, [(yy - 1) / st, (xx - 1) / st], order=1, mode='nearest'); ao = clamp(.06 + 1.05 * ao, 0, 1)
    sh = np.where(kk < 0, ids[2], np.where(kk == 0, ids[0], ids[1])); im = lambda x, c: (lambda z: (z.__setitem__(on, x), dilate(z, on))[1])(np.zeros((size, size, c), np.float32)); full_ = f'doll_{name}_sit'
    col, rough, third = got['paint'](rp, G, ao, np.ones(len(rp)), sh); print('not a number', [int(np.isnan(q).sum()) for q in (rp, G, ao, col, rough, third, tw)], flush=True) if '--check' in sys.argv else None; save_png(f'{ART}/{full_}_a.png', im(col, 3)); save_png(f'{ART}/{full_}_n.png', im(np.stack([(G * tw).sum(1), (G * B).sum(1), (G * Nn).sum(1)], -1) * .5 + .5, 3)); save_png(f'{ART}/{full_}_r.png', im(np.stack([ao, rough, third], -1), 3))
    for other in {'rose': ('doll_blue',), 'curls': ('doll_fern',), 'bonnet': ('doll_mourning',)}[name]: save_png(f'{ART}/{other}_sit_a.png', im(got['more'][other](rp, G, ao, np.ones(len(rp)), sh)[0], 3))
    c = step(.78, .90, RP[:, 1]) * (K >= 0); J = np.zeros((len(P), 4), np.uint8); J[:, 0] = nm.index('hips'); J[:, 1] = nm.index('chest'); wt = np.zeros((len(P), 4)); wt[:, 0] = 1 - c; wt[:, 1] = c; wq = np.floor(wt * 255).astype(int); wq[:, 0] += 255 - wq.sum(1)
    two(full_, [(up['POSITION'], up['NORMAL'], up['TANGENT'], up['TEXCOORD_0'], up['JOINTS_0'], up['WEIGHTS_0'], ut), (P, N, tg, uv, J, wq, T_)]); print(full_, len(up['POSITION']) + len(P), 'verts', len(ut) + len(T_), 'tris', f'{100 * on.mean():.0f}% of the sheet', flush=True)
def two(name, parts):
    """A model of several surfaces on one set of bones."""
    bn = bones(); buf, views, acc = bytearray(), [], []
    def put(a, comp, typ, target=None, norm=False, mm=False):
        buf.extend(b'\0' * (-len(buf) % 4)); views.append({'buffer': 0, 'byteOffset': len(buf), 'byteLength': a.nbytes, **({'target': target} if target else {})}); buf.extend(a.tobytes()); d = {'bufferView': len(views) - 1, 'componentType': comp, 'count': len(a), 'type': typ, **({'normalized': True} if norm else {})}
        if mm: d['min'], d['max'] = a.min(0).tolist(), a.max(0).tolist()
        acc.append(d); return len(acc) - 1
    pr = []
    for v, n, t, u, j, w, ix in parts: at = {'POSITION': put(v.astype(np.float32), 5126, 'VEC3', 34962, mm=True), 'NORMAL': put(n.astype(np.float32), 5126, 'VEC3', 34962), 'TANGENT': put(t.astype(np.float32), 5126, 'VEC4', 34962), 'TEXCOORD_0': put(u.astype(np.float32), 5126, 'VEC2', 34962), 'JOINTS_0': put(j.astype(np.uint8), 5121, 'VEC4', 34962), 'WEIGHTS_0': put(w.astype(np.uint8), 5121, 'VEC4', 34962, norm=True)}; pr.append({'attributes': at, 'indices': put(ix.astype(np.uint16).reshape(-1), 5123, 'SCALAR', 34963), 'material': len(pr)})
    nodes = [{'name': 'mesh', 'mesh': 0, 'skin': 0}]
    for i, q in enumerate(bn): pa = np.asarray(bn[q['p']]['a']) if q['p'] >= 0 else np.zeros(3); nd = {'name': q['n'], 'translation': (np.asarray(q['a']) - pa).tolist()}; ch = [j + 1 for j, z in enumerate(bn) if z['p'] == i]; nodes.append({**nd, **({'children': ch} if ch else {})})
    ib = np.tile(np.eye(4, dtype=np.float32), (len(bn), 1, 1))
    for i, q in enumerate(bn): ib[i, 3, :3] = -np.asarray(q['a'])
    g = {'asset': {'version': '2.0', 'generator': 'build_doll_sit.py'}, 'scene': 0, 'scenes': [{'nodes': [0, 1]}], 'meshes': [{'name': name, 'primitives': pr}], 'materials': [{'name': f'm{i}'} for i in range(len(pr))], 'skins': [{'joints': list(range(1, len(bn) + 1)), 'skeleton': 1, 'inverseBindMatrices': put(ib.reshape(-1, 16), 5126, 'MAT4')}], 'nodes': nodes}
    g.update(accessors=acc, bufferViews=views, buffers=[{'byteLength': len(buf)}]); js = json.dumps(g, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4); buf.extend(b'\0' * (-len(buf) % 4)); open(f'{ART}/{name}.glb', 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(js) + len(buf)) + struct.pack('<I4s', len(js), b'JSON') + js + struct.pack('<I4s', len(buf), b'BIN\0') + bytes(buf))
def flat(name):
    """The cloth sags a few millimetres into the board, since only its threads were stopped there and not what lies between them. Whatever is under the top of the board is laid on it, the lower things below the upper ones."""
    f = f'{ART}/doll_{name}_sit.glb'; b = bytearray(open(f, 'rb').read()); L = struct.unpack('<I', b[12:16])[0]; j = json.loads(bytes(b[20:20 + L])); a = j['accessors'][j['meshes'][0]['primitives'][1]['attributes']['POSITION']]; at = 28 + L + j['bufferViews'][a['bufferView']]['byteOffset']; P = np.frombuffer(b, '<f4', a['count'] * 3, at).reshape(-1, 3).copy(); e = LEGS[name]['edge']; hi = BOARD + .012; k = (P[:, 2] < e + .002) & (P[:, 1] < hi) & (P[:, 1] > BOARD - .060); lo = P[k, 1].min()
    if lo > BOARD: print(name, 'lies flat already'); return
    P[k, 1] = BOARD + .0016 + (P[k, 1] - lo) / (hi - lo) * (hi - BOARD - .0016); over = (P[:, 2] >= e + .002) & (P[:, 2] < e + .020) & (P[:, 1] < BOARD) & (P[:, 1] > BOARD - .09); P[over, 2] = e + .004 + (P[over, 2] - e - .002) * .016 / .018; b[at:at + P.nbytes] = P.astype('<f4').tobytes(); a['min'], a['max'] = P.min(0).tolist(), P.max(0).tolist(); js = json.dumps(j, separators=(',', ':')).encode(); js = js + b' ' * (-len(js) % 4); rest_ = bytes(b[20 + L:]); open(f, 'wb').write(struct.pack('<4sII', b'glTF', 2, 20 + len(js) + len(rest_)) + struct.pack('<I4s', len(js), b'JSON') + js + rest_); print(name, k.sum(), 'corners were up to', round((BOARD - lo) * 1000, 1), 'thousandths inside the board')
if __name__ == '__main__' and '--test' in sys.argv:
    from PIL import Image; import time; pics = []
    for n in [a for a in sys.argv[1:] if a in LEGS]:
        t0 = time.time(); X, p = fall(n, *SKIRT[n]); o = LEGS[n]; print(n, round(time.time() - t0, 1), 's'); v, t = mesh_region(leg, (-.13, -.005, -.07), (.13, .66, .16), .006, 1500); w = LEG(v, [b['n'] for b in bones()])[1][:, :3]; q, _ = posed(o, v, w); np.save(f'/tmp/claude-0/s/459055747523/scratchpad/sit_{n}.npy', p)
        T_ = [quads(p), q[t], board(o)]; c = [(.75, .45, .45), (.35, .33, .4), (.35, .22, .14)]
        for eye in ((.25, 1.25, 1.55), (1.35, 1.0, .75), (-1.2, 1.1, .9)): pics.append(look_at(T_, c, eye, (.03, .62, .12), 40))
    W = np.concatenate([np.concatenate(pics[i:i + 3], 1) for i in range(0, len(pics), 3)]); Image.fromarray((W * 255).astype(np.uint8)).save(f'/tmp/claude-0/s/459055747523/scratchpad/sit_{n}.png')

elif __name__ == '__main__' and '--flat' in sys.argv: [flat(n) for n in LEGS]
elif __name__ == '__main__':
    for n in [a for a in sys.argv[1:] if a in LEGS] or LEGS: sit(n); flat(n)
