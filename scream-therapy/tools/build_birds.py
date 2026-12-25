#!/usr/bin/env python3
"""The birds in "Birds of a Feather...". Usage: python3 tools/build_birds.py [hi mid low far fly small plume]
A perched crow in four sizes, all from one sculpture, with a gull's colours for the same shape, and one with its wings open for the air.
They face -z with their feet at y = 0. Metres."""
import sys
import numpy as np
import sculpt
from sculpt import *
from build_mast_models import Geo

def mix(a, b, w): return a * (1 - w[:, None]) + np.asarray(b, float) * w[:, None]
def step(a, b, x): t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def side(p): q = p.copy(); q[..., 0] = np.abs(q[..., 0]); return q

# ---------------------------------------------------------------- the shape
WS, WT = V(.040, .203, -.054), V(.012, .106, .212)                         # the folded wing, shoulder to tip
WD = (WT - WS) / np.linalg.norm(WT - WS); WL = np.linalg.norm(WT - WS); WO = np.cross(WD, V(0, 1, 0)) * -1; WO /= np.linalg.norm(WO); WO = WO if WO[0] > 0 else -WO; WU = np.cross(WO, WD); WU = WU if WU[1] > 0 else -WU
def wing_at(q): d = q - WS; return d @ WD / WL, d @ WU, d @ WO                                  # along, up, out
WB = lambda s: np.interp(s, [-.06, 0, .10, .30, .55, .80, 1.0], [.006, .024, .036, .041, .034, .020, .006])
def wing_sdf(q):
    s, h, o = wing_at(q); b = WB(s); bow = o + 7.5 * (h - .004) ** 2 - .010 * np.sin(np.clip(s, 0, 1) * np.pi); d = (np.sqrt((bow / .0105) ** 2 + (h / b) ** 2 + 1e-9) - 1) * np.minimum(.0105, b) * .8
    return smax(d, np.maximum(-s - .05, s - 1.0) * WL, .010)
TA, TB = V(0, .148, .080), V(0, .088, .236); TD = (TB - TA) / np.linalg.norm(TB - TA); TN = np.cross(TD, V(1, 0, 0)); TN = TN if TN[1] > 0 else -TN
def tail_sdf(q): d = q - TA; s, n = d @ TD, d @ TN; w = np.interp(s, [0, .05, .16], [.016, .021, .033]); return smax(smax(np.abs(n + q[..., 0] ** 2 * 5) - np.interp(s, [0, .06, .17], [.012, .0055, .0030]), q[..., 0] - w, .008), np.maximum(s - .176 + q[..., 0] ** 2 * 14, -.012 - s), .006)
def body_sdf(p):
    q = side(p)
    d = capsule(p, (0, .172, -.034), (0, .150, .078), .049, .028); d = smin(d, ellipsoid(p, (0, .168, -.044), (.045, .050, .048)), .02)
    d = smin(d, capsule(p, (0, .204, -.060), (0, .252, -.092), .038, .0255), .028); d = smin(d, ellipsoid(p, (0, .2640, -.1040), (.0228, .0208, .0350)), .012)
    d = smin(d, capsule(p, (0, .2650, -.128), (0, .2625, -.154), .0118, .0050), .010)                       # bristles over the nose
    d = smin(d, capsule(q, (.026, .122, .012), (.032, .074, .004), .022, .0075), .018); d = smin(d, tail_sdf(q), .012)
    d = smax(d, -sphere(q, (.0238, .2680, -.1190), .0058), .003); return smin(d, wing_sdf(q), .004)
GAPE = lambda p: p[..., 1] - (.2530 + (p[..., 2] + .120) * .060)                          # the line the beak closes on
def upper_sdf(p): r = p * V(1.35, 1, 1); d = smin(capsule(r, (0, .2590, -.124), (0, .2565, -.176), .0134, .0082), capsule(r, (0, .2560, -.176), (0, .2455, -.2040), .0078, .0012), .008); return smax(d, -GAPE(p) - .0001, .0012)
def lower_sdf(p): r = p * V(1.30, 1, 1); d = capsule(r, (0, .2505, -.120), (0, .2478, -.1900), .0100, .0022); return smax(d, GAPE(p) + .0004, .0010)
def leg_sdf(p):
    q = side(p); d = capsule(q, (.0320, .088, .005), (.0350, .012, .000), .0046, .0040); d = smin(d, sphere(q, (.0350, .0105, .000), .0056), .004)
    for tip, mid in (((.0350, .0040, -.043), (.0350, .0085, -.022)), ((.0540, .0040, -.034), (.0450, .0080, -.018)), ((.0180, .0040, -.036), (.0260, .0080, -.018)), ((.0335, .0040, .030), (.0345, .0080, .015))):
        d = smin(d, capsule(q, (.0350, .0085, .000), mid, .0044, .0040), .002); d = smin(d, capsule(q, mid, tip, .0040, .0030), .002)
        t, m = V(*tip), V(*mid); f = (t - m) / np.linalg.norm(t - m); d = np.minimum(d, capsule(q, t, t + f * .006 + V(0, .0010, 0), .0024, .0018)); d = np.minimum(d, capsule(q, t + f * .006 + V(0, .0010, 0), t + f * .012 - V(0, .0030, 0), .0018, .0005))
    return d
