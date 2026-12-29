#!/usr/bin/env python3
"""Wes, who looks in at the door of the tent ("Don't Let It Rattle You"): python3 tools/build_swamp_people.py [head body]
A wool hat and a day's beard; a duck canvas work jacket over a grey hood, jeans, and rubber boots, because the ground is under water.
He has the same bones in him, in the same places, as the man in "Snuffed Out", and is moved by the same script (episodes/meet_your_match/him.gd). He faces +z, and the origin is on the ground between his feet."""
import sys, os
import numpy as np
from sculpt import *
from build_people import face_sdf, teeth_sdf, skin_fine, skin_paint, mix, step, bump, abx, line, MOUTH
from build_clinic_people import BIG, shells, ear, dome, strands, hairs, teeth
from build_dark_people import seg, OPEN_ARMS, BONES, brows_sdf

# ---------------------------------------------------------------- his head
def slit(p): return np.maximum(np.abs(p[..., 1] - MOUTH + 1.3 * p[..., 0] ** 2) - .0014 * clamp(1 - (p[..., 0] / .0240) ** 2, 0, 1) ** .7, .066 - p[..., 2])
def wes_sdf(p):
    a = abx(p); d = smin(face_sdf(p, cords=False), ellipsoid(p, (0, -.1280, .0220), (.0120, .0170, .0150)), .016); d = smin(d, capsule(a, (.0540, -.0500, .0060), (.0230, -.1060, .0600), .0195, .0190), .020); d = smin(d, ellipsoid(a, (.0420, -.0560, .0560), (.0190, .0290, .0250)), .024)          # younger, and he eats
    d = smax(d, -slit(p), .0010); d = smin(d, dome(p), .012); return smin(d, ear(a), .006)
def wool(p): a = np.arctan2(p[..., 0], p[..., 2] + .018); return a, np.sin(a * 46), .5 + .5 * np.sin(p[..., 1] * 1500 + 2.4 * np.sin(a * 46))
def hat_sdf(p):
    """A knitted hat, turned up once, that has slid back a little."""
    q = rot(p, (0, .04, -.018), 'x', -.13); x, y, z = q[..., 0], q[..., 1], q[..., 2]; a, rib, purl = wool(q); s = z + .018; r = np.hypot(x / .0860, s / .1080); top = .1400 + .010 * np.sin(a * 2 + 1) * step(.03, .0, np.abs(x)); u = clamp((y - .055) / (top - .055), 0, 1); d = (r / np.sqrt(np.maximum(1.0008 - u ** 2.3, .0004)) - 1) * .080 * np.maximum(1 - .55 * u, .3)
    d = smax(d, y - top, .012); d = smax(d, .024 - y, .003); d = d + .0030 * np.sin(a * 3 + 40 * y + 3 * noise(q * 14)) * step(.075, .12, y) - .0011 * rib * step(.135, .09, y); c = np.abs(y - .0440) - .0215 - .0022 * np.sin(a * 2 + .5); roll = smax((r - 1) * .086 - .0052 - .0011 * rib, c, .0045); return smin(d, roll, .0018)
def nape_sdf(p):
    q = abx(p); y, z = p[..., 1], p[..., 2]; low = -.050 - .16 * np.maximum(-z - .02, 0); d = np.minimum(wes_sdf(p), dome(p)) - .0018 - strands(rot(p, (0, 0, 0), 'x', .2), (620, 200, 620), .0016); d = smax(d, y - .040, .008); d = smax(d, low - y, .008); d = smax(d, z + .012 - .20 * np.maximum(y - .01, 0) - .010 * noise(p * 60), .006); d = smax(d, .045 - np.maximum(q[..., 0], -z), .006); return smax(d, -ear(q) + .0015, .002)
