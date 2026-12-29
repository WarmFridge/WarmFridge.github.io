#!/usr/bin/env python3
"""Whoever is in the house ("Snuffed Out"), and the dressing gown he is in. Usage: python3 tools/build_dark_people.py [head hung body sit]
The body has bones in it (`rig`), so that he can walk, bend, breathe and use his arms; sitting on the end of the bed is a sculpture of its own, because of what the gown does over his knees.
They face +z. The origin of hung and body is on the floor, of sit where he sits. The hands are the game's own, put into the sleeves by episodes/meet_your_match/him.gd."""
import sys
import numpy as np
from sculpt import *
from build_people import face_sdf, teeth_sdf, skin_fine, skin_paint, mix, step, bump, abx, line, E, BALL, MOUTH
from build_clinic_people import BIG, shells, grown, ear, dome, strands, hairs, teeth
FOOT = .93                                                            # how far the seat of his trousers is off the floor when he stands

# ---------------------------------------------------------------- his face: an ordinary one, a little hollow, and quite calm. That he is pleased you can only just see
def smiling(p):
    """Where this bit of face would be if he were not smiling."""
    x, y, z = p[..., 0], p[..., 1], p[..., 2]; w = np.exp(-((y - MOUTH) / .030) ** 2) * step(.015, .060, z); q = p.copy(); q[..., 0] = x / (1 + .10 * w); q[..., 1] = y - 3.2 * np.minimum(x * x, .0021) * w; return q
def grin(q): h = .0013 * clamp(1 - (q[..., 0] / .0250) ** 2, 0, 1) ** .7; return np.maximum(np.abs(q[..., 1] - MOUTH - .0004) - h, .066 - q[..., 2])
def him_sdf(p):
    a = abx(p); q = smiling(p); d = smin(face_sdf(q, cords=False), ellipsoid(p, (0, -.1340, .0160), (.0100, .0150, .0130)), .016); d = smin(d, ellipsoid(a, (.0440, -.0215, .0650), (.0165, .0105, .0150)), .020); d = smax(d, -ellipsoid(a, (.0690, -.0590, .0640), (.0170, .0240, .0240)), .026); d = smax(d, -ellipsoid(a, (.0330, -.0085, .1010), (.0150, .0060, .0100)), .010); d = smax(d, -grin(q), .0010)
    d = d + .0022 * bump(line(a, (.0190, -.0290, .0985), (.0330, -.0520, .0870)), .0034); d = smin(d, dome(p), .012); return smin(d, ear(a), .006)
def him_teeth(p): return teeth_sdf(smiling(p))
def sides_sdf(p):
    """Wet hair, combed back over the ears; the rest is under the hat."""
    q = abx(p); y, z = p[..., 1], p[..., 2]; low = -.052 - .20 * np.maximum(-z - .02, 0); d = np.minimum(him_sdf(p), dome(p)) - .0030 - .0004 * np.sin((y + .55 * z) * 640 + 5 * noise(p * 26)) - strands(rot(p, (0, 0, 0), 'x', .5), (620, 620, 60), .0006)
    d = smax(d, y - .080, .010); d = smax(d, low - y, .008); d = smax(d, z - .022 - .30 * np.maximum(y - .02, 0) - .010 * noise(p * 60), .006); d = smax(d, .045 - np.maximum(q[..., 0], -z), .006); return smax(d, -ear(q) + .0015, .002)
def brows_sdf(p): q = abx(p); return np.minimum(capsule(q, (.0140, .0400, .0965), (.0340, .0435, .0905), .0018, .0024), capsule(q, (.0340, .0435, .0905), (.0550, .0340, .0690), .0024, .0007)) - strands(rot(q, (.03, .04, .09), 'z', -.5), (420, 900, 420), .0018)
def hat_sdf(p):
    """A soft felt hat, pinched in front, that has been out in the rain. It sits low."""
    x, y, z = p[..., 0], p[..., 1], p[..., 2]; q = abx(p); s = z + .016; y0 = .0690 + .012 * noise(p * V(9, 0, 9)) * 0
    top = .1600 - .20 * np.maximum(s, 0) * .25 - .015 * np.exp(-(x / .024) ** 2) * step(.10, .06, np.abs(s)); r = np.hypot(x / .0835, s / .1045); taper = 1 - .15 * step(.070, .168, y); d = (r / taper - 1) * .080; d = smax(d, y - top, .016); d = smax(d, y0 - .012 - y, .003)
    d = smax(d, -ellipsoid(q, (.0830, .1400, .0560), (.0270, .0270, .0380)), .014); d = d + .0016 * np.sin(np.arctan2(x, s) * 5 + 40 * y + 3 * noise(p * 12)) * step(.08, .11, y); band = np.abs(y - .0830) - .0115; d = d - .0016 * step(.0016, -.0008, band) - .0012 * bump(band, .0014)
    a = np.arctan2(x, s); R_ = np.hypot(x / .1290, s / .1560); br = y0 - .002 + .026 * (np.abs(x) / .129) ** 2.2 * step(.10, -.02, s) + .016 * (np.maximum(-s, 0) / .156) ** 2 - .021 * (np.maximum(s, 0) / .156) ** 1.6 + .0022 * np.sin(a * 3 + 1.2)
    b = np.abs(y - br) - .0017 - .0009 * step(.965, .985, R_); b = smax(b * .92, (R_ - 1) * .125, .0016); b = smax(b, (.60 - R_) * .1, .002); return smin(d, b, .005)
