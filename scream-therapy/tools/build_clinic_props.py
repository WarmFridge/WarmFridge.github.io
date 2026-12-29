#!/usr/bin/env python3
"""What stands and hangs in the eye clinic ("The Eye of the Needle"): python3 tools/build_clinic_props.py [room chair mask rest tools loupes draw clipboard prints shade]
You sit at the origin and look along -z at the letter chart. The room is ROOM: left, right, front (with the door and the chart), back. Put in place by episodes/eye_of_the_needle/."""
import os, sys
import numpy as np
from hard import *
from hard import OUT, _grime, _o
from build_motel_props import rrect, slab, bowl, hinge, knob, pull, china, greasy, gloss, plated, steel, load_tris
ROOM = (-1.90, 1.90, -3.30, 1.10); TALL = 2.70; DOOR = (-1.52, -.68, 2.06); SKY = (-.45, .45, -1.75, -.95); WINDOW = (-1.10, -.20, 1.12, 1.96)            # the door in the front wall, the roof light
SEAT = [(x, y, z) for x in (-.25, 0, .25) for y in (1.05, 1.25, 1.45) for z in (-.25, 0, .2)]
tau = 2 * np.pi; HAND = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'art/covered_by_your_grace.ttf')

def quad(a, b, c, d): a, b, c, d = (np.asarray(q, float) for q in (a, b, c, d)); return [(a, b, c), (a, c, d)]
def shell():
    """The walls, so that they shade what stands against them."""
    l, r, f, b = ROOM; H = TALL; t = quad((l, 0, f), (r, 0, f), (r, 0, b), (l, 0, b)) + quad((l, 0, f), (l, H, f), (l, H, b), (l, 0, b)) + quad((r, 0, f), (r, H, f), (r, H, b), (r, 0, b)) + quad((l, 0, b), (r, 0, b), (r, H, b), (l, H, b))
    t += quad((l, 0, f), (DOOR[0], 0, f), (DOOR[0], H, f), (l, H, f)) + quad((DOOR[1], 0, f), (r, 0, f), (r, H, f), (DOOR[1], H, f)) + quad((DOOR[0], DOOR[2], f), (DOOR[1], DOOR[2], f), (DOOR[1], H, f), (DOOR[0], H, f)) + quad((DOOR[0], 0, f - .06), (DOOR[1], 0, f - .06), (DOOR[1], DOOR[2], f - .06), (DOOR[0], DOOR[2], f - .06))
    x0, x1, z0, z1 = SKY; t += quad((l, H, f), (r, H, f), (r, H, z0), (l, H, z0)) + quad((l, H, z1), (r, H, z1), (r, H, b), (l, H, b)) + quad((l, H, z0), (x0, H, z0), (x0, H, z1), (l, H, z1)) + quad((x1, H, z0), (r, H, z0), (r, H, z1), (x1, H, z1)); return np.array(t)

def ring(r, n, z=0., sq=1.): return [V(r * np.cos(a), r * np.sin(a) * sq, z) for a in np.arange(n) / n * tau]
def turned(k, prof, mat, n=24, angle=40):
    """A lathe about z: (radius, z) from the front backwards."""
    with k.at(R('x', np.pi / 2)): k.lathe(prof, mat, n, angle)
def knurl(k, r, d, mat, teeth=28):
    """A milled knob about z, d thick, its face at z = 0."""
    k.loft([[V((q * (1 - .045 * (i % 2))) * np.cos(a), (q * (1 - .045 * (i % 2))) * np.sin(a), z) for i, a in enumerate(np.arange(teeth * 2) / (teeth * 2) * tau)] for q, z in ((r * .97, -d), (r, -d + .001), (r, -.001), (r * .95, 0))], mat, (True, True), 30)

