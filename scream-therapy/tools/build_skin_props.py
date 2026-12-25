#!/usr/bin/env python3
"""What stands and hangs in the skin clinic ("Hole in One"): python3 tools/build_skin_props.py [room table tools fruit prints shade]
You sit at the origin and look along -z over the table. The room is ROOM: left, right, front (with the door, the counter and the telephone), back. On the right, behind the wall, is the eye clinic.
Everything in here that has holes is something every such room has: ceiling boards, small round tiles, a sponge, dried lotus, a chair of pressed steel. Put in place by episodes/hole_in_one/."""
import os, sys
import numpy as np
from hard import *
from hard import OUT, _grime, _o
from sculpt import mesh_region, sphere, ellipsoid, capsule, smin, smax, orient, length
from build_motel_props import rrect, slab, bowl, hinge, knob, pull, china, greasy, gloss, plated, steel, load_tris, mug, bottle
from build_clinic_props import quad, turned, knurl, washed, centred, ring
ROOM = (-1.50, 1.45, -2.45, 1.15); TALL = 2.55; DOOR = (.54, 1.30, 2.04); WINDOW = (-1.52, -.52, 1.02, 1.98); LAMP = (-.31, .31, -1.36, -.14); TOP = .74
SEAT = [(x, y, z) for x in (-.25, 0, .25) for y in (1.0, 1.2, 1.4) for z in (-.35, 0, .2)]; tau = 2 * np.pi

def shell():
    """The walls, so that they shade what stands against them."""
    l, r, f, b = ROOM; H = TALL; t = quad((l, 0, f), (r, 0, f), (r, 0, b), (l, 0, b)) + quad((r, 0, f), (r, H, f), (r, H, b), (r, 0, b)) + quad((l, 0, b), (r, 0, b), (r, H, b), (l, H, b)); z0, z1, y0, y1 = WINDOW
    t += quad((l, 0, f), (l, H, f), (l, H, z0), (l, 0, z0)) + quad((l, 0, z1), (l, H, z1), (l, H, b), (l, 0, b)) + quad((l, 0, z0), (l, y0, z0), (l, y0, z1), (l, 0, z1)) + quad((l, y1, z0), (l, H, z0), (l, H, z1), (l, y1, z1)) + quad((l - .16, y0, z0), (l - .16, y1, z0), (l - .16, y1, z1), (l - .16, y0, z1))
    t += quad((l, 0, f), (DOOR[0], 0, f), (DOOR[0], H, f), (l, H, f)) + quad((DOOR[1], 0, f), (r, 0, f), (r, H, f), (DOOR[1], H, f)) + quad((DOOR[0], DOOR[2], f), (DOOR[1], DOOR[2], f), (DOOR[1], H, f), (DOOR[0], H, f)) + quad((DOOR[0], 0, f - .06), (DOOR[1], 0, f - .06), (DOOR[1], DOOR[2], f - .06), (DOOR[0], DOOR[2], f - .06))
    x0, x1, z0, z1 = LAMP; t += quad((l, H, f), (r, H, f), (r, H, z0), (l, H, z0)) + quad((l, H, z1), (r, H, z1), (r, H, b), (l, H, b)) + quad((l, H, z0), (x0, H, z0), (x0, H, z1), (l, H, z1)) + quad((x1, H, z0), (r, H, z0), (r, H, z1), (x1, H, z1)); return np.array(t)

# ---------------------------------------------------------------- stuff
def dotted(m, pitch, r, a=0, b=1, hexed=True, deep=(.010, .010, .010), dish=.0008):
    """m, with rows of round holes through it. a and b: which of the part's own directions the rows run along."""
    def d(g):
        u, v = g.q[:, a] / pitch, g.q[:, b] / (pitch * (.866 if hexed else 1)); j = np.floor(v + .5); u = u + (.5 * (j % 2) if hexed else 0); x, y = (u - np.floor(u + .5)) * pitch, (v - j) * pitch * (.866 if hexed else 1); return np.hypot(x, y), np.minimum(g.half[:, a] - np.abs(g.q[:, a]), g.half[:, b] - np.abs(g.q[:, b])) > pitch * .7
    def c(g): C, q, z = m[0](g); e, ok = d(g); k = step(r * 1.10, r * .88, e) * ok; return mix(C, np.asarray(deep), k), q * (1 - k) + k, z * (1 - k)
    return c, lambda g: m[1](g) - dish * step(r * 1.4, r * .8, d(g)[0]) * d(g)[1]
def skinned(tone=(.62, .55, .44)):
    """Cork: brown, with crumbs."""
    def c(g): p = _o(g); a, b = fbm(p * 60, 3), noise(p * 190); C = np.asarray(tone) * (.72 + .5 * a)[:, None]; C = mix(C, (.13, .075, .040), step(.62, .74, b) * .7); C = mix(C, (.62, .44, .28), step(.68, .80, noise(p * 150 + 9)) * .5); C, r = _grime(g, C, .92, .6); return C, r, np.zeros(len(p))
    return c, lambda g: .0008 * noise(_o(g) * 190)
def pod_stuff():
    def c(g):
        p = _o(g); up = step(.004, .0002, g.w[:, 1] * 0 + 1) ; a = fbm(p * V(120, 30, 120), 3); C = mix(np.full((len(p), 3), 1.) * V(.215, .135, .070), V(.40, .29, .165), a); C, r = _grime(g, C, .82, 1.1, (.030, .016, .008)); return C, r, np.zeros(len(p))
    return c, lambda g: .0006 * fbm(_o(g) * V(200, 26, 200), 2)
def seed_stuff(): return flat((.085, .050, .026), .38, 0, .5)
def spongy(tone, dark):
    def c(g): p = _o(g); C = mix(np.tile(np.asarray(dark, float), (len(p), 1)), np.asarray(tone, float), clamp(g.ao * 1.9 - .85, 0, 1)); C = C * (.80 + .4 * fbm(p * 90, 3))[:, None]; return C, np.full(len(p), .92), np.zeros(len(p))
    return c, lambda g: .0010 * fbm(_o(g) * 320, 2)
def crumpet_stuff():
    def c(g): p = _o(g); top = step(.004, .011, g.q[:, 1] if False else g.w[:, 1] - g.w[:, 1].min()); C = mix(np.tile(V(.52, .30, .12), (len(p), 1)), V(.80, .66, .43), top); C = mix(C, V(.36, .17, .055), step(.35, .75, fbm(p * 40, 3)) * .5 * (1 - .4 * top)); C = C * (.30 + .75 * g.ao)[:, None]; w = step(.45, .7, fbm(p * 28 + 7, 3)) * top; return mix(C, V(.80, .60, .20), w * .4), .80 - .62 * w, np.zeros(len(p))
    return c, lambda g: .0006 * fbm(_o(g) * 260, 3)

# ---------------------------------------------------------------- things that are full of holes by nature, sculpted
def shape(k, f, lo, hi, st, n, mat, angle=70):
    v, t = mesh_region(f, lo, hi, st, n); t, _ = orient(f, v, t); k.add(v, t, mat, angle)
def pod(k, R0, seed, n):
    """A dried lotus: a cone with a flat top full of cups, a seed in most of them. The top is at y = 0."""
    g = np.random.RandomState(seed); P = [V(0, 0)]; tries = 0
    while len(P) < n and tries < 9000: tries += 1; a, q = g.uniform(0, tau), R0 * .80 * np.sqrt(g.rand()); u = V(q * np.cos(a), q * np.sin(a)); P.append(u) if all(np.hypot(*(u - w)) > R0 * .285 for w in P) else None
    cup = R0 * .118; r = [cup * g.uniform(.86, 1.14) for _ in P]
    def f(p):
        a = np.arctan2(p[..., 2], p[..., 0]); q = np.hypot(p[..., 0], p[..., 2]); wave = 1 + .035 * np.sin(a * 9 + seed) + .03 * np.sin(a * 4 + 2 * seed); y = p[..., 1]; prof = np.interp(-y, (0, .004, .012, .030, .050, .062), (R0 * .985, R0, R0 * .93, R0 * .52, R0 * .20, R0 * .10)); d = (q - prof * wave) * .80; d = smax(d, y - .0012 * np.sin(a * 5) - .0035 * (q / R0) ** 2, .0016); d = smax(d, -.066 - y, .002)
        for u, c in zip(P, r): d = smax(d, -capsule(p, (u[0], -.0060, u[1]), (u[0], .02, u[1]), c, c * 1.08), .0014)
        return d
    shape(k, f, (-R0 * 1.12, -.068, -R0 * 1.12), (R0 * 1.12, .006, R0 * 1.12), R0 * .030, 2700, 'pod')
    for u, c in zip(P[1:], r[1:]):
        if g.rand() < .82: h = g.uniform(-.0052, -.0012); k.loft([[V(u[0] + c * s * .80 * np.cos(b), h + y * c, u[1] + c * s * .80 * np.sin(b)) for b in np.arange(9) / 9 * tau] for s, y in ((.45, -.9), (.95, -.35), (1., .15), (.72, .62), (.30, .80))], 'seed', (True, True), 70)
def holes_in(f, P, r): return lambda p: [d := f(p)] and _cut(d, p, P, r)
def _cut(d, p, P, r):
    for c, q in zip(P, r): d = smax(d, -sphere(p, c, q), .0010)
    return d
def sponge(k):
    g = np.random.RandomState(12); body = lambda p: smin(ellipsoid(p, (0, .030, 0), (.066, .036, .046)), ellipsoid(p, (.030, .036, .012), (.040, .030, .034)), .02) + .0022 * (fbm(p * 60, 2) - .5); P, r = [], []
    D = g.normal(size=(5000, 3)); D /= np.linalg.norm(D, axis=1)[:, None]; W = g.choice([.0092, .0068, .0048, .0036], size=5000, p=[.05, .20, .35, .40]); W[::-1].sort(); far = np.zeros(5000)
    for t in np.linspace(.02, .10, 81): far = np.where(body(V(.005, .031, 0) + D * t) < 0, t, far)
    for d, t, w in zip(D, far, W):
        s = V(.005, .031, 0) + d * t
        if len(P) < 230 and s[1] > .003 and all(np.linalg.norm(s - q) > (w + z) * .98 for q, z in zip(P, r)): P.append(s); r.append(w)
    shape(k, holes_in(body, P, r), (-.080, -.008, -.060), (.084, .076, .060), .0019, 8000, 'sponge')
def crumpet(k):
    """With one bite out of it."""
    g = np.random.RandomState(5); P, r = [], []
    def body(p): q = np.hypot(p[..., 0], p[..., 2]); d = smax(q - .0455 - .0012 * np.sin(np.arctan2(p[..., 2], p[..., 0]) * 5), np.abs(p[..., 1] - .0100) - .0098, .0060); b = np.minimum.reduce([np.hypot(p[..., 0] - x, p[..., 2] - z) - w for x, z, w in ((.044, .020, .0125), (.047, .002, .0110), (.034, .036, .0115))]); return smax(d, -b, .0012)
    while len(P) < 150:
        a, q = g.uniform(0, tau), .041 * np.sqrt(g.rand()); w = g.choice([.0024, .0018, .0013], p=[.3, .4, .3]); s = V(q * np.cos(a), .0195, q * np.sin(a))
        if all(np.hypot(s[0] - c[0], s[2] - c[2]) > (w + z) * 1.08 for c, z in zip(P, r)): P.append(s); r.append(w)
    f = lambda p: _tubes(body(p), p, P, r); shape(k, f, (-.050, -.002, -.050), (.050, .022, .050), .00125, 6500, 'crumpet')
