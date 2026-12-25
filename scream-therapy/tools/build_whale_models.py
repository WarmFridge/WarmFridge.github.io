#!/usr/bin/env python3
"""The two big animals in "Slack Water": the sperm whale outside and in, and the squid it hunts.

Usage: python3 tools/build_whale_models.py [whale maw jaw squid mouth beaks]
"""
import os, sys
import numpy as np
from sculpt import *

def mix(a, b, w): return a * (1 - w[:, None]) + np.asarray(b) * w[:, None]
def step(a, b, x): t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def veins(p, w): return np.exp(-((noise(p) - .5) / w) ** 2)

# ---------------------------------------------------------------- a sperm whale, 1.65 units long, head towards +z. The game makes it 46 m
WZ = np.array([-.80, -.72, -.62, -.48, -.30, -.10, .10, .30, .50, .68, .77, .83])
WX = np.array([.014, .020, .031, .054, .092, .124, .136, .128, .120, .108, .088, .060]); WY = np.array([.020, .032, .050, .076, .108, .134, .146, .152, .158, .152, .132, .098]); WC = np.array([.010, .010, .010, .008, .004, .0, -.004, .0, .010, .018, .026, .034])
EYE = V(.1175, -.062, .325)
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
    d = smax(d, -capsule(rot(p, (.030, .150, .735), 'y', .5), (.030, .176, .70), (.030, .160, .775), .0045), .006)      # the blowhole: one, to the left, near the very front
    # the heavy folds: long ones down the flanks, deep ones where the head joins
    wz = .5 + .5 * np.sin(p[..., 2] * 0 + 26 * noise(p * V(9, 15, 3.2)) + 9 * noise(p * V(4, 6, 2) + 7)); d = d + .0030 * wz * (1 - step(.16, .34, p[..., 2])) * step(-.70, -.45, p[..., 2])
    d = d + .0022 * step(.55, .9, .5 + .5 * np.sin((q[..., 2] - .25 + .5 * (q[..., 1] + .06) ** 2) * 230 + 5 * noise(p * 12))) * np.exp(-(length((q - EYE) * V(.6, 1.1, 1)) / .075) ** 2)
    d = d + .0030 * np.abs(np.sin(q[..., 0] * 150 + 2.2 * noise(p * 14))) * step(-.095, -.13, p[..., 1]) * np.exp(-((p[..., 2] - .20) / .075) ** 2)                                                  # the pleats of the throat
    d = smin(d, sphere(q, EYE, .0125), .012); return smax(d, -(np.abs(length((q - EYE) / V(1, .62, 1)) - .0125) - .0012), .003)
def whale_fine(p, _=0):
    body = 1 - step(.18, .34, p[..., 2]); w = np.abs(noise(p * V(38, 60, 13) + 2.0 * noise(p * 10)[..., None]) - .5) * 2
    return -.0036 * body * w - .0014 * np.abs(noise(p * V(90, 90, 40)) - .5) + .0012 * fbm(p * 30, 3) - .0007 * step(.70, .80, noise(p * 160)) - .0010 * (1 - body) * np.abs(noise(p * V(70, 30, 110)) - .5)
def whale():
    v, t = mesh_region(whale_sdf, (-.33, -.24, -.93), (.33, .20, .87), .0062, 15000); t, n = orient(whale_sdf, v, t)
    rs = np.random.RandomState(5); rings = [(V(s * .12, rs.uniform(-.12, .13), rs.uniform(.22, .81)), rs.uniform(.0025, .0135)) for s in (1, -1) for _ in range(70)]
    def paint(p, n, ao, cav, sh):
        c = np.tile([.165, .176, .188], (len(p), 1)) * (.62 + .85 * fbm(p * 14, 5))[:, None]
        c = mix(c, [.30, .30, .285], step(.40, .66, fbm(p * 26 + 5, 4)) * .50); c = mix(c, [.075, .080, .088], step(.50, .72, fbm(p * V(7, 9, 4) + 31, 4)) * .55)
        c = mix(c, [.50, .49, .45], step(.05, .0, np.abs(p[:, 0]) - .02 * fbm(p * 30, 3)) * step(-.10, -.13, p[:, 1]) * step(.24, .32, p[:, 2]) * (.55 + .4 * fbm(p * 60, 3)))                              # white round the mouth
        c = mix(c, [.46, .45, .42], step(.56, .70, fbm(p * V(20, 14, 9) + 3, 4)) * step(.05, -.12, p[:, 1]) * .6)
        for a, r in rings:                                                                                  # where suckers have been: rings of little teeth
            q = (p - a) * V(.35, 1, 1); l = length(q); k = np.abs(l - r) < .004
            if not k.any(): continue
            an = np.arctan2(q[k, 1], q[k, 2]); w = np.exp(-((l[k] - r) / .0009) ** 2) * (.25 + .75 * noise(p[k] * 130)) * (.55 + .45 * np.sin(an * 26)); c[k] = mix(c[k], [.58, .57, .53], w * .75)
        for i in range(70):                                                                                 # and rakes, some in threes
            a = V(rs.choice([-1, 1]) * .1, rs.uniform(-.13, .15), rs.uniform(-.5, .82)); d = V(0, rs.randn(), rs.randn()); d /= np.linalg.norm(d); e = V(0, -d[2], d[1]); q = (p - a) * V(.4, 1, 1); s = q @ d; L = rs.uniform(.03, .15)
            for j in range(3 if i % 3 == 0 else 1): c = mix(c, [.55, .54, .50], np.exp(-(length(q - np.outer(s, d) - e * .006 * j - e * .25 * s[:, None] ** 2 / L) / .0008) ** 2) * (np.abs(s) < L * (1 - .15 * j)) * .62)
        c = mix(c, [.040, .042, .048], clamp((cav - .80) * 5, 0, 1) * .60)
        lice = step(.60, .74, noise(p * 210)) * step(.52, .70, fbm(p * 17 + 9, 3)); c = mix(c, [.60, .57, .46], lice * .6)
        q = p.copy(); q[:, 0] = np.abs(q[:, 0]); e = length(q - V(.1235, -.062, .325)); c = mix(c, [.030, .024, .020], step(.0115, .0090, e))
        return c * (.34 + .66 * ao)[:, None], np.where(e < .011, .08, .42 + .25 * noise(p * 40))
    bake('whale', [(0, whale_sdf, v, t, n)], 2048, paint, whale_fine, ao_scale=2.6, detail=4)