# ---------------------------------------------------------------- the room
def room():
    k = Kit(); l, r, f, b = ROOM; rs = np.random.RandomState(4)
    # ---- the door and its frame: ground glass from the waist up, the name on the other side
    for x, s in ((DOOR[0], -1), (DOOR[1], 1)): k.box((x + s * .045, DOOR[2] / 2, f + .012), (.09, DOOR[2], .034), 'paint', .004, 1); k.box((x + s * .080, DOOR[2] / 2 + .02, f + .020), (.016, DOOR[2] + .04, .030), 'paint', .005, 1); k.box((x - s * .004, DOOR[2] / 2, f - .03), (.012, DOOR[2], .080), 'paint', .002, 1)
    k.box(((DOOR[0] + DOOR[1]) / 2, DOOR[2] + .045, f + .012), (DOOR[1] - DOOR[0] + .18, .09, .034), 'paint', .004, 0); k.box(((DOOR[0] + DOOR[1]) / 2, DOOR[2] + .088, f + .020), (DOOR[1] - DOOR[0] + .20, .018, .034), 'paint', .005, 0)
    k.box(((DOOR[0] + DOOR[1]) / 2, .008, f - .02), (DOOR[1] - DOOR[0], .016, .10), 'worn', .003, 0)
    W, H, t = DOOR[1] - DOOR[0] - .008, DOOR[2] - .016, .038; hx = V(DOOR[0] + .004, .012, f - .012); k.pivot = {'door': hx, 'glass': hx, 'hand': V(1.30, 2.10, f + .03)}
    with k.node('door'), k.at(T(*hx)):
        for x in (.055, W - .055): k.box((x, H / 2, 0), (.11, H, t), 'paint', .003, 1)
        for y, h in ((.10, .20), (.90, .14), (H - .055, .11)): k.box((W / 2, y, 0), (W - .22, h, t - .001), 'paint', .002, 0)
        k.box((W / 2, .515, 0), (W - .20, .64, .014), 'paint', 0, 1)
        for s in (1, -1):
            for x0, y0, x1, y1 in ((.11, .20, W - .11, .83), (.11, .97, W - .11, H - .11)): k.trim([(x0, y0), (x0, y1), (x1, y1), (x1, y0)], [(.0, s * .004), (.0, s * .019), (-.007, s * .017), (-.012, s * .010), (-.013, s * .004)], 'paint', True)
            with k.at(T(W - .055, .985, s * t / 2) @ (S(1) if s > 0 else R('y', np.pi))): slab(k, .046, .190, .005, ((0, 0), (0, .002), (.002, .0035)), 'brass', 2); k.to(T(0, .045, 0)); knob(k, .026, .046, 'brass', .020)
        for y in (.25, 1.0, 1.80):
            with k.at(T(.0, y, t / 2 + .001)): hinge(k, .09, .0055, 'brass')
    with k.node('glass'), k.at(T(*hx)): k.box((W / 2, (.97 + H - .11) / 2, 0), (W - .215, H - .11 - .97 + .01, .004), 'white', 0, 1)
    # ---- skirting, a rail at the height of a trolley, a rail to hang pictures from
    P = [(l, b), (l, f), (DOOR[0] - .09, f)], [(DOOR[1] + .09, f), (r, f), (r, b)]
    for y0, prof, m in ((0, [(0, 0), (.022, 0), (.022, .11), (.016, .125), (.008, .132), (0, .135)], 'paint'), (1.02, [(0, 0), (.010, .003), (.026, .012), (.030, .030), (.024, .046), (.010, .056), (0, .060)], 'paint'), (2.28, [(0, 0), (.010, .002), (.020, .014), (.022, .026), (.008, .040), (0, .042)], 'paint')):
        for path in P:
            rr = []
            for i, q in enumerate(path):
                q = V(q[0], 0, q[1]); a = V(path[max(i - 1, 0)][0], 0, path[max(i - 1, 0)][1]); c = V(path[min(i + 1, len(path) - 1)][0], 0, path[min(i + 1, len(path) - 1)][1]); d0 = q - a; d1 = c - q; d0 = d0 / np.linalg.norm(d0) if i else d1 / np.linalg.norm(d1); d1 = d1 / np.linalg.norm(d1) if i < len(path) - 1 else d0
                n0, n1 = V(-d0[2], 0, d0[0]), V(-d1[2], 0, d1[0]); m_ = n0 + n1; m_ /= max(m_ @ n0, .3); rr.append([q + m_ * u + V(0, y0 + h, 0) for u, h in prof])
            for u, v in zip(rr, rr[1:]): k.loft([u, v], m, (True, True), 35)
    # ---- the letter chart in its box. Its glass is lit from the script
    with k.at(T(.30, 1.52, f)):
        for x in (-.262, .262): k.box((x, 0, .055), (.020, .90, .110), 'tinbox', .003, 1)
        for y in (-.440, .440): k.box((0, y, .055), (.544, .020, .110), 'tinbox', .003, 0)
        k.trim([(-.250, -.428), (-.250, .428), (.250, .428), (.250, -.428)], [(0, .098), (-.018, .098), (-.018, .112), (-.003, .116), (0, .112)], 'tinbox', True); [k.bolt((x, y, .112), (0, 0, 1), .0042, 'chrome') for x in (-.24, .24) for y in (-.418, 0, .418)]
        k.tube(curve([V(.10, .45, .05), V(.10, .62, .05), V(.10, 1.17, .04)], 3), .007, 'cable', 7)
        for i in range(7): k.box((-.12 + .04 * i, .4515, .055), (.022, .001, .050), 'gap', 0, 2)
    # ---- a clock that is a little slow
    with k.at(T(1.30, 2.10, f)):
        turned(k, [(.0, .026), (.128, .026), (.130, .040), (.140, .046), (.150, .042), (.155, .028), (.155, .0)], 'tinbox', 40)
    # ---- the cupboard on the right with what it keeps: trays of glass eyes, bottles, a plaster eye twenty times life size
    x1, z0, z1 = r, -2.72, -1.52; d = .36; zc, w = (z0 + z1) / 2, z1 - z0
    k.box((x1 - d / 2 - .01, .06, zc), (d - .06, .12, w - .04), 'gap', .002, 2); k.box((x1 - d / 2, .48, zc), (d, .74, w), 'cab', .004, 1); k.box((x1 - d / 2 - .012, .872, zc), (d + .036, .034, w + .03), 'top', .006, 2)
    for i in range(3):
        for y, h in ((.245, .22), (.485, .22), (.725, .20)):
            with k.at(T(x1 - d - .001, y, z0 + w * (i + .5) / 3) @ R('y', -np.pi / 2)): k.box((0, 0, 0), (w / 3 - .012, h, .018), 'cab', .003, 0); k.to(T(0, .01, .010)); k.to(R('z', np.pi / 2)); pull(k, .070, .020, .0042, 'chrome')
    for z in (z0 + .009, z1 - .009): k.box((x1 - .13, 1.46, z), (.26, 1.13, .018), 'cab', .003, 1)
    for y in (.90, 1.16, 1.42, 1.70, 2.02): k.box((x1 - .13, y, zc), (.255 if y in (.90, 2.02) else .23, .014 if y > .9 else .012, w - .02), 'cab', .002, 2)
    k.box((x1 - .040, 1.46, zc), (.006, 1.12, w - .02), 'cab', 0, 1)
    for i in (0, 1):
        with k.at(T(x1 - .262, 1.46, z0 + w * (i + .5) / 2) @ R('y', -np.pi / 2)): a, h = w / 4 - .004, .555; k.trim([(-a, -h), (-a, h), (a, h), (a, -h)], [(0, -.008), (0, .008), (-.030, .010), (-.034, .004), (-.034, -.008)], 'cab', True); k.to(T((.5 - i) * -2 * (a - .017), 0, .009)); pull(k, .060, .016, .0038, 'chrome')
    for j, (y, n) in enumerate(((1.167, 9), (1.427, 9))):                                                # glass eyes in rows, all looking at the chair
        k.box((x1 - .135, y + .010, zc), (.17, .020, w - .16), 'tray', .003, 2)
    for i in range(7):
        z = z0 + .12 + i * .165 + rs.uniform(-.02, .02); h, q = rs.uniform(.10, .19), rs.uniform(.022, .034)
        with k.at(T(x1 - .13 + rs.uniform(-.03, .03), 1.708, z)): k.lathe([(.0, h + .030), (q * .55, h + .030), (q * .58, h + .012), (q * .40, h + .010), (q * .40, h), (q * .90, h - .016), (q, h - .030), (q, .004), (q * .92, 0), (.0, 0)], ('brown', 'blue', 'brown', 'white')[i % 4], 18, 40)
    with k.at(T(x1 - .17, .908, z1 - .24) @ R('y', -1.25)):
        k.lathe([(.0, .016), (.045, .016), (.066, .012), (.070, .004), (.070, .0), (.0, .0)], 'wood', 28); k.rod((0, .014, 0), (0, .075, 0), .006, 'brass', 10); k.to(T(0, .160, 0))
        turned(k, [(.0, .0985), (.030, .0935), (.0420, .0850), (.0440, .0745), (.0600, .0610), (.0780, .0350), (.0860, .0), (.0780, -.0360), (.0560, -.0650), (.0240, -.0830), (.0150, -.1100), (.0130, -.1300), (.0, -.1300)], 'plaster', 36, 60)
        for a in np.arange(4) / 4 * tau + .4: k.tube(curve([V(.081 * np.cos(a), .081 * np.sin(a), .032), V(.0875 * np.cos(a), .0875 * np.sin(a), -.006), V(.068 * np.cos(a), .068 * np.sin(a), -.054), V(.030 * np.cos(a), .030 * np.sin(a), -.082), V(.016 * np.cos(a), .016 * np.sin(a), -.106)], 3), .0085, 'muscle', 8, flat=.5)
    # ---- the washbasin on the left, taps for elbows, a towel, a mirror that shows nothing much
    with k.at(T(l, 0, -2.25) @ R('y', np.pi / 2)):
        bowl(k, ((.229, .159, .060, .8835), (.226, .157, .058, .872), (.210, .148, .060, .800), (.150, .110, .060, .752), (.050, .040, .030, .742)), 'china'); k.parts[-1]['stay'] = True
        k.parts[-1]['v'] = k.parts[-1]['v'] + (put(k._m, V(0, 0, .215)) - put(k._m, V(0, 0, 0)))
        P = lambda q, y, e: [V(x, y, .215 + z) for x, z in rrect(.56 - 2 * q, .42 - 2 * q, .07, 5)]
        k.loft([P(.13, .69, 0), P(.07, .72, 0), P(.02, .80, 0), P(.0, .862, 0), P(.0, .884, 0), P(.008, .890, 0), P(.045, .8895, 0), P(.050, .880, 0)], 'china', (True, False), 45)
        k.rod((0, .74, .215), (0, .42, .215), .019, 'chrome', 14); k.tube(curve([V(0, .43, .215), V(0, .37, .215), V(0, .35, .17), V(0, .40, .12), V(0, .42, .0)], 3), .019, 'chrome', 12)
        for s in (-1, 1): k.rod((s * .09, .90, .035), (s * .09, 1.02, .035), .010, 'chrome', 12); k.tube(curve([V(s * .09, 1.02, .035), V(s * .10, 1.035, .06), V(s * .14, 1.045, .17)], 3), [.008, .008, .007, .007, .007, .008, .010], 'chrome', 10, flat=.55)
        k.tube(curve([V(0, .89, .035), V(0, 1.00, .035), V(0, 1.07, .06), V(0, 1.075, .12), V(0, 1.045, .155), V(0, 1.02, .160)], 3), .0095, 'chrome', 12)
        k.trim([(-.20, 1.20), (-.20, 1.72), (.20, 1.72), (.20, 1.20)], [(0, .0), (0, .010), (-.006, .016), (-.020, .016), (-.024, .0)], 'chrome', True); k.box((0, 1.46, .004), (.39, .51, .006), 'pane', 0, 1)
        k.rod((.36, 1.12, .06), (.72, 1.12, .06), .007, 'chrome', 10); [k.rod((x, 1.12, .0), (x, 1.12, .062), .008, 'chrome', 10) for x in (.37, .71)]
        k.grid([[V(x, 1.128 - abs(t_) * (.40 if t_ > 0 else .34), .06 + (.012 if t_ > 0 else -.012) + .010 * np.sin(x * 40 + t_ * 5) * min(abs(t_) * 3, 1)) for x in np.linspace(.40, .66, 16)] for t_ in np.linspace(-1, 1, 17)], 'towel', 70); k.parts[-1]['stay'] = True
    # ---- prints: the eye in section, how to wash your hands
    for x, y, z, w_, h_, ry, m in ((l, 1.66, -.42, .46, .62, np.pi / 2, 'section'), (.88, 1.62, f, .33, .42, 0, 'photo'), (l, 1.62, -1.22, .34, .46, np.pi / 2, 'colour'), (1.30, 1.50, f, .30, .42, 0, 'wash')):
        with k.at(T(x, y, z) @ R('y', ry)): k.trim([(-w_ / 2, -h_ / 2), (-w_ / 2, h_ / 2), (w_ / 2, h_ / 2), (w_ / 2, -h_ / 2)], [(0, 0), (0, .012), (-.004, .017), (-.012, .016), (-.016, .008), (-.016, 0)], 'wood', True)
    k.box((.88, 1.372, f + .003), (.17, .030, .004), 'brass', .001, 0); [k.bolt((.88 + x, 1.372, f + .005), (0, 0, 1), .0022, 'brass') for x in (-.078, .078)]
    # ---- the window in the right wall. There is another room like this one
    with k.at(T(r, (WINDOW[2] + WINDOW[3]) / 2, (WINDOW[0] + WINDOW[1]) / 2) @ R('y', -np.pi / 2)):
        a, h = (WINDOW[1] - WINDOW[0]) / 2, (WINDOW[3] - WINDOW[2]) / 2; k.trim([(-a, -h), (-a, h), (a, h), (a, -h)], [(.004, .0), (.004, .016), (-.012, .024), (-.050, .024), (-.058, .018), (-.060, .0)], 'paint', True); k.box((0, -h - .072, .030), (2 * a + .16, .024, .075), 'paint', .005, 0)
    # ---- the roof light
    x0, x1_, z0_, z1_ = SKY; H = TALL
    for a, b_ in (((x0, z0_), (x1_, z0_)), ((x1_, z0_), (x1_, z1_)), ((x1_, z1_), (x0, z1_)), ((x0, z1_), (x0, z0_))):
        a, b_ = V(a[0], 0, a[1]), V(b_[0], 0, b_[1]); d_ = b_ - a; m_ = (a + b_) / 2; L = np.linalg.norm(d_); ax = 0 if abs(d_[0]) > .1 else 2; sz = V(.018, .30, .018); sz[ax] = L; k.box((m_[0], H + .15, m_[2]), sz, 'paint', .002, ax); sz = V(.07, .016, .07); sz[ax] = L + .07; k.box((m_[0], H - .004, m_[2]), sz, 'paint', .004, ax)
    for x in (-.15, .15): k.box((x, H + .27, (z0_ + z1_) / 2), (.022, .034, z1_ - z0_), 'paint', .004, 2)
    # ---- a radiator under nothing, a bin, a coat on a hook by the door
    with k.at(T(l + .075, 0, -.35)):
        for i in range(9): k.loft([[V(x * .055, y, z * .020 + (i - 4) * .050) for x, z in ring(1, 12)[0:0] or [(np.cos(a), np.sin(a)) for a in np.arange(12) / 12 * tau]] for y in (.10, .115, .60, .615)], 'radiator', (True, True), 60)
        for y in (.15, .56): k.rod((0, y, -.22), (0, y, .22), .017, 'radiator', 12)
        k.rod((0, .02, .25), (0, .15, .25), .009, 'radiator', 10); k.rod((0, .15, .20), (0, .15, .26), .011, 'radiator', 10)
    with k.at(T(.55, 0, f + .20)): k.lathe([(.0, .34), (.10, .34), (.118, .33), (.120, .32), (.120, .02), (.112, .0), (.0, .0)], 'bin', 32); k.box((0, .018, .125), (.05, .010, .04), 'gap', .003, 0)
    with k.at(T(-.42, 1.70, f)):
        k.box((0, 0, .010), (.30, .07, .018), 'paint', .004, 0)
        for x in (-.09, .09): k.tube(curve([V(x, .0, .018), V(x, -.012, .045), V(x, -.030, .060), V(x, -.022, .082), V(x, .004, .086)], 3), .0045, 'brass', 8); k.bolt((x, .022, .019), (0, 0, 1), .004, 'brass')
    k.bake('clinic_room', 2048, dict(paint=greasy(washed(gloss((.60, .625, .56), .30), (.55, .575, .51), .55), lambda w: .9 * np.exp(-(((w[:, 0] - DOOR[1] + .06) / .06) ** 2 + ((w[:, 1] - 1.05) / .22) ** 2 + ((w[:, 2] - f) / .1) ** 2))), worn=wood((.24, .17, .11), wear=1.), brass=brass(shine=.45), white=flat((.80, .82, .78), .55, 0, .3), tinbox=paint((.60, .60, .53), .22, rust=.4), chrome=plated(.35), cable=rubber(), gap=flat((.012, .011, .010), .9, 0, .2),
        cab=enamel((.62, .635, .58), .22), top=steel(scale=.4), tray=flat((.055, .075, .10), .85, 0, .5), brown=flat((.12, .050, .014), .10, 0, .4), blue=flat((.030, .060, .16), .10, 0, .4), wood=wood((.22, .125, .065), (.085, .045, .025)), plaster=bigeye(), muscle=flat((.42, .10, .075), .45, 0, 1.), china=china((.72, .71, .66), .6), pane=pane((.16, .18, .18), .35), towel=cloth((.62, .64, .62)),
        radiator=paint((.60, .60, .54), .35, rust=.7), bin=enamel((.60, .62, .58), .3)), 40, .012, .35, eyes=SEAT, away=.35, keep=('glass',), walls=shell(), loose=('door',))

def washed(m, tone, k):
    """The same stuff, cleaner."""
    def c(g): C, r, z = m[0](g); return mix(C, np.asarray(tone) * (.6 + .4 * g.ao)[:, None], k * (.7 + .3 * g.cav)), r, z
    return c, m[1]
def bigeye():
    def c(g):
        p = g.w; C = np.tile((.66, .62, .53), (len(p), 1)) * (.85 + .25 * fbm(g.w * 20, 3))[:, None]; v = np.abs(noise(g.w * 34) - .5); C = mix(C, (.42, .10, .07), step(.05, .01, v) * step(.45, .6, fbm(g.w * 11, 3)) * .8); q = np.hypot(g.q[:, 0], g.q[:, 1]); f = step(.02, .05, g.q[:, 2]); a = np.arctan2(g.q[:, 1], g.q[:, 0]); C = mix(C, mix(np.tile((.10, .19, .24), (len(p), 1)), (.30, .36, .30), noise(np.c_[np.cos(a) * 9, np.sin(a) * 9, q * 60])), f * step(.0425, .0405, q)); C = mix(C, (.012, .012, .014), f * step(.0165, .0150, q)); return C, np.full(len(p), .42), np.zeros(len(p))
    return c, lambda g: .0004 * fbm(g.w * 40, 3)

