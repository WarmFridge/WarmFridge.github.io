#!/usr/bin/env python3
"""What stands and hangs in the two rooms of "No Vacancy", in detail: python3 tools/build_motel_props.py [units fridge room doors phone bath cloths outside shade]
Same frame as no_vacancy.gd: the wall between the rooms is at z = 0, the kitchen in front of it. Sizes follow the boxes in _walls() there. Put in place by episodes/no_vacancy/dressing.gd.
shade (after the others) works out how much light reaches each part of the walls, floors and ceilings past everything that stands in them."""
import json, os, struct, sys
import numpy as np
from hard import *
from hard import _grime, _o
HERE = os.path.dirname(os.path.abspath(__file__)); TALL = 2.35
K = (-1.55, 1.15, .05, 1.60); B = (-1.25, 1.15, -1.45, -.05); DOOR = (.30, 1.02, 2.02)                          # kitchen, bathroom, doorway
KITCHEN = [(x, y, z) for x in (-.80, -.35, .1, .6, 1.0) for y in (.35, 1.0, 1.65, 2.0) for z in (.25, .75, 1.35)]; BATH = [(x, y, z) for x in (-1.05, -.6, -.2, .3, .62) for y in (.35, 1.0, 1.65, 2.05) for z in (-1.25, -.75, -.25)]  # where a head can be

# ---------------------------------------------------------------- the rooms themselves, as something that keeps the light off
def quad(a, b, c, d): a, b, c, d = (np.asarray(q, float) for q in (a, b, c, d)); return [(a, b, c), (a, c, d)]
def pierced(a, b, holes, f):
    """A wall from a to b along the floor, TALL high, with openings (from, to, bottom, top) in it and a niche behind each. f(along, up, how far behind)"""
    t = []; q = lambda u0, u1, v0, v1: t.extend(quad(f(u0, v0, 0), f(u1, v0, 0), f(u1, v1, 0), f(u0, v1, 0)) if u1 > u0 and v1 > v0 else []); u = a
    for h0, h1, y0, y1 in sorted(holes):
        q(u, h0, 0, TALL); q(h0, h1, 0, y0); q(h0, h1, y1, TALL); u = h1; d = .075; t += quad(f(h0, y0, d), f(h1, y0, d), f(h1, y1, d), f(h0, y1, d))
        for x in (h0, h1): t += quad(f(x, y0, 0), f(x, y0, d), f(x, y1, d), f(x, y1, 0))
        for y in (y0, y1): t += quad(f(h0, y, 0), f(h0, y, d), f(h1, y, d), f(h1, y, 0))
    q(u, b, 0, TALL); return t
def shell():
    """Both rooms with their openings. The outside of the front door and of the window is shut, the way between the rooms is open."""
    t = []
    for x0, x1, z0, z1 in (K, B):
        for y in (0, TALL): t += quad((x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1))
        k = z1 > 0; t += pierced(z0, z1, [(.15, .85, 1.15, 1.95)] if k else [], lambda u, y, d: (x0 - d, y, u)) + pierced(z0, z1, [(.74, 1.50, 0, 2.02)] if k else [], lambda u, y, d: (x1 + d, y, u))
        for z in (z0, z1):
            if abs(z) > .1: t += pierced(x0, x1, [], lambda u, y, d: (u, y, z)); continue
            t += quad((x0, 0, z), (DOOR[0], 0, z), (DOOR[0], TALL, z), (x0, TALL, z)) + quad((DOOR[1], 0, z), (x1, 0, z), (x1, TALL, z), (DOOR[1], TALL, z)) + quad((DOOR[0], DOOR[2], z), (DOOR[1], DOOR[2], z), (DOOR[1], TALL, z), (DOOR[0], TALL, z))
    for x in DOOR[:2]: t += quad((x, 0, -.05), (x, 0, .05), (x, DOOR[2], .05), (x, DOOR[2], -.05))
    t += quad((DOOR[0], DOOR[2], -.05), (DOOR[1], DOOR[2], -.05), (DOOR[1], DOOR[2], .05), (DOOR[0], DOOR[2], .05)); return np.array(t)

# ---------------------------------------------------------------- shapes
def rrect(w, h, r, n=4):
    """A rectangle with round corners in the plane, counter-clockwise."""
    r = max(min(r, w / 2 - 1e-4, h / 2 - 1e-4), 1e-4); return np.array([(sx * (w / 2 - r) + r * np.cos(a), sy * (h / 2 - r) + r * np.sin(a)) for sx, sy, a0 in ((1, 1, 0), (-1, 1, np.pi / 2), (-1, -1, np.pi), (1, -1, 1.5 * np.pi)) for a in a0 + np.linspace(0, np.pi / 2, n + 1)])
def slab(k, w, h, r, prof, mat, n=4, back=True, angle=40):
    """A plate with round corners facing z. prof: (how far in from the edge, z) from the back to the front."""
    return k.loft([[V(x, y, z) for x, y in rrect(w - 2 * i, h - 2 * i, r - i * .6, n)] for i, z in prof], mat, (back, True), angle)
def bowl(k, rings, mat, angle=50):
    """rings: (half x, half z, corner, height) from the rim to the bottom, seen from inside."""
    P = [[V(x, y, z) for x, z in rrect(a * 2, b * 2, r, 5)] for a, b, r, y in rings]; P.append(np.repeat(np.array(P[-1]).mean(0)[None], len(P[-1]), 0)); return k.grid(P, mat, angle, True)
def coil(r0, r1, turns, y, n=18): a = np.linspace(0, turns * 2 * np.pi, int(turns * n)); r = np.linspace(r0, r1, len(a)); return np.stack([r * np.cos(a), np.full(len(a), y), r * np.sin(a)], -1)
def crumple(k, at_, size, mat, r, n=12, m=10, rough=.18):
    """A bag, or anything soft that has been dropped."""
    c = r.rand(3) * 9; P = []
    for i in range(m + 1):
        t = i / m * np.pi; ring = []
        for j in range(n): a = j / n * 2 * np.pi; d = V(np.sin(t) * np.cos(a), np.cos(t), np.sin(t) * np.sin(a)); ring.append(V(*at_) + d * size * (1 + rough * 2 * (fbm((d * 1.6 + c)[None], 3)[0] - .5) + rough * .5 * (np.abs(fbm((d * 5 + c)[None], 2)[0] - .5) * 4 - .5)))
        P.append(ring)
    return k.grid(P, mat, 32, True, True)
def panelled(k, W, H, t, holes, mat, inner=None, side=(1, -1), stile=.10, bead=.012, field=.030):
    """A door: stiles, rails and panels with a moulding round each, on the faces in side. Its corner is at the origin, holes are (x0, y0, x1, y1)."""
    xs = sorted({q for h in holes for q in (h[0], h[2])}); lo, hi = xs[0], xs[-1]; inner = inner or mat
    k.box((lo / 2, H / 2, 0), (lo, H, t), mat, .003, 1); k.box(((hi + W) / 2, H / 2, 0), (W - hi, H, t), mat, .003, 1)
    ys = [0.] + sorted({q for h in holes for q in (h[1], h[3])}) + [H]
    for a, b in zip(ys[::2], ys[1::2]): k.box(((lo + hi) / 2, (a + b) / 2, 0), (hi - lo, b - a, t - .0008), mat, .002, 0)
    for i, a in enumerate(xs[1:-1:2]): b = xs[1:-1][2 * i + 1]; k.box(((a + b) / 2, (ys[1] + ys[-2]) / 2, 0), (b - a, ys[-2] - ys[1], t - .0012), mat, .002, 1)
    for x0, y0, x1, y1 in holes:
        w, h = x1 - x0, y1 - y0; k.box(((x0 + x1) / 2, (y0 + y1) / 2, 0), (w + .004, h + .004, t * .30), inner, 0, 1)
        for s in side:
            with k.at(T((x0 + x1) / 2, (y0 + y1) / 2, 0) @ (S(1) if s > 0 else R('y', np.pi))):
                if field: k.loft([[V(x, y, z) for x, y in rrect(w - 2 * i, h - 2 * i, .002, 1)] for i, z in ((bead + .006, t * .14), (bead + .006, t * .17), (bead + .006 + field, t * .17 + .007), (bead + .010 + field, t * .17 + .0075))], inner, (False, True), 25, grain=1)
                k.trim([(-w / 2, -h / 2), (-w / 2, h / 2), (w / 2, h / 2), (w / 2, -h / 2)], [(.0005, t * .10), (.0005, t / 2 + .0015), (-bead * .25, t / 2 + .0025), (-bead * .55, t / 2 - .001), (-bead * .8, t * .5 - .006), (-bead, t * .14)], mat, True, 40)
def hinge(k, h=.075, r=.0055, mat='brass', leaf=.022, n=3):
    """A butt hinge: the knuckle along y, both leaves flat on z = 0."""
    k.rod((0, -h / 2, r * .6), (0, h / 2, r * .6), r, mat, 9, .001); [k.rod((0, y, r * .6), (0, y + .0012, r * .6), r * 1.04, 'gap', 9, .0002) for y in np.linspace(-h / 2, h / 2, n + 1)[1:-1]]; k.rod((0, h / 2, r * .6), (0, h / 2 + .005, r * .6), r * .8, mat, 8)
    for s in (-1, 1): k.box((s * (leaf / 2 + r * .4), 0, .0008), (leaf, h * .94, .0022), mat, .0006, 1); [k.bolt((s * (leaf * .62 + r * .4), y, .0018), (0, 0, 1), .0032, mat) for y in (-h * .32, h * .32)]
def pull(k, w, out, r, mat):
    """A bar handle along y."""
    k.tube(curve([V(0, -w / 2, 0), V(0, -w / 2, out * .55), V(0, -w / 2 + out * .6, out), V(0, 0, out * 1.06), V(0, w / 2 - out * .6, out), V(0, w / 2, out * .55), V(0, w / 2, 0)], 3), r, mat, 8); [k.rod((0, s * w / 2, -.001), (0, s * w / 2, .0035), r * 2.1, mat, 12) for s in (-1, 1)]
def knob(k, r, out, mat='brass', plate=.028):
    """A door knob on its rose, out along z."""
    k.to(R('x', np.pi / 2)); k.lathe([(1e-5, out + r * .52), (r * .45, out + r * .50), (r * .80, out + r * .34), (r, out), (r * .92, out - r * .32), (r * .62, out - r * .58), (r * .42, out - r * .80), (r * .38, .012), (plate * .62, .009), (plate * .94, .0055), (plate, .002), (plate, -.001)], mat, 22, 50)

# ---------------------------------------------------------------- what they are made of
def laminate():
    """The worktop: speckled, ringed, burnt, worn through at the front of the sink. It runs on from piece to piece."""
    burns = [(-.990, .20, .7), (-1.010, .87, .8), (-1.055, .765, .5), (-.985, .41, .6), (-1.30, .83, .7)]; rings = [(-1.035, .205, .041), (-1.19, .885, .038), (-1.45, .79, .043), (-1.02, .72, .036)]
    def hurt(g):
        x, z = g.w[:, 0], g.w[:, 2]; b = np.zeros(len(x))
        for cx, cz, s in burns: b = np.maximum(b, np.exp(-(((x - cx) / (.020 * s)) ** 2 + ((z - cz) / (.0075 * s)) ** 2) ** 1.3))
        w = np.exp(-((x + 1.045) / .030) ** 2) * step(.26, .36, z) * step(.74, .62, z); w = step(.52, .60, w * .8 + .55 * (fbm(g.w * V(40, 40, 26), 4) - .3)); return b, w
    def c(g):
        p, x, z = g.w, g.w[:, 0], g.w[:, 2]; f = fbm(p * 260, 2); s = fbm(p * 150 + 7, 2); a = fbm(p * 7, 5); C = np.tile((.56, .505, .385), (len(p), 1)) * (.86 + .24 * f)[:, None]; C = mix(C, (.27, .19, .11), step(.62, .68, f) * .75); C = mix(C, (.72, .69, .60), step(.64, .69, s) * .6)
        C = mix(C, C * V(.66, .52, .30), step(.35, .9, a) * .8); b, w = hurt(g); C = mix(C, mix(np.tile((.20, .125, .070), (len(p), 1)), (.36, .27, .17), fbm(p * V(300, 300, 40), 2)), w)
        for cx, cz, r in rings: d = np.hypot(x - cx, z - cz) - r; C = mix(C, (.13, .075, .035), np.exp(-(d / .0016) ** 2) * (.35 + .6 * fbm(p * 30, 2)) + .10 * step(.003, -.004, d))
        C = mix(C, (.045, .028, .018), clamp(b * 1.5, 0, 1) * .92); cut = step(.90, .97, 1 - np.abs(noise(p * V(28, 28, 260) + 3) - .5) * 7) * step(.45, .6, fbm(p * 6 + 2, 2)); C = mix(C, (.16, .11, .07), cut * .5); C, r = _grime(g, C, .30 + .30 * step(.4, .8, a) + .45 * w + .15 * cut, 1.); return C, clamp(r, .1, 1), np.zeros(len(p))
    return c, lambda g: -.0011 * hurt(g)[1] - .0008 * hurt(g)[0] + .00012 * fbm(g.w * 260, 2) + .0004 * step(.55, .75, fbm(g.w * 46, 3))
def steel(tone=(.46, .455, .43), scale=.6):
    """Kitchen steel: brushed along the grain, dull, with a tide mark."""
    def c(g): p = _o(g); b = fbm(p * V(420, 420, 16), 2); a = fbm(g.w * 9, 4); C = np.asarray(tone) * (.80 + .22 * b + .20 * a)[:, None]; s = clamp(scale * (step(.48, .75, fbm(g.w * 26 + 5, 4)) + .8 * (1 - g.cav)), 0, 1); C = mix(C, (.34, .27, .17), s * .75); C = mix(C, (.20, .105, .045), step(.66, .75, fbm(g.w * 34 + 8, 3)) * scale); C, r = _grime(g, C, .30 + .22 * b + .35 * s, .8); return C, clamp(r, .12, 1), clamp(.8 - .7 * s, 0, 1)
    return c, lambda g: .00010 * fbm(_o(g) * V(420, 420, 16), 2) + .0010 * fbm(_o(g) * 10, 2)
def china(tone=(.70, .68, .60), age=1., craze=.6):
    """Glazed ware: chalk where water stood, rust where it ran, brown in every joint, fine cracks in the glaze."""
    tone = np.asarray(tone, float)
    def cr(g): p = _o(g); q = p * 34 + .5 * fbm(p * 60, 2)[:, None]; return step(.075, .02, np.abs(noise(q) - .5)) * step(.45, .62, fbm(p * 7 + 3, 3)) * craze
    def c(g):
        p = _o(g); w = g.w; a = fbm(w * 8, 5); C = tone * (.90 + .16 * a)[:, None]; C = mix(C, C * V(.86, .70, .44), age * step(.30, .85, a) * .75); run = step(.55, .80, fbm(w * V(46, 3., 46) + 5, 3)) * step(.45, .1, np.abs(g.n[:, 1])); C = mix(C, (.34, .175, .065), run * age * .72)
        C = mix(C, (.26, .17, .10), cr(g) * .65); sp = step(.70, .77, fbm(w * 58 + 1, 3)); C = mix(C, (.20, .115, .045), sp * age * .7); C, r = _grime(g, C, .13 + .35 * step(.5, .85, a) * age + .3 * run, 1.15 * age, (.075, .050, .028)); return C, clamp(r, .06, 1), np.zeros(len(p))
    return c, lambda g: -.00025 * cr(g) + .0006 * fbm(_o(g) * 13, 2)
def greasy(m, where, tint=(.13, .085, .040), k=.8):
    """The same stuff with a dirty patch on it: where(w) says how dirty each place is."""
    def c(g): C, r, z = m[0](g); d = clamp(where(g.w) * (.45 + 1.1 * fbm(g.w * 22, 4)), 0, 1) * k; return mix(C, tint, d), clamp(r * (1 - .35 * d), .05, 1), z * (1 - d)
    return c, m[1]
def gloss(tone=(.555, .515, .385), chip=.5, under=(.30, .20, .12), first=(.42, .41, .32)):
    """Many coats of gloss paint: brush lines, yellow where hands and smoke have been, runs, a net of cracks, and chips down to the first coat and the wood."""
    tone = np.asarray(tone, float); W_ = wood(under, tuple(np.asarray(under) * .42), grey=.15, crack=.5)
    def m(g): p = _o(g); a = fbm(p * V(17, 17, 9), 5); return a * .62 + .55 * g.edge * chip * 1.5 + .16 * (fbm(p * 70, 3) - .5) + .13 * (chip - .5) + .12 * step(.62, .8, fbm(g.w * 3.1 + 5, 3))
    def net(g): p = _o(g); q = p * V(60, 60, 36) + 1.3 * fbm(p * 40, 2)[:, None]; return step(.034, .008, np.abs(noise(q) - .5)) * step(.56, .74, fbm(g.w * 5 + 2, 4))
    def c(g):
        p = _o(g); b = fbm(p * V(330, 330, 9), 2); a = fbm(g.w * 4.5, 5); C = tone * (.84 + .20 * b + .16 * (fbm(p * 5, 3) - .3))[:, None]; C = mix(C, C * V(.80, .62, .36), step(.38, .80, a) * .85); run = step(.60, .82, fbm(g.w * V(38, 1.6, 38) + 3, 3)) * step(.35, .1, np.abs(g.n[:, 1])); C = mix(C, C * V(.52, .37, .22), run * .75); C = mix(C, C * .30, net(g) * .8)
        k = m(g); w1, w2 = step(.545, .560, k), step(.590, .605, k); C = mix(C, np.asarray(first) * (.75 + .4 * b)[:, None], w1); D, r2, _ = W_[0](g); C = mix(C, D * .8, w2); C = mix(C, C * .45, step(.520, .545, k) * (1 - w1) * .7); C, r = _grime(g, C, .30 + .30 * step(.4, .8, a) + .12 * (b - .5) + .30 * w1, 1.35); return C, clamp(r, .1, 1), np.zeros(len(p))
    def h(g): k = m(g); return .00018 * fbm(_o(g) * V(330, 330, 9), 2) + .0012 * fbm(_o(g) * 9, 2) - .0008 * step(.545, .560, k) - .0007 * step(.590, .605, k) - .0004 * net(g)
    return c, h
def plated(age=.6, tone=(1., .97, .90)):
    """Chrome in a room with nothing to mirror: the ceiling, the dark line of the walls and the floor are painted on by the way each spot faces."""
    M = chrome(age)
    def c(g): C, q, z = M[0](g); y = g.n[:, 1] + .10 * (fbm(g.w * 30, 2) - .5); L = mix(np.full((len(y), 1), .17), np.full((len(y), 1), .50), step(.05, .85, y))[:, 0] + .34 * np.exp(-((y - .34) / .10) ** 2) - .10 * np.exp(-((y - .08) / .09) ** 2) + .10 * np.exp(-((y + .55) / .18) ** 2); w = step(.35, .55, C[:, 1]); return mix(C, np.asarray(tone) * L[:, None], w), np.where(w > .5, .20, q), z * .8
    return c, M[1]
def card(tone=(.40, .29, .175), print_=None):
    tone = np.asarray(tone, float)
    def c(g): p = _o(g); a = fbm(p * 12, 4); C = tone * (.80 + .3 * a + .08 * np.sin(g.q[:, 2] * 1500))[:, None]; C = mix(C, C * .45, step(.6, .8, fbm(p * 8 + 4, 3)) * .8); C, r = _grime(g, C, np.full(len(p), .93), .9); return C, r, np.zeros(len(p))
    return c, lambda g: .0003 * np.sin(g.q[:, 2] * 1500) + .003 * fbm(_o(g) * 16, 2)
def blob(p, c, r): return np.exp(-(((np.asarray(p) - V(*c)) / V(*np.broadcast_to(r, 3))) ** 2).sum(1))
def drawing(W, H, f):
    from PIL import Image, ImageDraw
    im = Image.new('RGB', (W, H)); f(im, ImageDraw.Draw(im)); return im
KITCHENWARE = dict(top=laminate(), steel=steel(), cream=gloss((.60, .435, .170), .55, (.34, .235, .14), (.44, .43, .34)), inside=wood((.24, .175, .115), (.11, .075, .048), grey=.2, crack=.4), gap=flat((.012, .011, .010), .8, 0, .2), alu=tin((.46, .455, .43), .05), chrome=plated(.75), brass=brass(shine=.35), china=china((.66, .62, .50), .7, .3), black=flat((.028, .026, .025), .45, 0, .8))

