#!/usr/bin/env python3
"""The basement in "Meet Your Match": python3 tools/build_dark_cellar.py [cellar fuse shade]
You stand at the origin and look along -z at the breaker box over the workbench. The wall it hangs on ends on your left: behind it the basement goes on. On your right the stairs go up along the same wall.
At their top is the inside of the basement door. The walls themselves are flat and listed in walls(): episodes/meet_your_match/cellar.gd builds them out of cellar.json, with the shade out of art/dark_dim.png."""
import json, os, sys
import numpy as np
from hard import *
from hard import OUT, _grime, _o
from build_motel_props import rrect, slab, panelled, hinge, bottle, canister, tin_open, crumple, load_tris, gloss, china
from build_clinic_props import quad
from build_dark_props import ball, bakelite
tau = 2 * np.pi; HERE = os.path.dirname(os.path.abspath(__file__))
H = 2.16; UP = 2.34; N = 11; RISE = UP / N; GO = .235; FOOT = 1.45; HEAD = FOOT + (N - 1) * GO                 # the stairs
LEFT, EDGE, FACE, BACK_OF, FAR, NEAR, RIGHT, DEEP, SHAFT, END, TOP = -3.0, -.27, -.62, -.85, -3.4, 2.3, 3.9, 1.4, (2.30, .34), 4.75, 4.7
BENCH = (-.24, 1.10, -.60, -.24, .92)
def walls():
    """[what it is made of, metres to one repeat, a corner, along, up, how long, how high, which way it looks]"""
    X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1); r = []; a = r.append; sx, sz = SHAFT
    B_ = ('brick', 1.35); P_ = ('paper', 1.2); W_ = ('boards', 1.1); F_ = ('flags', 2.)
    a([*B_, (EDGE, 0, FACE), X, Y, END - EDGE, H, (0, 0, 1)]); a([*B_, (EDGE, 0, BACK_OF), Z, Y, FACE - BACK_OF, H, (-1, 0, 0)]); a([*B_, (EDGE, 0, BACK_OF), X, Y, DEEP - EDGE, H, (0, 0, -1)])
    a([*B_, (LEFT, 0, FAR), Z, Y, NEAR - FAR, H, (1, 0, 0)]); a([*B_, (LEFT, 0, FAR), X, Y, DEEP - LEFT, H, (0, 0, 1)]); a([*B_, (DEEP, 0, FAR), Z, Y, BACK_OF - FAR, H, (-1, 0, 0)]); a([*B_, (LEFT, 0, NEAR), X, Y, RIGHT - LEFT, H, (0, 0, -1)]); a([*B_, (RIGHT, 0, FACE), Z, Y, NEAR - FACE, H, (-1, 0, 0)])
    a([*F_, (LEFT, 0, FACE), X, Z, RIGHT - LEFT, NEAR - FACE, (0, 1, 0)]); a([*F_, (LEFT, 0, FAR), X, Z, DEEP - LEFT, BACK_OF - FAR, (0, 1, 0)]); a([*F_, (LEFT, 0, BACK_OF), X, Z, EDGE - LEFT, FACE - BACK_OF, (0, 1, 0)])
    a([*W_, (LEFT, H, FACE), X, Z, sx - LEFT, NEAR - FACE, (0, -1, 0)]); a([*W_, (sx, H, sz), X, Z, RIGHT - sx, NEAR - sz, (0, -1, 0)]); a([*W_, (LEFT, H, FAR), X, Z, DEEP - LEFT, BACK_OF - FAR, (0, -1, 0)]); a([*W_, (LEFT, H, BACK_OF), X, Z, EDGE - LEFT, FACE - BACK_OF, (0, -1, 0)])
    a([*P_, (sx, H, FACE), X, Y, END - sx, TOP - H, (0, 0, 1)]); a([*P_, (sx, H, sz), X, Y, END - sx, TOP - H, (0, 0, -1)]); a([*P_, (sx, H + .02, FACE), Z, Y, sz - FACE, TOP - H - .02, (1, 0, 0)]); a([*P_, (END, UP, FACE), Z, Y, sz - FACE, TOP - UP, (-1, 0, 0)])
    a([*P_, (sx, TOP, FACE), X, Z, END - sx, sz - FACE, (0, -1, 0)]); a([*W_, (HEAD, UP, FACE), X, Z, END - HEAD, sz - FACE, (0, 1, 0)]); a([*W_, (HEAD, H, FACE), X, Z, END - HEAD, sz - FACE, (0, -1, 0)]); return r
def tris(r): _, _, o, u, v, w, h, _ = r; o, u, v = V(*o), V(*u) * w, V(*v) * h; return [(o, o + u, o + u + v), (o, o + u + v, o + v)]
def shell(): return np.array([t for r in walls() for t in tris(r)])

def old(tone=(.235, .165, .105), wear=.6): return wood(tone, tuple(np.array(tone) * .42), wear=wear, gloss=.8, crack=.5, fine=.8)
def coal():
    def c(g): p = _o(g); C = np.tile(V(.030, .029, .031), (len(p), 1)) * (.6 + 1.1 * fbm(p * 40, 3))[:, None]; return C, clamp(.30 + .6 * fbm(p * 60, 2), .1, 1), np.zeros(len(p))
    return c, lambda g: .004 * fbm(_o(g) * 60, 3)

