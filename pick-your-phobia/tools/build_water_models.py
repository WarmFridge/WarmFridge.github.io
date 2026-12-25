#!/usr/bin/env python3
"""Sculpts everything in "Slack Water": your legs, the whale, the squid, the wreck and the trench itself.

Usage: python3 tools/build_water_models.py [thigh shin torso boat anchor whale squid arm trench wreck]
"""
import os, sys
import numpy as np
from scipy.ndimage import gaussian_filter
import sculpt
from sculpt import *

def mix(a, b, w): return a * (1 - w[:, None]) + np.asarray(b) * w[:, None]
def step(a, b, x): t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def ridge(p, w): return np.exp(-((noise(p) - .5) / w) ** 2)

# ---------------------------------------------------------------- your legs, in oilskin trousers and rubber boots
def folds(p, f, a): return a * (np.abs(noise(p * f) - .5) * 2 - .5)
def thigh_sdf(p):
    d = capsule(p, (0, 0, .06), (0, -.004, -.40), .094, .070)
    d = smin(d, ellipsoid(p, (0, .006, -.42), (.068, .066, .072)), .03)
    k = np.exp(-((p[..., 2] + .36) / .10) ** 2)
    return d + folds(p, V(16, 16, 30), .0045) * (.35 + 1.4 * k) + folds(p + 3, V(9, 9, 13), .006)
def shin_sdf(p):
    leg = capsule(p, (0, .01, .0), (0, -.24, .010), .072, .066) + folds(p + 7, V(14, 30, 14), .006) + folds(p, V(8, 12, 8), .006)
    leg = smax(leg, -(p[..., 1] + .275), .012)
    cuff = np.abs(length((p - V(0, -.262, .010))[..., [0, 2]]) - .071) - .005; cuff = smax(cuff, np.abs(p[..., 1] + .258) - .016, .004)
    shaft = capsule(p, (0, -.22, .010), (0, -.40, .016), .060, .054) + folds(p + 5, V(10, 30, 10), .006) * np.exp(-((p[..., 1] + .36) / .05) ** 2)
    foot = smin(capsule(p, (0, -.415, .018), (0, -.425, -.070), .050, .046), ellipsoid(p, (0, -.428, -.130), (.050, .040, .070)), .03)
    boot = smin(shaft, foot, .035)
    sole = smax(np.minimum(ellipsoid(p, (0, -.468, -.110), (.056, .060, .100)), ellipsoid(p, (0, -.468, .015), (.050, .060, .062))), np.abs(p[..., 1] + .468) - .011, .004)
    sole = np.minimum(sole, smax(np.abs(p[..., 0]) - .040, np.maximum(np.abs(p[..., 2] + .045) - .05, np.abs(p[..., 1] + .466) - .008), .004))
    return np.minimum(np.minimum(leg, cuff), smin(boot, sole, .006))
def cloth_paint(p, n, ao, cav, boot):
    oil = np.tile([.640, .470, .120], (len(p), 1)) * (.80 + .35 * fbm(p * 22, 3))[:, None]
    oil = mix(oil, [.36, .30, .17], step(.42, .70, fbm(p * 11 + 4, 4)) * .55); oil = mix(oil, [.80, .66, .30], clamp((cav - 1.02) * 5, 0, 1) * .5)
    rub = np.tile([.080, .100, .085], (len(p), 1)) * (.75 + .6 * fbm(p * 30, 3))[:, None]; rub = mix(rub, [.26, .25, .21], step(.48, .72, fbm(p * 16 + 9, 4)) * .5)
    c = mix(oil, rub, boot.astype(float)); return c * (.35 + .65 * ao)[:, None], np.where(boot, .42, .48) + .12 * noise(p * 60)
def thigh():
    v, t = mesh_region(thigh_sdf, (-.12, -.12, -.52), (.12, .12, .18), .006, 2600); t, n = orient(thigh_sdf, v, t)
    bake('thigh', [(0, thigh_sdf, v, t, n)], 512, lambda p, n, ao, cav, sh: cloth_paint(p, n, ao, cav, np.zeros(len(p), bool)), lambda p, k: (noise(p * 700) - .5) * .0004, ao_scale=1.6, detail=2.5)
def shin():
    v, t = mesh_region(shin_sdf, (-.10, -.50, -.23), (.10, .10, .11), .0045, 4200); t, n = orient(shin_sdf, v, t)
    bake('shin', [(0, shin_sdf, v, t, n)], 1024, lambda p, n, ao, cav, sh: cloth_paint(p, n, ao, cav, (p[:, 1] < -.281) | ((p[:, 1] < -.24) & (length(p[:, [0, 2]] - V(0, .010)) < .0635))), lambda p, k: (noise(p * 700) - .5) * .0004, ao_scale=1.2, detail=2)

