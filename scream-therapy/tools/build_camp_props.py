#!/usr/bin/env python3
"""The tent in "Don't Let It Rattle You": python3 tools/build_camp_props.py [cloth bag tent wes high]
You sit up against your backpack at the origin, your eyes .80 m above the ground, and look along -z, down your own legs, at the door. The tent itself is only a formula: skin() here and in episodes/dont_let_it_rattle_you/tent.gd are the same."""
import json, os, sys
import numpy as np
from hard import *
from hard import OUT, _grime, _o
from build_motel_props import rrect, load_tris
from build_dark_props import ball
from things import *
HP_ = np.pi / 2; HERE = os.path.dirname(os.path.abspath(__file__))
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
def bag_t(z): return prof(z, BZ, [.365, .275, .240, .230, .222, .220, .228, .212, .200, .255, .220, .108, .004])
def bag_w(z): return prof(z, BZ, [.270, .300, .325, .335, .335, .325, .312, .298, .283, .268, .235, .150, .010])
def valley(z): return .055 * step(-.62, -.82, z) * step(-1.50, -1.38, z)
ZIP = (-.125, -.760)
def puff(z, x): b = np.abs(np.sin(np.pi * (z + .10) / .135)) ** .55; return .017 * b * step(.004, .05, np.abs(x)) * step(-1.56, -1.45, z)
def bag_point(side, z, a, shrink=0.):
    """a: 0 at the zipper, 1 where it touches the ground."""
    z, a = np.broadcast_arrays(np.asarray(z, float), np.asarray(a, float)); w, t = bag_w(z) - shrink, bag_t(z) - shrink; x = w * np.sin(a * np.pi / 2) ** .90; y = t * np.maximum(np.cos(a * np.pi / 2), 0) ** .66; y = y - valley(z) * np.exp(-(x / .062) ** 2)
    p = np.stack([x * side, y, z], -1); wr = .010 * (fbm((p * V(7, 7, 13) + 5).reshape(-1, 3), 3).reshape(z.shape) - .45) * step(.01, .06, x) if not shrink else 0; k = puff(z, x) + wr if not shrink else 0 * z; e = a * np.pi / 2; p[..., 0] += side * k * np.sin(e); p[..., 1] += k * np.cos(e) * (a < .995); p[..., 0] += side * .0012; return p
def you_t(z): return prof(z, [.07, .03, -.02, -.10, -.20, -.32, -.45, -.60, -.80, -.95, -1.00], [.610, .585, .520, .330, .240, .205, .192, .180, .175, .180, .172])
def you_w(z): return prof(z, [.07, .03, -.02, -.10, -.20, -.32, -.45, -.60, -.80, -.95, -1.00], [.165, .188, .198, .200, .200, .205, .210, .205, .185, .178, .17])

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

def quilt(tone):
    """The nylon of the bag: baffles sewn across it, the cloth drawn in along every seam and along the zipper, the creases of many nights. A strip of silver tape where a spark went through it."""
    tone = V(*tone); tape_ = (-.030, -.945, .35)
    def at(g): p = g.w; s = (p[:, 2] + .10) / .135; l = np.abs(p[:, 0]) - p[:, 1]; return p, np.abs(s - np.round(s)) * .135, l, np.sign(p[:, 0]), np.abs(p[:, 0])
    def tape(g): p, d, l, s, x = at(g); u, v = l - tape_[0], p[:, 2] - tape_[1]; c, k = np.cos(tape_[2]), np.sin(tape_[2]); u, v = u * c + v * k, -u * k + v * c; return step(.0010, -.0004, np.maximum(np.abs(u) - .024, np.abs(v) - .062 - .004 * (noise(np.stack([u * 700, 0 * u, 0 * u], -1)) - .5))) * (s < 0) * (p[:, 1] > .02), u, v
    def cr(g): p = g.w; q = p + .012 * noise(p * 14)[:, None]; a = np.abs(noise(q * V(38, 38, 22)) - .5); b = np.abs(noise(q * V(17, 17, 44) + 5) - .5); return step(.035, .0, a) * step(.42, .62, fbm(p * 9, 3)) + .7 * step(.028, .0, b) * step(.45, .62, fbm(p * 7 + 6, 3))
    def pull(g): p, d, l, s, x = at(g); return np.exp(-d / .017) * (noise(np.stack([l * 120, p[:, 2] * 9, s * 3.], -1)) - .5) * 2, np.exp(-np.maximum(x - .015, 0) / .024) * (noise(np.stack([p[:, 2] * 120, l * 9, s * 5.], -1)) - .5) * 2
    def sew(g): p, d, l, s, x = at(g); mid = step(.0020, .0005, np.abs(x - .0055)) * (p[:, 2] < ZIP[1] - .01); return np.maximum(step(.0018, .0006, d) * step(.36, .22, np.abs(frac(l / .0060) - .5)), mid * step(.36, .22, np.abs(frac(p[:, 2] / .0060) - .5))), np.maximum(step(.0060, .0, d), step(.0060, .0, np.abs(x - .0055)) * (p[:, 2] < ZIP[1] - .01))
    def rip(g): p, d, l, s, x = at(g); return np.maximum(step(.0011, .0003, np.abs(frac(l / .0080) - .5) * .0080), step(.0011, .0003, np.abs(frac(p[:, 2] / .0080) - .5) * .0080))
    def c(g):
        p, d, l, s, x = at(g); a, b = pull(g); t, u = sew(g); f = fbm(p * 5 + 3, 4); C = tone * (.74 + .34 * fbm(p * 7, 3) + .08 * noise(p * 260) + .12 * rip(g) + .10 * a + .10 * b + .10 * cr(g))[:, None]; C = mix(C, C * V(1.25, 1.16, .98) + .012, step(.46, .72, f) * .55); C = mix(C, C * .45, u * .75); C = mix(C, tone * 1.5 + .04, t)
        m = clamp(step(.54, .72, fbm(p * V(8, 8, 8) + 11, 4) + .16 * step(-1.0, -1.5, p[:, 2]) + .12 * step(.10, .0, p[:, 1])) * .85 + .5 * step(.70, .80, fbm(p * 60 + 3, 3)) * step(.5, .6, fbm(p * 6, 3)), 0, 1); C = mix(C, V(.135, .108, .072) * (.6 + .8 * fbm(p * 70, 3))[:, None], m * .55); C = mix(C, C * .72, np.exp(-((fbm(p * 3.4 + 21, 3) - .47) / .010) ** 2) * .45)
        C, r = _grime(g, C, .60 + .14 * fbm(_o(g) * 14, 3) + .14 * m, .5); k, u_, v_ = tape(g); S_ = V(.300, .310, .315) * (.80 + .16 * np.sin(u_ / .0016 * tau) * np.sin(v_ / .0016 * tau) + .35 * (fbm(p * 60, 3) - .4))[:, None]; S_ = mix(S_, V(.12, .10, .07), step(.55, .75, fbm(p * 32 + 5, 3)) * .5); return mix(C, S_, k), r * (1 - k) + .42 * k, np.zeros(len(p))
    def h(g): p, d, l, s, x = at(g); a, b = pull(g); t, u = sew(g); k, u_, v_ = tape(g); y = .0030 * fbm(p * V(34, 34, 16) + 3, 4) + .0020 * a + .0018 * b - .0016 * u + .0008 * t - .0006 * cr(g) + .00012 * rip(g); return y * (1 - .75 * k) + k * (.0008 + .0009 * step(.05, .0, np.abs(noise(np.stack([u_ * 20, v_ * 150, 0 * u_], -1)) - .5)))
    return c, h
def slider_(k, metal='teeth', cord='cord', plate=None, out=.046):
    """Along z, on the teeth at y = 0: the body with its bridge, the flat tab, a cord with a knot in it."""
    k.loft([[V(x * w_, y, z) for x, y in ((-.0078, -.0022), (.0078, -.0022), (.0084, -.0010), (.0084, .0010), (.0062, .0014), (.0062, .0040), (.0084, .0044), (.0084, .0066), (.0070, .0084), (-.0070, .0084), (-.0084, .0066), (-.0084, .0044), (-.0062, .0040), (-.0062, .0014), (-.0084, .0010), (-.0084, -.0010))] for z, w_ in ((-.0112, .62), (-.0095, .78), (-.004, 1.), (.004, 1.06), (.0095, .98), (.0112, .86))], metal, (True, True), 35)
    k.tube(curve([V(0, .0080, -.0066), V(0, .0118, -.0056), V(0, .0136, -.0010), V(0, .0136, .0030), V(0, .0112, .0072), V(0, .0080, .0080)], 3), .0014, metal, 6, True, 70, (1, 0, 0), 1.5)
    P = lambda s_: [V(x * s_, 0, z) for x, z in [(.0035 * np.cos(a), .0035 * np.sin(a) - .001) for a in np.linspace(np.pi, 2 * np.pi, 7)] + [(.0062, .010), (.0066, out - .008), (.0050, out - .002), (.0, out), (-.0050, out - .002), (-.0066, out - .008), (-.0062, .010)]]
    with k.at(T(0, .0128, .0030) @ R('x', .10)): k.loft([[q + V(0, y, 0) for q in P(s_)][::-1] for y, s_ in ((-.0011, .86), (-.0006, 1.), (.0006, 1.), (.0011, .86))], plate or metal, (True, True), 40, grain=2)
    k.tube(curve([V(-.0012, .0186, out - .004), V(-.003, .0200, out + .006), V(-.002, .0185, out + .018), V(.0, .0175, out + .026)], 3), .0014, cord, 6); k.tube(curve([V(.0012, .0150, out - .004), V(.003, .0178, out + .006), V(.002, .0180, out + .018), V(.0, .0175, out + .026)], 3), .0014, cord, 6)
    v, t = ball(.0042, 8, 5); k.add(v * V(1, .92, 1.25) + V(0, .0178, out + .028), t, cord, 60); k.tube([V(.0008, .0178, out + .032), V(.002, .0172, out + .040), V(.0005, .0165, out + .047)], [.0015, .0016, .0021], cord, 6)

