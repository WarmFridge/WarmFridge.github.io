#!/usr/bin/env python3
"""What lies and lives on the bottom in "Slack Water": the wreck, its screw, and everything that grows on them and on the edge of the shelf: python3 tools/build_reef.py [wreck screw kinds rock fish grow]
kinds makes one of each living thing and paints them (art/reef_a.png); grow puts them out by the hundred and joins them into art/reef_top.glb and art/reef_deep.glb. The trench itself is trench() in build_water_models.py."""
import json, os, struct, sys
import numpy as np
from hard import *
from hard import _grime, _o, _ring
from build_water_props import between, curve, rounded, sweep, tris_of
HERE = os.path.dirname(os.path.abspath(__file__)); R90 = np.pi / 2; SCREW = -118.8
unit = lambda a: np.asarray(a, float) / np.linalg.norm(a)

# ---------------------------------------------------------------- the wreck: a 64 m coaster. Stern at z = 0, bow at z = -64, keel at y = 0
Z_ = unit((-.98, .05, .20)); X_ = unit(np.cross(unit((-.06, 1, -.17)), Z_)); WB = np.stack([X_, np.cross(Z_, X_), Z_], 1); WO = V(2.5, SCREW + 1.9, -4.7) - WB @ V(0, 1.95, -.3)      # how slack_water.gd lays it on its ledge
to_wreck = lambda p: (np.asarray(p, float) - WO) @ WB; to_world = lambda p: np.asarray(p, float) @ WB.T + WO
EYES = [to_wreck((x, y, z)) for y in (-84, -95, -103, -108, -112, -115, -116.5, -118, -122, -128) for x, z in ((0, 0), (-.8, .8), (.6, .5))]
def hw(z): return 5.2 * (1 - np.clip((-z - 46) / 18, 0, 1) ** 2.2) * (.62 + .38 * step(0, 10, -z))
def sheer(z): return 7.4 + 2.6 * np.clip((-z - 42) / 22, 0, 1) ** 2 + .9 * np.clip((10 + z) / 10, 0, 1) ** 2
def skin(z, a, out=0.):
    """A place on the plating: a from 0 at the keel to 1 at the rail."""
    w, h = hw(z), sheer(z); fine = step(0, 16, -z) * (1 - np.clip((-z - 48) / 16, 0, 1) ** 1.3); keel = 3.3 * (1 - step(0, 9, -z)); yy = keel + (h - keel) * a ** (1.05 + .5 * fine); full = 1 - (1 - np.clip(a * (1.25 + 3.4 * fine), 0, 1)) ** (2 + 2 * fine)
    return V(w * full + out, yy, z - (3.2 * np.clip((-z - 56) / 8, 0, 1) * a) + 1.7 * np.clip(1 + z / 6, 0, 1) * a ** 2)
def dens(z): return float(np.clip(9 / (3 + abs(z)), .17, 1))
mir = lambda s: S(1) if s > 0 else S(-1, 1, 1)

def crust(g, k=1.):
    """How much has grown on a place: more where light falls, in patches of patches."""
    p = g.w; a = fbm(p * 1.1 + 3, 4); b = fbm(p * 6.5 + 9, 4); return step(.50, .66, .55 * a + .45 * b + .10 * clamp(g.n[:, 1], -1, 1) * k + .05 * (g.ao - .5) + .10 * (k - 1))
def eaten(tone=(.200, .165, .140), plates=True, k=1., pale=(.52, .50, .43)):
    """Steel that has been down here for sixty years: seams, rivets, blisters, runs of rust, and what has settled on it."""
    tone = np.asarray(tone, float)
    def seams(g):
        if not plates: return np.zeros(len(g.q)), np.zeros(len(g.q))
        x, z = g.q[:, 0], g.q[:, 2] + g.seed * 7; h = g.half[:, 0]; L = 3.1; b = np.abs((z / L) % 1 - .5) * L; b = L / 2 - b                                                # b: how far to the nearest butt
        riv = lambda u, v: np.exp(-(((u % .13) - .065) ** 2 + v ** 2) / .00042); d1 = h - np.abs(x); r_ = np.maximum(riv(z, d1 - .060), np.maximum(riv(x, b - .055), riv(x + .06, b - .135))); return np.exp(-(b / .012) ** 2), r_
    def c(g):
        p = g.w; f = fbm(p * 17, 4); a = fbm(p * 2.3 + 5, 4); C = tone * (.55 + .9 * f)[:, None]; C = mix(C, V(.115, .060, .032), step(.45, .72, a) * .7); C = mix(C, V(.34, .185, .085), step(.60, .72, fbm(p * 9 + 2, 4)) * .55)
        run = step(.52, .80, fbm(p * V(5.5, .55, 5.5) + 7, 4)) * step(.6, .2, np.abs(g.n[:, 1])); C = mix(C, V(.30, .165, .085), run * .55); s, r_ = seams(g); C = mix(C, C * .25, s * .8); C = mix(C, C * 1.5, r_ * .5)
        w = crust(g, k); C = mix(C, np.asarray(pale) * (.42 + .75 * fbm(p * 24, 3))[:, None], w * .85); C = mix(C, V(.62, .60, .55), step(.68, .73, fbm(p * 13 + 31, 3)) * .6); silt = step(.45, .85, g.n[:, 1]) * (.45 + .55 * step(.40, .62, fbm(p * 1.7, 4))); C = mix(C, V(.44, .42, .36) * (.75 + .4 * f)[:, None], silt * .85)
        C = C * (.30 + .70 * clamp(1.15 * g.ao, 0, 1) ** .8)[:, None] * (.55 + .45 * g.cav)[:, None]; return C, np.full(len(p), .9), np.zeros(len(p))
    def h(g): p = g.w; s, r_ = seams(g); w = crust(g, k); return .010 * r_ * (1 - .7 * w) - .010 * s + .030 * w * fbm(p * 11, 3) + .012 * fbm(p * 24, 3) + .030 * fbm(p * 3.2 + 4, 3)
    return c, h
def deckwood():
    W_ = wood((.30, .26, .205), (.12, .10, .08), grey=.8, crack=.9)
    def c(g): x = (g.w[:, 0] / .145) % 1; gap = step(.10, .02, np.minimum(x, 1 - x)); C, r, z = W_[0](g); C = mix(C, V(.05, .045, .04), gap * .9); C = mix(C, V(.40, .38, .33) * (.7 + .5 * fbm(g.w * 7, 4))[:, None], step(.42, .66, fbm(g.w * 1.3 + 4, 4)) * .85); C = mix(C, V(.03, .03, .03), step(.655, .67, fbm(g.w * .9 + 11, 4)) * .9); return C * (.30 + .70 * g.ao ** .8)[:, None], r, z
    return c, lambda g: .02 * fbm(g.w * 6, 3) - .02 * step(.10, .02, np.minimum((g.w[:, 0] / .145) % 1, 1 - (g.w[:, 0] / .145) % 1))