# ---------------------------------------------------------------- a sperm whale, 1 unit = 10 m, head towards +z
WZ = np.array([-.80, -.72, -.62, -.48, -.30, -.10, .10, .30, .50, .68, .77, .83])
WX = np.array([.014, .020, .031, .054, .092, .124, .136, .128, .120, .108, .088, .060]); WY = np.array([.020, .032, .050, .076, .108, .134, .146, .152, .158, .152, .132, .098]); WC = np.array([.010, .010, .010, .008, .004, .0, -.004, .0, .010, .018, .026, .034])
def loft(p):
    z = p[..., 2]; rx, ry, c = np.interp(z, WZ, WX), np.interp(z, WZ, WY), np.interp(z, WZ, WC); x, y = p[..., 0] / rx, (p[..., 1] - c) / ry
    e = 2 + .7 * step(.25, .6, z); r = (np.abs(x) ** e + np.abs(y) ** e) ** (1 / e); return smax((r - 1) * np.minimum(rx, ry), np.abs(z - .01) - .815, .045)
def whale_sdf(p):
    q = p.copy(); q[..., 0] = np.abs(q[..., 0])
    d = loft(p)
    d = smax(d, -(capsule(q, (.0, -.150, .74), (.0, -.120, .30), .036, .030)), .02)                       # where the jaw closes
    d = np.minimum(d, capsule(p, (0, -.150, .28), (0, -.146, .675), .036, .015)); d = smin(d, ellipsoid(p, (0, -.115, .20), (.085, .060, .16)), .04)
    d = smin(d, ellipsoid(p, (0, .125, -.20), (.020, .038, .085)), .03)
    for i in range(5): d = smin(d, ellipsoid(p, (0, .112 - .017 * i, -.31 - .062 * i), (.010, .013, .020)), .012)
    f = rot(q, (.125, -.080, .17), 'z', -.55); f = rot(f, (.125, -.08, .17), 'y', -.5); d = smin(d, ellipsoid(f, (.185, -.080, .14), (.085, .014, .044)), .022)
    k = rot(q, (0, .01, -.79), 'y', -.42); d = smin(d, smax(ellipsoid(k, (.105, .010, -.80), (.135, .0125, .052)), -(k[..., 2] + .845) - .0, .006), .02)
    eye = V(.1175, -.062, .325); d = smin(d, sphere(q, eye, .0125), .012); d = smax(d, -(np.abs(length((q - eye) / V(1, .62, 1)) - .0125) - .0012), .003)
    return d
def whale_fine(p, _=0):
    body = 1 - step(.18, .34, p[..., 2]); w = np.abs(noise(p * V(38, 60, 13) + 2.0 * noise(p * 10)[..., None]) - .5) * 2
    return -.0036 * body * w - .0012 * np.abs(noise(p * V(90, 90, 40)) - .5) + .0010 * fbm(p * 30, 3)
def whale():
    v, t = mesh_region(whale_sdf, (-.33, -.24, -.93), (.33, .20, .87), .0085, 8200); t, n = orient(whale_sdf, v, t)
    rs = np.random.RandomState(5); rings = [(V(s * .12, rs.uniform(-.10, .12), rs.uniform(.30, .80)), rs.uniform(.004, .017)) for s in (1, -1) for _ in range(24)]
    def paint(p, n, ao, cav, sh):
        c = np.tile([.170, .180, .190], (len(p), 1)) * (.70 + .75 * fbm(p * 14, 4))[:, None]
        c = mix(c, [.30, .30, .285], step(.40, .66, fbm(p * 26 + 5, 4)) * .55); c = mix(c, [.44, .43, .40], step(.05, .0, np.abs(p[:, 0])) * step(-.10, -.13, p[:, 1]) * step(.2, .3, p[:, 2]) * .8)
        for a, r in rings:                                                                                  # sucker scars
            c = mix(c, [.52, .51, .47], np.exp(-((length((p - a) * V(.35, 1, 1)) - r) / .0011) ** 2) * (.15 + .6 * noise(p * 130)) * .62)
        for i in range(26):
            a = V(rs.choice([-1, 1]) * .1, rs.uniform(-.1, .14), rs.uniform(-.2, .8)); d = V(0, rs.randn(), rs.randn()); d /= np.linalg.norm(d); q = (p - a) * V(.4, 1, 1); s = q @ d
            c = mix(c, [.50, .49, .46], np.exp(-(length(q - np.outer(s, d)) / .0010) ** 2) * (np.abs(s) < rs.uniform(.04, .16)) * .65)
        c = mix(c, [.045, .045, .05], clamp((cav - .80) * 5, 0, 1) * (1 - step(.18, .34, p[:, 2])) * .62)
        q = p.copy(); q[:, 0] = np.abs(q[:, 0]); e = length(q - V(.1235, -.062, .325)); c = mix(c, [.030, .024, .020], step(.0115, .0090, e))
        return c * (.40 + .60 * ao)[:, None], np.where(e < .011, .08, .46 + .2 * noise(p * 40))
    bake('whale', [(0, whale_sdf, v, t, n)], 2048, paint, whale_fine, ao_scale=3.4, detail=5)

