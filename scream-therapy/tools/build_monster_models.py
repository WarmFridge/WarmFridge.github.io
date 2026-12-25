#!/usr/bin/env python3
"""What comes up out of the washbasin in "No Vacancy", and the washbasin. One cockroach, as long as your forearm and then some.

Usage: python3 tools/build_monster_models.py [body wing leg foot jaw palp basin shards]
Metres. It faces +z, its feet are below it (-y), and it is one unit long, so the game decides how big it is. The legs, wings, jaws and feelers move, so they are models of their own,
each with its joint at the origin."""
import os, sys
import numpy as np
from sculpt import *

def mix(a, b, w): return a * (1 - w[:, None]) + np.asarray(b) * w[:, None]
def step(a, b, x): t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def lines(p, w): return np.exp(-((noise(p) - .5) / w) ** 2)
def sided(p): q = p.copy(); q[..., 0] = np.abs(q[..., 0]); return q

# ---------------------------------------------------------------- the body: belly plates, chest, the big shield, and the head tucked under it with its face to you
BZ = np.array([-.50, -.44, -.30, -.10, .10, .24, .30]); BX = np.array([.030, .105, .165, .178, .150, .120, .090]); BY = np.array([.018, .036, .055, .066, .070, .062, .050])
HIP = [(.052, -.040, .215), (.060, -.050, .080), (.066, -.052, -.070)]
KNEE = [(.105, -.082, .130), (.125, -.092, -.030), (.140, -.095, -.205)]                # the hips are long plates folded back against the belly
HEAD = V(0, -.058, .335)
def seg(z): f = (.02 - z) / .062; return f, f - np.floor(f)
def body_sdf(p):
    q = sided(p); z = p[..., 2]; rx, ry = np.interp(z, BZ, BX), np.interp(z, BZ, BY)
    d = smax((np.sqrt((p[..., 0] / rx) ** 2 + ((p[..., 1] + .005) / ry) ** 2) - 1) * np.minimum(rx, ry), np.abs(z + .10) - .395, .02)
    f, s = seg(z + .16 * p[..., 0] ** 2 * 4); on = step(.4, -.4, (z - .03) / .04); d = d - on * (.0050 * s - .0040 * step(.90, 1., s)) - on * .0018 * np.cos(s * 6.283)          # each plate laps over the next
    d = smin(d, ellipsoid(p, (0, .006, .225), (.135, .036, .105)), .02)
    g = p - V(0, .022, .270); wx = .196 - .30 * np.maximum(g[..., 2], 0) ** 1.25 * 1.6; e = (np.abs(g[..., 0] / wx) ** 2.3 + np.abs(g[..., 2] / .132) ** 2.3) ** (1 / 2.3)              # the shield: broad behind, thin, and turned up at the lip
    y = g[..., 1] - .040 * (1 - e * e) + .006 * step(.80, 1.05, e) * -1 + .010 * np.exp(-((q[..., 0] - .062) / .030) ** 2 - ((g[..., 2] + .01) / .045) ** 2) + .004 * np.exp(-(p[..., 0] / .006) ** 2); d = np.minimum(d, smax(np.abs(y) * .85 - .0065, (e - 1) * .13, .008))
    for a, k in zip(HIP, KNEE):
        a, k = V(*a), V(*k); u = (k - a) / np.linalg.norm(k - a); d = smin(d, capsule(q, a, a * .3 + k * .7, .030, .026), .006); d = smin(d, sphere(q, k, .021), .008)
    d = smin(d, capsule(p, (0, -.045, .30), HEAD + V(0, .03, -.02), .034, .036), .015); return np.minimum(d, head_sdf(p))
