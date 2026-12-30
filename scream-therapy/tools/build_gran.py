#!/usr/bin/env python3
"""The grandmother in "No Strings Attached": python3 tools/build_gran.py [head body skirt lap]
White hair in a knot on top, spectacles low on her nose, a blue dress with a small print, and the shawl that somebody else will be wearing later on.
body and skirt share one set of bones, with the same names as those of the man in "Snuffed Out" (episodes/meet_your_match/him.gd moves her too).
lap is her skirt when she sits, with her apron on: the origin is between her hips. She faces +z and stands on her origin."""
import sys
import numpy as np
from sculpt import *
from build_people import face_sdf, teeth_sdf, skin_fine, skin_paint, mix, step, bump, abx, line, MOUTH, E
from build_clinic_people import BIG, shells, ear, dome, strands
from build_swamp_people import slit
from build_dark_people import seg

# ---------------------------------------------------------------- her head
# Nobody else in the game has this one: it is round and soft where the others are bone. The eyes are where core/figure.gd puts them, only smaller.
EYE_ = .0158 * .84
def lipline(x): return MOUTH + 5.5 * np.minimum(x * x, .0005)
def mouth(p): return np.maximum(np.maximum(np.abs(p[..., 1] - lipline(p[..., 0])) - .0011, np.abs(p[..., 0]) - .0178), .070 - p[..., 2])
def gran_sdf(p):
    p = p + np.stack([.0007 * np.sin(p[..., 1] * 31 + 1), .006 * p[..., 0], 0 * p[..., 0]], -1); q = abx(p); y, z = p[..., 1], p[..., 2]; e = V(*E)
    d = ellipsoid(p, (0, .043, -.018), (.0760, .0860, .0960)); d = smin(d, ellipsoid(p, (0, -.0300, .0180), (.0700, .0700, .0680)), .030); d = smin(d, ellipsoid(q, (.0400, -.0370, .0560), (.0270, .0255, .0275)), .020)                                        # apple cheeks
    d = smin(d, ellipsoid(q, (.0440, -.0720, .0330), (.0230, .0240, .0290)), .022); d = smin(d, ellipsoid(p, (0, -.0560, .0740), (.0220, .0230, .0150)), .016); d = smin(d, ellipsoid(p, (0, -.0920, .0700), (.0165, .0130, .0140)), .014); d = smin(d, ellipsoid(p, (0, -.1080, .0330), (.0420, .0210, .0410)), .020)          # and a second chin under the first
    d = smin(d, capsule(p, (0, -.070, -.022), (0, -.200, -.030), .0470, .0530), .030); d = smin(d, capsule(q, (.0140, .0320, .0800), (.0500, .0300, .0590), .0045, .0040), .018)
    d = smax(d, -ellipsoid(q, (e[0], e[1], .0940), (.0190, .0110, .0150)), .012); d = smin(d, ellipsoid(q, (e[0], e[1] - .0165, .0760), (.0135, .0050, .0065)), .008); d = smax(d, -sphere(q, E, EYE_ + .0012), .0024)
    n = smin(capsule(p, (0, .0180, .0830), (0, -.0120, .0930), .0062, .0080), ellipsoid(p, (0, -.0245, .0985), (.0118, .0100, .0098)), .009); n = smin(n, ellipsoid(q, (.0108, -.0270, .0905), (.0066, .0062, .0088)), .006); d = smin(d, n, .012); d = smax(d, -ellipsoid(q, (.0056, -.0338, .0935), (.0030, .0040, .0048)), .002)
    up = ellipsoid(q, (.0062, lipline(.0062) + .0040, .0875), (.0125, .0042, .0062)); low = ellipsoid(p, (0, MOUTH - .0052, .0868), (.0135, .0050, .0070)); d = smin(smin(d, up, .005), low, .005); d = smax(d, -ellipsoid(p, (0, MOUTH, .0660), (.0195, .0120, .0200)), .002); d = smax(d, -mouth(p), .0010)
    d = d + .0016 * bump(line(q, (.0150, -.0310, .0930), (.0275, -.0540, .0830)), .0026) + .0005 * bump(line(q, (.0275, -.0540, .0830), (.0270, -.0700, .0760)), .0028) + .0006 * bump(length((q - V(.0215, lipline(.0215), .078)) * V(1, .6, 1)), .0030)
    for k in (1.0, .2, -.6): d = d + .0010 * bump(line(q, (.0500, e[1] - .001 + .003 * k, .0620), (.0650, e[1] + .0150 * k, .0480)), .0011)
    for r, a in ((.0195, .0012), (.0240, .0009)): d = d + a * bump(np.abs(length((q - e) / V(1.12, 1, 1)) - r), .0014) * step(e[1] - .002, e[1] - .010, y) * (z > .055)
    for i, h in enumerate((.0460, .0530)): d = d + .0006 * bump(y - h - .0016 * np.cos(p[..., 0] * 60 + i * .7), .0014) * step(.040, .020, q[..., 0]) * (z > .04)
    d = smin(d, dome(p), .012); return smin(d, ear(q), .005)
