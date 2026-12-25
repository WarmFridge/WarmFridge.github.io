#!/usr/bin/env python3
"""People you see without a mask, close enough to touch. Usage: python3 tools/build_people.py [farmer_head farmer_body farmer_hair]
Everybody is sculpted in the same T-pose and to the same measurements as the doctors' gown (1.78 m, facing +z), so core/figure.gd can move them all.
Colour sheets: _a skin and cloth, _b the same after the birds, _r occlusion, roughness, and what it is made of (0 cloth, .5 rubber and metal, 1 skin)."""
import os, sys
import numpy as np
from sculpt import *
import build_morgue_models as M
from build_morgue_models import head_sdf, brows, hand_sdf, hand_fine, nail_mask, to_hand, from_hand, chain, F, J, SH, EL, WR, EYE
def mix(a, b, w): return a * (1 - np.clip(w, 0, 1)[:, None]) + np.asarray(b, float) * np.clip(w, 0, 1)[:, None]
def step(a, b, x): t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def bump(d, w): return np.exp(-(d / w) ** 2)
def abx(p): q = p.copy(); q[..., 0] = np.abs(q[..., 0]); return q
def line(p, a, b): return capsule(p, a, b, 0.0, 0.0)
def lines(p, w): return bump(noise(p) - .5, w)                          # thin wandering lines

# ---------------------------------------------------------------- a face
# Drawn a little larger than life, the way a face is carved for the back row: big eyes, big teeth, deep lines. The colour does as much as the shape.
E = V(.0345, .0095, .0718); BALL = .0158
MOUTH = -.0680
def mouth_y(x): return MOUTH - 1.3 * x ** 2 + .0010 * np.cos(x * 240) + .05 * x
def arc(q, r, squash=1.12): return np.abs(length((q - E) / V(squash, 1, 1)) - r)
def face_sdf(p, cords=True):
    p = p + np.stack([.0012 * np.sin(p[..., 1] * 31 + 1), .010 * p[..., 0], 0 * p[..., 0]], -1); q = abx(p); y, z = p[..., 1], p[..., 2]                      # nobody is the same on both sides
    d = ellipsoid(p, (0, .045, -.016), (.0760, .0860, .0970)); d = smin(d, ellipsoid(p, (0, -.022, .026), (.0580, .0850, .0600)), .03); d = smin(d, capsule(q, (.0555, -.043, .002), (.020, -.106, .060), .0155, .0165), .024)
    d = smin(d, sphere(p, (0, -.110, .0700), .0185), .016); d = d + .0010 * bump(line(p, (0, -.104, .0900), (0, -.118, .0890)), .0030)                                          # a chin of her own
    d = smin(d, ellipsoid(rot(q, (.045, -.017, .060), 'z', -.45), (.045, -.017, .060), (.0200, .0118, .0170)), .022); d = smax(d, -ellipsoid(q, (.0560, -.0580, .0660), (.0150, .0260, .0150)), .020)                  # cheekbones, and the hollows under them
    d = smin(d, capsule(q, (.0100, .0310, .0885), (.0330, .0385, .0830), .0086, .0092), .011); d = smin(d, capsule(q, (.0330, .0385, .0830), (.0560, .0260, .0600), .0092, .0088), .012)
    d = smin(d, ellipsoid(p, (0, -.063, .0735), (.0315, .0300, .0245)), .016)                                                                                                       # where the teeth are
    d = smax(d, -ellipsoid(q, (E[0], E[1] - .001, .0960), (.0215, .0145, .0180)), .010)                                                                                                 # sockets, then what sits in them
    d = smin(d, ellipsoid(q, (.0345, -.0110, .0770), (.0150, .0055, .0062)), .0060); d = smax(d, -sphere(q, E, BALL + .0014), .0026)
    n = smin(capsule(p, (0, .0260, .0860), (0, .0040, .1010), .0066, .0088), capsule(p, (0, .0040, .1010), (0, -.0300, .1140), .0084, .0088), .006); n = smin(n, ellipsoid(p, (0, -.0335, .1130), (.0098, .0088, .0092)), .007); n = smin(n, ellipsoid(q, (.0135, -.0318, .0990), (.0072, .0078, .0125)), .0082); d = smin(d, n, .0105)
    d = smax(d, -ellipsoid(q, (.0068, -.0402, .1040), (.0040, .0062, .0066)), .0018); d = d + .0010 * bump(line(q, (.0135, -.0230, .1030), (.0215, -.0300, .0960)), .0020) + .0013 * bump(line(p, (0, -.0455, .1080), (0, -.0560, .1050)), .0028)
    up = smin(capsule(q, (.0045, -.0625, .1005), (.0262, -.0682, .0860), .0042, .0014), capsule(p, (-.0045, -.0632, .1003), (.0045, -.0632, .1003), .0036), .003); low = smin(capsule(p, (-.0095, -.0742, .0975), (.0095, -.0742, .0975), .0050), capsule(q, (.0095, -.0742, .0975), (.0240, -.0702, .0868), .0050, .0016), .003); d = smin(d, up, .0045); d = smin(d, low, .0045)
    d = smax(d, -ellipsoid(p, (0, -.0690, .0680), (.0250, .0165, .0255)), .002); d = smax(d, -np.maximum(np.maximum(np.abs(y - mouth_y(p[..., 0])) - .0012, q[..., 0] - .0262), .074 - z), .0012)
    # what sixty years outdoors does
    nl = np.minimum(line(q, (.0190, -.0290, .0980), (.0315, -.0560, .0840)), line(q, (.0315, -.0560, .0840), (.0345, -.0740, .0760))); d = d + .0034 * bump(nl, .0028) - .0016 * bump(nl - .0075, .0045) * step(.019, .028, q[..., 0]) + .0020 * bump(line(q, (.0290, -.0760, .0790), (.0275, -.0990, .0690)), .0022)
    low_ = step(E[1] + .002, E[1] - .006, y) * (z > .055); d = d + .0017 * bump(arc(q, .0232), .0015) * low_ + .0011 * bump(arc(q, .0282, 1.2), .0016) * low_ + .0016 * bump(arc(q, .0205), .0013) * step(E[1] + .004, E[1] + .010, y) * (z > .06)
    for k in (.85, .30, -.25, -.80): d = d + .0013 * bump(line(q, (.0535, E[1] - .001 + .002 * k, .0620), (.0700, E[1] + .0130 * k, .0450)), .0011)
    for i, (h, l) in enumerate(((.0500, .036), (.0580, .042), (.0665, .036), (.0740, .026))): d = d + .0015 * bump(y - h - .0030 * np.cos(p[..., 0] * 75 + i * 2) + .0014 * np.sin(p[..., 0] * 190 + i), .0013) * step(l + .012, l - .008, q[..., 0]) * (z > .04)
    d = d + .0018 * bump(line(q, (.0050, .0260, .0985), (.0068, .0430, .0920)), .0015) + .0011 * bump(p[..., 1] - .0245, .0014) * step(.009, .005, q[..., 0]) * (z > .08)
    for a, b in (((.0570, -.0300, .0520), (.0460, -.0780, .0560)), ((.0620, -.0360, .0420), (.0520, -.0820, .0440))): d = d + .0013 * bump(line(q, a, b), .0020)
    nk = smin(capsule(p, (0, -.050, -.022), (0, -.20, -.040), .0520, .0570), capsule(q, (.052, -.060, -.030), (.016, -.190, .014), .0088, .0100), .010); nk = smin(nk, capsule(q, (.0075, -.122, .050), (.0100, -.180, .012), .0045, .0060), .012) if cords else nk; d = smin(d, nk, .026)
    for i, h in enumerate((-.128, -.143, -.158, -.171)): d = d + .0013 * bump(y - h - .16 * (q[..., 0] - .02) * (1 if i % 2 else -.7) - .003 * np.sin(p[..., 0] * 70 + i), .0018) * step(-.01, .03, z)
    return d