def head_sdf(p):
    """A cockroach's face is a teardrop, hanging down: big eyes round the top, then the plate, the lip, and what is behind the lip."""
    q = sided(p) - HEAD; d = ellipsoid(q, (0, .008, 0), (.078, .066, .038)); d = smin(d, ellipsoid(q, (0, -.040, .006), (.050, .040, .030)), .022)
    d = smin(d, eye_at(q) * .8, .0012)
    d = smax(d, -(sphere(q, (.032, .004, .040), .0135)), .003); d = smin(d, sphere(q, (.032, .004, .034), .0098), .002)                                            # the sockets of the feelers
    d = smin(d, ellipsoid(q, (0, -.070, .015), (.031, .020, .013)), .003)
    d = d + .0030 * np.exp(-((q[..., 1] + .056 - .10 * q[..., 0]) / .0028) ** 2) * step(-.01, .01, q[..., 2]) + .0022 * np.exp(-((q[..., 1] + .030 + .45 * q[..., 0]) / .0026) ** 2) * step(-.01, .01, q[..., 2]) + .0014 * np.exp(-(q[..., 0] / .0018) ** 2) * step(-.02, .0, q[..., 1])
    d = smin(d, capsule(q, (.036, -.040, -.012), (.036, -.074, -.010), .014, .010), .006); return smin(d, ellipsoid(q, (0, -.074, -.018), (.024, .024, .012)), .005)              # cheeks, and the lower lip behind
EYEB = V(.058, .030, .006)
def eye_at(h): m = rot(h, EYEB, 'z', .46) - EYEB; return (length(m / V(.027, .043, .034)) - 1) * .027                                                                                 # wraps round the side
def pits(p, f): return step(.62, .86, noise(p * f))
def body_fine(p, _=0):
    q = sided(p); eye = step(.0012, -.0004, eye_at(q - HEAD))
    hexes = np.sin(p[..., 1] * 1500) * np.sin(p[..., 1] * 750 + p[..., 2] * 1300) * np.sin(p[..., 1] * 750 - p[..., 2] * 1300); wr = np.abs(np.sin(p[..., 2] * 210 + 5 * noise(p * 16)))                       # fine creases across
    return -.0009 * eye * hexes - (1 - eye) * (-.00045 * pits(p, 230) + .0006 * fbm(p * 60, 3) + .0008 * step(.25, .0, wr) * step(.0, -.02, p[..., 1]) - .0005 * lines(p * V(150, 150, 30), .06))
AMBER, RUST, DARK, PALE = V(.46, .220, .075), V(.215, .078, .030), V(.050, .018, .010), V(.62, .42, .22)
def skin(p, n, ao, cav, k=1.):
    c = np.tile(RUST, (len(p), 1)) * (.74 + .60 * fbm(p * 22, 4))[:, None]; c = mix(c, AMBER, step(.45, .75, fbm(p * 9 + 4, 3)) * .5); c = mix(c, DARK, step(.52, .78, fbm(p * 13 + 17, 4)) * .55)
    c = mix(c, DARK * .7, clamp((cav - 1.10) * 5, 0, 1) * .60); c = mix(c, PALE, clamp((.96 - cav) * 4, 0, 1) * .30); dirt = step(.66, .86, fbm(p * 30 + 41, 4)); c = mix(c, [.20, .16, .11], dirt * .28 * k); return c, .13 + .34 * dirt + .10 * noise(p * 55)
