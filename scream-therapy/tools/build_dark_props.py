#!/usr/bin/env python3
"""The bedroom in "Snuffed Out": python3 tools/build_dark_props.py [room table lighter bed quilt shade]
You sit up in bed at the origin and look along -z at the chest of drawers, with the door on the right of it and the wardrobe on the left. The window is in the left wall, the bedside table on your right.
Put in place by episodes/meet_your_match/. The wallpaper and the other surfaces come from tools/build_dark_textures.py."""
import json, os, sys
import numpy as np
from hard import *
from hard import OUT, _grime, _o
from build_motel_props import rrect, slab, panelled, hinge, knob, pull, china, gloss, plated, receiver, dialplate, crumple, load_tris
from build_clinic_props import quad, turned
ROOM = (-1.95, 1.85, -3.35, .36); TALL = 2.45; DOOR = (.55, 1.35, 2.02); WINDOW = (-1.92, -.88, .82, 2.02); TOP = .62
BED = (-.72, .52, -1.80, .27, .52); WARD = (-1.90, -.84, -2.79, 2.04); CHEST = (-.66, .34, -2.90, .92); tau = 2 * np.pi
SEAT = [(x, y, z) for x in (-.3, 0, .3) for y in (1.0, 1.25, 1.45) for z in (-.45, -.1, .1)]
def shell():
    """The walls, so that they shade what stands against them."""
    l, r, f, b = ROOM; H = TALL; t = quad((l, 0, f), (r, 0, f), (r, 0, b), (l, 0, b)) + quad((r, 0, f), (r, H, f), (r, H, b), (r, 0, b)) + quad((l, 0, b), (r, 0, b), (r, H, b), (l, H, b)) + quad((l, H, f), (r, H, f), (r, H, b), (l, H, b)); z0, z1, y0, y1 = WINDOW
    t += quad((l, 0, f), (l, H, f), (l, H, z0), (l, 0, z0)) + quad((l, 0, z1), (l, H, z1), (l, H, b), (l, 0, b)) + quad((l, 0, z0), (l, y0, z0), (l, y0, z1), (l, 0, z1)) + quad((l, y1, z0), (l, H, z0), (l, H, z1), (l, y1, z1)) + quad((l - .12, y0, z0), (l - .12, y1, z0), (l - .12, y1, z1), (l - .12, y0, z1))
    t += quad((l, 0, f), (DOOR[0], 0, f), (DOOR[0], H, f), (l, H, f)) + quad((DOOR[1], 0, f), (r, 0, f), (r, H, f), (DOOR[1], H, f)) + quad((DOOR[0], DOOR[2], f), (DOOR[1], DOOR[2], f), (DOOR[1], H, f), (DOOR[0], H, f)); return np.array(t)

# ---------------------------------------------------------------- stuff
_pics = {}
def pic(name):
    from PIL import Image
    if name not in _pics: _pics[name] = np.asarray(Image.open(os.path.join(OUT, name + '.png')).convert('RGB'), float) / 255.
    return _pics[name]
def tiled(name, at, tone=1., dirt=.6):
    """A painted surface that repeats every metre. at(g) gives where on it, in metres."""
    def c(g):
        A = pic(name); u, v = at(g); x, y = (u % 1.) * A.shape[1] - .5, (v % 1.) * A.shape[0] - .5; C = np.stack([map_coordinates(A[..., k], [y, x], order=1, mode='wrap') for k in range(3)], -1); C, r = _grime(g, C * tone, np.full(len(C), .94), dirt); return C, r, np.zeros(len(C))
    return c, None
def walnut(tone=(.245, .130, .070), shine=.36):
    """Veneer that has been polished every Saturday for forty years."""
    B = wood(tone, tuple(np.array(tone) * .42), wear=.22, gloss=shine, crack=.12, fine=.8)
    def c(g): p = _o(g); C, r, z = B[0](g); fl = fbm(p * V(6, 6, 1.2) + 3, 4); C = C * (.62 + .85 * fl)[:, None]; C = mix(C, np.asarray(tone) * 1.9, step(.55, 1., g.edge) * .55); return C, clamp(shine + .25 * (fbm(p * 9, 3) - .4) + .5 * (1 - g.cav), .16, 1), z
    return c, lambda g: B[1](g) * .5
def bakelite(): return flat((.016, .014, .014), .16, 0, 1.0, 0, .0002)
def wax():
    def c(g): p = _o(g); C = np.tile(V(.80, .72, .54), (len(p), 1)) * (.86 + .2 * fbm(p * 60, 3))[:, None]; return C * (.45 + .55 * g.ao)[:, None], .34 + .2 * fbm(p * 80, 2), np.zeros(len(p))
    return c, lambda g: .0006 * fbm(_o(g) * 120, 3)
def shade_stuff():
    def c(g): p = g.w; a = np.arctan2(p[:, 0], p[:, 2]); C = np.tile(V(.72, .60, .42), (len(p), 1)) * (.86 + .14 * np.sin(a * 60) + .16 * fbm(p * 30, 3))[:, None]; return C, np.full(len(p), .9), np.zeros(len(p))
    return c, lambda g: .0010 * np.sin(np.arctan2(g.w[:, 0], g.w[:, 2]) * 60)

# ---------------------------------------------------------------- the room
def drapes(k):
    """Two heavy curtains that nearly meet."""
    l = ROOM[0]; mid = -1.385
    for a, b, s, n in ((-2.14, mid - .012, 1., 46), (mid + .012, -.66, -1., 46)):
        P = []; hem = .16
        for i in range(n * 2 + 1):
            t = i / (n * 2); z = a + (b - a) * t; row = []
            for j in range(15): y = 2.135 + (hem - 2.135) * j / 14; f = j / 14; w = np.sin(t * 7.5 * tau + s) * (.018 + .020 * f) + np.sin(t * 3.1 * tau + 2 * f + s) * .012 * f; row.append(V(l + .100 + w, y, z + np.cos(t * 7.5 * tau + s) * .010 + .012 * np.sin(5 * f + t * 9) * f * (0 if (t > .97 if s > 0 else t < .03) else 1)))
            P.append(row)
        k.grid(P, 'drape', 60); k.grid([[q + V(-.006, 0, 0) for q in row] for row in P], 'lining', 60, flip=True)