def beard(p): q = abx(p); y, z = p[..., 1], p[..., 2]; k = step(-.030, -.066, y + .30 * np.maximum(z - .06, 0) * step(.035, .02, q[..., 0])) * step(-.02, .03, z) * step(-.150, -.118, y); lip = step(-.040, -.049, y) * step(.034, .026, q[..., 0]) * (z > .08); return np.maximum(k * step(.026, .036, np.hypot(q[..., 0], (y + .060) * 1.1)), lip * step(.0042, .0075, np.abs(y - MOUTH)))
def head():
    sh = shells(((0, wes_sdf, (-.105, -.205, -.13), (.105, .140, .134), .0015, 11000, (hat_sdf, .006)), (1, lambda p: teeth_sdf(p), (-.046, -.092, .036), (.046, -.036, .096), .0009, 2200, (wes_sdf, .004)), (2, nape_sdf, (-.112, -.090, -.140), (.112, .060, .060), .0018, 1800, (wes_sdf, .004)), (3, brows_sdf, (-.066, .025, .055), (.066, .060, .110), .0011, 700, (wes_sdf, .002)), (4, hat_sdf, (-.125, -.010, -.175), (.125, .170, .125), .0020, 6500, (wes_sdf, .012))))
    def fine(p, k):
        q = p / BIG
        if k == 0: return skin_fine(q) - (noise(q * V(1500, 500, 1500)) - .5) * .0007 * beard(q)
        if k == 4: r = rot(q, (0, .04, -.018), 'x', -.13); a, rib, purl = wool(r); return -.0007 * purl * step(-.4, .4, rib) + (noise(q * 1100) - .5) * .0007
        return (noise(q * V(900, 260, 900)) - .5) * .00006 if k == 1 else (noise(q * V(1500, 200, 1100)) - .5) * .0010
    def paint(p, n, ao, cav, s):
        P = p / BIG; N = n * BIG; N /= length(N)[:, None]; c = np.zeros((len(p), 3)); r = np.full(len(p), .8); k = s == 0; q = P[k]
        a, m, ins = skin_paint(q, N[k], wes_sdf, 19.0); a = mix(a, a.mean(1, keepdims=True) * V(1.18, .96, .80), np.full(len(q), .30)); b = beard(q); a = mix(a, [.150, .100, .068], b * (.30 + .50 * step(.44, .66, noise(q * V(1500, 420, 1500))))); lip = step(.0062, .0028, np.abs(slit(q))) * step(.028, .022, np.abs(q[:, 0])) * step(.074, .082, q[:, 2]); a = mix(a, np.array([.52, .30, .26]) * (.7 + .5 * noise(q * 300))[:, None], lip * .6); a = mix(a, [.14, .03, .03], step(.0010, -.0008, slit(q)) * .95)
        cold = np.exp(-(length(q - V(0, -.034, .112)) / .020) ** 2) + .6 * np.exp(-(length(abx(q) - V(.050, -.020, .070)) / .022) ** 2); a = a * (1 - np.outer(clamp(cold, 0, 1), V(.0, .11, .10))); c[k] = a * (.32 + .68 * ao[k])[:, None]; r[k] = np.clip(.50 + .16 * (fbm(q * 140, 3) - .45) - .08 * m - .2 * ins + .2 * b, .2, 1)
        k = s == 1; q = P[k]; c[k], r[k] = teeth(q, cav[k], ao[k])
        for i, tone in ((2, [.125, .080, .052]), (3, [.120, .080, .054])): k = s == i; c[k] = hairs(P[k], tone, 1.1) * (.22 + .78 * ao[k])[:, None]; r[k] = .5
        k = s == 4; q = P[k]; w = rot(q, (0, .04, -.018), 'x', -.13); an, rib, purl = wool(w); a = np.tile([.135, .150, .165], (len(q), 1)) * (.55 + .30 * purl + .30 * step(-.6, .6, rib) + .35 * noise(q * 800))[:, None]; a = mix(a, [.30, .30, .29], step(.72, .82, noise(q * 900)) * .35); c[k] = a * (.25 + .75 * ao[k])[:, None]; r[k] = .97; return c, r, np.zeros(len(p))
    bake('wes_head', sh, 1024, paint, fine, ao_scale=.8, detail=.9)

