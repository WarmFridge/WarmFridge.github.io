#!/usr/bin/env python3
"""Everybody who lives in the shop ("No Strings Attached"). Usage: python3 tools/build_dolls.py [rose bonnet curls penny dummy]
Sculpted two and a half times as large as they are (a doll is 1.5 high here, a dummy too), so that the brushes made for people fit; episodes/no_strings_attached/doll.gd makes them small again.
They stand on their origin, face +z, and have the bones of a jointed doll: nothing bends that would not bend on a real one. The eyes are glass and are put in by the game.
Sheets: _a colour, _n relief, _r occlusion, roughness, and what is fired and glazed (1) or not (0)."""
import sys
import numpy as np
from sculpt import *
from build_people import mix, step, bump, abx, line
HP = np.pi / 2
HC = V(0, 1.300, 0)                                                   # the middle of the head
EYE = V(.0430, .010, .0790); BALL = .0285                             # an eye, from there; episodes/no_strings_attached/doll.gd has the same
def rx(p, a, c=(0, 0, 0)): return rot(p, c, 'x', a)
def ry(p, a, c=(0, 0, 0)): return rot(p, c, 'y', a)
def rz(p, a, c=(0, 0, 0)): return rot(p, c, 'z', a)

# ---------------------------------------------------------------- bones
SH, EL, WR = V(.128, 1.085, -.004), V(.196, .905, .006), V(.240, .745, .040)
HI, KN, AN = V(.066, .640, 0), V(.069, .360, .006), V(.070, .085, -.004)
def bones(jaw=False):
    m = V(-1, 1, 1); b = [('hips', -1, (0, .66, 0), (0, .80, 0)), ('chest', 0, (0, .82, 0), (0, 1.08, 0)), ('neck', 1, (0, 1.125, 0), (0, 1.17, 0)), ('head', 2, (0, 1.180, 0), (0, 1.42, 0))]
    for s, q in (('L', V(1, 1, 1)), ('R', m)): i = len(b); b += [('arm' + s, 1, SH * q, EL * q), ('fore' + s, i, EL * q, WR * q), ('hand' + s, i + 1, WR * q, (WR + V(.02, -.09, .03)) * q)]
    for s, q in (('L', V(1, 1, 1)), ('R', m)): i = len(b); b += [('thigh' + s, 0, HI * q, KN * q), ('shin' + s, i, KN * q, AN * q), ('foot' + s, i + 1, AN * q, (AN + V(0, -.05, .10)) * q)]
    if jaw: b.append(('jaw', 3, (0, 1.262, .012), (0, 1.205, .080)))
    return [dict(n=n, p=p, a=list(map(float, a)), b=list(map(float, c))) for n, p, a, c in b]
LACE = set()                                                          # which shells are lace: up there they are cuffs, and go with the arms
def weigh(rigid, skirt=(), cut=None):
    """rigid: which bone a whole shell belongs to, or a function that says it bone by bone. The skirt goes with the legs, softly."""
    def w(v, b, sid):
        names = [q['n'] for q in b]; ix, we = skin(v, b, .05)
        for s in set(sid.tolist()):
            k = sid == s; r = rigid.get(s)
            if s in skirt:
                x = v[k]; far = np.where(x[:, 1] < .88, np.hypot(x[:, 0], x[:, 2] / .86) > fold(x, **cut) + .022, True) & (np.abs(x[:, 0]) > .120) & (x[:, 1] > .68) | (s in LACE) & (np.abs(x[:, 0]) > .120) & (x[:, 1] > .62) & (capsule(abx(x), SH, WR, .085) < 0); ai, aw = SLEEVE(x, names); low = step(.80, .62, x[:, 1]); side = step(-.055, .055, x[:, 0]); knee = step(.46, .26, x[:, 1]) * .55
                ix[k] = [names.index(n) for n in ('hips', 'thighL', 'thighR', 'chest')]; up = step(.78, .90, x[:, 1]); a = np.stack([1 - low - up * (1 - low), low * side, low * (1 - side), up * (1 - low)], -1); a = a / a.sum(1, keepdims=True); i_ = ix[k]; i_[far] = ai[far]; a[far] = aw[far]; ix[k] = i_; we[k] = a
            elif isinstance(r, str): ix[k] = [names.index(r), 0, 0, 0]; we[k] = [1, 0, 0, 0]
            elif r: ix[k], we[k] = r(v[k], names)
        return ix, we
    return w
def limb(chain, soft=.012):
    """Hard limbs: each piece goes with its own bone, and gives way only right at the joint."""
    def f(x, names):
        L = np.where(x[:, 0] > 0, 0, 1); n = len(x); ix = np.zeros((n, 4), int); we = np.zeros((n, 4)); m = np.abs(x[:, 0:1]) * V(1, 0, 0) + x * V(0, 1, 1); J = [V(*c[1]) for c in chain]
        t = np.zeros((n, len(chain))); t[:, 0] = 1
        for i in range(1, len(chain)): a = J[i]; d = (J[i] - J[i - 1]) / np.linalg.norm(J[i] - J[i - 1]); g = step(-soft, soft, (m - a) @ d); t[:, i] = g; t[:, :i] *= (1 - g)[:, None]
        for i, c in enumerate(chain): ix[:, i] = np.where(L == 0, names.index(c[0] + 'L'), names.index(c[0] + 'R')); we[:, i] = t[:, i]
        return ix, we / we.sum(1, keepdims=True)
    return f
ARM = limb([('arm', SH), ('fore', EL), ('hand', WR)]); SLEEVE = limb([('arm', SH), ('fore', EL)], .035); LEG = limb([('thigh', HI), ('shin', KN), ('foot', AN)]); TREWS = limb([('thigh', HI), ('shin', KN)], .040)

# ---------------------------------------------------------------- heads, about their own middle
def eyehole(q, wide=1.): a = np.abs(q[..., 0] - EYE[0]); y = q[..., 1] - EYE[1]; return np.where(y > 0, y / (.0165 * wide), -y / .0125) + (a / .0235) ** 2.2 - 1          # below 0: there is a hole
def child(p, open_=False, old=0.):
    """A face as they were cast by the thousand: all cheeks, no chin to speak of, and a mouth like a bud."""
    q = abx(p); y, z = p[..., 1], p[..., 2]
    d = ellipsoid(p, (0, .036, -.010), (.1120, .1160, .1200)); d = smin(d, ellipsoid(p, (0, -.040, .022), (.0900, .0790, .0880)), .040)
    d = smin(d, ellipsoid(q, (.0460, -.0440, .0600), (.0420, .0370, .0420)), .030); d = smin(d, ellipsoid(p, (0, -.0960, .0740), (.0225, .0180, .0190)), .022); d = d + .0012 * bump(length((p - V(0, -.0965, .0945)) * V(1, 1, .4)), .0055)
    d = smin(d, ellipsoid(p, (0, .052, .066), (.0640, .0400, .0400)), .030); d = smax(d, -ellipsoid(q, (EYE[0], EYE[1] + .002, .1180), (.0300, .0215, .0140)), .018)                               # a round forehead, and where the eyes go in
    n = smin(capsule(p, (0, .0120, .0900), (0, -.0230, .1080), .0070, .0085), ellipsoid(p, (0, -.0275, .1085), (.0100, .0085, .0090)), .006); n = smin(n, ellipsoid(q, (.0095, -.0290, .1010), (.0062, .0060, .0080)), .005); d = smin(d, n, .011); d = smax(d, -ellipsoid(q, (.0050, -.0362, .1080), (.0026, .0026, .0040)), .0016)
    d = smin(d, ellipsoid(p, (0, -.0600, .0780), (.0270, .0200, .0225)), .014)
    up = smin(ellipsoid(q, (.0070, -.0560, .0985), (.0105, .0050, .0075)), ellipsoid(q, (.0165, -.0590, .0930), (.0085, .0036, .0060)), .003); lo = ellipsoid(p, (0, -.0680, .0955), (.0130, .0060, .0080)); d = smin(d, up, .0028); d = smin(d, lo, .0032)
    if open_: d = smax(d, -np.maximum(ellipsoid(p, (0, -.0622, .1000), (.0175, .0048, .0300)), .070 - z), .0012)
    else: d = d + .0016 * bump(line(q, (0, -.0622, .1010), (.0180, -.0605, .0935)), .0014)
    d = d + .0014 * bump(line(q, (0, -.0400, .1080), (0, -.0500, .1020)), .0030)
    d = smin(d, capsule(p, (0, -.070, -.010), (0, -.150, -.006), .0480, .0520), .022)
    h = eyehole(q); d = smax(d, -np.maximum(np.maximum(h * .0130, .040 - z), length(q - EYE) - BALL * 3), .0022); d = smax(d, -np.maximum(sphere(q, EYE, BALL + .0012), eyehole(q, 1.25) * .012), .001)      # cut open, and hollow behind
    return d
def baby_teeth(p): q = abx(p); return np.minimum(smax(np.abs(q[..., 0] - .0062) - .0054, np.maximum(np.abs(p[..., 1] + .0608) - .0044, np.abs(p[..., 2] - .0935 + 3. * p[..., 0] ** 2 * 8) - .0022), .0022), ellipsoid(p, (0, -.0675, .0830), (.0120, .0030, .0100)))
def ear(q): d = ellipsoid(ry(q, -.35, (.108, -.004, -.006)), (.1100, -.004, -.010), (.0070, .0300, .0190)); d = smin(d, ellipsoid(q, (.1080, -.0300, -.002), (.0060, .0100, .0090)), .006); return smax(d, -ellipsoid(ry(q, -.35, (.108, -.004, -.006)), (.1190, .001, -.007), (.0075, .0180, .0105)), .003)

def craze(p, k=46., w=.012):
    """The net of hairlines that the glaze gets with the years."""
    a = np.abs(noise(p * k) - .5); b = np.abs(noise(p * k * 1.7 + 9) - .5); c = np.abs(noise(p * k * 3.1 + 5) - .5); return clamp(step(w, 0, a) + .8 * step(w, 0, b) + .5 * step(w * 1.1, 0, c), 0, 1) * step(.36, .60, fbm(p * 9 + 3, 3))