def room():
    k = Kit(); l, r, f, b = ROOM; rs = np.random.RandomState(7)
    sk = [(.0, .0), (.0, .016), (.105, .016), (.118, .011), (.128, .0085), (.134, .0), ]
    def skirt(a, b_, yaw_to):                                                                              # along the foot of a wall from a to b_, sticking out to the left of the way it runs
        a, b_ = V(a[0], 0, a[1]), V(b_[0], 0, b_[1]); d = b_ - a; L = np.linalg.norm(d); u = d / L; n = V(*yaw_to); k.loft([[a + u * t + V(0, y, 0) + n * z for y, z in sk] for t in np.linspace(0, L, max(2, int(L / .8) + 1))], 'white', (True, True), 40, grain=2)
    skirt((l, f), (DOOR[0] - .085, f), (0, 0, 1)); skirt((DOOR[1] + .085, f), (r, f), (0, 0, 1)); skirt((r, f), (r, b), (-1, 0, 0)); skirt((l, b), (l, f), (1, 0, 0)); skirt((r, b), (l, b), (0, 0, -1))
    rail = [(.0, .0), (.0, .010), (.010, .020), (.024, .022), (.032, .014), (.036, .0)]
    for a, b_, n in (((l, f), (r, f), (0, 0, 1)), ((r, f), (r, b), (-1, 0, 0)), ((l, b), (l, f), (1, 0, 0)), ((r, b), (l, b), (0, 0, -1))):       # the picture rail
        a, b_ = V(a[0], 2.12, a[1]), V(b_[0], 2.12, b_[1]); k.loft([[a + (b_ - a) * t + V(0, y, 0) + V(*n) * z for y, z in rail] for t in np.linspace(0, 1, 5)], 'white', (True, True), 40, grain=2) if n != (1, 0, 0) else None
    # ---- the door case, then the door: four panels, a brass knob, and a key
    for x, s in ((DOOR[0], -1), (DOOR[1], 1)): k.loft([[V(x + s * u, y, f + z) for u, z in ((.0, .0), (.0, .014), (.012, .022), (.055, .020), (.070, .028), (.082, .026), (.085, .0))][::s] for y in np.linspace(0, DOOR[2] + .085, 5)], 'white', (True, True), 35, grain=1); k.box((x - s * .004, DOOR[2] / 2, f - .05), (.012, DOOR[2], .10), 'white', .002, 1)
    k.loft([[V(x, DOOR[2] + u, f + z) for u, z in ((.0, .0), (.0, .014), (.012, .022), (.055, .020), (.070, .028), (.082, .026), (.085, .0))] for x in np.linspace(DOOR[0] - .085, DOOR[1] + .085, 4)][::-1], 'white', (True, True), 35, grain=2); k.box(((DOOR[0] + DOOR[1]) / 2, DOOR[2] + .004, f - .05), (DOOR[1] - DOOR[0], .012, .10), 'white', .002, 0)
    W = DOOR[1] - DOOR[0] - .008; k.pivot['door'] = V(DOOR[1] - .004, 0, f - .020); k.pivot['key'] = V(DOOR[0] + .058, .955, f + .004)
    with k.node('door'), k.at(T(DOOR[0] + .004, .006, f - .020)):
        panelled(k, W, DOOR[2] - .010, .036, [(.105, .22, W / 2 - .045, .86), (W / 2 + .045, .22, W - .105, .86), (.105, 1.02, W / 2 - .045, 1.90), (W / 2 + .045, 1.02, W - .105, 1.90)], 'white')
        for s in (1, -1):
            with k.at(T(.054, 1.02, .018 * s) @ (S(1) if s > 0 else R('y', np.pi))): slab(k, .046, .185, .010, ((0, 0), (0, .002), (.002, .0034)), 'brass'); k.to(T(0, .030, 0)); knob(k, .026, .046, 'brass', .020); k.to(T(0, -.092, .0034)); k.prism([(-.0022, -.012), (.0022, -.012), (.0018, .0), (.0044, .004), (.0030, .0088), (-.0030, .0088), (-.0044, .004), (-.0018, .0)], .0008, 'black', 0)
        for y in (.24, 1.78):
            with k.at(T(W, y, .018)): hinge(k)
    with k.node('key'), k.at(T(*k.pivot['key'])): k.rod((0, 0, 0), (0, 0, .040), .0030, 'iron', 8); k.lathe([(.0052, .004), (.0052, 0), (.0, 0)], 'iron', 10); a = np.linspace(0, tau, 19)[:-1]; k.tube([V(.0115 * np.cos(q), .0135 * np.sin(q), .050) for q in a], .0026, 'iron', 7, closed=True)
    # ---- the window: a board, a frame, the rail with its rings, the curtains
    z0, z1, y0, y1 = WINDOW; k.box((l + .035, y0 - .012, (z0 + z1) / 2), (.13, .026, z1 - z0 + .12), 'white', .006, 2)
    for z in (z0 + .025, (z0 + z1) / 2 + .02, z1 - .025): k.box((l - .06, (y0 + y1) / 2, z), (.040, y1 - y0, .050), 'white', .005, 1)
    for y in (y0 + .025, y1 - .025): k.box((l - .06, y, (z0 + z1) / 2), (.040, .050, z1 - z0), 'white', .005, 2)
    k.rod((l + .095, 2.175, -2.24), (l + .095, 2.175, -.56), .0125, 'brass', 12);
    for z in (-2.27, -.53):
        with k.at(T(l + .095, 2.175, z)): k.add(*ball(.026, 14, 9), 'brass', 80)
    for z in (-2.16, -.64): k.tube([V(l, 2.175, z), V(l + .095, 2.175, z)], .007, 'brass', 8)
    for z in np.r_[np.linspace(-2.12, -1.42, 8), np.linspace(-1.35, -.68, 8)]: k.tube([V(l + .095 + .019 * np.cos(q), 2.168 + .019 * np.sin(q), z) for q in np.arange(12) / 12 * tau], .0024, 'brass', 6, closed=True)
    drapes(k)
    # ---- the wardrobe
    x0, x1, zf, h = WARD; w = x1 - x0; d = zf - f; mx, mz = (x0 + x1) / 2, (zf + f) / 2
    k.box((mx, .045, mz), (w - .02, .09, d - .02), 'walnut', .004, 0); k.box((x0 + .011, h / 2 + .03, mz), (.022, h - .12, d - .02), 'walnut', .003, 1); k.box((x1 - .011, h / 2 + .03, mz), (.022, h - .12, d - .02), 'walnut', .003, 1); k.box((mx, h / 2, zf - .035), (w - .05, h - .16, .010), 'walnut', 0, 1)
    k.loft([[V(sx * (w / 2 + o) + mx, h - .065 + y, z) for sx, z in ((-1, f), (1, f), (1, zf + o), (-1, zf + o))][::-1] for y, o in ((0, .0), (.012, .004), (.020, .018), (.034, .030), (.050, .034), (.058, .034), (.064, .026))], 'walnut', (True, True), 30, grain=0)
    with k.at(T(mx, 0, zf - .012)):
        for s in (-1, 1):
            with k.at(T(-w / 2 + .012 if s < 0 else .002, .10, 0)): dw = w / 2 - .014; panelled(k, dw, h - .175, .022, [(.075, .085, dw - .075, .66), (.075, .74, dw - .075, h - .26)], 'walnut', 'burr', (1,), .1, .010, .020)
            k.to(T(0, 0, 0))
        for s in (-1, 1): k.bolt((s * .030, 1.02, .012), (0, 0, 1), .0075, 'brass'); k.tube(curve([V(s * .030, 1.018, .018), V(s * .030 - .013, .990, .021), V(s * .030, .968, .023), V(s * .030 + .013, .990, .021), V(s * .030, 1.018, .018)], 4), .0021, 'brass', 6)
        k.bolt((w / 4 + .003, 1.592, .012), (0, 0, 1), .010, 'brass'); k.tube(curve([V(w / 4 + .003, 1.592, .012), V(w / 4 + .003, 1.578, .045), V(w / 4 + .003, 1.572, .070), V(w / 4 + .003, 1.592, .082)], 4), [.0045] * 12 + [.0060], 'brass', 8)
    k.box((mx - .20, h + .11, mz), (.52, .22, .34), 'case', .012, 0); k.box((mx - .20, h + .235, mz), (.53, .030, .35), 'case', .008, 0); [k.box((mx - .20 + s * .17, h + .12, mz + .172), (.026, .24, .006), 'strap', .001, 1) for s in (-1, 1)]; k.tube(curve([V(mx - .26, h + .13, mz + .172), V(mx - .25, h + .115, mz + .200), V(mx - .15, h + .115, mz + .200), V(mx - .14, h + .13, mz + .172)], 4), .008, 'strap', 7)
    # ---- the chest of drawers, a runner on it, the picture over it
    x0, x1, zf, h = CHEST; w = x1 - x0; d = zf - f; mx, mz = (x0 + x1) / 2, (zf + f) / 2; k.box((mx, h - .013, mz + .006), (w + .03, .026, d + .012), 'walnut', .007, 0); k.box((mx, (h - .026) / 2 + .045, mz), (w, h - .116, d), 'walnut', .003, 0); k.box((mx, .045, mz - .004), (w - .03, .09, d - .03), 'walnut', .003, 0)
    for (a, b_), hh, y in (((x0, mx), .165, .800), ((mx, x1), .165, .800), ((x0, x1), .200, .606), ((x0, x1), .225, .383), ((x0, x1), .230, .145 + .012)):
        c = (a + b_) / 2; k.box((c, y - .0, zf + .004), (b_ - a - .018, hh - .014, .016), 'burr', .005, 0)
        for s in ((0,) if b_ - a < .6 else (-.27, .27)): k.rod((c + s, y, zf + .010), (c + s, y, zf + .022), .006, 'walnut', 10); k.add(*[q + (V(c + s, y, zf + .032) if i == 0 else 0) for i, q in enumerate(ball(.0165, 14, 8))], 'walnut', 80)
    k.grid([[V(mx + (i / 24 - .5) * .80, h + .0012 + .0010 * np.sin(i * .9 + j), mz + .02 + (j / 8 - .5) * .28) for i in range(25)] for j in range(9)], 'lace', 60)
    with k.at(T(mx + .0, 1.585, f + .013)): k.trim([(-.250, -.190), (-.250, .190), (.250, .190), (.250, -.190)], [(0, -.012), (0, .012), (-.012, .018), (-.030, .012), (-.040, .004), (-.040, -.012)], 'gilt', True, 40); k.box((0, 0, -.006), (.50, .38, .004), 'print', 0, 1); [k.tube([V(s * .20, .19, -.004), V(s * .06, .52, -.010)], .0012, 'black', 4) for s in (-1, 1)]
    with k.at(T(mx + .33, h, mz + .02) @ R('y', -.3)):                                                    # a brush and a dish with collar studs
        k.lathe([(.046, .016), (.044, .0175), (.030, .006), (.0, .005), (.0, .0), (.026, .0), (.046, .0145)], 'china', 26); k.box((.02, .012, .11), (.052, .012, .165), 'walnut', .005, 2); k.box((.02, .024, .11), (.044, .016, .150), 'bristle', .003, 2)
    # ---- the light switch, and what hangs from the ceiling
    with k.at(T(DOOR[0] - .17, 1.22, f)): slab(k, .070, .070, .034, ((0, 0), (0, .004), (.004, .008), (.012, .010)), 'bake', 8); k.rod((0, .0, .010), (0, .012, .024), .0040, 'brass', 8, .001, .0030)
    cx, cz = -.05, -1.50; pass
    with k.at(T(cx, 0, cz)): k.lathe([(.044, TALL), (.044, TALL - .008), (.036, TALL - .018), (.010, TALL - .026), (.0, TALL - .026)], 'white', 20); k.tube([V(0, TALL - .02, 0), V(.003, TALL - .20, .002), V(0, TALL - .37, 0)], .0032, 'black', 6); a = np.arange(30) / 30 * tau; P = [[V(rr * np.cos(q), y + .006 * np.cos(q * 10), rr * np.sin(q)) for q in a] for rr, y in ((.045, TALL - .36), (.070, TALL - .375), (.140, TALL - .45), (.185, TALL - .52))]; k.grid(P, 'cloth', 50, True, True); k.grid([[q * V(.985, 1, .985) - V(0, .002, 0) for q in row] for row in P], 'cloth', 50, True); k.add(*[q + (V(0, TALL - .46, 0) if i == 0 else 0) for i, q in enumerate(ball(.032, 14, 9))], 'bulb', 80)
    # ---- the bed: a frame without a foot, so that somebody could sit there
    x0, x1, z0, z1, top = BED; mx = (x0 + x1) / 2; w = x1 - x0; k.box((mx, .70, b - .045), (w + .04, .76, .030), 'walnut', .006, 0); k.box((mx, .76, b - .062), (w - .14, .52, .010), 'burr', .004, 0)
    k.loft([[V(mx + s * (w / 2 + .035), y, z) for y, z in ((1.07, b - .075), (1.07, b - .015), (1.10, b - .012), (1.118, b - .030), (1.118, b - .058), (1.10, b - .078))] for s in (-1, 1)], 'walnut', (True, True), 30, grain=2)
    for s in (x0 - .012, x1 + .012): k.box((s, .30, (z0 + b) / 2 - .03), (.024, .15, b - z0 - .08), 'walnut', .005, 2)
    k.box((mx, .30, z0 - .012), (w + .048, .15, .024), 'walnut', .005, 0); [k.box((x, .115, z), (.055, .23, .055), 'walnut', .006, 1, taper=.8) for x in (x0 + .03, x1 - .03) for z in (z0 + .03, b - .06)]
    # ---- a chair by the window with today's clothes on it
    with k.at(T(-1.46, 0, -.42) @ R('y', 1.05)):
        for x in (-.17, .17): k.rod((x, .0, .17), (x * .95, .45, .16), .014, 'walnut', 9, .003, .017); k.tube(curve([V(x * 1.04, 0, -.21), V(x, .45, -.17), V(x * .98, .70, -.19), V(x * .94, .92, -.235)], 4), .0155, 'walnut', 9)
        slab_ = [[V(x, y, z) for x, z in rrect(.40 - 2 * i, .38 - 2 * i, .05, 4)][::-1] for i, y in ((.004, .440), (.0, .446), (.0, .458), (.006, .465))]; k.loft(slab_, 'burr', (True, True), 40, grain=2); [k.box((0, y, z), (.33, .050, .014), 'walnut', .005, 0) for y, z in ((.90, -.232), (.70, -.196))]; [k.rod((x, .20, -.19), (x, .20, .165), .008, 'walnut', 7) for x in (-.165, .165)]
        crumple(k, (.0, .512, .0), V(.175, .058, .150), 'jumper', rs, 22, 12, .20); crumple(k, (.03, .575, .02), V(.140, .040, .120), 'shirt', rs, 20, 10, .24)
        P = [[V(x, .935 - .030 * abs(t) * 0 - (.46 * abs(t) if t < 0 else .38 * t) + (.012 if abs(t) < .03 else 0), -.236 + (.030 + .016 * np.sin(x * 40 + 3 * t)) * np.clip(t * 14, -1, 1)) for x in np.linspace(-.13, .14, 15)] for t in np.linspace(-1, 1, 25)]; k.grid(P, 'trouser', 60); k.grid([[q + V(0, -.004, 0) for q in row] for row in P], 'trouser', 60, flip=True)
    for i, (x, z, a) in enumerate(((-.90, -.42, .2), (-.99, -.30, -.12))):                                 # slippers
        with k.at(T(x, 0, z) @ R('y', a + np.pi)): k.loft([[V(sx * np.cos(q) * (1 + .12 * np.sin(q)), y, .125 * np.sin(q)) for q in np.arange(20) / 20 * tau][::-1] for sx, y in ((.040, .0), (.043, .004), (.043, .012), (.040, .014))], 'black', (True, True), 40); P = [[V(.043 * s_ * np.cos(q * .5) ** .3 * (1 + .06 * q), .014 + .046 * np.sin(np.pi * u_) ** .7 * (1 - .15 * q), .010 + .105 * q) for u_, s_ in zip(np.linspace(0, 1, 11), np.cos(np.pi * np.linspace(0, 1, 11)))] for q in np.linspace(0, 1, 8)]; k.grid(P, 'slipper', 60); k.grid([[q * V(.95, .95, 1) for q in row] for row in P], 'slipper', 60, flip=True)
    drape = tiled('drape_a', lambda g: (g.w[:, 2] * 1.7, -g.w[:, 1]), 1.25); mats = dict(walnut=walnut(), burr=walnut((.300, .165, .085), .30), white=gloss((.60, .585, .52), .10, (.42, .37, .29), (.55, .53, .46)), drape=drape, lining=cloth((.42, .38, .30), 700.), case=paint((.205, .125, .070), .35, (.33, .24, .15), .1, .5, .2, .9, 0, .1), strap=flat((.12, .065, .035), .55), lace=cloth((.60, .57, .49), 1500.), gilt=brass((.42, .32, .15), (.12, .08, .04), .45, .05), cloth=cloth((.46, .37, .25), 600.), bulb=china((.62, .62, .58), .2),
        bake=bakelite(), gap=flat((.008, .007, .006), .95, 0, 0), china=china((.62, .60, .53), .5), bristle=flat((.10, .075, .050), .95), jumper=cloth((.120, .165, .150), 420.), shirt=cloth((.52, .52, .48), 1200.), trouser=cloth((.105, .100, .105), 900.), slipper=cloth((.215, .110, .080), 500.), print=(tiled('print_a', lambda g: (g.q[:, 1] / (2 * g.half[:, 1]) + .5, .5 - g.q[:, 2] / (2 * g.half[:, 2])))[0], None))
    k.bake('dark_room', 2048, mats, 44, .016, eyes=SEAT + [(-1.2, 1.4, -.9), (.9, 1.3, -.8)], away=.35, walls=np.concatenate([shell(), box_(BED)]), loose=('door', 'key'))
