#!/usr/bin/env python3
"""Builds everything in "Warning Light" that is not put together in the game: the mast, the ground props, the hook, the lamp and the bag.

Usage: python3 tools/build_mast_models.py [mast lamp hook bag]
"""
import json, os, sys
import numpy as np
from build_water_models import save_poly
from sculpt import V

class Geo:
    def __init__(s): s.v, s.t, s.u = [], [], []
    def add(s, v, t, u): o = len(s.v); s.v += [tuple(q) for q in v]; s.u += [tuple(q) for q in u]; s.t += [tuple(int(k) + o for k in q) for q in t]
    def grid(s, P, U, flip=False):
        """P[i][j] points, wound so that the outside is the side where i x j points out."""
        P, U = np.asarray(P, float), np.asarray(U, float); a, b = P.shape[:2]; k = lambda i, j: i * b + j; t = []
        for i in range(a - 1):
            for j in range(b - 1): q = [(k(i, j), k(i + 1, j), k(i, j + 1)), (k(i, j + 1), k(i + 1, j), k(i + 1, j + 1))]; t += [(x, z, y) for x, y, z in q] if flip else q
        s.add(P.reshape(-1, 3), t, U.reshape(-1, 2))
    def sweep(s, path, r, sides, u=lambda i, j, L: (j, L), closed=False, up=(0, 1, 0)):
        """A tube along a path."""
        path = np.asarray(path, float); n = len(path); r = np.broadcast_to(r, n); P, U, L = [], [], 0.; x = None
        for i in range(n):
            f = path[(i + 1) % n] - path[i - 1] if closed else path[min(i + 1, n - 1)] - path[max(i - 1, 0)]; f = f / np.linalg.norm(f)
            if x is None: w = np.asarray(up, float); w = w if abs(f @ w) < .95 else V(1, .1, .05); x = np.cross(f, w)
            x = x - f * (x @ f); x /= np.linalg.norm(x); y = np.cross(f, x); L += np.linalg.norm(path[i] - path[i - 1]) if i else 0
            P.append([path[i] + r[i] * (np.cos(a) * x + np.sin(a) * y) for a in np.linspace(0, 2 * np.pi, sides + 1)]); U.append([u(i, j / sides, L) for j in range(sides + 1)])
        s.grid(P, U, True)
    def box(s, c, size, uv, yaw=0., drop=()):
        c, h = np.asarray(c, float), np.asarray(size, float) / 2; ca, sa = np.cos(yaw), np.sin(yaw)
        for ax in range(3):
            for sg in (-1, 1):
                if (ax, sg) in drop: continue
                a, b = [(1, 2), (2, 0), (0, 1)][ax]; q = []
                for e, f in ((-1, -1), (1, -1), (1, 1), (-1, 1)): p = np.zeros(3); p[ax] = sg * h[ax]; p[a] = e * h[a]; p[b] = f * h[b]; q.append(c + V(p[0] * ca + p[2] * sa, p[1], -p[0] * sa + p[2] * ca))
                s.add(q, [(0, 1, 2), (0, 2, 3)] if sg > 0 else [(0, 2, 1), (0, 3, 2)], [uv] * 4)
    def tri(s, a, b, c, uv): s.add([a, b, c], [(0, 1, 2)], [uv] * 3)
    def save(s, name, flat=False): save_poly(name, s.v, s.t, s.u, flat)

LEG = [V(-.60, 0, -.90), V(-.60, 0, .90), V(.96, 0, 0)]
def mast():
    """306 m of lattice, in 2 m bays. u goes round a tube, v is metres along it. The face towards the cage is the plane x = -.6."""
    g = Geo(); tube = lambda a, b, r, n: g.sweep([a, b], r, n, lambda i, j, L: (j * r * 7, a[1] + (b[1] - a[1]) * i + (0 if abs(b[1] - a[1]) > .1 else L)))
    for k in range(153):
        y = V(0, 2. * k, 0)
        for i in range(3):
            a, b = LEG[i], LEG[(i + 1) % 3]; tube(a + y, a + y + V(0, 2, 0), .052, 8); tube(a + y, b + y, .026, 5)
            tube(a + y, b + y + V(0, 2, 0), .020, 4) if (k + i) % 2 else tube(b + y, a + y + V(0, 2, 0), .020, 4)
    g.save('mast')

# ---- things on the ground: u picks a colour in props.gdshader, v shades it