def cellar():
    k = Kit(); rs = np.random.RandomState(12); z0, z1 = FACE + .10, SHAFT[1] - .04; zm, zw = (z0 + z1) / 2, z1 - z0
    # ---- the stairs: open at the back, worn in the middle
    for i in range(1, N): k.box((FOOT + (i - .5) * GO - .014, i * RISE - .017, zm), (GO + .036, .034, zw - .036), 'tread', .007, 2)
    k.box((HEAD + .03, UP - .10, zm), (.05, .20, zw), 'tread', .005, 2); k.box((HEAD + .02, UP - .012, zm), (.12, .030, zw), 'tread', .009, 2); a = np.arctan2(RISE, GO); L = np.hypot(UP, HEAD - FOOT + GO)
    for z in (z0 + .001, z1 - .001):
        with k.at(T((FOOT + HEAD - GO) / 2 + .10, UP / 2 - .045, z) @ R('z', a)): k.box((0, 0, 0), (L, .250, .034), 'old', .005, 0)
    up = lambda x: (x - FOOT) * RISE / GO; zr = z1 + .020
    k.box((FOOT + .02, .53, zr), (.075, 1.06, .075), 'old', .008, 1)
    with k.at(T(FOOT + .02, 1.06, zr)): k.box((0, .008, 0), (.095, .016, .095), 'old', .005, 0); k.add(*[q + (V(0, .050, 0) if i == 0 else 0) for i, q in enumerate(ball(.044, 14, 9))], 'old', 80)
    b_ = SHAFT[0] + .02; k.box((b_, H / 2 + .30, zr), (.070, H - .60, .070), 'old', .008, 1)
    for d, s in ((.92, .062), (.50, .040)): p0, p1 = V(FOOT + .02, up(FOOT) + d, zr), V(b_, up(b_) + d, zr); k.loft([[p0 + (p1 - p0) * t + V(0, .040 * np.cos(q), s * .5 * np.sin(q)) for q in np.arange(10) / 10 * tau] for t in np.linspace(0, 1, 5)], 'rail', (True, True), 50, grain=0)
    for x in (1.85, 2.10): k.box((x, up(x) + .46, zr), (.030, .90, .030), 'old', .004, 1)
    p0, p1 = V(SHAFT[0] + .05, up(SHAFT[0] + .05) + .95, FACE + .070), V(HEAD + .35, UP + .95, FACE + .070); mid = V(HEAD + .02, UP + .95, FACE + .070); k.tube(curve([p0, p0 + (mid - p0) * .5, mid, p1], 6), .021, 'rail', 10)
    for x in (2.6, 3.3, 3.95): y = min(up(x), UP) + .95; k.tube(curve([V(x, y - .022, FACE + .070), V(x, y - .050, FACE + .055), V(x, y - .060, FACE)], 4), .0065, 'iron', 7)
    # ---- the door at the top, from the inside, and what always hangs there
    for z, s in ((-.555, -1), (.275, 1)): k.box((END - .010, UP + 1.01, z), (.030, 2.02, .070), 'white', .006, 1)
    k.box((END - .012, UP + 2.055, (-.555 + .275) / 2), (.036, .085, .92), 'white', .006, 2)
    # ---- joists, with the pipes and the wiring underneath
    def joist(x, a, b): k.box((x + rs.uniform(-.01, .01), H - .088, (a + b) / 2), (.052, .176, b - a), 'old', .003, 2)
    for x in np.arange(LEFT + .22, SHAFT[0] - .05, .43): joist(x, FACE if x > EDGE else FAR, NEAR); joist(x, FAR, BACK_OF) if EDGE < x < DEEP else None
    k.box((SHAFT[0] - .028, H - .098, (FACE + NEAR) / 2), (.056, .196, NEAR - FACE), 'old', .003, 2); k.box(((SHAFT[0] + RIGHT) / 2, H - .098, SHAFT[1] + .028), (RIGHT - SHAFT[0], .196, .056), 'old', .003, 0)
    for x in (2.72, 3.15, 3.58): joist(x, SHAFT[1], NEAR)
    k.box(((LEFT + EDGE) / 2 + .1, H - .26, (FACE + BACK_OF) / 2), (EDGE - LEFT + .2, .17, .17), 'old', .010, 0)                                                              # the beam where the wall stops
    pz = -.36; k.tube(curve([V(-2.42, 1.40, -2.95), V(-2.42, 1.90, -2.95), V(-2.30, 1.93, -2.70), V(-2.30, 1.93, pz - .3), V(-2.20, 1.93, pz), V(-1.2, 1.93, pz + .02), V(.9, 1.925, pz + .04), V(1.12, 1.90, pz + .1), V(1.14, 1.93, .5), V(1.14, 1.93, NEAR)], 6), .027, 'lagged', 10)
    k.tube([V(-2.05, 1.94, -.28), V(1.02, 1.935, -.25)], .011, 'copper', 8); k.tube(curve([V(1.02, 1.935, -.25), V(1.06, 1.93, -.25), V(1.065, 1.88, -.25), V(1.065, .30, FACE + .05)], 5), .011, 'copper', 8)
    for x in (-1.75, -.55, .62): k.tube([V(x, 1.99, -.28 + .01), V(x, 1.915, -.29), V(x + .001, 1.915, -.265), V(x, 1.99, -.26)], .0035, 'iron', 5)
    for x, w in ((.02, .010), (.075, .010), (.135, .012)): k.tube(curve([V(x, 1.62, FACE + .014), V(x, 1.95, FACE + .014), V(x + .01, 2.02, FACE + .030), V(x + .01, 2.09, FACE + .09), V(x + .01, 2.09, .30)], 5), w, 'cable', 7); [k.box((x, y, FACE + .012), (w * 3.2, .012, .024 + w), 'iron', .002, 0) for y in (1.74, 1.90)]
    # ---- the workbench under the breaker box
    x0, x1, zb, zf, y = BENCH; w = x1 - x0; mx, mz = (x0 + x1) / 2, (zb + zf) / 2
    for i in range(3): d = (zf - zb) / 3; k.box((mx + rs.uniform(-.004, .004), y - .022, zb + d * (i + .5)), (w, .044, d - .003), 'bench', .005, 0)
    for x in (x0 + .07, x1 - .07):
        for z in (zb + .05, zf - .05): k.box((x, (y - .044) / 2, z), (.066, y - .044, .066), 'bench', .006, 1)
        k.box((x, .28, mz), (.040, .07, zf - zb - .08), 'bench', .004, 2)
    k.box((mx, y - .10, zf - .028), (w - .10, .110, .022), 'bench', .004, 0); k.box((mx, .30, mz), (w - .06, .022, zf - zb - .05), 'old', .003, 0)
    for x, h, m in ((-.06, .20, 'tin_a'), (.10, .16, 'tin_b'), (.24, .20, 'tin_c')):
        with k.at(T(x, .312, mz + .02) @ R('y', x * 7)): canister(k, .070 + .01 * (h > .18), h, m)
    with k.at(T(.62, .31, mz) @ R('y', .1)): k.box((0, .09, 0), (.36, .18, .22), 'crate', .004, 0); [k.box((0, yy, .113), (.37, .052, .010), 'crate', .002, 0) for yy in (.035, .095, .155)]
    # an oil can, a jar of brushes, a screwdriver, a rag, a vice at the end
    with k.at(T(.86, y, -.46)): k.lathe([(.0, .062), (.010, .060), (.012, .050), (.040, .034), (.046, .026), (.046, .002), (.044, .0), (.0, .0)], 'copper', 20); k.tube(curve([V(0, .055, 0), V(.012, .10, 0), V(.050, .150, .01)], 5), list(np.linspace(.006, .002, 11)), 'copper', 8)
    with k.at(T(.97, y, -.50)): k.lathe([(.031, .100), (.034, .102), (.035, .098), (.035, .003), (.033, .0), (.0, .0)], 'tin_b', 20); [k.tube([V(a, .02, b), V(a * 2.6, .185, b * 2.4)], .0048, 'crate', 6) for a, b in ((.012, .004), (-.010, .010), (.0, -.012))]; [k.box((a * 3.0, .205, b * 2.8), (.020, .048, .008), 'bristle', .002, 1) for a, b in ((.012, .004), (-.010, .010), (.0, -.012))]
    k.rod((.42, y + .011, -.30), (.53, y + .011, -.335), .0032, 'steel', 7); k.rod((.34, y + .013, -.274), (.42, y + .012, -.30), .0125, 'red', 10, .003, .0105)
    crumple(k, (.76, y + .020, -.33), V(.085, .022, .060), 'rag', rs, 22, 10, .30)
    # ---- a shelf at the end of it, with what people keep
    for yy in (1.40,): k.box((1.06, yy, FACE + .095), (.62, .024, .190), 'old', .003, 0); [k.tube([V(x, yy - .012, FACE + .16), V(x, yy - .13, FACE + .006), V(x, yy - .012, FACE + .006)], .006, 'iron', 6) for x in (.80, 1.32)]
    for x, r_, h, m in ((.82, .034, .115, 'jam'), (.90, .031, .100, 'jam2'), (.98, .036, .130, 'jam'), (1.27, .036, .125, 'jam2')):
        with k.node('jars' if x > .95 else 'mesh'), k.at(T(x, 1.412, FACE + .085 + .02 * rs.rand())): k.lathe([(.0, h + .008), (r_ * .82, h + .006), (r_ * .84, h - .010), (r_ * .80, h - .012)], 'tin_c', 18); k.lathe([(r_ * .78, h - .012), (r_, h - .030), (r_, .008), (r_ * .92, .0), (.0, .0)], m, 18, 50)
    with k.at(T(1.14, 1.412, FACE + .10)): canister(k, .060, .15, 'tin_a')
    with k.node('jars'), k.at(T(1.05, 1.412, FACE + .08)): k.lathe([(.0, .20), (.010, .20), (.011, .16), (.026, .125), (.027, .004), (.024, .0), (.0, .0)], 'jam', 16)
    # ---- behind the wall: the boiler, the coal, and a small iron door in the brickwork
    with k.at(T(-2.42, 0, -2.90)):
        k.lathe([(.0, 1.42), (.10, 1.415), (.24, 1.36), (.315, 1.27), (.330, 1.18), (.332, 1.165), (.322, 1.15), (.322, .30), (.336, .285), (.336, .255), (.322, .24), (.322, .10), (.36, .08), (.36, .0), (.0, .0)], 'boiler', 30, 40)
        for y_, w_, h_ in ((.80, .26, .20), (.42, .28, .22)):
            with k.at(R('y', .62) @ T(0, y_, .318)): k.box((0, 0, .010), (w_ + .05, h_ + .05, .040), 'boiler', .008, 0); k.box((0, 0, .036), (w_, h_, .020), 'iron', .010, 0); [k.rod((-w_ / 2 - .006, s * h_ * .3 - .025, .040), (-w_ / 2 - .006, s * h_ * .3 + .025, .040), .009, 'iron', 8) for s in (-1, 1)]; k.tube([V(w_ / 2 - .02, 0, .05), V(w_ / 2 + .03, .0, .075)], .007, 'steel', 7); [k.box((x_, -h_ * .22, .047), (.018, .05, .003), 'gap', 0, 1) for x_ in (-.06, -.02, .02, .06)]
        with k.at(R('y', .62) @ T(.0, 1.08, .325)): k.rod((0, 0, 0), (0, 0, .020), .048, 'brass', 20); k.rod((0, 0, .018), (0, 0, .022), .041, 'dialface', 20)
        k.tube([V(.20, .0, -.1), V(.55, .02, -.05)], .02, 'iron', 8)
    P = [];                                                                                             # the coal heap runs down out of the corner
    for i in range(15): P.append([V(-1.35 + 2.7 * j / 20, max(.72 * (1 - i / 14) ** 1.3 * np.exp(-((j - 11) / 7.5) ** 2) + .07 * (fbm(V(j * .33, i * .33, 1)[None], 3)[0] - .45), -.01) if i < 14 else -.01, FAR + .02 + 1.15 * i / 14) for j in range(21)])
    k.grid(P, 'coal', 30, flip=True)
    for i in range(90): u_, v_ = rs.rand(), rs.rand() ** .7; x, z = -1.1 + 2.3 * u_, FAR + .10 + 1.35 * v_; y_ = max(.72 * (1 - min(v_ * 1.2, 1)) ** 1.3 * np.exp(-(((x + 1.35) / 2.7 * 20 - 11) / 7.5) ** 2), 0); s = rs.uniform(.025, .065); k.box((x, y_ + s * .3, z), (s, s * .8, s * 1.1), 'coal', s * .22, 0, R('y', rs.rand() * 6) @ R('x', rs.rand() * 6))
    with k.at(T(-.42, .0, -2.10) @ R('y', .7) @ R('x', -.20)): k.tube([V(0, .32, 0), V(.0, 1.02, .02)], .015, 'crate', 9); k.box((0, .16, -.006), (.24, .32, .006), 'iron', .002, 1)
    # ---- the rest of the room, behind you
    def chest(x, z, a, s=1.):
        with k.at(T(x, 0, z) @ R('y', a) @ S(s)):
            k.box((0, .30, 0), (.50, .58, .44), 'ply', .003, 1); [k.box((sx * .245, .30, sz * .215), (.028, .60, .028), 'crate', .003, 1) for sx in (-1, 1) for sz in (-1, 1)]; [k.box((0, y_, sz * .222), (.50, .030, .006), 'tin_c', .001, 0) for y_ in (.02, .585) for sz in (-1, 1)]; [k.box((sx * .252, y_, 0), (.006, .030, .44), 'tin_c', .001, 2) for y_ in (.02, .585) for sx in (-1, 1)]
    chest(-2.55, 1.85, .1); chest(-1.98, 1.95, -.12)
    with k.at(T(-2.50, .60, 1.84) @ R('y', .3)): k.box((0, .13, 0), (.42, .26, .30), 'case', .012, 0); k.box((0, .13, .152), (.06, .03, .006), 'brass', .002, 0); [k.box((s * .15, .13, 0), (.024, .264, .306), 'strap', .001, 1) for s in (-1, 1)]
    with k.node('paint'), k.at(T(.60, 0, 2.05)):                                                       # shelves with paint
        for x in (-.62, .62): [k.box((x, .85, z), (.040, 1.70, .040), 'old', .004, 1) for z in (-.16, .16)]
        for y_ in (.16, .62, 1.10, 1.56): k.box((0, y_, 0), (1.28, .026, .36), 'old', .003, 0)
        for j, y_ in enumerate((.173, .633, 1.113, 1.573)):
            x = -.52
            while x < .50:
                r_ = rs.uniform(.045, .085); h = r_ * rs.uniform(1.9, 2.5); m = ('tin_a', 'tin_b', 'tin_c', 'crate')[rs.randint(4)]
                if rs.rand() < .78:
                    with k.at(T(x + r_, y_, rs.uniform(-.05, .05)) @ R('y', rs.rand() * 6)): canister(k, r_, h, m) if m != 'crate' else k.box((0, h * .4, 0), (r_ * 1.7, h * .8, .16), 'ply', .003, 0)
                x += r_ * 2 + rs.uniform(.01, .05)
    with k.at(T(2.10, 0, 2.08) @ R('z', .10) @ R('x', .06)): k.tube([V(0, .16, 0), V(0, 1.45, 0)], .013, 'crate', 9); k.box((0, .13, 0), (.30, .055, .050), 'crate', .008, 0); [k.box((x, .055, 0), (.034, .11, .046), 'bristle', .008, 1) for x in np.linspace(-.12, .12, 7)]
    with k.at(T(2.62, 0, 1.70)): k.lathe([(.128, .270), (.140, .272), (.143, .262), (.112, .012), (.112, .0), (.0, .0)], 'tin_c', 26); k.lathe([(.0, .02), (.108, .02), (.128, .270)], 'tin_c', 26); k.tube(curve([V(.14, .25, 0), V(.10, .16, .13), V(0, .11, .16), V(-.10, .16, .13), V(-.14, .25, 0)], 4), .0035, 'iron', 6)
    # a line with a bed sheet on it
    la, lb = V(LEFT, 1.86, .95), V(1.05, 1.90, 1.62); k.tube([la + (lb - la) * t - V(0, .10 * 4 * t * (1 - t), 0) for t in np.linspace(0, 1, 13)], .0032, 'cable', 5); d = (lb - la) / np.linalg.norm(lb - la); n = V(-d[2], 0, d[0]); P = []
    for i in range(41):
        t = .30 + .30 * i / 40; top = la + (lb - la) * t - V(0, .10 * 4 * t * (1 - t), 0); P.append([top + V(0, -.0 - 1.42 * j / 16 - .035 * abs(np.sin(i * .39)) * (1 - j / 16), 0) + n * ((.022 + .030 * j / 16) * np.sin(i * .62 + .5 * np.sin(j * .3)) + .02 * np.sin(i * .23 + j * .2)) for j in range(17)])
    k.grid(P, 'sheet', 60); k.grid([[q + n * .004 for q in r_] for r_ in P], 'sheet', 60, flip=True)
    for t in (.302, .40, .50, .598): c = la + (lb - la) * t - V(0, .10 * 4 * t * (1 - t), 0); k.box(c + V(0, -.012, 0), (.011, .075, .013), 'crate', .002, 1)
    # ---- the chair, on its own; the lamp over the bench
    k.pivot['chair'] = V(6, 0, 0); k.pivot['bulb'] = V(7, 0, 0)
    with k.node('chair'), k.at(T(6, 0, 0)):
        for x in (-.175, .175): k.tube(curve([V(x, 0, .17), V(x * .97, .22, .165), V(x * .95, .44, .16)], 4), list(np.linspace(.0125, .016, 9)), 'chair', 10); k.tube(curve([V(x * 1.06, 0, -.23), V(x, .44, -.175), V(x * .98, .70, -.20), V(x * .94, .92, -.250)], 4), .0165, 'chair', 10)
        k.loft([[V(x, y_, z) for x, z in rrect(.41 - 2 * o, .39 - 2 * o, .05, 4)][::-1] for y_, o in ((.436, .008), (.442, .0), (.456, .0), (.462, .008))], 'chair', (True, True), 40, grain=0)
        for y_, z in ((.90, -.246), (.785, -.219), (.67, -.197)): k.loft([[V(x, y_ + dy, z - .022 * (1 - (x / .165) ** 2) + dz) for dy, dz in ((-.026, -.006), (.026, -.006), (.026, .006), (-.026, .006))] for x in np.linspace(-.165, .165, 7)], 'chair', (True, True), 40, grain=0)
        for a_, b in (((-.17, .20, .165), (.17, .20, .165)), ((-.176, .23, .165), (-.183, .23, -.20)), ((.176, .23, .165), (.183, .23, -.20)), ((-.18, .16, -.21), (.18, .16, -.21))): k.rod(a_, b, .0085, 'chair', 8)
    LX, LZ = .16, .20
    with k.at(T(LX, 0, LZ)): k.tube([V(0, 2.10, 0), V(.002, 1.99, .001), V(0, 1.905, 0)], .0036, 'cable', 6); k.lathe([(.0, 1.915), (.016, 1.912), (.018, 1.860), (.030, 1.852), (.034, 1.838), (.150, 1.790), (.156, 1.782)], 'enamel', 30, 40); k.lathe([(.156, 1.782), (.150, 1.786), (.036, 1.832), (.0, 1.834)], 'enamel_in', 30, 40); k.box((0, 2.10, 0), (.07, .02, .07), 'bake', .003, 0)
    with k.node('bulb'), k.at(T(7, 0, 0)): k.lathe([(.013, .052), (.014, .034), (.022, .020), (.0285, .002), (.0265, -.016), (.017, -.029), (.0, -.033)], 'glasswhite', 20, 60)
    mats = dict(tread=old((.265, .190, .125), .9), old=old(), rail=old((.215, .130, .080), .35), bench=old((.270, .200, .135), .8), crate=old((.300, .230, .150), .5), ply=old((.330, .255, .165), .35), chair=old((.200, .120, .070), .5), lagged=cloth((.36, .33, .27), 420.), copper=brass_((.235, .125, .075)), cable=flat((.022, .021, .022), .6), bake=bakelite(), gap=flat((.008, .007, .006), .95, 0, 0),
        white=gloss((.56, .54, .47), .12, (.38, .34, .27), (.50, .48, .42)), boiler=paint((.070, .078, .074), .55, (.17, .10, .07), .9, .55, .2, 1.2), tin_a=paint((.17, .22, .15), .6, (.27, .27, .26), .8, .42), tin_b=paint((.36, .13, .09), .55, (.27, .27, .26), .8, .42), tin_c=tin((.31, .31, .30), .55), jam=flat((.075, .060, .035), .12, 0, .9), jam2=flat((.085, .095, .070), .12, 0, .9), red=flat((.36, .055, .040), .35), rag=cloth((.27, .22, .16), 700.), bristle=flat((.090, .070, .045), .95),
        coal=coal(), case=paint((.170, .105, .060), .35, (.33, .24, .15), .1, .5, .2, .9, 0.), strap=flat((.115, .070, .040), .6), sheet=cloth((.52, .50, .44), 900.), enamel=enamel((.085, .145, .115), .4), enamel_in=enamel((.56, .55, .50), .3), glasswhite=flat((.60, .58, .52), .15, 0, .2), dialface=flat((.55, .53, .45), .4), steel=iron((.20, .20, .20), .12))
    see = [(x, y_, z) for x in (-.25, .2) for y_ in (1.15, 1.45, 1.68) for z in (-.15, .15)] + [(HEAD + .5, UP + yy, -.14) for yy in (1.2, 1.6)] + [(-.8, 1.5, -.3), (.9, 1.5, .3)]
    k.bake('dark_cellar', 2048, mats, 44, .016, eyes=see, away=.35, walls=shell(), loose=('chair', 'bulb'))