_t = np.random.RandomState(12); TW = _t.uniform(-1, 1, (2, 24, 4))
def teeth_sdf(p, part=None):
    """Two rows with a gap in them, the gums, and a tongue."""
    x, y, z = p[..., 0], p[..., 1], p[..., 2] - .0575; a = np.arctan2(x, z); r = np.hypot(x, z * .94); out = []
    for k, (R_, yc, hh, st) in enumerate(((.0290, -.0612, .0060, .235), (.0268, -.0752, .0050, .225))):
        i = np.clip(np.floor(a / st + .5), -8, 8).astype(int); j = i + 8; da = a - i * st; w = r - R_ - TW[k, j, 0] * .0007; u = da * R_ - TW[k, j, 3] * .0004; v = y - yc - TW[k, j, 1] * .0007; hw = .00325 + TW[k, j, 2] * .00025 - .0006 * np.clip(v / hh, -1, 1) * (1 if k == 0 else -1); t = smax(smax(np.abs(w) - .0023, np.abs(u) - hw, .0014), np.abs(v) - hh, .0022); t = np.where((k == 0) & (i == 2), 1., t); out.append(t)
        out.append(smax(np.abs(r - R_) - .0034 - .0006 * np.cos(da / st * 6.283), np.abs(y - yc - (.0074 if k == 0 else -.0070)) - .0044 + .0012 * np.cos(da / st * 6.283), .003))
    tongue = ellipsoid(p, (0, -.0795, .064), (.0160, .0056, .0245)) + .0012 * bump(x, .0022); f = .067 - p[..., 2]
    if part: return np.minimum(out[0], out[2]), np.minimum(out[1], out[3]), tongue
    return np.minimum(smax(np.min(np.stack(out), 0), f, .001), tongue)
FRONT = ((-.14, -.11, -.05, .0, .05, .10, .14), (.070, .058, .034, .026, .040, .056, .056))
def scarf_sdf(p):
    q = abx(p); y, z = p[..., 1], p[..., 2]; d = ellipsoid(p, (0, .046, -.017), (.0840, .0935, .1080)); d = smin(d, ellipsoid(p, (0, -.050, -.004), (.0760, .0860, .0820)), .03); d = smin(d, ellipsoid(p, (0, -.108, -.052), (.070, .105, .042)), .035)
    k = p - V(0, -.133, .064); L = length(k); a = np.arctan2(q[..., 0], k[..., 1] + .02); d = d + .0062 * np.exp(-(L / .11) ** 2) * np.sin(a * 21 + 4 * noise(p * 22)) + (fbm(p * V(20, 11, 20), 3) - .45) * .012 + .0042 * np.sin((y + .62 * z + .012 * np.sin(p[..., 0] * 50)) * 120 + 5 * noise(p * 15)) * step(.03, -.05, z) + .0030 * bump(np.sin((y - .9 * z) * 60 + 3 * noise(p * 12)), .25) * step(.02, .08, y)
    edge = np.interp(y, *FRONT) + .0030 * np.sin(y * 120 + 5 * noise(p * 26)); d = smax(d, z - edge, .0035) - .0020 * bump(z - edge + .005, .0024); knot = ellipsoid(p, (0, -.133, .068), (.0185, .0135, .0130)) + .0020 * np.sin(p[..., 0] * 330 + p[..., 1] * 240); tails = np.full(p.shape[:-1], 1.)
    for s, x, l in ((1, .036, .080), (-1, .024, .100)):
        u = V(s * x, -l, .010); u0 = np.linalg.norm(u); u = u / u0; r = p - V(s * .006, -.135, .076); h = clamp(r @ u, 0, u0); e = r - h[..., None] * u; tails = np.minimum(tails, smax(np.abs(e[..., 2] - .0060 * np.sin(e[..., 0] * 210 + h * 50 + s)) - .0019, np.abs(e[..., 0]) - (.0070 + .24 * h), .002) + np.maximum(np.abs(e[..., 1]) - .02, 0))
    return smin(smin(d, knot, .006), tails, .003)
def curve(f, p, n, h):
    """How hollow and how proud the surface is here, on a scale of h."""
    b = chunked(f, p); return clamp(1 - (chunked(f, p + n * h) - b) / h, 0, 2), clamp(1 + (chunked(f, p - n * h) - b) / h, 0, 2)
def brow(v):
    q = abx(v); return clamp(1.45 - np.minimum(line(q, (.0110, .0335, .0960), (.0330, .0425, .0900)), line(q, (.0330, .0425, .0900), (.0560, .0290, .0680))) / .0062, 0, 1)
def skin_fine(p):
    """Pores, and the creases skin is made of."""
    front = step(.080, .055, np.abs(p[..., 0])) * step(.0, .05, p[..., 2]); d = (noise(p * 1700) - .5) * .00009 + (noise(p * 3300) - .5) * .00004
    d = d + .00012 * lines(p * V(260, 90, 200) + 3, .06) * front + .00030 * lines(p * V(80, 420, 80) + 5, .05) * step(.030, .050, p[..., 1]) + .00022 * lines(p * V(60, 330, 60) + 7, .06) * step(-.10, -.13, p[..., 1])
    m = bump(p[..., 1] - MOUTH, .014) * step(.036, .024, np.abs(p[..., 0])) * step(.075, .085, p[..., 2]); return d + m * .00030 * np.maximum(np.sin(p[..., 0] * 2600 + 6 * noise(p * 260)), 0)