def head():
    sh = shells(((0, him_sdf, (-.105, -.205, -.13), (.105, .140, .134), .0015, 11000, (hat_sdf, .006)), (1, him_teeth, (-.046, -.092, .036), (.046, -.036, .096), .0009, 2200, (him_sdf, .004)), (2, sides_sdf, (-.112, -.075, -.140), (.112, .090, .060), .0018, 2400, (him_sdf, .004)), (3, brows_sdf, (-.066, .025, .055), (.066, .060, .110), .0011, 700, (him_sdf, .002)), (4, hat_sdf, (-.145, .020, -.190), (.145, .192, .160), .0019, 5200, None)))
    def fine(p, k):
        q = p / BIG
        if k == 0: return skin_fine(q) - .00010 * step(.76, .84, noise(q * 420)) * step(.4, .7, noise(q * 40))                                         # beads of rain
        return (noise(q * V(900, 260, 900)) - .5) * .00006 if k == 1 else (noise(q * V(1500, 200, 1100)) - .5) * .0010 if k < 4 else (noise(q * 900) - .5) * .00055 + (fbm(q * 60, 3) - .5) * .0009
    def paint(p, n, ao, cav, s):
        P = p / BIG; N = n * BIG; N /= length(N)[:, None]; c = np.zeros((len(p), 3)); r = np.full(len(p), .8); k = s == 0; q = P[k]
        a, m, ins = skin_paint(smiling(q), N[k], him_sdf, 31.0); a = mix(a, a.mean(1, keepdims=True) * V(1.12, .97, .86), np.full(len(q), .42)); a = mix(a, [.47, .43, .42], step(.40, .62, noise(q * V(1300, 1300, 1300))) * step(-.040, -.070, q[:, 1]) * step(-.135, -.110, q[:, 1]) * step(.0, .03, q[:, 2]) * .30)
        w = smiling(q); lip = step(.0060, .0026, np.abs(grin(w))) * step(.030, .024, np.abs(w[:, 0])) * step(.074, .082, q[:, 2]); a = mix(a, np.array([.50, .32, .29]) * (.7 + .5 * noise(q * 300))[:, None], lip * .55); a = mix(a, [.16, .035, .035], step(.0010, -.0008, grin(w)) * .95)
        ring = np.exp(-((np.abs(q[:, 0]) - .032) / .017) ** 2 - ((q[:, 1] + .001) / .013) ** 2) * step(.05, .07, q[:, 2]); a = a * (1 - np.outer(ring, V(.30, .44, .40)))                    # he has not slept
        beads = np.maximum(step(.76, .84, noise(q * 420)) * step(.4, .7, noise(q * 40)), step(.60, .74, noise(q * V(120, 16, 120))) * .8); c[k] = mix(a, a.mean(0), np.full(len(q), .22)) * (.34 + .66 * ao[k])[:, None]; r[k] = np.clip(.46 + .16 * (fbm(q * 140, 3) - .45) - .10 * m - .2 * ins - .30 * beads, .08, 1)
        k = s == 1; q = smiling(P[k]); c[k], r[k] = teeth(q, cav[k], ao[k]); c[k] *= V(1.06, 1.05, 1.02)
        for i, tone in ((2, [.115, .090, .072]), (3, [.150, .112, .085])): k = s == i; c[k] = hairs(P[k], tone, 1.1) * (.22 + .78 * ao[k])[:, None]; r[k] = .34
        k = s == 4; q = P[k]; band = step(.0016, -.0004, np.abs(q[:, 1] - .0830) - .0115) * step(1.32, 1.18, np.hypot(q[:, 0] / .0835, (q[:, 2] + .016) / .1045)); a = np.tile([.225, .175, .125], (len(q), 1)) * (.62 + .42 * fbm(q * 40, 4) + .30 * noise(q * 700))[:, None]; wet = step(.42, .62, fbm(q * 22 + 3, 3) + .12 * step(.10, .05, q[:, 1])); a = mix(a, a * .42, wet); a = mix(a, np.array([.060, .044, .036]) * (.8 + .3 * np.sin(q[:, 1] * 5200))[:, None], band)
        c[k] = a * (.22 + .78 * ao[k])[:, None]; r[k] = .92 - .30 * wet - .25 * band; return c, r, np.zeros(len(p))
    bake('him_head', sh, 2048, paint, fine, ao_scale=.8, detail=.9)