KNOT = V(0, .1400, -.0400); CROWN = V(0, .0560, -.0260)
def combed(p):
    """Every hair starts at the edge of her face or the nape of her neck and is drawn up into the knot on top."""
    w = (KNOT - CROWN) / length(KNOT - CROWN); a = V(1, 0, 0); b = np.cross(w, a); r = p - CROWN; u, v, z = r @ a, r @ b, r @ w; return np.arctan2(u, v), np.arctan2(np.hypot(u, v), z)
def hairs_(p, k, l): a, t = combed(p); return noise(np.stack([np.sin(a) * k, np.cos(a) * k, t * l], -1))
def gran_hair(p):
    q = abx(p); y, z = p[..., 1], p[..., 2]; a, t = combed(p); d = ellipsoid(p, (0, .0520, -.0250), (.0940, .0900, .1130)); d = d - .0042 * np.sin(a * 6 + 2.2 * np.sin(t * 2.4) + .8) * step(.25, .8, t) - (hairs_(p, 8, 1.6) - .5) * .0050 - (hairs_(p, 24, 2.6) - .5) * .0030
    line_ = np.interp(y, (-.045, -.015, .008, .022, .034, .044, .056), (-.040, -.022, .012, .036, .058, .080, .120)); line_ = np.where(y > .020, np.interp(y - .0160 * np.exp(-(q[..., 0] / .034) ** 2), (.020, .022, .034, .044, .056), (.033, .036, .058, .080, .120)), line_); d = d + .0036 * bump(p[..., 0] - .004, .0028) * step(-.02, .03, z); d = smax(d, z - line_, .014); d = smax(d, -.054 + .30 * np.maximum(z + .06, 0) - y, .012); d = smax(d, -ear(q * V(1.02, 1, 1)) + .0010, .003)
    r = p - KNOT; rad = np.hypot(r[..., 0], r[..., 2]); an = np.arctan2(r[..., 2], r[..., 0]); b = ellipsoid(p, tuple(KNOT), (.0400, .0310, .0400)) - .0020 * np.sin(an * 1 + rad * 260 - r[..., 1] * 90) - .0010 * np.sin(an * 2 + rad * 900 + 3 * noise(p * 50)); return smin(d, b, .010)
def pins(p): return np.minimum(capsule(p, KNOT + V(-.056, .016, .010), KNOT + V(.050, -.004, .000), .0014), np.minimum(sphere(p, KNOT + V(-.057, .0165, .010), .0042), capsule(p, KNOT + V(-.018, .010, .050), KNOT + V(.020, .004, -.046), .0014)))
def specs_sdf(p):
    """Low on her nose, so that she can look at you over them."""
    q = abx(p); u = rot(q - V(.0335, -.0065, .0985), (0, 0, 0), 'y', -.20); u = rot(u, (0, 0, 0), 'x', .10); r = np.hypot(u[..., 0] * 1.12, u[..., 1] * .92); rim = np.hypot(r - .0225, u[..., 2]) - .00155; br = np.minimum(capsule(q, (.0140, -.0010, .1010), (.0060, .0040, .1045), .0014, .0014), capsule(q, (.0060, .0040, .1045), (0, .0048, .1052), .0014, .0014)); t = np.minimum(capsule(q, (.0525, .0000, .0930), (.0700, .0060, .0500), .0015, .0014), capsule(q, (.0700, .0060, .0500), (.0850, .0130, -.0060), .0014, .0013)); return np.minimum(np.minimum(rim, br), t)