# ---------------------------------------------------------------- the other one, in metres. Eye at the origin side, arms towards +z
SEYE = V(.255, .02, .0)
def squid_sdf(p):
    q = p.copy(); q[..., 0] = np.abs(q[..., 0])
    d = ellipsoid(p, (0, 0, 0), (.275, .245, .33))
    d = smin(d, capsule(p, (0, 0, -.30), (0, 0, -1.55), .33, .36), .10); d = smin(d, capsule(p, (0, 0, -1.55), (0, 0, -2.55), .36, .05), .12)
    lip = np.abs(length((p - V(0, 0, 0))[..., [0, 1]]) - .345) - .020; d = smin(d, smax(lip, np.abs(p[..., 2] + .36) - .045, .03), .03)
    f = rot(q, (0, 0, -2.2), 'y', -.55); d = smin(d, ellipsoid(f, (.34, 0, -2.15), (.42, .035, .36)), .05)
    for i in range(4):                                                                                      # where the arms begin
        a = (i + .5) * np.pi / 4; c, s = np.cos(a - np.pi / 2), np.sin(a - np.pi / 2); d = smin(d, capsule(q, (.115 * c, .115 * s, .20), (.165 * c, .165 * s, .62), .092, .080), .035)
    d = smax(d, -sphere(q, SEYE, .146), .018)
    ring = length((q - SEYE - V(.055, 0, 0)) * V(1, 1, 1)); lid = np.sqrt((length((q - SEYE)[..., [1, 2]]) - .140) ** 2 + (q[..., 0] - SEYE[0] - .040) ** 2) - .026
    return smin(d, lid, .030)
def squid_fine(p, _=0): return -.0035 * np.abs(noise(p * 34 + 1.6 * noise(p * 13)[..., None]) - .5) * 2 - .0016 * (noise(p * 120) - .5) + .004 * fbm(p * 12, 3)
def squid_paint(p, n, ao, cav, sh):
    c = np.tile([.400, .130, .100], (len(p), 1)) * (.65 + .8 * fbm(p * 5, 4))[:, None]; c = mix(c, [.62, .44, .38], step(.40, .68, fbm(p * 8 + 3, 4)) * .65)
    dots = step(.62, .74, noise(p * 95)) * .7 + step(.66, .78, noise(p * 48 + 9)) * .5; c = mix(c, [.215, .040, .035], clamp(dots, 0, 1))
    c = mix(c, [.70, .60, .55], clamp((cav - 1.03) * 6, 0, 1) * .35); return c * (.30 + .70 * ao)[:, None], .26 + .22 * noise(p * 22)
def squid():
    v, t = mesh_region(squid_sdf, (-.85, -.46, -2.75), (.85, .46, .76), .021, 9000); t, n = orient(squid_sdf, v, t)
    bake('squid', [(0, squid_sdf, v, t, n)], 2048, squid_paint, squid_fine, ao_scale=8, detail=12)
def arm():
    """One arm, 2.6 m, along +z, suckers on the underside. The game bends it."""
    L, N, S = 2.6, 46, 14; V_, T_, U_ = [], [], []
    def rad(s): return .088 * (1 - s) ** .85 + .006
    for i in range(N + 1):
        s = i / N; r = rad(s)
        for j in range(S + 1):
            a = j / S * 2 * np.pi; V_.append((r * np.sin(a), r * np.cos(a) * (1.0 if np.cos(a) > 0 else .72), s * L)); U_.append((j / S * .5, s * 6))
    for i in range(N):
        for j in range(S): a = i * (S + 1) + j; b = a + S + 1; T_ += [(a, b, a + 1), (a + 1, b, b + 1)]
    k = 0; s = .04
    while s < .97:
        r = rad(s); w = r * .50; cx = (1 if k % 2 else -1) * r * .52; o = len(V_); M = 12
        prof = ((.62, .0), (1.0, .55), (.86, .80), (.60, .62), (.42, .30))
        for (q, h) in prof:
            for j in range(M): a = j / M * 2 * np.pi; V_.append((cx + w * q * np.cos(a), -r * .60 - w * h, s * L + w * q * np.sin(a))); U_.append((.55 + .40 * h * (1 if q > .7 else .6), a / 6.283))
        V_.append((cx, -r * .60 - w * .22, s * L)); U_.append((.52, 0))
        for a in range(len(prof) - 1):
            for j in range(M): x, y = o + a * M + j, o + a * M + (j + 1) % M; T_ += [(x, x + M, y), (y, x + M, y + M)]
        for j in range(M): T_.append((o + 4 * M + j, o + 5 * M, o + 4 * M + (j + 1) % M))
        s += .0125 + .030 * (1 - s) ** .9 * .75; k += 1
    save_poly('arm', V_, T_, U_)

# ---------------------------------------------------------------- plain polygon models: the texture coordinate carries (shade, kind) instead
def save_poly(name, v, t, uv, flat=False):
    v, t, uv = np.asarray(v, float), np.asarray(t, int), np.asarray(uv, float)
    if flat: v, uv, t = v[t].reshape(-1, 3), uv[t].reshape(-1, 2), np.arange(t.size).reshape(-1, 3)
    fn = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); n = np.zeros_like(v)
    for k in range(3): np.add.at(n, t[:, k], fn)
    n /= np.maximum(length(n)[:, None], 1e-12); tg = np.tile([1., 0, 0, 1.], (len(v), 1))
    write_glb(name, v, t, n, tg, uv); print(f'{name}: {len(v)} verts, {len(t)} tris')

