#!/usr/bin/env python3
"""The tent in "Don't Let It Rattle You": python3 tools/build_camp_props.py [cloth bag tent wes high]
You sit propped against your backpack at the origin and look along -z, down your own legs, at the door. The tent itself is only a formula: skin() here and in episodes/dont_let_it_rattle_you/tent.gd are the same."""
import json, os, sys
import numpy as np
from hard import *
from hard import OUT, _grime, _o
from build_motel_props import rrect, load_tris
tau = 2 * np.pi; HERE = os.path.dirname(os.path.abspath(__file__))
W, D, ZC, TALL = .80, 1.22, -.56, 1.14                                   # half as wide, half as long, where the middle is, how high
def rise(s): return TALL * np.maximum(1 - np.asarray(s, float) ** 2.3, 0) ** .74
def skin(side, s, v):
    """A point on the cloth. side: 0 front, 1 back, 2 left, 3 right. s: 0 at the top, 1 on the ground. v: across, -1 to 1."""
    s, v = np.broadcast_arrays(np.asarray(s, float), np.asarray(v, float)); sag = .070 * (1 - v * v) * np.sin(np.pi * np.clip(s * .92 + .02, 0, 1)); y = rise(s) - .35 * sag; a, b = (D, W) if side < 2 else (W, D); o = s * a - sag; q = s * b * v; sg = (-1, 1, -1, 1)[side]
    return np.stack([q, y, ZC + sg * o] if side < 2 else [sg * o, y, ZC + q], -1)

# ------------------------------------------------------------------------------------------------ you and the bag
from scipy.interpolate import PchipInterpolator as Pc
def prof(z, zs, ys): return Pc(np.array(zs)[::-1], np.array(ys)[::-1])(np.clip(z, zs[-1], zs[0]))
BZ = [-.10, -.20, -.32, -.45, -.60, -.80, -.95, -1.10, -1.30, -1.42, -1.50, -1.555, -1.58]
def bag_t(z): return prof(z, BZ, [.470, .445, .360, .285, .250, .245, .250, .222, .205, .262, .225, .110, .004])
def bag_w(z): return prof(z, BZ, [.300, .325, .345, .350, .345, .330, .315, .300, .285, .270, .235, .150, .010])
def valley(z): return .055 * step(-.62, -.82, z) * step(-1.50, -1.38, z)
ZIP = (-.125, -.760)
def puff(z, x): b = np.abs(np.sin(np.pi * (z + .10) / .135)) ** .55; return .017 * b * step(.004, .05, np.abs(x)) * step(-1.56, -1.45, z)
def bag_point(side, z, a, shrink=0.):
    """a: 0 at the zipper, 1 where it touches the ground."""
    z, a = np.broadcast_arrays(np.asarray(z, float), np.asarray(a, float)); w, t = bag_w(z) - shrink, bag_t(z) - shrink; x = w * np.sin(a * np.pi / 2) ** .90; y = t * np.maximum(np.cos(a * np.pi / 2), 0) ** .66; y = y - valley(z) * np.exp(-(x / .062) ** 2)
    p = np.stack([x * side, y, z], -1); wr = .010 * (fbm((p * V(7, 7, 13) + 5).reshape(-1, 3), 3).reshape(z.shape) - .45) * step(.01, .06, x) if not shrink else 0; k = puff(z, x) + wr if not shrink else 0 * z; e = a * np.pi / 2; p[..., 0] += side * k * np.sin(e); p[..., 1] += k * np.cos(e) * (a < .995); p[..., 0] += side * .0012; return p
def you_t(z): return prof(z, [.07, .03, -.02, -.10, -.20, -.32, -.45, -.60, -.80, -.95, -1.00], [.560, .520, .465, .415, .390, .300, .225, .200, .195, .200, .19])
def you_w(z): return prof(z, [.07, .03, -.02, -.10, -.20, -.32, -.45, -.60, -.80, -.95, -1.00], [.050, .110, .200, .235, .225, .215, .225, .215, .190, .180, .17])

