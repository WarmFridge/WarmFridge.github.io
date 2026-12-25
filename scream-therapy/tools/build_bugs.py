#!/usr/bin/env python3
"""The insects in "No Vacancy". Usage: python3 tools/build_bugs.py [skins roach beetle pede]
Three sizes of each: bug_x_hi for the ones on you, bug_x_mid for the ones in the air, bug_x for the crowd. All share one painted skin.
Millimetres here, metres in the file. They face -z with their feet at y = 0.
u: under 1 the body, 1.1 an eye, 1.35 a part that keeps still, 2 to 3 a leg (its place in the step), 4 and 5 the feelers. v: on the body 1 on top and 0 underneath, on a limb how far out."""
import os, sys
import numpy as np
from PIL import Image
from build_mast_models import Geo
from sculpt import V
ART = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'art')
EXT = {'roach': (9.5, -22., 26.), 'beetle': (10.5, -14., 14.), 'pede': (4.5, -19., 19.)}        # half width, front, back: what the skin covers

# ================================================================ the skins
W, H = 512, 1024
def smooth(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def noise(seed, sx, sy, oct=4):
    r = np.random.RandomState(seed); o = np.zeros((H, W)); a = 1.
    for k in range(oct):
        g = r.rand(int(sy * 2 ** k) + 2, int(sx * 2 ** k) + 2); y = np.linspace(0, g.shape[0] - 1.001, H); x = np.linspace(0, g.shape[1] - 1.001, W); i, j = y.astype(int), x.astype(int); u, v = (y - i)[:, None], (x - j)[None]; u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
        o += a * ((g[i][:, j] * (1 - v) + g[i][:, j + 1] * v) * (1 - u) + (g[i + 1][:, j] * (1 - v) + g[i + 1][:, j + 1] * v) * u); a *= .5
    return (o - o.min()) / (o.max() - o.min())
def ell(X, Z, x, z, rx, rz, a=0.): c, s = np.cos(a), np.sin(a); dx, dz = X - x, Z - z; return np.hypot((dx * c + dz * s) / rx, (-dx * s + dz * c) / rz)
def mix(a, b, k): k = np.clip(k, 0, 1)[..., None]; return a * (1 - k) + np.asarray(b, float) * k
def field(kind): w, a, b = EXT[kind]; return np.meshgrid((np.arange(W) + .5) / W * 2 * w - w, (np.arange(H) + .5) / H * (b - a) + a)
def flat(c): return np.ones((H, W, 1)) * np.asarray(c, float)

def roach_top():
    X, Z = field('roach'); c = flat((104, 46, 21)); h = np.zeros((H, W)); g = np.full((H, W), .24); A = np.abs(X)
    # wing covers: veins fan out from the shoulder, the left one laps over the right
    seam = X - (.9 - 1.5 * smooth(-7, 8, Z) + .10 * np.sin(Z * 1.3)); s = np.where(seam > 0, 1., -1.); bx = s * 1.2 - (seam > 0) * .2; th = np.arctan2((X - bx) * s, Z + 17.); fan = np.sin((th * 46 + .9 * noise(3, 4, 8) + .02 * Z) * np.pi); vein = smooth(.80, .99, np.abs(fan)) * smooth(-8, -5, Z)
    cross = smooth(.86, 1., np.abs(np.sin(Z * 2.3 + 3. * noise(4, 12, 5) + np.floor(th * 46) * 2.1))) * smooth(-2, 6, Z) * .55; v = np.maximum(vein, cross)
    c = mix(c, (142, 72, 34), .75 * smooth(4.2, 7.6, A) + .30 * smooth(10, 22, Z)); c = mix(c, (72, 28, 13), .55 * smooth(4, 0, A) * smooth(12, -6, Z)); c = mix(c, (62, 25, 12), v * .62); c = mix(c, (156, 86, 42), smooth(.55, .0, np.abs(fan)) * .16)
    c = mix(c, (34, 13, 7), smooth(.34, .04, np.abs(seam)) * smooth(-8, -6, Z)); c = mix(c, (170, 100, 52), smooth(.22, .0, np.abs(seam - .42)) * .6 * smooth(-8, -6, Z)); h += v * .16 + smooth(.5, 0, seam) * .28 * smooth(-.6, 0, seam) - smooth(.12, 0, np.abs(seam)) * .2
    # the shield: amber, with a dark mask on it
    d = ell(X, Z, 0, -12.2, 7.1, 5.7); inside = smooth(1.02, .97, d); n = noise(5, 6, 10); mask = np.maximum(smooth(1.05, .82, ell(A, Z, 2.35, -11.7, 2.75, 3.4, .35) + (n - .5) * .28), smooth(1.05, .8, ell(X, Z, 0, -10.2, 2.1, 2.3) + (n - .5) * .2)); mask = np.maximum(mask, smooth(1.05, .7, ell(X, Z, 0, -12.6, 3.2, 2.3) + (n - .5) * .3)) * (1 - .30 * smooth(.30, .05, A) * smooth(-9.5, -13, Z))
    q = mix(flat((164, 98, 48)), (112, 56, 26), smooth(.55, 1., d) * .6 + (n - .5) * .6); q = mix(q, (58, 23, 12), mask * .94); q = mix(q, (92, 42, 20), smooth(.90, 1.0, d) * .9); c = c * (1 - inside[..., None]) + q * inside[..., None]
    h = h * (1 - inside) + inside * (.55 * np.sqrt(np.clip(1 - (d * .98) ** 6, 0, 1)) - .22 * smooth(1., .3, ell(A, Z, 2.3, -11.5, 1.5, 2.2, .4)) - .10 * smooth(.25, 0, A) - .30 * smooth(.05, 0, np.abs(d - .91)))
    # head
    k = smooth(-17.1, -17.6, Z); c = mix(c, (56, 24, 13), k); c = mix(c, (190, 140, 84), smooth(1, .6, ell(A, Z, 1.15, -18.1, .38, .34)) * k); c = mix(c, (120, 66, 34), smooth(1, .4, ell(X, Z, 0, -19.3, 1.2, .9)) * k)
    m = noise(7, 90, 170, 2); dirt = noise(8, 7, 14); c = c * (.86 + .28 * m[..., None]); c = mix(c, (96, 78, 58), smooth(.60, .88, dirt) * .30); g += .22 * smooth(.55, .85, dirt) + .10 * v + .06 * m; h += .035 * m; return c, h, g

def under(kind, base, dark, lite, a, b, n, seed):
    """Belly plates, then the hips folded flat against it."""
    X, Z = field(kind); A = np.abs(X); w = EXT[kind][0]; c = flat(base); h = np.zeros((H, W)); g = np.full((H, W), .30); f = (Z - a - .030 * X * X * (9.5 / w)) / (b - a) * n; s = f - np.floor(f); on = smooth(-.1, .1, f)
    c = mix(c, lite, smooth(.1, .55, s) * .55 * on); c = mix(c, dark, (smooth(.80, .97, s) + smooth(.09, .0, s)) * .9 * on); c = mix(c, dark, .5 * smooth(.55 * w, .85 * w, A)); h += on * (.30 * s - .32 * smooth(.92, 1., s)); m = noise(seed, 60, 120, 2); d = noise(seed + 1, 6, 12)
    return X, Z, A, c * (.84 + .32 * m[..., None]), h + .04 * m, g + .20 * smooth(.5, .9, d) + .05 * m
def hips(c, h, X, Z, A, at, base, dark):
    for x, z, rx, rz, a in at: d = ell(A, Z, x, z, rx, rz, a); k = smooth(1.02, .96, d); q = mix(flat(base), dark, smooth(.62, 1., d) * .9 + .25 * smooth(-.4, .5, (A - x) / rx)); c = c * (1 - k[..., None]) + q * k[..., None]; h = h * (1 - k) + k * .7 * np.sqrt(np.clip(1 - d * d * .96, 0, 1))
    return c, h
def roach_low():
    X, Z, A, c, h, g = under('roach', (150, 82, 40), (52, 22, 12), (188, 116, 62), 1.5, 20., 8, 21); c = mix(c, (112, 56, 28), smooth(2, -4, Z) * .7); c, h = hips(c, h, X, Z, A, [(2.7, 1.2, 1.75, 5.2, -.42), (2.6, -4.2, 1.6, 4.4, -.42), (2.3, -10., 1.3, 4., -.30)], (172, 104, 54), (66, 29, 15))
    k = smooth(-14.6, -15.4, Z); c = mix(c, (92, 46, 24), k); c = mix(c, (30, 13, 8), k * smooth(.25, .0, np.abs(X)) + k * smooth(.3, .1, np.abs(ell(X, Z, 0, -17.6, 1.7, 1.9) - 1))); return c, h, g
def beetle_top():
    X, Z = field('beetle'); A = np.abs(X); c = flat((27, 23, 24)); g = np.full((H, W), .20); r = 9.6 * np.sqrt(np.clip(1 - ((Z - 2.0) / 11.6) ** 2, .02, 1)); f = A / r * 9.; s = np.abs(f - np.round(f)); on = smooth(-3.6, -3.0, Z); groove = smooth(.20, .04, s) * smooth(.4, .7, f); pit = groove * smooth(.1, .8, np.sin(Z * 7.5 + np.round(f) * 2.))
    h = on * (-.30 * groove - .25 * pit - .40 * smooth(.16, .03, A)); c = mix(c, (62, 40, 30), on * (.30 * smooth(.25, .5, s) + .55 * smooth(.78, 1.0, A / r))); c = mix(c, (9, 8, 9), on * np.maximum(groove, smooth(.16, .03, A)) * .85)
    p = 1 - on; d = ell(X, Z, 0, -6., 6.9, 3.4); c = mix(c, (50, 32, 26), p * smooth(.80, 1., d)); h += p * (-.35 * smooth(.09, .0, np.abs(d - .88)) - .18 * smooth(.25, 0, A) - .3 * smooth(1, .2, ell(A, Z, 3.6, -4.4, .8, 1.)))
    dots = smooth(.70, .92, noise(31, 120, 240, 1)); h -= .10 * dots * (p + .4 * on); k = smooth(-9.4, -9.9, Z); c = mix(c, (34, 27, 26), k); c = mix(c, (70, 40, 26), k * smooth(-11.6, -12.6, Z)); m = noise(33, 70, 140, 2); d = noise(34, 6, 9); c = c * (.80 + .4 * m[..., None]); c = mix(c, (92, 80, 64), smooth(.60, .90, d) * .28); g += .25 * smooth(.55, .9, d) + .05 * m; return c, h, g
def beetle_low():
    X, Z, A, c, h, g = under('beetle', (44, 28, 22), (12, 9, 9), (70, 43, 31), 1., 12., 6, 41); c, h = hips(c, h, X, Z, A, [(2.6, 2.0, 1.5, 3.8, -1.0), (2.4, -2.6, 1.6, 2., -.5), (2.2, -6.4, 1.4, 1.8, -.4)], (56, 36, 28), (14, 10, 10)); return c, h, g
def pede_top():
    X, Z = field('pede'); A = np.abs(X); c = flat((168, 146, 104)); g = np.full((H, W), .42); f = (Z + 16.5) / 33. * 15; s = f - np.floor(f); c = mix(c, (196, 178, 136), smooth(.2, .6, s) * .5); m = noise(51, 40, 160, 3)
    for x, w in ((0, .42), (1.62, .34)): c = mix(c, (52, 38, 40), smooth(w, w * .45, np.abs(A - x) + (m - .5) * .35) * .92)
    c = mix(c, (70, 50, 40), (smooth(.90, .98, s) + smooth(.07, 0, s)) * .8); h = .34 * s - .36 * smooth(.92, 1, s) + .05 * m - .1 * smooth(.2, 0, A); k = smooth(-14.6, -15.2, Z); c = mix(c, (132, 100, 66), k); return c * (.82 + .36 * m[..., None]), h, g + .1 * m
def pede_low(): X, Z, A, c, h, g = under('pede', (176, 150, 104), (104, 76, 50), (206, 184, 140), -16.5, 16.5, 15, 61); return c, h, g + .12

def skins():
    for kind, top, low in (('roach', roach_top, roach_low), ('beetle', beetle_top, beetle_low), ('pede', pede_top, pede_low)):
        A, R = [], []; w, a, b = EXT[kind]
        for f in (top, low):
            c, h, g = f(); hx = np.gradient(h, axis=1) * W / (2 * w); hz = np.gradient(h, axis=0) * H / (b - a); hx, hz = np.clip(hx, -1.6, 1.6), np.clip(hz, -1.6, 1.6); A.append(np.clip(c, 0, 255)); R.append(np.stack([128 - hx * 78, 128 - hz * 78, np.clip(g, 0, 1) * 255], -1))
        Image.fromarray(np.concatenate(A, 1).round().astype(np.uint8)).save(f'{ART}/skin_{kind}_a.png'); Image.fromarray(np.clip(np.concatenate(R, 1), 0, 255).round().astype(np.uint8)).save(f'{ART}/skin_{kind}_s.png'); print('skin', kind)

# ================================================================ the bodies
def cs(x, xs, ys):
    """A smooth curve through a few points."""
    from scipy.interpolate import PchipInterpolator
    return PchipInterpolator(xs, ys)(np.clip(x, xs[0], xs[-1]))
def loft(g, zs, w, top, low, sides, u0=0., pw=1.):
    """Top and underside as two sheets that meet in an edge."""
    for v, sg, y1 in ((1, 1, top), (0, -1, low)):
        P = [[V(-W_ * np.cos(b), e + (y - e) * np.sin(b) ** pw, z) for b in np.linspace(0, np.pi, sides // 2 + 1)] for z, W_, y, e in zip(zs, w, y1, (np.asarray(top) * .42 + np.asarray(low) * .58))]; g.grid(P, [[(u0 + .9 * i / len(zs), v)] * (sides // 2 + 1) for i in range(len(zs))], sg > 0)
def blob(g, c, r, a, b, u, v=1, tilt=0.):
    ca, sa = np.cos(tilt), np.sin(tilt); P = []
    for i in range(a + 1):
        t = np.pi * i / a; q = [V(r[0] * np.sin(t) * np.cos(f), r[1] * np.sin(t) * np.sin(f), -r[2] * np.cos(t)) for f in np.linspace(0, 2 * np.pi, b + 1)]; P.append([V(c[0] + k[0], c[1] + k[1] * ca - k[2] * sa, c[2] + k[1] * sa + k[2] * ca) for k in q])
    g.grid(P, [[(u, v)] * (b + 1) for _ in P], True)
def limb(g, pts, rs, sides, u, v0=0., v1=1.):
    pts = [V(*q) for q in pts]; L = np.concatenate([[0], np.cumsum([np.linalg.norm(b - a) for a, b in zip(pts, pts[1:])])]); L = v0 + (v1 - v0) * L / L[-1]; g.sweep(pts, rs, sides, lambda i, j, _: (u, L[i]))
def curve(pts, n):
    pts = np.asarray(pts, float); t = np.linspace(0, 1, len(pts)); return np.stack([cs(np.linspace(0, 1, n), t, pts[:, k]) for k in range(3)], 1)
def leg(g, s, hip, knee, ankle, foot, r, u, level, spines=6, r2=None):
    """Hip, thigh, shin with its spines, and a jointed foot with two claws."""
    f = lambda q: V(s * q[0], q[1], q[2]); hip, knee, ankle, foot = map(f, (hip, knee, ankle, foot)); d = [np.linalg.norm(b - a) for a, b in ((hip, knee), (knee, ankle), (ankle, foot))]; a, b = d[0] / sum(d), (d[0] + d[1]) / sum(d)
    if level == 1: limb(g, [hip, (hip + knee) / 2, knee], [r * .8, r, r * .55], 3, u, 0, a); limb(g, [knee, ankle], [r * .55, r * .34], 3, u, a, b); limb(g, [ankle, foot], [r * .30, r * .12], 3, u, b, 1); return
    up = V(0, 1, 0); limb(g, [hip + (knee - hip) * k + up * r * .5 * np.sin(k * np.pi) for k in (0, .10, .35, .70, .93, 1.0)], [r * .55, r * .95, r * 1.18, r * .95, r * .62, r * .40], 7, u, 0, a)
    limb(g, [knee + (ankle - knee) * k + up * r * .25 * np.sin(k * np.pi) for k in (-.03, .06, .5, .95, 1.0)], [r * .30, r * .58, r * .46, r * .50, r * .30], 6, u, a, b); q = [ankle + (foot - ankle) * k + up * (.35 * r * np.sin(k * np.pi)) for k in (0, .10, .30, .34, .55, .59, .78, .82, 1.)]; limb(g, q, [r * c for c in (.24, .30, .33, .20, .29, .18, .26, .17, .20)], 5, u, b, .98)
    ax = (ankle - knee) / d[1]; side = np.cross(ax, up); side /= np.linalg.norm(side); nn = np.cross(side, ax)
    for k in range(spines):
        t = .16 + .78 * k / max(spines - 1, 1); o = knee + (ankle - knee) * t; w = [side, -side, nn * -1][k % 3] * .9 + ax * .75; w /= np.linalg.norm(w); e = np.cross(w, ax); e /= np.linalg.norm(e); v = a + (b - a) * t; tip = o + w * r * 1.75; b1, b2, b3 = o + e * r * .15, o - e * r * .15, o + ax * r * .3
        g.add([b1, b2, b3, tip], [(0, 1, 3), (1, 2, 3), (2, 0, 3)], [(u, v)] * 4)
    fd = (foot - ankle) / d[2]; sd = np.cross(fd, up); sd /= np.linalg.norm(sd)
    for k in (-1, 1): g.add([foot - fd * .1 * r, foot + sd * k * .22 * r, foot + fd * .85 * r + sd * k * .55 * r - up * .25 * r], [(0, 1, 2)], [(u, 1.)] * 3)
def feeler(g, s, pts, r, n, sides, u, beads=False):
    q = curve([(s * a, b, c) for a, b, c in pts], n); rs = np.linspace(1, .22, n) * r
    if beads: rs = rs * np.where(np.arange(n) % 2 == 0, 1.25, .62)
    limb(g, q, rs, sides, u)
def out(g, name): g.v = [(a * .001, b * .001, c * .001) for a, b, c in g.v]; g.save(name); print('  ', name, len(g.t), 'triangles')

RL = (((2.6, 2.4, -9.6), (9.6, 5.8, -13.6), (13.6, 2.6, -18.2), (15.6, .15, -22.)), ((2.9, 2.4, -3.2), (12.2, 6.0, -1.0), (17.2, 2.4, 2.6), (20.4, .15, 5.4)), ((3.0, 2.4, 2.6), (12.4, 6.4, 8.4), (18.4, 2.8, 16.4), (21.0, .15, 23.)))
def roach():
    zs = np.linspace(-9, 20, 9); wz = lambda z: cs(z, (-10, -4, 4, 12, 18, 20.4), (5.4, 6.7, 7.2, 6.0, 3.3, .4)); tz = lambda z: cs(z, (-10, 0, 12, 20.4), (5.6, 6.0, 4.8, 3.4)); lz = lambda z: cs(z, (-10, 0, 12, 20.4), (2.0, 1.5, 1.7, 3.0))
    g = Geo(); z = []; k = []                                                                      # the belly, plate over plate
    for i in range(9): a, b = -8 + 28.4 * i / 9, -8 + 28.4 * (i + 1) / 9; z += [a + .05, b - .5, b]; k += [.965, 1.02, 1.0]
    z, k = np.array(z), np.array(k); loft(g, z, wz(z) * k * .97, tz(z) - .5, lz(z) - (k - .98) * 5, 14, .20)
    for s in (-1, 1):                                                                              # wing covers
        P = []
        for i in range(17):
            t = i / 16; zz = -9.4 + 32.4 * t; x1 = cs(t, (0, .12, .35, .7, .9, 1.), (5.4, 7.1, 7.75, 6.3, 4.3, 1.9)); x0 = -1.4 * np.sin(min(t * 2.2, 1) * np.pi / 2) - (.1 if s > 0 else 0); y = cs(t, (0, .2, .6, 1.), (6.7, 7.6, 6.7, 4.6)) + (.32 if s > 0 else 0)
            P.append([V(s * (x0 + (x1 - x0) * j / 8), y - 2.9 * (max(x0 + (x1 - x0) * j / 8, 0) / 7.75) ** 2.6 - (.35 if j == 8 else 0) - .22 * (j == 0), zz) for j in range(9)])
        g.grid(P, [[(.25 + .7 * i / 16, 1)] * 9 for i in range(17)], s < 0)
    P = [[V(7.1 * r * np.cos(b), y + .55 * np.cos(b) ** 2 * -r * r, -12.2 + 5.7 * r * np.sin(b)) for b in np.linspace(0, 2 * np.pi, 27)] for r, y in ((.0005, 8.5), (.35, 8.4), (.62, 7.9), (.82, 7.2), (.93, 6.75), (.97, 6.8), (1., 6.55), (.985, 6.1), (.80, 6.0))]; g.grid(P, [[(.1, 1)] * 27 for _ in P])
    blob(g, (0, 4.2, -16.4), (2.75, 3.1, 1.9), 8, 12, .02, 1, -.45); loft(g, [-15, -12, -9], [2.4, 4.2, 5.2], [5.4, 6., 5.8], [2.4, 2.0, 1.9], 10, .05)
    for i, (a, b, c, d) in enumerate(RL):
        for s in (-1, 1): leg(g, s, a, b, c, d, (1.0, 1.10, 1.30)[i], 2 + ((i + (s > 0)) % 2) * .5, 2, (5, 7, 9)[i])
    for s in (-1, 1):
        blob(g, (s * 2.15, 5.0, -16.9), (.85, 1.55, 1.05), 7, 8, 1.1, 1, -.4); feeler(g, s, ((1.3, 5.0, -18.0), (4.0, 8.4, -23.), (9., 9.6, -31), (15., 8., -41), (20., 5., -51), (22., 3.2, -60)), .30, 20, 4, 4 + (s > 0)); limb(g, curve([(s * 1.0, 1.9, -17.4), (s * 2.0, .9, -19.), (s * 2.3, .5, -20.6), (s * 1.8, .3, -21.6)], 5), [.26, .30, .22, .28, .10], 4, 1.35)
        limb(g, curve([(s * 1.7, 3.2, 18.6), (s * 3.2, 3.5, 21.4), (s * 4.4, 3.3, 24.2)], 6), [.42, .50, .44, .36, .24, .06], 5, 1.35); limb(g, curve([(s * .8, 1.5, -17.2), (s * .9, .8, -18.4), (s * .3, .5, -19.1)], 4), [.45, .40, .28, .08], 5, 1.35)
    out(g, 'bug_roach_hi')
    g = Geo(); z = np.array([-17.8, -17, -15.5, -12, -8, -6.6, 0, 8, 15, 20, 22.8]); loft(g, z, [.3, 2.8, 5.4, 7.0, 6.4, 6.7, 7.6, 6.9, 5.2, 3.0, .4], [4.4, 5.6, 7.0, 8.1, 7.0, 7.2, 7.5, 6.6, 5.6, 4.9, 4.4], [3.6, 2.4, 2., 1.8, 1.8, 1.6, 1.5, 1.6, 2.2, 3.2, 4.2], 10)
    for i, (a, b, c, d) in enumerate(RL):
        for s in (-1, 1): leg(g, s, a, b, c, d, (1.0, 1.10, 1.30)[i], 2 + ((i + (s > 0)) % 2) * .5, 1)
    for s in (-1, 1): feeler(g, s, ((1.3, 5.0, -17.4), (6.0, 9.2, -26.), (15., 8., -41), (22., 3.2, -58)), .34, 6, 3, 4 + (s > 0))
    out(g, 'bug_roach_mid')

BL = (((2.4, 2.4, -6.2), (8.8, 4.8, -9.2), (11.6, 2.2, -12.2), (12.6, .15, -14.8)), ((2.6, 2.2, -2.2), (10.6, 5.0, -.2), (14.0, 2.2, 1.6), (16.0, .15, 3.4)), ((2.8, 2.2, 2.2), (10.2, 5.2, 6.8), (13.6, 2.4, 12.2), (14.8, .15, 16.4)))
def beetle():
    g = Geo(); wz = lambda z: cs(z, (-3.4, -2.6, 2, 7, 11, 13.2), (5.6, 7.4, 9.5, 8.5, 5.0, .3)); z = np.concatenate([[-3.4], np.linspace(-3.0, 12.4, 13), [13.2]]); loft(g, z, wz(z), cs(z, (-3.4, -2.4, 3, 9, 13.2), (5.2, 6.8, 7.9, 6.3, 3.0)), cs(z, (-3.4, 3, 13.2), (1.8, 1.4, 2.6)), 20, .25, .8)
    z = np.array([-9.6, -9.3, -8.2, -6.6, -4.8, -3.6, -3.2]); loft(g, z, [4.0, 5.0, 6.2, 6.9, 6.7, 6.0, 5.6], [4.4, 5.3, 6.4, 6.9, 6.6, 5.9, 5.2], [2.6, 2.2, 1.9, 1.8, 1.8, 1.8, 1.9], 18, .1, .8); blob(g, (0, 3.9, -10.4), (2.9, 1.9, 2.1), 8, 12, .02)
    for i, (a, b, c, d) in enumerate(BL):
        for s in (-1, 1): leg(g, s, a, b, c, d, (.95, .90, 1.05)[i], 2 + ((i + (s > 0)) % 2) * .5, 2, 5)
    for s in (-1, 1):
        blob(g, (s * 2.6, 4.3, -10.7), (.65, .75, .75), 6, 7, 1.1); feeler(g, s, ((1.9, 4.2, -11.6), (4.4, 5.6, -13.6), (7.6, 5.4, -15.6), (10.2, 4.4, -18.4)), .42, 19, 5, 4 + (s > 0), True); limb(g, curve([(s * 1.3, 3.2, -11.8), (s * 1.7, 3.0, -13.2), (s * .9, 2.9, -14.4), (s * .1, 2.9, -14.6)], 6), [.62, .66, .55, .42, .25, .05], 5, 1.35); limb(g, curve([(s * 1.4, 2.4, -11.6), (s * 2.7, 1.6, -13.4), (s * 2.6, 1.0, -14.8)], 4), [.24, .28, .22, .26], 4, 1.35)
    out(g, 'bug_beetle_hi')
    g = Geo(); loft(g, np.array([-13.4, -12, -9.6, -8.6, -6.4, -3.6, -2.6, 2, 7, 11, 13.2]), [.3, 2.4, 3.2, 5.8, 6.9, 5.7, 7.4, 9.5, 8.5, 5., .3], [3.4, 5., 5.2, 6.2, 6.9, 5.4, 6.8, 7.9, 6.9, 5.2, 3.], [3., 2.4, 2.2, 1.9, 1.8, 1.8, 1.7, 1.4, 1.6, 2.1, 2.8], 10)
    for i, (a, b, c, d) in enumerate(BL):
        for s in (-1, 1): leg(g, s, a, b, c, d, (.95, .90, 1.05)[i], 2 + ((i + (s > 0)) % 2) * .5, 1)
    for s in (-1, 1): feeler(g, s, ((1.9, 4.2, -11.6), (6., 5.6, -14.6), (10.2, 4.4, -18.4)), .42, 4, 3, 4 + (s > 0))
    out(g, 'bug_beetle_mid')

def pede():
    for level, name in ((2, 'bug_pede_hi'), (1, 'bug_pede_mid')):
        g = Geo(); z, k = [], []
        for i in range(15 if level == 2 else 5): n = 15 if level == 2 else 5; a, b = -14.8 + 31.5 * i / n, -14.8 + 31.5 * (i + 1) / n; z += [a + .05, b - .4, b]; k += [.90, 1.05, .98]
        z, k = np.array(z), np.array(k); loft(g, z, cs(z, (-15, -10, 0, 12, 17), (2.2, 2.5, 2.6, 2.1, 1.0)) * k, cs(z, (-15, 0, 17), (7.6, 8.1, 7.0)) + (k - .95) * 2, cs(z, (-15, 0, 17), (4.9, 4.6, 5.2)), 10 if level == 2 else 6, .1); blob(g, (0, 6.4, -16.2), (2.3, 1.5, 1.9), 7 if level == 2 else 4, 10 if level == 2 else 6, .02)
        for s in (-1, 1):
            for i in range(15):
                f = i / 14; zz = -13.4 + 28. * f; r = 12.5 + 13.5 * f ** 1.7; sw = -7.5 + 22 * f; u = 2 + ((i * .19 + .5 * (s > 0)) % 1) * .98; hip, knee, an, ft = V(s * 2.0, 6.0, zz), V(s * r * .42, 11.6 + 3 * f, zz + sw * .22), V(s * r * .80, 5.4, zz + sw * .68), V(s * r, .1, zz + sw)
                if level == 2: limb(g, curve([hip, knee, an, ft], 8), [.50, .46, .42, .36, .32, .24, .16, .06], 4, u)
                else: limb(g, [hip, knee, an, ft], [.50, .44, .34, .10], 3, u)
            feeler(g, s, ((.9, 6.8, -17.6), (6, 10.4, -23), (13, 10, -32), (20, 6.4, -44), (22, 5, -52)), .26, 18 if level == 2 else 5, 4 if level == 2 else 3, 4 + (s > 0))
            if level == 2: blob(g, (s * 1.75, 6.8, -16.9), (.62, .62, .75), 6, 7, 1.1); limb(g, curve([(s * 1.4, 5.4, -16.8), (s * 2.1, 5.0, -18.4), (s * .7, 4.9, -19.2)], 5), [.46, .5, .4, .26, .05], 5, 1.35)
        out(g, name)

if __name__ == '__main__':
    for k in sys.argv[1:] or ['skins', 'roach', 'beetle', 'pede']: globals()[k]()