def bag():
    k = Shop(); M = k.mats; n, m = 118, 24; Z = np.concatenate([np.linspace(-.10, -.80, 62)[:-1], np.linspace(-.80, -1.58, n - 61)]); A = np.linspace(0, 1, m) ** 1.12; nav = (.150, .200, .165); M['nylon'] = quilt(nav); M['tag'] = textile((.032, .034, .032), .0010, .2, .85, .8)
    def patch(d, W_, H_):
        d.rounded_rectangle((0, 0, W_, H_), W_ * .03, fill=(30, 32, 30, 255)); d.rounded_rectangle((W_ * .025, H_ * .05, W_ * .975, H_ * .95), W_ * .02, outline=(196, 178, 132, 255), width=int(H_ * .022)); g_ = (206, 192, 150, 255)
        d.polygon([(W_ * .08, H_ * .56), (W_ * .17, H_ * .20), (W_ * .215, H_ * .36), (W_ * .245, H_ * .28), (W_ * .32, H_ * .56)], fill=(196, 112, 38, 255)); block(d, (W_ * .65, H_ * .27), 'NIGHTFELL', H_ * .17, g_, 1.1, 1.); block(d, (W_ * .65, H_ * .49), 'DOWN 20', H_ * .11, g_, .9, 1.1); [block(d, (W_ * .08, H_ * y), t, H_ * .070, (170, 160, 130, 255), .8, 1.1, 1.9, 'l') for y, t in ((.71, 'REGULAR 6 FT.  RIGHT ZIP'), (.84, 'DRY COMPLETELY BEFORE STORING'))]
    e_ = .004; u0, z_ = .43, -.178; c_ = bag_point(1, z_, u0); dz = bag_point(1, z_ - e_, u0) - bag_point(1, z_ + e_, u0); da = bag_point(1, z_, u0 + e_) - bag_point(1, z_, u0 - e_); da = da / np.linalg.norm(da); up_ = dz - da * (dz @ da); up_ /= np.linalg.norm(up_); L_ = np.eye(4); L_[:3, 0], L_[:3, 1], L_[:3, 2], L_[:3, 3] = da, up_, np.cross(da, up_), c_
    with k.node('bag'):
        for sd in (-1, 1): k.grid(bag_point(sd, Z[:, None], A[None, :]), 'nylon', 60, flip=sd > 0, grain=2); q = k.parts[-1]
        for sd in (-1, 1):                                                                                     # the lining, where you can see into it
            ZL = np.linspace(-.10, -.86, 40)
            with k.fine(.6): k.grid(bag_point(sd, ZL[:, None], np.linspace(0, .62, 11)[None, :], .020), 'lining', 60, flip=sd < 0, grain=2)
            a_ = np.linspace(0, 1, 26); rim = bag_point(sd, np.full(26, -.10), a_) + V(0, -.004, .004); w_ = .0125 * (.35 + .65 * step(0, .10, a_)) * (1 + .07 * np.sin(a_ * 70 + sd) + .05 * np.sin(a_ * 31)); spun(rim, w_, k, 'hem', 9); k.tube([p + V(0, .013, .006) for p in rim], .0022, 'cord', 5, True)
            top = lambda z, x: float(np.interp(-z, -tz, ty)); tz = np.linspace(0, -.9, 400); ty = bag_point(sd, tz, np.zeros(400))[:, 1] + .0035
            zt = np.linspace(ZIP[0], ZIP[1] - .012, 90); C_ = np.array([V(0, top(z, 0), z) for z in zt]); f_ = np.gradient(C_, axis=0); N_ = np.cross(np.tile(V(1, 0, 0), (len(zt), 1)), f_); N_ *= np.sign(N_[:, 1:2]); N_ /= np.linalg.norm(N_, axis=1, keepdims=True)
            cl = bag_point(sd, Z[:62, None], A[None, :]); over_ = lambda x: np.interp(-zt, -Z[:62], [np.interp(x, np.abs(r_[:, 0]), r_[:, 1]) for r_ in cl])                      # the tape lies on the cloth, and the cloth rises on both sides of it
            tp = [(x, over_(x), dy) for x, dy in ((.0034, .0012), (.0060, .0018), (.0095, .0014), (.0128, .0008), (.0155, .0002), (.0180, -.0008))]
            k.grid([[V(sd * x, max(C_[i, 1], y_[i] + .0030) if x < .01 else y_[i] + .0030, zt[i]) + N_[i] * dy for x, y_, dy in tp] for i in range(len(zt))], 'tape', 40, flip=sd > 0, grain=1)
            for i in range(126): z = ZIP[0] - i * .00500 - (.0025 if sd > 0 else 0); y_ = top(z, 0) + .0016; k.box((sd * .0040, y_, z), (.0052, .0030, .0026), 'teeth', 0, 0); k.box((sd * .0004, y_ + .0002, z), (.0034, .0040, .0031), 'teeth', 0, 0)
        for z, w_, l_ in ((ZIP[1] - .015, .034, .016),):                                                                                                                                    # where the zipper ends it is sewn over
            for sd in (-1, 1): q = [[V(sd * x, float(np.interp(-(z + b), -tz, ty)) + .0030 - .35 * max(0, x - .010) ** 1.3, z + b) for x in np.linspace(.0008, w_ / 2, 5)] for b in np.linspace(l_ / 2, -l_ / 2, 5)]; k.grid(q, 'hem', 60, flip=sd > 0, grain=2)
        on = lambda u, v: bag_point(1, z_ + v, u0 + u / float(np.linalg.norm(bag_point(1, z_, u0 + .5 * e_) - bag_point(1, z_, u0 - .5 * e_)) / e_)) + L_[:3, 2] * .0014                                              # its label, sewn on
        with k.fine(2.2), k.at(T()): k.grid([[on(u, v) for u in np.linspace(-.0375, .0375, 7)] for v in np.linspace(-.024, .024, 5)], k.on('tag', P_(art(1000, 640, patch), .075, .048, L_, age=.10, deep=.03, rough=.8)), 60, grain=2); e4 = [on(u, -.024) for u in np.linspace(-.0375, .0375, 7)] + [on(.0375, v) for v in np.linspace(-.024, .024, 5)] + [on(u, .024) for u in np.linspace(.0375, -.0375, 7)] + [on(-.0375, v) for v in np.linspace(.024, -.024, 5)]; k.grid([[q, q - L_[:3, 2] * .0022] for q in e4], 'tag', 40)
        # the cord that pulls the top shut, and what holds it
        g_ = bag_point(1, -.10, .20) + V(0, .010, .012); E_ = [bag_point(1, -.10, .16) + V(0, .008, .010), g_ + V(.002, .004, .006), g_ + V(.006, -.004, .017), g_ + V(.007, -.024, .021), g_ + V(.010, -.046, .020), g_ + V(.004, -.062, .018)]; k.tube(curve(E_, 4), .0021, 'cord', 6); k.tube([q + V(.0045, .001, .001) for q in curve(E_[1:-1], 4)], .0021, 'cord', 6)
        with k.at(look(g_ + V(.0085, -.020, .0205), V(.10, -1, .02))): k.loft([[V(r * 1.25 * np.cos(a), r * np.sin(a), z) for a in np.arange(12) / 12 * tau] for z, r in ((-.0115, .0050), (-.0105, .0064), (-.002, .0068), (.0105, .0064), (.0115, .0050))], 'black', (True, True), 45); k.rod((0, 0, -.0105), (0, 0, -.0165), .0040, 'black', 10); k.box((0, .0066, .002), (.006, .0016, .010), 'black', .0006, 2)
    k.pivot['slider'] = V(0, 0, 0)
    with k.node('slider'), k.fine(1.5): slider_(k, 'slide', 'cord')
    zs = np.linspace(.08, -1.02, 600); ln = np.r_[0, np.cumsum(np.hypot(np.diff(zs), np.diff(you_t(zs))))]; D_ = lambda z: np.interp(-np.asarray(z), -zs, ln); Z_ = lambda d: np.interp(d, ln, zs)                       # how far down the front of you a place is, and the other way round
    with k.node('you'):
        def row(z, out, m=41):                                                                                 # a shirt that has been slept in, and what is under it
            a = np.linspace(-np.pi / 2, np.pi / 2, m); w, t = float(you_w(z)) + out, float(you_t(z)) + out; x = w * np.sin(a) * np.maximum(np.abs(np.sin(a)), 1e-3) ** -.12; y = t * np.maximum(np.cos(a), 0) ** .60 - .045 * step(-.40, -.66, z) * np.exp(-(w * np.sin(a) / .05) ** 2); p = np.stack([x, y, np.full(m, z)], -1)
            f = fbm(p * V(9, 9, 24) + V(2 * z, 0, 0), 3) - .42; g = np.sin(z * 62 + 9 * x + 5 * noise(p * 6)) * np.exp(-((z + .24) / .13) ** 2); k_ = (.011 * f + .0045 * g) if out else (.008 * f + .004 * np.sin(z * 40 - 12 * np.abs(x)) * np.exp(-((z + .47) / .08) ** 2)); p[:, 1] += k_ * np.maximum(np.cos(a), 0) ** .3; p[:, 0] += k_ * np.sin(a); return p
        S_ = [row(z, .0065) for z in Z_(np.linspace(D_(.035), D_(-.405), 78))]; low = S_[-1].copy(); low[:, 2] += .010 * np.sin(np.linspace(0, 9, 41)) + .006 * np.sin(np.linspace(0, 31, 41)); S_[-1] = low; under_ = low.copy(); under_[:, 1] -= .007; under_[:, 2] += .004
        hem_ = lambda q, y, z: np.stack([q[:, 0] * 1.04, np.minimum(q[:, 1], y), np.full(len(q), z)], -1); up_ = row(.070, .0065); S_ = [hem_(up_, 0., .175), hem_(up_, .30, .160), hem_(up_, .52, .120), up_, row(.052, .0065)] + S_                     # round the shoulders and down your back, so that it does not end where you can see it
        with k.fine(1.15): k.grid(S_ + [under_], 'shirt', 60, flip=True, grain=2)
        with k.fine(.6): k.grid([row(z, 0.) for z in np.linspace(-.385, -1.0, 60)], 'pants', 60, flip=True, grain=2)
        def on_(x, z, up=0.): r_ = row(z, .0065, 161); i = np.argsort(r_[:, 0]); return V(x, float(np.interp(x, r_[i, 0], r_[i, 1])) + up, z)
        def knob(q, r=1.):                                                                                      # sewn on with a cross of thread
            f = on_(q[0], q[2] - .012) - on_(q[0], q[2] + .012); s_ = on_(q[0] + .012, q[2]) - on_(q[0] - .012, q[2]); u = np.cross(s_, f); u /= np.linalg.norm(u)
            with k.at(look(q, u, (0, 0, 1)) @ R('x', HP_)): k.lathe([(.0, .0026), (.0030, .0024), (.0038, .0032), (.0050, .0032), (.0056, .0022), (.0056, .0008), (.0046, .0), (.0, .0)], 'button', 14); [k.tube([V(-s * .0016, .0024, -.0016), V(0, .0034, 0), V(s * .0016, .0024, .0016)], .0005, 'thread', 4) for s in (-1, 1)]
        d0 = float(D_(.012)); by = lambda x, d, up=0.: on_(x, float(Z_(d0 + d)), up); lay = lambda x, d, up: by(x, d) + (lambda n: n * up / np.linalg.norm(n))(np.cross(by(x, d - .010) - by(x, d + .010), by(x + .008, d) - by(x - .008, d)))
        for d in (.045, .135, .225, .315, .405): knob(lay(0, d, .0008))
        low_ = lambda x: .205 - .014 * abs((x + .103) / .047) ** 1.5
        def sewn(f, nu, nt, mt, flip=True):
            """A piece sewn on: f(u, t) says x, how far down and how far off the shirt. Its edges go down to the shirt."""
            G = [[f(u, t) for u in np.linspace(0, 1, nu)] for t in np.linspace(0, 1, nt)]; P, Q = [[[lay(x, d, e if o else -.003) for x, d, e in r_] for r_ in G] for o in (1, 0)]; k.grid(P, mt, 60, flip=flip, grain=2); edge = lambda A: list(A[0]) + [q[-1] for q in A[1:-1]] + list(A[-1][::-1]) + [q[0] for q in A[-2::-1]]
            k.grid([[p, q] for p, q in zip(edge(P), edge(Q))], mt, 40, flip=not flip)
        sewn(lambda u, t: (lerp(-.150, -.056, u), lerp(.098, low_(lerp(-.150, -.056, u)), t), .0014 + .0040 * np.sin(np.pi * clamp(t * .9 + .08, 0, 1)) ** .5 + .0030 * np.sin(np.pi * t) * np.sin(np.pi * u)), 10, 11, 'pocket')
        sewn(lambda u, t: (lerp(-.151, -.055, u), lerp(.084, .122 + .011 * (1 - abs(u * 2 - 1)), t), -.002 + .0086 * min(t * 4, 1) + .0024 * t + .002 * np.sin(u * 11.7) * t), 10, 5, 'flap'); knob(lay(-.103, .121, .0100))
        for s in (-1, 1): sewn(lambda u, t: (s * lerp(lerp(.016, .056, t), lerp(.098, .072, t), u), lerp(-.018 + .010 * u, .062 - .006 * u, t), -.002 + (.0100 + .0050 * np.sin(np.pi * min(t * .8 + .1, 1)) - .0020 * t) * min(t * 4, 1)), 9, 9, 'flap', s > 0)                                                                     # its collar
    def flannel(at=(0, 0), hem=None, placket=False):                                                             # red and black checks, washed out, brushed soft, gone thin where it bends
        def pil(p): return fbm(p * 620, 2)
        def flat_(p): return np.stack([np.sign(p[:, 0]) * (np.abs(p[:, 0]) + np.maximum(you_t(p[:, 2]) - p[:, 1], 0)), 0 * p[:, 1], -D_(p[:, 2])], -1)                                                     # the cloth laid out flat
        def look_(g):
            p = flat_(g.w) + V(at[0], 0, at[1]); C = np.tile(V(.300, .052, .036), (len(p), 1)); chk = lambda t, w, o: (step(w + .002, w - .002, np.abs((t + o) % .060 - .030)))[:, None]; tw = (.82 + .18 * np.sin((p[:, 0] + p[:, 2]) / .0026 * tau))[:, None]; C = C * (1 - .62 * chk(p[:, 2], .0135, 0) * tw) * (1 - .62 * chk(p[:, 0], .0135, .030) * tw); C = mix(C, V(.42, .36, .26), (chk(p[:, 2], .0014, .021) * .5)[:, 0]); C = mix(C, V(.42, .36, .26), (chk(p[:, 0], .0014, .051) * .5)[:, 0]); C = C * (.70 + .46 * fbm(p * 13, 4) + .26 * (pil(p) - .4))[:, None]; C = mix(C, C * 1.35 + .02, step(.60, .74, fbm(p * 9 + 4, 4)) * .5)
            C = mix(C, V(.42, .36, .30), step(.735, .77, fbm(p * 190 + 7, 2)) * .45); return C
        def e_(g): x = np.abs(g.w[:, 0]); d = [np.abs(x - .0118)] if placket else []; d += [np.abs(g.half[:, 0] - np.abs(g.q[:, 0]) - .0045), np.abs(g.half[:, 2] - np.abs(g.q[:, 2]) - .0045)] if hem else []; d = np.min(d, 0) if d else np.full(len(x), 9.); return step(.0013, .0004, d) * step(.38, .26, np.abs(frac((D_(g.w[:, 2]) + np.abs(g.w[:, 0]) - g.w[:, 1] * (np.abs(g.w[:, 0]) > .05)) / .0042) - .5)), step(.004, .0004, d)
        def c(g): p = g.w; C = look_(g); t, s_ = e_(g); C = mix(C, C * .55, s_ * .6); C = mix(C, V(.34, .10, .07), t); C = mix(C, C * .50, step(.0024, .0004, np.abs(np.abs(p[:, 0]) - .0150)) * placket); C, r = _grime(g, C, np.full(len(p), .96), .5); return C, r, np.zeros(len(p))
        return c, lambda g: .0030 * fbm(g.w * V(20, 30, 38) + 2, 3) + .0011 * folds(g.w * V(20, 26, 34) + .5 * noise(g.w * 9)[:, None]) + .00034 * pil(g.w) + (.0010 * step(.0154, .0142, np.abs(g.w[:, 0])) if placket else 0) + .0004 * e_(g)[0] - .0006 * e_(g)[1]
    M.update(lining=cloth_((.33, .20, .095), dirt=.35), hem=stitched(textile((.050, .056, .050), .0016, .5, .95, .9), (-.004, .004), .0050, (.17, .18, .16)), cord=(lambda b: (lambda g: (b[0](g)[0] * (.72 + .28 * np.sin((g.q[:, 2] + .5 * g.q[:, 0]) / .0030 * tau))[:, None], *b[0](g)[1:]), b[1]))(cloth((.46, .28, .07), 900.)), tape=stitched(textile((.040, .042, .042), .0012, .2, .92, .8), (-.0118, .0118), .0046, (.115, .125, .115)), teeth=iron((.42, .37, .24), .10), slide=scored(flat((.40, .37, .28), .36, .45, .9), .5, .8), shirt=flannel(placket=True), pocket=flannel((.021, .013), True), flap=flannel((.021, .013), True), pants=textile((.120, .118, .098), .0022, .7, .95), button=plastic((.40, .36, .28), .30, .4, .4, .8, .4), thread=flat((.30, .09, .06), .9), black=plastic((.030, .031, .032), .45, .5, .5, .9, 0))
    k.bake('camp_bag', 2048, None, 40, .016, keep=('bag', 'you', 'slider'), eyes=[(0, .80, 0), (.2, .85, -.2), (-.2, .85, -.2)])