# ---------------------------------------------------------------- the worktop, the cupboards under it, the sink, and all that is on them
def units():
    k = Kit(); r = np.random.RandomState(3); FR = lambda x, y, z: T(x, y, z) @ R('y', np.pi / 2)                       # facing the room: local x runs to the bathroom wall, z into the room
    X0, X1, Z0, Z1 = -1.549, -.972, .051, .998; hx, hz, a, b = -1.26, .50, .170, .230                                   # hollow: middle and half sizes
    # the top: a front with a metal edge, the back and both ends, all one piece to look at
    k.box(((hx + a + X1 - .003) / 2, .8805, (Z0 + Z1) / 2), (X1 - .003 - hx - a, .039, Z1 - Z0), 'top', .0008, 2); k.box(((X0 + hx - a) / 2, .8805, (Z0 + Z1) / 2), (hx - a - X0, .039, Z1 - Z0), 'top', .0008, 2)
    for z0, z1 in ((Z0, hz - b), (hz + b, Z1)): k.box((hx, .8805, (z0 + z1) / 2), (a * 2, .039, z1 - z0), 'top', 0, 0)
    P = [(0, .8995), (.0018, .9012), (.0042, .9005), (.0052, .896), (.0040, .8935), (.0052, .891), (.0040, .8885), (.0052, .886), (.0040, .8835), (.0052, .881), (.0045, .866), (.0010, .8625), (-.004, .8625), (-.004, .8995)]
    k.loft([[V(X1 - .0035 + u, y, z) for u, y in P] for z in (Z0 + .001, .34, .67, Z1 - .001)], 'alu', (True, True), 35, grain=2); [k.bolt((X1 + .001, .8735, z), (1, 0, 0), .0042, 'chrome') for z in (.12, .36, .60, .84)]
    k.box((X0 + .004, .904, (Z0 + Z1) / 2), (.007, .008, Z1 - Z0), 'mould', .002, 2); k.box(((X0 + X1) / 2, .904, Z0 + .004), (X1 - X0, .008, .007), 'mould', .002, 0)                                    # black silicone along the walls
    # the sink: a pressed bowl with a rolled rim, a drain, water that will not go down (that is in the scene)
    with k.at(T(hx, 0, hz)), k.fine(1.3):
        bowl(k, ((a + .016, b + .016, .030, .9002), (a + .016, b + .016, .030, .9028), (a + .010, b + .010, .028, .9040), (a + .002, b + .002, .026, .9032), (a - .004, b - .004, .026, .8995), (a - .008, b - .008, .030, .888), (a - .012, b - .012, .036, .80), (a - .016, b - .016, .044, .735), (a - .026, b - .026, .050, .713), (a - .050, b - .050, .060, .7035), (.055, .055, .054, .7015), (.034, .034, .033, .700)), 'sink', 55)
        for q in np.arange(9) / 9 * 6.283: k.rod((.024 * np.cos(q), .7015, .024 * np.sin(q)), (.008 * np.cos(q), .7015, .008 * np.sin(q)), .0022, 'chrome', 5)
    # washing up, some weeks old
    food = 'plate'
    with k.at(T(hx, 0, hz)), k.fine(1.4):
        prof = [(.0, .0035), (.052, .0035), (.060, .0050), (.070, .0100), (.104, .0190), (.107, .0195), (.1085, .0180), (.106, .0160), (.072, .0070), (.060, .0010), (.046, .0), (.0, .0008)]
        for i, (x, z, y, rx, rz, s) in enumerate(((-.035, -.095, .716, .05, .02, 1.), (-.028, -.090, .727, .04, -.05, 1.), (-.040, -.100, .738, -.04, .06, .98), (-.030, -.085, .751, .10, .03, .86), (.055, -.045, .790, -.62, .55, 1.), (.075, .000, .800, -.70, .62, .84))):
            with k.at(T(x, y, z) @ R('x', rx) @ R('z', rz) @ R('y', r.rand() * 6) @ S(s)): k.lathe(prof, food, 30, 40)
        with k.at(T(-.045, .728, .105) @ R('y', .5) @ R('x', .10)):                                                       # a saucepan with something in it, a lid of skin on that
            k.lathe([(.0, .046), (.030, .047), (.066, .045), (.0735, .043), (.0745, .088), (.0765, .0925), (.0800, .0920), (.0800, .0890), (.0770, .0860), (.0765, .012), (.070, .001), (.0, .0)], 'pan', 26, 35); k.lathe([(.0, .0535), (.020, .0525), (.045, .0545), (.066, .0515), (.0735, .0500)], 'soup', 20, 60, lambda p: p + V(0, 1, 0) * (.006 * (fbm(p * 60, 3) - .5))[:, None])
            k.tube(curve([V(.076, .080, 0), V(.105, .090, 0), V(.150, .098, 0), V(.215, .100, 0)], 3), [.006, .006, .0065, .008, .0095, .0105, .011, .0105, .0085, .006], 'black', 8, flat=.7)
        with k.at(T(.085, .741, .130) @ R('z', 1.15) @ R('y', .3)): mug(k, 'mug1')
        with k.at(T(.020, .748, .015) @ R('x', 1.0) @ R('z', -.6)): k.lathe([(.0320, .100), (.0332, .1005), (.0338, .0985), (.0290, .004), (.0270, .0), (.0, .0)], 'tumbler', 18, 40); k.lathe([(.0315, .099), (.0262, .007), (.0, .006)][::-1], 'tumbler', 18, 40)
        for j, (p0, p1) in enumerate((((-.12, .765, .06), (.05, .862, .17)), ((.04, .772, .06), (-.02, .885, -.14)), ((.10, .760, -.10), (.13, .872, .02)))): cutlery(k, V(*p0), V(*p1), j)
    with k.at(T(-1.485, .900, .5) @ R('y', np.pi / 2)), k.fine(1.5): mixer(k)
    with k.at(T(-1.462, .9, .695) @ R('y', 1.2)): bottle(k, .030, .165, 'soap', 'soapcap')
    with k.at(T(-1.475, .900, .30) @ R('y', .4)): k.box((0, .011, 0), (.078, .022, .052), 'sponge', .006, 0, R('z', .04)); k.box((0, .0235, 0), (.078, .005, .052), 'scour', .002, 0, R('z', .04))
    # ---- a two-ring cooker on the end by the wall, a pan on it, its lead to the socket
    with k.at(T(-1.318, .901, .163)):
        w, d = .355, .185; k.loft([[V(x, y, z) for x, z in rrect(w - 2 * i, d - 2 * i, .014, 3)] for i, y in ((.004, .010), (.0, .012), (.0, .052), (.002, .058), (.007, .0605), (.012, .0600))], 'stove', (True, True), 35); [k.rod((sx * .155, 0, sz * .070), (sx * .155, .012, sz * .070), .010, 'black', 10) for sx in (-1, 1) for sz in (-1, 1)]
        for x, R_ in ((-.088, .070), (.088, .078)):
            with k.at(T(x, .0600, -.004)): k.lathe([(R_ + .010, .0005), (R_ + .008, .0035), (R_ + .002, .0040), (R_ - .002, .0010), (R_ * .5, -.0010), (.0, -.0010)], 'drip', 30, 40); k.tube(coil(.014, R_ - .004, 3.6, .0068, 20), .0042, 'ringc', 7, up=(0, 1, 0)); [k.box((.5 * R_ * np.cos(q), .0025, .5 * R_ * np.sin(q)), (R_ * .9, .0030, .003), 'chrome', .0005, 0, R('y', -q)) for q in (.4, 2.5, 4.6)]
        for x in (-.120, .015):
            with k.at(T(x, .032, d / 2) @ R('x', np.pi / 2)): k.lathe([(.0, .021), (.0125, .021), (.0150, .0185), (.0165, .004), (.0190, .002), (.0200, .0)], 'black', 18, 35); k.box((0, .0215, .004), (.0030, .002, .018), 'cream_', .0004)
        with k.at(T(.115, .034, d / 2) @ R('x', np.pi / 2)): k.lathe([(.0, .0070), (.0045, .0060), (.0060, .0030), (.0075, .0015), (.0085, .0)], 'redlamp', 12, 50)
        with k.at(T(-.088, .0705, -.002) @ R('y', -1.15)):                                                                 # frying pan
            k.lathe([(.0, .0040), (.060, .0036), (.0755, .0060), (.0870, .0290), (.0900, .0325), (.0925, .0320), (.0915, .0290), (.0790, .0030), (.0740, .0), (.0, .0)], 'cast', 32, 35); k.lathe([(.0, .0090), (.030, .0078), (.055, .0086), (.0765, .0083)], 'fat', 24, 70, lambda p: p + V(0, 1, 0) * (.004 * (fbm(p * 70, 3) - .5))[:, None])
            k.tube(curve([V(.090, .026, 0), V(.115, .036, 0), V(.165, .046, 0), V(.215, .047, 0)], 3), [.0085, .0075, .007, .0072, .0085, .0095, .010, .0098, .008, .005], 'cast', 8, flat=.55); k.box((-.02, .0095, .015), (.050, .006, .020), 'crust', .003, 0, R('y', .7)); k.box((.028, .0095, -.026), (.022, .005, .018), 'crust', .0025, 0, R('y', .2))
    with k.at(T(-1.085, 1.075, Z0)): slab(k, .086, .086, .008, ((0, 0), (0, .006), (.003, .0085)), 'switch'); [k.box((x, y, .0086), (w_, h_, .001), 'gap', 0) for x, y, w_, h_ in ((-.011, -.004, .0065, .0022), (.011, -.004, .0065, .0022), (0, .012, .0030, .0065))]; k.box((0, .002, .020), (.040, .044, .026), 'black', .007); k.tube(curve([V(0, -.018, .024), V(-.004, -.055, .032), V(-.020, -.110, .030), V(-.040, -.158, .022), V(-.085, -.166, .030), V(-.110, -.150, .040)], 4), .0035, 'black', 6)
    # ---- what is under the top: frame, plinth, a drawer, one door that shuts and one that does not
    fx = -1.000; k.box((X0 + .27, .05, (Z0 + Z1) / 2), (.49, .098, Z1 - Z0 - .004), 'kick', .002, 2); k.box(((X0 + fx) / 2 - .01, .112, (Z0 + Z1) / 2), (fx - X0 - .02, .020, Z1 - Z0 - .01), 'inside', .001, 2)
    for z, h_ in ((Z0 + .010, .745), (.528, .575), (Z1 - .010, .745)): k.box(((X0 + fx) / 2 - .012, .1135 + h_ / 2, z), (fx - X0 - .024, h_, .017), 'inside' if z == .528 else 'cream', .001, 1); k.box((fx - .010, .480, z), (.020, .760, .028), 'cream', .002, 1)
    for y in (.848, .108): k.box((fx - .010, y, (Z0 + Z1) / 2), (.020, .026, Z1 - Z0 - .004), 'cream', .002, 2)
    k.box((fx - .010, .700, .29), (.020, .018, .46), 'cream', .002, 2); k.box((X0 + .010, .48, .76), (.008, .74, .46), 'inside', 0, 1)
    with k.at(FR(fx + .001, .7745, .290)):                                                                                   # the drawer
        slab(k, .452, .128, .004, ((0, 0), (0, .013), (.004, .0175), (.010, .0185)), 'cream', 2); k.trim([(-.196, -.036), (-.196, .036), (.196, .036), (.196, -.036)], [(-.003, .0185), (-.0015, .0208), (.0015, .0208), (.003, .0185)], 'cream', True, 40); k.to(R('z', np.pi / 2)); k.to(T(0, 0, .0185)); pull(k, .094, .0150, .0042, 'chrome')
    def leaf(w, h): panelled(k, w, h, .019, [(.060, .062, w - .060, h - .062)], 'cream', None, (1,), bead=.011, field=.022)
    with k.at(FR(fx + .0108, .1145, .516)): leaf(.452, .568); [hh(k, .0098, y) for y in (.075, .495)]; k.to(T(.418, .395, .0095)); pull(k, .094, .0150, .0042, 'chrome')
    with k.at(T(fx + .008, .1145, .534) @ R('y', .42) @ T(0, 0, .0) @ R('y', np.pi / 2) @ T(-.452, 0, 0)):                    # stands open, as it did
        panelled(k, .452, .728, .019, [(.060, .062, .392, .666)], 'cream', None, (1, -1), bead=.011, field=.022)
        with k.at(T(.452, 0, 0) @ S(-1, 1, 1)): [hh(k, .0098, y) for y in (.085, .645)]
        k.to(T(.034, .520, .0095)); pull(k, .094, .0150, .0042, 'chrome')
    # inside that: the waste pipe with a rag round it, bleach, a trap that has filled up, dirt
    k.tube(curve([V(hx, .70, hz + .06), V(hx, .56, .60), V(hx, .47, .62), V(hx + .02, .43, .66), V(hx + .03, .47, .70), V(hx + .02, .52, .74), V(hx - .10, .53, .80), V(X0 + .02, .53, .82)], 4), .0205, 'pipe', 10); [k.rod((hx, y, .605), (hx, y + .022, .605), .028, 'pipe', 8) for y in (.555, .60)]
    k.loft([[V(hx + .010 + .036 * np.cos(q) * s, y, .608 + .036 * np.sin(q) * s) for q in np.arange(10) / 10 * 6.283] for y, s in ((.50, .7), (.51, 1.), (.53, 1.05), (.55, .9), (.56, .7))], 'rag', (True, True), 60); k.tube(curve([V(hx + .04, .53, .62), V(hx + .06, .47, .63), V(hx + .055, .40, .625)], 3), [.012, .013, .014, .013, .010, .008, .004], 'rag', 6, flat=.4)
    with k.at(T(-1.09, .122, .85) @ R('y', .9)): bottle(k, .040, .235, 'bleach', 'soapcap')
    with k.at(T(-1.12, .122, .72) @ R('y', .3)): k.loft([[V(x, y, z) for y, z in ((0, -.045), (0, .045), (.012, .045), (.045, .004), (.045, -.004), (.012, -.045))] for x in (-.055, .055)], 'trap', (False, False), 20)
    with k.at(T(-1.32, .122, .88)): k.lathe([(.0, .15), (.055, .15), (.062, .142), (.062, .006), (.058, .0), (.0, .0)], 'paintcan', 20); k.lathe([(.0, .152), (.064, .152), (.066, .146), (.064, .142)], 'steel', 20)
    # ---- on the worktop beside the fridge: tea and coffee, a cup (the upturned glass is the scene's)
    for x, z, h_, rad, m, yaw in ((-1.440, .928, .128, .0385, 'tea', .6), (-1.355, .952, .112, .0350, 'coffee', 1.0)):
        with k.at(T(x, .901, z) @ R('y', yaw)): canister(k, rad, h_, m)
    with k.at(T(-1.268, .901, .955) @ R('y', 2.4)): mug(k, 'mug2')
    # ---- a shelf over the cooker, no deeper than a hand is wide
    y = 1.500; k.box((-1.005, y, Z0 + .054), (.80, .020, .108), 'shelf', .003, 0); k.box((-1.005, y - .036, Z0 + .008), (.78, .052, .014), 'shelf', .002, 0)
    for x in (-1.33, -.68): k.prism([(0, 0), (.088, 0), (.080, -.018), (.030, -.040), (.016, -.092), (0, -.100)], .016, 'shelf', .002, 40, 1); [k.parts[-1].update(v=put(T(x, y - .010, Z0) @ R('y', -np.pi / 2), k.parts[-1]['v']))]
    at = lambda x, turn=0.: T(x, y + .010, Z0 + .056) @ R('y', turn)
    with k.at(at(-1.335, .15)): k.box((0, .098, 0), (.140, .196, .052), 'flakes', .0015, 1); k.box((.045, .200, .012), (.046, .003, .050), 'flakes_', .0005, 0, R('z', .5))
    with k.at(at(-1.215, .4)): canister(k, .036, .098, 'cocoa')
    with k.at(at(-1.130)): k.lathe([(.0, .118), (.026, .118), (.0285, .114), (.0285, .098), (.0265, .096), (.0265, .092), (.0390, .080), (.0405, .072), (.0405, .006), (.037, .0), (.0, .0)], 'jar', 22, 45); k.lathe([(.0, .1195), (.029, .1195), (.031, .1165), (.031, .1010), (.0290, .100)], 'jarlid', 22, 40)
    with k.at(at(-1.030, .2)): k.lathe([(.0, .112), (.0330, .112), (.0335, .1125), (.0350, .1125), (.0350, .110), (.0335, .108), (.0335, .004), (.0350, .002), (.0350, .0), (.0, .0)], 'soup1', 24, 35)
    with k.at(at(-.950, -.3)): k.lathe([(.0, .112), (.0330, .112), (.0335, .1125), (.0350, .1125), (.0350, .110), (.0335, .108), (.0335, .004), (.0350, .002), (.0350, .0), (.0, .0)], 'soup2', 24, 35)
    with k.at(at(-.950, .5) @ T(.002, .1130, -.004)): k.lathe([(.0, .112), (.0330, .112), (.0335, .1125), (.0350, .1125), (.0350, .110), (.0335, .108), (.0335, .004), (.0350, .002), (.0350, .0), (.0, .0)], 'soup1', 24, 35)
    with k.at(at(-.868) @ T(0, .034, 0) @ R('x', np.pi / 2 - .1) @ R('z', .2)): k.lathe([(.0, .040), (.033, .040), (.0335, .041), (.035, .041), (.035, -.041), (.0335, -.041), (.033, -.040), (.0, -.040)], 'soup2', 24, 35)
    with k.at(at(-.735, .1)):                                                                                               # an alarm clock with one foot
        k.to(T(0, .052, 0)); k.prism([(.038 * np.cos(q), .038 * np.sin(q)) for q in np.arange(28) / 28 * 6.2832], .047, 'dial', 0, 50, 1); k.to(R('x', np.pi / 2)); k.lathe([(.0370, .0245), (.0400, .0270), (.0435, .0250), (.0445, .0180), (.0440, -.018), (.0400, -.023), (.0, -.024)], 'clock', 28, 45); k.box((.006, .0245, -.010), (.0022, .001, .026), 'gap', 0, 2, R('y', -.5)); k.box((-.008, .0242, .004), (.0028, .001, .018), 'gap', 0, 2, R('y', 1.2)); [k.rod((s * .028, 0, .032), (s * .036, 0, .054), .0035, 'clock', 8) for s in (-1, 1)]
    for i, (x, m, t) in enumerate(((-1.22, 'mug2', .5), (-1.10, 'mug1', -.4), (-.86, 'mug2', .3))):                          # mugs on hooks underneath
        k.tube(curve([V(x, y - .010, Z0 + .062), V(x, y - .026, Z0 + .062), V(x + .010, y - .034, Z0 + .062), V(x + .017, y - .026, Z0 + .062)], 3), .0018, 'brass', 5)
        with k.at(T(x + .010, y - .032, Z0 + .062) @ R('y', t * .4) @ R('z', .12 * t) @ R('z', np.pi / 2) @ T(-.0645, -.045, 0)): mug(k, m)
    where = lambda w: .9 * blob(w, (-.98, .60, .13), (.10, .14, .07)) + .9 * blob(w, (-.98, .775, .29), (.06, .05, .10)) + .8 * blob(w, (-.90, .60, .88), (.12, .15, .09)) + .55 * step(.24, .10, w[:, 1])
    k.bake('motel_units', 2048, {**KITCHENWARE, 'cream': greasy(KITCHENWARE['cream'], where), 'sink': greasy(steel(scale=.9), lambda w: step(.775, .745, w[:, 1]) + .8 * np.exp(-((w[:, 1] - .770) / .010) ** 2), (.12, .085, .040)), 'mould': flat((.055, .052, .040), .8, 0, 1., .5, .002), 'shelf': flaky((.42, .33, .20), wood((.30, .21, .13), (.13, .085, .05), grey=.2), .28), 'kick': flat((.060, .050, .040), .85, 0, 1., .5),
        'plate': china((.70, .66, .54), .55, .2), 'pan': enamel((.36, .10, .06), .55), 'soup': flat((.17, .115, .050), .30, 0, .4, .8, .003), 'tumbler': flat((.33, .36, .33), .12, 0, .8, .4), 'mug1': china((.24, .34, .35), .35, .1), 'mug2': china((.52, .30, .14), .35, .1), 'soap': image((512, 256, soap), .30, .5), 'soapcap': flat((.62, .56, .42), .4, 0, .9), 'sponge': flat((.50, .40, .13), .95, 0, 1., .9, .006), 'scour': flat((.12, .18, .09), .98, 0, 1., .6, .004),
        'stove': greasy(enamel((.58, .55, .44), .55), lambda w: 1.1 * step(.948, .962, w[:, 1]) + .5), 'drip': steel((.30, .25, .19), 1.), 'ringc': iron((.075, .066, .060), .45), 'cream_': flat((.7, .66, .52), .5), 'redlamp': flat((.40, .045, .030), .2, 0, .4), 'cast': iron((.040, .038, .037), .15), 'fat': flat((.50, .42, .25), .38, 0, .5, .9, .003), 'crust': flat((.10, .055, .028), .7, 0, .8, .5, .004), 'switch': flat((.58, .53, .38), .35, 0, 1.2, .2),
        'pipe': flat((.44, .42, .36), .45, 0, 1.3, .5), 'rag': cloth((.30, .27, .22)), 'bleach': image((512, 256, bleach), .4, .6), 'trap': image((256, 256, trapbox), .8, .6), 'paintcan': paint((.40, .39, .33), .5), 'tea': image((640, 300, lambda im, d: tinprint(im, d, (112, 30, 20), (222, 190, 120), 'TEA')), .32, .8, .1), 'coffee': image((640, 300, lambda im, d: tinprint(im, d, (30, 62, 44), (222, 190, 120), 'COFFEE')), .32, .8, .1), 'cocoa': image((640, 300, lambda im, d: tinprint(im, d, (70, 38, 22), (226, 170, 74), 'COCOA')), .35, .8, .1),
        'flakes': image((300, 420, flakes), .55, .7), 'flakes_': card((.45, .40, .30)), 'jar': flat((.33, .20, .085), .12, 0, .8, .35), 'jarlid': paint((.50, .12, .07), .6), 'soup1': image((640, 256, lambda im, d: soup(im, d, (176, 34, 24), 'TOMATO')), .35, .55, .1), 'soup2': image((640, 256, lambda im, d: soup(im, d, (38, 84, 52), 'PEA')), .35, .65, .1), 'dial': image((128, 128, dial), .25, .5), 'clock': paint((.42, .47, .36), .5, gloss=.3)}, 40, .008, .30, eyes=KITCHEN, away=.3, walls=shell())