def box_(b): x0, x1, z0, z1, y = b; return np.array(quad((x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)) + quad((x0, .3, z0), (x1, .3, z0), (x1, y, z0), (x0, y, z0)) + quad((x0, .3, z0), (x0, .3, z1), (x0, y, z1), (x0, y, z0)) + quad((x1, .3, z0), (x1, .3, z1), (x1, y, z1), (x1, y, z0)))
def ball(r, n, m):
    v, t = [], []
    for i in range(m + 1):
        a = np.pi * i / m; v += [V(r * np.sin(a) * np.cos(b), r * np.cos(a), r * np.sin(a) * np.sin(b)) for b in np.arange(n) / n * tau]
    for i in range(m):
        for j in range(n): a, b, c, d = i * n + j, i * n + (j + 1) % n, (i + 1) * n + j, (i + 1) * n + (j + 1) % n; t += [(a, b, d), (a, d, c)]
    return np.array(v), np.array(t)

# ---------------------------------------------------------------- next to the bed. Everything stands on its own origin, and looks to +z
def table():
    k = Kit(); at = dict(table=V(0, 0, 0), lamp=V(2, 0, 0), phone=V(3, 0, 0), handset=V(4, 0, 0), stick=V(5, 0, 0), wax=V(6, 0, 0), clock=V(7, 0, 0), book=V(8, 0, 0)); k.pivot = at; w, d = .44, .40
    with k.node('table'):                                                                                   # it looks to -x, where you are, with a drawer
        with k.at(R('y', -np.pi / 2)):
            k.box((0, TOP - .011, 0), (d + .02, .022, w + .02), 'walnut', .006, 0); k.box((0, TOP - .100, 0), (d - .02, .150, w - .02), 'walnut', .003, 0); k.box((0, TOP - .100, w / 2 - .006), (d - .07, .110, .016), 'burr', .004, 0); k.add(*[q + (V(0, TOP - .100, w / 2 + .014) if i == 0 else 0) for i, q in enumerate(ball(.0130, 14, 8))], 'brass', 80)
            for x in (-1, 1):
                for z in (-1, 1): k.box((x * (d / 2 - .028), (TOP - .17) / 2, z * (w / 2 - .028)), (.034, TOP - .17, .034), 'walnut', .004, 1, taper=1.25)
            k.box((0, .16, 0), (d - .05, .014, w - .05), 'walnut', .003, 0); k.box((-.05, .182, .02), (.17, .030, .24), 'cover', .003, 2); k.box((-.04, .210, .01), (.15, .026, .21), 'cover2', .003, 2)
    with k.node('lamp'), k.at(T(*at['lamp'])):
        k.lathe([(.012, .205), (.012, .176), (.020, .170), (.030, .150), (.047, .115), (.053, .085), (.046, .052), (.030, .032), (.034, .024), (.052, .016), (.056, .006), (.054, .0), (.0, .0)], 'glaze', 34, 50); k.lathe([(.0, .232), (.010, .232), (.0135, .226), (.0135, .200)], 'brass', 16); k.rod((.013, .214, 0), (.030, .214, 0), .0024, 'brass', 7); k.add(*[q + (V(.032, .214, 0) if i == 0 else 0) for i, q in enumerate(ball(.0042, 10, 6))], 'brass', 80)
        a = np.arange(48) / 48 * tau; prof = [(.062, .372), (.070, .352), (.094, .300), (.120, .250), (.142, .212)]; P = [[V(rr * (1 + .010 * np.cos(q * 24)) * np.cos(q), y, rr * (1 + .010 * np.cos(q * 24)) * np.sin(q)) for q in a] for rr, y in prof]
        with k.node('shade'):
            k.grid(P, 'shade', 60, True, True); k.grid([[q * V(.985, 1, .985) - V(at['lamp'][0] * 0, .001, 0) for q in row] for row in P], 'shade', 60, True); [k.tube([V(rr * np.cos(q), y, rr * np.sin(q)) for q in a], .0030, 'braid', 6, closed=True) for rr, y in ((.063, .372), (.1435, .211))]; [k.tube([V(0, .232, 0), V(.07 * np.cos(q), .345, .07 * np.sin(q))], .0010, 'brass', 4) for q in (0, tau / 3, 2 * tau / 3)]
            k.add(*[q * (V(1, 1.25, 1) if i == 0 else 1) + (V(0, .268, 0) if i == 0 else 0) for i, q in enumerate(ball(.026, 16, 10))], 'bulb', 80)
    with k.node('phone'), k.at(T(*at['phone'])):                                                             # black, with the dial towards you, and a cradle on top
        S_ = [((.200, .150, .030), .0, .0), ((.204, .154, .030), .006, .0), ((.196, .146, .030), .020, -.002), ((.170, .118, .026), .052, -.010), ((.140, .082, .022), .076, -.022), ((.128, .066, .018), .084, -.026)]
        k.loft([[V(x, y - .34 * max(z, 0) * (1 if y > .03 else 0) * .0, z + dz) for x, z in rrect(a_, b_, r_, 4)][::-1] for (a_, b_, r_), y, dz in S_], 'bake', (True, True), 45)
        n = np.array([.0, .52, .855]); n = n / np.linalg.norm(n)
        with k.at(look(V(0, .046, .054), n) @ R('x', np.pi / 2)): k.lathe([(.056, .004), (.058, -.004), (.060, -.020)], 'bake', 36, 45); dialplate(k, 'bake', 'gap', 'chrome')
        with k.at(look(V(0, .046, .054) + n * .0024, n)), k.fine(2.): k.prism([(.0505 * np.cos(q), .0505 * np.sin(q)) for q in np.arange(40) / 40 * tau], .0006, 'numbers', 0, 50, 1)
        with k.at(look(V(0, .046, .054) + n * .0082, n)), k.fine(2.): k.prism([(.0132 * np.cos(q), .0132 * np.sin(q)) for q in np.arange(24) / 24 * tau], .0014, 'card', 0, 50, 1)
        for s_ in (-1, 1): k.loft([[V(s_ * .062 + x, y, z - .026) for x, z in rrect(a_, b_, .006, 3)][::-1] for a_, b_, y in ((.034, .052, .080), (.030, .046, .092), (.030, .020, .093))], 'bake', (True, True), 45); [k.tube(curve([V(s_ * .062, .088, -.026 + q * .017), V(s_ * .062, .104, -.026 + q * .023), V(s_ * .062, .112, -.026 + q * .026)], 3), [.0060, .0058, .0056, .0054, .0050, .0044, .0030], 'bake', 9) for q in (-1, 1)]; k.rod((s_ * .062, .088, -.026), (s_ * .062, .0985, -.026), .0042, 'chrome', 10)
        for x in (-.075, .075):
            for z in (-.052, .052): k.rod((x, -.004, z), (x, .002, z), .008, 'gap', 9)
    with k.node('handset'), k.at(T(*at['handset'])): receiver(k, 'bake', 'gap')
    with k.node('stick'), k.at(T(*at['stick'])):                                                             # brass, for your fist: the candle stands at (0, .150, 0)
        k.lathe([(.0, .0045), (.0400, .0030), (.0405, .0), (.0480, .0), (.0500, .0030), (.0490, .0070), (.0420, .0095), (.0380, .0140), (.0350, .0150), (.0240, .0190), (.0150, .0265), (.0120, .0330), (.0150, .0370), (.0165, .0400), (.0150, .0430), (.0112, .0470), (.0108, .0560), (.0118, .0760), (.0126, .0930), (.0118, .1060), (.0104, .1130), (.0140, .1170), (.0150, .1195), (.0135, .1220), (.0160, .1260), (.0240, .1300), (.0320, .1330), (.0332, .1350), (.0320, .1362), (.0190, .1345), (.0158, .1360), (.0154, .1490), (.0166, .1515), (.0150, .1530), (.0134, .1520), (.0134, .1360)][::-1], 'brass', 40, 50)
    with k.node('wax'), k.at(T(*at['wax'])):                                                                 # the last of it: the rest is put in between by night.gdshader. The flame stands on (0, .0365, 0)
        k.lathe([(.0, .0205), (.0060, .0200), (.0095, .0220), (.0112, .0242), (.0122, .0225), (.0122, .014), (.0122, .010), (.0122, .006), (.0122, .0), (.0122, -.012)], 'wax', 24, 60, wob=lambda p: p + V(0, .0016, 0) * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 2 + 1)[:, None] * step(.019, .022, p[:, 1])[:, None])
        for q, l, w_ in ((.4, .012, 1.), (1.3, .021, .8), (2.0, .019, 1.2), (3.4, .009, .9), (4.3, .022, .7), (5.0, .017, 1.1)): k.tube([V(rr * np.cos(q + .1 * np.sin(j)), .0232 - l * j / 6, rr * np.sin(q + .1 * np.sin(j))) for j, rr in enumerate((.0110, .0124, .0127, .0128, .0129, .0130, .0130))], [.0014 * w_, .0017 * w_, .0016 * w_, .0017 * w_, .0020 * w_, .0030 * w_, .0022 * w_], 'wax', 8)
        k.tube([V(0, .020, 0), V(.0004, .027, .0003), V(.0014, .0330, .0008)], [.0009, .0009, .0007], 'gap', 5)
    with k.node('clock'), k.at(T(*at['clock'])):                                                             # its face is put in by the script, at (0, .066, .0225)
        with k.at(T(0, .066, 0) @ R('x', np.pi / 2)): k.lathe([(.0480, .0225), (.0530, .0245), (.0565, .0235), (.0580, .0190), (.0580, -.014), (.0540, -.020), (.0, -.022)], 'green', 40, 45); k.lathe([(.0475, .0205), (.0480, .0232), (.0505, .0250)][::-1], 'chrome', 40, 45)
        for x in (-1, 1): k.rod((x * .034, .022, .0), (x * .043, .0, .002), .0045, 'chrome', 9, .001, .0055)
        k.rod((0, .122, 0), (0, .134, 0), .006, 'chrome', 10); k.tube([V(-.014, .134, 0), V(-.012, .150, 0), V(0, .156, 0), V(.012, .150, 0), V(.014, .134, 0)], .0022, 'chrome', 7)
    with k.node('book'), k.at(T(*at['book'])): k.box((0, .011, 0), (.125, .019, .186), 'pages', .001, 2); k.box((-.002, .0220, 0), (.133, .0035, .194), 'cover2', .001, 2); k.box((-.002, .0017, 0), (.133, .0035, .194), 'cover2', .001, 2); k.box((-.067, .0118, 0), (.0035, .0236, .194), 'cover2', .001, 2); k.box((.02, .010, .100), (.012, .0008, .060), 'ribbon', 0, 2)
    def numbers(im, d_):
        W, H_ = im.size; d_.rectangle((0, 0, W, H_), fill=(212, 204, 176))
        for i, t in enumerate('1234567890'): d_.text((W / 2 + W * .318 * np.cos(np.radians(62 + 30 * i)), H_ / 2 - H_ * .318 * np.sin(np.radians(62 + 30 * i))), t, fill=(26, 24, 22), font=letters(38, True, 'Sans'), anchor='mm')
    k.bake('dark_table', 1024, dict(walnut=walnut(), burr=walnut((.300, .165, .085), .30), bake=bakelite(), gap=flat((.010, .009, .008), .8, 0, .3), chrome=plated(.35), numbers=image((300, 300, numbers), .5, .3), card=image((80, 80, lambda im, d_: (d_.rectangle((0, 0, 80, 80), fill=(214, 206, 180)), [d_.text((40, 28 + 24 * i), t, fill=(40, 34, 28), font=letters(17, True, 'Sans'), anchor='mm') for i, t in enumerate(('HILL', '274'))])), .4, .4),
        glaze=china((.165, .250, .225), .7), shade=shade_stuff(), braid=cloth((.50, .36, .20), 1400.), bulb=china((.80, .78, .70), .1), wax=wax(), green=paint((.110, .175, .150), .35, (.45, .42, .36), .2, .30, .1, .8), pages=cloth((.66, .60, .46), 2600.), cover=cloth((.150, .165, .240), 900.), cover2=cloth((.260, .075, .060), 900.), ribbon=flat((.42, .10, .08), .6)), 44, .006, .10, away=1., loose=tuple(at))

