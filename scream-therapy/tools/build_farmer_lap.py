#!/usr/bin/env python3
"""How the farmer's coat and trousers lie when she sits dead against the door.

Bones alone fold the thighs up through the front of the coat. Here the lower half of the coat is laid over her lap thread by thread, smoothed and kept
off her legs, and that goes into art/farmer_body.glb as a blend shape ("sat"). core/figure.gd turns it on together with the pose. The pose itself (bone
places when figure.gd has settled) stands in tools/farmer_sat.json.

    build_farmer_lap.py [look.png]"""
import json, os, struct, sys
import numpy as np
from scipy.spatial import cKDTree
HERE = os.path.dirname(os.path.abspath(__file__)); GLB = os.path.join(HERE, '..', 'art', 'farmer_body.glb')
TYPE = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}; WIDE = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}
norm = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
step = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))

def read(p):
    b = open(p, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; return json.loads(b[20:20 + n]), bytearray(b[28 + n:])
def write(p, j, b):
    while len(b) % 4: b += b'\0'
    j['buffers'][0]['byteLength'] = len(b); t = json.dumps(j, separators=(',', ':')).encode(); t += b' ' * (-len(t) % 4)
    open(p, 'wb').write(struct.pack('<III', 0x46546C67, 2, 28 + len(t) + len(b)) + struct.pack('<II', len(t), 0x4E4F534A) + t + struct.pack('<II', len(b), 0x004E4942) + bytes(b))
def get(j, b, i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; t = TYPE[a['componentType']]; n = WIDE[a['type']]; assert not v.get('byteStride')
    return np.frombuffer(bytes(b), t, a['count'] * n, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(a['count'], n).copy()
def put(j, b, d, kind):
    while len(b) % 4: b += b'\0'
    j['bufferViews'].append({'buffer': 0, 'byteOffset': len(b), 'byteLength': d.nbytes}); b += d.tobytes()
    a = {'bufferView': len(j['bufferViews']) - 1, 'componentType': 5126, 'count': len(d), 'type': kind}
    if kind == 'VEC3': a['min'] = d.min(0).tolist(); a['max'] = d.max(0).tolist()
    j['accessors'].append(a); return len(j['accessors']) - 1
def over(j, b, i, d):
    a = j['accessors'][i]; o = j['bufferViews'][a['bufferView']].get('byteOffset', 0) + a.get('byteOffset', 0); d = d.astype(TYPE[a['componentType']]); b[o:o + d.nbytes] = d.tobytes()

def quat(m):                                    # x, y, z, w
    w = np.sqrt(max(0, 1 + m[0, 0] + m[1, 1] + m[2, 2])) / 2; return np.array([(m[2, 1] - m[1, 2]) / (4 * w), (m[0, 2] - m[2, 0]) / (4 * w), (m[1, 0] - m[0, 1]) / (4 * w), w])
def turn(m, t):                                 # the turn m, only part of the way; t may be one number for each point
    q = quat(m); a = 2 * np.arccos(np.clip(q[3], -1, 1)); ax = q[:3] / max(np.linalg.norm(q[:3]), 1e-9); t = np.atleast_1d(np.asarray(t, float)) * a; c, s = np.cos(t), np.sin(t)
    k = np.array([[0, -ax[2], ax[1]], [ax[2], 0, -ax[0]], [-ax[1], ax[0], 0]]); return np.eye(3)[None] + s[:, None, None] * k + (1 - c)[:, None, None] * (k @ k)

def main():
    j, b = read(GLB); q = j['meshes'][0]['primitives'][0]; q.pop('targets', None); at = q['attributes']
    V, N, T = (get(j, b, at[k]).astype(float) for k in ('POSITION', 'NORMAL', 'TANGENT')); J = get(j, b, at['JOINTS_0']).astype(int); W = get(j, b, at['WEIGHTS_0']).astype(float); W /= W.sum(1, keepdims=True); I = get(j, b, q['indices']).reshape(-1, 3).astype(int)
    names = [j['nodes'][k]['name'] for k in j['skins'][0]['joints']]; bone = {n: i for i, n in enumerate(names)}
    # rest places of the bones
    par = {}; pos = {}
    for i, n in enumerate(j['nodes']):
        for c in n.get('children', []): par[c] = i
    def place(i): t = np.array(j['nodes'][i].get('translation', [0, 0, 0]), float); return t + (place(par[i]) if i in par else 0)
    rest = {j['nodes'][k]['name']: place(k) for k in j['skins'][0]['joints']}
    P = {k: np.array(v) for k, v in json.load(open(os.path.join(HERE, 'farmer_sat.json')))['pose'].items()}
    # parts of the body: what hangs together
    _, inv = np.unique(np.round(V, 5), axis=0, return_inverse=True); inv = inv.ravel(); n = inv.max() + 1; F = inv[I]; F = F[(F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2])]
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    _, lab = connected_components(coo_matrix((np.ones(len(F) * 2), (np.r_[F[:, 0], F[:, 1]], np.r_[F[:, 1], F[:, 2]])), (n, n)), False)
    X = np.zeros((n, 3)); X[inv] = V; first = np.zeros(n, int); first[inv] = np.arange(len(V)); FN = np.cross(X[F[:, 1]] - X[F[:, 0]], X[F[:, 2]] - X[F[:, 0]])
    def part(lo, hi): r = [k for k in range(lab.max() + 1) if (lab == k).sum() > 40 and np.all(np.abs(X[lab == k].min(0) - lo) < .02) and np.all(np.abs(X[lab == k].max(0) - hi) < .02)]; assert len(r) == 1, r; return r[0]
    coat, legs, belt, tail = part([-.300, .699, -.187], [.302, 1.545, .193]), part([-.190, 0, -.096], [.195, 1.028, .189]), part([-.169, 1.028, -.137], [.170, 1.062, .139]), part([.012, .890, .153], [.064, 1.054, .190])

    # each trouser leg belongs to its own leg (some of the inner side hung on the other one and was pulled out into spikes)
    for k, sx in (('L', 1), ('R', -1)):
        o = 'R' if k == 'L' else 'L'; m = (lab[inv] == legs) & (V[:, 0] * sx > 0); keep = 1 - step(.0, .03, V[:, 0] * sx) * step(.80, .68, V[:, 1]) - step(.70, .66, V[:, 1]); keep = np.clip(keep, 0, 1)
        for c in ('thigh', 'shin', 'foot'):
            a, z = bone[c + o], bone[c + k]
            for i in range(4):
                h = m & (J[:, i] == a) & (keep < 1); w = W[h, i] * (1 - keep[h]); W[h, i] -= w; rows = np.where(h)[0]
                for r, ww in zip(rows, w):
                    s = np.where(J[r] == z)[0]; s = s[0] if len(s) else (i if W[r, i] < 1e-6 else int(np.argmin(W[r])));
                    if J[r, s] != z and W[r, s] > 1e-6: J[r, s] = z                                   # the smallest one gives way
                    elif J[r, s] != z: J[r, s] = z; W[r, s] = 0
                    W[r, s] += ww
    W = np.clip(W, 0, 1); W /= W.sum(1, keepdims=True)

    # where the bones are on the way down, t from 0 to 1
    def pose(t):
        A = {}; hip = P['hips']; R = turn(hip[:, :3], t)[0]; A['hips'] = (R, rest['hips'] * (1 - t) + hip[:, 3] * t)
        for c, o in (('spine', 'hips'), ('chest', 'spine')): R0, x0 = A[o]; A[c] = (turn(P[c][:, :3], t)[0], x0 + R0 @ (rest[c] - rest[o]))
        for k in 'LR':
            for c, o in (('thigh', 'hips'), ('shin', 'thigh'), ('foot', 'shin')): R0, x0 = A[o + k if o != 'hips' else o]; A[c + k] = (turn(P[c + k][:, :3], t)[0], x0 + R0 @ (rest[c + k] - rest[o + k if o != 'hips' else o]))
        return A
    def moved(A, c, x): return (x - rest[c]) @ A[c][0].T + A[c][1]

    # the legs in their trousers: turned about the joint and not cut across the corner, so that they keep their thickness
    L = np.where(lab == legs)[0]; xl = X[L]
    def trousers(A):
        out = np.zeros_like(xl); left = step(-.03, .03, xl[:, 0]); low = xl[:, 1] < .66; left[low] = xl[low, 0] > 0; H = A['hips'][0]
        front = step(-.05, .06, xl[:, 2]); w = step(1.00, .86, xl[:, 1]) * front + step(.96, .80, xl[:, 1]) * (1 - front)
        for k, a in (('L', left), ('R', 1 - left)):
            Q = turn(H.T @ A['thigh' + k][0], w); p = np.einsum('nab,nb->na', Q, xl - rest['thigh' + k]) @ H.T + A['thigh' + k][1]
            kn = step(.58, .42, xl[:, 1]); Q2 = turn(A['thigh' + k][0].T @ A['shin' + k][0], kn); p2 = np.einsum('nab,nb->na', Q2, xl - rest['shin' + k]) @ A['thigh' + k][0].T + A['shin' + k][1]; g = step(.70, .60, xl[:, 1])[:, None]; p = p * (1 - g) + p2 * g
            an = step(.16, .07, xl[:, 1]); Q3 = turn(A['shin' + k][0].T @ A['foot' + k][0], an); p3 = np.einsum('nab,nb->na', Q3, xl - rest['foot' + k]) @ A['shin' + k][0].T + A['foot' + k][1]; g = step(.30, .20, xl[:, 1])[:, None]; p = p * (1 - g) + p3 * g
            out += p * a[:, None]
        return out

    M = np.zeros((n, 3, 4)); Jw, Ww = J[first], W[first]
    for i in range(4):
        for nm in np.unique(Jw[:, i]):
            k = names[nm]; m = Jw[:, i] == nm
            if k in P: R = P[k][:, :3]; o = P[k][:, 3]
            elif k in ('neck', 'head'): R = P['chest'][:, :3]; o = P['chest'][:, 3] + R @ (rest[k] - rest['chest'])
            else: R = P['hand' + k[-1]][:, :3]; o = P['hand' + k[-1]][:, 3] + R @ (rest[k] - rest['hand' + k[-1]])
            M[m, :, :3] += Ww[m, i][:, None, None] * R; M[m, :, 3] += Ww[m, i][:, None] * (o - R @ rest[k])
    lbs = np.einsum('nab,nb->na', M[:, :, :3], X) + M[:, :, 3]
    # the cloth: everything of the coat below the belt, and in front from higher up, for there her thighs lie against her belly
    vn = np.zeros((n, 3)); np.add.at(vn, F.ravel(), np.repeat(FN, 3, 0)); vn = norm(vn); body = (lab == coat) & (np.abs(X[:, 0]) < .30) & (X[:, 1] < 1.24)
    capf = (lab[F[:, 0]] == coat) & (X[F][:, :, 1].max(1) < .712) & (norm(FN)[:, 1] < -.75); incap = np.zeros(n, bool); incap[F[capf].ravel()] = True; wallf = (lab[F[:, 0]] == coat) & ~capf; onwall = np.zeros(n, bool); onwall[F[wallf].ravel()] = True; cap = incap & ~onwall
    C = np.where(body & ~cap)[0]; of = -np.ones(n, int); of[C] = np.arange(len(C)); x0 = X[C]; az = np.arctan2(x0[:, 0], x0[:, 2]); line = 1.03 + .125 * step(2.5, 1.7, np.abs(az)); pin = x0[:, 1] > line
    fc = of[F[wallf]]; fc = fc[(fc >= 0).all(1)]; E = np.unique(np.sort(np.r_[fc[:, [0, 1]], fc[:, [1, 2]], fc[:, [2, 0]]], 1), axis=0)
    print('cloth', len(C), 'points,', pin.sum(), 'held,', cap.sum(), 'in the cap')
    le = np.linalg.norm(x0[E[:, 0]] - x0[E[:, 1]], axis=1)
    lf = F[lab[F[:, 0]] == legs]; lof = -np.ones(n, int); lof[L] = np.arange(len(L)); lf = lof[lf]; bc = np.array([[1, 0, 0], [0, 1, 0], [0, 0, 1], [.5, .5, 0], [0, .5, .5], [.5, 0, .5], [1 / 3, 1 / 3, 1 / 3]])
    # she sits already. The coat is spread out above her lap, up in front and down behind, and then let go
    A = pose(1.); leg = trousers(A); tri = leg[lf]; pts = np.einsum('kb,tbc->tkc', bc, tri).reshape(-1, 3); nn = np.repeat(norm(np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])), len(bc), 0); tree = cKDTree(pts); goal = lbs[C]; gn = np.zeros((n, 3)); np.add.at(gn, F.ravel(), np.repeat(np.cross(lbs[F[:, 1]] - lbs[F[:, 0]], lbs[F[:, 2]] - lbs[F[:, 0]]), 3, 0)); gn = norm(gn)[C]; near = ~pin & (x0[:, 1] > 1.04); back = goal[pin, 2].min() - .015
    # every thread is laid down from where it is held: along her belly until it meets her lap, then out over it, or down to the floor
    grid = .01; hx = np.arange(-.60, .60, grid); hz = np.arange(-.40, .80, grid); Hm = np.full((len(hx), len(hz)), .0)
    np.maximum.at(Hm, (np.clip(((pts[:, 0] + .60) / grid).round().astype(int), 0, len(hx) - 1), np.clip(((pts[:, 2] + .40) / grid).round().astype(int), 0, len(hz) - 1)), pts[:, 1])
    from scipy.ndimage import maximum_filter, gaussian_filter; Hm = maximum_filter(Hm, 3)
    for c in range(len(hz)):                                                                  # between the thighs it hangs like a hammock
        l, r = Hm[hx < -.03, c], Hm[hx > .03, c]; i0, i1 = int(np.argmax(l)), int(np.argmax(r)) + int((hx <= .03).sum())
        if l.max() > .10 and r.max() > .10: k = np.arange(i0, i1 + 1); u = (k - i0) / (i1 - i0); Hm[k, c] = np.maximum(Hm[k, c], Hm[i0, c] * (1 - u) + Hm[i1, c] * u - .035 * np.sin(np.pi * u))
    Hm = gaussian_filter(Hm, 1.0); H = lambda x, z: Hm[np.clip(((x + .60) / grid).round().astype(int), 0, len(hx) - 1), np.clip(((z + .40) / grid).round().astype(int), 0, len(hz) - 1)]
    top = x0.copy(); top[:, 1] = line; low = top.copy(); low[:, 1] -= .10; GAP = .011; root = moved(A, 'spine', top); fall = norm(moved(A, 'spine', low) - root); left = np.maximum(line - x0[:, 1], 0) * (1 - .22 * step(2.0, 1.2, np.abs(az))); x = root.copy(); ds = .004
    turned = np.abs(az); k = step(1.0, 1.6, turned); out = norm(np.stack([np.sin(az) * (.30 + .70 * k), np.cos(az) * (1 - k) + np.where(turned > 1.6, 0, 0)], -1)); out[turned > 2.2] = [0, 1]
    while (left > 0).any():
        go = left > 0; y = x + fall * ds; h = np.maximum(H(y[:, 0], y[:, 2]), 0) + GAP; hit = (y[:, 1] < h) & (turned < 2.2); y[hit, 0] = x[hit, 0] + out[hit, 0] * ds; y[hit, 2] = x[hit, 2] + out[hit, 1] * ds; y[hit, 1] = np.maximum(H(y[hit, 0], y[hit, 2]), 0) + GAP
        floor = (y[:, 1] < .012) & ~hit; y[floor, 1] = .012; y[floor, 2] = x[floor, 2] + ds * .5; used = np.maximum(np.linalg.norm(y - x, axis=1), ds); x[go] = y[go]; left[go] -= used[go]
    x[pin] = goal[pin]; nb = np.zeros(len(C)); np.add.at(nb, E.ravel(), 1)
    for it in range(int(os.environ.get('SMOOTH', 14))):
        m = np.zeros_like(x); np.add.at(m, E[:, 0], x[E[:, 1]]); np.add.at(m, E[:, 1], x[E[:, 0]]); x = np.where(pin[:, None], x, x * .5 + .5 * m / nb[:, None])
        d = ((x - goal) * gn).sum(1); h = near & (d < 0) & (d > -.08); x[h] -= gn[h] * d[h][:, None]
        for _ in range(3): dd, k = tree.query(x, k=4); d = ((x[:, None] - pts[k]) * nn[k]).sum(-1).mean(1); deep = (dd[:, 0] < .06) & (d < GAP) & ~pin; x[deep] += nn[k[deep]].mean(1) * (GAP - d[deep])[:, None]
        over_ = ~pin & (turned < 1.3); x[over_, 1] = np.maximum(x[over_, 1], H(x[over_, 0], x[over_, 2]) + GAP * .6); x[~pin, 1] = np.maximum(x[~pin, 1], .012); x[~pin, 2] = np.maximum(x[~pin, 2], back)
    e = np.linalg.norm(x[E[:, 1]] - x[E[:, 0]], axis=1) / le; print('stretch 5/50/95/100: ', np.percentile(e, [5, 50, 95, 100]).round(2))
    u = np.clip((x[:, 2] - .16) / .22, 0, 1) * step(1.5, 1.0, turned) * ~pin; fan = np.arctan2(x[:, 0] - .02, x[:, 2] - .02); x[:, 1] += u * (.0075 * np.abs(np.sin(fan * 7.3 + .6)) + .004 * np.abs(np.sin(fan * 15.1)))                       # folds that run out from the crease
    q0 = np.array(P['handL'])[:, 3]; near_ = np.linalg.norm(x[:, [0, 2]] - q0[[0, 2]], axis=1) < .05; print('her lap is', x[near_, 1].max().round(3) if near_.any() else None, 'high under her left hand, which is at', q0.round(3))
    Y = X.copy(); A = pose(1.); Y[L] = trousers(A); Y[C] = x
    # above the belt the bones do it well enough; near it the two run into each other
    f = np.ones(n); f[C] = step(line + .045, line + .005, X[C, 1]); f[(lab != coat) & (lab != legs)] = 0; f[(lab == coat) & ~body] = 0; Y = lbs * (1 - f)[:, None] + Y * f[:, None]
    # the closed underside of the coat: hung between its edges, a little inside them
    cv = np.where(cap)[0]; ce = F[capf]; ce = np.unique(np.sort(np.r_[ce[:, [0, 1]], ce[:, [1, 2]], ce[:, [2, 0]]], 1), axis=0); rim = np.unique(ce); Y[cv] = Y[rim[onwall[rim]]].mean(0)
    for _ in range(600): s = np.zeros((n, 3)); c = np.zeros(n); np.add.at(s, ce[:, 0], Y[ce[:, 1]]); np.add.at(s, ce[:, 1], Y[ce[:, 0]]); np.add.at(c, ce.ravel(), 1); Y[cv] = s[cv] / c[cv][:, None]
    Y[cv] = np.maximum(Y[cv] - [0, .012, .02], [-9, .004, -9])
    # how each point is turned by it, from the triangles around it
    def frames(X, Y):
        fx, fy = X[F], Y[F]; ex = np.stack([fx[:, 1] - fx[:, 0], fx[:, 2] - fx[:, 0], norm(np.cross(fx[:, 1] - fx[:, 0], fx[:, 2] - fx[:, 0]))], -1); ey = np.stack([fy[:, 1] - fy[:, 0], fy[:, 2] - fy[:, 0], norm(np.cross(fy[:, 1] - fy[:, 0], fy[:, 2] - fy[:, 0]))], -1)
        G = ey @ np.linalg.pinv(ex); ar = np.linalg.norm(np.cross(fx[:, 1] - fx[:, 0], fx[:, 2] - fx[:, 0]), axis=1); D = np.zeros((n, 3, 3)); np.add.at(D, F.ravel(), np.repeat(G * ar[:, None, None], 3, 0)); u, _, vt = np.linalg.svd(D); s = np.sign(np.linalg.det(u @ vt)); u[:, :, 2] *= s[:, None]; return u @ vt
    Rf = frames(X, Y)
    # the loose ends of the string lie on the coat
    tl = np.where(lab == tail)[0]; ct = cKDTree(X[C]); dd, k = ct.query(X[tl], k=5); w = 1 / (dd + .004); w /= w.sum(1, keepdims=True); Y[tl] = np.einsum('nk,nka->na', w, Y[C[k]] + np.einsum('nkab,nkb->nka', Rf[C[k]], X[tl][:, None] - X[C[k]]))
    Rf = frames(X, Y); touched = (lab == legs) | (lab == tail) | ((lab == coat) & body)
    yn = np.zeros((n, 3)); np.add.at(yn, F.ravel(), np.repeat(np.cross(Y[F[:, 1]] - Y[F[:, 0]], Y[F[:, 2]] - Y[F[:, 0]]), 3, 0)); yn = norm(yn)
    # back through the bones: where a point has to be before they move it
    Mi = np.linalg.inv(M[inv][:, :, :3]); hit = touched[inv]; tgt = np.einsum('nab,nb->na', Mi, Y[inv] - M[inv][:, :, 3]); R = Rf[inv]; bn = norm(np.einsum('nab,nb->na', Mi, np.einsum('nab,nb->na', R, N))); bt = norm(np.einsum('nab,nb->na', Mi, np.einsum('nab,nb->na', R, T[:, :3])))
    print('worst way back', np.linalg.norm(tgt - V, axis=1)[hit].max().round(3), 'det', np.abs(np.linalg.det(M[inv][hit][:, :, :3])).min().round(3))
    dp = np.where(hit[:, None], tgt - V, 0); dn = np.where(hit[:, None], bn - N, 0); dt = np.where(hit[:, None], bt - T[:, :3], 0)
    if len(sys.argv) > 1: look(sys.argv[1], Y, F, lab)
    top_ = {5121: 255, 5123: 65535, 5126: 1}[j['accessors'][at['WEIGHTS_0']]['componentType']]; Wi = np.round(W * top_) if top_ > 1 else W; Wi[np.arange(len(W)), W.argmax(1)] += (top_ - Wi.sum(1)) * (top_ > 1); over(j, b, at['WEIGHTS_0'], Wi); over(j, b, at['JOINTS_0'], J)
    q['targets'] = [{'POSITION': put(j, b, dp.astype(np.float32), 'VEC3'), 'NORMAL': put(j, b, dn.astype(np.float32), 'VEC3'), 'TANGENT': put(j, b, dt.astype(np.float32), 'VEC3')}]; j['meshes'][0]['weights'] = [0.]; j['meshes'][0]['extras'] = {'targetNames': ['sat']}
    if not os.environ.get('DRY'): write(GLB, j, b)