def skin_paint(p, n, f, seed):
    """Worked over like a canvas: warm and cold patches first, then broken veins, spots and stains, dark in every hollow and light on every edge."""
    e = abx(p); y, z = p[:, 1], p[:, 2]; big, mid, hi = fbm(p * 26 + seed, 3), fbm(p * 120 + seed, 3), noise(p * 800); near = lambda c, r, k=(1, 1, 1): np.exp(-(length((e - V(*c)) * V(*k)) / r) ** 2); w = .55 + 1.0 * (mid - .1)
    c = np.tile([.880, .695, .570], (len(p), 1)); c = mix(c, [.850, .715, .490], step(.03, .07, y) * .55); c = mix(c, [.600, .560, .540], near((0, -.075, .080), .040, (1, .9, 1)) * .34 + near((.050, -.070, .055), .026) * .36)
    c = mix(c, [.760, .325, .245], np.clip(near((0, -.028, .114), .021) * .78 + near((.050, -.016, .064), .025) * .74 + near((.082, -.004, -.012), .030) * .5 + near((0, -.108, .084), .017) * .40 + near((.0, .034, .092), .010) * .28, 0, .9) * w)
    c = mix(c, [.470, .255, .290], near(tuple(E + V(-.001, .000, .008)), .0245, (1, 1.08, .7)) * .72 * (.75 + .5 * big)); c = mix(c, [.560, .175, .150], bump(length(e - E) - BALL - .0012, .0030) * .75 + bump(arc(e, .0232), .0022) * (y < E[1]) * .35)
    c = c * (1 + (big - .45) * .38 + (mid - .45) * .26 + (hi - .5) * .08)[:, None]; red = np.clip(near((.050, -.016, .066), .030) * 1.5 + near((0, -.028, .112), .022) * 1.3, 0, 1); c = mix(c, [.50, .055, .060], lines(p * V(210, 210, 210) + seed, .022) * red * .70); c = mix(c, [.36, .39, .46], lines(p * V(56, 56, 56) + 2, .020) * step(.045, .060, e[:, 0]) * step(-.01, .02, y) * .55)
    sp = clamp((noise(p * 165 + seed) - .77) * 9, 0, 1) * clamp((fbm(p * 34, 2) - .27) * 4, 0, 1); c = mix(c, [.300, .155, .085], sp * .80); c = mix(c, [.38, .21, .12], clamp((noise(p * 420 + 4) - .80) * 8, 0, 1) * clamp(red + .25, 0, 1) * .55)
    m = step(.0082, .0036, np.abs(y - mouth_y(p[:, 0]) + .0008) - .0012) * step(.0285, .0225, e[:, 0]) * step(.082, .088, z); c = mix(c, np.array([.500, .205, .195]) * (.7 + .6 * mid)[:, None], m * .85)
    lo, hi_ = curve(f, p, n, .0042); lo2, hi2 = curve(f, p, n, .0016); c = mix(c, [.300, .120, .100], np.clip(lo * .95 - .06, 0, .74) * (.75 + .5 * mid)); c = mix(c, [.075, .022, .020], np.clip(lo2 * 1.7 - .16, 0, .85)); c = mix(c, [.965, .835, .715], np.clip(hi_ * .95 - .10, 0, .50) * (.6 + .6 * big) + np.clip(hi2 * .9 - .12, 0, .30))
    ins = np.maximum(step(.0022, .0009, np.abs(ellipsoid(p, (0, -.0690, .0680), (.0250, .0165, .0255)))) * step(.0950, .0920, z), step(.0024, .0014, np.abs(y - mouth_y(p[:, 0]) + .010 * p[:, 0])) * step(.0275, .0255, e[:, 0]) * step(.0985, .0950, z) * (z > .07)); return mix(c, [.200, .035, .035], ins), m, ins
def gore(p):
    """What beaks do to a face: the eyes first, then down it."""
    a = abx(p); r = length((a - E) * V(1, 1, .6)); w = step(.034, .014, r + .012 * fbm(p * 80, 3)); wob = .0045 * np.sin(p[:, 1] * 110 + 3 * p[:, 0] / .03) + .005 * (noise(p * 60) - .5); run = np.zeros(len(p))
    for k, (x, l, th) in enumerate(((.027, -.110, .0045), (.0350, -.128, .0060), (.043, -.080, .0034), (.031, -.17, .0028))): run = np.maximum(run, bump(a[:, 0] - x - wob * (1 if k % 2 else -1) - .05 * np.maximum(-p[:, 1] - .05, 0) * (k - 1), th * (.6 + .8 * noise(p * V(60, 160, 60) + k))) * step(E[1] + .004, E[1] - .006, p[:, 1]) * step(l, l + .02, p[:, 1]))
    cuts = np.zeros(len(p)); rim = np.zeros(len(p)); g = np.random.RandomState(8)
    for _ in range(38): c = V(g.uniform(-.060, .060), g.uniform(-.115, .070), .075); d = rot(p - c, (0, 0, 0), 'z', g.uniform(-1.5, 1.5)); L, t = g.uniform(.005, .014), g.uniform(.0011, .0021); cuts = np.maximum(cuts, bump(d[:, 0] + .0012 * np.sin(d[:, 1] * 400), t) * bump(d[:, 1], L)); rim = np.maximum(rim, bump(d[:, 0], t * 2.4) * bump(d[:, 1], L * 1.15))
    front = step(-.01, .03, p[:, 2]); return np.clip(np.maximum(w, run * .97), 0, 1) * front, cuts * front, rim * front

def flowers(p):
    u = np.stack([np.arctan2(p[:, 0], p[:, 2] + .02) * .085, p[:, 1]], -1); cell = u / .0215; i = np.floor(cell); f = cell - i - .5; h = np.sin(i[:, 0] * 12.9898 + i[:, 1] * 78.233) * 43758.5453; h = h - np.floor(h); f = f - np.stack([np.sin(h * 40), np.cos(h * 57)], -1) * .14; a = np.arctan2(f[:, 1], f[:, 0]); r = np.hypot(f[:, 0], f[:, 1]); on = h > .22
    k = np.tile([.300, .050, .045], (len(p), 1)); k = mix(k, [.080, .150, .090], step(.06, .02, np.abs(r - .37) + .05 * np.abs(np.sin(a * 1.5 + h * 9))) * (h < .62)); k = mix(k, [.12, .03, .03], step(.36, .30, r - .07 * np.cos(a * 5 + h * 6)) * on * .7); k = mix(k, [.700, .610, .430], step(.31, .27, r - .07 * np.cos(a * 5 + h * 6)) * on); k = mix(k, [.50, .20, .14], step(.20, .08, r) * on * .6); return mix(k, [.720, .440, .070], step(.095, .070, r) * on)
def unburied(v, t, f, deep):
    """Nobody will ever see what is inside something else, so it need not be there."""
    t = t[~(chunked(f, v) < -deep)[t].all(1)]; u, i = np.unique(t, return_inverse=True); return v[u], i.reshape(-1, 3)