# ---------------------------------------------------------------- his clothes
HEM, WAIST = .800, .845
JACKET = ((.78, .85, .95, 1.10, 1.28, 1.40, 1.455, 1.50), (.186, .180, .186, .196, .212, .194, .126, .088), (.142, .138, .140, .146, .150, .128, .096, .080))
def jacket_sdf(p, plain=False):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]; Y, A, B = JACKET; a, b = np.interp(y, Y, A), np.interp(y, Y, B); th = np.arctan2(x / a, z / b); k = np.abs(x / a) ** 2.4 + np.abs(z / b) ** 2.4; d = (np.maximum(k, 1e-6) ** (1 / 2.4) - 1) * np.minimum(a, b) * .88
    if plain: return smax(smax(d, HEM - y, .008), y - 1.49, .010)
    belly = bump(y - .905, .055); d = d + belly * (-.014 + .0085 * np.sin(th * 6 + 34 * (y - .9) + 4 * noise(p * 7))) + .0060 * np.sin(th * 5 + (y - 1.1) * 30 + 6 * noise(p * 6)) * bump(y - 1.12, .10) + (fbm(p * 9, 3) - .45) * .011       # it bags over its waistband
    band = step(WAIST + .004, WAIST - .004, y); d = d + band * (.010 + .0016 * np.sin(th * 60)); d = smax(d, HEM + .004 * np.sin(th * 2) - y, .006); d = smax(d, y - 1.49, .010)
    front = step(.0, .03, z); d = d - .0040 * step(.0032, -.0032, np.abs(x - .006) - .021) * front * step(1.47, 1.45, y) - .0024 * bump(np.abs(x - .006) - .021, .0030) * front
    for sx in (-1, 1):
        u, v = np.abs(x - sx * .098) - .052, np.abs(y - 1.190) - .062; pk = np.maximum(u, v); fl = np.maximum(u - .002, np.abs(y - 1.232) - .022); d = d - (.0044 * step(.0022, -.0022, pk) + .0046 * step(.0020, -.0020, fl) + .0022 * bump(fl, .0022)) * front                    # a pocket on either side, and its flap
        w = np.abs((x - sx * .125) * .80 + sx * (y - .955) * .60); d = d + .0060 * bump(w, .0036) * step(.062, .054, np.abs((y - .955) * .80 - sx * (x - sx * .125) * .60)) * front                                                                                                      # and one to put a hand in
    for i in range(2):
        S_, E_, W_ = [V(*j) for j in OPEN_ARMS[i]]; e1, h1, L1, u1 = seg(p, S_, E_); e2, h2, L2, u2 = seg(p, E_, W_); r1, r2 = .084 - .010 * h1 / L1, .073 - .012 * h2 / L2; m = smin(length(e1) - r1, length(e2) - r2, .025); hb = h1 + h2; el = bump(length(p - E_), .11)
        m = m + .0085 * el * np.sin(hb * 88 + 4 * noise(p * 12)) + .0050 * np.sin(hb * 55 + 5 * noise(p * 9 + 3)) * (1 - el) + (fbm(p * 11, 3) - .45) * .010; t = (p - W_) @ u2; cu = -t - .058; m = m + .0085 * step(.004, -.004, cu) - .0050 * bump(cu + .000, .0060); m = smax(m, t, .005); m = smax(m, -np.maximum(length(p - W_ - t[..., None] * u2) - .047, -.075 - t), .004); d = smin(d, m, .020)
    q = p - V(0, 1.468, -.004); r = np.hypot(q[..., 0] / 1.04, q[..., 2] * 1.10); lay = .092 + .34 * np.maximum(1.500 - y, -.02) + .010 * step(-.02, .06, z); col = smax(np.abs(r - lay) - .0065, np.abs(y - 1.478 + .012 * step(.0, .09, z)) - .036, .006); col = smax(col, .012 + .10 * np.maximum(1.50 - y, 0) - np.where(z > 0, np.abs(x - .004), 9.), .004); return np.minimum(d, col)