# ------------------------------------------------------------------------------------------------ the rest
def buckle(k, w=.026, mat='black'):
    """A side release buckle, w across, flat in x and y, looking out along z: the strap runs along x."""
    k.box((0, 0, .0030), (.030, w, .0060), mat, .0018, 0); k.box((.021, 0, .0028), (.014, w * .78, .0046), mat, .0014, 0); [k.box((.004, s * w * .47, .0030), (.013, .0030, .0040), mat, .0010, 0) for s in (-1, 1)]; k.box((-.0195, 0, .0028), (.010, w * 1.02, .0040), mat, .0012, 1); [k.box((-.0200, 0, .0052), (.0024, w * .80, .0012), mat, .0004, 1)]
def hook_(k, c, s, ax, side, mat, r=.0026, gate='steel'):
    """A small climber's hook: a round-cornered ring with a gate in one side. s: half as long, half as wide."""
    a_ = V(*ax) / np.linalg.norm(ax); b_ = V(*side) / np.linalg.norm(side); Q = [(s[0] * np.sign(np.cos(t)) * np.abs(np.cos(t)) ** .72, s[1] * np.sign(np.sin(t)) * np.abs(np.sin(t)) ** .72 * (1 - .16 * np.cos(t))) for t in np.linspace(0, tau, 23)[:-1]]; q = [V(*c) + a_ * u + b_ * v for u, v in Q]; w = np.cross(a_, b_)
    i0 = [i for i, (u, v) in enumerate(Q) if v > 0 and abs(u) < s[0] * .62]; k.tube([q[i] for i in range(max(i0) + 1, 22)] + [q[i] for i in range(0, min(i0))], r, mat, 8, True, 70, w); k.rod(q[min(i0) - 1], q[max(i0) + 1], r * .72, gate, 8); k.rod(q[max(i0) + 1] - w * r * 1.1, q[max(i0) + 1] + w * r * 1.1, r * .5, gate, 6)

