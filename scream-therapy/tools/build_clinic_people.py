#!/usr/bin/env python3
"""The faces at the eye clinic that are not behind a mask. Usage: python3 tools/build_clinic_people.py [amory wrap patient]
amory: the man in the photograph on the wall, and in the chair next door. wrap: what is round his eyes now. patient: whoever comes tomorrow.
Colour sheets: amory_head_a is him today; amory_clean_a is him in the photograph, and is only used to take it."""
import sys
import numpy as np
from sculpt import *
from build_people import face_sdf, teeth_sdf, skin_fine, skin_paint, mouth_y, curve, unburied, mix, step, bump, abx, line, lines, E, BALL, MOUTH
BIG = V(1.36, 1.03, 1.16)                                              # everybody's head is a little larger than life, as in core/figure.gd
def grown(f): return lambda p: f(p / BIG) * 1.10
def ear(q):
    p = rot(q, (.0800, -.002, -.016), 'y', -.42); d = ellipsoid(p, (.0830, .000, -.018), (.0062, .0345, .0215)); d = smin(d, ellipsoid(p, (.0815, -.0290, -.010), (.0058, .0110, .0100)), .006); d = smax(d, -ellipsoid(p, (.0895, .003, -.0135), (.0072, .0215, .0125)), .003)
    return smin(d, capsule(p, (.0845, -.010, -.0245), (.0850, .0140, -.0110), .0024, .0020), .0028)
def dome(p): return ellipsoid(p, (0, .043, -.018), (.0775, .0870, .0990))
# ---------------------------------------------------------------- Dr. Amory
def amory_sdf(p):
    p = p * V(.955, 1.0, .985); q = abx(p); d = face_sdf(p); d = smin(d, ellipsoid(q, (.0400, -.0830, .0420), (.0215, .0270, .0300)), .020); d = smin(d, ellipsoid(p, (0, -.1040, .0560), (.0340, .0180, .0310)), .018); d = smin(d, ellipsoid(p, (0, -.1300, .0260), (.0400, .0170, .0360)), .022)
    d = smin(d, ellipsoid(p, (0, -.0290, .1130), (.0135, .0125, .0125)), .006); d = smin(d, dome(p), .012); return smin(d, ear(q), .006)
def strands(p, a, k): return (noise(p * V(*a)) - .5) * k + (noise(p * V(*a) * 2.3 + 4) - .5) * k * .5
def fringe_sdf(p):
    """What is left of his hair: over the ears and round the back."""
    q = abx(p); y, z = p[..., 1], p[..., 2]; top = .040 - .75 * np.maximum(z + .012, 0) + .006 * np.sin(z * 90) ; low = -.040 - .22 * np.maximum(-z - .02, 0); d = face_sdf(p * V(.955, 1, .985)); d = np.minimum(d, dome(p * V(.955, 1, .985))) - .0075 - strands(p + V(0, 0, 0), (430, 60, 340), .0040) - .0022 * np.sin(z * 330 + 6 * noise(p * 30))
    d = smax(d, y - top, .010); d = smax(d, low - y, .010); d = smax(d, z - .026 - .012 * noise(p * 60), .008); d = smax(d, .045 - np.maximum(q[..., 0], -z), .006); return smax(d, -ear(q * V(.955, 1, .985)) + .0015, .002)
def tash_sdf(p):
    q = abx(p); k = capsule(q, (.0020, -.0520, .1080), (.0200, -.0590, .0985), .0082, .0074); k = smin(k, capsule(q, (.0200, -.0590, .0985), (.0345, -.0800, .0790), .0072, .0022), .006); r = rot(q, (.0, -.045, .10), 'z', .55); k = k - strands(r, (900, 90, 300), .0024) - .0007 * np.sin(q[..., 0] * 1500 + 7 * noise(p * 60))
    b = np.minimum(capsule(q, (.0110, .0330, .0970), (.0330, .0440, .0920), .0052, .0064), capsule(q, (.0330, .0440, .0920), (.0580, .0270, .0680), .0064, .0024)) - strands(rot(q, (.03, .04, .09), 'z', -.5), (420, 900, 420), .0032); return np.minimum(k, b)