def hh(k, z, y):
    """A small surface hinge: half on the door (towards -x from 0.452) and half on the frame."""
    with k.at(T(.4535, y, z)): hinge(k, .052, .0040, 'brass', .017)
def mug(k, mat):
    k.lathe([(.0, .0045), (.0345, .0045), (.0365, .010), (.0372, .0860), (.0382, .0880), (.0402, .0875), (.0408, .0850), (.0405, .010), (.0385, .003), (.035, .0), (.0, .0)], mat, 24, 45); k.tube(curve([V(.0395, .070, 0), V(.056, .073, 0), V(.066, .060, 0), V(.0645, .040, 0), V(.054, .024, 0), V(.0395, .020, 0)], 3), .0048, mat, 7, flat=1.25)
def canister(k, rad, h, mat):
    k.lathe([(rad - .001, h - .016), (rad - .001, .004)], mat, 28, 40); k.lathe([(rad - .001, .004), (rad + .0008, .0030), (rad + .0008, .0008), (rad - .002, .0), (.0, .0)], 'steel', 28, 35); k.lathe([(.0, h + .001), (rad * .55, h + .001), (rad * .60, h - .0005), (rad * .93, h - .0005), (rad + .0005, h - .002), (rad + .0018, h - .005), (rad + .0018, h - .017), (rad + .0008, h - .018)], 'steel', 28, 35)
def bottle(k, rad, h, label, cap):
    k.loft([[V(rad * s * np.sign(np.cos(q)) * abs(np.cos(q)) ** .8, y * h, rad * .70 * s2 * np.sign(np.sin(q)) * abs(np.sin(q)) ** .8) for q in np.arange(20) / 20 * 6.283] for y, s, s2 in ((0, .90, .85), (.015, .98, .96), (.05, 1., 1.), (.62, 1., 1.), (.72, .93, .97), (.80, .72, .84), (.86, .42, .60), (.88, .33, .47), (.93, .33, .47))], label, (True, True), 50, grain=1); k.lathe([(.0, h * 1.02), (rad * .30, h * 1.02), (rad * .40, h * 1.0), (rad * .44, h * .90), (rad * .40, h * .895)], cap, 14, 40)
def cutlery(k, a, b, kind):
    with k.at(look(a, b - a)):
        L = np.linalg.norm(b - a); k.loft([[V(w * x, t * y + z_, z * L) for x, y in ((-1, 0), (0, 1), (1, 0), (0, -1))] for z, w, t, z_ in ((0, .0085, .0018, .004), (.12, .0100, .0018, .003), (.35, .0060, .0020, 0), (.62, .0040, .0026, 0), (.70, .0045, .0024, .001))], 'chrome', (True, True), 60)
        if kind == 1: k.loft([[V(w * x, t * y + z_, z * L) for x, y in ((-1, 0), (0, 1), (1, 0), (0, -1))] for z, w, t, z_ in ((.70, .0045, .0024, .001), (.75, .0115, .0022, -.002), (.88, .0165, .0020, -.004), (.97, .0120, .0018, .000), (1., .002, .001, .002))], 'chrome', (True, True), 60)
        else: k.box((0, .001, .755 * L), (.021, .0022, .050 * L * 5), 'chrome', .0009, 2); [k.box((x, .002, .94 * L), (.0026, .0018, .16 * L), 'chrome', .0006, 2) for x in (-.0088, -.0030, .0030, .0088)]
def mixer(k):
    """The kitchen tap: at the origin, its spout to +z."""
    k.loft([[V(x, y, z) for x, z in rrect(.150 - 2 * i, .046 - 2 * i, .022, 5)] for i, y in ((0, .0), (.0, .006), (.003, .0095), (.010, .0110))], 'chrome', (True, True), 40)
    k.lathe([(.0, .068), (.010, .067), (.0135, .062), (.0135, .052), (.0155, .050), (.0160, .034), (.0185, .028), (.0210, .012), (.0225, .010)], 'chrome', 20, 40); k.tube(curve([V(0, .060, 0), V(0, .135, .0), V(0, .185, .012), V(0, .212, .045), V(0, .213, .085), V(0, .190, .126), V(0, .158, .146)], 4), .0092, 'chrome', 14); k.tube([V(0, .163, .1445), V(0, .148, .1505)], .0118, 'chrome', 14)
    for s in (-1, 1):
        with k.at(T(s * .052, .010, 0) @ R('z', -s * .10)): k.lathe([(.0, .0520), (.0105, .0515), (.0115, .0480), (.0100, .0460), (.0130, .0400), (.0130, .0330), (.0090, .0310), (.0085, .022), (.0140, .012), (.0165, .0), ], 'chrome', 18, 40); [k.tube([d * .006 + V(0, .0365, 0), d * .018 + V(0, .0365, 0), d * .026 + V(0, .0365, 0), d * .0305 + V(0, .0365, 0)], [.0048, .0042, .0066, .0030], 'chrome', 8) for d in (V(np.cos(q + s), 0, np.sin(q + s)) for q in np.arange(4) * np.pi / 2)]
# ---------------------------------------------------------------- the fridge, with what has been put on top of it, and the bin in the corner
def fridge():
    k = Kit(); r = np.random.RandomState(8); F = T(-.9985, 0, 1.297) @ R('y', np.pi / 2); W_, D = .568, .545                                                          # its front faces +x
    with k.at(F):
        ring = lambda i, y: [V(x, y, z - D / 2) for x, z in rrect(W_ - 2 * i, D - 2 * i, .030, 4)]; k.loft([ring(.004, .075), ring(0, .080), ring(0, 1.505), ring(.002, 1.525), ring(.008, 1.541), ring(.018, 1.551), ring(.034, 1.556)], 'shell', (True, True), 50, grain=1)
        k.box((0, .040, -D / 2 - .02), (W_ - .06, .078, D - .06), 'dark', .004, 0); k.box((0, .046, -.006), (W_ - .020, .066, .010), 'shell', .003, 0); [k.box((x, .046, .0005), (.0075, .040, .004), 'dark', .001, 1) for x in np.linspace(-.20, .20, 17)]
        for y0, y1, sc in ((.086, 1.086, 1.), (1.100, 1.542, .45)):                                                                                        # two doors: a black seal, then the pressed front, swelling a little
            h = y1 - y0; k.box((0, (y0 + y1) / 2, .0035), (W_ - .024, h - .020, .010), 'seal', .003, 1)
            with k.at(T(0, (y0 + y1) / 2, .008)):
                n = 9; prof = ((.004, .0), (.0, .004), (.0, .022), (.0025, .030), (.008, .0355), (.018, .0385)); k.loft([[V(x, y, z) for x, y in rrect(W_ - 2 * i, h - 2 * i, .032 - i * .6, 5)] for i, z in prof], 'door', (True, False), 45, grain=1)
                X = np.linspace(-1, 1, n); E = rrect(W_ - .036, h - .036, .021, 5); rings = [[V(x * q, y * q, .0385 + .0085 * (1 - q ** 2)) for x, y in E] for q in (1, .93, .80, .6, .35)]; k.loft(rings, 'door', (False, True), 60, grain=1)
        # handles on the side by the worktop, hinges on the other, a badge, a lock that has gone
        for y, L in ((1.232, .150), (.960, .190)):
            with k.at(T(W_ / 2 - .044, y, .0400)): k.loft([[V(x * w, L * t, z) for x, z in ((-1, 0), (-1, o * .6), (-.55, o), (.55, o), (1, o * .6), (1, 0))] for t, w, o in ((-.5, .0100, .004), (-.485, .0125, .014), (-.40, .0125, .026), (0, .0115, .030), (.40, .0125, .026), (.485, .0125, .014), (.5, .0100, .004))], 'chrome', (True, True), 40); k.box((0, 0, .0135), (.0125, L * .70, .018), 'dark', .002, 1); [k.box((0, s * L * .56, .0025), (.024, .030, .006), 'chrome', .002, 1) for s in (-1, 1)]
        for y in (1.545, 1.093, .083): k.box((-W_ / 2 + .030, y, .018), (.044, .010 if y != 1.093 else .013, .036), 'chrome', .002, 0); k.rod((-W_ / 2 + .018, y - .012, .024), (-W_ / 2 + .018, y + .012, .024), .0055, 'chrome', 8)
        with k.at(T(-.130, 1.430, .0445) @ R('z', .02)): slab(k, .150, .030, .008, ((0, 0), (0, .0022), (.0015, .0034)), 'badge', 3); k.parts[-1]['den'] = 2.2
        # what is stuck to it
        with k.at(T(.020, .805, .0545) @ R('z', -.05)): sheet(k, .112, .158, 'menu', .003, r)
        with k.at(T(-.105, .870, .0540) @ R('z', .07)): sheet(k, .086, .104, 'photo', .0022, r)
        with k.at(T(-.020, .640, .0545) @ R('z', .03)): sheet(k, .110, .080, 'note', .004, r)
        for x, y, m in ((.012, .876, 'mag1'), (-.106, .914, 'mag2'), (-.014, .674, 'mag1'), (.120, .925, 'mag3'), (.150, 1.330, 'mag2')):
            with k.at(T(x, y, .0545) @ R('x', np.pi / 2)): k.lathe([(.0, .0085), (.0070, .0080), (.0098, .0055), (.0105, .0015), (.0105, .0)], m, 16, 50)
    # ---- on top: a carton of somebody's things with one flap up, two telephone books, a small wireless
    y0 = 1.556
    with k.at(T(-1.330, y0, 1.390) @ R('y', .16)):
        w, h, d = .300, .185, .270; t = .004
        for sx in (-1, 1): k.box((sx * w / 2, h / 2, 0), (t, h, d), 'carton', .001, 1)
        for sz in (-1, 1): k.box((0, h / 2, sz * d / 2), (w, h, t), 'carton', .001, 1)
        k.box((0, .010, 0), (w, t, d), 'carton', .001, 0); k.box((.062, h + .058, -d / 2 - .012), (w * .55, .118, t), 'carton', .001, 0, R('x', -.20)); k.box((w / 2 + .046, h - .030, .01), (t, .112, d * .96), 'carton', .001, 2, R('z', .85)); k.box((-w / 2 - .020, h + .050, 0), (t, .110, d * .95), 'carton', .001, 2, R('z', .35)); k.box((.0, h * .55, d / 2 + .0028), (w * .92, .046, .0012), 'tape', .0003, 0)
        crumple(k, (-.055, h - .035, .030), V(.080, .055, .085), 'towelw', r, 14, 10, .22)
        with k.at(T(.070, h - .030, -.050) @ R('z', -.5) @ R('x', .3)): k.box((0, 0, 0), (.090, .135, .028), 'book', .002, 1); k.box((.002, 0, 0), (.0905, .131, .022), 'pages', .001, 1)
        with k.at(T(.060, h - .060, .070) @ R('z', .55)): k.lathe([(.0, .115), (.011, .115), (.0115, .095), (.010, .092), (.010, .070), (.027, .045), (.029, .036), (.029, -.06), (.0, -.06)], 'medicine', 16, 45)
    with k.at(T(-1.125, y0, 1.165) @ R('y', .10)):
        for i, (yw, m) in enumerate(((.0, 'phonebook'), (.13, 'phonebook'))):
            with k.at(T(0, .021 + i * .040, 0) @ R('y', yw)): k.box((0, 0, 0), (.205, .032, .262), 'pages', .002, 2); k.box((0, .0175, 0), (.212, .003, .270), m, .001, 2); k.box((0, -.0175, 0), (.212, .003, .270), m, .001, 2); k.box((-.105, 0, 0), (.004, .036, .270), m, .001, 2)
        with k.at(T(.005, .0835, .010) @ R('y', np.pi / 2 - .35)):                                                       # the wireless, its front to the room
            k.box((0, .060, 0), (.185, .118, .062), 'bakelite', .012, 0); k.box((-.028, .058, .0305), (.106, .080, .004), 'grille', .003, 0); [k.box((-.028, y, .0335), (.100, .0038, .004), 'bakelite', .001, 0) for y in np.linspace(.026, .090, 8)]; k.box((.060, .080, .0310), (.046, .030, .003), 'tuning', .001, 1)
            for y in (.045, .022):
                with k.at(T(.060, y, .031) @ R('x', np.pi / 2)): k.lathe([(.0, .013), (.0085, .0125), (.0100, .010), (.0108, .0)], 'chrome', 16, 40)
            k.tube(curve([V(-.080, .114, -.01), V(-.070, .140, -.01), V(0, .150, -.01), V(.070, .140, -.01), V(.080, .114, -.01)], 3), .0040, 'bakelite', 7, flat=1.6); k.tube([V(.084, .112, -.022), V(.120, .260, -.045), V(.140, .345, -.058)], [.0022, .0016, .0010], 'chrome', 6)
    # ---- the bin: pressed tin, a bag that has been full for a long time
    with k.at(T(-.795, 0, .205)):
        a = np.arange(28) / 28 * 6.2832
        k.loft([[V(q * (1 - .030 * (j % 2) * (.03 < y < .26)) * np.cos(t), y, q * (1 - .030 * (j % 2) * (.03 < y < .26)) * np.sin(t)) for j, t in enumerate(a)] for q, y in ((.096, 0), (.099, .004), (.100, .035), (.112, .255), (.114, .290), (.1185, .293), (.1205, .299), (.1185, .305), (.112, .304))], 'bin', (True, False), 30, grain=1); [k.box((s * .1165, .262, 0), (.010, .020, .050), 'bin', .003, 2) for s in (-1, 1)]
        k.loft([[V((q + .010 * np.sin(5 * t + y * 60) + .006 * np.sin(11 * t + 2)) * np.cos(t), y + .012 * np.sin(3 * t + 1) * w, (q + .010 * np.sin(5 * t + y * 60) + .006 * np.sin(11 * t + 2)) * np.sin(t)) for t in np.arange(30) / 30 * 6.2832] for q, y, w in ((.118, .235, 1.4), (.1265, .270, .8), (.128, .305, .3), (.110, .330, .4), (.082, .322, .5), (.045, .300, 0.))], 'bag', (False, True), 34)
        crumple(k, (.022, .335, -.020), V(.060, .040, .055), 'paper', r, 13, 9, .3); crumple(k, (-.055, .335, .035), V(.040, .032, .045), 'greasepaper', r, 12, 8, .3)
        with k.at(T(.052, .322, .058) @ R('z', .95) @ R('x', .5)): tin_open(k, 'soup1')
        with k.at(T(-.030, .372, -.040) @ R('z', -1.75) @ R('y', .8)): tin_open(k, 'soup2')
        with k.at(T(-.045, .392, .040) @ R('z', .55) @ R('x', .35) @ R('y', .5)): k.box((0, .010, 0), (.160, .018, .160), 'pizza', .002, 0)
    where = lambda w: 1.1 * blob(w, (-.94, .96, 1.075), (.10, .16, .09)) + .9 * blob(w, (-.94, 1.23, 1.075), (.10, .12, .08)) + .8 * step(.35, .08, w[:, 1]) * (w[:, 0] < -.9) + .35
    coat = greasy(paint((.505, .520, .375), .10, (.30, .28, .24), .9, .20, .10, 1.2, .3, .9), where, (.19, .130, .060), .62)
    k.bake('motel_fridge', 2048, dict(shell=coat, door=coat, dark=flat((.020, .018, .016), .9, 0, 1.), seal=rubber((.050, .048, .044), .8), chrome=plated(.65), badge=image((400, 80, lambda im, d: (d.rectangle((0, 0, 400, 80), fill=(150, 34, 26)), d.text((200, 40), 'Frostair', fill=(226, 216, 186), font=letters(60), anchor='mm'))), .3, .5, .3),
        menu=image((240, 340, menu), .75, .7), photo=image((180, 218, photo), .35, .6), note=image((260, 190, note), .9, .6), mag1=flat((.55, .07, .05), .35), mag2=flat((.09, .22, .32), .35), mag3=flat((.60, .46, .10), .35), carton=card(), tape=flat((.46, .36, .20), .35, 0, .8, .3), towelw=cloth((.40, .37, .31)), book=flat((.30, .085, .060), .8, 0, 1., .4), pages=leaves_(), medicine=flat((.26, .12, .035), .14, 0, .8, .3), phonebook=image((210, 270, phonebook), .8, .8), bakelite=flat((.115, .048, .026), .28, 0, 1.2, .15), grille=cloth((.42, .36, .23), 2400.), tuning=image((92, 60, tuning), .2, .5),
        bin=paint((.20, .28, .27), .6, rust=.9), bag=flat((.055, .058, .060), .30, 0, .5, .15, .004), paper=flat((.55, .52, .44), .92, 0, 1., .6, .003), greasepaper=flat((.50, .38, .20), .55, 0, 1., .8, .003), soup1=image((640, 256, lambda im, d: soup(im, d, (176, 34, 24), 'TOMATO')), .35, .8, .1), soup2=image((640, 256, lambda im, d: soup(im, d, (38, 84, 52), 'PEA')), .35, .9, .1), steel=steel(scale=.8), pizza=card((.46, .36, .24))), 40, .010, .35, eyes=KITCHEN, away=.3, walls=np.concatenate([shell(), box_tris((-1.55, 0, .05), (-.985, .895, .995))]))
def box_tris(a, b): (x0, y0, z0), (x1, y1, z1) = a, b; return np.array(quad((x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)) + quad((x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)) + quad((x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)) + quad((x1, y0, z0), (x1, y0, z1), (x1, y1, z1), (x1, y1, z0)) + quad((x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)))
def sheet(k, w, h, mat, curl, r):
    """A piece of paper whose lower corners have come forward."""
    a, b = r.uniform(.5, 1., 2) * curl; X, Y = np.meshgrid(np.linspace(-.5, .5, 7), np.linspace(.5, -.5, 8)); Z = .0010 + curl * (.12 * np.sin(X * 5 + 1) ** 2) + (np.maximum(-Y - .1, 0) / .4) ** 2 * (a * (X + .5) + b * (.5 - X)) * 3
    P = np.stack([X * w, Y * h, Z], -1); k.grid(P, mat, 60, grain=1)