def wreck(part=''):
    k = Kit(); r = np.random.RandomState(3); zs = np.r_[np.linspace(0, -12, 15), np.linspace(-13.4, -45, 22), np.linspace(-46.6, -64, 12)]; J = 9; cuts = [0, 7, 14, 20, 28, 36, 48]; torn = lambda z, j: -31.5 < z < -26 and 2 <= j <= 4
    # ---- plating: every strake laps over the one below, and is an axis of its own for its rivets
    for s in (1, -1):
        for j in range(J):
            a0, a1 = j / J, (j + 1) / J
            for i0, i1 in zip(cuts, cuts[1:]):
                Z = zs[i0:i1 + 1]; k._den = dens(Z[0]); Z = [z for z in Z]
                if s > 0 and torn(np.mean(Z), j): continue
                e = [(a0, .035), (a0 + (a1 - a0) * .5, .018), (a1, 0.)]; dent = lambda z, a: .10 * (noise(V(z * .32, a * 2.5, s * 3 + 5)[None])[0] - .5) + (.05 * np.sin(z * 2.9) ** 4 if a > .3 else 0)
                P = np.array([[skin(z, a, o + dent(z, a)) * V(s, 1, 1) for a, o in e] for z in Z]); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P[len(Z) // 2], axis=0), axis=1))]; p = k.grid(P, 'plate', 25, flip=s < 0); q = np.zeros_like(p['v']); q[:, 0] = np.tile(L - L[-1] / 2, len(Z)); q[:, 2] = np.repeat(Z, 3); p['q'] = q; p['half'] = V(L[-1] / 2, .01, abs(Z[-1] - Z[0]) / 2); p['bent'] = True
                if j: k.grid([[skin(z, a0, o) * V(s, 1, 1) for o in (-.02, .035 + dent(z, a0))] for z in Z], 'bare', 25, flip=s < 0)
            if j in (4, 6): k._den = .7; [sweep(k, [(skin(z, a0, .04) * V(s, 1, 1), V(s, 0, 0), V(0, 1, 0)) for z in zs[a:b + 1]], [(0, -.05), (.07, -.045), (.09, 0), (.07, .045), (0, .05)], 'bare', 40) for a, b in zip(cuts, cuts[1:])]
        for i0, i1 in zip(cuts, cuts[1:]):                                                                               # the inside of the bulwark, the rail on it, stays
            Z = zs[i0:i1 + 1]; k._den = dens(Z[0]) * .8; k.grid([[skin(z, 1, -.06) * V(s, 1, 1), skin(z, 1, -.06) * V(s, 1, 1) - V(0, 1.05, 0)] for z in Z], 'bare', 30, flip=s < 0); sweep(k, [(skin(z, 1, -.03) * V(s, 1, 1), V(s, 0, 0), V(0, 1, 0)) for z in Z], [(-.13, -.02), (-.13, .05), (-.10, .08), (.10, .08), (.14, .05), (.14, -.02)], 'bare', 40)
        for z in np.arange(-1.2, -44, -1.6): k._den = dens(z) * .7; p = skin(z, 1, -.07) * V(s, 1, 1); k.prism([(0, 0), (-.05, 0), (-.42, -1.02), (0, -1.02)], .03, 'bare', .004); q = k.parts[-1]; q['v'] = q['v'] * V(s, 1, 1) + p; q['t'] = q['t'] if s > 0 else q['t'][:, ::-1]
    k._den = 1.
    # ---- the flat of the stern, plated across, with her name on it
    ta = np.linspace(0, 1, 8); 
    for a0, a1 in zip(ta, ta[1:]):
        E = [(skin(0, a, 0), l) for a, l in ((a0, .035), ((a0 + a1) / 2, .018), (a1, 0))]; P = [[V(x * e[0], e[1], e[2] + l) for e, l in E] for x in np.linspace(-1, 1, 7)]; p = k.grid(P, 'plate', 25); q = np.zeros_like(p['v']); q[:, 2] = p['v'][:, 0]; h = (E[-1][0] - E[0][0])[1]; q[:, 0] = p['v'][:, 1] - p['v'][:, 1].mean(); p['q'] = q; p['half'] = V(h / 2, .01, 3); p['bent'] = True; k.grid([[V(x * E[0][0][0], E[0][0][1], E[0][0][2] + l) for l in (-.05, .035)] for x in (-1, 1)], 'bare', 25)
    e0, e1 = skin(0, .80), skin(0, .97); f = unit(e1 - e0); n = V(0, -f[2], f[1]); c_ = (e0 + e1) / 2
    M = np.eye(4); M[:3, 0], M[:3, 1], M[:3, 2], M[:3, 3] = V(1, 0, 0), V(0, *unit(f[1:])), np.cross(V(1, 0, 0), V(0, *unit(f[1:]))), V(0, c_[1], c_[2] + .05)
    with k.at(M), k.fine(1.3): k.box((0, 0, 0), (3.1, .84, .02), 'name', .002, 1)
    # ---- the deck, a metre below the rail, and what stands on it
    dk = lambda z: sheer(z) - 1.0
    def ab(z): fine = step(0, 16, -z) * (1 - np.clip((-z - 48) / 16, 0, 1) ** 1.3); keel = 3.3 * (1 - step(0, 9, -z)); return float(((dk(z) - keel) / (sheer(z) - keel)) ** (1 / (1.05 + .5 * fine)))
    for i in range(len(zs) - 1): k._den = dens(zs[i]) * .75; Q = [skin(z, ab(z), -.05) for z in zs[i:i + 2]]; k.grid([[V(-q[0], dk(z), q[2]), V(q[0], dk(z), q[2])] for q, z in zip(Q, zs[i:i + 2])], 'deck', 20, flip=True)
    def bollards(x, z):
        k._den = dens(z)
        for d in (-.32, .32): k.lathe([(.0, .62), (.13, .62), (.17, .58), (.17, .53), (.125, .48), (.12, .06), (.16, .0)], 'bare', 14, 45); k.parts[-1]['v'] += V(x, dk(z), z + d)
        k.box((x, dk(z) + .03, z), (.46, .07, 1.15), 'bare', .02, 2)
    [bollards(s * 2.35, -1.7) for s in (1, -1)]; [bollards(s * 3.9, z) for s in (1, -1) for z in (-21, -44)]
    k._den = 1; y = dk(-3.3); k.box((0, y + .30, -3.3), (1.9, .10, 1.3), 'bare', .02); [k.box((s * .85, y + .55, -3.3), (.10, 1.0, 1.1), 'bare', .03) for s in (1, -1)]                               # the winch aft
    k.rod((-1.35, y + .72, -3.3), (1.35, y + .72, -3.3), .07, 'bare', 10); k.lathe([(.0, .20), (.24, .20), (.26, .17), (.15, .10), (.13, 0), (.15, -.10), (.26, -.17), (.24, -.20), (.0, -.20)], 'bare', 16, 45); k.parts[-1]['v'] = k.parts[-1]['v'] @ R('z', R90)[:3, :3].T + V(1.25, y + .72, -3.3)
    k.parts.append({**k.parts[-1], 'v': k.parts[-1]['v'] - V(2.5, 0, 0), 'seed': .4}); k.lathe([(.0, .62), (.42, .62), (.42, .56), (.21, .54), (.22, .0), (.21, -.54), (.42, -.56), (.42, -.62), (.0, -.62)], 'bare', 18, 40); k.parts[-1]['v'] = k.parts[-1]['v'] @ R('z', R90)[:3, :3].T + V(0, y + .72, -3.3)
    k.rod((0, dk(-.5) + .1, .9), (.55, dk(-.5) + 3.1, 1.7), .045, 'bare', 8)                                              # what is left of the flagstaff
    for s in (1, -1):                                                                                                     # rails round the stern: bent, and some of them gone
        P = [skin(z, 1, -.03) * V(s, 1, 1) + V(0, .08, 0) for z in np.linspace(.0, -14, 15)]; k._den = .8
        for i, p in enumerate(P):
            if (i * 5 + s) % 6 == 0: continue
            t = p + V(s * (.10 * np.sin(i * 1.9 + s) + (.5 if i in (4, 5) and s > 0 else 0)), 1.02 - (.25 if i in (4, 5) and s > 0 else 0), 0); k.rod(p, t, .030, 'bare', 6, .004); P[i] = (p, t)
        for i in range(14):
            if isinstance(P[i], tuple) and isinstance(P[i + 1], tuple):
                for q in (.5, .98): a, b = (P[j][0] + (P[j][1] - P[j][0]) * q for j in (i, i + 1)); k.tube([a, (a + b) / 2 + V(0, -.03, 0), b], .022, 'bare', 6, False)
    # ---- the house aft: two decks and the bridge, windows, doors, boats' davits, funnel, vents
    def house(c, s_, den, eave=.0):
        k._den = den; c, h = np.asarray(c, float), np.asarray(s_, float) / 2
        for ax, sg in ((0, 1), (0, -1), (2, 1), (2, -1)):
            L = h[2 - ax]; n_ = max(2, int(L * 2 / 1.8)); g = [[V(*(c + (V(sg * h[0], y, sg * -u) if ax == 0 else V(sg * u, y, sg * h[2])))) for y in (-h[1], 0, h[1])] for u in np.linspace(-L, L, n_ + 1)]; p = k.grid(g, 'house', 25); q = np.zeros_like(p['v']); q[:, 0] = p['v'][:, 1] - c[1]; q[:, 2] = p['v'][:, 2 - ax]; p['q'] = q; p['half'] = V(h[1], .01, L); p['bent'] = True
        k.box(c + V(0, h[1] + .04, 0), (2 * h[0] + eave, .10, 2 * h[2] + eave), 'bare', .02)
    house((0, 9.0, -10.5), (8.6, 3.0, 9.0), .75, .30); house((0, 11.6, -11.5), (7.2, 2.4, 6.0), .60, .5); house((0, 13.9, -12.4), (6.4, 2.3, 3.8), .5, 1.0)
    turned = lambda at_, n: look(at_, n) @ R('x', R90)
    def porthole(at_, n, r_, den):
        k._den = den
        with k.at(turned(at_, n)): k.lathe([(.0, .012), (r_ * .84, .010)], 'hole', 14, 60); k.lathe([(r_ * .80, .0), (r_ * .80, .05), (r_ * .98, .065), (r_ * 1.18, .05), (r_ * 1.24, .0)], 'bare', 16, 45)
    for z in np.linspace(-7.5, -13.5, 5): [porthole((s * 4.30, 9.45, z), (s, 0, 0), .26, .7) for s in (1, -1)]
    for z in (-9.5, -11.5, -13.5): [porthole((s * 3.60, 11.8, z), (s, 0, 0), .24, .6) for s in (1, -1)]
    for z in (-6.5, -8.4): [porthole(skin(z, .84, .05) * V(s, 1, 1), (s, 0, 0), .20, .8) for s in (1, -1)]
    def frame(c, w, h, n, den):
        k._den = den
        with k.at(look(c, n)): k.box((0, 0, .004), (w, h, .02), 'hole', 0); [k.box((x, 0, .03), (.07, h + .12, .08), 'bare', .01, 1) for x in (-w / 2, w / 2)]; [k.box((0, y_, .03), (w, .07, .08), 'bare', .01, 0) for y_ in (-h / 2, h / 2)]
    [frame((x, 14.1, -14.31), .82, .95, (0, 0, -1), .4) for x in np.linspace(-2.6, 2.6, 6)]; [frame((s * 3.21, 14.1, z), .95, .95, (s, 0, 0), .45) for s in (1, -1) for z in (-11.2, -13.4)]; [frame((x, 14.1, -10.49), .8, .8, (0, 0, 1), .5) for x in (-1.9, 1.9)]
    for x in (-2.4, 2.4): frame((x, 9.4, -5.99), .7, .7, (0, 0, 1), 1)
    k._den = 1; frame((0, 8.75, -5.99), .86, 1.9, (0, 0, 1), 1)                                                           # the door stands open into the dark
    with k.at(T(.45, 8.75, -5.95) @ R('y', -2.0)): k.box((-.43, 0, .0), (.84, 1.86, .05), 'house', .02, 1); [k.rod((-.80, y_, .02), (-.80, y_ + .16, .06), .02, 'bare', 6) for y_ in (-.6, 0, .6)]
    for s in (1, -1):                                                                                                     # davits, with nothing hanging in them any more
        for z in (-9.4, -12.6): k._den = .7; b = V(s * 3.95, 10.5, z); lean = .35 if z < -10 and s > 0 else 0; k.tube(curve([b, b + V(0, 1.2, 0), b + V(s * .10, 2.0, lean), b + V(s * .55, 2.55, lean * 2), b + V(s * 1.15, 2.60, lean * 3)], 4), .07, 'bare', 8); k.lathe([(.0, .12), (.10, .10), (.12, .0), (.10, -.10), (.0, -.12)], 'bare', 10, 50); k.parts[-1]['v'] += b + V(s * 1.15, 2.45, lean * 3); L = r.uniform(1.2, 3.2); k.tube(curve([b + V(s * 1.15, 2.35, lean * 3), b + V(s * 1.18, 2.35 - L * .5, lean * 3 + .1), b + V(s * 1.10, 2.35 - L, lean * 3 - .1)], 4), .022, 'bare', 5)
    k._den = .6; k.loft([[V(x * np.cos(a), y_, zc + x * np.sin(a) * 1.15) for a in np.arange(18) / 18 * 6.2832] for y_, x, zc in ((12.7, 1.05, -7.6), (13.3, 1.04, -7.5), (15.5, 1.0, -7.15), (17.4, .96, -6.85), (17.45, 1.02, -6.84), (17.62, 1.02, -6.80), (17.62, .86, -6.80))], 'house', (False, False), 35); k.loft([[V(x * np.cos(a), y_, -6.8 + x * np.sin(a) * 1.15) for a in np.arange(18) / 18 * 6.2832] for y_, x in ((17.60, .87), (17.0, .85))], 'hole', (False, True), 40, True)
    for y_ in (14.4, 16.2): k.loft([[V(x * np.cos(a), y_ + d, -7.33 + .17 * (y_ - 14.4) + x * np.sin(a) * 1.15) for a in np.arange(18) / 18 * 6.2832] for d, x in ((-.05, 1.0), (-.05, 1.06), (.05, 1.06), (.05, 1.0))], 'bare', (False, False), 40)
    for x, z, h in ((-2.9, -6.9, 1.5), (2.9, -6.7, 1.3), (-3.3, -16.3, 1.6), (3.3, -16.5, 1.5)):                          # cowl vents, looking the wrong way
        k._den = dens(z); y = 10.5 if z > -15 else dk(z); a = r.uniform(0, 6.28); d = V(np.cos(a), 0, np.sin(a)); k.tube(curve([V(x, y, z), V(x, y + h, z), V(x, y + h + .32, z) + d * .10, V(x, y + h + .45, z) + d * .42], 4), [.20] * 7 + [.21, .23, .27, .32, .38, .42], 'bare', 12, False); k.rod(V(x, y + h + .43, z) + d * .36, V(x, y + h + .45, z) + d * .425, .40, 'hole', 12)
    # ladder up the front of the house
    k._den = .8; [k.rod((x, 7.4, -5.90), (x, 12.6, -5.86), .025, 'bare', 6) for x in (3.2, 3.62)]; [k.rod((3.2, y_, -5.88), (3.62, y_, -5.88), .016, 'bare', 5) for y_ in np.arange(7.7, 12.4, .33)]
    # ---- hatches: coamings with stays, and the boards mostly gone
    for z in (-24, -38):
        k._den = dens(z) * 1.2; y = dk(z)
        for s in (1, -1): k.box((s * 2.75, y + .55, z), (.14, 1.15, 9.5), 'bare', .03, 2); k.box((0, y + .55, z + s * 4.70), (5.6, 1.15, .14), 'bare', .03, 0); k.box((s * 2.80, y + 1.10, z), (.30, .10, 9.6), 'bare', .02, 2); [k.box((s * 2.9, y + .5, z + q), (.22, 1.0, .05), 'bare', .01, 1) for q in np.linspace(-4, 4, 6)]
        k.box((0, y + .25, z), (5.4, .06, 9.3), 'hole', 0)
        for i in range(9):
            if (i * 7 + int(-z)) % 5 > 1: k.box((r.uniform(-.2, .2), y + 1.12 - (0 if i % 4 else .35), z - 4.2 + i * 1.02), (5.5, .08, .95), 'deck', .02, 0, R('z', 0 if i % 4 else .14) @ R('y', r.uniform(-.06, .06)))
    # ---- masts, a boom fallen across the deck, the bow
    k._den = .30; k.tube([V(0, 6.6, -31), V(.7, 13, -31.25), V(1.6, 22, -31.6)], [.30, .24, .14], 'bare', 10); k.tube([V(.6, 12, -31.2), V(2.7, 10.6, -26.6), V(4.8, 9.3, -22)], [.14, .16, .09], 'bare', 8); k.tube([V(.5, 11.5, -31.2), V(-6.2, 3.5, -38.5)], [.14, .10], 'bare', 8); k.tube([V(0, 8.2, -53), V(-.9, 19, -52.6)], [.22, .10], 'bare', 8); k.rod((-.9, 18.3, -31.5), (3.6, 17.9, -31.5), .07, 'bare', 6)
    for a, b in ((V(1.5, 21.5, -31.6), V(3.9, 8.4, -24.5)), (V(1.5, 21.5, -31.6), V(-3.9, 8.4, -25)), (V(1.5, 21.6, -31.6), V(-.8, 18.6, -52.6))): k.tube([a, a + (b - a) * .5 + V(0, -1.0, 0), b], .035, 'bare', 5, False)
    k.box((0, dk(-55) + .5, -55), (2.4, .9, 1.4), 'bare', .08); k.rod((-1.6, dk(-55) + .9, -55), (1.6, dk(-55) + .9, -55), .22, 'bare', 10)
    # ---- the hole in her side: plates curled back, and frames behind them
    for z in np.arange(-22, -34, -1.1): k._den = .25; P = [skin(z, a, -.25) for a in np.linspace(.12, .66, 7)]; k.tube(P, .09, 'bare', 5)
    k.grid([[skin(z, a, -1.4) for a in np.linspace(.15, .62, 4)] for z in np.linspace(-20, -36, 6)], 'hole', 60)
    # ---- the stern frame, the rudder and its hangings, the shaft
    k._den = 1.; ell = lambda y_, w, z0, z1, n_=14: [V(w * np.sin(t) * (1 if abs(np.cos(t)) < .98 else 1), y_, (z0 + z1) / 2 + (z1 - z0) / 2 * np.cos(t)) for t in np.arange(n_) / n_ * 6.2832]
    k.loft([ell(y_, .17, .20, z1) for y_, z1 in ((.05, 2.2), (.12, 2.35), (1.2, 2.5), (2.6, 2.5), (3.9, 2.30), (4.55, 1.95), (4.65, 1.8))], 'plate2', (True, True), 45); [k.loft([ell(y_ + d, w, .10, 2.42) for d, w in ((-.05, .17), (-.04, .235), (.04, .235), (.05, .17))], 'bare', (False, False), 40) for y_ in (.45, 1.35, 2.25, 3.15, 4.0)]
    k.rod((0, 4.5, .55), (0, 7.1, .55), .26, 'bare', 14); k.lathe([(.0, 6.55), (.40, 6.55), (.42, 6.45), (.42, 6.25), (.30, 6.15)], 'bare', 16, 40); k.parts[-1]['v'] += V(0, 0, .55); [(k.rod((0, y_, .02), (0, y_ + .34, .02), .13, 'bare', 10), k.box((0, y_ + .17, .14), (.34, .20, .30), 'bare', .03)) for y_ in (.9, 2.9, 4.1)]
    k.tube([V(0, .16, -4.6), V(0, .14, -2.0), V(0, .10, .4), V(0, .12, 1.0)], .17, 'bare', 8, True, 70, (0, 1, 0), 1.0); k.tube([V(0, 3.6, -.05), V(0, 4.8, .02), V(0, 6.0, .25)], .22, 'bare', 8)
    k.lathe([(.0, .10), (.36, .08), (.42, -.10), (.44, -1.0), (.40, -2.6), (.52, -4.0), (.90, -5.2), (1.2, -6.0)][:7], 'bare', 18, 40); k.parts[-1]['v'] = k.parts[-1]['v'] @ R('x', R90)[:3, :3].T + V(0, 1.95, -.55)
    for s in (1, -1):                                                                                                     # skeg: from the shaft up to the hull; zincs; draught marks
        k.grid([[V(s * w, y_, z) for y_, w in ((.10, .10), (1.0, .16), (2.0, .30), (3.0, .22 + .05 * abs(z)), (4.2 - .0 * z, .30 + .16 * abs(z)))] for z in np.linspace(-.9, -9, 9)], 'plate2', 30, flip=s < 0); [k.box((s * (.30 + .03 * q), 1.35 + .9 * q, -1.9 - .5 * q), (.10, .16, .46), 'zinc', .03, 2) for q in (0, 1, 2)]
        with k.at(look(skin(-2.6, .42, .055) * V(s, 1, 1), unit(V(s, -.45, .25)))), k.fine(1.2): k.box((0, 0, 0), (.34, 1.5, .012), 'marks', .001, 1)
    def marks(im, d):
        W, H = im.size; d.rectangle((0, 0, W, H), fill=(88, 78, 68))
        for i, t in enumerate(('16', '15', '14', '13', '12')): d.text((W / 2, H * (.1 + .2 * i)), t, fill=(196, 192, 180), font=letters(int(H * .13), True, 'Sans'), anchor='mm')
    def name(im, d): W, H = im.size; d.rectangle((0, 0, W, H), fill=(84, 74, 64)); d.text((W / 2, H * .34), 'ST BRENDAN', fill=(205, 200, 186), font=letters(int(H * .46), True, 'Sans'), anchor='mm'); d.text((W / 2, H * .80), 'GALWAY', fill=(190, 186, 172), font=letters(int(H * .24), True, 'Sans'), anchor='mm')
    def grown(img, k_):
        m = image(img, .9, .9); base = eaten((.23, .19, .165), False)
        def c(g): A, ro, z = m[0](g); B, *_ = base[0](g); return mix(A * (.35 + .65 * g.ao)[:, None], B, clamp(crust(g, k_) + .25 + .5 * step(.5, .62, fbm(g.w * 9 + 3, 4)), 0, .93)), ro, z
        return c, base[1]
    P2 = eaten((.21, .175, .15), False, 1.1)
    M_ = dict(plate=eaten(), plate2=P2, bare=eaten((.185, .150, .125), False, 1.25), house=eaten((.330, .310, .275), True, .9), deck=deckwood(), hole=(lambda g: (np.full((len(g.q), 3), .004), np.full(len(g.q), .9), np.zeros(len(g.q))), None), zinc=eaten((.42, .42, .40), False, .6), name=grown((1240, 336, name), .7), marks=grown((136, 600, marks), .6)); near = [p['v'][:, 2].mean() > -6.6 for p in k.parts]                                                    # the stern, which comes within arm's reach, has a picture of its own
    A, B = Kit(), Kit(); A.parts, B.parts = [p for p, q in zip(k.parts, near) if q], [p for p, q in zip(k.parts, near) if not q]; ta, tb = tris_of(A), tris_of(B)
    if part != 'fore': A.bake('wreck', 2048, M_, 32, .05, 2.6, eyes=EYES, away=.35, walls=tb)
    if part != 'stern': B.bake('wreck_fore', 1024, M_, 32, .10, 3.5, eyes=EYES, away=.35, walls=ta)

def screw():
    """Four blades on a boss. It turns about z."""
    k = Kit()
    for b in range(4):
        F, B = [], []
        for i in range(12):
            s = i / 11; r_ = .36 + 1.66 * s; w = .34 + .80 * np.sin(np.pi * min(s * .90 + .10, 1)) ** .8 * (1 if s < .9 else (1 - ((s - .9) / .1) ** 2 * .75)); tw = 1.05 - .62 * s; a, c = [], []
            for j in range(9):
                x = j / 8 - .5; u = x * w; an = b * R90 + .5 + (u * np.cos(tw) + .20 * s ** 2) / r_; z = u * np.sin(tw) - .06 * s; th = (.085 * (1 - s) + .014) * max(1 - (2 * abs(x)) ** 2.4, 0) ** .6; a.append(V(np.cos(an) * r_, np.sin(an) * r_, z + th)); c.append(V(np.cos(an) * r_, np.sin(an) * r_, z - th * .35))
            F.append(a); B.append(c)
        k.grid(F, 'bronze', 50, flip=False, grain=0); k.grid(B, 'bronze', 50, flip=True, grain=0)
    with k.at(R('x', R90)): k.lathe([(.0, .62), (.10, .60), (.20, .50), (.27, .32), (.31, .22), (.42, .20), (.44, .0), (.42, -.26), (.0, -.28)], 'bronze', 20, 45)
    [k.bolt((.36 * np.cos(a), .36 * np.sin(a), .20), (0, 0, 1), .035, 'bronze', 'hex') for a in np.arange(8) / 8 * 6.28]
    def c(g): p = g.w; f = fbm(p * 13, 4); C = V(.33, .30, .20) * (.6 + .7 * f)[:, None]; C = mix(C, V(.17, .33, .29), step(.44, .62, fbm(p * 5 + 3, 4)) * .8); C = mix(C, V(.62, .60, .54) * (.6 + .6 * fbm(p * 40, 3))[:, None], step(.52, .64, .6 * fbm(p * 3.1 + 8, 4) + .4 * fbm(p * 17, 3)) * .85); C = mix(C, C * 1.6, step(.4, .9, g.edge) * .6); return C * (.30 + .70 * g.ao)[:, None], np.full(len(p), .8), np.zeros(len(p))
    k.bake('screw', 512, dict(bronze=(c, lambda g: .012 * step(.52, .64, .6 * fbm(g.w * 3.1 + 8, 4) + .4 * fbm(g.w * 17, 3)) + .010 * fbm(g.w * 24, 3))), 40, .04, .7)

# ---------------------------------------------------------------- what grows: one of each, standing on y = 0 and growing upwards, 4 m apart
AT = {}
def kinds():
    """Painted together into art/reef_a.png. What moves with the water, and how much, is worked out in grow()."""
    k = Kit(); r = np.random.RandomState(12); n_ = [0]
    from contextlib import contextmanager
    @contextmanager
    def one(name, den=1.):
        AT[name] = n_[0] * 4.; k._den = den
        with k.node(name), k.at(T(AT[name], 0, 0)): yield
        n_[0] += 1; k.pivot[name] = V(AT[name], 0, 0); k._den = 1.
    def ribbon(path, wide, mat, side=None, ruffle=0., stay=True, n=3):
        path = np.asarray(path, float); L = len(path); P = []; ph = r.uniform(0, 6)
        for i in range(L):
            f = path[min(i + 1, L - 1)] - path[max(i - 1, 0)]; f /= np.linalg.norm(f); s_ = np.cross(f, V(0, 0, 1) if side is None else side); s_ /= max(np.linalg.norm(s_), 1e-6); m = np.cross(s_, f); w = wide(i / (L - 1)) if callable(wide) else wide; P.append([path[i] + s_ * w * q + m * ruffle * w * np.sin(i * 1.7 + ph + (2.2 if q > 0 else 0)) * abs(q) * 2 for q in np.linspace(-.5, .5, n)])
        p = k.grid(P, mat, 70); p['stay'] = stay; return p
    with one('anemone', 1.3):                                                                                             # plumose anemone: a smooth trunk, and a crown like a cauliflower made of feathers
        k.lathe([(.062, .300), (.070, .285), (.060, .262), (.047, .230), (.046, .16), (.052, .08), (.070, .025), (.092, .004), (.10, -.01)], 'trunk', 14, 70, lambda p: p + V(.03, 0, 0) * (p[:, 1:2] / .3) ** 2 + .006 * (fbm(p * 30, 2) - .5)[:, None])
        for j, (R_, y, n) in enumerate(((.125, .305, 7), (.085, .345, 5), (.03, .365, 2))):
            for i in range(n):
                a = i / n * 6.2832 + j * .5; c = V(.03 + R_ * np.cos(a), y + r.uniform(-.012, .012), R_ * np.sin(a)); q = .062 * r.uniform(.85, 1.15); k.lathe([(.0, .55 * q), (.80 * q, .30 * q), (.85 * q, -.32 * q), (.0, -.7 * q)], 'feather', 7, 80, lambda p: p * (.86 + .5 * fbm(p * 70 + a, 2))[:, None]); k.parts[-1]['v'] += c
                for b in range(17): y_ = 1 - (b + .5) / 17 * 1.35; g_ = b * 2.4 + a; w = np.sqrt(max(1 - y_ * y_, 0)); d = unit(V(w * np.cos(g_), y_ * .8, w * np.sin(g_)) + .5 * unit(c - V(.03, .28, 0))); e_ = unit(np.cross(d, V(.2, 1, .1))); L = r.uniform(.95, 1.5); k.add([c + d * q * .5 - e_ * q * .13, c + d * q * .5 + e_ * q * .13, c + d * q * L + V(0, .25 * q, 0)], [(0, 1, 2)], 'feather', 80); k.parts[-1]['stay'] = True
    with one('bun'):                                                                                                      # the same, shut
        k.lathe([(.0, .118), (.022, .120), (.036, .108), (.030, .095), (.066, .085), (.082, .055), (.088, .02), (.10, -.012)], 'trunk', 12, 75, lambda p: p * (1 + .12 * (fbm(p * 22, 2) - .5))[:, None])
    with one('fingers'):                                                                                                  # dead man's fingers
        for i in range(7):
            a = i * 2.4; h = r.uniform(.13, .26); d = V(np.cos(a), 0, np.sin(a)) * (.03 + .012 * i); k.tube(curve([d * .4 - V(0, .02, 0), d * .9 + V(0, h * .45, 0), d * 1.6 + V(0, h, 0), d * 1.65 + V(0, h * 1.12, 0)], 2), [.034, .033, .031, .032, .030, .024, .006], 'soft', 7, True, 80); k.parts[-1]['v'] += .010 * (fbm(k.parts[-1]['v'] * 34, 2) - .5)[:, None]
    def branch(p, d, L, w, deep, mat, flat, spread, twist=0.):
        q = p + d * L * .5 + (V(r.uniform(-1, 1), r.uniform(-.3, .6), 0 if flat else r.uniform(-1, 1)) * L * .10); e = p + d * L; k.tube([p, q, e], [w, w * .86, w * (.72 if deep else .30)], mat, 5 if w > .006 else 4, deep == 0, 80)
        if deep:
            for s_ in ((-1, 1) if flat else np.arange(3) * 2.09 + twist):
                if flat: a = s_ * spread * r.uniform(.6, 1.2); f = V(d[0] * np.cos(a) - d[1] * np.sin(a), d[0] * np.sin(a) + d[1] * np.cos(a), r.uniform(-.12, .12))
                else: x = unit(np.cross(d, V(.3, .2, 1))); y = np.cross(d, x); f = d * np.cos(spread) + (x * np.cos(s_) + y * np.sin(s_)) * np.sin(spread)
                branch(e, unit(f), L * r.uniform(.66, .92), w * .70, deep - 1, mat, flat, spread, twist + 1)
    with one('fan', .8): branch(V(0, -.02, 0), V(0, 1, 0), .17, .014, 4, 'fan', True, .42)
    def leaf(p, d, L, w, deep):
        e = p + d * L; q = V(-d[1], d[0], 0); k.add([p - q * w, p + q * w, e + q * w * .72, e - q * w * .72], [(0, 1, 2), (0, 2, 3)], 'fan', 80); k.parts[-1]['stay'] = True
        if deep: [leaf(e, unit(V(d[0] * np.cos(a) - d[1] * np.sin(a), d[0] * np.sin(a) + d[1] * np.cos(a), r.uniform(-.1, .1))), L * r.uniform(.66, .92), w * .72, deep - 1) for a in (-.42 * r.uniform(.6, 1.2), .42 * r.uniform(.6, 1.2))]
    with one('fanfar', .8): leaf(V(0, -.02, 0), V(0, 1, 0), .17, .016, 5)
    with one('coral'):                                                                                                    # the white kind that needs no light
        for a in (.3, 2.5, 4.6): branch(V(.02 * np.cos(a), -.02, .02 * np.sin(a)), unit(V(.5 * np.cos(a), .9, .5 * np.sin(a))), .11, .020, 2, 'bone', False, .72, a)
    with one('pipes'):                                                                                                    # sponge
        for i, (x, z, h, w) in enumerate(((0, 0, .42, .055), (.11, .03, .30, .046), (-.09, .06, .34, .05), (.02, -.11, .24, .045), (-.07, -.08, .17, .04))):
            c = V(x, 0, z); l = V(x, 0, z) * .5; P = lambda t: c + l * t * t + V(0, h * t, 0); k.tube([P(0) - V(0, .02, 0), P(.25), P(.5), P(.75), P(.95), P(1.)], [w * .75, w * .82, w * .95, w, w * 1.06, w * .92], 'sponge', 9, False, 70); k.parts[-1]['v'] += .016 * (fbm(k.parts[-1]['v'] * 24, 2) - .5)[:, None]; k.tube([P(1.) + V(0, .001, 0), P(.93), P(.7)], [w * .92, w * .70, w * .62], 'pit', 9, True, 70); k.parts[-1]['t'] = k.parts[-1]['t'][:, ::-1]
    with one('mussels'):
        for i in range(13):
            a, d = i * 2.4, .030 * np.sqrt(i); L = r.uniform(.05, .075); m = T(d * np.cos(a), .012 + .02 * np.exp(-d * 9), d * np.sin(a)) @ R('y', r.uniform(0, 6.3)) @ R('z', r.uniform(.4, 1.3)) @ R('x', r.uniform(-.5, .5))
            with k.at(m): k.loft([[V(x, .30 * L * w * h_ * np.sin(b), .42 * L * w * np.cos(b) + .10 * L * (x / L) ** 2) for b in np.arange(6) / 6 * 6.2832] for x, w, h_ in ((-.02 * L, .16, 1), (.25 * L, .74, 1), (.62 * L, 1., 1), (1.0 * L, .34, .5))], 'shell', (True, True), 60, grain=0)
    with one('barnacles', .8):
        for i in range(9): a, d = i * 2.4, .038 * np.sqrt(i); w = r.uniform(.013, .026); k.lathe([(w * .30, w * .45), (w * .42, w * .95), (w * .72, w * .5), (w, -.004)], 'shellwhite', 6, 30); k.parts[-1]['v'] += V(d * np.cos(a), 0, d * np.sin(a))
    with one('icicles', .7):                                                                                              # rust that hangs down from iron and is alive. This one grows downwards
        for i in range(8): a = i * 2.4; d = V(.055 * np.sqrt(i) * np.cos(a), .02, .035 * np.sqrt(i) * np.sin(a)); L = r.uniform(.25, .85) * (1 - .06 * i); w = r.uniform(.016, .032); k.tube([d + V(.012 * np.sin(t * 9 + i), -L * t, .012 * np.cos(t * 7 + i)) for t in np.linspace(0, 1, 7)], [w * (1.25 - t) * (1 + .35 * np.sin(t * 17 + i)) for t in np.linspace(0, .97, 6)] + [.002], 'rusticle', 6, False, 70)
    with one('barrel', .7): k.lathe([(.16, .20), (.215, .44), (.235, .50), (.275, .485), (.285, .42), (.265, .25), (.19, .06), (.15, -.03)], 'barrel', 18, 60, lambda p: p * np.c_[(f_ := 1 + .07 * np.cos(np.arctan2(p[:, 2], p[:, 0]) * 6) + .22 * (fbm(p * 5, 2) - .5)), 1 + .10 * (fbm(p * 9, 2) - .5), f_]); k.lathe([(.17, .24), (.10, .13), (.0, .12)], 'pit', 18, 60); k.parts[-1]['t'] = k.parts[-1]['t'][:, ::-1]
    with one('star'):
        for i in range(5):
            with k.at(R('y', i * 2 * np.pi / 5)): k.loft([[V(x, y, z) for y, z in ((-.004, -w), (h, -w * .55), (h * 1.25, 0), (h, w * .55), (-.004, w))] for x, w, h in ((.0, .030, .026), (.035, .028, .024), (.075, .019, .017), (.115, .011, .010), (.135, .003, .004))], 'star', (False, True), 60, grain=0)
    with one('urchin'):
        k.lathe([(.0, .062), (.03, .058), (.05, .035), (.050, .012), (.035, -.004)], 'spine', 9, 70)
        for i in range(34): y = 1 - (i + .5) / 34 * 1.05; a = i * 2.4; q = np.sqrt(max(1 - y * y, 0)); d = unit(V(q * np.cos(a), y, q * np.sin(a))); c = V(0, .022, 0); k.tube([c + d * .034, c + d * r.uniform(.085, .115)], [.0042, .0008], 'spine', 3, False)
    with one('tuft', .8):                                                                                                 # red weed
        for i in range(11): a = i * 2.4; d = V(np.cos(a), 0, np.sin(a)); h = r.uniform(.16, .36); ribbon(curve([d * .01, d * .05 + V(0, h * .5, 0), d * r.uniform(.10, .22) + V(0, h, 0)], 2), lambda t: .034 * (np.sin(np.pi * min(t * .8 + .12, 1)) ** .7), 'redweed', d, .35)
    with one('kelp', .55):                                                                                                # oarweed: a stalk, and one hand cut into straps
        stalk = curve([V(0, -.05, 0), V(.05, .5, .02), V(.02, 1.1, -.03), V(.06, 1.6, 0)], 2); k.tube(stalk, np.linspace(.026, .016, len(stalk)), 'kelpstalk', 4, False)
        for i in range(9):
            a = (i - 4) * .20 + r.uniform(-.06, .06); L = 2.3 * r.uniform(.65, 1.15) * (1 - .05 * abs(i - 4)); z = .22 * np.sin(i * 2.1); d = V(np.sin(a), np.cos(a), z); b = V(.06, 1.58, 0); ribbon(curve([b, b + d * L * .3 + V(0, 0, z * .3), b + d * L * .64 + V(.12 * np.sin(i * 1.9), 0, .16 * np.sin(i * 1.3) + z * .5), b + d * L + V(.10 * np.sin(i * 2.7), -.30, .34 * np.sin(i * 1.7) + z)], 3), lambda t: .030 + .125 * np.sin(np.pi * min(t * .75 + .08, 1)) * (1 - max(t - .8, 0) * 3.9), 'kelpblade', V(0, 0, 1), .22, True, 2)
    with one('stone', .35):                                                                                               # a boulder, furred over
        U, W_ = np.linspace(.02, np.pi * .72, 9), np.linspace(0, 2 * np.pi, 15); k.grid([[V(np.sin(u) * np.cos(w), np.cos(u) * .75 + .25, np.sin(u) * np.sin(w)) for w in W_] for u in U], 'rock', 60); q = k.parts[-1]; q['v'] = (q['v'] - V(AT['stone'], 0, 0)) * (1 + .75 * (fbm((q['v'] - V(AT['stone'], 0, 0)) * 1.1 + 4, 3) - .5) + .30 * (fbm((q['v'] - V(AT['stone'], 0, 0)) * 4, 2) - .5))[:, None] * .5 + V(AT['stone'], 0, 0); q['t'] = q['t'][:, ::-1]
    # ---- what they are painted with: seen by daylight, because the water takes the red out afterwards
    def living(a, b, f=30., k_=.6, line=0.):
        a, b = np.asarray(a, float), np.asarray(b, float)
        def c(g): p = g.q; v = fbm(p * f, 4); C = mix(np.tile(a, (len(p), 1)), b, clamp((v - .5) * 2.4 + .5, 0, 1)); C = C * (1 - k_ + k_ * g.cav * (.4 + .6 * g.ao))[:, None]; C = C * (1 - line * (.5 + .5 * np.sin(np.arctan2(p[:, 0], p[:, 1]) * 13)))[:, None]; return C, np.full(len(p), .8), np.zeros(len(p))
        return c, lambda g: .004 * fbm(g.q * f * 1.5, 3)
    m = dict(trunk=living((.62, .37, .24), (.80, .60, .46), 22, .5, .18), feather=living((.80, .74, .64), (.98, .95, .88), 60, .75), soft=living((.78, .66, .52), (.96, .88, .76), 60, .6), fan=living((.52, .16, .20), (.80, .36, .34), 40, .5), bone=living((.78, .75, .70), (.98, .96, .92), 40, .7), sponge=living((.68, .50, .27), (.88, .74, .48), 30, .6), pit=living((.16, .13, .09), (.26, .20, .13), 30, .5), shell=living((.045, .050, .085), (.16, .17, .25), 34, .55), shellwhite=living((.60, .58, .52), (.86, .84, .78), 60, .7), rusticle=living((.30, .125, .045), (.62, .33, .14), 18, .5), barrel=living((.52, .33, .28), (.78, .56, .47), 16, .6), star=living((.72, .22, .08), (.92, .48, .20), 70, .5), spine=living((.16, .08, .17), (.42, .26, .40), 40, .4), redweed=living((.32, .10, .09), (.62, .26, .20), 24, .4), kelpstalk=living((.30, .20, .07), (.46, .33, .14), 20, .4), kelpblade=living((.30, .235, .060), (.66, .54, .21), 5, .25), rock=living((.17, .16, .135), (.46, .43, .35), 6, .6))
    k.bake('reef', 1024, m, 32, .02, .25)

def load(name, own=False):
    """The nodes of a .glb: name -> (places, triangles, normals, uv), in one world, or each round its own origin."""
    b = open(os.path.join(HERE, '..', 'art', name + '.glb'), 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; g = json.loads(b[20:20 + n]); o = 28 + n; out = {}
    def get(i): a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]; c = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]; return np.frombuffer(b, {5126: np.float32, 5125: np.uint32, 5123: np.uint16}[a['componentType']], a['count'] * c, o + v['byteOffset']).reshape(-1, c)
    for q in g['nodes']: p = g['meshes'][q['mesh']]['primitives'][0]; a = p['attributes']; out[q['name']] = (get(a['POSITION']).astype(float) + (0 if own else V(*q.get('translation', (0, 0, 0)))), get(p['indices']).reshape(-1, 3).astype(int), get(a['NORMAL']).astype(float), get(a['TEXCOORD_0']).astype(float))
    return out