def hood_sdf(p):
    """The hood of a grey sweatshirt, lying on his back, and its neck, up under his chin."""
    x, y, z = p[..., 0], p[..., 1], p[..., 2]; r = np.hypot(x, (z + .010) * 1.08); a = np.arctan2(x, z + .010); back = .5 - .5 * np.cos(a); R_ = .078 + .026 * back; c = np.hypot(r - R_, (y - 1.505 + .022 * back) * .80) - .0170 - .0130 * back; c = c + .0055 * np.sin(a * 9 + 3 * noise(p * 12)) * (.4 + back) + (fbm(p * 16, 3) - .45) * .010
    sack = smin(ellipsoid(p, (0, 1.440, -.142), (.105, .085, .052)), ellipsoid(p, (0, 1.390, -.160), (.070, .062, .034)), .04) + .0060 * np.sin(x * 60 + 30 * y + 5 * noise(p * 9)); d = smin(c, sack, .03); tube = smax(np.abs(r - .072) - .0060, np.abs(y - 1.485) - .045, .006); return np.minimum(d, tube)
def jeans_sdf(p):
    a = abx(p); x, y, z = a[..., 0], p[..., 1], p[..., 2]; d = smin(capsule(a, (.088, .84, -.010), (.092, .47, -.004), .096, .070), capsule(a, (.092, .47, -.004), (.092, .33, -.014), .070, .058), .03); d = smin(d, ellipsoid(p, (0, .855, -.012), (.176, .095, .126)), .045)
    s = p[..., 0] * 9; d = d + .0060 * np.sin(y * 62 + 26 * z + 5 * noise(p * 8 + 2)) * bump(y - .470, .055) + .0075 * np.sin(y * 105 + 14 * x + 4 * noise(p * 11)) * bump(y - .395, .040) + .0046 * np.sin(y * 48 - 30 * x + 5 * noise(p * 7)) * step(.60, .82, y) + (fbm(p * 12, 3) - .45) * .009; o = np.hypot(x - .090, z + .008); th = np.arctan2(z + .008, x - .090); d = d - .0022 * bump(np.minimum(np.abs(th), np.abs(np.abs(th) - np.pi)) * o, .0045) * step(.76, .70, y)
    return smax(d, y - .90, .01)
TOP = .395
def boots_sdf(p):
    a = abx(p) - V(.094, 0, -.010); x, y, z = a[..., 0], a[..., 1], a[..., 2]; c = np.interp(y, (.0, .10, .16, .26, .395), (.0, -.002, -.006, -.004, .0)); rx_ = np.interp(y, (.0, .08, .13, .24, .395), (.046, .047, .050, .062, .070)); rz = np.interp(y, (.0, .08, .13, .24, .395), (.064, .064, .060, .066, .074))
    leg = (np.hypot(x / rx_, (z - c) / rz) - 1) * np.minimum(rx_, rz); leg = leg + .0040 * np.sin(y * 78 + 16 * z + 3 * noise(p * 9)) * bump(y - .155, .045) + .0016 * np.sin(y * 50 + 4 * noise(p * 7)); leg = smax(leg, y - TOP, .004); rim = np.maximum(np.abs(y - TOP + .012) - .010, leg - .0044); leg = np.minimum(leg, smax(leg - .0044, np.abs(y - TOP + .012) - .010, .003)); leg = smax(leg, -smax((np.hypot(x / (rx_ - .006), (z - c) / (rz - .006)) - 1) * .06, .30 - y, .004), .003)
    foot = smin(ellipsoid(a, (.004, .046, .118), (.0500, .0480, .0840)), ellipsoid(a, (.0, .052, .030), (.0465, .0560, .0900)), .035); d = smin(leg, foot, .035); out = np.interp(z, (-.080, -.055, .0, .06, .13, .185, .215), (.018, .040, .043, .042, .054, .040, .012)); so = np.maximum(np.abs(x - .003) - out, np.maximum(-.074 - z, z - .212)); so = smax(so, np.abs(y - .013) - .013, .003); heel = step(.012, .022, np.abs(z - .022) - .0) ; so = np.maximum(so, .012 * step(.028, .022, np.abs(z - .020)) - y)
    d = smax(d, .004 - y, .004); d = d - .0022 * step(.0016, -.0016, np.abs(y - .036) - .008) * step(.1, .0, leg); return np.minimum(d, so)
