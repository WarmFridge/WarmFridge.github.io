#!/usr/bin/env python3
"""The fittings in "No Vacancy". Usage: python3 tools/build_motel_models.py [handset phone toilet shower valve spout curtain glass plate bug_roach bug_beetle bug_pede bug_moth]"""
import sys
import numpy as np
from build_mast_models import Geo, lathe
from sculpt import V

def ring(rx, rz, y, n=28, c=(0, 0), p=2.): return [V(c[0] + rx * np.sign(np.cos(b)) * abs(np.cos(b)) ** (2 / p), y, c[1] + rz * np.sign(np.sin(b)) * abs(np.sin(b)) ** (2 / p)) for b in np.linspace(0, 2 * np.pi, n + 1)]
def stack(g, rings, flip=False): g.grid(rings, [[(j / 28, i / len(rings)) for j in range(len(rings[0]))] for i in range(len(rings))], flip)
def turn(rs, f): return [[f(q) for q in r] for r in rs]

def handset():
    """Lies along y, 21 cm. The ear is at the top, both cups look towards +z."""
    g = Geo(); path = [V(0, y, -.012 - .020 * np.cos(y / .085 * np.pi / 2)) for y in np.linspace(-.085, .085, 13)]; P = []
    for q in path: P.append([q + V(.0135 * np.sign(np.cos(b)) * abs(np.cos(b)) ** .7, 0, .0105 * np.sign(np.sin(b)) * abs(np.sin(b)) ** .7) for b in np.linspace(0, 2 * np.pi, 15)])
    g.grid(P, [[(j / 14, i / 12) for j in range(15)] for i in range(13)])
    for y, r in ((.082, .0265), (-.082, .0275)):
        pr = [(.0004, -.027), (.7, -.026), (.95, -.018), (1., -.006), (1., .010), (.93, .0155), (.72, .0150), (.66, .0115), (.0004, .0105)]; g.grid([[V(r * a * np.cos(b), y + r * a * np.sin(b), z) for b in np.linspace(0, 2 * np.pi, 23)] for a, z in pr], [[(j / 22, i / 8) for j in range(23)] for i in range(9)], True)
    g.save('handset')

def phone():
    """The wall phone, with its cradle down the left. Back on z = 0."""
    g = Geo(); rs = [[V(q[0], q[2], z) for q in ring(.098 * s, .108 * s, 0, 36, p=6.)] for s, z in ((1., 0), (1., .030), (.985, .046), (.94, .056), (.90, .058), (.0005, .058))]; g.grid(rs, [[(j / 36, i / 5) for j in range(37)] for i in range(6)], True)
    for y in (.082, -.082): g.box((-.062, y, .062), (.050, .036, .018), (.5, .5))
    for r in range(4):
        for c in range(3): g.box((.014 + c * .027, .034 - r * .024, .061), (.019, .016, .010), (.5, .5))
    g.save('phone', True)

def toilet():
    """Floor at y = 0, wall behind at z = 0, bowl towards +z. The lid has gone."""
    g = Geo(); o = []
    for y, rx, rz, z in ((0, .115, .20, .33), (.03, .110, .195, .33), (.14, .092, .165, .33), (.24, .120, .185, .36), (.33, .170, .220, .39), (.385, .186, .235, .40), (.400, .182, .232, .40), (.400, .135, .185, .41), (.36, .125, .170, .41), (.27, .085, .115, .39), (.23, .045, .055, .36), (.225, .0005, .0005, .36)): o.append(ring(rx, rz, y, 28, (0, z), 2.2))
    stack(g, o); s = [ring(a * .190, a * .240, y, 28, (0, .405), 2.2) for a, y in ((1., .402), (1.02, .412), (1., .424), (.90, .428), (.74, .424), (.70, .412), (.72, .402))]; stack(g, s)
    t = [ring(.215, .085, y, 28, (0, .100), 7.) for y in (.40, .41, .72, .74)] + [ring(.226, .096, y, 28, (0, .100), 7.) for y in (.742, .768)] + [ring(.215, .085, .778, 28, (0, .100), 7.), ring(.0005, .0005, .778, 28, (0, .100))]; stack(g, t)
    g.sweep([V(-.17, .67, .19), V(-.17, .67, .215), V(-.10, .663, .222)], .0065, 8, lambda i, j, L: (j, L)); g.save('toilet')