# ---------------------------------------------------------------- the dressing gown: wool, dark red, corded round every edge, and too good for a stranger
def seg(p, a, b): a, b = np.asarray(a, float), np.asarray(b, float); u = b - a; L = np.linalg.norm(u); u = u / L; r = p - a; h = clamp(r @ u, 0, L); return r - h[..., None] * u, h, L, u
def rx(p, a): c, s = np.cos(a), np.sin(a); return np.stack([p[..., 0], c * p[..., 1] - s * p[..., 2], s * p[..., 1] + c * p[..., 2]], -1)
HIP, BENT = .78, .32
def bent(a, y, z):
    """Where a point of somebody upright gets to when he bends over by a."""
    R = BENT / a; t = y - HIP - BENT; c, s = np.cos(a), np.sin(a); return HIP + R * s + t * c - z * s, R * (1 - c) + t * s + z * c
def elbow(S_, W_, pole, l1=.281, l2=.237):
    S_, W_ = V(*S_), V(*W_); d = W_ - S_; L = min(np.linalg.norm(d), (l1 + l2) * .995); u = d / np.linalg.norm(d); x = (l1 * l1 - l2 * l2 + L * L) / (2 * L); q = V(*pole); q = q - u * (q @ u); q /= np.linalg.norm(q); return tuple(S_ + u * x + q * np.sqrt(max(l1 * l1 - x * x, 0)))
