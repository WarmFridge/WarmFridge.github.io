#!/usr/bin/env python3
"""The house in "It Never Rains...": python3 tools/build_storm_props.py [cellar floor den tele wreck yard sofa adrift rim shade]
The basement: you stand at the origin and look along -z up the stairs, at the door. The living room: you sit at the origin and look along -z at the television, with that same door left of it and the big window right of it.
The flat walls of both are listed in walls(): episodes/it_never_rains/rooms.gd builds them out of rooms.json, with the shade out of art/storm_shade.png."""
import json, os, sys
import numpy as np
from hard import *
from hard import OUT, _grime, _o
from build_motel_props import rrect, slab, panelled, hinge, knob, bottle, canister, crumple, load_tris, gloss, china, pull
from build_clinic_props import quad
from build_dark_props import ball, tiled, bakelite
from things import *
tau = 2 * np.pi; HERE = os.path.dirname(os.path.abspath(__file__)); hand_font = lambda s: __import__('PIL.ImageFont', fromlist=['x']).truetype(os.path.join(HERE, 'fonts', 'reenie_beanie.ttf'), s)
# ---------------------------------------------------------------- the basement
H, UP, N = 2.25, 2.45, 11; RISE, GO, FOOT = UP / N, .235, -.98; HEAD = FOOT - (N - 1) * GO
L_, R_, FAR, NEAR = -2.4, 1.85, -3.7, 1.5; SX = (-.60, .30); HOLE = (-.62, .32, -3.40, -.50); TOP = 4.90; DOOR = (-.55, .25, 1.96); PANE = (-2.35, -1.45, 1.60, 2.02); BULGE = (.50, 1.76, 2.06); POST = (-.42, -.46)
# ---------------------------------------------------------------- the living room
DL, DR, DF, DB, DH = -2.7, 2.4, -2.9, 1.3, 2.45; DDOOR = (-1.62, -.82, 1.96); WIN = (.86, 2.14, .78, 2.02); ARCH = (-1.75, -.65, 2.02); KL = -4.3
def walls():
    """[which part of the house, what it is made of, metres to one repeat, a corner, along, up, how long, how high, which way it looks]"""
    X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1); r = []; a = r.append; B_, S_, P_, L2, C_, W_ = ('block', 1.2), ('slab', 2.), ('plaster', 2.), ('lino', 1.), ('carpet', 1.), ('panel', 1.2)
    lo = lambda *q: a(['cellar', *q]); up = lambda *q: a(['shaft', *q]); de = lambda *q: a(['den', *q])
    lo(*B_, (L_, 0, FAR), X, Y, BULGE[0] - L_, H, (0, 0, 1)); lo(*B_, (BULGE[1], 0, FAR), X, Y, R_ - BULGE[1], H, (0, 0, 1)); lo(*B_, (BULGE[0], BULGE[2], FAR), X, Y, BULGE[1] - BULGE[0], H - BULGE[2], (0, 0, 1))
    lo(*B_, (L_, 0, FAR), Z, Y, NEAR - FAR, H, (1, 0, 0)); lo(*B_, (L_, 0, NEAR), X, Y, R_ - L_, H, (0, 0, -1))
    z0, z1, y0, y1 = PANE; lo(*B_, (R_, 0, FAR), Z, Y, z0 - FAR, H, (-1, 0, 0)); lo(*B_, (R_, 0, z1), Z, Y, NEAR - z1, H, (-1, 0, 0)); lo(*B_, (R_, 0, z0), Z, Y, z1 - z0, y0, (-1, 0, 0)); lo(*B_, (R_, y1, z0), Z, Y, z1 - z0, H - y1, (-1, 0, 0)); lo(*S_, (L_, 0, FAR), X, Z, R_ - L_, NEAR - FAR, (0, 1, 0))
    x0, x1, zf, zn = HOLE; up(*P_, (x0, H, zf), Z, Y, zn - zf, TOP - H, (1, 0, 0)); up(*P_, (x1, H, zf), Z, Y, zn - zf, TOP - H, (-1, 0, 0)); up(*P_, (x0, H, zn), X, Y, x1 - x0, TOP - H, (0, 0, -1)); up(*P_, (x0, TOP, zf), X, Z, x1 - x0, zn - zf, (0, -1, 0))
    up(*P_, (x0, H, zf), X, Y, DOOR[0] - x0, TOP - H, (0, 0, 1)); up(*P_, (DOOR[1], H, zf), X, Y, x1 - DOOR[1], TOP - H, (0, 0, 1)); up(*P_, (DOOR[0], UP + DOOR[2], zf), X, Y, DOOR[1] - DOOR[0], TOP - UP - DOOR[2], (0, 0, 1)); up(*P_, (DOOR[0], H, zf), X, Y, DOOR[1] - DOOR[0], UP - H - .02, (0, 0, 1))
    d0, d1, dh = DDOOR; w0, w1, s0, s1 = WIN
    for q in ((DL, 0, d0 - DL, DH), (d0, dh, d1 - d0, DH - dh), (d1, 0, w0 - d1, DH), (w0, 0, w1 - w0, s0), (w0, s1, w1 - w0, DH - s1), (w1, 0, DR - w1, DH)): de(*W_, (q[0], q[1], DF), X, Y, q[2], q[3], (0, 0, 1))
    a0, a1, ah = ARCH; de(*P_, (DL, 0, DF), Z, Y, a0 - DF, DH, (1, 0, 0)); de(*P_, (DL, 0, a1), Z, Y, DB - a1, DH, (1, 0, 0)); de(*P_, (DL, ah, a0), Z, Y, a1 - a0, DH - ah, (1, 0, 0)); de(*P_, (DR, 0, DF), Z, Y, DB - DF, DH, (-1, 0, 0)); de(*P_, (DL, 0, DB), X, Y, DR - DL, DH, (0, 0, -1)); de(*C_, (DL, 0, DF), X, Z, DR - DL, DB - DF, (0, 1, 0)); de(*P_, (DL, DH, DF), X, Z, DR - DL, DB - DF, (0, -1, 0))
    k0, k1 = -2.6, .3; de(*P_, (KL, 0, k0), Z, Y, k1 - k0, DH, (1, 0, 0)); de(*P_, (KL, 0, k0), X, Y, DL - .12 - KL, DH, (0, 0, 1)); de(*P_, (KL, 0, k1), X, Y, DL - .12 - KL, DH, (0, 0, -1)); de(*L2, (KL, 0, k0), X, Z, DL - KL, k1 - k0, (0, 1, 0)); de(*P_, (KL, DH, k0), X, Z, DL - KL, k1 - k0, (0, -1, 0)); return r
def tris(r): o, u, v, w, h = r[3:8]; o, u, v = V(*o), V(*u) * w, V(*v) * h; return [(o, o + u, o + u + v), (o, o + u + v, o + v)]
def shell(*parts): return np.array([t for r in walls() if r[0] in parts for t in tris(r)])
def lerp(a, b, t): return a + (b - a) * t
def old(tone=(.235, .165, .105), wear=.6): return wood(tone, tuple(np.array(tone) * .42), wear=wear, gloss=.8, crack=.5, fine=.8)
def brass_(t, r=.10): return iron(t, r)
def fnt(s, bold=True, kind='Sans'): return letters(s, bold, kind)