# ---------------------------------------------------------------- the inside of its mouth, in metres. The hinge is the origin, the way out is +z, the roof is +y
def flesh(p, n, ao, cav, base, wet=.18):
    """White, the way a sperm whale's mouth really is, going pink and then red the further in you are."""
    c = np.tile(base, (len(p), 1)) * (.74 + .46 * fbm(p * 2.2, 4))[:, None]; f = fbm(p * 6 + 3, 4)
    c = mix(c, [.62, .36, .32], step(.42, .66, f) * .55); c = mix(c, [.44, .10, .085], veins(p * V(4, 4, 1.6) + 2 * noise(p * 2)[..., None], .022) * .62); c = mix(c, [.30, .10, .13], veins(p * V(11, 11, 5), .02) * .35)
    c = mix(c, [.46, .30, .20], step(.55, .75, fbm(p * 3.3 + 11, 4)) * .35); return mix(c, [.26, .055, .045], clamp((cav - 1.0) * 2.6, 0, 1) * .55 + .0), wet + .20 * noise(p * 9)
SP = .47; NT = 21; TZ = 1.9
def row(z): return clamp(np.round((z - TZ) / SP), 0, NT - 1) * SP + TZ
def jaw_half(z): return np.interp(z, [-1.2, .2, 1.6, 3.2, 8., 10.6, 11.6, 12.2], [1.55, 1.42, 1.02, .78, .70, .74, .60, .20])
def tooth(p, big=1.):
    """Peg after peg, as long as your forearm, leaning back towards the throat."""
    q = p.copy(); z = row(p[..., 2]); w = jaw_half(z) - .20; q[..., 0] = np.abs(p[..., 0]) - w; q[..., 2] = p[..., 2] - z; k = (.72 + .28 * np.sin(np.pi * (z - TZ + 1) / (NT * SP + 1.5))) * big; q = q / k[..., None]
    d = capsule(q, (0, .02, 0), (.015, .30, -.03), .115, .080); return smin(d, capsule(q, (.015, .30, -.03), (.0, .47, -.10), .080, .022), .03) * k
def jaw_sdf(p):
    z = p[..., 2]; w = jaw_half(z); x = np.abs(p[..., 0]); h = np.interp(z, [-1.2, 1., 6., 12.], [.62, .50, .36, .26]); r = ((x / w) ** 2.6 + (np.abs(p[..., 1] + h) / h) ** 2.6) ** (1 / 2.6); d = smax((r - 1) * np.minimum(w, h), np.abs(z - 5.4) - 6.4, .3)
    q = p.copy(); q[..., 0] = x; d = d + .10 * np.exp(-(x / (w * .42)) ** 2) * step(-.5, -.1, p[..., 1])                                          # the gutter down the middle
    d = smin(d, smax(ellipsoid(p, (0, -.10, .9), (.74, .30, 2.6)), -(z + 1.3), .2), .12)                                                         # and the tongue at the bottom of it
    q[..., 0] = x - (w - .20); q[..., 1] = p[..., 1] + .03; ring = length(np.stack([q[..., 0], q[..., 1] * 1.4, z - row(z)], -1)) - .17; d = smin(d, ring, .06)
    return d