PARTS = ((0, jacket_sdf, (-.72, .77, -.24), (.72, 1.53, .24), .0050, 11500, None), (1, hood_sdf, (-.17, 1.30, -.23), (.17, 1.56, .14), .0040, 3200, jacket_sdf), (2, jeans_sdf, (-.22, .30, -.17), (.22, .91, .17), .0050, 5200, (jacket_sdf, boots_sdf)), (3, boots_sdf, (-.17, -.006, -.12), (.17, .41, .22), .0040, 6200, jeans_sdf))
def rig(p, bones, sid):
    y = p[:, 1]; w = np.zeros((len(p), len(bones))); w[:, 2] = step(.95, 1.17, y); w[:, 0] = step(.99, .80, y); w[:, 1] = 1 - w[:, 2] - w[:, 0] * (1 - w[:, 2]); w[:, 0] *= 1 - w[:, 2]
    for i, q in enumerate(OPEN_ARMS):
        S_, E_, W_ = [V(*k) for k in q]; e1, h1, L1, u1 = seg(p, S_, E_); e2, h2, L2, u2 = seg(p, E_, W_); t = (p - S_) @ u1; e = np.minimum(length(e1), length(e2)); a = step(-.03, .10, t) * step(.142, .088, e); a[t > .20] = step(.150, .100, e)[t > .20]; a *= sid == 0
        m = (u1 + u2) / np.linalg.norm(u1 + u2); f = step(-.045, .045, (p - E_) @ m); c = step(.20, .85, (p - E_) @ u2 / L2); w *= (1 - a)[:, None]; b = 3 + 3 * i; w[:, b] = a * (1 - f); w[:, b + 1] = a * f * (1 - c); w[:, b + 2] = a * f * c
    low = sid >= 2; own = np.where(low, step(.90, .74, y), 0.) * w[:, 0]; own = np.where(sid == 3, 1., own); w[sid == 3] = 0; side = np.where(sid == 3, p[:, 0] > 0, step(-.045, .045, p[:, 0])); knee = np.where(sid == 3, 1., step(.545, .415, y)); ankle = step(.150, .075, y) * (sid == 3); w[:, 0] -= own * (sid != 3)
    for i, k in ((0, side), (1, 1 - side)): b = 9 + 3 * i; w[:, b] = own * k * (1 - knee); w[:, b + 1] = own * k * knee * (1 - ankle); w[:, b + 2] = own * k * knee * ankle
    w = np.maximum(w, 0); ix = np.argsort(-w, 1)[:, :4]; q = np.take_along_axis(w, ix, 1); return ix, q / np.maximum(q.sum(1, keepdims=True), 1e-9)