def _tubes(d, p, P, r):
    for c, q in zip(P, r): d = smax(d, -capsule(p, (c[0], .0085, c[2]), (c[0], .03, c[2]), q, q * 1.1), .0006)
    return d
def fruit():
    """On the counter: lotus in a vase, the sponge by the tap, a plate with a crumpet. The origins are where they stand."""
    k = Kit(); k.pivot = {'vase': V(0, 0, 0), 'sponge': V(1, 0, 0), 'plate': V(2, 0, 0)}
    with k.node('vase'):
        k.lathe([(.0, .012), (.020, .012), (.030, .030), (.033, .070), (.024, .130), (.018, .165), (.021, .185), (.0245, .186), (.0230, .165), (.0290, .130), (.0390, .070), (.0370, .026), (.0300, .004), (.0290, .0), (.0, .0)], 'glaze', 26, 50)
        for i, (x, z, h, R0, tilt, yaw, n) in enumerate(((.014, .016, .365, .040, .72, .95, 17), (-.026, .004, .345, .034, .85, 3.0, 14), (.030, -.014, .320, .031, .80, -1.0, 13), (-.004, -.020, .430, .036, .55, 1.6, 15), (-.034, .028, .300, .027, 1.05, 2.4, 11))):
            top = V(x * 3.2, h, z * 3.2); d = V(np.sin(yaw + .5 * i) * 0 + np.cos(yaw) * np.sin(tilt), np.cos(tilt), np.sin(yaw) * np.sin(tilt)); foot = top - d * .064; k.tube(curve([V(x * .3, .02, z * .3), V(x * .4, .19, z * .4), (V(x * 1.2, h - .06, z * 1.2) + foot) / 2 - V(0, .02, 0), foot], 5), .0032, 'stalk', 7)
            with k.at(look(top, np.cross(V(1, 0, 0), d) if abs(d[0]) < .9 else np.cross(V(0, 0, 1), d), d)): pod(k, R0, 3 + i, n)
    with k.node('sponge'), k.at(T(1, 0, 0)): sponge(k)
    with k.node('plate'), k.at(T(2, 0, 0)):
        k.lathe([(.0, .0060), (.052, .0060), (.066, .0120), (.086, .0180), (.0875, .0170), (.067, .0085), (.052, .0010), (.050, .0), (.0, .0)], 'glaze2', 40, 50)
        with k.at(T(-.006, .0062, .004) @ R('y', .5)): crumpet(k)
        cr = np.random.RandomState(3); [k.box((.046 + cr.uniform(-.020, .022), .0075 + cr.uniform(0, .002), .024 + cr.uniform(-.018, .018)), V(*cr.uniform(.0010, .0032, 3)), 'crumb', .0004, m=R('y', cr.uniform(0, 3))) for _ in range(16)]
    k.bake('skin_fruit', 1024, dict(pod=pod_stuff(), seed=seed_stuff(), stalk=wood((.30, .22, .12), (.13, .08, .04), wear=.4), sponge=spongy((.74, .52, .25), (.16, .070, .020)), crumpet=crumpet_stuff(), crumb=flat((.60, .42, .21), .9, 0, .2), glaze=china((.24, .33, .30), .5), glaze2=china((.70, .69, .64), .4)), 48, .006, eyes=[(x, .45, z) for x in (-.3, .3, 1, 2) for z in (.6, .9)], away=.45)

# ---------------------------------------------------------------- the room
def cabinet(k, x0, x1, y0, y1, z0, d, n, mat='cab', low=False, bar=True):
    """Doors side by side, looking to +z."""
    w = x1 - x0; k.box(((x0 + x1) / 2, (y0 + y1) / 2, z0 + d / 2), (w, y1 - y0, d), mat, .004, 0)
    for i in range(n):
        c, h = x0 + w * (i + .5) / n, y1 - y0 - .020
        with k.at(T(c, (y0 + y1) / 2, z0 + d + .001)):
            k.box((0, 0, .008), (w / n - .008, h, .018), mat, .0035, 1); s = 1 if i % 2 == 0 else -1; k.to(T(s * (w / n / 2 - .040), h * (.32 if low else -.32), .017)); pull(k, .085, .020, .0042, 'chrome') if bar else None
def porthole(k, w, y0, y1, c, r, t, mat, n=48):
    """A flat door leaf from y0 to y1 with a round hole in it."""
    A = np.sort(np.r_[np.arange(n) / n * tau, [np.arctan2(y - c[1], x - c[0]) % tau for x in (0, w) for y in (y0, y1)]]); O = []
    for a in A: dx, dy = np.cos(a), np.sin(a); s = min([q for q in ((w - c[0]) / dx if dx > 1e-9 else 9, -c[0] / dx if dx < -1e-9 else 9, (y1 - c[1]) / dy if dy > 1e-9 else 9, (y0 - c[1]) / dy if dy < -1e-9 else 9)]); O.append((c[0] + dx * s, c[1] + dy * s))
    I = [(c[0] + r * np.cos(a), c[1] + r * np.sin(a)) for a in A]
    for z, fl in ((t / 2, False), (-t / 2, True)): k.grid([[V(*(np.array(o) * (1 - s) + np.array(i) * s), z) for s in (0, .5, 1)] for o, i in zip(O + O[:1], I + I[:1])], mat, 30, flip=fl)
    k.grid([[V(*i, z) for z in (-t / 2, t / 2)] for i in I + I[:1]], mat, 40, flip=True)
def curled(a, b, turns, r, sag=0., n=10):
    """A telephone cord."""
    a, b = np.asarray(a, float), np.asarray(b, float); d = b - a; f = d / np.linalg.norm(d); u = np.cross(f, V(0, 0, 1)); u /= np.linalg.norm(u); v = np.cross(f, u); t = np.linspace(0, 1, turns * n + 1); return a + d * t[:, None] + V(0, -1, 0) * (sag * 4 * t * (1 - t))[:, None] + r * (np.cos(t * turns * tau)[:, None] * u + np.sin(t * turns * tau)[:, None] * v)
def paper(im, d, L, tone=(228, 224, 210)):
    W, H = im.size; d.rectangle((0, 0, W, H), fill=tone); y = 12
    for t, s, c in L:
        if t == '-': d.line((14, y + 4, W - 14, y + 4), fill=c, width=3); y += 14; continue
        if t == '.': [d.line((16, y + 7 * i, W - 16 - (37 * (i * i + 3) % 60), y + 7 * i), fill=c, width=2) for i in range(s)]; y += 7 * s + 6; continue
        d.text((W / 2, y + s * .6), t, fill=c, font=letters(s), anchor='mm'); y += int(s * 1.35)
def leaf(w, h, L, tone=(228, 224, 210)):
    from PIL import Image, ImageDraw
    im = Image.new('RGB', (int(w * 1300), int(h * 1300))); paper(im, ImageDraw.Draw(im), L, tone); return im