def coarse(m, cell):
    """The same with fewer corners, for what you never come near: corners that share a cell become one, but stay on their own piece of the picture."""
    v, t, n, uv = m; up = np.arange(len(v))
    def root(i):
        while up[i] != i: up[i] = up[up[i]]; i = up[i]
        return i
    for a, b, c in t: x = root(a); up[root(b)] = x; up[root(c)] = x
    chart = np.array([root(i) for i in range(len(v))]); g = np.floor(v / cell + .37).astype(int); at_ = np.unique(g, axis=0, return_inverse=True)[1].ravel(); w = np.bincount(at_).astype(float); P = np.stack([np.bincount(at_, v[:, i]) / w for i in range(3)], 1); _, first, ix = np.unique(np.c_[at_, chart], axis=0, return_index=True, return_inverse=True); ix = ix.ravel(); T_ = ix[t]; c = at_[first]
    N = np.stack([np.bincount(ix, n[:, i]) for i in range(3)], 1); N /= np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None]; U = np.stack([np.bincount(ix, uv[:, i]) / np.bincount(ix) for i in range(2)], 1); C = c[T_]; ok = (C[:, 0] != C[:, 1]) & (C[:, 1] != C[:, 2]) & (C[:, 0] != C[:, 2]); T_ = T_[ok]; _, u = np.unique(np.sort(C[ok], 1), axis=0, return_index=True); T_ = T_[u]; use, T_ = np.unique(T_, return_inverse=True); return P[c][use], T_.reshape(-1, 3), N[use], U[use]