def diag(sx, sz, s): return V(sx * W * s, float(rise(s)) - .013, ZC + sz * D * s)
def tent():
    k = Shop(); M = k.mats; k._node = 'tent'; ss = np.linspace(0, 1, 26) ** .85; rs = np.random.RandomState(8)
    M.update(pole=scored(flat((.062, .064, .068), .34, .5, .5), .35, .30), ferrule=scored(iron((.42, .42, .41), .06), .6, .7), web=textile((.050, .052, .050), .0014, .3, .95, .9), seam=stitched(textile((.24, .165, .085), .0011, .5, .9, .8), (-.0085, .0085), .0048, (.40, .31, .19)), sleeve=stitched(textile((.215, .150, .080), .0011, 1.2, .85, .9), (0.,), .0048, (.40, .31, .19)), hub=plastic((.045, .045, .048), .5, .6, .8, 1., 0), zip=zipper(.0052, .0040, (.46, .44, .40), (.040, .042, .042), (.0105,), .2), teeth=scored(flat((.40, .37, .28), .36, .45, .9), .5, .8), edge=stitched(textile((.052, .056, .050), .0014, .4, .95, 1.2), (-.0045, .0045), .0048, (.150, .160, .140)))
    M['cord'] = (lambda b: (lambda g: (b[0](g)[0] * (.70 + .30 * np.sin((g.q[:, 2] + .5 * g.q[:, 0]) / .0032 * tau))[:, None], *b[0](g)[1:]), b[1]))(cloth((.46, .28, .07), 900.)); M['steel'] = scored(iron((.46, .46, .45), .10), .5, .7); M['black'] = plastic((.030, .031, .032), .45, .6, .6, 1., 0); M['white'] = flat((.70, .68, .62), .5)
    with k.fine(.8):
        for sx, sz in ((-1, -1), (1, -1)):
            line = [diag(sx, sz, s) for s in ss[::-1]] + [diag(-sx, -sz, s) for s in ss[1:]]; up = -.012 if sx < 0 else 0; line = [p + V(0, up * np.exp(-((p[0]) / .05) ** 2), 0) for p in line]; spun(line, .0056, k, 'pole', 8)['den'] *= .7
            for i in range(4, len(line) - 3, 6): a, b = line[i], line[i + 1]; f = (b - a) / np.linalg.norm(b - a); k.tube([a - f * .024, a - f * .0232, a + f * .0232, a + f * .024], [.0056, .0071, .0071, .0056], 'ferrule', 8, True, 50)
            for q in (1, -1):
                D_ = lambda s: diag(sx * q, sz * q, s); out_ = lambda s: V(sx * q * .55, .6, sz * q * .55) / np.linalg.norm(V(.55, .6, .55))
                for s in (.22, .40, .92):                                                                       # hooks that hold the cloth to the pole, on a tab of webbing
                    p = D_(s); t_ = D_(s + .01) - p; t_ /= np.linalg.norm(t_); n = out_(s); n = n - t_ * (n @ t_); n /= np.linalg.norm(n); u = np.cross(t_, n); ring = [(r_ * np.cos(a), r_ * np.sin(a)) for r_, A_ in ((.0098, np.linspace(-.9 * np.pi - .35, -.1 * np.pi + .35 + np.pi, 9)), (.0064, np.linspace(-.1 * np.pi + .35 + np.pi, -.9 * np.pi - .35, 9))) for a in A_]
                    k.loft([[p + t_ * h_ + u * x_ + n * (y_ + .0005) for x_, y_ in ring] for h_ in (-.0085, .0085)], 'hub', (True, True), 45); k.box(p + n * .0112, (.0135, .0030, .0170), 'hub', .0008, 2, np.block([[np.stack([u, n, t_], 1), np.zeros((3, 1))], [np.zeros((1, 3)), np.ones((1, 1))]]))
                S_ = np.linspace(.50, .85, 15); C_ = [D_(s) + out_(s) * (.0022 + .0014 * np.sin(i * 1.9)) for i, s in enumerate(S_)]; r_ = [.0098 + .0016 * np.sin(i * 2.3 + sx) + .0010 * np.sin(i * 4.1) for i in range(15)]; r_[0] = r_[-1] = .0118; spun(C_, r_, k, 'sleeve', 9, 1., out_(.7), False)                # the sleeve it runs through
                for e in (0, -1): k.tube([C_[e] - (C_[e] - C_[e + (1 if e == 0 else -1)]) * .10 * j for j in (-1, 1)], .0124, 'web', 9, False, 60, out_(.7))
        for sx in (-1, 1):                                                                                     # tape over the seams
            for sz in (-1, 1): S_ = np.linspace(.03, 1, 30); C_ = np.array([diag(sx, sz, s) + V(0, .0085, 0) for s in S_]); f_ = np.gradient(C_, axis=0); sd = V(sx * D, 0, -sz * W) / np.hypot(W, D); N_ = np.cross(f_, sd); N_ = N_ * np.sign(-N_[:, 1:2] + 1e-9); N_ /= np.linalg.norm(N_, axis=1)[:, None]; ribbon(k, C_, N_, [(-.014, -.0006), (-.0125, .0006), (0, .0010), (.0125, .0006), (.014, -.0006)], 'seam')['stay'] = 1
        for side in range(4):                                                                                  # the seam along the floor, folded over and sewn twice
            C_ = np.array([skin(side, .992, v) * V(1, 0, 1) + V(0, .0135, 0) for v in np.linspace(-1, 1, 26)]); inw = [V(0, 0, 1), V(0, 0, -1), V(1, 0, 0), V(-1, 0, 0)][side]; ribbon(k, C_ + inw * .002, inw + V(0, .25, 0), [(x, .0030 * (1 - (x / .0115) ** 2) + .0006 * np.sin(x * 900)) for x in np.linspace(-.0115, .0115, 6)], 'edge')
            k.tube([q + V(0, -.0125, 0) + inw * .001 for q in C_[::3]], .0045, 'web', 5, False); k.parts[-1]['den'] *= .4
        for sx in (-1, 1):                                                                                     # in the corners: a patch, an eyelet, the end of the pole in it
            for sz in (-1, 1):
                c = V(sx * W, .004, ZC + sz * D); a_, b_ = V(-sx, 0, 0), V(0, 0, -sz); P = [[c + a_ * (.012 + .085 * r_ * np.cos(t)) + b_ * (.012 + .085 * r_ * np.sin(t)) + V(0, .0015 + .002 * np.sin(t * 5 + r_ * 3) * r_, 0) for t in np.linspace(0, HP_, 8)] for r_ in (.02, .5, .94, 1.)]; P[-1] = [q - V(0, .004, 0) for q in P[-1]]; k.grid(P, 'web', 60); q = k.parts[-1]; q['t'] = q['t'] if np.cross(q['v'][q['t'][:, 1]] - q['v'][q['t'][:, 0]], q['v'][q['t'][:, 2]] - q['v'][q['t'][:, 0]])[:, 1].sum() > 0 else q['t'][:, ::-1]
                with k.at(T(*(c + (a_ + b_) * .030 + V(0, .003, 0)))): k.lathe([(.0066, .0002), (.0072, .0026), (.0092, .0030), (.0108, .0018), (.0114, .0)], 'ferrule', 16)
        with k.at(T(0, TALL - .014, ZC)):                                                                      # where the poles cross
            k.lathe([(.0, .0125), (.012, .0120), (.021, .0100), (.0245, .0070), (.0250, -.008), (.0225, -.0130), (.0140, -.0150), (.0110, -.0150), (.0100, -.0128), (.0, -.0128)], 'hub', 22)
            for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1)): f = V(sx * W, -.06, sz * D); f /= np.linalg.norm(f); k.tube([f * .016 - V(0, .001, 0), f * .046 - V(0, .001, 0), f * .049 - V(0, .001, 0)], [.0092, .0088, .0070], 'hub', 10, True, 50)
            k.tube([V(.0085 * np.cos(a), -.0205 + .0085 * np.sin(a), 0) for a in np.linspace(0, tau, 17)[:-1]], .0015, 'steel', 6, closed=True)
    # the zipper round the door
    x = lambda t: .56 * np.sign(np.cos(t)) * np.abs(np.cos(t)) ** (2 / 3); y = lambda t: .055 + .90 * np.abs(np.sin(t)) ** (2 / 3); arch = np.array([front(x(t), y(t)) for t in np.linspace(0, np.pi, 420)]); low = np.array([front(q, .055) for q in np.linspace(.555, -.555, 60)])
    def facing_(L, n):                                                                                          # even steps, and which way is into the tent there
        a = np.r_[0, np.cumsum(np.linalg.norm(np.diff(L, axis=0), axis=1))]; u = np.linspace(0, a[-1], n); L = np.stack([np.interp(u, a, L[:, i]) for i in range(3)], 1); e = .004; N = []
        for p in L: d1 = front(p[0] + e, p[1]) - front(p[0] - e, p[1]); d2 = front(p[0], p[1] + e) - front(p[0], p[1] - e); m_ = np.cross(d1, d2); N.append(m_ * np.sign(m_[2]) / np.linalg.norm(m_))
        return L, np.array(N)
    with k.fine(1.35):
        for l_, n_, w_ in ((arch, 112, 0), (low, 28, 0)): L, N = facing_(l_, n_); ribbon(k, L + N * .0045, N, [(q, h_) for q, h_ in ((-.0165, -.0014), (-.0150, .0006), (-.0050, .0008), (-.0040, .0026), (.0040, .0026), (.0050, .0008), (.0150, .0006), (.0165, -.0014))], 'zip', 50)
        L, N = facing_(arch, 112)
        for s in (-1, 1): k.box(front(s * .557, .060) + V(0, 0, .0050), (.044, .038, .0030), 'web', .0010, 1)
        for i, o in ((105, 1), (6, -1)): f = (L[i + 1] - L[i - 1]) * o; f /= np.linalg.norm(f); m_ = look(L[i] + N[i] * .0060, f, N[i]); k._m, was = m_, k._m; slider_(k, 'teeth', 'cord', out=.040); k._m = was
    # a bare ring under the crossing, and the lantern on a loop that is sewn to the roof beside it (LANTERN in tent.gd)
    top = V(0, TALL - .0430, ZC); hang = V(-.31, .895, -.52); k.tube([top + V(0, -.0085 + .0075 * np.cos(a), .0075 * np.sin(a)) for a in np.linspace(0, tau, 15)[:-1]], .0013, 'steel', 6, closed=True)
    q_ = skin(2, .474, .07); d_ = skin(2, .484, .07) - skin(2, .464, .07); d_ /= np.linalg.norm(d_); n_ = V(-d_[1], d_[0], 0); n_ = n_ / np.linalg.norm(n_) * (1 if n_[1] < 0 else -1)
    ribbon(k, [q_ + d_ * t_ + n_ * (.0022 - .0010 * abs(t_ / .019) ** 4) for t_ in np.linspace(-.019, .019, 9)], n_, [(x, .0010 * (1 - (x / .0125) ** 4)) for x in np.linspace(-.0125, .0125, 7)], 'edge', 50)
    low_ = hang + V(0, .0305, 0); ends = [q_ + d_ * t_ + n_ * .0030 for t_ in (-.0085, .0085)]; spun(curve([ends[0], ends[0] * .75 + low_ * .25 + V(.0030, -.0030, .0004), low_ + V(.0052, .0070, .0003), low_, low_ + V(-.0052, .0070, -.0003), ends[1] * .75 + low_ * .25 + V(-.0010, -.0035, -.0004), ends[1]], 4), .0018, k, 'cord', 7)
    v, t = ball(.0034, 8, 5); [k.add(v * V(1.2, .8, 1.2) + e, t, 'cord', 60) for e in ends]
    k.tube([hang + V(0, .028 + .0055 * np.cos(a), .0055 * np.sin(a)) for a in np.linspace(-.4, 3.9, 11)] + [hang + V(0, .012, -.0005)] + [hang + V(0, .0030 - .0060 * np.cos(a), .0060 * np.sin(a)) for a in np.linspace(-2.3, 1.9, 10)], .0014, 'steel', 6, True, 70, (1, 0, 0))
    k.pivot['lantern'] = hang; k.pivot['glass'] = hang
    M['red'] = coated((.330, .046, .030), iron((.30, .28, .25), .55), .34, (.44, .40, .33), .30, .4, dirt=1., size=.45)
    def face(d, W_, H_):
        c_ = (226, 212, 176, 255); block(d, (W_ / 2, H_ * .30), 'CAMPLIGHT', H_ * .27, c_, 1.05, 1.05); d.line((W_ * .16, H_ * .53, W_ * .84, H_ * .53), fill=c_, width=int(H_ * .035)); block(d, (W_ / 2, H_ * .74), 'MODEL 6   4 D-CELL', H_ * .15, c_, .85, 1.1)
    def cloudy(g):                                                                                              # frosted in ribs, yellow where the bulb was, with what crawled in at the bottom
        p = g.w; a = np.arctan2(p[:, 0] - hang[0], p[:, 2] - hang[2]); y_ = p[:, 1] - hang[1]; C = V(.78, .74, .62) * (.88 + .20 * fbm(p * 30, 3))[:, None] * (.90 + .10 * np.cos(a * 36))[:, None]; C = mix(C, V(.62, .46, .24), step(-.092, -.076, y_) * .45); C = mix(C, V(.16, .12, .075), clamp(step(-.122, -.136, y_ + .008 * (noise(p * 90) - .5)) * .8 + step(.66, .72, noise(p * V(210, 260, 210))) * step(-.105, -.132, y_) * .9, 0, 1)); s_ = step(.018, .004, np.abs(noise(p * 34 + 3) - .5)) * step(.52, .6, fbm(p * 21, 2)); return mix(C, C * .6, s_ * .4), .42 + .2 * fbm(p * 60, 2), np.zeros(len(p))
    M['frost'] = (cloudy, lambda g: .0010 * np.cos(np.arctan2(g.w[:, 0] - hang[0], g.w[:, 2] - hang[2]) * 36))
    with k.node('lantern'), k.at(T(*hang)), k.fine(1.8):
        k.tube(curve([V(-.0445, -.0690, 0), V(-.0450, -.0560, 0), V(-.0420, -.0360, 0), V(-.0300, -.0140, 0), V(-.0110, -.0035, 0), V(0, -.0020, 0), V(.0110, -.0035, 0), V(.0300, -.0140, 0), V(.0420, -.0360, 0), V(.0450, -.0560, 0), V(.0445, -.0690, 0)], 3), .0016, 'steel', 7, True, 70, (0, 0, 1)); k.tube([V(-.0085, -.0052, 0), V(-.004, -.0032, 0), V(.004, -.0032, 0), V(.0085, -.0052, 0)], .0030, 'black', 8, True, 60, (0, 0, 1))
        for s in (-1, 1): k.rod((s * .0385, -.0672, 0), (s * .0468, -.0672, 0), .0030, 'steel', 9); k.box((s * .0415, -.0665, 0), (.0040, .0100, .0110), 'red', .0010, 1); k.tube([V(s * .0452, -.0672 + .0032 * np.cos(a), .0032 * np.sin(a)) for a in np.linspace(0, tau, 10)[:-1]], .0014, 'steel', 6, closed=True)
        k.lathe([(.0, -.0410), (.0060, -.0412), (.0090, -.0422), (.0105, -.0440), (.0105, -.0466), (.0180, -.0482), (.0195, -.0488), (.0195, -.0502), (.0310, -.0540), (.0400, -.0598), (.0428, -.0630), (.0436, -.0660), (.0434, -.0700), (.0420, -.0712), (.0405, -.0700), (.0398, -.0670), (.0, -.0655)], 'red', 40)
        for a in np.arange(12) / 12 * tau:                                                                      # where the heat goes
            with k.at(R('y', a) @ T(0, -.0514, .0245) @ R('x', .33)): k.box((0, .0006, 0), (.0044, .0016, .0095), 'black', .0007, 2)
        with k.at(T()): k.lathe([(.0310, -.0705), (.0352, -.0715), (.0358, -.0740), (.0352, -.0762), (.0338, -.0770), (.0300, -.0770)], 'steel', 32); k.lathe([(.0300, -.1338), (.0352, -.1342), (.0366, -.1362), (.0366, -.1395), (.0350, -.1405)], 'steel', 32)
        q = k.lathe([(.0330, -.1385), (.0395, -.1376), (.0418, -.1384), (.0436, -.1410), (.0438, -.1440), (.0438, -.1454), (.0446, -.1460), (.0446, -.1476), (.0437, -.1482), (.0433, -.1680), (.0422, -.1692), (.0440, -.1702), (.0440, -.1732), (.0405, -.1762), (.0372, -.1768), (.0, -.1768)], 'red', 40); decal(k, q, lambda u, v: (.0440 * np.sin(u * 1.45), -.1581 + v * .0175, .0440 * np.cos(u * 1.45)), k.on('red', P_(art(1100, 300, face), .0635, .0175, T(0, -.1581, 0), r=.0438, age=.16, deep=.004, rough=.42)), (13, 2), 3.4)
        w_ = [V(.0400 * np.cos(a), y_, .0400 * np.sin(a)) for y_ in (0,) for a in np.linspace(0, tau, 33)[:-1]]; [k.tube([q + V(0, y_, 0) for q in w_], .0012, 'steel', 5, closed=True) for y_ in (-.0905, -.1185)]
        for a in np.arange(6) / 6 * tau + .3: c_, s_ = np.cos(a), np.sin(a); k.tube([V(r_ * c_, y_, r_ * s_) for r_, y_ in ((.0385, -.0690), (.0410, -.0720), (.0412, -.0860), (.0412, -.1230), (.0408, -.1370), (.0385, -.1395))], .0014, 'steel', 6)
        with k.at(T(0, -.1768, 0)): k.lathe([(.0, .0010), (.0120, .0008), (.0150, -.0006), (.0158, -.0030), (.0158, -.0118), (.0146, -.0140), (.0118, -.0150), (.0095, -.0148), (.0088, -.0138), (.0, -.0138)], k.mat(ribbed(M['black'], 26, .0009, .45)), 30)
        k.box((0, -.1868, .0160), (.0020, .0085, .0012), 'white', .0005, 1); [k.bolt((.0290 * np.cos(a), -.1768, .0290 * np.sin(a)), (0, -1, 0), .0026, 'steel') for a in (.6, 2.7, 4.8)]
    with k.node('glass'), k.at(T(*hang)), k.fine(1.5): k.lathe([(.0300, -.0740), (.0322, -.0762), (.0338, -.0820), (.0341, -.0900), (.0341, -.1180), (.0336, -.1280), (.0318, -.1350), (.0300, -.1370)], 'frost', 36, 70)
    pack_(k); things_(k)
    k.pivot['phone'] = V(.455, .0045, -.505)
    M['screen'] = smudged((lambda g: (np.tile(V(.0075, .0080, .0095), (len(g.q), 1)), np.full(len(g.q), .06), np.zeros(len(g.q))), None), .8)
    def split(g):                                                                                               # it has been dropped before: one corner of the glass
        p = g.q; d = p[:, [0, 2]] - np.array([g.half[:, 0] * .72, g.half[:, 2] * .80]).T; r = np.hypot(*d.T); a = np.arctan2(d[:, 1], d[:, 0]) + .22 * noise(np.stack([r * 160, 0 * r, 0 * r], -1)); ray = np.min([np.abs((a - q + np.pi) % tau - np.pi) * np.maximum(r, .002) for q in (.5, 1.5, 2.45, 2.85, 3.3, 3.75, 4.3, 5.4)], 0); far = step(.055, .030, r * (1 + .9 * noise(np.stack([a * 1.3, 0 * a, 0 * a], -1)))); return np.maximum(step(.00055, .00015, ray) * far, step(.00055, .00015, np.abs(r - .0065 - .0025 * noise(np.stack([a * 2, 0 * a, 0 * a], -1)))))
    was_ = M['screen']; M['screen'] = (lambda g: (lambda q, s: (mix(q[0], (.30, .31, .32), s * .75), q[1] + .5 * s, q[2]))(was_[0](g), split(g)), lambda g: -.0004 * split(g))
    with k.node('phone'), k.at(T(*k.pivot['phone']) @ R('y', -.35)), k.fine(1.5):
        O_ = lambda i_, r=.011: rrect(.073 - i_, .150 - i_, r - i_ * .4, 5); k.loft([[V(x_, y_, z_) for x_, z_ in O_(i_)] for y_, i_ in ((-.0040, .0040), (-.0036, .0016), (-.0024, 0), (.0026, 0), (.0038, .0008), (.0043, .0024), (.0042, .0040), (.0034, .0044), (.0033, .0060))], 'black', (True, False), 45); k.grid([[V(x_, .00345, z_) for x_, z_ in O_(.0044)] for _ in (0,)] + [[V(0, .00345, 0)] * 24], 'screen', 40, True); q = k.parts[-1]; q['den'] *= 2.4; q['t'] = q['t'] if np.cross(q['v'][q['t'][:, 1]] - q['v'][q['t'][:, 0]], q['v'][q['t'][:, 2]] - q['v'][q['t'][:, 0]])[:, 1].sum() > 0 else q['t'][:, ::-1]
        k.box((0, .0035, -.0705), (.013, .0004, .0013), 'pole', .0001, 0); v, t = ball(.0016, 8, 4); k.add(v * V(1, .12, 1) + V(.0, .0035, -.0655), t, 'steel', 60); [k.box((s * .0366, .0002, z_), (.0012, .0022, l_), 'pole', .0004, 2) for s, z_, l_ in ((1, -.030, .011), (-1, -.040, .009), (-1, -.026, .009), (-1, -.055, .005))]; k.box((0, 0, .0750), (.0090, .0028, .0008), 'pole', .0003, 0); [k.rod((x_, 0, .0746), (x_, 0, .0754), .0006, 'pole', 6) for x_ in (-.020, -.017, -.014, .014, .017, .020)]
        with k.at(T(.021, -.0036, -.052) @ R('x', HP_)): k.loft([[V(x_, y_, z_) for x_, y_ in rrect(.022 - i_, .034 - i_, .006, 4)] for z_, i_ in ((-.0002, 0), (.0008, .0002), (.0011, .0010))], 'black', (False, True), 45); [k.rod((0, y_, .0006), (0, y_, .0016), .0052, 'steel', 14) or k.rod((0, y_, .0012), (0, y_, .0018), .0040, 'pole', 12) for y_ in (-.0085, .0085)]
    M['foam'] = (lambda g: (lambda p, b: (mix(V(.100, .125, .150) * (.66 + .30 * fbm(p * 10, 3) + .22 * b)[:, None], V(.135, .110, .075), step(.52, .72, fbm(p * 6 + 3, 4)) * .55), np.full(len(p), .92), np.zeros(len(p))))(g.w, .5 + .5 * np.sin(g.w[:, 0] / .030 * tau) * np.sin(g.w[:, 2] / .030 * tau)), lambda g: .0050 * (.5 + .5 * np.sin(g.w[:, 0] / .030 * tau) * np.sin(g.w[:, 2] / .030 * tau)) + .0005 * fbm(g.w * 220, 2))
    with k.node('mat'), k.fine(.30): P = [[V(x_, .008 + .004 * np.abs(np.sin(z_ * 118)) * np.abs(np.sin(x_ * 100)), z_) for x_ in np.linspace(-.31, .31, 30)] for z_ in np.linspace(.22, -1.66, 60)]; k.grid(P, 'foam', 60, flip=True); [k.box((s_ * .311, .0055, -.72), (.004, .011, 1.88), 'foam', .001, 2) for s_ in (-1, 1)]; k.box((0, .0055, -1.661), (.62, .011, .004), 'foam', .001, 0)
    k.bake('camp_tent', 2048, None, 40, .012, floor=0., eyes=[(0, .80, 0), (.25, .85, -.3), (-.25, .85, -.3), (0, .9, -.5)], loose=('phone', 'lantern'), keep=('glass', 'phone'))