def pearls(p): q = abx(p); return ellipsoid(q, (.0835, -.0400, -.0080), (.0048, .0062, .0056))
def plate(p):
    """Her teeth. They are better than anybody's at her age, and come out at night."""
    x, y, z = p[..., 0], p[..., 1], p[..., 2] - .0600; a = np.arctan2(x, z); r = np.hypot(x, z); g = .0007 * np.abs(np.sin(a * 12.5)) ** .5; up = smax(np.abs(r - .0215) - .0016 - g, np.abs(y + .0630) - .0048, .0016); low = smax(np.abs(r - .0200) - .0015 - g, np.abs(y + .0745) - .0042, .0016); return smax(np.minimum(up, low), .064 - p[..., 2], .001)
def head():
    sh = shells(((0, gran_sdf, (-.105, -.205, -.13), (.105, .140, .118), .0015, 9000, (gran_hair, .009)), (1, plate, (-.026, -.082, .060), (.026, -.054, .086), .0008, 900, None), (2, lambda p: np.minimum(gran_hair(p), pins(p)), (-.112, -.080, -.150), (.112, .186, .112), .0019, 7000, (gran_sdf, .006)), (3, lambda p: np.minimum(specs_sdf(p), pearls(p)), (-.092, -.050, -.018), (.092, .026, .108), .00080, 3000, None)))
    def fine(p, k):
        q = p / BIG
        if k == 0: return skin_fine(q) * .55
        if k == 2: return ((hairs_(q, 70, 3.) - .5) + .7 * (hairs_(q, 170, 6.) - .5)) * .0011
        return 0 * q[..., 0]
    def paint(p, n, ao, cav, s):
        P = p / BIG; c = np.zeros((len(p), 3)); r = np.full(len(p), .8); k = s == 0; q = P[k]; u = abx(q); near = lambda x, t, w=(1, 1, 1): np.exp(-(length((u - V(*x)) * V(*w)) / t) ** 2); y = q[:, 1]
        a = np.tile([.890, .715, .625], (len(q), 1)) * (.95 + .10 * fbm(q * 90, 3))[:, None]; a = mix(a, [.86, .50, .45], clamp(near((.0430, -.0330, .0760), .021) * .85 + near((0, -.0250, .1060), .012) * .55 + near((0, -.0920, .084), .014) * .30 + near((.082, .000, -.012), .026) * .45, 0, 1) * (.75 + .5 * fbm(q * 60, 3))); a = mix(a, [.70, .30, .30], np.clip(1 - np.abs(noise(q * 260) - .5) / .030, 0, 1) * near((.0430, -.0330, .0760), .018) * .35)
        a = mix(a, [.62, .44, .46], near(E, .0215, (1, 1, .7)) * .42); a = mix(a, [.62, .28, .26], bump(length(u - E) - EYE_ - .001, .0022) * .6); a = mix(a, [.60, .43, .32], clamp((noise(q * 200 + 6) - .83) * 9, 0, 1) * .30); l = np.abs(y - lipline(q[:, 0]) + .0008); lip = step(.0088, .0062, l + 9 * q[:, 0] ** 2) * step(.0190, .0165, u[:, 0]) * step(.074, .080, q[:, 2]); a = mix(a, np.array([.70, .285, .285]) * (.85 + .3 * noise(q * V(900, 200, 300)))[:, None], lip * .80); a = mix(a, [.20, .05, .05], step(.0012, -.0006, mouth(q)) * .9 + step(.082, .078, q[:, 2]) * step(.0085, .0060, np.abs(y - MOUTH)) * step(.020, .017, u[:, 0]) * (q[:, 2] > .05) * .9)
        br = np.minimum(line(u, (.0180, .0290, .0900), (.0350, .0350, .0850)), line(u, (.0350, .0350, .0850), (.0520, .0270, .0700))); a = mix(a, [.80, .78, .74], step(.0050, .0018, br) * (.35 + .65 * step(.35, .6, noise(rot(q, (0, 0, 0), 'z', .5) * V(700, 1900, 700))))); a = mix(a, [.80, .78, .75], step(.0050, -.0010, gran_hair(q)) * .85); c[k] = a * (.42 + .58 * ao[k])[:, None] * clamp(.60 + .42 * cav[k], .5, 1.08)[:, None]; r[k] = np.clip(.55 + .12 * (fbm(q * 140, 3) - .45) - .14 * lip, .2, 1)
        k = s == 1; c[k] = V(.86, .82, .72) * (.55 + .45 * ao[k])[:, None] * clamp(cav[k], .5, 1)[:, None]; r[k] = .2
        k = s == 2; q = P[k]; one = hairs_(q, 70, 3.); h = np.tile([.830, .820, .795], (len(q), 1)) * (.74 + .42 * one)[:, None]; h = mix(h, [.56, .55, .545], step(.56, .78, hairs_(q, 22, 2.)) * .40); h = h * (.36 + .64 * ao[k])[:, None] * clamp(.45 + .60 * cav[k], .4, 1.12)[:, None]; pin = pins(q) < .0008; c[k] = np.where(pin[:, None], V(.13, .055, .030), h); r[k] = np.where(pin, .3, .62)
        k = s == 3; q = P[k]; pe = (np.abs(q[:, 0]) > .077) & (q[:, 1] < -.030); c[k] = np.where(pe[:, None], V(.86, .82, .76), V(.62, .44, .17)); r[k] = np.where(pe, .18, .22); return c, r, np.zeros(len(p))
    bake('gran_head', sh, 1024, paint, fine, ao_scale=.8, detail=.9, room={0: 1.35, 1: .7, 2: .95, 3: .6})