def brass_(t): return iron(t, .10)

def wreck():
    """What is lying about afterwards: the jars off the shelf over the bench, the shelves with the paint, and one tin that rolls."""
    k = Kit(); rs = np.random.RandomState(31); y = BENCH[4]
    def shard(at, r, m, tip=.35):
        n = rs.randint(3, 6); a = np.sort(rs.rand(n)) * tau; c = [V(np.cos(q) * r * rs.uniform(.5, 1.2), 0, np.sin(q) * r * rs.uniform(.5, 1.2)) for q in a]
        with k.at(T(*at) @ R('y', rs.rand() * tau) @ R('x', rs.uniform(-tip, tip)) @ R('z', rs.uniform(-tip, tip))): k.loft([[q + V(0, dy, 0) for q in c][::-1] for dy in (0., .0028)], m, (True, True), 50, grain=0)
    def spill(c, r, m, n=22, seed=0, long=1.):
        P = [[V(c[0] + np.cos(a) * r * t * long * (1 + .55 * (fbm(V(np.cos(a) * 1.7, np.sin(a) * 1.7, seed)[None], 3)[0] - .4)), c[1] + .0045 * np.sqrt(max(1 - t ** 4, 0)) + .0004, c[2] + np.sin(a) * r * t * (1 + .55 * (fbm(V(np.cos(a) * 1.7, np.sin(a) * 1.7, seed)[None], 3)[0] - .4))) for a in np.arange(n + 1) / n * tau] for t in (0., .4, .75, .93, 1.)]
        k.grid(P, m, 40); k.grid([[q + V(0, .0006, 0) for q in r_] for r_ in P], m, 40, flip=True)
    def lid(at, r): 
        with k.at(T(*at) @ R('y', rs.rand() * 6) @ R('x', rs.uniform(-.2, .2))): k.lathe([(.0, .012), (r * .96, .011), (r, .006), (r, .0), (r * .97, .0), (r * .94, .009), (.0, .010)], 'tin_c', 18)
    with k.node('smash'):                                                                              # some of it on the bench, most of it on the floor at the end of it
        spill((.965, y, -.330), .085, 'jam', seed=2, long=1.15); k.loft([[V(.93 + x * w, yy, -.2385 + .003 * z) for x, z in ((-1, 0), (-.5, 1), (.5, 1), (1, 0))] for yy, w in ((y - .004, .024), (y - .05, .013), (y - .13, .008), (y - .19, .010), (y - .205, .004))], 'jam', (True, True), 40, grain=0)
        for i in range(17): a, q = rs.rand() * tau, rs.rand() ** .6 * .13; shard((min(.965 + np.cos(a) * q, 1.085), y + .004 + rs.rand() * .004, np.clip(-.335 + np.sin(a) * q * .7, -.42, -.250)), rs.uniform(.007, .020), 'glass')
        lid((.845, y + .001, -.275), .031)
        spill((1.16, .001, -.16), .150, 'jam', seed=5, long=.9); spill((1.34, .001, -.33), .105, 'jam2', seed=8)
        for i in range(58): a, q = rs.rand() * tau, rs.rand() ** .7 * .46; shard((1.17 + np.cos(a) * q, .004 + rs.rand() * .005, -.16 + np.sin(a) * q * .8), rs.uniform(.006, .026) * (1.15 - q), 'glass')
        for c in ((1.10, .004, -.10), (1.31, .004, -.30)):                                                # the bottoms stay in one piece
            with k.at(T(*c) @ R('y', rs.rand() * 6) @ R('x', .25)):
                P = [[V(np.cos(a) * r_, h * (1 if j < 3 else .35 + .65 * abs(np.sin(a * 2.5 + c[0] * 9))), np.sin(a) * r_) for a in np.arange(23) / 22 * tau] for j, (r_, h) in enumerate(((.0, .003), (.032, .003), (.036, .010), (.036, .052)))]; k.grid(P, 'glass', 40); k.grid([[q * V(.95, 1, .95) + V(0, .0015, 0) for q in r_] for r_ in P], 'glass', 40, flip=True)
        lid((1.02, .002, -.02), .034); lid((1.44, .002, -.08), .034)
    def tins(at, n, s=1.):
        for i in range(n):
            x, z = at(i); r_ = rs.uniform(.045, .080) * s; h = r_ * rs.uniform(1.9, 2.4); m = ('tin_a', 'tin_b', 'tin_c')[rs.randint(3)]
            with k.at(T(x, r_ if rs.rand() < .72 else 0, z) @ R('y', rs.rand() * tau) @ (R('x', np.pi / 2) if rs.rand() < .72 else R('y', 0))): canister(k, r_, h, m)
    with k.node('wreck'):                                                                              # flat on its face, a step from your heels
        with k.at(T(.60, .16, 2.10) @ R('y', .05) @ R('x', -1.50) @ T(0, 0, .02)):
            for x in (-.62, .62): [k.box((x, .85, z), (.040, 1.70, .040), 'old', .004, 1) for z in (-.16, .16)]
            for y_, t in ((.16, .0), (.62, .10), (1.10, -.05), (1.56, .16)):
                with k.at(T(0, y_, 0) @ R('z', t)): k.box((0, 0, 0), (1.24, .026, .36), 'old', .003, 0)
        spots = [(-.62, .52), (-.36, .70), (-.86, .30), (-.30, .33), (-1.12, .62), (-.52, 1.05), (.10, .36), (.42, .33), (1.34, .50), (1.52, .84), (1.40, 1.25), (-.95, 1.05), (-.20, 1.30), (-1.35, .15), (-.72, -.12), (-1.25, -.40), (.25, .90), (.62, 1.25), (.90, .80), (.30, 1.62), (1.0, 1.60), (-.46, -.38)]
        for i, (x, z) in enumerate(spots):
            r_ = rs.uniform(.048, .078); h = r_ * rs.uniform(1.9, 2.4); m = ('tin_a', 'tin_b', 'tin_c')[rs.randint(3)]; up = i in (3, 9, 13)
            with k.at(T(x, 0 if up else r_ + .001, z) @ R('y', rs.rand() * tau) @ (R('y', 0) if up else R('x', np.pi / 2) @ T(0, -h / 2, 0))): canister(k, r_, h, m)
        for c, r_, m, s_ in (((-.44, .001, .16), .20, 'wet', 3), ((-.70, .001, .28), .13, 'wet', 4), ((1.30, .001, .66), .16, 'wet2', 6), ((-1.02, .001, .82), .15, 'wet2', 9)): spill(c, r_, m, 30, s_, 1.35)
        for x, z, a in ((-.05, .52, .4), (-.98, .48, 1.9)):
            with k.at(T(x, .010, z) @ R('y', a)): k.box((0, 0, 0), (.36, .018, .060), 'crate', .003, 0)
    k.pivot['tin'] = V(8, 0, 0)
    with k.node('tin'), k.at(T(8, 0, 0) @ R('x', np.pi / 2) @ T(0, -.062, 0)): canister(k, .056, .124, 'tin_b')
    mats = dict(old=old(), crate=old((.300, .230, .150), .5), steel=iron((.20, .20, .20), .12), tin_a=paint((.17, .22, .15), .6, (.27, .27, .26), .8, .42), tin_b=paint((.36, .13, .09), .55, (.27, .27, .26), .8, .42), tin_c=tin((.31, .31, .30), .55), jam=flat((.095, .022, .020), .07, .25, .9), jam2=flat((.13, .105, .040), .07, .25, .9), glass=flat((.52, .60, .56), .04, .1, 0), wet=flat((.135, .012, .010), .06, .35, 0), wet2=flat((.27, .255, .205), .08, .25, 0))
    k.bake('dark_wreck', 1024, mats, 40, .010, eyes=[(x, y_, z) for x in (-.25, .2) for y_ in (1.3, 1.68) for z in (-.1, .15)] + [(1.0, 1.5, .4)], away=.35, walls=shell(), loose=('tin',))