def jaw():
    both = lambda p: np.minimum(jaw_sdf(p), tooth(p)); v, t = mesh_region(jaw_sdf, (-1.8, -1.5, -1.3), (1.8, .5, 12.4), .045, 7000); t, n = orient(jaw_sdf, v, t)
    v2, t2 = mesh_region(tooth, (-1.4, -.18, TZ - .25), (1.4, .62, TZ + NT * SP), .024, 9000); t2, n2 = orient(tooth, v2, t2)
    fine = lambda p, j: (-.004 * np.abs(noise(p * 9 + noise(p * 3)[..., None]) - .5) + .004 * fbm(p * 14, 3) - .003 * (noise(p * V(30, 30, 9)) - .5)) if j == 0 else .0016 * (noise(p * V(26, 4, 26)) - .5) - .0012 * step(.66, .72, noise(p * V(60, 9, 60)))
    def paint(p, n, ao, cav, sh):
        c, r = flesh(p, n, ao, cav, [.70, .60, .53]); under = step(.02, -.30, p[:, 1] + .10 * fbm(p * 5, 3)); skin = np.tile([.115, .120, .128], (len(p), 1)) * (.6 + .9 * fbm(p * 4, 4))[:, None]; skin = mix(skin, [.52, .50, .46], step(.46, .62, fbm(p * 2.1 + 5, 4)) * .8); c = mix(c, 0, under * 1.) + skin * under[:, None]
        k = sh == 1; q = p[k]; up = clamp(q[:, 1] / .5, 0, 1); i = np.tile([.72, .62, .40], (k.sum(), 1)) * (.72 + .5 * fbm(q * V(9, 3, 9), 3))[:, None]; i = mix(i, [.30, .20, .09], step(.30, .02, up) * .75); i = mix(i, [.24, .15, .07], veins(q * V(22, 2.2, 22), .035) * .55 + step(.86, 1., up) * .35); c[k] = i; r = np.where(k, .22, r)
        return c * (.24 + .76 * ao)[:, None], r
    bake('jaw', [(0, jaw_sdf, v, t, n), (1, tooth, v2, t2, n2)], 2048, paint, fine, ao_scale=16, detail=60)
def maw_sdf(p):
    """The roof: a long vault with a pit for every tooth, the lip hanging round it, and the way down at the back."""
    z = p[..., 2]; x = np.abs(p[..., 0]); w = np.interp(z, [-1.5, .5, 4., 9., 12., 13.6], [2.3, 2.35, 2.05, 1.75, 1.45, .6]); r = ((x / w) ** 3 + (np.abs(p[..., 1] - 1.0) / 1.5) ** 3) ** (1 / 3); d = smax((r - 1) * 1.45, np.abs(z - 5.9) - 7.6, .5)
    v = w - .42; vault = ((x / v) ** 2.4 + (clamp(p[..., 1] + .85, 0, 9) / .92) ** 2.4) ** (1 / 2.4); d = smax(d, -smax((vault - 1) * .8, z - 12.6, .5), .16)
    q = p.copy(); q[..., 0] = x - (jaw_half(row(z)) - .20); q[..., 1] = p[..., 1] - .12; q[..., 2] = z - row(z); d = smax(d, -(length(q * V(1, .7, 1)) - .13), .05)
    d = d - .045 * np.exp(-(x / .10) ** 2) * step(.2, -.2, p[..., 1] - .2); ridge = .5 + .5 * np.sin(z * 9.5 + 1.6 * np.cos(x * 2.2) + 2.5 * noise(p * 1.3)); return d - .035 * ridge ** 2 * step(.55, .2, x / w)
def maw():
    v, t = mesh_region(maw_sdf, (-2.6, -.75, -1.9), (2.6, 2.7, 13.8), .062, 9000); t, n = orient(maw_sdf, v, t)
    fine = lambda p, j: -.004 * np.abs(noise(p * 8 + noise(p * 3)[..., None]) - .5) + .005 * fbm(p * 12, 3) - .003 * (noise(p * V(26, 26, 9)) - .5)
    def paint(p, n, ao, cav, sh):
        c, r = flesh(p, n, ao, cav, [.72, .62, .55]); x = np.abs(p[:, 0]); w = np.interp(p[:, 2], [-1.5, .5, 4., 9., 12., 13.6], [2.3, 2.35, 2.05, 1.75, 1.45, .6]); out = np.maximum(step(-.24, -.05, x - w + .1 * fbm(p * 4, 3)) , step(.9, 1.2, p[:, 1])); skin = np.tile([.115, .120, .128], (len(p), 1)) * (.6 + .9 * fbm(p * 4, 4))[:, None]
        c = c * (1 - out[:, None]) + skin * out[:, None]; back = step(3.2, -.6, p[:, 2]); c = mix(c, [.34, .085, .070], back * .75); return c * (.24 + .76 * ao)[:, None], r
    bake('maw', [(0, maw_sdf, v, t, n)], 2048, paint, fine, ao_scale=20, detail=60)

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
    v, t = mesh_region(squid_sdf, (-.85, -.46, -2.75), (.85, .46, .76), .018, 12000); t, n = orient(squid_sdf, v, t)
    bake('squid', [(0, squid_sdf, v, t, n)], 2048, squid_paint, squid_fine, ao_scale=8, detail=12)