def tin_open(k, mat): k.lathe([(.0310, .106), (.0322, .1110), (.0345, .1115), (.0350, .110), (.0335, .108), (.0335, .004), (.0350, .002), (.0350, .0), (.0, .0)], mat, 22, 35); k.lathe([(.0322, .1110), (.0310, .106), (.0310, .012), (.0, .010)][::-1], 'steel', 22, 35, None)
def leaves_():
    """The edge of a thick book."""
    def c(g): p = _o(g); C = np.asarray((.50, .455, .34)) * (.72 + .30 * fbm(p * V(900, 900, 30), 2) + .15 * fbm(p * 12, 3))[:, None]; C, r = _grime(g, C, np.full(len(p), .95), 1.); return C, r, np.zeros(len(p))
    return c, lambda g: .0003 * fbm(_o(g) * V(900, 900, 30), 2)
def menu(im, d):
    W, H = im.size; d.rectangle((0, 0, W, H), fill=(214, 204, 172)); d.rectangle((0, 0, W, 78), fill=(150, 34, 26)); d.text((W / 2, 28), "SAL'S", fill=(236, 224, 190), font=letters(38), anchor='mm'); d.text((W / 2, 60), 'PIZZA  -  WE DELIVER', fill=(236, 224, 190), font=letters(15, True, 'Sans'), anchor='mm')
    for i, (a, b) in enumerate((('Plain', '4.50'), ('Onion', '5.00'), ('Pepperoni', '5.75'), ('Olive', '5.25'), ('The Works', '7.50'), ('Garlic knots', '2.00'), ('Cola', '.90'))): y = 104 + i * 26; d.text((18, y), a, fill=(50, 40, 32), font=letters(17), anchor='lm'); d.text((W - 18, y), b, fill=(50, 40, 32), font=letters(17), anchor='rm'); d.line((110, y + 6, W - 60, y + 6), fill=(150, 136, 110))
    d.text((W / 2, H - 38), '555 0142', fill=(150, 34, 26), font=letters(34), anchor='mm')
def photo(im, d):
    W, H = im.size; d.rectangle((0, 0, W, H), fill=(216, 208, 184)); d.rectangle((12, 12, W - 12, H - 48), fill=(120, 128, 110)); d.rectangle((12, 104, W - 12, H - 48), fill=(96, 88, 56)); d.rectangle((26, 74, 150, 132), fill=(150, 120, 84)); [d.rectangle((34 + i * 38, 88, 56 + i * 38, 128), fill=(70, 48, 34)) for i in range(3)]; d.rectangle((22, 66, 156, 76), fill=(84, 40, 30)); d.ellipse((84, 96, 98, 112), fill=(196, 156, 120)); d.rectangle((82, 110, 100, 146), fill=(130, 44, 40))
def note(im, d):
    from PIL import ImageFont
    W, H = im.size; d.rectangle((0, 0, W, H), fill=(206, 198, 160)); [d.line((0, y, W, y), fill=(150, 160, 160)) for y in range(30, H, 22)]; f = ImageFont.truetype(os.path.join(HERE, '..', 'art', 'reenie_beanie.ttf'), 40)
    for i, t in enumerate(('it is not', 'the pipes', '     - r. 11')): d.text((18, 22 + i * 46), t, fill=(34, 40, 70), font=f)
def phonebook(im, d): W, H = im.size; d.rectangle((0, 0, W, H), fill=(196, 158, 40)); d.text((W / 2, 60), 'TELEPHONE', fill=(40, 34, 28), font=letters(28), anchor='mm'); d.text((W / 2, 94), 'DIRECTORY', fill=(40, 34, 28), font=letters(28), anchor='mm'); d.ellipse((60, 130, 150, 220), outline=(40, 34, 28), width=6)
def tuning(im, d): W, H = im.size; d.rectangle((0, 0, W, H), fill=(206, 190, 140)); [d.line((8 + i * 8, 20, 8 + i * 8, 32 if i % 2 else 40), fill=(40, 30, 24), width=2) for i in range(10)]; d.line((56, 6, 56, 54), fill=(190, 40, 24), width=3)

# ---------------------------------------------------------------- what belongs to the walls of the kitchen: doors, window, skirting, the light, and paper coming off
CASING = [(0, 0), (0, .009), (.004, .0125), (.012, .0125), (.016, .0165), (.040, .0185), (.050, .0185), (.055, .015), (.058, .009), (.058, 0)]
GLOSS = gloss()
SKIRT = [(0, 0), (.015, 0), (.0165, .004), (.0165, .068), (.0145, .074), (.0105, .078), (.0095, .086), (.006, .094), (0, .098)]
def mould(k, a, b, n, prof, mat, up=(0, 1, 0)):
    """A moulding from a to b against a wall that faces n. prof: (out, up)."""
    a, b, n, up = (V(*q) for q in (a, b, n, up)); L = np.linalg.norm(b - a); m = max(1, int(L / .5)); return k.loft([[a + (b - a) * t + n * o + up * u for o, u in prof] for t in np.linspace(0, 1, m + 1)], mat, (True, True), 35)
def fly(k, at_, yaw, r, s=1.):
    with k.at(T(*at_) @ R('y', yaw) @ R('x', np.pi) @ S(s)): k.loft([[V(w * np.cos(q), h * np.sin(q) - .0016, z) for q in np.arange(6) / 6 * 6.283] for z, w, h in ((-.0040, .0006, .0006), (-.0030, .0013, .0012), (-.0016, .0010, .0010), (-.0008, .0017, .0015), (.0012, .0018, .0015), (.0040, .0006, .0005))], 'fly', (True, True), 60); [k.box((q * .0022, .0002, .0014), (.0024, .0002, .0050), 'wing', 0, 2, R('y', q * .5)) for q in (-1, 1)]
def hanging(k, c, n, size, mat, r, curl=1.):
    """A flake of paint on the ceiling, holding on by one edge."""
    a = r.uniform(0, 6.28); u = V(np.cos(a), 0, np.sin(a)); w = V(-np.sin(a), 0, np.cos(a)); A = r.uniform(.5, 1.5) * curl; P = []
    for i, t in enumerate(np.linspace(0, 1, 4)): q = V(*c) + size * (w * np.sin(A * t) / A - V(0, 1, 0) * (1 - np.cos(A * t)) / A); wd = [.5, .56, .46, .22][i] * size * r.uniform(.8, 1.2); P.append([q - u * wd, q + u * wd * r.uniform(-.2, .2) - V(0, .05, 0) * size * t, q + u * wd])
    P = np.array(P); k.grid(P, mat, 60); k.grid(P + V(0, .0012, 0), 'flakeback', 60, flip=True)
def curl(k, m, w, L, r, back='paperback', out=.055):
    """Wallpaper that has let go at the top and bends forward over itself. m: on the wall at the foot of the loose part, y up, z out."""
    with k.at(m):
        P = []; R_ = out * .5
        for t in np.linspace(0, 1, 11): s_ = t * L; a = max(0, s_ - L * .45) / R_; a = min(a, 3.6); y = min(s_, L * .45) + R_ * np.sin(a); z = .002 + R_ * (1 - np.cos(a)); P.append([V((x + .03 * np.sin(t * 5 + x * 3)) * w * (1 - .25 * t * (x > 0)), y + .012 * np.sin(x * 6 + 1) * t, z * (1 + .3 * x * t)) for x in np.linspace(-.5, .5, 5)])
        P = np.array(P); k.grid(P, 'papersheet', 60, flip=True); k.grid(P + V(0, 0, -.0008), back, 60); q = r.uniform(-.006, .006, 14); k.prism([(x * w * 1.02, y) for x, y in zip([-.5, -.25, 0, .25, .5], q[:5] + .01)] + [(.5 * w + q[5], L * .5), (.46 * w, L * .98), (.2 * w, L * 1.04 + q[6]), (-.1 * w, L * 1.0 + q[7]), (-.48 * w, L * 1.03 + q[8]), (-.5 * w + q[9], L * .5)], .0012, 'plaster', 0)
def screwed(k, pts, z, r=.0034, mat='brass'): [k.bolt((x, y, z), (0, 0, 1), r, mat) for x, y in pts]
def plate_switch(k):
    slab(k, .076, .118, .006, ((0, 0), (0, .004), (.003, .0070), (.006, .0076)), 'ivory', 3); k.box((0, 0, .0078), (.0125, .0260, .0012), 'gap', 0, 1); k.box((0, .004, .0125), (.0085, .0110, .0150), 'ivory', .002, 2, R('x', -.45)); screwed(k, ((0, .042), (0, -.042)), .0072, .0032, 'brass')
def room():
    k = Kit(); r = np.random.RandomState(12); x0, x1, z0, z1 = K
    # ---- skirting, and a bead under the ceiling
    for a, b, n in (((x0 + .60, 0, z1), (x1, 0, z1), (0, 0, -1)), ((-.965, 0, z0), (.240, 0, z0), (0, 0, 1)), ((x1, 0, z0), (x1, 0, .680), (-1, 0, 0)), ((x1, 0, 1.560), (x1, 0, z1), (-1, 0, 0))): mould(k, a, b, n, SKIRT, 'gloss')
    bead = [(0, 0), (.011, 0), (.0105, -.004), (.008, -.0085), (.004, -.0115), (0, -.013)]
    for a, b, n in (((x0, TALL, z1), (x1, TALL, z1), (0, 0, -1)), ((x0, TALL, z0), (x1, TALL, z0), (0, 0, 1)), ((x1, TALL, z0), (x1, TALL, z1), (-1, 0, 0)), ((x0, TALL, z0), (x0, TALL, z1), (1, 0, 0))): mould(k, a, b, n, bead, 'gloss')
    # ---- the way through to the bathroom: lining, stops, casings, a worn step
    dx0, dx1, dh = DOOR; mid = (dx0 + dx1) / 2
    for s, x in ((1, dx0), (-1, dx1)): k.box((x + s * .0045, (dh + .006) / 2, 0), (.0165, dh + .006, .106), 'gloss', .001, 1); k.box((x + s * .016, dh / 2, .006), (.008, dh, .030), 'gloss', .002, 1)
    k.box((mid, dh + .0025, 0), (dx1 - dx0, .0165, .106), 'gloss', .001, 0); k.box((mid, dh - .009, .006), (dx1 - dx0 - .02, .008, .030), 'gloss', .002, 0); k.box((dx0 + .0130, 1.02, -.030), (.0014, .072, .026), 'brass', .0004, 1); k.box((dx0 + .0136, 1.02, -.032), (.0010, .026, .013), 'gap', 0, 1)
    path = [(-.36, 0), (-.36, dh), (.36, dh), (.36, 0)]
    for m in (T(mid, 0, .05), T(mid, 0, -.05) @ R('y', np.pi)):
        with k.at(m): k.trim(path, CASING, 'gloss', False, 35)
    k.loft([[V(x, y, z) for z, y in ((-.056, 0), (-.050, .008), (-.030, .0125), (.030, .0125), (.050, .008), (.056, 0))] for x in (dx0 + .012, mid, dx1 - .012)], 'bare', (True, True), 35, grain=0); [k.bolt((x, .0128, z), (0, 1, 0), .004, 'brass') for x in (.40, .66, .92) for z in (-.022, .022)]
    # ---- the front door: shut, chained, with the rules of the house next to it
    with k.at(T(x1, 0, 1.12) @ R('y', -np.pi / 2)):
        k.trim([(-.383, 0), (-.383, 2.026), (.383, 2.026), (.383, 0)], CASING, 'gloss', False, 35)
    with k.at(T(x1, 1.50, .355) @ R('y', -np.pi / 2) @ R('z', -.025)), k.fine(1.5):
        k.box((0, 0, .004), (.246, .326, .004), 'rules', 0, 1); k.trim([(-.120, -.160), (-.120, .160), (.120, .160), (.120, -.160)], [(-.004, .002), (-.004, .009), (.002, .013), (.010, .012), (.014, .006), (.014, 0)], 'frame', True, 35)
    # ---- the window: two sashes, putty, a catch, tape on a crack, a sill with what died there
    with k.at(T(x0, 0, .50) @ R('y', np.pi / 2)):
        k.trim([(-.352, 1.146), (-.352, 1.952), (.352, 1.952), (.352, 1.146)], CASING, 'gloss', False, 35)
        for s in (-1, 1): k.box((s * .3465, 1.55, -.0335), (.013, .80, .067), 'gloss', .001, 1); k.box((s * .336, 1.55, -.018), (.012, .80, .012), 'gloss', .003, 1)
        k.box((0, 1.9465, -.0335), (.70, .013, .067), 'gloss', .001, 0); k.box((0, 1.934, -.018), (.68, .012, .012), 'gloss', .003, 0)
        k.loft([[V(x, y, z) for z, y in ((-.066, 1.122), (.052, 1.122), (.060, 1.126), (.062, 1.136), (.058, 1.146), (.048, 1.150), (-.066, 1.151))] for x in (-.432, -.2, .1, .432)], 'gloss', (True, True), 40, grain=0); mould(k, V(-.385, 1.066, 0), V(.385, 1.066, 0), (0, 0, 1), [(0, 0), (.004, 0), (.012, .010), (.014, .018), (.014, .050), (.018, .056), (0, .056)], 'gloss')
        for y0, y1, zc, t, b, tp in ((1.150, 1.566, -.036, .024, .058, .028), (1.538, 1.942, -.0535, .011, .028, .038)):
            for s in (-1, 1): k.box((s * .319, (y0 + y1) / 2, zc), (.036, y1 - y0, t), 'gloss', .003, 1)
            k.box((0, y0 + b / 2, zc), (.604, b, t - .0008), 'gloss', .003, 0); k.box((0, y1 - tp / 2, zc), (.604, tp, t - .0008), 'gloss', .003, 0); k.trim([(-.301, y0 + b), (-.301, y1 - tp), (.301, y1 - tp), (.301, y0 + b)], [(.001, zc + t * .2), (-.0085, zc - t * .45), (.001, zc - t * .45)], 'putty', True, 30)
        with k.at(T(.02, 1.567, -.036)): k.box((0, .0015, 0), (.056, .004, .020), 'brass', .001, 0); k.lathe([(.0, .012), (.008, .011), (.010, .004), (.010, .002)], 'brass', 14); k.tube(curve([V(0, .008, 0), V(-.018, .009, .010), V(-.034, .010, .004), V(-.040, .010, -.010)], 3), .0036, 'brass', 7)
        for x in (-.17, .17):
            with k.at(T(x, 1.182, -.0235)): k.tube(curve([V(-.022, 0, 0), V(-.020, -.006, .009), V(0, -.008, .012), V(.020, -.006, .009), V(.022, 0, 0)], 3), .0036, 'brass', 7)
        with k.at(T(.10, 1.36, -.0565)): k.box((0, 0, 0), (.022, .30, .0008), 'tape', 0, 1, R('z', .55)); k.box((.02, -.03, .0004), (.022, .17, .0008), 'tape', 0, 1, R('z', -.75))
        for i in range(9): fly(k, (r.uniform(-.30, .30), 1.1525, r.uniform(-.018, .046)), r.uniform(0, 6.3), r, r.uniform(.8, 1.25))
        # the rail the curtains hang from
        k.tube([V(x, 1.985 - .006 * (1 - (x / .44) ** 2), .060) for x in np.linspace(-.450, .430, 7)], .0062, 'brass', 10)
        for x in (-.450, .430):
            with k.at(T(x, 1.985, .060) @ R('z', np.pi / 2 if x < 0 else -np.pi / 2)): k.lathe([(.0, .030), (.006, .028), (.0115, .020), (.0120, .014), (.008, .007), (.0095, .004), (.0095, .0)], 'brass', 14, 50)
        for x in (-.418, .398): k.tube([V(x, 2.000, .002), V(x, 1.998, .040), V(x, 1.988, .060)], .0045, 'brass', 7); k.box((x, 2.000, .003), (.022, .040, .004), 'brass', .001, 1)
    # ---- a fly paper, in front of the glass
    with k.at(T(-1.225, TALL, .575)):
        k.tube([V(0, 0, 0), V(0, -.055, 0)], .0009, 'wire', 4); k.lathe([(.0, -.055), (.0085, -.056), (.0095, -.060), (.0095, -.082), (.0085, -.086), (.0, -.087)], 'rules_', 12, 40); n = 46; P = []
        for i in range(n + 1): t = i / n; a = t * 15.5; w = .0140 * (1 - .10 * np.sin(t * 9)); c = V(.004 * np.sin(a), -.086 - .46 * t, .004 * np.cos(a)); P.append([c - w * V(np.cos(a), 0, -np.sin(a)), c + w * V(np.cos(a), 0, -np.sin(a))])
        P = np.array(P); k.grid(P, 'amber', 60); k.grid(P + 0, 'amber', 60, flip=True)
        with k.at(T(0, -.552, 0)): k.lathe([(.0, .006), (.0140, .005), (.0145, -.012), (.0, -.013)], 'rules_', 12, 40)
        for i in range(34): t = r.uniform(.03, .97); a = t * 15.5; o = r.uniform(-.010, .010); s = r.choice((-1, 1)); c = V(.004 * np.sin(a), -.086 - .46 * t, .004 * np.cos(a)) + o * V(np.cos(a), 0, -np.sin(a)); nn = V(np.sin(a), 0, np.cos(a)) * s; fly2(k, c, nn, r)
    # ---- the light tube's fitting, its pipe along the ceiling and down to the switch
    pr = [(TALL, -.034), (TALL, .034), (TALL - .022, .034), (TALL - .030, .030), (TALL - .050, .019), (TALL - .0545, .015), (TALL - .0545, -.015), (TALL - .050, -.019), (TALL - .030, -.030), (TALL - .022, -.034)]; k.loft([[V(x, y, .85 + z) for y, z in pr] for x in (-.792, -.70, -.2, .30, .392)], 'white', (True, True), 30, grain=0)
    for x, s in ((-.768, 1), (.368, -1)): k.box((x, 2.2720, .85), (.020, .056, .032), 'ivory', .004, 1); k.box((x + s * .010, 2.265, .85), (.004, .024, .024), 'ivory', .002, 1); k.rod((x + s * .012, 2.265, .85), (x + s * .026, 2.265, .85), .0172, 'alu', 16, .001)
    k.rod((.17, 2.297, .866), (.17, 2.272, .872), .0105, 'alu', 12); [k.bolt((x, TALL - .0548, .85), (0, -1, 0), .0045, 'brass') for x in (-.62, .24)]
    k.tube([V(.20, 2.3385, .815), V(.20, 2.3385, .40), V(.20, 2.3385, .085), V(.20, 2.332, .066), V(.20, 2.318, .0605), V(.20, 1.80, .0605), V(.20, 1.275, .0605)], .0080, 'conduit', 9); [k.box((.20, TALL - .012, z), (.034, .022, .014), 'conduit', .003) for z in (.70, .32)]; [k.box((.20, y, .058), (.034, .014, .018), 'conduit', .003) for y in (2.10, 1.62)]
    with k.at(T(.20, 1.22, .050)): plate_switch(k)
    # ---- paint and paper that have let go
    for _ in range(44): x, z = r.uniform(-1.3, 1.05), r.uniform(.16, 1.5); hanging(k, (x, TALL - .0008, z), None, r.uniform(.014, .046), 'flake', r) if np.hypot(x - .15, z - .85) > .12 else None
    curl(k, T(-.62, 2.045, z0), .20, .300, r); curl(k, T(.055, 2.12, z0) @ R('z', .06), .13, .220, r); curl(k, T(x1, 2.10, .27) @ R('y', -np.pi / 2), .24, .245, r); curl(k, T(x0, 2.10, 1.22) @ R('y', np.pi / 2), .30, .24, r)
    hand = lambda w: .8 * blob(w, (.30, 1.05, .04), (.05, .20, .08)) + .75 * step(.30, .04, w[:, 1]) + .9 * blob(w, (.20, 1.22, .06), (.06, .09, .04))
    k.bake('motel_room', 2048, dict(gloss=greasy(GLOSS, hand), bare=wood((.36, .26, .165), (.15, .10, .062), grey=.35, wear=.9, crack=.8), brass=brass(shine=.38), alu=tin((.44, .43, .41), .15), gap=flat((.012, .011, .010), .9, 0, .2), wire=iron((.16, .155, .15), .4), frame=wood((.20, .12, .065), (.08, .045, .025)), rules=image((360, 480, rules), .35, .75), rules_=flat((.42, .30, .13), .8),
        putty=flat((.46, .42, .32), .8, 0, 1.2, .5, .002), tape=flat((.42, .31, .15), .35, 0, .9, .4), white=paint((.60, .58, .48), .16, rust=.8, gloss=.35, dirt=1.3), ivory=flat((.60, .54, .37), .32, 0, 1.2, .3), conduit=paint((.50, .455, .32), .4, rust=.7), amber=flat((.42, .215, .035), .10, 0, .3, .5, .001), fly=flat((.030, .030, .034), .35, 0, .3), wing=flat((.20, .19, .17), .3, 0, .2), flake=flat((.50, .465, .375), .9, 0, .5, .6), flakeback=flat((.30, .225, .14), .95, 0, .5), papersheet=flat((.42, .25, .10), .8, 0, 1., .4), paperback=flat((.50, .43, .31), .95, 0, .8, .9, .001), plaster=flat((.44, .385, .29), .97, 0, .8, .8, .003)), 40, .010, .30, eyes=KITCHEN + BATH, away=.3, walls=shell())