WAIST = 1.045; OPEN = ((1.05, 1.20, 1.36, 1.49), (.006, .026, .050, .066)); WIDE = ((1.05, 1.16, 1.32, 1.46, 1.52), (.016, .044, .064, .060, .050))
FULL = ((.30, .60, .86, 1.045, 1.12, 1.30, 1.405, 1.455, 1.50), (.248, .226, .206, .176, .190, .212, .196, .125, .078), (.176, .156, .136, .116, .124, .130, .110, .086, .072))
FLAT = ((.30, .60, .86, 1.045, 1.12, 1.30, 1.405, 1.455, 1.50), (.232, .214, .196, .184, .186, .186, .168, .100, .040), (.068, .062, .056, .050, .052, .056, .050, .042, .030))
class Gown:
    """arms: shoulder, elbow, wrist for each. knees: where the lap goes, if he sits. bend: how far he leans, from the hips. The trunk is worked out in the frame of someone who stands."""
    def __init__(s, arms, prof=FULL, knees=None, bend=0., slump=0., ymin=.30, body=True, lean=0.): s.lean = lean; s.arms, s.prof, s.knees, s.bend, s.slump, s.ymin, s.body = [[V(*j) for j in a] for a in arms], prof, knees, bend, slump, ymin, body
    def up(s, p):
        if s.lean:                                                                                        # bent over from the hips: straight, then a piece of a circle, then straight again
            y, z = p[..., 1], p[..., 2]; R = BENT / s.lean; a = np.arctan2(y - HIP, R - z); c, sn = np.cos(s.lean), np.sin(s.lean); ey, ez = HIP + R * sn, R * (1 - c); on = (a > 0) & (a < s.lean) & (z < R); over = ~on & ((y - ey) * c + (z - ez) * sn > 0) & (y > HIP); q = p.copy()
            q[..., 1] = np.where(on, HIP + a * R, np.where(over, HIP + BENT + (y - ey) * c + (z - ez) * sn, y)); q[..., 2] = np.where(on, R - np.hypot(y - HIP, R - z), np.where(over, (z - ez) * c - (y - ey) * sn, z)); return q
        if s.knees is None: return p
        q = rx(p, -s.bend); h = clamp(q[..., 1] / .55, 0, 1.4); q = q.copy(); q[..., 2] = q[..., 2] - s.slump * (h * h - .25 * h); q[..., 1] = q[..., 1] + FOOT; return q
    def trunk(s, q, plain=False):
        x, y, z = q[..., 0], q[..., 1], q[..., 2]; Y, A, B = s.prof; a, b = np.interp(y, Y, A), np.interp(y, Y, B); th = np.arctan2(x / a, z / b); low = clamp((1.02 - y) / .55, 0, 1); k = 1 if s.body else .55
        d = (np.sqrt(np.abs(x / a) ** 2.3 + np.abs(z / b) ** 2.3) ** (2 / 2.3) - 1) * np.minimum(a, b) * .85
        d = d + k * (.017 * low * np.sin(th * 8 + 2.2 * np.sin(y * 5) + 3 * noise(q * V(5, 1.2, 5))) + .0065 * np.sin(th * 5 + (y - 1.1) * 34 + 5 * noise(q * 6)) * bump(y - 1.13, .070) + .0050 * np.sin(th * 17 + 30 * (y - 1.0)) * bump(y - 1.00, .035) + (fbm(q * 9, 3) - .45) * .010)
        d = smax(d, s.ymin + .010 * np.sin(th * 4 + 1) - y, .008); d = smax(d, y - 1.500, .010)
        if plain: return d
        front = step(.0, .030, z); ax = np.abs(x); op = np.interp(y, *OPEN); wd = np.interp(y, *WIDE); up_ = step(1.055, 1.075, y); e = ax - op; col = step(-.0015, .0015, e) * step(.0020, -.0020, e - wd) * front * up_; d = d + .020 * step(.0025, -.0025, e) * front * up_ - .0085 * col - .0058 * bump(e - wd, .0036) * front * up_ - .0034 * bump(e - .002, .0030) * front * up_
        lap = x - .052 - .012 * np.sin(y * 6); dn = step(1.045, 1.030, y); d = d - .0070 * step(.0030, -.0030, lap) * front * dn - .0050 * bump(lap + .002, .0036) * front * dn
        for sx in (-1, 1): u, v = np.abs(x - sx * .128) - .064, np.abs(y - .845) - .078; pk = np.maximum(u, v); d = d - (.0050 * step(.0025, -.0025, pk) + .0050 * bump(y - .905, .0036) * step(.0, -.004, u) + .0030 * bump(pk + .003, .002)) * front
        ring = np.hypot(np.hypot(x, (z + .012) * 1.05) - .084, 0); bk = step(.03, -.01, z); d = np.minimum(d, smax(smax(np.abs(np.hypot(x / 1.02, (z + .006) * 1.12) - .084 - .25 * np.maximum(1.49 - y, 0)) - .0068, np.abs(y - 1.478) - .034, .006), z - .035, .01))
        bl = np.abs(y - WAIST - .006 * np.sin(th * 2)) - .0205; d = np.minimum(d, smax(d - .0085, bl, .004)); kz = np.interp(WAIST, Y, B) + .012
        kn = ellipsoid(q, (-.028, WAIST, kz), (.030, .024, .018)) + .002 * np.sin(x * 260 + y * 190); T = np.minimum(capsule(q, (-.036, WAIST - .01, kz), (-.060, .80, kz + .022), .0125, .0140), capsule(q, (-.022, WAIST - .01, kz), (-.004, .86, kz + .020), .0125, .0140)); return np.minimum(smin(d, kn, .006), T)
    def arm(s, p, i):
        S_, E_, W_ = s.arms[i]; e1, h1, L1, u1 = seg(p, S_, E_); e2, h2, L2, u2 = seg(p, E_, W_); k = 1 if s.body else .62; r1, r2 = .078 - .006 * h1 / L1, .070 + .008 * h2 / L2; d1, d2 = length(e1) - r1 * k, length(e2) - r2 * k; d = smin(d1, d2, .025)
        hb = h1 + h2; el = bump(length(p - E_), .10); d = d + k * (.0070 * el * np.sin(hb * 95 + 4 * noise(p * 12)) + .0045 * np.sin(hb * 60 + 5 * noise(p * 9 + 3)) * (1 - el) + (fbm(p * 11, 3) - .45) * .009); t = (p - W_) @ u2; d = smax(d, t, .004); cu = -t - .082; d = d - .0062 * step(.0022, -.0022, cu) - .0050 * bump(cu, .0036) - .0040 * bump(t + .003, .0030)
        return smax(d, -np.maximum(length(p - W_ - (t[..., None]) * u2) - .052 * k, -.075 - t), .004)
    def lap(s, p):
        d = np.full(p.shape[:-1], 9.)
        for sx in (-1, 1):
            H = V(sx * .100, .075, .03); K = V(sx * s.knees[0], s.knees[1], s.knees[2]); F = V(sx * s.knees[0], s.knees[1] - .40, s.knees[2] - .03); d = smin(d, capsule(p, H, K, .118, .094), .05); d = smin(d, capsule(p, K, F, .092, .100), .03)
        d = smin(d, ellipsoid(p, (0, .045, -.02), (.255, .078, .215)), .05); d = d + .010 * np.sin(p[..., 0] * 38 + 14 * p[..., 2] + 5 * noise(p * 8)) * .8 + (fbm(p * 9, 3) - .45) * .012; return smax(d, -.012 - p[..., 1] - 9 * step(.36, .40, p[..., 2]), .01)
    def sdf(s, p):
        q = s.up(p)
        if s.knees is None: d = s.trunk(q)
        else: d = smin(smax(s.trunk(q), .955 - q[..., 1], .02), s.lap(p), .035)
        for i in range(2): d = smin(d, s.arm(p, i), .018)
        if s.body: d = smin(d, capsule(q, (-.135, 1.418, -.012), (.135, 1.418, -.012), .062), .03)
        return d
    def where(s, p):
        """Which piece of cloth, and the thread of it."""
        q = s.up(p); T = s.trunk(q) if s.knees is None else np.minimum(smax(s.trunk(q), .955 - q[..., 1], .02), 9.); A = [s.arm(p, i) for i in range(2)]; L = s.lap(p) if s.knees is not None else np.full(len(p), 9.); w = np.argmin(np.stack([T, *A, L]), 0); Y, a, b = s.prof
        U = np.arctan2(q[:, 0], q[:, 2] * 1.25) * .185; Vv = q[:, 1].copy()
        for i in range(2):
            S_, E_, W_ = s.arms[i]; e1, h1, L1, u1 = seg(p, S_, E_); e2, h2, L2, u2 = seg(p, E_, W_); f = length(e1) < length(e2); k = w == i + 1; X = np.cross(u2, V(0, 0, 1)); X /= max(length(X), 1e-6); Z = np.cross(X, u2); e = np.where(f[:, None], e1, e2); U[k] = (np.arctan2(e @ X, e @ Z) * .075)[k]; Vv[k] = (np.where(f, h1, L1 + h2))[k]
        k = w == 3; U[k] = p[k, 0]; Vv[k] = p[k, 2] - p[k, 1]; return w, U, Vv, q