def cloth_(tone, line=None, shine=.62, dirt=.6):
    """Thin nylon, puckered along its seams."""
    tone = V(*tone)
    def c(g): p = _o(g); C = tone * (.78 + .34 * fbm(g.w * 7, 3) + .10 * noise(p * 260))[:, None]; s = np.abs(np.sin(np.pi * (g.w[:, 2] + .10) / .135)); C = mix(C, C * .55, step(.10, .02, s) * .8); C, r = _grime(g, C, shine + .12 * fbm(p * 14, 3), dirt); return C, r, np.zeros(len(p))
    def h(g): z = g.w[:, 2] + .10; s = np.abs(np.sin(np.pi * z / .135)); stitch = step(.045, .015, s); return .0035 * fbm(g.w * V(34, 34, 16) + 3, 4) * (1 + 1.6 * step(.45, .05, s)) - .0014 * stitch + .0005 * stitch * np.sin(g.w[:, 0] * 700)
    return c, h
def knit(tone, rib=520.):
    tone = V(*tone)
    def c(g): p = _o(g); C = tone * (.72 + .5 * fbm(g.w * 11, 4))[:, None]; C = mix(C, C * .72, step(-.2, .6, np.sin(g.w[:, 0] * rib)) * .5); C, r = _grime(g, C, np.full(len(p), .95), .6); return C, r, np.zeros(len(p))
    return c, lambda g: .0045 * fbm(g.w * V(13, 13, 20), 3) + .0004 * np.sin(g.w[:, 0] * rib)