# ---------------------------------------------------------------- the breaker box, on its own because you stand with your nose in it. The origin is the middle of the board, on the wall
SLOTS = (-.235, -.165, -.095, -.025); SLOT_Y = -.005
def fuse():
    k = Kit(); w, h = .62, .46
    k.pivot = dict(lever=V(.262, .010, .070), fuse=V(3, 0, 0), tin=V(4, 0, 0), lid=V(5, 0, 0)); rs = np.random.RandomState(4)
    k.box((0, 0, .013), (w, h, .026), 'board', .006, 0); [k.bolt((sx * (w / 2 - .03), sy * (h / 2 - .03), .026), (0, 0, 1), .0085, 'brass') for sx in (-1, 1) for sy in (-1, 1)]
    # the fuse ways: an iron tray, four china seats with copper springs in them
    k.loft([[V(-.130 + x, SLOT_Y + y, z) for x, y in rrect(.300 - 2 * o, .185 - 2 * o, .014, 4)] for z, o in ((.026, 0), (.046, 0), (.050, .003), (.051, .008))], 'grey', (True, True), 40, grain=1)
    for x in SLOTS:
        k.box((x, SLOT_Y, .058), (.060, .142, .018), 'china', .004, 1); [k.box((x + s * .0265, SLOT_Y, .072), (.0070, .138, .020), 'china', .0020, 1) for s in (-1, 1)]
        for s in (-1, 1): k.box((x, SLOT_Y + s * .046, .0672), (.026, .018, .0014), 'copper', .0004, 0); [k.box((x + q * .009, SLOT_Y + s * .046, .0720), (.0022, .017, .0095), 'copper', .0005, 1) for q in (-1, 1)]
        k.box((x, SLOT_Y, .0672), (.012, .052, .0016), 'gap', 0, 1)
    k.box((-.130, .128, .0275), (.290, .042, .003), 'names', .0006, 1)
    # the switch: a cast iron box with a lid, and the big handle at its side
    X = .150; k.loft([[V(X + x, .010 + y, z) for x, y in rrect(.190 - 2 * o, .300 - 2 * o, .016, 5)] for z, o in ((.026, 0), (.096, 0))], 'green', (False, False), 40, grain=1); k.loft([[V(X + x, .010 + y, z) for x, y in rrect(.202 - 2 * o, .312 - 2 * o, .020, 5)] for z, o in ((.096, .004), (.099, 0), (.108, 0), (.114, .005), (.115, .014))], 'green', (True, True), 40, grain=1)
    k.loft([[V(X + x, .010 + y, z) for x, y in rrect(.140 - 2 * o, .236 - 2 * o, .012, 5)] for z, o in ((.114, 0), (.1185, .002), (.1195, .006))], 'green', (False, True), 40, grain=1); [k.bolt((X + sx * .086, .010 + sy * .141, .114), (0, 0, 1), .0070, 'steel') for sx in (-1, 1) for sy in (-1, 1)]
    k.box((X, .066, .1206), (.112, .052, .0022), 'plate', .0008, 1); k.box((X, -.050, .1206), (.112, .080, .0022), 'warn', .0008, 1); k.rod((.246, .010, .070), (.262, .010, .070), .021, 'steel', 18); k.rod((.240, .010, .070), (.250, .010, .070), .030, 'green', 20)
    for y, m in ((.150, 'on'), (-.130, 'off')): k.box((.292, y, .0285), (.046, .024, .003), m, .0008, 1)
    k.tube(curve([V(-.13, .090, .038), V(-.13, .10, .040), V(-.10, .185, .044), V(-.02, .200, .044), V(.12, .195, .046), V(.150, .180, .050), V(.150, .158, .055)], 5), .0095, 'cable', 8)
    for x, y0 in ((-.08, .20), (-.025, .20), (.035, .16)): k.rod((x, .226, .020), (x, .245, .020), .014, 'brass', 12)
    with k.node('lever'), k.at(T(*k.pivot['lever'])):                                                    # it points up, which is on. Turned by about 2.6 round x it points down
        k.rod((-.002, 0, 0), (.016, 0, 0), .0235, 'steel', 20); k.box((.010, .060, 0), (.0095, .130, .024), 'steel', .003, 1); k.bolt((.016, 0, 0), (1, 0, 0), .0090, 'steel', 'hex'); k.rod((.010, .128, 0), (.022, .128, 0), .0060, 'steel', 10)
        P = [(.0, .118), (.008, .1165), (.0135, .110), (.0150, .100), (.0140, .060), (.0150, .022), (.0140, .010), (.008, .004), (.0, .003)]
        with k.at(T(.016, .128, 0) @ R('z', -np.pi / 2)): k.lathe(P, 'grip', 20, 60)
    with k.node('fuse'), k.at(T(3, 0, 0)):                                                               # looks at you along +z; its back sits in the china
        k.box((0, 0, .011), (.0440, .126, .020), 'china', .0040, 1); k.loft([[V(x, y, z) for x, y in rrect(.030 - 2 * o, .076 - 2 * o, .007, 4)] for z, o in ((.020, 0), (.034, .001), (.040, .004), (.0415, .009))], 'china', (False, True), 40, grain=1); [k.box((0, s * .046, -.004), (.0052, .015, .016), 'copper', .0008, 1) for s in (-1, 1)]
        for s in (-1, 1): k.bolt((0, s * .050, .0210), (0, 0, 1), .0055, 'brass')
        k.box((0, 0, .0425), (.016, .030, .0012), 'amp', .0003, 1)
    with k.node('tin'), k.at(T(4, 0, 0)):                                                                 # flat, open and empty
        W, D, h_ = .112, .082, .020; k.loft([[V(x, y, z) for x, z in rrect(W, D, .010, 4)][::-1] for y in (.0, h_)], 'tinny', (True, False), 40, grain=1); k.loft([[V(x, y, z) for x, z in rrect(W - .0016, D - .0016, .009, 4)] for y in (.001, h_)], 'tinny', (True, False), 40, grain=1, flip=False)
    with k.node('lid'), k.at(T(5, 0, 0)): k.loft([[V(x, y, z) for x, z in rrect(.115 - 2 * o, .085 - 2 * o, .011, 4)][::-1] for y, o in ((.0, .0), (.0100, .0), (.0112, .0012), (.0114, .004))], 'tinny', (False, True), 40, grain=1); k.box((0, .0118, 0), (.100, .0006, .070), 'tinlid', 0, 0)
    from PIL import ImageFont; F = lambda s, b=True: ImageFont.truetype('/usr/share/fonts/truetype/liberation/LiberationSans%s.ttf' % ('-Bold' if b else '-Regular'), s); hand_ = lambda s: ImageFont.truetype(os.path.join(HERE, 'fonts', 'special-elite.ttf'), s)
    def names(im, d):
        W, H_ = im.size; d.rectangle((0, 0, W, H_), fill=(206, 196, 164))
        for i, t in enumerate(('LIGHTS', 'STAIRS', 'COOKER', 'HEATING')): x = W * ((SLOTS[i] + .130) / .290 + .5); d.text((x, H_ * .52), t, fill=(38, 32, 40), font=hand_(33), anchor='mm'); d.line((W * (i + 1) / 4, 6, W * (i + 1) / 4, H_ - 6), fill=(120, 108, 86), width=2) if i < 3 else None
        d.rectangle((3, 3, W - 4, H_ - 4), outline=(120, 108, 86), width=3)
    def plate(im, d): W, H_ = im.size; d.rectangle((0, 0, W, H_), fill=(28, 28, 30)); d.rectangle((8, 8, W - 9, H_ - 9), outline=(200, 190, 160), width=4); d.text((W / 2, H_ * .36), 'MAIN SWITCH', fill=(214, 204, 172), font=F(48), anchor='mm'); d.text((W / 2, H_ * .72), '240 V   60 A', fill=(214, 204, 172), font=F(36, False), anchor='mm')
    def warn(im, d): W, H_ = im.size; d.rectangle((0, 0, W, H_), fill=(196, 176, 60)); d.rectangle((6, 6, W - 7, H_ - 7), outline=(24, 22, 20), width=5); d.polygon([(W * .5 + a, H_ * .08 + b) for a, b in ((14, 0), (-26, 62), (-2, 62), (-18, 116), (30, 44), (6, 44), (26, 0))], fill=(24, 22, 20)); d.text((W / 2, H_ * .66), 'DANGER', fill=(24, 22, 20), font=F(58), anchor='mm'); d.text((W / 2, H_ * .86), 'SWITCH OFF FIRST', fill=(24, 22, 20), font=F(30), anchor='mm')
    def word(t, bg, fg): return lambda im, d: (d.rectangle((0, 0, *im.size), fill=bg), d.text((im.size[0] / 2, im.size[1] / 2), t, fill=fg, font=F(56), anchor='mm'))
    def amp(im, d): W, H_ = im.size; d.rectangle((0, 0, W, H_), fill=(196, 192, 178)); d.text((W / 2, H_ / 2), '30', fill=(150, 30, 24), font=F(54), anchor='mm')
    def lid(im, d): W, H_ = im.size; d.rectangle((0, 0, W, H_), fill=(116, 34, 26)); d.rectangle((14, 14, W - 15, H_ - 15), outline=(206, 180, 110), width=5); d.rectangle((60, 130, W - 60, 270), fill=(214, 204, 176)); d.text((W / 2, 200), 'FUSES', fill=(40, 34, 60), font=hand_(96), anchor='mm'); d.text((W / 2, 70), 'FINE CUT', fill=(206, 180, 110), font=F(54), anchor='mm'); d.text((W / 2, H_ - 66), 'TWO OUNCES', fill=(206, 180, 110), font=F(34), anchor='mm')
    mats = dict(board=wood((.200, .110, .060), (.080, .045, .026), wear=.35, gloss=.45, crack=.35, fine=.8), grey=paint((.190, .200, .195), .45, (.20, .19, .18), .5, .45), green=paint((.105, .150, .125), .5, (.19, .17, .15), .6, .40, .2, 1.1), china=china((.60, .585, .52), .6), copper=iron((.330, .170, .090), .06), gap=flat((.010, .009, .008), .95, 0, 0), cable=flat((.022, .021, .022), .6), grip=bakelite(), tinny=tin((.34, .33, .30), .35), steel=iron((.20, .20, .20), .16),
        names=image((580, 84, names), .8, .7), plate=image((448, 208, plate), .45, .6), warn=image((448, 320, warn), .5, .8), on=image((180, 94, word('ON', (150, 34, 26), (224, 214, 186))), .5, .7), off=image((180, 94, word('OFF', (34, 34, 36), (224, 214, 186))), .5, .7), amp=image((96, 180, amp), .4, .3), tinlid=flat((.40, .10, .075), .4))
    k.bake('dark_fuse', 1024, mats, 48, .006, eyes=[(x, y, z) for x in (-.4, -.1, .2, .5) for y in (-.2, .1, .35) for z in (.35, .7)], away=.4, keep=('lever', 'fuse', 'tin', 'lid'), loose=('lever', 'fuse', 'tin', 'lid'))