def eye_sdf(p): return sphere(side(p), (.0200, .2680, -.1188), .0052)

# ---------------------------------------------------------------- the feathers
def rows(s, a, d, w, curve=.45, seed=0.):
    """Feathers laid like tiles, each row over the next. How raised this spot is, a number for the feather it is on, and how far it is across it."""
    v = s / d; k = np.floor(v); pick = lambda k: a / w + .5 * np.mod(k, 2) + .31 * np.sin(k * 7.7); u = pick(k); fu = u - np.round(u); on = v < k + 1 - curve * (2 * fu) ** 2
    k = np.where(on, k, k + 1); u = pick(k); fu = u - np.round(u); t = (v - k + 1) / (2 - curve * (2 * fu) ** 2)
    n = np.mod(np.sin(k * 12.9898 + np.round(u) * 78.233 + seed) * 43758.5453, 1.0); return np.clip(t, 0, 1.2), n, fu
def feathers(p):
    """height in metres, a random number per feather, how near an edge, and what kind: 0 small, 1 wing covert, 2 long wing or tail feather"""
    q = side(p); s, h, o = wing_at(q); b = WB(s); in_wing = (wing_sdf(q) < .0035) & (s > -.04); fwd = q[..., 2] - .62 * (q[..., 1] - .17); a = np.arctan2(p[..., 0], q[..., 1] - (.150 + .55 * np.clip(-q[..., 2] - .03, 0, .1))) * .052
    size = np.interp(fwd, [-.17, -.13, -.09, -.05, .02, .08], [.0045, .0055, .0085, .0125, .0150, .0170]); warp = np.interp(fwd, [-.17, -.13, -.09, -.05, .02, .08], np.cumsum([0, 8.0, 5.6, 3.8, 5.0, 3.7])); j = .30 * (fbm(p * 60, 2) - .45)
    t, n, fu = rows(warp + j, a + .003 * j, 1.0, size * .80, .55); H = size * .080 * t; edge = step(.80, 1.0, t) + step(.42, .5, np.abs(fu)) * .5; kind = np.zeros(len(p)); barb = fu * 40 + t * 9
    # coverts, then the long feathers, stacked down the wing
    cs = np.interp(s, [0, .12, .26, .46], [0, 2.0, 3.7, 5.1]) + .12 * (h / b); t2, n2, f2 = rows(cs, h + .010 * s, 1.0, np.interp(s, [0, .5], [.0085, .0150]), .40, 3.); cov = in_wing & (s < .40 + .10 * (h / b))
    H = np.where(cov, .0011 * t2, H); n = np.where(cov, n2, n); edge = np.where(cov, step(.80, 1., t2) + .5 * step(.42, .5, np.abs(f2)), edge); kind = np.where(cov, 1, kind); barb = np.where(cov, f2 * 40 + t2 * 14, barb)
    fly = in_wing & ~cov; g = (h / b * .5 + .5) * 6.5 + 1.5 * s; k = np.floor(g); f3 = g - k; H = np.where(fly, .0017 * f3 + .0004 * np.exp(-((f3 - .62) / .05) ** 2), H); n = np.where(fly, np.mod(np.sin(k * 17.3 + 2) * 4375.85, 1), n); edge = np.where(fly, step(.90, 1., f3) + step(.06, 0, f3), edge); kind = np.where(fly, 2, kind); barb = np.where(fly, f3 * 24 + s * WL * 900, barb)
    d = q - TA; ts = d @ TD; tail = (~in_wing) & (ts > .030) & (np.abs(d @ TN) < .02); g = q[..., 0] / .0085 * (1 - .8 * np.clip(ts - .06, 0, 1)) + .5; k = np.floor(g); f4 = g - k; H = np.where(tail, .0012 * (1 - f4) + .0003 * np.exp(-((f4 - .5) / .06) ** 2), H); n = np.where(tail, np.mod(np.sin(k * 9.1 + 5) * 4375.85, 1), n); edge = np.where(tail, step(.10, 0, f4), edge); kind = np.where(tail, 2, kind); barb = np.where(tail, f4 * 24 + ts * 900, barb)
    H = H + .00005 * np.interp(p[..., 2], [-.12, -.05], [.35, 1]) * np.sin(barb * 6.283) * (1 - np.clip(edge, 0, 1)); return H, n, np.clip(edge, 0, 1), kind
def fine(q, k):
    if k == 0: return -feathers(q)[0]
    if k in (1, 2): return .00022 * noise(q * V(500, 700, 160)) + .0004 * noise(q * 160)
    if k == 3: a = np.mod(q[..., 1] * 260 + np.abs(q[..., 2]) * 260, 1.); return .00045 * step(.75, 1, a) + .0002 * noise(q * 600)
    return np.zeros(q.shape[:-1])