def doors():
    """The front door, shut and chained, and the bathroom door, which is a node of its own with its origin where it turns."""
    k = Kit(); x1 = K[1]
    with k.at(T(x1, 0, 1.12) @ R('y', -np.pi / 2)):
        with k.at(T(-.3785, .006, -.0215)): panelled(k, .757, 2.012, .036, [(.105, .235, .350, .860), (.407, .235, .652, .860), (.105, 1.020, .350, 1.880), (.407, 1.020, .652, 1.880)], 'gloss2', None, (1,))
        k.box((0, 1.01, -.030), (.80, 2.05, .02), 'gap', 0, 1); k.box((0, .034, .0005), (.752, .052, .010), 'alu', .003, 0); screwed(k, [(x, .034) for x in (-.33, -.11, .11, .33)], .0055, .0038, 'brass'); k.box((0, .012, .003), (.75, .020, .003), 'rubber', .001, 0)
        for y in (.24, 1.01, 1.80):
            with k.at(T(-.3805, y, -.002)): hinge(k, .100, .0065, 'brass', .012)
        with k.at(T(.300, .98, -.0035)): knob(k, .0275, .0385, 'brass', .031)
        with k.at(T(.300, 1.118, -.0035) @ R('x', np.pi / 2)): k.lathe([(.0, .0125), (.0180, .0120), (.0225, .0095), (.0250, .0050), (.0260, .0)], 'brass', 22, 45); k.box((0, .0190, 0), (.0070, .0160, .0300), 'brass', .0025, 2)
        with k.at(T(.205, 1.45, .0)): k.box((0, 0, -.0005), (.090, .026, .0050), 'brass', .002, 0); k.box((-.004, 0, .0022), (.064, .0055, .0012), 'gap', 0, 0); k.box((.026, 0, .0062), (.010, .012, .008), 'brass', .002)
        k.box((.418, 1.45, .0180), (.030, .040, .0045), 'brass', .0015, 1); pts = curve([V(.231, 1.450, .012), V(.262, 1.398, .020), V(.318, 1.362, .025), V(.376, 1.392, .027), V(.412, 1.450, .023)], 5)
        for i, (p, q) in enumerate(zip(pts, pts[1:])): c = (p + q) / 2; d = (q - p) / np.linalg.norm(q - p); o = np.cross(d, V(0, 0, 1)) if i % 2 else V(0, 0, 1); k.tube([c + d * .0085 * np.cos(a) + o * .0042 * np.sin(a) for a in np.arange(8) / 8 * 6.283], .0013, 'brass', 4, closed=True, up=np.cross(d, o))
        with k.at(T(0, 1.54, -.0035) @ R('x', np.pi / 2)): k.lathe([(.0, .003), (.0055, .0028), (.0065, .0060), (.0098, .0050), (.0110, .0)], 'brass', 16, 45)
        with k.at(T(-.225, 1.70, .000)): k.tube(curve([V(0, .020, -.003), V(0, .018, .020), V(0, .004, .034), V(0, -.008, .030), V(0, -.004, .024)], 3), .0032, 'brass', 7); k.tube(curve([V(0, -.030, .028), V(.012, -.012, .028), V(0, .003, .028), V(-.012, -.010, .028)], 3), .0014, 'wire', 5); k.tube([V(0, -.030, .028), V(-.035, -.052, .027), V(-.198, -.118, .022), V(-.204, -.128, .021), V(-.196, -.134, .021), V(.196, -.134, .021), V(.204, -.128, .021), V(.198, -.118, .022), V(.035, -.052, .027), V(0, -.030, .028)], .0014, 'wire', 5)
    # ---- the bathroom door: a node of its own, its origin where it turns
    far_ = V(6., 0, 0); k.pivot['door'] = far_
    with k.node('door'), k.at(T(*far_)):
        with k.at(T(-.705, .040, 0)): panelled(k, .700, 1.970, .036, [(.112, .150, .588, .860), (.112, 1.060, .588, 1.830)], 'gloss')
        for s in (1, -1):
            with k.at(T(-.645, 1.02, s * .018) @ (S(1) if s > 0 else R('y', np.pi))): k.box((0, -.020, .0010), (.044, .165, .003), 'brass', .001, 1); screwed(k, ((0, .053), (0, -.092)), .0024); k.box((0, -.062, .0028), (.0045, .015, .0008), 'gap', 0, 1); k.bolt((0, -.055, .0024), (0, 0, 1), .0055, 'gap'); knob(k, .0265, .0370, 'brass', .021)
        with k.at(T(-.655, 1.235, -.018) @ R('y', np.pi)): k.box((0, 0, .0015), (.090, .036, .003), 'brass', .001, 0); k.rod((-.052, 0, .0105), (.040, 0, .0105), .0052, 'brass', 10); [k.box((x, 0, .0065), (.012, .021, .013), 'brass', .004) for x in (-.030, .030)]; k.rod((.006, 0, .012), (.006, .004, .030), .0036, 'brass', 8)
        for y in (.27, 1.02, 1.79): k.rod((.0015, y - .044, -.0215), (.0015, y + .044, -.0215), .0060, 'brass', 9, .001); k.box((-.0044, y, -.004), (.0012, .086, .030), 'brass', .0003, 1)
        with k.at(T(-.350, 1.66, .018)): k.box((0, .010, .002), (.030, .052, .004), 'brass', .001, 1); k.tube(curve([V(0, .016, .003), V(0, .016, .030), V(0, .030, .046), V(0, .044, .044)], 3), .0040, 'brass', 7); k.tube(curve([V(0, -.004, .003), V(0, -.012, .018), V(0, -.008, .030), V(0, .002, .032)], 3), .0040, 'brass', 7)
    hand = lambda w: 1.1 * blob(w, (5.355, 1.02, .02), (.11, .16, .05)) + 1.1 * blob(w, (5.355, 1.02, -.02), (.11, .16, .05)) + .9 * blob(w, (1.14, 1.0, 1.42), (.08, .17, .12)) + .75 * step(.30, .04, w[:, 1])
    k.bake('motel_doors', 2048, dict(gloss=greasy(GLOSS, hand), gloss2=greasy(gloss((.455, .415, .300), .55), hand), brass=brass(shine=.38), alu=tin((.44, .43, .41), .15), gap=flat((.012, .011, .010), .9, 0, .2), wire=iron((.16, .155, .15), .4), rubber=rubber()), 40, .010, .30, eyes=KITCHEN, away=.3, loose=('door',), walls=shell())
def fly2(k, c, n, r):
    with k.at(look(c + n * .0022, n) @ R('z', r.uniform(0, 6.3)) @ R('x', np.pi / 2)): k.loft([[V(w * np.cos(q), h * np.sin(q), z) for q in np.arange(5) / 5 * 6.283] for z, w, h in ((-.0040, .0006, .0006), (-.0026, .0013, .0012), (-.0012, .0011, .0011), (.0004, .0019, .0016), (.0040, .0006, .0005))], 'fly', (True, True), 60)
def rules(im, d):
    W, H = im.size; d.rectangle((0, 0, W, H), fill=(216, 206, 172)); d.text((W / 2, 52), 'HOUSE RULES', fill=(110, 26, 18), font=letters(40), anchor='mm'); d.line((40, 82, W - 40, 82), fill=(110, 26, 18), width=3)
    for i, t in enumerate(('Rent is due every morning.', 'No cooking after ten.', 'No visitors.', 'Keep food covered.', 'Do not feed anything.', 'Leave the walls alone.')): d.text((34, 122 + i * 48), f'{i + 1}.', fill=(44, 36, 30), font=letters(25), anchor='lm'); d.text((66, 122 + i * 48), t, fill=(44, 36, 30), font=letters(23), anchor='lm')
    d.text((W / 2, H - 42), 'THE MANAGEMENT', fill=(44, 36, 30), font=letters(19), anchor='mm')

# ---------------------------------------------------------------- the telephone, and what you hold to your ear
def phone():
    """Back of the box on z = 0, the cradle down its left side. The handset lies along y with the ear at the top, both cups towards +z: 21 cm, as the script holds it."""
    k = Kit(); A, H = V(4., 0, 0), V(5., 0, 0); k.pivot = {'phone': A, 'handset': H}
    with k.node('phone'), k.at(T(*A)):
        slab(k, .196, .216, .022, ((.004, .0), (.0, .004), (.0, .026), (.0015, .0290), (.0015, .0305), (.0, .0325), (.001, .045), (.005, .0535), (.012, .0580)), 'cream', 5)
        slab(k, .050, .150, .012, ((0, .0575), (.0, .0585), (.003, .0592)), 'dark', 4); k.parts[-1]['v'] += V(-.062, 0, 0)                                                   # the hollow under the grip
        for y, s in ((.082, 1), (-.082, -1)):                                                                                                                              # what it hangs on
            k.loft([[V(-.062 + x, y + v, z) for x, v in rrect(.044 - 2 * i, .030 - 2 * i, .008, 3)] for i, z in ((0, .056), (0, .0655), (.002, .0680), (.006, .0688))], 'cream', (False, True), 45)
            for q in (-1, 1): k.tube(curve([V(-.062 + q * .0235, y - s * .002, .052), V(-.062 + q * .0250, y - s * .002, .070), V(-.062 + q * .0245, y - s * .002, .081)], 3), [.0042, .0042, .0040, .0040, .0036, .0032, .0022], 'chrome', 8)
        with k.at(T(.036, .012, .0578) @ R('x', np.pi / 2)):                                                                                                                # the dial
            k.lathe([(.0510, .0015), (.0525, .0040), (.0545, .0045), (.0565, .0030), (.0575, .0)], 'cream', 36, 45); k.lathe([(.0170, .0020), (.0505, .0020), (.0510, .0015)][::-1], 'dark', 36, 40)
            k.lathe([(.0, .0072), (.0135, .0074), (.0150, .0085), (.0165, .0080), (.0175, .0066)], 'chrome', 28, 45); k.lathe([(.0175, .0068), (.0225, .0072), (.0232, .0064)], 'wheel', 36, 40); k.lathe([(.0408, .0064), (.0415, .0072), (.0455, .0070), (.0475, .0058), (.0480, .0036), (.0470, .0030)], 'wheel', 36, 40)
            for i in range(12):                                                                                                                                             # the web between the finger holes
                a = np.radians(30 * i - 62); d, e = V(np.cos(a), 0, -np.sin(a)), V(np.sin(a), 0, np.cos(a)); w = .0036 if i < 10 else .0105; k.loft([[d * r_ + e * w * q * f + V(0, h, 0) for r_, q, f, h in ((R_, 1, f, .0040), (R_, 1, f * .75, .0070), (R_, -1, f * .75, .0070), (R_, -1, f, .0040))] for R_, f in ((.0222, 1.7), (.0265, .9), (.0320, .62), (.0375, .9), (.0420, 1.8))], 'wheel', (True, True), 40)
            k.tube([V(.0500 * np.cos(-.42), .003, .0500 * np.sin(-.42)), V(.0440 * np.cos(-.42), .0088, .0440 * np.sin(-.42)), V(.0370 * np.cos(-.50), .0092, .0370 * np.sin(-.50))], [.0024, .0022, .0014], 'chrome', 7)
        with k.at(T(.036, .012, .0602)), k.fine(2.): k.prism([(.0505 * np.cos(q), .0505 * np.sin(q)) for q in np.arange(40) / 40 * 6.2832], .0006, 'numbers', 0, 50, 1)
        with k.at(T(.036, .012, .0660)), k.fine(2.): k.prism([(.0132 * np.cos(q), .0132 * np.sin(q)) for q in np.arange(24) / 24 * 6.2832], .0014, 'card', 0, 50, 1)
        for i in range(5): k.box((.036, -.066 - i * .0065, .0578), (.066 - .006 * abs(i - 2), .0030, .0014), 'dark', .0004, 0)
        k.rod((-.050, -.107, .025), (-.050, -.122, .025), .0055, 'dark', 10, .001, .0040); k.bolt((.036, .086, .0578), (0, 0, 1), .0040, 'chrome')
    with k.node('handset'), k.at(T(*H)):
        path = [V(0, y, -.012 - .020 * np.cos(y / .085 * np.pi / 2)) for y in np.linspace(-.085, .085, 15)]; a = np.arange(20) / 20 * 6.2832
        k.loft([[q + V(.0135 * (1 + .10 * (abs(q[1]) / .085) ** 3) * np.sign(np.cos(b)) * abs(np.cos(b)) ** .72, 0, -.0108 * np.sign(np.sin(b)) * abs(np.sin(b)) ** .72) for b in a] for q in path], 'cream', (True, True), 55); [k.tube([q + V(s * .0141 * (1 + .10 * (abs(q[1]) / .085) ** 3), 0, .0) for q in path[2:-2]], .0005, 'dark', 4) for s in (-1, 1)]
        for y, rr_, n_ in ((.082, .0265, (0, 6, 12)), (-.082, .0275, (0, 8))):
            with k.at(T(0, y, 0) @ R('x', np.pi / 2)):
                k.lathe([(.0, .0118), (rr_ * .60, .0122), (rr_ * .70, .0146), (rr_ * .82, .0158), (rr_ * .94, .0150), (rr_, .0118), (rr_ * 1.0, .0052), (rr_ * .985, .0044), (rr_ * .985, .0036), (rr_ * 1.0, .0028), (rr_ * 1.0, -.006), (rr_ * .97, -.0155), (rr_ * .84, -.0235), (rr_ * .55, -.0268), (.0, -.0275)], 'cream', 32, 50)
                for j, m in enumerate(n_):
                    for i in range(max(m, 1)): b = i / max(m, 1) * 6.2832; q = .0062 * j if len(n_) == 3 else .0085 * j; k._m, was = k._m @ T(q * np.cos(b), 0, q * np.sin(b)), k._m; k.lathe([(.0, .0126), (.0017, .0126), (.0018, .0118)], 'dark', 8); k._m = was
        k.rod((0, -.098, -.010), (0, -.118, -.008), .0062, 'dark', 10, .001, .0044)
    def numbers(im, d):
        W, H_ = im.size; d.rectangle((0, 0, W, H_), fill=(206, 194, 156))
        for i, t in enumerate(('1', 'ABC 2', 'DEF 3', 'GHI 4', 'JKL 5', 'MNO 6', 'PRS 7', 'TUV 8', 'WXY 9', '0')): x, y = W / 2 + W * .318 * np.cos(np.radians(62 + 30 * i)), H_ / 2 - H_ * .318 * np.sin(np.radians(62 + 30 * i)); q = t.split(' '); d.text((x, y + (6 if len(q) > 1 else 0)), q[-1], fill=(30, 26, 22), font=letters(30, True, 'Sans'), anchor='mm'); d.text((x, y - 15), q[0], fill=(130, 30, 20), font=letters(11, True, 'Sans'), anchor='mm') if len(q) > 1 else None
    k.bake('motel_phone', 1024, dict(cream=greasy(flat((.60, .53, .355), .27, 0, 1.4, .25, .0004), lambda w: .7 * blob(w, (5., 0, -.02), (.03, .05, .03)) + .25), dark=flat((.018, .016, .015), .6, 0, .6), chrome=plated(.55), wheel=flat((.30, .255, .165), .16, 0, .8, .15), numbers=image((300, 300, numbers), .5, .6), card=image((80, 80, lambda im, d: (d.rectangle((0, 0, 80, 80), fill=(204, 194, 160)), d.text((40, 28), 'ROOM', fill=(40, 34, 28), font=letters(16, True, 'Sans'), anchor='mm'), d.text((40, 52), '12', fill=(40, 34, 28), font=letters(26, True, 'Sans'), anchor='mm'))), .4, .6)), 40, .005, .06, away=1., loose=('phone', 'handset'))