def bag():
    k = Kit(); n, m = 118, 24; Z = np.concatenate([np.linspace(-.10, -.80, 62)[:-1], np.linspace(-.80, -1.58, n - 61)]); A = np.linspace(0, 1, m) ** 1.12
    with k.node('bag'):
        for sd in (-1, 1): k.grid(bag_point(sd, Z[:, None], A[None, :]), 'nylon', 60, flip=sd > 0, grain=2); q = k.parts[-1]; k.fine(.7)
        for sd in (-1, 1):                                                                                     # the lining, where you can see into it
            ZL = np.linspace(-.10, -.86, 48); k.grid(bag_point(sd, ZL[:, None], np.linspace(0, .62, 12)[None, :], .020), 'lining', 60, flip=sd < 0, grain=2)
            rim = bag_point(sd, np.full(20, -.10), np.linspace(0, 1, 20)) + V(0, -.004, .004); k.tube(rim, .0125 * (.35 + .65 * step(0, .10, np.linspace(0, 1, 20))), 'hem', 8, True, 70); k.tube([p + V(0, .013, .006) for p in rim], .0022, 'cord', 5, True)
            tz = np.linspace(0, -.9, 400); ty = bag_point(sd, tz, np.zeros(400))[:, 1] + .0035; top = lambda z, x: float(np.interp(-z, -tz, ty))
            zt = np.linspace(ZIP[0], ZIP[1] - .012, 90); k.grid([[V(sd * x, top(z, x) + dy, z) for x, dy in ((.0034, .0012), (.0060, .0016), (.0170, -.0006))] for z in zt], 'tape', 40, flip=sd > 0, grain=2)
            for i in range(126): z = ZIP[0] - i * .00500 - (.0025 if sd > 0 else 0); k.box((sd * .0034, top(z, 0) + .0016, z), (.0062, .0036, .0027), 'teeth', 0, 0)
    k.pivot['slider'] = V(0, 0, 0)
    with k.node('slider'):
        k.loft([[V(x * w_, y, z) for x, y in ((-.0075, -.002), (.0075, -.002), (.0075, .0075), (.0055, .0095), (-.0055, .0095), (-.0075, .0075))] for z, w_ in ((-.011, .72), (-.007, .92), (.004, 1.1), (.011, .95))], 'teeth', (True, True), 35); k.box((0, .0125, .000), (.0036, .0065, .012), 'teeth', .001, 2)
        k.loft([[V(x * w_, y + .013 + (.0060 * t), .004 + t * .046) for x, y in ((-.0055, -.0011), (.0055, -.0011), (.0055, .0011), (-.0055, .0011))] for t, w_ in ((0, .7), (.1, 1), (.85, 1.1), (1, .8))], 'teeth', (True, True), 40); k.tube([V(0, .0185 + .004 * np.sin(t * 3), .046 + .046 * t) for t in np.linspace(0, 1, 7)], .0036, 'cord', 6, True)
    with k.node('you'):
        def row(z, out, m=41):                                                                                 # a shirt that has been slept in, and what is under it
            a = np.linspace(-np.pi / 2, np.pi / 2, m); w, t = float(you_w(z)) + out, float(you_t(z)) + out; x = w * np.sin(a) * np.maximum(np.abs(np.sin(a)), 1e-3) ** -.12; y = t * np.maximum(np.cos(a), 0) ** .60 - .045 * step(-.40, -.66, z) * np.exp(-(w * np.sin(a) / .05) ** 2); p = np.stack([x, y, np.full(m, z)], -1)
            f = fbm(p * V(9, 9, 24) + V(2 * z, 0, 0), 3) - .42; g = np.sin(z * 62 + 9 * x + 5 * noise(p * 6)) * np.exp(-((z + .24) / .13) ** 2); k_ = (.011 * f + .0045 * g) if out else (.008 * f + .004 * np.sin(z * 40 - 12 * np.abs(x)) * np.exp(-((z + .47) / .08) ** 2)); p[:, 1] += k_ * np.maximum(np.cos(a), 0) ** .3; p[:, 0] += k_ * np.sin(a); return p
        hem_ = lambda z, a: z
        S_ = [row(z, .0065) for z in np.linspace(.020, -.405, 74)]; low = S_[-1].copy(); low[:, 2] += .010 * np.sin(np.linspace(0, 9, 41)) + .006 * np.sin(np.linspace(0, 31, 41)); S_[-1] = low; under_ = low.copy(); under_[:, 1] -= .007; under_[:, 2] += .004; k.grid(S_ + [under_], 'shirt', 60, flip=True, grain=2)
        k.grid([row(z, 0.) for z in np.linspace(-.385, -1.0, 60)], 'pants', 60, flip=True, grain=2)
        for z in (-.055, -.150, -.245, -.340): c_ = row(z, .0065, 41); q = c_[20]; k.lathe([(.0, .0030), (.0040, .0030), (.0052, .0022), (.0055, .0006), (.0, .0)], 'button', 14); k.parts[-1]['v'] = put(T(*(q + V(0, .0010, 0))) @ R('x', float(np.arctan2(you_t(z - .02) - you_t(z + .02), .04))), k.parts[-1]['v'])
    nav = (.150, .200, .165)
    def flannel(g):                                                                                            # red and black checks, washed out
        p = g.w; C = np.tile(V(.300, .052, .036), (len(p), 1)); chk = lambda t, w, o: (step(w + .002, w - .002, np.abs((t + o) % .060 - .030)))[:, None]; C = C * (1 - .62 * chk(p[:, 2], .0135, 0)) * (1 - .62 * chk(p[:, 0], .0135, .030)); C = mix(C, V(.42, .36, .26), (chk(p[:, 2], .0014, .021) * .5)[:, 0]); C = mix(C, V(.42, .36, .26), (chk(p[:, 0], .0014, .051) * .5)[:, 0]); C = C * (.70 + .5 * fbm(p * 13, 4) + .10 * noise(p * 600))[:, None]
        pl = step(.0150, .0142, np.abs(p[:, 0])); C = mix(C, C * .55, pl * step(.0136, .0146, np.abs(p[:, 0]))); C, r = _grime(g, C, np.full(len(p), .96), .5); return C, r, np.zeros(len(p))
    shirt = (flannel, lambda g: .0030 * fbm(g.w * V(22, 22, 40), 3) + .0010 * step(.0152, .0142, np.abs(g.w[:, 0])))
    pants = cloth((.120, .118, .098), 500., .95)
    k.bake('camp_bag', 2048, dict(nylon=cloth_(nav), lining=cloth_((.33, .20, .095), dirt=.35), hem=cloth((.050, .056, .050), 700.), cord=cloth((.46, .28, .07), 900.), tape=cloth((.040, .042, .042), 1100.), teeth=iron((.30, .27, .20), .25), shirt=shirt, pants=pants, button=flat((.42, .38, .30), .35, 0, .6)), 40, .016, keep=('bag', 'you', 'slider'), eyes=[(0, .62, 0), (.2, .7, -.2), (-.2, .7, -.2)])