# ---------------------------------------------------------------- the colours
def crow_paint(p, n, ao, cav, sh):
    H, r, e, kind = feathers(p); fr = r[:, None]; c = np.tile([.040, .042, .052], (len(p), 1)) * (.74 + .52 * fr); up = step(-.2, .7, n[:, 1])
    c = mix(c, [.036, .046, .092], (kind > 0) * .60 * (.5 + .5 * r)); c = mix(c, [.055, .044, .085], (kind == 0) * step(.16, .24, p[:, 1]) * .45); c = mix(c, [.120, .110, .108], e * (.18 + .40 * step(.55, .95, r)) * np.where(kind == 2, .9, .55)); c = mix(c, [.022, .022, .026], clamp((1 - cav) * 1.3, 0, .8)); rough = .40 + .22 * r + .20 * e - .10 * (kind > 0) - .05 * up
    dust = step(.52, .80, fbm(p * 34 + 3, 3)); c = mix(c, [.23, .20, .165], dust * .16 * (1 - up * .3)); rough = rough + dust * .1
    bk = (sh == 1) | (sh == 2); w = fbm(p * V(160, 120, 60), 3); c = np.where(bk[:, None], np.array([.066, .064, .066]) * (.65 + .8 * w)[:, None], c); c = np.where((bk & (w > .62))[:, None], c * .5 + V(.14, .13, .12) * .5, c); rough = np.where(bk, .30 + .35 * w, rough)
    gum = (sh == 2) & (n[:, 1] > .5) | (sh == 1) & (n[:, 1] < -.6); c = np.where(gum[:, None], V(.24, .075, .070), c); rough = np.where(gum, .25, rough)
    lg = sh == 3; k = step(.75, 1., np.mod(p[:, 1] * 260 + np.abs(p[:, 2]) * 260, 1.)); c = np.where(lg[:, None], np.array([.092, .086, .084]) * (.7 + .6 * noise(p * 300))[:, None] * (1 - .5 * k)[:, None], c); rough = np.where(lg, .5, rough)
    return eyes(p, sh, c * np.where(sh == 4, 1, .35 + .65 * ao)[:, None], rough, [.060, .030, .016], .0027)
def eyes(p, sh, c, rough, iris, pupil):
    y = sh == 4; q = side(p); d = q - V(.0200, .2680, -.1188); f = V(.92, .06, -.38); f /= np.linalg.norm(f); a = length(d - (d @ f)[:, None] * f); col = np.where((a < pupil)[:, None], V(.008, .008, .009), np.asarray(iris) * (.7 + 60 * a)[:, None]); return np.where(y[:, None], col, c), np.where(y, .06, rough), y.astype(float)
def gull_paint(p, n, ao, cav, sh):
    H, r, e, kind = feathers(p); s, h, o = wing_at(side(p)); wing = (kind > 0) & (wing_sdf(side(p)) < .0035); c = np.tile([.86, .86, .84], (len(p), 1)) * (.93 + .09 * r)[:, None]; c = mix(c, [.50, .53, .57], wing * (.92 + .08 * r)); c = mix(c, [.055, .055, .060], wing * step(.60, .70, s)); c = mix(c, [.88, .88, .86], wing * step(.60, .70, s) * np.exp(-((np.mod(s * 9, 1) - .5) / .13) ** 2) * (h > 0) * .9)
    c = mix(c, [.66, .65, .62], e * .35); c = mix(c, [.42, .41, .39], clamp((1 - cav) * .8, 0, .6)); c = mix(c, [.60, .54, .44], step(.50, .80, fbm(p * 30, 3)) * .35); rough = np.full(len(p), .62)
    bk = (sh == 1) | (sh == 2); c = np.where(bk[:, None], V(.78, .56, .12) * (.75 + .4 * noise(p * 200))[:, None], c); red = np.exp(-(length(p - V(0, .2475, -.172)) / .008) ** 2); c = mix(c, [.62, .07, .04], (sh == 2) * red); c = np.where((sh == 3)[:, None], V(.58, .40, .36) * (.8 + .3 * noise(p * 300))[:, None], c); rough = np.where(bk, .35, rough)
    return eyes(p, sh, c * np.where(sh == 4, 1, .45 + .55 * ao)[:, None], rough, [.78, .66, .22], .0019)