INK, RED, BLUE, GREEN = (50, 46, 44), (150, 34, 28), (34, 62, 118), (30, 92, 66)
NOTES = dict(n1=(.150, .210, [('EVENING CLINIC', 15, BLUE), ('-', 0, BLUE), ('Room 1  Eyes', 15, INK), ('Dr. R. Amory', 13, INK), ('Room 2  Skin', 15, INK), ('Dr. J. Pell', 13, INK), ('-', 0, BLUE), ('.', 9, (120, 116, 110)), ('Please wait to be called', 11, INK)], (228, 224, 210)), n2=(.140, .190, [('CHECK', 24, RED), ('YOUR', 24, RED), ('MOLES', 24, RED), ('-', 0, RED), ('.', 10, (120, 116, 110))], (232, 222, 196)), n3=(.120, .085, [('Thank you Dr. Pell', 11, BLUE), ('all gone now!', 11, BLUE), ('x', 12, BLUE)], (236, 214, 150)), n4=(.150, .105, [('IT IS NOT CATCHING', 13, GREEN), ('-', 0, GREEN), ('.', 6, (120, 116, 110))], (214, 226, 210)), n5=(.100, .140, [('LIVING', 15, INK), ('ALONE?', 15, INK), ('-', 0, INK), ('.', 7, (120, 116, 110)), ('Talk to us', 11, INK)], (206, 214, 228)), n6=(.105, .148, [('SCRATCHING', 12, RED), ('MAKES IT WORSE', 10, RED), ('.', 11, (120, 116, 110))], (232, 228, 218)))
def room():
    k = Kit(); l, r, f, b = ROOM; rs = np.random.RandomState(4)
    # ---- the door: flat, with a round window of ground glass. It opens towards you, hinged on the right
    for x, s in ((DOOR[0], -1), (DOOR[1], 1)): k.box((x + s * .040, DOOR[2] / 2, f + .011), (.08, DOOR[2], .032), 'paint', .004, 1); k.box((x - s * .004, DOOR[2] / 2, f - .03), (.012, DOOR[2], .080), 'paint', .002, 1)
    mx = (DOOR[0] + DOOR[1]) / 2; k.box((mx, DOOR[2] + .040, f + .011), (DOOR[1] - DOOR[0] + .16, .08, .032), 'paint', .004, 0); k.box((mx, .006, f - .02), (DOOR[1] - DOOR[0], .012, .10), 'worn', .003, 0)
    W, H, t = DOOR[1] - DOOR[0] - .008, DOOR[2] - .016, .040; hx = V(DOOR[1] - .004, .012, f - .014); k.pivot = {'door': hx, 'glass': hx, 'louvre': V(0, TALL, -.75), 'blind': V(l, 0, -1.02), 'handset': V(.405, 1.545, f + .058), 'chair': V(5, 0, 0), 'swivel': V(7, 0, 0)}
    with k.node('door'), k.at(T(*hx) @ S(-1, 1, 1)):
        k.box((W / 2, .59, 0), (W, 1.18, t), 'door', .003, 1); k.box((W / 2, (1.92 + H) / 2, 0), (W, H - 1.92, t), 'door', .003, 0); porthole(k, W, 1.18, 1.92, (W / 2, 1.55), .150, t, 'door')
        for s in (1, -1):
            with k.at(T(W / 2, 1.55, s * t / 2) @ (S(1) if s > 0 else R('y', np.pi))): turned(k, [(.143, -.012), (.146, .004), (.152, .007), (.170, .006), (.174, .000)], 'chrome', 48, 40); [k.bolt((.161 * np.cos(a), .161 * np.sin(a), .0065), (0, 0, 1), .0032, 'chrome') for a in np.arange(8) / 8 * tau + .2]
            with k.at(T(W - .055, 1.00, s * t / 2) @ (S(1) if s > 0 else R('y', np.pi))): slab(k, .040, .165, .005, ((0, 0), (0, .002), (.002, .0035)), 'chrome', 2); k.to(T(0, .035, .003)); k.tube(curve([V(0, 0, 0), V(0, 0, .036), V((-.02 if s > 0 else .02), 0, .050), V((-.115 if s > 0 else .115), -.004, .050)], 4), .0085, 'chrome', 12)
            k.box((W / 2, .13, s * (t / 2 + .0008)), (W - .04, .20, .0016), 'kick', .0004, 0); [k.bolt((x, y, s * (t / 2 + .0016)), (0, 0, s), .0030, 'chrome') for x in (.04, W - .04) for y in (.05, .21)]
        for y in (.25, 1.02, 1.80):
            with k.at(T(0, y, t / 2 + .001)): hinge(k, .10, .006, 'chrome')
    with k.node('glass'), k.at(T(*hx) @ S(-1, 1, 1)): k.prism([(W / 2 + .148 * np.cos(a), 1.55 + .148 * np.sin(a)) for a in np.arange(40) / 40 * tau], .005, 'white', 0)
    # ---- skirting, and a rail where the tiles end
    P = [(l, b), (l, f), (DOOR[0] - .08, f)], [(DOOR[1] + .08, f), (r, f), (r, b)]
    for y0, prof, m in ((0, [(0, 0), (.014, 0), (.014, .075), (.010, .088), (0, .092)], 'cove'), (1.235, [(0, 0), (.007, .002), (.016, .010), (.018, .020), (.012, .030), (0, .034)], 'paint')):
        for path in P:
            rr = []
            for i, q in enumerate(path):
                q = V(q[0], 0, q[1]); a = V(path[max(i - 1, 0)][0], 0, path[max(i - 1, 0)][1]); c = V(path[min(i + 1, len(path) - 1)][0], 0, path[min(i + 1, len(path) - 1)][1]); d0 = q - a; d1 = c - q; d0 = d0 / np.linalg.norm(d0) if i else d1 / np.linalg.norm(d1); d1 = d1 / np.linalg.norm(d1) if i < len(path) - 1 else d0
                n0, n1 = V(-d0[2], 0, d0[0]), V(-d1[2], 0, d1[0]); m_ = n0 + n1; m_ /= max(m_ @ n0, .3); rr.append([q + m_ * u + V(0, y0 + h, 0) for u, h in prof])
            for u, v in zip(rr, rr[1:]):
                if y0 > 1 and abs(u[0][0] - v[0][0]) < .01 and u[0][0] < 0: cut = lambda z: [V(p[0], p[1], z) for p in u]; k.loft([u, cut(WINDOW[1] + .05)], m, (True, True), 35); k.loft([cut(WINDOW[0] - .05), v], m, (True, True), 35)
                else: k.loft([u, v], m, (True, True), 35)
    # ---- the counter along the front wall: doors, a steel top with a sink pressed into it, cupboards over it
    c0, c1, dp = l + .004, .33, .50; k.box(((c0 + c1) / 2, .05, f + dp / 2 - .03), (c1 - c0 - .02, .10, dp - .06), 'gap', .002, 0); cabinet(k, c0, c1, .10, .845, f + .002, dp - .02, 4, low=True)
    sx, sz = -1.08, f + .27; hw, hd = .20, .165; zf, zb = f + dp + .012, f
    for a, c in (((c0, sx - hw), (zb, zf)), ((sx + hw, c1 + .012), (zb, zf)), ((sx - hw, sx + hw), (zb, sz - hd)), ((sx - hw, sx + hw), (sz + hd, zf))): k.box(((a[0] + a[1]) / 2, .862, (c[0] + c[1]) / 2), (a[1] - a[0], .032, c[1] - c[0]), 'top', .0012 if a[0] > c0 else .003, 0)
    with k.at(T(sx, 0, sz)): bowl(k, ((hw, hd, .045, .8785), (hw - .006, hd - .006, .045, .870), (hw - .014, hd - .014, .050, .760), (hw - .040, hd - .040, .050, .722), (.040, .036, .030, .716)), 'top'); k.lathe([(.0, .7195), (.012, .7195), (.020, .7205), (.030, .7220), (.033, .7200), (.034, .716)], 'chrome', 20); [k.rod((.013 * np.cos(a), .7201, .013 * np.sin(a)), (.013 * np.cos(a), .7215, .013 * np.sin(a)), .0036, 'gap', 8) for a in np.arange(6) / 6 * tau]
    k.box(((c0 + c1) / 2, .915, f + .006), (c1 - c0, .075, .012), 'top', .003, 0)
    with k.at(T(sx, .878, f + .065)): k.lathe([(.0, .040), (.014, .040), (.018, .030), (.020, .010), (.026, .006), (.027, .0)], 'chrome', 20, 40); k.tube(curve([V(0, .035, 0), V(0, .16, 0), V(0, .225, .025), V(0, .240, .085), V(0, .215, .140), V(0, .185, .150)], 4), .0085, 'chrome', 12); k.tube(curve([V(.018, .022, 0), V(.045, .030, .004), V(.120, .044, .030)], 4), [.0065, .0060, .0055, .0055, .0055, .0055, .0055, .0060, .0075], 'chrome', 10, flat=.6)
    cabinet(k, c0, -.52, 1.50, 2.12, f + .002, .30, 3); k.box(((c0 - .52) / 2, 1.488, f + .17), (-.52 - c0 - .03, .012, .10), 'white', .002, 0)
    # ---- a board with holes in it, and what hangs on its hooks
    x0, x1, y0, y1 = c0 + .02, -.54, .985, 1.440; 
    with k.fine(1.9): k.box(((x0 + x1) / 2, (y0 + y1) / 2, f + .012), (x1 - x0, y1 - y0, .006), 'peg', .001, 0)
    for x, y, kind in ((-1.36, 1.39, 0), (-1.26, 1.39, 1), (-1.17, 1.39, 2), (-.93, 1.39, 1), (-.84, 1.39, 0), (-.74, 1.39, 3), (-.63, 1.39, 2)):
        k.tube(curve([V(x, y, f + .012), V(x, y - .002, f + .034), V(x, y + .008, f + .044)], 3), .0018, 'chrome', 7); z = f + .032
        if kind == 0:                                                                                                       # scissors
            [k.trim([(x + s * .013 + .010 * np.cos(a), y - .016 + .014 * np.sin(a)) for a in np.arange(14) / 14 * tau], [(0, z - .0015), (0, z + .0015), (-.003, z + .0015), (-.003, z - .0015)], 'chrome', True) for s in (-1, 1)]; [k.box((x - s * .003, y - .090, z + s * .001), (.0075, .125, .0018), 'chrome', .0006, 1, m=R('z', s * .10)) for s in (-1, 1)]
        elif kind == 1: [k.tube(curve([V(x, y - .004, z), V(x + s * .006, y - .05, z), V(x + s * .0012, y - .125, z)], 4), .0022, 'chrome', 7, flat=.6) for s in (-1, 1)]
        elif kind == 2: k.rod((x, y - .002, z), (x, y - .10, z), .0034, 'chrome', 10); k.trim([(x + .012 * np.cos(a), y - .112 + .012 * np.sin(a)) for a in np.arange(18) / 18 * tau], [(0, z - .001), (0, z + .001), (-.0022, z + .001), (-.0022, z - .001)], 'chrome', True)      # a ring at the end, for taking little round pieces out
        else: k.rod((x, y - .004, z), (x, y - .135, z), .0045, 'gap', 10); k.rod((x, y - .135, z), (x, y - .150, z), .0030, 'chrome', 10)
    # ---- bits and pieces on the counter
    Y = .878
    with k.at(T(-.36, Y, f + .15)): k.box((0, .055, 0), (.235, .110, .115), 'glovebox', .002, 0); k.prism([(.055 * np.cos(a), .055 + .026 * np.sin(a)) for a in np.arange(24) / 24 * tau], .001, 'gap', 0); k.parts[-1]['v'] = k.parts[-1]['v'] + V(0, 0, .0580); k.tube(curve([V(-.010, .055, .050), V(.004, .060, .068), V(.030, .048, .078), V(.040, .030, .074)], 4), [.012, .014, .014, .012, .011, .010, .009, .008, .007, .006, .005, .004, .003], 'latex', 9, flat=.45)
    for x, h, q, m in ((-.62, .13, .040, 'wool'), (-.72, .16, .036, 'sticks')):
        with k.at(T(x, Y, f + .13)): k.lathe([(.0, h + .030), (.010, h + .030), (.013, h + .022), (.008, h + .012), (q * .9, h + .008), (q + .002, h + .004), (q + .002, h - .004), (q, h - .006), (q, .004), (q - .003, 0), (.0, .0)], 'jar', 28, 40)
    with k.at(T(-1.36, Y, f + .11)): k.lathe([(.0, .128), (.026, .128), (.031, .120), (.032, .006), (.030, .0), (.0, .0)], 'soap', 24, 40); k.rod((0, .126, 0), (0, .158, 0), .0065, 'white', 10); k.tube(curve([V(0, .158, 0), V(0, .165, .012), V(0, .158, .040)], 3), .0058, 'white', 9)
    with k.at(T(.235, Y, f + .20) @ R('y', .5)): k.box((0, .0025, 0), (.062, .003, .100), 'foil', .0008, 2); [k.lathe([(.0, .0125), (.0040, .0118), (.0068, .0080), (.0074, .0040)], 'blister' if (i * 7 + j) % 3 else 'torn', 12, 60) or k.parts[-1].__setitem__('v', k.parts[-1]['v'] + (put(k._m, V(-.015 + .030 * j, 0, -.038 + .019 * i)) - put(k._m, V(0, 0, 0)))) for i in range(5) for j in range(2)]
    with k.at(T(.06, Y, f + .33) @ R('y', 2.4)): mug(k, 'mug'); k.lathe([(.0, .062), (.0350, .062)], 'tea', 20)
    # ---- the telephone on the wall, and the switch by the door
    with k.at(T(.405, 1.500, f)):
        slab(k, .092, .225, .012, ((0, 0), (0, .020), (.004, .030), (.010, .034)), 'phone', 4); [k.box((-.022 + .022 * i, -.018 - .019 * j, .0355), (.0155, .0125, .005), 'key', .0016) for i in range(3) for j in range(4)]; k.box((0, .012, .0350), (.066, .016, .001), 'card', 0); [k.box((x, .083, .044), (.040, .012, .024), 'phone', .003, 0) for x in (0,)]; k.box((0, -.100, .044), (.040, .010, .020), 'phone', .003, 0)
        k.tube(curled((-.030, -.112, .018), (-.034, -.112 - .33, .024), 17, .0062, 0, 8), .0014, 'phone', 5); k.tube(curled((-.034, -.442, .024), (.012, -.105, .060), 17, .0062, .02, 8), .0014, 'phone', 5)
    with k.node('handset'), k.at(T(.405, 1.545, f + .058)):
        k.loft([[V(x, y, z + zz) for x, y in rrect(w, h, .008, 4)] for z, w, h, zz in ((0, .001, .001, 0),)], 'phone') if False else None
        k.tube(curve([V(0, -.108, .000), V(0, -.090, .014), V(0, -.050, .024), V(0, 0, .027), V(0, .050, .024), V(0, .090, .014), V(0, .108, .000)], 4), [.018, .0195, .020, .0200, .0190, .0175, .0165, .0160, .0155, .0152, .0150, .0150, .0150, .0150, .0150, .0152, .0155, .0160, .0165, .0175, .0190, .0200, .020, .0195, .018], 'phone', 14, up=(0, 0, 1), flat=1.25)
        for y in (-.090, .090): turned_at = T(0, y, -.002) @ R('x', -np.pi / 2 + np.pi); k.at(turned_at); k.lathe([(.0, .0), (.0, .0)], 'phone', 8) if False else None
        for y in (-.090, .090): k.rod((0, y, .012), (0, y, -.012), .0215, 'phone', 22, .003); [k.rod((q * np.cos(a), y + q * np.sin(a), -.0112), (q * np.cos(a), y + q * np.sin(a), -.0128), .0014, 'gap', 6) for q, n in ((0, 1), (.0065, 6), (.0125, 11)) for a in np.arange(n) / n * tau]
    with k.at(T(.405, 1.145, f)): slab(k, .078, .078, .006, ((0, 0), (0, .006), (.002, .009)), 'white', 3); k.box((0, 0, .010), (.026, .046, .008), 'white', .002, 1, m=R('x', .16))
    # ---- on the right wall: cork with papers pinned to it, and a steel cabinet with everybody's cards
    with k.at(T(r, 1.62, -1.00) @ R('y', -np.pi / 2)):
        w_, h_ = .88, .56; k.box((0, 0, .008), (w_ - .03, h_ - .03, .010), 'cork', .001, 0); k.trim([(-w_ / 2, -h_ / 2), (-w_ / 2, h_ / 2), (w_ / 2, h_ / 2), (w_ / 2, -h_ / 2)], [(0, 0), (0, .018), (-.004, .022), (-.018, .022), (-.022, .016), (-.022, 0)], 'wood', True)
        for n, x, y, a in (('n1', -.30, .02, .03), ('n2', -.10, .07, -.05), ('n4', .09, .16, .04), ('n5', .10, -.06, -.06), ('n6', .25, -.04, .05), ('n3', -.10, -.13, .10)):
            pw, ph = NOTES[n][:2]
            with k.at(T(x, y, .0145) @ R('z', a)), k.fine(1.5): k.grid([[V(u * pw / 2, v * ph / 2, .0004 + .010 * max(-v, 0) ** 3 * (1 + .5 * u) + .004 * max(abs(u) - .6, 0)) for u in np.linspace(-1, 1, 6)] for v in np.linspace(1, -1, 8)], n, 60, flip=False); k.rod((0, ph / 2 - .010, 0), (0, ph / 2 - .010, .0085), .0045, ('pinr', 'pinb')[len(n + str(x)) % 2], 10, .001)
        pr = np.random.RandomState(8); [k.rod((x, y, .0128), (x, y, .0133), .0011, 'gap', 6) for x, y in zip(pr.uniform(-.40, .40, 70), pr.uniform(-.24, .24, 70))]
    with k.at(T(r - .235, 0, -1.02) @ R('y', -np.pi / 2)):
        k.box((0, .665, 0), (.46, 1.31, .46), 'files', .006, 1)
        for i in range(4):
            y = .035 + .160 + .322 * i
            with k.at(T(0, y, .230)): k.box((0, 0, .006), (.425, .302, .014), 'files', .004, 0); k.box((0, .085, .0145), (.085, .036, .003), 'chrome', .001, 0); k.box((0, .085, .0165), (.072, .025, .001), 'card', 0, 0); k.trim([(-.055, .030), (-.050, .045), (.050, .045), (.055, .030)], [(0, .013), (0, .030), (-.012, .034), (-.014, .013)], 'chrome', False)
        k.box((.05, 1.325, -.05), (.24, .012, .32), 'cardb', .002, 2, m=R('y', .12)); k.box((.04, 1.337, -.04), (.23, .010, .31), 'cardb', .002, 2, m=R('y', -.08)); k.box((-.02, 1.350, -.06), (.24, .014, .32), 'cardb', .002, 2, m=R('y', .22))
    # ---- the window: a sill, a frame, and the blind in front of it
    with k.at(T(l, 0, 0) @ R('y', np.pi / 2)):
        z0, z1, y0, y1 = WINDOW; a0, a1 = -z1, -z0; ym = (y0 + y1) / 2; am = (a0 + a1) / 2
        for s, y in ((1, y0), (-1, y1)): k.box((am, y - s * .010, -.075), (a1 - a0, .020, .150), 'paint', .002, 0)
        for s, x in ((1, a0), (-1, a1)): k.box((x - s * .010, ym, -.075), (.020, y1 - y0, .150), 'paint', .002, 1)
        k.trim([(a0, y0), (a0, y1), (a1, y1), (a1, y0)], [(0, 0), (0, .012), (.045, .014), (.055, .008), (.055, 0)][::-1], 'paint', True); k.box((am, y0 - .012, .030), (a1 - a0 + .14, .024, .080), 'paint', .005, 0)
        for x in (a0 + .022, am, a1 - .022): k.box((x, ym, -.120), (.044, y1 - y0, .040), 'frame', .004, 1)
        for y in (y0 + .022, y1 - .022, y0 + .66): k.box((am, y, -.120), (a1 - a0, .044, .038), 'frame', .004, 0)
    with k.node('blind'), k.at(T(l, 0, 0) @ R('y', np.pi / 2)):
        z0, z1, y0, y1 = WINDOW; a0, a1 = -z1 + .010, -z0 - .010; am = (a0 + a1) / 2; k.box((am, y1 - .020, -.045), (a1 - a0, .034, .040), 'slat', .003, 0); n = 37
        for i in range(n):
            y = y1 - .052 - i * .0235; droop = .0022 * np.sin(i * 1.9) + (.030 if i == 22 else .012 if i == 21 else 0); tl = .62 + .05 * np.sin(i * 2.3)
            G = [[V(a0 + (a1 - a0) * u, y - droop * np.exp(-((u - .28) / .10) ** 2) + s * .0125 * np.sin(tl) + .0022 * (1 - s * s), -.045 + s * .0125 * np.cos(tl)) for s in (-1, -.4, .4, 1)] for u in np.linspace(0, 1, 9)]; k.grid(G, 'slat', 60); k.grid(np.array(G) - V(0, .0004, 0), 'slat', 60, flip=True)
        k.box((am, y1 - .052 - n * .0235, -.045), (a1 - a0, .012, .026), 'slat', .003, 0)
        for x in (a0 + .12, am, a1 - .12): k.rod((x, y1 - .03, -.031), (x, y1 - .052 - n * .0235, -.031), .0009, 'cord', 5); k.rod((x, y1 - .03, -.059), (x, y1 - .052 - n * .0235, -.059), .0009, 'cord', 5)
        k.rod((a1 - .05, y1 - .03, -.020), (a1 - .052, y1 - .62, -.018), .0030, 'clear', 8)
    with k.at(T(l + .070, 0, -1.02)):
        for i in range(15): k.loft([[V(c * .050, y, s * .019 + (i - 7) * .048) for c, s in [(np.cos(a), np.sin(a)) for a in np.arange(12) / 12 * tau]] for y in (.16, .175, .70, .715)], 'radiator', (True, True), 60)
        for y in (.21, .66): k.rod((0, y, -.36), (0, y, .36), .016, 'radiator', 12)
        k.rod((0, .02, .40), (0, .21, .40), .0085, 'radiator', 10); k.rod((0, .21, .34), (0, .21, .41), .010, 'radiator', 10); knob(k, .018, .03, 'white', .016) if False else None
    # ---- the lamp in the ceiling: a tin box full of light behind a grid of small squares
    x0, x1, z0, z1 = LAMP; H = TALL
    for a, b_ in (((x0, z0), (x1, z0)), ((x1, z0), (x1, z1)), ((x1, z1), (x0, z1)), ((x0, z1), (x0, z0))):
        a, b_ = V(a[0], 0, a[1]), V(b_[0], 0, b_[1]); d_ = b_ - a; m_ = (a + b_) / 2; L = np.linalg.norm(d_); ax = 0 if abs(d_[0]) > .1 else 2; sz = V(.030, .010, .030); sz[ax] = L + .03; k.box((m_[0], H - .002, m_[2]), sz, 'white', .003, ax)
    with k.node('louvre'):
        for i in range(1, 12): k.box((x0 + (x1 - x0) * i / 12, H + .012, (z0 + z1) / 2), (.0016, .030, z1 - z0), 'grid', .0002, 2)
        for i in range(1, 24): k.box(((x0 + x1) / 2, H + .012, z0 + (z1 - z0) * i / 24), (x1 - x0, .030, .0016), 'grid', .0002, 0)
    # ---- the chair for whoever came with you: pressed steel, full of holes. Nobody did
    with k.node('chair'), k.at(T(5, 0, 0)):
        S_ = [[V(x * (.205 + .012 * np.sin(v * 3)), .455 + .012 * np.sin(v * np.pi) * -1 + .022 * abs(x) ** 3 + (.012 * step(.85, 1., v) if False else -.022 * step(.86, 1., v)), .20 - .42 * v if False else -.20 + .42 * v) for x in np.linspace(-1, 1, 9)] for v in np.linspace(0, 1, 10)]; k.grid(np.array(S_) - V(0, .0022, 0), 'pressed', 60, flip=True)
        with k.fine(2.6): k.grid(S_, 'press', 60)
        B_ = [[V(x * .205, .56 + .27 * v, -.215 - .045 * v - .030 * (1 - x * x)) for x in np.linspace(-1, 1, 9)] for v in np.linspace(0, 1, 7)]; k.grid(np.array(B_) - V(0, 0, .0022), 'pressed', 60)
        with k.fine(2.6): k.grid(B_, 'pressb', 60, flip=True)
        for s in (-1, 1):
            k.tube(curve([V(s * .215, .012, .205), V(s * .205, .30, .195), V(s * .198, .440, .185), V(s * .198, .452, .12), V(s * .198, .450, -.10), V(s * .204, .470, -.195), V(s * .207, .60, -.222), V(s * .207, .80, -.258), V(s * .19, .845, -.268)], 5), .0105, 'chrome', 11); k.tube(curve([V(s * .198, .444, -.06), V(s * .206, .25, -.16), V(s * .215, .012, -.255)], 5), .0105, 'chrome', 11)
            for z in (.205, -.255):
                with k.at(T(s * .215, 0, z)): k.lathe([(.0, .020), (.013, .018), (.014, .002), (.0, .0)], 'rubber', 12, 40)
        k.tube([V(-.19, .845, -.268), V(0, .848, -.288), V(.19, .845, -.268)], .0105, 'chrome', 11); k.rod((-.205, .25, -.16), (.205, .25, -.16), .006, 'chrome', 10)
    with k.node('swivel'), k.at(T(7, 0, 0)):
        for i in range(5): a = tau * (i + .25) / 5; k.tube(curve([V(0, .115, 0), V(.12 * np.cos(a), .098, .12 * np.sin(a)), V(.27 * np.cos(a), .066, .27 * np.sin(a))], 4), .0145, 'plastic', 9, flat=.7); k.rod((.27 * np.cos(a) - .014 * np.sin(a), .028, .27 * np.sin(a) + .014 * np.cos(a)), (.27 * np.cos(a) + .014 * np.sin(a), .028, .27 * np.sin(a) - .014 * np.cos(a)), .028, 'plastic', 16, .004)
        k.rod((0, .10, 0), (0, .40, 0), .024, 'plastic', 14); k.loft([[V(x, y, z) for x, z in rrect(w, w * .96, .10, 6)] for y, w in ((.400, .30), (.408, .43), (.430, .460), (.452, .455), (.466, .42), (.470, .30))][::-1], 'fabric', (True, True), 60)
        k.box((0, .56, .235), (.05, .30, .012), 'plastic', .003, 1); k.loft([[V(x, y + .80, .235 - .030 * (1 - (x / .22) ** 2) * 0 + z + .06 * (x / .22) ** 2 * -1) for x, y in rrect(w, w * .80, .09, 6)] for z, w in ((-.036, .30), (-.030, .39), (-.010, .41), (.006, .40), (.012, .32))], 'fabric', (True, True), 60)
    shade_ = washed(gloss((.63, .565, .50), .28), (.60, .53, .46), .55); img = {n: image(leaf(*q), .8, .35) for n, q in NOTES.items()}
    k.bake('skin_room', 2048, dict(paint=shade_, worn=wood((.24, .17, .11), wear=1.), door=greasy(washed(gloss((.40, .47, .45), .22), (.38, .45, .43), .6), lambda w: .9 * np.exp(-(((w[:, 0] - DOOR[0] - .06) / .07) ** 2 + ((w[:, 1] - 1.05) / .22) ** 2 + ((w[:, 2] - f) / .1) ** 2))), kick=steel(scale=.8), cove=rubber((.075, .055, .050), .5), white=flat((.72, .71, .66), .45, 0, .5), chrome=plated(.30), gap=flat((.012, .010, .009), .9, 0, .2),
        cab=enamel((.60, .565, .50), .20), top=steel(scale=.5), peg=dotted(flat((.42, .37, .30), .7, 0, .5), .0254, .0031, 1, 2, False), glovebox=flat((.30, .43, .52), .7, 0, .4), latex=flat((.42, .50, .60), .5, 0, .3), jar=flat((.58, .60, .57), .10, 0, .4), soap=flat((.60, .30, .33), .22, 0, .4), foil=dotted(flat((.52, .53, .53), .30, .8, .3), .019, .0062, 1, 2, False, (.30, .31, .31), .0004), blister=flat((.62, .58, .50), .16, 0, .2), torn=flat((.050, .045, .042), .6, .2, .2), mug=china((.46, .20, .17), .4), tea=flat((.105, .050, .020), .06, 0, .1),
        phone=flat((.56, .53, .45), .34, 0, .8), key=flat((.66, .64, .57), .4, 0, .8), card=flat((.70, .68, .60), .8, 0, .4), cork=skinned((.42, .27, .155)), wood=wood((.25, .145, .075), (.10, .052, .028)), pinr=flat((.46, .040, .030), .25, 0, .2), pinb=flat((.050, .12, .32), .25, 0, .2), files=enamel((.34, .37, .345), .30), cardb=flat((.50, .37, .23), .85, 0, .6), frame=paint((.62, .60, .53), .35, rust=.4), slat=flat((.62, .59, .51), .42, 0, .9), cord=flat((.5, .47, .40), .9), clear=flat((.40, .41, .39), .12), radiator=paint((.60, .57, .50), .35, rust=.7), grid=flat((.80, .80, .77), .45, 0, .2),
        press=dotted(enamel((.33, .40, .385), .16), .0190, .0056, 1, 2), pressb=dotted(enamel((.33, .40, .385), .16), .0190, .0056, 0, 2), pressed=enamel((.30, .37, .355), .10), rubber=rubber(), plastic=rubber((.028, .028, .030), .35), fabric=cloth((.13, .075, .070), 1500.), **img), 40, .012, .35, eyes=SEAT, away=.35, keep=('glass', 'chair', 'swivel', 'blind', 'louvre'), walls=shell(), loose=('door', 'chair', 'swivel', 'handset'))