# ------------------------------------------------------------------------------------------------ the rest
def diag(sx, sz, s): return V(sx * W * s, float(rise(s)) - .013, ZC + sz * D * s)
def tent():
    k = Kit(); k._node = 'tent'; ss = np.linspace(0, 1, 26) ** .85
    for sx, sz in ((-1, -1), (1, -1)):
        line = [diag(sx, sz, s) * V(1, 1, 1) for s in ss[::-1]] + [diag(-sx, -sz, s) for s in ss[1:]]; up = -.012 if sx < 0 else 0; k.tube([p + V(0, up * np.exp(-((p[0]) / .05) ** 2), 0) for p in line], .0056, 'pole', 8, True, 70)
        for i in range(4, len(line) - 3, 6): a, b = line[i], line[i + 1]; f = (b - a) / np.linalg.norm(b - a); k.rod(a - f * .022, a + f * .022, .0068, 'ferrule', 10)
        for s in (.22, .42, .60, .76, .90):                                                                    # what holds the cloth to the pole
            for q in (1, -1): p = diag(sx * q, sz * q, s); n = V(-sx * q * .55, -.6, -sz * q * .55); n /= np.linalg.norm(n); t_ = diag(sx * q, sz * q, s + .01) - p; t_ /= np.linalg.norm(t_); u = np.cross(t_, n); k.loft([[p + t_ * h_ + (n * -.012 + (np.cos(a) * u + np.sin(a) * n) * .0088) for a in np.linspace(0, tau, 11)[:-1]] for h_ in (-.012, .012)], 'web', (True, True), 50)
    for sx in (-1, 1):                                                                                         # tape over the seams
        for sz in (-1, 1): P = []; [P.append([diag(sx, sz, s) + V(0, .008, 0) + V(sx * D, 0, -sz * W) / np.hypot(W, D) * x for x in (-.012, .012)]) for s in np.linspace(.03, 1, 26)]; k.grid(P, 'seam', 60, flip=sx * sz > 0); q = k.parts[-1]; q['stay'] = 1
    for side in range(4): k.tube([skin(side, .992, v) * V(1, 0, 1) + V(0, .012, 0) for v in np.linspace(-1, 1, 24)], .008, 'web', 6, False)
    k.lathe([(.0, .012), (.020, .010), (.024, .0), (.020, -.014), (.0, -.016)], 'hub', 14); k.parts[-1]['v'] += V(0, TALL - .014, ZC)
    # the zipper round the door
    x = lambda t: .50 * np.sign(np.cos(t)) * np.abs(np.cos(t)) ** (2 / 3); y = lambda t: .055 + .66 * np.abs(np.sin(t)) ** (2 / 3); arch = np.array([front(x(t), y(t)) for t in np.linspace(0, np.pi, 60)]); low = np.array([front(q, .055) for q in np.linspace(-.5, .5, 24)])
    for l_ in (arch, low): k.tube(l_ + V(0, 0, .004), .0060, 'web', 6, True, 70, (0, 0, 1), .45); k.tube(l_ + V(0, 0, .0075), .0030, 'teeth', 6, True, 70, (0, 0, 1), .6)
    # a line from the top, and the lantern on it
    top = V(0, TALL - .030, ZC); hang = V(0, .985, -.455); k.tube([top + V(0, 0, 0), top * .5 + hang * .5 + V(0, -.012, 0), hang], .0017, 'cord', 5)
    k.pivot['lantern'] = hang; k.pivot['glass'] = hang
    with k.node('lantern'), k.at(T(*hang)):
        k.tube([V(.040 * np.cos(a), -.052 + .050 * np.sin(a), 0) for a in np.linspace(0, np.pi, 15)], .0016, 'steel', 6); k.lathe([(.0, -.046), (.012, -.047), (.030, -.054), (.041, -.062), (.043, -.070), (.040, -.073), (.0, -.074)], 'red', 24)
        k.lathe([(.034, -.136), (.043, -.138), (.044, -.150), (.041, -.170), (.036, -.176), (.0, -.177)], 'red', 24); [k.tube([V(.041 * np.cos(a), y_, .041 * np.sin(a)) for y_ in (-.070, -.104, -.140)], .0014, 'steel', 6) for a in np.arange(6) / 6 * tau]
        k.lathe([(.0, -.1765), (.014, -.177), (.015, -.189), (.012, -.192), (.0, -.193)], 'black', 16); k.box((0, -.187, .0145), (.003, .010, .003), 'white', .0006)
    with k.node('glass'), k.at(T(*hang)): k.lathe([(.030, -.074), (.0335, -.082), (.0340, -.104), (.0335, -.128), (.030, -.137)], 'frost', 24, 70)
    # what you lean on
    k._node = 'pack'
    c = V(0, .255, .300); fold = lambda y_: 1 + .018 * np.sin(y_ * 47) + .012 * np.sin(y_ * 113)
    P = []
    for t in np.linspace(0, 1, 26): b = np.sin(np.pi * np.clip(t * .94 + .03, 0, 1)) ** .30; P.append([V(x_ * b * fold(t * .52) + .012 * np.sin(9 * t + x_ * 7), -.255 + .515 * t, z_ * b + .055 * t ** 2 - .02) + c for x_, z_ in rrect(.46, .23, .085, 6)][::-1])
    k.loft(P, 'cordura', (True, True), 60, grain=1)
    for x_ in (-.255, .255): Q = [[V(x_ + a * np.sin(np.pi * np.clip(t * .9 + .06, 0, 1)) ** .4, .045 + .27 * t, .285 + b_ * np.sin(np.pi * np.clip(t * .9 + .06, 0, 1)) ** .4) for a, b_ in rrect(.085, .17, .038, 5)][::-1] for t in np.linspace(0, 1, 12)]; k.loft(Q, 'cordura', (True, True), 60, grain=1)
    Q = [[V(x_ * (1 - .10 * t), .500 + .075 * t * (1 - .3 * t) + .010 * np.sin(x_ * 22), .325 + z_ * (1 - .12 * t)) for x_, z_ in rrect(.43, .25, .09, 6)][::-1] for t in (0, .25, .5, .75, 1)]; k.loft(Q, 'cordura', (True, True), 60, grain=0)
    for x_ in (-.145, .145):
        k.loft([[V(x_ + .02 * t + a_, .505 - .40 * t + .022 * np.sin(np.pi * t), .176 - .038 * np.sin(np.pi * min(t * 1.15, 1)) + b_) for a_, b_ in rrect(.056, .016, .007, 3)][::-1] for t in np.linspace(0, 1, 18)], 'pad', (True, True), 60, grain=1); k.box((x_ * 1.02, .515, .178), (.034, .018, .010), 'black', .003)
    for y_ in (.20, .40): k.tube([V(a_, y_ + .003 * np.sin(a_ * 60), z_) for a_, z_ in rrect(.482, .252, .09, 6)] and [V(a_, y_, z_ + .293) for a_, z_ in rrect(.486, .256, .09, 6)], .0095, 'web', 6, False, 60, (0, 1, 0), .22, True)
    # beside you: a bottle, a phone, a mug, a book, and a yellow bag that keeps things dry
    k._node = 'things'
    with k.at(T(.47, 0, -.30)): k.lathe([(.0, .215), (.026, .214), (.0275, .211), (.0275, .186), (.026, .184), (.028, .182), (.036, .172), (.0445, .155), (.0455, .150), (.0455, .010), (.041, .002), (.0, .0)], 'bottle', 26, 35); k.lathe([(.0280, .213), (.0290, .211), (.0290, .187), (.0280, .185)], 'black', 26); k.tube([V(.027 * np.cos(a), .182 + .004 * np.sin(2 * a), .027 * np.sin(a)) for a in np.linspace(0, tau, 20)[:-1]], .0028, 'black', 5, closed=True); k.tube([V(.028, .183, 0), V(.050, .205, .004), V(.034, .224, .003), V(.0, .217, 0)], .0030, 'black', 5)
    with k.at(T(-.47, 0, -.48) @ R('y', .4)): k.lathe([(.040, .082), (.0425, .083), (.0415, .078), (.0400, .010), (.034, .002), (.0, .0)], 'mug', 26, 40); k.lathe([(.0, .006), (.032, .007), (.0385, .014), (.0398, .080)], 'mug', 26, 40); k.tube([V(.039 + .024 * np.sin(a), .045 + .026 * np.cos(a), 0) for a in np.linspace(.25, np.pi - .25, 12)], .0040, 'mug', 6)
    k.box((-.49, .011, -.235), (.115, .021, .178), 'book', .002, 2, T(0, 0, 0)); k.box((-.49, .0108, -.2335), (.110, .0165, .1785), 'pages', .0005, 2)
    with k.at(T(-.50, .098, -1.18) @ R('y', .16) @ R('z', .2)): k.loft([[V(np.cos(a) * r_ * (1 + .05 * np.sin(3 * a + z_ * 20) + .03 * np.sin(7 * a - z_ * 31)), np.sin(a) * r_ * (1 + .04 * np.sin(4 * a + z_ * 15)), z_) for a in np.arange(26) / 26 * tau] for z_, r_ in ((-.225, .03), (-.223, .080), (-.210, .097), (-.15, .101), (-.05, .099), (.05, .102), (.14, .098), (.20, .080), (.235, .045), (.262, .030), (.275, .030), (.280, .012))], 'dry', (True, True), 60); k.rod((-.058, .0, .268), (.058, .0, .268), .013, 'dry', 10); k.box((.066, 0, .268), (.022, .018, .030), 'black', .003)
    k.pivot['phone'] = V(.455, .0045, -.505)
    with k.node('phone'), k.at(T(*k.pivot['phone']) @ R('y', -.35)): k.loft([[V(x_, y_, z_) for x_, z_ in rrect(.073 - i_, .150 - i_, .011, 4)] for y_, i_ in ((-.004, .003), (-.0028, 0), (.0028, 0), (.0040, .003))], 'black', (True, True), 40)
    with k.node('mat'): P = [[V(x_, .008 + .004 * np.abs(np.sin(z_ * 118)) * np.abs(np.sin(x_ * 100)), z_) for x_ in np.linspace(-.31, .31, 40)] for z_ in np.linspace(.22, -1.66, 90)]; k.grid(P, 'foam', 30, flip=True); [k.box((s_ * .311, .0055, -.72), (.004, .011, 1.88), 'foam', .001, 2) for s_ in (-1, 1)]; k.box((0, .0055, -1.661), (.62, .011, .004), 'foam', .001, 0)
    def cover(im, d): W_, H_ = im.size; d.rectangle((0, 0, W_, H_), fill=(28, 62, 52)); d.rectangle((40, 40, W_ - 40, H_ - 40), outline=(214, 196, 140), width=6); f = letters(58, True, 'Serif'); [d.text((W_ / 2, 150 + 78 * i), t_, fill=(224, 206, 150), font=f, anchor='mm') for i, t_ in enumerate(('BIRDS', 'of the', 'GLADES'))]; d.ellipse((W_ * .30, H_ * .52, W_ * .70, H_ * .78), fill=(190, 178, 140)); d.line((W_ * .5, H_ * .6, W_ * .62, H_ * .44), fill=(190, 178, 140), width=22)
    dur = cloth_((.085, .088, .080), dirt=.8); dur = (dur[0], lambda g: .007 * fbm(g.w * 16, 4) + .0009 * fbm(g.w * 170, 2))
    k.bake('camp_tent', 2048, dict(pole=flat((.060, .062, .066), .35, .5, .4), ferrule=iron((.36, .36, .36), .1), web=cloth((.050, .052, .050), 1300.), seam=cloth((.24, .165, .085), 900.), hub=flat((.045, .045, .048), .5), teeth=iron((.26, .25, .22), .2), cord=cloth((.46, .28, .07), 900.), steel=iron((.42, .42, .42), .15), red=paint((.34, .055, .035), .35, (.35, .33, .30), .4, .3, .1, .5), black=flat((.030, .030, .032), .45), white=flat((.70, .68, .62), .5), frost=flat((.78, .74, .62), .5, 0, .1),
        cordura=dur, pad=cloth((.040, .042, .040), 900.), bottle=flat((.085, .20, .24), .22), mug=enamel((.055, .115, .185), .45), book=image((560, 860, cover), .5, .5), pages=cloth((.62, .57, .45), 3000.), dry=flat((.56, .36, .055), .42, 0, .9, .1, .003), foam=flat((.10, .125, .15), .9, 0, .8, 0, .001)), 40, .012, floor=0., eyes=[(0, .62, 0), (.25, .7, -.3), (-.25, .7, -.3), (0, .8, -.5)], loose=('phone', 'lantern'), keep=('glass', 'phone'))