# ---------------------------------------------------------------- the chair you are in, and the post beside it
def chair():
    k = Kit(); k.pivot = {'lamp': V(.62, 1.86, .10)}
    for s in (-1, 1):                                                                                     # arms: worn leather, buttoned, on a steel bracket
        with k.at(T(s * .325, 0, 0)):
            prof = lambda z, w, h: [V(x, .735 + y, z) for x, y in rrect(w, h, min(w, h) * .42, 5)]
            k.loft([prof(.16, .070, .046), prof(.15, .092, .064), prof(.10, .100, .072), prof(-.10, .100, .070), prof(-.27, .094, .066), prof(-.325, .080, .054), prof(-.342, .050, .032)], 'leather', (True, True), 60)
            k.tube([V(x, .7345, z) for x, z in ((-.050 * 1.02, .13), (-.051, -.10), (-.048, -.27), (-.036, -.330), (0, -.3445), (.036, -.330), (.048, -.27), (.051, -.10), (.050, .13))], .0032, 'pipe', 6)
            k.box((0, .690, -.08), (.050, .014, .34), 'chrome', .004, 2); k.tube(curve([V(0, .69, -.02), V(s * .02, .60, .02), V(s * -.02, .50, .06)], 4), .016, 'chrome', 12)
            for z in (-.20, .05): k.lathe([(0, .775), (.004, .7745), (.009, .7715), (.010, .769)], 'leather', 14); k.parts[-1]['v'] = k.parts[-1]['v'] + put(k._m, V(0, 0, z)) - put(k._m, V(0, 0, 0))
    U = np.linspace(-1, 1, 15); k.grid([[V(.27 * u, .505 + .020 * (1 - u ** 4) + .010 * np.sin(z * 9) - .06 * step(-.42, -.52, z), z) for u in U] for z in np.linspace(.22, -.53, 16)], 'leather', 60, flip=True)
    k.grid([[V(.27 * u, y, .245 + .05 * (y - .5) - .022 * (1 - u ** 4)) for u in U] for y in np.linspace(.50, 1.02, 12)], 'leather', 60); k.box((0, .76, .285), (.52, .50, .030), 'leather', .010, 1, R('x', .05))
    k.box((0, .30, -.60), (.030, .42, .030), 'chrome', .006, 1); k.box((0, .105, -.72), (.42, .022, .26), 'tread', .005, 0); [k.box((0, .1175, -.82 + .028 * i), (.38, .004, .012), 'rubber', .0015, 0) for i in range(8)]
    k.lathe([(.0, .44), (.075, .44), (.080, .42), (.080, .12), (.10, .09), (.29, .055), (.31, .035), (.31, .0), (.0, .0)], 'enamelled', 40)
    # ---- the post: the lamp turns on it, and the mask swings in from it
    with k.at(T(.62, 0, .10)):
        k.lathe([(.0, 1.90), (.016, 1.90), (.021, 1.89), (.021, .10), (.030, .09), (.13, .045), (.14, .03), (.14, .0), (.0, .0)], 'chrome', 24)
        for y in (.95, 1.42, 1.80): k.lathe([(.022, y + .030), (.034, y + .028), (.036, y + .020), (.036, y - .020), (.034, y - .028), (.022, y - .030)], 'crackle', 24); k.rod((.030, y, 0), (.062, y, 0), .006, 'chrome', 10); k.rod((.060, y, 0), (.080, y, 0), .012, 'crackle', 14)
    with k.node('lamp'), k.at(T(.62, 1.86, .10)):
        k.tube(curve([V(0, 0, 0), V(-.10, .16, -.10), V(-.30, .22, -.24), V(-.42, .16, -.32)], 4), .009, 'chrome', 10)
        with k.at(look((-.42, .14, -.32), (-.10, -1, -.35))): turned(k, [(.030, -.060), (.044, -.050), (.075, .0), (.100, .045), (.104, .050), (.101, .051), (.096, .046), (.070, .002), (.030, -.040), (.0, -.044)][::-1], 'enamelled', 36, 45)
    k.bake('clinic_chair', 1024, dict(leather=(leather, lambda g: .0010 * fbm(g.w * 160, 3) - .0012 * step(.06, .0, np.abs(noise(g.w * 42) - .5)) * step(.5, .7, fbm(g.w * 9, 3))), pipe=flat((.10, .030, .025), .4), chrome=plated(.4), tread=tin((.40, .40, .39)), rubber=rubber(), enamelled=enamel((.60, .61, .55), .3), crackle=(lambda g: (np.tile((.020, .020, .022), (len(g.q), 1)), np.full(len(g.q), .5), np.zeros(len(g.q))), lambda g: .0006 * fbm(g.w * 500, 2))), 40, .012, .3, floor=0., eyes=SEAT, away=.3, loose=('lamp',))
def leather(g):
    a = fbm(g.w * 7, 5); C = np.tile((.215, .052, .040), (len(a), 1)) * (.72 + .5 * a)[:, None]; w = step(.42, .75, g.edge * .7 + .55 * fbm(g.w * 16, 4)); C = mix(C, (.34, .17, .11), w * .55); cr = step(.05, .0, np.abs(noise(g.w * 42) - .5)) * step(.5, .7, fbm(g.w * 9, 3)); C = mix(C, (.06, .02, .015), cr * .7); C = mix(C, (.045, .018, .013), clamp(1.1 * (1 - g.cav), 0, 1)); return C, .42 + .25 * w, np.zeros(len(a))

# ---------------------------------------------------------------- the mask of lenses. The origin is between the two holes, your eyes are on the +z side
def mask():
    """Two eyepieces, one for each eye, wide and thin, with your nose between them. Your eyes are .026 in front of it (+z)."""
    k = Kit(); HOLE, X, OUT = .0225, .0365, .0295; k.pivot = {'lens_l': V(-.0391, .074, -.015), 'lens_r': V(.0391, .074, -.015)}
    for s in (-1, 1):
        with k.at(T(s * X, 0, 0)):
            O = lambda q, z: [V(s * OUT + (.074 - q) * np.cos(a), .012 + (.088 - q) * np.sin(a), z) for a in np.arange(64) / 64 * tau]
            I = lambda q, z: [V((HOLE + q) * np.cos(a), (HOLE + q) * np.sin(a), z) for a in np.arange(64) / 64 * tau]
            # the housing goes round the hole: over the back, out to the rim, over the front and back in. The hole opens away from you, so that you never see down the side of it
            k.loft([I(.0100, -.0080), I(.0005, .000), I(.001, .0015), I(.006, .002), O(.012, .002), O(.002, .000), O(.0, -.002), O(.0, -.009), O(.002, -.011), I(.016, -.011), I(.0100, -.0080)], 'crackle', (False, False), 40)
            turned(k, [(HOLE + .0004, -.0015), (HOLE - .0004, .0014), (HOLE + .0004, .0034), (HOLE + .0022, .0040), (HOLE + .0050, .0030), (HOLE + .0066, .0012)], 'rubber', 48, 60)
            for x, y, m in ((s * OUT - s * .024, .046, 'scale'), (s * .062, -.004, 'scale2')):                                          # engraved plates that turn behind slots
                with k.at(T(x, y, .0022)), k.fine(2.): k.prism([(x, y) for x, y in rrect(.030, .013, .003, 3)], .0012, m, 0, 50, 1)
            for x, y, q in ((s * .0915, .044, .015), (s * .0935, -.026, .018), (s * .0295, .086, .012), (s * .0135, -.066, .010)):
                with k.at(T(x, y, .011)): knurl(k, q, .012, 'chrome', int(q * 1700)); k.to(T(0, 0, .0002)); k.rod((0, 0, 0), (0, 0, .002), q * .55, 'crackle', 20, .0005)
            for a in np.arange(6) / 6 * tau + .3: k.bolt((s * OUT + .064 * np.cos(a), .012 + .078 * np.sin(a), .0004), (0, 0, 1), .0021, 'chrome')
        with k.node('lens_' + ('l' if s < 0 else 'r')), k.at(T(s * .0391, 0, -.015)):
            turned(k, [(.0345, -.0012), (.0345, .0012), (.0353, .0020), (.0372, .0020), (.0375, .0), (.0372, -.0020), (.0353, -.0020), (.0345, -.0012)], 'chrome', 44, 50); k.rod((0, .037, 0), (0, .080, .002), .0014, 'chrome', 8)
    k.box((0, .066, -.016), (.050, .012, .016), 'chrome', .003, 0); k.rod((-.060, .080, -.018), (.060, .080, -.018), .0045, 'chrome', 12); k.box((0, .092, -.018), (.030, .030, .020), 'crackle', .004, 1); k.tube(curve([V(0, .10, -.018), V(0, .20, -.020), V(.05, .27, -.022), V(.20, .29, -.02), V(.46, .29, .04)], 4), .0095, 'chrome', 12)
    with k.at(T(0, .036, .001)): k.prism([(.0075 * np.cos(a), .0135 * np.sin(a)) for a in np.arange(24) / 24 * tau], .004, 'chrome', .001); k.to(T(0, 0, .0022)); k.prism([(.0050 * np.cos(a), .0105 * np.sin(a)) for a in np.arange(24) / 24 * tau], .0004, 'level', 0)
    num = lambda n0: (lambda im, d: (d.rectangle((0, 0, *im.size), fill=(206, 200, 180)), [d.text((40 + i * 58, 42), str(n0 + i), fill=(24, 22, 20), font=letters(44), anchor='mm') for i in range(4)], [d.line((12 + i * 14, 74, 12 + i * 14, 88 if i % 4 else 80 - 8), fill=(24, 22, 20), width=2) for i in range(17)]))
    k.bake('clinic_mask', 1024, dict(crackle=(lambda g: (mix(np.tile((.018, .018, .020), (len(g.q), 1)), (.20, .14, .070), step(.55, .75, g.edge * 1.1 + .35 * fbm(g.w * 90, 3)) * .8), .46 + .2 * fbm(g.w * 60, 2), np.zeros(len(g.q))), lambda g: .00035 * fbm(g.w * 900, 2)), rubber=rubber((.030, .029, .028), .35), chrome=plated(.25), scale=image((240, 96, num(3)), .4, .5), scale2=image((240, 96, num(7)), .4, .5), level=flat((.45, .62, .18), .1, 0, .2)), 48, .004, .08, keep=('lens_l', 'lens_r'), loose=('lens_l', 'lens_r'))

# ---------------------------------------------------------------- the rest for your chin: its origin is where the chin lies, you come from +z
def used_paper():
    """Thin paper off a roll that somebody has already had a chin on: creased, damp in the middle, and not all of it is water."""
    def look(g):
        w = g.w; n = fbm(w * 60, 4); c = np.tile((.30, .285, .245), (len(w), 1)) * (1 + .10 * n)[:, None]
        r = np.hypot(w[:, 0] / 1.25, w[:, 2] - .004) + .006 * fbm(w * 90 + 3, 3); damp = np.exp(-(r / .024) ** 4); ring = np.exp(-((r - .0255) / .0018) ** 2)
        c *= (1 - .26 * damp - .26 * ring * step(.35, .6, fbm(w * 45 + 1, 3)))[:, None]; c *= 1 - ring[:, None] * np.array((.0, .06, .16))
        rs = np.random.RandomState(5)
        for _ in range(16):
            x, z = rs.uniform(-.040, .040), rs.uniform(-.018, .036); a = rs.uniform(.0006, .0022); d = np.hypot(w[:, 0] - x, w[:, 2] - z) / a + .35 * fbm(w * 700 + 9, 2); k = np.clip(1.5 - d, 0, 1)[:, None] * .85; c = c * (1 - k) + k * np.array((.105, .026, .014))
        return c, np.clip(.82 - .30 * damp, .3, 1), np.zeros(len(w))
    return look, lambda g: .00050 * np.abs(fbm(g.w * 75 + 5, 3)) + .00012 * fbm(g.w * 420, 2)