# ---------------------------------------------------------------- her clothes
def _open(sx): S_ = V(.172 * sx, 1.395, -.012); E_ = S_ + .281 * V(sx * np.sin(.70), -np.cos(.70), -.03); W_ = E_ + .237 * V(sx * np.sin(.62), -np.cos(.62), .10); return S_, E_, W_
ARMS = [_open(1), _open(-1)]
BONES = [dict(n='hips', p=-1, a=(0, .80, -.010)), dict(n='spine', p=0, a=(0, .96, -.010)), dict(n='chest', p=1, a=(0, 1.14, -.012))]
for _k, _i in (('l', 0), ('r', 1)): _j = len(BONES); _q = [tuple(x) for x in ARMS[_i]]; BONES += [dict(n='arm_' + _k, p=2, a=_q[0]), dict(n='fore_' + _k, p=_j, a=_q[1]), dict(n='cuff_' + _k, p=_j + 1, a=_q[1])]
for _k, _sx in (('l', 1), ('r', -1)): _j = len(BONES); BONES += [dict(n='leg_' + _k, p=0, a=(.088 * _sx, .84, -.010)), dict(n='shin_' + _k, p=_j, a=(.090 * _sx, .48, -.010)), dict(n='foot_' + _k, p=_j + 1, a=(.092 * _sx, .09, -.018))]
PROF = ((.84, .92, 1.00, 1.10, 1.20, 1.28, 1.36, 1.42, 1.465, 1.500, 1.54), (.222, .204, .196, .198, .200, .196, .180, .152, .108, .072, .062), (.182, .172, .168, .174, .186, .184, .160, .126, .096, .072, .062))
def trunk(p): y, z = p[..., 1], p[..., 2]; A, B = np.interp(y, PROF[0], PROF[1]), np.interp(y, PROF[0], PROF[2]) * (.86 + .14 * step(-.02, .06, z)); return (np.sqrt((p[..., 0] / A) ** 2 + ((z + .010) / B) ** 2) - 1) * np.minimum(A, B) * .92
def sleeves(p, fold=1.):
    d = np.full(p.shape[:-1], 9.)
    for S_, E_, W_ in ARMS:
        e1, h1, L1, u1 = seg(p, S_, E_); e2, h2, L2, u2 = seg(p, E_, W_); r1, r2 = .072 - .010 * h1 / L1, .062 - .022 * h2 / L2; m = smin(length(e1) - r1, length(e2) - r2, .022); hb = h1 + h2; el = bump(length(p - E_), .10); m = m + fold * (.0065 * el * np.sin(hb * 95 + 4 * noise(p * 12)) + .0035 * np.sin(hb * 60 + 5 * noise(p * 9 + 3)) * (1 - el) + (fbm(p * 12, 3) - .45) * .008); t = (p - W_) @ u2; cu = -t - .040
        m = m - .0040 * step(.004, -.004, cu); m = smax(m, t - .004, .005); m = smax(m, -np.maximum(length(p - W_ - t[..., None] * u2) - .034, -.075 - t), .004); d = np.minimum(d, m)
    return d