def plaid(u, v):
    f = lambda t, at, w: step(w * 1.15, w * .85, np.abs((t - at + 5.) % .112 - .056)); c = np.tile([.255, .040, .038], (len(u), 1)); band = np.maximum(f(u, .0, .017), 0) * .5 + f(v, .0, .017) * .5; c = mix(c, [.045, .050, .085], band * .92); fine_ = np.maximum(f(u, .030, .0014), f(v, .030, .0014)); c = mix(c, [.62, .52, .32], fine_ * .72); f2 = np.maximum(f(u, -.030, .0032), f(v, -.030, .0032)); return mix(c, [.055, .110, .075], f2 * .75)
def under_sdf(g):
    """His own things: a grey shirt done up to the neck, wet trousers, socks."""
    def f(p):
        q = g.up(p); d = smax(g.trunk(q, True) + .0120, 1.03 - q[..., 1], .004); d = np.minimum(d, smax(np.abs(np.hypot(q[..., 0], (q[..., 2] + .004) * 1.1) - .066 - .14 * np.maximum(1.50 - q[..., 1], 0)) - .0036, np.abs(q[..., 1] - 1.500) - .017, .003)); a = abx(p)
        if g.knees is None: d = np.minimum(d, trousers(a, V(.088, .50, -.01), V(.092, .085, -.02))); d = np.minimum(d, sock(a - V(.094, 0, -.01)))
        else: k = V(*g.knees); d = np.minimum(d, trousers(a, k + V(0, -.10, 0), V(k[0], -.42, k[2] - .06))); d = np.minimum(d, sock(a - V(k[0], -.505, k[2] - .06)))
        return d
    return f