def look(out, Y, F, lab):
    from embreex import rtcore_scene as rs; from embreex.mesh_construction import TriangleMesh; from PIL import Image
    m = rs.EmbreeScene(); TriangleMesh(m, Y.astype(np.float32), F.astype(np.int32)); fn = norm(np.cross(Y[F[:, 1]] - Y[F[:, 0]], Y[F[:, 2]] - Y[F[:, 0]])); rows = []; col = np.array([[.6, .6, .6], [.5, .5, .55], [.75, .72, .40], [.45, .40, .36], [1, .5, .1], [.8, .2, .2], [.8, .2, .2], [1, .5, .1], [.6, .6, .6], [.6, .6, .6]])
    for eye, at, fov in (((-1.09, 1.73, .76), (-.05, .28, .25), 34), ((.0, .9, 1.9), (0, .25, .2), 34), ((-1.6, .5, .7), (0, .25, .2), 34), ((1.5, .8, .9), (0, .25, .2), 34)):
        e = np.array(eye, float); f = norm(np.array(at) - e); r = norm(np.cross(f, [0, 1, 0])); u = np.cross(r, f); S = 620; g = np.tan(np.radians(fov / 2)); a, c = np.meshgrid(np.linspace(-g, g, S), np.linspace(g, -g, S)); d = norm(f + a[..., None] * r + c[..., None] * u).reshape(-1, 3)
        k = m.run(np.repeat(e[None], len(d), 0).astype(np.float32), d.astype(np.float32)); im = np.zeros((S * S, 3)) + .08; h = k >= 0; nn = fn[k[h]]; l = np.clip(nn @ norm(np.array([-.5, .9, .5])), 0, 1) * .8 + .2; facing = (nn * d[h]).sum(1) < 0; im[h] = col[lab[F[k[h], 0]] % len(col)] * l[:, None] * np.where(facing, 1, .4)[:, None]; rows.append(im.reshape(S, S, 3))
    Image.fromarray((np.concatenate(rows, 1).clip(0, 1) * 255).astype(np.uint8)).save(out)

if __name__ == '__main__': main()