def rock(p, big=1.):
    """Displacement of the cliff, metres: buttresses, ledges, blocks."""
    d = 9.0 * (fbm(p * V(.022, .012, .022) + 3, 3) - .45) * 2 + 3.2 * (fbm(p * V(.085, .050, .085) + 7, 3) - .45) * 2
    y = p[..., 1] + 5 * (fbm(p * .05 + 5, 2) - .4) * 2; led = (y / 11.0) % 1.0; d = d + 2.6 * (1 - step(.0, .75, led)) * step(.0, .05, led) * (.4 + 1.2 * noise(p * .06 + 9))
    return d + 1.15 * (fbm(p * .30 + 1, 3) - .45) * 2 * big
def trench():
    """The near wall: a notch bitten out of the edge of the shelf, with you hanging in the mouth of it. x along the edge, y up, -z out over the trench."""
    s = np.linspace(-1, 1, 171); x = np.sign(s) * (np.abs(s) * 34 + np.abs(s) ** 3.4 * 300)
    top = np.linspace(0, 1, 26) ** 1.7; up = -20 - .5 * (1 - top) * 0
    ys = np.concatenate([np.full(25, 0.), -np.cumsum(np.concatenate([np.full(118, 1.25), np.linspace(1.3, 9, 52)]))]); shelf = np.concatenate([(1 - np.linspace(0, 1, 26)[:-1]) ** 1.6 * 120, np.zeros(170)])
    X, Y = np.meshgrid(x, ys, indexing='ij'); H = np.broadcast_to(shelf, X.shape).copy()
    wall = 3.5 + 15.5 * np.exp(-(X / 27) ** 2) - 4 * np.exp(-((np.abs(X) - 46) / 16) ** 2)                       # behind you, and coming round on both sides
    wall = wall + 70 * step(-172, -215, Y) ** 1.3                                                              # deep down it falls away from under itself
    P = np.stack([X, Y, wall], -1); d = rock(P); edge = step(0, -9, Y)
    Z = wall - d * (.25 + .75 * edge) + H; YY = Y - 20 + (1 - edge) * (1.6 * (fbm(np.stack([X, H, Y], -1) * .09, 3) - .45) * 2 + np.maximum(0, 0)) - H * .02
    YY = YY - 1.6 * step(1.5, 0, H) * step(-3, 0, Y)
    # a ledge on the right, a hundred metres down, for the wreck to lie on
    on = step(4, 16, X) * step(98, 80, X);
    yr = YY + 119; prof = step(1.0, -1.0, yr) * step(-34, -4, yr); Z = Z - on * prof * (19 + 2.5 * (fbm(P * .12 + 8, 3) - .45) * 2)
    # shade: how far each spot sits below its surroundings
    zz = Z - H; sh = clamp(.62 - (gaussian_filter(zz, 2.2) - zz) * -.34, .12, 1.15); sh2 = clamp(.75 + (gaussian_filter(zz, 7) - zz) * .10, .45, 1.1)
    nx, ny = X.shape; v = np.stack([X, YY, Z], -1).reshape(-1, 3); uv = np.stack([(sh * sh2).reshape(-1), np.zeros(nx * ny)], -1); i = np.arange(nx * ny).reshape(nx, ny)
    a, b, c, e = i[:-1, :-1].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(), i[:-1, 1:].ravel(); t = np.concatenate([np.stack([a, b, e], -1), np.stack([b, c, e], -1)])
    fn = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); t = t if fn[:, 2].mean() < 0 else t[:, ::-1]
    save_poly('trench', v, t, uv)
    # the far side, a hundred and seventy metres off
    x = np.linspace(-420, 420, 90); y = np.concatenate([[0.], -np.cumsum(np.linspace(4, 14, 40))]); X, Y = np.meshgrid(x, y, indexing='ij'); P = np.stack([X, Y, np.full_like(X, 400.)], -1)
    Z = -175 + rock(P, .3) * 1.9 + 26 * (fbm(P * V(.008, .004, 1) + 2, 3) - .45) * 2 - 60 * step(0, 1, (Y + 0) * 0); Z[:, 0] = -320; nx, ny = X.shape
    v = np.stack([X, Y - 26 + 14 * (fbm(P * V(.012, 0, 0) + 4, 3) - .45) * 2 * step(-60, 0, Y), Z], -1).reshape(-1, 3); uv = np.stack([np.full(nx * ny, .8), np.zeros(nx * ny)], -1); i = np.arange(nx * ny).reshape(nx, ny)
    a, b, c, e = i[:-1, :-1].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(), i[:-1, 1:].ravel(); t = np.concatenate([np.stack([a, b, e], -1), np.stack([b, c, e], -1)]); fn = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); t = t if fn[:, 2].mean() > 0 else t[:, ::-1]
    save_poly('trench_far', v, t, uv)