def things_(k):
    """Beside you: a bottle, a phone, a mug, a book, and a yellow bag that keeps things dry."""
    M = k.mats; k._node = 'things'
    def logo(d, W_, H_):
        c_ = (222, 214, 190, 255); d.ellipse((W_ * .30, H_ * .02, W_ * .70, H_ * .46), outline=c_, width=int(W_ * .018)); d.polygon([(W_ * .345, H_ * .34), (W_ * .45, H_ * .15), (W_ * .505, H_ * .23), (W_ * .555, H_ * .17), (W_ * .655, H_ * .34)], fill=c_); [d.arc((W_ * (.36 + .07 * i), H_ * .355, W_ * (.43 + .07 * i), H_ * .395), 180 * (i % 2), 180 * (i % 2) + 180, fill=c_, width=int(W_ * .012)) for i in range(4)]; block(d, (W_ / 2, H_ * .58), 'LOST CREEK', H_ * .085, c_, 1.05, 1.); block(d, (W_ / 2, H_ * .69), 'OUTFITTERS', H_ * .052, c_, .85, 1.25); [block(d, (W_ * .5, H_ * (.80 + .07 * i)), t, H_ * .030, c_, .8, 1.1) for i, t in enumerate(('1 LITER', 'STAINLESS  HAND WASH ONLY'))]
    def round_(d, W_, H_):
        d.ellipse((0, 0, W_, H_), fill=(208, 196, 158, 255)); d.ellipse((W_ * .04, H_ * .04, W_ * .96, H_ * .96), outline=(44, 74, 52, 255), width=int(W_ * .03)); d.chord((W_ * .10, H_ * .10, W_ * .90, H_ * .90), 20, 160, fill=(58, 96, 70, 255)); d.ellipse((W_ * .54, H_ * .22, W_ * .74, H_ * .42), fill=(206, 120, 44, 255)); [d.polygon([(W_ * x_, H_ * .63), (W_ * (x_ + .025), H_ * .30), (W_ * (x_ + .05), H_ * .63)], fill=(44, 60, 40, 255)) for x_ in (.20, .29, .36)]; block(d, (W_ / 2, H_ * .70), 'CYPRESS SLOUGH', H_ * .075, (224, 214, 180, 255), .95, .9); block(d, (W_ / 2, H_ * .80), 'STATE PARK', H_ * .060, (224, 214, 180, 255), .9, 1.)
    M['sticker'] = scored(flat((.42, .40, .33), .6, 0, 1.), .4, .4); M['bare'] = scored(iron((.52, .52, .50), .06), .5, .8); M['bottle'] = coated((.070, .185, .225), M['bare'], .36, None, .42, .15, size=.55); M['cap'] = ribbed(M['black'], 36, .0011, .45); M['anod'] = scored(flat((.44, .10, .035), .30, .55, .8), .7, .7)
    with k.at(T(.47, 0, -.30)), k.fine(1.35):
        dent = lambda p: p * (1 - V(1, 0, 1) * (.085 * np.exp(-((np.arctan2(p[:, 2], p[:, 0]) - 2.5) / .34) ** 2 - ((p[:, 1] - .052) / .020) ** 2))[:, None]); dec = lambda a0, y0, w, h: lambda u, v: (.0459 * np.sin(a0 + u * w / .0455), y0 + v * h, .0459 * np.cos(a0 + u * w / .0455))
        k.lathe([(.0268, .1830), (.0272, .1790), (.0300, .1770), (.0345, .1730), (.0395, .1660), (.0432, .1590), (.0450, .1520), (.0455, .1450), (.0455, .1200), (.0455, .0900), (.0455, .0700), (.0455, .0560), (.0455, .0430), (.0455, .0300), (.0455, .0120), (.0445, .0100)], 'bottle', 34, 45, dent); b_ = k.parts[-1]; decal(k, b_, dec(-.75, .1045, .060, .077), k.on('bottle', P_(art(900, 1155, logo), .060, .077, T(0, .1045, 0) @ R('y', -.75), r=.0455, age=.16, deep=.004, rough=.45)), (13, 5), 2.6); decal(k, None, dec(.42, .095, .038, .038), k.on('sticker', P_(art(700, 700, round_), .038, .038, T(0, .095, 0) @ R('y', .42), r=.0455, age=.12, deep=.004, rough=.55)), (9, 3), 3.4); k.lathe([(.0445, .0104), (.0448, .0060), (.0425, .0015), (.0390, .0), (.0, .0008)], 'bare', 30)
        k.lathe([(.0278, .2130), (.0288, .2118), (.0290, .2100), (.0290, .1870), (.0282, .1845), (.0262, .1840)], 'cap', 44); k.lathe([(.0, .2145), (.0190, .2148), (.0200, .2162), (.0238, .2162), (.0262, .2150), (.0280, .2128)], 'black', 30); k.tube([V(.0272 * np.cos(a), .1822 + .0012 * np.sin(2 * a), .0272 * np.sin(a)) for a in np.linspace(0, tau, 25)[:-1]], .0024, 'black', 6, closed=True)
        ribbon(k, curve([V(-.0215, .2140, .004), V(-.0200, .2205, .004), V(-.010, .2236, .004), V(.010, .2236, .004), V(.0200, .2205, .004), V(.0215, .2140, .004)], 3), [(-a, b, 0) for a, b in zip(*[iter(np.array([(np.sin(t), np.cos(t)) for t in np.linspace(1.4, -1.4, 16)]).ravel())] * 2)], [(-.0050, -.0011), (-.0045, .0011), (.0045, .0011), (.0050, -.0011), (-.0050, -.0011)], 'black', 40)
        hook_(k, (.0330, .2110, .006), (.0270, .0125), (1, -.58, .05), (.05, .0, 1), 'anod', .0026)
    # the mug: blue enamel, white inside, and what is left of the coffee
    def speck(g): p = g.w; return step(.795, .81, noise(p * 560)) + step(.86, .87, noise(p * 260 + 5))
    def rim_(g): p = g.w; return step(.0800, .0812, p[:, 1] + .0006 * noise(p * 300)) + step(.66, .69, fbm(p * 95, 4) + .20 * step(.070, .083, p[:, 1]) + .14 * step(.012, .0, p[:, 1]))
    def blue(g): p = g.w; C = V(.040, .098, .190) * (.86 + .25 * fbm(p * 12, 3))[:, None]; C = mix(C, V(.56, .57, .55), clamp(speck(g), 0, 1) * .85); C = mix(C, V(.15, .085, .045), step(.018, .006, np.abs(noise(p * V(60, 6, 60) + 3) - .5)) * step(.5, .6, fbm(p * 14 + 2, 2)) * .7); k_ = clamp(rim_(g), 0, 1); C = mix(C, V(.024, .021, .020), k_); C, r = _grime(g, C, .20 + .5 * k_, .8); return C, clamp(r, .08, 1), np.zeros(len(p))
    def cream(g): p = g.w; y_ = p[:, 1]; C = V(.66, .63, .55) * (.90 + .16 * fbm(p * 16, 3))[:, None]; w_ = y_ + .003 * noise(p * 50); C = mix(C, V(.30, .17, .080), clamp(sum(q * np.exp(-((w_ - o) / .0011) ** 2) for o, q in ((.0435, .8), (.036, .55), (.0585, .5))) + step(.044, .030, w_) * .45, 0, .92)); C = mix(C, V(.03, .026, .024), step(.0806, .0815, y_)); C, r = _grime(g, C, np.full(len(p), .22), .5); return C, r, np.zeros(len(p))
    M.update(blue=(blue, lambda g: -.0004 * clamp(rim_(g), 0, 1) + .0003 * fbm(g.w * 40, 2)), cream=(cream, None), coffee=(lambda g: (mix(np.tile(V(.030, .014, .006), (len(g.q), 1)), V(.16, .095, .045), step(.0345, .0372, np.hypot(g.q[:, 0], g.q[:, 1])) * .8 + step(.68, .74, noise(g.w * 190)) * .5), np.full(len(g.q), .06), np.zeros(len(g.q))), None))
    with k.at(T(-.47, 0, -.48) @ R('y', .4)), k.fine(1.5):
        k.lathe([(.0418, .0828), (.0428, .0832), (.0436, .0822), (.0436, .0806), (.0424, .0798), (.0420, .0720), (.0412, .0400), (.0402, .0120), (.0385, .0050), (.0350, .0012), (.0330, .0), (.0, .0008)], 'blue', 34, 45); k.lathe([(.0, .0060), (.0320, .0070), (.0380, .0130), (.0396, .0400), (.0408, .0800), (.0418, .0828)][::-1], 'cream', 34, 50); q = k.parts[-1]; k.lathe([(.0, .0315), (.0392, .0315)], 'coffee', 26)
        for p in k.parts[-2:]: c_ = p['v'].mean(0); f = np.cross(p['v'][p['t'][:, 1]] - p['v'][p['t'][:, 0]], p['v'][p['t'][:, 2]] - p['v'][p['t'][:, 0]]); mid = p['v'][p['t']].mean(1); s_ = (f * (V(c_[0], .05 if p is q else 9., c_[2]) - mid)).sum(); p['t'] = p['t'] if s_ > 0 else p['t'][:, ::-1]
        H_ = curve([V(.0420, .0670, 0), V(.0500, .0705, 0), V(.0600, .0660, 0), V(.0640, .0520, 0), V(.0610, .0360, 0), V(.0520, .0250, 0), V(.0410, .0215, 0)], 4); k.tube(H_, .0045, 'blue', 8, True, 70, (0, 0, 1), .62)
    # the book: its back is round, the corners have been in a bag, a pencil keeps the page
    def cover(d, W_, H_):
        o = (212, 194, 140, 255); d.rectangle((0, 0, W_, H_), fill=(26, 58, 50, 255)); d.rectangle((W_ * .065, H_ * .042, W_ * .935, H_ * .958), outline=o, width=int(W_ * .010)); d.rectangle((W_ * .085, H_ * .055, W_ * .915, H_ * .945), outline=o, width=int(W_ * .004)); f = lambda s, k_='serif': font(H_ * s, k_); [d.text((W_ / 2, H_ * y_), t, fill=o, font=f(s_, q_), anchor='mm') for y_, t, s_, q_ in ((.135, 'BIRDS', .105, 'serif'), (.212, 'of the', .050, 'italic'), (.290, 'GLADES', .088, 'serif'), (.850, 'A FIELD GUIDE', .036, 'serif'), (.895, 'E. M. TILLERY', .030, 'serif'))]
        d.ellipse((W_ * .22, H_ * .375, W_ * .78, H_ * .785), fill=(206, 122, 58, 255)); w = (240, 236, 222, 255); g_ = (72, 84, 92, 255)                                                                      # a heron, standing in it
        d.ellipse((W_ * .40, H_ * .545, W_ * .62, H_ * .640), fill=g_); d.polygon([(W_ * .58, H_ * .57), (W_ * .70, H_ * .655), (W_ * .56, H_ * .635)], fill=g_); d.line([(W_ * .435, H_ * .575), (W_ * .385, H_ * .530), (W_ * .440, H_ * .485), (W_ * .405, H_ * .440)], fill=w, width=int(W_ * .030), joint='curve'); d.ellipse((W_ * .375, H_ * .418, W_ * .445, H_ * .455), fill=w); d.polygon([(W_ * .385, H_ * .425), (W_ * .270, H_ * .446), (W_ * .390, H_ * .448)], fill=(206, 140, 44, 255)); d.line([(W_ * .41, H_ * .424), (W_ * .52, H_ * .440)], fill=(30, 34, 40, 255), width=int(W_ * .010)); [d.line([(W_ * x_, H_ * .63), (W_ * (x_ + .012), H_ * .690), (W_ * x_, H_ * .745)], fill=(66, 60, 44, 255), width=int(W_ * .009)) for x_ in (.485, .535)]; [d.arc((W_ * (.30 + .02 * i), H_ * (.735 + .012 * i), W_ * (.70 - .02 * i), H_ * (.760 + .012 * i)), 10, 170, fill=(110, 120, 100, 255), width=int(W_ * .005)) for i in range(3)]
        for x_ in (.255, .285, .735, .700): d.line([(W_ * x_, H_ * .74), (W_ * (x_ + .02), H_ * .52)], fill=(86, 104, 58, 255), width=int(W_ * .008))
    M['board'] = scored(greasy((lambda g: (lambda C, w_: (mix(C, V(.36, .33, .26), w_), .62 + .3 * w_, np.zeros(len(w_))))(V(.022, .052, .044) * (.8 + .4 * fbm(_o(g) * 14, 3) + .12 * np.sin(g.w[:, 0] * 4200) * np.sin(g.w[:, 2] * 4200))[:, None], step(.50, .70, g.edge * .9 + .7 * (fbm(g.w * 70, 3) - .4)) * .8), lambda g: .00010 * np.sin(g.w[:, 0] * 4200) * np.sin(g.w[:, 2] * 4200) + .0012 * fbm(g.w * 24, 2)), lambda p: step(.45, .7, fbm(p * 21, 3)), k=.35), .35, .5); M['pages'] = (lambda g: (V(.60, .54, .40) * (.70 + .30 * fbm(g.w * V(6, 1500, 6), 2) + .22 * fbm(g.w * 16, 3))[:, None] * (.55 + .45 * g.ao)[:, None], np.full(len(g.q), .95), np.zeros(len(g.q))), lambda g: .0006 * fbm(g.w * V(9, 1700, 9), 2)); M['pencil'] = coated((.52, .33, .045), flat((.42, .30, .17), .8), .30, None, .35, .3); M['lead'] = flat((.05, .05, .052), .5, .2)
    with k.at(T(-.49, 0, -.235)), k.fine(.9):
        im = art(900, 1400, cover); b_ = k.on('board', P_(im, .1130, .1760, T(.0010, .0212, 0) @ R('x', -HP_), age=.14, deep=.004, rough=.52)); c_ = lambda y0, y1: [[V(x_, y_, z_) for x_, y_ in ((-.0560, y1), (.0575, y1 + .0008), (.0580, (y0 + y1) / 2 + .0004), (.0575, y0 + .0004), (-.0560, y0))][::-1] for z_ in (-.0890, -.0884, .0884, .0890)]; q = k.loft(c_(.0186, .0210), 'board', (True, True), 40, grain=2); decal(k, q, lambda u, v: (.0010 + u * .1125, .0213 + .0008 * (u + .5), -v * .1755), b_, (3, 2), 2.6); k.loft(c_(.0004, .0026), 'board', (True, True), 40, grain=2)
        k.grid([[V(-.0560 - .0040 * np.sin(np.pi * t), .0004 + .0206 * t, z_) for t in np.linspace(0, 1, 9)] for z_ in (-.089, -.03, .03, .089)], 'board', 70, grain=2); q = k.parts[-1]; q['t'] = q['t'] if np.cross(q['v'][q['t'][:, 1]] - q['v'][q['t'][:, 0]], q['v'][q['t'][:, 2]] - q['v'][q['t'][:, 0]])[:, 0].sum() < 0 else q['t'][:, ::-1]
        k.loft([[V(x_, y_, z_) for x_, y_ in ((-.0545, .0026), (.0535, .0026), (.0522, .0075), (.0528, .0125), (.0540, .0186), (-.0545, .0186))] for z_ in (-.0862, .0862)], 'pages', (True, True), 40, grain=2); k.tube([V(.018, .0150, .080), V(.0186, .0150, .0985)], .0034, 'pencil', 6, True, 40); k.tube([V(.0186, .0150, .0985), V(.0190, .0150, .1075)], [.0033, .0009], 'raw', 6, True, 50); k.tube([V(.0190, .0150, .1072), V(.0191, .0150, .1098)], [.0010, .0002], 'lead', 5); k.box((-.020, .0180, .0900), (.012, .0004, .020), 'cream', 0, 2)
    M['raw'] = flat((.46, .33, .19), .9)
    # the dry bag: rolled up at the mouth and buckled over the roll
    def dry_(d, W_, H_):
        c_ = (30, 32, 34, 255); d.rounded_rectangle((W_ * .06, H_ * .03, W_ * .94, H_ * .97), W_ * .06, outline=c_, width=int(W_ * .018)); d.polygon([(W_ * .5, H_ * .10), (W_ * .66, H_ * .30), (W_ * .64, H_ * .38), (W_ * .5, H_ * .43), (W_ * .36, H_ * .38), (W_ * .34, H_ * .30)], fill=c_); block(d, (W_ / 2, H_ * .53), 'RIVERBEND', H_ * .070, c_, 1.1, 1.); block(d, (W_ / 2, H_ * .63), 'DRY SACK', H_ * .046, c_, .9, 1.3); d.line((W_ * .16, H_ * .69, W_ * .84, H_ * .69), fill=c_, width=int(W_ * .010)); block(d, (W_ / 2, H_ * .76), '15 L', H_ * .066, c_, 1.1, 1.1); [block(d, (W_ / 2, H_ * (.845 + .05 * i)), t, H_ * .026, c_, .85, 1.1) for i, t in enumerate(('ROLL 3 TIMES THEN CLIP', 'NOT A FLOTATION DEVICE'))]
    def tarp(g): p = _o(g); f = fbm(p * 26, 4); return p, f, step(.030, .0, np.abs(noise(p * V(26, 26, 15) + .4 * noise(p * 11)[:, None]) - .5)) * step(.40, .58, fbm(p * 8, 3))
    M['dry'] = (lambda g: (lambda p, f, cr: (lambda C, r: (C, r, np.zeros(len(f))))(*_grime(g, mix(mix(V(.56, .345, .045) * (.80 + .34 * fbm(p * 7, 3))[:, None], V(.66, .50, .20), cr * .45), V(.17, .125, .070), step(.56, .72, fbm(g.w * 11 + 5, 4)) * .6 + step(.72, .78, fbm(p * 70, 2)) * .5), .40 + .22 * (f - .4) + .2 * cr, .8)))(*tarp(g)), lambda g: (lambda p, f, cr: .0040 * fbm(p * V(17, 17, 9), 3) - .0012 * cr)(*tarp(g)))
    with k.at(T(-.50, .098, -1.18) @ R('y', .16) @ R('z', .2)), k.fine(1.15):
        n = 40; rr = lambda a, z_, r_: r_ * (1 + .045 * np.sin(3 * a + z_ * 20) + .022 * np.sin(7 * a - z_ * 31) + .030 * step(.02, .19, z_) * np.sin(11 * a + z_ * 6) + .018 * step(-.06, -.20, z_) * np.sin(13 * a + 2)); R_ = [[V(np.cos(a) * rr(a, z_, r_), np.sin(a) * rr(a, z_, r_) * s_ + dy, z_) for a in np.arange(n) / n * tau] for z_, r_, s_, dy in ((-.2260, .02, 1, 0), (-.2255, .076, 1, 0), (-.2235, .088, 1, 0), (-.2190, .0935, 1, 0), (-.2130, .0970, 1, 0), (-.18, .1000, 1, 0), (-.14, .1010, 1, 0), (-.09, .0995, 1, 0), (-.04, .0990, 1, 0), (.01, .1005, 1, 0), (.06, .1010, 1, 0), (.11, .0990, .99, 0), (.155, .0930, .95, .001), (.190, .0850, .82, .002), (.218, .0790, .60, .002), (.240, .0740, .36, .002), (.258, .0690, .16, .002))]
        at_ = T(0, .100, -.030) @ R('x', -HP_); q = k.loft(R_[:13], 'dry', (True, False), 60, grain=2); k.loft(R_[12:], 'dry', (False, True), 60, grain=2); zz, r__ = [q_[2] for q_ in np.array(R_)[:, 0]], (.02, .076, .088, .0935, .0970, .1000, .1010, .0995, .0990, .1005, .1010, .0990, .0930, .0850, .0790, .0740, .0690); on = lambda u, v: (lambda a, z_: (lambda r_: (np.cos(a) * r_, np.sin(a) * r_, z_))(rr(a, z_, float(np.interp(z_, zz, r__))) + .0016))(HP_ - u * 1.24, -.030 - v * .172); decal(k, q, on, k.on('dry', P_(art(840, 1200, dry_), .118, .168, at_, age=.20, deep=.035, rough=.5)), (17, 13), 2.0); k.tube([V(np.cos(a) * rr(a, -.219, .0950), np.sin(a) * rr(a, -.219, .0950), -.219) for a in np.arange(n) / n * tau], .0022, 'dry', 5, closed=True)
        roll = [[V(x_ + .0015 * np.sin(q * 2), .002 + (.0142 - .0016 * q / tau) * np.sin(q) + .0010 * np.sin(x_ * 90 + q), .2690 + (.0142 - .0016 * q / tau) * np.cos(q)) for q in np.linspace(-.6, 2.35 * tau, 30)] for x_ in np.linspace(-.068, .068, 9)]; sheet(k, roll, .0018, 'dry', 'dry', 'dry', 60, (1, 1, 1, 1), 0)
        for s in (-1, 1): ribbon(k, curve([V(s * .058, .0165, .2690), V(s * .066, .0180, .2690), V(s * .0745, .0140, .2690), V(s * .0785, .002, .2690), V(s * .0745, -.0100, .2690), V(s * .060, -.0130, .2690)], 3), [(np.sin(t) * s, np.cos(t), 0) for t in np.linspace(.0, np.pi, 16)], [(-.0100, -.0008), (-.0095, .0008), (.0095, .0008), (.0100, -.0008), (-.0100, -.0008)], 'web', 40)
        with k.at(T(.012, .0165, .2690) @ R('x', -HP_)): buckle(k, .022)
        [k.box((x_, .0172, .2690), (w_, .0016, .0195), 'web', .0004, 0) for x_, w_ in ((-.0350, .0540), (.0490, .0260))]