def lashes(q, up=True):
    """Painted, one by one, round the hole."""
    a = np.arctan2(q[..., 0] - EYE[0], (q[..., 1] - EYE[1]) * 1.35); r = np.hypot(q[..., 0] - EYE[0], (q[..., 1] - EYE[1]) * 1.35); on = np.abs(a) < 1.35 if up else np.abs(np.abs(a) - np.pi) < .95; n = np.abs(np.mod(a * (7.2 if up else 6.0) + .5, 1) - .5)
    lo, hi = (.0200, .0335 + .0022 * np.sin(a * 5)) if up else (.0195, .0262); return on * step(.17, .08, n * np.clip((r - lo) / (hi - lo), .35, 1) * 1.6) * (r > lo) * step(hi, hi - .002, r) * (q[..., 2] > .05)
def glaze(P, N, ao, tone=(.86, .665, .575), lip=(.62, .13, .12), brow=(.23, .125, .065), blush=.62, old=.6, crack=None, open_=False, lash=True, matt=0.):
    q = abx(P); y, z = P[:, 1], P[:, 2]; c = np.tile(V(*tone), (len(P), 1)) * (.965 + .07 * fbm(P * 26, 3))[:, None]; front = step(.02, .06, z)
    ch = np.exp(-((q[:, 0] - .056) / .026) ** 2 - ((y + .040) / .024) ** 2) * front; c = mix(c, [.80, .285, .235], ch * blush); c = mix(c, [.80, .40, .33], (np.exp(-(length((P - V(0, -.028, .114)) * V(1, 1, .6)) / .012) ** 2) * .30 + np.exp(-(length(P - V(0, -.098, .092)) / .012) ** 2) * .30) * blush)
    u = np.abs(P[:, 0]); lipm = np.maximum(step(1.10, .92, np.hypot((u - .0062) / .0135, (y + .0566) / .0058)), step(1.10, .92, np.hypot((u) / .0170, (y + .0600) / .0036))); lipm = np.maximum(lipm, step(1.10, .92, np.hypot(u / .0132, (y + .0684) / .0056))) * (z > .07); c = mix(c, lip, lipm * .92)
    c = mix(c, [.16, .02, .02], step(.0011, .0004, np.abs(y + .0622 - 6 * u * u)) * step(.0195, .0175, u) * (z > .07) * (0. if open_ else .8)); c = mix(c, [.07, .012, .012], step(.0930, .0880, z) * step(.0085, .006, np.abs(y + .063)) * step(.021, .018, u) * (z > .066) * (1. if open_ else 0.))
    br = np.zeros(len(P))
    for i in range(9): t = i / 8; o = V(.0190 + .050 * t, .0430 + .0125 * np.sin(t * 2.6) - .003 * t, 0); w = V(.92, .28 - .75 * t, 0); a = o[:2]; b = a + w[:2] * .0135; e = q[:, :2] - a; ba = b - a; h = np.clip(e @ ba / (ba @ ba), 0, 1); br = np.maximum(br, step(.0019, .0007, np.linalg.norm(e - h[:, None] * ba, axis=1) - .0010 * (1 - t)))
    c = mix(c, brow, br * front * .85); c = mix(c, [.035, .022, .018], np.maximum(lashes(q), .8 * lashes(q, False)) * (.95 if lash else 0.)); c = mix(c, np.asarray(tone) * V(.62, .34, .30), step(.0045, .0012, np.abs(length((q - EYE) * V(1, 1, 0) / V(.0235, .0150, 1)) - 1) * .015) * front * .55)
    dirt = clamp((1 - ao) * 1.5 - .25 + .5 * (fbm(P * 13 + 7, 4) - .5), 0, 1) * old; c = mix(c, V(.30, .19, .105), dirt * .75); net = craze(P) * old; c = mix(c, V(.25, .15, .09), net * .62); chip = step(.735, .775, fbm(P * 21 + 4, 4)) * old; c = mix(c, V(.80, .76, .68), chip * .8)
    r = .17 + .10 * fbm(P * 40, 3) + .45 * dirt + .30 * net + .5 * chip + matt; g = 1 - .6 * dirt - .8 * chip
    if crack is not None: k, gone = crack(P); c = mix(c, [.05, .032, .026], k); r = r + .5 * k; c = mix(c, V(.78, .74, .67) * (.7 + .5 * noise(P * 300))[:, None], gone); r = np.where(gone > .5, .85, r); g = g * (1 - np.maximum(k, gone))
    return c, clamp(r, .08, 1), clamp(g, 0, 1)

# ---------------------------------------------------------------- hair
def curl(p, a, b, r, k=62., side=1., deep=.0062, taper=.72):
    """A sausage curl from a to b, wound round a finger."""
    a, b = V(*a), V(*b); u = b - a; L = np.linalg.norm(u); u = u / L; e = p - a; h = clamp(e @ u, 0, L); x = np.cross(u, V(.1, .2, 1.)); x /= np.linalg.norm(x); y = np.cross(u, x); f = e - h[..., None] * u; an = np.arctan2(f @ y, f @ x)
    s = np.sin(an + side * h * k); rr = r * (1 - (1 - taper) * h / L); return length(f) - rr + deep * (.5 - .5 * s) ** 1.6 - .0016 * np.sin(an * 9 + side * h * k * 9 + 2 * np.sin(h * 90))
def comb(p, a, k): return (noise(p * V(*a)) - .5) * k + (noise(p * V(*a) * 2.1 + 3) - .5) * k * .6
def lock(p, seed=0.): return noise(p * V(420, 60, 420) + seed) * .6 + noise(p * V(900, 90, 900) + seed) * .4
def tint(P, N, ao, cav, tone, light=1.35):
    s = lock(P); a = np.outer(.42 + .85 * s, V(*tone)); a = a * (1 + (light - 1) * step(.2, .9, N[:, 1]))[:, None]; return a * (.20 + .80 * ao)[:, None] * clamp(.30 + .80 * cav, .25, 1.2)[:, None], .52 - .12 * s

# ---------------------------------------------------------------- dresses
def ring(p): return np.arctan2(p[..., 0], p[..., 2]), np.hypot(p[..., 0], p[..., 2])
class Frill:
    """A gathered strip of lace, one sheet of cloth. Round the skirt or the neck: y0 is where it is sewn on, h how far it hangs down."""
    def __init__(o, y0, h, R, n=26, out=.012, thick=.0036, amp=.0085, squash=.86, rows=(0, .3, .65, 1)): o.y0, o.h, o.R, o.n, o.out, o.thick, o.amp, o.sq, o.rows = y0, h, R, n, out, thick, amp, squash, rows
    def at(o, a, t, p): return o.R(p) + .006 + o.out * t ** .6 + o.amp * t * np.sin(a * o.n + 1.2 * np.sin(a * 5))
    def edge(o, a): return o.h * (.945 + .055 * np.cos(a * o.n * 2))
    def polar(o, p): return np.arctan2(p[..., 0], p[..., 2] / o.sq), np.hypot(p[..., 0], p[..., 2] / o.sq)
    def face(o, p): a, r = o.polar(p); t = clamp((o.y0 - p[..., 1]) / o.h, 0, 1); return (r - o.at(a, t, p)) * .72
    def sdf(o, p): a, r = o.polar(p); y = p[..., 1]; return smax(np.abs(o.face(p)) - o.thick, np.maximum(y - o.y0, o.y0 - o.edge(a) - y), .002)
    def grid(o):
        a = np.linspace(0, TAU, o.n * 4 + 1); out = []
        for k, t in enumerate((-1,) + tuple(o.rows)):
            y = o.y0 + .006 if t < 0 else o.y0 - t * o.edge(a); d = np.stack([np.sin(a), y + 0 * a, np.cos(a) * o.sq], -1); r = o.R(d) - .003 if t < 0 else o.at(a, clamp((o.y0 - y) / o.h, 0, 1), d) + o.thick / .72; out.append(np.stack([np.sin(a) * r, y + 0 * a, np.cos(a) * o.sq * r], -1))
        return [np.array(out)]
class Cuff(Frill):
    """The same round both wrists: c is where it is sewn on, and it hangs along u."""
    def __init__(o, c, u, r0, h, n=13, out=.020, thick=.0030, amp=.0050):
        u = V(*u); o.u = u / np.linalg.norm(u); x = np.cross(o.u, V(.1, .2, 1.)); o.x = x / np.linalg.norm(x); o.y = np.cross(o.u, o.x); o.c, o.r0, o.h, o.n, o.out, o.thick, o.amp, o.rows = V(*c), r0, h, n, out, thick, amp, (0, .5, 1)
    def polar(o, p): e = abx(p) - o.c; return np.arctan2(e @ o.y, e @ o.x), np.hypot(e @ o.y, e @ o.x), e @ o.u
    def at(o, a, k): return o.r0 + o.out * k + o.amp * k * np.sin(a * o.n)
    def edge(o, a): return o.h * (.95 + .05 * np.cos(a * o.n * 2))
    def face(o, p): a, r, t = o.polar(p); return (r - o.at(a, clamp(t / o.h, 0, 1))) * .75
    def sdf(o, p): a, r, t = o.polar(p); return smax(np.abs(o.face(p)) - o.thick, np.maximum(-t, t - o.edge(a)), .002)
    def grid(o):
        a = np.linspace(0, TAU, o.n * 4 + 1); g = []
        for k in (-1,) + o.rows: t = -.006 + 0 * a if k < 0 else k * o.edge(a); r = np.full_like(a, o.r0 - .008) if k < 0 else o.at(a, clamp(t / o.h, 0, 1)) + o.thick / .75; g.append(o.c + t[:, None] * o.u + (np.cos(a) * r)[:, None] * o.x + (np.sin(a) * r)[:, None] * o.y)
        g = np.array(g); return [g, g * V(-1, 1, 1)]