def boat():
    """A 3.7 m rowing boat. Waterline at y = 0, bow at -z. Two files: painted boards and bare wood."""
    N, J = 28, 6; us = np.linspace(0, 1, N + 1)
    w = lambda u: .70 * (1 - .28 * np.clip((.42 - u) / .42, 0, 1) ** 2) * (1 - np.clip((u - .42) / .58, 0, 1) ** 2.6) + .012
    top = lambda u: .40 + .24 * u ** 2.5 + .07 * (1 - u) ** 3; bot = lambda u: -.16 + .50 * np.clip((u - .78) / .22, 0, 1) ** 2
    def at(u, a, out=0.):
        th = a * np.pi / 2; x = (w(u) + out) * np.sin(th) ** .8; return V(x, bot(u) - out * np.cos(th) + (top(u) - bot(u)) * (1 - np.cos(th)), 1.75 - 3.7 * u - .16 * np.clip((u - .8) / .2, 0, 1) * a + .06 * np.clip(.1 - u, 0, .1) * 10 * a)
    VV, TT, UU = [], [], []
    def quad(q, uv):
        o = len(VV); VV.extend(q); UU.extend(uv); TT.extend([(o, o + 1, o + 2), (o, o + 2, o + 3)])
    def grid(P, U, flip):
        P = np.asarray(P); n, m = P.shape[:2]; o = len(VV); VV.extend(P.reshape(-1, 3)); UU.extend(np.asarray(U).reshape(-1, 2))
        for i in range(n - 1):
            for j in range(m - 1): a, b, c, d = o + i * m + j, o + (i + 1) * m + j, o + (i + 1) * m + j + 1, o + i * m + j + 1; TT.extend([(a, b, c), (a, c, d)] if not flip else [(a, c, b), (a, d, c)])
    for sx in (1, -1):
        for out in (0., -.020):
            for j in range(J):
                k = (j * 3 + (2 if sx > 0 else 5) + (1 if out else 0)) % 8; lap = .010 if not out else 0.
                P = [[at(u, (j + (0 if q == 0 else 1)) / J, out + (lap if q == 0 and j else 0)) * V(sx, 1, 1) for q in (0, 1)] for u in us]; U = [[((k + (.06 if q == 0 else .94)) / 8, u * 3.1 + .37 * k) for q in (0, 1)] for u in us]
                grid(P, U, (sx > 0) == (out == 0.))
    for z, out, fl in ((0., .0, False), (-.022, -.02, True)):                                        # transom
        for j in range(J):
            a, b = at(0, j / J, out), at(0, (j + 1) / J, out); q = [(-a[0], a[1], a[2] + z), (a[0], a[1], a[2] + z), (b[0], b[1], b[2] + z), (-b[0], b[1], b[2] + z)]; uv = [((q[i][1] + .2) * 1.2 % 1, q[i][0]) for i in range(4)]; quad(q if not fl else q[::-1], uv if not fl else uv[::-1])
    save_poly('boat_hull', VV, TT, UU); VV.clear(); TT.clear(); UU.clear()
    def sweep(path, side, up, board):
        """A square section bent along a path. side and up: half sizes along the given directions at each point."""
        P = [p for p, _, _ in path]; L = np.concatenate([[0], np.cumsum(length(np.diff(np.array(P), axis=0)))])
        for e in range(4):
            g, uv = [], []
            for i, (p, s, t) in enumerate(path):
                c = [-1, 1, 1, -1]; d = [-1, -1, 1, 1]; g.append([p + s * side * c[e] + t * up * d[e], p + s * side * c[(e + 1) % 4] + t * up * d[(e + 1) % 4]]); uv.append([((board + .2) / 8, L[i] / 1.2), ((board + .55) / 8, L[i] / 1.2)])
            grid(g, uv, False); 
        for i, r in ((0, 1), (-1, -1)): p, s, t = path[i]; q = [p - s * side - t * up, p + s * side - t * up, p + s * side + t * up, p - s * side + t * up]; quad(q[::r], [((board + .3) / 8, .1)] * 4)
    for sx in (1, -1):
        path = []
        for u in us: a, b = at(u, 1), at(min(u + .01, 1), 1); f = (b - a) if u < 1 else a - at(u - .01, 1); f = f / np.linalg.norm(f); s = np.cross(V(0, 1, 0), f); s /= np.linalg.norm(s); path.append(((a + V(-.010, .008, 0)) * V(sx, 1, 1), s * V(-1 if sx < 0 else 1, 1, 1), V(0, 1, 0)))
        sweep(path if sx > 0 else path, .030, .017, 3 if sx > 0 else 6)
        for u in np.linspace(.10, .86, 9):                                                             # ribs
            path = [];
            for a in np.linspace(.12, .97, 12): p = at(u, a, -.028); q = at(u, a + .01, -.028); f = q - p; f /= np.linalg.norm(f); path.append((p * V(sx, 1, 1), V(0, 0, 1) * sx, np.cross(V(0, 0, 1), f) * V(sx, 1, 1)))
            sweep(path, .014, .010, int(u * 40) % 8)
    path = [(V(0, bot(u) - .022, 1.75 - 3.7 * u), V(1, 0, 0), V(0, 1, 0)) for u in us]; sweep(path, .018, .026, 1)
    path = [(at(1, a) * V(0, 1, 1) + V(0, 0, -.014), V(1, 0, 0), V(0, 0, 1)) for a in np.linspace(0, 1.06, 9)]; sweep(path, .022, .026, 2)
    save_poly('boat_wood', VV, TT, UU)