def lighter():
    """An old steel lighter with a lid, 36 x 56 x 12 mm, worn at the corners. It stands on its foot at the origin; the lid turns about its own origin, the wheel too."""
    k = Kit(); X, Y, Z = .0364, .0560, .0126; cut = .0350; r = .0046; at = dict(case=V(0, 0, 0), lid=V(1 - X / 2, cut, 0), wheel=V(2 + .0104, cut + .0106, 0)); k.pivot = at          # modelled a metre apart, so that none hides another
    def pill(x, z, r_, n=7):
        out = []
        for cx, cz, a0 in ((x / 2 - r_, z / 2 - r_, 0), (-x / 2 + r_, z / 2 - r_, 1), (-x / 2 + r_, -z / 2 + r_, 2), (x / 2 - r_, -z / 2 + r_, 3)): out += [(cx + r_ * np.cos((a0 + i / (n - 1)) * np.pi / 2), cz + r_ * np.sin((a0 + i / (n - 1)) * np.pi / 2)) for i in range(n)]
        return out[::-1]
    def shell_(y0, y1, mat, x=X, z=Z, r_=r, foot=0., crown=0., inside=None):
        """Rings from the foot up. foot and crown: how far the edge there is rounded over."""
        rings = []
        for f in ((1., 0.), (.62, .12), (.3, .45), (0., 1.)) if foot else ((0., 0.),): rings.append([(a, y0 + foot * f[1], b) for a, b in pill(x - 2 * foot * f[0], z - 2 * foot * f[0], max(r_ - foot * f[0], .0006))])
        for f in ((0., 1.), (.3, .45), (.62, .12), (1., 0.)) if crown else ((0., 0.),): rings.append([(a, y1 - crown * f[1], b) for a, b in pill(x - 2 * crown * f[0], z - 2 * crown * f[0], max(r_ - crown * f[0], .0006))])
        k.loft([np.array(q) for q in rings], mat, caps=(True, True), angle=40)
    with k.node('case'):
        shell_(0, cut - .0002, 'steel', foot=.0016); k.box((-X / 2 - .0009, cut - .0055, 0), (.0022, .0075, .0062), 'steel', .0006, 1)                                       # and half the hinge
        shell_(cut - .0004, cut + .0032, 'insert', X - .0017, Z - .0017, r - .0008)                                                               # what sits in it
        shell_(cut + .0030, cut + .0150, 'insert', .0165, .0094, .0040, crown=.0005)                                                                # the chimney
        for sz in (-1, 1):
            for iy in range(2):
                for ix in range(4): k.rod((-.0056 + .0036 * ix, cut + .0065 + .0042 * iy, sz * .00462), (-.0056 + .0036 * ix, cut + .0065 + .0042 * iy, sz * .00480), .00115, 'hole', 10, bev=.0001)
        k.rod((-.0010, cut + .0100, 0), (-.0014, cut + .0168, 0), .0012, 'wick', 8); k.rod((.0110, cut + .0032, .0), (.0110, cut + .0085, .0), .0016, 'insert', 10)              # the wick, and the flint under the wheel
        for sz in (-1, 1): k.box((.0098, cut + .0072, sz * .0036), (.0050, .0085, .0008), 'insert', .0002, 1)
        k.box((-.0112, cut + .0068, 0), (.0040, .0072, .0052), 'insert', .0008, 1)                                                              # the cam that snaps the lid
    with k.node('wheel'), k.at(T(*at['wheel'])):
        n = 40; ring = lambda z, q: np.array([((q if i % 2 else q - .0004) * np.cos(tau * i / n), (q if i % 2 else q - .0004) * np.sin(tau * i / n), z) for i in range(n)]); k.loft([ring(-.0027, .0037), ring(-.0024, .0040), ring(.0024, .0040), ring(.0027, .0037)], 'wheel', caps=(True, True), angle=25)
    with k.node('lid'), k.at(T(1, 0, 0)):
        shell_(cut + .0002, Y, 'steel', crown=.0022); k.box((-X / 2 - .0009, cut + .0042, 0), (.0022, .0060, .0034), 'steel', .0006, 1); k.rod((-X / 2 - .0012, cut, -.0030), (-X / 2 - .0012, cut, .0030), .0011, 'steel', 10)
    def worn(g):
        p = g.w - V(1, 0, 0) * np.round(g.w[:, :1]); C = np.tile([.56, .55, .52], (len(p), 1)) * (.86 + .22 * fbm(p * 90, 3))[:, None]; s_ = np.zeros(len(p)); rs = np.random.RandomState(4)
        for i in range(46): a = rs.uniform(0, np.pi); d = V(np.cos(a), np.sin(a)); o = V(rs.uniform(-.018, .018), rs.uniform(0, .056)); q = p[:, :2] - o; s_ = np.maximum(s_, np.exp(-((q @ V(-d[1], d[0])) / .00010) ** 2) * (np.abs(q @ d) < rs.uniform(.002, .013)) * rs.uniform(.3, 1.))
        face = np.abs(p[:, 2]) > .0058; ring_ = np.abs(np.hypot(p[:, 0], p[:, 1] - .0185) - .0092); mono = np.exp(-(ring_ / .00035) ** 2) * (p[:, 2] > .0058); low = step(.35, .75, fbm(p * 60 + 3, 4) + .5 * (1 - g.cav)); C = mix(C, (.135, .115, .095), np.maximum(low * .55, mono * .8)); C = mix(C, (.74, .72, .68), np.maximum(s_ * .6 * face, step(.3, .8, g.edge) * .7))
        return C, clamp(.36 + .28 * low - .10 * s_ + .1 * mono, .14, 1), clamp(.94 - .5 * low, 0, 1)
    k.bake('dark_lighter', 512, dict(steel=(worn, lambda g: .00005 * fbm(g.q * 400, 2)), insert=plated(.45), hole=flat((.012, .011, .010), .9, 0, 0), wick=flat((.20, .17, .13), .95, 0, .6), wheel=flat((.15, .14, .13), .45, .85, .5)), 40, .0008, .02, loose=('lid', 'wheel'))