def shower():
    """The arm leaves the wall at the origin, along +z. The head hangs at its end, face at (0, -.055, .345), tilted 22 degrees out."""
    g = Geo(); f = [(.0005, .0), (.036, .0), (.036, .006), (.020, .016), (.012, .018)]; g.grid([[V(r * np.cos(b), r * np.sin(b), z) for b in np.linspace(0, 2 * np.pi, 21)] for r, z in f], [[(j / 20, i / 4) for j in range(21)] for i in range(5)], True)
    g.sweep([V(0, 0, .0), V(0, .008, .08), V(0, .030, .18), V(0, .040, .25), V(0, .032, .295), V(0, .012, .318)], .0105, 12, lambda i, j, L: (j, L)); a = np.radians(22); ax = V(0, -np.cos(a), np.sin(a)); e1 = V(1, 0, 0); e2 = np.cross(ax, e1); o = V(0, .012, .318)
    pr = [(.012, -.004), (.017, .0), (.017, .014), (.013, .018), (.020, .026), (.044, .046), (.054, .056), (.054, .066), (.050, .070), (.0005, .0705)]; g.grid([[o + ax * h + r * (np.cos(b) * e1 + np.sin(b) * e2) for b in np.linspace(0, 2 * np.pi, 27)] for r, h in pr], [[(j / 26, i / 9) for j in range(27)] for i in range(10)], False); g.save('shower')
    h = Geo(); c = o + ax * .0712                                                                              # the holes
    for n, R in ((1, 0), (6, .014), (12, .027), (18, .040)):
        for k in range(n):
            b = 2 * np.pi * k / n; q = c + R * (np.cos(b) * e1 + np.sin(b) * e2); w = [q + .0032 * (np.cos(t) * e1 + np.sin(t) * e2) for t in np.linspace(0, 2 * np.pi, 7)[:-1]]
            for j in range(1, 5): h.tri(w[0], w[j], w[j + 1], (0, 0))
    h.save('holes', True)

def valve():
    """A four-armed tap, turning round z. The wall is at z = 0."""
    g = Geo(); f = [(.0005, .0), (.034, .0), (.034, .008), (.016, .020), (.014, .034), (.020, .038), (.020, .058), (.015, .064), (.0005, .065)]; g.grid([[V(r * np.cos(b), r * np.sin(b), z) for b in np.linspace(0, 2 * np.pi, 21)] for r, z in f], [[(j / 20, i / 8) for j in range(21)] for i in range(9)], True)
    for k in range(4): b = k * np.pi / 2; d = V(np.cos(b), np.sin(b), 0); g.sweep([d * .012 + V(0, 0, .048), d * .030 + V(0, 0, .048), d * .040 + V(0, 0, .048), d * .046 + V(0, 0, .048), d * .0485 + V(0, 0, .048)], [.0062, .0056, .0084, .0076, .001], 9, lambda i, j, L: (j, L), up=(0, 0, 1))
    g.save('valve')

def spout():
    """Kitchen tap. Stands at the origin, spout towards +z."""
    g = Geo(); lathe(g, [(.0005, 0), (.026, 0), (.026, .006), (.015, .014), (.013, .05), (.0005, .055)], 18, lambda i, j: (j, i)); g.sweep([V(0, .03, 0), V(0, .14, .0), V(0, .195, .025), V(0, .215, .075), V(0, .200, .130), V(0, .165, .148)], .0095, 12, lambda i, j, L: (j, L))
    for s in (-1, 1): g.sweep([V(0, .030, 0), V(s * .045, .030, 0)], .008, 9, lambda i, j, L: (j, L)); lathe2 = [V(s * .045, .022, 0), V(s * .045, .046, 0), V(s * .045, .058, 0)]; g.sweep(lathe2, [.011, .013, .009], 10, lambda i, j, L: (j, L)); g.sweep([V(s * .045, .054, -.024), V(s * .045, .054, .024)], .006, 8, lambda i, j, L: (j, L)); g.sweep([V(s * .045 - .024, .054, 0), V(s * .045 + .024, .054, 0)], .006, 8, lambda i, j, L: (j, L))
    g.save('spout')