def sheets(i, frills):
    """Lace as sheets of its own, not carved out of a block: a thing this thin would come out in rags."""
    v, t, nn, off = [], [], [], 0
    def sdf(p): return np.min(np.stack([f.sdf(p) for f in frills]), 0)
    def face(p): d = np.stack([f.sdf(p) for f in frills]); return np.take_along_axis(np.stack([f.face(p) for f in frills]), d.argmin(0)[None], 0)[0]
    for f in frills:
        for g in f.grid():
            m, n = g.shape[:2]; q = (np.arange(m - 1)[:, None] * n + np.arange(n - 1)[None]).ravel(); tr = np.concatenate([np.stack([q, q + 1, q + n], -1), np.stack([q + 1, q + n + 1, q + n], -1)]); x = g.reshape(-1, 3); fn = np.cross(x[tr[:, 1]] - x[tr[:, 0]], x[tr[:, 2]] - x[tr[:, 0]]); N = np.zeros_like(x)
            for c in range(3): np.add.at(N, tr[:, c], fn)
            N = N.reshape(m, n, 3); e = N[:, 0] + N[:, -1]; N[:, 0] = N[:, -1] = e; N = N.reshape(-1, 3); N /= np.maximum(np.linalg.norm(N, axis=1), 1e-12)[:, None]; e = 1e-3; G = np.stack([f.face(x + e * np.eye(3)[k]) - f.face(x - e * np.eye(3)[k]) for k in range(3)], -1)
            if (N * G).sum() < 0: N = -N; tr = tr[:, ::-1]
            v.append(x); t.append(tr + off); nn.append(N); off += len(x)
    sdf.face = face; return i, sdf, np.concatenate(v), np.concatenate(t), np.concatenate(nn)
TAU = 2 * np.pi
BOD = ((.70, .80, .875, .96, 1.05, 1.10, 1.130, 1.155), (.130, .112, .104, .118, .128, .108, .068, .052), (.112, .092, .086, .098, .092, .074, .058, .050))
def bodice(p, grow=0.):
    y = p[..., 1]; A, B = np.interp(y, BOD[0], BOD[1]) + grow, np.interp(y, BOD[0], BOD[2]) + grow; d = (np.sqrt((p[..., 0] / A) ** 2 + (p[..., 2] / B) ** 2) - 1) * np.minimum(A, B) * .92; return smax(smax(d, y - 1.150, .008), .775 - y, .01)
def fold(p, hem=.13, wide=.300, waist=.108, folds=11, deep=.016, seed=0., squash=.86):
    """How far out the skirt is here, folds and all."""
    a = np.arctan2(p[..., 0], p[..., 2] / squash); y = p[..., 1]; t = clamp((.880 - y) / (.880 - hem), 0, 1); return at_skirt(hem, wide, waist)(y) + deep * t ** .7 * np.sin(a * folds + 1.4 * np.sin(a * 3 + seed) + 1.1 * np.sin(y * 7 + seed)) + .006 * t * (fbm(p * 8 + seed, 3) - .45) * 2
def skirt(p, **k):
    hem = k.get('hem', .13); q = k.get('squash', .86); a = np.arctan2(p[..., 0], p[..., 2] / q); r = np.hypot(p[..., 0], p[..., 2] / q); y = p[..., 1]; R = fold(p, **k); d = smax((r - R) * .80, y - .880, .006); d = smax(d, hem + .006 * np.cos(a * 5) - y, .004); return smax(d, np.where(y < hem + .16, -(r - R + .011) * .80, -1.), .002)
def at_skirt(hem, wide, waist=.108): return lambda y: waist + (wide - waist) * (1 - (1 - clamp((.880 - y) / (.880 - hem), 0, 1)) ** 1.9) ** .92
def sleeve(p, puff=.070, to=.62, cuff=.030, seed=0.):
    """Puffed at the shoulder, then close to the arm."""
    q = abx(p); m = SH * (1 - to * .5) + EL * (to * .5); d = ellipsoid(rz(q, .36, SH), SH + V(.010, -.052, 0), (puff, .082, puff * .92)); a = np.arctan2(q[..., 2], q[..., 0] - SH[0]); d = d + .0052 * np.sin(a * 13 + 2 * np.sin(q[..., 1] * 40 + seed)) * step(.02, .07, np.abs(q[..., 1] - 1.05) + .02); e = EL * (1 - to) + WR * to; d = smin(d, capsule(q, SH * .5 + EL * .5, EL, .036, .032), .014); d = smin(d, capsule(q, EL, e, .031, cuff), .010); return d + .0030 * np.sin(q[..., 1] * 130 + 5 * noise(q * 16 + seed)) * step(.99, .93, q[..., 1])
def arm(p):
    """Fired, like the head: a forearm with a dimple at the wrist and four fat fingers."""
    q = abx(p); d = capsule(q, EL * .80 + WR * .20, WR, .0220, .0165); u = V(.34, -.86, .38); u = u / np.linalg.norm(u); s = V(.62, .0, -.55); s = s - u * (s @ u); s /= np.linalg.norm(s); n = np.cross(u, s); h = WR + u * .034
    e = q - h; x, y, z = e @ s, e @ u, e @ n; pm = ellipsoid(np.stack([x, y, z], -1), (0, 0, 0), (.0215, .0275, .0115)); d = smin(d, pm, .008)
    for i, (o, l, r) in enumerate(((-.0150, .030, .0052), (-.0050, .036, .0056), (.0055, .034, .0055), (.0152, .027, .0050))): a = h + s * o + u * .020; b = a + u * l * .55 + n * .006 + s * o * .10; c = b + u * l * .45 + n * .015; d = smin(d, np.minimum(capsule(q, a, b, r * 1.12, r), capsule(q, b, c, r, r * .82)), .0022)
    a = h - s * .018 - u * .006; b = a - s * .012 + u * .020 + n * .008; return smin(d, capsule(q, a, b, .0068, .0052), .004) + .0009 * bump(np.abs((q - WR) @ u), .004)
def leg(p, boots=True):
    q = abx(p); d = capsule(q, HI, KN, .052, .040); d = smin(d, capsule(q, KN + V(0, -.02, -.006), AN + V(0, .10, 0), .040, .027), .012); t = capsule(q, AN + V(0, .06, 0), AN + V(0, .0, .004), .029, .032); t = smin(t, ellipsoid(q, AN + V(.003, -.042, .052), (.036, .034, .074)), .016); t = smax(t, .0095 - q[..., 1], .003); t = np.minimum(t, smax(smax(ellipsoid(q, AN + V(.003, -.062, .044), (.041, .030, .086)), .016 - q[..., 1], .001), .0 - q[..., 1], .001)); t = np.minimum(t, smax(np.abs(q[..., 1] - .017) - .017, length((q - AN - V(0, 0, -.020)) * V(1, 0, 1)) - .028, .003))
    return smin(d, t, .004)
def bow(p, c, r=.05, flat=.30, seed=0., tail=.0):
    e = p - V(*c); q = abx(e); d = ellipsoid(rz(q, .22, (0, 0, 0)), (r * .95, 0, 0), (r, r * .56, r * flat)); a = np.arctan2(q[..., 1], q[..., 0] + 1e-6); d = d + r * .055 * np.sin(a * 11 + seed) * step(r * 1.5, r * .4, q[..., 0]); d = smax(d, -ellipsoid(rz(q, .22, (0, 0, 0)), (r * 1.25, 0, 0), (r * .55, r * .30, r * flat * 2)), .003); d = smin(d, ellipsoid(e, (0, 0, r * .06), (r * .26, r * .30, r * .30)), .004)
    if tail: d = np.minimum(d, smax(np.abs(q[..., 2] - r * .10 * np.sin(q[..., 1] * 60 / max(r, .01) * .05)) - .0032, np.abs(q[..., 0] - r * .25 + q[..., 1] * .55) - r * .30 + 0 * d, .002) + np.maximum(np.maximum(e[..., 1], -tail - e[..., 1]), 0) * 1.)
    return d

ROSE = dict(hem=.150, wide=.285, folds=12); CURLS = dict(hem=.125, wide=.295, folds=14, seed=2.); GOWN = dict(hem=.035, wide=.265, waist=.112, folds=10, deep=.020, seed=5.); PENNY = dict(hem=.395, wide=.262, folds=16, deep=.018, seed=7.)

# ---------------------------------------------------------------- stuff
def weave_(p, k=900.): return np.sin(p[..., 0] * k) * np.sin(p[..., 1] * k) * np.sin(p[..., 2] * k + 1)
def satin(P, N, ao, tone, sheen=.35, dirt=.6):
    w = fbm(P * V(26, 7, 26), 4); c = np.outer(.66 + .55 * w, V(*tone)); c = c * (1 + sheen * step(.35, .75, noise(P * V(34, 6, 34) + 5)))[:, None]; m = clamp((1 - ao) * 1.2 - .1 + .8 * (fbm(P * 6 + 2, 4) - .48), 0, 1) * dirt; c = mix(c, V(.33, .235, .130) * (.8 + .4 * noise(P * 90))[:, None], m * .62); return c * shade(ao), clamp(.50 - .10 * w + .4 * m, .2, 1)
def lace(P, tone=(.80, .735, .61), k=1.):
    a, r = ring(P); u = a * .24 * k; v = P[:, 1]; s = .017; i = np.mod(u / s, 1) - .5; j = np.mod(v / s + .5 * np.floor(u / s), 1) - .5; d = np.hypot(i, j); fl = .20 + .07 * np.cos(np.arctan2(j, i) * 5); hole = step(.05, .0, np.abs(d - .36) - .055) * .0 + step(.36, .42, d) * step(.5, .3, np.abs(np.mod(u / s * 4, 1) - .5) + np.abs(np.mod(v / s * 4, 1) - .5)); petal = step(fl + .03, fl - .03, d); return np.outer(.62 + .42 * petal, V(*tone)), petal, hole
def plastron(P, a, A, wide=.036):
    """A strip of lace down the front, with a row of small pearl buttons."""
    L, pe, ho = lace(P * V(1.4, 1, 1)); on = step(wide + .003, wide, np.abs(P[:, 0]) + .004 * np.cos(P[:, 1] * 260)) * (P[:, 2] > .02) * step(.862, .872, P[:, 1]); a = mix(a, L * shade(A), on); y = np.mod(P[:, 1], .036) - .018; b = step(.0075, .0062, np.hypot(P[:, 0], y)) * on; return mix(a, V(.86, .82, .74) * 1.0, b)