def body():
    sh = []
    for k, f, lo, hi, st, n, hide in PARTS:
        v, t = mesh_region(f, lo, hi, st, n)
        for h in (hide if isinstance(hide, tuple) else (hide,) if hide else ()): t = t[~(chunked(h, v) < -.007)[t].all(1)]; u, i = np.unique(t, return_inverse=True); v, t = v[u], i.reshape(-1, 3)
        t, nn = orient(f, v, t); sh.append((k, f, v, t, nn))
    def fine(p, k):
        if k == 0: return np.sin((p[..., 1] + .4 * p[..., 0]) * 2300) * .00010 + (noise(p * 700) - .5) * .0005 + (fbm(p * 44, 3) - .5) * .0020
        if k == 1: return (noise(p * 760) - .5) * .0008 + (fbm(p * 60, 3) - .5) * .0014
        if k == 2: return np.sin((p[..., 1] + p[..., 0] + p[..., 2]) * 2100) * .00016 + (noise(p * 600) - .5) * .0005 + (fbm(p * 40, 3) - .5) * .0020
        return (fbm(p * 30, 3) - .5) * .0010 + .0016 * step(.60, .72, fbm(p * 24 + 4, 4)) * step(.14, .02, p[..., 1])
    def paint(p, n, ao, cav, s):
        c = np.zeros((len(p), 3)); r = np.full(len(p), .9); worn = clamp(cav - 1.02, 0, .5) * 2; mud = lambda P, h: step(.44, .62, fbm(P * 9 + 3, 4) + .9 * np.clip((h - P[:, 1]) / .22, -1, .8))
        k = s == 0; P = p[k]; x, y, z = P[:, 0], P[:, 1], P[:, 2]; a = np.tile([.250, .165, .088], (len(P), 1)) * (.62 + .40 * fbm(P * 18, 4) + .22 * noise(P * 700))[:, None]; a = mix(a, [.40, .30, .185], worn[k] * .8 + .35 * step(.55, .70, fbm(P * 13 + 8, 3))); a = mix(a, a * .45, step(.52, .66, fbm(P * 11 + 21, 3)) * .5); th = np.arctan2(x, z)
        knit = np.maximum(step(WAIST + .003, WAIST - .003, y) * (np.abs(x) < .24), 0.); cu = np.zeros(len(P))
        for i in range(2): S_, E_, W_ = [V(*j) for j in OPEN_ARMS[i]]; u2 = (W_ - E_) / np.linalg.norm(W_ - E_); t = (P - W_) @ u2; cu = np.maximum(cu, step(-.061, -.056, t) * (length(P - W_ - t[:, None] * u2) < .11))
        col = (y > 1.438) * step(.012, .020, np.abs(jacket_sdf(P, True))) * (np.hypot(x, z) < .15); cord = .5 + .5 * np.sin(np.arctan2(x, z) * 130); a = mix(a, np.array([.075, .052, .036]) * (.6 + .8 * cord)[:, None], col); rib = .5 + .5 * np.sin(np.where(cu > .5, np.arctan2(x - np.sign(x) * .60, z) * 40, th * 90)); a = mix(a, np.array([.060, .050, .042]) * (.6 + .8 * rib)[:, None], np.maximum(knit, cu))
        zf = (z > .03) * (y < 1.47) * (y > HEM); teeth_ = step(.0052, .0040, np.abs(x + .017)) * zf * 0; seamed = np.zeros(len(P))
        for off in (.0170, .0130): seamed = np.maximum(seamed, step(.0012, .0005, np.abs(np.abs(x - .006) - off)) * zf)
        for sx in (-1, 1): pk = np.maximum(np.abs(x - sx * .098) - .052, np.abs(y - 1.190) - .062); fl = np.maximum(np.abs(x - sx * .098) - .054, np.abs(y - 1.232) - .022); seamed = np.maximum(seamed, np.maximum(step(.0012, .0005, np.abs(pk + .0045)) * (fl > .001), step(.0012, .0005, np.abs(fl + .0045))) * zf); b_ = np.hypot(x - sx * .098, y - 1.221); a = mix(a, [.42, .33, .17], step(.0085, .0070, b_) * zf); a = mix(a, a * .4, bump(b_ - .0088, .0012) * zf)
        a = mix(a, [.44, .33, .18], seamed * step(.30, .36, (y * 230 + x * 230) % 1) * .8); a = mix(a, [.110, .088, .060], mud(P, .84) * .45); c[k] = a * (.16 + .84 * ao[k])[:, None] * clamp(.45 + .6 * cav[k], .3, 1.1)[:, None]; r[k] = .93
        k = s == 1; P = p[k]; a = np.tile([.240, .245, .250], (len(P), 1)) * (.60 + .40 * fbm(P * 30, 4) + .35 * noise(P * 900))[:, None]; c[k] = a * (.18 + .82 * ao[k])[:, None]; r[k] = .97
        k = s == 2; P = p[k]; x, y, z = np.abs(P[:, 0]), P[:, 1], P[:, 2]; a = np.tile([.070, .095, .150], (len(P), 1)) * (.62 + .30 * fbm(P * 16, 4) + .40 * noise(P * V(900, 260, 900)))[:, None]; fade = np.maximum(bump(y - .47, .07), bump(y - .68, .13)) * step(.0, .06, z); a = mix(a, [.28, .33, .40], fade * .55 * (.5 + .7 * fbm(P * 40, 3)) + worn[k] * .5); o = np.hypot(x - .090, z + .008); th = np.arctan2(z + .008, x - .090); e = np.minimum(np.abs(th), np.abs(np.abs(th) - np.pi)) * o; a = mix(a, [.46, .31, .13], step(.0012, .0005, np.abs(e - .0050)) * step(.35, .42, (y * 240) % 1) * .8 * (y < .72))
        wet = step(.44, .60, fbm(P * 8, 3) + .9 * np.clip((.56 - y) / .2, -1, .8)); a = mix(a, a * .42, wet); a = mix(a, [.105, .082, .054], mud(P, .46) * .55); c[k] = a * (.16 + .84 * ao[k])[:, None] * clamp(.45 + .6 * cav[k], .3, 1.1)[:, None]; r[k] = .92 - .30 * wet
        k = s == 3; P = p[k]; y = P[:, 1]; a = np.tile([.060, .072, .046], (len(P), 1)) * (.75 + .5 * fbm(P * 20, 4))[:, None]; sole = step(.029, .026, y); a = mix(a, [.200, .150, .080], sole * .8); a = mix(a, [.115, .135, .095], worn[k] * .7); m = np.maximum(mud(P, .085), step(.62, .74, fbm(P * 24 + 4, 4)) * step(.30, .06, y)); a = mix(a, np.array([.120, .094, .062]) * (.7 + .6 * fbm(P * 60, 3))[:, None], m * .92); c[k] = a * (.20 + .80 * ao[k])[:, None]; r[k] = np.clip(.26 + .30 * fbm(P * 30, 3) + .30 * m, .1, 1)
        return np.clip(c * 1.25, 0, .95), r, np.zeros(len(p))
    bake('wes_body', sh, 1024, paint, fine, ao_scale=1.6, detail=1.0, bones=BONES, weights=rig)

def mouth():
    """How far his mouth is open while he talks, thirty times a second: from the lines themselves."""
    import json, subprocess
    here = os.path.dirname(os.path.abspath(__file__)); out = {}
    for k in ['s_%d' % i for i in range(7, 14)]:
        x = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', os.path.join(here, '../audio', k + '.ogg'), '-ac', '1', '-ar', '24000', '-f', 'f32le', '-'], capture_output=True).stdout, np.float32); n = 800; e = np.sqrt((x[:len(x) // n * n].reshape(-1, n) ** 2).mean(1)); e = np.clip(e / np.percentile(e, 96), 0, 1) ** .7; e = np.convolve(np.pad(e, 1), [.25, .5, .25], 'same')[1:-1]; out[k] = [round(float(q), 2) for q in np.where(e < .12, 0, e)]
    json.dump(out, open(os.path.join(here, '../episodes/dont_let_it_rattle_you/says.json'), 'w')); print('mouth', {k: len(v) for k, v in out.items()})

if __name__ == '__main__':
    for k in sys.argv[1:] or ['head', 'body']: globals()[k]()