def shells(P):
    sh = []
    for k, f, lo, hi, st, n, hide in P:
        g = grown(f); v, t = mesh_region(g, tuple(V(*lo) * BIG), tuple(V(*hi) * BIG), st, n)
        if hide: v, t = unburied(v, t, grown(hide[0]), hide[1])
        t, nn = orient(g, v, t); sh.append((k, g, v, t, nn))
    return sh
def hairs(q, tone, k=1.): a = np.tile(tone, (len(q), 1)); return a * (.42 + .75 * noise(q * V(700, 110, 420)) + .35 * noise(q * V(1500, 260, 900)))[:, None] * k
def teeth(q, cav, ao):
    t, g, to = teeth_sdf(q, True); w = np.argmin(np.stack([t, g, to]), 0); a = np.tile([.80, .73, .56], (len(q), 1)) * (.72 + .5 * noise(q * V(420, 130, 420)))[:, None]; gu = np.tile([.42, .13, .12], (len(q), 1)) * (.65 + .7 * fbm(q * 260, 3))[:, None]; tg = np.tile([.58, .27, .26], (len(q), 1)) * (.8 + .3 * noise(q * 1500))[:, None]
    return np.where((w == 0)[:, None], a, np.where((w == 1)[:, None], gu, tg)) * (.62 + .38 * ao)[:, None], np.where(w == 0, .24, .34)
def runs(q):
    """What has come out from under the bandage since this morning, and dried."""
    a = q; r = np.zeros(len(q)); wob = .0032 * np.sin(q[:, 1] * 130 + 2) + .004 * (noise(q * 70) - .5)
    for s, x, l, th in ((1, .030, -.092, .0034), (1, .040, -.062, .0022), (-1, .034, -.118, .0040), (-1, .024, -.070, .0020), (-1, .044, -.084, .0024)): r = np.maximum(r, bump(a[:, 0] - s * (x + wob - .08 * np.maximum(-a[:, 1] - .03, 0)), th * (.6 + .8 * noise(q * V(50, 170, 50) + x * 99))) * step(.0, -.012, a[:, 1]) * step(l, l + .012, a[:, 1]))
    return np.clip(r * step(-.01, .04, a[:, 2]), 0, 1)
def amory():
    sh = shells(((0, amory_sdf, (-.105, -.205, -.13), (.105, .140, .134), .0017, 8200, None), (1, teeth_sdf, (-.036, -.090, .036), (.036, -.044, .092), .0011, 900, (amory_sdf, .004)), (2, fringe_sdf, (-.112, -.060, -.140), (.112, .060, .050), .0019, 2600, (amory_sdf, .004)), (3, tash_sdf, (-.066, -.092, .055), (.066, .060, .128), .0013, 1700, (amory_sdf, .003))))
    def fine(p, k): q = p / BIG; return skin_fine(q) if k == 0 else (noise(q * V(900, 260, 900)) - .5) * .00006 if k == 1 else (noise(q * V(1500, 200, 1100)) - .5) * .0011
    def paint(p, n, ao, cav, s, ill=True):
        P = p / BIG; N = n * BIG; N /= length(N)[:, None]; c = np.zeros((len(p), 3)); r = np.full(len(p), .8); k = s == 0; q = P[k]
        a, m, ins = skin_paint(q, N[k], amory_sdf, 8.0); a = mix(a, a.mean(1, keepdims=True) * V(1.10, .98, .88), np.full(len(q), .35)); top = step(.055, .085, q[:, 1]); a = mix(a, [.86, .66, .52], top * .35); a = mix(a, [.33, .20, .12], clamp((noise(q * 95 + 3) - .70) * 8, 0, 1) * top * .55)
        a = mix(a, [.50, .47, .45], step(.40, .62, noise(q * V(1300, 1300, 1300))) * step(-.045, -.070, q[:, 1]) * step(-.135, -.110, q[:, 1]) * step(.0, .03, q[:, 2]) * .45)      # he has not shaved
        if ill: a = mix(a, a.mean(1, keepdims=True) * V(.98, .96, .94), np.full(len(q), .40)); w = runs(q); a = mix(a, np.array([.155, .022, .012]) * (.6 + .8 * noise(q * 300))[:, None], w * .92); g = np.exp(-(length((abx(q) - E) * V(.8, 1, .5)) / .030) ** 2); a = mix(a, [.27, .10, .13], np.clip(g * 1.1, 0, .8))
        c[k] = a * (.26 + .74 * ao[k])[:, None]; r[k] = .52 + .16 * (fbm(q * 140, 3) - .45) - .18 * m - .3 * ins
        k = s == 1; c[k], r[k] = teeth(P[k], cav[k], ao[k])
        for i, tone in ((2, [.74, .72, .67]), (3, [.80, .77, .70])): k = s == i; q = P[k]; a = hairs(q, tone); a = mix(a, [.52, .40, .22], (step(-.052, -.066, q[:, 1]) * step(.030, .0, np.abs(q[:, 0])) * .55) if i == 3 else np.zeros(len(q))); c[k] = a * (.20 + .80 * ao[k])[:, None] * clamp(.35 + .75 * cav[k], .3, 1.15)[:, None]
        return c, r, np.zeros(len(p))
    bake('amory_head', sh, 1024, paint, fine, ao_scale=.8, detail=.9, more={'amory_clean': lambda *a: paint(*a, ill=False)})