# ---------------------------------------------------------------- the bed, with you in it: a quilt over your legs and up to your chest, two pillows, a sheet
from sculpt import mesh_region, orient, ellipsoid, capsule, smin, smax, length
import sculpt
def bump(d, w): return np.exp(-(d / w) ** 2)
HIPS, KNEES, FEET = (.105, .600, -.02), (.125, .655, -.52), (.120, .600, -1.00)
def under_(p):
    """What the quilt lies on."""
    q = p.copy(); q[..., 0] = np.abs(q[..., 0]); x0, x1, z0, z1, top = BED; mx, hw = (x0 + x1) / 2, (x1 - x0) / 2; b = np.maximum(np.abs(p[..., 0] - mx) - hw + .03, np.maximum(p[..., 1] - top + .03, z0 + .03 - p[..., 2])); b = smax(smax(np.abs(p[..., 0] - mx) - hw, p[..., 1] - top, .05), z0 - p[..., 2], .05)
    b = smin(b, capsule(q, HIPS, KNEES, .095, .070), .06); b = smin(b, capsule(q, KNEES, FEET, .070, .052), .05); b = smin(b, ellipsoid(q, (.135, .640, -1.045), (.050, .085, .045)), .05)
    return smin(b, smin(ellipsoid(p, (0, .66, -.01), (.205, .20, .135)), ellipsoid(p, (0, .82, .055), (.195, .165, .105)), .05), .07)