def body():
    v, t = mesh_region(body_sdf, (-.20, -.215, -.53), (.20, .11, .44), .0050, 9500); t, n = orient(body_sdf, v, t)
    def paint(p, n, ao, cav, sh):
        c, r = skin(p, n, ao, cav); q = sided(p); f, s = seg(p[:, 2] + .16 * p[:, 0] ** 2 * 4); belly = step(.0, -.02, p[:, 1]) * step(.05, .0, p[:, 2])
        c = mix(c, PALE * .95, belly * step(.06, .70, s) * .62 * (1 - step(.08, .15, q[:, 0]))); c = mix(c, DARK * .5, belly * (step(.80, .97, s) + step(.10, .0, s)) * .92)
        hips = np.min(np.stack([capsule(q, V(*a), V(*a) * .3 + V(*k) * .7, .030, .026) for a, k in zip(HIP, KNEE)]), 0); c = mix(c, AMBER * .95, step(.004, -.001, hips) * step(.0, -.03, p[:, 1]) * .60); c = mix(c, PALE, step(-.001, .005, hips) * step(.016, .006, hips) * step(-.02, -.04, p[:, 1]) * .55)      # pale skin shows between the hips
        g = p - V(0, .022, .270); wx = .196 - .48 * np.maximum(g[:, 2], 0) ** 1.25; e = (np.abs(g[:, 0] / wx) ** 2.3 + np.abs(g[:, 2] / .132) ** 2.3) ** (1 / 2.3); top = step(.004, .012, p[:, 1]) * step(.135, .145, p[:, 2]) * step(.2, .5, n[:, 1])
        c = mix(c, AMBER * 1.25, top * .92); w = (fbm(p * 34, 4) - .5) * .62; m = np.maximum(step(1.08, .86, np.hypot((q[:, 0] - .066) / .070, (g[:, 2] + .004) / .082) + w), step(1.08, .86, np.hypot(q[:, 0] / .046, (g[:, 2] + .062) / .058) + w)); c = mix(c, DARK * .85, top * m * .95); c = mix(c, RUST, top * step(.86, .97, e) * .8)      # amber, with a dark mask
        h = q - HEAD; ey = step(.0010, -.0004, eye_at(h)); face = step(-.014, .0, h[:, 2]) * step(.105, .09, length(h)) * (1 - top)
        c = mix(c, AMBER * .80, face * .75); c = mix(c, DARK, face * step(.018, -.03, h[:, 1]) * step(.026, .0, h[:, 0]) * .55); c = mix(c, PALE * 1.05, face * step(-.050, -.060, h[:, 1]) * .70); c = mix(c, [.80, .60, .34], face * step(.0100, .006, length(h - V(.030, .026, .034))) * .95)          # the two pale spots by the feelers
        c = mix(c, DARK * .4, clamp((cav - 1.14) * 6, 0, 1) * .6); c = mix(c, [.006, .004, .005], ey); r = np.where(ey > .5, .05, r); return c * (.34 + .66 * ao)[:, None], r
    bake('big_body', [(0, body_sdf, v, t, n)], 2048, paint, body_fine, ao_scale=1.5, detail=2)

# ---------------------------------------------------------------- a wing cover. It hinges at the shoulder, lies back along -z, and is thin
def wing_sdf(p):
    z = -p[..., 2]; u = clamp(z / .80, 0, 1); w = .150 * np.sqrt(np.maximum(1 - (np.abs(u - .42) / .60) ** 2.4, .0004)); x = p[..., 0] - .072 + .035 * u; r = x / w
    y = p[..., 1] - (.030 * (1 - r * r) - .030 * u - .010 * np.abs(r) ** 6); d = np.abs(y) * .80 - .0028; return smax(smax(d, (np.abs(r) - 1) * w * .7, .003), np.abs(z - .395) - .395, .003)
def fan(p):
    """Its veins: from the shoulder outwards, with little cross ones between."""
    a = np.arctan2(p[..., 0] - .02, -p[..., 2] + .10); r = np.hypot(p[..., 0] - .02, -p[..., 2] + .10); b = a * 34 + 1.1 * noise(p * V(14, 1, 9)); v = np.abs(np.sin(b)); rib = step(.24, .03, v); c = np.abs(np.sin(r * 95 + 2.5 * noise(p * V(30, 1, 30)) + np.floor(b / np.pi) * 2.1)); return np.maximum(rib, step(.16, .02, c) * step(.12, .3, r) * .6)
def wing():
    v, t = mesh_region(wing_sdf, (-.12, -.06, -.82), (.26, .06, .03), .0042, 1500); t, n = orient(wing_sdf, v, t)
    def paint(p, n, ao, cav, sh):
        f = fan(p); c = np.tile([.235, .098, .042], (len(p), 1)) * (.70 + .65 * fbm(p * V(16, 16, 6), 4))[:, None]; c = mix(c, AMBER * .95, step(.09, .19, p[:, 0]) * .55 + step(.45, .78, -p[:, 2]) * .35); c = mix(c, DARK, f * .72); c = mix(c, PALE, step(.55, .8, fbm(p * 50, 3)) * .10)
        d = step(.62, .84, fbm(p * 24 + 9, 4)); c = mix(c, [.24, .20, .15], d * .5); return c * (.55 + .45 * ao)[:, None], .20 + .34 * d + .12 * noise(p * 60) + .10 * f
    bake('big_wing', [(0, wing_sdf, v, t, n)], 1024, paint, lambda p, _=0: -.0016 * fan(p) - .0005 * fbm(p * 90, 3), ao_scale=.8, detail=2)