def cellar():
    k = Kit(); rs = np.random.RandomState(12); x0, x1 = SX; xm, xw = (x0 + x1) / 2, x1 - x0
    # ---- the stairs: open at the back, worn hollow in the middle of every tread
    k._node = 'stairs'
    for i in range(1, N):
        z = FOOT - (i - .5) * GO; P = [[V(xm + (xw - .036) * (a / 10 - .5), y - (.006 * np.exp(-((a / 10 - .5) / .22) ** 2) if top else 0), z + zz) for a in range(11)] for y, zz, top in ((i * RISE - .038, .137, 0), (i * RISE - .006, .143, 0), (i * RISE - .001, .136, 1), (i * RISE, .10, 1), (i * RISE, -.10, 1), (i * RISE - .004, -.137, 0), (i * RISE - .038, -.137, 0), (i * RISE - .038, .137, 0))]
        k.grid([q[::-1] for q in P], 'tread', 45, grain=0); [k.box((xm + s * (xw / 2 - .019), i * RISE - .019, z), (.002, .036, .272), 'tread', 0, 2) for s in (-1, 1)]; [k.bolt((xm + s * (xw / 2 - .030), i * RISE + .0005, z + q), (0, 1, 0), .0045, 'iron') for s in (-1, 1) for q in (-.08, .07)]
    a = np.arctan2(RISE, GO); L = np.hypot(UP, N * GO) + .02
    for x in (x0 + .001, x1 - .001):
        with k.at(T(x, UP / 2 - .062, FOOT + .02 - N * GO / 2) @ R('x', a)): k.box((0, 0, 0), (.040, .250, L), 'old', .005, 2)
    up_ = lambda z: (FOOT - z) * RISE / GO; xr = x0 + .010                                                         # a rail on the left, on three posts, and two boards someone added
    for z in (FOOT + .03, -1.72, -2.42): k.box((xr - .034, up_(z) + .42, z), (.040, 1.02, .085), 'old', .006, 1)
    for d, s in ((.92, .066), (.50, .038)): p0, p1 = V(xr - .034, up_(FOOT + .10) + d, FOOT + .10), V(xr - .034, up_(-2.60) + d, -2.60); k.loft([[p0 + (p1 - p0) * t + V(s * .5 * np.sin(q), .040 * np.cos(q), 0) for q in np.arange(10) / 10 * tau] for t in np.linspace(0, 1, 6)], 'rail', (True, True), 50, grain=2)
    # ---- the iron post by your left hand, and the board on it: how high the water stood, and when
    k._node = 'post'
    px, pz = POST; k.lathe([(.0, H - .17), (.075, H - .17), (.075, H - .182), (.0455, H - .186), (.0455, .016), (.080, .012), (.080, .0), (.0, .0)], 'post', 24, 35); k.parts[-1]['v'] += V(px, 0, pz); k.pivot['nail'] = V(px + .0, 1.215, pz + .074)
    with k.at(T(px, .74, pz + .0585)): k.box((0, 0, 0), (.105, 1.06, .024), 'marks', .0025, 1)
    for y in (.32, 1.16): k.tube([V(px + .049 * np.cos(q) * (1 if np.sin(q) < .4 else 1.18), y, pz + (.049 * np.sin(q) if np.sin(q) < .4 else .0735)) for q in np.arange(20) / 20 * tau], .0030, 'steel', 6, closed=True)
    with k.node('nail'), k.at(T(*k.pivot['nail'])): k.rod((0, 0, -.02), (0, .012, .036), .0030, 'steel', 8); k.rod((0, .0118, .035), (0, .0125, .0372), .0058, 'steel', 10)
    with k.node('beam'): k.box((px, H - .235, (-.50 + NEAR) / 2 - .02), (.14, .13, NEAR + .50 + .1), 'old', .006, 2)                      # the beam it carries
    # ---- the wall that is on its way in: two boards across, two props from the floor, wedges
    k._node = 'props'
    b0, b1, bt = BULGE; bm = (b0 + b1) / 2
    for y in (.72, 1.52): k.box((bm, y, FAR + .135), (b1 - b0 + .10, .19, .050), 'new', .004, 0)
    for x in (b0 + .22, b1 - .22):
        k.box((x, 1.14, FAR + .185), (.090, 1.20, .050), 'new', .004, 1); p, q = V(x, 1.30, FAR + .22), V(x, .03, FAR + 1.18); d = q - p; ln = np.linalg.norm(d)
        with k.at(look((p + q) / 2, d)): k.box((0, 0, 0), (.090, .090, ln), 'new', .004, 2)
        k.box((x, .022, FAR + 1.26), (.30, .044, .14), 'new', .004, 0); [k.bolt((x + s * .11, .044, FAR + 1.26), (0, 1, 0), .010, 'steel', 'hex') for s in (-1, 1)]; k.prism([(-.06, 0), (.06, 0), (.06, .035)], .07, 'new', .001); k.parts[-1]['v'] = k.parts[-1]['v'] @ np.array([[0, 0, 1], [0, 1, 0], [1, 0, 0]]).T + V(x, 1.31, FAR + .245)
        for y in (.72, 1.52): [k.bolt((x + s * .026, y + t * .05, FAR + .211), (0, 0, 1), .0055, 'steel') for s in (-1, 1) for t in (-1, 1)]
    def skin(broken):                                                                                         # the piece of wall itself, bellied in, with the crack down it
        n, m = 40, 60; P = np.zeros((m + 1, n + 1, 3)); u, v = np.meshgrid(np.linspace(b0, b1, n + 1), np.linspace(0, bt, m + 1)); e = np.minimum(np.minimum(u - b0, b1 - u) / .28, np.minimum(v / .3, (bt - v) / .25)); P[..., 0], P[..., 1] = u, v; P[..., 2] = FAR + .062 * step(0, 1, e) * np.exp(-((v - 1.06) / .62) ** 2); return P
    with k.node('bulge'): k.grid(skin(0)[:, ::-1], 'crackwall', 60, grain=1)
    # ---- the window high in the wall: a well in the blocks, an iron frame
    k._node = 'well'
    z0, z1, y0, y1 = PANE; zm, ym = (z0 + z1) / 2, (y0 + y1) / 2; w_, h_ = z1 - z0, y1 - y0
    for y, s in ((y0, 1), (y1, -1)): k.box((R_ + .11, y - s * .010, zm), (.225, .020, w_ + .04), 'sill', .003, 2)
    for z, s in ((z0, 1), (z1, -1)): k.box((R_ + .11, ym, z - s * .010), (.225, h_, .020), 'sill', .003, 1)
    with k.node('frame'):
        for y in (y0 + .016, y1 - .016): k.box((R_ + .125, y, zm), (.026, .032, w_), 'sash', .003, 2)
        for z in (z0 + .016, zm, z1 - .016): k.box((R_ + .125, ym, z), (.022, h_, .030 if z != zm else .022), 'sash', .003, 1)
        k.box((R_ + .102, y1 - .028, zm - .10), (.022, .012, .060), 'brass', .003, 2)
    # ---- washer, dryer, and what stands on them
    k._node = 'laundry'
    for z, n in ((-2.12, 'wash'), (-1.46, 'dry')):
        with k.at(T(1.52, 0, z) @ R('y', -np.pi / 2)):
            k.loft([[V(x, y, z_) for x, z_ in rrect(.63 - 2 * o, .60 - 2 * o, .022, 4)][::-1] for y, o in ((.04, .006), (.046, 0), (.885, 0), (.897, .004), (.900, .012))], 'white', (True, True), 40, grain=1); [k.rod((sx * .27, 0, sz * .25), (sx * .27, .045, sz * .25), .018, 'rubber', 10) for sx in (-1, 1) for sz in (-1, 1)]
            k.loft([[V(sx * .315, y, z_) for sx in (-1, 1) for y, z_ in (((.90, -.30), (1.05, -.30), (1.055, -.265), (.90, -.205))[::sx])] for _ in (0,)] and [[V(x, y, z_) for y, z_ in ((.90, -.30), (.90, -.200), (1.050, -.262), (1.056, -.300))] for x in (-.315, .315)], 'white', (True, True), 40, grain=0)
            with k.at(T(0, .972, -.231) @ R('x', -np.arctan2(.062, .150))): k.box((.0, .0, .002), (.56, .110, .004), 'dash_' + n, .001, 1); [(k.rod((x, .0, .004), (x, .0, .026), .024, 'chrome', 18), k.box((x, .012, .027), (.004, .022, .003), 'black', 0, 1)) for x in (((.19), (-.06)) if n == 'wash' else (.17,))]
            if n == 'wash': k.box((0, .903, .045), (.44, .008, .40), 'white', .003, 0); k.box((0, .908, .235), (.16, .010, .022), 'chrome', .003, 0)
            else: k.loft([[V(x, .47 + y, z_) for x, y in rrect(.42 - 2 * o, .44 - 2 * o, .05, 5)] for z_, o in ((.300, 0), (.308, .003), (.310, .012))], 'white', (False, True), 40, grain=1); k.box((.165, .47, .316), (.020, .12, .014), 'chrome', .004, 1)
    with k.at(T(1.60, .905, -1.24) @ R('y', -1.35)): k.box((0, .13, 0), (.19, .26, .070), 'soap', .002, 1)
    P = [];                                                                                                    # washing nobody folded
    crumple(k, (1.46, .945, -1.60), V(.20, .055, .17), 'linen', rs, 22, 12, .30); crumple(k, (1.40, .985, -1.66), V(.12, .045, .10), 'stripe', rs, 20, 10, .34)
    k.tube(curve([V(1.80, .96, -1.46), V(1.815, 1.10, -1.46), V(1.80, 1.30, -1.44), V(1.835, 1.38, -1.43)], 5), .050, 'foil', 14); k.tube([V(1.84, 1.50, -1.03), V(1.84, .10, -1.03)], .010, 'copper', 8)
    # ---- a bench by your right hand
    k._node = 'bench'
    bx0, bx1, bz0, bz1, by = .54, 1.02, -.66, .16, .92
    for i in range(4): d = (bx1 - bx0) / 4; k.box((bx0 + d * (i + .5), by - .020, (bz0 + bz1) / 2 + rs.uniform(-.005, .005)), (d - .003, .040, bz1 - bz0), 'bench', .005, 2)
    for x in (bx0 + .05, bx1 - .05):
        for z in (bz0 + .06, bz1 - .06): k.box((x, (by - .04) / 2, z), (.062, by - .04, .062), 'bench', .006, 1)
    k.box((bx0 + .025, by - .095, (bz0 + bz1) / 2), (.022, .105, bz1 - bz0 - .06), 'bench', .004, 2); k.box(((bx0 + bx1) / 2, .26, (bz0 + bz1) / 2), (bx1 - bx0 - .04, .022, bz1 - bz0 - .06), 'old', .003, 2)
    for x, z, r_, h, m in ((.70, -.45, .080, .19, 'can_a'), (.86, -.30, .070, .16, 'can_b'), (.72, -.10, .082, .20, 'can_c')):
        with k.at(T(x, .272, z) @ R('y', x * 9)): canister(k, r_, h, m)
    with k.at(T(.90, by, -.56) @ R('y', .4)): k.lathe([(.036, .105), (.039, .107), (.040, .103), (.040, .004), (.037, .0), (.0, .0)], 'can_b', 20); [k.tube([V(a_, .02, b), V(a_ * 2.6, .19, b * 2.4)], .0050, 'new', 6) for a_, b in ((.012, .004), (-.010, .010), (.0, -.012))]; [k.box((a_ * 3.0, .21, b * 2.8), (.020, .050, .008), 'bristle', .002, 1) for a_, b in ((.012, .004), (-.010, .010), (.0, -.012))]
    k.rod((.80, by + .012, -.02), (.93, by + .012, .06), .0035, 'steel', 7); k.rod((.72, by + .014, -.07), (.80, by + .013, -.02), .0130, 'red', 10, .003, .0105)
    # ---- the breaker box on the end wall, left of the stairs
    k._node = 'box'
    bx, bh = -1.18, 1.42; k.pivot['lid'] = V(bx - .185, bh, FAR + .098)
    with k.at(T(bx, bh, FAR)):
        k.box((0, 0, .003), (.37, .56, .006), 'greybox', .001, 1); [k.box((s * .184, 0, .046), (.004, .56, .092), 'greybox', .001, 1) for s in (-1, 1)]; [k.box((0, s * .279, .046), (.37, .004, .092), 'greybox', .001, 0) for s in (-1, 1)]; k.box((0, -.01, .060), (.235, .46, .004), 'greybox', .001, 1)
        for i in range(8):
            for s in (-1, 1): k.box((s * .034, .165 - i * .047, .070), (.056, .040, .020), 'black', .002, 0); k.box((s * .020, .165 - i * .047, .083), (.018, .014, .012), 'black', .002, 0)
        [k.rod((x, .28, .045), (x, .36, .045), .014, 'steel', 12) for x in (-.09, .02, .10)]; [k.tube(curve([V(x, .35, .045), V(x + .01, .55, .040), V(x + .01, H - bh, .040)], 5), .0085, 'cable', 8) for x in (-.09, .02, .10)]
    with k.node('lid'), k.at(T(*k.pivot['lid'])): k.box((.187, 0, 0), (.372, .562, .006), 'greybox', .002, 1); k.box((.187, 0, -.0035), (.20, .40, .001), 'whatfor', .0002, 1, R('y', np.pi)); k.box((.352, .0, .006), (.022, .055, .008), 'steel', .003, 1); k.box((.187, .17, .0036), (.15, .075, .0012), 'warn', .0003, 1)
    # ---- shelves on the left with what a house puts by. The jars are on their own: they walk
    k._node = 'shelf'
    sz0, sz1, sx0, sx1 = -2.55, -1.20, L_ + .02, L_ + .34; levels = (.34, .80, 1.26, 1.70); szm = (sz0 + sz1) / 2
    for z in (sz0 + .02, szm, sz1 - .02): [k.box((x, .93, z), (.036, 1.86, .036), 'old', .004, 1) for x in (sx0 + .02, sx1 - .02)]
    for y in levels: k.box(((sx0 + sx1) / 2, y - .012, szm), (sx1 - sx0, .024, sz1 - sz0), 'old', .003, 2)
    def jar(r_, h, m): k.lathe([(.0, h + .010), (r_ * .80, h + .009), (r_ * .83, h - .008), (r_ * .79, h - .010)], 'ring', 20); k.lathe([(r_ * .77, h - .010), (r_ * .80, h - .018), (r_, h - .034), (r_, .010), (r_ * .92, .0), (.0, .0)], m, 20, 50); k.box((0, h * .42, r_ - .0008), (r_ * .95, h * .30, .0020), 'label', .0003, 1)
    J = [(-1.36, 1.26, .046, .165, 'jam'), (-1.49, 1.26, .043, .150, 'peach'), (-1.62, 1.26, .046, .165, 'bean'), (-1.75, 1.26, .043, .150, 'peach'), (-1.99, 1.26, .046, .165, 'jam'), (-2.12, 1.26, .043, .150, 'bean'), (-1.40, .80, .046, .165, 'peach'), (-1.55, .80, .046, .165, 'jam')]
    for i, (z, y, r_, h, m) in enumerate(J): k.pivot[f'jar{i}'] = V(sx1 - .10, y, z)
    for i, (z, y, r_, h, m) in enumerate(J):
        with k.node(f'jar{i}'), k.at(T(sx1 - .10, y, z) @ R('y', np.pi / 2 + rs.uniform(-.6, .6))): jar(r_, h, m)
    for y, z, w, h, d, m in ((.34, -1.50, .44, .30, .27, 'xmas'), (.34, -2.12, .46, .27, .28, 'taxes'), (1.70, -1.56, .40, .24, .27, 'taxes2'), (1.70, -2.20, .42, .26, .27, 'xmas2')):
        with k.at(T((sx0 + sx1) / 2 + .01, y + h / 2, z) @ R('y', np.pi / 2 + rs.uniform(-.07, .07))): k.box((0, 0, 0), (w, h, d), 'cardboard', .004, 0); k.box((0, 0, d / 2 + .0006), (w * .80, h * .52, .0010), m, .0002, 1); k.box((0, h / 2 + .001, 0), (w * .98, .002, .05), 'tape', 0, 0)
    for z, r_, h, m in ((-1.80, .085, .20, 'can_a'), (-1.98, .070, .17, 'can_c'), (-2.15, .085, .20, 'can_b'), (-2.36, .078, .18, 'can_a')):
        with k.at(T((sx0 + sx1) / 2, .80, z) @ R('y', z * 5)): canister(k, r_, h, m)
    # ---- the water heater in the far corner, and pipes along the wall
    k._node = 'heater'
    with k.at(T(-1.98, 0, -3.26)):
        k.lathe([(.0, 1.50), (.10, 1.50), (.235, 1.475), (.250, 1.455), (.250, .11), (.240, .10), (.0, .10)], 'white', 30, 40); [k.rod((.17 * np.cos(q), 0, .17 * np.sin(q)), (.17 * np.cos(q), .10, .17 * np.sin(q)), .014, 'black', 8) for q in (.4, 2.5, 4.6)]
        with k.at(R('y', .75) @ T(0, .42, .247)): k.box((0, 0, 0), (.17, .22, .030), 'greybox', .006, 1); k.rod((.0, -.02, .014), (.0, -.02, .040), .030, 'red', 16)
        with k.at(R('y', .75) @ T(0, 1.0, .2495)): k.box((0, 0, 0), (.16, .24, .0016), 'heater', .0003, 1)
        for x, m in ((-.10, 'copper'), (.10, 'copper')): k.tube(curve([V(x, 1.49, 0), V(x, 1.78, 0), V(x, 1.90, -.10), V(x + .02, 1.93, -.36)], 5), .012, m, 8)
        k.tube(curve([V(0, 1.50, 0), V(0, 1.80, 0), V(-.05, 1.92, -.12), V(-.10, 2.0, -.40)], 5), .052, 'foil', 14)
    for y in (1.905, 1.955): k.tube([V(-2.0, y, FAR + .045), V(L_ + .5, y, FAR + .045)], .011, 'copper', 8); k.tube(curve([V(L_ + .045, y, FAR + .3), V(L_ + .045, y, -1.0), V(L_ + .045, y, 1.4)], 3), .011, 'copper', 8)
    # ---- behind you, for whoever turns round: boxes, a mower under a sheet, a sledge on the wall
    k._node = 'behind'
    for x, z, w, h, d, m in ((-1.9, 1.10, .52, .40, .44, 'taxes'), (-1.36, 1.18, .44, .34, .38, 'xmas'), (-1.88, 1.12, .44, .33, .36, 'xmas2'), (1.36, 1.12, .50, .44, .42, 'taxes2')):
        y = .40 if m == 'xmas2' else 0
        with k.at(T(x, y + h / 2, z) @ R('y', np.pi + rs.uniform(-.25, .25))): k.box((0, 0, 0), (w, h, d), 'cardboard', .005, 0); k.box((0, 0, d / 2 + .0006), (w * .80, h * .5, .0010), m, .0002, 1)
    crumple(k, (.10, .30, 1.10), V(.50, .42, .32), 'linen', rs, 30, 16, .22)
    with k.at(T(.95, 1.25, NEAR - .05) @ R('z', 1.45)): [k.box((0, s * .11, -.02), (1.0, .022, .030), 'red', .005, 0) for s in (-1, 1)]; [k.box((0, .055 * q, .0), (.92, .046, .012), 'new', .003, 0) for q in (-1.5, -.5, .5, 1.5)]
    # ---- the drain, the bulb, the ring the cord runs through
    k._node = 'mesh'
    k.rod((.78, .0, -1.32), (.78, .006, -1.32), .085, 'iron', 26); [k.box((.78 + q * .022, .0065, -1.32), (.008, .0014, np.sqrt(max(.07 ** 2 - (q * .022) ** 2, 0)) * 2), 'gap', 0, 2) for q in range(-3, 4)]
    k.pivot['bulb'] = V(.62, 1.955, -1.10)
    k._node = 'beam'
    with k.at(T(.62, 0, -1.10)): k.rod((0, H - .182, 0), (0, H - .215, 0), .046, 'china', 20); k.rod((0, H - .21, 0), (0, H - .262, 0), .021, 'china', 16); k.tube(curve([V(.022, H - .235, 0), V(.030, 1.86, .002), V(.031, 1.62, .0)], 4), .0012, 'steel', 5)
    with k.node('bulb'), k.at(T(*k.pivot['bulb'])): k.lathe([(.013, .040), (.014, .026), (.022, .008), (.030, -.014), (.028, -.032), (.018, -.045), (.0, -.049)], 'glasswhite', 20, 60)
    k.tube([V(-.30, H - .175, -.55), V(-.30, H - .20, -.55)], .0035, 'steel', 6); k.tube([V(-.30 + .013 * np.cos(q), H - .213 + .013 * np.sin(q), -.55) for q in np.arange(16) / 16 * tau], .0028, 'steel', 6, closed=True)
    k._node = 'mesh'
    # ---- the note tied to the post, and the peg on the end of the cord
    k.pivot['note'] = V(9, 0, 0); k.pivot['peg'] = V(10, 0, 0)
    with k.node('note'), k.at(T(9, 0, 0)): k.box((0, -.062, 0), (.092, .124, .0010), 'note', .0002, 1)
    with k.node('peg'), k.at(T(10, 0, 0)): k.loft([[V(x, r_ * np.cos(q), r_ * np.sin(q)) for q in np.arange(14) / 14 * tau] for x, r_ in ((-.066, .006), (-.064, .011), (-.050, .0150), (0, .0135), (.050, .0150), (.064, .011), (.066, .006))], 'peg', (True, True), 50, grain=0)
    # ---- the frame of the door, the door, and its handle with the cord on it. This lot goes with the house
    d0, d1, dh = DOOR; zf = HOLE[2]
    with k.node('case'):
        for x, s in ((d0, -1), (d1, 1)): k.box((x + s * .035, UP + dh / 2, zf + .010), (.070, dh + .07, .020), 'gloss', .004, 1); k.box((x + s * .008, UP + dh / 2, zf - .055), (.016, dh, .13), 'gloss', .002, 1)
        k.box(((d0 + d1) / 2, UP + dh + .035, zf + .011), (d1 - d0 + .14, .070, .022), 'gloss', .004, 0); k.box(((d0 + d1) / 2, UP + dh + .008, zf - .055), (d1 - d0, .016, .13), 'gloss', .002, 0); k.box(((d0 + d1) / 2, UP - .010, zf - .04), (d1 - d0 + .02, .024, .16), 'old', .005, 0)
        k.box((d1 + .008, UP + .98, zf - .052), (.004, .090, .050), 'brass', .001, 1)
    W = d1 - d0 - .010; k.pivot['door'] = V(d0 + .004, UP + .006, zf - .040); k.pivot['pull'] = V(0, 0, 0)
    with k.node('door'), k.at(T(*k.pivot['door'])):
        panelled(k, W, dh - .014, .036, [(.105, .20, W - .105, .84), (.105, 1.00, W / 2 - .045, 1.82), (W / 2 + .045, 1.00, W - .105, 1.82)], 'gloss')
        for s in (1, -1):
            with k.at(T(W - .056, .985, .018 * s) @ (S(1) if s > 0 else R('y', np.pi))): slab(k, .044, .16, .008, ((0, 0), (0, .002), (.002, .0032)), 'brass'); k.to(T(0, .025, 0)); knob(k, .027, .050, 'brass', .019)
        k.box((W - .003, .985, 0), (.010, .10, .022), 'brass', .002, 1); [(k.tube(curve([V(W * .5 + a_ * .02, 1.93 - q * .06, .0184) for q, a_ in enumerate((0, 1, -1, 0))], 3), .0008, 'gap', 4)) for _ in (0,)]
        for y in (.22, 1.70):
            with k.at(T(0, y, .018)): hinge(k)
    # ---------------------------------------------------------------- what is written on things
    def marks(im, d):
        W_, H_ = im.size; d.rectangle((0, 0, W_, H_), fill=(214, 204, 176)); rs_ = np.random.RandomState(5); [d.line((x, 0, x + rs_.randint(-14, 14), H_), fill=(190, 176, 142), width=2) for x in rs_.randint(0, W_, 26)]; y = lambda m: H_ * (1 - (m - .21) / 1.06)
        for m, t in ((.31, "'58"), (.47, "'64"), (.60, "'72"), (.79, "'85"), (.98, "'97")): Y = y(m); d.line((8, Y + 4, W_ - 10, Y - 3), fill=(44, 40, 52), width=7); d.line((12, Y + 8, W_ - 20, Y + 2), fill=(80, 74, 86), width=3); d.text((W_ / 2 + 4, Y - 38), t, fill=(38, 34, 48), font=hand_font(92), anchor='mm')
        d.text((W_ / 2, y(.98) - 98), 'water', fill=(38, 34, 48), font=hand_font(64), anchor='mm')
    def crackpic():
        """The painted blocks again, with a crack that has been watched for years."""
        from PIL import Image, ImageDraw; z = 1024; w_, h__ = b1 - b0, bt; A = np.asarray(Image.open(os.path.join(OUT, 'storm_block_a.png')).convert('RGB')); n = int(1024 / 1.2); W_, H_ = int(w_ * n), int(h__ * n); xs = (np.arange(W_) / n + b0) / 1.2 * 1024; ys = (-(h__ - np.arange(H_) / n)) / 1.2 * 1024; im = Image.fromarray(A[ys.astype(int) % 1024][:, xs.astype(int) % 1024]); d = ImageDraw.Draw(im); r = np.random.RandomState(8); c = n * .2; P = []; x, y = W_ * .84, -4.
        while y < H_: P.append((x, y)); st = r.rand(); x, y = (x + r.uniform(-6, 6), y + r.uniform(20, 60)) if st < .45 else (x - r.uniform(20, 90), y + r.uniform(-4, 14)); x = max(x, W_ * .10)
        for wd, co in ((26, (120, 112, 96)), (15, (60, 54, 46)), (9, (16, 14, 12))): d.line(P, fill=co, width=wd, joint='curve')
        for f, a_, b_ in ((.22, 1, 60), (.45, -1, 80), (.62, 1, 90), (.80, -1, 50)): q = P[int(len(P) * f)]; d.line([q, (q[0] + a_ * b_ * .5, q[1] + 26), (q[0] + a_ * b_, q[1] + 20 + b_ * .3)], fill=(18, 16, 14), width=5, joint='curve')
        for f, t, dx, dy in ((.10, '3/61', -150, 14), (.30, '4/78', 40, 40), (.47, '6/90', 60, 30), (.60, '5/03', 70, 50), (.74, '4/11', 90, 10), (.86, 'JUNE', 90, 40), (.93, 'JULY', 110, 20)): q = P[min(int(len(P) * f), len(P) - 1)]; d.line((q[0] - 34, q[1] - 6, q[0] + 34, q[1] + 6), fill=(150, 28, 22), width=7); d.text((np.clip(q[0] + dx, 90, W_ - 90), min(q[1] + dy, H_ - 60)), t, fill=(150, 28, 22), font=hand_font(118), anchor='mm', stroke_width=2, stroke_fill=(150, 28, 22))
        return np.asarray(im, float) / 255.
    CR = crackpic()
    def crackwall(g):
        u, v = (g.w[:, 0] - b0) / (b1 - b0), 1 - g.w[:, 1] / bt; x, y = clamp(u * CR.shape[1] - .5, 0, CR.shape[1] - 1), clamp(v * CR.shape[0] - .5, 0, CR.shape[0] - 1); C = np.stack([map_coordinates(CR[..., q], [y, x], order=1) for q in range(3)], -1) ** 1.0; C, r = _grime(g, C, np.full(len(C), .86), .5); return C, r, np.zeros(len(C))
    def lin(c): return c
    def word(t, bg, fg, s, W_=512, H_=256, f=None): return image((W_, H_, lambda im, d: (d.rectangle((0, 0, *im.size), fill=bg), [d.text((im.size[0] / 2, im.size[1] * (j + .5) / len(t)), q, fill=fg, font=(f or hand_font)(s), anchor='mm') for j, q in enumerate(t)])), .85, .5)
    def note(im, d):
        W_, H_ = im.size; d.rectangle((0, 0, W_, H_), fill=(236, 214, 120)); [d.line((0, y, W_, y), fill=(206, 186, 110), width=2) for y in range(70, H_, 58)]
        for j, t in enumerate(("Basement door", "won't catch.", "PULL CORD,", "hang it on", "the nail.")): d.text((W_ / 2, 74 + j * 88), t, fill=(30, 34, 90), font=hand_font(84), anchor='mm', stroke_width=1, stroke_fill=(30, 34, 90))
    def whatfor(im, d): W_, H_ = im.size; d.rectangle((0, 0, W_, H_), fill=(224, 220, 204)); [d.line((0, y, W_, y), fill=(150, 146, 134), width=2) for y in range(0, H_, H_ // 8)]; [d.text((W_ * (.27 if j % 2 == 0 else .73), H_ * (j // 2 + .5) / 8), t, fill=(40, 40, 90), font=hand_font(46), anchor='mm') for j, t in enumerate(('kitchen', 'stove', 'den', 'stove', 'fridge', 'washer', 'porch', 'dryer', 'bath', 'dryer', 'hall', 'heater', 'cellar', 'heater', '?', 'pump'))]; d.line((W_ / 2, 0, W_ / 2, H_), fill=(150, 146, 134), width=2)
    def dash(t): return image((896, 176, lambda im, d: (d.rectangle((0, 0, *im.size), fill=(52, 58, 62)), d.rectangle((8, 8, im.size[0] - 9, im.size[1] - 9), outline=(190, 190, 182), width=3), d.text((150, 88), t, fill=(214, 210, 196), font=fnt(44), anchor='mm'), [d.arc((x - 62, 26, x + 62, 150), 140, 400, fill=(200, 196, 184), width=4) for x in ((752, 352) if t == 'WASHWELL' else (720,))])), .4, .4)
    def soap(im, d): W_, H_ = im.size; d.rectangle((0, 0, W_, H_), fill=(222, 96, 34)); [d.ellipse((W_ / 2 - r, H_ * .42 - r, W_ / 2 + r, H_ * .42 + r), fill=c) for r, c in ((150, (238, 200, 60)), (112, (222, 96, 34)), (84, (238, 226, 200)))]; d.text((W_ / 2, H_ * .42), 'SUDS', fill=(26, 50, 120), font=fnt(66), anchor='mm'); d.text((W_ / 2, H_ * .84), 'FAMILY SIZE', fill=(238, 226, 200), font=fnt(40), anchor='mm')
    def heater(im, d): W_, H_ = im.size; d.rectangle((0, 0, W_, H_), fill=(204, 196, 60)); write_lines(d, W_, [(60, 'CAUTION', 54, (30, 26, 20), 'Sans'), (150, 'HOT WATER', 34, (30, 26, 20), 'Sans'), (210, '40 GALLONS', 34, (30, 26, 20), 'Sans'), (300, 'DO NOT STORE', 28, (30, 26, 20), 'Sans'), (340, 'ANYTHING HERE', 28, (30, 26, 20), 'Sans')])
    box_ = (168, 128, 82)
    mats = dict(tread=old((.300, .225, .150), .9), old=old(), rail=old((.215, .130, .080), .35), bench=old((.290, .215, .140), .8), new=wood((.470, .350, .200), (.330, .215, .110), wear=.2, gloss=.75, crack=.2, fine=1.), peg=old((.330, .225, .130), .9), post=paint((.300, .055, .045), .6, (.17, .10, .07), .8, .45), steel=iron((.24, .24, .24), .20), copper=brass_((.235, .125, .075)), foil=tin((.45, .45, .46), .10), sill=flat((.40, .39, .35), .85), sash=paint((.110, .120, .115), .55, (.17, .10, .07), .9, .5),
        white=enamel((.62, .61, .57), .30), linen=cloth((.52, .50, .45), 900.), stripe=cloth((.17, .22, .30), 800.), can_a=paint((.17, .22, .15), .6, (.27, .27, .26), .8, .42), can_b=paint((.36, .13, .09), .55, (.27, .27, .26), .8, .42), can_c=tin((.31, .31, .30), .55), bristle=flat((.090, .070, .045), .95), red=flat((.36, .055, .040), .35), greybox=paint((.255, .270, .275), .30, (.30, .29, .27), .3, .5), cable=flat((.42, .41, .37), .6), ring=brass_((.50, .40, .20)),
        jam=flat((.110, .016, .018), .08, 0, .8), peach=flat((.420, .200, .050), .08, 0, .8), bean=flat((.105, .125, .040), .08, 0, .8), label=word(['1996'], (222, 214, 190), (60, 50, 70), 150, 200, 140), cardboard=flat((.315, .225, .135), .92, 0, 1.0), tape=flat((.36, .27, .14), .35), xmas=word(['XMAS'], box_, (30, 26, 30), 210), xmas2=word(['XMAS', 'lights'], box_, (30, 26, 30), 150), taxes=word(['TAXES', '88 - 94'], box_, (30, 26, 30), 150), taxes2=word(["Dad's", 'things'], box_, (30, 26, 30), 150),
        gap=flat((.008, .007, .006), .95, 0, 0), china=china((.60, .585, .52), .4), glasswhite=flat((.60, .58, .52), .15, 0, .2), gloss=gloss((.56, .54, .47), .12, (.38, .34, .27), (.50, .48, .42)), marks=image((240, 2400, marks), .85, .55), crackwall=(crackwall, None), note=image((512, 690, note), .9, .2), whatfor=image((400, 800, whatfor), .85, .35), warn=word(['DANGER'], (220, 90, 20), (20, 16, 14), 84, 400, 200, fnt), dash_wash=dash('WASHWELL'), dash_dry=dash('DRYWELL'), soap=image((512, 700, soap), .6, .5), heater=image((320, 480, heater), .6, .5))
    see = [(x, y_, z) for x in (-.25, .0, .25) for y_ in (1.15, 1.45, 1.70) for z in (-.20, .20)] + [(-.6, 1.5, .1), (.4, 1.6, -.6)]
    k.bake('storm_cellar', 2048, mats, 40, .016, eyes=see, away=.35, walls=shell('cellar', 'shaft'), loose=('note', 'peg', 'door', 'bulb', 'lid', 'nail', 'frame', *[f'jar{i}' for i in range(8)]))

# ---------------------------------------------------------------- the floor over your head, in the fourteen pieces it comes apart in. Every piece has its middle as its origin
def bits():
    x0, x1, zf, zn = HOLE; A = [(L_ - .1, -1.5), (-1.5, x0), (x1, 1.10), (1.10, R_ + .1)]; Z = [(FAR - .1, -2.1), (-2.1, zn), (zn, NEAR + .1)]; return [(*a, *z) for a in A for z in Z] + [(x0, x1, zn, .5), (x0, x1, .5, NEAR + .1)]
def floor():
    k = Kit(); x0, x1, zf, zn = HOLE; tear = lambda n, e: .16 * (noise(np.array([[n * 1.37 + 3, e * 5.1, .5]]))[0] - .5) * (0 if e in (x0, x1, L_ - .1, R_ + .1, zn, FAR - .1, NEAR + .1) else 1); rs = np.random.RandomState(3)
    for i, (a, b, c, d) in enumerate(bits()):
        k.pivot[f'f{i}'] = V((a + b) / 2, H, (c + d) / 2)
        with k.node(f'f{i}'):
            for n in range(int(np.ceil((c + 5) / .14)), int(np.ceil((d + 5) / .14))):
                z = n * .14 - 5; u, v = a + tear(n, a), b + tear(n, b); k.box(((u + v) / 2, H + .012, z + .07 - .0), (v - u, .022, .1375), 'board', .0015, 0)
            k.box(((a + b) / 2, H + .034, (c + d) / 2), (b - a - .02, .018, d - c - .02), 'carpet', .003, 0)
            for q in range(-6, 6):
                x = q * .41 + .08
                if not a <= x < b or abs(x - x0) < .04 or abs(x - x1) < .04: continue
                u, v = c + tear(q + 40, c), d + tear(q + 40, d); k.box((x, H - .088, (u + v) / 2), (.044, .176, v - u), 'joist', .003, 2)
                if x + .41 < b and i in (0, 4, 7, 10): zz = (c + d) / 2 + .1; [k.box((x + .205, H - .088, zz + s * .012), (.41, .040, .016), 'joist', .002, 0, R('z', s * .33)) for s in (-1, 1)]
            if a == x1 or b == x0: xx = x1 + .022 if a == x1 else x0 - .022; (k.box((xx, H - .088, (max(c, zf) + min(d, zn)) / 2), (.044, .176, min(d, zn) - max(c, zf)), 'joist', .003, 2) if c < zn else None)
            if (a, c) == (x0, zn): k.box(((a + b) / 2, H - .088, zn + .022), (b - a, .176, .044), 'joist', .003, 0)
    for i, P in ((6, [(.52, .03, -3.6), (.53, .03, -2.9), (.52, .034, -2.15)]), (7, [(.52, .034, -2.05), (.53, .03, -1.4), (.62, .02, -1.12)]), (13, [(-.30, .03, .55), (-.28, .03, 1.3)])):
        with k.node(f'f{i}'): k.tube(curve([V(x, H - .182 + y - .03, z) for x, y, z in P], 5), .0055, 'cable', 6)
    mats = dict(board=old((.330, .240, .150), .35), joist=old((.300, .215, .135), .45), carpet=cloth((.33, .20, .10), 300.), cable=flat((.42, .41, .37), .6)); k.bake('storm_floor', 1024, mats, 32, .014, loose=tuple(f'f{i}' for i in range(14)), walls=shell('cellar'), eyes=[(0, 1.5, 0)])

# ---------------------------------------------------------------- the living room
def tufted(w, h, d, mat, k, c, r=.045, puff=.022, n=10):
    """A cushion: a box with round edges and a belly on top."""
    P = []
    for i in range(n + 1):
        t = i / n * np.pi; y = -np.cos(t) * h / 2; o = (1 - np.sin(t) ** .35) * r; P.append([V(c[0] + x, c[1] + y + puff * (np.sin(t / 2) ** 6) * (1 - (2 * x / w) ** 4) * (1 - (2 * z / d) ** 4) * (y > 0), c[2] + z) for x, z in rrect(w - 2 * o, d - 2 * o, r, 5)][::-1])
    last = P[-1]; k.loft(P, mat, (True, False), 60, grain=0); m = 9; X = np.linspace(-1, 1, m); ww, dd = w / 2 - r, d / 2 - r; k.grid([[V(c[0] + x * ww, c[1] + h / 2 + puff * (1 - x ** 4) * (1 - z ** 4) - .0005, c[2] + z * dd) for x in X] for z in X], mat, 60)
def den():
    from PIL import Image, ImageDraw
    k = Kit(); rs = np.random.RandomState(21); d0, d1, dh = DDOOR; w0, w1, s0, s1 = WIN
    def along(a, b, n, prof, mat, y=0., cut=6): a, b = V(a[0], y, a[1]), V(b[0], y, b[1]); k.loft([[a + (b - a) * t + V(0, yy, 0) + V(*n) * z for yy, z in prof] for t in np.linspace(0, 1, cut)], mat, (True, True), 40, grain=2 if abs(b[2] - a[2]) > abs(b[0] - a[0]) else 0)
    sk = [(.0, .0), (.0, .014), (.080, .014), (.092, .009), (.098, .0)]; cr = [(0, 0), (0, .012), (-.018, .040), (-.050, .046), (-.060, .010), (-.062, 0)][::-1]
    for a, b, n in (((DL, DF), (d0 - .07, DF), (0, 0, 1)), ((d1 + .07, DF), (DR, DF), (0, 0, 1)), ((DR, DF), (DR, DB), (-1, 0, 0)), ((DL, ARCH[0] - .07), (DL, DF), (1, 0, 0)), ((DL, DB), (DL, ARCH[1] + .07), (1, 0, 0)), ((DR, DB), (DL, DB), (0, 0, -1))): along(a, b, n, sk, 'trim')
    for a, b, n in (((DL, DF), (DR, DF), (0, 0, 1)), ((DR, DF), (DR, DB), (-1, 0, 0)), ((DL, DB), (DL, DF), (1, 0, 0)), ((DR, DB), (DL, DB), (0, 0, -1))): along(a, b, n, cr, 'trim', DH)
    for x, s in ((d0, -1), (d1, 1)): k.box((x + s * .035, dh / 2 + .02, DF + .010), (.070, dh + .11, .020), 'trim', .004, 1); k.box((x + s * .008, dh / 2, DF - .06), (.016, dh, .12), 'trim', .002, 1)
    k.box(((d0 + d1) / 2, dh + .038, DF + .011), (d1 - d0 + .14, .072, .022), 'trim', .004, 0); k.box(((d0 + d1) / 2, dh + .008, DF - .06), (d1 - d0, .016, .12), 'trim', .002, 0); k.box(((d0 + d1) / 2, .006, DF - .05), (d1 - d0, .012, .12), 'dark', .003, 0)
    a0, a1, ah = ARCH
    for z, s in ((a0, -1), (a1, 1)): k.box((DL - .06, ah / 2, z + s * .008), (.15, ah, .016), 'trim', .003, 1); k.box((DL + .009, ah / 2 + .035, z + s * .035), (.018, ah + .07, .070), 'trim', .004, 1)
    k.box((DL - .06, ah + .008, (a0 + a1) / 2), (.15, .016, a1 - a0), 'trim', .003, 2); k.box((DL + .010, ah + .035, (a0 + a1) / 2), (.020, .070, a1 - a0 + .14), 'trim', .004, 2)
    # ---- the window: one big pane and one either side of it, a sill with things on it, curtains
    wm = (w0 + w1) / 2; ww = w1 - w0
    for x, s in ((w0, -1), (w1, 1)): k.box((x + s * .032, (s0 + s1) / 2, DF + .010), (.066, s1 - s0 + .13, .022), 'trim', .004, 1); k.box((x + s * .006, (s0 + s1) / 2, DF - .06), (.012, s1 - s0, .13), 'trim', .002, 1)
    k.box((wm, s1 + .036, DF + .012), (ww + .16, .072, .026), 'trim', .004, 0); k.box((wm, s1 + .006, DF - .06), (ww, .012, .13), 'trim', .002, 0); k.box((wm, s0 - .012, DF + .020), (ww + .18, .026, .20), 'trim', .006, 0); k.box((wm, s0 - .055, DF + .008), (ww + .12, .060, .016), 'trim', .003, 0)
    for x in (w0 + .020, w0 + .285, w1 - .285, w1 - .020): k.box((x, (s0 + s1) / 2, DF - .085), (.040, s1 - s0, .045), 'trim', .005, 1)
    for y in (s0 + .020, s1 - .020): k.box((wm, y, DF - .085), (ww, .040, .045), 'trim', .005, 0)
    for a, b in ((w0 + .04, w0 + .265), (w1 - .265, w1 - .04)): k.box(((a + b) / 2, (s0 + s1) / 2, DF - .085), (b - a, .022, .028), 'trim', .003, 0)
    k.rod((w0 - .30, s1 + .16, DF + .085), (w1 + .25, s1 + .16, DF + .085), .0125, 'brass', 12)
    for x in (w0 - .32, w1 + .24):
        with k.at(T(x, s1 + .16, DF + .085)): k.add(*ball(.024, 14, 9), 'brass', 80)
    for a, b, sd in ((w0 - .28, w0 + .04, 1), (w1 - .04, w1 + .22, 2)):
        n, m = 44, 18; P = []
        for j in range(m + 1): t = j / m; y = s1 + .15 - 1.80 * t; pin = np.exp(-((t - .62) / .16) ** 2); P.append([V((a + b) / 2 + ((a - (a + b) / 2) + (b - a) * i / n) * (1 - .42 * pin), y, DF + .085 + (.026 + .012 * t) * np.sin(i / n * tau * 5.5 + .8 * np.sin(t * 3 + sd)) * (1 - .3 * pin)) for i in range(n + 1)])
        k.grid(P, 'curtain', 70, flip=False); k.grid([[q - V(0, 0, .004) for q in r_] for r_ in P], 'curtain', 70, flip=True)
    with k.at(T(w0 + .42, s0 + .001, DF + .035)):                                                      # a plant that has seen better days, a jar of marbles, a china bird
        k.lathe([(.048, .085), (.055, .088), (.056, .078), (.042, .002), (.040, 0), (.0, 0)], 'clay', 22); k.lathe([(.0, .076), (.049, .078)], 'soil', 18)
        for i in range(13): a = i * 2.4; ln = .10 + .07 * rs.rand(); k.grid([[V(np.cos(a) * ln * t + s * .011 * np.sin(t * np.pi) * -np.sin(a), .078 + .16 * t - .17 * t * t * (1 + .4 * rs.rand() * 0), np.sin(a) * ln * t + s * .011 * np.sin(t * np.pi) * np.cos(a)) for s in (-1, 0, 1)] for t in np.linspace(0, 1, 7)], 'leaf', 80); p = k.parts[-1]; k.parts.append({**p, 't': p['t'][:, ::-1], 'v': p['v'] - V(0, .0006, 0)})
    with k.at(T(w1 - .40, s0 + .001, DF + .040)): k.lathe([(.024, .09), (.030, .092), (.040, .080), (.041, .006), (.037, 0), (0, 0)], 'marble', 20)
    # ---- the cabinet under the television, with the recorder and the tapes in it
    cx, cz = .02, -2.56
    for x in (-.52, .52): k.box((cx + x, .28, cz), (.024, .56, .47), 'walnut', .003, 1)
    for y in (.548, .085): k.box((cx, y, cz), (1.08, .026, .49), 'walnut', .005, 0)
    k.box((cx, .33, cz + .01), (1.02, .018, .44), 'walnut', .003, 0); k.box((cx, .30, cz - .225), (1.04, .46, .008), 'dark', .001, 0); k.box((cx, .036, cz + .01), (1.0, .072, .42), 'dark', .002, 0); k.box((cx + .20, .21, cz), (.018, .23, .43), 'walnut', .003, 1)
    with k.at(T(cx - .14, .341, cz + .04)): k.box((0, .045, 0), (.43, .085, .34), 'black', .006, 0); k.box((-.07, .055, .171), (.20, .034, .004), 'gap', .001, 0); k.box((.13, .050, .1715), (.11, .030, .002), 'clockface', .0004, 0); [k.box((.10 + i * .022, .020, .172), (.015, .009, .006), 'grey', .001, 0) for i in range(5)]
    x = cx - .49
    for i in range(15): w = .026 + .002 * rs.rand(); k.box((x + w / 2, .101 + .095, cz + .12 + .01 * rs.rand()), (w - .001, .188, .105), ('tape_a', 'tape_b', 'tape_c', 'black')[rs.randint(4)], .001, 1); x += w
    for i, m in enumerate(('board_a', 'board_b', 'board_c')): k.box((cx + .37, .119 + i * .042, cz + .06), (.28 - i * .015, .040, .22), m, .002, 0)
    # ---- a low table, and what was going on at it
    tx, tz = -.12, -.98; k.loft([[V(tx + x, y, tz + z) for x, z in rrect(1.02 - 2 * o, .50 - 2 * o, .06, 6)][::-1] for y, o in ((.392, .010), (.396, .002), (.414, 0), (.420, .003), (.4215, .010))], 'walnut', (True, True), 40, grain=0); [k.rod((tx + sx * .42, 0, tz + sz * .17), (tx + sx * .38, .395, tz + sz * .15), .016, 'walnut', 12, r2=.022) for sx in (-1, 1) for sz in (-1, 1)]
    ty = .4215
    with k.at(T(tx + .18, ty, tz - .06)): k.lathe([(.074, .062), (.077, .064), (.078, .061), (.060, .020), (.034, .003), (.030, 0), (0, 0)], 'china_b', 28, 50); k.lathe([(.0, .046), (.066, .047)], 'milk', 24); [k.tube([V(np.cos(a) * r_ + .009 * np.cos(q), .049, np.sin(a) * r_ + .009 * np.sin(q)) for q in np.arange(8) / 8 * tau], .0042, 'cereal', 5, closed=True) for a, r_ in ((rs.rand() * tau, rs.rand() ** .5 * .052) for _ in range(26))]; k.tube(curve([V(.03, .050, .02), V(.075, .072, .035), V(.135, .085, .06)], 4), .0035, 'chrome', 6)
    with k.at(T(tx - .30, ty, tz + .04)): k.lathe([(.037, .092), (.040, .094), (.041, .091), (.040, .006), (.037, 0), (0, 0)], 'mug', 24, 50); k.lathe([(0, .078), (.037, .079)], 'coffee', 20); k.tube(curve([V(.039, .076, 0), V(.066, .070, 0), V(.066, .034, 0), V(.039, .022, 0)], 5), .0055, 'mug', 8)
    with k.at(T(tx - .06, ty, tz + .10) @ R('y', .16)): k.box((0, .0012, 0), (.297, .0016, .21), 'drawing', .0002, 0, None); k.parts[-1]['q'] = k.parts[-1]['q'][:, [1, 0, 2]] * V(1, 1, 1)
    for i, (x, z, a) in enumerate(((.13, .10, .5), (.17, .13, 1.9), (.11, .155, -.3), (-.23, .15, 1.2), (.04, -.09, 2.4))): c = V(tx + x, ty + .0045, tz + z); d = V(np.cos(a), 0, np.sin(a)); k.tube([c - d * .042, c + d * .030, c + d * .044], [.0045, .0045, .0012], f'cr{i}', 8)
    with k.at(T(tx + .40, ty, tz + .02) @ R('y', -.2)): k.box((0, .004, 0), (.135, .008, .19), 'guide', .001, 2)
    # ---- the end table by your right arm: a lamp, a photograph
    ex, ez = .98, -.02; k.loft([[V(ex + x, y, ez + z) for x, z in rrect(.46 - 2 * o, .46 - 2 * o, .02, 4)][::-1] for y, o in ((.545, .006), (.550, 0), (.566, 0), (.570, .006))], 'walnut', (True, True), 40, grain=0); [k.box((ex + sx * .19, .27, ez + sz * .19), (.036, .55, .036), 'walnut', .005, 1) for sx in (-1, 1) for sz in (-1, 1)]; k.box((ex, .47, ez), (.38, .13, .38), 'walnut', .004, 0); k.box((ex, .47, ez - .195), (.33, .10, .016), 'walnut', .004, 0)
    k.pivot['lamp'] = V(ex + .06, .570, ez + .05); k.pivot['shade'] = k.pivot['lamp']
    with k.node('lamp'), k.at(T(*k.pivot['lamp'])): k.lathe([(.010, .30), (.012, .275), (.030, .262), (.060, .225), (.078, .165), (.070, .095), (.045, .045), (.058, .022), (.062, .004), (.058, 0), (0, 0)], 'glaze', 30, 50); k.rod((0, .295, 0), (0, .40, 0), .009, 'brass', 12); k.lathe([(.013, .425), (.022, .405), (.029, .380), (.024, .355), (.014, .340)], 'bulb', 18, 60)
    with k.node('shade'), k.at(T(*k.pivot['lamp'])): a = np.arange(33) / 32 * tau; P = [[V(np.cos(q) * r_, y, np.sin(q) * r_) for q in a] for y, r_ in ((.50, .095), (.42, .125), (.34, .155), (.262, .185))]; k.grid(P, 'linen', 60, flip=True); k.grid([[q * V(.985, 1, .985) for q in r_] for r_ in P], 'linen', 60); [k.tube([V(np.cos(q) * r_, y, np.sin(q) * r_) for q in a[:-1]], .0028, 'brass', 5, closed=True) for y, r_ in ((.50, .095), (.262, .185))]
    with k.at(T(ex - .10, .570, ez - .08) @ R('y', -.5) @ R('x', -.20)): k.trim([(-.055, 0), (-.055, .145), (.055, .145), (.055, 0)][::-1], [(0, -.006), (0, .008), (-.012, .008), (-.014, -.006)], 'brass', True, 30); k.box((0, .0725, -.001), (.108, .143, .003), 'photo', .0003, 1); k.box((0, .055, -.030), (.05, .10, .003), 'dark', .001, 1, R('x', .35))
    # ---- on the wall: a clock that runs off the mains, a barometer, the view that came with the frame
    k.pivot['second'] = V(-.52, 1.86, DF + .040); k.pivot['needle'] = V(-.52, 1.40, DF + .032)
    with k.at(T(-.52, 1.86, DF)): k.rod((0, 0, 0), (0, 0, .034), .135, 'cream', 40); k.rod((0, 0, .030), (0, 0, .0355), .120, 'clock', 40); [k.box((np.sin(a) * L * .38, np.cos(a) * L * .38, .037), (w, L, .0014), 'black', .0003, 1, R('z', -a)) for a, L, w in ((tau * (4 + 7 / 60) / 12, .066, .0085), (tau * 7 / 60, .094, .0060))]
    with k.node('second'), k.at(T(*k.pivot['second'])): k.box((0, .030, 0), (.0024, .125, .0010), 'red', .0002, 1); k.rod((0, 0, -.002), (0, 0, .0016), .0060, 'red', 12)
    with k.at(T(-.52, 1.40, DF)): k.lathe([(0, .026), (.082, .026), (.098, .024), (.112, .012), (.114, .0), (0, 0)], 'walnut', 40, 50); k.parts[-1]['v'] = (k.parts[-1]['v'] - V(-.52, 1.40, DF))[:, [0, 2, 1]] * V(1, -1, 1) + V(-.52, 1.40, DF); k.rod((0, 0, .022), (0, 0, .0285), .084, 'baro', 40); k.tube([V(np.cos(q) * .086, np.sin(q) * .086, .029) for q in np.arange(40) / 40 * tau], .0042, 'brass', 7, closed=True)
    with k.node('needle'), k.at(T(*k.pivot['needle'])): k.prism([(-.0018, -.030), (.0018, -.030), (.0028, 0), (.0, .070), (-.0028, 0)], .0012, 'black', 0); k.rod((0, 0, -.001), (0, 0, .003), .0055, 'brass', 12)
    def framed(c, w, h, mat, frame='walnut', b=.040, m=None):
        with k.at(T(*c) @ (m if m is not None else S(1))): k.box((0, 0, .008), (w, h, .006), mat, .0005, 1); k.trim([(-w / 2, -h / 2), (-w / 2, h / 2), (w / 2, h / 2), (w / 2, -h / 2)], [(.004, 0), (.004, .014), (-.004, .020), (-b * .6, .026), (-b, .018), (-b, 0)], frame, True, 35)
    framed((.12, 1.78, DF), .86, .46, 'view'); framed((DR - .002, 1.62, -1.30), .42, .54, 'ship', 'walnut', .035, R('y', -np.pi / 2)); framed((-2.18, 1.52, DF), .34, .44, 'boat', 'brass', .022)
    # ---- the bookcase on the right
    bx = DR - .15
    for z in (-2.35, -1.45): k.box((bx, .56, z), (.27, 1.12, .022), 'walnut', .003, 1)
    for y in (.06, .40, .74, 1.11): k.box((bx, y, -1.90), (.275, .022, .90), 'walnut', .003, 2)
    k.box((DR - .010, .56, -1.90), (.008, 1.10, .90), 'dark', 0, 1)
    for y in (.071, .411, .751):
        z = -2.33
        while z < -1.50:
            w, h = rs.uniform(.018, .048), rs.uniform(.19, .27)
            if rs.rand() < .90: k.box((bx - .02 + rs.uniform(-.01, .01), y + h / 2, z + w / 2), (.17, h, w - .0015), ('book_a', 'book_b', 'book_c', 'book_d', 'book_e')[rs.randint(5)], .003, 1)
            z += w
    with k.at(T(bx, 1.121, -2.12)): k.lathe([(.030, .20), (.034, .20), (.030, .185), (.062, .13), (.070, .08), (.045, .01), (.042, 0), (0, 0)], 'glaze', 26, 50)
    # ---- through the arch: a kitchen like any other
    for z0, z1 in ((-2.58, -1.72), (-.88, .28)):
        zm, zw = (z0 + z1) / 2, z1 - z0; k.box((KL + .30, .46, zm), (.58, .80, zw), 'cream', .004, 1); k.box((KL + .29, .05, zm), (.52, .10, zw), 'dark', .002, 2); k.box((KL + .31, .885, zm), (.63, .038, zw + .02), 'counter', .006, 2); k.box((KL + .16, 1.72, zm), (.32, .62, zw), 'cream', .004, 1)
        for i in range(2): z = z0 + zw * (i + .5) / 2; [(k.box((KL + xx, y, z), (.018, h, zw / 2 - .02), 'cream', .006, 1), k.rod((KL + xx + .012, y + s * h * .36, z + .08), (KL + xx + .030, y + s * h * .36, z + .08), .012, 'chrome', 10)) for xx, y, h, s in ((.598, .44, .70, 1), (.328, 1.72, .58, -1))]
    with k.at(T(KL + .30, .905, -.50)): k.box((0, .10, 0), (.17, .19, .27), 'chrome', .03, 2); [k.box((0, .196, s * .035), (.12, .004, .020), 'gap', 0, 2) for s in (-1, 1)]
    with k.at(T(KL + .28, .905, -2.10)): k.lathe([(.0, .175), (.012, .172), (.014, .155), (.06, .145), (.088, .10), (.092, .05), (.085, .0), (0, 0)], 'red', 26, 50); k.tube(curve([V(0, .13, .08), V(0, .24, .05), V(0, .24, -.05), V(0, .13, -.08)], 5), .007, 'black', 8)
    k.pivot['fan'] = V(.0, 2.13, -1.42)
    with k.at(T(.0, 0, -1.42)): k.lathe([(.075, DH), (.070, DH - .03), (.020, DH - .055), (.013, DH - .06), (.013, 2.24)], 'brass', 24, 50)
    with k.node('fan'), k.at(T(*k.pivot['fan'])):
        k.lathe([(.013, .11), (.09, .095), (.115, .06), (.115, .02), (.095, -.01), (.055, -.030), (.050, -.055), (.02, -.065), (.0, -.066)], 'brass', 30, 45)
        for i in range(5):
            with k.at(R('y', i * tau / 5)): k.box((.155, .026, 0), (.14, .006, .045), 'brass', .002, 0); k.loft([[V(.19 + x, .032 + z * .20 + dy, z) for x, z in rrect(.0001 + 0, .0001, .0, 1)] for dy in ()] or [[V(x, .033 + z * .19 + dy, z) for x, z in [(.20, -.052), (.62, -.070), (.655, -.050), (.655, .050), (.62, .070), (.20, .052)]][::1] for dy in (-.004, .004)][::1], 'walnut', (True, True), 40, grain=0)
        k.tube([V(.03, -.06, .02), V(.032, -.20, .02)], .0010, 'brass', 4)
    # ---- the sofa you are on
    k.pivot['sofa'] = V(0, 0, 0); s_l, s_r = -1.36, .66
    with k.node('sofa'):
        k.box(((s_l + s_r) / 2, .20, .12), (s_r - s_l - .06, .20, .80), 'plaid', .03, 0); [tufted((s_r - s_l - .42) / 3 - .006, .165, .66, 'plaid', k, (s_l + .21 + (s_r - s_l - .42) * (i + .5) / 3, .375, -.02), .040, .018) for i in range(3)]
        for x in (s_l + .105, s_r - .105): P = [[V(x + a, y, z) for a, y in ((-.095, .10), (-.095, .50), (-.105, .57), (-.080, .625), (-.030, .645), (.030, .645), (.080, .625), (.105, .57), (.095, .50), (.095, .10))][::-1] for z in (-.375, -.36, .40, .46)]; P[0] = [q * V(1, .985, 1) + V(x * 0, .006, 0) for q in P[0]]; k.loft(P, 'plaid', (True, True), 50, grain=2)
        for i in range(3): xx = s_l + .21 + (s_r - s_l - .42) * (i + .5) / 3; P = [[V(xx + a * (1 - .06 * abs(t - .5)), .44 + .46 * t, .30 + .13 * t + b * (.4 + .6 * np.sin(np.pi * np.clip(t * .92 + .04, 0, 1)) ** .5)) for a, b in rrect((s_r - s_l - .42) / 3 - .008, .20, .05, 5)][::-1] for t in np.linspace(0, 1, 9)]; k.loft(P, 'plaid', (True, True), 60, grain=0)
        [k.rod((x, 0, z), (x, .11, z), .022, 'walnut', 10) for x in (s_l + .10, s_r - .10) for z in (-.26, .40)]; crumple(k, (-1.02, .60, .16), V(.21, .17, .10), 'knit', rs, 24, 14, .10)
    # ---- the pictures
    def sky(im, a, b, h): W_, H_ = im.size; A = np.asarray(im).copy(); t = np.linspace(0, 1, int(H_ * h))[:, None, None]; A[:int(H_ * h)] = np.array(a) * (1 - t) + np.array(b) * t; im.paste(Image.fromarray(A.astype(np.uint8)))
    def view(im, d):
        W_, H_ = im.size; sky(im, (108, 152, 186), (222, 214, 186), .62); r = np.random.RandomState(3); [d.ellipse((x - w, y - h, x + w, y + h), fill=(238, 232, 218)) for x, y, w, h in ((180, 90, 90, 22), (250, 76, 60, 24), (640, 130, 110, 20), (700, 112, 60, 22))]; d.polygon([(0, H_ * .60), (W_ * .3, H_ * .54), (W_ * .62, H_ * .60), (W_, H_ * .53), (W_, H_), (0, H_)], fill=(122, 126, 76)); d.polygon([(0, H_ * .72), (W_ * .5, H_ * .64), (W_, H_ * .72), (W_, H_), (0, H_)], fill=(196, 160, 74))
        [d.line((x, y, x + r.randint(-6, 7), y - r.randint(14, 40)), fill=(int(170 + 60 * r.rand()), int(130 + 50 * r.rand()), 60), width=3) for x, y in zip(r.randint(0, W_, 900), r.randint(int(H_ * .70), H_ + 20, 900))]; d.rectangle((W_ * .66, H_ * .48, W_ * .74, H_ * .62), fill=(214, 206, 190)); d.polygon([(W_ * .65, H_ * .49), (W_ * .70, H_ * .41), (W_ * .75, H_ * .49)], fill=(130, 60, 48))
    def ship(im, d): W_, H_ = im.size; sky(im, (120, 140, 150), (206, 200, 178), .6); d.rectangle((0, H_ * .6, W_, H_), fill=(66, 96, 104)); [d.line((x, y, x + 50, y), fill=(120, 148, 150), width=3) for x, y in zip(np.random.RandomState(1).randint(0, W_, 60), np.random.RandomState(2).randint(int(H_ * .62), H_, 60))]; d.polygon([(W_ * .3, H_ * .62), (W_ * .74, H_ * .62), (W_ * .66, H_ * .69), (W_ * .36, H_ * .69)], fill=(70, 44, 32)); d.polygon([(W_ * .52, H_ * .2), (W_ * .52, H_ * .60), (W_ * .74, H_ * .58)], fill=(228, 218, 194)); d.polygon([(W_ * .50, H_ * .26), (W_ * .50, H_ * .60), (W_ * .32, H_ * .58)], fill=(212, 200, 174))
    def boat(im, d): W_, H_ = im.size; sky(im, (150, 170, 170), (226, 214, 190), .55); d.rectangle((0, H_ * .55, W_, H_), fill=(110, 128, 84)); [d.ellipse((x - r, y - r, x + r, y + r), fill=c) for x, y, r, c in ((W_ * .3, H_ * .42, 90, (70, 92, 58)), (W_ * .42, H_ * .46, 70, (84, 106, 64)), (W_ * .8, H_ * .48, 60, (76, 98, 60)))]
    def photo(im, d):                                                                                  # the house, the year they moved in
        W_, H_ = im.size; sky(im, (142, 178, 204), (216, 220, 214), .6); d.rectangle((0, H_ * .60, W_, H_), fill=(104, 138, 72)); d.rectangle((W_ * .16, H_ * .34, W_ * .84, H_ * .68), fill=(226, 218, 198)); d.polygon([(W_ * .10, H_ * .36), (W_ * .5, H_ * .14), (W_ * .90, H_ * .36)], fill=(112, 62, 52)); [d.rectangle((W_ * x, H_ * .44, W_ * (x + .13), H_ * .56), fill=(70, 84, 96)) for x in (.24, .62)]; d.rectangle((W_ * .44, H_ * .46, W_ * .55, H_ * .68), fill=(96, 48, 40)); d.text((W_ / 2, H_ * .90), 'Home, 1996', fill=(250, 246, 230), font=hand_font(50), anchor='mm')
    def clock(im, d): W_, H_ = im.size; c = W_ / 2; d.rectangle((0, 0, W_, H_), fill=(232, 224, 200)); [d.line((c + np.sin(a) * W_ * .43, c - np.cos(a) * W_ * .43, c + np.sin(a) * W_ * (.40 if i % 5 else .37), c - np.cos(a) * W_ * (.40 if i % 5 else .37)), fill=(40, 34, 30), width=3 if i % 5 else 8) for i, a in enumerate(np.arange(60) / 60 * tau)]; [d.text((c + np.sin(a) * W_ * .29, c - np.cos(a) * W_ * .29), str(i or 12), fill=(40, 34, 30), font=fnt(58), anchor='mm') for i, a in enumerate(np.arange(12) / 12 * tau)]
    def baro(im, d):
        W_, H_ = im.size; c = W_ / 2; d.rectangle((0, 0, W_, H_), fill=(230, 222, 196)); [d.line((c + np.sin(a) * W_ * .44, c - np.cos(a) * W_ * .44, c + np.sin(a) * W_ * .39, c - np.cos(a) * W_ * .39), fill=(40, 34, 30), width=4) for a in np.linspace(-2.2, 2.2, 45)]
        for a, t in ((-1.9, 'STORMY'), (-1.0, 'RAIN'), (0., 'CHANGE'), (1.0, 'FAIR'), (1.9, 'DRY')): t_ = Image.new('L', (220, 60)); ImageDraw.Draw(t_).text((110, 30), t, fill=255, font=fnt(40, True, 'Serif'), anchor='mm'); t_ = t_.rotate(-np.degrees(a) if abs(a) < 1.6 else 180 - np.degrees(a), expand=True); im.paste((60, 30, 26), (int(c + np.sin(a) * W_ * .30 - t_.width / 2), int(c - np.cos(a) * W_ * .30 - t_.height / 2)), t_)
    def drawing(im, d):                                                                                # a house, a sun. And in the corner somebody has begun on a cloud
        W_, H_ = im.size; d.rectangle((0, 0, W_, H_), fill=(244, 242, 234)); r = np.random.RandomState(4); sc = lambda q, c, w=9: d.line([(x + r.randint(-4, 5), y + r.randint(-4, 5)) for x, y in q], fill=c, width=w, joint='curve'); a = np.linspace(0, 40, 260); sc([(150 + 62 * np.cos(t) * (1 - t / 60), 130 + 62 * np.sin(t) * (1 - t / 60)) for t in a], (244, 196, 40)); [sc([(150 + 80 * np.cos(q), 130 + 80 * np.sin(q)), (150 + 125 * np.cos(q), 130 + 125 * np.sin(q))], (244, 196, 40)) for q in np.arange(9) / 9 * tau]
        sc([(330, 560), (330, 340), (600, 340), (600, 560), (330, 560)], (190, 40, 36)); sc([(300, 345), (465, 210), (630, 345)], (190, 40, 36)); sc([(430, 560), (430, 450), (500, 450), (500, 560)], (90, 60, 40)); [sc([(x, 380), (x + 50, 380), (x + 50, 425), (x, 425), (x, 380)], (50, 90, 170), 6) for x in (355, 525)]; [sc([(x, 600), (x + 8, 560), (x + 14, 600)], (60, 140, 60), 7) for x in range(20, W_ - 20, 26)]; t = np.linspace(0, 90, 420); sc([(790 + (110 + 20 * np.sin(q * .9)) * np.cos(q) * (.4 + .6 * abs(np.sin(q * .37))), 130 + 74 * np.sin(q) * (.4 + .6 * abs(np.sin(q * .31)))) for q in t], (40, 40, 46), 8)
    def guide(im, d): W_, H_ = im.size; d.rectangle((0, 0, W_, H_), fill=(190, 40, 36)); d.text((W_ / 2, 62), 'WHAT\'S ON', fill=(250, 244, 220), font=fnt(58), anchor='mm'); d.rectangle((26, 120, W_ - 26, H_ - 110), fill=(120, 176, 206)); d.ellipse((W_ * .3, H_ * .32, W_ * .7, H_ * .6), fill=(250, 208, 70)); d.text((W_ / 2, H_ - 58), 'THIS WEEK: SUN!', fill=(250, 244, 220), font=fnt(34), anchor='mm')
    def vcr(im, d): im.paste((6, 10, 10), (0, 0, *im.size)); d.text((im.size[0] / 2, im.size[1] / 2), '4:07', fill=(70, 230, 200), font=fnt(66), anchor='mm')
    def spines(tone): return paint(tone, .15, (.5, .47, .40), 0, .6, .1, .5, 0)
    tape = lambda c, t: image((60, 420, lambda im, d: (d.rectangle((0, 0, *im.size), fill=c), d.rectangle((6, 60, 54, 330), fill=(236, 230, 210)), im.paste((40, 40, 90), (8, 90), (lambda t_: t_)(Image.fromarray(np.asarray((lambda L: (ImageDraw.Draw(L).text((110, 22), t, fill=255, font=hand_font(44), anchor='mm'), L)[1])(Image.new('L', (220, 44)))).T[::-1]))))), .4, .3)
    mats = dict(trim=gloss((.56, .52, .42), .10, (.36, .30, .22), (.50, .47, .40)), dark=flat((.030, .020, .014), .9), walnut=wood((.270, .150, .075), (.110, .055, .028), wear=.3, gloss=.42, crack=.15, fine=1.), curtain=cloth((.52, .34, .12), 700.), clay=stone((.36, .17, .10), 0., .5), soil=flat((.035, .025, .018), .95), leaf=flat((.095, .175, .050), .5, 0, .3), marble=flat((.16, .28, .34), .10, 0, .3), black=flat((.020, .020, .022), .45), gap=flat((.006, .006, .006), .95, 0, 0), grey=flat((.20, .20, .20), .5), clockface=image((220, 60, vcr), .15, 0),
        tape_a=tape((30, 30, 34), 'cartoons'), tape_b=tape((60, 30, 30), 'xmas 96'), tape_c=tape((30, 44, 70), 'do not tape'), board_a=spines((.36, .08, .06)), board_b=spines((.08, .20, .32)), board_c=spines((.42, .32, .08)), china_b=china((.30, .42, .52), .2), milk=flat((.66, .64, .56), .25, 0, 0), cereal=flat((.46, .26, .09), .8, 0, .2), chrome=chrome(.15), mug=china((.52, .16, .08), .2), coffee=flat((.045, .020, .010), .08, 0, 0), drawing=image((960, 680, drawing), .9, .1), cr0=flat((.42, .05, .04), .5, 0, 0), cr1=flat((.60, .42, .04), .5, 0, 0), cr2=flat((.04, .13, .36), .5, 0, 0), cr3=flat((.05, .28, .07), .5, 0, 0), cr4=flat((.02, .02, .025), .5, 0, 0), guide=image((400, 560, guide), .35, .2),
        glaze=china((.16, .27, .24), .3), brass=brass((.50, .36, .15), shine=.6, green=.05), bulb=flat((.60, .56, .46), .3, 0, 0), linen=cloth((.58, .50, .36), 500.), photo=image((360, 480, photo), .3, .35), cream=paint((.54, .50, .40), .12, (.5, .47, .40), 0, .45, .1, .7, 0), clock=image((512, 512, clock), .4, .25), red=paint((.42, .045, .035), .10, (.3, .3, .3), .1, .3), baro=image((512, 512, baro), .3, .35), view=image((900, 482, view), .6, .30), ship=image((420, 540, ship), .6, .35), boat=image((400, 520, boat), .6, .35), counter=flat((.50, .42, .30), .35), plaid=(plaid, lambda g: .0006 * fbm(_o(g) * 420, 2)), knit=cloth((.40, .13, .05), 260.),
        book_a=spines((.30, .07, .05)), book_b=spines((.07, .13, .22)), book_c=spines((.11, .19, .10)), book_d=spines((.40, .31, .17)), book_e=spines((.16, .10, .07)))
    see = [(x, y_, z) for x in (-.25, .0, .25) for y_ in (.95, 1.12, 1.35) for z in (-.35, .0)]
    k.bake('storm_den', 2048, mats, 40, .014, eyes=see, away=.40, walls=shell('den'), loose=('fan', 'lamp', 'shade', 'second', 'needle'))

# ---------------------------------------------------------------- the television. Its origin is under its middle, on what it stands on; it looks to +z. The picture is drawn on a mesh of its own, "screen"
TW, TH, TZ, SX, SY, SW, SH = .70, .56, .23, -.075, .30, .50, .395                     # how wide, how high, where its front is; the middle of the picture, and its size
def facing(p, n): f = np.cross(p['v'][p['t'][:, 1]] - p['v'][p['t'][:, 0]], p['v'][p['t'][:, 2]] - p['v'][p['t'][:, 0]]).sum(0); p['t'] = p['t'] if f @ V(*n) > 0 else p['t'][:, ::-1]; return p
def outward(p): v, t = p['v'], p['t']; q = v - v.mean(0); p['t'] = t if np.einsum('ij,ij->i', q[t[:, 0]], np.cross(q[t[:, 1]], q[t[:, 2]])).sum() > 0 else t[:, ::-1]; return p
def glass_at(x, y): a, b = (x - SX) / ((SW + .004) / 2), (y - SY) / ((SH + .004) / 2); return TZ - .023 + .020 * (1 - .5 * a * a - .5 * b * b)
def punched(pitch=5., hole=1.55, px=4):
    """Holes for the sound to come out of."""
    def f(d, W, H):
        s = 2 * px; r = hole * s; [d.ellipse((x - r, y - r, x + r, y + r), fill=(3, 3, 3, 255)) for j, y in enumerate(np.arange(pitch * s * .6, H - r, pitch * s * .866)) for x in np.arange(pitch * s * (.6 if j % 2 else 1.1), W - r, pitch * s)]
    return f
def slots(n, w=.94, t=.42): return lambda d, W, H: [d.rounded_rectangle((W * (1 - w) / 2, H * (i + .5 - t / 2) / n, W * (1 + w) / 2, H * (i + .5 + t / 2) / n), H / n * t / 2, fill=(3, 3, 3, 255)) for i in range(n)]
def tri_(d, x, y, r, up, fill): d.polygon([(x - r, y + r * .62 * up), (x + r, y + r * .62 * up), (x, y - r * .72 * up)], fill=fill)
def telly(k, wreck=False):
    """Gives back its parts by name, for whoever wants to break it."""
    M = k.mats; W, H, fz = TW, TH, TZ; px = .267; pf = fz + .013; G = {}; pale = (196, 190, 172, 255); mark = lambda n, i: G.setdefault(n, []).extend(k.parts[i:]); up = R('x', 0)
    M['veneer'] = scored(timber((.180, .098, .050), (.062, .030, .015), ring=.0042, crack=0, knots=0, wear=.2, gloss=.40, dents=.25), .35, .30); M['case'] = plastic((.047, .045, .044), .46, .35, 1.4, .8, 0); M['panel'] = plastic((.062, .060, .058), .50, .30, .8, .8, 0); M['key'] = plastic((.115, .112, .106), .52, .6, .4, .8, .1); M['gasket'] = flat((.012, .012, .013), .10, 0, .4); M['smoke'] = flat((.018, .015, .014), .09, 0, .3); M['steel'] = chrome(.25); M['foot'] = rubber()
    with k.fine(.85): G['sleeve'] = [outward(k.loft([[V(x, .29 + y, z) for x, y in rrect(W - 2 * o, H - .02 - 2 * o, .012, 3)] for z, o in ((-.158, .003), (-.155, 0), (-.03, 0), (.10, 0), (.206, 0), (.210, .003))], 'veneer', (False, False), 40, grain=2))]
    # ---- the front: a frame, a face that dips towards the picture, and the black edge of the glass
    with k.fine(1.5):
        i = len(k.parts); k.trim([(-W / 2 + .006, .026), (-W / 2 + .006, H - .006), (W / 2 - .006, H - .006), (W / 2 - .006, .026)], [(.004, fz - .024), (.004, fz + .004), (.001, fz + .0095), (-.006, fz + .0110), (-.0095, fz + .0095), (-.0095, fz + .0040), (-.0125, fz + .0030), (-.0125, fz - .024)], 'case', True, 40, 0); mark('frame', i)
        n = 7; rr = lambda a, b, r, c=(SX, SY): [(c[0] + x, c[1] + y) for x, y in rrect(a, b, r, n)]; L = [[V(x, y, z) for x, y in q] for q, z in ((rr(.680, .518, .010, (0, .290)), fz + .006), (rr(SW + .064, SH + .064, .030), fz + .006), (rr(SW + .062, SH + .062, .032), fz + .0125), (rr(SW + .054, SH + .054, .038), fz + .0132), (rr(SW + .046, SH + .046, .042), fz + .0100), (rr(SW + .014, SH + .014, .054), fz - .0060), (rr(SW + .004, SH + .004, .058), fz - .0118))]
        G['face'] = [facing(k.loft(L, 'case', (False, False), 34, grain=0), (0, 0, 1))]; Q = [L[-1]] + [[V(x, y, glass_at(x, y) + e) for x, y in rr(SW - s, SH - s, .060)] for s, e in ((.004, .0022), (.014, .0016), (.018, .0004))]; G['gasket'] = [facing(k.loft(Q, 'gasket', (False, False), 70, grain=0), (0, 0, 1))]
    # ---- what you work it with
    with k.fine(2.2):
        i = len(k.parts); lab = lambda t, y, x=0, w=.05, h=.0068, s=.62: P_(art(int(w * 9000), int(h * 9000), lambda d, A, B: block(d, (A / 2, B / 2), t, B * s, pale, .85, 1.15, 2.2)), w, h, T(px + x, y, pf), age=.1, rough=.6)
        k.box((px, .297, fz + .008), (.122, .476, .010), k.on('panel', P_(art(400, 820, punched()), .100, .205, T(px, .1715, pf), rough=.95, age=0, tall=-.0016), lab('CHANNEL', .4635), lab('VOLUME', .4205), lab('POWER', .3425, -.026, .036), lab('TONE', .3425, .028, .036)), .0025, 1); G['panel'] = k.parts[i:]; i = len(k.parts)
        k.box((px, .497, pf), (.086, .036, .004), 'case', .0015, 0); k.box((px, .497, pf + .0014), (.076, .026, .0024), k.on('smoke', P_(art(300, 104, lambda d, A, B: (block(d, (A * .42, B * .5), '03', B * .52, (150, 24, 14, 255), .9, 1., 2.4), d.ellipse((A * .82, B * .42, A * .87, B * .58), fill=(24, 96, 30, 255)))), .076, .026, T(px, .497, pf + .0026), age=0, rough=.09)), .0008, 0)
        sym = lambda s: art(140, 90, lambda d, A, B: tri_(d, A / 2, B / 2, B * .30, s, pale) if s in (1, -1) else (d.rectangle((A * .34, B * .44, A * .66, B * .56), fill=pale), s == '+' and d.rectangle((A * .455, B * .24, A * .545, B * .76), fill=pale)))
        for y, a, b in ((.446, -1, 1), (.403, '-', '+')):
            for x, s in ((-.023, a), (.023, b)):
                k.box((px + x, y, pf + .0004), (.040, .023, .0020), 'gasket', .0005, 0)
                with k.at(T(px + x, y, pf)): slab(k, .036, .019, .004, ((0, -.001), (0, .0044), (.0008, .0056), (.0022, .0060)), k.on('key', P_(sym(s), .030, .0193, T(0, 0, .0060), age=.45, rough=.7)), 3, False, 40)
        with k.at(T(px - .026, .365, pf)): slab(k, .034, .024, .0045, ((0, -.001), (0, .0030), (.0010, .0044), (.0026, .0048)), 'key', 3, False, 40); k.rod((.024, 0, -.002), (.024, 0, .0016), .0028, 'red', 12)
        with k.at(T(px + .028, .369, pf) @ R('x', np.pi / 2)): k.lathe([(0, .0215), (.0098, .0213), (.0112, .0200), (.0116, .0040), (.0150, .0022), (.0156, .0002)], k.on('key', P_(art(60, 90, lambda d, A, B: d.rectangle((A * .4, 0, A * .6, B), fill=pale)), .012, .012, T(0, .0214, -.006) @ R('x', -np.pi / 2), age=.2)), 24); [k.box((.0116 * np.cos(a), .0118, .0116 * np.sin(a)), (.0016, .0150, .0016), 'key', .0004, 1, R('y', -a)) for a in np.arange(16) / 16 * tau]
        k.box((px, .305, pf + .0004), (.106, .030, .0030), k.on('panel', P_(art(560, 150, lambda d, A, B: (block(d, (A * .46, B / 2), 'COLOR  TINT  BRIGHT', B * .22, pale, .8, 1.05, 2.), tri_(d, A * .93, B * .5, B * .10, -1, pale))), .100, .0268, T(px, .305, pf + .0019), age=.35)), .0008, 0); mark('keys', i)
        i = len(k.parts); k.box((SX, .0445, fz + .0068), (.096, .0165, .0028), k.on('steel', P_(art(760, 130, lambda d, A, B: block(d, (A / 2, B / 2), 'CLEARVIEW', B * .56, (22, 22, 24, 255), 1.05, 1.25, 2.4)), .092, .0157, T(SX, .0445, fz + .0082), age=.15, rough=.5, metal=0., tall=-.0002)), .0008, 0); mark('badge', i)
    # ---- the back of it, that nobody dusts
    with k.fine(.9):
        i = len(k.parts); bk = k.on('case', P_(art(700, 330, slots(13)), .30, .150, T(0, .335, -.286) @ R('y', np.pi), age=0, rough=.95, tall=-.0022, deep=.015), P_(art(900, 120, slots(4)), .46, .060, T(0, .505, -.170) @ R('y', np.pi) @ R('x', -.5), age=0, rough=.95, tall=-.0020, deep=.02), P_(art(620, 360, lambda d, A, B: (d.rectangle((0, 0, A, B), fill=(168, 164, 150)), block(d, (A * .5, B * .12), 'CLEARVIEW', B * .11, (26, 26, 28), 1.1, 1.2), [d.text((A * .06, B * (.24 + .135 * j)), t, fill=(30, 30, 32), font=font(B * .115, 'type')) for j, t in enumerate(('Model 25-C   120 V  60 Hz', 'Serial 0417 733', 'WARNING. High voltage', 'inside. No parts you can', 'mend yourself.'))])), .130, .0755, T(.0, .175, -.286) @ R('y', np.pi), age=.4, rough=.6, deep=.015))
        q = lambda s, a, b, z: [V(x, .29 + s + y, z) for x, y in rrect(a, b, .020, 3)]; G['back'] = [outward(k.loft([q(0, .690, .530, -.150), q(0, .690, .530, -.158), q(-.002, .668, .505, -.166), q(-.010, .600, .440, -.200), q(-.026, .520, .350, -.236), q(-.032, .490, .325, -.250), q(-.033, .478, .312, -.284), q(-.033, .470, .304, -.288)], bk, (False, True), 34, grain=0))]
        [k.bolt((x, y, -.1605), (0, 0, -1), .0042, 'steel') for x in (-.325, .325) for y in (.045, .285, .535)]; k.box((-.185, .235, -.289), (.052, .034, .006), 'gasket', .001, 0); [k.bolt((-.185 + x, .235 + y, -.292), (0, 0, -1), .0036, 'steel') for x in (-.016, .016) for y in (-.009, .009)]; mark('rear', i)
    for x in (-.29, .29):
        for z in (-.12, .185):
            with k.at(T(x, 0, z)): k.lathe([(.0135, .0225), (.0165, .0190), (.0180, .004), (.0165, .0004), (0, .0002)], 'foot', 14); mark('feet', len(k.parts) - 1)
    return G
def ears_(k, m=np.eye(4)):
    """Rabbit ears: a foot with a loop, on its bit of crochet."""
    H = TH
    with k.at(m):
        k.lathe([(0, H + .034), (.012, H + .0335), (.022, H + .030), (.030, H + .022), (.036, H + .012), (.0415, H + .0085), (.0430, H + .0030), (.0420, H + .0012), (0, H + .0012)], 'case', 26); k.parts[-1]['v'] += V(.02, 0, -.06); k.tube([V(.02 + .042 * np.cos(a), H + .068 + .042 * np.sin(a), -.075) for a in np.linspace(-1.35, 4.49, 20)], .0016, 'steel', 6)
        k.rod((.02, H + .0215, -.026), (.02, H + .0215, -.018), .0085, 'key', 14)
        for s_ in (-1, 1):
            a, b = V(.02 + s_ * .010, H + .020, -.06), V(.02 + s_ * .36, H + .46, -.10); f = b - a; k.add(ball(.0072, 12, 8)[0] + a + V(0, .010, 0), ball(.0072, 12, 8)[1], 'case', 80); [k.rod(a + f * p, a + f * q, r, 'steel', 8, .0004) for p, q, r in ((.02, .30, .0036), (.295, .56, .0028), (.555, .80, .0021), (.795, .985, .0015))]; k.add(ball(.0044, 10, 7)[0] + b, ball(.0044, 10, 7)[1], 'steel', 80)
def tele():
    k = Shop(); M = k.mats; k.pivot = dict(set=V(0, 0, 0), screen=V(0, 0, 0), remote=V(2, 0, 0), radio=V(3, 0, 0), crank=V(4, 0, 0), dome=V(3, 0, 0)); M['red'] = plastic((.36, .030, .022), .42, .4, .2, .8); pale = (206, 200, 184, 255)
    with k.node('set'):
        telly(k); ears_(k)
        def lace(d, A, B):
            c = A / 2
            for i in range(24): a = i / 24 * tau; [d.ellipse((c + np.cos(a + o) * c * r - s * c, c + np.sin(a + o) * c * r - s * c, c + np.cos(a + o) * c * r + s * c, c + np.sin(a + o) * c * r + s * c), fill=(40, 30, 22, 235)) for r, s, o in ((.88, .055, 0), (.70, .062, .13), (.52, .045, 0), (.36, .032, .13))]
        M['lace'] = textile((.44, .405, .325), 3., .25, .95, .8)
        with k.fine(1.3): n = 60; r = lambda i: .112 * (1 + .035 * abs(np.sin(i / n * tau * 6))); z0 = -.012; lm = k.on('lace', P_(art(420, 420, lace), .228, .228, T(.02, TH + .001, z0) @ R('x', -np.pi / 2), age=0, tall=-.0006, rough=.95)); k.grid([[V(.02 + r(i) * q * np.cos(i / n * tau), TH + e, z0 + r(i) * q * np.sin(i / n * tau)) for i in range(n)] for q, e in ((1., .0002), (.995, .0014), (.5, .0014), (1e-3, .0014))], lm, 60, True, False); facing(k.parts[-1], (0, 1, 0))
        k.tube(curve([V(-.185, .240, -.2925), V(-.15, .32, -.2905), V(-.06, .43, -.262), V(.0, .545, -.180), V(.012, TH + .0035, -.150), V(.02, TH + .006, -.098)], 4), .0021, 'case', 5); k.tube(curve([V(.17, .125, -.284), V(.172, .110, -.288), V(.18, .05, -.287), V(.181, .026, -.287), V(.182, .012, -.287), V(.183, .001, -.287)], 4), .0033, 'case', 6)
    with k.node('screen'):
        n, m = 20, 16; A, B = (SW + .004) / 2, (SH + .004) / 2; k.grid([[V(SX + x * A, SY + y * B, glass_at(SX + x * A, SY + y * B)) for x in np.linspace(-1, 1, n + 1)] for y in np.linspace(-1, 1, m + 1)], 'tube', 80); facing(k.parts[-1], (0, 0, 1))
    # ---- the remote control, held up to your eyes: points along -z, buttons up
    M['lower'] = scored(plastic((.052, .050, .049), .42, .8, 1.2, 1.3, 0), .5, .35); M['upper'] = scored(plastic((.070, .068, .066), .40, .9, 1.0, 1.3, 0), .6, .45); M['plate'] = scored(plastic((.170, .165, .155), .38, .5, .3, 1.1, 0), .6, .5); M['rub'] = plastic((.060, .058, .056), .66, .5, .6, 1.4, 0); M['rubred'] = plastic((.40, .034, .024), .55, .5, .5, 1.5, 0); M['tape'] = plastic((.36, .29, .165), .30, .8, .4, 1.4, .5); M['lens'] = flat((.030, .004, .005), .10, 0, .3)
    flat_up = lambda x, y, z: T(x, y, z) @ R('x', -np.pi / 2); flat_dn = lambda x, y, z: T(x, y, z) @ R('x', np.pi / 2)
    with k.node('remote'), k.at(T(2, 0, 0)), k.fine(3.6):
        belly = lambda z: 1 - .055 * np.exp(-((z - .012) / .035) ** 2); shell_ = lambda P, m, caps: outward(k.loft([[V(x * belly(z), y, z) for x, z in rrect(.052 - 2 * o, .172 - 2 * o, .0105 - o * .5, 6)] for y, o in P], m, caps, 45, grain=2))
        def under(d, A, B): d.rectangle((A * .06, B * .04, A * .94, B * .96), outline=(4, 4, 4, 255), width=int(A * .012)); [d.rounded_rectangle((A * .28, B * (.10 + .028 * j), A * .72, B * (.114 + .028 * j)), A * .02, fill=(4, 4, 4, 255)) for j in range(6)]; d.polygon([(A * .43, B * .31), (A * .57, B * .31), (A * .5, B * .35)], fill=(4, 4, 4, 255))
        def sticker(d, A, B): d.rounded_rectangle((0, 0, A, B), A * .02, fill=(176, 170, 150)); block(d, (A * .5, B * .17), 'BATTERIES 2 X AA', B * .13, (24, 24, 26), .9, 1.); [(d.rounded_rectangle((A * .16, B * y, A * .80, B * (y + .20)), B * .03, outline=(24, 24, 26), width=int(B * .025)), d.rectangle((A * .80, B * (y + .06), A * .83, B * (y + .14)), fill=(24, 24, 26)), block(d, (A * (.27 if s else .69), B * (y + .10)), '+', B * .09, (24, 24, 26)), block(d, (A * (.69 if s else .27), B * (y + .10)), '-', B * .09, (24, 24, 26))) for y, s in ((.32, 0), (.60, 1))]
        def scrawl(d, A, B): d.text((A / 2, B * .44), "Dad's", fill=(30, 40, 96, 235), font=font(B * .95, 'hand'), anchor='mm')
        low = k.on('lower', P_(art(460, 860, under), .0440, .0830, flat_dn(0, -.011, .036), age=0, rough=.9, tall=-.0006, deep=.003), P_(art(470, 330, sticker), .0300, .0210, flat_dn(0, -.011, -.040), age=.6, rough=.55, deep=.003), P_(art(60, 60, lambda d, A, B: (d.ellipse((2, 2, A - 2, B - 2), fill=(3, 3, 3)), d.ellipse((A * .22, B * .22, A * .78, B * .78), fill=(96, 94, 90)), d.line((A * .3, B * .3, A * .7, B * .7), fill=(8, 8, 8), width=6), d.line((A * .7, B * .3, A * .3, B * .7), fill=(8, 8, 8), width=6))), .0056, .0056, flat_dn(0, -.011, -.072), age=0, rough=.5, tall=-.0004, deep=.003))
        shell_(((-.0010, .0011), (-.0012, .0002), (-.0020, 0), (-.0070, 0), (-.0092, .0009), (-.0105, .0026), (-.0110, .0050)), low, (False, True)); shell_(((-.0012, .0010), (.0004, .0010)), 'lower', (False, False)); shell_(((.0002, .0011), (.0004, .0002), (.0012, 0), (.0068, 0), (.0088, .0008), (.0100, .0024), (.0104, .0042)), 'upper', (False, True))
        def legends(d, A, B):
            p = lambda x, z: (A * (.5 + x / .0420), B * (.5 + z / .1580)); t = lambda s, x, z, h, f=(20, 20, 21, 255), g=1.05: block(d, p(x, z), s, B * h / .158, f, g, 1.05, 1.9); t('POWER', -.0118, -.0752, .0024, (150, 34, 20, 255)); t('CHANNEL', 0, -.0492, .0024); t('VOL', -.011, -.0024, .0024); t('CH', .011, -.0024, .0024); d.line((*p(-.0185, -.0545), *p(.0185, -.0545)), fill=(40, 39, 38, 255), width=int(A * .008)); d.line((*p(-.0185, .0385), *p(.0185, .0385)), fill=(40, 39, 38, 255), width=int(A * .008)); t('CLEARVIEW', 0, .0600, .0042, (20, 20, 21, 255), 1.2); t('REMOTE CONTROL', 0, .0668, .0019, (40, 39, 38, 255), .9)
        k.loft([[V(x * belly(z), y, z) for x, z in rrect(.0440 - 2 * o, .1610 - 2 * o, .006, 5)] for y, o in ((.0100, 0), (.0106, 0), (.01085, .0003))], k.on('plate', P_(art(760, 2860, legends, up=1), .0420, .1580, flat_up(0, .01085, 0), age=.10, rough=.6, deep=.002)), (False, True), 40, grain=2); outward(k.parts[-1])
        def key(x, z, w, h, r, top, m, dish=.0): k.loft([[V(x + a, y, z + b) for a, b in rrect(w - 2 * o, h - 2 * o, r, 4)] for y, o in ((.0104, -.0002), (.0112, 0), (top - .0007, .0002), (top - .0001, .0007), (top - dish, .0020))], m, (False, True), 50, grain=0); outward(k.parts[-1])
        ink = (232, 226, 208, 255)
        for j in range(3):
            for i, x in enumerate((-.014, 0, .014)): d_ = str(j * 3 + i + 1); key(x, -.040 + j * .014, .0095, .0085, .0018, .0141, k.on('rub', P_(art(150, 134, lambda d, A, B, s=d_: block(d, (A / 2, B / 2), s, B * .56, (214, 208, 192, 255), 1.05, 1.)), .0085, .0076, flat_up(x, .0141, -.040 + j * .014), age=.46 if d_ in '35' else .12, rough=.8, deep=.002)), .00025)
        for x, a, b in ((-.011, '+', '-'), (.011, 1, -1)):
            def rock(d, A, B, a=a, b=b): f = (214, 208, 192, 255); [(tri_(d, A / 2, B * y, A * .22, s, f) if s in (1, -1) else (d.rectangle((A * .28, B * y - A * .055, A * .72, B * y + A * .055), fill=f), s == '+' and d.rectangle((A * .445, B * y - A * .22, A * .555, B * y + A * .22), fill=f))) for y, s in ((.20, a), (.80, b))]; d.line((A * .2, B * .5, A * .8, B * .5), fill=(150, 146, 134, 255), width=3)
            key(x, .016, .0125, .030, .0040, .0150, k.on('rub', P_(art(190, 460, rock), .0110, .0266, flat_up(x, .0150, .016), age=.15, rough=.8, deep=.003)), .0006); k.parts[-1]['v'][:, 1] -= .0011 * np.exp(-((k.parts[-1]['v'][:, 2] - .016) / .004) ** 2) * (k.parts[-1]['v'][:, 1] > .0142)
        k.lathe([(.0068, .0108), (.0066, .0114), (.0060, .0116), (.0056, .0110)], 'lower', 22); k.parts[-1]['v'] += V(-.014, 0, -.066)
        def pw(d, A, B): c = A / 2; d.arc((A * .22, B * .24, A * .78, B * .80), -55, 235, fill=ink, width=int(A * .085)); d.line((c, B * .16, c, B * .50), fill=ink, width=int(A * .085))
        k.lathe([(0, .01350), (.0024, .01342), (.0042, .01300), (.0050, .01230), (.0052, .0106)], k.on('rubred', P_(art(160, 160, pw), .0072, .0072, flat_up(-.014, .0133, -.066), age=.35, rough=.7, deep=.003)), 22); k.parts[-1]['v'] += V(-.014, 0, -.066); k.lathe([(0, .0117), (.0010, .0116), (.0015, .0110), (.0016, .0100)], 'rubred', 10); k.parts[-1]['v'] += V(.014, 0, -.0715)
        k.loft([[V(x, y, z) for x, y in ((-.0135, -.0055), (.0135, -.0055), (.0125, .0052), (-.0125, .0052))][::-1] for z in (-.0840, -.0866, -.0872)], 'lens', (False, True), 40); outward(k.parts[-1])
        # it has been dropped before: a strip of tape keeps the lid on
        tp = [V(.0268, .0040, 0), V(.0266, -.0050, 0), V(.0246, -.0098, 0), V(.020, -.0113, 0), V(.0, -.01145, 0), V(-.020, -.0113, 0), V(-.0246, -.0098, 0), V(-.0266, -.0050, 0), V(-.0268, .0020, 0)]; k.grid([[q * V(belly(z), 1, 1) + V(.0002 * np.sin(z * 900 + q[0] * 300), 0, z + (.0008 * np.sin(q[0] * 700) if e else 0)) for q in tp][::1] for z, e in ((.058, 1), (.064, 0), (.0705, 1))], k.on('tape', P_(art(300, 150, scrawl), .024, .012, flat_dn(-.002, -.01145, .0642), age=.2, deep=.003)), 60, grain=0); facing(k.parts[-1], (0, -1, 0))
    # ---- the radio you wind up: stands on its base, looks to +z. The crank is on its own, at the origin of its axle
    M['orange'] = scored(plastic((.500, .175, .034), .44, 1.0, 1.0, 1.1, .3), .7, .40); M['bump'] = plastic((.028, .028, .029), .72, .7, 1.6, 1.2, 0); M['dial'] = flat((.030, .031, .032), .22, 0, .4)
    M['frost'] = plastic((.60, .585, .52), .38, .3, .3, .6, .4)
    with k.node('radio'), k.at(T(3, 0, 0)), k.fine(1.9):
        half = lambda s: [[V(x, .068 + y, s * z) for x, y in rrect(.190 - 2 * o, .128 - 2 * o, .016, 5)] for z, o in ((.0006, .0010), (.0010, .0002), (.0020, 0), (.0240, 0), (.0290, .0025), (.0325, .0070), (.0340, .0110))]; grille = (-.036, .072); lb = lambda t, x, y, w=.05, h=.0056, f=(222, 214, 190, 255): P_(art(int(w * 9000), int(h * 9000), lambda d, A, B: block(d, (A / 2, B / 2), t, B * .66, f, .95, 1.1, 2.)), w, h, T(x, y, .034), age=.12, rough=.6)
        front = k.on('orange', lb('TUNING', .036, .0835), lb('VOL', .0745, .0835, .02), lb('STORMGUARD', -.036, .1215, .070, .0066), lb('FM  AM  WX', .046, .0275, .056, .0050)); outward(k.loft(half(1), front, (False, True), 45, grain=0))
        def how(d, A, B): d.rounded_rectangle((0, 0, A, B), A * .02, fill=(182, 176, 154)); block(d, (A * .5, B * .10), 'IN CASE OF STORM', B * .085, (150, 34, 22), 1.1); [d.text((A * .05, B * (.18 + .105 * j)), t, fill=(30, 30, 32), font=font(B * .098, 'type')) for j, t in enumerate(('1. Turn the crank for one', '   minute. The light comes on.', '2. Tune in to the weather', '   band and stay below ground.', '3. Listen. Do what it says.', '4. Do not go outside when it', '   turns quiet.'))]
        back = k.on('orange', P_(art(700, 420, how), .092, .055, T(-.018, .085, -.034) @ R('y', np.pi), age=.15, rough=.6, deep=.004), P_(art(420, 260, lambda d, A, B: (d.rounded_rectangle((6, 6, A - 6, B - 6), 16, outline=(6, 4, 3, 255), width=7), [d.rectangle((A * .36, B * (.12 + .07 * j), A * .64, B * (.145 + .07 * j)), fill=(6, 4, 3, 255)) for j in range(4)])), .070, .034, T(.020, .031, -.034) @ R('y', np.pi), age=0, tall=-.0006, rough=.9, deep=.004)); outward(k.loft(half(-1), back, (False, True), 45, grain=0)); outward(k.loft([[V(x, .068 + y, z) for x, y in rrect(.187, .125, .015, 5)] for z in (-.0012, .0012)], 'bump', (False, False), 45))
        for x in (-1, 1):
            k.box((x * .088, .068, 0), (.022, .134, .074), 'bump', .007, 1); [k.box((x * .0985, .068 + y, 0), (.0024, .0052, .060), 'bump', .001, 2) for y in np.linspace(-.048, .048, 9)]; [k.bolt((x * .088, .068 + y, s * .0368), (0, 0, s), .0032, 'steel', 'dome') for y in (-.056, .056) for s in (-1, 1)]
        k.box((0, .004, 0), (.14, .010, .058), 'bump', .003, 0); gx, gy = grille
        with k.at(T(gx, gy, 0) @ R('x', np.pi / 2)): k.lathe([(0, .0346), (.0335, .0346), (.0340, .0354), (.0350, .0370), (.0385, .0372), (.0400, .0355), (.0405, .0330)], k.on('bump', P_(art(560, 560, punched(3.6, 1.05, 4)), .070, .070, T(0, .0346, 0) @ R('x', -np.pi / 2), age=0, tall=-.0012, rough=.95)), 40)
        for q in range(-3, 4): b = 2 * np.sqrt(max(.0345 ** 2 - (q * .0098) ** 2, 1e-6)); k.box((gx, gy + q * .0098, .0366), (b, .0034, .0032), 'bump', .0010, 0)
        def scale(d, A, B): d.rectangle((0, 0, A, B), fill=(196, 186, 150)); [d.line((A * x, B * .47, A * x, B * (.34 if i % 5 else .28)), fill=(28, 28, 30), width=4) for i, x in enumerate(np.linspace(.05, .95, 41))]; [block(d, (A * (.09 + .205 * i), B * .16), t, B * .14, (28, 28, 30), 1.) for i, t in enumerate(('88', '94', '100', '104', '108'))]; [block(d, (A * (.09 + .205 * i), B * .62), t, B * .14, (150, 34, 22), 1.) for i, t in enumerate(('54', '70', '90', '120', '160'))]; block(d, (A * .5, B * .87), 'WX  1  2  3  4  5  6  7', B * .12, (24, 66, 110), 1., 1.3)
        k.box((.037, .1055, .0345), (.076, .030, .0040), 'bump', .0012, 0); k.box((.037, .1055, .0360), (.069, .0235, .0020), k.on('dial', P_(art(1100, 375, scale), .068, .0230, T(.037, .1055, .0371), age=.06, rough=.10)), .0004, 0); k.box((.0245, .1055, .0374), (.0011, .0222, .0008), 'rubred', 0, 1)
        for x, y, r_, L in ((.036, .0585, .0175, .0145), (.0745, .0585, .0090, .0105)):
            with k.at(T(x, y, .0335) @ R('x', np.pi / 2)): n = 40; k.loft([[V((r_ - o + (e if i % 2 else 0)) * np.cos(i / n * tau), y_, (r_ - o + (e if i % 2 else 0)) * np.sin(i / n * tau)) for i in range(n)][::-1] for y_, o, e in ((0, -.0015, 0), (.0020, -.0012, 0), (.0024, 0, .0007), (L - .0015, .0003, .0007), (L, .0014, 0), (L - .0006, .0040, 0))], k.on('bump', P_(art(40, 60, lambda d, A, B: d.rectangle((0, 0, A, B), fill=(222, 214, 190, 255))), .0014, r_ * .55, T(0, L - .0004, -r_ * .52) @ R('x', -np.pi / 2), age=.1)), (False, True), 40); outward(k.parts[-1])
        for x in (.030, .046, .062): k.box((x, .0360, .0350), (.0110, .0060, .0050), 'bump', .0012, 0)
        k.lathe([(.0350, .1500), (.0385, .1490), (.0402, .1450), (.0420, .1435), (.0428, .1330), (0, .1300)], 'bump', 32); k.box((0, .1335, 0), (.070, .004, .050), 'orange', .001, 0)
        # the crank's hub, the aerial in its clip, the grip you carry it by
        k.rod((-.076, .126, -.022), (-.076, .150, -.0245), .0046, 'steel', 12); a, b = V(-.076, .150, -.0245), V(-.076, .34, -.050); f = b - a; [k.rod(a + f * p, a + f * q, r, 'steel', 8, .0003) for p, q, r in ((0, .30, .0027), (.295, .56, .0021), (.555, .80, .0016), (.795, .99, .0011))]; k.add(ball(.0036, 10, 7)[0] + V(-.076, .342, -.050), ball(.0036, 10, 7)[1], 'steel', 80)
        way = curve([V(-.088, .125, 0), V(-.082, .162, 0), V(-.062, .182, 0), V(.062, .182, 0), V(.082, .162, 0), V(.088, .125, 0)], 5); k.tube(way, .0058, 'bump', 9)
        [k.rod((x - .0017, .1822, 0), (x + .0017, .1822, 0), .0072, 'bump', 12, .0007) for x in np.linspace(-.042, .042, 13)]
    with k.node('dome'), k.at(T(3, 0, 0)), k.fine(1.4): k.lathe([(0, .1765), (.0100, .1757), (.0190, .1728), (.0270, .1672), (.0325, .1595), (.0350, .1520), (.0355, .1470)], 'frost', 32, 80); [k.tube([V(.0356 * np.cos(b) * np.cos(a), .1472 + .0300 * np.sin(b), .0356 * np.cos(b) * np.sin(a)) for b in np.linspace(.05, 1.5, 8)], .0008, 'frost', 4, False) for a in np.arange(8) / 8 * tau]
    with k.node('crank'), k.at(T(4, 0, 0)), k.fine(2.2):
        k.rod((0, 0, -.004), (0, 0, .0095), .0095, 'steel', 22, .0009); k.bolt((0, 0, .0100), (0, 0, 1), .0042, 'steel'); C = [(-.0070, -.004), (-.0052, -.0095), (.0052, -.0095), (.0070, -.004), (.0052, .054), (.0040, .0600), (0, .0622), (-.0040, .0600), (-.0052, .054)]; k.prism(C, .0052, 'steel', .0010, 40, 1); k.parts[-1]['v'] += V(0, 0, .0075)
        with k.at(T(0, .054, 0) @ R('x', np.pi / 2)): k.lathe([(0, .0440), (.0050, .0437), (.0078, .0420), (.0090, .0380), (.0092, .0300), (.0084, .0230), (.0080, .0170), (.0088, .0125), (.0082, .0105), (0, .0103)], 'bump', 22)
    M['tube'] = flat((.030, .036, .034), .08, 0, 0)
    k.bake('storm_tele', 2048, None, 40, .006, loose=('set', 'remote', 'radio', 'crank', 'dome'), keep=('screen',), eyes=[(0, .5, 2)], fine_n=4)

# ---------------------------------------------------------------- the television after the twister, and the piece of the house it still stands on
def wreck():
    """Two nodes, tv and ledge, both with their origin under the middle of the television. tv takes the place of "set" in storm_tele: its picture tube is in the same place."""
    k = Shop(); M = k.mats; rs = np.random.RandomState(21); O = V(4, 0, 0); k.pivot = dict(tv=V(0, 0, 0), ledge=O); HP = np.pi / 2
    corner = V(.350, .560, .200); M['chip'] = chipboard(); M['burst'] = plastic((.150, .145, .138), .60, 1., 1.5, .8, 0); M['inside'] = plastic((.036, .035, .034), .62, .3, 1., 1.2, 0); M['red'] = plastic((.36, .030, .022), .42, .4, .2, .8)
    M['copper'] = (lambda g: (mix(np.tile(V(.40, .155, .055), (len(g.q), 1)), V(.12, .045, .020), .6 * (np.sin(np.arctan2(g.w[:, 0] - SX, g.w[:, 1] - SY) * 150) * .5 + .5) + .5 * (1 - g.cav)), np.full(len(g.q), .38), np.full(len(g.q), .75)), lambda g: .0010 * np.sin(np.arctan2(g.w[:, 0] - SX, g.w[:, 1] - SY) * 150)); M['funnel'] = scored(flat((.034, .036, .040), .42, .1, .9, .1, .0004), .4, .25); M['neck'] = flat((.115, .125, .120), .06, 0, .5); M['ferrite'] = flat((.040, .040, .043), .75, .2); M['fibre'] = plastic((.235, .135, .050), .55, .4, .3, 1.); M['bare'] = iron((.42, .20, .09), .12); M['zinc'] = chrome(.55); M['blue'] = plastic((.040, .070, .170), .40, .3, .2, .7); M['white'] = plastic((.42, .41, .37), .5, .3, .2, 1.); M['yellow'] = plastic((.44, .30, .040), .5, .3, .2, 1.); M['black'] = plastic((.022, .022, .022), .5, .4, .2, .8); M['green'] = plastic((.040, .150, .055), .5, .3, .2, .8)
    M['wool'] = batt((.390, .305, .150))
    # ---- the set itself, broken in three places: a corner, a side, and a hole in the grille
    with k.node('tv'):
        G = telly(k, True); hit = lambda p, r=.118, s=0: np.linalg.norm((p - corner) * V(1, 1, .80), axis=1) - r - .046 * jag(p, 3 + s, 17, 60)
        side = lambda p: np.where(p[:, 0] > .333, np.maximum(np.abs(p[:, 1] - .275) - .185, np.abs(p[:, 2] - .015) - .125) + .030 * jag(p, 1, 14, 75), .5)
        smash(k, G['sleeve'][0], lambda p: np.minimum(hit(p, .160), side(p)), .012, 'chip', 'chip', .026, .10, .006)
        smash(k, G['frame'][0], lambda p: hit(p, .135, 1), .0035, 'inside', 'burst', .019, .06, .001); smash(k, G['face'][0], lambda p: hit(p, .140, 2), .0032, 'inside', 'burst', .021, .07, .001)
        gr = V(.292, .152); smash(k, G['panel'][0], lambda p: np.minimum(hit(p, .128, 4), np.linalg.norm(p[:, :2] - gr, axis=1) - .032 - .016 * jag(p, 6, 30, 110)), .0030, 'inside', 'burst', .010, .06, .001)
        smash(k, G['back'][0], lambda p: np.linalg.norm((p - V(.26, .42, -.17)) * V(1, 1, .6), axis=1) - .085 - .035 * jag(p, 8, 16, 60), .0032, 'inside', 'burst', .024, .07, .001)
        gone = [p for p in G['keys'] if np.linalg.norm(p['v'].mean(0)[:2] - V(.290, .446)) < .03 or np.linalg.norm(p['v'].mean(0)[:2] - V(.241, .365)) < .02 or (p['v'].mean(0)[1] > .475)]; k.parts[:] = [p for p in k.parts if not any(p is q for q in gone)]; G['keys'] = [p for p in G['keys'] if not any(p is q for q in gone)]
        # what is left of the corner is bent outwards, white where it gave way; the panel leans out of its place
        def bent(p): d = np.exp(-(np.maximum(hit(p, .130), 0) / .060) ** 2)[:, None]; return p + d * V(.012, -.010, .022)
        warp(G['frame'] + G['face'], bent); warp(G['frame'] + G['face'] + G['sleeve'], lambda p: p + np.exp(-(np.linalg.norm(p - V(-.35, .02, .23), axis=1) / .075) ** 2)[:, None] * V(.026, .016, -.034)); pan = lambda p: put(T(.21, .06, TZ) @ R('y', -.10) @ R('z', -.045) @ R('x', .055) @ T(-.21, -.06, -TZ), p); warp([p for p in k.parts if any(p is q for q in G['panel'] + G['keys'])], pan)
        for (a, b, z, s) in (((.300, .440), (.318, .418), .262, .5), ((.255, .395), (.262, .345), .259, -.3)): k.tube(curve([V(a[0], a[1], z - .04), V(a[0] + .012, a[1] - .01, z), V(b[0] + .010, b[1], z + .012), V(b[0], b[1] - .025, z + .008)], 4), .0011, 'red' if s > 0 else 'yellow', 4)
        with k.at(T(.263, .318, .270) @ R('z', .7) @ R('x', .5)): slab(k, .036, .019, .004, ((0, -.001), (0, .0044), (.0008, .0056), (.0022, .0060)), 'key', 3, True, 40)
        # the side, torn half off: it still hangs on by its lower edge
        n, m = 15, 11; P = []
        for i in range(n):
            u = i / (n - 1); row = []
            for j in range(m):
                v = j / (m - 1); z = lerp(.150, -.130, u); L = .330 * v * (1 - .24 * max(0, u - .55) / .45 - .10 * jag(V(u * .5, 1., .3)[None], 4, 9, 40)[0] * (v > .95)); a = .22 + .62 * v ** 1.4 + .16 * (u - .5); z += .016 * jag(V(v * .4, u, .7)[None], 7, 12, 50)[0] * (i in (0, n - 1)); row.append(V(.346 + sum(np.sin(.22 + .62 * (v * q / 8) ** 1.4 + .16 * (u - .5)) for q in range(1, 9)) * L / 8, .082 + sum(np.cos(.22 + .62 * (v * q / 8) ** 1.4 + .16 * (u - .5)) for q in range(1, 9)) * L / 8, z + .02 * v * (u - .4)))
            P.append(row)
        sheet(k, P, .012, 'veneer', 'chip', 'chip', 40, grain=0)
        # the veneer lets go of the boards
        for x0, wd, L, up_, s in ((-.27, .046, .150, .075, 1), (.05, .030, .110, .055, 2), (.14, .022, .075, .050, 3)):
            Q = [[V(x0 + e * wd / 2 * (1 - .55 * t) + .010 * np.sin(t * 5 + s) * t, TH + .0012 + up_ * t ** 1.8 * (1 - .25 * t), .200 - L * (t - .42 * t * t)) for e in (-1, 0, 1)] for t in np.linspace(0, 1, 8)]; sheet(k, Q, .0009, 'veneer', 'chip', 'chip', 70, out=(0, 1, 0))
        # ---- its insides: the back of the tube, its coils, the boards
        rg = lambda a, b, r, z: [V(SX + x, SY + y, z) for x, y in rrect(a, b, r, 6)]; ci = lambda r, z: [V(SX + r * np.cos(a), SY + r * np.sin(a), z) for a in (np.linspace(0, HP, 7)[None] + np.arange(4)[:, None] * HP).ravel()]
        with k.fine(.8): outward(k.loft([rg(.498, .393, .05, .196), rg(.500, .395, .05, .168), rg(.470, .370, .07, .130), rg(.370, .295, .10, .070), rg(.215, .185, .085, .012), ci(.060, -.030), ci(.040, -.052)], 'funnel', (True, False), 60))
        outward(k.loft([ci(.040, -.052), ci(.0205, -.072), ci(.0180, -.085), ci(.0180, -.186), ci(.0140, -.190), ci(.0050, -.191)], 'neck', (False, True), 60)); outward(k.loft([rg(.508, .403, .05, .190), rg(.510, .405, .05, .189), rg(.510, .405, .05, .172), rg(.506, .401, .05, .171)], 'zinc', (False, False), 40)); k.tube([V(*q[:2], q[2] + .004 * np.sin(i)) for i, q in enumerate(rg(.440, .350, .08, .112))], .0085, 'black', 6, closed=True)
        with k.at(T(SX, SY, 0) @ R('x', HP)):
            k.lathe([(.060, .012), (.088, .010), (.092, .002), (.080, -.012), (.064, -.036), (.052, -.054), (.054, -.066), (.040, -.070), (.022, -.069)], 'copper', 34); k.lathe([(.070, -.010), (.082, -.012), (.078, -.030), (.066, -.048), (.056, -.050)], 'ferrite', 26); k.lathe([(.024, -.092), (.034, -.093), (.034, -.104), (.024, -.105)], 'white', 18); k.lathe([(.024, -.112), (.031, -.113), (.031, -.120), (.024, -.121)], 'ferrite', 18)
        def traces(d, A, B):
            r = np.random.RandomState(6); d.rectangle((0, 0, A, B), fill=(150, 104, 52)); 
            for _ in range(60): x, y = r.rand(2); a = r.choice((0, 1)); l = r.uniform(.05, .25); d.line([(A * x, B * y), (A * (x + l * a), B * (y + l * (1 - a))), (A * (x + l * a + .04), B * (y + l * (1 - a) + .05))], fill=(176, 112, 58), width=int(A * .006))
            for _ in range(160): x, y = r.rand(2); d.ellipse((A * x - 5, B * y - 5, A * x + 5, B * y + 5), fill=(196, 190, 176))
            for i in range(26): block(d, (A * r.rand(), B * r.rand()), r.choice(['C41', 'R7', 'Q12', 'D3', 'L2', 'T4', 'R88', 'C9']), B * .022, (222, 214, 190), .9)
        bm = T(-.02, .058, .0) @ R('z', .02); bd = k.on('fibre', P_(art(900, 500, traces), .56, .27, bm @ R('x', -HP), age=.15, deep=.006), P_(art(300, 300, traces), .078, .072, T(SX, SY, -.187) @ R('y', np.pi), age=.1, deep=.006)); k.box((SX, SY, -.1862), (.078, .072, .0018), bd, .0003, 0)
        with k.at(bm):
            k.box((0, 0, 0), (.56, .0020, .27), bd, .0003, 0)
            for x, z, r_, h_, m_ in ((.19, .05, .011, .034, 'blue'), (.225, .02, .008, .026, 'black'), (.245, .06, .013, .040, 'blue'), (.15, .10, .007, .020, 'black'), (.11, .02, .009, .030, 'black'), (.255, -.03, .006, .016, 'yellow'), (.16, -.02, .006, .015, 'green'), (.03, .11, .010, .026, 'blue'), (-.2, .1, .012, .03, 'black')): k.rod((x, .001, z), (x, h_, z), r_, m_, 12, .0010)
            for x, z in ((.205, -.085), (.10, -.095)): k.box((x, .026, z), (.060, .050, .003), 'zinc', .0006, 0); [k.box((x - .027 + .0135 * i, .026, z - .009), (.0014, .050, .016), 'zinc', 0, 1) for i in range(5)]
            k.box((.262, .024, -.085), (.040, .046, .044), 'black', .003, 1); k.rod((.262, .022, -.115), (.262, .022, -.055), .0165, 'white', 14); k.box((.262, .055, -.085), (.014, .010, .060), 'ferrite', .001, 2); [k.box((.02 + .02 * i, .006, .05 - .04 * (i % 3)), (.012, .010, .005), ('fibre', 'white', 'black')[i % 3], .001, 0) for i in range(9)]
        # the red lead from the coil to the tube, and its cup
        with k.at(look((SX + .150, SY + .095, .078), (.50, .55, -.62))): k.loft([[V(r_ * np.cos(a), r_ * np.sin(a), z) for a in np.arange(16) / 16 * tau] for r_, z in ((.026, -.004), (.024, .004), (.012, .010), (.007, .016))], 'red', (False, True), 60)
        k.tube(curve([V(SX + .158, SY + .104, .066), V(.13, .44, .035), V(.215, .40, .0), V(.262, .27, -.05), V(.250, .12, -.080)], 5), .0030, 'red', 6)
        with k.at(T(.272, .165, 0)):                                                                    # the loudspeaker behind the hole
            for m_, P_l in (('zinc', [(.050, .222), (.0505, .218), (.040, .196), (.024, .176), (.0, .176)]), ('ferrite', [(.028, .1755), (.028, .160), (.0, .160)])):
                with k.at(R('x', HP)): k.lathe(P_l, m_, 24)
            with k.at(R('x', HP)): k.lathe([(0, .206), (.012, .202), (.0125, .196), (.040, .216), (.046, .2185), (.050, .2185)], 'paper', 24); facing(k.parts[-1], (0, 0, 1))
        M['paper'] = textile((.060, .055, .050), 3., .5)
        # ---- what hangs out of it
        def wire(P, m_, r=.0019, bare=.012, n=5): Q = curve([V(*q) for q in P], 4); k.tube(Q, r, m_, n); f = Q[-1] - Q[-2]; f /= np.linalg.norm(f); [k.tube([Q[-1], Q[-1] + f * bare * .5 + V(*rs.randn(3)) * .0012, Q[-1] + f * bare + V(*rs.randn(3)) * .004], .00045, 'bare', 3, False) for _ in range(3 if bare else 0)]
        wire([(.18, .10, .04), (.30, .16, .05), (.40, .19, .07), (.455, .10, .10), (.462, .02, .115)], 'red'); wire([(.18, .09, .02), (.31, .19, .01), (.43, .23, .02), (.50, .13, .03), (.497, .035, .045)], 'yellow'); wire([(.17, .10, .0), (.30, .13, -.02), (.42, .15, -.03), (.47, .05, .00), (.470, -.0, .02), (.46, .003, .09)], 'blue'); wire([(.18, .09, -.03), (.31, .23, -.04), (.425, .285, -.03), (.52, .235, .01), (.548, .125, .035)], 'white'); wire([(.16, .12, .06), (.31, .30, .08), (.385, .33, .12), (.41, .24, .16), (.40, .15, .19)], 'green', .0016); wire([(.26, .46, .06), (.315, .53, .10), (.352, .555, .17), (.375, .505, .235), (.365, .425, .262)], 'red', .0017); wire([(.25, .45, .03), (.30, .55, .06), (.337, .597, .13), (.352, .570, .222), (.340, .500, .268)], 'black', .0022); wire([(.24, .44, .05), (.33, .50, .08), (.39, .49, .13), (.402, .40, .18)], 'yellow', .0015)
        with k.at(T(.352, .420, .262) @ R('z', .4) @ R('x', 1.2) @ R('y', .3)): k.box((0, 0, 0), (.040, .0016, .026), bd, 0, 0); [k.rod((x, 0, z), (x, .012, z), .004, m_, 8) for x, z, m_ in ((-.01, .004, 'blue'), (.008, -.004, 'black'))]
        # its lead, torn out of the wall
        cord = curve([V(.17, .125, -.286), V(.20, .06, -.310), V(.29, .008, -.335), V(.42, .0055, -.27), V(.520, .0050, -.12), V(.500, .0050, .03), V(.545, .0052, .15), V(.520, .006, .26), V(.470, .020, .315)], 5); k.tube(cord, .0036, 'black', 6); f = cord[-1] - cord[-2]; f /= np.linalg.norm(f)
        for s_, m_ in ((-1, 'white'), (1, 'black')): q = cord[-1] + f * .020 + V(.006 * s_, .008 + .003 * s_, 0); k.tube([cord[-1] - f * .002, cord[-1] + f * .010 + V(.002 * s_, .003, 0), q], .0014, m_, 5); [k.tube([q, q + f * .006 + V(*rs.randn(3)) * .0016, q + f * .011 + V(*rs.randn(3)) * .0040], .0004, 'bare', 3, False) for _ in range(6)]
        # ---- the aerial: one ear bent, the other gone but for a stump
        i0 = len(k.parts); k.lathe([(0, TH + .034), (.012, TH + .0335), (.022, TH + .030), (.030, TH + .022), (.036, TH + .012), (.0415, TH + .0085), (.0430, TH + .0030), (.0420, TH + .0012), (0, TH + .0012)], 'case', 26); k.parts[-1]['v'] += V(.02, 0, -.06); k.tube([V(.02 + .042 * np.cos(a) * 1.15, TH + .066 + .030 * np.sin(a), -.075 + .022 * np.sin(a)) for a in np.linspace(-1.35, 4.2, 18)], .0016, 'steel', 6)
        a = V(.012, TH + .030, -.06); [k.rod(q0, q1, r_, 'steel', 8, .0004) for q0, q1, r_ in zip((a, a + V(-.080, .118, -.005), a + V(-.165, .205, .010)), (a + V(-.081, .120, -.005), a + V(-.166, .206, .010), a + V(-.215, .200, .060)), (.0036, .0028, .0021))]; P = [a + V(-.215, .200, .060), a + V(-.232, .186, .078), a + V(-.236, .150, .092), a + V(-.250, .070, .118)]; k.tube(curve(P, 4), .0015, 'steel', 6); k.add(ball(.0044, 10, 7)[0] + P[-1], ball(.0044, 10, 7)[1], 'steel', 80); k.rod((.028, TH + .030, -.06), (.066, TH + .090, -.064), .0036, 'steel', 8, .0003, .0030); [k.add(ball(.0072, 12, 8)[0] + V(.02 + s_ * .010, TH + .030, -.06), ball(.0072, 12, 8)[1], 'case', 80) for s_ in (-1, 1)]; warp(k.parts[i0:], lambda p: put(T(.02, TH, -.06) @ R('z', .16) @ R('x', -.10) @ T(-.02, -TH, .06), p))
        # ---- what came down on it: wet insulation, straw, a leaf or two
        heap(k, (.140, TH - .004, .040), (.075, .036, .060), 'wool', 9, 22, 8, sink=.2, fold=.35, freq=1.6)
        bt = [[V(-.215 + .115 * q * (1 - .16 * t) + .020 * np.sin(t * 6), TH + .024 + .010 * np.sin(q * 5 + t * 7) * (t < .7) - (0 if t < .68 else (t - .68) * .28 + .010 * np.sin(q * 9)), -.150 + .405 * min(t, .68) / .68 + (.030 * np.sin((t - .68) * 6) if t > .68 else 0) + .030 * jag(V(q, .3, .1)[None], 5, 3, 9)[0] * (t < .02)) - V(0, .075 * jag(V(q * .5, .6, .1)[None], 8, 6, 24)[0] * (t > .98), 0) for q in np.linspace(-1, 1, 11)] for t in np.linspace(0, 1, 15)]; sheet(k, bt, .042, 'wool', None, None, 80, out=(0, 1, .3))
        M['straw'] = timber((.42, .32, .15), (.25, .17, .07), ring=.002, knots=0, crack=0); M['leaves'] = leaves(); M['leaves2'] = leaves((.135, .150, .050), .75)
        slivers(k, [(V(x, TH + .002, z), V(x + np.cos(a) * L, TH + .004 + L * u, z + np.sin(a) * L), .0014) for x, z, a, L, u in zip(rs.uniform(-.3, .2, 16), rs.uniform(-.12, .19, 16), rs.rand(16) * 6.3, rs.uniform(.05, .14, 16), rs.uniform(0, .35, 16))], 'straw', 3, 3); leaf(k, (.05, TH + .003, .15), (.6, .05, .5), (0, 1, 0), .075, 'leaves', .15); leaf(k, (-.05, TH + .045, .03), (-.4, .3, .7), (0, 1, 0), .068, 'leaves2', .35); leaf(k, (SX + .19, .052, .2445), (.5, .4, .06), (-.1, .1, 1), .060, 'leaves', .1)
        # ---- cracks, and mud over all of it
        def crack(d, A, B):
            r = np.random.RandomState(4)
            def run(x, y, a, L, w):
                q = [(x, y)]; 
                for s_ in range(int(L / .02)): a += r.normal(0, .38); x += np.cos(a) * .02; y += np.sin(a) * .02; q.append((x, y)); (s_ > 2 and r.rand() < .16 and w > 1.6) and run(x, y, a + r.choice((-1, 1)) * r.uniform(.5, 1.1), L * .35, w * .6)
                Q = [(A * (.5 + u / .70), B * (.5 - (v - .28) / .56)) for u, v in q]; d.line(Q, fill=(4, 4, 4, 255), width=max(int(w * A / 1400), 1)); d.line([(u + w * A / 1400, v + 1) for u, v in Q], fill=(150, 146, 138, 200), width=1)
            for a in ((.22, .535, 3.35, .70, 6.), (.235, .48, 4.2, .30, 5.), (.300, .42, -1.7, .30, 5.), (.20, .10, 2.4, .20, 4.), (-.335, .06, 1.2, .40, 5.), (-.30, .045, .25, .30, 4.), (.285, .20, 1.9, .10, 3.5), (-.345, .50, -.7, .16, 4.)): run(*a)
        cr = P_(art(1400, 1120, crack, up=1), .70, .56, T(0, .28, TZ + .006), age=0, rough=.95, tall=-.0012, deep=.030); seen = {}
        for p in k.parts:
            b = p['mat'].split('~')[0]
            if b in ('case', 'panel'):
                if p['mat'] not in seen: seen[p['mat']] = k.on(p['mat'], {**cr, 'at': np.eye(4) @ cr['at']})
                p['mat'] = seen[p['mat']]
        for p in k.parts:
            b = p['mat'].split('~')[0]
            if b in ('veneer', 'case', 'panel', 'gasket', 'key', 'chip', 'inside', 'burst', 'steel', 'funnel'): q = p['mat'] + '#'; M.setdefault(q, muddy(M[p['mat']], .50 if b not in ('gasket', 'funnel') else .25, .5)); p['mat'] = q
        for p in k.parts: p['den'] *= 1.25
    # ================================================================ what carries it. Built at one side, because the two must not hide one another
    pine = dict(tone=(.330, .235, .145), dark=(.150, .092, .050)); BZ = -.27
    M['joist'] = timber(**pine, ring=.0070, grey=.25, crack=.6, knots=3, saw=.8, dents=.8, dirt=1.1); M['raw'] = timber((.560, .425, .255), (.360, .245, .130), ring=.0050, crack=1., gloss=.92, wear=0); M['deck'] = timber((.300, .205, .120), (.130, .078, .042), ring=.0050, grey=.15, crack=.7, knots=2, saw=.5, dirt=1.2, dents=.8); M['nail'] = iron((.150, .130, .110), .75)
    def pile(g): p = g.w; return fbm(p * 420, 2), fbm(p * V(9, 9, 9), 4), noise(p * 130)
    def rug(g):
        a, b, c = pile(g); p = g.w - O; C = V(.105, .050, .024) * (.45 + .75 * a + .45 * b)[:, None]; C = mix(C, V(.150, .085, .042), step(.55, .75, c) * .45); wet = step(.50, .60, fbm(p * 5 + 3, 4) + .10 * p[:, 2]); C = mix(C, C * .52, wet * .8); d = step(.50, .66, fbm(p * 8 + 9, 5) + .06 * np.abs(p[:, 0])); C = mix(C, V(.300, .275, .230) * (.6 + .6 * fbm(p * 60, 2))[:, None], d * .62 * (1 - .5 * wet)); u = step(.42, .27, np.maximum(np.abs(p[:, 0]) - .02, np.abs(p[:, 2] + .01) + .08)) * step(-.03, .0, p[:, 1]); C = C * (1 - .50 * u)[:, None]; C = mix(C, V(.128, .098, .062), step(.56, .64, fbm(p * 4 + 15, 4)) * .6); return C, .95 - .25 * wet, np.zeros(len(a))
    M['rug'] = (rug, lambda g: .0032 * pile(g)[0] + .0012 * pile(g)[2]); M['jute'] = textile((.215, .160, .098), .0110, .4, .95, 1.); M['foam'] = textile((.30, .27, .20), 9., .6, .95, 1.2)
    M['girder'] = coated((.205, .052, .034), iron((.080, .070, .064), .95), .62, (.150, .085, .055), .62, .4); M['mortar'] = stone((.33, .32, .295), .0, 1.2)
    def cmu(g):
        p = g.w - O; f = fbm(p * 190, 2); a = fbm(p * 6, 4); C = V(.300, .290, .262) * (.52 + .50 * f + .55 * a)[:, None]; C = mix(C, V(.44, .43, .40), step(.62, .74, fbm(p * 150 + 5, 2)) * .5); C = mix(C, V(.40, .385, .335) * (.8 + .4 * a)[:, None], step(.50, .53, fbm(p * 15 + 2, 5) + .5 * np.clip(g.n[:, 2], 0, 1) - .28) * .8 * (g.n[:, 2] > .5)); C = mix(C, V(.135, .115, .085), step(.48, .66, fbm(p * V(9, 2.2, 9) + 8, 4)) * .6); C, r = _grime(g, C, np.full(len(p), .95), 1.); return C, r, np.zeros(len(p))
    M['block'] = (cmu, lambda g: .0030 * fbm(g.w * 190, 2) + .0045 * fbm(g.w * 42, 3) - .0050 * step(.030, .006, np.abs(noise(g.w * V(5, 7, 5) + 2) - .5)) * step(.42, .56, fbm(g.w * 2.3, 2)))
    with k.node('ledge'), k.at(T(*O)):
        # carpet: it lies flat under the set, and hangs down over the edge in front where it was torn off
        nx, nt = 47, 26; X = np.linspace(-.755, .750, nx); fz = lambda x: .455 + .045 * jag(V(x * .5, 2., .4)[None], 5, 7, 30)[0]; hang = lambda x: max(.012, .055 + .34 * np.exp(-((x + .41) / .115) ** 4) + .20 * np.exp(-((x - .40) / .115) ** 4) + .22 * np.exp(-((x + .75) / .07) ** 2) + .055 * jag(V(x, .7, .1)[None], 9, 8, 38)[0]); P = []
        for i, x in enumerate(X):
            z1, h_ = fz(x), hang(x); z0 = -.545 + .030 * jag(V(x, 1.4, .2)[None], 2, 7, 30)[0]; row = []; rad = .035
            for j in range(nt):
                t = j / (nt - 1); e = (abs(x) / .75) ** 8 * .022 * jag(V(t * 1.2, x, .3)[None], 11, 8, 34)[0] * np.sign(x)
                if t < .62: u = t / .62; z = lerp(z0, z1, u ** .9); far = max(0, max(abs(x) / .43, abs(z + .01) / .34) - 1); y = .0085 * min(far * 2.2, 1) * jag(V(x, .1, z)[None], 13, 6, 17, .3)[0] - .002 * min(far, 1); row.append(V(x + e, y, z))
                else:
                    s = (t - .62) / .38 * (h_ + rad); a = min(s / (rad * 1.35), HP * 1.02); d_ = max(0, s - rad * 1.35 * HP); wv = .020 * np.sin(x * 23 + d_ * 6) * min(d_ / .1, 1) + .016 * np.sin(x * 9 + 2) * min(d_ / .15, 1); row.append(V(x + e + .012 * np.sin(d_ * 14 + x * 20) * min(d_ / .1, 1), -rad * (1 - np.cos(a)) - d_ * .985, z1 + rad * np.sin(a) + wv))
            P.append(row)
        n_ = len(k.parts); flat_ = [q[:18] for q in P]
        with k.fine(.9): sheet(k, flat_, .0085, 'rug', 'jute', 'jute', 75, (1, 1, 1, 0), 0, .4, (0, 1, .2))
        with k.fine(1.15): sheet(k, [q[17:] for q in P], .0085, 'rug', 'jute', 'jute', 75, (1, 1, 0, 1), 0, .6, (0, .2, 1))
        warp(k.parts[n_:], lambda p: p - V(0, .0043, 0)); frng = [q[-1] for q in P][::1]
        k_ = [V(*q) - V(0, .0043, 0) for q in frng]; way = [(a + (b - a) * u, L) for a, b in zip(k_, k_[1:]) for u, L in zip(rs.rand(2), rs.uniform(.012, .055, 2))]; [k.tube([q + V(0, 0, 0), q + V(rs.randn() * .004, -L * .5, .004 + rs.randn() * .003), q + V(rs.randn() * .010, -L, rs.randn() * .008)], .0007, 'jute', 3, False) for q, L in way]
        # the boards it was nailed on, side by side, each broken where it liked
        zs = np.arange(-.525, .50, .0905); rr = np.random.RandomState(12)
        for i, z in enumerate(zs):
            a, b = -.745 + rr.uniform(-.045, .09) * (1 if 0 < i < 11 else 2), .745 - rr.uniform(-.045, .09); L = b - a; ez = max(0, i - 9)
            if i == len(zs) - 1: a, b = -.70, -.12; L = b - a
            with k.at(T((a + b) / 2, -.0225 - .002 * rr.rand(), z)), k.fine(.75): board(k, L, .088, .019, 'deck', 'raw', (rr.uniform(.02, .07), rr.uniform(.02, .07)), (rr.uniform(.2, .8), rr.uniform(.03, .16)), 7, 5, 30 + i, .0, .0022); slivers(k, [(V(s * (L / 2 - .05), rr.uniform(-.006, .006), rr.uniform(-.035, .035)), V(s * (L / 2 + rr.uniform(.0, .05)), rr.uniform(-.02, .010), rr.uniform(-.045, .045)), .0050) for s in (-1, 1, 1)], 'raw', i)
        with k.at(T(.36, -.0225, .463) @ R('y', -.12) @ R('z', -.16)): board(k, .42, .088, .019, 'deck', 'raw', (.05, .03), (.4, .08), 7, 5, 77, .0, .0022)
        # joists, towards you, snapped off
        J = ((-.60, .47, 41, 0.), (-.205, .60, 42, .02), (.195, .40, 43, -.01), (.595, .545, 44, .03)); JY = -.124
        for x, z1, sd, dr in J:
            z0 = -.80; L = z1 - z0
            with k.at(T(x, JY, (z0 + z1) / 2) @ R('y', -HP) @ R('x', HP)): board(k, L, .180, .040, 'joist', 'raw', (.006, .115), (rr.uniform(.25, .7), .24), 9, 7, sd, .0, .0025); slivers(k, [(V(L / 2 - .12, rr.uniform(-.012, .012), rr.uniform(-.075, .075)), V(L / 2 + rr.uniform(-.02, .075), rr.uniform(-.026, .026), rr.uniform(-.09, .09)), rr.uniform(.006, .011)) for _ in range(7)], 'raw', sd)
        for (x, z, a) in ((-.402, .12, 0), (-.005, -.02, 0), (.395, .09, 0)):                       # bridging between them
            for s in (-1, 1): k.box((x, JY, z + s * .022), (.385, .030, .018), 'joist', .0015, 0, R('z', s * .40))
        # nails that held something once
        for x, z, h_, b in ((-.60, .40, -.05, .8), (-.205, .48, -.045, -.5), (-.205, .36, -.18, .6), (.195, .33, -.06, .9), (.595, .43, -.05, -.8), (.595, .35, -.17, .4)): nail(k, (x + .021, h_, z), (1, .1, .2), .045, b, side=(0, .3, 1)); nail(k, (x - .021, h_ - .02, z - .03), (-1, .1, .2), .040, -b, side=(0, .3, 1))
        # ---- the sill, the wall it lies on, the beam that comes out of the wall
        k.box((-.15, -.2335, -.700), (1.16, .036, .140), 'joist', .003, 0); BW, BH = .390, .190
        tops = (-.352, -.552, -.752, -.952)
        def cmu_(x, y, z, wd, dp, bad, sd, rot=0.):
            """One hollow block, or what is left of it. bad: a plane it broke off along (point, way that is gone), or None."""
            with k.at(T(x, y, z) @ R('y', rot + rr.uniform(-.006, .006))): k.box((0, 0, 0), (wd, BH, dp), 'block', .006, 0); p = k.parts[-1]
            if bad is not None: c, n_ = V(*bad[0]) + O, V(*bad[1]); n_ = n_ / np.linalg.norm(n_); smash(k, p, lambda q: -((q - c) @ n_) + .045 * jag(q, sd, 11, 48, .4), .034, 'block', 'block', .058, .30, .012)
        WZ = -.700
        for c_, y in enumerate(tops):
            off = .0 if c_ % 2 else .20; end = (.50, .36, .20, .02)[c_]
            for i in range(4):
                x = -.700 + BW / 2 + i * .400 - off
                a, b = max(x - BW / 2, -.700), x + BW / 2
                if a > end or b - a < .05: continue
                wd = b - a; bad = ((end, y, WZ), (1, .45 * (-1) ** c_, 0)) if b > end - .06 else ((x, -1.005, WZ), (.15 * (-1) ** i, -1, 0)) if c_ == 3 else None; cmu_((a + b) / 2, y, WZ, wd, .190, bad, c_ * 5 + i)
            k.box(((-.690 + min(end, .5) - .10) / 2, y + .1, WZ), (min(end, .5) - .10 + .690, .012, .176), 'mortar', .001, 0) if c_ else None
            [k.box((-.700 + .400 * i - off + (.395 if 1 else 0), y, WZ), (.012, BH - .004, .174), 'mortar', .001, 1) for i in range(3) if -.68 < -.700 + .400 * i - off + .395 < end - .12]
        # the short wall that comes forward, with the beam lying in a pocket of it
        XW = -.605
        for c_, (y, z1) in enumerate(((-.352, -.360), (-.552 + .070, -.02), (-.752 + .070, -.10), (-.952 + .070, -.24))):
            z = -.600; i = 0
            while z < z1 - .02:
                L = .390 if (i + c_) % 2 else .190; b = min(z + L, z1 + .02); last = z + L + .01 >= z1; dp = b - z; bad = ((XW, y, z1 - .03), (0, .35 * (-1) ** c_, 1)) if last and c_ else None
                cmu_(XW, y, (z + b) / 2, dp, .190, None if bad is None else bad, 60 + c_ * 3 + i, HP); z += L + .010; i += 1
            if c_: k.box((XW, y + .1, (-.600 + z1 - .09) / 2), (.176, .012, z1 - .09 + .600), 'mortar', .001, 2)
        I_ = [(-.050, 0), (.050, 0), (.050, -.010), (.0045, -.014), (.0045, -.136), (.050, -.140), (.050, -.150), (-.050, -.150), (-.050, -.140), (-.0045, -.136), (-.0045, -.014), (-.050, -.010)]; TB = -.2165; way = []
        for t in np.linspace(0, 1, 15): x = lerp(-.690, .640, t); d_ = max(0, x - .26); way.append((x, -.9 * d_ ** 2, 1.55 * d_, 1.4 * d_ ** 1.5))
        outward(k.loft([[V(x - np.sin(b) * y * 1. + (.030 * jag(V(z * 4, y * 3, .3)[None], 5, 12, 50)[0] if i == 14 else 0), TB + s + (y * np.cos(tw) - z * np.sin(tw)), BZ + z * np.cos(tw) + y * np.sin(tw) + .12 * max(0, x - .26) ** 1.3) for z, y in I_] for i, (x, s, b, tw) in enumerate(way)], 'girder', (True, True), 35, grain=0))
        k.box((XW, -.3795, BZ + .02), (.185, .012, .150), 'girder', .001, 0); [k.bolt((x, TB - .0105 - .0, BZ + s * .032), (0, -1, 0), .0080, 'girder', 'hex') for x in (-.42, -.38, .175, .215) for s in (-1, 1)]; [k.bolt((-.62, TB - .1395, BZ + s * .033), (0, 1, 0), .008, 'girder', 'hex') for s in (-1, 1)]
        for x in (-.205, .195): k.box((x + .034, TB + .040, BZ), (.004, .090, .055), 'girder', .001, 1); k.box((x + .018, TB + .0015, BZ), (.036, .004, .055), 'girder', .001, 0)
        # iron bars out of the broken wall, wires, a socket box that dangles
        [k.tube(curve([V(*q) for q in P], 4), .0060, 'girder', 6) for P in ([(.20, -.44, -.70), (.42, -.45, -.69), (.56, -.50, -.62), (.60, -.60, -.56)], [(.02, -.84, -.70), (.20, -.85, -.70), (.33, -.80, -.64)], [(-.60, -.80, -.30), (-.60, -.80, -.12), (-.57, -.86, .0)])]
        M['cable'] = plastic((.42, .41, .36), .55, .4, .3, 1.2, .3)
        for P, r_ in (([(-.40, -.06, -.5), (-.40, -.09, .10), (-.385, -.16, .36), (-.37, -.38, .43), (-.40, -.60, .40)], .0048), ([(-.02, -.05, -.5), (0, -.10, .10), (.02, -.20, .30), (.05, -.42, .33), (.02, -.55, .31), (.045, -.66, .335)], .0048), ([(.40, -.05, -.4), (.41, -.10, .15), (.43, -.17, .38), (.445, -.33, .43)], .0048), ([(-.70, -.05, .1), (-.73, -.08, .30), (-.72, -.25, .37), (-.70, -.41, .35)], .0040)):
            Q = curve([V(*q) for q in P], 5); k.tube(Q, r_, 'cable', 7); f = Q[-1] - Q[-2]; f /= np.linalg.norm(f)
            for j, m__ in enumerate(('black', 'white', 'bare')): s = V(np.cos(j * 2.1), .2, np.sin(j * 2.1)); q = [Q[-1] - f * .003 + s * .0015, Q[-1] + f * .018 + s * .006, Q[-1] + f * .034 + s * (.012 + .004 * j)]; k.tube(q, .0013, m__, 5, False); k.tube([q[-1], q[-1] + f * .010 + s * .002], .0006, 'bare', 4, False)
        with k.at(T(.447, -.375, .432) @ R('z', .3) @ R('y', .6)): [k.box(c, s, 'zinc', .001, 1) for c, s in (((0, 0, -.022), (.052, .095, .002)), ((-.026, 0, 0), (.002, .095, .044)), ((.026, 0, 0), (.002, .095, .044)), ((0, .047, 0), (.052, .002, .044)), ((0, -.047, 0), (.052, .002, .044)))]; k.box((0, 0, .010), (.034, .068, .020), 'white', .002, 1); [k.box((sx_, sy_, .0205), (.0025, .009, .001), 'black', 0, 1) for sx_ in (-.006, .006) for sy_ in (-.018, .018)]
        # insulation that slid down between the joists
        with k.at(T(-.40, -.100, .24) @ R('x', np.pi)): heap(k, (0, 0, 0), (.165, .215, .185), 'wool', 15, 26, 9, sink=.25, fold=.35, freq=1.5)
        with k.at(T(.39, -.105, .02) @ R('x', np.pi)): heap(k, (0, 0, 0), (.165, .150, .200), 'wool', 17, 24, 8, sink=.25, fold=.35, freq=1.5)
        # ---- crumbs: plaster, glass, splinters, all round the set
        M['gyp'] = stone((.52, .50, .45), 0., .8); M['pane_'] = flat((.12, .15, .145), .05, .1, .3)
        for i in range(34):
            x, z = rr.uniform(-.70, .70), rr.uniform(-.48, .42); s = rr.uniform(.005, .017) * (1.5 if i < 5 else 1)
            if abs(x) < .37 and -.30 < z < .26: z = rr.uniform(.27, .42)
            v, t = ball(s, 5, 3); k.add(v * V(1, .55, .8) * (1 + .5 * (noise(v * 90 + i)[:, None] - .5)) + V(x, .0010 + s * .28, z), t, 'gyp', 30)
        for i in range(16):
            x, z = rr.uniform(-.62, .55), rr.uniform(.27, .43); s = rr.uniform(.010, .030); a = rr.rand(3) * 1.2 + np.arange(3) * 2.1
            with k.at(T(x, .0035, z) @ R('y', rr.rand() * 6) @ R('x', rr.uniform(-.16, .16)) @ R('x', -HP)): k.prism([(s * np.cos(b), s * np.sin(b) * .8) for b in a], .0022, 'pane_', 0, 30)
        slivers(k, [(V(x, .003, z), V(x + np.cos(a) * L, .004 + rr.uniform(0, .010), z + np.sin(a) * L), rr.uniform(.0015, .0040)) for x, z, a, L in zip(rr.uniform(-.65, .6, 18), rr.uniform(.27, .42, 18), rr.rand(18) * 6.3, rr.uniform(.03, .10, 18))], 'raw', 5); leaf(k, (.52, .002, .33), (.5, .02, .6), (0, 1, 0), .075, 'leaves2', -.1); leaf(k, (-.50, .002, .22), (.7, .02, .3), (0, 1, 0), .070, 'leaves', -.1)
    for p in k.parts:
        if p['node'] == 'ledge': p['den'] *= {'block': .62, 'mortar': .35, 'joist': .85, 'foam': .5, 'jute': 1.25}.get(p['mat'].split('~')[0], 1.)
    k.bake('storm_wreck', 2048, None, 40, .010, loose=('tv', 'ledge'), fine_n=4)
    if 'SHARES' not in os.environ: home('storm_wreck', 'ledge')

# ---------------------------------------------------------------- across the road: one house, seen three times over, a fence, a mailbox, a pole. The house stands with its front wall at z = 0 and looks to +z
def yard():
    k = Kit(); rs = np.random.RandomState(6); W, D, h = 9.6, 7., 2.9; k.pivot = dict(house=V(0, 0, 0), fence=V(30, 0, 0), box=V(40, 0, 0), pole=V(50, 0, 0)); wins = [(-3.3, 1.55, 1.5, 1.35), (-1.1, 1.55, .9, 1.25), (3.1, 1.55, 1.7, 1.35)]; dx = 1.0
    with k.node('house'):
        k.box((0, .15, -D / 2), (W + .06, .30, D + .06), 'found', .02, 0)
        for i in range(17): y = .30 + i * .153; k.box((0, y + .076, -.02), (W, .158, .045), 'siding', .006, 0, R('x', -.09)); [k.box((s * (W / 2 + .0), y + .076, -D / 2), (.045, .158, D), 'siding', .006, 2, R('z', s * .09)) for s in (-1, 1)]
        for x, y, w, hh in wins:
            k.box((x, y, .025), (w, hh, .03), 'glass', .002, 1); [k.box((x + s * (w / 2 + .05), y, .045), (.10, hh + .2, .06), 'trim', .01, 1) for s in (-1, 1)]; [k.box((x, y + s * (hh / 2 + .05), .045), (w + .2, .10, .07), 'trim', .01, 0) for s in (-1, 1)]; k.box((x, y, .050), (.05, hh, .03), 'trim', .004, 1); k.box((x, y, .050), (w, .05, .03), 'trim', .004, 0); [k.box((x + s * (w / 2 + .28), y, .035), (.32, hh + .1, .035), 'shutter', .008, 1) for s in (-1, 1)]; [k.box((x + s * w * .34, y + .05, .012), (w * .30, hh * .9, .01), 'drape', 0, 1) for s in (-1, 1)]
        k.box((dx, 1.34, .02), (.95, 2.08, .04), 'door', .01, 1); [k.box((dx + s * .53, 1.38, .045), (.11, 2.25, .06), 'trim', .01, 1) for s in (-1, 1)]; k.box((dx, 2.46, .045), (1.2, .12, .07), 'trim', .01, 0)
        k.box((dx, .22, .75), (2.6, .12, 1.5), 'deck', .015, 0); [k.box((dx, .07 + .0, 1.65 + i * .28), (1.3, .14 - i * .0, .30), 'found', .015, 0) for i in range(1)]; [k.box((dx + s * 1.2, 1.32, 1.40), (.11, 2.1, .11), 'trim', .012, 1) for s in (-1, 1)]; k.box((dx, 2.42, .74), (2.75, .14, 1.62), 'trim', .015, 0)
        sl = np.arctan2(2.0, D / 2 + .4); L = np.hypot(2.0, D / 2 + .4)
        for s, zz in ((1, .4), (-1, -D - .4)):
            with k.at(T(0, h + 1.0, (-D / 2 + zz) / 2) @ R('x', s * sl)): k.box((0, .05, 0), (W + .8, .10, L), 'roof', .02, 0)
        for s in (-1, 1): k.prism([(-D / 2, 0), (D / 2, 0), (0, 1.88)], .05, 'siding', .004); p = k.parts[-1]; p['v'] = p['v'] @ np.array([[0, 0, 1], [0, 1, 0], [1, 0, 0]]).T + V(s * (W / 2 - .02), h, -D / 2)
        with k.at(T(dx, 2.62, .74) @ R('x', .22)): k.box((0, 0, 0), (2.9, .07, 1.75), 'roof', .015, 0)
        k.box((W / 2 + .35, 2.9, -2.6), (.9, 5.8, 1.1), 'brick', .02, 1); k.box((W / 2 + .35, 5.85, -2.6), (1.02, .14, 1.22), 'found', .02, 0); [k.rod((W / 2 + .35, 5.9, -2.6 + s * .25), (W / 2 + .35, 6.15, -2.6 + s * .25), .11, 'clay', 12) for s in (-1, 1)]
        for i in range(9): crumple(k, (-4.3 + i * .62 + (1.9 if i > 5 else 0), .42, .62), V(.42, .42, .40), 'bush', rs, 12, 8, .35)
    with k.node('fence'), k.at(T(30, 0, 0)):                                                           # 2.4 m of it
        for y in (.30, .78): k.box((0, y, -.02), (2.4, .07, .03), 'trim', .004, 0)
        for i in range(17): x = -1.13 + i * .1412; k.prism([(-.040, 0), (.040, 0), (.040, .92), (0, .99), (-.040, .92)], .020, 'trim', .003, grain=1); k.parts[-1]['v'] += V(x, .03 + rs.uniform(-.01, .01), .008)
        k.box((-1.2, .52, -.03), (.10, 1.04, .10), 'trim', .01, 1)
    with k.node('box'), k.at(T(40, 0, 0)): k.box((0, .52, 0), (.09, 1.04, .09), 'grey_wood', .008, 1); k.loft([[V(np.cos(a) * .085 if a < np.pi else x_, y_, z) for a, x_, y_ in [(q, 0, 1.17 + .085 * np.sin(q)) for q in np.linspace(0, np.pi - 1e-3, 9)] + [(9, -.085, 1.05), (9, .085, 1.05)]] for z in (-.24, .24)], 'tin', (True, True), 40, grain=2); k.box((.094, 1.24, .05), (.006, .16, .03), 'red', .001, 1)
    with k.node('pole'), k.at(T(50, 0, 0)):
        k.tube([V(0, 0, 0), V(.02, 4., .01), V(0, 8.6, 0)], [.15, .13, .105], 'grey_wood', 14); k.box((0, 7.9, .12), (2.3, .12, .10), 'grey_wood', .01, 0); k.box((0, 7.1, .12), (1.7, .11, .10), 'grey_wood', .01, 0); [k.lathe([(.0, .13), (.035, .125), (.045, .06), (.03, .05), (.045, .02), (.02, 0)], 'glass', 12) or k.parts[-1].__setitem__('v', k.parts[-1]['v'] + V(x, y + .06, .12)) for x, y in ((-1.05, 7.9), (-.6, 7.9), (.6, 7.9), (1.05, 7.9), (-.75, 7.1), (.75, 7.1))]; k.rod((.32, 6.1, .05), (.32, 6.95, .05), .21, 'tin', 18)
    mats = dict(found=stone((.40, .39, .36), .2), siding=paint((.56, .55, .50), .15, (.30, .24, .16), .1, .7, .3, .9, 0), glass=pane((.050, .060, .070), .4), trim=paint((.62, .61, .57), .25, (.33, .28, .20), .1, .6, .2, .8, 0), shutter=paint((.09, .16, .13), .2, (.3, .25, .17), .1, .6, .2, .7, 0), drape=flat((.40, .36, .28), .9), door=paint((.36, .06, .045), .1, (.3, .2, .1), 0, .5, .1, .6, 0), deck=wood((.34, .29, .22), (.15, .12, .09), grey=.6), roof=shingle((.150, .130, .120), .30, .15), brick=stone((.30, .135, .095), .1), clay=stone((.36, .17, .10), 0.), bush=flat((.055, .105, .030), .95, 0, 1.4, 0, .02), tin=tin((.44, .44, .44), .3), red=flat((.45, .04, .03), .5))
    k.bake('storm_yard', 1024, mats, 36, .10, far=3., eyes=[(x, 1.8, z) for x in (-6, 0, 6) for z in (9, 24)], away=.12, loose=('fence', 'box', 'pole'), floor=0.)

def plaid(g):
    p = _o(g); q = g.q / .092; a, b = q[:, 0] % 1, q[:, 2] % 1; C = np.tile(V(.300, .190, .095), (len(q), 1)); f = lambda t, c, w: step(w, w * .8, np.abs(t - c)); C = mix(C, V(.420, .300, .150), f(a, .30, .10) * .6); C = mix(C, V(.420, .300, .150), f(b, .30, .10) * .6); C = mix(C, V(.110, .055, .030), f(a, .62, .05) * .75); C = mix(C, V(.110, .055, .030), f(b, .62, .05) * .75); C = mix(C, V(.430, .130, .045), f(a, .84, .018) * .9); C = mix(C, V(.430, .130, .045), f(b, .84, .018) * .9); C = C * (.80 + .24 * fbm(p * 420, 2) + .16 * (fbm(p * 9, 3) - .4))[:, None]; C = mix(C, C * 1.35 + .02, step(.5, .95, g.edge) * .3); C, r = _grime(g, C, np.full(len(p), .95), .7); return C, r, np.zeros(len(p))
# the same sofa once more, whole: it comes down the stairs after you, underside first
def sofa():
    k = Kit(); rs = np.random.RandomState(21); s_l, s_r = -1.36, .66; k.pivot['sofa'] = V(0, 0, 0); m = T(.35, -.45, -.07); w = (s_r - s_l - .42) / 3
    with k.node('sofa'), k.at(m):
        k.box(((s_l + s_r) / 2, .215, .12), (s_r - s_l - .06, .17, .80), 'plaid', .03, 0); [tufted(w - .006, .165, .66, 'plaid', k, (s_l + .21 + w * (i + .5), .375, -.02), .040, .018) for i in range(3)]
        for x in (s_l + .105, s_r - .105):
            P = [[V(x + a, y, z) for a, y in ((-.095, .10), (-.095, .50), (-.105, .57), (-.080, .625), (-.030, .645), (.030, .645), (.080, .625), (.105, .57), (.095, .50), (.095, .10))][::-1] for z in (-.375, -.36, .40, .46)]; k.loft(P, 'plaid', (True, True), 50, grain=2)
        for i in range(3): xx = s_l + .21 + w * (i + .5); P = [[V(xx + a * (1 - .06 * abs(t - .5)), .44 + .46 * t, .30 + .13 * t + b * (.4 + .6 * np.sin(np.pi * np.clip(t * .92 + .04, 0, 1)) ** .5)) for a, b in rrect(w - .008, .20, .05, 5)][::-1] for t in np.linspace(0, 1, 9)]; k.loft(P, 'plaid', (True, True), 60, grain=0)
        k.box(((s_l + s_r) / 2, .47, .515), (s_r - s_l - .40, .70, .03), 'plaid', .012, 0)                                             # the back of the back
        [k.rod((x, -.005, z), (x, .13, z), .022, 'walnut', 10) for x in (s_l + .10, s_r - .10) for z in (-.26, .40)]
        # underneath: a frame of rough wood, black cloth stapled to it that hangs through and has come off in one corner, and the springs behind it
        x0, x1, z0, z1 = s_l + .03, s_r - .03, -.27, .51; [k.box(((x0 + x1) / 2, .118, z), (x1 - x0, .040, .055), 'old', .004, 0) for z in (z0 + .03, z1 - .03)]; [k.box((x, .118, (z0 + z1) / 2), (.055, .040, z1 - z0 - .11), 'old', .004, 2) for x in (x0 + .03, x0 + .66, x1 - .66, x1 - .03)]
        for a, b, tear in ((x0 + .06, x0 + .63, 0), (x0 + .69, x1 - .69, .8), (x1 - .63, x1 - .06, 0)):
            n = 12; k.grid([[V(lerp(a, b, u), .100 - .060 * np.sin(np.pi * u) * np.sin(np.pi * v) - tear * .16 * max(u + v - 1.35, 0) * (1 + .3 * np.sin(9 * u)), lerp(z0 + .06, z1 - .06, v)) for u in np.linspace(0, 1, n)] for v in np.linspace(0, 1, n)], 'gauze', 50); q = k.parts[-1]; k.parts.append({**q, 't': q['t'][:, ::-1], 'v': q['v'] - V(0, .002, 0)})
        [k.tube([V(cx + .032 * np.cos(a) * (1 - .25 * np.sin(a / 8)), .175 - a * .0052 - .02 * hang * a / 25, cz + .032 * np.sin(a)) for a in np.linspace(0, 25, 60)], .0022, 'steel', 5) for cx, cz, hang in ((x1 - .80, z1 - .16, 1.6), (x1 - .93, z1 - .14, .6), (x1 - .80, z1 - .32, .2))]
    k.bake('storm_sofa', 1024, dict(plaid=(plaid, None), walnut=wood((.150, .080, .040), (.060, .030, .016), wear=.4, gloss=.35, crack=.2, fine=1.), old=old((.330, .240, .150), .5), gauze=cloth((.045, .042, .040), 500.), steel=iron((.24, .22, .20), .5)), 40, .014, loose=('sofa',), eyes=[(0, 0, 0)])

# ---------------------------------------------------------------- what floats, and what flies. Each on its own origin, at the height of the water
def snapshot(im_w=400, im_h=490, old_=.6):
    """The house, the year they moved in: a print from a cheap camera, gone brown and soft. The four of them stand in front of it."""
    r = np.random.RandomState(8)
    def f(d, W, H):
        sky = np.linspace(0, 1, H)[:, None, None]; A = (np.array((150, 178, 196)) * (1 - sky) + np.array((232, 224, 204)) * sky); im = Image.fromarray(np.tile(A, (1, W, 1)).astype(np.uint8)).convert('RGB'); d = ImageDraw.Draw(im)
        q = lambda *a: [(x * W, y * H) for x, y in a]; [d.ellipse((W * x - W * w, H * y - H * w * .5, W * x + W * w, H * y + H * w * .5), fill=(228, 226, 216)) for x, y, w in ((.18, .10, .16), (.32, .12, .12), (.80, .07, .20))]
        for x, y, s in ((.02, .36, .20), (.96, .33, .24), (.86, .40, .15)): [d.ellipse((W * (x + a) - W * b, H * (y + c) - H * b * .8, W * (x + a) + W * b, H * (y + c) + H * b * .8), fill=tuple(int(k * u) for k in (74, 88, 52))) for a, c, b, u in zip(r.randn(40) * s * .4, r.randn(40) * s * .35, r.rand(40) * s * .24, .7 + .5 * r.rand(40))]
        d.polygon(q((0, .62), (1, .60), (1, 1), (0, 1)), fill=(122, 128, 74)); d.polygon(q((.44, .66), (.56, .66), (.72, 1), (.34, 1)), fill=(168, 158, 138)); d.rectangle(q((.14, .38), (.86, .66)), fill=(214, 206, 186)); [d.line(q((.14, y), (.86, y)), fill=(188, 180, 160), width=2) for y in np.arange(.39, .66, .016)]; d.polygon(q((.09, .40), (.17, .25), (.83, .25), (.91, .40)), fill=(96, 72, 62)); [d.line(q((.10, y), (.90, y)), fill=(82, 60, 52), width=2) for y in np.arange(.27, .40, .018)]; d.rectangle(q((.70, .17), (.77, .30)), fill=(128, 66, 50))
        for x in (.21, .33, .64, .76): d.rectangle(q((x - .012, .43), (x + .072, .555)), fill=(232, 226, 210)); d.rectangle(q((x, .44), (x + .06, .545)), fill=(58, 66, 72)); d.line(q((x + .03, .44), (x + .03, .545)), fill=(222, 216, 200), width=4); d.line(q((x, .49), (x + .06, .49)), fill=(222, 216, 200), width=4); d.polygon(q((x, .44), (x + .06, .44), (x, .50)), fill=(120, 136, 142))
        d.rectangle(q((.455, .43), (.545, .66)), fill=(104, 44, 34)); d.polygon(q((.40, .42), (.50, .355), (.60, .42)), fill=(108, 82, 70)); [d.rectangle(q((x, .42), (x + .012, .66)), fill=(232, 226, 210)) for x in (.41, .578)]
        for x, h, top, leg, hair in ((.36, .33, (92, 108, 134), (66, 62, 70), (62, 44, 32)), (.485, .30, (176, 104, 78), (120, 108, 92), (110, 72, 42)), (.60, .20, (206, 176, 92), (72, 82, 112), (140, 100, 58)), (.68, .165, (150, 62, 62), (180, 172, 158), (96, 62, 38))):
            y = .90; w = h * .17; d.ellipse(q((x - w * 1.2, y - .010), (x + w * 1.9, y + .012)), fill=(88, 92, 54)); [d.line(q((x + s * w * .32, y - h * .48), (x + s * w * .38, y)), fill=leg, width=int(W * w * .62)) for s in (-1, 1)]; d.rounded_rectangle(q((x - w * .72, y - h * .84), (x + w * .72, y - h * .44)), W * .02, fill=top); [d.line(q((x + s * w * .70, y - h * .80), (x + s * w * 1.05, y - h * .46)), fill=top, width=int(W * w * .36)) for s in (-1, 1)]; d.ellipse(q((x - w * .40, y - h * 1.02), (x + w * .40, y - h * .84)), fill=(206, 164, 134)); d.chord(q((x - w * .46, y - h * 1.04), (x + w * .46, y - h * .85)), 170, 370, fill=hair)
        im = im.filter(ImageFilter.GaussianBlur(W * .0042)); A = np.asarray(im, float); g = A.mean(-1, keepdims=True); A = A * (1 - old_) + g * V(1.06, .96, .78) * old_; A = A * .82 + 26; y, x = np.mgrid[0:H, 0:W]; A = A * (1 - .30 * (((x / W - .5) ** 2 + (y / H - .5) ** 2) * 2))[..., None] + r.randn(H, W, 1) * 5; return Image.fromarray(clamp(A, 0, 255).astype(np.uint8)).convert('RGBA')
    return art(im_w, im_h, f)
def adrift():
    k = Shop(); rs = np.random.RandomState(9); names = []
    def at(n): k.pivot[n] = V(len(names) * 4., 0, 0); names.append(n); return T(*k.pivot[n])
    M = k.mats; pine = dict(tone=(.330, .235, .145), dark=(.150, .092, .050))
    # ---- a child's ball: six panels and a band, welded along the seams, a plug to blow it up by
    def ball_(g):
        d = g.w - k.pivot['ball'] - V(0, .06, 0); d = d / np.linalg.norm(d, axis=1)[:, None]; f = np.arctan2(d[:, 0], d[:, 2]); s = np.abs(np.sin(f * 3)) * np.sqrt(np.maximum(1 - d[:, 1] ** 2, 0)); band = np.abs(d[:, 1]) < .20; C = np.where(band[:, None], V(.52, .48, .38), np.where(np.sin(f * 3)[:, None] > 0, V(.315, .058, .042), V(.060, .115, .215))); C = np.where((d[:, 1] > .955)[:, None], V(.52, .48, .38), C)
        st = frac(f / tau * 12); star = band & (np.hypot((st - .5) * .5, d[:, 1]) < .085 + .035 * np.cos(5 * np.arctan2((st - .5) * .5, d[:, 1]))); C = np.where(star[:, None], V(.38, .050, .035), C); seam = np.minimum(np.minimum(s / 3 + 9 * band, np.abs(np.abs(d[:, 1]) - .20)), np.abs(d[:, 1] - .955) * .6); return C, seam
    def ballc(g): C, s = ball_(g); p = _o(g); C = C * (.80 + .30 * fbm(p * 7, 3))[:, None]; C = mix(C, C * .55 + .16, step(.42, .75, fbm(p * 5 + 4, 4)) * .45); C = mix(C, C * .55, step(.030, .012, s) * .55); C, r = _grime(g, C, .34 + .25 * fbm(p * 12, 3), .8); return C, r, np.zeros(len(p))
    k.mat((ballc, lambda g: .0011 * step(.026, .012, ball_(g)[1]) - .0006 * step(.010, .004, ball_(g)[1]) + .0009 * fbm(_o(g) * 16, 3)), 'b'); M['ball'] = soaked(scored(M.pop('b~%d' % (len(M) - 1)), .5, .5), 0, .55)
    with k.node('ball'), k.at(at('ball') @ T(0, .06, 0)): k.add(*ball(.1145, 36, 22), 'ball', 80); k.lathe([(.0, .1165), (.0045, .1165), (.0055, .1155), (.0060, .1145), (.0115, .1140), (.0125, .1125)], 'ball', 12)
    # ---- boards out of a floor that was
    for n, L, ends, split, holes, seed in (('plank0', 1.25, (.035, .075), (.30, .20), ((-.55, .035), (-.545, -.040), (.02, .038), (.025, -.036), (.47, .03), (.47, -.04)), 3), ('plank1', .82, (.090, .030), (.68, .13), ((-.05, .040), (-.04, -.034), (.33, .03), (.33, -.035)), 11)):
        M['w' + n] = soaked(timber(**pine, ring=.0060, grey=.45, crack=.8, knots=3, saw=.6, raw=.030, holes=holes, dents=.9), 0, .55); M['r' + n] = timber((.500, .375, .225), (.330, .225, .125), ring=.004, crack=1., gloss=.92, wear=0)
        with k.node(n), k.at(at(n) @ T(0, .006, 0)):
            board(k, L, .138, .034, 'w' + n, 'r' + n, ends, split, 8, 5, seed); h = L / 2; x0, x1 = holes[-2], holes[-1]; nail(k, (x0[0], .017, x0[1]), (.10, 1, 0), .034, -.5); nail(k, (x1[0] + .02, .017, x1[1]), (-.1, 1, .1), .036, .9, side=(.5, 0, -1))
            slivers(k, (((-h + ends[0] * 1.5, .004, .030), (-h - .004, .012, .036), .0062), ((h - ends[1] * 1.5, .006, -.034), (h - .002, .016, -.044), .0060), ((h - ends[1] * 1.5, -.004, .045), (h - .004, -.010, .040), .0058)), 'r' + n, seed)
    # ---- a stud snapped off lengthwise. The point is at -z, 0 is where it goes in
    def stab(m):
        def c(g): C, r, z = m[0](g); p = g.w - k.pivot['stake']; f = fbm(p * V(70, 70, 12), 4); e = .075 + .10 * (fbm(p * V(60, 60, 4) + 3, 3) - .44) * 2; w = step(e + .02, e - .03, p[:, 2]); t = step(.40, .62, f + .5 * w); C = mix(C, V(.135, .012, .008), w * (.55 + .45 * t)); C = mix(C, V(.045, .006, .004), w * step(.55, .70, f) * .7); return C, r * (1 - w) + (.20 + .35 * f) * w, z
        return c, m[1]
    M['stud'] = stab(timber((.500, .370, .215), (.330, .215, .110), ring=.0050, crack=.3, knots=2, saw=1., wear=.2, holes=((.20, .01),))); M['torn'] = stab(timber((.560, .425, .255), (.360, .245, .130), ring=.0032, crack=1., knots=0, wear=0, gloss=.9))
    with k.node('stake'), k.at(at('stake')):
        C = [(-.6, -1), (-1, -.88), (-1, -.4), (-1, .1), (-1, .5), (-1, .88), (-.6, 1), (.6, 1), (1, .88), (1, .45), (1, -.1), (1, -.5), (1, -.88), (.6, -1)]; n = lambda *q: noise(V(*q)[None])[0] - .5
        def tip(t, q, j): s = 1 - .95 * t ** (.85 + .5 * abs(n(j * 1.7, 2., 5.))); w = .30 * t * (1 - t) * 4; return V(.019 * s * q[0] * (1 + w * n(j * 3.1, t * 7, 1.) * 2) + .012 * t * (1 + .4 * np.sin(t * 9)), .044 * s * q[1] * (1 + w * n(j * 2.3, t * 9, 4.) * 1.6) - .020 * t, .26 - t * .46 + .05 * n(j * 1.9, .3, 8.) * (t < .02) + .012 * n(j * 4.7, t * 5, 2.) * t)
        k.loft([[V(.019 * q[0], .044 * q[1], z) for q in C] for z in (.86, .60, .42)] + [[tip(0, q, j) for j, q in enumerate(C)]], 'stud', (True, False), 40, grain=2); k.loft([[tip(t, q, j) for j, q in enumerate(C)] for t in np.linspace(0, 1, 13)], 'torn', (False, True), 24, grain=2)
        slivers(k, (((.012, .024, .16), (.034, .058, -.02), .0055), ((-.012, -.030, .19), (-.030, -.044, .02), .0050), ((.006, .036, .22), (.018, .060, .07), .0045), ((-.014, .012, .14), (-.028, .016, .01), .0040), ((.014, -.020, .12), (.020, -.040, -.03), .0040)), 'torn', 4)
    # ---- the laundry basket: a moulded one, ribs between hoops, a rolled lip, a grip in either end
    M['tub'] = soaked(plastic((.235, .335, .390), .46, .8, 1., 1.0, .5), 0, .8); M['towel'] = soaked(textile(lambda q: mix(np.tile(V(.44, .41, .35), (len(q), 1)), V(.27, .075, .055), ((np.abs(frac(q[:, 0] / .085) - .5) < .10) | (np.abs(frac(q[:, 0] / .085) - .28) < .02)) * 1.), terry=1., crumple=.7), 0, .6); M['denim'] = textile(lambda q: V(.085, .125, .195) * (.8 + .4 * noise(q * V(900, 1, 900)))[:, None], crumple=1.1)
    with k.node('basket'), k.at(at('basket') @ T(0, -.10, 0)), k.fine(.85):
        def hoop(g, y, n=72): q = rrect(.56 * g, .38 * g, .085 * g, 6); return [V(x, y, z) for x, z in even(np.vstack([q, q[:1]]), n + 1)[:-1]]
        lo, hi = hoop(.80, .014), hoop(.955, .238); mid = lambda t: [a + (b - a) * t for a, b in zip(lo, hi)]; bar = lambda Q, w, h: k.loft([[p + u * a + V(0, b, 0) for a, b in ((-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2))] for p, u in ((p, V(p[0] / .28 ** 2, 0, p[2] / .19 ** 2) / np.linalg.norm(V(p[0] / .28 ** 2, 0, p[2] / .19 ** 2))) for p in Q + Q[:1])], 'tub', (False, False), 40)
        bar(lo, .006, .018); bar(mid(.36)[::1], .0045, .011); bar(mid(.70), .0045, .011); bar(mid(.985), .0050, .012); grip = lambda i: abs(hi[i][2]) < .052
        L_ = [(look(a - V(0, .002, 0), b - a, V(a[0] / .078, 0, a[2] / .036)) @ S(1, 1, np.linalg.norm(b - a))) for i, (a, b) in enumerate(zip(lo, hi)) if i % 2 == 0]
        with k.many(L_): k.loft([[V(x, y, z) for x, y in ((-.0050, -.0016), (.0050, -.0016), (.0036, .0022), (-.0036, .0022))] for z in (0, .5, 1)], 'tub', (False, False), 40, grain=2)
        top = hoop(.975, .284); idx = [i for i in range(72) if not grip(i)]
        cuts = [j + 1 for j in range(len(idx) - 1) if idx[j + 1] != idx[j] + 1]; seg = [idx[a:b] for a, b in zip([0] + cuts, cuts + [len(idx)])]; seg = [seg[-1] + seg[0], *seg[1:-1]]
        for sg in seg: sheet(k, [[hi[i] + (top[i] - hi[i]) * t for t in (0, 1)] for i in sg], .0036, 'tub')
        lip = ((-.002, -.004), (-.002, .003), (.003, .0065), (.010, .0055), (.0145, .000), (.0150, -.012), (.0125, -.013), (.0110, -.002), (.004, .0015), (.003, -.004)); P = []
        for p in top + top[:1]: u = V(p[0] / .28 ** 2, 0, p[2] / .19 ** 2); u /= np.linalg.norm(u); P.append([p + u * a + V(0, b, 0) for a, b in lip])
        k.loft(P, 'tub', (False, False), 50); [k.box((x, .010, 0), (.009, .005, .285), 'tub', 0, 2) for x in np.linspace(-.18, .18, 9)]; [k.box((0, .013, z), (.42, .005, .009), 'tub', 0, 0) for z in np.linspace(-.11, .11, 5)]
        heap(k, (-.02, .10, .0), (.215, .145, .135), 'towel', 3, 34, 13, fold=.5); heap(k, (.075, .165, .02), (.125, .095, .095), 'denim', 8, 26, 10, fold=.5)
        way = curve([V(-.09, .20, .06), V(-.09, .262, .145), V(-.09, .298, .184), V(-.092, .272, .2035), V(-.10, .19, .197), V(-.105, .125, .186)], 3); sheet(k, [[p + V(s * .058 + .006 * np.sin(i * 1.1), .004 * np.sin(s * 9 + i), .006 * np.sin(s * 11 + i * .5) * (i > 6)) for s in (-1, -.5, 0, .5, 1)][::-1] for i, p in enumerate(way)], .005, 'towel', None, None, 70)
    # ---- a gallon of bleach
    M['poly'] = soaked(plastic((.470, .462, .420), .40, .7, .6, .9, .45), 0, .6); M['cap'] = plastic((.050, .085, .270), .40, .9, .5)
    def bleach(d, W, H):
        d.rounded_rectangle((0, 0, W, H), W * .06, fill=(34, 56, 104)); d.polygon([(0, H * .60), (W, H * .40), (W, H * .56), (0, H * .76)], fill=(226, 170, 40)); d.polygon([(0, H * .64), (W, H * .44), (W, H * .52), (0, H * .72)], fill=(238, 232, 214)); block(d, (W / 2, H * .13), 'WHITEWELL', H * .085, (238, 232, 214), .95); block(d, (W / 2, H * .31), 'BLEACH', H * .165, (226, 220, 200), 1.25, .85); d.text((W / 2, H * .86), 'whiter than you remember', fill=(238, 232, 214), font=font(H * .085, 'italic'), anchor='mm')
    def danger(d, W, H): d.rectangle((0, 0, W, H), fill=(228, 224, 210)); d.rectangle((0, 0, W, H * .22), fill=(168, 30, 26)); block(d, (W / 2, H * .11), 'DANGER', H * .12, (238, 232, 214), 1.2); [d.text((W * .06, H * (.27 + .087 * i)), t, fill=(40, 38, 40), font=font(H * .070, 'type')) for i, t in enumerate(('Harmful if swallowed.', 'Do not mix with other', 'cleaners. Keep away from', 'children. Do not breathe', 'the fumes. In case of', 'flood: get upstairs.', '      ONE GALLON'))]
    m = at('jug') @ T(0, .045, 0) @ R('z', np.pi / 2 - .12) @ T(0, -.15, 0)
    with k.node('jug'), k.at(m), k.fine(1.6):
        h = .30; jr = ((0, .064, .064, .043), (.012, .071, .071, .0495), (.05, .075, .075, .0525), (.13, .0745, .0745, .0522), (.16, .075, .075, .0525), (.42, .075, .075, .0525), (.47, .075, .0725, .0525), (.53, .0745, .057, .051), (.60, .073, .042, .049), (.68, .067, .034, .045), (.76, .054, .030, .038), (.815, .038, .026, .030), (.85, .025, .022, .022), (.87, .0195, .0195, .0195), (.905, .0195, .0195, .0195))
        nm = k.on('poly', P_(art(300, 330, bleach), .098, .108, T(-.004, .094, .052), rough=.30, age=.45, deep=.02), P_(art(300, 330, danger), .098, .108, T(-.004, .094, -.052) @ R('y', np.pi), rough=.5, age=.5, deep=.02), P_(art(260, 60, lambda d, W, H: block(d, (W / 2, H / 2), '1 GAL  3.78 L', H * .55, (150, 148, 138), .9)), .070, .016, T(-.02, .188, .0485) @ R('x', -.05), tall=.0007, age=0, deep=.012))
        k.loft([[V((a if np.cos(q) < 0 else b) * np.sign(np.cos(q)) * abs(np.cos(q)) ** .72, y * h, c * np.sign(np.sin(q)) * abs(np.sin(q)) ** .72) for q in np.arange(32) / 32 * tau] for y, a, b, c in jr], nm, (True, True), 60, grain=1)
        with k.fine(.7): k.tube(curve([V(.018, .243, 0), V(.040, .249, 0), V(.060, .236, 0), V(.067, .205, 0), V(.066, .170, 0), V(.058, .146, 0), V(.042, .130, 0)], 3), .0118, 'poly', 10, False, 70, (0, 0, 1))
        k.lathe([(.0215, .2745), (.0245, .2735), (.0245, .2700), (.0200, .2690)], 'poly', 22); q = np.arange(56) / 56 * tau; rc = lambda s: [.0238 + (.0010 if i % 2 else 0) - s for i in range(56)]; k.loft([[V(r_ * np.cos(a), y, r_ * np.sin(a)) for a, r_ in zip(q, rc(s))] for y, s in ((.2765, .0004), (.3020, .0004), (.3042, .0022), (.3046, .0060))], 'cap', (True, True), 35, grain=1); k.lathe([(0, .3056), (.0095, .3056), (.0105, .3045)], 'cap', 18)
    # ---- what is left of a gallon of paint
    def paintcan(k, r_, h, mat, lid, label, dent=((.9, .55, .010), (3.9, .3, .006)), n=32, handle=True, ears=True):
        """A tin with a pressed lid, a seam down the back, two ears and a wire to carry it by."""
        def wob(p):
            a = np.arctan2(p[:, 0], p[:, 2]); d = np.zeros(len(p))
            for b, y, w in dent: u = (np.abs((a - b + np.pi) % tau - np.pi) * r_) / (r_ * .50); d += w * np.exp(-u * u) * np.exp(-((p[:, 1] - y * h) / (h * .16)) ** 2)
            s = 1 - d / np.maximum(np.hypot(p[:, 0], p[:, 2]), 1e-3); return p * np.stack([s, np.ones(len(p)), s], -1)
        y = lambda q: h * q; R_ = r_; k.lathe([(R_ - .0005, h - .0055), (R_, h - .008), *[(R_, y(t)) for t in (.86, .72, .58, .44, .30, .16)], (R_, .011), (R_ + .0004, .0095), (R_ + .0018, .0080), (R_ + .0018, .0025), (R_, .0004), (R_ - .0035, .0004), (R_ - .0045, .005), (0, .005)], label or mat, n, 40, wob if dent else None)
        k.lathe([(0, h - .0018), (R_ * .30, h - .0018), (R_ * .64, h - .0022), (R_ * .68, h - .0038), (R_ * .84, h - .0040), (R_ * .865, h - .0005), (R_ * .89, h - .0005), (R_ * .905, h - .0046), (R_ * .925, h - .0046), (R_ * .945, h + .0006), (R_ * .975, h + .0022), (R_ + .0010, h + .0012), (R_ + .0022, h - .0012), (R_ + .0018, h - .0044), (R_ - .0004, h - .0060)], lid, n, 35)
        k.box((0, h * .50, -R_ - .0002), (.007, h * .90, .0014), mat, .0005, 1)
        if ears:
            [(k.rod((s * (R_ - .001), h * .80, 0), (s * (R_ + .0035), h * .80, 0), .0105, mat, 14, .0012), k.rod((s * (R_ + .003), h * .80, 0), (s * (R_ + .0065), h * .80, 0), .0030, 'wire', 8)) for s in (-1, 1)]
            if handle: a = np.linspace(-np.pi / 2, np.pi / 2, 17); k.tube([V((R_ + .0052) * np.sin(b), h * .80 - .055 * np.cos(b) ** .8, (R_ + .005) * np.cos(b) ** .9) for b in a], .0015, 'wire', 5)
    M['wire'] = iron((.20, .195, .185), .45); M['nail'] = iron((.150, .130, .110), .75); M['can'] = soaked(tin((.40, .40, .395), .45), 0, .6)
    def barn(d, W, H):
        d.rectangle((0, 0, W, H), fill=(216, 204, 170)); d.rectangle((0, 0, W, H * .09), fill=(118, 26, 20)); d.rectangle((0, H * .91, W, H), fill=(118, 26, 20))
        for o in (0, .5):
            c = W * (.25 + o); q = lambda *a: [(c + x * H, y * H) for x, y in a]; d.ellipse((c - H * .44, H * .16, c + H * .44, H * .58), fill=(226, 176, 74)); d.polygon(q((-.44, .58), (.44, .58), (.44, .48), (.1, .43), (-.44, .50)), fill=(112, 122, 66)); d.polygon(q((-.17, .55), (-.17, .34), (-.11, .24), (0, .18), (.11, .24), (.17, .34), (.17, .55)), fill=(138, 32, 24)); d.line(q((-.17, .34), (-.11, .24), (0, .18), (.11, .24), (.17, .34)), fill=(236, 226, 200), width=int(H * .016)); d.rectangle(q((-.06, .38), (.06, .55)), fill=(236, 226, 200)); d.line(q((-.055, .385), (.055, .545)), fill=(138, 32, 24), width=int(H * .012)); d.line(q((.055, .385), (-.055, .545)), fill=(138, 32, 24), width=int(H * .012))
            block(d, (c, H * .67), 'BARN RED', H * .092, (118, 26, 20), 1.25); d.text((c, H * .77), 'exterior oil paint', fill=(52, 42, 34), font=font(H * .078), anchor='mm'); block(d, (c, H * .855), 'ONE GALLON', H * .042, (52, 42, 34), .9)
    def runs(d, W, H):
        r = np.random.RandomState(5); red = (112, 20, 15); d.rectangle((0, 0, W, H * .035), fill=(*red, 255))
        for x in np.r_[r.rand(9) * .34 + .10, r.rand(4)]: w = W * r.uniform(.006, .020); y = H * r.uniform(.10, .75) * (1 if .12 < x < .42 else .4); d.rectangle((x * W - w / 2, 0, x * W + w / 2, y), fill=(*red, 255)); d.ellipse((x * W - w * .8, y - w * 1.2, x * W + w * .8, y + w * 1.0), fill=(*red, 255)); d.polygon([(x * W - w * 2.2, 0), (x * W + w * 2.2, 0), (x * W + w * .5, H * .06), (x * W - w * .5, H * .06)], fill=(*red, 255))
    def lidm(g): C, r, z = M['can'][0](g); p = _o(g); a = np.hypot(*(g.q[:, [0, 1]].T)); w = step(.50, .58, fbm(p * 21, 4) + .5 * np.exp(-((a - .0745) / .0055) ** 2)); return mix(C, V(.30, .030, .022) * (.7 + .5 * fbm(p * 60, 2))[:, None], w), r * (1 - w) + .42 * w, z * (1 - w)
    M['lid'] = (lidm, lambda g: M['can'][1](g) + .0006 * step(.50, .58, fbm(_o(g) * 21, 4)))
    with k.node('tin'), k.at(at('tin') @ T(0, -.09, 0) @ R('x', .16)), k.fine(1.35): r_ = .0800; lab = k.on('can', P_(art(1000, 330, barn), tau * r_ * .985, .165, T(0, .096, 0), r=r_, rough=.62, age=.42, metal=0.), P_(art(700, 240, runs), tau * r_, .172, T(0, .102, 0), r=r_, rough=.35, age=.12, tall=.0005, metal=0.)); paintcan(k, r_, .190, 'can', 'lid', lab)
    # ---- a box of Christmas, open
    M['box'] = soaked(carton(y=0.), 0, .35); M['flute'] = flute(); M['news'] = textile((.42, .405, .355), 9., 1.3)
    for n_, c_ in (('bau0', (.36, .028, .024)), ('bau1', (.42, .29, .070)), ('bau2', (.055, .16, .075))): M[n_] = flat(c_, .14, .35, .6)
    def xmas(d, W, H): f = font(H * .95, 'hand'); [d.text((W / 2 + o, H * .50 + o), 'XMAS', fill=(26, 24, 30, 255), font=f, anchor='mm', stroke_width=int(H * .022), stroke_fill=(26, 24, 30, 235)) for o in (0,)]
    def up_(d, W, H): c = (92, 40, 26, 235); [(d.polygon([(W * x, H * .30), (W * (x - .12), H * .52), (W * (x + .12), H * .52)], fill=c), d.rectangle((W * (x - .05), H * .50, W * (x + .05), H * .74), fill=c)) for x in (.28, .72)]; block(d, (W / 2, H * .12), 'THIS SIDE UP', H * .13, c, 1.0); d.rectangle((W * .06, H * .82, W * .94, H * .88), fill=c)
    tp = lambda d, W, H: (d.rectangle((0, 0, W, H * .97), fill=(150, 116, 62, 205)), [d.line((0, H * q, W, H * q), fill=(120, 88, 44, 160), width=3) for q in (.2, .55, .8)])
    with k.node('carton'), k.at(at('carton') @ T(0, -.02, 0) @ R('x', .06)), k.fine(.85):
        w, h, d = .21, .12, .15; y0, y1 = .04 - h, .04 + h; bend = lambda u, v, s: .0055 * np.sin(u * 5 + s) * np.sin(v * np.pi); th = .0042
        for s, a, n_ in ((1, 0, 6), (-1, np.pi, 6), (2, np.pi / 2, 5), (-2, -np.pi / 2, 5)):
            hw, off = (w, d) if abs(s) == 1 else (d, w)
            with k.at(R('y', a)):
                base = 'box' if abs(s) > 1 else k.on('box', P_(art(420, 180, xmas), .33, .140, T(0, .045, off), rough=.6, age=.25), P_(art(120, 120, tp), .046, .060, T(.01, y1 - .030, off), rough=.25, age=.2)); base = base if s != 2 else k.on('box', P_(art(240, 200, up_), .13, .11, T(0, .055, off), rough=.8, age=.35))
                sheet(k, [[V(x, lerp(y0, y1, v), off - th / 2 + bend(x * 6, v, s) * (1 - abs(x) / hw) ** .3 * 1.3) for v in (0, .33, .66, 1.)] for x in np.linspace(-hw + (0 if abs(s) == 1 else th), hw - (0 if abs(s) == 1 else th), n_)], th, base, 'flute', 'box', grain=1, less=.45, sides=(1, 1, 0, 1))
        k.box((0, y0 + .003, 0), (2 * w - .008, .005, 2 * d - .008), 'box', .001, 0)
        def flap(m_, half, P, base='box'):
            with k.at(m_): sheet(k, [[V(x * (1 - .03 * i), y + .004 * np.sin(x * 14 + i), z) for i, (z, y) in enumerate(P)][::-1] for x in np.linspace(-half, half, 6)], th, base, 'flute', 'box', less=.8, grain=2)
        flap(T(0, y1, d), w, ((-.001, .000), (.018, .022), (.052, .052), (.090, .072))); flap(T(0, y1, -d) @ R('y', np.pi), w, ((-.001, .000), (.026, .010), (.060, .003), (.086, -.028))); flap(T(w, y1, 0) @ R('y', np.pi / 2), d - .004, ((-.001, 0), (-.028, .030), (-.066, .052), (-.110, .060))); flap(T(-w, y1, 0) @ R('y', -np.pi / 2), d - .004, ((-.001, 0), (-.030, .013), (-.080, .004), (-.125, -.016)))
        k.grid([[V(lerp(-.203, .203, i / 15), .060 + .050 * folds(V(i * .21, j * .23, 3.3)[None])[0] * (.55 + .45 * np.sin(np.pi * i / 15)), lerp(-.143, .143, j / 11)) for j in range(12)][::-1] for i in range(16)], 'news', 40)
        for i, (x, y, z, r_, m_) in enumerate(((.045, .118, .050, .036, 'bau0'), (-.055, .116, -.015, .034, 'bau1'), (.085, .112, -.045, .034, 'bau2'), (-.030, .110, .085, .030, 'bau2'), (.020, .112, -.070, .032, 'bau0'), (.115, .108, .070, .030, 'bau1'), (-.120, .108, .040, .031, 'bau0'))):
            with k.at(T(x, y, z) @ R('x', .7 + i) @ R('z', i * 1.3)): k.add(*ball(r_, 14, 9), m_, 80); k.lathe([(0, r_ + .008), (.0055, r_ + .008), (.0065, r_ + .006), (.0072, r_ - .001)], 'wire', 9); k.tube([V(.0035 * np.cos(a), r_ + .010 + .0035 * np.sin(a), 0) for a in np.arange(7) / 7 * tau], .0007, 'wire', 4, closed=True)
        way = curve([V(-.17, .115, .10), V(-.11, .140, .06), V(-.09, .150, .115), V(-.02, .145, .13), V(.03, .165, .145), V(.06, .175, .165), V(.09, .125, .172), V(.10, .06, .166)], 4); k.tube(way, .0020, 'cord', 4); M['cord'] = plastic((.040, .110, .055), .5, .3)
        for i, j in enumerate(range(2, len(way) - 1, 4)): p = way[j]; f = V(np.sin(i * 2.4), .55, abs(np.cos(i * 2.4))); f /= np.linalg.norm(f); turned(k, p, p + f * .026, ((0, .0034), (.30, .0040), (.34, .0046), (.60, .0042), (.88, .0018), (1, .0004)), ('bau0', 'bau1', 'bau2')[i % 3], 7)
    # ---- a picture off the wall: the frame has taken knocks, the glass is cracked, the damp is in under it
    M['gilt'] = coated((.300, .215, .085), timber((.330, .250, .165), (.18, .12, .07), ring=.004, knots=0), .62, (.180, .060, .035), .42); M['frame'] = scored(coated((.105, .055, .028), timber((.330, .235, .145), (.17, .11, .06), ring=.004, knots=0), .50, None, .36), .5, .4)
    def glass(d, W, H):
        r = np.random.RandomState(12); c = (W * .70, H * .30)
        for a in np.arange(9) / 9 * tau + r.rand(9) * .5:
            q = [c]; x, y = c; b = a
            for _ in range(14): b += r.normal(0, .13); x += np.cos(b) * W * .07; y += np.sin(b) * W * .07; q.append((x, y))
            d.line(q, fill=(236, 240, 236, 235), width=max(int(W * .0045), 1)); d.line([(x + 3, y + 3) for x, y in q], fill=(30, 34, 34, 150), width=2)
        for s in (.07, .13): d.line([(c[0] + np.cos(a) * W * s * r.uniform(.8, 1.2), c[1] + np.sin(a) * W * s * r.uniform(.8, 1.2)) for a in np.arange(11) / 10 * tau], fill=(236, 240, 236, 190), width=2)
        d.ellipse((c[0] - 7, c[1] - 7, c[0] + 7, c[1] + 7), fill=(240, 240, 236, 255)); y, x = np.mgrid[0:H, 0:W]; im = np.asarray(d._image); e = fbm(np.stack([x / W * 3, y / H * 3, 0 * x + 2.], -1).reshape(-1, 3), 4).reshape(H, W); f = 1 - y / H * 1.15 + .35 * (e - .45); t = clamp((.20 - f) * 9, 0, 1); rim_ = np.exp(-((f - .20) / .012) ** 2); return Image.alpha_composite(Image.fromarray(np.stack([0 * t + 92, 0 * t + 70, 0 * t + 44, np.maximum(t * 120, rim_ * 190)], -1).astype(np.uint8), 'RGBA'), Image.fromarray(im, 'RGBA'))
    M['card'] = flat((.40, .37, .30), .10, 0, .7, 0, .00004); M['back'] = soaked(carton((.235, .180, .120), .8), 0, .3)
    with k.node('picture'), k.at(at('picture') @ R('x', -np.pi / 2)):
        with k.fine(1.7): k.box((0, 0, .0075), (.262, .322, .003), k.on('card', P_(snapshot(), .206, .266, T(0, 0, .009), age=.12, rough=.12), P_(art(400, 500, glass), .256, .316, T(0, 0, .009), age=0, rough=.25, tall=.0002)), .0003, 1)
        k.box((0, 0, .003), (.256, .316, .004), 'back', .0005, 1); path = [(-.13, -.16), (-.13, .16), (.13, .16), (.13, -.16)]
        k.trim(path, [(.004, .000), (.004, .0095), (-.001, .0145), (-.0045, .0135), (-.0070, .0170), (-.0140, .0200), (-.0200, .0185), (-.0235, .0130), (-.0260, .0110), (-.0260, .000)][::1], 'frame', True, 35); k.trim(path, [(-.0235, .007), (-.0235, .0130), (-.0262, .0142), (-.0295, .0122), (-.0300, .007)], 'gilt', True, 35)
        k.tube([V(-.10, .085, -.0008), V(0, .115, -.0014), V(.10, .085, -.0008)], .0009, 'wire', 4); [k.bolt((s * .118, .085, .0005), (0, 0, -1), .0045, 'wire') for s in (-1, 1)]
    # ---- a kitchen chair somebody painted twice
    seat = lambda w: 1.0 * np.exp(-((w[:, 0] - k.pivot['chair'][0]) / .13) ** 2 - ((w[:, 2] + .0) / .12) ** 2) * (np.abs(w[:, 1] - .005) < .03)
    M['chair'] = soaked(coated((.175, .255, .215), timber((.300, .195, .110), (.140, .080, .042), ring=.0045, knots=1, wear=.7), .60, (.46, .42, .32), .42, bald=seat), 0, .6)
    with k.node('chair'), k.at(at('chair') @ T(0, -.45, 0)):
        leg = ((0, .0100), (.012, .0128), (.03, .0132), (.10, .0150), (.22, .0188), (.34, .0168), (.385, .0140), (.392, .0186), (.415, .0200), (.438, .0186), (.445, .0142), (.47, .0150), (.62, .0212), (.78, .0205), (.86, .0165), (.868, .0195), (.89, .0205), (.91, .0190), (.918, .0155), (1, .0145))
        with k.many([S(1), S(-1, 1, 1)]):
            turned(k, (.182, .002, .182), (.168, .440, .165), leg, 'chair', 12); post = curve([V(.190, .002, -.232), V(.182, .22, -.196), V(.178, .44, -.175), V(.175, .68, -.196), V(.168, .900, -.236)], 4); k.tube(post, [float(np.interp(p[1], (0, .03, .20, .24, .40, .46, .60, .80, .90), (.0105, .0135, .0185, .0170, .0190, .0185, .0170, .0160, .0140))) for p in post], 'chair', 11)
            f = post[-1] - post[-2]; turned(k, post[-1] - f * .05, post[-1] + f / np.linalg.norm(f) * .046, ((0, .0138), (.05, .0170), (.16, .0174), (.22, .0120), (.34, .0104), (.42, .0142), (.66, .0168), (.86, .0120), (1, .003)), 'chair', 11)
            turned(k, (.176, .150, .176), (.186, .150, -.205), ((0, .0078), (.25, .0098), (.5, .0118), (.75, .0098), (1, .0078)), 'chair', 9); turned(k, (.173, .255, .172), (.181, .255, -.190), ((0, .0078), (.25, .0096), (.5, .0112), (.75, .0096), (1, .0078)), 'chair', 9)
        for y in (.195, .300): turned(k, (-.176, y, .175), (.176, y, .175), ((0, .0080), (.10, .0095), (.28, .0100), (.31, .0135), (.35, .0105), (.42, .0130), (.50, .0165), (.58, .0130), (.65, .0105), (.69, .0135), (.72, .0100), (.90, .0095), (1, .0080)), 'chair', 9)
        turned(k, (-.180, .200, -.200), (.180, .200, -.200), ((0, .0080), (.5, .0112), (1, .0080)), 'chair', 9)
        rr = lambda o: rrect(.420 - 2 * o, .395 - 2 * o, .060 - o * .5, 5); S0 = [[V(x, y_, z - .004) for x, z in rr(o)][::-1] for y_, o in ((.434, .016), (.438, .004), (.446, .0), (.455, .0), (.4605, .004), (.4615, .012))]; k.loft(S0, 'chair', (True, False), 40, grain=2); ed = rr(.012)[::-1]; k.grid([[V(x * t, .4615 - .0125 * (1 - t ** 3) * (1 + .3 * np.exp(-(x * t / .02) ** 2) * (z > 0) * -1.5), z * t - .004) for x, z in ed] for t in (1, .86, .66, .42, .2, 1e-3)], 'chair', 70, True, True, 2)
        for y_, z, hh, cr in ((.870, -.228, .070, .014), (.752, -.209, .052, .006), (.640, -.193, .050, .005)):
            sheet(k, [[V(x, y_ + (v - .5) * hh + (cr * (1 - (x / .17) ** 2) if v > .5 else -.004 * (1 - (x / .17) ** 2)), z - .026 * (1 - (x / .17) ** 2) - .012 * (v - .5)) for v in (0, .5, 1)][::1] for x in np.linspace(-.171, .171, 9)], .0115, 'chair', None, None, 60, grain=0)
    # ---- a sheet of iron off a shed
    hl = [(a, b) for a in (-.66, -.02, .60) for b in np.arange(-.405, .41, .180)]; M['iron_'] = soaked(zinc((.40, .415, .42), rust=.34, holes=hl), 0, .5, .25); M['under'] = soaked(zinc((.255, .26, .26), .8, holes=hl), 0, .6, .25)
    with k.node('sheet'), k.at(at('sheet')):
        P = []
        for i in range(17):
            u = i / 16; row = []
            for j in range(41):
                v = j / 40; z = (v - .5) * .90; x = (u - .5) * 1.5; tr = .055 * noise(V(v * 7, .3, 2.)[None])[0] + .05 * max(0, .16 - v) * 6 * noise(V(v * 31, 5., 1.)[None])[0]; x = x - (tr if i == 16 else 0) + (.030 * noise(V(v * 9, 2., 6.)[None])[0] if i == 0 else 0)
                y = .118 * np.sin(u * 14 * .35) + .030 * np.sin(u * 14 * 1.3 + v * 4) - .0 + .0095 * np.cos(z / .090 * tau) * (1 - .75 * np.exp(-((u - .42 - .3 * (v - .5)) / .035) ** 2)); c = max(0, (u - .82) / .18) * max(0, (.30 - v) / .30); y += .17 * c ** 1.3; x -= .07 * c; row.append(V(x, y, z))
            P.append(row[::-1])
        with k.fine(.62): sheet(k, P, .0014, 'iron_', None, 'under', 80, less=.65, grain=0)
    # ---- half a tree
    M['bark'] = soaked(bark((.165, .135, .105), 1.5), 0, .3); M['twig'] = bark((.150, .110, .080), .55, .1); M['heart'] = timber((.560, .430, .265), (.360, .245, .135), ring=.0065, crack=1., knots=0, gloss=.92, wear=0); M['leaves'] = leaves(); M['leaves2'] = leaves((.135, .150, .050), .75)
    with k.node('limb'), k.at(at('limb')), k.fine(.62):
        def branch(a, b, r0, r1, mat, bow, n, m_, seed, caps=(False, True), knob=.12):
            a, b = V(*a), V(*b); L = np.linalg.norm(b - a); r = np.random.RandomState(seed); s = r.rand(3) * 9; M_ = look(a, b - a); path = [V(bow * L * np.sin(np.pi * t) + .3 * bow * L * np.sin(t * 7 + seed), .5 * bow * L * np.sin(t * 5 + seed) * t, t * L) for t in np.linspace(0, 1, m_)]
            with k.at(M_): k.loft([[p + (r0 + (r1 - r0) * t ** .85) * (1 + knob * 2 * (noise(V(np.cos(q) * 1.6 + s[0], np.sin(q) * 1.6 + s[1], t * L * 7 + s[2])[None])[0] - .5)) * V(np.cos(q), np.sin(q), 0) for q in np.arange(n) / n * tau] for t, p in zip(np.linspace(0, 1, m_), path)], mat, caps, 70, grain=2)
            return [put(M_, p) for p in path]
        J = [V(-1.24, .0, 0), V(-.55, .055, .04), V(.30, .0, -.05), V(1.02, .13, .04)]; r = [.084, .062, .043, .024]; rr = np.random.RandomState(3); trunk = curve(J, 5); R_ = np.interp(np.arange(16), (0, 5, 10, 15), r); n = 13; ring = []
        for i, p in enumerate(trunk): f = trunk[min(i + 1, 15)] - trunk[max(i - 1, 0)]; m_ = look(p, f); ring.append([put(m_, R_[i] * (1 + .30 * (noise(V(np.cos(q) * 1.7, np.sin(q) * 1.7, i * .55)[None])[0] - .5) + (.22 * np.exp(-((i - 5.2) / .7) ** 2) if 1 < q < 3 else 0)) * V(np.cos(q), np.sin(q), 0) + V(0, 0, (-.075 * noise(V(np.cos(q) * 3, np.sin(q) * 3, 7.)[None])[0] if i == 0 else 0))) for q in np.arange(n) / n * tau])
        k.loft(ring, 'bark', (False, True), 70, grain=0); c0 = trunk[0]; e_ = V(-1, .02, 0); k.loft([ring[0], [q + e_ * .003 + (c0 - q) * .16 for q in ring[0]], [c0 + (q - c0) * .55 + e_ * (.060 * noise((q * 40)[None])[0]) for q in ring[0]], [c0 + (q - c0) * .10 + e_ * .02 for q in ring[0]]][::1], 'heart', (False, True), 30, grain=0)
        slivers(k, [(c0 + V(.05, np.cos(a) * .050, np.sin(a) * .050), c0 + V(-.045 - .035 * rr.rand(), np.cos(a) * .062, np.sin(a) * .062), .021) for a in np.arange(9) / 9 * tau + rr.rand(9) * .4], 'heart', 2)
        ends = []
        for i in range(9):
            t = .24 + i * .083; p0 = trunk[int(t * 15)]; a = i * 2.4 + .4; d_ = V(.44, np.cos(a) * .57, np.sin(a) * (.78 if np.sin(a) > 0 else .34)) * (1.05 - .25 * rr.rand()) * (1.0 if i % 3 else .8); rad = float(np.interp(t * 15, np.arange(16), R_)); q = branch(p0 - d_ * .02, p0 + d_ * .86, rad * .46, .0085, 'bark' if i < 4 else 'twig', .055 * (-1) ** i, 7, 6, i + 5, knob=.16)
            for j, (u, s_) in enumerate(((2, 1), (3, -1), (4, 1), (5, -1))): b = q[u]; w = d_ / np.linalg.norm(d_); sd = np.cross(w, V(.3, 1, .2) if j % 2 else V(1, .1, -.4)); sd /= np.linalg.norm(sd); e = b + (w * .75 + sd * s_ * .8) * (.17 + .07 * rr.rand()); branch(b, e, .0060, .0022, 'twig', .07, 4, 4, i * 7 + j, knob=.05); ends.append((b, e))
        [branch(trunk[int(t)], trunk[int(t)] + V(*d_) * .10, .020, .015, 'bark', .02, 8, 3, 40 + i) for i, (t, d_) in enumerate(((3, (.4, .9, .5)), (8, (.3, -.8, .7))))]
        [k.loft([[p + V(*f) * o + .014 * s_ * (np.cos(q) * V(0, 0, 1) + np.sin(q) * np.cross(V(0, 0, 1), V(*f))) for q in np.arange(8) / 8 * tau] for o, s_ in ((0, 1.), (.004, .5), (.010, .1))], 'heart', (False, True), 30) for p, f in ((trunk[3] + V(.4, .9, .5) * .10, (.36, .81, .45)), (trunk[8] + V(.3, -.8, .7) * .10, (.27, -.72, .63)))]
        spots = []
        for b, e in ends:
            w = e - b; w /= np.linalg.norm(w)
            for j in range(5): u = (.40, .60, .80, .98, 1.02)[j]; a = rr.rand() * tau; x = np.cross(w, V(.31, .9, .2)); x /= np.linalg.norm(x); y = np.cross(w, x); f = w * (.55 if j < 4 else 1.6) + (np.cos(a) * x + np.sin(a) * y); f = f / np.linalg.norm(f) + V(0, -.25, 0); spots.append((look(b + (e - b) * min(u, 1), f, V(rr.randn() * .4, 1, rr.randn() * .4)) @ S(rr.uniform(.75, 1.25)), rr.rand()))
        for m_, lot in (('leaves', [q for q, u in spots if u < .60]), ('leaves2', [q for q, u in spots if u >= .60])):
            with k.many(lot), k.fine(1.5): leaf(k, (0, 0, 0), (0, 0, 1), (0, 1, 0), .155, m_, .30, 1.)
    # ---- a letter
    def letter(d, W, H):
        d.rectangle((0, 0, W, H), fill=(196, 189, 166)); ink = (44, 42, 46); block(d, (W * .10, H * .075), 'HEARTLAND MUTUAL', H * .026, (120, 34, 28), 1.1, anchor='l'); d.line((W * .10, H * .105, W * .90, H * .105), fill=(120, 34, 28), width=5); f = font(H * .0215, 'type')
        L = ('Dear Mr. and Mrs. Mercer,', '', 'We have looked into your claim and into', 'your basement. As stated on page 14 of', 'your policy, your home is insured against', 'fire, hail, lightning, falling aircraft', 'and wind.', '', 'It is not insured against water.', '', 'We are sorry for the inconvenience and', 'wish you a dry summer.', '', 'Yours truly,'); [d.text((W * .11, H * (.17 + .040 * i)), t, fill=ink, font=f) for i, t in enumerate(L)]; d.text((W * .14, H * .74), 'R. Dunn', fill=(30, 40, 110), font=font(H * .070, 'hand')); d.text((W * .11, H * .83), 'Claims, third floor', fill=ink, font=f); t_ = Image.new('RGBA', (int(W * .55), int(H * .10)), (0, 0, 0, 0)); u = ImageDraw.Draw(t_); u.rectangle((6, 6, t_.width - 7, t_.height - 7), outline=(150, 28, 24, 210), width=8); block(u, (t_.width / 2, t_.height / 2), 'NOT COVERED', t_.height * .46, (150, 28, 24, 210), 1.15); d._image.alpha_composite(turn(t_, 14), (int(W * .40), int(H * .74)))
    M['paper'] = textile((.385, .370, .320), 9., .55, .9, .5)
    with k.node('page'), k.at(at('page')), k.fine(2.):
        P = [[V((i / 9 - .5) * .21, .010 * np.sin(i * .62) + .009 * np.sin(j * .66) + .006 * np.sin(i * .9 + j * .8) + .012 * max(0, i + j - 14) * .5, (j / 10 - .5) * .29) for i in range(10)][::1] for j in range(11)]; fr = k.on('paper', P_(art(640, 883, letter), .21, .29, R('x', -np.pi / 2), rough=.9, age=.12, deep=.06)); k.grid(P, fr, 70, grain=2); k.grid([[q - V(0, .0006, 0) for q in r_] for r_ in P], 'paper', 70, flip=True, grain=2)
    k.bake('storm_adrift', 2048, None, 36, .008, loose=tuple(names), keep=('page',), eyes=[(0, 1, 0)])

# ---------------------------------------------------------------- what is left standing round the hole afterwards
def rim():
    k = Kit(); rs = np.random.RandomState(15); y0 = H - .02
    def side(a, b, n, tall):
        """Along the top of one wall: the sill, stumps of studs with plaster still on some of them, splinters."""
        a, b, n = V(a[0], 0, a[1]), V(b[0], 0, b[1]), V(*n); d = b - a; L = np.linalg.norm(d); u = d / L; m = np.eye(4); m[:3, 0], m[:3, 1], m[:3, 2], m[:3, 3] = u, V(0, 1, 0), np.cross(u, V(0, 1, 0)), a + V(0, y0, 0) - n * .09; s_ = 1 if m[:3, 2] @ n > 0 else -1
        with k.at(m):
            k.box((L / 2, .03, 0), (L + .2, .06, .20), 'old', .006, 0); k.box((L / 2, .09, -.02 * s_), (L + .1, .045, .10), 'stud', .004, 0); hh = 0
            for i in range(int(L / .40) + 1):
                x = i * .40 + .03; hh = tall(x / L) * rs.uniform(.55, 1.15)
                if hh > .10: k.loft([[V(x + sx * .019, y, sz * .045 - .02 * s_) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))][::-1] for y in (.11, .11 + hh * .7)] + [[V(x + sx * .019 * (.7 if j else 1), .11 + hh * (.80 + .12 * j + .16 * rs.rand()), sz * .045 * (.8 if j else 1) - .02 * s_) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))][::-1] for j in (0,)], 'stud', (True, True), 40, grain=1)
            P = []; n_ = max(int(L / .042), 8); hh = .5                                                                 # plaster inside, siding outside, both torn off along the top
            for sd, mat, z in ((1, 'plaster', .030 * s_), (-1, 'siding', -.072 * s_)):
                t = []
                for i in range(n_ + 1):
                    if rs.rand() < .34: hh = rs.uniform(.38, 1.0)                                        # it breaks in steps and points, not in hills
                    t.append(max(0., tall(i / n_) * (.25 + .75 * noise(np.array([[i * .17 + sd * 7 + a[0], a[2], .3]]))[0]) * hh * rs.uniform(.86, 1.06) - .06))
                if sd == 1:                                                                               # the laths it was put on, sticking out over it
                    for j in range(26):
                        y = .15 + j * .052; run = [i for i in range(n_ + 1) if t[i] > y - .13 and t[i] < y + .03]
                        for i in run[::7]: k.box((L * i / n_ + rs.uniform(-.05, .05), y, -.004 * s_), (rs.uniform(.12, .42), .032, .007), 'stud', .001, 1)
                k.loft([[V(L * i / n_, .11 + 0, z - .006), V(L * i / n_, .112 + max(t[i], .004), z - .006), V(L * i / n_, .112 + max(t[i], .004), z + .006), V(L * i / n_, .11, z + .006)][::-1] for i in range(n_ + 1)], mat, (True, True), 40, grain=0)
    hump = lambda *q: lambda t: sum(h_ * np.exp(-((t - c) / w) ** 2) for c, w, h_ in q)
    side((L_, FAR), (R_, FAR), (0, 0, 1), hump((.05, .16, 1.5), (.95, .12, 1.0), (.62, .10, .35))); side((L_, FAR), (L_, NEAR), (1, 0, 0), hump((.0, .14, 1.5), (.45, .10, .5), (.85, .12, .9))); side((R_, FAR), (R_, NEAR), (-1, 0, 0), hump((.02, .10, 1.0), (.50, .14, .75), (.92, .08, .5))); side((L_, NEAR), (R_, NEAR), (0, 0, -1), hump((.1, .10, .9), (.7, .16, .8)))
    with k.at(T(L_ - .55, H - .1, FAR + .85)):                                                          # the chimney is what always stays
        B = [];
        for j in range(34):
            y = j * .075; top = y > 2.0
            for i in range(3):
                for zz in range(2):
                    if top and rs.rand() < (y - 2.0) / .55 + .15: continue
                    k.box((-.22 + i * .215 + (.05 if j % 2 else -.05), y + .035, -.12 + zz * .235), (.205, .066, .225), 'brick', .005, 0)
        k.box((0, 1.0, 0), (.62, 2.0, .44), 'mortar', .003, 1)
    for x, z, a, b in ((-1.55, FAR + .02, .30, -.5), (1.2, FAR + .02, -.2, -.62), (L_ + .02, -.4, .5, -.4), (R_ - .02, .6, -.3, -.5)): k.tube(curve([V(x, H + .15, z), V(x + a * .3, H + .22, z + .10), V(x + a * .5, H - .1, z + .16), V(x + a * .6, H + b, z + .14)], 5), .0075, 'cable', 6)
    k.pivot['door'] = V(20, 0, 0)
    mats = dict(old=old(), stud=wood((.470, .350, .200), (.330, .215, .110), wear=.2, gloss=.75, crack=.3), plaster=flat((.40, .365, .285), .9, 0, .8, .35, .003), siding=paint((.50, .53, .50), .3, (.30, .24, .16), .1, .7, .3, .9, 0), brick=stone((.33, .145, .10), .05), mortar=stone((.36, .35, .32), 0), cable=flat((.42, .41, .37), .6))
    k.bake('storm_rim', 1024, mats, 32, .02, walls=shell('cellar'), eyes=[(x, y, z) for x in (-.5, 0, .5) for y in (1.4, 1.8) for z in (-.3, .3)], away=.3)