def lathe(g, prof, n, uv):
    P = [[V(r * np.cos(b), y, r * np.sin(b)) for b in np.linspace(0, 2 * np.pi, n + 1)] for r, y in prof]; g.grid(P, [[uv(i, j / n) for j in range(n + 1)] for i in range(len(prof))])
def lamp():
    """The red bulb: glass with ridges, a brass collar below. Stands on y = 0. u is 0 for glass and 1 for brass, v is height."""
    g = Geo(); pr = [(.0002, 0), (.030, 0), (.031, .004), (.031, .020), (.034, .022), (.034, .040), (.037, .043)]; lathe(g, pr, 28, lambda i, j: (1., pr[i][1])); gl = [(.036, .043)]
    for k in range(41): t = k / 40; y = .043 + .150 * t; r = .056 * (1 - max(0, (t - .55) / .45) ** 2.6) ** .5 * min(1, .66 + t * 1.7); gl.append((max(r, .0004) + (.0016 * np.cos(k * np.pi) if .16 < t < .86 else 0), y))
    lathe(g, gl, 28, lambda i, j: (0., gl[i][1])); g.save('lamp')
def hook():
    """A big steel snap hook. The eye for the strap is at the origin, the hook hangs below it, 15 cm long."""
    g = Geo(); a = np.linspace(0, 2 * np.pi, 22, endpoint=False); C = lambda P, r, n=8, k=0.: g.sweep(P, r, n, lambda i, j, L: (j * .1, L), True, (0, 0, 1))
    C(np.array([V(.026 * np.cos(t), .010 * np.sin(t) - .006, 0) for t in np.append(a, a[0])]), .0052)
    def smooth(P, R, n):
        P = np.array(P, float); u = np.linspace(0, len(P) - 1, n); from scipy.interpolate import CubicSpline
        return list(CubicSpline(np.arange(len(P)), P)(u)), list(np.interp(u, np.arange(len(P)), R))
    g.sweep(*smooth([V(-.004, -.018, 0), V(-.020, -.032, 0), V(-.030, -.055, 0), V(-.031, -.090, 0), V(-.024, -.122, 0), V(-.004, -.138, 0), V(.018, -.130, 0), V(.028, -.112, 0), V(.027, -.098, 0)], [.0075, .0080, .0080, .0080, .0080, .0080, .0075, .0065, .0050], 34), 12, lambda i, j, L: (j * .1, L), False, (0, 0, 1))
    g.sweep(*smooth([V(.004, -.020, 0), V(.022, -.036, 0), V(.029, -.066, 0), V(.028, -.096, 0)], [.0060, .0052, .0046, .0044], 14), 10, lambda i, j, L: (j * .1, L), False, (0, 0, 1)); g.save('hook')
def bag():
    """A canvas bucket for tools, open at the top, hanging from y = 0."""
    g = Geo(); N = 30; f = lambda a, y: 1 + .035 * np.sin(5 * a + 9 * y) + .025 * np.sin(8 * a - 14 * y + 1) + .05 * np.cos(2 * a) * (1 + y * 3); ring = lambda r, y: [V(r * f(b, y) * np.cos(b), y + .006 * np.sin(3 * b), r * f(b, y) * np.sin(b)) for b in np.linspace(0, 2 * np.pi, N + 1)]
    out = [(.001, -.300), (.085, -.300), (.103, -.288), (.112, -.24), (.110, -.18), (.114, -.12), (.112, -.06), (.120, -.022), (.121, -.006), (.115, .0), (.108, -.008), (.106, -.06), (.103, -.16), (.098, -.27), (.001, -.275)]
    P = [ring(*q) for q in out]; L = np.cumsum([0] + [np.hypot(a[0] - b[0], a[1] - b[1]) for a, b in zip(out[1:], out)]); g.grid(P, [[(j / N * .75, l) for j in range(N + 1)] for l in L])
    for s in (-1, 1): g.sweep([V(-.085, -.02, s * .070), V(-.075, .055, s * .062), V(-.035, .115, s * .030), V(0, .130, s * .010), V(.035, .115, s * .030), V(.075, .055, s * .062), V(.085, -.02, s * .070)], .0055, 6, lambda i, j, L: (j * .05, L))
    g.save('bag')

if __name__ == '__main__':
    for k in sys.argv[1:] or ['mast', 'lamp', 'hook', 'bag']: globals()[k]()