# ---------------------------------------------------------------- the bandage
def under(p):
    q = abx(p); h = ellipsoid(p, (0, .014, -.010), (.0850, .30, .1130)); d = smin(amory_sdf(p) - .0012, h, .014); return smin(d, ellipsoid(q, (.0345, .0105, .0960), (.0230, .0190, .0125)), .012)
LAPS = ((.012, .0175, .02, .05, .0), (.021, .0160, -.10, -.06, .0019), (.006, .0165, .13, .03, .0037))        # middle, half its width, how it slopes back, how it slopes over, how far out
def wrap_sdf(p):
    b = under(p); out = []
    for i, (c, w, a, s, o) in enumerate(LAPS):
        h = p[..., 1] - c - a * (p[..., 2] - .05) - s * p[..., 0]; edge = np.abs(h + .0010 * np.sin(p[..., 0] * 160 + p[..., 2] * 130 + i * 2)) - w
        crease = .0011 * bump(np.sin(h * 260 + 7 * noise(p * 20 + i) + 9 * p[..., 0]), .30) * step(.45, .75, noise(p * 22 + i * 5)); out.append(smax(np.abs(b - .0014 - o - crease) - .0013, edge, .0012) - .0005 * bump(edge + .0016, .0011) + .0010 * (noise(p * 210) - .5) * step(-.004, 0, edge))
    return np.min(np.stack(out), 0)
def wrap():
    sh = shells(((0, wrap_sdf, (-.105, -.045, -.150), (.105, .062, .150), .00125, 5200, (under, .0045)),))
    def weave(q): a = np.arctan2(q[..., 0], q[..., 2]) * .1; return np.sin(a * 5200 + 1.5 * noise(q * 90)) * np.sin(q[..., 1] * 5200 + 1.5 * noise(q * 80 + 5))
    def fine(p, k): q = p / BIG; return .00016 * weave(q) + (noise(q * 800) - .5) * .00016
    def paint(p, n, ao, cav, s):
        q = p / BIG; e = abx(q); front = step(.02, .06, q[:, 2]); c = np.tile([.80, .765, .665], (len(p), 1)) * (.76 + .34 * fbm(q * 34, 4) + .07 * weave(q))[:, None]; g = (e - V(.0345, .0060, .105)) * V(1, .92, .4); left = q[:, 0] > 0; d = length(g) + .016 * (fbm(q * 60 + 7 * left[:, None], 4) - .45) - .004 * left
        c = mix(c, [.62, .49, .23], step(.036, .018, d) * front * .75); c = mix(c, [.36, .10, .045], step(.0265, .0185, d) * front * .85); c = mix(c, np.array([.150, .012, .008]) * (.7 + .6 * noise(q * 240))[:, None], step(.0195, .0120, d) * front * .95); c = mix(c, [.36, .30, .20], step(.50, .74, fbm(q * 22 + 11, 4)) * .5)
        c = mix(c, [.10, .035, .02], clamp((.80 - cav) * 2, 0, .75) * .8); wet = step(.017, .010, d) * front; return c * (.24 + .76 * ao)[:, None], .93 - .55 * wet
    bake('amory_wrap', sh, 1024, paint, fine, ao_scale=.6, detail=.8)
