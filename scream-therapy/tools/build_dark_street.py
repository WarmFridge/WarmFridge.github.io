#!/usr/bin/env python3
"""The last view of "Meet Your Match": your own house from the front room across the road. python3 tools/build_dark_street.py
You stand at the origin and look along -z through the window. The road is .35 m lower. Your house stands right on the pavement at z -7.3, with the front room in line with you.
Nodes: mesh, room (your front room: lit by its own lamp), up0, up1, fan (what the light of the other windows comes through), lamp (the glass of the street lamp), shade (the lamp in your front room)."""
import os
import numpy as np
from hard import *
from hard import _grime
from build_motel_props import rrect, panelled, knob, gloss, china
from build_dark_props import tiled, shade_stuff
from build_field_props import courses, slope

G, F = -.35, -7.3                                                       # the ground outside, the front of the houses
FLOOR, UPPER, EAVES, RIDGE = -.10, 2.75, 5.15, 7.35
FRONT = (-1.50, .40, .58, 2.28); DOOR = (1.42, 2.34, G + .30, 2.02); UPS = ((-1.15, .05, 3.42, 4.78), (1.35, 2.40, 3.42, 4.78)); HOUSE = (-2.45, 2.95)
OWN = (-.95, .95, .82, 2.16); INW = -.72                                # Ruth's own window

def courses_of(tone, mortar=(.30, .275, .24), L=.225, H=.075):
    """Bricks to be seen from across the road: soft joints, so that they do not turn into stripes."""
    def cell(g): y = g.w[:, 1] / H; j = np.floor(y); u = np.where(np.abs(g.n[:, 0]) > np.abs(g.n[:, 2]), g.w[:, 2], g.w[:, 0]) / L + .5 * (j % 2); i = np.floor(u); f = np.minimum(np.minimum(u - i, 1 - u + i) * L, np.minimum(y - j, 1 - y + j) * H); q = np.sin(i * 12.99 + j * 78.2) * 43758.5; return f, q - np.floor(q)
    def c(g): f, q = cell(g); p = g.w; C = np.asarray(tone) * (.55 + .62 * q + .5 * (fbm(p * 14, 3) - .5))[:, None]; C = mix(C, mortar, step(.016, .000, f) * .8); C = mix(C, C * .42, step(.48, .78, fbm(p * V(.9, .35, .9) + 7, 4)) * .8); C, r = _grime(g, C, np.full(len(p), .82), .9); return C, r, np.zeros(len(p))
    return c, lambda g: .004 * step(.0, .016, cell(g)[0])

def sash(k, x0, x1, y0, y1, z, white, glass=None, bars=1, meet=.5):
    """A sliding window in a wall that faces +z: box frame, two sashes, stone sill and lintel. The glass is left out where somebody has to be seen."""
    w, h = x1 - x0, y1 - y0; cx, m = (x0 + x1) / 2, y0 + h * meet + .02
    k.box((cx, y0 - .055, z + .03), (w + .26, .11, .20), 'stone', .012, 0); k.box((cx, y1 + .10, z + .004), (w + .34, .20, .05), 'stone', .008, 0)
    for s in (-1, 1): k.box((cx + s * (w / 2 - .035), (y0 + y1) / 2, z - .075), (.07, h, .10), white, .006, 1)
    k.box((cx, y1 - .03, z - .075), (w, .06, .10), white, .006, 0); k.box((cx, y0 + .02, z - .07), (w, .045, .13), white, .006, 0)
    for lo, hi, dz in ((y0 + .04, m + .02, -.075), (m - .02, y1 - .055, -.110)):
        for s in (-1, 1): k.box((cx + s * (w / 2 - .095), (lo + hi) / 2, z + dz), (.052, hi - lo, .034), white, .004, 1)
        for y in (lo + .026, hi - .020): k.box((cx, y, z + dz), (w - .15, .050, .034), white, .004, 0)
        for q in range(bars): k.box((cx + (q + 1) * (w - .15) / (bars + 1) - (w - .15) / 2, (lo + hi) / 2, z + dz), (.020, hi - lo, .026), white, .003, 1)
        if glass: k.box((cx, (lo + hi) / 2, z + dz - .004), (w - .19, hi - lo - .06, .003), glass, 0, 1)