def rest():
    k = Kit()
    for s in (-1, 1):
        k.rod((s * .158, -.16, -.030), (s * .158, .30, -.030), .0090, 'chrome', 16); k.rod((s * .158, .292, -.030), (s * .158, .306, -.030), .0125, 'crackle', 16, .003)
        for y in (.0, .205): k.box((s * .158, y - .006, -.030), (.030, .026, .034), 'crackle', .005, 0); k.rod((s * .172, y - .006, -.030), (s * .200, y - .006, -.030), .0045, 'chrome', 8); k.rod((s * .196, y - .006, -.030), (s * .208, y - .006, -.030), .0105, 'crackle', 18, .002)
        with k.at(T(s * .205, -.175, .012)): k.rod((0, -.050, 0), (0, .055, 0), .0140, 'rubber', 18, .006); k.rod((0, -.090, 0), (0, -.045, 0), .0080, 'chrome', 12)                                    # something to hold on to
    a = np.linspace(-1.12, 1.12, 21)
    k.loft([[V(.150 * np.sin(q) + (.004 + u) * np.sin(q) * 0, .205 + v, -.105 * np.cos(q) * 1. + .032 + u * np.cos(q)) for u, v in ((-.003, -.014), (.002, -.016), (.004, -.010), (.004, .010), (.002, .016), (-.003, .014))] for q in a], 'pad', (True, True), 60)          # the band for the forehead
    for s in (-1, 1): k.box((s * .147, .200, -.022), (.022, .030, .012), 'chrome', .002, 1)
    k.rod((-.150, -.018, -.030), (.150, -.018, -.030), .0065, 'chrome', 12)
    cup = lambda q, y: [V(x, y + .55 * max(abs(x) - .012, 0) ** 1.35, .002 + z) for x, z in rrect(.105 - 2 * q, .066 - 2 * q, .026, 6)]
    k.loft([cup(.010, -.024), cup(.003, -.020), cup(.0, -.010), cup(.0, -.002), cup(.002, .0005), cup(.006, -.002), cup(.016, -.006), cup(.030, -.0075)], 'plastic', (True, True), 45)
    dip = lambda x: .55 * max(min(abs(x), .046) - .012, 0) ** 1.35; sheet = lambda x, t: V(x, .0024 + dip(x) - .0050 * max(1 - ((t - .030) / .030) ** 2, 0) * max(1 - (x / .040) ** 2, 0), -.028 + t) if t < .062 else V(x, .0024 + dip(x) * max(1 - (t - .062) / .020, 0) - 1.1 * max(t - .062, 0) ** 1.22, .034 + .010 * min((t - .062) / .012, 1.) ** .6)
    with k.fine(2.6): k.grid([[sheet(x, t) for x in np.linspace(-.049, .049, 17)] for t in (*np.linspace(0, .062, 9), .064, .067, .072, .080, .090, .102)], 'paper', 70)
    # the slab it stands on, that swings in over your lap
    P = lambda q, y: [V(x, y, -.075 + z) for x, z in rrect(.54 - 2 * q, .25 - 2 * q, .05, 6)]
    k.loft([P(.006, -.272), P(.0, -.266), P(.0, -.254), P(.006, -.248)], 'top', (True, True), 40)
    for s_ in (-1, 1):
        with k.at(T(s_ * .158, 0, -.030)): k.lathe([(.0, -.150), (.017, -.151), (.020, -.156), (.020, -.236), (.030, -.242), (.032, -.249), (.0, -.249)], 'crackle', 20)
    k.box((.18, -.283, -.10), (.09, .020, .09), 'crackle', .004, 0); k.tube([V(.18, -.30, -.10), V(.30, -.31, -.02), V(.60, -.31, .22)], .016, 'chrome', 12)
    k.bake('clinic_rest', 1024, dict(chrome=plated(.35), crackle=(lambda g: (np.tile((.020, .020, .022), (len(g.q), 1)), np.full(len(g.q), .48), np.zeros(len(g.q))), lambda g: .0004 * fbm(g.w * 700, 2)), rubber=rubber((.035, .034, .033), .4), pad=greasy(flat((.34, .33, .30), .7, 0, 1., .2), lambda w: .9 * np.exp(-(w[:, 0] / .05) ** 2)), plastic=flat((.60, .57, .48), .35, 0, 1.2, .2), paper=used_paper(), top=steel(scale=.35)), 44, .006, .12)

# ---------------------------------------------------------------- the trolley, what is laid out on it, and the button
def tools():
    k = Kit(); G = lambda i: V(3 + i, 0, 0); k.pivot = {'syringe': G(0), 'plunger': G(0), 'clip': G(1), 'drops': G(2), 'button': G(3), 'cap': G(4), 'file': G(5), 'press': G(3)}; rs = np.random.RandomState(8)
    for x in (-.27, .27):
        for z in (-.18, .18):
            k.rod((x, .10, z), (x, .92, z), .0095, 'chrome', 14); k.rod((x, .915, z), (x, .930, z), .013, 'rubber', 14, .004)
            with k.at(T(x, .05, z) @ R('y', rs.uniform(-1, 1))): k.box((0, .040, 0), (.022, .016, .030), 'chrome', .003, 2); [k.box((s * .012, .010, .010), (.003, .050, .024), 'chrome', .001, 1) for s in (-1, 1)]; k.to(T(0, -.012, .012) @ R('y', np.pi / 2)); turned(k, [(.0, .009), (.020, .009), (.038, .006), (.038, -.006), (.020, -.009), (.0, -.009)], 'rubber', 24, 40)
    for y in (.28, .84):
        P = lambda q, h: [V(x, y + h, z) for x, z in rrect(.58 - 2 * q, .40 - 2 * q, .03, 5)]; k.loft([P(.004, -.003), P(.0, .0), P(.0, .030), P(.001, .032), P(.003, .030), P(.004, .003), P(.010, .0005)], 'steel', (True, True), 40)
    k.tube(curve([V(-.27, .86, .18), V(-.30, .90, .21), V(-.20, .93, .245), V(.20, .93, .245), V(.30, .90, .21), V(.27, .86, .18)], 4), .008, 'chrome', 12)
    k.grid([[V(x, .8445 + .0012 * np.sin(x * 31) * np.sin(z * 27), z) for x in np.linspace(-.25, .25, 13)] for z in np.linspace(-.165, .165, 9)], 'drape', 70)
    with k.at(T(.0, .8475, -.105)): b = lambda q, h: [V(.105 * (1 - q) * np.cos(a), h, .040 * (1 - q) * np.sin(a) + .022 * np.cos(a) ** 2) for a in np.arange(36) / 36 * tau]; k.loft([b(.18, .0), b(.10, .003), b(.0, .034), b(-.02, .035), b(-.01, .033), b(.12, .005), b(.22, .003)], 'steel', (True, True), 50); [k.add(V(rs.uniform(-.05, .05), .012, .016) + np.array([(a, b_ * .6, c) for a, b_, c in rs.uniform(-.016, .016, (8, 3))]), [(0, 1, 2), (1, 3, 2), (4, 6, 5), (5, 6, 7), (0, 2, 4), (2, 6, 4), (1, 5, 3), (3, 5, 7)], 'swab') for _ in range(3)]
    # one, two, three, four, left to right: forceps, scissors, a hook, a blade
    with k.at(T(-.19, .8495, .030)):
        for s in (-1, 1): k.tube(curve([V(0, .002, .062), V(s * .0060, .002, .020), V(s * .0050, .002, -.030), V(s * .0008, .002, -.066)], 4), [.0026] * 4 + [.0030] * 4 + [.0022] * 4 + [.0010], 'steel', 8, flat=.6)
    with k.at(T(-.105, .8495, .030)):
        for s in (-1, 1): k.tube(curve([V(s * -.0010, .002, -.066), V(s * -.0008, .002, -.020), V(s * .0030, .002, .012), V(s * .0110, .002, .036)], 4), [.0008] + [.0018] * 4 + [.0026] * 4 + [.0024] * 4, 'steel', 8, flat=.6); k.tube([V(s * .0170 + .0100 * np.cos(a), .002, .052 + .0145 * np.sin(a)) for a in np.arange(20) / 20 * tau], .0020, 'steel', 7, closed=True, up=(0, 1, 0))
        k.lathe([(.0, .0052), (.0026, .0048), (.0030, .0030)], 'chrome', 12)
    for x, tip in ((-.025, 'hook'), (.055, 'blade')):
        with k.at(T(x, .8515, .030)):
            k.rod((0, 0, .066), (0, 0, .0), .0036, 'chrome', 8, .001); [k.rod((0, 0, .050 - i * .005), (0, 0, .0475 - i * .005), .0041, 'chrome', 12, .0004) for i in range(8)]; k.rod((0, 0, .0), (0, 0, -.040), .0020, 'steel', 10, .0004, .0011)
            if tip == 'hook': k.tube(curve([V(0, 0, -.040), V(0, .0002, -.056), V(.0035, .0006, -.063), V(.0075, .001, -.059), V(.0070, .001, -.053)], 4), [.0011] * 8 + [.0009] * 6 + [.0007, .0005, .0002], 'steel', 7)
            else: k.prism([(-.0022, -.004), (.0022, -.004), (.0030, .012), (.0004, .024), (-.0018, .014)], .0006, 'steel', .0002); k.parts[-1]['v'] = (k.parts[-1]['v'] - put(k._m, V(0, 0, 0))) @ np.array(R('x', -np.pi / 2))[:3, :3].T + put(k._m, V(0, 0, -.040))
    # ---- the long one. It lies along z with the point towards -z; the origin is the tip
    with k.node('syringe'), k.at(T(*G(0))), k.fine(1.6):
        k.rod((0, 0, .0030), (0, 0, .062), .00042, 'steel', 10, .0001); k.tube([V(0, 0, 0), V(0, .00015, .0012), V(0, 0, .0030)], [.00004, .00026, .00042], 'steel', 10)
        turned(k, [(.0008, .058), (.0016, .060), (.0021, .070), (.0036, .073), (.0036, .082), (.0030, .084)][::-1], 'hub', 16, 40)
        k.rod((0, 0, .084), (0, 0, .088), .0028, 'bright', 14, .0003); [k.rod((0, 0, z), (0, 0, z + .0035), .0077, 'bright', 24, .0008) for z in (.088, .1515)]
        for s in (-1, 1): k.box((s * .0066, 0, .120), (.0020, .0050, .062), 'bright', .0006, 2)
        k.box((0, 0, .1560), (.052, .010, .0028), 'bright', .0012, 0); [k.tube([V(s * .026 + .0095 * np.cos(a), .0, .1560 + .0095 * np.sin(a)) for a in np.arange(22) / 22 * tau], .0018, 'bright', 8, closed=True, up=(0, 1, 0)) for s in (-1, 1)]
        k.rod((0, 0, .0920), (0, 0, .1300), .0050, 'milk', 18, .0003)
    with k.node('plunger'), k.at(T(*G(0))), k.fine(1.6): k.rod((0, 0, .1300), (0, 0, .1355), .0055, 'rubber', 18, .0008); k.rod((0, 0, .1355), (0, 0, .2060), .0019, 'bright', 12); k.tube([V(.0115 * np.cos(a), 0, .2160 + .0115 * np.sin(a)) for a in np.arange(24) / 24 * tau], .0021, 'bright', 8, closed=True, up=(0, 1, 0))
    with k.node('cap'), k.at(T(*G(4))): turned(k, [(.0, .0), (.0020, .0003), (.0030, .002), (.0040, .060), (.0046, .072), (.0046, .074)][::-1], 'hub', 16, 40)
    # ---- the clip for the lids: sprung wire. The origin is the middle of the eye, you look along -z
    with k.node('clip'), k.at(T(*G(1))), k.fine(2.):
        for s in (-1, 1):
            k.tube(curve([V(.0340, s * .0040, .004), V(.0250, s * .0085, .000), V(.0125, s * .0125, -.0035), V(.0090, s * .0150, .0010), V(.0050, s * .0158, .0010), V(-.0050, s * .0158, .0010), V(-.0090, s * .0150, .0010), V(-.0080, s * .0122, -.0040), V(.0, s * .0116, -.0052), V(.0075, s * .0120, -.0046), V(.0124, s * .0125, -.0036)], 4), .00065, 'steel', 7)
        k.tube(curve([V(.0340, .0040, .004), V(.0400, .0036, .0050), V(.0430, .0, .0054), V(.0400, -.0036, .0050), V(.0340, -.0040, .004)], 4), .00075, 'steel', 7); k.rod((.0350, -.0075, .0044), (.0350, .0075, .0044), .0006, 'steel', 8); knurl_at(k, (.0350, .0085, .0044))
    with k.node('drops'), k.at(T(*G(2))), k.fine(2.6): k.lathe([(.0, .0), (.0012, .0005), (.0018, .003), (.0030, .014), (.0060, .018), (.0062, .022), (.0100, .024), (.0125, .029), (.0130, .034), (.0130, .066), (.0118, .070), (.0, .070)][::-1], 'plastic', 24, 40); k.lathe([(.0131, .064), (.01315, .060), (.01315, .040), (.0131, .036)], 'label', 28, 60)
    with k.node('button'), k.at(T(*G(3))): k.lathe([(.0, .048), (.0070, .048), (.0085, .046), (.0125, .040), (.0140, .034), (.0135, -.030), (.0145, -.044), (.0110, -.054), (.0050, -.060), (.0, -.060)], 'bake_', 24, 50); k.rod((0, -.058, 0), (0, -.080, 0), .0042, 'rubber', 10, .001, .0030)
    with k.node('press'), k.at(T(*G(3))): k.lathe([(.0, .0555), (.0035, .0552), (.0060, .0535), (.0066, .0505), (.0066, .044), (.0, .044)], 'red', 20, 60)
    k.bake('clinic_tools', 2048, dict(chrome=plated(.2), bright=steel((.64, .64, .62), .08), steel=steel((.52, .52, .51), .12), rubber=rubber((.04, .04, .04), .4), drape=cloth((.12, .26, .24), 1400.), swab=cloth((.74, .74, .71), 900.), hub=flat((.70, .72, .70), .25, 0, .1), milk=flat((.66, .62, .40), .10, 0, 0.), plastic=flat((.72, .72, .68), .30, 0, .3), label=image((512, 160, label), .5, .4), bake_=flat((.045, .024, .015), .22, 0, .6), red=flat((.50, .028, .018), .20, 0, .5)), 40, .004, .12, keep=('syringe', 'plunger', 'clip', 'cap'), loose=('syringe', 'plunger', 'clip', 'drops', 'button', 'press', 'cap'))