def anchor():
    """A small fisherman's anchor, ring at the origin, hanging down."""
    VV, TT, UU = [], [], []
    def tube(pts, rs, n=9):
        pts = np.asarray(pts, float); o = len(VV); L = np.concatenate([[0], np.cumsum(length(np.diff(pts, axis=0)))])
        for i, p in enumerate(pts):
            d = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]; d = d / np.linalg.norm(d) if np.linalg.norm(d) > 1e-6 else (V(0, 1, 0) if abs(pts[0][1] - pts[-1][1]) > .1 else V(0, 0, 1)); u = np.cross(d, V(0, 0, 1) if abs(d[2]) < .9 else V(1, 0, 0)); u /= np.linalg.norm(u); w = np.cross(d, u)
            for k in range(n + 1): a = k / n * 2 * np.pi; VV.append(p + (u * np.cos(a) + w * np.sin(a)) * rs[i]); UU.append((k / n * .12, L[i] * 1.2))
        for i in range(len(pts) - 1):
            for k in range(n): a = o + i * (n + 1) + k; b = a + n + 1; TT.extend([(a, a + 1, b), (a + 1, b + 1, b)])
    tube([(0, 0, 0), (0, 0, 0), (0, -.30, 0), (0, -.56, 0), (0, -.56, 0)], [0, .014, .016, .020, 0]); a = np.linspace(-1.05, 1.05, 13); tube([(np.sin(x) * .24, -.33 - np.cos(x) * .24, 0) for x in a], [.004] + [.012 + .007 * np.cos(x) for x in a[1:-1]] + [.004]); tube([(0, -.07, -.24), (0, -.07, -.23), (0, -.07, .23), (0, -.07, .24)], [0, .011, .011, 0])
    t = np.linspace(0, 2 * np.pi, 15); tube([(np.sin(x) * .030, .028 - np.cos(x) * .030, 0) for x in t], [.006] * 15, 7)
    for s in (1, -1):
        c = V(s * .205, -.435, 0); q = [c + V(s * .055, .085, 0), c + V(-s * .02, -.01, .062), c + V(-s * .02, -.01, -.062)]; f = np.cross(q[1] - q[0], q[2] - q[0]); f = f / np.linalg.norm(f) * .006
        o = len(VV); VV.extend([p + f for p in q] + [p - f for p in q]); UU.extend([(.02, .1), (.1, .2), (.0, .3)] * 2); TT.extend([(o, o + 1, o + 2), (o + 3, o + 5, o + 4)] + [x for i in range(3) for x in ((o + i, o + 3 + i, o + (i + 1) % 3), (o + (i + 1) % 3, o + 3 + i, o + 3 + (i + 1) % 3))])
    save_poly('anchor', VV, TT, UU)

def torso_sdf(p):
    d = smin(ellipsoid(p, (0, -.42, .02), (.185, .17, .118)), ellipsoid(p, (0, -.62, .0), (.165, .19, .120)), .06); d = smin(d, ellipsoid(p, (0, -.79, .0), (.180, .105, .128)), .05)
    q = p.copy(); q[..., 0] = np.abs(q[..., 0]); d = smin(d, capsule(q, (.10, -.275, .035), (.185, -.33, .035), .062, .070), .05); d = smin(d, capsule(p, (0, -.30, .045), (0, -.215, .035), .070, .064), .03)
    d = smax(d, -capsule(p, (0, -.10, .02), (0, -.245, .035), .056), .012)
    d = d + folds(p + 2, V(9, 22, 9), .010) * .8
    bib = (np.abs(p[..., 0]) < .125 + .25 * np.maximum(-.50 - p[..., 1], 0)) & (p[..., 2] < 0); edge = np.maximum(np.abs(p[..., 0]) - (.120 + .25 * np.maximum(-.50 - p[..., 1], 0)), p[..., 1] + .395); front = np.maximum(edge, p[..., 2] - .01); strap = np.maximum(np.abs(np.abs(p[..., 0]) - .088) - .019, np.maximum(-.42 - p[..., 1], p[..., 1] + .10))
    low = np.maximum(p[..., 1] + .60, -9.); wear = np.minimum(np.minimum(front, strap), low); return d - .006 * step(.006, -.006, wear)