# ---------------------------------------------------------------- tomorrow's patient
def patient_sdf(p):
    q = abx(p); s = p * V(1.045, .985, 1.005); d = face_sdf(s, False); d = smin(d, ellipsoid(q, (.0400, -.0560, .0520), (.0200, .0300, .0250)), .018); return smin(d, dome(p), .010)
def bob_sdf(p):
    q = abx(p); y, z = p[..., 1], p[..., 2]; d = smin(ellipsoid(p, (0, .046, -.020), (.0850, .0960, .1110)), ellipsoid(p, (0, -.045, -.022), (.0900, .0950, .0900)), .030); d = d - strands(p, (260, 40, 200), .0060) - .0030 * np.sin(np.arctan2(p[..., 0], z + .02) * 46 + 4 * noise(p * 24))
    edge = np.interp(y, (-.13, -.08, -.02, .03, .056, .068, .09, .14), (.020, .030, .034, .044, .058, .086, .110, .120)) + .004 * noise(p * V(200, 40, 60)); d = smax(d, z - edge, .006); return smax(d, -.098 - y - .010 * noise(p * V(300, 20, 300)), .008)
def patient():
    sh = shells(((0, patient_sdf, (-.100, -.205, -.13), (.100, .140, .134), .0017, 7800, (bob_sdf, .010)), (1, teeth_sdf, (-.036, -.090, .036), (.036, -.044, .092), .0011, 900, (patient_sdf, .004)), (2, bob_sdf, (-.112, -.115, -.145), (.112, .152, .110), .0024, 3600, (patient_sdf, .004))))
    def fine(p, k): q = p / BIG; return skin_fine(q) if k == 0 else (noise(q * V(900, 260, 900)) - .5) * .00006 if k == 1 else (noise(q * V(1500, 160, 1100)) - .5) * .0010
    def paint(p, n, ao, cav, s):
        P = p / BIG; N = n * BIG; N /= length(N)[:, None]; c = np.zeros((len(p), 3)); r = np.full(len(p), .62); k = s == 0; q = P[k]; a, m, ins = skin_paint(q, N[k], patient_sdf, 21.0); a = mix(a, a * V(.80, .70, .62), np.full(len(q), .8))
        e = abx(q); st = np.minimum(line(e, (.0110, .0345, .0960), (.0330, .0435, .0900)), line(e, (.0330, .0435, .0900), (.0560, .0290, .0680))); a = mix(a, [.060, .036, .026], step(.0044, .0022, st + .0016 * noise(q * V(700, 300, 500))) * .85); c[k] = a * (.26 + .74 * ao[k])[:, None]; r[k] = .50 - .18 * m - .3 * ins
        k = s == 1; c[k], r[k] = teeth(P[k], cav[k], ao[k]); k = s == 2; c[k] = hairs(P[k], [.115, .062, .038], 1.2) * (.22 + .78 * ao[k])[:, None]; r[k] = .46; return c, r, np.zeros(len(p))
    bake('patient_head', sh, 1024, paint, fine, ao_scale=.8, detail=.9)

if __name__ == '__main__':
    for k in sys.argv[1:] or ['amory', 'wrap', 'patient']: globals()[k]()