def print_(P, base, spots, k=.034, leafs=(.22, .27, .15)):
    """Small flowers, printed on cotton."""
    a, r = ring(P); u = a * .25; v = P[:, 1]; i, j = np.floor(u / k), np.floor(v / k + .5 * np.mod(np.floor(u / k), 2)); h = noise(np.stack([i * 3.7, j * 5.3, 0 * i], -1)); x = np.mod(u / k, 1) - .5 - .22 * (h - .5); y = np.mod(v / k + .5 * np.mod(np.floor(u / k), 2), 1) - .5 - .22 * (noise(np.stack([i * 2.1, j * 7.7, 0 * i + 4], -1)) - .5); d = np.hypot(x, y); t = np.arctan2(y, x) + h * 6; c = np.tile(V(*base), (len(P), 1)); c = mix(c, leafs, step(.02, -.02, d - .33 * np.abs(np.cos(t * 1.5 + 1)) ** 3) * .8); f = step(.02, -.02, d - .20 - .055 * np.cos(t * 5)); c = mix(c, spots, f); return mix(c, [.78, .62, .22], step(.07, .04, d))
def boots(P, tone=(.040, .030, .026)): return np.outer(.8 + .5 * fbm(P * 30, 3), V(*tone)), .34 + .3 * fbm(P * 50, 3)
def stocking(P, tone=(.70, .655, .56)): return np.outer(.72 + .3 * noise(P * V(500, 40, 500)) + .1 * fbm(P * 20, 3), V(*tone)), np.full(len(P), .95)

# ---------------------------------------------------------------- putting one together
def shell(i, f, lo, hi, st, n, under=None):
    v, t = mesh_region(f, lo, hi, st, n); t, nn = orient(f, v, t)
    if under is not None:                                            # leave out what is well inside something else
        keep = under(v) > -.006; t = t[keep[t].any(1)]; u = np.unique(t); m = np.zeros(len(v), int); m[u] = np.arange(len(u)); v, nn, t = v[u], nn[u], m[t]
    return i, f, v, t, nn
def inhead(f): return lambda p: f(p - HC)
ROOM = {0: 2.1, 4: .8, 5: .8}
def make(name, parts, paint, fine, rigid, skirt_=(), size=1024, more={}, jaw=False, cut=None, room=ROOM):
    LACE.clear(); LACE.update(q[0] for q in parts if len(q) == 2); sh = [sheets(q[0], q[1]()) if len(q) == 2 else shell(*q) for q in parts]; print(name, [len(s[3]) for s in sh], flush=True); bake(name, sh, size, paint, fine, bones(jaw), .05, 1.4, weigh(rigid, skirt_, cut), 1.3, more, room)
HEADBOX = ((-.125, 1.140, -.140), (.125, 1.460, .130))
def shade(A, low=.42): return (low + (1 - low) * A)[:, None]
def cloth_fine(p, k, hard): return 0 * p[..., 0] if k in hard else (fbm(p * V(60, 30, 60), 3) - .45) * .0016 + weave_(p, 1500) * .00012

# ================================================================ rose: a straw hat, ringlets, a pink dress with lace. The one that falls
def cap(p, k=.0085, front=.034, seed=0.):
    """Hair laid over the skull from a parting: everything starts from here."""
    q = abx(p); x, y, z = p[..., 0], p[..., 1], p[..., 2]; d = ellipsoid(p, (0, .038, -.012), (.1155, .1185, .1235)) - k; w = np.arctan2(z + .02, q[..., 0]); d = d - .0040 * np.sin(w * 15 + 1.6 * np.sin(y * 40 + seed) + 14 * (y - .05)) * step(.0, .05, q[..., 0] + .02) - comb(p, (260, 60, 260), .0030)
    line_ = front + .055 * (1 - (clamp(q[..., 0] / .085, 0, 1)) ** 2) ** .5; cut = np.minimum(line_ - y, z - .012); return smax(smax(d, cut, .006), -.095 - .5 * z - y, .008)
def rose_wig(p):
    q = abx(p); d = cap(p); n = 9
    for i in range(n): t = i / (n - 1); a = .98 + t * 2.10; r = .1200; c = V(np.sin(a) * r, .012 - .030 * t, np.cos(a) * r * .98 - .018); e = c + V(np.sin(a) * .032, -.165 - .022 * np.sin(i * 2.1), np.cos(a) * .024 - .010 * (1 - t)); d = smin(d, curl(q, c + V(0, .040, 0), e, .0225, 64 + 3 * (i % 3), 1 if i % 2 else -1), .005)
    return d
def rose_hat(p):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]; u = rx(p, -.20, (0, .10, 0)); a = np.arctan2(u[..., 0], u[..., 2] + .012); r = np.hypot(u[..., 0], u[..., 2] + .012); y = u[..., 1]
    crown = smax(np.abs(ellipsoid(u, (0, .086, -.012), (.1230, .0900, .1290))) - .0028, .098 - y, .004); rr = r / (1 + .10 * np.cos(a * 2)); brim = .098 - .055 * ((rr - .11) / .1) * np.cos(a * 2) * .35 - .018 * ((rr - .11) / .1) ** 2 + .006 * np.sin(a * 3 + 1); b = smax(np.abs(y - brim) * .85 - .0028, np.maximum(rr - .206, .112 - rr), .003); d = np.minimum(crown, b); return d + .0011 * np.sin(rr * 1050 + 120 * step(.10, .13, y) * (y - .10) * 9)
def rose_trim(p):
    """The lace round the brim, a silk band, and the flowers on it."""
    u = rx(p, -.20, (0, .10, 0)); a = np.arctan2(u[..., 0], u[..., 2] + .012); r = np.hypot(u[..., 0], u[..., 2] + .012); y = u[..., 1]; rr = r / (1 + .10 * np.cos(a * 2)); brim = .098 - .055 * ((rr - .11) / .1) * np.cos(a * 2) * .35 - .018 * ((rr - .11) / .1) ** 2 + .006 * np.sin(a * 3 + 1); w = clamp((rr - .180) / .050, 0, 1)
    l = smax(np.abs(y - brim - .004 - .010 * w * np.sin(a * 31) + .010 * w * w) * .7 - .0026, np.maximum(rr - .232 - .004 * np.cos(a * 62), .178 - rr), .002); band = smax(np.abs(r - .1235) - .0050, np.abs(y - .1130) - .0120, .003); d = np.minimum(l, band)
    for i, (t, h, s) in enumerate(((.42, .125, .026), (.70, .130, .020), (.12, .127, .021), (.94, .122, .015), (-.12, .123, .015))):
        c = V(np.sin(t) * .132, h, np.cos(t) * .132 - .012); e = u - c; k = length(e); an = np.arctan2(e[..., 1], e[..., 0] * np.cos(t) - e[..., 2] * np.sin(t)); d = np.minimum(d, k - s * (.72 + .20 * np.cos(an * 5 + i + k / s * 5) + .12 * np.cos(k / s * 9)))
    return d
def rose_dress(p):
    q = abx(p); d = smin(bodice(p), skirt(p, **ROSE), .012); d = smin(d, sleeve(p), .010); sash = smax(np.abs(np.hypot(p[..., 0] / 1.0, p[..., 2] / .86) - np.interp(p[..., 1], (.80, .88), (.128, .116))) - .009, np.abs(p[..., 1] - .845) - .022, .004) - .0016 * np.sin(p[..., 1] * 420); return np.minimum(d, sash)
def rose_lace(): R = lambda p: fold(p, **ROSE); return [Frill(.340, .105, R, 24), Frill(.255, .100, R, 26), Frill(.172, .100, R, 28), Frill(1.128, .062, lambda p: .066, 17, .050, amp=.0055, squash=.84), Cuff(EL * .42 + WR * .58, WR - EL, .031, .050)]
def rose_bows(p): return np.minimum(np.minimum(bow(p, (.0, .845, -.125), .062, .30, 1., .12), bow(p, (.155, .345, .195), .030)), np.minimum(bow(p, (-.185, .340, .165), .030, .3, 2.), bow(p, (0, 1.082, .108), .022)))
CR = [(.012, .100), (.030, .062), (.040, .030), (.060, -.004), (.056, -.034), (.071, -.058), (.066, -.086)]
def cracked(P):
    """What the fall does to her: from the hairline through the eye and over the cheek, and a piece that is gone."""
    q = P[:, :2] + .004 * (np.stack([noise(P * 90), noise(P * 90 + 5)], -1) - .5); d = np.full(len(P), 1.)
    for L in (CR, [(.060, -.004), (.083, .010), (.098, .028)], [(.056, -.034), (.036, -.050), (.022, -.052)], [(.030, .062), (.052, .078), (.066, .100)]):
        for a, b in zip(L[:-1], L[1:]): a, b = np.array(a), np.array(b); e = q - a; u = b - a; h = np.clip(e @ u / (u @ u), 0, 1); d = np.minimum(d, np.linalg.norm(e - h[:, None] * u, axis=1))
    f = P[:, 2] > .0; return step(.0017, .0006, d) * f, step(.0085, .0072, np.hypot((q[:, 0] - .071), (q[:, 1] + .052) * 1.2) + .003 * (noise(P * 160) - .5)) * f