def grow():
    """Puts them out. Each vertex carries, as its colour: how far the water moves it (1 is 80 cm), at what moment, how dark it is where it sits, and how pale it is. Everything is in the world of the game."""
    from embreex import rtcore_scene; from embreex.mesh_construction import TriangleMesh
    K = load('reef', True); far_ = {q: coarse(m, dict(anemone=.052, bun=.045, fingers=.042, fan=.045, coral=.035, pipes=.060, mussels=.03, barnacles=.022, icicles=.05, barrel=.11, star=.035, urchin=.03, tuft=.06, stone=.16)[q]) for q, m in K.items() if q not in ('fanfar', 'kelp')}; far_['fan'], far_['kelp'] = K['fanfar'], K['kelp']; print({q: (len(K[q][1]), len(far_[q][1])) for q in far_}); f32 = lambda a: np.ascontiguousarray(a, np.float32); r = np.random.RandomState(21)
    TR = load('trench')['mesh' if 'mesh' in load('trench') else list(load('trench'))[0]]; ship = [load(n)[m] for n, m in (('wreck', 'mesh'), ('wreck_fore', 'mesh'))]; wrecks = np.concatenate([to_world(v)[t] for v, t, *_ in ship]); rocks = TR[0][TR[1]]; sc = rtcore_scene.EmbreeScene(); TriangleMesh(sc, np.concatenate([rocks, wrecks]).astype(np.float32))
    def open_(p, n, far):
        """How open it is up there, 0 to 1."""
        a = 0
        for _ in range(24): d = r.normal(size=p.shape); d /= np.linalg.norm(d, axis=1)[:, None]; d = np.where((d * n).sum(1, keepdims=True) < 0, -d, d); a = a + np.minimum(np.asarray(sc.run(f32(p + n * .05), f32(d), dists=np.full(len(p), far, np.float32), query='DISTANCE')), far) / far / 24
        return a
    def spots(tri, weight, n, ok=None):
        N = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]); A = np.linalg.norm(N, axis=1); N /= np.maximum(A, 1e-12)[:, None]; c = tri.mean(1); w = A * weight(c, N); i = r.choice(len(tri), n, p=w / w.sum()); u, v = r.rand(2, n); f = u + v > 1; u[f], v[f] = 1 - u[f], 1 - v[f]; return tri[i, 0] + (tri[i, 1] - tri[i, 0]) * u[:, None] + (tri[i, 2] - tri[i, 0]) * v[:, None], N[i]
    def seen(p, n, eyes):
        o = np.zeros(len(p), bool)
        for e in eyes: d = e - p - n * .15; L = np.linalg.norm(d, axis=1); d /= L[:, None]; o |= np.asarray(sc.run(f32(p + n * .15), f32(d), dists=np.full(len(p), 1e4, np.float32), query='DISTANCE')) > L * .999
        return o
    sets, taken = {}, []
    def put_(where, kind, p, n, size, up=.5, sink=.0, sway=0., pale=1., keep=.8, lean=.0):
        """One of them at p, growing out along n, but turned towards the light by up."""
        for q, R_ in taken[-1500:]:
            if (q[0] - p[0]) ** 2 + (q[1] - p[1]) ** 2 + (q[2] - p[2]) ** 2 < (R_ + keep * size) ** 2: return False
        taken.append((p, keep * size)); y = unit(n + V(0, up, 0) + r.normal(size=3) * .12); a = r.uniform(0, 6.283); x = unit(np.cross(y, V(np.cos(a), .1, np.sin(a)))); M = np.stack([x, y, np.cross(x, y)], 1); v, t, nn, uv = (K if where == 'deep' and np.linalg.norm(p - V(0, np.clip(p[1], -119, -100), 0)) < 6.2 else far_)[kind]; s_ = size * r.uniform(.9, 1.1, 3) if kind != 'fan' else np.full(3, size); h = np.clip(v[:, 1] / max(v[:, 1].max(), 1e-3), 0, 1); o = float(open_(p[None], np.asarray(n)[None], 1.6)[0]); o = clamp(.25 + 1.1 * o, 0, 1)
        C = np.stack([np.clip(sway * h ** 1.6 * size / .8, 0, 1), np.full(len(v), r.rand()), np.clip(o * (.55 + .45 * h), 0, 1), np.full(len(v), np.clip(pale * r.uniform(.38, .62), 0, 1))], 1); sets.setdefault(where, []).append(((v * s_) @ M.T + p - n * sink * size, t, unit_(nn / s_ @ M.T), uv, C)); return True
    unit_ = lambda a: a / np.maximum(np.linalg.norm(a, axis=1), 1e-9)[:, None]; clump = lambda p, f, k=0.: fbm(np.asarray(p)[None] * f + 3 + k, 3)[0]
    # ---- on the wreck. The nearer to where you stop, the thicker
    eyes = [V(x, y, z) for y in (-104, -110, -114, -116.5, -121) for x, z in ((0, 0), (-.6, .7))]; stop = V(0, -115, .2); P, N = spots(wrecks, lambda c, n: np.exp(-np.linalg.norm(c - stop, axis=1) / 7) + .010, 5200); ok = seen(P, N, eyes); L_ = (P - WO) @ WB; ok &= ~((np.abs(L_[:, 0]) < 1.75) & (L_[:, 1] > 6.55) & (L_[:, 1] < 8.0) & (L_[:, 2] > .4)); ok &= ~((np.linalg.norm(L_[:, :2] - V(0, 1.95), axis=1) < 2.25) & (np.abs(L_[:, 2]) < 1.) & (np.abs(L_[:, 0]) > .2) & False); count = {}
    for p, n in zip(P[ok], N[ok]):
        d = np.linalg.norm(p - stop); c = clump(p, .55) * .75 + clump(p, 2.1, 7) * .25; far = d > 13; big = 1.25 + 1.5 * np.clip((c - .50) / .16, 0, 1) * r.rand(); e = V(0, np.clip(p[1], -119, -104), 0) - p
        if c < .505 and r.rand() < .965: continue
        if n[1] < -.35: kind, z, up, sw = ('icicles', r.uniform(.7, 1.5), 0, 0) if r.rand() < .6 else ('anemone' if not far else 'bun', r.uniform(.5, .8), 0, .08)
        elif c > .545 or n[1] > .4: kind, z, up, sw = [('anemone', r.uniform(.7, 1.35), .55, .10), ('fingers', r.uniform(.7, 1.3), .5, .04), ('anemone', r.uniform(.5, .9), .4, .08), ('pipes', r.uniform(.6, 1.1), .9, 0), ('coral', r.uniform(.8, 1.4), .5, 0)][r.choice(5, p=(.42, .20, .18, .08, .12))]
        else: kind, z, up, sw = [('bun', r.uniform(.5, 1.1), .1, 0), ('barnacles', r.uniform(.8, 1.6), 0, 0), ('mussels', r.uniform(.8, 1.5), .1, 0), ('star', r.uniform(.7, 1.2), 0, 0), ('fingers', r.uniform(.5, 1.0), .3, .04), ('fan', r.uniform(.7, 1.1), .7, .06)][r.choice(6, p=(.26, .22, .16, .07, .22, .07))]
        if far and kind in ('anemone', 'coral', 'mussels', 'barnacles', 'fan', 'star'): kind = ('bun', 'fingers')[r.randint(2)]; z *= 1.5
        if kind == 'icicles': n = V(0, 1, 0); up = 9
        if count.get(kind, 0) >= dict(anemone=30, coral=8, icicles=20, mussels=9, barnacles=10, fan=7, fingers=34, pipes=10, bun=64, star=5)[kind]: continue
        if put_('deep', kind, p, n, z * big, up, .02, sw, 1.15 if kind in ('anemone', 'fingers', 'coral') else 1., .085): count[kind] = count.get(kind, 0) + 1
    print('wreck', count)
    # ---- on its ledge, and on the wall round it
    c_ = rocks.mean(1); m = (c_[:, 1] < -100) & (c_[:, 1] > -140) & (np.linalg.norm(c_ - V(4, -118, 2), axis=1) < 26); P, N = spots(rocks[m], lambda c, n: np.exp(-np.linalg.norm(c - stop, axis=1) / 9) * (.25 + np.clip(n[:, 1], 0, 1)), 1500); ok = seen(P, N, eyes); count = {}
    for p, n in zip(P[ok], N[ok]):
        c = clump(p, .4, 5)
        if c < .50 and r.rand() < .9: continue
        kind, z, up, sw = [('stone', r.uniform(.5, 2.6), .6, 0), ('coral', r.uniform(1.4, 3.2), .6, 0), ('pipes', r.uniform(1.2, 2.6), .8, 0), ('fan', r.uniform(1.2, 2.6), .7, .05), ('fingers', r.uniform(1.1, 2.4), .5, .03), ('urchin', r.uniform(.9, 1.5), 0, 0), ('star', r.uniform(.9, 1.4), 0, 0), ('barrel', r.uniform(.7, 1.4), .8, 0)][r.choice(8, p=(.24, .12, .14, .12, .16, .06, .04, .12))]
        if kind == 'stone' and n[1] < .80: continue                                                                        # it would have rolled off
        if count.get(kind, 0) >= dict(stone=26, coral=9, pipes=14, fan=9, fingers=18, urchin=6, star=5, barrel=12)[kind]: continue
        if put_('deep', kind, p, n, z, up, .12 if kind == 'stone' else .03, sw, 1., .20): count[kind] = count.get(kind, 0) + 1
    print('ledge', count)
    lipz = lambda x: 3.5 + 15.5 * np.exp(-(x / 27) ** 2) - 4 * np.exp(-((np.abs(x) - 46) / 16) ** 2)
    # ---- the edge of the shelf and the first of the wall, seen from just under the surface
    eyes = [V(x, y, z) for y in (-3, -8, -16, -26) for x, z in ((0, 0), (2, 1.5))]; m = (c_[:, 1] < -18.5) & (c_[:, 1] > -46) & (np.abs(c_[:, 0]) < 44) & (c_[:, 2] < 38); T_ = rocks[m]
    P, N = spots(T_, lambda c, n: np.where(n[:, 1] > .6, np.exp(-np.maximum(c[:, 2] - lipz(c[:, 0]), 0) / 3.5) * np.exp(-np.abs(c[:, 0]) / 24), 0), 2600); ok = seen(P, N, eyes) & (N[:, 1] > .5); count = {}
    for p, n in zip(P[ok], N[ok]):
        c = clump(p, .14); d = np.linalg.norm(p - V(0, -12, 0))
        if c < .50: continue
        kind, z, up, sw = [('kelp', r.uniform(.8, 1.75), 2.5, .34), ('stone', r.uniform(.8, 3.0), .8, 0), ('tuft', r.uniform(1.8, 4.2), 1., .16), ('fingers', r.uniform(1.6, 3.2), .8, .04), ('urchin', r.uniform(1.8, 2.8), 0, 0)][r.choice(5, p=(.56, .14, .20, .07, .03))]
        if kind == 'stone' and n[1] < .80: continue                                                                        # it would have rolled off
        if count.get(kind, 0) >= dict(kelp=130, stone=34, tuft=50, fingers=16, urchin=8)[kind]: continue
        if put_('top', kind, p, n, z, up, .12 if kind == 'stone' else .02, sw, 1., .30 if kind != 'kelp' else .13): count[kind] = count.get(kind, 0) + 1
    print('shelf', count); P, N = spots(T_, lambda c, n: np.where(n[:, 1] < .7, np.exp(-np.abs(c[:, 0]) / 16) * np.exp(-np.maximum(-24 - c[:, 1], 0) / 12), 0), 2200); ok = seen(P, N, eyes); count = {}
    def wall(where, P, N, most, big):
        for p, n in zip(P, N):
            c = clump(p, .22, 9)
            if c < .505: continue
            kind, z, up, sw = [('fan', r.uniform(2.2, 4.6), .9, .05), ('barrel', r.uniform(1.6, 3.4), 2.6, 0), ('pipes', r.uniform(1.8, 4.0), 1.8, 0), ('fingers', r.uniform(1.8, 4.0), .5, .04), ('bun', r.uniform(2.0, 4.0), .1, 0), ('anemone', r.uniform(1.6, 3.2), .6, .10), ('tuft', r.uniform(1.8, 3.6), .8, .15)][r.choice(7, p=(.22, .12, .16, .22, .10, .10, .08) if where == 'top' else (.24, .14, .18, .24, .10, .10, 0))]
            if count.get(kind, 0) >= most[kind]: continue
            if put_(where, kind, p, n, z * big, up, .03, sw, 1., .15): count[kind] = count.get(kind, 0) + 1
    wall('top', P[ok], N[ok], dict(fan=26, barrel=14, pipes=20, fingers=26, bun=16, anemone=12, tuft=14), 1.); print('wall', count)
    m = (c_[:, 1] < -42) & (c_[:, 1] > -104) & (np.abs(c_[:, 0]) < 34); P, N = spots(rocks[m], lambda c, n: np.exp(-np.linalg.norm(c[:, [0, 2]], axis=1) / 9), 1800); ok = seen(P, N, [V(0, y, 0) for y in (-40, -55, -70, -85, -100)]); count = {}; wall('mid', P[ok], N[ok], dict(fan=34, barrel=20, pipes=26, fingers=34, bun=20, anemone=14, tuft=0), 1.05); print('further down', count)
    # ---- a net that caught on her rail, with its floats
    n1, n2 = 34, 30; G = []; q = np.zeros((n1, n2, 3))
    for i in range(n1):
        z = -1.6 - 6.4 * i / (n1 - 1); a = skin(z, 1, .10) + V(0, .16, 0); drop = 3.1 + 1.5 * np.sin(i * .33 + .6) + .8 * np.sin(i * .9)
        for j in range(n2): t = j / (n2 - 1); y = a[1] - drop * t; b = np.clip((y - 3.3 * (1 - step(0, 9, -z))) / (sheer(z) - 3.3 * (1 - step(0, 9, -z))), 0, 1); hull = skin(z, b ** .8, 0)[0]; q[i, j] = V(max(hull, a[0] * (1 - .35 * t)) + .10 + .16 * np.sin(i * 1.15 + 1.5 * t) * t + .22 * t * t, y, z + .35 * t * np.sin(i * .5) + .2 * t)
    w = to_world(q.reshape(-1, 3)); ix = np.arange(n1 * n2).reshape(n1, n2); t = np.concatenate([np.stack([ix[:-1, :-1].ravel(), ix[1:, :-1].ravel(), ix[1:, 1:].ravel()], 1), np.stack([ix[:-1, :-1].ravel(), ix[1:, 1:].ravel(), ix[:-1, 1:].ravel()], 1)]); fn = np.cross(w[t[:, 1]] - w[t[:, 0]], w[t[:, 2]] - w[t[:, 0]]); nn = np.zeros_like(w); [np.add.at(nn, t[:, i], fn) for i in range(3)]; I, J = np.meshgrid(np.arange(n1), np.arange(n2), indexing='ij'); uv = np.stack([I.ravel() / (n1 - 1) * 6.4 / .13 * 1.25, J.ravel() / (n2 - 1) * 3.6 / .13 * 1.1], 1); jj = J.ravel() / (n2 - 1); col = np.stack([.10 * jj ** 1.5, .2 + .3 * I.ravel() / n1, np.full(len(w), .9), np.full(len(w), .5)], 1); net = (w, t, unit_(nn), uv, col)
    out = []
    for name in ('top', 'mid', 'deep'):
        L = sets[name]; o = np.cumsum([0] + [len(x[0]) for x in L]); v, n, uv, C = (np.concatenate([x[i] for x in L]) for i in (0, 2, 3, 4)); t = np.concatenate([x[1] + a for x, a in zip(L, o)]); write('reef_' + name, [('mesh', v, t, n, None, uv, C)]); print('reef_' + name, len(L), 'of them', len(v), 'verts', len(t), 'tris')
    v, t, n, uv, C = net; write('reef_net', [('mesh', v, t, n, None, uv, C)]); print('net', len(t))