def quilt_(p):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]; u = under_(p); s = np.abs(x + .10) - .60; hang = step(.52, .40, y); side = np.arctan2(y - .5, 1.) * 0
    f = .010 * np.sin(z * 17 + 2.5 * noise(p * 4) + 2 * x) * np.sin(x * 9 + z * 4) * step(.40, .60, y) + .018 * hang * np.sin(z * 24 + x * 24 + 5 * noise(p * V(3, .8, 3))) + .011 * (fbm(p * V(5, 5, 5) + 3, 3) - .45) + .006 * np.sin((x * .7 + z) * 60 + 7 * noise(p * 5)) * np.exp(-((z + .20) / .16) ** 2)
    d = np.abs(u - .026 - f) - .015; d = smax(d, .215 + .02 * np.sin(z * 7 + x * 5) - y, .01); hem = z + .02 - .62 * np.maximum(y - .60, 0) * 0; d = smax(d, -.010 + (z - .075) * 1. + .0 * hem, .012); d = smax(d, y - .985 - .012 * np.sin(x * 21), .010); return smax(d, .50 - y - 9 * (step(.58, .60, np.abs(x + .10)) + step(-1.74, -1.76, z)), .01)
def sheet_(p):
    """Its white edge, turned back over the quilt."""
    x, y, z = p[..., 0], p[..., 1], p[..., 2]; u = under_(p) - .047 - .007 * np.sin(x * 26 + 4 * noise(p * 6)) - .010 * (fbm(p * 8, 3) - .4); band = np.maximum(.885 + .010 * np.sin(x * 13) - y, y - .995) * step(.30, .22, np.abs(x)) + (1 - step(.30, .22, np.abs(x))) * np.maximum(-.10 + .015 * np.sin(x * 9) - z, z - .085); return smax(smax(np.abs(u) - .0045, band, .004), z - .085, .004)