def curtain():
    """Pushed along its rail, so it hangs in deep folds. 0.42 m of rail, 1.86 m long, hangs from y = 0."""
    g = Geo(); n, m = 96, 14; P, U = [], []
    for i in range(m + 1):
        t = i / m; y = -1.86 * t; P.append([V(.42 * j / n + .012 * np.sin(j * .9 + t * 3) * t, y + .012 * np.sin(j * .33) * t, (.034 + .022 * t) * np.sin(j / n * 2 * np.pi * 8 + .5 * np.sin(t * 2.4)) + .010 * np.sin(j * .21 + 4 * t)) for j in range(n + 1)]); L = np.concatenate([[0], np.cumsum([np.linalg.norm(P[-1][j + 1] - P[-1][j]) for j in range(n)])]); U.append([(L[j], t) for j in range(n + 1)])
    g.grid(P, U, True); g.save('curtain')

def glass():
    g = Geo(); lathe(g, [(.0005, .098), (.026, .098), (.0285, .095), (.036, .0), (.0345, .0), (.0270, .090), (.0005, .091)], 26, lambda i, j: (j, i / 6)); g.save('glass_up')
def plate():
    g = Geo(); lathe(g, [(.0005, .004), (.060, .004), (.075, .008), (.115, .021), (.117, .019), (.078, .003), (.055, 0), (.0005, 0)][::-1], 34, lambda i, j: (j, i / 7)); g.save('plate')

# ---- the small ones. Real size, facing -z, feet at y = 0. u < 1 is the body (along it), 2 to 3 is a leg (its place in the step), 4 is a feeler; v runs out along the limb
def ribbon(g, pts, w, u):
    for i in range(len(pts) - 1):
        a, b = V(*pts[i]), V(*pts[i + 1]); f = (b - a) / np.linalg.norm(b - a); x = np.cross(f, V(.35, 1, .2)); x /= np.linalg.norm(x); x = (x + V(0, .7, 0)); x /= np.linalg.norm(x); wa, wb = (w * (1 - .55 * k / (len(pts) - 1)) for k in (i, i + 1)); n = len(pts) - 1
        g.add([a - x * wa, a + x * wa, b + x * wb, b - x * wb], [(0, 1, 2), (0, 2, 3)], [(u, i / n), (u, i / n), (u, (i + 1) / n), (u, (i + 1) / n)])
def hull(g, rings, sides=8):
    """rings: (z, half width, top, bottom)"""
    z0, z1 = rings[0][0], rings[-1][0]; P = [[V(w * np.cos(b), (t + o) / 2 + (t - o) / 2 * np.sin(b), z) for b in np.linspace(0, 2 * np.pi, sides + 1)] for z, w, t, o in rings]; g.grid(P, [[((z - z0) / (z1 - z0) * .98, (t + o) and np.sin(b) * .5 + .5) for b in np.linspace(0, 2 * np.pi, sides + 1)] for z, w, t, o in rings], True)
def bug_roach():
    g = Geo(); m = .001; hull(g, [(a * m, b * m, c * m, d * m) for a, b, c, d in ((-17.5, .2, 3.6, 2.2), (-16, 2.6, 4.6, 1.6), (-13.5, 5.2, 6.2, 1.4), (-9, 7.0, 7.4, 1.3), (-7.5, 6.6, 6.8, 1.3), (2, 7.6, 7.2, 1.4), (12, 6.4, 5.6, 1.6), (18, 2.6, 4.0, 2.2), (20.5, .2, 3.2, 2.8))])
    for s in (-1, 1):
        for k, (z, kx, kz, fx, fz) in enumerate(((-10, 11, -14, 15, -20), (-4, 13, -2, 19, 2), (2, 13, 9, 19, 20))): ribbon(g, [(s * 4 * m, 2.4 * m, z * m), (s * kx * m, 5.6 * m, kz * m), (s * fx * m, .1 * m, fz * m)], .95 * m, 2 + ((k + (s > 0)) % 2) * .5)
        ribbon(g, [(s * 1.4 * m, 4 * m, -17 * m), (s * 7 * m, 8 * m, -27 * m), (s * 15 * m, 8 * m, -38 * m), (s * 21 * m, 5 * m, -50 * m)], .42 * m, 4 + (s > 0))
    g.save('bug_roach')