# ---------------------------------------------------------------- the bathroom
def bath():
    k = Kit(); r = np.random.RandomState(21); x0, x1, z0, z1 = B; se = lambda rx, rz, y, zc, n=40, p=2.2: [V(rx * np.sign(np.cos(b)) * abs(np.cos(b)) ** (2 / p), y, zc + rz * np.sign(np.sin(b)) * abs(np.sin(b)) ** (2 / p)) for b in np.arange(n) / n * 2 * np.pi]
    # ---- the toilet. The inside of the bowl is the shape the script sends its visitors up
    with k.at(T(.14, 0, z0)):
        O = curve([(q[0], q[1], q[2], q[3]) for q in ((.022, .110, .196, .33), (.06, .099, .180, .33), (.14, .092, .165, .33), (.20, .102, .171, .345), (.24, .120, .185, .36), (.30, .150, .205, .380), (.345, .176, .226, .394), (.375, .187, .236, .40), (.390, .188, .237, .40))], 2); I = curve([(.392, .135, .185, .41), (.36, .125, .170, .41), (.31, .104, .142, .402), (.27, .085, .115, .39), (.245, .062, .080, .375), (.23, .045, .055, .36), (.20, .036, .040, .35), (.17, .030, .032, .34)], 2)
        k.loft([se(q[1], q[2], q[0], q[3]) for q in ((0, .117, .205, .33), (.004, .120, .208, .33), (.013, .119, .207, .33), (.018, .114, .201, .33), *O, (.397, .185, .234, .40), (.400, .178, .228, .40), (.400, .142, .192, .408), (.397, .137, .187, .41), *I)], 'wc', (False, True), 55)
        for s in (-1, 1): k.tube(curve([V(s * .040, .300, .222), V(s * .046, .235, .200), V(s * .042, .150, .195), V(s * .040, .085, .235), V(s * .044, .045, .300)], 3), [.030, .040, .050, .057, .061, .063, .064, .064, .062, .058, .052, .046, .038], 'wc', 14); k.lathe([(.0, .036), (.009, .034), (.013, .026), (.014, .014)], 'wc', 12, 50); k.parts[-1]['v'] += V(s * .098, 0, .285)
        with k.at(T(0, 0, .405) @ R('y', .055) @ T(0, 0, -.405)):                                                          # the seat has worked loose; the lid went long ago
            k.loft([se(a * .190, a * .240, y, .405) for a, y in ((.735, .4035), (.98, .4035), (1.01, .4075), (1.025, .4130), (1.015, .4190), (.99, .4235), (.94, .4265), (.88, .4275), (.81, .4260), (.755, .4225), (.720, .4165), (.712, .4100), (.735, .4035))], 'seat', (False, False), 55)
            for s in (-1, 1): k.box((s * .072, .413, .178), (.034, .017, .030), 'seat', .005, 0); k.rod((s * .055, .420, .166), (s * .089, .420, .166), .0062, 'chrome', 10); k.lathe([(.0, .428), (.008, .426), (.012, .418), (.013, .402)], 'chrome', 14); k.parts[-1]['v'] += V(s * .072, 0, .166)
        for i, (y, w, d) in enumerate(((.398, .366, .150),)): k.loft([[V(x, y_, .098 + z) for x, z in rrect(w_, d_, r_, 5)] for w_, d_, r_, y_ in ((.300, .120, .030, .392), (.366, .150, .036, .398), (.384, .160, .036, .414), (.412, .168, .034, .60), (.424, .172, .032, .738))], 'wc', (True, True), 45, grain=1)
        with k.at(T(.004, 0, .100) @ R('y', .035)): k.loft([[V(x, y, z) for x, z in rrect(.452 - 2 * i, .196 - 2 * i, .036 - i * .5, 5)] for i, y in ((.006, .7405), (.0, .7445), (.0, .7600), (.003, .7685), (.010, .7745), (.022, .7780))], 'wc', (True, True), 45, grain=0)
        with k.at(T(-.150, .672, .184)): k.rod((0, 0, -.004), (0, 0, .009), .0150, 'chrome', 18, .002); k.tube(curve([V(0, 0, .008), V(0, 0, .024), V(.022, -.006, .034), V(.075, -.016, .036)], 3), [.0070, .0066, .0062, .0060, .0058, .0056, .0058, .0070, .0076, .0050], 'chrome', 9, flat=.8)
        k.tube(curve([V(-.150, .398, .088), V(-.150, .345, .086), V(-.172, .285, .070), V(-.176, .225, .052)], 4), .0068, 'hose', 9); k.rod((-.150, .398, .088), (-.150, .376, .088), .0125, 'chrome', 6, .001); k.rod((-.176, .240, .052), (-.176, .176, .050), .0095, 'copper', 10); k.rod((-.176, .200, .050), (-.176, .200, .090), .0062, 'copper', 8); k.loft([[V(-.176 + a_ * np.cos(q), .200 + b_ * np.sin(q), z) for q in np.arange(12) / 12 * 6.283] for z, a_, b_ in ((.088, .016, .009), (.090, .017, .010), (.095, .017, .010), (.097, .015, .008))], 'chrome', (True, True), 40)
        with k.at(T(.115, .7775, .105) @ R('y', .4)): k.lathe([(.0, .152), (.006, .152), (.0065, .140), (.018, .134), (.0235, .124), (.0240, .118), (.0240, .004), (.0225, .0), (.0, .0)], 'spray', 22, 40); k.lathe([(.0, .166), (.0085, .165), (.0095, .160), (.0095, .148)], 'capw', 14)
        with k.at(T(-.075, .7775, .120)): k.lathe([(.0, .004), (.030, .004), (.036, .010), (.040, .022), (.0430, .0235), (.0445, .0215), (.0420, .008), (.036, .0), (.0, .0)], 'ashtray', 24, 40); k.lathe([(.0, .0075), (.020, .0070), (.034, .0080)], 'ash', 14, 70); [k.rod((.012 * np.cos(a), .0085, .012 * np.sin(a)), (.036 * np.cos(a + .5), .0125 + .008 * (j == 1), .036 * np.sin(a + .5)), .0038, 'butt', 8, .0004) for j, a in enumerate((.3, 1.7, 3.0, 4.4))]
    # ---- the shower tray, its waste, black in every joint
    prof = [(x0, .062), (-1.237, .062), (-1.226, .056), (-1.215, .044), (-1.196, .0365), (-1.10, .0355), (-.98, .0345), (-.86, .0335), (-.74, .0345), (-.62, .0355), (-.530, .0365), (-.510, .042), (-.4985, .056), (-.4940, .080), (-.4920, .118), (-.4850, .132), (-.4710, .1395), (-.4400, .1395), (-.4260, .132), (-.4200, .118), (-.4180, .060), (-.4180, .0)]
    zs = np.linspace(z0 + .001, z1 - .001, 12); k.grid([[V(x, y, z) for z in zs] for x, y in prof], 'tray', 35, flip=True, grain=2)
    for z, s in ((z0, 1), (z1, -1)): mould(k, V(-1.24, .034, z), V(-.50, .034, z), (0, 0, s), [(0, 0), (.040, 0), (.026, .008), (.016, .020), (.013, .028), (0, .028)], 'tray')
    for a, b, n in (((x0, .062, z0), (x0, .062, z1), (1, 0, 0)), ((x0, .060, z0), (-.42, .060, z0), (0, 0, 1)), ((x0, .060, z1), (-.42, .060, z1), (0, 0, -1)), ((-.418, 0, z0), (-.418, 0, z1), (1, 0, 0)), ((-.418, .0, z0), (.60, .0, z0), (0, 0, 1)), ((.60, .0, z0), (x1, .0, z0), (0, 0, 1)), ((x1, 0, z0), (x1, 0, z1), (-1, 0, 0)), ((-.418, 0, z1), (.235, 0, z1), (0, 0, -1))): mould(k, a, b, n, [(0, 0), (.0085, 0), (.0050, .0045), (0, .0080)], 'mould')
    for x, z in ((x0, z0), (x0, z1), (x1, z0)): k.tube([V(x + (.003 if x < 0 else -.003), y, z + (.003 if z < -1 else -.003)) for y in np.linspace(.06, 2.3, 9)], .0048, 'mould', 6)
    with k.at(T(-.86, .0335, -.75)):
        k.lathe([(.0, .0012), (.030, .0016), (.0430, .0030), (.0470, .0036), (.0505, .0030), (.0520, .0005)], 'chrome', 30, 40); [k.box((.0, .0022, z), (2 * np.sqrt(max(.036 ** 2 - z * z, 0)), .0012, .0042), 'gap', .0003, 0) for z in np.linspace(-.027, .027, 6)]
        for i in range(12): a = r.uniform(0, 6.28, 5); q = r.uniform(.010, .048, 5); k.tube(curve([V(q_ * np.cos(a_ * .35 + i), .0045 + .0035 * r.rand(), q_ * np.sin(a_ * .35 + i)) for a_, q_ in zip(np.sort(a), q)], 4), .00055, 'hair', 3)
    # ---- pipes: up to the shower, and along the floor to the basin
    px = x0 + .018; k.tube([V(px, y, -.75) for y in (.055, .60, 1.075)], .0100, 'copper', 10); k.tube([V(px, 1.13, -.75), V(px, 1.55, -.75), V(px, 1.965, -.75)], .0100, 'chrome', 10); k.rod((px, 1.055, -.75), (px, 1.150, -.75), .0155, 'chrome', 6, .002); k.rod((px, 1.955, -.75), (px, 1.990, -.75), .0140, 'chrome', 12, .002)
    for y, m in ((.30, 'copper'), (.82, 'copper'), (1.42, 'chrome'), (1.80, 'chrome')): k.box((px - .009, y, -.75), (.020, .016, .040), m, .003, 2); k.rod((px, y - .008, -.75), (px, y + .008, -.75), .0135, m, 12, .001)
    for i, (y, zb) in enumerate(((.105, -1.18), (.150, -.94))):
        z = z0 + .020; x = x1 - .020; k.tube([V(-.412, y, z), V(-.10, y, z), V(.40, y, z), V(.80, y, z), V(x - .028, y, z), V(x - .008, y, z + .008), V(x, y, z + .028), V(x, y, zb - .022), V(x, y + .008, zb - .005), V(x, y + .024, zb), V(x, .310, zb)], .0088, 'copper', 9); [k.box((q, y, z0 + .010), (.012, .024, .022), 'copper', .002) for q in (-.32, .50, .98)]; k.rod((x, .285, zb), (x, .325, zb), .0125, 'chrome', 6, .001)
    k.tube([V(-.036, .150, z0 + .020), V(-.036, .176, z0 + .050)], .0085, 'copper', 9)
    # ---- the curtain's rail and rings, a soap dish, bottles nobody finished
    k.rod((-.455, 2.0, z0 + .002), (-.455, 2.0, z1 - .002), .0110, 'chrome', 14, .0005)
    for z, s in ((z0, 1), (z1, -1)):
        with k.at(T(-.455, 2.0, z) @ R('x', s * np.pi / 2)): k.lathe([(.0115, .026), (.0150, .024), (.0165, .012), (.0290, .0065), (.0335, .003), (.0340, .0)], 'chrome', 20, 45)
    for z in RINGS: q = r.uniform(-.15, .15); k.tube([V(-.455 + .0165 * np.sin(a), 1.9905 + .0205 * np.cos(a), z + q * .02 * np.cos(a)) for a in np.arange(14) / 14 * 6.283], .0016, 'chrome', 5, closed=True, up=(0, 0, 1))
    with k.at(T(x0, 1.02, -.330) @ R('y', np.pi / 2)): slab(k, .165, .090, .016, ((0, 0), (0, .006), (.004, .010)), 'wc', 4); k.loft([[V(x, y, z + .045) for x, z in rrect(w_, d_, .026, 5)] for w_, d_, y in ((.120, .068, -.022), (.142, .086, -.012), (.146, .090, .006), (.140, .084, .0075), (.132, .076, .003), (.120, .064, -.006))], 'wc', (True, True), 50); k.box((.006, .003, .044), (.074, .020, .046), 'soapbar', .009, 0, R('y', .25)); [k.tube(curve([V(-.030 + .02 * i, .0145, .030), V(-.010 + .01 * i, .0155, .045 + .006 * i), V(.030, .0140, .052 - .004 * i)], 3), .0005, 'hair', 3) for i in range(3)]
    with k.at(T(-1.185, .037, -.125) @ R('y', .7)): bottle(k, .034, .205, 'shampoo', 'capw')
    with k.at(T(-1.130, .062, -.215) @ R('y', -.5) @ R('z', np.pi / 2) @ R('y', np.pi / 2)): bottle(k, .031, .180, 'balm', 'capr')
    # ---- a towel rail on the wall behind you, a roll on its holder, a pedal bin, a plunger, a vent
    with k.at(T(-.085, 1.175, z1) @ R('y', np.pi)):
        k.rod((-.235, 0, .062), (.235, 0, .062), .0080, 'chrome', 12, .001)
        for s in (-1, 1): k.tube(curve([V(s * .222, 0, .0), V(s * .222, 0, .030), V(s * .222, 0, .064)], 3), [.0100, .0090, .0085, .0085, .0090, .0110, .0115], 'chrome', 10); slab(k, .040, .056, .010, ((0, 0), (0, .004), (.003, .0065)), 'chrome', 4); k.parts[-1]['v'] += k._m[:3, :3] @ V(s * .222, 0, 0)
    with k.at(T(.620, .690, z0)):
        slab(k, .150, .100, .014, ((0, 0), (0, .004), (.004, .0075)), 'chrome', 4); [k.box((s * .066, .0, .036), (.0050, .030, .064), 'chrome', .002, 2) for s in (-1, 1)]; k.rod((-.064, 0, .058), (.064, 0, .058), .0070, 'chrome', 10)
        with k.at(T(0, -.018, .058) @ R('z', np.pi / 2)): k.lathe([(.0190, .051), (.0400, .0515), (.0425, .049), (.0425, -.049), (.0400, -.0515), (.0190, -.051)], 'tissue', 28, 40); k.lathe([(.0165, -.052), (.0190, -.052), (.0190, .052), (.0165, .052)][::-1], 'card_', 18, 40)
        P = np.stack([V(x + .003 * np.sin(t * 5), -.018 - .015 - t * .150, .058 + .0432 - .018 * t ** 2 + .006 * np.sin(t * 7 + x * 30)) for t in np.linspace(0, 1, 8) for x in np.linspace(-.049, .049, 6)]).reshape(8, 6, 3); P[-1, :, 1] += .010 * np.sin(np.arange(6) * 2.1); k.grid(P, 'tissue', 60, flip=False); k.grid(P - V(0, 0, .0008), 'tissue', 60, flip=True)
    with k.at(T(.545, 0, -1.318) @ R('y', .35)):
        k.lathe([(.0960, .222), (.0960, .026), (.0980, .020), (.0980, .004), (.094, .0), (.0, .0)], 'binw', 30, 40); k.to(T(0, .222, -.096) @ R('x', -.12) @ T(0, 0, .096)); k.lathe([(.0, .046), (.030, .0445), (.060, .037), (.085, .022), (.0965, .008), (.0990, .003), (.0990, -.004), (.0960, -.005)], 'binw', 30, 45); k.box((0, .0, -.099), (.044, .018, .012), 'chrome', .003, 0)
    with k.at(T(.545, 0, -1.318) @ R('y', .35)): k.box((0, .016, .108), (.046, .008, .036), 'gap', .003, 0); k.box((0, .012, .090), (.018, .006, .030), 'chrome', .001, 2)
    with k.at(T(-.255, 0, -1.300)): k.lathe([(.0, .092), (.016, .090), (.020, .078), (.030, .066), (.048, .052), (.060, .034), (.066, .012), (.067, .003), (.063, .0), (.055, .002), (.0, .006)], 'rubber_', 24, 50); k.tube([V(0, .075, 0), V(-.010, .30, -.035), V(-.024, .560, -.082)], [.0115, .0112, .0108], 'stick', 10)
    with k.at(T(.780, 2.130, z0)):
        k.trim([(-.110, -.080), (-.110, .080), (.110, .080), (.110, -.080)], [(.004, 0), (.004, .010), (-.004, .013), (-.018, .010), (-.018, 0)], 'vent', True, 35); k.box((0, 0, .001), (.19, .13, .002), 'gap', 0); [k.box((0, y, .007), (.186, .014, .0014), 'vent', .0004, 0, R('x', .6)) for y in np.linspace(-.052, .052, 8)]; screwed(k, ((-.099, -.069), (.099, -.069), (-.099, .069)), .0115, .0032, 'chrome')
        [k.tube(curve([V(x, y, .012), V(x + .004, y - .015, .016), V(x + r.uniform(-.01, .01), y - .040 * r.uniform(.6, 1.6), .014)], 3), .0011, 'fluff', 4) for x, y in zip(r.uniform(-.08, .08, 12), r.uniform(-.055, .03, 12))]
    # ---- tiles that have come down, paint that is about to
    for i in range(9): c = V(r.uniform(-.36, .22), .0042, z1 - r.uniform(.03, .16)); a0 = r.uniform(0, 6.28); n = r.randint(3, 6); k.to(T(*c) @ R('y', a0) @ R('x', -np.pi / 2 + r.uniform(-.06, .06))); k.prism([(r.uniform(.012, .040) * np.cos(q), r.uniform(.012, .040) * np.sin(q)) for q in np.sort(np.arange(n) / n * 6.28 + r.uniform(-.3, .3, n))], .0065, 'tile', .0008); k._m = np.eye(4)
    for _ in range(38): x, z = r.uniform(-1.15, 1.05), r.uniform(-1.38, -.12); hanging(k, (x, TALL - .0008, z), None, r.uniform(.016, .060), 'flake', r, 1.2)
    with k.at(T(-.10, TALL, -.62)): k.lathe([(.0, -.026), (.008, -.0255), (.012, -.021), (.034, -.014), (.043, -.007), (.046, .0)], 'bakelite', 22, 50)
    # ---- what moves: the bulb's flex and holder, the four-armed tap, the shower's arm and head
    A = {'bulb': V(4., 0, 0), 'tap': V(5., 0, 0), 'rose': V(6., 0, 0)}; k.pivot = A
    with k.node('bulb'), k.at(T(*A['bulb'])):
        for q in (0, np.pi): k.tube([V(.0021 * np.cos(t * 34 + q), -.018 - .205 * t, .0021 * np.sin(t * 34 + q)) for t in np.linspace(0, 1, 44)], .0021, 'flex', 5)
        k.lathe([(.0, -.216), (.0065, -.217), (.0085, -.224), (.0125, -.230), (.0170, -.238), (.0185, -.250), (.0185, -.270), (.0200, -.272), (.0205, -.280), (.0195, -.290), (.0165, -.293), (.0, -.292)], 'bakelite', 22, 45); k.box((.0215, -.258, 0), (.010, .006, .014), 'bakelite', .002, 2); k.lathe([(.0155, -.292), (.0150, -.299), (.0130, -.302)], 'brass', 20, 45)
    with k.node('tap'), k.at(T(*A['tap'])):
        with k.at(R('x', np.pi / 2)): k.lathe([(.0, .0665), (.0095, .0660), (.0105, .0645), (.0140, .0640), (.0175, .0610), (.0190, .0560), (.0190, .0400), (.0165, .0360), (.0140, .0330), (.0140, .0220), (.0170, .0185), (.0300, .0130), (.0355, .0080), (.0370, .0030), (.0370, .0)], 'chrome', 28, 45); k.lathe([(.0, .0672), (.0088, .0668), (.0094, .0660)], 'hot', 18)
        for i in range(4): b = i * np.pi / 2; d = V(np.cos(b), np.sin(b), 0); z = V(0, 0, .048); k.tube([d * q + z for q in (.012, .020, .030, .036, .042, .0465, .0490, .0500)], [.0072, .0062, .0056, .0062, .0088, .0088, .0060, .0015], 'chrome', 12, up=(0, 0, 1))
    with k.node('rose'), k.at(T(*A['rose'])):
        with k.at(R('x', np.pi / 2)): k.lathe([(.0110, .0200), (.0140, .0190), (.0180, .0165), (.0300, .0095), (.0360, .0060), (.0375, .0020), (.0375, .0)], 'chrome', 26, 45)
        k.tube(curve([V(0, 0, .0), V(0, .008, .08), V(0, .030, .18), V(0, .040, .25), V(0, .032, .295), V(0, .012, .318)], 4), .0105, 'chrome', 14); a = np.radians(22); ax = V(0, -np.cos(a), np.sin(a)); o = V(0, .012, .318); m = np.eye(4); e1 = V(1, 0, 0); m[:3, 0], m[:3, 1], m[:3, 2], m[:3, 3] = e1, -ax, np.cross(e1, -ax), o
        with k.at(m):
            k.lathe([(.0120, .004), (.0172, .002), (.0180, -.004), (.0180, -.013), (.0140, -.0165), (.0145, -.020), (.0210, -.027), (.0330, -.036), (.0450, -.0465), (.0540, -.0555), (.0560, -.0590), (.0560, -.0650), (.0535, -.0690), (.0490, -.0705), (.0, -.0708)], 'chrome', 34, 45)
            for n, R_ in ((1, 0), (6, .014), (12, .027), (18, .040)):
                for j in range(n): b = 2 * np.pi * j / n; k._m, was = k._m @ T(R_ * np.cos(b), -.0708, R_ * np.sin(b)), k._m; k.lathe([(.0034, .0004), (.0032, -.0006), (.0, -.0008)], 'gap', 7, 60); k._m = was
    # ----
    inside = lambda w: step(.215, .10, np.hypot((w[:, 0] - .14) / 1.0, (w[:, 2] + 1.045) / 1.25)) * (.75 * step(.345, .27, w[:, 1]) + .9 * np.exp(-((w[:, 1] - .292) / .010) ** 2) + .35)
    tide = lambda w: .8 * step(.16, .03, np.hypot(w[:, 0] + .86, w[:, 2] + .75)) + .55 * step(.050, .037, w[:, 1]) + .5 * np.exp(-((w[:, 1] - .062) / .008) ** 2)
    def studs(m):
        d = lambda g: step(.0052, .0036, np.hypot((g.w[:, 0] / .024) % 1 - .5, ((g.w[:, 2] / .024) % 1) - .5) * .024) * step(.0385, .0368, g.w[:, 1]) * step(-1.17, -1.15, g.w[:, 0]) * step(-.55, -.57, g.w[:, 0])
        def c(g): C, q, z = m[0](g); return mix(C, C * 1.18 + .02, d(g) * .5), q, z
        return c, lambda g: m[1](g) + .0011 * d(g)
    CH = plated(.7); k.bake('motel_bath', 2048, dict(wc=greasy(china(), inside, (.15, .085, .035), .9), seat=greasy(flat((.52, .47, .34), .30, 0, 1.2, .5), lambda w: .5 * blob(w, (-.01, .43, -1.0), (.05, .03, .08)) + .25), chrome=CH, copper=paint((.42, .30, .20), .25, (.34, .17, .09), .5, .45, .1, 1.3, .3), hose=tin((.36, .35, .33), .4), spray=image((512, 256, spray), .3, .6, .1), capw=flat((.55, .50, .38), .4, 0, 1.), capr=flat((.40, .10, .07), .4, 0, 1.), ashtray=flat((.30, .17, .045), .10, 0, .8, .2), ash=flat((.17, .165, .16), 1., 0, .5, .5, .002), butt=flat((.52, .40, .24), .9, 0, 1., .4),
        tray=studs(greasy(china((.62, .60, .49), 1.2, .5), tide, (.17, .105, .045), .85)), mould=flat((.040, .042, .030), .85, 0, 1., .5, .002), gap=flat((.010, .009, .008), .8, 0, .2), hair=flat((.022, .015, .010), .5, 0, 0), soapbar=flat((.55, .42, .30), .35, 0, 1., .2, .002), shampoo=image((512, 256, shampoo), .3, .6), balm=image((512, 256, balm), .3, .6), tissue=flat((.60, .57, .49), .98, 0, .7, .35, .0012), card_=card(), binw=paint((.55, .53, .43), .5, rust=.9, gloss=.35, dirt=1.4), rubber_=rubber((.30, .075, .045), .6), stick=wood((.46, .33, .20), (.22, .14, .08), grey=.2), vent=paint((.50, .48, .38), .45, rust=.9, dirt=1.6), fluff=flat((.20, .18, .15), 1., 0, 0), tile=greasy(china((.36, .46, .385), .7, .3), lambda w: .4 + 0 * w[:, 1]), flake=flat((.46, .425, .34), .9, 0, .5, .7), flakeback=flat((.26, .19, .12), .95, 0, .5), bakelite=flat((.085, .046, .028), .32, 0, 1., .1), flex=cloth((.20, .15, .09), 3000.), brass=brass(shine=.4), hot=flat((.42, .06, .04), .25, 0, .5)), 40, .010, .35, eyes=BATH, away=.3, loose=tuple(A), walls=shell())