# ---------------------------------------------------------------- where the arms meet: a ring of muscle, and two halves of a beak that slide past each other. Out is +z, metres
def mouth_sdf(p):
    r = length(p[..., [0, 1]]); a = np.arctan2(p[..., 1], p[..., 0]); d = np.sqrt((r - .098) ** 2 + (p[..., 2] * .8) ** 2) - (.044 + .007 * np.cos(a * 17 + 1.5 * noise(p * 20)) + .004 * np.sin(a * 41))
    d = smin(d, np.sqrt((r - .145) ** 2 + (p[..., 2] + .035) ** 2) - (.034 + .005 * np.cos(a * 23)), .02); return smin(d, smax(smax(r - .15, -(r - .080), .01), np.abs(p[..., 2] + .07) - .05, .02), .02)
def mouth():
    v, t = mesh_region(mouth_sdf, (-.2, -.2, -.14), (.2, .2, .08), .005, 3600); t, n = orient(mouth_sdf, v, t)
    def paint(p, n, ao, cav, sh):
        c = np.tile([.56, .27, .23], (len(p), 1)) * (.65 + .7 * fbm(p * 26, 4))[:, None]; c = mix(c, [.72, .55, .48], step(.5, .7, fbm(p * 40 + 3, 3)) * .5); r = length(p[:, :2]); c = mix(c, [.13, .025, .02], step(.082, .062, r) + .55 * step(.60, .75, noise(p * 210)) * step(.10, .13, r)); return c * (.25 + .75 * ao)[:, None], .16 + .15 * noise(p * 50)
    bake('squid_mouth', [(0, mouth_sdf, v, t, n)], 1024, paint, lambda p, j: -.0016 * np.abs(noise(p * 90) - .5) + .001 * fbm(p * 160, 2), ao_scale=1.6, detail=2)
def hook(p, up):
    """Half of a parrot's beak: a hood, thick at the back, coming to one hooked point in front. The upper one is longer and reaches over the lower."""
    y = p[..., 1] * (1 if up else -1); x = np.abs(p[..., 0]); z = p[..., 2]; L = 1. if up else .84
    t = clamp((z + .070) / (.135 * L), 0, 1); top = .062 * np.sqrt(np.maximum(1 - (.92 * t) ** 2.6, 0)) - .050 * t ** 3; w = .056 * np.maximum(1 - t ** 1.7, 0) ** .75 + .0018; h = np.maximum(top + .004 + .030 * t ** 4, .002)            # its outline from the side, and from above
    q = np.sqrt((x / w) ** 2 + (np.maximum(y + .004 + .030 * t ** 4, 0) / h) ** 2); shell = (q - 1) * np.minimum(w, h) * .8; d = smax(shell, -(y + .004 + .034 * t ** 4), .004); d = smax(d, np.abs(z + .070 - .0675 * L) - .0675 * L, .003)
    inner = (np.sqrt((x / np.maximum(w - .010, .001)) ** 2 + ((y + .02) / np.maximum(h - .004, .001)) ** 2) - 1) * np.minimum(w, h) * .8; return smax(d, -smax(inner, z - .022 * L, .004), .003)
def beaks():
    for name, up in (('beak_up', True), ('beak_low', False)):
        f = lambda p, u=up: hook(p, u); v, t = mesh_region(f, (-.075, -.08, -.085), (.075, .08, .075), .0021, 2000); t, n = orient(f, v, t)
        def paint(p, n, ao, cav, sh, s=1 if up else -1):
            tip = step(-.066, -.015, p[:, 2] + .012 * fbm(p * 60, 3)); c = np.tile([.34, .175, .065], (len(p), 1)) * (.6 + .7 * fbm(p * 45, 4))[:, None]; c = mix(c, [.022, .014, .012], tip * .94); c = mix(c, [.22, .15, .10], veins(p * V(60, 60, 14), .03) * .3); return c * (.35 + .65 * ao)[:, None], .15 + .2 * noise(p * 90)
        bake(name, [(0, f, v, t, n)], 512, paint, lambda p, j: -.0009 * np.abs(noise(p * V(70, 70, 16)) - .5), ao_scale=1.2, detail=2)

if __name__ == '__main__':
    for k in sys.argv[1:] or ['whale', 'maw', 'jaw', 'squid', 'mouth', 'beaks']: globals()[k]()