def trousers(a, h, f): d = capsule(a, h, f, .072, .064); d = d + .0026 * np.sin(a[..., 1] * 74 + 20 * a[..., 0] + 7 * noise(a * 11)) * step(.30, .10, a[..., 1] - f[1]) + (fbm(a * 14, 3) - .45) * .008; return smax(d, f[1] - .005 - a[..., 1], .004)
def sock(q): d = smin(ellipsoid(q, (.004, .038, .072), (.0440, .0400, .0980)), ellipsoid(q, (0, .044, -.012), (.0360, .0440, .0420)), .02); d = smin(d, capsule(q, (0, .05, -.012), (0, .13, -.012), .040), .02); d = d + .0022 * np.sin(q[..., 1] * 260 + 5 * noise(q * 30)) * bump(q[..., 2] - .025, .03); return smax(d, .001 - q[..., 1], .002)

def gown(name, g, lo, hi, n, st=.0052, size=1024, more=(), tone=1., **k_):
    sh = []; u = under_sdf(g); f = lambda p: g.sdf(p)
    for k, F_, a, b, s_, m, hide in ((0, f, lo, hi, st, n, None), (1, u, lo, hi, st, int(n * .30), (f, .004))):
        if k == 1 and not g.body: continue
        v, t = mesh_region(F_, a, b, s_, m)
        if hide:
            t = t[~(chunked(hide[0], v) < -hide[1])[t].all(1)]; ux, i = np.unique(t, return_inverse=True); v, t = v[ux], i.reshape(-1, 3)
        t, nn = orient(F_, v, t); sh.append((k, F_, v, t, nn))
    for k, F_, a, b, s_, m in more: v, t = mesh_region(F_, a, b, s_, m); t, nn = orient(F_, v, t); sh.append((k, F_, v, t, nn))
    def cord(d): return .0006 * np.sin(d * 900)
    def fine(p, k):
        if k == 2: return (noise(p * 760) - .5) * .0006 + (fbm(p * 50, 3) - .5) * .001
        if k == 3: return (noise(p * 300) - .5) * .0002
        return (np.sin((p[..., 0] + p[..., 1] + p[..., 2]) * 1500) * .00024 + (noise(p * 520) - .5) * .0011 + (fbm(p * 34, 3) - .5) * .0022) * (1 if k == 0 else .6)
    ids = np.array([q[0] for q in sh])
    def paint(p, n_, ao, cav, s):
        s = ids[s]; c = np.zeros((len(p), 3)); r = np.full(len(p), .95); k = s == 0; P = p[k]; w, U, W, q = g.where(P); a = plaid(U, W); x, y, z = q[:, 0], q[:, 1], q[:, 2]; front = z > .012; op, wd = np.interp(y, *OPEN), np.interp(y, *WIDE); e = np.abs(x) - op; T = w == 0
        plain = np.zeros(len(P)); cordy = np.zeros(len(P)); up_ = step(1.055, 1.075, y) * T; plain = np.maximum(plain, step(-.002, .002, e) * step(.002, -.002, e - wd) * front * up_); cordy = np.maximum(cordy, np.maximum(bump(e - wd, .0042), bump(e - .002, .0034)) * front * up_)
        plain = np.maximum(plain, step(.008, .002, np.abs(np.hypot(x / 1.02, (z + .006) * 1.12) - .084 - .25 * np.maximum(1.49 - y, 0)) - .0068) * (np.abs(y - 1.478) < .038) * (z < .03) * T); cordy = np.maximum(cordy, bump(y - 1.446, .004) * (z < .02) * T * (np.hypot(x, z) < .115))
        dn = step(1.045, 1.030, y) * T * front; cordy = np.maximum(cordy, bump(x - .050 - .012 * np.sin(y * 6), .0042) * dn)
        for sx in (-1, 1): cordy = np.maximum(cordy, bump(y - .905, .0042) * (np.abs(x - sx * .128) < .062) * front * T)
        belt = T * step(.024, .019, np.abs(y - WAIST - .006 * np.sin(np.arctan2(x, z) * 2))); kz = np.interp(WAIST, g.prof[0], g.prof[2]) + .012; tails = np.minimum(capsule(q, (-.036, WAIST - .01, kz), (-.060, .80, kz + .022), .0125, .0140), capsule(q, (-.022, WAIST - .01, kz), (-.004, .86, kz + .020), .0125, .0140)); belt = np.maximum(belt, step(.004, .001, tails) * T); belt = np.maximum(belt, step(.004, .001, ellipsoid(q, (-.028, WAIST, kz), (.030, .024, .018))) * T)
        for i in range(2): S_, E_, W_ = g.arms[i]; u2 = (W_ - E_) / np.linalg.norm(W_ - E_); t = (P - W_) @ u2; k2 = w == i + 1; plain = np.where(k2, np.maximum(plain, step(-.085, -.081, t)), plain); cordy = np.where(k2, np.maximum(cordy, np.maximum(bump(t + .082, .0042), bump(t + .003, .0036))), cordy)
        a = mix(a, [.120, .020, .024], plain); a = mix(a, [.135, .024, .026], belt); a = a * (.60 + .42 * fbm(P * 28, 4) + .32 * noise(P * 620))[:, None]; tw = .5 + .5 * np.sin((P[:, 0] + P[:, 1] * 1.3 + P[:, 2]) * 760); a = mix(a, np.where((tw > .5)[:, None], V(.66, .56, .36), V(.20, .030, .030)), cordy * .92); c[k] = a * (.16 + .84 * np.maximum(ao[k], 0) ** 1.2)[:, None] * clamp(.45 + .6 * cav[k], .3, 1.1)[:, None]
        k = s == 1; P = p[k]
        if k.any():
            q = g.up(P); shirt = q[:, 1] > 1.02 if g.knees is None else (P[:, 1] > .05) & (q[:, 1] > 1.0); a = np.tile([.34, .36, .37], (len(P), 1)) * (.80 + .2 * np.sin(q[:, 0] * 900))[:, None]; b = np.sin((q[:, 1] - 1.0) * 6.283 / .062); a = mix(a, [.75, .72, .62], step(.0050, .0040, np.hypot(q[:, 0], ((q[:, 1] - 1.0) % .062) - .031)) * (q[:, 2] > 0)); a = mix(a, a * .45, step(.45, .60, fbm(P * 13, 3)) * .8)
            base = .0 if g.knees is None else -.505; sk = P[:, 1] < base + .092; tr = np.tile([.080, .076, .080], (len(P), 1)) * (.7 + .6 * fbm(P * 60, 3))[:, None]; so = np.tile([.235, .225, .205], (len(P), 1)) * (.55 + .5 * np.abs(np.sin(P[:, 1] * 900)) + .3 * noise(P * 400))[:, None]; so = mix(so, so * .40, step(.030, .012, P[:, 1] - base) * .9); toe = step(.115, .130, P[:, 2] - (0 if g.knees is None else g.knees[2] - .05)); so = mix(so, [.13, .055, .045], toe * .8)
            a = np.where(shirt[:, None], a, np.where(sk[:, None], so, tr)); c[k] = a * (.22 + .78 * ao[k])[:, None]; r[k] = np.where(shirt, .75, np.where(sk, .8, .62))
        for i, tone_ in ((2, [.225, .175, .125]), (3, [.30, .19, .10])):
            k = s == i; P = p[k]
            if k.any(): c[k] = np.tile(tone_, (k.sum(), 1)) * (.55 + .5 * fbm(P * 36, 4) + .25 * noise(P * 600))[:, None] * (.22 + .78 * ao[k])[:, None]; r[k] = .9 if i == 2 else .45
        return np.clip(c * tone * 1.35, 0, .95), r, np.zeros(len(p))
    bake(name, sh, size, paint, fine, ao_scale=1.6, detail=1.0, **k_)