# ---------------------------------------------------------------- the table between you, the towel, and the lamp with the glass in it
POST = V(.455, TOP, -.700); ARM = (.36, .34)
def table():
    """mesh: the table. towel: origin in the middle of where it lies on the table. arm_a, arm_b: from the joint they turn about along +z. head: the origin is the middle of the glass, +z comes towards you, +y goes away from you, to the arm.
    glow: the ring of light under it."""
    k = Kit(); k.pivot = {'towel': V(0, TOP, -.335), 'arm_a': V(3, 0, 0), 'arm_b': V(4, 0, 0), 'head': V(5, 0, 0), 'glow': V(5, 0, 0)}
    P = lambda q, y: [V(x, y, -.470 + z) for x, z in rrect(1.12 - 2 * q, .62 - 2 * q, .045, 6)]
    with k.fine(1.5): k.loft([P(.006, TOP - .030), P(.001, TOP - .029), P(.0, TOP - .024), P(.0, TOP - .006), P(.0015, TOP - .0012), P(.0050, TOP)], 'lam', (True, True), 40)
    with k.at(T(0, TOP - .015, 0)): k.loft([[V(x, y, -.470 + z) for x, z in rrect(1.12 + 2 * q, .62 + 2 * q, .045 + q, 6)] for q, y in ((-.002, -.0095), (.0012, -.0090), (.0018, .0), (.0012, .0090), (-.002, .0095))], 'chrome', (False, False), 40)
    for s in (-1, 1):
        for z in (-.225, -.715): k.rod((s * .490, .012, z), (s * .490, TOP - .030, z), .0145, 'chrome', 16); k.lathe([(.0, .020), (.017, .018), (.018, .003), (.0, .0)], 'rubber', 14, 40); k.parts[-1]['v'] = k.parts[-1]['v'] + V(s * .490, 0, z)
        k.rod((s * .490, .13, -.225), (s * .490, .13, -.715), .0095, 'chrome', 12)
    k.rod((-.490, .13, -.715), (.490, .13, -.715), .0095, 'chrome', 12); k.box((0, TOP - .066, -.470), (.96, .070, .46), 'under', .004, 0)
    # ---- the clamp and the post
    with k.at(T(POST[0], TOP, POST[2])):
        k.box((0, .010, -.010), (.050, .020, .060), 'cast', .005, 2); k.box((0, -.026, -.092), (.050, .092, .014), 'cast', .004, 1); k.box((0, -.066, -.056), (.044, .012, .074), 'cast', .003, 2); k.rod((0, -.095, -.036), (0, -.034, -.036), .0055, 'chrome', 12); k.rod((-.026, -.092, -.036), (.026, -.092, -.036), .0032, 'chrome', 8)
        k.rod((0, .018, 0), (0, .092, 0), .0125, 'chrome', 16); k.lathe([(.0165, .034), (.0165, .020)], 'cast', 18); k.rod((-.020, .100, 0), (.020, .100, 0), .0145, 'cast', 18, .002); k.rod((.020, .100, 0), (.034, .100, 0), .0100, 'gap', 14, .002)
        k.tube(curve([V(-.012, .100, -.014), V(-.022, .070, -.026), V(-.024, .030, -.036), V(-.020, .005, -.048), V(-.016, -.040, -.104), V(-.012, -.30, -.104), V(.0, -.72, -.10)], 5), .0032, 'cable', 7)
    for n, L in (('arm_a', ARM[0]), ('arm_b', ARM[1])):
        with k.node(n), k.at(T(3 if n == 'arm_a' else 4, 0, 0)):
            for s in (-1, 1): k.rod((s * .0085, .0095, .012), (s * .0085, .0095, L - .012), .0046, 'enam', 12); k.rod((s * .0085, -.0095, .012), (s * .0085, -.0095, L - .012), .0046, 'enam', 12)
            for z in (.0, L): k.box((0, 0, z + (.010 if z == 0 else -.010)), (.030, .034, .034), 'cast', .005, 0); k.rod((-.021, 0, z), (.021, 0, z), .0105, 'cast', 16, .002); k.bolt((.021, 0, z), (1, 0, 0), .0060, 'chrome')
            for s in (-1, 1): k.tube(np.stack([s * .0195 + .0042 * np.cos(np.linspace(0, 18 * tau, 18 * 8 + 1)), .006 + .0042 * np.sin(np.linspace(0, 18 * tau, 18 * 8 + 1)), np.linspace(.030, .150, 18 * 8 + 1)], -1), .0009, 'chrome', 5); k.rod((s * .0195, .006, .150), (s * .0195, .000, L * .62), .0009, 'chrome', 5); k.bolt((s * .0150, .000, L * .62), (s, 0, 0), .0034, 'chrome')
            k.tube(curve([V(0, .014, .012), V(0, .019, L * .3), V(0, .017, L * .6), V(0, .014, L - .012)], 5), .0030, 'cable', 7)
    with k.node('head'), k.at(T(5, 0, 0)), k.fine(1.7):
        turned(k, [(.0752, -.012), (.0752, .008), (.0772, .0115), (.0810, .0130), (.0920, .0110), (.0985, .0050), (.1000, -.004), (.0995, -.016), (.0975, -.0215), (.0955, -.0225)], 'enam', 64, 40); turned(k, [(.0800, -.0225), (.0772, -.0215), (.0752, -.012)], 'enam', 64, 40); turned(k, [(.0750, .0030), (.0730, .0022), (.0726, .0), (.0730, -.0022), (.0750, -.0030)], 'chrome', 64, 60)
        k.box((0, .108, -.004), (.034, .024, .020), 'enam', .005, 0); k.rod((-.020, .122, -.004), (.020, .122, -.004), .0100, 'cast', 16, .002); k.rod((.020, .122, -.004), (.032, .122, -.004), .0082, 'gap', 14, .002); k.box((.052, .078, .0095), (.018, .011, .006), 'gap', .0015, 0, m=R('z', -.58))
        [k.bolt((.0890 * np.cos(a), .0890 * np.sin(a), .0116), (0, 0, 1), .0026, 'chrome') for a in np.arange(3) / 3 * tau + .5]; k.tube(curve([V(-.030, -.0945, -.004), V(-.030, -.112, .000), V(-.020, -.122, .002), V(.020, -.122, .002), V(.030, -.112, .000), V(.030, -.0945, -.004)], 5), .0042, 'chrome', 10)
    with k.node('glow'), k.at(T(5, 0, 0)): k.grid([[V(q * np.cos(a), q * np.sin(a), z) for q, z in ((.0958, -.0222), (.0940, -.0262), (.0880, -.0285), (.0820, -.0262), (.0800, -.0222))] for a in np.arange(65) / 64 * tau], 'white', 60)
    with k.node('towel'), k.at(T(0, TOP, -.335)), k.fine(1.5):
        hx, hz, th = .200, .155, .0100; rp = lambda x, z: .0012 * np.sin(x * 38 + z * 21) + .0009 * np.sin(z * 55 - x * 12) + .0006 * np.sin(x * 90)
        U, W = np.linspace(-1, 1, 41), np.linspace(-1, 1, 33); e = lambda u, w: th * (1 - max(abs(u) ** 26, abs(w) ** 26) * .75); k.grid([[V(hx * u + .003 * np.sin(w * 5), e(u, w) + rp(hx * u, hz * w) * (1 - max(abs(u), abs(w)) ** 6), hz * w + .002 * np.sin(u * 6)) for u in U] for w in W], 'towel', 60)
        for y0, y1, q in ((.0001, .0030, .0012), (.0034, .0062, .0003)):
            for a, b, c in ((V(-hx, 0, hz), V(hx, 0, hz), V(0, 0, 1)), (V(hx, 0, -hz), V(-hx, 0, -hz), V(0, 0, -1)), (V(hx, 0, hz), V(hx, 0, -hz), V(1, 0, 0)), (V(-hx, 0, -hz), V(-hx, 0, hz), V(-1, 0, 0))): k.tube([a + (b - a) * t_ + c * (q - .0015) + V(0, (y0 + y1) / 2, 0) for t_ in np.linspace(0, 1, 14)], (y1 - y0) / 2 + .0006, 'towel', 8, up=(0, 1, 0))
    k.bake('skin_table', 2048, dict(lam=flat((.50, .435, .36), .34, 0, .5, .15), under=flat((.30, .27, .235), .7), chrome=plated(.30), rubber=rubber(), cast=enamel((.36, .37, .36), .5), cable=rubber((.05, .05, .052)), enam=enamel((.66, .65, .59), .28), gap=flat((.020, .020, .020), .5, 0, .2), white=flat((.8, .8, .8), .5, 0, .1), towel=terry()), 40, .008, eyes=[(x, y, z) for x in (-.3, 0, .3) for y in (1.0, 1.3) for z in (-.3, 0, .2)], away=.3, loose=('arm_a', 'arm_b', 'head', 'glow'), keep=('glow',))