def farmer_head():
    sh = []
    for k, f, lo, hi, st, n in ((0, face_sdf, (-.094, -.205, -.13), (.094, .104, .132), .0014, 9200), (1, teeth_sdf, (-.036, -.090, .036), (.036, -.044, .092), .00085, 1900), (2, scarf_sdf, (-.104, -.245, -.150), (.104, .160, .105), .0024, 3800)):
        v, t = mesh_region(f, lo, hi, st, n); v, t = unburied(v, t, *((scarf_sdf, .010) if k == 0 else (face_sdf, .003) if k == 2 else (face_sdf, 1.))); t, nn = orient(f, v, t); sh.append((k, f, v, t, nn))
    def fine(p, k):
        if k == 0: return skin_fine(p)
        if k == 1: return (noise(p * V(900, 260, 900)) - .5) * .00006
        return .00016 * np.sin(p[..., 0] * 2300 + p[..., 2] * 900) * np.sin(p[..., 1] * 2300) + (noise(p * 600) - .5) * .00026
    def paint(p, n, ao, cav, s, bare=False):
        c = np.zeros((len(p), 3)); r = np.full(len(p), .9); mat = np.zeros(len(p)); k = s == 0; q = p[k]
        if k.any():
            a, m, ins = skin_paint(q, n[k], face_sdf, 3.0)
            hb = brow(q); st = np.sin((q[:, 1] - .8 * np.abs(q[:, 0])) * 2100 + 6 * noise(q * 260)); a = mix(a, [.165, .125, .105], np.clip(hb * 1.4 - .25, 0, 1) * .55); a = mix(a, [.520, .480, .430], np.clip(hb * 1.6 - .3, 0, 1) * step(-.1, .7, st) * .85)
            root = step(.060, .076, q[:, 1] + .40 * np.maximum(np.abs(q[:, 0]) - .040, 0) + .010 * (noise(q * V(300, 60, 200)) - .5)) * (q[:, 2] < .110); a = mix(a, np.array([.300, .270, .245]) * (.45 + .9 * noise(q * V(700, 70, 260)))[:, None], root * .92)
            shine = np.exp(-(length((q - V(0, -.028, .116))) / .016) ** 2) + np.exp(-(length(abx(q) - V(.047, -.012, .076)) / .016) ** 2) * .7; c[k] = a * (.26 + .74 * ao[k])[:, None]; r[k] = .56 + .16 * (fbm(q * 140, 3) - .45) - .20 * m - .16 * shine - .3 * ins; mat[k] = 1.
        k = s == 1; q = p[k]
        if k.any():
            t, g, to = teeth_sdf(q, True); w = np.argmin(np.stack([t, g, to]), 0); a = np.tile([.860, .800, .640], (len(q), 1)) * (.72 + .5 * noise(q * V(420, 130, 420)))[:, None]; up = q[:, 1] > MOUTH - .002; root = np.where(up, step(-.0610, -.0555, q[:, 1]), step(-.0755, -.0800, q[:, 1])); a = mix(a, [.460, .310, .150], root * .75); a = mix(a, [.42, .27, .12], step(.52, .75, fbm(q * 150, 3)) * .6); a = mix(a, [.20, .11, .06], clamp((.72 - cav[k]) * 3, 0, .75))
            gu = np.tile([.470, .130, .125], (len(q), 1)) * (.65 + .7 * fbm(q * 260, 3))[:, None]; tg = np.tile([.640, .290, .280], (len(q), 1)) * (.80 + .30 * noise(q * 1500) - .45 * bump(q[:, 0], .0030))[:, None]; tg = mix(tg, [.70, .56, .48], step(.35, .7, fbm(q * 130, 3)) * .4); c[k] = np.where((w == 0)[:, None], a, np.where((w == 1)[:, None], gu, tg)) * (.62 + .38 * ao[k])[:, None]; r[k] = np.where(w == 0, .24, .34); mat[k] = .5
        k = s == 2; q = p[k]
        if k.any():
            a = flowers(q); edge = np.interp(q[:, 1], *FRONT); a = mix(a, [.070, .075, .130], bump(q[:, 2] - edge + .015, .0036)); a = mix(a, [.560, .470, .300], bump(q[:, 2] - edge + .015, .0036) * (np.sin(q[:, 1] * 900) > .2) * .7); lo, hi = curve(scarf_sdf, q, n[k], .006); a = a * (.60 + .75 * fbm(q * 60, 4))[:, None]; a = mix(a, [.035, .008, .010], np.clip(lo * 1.5 - .05, 0, .85)); a = mix(a, a * 1.9 + .05, np.clip(hi * 1.2 - .08, 0, .8)); a = mix(a, [.20, .150, .105], step(.46, .70, fbm(q * 22 + 4, 4)) * .60); c[k] = a * (.30 + .70 * ao[k])[:, None]
        return c, r, mat
    def after(p, n, ao, cav, s):
        c, r, m = paint(p, n, ao, cav, s); k = s == 0; q = p[k]; a = mix(c[k], c[k].mean(1, keepdims=True) * V(1.02, 1.0, .98), np.full(k.sum(), .55)); b, cuts, rim = gore(q); wet = mix(np.tile([.300, .018, .014], (len(q), 1)), [.110, .006, .006], step(.30, .62, fbm(q * 90, 3))) * (.7 + .5 * noise(q * 400))[:, None]
        a = mix(a, [.42, .10, .09], rim * .8); a = a * (1 - b[:, None]) + wet * b[:, None]; a = mix(a, [.150, .008, .008], cuts); sock = step(BALL + .0034, BALL + .0004, length(abx(q) - E)); a = mix(a, np.array([.090, .008, .008]) * (.3 + 1.2 * fbm(q * 200, 3))[:, None], sock); c[k] = a
        k = s == 2; c[k] = mix(c[k], [.120, .008, .007], step(.54, .66, fbm(p[k] * 26 + 9, 4)) * .92); k = s == 1; c[k] = mix(c[k], [.26, .02, .015], .75 * step(.35, .65, noise(p[k] * 240))); return c, r
    bake('farmer_head', sh, 2048, paint, fine, ao_scale=.8, detail=.7, more={'farmer_head_b': after})