LO, HI = (-.075, .060, -.17), (.075, .295, .255)
def make(name, size, body, beak, legs, eye, st=.0030, legs_too=True):
    parts = [(0, body_sdf, LO, HI, st, body), (1, upper_sdf, (-.016, .238, -.210), (.016, .278, -.112), .0011, beak), (2, lower_sdf, (-.014, .234, -.196), (.014, .258, -.110), .0010, beak * 2 // 3)]
    if legs_too: parts.append((3, leg_sdf, (-.062, -.002, -.060), (.062, .095, .046), .0013, legs))
    if eye: parts.append((4, eye_sdf, (-.030, .258, -.128), (.030, .276, -.108), .0012, eye))
    shells = []
    for i, f, lo, hi, stp, target in parts: v, t = mesh_region(f, lo, hi, stp, target); t, n = orient(f, v, t); shells.append((i, f, v, t, n))
    bake(name, shells, size, crow_paint, fine, ao_scale=.75, detail=1.0 if size > 1024 else 2.0 if size > 512 else 4.0, more={name.replace('crow', 'gull'): gull_paint} if size <= 1024 else {})
def hi(): make('crow_hi', 2048, 5200, 420, 1700, 320)
def mid(): make('crow_mid', 1024, 900, 80, 360, 60)
def low(): make('crow_low', 512, 250, 26, 56, 0, .0040)

# ---------------------------------------------------------------- wings open. u: under .5 the body, .5 a leg, .505 to .745 a long feather, .755 to .995 a short one
def blade(g, root, d, up, L, W, n, m, lo=.505, droop=.0, tip=.35, bend=V(0, 0, 0)):
    """One feather, root to tip."""
    d = d / np.linalg.norm(d); a = np.cross(up, d); a /= np.linalg.norm(a); P, U = [], []
    for i in range(n + 1):
        t = i / n; w = W * .5 * min(1, .35 + 3 * t) * (1 - tip * max(0, (t - .55) / .45) ** 1.5) * (.30 if i == n else 1); c = root + d * L * t - up * droop * L * t * t + bend * L * t * t
        P.append([c + a * w * k + up * .10 * w * (1 - k * k) for k in np.linspace(-1, 1, m + 1)]); U.append([(lo + .24 * (k * .5 + .5), .01 + .98 * t) for k in np.linspace(-1, 1, m + 1)])
    g.grid(P, U)
def fly_mesh(name, big):
    g = Geo(); UP = V(0, 1, 0); n = 5 if big else 2; m = 2 if big else 1
    zs = np.array([-.150, -.135, -.115, -.090, -.055, -.015, .035, .080, .120]); R = np.array([.008, .017, .0225, .0235, .034, .043, .040, .028, .012]); Y = np.array([.010, .014, .016, .014, .006, 0, -.002, .002, .006])
    if not big: k = [0, 2, 4, 5, 7, 8]; zs, R, Y = zs[k], R[k], Y[k]
    q = 14 if big else 6; g.grid([[V(r * 1.02 * np.sin(a), y + r * .92 * np.cos(a), z) for a in np.linspace(0, 2 * np.pi, q + 1)] for z, r, y in zip(zs, R, Y)], [[(.49 * j / q, (z + .15) / .27) for j in range(q + 1)] for z in zs], True)
    if big:
        for i, z in enumerate(np.linspace(-.116, .090, 13)):
            r = np.interp(z, zs, R); y = np.interp(z, zs, Y); dr = (np.interp(z + .012, zs, R) - np.interp(z - .012, zs, R)) / .024; N = int(6 + 180 * r); L = np.interp(z, [-.12, -.06, .02, .09], [.017, .030, .044, .052]); W = np.interp(z, [-.12, -.06, .02, .09], [.0125, .020, .028, .026])
            for j in range(N): a = 2 * np.pi * (j + .5 * (i % 2) + .22 * np.sin(i * 7.7 + j * 3.1)) / N; o = V(np.sin(a), np.cos(a) * .92, 0); blade(g, V(0, y, z) + o * r * .985, V(o[0] * dr, o[1] * dr, 1) + o * (.10 + .07 * np.sin(j * 5.3 + i)), o, L * (1 + .16 * np.sin(j * 2.9 + i * 1.7)), W, 2, 2, .755, .10, .55)
    for a, b, r0, r1 in ((V(0, .0105, -.145), V(0, .001, -.200), .0128 if big else .0100, .0016), (V(0, .004, -.142), V(0, -.003, -.188), .0092 if big else .0075, .0014)): g.sweep([a, a * .4 + b * .6 + V(0, .0035, 0), b], [r0, r0 * .72, r1], 8 if big else 3, lambda i, j, L: (.5, .02))
    if big:
        for s in (-1, 1): P = [[V(s * .0205, .0195, -.1235) + .0052 * V(np.sin(t) * np.cos(f), np.cos(t), np.sin(t) * np.sin(f)) for f in np.linspace(0, 2 * np.pi, 9)] for t in np.linspace(0, np.pi, 6)]; g.grid(P, [[(.5, .97)] * 9] * 6)
    for i, a in enumerate(np.linspace(-.42, .42, 9 if big else 3)): blade(g, V(np.sin(a) * .02, .004 + .0012 * (4 - abs(i - 4)), .095), V(np.sin(a), -.02, np.cos(a)), UP, .165 - .10 * a * a, .034 if big else .072, n, m, tip=.3)
    for s in (-1, 1):
        f = lambda *v: V(s * v[0], v[1], v[2]); sh, el, wr, ha = f(.030, .014, -.050), f(.115, .017, .000), f(.225, .020, -.062), f(.305, .015, -.052); up = UP * 1.
        N = 10 if big else 6
        for i in range(N): t = i / (N - 1); a = .16 + 1.32 * t ** 1.08; blade(g, wr + (ha - wr) * t ** .8 - UP * .0012 * i, f(np.sin(a), .0, np.cos(a)), up, np.interp(t, [0, .35, .72, 1], [.165, .205, .222, .165]), .030 if big else .046, n, m, droop=-.02 - .05 * t, tip=.62, bend=f(0, 0, .10 * t))
        N = 11 if big else 4
        for i in range(N): t = i / (N - 1); a = .02 + .16 * t; r = sh + (el - sh) * t * 3 if t < .333 else el + (wr - el) * (t - .333) * 1.5; blade(g, r + UP * .0010 * (N - i), f(np.sin(a), 0, np.cos(a)), up, .150 + .014 * np.sin(t * 3), .036 if big else .100, n if big else 2, m, droop=.05, tip=.35)
        for row, (L, W, y, N) in enumerate(((.082, .034, .007, 15), (.052, .030, .012, 16), (.030, .026, .015, 15)) if big else ((.080, .115, .010, 4),)):
            for i in range(N): t = i / (N - 1); r = sh + (el - sh) * t * 4 if t < .25 else el + (wr - el) * (t - .25) * 2.2222 if t < .7 else wr + (ha - wr) * (t - .7) * 3.333; a = .05 + 1.1 * max(t - .55, 0) ** 1.2 * 2; blade(g, r + UP * (y + .0004 * i), f(np.sin(a), -.06, np.cos(a)), up, L * (1 - .25 * t), W, 2 if big else 1, m, .755, .08, .5)
        g.sweep([sh, el * .5 + sh * .5, el, el * .5 + wr * .5, wr, ha], [.016, .015, .013, .011, .010, .004], 8 if big else 3, lambda i, j, L: (.755 + .24 * j, min(.05 + 3 * L, .5)))
        if big:
            g.sweep([f(.020, -.030, .040), f(.022, -.042, .075), f(.022, -.034, .110)], [.0075, .0042, .0036], 6, lambda i, j, L: (.5, .3))
            for dx in (-.012, 0, .012): g.sweep([f(.022, -.034, .110), f(.022 + dx, -.040, .128), f(.022 + dx * 1.3, -.052, .140)], [.0032, .0026, .0008], 4, lambda i, j, L: (.5, .3))
    g.save(name)
def fly():
    fly_mesh('crow_fly_hi', True); fly_mesh('crow_fly', False); W = 1024; y, x = np.meshgrid((np.arange(W) + .5) / W, (np.arange(W) + .5) / W, indexing='ij'); P = np.stack([x, y, x * 0], -1).reshape(-1, 3)
    H, A = np.zeros((W, W)), np.zeros((W, W, 3)); wob = fbm(P * 14, 3).reshape(W, W); fineN = noise(P * V(500, 60, 1)).reshape(W, W)
    b = x < .497; t, n, fu = rows(y * 24 + .5 * wob, (x / .49 - .5) * .27, 1.0, np.interp(y, [0, .3, .6, 1], [.009, .013, .018, .018]), .5); ed = step(.78, 1, t) + .5 * step(.42, .5, np.abs(fu)); dn = noise(P * V(420, 70, 1)).reshape(W, W); H = np.where(b, t * 2.1 + .22 * dn + 1.1 * (.25 - fu * fu), H); c = np.array([.040, .042, .054]) * (.70 + .6 * n)[..., None] + np.array([.05, .046, .045]) * (ed * .5)[..., None]; A = np.where(b[..., None], c, A)
    for lo, dark in ((.505, 1.), (.755, .92)):
        m = (x >= lo - .005) & (x < lo + .245); u = (x - lo) / .24 - .5; rach = np.exp(-(u / .022) ** 2); w = y * 90 - np.abs(u) * 26 + 1.8 * wob; br = noise(np.stack([w * .9, np.abs(u) * 5 + lo * 9, np.sign(u) * 7], -1).reshape(-1, 3)).reshape(W, W) * 1.2 + noise(np.stack([w * 2.6, np.abs(u) * 9 + lo * 5, np.sign(u) * 5], -1).reshape(-1, 3)).reshape(W, W) * .8 - 1.; split = step(.72, .80, noise(np.stack([y * 26 - np.abs(u) * 7.5, np.sign(u) * 3, u * 0 + lo], -1).reshape(-1, 3)).reshape(W, W)) * step(.18, .42, np.abs(u))
        c = np.array([.036, .044, .072]) * dark * (.85 + .34 * br + .3 * wob)[..., None]; c = c * (1 - .6 * split)[..., None]; c = c + np.array([.070, .062, .058]) * (rach * .9 * (1 - .5 * y) + .55 * step(.86, 1, y) * wob + .35 * step(.40, .5, np.abs(u)))[..., None]; A = np.where(m[..., None], c, A); H = np.where(m, rach * 1.1 + .16 * br - .5 * split + 2.4 * (.25 - u * u), H)
    leg = np.abs(x - .5) < .004; A = np.where(leg[..., None], np.where((y > .94)[..., None], V(.02, .010, .008), V(.075, .070, .068)), A); A = A * (.88 + .24 * fineN)[..., None]
    gy, gx = np.gradient(H); k = 9.; nn = np.stack([-gx * k, gy * k, np.ones_like(H)], -1); nn /= np.linalg.norm(nn, axis=-1, keepdims=True); save_png(f'{sculpt.OUT}/crow_fly_a.png', A); save_png(f'{sculpt.OUT}/crow_fly_n.png', nn * .5 + .5)
# ---------------------------------------------------------------- a sparrow with its wings open. The same sheet layout as the crow, made 1 / .30 too big like the crow, real size in here
SZ = np.array([-.0530, -.0508, -.0465, -.0405, -.0330, -.0260, -.0180, -.0060, .0080, .0200, .0310, .0410, .0500])
SX = np.array([.0015, .0072, .0120, .0146, .0153, .0162, .0192, .0232, .0238, .0205, .0152, .0100, .0066]); SY = np.array([.0015, .0072, .0122, .0146, .0150, .0158, .0186, .0222, .0228, .0190, .0134, .0082, .0040]); SC = np.array([.0050, .0056, .0066, .0070, .0060, .0040, .0016, -.0010, -.0015, .0000, .0016, .0026, .0032])
def small_at(a, z):
    """A place on its body, a round from the top, z from the face to the rump."""
    from scipy.interpolate import PchipInterpolator as C
    return np.stack([C(SZ, SX)(z) * np.sin(a), C(SZ, SC)(z) + C(SZ, SY)(z) * np.cos(a), z], -1)
def small_mesh(name, big):
    K = 1 / .30; g = Geo(); UP = V(0, 1, 0); n = 5 if big else 2; m = 2 if big else 1; ov = lambda z: (z - SZ[0]) / (SZ[-1] - SZ[0])
    zs = np.concatenate([SZ[0] + (SZ[4] - SZ[0]) * np.linspace(0, 1, 12) ** 1.5, np.linspace(SZ[4], SZ[-1], 15)[1:]]) if big else SZ[[0, 2, 4, 6, 8, 10, 12]]; q = 20 if big else 7
    g.grid([[small_at(a, z) * K for a in np.linspace(0, 2 * np.pi, q + 1)] for z in zs], [[(.49 * j / q, ov(z)) for j in range(q + 1)] for z in zs], True)
    for a, b, r0 in ((V(0, .0062, -.0500), V(0, .0030, -.0640), .0042), (V(0, .0036, -.0498), V(0, .0018, -.0612), .0032)): g.sweep([a * K, (a * .45 + b * .55 + V(0, .0009, 0)) * K, b * K], [r0 * K, r0 * .62 * K, .0004 * K], 8 if big else 3, lambda i, j, L: (.5, .02))
    if big:
        for s in (-1, 1):
            c = V(s * .0128, .0098, -.0436); g.grid([[(c + .0026 * V(np.sin(t) * np.cos(f), np.cos(t), np.sin(t) * np.sin(f))) * K for f in np.linspace(0, 2 * np.pi, 9)] for t in np.linspace(0, np.pi, 6)], [[(.5, .97)] * 9] * 6)
            g.sweep([V(s * .0080, -.0205, .0060) * K, V(s * .0085, -.0225, .0180) * K, V(s * .0080, -.0165, .0330) * K], [.0016 * K, .0011 * K, .0010 * K], 5, lambda i, j, L: (.5, .3))
            for dx in (-.0035, 0, .0035): g.sweep([V(s * .0080, -.0165, .0330) * K, V(s * .0080 + dx, -.0162, .0400) * K, V(s * .0080 + dx * 1.2, -.0185, .0440) * K], [.0009 * K, .0008 * K, .0003 * K], 4, lambda i, j, L: (.5, .3))
    for i, a in enumerate(np.linspace(-.24, .24, 8 if big else 3)): blade(g, V(np.sin(a) * .03, .010 + .0012 * (4 - abs(i - 3.5)), .135), V(np.sin(a), -.03, np.cos(a)), UP, .175 + .10 * abs(a), .036 if big else .060, n, m, tip=.15)
    for s in (-1, 1):
        f = lambda *v: V(s * v[0], v[1], v[2]); sh, el, wr, ha = f(.050, .034, -.052), f(.112, .036, -.006), f(.180, .038, -.066), f(.236, .034, -.058); up = UP * 1.
        N = 9 if big else 5
        for i in range(N): t = i / (N - 1); a = .12 + 1.22 * t ** 1.05; blade(g, wr + (ha - wr) * t ** .8 - UP * .0012 * i, f(np.sin(a), 0, np.cos(a)), up, np.interp(t, [0, .35, .72, 1], [.158, .172, .180, .150]), .034 if big else .056, n, m, droop=-.02 - .04 * t, tip=.42, bend=f(0, 0, .08 * t))
        N = 8 if big else 3
        for i in range(N): t = i / (N - 1); a = .02 + .10 * t; r = sh + (el - sh) * t * 3 if t < .333 else el + (wr - el) * (t - .333) * 1.5; blade(g, r + UP * .0010 * (N - i), f(np.sin(a), 0, np.cos(a)), up, .158 + .010 * np.sin(t * 3), .040 if big else .090, n if big else 2, m, droop=.04, tip=.25)
        for row, (L, W, y, N) in enumerate(((.094, .036, .007, 11), (.060, .031, .012, 12), (.034, .028, .015, 11)) if big else ((.086, .110, .010, 3),)):
            for i in range(N): t = i / (N - 1); r = sh + (el - sh) * t * 4 if t < .25 else el + (wr - el) * (t - .25) * 2.2222 if t < .7 else wr + (ha - wr) * (t - .7) * 3.333; a = .05 + 1.0 * max(t - .55, 0) ** 1.2 * 2; blade(g, r + UP * (y + .0004 * i), f(np.sin(a), -.06, np.cos(a)), up, L * (1 - .20 * t), W, 2 if big else 1, m, .755, .08, .3)
        g.sweep([sh, el * .5 + sh * .5, el, el * .5 + wr * .5, wr, ha], [.017, .016, .014, .012, .010, .004], 8 if big else 3, lambda i, j, L: (.755 + .24 * j, min(.05 + 3 * L, .5)))
    g.save(name)
def small():
    """A house sparrow in the air, so that it is the same bird as the one that sits."""
    small_mesh('sparrow_fly_hi', True); small_mesh('sparrow_fly', False); W = 1024; y, x = np.meshgrid((np.arange(W) + .5) / W, (np.arange(W) + .5) / W, indexing='ij'); P2 = np.stack([x, y, x * 0], -1).reshape(-1, 3); A = np.zeros((W, W, 3)); H = np.zeros((W, W)); wob = fbm(P2 * 14, 3).reshape(W, W)
    # the body: every spot of the sheet is a spot on the bird
    b = x < .4975; a = x[b] / .49 * 2 * np.pi; z = SZ[0] + y[b] * (SZ[-1] - SZ[0]); p = small_at(a, z); q = side(p); up = np.cos(a); t, r, fu = rows(z / .0042 + .5 * wob[b], ((a + np.pi) % (2 * np.pi) - np.pi) * np.interp(z, [-.05, 0, .05], [.012, .023, .010]), 1.0, np.interp(z, [-.05, -.02, .02], [.0024, .0040, .0050]), .5)
    k = z - .35 * p[:, 1]; low = step(.30, -.35, up); back = step(.10, .45, up) * step(-.026, -.014, z); streak = step(.30, .08, np.abs(fu)) * back; c = np.tile([.300, .205, .120], (len(p), 1)) * (.80 + .40 * r)[:, None]; c = mix(c, [.085, .058, .040], streak * (.40 + .5 * r)); c = mix(c, [.46, .42, .36], low); c = mix(c, [.33, .29, .235], step(.018, .034, z) * step(.2, .6, up) * .8)
    hd = step(-.0225, -.0300, z); c = mix(c, [.50, .47, .42], hd); c = mix(c, [.255, .220, .185], step(.62, .80, up) * hd); c = mix(c, [.270, .115, .050], hd * np.exp(-(length((q - V(.0125, .0115, -.0300)) * V(.6, 1.2, .8)) / .0066) ** 2)); c = mix(c, [.270, .115, .050], step(-.030, -.024, z) * step(-.016, -.022, z) * step(.35, .7, up) * .7)
    d = length((p - V(0, -.006, -.0415)) * V(1.05, .9, .75)); c = mix(c, [.045, .036, .032], step(.0128, .0092, d + .0014 * (noise(p * 500) - .5)) * step(.05, -.3, up)); c = mix(c, [.045, .036, .032], np.exp(-(length((q - V(.0118, .0085, -.0478)) * V(.7, 1.2, .8)) / .0040) ** 2) * .95); ed = step(.80, 1, t) + .5 * step(.42, .5, np.abs(fu)); c = c * (.62 + .38 * (up * .5 + .5))[:, None] * (1 - .16 * ed)[:, None]
    A[b] = c; H[b] = t * 1.5 + 1.0 * (.25 - fu * fu); A2 = A.copy()
    c = np.tile([.270, .215, .145], (len(p), 1)) * (.85 + .30 * r)[:, None]; c = mix(c, [.66, .62, .55], low); d = length((p - V(0, -.004, -.0430)) * V(1.0, .92, .92)); c = mix(c, [.42, .43, .44], np.exp(-((d - .0262) / .0028) ** 2) * .7 * step(.62, .30, up)); c = mix(c, [.68, .235, .055], step(.0258, .0222, d + .003 * (noise(p * 400) - .5)) * step(.60, .30, up)); A2[b] = c * (.62 + .38 * (up * .5 + .5))[:, None] * (1 - .16 * ed)[:, None]         # a robin
    # the feathers of the wings and the tail
    for lo in (.505, .755):
        m = (x >= lo - .005) & (x < lo + .245); u = (x - lo) / .24 - .5; rach = np.exp(-(u / .024) ** 2); w = y * 80 - np.abs(u) * 24 + 1.8 * wob; br = noise(np.stack([w * .9, np.abs(u) * 5 + lo * 9, np.sign(u) * 7], -1).reshape(-1, 3)).reshape(W, W) * 1.2 + noise(np.stack([w * 2.6, np.abs(u) * 9 + lo * 5, np.sign(u) * 5], -1).reshape(-1, 3)).reshape(W, W) * .8 - 1.
        rim = step(.30, .46, np.abs(u) + .05 * wob); tipp = step(.86, .97, y); f = np.array([.125, .088, .060]) if lo < .7 else np.array([.115, .072, .044]); c = f * (.95 + .26 * br + .25 * wob)[..., None]; e = np.array([.400, .275, .165]) if lo < .7 else np.array([.440, .245, .115]); w1 = (rim * (.75 if lo < .7 else .95))[..., None]; c = c * (1 - w1) + e * w1; w2 = (tipp * (.35 if lo < .7 else .80))[..., None]; c = c * (1 - w2) + np.array([.62, .55, .44]) * w2; c = c * (1 - .35 * rach)[..., None]
        A = np.where(m[..., None], c, A); H = np.where(m, rach * 1.1 + .16 * br + 2.4 * (.25 - u * u), H); c = np.array([.195, .150, .098]) * (.95 + .22 * br + .25 * wob)[..., None]; c = c * (1 - w1 * .7) + np.array([.300, .235, .150]) * w1 * .7; A2 = np.where(m[..., None], c * (1 - .35 * rach)[..., None], A2)
    leg = np.abs(x - .5) < .004; A = np.where(leg[..., None], np.where((y > .94)[..., None], V(.012, .009, .008), np.where((y > .15)[..., None], V(.36, .22, .16), V(.15, .125, .105))), A); A2 = np.where(leg[..., None], A, A2); save_png(f'{sculpt.OUT}/robin_fly_a.png', A2)
    gy, gx = np.gradient(H); k = 8.; nn = np.stack([-gx * k, gy * k, np.ones_like(H)], -1); nn /= np.linalg.norm(nn, axis=-1, keepdims=True); save_png(f'{sculpt.OUT}/sparrow_fly_a.png', A); save_png(f'{sculpt.OUT}/sparrow_fly_n.png', nn * .5 + .5)
def far():
    """The crowd: a crow in ninety triangles, coloured from the same sheet as the ones in the air."""
    g = Geo(); C = [(V(0, .275, -.108), .012), (V(0, .262, -.095), .0255), (V(0, .215, -.066), .037), (V(0, .172, -.030), .054), (V(0, .146, .060), .043), (V(0, .112, .165), .024), (V(0, .088, .238), .020)]; F = [V(0, .8, -.6), V(0, .3, -1), V(0, .85, -.5), V(0, .5, -.86), V(0, .22, -1), V(0, .4, -1), V(0, .4, -1)]
    P = [[c + r * (V(np.sin(a), 0, 0) + np.cos(a) * V(0, -f[2], f[1]) / np.hypot(f[1], f[2])) * (V(1, .35, 1) if i > 4 else 1) for a in np.linspace(0, 2 * np.pi, 6)] for i, ((c, r), f) in enumerate(zip(C, F))]; g.grid(P, [[(.49 * j / 5, (.02, .1, .25, .4, .7, .9, 1)[i]) for j in range(6)] for i in range(7)], True)
    a, b, c, t = V(.012, .259, -.120), V(-.012, .259, -.120), V(0, .275, -.118), V(0, .247, -.200); k = (.5, .02); g.tri(c, b, t, k); g.tri(a, c, t, k); g.tri(b, a, t, k)
    for s in (-1, 1): h = V(s * .031, .115, .008); g.tri(h + V(-.007, 0, -.004), h + V(.007, 0, .004), V(s * .035, 0, -.004), k); g.tri(h + V(.007, 0, .004), h + V(-.007, 0, -.004), V(s * .035, 0, -.004), k); g.tri(V(s * .035 - .014, .003, -.036), V(s * .035 + .014, .003, -.036), V(s * .035, .003, .018), k)
    g.save('crow_far')
def plume(): g = Geo(); blade(g, V(0, 0, -.08), V(0, 0, 1), V(0, 1, 0), .17, .030, 6, 2, tip=.55, bend=V(.12, .05, 0)); g.save('plume')

if __name__ == '__main__':
    for k in sys.argv[1:] or ['hi', 'mid', 'low', 'far', 'fly', 'plume']: globals()[k]()