def bodice(p):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]; th = np.arctan2(x, z + .01); d = trunk(p) + .0040 * np.sin(th * 7 + (y - 1.0) * 26 + 5 * noise(p * 6)) * bump(y - 1.02, .10) + (fbm(p * 10, 3) - .45) * .008; d = d - .010 * step(.020, .015, np.abs(y - .925)); d = smin(d, sleeves(p), .024); d = smax(d, .860 - y, .006); d = smax(d, y - 1.530, .006); return d - .0026 * step(.014, .010, np.abs(x)) * (z > .03) * (y > .95)
def shawl(p):
    """Crocheted wool, the point of it down her back, crossed over in front."""
    x, y, z = p[..., 0], p[..., 1], p[..., 2]; ax = np.abs(x); b = smin(trunk(p), sleeves(p, 0.), .07) - .025; b = b + .0075 * np.sin(x * 34 + 26 * y + 5 * noise(p * 6)) + .0050 * np.sin(y * 70 - 18 * ax + 4 * noise(p * 7 + 2)); front = step(-.02, .05, z); low = (1.030 + 1.02 * ax) * (1 - front) + front * (1.085 + .50 * np.abs(x - .020)); low = low + .006 * np.sin(x * 95)
    v = np.where(ax < .15, y - 1.285 - 1.25 * ax, -1.) * front - (1 - front); d = smax(np.abs(b) - .0055, np.maximum(low - y, np.maximum(.094 - np.hypot(x, z + .005), v)), .004); return smax(d, ax - .345, .006)
def fringe(p):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]; ax = np.abs(x); b = smin(trunk(p), sleeves(p, 0.), .07) - .025; front = step(-.02, .05, z); low = (1.030 + 1.02 * ax) * (1 - front) + front * (1.085 + .50 * np.abs(x - .020)); s = np.sin(np.arctan2(x, z + .01) * 60 * 1.0); return smax(smax(np.abs(b + .003 * np.sin(x * 60)) - .0040 - .0025 * s, np.abs(y - low + .026) - .036 - .005 * s, .003), ax - .335, .004)
def collar(p): r = np.hypot(p[..., 0], (p[..., 2] + .004) * 1.05); a = np.arctan2(p[..., 0], p[..., 2]); y = p[..., 1]; c = smax(np.abs(r - .0690 - .22 * np.maximum(1.545 - y, 0) - .0020 * np.sin(a * 26)) - .0045, np.abs(y - 1.518) - .026 - .004 * np.cos(a * 26), .003); return np.minimum(c, ellipsoid(p, (0, 1.482, .0940), (.0170, .0210, .0090)))
def _cut(k, f, lo, hi, st, n, *hide):
    v, t = mesh_region(f, lo, hi, st, n)
    for h, by in hide: t = t[~(chunked(h, v) < -by)[t].all(1)]; u, i = np.unique(t, return_inverse=True); v, t = v[u], i.reshape(-1, 3)
    t, nn = orient(f, v, t); return k, f, v, t, nn