def farmer_hair():
    """Grey hair that has got out from under the scarf, in locks and in single hairs, and two untidy eyebrows."""
    from build_mast_models import Geo
    g = Geo(); r = np.random.RandomState(5); sk = lambda p: face_sdf(p[None])[0]; N = [0]
    def on(p, h):
        for _ in range(3): e = 1e-3; f = sk(p); n = np.array([sk(p + e * np.eye(3)[i]) - f for i in range(3)]); n /= np.linalg.norm(n) + 1e-9; p = p - n * (f - h)
        return p, n
    def lock(a, way, L, w, lift, loose, steps=7, bend=.07):
        P = []; q = a; way = way / np.linalg.norm(way); N[0] += 1; u = float(N[0] % 61)
        for k in range(steps):
            f = k / (steps - 1); q2, n = on(q + way * L / (steps - 1), lift + loose * f ** 1.4); way = way * .72 + (q2 - q) / (np.linalg.norm(q2 - q) + 1e-9) * .28 + r.randn(3) * bend; way /= np.linalg.norm(way); P.append((q, n)); q = q2
        rows, uv = [], []
        for k, (q, n) in enumerate(P): f = k / (steps - 1); d = P[min(k + 1, steps - 1)][0] - P[max(k - 1, 0)][0]; x = np.cross(d, n); x *= w * (1 - .96 * f ** 1.7) * (.75 + .5 * min(f * 4, 1)) / (np.linalg.norm(x) + 1e-9); mid = q + n * w * .45 * (1 - f); rows.append([q - x, mid, q + x] if w > .0012 else [q - x, q + x]); uv.append([((u + .1) / 64, f), ((u + .5) / 64, f), ((u + .9) / 64, f)] if w > .0012 else [((u + .1) / 64, f), ((u + .9) / 64, f)])
        g.grid(rows, uv, True)
    def root(): s = 1 if r.rand() < .5 else -1; t = r.rand(); return s, t, V(s * .006, .092, .068) * (1 - t) + V(s * .078, .012, .030) * t + V(0, .012 * np.sin(t * 3.14), 0) + r.randn(3) * .002
    for i in range(74): s, t, a = root(); lock(a, V(s * (.55 * (1 - t) + .1), -.80 - .6 * t, .30 * (1 - t) - .20 * t) + r.randn(3) * .20, r.uniform(.026, .058) * (1.5 if t > .55 else .8), r.uniform(.0022, .0044), .0016 + r.rand() * .0030, .006 if r.rand() < .3 else .001)
    for i in range(230): s, t, a = root(); lock(a, V(s * (.45 * (1 - t) + .1), -.80 - .6 * t, .45 * (1 - t) - .15 * t) + r.randn(3) * .34, r.uniform(.030, .090) * (1.2 if t > .5 else .8), r.uniform(.0004, .0008), .0022 + r.rand() * .0030, .016 if r.rand() < .16 else .002, 9, .030)
    for s in (1, -1):
        for i in range(120): t = (i + r.rand()) / 120; a = (V(.0105, .0325, .0960) * (1 - t * 2) + V(.0330, .0420, .0905) * t * 2 if t < .5 else V(.0330, .0420, .0905) * (2 - t * 2) + V(.0545, .0300, .0690) * (t * 2 - 1)) * V(s, 1, 1) + V(0, r.uniform(-.0034, .0030), 0); lock(a, V(s * (.45 + .6 * t), .75 - 1.25 * t, .30) + r.randn(3) * .22, r.uniform(.0085, .0190), r.uniform(.00026, .00050), .0005, .0045, 5, .08)
    g.save('farmer_hair')

# ---------------------------------------------------------------- a body in working clothes
HS = 1.10
def hnd(p): return to_hand(p) / HS
def fh(j): return from_hand(tuple(np.asarray(j) * HS))
HIP, KNEE, ANK, TOE = (.095, .930, .0), (.102, .500, .012), (.108, .085, -.012), (.112, .035, .125)
PLACKET = -.016; SKIN = [.690, .490, .385]
def quilt(p):
    """Diamonds, puffed up between the stitches. Returns how high, and how near a stitch line."""
    out = step(.195, .235, np.abs(p[..., 0])) * step(1.30, 1.34, p[..., 1]); ub, vb = np.arctan2(p[..., 0], p[..., 2]) * .185, p[..., 1]; ua, va = np.arctan2(p[..., 2] + .02, p[..., 1] - 1.445) * .062, np.abs(p[..., 0])
    def dia(u, v): a, b = np.abs(np.sin(np.pi * (u + v) / .062)), np.abs(np.sin(np.pi * (u - v) / .062)); return np.sqrt(np.sqrt(a * b + 1e-9)), np.minimum(a, b)
    A, B = dia(ub, vb), dia(ua, va); return A[0] * (1 - out) + B[0] * out, A[1] * (1 - out) + B[1] * out
def plain(p):
    """Where the coat is not quilted: front edge, pockets, cuffs, hem."""
    f = step(.02, .06, p[..., 2]); a = np.abs(p[..., 0]); pl = step(.036, .030, np.abs(p[..., 0] - PLACKET)) * f; po = step(.004, -.004, np.maximum(np.abs(a - .112) - .058, np.abs(p[..., 1] - .868) - .062)) * f; cu = step(.655, .662, a); hem = step(.722, .714, p[..., 1]); pa = step(.003, -.002, patches(p)[0]); return np.maximum(np.maximum(np.maximum(pl, po), np.maximum(cu, hem)), pa), pl, po
PATCH = ((.108, 1.262, .046, .040, .10, 1), (-.120, 1.150, .036, .046, -.14, 1), (.470, .85, .056, .038, .06, 2), (-.455, 1.0, .050, .040, -.08, 2), (.075, 1.32, .060, .050, .05, 3))
def patches(p):
    """How far inside a patch (negative is inside), which one, and where its stitches are."""
    x, y, z = p[..., 0], p[..., 1], p[..., 2]; best = np.full(p.shape[:-1], 1.); who = np.zeros(p.shape[:-1], int); sew = np.zeros(p.shape[:-1])
    for i, (cx, cy, hu, hv, an, kind) in enumerate(PATCH):
        if kind == 2: a, b, ok = x - cx, np.arctan2(z + .02, y - 1.445) * .062 - cy * .062, True
        else: a, b, ok = (x - cx if kind == 1 else -x - cx), y - cy, (z > .03 if kind == 1 else z < -.04) & (np.abs(x) < .20)
        u, v = a * np.cos(an) + b * np.sin(an), b * np.cos(an) - a * np.sin(an); eu, ev = np.abs(u) - hu - .0015 * np.sin(v * 300 + i), np.abs(v) - hv - .0015 * np.sin(u * 280 + i); e = np.where(ok, np.maximum(eu, ev), 1.); t = np.where(eu > ev, v, u) / .0125 + .5; w = t - np.floor(t) - .5; st = step(.0088, .0070, np.abs(e + .0005)) * step(.150, .105, np.abs(w + .10 * np.sin(np.floor(t) * 4.1) + e * 14 * np.sin(np.floor(t) * 2.3))); who = np.where(e < best, i, who); best = np.minimum(best, e); sew = np.maximum(sew, st)
    return best, who, sew
STUDS = [1.385 - .098 * i for i in range(7)]
def coat_sdf(p, fine=.55):
    q = abx(p); y, z, x = p[..., 1], p[..., 2], q[..., 0]; d = ellipsoid(p, (0, 1.275, -.010), (.188, .235, .138)); d = smin(d, capsule(p * V(1, 1, 1.22), (0, 1.12, .0), (0, .70, .006), .160, .226), .10); d = smin(d, capsule(q, (.05, 1.452, -.02), SH, .066, .070), .06); d = smin(d, capsule(p, (0, 1.43, -.025), (0, 1.480, -.018), .076, .070), .05)
    arm = smin(capsule(q, SH, EL, .072, .062), capsule(q, EL, WR, .062, .046), .03); fold = np.sin((x + .35 * y + .25 * z) * 88 + 6 * noise(p * 10)) * (.0080 * bump(x - .462, .080) + .0045 * bump(x - .24, .055) + .0035 * bump(x - .63, .05)); d = smin(d, arm + fold, .05)
    belt = 1.045 + .010 * np.sin(p[..., 0] * 9); d = d + .016 * bump(y - belt, .035) * step(.26, .22, x); hang = np.sin(np.arctan2(p[..., 0], z) * 9 + 4 * noise(p * V(4, 1.5, 4))) * .010 * clamp((1.02 - y) / .30, 0, 1); d = d + hang * step(.28, .24, x) + (fbm(p * V(12, 8, 12), 3) - .45) * .020
    k, pl, po = plain(p); h, _ = quilt(p); d = d - .0075 * h * (1 - k) * fine - .0030 * step(.003, -.002, patches(p)[0]) * (1 - pl) * (1 - po); d = d - .0034 * pl - .0045 * po - .0040 * po * step(.886, .892, y); d = d - .0030 * bump(x - .668, .010)
    for s in STUDS: d = np.minimum(d, d * 0 + smax(sphere(p, (PLACKET, s, 0), 0) * 0 + np.hypot(p[..., 0] - PLACKET, y - s) - .0070, d - .0022, .001) + 0) if fine else d
    d = smax(d, .705 - y + .006 * np.sin(p[..., 0] * 22), .006); return smax(d, -capsule(p, (0, 1.47, -.016), (0, 1.62, .012), .060, .066), .006)