# ---------------------------------------------------------------- legs: the thigh and the shin run along +z from the joint, one unit long each
def leg_sdf(p):
    z = p[..., 2]; r = np.interp(z, [0, .06, .30, .80, .95, 1.], [.060, .088, .118, .074, .060, .052]); d = smax((np.sqrt((p[..., 0] / (r * .62)) ** 2 + ((p[..., 1]) / r) ** 2) - 1) * r * .62, np.abs(z - .5) - .5, .03)
    for i, (a, s) in enumerate(((.42, 1), (.56, -1), (.68, 1), (.80, -1), (.90, 1))): d = smin(d, capsule(p, (.022 * s, -.070, a), (.050 * s, -.155 + .015 * i % 2, a + .075), .0125, .0025), .010)
    return smin(d, sphere(p, (0, 0, 1.0), .052), .02)
SPINES = [(k * .083 + .09, (k * 2.399) % 6.283) for k in range(10)]
def shin_sdf(p):
    z = p[..., 2]; r = np.interp(z, [0, .10, .5, .92, 1.], [.044, .050, .043, .046, .038]); d = smax(length(p[..., :2]) - r, np.abs(z - .5) - .5, .02)
    for a, w in SPINES: u = V(np.cos(w), np.sin(w)); d = smin(d, capsule(p, (u[0] * .030, u[1] * .030, a), (u[0] * .135, u[1] * .135, a + .115), .0135, .0022), .010)          # long thorns, all the way down
    for w in (.4, 1.9, 3.4, 4.9): d = smin(d, capsule(p, (.03 * np.cos(w), .03 * np.sin(w), .95), (.10 * np.cos(w), .10 * np.sin(w), 1.09), .0135, .002), .01)
    return d
def foot_sdf(p):
    """Five little joints and two hooks."""
    d = 9.; x = 0.
    for L, r in ((.36, .060), (.14, .052), (.12, .050), (.11, .048), (.22, .050)): d = np.minimum(d, capsule(p, (0, -.010, x + .03), (0, .004, x + L - .02), r * .72, r)); d = smin(d, capsule(p, (0, 0, x + L - .03), (0, 0, x + L + .03), .026), .012); x += L
    q = sided(p); a, b, c = (.022, .0, .95), (.075, .038, 1.05), (.092, -.045, 1.13); d = smin(d, capsule(q, a, b, .026, .018), .012); return smin(d, capsule(q, b, c, .018, .0035), .006)
def limb(name, f, lo, hi, st, tris, fine):
    v, t = mesh_region(f, lo, hi, st, tris); t, n = orient(f, v, t)
    def paint(p, n, ao, cav, sh):
        c, r = skin(p * .34, n, ao, cav, .7); u = length(p[:, :2]); c = mix(c, DARK * .8, step(.055, .12, u) * .75 if name != 'big_thigh' else step(-.085, -.13, p[:, 1]) * .8); c = mix(c, DARK, np.maximum(step(.10, .0, p[:, 2]), step(.90, 1.0, p[:, 2])) * .6); return c * (.45 + .55 * ao)[:, None], r
    bake(name, [(0, f, v, t, n)], 512, paint, fine, ao_scale=1.5, detail=5)
def leg():
    hair = lambda p, _=0: -.0035 * lines(p * V(40, 40, 9), .06) - .003 * fbm(p * 30, 3); limb('big_thigh', leg_sdf, (-.09, -.19, -.08), (.09, .14, 1.08), .0105, 700, hair); limb('big_shin', shin_sdf, (-.16, -.16, -.06), (.16, .16, 1.12), .0095, 1000, hair)
def foot(): limb('big_foot', foot_sdf, (-.13, -.08, -.06), (.13, .08, 1.16), .0095, 520, lambda p, _=0: -.003 * fbm(p * 30, 3))