REST = [((.196, 1.405, -.012), (.252, 1.130, -.030), (.262, .905, .045)), ((-.196, 1.405, -.012), (-.252, 1.130, -.030), (-.262, .905, .045))]
# The one that moves: his arms held away from him, so that they can go anywhere from there. The bones are put in by `rig`
def _open(sx): S_ = V(.196 * sx, 1.405, -.012); E_ = S_ + .281 * V(sx * np.sin(.70), -np.cos(.70), -.03); W_ = E_ + .237 * V(sx * np.sin(.62), -np.cos(.62), .10); return (tuple(S_), tuple(E_), tuple(W_))
OPEN_ARMS = [_open(1), _open(-1)]; BODY = Gown(OPEN_ARMS)
HANG = Gown([((.150, 1.415, .0), (.196, 1.120, .010), (.206, .840, .012)), ((-.150, 1.415, .0), (-.192, 1.120, .012), (-.200, .846, .010))], FLAT, body=False)
SIT = Gown([((.196, .465, .030), (.262, .200, .090), (.150, .175, .315)), ((-.196, .465, .030), (-.262, .200, .090), (-.150, .175, .315))], knees=(.135, .075, .47), slump=.075, bend=.06)
BONES = [dict(n='hips', p=-1, a=(0, .80, -.010)), dict(n='spine', p=0, a=(0, .96, -.010)), dict(n='chest', p=1, a=(0, 1.14, -.012))]
for _k, _sx in (('l', 1), ('r', -1)): _i = len(BONES); _q = _open(_sx); BONES += [dict(n='arm_' + _k, p=2, a=_q[0]), dict(n='fore_' + _k, p=_i, a=_q[1]), dict(n='cuff_' + _k, p=_i + 1, a=_q[1])]
for _k, _sx in (('l', 1), ('r', -1)): _i = len(BONES); BONES += [dict(n='leg_' + _k, p=0, a=(.088 * _sx, .84, -.010)), dict(n='shin_' + _k, p=_i, a=(.090 * _sx, .48, -.010)), dict(n='foot_' + _k, p=_i + 1, a=(.092 * _sx, .09, -.018))]
def rig(p, bones, sid):
    """Which bones have hold of it. It only depends on where it is, so the seams of the texture stay closed."""
    y = p[:, 1]; w = np.zeros((len(p), len(bones))); w[:, 2] = step(.95, 1.17, y); w[:, 0] = step(.99, .80, y); w[:, 1] = 1 - w[:, 2] - w[:, 0] * (1 - w[:, 2]); w[:, 0] *= 1 - w[:, 2]
    for i, q in enumerate(OPEN_ARMS):
        S_, E_, W_ = [V(*k) for k in q]; e1, h1, L1, u1 = seg(p, S_, E_); e2, h2, L2, u2 = seg(p, E_, W_); t = (p - S_) @ u1; e = np.minimum(length(e1), length(e2)); a = step(-.03, .10, t) * step(.142, .088, e); a[t > .20] = step(.150, .100, e)[t > .20]
        m = (u1 + u2) / np.linalg.norm(u1 + u2); f = step(-.045, .045, (p - E_) @ m); c = step(.20, .85, (p - E_) @ u2 / L2); w *= (1 - a)[:, None]; b = 3 + 3 * i; w[:, b] = a * (1 - f); w[:, b + 1] = a * f * (1 - c); w[:, b + 2] = a * f * c
    cloth = sid == 0; own = np.where(cloth, .80, 1.) * step(.88, .60, y) * w[:, 0]; side = np.where(cloth, step(-.060, .060, p[:, 0]), p[:, 0] > 0)
    knee = step(.54, .42, y) * np.where(cloth, .45, 1.); ankle = step(.125, .075, y) * ~cloth; w[:, 0] -= own
    for i, k in ((0, side), (1, 1 - side)): b = 9 + 3 * i; w[:, b] = own * k * (1 - knee); w[:, b + 1] = own * k * knee * (1 - ankle); w[:, b + 2] = own * k * knee * ankle
    ix = np.argsort(-w, 1)[:, :4]; q = np.take_along_axis(w, ix, 1); return ix, q / q.sum(1, keepdims=True)