def folds(k, x0, x1, y0, y1, z, mat, n, deep=.030, seed=0., tie=0.):
    """A curtain. tie pulls it aside half way down, towards x0 (or x1 if negative)."""
    P = []; m = int(abs(x1 - x0) / .018) + 4
    for i in range(m + 1):
        t = i / m; row = []
        for j in range(13):
            f = j / 12; pull = abs(tie) * np.exp(-((f - .62) / .22) ** 2) + abs(tie) * .45 * step(.62, 1., f); u = t * (1 - pull) if tie >= 0 else 1 - (1 - t) * (1 - pull); row.append(V(x0 + (x1 - x0) * u, y1 + (y0 - y1) * f, z + deep * np.sin(t * n * 6.283 + seed) * (.7 + .5 * f) * (1 - .4 * pull)))
        P.append(row)
    k.grid(P, mat, 60, flip=True)
def front(k, x0, x1, holes, mat):
    """A brick wall with openings, in slabs that meet."""
    ys = sorted({G, EAVES, *(v for h in holes for v in h[2:])})
    for a, b in zip(ys, ys[1:]):
        cut = [h for h in holes if h[2] <= a + 1e-6 and h[3] >= b - 1e-6]; x = x0
        for h in sorted(cut) + [(x1, x1, 0, 0)]:
            if h[0] - x > .01: k.box(((x + h[0]) / 2, (a + b) / 2, F - .115), (h[0] - x, b - a, .23), mat, 0, 1)
            x = h[1]
    for h in holes:                                                                                        # the sides of the openings
        for s, q in ((-1, h[0]), (1, h[1])): k.box((q + s * -.001, (h[2] + h[3]) / 2, F - .13), (.004, h[3] - h[2], .26), mat, 0, 1)