# ---------------------------------------------------------------- mouth parts, joint at the origin, hanging along -y. In units of the body
def jaw_sdf(p):
    d = smin(ellipsoid(p, (.004, -.022, 0), (.020, .030, .010)), capsule(p, (-.004, -.040, .001), (-.024, -.056, .002), .009, .0022), .006)
    for i in range(3): d = smin(d, capsule(p, (-.010, -.022 - .009 * i, 0), (-.0235 - .001 * i, -.026 - .010 * i, .001), .0062, .0014), .003)
    return d
def palp_sdf(p):
    a = [V(0, 0, 0), V(.010, -.022, .010), V(.018, -.052, .020), V(.012, -.082, .020), V(-.002, -.104, .012)]; r = [.0055, .0062, .0066, .0070, .0090]; d = 9.
    for i in range(4): d = np.minimum(d, capsule(p, a[i] + (a[i + 1] - a[i]) * .06, a[i + 1] - (a[i + 1] - a[i]) * .06, r[i], r[i + 1]))
    return d
def small(name, f, lo, hi, tris, dark):
    v, t = mesh_region(f, lo, hi, .0016, tris); t, n = orient(f, v, t)
    def paint(p, n, ao, cav, sh): c, r = skin(p * 1.6, n, ao, cav, .4); return (mix(c, DARK * .55, step(-.002, -.020, p[:, 0]) * .95) if dark else mix(c, PALE, .45 * noise(p * 90))) * (.45 + .55 * ao)[:, None], r
    bake(name, [(0, f, v, t, n)], 256, paint, lambda p, _=0: -.0004 * fbm(p * 220, 3), ao_scale=.3)
def jaw(): small('big_jaw', jaw_sdf, (-.034, -.066, -.016), (.030, .014, .016), 420, True)
def palp(): small('big_palp', palp_sdf, (-.018, -.120, -.012), (.032, .010, .034), 420, False)

# ---------------------------------------------------------------- the washbasin, whole and then not. The wall is the plane z = 0, the front is +z, the floor y = 0
RIM = .82; HOLE = V(0, RIM - .150, .215)
def crack_at(p):
    """Cracks run out from the drain; k is how near one of them is."""
    x, z = p[..., 0] - HOLE[0], p[..., 2] - HOLE[2]; r = np.hypot(x, z); a = np.arctan2(z, x) + .30 * (noise(p * 13) - .5) + .10 * np.sin(r * 60); best = 9. + 0 * r
    for w, L in ((-2.7, .30), (-1.75, .17), (-.95, .27), (-.15, .19), (.62, .32), (1.42, .16), (2.25, .26), (2.95, .14)): d = np.abs(np.angle(np.exp(1j * (a - w)))) * r; best = np.minimum(best, np.where(r < L, d / np.maximum(1 - r / L, .05) ** .5, 9.))
    return best, r
def jag(p): a = np.arctan2(p[..., 2] - HOLE[2], p[..., 0]); return .086 + .016 * np.abs(((a * 1.27 + .4) % 1.) - .5) * 2 + .013 * np.sin(a * 5 + 1.) + .008 * np.sin(a * 11)
def basin_sdf(p, broken=False):
    q = sided(p); r = V(.27, .10, .22); c = p - V(0, RIM - .045, .225); e = (np.abs(c[..., 0] / .285) ** 3.2 + np.abs(c[..., 2] / .225) ** 3.2) ** (1 / 3.2)
    slab = smax((e - 1) * .225, np.abs(c[..., 1]) - .034, .016); under = ellipsoid(p, (0, RIM - .045, .215), (.235, .165, .180)); under = smax(under, p[..., 1] - RIM + .03, .01); d = smin(slab, under, .03)
    d = smin(d, smax(np.abs(p[..., 0]) - .245, smax(np.abs(p[..., 1] - RIM - .012) - .040, np.abs(p[..., 2] - .030) - .026, .010), .012), .02)                                  # the back of it
    bowl = ellipsoid(p, (0, RIM + .012, .238), (.208, .168, .150)); d = smax(d, -bowl, .014)
    d = smin(d, np.maximum(np.hypot(p[..., 0], (p[..., 2] - .20) * 1.05) - np.interp(p[..., 1], [0, .05, .12, .50, .72], [.118, .110, .078, .086, .118]), np.abs(p[..., 1] - .34) - .34), .025)            # its foot
    for s in (-1, 1): d = smax(d, -(np.hypot(p[..., 0] - .10 * s, p[..., 2] - .055) - .013) if False else d, .001)
    h = np.hypot(p[..., 0], p[..., 2] - HOLE[2]); well = np.maximum(h - (jag(p) if broken else .021), np.abs(p[..., 1] - (RIM - .30)) - .26); return smax(d, -well, .0015 if broken else .004)