def front(x, y):
    """Where the front of the tent is, at this height and this far to the side."""
    lo, hi = 0., 1.
    for _ in range(40):
        s = (lo + hi) / 2; v = np.clip(x / max(W * s, 1e-3), -1, 1)
        if skin(0, s, v)[1] > y: lo = s
        else: hi = s
    return skin(0, s, v)

def high():
    """How high the ground is everywhere in the tent: what the snakes crawl on."""
    from embreex import rtcore_scene; from embreex.mesh_construction import TriangleMesh; f32 = lambda a: np.ascontiguousarray(a, np.float32)
    def grab(kit_tris): return kit_tris
    T_ = [load_tris('camp_bag', skip=('slider',)), load_tris('camp_tent', only=('pack', 'things', 'mat'))]; sc = rtcore_scene.EmbreeScene(); TriangleMesh(sc, np.concatenate(T_).astype(np.float32)); st = .025; xs = np.arange(-.80, .801, st); zs = np.arange(-1.80, .651, st); X, Z = np.meshgrid(xs, zs); O = np.stack([X.ravel(), np.full(X.size, 2.), Z.ravel()], -1); d = np.asarray(sc.run(f32(O), f32(np.tile(V(0, -1, 0), (len(O), 1))), dists=np.full(len(O), 9., np.float32), query='DISTANCE')); Y = np.where(d < 2.0, 2 - d, 0).reshape(X.shape)
    from scipy.ndimage import maximum_filter, gaussian_filter as soft; Y2 = np.maximum(soft(maximum_filter(Y, 3), .8), Y * 0); zz = np.linspace(0, -.90, 91); on = bag_point(1, zz, np.zeros(91))[:, 1] + .0035; json.dump(dict(x0=-.80, z0=-1.80, step=st, w=len(xs), h=len(zs), top=[round(float(v), 4) for v in on], you=[round(float(v), 4) for v in you_t(zz)], y=[round(float(v), 3) for v in Y2.ravel()]), open(os.path.join(OUT, '..', 'episodes', 'dont_let_it_rattle_you', 'ground.json'), 'w')); print('ground', Y2.shape, 'highest', Y2.max())