def pack_(k):
    """What you lean on: a big grey pack, strapped shut. You sit in front of its shoulder straps."""
    M = k.mats; k._node = 'pack'
    def ball_(g): p = _o(g); q = p + .010 * noise(p * 13)[:, None]; return p, step(.036, .0, np.abs(noise(q * V(30, 30, 20)) - .5)) * step(.42, .6, fbm(p * 8, 3)), np.sin(p[:, 0] * 2100) * np.sin(p[:, 1] * 2100) + np.sin(p[:, 2] * 2100) * np.sin(p[:, 1] * 2100)
    def cor(tone): t_ = np.asarray(tone, float); return (lambda g: (lambda p, cr, w: (lambda C, r: (C, r, np.zeros(len(r))))(*_grime(g, mix(mix(t_ * (.76 + .36 * fbm(p * 9, 3) + .06 * w + .22 * cr)[:, None], t_ * 1.5 + .03, step(.45, .9, g.edge) * .5), V(.150, .120, .080), step(.54, .72, fbm(g.w * 7 + 2, 4)) * .55), np.full(len(p), .86), .9)))(*ball_(g)), lambda g: (lambda p, cr, w: .0062 * fbm(g.w * V(15, 15, 13), 3) - .0013 * cr + .00012 * w)(*ball_(g)))
    M['cordura'] = cor((.085, .088, .080)); M['pocket'] = cor((.066, .074, .066)); M['accent'] = cor((.300, .135, .040)); M['pad'] = stitched(textile((.040, .042, .040), .0024, .7, .95, .9), (-.0215, .0215), .0050, (.115, .125, .115)); M['pack_zip'] = zipper(.0050, .0036, (.050, .050, .052), (.034, .036, .035), (.0100,), 0.); M['strap'] = stitched(textile((.046, .049, .046), .0015, .2, .9, .9), (-.0068, .0068), .0050, (.105, .112, .105))
    def badge(d, W_, H_): c_ = (206, 194, 160, 255); d.rounded_rectangle((0, 0, W_, H_), H_ * .10, fill=(34, 36, 34, 255)); d.rounded_rectangle((W_ * .03, H_ * .07, W_ * .97, H_ * .93), H_ * .07, outline=(196, 112, 38, 255), width=int(H_ * .035)); block(d, (W_ / 2, H_ * .40), 'TALUS 55', H_ * .30, c_, 1.1, 1.05); block(d, (W_ / 2, H_ * .72), 'MOUNTAIN WORKS', H_ * .13, c_, .85, 1.2)
    c = V(0, .255, .300); fold = lambda y_: 1 + .018 * np.sin(y_ * 47) + .012 * np.sin(y_ * 113); P = []
    body = lambda t, w=.46, d=.23, r=.085: [V(x_ * b * fold(t * .52) + .012 * np.sin(9 * t + x_ * 7), -.255 + .515 * t, z_ * b + .055 * t ** 2 - .02) + c for b in (np.sin(np.pi * np.clip(t * .94 + .03, 0, 1)) ** .30,) for x_, z_ in rrect(w, d, r, 7)][::-1]
    with k.fine(.50):
        k.loft([body(t) for t in np.r_[0, .015, np.linspace(.04, 1, 25)]], 'cordura', (True, True), 60, grain=1)
        for t in (.215, .615):                                                                                 # straps right round it, pulled tight
            R_ = body(t, .4660, .2360, .088); L = np.array(R_ + R_[:1]); ribbon(k, L, [V(q[0], 0, q[2] - .30 - .055 * t ** 2 + .02) / np.linalg.norm(V(q[0], 0, q[2] - .30 - .055 * t ** 2 + .02)) for q in L], [(-.0105, -.0030), (-.0100, .0018), (.0100, .0018), (.0105, -.0030)], 'strap', 45, True)
            for s in (-1, 1):
                i = int(np.argmin([np.linalg.norm(q - V(s * .30, q[1], .30)) for q in R_]))
                with k.at(T(*(R_[i] + V(s * .0025, 0, -.030))) @ R('y', s * HP_)): buckle(k, .024)
        for x_ in (-.255, .255):                                                                               # pockets at the sides, with a flap of net
            sh = lambda t, o=0.: [V(x_ + a * np.sin(np.pi * np.clip(t * .9 + .06, 0, 1)) ** .4, .045 + .27 * t, .285 + b_ * np.sin(np.pi * np.clip(t * .9 + .06, 0, 1)) ** .4) for a, b_ in rrect(.085 + o, .17 + o, .038, 5)][::-1]
            k.loft([sh(t) for t in np.linspace(0, 1, 14)], 'pocket', (True, True), 60, grain=1); R_ = sh(.70, .003); L = np.array(R_ + R_[:1]); ribbon(k, L, [V(q[0] - x_, 0, q[2] - .285) / np.linalg.norm(V(q[0] - x_, 0, q[2] - .285)) for q in L], [(-.0130, -.0025), (-.012, .0010), (.012, .0010), (.0130, -.0025)], 'pack_zip', 45, True)
        # the lid: it is closed with a zipper that you can see when you look over your shoulder
        lid = lambda t, o=0.: [V(x_ * (1 - .10 * t ** 2), .500 + .075 * t * (1 - .3 * t) + .010 * np.sin(x_ * 22) * (1 - .4 * t) + .004 * np.sin(z_ * 40 + x_ * 9) * t, .325 + z_ * (1 - .12 * t ** 2)) for x_, z_ in rrect(.43 + o, .25 + o, .09, 7)][::-1]
        m_ = np.mean(lid(1.), 0) + V(0, .016, 0); y_top = float(np.mean([q[1] for q in lid(1.)])); dome = [[lerp(q, V(m_[0], y_top, m_[2]), f) + V(0, .016 * np.sin(HP_ * f) + .005 * np.sin(q[0] * 31 + f * 7) * f * (1 - f) * 4, 0) for q in lid(1.)] for f in (.08, .22, .42, .66, .86, 1.)]; k.loft([lid(t) for t in (0, .06, .18, .35, .52, .70, .86, 1.)] + dome, 'cordura', (True, False), 60, grain=0)
        for t, mt, o, X in ((.52, 'pack_zip', .002, [(-.0135, -.0025), (-.012, .0008), (.012, .0008), (.0135, -.0025)]),): R_ = lid(t, o); L = np.array(R_ + R_[:1]); ribbon(k, L, [V(q[0], 0, q[2] - .325) / np.linalg.norm(V(q[0], 0, q[2] - .325)) for q in L], X, mt, 45, True)
        [k.tube(lid(t, .003), .0030, 'accent', 6, closed=True) for t in (.03, .97)]
        i = int(np.argmin([np.linalg.norm(q - V(-.10, .52, .19)) for q in lid(.52)])); q0 = lid(.52, .003)[i]
        with k.at(look(q0 + V(0, 0, -.004), V(1, 0, 0), V(0, 0, -1))): slider_(k, 'black', 'cord', out=.030)
        with k.fine(4.5): y0 = y_top + .0135; k.box((0, y0 + .0035, .300), (.110, .0030, .046), k.on('web', P_(art(900, 380, badge), .108, .044, T(0, y0 + .005, .300) @ R('x', -HP_) @ R('z', np.pi), age=.05, deep=.006, rough=.75)), .0010, 0)
        # the loop you carry it by, and the shoulder straps with their buckles
        ribbon(k, curve([V(-.052, .478, .192), V(-.050, .505, .172), V(-.030, .532, .164), V(.030, .532, .164), V(.050, .505, .172), V(.052, .478, .192)], 4), [V(-np.cos(t), np.sin(t) * .8, -.6) / np.linalg.norm(V(-np.cos(t), np.sin(t) * .8, -.6)) for t in np.linspace(0, np.pi, 21)], [(-.0115, -.0012), (-.0110, .0012), (.0110, .0012), (.0115, -.0012), (-.0115, -.0012)], 'strap', 45)
        for x_ in (-.145, .145):
            way = lambda t: V(x_ + .02 * t, .505 - .40 * t + .022 * np.sin(np.pi * t), .176 - .038 * np.sin(np.pi * min(t * 1.15, 1))); C_ = np.array([way(t) for t in np.linspace(0, 1, 22)]); f_ = np.gradient(C_, axis=0); N_ = np.cross(f_, V(1, 0, 0)); N_ *= np.sign(-N_[:, 2:3]); N_ /= np.linalg.norm(N_, axis=1)[:, None]
            ribbon(k, C_, N_, [(-.0285, 0), (-.0280, .0040), (-.0245, .0072), (-.0215, .0060), (-.012, .0086), (0, .0092), (.012, .0086), (.0215, .0060), (.0245, .0072), (.0280, .0040), (.0285, 0), (.0280, -.0040), (.0245, -.0070), (0, -.0080), (-.0245, -.0070), (-.0280, -.0040), (-.0285, 0)], 'pad', 60)
            ribbon(k, C_[1:-3] + N_[1:-3] * .0092, N_[1:-3], [(-.0100, -.0006), (-.0095, .0014), (.0095, .0014), (.0100, -.0006)], 'strap', 45)
            j = 7; m_ = look(C_[j] + N_[j] * .0106, V(1, 0, 0), N_[j]); [k.box(C_[j] + N_[j] * .0108 + f_[j] / np.linalg.norm(f_[j]) * o, (.030, .0036, .0042), 'black', .0012, 0) for o in (-.009, .0, .009)]; [k.box(C_[j] + N_[j] * .0108 + V(s * .0135, 0, 0), (.0040, .0230, .0042), 'black', .0012, 1) for s in (-1, 1)]
            k.box((x_ * 1.02, .515, .178), (.034, .018, .010), 'black', .003); ribbon(k, [V(x_ * 1.02, .515 - .0, .181), V(x_ * 1.02, .530, .190), V(x_ * 1.02, .5480, .205)], [V(0, .5, -.85)] * 3, [(-.0110, -.0008), (-.0105, .0010), (.0105, .0010), (.0110, -.0008)], 'strap', 45)
        L = [V(-.116, .392, .1365), V(-.060, .386, .131), V(0, .3845, .130), V(.060, .386, .131), V(.116, .392, .1365)]; ribbon(k, curve(L, 3), V(0, 0, -1), [(-.0075, -.0008), (-.0070, .0009), (.0070, .0009), (.0075, -.0008), (-.0075, -.0008)], 'strap', 45)                                         # the strap across the chest, buckled behind your back
        with k.at(T(.010, .3850, .1290) @ R('y', np.pi)): buckle(k, .018)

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