def field(n, slope, seed, lo=1, hi=1e9, stretch=1.):
    """Noise that repeats, n by n, 0 to 1: random waves, weaker the finer they are."""
    r = np.random.RandomState(seed); f = np.fft.fftfreq(n, 1 / n); X, Y = np.meshgrid(f, f * stretch); k = np.hypot(X, Y); a = np.where((k >= lo) & (k <= hi), np.maximum(k, .5) ** -slope, 0); q = np.fft.ifft2(np.fft.fft2(r.normal(size=(n, n))) * a).real; q = (q - q.mean()) / q.std(); return clamp(.5 + q * .20, 0, 1)
def rock():
    """What the walls of the trench are made of, 7 m of it, repeating: art/seawall_a.png and _n.png. Beds, broken faces, holes that something has bored, and a skin of living crust in patches."""
    from PIL import Image
    from scipy.spatial import cKDTree
    n = 1024; big = field(n, 1.6, 1, 1, 40); mid = field(n, 1.4, 3, 6, 160); fine = field(n, 1.0, 4, 40, 400); warp = [field(n, 1.7, q, 1, 30) - .5 for q in (5, 15)]; yy, xx = np.mgrid[:n, :n] / n
    def blocks(count, seed, tilt, wob, high=1.5):
        """Broken faces: each cell leans its own way. Gives the height, and how near the crack between two of them is."""
        r = np.random.RandomState(seed); c = r.rand(count, 2) * V(1, 1); P = np.concatenate([c + V(a, b) for a in (-1, 0, 1) for b in (-1, 0, 1)]); g = np.tile(r.normal(size=(count, 2)) * tilt, (9, 1)); o = np.tile(r.rand(count), 9); q = np.stack([xx + warp[0] * wob, yy + warp[1] * wob], -1).reshape(-1, 2); d, i = cKDTree(P * V(1, high)).query(q * V(1, high), 2, workers=2); l = q - P[i[:, 0]]; return (o[i[:, 0]] + (l * g[i[:, 0]]).sum(1)).reshape(n, n), (d[:, 1] - d[:, 0]).reshape(n, n)
    a, ca = blocks(46, 1, 3.4, .16, 1.7); b, cb = blocks(420, 2, 7., .10); crack = np.maximum(step(.016, .0, ca) * .9, step(.007, .0, cb) * .6 * step(.40, .62, mid)); pits = step(.70, .80, field(n, 1.1, 7, 24, 90)) * step(.50, .66, field(n, 1.6, 8, 2, 8)); crust_ = step(.52, .66, field(n, 1.7, 9, 3, 60)); pink = step(.60, .72, field(n, 1.7, 10, 3, 80)); weed = step(.56, .74, field(n, 1.7, 11, 3, 80)); knobs = step(.68, .78, field(n, 1.0, 12, 40, 120)) * step(.50, .64, field(n, 1.6, 13, 2, 10))
    h = .8 * big + .85 * a + .30 * b + .35 * mid + .07 * fine - .30 * crack - .30 * pits + .10 * crust_ * (.4 + fine) + .14 * knobs; H = gaussian_filter(h, 16, mode='wrap'); cav = clamp(.72 + (h - H) * 1.1, .18, 1.2); C = np.array([.31, .295, .26]) * (.58 + .30 * a + .45 * mid + .22 * fine)[..., None]; lay = lambda C, c, w: C * (1 - w[..., None]) + np.asarray(c) * w[..., None]
    C = lay(C, (.21, .17, .13), step(.5, .7, big) * .45); C = lay(C, np.array((.46, .42, .35)), crust_ * .42); C = lay(C, (.50, .32, .32), pink * .45); C = lay(C, (.19, .21, .10), weed * .50); C = lay(C, (.62, .59, .51), knobs * .35); C = C * cav[..., None]; C = lay(C, (.05, .05, .045), pits * .35); C = lay(C, (.045, .042, .04), crack * .8)
    h = gaussian_filter(h, .8, mode='wrap'); gx, gy = (np.roll(h, -1, a) - np.roll(h, 1, a) for a in (1, 0)); s_ = 7.; N = np.stack([-gx * s_, gy * s_, np.ones_like(h)], -1); N /= np.linalg.norm(N, axis=-1, keepdims=True); [Image.fromarray(np.round(clamp(q, 0, 1) * 255).astype(np.uint8)).save(os.path.join(HERE, '..', 'art', f'seawall_{e}.png'), optimize=True) for e, q in (('a', C), ('n', N * .5 + .5))]; print('seawall', C.mean((0, 1)).round(3))