def terry():
    """A towel that has been boiled often, with a blue line along two of its sides."""
    def c(g): p = g.w; C = np.tile(V(.60, .625, .60), (len(p), 1)) * (.76 + .30 * fbm(p * 26, 3) + .20 * noise(p * 1300))[:, None]; z = np.abs(p[:, 2] + .335); C = mix(C, V(.13, .22, .36), step(.0050, .0036, np.abs(z - .128)) * .8 + step(.0016, .0008, np.abs(z - .118)) * .7); C, r = _grime(g, C, .96, .35); return C, r, np.zeros(len(p))
    return c, lambda g: .0011 * noise(g.w * 1300) + .0006 * noise(g.w * 520)

# ---------------------------------------------------------------- what is on it
def heights():
    """How high the back of the open right hand is, from tools/build_holes.py."""
    import json; from PIL import Image; from scipy.ndimage import map_coordinates
    J = json.load(open(os.path.join(OUT, '../episodes/hole_in_one/holes.json'))); a = np.asarray(Image.open(os.path.join(OUT, 'holes.png')))[..., 2] / 255. * (J['high'][1] - J['high'][0]) + J['high'][0]; a = gaussian_filter(a, 4); x0, z0, wx, wz = J['map']; h, w = a.shape
    return J, lambda x, z: map_coordinates(a, [[(np.asarray(z) - z0) / wz * h - .5], [(np.asarray(x) - x0) / wx * w - .5]], order=1, mode='nearest').ravel()