RINGS = np.linspace(-1.425, -1.180, 9)

# ---------------------------------------------------------------- cloth
def hung(k, m, rings, long, deep, mat, n=12, rows=26, sag=(), torn=0., r=None, wide=1.):
    """A curtain on its rings (places along local x, at y = 0), the room on the +z side. Its own axes run along the cloth, so a print follows the folds. sag: rings that have let go. torn: how ragged the foot is."""
    r = r or np.random.RandomState(1); c = len(rings) - 1; u = np.linspace(0, c, c * n + 1); x = np.interp(u, np.arange(c + 1), rings); wide_ = (rings[-1] - rings[0]) / c * 2; A = np.interp(u, np.arange(c + 1), r.uniform(.70, 1.25, c + 1)); f = np.pi * u; drop = sum(np.exp(-((u - i) / .8) ** 2) * .034 for i in sag) if sag else 0 * u; w1, w2 = r.uniform(0, 6.28, 2); P, Q = [], []
    for t in np.linspace(0, 1, rows) ** 1.15:
        g = f + .7 * np.sin(u * .8 + t * 2.6 + w1) * min(t * 2, 1); a = deep * (.62 + .38 * min(t * 5, 1)) * (1 + .30 * t); z = a * A * np.sin(g) + .016 * t * np.sin(u * .9 + w1 + t * 2.2) * wide; X = x - wide_ * .115 * np.sin(2 * g) * (.6 + .5 * t) + (rings[-1] - rings[0]) * t * (.05 * np.sin(u * .7 + w2) + .12 * (u / c - .5)) * wide
        y = -t * long - drop * (1 - t) ** 2 - .005 * np.sin(f) ** 2 * (1 - t) ** 8 + (.004 + torn * fbm(np.c_[u * 1.7, 0 * u + 3, 0 * u], 3)) * (t > .985); L = np.r_[0, np.cumsum(np.hypot(np.diff(X), np.diff(z)))]
        P.append(np.c_[X, y, z]); Q.append(np.c_[L, 0 * u + t, 0 * u])
    with k.at(m): p = k.grid(P, mat, 80, flip=False); p['q'] = np.concatenate([np.c_[L, row[:, 1] * long, 0 * u] for row in Q]); p['half'] = V(L[-1], long, 1.); p['stay'] = True
def printed(img, high, stain, rough=.75, weave=0., dim=1.):
    """A print on hung(): q.x along the cloth, q.y down it, in metres. img: a tile, high: how many metres it is high."""
    A = np.asarray(img.convert('RGB'), float) / 255.; H, W = A.shape[:2]
    def c(g):
        y, x = (g.q[:, 1] / high % 1) * H - .5, (g.q[:, 0] / (high * W / H) % 1) * W - .5; C = np.stack([map_coordinates(A[..., i], [y, x], order=1, mode='grid-wrap') for i in range(3)], -1); a = fbm(g.w * V(7, 5, 7), 5); C = C * (dim * (.80 + .30 * a))[:, None]; C = stain(g, C); C, r = _grime(g, C, np.full(len(y), rough), .55); return C, r, np.zeros(len(y))
    return c, lambda g: .0030 * fbm(g.w * V(30, 13, 30), 3) + .00012 * np.sin(g.q[:, 0] * 2600) * weave
def cloths():
    from PIL import Image, ImageDraw
    k = Kit(); r = np.random.RandomState(33); k.pivot = {}
    # ---- the shower curtain: pushed to the back wall, two rings gone
    zr = RINGS
    with k.node('shower'): hung(k, T(-.462, 1.9690, 0) @ R('y', np.pi / 2), -zr[::-1], 1.812, .046, 'fish', 9, 30, (3, 4), .02, r)
    # ---- the kitchen curtains: thin, one half off its hooks
    with k.node('net'): hung(k, T(K[0] + .062, 1.974, 0) @ R('y', np.pi / 2), -np.linspace(.166, .070, 6), .800, .024, 'check', 9, 18, (), .0, r, .5); hung(k, T(K[0] + .062, 1.974, 0) @ R('y', np.pi / 2), -np.linspace(.938, .742, 8), .815, .026, 'check', 9, 18, (6, 7), .0, r, .6)
    # ---- a towel over its rail
    with k.at(T(-.045, 1.175, B[3] - .062) @ R('y', np.pi)):
        path = [(-.0105 - .004 * (1 - t), -.295 * (1 - t), t) for t in np.linspace(0, .96, 8)] + [(.0112 * np.sin(a), .0112 * np.cos(a), 1) for a in np.linspace(-1.25, 1.25, 6)] + [(.0110 + .006 * t, -.46 * t, 1) for t in np.linspace(.03, 1, 14)]; xs = np.linspace(-.150, .150, 17)
        def sheet_(off):
            P = []
            for i, (z, y, _) in enumerate(path): d = min(1, abs(y) * 5); w = 1 - .10 * np.exp(-abs(y) * 9); f = .0085 * np.sin(xs * 38 + 1.3 + y * 2.5) + .0050 * np.sin(xs * 71 + y * 5); nz, ny = (z, y) if y > 0 else (np.sign(z), 0.); L = np.hypot(nz, ny); P.append(np.c_[xs * w + .012 * d * np.sin(y * 7), y + off * ny / L + 0 * xs + (.012 * np.sin(xs * 9) * d if i in (0, len(path) - 1) else 0), z + off * nz / L + (max(z, 0) > .0110) * d * (f + .008) - (z < -.0112) * d * .3 * f])
            return np.array(P)
        k.grid(sheet_(.0032), 'towel', 70); k.grid(sheet_(.0), 'towel', 70, flip=True); k.parts[-2]['q'] = k.parts[-2]['v'] * 0 + np.concatenate([np.c_[xs, 0 * xs + y, 0 * xs + z] for z, y, _ in path]); k.parts[-1]['q'] = k.parts[-2]['q']
    # ---- the bath mat, walked flat, with a fringe
    with k.at(T(-.115, 0, -.640) @ R('y', .13)):
        a, b = .300, .205; X, Z = np.linspace(-a, a, 12), np.linspace(-b, b, 9); P = np.array([[V(x + .006 * np.sin(z * 21), .0036 + .0012 * np.sin(x * 14 + z * 9) + (.010 * np.exp(-((x + z * .5 - .19) / .028) ** 2) if z < .02 else .010 * np.exp(-((x + z * .5 - .19) / .028) ** 2) * max(0, 1 - z / .15)), z + .005 * np.sin(x * 17)) for z in Z] for x in X]); k.grid(P, 'mat', 60, flip=True); ed = [*P[0], *P[1:, -1], *P[-1, -2::-1], *P[-2:0:-1, 0]]; k.loft([[q * V(1, 0, 1) for q in ed], ed], 'mat', (False, False), 50)
        for s in (-1, 1):
            for x in np.linspace(-b + .008, b - .008, 34): L = r.uniform(.018, .034); q = r.uniform(-.008, .008); k.tube([V(s * (a - .002), .0020, x), V(s * (a + L * .5), .0024, x + q * .4), V(s * (a + L), .0014, x + q)], [.0019, .0017, .0011], 'mat', 4)
    # ---- what is printed on them, and what has got into them
    im = Image.new('RGB', (512, 512), (178, 172, 146)); d = ImageDraw.Draw(im)
    for row in range(4):
        for col in range(4):
            x, y = col * 128 + 64 * (row % 2) + 32, row * 128 + 64; q = 1 if row % 2 else -1
            for ox in (0, 512, -512): X = x + ox; d.polygon([(X + q * 26, y), (X + q * 50, y - 17), (X + q * 44, y), (X + q * 50, y + 17)], fill=(38, 88, 92)); d.ellipse((X - 36, y - 13, X + 32, y + 13), fill=(44, 98, 100)); d.arc((X - q * 14 - 12, y - 12, X - q * 14 + 12, y + 12), -70 if q < 0 else 110, 70 if q < 0 else 250, fill=(178, 172, 146), width=2); d.ellipse((X - q * 26 - 4, y - 6, X - q * 26 + 2, y), fill=(200, 194, 168)); [d.arc((X - q * 2 + j * 11 - 8, y - 9, X - q * 2 + j * 11 + 4, y + 9), -60, 60, fill=(98, 146, 140), width=2) for j in range(-1, 3)]; [d.ellipse((X - q * (44 + 7 * j) - 2 - j, y - 18 - 13 * j - 2 - j, X - q * (44 + 7 * j) + 2 + j, y - 18 - 13 * j + 2 + j), outline=(74, 122, 122), width=2) for j in range(3)]
    ck = Image.new('RGB', (256, 256)); px = np.zeros((256, 256, 3)); o = np.arange(256) % 64 < 32; px[:] = (186, 170, 122); px[o] = px[o] * V(.86, .72, .42); px[:, o] = px[:, o] * V(.86, .72, .42); px[np.arange(256) % 64 == 48] *= .82; px[:, np.arange(256) % 64 == 48] *= .82; ck = Image.fromarray(px.astype(np.uint8))
    def mildew(g, C):
        h = 1.812 - g.q[:, 1]; a = fbm(np.c_[g.q[:, 0] * 9, g.q[:, 1] * 7, 0 * h + 5], 5); b = fbm(np.c_[g.q[:, 0] * 46, g.q[:, 1] * 40, 0 * h + 9], 4); C = mix(C, C * V(.66, .52, .33), step(.48, .70, fbm(np.c_[g.q[:, 0] * 3.1, g.q[:, 1] * 2.2, 0 * h + 1], 4)) * .8); k_ = .62 * step(.95, .0, h) + .75 * (a - .5) + .34 * (b - .5); C = mix(C, C * V(.55, .50, .36), step(.30, .46, k_) * .8); C = mix(C, (.020, .021, .015), step(.455, .52, k_) * .94); run = step(.60, .80, fbm(np.c_[g.q[:, 0] * 30, g.q[:, 1] * 1.1, 0 * h + 3], 3)); C = mix(C, C * V(.62, .47, .28), run * .6)
        top = step(.052, .049, g.q[:, 1]); C = C * (1 - .22 * step(.0022, .0008, np.abs(g.q[:, 1] - .050)))[:, None]; return mix(C, C * V(.94, .90, .80), top)
    def smoke(g, C): a = fbm(np.c_[g.q[:, 0] * 6, g.q[:, 1] * 5, g.q[:, 0] * 0 + 7], 5); C = mix(C, C * V(.70, .52, .30), step(.36, .72, a) * .9); C = mix(C, C * V(.42, .33, .22), step(.56, .80, g.q[:, 1]) * step(.40, .62, a + .12) * .9); C = mix(C, (.09, .055, .025), step(.665, .70, fbm(np.c_[g.q[:, 0] * 21, g.q[:, 1] * 18, g.q[:, 0] * 0 + 2], 4)) * .8); return C * (1 - .25 * step(.0016, .0006, np.abs(np.abs(g.q[:, 1] - .40) - .375)))[:, None]
    def terry(g):
        q = g.q; y = -q[:, 1]; C = np.tile(V(.42, .375, .30), (len(q), 1)) * (.78 + .34 * fbm(g.w * 60, 3))[:, None]; C = mix(C, V(.30, .13, .085), step(.004, .002, np.abs(np.abs(y - .385) - .016)) * .8 + step(.0045, .003, np.abs(y - .385)) * .8); a = fbm(g.w * V(11, 7, 11) + 3, 4); C = mix(C, C * V(.60, .44, .26), step(.46, .66, a)); C = mix(C, V(.085, .036, .020), step(.60, .64, a + .22 * step(.10, .34, y) - .06 * (q[:, 0] > .02)) * .85); C, r_ = _grime(g, C, np.full(len(q), .97), .7); return C, r_, np.zeros(len(q))
    def tufts(g): x, z = g.w[:, 0] / .0125, g.w[:, 2] / .0125; return (x + .25 * fbm(g.w * 90, 2)) % 1 - .5, (z + .5 * (np.floor(x) % 2)) % 1 - .5
    def shag(g): a, b = tufts(g); h = np.hypot(a, b); C = np.tile(V(.235, .285, .235), (len(h), 1)) * (.62 + .5 * step(.55, .1, h) + .30 * (fbm(g.w * 160, 3) - .5))[:, None]; w = fbm(g.w * 8 + 9, 5); C = mix(C, C * V(.66, .47, .28), step(.38, .62, w)); C = mix(C, V(.030, .024, .015), step(.56, .68, w + .10 * (fbm(g.w * 50, 3) - .5)) * .85); return C, np.full(len(h), .98), np.zeros(len(h))
    k.bake('motel_cloth', 1024, dict(fish=printed(im, .42, mildew, .50, 0., .66), check=printed(ck, .085, smoke, .92, 1., .88), towel=(terry, lambda g: .0011 * fbm(g.w * 420, 2)), mat=(shag, lambda g: .0024 * step(.6, .0, np.hypot(*tufts(g))) + .0008 * fbm(g.w * 300, 2))), 40, .010, .18, eyes=KITCHEN + BATH, away=.4, keep=('shower', 'net'), walls=shell())