def body(): gown('him_body', BODY, (-.70, -.005, -.26), (.70, 1.54, .28), 14000, size=2048, bones=BONES, weights=rig)
SEAT = [dict(n='hips', p=-1, a=(0, .05, 0)), dict(n='chest', p=0, a=(0, .16, .005))]
def seat(p, bones, sid): c = step(.10, .40, p[:, 1]) * step(.30, .16, p[:, 2]); z = np.zeros(len(p)); return np.tile([1, 0, 0, 0], (len(p), 1)), np.stack([c, 1 - c, z, z], 1)
def sit(): gown('him_sit', SIT, (-.42, -.52, -.26), (.42, .62, .64), 10000, bones=SEAT, weights=seat)
def hung():
    hat = lambda p: grown(hat_sdf)(rx(p - V(0, 1.600, -.010), -.62)); bar = lambda p: np.minimum(smin(capsule(abx(p), (0, 1.462, .0), (.155, 1.420, .0), .0085), capsule(p, (0, 1.46, 0), (0, 1.52, 0), .003), .004), np.abs(np.hypot(np.hypot(p[..., 0], p[..., 1] - 1.545) - .024, p[..., 2])) - .0022)
    gown('him_hung', HANG, (-.32, .27, -.13), (.32, 1.54, .16), 7500, more=((2, hat, (-.23, 1.44, -.26), (.23, 1.84, .24), .0034, 3200), (3, bar, (-.17, 1.40, -.02), (.17, 1.59, .02), .0022, 700)))

if __name__ == '__main__':
    for k in sys.argv[1:] or ['head', 'hung', 'body', 'sit']: globals()[k]()