def base_(p):
    """The mattress, with a sheet on it that has been lain on."""
    x, z = p[..., 0], p[..., 2]; x0, x1, z0, z1, top = BED; mx, hw = (x0 + x1) / 2, (x1 - x0) / 2; d = smax(smax(np.abs(x - mx) - hw + .008, np.abs(p[..., 1] - top + .10) - .10 + .004, .035), np.maximum(z0 + .008 - z, z - z1), .03)
    near = np.exp(-((np.abs(x) - .12) / .16) ** 2) * step(-1.35, -1.0, z); a = np.arctan2(z + .05, x); r = np.hypot(x, z + .05); on = step(.47, .51, p[..., 1])
    return d + on * (.0050 * np.sin(z * 34 + 3 * np.abs(x) * 9 + 6 * noise(p * 5)) * near + .0055 * np.sin(a * 13 + 4 * noise(p * 4)) * np.exp(-((r - .34) / .22) ** 2) + .010 * (fbm(p * 4.5, 3) - .45)) + .004 * np.sin(x * 40 + 5 * noise(p * 6)) * (1 - on) * fbm(p * 5, 2)
def pillow_(p):
    out = 9.
    for cx, cy, cz, a, t in ((-.36, .74, .165, -.20, .1), (.17, .75, .170, -.18, -.08)):
        q = p - V(cx, cy, cz); c, s = np.cos(a), np.sin(a); q = np.stack([q[..., 0] + t * q[..., 1], c * q[..., 1] - s * q[..., 2], s * q[..., 1] + c * q[..., 2]], -1); u, v = q[..., 0] / .315, q[..., 1] / .215; e = np.maximum(np.abs(u), np.abs(v)); th = .085 * np.sqrt(np.maximum(1 - u ** 4, 0) * np.maximum(1 - v ** 4, 0) + .0005); w = np.abs(q[..., 2]) - th * .85 - .010 * (fbm(q * 9 + cx, 3) - .4) - .005 * np.sin(np.arctan2(u, v) * 11 + 4 * noise(q * 7)) * step(.45, .95, e); out = np.minimum(out, smax(w * .8, (e - 1) * .215, .010))
    return out
# you, in pyjamas, for when there is no quilt any more. Nobody has a head down there: that is yours
CUFF = -.935; BUTTONS = (.955, .865, .775, .685)
def legs_(p):
    q = p.copy(); q[..., 0] = np.abs(q[..., 0]); z = p[..., 2]; d = smin(capsule(q, HIPS, KNEES, .092, .068), capsule(q, KNEES, (.120, .592, -.96), .066, .054), .045); d = smin(d, ellipsoid(p, (0, .60, -.01), (.190, .095, .125)), .06)
    sd = np.sign(p[..., 0]); th = np.arctan2(q[..., 0] - .118, p[..., 1] - .60); kn = np.exp(-((z + .52) / .09) ** 2); hip = np.exp(-((z + .10) / .10) ** 2); ank = step(-.76, -.92, z)
    d = d + .0068 * np.sin(z * 62 + 1.6 * th * sd + 5 * noise(p * 8)) * kn + .0072 * np.sin(z * 44 + 2.6 * th + 4 * noise(p * 7)) * hip + .0050 * np.sin(z * 78 + 2 * th + 6 * noise(p * 9)) * ank + .0060 * np.sin(th * 3 + z * 13 + 4 * noise(p * 5)) * (1 - kn) + .006 * (fbm(p * 10, 3) - .45) - .0035 * bump(z - CUFF - .022, .0022)
    return smax(d, CUFF - z, .004)
def feet_(p):
    """Bed socks, with the toes up."""
    q = p.copy(); sd = np.sign(q[..., 0]); q[..., 0] = np.abs(q[..., 0]); a = q - V(.120, .575, -1.052); c, s = np.cos(.30), np.sin(.30); a = np.stack([c * a[..., 0] - s * a[..., 1], s * a[..., 0] + c * a[..., 1], a[..., 2]], -1); l = np.stack([a[..., 0], a[..., 2] + .042, a[..., 1]], -1)
    c, s = np.cos(-.30), np.sin(-.30); l = np.stack([l[..., 0], c * l[..., 1] - s * l[..., 2], s * l[..., 1] + c * l[..., 2]], -1)
    d = smin(ellipsoid(l, (.004, .038, .072), (.0440, .0390, .0960)), ellipsoid(l, (0, .046, -.010), (.0360, .0440, .0420)), .02); d = smin(d, capsule(l, (0, .05, -.012), (0, .20, -.020), .040), .022); d = d + .0022 * np.sin(l[..., 1] * 190 + 5 * noise(l * 26)) * bump(l[..., 2] - .020, .030) + .004 * (fbm(l * 24, 3) - .45); return smax(d, p[..., 2] + .90, .004)
def jacket_(p):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]; q = p.copy(); q[..., 0] = np.abs(x); d = smin(ellipsoid(p, (0, .66, -.01), (.200, .19, .128)), ellipsoid(p, (0, .82, .055), (.190, .165, .100)), .06); d = smin(d, smin(capsule(q, HIPS, KNEES, .099, .075), ellipsoid(p, (0, .60, -.01), (.198, .103, .133)), .05), .045); d = smin(d, capsule(q, (.10, .965, .095), (.165, .930, .110), .062), .05)
    a = np.arctan2(x, .25 - z); d = d + .0072 * np.sin(y * 52 + 5 * np.abs(x) * 6 + 5 * noise(p * 7)) * np.exp(-((y - .72) / .07) ** 2) + .0050 * np.sin(a * 16 + 3 * noise(p * 6) + y * 6) + .010 * (fbm(p * 9, 3) - .45)
    front = step(.10, .04, z); d = d - .0022 * step(.0170, .0150, np.abs(x - .006)) * front + .0016 * bump(np.abs(x - .006) - .0125, .0012) * front; px = np.maximum(np.abs(x + .098) - .040, np.abs(y - .862) - .046); d = d - (.0024 * step(.0012, -.0012, px) - .0014 * bump(px + .004, .0012)) * front
    for b in BUTTONS: d = d - .0020 * step(.0072, .0060, np.hypot(x - .006, y - b)) * front
    hem = z + .185 + .012 * np.sin(x * 14 + 1) + .25 * np.maximum(np.abs(x) - .15, 0); d = smax(d, -hem, .004); return smax(d, y - 1.000, .012)