def rose():
    b = [(0, inhead(child), *HEADBOX, .0026, 2700, None), (1, inhead(rose_wig), (-.185, 1.090, -.185), (.185, 1.470, .140), .0032, 3400, None), (2, inhead(rose_hat), (-.24, 1.32, -.25), (.24, 1.50, .24), .0036, 1200, None), (3, inhead(rose_trim), (-.27, 1.28, -.28), (.27, 1.49, .28), .0034, 2200, None),
         (4, rose_dress, (-.33, .10, -.30), (.33, 1.17, .30), .0052, 3000, None), (5, rose_lace), (6, rose_bows, (-.23, .60, -.18), (.20, 1.12, .24), .0036, 700, None), (7, arm, (-.32, .60, -.03), (.32, .82, .13), .0026, 1300, None), (8, leg, (-.13, -.005, -.07), (.13, .66, .16), .0040, 700, None)]
    def fine(p, k): h = p - HC; return 0 * p[..., 0] if k in (0, 7) else (lock(p) - .5) * .0016 if k == 1 else np.sin(np.hypot(h[..., 0], h[..., 2]) * 1700 + h[..., 1] * 1700) * .0005 if k == 2 else cloth_fine(p, k, ())
    def look(tone, print2, skin_=(.86, .665, .575), hair=(.300, .170, .072), silk=(.60, .16, .22), eyes=None, crack=None, straw=(.62, .46, .22)):
        def paint(p, n, ao, cav, s):
            c = np.zeros((len(p), 3)); r = np.full(len(p), .8); g = np.zeros(len(p))
            for i in range(9):
                k = s == i; P = p[k]; N, A, K = n[k], ao[k], cav[k]
                if not k.any(): continue
                if i == 0: a, b, e = glaze(P - HC, N, A, skin_, crack=crack); c[k], r[k], g[k] = a * (.45 + .55 * A)[:, None], b, e
                elif i == 1: c[k], r[k] = tint(P, N, A, K, hair)
                elif i == 2: h = P - HC; w = np.sin(np.hypot(h[:, 0], h[:, 2]) * 1050) * .5 + .5; c[k] = np.outer((.62 + .40 * w + .3 * (fbm(P * 40, 3) - .45)), V(*straw)) * (.3 + .7 * A)[:, None]; r[k] = .8
                elif i == 3: h = rx(P - HC, -.20, (0, .10, 0)); rr = np.hypot(h[:, 0], h[:, 2] + .012); t = np.arctan2(h[:, 0], h[:, 2] + .012); L, pe, ho = lace(P); fl = (h[:, 1] > .104) & (rr < .172) & (np.abs(t - .40) < .72); out = np.hypot(rr - .132, h[:, 1] - .127); band = (rr < .134) & ~(fl & (out > .004)); a = np.where(fl[:, None], np.outer(.55 + .7 * noise(P * 130), V(*silk) * 1.15), np.where(band[:, None], np.outer(.7 + .4 * noise(P * V(30, 300, 30)), V(*tone)), L)); c[k] = a * (.28 + .72 * A)[:, None]; r[k] = .85
                elif i == 4:
                    a, b = satin(P, N, A, tone); d2 = P[:, 1] < .820; pr = np.outer(.8 + .3 * fbm(P * V(26, 7, 26), 4), V(1, 1, 1)) * print_(P, print2, silk, .030); t = np.arctan2(P[:, 0], P[:, 2]); pr = pr * (1 - .20 * step(.0, .5, np.sin(t * 60)))[:, None]; pr = mix(pr, V(.33, .235, .130), clamp((1 - A) * 1.2 - .1 + .9 * (fbm(P * 6 + 2, 4) - .46), 0, 1) * .5) * (.30 + .70 * A)[:, None]; w = d2 & (np.abs(P[:, 0]) < .30); a = plastron(P, a, A); c[k] = np.where(w[:, None], pr, a); r[k] = np.where(w, .88, b)
                elif i == 5: L, pe, ho = lace(P); m = clamp(.9 * (fbm(P * 7 + 2, 4) - .44) + .35 * step(.20, .10, P[:, 1]), 0, 1); c[k] = mix(L, V(.38, .29, .17), m * .7) * shade(A, .5); r[k] = .95
                elif i == 6: a, b = satin(P, N, A, np.array(silk) * 1.05); c[k], r[k] = a, b
                elif i == 7: a, b, e = glaze(P * V(1, 1, 1) + V(0, 0, 9), N, A, skin_, blush=0, lash=False); c[k], r[k], g[k] = np.array(skin_) * (.86 + .2 * fbm(P * 26, 3))[:, None] * (.35 + .65 * A)[:, None], .22 + .2 * fbm(P * 40, 3), 1
                elif i == 8: a, b = stocking(P); e, f = boots(P); w = P[:, 1] < AN[1] + .060; c[k] = np.where(w[:, None], e, a) * (.3 + .7 * A)[:, None]; r[k] = np.where(w, f, b)
            return c, clamp(r, .06, 1), g
        return paint
    red = look((.61, .285, .335), (.70, .56, .50)); make('doll_rose', b, red, fine, {0: 'head', 1: 'head', 2: 'head', 3: 'head', 7: ARM, 8: LEG}, (4, 5, 6), cut=ROSE, more={'doll_rose_broken': look((.61, .285, .335), (.70, .56, .50), crack=cracked), 'doll_blue': look((.235, .330, .440), (.52, .56, .57), (.88, .70, .62), (.110, .062, .036), (.12, .18, .36), straw=(.40, .28, .16))})

# ================================================================ the others
def full(name, parts, spec, looks, rigid, skirt_=(), jaw=False, hard=(0,), size=1024, hairy=(1,), extra=None, cut=None, room=ROOM):
    """spec(look): what each shell is painted with, one function (P, N, A, K) each, giving colour, roughness, glaze."""
    def painter(look):
        S_ = spec(look)
        def paint(p, n, ao, cav, s):
            c = np.zeros((len(p), 3)); r = np.full(len(p), .8); g = np.zeros(len(p))
            for i, f in enumerate(S_):
                k = s == i
                if k.any(): o = f(p[k], n[k], ao[k], cav[k]); c[k], r[k] = o[0], o[1]; g[k] = o[2] if len(o) > 2 else 0
            return clamp(c, 0, 1), clamp(r, .06, 1), g
        return paint
    names = list(looks); fine = lambda p, k: (lock(p) - .5) * .0016 if k in hairy else extra(p, k) if extra and k in hard else cloth_fine(p, k, hard); make(name, parts, painter(looks[names[0]]), fine, rigid, skirt_, size, {n: painter(looks[n]) for n in names[1:]}, jaw, cut, room)
def m_face(L): return lambda P, N, A, K: (lambda o: (o[0] * shade(A, .45), o[1], o[2]))(glaze(P - HC, N, A, **L['face']))
def m_hand(L): t = L['face'].get('tone', (.86, .665, .575)); return lambda P, N, A, K: (np.outer(.86 + .2 * fbm(P * 26, 3), V(*t)) * shade(A, .35), .22 + .2 * fbm(P * 40, 3), np.ones(len(P)))
def m_hair(t): return lambda P, N, A, K: tint(P, N, A, K, t)
def m_satin(t, front=None, **k): return lambda P, N, A, K: (lambda o: (plastron(P, o[0], A) if front else o[0], o[1]))(satin(P, N, A, t, **k))
def m_lace(t=(.80, .735, .61), old=.7): return lambda P, N, A, K: (mix(lace(P, t)[0], V(.38, .29, .17), clamp(.9 * (fbm(P * 7 + 2, 4) - .44) + .35 * step(.20, .10, P[:, 1]), 0, 1) * old) * shade(A, .5), np.full(len(P), .95))
def m_legs(sock=(.70, .655, .56), shoe=(.040, .030, .026), top=.060, skin_=None):
    def f(P, N, A, K):
        a, b = stocking(P, sock); e, h = boots(P, shoe); w = P[:, 1] < AN[1] + top
        if skin_ is not None: bare = P[:, 1] > .235; a = np.where(bare[:, None], np.outer(.9 + .15 * fbm(P * 20, 3), V(*skin_)), a); b = np.where(bare, .28, b)
        return np.where(w[:, None], e, a) * shade(A, .3), np.where(w, h, b)
    return f
LIMBS = [(arm, (-.32, .60, -.03), (.32, .92, .13), .0026, 1300, None), (leg, (-.13, -.005, -.07), (.13, .66, .16), .0040, 700, None)]
def number(L): return [(i, *q) if isinstance(q, tuple) else (i, q) for i, q in enumerate(L)]

# ---- curls: auburn ringlets and an enormous bow; white lace all over
def curls_wig(p):
    q = abx(p); d = cap(p, .0120, .006, 2.); n = 10
    for i in range(n): t = i / (n - 1); a = .86 + t * 2.22; r = .1220; c = V(np.sin(a) * r, .030 - .030 * t, np.cos(a) * r * .98 - .018); e = c + V(np.sin(a) * .046, -.235 - .030 * np.sin(i * 2.7), np.cos(a) * .040 - .012 * (1 - t)); d = smin(d, curl(q, c + V(0, .040, 0), e, .0245, 58 + 4 * (i % 3), 1 if i % 2 else -1, .0070, .60), .005)
    return d
def big_bow(p): return bow(rx(p, -.35, (0, .15, 0)), (.0, .152, .030), .098, .34, 2.)
def curls_dress(p): d = smin(bodice(p, .003), skirt(p, **CURLS), .012); return smin(d, sleeve(p, .074, .20, .046, 3.), .010)
def curls_lace(): R = lambda p: fold(p, **CURLS); return [Frill(.500, .118, R, 24), Frill(.385, .132, R, 27), Frill(.258, .160, R, 30), Frill(1.118, .088, lambda p: .088, 20, .060, amp=.0065, squash=.80), Cuff(EL * .82 + WR * .18, WR - EL, .044, .070, 13, .028)]
def curls_sash(p): s_ = smax(np.abs(np.hypot(p[..., 0], p[..., 2] / .86) - np.interp(p[..., 1], (.80, .88), (.130, .118))) - .009, np.abs(p[..., 1] - .845) - .026, .004) - .0016 * np.sin(p[..., 1] * 420); return np.minimum(s_, np.minimum(bow(p, (0, .845, -.132), .080, .30, 1., .16), bow(p, (0, 1.060, .112), .026)))
def curls():
    P = number([(inhead(child), *HEADBOX, .0026, 2700, None), (inhead(curls_wig), (-.205, 1.020, -.200), (.205, 1.470, .140), .0033, 4600, None), (inhead(big_bow), (-.21, 1.36, -.10), (.21, 1.54, .16), .0032, 600, None), (curls_dress, (-.34, .09, -.31), (.34, 1.17, .31), .0052, 2800, None), curls_lace, (curls_sash, (-.18, .58, -.20), (.18, 1.10, .15), .0036, 800, None)] + LIMBS)
    spec = lambda L: [m_face(L), m_hair(L['hair']), m_satin(L['bow']), m_satin(L['dress'], 1), m_lace(L['lace']), m_satin(L['bow']), m_hand(L), m_legs(L['sock'])]
    full('doll_curls', P, spec, {'doll_curls': dict(face=dict(tone=(.88, .73, .66), lip=(.56, .10, .10), brow=(.30, .13, .06), blush=.5, old=.75), hair=(.330, .115, .050), bow=(.42, .055, .045), dress=(.66, .60, .50), lace=(.80, .74, .62), sock=(.70, .655, .56)),
        'doll_fern': dict(face=dict(tone=(.84, .66, .56), lip=(.64, .16, .13), brow=(.42, .28, .13), old=.9), hair=(.560, .390, .170), bow=(.095, .175, .105), dress=(.110, .190, .120), lace=(.62, .56, .42), sock=(.62, .57, .46))}, {0: 'head', 1: 'head', 2: 'head', 6: ARM, 7: LEG}, (3, 4, 5), hard=(0, 6), cut=CURLS)