def rig(p, bones, sid, low=False):
    y = p[:, 1]; w = np.zeros((len(p), len(bones))); w[:, 2] = step(.95, 1.17, y); w[:, 0] = step(.99, .80, y); w[:, 1] = 1 - w[:, 2] - w[:, 0] * (1 - w[:, 2]); w[:, 0] *= 1 - w[:, 2]
    if not low:
        for i, (S_, E_, W_) in enumerate(ARMS):
            e1, h1, L1, u1 = seg(p, S_, E_); e2, h2, L2, u2 = seg(p, E_, W_); t = (p - S_) @ u1; e = np.minimum(length(e1), length(e2)); wide = np.where((sid == 1) | (sid == 3), .045, 0.); a = step(-.03, .12, t) * step(.130 + wide, .078 + wide, e); a[t > .20] = step(.150 + wide[t > .20], .090 + wide[t > .20], e[t > .20]); a *= sid != 2
            m = (u1 + u2) / np.linalg.norm(u1 + u2); f = step(-.045, .045, (p - E_) @ m); c = step(.20, .85, (p - E_) @ u2 / L2); w *= (1 - a)[:, None]; b = 3 + 3 * i; w[:, b] = a * (1 - f); w[:, b + 1] = a * f * (1 - c); w[:, b + 2] = a * f * c
    else:
        shoe = sid == 1; own = np.where(shoe, 1., .80 * step(.88, .60, y)); w[:, 1:3] = 0; w[:, 0] = 1 - own; side = np.where(shoe, p[:, 0] > 0, step(-.075, .075, p[:, 0])); knee = np.where(shoe, 1., step(.56, .40, y) * .55); ankle = step(.150, .090, y) * shoe
        for i, k in ((0, side), (1, 1 - side)): b = 9 + 3 * i; w[:, b] = own * k * (1 - knee); w[:, b + 1] = own * k * knee * (1 - ankle); w[:, b + 2] = own * k * knee * ankle
    ix = np.argsort(-w, 1)[:, :4]; q = np.take_along_axis(w, ix, 1); return ix, q / np.maximum(q.sum(1, keepdims=True), 1e-9)

def sprigs(P, k=.024):
    """A small print: a sprig in every little box of space, wherever the cloth goes through it."""
    g = np.floor(P / k); h = np.stack([noise(g * V(3.7, 5.1, 7.3) + o) for o in (0., 9., 21.)], -1); u = P / k - g - .5 - .9 * (h - .5); on = h[:, 1] > .36; return step(.23, .18, length(u)) * on, step(.12, .08, length(u - V(.0, .10, 0))) * on
def dress(P, ao, cav): a = np.outer(.66 + .50 * fbm(P * 26, 4) + .25 * noise(P * 700), V(.185, .215, .300)); f, g = sprigs(P); a = mix(a, [.70, .64, .55], f * .8); a = mix(a, [.62, .22, .22], g * .85); return a * (.16 + .84 * ao)[:, None] * clamp(.45 + .6 * cav, .3, 1.1)[:, None], np.full(len(P), .9)
def wool(P, ao, cav): a = np.outer(.60 + .45 * fbm(P * 40, 3) + .40 * noise(P * 420), V(.400, .330, .385)); return mix(a, [.60, .54, .58], step(.60, .75, noise(P * 900)) * .4) * (.16 + .84 * ao)[:, None] * clamp(.35 + .75 * cav, .3, 1.2)[:, None], np.full(len(P), .98)
def stitch(p): u, v = p[..., 0] * 1.0 + p[..., 2] * .6, p[..., 1]; return np.sin((u + v) * 420) * np.sin((u - v) * 420)
def body():
    sh = [_cut(0, bodice, (-.60, .85, -.25), (.60, 1.54, .25), .0048, 6500), _cut(1, shawl, (-.42, .98, -.27), (.42, 1.56, .29), .0050, 5200, (bodice, .004)), _cut(2, collar, (-.10, 1.40, -.10), (.10, 1.57, .12), .0030, 1500, (bodice, .006)), _cut(3, fringe, (-.38, .97, -.27), (.38, 1.42, .29), .0050, 2200, (bodice, .004))]
    def fine(p, k): return (stitch(p) * .0011 + (noise(p * 500) - .5) * .0010) if k in (1, 3) else (noise(p * 620) - .5) * .0004 + (fbm(p * 44, 3) - .5) * .0016
    def paint(p, n, ao, cav, s):
        c = np.zeros((len(p), 3)); r = np.full(len(p), .9); k = s == 0; c[k], r[k] = dress(p[k], ao[k], cav[k])
        for i in (1, 3): k = s == i; c[k], r[k] = wool(p[k], ao[k], cav[k])
        k = s == 2; P = p[k]; br = ellipsoid(P, (0, 1.482, .0940), (.0170, .0210, .0090)) < .0012; inn = np.hypot(P[:, 0] / .0125, (P[:, 1] - 1.482) / .0165) < 1; a = np.outer(.80 + .25 * noise(P * V(300, 300, 300)), V(.74, .69, .58)); a = np.where(br[:, None], np.where(inn[:, None], V(.60, .22, .16), V(.52, .38, .15)), a); fc = np.hypot((P[:, 0] + .001) / .0055, (P[:, 1] - 1.485) / .0080) < 1; a = np.where((br & fc)[:, None], V(.88, .84, .76), a); c[k] = a * (.25 + .75 * ao[k])[:, None]; r[k] = np.where(br, .22, .92); return np.clip(c * 1.25, 0, .95), r, np.zeros(len(p))
    bake('gran_body', sh, 1024, paint, fine, ao_scale=1.6, detail=1.0, bones=BONES, weights=rig)