def cloth_tiles():
    """Ripstop nylon, 6 cm to a repeat, and creases, 1.2 metres to a repeat."""
    n = 512; u, v = np.meshgrid((np.arange(n) + .5) / n, (np.arange(n) + .5) / n); th = lambda a, k: np.abs(np.sin(np.pi * a * k)); g = np.maximum(step(.10, .0, np.abs((u * 8) % 1 - .5) * 2 * 1.0), step(.10, 0., np.abs((v * 8) % 1 - .5) * 2)); w = .5 + .25 * np.sin(tau * u * 96) + .25 * np.sin(tau * v * 96); r = np.random.RandomState(2)
    from scipy.ndimage import gaussian_filter as soft; no = soft(r.rand(n, n), 6, mode='wrap'); no = (no - no.min()) / np.ptp(no); a = .80 + .12 * no + .06 * w - .16 * g; save_png(os.path.join(OUT, 'camp_cloth_a.png'), np.stack([a, a, a], -1)); h = .5 * w + 1.6 * g + .5 * no
    def nrm(h, k): x = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k; y = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k; q = np.stack([-x, y, np.ones_like(h)], -1); return q / np.linalg.norm(q, axis=-1, keepdims=True) * .5 + .5
    save_png(os.path.join(OUT, 'camp_cloth_n.png'), nrm(h, .5)); c = np.zeros((n, n))
    for i in range(70):                                                                                        # where it was folded, and where it pulls: thin, long, nearly straight
        fold = i < 12; a = (i % 2) * np.pi / 2 + r.normal(0, .02) if fold else r.rand() * np.pi; o = r.rand(2); dx, dy = (u - o[0] + .5) % 1 - .5, (v - o[1] + .5) % 1 - .5; s, t = dx * np.cos(a) + dy * np.sin(a), -dx * np.sin(a) + dy * np.cos(a); l = .30 if fold else .05 + .16 * r.rand(); t = t + (0 if fold else .006) * np.sin(s * 11 + i); w_ = .0035 if fold else .004 + .007 * r.rand()
        c += (r.rand() - .3) * (.55 if fold else .8) * np.exp(-(s / l) ** 2) * np.exp(-(t / w_) ** 2) * np.exp(-(np.maximum(np.maximum(np.abs(dx), np.abs(dy)) - .40, 0) / .04) ** 2)
    c = c + 7. * soft(r.rand(n, n), 26, mode='wrap'); save_png(os.path.join(OUT, 'camp_crease_n.png'), nrm(c, 5.)); print('cloth')

