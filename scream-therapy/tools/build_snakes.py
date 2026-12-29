#!/usr/bin/env python3
"""The snakes of 'Don't Let It Rattle You': three heads (a pit viper, a harmless snake, a giant python), a body for each, and what colour every single scale is.

    build_snakes.py [viper|colubrid|python|scales|skins ...]

A snake is one mesh laid out straight along z, the tip of the snout at 0. The game bends it along a path (episodes/dont_let_it_rattle_you/snake.gdshader).
Three materials in every mesh: the head has a baked texture, the body has scales that are worked out in the shader and coloured one by one from snake_skins.png,
and the bits (teeth, tongue, rattle) take their colour from a strip of plain colours.
Vertex colours tell the shader what moves: red how much it goes with the lower jaw, green how much it belongs to the head, blue 1 for fangs and .5 for the tongue.
"""
import json, os, struct, sys
import numpy as np
import sculpt as S
from sculpt import V, clamp, smin, smax, length, sphere, ellipsoid, capsule, noise, fbm, mesh_region, orient, OUT, save_png
import numba

def ease(a, b, x): t = clamp((np.asarray(x, float) - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def mix(a, b, w): w = np.asarray(w, float); w = w[..., None] if w.ndim == 1 else w; return np.asarray(a, float) * (1 - w) + np.asarray(b, float) * w
def lin(c): return np.asarray(c, float)

@numba.njit(parallel=True, cache=True)
def _cells(p, perm, F1, F2, ID):
    for k in numba.prange(p.shape[0]):
        x, y, z = p[k, 0], p[k, 1], p[k, 2]; i, j, l = int(np.floor(x)), int(np.floor(y)), int(np.floor(z)); a = b = 9.; q = 0
        for dx in range(-1, 2):
            for dy in range(-1, 2):
                for dz in range(-1, 2):
                    u, v, w = i + dx, j + dy, l + dz; h = perm[u % 32, v % 32, w % 32]; h2 = perm[(u + 11) % 32, (v + 5) % 32, (w + 23) % 32]; h3 = perm[(u + 7) % 32, (v + 19) % 32, (w + 3) % 32]
                    d = np.sqrt((u + .15 + .7 * h - x) ** 2 + (v + .15 + .7 * h2 - y) ** 2 + (w + .15 + .7 * h3 - z) ** 2)
                    if d < a: b = a; a = d; q = h
                    elif d < b: b = d
        F1[k] = a; F2[k] = b; ID[k] = q
def cells(p):
    """How far to the middle of the nearest cell, how far from its edge, and a number of its own."""
    q = np.ascontiguousarray(p, dtype=np.float64).reshape(-1, 3); a, b, c = np.empty(len(q)), np.empty(len(q)), np.empty(len(q)); _cells(q, S._perm, a, b, c); s = p.shape[:-1]; return a.reshape(s), (b - a).reshape(s), c.reshape(s)

# ------------------------------------------------------------------------------------------------ heads
class Head:
    """Everything is a share of how long the head is, from the snout to the hinge of the jaw. Lists run from the snout back to the neck."""
    def __init__(s, **k):
        s.__dict__.update(k); L = s.L; s.hz = L * 1.0; s.hy = np.interp(1.0, s.z, s.lip) * L
    def at(s, name, z): return np.interp(z / s.L, s.z, getattr(s, name)) * s.L
    def shell(s, p, low=False):
        """The closed head: superellipses one behind the other. The upper and the lower half are two different ones."""
        x, y, z = p[..., 0], p[..., 1], p[..., 2]; zz = np.maximum(z, 0); W = s.at('wide', zz); Y = s.at('lip', zz); H = s.at('down' if low else 'top', zz); n = s.round
        q = (np.abs(x / np.maximum(W, 1e-5)) ** n + np.abs((y - Y) / np.maximum(H, 1e-5)) ** n) ** (1 / n); r = 1 / np.sqrt((x / np.maximum(W, 1e-5)) ** 2 / np.maximum(W, 1e-5) ** 2 + ((y - Y) / np.maximum(H, 1e-5)) ** 2 / np.maximum(H, 1e-5) ** 2 + 1e-9) * np.maximum(q, .3)
        return np.maximum(clamp((q - 1) * np.minimum(r, .35 * s.L) * .75, -.1 * s.L, .3 * s.L), -z + .02 * s.L * 0)
    def turn(s, p, a):
        q = p.copy(); y, z = p[..., 1] - s.hy, p[..., 2] - s.hz; c, d = np.cos(a), np.sin(a); q[..., 1] = s.hy + y * c - z * d; q[..., 2] = s.hz + y * d + z * c; return q
    def swing(s, p):
        """How far round the hinge a point is from the line of the lips, going down, and how far out."""
        y, z = p[..., 1] - s.hy, p[..., 2] - s.hz; f = np.arctan2(-y, -z); return np.where(f < -np.pi * .5, f + 2 * np.pi, f), np.sqrt(y * y + z * z)
    def solid(s, p):
        L, t = s.L, s.lipt * s.L; x, y, z = p[..., 0], p[..., 1], p[..., 2]; A = s.gape
        # the upper half, with the roof of the mouth hollowed out
        lip = s.at('lip', np.maximum(z, 0)); up = s.shell(p); up = s.features(p, up); a = smax(up, lip - y, .012 * L); roof = lip + s.roof * L * ease(.0, .25, z / L) - .55 * np.abs(x) ** 2 / (s.at('wide', np.maximum(z, 0)) + 1e-4)
        hollow = smax(smax(s.shell(p) + t, y - roof, .02 * L), z - .97 * L, .02 * L); a = smax(a, -hollow, .010 * L)
        # the lower half, turned open
        q = s.turn(p, A); lq = s.at('lip', np.maximum(q[..., 2], 0)); lo = s.shell(q, True); b = smax(lo, q[..., 1] - lq, .012 * L); floor = lq - s.floor * L * ease(.02, .25, q[..., 2] / L)
        hollow = smax(smax(s.shell(q, True) + t, floor - q[..., 1], .02 * L), q[..., 2] - .97 * L, .02 * L); b = smax(b, -hollow, .010 * L); b = smax(b, q[..., 2] - 1.12 * L, .05 * L)
        # the corner of the mouth: skin between the two, thin, and further back the throat
        f, r = s.swing(p); w = clamp(f / A, 0, 1); zf = s.hz - r; W = s.at('wide', np.maximum(zf, 0)); reach = s.web * L * (1 - .55 * np.sin(np.pi * w)); sheet = smax(smax(np.abs(np.abs(x) - W + .6 * t) - .6 * t, r - reach, .02 * L), np.maximum(-f, f - A) * r, .01 * L); soft = getattr(s, 'soft', .02); back = smax(smax(np.abs(x) - W + .3 * t, r - .13 * L, soft * L), np.maximum(-f, f - A) * r, .01 * L)
        neck = s.shell(p, True); neck = smax(neck, 1.0 * L - z, .10 * L); d = smin(smin(a, b, .018 * L), smin(sheet, back, .02 * L), .022 * L); d = smin(d, neck, .06 * L)
        hole = np.minimum(capsule(p, (0, s.hy - .10 * L * np.sin(A * .5), s.hz - .10 * L), (0, s.hy + .01 * L, s.hz + .32 * L), s.hole * L), 9.); return smax(d, -hole, .02 * L)              # sharp, or it goes through the skin under the chin
    def features(s, p, d): return d
    def eyes(s, p):
        q = p.copy(); q[..., 0] = np.abs(q[..., 0]); return sphere(q, V(*s.eye) * s.L, s.eyer * s.L)
    def weights(s, p):
        f, r = s.swing(p); w = clamp(f / s.gape, 0, 1); over = s.gape + .62; return np.where(f > over, 1 - ease(over, over + .95, f), w * w * (3 - 2 * w) * .5 + w * .5)

class Viper(Head):
    def features(s, p, d):
        L = s.L; q = p.copy(); q[..., 0] = np.abs(q[..., 0]); x, y, z = q[..., 0], q[..., 1], q[..., 2]
        d = smax(d, y - s.at('flat', np.maximum(z, 0)), .035 * L)                                                                         # flat on top
        d = smin(d, capsule(q, V(.150, .136, .235) * L, V(.236, .132, .52) * L, .032 * L, .024 * L), .045 * L)                            # the ridge over the eye that makes it look angry
        d = smin(d, capsule(q, V(.100, .108, .055) * L, V(.158, .130, .27) * L, .020 * L), .040 * L)                                      # the edge from there to the nose
        d = smin(d, ellipsoid(q, V(.260, .030, .80) * L, V(.150, .125, .26) * L), .07 * L)                                                # where the venom is
        d = smax(d, -sphere(q, V(.236, .072, .235) * L, .034 * L), .018 * L); d = smax(d, -sphere(q, V(.165, .095, .060) * L, .021 * L), .010 * L)       # it sees warmth with this one, and breathes with that one
        return smax(d, -sphere(q, V(*s.eye) * L, (s.eyer - .006) * L), .010 * L)
class Colubrid(Head):
    def features(s, p, d):
        L = s.L; q = p.copy(); q[..., 0] = np.abs(q[..., 0]); d = smax(d, -sphere(q, V(.135, .075, .075) * L, .018 * L), .010 * L); d = smin(d, capsule(q, V(.140, .135, .25) * L, V(.190, .140, .52) * L, .020 * L), .045 * L)
        return smax(d, -sphere(q, V(*s.eye) * L, (s.eyer - .006) * L), .010 * L)
class Python(Head):
    def features(s, p, d):
        L = s.L; q = p.copy(); q[..., 0] = np.abs(q[..., 0]); x, y, z = q[..., 0], q[..., 1], q[..., 2]
        d = smin(d, capsule(q, V(.105, .100, .10) * L, V(.180, .138, .46) * L, .022 * L), .06 * L); d = smin(d, ellipsoid(q, V(.225, .035, .82) * L, V(.150, .155, .26) * L), .09 * L); d = smax(d, -capsule(q, V(0, .30, .42) * L, V(0, .33, .95) * L, .095 * L), .06 * L)
        for i in range(6): d = smax(d, -ellipsoid(q, V(.118 + .021 * i, .040 + .004 * i, .050 + .052 * i) * L, V(.018, .013, .017) * L), .008 * L)                     # the row of pits along the upper lip
        d = smax(d, -sphere(q, V(.085, .118, .045) * L, .017 * L), .010 * L); return smax(d, -sphere(q, V(*s.eye) * L, (s.eyer - .005) * L), .009 * L)

H = {
 'viper': Viper(L=.062, z=[0, .02, .06, .14, .25, .42, .60, .80, .95, 1.10, 1.30, 1.60, 2.0], wide=[.03, .105, .150, .190, .225, .275, .350, .405, .385, .300, .235, .225, .235], top=[.03, .085, .125, .155, .175, .190, .195, .195, .190, .180, .180, .190, .205], flat=[.0, .10, .135, .160, .178, .185, .185, .190, .195, .20, .23, .3, .4],
     down=[.02, .055, .075, .095, .110, .130, .150, .165, .165, .165, .175, .190, .205], lip=[-.005, -.006, -.010, -.018, -.022, -.018, -.004, .012, .015, .005, 0, 0, 0], round=2.3, lipt=.040, roof=.075, floor=.055, gape=1.05, web=.36, hole=.085, eye=(.188, .108, .345), eyer=.062, end=1.95),
 'colubrid': Colubrid(L=.027, z=[0, .02, .06, .14, .25, .42, .60, .80, .95, 1.10, 1.30, 1.60, 2.0], wide=[.04, .100, .140, .185, .220, .258, .290, .310, .300, .270, .245, .240, .250], top=[.04, .095, .130, .165, .190, .210, .218, .215, .205, .200, .205, .220, .235],
     down=[.03, .055, .075, .090, .105, .125, .140, .155, .160, .170, .185, .205, .225], lip=[-.01, -.01, -.012, -.018, -.020, -.014, -.004, .005, .006, 0, 0, 0, 0], round=2.15, lipt=.045, roof=.06, floor=.05, gape=.9, web=.36, hole=.08, eye=(.190, .095, .400), eyer=.080, end=1.95),
 'python': Python(L=.215, soft=.075, z=[0, .015, .045, .10, .20, .35, .55, .78, .95, 1.10, 1.30, 1.60, 2.0], wide=[.035, .085, .120, .150, .185, .230, .290, .335, .325, .290, .275, .290, .335], top=[.03, .080, .112, .140, .165, .185, .200, .205, .205, .205, .215, .240, .285],
     down=[.02, .050, .068, .085, .100, .115, .135, .155, .165, .175, .195, .225, .270], lip=[-.005, -.006, -.010, -.016, -.022, -.022, -.010, .006, .010, .004, 0, 0, 0], round=2.35, lipt=.045, roof=.090, floor=.055, gape=1.15, web=.40, hole=.155, eye=(.166, .105, .260), eyer=.044, end=1.75)}

# what every scale on the head looks like: small ones that lie like tiles, a row of long ones along the lips, a few big plates
def plates(h, p, kind):
    """Height of the scales (metres) and a number for each."""
    L = h.L; q = p.copy(); f, r = h.swing(p); jaw = (f > h.gape * .5) & (f < h.gape + 1.6); q[jaw] = h.turn(p[jaw], h.gape); x, y, z = np.abs(q[..., 0]), q[..., 1], q[..., 2]; lip = h.at('lip', np.maximum(z, 0)); u = y - lip; inside = h.inner(q, jaw)
    big = {'viper': .038, 'colubrid': .105, 'python': .040}[kind]; g = V(1., 1.15, .78); grow = 1 + (1.5 if kind != 'colubrid' else .8) * 0; a, e, i = cells(np.stack([x, y, z], -1) / (big * L) * g * grow)
    hgt = .115 * big * L * (ease(0, .30, e) * (1 - .45 * a)); num = i.copy()
    if kind != 'viper':                                                                                    # plates on the snout and over the eyes
        a2, e2, i2 = cells(np.stack([x * 1.0, y * .6, z], -1) / ((.17 if kind == 'python' else .21) * L) + 3.3); w = ease(.52, .40, z / L) * (u > .055 * L) if kind == 'python' else ease(1.0, .9, z / L) * (u > .10 * L); hgt = hgt * (1 - w) + w * .012 * L * ease(0, .10, e2); num = np.where(w > .5, i2, num)
    tall = {'viper': .050, 'colubrid': .062, 'python': .062}[kind]; every = {'viper': .066, 'colubrid': .105, 'python': .062}[kind]; on = (np.abs(u) < tall * L) & (z < .98 * L); s = z / (every * L) + np.where(u > 0, 0, .5); e3 = np.minimum(np.abs(s - np.round(s)) * every * 2, (tall - np.abs(u) / L) * 1.2)
    hgt = np.where(on, .010 * L * ease(0, .020, e3), hgt); num = np.where(on, np.mod(np.sin(np.floor(s + .5) * 12.9 + (u > 0) * 7) * 4375.5, 1), num); return np.where(inside, 0, hgt), num, u, x, z, y, inside, jaw, on
def inner(h, q, jaw):
    L = h.L; lip = h.at('lip', np.maximum(q[..., 2], 0)); t = h.lipt * L; z = q[..., 2]; roof = lip + h.roof * L * ease(.0, .25, z / L); floor = lip - h.floor * L * ease(.02, .25, z / L); d = np.where(jaw, np.maximum(h.shell(q, True) + t, floor - q[..., 1]), np.maximum(h.shell(q) + t, q[..., 1] - roof)); return (np.maximum(d, z - .97 * L) < .012 * L)
Head.inner = inner

# ------------------------------------------------------------------------------------------------ colours
SKINS = ['diamondback', 'cottonmouth', 'corn', 'rat', 'water', 'king', 'coral', 'racer', 'python']
NR, NB = 40, 256                                        # scales across the back at most, and along the snake
ROWS = {'viper': 27, 'colubrid': 21, 'python': 40}
def across(rows): return (np.arange(rows) + .5) / rows * 2 - 1          # -1 left edge of the belly, 0 the middle of the back, 1 right
def skin(id, rows, n=NB):
    """The colour of every scale: n along (head to tail) by rows across, and four columns of belly plates."""
    r = np.random.RandomState(abs(hash_(id)) % 9999); J, I = np.meshgrid(np.arange(n), np.arange(rows), indexing='ij'); a = (I + .5) / rows * 2 - 1; b = (J + .5 * (I % 2)) / n; v = r.rand(n, rows); wob = lambda k, s: np.interp(b * k, np.arange(int(k) + 2), np.random.RandomState(s).rand(int(k) + 2)) - .5
    x = np.abs(a); C = None
    if id == 'diamondback':
        k = 31.; c = b * k + .25 * wob(k, 1); f = np.abs(c - np.floor(c) - .5) * 2; tail = ease(.86, .93, b); d = np.where(tail > .5, f * .9, f + x / .50); C = mix(lin((.34, .285, .185)), lin((.235, .195, .125)), v.ravel() * .7).reshape(n, rows, 3)
        C[d < .30] = lin((.30, .235, .15)); C[(d >= .30) & (d < .80)] = lin((.085, .062, .042)); C[(d >= .80) & (d < 1.02)] = lin((.66, .575, .36)); side = np.abs(np.abs(x - .80) / .16 + np.abs(np.mod(c + .5, 1) - .5) * 2.6); C[(side < .75) & (tail < .5)] = lin((.13, .10, .066))
        t = b > .925; k2 = np.mod(b * 95, 1); C[t] = np.where((k2 < .5)[..., None], lin((.58, .53, .43)), lin((.075, .062, .052)))[t]; B = lin((.60, .53, .37))
    elif id == 'cottonmouth':
        c = b * 13 + .5 * wob(13, 2); f = np.abs(np.mod(c, 1) - .5) * 2; band = f < .52 - .22 * x + .18 * (v - .5); C = np.where(band[..., None], lin((.052, .043, .034)), lin((.125, .100, .066))); C = np.where((np.abs(f - .52 + .22 * x) < .10)[..., None] & (v > .35)[..., None], lin((.21, .165, .10)), C); B = lin((.16, .13, .09))
    elif id == 'corn':
        c = b * 34 + .3 * wob(34, 3); f = np.abs(np.mod(c, 1) - .5) * 2; d = np.maximum(f / .62, x / .42); C = np.where((v > .45)[..., None], lin((.66, .36, .15)), lin((.60, .30, .12))); C[d < 1.18] = lin((.055, .030, .024)); C[d < .92] = lin((.58, .105, .045)); s = np.maximum(np.abs(np.mod(c + .5, 1) - .5) * 2 / .5, np.abs(x - .74) / .15); C[s < 1.1] = lin((.07, .035, .025)); C[s < .75] = lin((.50, .095, .045)); B = lin((.72, .66, .55))
    elif id == 'rat':
        C = np.where((v > .5)[..., None], lin((.60, .43, .135)), lin((.54, .37, .11))); st = (np.abs(x - .30) < .075) | (np.abs(x - .80) < .075); C[st] = lin((.165, .115, .055)); B = lin((.72, .62, .36))
    elif id == 'water':
        c = b * 27 + .6 * wob(27, 5) + .35 * x * wob(9, 6); f = np.abs(np.mod(c, 1) - .5) * 2; C = np.where((f < .62 - .28 * x)[..., None], lin((.23, .080, .045)), lin((.44, .30, .17))); C = np.where((np.abs(f - .62 + .28 * x) < .10)[..., None], lin((.055, .032, .026)), C); B = lin((.60, .50, .33))
    elif id == 'king':
        C = np.where((v > .42)[..., None], lin((.055, .048, .040)), lin((.52, .47, .26))); c = b * 60; C = np.where((np.abs(np.mod(c, 1) - .5) < .10)[..., None] & (x < .7)[..., None], lin((.60, .54, .30)), C); B = lin((.50, .46, .30))
    elif id == 'coral':
        c = np.mod(b * 15 + .10 * wob(15, 7), 1); C = np.zeros((n, rows, 3)); C[:] = lin((.60, .040, .030)); C[c < .40] = lin((.030, .026, .028)); y = ((c > .40) & (c < .485)) | (c > .915); C[y] = lin((.78, .62, .11)); sp = (c > .485) & (c < .915) & (v > .86); C[sp] = lin((.06, .02, .02)); B = None
    elif id == 'racer':
        C = np.where((v > .5)[..., None], lin((.052, .058, .068)), lin((.040, .045, .053))); C[x > .82] = lin((.105, .12, .135)); B = lin((.26, .29, .32))
    else:                                                                                                    # the big one: brown patches with black edges, like a giraffe
        k = 30.; c = b * k; row = np.zeros_like(b); q = np.stack([b * k * 1.0 + 1.1 * (np.interp(b * 60, np.arange(62), r.rand(62)) - .5), a * 1.9 + .5 * (np.interp(b * 40, np.arange(42), r.rand(42)) - .5)], -1)
        P = np.array([(j + .5 + .34 * (r.rand() - .5) + (.5 if i % 2 else 0), i * .92 + .16 * (r.rand() - .5)) for j in range(-1, 32) for i in (-2, -1, 0, 1, 2)]); D = np.sqrt(((q[..., None, :] - P) * V(1.0, 1.25)) ** 2 @ V(1, 1)); s = np.sort(D, -1); e = s[..., 1] - s[..., 0]
        C = np.where((v > .5)[..., None], lin((.52, .405, .215)), lin((.46, .35, .18))); C[e > .17] = lin((.050, .036, .026)); C[e > .30] = lin((.195, .115, .058)); C[(e > .72) & (v > .4)] = lin((.27, .17, .085)); low = x > .90; C[low] = lin((.55, .48, .33)); B = lin((.66, .60, .45))
    C = np.asarray(C, float) * (1 + .16 * (v - .5))[..., None]; bv = r.rand(n, 4)
    if B is None: E = np.repeat(C[:, :1], 4, 1) * (.9 + .2 * bv[..., None])
    else:
        E = np.ones((n, 4, 1)) * B * (.86 + .22 * bv[..., None])
        if id == 'corn': E[(bv > .5)] = lin((.08, .06, .055))
        if id in ('water', 'cottonmouth', 'diamondback'): E = E * np.where(bv > .74, .45, 1.)[..., None]
        if id == 'python': E = E * np.where(bv > .84, .28, 1.)[..., None]
    return np.concatenate([C, E], 1)
def hash_(s): h = 7
def hash_(s):
    h = 7
    for c in s: h = (h * 131 + ord(c)) % 1000003
    return h
def skins():
    W = NR + 4 + 4; im = np.zeros((NB, W * len(SKINS), 3))                                                    # two more columns either side, so that nothing runs into its neighbour
    for k, id in enumerate(SKINS):
        rows = ROWS['viper' if k < 2 else 'python' if id == 'python' else 'colubrid']; c = skin(id, rows); o = k * W + 2; im[:, o:o + rows] = c[:, :rows]; im[:, o + rows:o + NR] = c[:, rows - 1:rows]; im[:, o + NR:o + NR + 4] = c[:, rows:]; im[:, o - 2:o] = c[:, :1]; im[:, o + NR + 4:o + NR + 6] = c[:, -1:]
    save_png(os.path.join(OUT, 'snake_skins_a.png'), im); print('snake_skins', im.shape)

def scale_of(across_, along):
    """Which scale lies on top here: its row, its number along the snake, and where in it this point is. The one nearer the head lies on the one behind it."""
    a, b = np.asarray(across_, float), np.asarray(along, float); bi = np.full(a.shape, 0.); bj = np.full(a.shape, 1e9); bx, by = np.zeros(a.shape), np.zeros(a.shape); i0 = np.floor(a)
    for di in (-1, 0, 1):
        i = i0 + di; x = a - i - .5; off = .5 * np.mod(i, 2); j0 = np.floor(b - off)
        for dj in (-1, 0, 1):
            j = j0 + dj; y = b - off - j - .5; ok = (np.abs(x) < .60 * np.sqrt(np.maximum(1 - (np.abs((y + .12) / np.where(y > -.12, .80, .9))) ** 1.7, 0))) & (j + off < bj); bi = np.where(ok, i, bi); bx = np.where(ok, x, bx); by = np.where(ok, y, by); bj = np.where(ok, j + off, bj)
    return bi, bj, bx, by
def scales():
    """Two tiles of scales, two rows wide and one scale long: with a ridge down the middle of each, and without. And belly plates."""
    n = 512; u, v = np.meshgrid((np.arange(n) + .5) / n * 2, (np.arange(n) + .5) / n); i, j, x, y = scale_of(u + 2, v + 2)
    ids = np.stack([(i - 2 + 1) / 4, (j * 2 - 4 + 3) / 8, np.zeros_like(x)], -1)
    from PIL import Image; m = 128; k = n // m; Image.fromarray(np.round(ids[k // 2::k, k // 2::k] * 255).astype(np.uint8)).save(os.path.join(OUT, 'snake_ids.png'))
    fine = np.stack([u * 41, v * 60, 0 * u], -1)
    for name, keel in (('keel', 1.), ('smooth', 0.)):
        edge = .60 * np.sqrt(np.maximum(1 - (np.abs((y + .12) / np.where(y > -.12, .80, .9))) ** 1.7, 0)) - np.abs(x); h = .62 * ease(-.75, .62, y) + .34 * ease(0, .22, edge) - .28 * x * x + keel * .42 * np.exp(-(x / .055) ** 2) * ease(-.5, -.1, y) * ease(.68, .5, y) + .035 * noise(np.stack([x * 60, y * 9 + 5 * j, i * 3.3], -1)) * (1.4 if keel else .5)
        px = 2. / n; gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / (2 * px); gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / (2 * px * .5) * .62; nr = np.stack([-gx * .55, -gy * .55 * -1, np.ones_like(h)], -1); nr /= length(nr)[..., None]; save_png(os.path.join(OUT, f'snake_{name}_n.png'), nr * .5 + .5)
        ao = clamp(.30 + .70 * ease(0, .13, edge), 0, 1) * (1 - .55 * ease(-.18, -.62, y)); save_png(os.path.join(OUT, f'snake_{name}_r.png'), np.stack([ao, .40 + .22 * (1 - ease(0, .2, edge)) + (.12 if keel else 0) + .10 * noise(fine), np.clip(h, 0, 1)], -1))
    print('snake scales')

# ------------------------------------------------------------------------------------------------ painting the heads
def painter(kind, id):
    h = H[kind]; L = h.L; pal = skin(id, ROWS[kind]); neck = pal[1:12, :ROWS[kind]]
    def paint(p, n, ao, cav, sh):
        hgt, num, u, x, z, y, inside, jaw, on = plates(h, p, kind); zz = z / L; uu = u / L; grain = fbm(p / L * 34, 3); ex, ey, ez = h.eye; c = np.zeros((len(p), 3)); edge = ease(.0, .0045 * L, hgt)[:, None]; rough = np.full(len(p), .46)
        # the skin of the neck again, scale by scale, so that the head runs into the body
        a = np.arctan2(np.abs(p[:, 0]), p[:, 1] - h.at('lip', np.maximum(p[:, 2], 0)) * 0) / np.pi; back = clamp(a / .74, 0, 1); i = np.clip(((1 - back) * .5 * ROWS[kind]).astype(int), 0, ROWS[kind] - 1); j = np.clip((num * 10).astype(int), 0, 10); body = neck[j, ROWS[kind] // 2 - np.minimum(i, ROWS[kind] // 2 - 1) if False else np.clip((back * .5 * ROWS[kind] + ROWS[kind] / 2).astype(int), 0, ROWS[kind] - 1)]
        belly = pal[1:12, ROWS[kind]:].mean((0, 1)); 
        if id == 'diamondback':
            c[:] = mix(lin((.30, .245, .15)), lin((.20, .160, .10)), clamp(num * 1.1, 0, 1)); line = lambda y0, y1, w: np.exp(-((uu - np.interp(zz, [ez, 1.0], [y0, y1])) / w) ** 2) * ease(ez - .03, ez + .02, zz) * ease(1.12, 1.0, zz)
            dark = ease(.015, .0, np.abs(uu - np.interp(zz, [0, ez, 1.0], [.10, .115, -.005])) - np.interp(zz, [0, ez, 1.0], [.0, .050, .062])) * ease(.12, .22, zz) * ease(1.15, 1.0, zz); c = mix(c, (.045, .034, .026), dark)
            for y0, y1 in ((.178, .078), (.040, -.090)): c = mix(c, (.68, .60, .39), clamp(line(y0, y1, .017) * 1.3, 0, 1) * .92)
            c = mix(c, (.62, .55, .36), clamp(np.exp(-((zz - .20 + .35 * (uu + .02)) / .026) ** 2) * ease(.16, .12, uu) * .9, 0, 1)); lips = on & (uu < .055); c = np.where(lips[:, None] & (dark < .3)[:, None], mix(c, (.50, .43, .28), .55), c)
        elif id == 'cottonmouth':
            c[:] = mix(lin((.085, .070, .048)), lin((.055, .045, .034)), num); dark = ease(.02, 0, np.abs(uu - np.interp(zz, [0, ez, 1.0], [.10, .105, .02])) - .045) * ease(.10, .2, zz); c = mix(c, (.025, .021, .018), dark); c = mix(c, (.30, .245, .15), np.exp(-((uu - np.interp(zz, [ez, 1.], [.172, .095])) / .014) ** 2) * ease(ez, ez + .05, zz) * .8); c = np.where((on & (uu < 0) | (on & (dark < .4)))[:, None], mix(c, (.27, .215, .13), .55), c)
        elif id == 'python':
            c[:] = mix(lin((.50, .385, .20)), lin((.43, .32, .165)), num); arrow = ease(.012, -.012, np.abs(x) / L - np.interp(zz, [.06, .30, .62, 1.0, 1.5], [.0, .075, .150, .175, .150])) * (uu > .06); c = mix(c, (.165, .100, .052), arrow * .94); c = mix(c, (.045, .032, .024), np.exp(-((np.abs(x) / L - np.interp(zz, [.06, .30, .62, 1.0, 1.5], [.0, .075, .150, .175, .150])) / .012) ** 2) * (uu > .06) * ease(.08, .16, zz)); c = mix(c, (.45, .33, .17), np.exp(-(np.abs(x) / L / .013) ** 2) * ease(.45, .6, zz) * (uu > .1) * .8)
            wedge = ease(.014, -.010, np.abs(uu - np.interp(zz, [0, ez, 1.0, 1.3], [.085, .070, .020, .02])) - np.interp(zz, [.03, ez, 1.0, 1.3], [.0, .034, .085, .10])) * ease(.05, .12, zz); c = mix(c, (.075, .050, .034), wedge * .95); sub = ease(.03, .0, np.abs(zz - ez - .02 + .20 * (uu - .04)) - np.interp(uu, [-.06, .08], [.055, .02])) * (uu < .075) * (uu > -.075); c = mix(c, (.10, .066, .042), sub * .9); c = np.where((on & (wedge < .3) & (sub < .3))[:, None], mix(c, (.62, .53, .35), .6), c)
        else:                                                                                                # the harmless ones share a head: only its light and shade is used, and the colour comes with the body
            c[:] = .60 + .16 * (num[:, None] - .5); c = mix(c, .13, ease(.02, 0, np.abs(uu - np.interp(zz, [0, ez, 1.0], [.09, .10, -.02])) - .018) * ease(.32, .40, zz) * .75); c = np.where((on & (np.abs(uu) < .06))[:, None], c * .4 + .6 * np.maximum(c, .62), c)
        under = ease(-.035, -.085, uu); c = mix(c, belly if id != 'corn' else (.80, .78, .74), under * (jaw | (zz > .9)) * .9); 
        if kind != 'colubrid': c = mix(c, body, ease(1.05, 1.45, zz) * (1 - under))
        c = c * (.42 + .58 * edge) * (.80 + .40 * grain[:, None]); rough = rough - .10 * edge[:, 0] + .10 * grain
        # inside: wet, and paler towards the lips
        pink = {'viper': (.70, .47, .43), 'colubrid': (.66, .42, .40), 'python': (.72, .47, .43)}[kind]; deep = {'viper': (.42, .15, .14), 'colubrid': (.42, .15, .14), 'python': (.44, .13, .12)}[kind]
        if id == 'cottonmouth': pink, deep = (.90, .86, .83), (.72, .52, .50)
        f, r = h.swing(p); web = inside | ((f > .02) & (f < h.gape - .02) & (r < h.web * 1.1 * L) & (np.abs(p[:, 0]) < h.at('wide', np.maximum(h.hz - r, 0)) - .25 * h.lipt * L)); web = web | (capsule(p, (0, h.hy - .10 * L * np.sin(h.gape * .5), h.hz - .10 * L), (0, h.hy + .01 * L, h.hz + .32 * L), h.hole * L) < .012 * L)
        vein = fbm(p / L * V(16, 16, 9), 4); w = mix(lin(pink), lin(deep), clamp(1.25 - r / L * 1.35 + .7 * (vein - .5), 0, 1)); w = mix(w, w * V(.80, .45, .45), ease(.56, .70, fbm(p / L * V(38, 38, 12) + 7, 4)) * .6); w = w * (.55 + .45 * ao)[:, None]; k = web.astype(float); c = mix(c, w, k); rough = np.where(web, .16 + .16 * vein, rough)
        c[~web] *= (.45 + .55 * ao[~web])[:, None]
        return clamp(c, 0, 1), clamp(rough, .08, 1), np.zeros(len(p))
    def eye(p):
        q = p.copy(); left = q[:, 0] < 0; q[:, 0] = np.abs(q[:, 0]); d = (q - V(*h.eye) * L) / (h.eyer * L); up, fw = d[:, 1], -d[:, 2]; r = np.sqrt(up ** 2 + fw ** 2); a = np.arctan2(up, fw); fibre = .55 + .9 * fbm(np.stack([np.cos(a) * 9, np.sin(a) * 9, r * 2.2], -1), 3)
        iris = {'diamondback': (.36, .25, .105), 'cottonmouth': (.20, .135, .06), 'python': (.40, .28, .13)}.get(id, (.46, .22, .06)); c = lin(iris) * fibre[:, None]
        if id == 'diamondback': c = mix(c, (.05, .035, .025), ease(.30, .12, np.abs(up + .15)) * .7)
        slit = kind != 'colubrid'; pup = (fw / (.17 if kind == 'viper' else .15)) ** 2 + (up / .80) ** 2 if slit else (r / .56) ** 2; c = mix(c, (.004, .004, .005), ease(1.12, .92, pup)); c = mix(c, c * 1.9 + .02, ease(.25, .05, np.abs(np.sqrt(pup) - 1.18)) * .5); c = c * ease(1.02, .80, r)[:, None]; return clamp(c, 0, 1), np.full(len(p), .045)
    def both(p, n, ao, cav, sh):
        c, r, z = paint(p, n, ao, cav, sh); k = sh == 1; c[k], r[k] = eye(p[k]); z = k.astype(float); return c, r, z
    return both

# ------------------------------------------------------------------------------------------------ the rest of the snake
LONG = {'viper': 1.70, 'colubrid': 1.10, 'python': 7.2}
BODY = {'viper': ([.0, .10, .16, .26, .45, .62, .80, .90, .955, 1.0], [.0150, .0150, .0195, .0290, .0370, .0385, .0330, .0215, .0135, .0100]),
        'colubrid': ([.0, .06, .12, .25, .45, .62, .78, .88, .95, 1.0], [.0066, .0068, .0085, .0112, .0125, .0125, .0108, .0070, .0036, .0010]),
        'python': ([.0, .055, .09, .16, .28, .45, .62, .76, .86, .94, 1.0], [.062, .062, .072, .105, .142, .160, .158, .128, .080, .036, .006])}
def ring(kind, a):
    """The outline of a cut through the body, 1 across. a goes round from the middle of the belly. Flat below, and a pit viper has a ridge for a back."""
    x, y = np.sin(a), -np.cos(a); flat = {'viper': .80, 'colubrid': .84, 'python': .82}[kind]; y = np.where(y < -flat + .10, -flat + (y + flat) * .12 - .02, y); y = np.where(y > 0, y * (1.06 if kind == 'viper' else .98), y); x = x * np.where(y > .2, 1 - (.12 if kind == 'viper' else .04) * (y - .2), 1); return x, y
def body(kind, rows, sides):
    h = H[kind]; Lb = LONG[kind]; s0 = h.end * h.L * .90; from scipy.interpolate import PchipInterpolator as Pc
    r = Pc(np.array(BODY[kind][0]) * Lb, BODY[kind][1]); t = np.linspace(0, 1, rows); s = s0 + (Lb - s0) * (t * .75 + .25 * t ** 2.2)
    if kind == 'python': s = s0 + (Lb - s0) * (t * .55 + .45 * t ** 2)
    nk = (h.at('wide', np.array([h.end * h.L * .95]))[0], (h.at('top', np.array([h.end * h.L * .95]))[0] + h.at('down', np.array([h.end * h.L * .95]))[0]) / 2); off = (h.at('top', np.array([h.end * h.L * .95]))[0] - h.at('down', np.array([h.end * h.L * .95]))[0]) / 2
    a = np.linspace(0, 2 * np.pi, sides + 1); x, y = ring(kind, a); R = r(s); w = ease(s0 + 1.2 * h.L, s0, s); P = np.stack([(R * (1 - w) + nk[0] * 1.012 * w)[:, None] * x, (R * (1 - w) + nk[1] * 1.012 * w)[:, None] * y + (off * w)[:, None], np.repeat(s[:, None], sides + 1, 1)], -1)
    du = np.gradient(P, axis=1); du[:, 0] = du[:, -1] = (P[:, 1] - P[:, -2]) / 2; dv = np.gradient(P, s, axis=0); n = np.cross(dv, du); n /= np.maximum(length(n)[..., None], 1e-12)
    if (n[..., :2] * P[..., :2]).sum() < 0: n = -n
    T = du / np.maximum(length(du)[..., None], 1e-12); T = T - n * (T * n).sum(-1, keepdims=True); T /= np.maximum(length(T)[..., None], 1e-12); B = np.cross(n, T); g = np.where((B * dv).sum(-1) < 0, -1., 1.); uv = np.stack([np.repeat(a[None] / (2 * np.pi), rows, 0), np.repeat(s[:, None] / Lb, sides + 1, 1)], -1)
    # equal steps round the skin, not round the angle
    e = length(np.diff(np.stack([x, y], -1), axis=0)); e = np.concatenate([[0], np.cumsum(e)]); uv[..., 0] = e / e[-1]
    i = np.arange(rows - 1)[:, None] * (sides + 1) + np.arange(sides); i = i.ravel(); q = np.stack([i, i + 1, i + sides + 1, i + 1, i + sides + 2, i + sides + 1], -1).reshape(-1, 3); v = P.reshape(-1, 3); N = n.reshape(-1, 3); fn = np.cross(v[q[:, 1]] - v[q[:, 0]], v[q[:, 2]] - v[q[:, 0]]); q = q[:, ::-1] if (fn * N[q[:, 0]]).sum() < 0 else q
    c = np.zeros((len(v), 4)); c[:, 3] = 1; c[:, 1] = np.repeat(ease(h.end * h.L * 1.35, h.end * h.L * .9, s), sides + 1); return dict(v=v, t=q, n=N, tg=np.concatenate([T.reshape(-1, 3), g.reshape(-1, 1)], -1), uv=uv.reshape(-1, 2), c=c)

PALETTE = {'tooth': 0, 'gum': 1, 'tongue': 2, 'tip': 3, 'horn': 4, 'horn2': 5}
def tube(path, radii, sides, col, col2=None, flat=1., up=(0, 1, 0)):
    path = np.asarray(path, float); d = np.gradient(path, axis=0); d /= length(d)[:, None]; u = np.asarray(up, float) - d * (d @ V(*up))[:, None]; u /= np.maximum(length(u)[:, None], 1e-9); w = np.cross(d, u); a = np.linspace(0, 2 * np.pi, sides, endpoint=False); n = np.cos(a)[None, :, None] * w[:, None] + np.sin(a)[None, :, None] * u[:, None] * 1.
    v = path[:, None] + np.asarray(radii)[:, None, None] * (np.cos(a)[None, :, None] * w[:, None] + flat * np.sin(a)[None, :, None] * u[:, None]); k = len(path); i = (np.arange(k - 1)[:, None] * sides + np.arange(sides)).ravel(); j = (np.arange(k - 1)[:, None] * sides + (np.arange(sides) + 1) % sides).ravel(); t = np.stack([i, j, i + sides, j, j + sides, i + sides], -1).reshape(-1, 3); v = v.reshape(-1, 3); n = n.reshape(-1, 3)
    fn = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); t = t[:, ::-1] if (fn * n[t[:, 0]]).sum() < 0 else t; cc = np.interp(np.arange(k), [0, k - 1], [PALETTE[col], PALETTE[col2 or col]]); uv = np.stack([np.repeat((cc + .5) / 8, sides), np.full(len(v), .5)], -1); return v, t, n, uv
def bits(kind):
    h = H[kind]; L = h.L; out = []
    def put(g, c): v, t, n, uv = g; out.append((v, t, n, uv, np.tile(np.asarray(c, float), (len(v), 1)) if np.ndim(c) == 1 else c))
    def tooth(root, way, back, long, r, jaw, fang=0.):
        root, way, back = V(*root), V(*way), V(*back); s = np.linspace(0, 1, 6); path = root + (way[None] * (s ** .95)[:, None] + back[None] * (s ** 2.2)[:, None]) * long; put(tube(path, r * (1 - s ** 1.6) + 1e-5, 7, 'tooth'), (jaw, 1, fang, 1)); q = np.linspace(-.25, .32, 4); put(tube(root + (way[None] * q[:, None]) * long, r * np.array([2.1, 1.95, 1.5, 1.0]), 8, 'gum'), (jaw, 1, fang, 1))
    down = lambda p: h.turn(np.asarray(p, float)[None], -h.gape)[0]
    if kind == 'viper':
        for sx in (-1, 1): tooth((sx * .118 * L, .030 * L, .150 * L), (0, -1, 0), (0, 0, .34), .26 * L, .0165 * L, 0., 1.)
    if kind == 'python':
        for sx in (-1, 1):
            for k in range(13): z = .055 + .058 * k; w = h.at('wide', np.array([z * L]))[0]; big = 1.25 - .06 * k + .15 * (k in (1, 2, 3)); tooth((sx * (w - h.lipt * 1.15 * L), h.at('lip', np.array([z * L]))[0] + .012 * L, z * L), (0, -1, .15), (0, 0, .55), .050 * L * big, .0062 * L * big, 0.)
            for k in range(11): z = .16 + .062 * k; w = h.at('wide', np.array([z * L]))[0]; roof = h.at('lip', np.array([z * L]))[0] + h.roof * L * ease(0, .25, z) - .55 * (w * .36) ** 2 / w; tooth((sx * w * .36, roof - .001 * L, z * L), (0, -1, .15), (0, 0, .55), .036 * L * (1.1 - .04 * k), .0050 * L, 0.)
            for k in range(12):
                z = .060 + .056 * k; w = h.at('wide', np.array([z * L]))[0]; root = V(sx * (w - h.lipt * 1.15 * L), h.at('lip', np.array([z * L]))[0] - .012 * L, z * L); a = down(root); b = down(root + V(0, 1, .15)) - a; c = down(root + V(0, 0, .55)) - a; tooth(a, b, c, .046 * L * (1.2 - .045 * k), .0060 * L, 1.)
    # the tongue: out of the front of the lower jaw, laid out as if the mouth were shut
    tl = .46 * L; y0 = h.at('lip', np.array([.0]))[0] - .004 * L; s = np.linspace(0, 1, 9)
    for sx in (-1, 1):
        fork = ease(.60, 1., s); path = np.stack([sx * (.004 * L + .085 * L * fork), np.full(9, y0), .16 * L - s * (tl + .16 * L)], -1); put(tube(path, L * np.interp(s, [0, .55, 1], [.013, .0095, .0016]), 6, 'tongue', 'tip', flat=.45), (0, 1, .5, 1))
    if kind == 'viper':                                                                                     # nine rings of horn, each hooked into the next
        s0 = LONG[kind] - .004; z = s0; r = .0092
        for k in range(10):
            w = .0078 * (1 - .035 * k); prof = [(0, .62), (.18, .98), (.42, 1.), (.55, .80), (.72, .86), (.9, .82), (1.0, .55)]; path = [(0, 0, z + q * w) for q, _ in prof]; rr = r * (1 - .045 * k); put(tube(path, [rr * m for _, m in prof], 14, 'horn', 'horn2', flat=.62), (0, 0, .25, 1)); z += w * .80
        put(tube([(0, 0, z), (0, 0, z + .003), (0, 0, z + .0045)], [r * .5, r * .42, .0002], 10, 'horn2', flat=.62), (0, 0, .25, 1))
    v, t, n, uv, c = [], [], [], [], []; o = 0
    for g in out: v.append(g[0]); t.append(g[1] + o); n.append(g[2]); uv.append(g[3]); c.append(g[4]); o += len(g[0])
    v, t, n, uv, c = (np.concatenate(q) for q in (v, t, n, uv, c)); tg = np.tile(V(1, 0, 0, 1), (len(v), 1)); return dict(v=v, t=t, n=n, tg=tg, uv=uv, c=c)

def write(name, parts):
    buf, views, acc, prims, mats = b'', [], [], [], []
    def put(a, comp, typ, target, mm=False, norm=False):
        nonlocal buf; buf += b'\0' * (-len(buf) % 4); views.append({'buffer': 0, 'byteOffset': len(buf), 'byteLength': a.nbytes, 'target': target}); buf += a.tobytes(); d = {'bufferView': len(views) - 1, 'componentType': comp, 'count': len(a), 'type': typ}
        if norm: d['normalized'] = True
        if mm: d['min'], d['max'] = a.min(0).tolist(), a.max(0).tolist()
        acc.append(d); return len(acc) - 1
    f = lambda a: np.asarray(a).astype(np.float32)
    for k, p in enumerate(parts):
        at = {'POSITION': put(f(p['v']), 5126, 'VEC3', 34962, mm=True), 'NORMAL': put(f(p['n']), 5126, 'VEC3', 34962), 'TANGENT': put(f(p['tg']), 5126, 'VEC4', 34962), 'TEXCOORD_0': put(f(p['uv']), 5126, 'VEC2', 34962), 'COLOR_0': put(f(p['c']), 5126, 'VEC4', 34962)}
        big = len(p['v']) >= 65536; prims.append({'attributes': at, 'indices': put(np.asarray(p['t']).astype(np.uint32 if big else np.uint16).ravel(), 5125 if big else 5123, 'SCALAR', 34963), 'material': k}); mats.append({'name': ['head', 'body', 'bits'][k]})
    g = {'asset': {'version': '2.0', 'generator': 'build_snakes.py'}, 'scene': 0, 'scenes': [{'nodes': [0]}], 'nodes': [{'name': 'mesh', 'mesh': 0}], 'meshes': [{'name': name, 'primitives': prims}], 'materials': mats, 'accessors': acc, 'bufferViews': views, 'buffers': [{'byteLength': len(buf)}]}
    js = json.dumps(g, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4); buf += b'\0' * (-len(buf) % 4)
    with open(os.path.join(OUT, name + '.glb'), 'wb') as fh: fh.write(struct.pack('<4sII', b'glTF', 2, 28 + len(js) + len(buf)) + struct.pack('<I4s', len(js), b'JSON') + js + struct.pack('<I4s', len(buf), b'BIN\0') + buf)

SIZE = {'viper': 1024, 'colubrid': 1024, 'python': 2048}
TRIS = {'viper': 7000, 'colubrid': 1500, 'python': 15000}
RING = {'viper': (150, 20), 'colubrid': (84, 10), 'python': (190, 32)}
_unwrap = S.unwrap
def make(kind):
    h = H[kind]; L = h.L; S.unwrap = lambda v, t, n, size: _unwrap(v / L * 4, t, n, size)                       # small things come apart into dust otherwise
    low = V(-.47, -1.16, -.03) * L; high = V(.47, .32, h.end) * L; small = 'SMALL' in os.environ; step = L / (95 if small else 150)
    f = h.solid; v, t = mesh_region(f, low, high, step, TRIS[kind]); keep = v[t].mean(1)[:, 2] < h.end * L * .985; t = t[keep & ~((np.abs(np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])[:, 2]) > 0) & (v[t][:, :, 2].min(1) > h.end * L * .97))]; used = np.unique(t); m = np.zeros(len(v), int); m[used] = np.arange(len(used)); v, t = v[used], m[t]; t, n = orient(f, v, t)
    e = h.eyes; ec = V(*h.eye) * L; er = h.eyer * L * 1.05; ev, et = [], []
    for sx in (-1, 1): a, b = mesh_region(e, ec * V(sx, 1, 1) - er * 1.0, ec * V(sx, 1, 1) + er * 1.0, er / 14, 260 if kind != 'colubrid' else 90); et.append(b + sum(len(q) for q in ev)); ev.append(a)
    ev, et = np.concatenate(ev), np.concatenate(et); et, en = orient(e, ev, et); got = {}
    real, S.write_glb = S.write_glb, lambda *a: got.update(a=a)
    def fine(p, j): return -plates(h, p, kind)[0] * (1. if kind != 'colubrid' else .8) + 0 if j == 0 else 0
    main = {'viper': 'diamondback', 'colubrid': 'corn', 'python': 'python'}[kind]; more = {'snake_cotton': painter(kind, 'cottonmouth')} if kind == 'viper' else {}
    S.bake('snake_' + kind, [(0, f, v, t, n), (1, e, ev, et, en)], SIZE[kind], painter(kind, main), fine=fine, bones=[1], weights=lambda v, b, sid: sid, ao_scale=L / .062 * .8, detail=max(1., L / .062 * .8), more=more); S.write_glb = real
    _, v, t, n, tg, uv, _, sid = got['a']; c = np.zeros((len(v), 4)); c[:, 3] = 1; c[:, 0] = np.where(sid == 0, h.weights(v), 0); c[:, 1] = ease(h.end * L * 1.35, h.end * L * .9, v[:, 2])
    B = body(kind, *RING[kind]); D = bits(kind); write('snake_' + kind, [dict(v=v, t=t, n=n, tg=tg, uv=uv, c=c), B, D]); print(kind, 'head', len(t), 'body', len(B['t']), 'bits', len(D['t']), 'hinge', round(h.hy, 5), round(h.hz, 5), 'gape', h.gape, 'neck ends', round(h.end * L, 4))

if __name__ == '__main__':
    todo = sys.argv[1:] or ['skins', 'scales', 'viper', 'colubrid', 'python']
    if 'skins' in todo:
        skins(); strip = [(.86, .80, .66), (.72, .42, .40), (.055, .020, .028), (.020, .012, .016), (.50, .41, .27), (.30, .23, .145), (.5, .5, .5), (.5, .5, .5)]; save_png(os.path.join(OUT, 'snake_bits_a.png'), np.repeat(np.repeat(np.array(strip)[None], 8, 0), 8, 1))
    if 'scales' in todo: scales()
    for k in ('viper', 'colubrid', 'python'):
        if k in todo: make(k)