def skirt_sdf(p):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]; a = np.arctan2(x, z + .01); t = clamp((.94 - y) / .74, 0, 1); A = np.interp(y, (.20, .50, .78, .90, .94), (.312, .285, .240, .216, .206)); B = A * np.interp(y, (.20, .94), (.90, .86)); w = np.sin(a * 11 + 1.5 * np.sin(a * 3 + 1) + 3 * y); d = (np.sqrt((x / A) ** 2 + ((z + .010) / B) ** 2) - 1) * np.minimum(A, B) * .85 - .016 * t ** .8 * w + (fbm(p * 7, 3) - .45) * .012; o = smax(smax(d, y - .945, .006), .190 + .006 * np.sin(a * 4) - y, .005); return smax(o, np.where(y < .60, -d - .010, -1.), .003)
def shoes_sdf(p): q = abx(p) - V(.092, 0, -.016); leg = capsule(q, (0, .46, .0), (0, .13, .004), .050, .034); f = smin(ellipsoid(q, (.002, .040, .092), (.0400, .0330, .0880)), ellipsoid(q, (0, .056, .012), (.0350, .0460, .0560)), .024); f = smin(f, leg, .016); return np.minimum(smax(f, .010 - q[..., 1], .003), smax(np.maximum(np.abs(q[..., 0]) - .026, np.abs(q[..., 2] + .022) - .026), np.abs(q[..., 1] - .020) - .020, .003))
def shoes_paint(P, ao): a = np.outer(.75 + .5 * fbm(P * 40, 3), V(.040, .030, .030)); st = P[:, 1] > .082; a = np.where(st[:, None], np.outer(.8 + .3 * noise(P * V(700, 90, 700)), V(.23, .17, .15)), a); return a * (.2 + .8 * ao)[:, None], np.where(st, .8, .35)
def skirt():
    sh = [_cut(0, skirt_sdf, (-.38, .17, -.36), (.38, .96, .36), .0060, 5200), _cut(1, shoes_sdf, (-.15, -.002, -.09), (.15, .36, .19), .0040, 1500)]
    def paint(p, n, ao, cav, s): c = np.zeros((len(p), 3)); r = np.zeros(len(p)); k = s == 0; c[k], r[k] = dress(p[k], ao[k], cav[k]); k = s == 1; c[k], r[k] = shoes_paint(p[k], ao[k]); return np.clip(c * 1.25, 0, .95), r, np.zeros(len(p))
    bake('gran_skirt', sh, 1024, paint, lambda p, k: (noise(p * 620) - .5) * .0004 + (fbm(p * 44, 3) - .5) * .0016, ao_scale=1.6, bones=BONES, weights=lambda p, b, s: rig(p, b, s, True))