def twine_sdf(p):
    a = np.arctan2(p[..., 0], p[..., 2] * 1.18); belt = 1.045 + .010 * np.sin(p[..., 0] * 9); d = coat_sdf(p, .35); r = np.hypot(np.maximum(np.abs(p[..., 1] - belt) - .0020, 0), d - .0022) - .0046; r = np.maximum(r, np.abs(p[..., 0]) - .26)
    k = V(.030, 1.043, .164); knot = np.min(np.stack([sphere(p, k, .0115), capsule(p, k, k + V(.030, -.070, .014), .0044), capsule(p, k + V(.030, -.070, .014), k + V(.026, -.150, .022), .0044, .0040), capsule(p, k, k + V(-.014, -.095, .016), .0044, .0040)]), 0); return np.minimum(r, knot)
def collar_sdf(p):
    c = V(0, 0, -.018); x, z = p[..., 0], p[..., 2] - c[2]; r = np.hypot(x, z * .95); a = np.abs(np.arctan2(x, z)); y = p[..., 1] + .030 * step(.9, 2.6, a) * -1 + .030 * step(1.1, .25, a)
    def seg(r0, y0, r1, y1, t): u, v = r1 - r0, y1 - y0; h = clamp(((r - r0) * u + (y - y0) * v) / (u * u + v * v), 0, 1); return np.hypot(r - r0 - u * h, y - y0 - v * h) - t
    d = smin(seg(.076, 1.470, .070, 1.512, .0055), seg(.070, 1.514, .142, 1.440, .0066), .008); d = smax(d, (.22 - a) * r + .34 * (1.52 - y), .004); return d + (fbm(p * 26, 2) - .4) * .006
def jumper_sdf(p):
    r = np.hypot(p[..., 0], p[..., 2] + .018); a = np.arctan2(p[..., 0], p[..., 2] + .018); d = capsule(p, (0, 1.38, -.022), (0, 1.505, -.016), .070, .0625) - .0024 * np.abs(np.sin(a * 24)); d = smin(d, np.hypot(r - .0600, p[..., 1] - 1.512) - .0095 - .0016 * np.abs(np.sin(a * 24)), .008); return smax(d, 1.40 - p[..., 1], .004)
def legs_sdf(p):
    q = abx(p); y, z = p[..., 1], p[..., 2]; t = smin(capsule(q, HIP, KNEE, .098, .074), capsule(q, KNEE, (.106, .30, .0), .074, .068), .03); t = t + .0075 * np.sin(y * 74 + 5 * noise(p * 13) + 2 * z / .05) * (bump(y - .50, .07) + .9 * bump(y - .405, .045)) + (fbm(p * V(16, 9, 16), 3) - .45) * .016; t = smax(t, .33 - y, .01)
    b = smin(capsule(q, (.106, .385, .004), (.108, .120, -.010), .0800, .0610), ellipsoid(q, (.114, .052, .056), (.0545, .0600, .1320)), .035); b = smin(b, ellipsoid(q, (.108, .055, -.030), (.0440, .0600, .0480)), .02); b = b + .0040 * np.sin(y * 150 + 3 * noise(p * 20)) * bump(y - .125, .035) + (fbm(p * 20, 2) - .4) * .005
    b = b - .0034 * step(.012, .008, np.abs(y - .378)) - .0024 * bump(y - .350, .0028); b = b - .0042 * step(.022, .017, y); b = smax(b, y - .392, .004); b = smax(b, .0 - y, .002); b = np.minimum(b, smax(b - .0035, np.maximum(np.abs(y - .335) - .008, -(q[..., 0] - .12)), .001))
    return np.minimum(t, b)