# ---- bonnet: lace round her face, tied under the chin; a long gown
def long_hair(p):
    q = abx(p); d = cap(p, .0060, .030, 1.); s_ = ellipsoid(p, (0, -.110, -.048), (.1050, .1750, .0720)); a = np.arctan2(q[..., 0], -p[..., 2]); s_ = s_ - .0050 * np.sin(a * 17 + 5 * np.sin(p[..., 1] * 20)) - comb(p, (260, 40, 260), .0040); s_ = smax(s_, p[..., 2] - .030, .010); return smin(d, s_, .012)
def bonnet_hat(p):
    q = abx(p); x, y, z = p[..., 0], p[..., 1], p[..., 2]; d = ellipsoid(p, (0, .030, -.022), (.1330, .1380, .1380)); a = np.arctan2(x, y - .01); d = d - .0045 * np.sin(a * 24 + 3 * noise(p * 14)) * step(-.13, -.02, z); d = np.maximum(np.abs(d) - .0030, z - .036); d = smax(d, -.090 - .45 * z - y, .008)
    r = np.hypot(x * 1.03, y - .012); f = clamp((z - .020) / .060, 0, 1); w = np.sin(a * 27 + 1.1 * np.sin(a * 4)); e = smax(np.abs(r - .1230 - .034 * f - .0085 * f * w) * .72 - .0030, np.maximum(.016 - z, z - .078 - .006 * np.cos(a * 54)), .003); e = np.maximum(e, -.070 - y); f2 = clamp((z - .006) / .040, 0, 1); e2 = smax(np.abs(r - .1360 - .030 * f2 - .0070 * f2 * np.sin(a * 23)) * .72 - .0030, np.maximum(.004 - z, z - .046), .003); return np.minimum(np.minimum(d, e), np.maximum(e2, -.070 - y))
def bonnet_ties(p): q = abx(p); d = capsule(q * V(1, 1, 1), (.112, -.060, .020), (.020, -.150, .062), .0100, .0075); return np.minimum(d, bow(p, (0, -.158, .076), .050, .30, 1., .13))
def gown_(p):
    d = smin(bodice(p, .002), skirt(p, **GOWN), .016); d = smin(d, sleeve(p, .060, .80, .033, 6.), .010); y = p[..., 1]; return d - .0022 * bump(np.mod(y, .030) - .015, .0045) * step(.42, .40, y) * step(.24, .26, y)
def gown_lace(): R = lambda p: fold(p, **GOWN); return [Frill(.190, .172, R, 25, .018), Frill(1.128, .150, lambda p: .070, 22, .080, amp=.0075, squash=.80), Frill(1.135, .075, lambda p: .062, 18, .050, amp=.0055, squash=.84), Cuff(EL * .26 + WR * .74, WR - EL, .032, .046)]
def bonnet():
    P = number([(inhead(child), *HEADBOX, .0026, 2700, None), (inhead(long_hair), (-.14, .98, -.17), (.14, 1.47, .12), .0036, 1500, None), (inhead(bonnet_hat), (-.20, 1.18, -.18), (.20, 1.50, .10), .0036, 3600, None), (inhead(bonnet_ties), (-.14, .98, -.02), (.14, 1.26, .13), .0032, 700, None), (gown_, (-.32, .02, -.29), (.32, 1.17, .29), .0052, 2600, None), gown_lace] + LIMBS)
    spec = lambda L: [m_face(L), m_hair(L['hair']), m_lace(L['lace']), m_satin(L['silk']), m_satin(L['dress']), m_lace(L['lace']), m_hand(L), m_legs(L['sock'])]
    full('doll_bonnet', P, spec, {'doll_bonnet': dict(face=dict(tone=(.90, .73, .65), lip=(.60, .15, .14), brow=(.20, .10, .06), blush=.75, old=.7), hair=(.115, .058, .032), silk=(.70, .47, .37), dress=(.72, .48, .385), lace=(.82, .75, .62), sock=(.7, .65, .56)),
        'doll_mourning': dict(face=dict(tone=(.90, .82, .76), lip=(.34, .07, .08), brow=(.05, .04, .04), blush=.18, old=1.1), hair=(.050, .040, .038), silk=(.040, .036, .040), dress=(.048, .043, .050), lace=(.075, .066, .072), sock=(.05, .045, .045))}, {0: 'head', 1: 'head', 2: 'head', 3: 'head', 6: ARM, 7: LEG}, (4, 5), hard=(0, 6), cut=GOWN)

# ---- Penny Prattle: pressed sawdust and paint instead of porcelain, two small teeth, a great many curls. She talks
def penny_wig(p):
    q = abx(p); d = cap(p, .0130, .030, 4.); n = 8
    for j, (y0, l, r0) in enumerate(((.036, .080, .134), (-.028, .086, .142))):
        for i in range(n): t = i / (n - 1); a = (.80 if j == 0 else .92) + t * 2.30; r = r0; c = V(np.sin(a) * r, y0 + .012 * np.sin(i * 2.3), np.cos(a) * r * .92 - .020); u = V(np.cos(a) * .30, -1, -np.sin(a) * .30) + V(0, 0, .1); u /= np.linalg.norm(u); d = smin(d, curl(q, c + V(0, .012, 0), c + u * l, .0270, 66 + 6 * (i % 3), 1 if (i + j) % 2 else -1, .0072, .86), .004)
    for i in range(3): a = .16 + i * .30; c = V(np.sin(a) * .098, .112 - .018 * i, np.cos(a) * .094); d = smin(d, curl(q, c + V(-.020, .012, .0), c + V(.022, -.012, .008), .0165, 90, 1, .0050, .9), .004)
    return smin(d, curl(p, (-.034, .158, .020), (.036, .164, .018), .0250, 60, 1, .0065, 1.), .006)
def penny_bow(p): return np.minimum(bow(rx(p, -.2, (0, .15, 0)), (0, .182, .046), .046, .34, 1.), bow(p, (.128, .070, .034), .030, .34, 2.))
def penny_dress(p): d = smin(bodice(p, .002), skirt(p, **PENNY), .012); return smin(d, sleeve(p, .078, .02, .044, 8.), .010)
def penny_lace(): R = lambda p: fold(p, **PENNY); return [Frill(.470, .095, R, 30, .014), Frill(.560, .072, R, 28, .012), Frill(1.122, .070, lambda p: .078, 21, .056, amp=.0060, squash=.82), Cuff(EL * 1.02 - WR * .02 + V(0, .012, 0), WR - EL, .042, .040, 13, .020)]
def penny_socks(p): q = abx(p); return smax(np.abs(np.hypot(q[..., 0] - AN[0] - .001, p[..., 2] + .004) - .0330 - .0018 * np.sin(np.arctan2(p[..., 2], q[..., 0] - AN[0]) * 16)) - .0050, np.abs(p[..., 1] - .215) - .014, .003)
def knickers(p): q = abx(p); d = ellipsoid(p, (0, .690, 0), (.118, .100, .100)); d = smin(d, capsule(q, HI + V(0, 0, 0), HI * .55 + KN * .45, .062, .058), .02); return d + .0030 * np.sin(np.arctan2(p[..., 2], q[..., 0] - .066) * 15) * step(.60, .50, p[..., 1])
def penny_legs(p):
    q = abx(p); d = capsule(q, HI, KN, .054, .042); d = smin(d, capsule(q, KN + V(0, -.02, -.006), AN + V(0, .10, 0), .042, .028), .012) + .0012 * bump(length((q - KN - V(0, 0, .040)) * V(1, 1.4, .5)), .012); d = np.minimum(d, capsule(q, AN + V(0, .12, -.002), AN + V(0, .02, 0), .031, .029)); f = smin(ellipsoid(q, AN + V(.003, -.044, .048), (.035, .032, .070)), capsule(q, AN, AN + V(0, -.04, -.012), .028, .029), .012); f = smax(f, .006 - q[..., 1], .003); f = np.minimum(f, smax(np.abs(np.abs((q[..., 1] - AN[1] + .012) + .35 * (q[..., 2] - .02)) - 0) - .006, length((q - AN - V(0, 0, .008)) * V(1, 0, .8)) - .034, .002)); return smin(d, f, .003)
def penny():
    face = lambda p: child(p, True); P = number([(inhead(face), *HEADBOX, .0025, 3000, None), (inhead(penny_wig), (-.22, 1.13, -.21), (.22, 1.52, .15), .0032, 4600, None), (inhead(baby_teeth), (-.02, 1.22, .06), (.02, 1.25, .105), .0011, 500, None), (inhead(penny_bow), (-.09, 1.33, -.01), (.18, 1.54, .10), .0026, 600, None), (penny_dress, (-.31, .36, -.28), (.31, 1.17, .28), .0050, 2800, None), penny_lace, (lambda p: np.minimum(knickers(p), penny_socks(p)), (-.16, .19, -.12), (.16, .80, .12), .0044, 1100, None), LIMBS[0], (penny_legs, (-.13, -.002, -.07), (.13, .70, .15), .0038, 1100, None)])
    t = (.86, .585, .450); f = dict(tone=t, lip=(.66, .115, .095), brow=(.42, .27, .13), blush=.80, old=1.0, open_=True, matt=.05)
    def teeth_(Q, N, A, K): T_ = Q[:, 1] > HC[1] - .0662; return np.where(T_[:, None], V(.86, .82, .72), V(.50, .13, .12)) * shade(A, .35), np.where(T_, .18, .35), np.where(T_, 1., 0.)
    def legs_(Q, N, A, K): a = np.outer(.92 + .15 * fbm(Q * 22, 3), V(*t)); sock = step(.216, .212, Q[:, 1]); a = mix(a, V(.80, .78, .72), sock); s_ = (Q[:, 1] < AN[1] - .006) & ((Q[:, 2] > .03) | (Q[:, 1] < AN[1] - .012)) | (np.abs(Q[:, 1] - AN[1] + .012 + .35 * (Q[:, 2] - .02)) < .007) & (Q[:, 1] < AN[1] + .03); a = np.where(s_[:, None], V(.62, .58, .52), a); return a * shade(A, .35), np.where(s_, .30, np.where(sock > .5, .95, .26)), np.where(s_ | (sock < .5), .8, 0.)
    blue = (.36, .475, .560); full('doll_penny', P, lambda L: [m_face(L), m_hair((.62, .43, .19)), teeth_, m_satin((.62, .34, .36)), m_satin(blue, 1, dirt=.8), m_lace((.76, .74, .66), .9), m_satin((.70, .66, .57)), m_hand(L), legs_], {'doll_penny': dict(face=f)}, {0: 'head', 1: 'head', 2: 'head', 3: 'head', 6: 'hips', 7: ARM, 8: LEG}, (4, 5), hard=(0, 2, 7, 8), cut=PENNY, room={0: 2.1, 2: 2., 4: .8, 5: .8, 6: .5})