def wes():
    """What somebody throws on the side of a tent when there is a fire behind them: sitting with a stick, standing, bending down, walking. Drawn from the side, joint by joint, in metres."""
    n = 512; x, y = np.meshgrid((np.arange(n) + .5) / n * 2 - 1, 2 - (np.arange(n) + .5) / n * 2); im = []
    def limb(d, a, b, ra, rb, k=.03): a, b = np.array(a, float), np.array(b, float); ab = b - a; u = np.clip(((x - a[0]) * ab[0] + (y - a[1]) * ab[1]) / (ab @ ab), 0, 1); q = np.hypot(x - a[0] - u * ab[0], y - a[1] - u * ab[1]) - (ra + (rb - ra) * u); h = np.clip(.5 + .5 * (d - q) / k, 0, 1); return d * (1 - h) + q * h - k * h * (1 - h)
    def oval(d, c, r, a, k=.02): u, v = x - c[0], y - c[1]; ca, sa = np.cos(a), np.sin(a); p_, q_ = (u * ca + v * sa) / r[0], (-u * sa + v * ca) / r[1]; q = (np.hypot(p_, q_) - 1) * min(r); h = np.clip(.5 + .5 * (d - q) / k, 0, 1); return d * (1 - h) + q * h - k * h * (1 - h)
    def body(hip, chest, neck, head, nod, arms, legs, more=()):
        d = np.full(x.shape, 9.); d = limb(d, hip, chest, .125, .135); d = limb(d, chest, neck, .125, .070); d = limb(d, neck, head, .058, .055)
        for sh, el, ha in arms: d = limb(d, sh, el, .066, .054, .02); d = limb(d, el, ha, .054, .036, .015); d = oval(d, np.array(ha) + (np.array(ha) - np.array(el)) * .18, (.045, .034), np.arctan2(ha[1] - el[1], ha[0] - el[0]), .012)
        for a_, kn, an, toe in legs: d = limb(d, a_, kn, .092, .066, .02); d = limb(d, kn, an, .064, .045, .015); d = limb(d, (an[0] - .02 * np.sign(toe[0] - an[0]), an[1] - .035), toe, .045, .034, .02)
        d = oval(d, head, (.096, .122), nod, .015); c, s_ = np.cos(nod), np.sin(nod); f = lambda u, v: (head[0] + u * c - v * s_, head[1] + u * s_ + v * c)
        d = limb(d, f(.088, .005), f(.112, -.022), .012, .013, .015); d = limb(d, f(.082, -.075), f(.090, -.080), .020, .018, .02)                                 # a nose and a chin
        d = oval(d, f(-.012, .055), (.108, .085), nod, .006); d = limb(d, f(-.105, .028), f(.095, .036), .019, .019, .006); d = oval(d, f(-.018, .148), (.024, .022), 0, .008)               # a wool hat
        d = oval(d, (neck[0] - .075, neck[1] - .045), (.085, .060), nod * .5 - .3, .03)                                                                  # the hood of a jacket
        for a_, b_, r_ in more: d = limb(d, a_, b_, r_, r_, .002)
        im.append((d < 0).reshape(256, 2, 256, 2).mean((1, 3)))
    body((-.32, .46), (-.17, .82), (-.09, .98), (.005, 1.135), -.20, [((-.13, .90), (.03, .65), (.27, .66)), ((-.12, .89), (.07, .62), (.30, .70))], [((-.28, .44), (.13, .50), (.06, .085), (.24, .045)), ((-.28, .44), (.17, .47), (.20, .085), (.38, .045))], [((.20, .70), (.93, .30), .009), ((-.62, .20), (-.02, .20), .17)])
    body((-.02, .93), (.0, 1.29), (.01, 1.46), (.045, 1.63), 0, [((-.02, 1.38), (-.06, 1.08), (.10, .87)), ((.01, 1.38), (.03, 1.08), (.16, .92))], [((-.02, .92), (.03, .49), (-.02, .085), (.17, .045)), ((-.02, .92), (-.02, .48), (-.10, .085), (.09, .045))])
    body((-.28, .72), (.02, .92), (.17, 1.02), (.32, 1.07), -.45, [((.10, .97), (.22, .68), (.45, .56)), ((.12, .96), (.30, .66), (.55, .66))], [((-.26, .70), (.05, .46), (-.16, .085), (.03, .045)), ((-.26, .70), (.12, .50), (.05, .085), (.24, .045))])
    body((.0, .91), (.06, 1.26), (.10, 1.43), (.155, 1.59), -.05, [((.07, 1.35), (-.10, 1.10), (-.02, .86)), ((.07, 1.35), (.20, 1.08), (.42, 1.10))], [((.0, .90), (.20, .52), (.24, .10), (.42, .060)), ((.0, .90), (-.04, .47), (-.36, .20), (-.24, .055))])
    im = np.concatenate(im, 1); im[:, :3] = im[:, -3:] = 0; save_png(os.path.join(OUT, 'camp_wes.png'), np.stack([im] * 3, -1)); print('wes')

if __name__ == '__main__':
    for q in sys.argv[1:] or ['cloth', 'bag', 'tent', 'wes', 'high']: {'cloth': cloth_tiles, 'bag': bag, 'tent': tent, 'high': high, 'wes': wes}[q]()