def basin():
    for name, broken in (('basin', False), ('basin_broken', True)):
        f = lambda p, b=broken: basin_sdf(p, b)
        v, t = mesh_region(f, (-.31, -.02, -.01), (.31, .90, .47), .0072, 5200); t, n = orient(f, v, t); k = v[t].mean(1); t = t[k[:, 2] > .001]
        def paint(p, n, ao, cav, sh):
            c = np.tile([.70, .69, .62], (len(p), 1)) * (.86 + .22 * fbm(p * 7, 4))[:, None]; h = np.hypot(p[:, 0], p[:, 2] - HOLE[2]); inside = step(.0, .02, RIM - p[:, 1]) * step(.21, .19, np.abs(p[:, 0]))
            c = mix(c, [.36, .25, .12], step(.52, .80, fbm(p * V(9, 3, 9) + 5, 4)) * .55); c = mix(c, [.30, .17, .07], inside * step(.13, .02, h + .05 * fbm(p * 18, 3)) * .75)                             # rust round the drain
            c = mix(c, [.28, .15, .06], inside * np.exp(-((p[:, 0] - .010 * noise(p * 20)) / .016) ** 2) * step(.20, .10, p[:, 2]) * .8)                                                                # and under the tap
            craze = lines(p * 34, .018) * step(.4, .7, fbm(p * 5 + 2, 3)); c = mix(c, [.22, .17, .11], craze * .5); r = .16 + .35 * step(.5, .8, fbm(p * 12, 4))
            if broken:
                k, rr = crack_at(p); up = step(RIM - .20, RIM - .17, p[:, 1]); c = mix(c, [.03, .022, .016], step(.0042, .0010, k) * up); c = mix(c, [.86, .85, .80], step(.012, .004, k) * step(.001, .0045, k) * up * .5)
                edge = step(.012, .002, h - jag(p)) * step(RIM - .24, RIM - .2, p[:, 1]); c = mix(c, [.82, .79, .72], edge * .9); r = np.maximum(r, edge * .85)                                       # bare clay where it snapped
            return mix(c, [.05, .035, .022], step(.60, .52, ao) * .0 + step(RIM - .20, RIM - .28, p[:, 1]) * step(.09, .07, h) * .9) * (.40 + .60 * ao)[:, None], r
        bake(name, [(0, f, v, t, n)], 1024, paint, (lambda p, _=0: .0022 * step(.0045, .0, crack_at(p)[0]) * step(RIM - .2, RIM - .17, p[..., 1]) + .0002 * fbm(p * 60, 3)) if broken else (lambda p, _=0: .0003 * fbm(p * 50, 3)), ao_scale=2.4, detail=3)
def shards():
    """A handful of what the middle of it used to be."""
    rs = np.random.RandomState(4); pl = [(rs.randn(3), rs.uniform(.010, .026)) for _ in range(9)]
    def f(p):
        d = np.abs(p[..., 1] - .12 * p[..., 0] ** 2 * 6) - .0055
        for n, h in pl: m = V(n[0], n[1] * .15, n[2]); m /= np.linalg.norm(m); d = smax(d, p @ m - h, .0006)
        return d
    v, t = mesh_region(f, (-.045, -.02, -.045), (.045, .02, .045), .0022, 90); t, n = orient(f, v, t)
    bake('basin_shard', [(0, f, v, t, n)], 128, lambda p, n, ao, cav, sh: (mix(np.tile([.72, .70, .62], (len(p), 1)), [.80, .74, .64], step(.8, .5, np.abs(n[:, 1]))), .18 + .6 * step(.8, .5, np.abs(n[:, 1]))), None, ao_scale=.2)

if __name__ == '__main__':
    for f in sys.argv[1:] or ('body', 'wing', 'leg', 'foot', 'jaw', 'palp', 'basin', 'shards'): globals()[f]()