# ---------------------------------------------------------------- how much of the room each place on the walls can see
def shade():
    from PIL import Image; from embreex import rtcore_scene; from embreex.mesh_construction import TriangleMesh; f32 = lambda a: np.ascontiguousarray(a, np.float32); W = walls(); n = 1024; pad = .07; order = sorted(range(len(W)), key=lambda i: -W[i][7]); at = {}; span = 14.
    while True:
        x = y = pad; row = 0; ok = True
        for i in order:
            w, h = W[i][6], W[i][7]
            if x + w + pad > span: x = pad; y += row + pad; row = 0
            if y + h + pad > span or w + 2 * pad > span: ok = False; break
            at[i] = (x, y); x += w + pad; row = max(row, h)
        if ok: break
        span *= 1.03
    im = np.ones((n, n)); got = np.zeros((n, n), bool); u_ = (np.arange(n) + .5) / n * span; U, W_ = np.meshgrid(u_, u_); g = np.random.RandomState(4)
    loose = ('note', 'peg', 'door', 'bulb', 'lid', 'nail', *[f'jar{i}' for i in range(8)])
    occ = dict(cellar=[load_tris('storm_cellar', skip=loose), shell('cellar'), load_tris('storm_floor')], shaft=[shell('shaft'), load_tris('storm_cellar', skip=loose)], den=[load_tris('storm_den', skip=('fan', 'second', 'needle')), shell('den')])
    for part, tr in occ.items():
        sc = rtcore_scene.EmbreeScene(); TriangleMesh(sc, np.concatenate(tr).astype(np.float32))
        for i, (pt, tex, rep, o, du, dv, w, h, nn) in enumerate(W):
            if pt != part: continue
            a, b = at[i]; m = (U > a - .05) & (U < a + w + .05) & (W_ > b - .05) & (W_ < b + h + .05); p, q = clamp(U[m] - a, .004, w - .004), clamp(W_[m] - b, .004, h - .004); P = V(*o) + p[:, None] * V(*du) + q[:, None] * V(*dv); O = P + V(*nn) * .003; ao = np.zeros(len(P))
            for _ in range(96): d = g.normal(size=P.shape); d /= np.linalg.norm(d, axis=1)[:, None]; d = d + V(*nn); d /= np.maximum(np.linalg.norm(d, axis=1), 1e-6)[:, None]; t = np.minimum(np.asarray(sc.run(f32(O), f32(d), dists=np.full(len(P), 1.1, np.float32), query='DISTANCE')), 1.1) / 1.1; ao += t ** .6 / 96
            im[m] = clamp(ao / .97, 0, 1) ** 1.5; got |= m
    k_ = gaussian_filter(got.astype(float), 1.0); im = np.where(got, gaussian_filter(np.where(got, im, 0), 1.0) / np.maximum(k_, 1e-6), 1); Image.fromarray(np.round(im * 255).astype(np.uint8)).save(os.path.join(OUT, 'storm_shade.png'), optimize=True)
    os.makedirs(os.path.join(HERE, '..', 'episodes', 'it_never_rains'), exist_ok=True); json.dump(dict(span=span, walls=[[w[0], w[1], w[2], *[list(map(float, q)) for q in w[3:6]], w[6], w[7], list(map(float, w[8])), *at[i]] for i, w in enumerate(W)]), open(os.path.join(HERE, '..', 'episodes', 'it_never_rains', 'rooms.json'), 'w')); print('shade', span, im[got].min(), im[got].mean())

if __name__ == '__main__':
    for k_ in sys.argv[1:] or ['cellar', 'floor', 'den', 'tele', 'wreck', 'yard', 'sofa', 'adrift', 'rim', 'shade']: globals()[k_]()