# ================================================================ the boys: limewood, seven coats of paint, and a slot on both sides of the chin
SLOT = .0385
def lipline(x): return -.0640 + 5.2 * x * x
def carved(p):
    q = abx(p); y, z = p[..., 1], p[..., 2]; d = ellipsoid(p, (0, .036, -.012), (.1020, .1150, .1150)); d = smin(d, ellipsoid(p, (0, -.050, .014), (.0800, .0780, .0820)), .034)
    d = smin(d, ellipsoid(q, (.0490, -.0300, .0640), (.0300, .0235, .0270)), .016); d = smin(d, ellipsoid(p, (0, -.1080, .0640), (.0330, .0215, .0260)), .018); d = smax(d, -capsule(q, (.0230, -.0400, .1080), (.0440, -.0680, .0900), .0035, .0025), .008)
    for a, b, r in (((.0140, .0420, .1010), (.0360, .0620, .0960), .0075), ((.0360, .0620, .0960), (.0660, .0480, .0700), .0068)): d = smin(d, capsule(q, a, b, r), .007)              # surprised, for good
    d = smax(d, -ellipsoid(q, (EYE[0], EYE[1] + .001, .1140), (.0290, .0235, .0140)), .012); n = smin(capsule(p, (0, .0140, .0960), (0, -.0160, .1140), .0085, .0110), ellipsoid(p, (0, -.0210, .1200), (.0155, .0135, .0140)), .006); n = smin(n, ellipsoid(q, (.0130, -.0230, .1080), (.0080, .0070, .0100)), .005); d = smin(d, n, .008)
    d = smin(d, ellipsoid(p, (0, -.0620, .0760), (.0420, .0230, .0260)), .014); l = y - lipline(p[..., 0]); up = ellipsoid(q, (.0150, -.0570, .0990), (.0260, .0060, .0080)); lo = ellipsoid(p, (0, -.0720, .0960), (.0260, .0068, .0090)); d = smin(d, up, .003); d = smin(d, lo, .003)
    d = smin(d, ear(q * V(1.04, .86, .90) + V(-.004, -.002, 0)) , .006); d = smin(d, capsule(p, (0, -.070, -.012), (0, -.150, -.008), .0440, .0480), .018); h = eyehole(q, 1.12); return smax(smax(d, -np.maximum(np.maximum(h * .0130, .040 - z), length(q - EYE) - BALL * 3), .0020), -np.maximum(sphere(q, EYE, BALL + .0012), eyehole(q, 1.35) * .012), .001)
def slot(p, g=0.): return np.maximum(np.maximum(np.abs(p[..., 0]) - SLOT - g, p[..., 1] - lipline(p[..., 0]) - g * 1.2), np.maximum(.006 - g * 2 - p[..., 2], -.150 - p[..., 1]))
def top_half(p): return smax(carved(p), -slot(p, .0016), .0010)
def chin_(p): return smax(carved(p), slot(p, 0.), .0012)
def quiff(p):
    """Carved in one piece with the head: parted on one side, combed over, and up at the front."""
    x, y, z = p[..., 0], p[..., 1], p[..., 2]; w = x - .030; a = np.arctan2(z + .02, w + .02); d = ellipsoid(p, (0, .040, -.016), (.1080, .1210, .1210)) - .0045 * np.sin(a * 13 + 60 * np.abs(w) * .4 + 2 * np.sin(y * 30)) - .0012 * np.sin(a * 41); d = smin(d, ellipsoid(rz(p, .25, (-.03, .12, .06)), (-.022, .130, .058), (.062, .030, .036)) - .0040 * np.sin(x * 170 + z * 130), .014); d = d + .0070 * bump(w, .0040) * step(.05, .08, y)
    hair_ = .070 + .030 * step(.0, .05, w) - .4 * np.maximum(np.abs(x) - .060, 0) * 2.0; side = np.abs(x) > .072; cut = np.maximum(hair_ - y, z - .070) ; cut = np.minimum(cut, np.maximum(z - .022 + .5 * np.maximum(-y - .0, 0), -.030 - .75 * np.maximum(-z - .0, 0) - y)); return smax(smax(d, cut, .006), -ear(abx(p) * V(1.04, .86, .90) + V(-.004, -.002, 0)) + .001, .002)
JACK = ((.62, .72, .82, .95, 1.06, 1.105, 1.135, 1.155), (.152, .146, .136, .146, .152, .122, .076, .056), (.114, .108, .098, .104, .098, .080, .062, .050))
def coat(p):
    q = abx(p); y, z = p[..., 1], p[..., 2]; A, B = np.interp(y, JACK[0], JACK[1]), np.interp(y, JACK[0], JACK[2]); d = (np.sqrt((p[..., 0] / A) ** 2 + (z / B) ** 2) - 1) * np.minimum(A, B) * .92; d = smax(d, y - 1.140, .008); d = smax(d, .600 - y - .5 * np.maximum(q[..., 0] - .10, 0) * 0, .006); d = d + .004 * np.sin(np.arctan2(p[..., 0], z) * 7 + 9 * y) * step(.82, .66, y)
    s_ = np.minimum(smin(ellipsoid(q, SH + V(.006, -.014, 0), (.050, .054, .050)), capsule(q, SH, EL, .046, .042), .02), capsule(q, EL, EL * .22 + WR * .78, .042, .037)); s_ = s_ + .0030 * np.sin(y * 110 + 5 * noise(q * 16)) * step(1.0, .94, y); d = smin(d, s_, .012); open_ = smax(np.abs(p[..., 0]) - .010 - .30 * np.maximum(y - .84, 0), .84 - y, .002); d = smax(d, -np.maximum(open_, .035 - z), .003)
    lap = smax(np.abs(np.abs(p[..., 0]) - .030 - .30 * np.maximum(y - .84, 0)) - (.006 + .085 * clamp((y - .85) / .2, 0, 1) * step(1.13, 1.02, y)), np.maximum(.85 - y, y - 1.120), .003); return np.minimum(d, smax(smax(d - .0060, lap, .003), .03 - z, .002))
def shirt(p): q = abx(p); d = smax(bodice(p, .002), .846 - p[..., 1], .003); c = smax(np.abs(np.hypot(p[..., 0], p[..., 2]) - .0540 - .10 * np.maximum(1.150 - p[..., 1], 0)) - .0045, np.abs(p[..., 1] - 1.146) - .020, .003); return np.minimum(np.minimum(d, c), smax(capsule(q, EL * .22 + WR * .78, EL * .08 + WR * .92, .0335, .0345), -capsule(q, EL * .16 + WR * .84, WR * 1.1 - EL * .1, .0270, .0270), .002))
def bowtie(p): return bow(p, (0, 1.128, .070), .040, .32, 1.)
def trews(p): q = abx(p); d = ellipsoid(p, (0, .680, 0), (.132, .090, .100)); d = smin(d, capsule(q, HI + V(.004, 0, 0), KN, .066, .055), .02); d = smin(d, capsule(q, KN, AN + V(.002, .020, 0), .055, .054), .012); d = d + .0036 * np.sin(p[..., 1] * 70 + 4 * noise(q * 12)) * (bump(p[..., 1] - KN[1], .05) + bump(p[..., 1] - AN[1] - .05, .035)); return smax(d, AN[1] + .008 - p[..., 1], .004)
def shoes(p):
    """Laced shoes with a sole and a heel, and a sock that goes up inside the trouser leg: without it his feet hung in the air."""
    q = abx(p); o = AN + V(.003, -.046, .050); y = q[..., 1]; toe = smin(ellipsoid(q, o, (.043, .034, .092)), ellipsoid(q, o + V(.001, -.002, .036), (.042, .029, .050)), .012); heel = capsule(q, AN + V(0, -.008, -.004), AN + V(0, -.046, -.016), .0365, .0375); f = smax(smin(toe, heel, .020), .013 - y, .003); f = smax(f, -capsule(q, AN + V(0, .012, .000), AN + V(0, .060, -.006), .0315, .0330), .003)
    foot = np.minimum(np.sqrt(((q[..., 0] - o[0]) / .0470) ** 2 + ((q[..., 2] - o[2] - .002) / .0980) ** 2) - 1, 9.) * .0470; back = length((q - AN - V(0, 0, -.016)) * V(1, 0, 1)) - .0410; f = np.minimum(f, smax(np.minimum(foot, back), np.abs(y - .0115) - .0045, .0015)); f = np.minimum(f, smax(back, np.abs(y - .0050) - .0050, .0015))
    lace_ = np.stack([capsule(q, o + V(-.013, .0335 - .0045 * k, -.012 + .015 * k), o + V(.013, .0335 - .0045 * k, -.012 + .015 * k), .0026) for k in range(3)]).min(0); return np.minimum(np.minimum(f, lace_), capsule(q, AN + V(0, .125, 0), AN + V(0, -.020, -.002), .0335, .0290) + .0010 * np.sin(np.arctan2(q[..., 2] - AN[2], q[..., 0] - AN[0]) * 18))