def bug_beetle():
    g = Geo(); m = .001; hull(g, [(a * m, b * m, c * m, d * m) for a, b, c, d in ((-11, .2, 3.4, 2.4), (-10, 2.6, 4.6, 1.6), (-7.6, 3.4, 5.4, 1.3), (-7, 5.2, 6.4, 1.2), (-3, 5.9, 7.4, 1.1), (-2.4, 5.5, 7.0, 1.1), (3, 6.7, 9.4, 1.1), (8.5, 5.2, 7.2, 1.4), (11.5, .2, 3.6, 2.6))], 9)
    for s in (-1, 1):
        for k, (z, kx, kz, fx, fz) in enumerate(((-5, 9.5, -8, 11.5, -13), (-1, 10.5, 0, 14, 2), (4, 10, 8, 13, 14))): ribbon(g, [(s * 4 * m, 2 * m, z * m), (s * kx * m, 5 * m, kz * m), (s * fx * m, .1 * m, fz * m)], .75 * m, 2 + ((k + (s > 0)) % 2) * .5)
        ribbon(g, [(s * 1.5 * m, 3.6 * m, -10.5 * m), (s * 4.5 * m, 5.5 * m, -14 * m), (s * 7 * m, 5 * m, -16.5 * m)], .42 * m, 4 + (s > 0))
    g.save('bug_beetle')
def bug_pede():
    """A house centipede: a thin body and far too many legs."""
    g = Geo(); m = .001; hull(g, [(a * m, b * m, c * m, d * m) for a, b, c, d in ((-17, .2, 6, 5), (-15.5, 2.3, 7.6, 4.2), (-12, 2.0, 7.4, 4.4), (0, 2.5, 7.9, 4.2), (12, 1.9, 7.2, 4.6), (17, .2, 6, 5.4))], 6); n = 14
    for s in (-1, 1):
        for k in range(n): z = -13 + 28 * k / (n - 1); r = 13 + 13 * (k / n) ** 1.6; sw = -7 + 20 * k / n; ribbon(g, [(s * 1.6 * m, 5.6 * m, z * m), (s * r * .55 * m, (11 + 3 * k / n) * m, (z + sw * .35) * m), (s * r * m, .1 * m, (z + sw) * m)], .5 * m, 2 + ((k * .19 + .5 * (s > 0)) % 1) * .98)
        ribbon(g, [(s * .9 * m, 6.4 * m, -16.5 * m), (s * 9 * m, 11 * m, -26 * m), (s * 18 * m, 8 * m, -40 * m)], .36 * m, 4 + (s > 0))
    g.save('bug_pede')
def bug_moth():
    """u 6 is a wing."""
    g = Geo(); m = .001; hull(g, [(a * m, b * m, c * m, d * m) for a, b, c, d in ((-7, .2, 3, 2), (-5.5, 2.0, 4.6, .8), (-1, 2.4, 5.0, .4), (6, 1.4, 3.6, 1), (8, .2, 2.4, 2))], 6)
    for s in (-1, 1):
        q = [(s * 1 * m, 4 * m, -4 * m), (s * 17 * m, 4 * m, -7 * m), (s * 15 * m, 4 * m, 3 * m), (s * 9 * m, 4 * m, 10 * m), (s * 1 * m, 4 * m, 7 * m)]; g.add(q, [(0, 1, 2), (0, 2, 3), (0, 3, 4)], [(6, abs(c[0]) / .017) for c in q])
    g.save('bug_moth')

if __name__ == '__main__':
    for k in sys.argv[1:] or ['handset', 'phone', 'toilet', 'shower', 'valve', 'spout', 'curtain', 'glass', 'plate', 'bug_roach', 'bug_beetle', 'bug_pede', 'bug_moth']: globals()[k]()