def torso():
    v, t = mesh_region(torso_sdf, (-.30, -.93, -.19), (.30, -.12, .20), .009, 3600); t, n = orient(torso_sdf, v, t)
    def paint(p, n, ao, cav, sh):
        edge = np.maximum(np.abs(p[:, 0]) - (.120 + .25 * np.maximum(-.50 - p[:, 1], 0)), p[:, 1] + .395); front = np.maximum(edge, p[:, 2] - .01); strap = np.maximum(np.abs(np.abs(p[:, 0]) - .088) - .019, np.maximum(-.42 - p[:, 1], p[:, 1] + .10)); wear = np.minimum(np.minimum(front, strap), p[:, 1] + .60) < 0
        c, r = cloth_paint(p, n, np.ones(len(p)), cav, np.zeros(len(p), bool)); rib = .5 + .5 * np.sin((np.arctan2(p[:, 0], -p[:, 2]) * .15) * 2 * np.pi * 170); rows = .5 + .5 * np.sin(p[:, 1] * 2 * np.pi * 190); wool = np.tile([.070, .092, .135], (len(p), 1)) * (.55 + .45 * rib * (.6 + .4 * rows) + .35 * fbm(p * 24, 3))[:, None]
        hole = step(.066, .050, length(p[:, [0, 2]] - V(0, .035))) * (p[:, 1] > -.32); c = np.where(wear[:, None], c, wool); c = mix(c, [.012, .012, .014], hole); return c * (.35 + .65 * ao)[:, None], np.where(wear, r, .95)
    bake('torso', [(0, torso_sdf, v, t, n)], 1024, paint, lambda p, k: (noise(p * 500) - .5) * .0006, ao_scale=2, detail=2.5)