def fish():
    """Two small animals. pollack (fish.glb is the menu's herring), head at -z, UV: how light, how far down its side. jelly: rim at y = 0, UV.x: 0 bell, .5 arms, 1 threads."""
    VV, TT, UU = [], [], []
    def grid(P, U):
        P = np.asarray(P, float); n, m = P.shape[:2]; o = len(VV); VV.extend(P.reshape(-1, 3)); UU.extend(np.asarray(U, float).reshape(-1, 2)); TT.extend([t for i in range(n - 1) for j in range(m - 1) for a, b, c, d in ((o + i * m + j, o + (i + 1) * m + j, o + (i + 1) * m + j + 1, o + i * m + j + 1),) for t in ((a, b, c), (a, c, d))])
    def out(name): v, t, uv = np.array(VV), np.array(TT), np.array(UU); fn = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); n = np.zeros_like(v); [np.add.at(n, t[:, i], fn) for i in range(3)]; n /= np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None]; write(name, [('mesh', v, t, n, None, uv)]); print(name, len(t), 'tris'); VV.clear(); TT.clear(); UU.clear()
    A = np.linspace(0, 2 * np.pi, 9); secs = [(-.50, .006, .010, -.004), (-.44, .030, .045, -.002), (-.32, .055, .088, .0), (-.12, .062, .108, .0), (.12, .044, .080, .004), (.32, .018, .034, .006), (.40, .010, .024, .006)]; grid([[V(w * np.sin(a), y + h * np.cos(a), z) for a in A] for z, w, h, y in secs], [[(1, .5 - .5 * np.cos(a)) for a in A] for _ in secs])
    fin = lambda a, b, c, d, u: grid([[a, b], [c, d]], [[(.6, u)] * 2] * 2); fin(V(0, .03, .39), V(0, -.02, .39), V(0, .12, .54), V(0, -.11, .54), .1); [fin(V(0, y0, z0), V(0, y0 * .8, z1), V(0, y1, z0 + .07), V(0, y1 * .85, z1 + .05), .05 if y1 > 0 else .7) for y0, y1, z0, z1 in ((.095, .16, -.20, -.06), (.09, .15, -.01, .13), (.06, .10, .17, .28), (-.09, -.15, -.06, .10), (-.06, -.11, .14, .27))]; [fin(V(s * .055, -.02, -.24), V(s * .055, -.05, -.24), V(s * .11, -.05, -.10), V(s * .10, -.08, -.11), .4) for s in (-1, 1)]; out('pollack')
    A = np.linspace(0, 2 * np.pi, 17); bell = [(.0, .115), (.06, .112), (.12, .092), (.165, .055), (.185, .012), (.176, -.012), (.150, .010), (.09, .045), (.0, .060)]; grid([[V(q * np.cos(a), y, q * np.sin(a)) for a in A] for q, y in bell], [[(0, i / 8) for _ in A] for i in range(9)]); r = np.random.RandomState(3)
    for i in range(4): a = i * R90 + .4; d = V(np.cos(a), 0, np.sin(a)); s_ = V(-d[2], 0, d[0]); grid([[d * (.03 + .03 * np.sin(t * 5)) + V(0, .05 - .40 * t, 0) + s_ * q * (.045 * (1 - t) + .006) + d * .02 * np.sin(t * 21 + q * 3) for q in (-1, 1)] for t in np.linspace(0, 1, 9)], [[(.5, t)] * 2 for t in np.linspace(0, 1, 9)])
    for i in range(16): a = i / 16 * 6.2832; d = V(np.cos(a), 0, np.sin(a)); s_ = V(-d[2], 0, d[0]) * .0022; L = r.uniform(.35, .75); grid([[d * (.178 - .05 * t + .02 * np.sin(t * 7 + i)) + V(0, -.005 - L * t, 0) + s_ * q for q in (-1, 1)] for t in np.linspace(0, 1, 7)], [[(1, t)] * 2 for t in np.linspace(0, 1, 7)])
    out('jelly')

if __name__ == '__main__':
    for q in sys.argv[1:] or ['wreck', 'screw', 'kinds', 'rock', 'fish', 'grow']: q = q.split(':'); globals()[q[0]](*q[1:])