def spray(im, d): W, H = im.size; d.rectangle((0, 0, W, H), fill=(60, 116, 96)); [(d.polygon([(x + 128, 40), (x + 60, 170), (x + 196, 170)], fill=(28, 70, 44)), d.text((x + W / 4, 190), 'PINE', fill=(232, 226, 196), font=letters(48), anchor='mm'), d.text((x + W / 4, 228), 'FRESH AIR', fill=(232, 226, 196), font=letters(20, True, 'Sans'), anchor='mm')) for x in (0, W // 2)]
def shampoo(im, d): W, H = im.size; d.rectangle((0, 0, W, H), fill=(196, 150, 52)); [(d.ellipse((x + 40, 60, x + 216, 200), fill=(226, 214, 176)), d.text((x + W / 4, 118), 'Halo', fill=(150, 84, 24), font=letters(52), anchor='mm'), d.text((x + W / 4, 164), 'SHAMPOO', fill=(90, 60, 30), font=letters(20, True, 'Sans'), anchor='mm')) for x in (0, W // 2)]
def balm(im, d): W, H = im.size; d.rectangle((0, 0, W, H), fill=(170, 70, 84)); [(d.rectangle((x + 50, 60, x + 206, 196), fill=(226, 206, 190)), d.text((x + W / 4, 128), 'Silk', fill=(130, 34, 50), font=letters(50), anchor='mm')) for x in (0, W // 2)]

# ---------------------------------------------------------------- out of the kitchen window: the car park at night, once for each light that can fall on it
def outside():
    """art/sign.png, worked out ray by ray. Red: what is there by the light of the street. Green: the sign, and what it lights. Blue: the word NO and its light. outside.gdshader hangs it 9 m away."""
    from PIL import Image, ImageDraw, ImageFont
    from embreex import rtcore_scene; from embreex.mesh_construction import TriangleMesh
    W, H = 1024, 768; r = np.random.RandomState(5); k = Kit(); G = -1.15; EYE = V(0, .45, 1.4)                         # x along the sill, y up from it, z towards us
    k.grid([[V(x, G + .03 * fbm(V([x * .3, 0, z * .3]), 3)[0] - .015, z) for z in np.linspace(-1, -46, 40)] for x in np.linspace(-34, 34, 40)], 'ground', 60)
    # the other wing: doors, windows, a roof on posts, a walk
    with k.at(T(-6.2, G, -17.5) @ R('y', .20)):
        k.box((0, 1.45, -2.), (19, 2.9, 4), 'wall', .01); k.box((0, 2.86, .55), (19.6, .16, 1.5), 'roof', .01); k.box((0, 3.05, -1.4), (19.8, .30, 5.6), 'roof', .02); k.box((0, .06, .75), (19.4, .12, 1.7), 'walk', .01)
        for i in range(6):
            x = -7.8 + 3.1 * i; k.rod((x + 1.3, .1, 1.2), (x + 1.3, 2.8, 1.2), .045, 'post', 8); k.box((x, 1.10, .02), (.92, 2.06, .07), 'door', .01); k.box((x, 1.12, .0), (1.10, 2.24, .06), 'trim', .01); k.box((x + 1.42, 1.50, .02), (1.30, 1.05, .05), 'trim', .01); k.box((x + 1.42, 1.50, .045), (1.16, .92, .02), 'lit' if i == 3 else 'glass', 0); k.box((x + 1.42, 1.50, .06), (.04, .92, .02), 'trim', 0); k.box((x + 1.42, .72, .20), (.70, .42, .40), 'unit', .02); k.rod((x + .62, 2.12, .03), (x + .62, 2.12, .14), .06, 'lamp' if i in (3, 4) else 'post', 10)
        k.box((6.6, .85, 1.0), (.9, 1.7, .8), 'unit', .03); [k.box((-5.2 + .7 * i, .40, 1.0), (.5, .06, .5), 'post', .02) for i in range(2)]; [k.box((-5.2 + .7 * i, .62, .78), (.5, .45, .05), 'post', .02) for i in range(2)]
    # two cars, long and low
    def car(m, tone, flat_=False):
        with k.at(m):
            up = [(-2.35, .52, .62), (-2.30, .46, .82), (-1.9, .44, .90), (-1.05, .44, .94), (-.95, .44, .95), (.95, .44, .93), (1.05, .44, .92), (2.0, .44, .86), (2.42, .46, .76), (2.48, .52, .62)]
            k.loft([[V(x, a, -.86), V(x, a - .06, -.80), V(x, a - .06, .80), V(x, a, .86), V(x, (a + b) / 2, .93), V(x, b - .05, .90), V(x, b, .82), V(x, b + .015, .0), V(x, b, -.82), V(x, b - .05, -.90), V(x, (a + b) / 2, -.93)] for x, a, b in up], tone, (True, True), 40)
            k.loft([[V(x0, y, -w), V(x0, y, w), V(x1, y, w), V(x1, y, -w)] for y, x0, x1, w in ((.92, -1.30, 1.12, .80), (1.32, -.86, .62, .64), (1.38, -.72, .46, .58), (1.40, -.55, .30, .50))], 'glass', (False, True), 20); k.box((-.12, 1.395, 0), (1.22, .035, 1.20), tone, .015)
            for x in (-.86, -.05, .62): [k.rod((x * 1.28 + .02, .92, s * .81), (x, 1.36, s * .63), .028, tone, 6) for s in (-1, 1)]
            for x in (-1.45, 1.50): [(k.rod((x, .33, s * .72), (x, .33, s * .90), .33, 'tyre', 18, .03), k.rod((x, .33, s * .89), (x, .33, s * .915), .19, 'bright', 14, .01)) for s in (-1, 1)]
            k.box((2.50, .50, 0), (.10, .13, 1.78), 'bright', .03); k.box((-2.40, .50, 0), (.10, .13, 1.78), 'bright', .03); [k.rod((2.42, .70, s * .62), (2.50, .70, s * .62), .10, 'bright', 12, .02) for s in (-1, 1)]; [k.box((-2.36, .70, s * .66), (.05, .12, .30), 'red', .01) for s in (-1, 1)]
    car(T(-1.15, G + (0), -9.6) @ R('y', -.42), 'car1'); car(T(-7.2, G, -14.4) @ R('y', 1.36), 'car2')
    # the sign on its two legs, a fence, poles, wires, a bin, weeds
    s0 = V(2.55, 2.55, -9.0)
    with k.at(T(*s0)):
        k.box((0, 0, -.16), (4.75, 2.55, .26), 'board', .06); k.box((0, 0, -.18), (4.95, 2.75, .16), 'rim', .05); [k.rod((x, 0, -.30), (x, G - s0[1], -.30), .085, 'post', 12) for x in (-1.5, 1.5)]; [k.rod((-1.5 * q, -1.4, -.30), (1.5 * q, G - s0[1] + .4, -.30), .02, 'post', 6) for q in (-1, 1)]
    for i in range(16): x = -22 + 3.0 * i; k.rod((x, G, -26), (x, G + 1.9, -26), .04, 'post', 6)
    for y in np.linspace(.1, 1.85, 14): k.rod((-23, G + y, -26), (24, G + y, -26), .008, 'post', 4)
    for x, z in ((-1.8, -30), (9.5, -24), (-16, -36)): k.rod((x, G, z), (x + .15, G + 8.6, z), .13, 'pole', 8, .01, .09); [k.box((x + .1, G + y, z), (2.0, .10, .10), 'pole', .01) for y in (7.7, 8.2)]
    for q in (-.8, 0., .8):
        for a, b in ((V(-1.7, 7.75, -30), V(9.6, 7.75, -24)), (V(-1.7, 7.75, -30), V(-16, 7.75, -36)), (V(9.6, 7.75, -24), V(26, 7.6, -16))): k.tube([a + (b - a) * t + V(q, G - .9 * 4 * t * (1 - t), 0) for t in np.linspace(0, 1, 9)], .012, 'pole', 3)
    for i in range(16): x, z = r.uniform(-28, 28), r.uniform(-44, -33); h = r.uniform(3, 7.5); k.lathe([(.0, h), (h * .10, h * .95), (h * .17, h * .86), (h * .25, h * .74), (h * .30, h * .62), (h * .33, h * .51), (h * .33, h * .40), (h * .29, h * .30), (h * .22, h * .22), (h * .05, h * .14), (h * .04, 0)], 'tree', 26, 60, lambda p, x=x, z=z, h=h: p * (1 + 1.1 * (fbm(p * 2.6 / max(h * .2, 1) + V(x, 0, z), 4)[:, None] - .5)) + V(x, G, z))
    for i in range(60): x, z = r.uniform(-9, 9), r.uniform(-12, -5.5); k.tube([V(x, G, z), V(x + r.uniform(-.1, .1), G + r.uniform(.06, .22), z + r.uniform(-.1, .1))], [.006, .001], 'tree', 3) if noise(V([x * .8, 0, z * .8]))[0] > .55 else None
    with k.at(T(5.6, G, -12.5) @ R('y', -.3)): k.box((0, .65, 0), (2.0, 1.2, 1.1), 'unit', .03); k.box((0, 1.28, 0), (2.1, .06, 1.2), 'post', .02, None, R('z', .05))
    A = dict(ground=.13, wall=.42, roof=.10, walk=.30, post=.16, door=.22, trim=.50, glass=.02, lit=.40, unit=.24, lamp=1., car1=.30, car2=.12, tyre=.03, bright=.62, red=.10, board=.11, rim=.30, pole=.07, tree=.05); tri = np.concatenate([p['v'][p['t']] for p in k.parts]); tone = np.concatenate([np.full(len(p['t']), A[p['mat']]) for p in k.parts]); kind = np.concatenate([np.full(len(p['t']), list(A).index(p['mat'])) for p in k.parts]); nn = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]); nn /= np.maximum(np.linalg.norm(nn, axis=1), 1e-12)[:, None]; sc = rtcore_scene.EmbreeScene(); TriangleMesh(sc, tri.astype(np.float32)); f32 = lambda a: np.ascontiguousarray(a, np.float32)
    # the tubes, drawn on the board: the same picture is the light source
    def word(what):
        S_ = 200; im = Image.new('L', (int(4.6 * S_), int(2.4 * S_))); d = ImageDraw.Draw(im); F = lambda n: ImageFont.truetype('/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf', n); at_ = lambda x, y: (im.width / 2 + x * S_, im.height / 2 - y * S_)
        if what == 'no': d.text(at_(-1.42, -.62), 'NO', font=F(104), fill=0, stroke_width=5, stroke_fill=255, anchor='mm')
        else: d.text(at_(0, .34), 'MOTEL', font=F(232), fill=0, stroke_width=7, stroke_fill=255, anchor='mm'); d.text(at_(.52, -.62), 'VACANCY', font=F(104), fill=0, stroke_width=5, stroke_fill=255, anchor='mm'); d.rounded_rectangle((10, 10, im.width - 11, im.height - 11), 34, outline=255, width=6)
        return np.asarray(im, float) / 255., S_
    tubes = {q: word(q) for q in ('motel', 'no')}
    def glow_(q, x, y): a, S_ = tubes[q]; u, v = (x - s0[0]) * S_ + a.shape[1] / 2, a.shape[0] / 2 - (y - s0[1]) * S_; return map_coordinates(a, [v, u], order=1, mode='constant')
    ax = (np.arange(W * 2) + .5) / (W * 2) * 11 - .46 * 11; ay = .6 - ((np.arange(H * 2) + .5) / (H * 2) - .56) * 8.25; X, Y = np.meshgrid(ax, ay); D = np.stack([X.ravel() - EYE[0], Y.ravel() - EYE[1], np.full(X.size, -9. - EYE[2])], -1); D /= np.linalg.norm(D, axis=1)[:, None]
    def hit(O, D): h = sc.run(f32(O), f32(D), output=True); return h['primID'], h['tfar'], h
    def light(P, N, z_, n=20):
        """What reaches these places: from the street (sky, a lamp far off, the bulbs by the doors), from the sign, from the word NO."""
        R_ = 0 * P[:, 0]; Gg, Bb = R_.copy(), R_.copy(); g = np.random.RandomState(3); O = P + N * .004
        for i in range(n): d = g.normal(size=P.shape); d /= np.linalg.norm(d, axis=1)[:, None]; d = d + N; d /= np.maximum(np.linalg.norm(d, axis=1), 1e-6)[:, None]; free = np.asarray(sc.run(f32(O), f32(d), dists=np.full(len(P), 14., np.float32), query='DISTANCE')) > 13.9; R_ += free * (.10 + .16 * clamp(d[:, 1], 0, 1)) / n
        def lamp(at_, power, soft=.0): L = np.asarray(at_) + g.normal(size=P.shape) * soft - O; l = np.linalg.norm(L, axis=1); L /= l[:, None]; free = np.asarray(sc.run(f32(O), f32(L), dists=np.maximum(l - .16, .01).astype(np.float32), query='DISTANCE')) > l - .17; return free * clamp((L * N).sum(1), 0, 1) * power / (l * l + .3)
        for i in range(4): R_ += lamp((13., 7., -13.), 46, .35) / 4
        for i in (3, 4): q = (T(-6.2, G, -17.5) @ R('y', .20) @ [-7.8 + 3.1 * i + .62, 2.12, .42, 1])[:3]; R_ += lamp(q, 1.9, .05)
        a, S_ = tubes['motel']
        for i in range(24): Gg += lamp(s0 + V(g.uniform(-2.2, 2.2), g.uniform(-1.1, 1.1), .10), 6.0) / 24
        for i in range(6): Bb += lamp(s0 + V(-1.42 + g.uniform(-.3, .3), -.62 + g.uniform(-.2, .2), .10), 1.5) / 6
        return R_, Gg, Bb
    def look_(O, D, deep=0):
        out = np.zeros((len(O), 3)); id_, t_, _ = hit(O, D); m = id_ >= 0; sky = ~m; out[sky, 0] = .030 + .050 * np.exp(-clamp(D[sky, 1], 0, 1) * 9) + .012 * fbm(D[sky] * V(5, 14, 5), 4)
        if not m.any(): return out
        P = O[m] + D[m] * t_[m, None]; N = nn[id_[m]]; N = np.where((N * D[m]).sum(1, keepdims=True) > 0, -N, N); K_ = kind[id_[m]]; a = tone[id_[m]] * (.70 + .6 * fbm(P * 2.3, 4)); names = list(A); is_ = lambda q: K_ == names.index(q); a = np.where(is_('wall'), a * (.75 + .25 * (np.abs((P[:, 1] / .20) % 1 - .5) < .44)), a); wet = fbm(P * V(.55, 0, .55) + 3, 4); a = np.where(is_('ground'), a * (.6 + .6 * fbm(P * 22, 3)) + .30 * (np.abs((P[:, 0] + P[:, 2] * .35 + 40) % 2.7 - 1.35) < .05) * (P[:, 2] > -13.5) * (P[:, 2] < -8.2) * (fbm(P * 9, 3) > .42), a)
        R_, Gg, Bb = light(P, N, K_); q = np.stack([R_, Gg, Bb], -1) * a[:, None]; q[is_('lit'), 0] = .55 * (.7 + .3 * (np.abs((P[is_('lit'), 0] * 9) % 1 - .5) < .4)); q[is_('lamp'), 0] = .9
        face = is_('board') & (N[:, 2] > .8); q[face, 1] += glow_('motel', P[face, 0], P[face, 1]); q[face, 2] += glow_('no', P[face, 0], P[face, 1])
        if deep == 0:                                                                                                    # wet asphalt, glass and paint mirror the rest
            shine = np.where(is_('ground'), step(.42, .52, wet) * .95 + .05, np.where(is_('glass') | is_('lit'), .55, np.where(is_('car1') | is_('car2') | is_('bright'), .35, 0.))); j = np.nonzero(shine > .02)[0]
            if len(j):
                n_ = N[j] + np.where(is_('ground')[j, None], .05, .0) * (np.stack([fbm(P[j] * 9, 2), 0 * j + .5, fbm(P[j] * 9 + 7, 2)], -1) - .5); n_ /= np.linalg.norm(n_, axis=1)[:, None]; d = D[m][j]; c_ = -(d * n_).sum(1); d = d + 2 * c_[:, None] * n_; fr = .06 + .94 * (1 - clamp(c_, 0, 1)) ** 4; q[j] += look_(P[j] + N[j] * .01, d, 1) * (shine[j] * fr)[:, None] * 1.9
        far = np.exp(-t_[m] / 60); q[:, 0] = q[:, 0] * far + .045 * (1 - far); out[m] = q; return out
    im = np.concatenate([look_(np.tile(EYE, (len(d), 1)), d) for d in np.array_split(D, 24)]).reshape(H * 2, W * 2, 3); im = im.reshape(H, 2, W, 2, 3).mean((1, 3)); im[..., 1] += .9 * gaussian_filter(im[..., 1] * (im[..., 1] > .3), 5) + 1.1 * gaussian_filter(im[..., 1] * (im[..., 1] > .3), 26); im[..., 2] += .9 * gaussian_filter(im[..., 2] * (im[..., 2] > .3), 5) + 1.1 * gaussian_filter(im[..., 2] * (im[..., 2] > .3), 26)
    im[..., 0] = 1 - np.exp(-2.6 * im[..., 0]); Image.fromarray(np.round(clamp(im, 0, 1) * 255).astype(np.uint8)).save(os.path.join(HERE, '..', 'art', 'sign.png'), optimize=True); print('sign', im.reshape(-1, 3).mean(0), len(tri))

# ---------------------------------------------------------------- how much light gets to the walls, floors and ceilings
SPAN = 6.4                                                                                                             # metres across one picture
def faces(r):
    """Where each side of a room lies in its picture: (way it faces, width, height) -> corner, in metres. dressing.gd has the same list."""
    w, d = r[1] - r[0], r[3] - r[2]; a, g = .03, .04; b = a + w + g; return dict(front=(a, a, w, TALL), back=(a, a + TALL + g, w, TALL), floor=(a, a + 2 * TALL + 2 * g, w, d), ceiling=(b, a, w, d), left=(b, a + d + g, d, TALL), right=(b + d + g, a + d + g, d, TALL))
def load_tris(name, skip=(), only=None):
    raw = open(os.path.join(OUT, name + '.glb'), 'rb').read(); n = struct.unpack('<I', raw[12:16])[0]; g = json.loads(raw[20:20 + n]); body = raw[28 + n:]; out = []
    def get(i): a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]; c = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]; ty = {5126: np.float32, 5123: np.uint16, 5125: np.uint32}[a['componentType']]; return np.frombuffer(body, ty, a['count'] * c, v['byteOffset'] + a.get('byteOffset', 0)).reshape(-1, c)
    for q in g['nodes']:
        if q['name'] in skip or only and q['name'] not in only: continue
        m = g['meshes'][q['mesh']]['primitives'][0]; out.append(get(m['attributes']['POSITION'])[get(m['indices']).reshape(-1, 3)].astype(float) + (0 if only else np.array(q.get('translation', (0, 0, 0)))))
    return np.concatenate(out)
def shade():
    from PIL import Image
    from embreex import rtcore_scene; from embreex.mesh_construction import TriangleMesh
    things = [load_tris(q, skip) for q, skip in (('motel_units', ()), ('motel_fridge', ()), ('motel_room', ()), ('motel_doors', ('door',)), ('motel_bath', ('bulb', 'tap', 'rose')), ('motel_cloth', ()))] + [load_tris('motel_phone', only=('phone',)) + V(-.36, 1.40, .05)]
    things += [box_tris((.66, .70, -1.32), (1.15, .845, -.80)), box_tris((.88, .0, -1.14), (1.06, .75, -.98)), box_tris((1.04, 1.20, -1.26), (1.15, 1.70, -.86)), shell()]; sc = rtcore_scene.EmbreeScene(); TriangleMesh(sc, np.concatenate(things).astype(np.float32)); f32 = lambda a: np.ascontiguousarray(a, np.float32); n = 1024; g = np.random.RandomState(4)
    for name, room in (('k', K), ('b', B)):
        x0, x1, z0, z1 = room; im = np.ones((n, n)); got = np.zeros((n, n), bool); u = (np.arange(n) + .5) / n * SPAN; U, W_ = np.meshgrid(u, u)
        for side, (a, b, w, h) in faces(room).items():
            m = (U > a - .02) & (U < a + w + .02) & (W_ > b - .02) & (W_ < b + h + .02); p, q = clamp(U[m] - a, .002, w - .002), clamp(W_[m] - b, .002, h - .002); o = 0 * p
            P, N = dict(front=(np.c_[x0 + p, q, o + z1], (0, 0, -1)), back=(np.c_[x0 + p, q, o + z0], (0, 0, 1)), floor=(np.c_[x0 + p, o, z0 + q], (0, 1, 0)), ceiling=(np.c_[x0 + p, o + TALL, z0 + q], (0, -1, 0)), left=(np.c_[o + x0, q, z0 + p], (1, 0, 0)), right=(np.c_[o + x1, q, z0 + p], (-1, 0, 0)))[side]; N = V(*N); O = P + N * .0025; ao = 0 * o
            for i in range(96): d = g.normal(size=P.shape); d /= np.linalg.norm(d, axis=1)[:, None]; d = d + N; d /= np.maximum(np.linalg.norm(d, axis=1), 1e-6)[:, None]; t = np.minimum(np.asarray(sc.run(f32(O), f32(d), dists=np.full(len(P), .85, np.float32), query='DISTANCE')), .85) / .85; ao += t ** .6 / 96
            v = clamp(ao / .97, 0, 1) ** (1.35 if name == 'k' else 1.8)
            if name == 'k':                                                                                             # the light tube hangs still, so its shadows can be painted on
                vis = 0 * o
                for i in range(28): L = np.c_[-.75 + 1.1 * (i + g.rand(len(P))) / 28, np.full(len(P), 2.225), .85 + g.uniform(-.02, .02, len(P))] - O; l = np.linalg.norm(L, axis=1); L /= l[:, None]; vis += (np.asarray(sc.run(f32(O), f32(L), dists=(l - .02).astype(np.float32), query='DISTANCE')) > l - .03) / 28
                v = v * (.36 + .64 * vis) if side != 'ceiling' else v
            if name == 'k' and side == 'front': X, Y = P[:, 0], P[:, 1]; k_ = np.maximum(np.maximum(-.45 - X, X - .15), np.maximum(.73 - Y, Y - 1.83)); v = mix(v[:, None], np.ones((len(v), 1)), step(.22, .0, k_))[:, 0]           # the loose width of paper has no shade of its own
            im[m] = v; got |= m
        k_ = gaussian_filter(got.astype(float), 1.6); im = np.where(got, gaussian_filter(np.where(got, im, 0), 1.6) / np.maximum(k_, 1e-6), 1); im = im.reshape(n // 2, 2, n // 2, 2).mean((1, 3)); Image.fromarray(np.round(im * 255).astype(np.uint8)).save(os.path.join(OUT, f'motel_shade_{name}.png'), optimize=True); print('shade', name, im.min(), im.mean())

# prints
def tinprint(im, d, bg, ink, word):
    W, H = im.size; d.rectangle((0, 0, W, H), fill=bg)
    for x in (0, W // 2):
        d.ellipse((x + 40, 46, x + W // 2 - 40, H - 46), outline=ink, width=5); d.ellipse((x + 52, 58, x + W // 2 - 52, H - 58), outline=ink, width=2); d.text((x + W / 4, H * .47), word, fill=ink, font=letters(62 if len(word) < 5 else 40), anchor='mm'); d.text((x + W / 4, H * .67), 'FINEST QUALITY', fill=ink, font=letters(15), anchor='mm')
    for y in (14, 24, H - 26, H - 16): d.line((0, y, W, y), fill=ink, width=3)
def soup(im, d, bg, word):
    W, H = im.size; d.rectangle((0, 0, W, H), fill=(224, 212, 184)); d.rectangle((0, 0, W, H * .48), fill=bg)
    for x in (0, W // 2): d.text((x + W / 4, H * .25), 'Merrow', fill=(236, 222, 186), font=letters(58), anchor='mm'); d.ellipse((x + W / 4 - 30, H * .40, x + W / 4 + 30, H * .40 + 60), fill=(206, 164, 72), outline=(120, 84, 30), width=3); d.text((x + W / 4, H * .74), word, fill=bg, font=letters(34), anchor='mm'); d.text((x + W / 4, H * .89), 'SOUP', fill=(60, 48, 38), font=letters(24), anchor='mm')
def flakes(im, d):
    W, H = im.size; d.rectangle((0, 0, W, H), fill=(214, 160, 46)); d.rectangle((0, H * .72, W, H), fill=(178, 62, 26)); d.text((W / 2, H * .15), 'GOLDEN', fill=(140, 40, 18), font=letters(52), anchor='mm'); d.text((W / 2, H * .28), 'FLAKES', fill=(140, 40, 18), font=letters(58), anchor='mm'); r = np.random.RandomState(2)
    d.ellipse((W * .16, H * .46, W * .84, H * .76), fill=(236, 226, 204), outline=(80, 96, 128), width=6)
    for _ in range(120): a, q = r.rand() * 6.3, r.rand() ** .5; x, y = W * .5 + W * .29 * q * np.cos(a), H * .56 + H * .065 * q * np.sin(a); d.polygon([(x + r.randn() * 9, y + r.randn() * 6) for _ in range(5)], fill=(200 + r.randint(30), 140 + r.randint(30), 50))
    d.text((W / 2, H * .87), 'NET WT 12 OZ', fill=(236, 210, 150), font=letters(24), anchor='mm')
def soap(im, d): W, H = im.size; d.rectangle((0, 0, W, H), fill=(120, 150, 70)); [(d.rectangle((x + 30, 60, x + W // 2 - 30, 190), fill=(226, 218, 180)), d.text((x + W / 4, 105), 'Zest', fill=(60, 110, 40), font=letters(54), anchor='mm'), d.text((x + W / 4, 160), 'DISH LIQUID', fill=(60, 80, 40), font=letters(18, True, 'Sans'), anchor='mm')) for x in (0, W // 2)]
def bleach(im, d): W, H = im.size; d.rectangle((0, 0, W, H), fill=(214, 206, 180)); [(d.rectangle((x + 24, 70, x + W // 2 - 24, 210), fill=(36, 60, 116)), d.text((x + W / 4, 115), 'BLEACH', fill=(232, 226, 206), font=letters(44, True, 'Sans'), anchor='mm'), d.text((x + W / 4, 170), 'POISON', fill=(210, 60, 40), font=letters(28, True, 'Sans'), anchor='mm')) for x in (0, W // 2)]
def trapbox(im, d): W, H = im.size; d.rectangle((0, 0, W, H), fill=(196, 160, 40)); d.rectangle((14, 14, W - 14, H - 14), outline=(30, 24, 20), width=6); d.text((W / 2, H * .35), 'ROACH', fill=(30, 24, 20), font=letters(56, True, 'Sans'), anchor='mm'); d.text((W / 2, H * .62), 'HOTEL', fill=(150, 30, 20), font=letters(56, True, 'Sans'), anchor='mm')
def dial(im, d):
    W, H = im.size; d.rectangle((0, 0, W, H), fill=(206, 196, 160))
    for i in range(12): a = i * np.pi / 6; d.text((W / 2 + W * .38 * np.sin(a), H / 2 - H * .38 * np.cos(a)), str(i or 12), fill=(40, 34, 26), font=letters(15), anchor='mm')

if __name__ == '__main__':
    for q in sys.argv[1:] or ['units', 'fridge', 'room', 'doors', 'phone', 'bath', 'cloths', 'outside', 'shade']: globals()[q]()