def street():
    k = Kit(); rs = np.random.RandomState(3)
    # ---- the houses: one long row. Yours is the one in front of you
    mine = [FRONT, (DOOR[0], DOOR[1], G, DOOR[3] + .38), *UPS]; rows = [(HOUSE[0], HOUSE[1], mine, 'brick', 0)]
    for i, x in ((1, HOUSE[1]), (2, HOUSE[1] + 5.4), (-1, HOUSE[0] - 5.4), (-2, HOUSE[0] - 10.8)): d = x - HOUSE[0]; rows.append((x, x + 5.4, [tuple(v + (d if j < 2 else 0) for j, v in enumerate(h)) for h in mine], 'brick2' if i % 2 else 'brick', i))
    for x0, x1, holes, mat, i in rows:
        with k.fine(1. if i == 0 else .40):
            front(k, x0, x1, holes, mat); d = x0 - HOUSE[0]; white = 'white' if i in (0, 2) else 'cream' if i == -1 else 'green'
            sash(k, *holes[0], F, white, None if i == 0 else 'dark', 0, .70)
            for q, h in enumerate(holes[2:]): sash(k, *h, F, white, None if i == 0 else 'dark', 1)
            # the door: two steps, a frame, a fanlight, a brass letterbox and a knocker
            a, b, y0, y1 = (v + (d if j < 2 else 0) for j, v in enumerate(DOOR)); cx = (a + b) / 2
            for j, (y, z) in enumerate(((G + .075, .30), (G + .225, .12))): k.box((cx, y, F + z / 2 + .02), (b - a + .30, .15, z + .30), 'stone', .012, 0)
            for s in (-1, 1): k.box((cx + s * ((b - a) / 2 - .035), (y0 + y1 + .36) / 2, F - .08), (.07, y1 + .36 - y0, .12), white, .006, 1)
            k.box((cx, y1 + .03, F - .08), (b - a, .06, .12), white, .006, 0); k.box((cx, y1 + .37, F - .08), (b - a, .05, .12), white, .006, 0); k.box((cx, y1 + .50, F + .004), (b - a + .30, .20, .05), 'stone', .008, 0)
            paint_ = ('door', 'door2', 'door3', 'door2', 'door')[i]; w, h = b - a - .14, y1 - y0
            k.box((cx, y0 + h / 2, F - .115), (w, h, .045), paint_, .004, 1)
            for px in (-1, 1):
                for lo, hi in ((.12, .78), (.92, h - .12)): k.loft([[V(cx + px * w * .245 + x, y0 + (lo + hi) / 2 + y, F - .0925 + z) for x, y in rrect(w * .36 - 2 * o, hi - lo - 2 * o, .012, 3)] for z, o in ((.0, .0), (.012, .010), (.004, .022), (.010, .060))], paint_, (False, True), 30, grain=1)
            k.box((cx, y0 + .85, F - .088), (.26, .060, .010), 'brass', .003, 0); k.bolt((cx, y0 + 1.42, F - .085), (0, 0, 1), .030, 'brass'); k.tube([V(cx - .03, y0 + 1.42, F - .07), V(cx - .035, y0 + 1.33, F - .065), V(cx, y0 + 1.30, F - .062), V(cx + .035, y0 + 1.33, F - .065), V(cx + .03, y0 + 1.42, F - .07)], .008, 'brass', 6); k.bolt((b - .14, y0 + 1.02, F - .085), (0, 0, 1), .028, 'brass')
            if i: k.box((cx, y1 + .20, F - .10), (b - a - .14, .30, .004), 'dark', 0, 1)
            # a band of paler bricks, the gutter with its pipe, the roof, the chimney
            k.box(((x0 + x1) / 2, 2.88, F + .008), (x1 - x0, .14, .05), 'stone', .008, 0)
            k.tube([V(x0, EAVES + .02, F + .20), V(x1, EAVES + .02, F + .20)], .055, 'gutter', 8); px = x1 - .12; k.tube([V(px, EAVES, F + .18), V(px, EAVES - .22, F + .06), V(px, G + .10, F + .06), V(px, G + .03, F + .14)], .034, 'gutter', 8); [k.box((px, y, F + .05), (.10, .035, .05), 'gutter', .004, 0) for y in (.6, 2.2, 3.9)]
            k.box(((x0 + x1) / 2, EAVES - .06, F + .10), (x1 - x0, .16, .025), white, .004, 0); up = np.array((0, RIDGE - EAVES, -3.6)); L = np.linalg.norm(up)
            with k.at(slope(((x0 + x1) / 2, EAVES + .04, F + .18), up, np.cross((1, 0, 0), up))): courses(k, x1 - x0, L, 15, 'slate', rs, 12, .014, .005, lambda t: (-.5, .5))
            cx_ = x0 + .55; k.box((cx_, RIDGE + .35, F - 3.4), (.95, 1.5, .55), mat, 0, 1); k.box((cx_, RIDGE + 1.08, F - 3.4), (1.07, .12, .67), 'stone', .012, 0); [k.rod((cx_ + q, RIDGE + 1.12, F - 3.4), (cx_ + q, RIDGE + 1.50, F - 3.4), .10, 'pot', 12) for q in (-.28, 0, .28)]
    # ---- the other pavement, kerbs, and ours
    k.box((0, G - .06, F + .72), (27, .12, 1.44), 'flags', 0, 0); k.box((0, G - .06, -5.79), (27, .125, .14), 'kerb', .014, 0); k.box((0, G - .06, -2.10), (27, .125, .14), 'kerb', .014, 0); k.box((0, G - .06, -1.45), (27, .12, 1.16), 'flags', 0, 0)
    with k.node('road'): k.grid([[V(x, G - .10 + .05 * (1 - ((z + 3.95) / 1.8) ** 2), z) for z in np.linspace(-5.72, -2.17, 9)] for x in np.linspace(-13.5, 13.5, 13)], 'tar', 60, flip=True)
    # ---- the street lamp: a concrete post would be newer. This one is iron, from when it was gas
    LX, LZ = 3.35, -6.15
    with k.at(T(LX, 0, LZ)):
        k.lathe([(.0, 3.36), (.034, 3.35), (.036, 2.30), (.050, 2.26), (.040, 2.20), (.052, .95), (.080, .90), (.070, .82), (.098, .30), (.130, .24), (.130, G - .02)], 'post', 14); k.rod((-.24, 3.02, 0), (.24, 3.02, 0), .012, 'post', 8); [k.rod((s * .24, 3.02, 0), (s * .262, 3.02, 0), .020, 'post', 8) for s in (-1, 1)]
        for a in range(4): c, s = np.cos(a * np.pi / 2 + .785), np.sin(a * np.pi / 2 + .785); k.tube([V(c * .10, 3.40, s * .10), V(c * .20, 3.80, s * .20)], .010, 'post', 5)
        k.loft([[V(x, y, z) for x, z in rrect(q, q, .01, 2)][::-1] for y, q in ((3.35, .13), (3.39, .17), (3.41, .16))], 'post', (True, True), 30); k.loft([[V(x, y, z) for x, z in rrect(q, q, .01, 2)][::-1] for y, q in ((3.79, .34), (3.82, .34), (3.96, .16), (4.02, .11), (4.05, .02))], 'post', (True, True), 30)
        with k.node('lamp'): k.loft([[V(x, y, z) for x, z in rrect(q, q, .004, 2)][::-1] for y, q in ((3.41, .145), (3.79, .275))], 'glass', (False, False), 30)
    # ---- your front room, as far as anybody sees it from here
    with k.node('room'), k.fine(.8):
        x0, x1, y0, y1, z0, z1 = -2.2, 1.25, FLOOR, 2.42, F - 3.3, F - .24
        for c, s in ((((x0 + x1) / 2, (y0 + y1) / 2, z0 - .02), (x1 - x0, y1 - y0, .04)), ((x0 - .02, (y0 + y1) / 2, (z0 + z1) / 2), (.04, y1 - y0, z1 - z0)), ((x1 + .02, (y0 + y1) / 2, (z0 + z1) / 2), (.04, y1 - y0, z1 - z0))): k.box(c, s, 'paper', 0, 1)
        k.box(((x0 + x1) / 2, y0 - .02, (z0 + z1) / 2), (x1 - x0, .04, z1 - z0), 'carpet', 0, 0); k.box(((x0 + x1) / 2, y1 + .02, (z0 + z1) / 2), (x1 - x0, .04, z1 - z0), 'ceiling', 0, 0)
        folds(k, FRONT[0] - .16, FRONT[0] + .36, .30, 2.36, F - .30, 'curtain', 6, .030, 0., .30); folds(k, FRONT[1] - .36, FRONT[1] + .16, .30, 2.36, F - .30, 'curtain', 6, .030, 1., -.30); k.rod((FRONT[0] - .22, 2.37, F - .30), (FRONT[1] + .22, 2.37, F - .30), .014, 'brass', 8)
        with k.at(T(-.10, 0, z0)):                                                                         # the chimney breast with a clock, a mirror over it
            k.box((0, 1.15, .12), (1.35, 2.5, .24), 'paper', 0, 1); k.box((0, .98, .30), (1.20, .05, .16), 'dkwood', .008, 0); k.box((0, .50, .25), (1.04, .95, .03), 'dkwood', .006, 0); k.box((0, .32, .27), (.52, .58, .03), 'dark', .004, 0); k.box((0, 1.52, .26), (.80, .56, .03), 'brass', .010, 0); k.box((0, 1.52, .277), (.72, .48, .004), 'mirror', 0, 0); k.box((0, 1.10, .31), (.24, .19, .09), 'dkwood', .02, 0); k.bolt((0, 1.11, .355), (0, 0, 1), .062, 'china'); [k.box((s * .44, 1.075, .30), (.07, .14, .06), 'china', .02, 1) for s in (-1, 1)]
        with k.at(T(-1.55, 0, F - 1.9)): k.box((0, .42, 0), (.72, .22, .70), 'chintz', .06, 0); k.box((0, .72, -.30), (.70, .85, .18), 'chintz', .07, 1); [k.box((s * .36, .45, 0), (.15, .50, .70), 'chintz', .06, 1) for s in (-1, 1)]
        with k.at(T(.88, 0, F - .72)): k.rod((0, .0, 0), (0, 1.52, 0), .014, 'brass', 8); k.lathe([(.0, .04), (.13, .02), (.15, .0)], 'brass', 16)
        for x, y, w, h in ((-1.45, 1.62, .42, .32), (.92, 1.60, .30, .38)): k.box((x, y, z0 + .014), (w, h, .028), 'dkwood', .006, 1); k.box((x, y, z0 + .030), (w - .06, h - .06, .004), 'print', 0, 1)
    with k.node('shade'), k.at(T(.88, 0, F - .72)): k.lathe([(.115, 1.80), (.225, 1.46)], 'shade', 24, 60); k.lathe([(.222, 1.46), (.112, 1.80)], 'shade', 24, 60)
    for n, h in enumerate(UPS):
        with k.node('up%d' % n): folds(k, h[0] + .04, (h[0] + h[1]) / 2 + .01, h[2] - .02, h[3], F - .20, 'drawn', 5, .022, n * 2.); folds(k, (h[0] + h[1]) / 2 - .01, h[1] - .04, h[2] - .02, h[3], F - .21, 'drawn', 5, .022, n * 2. + 1.)
    with k.node('fan'): k.box(((DOOR[0] + DOOR[1]) / 2, DOOR[3] + .20, F - .10), (DOOR[1] - DOOR[0] - .14, .30, .004), 'frost', 0, 0)
    k.box((DOOR[0] + .46, DOOR[3] + .20, F - .092), (.018, .30, .016), 'white', .003, 1)
    # ---- Ruth's own window, from the inside: sill, frame, net curtains, a china dog and a plant
    a, b, y0, y1 = OWN; Z = INW
    with k.fine(1.6):
        for c, s in (((-2.2, 1.3, Z - .10), (2.5, 3.4, .20)), ((2.2, 1.3, Z - .10), (2.5, 3.4, .20)), ((0, .25, Z - .10), (1.9, 1.14, .20)), ((0, 2.56, Z - .10), (1.9, .80, .20))): k.box(c, s, 'ruth', 0, 1)
        k.box((0, y0 - .012, Z + .05), (b - a + .16, .030, .30), 'white', .008, 0)
        for s in (-1, 1): k.box((s * (b + .035), (y0 + y1) / 2, Z + .008), (.075, y1 - y0 + .15, .022), 'white', .005, 1); k.box((s * (b - .030), (y0 + y1) / 2, Z - .085), (.060, y1 - y0, .07), 'white', .005, 1)
        k.box((0, y1 + .037, Z + .008), (b - a + .15, .075, .022), 'white', .005, 0); k.box((0, y1 - .025, Z - .085), (b - a, .05, .07), 'white', .005, 0); k.box((0, y0 + .025, Z - .085), (b - a, .05, .07), 'white', .005, 0); k.box((0, 1.88, Z - .085), (b - a, .045, .05), 'white', .005, 0)
        folds(k, a - .22, a + .30, .30, 2.30, Z + .13, 'ruthcurtain', 6, .032, .4, .42); folds(k, b - .30, b + .22, .30, 2.30, Z + .13, 'ruthcurtain', 6, .032, 1.7, -.42); k.rod((a - .3, 2.31, Z + .13), (b + .3, 2.31, Z + .13), .014, 'brass', 10)
        with k.at(T(.60, y0 + .003, Z + .06) @ R('y', -.5)):                                               # the dog looks out as well
            k.lathe([(.0, .125), (.022, .120), (.034, .085), (.042, .040), (.046, .010), (.044, 0), (.0, 0)], 'china', 18, 60); k.box((0, .148, .012), (.044, .046, .052), 'china', .018, 1); k.box((0, .138, .044), (.022, .020, .026), 'china', .008, 1); [k.box((s * .027, .143, .006), (.012, .042, .026), 'gold', .006, 1) for s in (-1, 1)]; [k.rod((s * .017, .0, .036), (s * .015, .070, .030), .0085, 'china', 8) for s in (-1, 1)]; k.bolt((0, .142, .057), (0, 0, 1), .0055, 'dark')
        with k.at(T(-.62, y0 + .003, Z + .07)):
            k.lathe([(.058, .108), (.066, .110), (.066, .096), (.058, .094), (.044, .0), (.0, .0)], 'pot', 18); k.lathe([(.0, .092), (.056, .092)], 'soil', 14)
            for i in range(26):
                a_ = i * 2.4; l = rs.uniform(.12, .26); q = V(np.cos(a_), 0, np.sin(a_) * .7); P = [V(0, .09, 0) + q * l * t + V(0, .55 * l * t * (1.35 - 1.5 * t), 0) for t in np.linspace(0, 1, 6)]; s = np.cross(q, V(0, 1, 0)); w = (.006, .008, .008, .007, .005, .001); k.grid([[p - s * w_, p + s * w_] for p, w_ in zip(P, w)], 'leaf', 60); k.grid([[p - s * w_, p + s * w_] for p, w_ in zip(P, w)], 'leaf', 60, flip=True)
    at = lambda s: (lambda g: (np.where(np.abs(g.n[:, 0]) > .6, g.w[:, 2], g.w[:, 0]) / s, -g.w[:, 1] / s)); lie = lambda s: (lambda g: (g.w[:, 0] / s, g.w[:, 2] / s))
    mats = dict(brick=courses_of((.400, .175, .115)), brick2=courses_of((.330, .165, .115)), stone=stone((.44, .42, .37), .25, .6), white=paint((.50, .48, .42), .35, (.30, .24, .17), .0, .45, .4, 1., 0.), cream=paint((.46, .42, .30), .4, (.30, .24, .17), .0, .45, .4, 1., 0.), green=paint((.12, .20, .15), .4, (.30, .24, .17), .0, .45, .4, 1., 0.), dark=flat((.012, .013, .016), .10, 0, .2), door=paint((.26, .045, .035), .22, (.30, .24, .17), .0, .30, .3, 1., 0.), door2=paint((.045, .085, .13), .3, (.30, .24, .17), .0, .35, .3, 1., 0.), door3=paint((.06, .07, .06), .3, (.30, .24, .17), .0, .35, .3, 1., 0.),
        brass=brass(), gutter=paint((.05, .055, .055), .4, (.2, .12, .08), .8, .45), slate=shingle((.155, .160, .180), .30, .3), pot=stone((.46, .24, .15), .15, 1.), flags=tiled('cellar_flags_a', lie(2.), .75), kerb=stone((.34, .33, .31), .1, 1.), tar=flat((.045, .046, .050), .30, 0, .3, .3, .003), post=paint((.045, .075, .060), .35, (.2, .12, .08), .7, .4), glass=flat((.80, .72, .56), .3, 0, .1),
        paper=tiled('bedpaper_a', at(1.2)), carpet=tiled('carpet_a', lie(1.)), ceiling=flat((.56, .53, .46), .9), curtain=cloth((.36, .085, .070), 500.), drawn=cloth((.50, .36, .20), 420.), dkwood=wood((.17, .085, .045), (.06, .032, .018), wear=.25, gloss=.40, crack=.1, fine=.8), mirror=flat((.32, .33, .32), .06, .9, .2), china=china((.60, .58, .53), .2), chintz=cloth((.34, .30, .20), 300.), shade=shade_stuff(), print=flat((.20, .22, .16), .5), frost=flat((.62, .55, .38), .3, 0, .2),
        ruth=tiled('bedpaper_a', at(1.2), .7), ruthcurtain=cloth((.20, .24, .17), 500.), gold=flat((.42, .20, .06), .3), leaf=flat((.10, .22, .06), .5, 0, .4), soil=flat((.05, .034, .022), .95))
    k.bake('dark_street', 2048, mats, 40, .02, 2.5, eyes=[(x, y, z) for x in (-.35, 0, .35) for y in (1.1, 1.42, 1.75) for z in (-.30, 0, .3)], away=.12, keep=('up0', 'up1', 'fan', 'lamp', 'shade', 'road'))
if __name__ == '__main__': street()