def fists(p): c = WR; q = abx(p); q = (q - c) / 1.22 + c; return arm(q) * 1.22
def dummy():
    P = number([(inhead(top_half), (-.135, 1.140, -.140), (.135, 1.470, .140), .0025, 3200, None), (inhead(chin_), (-.045, 1.17, .0), (.045, 1.25, .115), .0018, 700, None), (inhead(quiff), (-.125, 1.20, -.150), (.125, 1.50, .110), .0030, 1500, None), (coat, (-.30, .58, -.13), (.30, 1.16, .13), .0044, 2800, None), (shirt, (-.29, .70, -.10), (.29, 1.18, .12), .0034, 1500, None), (bowtie, (-.09, 1.09, .05), (.09, 1.17, .095), .0024, 400, None), (trews, (-.15, .08, -.12), (.15, .78, .12), .0044, 1300, None), (shoes, (-.13, -.004, -.07), (.13, .25, .17), .0028, 1900, None), (fists, (-.34, .58, -.03), (.34, .84, .15), .0028, 1400, None)])
    def face(L):
        def f(Q, N, A, K):
            p = Q - HC; q = abx(p); t = V(*L['tone']); c = np.outer(.95 + .09 * fbm(p * 22, 3), t); fr = step(.02, .06, p[:, 2]); ch = np.exp(-((q[:, 0] - .052) / .021) ** 2 - ((p[:, 1] + .030) / .019) ** 2) * fr; c = mix(c, [.74, .20, .15], ch * .75); c = mix(c, [.74, .26, .20], np.exp(-(length(p - V(0, -.024, .128)) / .016) ** 2) * .5)
            l = p[:, 1] - lipline(p[:, 0]); lips = step(.0118, .0100, np.abs(l + .0015) + 3.2 * q[:, 0] ** 2 * 1.3) * step(.040, .038, q[:, 0]) * (p[:, 2] > .075); c = mix(c, L['lip'], lips * .95); br = np.minimum(line(q, (.0150, .0440, .1060), (.0360, .0650, .1010)), line(q, (.0360, .0650, .1010), (.0640, .0520, .0760))); c = mix(c, L['hair'], step(.0092, .0076, br + .0014 * np.sin(q[:, 0] * 900)) * .92)
            h = eyehole(np.c_[q[:, 0], p[:, 1], p[:, 2]], 1.12); c = mix(c, [.030, .020, .018], step(.42, .25, h) * fr * (p[:, 1] > EYE[1] - .003) * .95 + step(.16, .08, h) * fr * .8 * (p[:, 1] <= EYE[1] - .003))
            if L.get('freckles'): c = mix(c, [.42, .20, .11], step(.70, .76, noise(p * 210)) * np.exp(-((q[:, 0] - .035) / .03) ** 2 - ((p[:, 1] + .024) / .018) ** 2) * fr * .8)
            if L.get('creases'): c = mix(c, c * V(.62, .48, .42), np.maximum(step(.0022, .0008, line(q, (.0250, -.0400, .104), (.0440, -.0700, .088))), step(.0016, .0006, np.abs(p[:, 1] - .078 - .004 * np.cos(p[:, 0] * 60))) * step(.045, .035, q[:, 0])) * fr * .8)
            inside = slot(p, .0020) < .0005; back = inside & (N[:, 2] > .55) & (p[:, 2] < .075) | inside & (np.abs(N[:, 0]) > .6) & (p[:, 2] < .070)
            chip = step(.705, .745, fbm(p * 24 + L['seed'], 4) + .10 * np.exp(-(np.abs(q[:, 0] - SLOT) / .008) ** 2) * (p[:, 1] < -.06) + .08 * step(.110, .122, p[:, 2])); net = craze(p, 38., .009) * .8; dirt = clamp((1 - A) * 1.3 - .2 + .5 * (fbm(p * 13 + 7, 4) - .5), 0, 1); c = mix(c, V(.24, .14, .08), net * .55); c = mix(c, V(.20, .12, .06), dirt * .7); w = np.outer(.7 + .5 * noise(p * V(300, 40, 300)), V(.52, .36, .20)); c = mix(c, w, chip * .95); grease = step(.0032, .0010, np.abs(q[:, 0] - SLOT)) * (p[:, 1] < lipline(p[:, 0]) + .003) * fr; c = mix(c, [.035, .024, .018], grease * .85); c = np.where(back[:, None], V(.016, .010, .010), c)
            return c * shade(A, .5), np.where(back, .95, .24 + .12 * fbm(p * 40, 3) + .5 * chip + .4 * dirt + .2 * net), np.where(back, 0, (1 - chip) * (1 - .6 * dirt))
        return f
    def wood_hair(L): return lambda Q, N, A, K: (lambda h, chip: (mix(np.outer(.55 + .65 * h, V(*L['hair'])) * clamp(.35 + .7 * K, .3, 1.1)[:, None], V(.50, .35, .20), chip * .9) * shade(A, .3), .26 + .5 * chip, 1 - chip))(noise((Q - HC) * V(170, 60, 120)), step(.725, .76, fbm((Q - HC) * 24 + L['seed'] + 4, 4)))
    def suit(L, part):
        def f(Q, N, A, K):
            t = V(*L['suit']); u, v = Q[:, 0] + Q[:, 2] * .8, Q[:, 1]; c = np.outer(.82 + .35 * fbm(Q * 24, 3) + .12 * noise(Q * 700), t)
            if L['cloth'] == 'check': a_, b_ = np.mod(u / .042, 1), np.mod(v / .042, 1); c = c * (1 - .36 * step(.5, .52, a_) - .36 * step(.5, .52, b_))[:, None]; c = mix(c, L['line'], np.maximum(step(.030, .015, np.abs(a_ - .26)), step(.030, .015, np.abs(b_ - .26))) * .75)
            elif L['cloth'] == 'pin': c = mix(c, L['line'], step(.055, .030, np.abs(np.mod(u / .021, 1) - .5)) * .5)
            elif L['cloth'] == 'sailor' and part == 'coat': y = np.maximum(np.abs(Q[:, 0]) * .9 + 1.03 - v, 0); c = mix(c, L['line'], (step(.0045, .0030, np.abs(np.abs(y - .012) - .008)) * (v > .98) * (np.abs(Q[:, 0]) < .13) + step(.0045, .003, np.abs(np.abs((abx(Q) - EL * .22 - WR * .78) @ ((WR - EL) / np.linalg.norm(WR - EL)) + .014) - .006)) * (np.abs(Q[:, 0]) > .165)) * .9)
            m = clamp(.8 * (fbm(Q * 7 + 2, 4) - .46) + (1 - A) * .6 - .1, 0, 1); c = mix(c, V(.30, .23, .15), m * .4)
            if part == 'coat':
                for y in (.700, .765, .830): c = np.where((np.hypot(Q[:, 0] - .004, Q[:, 1] - y) < .0085)[:, None] & (Q[:, 2] > 0)[:, None], V(*L['button']), c)
            return c * shade(A, .32), np.full(len(Q), .93)
        return f
    def tie(L): return lambda Q, N, A, K: (mix(satin(Q, N, A, L['tie'])[0], V(.82, .76, .64), step(.24, .20, np.hypot(np.mod(Q[:, 0] / .016, 1) - .5, np.mod(Q[:, 1] / .016, 1) - .5)) * L.get('dots', 1)), np.full(len(Q), .55))
    spec = lambda L: [face(L), face(L), wood_hair(L), suit(L, 'coat'), lambda Q, N, A, K: (mix(np.outer(.86 + .2 * fbm(Q * 20, 3), V(.74, .70, .60)), V(.36, .26, .14), clamp(1.2 * (fbm(Q * 9 + 3, 4) - .46), 0, 1) * .7) * shade(A, .4), np.full(len(Q), .9)), tie(L), suit(L, 'trews'), lambda Q, N, A, K: (lambda sk: (np.where(sk[:, None], np.outer(.72 + .4 * noise(Q * V(420, 60, 420)), V(*L.get('sock', (.22, .10, .06)))), np.outer(.8 + .6 * fbm(Q * 30, 3), V(*L['shoe']))) * shade(A, .3), np.where(sk, .95, .25 + .4 * fbm(Q * 50, 3)), np.where(sk, 0., .6)))((length((abx(Q) - AN) * V(1, 0, 1)) < .0362) & (Q[:, 1] > AN[1] - .012)), lambda Q, N, A, K: (mix(np.outer(.88 + .2 * fbm(Q * 26, 3), V(*L['tone'])), V(.50, .35, .20), step(.70, .74, fbm(Q * 26 + L['seed'], 4))) * shade(A, .35), .28 + .3 * fbm(Q * 40, 3), np.full(len(Q), .9))]
    ch = dict(tone=(.80, .545, .405), hair=(.180, .060, .030), lip=(.56, .070, .055), suit=(.330, .215, .110), cloth='check', line=(.55, .16, .07), button=(.09, .05, .03), tie=(.50, .045, .040), shoe=(.060, .034, .020), seed=1.)
    full('doll_dummy', P, spec, {'doll_dummy': ch, 'doll_sailor': {**ch, 'tone': (.84, .60, .47), 'hair': (.560, .360, .130), 'suit': (.050, .075, .150), 'cloth': 'sailor', 'line': (.74, .70, .60), 'button': (.60, .46, .16), 'tie': (.44, .05, .05), 'dots': 0, 'freckles': 1, 'seed': 5., 'shoe': (.03, .028, .03)}, 'doll_gent': {**ch, 'tone': (.76, .545, .440), 'hair': (.42, .41, .39), 'suit': (.052, .048, .050), 'cloth': 'pin', 'line': (.34, .32, .30), 'button': (.03, .03, .03), 'tie': (.055, .050, .055), 'dots': 0, 'creases': 1, 'seed': 9., 'lip': (.42, .10, .085)},
        'doll_me': {**ch, 'tone': (.86, .62, .49), 'hair': (.105, .062, .038), 'suit': (.215, .235, .265), 'cloth': 'pin', 'line': (.42, .42, .42), 'tie': (.10, .16, .34), 'seed': 30.}}, {0: 'head', 1: 'jaw', 2: 'head', 5: 'chest', 6: TREWS, 7: LEG, 8: ARM}, (), True, (0, 1, 7, 8), 1024, (99,), lambda p, k: (fbm((p - HC) * 60, 3) - .5) * .0010, room={0: 2.1, 1: 2.4, 4: .7, 6: .7})

if __name__ == '__main__':
    for k in sys.argv[1:] or ['rose', 'bonnet', 'curls', 'penny', 'dummy']: globals()[k]()