def knurl_at(k, at_):
    with k.at(T(*at_) @ R('x', -np.pi / 2)): knurl(k, .0024, .0030, 'chrome', 12)

# ---------------------------------------------------------------- his clipboard. He reads with his nose on it, so it is the back that you look at
def clipboard():
    from PIL import Image, ImageDraw, ImageFont
    k = Kit(); W, H = .2360, .3180; Z = -.0032; Y = .1470; rs = np.random.RandomState(9)
    with k.node('file'):
        with k.at(T(0, 0, -.0025)), k.fine(1.5): k.prism(rrect(W, H, .010, 5), .0014, 'board', .0005)                # the side that is seen
        with k.at(T(0, 0, -.0010)), k.fine(.22): k.prism(rrect(W - .0006, H - .0006, .010, 5), .0016, 'board', .0004)
        for i, (x, y, a) in enumerate(((.0026, -.0030, .012), (.0008, -.0012, -.006), (.0020, -.0010, .0))):
            with k.at(T(x, y, .00005 + i * .00045) @ R('z', a)), k.fine(.16): k.box((0, 0, 0), (.2110, .2972, .00042), 'paper', 0, 1)
        # the clip: a plate with two rivets through the board, two ears with a rod and its spring, and the jaw that turns on it
        k.box((0, Y - .001, .0004), (.1120, .0190, .0011), 'steel', .0004, 0)
        for s in (-1, 1): k.bolt((s * .0480, Y, .0009), (0, 0, 1), .0036, 'steel'); k.bolt((s * .0480, Y, Z + .0002), (0, 0, -1), .0040, 'steel')
        for s in (-1, 1): k.box((s * .0365, Y, .0040), (.0011, .0100, .0075), 'steel', .0003)
        k.rod((-.0400, Y, .0060), (.0400, Y, .0060), .0016, 'steel', 8, .0004); turns = 9; a = np.linspace(0, turns * tau, turns * 9 + 1); k.tube(np.stack([-.0170 + .0340 * a / a[-1], Y + .0033 * np.cos(a), .0060 + .0033 * np.sin(a)], 1), .00085, 'steel', 5)
        P = curve([V(.0220, .0215, 0), V(.0165, .0168, 0), V(.0095, .0115, 0), V(.0010, .0100, 0), V(-.0080, .0082, 0), V(-.0160, .0052, 0), V(-.0215, .0022, 0), V(-.0240, .0021, 0), V(-.0262, .0036, 0)], 3); n = np.gradient(P, axis=0); n = np.stack([-n[:, 1], n[:, 0]], 1); n /= np.linalg.norm(n, axis=1)[:, None]; n *= np.sign(-n[len(n) // 2, 1]) * -1
        far = np.linspace(0, 1, len(P)); half = np.interp(far, (0, .05, .13, .30, .42, 1), (.0190, .0235, .0262, .0290, .0520, .0545)); rings = [[V(x, Y + p[0] + q[0] * o, p[1] + q[1] * o) for x, o in ((-h, 0), (h, 0), (h, .0010), (-h, .0010))] for p, q, h in zip(P, n, half)]; k.loft(rings, 'steel', (True, True), 40)
        # what is stuck on the back
        with k.fine(2.6): k.box((-.0120, .0700, Z - .00020), (.1500, .0270, .00030), 'tape', 0, 0); k.box((.0300, -.0050, Z - .00015), (.1060, .0660, .00022), 'label', 0, 0)
    pen = lambda z: ImageFont.truetype(HAND, z)
    def tape():
        im = Image.new('RGB', (900, 162), (176, 158, 112)); d = ImageDraw.Draw(im); [d.line((x, 0, x + rs.randint(-2, 3), 162), fill=tuple(int(q * f) for q in (176, 158, 112)), width=1) for x in range(0, 900, 5) for f in [rs.uniform(.90, 1.08)]]; d.text((450, 78), 'DR. AMORY', fill=(22, 20, 22), font=pen(148), anchor='mm', stroke_width=3, stroke_fill=(22, 20, 22)); return im
    def label():
        w, h = 742, 462; im = Image.new('RGB', (w, h), (186, 178, 152)); d = ImageDraw.Draw(im); d.rectangle((14, 14, w - 14, h - 14), outline=(120, 34, 28), width=6); centred(d, w, [(74, 'EYE CLINIC', 60), (136, 'Case notes', 34)]); d.line((40, 176, w - 40, 176), fill=(90, 80, 70), width=3)
        for i, (t, v) in enumerate((('Room', '1'), ('Chair', 'one'), ('Return to', 'nurse Bell'))): d.text((44, 204 + i * 78), t, fill=(70, 62, 54), font=letters(34, False)); d.line((230, 246 + i * 78, w - 44, 246 + i * 78), fill=(140, 130, 116), width=2); d.text((262, 186 + i * 78), v, fill=(24, 32, 96), font=pen(66))
        return im
    def stuck(im, x0, x1, y0, y1, rough, torn=0.):                    # seen from behind, where right is left
        A = np.asarray(im, float) / 255
        def c(g):
            u, v = (x1 - g.w[:, 0]) / (x1 - x0), (y1 - g.w[:, 1]) / (y1 - y0); C = np.stack([map_coordinates(A[..., i], [clamp(v, 0, 1) * (A.shape[0] - 1), clamp(u, 0, 1) * (A.shape[1] - 1)], order=1) for i in range(3)], -1); m = fbm(g.w * 34, 4); rim = np.minimum(np.minimum(u, 1 - u) * (x1 - x0), np.minimum(v, 1 - v) * (y1 - y0))
            C = C * (.66 + .5 * m)[:, None]; C = mix(C, C * V(.52, .42, .30), step(.0055, .0, rim + .006 * (m - .4)) * .8 + .5 * step(.56, .70, fbm(g.w * 16 + 9, 4))); return C, np.full(len(u), rough), np.zeros(len(u))
        return c, lambda g: .00010 * fbm(g.w * 300, 3)
    cuts = [(x, y, x + l * np.cos(a), y + l * np.sin(a), d) for x, y, l, a, d in zip(rs.uniform(-.11, .11, 46), rs.uniform(-.155, .155, 46), rs.uniform(.008, .080, 46), rs.uniform(-1.3, 1.3, 46) + (rs.rand(46) < .5) * np.pi / 2, rs.uniform(.25, 1., 46))]
    def lines(g):
        m = np.zeros(len(g.w)); x, y = g.w[:, 0], g.w[:, 1]
        for x0, y0, x1, y1, d in cuts: ex, ey = x1 - x0, y1 - y0; t = clamp(((x - x0) * ex + (y - y0) * ey) / (ex * ex + ey * ey), 0, 1); m = np.maximum(m, d * step(.00055, .0001, np.hypot(x - x0 - t * ex, y - y0 - t * ey)) * (1 - .6 * t))
        return m * (g.w[:, 2] < Z + .0004)
    MARKS = [(x, y, a, s) for x, y, a, s in ((-.0290, -.1060, .10, 1.), (-.0085, -.0985, .02, 1.), (.0130, -.1010, -.04, .9), (.0320, -.1110, -.14, .8), (-.0880, .0150, .5, .8), (-.0930, .0370, .6, .6), (.0780, -.1340, -.3, .5))]
    def blood(g):                                                     # where his fingers have been before
        x, y = g.w[:, 0], g.w[:, 1]; m = np.zeros(len(x)); f = fbm(g.w * 420, 3); b = fbm(g.w * 90 + 3, 3)
        for X, Y_, a, s in MARKS:
            u, v = (x - X) * np.cos(a) + (y - Y_) * np.sin(a), -(x - X) * np.sin(a) + (y - Y_) * np.cos(a); r = np.hypot(u / .0078, np.where(v > 0, v / .0110, v / .0420)); ridge = .5 + .5 * np.sin(np.hypot(u, (v + .008) * .8) * 6500 + 5 * b); m = np.maximum(m, s * step(1., .72, r + .5 * (b - .5)) * np.where(v > -.006, .55 + .45 * ridge, step(.34, .62, noise(np.stack([u * 1500, v * 60, 0 * u + X * 90], -1)) + .25 * (1 + v / .042))) * (.6 + .8 * f))
        return clamp(m, 0, 1) * (g.w[:, 2] < Z + .0006)
    def board(g):
        p = _o(g); a = fbm(p * 13, 4); f = noise(p * 900); C = np.array([.142, .078, .043]) * (.66 + .50 * a + .30 * (f - .5))[:, None]; w = step(.30, .85, g.edge * 1.15 + .45 * (fbm(p * 45, 3) - .45)); C = mix(C, (.30, .195, .120), w * .8); C = mix(C, (.33, .225, .145), lines(g) * .75)
        r = np.hypot(g.w[:, 0] + .052, g.w[:, 1] + .062); ring = step(.0016, .0003, np.abs(r - .0385 - .0012 * (noise(g.w * 60) - .5) * 2)) * step(.25, .5, noise(g.w * 26 + 3)) * (g.w[:, 2] < Z + .0006); C = mix(C, (.050, .026, .016), ring * .75); C, rough = _grime(g, C, .56 + .22 * a - .10 * w, .7); b = blood(g); return mix(C, (.120, .010, .006), b), rough * (1 - b) + .30 * b, np.zeros(len(p))
    k.bake('clinic_file', 1024, dict(board=(board, lambda g: -.00016 * lines(g) + .00006 * noise(_o(g) * 900)), steel=steel((.46, .46, .45), .35), paper=flat((.60, .57, .49), .85, 0, .5), tape=stuck(tape(), -.0870, .0630, .0565, .0835, .85), label=stuck(label(), -.0230, .0830, -.0380, .0280, .80)), 40, .004, .12, keep=('file',), loose=('file',))

# ---------------------------------------------------------------- what Dr. Amory wears on the forehead and folds down: it hangs on the head itself (the origin of core/person.gd's _head), the glasses point along +z
def loupes():
    k = Kit(); Y, Z = .008, .0665
    for s in (-1, 1):
        with k.at(T(s * .0315, Y - .004, Z + .030) @ R('y', -s * .10) @ R('x', .10)):
            turned(k, [(.0105, .0330), (.0112, .0345), (.0128, .0345), (.0134, .0330), (.0134, .0210), (.0118, .0195), (.0118, .0060), (.0142, .0040), (.0145, .0), (.0140, -.0030), (.0122, -.0030), (.0118, .0)], 'crackle', 28, 40); turned(k, [(.0105, .0330), (.0105, .0), (.0118, .0)][::-1], 'gap', 28, 40)
            for z in (.0235, .0265, .0295): turned(k, [(.0134, z + .0008), (.0139, z + .0004), (.0139, z - .0004), (.0134, z - .0008)], 'chrome', 28, 40)
        k.tube(curve([V(s * .0315, Y + .010, Z + .026), V(s * .024, Y + .020, Z + .030), V(s * .010, Y + .026, Z + .032), V(0, Y + .027, Z + .032)], 3), .0016, 'chrome', 8)
    k.box((0, .046, Z + .028), (.016, .026, .010), 'chrome', .002, 1); k.rod((-.012, .055, Z + .028), (.012, .055, Z + .028), .0032, 'crackle', 12)
    a = np.linspace(-1.75, 1.75, 29); k.loft([[V((.0835 + u) * np.sin(q), .056 + v + .012 * (1 - np.cos(q)), -.012 + (.1000 + u) * np.cos(q)) for u, v in ((-.0010, -.0080), (.0012, -.0090), (.0018, .0), (.0012, .0090), (-.0010, .0080))] for q in a], 'band', (True, True), 60)
    k.bake('clinic_loupes', 512, dict(chrome=plated(.3), gap=flat((.010, .010, .011), .8, 0, 0.), band=flat((.055, .040, .032), .7, 0, .6), crackle=(lambda g: (np.tile((.020, .020, .022), (len(g.q), 1)), np.full(len(g.q), .45), np.zeros(len(g.q))), lambda g: .0002 * fbm(g.w * 900, 2))), 40, .004, .05)

# ---------------------------------------------------------------- for taking blood: a strap on the arm of the chair, a needle with wings, a spring balance to hang the bag from
def draw():
    """strap: origin on top of the arm rest, in the middle of the wrist, which lies along z. wings: like the syringe, the point at the origin, everything else behind it along +z.
    stand: origin on the floor under the hook. pointer: turns about its origin, straight up is nothing. bag: only the clamp and the ports, the bag itself is drawn by the script."""
    k = Kit(); k.pivot = {'wings': V(3, 0, 0), 'stand': V(5, 0, 0), 'pointer': V(5, 1.02, .034), 'ports': V(7, 0, 0), 'band': V(9, 0, 0)}
    arc = lambda q: [(-.056 - q, -.060), (-.057 - q, -.020), (-.053 - q, .006), (-.040 - q * .8, .030 + q * .4), (-.018, .0475 + q), (.0, .0500 + q), (.018, .0475 + q), (.040 + q * .8, .030 + q * .4), (.053 + q, .006), (.057 + q, -.020), (.056 + q, -.060)]
    path = curve([V(x, y, 0) for x, y in arc(0)], 4); up = lambda i: (lambda d: V(-d[1], d[0], 0) / np.linalg.norm(d[:2]))(path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)])
    k.loft([[path[i] + up(i) * h + V(0, 0, z) for z, h in ((-.020, .0004), (-.0205, .0022), (-.018, .0036), (.018, .0036), (.0205, .0022), (.020, .0004))] for i in range(len(path))], 'strap', (True, True), 50)
    for z in (-.0165, .0165): k.tube([path[i] + up(i) * .0037 + V(0, 0, z) for i in range(1, len(path) - 1)], .0006, 'stitch', 5)
    with k.at(T(.0545, .010, 0) @ R('z', -1.35)):                                                       # buckle, on the outside
        k.trim([(-.013, -.024), (-.013, .024), (.013, .024), (.013, -.024)], [(0, .002), (0, .006), (-.004, .006), (-.004, .002)], 'chrome', True) if False else None
        with k.at(R('x', -np.pi / 2)): k.trim([(-.014, -.025), (-.014, .025), (.014, .025), (.014, -.025)], [(0, .003), (0, .0075), (-.0042, .0075), (-.0042, .003)], 'chrome', True)
        k.rod((-.013, .0075, 0), (.015, .0078, 0), .0014, 'chrome', 8)
    with k.node('band'), k.at(T(9, 0, 0)):                                                                 # a strip of rubber pulled tight above the wrist, one end tucked under in a loop
        def strip(P, ups, w): k.loft([[p + V(0, 0, -w) , p + u * .0011 + V(0, 0, -w), p + u * .0011 + V(0, 0, w), p + V(0, 0, w)] for p, u in zip(P, ups)], 'latex', (True, True), 40)
        a = np.arange(61) / 60 * tau + np.pi / 2; P = [V(.0555 * np.cos(q) * (1 + .03 * np.sin(q * 3)), .0215 + .0405 * np.sin(q), .0010 * np.sin(q * 5)) for q in a]; strip(P, [V(np.cos(q), np.sin(q), 0) for q in a], .0105)
        def ribbon(C, w, tw=0.):
            C = curve(C, 6); U = []
            for i in range(len(C)): d = C[min(i + 1, len(C) - 1)] - C[max(i - 1, 0)]; d /= np.linalg.norm(d); U.append(V(-d[1], d[0], 0) / max(np.hypot(d[0], d[1]), 1e-6))
            strip(C, U, w)
        ribbon([V(.012, .0625, 0), V(.002, .0700, .001), V(-.012, .0860, .003), V(-.027, .0930, .004), V(-.035, .0850, .004), V(-.028, .0735, .003), V(-.012, .0665, .001), V(.004, .0635, 0)], .0085)
        ribbon([V(-.004, .0630, .001), V(.012, .0690, .002), V(.030, .0700, .004), V(.050, .0610, .007), V(.064, .0440, .009)], .0090)
    with k.node('wings'), k.at(T(3, 0, 0)), k.fine(2.2):
        k.rod((0, 0, .0026), (0, 0, .0215), .00048, 'steel', 10, .0001); k.tube([V(0, 0, 0), V(0, .00016, .0012), V(0, 0, .0027)], [.00004, .00030, .00048], 'steel', 10); k.rod((0, 0, .0200), (0, 0, .0400), .0021, 'blue', 14, .0006); k.rod((0, 0, .0395), (0, 0, .0480), .0014, 'clear', 10)
        for s in (-1, 1):
            w = lambda x, u, h: V(s * (.0014 + x), .0004 + .10 * x + h, .0310 + u * (.0068 + .0016 * np.sin(x / .016 * np.pi)))
            k.loft([[w(x, u, h) for u, h in ((-1, 0), (-.97, .0009), (.97, .0009), (1, 0), (.97, -.0004), (-.97, -.0004))] for x in (0, .003, .007, .011, .0145, .0160)], 'blue', (True, True), 40); [k.box((s * (.0060 + .0022 * i), .0020 + .00022 * i, .0310), (.0009, .0007, .0100), 'blue', .0002, 2) for i in range(4)]
    with k.node('stand'), k.at(T(5, 0, 0)):
        for i in range(5): a = tau * (i + .25) / 5; k.tube(curve([V(0, .10, -.05), V(.10 * np.cos(a), .085, .10 * np.sin(a) - .05), V(.21 * np.cos(a), .050, .21 * np.sin(a) - .05)], 4), .0100, 'chrome', 10); k.lathe([(.0, .052), (.016, .050), (.022, .036), (.022, .012), (.014, .0), (.0, .0)], 'rubber', 16); k.parts[-1]['v'] = k.parts[-1]['v'] + V(.21 * np.cos(a), 0, .21 * np.sin(a) - .05)
        k.rod((0, .08, -.05), (0, 1.22, -.05), .0095, 'chrome', 16); k.lathe([(.0, .0), (.0, .0)], 'chrome', 8) if False else None
        k.tube(curve([V(0, 1.21, -.05), V(0, 1.245, -.04), V(0, 1.245, -.006), V(0, 1.20, .0), V(0, 1.165, .0)], 4), .0055, 'chrome', 10)
        with k.at(T(0, 1.02, 0)):                                                                          # the balance: a round tin with a face, and a hook under it
            turned(k, [(.0, .024), (.080, .024), (.082, .030), (.088, .033), (.094, .030), (.096, .022), (.096, -.022), (.090, -.030), (.0, -.031)], 'tin', 44); k.prism([(.080 * np.cos(a), .080 * np.sin(a)) for a in np.arange(48) / 48 * tau], .0005, 'face', 0, 50, 1); k.parts[-1]['v'] = k.parts[-1]['v'] + V(0, 0, .0245)
            k.trim([(-.012, .094), (-.012, .125), (.012, .125), (.012, .094)], [(0, -.004), (0, .004), (-.004, .004), (-.004, -.004)], 'chrome', True)
            k.rod((0, -.094, 0), (0, -.135, 0), .0040, 'chrome', 10); k.tube(curve([V(0, -.130, 0), V(0, -.150, .002), V(.012, -.166, .002), V(.002, -.180, .002), V(-.010, -.170, .002)], 4), .0032, 'chrome', 8)
    with k.node('pointer'), k.at(T(5, 1.02, .034)), k.fine(2.): k.prism([(-.0022, -.018), (.0022, -.018), (.0016, .045), (.0040, .050), (.0, .068), (-.0040, .050), (-.0016, .045)], .0010, 'red', .0002); turned(k, [(.0, .004), (.005, .003), (.007, .0), (.0, .0)], 'chrome', 16)
    with k.node('ports'), k.at(T(7, 0, 0)), k.fine(1.6):
        for x, m in ((-.026, 'clear'), (.0, 'blue'), (.026, 'clear')): k.rod((x, .010, 0), (x, -.026, 0), .0044, m, 14, .0010); k.rod((x, -.012, 0), (x, -.017, 0), .0062, m, 14, .0010)
        k.box((0, .1745, 0), (.036, .014, .0024), 'clear', .0008, 0)
    def face(im, d):
        W = im.size[0]; d.rectangle((0, 0, W, W), fill=(222, 214, 190)); c = W / 2
        for i in range(61):
            a = -np.pi / 2 + tau * i / 72; r0, r1 = .455 * W, (.40 if i % 6 == 0 else .43) * W; d.line((c + r0 * np.cos(a), c + r0 * np.sin(a), c + r1 * np.cos(a), c + r1 * np.sin(a)), fill=(28, 24, 22), width=5 if i % 6 == 0 else 2)
            if i % 6 == 0: d.text((c + .335 * W * np.cos(a), c + .335 * W * np.sin(a)), str(i // 6 * 100), fill=(28, 24, 22), font=letters(30), anchor='mm')
        a0 = -90 + 360 * 27 / 72; d.arc((.02 * W, .02 * W, .98 * W, .98 * W), a0, 210, fill=(168, 26, 20), width=20); d.text((c, c + .15 * W), 'STOP AT 450', fill=(168, 26, 20), font=letters(28), anchor='mm'); d.text((c, c - .15 * W), 'g', fill=(28, 24, 22), font=letters(34), anchor='mm')
    clear = flat((.62, .64, .60), .18, 0, .3)
    k.bake('clinic_draw', 1024, dict(strap=(leather, lambda g: .0006 * fbm(g.w * 260, 3)), stitch=flat((.36, .30, .20), .8), chrome=plated(.35), latex=flat((.30, .47, .53), .42, 0, .45), steel=steel((.60, .60, .59), .10), blue=flat((.045, .16, .42), .30, 0, .3), clear=clear, rubber=rubber((.035, .034, .033), .4), tin=enamel((.60, .62, .56), .45), face=image((512, 512, face), .35, .6), red=flat((.45, .03, .02), .4)), 48, .008, .10, loose=('pointer', 'band'))

def mishap():
    """What nobody wants to need. leg_a, leg_b: tweezers, the points at the origin, joined at z .118, where each leg turns. dish: a kidney dish, origin under its middle."""
    k = Kit(); k.pivot = {'leg_a': V(0, 0, .118), 'leg_b': V(3, 0, .118), 'dish': V(5, 0, 0)}
    for s, nm, x0 in ((1, 'leg_a', 0), (-1, 'leg_b', 3)):
        with k.node(nm), k.at(T(x0, 0, 0)), k.fine(2.):
            rows = []
            for z, w, off, th in ((0, .0007, .0002, .0006), (.004, .0009, .0004, .0008), (.016, .0016, .0016, .0010), (.034, .0034, .0036, .0011), (.055, .0046, .0052, .0011), (.080, .0048, .0050, .0011), (.102, .0044, .0026, .0011), (.114, .0040, .0008, .0011), (.121, .0036, .0004, .0011)):
                rows.append([V(-w, s * off, z), V(w, s * off, z), V(w, s * (off + th), z), V(-w, s * (off + th), z)][::s])
            k.loft(rows, 'steel', (True, True), 40)
            for i in range(9): k.box((0, s * (.0062 + .0002 * np.sin(i)), .050 + i * .0036), (.0076, .0005, .0012), 'steel', .0001, 2)
            for i in range(5): k.box((0, s * .0004, .0012 + i * .0011), (.0013, .0004, .0004), 'steel', 0, 2)
    with k.node('dish'), k.at(T(5, 0, 0)):
        def bean(r, y, n=44): return [V((r * (1 + .10 * np.cos(2 * a)) * np.cos(a)) * 1.55, y, r * np.sin(a) * (1 - .22 * np.sin(a)) + .020 * np.cos(a) ** 2) for a in np.arange(n) / n * tau]
        k.loft([bean(.034, .0012), bean(.044, .0022), bean(.051, .012), bean(.057, .034), bean(.0615, .0362), bean(.0615, .0352), bean(.0560, .0320), bean(.0500, .011), bean(.043, .0006), bean(.034, .0)][::-1], 'steel', (True, True), 40)
    k.bake('clinic_mishap', 512, dict(steel=steel((.60, .60, .59), .22)), 48, .010, .10, loose=('leg_a', 'leg_b', 'dish'))

def next_door():
    """What belongs to this morning. reveal: the lining of the window in the right wall, where it stands. coat, hat: each hangs from its origin. shade: a lamp, its rim round the origin. signal: the box with the red glass that goes with your button."""
    k = Kit(); k.pivot = {'coat': V(6, 0, 0), 'hat': V(8, 0, 0), 'shade': V(10, 0, 0), 'signal': V(12, 0, 0)}; r = ROOM[1]; z0, z1, y0, y1 = WINDOW; zc, yc = (z0 + z1) / 2, (y0 + y1) / 2
    with k.node('reveal'):
        for y, s in ((y0, -1), (y1, 1)): k.box((r + .045, y + s * .008, zc), (.094, .016, z1 - z0 + .03), 'paint', .002, 2)
        for z, s in ((z0, -1), (z1, 1)): k.box((r + .045, yc, z + s * .008), (.094, y1 - y0 + .03, .016), 'paint', .002, 1)
        for y in (y0 + .012, y1 - .012): k.box((r + .052, y, zc), (.024, .024, z1 - z0), 'paint', .004, 2)
        for z in (z0 + .012, z1 - .012): k.box((r + .052, yc, z), (.024, y1 - y0, .024), 'paint', .004, 1)
    with k.node('coat'), k.at(T(6, 0, 0)):
        N = 72; rows = []; soft = lambda a, b, x: float(np.clip((x - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((x - a) / (b - a), 0, 1)))
        for t in np.r_[np.linspace(0, .12, 8), np.linspace(.15, 1, 26)]:
            y = .030 - 1.06 * t; w = np.interp(t, (0, .035, .10, .17, .45, 1), (.055, .085, .150, .182, .196, .262)); d = np.interp(t, (0, .05, .16, .5, 1), (.050, .070, .092, .100, .120)); ring_ = []
            for i in range(N):
                a = i / N * tau; c, q = np.cos(a), np.sin(a); f_ = soft(.12, .75, t); u = c; fold = .017 * f_ * np.sin(u * 13 + 1.2 * np.sin(t * 4)) + .009 * f_ * np.sin(u * 27 + 2 + t * 3) + .010 * soft(.02, .3, t) * (1 - f_) * np.sin(u * 20 + t * 9); lap = .010 * (1 if .02 < u < .5 else 0)
                front = max(q, 0) ** .7; x = w * c * (1 + .05 * f_ * np.sin(t * 17 + c * 2)); z = .006 + d * front + (fold + lap) * front * (1 if q > 0 else 0); ring_.append(V(x, y + .012 * f_ * np.sin(c * 5 + 1) - (.02 * (1 - abs(c)) if t < .04 else 0), z))
            rows.append(ring_)
        k.loft(rows, 'tweed', (True, True), 75); k.parts[-1]['stay'] = True
        for s in (-1, 1):                                                                                  # the sleeves hang empty
            P = [V(s * .135, -.085, .050), V(s * .178, -.150, .052), V(s * .205, -.270, .060), V(s * .214, -.420, .074), V(s * .222, -.560, .070), V(s * .230, -.700, .060)]; q = curve(P, 5); L = len(q); R_ = [np.interp(i / (L - 1), (0, .12, .4, .8, 1), (.040, .062, .060, .052, .056)) * (1 + .05 * np.sin(i * 1.7) * np.sin(i * .53 + s)) for i in range(L)]
            k.tube(q, R_, 'tweed', 18, True, 80, (0, 0, 1), .62); k.parts[-1]['stay'] = True; [k.rod((s * .230 + s * .046, -.66 - .018 * i, .066), (s * .230 + s * .052, -.66 - .018 * i, .066), .0062, 'horn', 10) for i in range(3)]
        for s in (-1, 1):                                                                                  # the collar turned over, and the lapels
            A = [V(s * .010, .040, .020), V(s * .060, .030, .034), V(s * .088, -.012, .066), V(s * .070, -.080, .118), V(s * .034, -.200, .146), V(s * .012, -.300, .146)]; B = [V(s * .014, .000, .040), V(s * .082, -.016, .060), V(s * .128, -.060, .098), V(s * .126, -.130, .126), V(s * .078, -.220, .142), V(s * .014, -.306, .148)]
            a, b = curve(A, 4), curve(B, 4); m_ = [(p + q) / 2 + V(0, 0, .010) for p, q in zip(a, b)]; k.grid([a, m_, b][::-s], 'tweed', 75); k.parts[-1]['stay'] = True; k.grid([[p - V(0, 0, .004) for p in u] for u in ([a, m_, b][::s])], 'tweed', 75)
            k.box((s * .125, -.600, .118), (.130, .050, .010), 'tweed', .004, 0)
        for y in (-.36, -.50, -.64): k.rod((.018, y, .118), (.018, y, .134), .0115, 'horn', 14)
        k.tube(curve([V(-.02, .022, .010), V(-.012, .044, .004), V(.012, .044, .004), V(.02, .022, .010)], 4), .0022, 'horn', 6); k.box((.142, -.560, .124), (.052, .058, .0012), 'card', 0, 0, R('z', .12))
    with k.node('hat'), k.at(T(8, 0, 0)):
        def wob(p): a = np.arctan2(p[:, 2], p[:, 0]); q = p.copy(); q[:, 0] *= 1.13; h = clamp((p[:, 1] - .012) / .10, 0, 1); q[:, 1] -= .034 * h ** 3 * np.exp(-(p[:, 2] / .030) ** 2); q[:, 2] *= 1 - .20 * h * (p[:, 0] > .02) * np.exp(-((p[:, 1] - .085) / .04) ** 2); q[:, 1] += .016 * (np.hypot(p[:, 0], p[:, 2]) > .100) * np.cos(2 * a + np.pi) + .006 * np.sin(a * 3); return q
        with k.at(T(0, -.090, .022) @ R('x', np.pi / 2 - .22)): k.lathe([(.0, .112), (.045, .112), (.070, .106), (.082, .088), (.087, .050), (.089, .010), (.094, .003), (.120, .002), (.141, .006), (.143, .003), (.140, -.001), (.094, -.003), (.086, .006), (.080, .060), (.0, .075)], 'felt', 48, 60, wob); k.lathe([(.0885, .036), (.0915, .034), (.0925, .008), (.0890, .006)], 'band', 48, 40, wob)
    with k.node('shade'), k.at(T(10, 0, 0)): k.lathe([(.012, .150), (.030, .148), (.034, .110), (.060, .085), (.120, .045), (.150, .0), (.152, -.004), (.148, -.003), (.117, .040), (.058, .078), (.030, .100), (.0, .104)], 'enamel', 40, 50); k.rod((0, .14, 0), (0, 1.2, 0), .0035, 'cable', 7)
    with k.node('signal'), k.at(T(12, 0, 0)): k.box((0, 0, .018), (.090, .130, .036), 'tinbox', .004, 1); turned(k, [(.030, .044), (.034, .042), (.036, .034), (.030, .034)], 'brass', 28); [k.bolt((x, y, .036), (0, 0, 1), .003, 'brass') for x in (-.036, .036) for y in (-.056, .056)]
    def weave(c0, c1):
        B = cloth(c0)
        def c(g): C, r, z = B[0](g); p = g.q; w = step(-.3, .3, np.sin((p[:, 0] + np.abs((p[:, 2] * 55) % 2 - 1) * .008) * 1500)); return mix(C, np.asarray(c1) * (.6 + .6 * fbm(p * 30, 3))[:, None], w * .55), r, z
        return (c, *B[1:])
    k.bake('clinic_next', 1024, dict(paint=gloss((.60, .625, .56), .30), tweed=weave((.150, .115, .080), (.090, .085, .085)), horn=flat((.050, .030, .018), .3, 0, .5), card=flat((.70, .64, .48), .85, 0, .5), felt=cloth((.085, .075, .068), 1400.), band=cloth((.030, .026, .028), 2200., .7), enamel=enamel((.42, .47, .44), .4), cable=rubber(), tinbox=paint((.56, .55, .46), .3, rust=.5), brass=brass(shine=.4)), 40, .012, .25, loose=('reveal', 'coat', 'hat', 'shade', 'signal'))

def photo():
    """Dr. Amory, thirty one years ago or so. Taken with dev/photo.gd, printed here."""
    from PIL import Image, ImageFilter; im = Image.open(os.environ['PHOTO']).convert('L'); w, h = im.size; im = im.crop(((w - int(h * .775)) // 2, 0, (w + int(h * .775)) // 2, h)).resize((620, 800), Image.LANCZOS).filter(ImageFilter.GaussianBlur(1.0)); a = np.asarray(im, float) / 255; y, x = np.mgrid[:800, :620]; q = np.stack([x / 90., y / 90., 0 * x], -1).reshape(-1, 3); n = fbm(q, 5).reshape(800, 620); g = np.random.RandomState(2)
    a = np.clip((a - .04) * 1.08, 0, 1) ** .95; v = np.hypot((x - 310) / 380., (y - 380) / 480.); a = a * (1.06 - .42 * v ** 2) + g.randn(800, 620) * .022 + .05 * (n - .45); a = .07 + .86 * np.clip(a, 0, 1); c = a[..., None] * np.array([1.0, .925, .80]); c = c * (1 - .20 * np.clip((n - .55) * 5, 0, 1))[..., None]
    m = np.maximum(np.maximum(26 - x, x - 594), np.maximum(26 - y, y - 774)) > 0; c[m] = (np.array([.80, .755, .65]) * (.8 + .4 * n[..., None]))[m]; Image.fromarray(np.round(np.clip(c, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, 'clinic_photo.png'), optimize=True)

def bag(im, d):
    """The label on the bag of blood, and the printing on the plastic."""
    W, H = im.size; d.rectangle((0, 0, W, H), fill=(214, 208, 190)); d.rectangle((0, 0, W, 78), fill=(150, 28, 22)); d.text((W / 2, 40), 'BLOOD', fill=(232, 226, 208), font=letters(52), anchor='mm')
    for y, t in ((116, 'Name'), (176, 'Date'), (236, 'Eye'), (296, 'Taken by')): d.text((22, y), t, fill=(40, 34, 30), font=letters(26), anchor='lm'); d.line((150, y + 14, W - 22, y + 14), fill=(90, 80, 70), width=2)
    d.text((W / 2, 352), 'STOP AT 450 ml', fill=(150, 28, 22), font=letters(34), anchor='mm')

# ---------------------------------------------------------------- light that does not reach the corners of the room
SPAN = 10.
def faces():
    """Where each side of the room lies in its picture. walls.gd has the same list."""
    w, d = ROOM[1] - ROOM[0], ROOM[3] - ROOM[2]; a, g = .05, .10; b = a + w + g; return dict(front=(a, a, w, TALL), back=(a, a + TALL + g, w, TALL), floor=(a, a + 2 * TALL + 2 * g, w, d), ceiling=(b, a, w, d), left=(b, a + d + g, d, TALL), right=(b, a + d + TALL + 2 * g, d, TALL))
def shade():
    from PIL import Image; from embreex import rtcore_scene; from embreex.mesh_construction import TriangleMesh; f32 = lambda a: np.ascontiguousarray(a, np.float32)
    things = [load_tris('clinic_room'), load_tris('clinic_chair'), shell()]; sc = rtcore_scene.EmbreeScene(); TriangleMesh(sc, np.concatenate(things).astype(np.float32)); n = 1024; g = np.random.RandomState(4); x0, x1, z0, z1 = ROOM
    im = np.ones((n, n)); got = np.zeros((n, n), bool); u = (np.arange(n) + .5) / n * SPAN; U, W_ = np.meshgrid(u, u)
    for side, (a, b, w, h) in faces().items():
        m = (U > a - .04) & (U < a + w + .04) & (W_ > b - .04) & (W_ < b + h + .04); p, q = clamp(U[m] - a, .002, w - .002), clamp(W_[m] - b, .002, h - .002); o = 0 * p
        P, N = dict(front=(np.c_[x0 + p, q, o + z0], (0, 0, 1)), back=(np.c_[x0 + p, q, o + z1], (0, 0, -1)), floor=(np.c_[x0 + p, o, z0 + q], (0, 1, 0)), ceiling=(np.c_[x0 + p, o + TALL, z0 + q], (0, -1, 0)), left=(np.c_[o + x0, q, z0 + p], (1, 0, 0)), right=(np.c_[o + x1, q, z0 + p], (-1, 0, 0)))[side]; N = V(*N); O = P + N * .003; ao = 0 * o
        for i in range(96): d = g.normal(size=P.shape); d /= np.linalg.norm(d, axis=1)[:, None]; d = d + N; d /= np.maximum(np.linalg.norm(d, axis=1), 1e-6)[:, None]; t = np.minimum(np.asarray(sc.run(f32(O), f32(d), dists=np.full(len(P), 1.1, np.float32), query='DISTANCE')), 1.1) / 1.1; ao += t ** .6 / 96
        im[m] = clamp(ao / .97, 0, 1) ** 1.5; got |= m
    k_ = gaussian_filter(got.astype(float), 1.2); im = np.where(got, gaussian_filter(np.where(got, im, 0), 1.2) / np.maximum(k_, 1e-6), 1); Image.fromarray(np.round(im * 255).astype(np.uint8)).save(os.path.join(OUT, 'clinic_shade.png'), optimize=True); print('shade', im.min(), im.mean())

# ---------------------------------------------------------------- prints
def prints():
    from PIL import Image, ImageDraw
    for name, size, f in (('section', (690, 930), section), ('colour', (512, 690), colour), ('wash', (450, 630), wash), ('dial', (512, 512), dial), ('form', (706, 992), form), ('bag', (400, 384), bag), ('chart', (512, 930), chart)):
        im = Image.new('RGB', size); f(im, ImageDraw.Draw(im)); a = np.asarray(im, float) / 255; h, w = a.shape[:2]; y, x = np.mgrid[:h, :w]; q = np.stack([x / w * 3, y / h * 4, np.full(x.shape, len(name) * 3.)], -1).reshape(-1, 3); n = fbm(q, 5).reshape(h, w)
        if name == 'form': a = fingered(a)
        if name != 'chart': e = np.minimum(np.minimum(x, w - x), np.minimum(y, h - y)) / 60.; a = a * (.80 + .30 * n)[..., None] * (1 - .28 * np.exp(-e))[..., None] * np.array([1., .975, .92])
        Image.fromarray(np.round(np.clip(a, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, f'clinic_{name}.png'), optimize=True)
def fingered(a):
    """His thumb on the paper, twice, and what fell on it this morning."""
    h, w = a.shape[:2]; y, x = np.mgrid[:h, :w].astype(float); K = 706 / .210; m = np.zeros((h, w)); f = lambda k, o=3, z=0.: fbm(np.stack([x / K * k, y / K * k, np.full(x.shape, z)], -1).reshape(-1, 3), o).reshape(h, w); b = f(90, 3, 3.)
    for X, Y, A, s in ((.066, .262, .35, 1.), (.128, .279, -.12, .75)):
        u, v = (x / K - X) * np.cos(A) - (y / K - Y) * np.sin(A), (x / K - X) * np.sin(A) + (y / K - Y) * np.cos(A); r = np.hypot(u / .0095, np.where(v < 0, v / .0130, v / .0300)); m = np.maximum(m, s * step(1., .70, r + .5 * (b - .5)) * np.where(v < .006, .45 + .55 * (.5 + .5 * np.sin(np.hypot(u, (v - .008) * .8) * 5600 + 6 * b)), step(.34, .62, noise(np.stack([u * 1400, v * 60, 0 * u + X * 90], -1).reshape(-1, 3)).reshape(h, w) + .25 - v * 8)) * (.55 + .8 * f(420)))
    for X, Y, r in ((.147, .219, .0052), (.156, .231, .0019), (.139, .236, .0012), (.160, .213, .0010), (.105, .203, .0016)): m = np.maximum(m, step(1.06, .92, np.hypot(x / K - X, y / K - Y) / r + .10 * (b - .5)) * (.72 + .28 * step(.55, 1., np.hypot(x / K - X, y / K - Y) / r)))
    return a * (1 - m[..., None]) + np.array([.23, .020, .012]) * m[..., None]
def chart(im, d):
    """Read the bottom line. It is not the one Dr. Amory says."""
    W, H = im.size; d.rectangle((0, 0, W, H), fill=(255, 255, 255)); y = 60
    for i, (t, s) in enumerate((('E', 200), ('F P', 140), ('T O Z', 100), ('L P E D', 74), ('N H U A R', 54), ('S K V C D O', 40), ('Y U R W E H N', 30))):
        f = letters(s); w = d.textlength(t.replace(' ', '  '), font=f); d.text((W / 2, y + s / 2), t.replace(' ', '  '), fill=(8, 8, 10), font=f, anchor='mm'); d.text((W - 24, y + s / 2), str(i + 1), fill=(90, 90, 96), font=letters(15, False), anchor='mm'); y += s + 24 + s * .10
        if i in (4, 5): d.line((60, y - 14, W - 60, y - 14), fill=((40, 140, 60) if i == 4 else (190, 40, 30)), width=5)
def centred(d, W, L): [d.text((W / 2, y), t, fill=(38, 32, 28), font=letters(s), anchor='mm') for y, t, s in L]
def dial(im, d):
    W, H = im.size; d.rectangle((0, 0, W, H), fill=(214, 208, 188))
    for i in range(60): a = i * tau / 60; r0 = .455 if i % 5 else .43; d.line([(W * (.5 + q * np.sin(a)), H * (.5 - q * np.cos(a))) for q in (r0, .475)], fill=(30, 26, 24), width=2 if i % 5 else 6)
    for i in range(12): a = i * tau / 12; d.text((W * (.5 + .36 * np.sin(a)), H * (.5 - .36 * np.cos(a))), str(i or 12), fill=(30, 26, 24), font=letters(46), anchor='mm')
def section(im, d):
    W, H = im.size; d.rectangle((0, 0, W, H), fill=(214, 202, 170)); cx, cy, r = W * .5, H * .44, W * .33; centred(d, W, [(60, 'THE HUMAN EYE', 44), (104, 'in section', 24)])
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(224, 208, 196), outline=(140, 60, 50), width=12); d.ellipse((cx - r + 16, cy - r + 16, cx + r - 16, cy + r - 16), outline=(180, 110, 60), width=6); d.ellipse((cx - r * 1.16, cy - r * .42, cx - r * .62, cy + r * .42), fill=(196, 214, 214), outline=(90, 100, 110), width=5); d.ellipse((cx - r * .80, cy - r * .32, cx - r * .48, cy + r * .32), fill=(226, 214, 160), outline=(120, 90, 50), width=5)
    for s in (-1, 1): d.polygon([(cx - r * .86, cy + s * r * .52), (cx - r * .74, cy + s * r * .14), (cx - r * .68, cy + s * r * .50)], fill=(90, 110, 130))
    d.polygon([(cx + r * .94, cy + r * .10), (cx + r * 1.42, cy + r * .30), (cx + r * 1.42, cy + r * .56), (cx + r * .86, cy + r * .42)], fill=(206, 170, 80), outline=(120, 80, 40)); g = np.random.RandomState(3)
    for i in range(9): a = .25 + g.uniform(-1.2, 1.2); p = [(cx + r * .9, cy + r * .24)]; [p.append((p[-1][0] - 26 * np.cos(a) + g.randn() * 5, p[-1][1] - 26 * np.sin(a) + g.randn() * 5)) for _ in range(7)]; d.line(p, fill=(170, 40, 30), width=3)
    for t, x, y, u, v in (('cornea', .13, .215, .165, .375), ('iris', .12, .665, .245, .505), ('lens', .36, .735, .305, .500), ('vitreous body', .62, .735, .52, .56), ('retina', .84, .215, .765, .330), ('optic nerve', .85, .665, .90, .515)):
        d.line((W * x, H * y + (16 if v > y else -16), W * u, H * v), fill=(60, 50, 44), width=2); d.text((W * x, H * y), t, fill=(50, 40, 34), font=letters(24, False), anchor='mm')
    centred(d, W, [(H - 120, 'Injections are given here, four millimetres', 24), (H - 88, 'behind the edge of the cornea.', 24)]); d.line((cx - r * 1.12, cy - r * 1.02, cx - r * .66, cy - r * .62), fill=(30, 30, 34), width=5); d.line((cx - r * 1.12, cy - r * 1.02, cx - r * 1.24, cy - r * 1.125), fill=(150, 146, 130), width=20)
def colour(im, d):
    W, H = im.size; d.rectangle((0, 0, W, H), fill=(206, 200, 184)); g = np.random.RandomState(5); cx, cy, r = W / 2, H * .44, W * .42
    for _ in range(1500):
        a, q, s = g.rand() * tau, r * g.rand() ** .5, g.uniform(4, 11); x, y = cx + q * np.cos(a), cy + q * np.sin(a); u, v = (x - cx) / r, (y - cy) / r; seven = (abs(v + .5) < .10 and abs(u) < .42) or (abs(u - (.36 - (v + .5) * .42)) < .11 and -.5 < v < .62)
        c = ((176, 96, 60), (196, 120, 70), (160, 80, 58)) if seven else ((120, 136, 80), (142, 150, 96), (104, 124, 78)); d.ellipse((x - s, y - s, x + s, y + s), fill=c[g.randint(3)])
    centred(d, W, [(H - 70, 'What number do you see?', 30)])
def wash(im, d):
    W, H = im.size; d.rectangle((0, 0, W, H), fill=(196, 206, 200)); d.rectangle((0, 0, W, 92), fill=(40, 92, 96)); d.text((W / 2, 46), 'NOW WASH YOUR HANDS', fill=(224, 226, 214), font=letters(32), anchor='mm')
    for i, t in enumerate(('Palm to palm.', 'Between the fingers.', 'Both thumbs.', 'The nails.', 'Rinse. Dry.', '', 'Clean hands save sight.')): d.text((40, 140 + i * 62), (f'{i + 1}.  ' if i < 5 else '') + t, fill=(30, 40, 40), font=letters(27, i > 5))
def label(im, d): W, H = im.size; d.rectangle((0, 0, W, H), fill=(214, 210, 196)); [(d.rectangle((x + 12, 14, x + W // 2 - 12, 60), fill=(150, 40, 34)), d.text((x + W / 4, 37), 'EYE DROPS', fill=(230, 224, 210), font=letters(30), anchor='mm'), d.text((x + W / 4, 88), 'tetracaine 1%', fill=(40, 36, 32), font=letters(24), anchor='mm'), d.text((x + W / 4, 122), 'Do not rub', fill=(40, 36, 32), font=letters(20, False), anchor='mm')) for x in (0, W // 2)]
def form(im, d):
    W, H = im.size; d.rectangle((0, 0, W, H), fill=(222, 218, 204)); centred(d, W, [(60, 'EYE CLINIC', 40), (100, 'Dr. R. Amory', 26)]); d.line((40, 128, W - 40, 128), fill=(60, 54, 48), width=3)
    for i, t in enumerate(('Patient', 'Referred by', 'Complaint', 'Allergies')): d.text((46, 160 + i * 46), t, fill=(70, 62, 54), font=letters(22, False)); d.line((200, 188 + i * 46, W - 46, 188 + i * 46), fill=(150, 142, 128), width=2)
    d.text((46, 372), 'To be treated:', fill=(50, 44, 40), font=letters(26)); d.rectangle((60, 430, 130, 500), outline=(50, 44, 40), width=4); d.rectangle((60, 540, 130, 610), outline=(50, 44, 40), width=4); d.text((160, 440), 'RIGHT eye', fill=(40, 34, 30), font=letters(40)); d.text((160, 550), 'LEFT eye', fill=(40, 34, 30), font=letters(40))
    d.line((66, 572, 90, 606), fill=(20, 30, 110), width=9); d.line((90, 606, 146, 520), fill=(20, 30, 110), width=9); d.ellipse((146, 536, 400, 616), outline=(150, 24, 20), width=6)
    for i in range(6): d.line((46, 700 + i * 42, W - 46, 700 + i * 42), fill=(160, 152, 138), width=2)
    from PIL import ImageFont; pen = lambda z: ImageFont.truetype(HAND, z); [d.text((x, y), t, fill=(24, 32, 104), font=pen(z)) for x, y, t, z in ((214, 146, 'A. Pell', 44), (214, 238, 'cannot see', 40), (214, 286, 'needles', 40), (60, 652, '9.30 this morning', 42), (60, 694, 'given.  he moved.', 42))]

if __name__ == '__main__':
    for q in sys.argv[1:] or ['room', 'chair', 'mask', 'rest', 'tools', 'loupes', 'prints', 'shade']: globals()[q]()