def maggot(k, L, R0, mat, bend=0., n=26, m=14):
    """Fat in the middle, thin where it eats: along +z from the origin."""
    rr = []
    for i in range(n): t = i / (n - 1); q = R0 * (np.sin(np.pi * min(t * .86 + .14, 1)) ** .55 * (.62 + .38 * step(0, .35, t))) * (1 + .075 * np.cos(t * 9.0 * tau)) if i < n - 1 else 1e-5; rr.append([V(q * np.cos(a) + bend * (t - .5) ** 2 * L * L, q * np.sin(a) * .94, t * L) for a in np.arange(m) / m * tau])
    k.loft(rr, mat, (True, False), 70)
def grub_stuff(dry=0.):
    def c(g):
        q = g.q; f = q[:, 2] / g.half[:, 2]; a = np.arctan2(q[:, 1], q[:, 0]); row = f * 4.5 * tau; band = np.cos(row); C = mix(np.tile(V(.60, .43, .30), (len(q), 1)), V(.80, .71, .55), .5 + .5 * band); sp = step(.2, .8, np.sin(a * 17 + np.floor(row / tau) * 2.4)) * step(.2, .9, -band) * step(-.92, -.80, f); C = mix(C, V(.075, .032, .018), sp * .85); C = mix(C, V(.42, .20, .10), step(-.80, -.98, f)); C = mix(C, V(.05, .02, .012), step(-.95, -.995, f))
        C = mix(C, V(.23, .125, .060) * (.6 + .8 * fbm(_o(g) * 300, 3))[:, None], np.full(len(q), dry)); return C, np.full(len(q), .30 + .5 * dry), np.zeros(len(q))
    return c, lambda g: .00012 * fbm(_o(g) * 900, 2)
def fuzz(k, c, size, n, mat, r, seed):
    g = np.random.RandomState(seed); c = np.asarray(c, float)
    for i in range(n): a = g.normal(size=(5, 3)) * size * .45; a[:, 1] = np.abs(a[:, 1]) * .55; k.tube(curve(a + c, 4), r * g.uniform(.6, 1.2), mat, 4)