def farmer_body():
    hand = lambda p: hand_sdf(hnd(abx(p))) * HS; sh = []; full = lambda p: coat_sdf(p, 1.)
    for k, f, lo, hi, st, n in ((0, coat_sdf, (-.30, .68, -.26), (.30, 1.56, .27), .0062, 6200), (0, coat_sdf, (.29, 1.33, -.14), (.72, 1.56, .11), .0050, 2300), (0, coat_sdf, (-.72, 1.33, -.14), (-.29, 1.56, .11), .0050, 2300), (1, collar_sdf, (-.17, 1.38, -.18), (.17, 1.55, .15), .0034, 1500), (2, jumper_sdf, (-.09, 1.39, -.11), (.09, 1.535, .08), .0036, 600),
                                (3, legs_sdf, (-.22, -.01, -.13), (.22, 1.04, .20), .0066, 4000), (4, hand, (.655, 1.375, -.10), (.965, 1.505, .10), .0021, 2500), (4, hand, (-.965, 1.375, -.10), (-.655, 1.505, .10), .0021, 2500), (5, twine_sdf, (-.27, .86, -.22), (.27, 1.08, .24), .0024, 1100)):
        v, t = mesh_region(f, lo, hi, st, n); t, nn = orient(f, v, t); sh.append((k, f, v, t, nn))
    def fine(p, k):
        if k == 0: h, s = quilt(p); o, _, po = plain(p); return -.0062 * h * (1 - o) * .50 - .0022 * patches(p)[2] + (noise(p * V(420, 420, 420)) - .5) * .00026 + (lines(p * V(210, 60, 210), .08) + lines(p * V(60, 230, 60) + 3, .08)) * .00022 * (1 - o) + .0011 * bump(p[..., 1] - .890, .0022) * po + (fbm(p * V(60, 90, 60), 2) - .4) * .0016
        if k == 1: a = np.arctan2(p[..., 0], p[..., 2] + .018); return -.0011 * np.abs(np.sin(a * 46))                                                            # corduroy
        if k == 2: a = np.arctan2(p[..., 0], p[..., 2] + .018); return -.0007 * np.abs(np.sin(p[..., 1] * 620 + 3 * np.abs(np.sin(a * 24))))                        # knitted
        if k == 3: b = step(.40, .388, p[..., 1]); a = np.arctan2(np.abs(p[..., 0]) - .105, p[..., 2]); return (1 - b) * (-.0009 * np.abs(np.sin(a * 58)) + (noise(p * 300) - .5) * .0004) + b * (noise(p * 90) - .5) * .0009
        if k == 4: return hand_fine(hnd(abx(p))) * 1.1
        return -.0009 * np.sin(np.arctan2(p[..., 0], p[..., 2]) * 330 + p[..., 1] * 900)
    def cloth(p, c, f=1., a=.5): return np.tile(c, (len(p), 1)) * (1 - a / 2 + a * (.65 * fbm(p * 26 * f, 4) / .47 + .35 * noise(p * 420)))[:, None]
    def paint(p, n, ao, cav, s):
        q = abx(p); y = p[:, 1]; c = np.zeros((len(p), 3)); r = np.full(len(p), .9); mat = np.zeros(len(p)); g1, g2 = fbm(p * 17 + 2, 4), fbm(p * 60, 3)
        def edges(c, f, k, h, dark, light, a=1.2, b=1.1): lo, hi = curve(f, p[k], n[k], h); c = mix(c, dark, np.clip(lo * a - .06, 0, .9)); return c * (1 + np.clip(hi * b - .05, 0, 1.0)[:, None] * light)
        k = s < 3; u = p[k]
        if k.any():
            h, st = quilt(u); o, pl, po = plain(u); a = cloth(u, [.300, .305, .165], .6, .75); a = mix(a, [.200, .225, .150], step(.40, .66, fbm(u * 7 + 3, 3)) * .6); a = mix(a, [.470, .440, .270], h * (1 - o) * step(.30, .75, g1[k] + .08) * .55); a = mix(a, [.030, .032, .020], bump(st, .20) * (1 - o) * .80); w = (u[:, 0] + u[:, 1] + u[:, 2]) * 430; a = mix(a, [.560, .520, .340], bump(st, .075) * (1 - o) * step(-.1, .3, np.sin(w)) * .85)
            trim = np.maximum(bump(np.abs(u[:, 0] - PLACKET) - .031, .0034) * (u[:, 2] > .02), np.maximum(step(.022, .016, np.abs(u[:, 1] - .704)), step(.688, .692, np.abs(u[:, 0])))); trim = np.maximum(trim, bump(np.maximum(np.abs(np.abs(u[:, 0]) - .112) - .058, np.abs(u[:, 1] - .868) - .062), .0036) * (u[:, 2] > .02)); a = mix(a, np.array([.170, .100, .060]) * (.6 + .8 * g2[k])[:, None], trim)
            pe, who, sew = patches(u); on = step(.0015, -.0015, pe) * (1 - pl) * (1 - po); f = lambda t, m: step(.30, .22, np.abs(np.modf(t / m + 40)[0] - .5)); tart = np.tile([.330, .085, .060], (len(u), 1)); tart = mix(tart, [.070, .090, .110], .75 * f(u[:, 0] + .3 * u[:, 1], .021)); tart = mix(tart, [.070, .090, .110], .55 * f(u[:, 1], .021)); tart = mix(tart, [.70, .56, .22], bump(np.abs(np.modf(u[:, 1] / .021 + 40)[0] - .5), .05) * .8); sack = np.tile([.480, .370, .220], (len(u), 1)) * (.72 + .4 * np.abs(np.sin(u[:, 0] * 1100) * np.sin(u[:, 1] * 1100)))[:, None]; blue = np.tile([.140, .190, .270], (len(u), 1)) * (.7 + .5 * lines(u * V(500, 120, 500), .1))[:, None]
            a = np.where((on > .5)[:, None], np.select([np.isin(who, (0, 3))[:, None], np.isin(who, (1, 4))[:, None]], [tart, sack], blue) * (.55 + .85 * g2[k])[:, None], a); a = mix(a, [.030, .024, .018], bump(pe, .0030) * (1 - pl) * .8); a = mix(a, [.780, .690, .480], sew * (1 - pl) * (1 - po))
            stud = np.min(np.stack([np.hypot(u[:, 0] - PLACKET, u[:, 1] - t) for t in STUDS]), 0); met = step(.0078, .0062, stud) * (u[:, 2] > .02); a = mix(a, [.02, .02, .015], step(.0125, .0080, stud) * (u[:, 2] > .02) * .7); a = mix(a, [.62, .50, .28], met); mud = step(1.02, .70, u[:, 1]) * step(.40, .64, g1[k]) + step(.45, .70, np.abs(u[:, 0])) * step(.50, .70, fbm(u * 24 + 6, 4)); a = mix(a, np.array([.330, .235, .145]) * (.6 + .8 * g2[k])[:, None], mud * .80); a = mix(a, [.060, .055, .040], step(.56, .72, fbm(u * 9 + 14, 4)) * .55); a = edges(a, coat_sdf, k, .010, [.028, .028, .018], .75); a = mix(a, [.050, .042, .034], step(-.35, -.65, n[k][:, 1]) * step(.735, .720, u[:, 1])); c[k] = a; r[k] = np.where(met > .5, .32, .84); mat[k] = np.where(met > .5, .5, 0.)
        k = s == 3; u = p[k]
        if k.any(): c[k] = edges(cloth(u, [.330, .195, .105], 1., .6) * (.55 + .70 * np.abs(np.sin(np.arctan2(u[:, 0], u[:, 2] + .018) * 46)))[:, None], collar_sdf, k, .005, [.045, .020, .012], .9); r[k] = .95
        k = s == 4; u = p[k]
        if k.any(): c[k] = cloth(u, [.640, .570, .430], 2., .5) * (.45 + .75 * np.abs(np.sin(np.arctan2(u[:, 0], u[:, 2] + .018) * 24)))[:, None]; r[k] = .96
        k = s == 5; u = p[k]
        if k.any():
            w = u[:, 1] < .394; a = cloth(u, [.265, .200, .135], .8, .8) * (.60 + .55 * np.abs(np.sin(np.arctan2(np.abs(u[:, 0]) - .105, u[:, 2]) * 58)))[:, None]; a = mix(a, [.330, .240, .150], step(.72, .42, u[:, 1]) * step(.42, .66, fbm(u * 20, 4)) * .85); b = cloth(u, [.075, .110, .072], 1., .5); b = mix(b, [.30, .33, .25], bump(u[:, 1] - .350, .004) * .7); b = mix(b, [.60, .56, .44], step(.026, .020, u[:, 1]) * .35); dirt = np.clip(step(.22, .02, u[:, 1]) * .9 + step(.40, .05, u[:, 1]) * step(.40, .58, fbm(u * 34, 4)), 0, 1); b = mix(b, np.array([.350, .250, .155]) * (.55 + .9 * g2[k])[:, None], dirt * .92); a = np.where(w[:, None], b, a); c[k] = edges(a, legs_sdf, k, .009, [.022, .018, .014], .8); r[k] = np.where(w, .30 + .56 * dirt, .93); mat[k] = np.where(w, .5, 0.)
        k = (s == 6) | (s == 7); u = p[k]
        if k.any():
            t = hnd(q[k]); red = np.zeros(len(u))
            for nm, j in J.items():
                if 'wrist' in nm or 'metacarpal' in nm: continue
                red = np.maximum(red, clamp(1 - length(t - V(*j)) / .016, 0, 1) * (1 if 'tip' in nm else .85))
            a = np.tile([.860, .675, .550], (len(u), 1)) * (.84 + .60 * (fbm(t * 60, 3) - .42) + .12 * (noise(t * 700) - .5))[:, None]; a = mix(a, [.740, .330, .260], red * .62); a = mix(a, [.42, .47, .54], M.ridge(t * V(62, 62, 34) + .8 * noise(t * 90)[:, None], .035) * clamp(t[:, 1] / .015, 0, 1) * .42); a = mix(a, [.36, .20, .12], clamp((noise(t * 170) - .79) * 9, 0, 1) * .75); a = edges(a, hand, k, .0050, [.300, .110, .090], .22, .95); a = mix(a, [.150, .105, .070], np.clip(clamp((.80 - cav[k]) * 3, 0, .55) + step(.55, .75, fbm(t * 34 + 4, 3)) * .30, 0, 1)); nm = nail_mask(t) * (n[k][:, 1] > .1); a = mix(a, [.80, .66, .52], nm); a = mix(a, [.10, .07, .05], bump(nm - .30, .16) * .8); c[k] = a; r[k] = .56 - .22 * nm; mat[k] = 1.
        k = s == 8; u = p[k]
        if k.any(): a = np.tile([.900, .330, .050], (len(u), 1)) * (.40 + .75 * np.abs(np.sin(np.arctan2(u[:, 0], u[:, 2]) * 165 + u[:, 1] * 450)))[:, None]; c[k] = mix(a, [.30, .22, .14], g2[k] * .5); r[k] = .55; mat[k] = .5
        return c * (.26 + .74 * ao)[:, None], r, mat
    def after(p, n, ao, cav, s):
        c, r, m = paint(p, n, ao, cav, s); q = abx(p); hand = (s == 6) | (s == 7); g = np.random.RandomState(4); wet = mix(np.tile([.300, .018, .014], (len(p), 1)), [.110, .006, .006], step(.30, .62, fbm(p * 60, 3))) * (.6 + .6 * noise(p * 260))[:, None]
        drip = noise(p * V(48, 5, 48)); b = step(.02, .16, step(.40, .02, length((p - V(.02, 1.46, .09)) * V(1.0, .72, .55))) * 1.10 - .42 * drip - .55 * (fbm(p * 24, 4) - .20)); b = np.maximum(b, step(.44, .62, fbm(p * 30 + 5, 4)) * hand); b = np.maximum(b, step(.55, .69, fbm(p * 13 + 9, 4)) * step(.30, .60, q[:, 0]) * ~hand * (s < 3)); b = np.maximum(b, step(.62, .74, fbm(p * 15 + 21, 4)) * (s < 6) * .9)
        tear = np.zeros(len(p)); edge = np.zeros(len(p))
        for _ in range(110): a = g.rand() * 6.283; k = V(np.sin(a) * .19, g.uniform(.80, 1.46), np.cos(a) * .15) if g.rand() < .55 else V(g.choice([-1, 1]) * g.uniform(.22, .66), 1.445 + .055 * np.cos(a), -.02 + .055 * np.sin(a)); L, w = g.uniform(.007, .020), g.uniform(.0025, .0060); d = rot(p - k, (0, 0, 0), 'z', g.uniform(-1.4, 1.4)); v = np.abs(d[:, 0]) / w + (d[:, 1] / L) ** 2 + (d[:, 2] / .03) ** 2 + .7 * noise(p * 260); tear = np.maximum(tear, step(1.25, .95, v)); edge = np.maximum(edge, step(1.9, 1.3, v))
        t = (s < 3).astype(float); c = mix(c, np.array([.76, .72, .62]) * (.5 + .7 * noise(p * 500))[:, None], tear * t * .95); c = mix(c, [.05, .05, .035], np.clip(edge - tear, 0, 1) * t * .7); c = c * (1 - b[:, None] * .94) + wet * b[:, None] * .94; return c, r
    b = []
    def add(nm, p, a, z): b.append({'n': nm, 'p': p, 'a': tuple(a), 'b': tuple(z)}); return len(b) - 1
    hips = add('hips', -1, (0, .95, 0), (0, 1.08, 0)); spine = add('spine', hips, (0, 1.08, 0), (0, 1.25, -.01)); chest = add('chest', spine, (0, 1.25, -.01), (0, 1.45, -.02)); neck = add('neck', chest, (0, 1.46, -.02), (0, 1.54, -.01)); add('head', neck, (0, 1.665, .02), (0, 1.75, .02))
    for s, k in ((1, 'L'), (-1, 'R')):
        m = lambda a: (a[0] * s, a[1], a[2]); cl = add('clav' + k, chest, m((.03, 1.45, -.02)), m((.15, 1.45, -.02))); ua = add('arm' + k, cl, m(SH), m(EL)); fa = add('fore' + k, ua, m(EL), m(WR)); ha = add('hand' + k, fa, m(WR), m(fh((0, 0, -.07))))
        for f in F:
            ch = chain(f); prev = ha
            for i in range(0 if f == 'thumb' else 1, len(ch) - 1): prev = add(f'{f}{i}{k}', prev, m(fh(ch[i])), m(fh(ch[i + 1])))
        th = add('thigh' + k, hips, m(HIP), m(KNEE)); si = add('shin' + k, th, m(KNEE), m(ANK)); add('foot' + k, si, m(ANK), m(TOE))
    def weights(v, bones, sid):
        idx, w = skin(v, bones, .036); i2, w2 = skin(v, bones, .009); hv = np.abs(v[:, 0]) > .70; idx[hv] = i2[hv]; w[hv] = w2[hv]
        names = [x['n'] for x in bones]; leg = sid == 5                                                                     # trousers belong to the legs, and the skirt of the coat follows them only half way
        for want, keep in ((leg, [i for i, x in enumerate(names) if x[:4] in ('hips', 'thig', 'shin', 'foot')]), ((sid == 3) | (sid == 4), [names.index('neck'), names.index('chest')])):
            sub = [bones[i] for i in keep]
            if want.any(): a, c = skin(v[want], sub, .030); a = np.pad(a, ((0, 0), (0, max(0, 4 - a.shape[1]))))[:, :4]; c = np.pad(c, ((0, 0), (0, max(0, 4 - c.shape[1]))))[:, :4]; idx[want] = np.array(keep)[a]; w[want] = c
        skirt = ((sid == 0) | (sid == 8)) & (v[:, 1] < 1.02) & (np.abs(v[:, 0]) < .30); y = v[skirt, 1]; x = v[skirt, 0]; k = clamp((.99 - y) / .26, 0, 1) * .92; left = step(-.09, .09, x); idx[skirt] = np.array([names.index('hips'), names.index('thighL'), names.index('thighR'), names.index('spine')]); up = clamp((y - .94) / .10, 0, 1) * .4; w[skirt] = np.stack([(1 - k) * (1 - up), k * left, k * (1 - left), (1 - k) * up], -1); return idx, w
    bake('farmer_body', sh, 2048, paint, fine, b, .036, 1.1, weights, detail=1.2, more={'farmer_body_b': after})

if __name__ == '__main__':
    for k in sys.argv[1:] or ['farmer_head', 'farmer_hair', 'farmer_body']: globals()[k]()