def wreck():
    """A 64 m coaster. Stern at z = 0, bow at z = -64, keel at y = 0. kind: 0 plate, .5 deck and gear, 1 holes and black glass."""
    VV, TT, UU = [], [], []
    def quad(a, b, c, d, k=0., sh=1.):
        o = len(VV); VV.extend([a, b, c, d]); UU.extend([(sh, k)] * 4); TT.extend([(o, o + 1, o + 2), (o, o + 2, o + 3)])
    def box(c, s, k=.5, ry=0., rx=0., rz=0.):
        c = np.asarray(c, float); s = np.asarray(s, float) / 2
        def R(p):
            x, y, z = p; x, y = x * np.cos(rz) - y * np.sin(rz), x * np.sin(rz) + y * np.cos(rz); y, z = y * np.cos(rx) - z * np.sin(rx), y * np.sin(rx) + z * np.cos(rx); x, z = x * np.cos(ry) + z * np.sin(ry), -x * np.sin(ry) + z * np.cos(ry); return tuple(c + (x, y, z))
        for ax in range(3):
            for sg in (-1, 1):
                u, w = (ax + 1) % 3, (ax + 2) % 3; q = []
                for (i, j) in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    p = [0, 0, 0]; p[ax] = sg * s[ax]; p[u] = i * s[u] * sg; p[w] = j * s[w]; q.append(R(p))
                quad(*q, k=k)
    def tube(a, b, r, r2=None, n=8, k=.5):
        a, b = V(*a), V(*b); d = (b - a) / np.linalg.norm(b - a); u = np.cross(d, V(0, 1, 0) if abs(d[1]) < .9 else V(1, 0, 0)); u /= np.linalg.norm(u); w = np.cross(d, u); r2 = r if r2 is None else r2
        c = [u * np.cos(i / n * 2 * np.pi) + w * np.sin(i / n * 2 * np.pi) for i in range(n)]
        for i in range(n): j = (i + 1) % n; quad(a + c[i] * r, a + c[j] * r, b + c[j] * r2, b + c[i] * r2, k=k)
    # hull: stations from the stern forward
    zs = np.linspace(0, -64, 41); hw = lambda z: 5.2 * (1 - np.clip((-z - 46) / 18, 0, 1) ** 2.2) * (.62 + .38 * step(0, 10, -z)); sheer = lambda z: 7.4 + 2.6 * np.clip((-z - 42) / 22, 0, 1) ** 2 + .9 * np.clip((10 + z) / 10, 0, 1) ** 2
    M = 15; ring = []
    for z in zs:
        w, h = hw(z), sheer(z); fine = step(0, 16, -z) * (1 - np.clip((-z - 48) / 16, 0, 1) ** 1.3); keel = 3.3 * (1 - step(0, 9, -z)); row = []
        for j in range(M):
            a = j / (M - 1); yy = keel + (h - keel) * a ** (1.05 + .5 * fine); full = 1 - (1 - np.clip(a * (1.25 + 3.4 * fine), 0, 1)) ** (2 + 2 * fine); row.append((w * full, yy, z - (3.2 * np.clip((-z - 56) / 8, 0, 1) * a) + 1.7 * np.clip(1 + z / 6, 0, 1) * a ** 2))
        ring.append(row)
    ring = np.array(ring); hole = lambda i, j: (i in (17, 18) and 3 <= j <= 6) or (i == 19 and 4 <= j <= 5) or (i == 16 and j == 4)
    for i in range(len(zs) - 1):
        for j in range(M - 1):
            a, b, c, d = ring[i, j], ring[i + 1, j], ring[i + 1, j + 1], ring[i, j + 1]
            for sx in (1, -1):
                if sx == 1 and hole(i, j): continue
                m = lambda p: (p[0] * sx, p[1], p[2]); dent = .0; q = [m(a), m(b), m(c), m(d)]; quad(*(q if sx > 0 else q[::-1]), k=0.)
    for j in range(M - 1): a, d = ring[0, j], ring[0, j + 1]; quad((-a[0], a[1], a[2]), (a[0], a[1], a[2]), (d[0], d[1], d[2]), (-d[0], d[1], d[2]), k=0.)
    for i in range(len(zs) - 1):
        a, b = ring[i, -1], ring[i + 1, -1]; y = 1.0; quad((-a[0], a[1] - y, a[2]), (a[0], a[1] - y, a[2]), (b[0], b[1] - y, b[2]), (-b[0], b[1] - y, b[2]), k=.5)
        for sx in (1, -1): box(((a[0] + b[0]) / 2 * sx, (a[1] + b[1]) / 2 + .02, (a[2] + b[2]) / 2), (.22, .16, abs(a[2] - b[2]) + .25), ry=np.arctan2((a[0] - b[0]) * sx, a[2] - b[2]))
    # bridge aft, funnel, hatches, masts and what is left of the rails
    box((0, 9.0, -10.5), (8.6, 3.0, 9.0)); box((0, 11.6, -11.5), (7.2, 2.4, 6.0)); box((0, 13.9, -12.4), (6.4, 2.3, 3.8)); box((0, 15.15, -12.4), (7.4, .16, 4.8))
    for x in np.linspace(-2.6, 2.6, 6): box((x, 14.1, -14.31), (.72, .85, .06), 1.)
    for z in (-11.2, -13.4):
        for sx in (1, -1): box((3.21 * sx, 14.1, z), (.06, .85, .9), 1.)
    for z in np.linspace(-7.5, -13.5, 5):
        for sx in (1, -1): box((4.31 * sx, 9.3, z), (.06, .55, .55), 1.)
    for x in (-2.4, 0, 2.4): box((x, 9.3, -5.98), (.7, .7 if x else 1.9, .06), 1.)
    tube((0, 12.0, -7.6), (0, 17.6, -6.8), 1.05, .95, 14); tube((0, 17.61, -6.8), (0, 17.62, -6.8), .85, .01, 14, 1.)
    for z in (-24, -38): box((0, 7.3, z), (5.6, 1.5, 9.5)); box((0, 8.1, z), (5.2, .1, 9.0), 1.)
    tube((0, 7, -31), (1.6, 22, -31.6), .28, .14); tube((.6, 12, -31.2), (4.8, 9.3, -22), .13, .09); tube((.5, 11.5, -31.2), (-6.2, 3.5, -38.5), .13, .09); tube((0, 9, -53), (-.9, 19, -52.6), .2, .1)
    for i in range(0, 40, 2):
        a = ring[i, -1]
        for sx in (1, -1):
            if (i * 7 + sx) % 5: tube((a[0] * sx, a[1], a[2]), (a[0] * sx * (1 + .04 * ((i * 3) % 4 - 1)), a[1] + 1.05, a[2]), .035, n=5)
            if (i * 5 + sx) % 7 > 1 and i < 38: b = ring[i + 2, -1]; tube((a[0] * sx, a[1] + 1.05, a[2]), (b[0] * sx, b[1] + 1.0, b[2]), .028, n=5)
    # stern gear: rudder, shaft, and the screw
    box((0, 2.35, 1.35), (.34, 4.6, 2.3), 0.); tube((0, 4.6, .55), (0, 7, .55), .28); tube((0, 1.95, -4.5), (0, 1.95, -.55), .42, .34, 12); tube((0, 1.95, -.55), (0, 1.95, .02), .48, .22, 14)
    save_poly('wreck', VV, TT, UU, flat=False); VV.clear(); TT.clear(); UU.clear()                      # the blades are on their own, because they turn
    for b in range(4):
        a0 = b * np.pi / 2 + .5; pr = []
        for i in range(9):
            s = i / 8; r = .40 + 1.62 * s; w = .30 + .78 * np.sin(np.pi * min(s * .92 + .10, 1)) ** .8 * (1 if s < .93 else .7); tw = 1.05 - .62 * s; row = []
            for j in range(5):
                u = (j / 4 - .5) * w; an = a0 + (u * np.cos(tw) + .20 * s ** 2) / r; row.append(V(np.cos(an) * r, np.sin(an) * r, u * np.sin(tw) - .06 * s))
            pr.append(row)
        for i in range(8):
            for j in range(4):
                q = [pr[i][j], pr[i + 1][j], pr[i + 1][j + 1], pr[i][j + 1]]; quad(*q, k=.5); quad(*[p + V(0, 0, .05) for p in q[::-1]], k=.5)
    save_poly('screw', VV, TT, UU, flat=False)

if __name__ == '__main__':
    for k in sys.argv[1:] or ['thigh', 'shin', 'torso', 'boat', 'anchor', 'whale', 'squid', 'arm', 'trench', 'wreck']: globals()[k]()