def tools():
    """sleeve, drawer: the matchbox, along x. bits_a, bits_b: what is in it, and what is really in it. pen, tw_l, tw_r, biro: the point at the origin, the rest behind it along +z. strip: the plaster, on the open right hand (its frame), UV2 not needed.
    grub, fluff: what comes out, and what really came out, along +z from the origin."""
    from PIL import Image, ImageDraw
    k = Kit(); k.pivot = {'sleeve': V(0, 0, 0), 'drawer': V(0, 0, 0), 'bits_a': V(0, 0, 0), 'bits_b': V(0, 0, 0), 'pen': V(1, 0, 0), 'cap': V(1, 0, 0), 'tw_l': V(2, 0, .118), 'tw_r': V(2, 0, .118), 'dish': V(3, 0, 0), 'roll': V(4, 0, 0), 'biro': V(5, 0, 0), 'strip': V(6, 0, 0), 'pad': V(6, 0, 0), 'grub': V(7, 0, 0), 'fluff': V(8, 0, 0), 'folder': V(9, 0, 0)}
    im = Image.new('RGB', (560, 360)); d = ImageDraw.Draw(im); d.rectangle((0, 0, 560, 360), fill=(150, 40, 28)); d.rectangle((16, 16, 544, 344), outline=(226, 196, 120), width=5); d.ellipse((205, 62, 355, 212), fill=(226, 196, 120)); d.ellipse((235, 50, 385, 200), fill=(150, 40, 28)); [d.ellipse((x - q, y - q, x + q, y + q), fill=(226, 196, 120)) for x, y, q in ((90, 90, 5), (130, 150, 4), (450, 110, 5), (420, 190, 4), (480, 170, 3), (80, 200, 3), (160, 70, 3))]
    d.text((280, 256), 'NIGHT LIGHT', fill=(236, 214, 150), font=letters(50), anchor='mm'); d.text((280, 306), 'SAFETY MATCHES', fill=(236, 214, 150), font=letters(27), anchor='mm')
    with k.node('sleeve'), k.fine(1.6):
        a, b, c_, t_ = .0280, .0180, .0072, .0005; O = [(-b, -c_), (b, -c_), (b, c_), (-b, c_)]; I = [(-b + t_, -c_ + t_), (b - t_, -c_ + t_), (b - t_, c_ - t_), (-b + t_, c_ - t_)]
        k.loft([[V(x, y, z) for z, y in O] for x in (-a, a)], 'matchcard', (False, False), 20); k.loft([[V(x, y, z) for z, y in I] for x in (-a, a)], 'greycard', (False, False), 20, flip=True)
        for x, s in ((-a, 1), (a, -1)): k.grid([[V(x, y, z) for z, y in q + q[:1]] for q in ((O, I) if s > 0 else (I, O))], 'greycard', 20)
        k.box((0, c_ + .00015, 0), (2 * a - .0004, .0003, 2 * b - .0004), 'label', 0, 0); k.parts[-1]['den'] *= 2.2
        for s in (-1, 1): k.box((0, 0, s * (b + .0002)), (2 * a - .002, 2 * c_ - .002, .0004), 'strike', 0, 0)
    with k.node('drawer'), k.fine(1.6):
        a, b, c_ = .0272, .0172, .0062; [k.box((0, 0, s * (b - .0005)), (2 * a, 2 * c_, .0010), 'greycard', .0002, 0) for s in (-1, 1)]; [k.box((s * (a - .0005), 0, 0), (.0010, 2 * c_, 2 * b - .002), 'greycard', .0002, 2) for s in (-1, 1)]; k.box((0, -c_ + .0005, 0), (2 * a - .002, .0010, 2 * b - .002), 'greycard', 0, 0)
        G = [[V(x, -.0006 + .0030 * np.sin(x * 260 + 1) * np.sin(z * 330 + 2) + .0014 * np.sin(x * 700 + z * 500) - .0052 * step(.0125, .0160, abs(z)) - .0052 * step(.0220, .0262, abs(x)), z) for x in np.linspace(-.0262, .0262, 24)] for z in np.linspace(-.0162, .0162, 16)]; k.grid(G, 'cotton', 80)
    with k.node('bits_a'), k.fine(4.):
        for x, z, y, a, L, b_ in ((-.013, .002, .0022, .5, .0078, 90), (.000, -.004, .0026, 2.2, .0070, -120), (.010, .005, .0022, 4.0, .0062, 100), (.015, -.007, .0024, 1.2, .0052, 150)):
            with k.at(T(x, y, z) @ R('y', a) @ T(0, 0, -L / 2)): maggot(k, L, L * .17, 'dried', b_, 20, 10)
    with k.node('bits_b'), k.fine(3.):
        g = np.random.RandomState(6)
        for x, z in ((-.013, .002), (.001, -.004), (.011, .005)): fuzz(k, (x, .0022, z), .0040, 7, 'lint', .00010, int(abs(x) * 1e4) + 3)
        for _ in range(26): x, z = g.uniform(-.021, .021), g.uniform(-.012, .012); k.box((x, .0022 + g.uniform(0, .0010), z), (g.uniform(.0006, .0026), .00015, g.uniform(.0005, .0019)), 'flake', 0, m=R('y', g.uniform(0, 3)) @ R('x', g.uniform(-.6, .6)))
    with k.node('pen'), k.at(T(1, 0, 0)), k.fine(1.5):
        turned(k, [(.0, .0), (.0010, .0002), (.0019, .0022), (.0021, .0060)][::-1], 'violet', 12, 60); turned(k, [(.0021, .0060), (.0032, .0070), (.0036, .0130), (.0050, .0170), (.0052, .0180), (.0052, .0290), (.0060, .0298)][::-1], 'white', 18, 40); turned(k, [(.0060, .0298), (.0060, .1240)][::-1], 'barrel', 20, 40); turned(k, [(.0060, .1240), (.0062, .1250), (.0062, .1340), (.0052, .1365), (.0, .1370)][::-1], 'violet', 18, 40)
    with k.node('cap'), k.at(T(1, 0, 0)), k.fine(1.5): turned(k, [(.0, -.0125), (.0040, -.0122), (.0056, -.0100), (.0064, .0290), (.0061, .0296)][::-1], 'violet', 20, 40); k.box((0, .0078, .004), (.0030, .0016, .030), 'violet', .0006, 2); k.box((0, .0068, -.009), (.0030, .0030, .004), 'violet', .0006, 2)
    for n, s in (('tw_l', -1), ('tw_r', 1)):                                                         # closed, tip against tip; each turns about its end
        with k.node(n), k.at(T(2, 0, 0)), k.fine(1.8):
            Z = (0, .0010, .006, .018, .040, .066, .092, .110, .118); X = (.0001, .0002, .0007, .0022, .0050, .0064, .0048, .0014, .0004); H = (.00035, .0007, .0013, .0026, .0046, .0052, .0050, .0044, .0040); D = (.0007, .0009, .0011, .0012, .0011, .0011, .0011, .0012, .0012)
            k.loft([[V(s * (x + (u * .5 + .5) * w_), h * v, z) for u, v in (((-1, -1), (1, -1), (1, 1), (-1, 1)) if s > 0 else ((-1, 1), (1, 1), (1, -1), (-1, -1)))] for z, x, h, w_ in zip(Z, X, H, D)], 'steel', (True, True), 35); [k.box((s * (.0050 + .0011 + .0004 + .0006 * i / 6), 0, .038 + .0030 * i), (.0006, .0080, .0012), 'steel', .0002, 1) for i in range(8)]
    with k.node('dish'), k.at(T(3, 0, 0)):                                                               # a kidney dish
        def bean(q, y): return [V((.092 - q) * np.cos(a), y, (.054 - q) * np.sin(a) + .022 * np.cos(a) ** 2 * (1 if True else 0) - .012 + .010 * np.exp(-((a - np.pi * .5) / .5) ** 2) * -1) for a in np.arange(40) / 40 * tau][::-1]
        k.loft([bean(.022, .0012), bean(.016, .0006), bean(.012, .0040), bean(.004, .030), bean(.0, .0335), bean(-.0030, .0340), bean(-.0036, .0330), bean(-.0008, .0318), bean(.003, .0290), bean(.011, .0035), bean(.0155, .0), bean(.022, .0)][::-1], 'steel', (True, True), 50)
    with k.node('roll'), k.at(T(4, 0, 0)): 
        a = np.linspace(0, 9 * tau, 9 * 26 + 1); q = .0050 + (.0260 - .0050) * a / a[-1] + .0003 * np.sin(a * 3.3); 
        k.loft([[V(x, y, z) for x, y, z in [(w, .0258 * np.cos(b_), .0258 * np.sin(b_)) for b_ in np.arange(32) / 32 * tau]] for w in (-.0250, .0250)], 'gauze', (False, False), 60)
        for s in (-1, 1): k.grid([[V(s * (.0250 + (.0007 if j % 2 else 0)), (.0030 + .0228 * j / 16) * np.cos(b_), (.0030 + .0228 * j / 16) * np.sin(b_)) for j in range(17)] for b_ in np.arange(33) / 32 * tau], 'gauze', 60, flip=s > 0)
        k.loft([[V(w, .0260 * np.cos(b_) + (.0004 if i else -.0004), .0260 * np.sin(b_)) for w in (-.025, .025)] for i, b_ in ((0, .2), (1, .2))] if False else [[V(-.025, .0262, -.004), V(.025, .0262, -.004), V(.025, .0266, -.004), V(-.025, .0266, -.004)], [V(-.025, .0250, .010), V(.025, .0250, .010), V(.025, .0256, .010), V(-.025, .0256, .010)]], 'gauze', (True, True), 40)
    with k.node('biro'), k.at(T(5, 0, 0)), k.fine(1.5): turned(k, [(.0, .0), (.0005, .0004), (.0009, .0040), (.0018, .0100)][::-1], 'brass', 10, 50); turned(k, [(.0018, .0100), (.0034, .0180), (.0041, .0300), (.0041, .1240)][::-1], 'black', 14, 40); turned(k, [(.0041, .1240), (.0044, .1250), (.0044, .1290), (.0024, .1310), (.0, .1312)][::-1], 'black', 14, 40); k.box((0, .0060, .110), (.0032, .0012, .036), 'chrome', .0004, 2)
    # ---- the plaster on the back of your hand
    J, H_ = heights(); cx, cz, L, w_ = .0036, -.0572, .036, .0098
    def on(u, v, up): x = cx + L * u * np.cos(.16) + w_ * v * np.sin(.16); z = cz - L * u * np.sin(.16) + w_ * v * np.cos(.16); return V(x, float(H_(x, z)[0]) + up, z)
    U = np.linspace(-1, 1, 33); end = lambda u: np.sqrt(np.clip(1 - np.clip((abs(u) - .80) / .20, 0, 1) ** 2, 0, 1)) * .96 + .04
    with k.node('strip'), k.at(T(6, 0, 0)), k.fine(3.):
        top = [[on(u, v * end(u), .00075 + .0012 * step(.36, .27, abs(u)) * step(1., .72, abs(v)) - .0006 * abs(v) ** 9) for v in np.linspace(-1, 1, 9)] for u in U]; k.grid(top, 'strip', 70, flip=True)
    with k.node('pad'), k.at(T(6, 0, 0)), k.fine(3.): k.grid([[on(u * .30, v * .70, .0002) for v in np.linspace(-1, 1, 7)] for u in np.linspace(-1, 1, 9)], 'padstuff', 70, flip=True)
    with k.node('grub'), k.at(T(7, 0, 0)), k.fine(6.): maggot(k, .0125, .0019, 'grub', 0., 40, 16)
    with k.node('fluff'), k.at(T(8, 0, 0)), k.fine(3.): fuzz(k, (0, .0002, .0030), .0034, 12, 'lint', .00009, 11); [k.box((x, y, z), (.0024, .00016, .0019), 'flake', 0, m=R('y', a) @ R('z', a * .7)) for x, y, z, a in ((.0006, .0008, .0012, .4), (-.0009, .0004, .0030, 1.9), (.0004, .0002, .0046, 2.6))]
    with k.node('folder'), k.at(T(9, 0, 0)): k.box((0, .0006, 0), (.225, .0011, .305), 'manila', .0003, 2); k.box((.0, .0017, -.002), (.220, .0010, .300), 'manila', .0003, 2, m=R('y', .012)); k.box((-.072, .0008, -.156), (.066, .0010, .016), 'manila', .0003, 0)
    k.bake('skin_tools', 2048, dict(label=image(im.rotate(90, expand=True), .55, .5), matchcard=flat((.36, .080, .055), .6, 0, .4), greycard=flat((.44, .42, .36), .9, 0, .4), strike=flat((.10, .060, .050), .95, 0, .5), cotton=flat((.80, .79, .73), .97, 0, .3, bump=.0008), dried=grub_stuff(.55), lint=flat((.30, .32, .40), .97, 0, .1), flake=flat((.62, .50, .38), .85, 0, .1), violet=flat((.150, .060, .300), .28, 0, .2), white=flat((.72, .71, .66), .4, 0, .4), barrel=flat((.70, .69, .64), .32, 0, .5), steel=steel((.60, .60, .58), .12), chrome=plated(.2), brass=brass(), black=flat((.022, .022, .026), .3, 0, .3), gauze=cloth((.78, .77, .70), 2600.), strip=dotted(flat((.66, .45, .325), .62, 0, .5), .0030, .00045, 1, 2, False, (.30, .19, .13), .0002), padstuff=bled(J), grub=grub_stuff(), manila=flat((.56, .43, .27), .85, 0, .5)), 40, .003, loose=(), eyes=None)
def bled(J):
    """The underside of the plaster: gauze, with a little of each of the five on it."""
    def c(g):
        p = g.w - V(6, 0, 0); C = np.tile(V(.74, .70, .60), (len(p), 1)) * (.8 + .3 * noise(p * 2600))[:, None]
        for x, z, rad, _ in J['at'][:5]: d = np.hypot(p[:, 0] - x, p[:, 2] - z) / rad; C = mix(C, V(.62, .42, .18), step(2.4, 1.2, d + .8 * (noise(p * 900) - .5)) * .7); C = mix(C, V(.26, .030, .018), step(1.25, .75, d + .7 * (noise(p * 1400) - .5)) * .92)
        return C, np.full(len(p), .8), np.zeros(len(p))
    return c, lambda g: .0002 * noise(g.w * 2600)

# ---------------------------------------------------------------- prints
def drawn_hand(W, H, scale, at_, turn=0.):
    """The back of the right hand as an engraver would do it: how high each spot is, and where it is a hand."""
    import build_holes as BH; P, I, _, _ = BH.mesh(); q = np.stack([P[:, 0] * scale + at_[0], P[:, 2] * scale + at_[1]], -1); Z = np.full((H, W), -9.)
    for t in I:
        a, b, c = q[t]; ar = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        if abs(ar) < 1e-9: continue
        x0, y0 = np.maximum(np.floor(np.minimum(np.minimum(a, b), c)).astype(int), 0); x1, y1 = np.minimum(np.ceil(np.maximum(np.maximum(a, b), c)).astype(int), (W - 1, H - 1))
        if x1 < x0 or y1 < y0: continue
        X, Y = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1)); u = ((b[0] - X) * (c[1] - Y) - (b[1] - Y) * (c[0] - X)) / ar; v = ((c[0] - X) * (a[1] - Y) - (c[1] - Y) * (a[0] - X)) / ar; w = 1 - u - v; m = (u >= -1e-6) & (v >= -1e-6) & (w >= -1e-6); y = u * P[t[0], 1] + v * P[t[1], 1] + w * P[t[2], 1]; s = Z[y0:y1 + 1, x0:x1 + 1]; s[m] = np.maximum(s[m], y[m])
    return Z