# ---- sitting down: her hips are the origin, the seat is .10 under it, and the floor .52
def lap_sdf(p):
    q = abx(p); x, y, z = p[..., 0], p[..., 1], p[..., 2]; d = capsule(q, (.080, .0, -.02), (.118, .012, .400), .112, .088); d = smin(d, ellipsoid(p, (0, .02, -.04), (.205, .125, .160)), .05); low = capsule(q, (.120, .0, .410), (.112, -.300, .440), .086, .105); d = smin(d, low, .03); web = smax(smax(np.abs(x) - .13, np.abs(y + .012 + .16 * bump(x, .07) * step(-.05, .25, z) * .45) - .045, .02), np.maximum(-.06 - z, z - .455), .02); d = smin(d, web, .05); fr = smax(smax(np.abs(x) - .15, np.abs(z - .455 + .035 * bump(x, .06)) - .030, .02), np.maximum(y - .02, -.330 - y), .02); d = smin(d, fr, .04)
    d = d + .0085 * np.sin(z * 40 + 16 * np.abs(x) + 5 * noise(p * 6)) * step(-.02, .04, y) * step(.42, .30, z) + .010 * np.sin(x * 46 + 4 * noise(p * 5 + 2)) * step(-.02, -.12, y) + (fbm(p * 8, 3) - .45) * .012; return smax(d, -.335 + .006 * np.sin(x * 60) - y, .006)
def apron_mask(P): x, y, z = P[:, 0], P[:, 1], P[:, 2]; return step(.186, .180, np.abs(x)) * np.where(y > -.03, step(-.02, .03, z) * step(-.02, .01, y + .3 * (.2 - np.abs(x))), step(-.262, -.256, y) * (z > .30))
def lap_shoes(p): return shoes_sdf(p + V(0, .52, -.47) * V(1, 1, 1))
def lap():
    sh = [_cut(0, lap_sdf, (-.30, -.35, -.24), (.30, .20, .60), .0058, 7000), _cut(1, lap_shoes, (-.15, -.522, .37), (.15, -.20, .67), .0042, 1300)]
    def paint(p, n, ao, cav, s):
        c = np.zeros((len(p), 3)); r = np.zeros(len(p)); k = s == 0; P = p[k]; a, b = dress(P, ao[k], cav[k]); m = apron_mask(P); u, v = P[:, 0], np.where(P[:, 1] > -.03, P[:, 2], .46 - P[:, 1]); w = np.outer(.82 + .20 * fbm(P * 22, 4) + .10 * noise(P * 800), V(.66, .61, .52)); w = w * (1 - .16 * step(.6, .9, np.abs(np.sin(u * 400)) * np.abs(np.sin(v * 400))))[:, None]
        old = clamp(1.3 * (fbm(P * 6 + 5, 4) - .47), 0, 1); w = mix(w, [.37, .28, .18], old * .9); g = np.floor(np.stack([u, v], -1) / .045); o = np.stack([noise(np.c_[g, 0 * u + i] * V(3.3, 5.7, 1)) for i in (1., 7., 15.)], -1); e = np.hypot(u / .045 - g[:, 0] - .5 - .5 * (o[:, 0] - .5), v / .045 - g[:, 1] - .5 - .5 * (o[:, 1] - .5)) + .10 * noise(P * 160)                                   # what has come off her brush over the years
        dab = step(.24, .20, e + .20 * (o[:, 2] < .62)); hue = np.where((o[:, 2] > .80)[:, None], V(.52, .07, .06), np.where((o[:, 2] > .70)[:, None], V(.80, .60, .50), V(.10, .06, .04))); w = mix(w, hue, dab * .85); hem = step(.0050, .0030, np.abs(np.abs(u) - .172)); w = w * (1 - .25 * hem)[:, None]; w = w * (.20 + .80 * ao[k])[:, None] * clamp(.45 + .6 * cav[k], .3, 1.1)[:, None]; c[k] = mix(a, w, m); r[k] = .93
        k = s == 1; c[k], r[k] = shoes_paint(p[k] + V(0, .52, -.47), ao[k]); return np.clip(c * 1.25, 0, .95), r, np.zeros(len(p))
    def fine(p, k): return (noise(p * 620) - .5) * .0004 + (fbm(p * 44, 3) - .5) * .0016 - (.0015 * apron_mask(p.reshape(-1, 3)).reshape(p.shape[:-1]) if k == 0 else 0)
    bake('gran_lap', sh, 1024, paint, fine, ao_scale=1.6)

if __name__ == '__main__':
    for k in sys.argv[1:] or ['head', 'body', 'skirt', 'lap']: globals()[k]()