def paint_cloth():
    A = pic('quilt_a')
    def fine(p, k): return (noise(p * 340) - .5) * .0006 + (fbm(p * 26, 3) - .5) * (.0030 if k == 0 else .0022) + (.0010 * np.sin(p[..., 0] * 700) * np.sin(p[..., 2] * 700) * .3 if k in (1, 2, 3) else 0) + (.0011 * np.abs(np.sin(p[..., 0] * 520)) if k == 6 else 0)
    def paint(ids):
        def f(p, n, ao, cav, s):
            s = ids[s]; c = np.zeros((len(p), 3)); x, y, z = p.T; k = s == 0; out = np.abs(x + .10) - .60; u = x + np.sign(x + .10) * np.where(out > -.01, np.maximum(.55 - y, 0), 0); u = np.where((z < -1.79), x, u); xx, yy = ((u * .92) % 1.) * A.shape[1] - .5, ((z + np.maximum(y - .62, 0)) % 1.) * A.shape[0] - .5
            C = np.stack([map_coordinates(A[..., q], [yy, xx], order=1, mode='wrap') for q in range(3)], -1); c[k] = C[k]; c[s == 1] = V(.74, .73, .68); c[s == 2] = V(.62, .60, .53); c[s == 3] = V(.70, .69, .64) * (1 - .10 * (np.sin(x[s == 3] * 230) > .6))[:, None]; st = (s == 1) & (np.abs(np.where(np.abs(x) < .25, y - .905, z + .085)) < .0016); c[st] *= .70
            # striped flannel, with a dark cord down the front
            for i in (4, 5):
                k = s == i; X = np.abs(x[k]); w = np.arctan2(X - .119, y[k] - .590) * .072 if i == 4 else (lambda q: np.arctan2(x[k], .060 - z[k]) * .165 * (1 - q) + x[k] * q)(step(-.09, -.17, z[k])); t = (w + 2.) % .0230; a = np.tile(V(.52, .56, .60), (k.sum(), 1)); a = mix(a, [.105, .150, .245], step(.0010, .0, np.abs(t - .0075) - .0036)); a = mix(a, [.400, .110, .090], step(.0008, .0, np.abs(t - .0175) - .0008)); c[k] = a * (.84 + .3 * fbm(p[k] * 60, 3))[:, None]
            k = s == 5; P = p[k]; a = c[k]; pf = P[:, 2] < .08; px = np.maximum(np.abs(P[:, 0] + .098) - .040, np.abs(P[:, 1] - .862) - .046); cord = np.maximum(bump(np.abs(P[:, 0] - .006) - .0160, .0014), np.maximum(bump(px, .0016), bump(P[:, 1] - .895, .0014) * (px < 0))) * pf; a = mix(a, [.090, .110, .190], cord)
            for b in BUTTONS: r = np.hypot(P[:, 0] - .006, P[:, 1] - b); a = mix(a, V(.70, .67, .58) * (1 - .6 * step(.0011, .0007, np.abs(r - .0018)))[:, None], step(.0070, .0062, r) * pf)
            c[k] = a; k = s == 6; c[k] = V(.30, .27, .22) * (.62 + .42 * np.abs(np.sin(x[k] * 520)) + .2 * noise(p[k] * 420))[:, None]
            c = c * (.86 + .22 * fbm(p * 24, 3))[:, None]; return c * (.34 + .66 * np.maximum(ao, 0) ** .9)[:, None] * clamp(.72 + .30 * cav, .5, 1.1)[:, None], np.full(len(p), .95), np.zeros(len(p))
        return f
    return fine, paint
def made_of(name, parts):
    sh = []
    for k, F_, a, b, s_, m in parts: v, t = mesh_region(F_, a, b, s_, m); t, nn = orient(F_, v, t); sh.append((k, F_, v, t, nn))
    fine, paint = paint_cloth(); sculpt.bake(name, sh, 2048, paint(np.array([q[0] for q in sh])), fine, ao_scale=2.2, detail=1.0)
def bed():
    made_of('dark_bed', ((2, base_, (-.75, .28, -1.84), (.55, .56, .29), .0075, 5200), (3, pillow_, (-.72, .48, .02), (.52, 1.02, .32), .0062, 4200), (4, legs_, (-.25, .47, -.97), (.25, .74, .14), .0048, 7000), (5, jacket_, (-.27, .48, -.24), (.27, 1.02, .20), .0048, 6000), (6, feet_, (-.24, .48, -1.14), (.24, .74, -.88), .0040, 3000)))
def quilt():
    """It is in one piece, so that somebody can pull it off you: episodes/meet_your_match/quilt.gdshader."""
    made_of('dark_quilt', ((0, quilt_, (-.84, .19, -1.92), (.64, 1.03, .11), .0085, 17000), (1, sheet_, (-.80, .50, -.16), (.60, 1.03, .11), .0050, 5200)))
    # how high it is, for whatever is dropped on it, and how high you are, for the quilt when it is on the move
    X, Z = np.meshgrid(np.arange(-.80, .605, .04), np.arange(-1.84, .121, .04)); H = np.zeros(X.shape); U = np.full(X.shape, .52)
    for y in np.arange(.30, 1.03, .004): q = np.stack([X, np.full(X.shape, y), Z], -1); H = np.where(np.minimum(quilt_(q), sheet_(q)) < 0, y, H); U = np.where(under_(q) < 0, np.maximum(U, y), U)
    from scipy.ndimage import maximum_filter, gaussian_filter as soft
    O = np.maximum(soft(maximum_filter(U, 5), 1.3), U)                                                      # and pulled tight across
    json.dump(dict(x0=-.80, z0=-1.84, step=.04, w=X.shape[1], h=X.shape[0], y=[round(float(v), 3) for v in H.ravel()], under=[round(float(v), 3) for v in U.ravel()], over=[round(float(v), 3) for v in O.ravel()]), open(os.path.join(OUT, '..', 'episodes', 'meet_your_match', 'lap.json'), 'w'))

# ---------------------------------------------------------------- the shade in the corners, as in the clinics
SPAN = 10.
def faces(): w, d, a, g = ROOM[1] - ROOM[0], ROOM[3] - ROOM[2], .05, .10; b = a + w + g; return dict(front=(a, a, w, TALL), back=(a, a + TALL + g, w, TALL), floor=(a, a + 2 * TALL + 2 * g, w, d), ceiling=(b, a, w, d), left=(b, a + d + g, d, TALL), right=(b, a + d + TALL + 2 * g, d, TALL))
def shade():
    from PIL import Image; from embreex import rtcore_scene; from embreex.mesh_construction import TriangleMesh; f32 = lambda a: np.ascontiguousarray(a, np.float32)
    things = [load_tris('dark_room', skip=('door', 'key')), load_tris('dark_table', only=('table',)) + V(.81, 0, 0), load_tris('dark_bed'), shell()]; sc = rtcore_scene.EmbreeScene(); TriangleMesh(sc, np.concatenate(things).astype(np.float32)); n = 1024; g = np.random.RandomState(4); x0, x1, z0, z1 = ROOM
    im = np.ones((n, n)); got = np.zeros((n, n), bool); u = (np.arange(n) + .5) / n * SPAN; U, W_ = np.meshgrid(u, u)
    for side, (a, b, w, h) in faces().items():
        m = (U > a - .04) & (U < a + w + .04) & (W_ > b - .04) & (W_ < b + h + .04); p, q = clamp(U[m] - a, .002, w - .002), clamp(W_[m] - b, .002, h - .002); o = 0 * p
        P, N = dict(front=(np.c_[x0 + p, q, o + z0], (0, 0, 1)), back=(np.c_[x0 + p, q, o + z1], (0, 0, -1)), floor=(np.c_[x0 + p, o, z0 + q], (0, 1, 0)), ceiling=(np.c_[x0 + p, o + TALL, z0 + q], (0, -1, 0)), left=(np.c_[o + x0, q, z0 + p], (1, 0, 0)), right=(np.c_[o + x1, q, z0 + p], (-1, 0, 0)))[side]; N = V(*N); O = P + N * .003; ao = 0 * o
        for i in range(96): d = g.normal(size=P.shape); d /= np.linalg.norm(d, axis=1)[:, None]; d = d + N; d /= np.maximum(np.linalg.norm(d, axis=1), 1e-6)[:, None]; t = np.minimum(np.asarray(sc.run(f32(O), f32(d), dists=np.full(len(P), 1.1, np.float32), query='DISTANCE')), 1.1) / 1.1; ao += t ** .6 / 96
        im[m] = clamp(ao / .97, 0, 1) ** 1.5; got |= m
    k_ = gaussian_filter(got.astype(float), 1.2); im = np.where(got, gaussian_filter(np.where(got, im, 0), 1.2) / np.maximum(k_, 1e-6), 1); Image.fromarray(np.round(im * 255).astype(np.uint8)).save(os.path.join(OUT, 'dark_shade.png'), optimize=True); print('shade', im.min(), im.mean())

if __name__ == '__main__':
    for k_ in sys.argv[1:] or ['room', 'table', 'lighter', 'bed', 'quilt', 'shade']: globals()[k_]()