STRINGS = (('index', -.0225, -.0905, -.0290, -.172), ('middle', -.0010, -.0925, -.0030, -.180), ('ring', .0170, -.0880, .0205, -.170), ('little', .0330, -.0790, .0420, -.146))
def tendons(W, H):
    from PIL import Image, ImageDraw
    sc = H * 3.55; at_ = (W * .50, H * .865); Z = drawn_hand(W, H, sc, at_); on = Z > -1; h = gaussian_filter(np.where(on, Z, -.03), 1.5); gy, gx = np.gradient(h * sc); sh = clamp(.78 - .55 * gx - .45 * gy, .15, 1.25); y, x = np.mgrid[:H, :W]; hatch = .5 + .5 * np.sin((x + y * .6 + h * sc * 2.4) * 1.05); skin_ = np.array([.86, .60, .47]) * (.60 + .42 * sh)[..., None] * (1 - .16 * hatch * (sh < .95))[..., None]
    paper_ = np.array([.86, .82, .70]) * np.ones((H, W, 1)); a = np.where(on[..., None], skin_, paper_); e = on ^ (gaussian_filter(on.astype(float), 1.6) > .5) | (np.abs(gaussian_filter(on.astype(float), 1.4) - .5) < .28); a = np.where(e[..., None], np.array([.16, .09, .07]), a); im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)); d = ImageDraw.Draw(im); at = lambda X, Y: (X * sc + at_[0], Y * sc + at_[1])
    # opened over the strings: a window cut into the skin
    win = [at(X, Y) for X, Y in ((-.028, -.020), (-.034, -.055), (-.032, -.088), (-.014, -.100), (.006, -.102), (.026, -.098), (.041, -.082), (.040, -.050), (.030, -.018), (.004, -.012))]; w2 = [tuple(q) for q in curve([V(*q) for q in win + win[:1]], 8)]; d.polygon(w2, fill=(142, 52, 42)); d.line(w2 + w2[:1], fill=(60, 18, 14), width=5)
    for i, (n, x0, z0, x1, z1) in enumerate(STRINGS):
        path = curve([V(.002 + .0035 * (i - 1.5), .004), V(.002 + .0045 * (i - 1.5), -.018), V(x0 * .62, -.055), V(x0, z0), V((x0 + x1) / 2, (z0 + z1) / 2), V(x1, z1)], 8); q = [at(*p) for p in path]; d.line(q, fill=(70, 44, 36), width=15, joint='curve'); d.line(q, fill=(236, 230, 212), width=10, joint='curve'); d.line([(X - 2, Y) for X, Y in q], fill=(255, 252, 240), width=3)
    for i, (X, Y, u, v) in enumerate(((-.0030, -.140, .52, -.150), (.0370, -.110, .72, -.085), (.0100, -.060, .74, -.045), (-.0200, -.074, -.72, -.052))): p0, p1 = at(X, Y), (W * .5 + u * W * .56, at(0, v)[1]); d.line([p0, p1], fill=(50, 40, 34), width=2); d.ellipse((p1[0] - 17, p1[1] - 17, p1[0] + 17, p1[1] + 17), fill=(220, 210, 180), outline=(50, 40, 34), width=2); d.text(p1, str(i + 1), fill=(50, 40, 34), font=letters(22), anchor='mm')
    centred(d, W, [(46, 'THE HAND', 46), (92, 'and the strings that lift the fingers', 20), (H - 34, 'PLATE 9', 20)]); return im
def layers(W, H):
    from PIL import Image, ImageDraw
    y, x = np.mgrid[:H, :W].astype(float); u = x / W; p = lambda f, z=0.: fbm(np.stack([x / W * f, y / W * f, np.full(x.shape, z)], -1).reshape(-1, 3), 4).reshape(H, W); top = H * .20 + 10 * np.sin(u * 19) + 14 * (p(5) - .5); a = np.array([.86, .82, .70]) * np.ones((H, W, 1)); L = ((0, (.90, .70, .55)), (.030, (.80, .50, .40)), (.075, (.86, .56, .50)), (.330, (.92, .78, .42)), (.560, (.62, .22, .18)))
    for q, c in L: k_ = step(-2, 2, y - top - q * H - (16 * np.sin(u * 60 + q * 50) + 20 * (p(16, q * 40) - .5)) * (q > 0)); a = a * (1 - k_[..., None]) + np.array(c) * (.80 + .4 * p(60, 3 + q))[..., None] * k_[..., None]
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)); d = ImageDraw.Draw(im); g = np.random.RandomState(9)
    for i in range(9): X = W * (.09 + .105 * i + g.uniform(-.01, .01)); T_ = H * .20 + 10 * np.sin(X / W * 19); w = g.uniform(7, 12); deep = H * g.uniform(.16, .30); d.polygon([(X - w * 1.6, T_ - 4), (X + w * 1.6, T_ - 4), (X + w * .7, T_ + deep), (X - w * .7, T_ + deep)], fill=(84, 26, 20)); d.ellipse((X - w * 1.5, T_ + deep - 14, X + w * 1.5, T_ + deep + 22), fill=(84, 26, 20)); (d.line([(X, T_ + deep), (X + 3, T_ + 10), (X + g.uniform(8, 30), T_ - g.uniform(40, 76))], fill=(40, 26, 18), width=5) if i % 3 else d.ellipse((X - w, T_ + deep * .55, X + w, T_ + deep), fill=(224, 206, 160)))
    for q in range(70): X, Y = g.uniform(0, W), H * g.uniform(.57, .74); s = g.uniform(12, 24); d.ellipse((X - s, Y - s * .8, X + s, Y + s * .8), outline=(176, 120, 50), width=3)
    centred(d, W, [(46, 'THE SKIN', 46), (90, 'and what it lets in', 20), (H - 34, 'PLATE 4', 20)]); return im
def form(im, d):
    W, H = im.size; d.rectangle((0, 0, W, H), fill=(224, 219, 204)); centred(d, W, [(52, 'SKIN CLINIC', 40), (92, 'Dr. J. Pell', 24)]); d.line((40, 120, W - 40, 120), fill=(60, 50, 44), width=3); y = 160
    for t, v in (('Complaint', 'holes. back of the hand'), ('How many', '5 (says patient)'), ('Since', 'the spring'), ('Lives with', 'nobody'), ('Itching', 'all the time. worse at night'), ('Brings with them', 'matchbox')): d.text((44, y), t, fill=(70, 60, 54), font=letters(20)); d.line((230, y + 26, W - 44, y + 26), fill=(150, 142, 130), width=1); d.text((236, y - 8), v, fill=(26, 38, 92), font=_pen(34)); y += 56
    d.text((44, y + 10), 'What I see', fill=(70, 60, 54), font=letters(20)); [d.line((44, y + 60 + 44 * i, W - 44, y + 60 + 44 * i), fill=(150, 142, 130), width=1) for i in range(6)]
def _pen(n): from PIL import ImageFont; return ImageFont.truetype(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'art/covered_by_your_grace.ttf'), n)
def prints():
    from PIL import Image, ImageDraw
    fm = Image.new('RGB', (706, 992)); form(fm, ImageDraw.Draw(fm))
    for name, im in (('tendons', tendons(690, 930)), ('layers', layers(690, 930)), ('form', fm)):
        a = np.asarray(im, float) / 255; h, w = a.shape[:2]; y, x = np.mgrid[:h, :w]; q = np.stack([x / w * 3, y / h * 4, np.full(x.shape, len(name) * 3.)], -1).reshape(-1, 3); n = fbm(q, 5).reshape(h, w); e = np.minimum(np.minimum(x, w - x), np.minimum(y, h - y)) / 60.; a = a * (.80 + .30 * n)[..., None] * (1 - .28 * np.exp(-e))[..., None] * np.array([1., .975, .92]); Image.fromarray(np.round(np.clip(a, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, f'skin_{name}.png'), optimize=True)

# ---------------------------------------------------------------- light that does not reach the corners
SPAN = 10.
def faces(): w, d, a, g = ROOM[1] - ROOM[0], ROOM[3] - ROOM[2], .05, .10; b = a + w + g; return dict(front=(a, a, w, TALL), back=(a, a + TALL + g, w, TALL), floor=(a, a + 2 * TALL + 2 * g, w, d), ceiling=(b, a, w, d), left=(b, a + d + g, d, TALL), right=(b, a + d + TALL + 2 * g, d, TALL))
def shade():
    from PIL import Image; from embreex import rtcore_scene; from embreex.mesh_construction import TriangleMesh; f32 = lambda a: np.ascontiguousarray(a, np.float32)
    things = [load_tris('skin_room', skip=('chair', 'swivel', 'louvre')), load_tris('skin_table', only=('mesh',)), shell()]; sc = rtcore_scene.EmbreeScene(); TriangleMesh(sc, np.concatenate(things).astype(np.float32)); n = 1024; g = np.random.RandomState(4); x0, x1, z0, z1 = ROOM
    im = np.ones((n, n)); got = np.zeros((n, n), bool); u = (np.arange(n) + .5) / n * SPAN; U, W_ = np.meshgrid(u, u)
    for side, (a, b, w, h) in faces().items():
        m = (U > a - .04) & (U < a + w + .04) & (W_ > b - .04) & (W_ < b + h + .04); p, q = clamp(U[m] - a, .002, w - .002), clamp(W_[m] - b, .002, h - .002); o = 0 * p
        P, N = dict(front=(np.c_[x0 + p, q, o + z0], (0, 0, 1)), back=(np.c_[x0 + p, q, o + z1], (0, 0, -1)), floor=(np.c_[x0 + p, o, z0 + q], (0, 1, 0)), ceiling=(np.c_[x0 + p, o + TALL, z0 + q], (0, -1, 0)), left=(np.c_[o + x0, q, z0 + p], (1, 0, 0)), right=(np.c_[o + x1, q, z0 + p], (-1, 0, 0)))[side]; N = V(*N); O = P + N * .003; ao = 0 * o
        for i in range(96): d = g.normal(size=P.shape); d /= np.linalg.norm(d, axis=1)[:, None]; d = d + N; d /= np.maximum(np.linalg.norm(d, axis=1), 1e-6)[:, None]; t = np.minimum(np.asarray(sc.run(f32(O), f32(d), dists=np.full(len(P), 1.1, np.float32), query='DISTANCE')), 1.1) / 1.1; ao += t ** .6 / 96
        im[m] = clamp(ao / .97, 0, 1) ** 1.5; got |= m
    k_ = gaussian_filter(got.astype(float), 1.2); im = np.where(got, gaussian_filter(np.where(got, im, 0), 1.2) / np.maximum(k_, 1e-6), 1); Image.fromarray(np.round(im * 255).astype(np.uint8)).save(os.path.join(OUT, 'skin_shade.png'), optimize=True); print('shade', im.min(), im.mean())

if __name__ == '__main__':
    for q in sys.argv[1:] or ['room', 'table', 'tools', 'fruit', 'prints', 'shade']: globals()[q]()