def shade():
    """How much of the room each place on the walls can see: art/dark_dim.png, and cellar.json, which says what lies where in it."""
    from PIL import Image; from embreex import rtcore_scene; from embreex.mesh_construction import TriangleMesh; f32 = lambda a: np.ascontiguousarray(a, np.float32); W = walls(); n = 1024; pad = .07
    order = sorted(range(len(W)), key=lambda i: -W[i][6]); at = {}; span = 14.
    while True:
        x = y = pad; row = 0; ok = True
        for i in order:
            w, h = W[i][5], W[i][6]
            if x + w + pad > span: x = pad; y += row + pad; row = 0
            if y + h + pad > span or w + 2 * pad > span: ok = False; break
            at[i] = (x, y); x += w + pad; row = max(row, h)
        if ok: break
        span *= 1.03
    sc = rtcore_scene.EmbreeScene(); TriangleMesh(sc, np.concatenate([shell(), load_tris('dark_cellar', skip=('chair', 'bulb'))]).astype(np.float32)); g = np.random.RandomState(4); im = np.ones((n, n)); got = np.zeros((n, n), bool); u = (np.arange(n) + .5) / n * span; U, W_ = np.meshgrid(u, u)
    for i, (tex, rep, o, du, dv, w, h, nn) in enumerate(W):
        a, b = at[i]; m = (U > a - .05) & (U < a + w + .05) & (W_ > b - .05) & (W_ < b + h + .05); p, q = clamp(U[m] - a, .004, w - .004), clamp(W_[m] - b, .004, h - .004); P = V(*o) + p[:, None] * V(*du) + q[:, None] * V(*dv); O = P + V(*nn) * .003; ao = np.zeros(len(P))
        for _ in range(96): d = g.normal(size=P.shape); d /= np.linalg.norm(d, axis=1)[:, None]; d = d + V(*nn); d /= np.maximum(np.linalg.norm(d, axis=1), 1e-6)[:, None]; t = np.minimum(np.asarray(sc.run(f32(O), f32(d), dists=np.full(len(P), 1.1, np.float32), query='DISTANCE')), 1.1) / 1.1; ao += t ** .6 / 96
        im[m] = clamp(ao / .97, 0, 1) ** 1.5; got |= m
    k_ = gaussian_filter(got.astype(float), 1.0); im = np.where(got, gaussian_filter(np.where(got, im, 0), 1.0) / np.maximum(k_, 1e-6), 1); Image.fromarray(np.round(im * 255).astype(np.uint8)).save(os.path.join(OUT, 'dark_dim.png'), optimize=True)
    json.dump(dict(span=span, walls=[[w[0], w[1], *[list(map(float, q)) for q in w[2:5]], w[5], w[6], list(map(float, w[7])), *at[i]] for i, w in enumerate(W)]), open(os.path.join(HERE, '..', 'episodes', 'meet_your_match', 'cellar.json'), 'w')); print('dim', span, im[got].min(), im[got].mean())

if __name__ == '__main__':
    for k_ in sys.argv[1:] or ['cellar', 'wreck', 'fuse', 'shade']: globals()[k_]()
