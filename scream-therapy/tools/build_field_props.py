#!/usr/bin/env python3
"""The built things of "Birds of a Feather...", in detail: python3 tools/build_field_props.py [church yard farm poles truck hut shell lantern]
Same frame as build_field_models.py: you stand at the origin facing -z. Where birds perch is in episodes/birds_of_a_feather/perches.gd, so ridges, eaves, rails and bars stay where they are."""
import os, re, sys
import numpy as np
from hard import *
from hard import _o, _grime
HERE = os.path.dirname(os.path.abspath(__file__))
def perches(kind): s = open(os.path.join(HERE, '..', 'episodes', 'birds_of_a_feather', 'perches.gd')).read(); return np.array(eval(re.search(rf'const {kind} := (\[.*?\])', s).group(1))).reshape(-1, 4)

YOU = [(x, y, z) for x in (-7, -2.5, 0, 2.5) for y in (.6, 1.7, 2.7) for z in (-2., 1.5, 6., 12.)]                 # from the cross, or from the hut

# ---------------------------------------------------------------- walls and roofs. Local frame of a wall: x along it, y up, z out
def boards(k, W, y0, rows, e, mat, spans, r, long=3.4, out=.024, side=False):
    """Weatherboards, lapped, each its own length. spans(y): where there is wall at that height."""
    for i in range(rows):
        y = y0 + i * e
        for a, b in spans(y + e / 2):
            cut = [a]; x = a + r.uniform(.4, 1) * long
            while x < b - .5: cut.append(x); x += r.uniform(.7, 1.2) * long
            cut.append(b)
            for p, q in zip(cut, cut[1:]):
                q = q - .003; d = r.uniform(-.003, .003); t = r.uniform(-.004, .004); v = [V(p, y + d, out), V(q, y + d + t, out), V(q, y + e + .012, .002), V(p, y + e + .012, .002), V(p, y + d, -.004), V(q, y + d + t, -.004)]; k.add(v, [(0, 1, 2), (0, 2, 3), (4, 5, 1), (4, 1, 0)], mat, 30, 0)
def less(a, b, holes):
    """[a, b] without the holes."""
    out = [(a, b)]
    for p, q in holes: out = [w for (x, y) in out for w in ((x, min(y, p)), (max(x, q), y)) if w[1] - w[0] > .04]
    return out
def arch(w, h, n=7):
    """Outline of a pointed window from bottom left round to bottom right: w wide, h up to where the arch begins."""
    a = np.linspace(0, np.pi / 3, n); L = [(w / 2 - w * np.cos(t), h + w * np.sin(t)) for t in a]; return [(-w / 2, 0)] + L + [(-x, y) for x, y in L[-2::-1]] + [(w / 2, 0)]
def half(w, h, y): return 0. if y < 0 or y > h + w * .866 else w / 2 if y < h else max(0, np.sqrt(max(w * w - (y - h) ** 2, 0)) - w / 2)
CASE = [(-.012, -.03), (-.012, .034), (.012, .046), (.050, .046), (.066, .036), (.100, .036), (.112, .022), (.112, -.03)]
def window(k, w, h, r, white='white', boarded=False, broken=()):
    P = arch(w, h); k.trim(P, CASE, white, False, 35); I = arch(w - .02, h); k.trim([(x * .985, y) for x, y in I], [(-.055, -.05), (-.055, -.006), (-.040, .004), (0, .004), (0, -.05)], white, False, 35)
    k.box((0, -.035, .035), (w + .34, .055, .15), white, .008); k.box((0, -.085, .012), (w + .24, .05, .06), white, .006)
    k.prism([(x * .97, y * .995 + .002) for x, y in P], .006, 'pane', 0)                                          # glass, then the bars over it
    with k.at(T(0, 0, -.004)):
        top = h + w * .866; k.box((0, (h * .985) / 2, .012), (.026, h * .985, .034), white, .004); k.box((0, h * .5, .016), (w - .06, .045, .044), white, .005); k.box((0, h, .012), (w - .06, .034, .036), white, .004); k.box((0, .04, .014), (w - .06, .08, .040), white, .005)
        for y in (h * .25, h * .75): k.box((0, y, .010), (w - .06, .022, .028), white, .003)
        for s in (-1, 1): k.tube([V(0, h, .012), V(s * w * .055, h + w * .30, .012), V(s * w * .165, h + w * .56, .012), V(s * w * .235, h + w * .64, .012)], .012, white, 5)
    for x, y, a in broken: k.prism([(x + a * np.cos(t) * q, y + a * np.sin(t) * q) for t, q in zip(np.linspace(0, 6.283, 10)[:-1], (1, .45, 1.1, .5, .9, .4, 1.2, .5, .8))], .009, 'black', 0)
    if boarded:
        for y, t in ((h * .22, .05), (h * .55, -.09), (h * .90, .03), (h * 1.18, -.04)):
            with k.at(T(r.uniform(-.03, .03), y, .062) @ R('z', t)): k.box((0, 0, 0), (w + .30 + r.uniform(-.1, .12), .15, .024), 'grey_wood', .003); [k.bolt((s * (w / 2 + .06), z, .012), (0, 0, 1), .008, 'rusty') for s in (-1, 1) for z in (-.03, .035)]
def courses(k, W, L, n, mat, r, seg=30, lip=.022, wob=.010, x=lambda t: (0, 1)):
    """A roof slope: x along the eaves, y up the slope, z out. Each course laps the one below. x(t) gives the ends at t of the way up."""
    e = L / n
    for i in range(n):
        s = np.linspace(0, 1, seg + 1); a0, a1 = x(i / n); b0, b1 = x((i + 1) / n); w = r.uniform(-wob, wob, seg + 1); P = [[V((a0 + (a1 - a0) * q) * W, i * e + d - .012, -.012) for q, d in zip(s, w)], [V((a0 + (a1 - a0) * q) * W, i * e + d - .012, lip) for q, d in zip(s, w)], [V((b0 + (b1 - b0) * q) * W, (i + 1) * e + .012, .004) for q in s]]; k.grid(P, mat, 35, flip=True, grain=0)
def slope(p, up, out): """Frame with y along up and z along out."""; up, out = np.asarray(up, float), np.asarray(out, float); up = up / np.linalg.norm(up); out = out / np.linalg.norm(out); m = np.eye(4); m[:3, 0], m[:3, 1], m[:3, 2], m[:3, 3] = np.cross(up, out), up, out, p; return m

# ---------------------------------------------------------------- the church that was a school
def church():
    k = Kit(); r = np.random.RandomState(4); x, z, w, d, h, e = 21., -12., 7.4, 11., 4.0, 6.70; F, B = z + d / 2, z - d / 2; X0, X1 = x - w / 2, x + w / 2; base = .55; E = .2045
    west = T(X0, 0, z) @ R('y', -np.pi / 2); east = T(X1, 0, z) @ R('y', np.pi / 2); south = T(x, 0, F); north = T(x, 0, B) @ R('y', np.pi)
    gab = lambda y: (w / 2 if y < h + .1 else max(0, 4.15 * (1 - (y + .11 - 4.17) / 2.85) - .06)); WIN = [(-3.4, .95, 1.75), (0., .95, 1.75), (3.4, .95, 1.75)]; wy = 1.35
    # what is behind the boards, so that nothing shows through
    with k.fine(.12): k.box((x, (h + .5) / 2, z), (w - .03, h + .5, d - .03), 'black', 0); k.loft([[V(x - w / 2 + .02, h + .3, q), V(x + w / 2 - .02, h + .3, q), V(x, e + .15, q)] for q in (B + .02, F - .02)], 'black', (True, True), 30)
    # plinth: two courses of rough blocks
    def plinth(m, W, dens):
        with k.at(m), k.fine(dens):
            for j in range(2):
                a = -W / 2
                while a < W / 2 - .01: L = min(r.uniform(.45, .95), W / 2 - a); L = W / 2 - a if W / 2 - a - L < .25 else L; k.box((a + L / 2, .02 + j * .265 + .13, .02 + r.uniform(-.012, .012)), (L - .012, .258, .16), 'stone', .018, 0); a += L
            k.box((0, .553, .035), (W + .14, .045, .16), 'stone', .012, 0)
    plinth(west, d + .1, 1.); plinth(south, w + .1, 1.); plinth(east, d + .1, .3); plinth(north, w + .1, .3)
    # the walls
    with k.at(west): boards(k, d, base + .02, 17, E, 'white', lambda y: less(-d / 2 + .10, d / 2 - .10, [(c - half(a, s, y - wy) - .045, c + half(a, s, y - wy) + .045) for c, a, s in WIN if half(a, s, y - wy) > 0]), r)
    door = (0., 1.56, 2.02); dy = base + .02
    with k.at(south): boards(k, w, base + .02, 29, E, 'white', lambda y: less(-gab(y) + (.10 if y < h else .02), gab(y) - (.10 if y < h else .02), [(-half(1.62, 1.96, y - dy) - .05, half(1.62, 1.96, y - dy) + .05)] * int(half(1.62, 1.96, y - dy) > 0) + [(-np.sqrt(max(.50 ** 2 - (y - 5.02) ** 2, 0)), np.sqrt(max(.50 ** 2 - (y - 5.02) ** 2, 0)))] * int(abs(y - 5.02) < .5)), r)
    with k.at(east), k.fine(.25): boards(k, d, base + .02, 17, E, 'white', lambda y: [(-d / 2 + .1, d / 2 - .1)], r, 20)
    with k.at(north), k.fine(.25): boards(k, w, base + .02, 29, E, 'white', lambda y: [(-gab(y), gab(y))], r, 20)
    # corner posts with caps, frieze and cornice, rake boards
    for a, b in ((X0, F), (X0, B), (X1, F), (X1, B)):
        sx, sz = np.sign(a - x), np.sign(b - z)
        with k.fine(1. if (a, b) != (X1, B) else .3): k.box((a - sx * .055, (base + h) / 2 + .02, b - sz * .055), (.20, h - base, .20), 'white', .008, 1); k.box((a - sx * .055, base + .09, b - sz * .055), (.235, .16, .235), 'white', .012, 0); k.box((a - sx * .055, h - .28, b - sz * .055), (.225, .05, .225), 'white', .01, 0); k.box((a - sx * .055, h - .10, b - sz * .055), (.25, .10, .25), 'white', .014, 0)
    COR = [(-.03, 0), (-.03, .20), (.05, .20), (.055, .185), (.085, .165), (.10, .13), (.16, .115), (.165, .08), (.36, .07), (.37, .05), (.40, .03), (.41, 0)]
    for m, dens in ((west, 1.), (east, .25)):
        with k.at(m), k.fine(dens): k.loft([[V(q, h + .13 - v, u) for u, v in COR] for q in (-d / 2 - .38, d / 2 + .38)], 'white', (True, True), 30, grain=0); k.box((0, h - .20, .012), (d, .26, .03), 'white', .005, 0)
    sl = np.hypot(w / 2 + .45, e + .30 - h - .15); ang = np.arctan2(e + .30 - h - .15, w / 2 + .45)
    for m, dens in ((south, 1.), (north, .3)):
        for s in (-1, 1):
            with k.at(m @ T(s * (w / 2 + .45), h + .15, .0) @ (S(1) if s < 0 else S(-1, 1, 1)) @ R('z', ang)), k.fine(dens): k.box((sl / 2 + .02, -.115, .385), (sl + .10, .20, .035), 'white', .006, 0); k.box((sl / 2 + .02, -.035, .400), (sl + .10, .06, .06), 'white', .010, 0); k.box((sl / 2 + .3, -.16, .035), (sl - .5, .22, .03), 'white', .005, 0); k.box((sl / 2, -.052, .19), (sl, .02, .38), 'white', .003, 0)
    # shingles, a ridge board, and some that have slipped
    for s in (-1, 1):
        up = V(-s * (w / 2 + .45), e + .30 - h - .15, 0); out = V(s * up[1], abs(up[0]), 0); m = slope(V(x + s * (w / 2 + .45), h + .15, z), up, out)
        with k.at(m @ T(-(d + .84) / 2, 0, -.018)), k.fine(1.15 if s < 0 else .22): courses(k, d + .84, sl, 25, 'shingle', r, 34 if s < 0 else 2)
        if s < 0:
            for _ in range(16): u, t = r.uniform(-5.3, 5.3), r.uniform(.4, sl - .5); k_ = m @ T(u, t, .022) @ R('z', r.uniform(-.35, .35)) @ R('x', r.uniform(-.10, .02)); k.to(k_); k.box((0, 0, 0), (.17, .30, .012), 'slip', .002, 1); k._m = np.eye(4)
    for a in np.arange(B - .42, F - .9, 1.4): k.box((x - .075, e + .255, a + .7), (.17, .022, 1.39), 'grey_wood', .003, 2, R('z', .62)); k.box((x + .075, e + .255, a + .7), (.17, .022, 1.39), 'grey_wood', .003, 2, R('z', -.62))
    # gutter and downpipe on the side you see
    with k.at(T(X0 - .475, h + .075, z)):
        a = np.linspace(np.pi, 2 * np.pi, 8); k.loft([[V(.062 * np.cos(t), .062 * np.sin(t) + .02 + .005 * np.sin(q * 1.7), q) for t in a] + [V(.055 * np.cos(t), .055 * np.sin(t) + .02 + .005 * np.sin(q * 1.7), q) for t in a[::-1]] for q in np.linspace(-d / 2 - .42, d / 2 + .42, 9)], 'tin', (True, True), 50)
        for q in np.arange(-5.2, 5.5, 1.3): k.tube([V(-.066 * np.cos(t), -.066 * np.sin(t) + .02, q) for t in np.linspace(-.1, np.pi + .1, 7)], .005, 'rusty', 4)
        k.tube([V(0, -.03, d / 2 + .1), V(0, -.14, d / 2 + .1), V(.26, -.36, d / 2 - .02), V(.395, -.50, d / 2 - .10), V(.395, -3.95, d / 2 - .10), V(.31, -4.08, d / 2 - .10)], .036, 'tin', 10)
        for y in (-.7, -2.1, -3.4): k.box((.40, y, d / 2 - .10), (.10, .035, .095), 'rusty', .004)
    # windows
    for i, (c, a, s) in enumerate(WIN):
        with k.at(west @ T(c, wy, 0)), k.fine(1.5): window(k, a, s, r, 'white', i == 2, [(-.22, .62, .10)] if i == 1 else [])
    # the round window in the gable
    with k.at(south @ T(0, 5.02, 0)), k.fine(1.4):
        C = [(.46 * np.cos(t), .46 * np.sin(t)) for t in np.arange(24) / 24 * 2 * np.pi]; k.trim(C[::-1], CASE, 'white', True, 35); k.prism([(q * .97, y * .97) for q, y in C], .006, 'pane', 0)
        for i in range(6): t = i * np.pi / 3 + .26; k.box((.24 * np.cos(t), .24 * np.sin(t), .010), (.40, .024, .030), 'white', .004, 0, R('z', t))
        k.to(R('x', np.pi / 2)); k.lathe([(.0, .034), (.05, .034), (.066, .026), (.070, .010), (.070, -.005)], 'white', 14); k._m = south @ T(0, 5.02, 0)
    # the door: two leaves in a pointed frame, straps, a ring, steps
    with k.at(south @ T(0, dy, 0)), k.fine(1.5):
        k.trim(arch(1.62, 1.96, 9), [(-.02, -.04), (-.02, .050), (.015, .066), (.060, .066), (.082, .052), (.130, .052), (.150, .030), (.150, -.04)], 'white', False, 35)
        A = arch(1.60, 1.96, 9); half_ = [(x_, y_) for x_, y_ in A if x_ <= 1e-6]; top = half_[-1][1]
        for s in (-1, 1):
            with k.at(S(1) if s < 0 else S(-1, 1, 1)):
                n = 4
                for j in range(n):
                    a, b = -.80 + .80 * j / n + .004, -.80 + .80 * (j + 1) / n - .004; yy = lambda q: 1.96 + np.sqrt(max(1.6 ** 2 - (q - .8) ** 2, 0)); k.prism([(a, .012), (b, .012), (b, yy(b)), ((a + b) / 2, yy((a + b) / 2)), (a, yy(a))], .04, 'door', .005, grain=1)
                for y in (.32, 1.12, 1.86): k.box((-.36, y, .024), (.66, .052, .008), 'iron', .002, 0); [k.bolt((-.62 + .17 * i, y, .028), (0, 0, 1), .012, 'iron') for i in range(4)]
        k.tube([V(-.09 + .055 * np.cos(t), 1.02 + .055 * np.sin(t), .040) for t in np.arange(12) / 12 * 6.283], .007, 'iron', 6, closed=True, up=(0, 0, 1)); k.box((-.09, 1.075, .026), (.05, .07, .012), 'iron', .003); k.box((-.085, .90, .024), (.05, .10, .010), 'iron', .003); k.box((0, .006, .02), (1.62, .03, .10), 'stone', .006)
    for i in range(3): q = .19 * i; k.box((x - .02, base - .10 - q, F + .28 + .33 * i), (2.2 + .30 * i, .20, .40), 'step', .022, 0); 
    for s in (-1, 1): k.tube([V(x + s * 1.02, .62 + .95, F + .02), V(x + s * 1.02, .62 + .93, F + .22), V(x + s * 1.16, .86, F + 1.02), V(x + s * 1.16, .80, F + 1.10), V(x + s * 1.16, .0, F + 1.10)], .017, 'iron', 7); k.rod((x + s * 1.09, .38, F + .62), (x + s * 1.09, 1.20, F + .62), .013, 'iron', 6)
    # ---- the tower on the ridge
    tx, tz, a = x, F - 1.40, .80
    with k.fine(1.35):
        for i, m in enumerate((R('y', -np.pi / 2), S(1), R('y', np.pi / 2), R('y', np.pi))):
            with k.at(T(tx, 0, tz) @ m @ T(0, 0, a)), k.fine(1. if i < 2 else .5):
                boards(k, 2 * a, 6.05, 11, .172, 'white', lambda y: [(-a + .07, a - .07)], r, 5, .020)
                # the opening: a low wall with a rail, posts, and a pointed arch between them
                k.box((0, 8.33, -.09), (2 * a - .14, .50, .035), 'white', .003, 0); [k.box((q, 8.33, -.068), (.05, .50, .02), 'white', .003, 1) for q in (-.42, 0, .42)]; k.box((0, 8.605, -.08), (2 * a - .10, .055, .13), 'white', .010, 0)
                o = [(-a + .06, 9.72), (-a + .06, 8.98)] + [(q * .97, 8.98 + (y - .0) * .97) for q, y in arch(2 * a - .30, 0, 7)[1:-1]] + [(a - .06, 8.98), (a - .06, 9.72)]; o = [(q, min(y, 9.66)) if 1 < i_ < len(o) - 2 else (q, y) for i_, (q, y) in enumerate(o)]; o = [(q, 8.98 + (y - 8.98) * .56) if 1 < i_ < len(o) - 2 else (q, y) for i_, (q, y) in enumerate(o)]
                with k.at(T(0, 0, -.08)): k.prism(o, .045, 'white', .004, 35, 0)
        with k.at(T(tx, 7.98, tz) @ R('x', -np.pi / 2)): k.trim([(-a, -a), (a, -a), (a, a), (-a, a)], [(.05, -.10), (-.03, -.10), (-.05, -.06), (-.11, -.02), (-.12, .02), (-.19, .04), (-.20, .08), (-.02, .10), (.05, .10)], 'white', True, 30)
        for sx in (-1, 1):
            for sz in (-1, 1): k.box((tx + sx * (a - .07), 7.0, tz + sz * (a - .07)), (.17, 1.9, .17), 'white', .010, 1); k.box((tx + sx * (a - .085), 8.90, tz + sz * (a - .085)), (.155, 1.70, .155), 'white', .022, 1); k.box((tx + sx * (a - .085), 8.98, tz + sz * (a - .085)), (.19, .06, .19), 'white', .012, 1)
        k.box((tx, 8.06, tz), (2 * a - .1, .04, 2 * a - .1), 'grey_wood', .004); k.box((tx, 9.76, tz), (2 * a + .02, .12, 2 * a + .02), 'white', .008); k.box((tx, 9.84, tz), (2 * a + .34, .055, 2 * a + .34), 'white', .012); k.box((tx, 9.876, tz), (2 * a + .52, .024, 2 * a + .52), 'grey_wood', .003)
        # the spire: four sides of small shingles, kicked out at the foot, lead on the edges
        prof = lambda t: (a + .22) * (1 - t) ** 1.0 + .05 * (1 - t) ** 6; H0, H1 = 9.865, 12.35; n = 17; ys = [H0 + (H1 - H0) * (i / n) for i in range(n + 1)]; ws = [max(prof(i / n) * (1 - .10 * np.sin(np.pi * i / n)), .02) for i in range(n + 1)]
        for q in range(4):
            with k.at(T(tx, 0, tz) @ R('y', q * np.pi / 2)), k.fine(1. if q in (0, 3) else .5):
                for i in range(n): seg = max(2, 7 - i // 3); s = np.linspace(-1, 1, seg + 1); j = r.uniform(-.006, .006, seg + 1); k.grid([[V(ws[i] * u, ys[i] + v - .010, ws[i] - .014) for u, v in zip(s, j)], [V((ws[i] + .010) * u, ys[i] + v - .010, ws[i] + .014) for u, v in zip(s, j)], [V(ws[i + 1] * u, ys[i + 1] + .010, ws[i + 1] + .002) for u in s]], 'small', 35, flip=True, grain=0)
                k.tube([V(ws[i] + .004, ys[i] + .008, ws[i] + .004) for i in range(0, n + 1, 2)] + [V(.01, H1 + .01, .01)], .018, 'lead', 5)
        with k.at(T(tx, H1 - .05, tz)): k.lathe([(.0, .34), (.012, .335), (.014, .26), (.050, .235), (.062, .20), (.050, .165), (.022, .15), (.020, .10), (.050, .06), (.062, .0)], 'lead', 12); k.box((0, .66, 0), (.030, .70, .018), 'iron', .004, 1); k.box((0, .80, 0), (.36, .030, .018), 'iron', .004, 0)
        for q in ((-.19, .75), (.19, .75), (0, .97)): 
            with k.at(T(tx + q[0], H1 + q[1], tz)): k.lathe([(.0, .028), (.020, .018), (.028, 0), (.020, -.018), (.0, -.028)], 'iron', 8)
    # ---- the bell: frame, headstock, wheel, rope
    by = 9.42
    with k.fine(1.6):
        for s in (-1, 1):
            q = tx + s * .47; k.box((q, 8.13, tz), (.11, .10, 1.30), 'oak', .008, 2); k.box((q, by - .10, tz), (.10, .09, .40), 'oak', .008, 2); k.box((q, by - .03, tz), (.07, .05, .11), 'iron', .006)
            for g in (-1, 1): p0, p1 = V(q, 8.17, tz + g * .52), V(q, by - .14, tz + g * .10); k.box((p0 + p1) / 2, (.085, .085, np.linalg.norm(p1 - p0)), 'oak', .007, 2, look((0, 0, 0), p1 - p0)); k.bolt(p1 + V(-s * .045, -.05, 0), (-s, 0, 0), .014, 'iron', 'hex')
        k.pivot['bell'] = V(tx, by, tz)
        with k.node('bell'), k.at(T(tx, by, tz)):
            k.rod((-.50, 0, 0), (.50, 0, 0), .020, 'iron', 10); k.prism([(-.36, -.055), (.36, -.055), (.36, .035), (.20, .075), (.12, .150), (-.12, .150), (-.20, .075), (-.36, .035)], .13, 'oak', .010, 50, 0)
            for u in (-.10, .10): k.box((u, .045, 0), (.034, .235, .152), 'iron', .003, 1); k.bolt((u, .165, 0), (0, 1, 0), .012, 'iron', 'hex')
            k.box((-.30, -.01, 0), (.04, .10, .146), 'iron', .003, 1); k.box((.30, -.01, 0), (.04, .10, .146), 'iron', .003, 1)
            k.lathe([(.0, -.055), (.055, -.057), (.075, -.070), (.080, -.095), (.105, -.105), (.150, -.118), (.178, -.140), (.190, -.175), (.196, -.215), (.200, -.222), (.201, -.232), (.202, -.300), (.212, -.370), (.232, -.440), (.262, -.505), (.300, -.560), (.306, -.566), (.309, -.578), (.330, -.605), (.350, -.632), (.353, -.642), (.345, -.652), (.330, -.652), (.306, -.612), (.270, -.555), (.232, -.485), (.205, -.400), (.186, -.300), (.176, -.200), (.140, -.140), (.0, -.125)], 'bronze', 30, 38)
            k.tube([V(0, -.12, 0), V(.004, -.40, .006), V(.006, -.56, .01)], [.012, .013, .018], 'iron', 7); k.to(T(.006, -.60, .012)); k.lathe([(.0, .055), (.030, .040), (.044, .0), (.036, -.035), (.016, -.055), (.014, -.095), (.0, -.10)], 'iron', 12); k._m = T(tx, by, tz)
            # the wheel the rope runs on
            with k.at(T(.40, 0, 0) @ R('y', np.pi / 2)):
                C = [V(.44 * np.cos(t), .44 * np.sin(t), 0) for t in np.arange(24) / 24 * 6.2832]
                for g in (-1, 1): k.tube([q + V(0, 0, g * .022) for q in C], .014, 'oak', 5, closed=True, up=(0, 0, 1))
                k.tube([q * .97 for q in C], .016, 'oak', 5, closed=True, up=(0, 0, 1)); [k.box((.21 * np.cos(t), .21 * np.sin(t), 0), (.44, .034, .026), 'oak', .004, 0, R('z', t)) for t in np.arange(8) / 8 * 6.2832]; k.to(R('x', np.pi / 2)); k.lathe([(.0, .035), (.055, .034), (.060, .028), (.060, -.028), (.055, -.034), (.0, -.035)], 'iron', 12); k._m = T(tx, by, tz)
        k.tube([V(tx + .40, by - .02, tz + .445), V(tx + .40, by - .30, tz + .448), V(tx + .40, 8.6, tz + .44), V(tx + .40, 8.05, tz + .43)], .010, 'rope', 5)
    # a stove pipe at the back, a lightning rod, a board by the door
    with k.at(T(x - 1.7, 0, B + 2.2)): k.tube([V(0, 5.2, 0), V(0, 7.55, 0)], .085, 'tin', 12); k.lathe([(.0, 7.78), (.05, 7.77), (.17, 7.66), (.175, 7.645), (.0, 7.66)], 'tin', 14); [k.rod((.075 * np.cos(t), 7.52, .075 * np.sin(t)), (.10 * np.cos(t), 7.67, .10 * np.sin(t)), .006, 'rusty', 4) for t in (0, 2.1, 4.2)]; k.lathe([(.088, 6.05), (.10, 6.0), (.20, 5.62)], 'lead', 14)
    k.tube([V(tx + .02, 12.95, tz), V(tx + .02, 13.30, tz)], .006, 'iron', 4)
    white = flaky((.78, .765, .71), wood((.50, .46, .41), (.26, .23, .20), grey=.6, crack=.7), .42)
    def splash(C, P, N, ao): d_ = step(1.3, .55, P[:, 1] + .5 * (fbm(P * 2.1, 3) - .5)) * step(.5, .60, P[:, 1]); s_ = step(.50, .80, fbm(P * V(5.5, .35, 5.5) + 2, 3)) * step(.4, .1, np.abs(N[:, 1])) * step(8.5, 2., np.abs(P[:, 1] - 3)); C = mix(C, C * V(.60, .56, .44), d_ * .75); return mix(C, C * V(.66, .62, .54), s_ * .55)
    k.bake('church', 1024, dict(white=white, stone=stone((.52, .50, .46), .45), step=stone((.60, .58, .54), .25, .7), shingle=shingle((.37, .345, .315), moss=.5), small=shingle((.36, .335, .31), .13, .35), slip=wood((.36, .30, .23), (.16, .13, .10), grey=.8), lead=tin((.23, .235, .245), .06), door=flaky((.34, .070, .048), wood((.27, .19, .13), (.12, .08, .055), grey=.4), .30), bronze=brass((.36, .27, .13), (.12, .095, .055), .30, .95), pane=pane(), rope=cloth((.40, .32, .21), 700)), 40, .035, 2.2, splash, 0., YOU, .25)

# ---------------------------------------------------------------- the truck: nose towards -z, wheels on y = 0
def lugs(depth=.007, n=34, w=.17):
    """Tyre: blocks across the tread, thin ribs and a line of moulding on the wall. The axle is the grain."""
    b = rubber((.10, .10, .102), .6)
    def h(g): t = np.arctan2(g.q[:, 1], g.q[:, 0]) / 6.2832 * n; r = np.hypot(g.q[:, 0], g.q[:, 1]); z = g.q[:, 2] / w; f = (t + np.abs(z) * 2.2) % 1.0; tread = step(.945, .965, r / r.max() if len(r) else r); return depth * tread * step(.18, .26, f) * step(.96, .88, f) * step(.02, .05, np.abs(z)) + .0012 * (1 - tread) * step(.4, .6, np.sin(r * 900) * .5 + .5) * step(.55, .6, r / r.max())
    return b[0], lambda g: h(g) + b[1](g)
def fender(k, st, xi, mat):
    """st: along z: (z, bottom, top, outer x, how round the top is). A closed shell on one side; the wheel sits in the arch cut out of it."""
    R_ = []
    for z, yb, yt, xo, c in st:
        c = min(c, (yt - yb) * .98, (xo - xi) * .98); a = np.linspace(0, np.pi / 2, 7); R_.append([V(xi, yb, z), V(xo - .012, yb, z)] + [V(xo, yb + (yt - c - yb) * q, z) for q in (.12, .6)] + [V(xo - c + c * np.cos(t), yt - c + c * np.sin(t), z) for t in a] + [V(xi, yt, z)])
    k.loft(R_, mat, (True, True), 48)
def truck():
    k = Kit(); r = np.random.RandomState(6); both = [S(1), S(-1, 1, 1)]; AX, TR = (-1.62, 1.36), .73; ease = lambda a, b, t: a + (b - a) * t * t * (3 - 2 * t)
    # chassis
    for s in (-1, 1): k.box((s * .40, .50, .05), (.06, .13, 4.5), 'under', .004)
    for z in (-2.0, -.6, .7, 2.2): k.box((0, .50, z), (.80, .08, .07), 'under', .004)
    for z in AX: k.rod((-.66, .36, z), (.66, .36, z), .036 if z < 0 else .045, 'under', 8); [k.tube([V(s * .46, .56 - .10 * (1 - (q / .55) ** 2), z + q) for q in np.linspace(-.55, .55, 7)], .030, 'under', 4, flat=.5) for s in (-1, 1)]
    with k.at(T(0, .36, AX[1])): k.lathe([(.0, .14), (.09, .12), (.145, .05), (.150, 0), (.145, -.05), (.09, -.12), (.0, -.14)], 'under', 12)
    k.tube([V(-.26, .40, -.9), V(-.26, .37, .3), V(-.30, .37, 1.0), V(-.42, .46, 1.36), V(-.46, .40, 1.9), V(-.50, .36, 2.40)], .026, 'rusty', 7); k.rod((-.27, .37, .0), (-.29, .37, .62), .075, 'rusty', 10)
    # wheels
    with k.many([T(s * TR, .36, z) @ R('z', -s * np.pi / 2) for z in AX for s in (-1, 1)] + [T(.05, .86, .62) @ R('x', np.pi / 2 - .10)]), k.fine(1.3):
        k.lathe([(.205, .062), (.215, .078), (.250, .090), (.300, .092), (.335, .084), (.352, .070), (.360, .040), (.362, 0), (.360, -.040), (.352, -.070), (.335, -.084), (.300, -.092), (.250, -.090), (.215, -.078), (.205, -.062)], 'tyre', 30, 60)
        k.lathe([(.0, .050), (.060, .050), (.078, .046), (.100, .028), (.135, .020), (.160, .030), (.178, .034), (.190, .058), (.204, .068), (.212, .070), (.214, .062), (.206, .050)], 'rim', 26, 45); k.lathe([(.206, -.05), (.19, -.03), (.0, -.02)], 'under', 16, 60)
        k.lathe([(.0, .098), (.030, .096), (.055, .088), (.070, .074), (.076, .060), (.078, .048)], 'chrome', 18, 60)
        for a in np.arange(6) / 6 * 6.2832: k.bolt((.098 * np.cos(a), .030, .098 * np.sin(a)), (0, 1, 0), .0095, 'rusty', 'hex')
        for a in np.arange(8) / 8 * 6.2832 + .2:
            with k.at(R('y', a) @ T(.146, .0265, 0) @ R('z', .16) @ R('x', -np.pi / 2)): k.prism([(.016 * np.cos(t), .026 * np.sin(t)) for t in np.arange(8) / 8 * 6.2832], .006, 'hole', 0)
    # front fenders round the wheel, running into the running boards
    st = []; dome = lambda z, c, R_: .36 + np.sqrt(max(R_ * R_ - (z - c) ** 2, 0)) if abs(z - c) < R_ else 0
    top = curve([V(-2.44, .93, 0), V(-2.40, 1.005, 0), V(-2.28, 1.055, 0), V(-2.05, 1.085, 0), V(-1.75, 1.085, 0), V(-1.45, 1.045, 0), V(-1.20, .955, 0), V(-1.00, .820, 0), V(-.85, .665, 0), V(-.70, .520, 0), V(-.56, .455, 0)], 3)
    for z, yt, _ in top: bot = max(.50 if z < -1.2 else .400, dome(z, AX[0], .455)); f = np.clip((z + 2.44) / .22, 0, 1); f = np.sqrt(1 - (1 - f) ** 2); b0 = .93 - (.93 - max(bot, .56)) * f if z < -2.2 else bot; st.append((z, min(b0, yt - .02), yt, .66 + .215 * f, .20 * f + .02))
    for m in both:
        with k.at(m):
            fender(k, st, .47, 'body'); a = np.linspace(-.18, np.pi + .05, 15); k.tube([V(.872, .36 + .458 * np.sin(t), AX[0] - .458 * np.cos(t)) for t in a if .36 + .458 * np.sin(t) > .47], .011, 'body', 5)
            # headlamp: a pod on the nose of the fender, chrome ring, silvered bowl. The lens is a node of its own
            with k.at(T(.655, .895, -2.40) @ R('x', -np.pi / 2)): k.lathe([(.088, .072), (.100, .074), (.110, .066), (.116, .050), (.116, .036), (.110, .030)], 'chrome', 24, 60); k.lathe([(.128, .032), (.134, .020), (.136, -.02), (.130, -.09), (.112, -.17), (.07, -.25), (.0, -.28)], 'body', 22, 60); k.lathe([(.0, .004), (.030, .008), (.056, .024), (.076, .048), (.088, .070)], 'silver', 20, 80); k.lathe([(.0, .046), (.010, .042), (.012, .030), (.008, .006)], 'bulb', 8, 80)
            with k.at(T(.655, 1.105, -2.10) @ R('x', -np.pi / 2)): k.lathe([(.0, .070), (.018, .064), (.027, .048), (.030, .030)], 'amber', 12, 70); k.lathe([(.034, .032), (.036, .020), (.034, -.02), (.024, -.09), (.0, -.14)], 'chrome', 12, 70)
            # rear fender
            top2 = curve([V(.64, .52, 0), V(.74, .66, 0), V(.92, .835, 0), V(1.15, .915, 0), V(1.40, .930, 0), V(1.66, .895, 0), V(1.88, .795, 0), V(2.03, .640, 0), V(2.10, .500, 0)], 2)
            fender(k, [(z, min(max(.44, dome(z, AX[1], .450)), yt - .02), yt, .70 + .185 * min(1, np.sin(np.pi * np.clip((z - .60) / 1.54, 0, 1)) * 2.2), .17) for z, yt, _ in top2], .655, 'body'); k.tube([V(.884, .36 + .452 * np.sin(t), AX[1] - .452 * np.cos(t)) for t in np.linspace(.18, np.pi - .18, 13)], .011, 'body', 5)
            # running board with its rubber ribs
            k.box((.765, .425, -.02), (.25, .045, 1.36), 'body', .012, 2); [k.box((.69 + .035 * i, .450, -.02), (.014, .008, 1.26), 'tyre_plain', .003, 2) for i in range(5)]; k.box((.64, .46, -.02), (.03, .14, 1.36), 'under', .004)
            # door: the gap round it, the hinges, handle
            X = lambda y: .803 + .030 * np.sin(np.pi * np.clip((y - .50) / .80, 0, 1)) - .002; D = [(-.70, 1.255), (-.74, .95), (-.72, .60), (-.66, .535), (.14, .535), (.22, .60), (.235, .95), (.235, 1.255)]; k.tube([V(X(y), y, z) for z, y in np.concatenate([np.linspace(D[i], D[i + 1], 5)[:-1] for i in range(len(D) - 1)] + [[D[-1]]])], .0055, 'hole', 5)
            for y in (.68, 1.12): k.box((X(y) + .008, y, -.748), (.022, .07, .035), 'body', .006, 1); k.rod((X(y) + .017, y - .042, -.735), (X(y) + .017, y + .042, -.735), .008, 'body', 6)
            k.box((X(1.13) + .010, 1.13, .13), (.020, .032, .055), 'chrome', .007, 2); k.tube([V(X(1.13) + .022, 1.13, .13), V(X(1.13) + .040, 1.132, .11), V(X(1.13) + .040, 1.128, .035), V(X(1.13) + .030, 1.120, .010)], [.010, .0095, .0085, .006], 'chrome', 6, flat=.7)
            k.tube([V(X(1.0) + .001, 1.0, z) for z in (-.90, -.45, 0, .30)], .008, 'chrome', 5, flat=.6)
            # mirror on its arm
            k.tube(curve([V(.80, 1.22, -.80), V(.93, 1.27, -.86), V(1.00, 1.36, -.84), V(1.00, 1.42, -.80)], 2), .0075, 'chrome', 5)
            with k.at(look((1.00, 1.46, -.775), (-.18, .02, 1))): k.to(R('x', np.pi / 2)); k.lathe([(.0, .012), (.058, .012), (.062, .016), (.069, .014), (.070, .004), (.055, -.018), (.0, -.030)], 'mirror', 18, 40)
            # tail lamp, stake pockets, side of the bed: two pressed panels
            k.box((.665, .84, 1.42), (.035, .40, 1.90), 'body', .008, 2); k.rod((.672, 1.045, .47), (.672, 1.045, 2.37), .026, 'body', 9)
            for z in (.62, 1.42, 2.24): k.box((.695, .83, z), (.040, .40, .075), 'body', .010, 1)
            for z in (1.02, 1.83): k.box((.688, .95, z), (.012, .035, .60), 'body', .005, 2); k.box((.688, .78, z), (.012, .035, .60), 'body', .005, 2)
            k.box((.70, .74, 2.40), (.07, .035, .06), 'body', .008)
            with k.at(T(.735, .80, 2.415) @ R('x', np.pi / 2)): k.lathe([(.0, .040), (.026, .036), (.040, .022), (.044, .008)], 'red', 14, 60); k.lathe([(.044, .014), (.052, .012), (.054, .0), (.050, -.02), (.030, -.05), (.0, -.055)], 'chrome', 14, 60)
    # bonnet, its nose, the crease, louvres in the sides
    B = []
    for z, w, yb, yt, c in ((-2.40, .30, .80, 1.02, .10), (-2.385, .385, .74, 1.075, .13), (-2.34, .445, .68, 1.115, .16), (-2.24, .485, .62, 1.150, .18), (-2.0, .515, .60, 1.180, .19), (-1.5, .555, .60, 1.215, .19), (-1.1, .590, .60, 1.240, .18), (-.93, .605, .60, 1.250, .17)):
        a = np.linspace(0, np.pi / 2, 6); B.append([V(-w, yb, z), V(w, yb, z), V(w + .012, (yb + yt) / 2, z)] + [V(w - c + c * np.cos(t), yt - .035 - c + c * np.sin(t), z) for t in a] + [V(w * .32, yt - .006, z), V(0, yt, z), V(-w * .32, yt - .006, z)] + [V(-w + c - c * np.sin(t), yt - .035 - c + c * np.cos(t), z) for t in a] + [V(-w - .012, (yb + yt) / 2, z)])
    k.loft(B, 'body', (True, True), 40); k.tube([V(0, y + .003, z) for z, y in ((-2.402, .98), (-2.392, 1.070), (-2.34, 1.118), (-2.24, 1.153), (-2.0, 1.183), (-1.5, 1.218), (-1.1, 1.243), (-.94, 1.252))], .010, 'chrome', 5, flat=.8)
    k.tube(curve([V(0, 1.150, -2.33), V(0, 1.185, -2.36), V(0, 1.195, -2.30), V(0, 1.190, -2.16), V(0, 1.178, -2.02)], 2), [.006, .010, .016, .020, .020, .018, .014, .010, .004], 'chrome', 7, flat=.6)
    for s in (-1, 1):
        k.tube([V(s * w_, y, z) for w_, y, z in ((.497, 1.02, -2.20), (.524, 1.04, -2.0), (.565, 1.06, -1.5), (.600, 1.075, -1.1), (.615, 1.08, -.95))], .005, 'hole', 4)
        for i in range(5): k.box((s * (.600 + .008 * i), .955, -1.34 + .055 * i), (.014, .10, .030), 'body', .006, 1)
    # grille: five bars with a bow in them, two uprights, dark behind
    k.box((0, .72, -2.28), (.94, .36, .06), 'hole', .01)
    for i in range(5): y = .585 + .072 * i; q = .555 - .020 * abs(i - 1.5); k.tube([V(x, y, -2.345 - .085 * (1 - (x / .62) ** 2)) for x in np.linspace(-q, q, 9)], .019, 'chrome', 6, flat=.62)
    for x in (-.26, .26): k.box((x, .73, -2.405), (.018, .34, .014), 'chrome', .004, 1)
    k.box((0, .515, -2.30), (1.10, .06, .22), 'body', .02, 0)
    # bumpers, plates
    k.loft([[V(x, .43 + y, -2.52 - .045 * (1 - (x / .86) ** 2) + zz + .10 * (abs(x) / .86) ** 6) for y, zz in ((-.075, .02), (-.060, -.002), (-.015, .006), (.015, .006), (.060, -.002), (.075, .02), (.065, .032), (-.065, .032))] for x in np.linspace(-.86, .86, 13)], 'chrome', (True, True), 40)
    for s in (-1, 1): k.box((s * .40, .45, -2.38), (.05, .07, .26), 'under', .005); k.loft([[V(s * .33 + u * f, .435 + v, -2.575 + w_) for u, w_ in ((-.028, .03), (-.022, -.006), (0, -.018), (.022, -.006), (.028, .03))] for v, f in ((-.105, .55), (-.075, 1), (.075, 1), (.105, .55))], 'chrome', (True, True), 50)
    k.box((.0, .43, 2.50), (1.56, .12, .05), 'chrome', .012, 0); [k.box((s * .38, .45, 2.42), (.05, .06, .14), 'under', .005) for s in (-1, 1)]
    for at_, f in ((V(0, .455, -2.602), -1), (V(-.52, .66, 2.440), 1)): k.box(at_, (.34, .115, .008), 'plate', .002, 0); [k.bolt(at_ + V(s * .14, 0, f * .004), (0, 0, f), .006, 'rusty') for s in (-1, 1)]; [k.box(at_ + V(-.105 + .035 * i + (.03 if i > 3 else 0), 0, f * .0045), (.020 if (i * 7) % 3 else .010, .070, .003), 'hole', 0, 1) for i in range(6)]
    # cab: the lower half, then posts, roof and back wall, so that the windows are real openings
    P = []
    for z, w in ((-.96, .700), (-.93, .765), (-.86, .797), (-.60, .803), (0, .803), (.30, .803), (.38, .785), (.43, .735)): P.append([V(-w + .03, .47, z), V(w - .03, .47, z)] + [V(w + .030 * np.sin(np.pi * q), .50 + .76 * q, z) for q in np.linspace(0, 1, 7)] + [V(w - .035, 1.285, z), V(-w + .035, 1.285, z)] + [V(-w - .030 * np.sin(np.pi * q), .50 + .76 * q, z) for q in np.linspace(1, 0, 7)])
    k.loft(P, 'body', (True, True), 40); k.box((0, 1.283, -.22), (1.42, .010, 1.16), 'hole', 0)
    rr = lambda w, z0, z1, c, y: [V(cx + c * np.cos(t), y, cz + c * np.sin(t)) for cx, cz, t0 in ((w - c, z1 - c, 0), (-w + c, z1 - c, np.pi / 2), (-w + c, z0 + c, np.pi), (w - c, z0 + c, 1.5 * np.pi)) for t in np.linspace(t0, t0 + np.pi / 2, 5)]
    k.loft([rr(.655, -.445, .375, .10, 1.655), rr(.700, -.500, .425, .13, 1.665), rr(.705, -.505, .430, .14, 1.690), rr(.690, -.480, .420, .16, 1.745), rr(.640, -.420, .370, .19, 1.790), rr(.540, -.310, .270, .20, 1.818), rr(.34, -.16, .12, .14, 1.832), rr(.10, -.06, .02, .03, 1.836)], 'body', (True, True), 45)
    k.tube([q * V(1.010, 1, 1) + V(0, 0, 0) for q in rr(.700, -.502, .432, .13, 1.672)], .010, 'body', 5, closed=True)
    for m in both:
        with k.at(m):
            k.loft([[V(x, y, z) for x, z in q] for y, q in ((1.27, [(.795, -.865), (.795, -.795), (.735, -.800), (.715, -.875)]), (1.67, [(.695, -.485), (.695, -.415), (.640, -.420), (.620, -.490)]))], 'body', (True, True), 30)                       # windscreen post
            k.loft([[V(x, y, z) for x, z in q] for y, q in ((1.27, [(.800, .225), (.800, .33), (.72, .425), (.42, .432), (.42, .395), (.70, .385), (.745, .225)]), (1.67, [(.695, .225), (.695, .32), (.64, .415), (.42, .418), (.42, .385), (.62, .375), (.655, .225)]))], 'body', (True, True), 30)     # back corner
            k.tube([V(.79, 1.275, -.56), V(.715, 1.66, -.415)], .009, 'chrome', 5); k.tube([V(.800, 1.272, -.80), V(.800, 1.272, .23)], .010, 'tyre_plain', 5)                                                                                # quarter light, sill rubber
            k.tube([V(.71, 1.285, -.905), V(.655, 1.63, -.545)], .012, 'tyre_plain', 5)
    for y, h in ((1.30, .06), (1.63, .06)): k.box((0, y, .415), (.86, h, .034), 'body', .006, 0)
    k.box((0, 1.285, -.905), (1.44, .035, .05), 'body', .010, 0); k.tube([V(0, 1.285, -.925), V(0, 1.655, -.540)], .014, 'chrome', 5); k.tube([V(-.71, 1.292, -.912), V(0, 1.292, -.935), V(.71, 1.292, -.912)], .011, 'tyre_plain', 5); k.tube([V(-.655, 1.642, -.545), V(.655, 1.642, -.545)], .011, 'tyre_plain', 5)
    for s in (-1, 1): k.tube([V(s * .22, 1.275, -.945), V(s * .24, 1.30, -.945), V(s * (.24 + .16), 1.40, -.842), V(s * (.24 + .28), 1.455, -.785)], [.010, .006, .0045, .004], 'hole', 5); k.tube([V(s * (.24 + .02), 1.335, -.905), V(s * (.24 + .28), 1.455, -.778)], .006, 'tyre_plain', 4)
    # inside: dash with its dials, the wheel, the seat, a parcel shelf
    k.box((0, 1.31, -.76), (1.36, .12, .20), 'dash', .03, 0); k.tube([V(.36, 1.24, -.70), V(.36, 1.385, -.50)], .017, 'hole', 7)
    with k.at(look((.36, 1.405, -.475), (0, .45, 1))): k.tube([V(.20 * np.cos(t), .20 * np.sin(t), 0) for t in np.arange(22) / 22 * 6.2832], .012, 'dash', 6, closed=True, up=(0, 0, 1)); [k.box((.10 * np.cos(t), .10 * np.sin(t), -.006), (.20, .018, .008), 'chrome', .002, 0, R('z', t)) for t in (.3, np.pi - .3, 1.5 * np.pi)]; k.to(R('x', np.pi / 2)); k.lathe([(.0, .016), (.03, .012), (.034, -.01)], 'dash', 12)
    for s in (-.34, .34): k.box((s, 1.36, .28), (.66, .36, .13), 'leather', .045, 0, R('x', -.10)); [k.tube([V(s + q, 1.20, .205), V(s + q, 1.36, .213), V(s + q, 1.52, .222)], .005, 'hole', 4) for q in (-.2, -.07, .07, .2)]
    # the bed: boards, front and tailgate with a pressed panel and chains
    for i in range(7): k.box((-.555 + .185 * i, .672 + r.uniform(-.004, .004), 1.42), (.176, .026, 1.90), 'boards', .004, 2)
    for i in range(6): k.box((-.4625 + .185 * i, .684, 1.42), (.018, .010, 1.90), 'rusty', .002, 2)
    k.box((0, .86, .475), (1.32, .40, .035), 'body', .006, 0); k.box((0, .86, 2.375), (1.30, .40, .038), 'body', .008, 0); k.trim([(-.54, .74), (.54, .74), (.54, .98), (-.54, .98)], [(-.012, 2.390), (-.004, 2.402), (.008, 2.402), (.016, 2.390)], 'body', True); k.rod((-.65, 1.055, 2.375), (.65, 1.055, 2.375), .018, 'body', 8)
    for s in (-1, 1): k.tube(sagging(V(s * .655, 1.03, 2.05), V(s * .60, .985, 2.352), 7, .05), .007, 'rusty', 4)
    # what she carries: two bales, a churn, a spade, a sack
    with k.node('load'):
        bale(k, V(-.27, .90, 1.02), 1.53, r); bale(k, V(-.24, .90, 1.60), 1.62, r)
        with k.at(T(.36, .685, 2.02)): k.lathe([(.0, .610), (.070, .608), (.088, .598), (.092, .580), (.080, .575), (.078, .530), (.092, .500), (.150, .420), (.158, .390), (.160, .380), (.158, .370), (.158, .06), (.162, .05), (.162, .02), (.152, .0), (.0, .0)], 'tin', 20, 45); [k.tube(curve([V(s * .10, .50, 0), V(s * .155, .52, 0), V(s * .180, .47, 0), V(s * .150, .42, 0)], 2), .008, 'tin', 5) for s in (-1, 1)]
        k.tube([V(.28, .72, .62), V(.50, .95, 1.4), V(.54, 1.12, 2.0)], .016, 'handle', 6); k.box((.262, .70, .56), (.20, .02, .28), 'rusty', .004, 2, R('x', -.28))
    # what you see through, and what shines
    q4 = lambda a, b, c, d: k.add([a, b, c, d], [(0, 1, 2), (0, 2, 3)], 'pane', 30)
    with k.node('glass'):
        for s in (-1, 1):
            m = [V(s * .70, 1.295, -.905), V(s * .012, 1.295, -.920), V(s * .012, 1.645, -.545), V(s * .645, 1.645, -.540)]; q4(*(m if s > 0 else m[::-1])); m = [V(s * .782, 1.275, -.79), V(s * .782, 1.275, .225), V(s * .690, 1.665, .225), V(s * .690, 1.665, -.42)]; q4(*(m[::-1] if s > 0 else m))
        q4(V(-.42, 1.325, .405), V(.42, 1.325, .405), V(.42, 1.605, .400), V(-.42, 1.605, .400))
    with k.node('lens'):
        for s in (-1, 1):
            with k.at(T(s * .655, .895, -2.40) @ R('x', -np.pi / 2)): k.lathe([(.0, .100), (.030, .097), (.058, .089), (.078, .079), (.090, .069)], 'pane', 24, 80)
    def mud(C, P, N, ao): d_ = step(.85, .30, P[:, 1] + .35 * (fbm(P * 5, 4) - .5)) * (.55 + .45 * step(.4, .6, fbm(P * 26, 3))); dust = .16 * clamp(N[:, 1], 0, 1) * step(.35, .65, fbm(P * 3.5, 3)); return mix(mix(C, (.34, .27, .195), clamp(d_ * .72, 0, 1)), (.42, .36, .28), dust)
    k.bake('truck', 1024, dict(body=paint((.235, .365, .345), .42, (.36, .34, .32), .75, .30, .35, .9), under=iron((.13, .12, .115), .6), tyre=lugs(), tyre_plain=rubber((.11, .11, .112), .4), rim=paint((.66, .62, .52), .40, rust=.8, gloss=.4), hole=flat((.035, .034, .034), .7, 0, .3), chrome=chrome(.16), silver=flat((.80, .80, .78), .16, 1., .3), bulb=flat((.75, .72, .62), .1, 0, .2), mirror=chrome(.15), amber=flat((.62, .30, .06), .2, 0, .5), red=flat((.50, .045, .035), .18, 0, .5), plate=paint((.74, .70, .58), .35, gloss=.45), dash=paint((.20, .27, .255), .3, gloss=.35), leather=flat((.27, .165, .105), .55, 0, 1., .4, .0015), boards=wood((.47, .39, .30), (.24, .19, .15), grey=.6, crack=.9), hay=hay(), handle=wood((.52, .41, .28), (.32, .24, .16)), pane=flat((.3, .3, .3), .1)), 44, .012, .9, mud, 0., keep=('glass', 'lens'))
def sagging(a, b, n, drop): t = np.linspace(0, 1, n)[:, None]; return a + (b - a) * t - V(0, 1, 0) * 4 * drop * t * (1 - t)
def hay():
    def f(g): p = _o(g); return fbm(p * V(18, 150, 150), 3) * .5 + fbm(p * V(150, 22, 150) + 5, 3) * .5
    def c(g): a = f(g); C = mix(np.tile((.30, .235, .12), (len(a), 1)), (.74, .62, .36), step(.30, .70, a)); C = C * (.8 + .4 * fbm(_o(g) * 7, 3))[:, None]; C, r = _grime(g, C, np.full(len(a), .93), .8); return C, r, np.zeros(len(a))
    return c, lambda g: .012 * f(g)
def bale(k, at, yaw, r):
    with k.at(T(*at) @ R('y', yaw)):
        n, m = 9, 5; P = []
        for x in np.linspace(-.45, .45, n):
            ring = []; pinch = .012 * sum(np.exp(-((x - q) / .03) ** 2) for q in (-.2, .2)); e = 1 - .05 * step(.38, .45, abs(x))
            for (a, b), (c, d) in zip(((.23, -.19), (.23, .19), (-.23, .19), (-.23, -.19)), ((.23, .19), (-.23, .19), (-.23, -.19), (.23, -.19))): ring += [V(x, (b + (d - b) * t) * e - np.sign(b + (d - b) * t) * pinch + r.uniform(-.008, .008), (a + (c - a) * t) * e + r.uniform(-.008, .008)) for t in np.arange(m) / m]
            P.append(ring)
        k.loft(P, 'hay', (True, True), 60); [k.tube([V(x, y, z) for y, z in ((.184, .222), (.184, -.222), (-.184, -.222), (-.184, .222))], .004, 'handle', 4, closed=True, up=(1, 0, 0)) for x in (-.2, .2)]

# ---------------------------------------------------------------- the churchyard: fence, gate, climbing frame, graves
def lay(x, z):
    import build_field_models as F; return F.lay(np.array([[float(x)]]), np.array([[float(z)]]))[0, 0]
def rails(k, runs, r_mat='rail', post='post'):
    """Split posts with two rails nailed on, the same places as the birds know them. A few kinds of each, used again and again."""
    posts, bars, heads = [], [], []
    for a, b, seed in runs:
        r = np.random.RandomState(seed); a, b = V(*a), V(*b); L = np.linalg.norm(b - a); n = int(L / 2.2); f = (b - a) / L; yaw = np.arctan2(f[0], f[2])
        for i in range(n + 1): p = a + f * L * i / n; H = 1.15 + r.uniform(-.06, .08); posts.append((p, H, yaw + r.uniform(-.1, .1)))
        for i in range(n):
            p, q = a + f * L * i / n, a + f * L * (i + 1) / n
            for y in (.45, .92): bars.append(((p + q) / 2 + V(0, y + r.uniform(-.03, .03), 0), L / n, yaw))
    c = np.random.RandomState(9); kinds = 5; pk = [[] for _ in range(kinds)]; bk = [[] for _ in range(kinds)]
    for i, (p, H, y) in enumerate(posts): pk[i % kinds].append(T(*p) @ R('y', y + np.pi * c.randint(2)) @ R('x', c.uniform(-.03, .03)) @ S(1, H / 1.15, 1))
    for i, (m, L, y) in enumerate(bars): bk[c.randint(kinds)].append(T(*m) @ R('y', y + np.pi * c.randint(2)) @ R('x', c.uniform(-.006, .006)) @ S(1, 1, L / 2.2))
    for j in range(kinds):
        r = np.random.RandomState(40 + j)
        with k.many(pk[j]): k.loft([[V(.052 * u * w * r.uniform(.9, 1.08), y, .058 * v * w * r.uniform(.9, 1.08)) for u, v in ((1, .35), (.55, 1), (-.6, .95), (-1, .2), (-.8, -.8), (.3, -1.05), (1, -.55))] for y, w in ((-.10, 1.15), (.30, 1.05), (.75, 1), (1.10, .96), (1.15, .72))], post, (False, True), 45, grain=1)
        with k.many(bk[j]):
            k.loft([[V(.0175 * u * r.uniform(.85, 1.1), v * .050 * (1 + .10 * np.sin(z * 3 + j)) + .010 * np.sin(z * 1.7 + j * 2), z) for u, v in ((1, -.85), (1, .85), (.4, 1), (-.8, 1), (-1, .7), (-1, -.9), (.2, -1.02))] for z in (-1.12, -.62, -.05, .55, 1.12)], r_mat, (True, True), 45, grain=2)
def yard():
    k = Kit(); r = np.random.RandomState(12); rails(k, [((-31, 0, -21.6), (-3.9, 0, -21.6), 1), ((-.5, 0, -21.6), (6.6, 0, -21.6), 2), ((6.6, 0, -21.6), (6.6, 0, 14), 3), ((6.6, 0, -21.6), (32, 0, -21.6), 4)])
    for x in (-3.9, -.5): k.box((x, .74, -21.6), (.19, 1.62, .19), 'post', .02, 1); k.box((x, 1.57, -21.6), (.235, .045, .235), 'post', .015, 0)
    # a field gate, standing open into the field
    with k.at(T(-3.80, .12, -21.55) @ R('y', -1.92)):
        for y in (.0, .22, .44, .68, .98): k.box((1.55, y + .10, 0), (3.0, .085, .026), 'rail', .006, 0)
        for x in (.06, 1.55, 3.03): k.box((x, .59, .022), (.09, 1.14, .030), 'rail', .006, 1)
        a, b = V(.10, .14, -.022), V(2.98, 1.05, -.022); k.box((a + b) / 2, (np.linalg.norm(b - a), .075, .022), 'rail', .006, 0, R('z', np.arctan2(b[1] - a[1], b[0] - a[0])))
        for y in (.18, 1.0): k.box((.16, y, .040), (.42, .038, .008), 'rusty', .002, 0); [k.bolt((.06 + .12 * i, y, .045), (0, 0, 1), .009, 'rusty') for i in range(3)]; k.rod((-.05, y - .05, .04), (-.05, y + .05, .04), .014, 'rusty', 8)
        k.box((3.04, .62, -.02), (.05, .16, .016), 'rusty', .004)
    # the climbing frame, four by four by four, narrower at the top: painted pipe with clamps
    c, u = V(10.4, 0, -6.6), 1.05; X = lambda i, j, l: c + V((i - 1.5) * u * (1 - .10 * j), j * .78, (l - 1.5) * u * (1 - .10 * j)); lv = lambda i, l: 4 if i in (1, 2) and l in (1, 2) else 3
    with k.fine(.8):
        for i in range(4):
            for l in range(4):
                top = lv(i, l); k.tube([X(i, 0, l) - V(0, .05, 0)] + [X(i, j, l) for j in range(1, top + 1)], .0215, ('red', 'yellow', 'blue')[(i + l) % 3], 7, True, 70)
                for j in range(1, 5):
                    if j <= top: k.box(X(i, j, l), (.060, .052, .060), 'clamp', .010)
                    for di, dl in ((1, 0), (0, 1)):
                        if i + di < 4 and l + dl < 4 and j <= min(top, lv(i + di, l + dl)): a, b = X(i, j, l), X(i + di, j, l + dl); m = (a + b) / 2 - V(0, r.uniform(.002, .012), 0); k.tube([a, m, b], .0205, ('blue', 'red', 'yellow')[(j + di) % 3], 6, False, 70)
    # graves, leaning, away from where birds stand
    G = perches('GROUND'); far = lambda x, z, d: np.hypot(G[:, 0] - x, G[:, 2] - z).min() > d
    def slab(x, z, h, w, kind, tilt):
        with k.at(T(x, 0, z) @ R('y', tilt[0]) @ R('x', tilt[1]) @ R('z', tilt[2])):
            a = np.linspace(0, np.pi, 9)
            if kind == 0: P = [(-w / 2, -.15), (w / 2, -.15), (w / 2, h - w / 2)] + [(w / 2 * np.cos(t), h - w / 2 + w / 2 * np.sin(t)) for t in a[1:-1]] + [(-w / 2, h - w / 2)]
            elif kind == 1: P = [(-w / 2, -.15), (w / 2, -.15), (w / 2, h - .16), (w * .36, h - .12)] + [(w * .30 * np.cos(t), h - .13 + .13 * np.sin(t)) for t in a] + [(-w * .36, h - .12), (-w / 2, h - .16)]
            else: P = [(-w / 2, -.15), (w / 2, -.15), (w / 2, h * .82), (0, h), (-w / 2, h * .82)]
            k.prism(P, .085, 'grave', .010, 35, 1); k.box((0, .02, 0), (w + .16, .16, .22), 'grave', .02, 0)
            for i in range(6): k.box((0, h * .74 - .050 * i - .02 * (i > 1), .0425), (w * (.34, .56, .30, .50, .44, .24)[i], .014 if i == 1 else .008, .003), 'cut', .0008, 0)
    for x, z, kd in ((13.6, -17.6, 0), (15.0, -18.4, 1), (12.4, -15.2, 2), (14.6, -14.4, 0), (13.2, -11.9, 1), (15.2, -2.6, 0), (17.6, -1.6, 2), (13.4, -1.0, 1), (19.8, -2.4, 0), (24.6, -3.0, 1), (16.4, 1.2, 0), (21.6, .8, 1), (10.6, -18.8, 0)):
        for _ in range(60):
            if far(x, z, .42): break
            x, z = x + r.uniform(-.3, .3), z + r.uniform(-.3, .3)
        slab(x, z, r.uniform(.62, 1.0), r.uniform(.46, .62), kd, (-1.1 + r.uniform(-.25, .25), r.uniform(-.12, .05), r.uniform(-.10, .10)))
    with k.at(T(18.2, 0, 1.6) @ R('y', -1.0) @ R('z', .05)): k.box((0, .10, 0), (.80, .24, .50), 'grave', .02); k.box((0, .30, 0), (.56, .20, .36), 'grave', .02); k.prism([(-.075, .38), (.075, .38), (.065, .92), (.26, .92), (.26, 1.05), (.065, 1.05), (.065, 1.30), (-.065, 1.30), (-.065, 1.05), (-.26, 1.05), (-.26, .92), (-.065, .92)], .12, 'grave', .012, 35, 1)
    k.bake('yard', 1024, dict(rail=wood((.60, .55, .47), (.30, .26, .21), grey=.55, crack=1.), post=wood((.56, .50, .42), (.27, .23, .185), grey=.55, crack=1.), red=paint((.47, .16, .12), .75, rust=1., fade=.7), yellow=paint((.58, .47, .19), .75, rust=1., fade=.6), blue=paint((.19, .29, .37), .75, rust=1., fade=.7), clamp=iron((.16, .15, .145), .7), grave=stone((.55, .54, .50), .75, .5), cut=flat((.20, .195, .18), .95)), 32, .018, 1.2, None, 0., YOU, .4)

# ---------------------------------------------------------------- across the lane: the farmhouse with one lit window, the barn, their trees
def farm():
    k = Kit(); r = np.random.RandomState(7)
    def box_house(x, z, w, d, h, rise, wall, roof, n, over=.4):
        """Ridge along x. The same outline as before, so that the ridge is where the birds sit."""
        e = h + rise; sl = np.hypot(d / 2 + over, rise + .1); k.box((x, h / 2, z), (w, h, d), wall, .02, 1)
        for s in (-1, 1): k.loft([[V(x + s * (w / 2 - .03) + q, h - .02, z - d / 2 + .02), V(x + s * (w / 2 - .03) + q, h - .02, z + d / 2 - .02), V(x + s * (w / 2 - .03) + q, e - .08, z)] for q in (-.03, .03)], wall, (True, True), 30, grain=1)
        for s in (-1, 1):
            up = V(0, rise + .1, -s * (d / 2 + over)); m = slope(V(x, h - .1, z + s * (d / 2 + over)), up, V(0, d / 2 + over, s * (rise + .1)))
            with k.at(m @ (S(1) if s > 0 else S(1)) @ T(-(w + .8) / 2, 0, -.02)), k.fine(1. if s > 0 else .3): courses(k, w + .8, sl, n, roof, r, 14 if s > 0 else 2, .035, .012)
        k.rod((x - w / 2 - .42, e - .045, z), (x + w / 2 + .42, e - .045, z), .075, 'ridge', 7)
        for s in (-1, 1): [k.tube([V(x + s * (w / 2 + .40), h - .14, z + g * (d / 2 + over)), V(x + s * (w / 2 + .40), e - .06, z)], .075, 'trimw', 4, True, 30) for g in (-1, 1)]
        k.loft([[V(q, h - .12 + .07 * np.sin(t), z + d / 2 + over + .04 + .07 * np.cos(t)) for t in np.linspace(np.pi, 2 * np.pi, 6)] + [V(q, h - .12, z + d / 2 + over + .02)] for q in (x - w / 2 - .4, x + w / 2 + .4)], 'pipe', (True, True), 60)
    hx, hz, F = -15., -49., -45.; box_house(hx, hz, 12, 8, 5.4, 3.0, 'render', 'slate', 22)
    for i, dx in enumerate((-4, -1.4, 1.4, 4)):
        for cy, wh, lit in ((4.1, 1.3, 0), (1.7, 1.5, i == 2)):
            if cy < 2 and i == 1: continue
            X = hx + dx; k.box((X, cy, F - .02), (1.0, wh, .06), 'pane', 0, 1) if not lit else None
            with k.at(T(X, cy - wh / 2, F)): k.trim([(-.5, 0), (-.5, wh), (.5, wh), (.5, 0)][::1], [(-.05, -.02), (-.05, .05), (.09, .05), (.09, -.02)], 'trimw', False); k.box((0, -.05, .07), (1.28, .09, .20), 'sill', .015, 0); k.box((0, wh / 2, .035), (1.0, .055, .05), 'trimw', .005, 0); k.box((0, wh / 2, .030), (.035, wh, .04), 'trimw', .005, 1); [k.box((0, wh * q, .025), (1.0, .025, .03), 'trimw', .004, 0) for q in (.25, .75)]
            if cy > 2 or i in (0, 3): [k.box((X + s * .86, cy, F + .025), (.46, wh, .035), 'shut', .006, 1) for s in (-1, 1)]; [k.box((X + s * .86, cy - wh / 2 + .09 + q * (wh - .18), F + .045), (.40, .030, .014), 'shut', .003, 0) for s in (-1, 1) for q in np.linspace(0, 1, 11)]
    k.box((hx - 1.4, 1.05, F + .02), (.95, 2.1, .06), 'fdoor', .006, 1)
    k.box((hx - 1.4, .06, F + .55), (1.9, .14, 1.2), 'sill', .02, 0); [k.rod((hx - 1.4 + s * .80, .1, F + 1.0), (hx - 1.4 + s * .80, 2.35, F + 1.0), .055, 'trimw', 8) for s in (-1, 1)]
    k.loft([[V(q, 2.38, F + 1.25), V(q, 2.30, F + 1.25), V(q, 2.30, F), V(q, 2.95, F)] for q in (hx - 2.45, hx - .35)], 'slate', (True, True), 30, grain=0)
    for dx in (-5.2, 5.2):
        k.box((hx + dx, 9.0, hz), (.9, 2.3, .8), 'brick', .02, 1); k.box((hx + dx, 10.12, hz), (1.04, .10, .94), 'brick', .02, 0); k.box((hx + dx, 9.90, hz), (.98, .08, .88), 'brick', .02, 0)
        for q in (-.2, .2):
            with k.at(T(hx + dx + q, 10.15, hz)): k.lathe([(.085, .48), (.12, .48), (.125, .42), (.105, .38), (.125, .02), (.14, .0)], 'pot', 10)
    k.tube([V(hx + 5.85, 5.2, F + .12), V(hx + 5.85, .2, F + .12)], .05, 'pipe', 7); ivy(k, V(hx - 6.0, 0, F + .05), 3.4, 4.6, r)
    # the barn: upright boards, a sliding door on a rail, a loading hatch, rusty iron on the roof
    bx, bz, BF = 12., -56., -50.5; box_house(bx, bz, 20, 11, 6.2, 4.2, 'boardback', 'iron_roof', 5)
    for x0 in np.arange(bx - 10, bx + 9.99, .62):
        w_ = .62; k.box((x0 + w_ / 2, 3.12, BF + .02), (w_ - .012, 6.2 + r.uniform(-.05, .02), .05), 'barnred', .008, 1)
        k.box((x0, 3.12, BF + .055), (.07, 6.2, .025), 'barnred', .005, 1) if r.rand() < .85 else None
    for s in (-1, 1):
        for q in np.arange(-5.2, 5.3, .8): hh = 6.2 + max(0, 4.0 * (1 - abs(q) / 5.5)); k.box((bx + s * 10.02, hh / 2, bz + q), (.05, hh, .78), 'barnred', .008, 1)
    k.box((9, 2.35, BF + .13), (4.4, 4.6, .07), 'bdoor', .01, 1); [k.box((9 + q, 2.35, BF + .18), (.16, 4.6, .04), 'bdoor', .01, 1) for q in (-2.12, 0, 2.12)]; [k.box((9, q, BF + .18), (4.4, .16, .04), 'bdoor', .01, 0) for q in (.15, 2.35, 4.55)]; [k.box((9 + g * 1.06, 1.25 + j * 2.2, BF + .18), (.13, 2.95, .035), 'bdoor', .008, 1, R('z', g * (1 if j else -1) * .78)) for g in (-1, 1) for j in (0, 1)]
    k.box((11, 4.78, BF + .16), (9.2, .10, .10), 'rusty', .01, 0); k.box((16.6, 5.1, BF + .06), (1.5, 1.6, .05), 'hole', .005); k.box((15.4, 5.1, BF + .30), (.06, 1.6, 1.2), 'bdoor', .008, 1, R('y', .4)); k.box((16.6, 6.0, BF + .55), (.16, .16, 1.3), 'rail', .01, 2)
    # what stands about: a water tank on legs, bales, a trough, a cart wheel
    with k.at(T(23.4, 0, -51.5)): [k.rod((a * .8, 0, b * .8), (a * .65, 3.0, b * .65), .07, 'rail', 6) for a in (-1, 1) for b in (-1, 1)]; k.lathe([(.0, 5.6), (.5, 5.45), (1.25, 5.0), (1.22, 4.98), (1.15, 4.96), (1.15, 4.4), (1.19, 4.38), (1.15, 4.34), (1.15, 3.7), (1.19, 3.68), (1.15, 3.64), (1.15, 3.05), (.0, 3.05)], 'iron_roof', 20, 35)
    for q, y, a in ((4.2, .30, .1), (4.6, .30, .5), (4.4, .88, -.2), (2.9, .3, .3)): k.box((q + r.uniform(-.1, .1), y, BF + 1.6 + r.uniform(-.3, .3)), (1.2, .58, .62), 'hay', .06, 0, R('y', a))
    # trees: heaps of leaves on a trunk
    for i in range(22):
        a = i / 22 * 6.283; x, z = -15 + 17 * np.cos(a) + r.uniform(-2, 2), -62 + 7 * np.sin(a); h = r.uniform(4.2, 6.6)
        if z > -53 and abs(x + 15) < 8: continue
        with k.fine(.55): crown(k, V(x, 0, z), h, r)
    k.bake('farm', 1024, dict(render=limewash(), slate=shingle((.31, .315, .34), .36, .35), iron_roof=corrugated(), ridge=stone((.40, .37, .34), .3, .5), trimw=flaky((.74, .73, .69), None, .28), sill=stone((.52, .51, .48), .3, .5), shut=flaky((.17, .30, .26), None, .32), fdoor=flaky((.15, .27, .24), None, .25), brick=bricks(), pot=flat((.55, .30, .20), .8, 0, 1.), pipe=iron((.13, .13, .13), .5), boardback=flat((.12, .08, .065), .95), barnred=flaky((.33, .098, .070), wood((.45, .37, .31), (.22, .17, .14), grey=.5, crack=1.), .46), bdoor=flaky((.27, .082, .060), wood((.45, .37, .31), (.22, .17, .14), grey=.5), .40), rail=wood((.50, .45, .38), (.25, .21, .17), grey=.5), hole=flat((.03, .028, .026), .9), hay=hay(), leaf=leaves(), trunk=wood((.30, .26, .21), (.14, .12, .095), grey=.5, crack=1.), pane=pane((.10, .115, .13)), ivy=leaves((.15, .20, .085), (.30, .32, .15))), 28, .05, 3.0, None, 0., [(x, 1.7, z) for x in (-5, 0, 4) for z in (-3, 2, 9)], .2)
def crown(k, at, h, r):
    """A hedgerow tree: a short trunk that forks, and leaves in ragged clumps with gaps between them."""
    top = at + V(r.uniform(-.2, .2), h * .34, r.uniform(-.2, .2)); k.tube([at - V(0, .1, 0), at + V(.05, h * .16, .04), top], [.21, .16, .13], 'trunk', 6); w = h * r.uniform(.30, .40)
    for j in range(9):
        a = j * 2.4 + r.uniform(-.4, .4); q = (j + .5) / 9; c = at + V(np.cos(a) * w * (1.05 - .85 * q) * r.uniform(.5, 1.05), h * (.36 + .56 * q), np.sin(a) * w * (1.05 - .85 * q) * r.uniform(.5, 1.05)); s = h * r.uniform(.12, .19) * (1.15 - .45 * q)
        if j < 4: k.tube([top, (top + c) / 2 + V(0, -.1, 0), c], [.09, .06, .03], 'trunk', 4)
        n, m = 5, 9; D = lambda t, b: V(np.sin(t) * np.cos(b), .72 * np.cos(t), np.sin(t) * np.sin(b)); k.grid([[c + D(t, b) * s * (1 + 1.5 * (noise(np.array([D(t, b) * 2.9 + c * 3]))[0] - .5)) for b in np.arange(m) / m * 6.2832] for t in np.linspace(.02, np.pi - .02, n)], 'leaf', 80, True, True)
def ivy(k, at, w, h, r):
    for _ in range(34): u, v = r.rand() ** 1.6 * w, r.rand() ** 1.3 * h; s = r.uniform(.25, .55) * (1 - .4 * v / h); a = np.arange(8) / 8 * 6.2832; k.loft([[at + V(u + s * q * np.cos(t) * r.uniform(.75, 1.2), v + .3 + s * q * np.sin(t) * r.uniform(.75, 1.2), y) for t in a] for q, y in ((1, 0), (.7, .09), (.25, .13))], 'ivy', (False, True), 80)
def leaves(dark=(.115, .125, .055), lit=(.36, .33, .145)):
    f = lambda g: fbm(g.w * 5.5, 3) * .55 + noise(g.w * 21) * .45
    def c(g): a = f(g); C = mix(np.tile(dark, (len(a), 1)), lit, step(.32, .72, a)) * (.55 + .8 * g.ao)[:, None]; return C, np.full(len(a), .9), np.zeros(len(a))
    return c, lambda g: .10 * f(g)
def limewash():
    def c(g): p = g.w; a = fbm(p * .8, 4); C = V(.62, .59, .51) * (.80 + .28 * a + .10 * (fbm(p * 7, 3) - .5))[:, None]; s = step(.52, .80, fbm(p * V(3.0, .22, 3.0) + 4, 3)); C = mix(C, C * V(.70, .66, .58), s * .7); C = mix(C, (.33, .34, .24), step(1.4, .1, p[:, 1] + 1.2 * (a - .5)) * .7); b = step(.66, .70, fbm(p * 1.1 + 20, 4)); C = mix(C, V(.47, .43, .37) * (.8 + .4 * fbm(p * 5, 2))[:, None], b); C, r = _grime(g, C, np.full(len(p), .92), .7); return C, r, np.zeros(len(p))
    return c, lambda g: .012 * fbm(g.w * 2.4, 3) - .02 * step(.66, .70, fbm(g.w * 1.1 + 20, 4))
def corrugated():
    def h(g): return np.sin(g.w[:, 0] * 2 * np.pi / .152)
    def c(g): p = g.w; a = fbm(p * V(1.6, .5, .5) + g.seed[:, None] * 7, 4); b = fbm(p * 9, 3); s = clamp(step(.36, .66, a + .35 * (b - .5)) + .25 * (1 - g.cav), 0, 1); C = V(.42, .425, .43) * (.75 + .4 * b)[:, None]; C = mix(C, mix(np.tile((.27, .135, .075), (len(p), 1)), (.46, .25, .13), b), s); C = C * (.86 + .14 * h(g))[:, None]; C, r = _grime(g, C, .55 + .35 * s, .7); return C, r, clamp(.5 * (1 - s), 0, 1)
    return c, lambda g: .010 * h(g)
def bricks(tone=(.50, .27, .19), mortar=(.55, .52, .46), L=.225, H=.075):
    """Courses go up y; along whichever way the wall runs."""
    def cell(g): y = g.w[:, 1] / H; j = np.floor(y); u = np.where(np.abs(g.n[:, 0]) > np.abs(g.n[:, 2]), g.w[:, 2], g.w[:, 0]) / L + .5 * (j % 2); i = np.floor(u); f = np.minimum(np.minimum(u - i, 1 - u + i) * L, np.minimum(y - j, 1 - y + j) * H); q = np.sin(i * 12.99 + j * 78.2) * 43758.5; return f, q - np.floor(q)
    def c(g): f, q = cell(g); p = g.w; m = step(.007, .004, f + .002 * (fbm(p * 60, 2) - .5)); C = np.asarray(tone) * (.55 + .7 * q + .4 * (fbm(p * 30, 3) - .5))[:, None]; C = mix(C, np.asarray(mortar) * (.7 + .5 * fbm(p * 20, 3))[:, None], m); C, r = _grime(g, C, np.full(len(p), .92), 1.); return C, r, np.zeros(len(p))
    return c, lambda g: .006 * step(.004, .008, cell(g)[0]) + .0025 * fbm(g.w * 50, 3)

def poles():
    """Telegraph poles along the lane and the two that carry the spur past you. The insulators hold the wires where they are."""
    k = Kit(); r = np.random.RandomState(3)
    def arm(L, y, pins, n=1.):
        k.box((0, y, .115), (L * 2, .105, .088), 'arm', .010, 0); k.bolt((0, y, .162), (0, 0, 1), .022, 'rusty', 'hex'); k.box((0, y, .165), (.09, .09, .006), 'rusty', .002, 0)
        for s in (-1, 1): a, b = V(s * L * .55, y - .02, .168), V(0, y - .52, .125); k.box((a + b) / 2, (.036, .007, np.linalg.norm(b - a)), 'rusty', .002, 2, look((0, 0, 0), b - a, (0, 0, 1))); k.bolt(a + V(0, 0, .004), (0, 0, 1), .012, 'rusty')
        for q in pins:
            with k.at(T(q, y + .05, .115)): k.rod((0, -.02, 0), (0, .07, 0), .009, 'rusty', 6); k.lathe([(.0, .210), (.018, .206), (.021, .186), (.015, .175), (.027, .160), (.036, .100), (.040, .080), (.0, .100)], 'china', 8, 60)
    def pole(h):
        k.loft([[V((.150 - .042 * t) * w * np.cos(a), h * t - .3 * (t == 0), (.150 - .042 * t) * w * np.sin(a)) for a, w in zip(np.arange(9) / 9 * 6.2832, r.uniform(.96, 1.04, 9))] for t in (0, .12, .35, .6, .85, 1)], 'pole', (False, True), 60, grain=1); k.lathe([(.0, h + .045), (.09, h + .02), (.125, h - .03), (.122, h - .035), (.0, h - .02)], 'tin', 10)
        for i in range(7): y = 2.7 + i * .52; s = 1 if i % 2 else -1; k.tube([V(s * .10, y, 0), V(s * .245, y, 0), V(s * .250, y + .03, 0)], .009, 'rusty', 5) if y < h - .9 else None
        k.box((0, 1.75, .146), (.12, .16, .005), 'plate', .002, 1); k.box((0, 1.52, .148), (.15, .09, .005), 'plate', .002, 0)
    with k.many([T(x, 0, -27.1) @ R('y', np.pi / 2) @ T(0, 0, -.075) for x in (-62, -35, -8, 19, 46)]): pole(7.2); arm(.95, 6.80, [q * .817 for q in (-1, -.36, .36, 1)])
    with k.many([T(x, 0, z) @ T(0, 0, -.115) for x, z in ((-6.6, 3.6), (-5.2, 34))]): pole(6.2); arm(.66, 5.80, (-.5, .5))
    with k.at(T(-8, 0, -27.1) @ T(0, 0, -.02)): arm(.66, 6.36, (-.5, .5))
    # a stay to the ground beside the near one, with its yellow guard, and a box for the lineman
    a, b = V(-6.6, 5.6, 3.55), V(-9.4, .0, 2.9); k.tube([a, b], .006, 'rusty', 4); f = (a - b) / np.linalg.norm(a - b); k.rod(b + f * .35, b + f * 2.2, .022, 'guard', 7); k.rod(b - f * .1, b + f * .4, .012, 'rusty', 6); k.box((-6.6, 1.25, 3.70), (.22, .34, .13), 'tin', .012, 1)
    k.bake('poles', 1024, dict(pole=wood((.40, .32, .245), (.17, .13, .10), grey=.45, crack=1.), arm=wood((.45, .38, .30), (.20, .16, .125), grey=.6, crack=1.), china=flat((.80, .79, .74), .16, 0, 1., .5), plate=enamel((.80, .78, .70), .5), guard=paint((.78, .62, .12), .4, rust=.8)), 40, .015, 1.0, None, 0.)

# ---------------------------------------------------------------- the hut behind the cross. In its own coordinates, as in hut.gd
def H_():
    import build_field_models as F; return F.X0, F.X1, F.Z0, F.Z1, F.EAVE, F.RIDGE, F.ZR
def planks(k, x0, x1, y0, y1, z, n, mat, r, t=.024, gap=.0035, side=1):
    """Boards next to one another, upright, no two as wide or as flat as the next."""
    w = r.uniform(.8, 1.2, n); w *= (x1 - x0) / w.sum(); x = x0
    for q in w: k.box((x + q / 2, (y0 + y1) / 2 + r.uniform(-.004, .004), z + r.uniform(-.0012, .0012)), (q - gap, y1 - y0 - r.uniform(0, .006), t), mat, .0035, 1); x += q
def strap(k, x0, x1, y, z, mat='iron'):
    """A strap hinge along x: wide at the pin, a point at the end, bolts."""
    s = np.sign(x1 - x0); L = abs(x1 - x0); P = [(0, -.021), (L * .75, -.014), (L * .93, -.018), (L, 0), (L * .93, .018), (L * .75, .014), (0, .021)]; P = [(x0 + s * a, y + b) for a, b in P]
    with k.at(T(0, 0, z)): k.prism(P if s > 0 else P[::-1], .005, mat, .001, 40)
    for q in (.16, .48, .80): k.bolt((x0 + s * L * q, y, z + .0045), (0, 0, 1), .0065, mat, 'dome')
    k.rod((x0 - s * .004, y - .030, z), (x0 - s * .004, y + .030, z), .009, mat, 10)
def log(k, a, b, rad, r, bark='bark', end='rings'):
    a, b = V(*a), V(*b); f = (b - a) / np.linalg.norm(b - a); x = np.cross(f, V(0, 1, .1)); x /= np.linalg.norm(x); y = np.cross(f, x); n = 10; w = r.uniform(.90, 1.10, n); k.loft([[a + (b - a) * t + (x * np.cos(q) + y * np.sin(q)) * rad * u * (1 + r.uniform(-.02, .02)) for q, u in zip(np.arange(n) / n * 6.2832, w)] for t in (0, .33, .67, 1)], bark, (False, False), 50, grain=None)
    for t, s in ((0, -1), (1, 1)): c = a + (b - a) * t; ring = [c + (x * np.cos(q) + y * np.sin(q)) * rad * u for q, u in zip(np.arange(n) / n * 6.2832, w)]; i0 = len(ring); k.add(ring + [c + f * s * .002], [(j, (j + 1) % n, i0) if s < 0 else ((j + 1) % n, j, i0) for j in range(n)], end, 30)
def rings():
    def c(g): d = np.sqrt((g.q ** 2).sum(1)); a = fbm(g.w * 40, 3); C = mix(np.tile((.33, .22, .125), (len(d), 1)), (.56, .42, .26), np.sin(d * 700 + a * 5) * .5 + .5); C = C * (.8 + .4 * a)[:, None]; C, r = _grime(g, C, np.full(len(d), .85), .8); return C, r, np.zeros(len(d))
    return c, None
def bark_():
    f = lambda g: step(.35, .62, fbm(_o(g) * V(42, 42, 9), 4))
    def c(g): a = f(g); b = fbm(_o(g) * 30, 3); C = mix(np.tile((.115, .085, .062), (len(a), 1)), (.36, .30, .235), a) * (.75 + .5 * b)[:, None]; C = mix(C, (.36, .39, .27), step(.60, .72, fbm(_o(g) * 6 + 3, 3)) * .5); C, r = _grime(g, C, np.full(len(a), .95), .6); return C, r, np.zeros(len(a))
    return c, lambda g: .006 * f(g)
def tins(names):
    """Tins and boxes with printed labels: {name: (ground, ink, lines)}"""
    M = {}
    for n, (bg, ink, L) in names.items():
        def f(im, d, bg=bg, ink=ink, L=L):
            W, H = im.size; d.rectangle((0, 0, W, H), fill=bg)
            for x in (0, W // 2): d.rectangle((x + 14, 14, x + W // 2 - 14, H - 14), outline=ink, width=4); d.rectangle((x + 24, 24, x + W // 2 - 24, H - 24), outline=ink, width=2); [d.text((x + W / 4, H * y), t, fill=ink, font=letters(z), anchor='mm') for y, t, z in L]
        M[n] = image((640, 300, f), .42, .8, .1, .25)
    return M
def hut():
    X0, X1, Z0, Z1, EAVE, RIDGE, ZR = H_(); k = Kit(); r = np.random.RandomState(31); OUT = .34; OW, OE, OF, OB = X0 - OUT, X1 + OUT, Z0 - OUT, Z1 + OUT; tilt = np.arctan2(RIDGE - EAVE, ZR - Z0); D = Z1 - Z0
    # ---- floor: boards that end on a joist here and there, with nails
    k._den = .72; x = X0 - .03
    while x < X1 + .02:
        w = r.uniform(.17, .24); cut = r.uniform(Z0 + .8, Z1 - .8)
        for a, b in ((Z0 - .38, cut - .002), (cut + .002, Z1 + .02)): k.box((x + w / 2, -.022 + r.uniform(-.002, .002), (a + b) / 2), (w - .006, .040, b - a), 'floor', .005, 2)
        x += w
    # ---- timbers: ridge, ties, rafters, purlin, lintels
    k.box(((X0 + X1) / 2, RIDGE - .105, ZR), (X1 - X0, .15, .075), 'beam', .010, 0)
    for q in (-.75, .62):
        k.box((q, 2.045, (Z0 + Z1) / 2), (.115, .140, D + .10), 'beam', .016, 2); k.box((q, (2.115 + RIDGE - .18) / 2, ZR), (.085, RIDGE - .18 - 2.115, .085), 'beam', .010, 1)
        for s in (-1, 1): a, b = V(q, 2.10, ZR + s * .70), V(q, 2.10 + .40, ZR + s * .06); k.box((a + b) / 2, (.055, .065, np.linalg.norm(b - a)), 'beam', .008, 2, look((0, 0, 0), b - a))
        k.bolt((q + .058, 2.05, ZR), (1, 0, 0), .012, 'iron', 'hex'); k.bolt((q - .058, 2.05, ZR), (-1, 0, 0), .012, 'iron', 'hex')
    k.box((0, 1.868, Z0 - .035), (1.22, .135, .10), 'beam', .018, 0); k.box((0, 1.838, Z0 - .20), (1.18, .074, .30), 'beam', .014, 0); k.box((1.26, 1.985, Z0 - .035), (1.06, .108, .10), 'beam', .018, 0); k.box((X0 + .030, .958, .14), (.20, .125, 1.34), 'beam', .020, 2)
    k._den = 1.
    # ---- the mantel shelf, the sill, the door sill
    k.box((X0 + .10, 1.018, .14), (.25, .034, 1.24), 'board', .006, 2); k.box((0, .967, Z0 - .165), (.84, .032, .41), 'board', .007, 0); k.box((1.26, .010, Z0 - .17), (.735, .040, .37), 'floor', .010, 0)
    for z in (-.30, .58): k.box((X0 + .10, .985, z), (.17, .035, .05), 'beam', .006, 0)
    # ---- window and door frames, with a stop for the shutters to close on
    for s in (-1, 1): k.box((s * .418, 1.39, Z0 - .115), (.050, .84, .125), 'board', .005, 1); k.box((s * .388, 1.39, Z0 - .135), (.020, .83, .035), 'board', .003, 1)
    for q, s in ((.880, 1), (1.640, -1)): k.box((q, .97, Z0 - .125), (.055, 1.94, .13), 'board', .006, 1); k.box((q + s * .034, .97, Z0 - .150), (.022, 1.92, .035), 'board', .003, 1)
    with k.at(T(X1 + .12, 1.38, .56) @ R('y', -np.pi / 2)):                                       # the small window: four sticks with putty, the pane goes in hut.gd
        k.trim([(-.26, -.26), (-.26, .26), (.26, .26), (.26, -.26)], [(-.035, -.03), (-.035, .020), (-.008, .028), (.010, .026), (.030, .026), (.030, -.03)], 'paintw', True, 30); k.box((0, -.272, .075), (.60, .028, .20), 'paintw', .006, 0); k.box((.0, -.215, .034), (.05, .020, .014), 'iron', .003)
    k._den = .75
    # ---- the hearth: soot, a basket grate, logs, fire irons, a stone in front
    k.box((X0 - .52, .45, .14), (.02, .92, .98), 'soot', 0, 1); k.box((X0 - .28, .905, .14), (.56, .02, .98), 'soot', 0, 2); [k.box((X0 - .27, .45, .14 + s * .487), (.52, .90, .012), 'soot', 0, 1) for s in (-1, 1)]; k.box((X0 - .27, -.004, .14), (.54, .03, .98), 'ash', .004, 2)
    k.box((X0 + .20, .012, .14), (.36, .050, 1.16), 'slab', .012, 2, None)
    for i in range(7): z = -.13 + i * .09; k.tube(curve([V(X0 - .41, .24, z), V(X0 - .40, .15, z), V(X0 - .24, .125, z), V(X0 - .09, .15, z), V(X0 - .075, .25, z)], 2), .0085, 'iron', 6)
    for y, x_ in ((.24, X0 - .075), (.17, X0 - .080), (.24, X0 - .41)): k.rod((x_, y, -.17), (x_, y, .45), .010, 'iron', 7)
    for z in (-.17, .45):
        for x_ in (X0 - .075, X0 - .41): k.tube([V(x_, 0, z), V(x_, .33, z)], [.012, .010], 'iron', 7); k.tube([V(x_, .33, z), V(x_, .345, z), V(x_, .362, z), V(x_, .375, z)], [.008, .018, .016, .004], 'iron', 8)
    for a, b, q in (((-.34, .185, -.10), (-.14, .19, .34), .046), ((-.14, .185, .0), (-.31, .20, .42), .043), ((-.25, .265, -.06), (-.22, .255, .36), .040), ((-.33, .25, .10), (-.16, .33, .22), .026)): log(k, V(X0, 0, 0) + V(*a), V(X0, 0, 0) + V(*b), q, r, 'coal', 'coal')
    for i, (z, a) in enumerate(((-.46, .06), (-.52, .10))):                                         # poker and shovel against the wall
        p0, p1 = V(X0 + .13, .012, z), V(X0 + .030, .66, z - .02); k.tube([p0, p1], .0065, 'iron', 7); k.tube([p1, p1 + V(-.004, .05, 0), p1 + V(.012, .068, 0), p1 + V(.026, .05, 0), p1 + V(.018, .02, 0)], .0055, 'brass', 6); k.box(p0 + V(.004, .05, 0), (.010, .13, .10), 'iron', .003, 1, R('z', .16)) if i else None
    # ---- firewood, stacked, and an axe in the block
    for i, (y, z) in enumerate(((.055, .92), (.055, 1.035), (.055, 1.15), (.055, 1.265), (.150, .975), (.150, 1.09), (.150, 1.205), (.245, 1.03), (.245, 1.15))): q = r.uniform(.046, .058); log(k, (X0 + .045 + r.uniform(0, .03), y, z), (X0 + .44 + r.uniform(-.04, .05), y + r.uniform(-.006, .006), z + r.uniform(-.015, .015)), q, r)
    k._den = 1.35
    # ---- the table
    tx, tz = -1.05, 1.95
    for i in range(4): k.box((tx, .738, tz - .24 + .16 * i), (.86, .030, .156), 'board', .005, 0)
    for s in (-1, 1): k.box((tx + s * .458, .738, tz), (.056, .031, .645), 'board', .006, 2)
    for a in (-.42, .42):
        for b in (-.255, .255): k.loft([[V(tx + a + u * w, y, tz + b + v * w) for u, v in ((1, 1), (-1, 1), (-1, -1), (1, -1))] for y, w in ((0, .021), (.02, .023), (.50, .030), (.722, .030))], 'beam', (True, True), 30, grain=1)
    for b in (-.255, .255): k.box((tx, .675, tz + b), (.80, .085, .022), 'beam', .004, 0); k.box((tx, .16, tz + b), (.80, .040, .026), 'beam', .005, 0)
    for a in (-.42, .42): k.box((tx + a, .675, tz), (.022, .085, .47), 'beam', .004, 2)
    with k.at(T(tx + .10, .675, tz - .270)): k.box((0, 0, 0), (.32, .070, .018), 'board', .005, 0); k.rod((0, 0, -.006), (0, 0, -.030), .012, 'brass', 10)
    # on it, at the back: a loaf on a board, a tin plate, an enamel mug, a candle in a bottle, a ledger
    with k.at(T(-1.36, .755, 2.13) @ R('y', .3)): k.box((0, .009, 0), (.26, .018, .16), 'floor', .006, 0); k.loft([[V(q, .018 + h * y, z * w) for y, z in ((0, -.8), (.0, .8), (.35, 1.05), (.75, .9), (1.0, .4), (1.02, -.3), (.8, -.85), (.4, -1.05))] for q, h, w in ((-.085, .060, .040), (-.075, .085, .052), (-.02, .098, .058), (.035, .090, .055), (.036, .088, .054))], 'bread', (True, True), 60); k.box((.11, .022, .02), (.012, .004, .19), 'steel', .001, 2, R('y', .5))
    with k.at(T(-1.30, .754, 1.84)): k.lathe([(.075, .006), (.088, .014), (.112, .018), (.114, .021), (.110, .023), (.088, .018), (.070, .006), (.0, .005)][::-1], 'enamel', 22)
    with k.at(T(-1.16, .754, 2.18)): mug(k)
    with k.at(T(-.97, .754, 2.22)): k.lathe([(.0, .185), (.011, .184), (.012, .06 + .10), (.013, .150), (.015, .148), (.0155, .13), (.034, .098), (.038, .085), (.038, .006), (.034, .0), (.0, .0)], 'bottle', 14); k.tube([V(0, .15, 0), V(0, .235, 0)], .0105, 'wax', 9); [k.tube(curve([V(.010 * np.cos(a), .225, .010 * np.sin(a)), V(.013 * np.cos(a), .18, .013 * np.sin(a)), V(.022 * np.cos(a), .145 - .02 * j, .022 * np.sin(a))], 2), [.004, .005, .005, .004, .006], 'wax', 5) for j, a in enumerate((.4, 1.9, 3.3, 5.0))]
    with k.at(T(-1.50, .754, 1.98) @ R('y', 1.35)): k.box((0, .013, 0), (.20, .022, .145), 'paper', .001, 0); k.box((0, .026, 0), (.206, .004, .150), 'cover', .001, 0); k.box((0, .001, 0), (.206, .003, .150), 'cover', .001, 0); k.tube([V(-.06, .034, .02), V(.08, .034, -.01)], .0035, 'cover', 6)
    # ---- the stool
    with k.at(T(-.09, 0, 1.39)):
        k.lathe([(.0, .470), (.150, .471), (.163, .466), (.167, .455), (.163, .440), (.150, .434), (.0, .434)], 'board', 24, 35)
        for j in range(3): a = j * 2.094; p0, p1 = V(np.cos(a) * .165, 0, np.sin(a) * .165), V(np.cos(a) * .095, .438, np.sin(a) * .095); k.tube([p0, p0 + (p1 - p0) * .3, p0 + (p1 - p0) * .6, p1], [.0125, .017, .019, .013], 'beam', 8); b = a + 2.094; q0 = p0 + (p1 - p0) * (.32 + .05 * j); q1 = V(np.cos(b) * .165, 0, np.sin(b) * .165); q1 = q1 + (V(np.cos(b) * .095, .438, np.sin(b) * .095) - q1) * (.32 + .05 * j); k.rod(q0, q1, .008, 'beam', 7)
    k._den = 1.5
    # ---- two shelves on brackets
    for y in (.955, 1.395):
        k.box((1.06, y, Z1 - .12), (1.18, .028, .235), 'board', .005, 0)
        for x_ in (.60, 1.52):
            with k.at(T(x_, y - .014, Z1)): k.box((0, -.085, -.006), (.028, .17, .006), 'iron', .001, 1); k.box((0, -.003, -.10), (.028, .006, .20), 'iron', .001, 2); k.tube(curve([V(0, -.155, -.010), V(0, -.10, -.045), V(0, -.055, -.10), V(0, -.010, -.175)], 2), .005, 'iron', 6); k.bolt((0, -.05, -.010), (0, 0, -1), .006, 'iron'); k.bolt((0, -.135, -.010), (0, 0, -1), .006, 'iron')
    at = lambda x_, y: T(x_, y, Z1 - .085 + r.uniform(-.015, .01)) @ R('y', r.uniform(-.4, .4) + np.pi)
    def tin_(x_, y, rad, h, mat):
        with k.at(at(x_, y)): k.lathe([(rad - .002, h * .985), (rad - .002, .012)], mat, 20, 40); k.lathe([(.0, h - .003), (rad - .004, h - .003), (rad - .002, h), (rad + .0012, h), (rad + .0012, h - .010), (rad - .002, h - .012)], 'tin', 20, 30); k.lathe([(rad - .002, .012), (rad + .0012, .010), (rad + .0012, .001), (.0, .0)], 'tin', 20, 30)
    tin_(.56, 1.410, .042, .115, 'tea'); tin_(.80, 1.410, .036, .092, 'shag'); tin_(1.31, 1.410, .056, .160, 'drench'); tin_(1.49, .970, .050, .135, 'nails'); tin_(.65, .970, .060, .175, 'oil')
    with k.at(at(1.09, 1.410)): k.box((0, .055, 0), (.105, .110, .075), 'matches', .002, 1)
    with k.at(at(1.18, .970)): k.lathe([(.0, .155), (.030, .155), (.033, .150), (.033, .128), (.028, .126), (.028, .122), (.044, .108), (.046, .100), (.046, .008), (.042, .0), (.0, .0)], 'jar', 18); k.lathe([(.0, .158), (.034, .158), (.036, .152), (.036, .130), (.034, .128)], 'tin', 18)
    with k.at(at(.90, .970)): [k.lathe([(.0, .1 * 0 + y_ + .03), (.030, y_ + .028), (.040, y_ + .015), (.030, y_ + .002), (.0, y_)], 'twine', 14, 60) for y_ in (.0, .026, .052)]
    with k.at(at(1.02, .970)): k.lathe([(.006, .16), (.009, .10), (.034, .070), (.038, .060), (.038, .006), (.0, .0)], 'iron', 14); k.tube(curve([V(.036, .05, 0), V(.065, .055, 0), V(.062, .09, 0), V(.030, .078, 0)], 2), .004, 'iron', 5)
    k._den = 1.
    # ---- a slatted box with rope in it, a sack of seed against the wall, boots under the table
    with k.at(T(.30, 0, 2.12) @ R('y', .06)):
        for y in (.055, .155, .255):
            for s in (-1, 1): k.box((0, y, s * .175), (.53, .082, .014), 'crate', .003, 0); k.box((s * .258, y, 0), (.014, .082, .34), 'crate', .003, 2)
        for a in (-1, 1):
            for b in (-1, 1): k.box((a * .236, .15, b * .154), (.030, .29, .026), 'crate', .003, 1)
        k.box((0, .012, 0), (.51, .014, .34), 'crate', .002, 0); k.box((0, .155, -.1835), (.30, .060, .003), 'stencil', 0, 1)
        for j in range(4): R_ = .125 - .012 * (j % 2); k.tube([V(np.cos(a) * R_ * 1.35, .205 + .028 * j + .006 * np.sin(a * 2 + j), np.sin(a) * R_) for a in np.arange(18) / 18 * 6.2832], .0145, 'rope', 7, closed=True, up=(0, 1, 0))
        k.tube(curve([V(.16, .30, .05), V(.24, .33, .12), V(.285, .28, .10), V(.30, .10, .13), V(.36, .012, .16)], 3), .0145, 'rope', 7)
    with k.at(T(1.52, 0, 1.98) @ R('y', -.5)):
        P = [[V((.185 * np.cos(a) + .010 * np.sin(5 * a + y * 9)) * w, y, (.145 * np.sin(a) + .010 * np.cos(4 * a + y * 7)) * w - .10 * lean) for a in np.arange(16) / 16 * 6.2832] for y, w, lean in ((0, .92, 0), (.05, 1.04, 0), (.18, 1.08, .1), (.34, 1.0, .25), (.46, .84, .45), (.53, .55, .6), (.555, .30, .66), (.60, .34, .72), (.655, .46, .80))]; k.loft(P, 'sack', (True, True), 70, grain=1); k.tube([V(.060 * np.cos(a), .560, .050 * np.sin(a) - .066) for a in np.arange(12) / 12 * 6.2832], .006, 'rope', 5, closed=True, up=(0, 1, 0))
    for s in (-1, 1):
        with k.at(T(-1.02 + s * .07, 0, 2.20) @ R('y', np.pi + .12 * s)): k.loft([[V(q[0] * w + c, y, q[1] * L + z) for q in [(np.cos(a), np.sin(a)) for a in np.arange(12) / 12 * 6.2832]] for y, w, L, z, c in ((0, .046, .135, .040, 0), (.018, .048, .138, .040, 0), (.05, .046, .125, .035, 0), (.09, .042, .085, .005, 0), (.13, .041, .055, -.028, 0), (.22, .045, .053, -.030, .002), (.34, .052, .058, -.030, .006 * s), (.35, .053, .059, -.030, .006 * s))], 'boot', (True, True), 60); k.loft([[V(np.cos(a) * .046, y, np.sin(a) * .051 - .030) for a in np.arange(12) / 12 * 6.2832] for y in (.35, .351)], 'soot', (True, True)); k.box((0, .010, -.055), (.080, .020, .065), 'boot', .006)
    # ---- on the walls: a calendar, hooks with a coat and a coil of wire, a sickle, a saw, a horseshoe, onions
    with k.at(T(-.38, 1.44, Z1 - .034) @ R('y', np.pi) @ R('z', .02)): k.box((0, 0, 0), (.26, .38, .004), 'calendar', 0, 1); k.box((0, .185, .003), (.266, .014, .008), 'tin', .001, 0); k.tube([V(-.06, .19, 0), V(0, .245, -.004), V(.06, .19, 0)], .0015, 'twine', 4); k.bolt((0, .243, -.004), (0, 0, 1), .005, 'iron')
    with k.at(T(X0 + .035, 0, 1.75) @ R('y', np.pi / 2)):
        k.box((0, 1.62, .006), (.86, .085, .020), 'board', .004, 0)
        for x_ in (-.34, -.12, .11, .33): k.tube(curve([V(x_, 1.635, .016), V(x_, 1.632, .060), V(x_, 1.655, .078), V(x_, 1.680, .074)], 2), .0055, 'iron', 6); k.tube(curve([V(x_, 1.620, .016), V(x_, 1.598, .030), V(x_, 1.592, .048), V(x_, 1.606, .056)], 2), .005, 'iron', 6)
        coat(k, -.12, 1.615, r)
        for j in range(5): R_ = .105 + .006 * j; k.tube([V(.11 + np.cos(a) * R_ * (1 + .02 * np.sin(3 * a + j)), 1.605 - R_ + np.sin(a) * R_, .050 + .007 * (j % 3) + .004 * np.sin(2 * a + j)) for a in np.arange(20) / 20 * 6.2832], .0022, 'wire', 4, closed=True, up=(0, 0, 1))
        a = np.linspace(-.5, 2.75, 15); k.loft([[V(.33 + .135 * np.cos(t) * q - .02, 1.37 + .135 * np.sin(t) * q, z) for q, z in ((1.0, .030), (1.0 - .16 * (1 - i / 14) ** .5 - .02, .0295), (1.0 - .16 * (1 - i / 14) ** .5 - .02, .0275), (1.0, .0260))] for i, t in enumerate(a)], 'steel', (True, True), 40); p0 = V(.33 + .135 * np.cos(-.5) - .02, 1.37 + .135 * np.sin(-.5), .028); k.tube([p0, p0 + V(-.012, -.03, 0), p0 + V(-.02, -.09, 0), p0 + V(-.018, -.15, 0)], [.008, .014, .015, .013], 'board', 8)
    with k.at(T(X1 - .030, 1.52, 1.52) @ R('y', -np.pi / 2)):                                       # a saw and a horseshoe on the other wall
        k.prism([(-.30, -.03), (.26, -.075), (.26, .055), (-.30, .012)], .0024, 'steel', 0); k.prism([(.24, -.085), (.33, -.075), (.375, -.035), (.36, .015), (.385, .055), (.34, .078), (.25, .060)], .022, 'board', .006, 40); [k.bolt((x_, y_, .012), (0, 0, 1), .006, 'brass') for x_, y_ in ((.275, -.05), (.28, .03))]; k.bolt((-.27, .03, 0), (0, 0, 1), .006, 'iron')
        a = np.linspace(-.7, np.pi + .7, 13); k.loft([[V(-.10 + q * np.cos(t), .34 + q * np.sin(t) * 1.12, z) for q, z in ((.060, .002), (.060, .011), (.038, .011), (.038, .002))] for t in a], 'rusty', (True, True), 40)
    for j in range(9): a = j * 2.4; c = V(.62 + .038 * np.cos(a), 1.92 - .048 * j, 2.12 + .038 * np.sin(a)); k.loft([[c + V(np.cos(t) * w, y, np.sin(t) * w) for t in np.arange(10) / 10 * 6.2832] for y, w in ((-.028, .006), (-.022, .022), (-.004, .033), (.014, .027), (.026, .010), (.045, .004))], 'onion', (True, True), 70)
    k.tube([V(.62, 1.975, 2.12), V(.622, 1.80, 2.122), V(.62, 1.50, 2.12)], .006, 'twine', 5)
    k._den = 1.5
    # ---- on the mantel, at the wall: a clock that has stopped, matches, a photograph
    with k.at(T(X0 + .030, 1.035, .20) @ R('y', np.pi / 2)): k.prism([(-.075, 0), (.075, 0), (.075, .13)] + [(.075 * np.cos(t), .13 + .075 * np.sin(t)) for t in np.linspace(.2, np.pi - .2, 9)] + [(-.075, .13)], .055, 'beam', .004, 35); k.box((0, .004, 0), (.18, .012, .075), 'beam', .003, 0); k.to(T(0, .125, .029) @ R('x', np.pi / 2)); k.lathe([(.0, .001), (.050, .001)], 'dial', 22); k.lathe([(.050, .003), (.055, .006), (.060, .002), (.060, -.004)], 'brass', 22)
    with k.at(T(X0 + .040, 1.035, -.08) @ R('y', np.pi / 2 - .15) @ R('x', -.14)): k.trim([(-.05, .012), (-.05, .148), (.05, .148), (.05, .012)], [(-.003, -.006), (-.003, .004), (.004, .008), (.012, .004), (.012, -.006)], 'beam', True, 30); k.box((0, .08, 0), (.10, .136, .003), 'photo', 0, 1)
    k._den = 1.6
    # ---- the shutters: nodes of their own, hinged at the outer edge. Boards, ledges, strap hinges, and a hook that takes the bar
    for i, s in enumerate((-1, 1)):
        with k.node(f'leaf{i}'), k.at(T(.395 * s, 0, Z0 - .045)): shutter(k, s, r)
        k.pivot[f'leaf{i}'] = V(.395 * s, 0, Z0 - .045)
    with k.node('door'), k.at(T(1.612, 0, Z0 - .05)):
        planks(k, -.7125, -.002, .015, 1.915, 0, 5, 'door', r, .028)
        for y in (.32, 1.0, 1.66): k.box((-.356, y, .0255), (.690, .092, .023), 'board', .006, 0); [k.bolt((-.07 - .143 * j, y + (.018 if j % 2 else -.018), .037), (0, 0, 1), .0045, 'iron') for j in range(5)]
        for y0, y1 in ((.38, .94), (1.06, 1.60)): a, b = V(-.05, y0, .0245), V(-.66, y1, .0245); k.box((a + b) / 2, (np.linalg.norm(b - a) * .97, .085, .021), 'board', .005, 0, R('z', np.arctan2(b[1] - a[1], b[0] - a[0])))
        for y in (.32, 1.66): strap(k, 0, -.46, y, .040)
        k.box((-.645, 1.00, .041), (.075, .15, .010), 'iron', .003, 1); k.box((-.60, 1.045, .056), (.20, .022, .010), 'iron', .003, 0); k.tube([V(-.645 + .032 * np.cos(a), .965 + .032 * np.sin(a), .054) for a in np.arange(14) / 14 * 6.2832], .0045, 'iron', 6, closed=True, up=(0, 0, 1)); [k.bolt((-.645, y, .046), (0, 0, 1), .005, 'iron') for y in (.94, 1.063)]
        for y in (.33, 1.67): k.box((-.36, y, -.017), (.68, .01, .002), 'door', 0, 0)
    k.pivot['door'] = V(1.612, 0, Z0 - .05)
    with k.node('bar'): k.loft([[V(q, y * w, z * w) for y, z in ((-.034, -.014), (-.028, -.020), (.028, -.020), (.034, -.014), (.034, .014), (.028, .020), (-.028, .020), (-.034, .014))] for q, w in ((-.41, .82), (-.402, .97), (-.15, 1.02), (.12, .99), (.402, .97), (.41, .82))], 'worn', (True, True), 40, grain=0)
    k.bake('hut_in', 2048, dict(floor=wood((.37, .29, .21), (.15, .11, .08), grey=.35, wear=.8, crack=.9), beam=wood((.27, .195, .13), (.10, .068, .044), grey=.15, crack=1.), board=wood((.45, .335, .22), (.20, .135, .085), grey=.15, crack=.7), worn=wood((.50, .37, .235), (.24, .16, .095), grey=.05, wear=.9, crack=.6), door=wood((.40, .31, .22), (.17, .12, .085), grey=.35, crack=1.), crate=wood((.52, .42, .29), (.27, .20, .13), grey=.2, crack=.8), paintw=flaky((.56, .55, .48), None, .5), slab=stone((.36, .345, .32), .05, .6), ash=stone((.30, .29, .28), 0., 1.2), soot=flat((.040, .036, .034), .96, 0, .4, .3), coal=coal(), bark=bark_(), rings=rings(), bread=bread(), steel=tin((.36, .36, .36), .55), bottle=flat((.075, .13, .075), .08, 0, .9), wax=flat((.78, .74, .62), .45, 0, .8), paper=flat((.70, .65, .52), .9), cover=cloth((.20, .085, .070), 700.), jar=flat((.52, .40, .20), .10, 0, .9), twine=cloth((.55, .44, .28), 500.), rope=twist(), wire=iron((.22, .21, .20), .5), sack=cloth((.52, .43, .29), 380.), boot=rubber((.075, .080, .070), .8), coat=tweed((.21, .20, .155)), onion=onion(), enamel=enamel((.72, .73, .70), .22),
        dial=dial(), photo=image((200, 272, portrait), .3, .7), calendar=image((520, 760, almanac), .85, .8), stencil=image((600, 120, lambda im, d: (d.rectangle((0, 0, 600, 120), fill=(134, 108, 76)), write_lines(d, 600, [(60, 'HARKER FARM', 74, (48, 34, 26), 'Sans')]))), .85, .9),
        **tins(dict(tea=((38, 70, 58), (214, 186, 120), [(.30, 'GOLDEN', 34), (.52, 'KETTLE', 40), (.76, 'fine leaf tea', 22)]), shag=((116, 36, 28), (222, 200, 150), [(.36, 'Ploughboy', 40), (.66, 'READY RUBBED', 22)]), drench=((196, 182, 140), (60, 34, 24), [(.24, "TOLLER'S", 44), (.48, 'SHEEP DRENCH', 27), (.74, 'POISON', 50)]), nails=((92, 86, 74), (30, 26, 22), [(.36, 'STAPLES', 44), (.68, '1 1/4 inch', 28)]), oil=((34, 50, 84), (226, 206, 160), [(.30, 'EVENING STAR', 30), (.55, 'LAMP OIL', 46), (.80, 'burns clear', 22)]), matches=((176, 128, 44), (90, 26, 20), [(.30, 'LINNET', 60), (.64, 'SAFETY MATCHES', 28)])))), 40, .010, .55, None, None, [(0, 1.6, 0), (.4, 1.3, .3), (-.4, 1.0, .5), (0, 1.5, .9), (0, 1.6, -3.5), (1.2, 1.6, -3.0)], .3, keep=('leaf0', 'leaf1', 'door', 'bar'))
def shutter(k, s, r):
    """s = -1: the left one. Its hinge is at x = 0 and it runs towards the middle."""
    a, b = sorted((-s * .002, -s * .3945)); planks(k, a, b, .992, 1.790, 0, 4, 'door', r)
    for y in (1.11, 1.67): k.box((-s * .197, y, .022), (.372, .074, .020), 'board', .005, 0); strap(k, 0, -s * .30, y, .0345); [k.bolt((-s * (.05 + .098 * j), y + (.024 if j % 2 else -.024), .032), (0, 0, 1), .004, 'iron') for j in range(4)]
    x, y = -s * .190, 1.36                                                                               # the hook: a plate on the boards, an arm under the bar, a lip in front of it
    k.box((x, y - .010, .0145), (.044, .150, .006), 'iron', .002, 1); k.bolt((x, y + .050, .0175), (0, 0, 1), .0075, 'iron', 'hex'); k.bolt((x, y - .070, .0175), (0, 0, 1), .0075, 'iron', 'hex')
    k.loft([[V(x + u, yy - ny * t, z - nz * t) for u, t in ((-.019, -.004), (.019, -.004), (.019, .004), (-.019, .004))] for yy, z, ny, nz in ((y - .040, .016, 1, 0), (y - .041, .070, 1, 0), (y - .038, .084, .8, -.6), (y - .026, .0915, .2, -1), (y + .012, .0935, 0, -1), (y + .024, .099, -.3, -.95))], 'iron', (True, True), 40)
    k.box((-s * .386, 1.39, -.016), (.030, .80, .010), 'board', .002, 1) if s > 0 else None
def mug(k): k.lathe([(.036, .080), (.040, .084), (.0425, .081), (.0405, .070), (.0405, .008), (.037, .0), (.0, .0)], 'enamel', 18, 40); k.lathe([(.0, .058), (.0375, .058), (.036, .080)], 'enamel', 18, 40); k.tube(curve([V(.040, .066, 0), V(.066, .064, 0), V(.066, .030, 0), V(.040, .022, 0)], 3), .0042, 'enamel', 6, flat=1.3)
def coat(k, x, y, r):
    """An old coat on a hook: it hangs in folds from the loop at its neck."""
    P = []; n = 22
    for t, w, d in ((0, .030, .030), (.03, .075, .045), (.08, .165, .060), (.14, .200, .065), (.30, .190, .062), (.55, .205, .070), (.80, .225, .078), (.92, .232, .080)):
        P.append([V(x + np.cos(a) * w * (1 + .02 * np.sin(7 * a)), y - t - (.02 * np.cos(a * 3) if t > .9 else 0), .060 + np.sin(a) * d * (.75 + .30 * np.sin(a * 6 + t * 1.5) * min(1, t * 4)) - .01) for a in np.arange(n) / n * 6.2832])
    k.loft(P[::-1], 'coat', (True, True), 70, grain=1)
    for s in (-1, 1): k.tube(curve([V(x + s * .15, y - .10, .060), V(x + s * .215, y - .25, .066), V(x + s * .225, y - .48, .080), V(x + s * .205, y - .66, .092)], 2), [.062, .062, .058, .052, .050, .046, .046], 'coat', 10)
    k.tube([V(x - .06, y - .03, .09), V(x - .02, y - .20, .128), V(x + .0, y - .55, .135), V(x + .01, y - .88, .138)], [.010, .012, .011, .010], 'coat', 6)
    for t in (.24, .40, .56): k.bolt((x + .028, y - t, .128), (0, 0, 1), .010, 'boot')
def tweed(tone):
    f = lambda g: fbm(_o(g) * V(260, 260, 90), 2)
    def c(g): a = f(g); b = fbm(_o(g) * 9, 3); C = np.asarray(tone) * (.55 + .75 * a + .35 * b)[:, None]; C = mix(C, C * V(1.3, 1.2, .95), step(.4, .9, g.edge) * .5); C, r = _grime(g, C, np.full(len(a), .95), .9); return C, r, np.zeros(len(a))
    return c, lambda g: .0008 * f(g) + .002 * fbm(_o(g) * 14, 2)
def coal():
    def c(g): p = _o(g); a = fbm(p * 30, 4); C = np.tile((.045, .040, .038), (len(p), 1)) * (.6 + a)[:, None]; C = mix(C, (.42, .40, .38), step(.58, .72, fbm(p * 24 + 9, 4)) * clamp(g.n[:, 1], 0, 1)); return C, np.full(len(p), .9), np.zeros(len(p))
    return c, lambda g: .004 * fbm(_o(g) * V(40, 40, 60), 4)
def bread():
    def c(g): p = _o(g); a = fbm(p * 30, 4); C = mix(np.tile((.21, .115, .050), (len(p), 1)), (.47, .32, .165), a); return C * (.7 + .5 * g.ao)[:, None], np.full(len(p), .8), np.zeros(len(p))
    return c, lambda g: .002 * fbm(_o(g) * 60, 3)
def onion():
    def c(g): p = _o(g); t = np.arctan2(g.q[:, 0], g.q[:, 1]); C = mix(np.tile((.27, .115, .045), (len(p), 1)), (.47, .27, .115), .5 + .5 * np.sin(t * 16 + 3 * fbm(p * 30, 2))); C, r = _grime(g, C, np.full(len(p), .35), .8); return C, r, np.zeros(len(p))
    return c, None
def twist():
    """Three strands, for a tube whose part axes are of no use: works from the place in the world."""
    def f(g): return np.abs(np.sin((g.w[:, 0] + g.w[:, 1] * 1.3 + g.w[:, 2]) * 190 + 3 * fbm(g.w * 30, 2)))
    def c(g): a = f(g); C = mix(np.tile((.20, .145, .085), (len(a), 1)), (.56, .45, .29), a) * (.8 + .4 * fbm(g.w * 80, 2))[:, None]; C, r = _grime(g, C, np.full(len(a), .92), .8); return C, r, np.zeros(len(a))
    return c, lambda g: .003 * f(g)
def dial():
    """A clock face for a disc of 50 mm: numerals as strokes, stopped at ten to four."""
    def c(g):
        q = g.q[:, :2]; r = np.hypot(q[:, 0], q[:, 1]) / .050; t = np.arctan2(q[:, 1], q[:, 0]); C = np.tile((.72, .68, .56), (len(r), 1)) * (.85 + .3 * fbm(g.w * 60, 3))[:, None]; h = np.abs((t / (np.pi / 6) + .5) % 1 - .5) * np.pi / 6 * r
        ink = ((r > .68) & (r < .88) & (h < .030)) | (np.abs(r - .93) < .012)
        for a, L, w in ((.35, .50, .035), (2.2, .74, .024)): d = V(np.cos(a), np.sin(a)); u = (q @ d) / .050; v = np.abs(q[:, 0] * d[1] - q[:, 1] * d[0]) / .050; ink |= (u > -.1) & (u < L) & (v < w)
        C[ink] = (.05, .045, .04); return C, np.full(len(r), .3), np.zeros(len(r))
    return c, None
def portrait(im, d):
    from PIL import ImageFilter
    W, H = im.size; d.rectangle((0, 0, W, H), fill=(196, 176, 140)); d.rectangle((14, 14, W - 14, H - 14), fill=(120, 100, 76)); d.ellipse((W * .20, H * .55, W * .80, H * 1.2), fill=(52, 42, 34)); d.ellipse((W * .36, H * .20, W * .64, H * .55), fill=(186, 160, 124)); d.pieslice((W * .33, H * .14, W * .67, H * .46), 180, 360, fill=(46, 38, 30)); d.rectangle((W * .26, H * .285, W * .74, H * .31), fill=(46, 38, 30)); im.paste(im.filter(ImageFilter.GaussianBlur(2)))
def almanac(im, d):
    W, H = im.size; d.rectangle((0, 0, W, H), fill=(222, 208, 174)); d.rectangle((20, 24, W - 20, 330), fill=(120, 132, 112)); d.polygon([(20, 250), (170, 170), (330, 225), (500, 150), (500, 330), (20, 330)], fill=(122, 98, 58)); [d.line((20 + i * 48, 330, 200 + i * 12, 232), fill=(92, 70, 40), width=5) for i in range(11)]; d.ellipse((370, 60, 430, 120), fill=(226, 190, 120)); d.rectangle((282, 150, 290, 300), fill=(40, 32, 24)); d.rectangle((244, 176, 328, 184), fill=(40, 32, 24)); d.ellipse((272, 128, 300, 158), fill=(40, 32, 24))
    write_lines(d, W, [(366, 'BRAMWELL & DAUGHTER', 34, (110, 30, 24)), (400, 'seeds, feed and fencing', 24), (446, 'OCTOBER', 44)])
    for i, w in enumerate('SMTWTFS'): d.text((58 + i * 67, 490), w, fill=(110, 30, 24), font=letters(26), anchor='mm')
    for n in range(1, 32):
        i = n + 2; x, y = 58 + (i % 7) * 67, 530 + (i // 7) * 42; d.text((x, y), str(n), fill=(44, 36, 30), font=letters(28, False), anchor='mm')
        if n < 23: d.line((x - 16, y - 13, x + 16, y + 13), fill=(60, 60, 110), width=3)

def shell():
    """What the hut is from outside: roof (a node of its own, it gets pecked), gutter, quoins, chimney, step, a butt, a bench."""
    X0, X1, Z0, Z1, EAVE, RIDGE, ZR = H_(); k = Kit(); r = np.random.RandomState(17); OUT = .34; OW, OE, OF, OB = X0 - OUT, X1 + OUT, Z0 - OUT, Z1 + OUT; run = np.hypot(RIDGE - EAVE, ZR - Z0) + .42; cx = (X0 + X1) / 2; W = X1 - X0 + 1.0; a = np.arctan2(RIDGE - EAVE, ZR - Z0)
    with k.node('roof'):
        for s, d in ((-1, 1.), (1, .55)):
            up = V(0, np.sin(a), -s * np.cos(a)); out = V(0, np.cos(a), s * np.sin(a)); m = np.eye(4); x_ = np.cross(up, out); m[:3, 0], m[:3, 1], m[:3, 2] = x_, up, out; m[:3, 3] = V(cx, RIDGE - np.sin(a) * run, ZR + s * np.cos(a) * run)       # x along the eave, y up the slope, z out
            with k.at(m), k.fine(d):
                y = 0.
                while y < run - .02:                                                            # boards on the rafters: what you see from inside
                    w = min(r.uniform(.135, .20), run - y); cut = r.uniform(-1., 1.)
                    for p, q in ((-W / 2 + .15, cut - .002), (cut + .002, W / 2 - .15)): k.box(((p + q) / 2, y + w / 2, r.uniform(-.0015, .0015)), (q - p, w - .007, .020), 'board', .003, 0)
                    y += w
                for i, (y0, y1, z) in enumerate(((-.06, run * .56, .045), (run * .53, run + .02, .060))):           # two rows of sheets, the upper over the lower, a few bent up at the edge
                    n = int(W / .019); X = np.linspace(-W / 2, W / 2, n); kick = .020 * step(.62, .75, fbm(np.stack([X * 1.7, X * 0 + i, X * 0], -1), 2))
                    k.grid([[V(q, yy, z + .0095 * np.sin(q * 2 * np.pi / .076) + (kick[j] if yy == y0 else 0)) for j, q in enumerate(X)] for yy in (y0, y0 + .10, y1)], 'iron_roof', 70, False, True, 0)
                    for q in np.arange(-W / 2 + .076 * 2.25, W / 2 - .05, .076 * 5): k.bolt((q, y0 + .12, z + .010), (0, 0, 1), .011, 'rusty', 'dome')
        for s in (-1, 1): [k.box((cx, RIDGE + .060 - .062 * np.sin(a) , ZR + s * .075), (W + .02, .008, .19), 'iron_ridge', .002, 0, R('x', s * a))]
        k.rod((cx - W / 2 - .01, RIDGE + .072, ZR), (cx + W / 2 + .01, RIDGE + .072, ZR), .028, 'iron_ridge', 10)
    # rafters, seen from inside and as tails under the eave
    for s in (-1, 1):
        up = V(0, np.sin(a), -s * np.cos(a)); n = V(0, -np.cos(a), -s * np.sin(a))
        for q in (-1.62, -.75, .05, .62, 1.45) + (X0 - .28, X1 + .28):
            p0 = V(q, RIDGE, ZR) - up * (run - .03) + n * .057; p1 = V(q, RIDGE, ZR) - up * .04 + n * .057; k.box((p0 + p1) / 2, (.068, .092, np.linalg.norm(p1 - p0)), 'beam', .008, 2, look((0, 0, 0), up))
        for q in (cx - W / 2 + .13, cx + W / 2 - .13): p0 = V(q, RIDGE, ZR) - up * (run + .01) + n * .060; p1 = V(q, RIDGE, ZR) + n * .060 - up * .01; k.box((p0 + p1) / 2, (.026, .165, np.linalg.norm(p1 - p0)), 'board', .005, 2, look((0, 0, 0), up))          # barge boards
    # gutter along the front, down into a butt
    ey = RIDGE - np.sin(a) * run - .010; ez = ZR - np.cos(a) * run - .065; t = np.linspace(np.pi, 2 * np.pi, 7); drop = lambda q: .035 * (cx + W / 2 - q) / W
    k.loft([[V(q, ey + .052 * np.sin(u) - drop(q), ez + .052 * np.cos(u)) for u in t] + [V(q, ey + .046 * np.sin(u) - drop(q), ez + .046 * np.cos(u)) for u in t[::-1]] for q in np.linspace(cx - W / 2 + .05, cx + W / 2 - .05, 6)], 'rusty', (True, True), 50, grain=0)
    for q in np.arange(cx - W / 2 + .3, cx + W / 2, .85): k.box((q, ey + .012, ez + .06), (.022, .005, .15), 'iron', .001, 2)
    bx, bz = OW + .30, OF - .27; k.tube([V(bx - .05, ey - .07, ez), V(bx - .05, ey - .16, ez), V(bx - .02, ey - .26, ez + .10), V(bx, ey - .42, ez + .12), V(bx, .92, ez + .10), V(bx, .86, ez + .04)], .034, 'rusty', 9)
    with k.at(T(bx, -.10, bz)):
        prof = [(.245, .86), (.268, .66), (.283, .43), (.268, .20), (.245, .0)]; n = 18
        for j in range(n):
            q0, q1 = (j + .03) / n * 6.2832, (j + .97) / n * 6.2832; k.loft([[V(R_ * np.cos(q0), y, R_ * np.sin(q0)), V((R_ + .004) * np.cos((q0 + q1) / 2), y, (R_ + .004) * np.sin((q0 + q1) / 2)), V(R_ * np.cos(q1), y, R_ * np.sin(q1)), V((R_ - .022) * np.cos(q1), y, (R_ - .022) * np.sin(q1)), V((R_ - .022) * np.cos(q0), y, (R_ - .022) * np.sin(q0))] for R_, y in prof], 'stave', (True, True), 40, grain=1)
        for y, R_ in ((.74, .262), (.55, .279), (.30, .279), (.10, .260)): k.lathe([(R_ - .004, y + .020), (R_ + .006, y + .019), (R_ + .006, y - .019), (R_ - .004, y - .020)], 'rusty', 22, 40)
        k.lathe([(.0, .775), (.245, .775)], 'water', 18)
    # quoins and other dressed stones: corners, the sides of the door and of the window, sills, the step
    for q, sx in ((OW, 1), (OE, -1)):
        y = -.12; i = 0
        while y < 1.80: h = min(r.uniform(.22, .30), 1.875 - y); L, D_ = ((.42, .26), (.26, .42))[i % 2]; k.box((q + sx * (L / 2 - .022), y + h / 2, OF + D_ / 2 - .022), (L, h - .012, D_), 'quoin', .022, 0); y += h; i += 1
    y = -.02
    for i, (sx, q) in enumerate(((-1, .90), (1, 1.62))):
        y = -.10; j = i
        while y < 1.80: h = min(r.uniform(.24, .32), 1.875 - y); L = (.30, .17)[j % 2]; k.box((q + sx * (L / 2 + .002), y + h / 2, OF + .055), (L, h - .012, .15), 'quoin', .018, 0); y += h; j += 1
    k.box((0, .925, OF + .06), (1.02, .105, .20), 'quoin', .018, 0); k.box((1.26, -.055, OF - .20), (1.02, .12, .44), 'quoin', .022, 0)
    # the stack: a string course, a cap, two pots
    sx, sz = X0 - .92, .14
    for y, g, h in ((3.42, .045, .075), (3.70, .06, .09), (3.79, .02, .07)): k.box((sx, y, sz), (.72 + 2 * g, h, .936 + 2 * g), 'quoin', .018, 0)
    for q in (-.21, .21):
        with k.at(T(sx, 3.80, sz + q)): k.lathe([(.090, .40), (.118, .40), (.126, .375), (.112, .34), (.108, .30), (.132, .03), (.140, .0)], 'pot', 14, 50); k.lathe([(.0, .30), (.090, .40)], 'soot', 14)
    # a bench by the wall, a bucket, a spade and a fork
    with k.at(T(-1.15, -.10, OF - .22) @ R('y', .02)):
        k.box((0, .43, 0), (1.05, .045, .27), 'grey', .008, 0); [k.box((q, .21, 0), (.05, .42, .23), 'grey', .008, 1) for q in (-.38, .38)]; k.box((0, .30, 0), (.72, .06, .03), 'grey', .005, 0)
    with k.at(T(.45, -.10, OF - .20)): k.lathe([(.118, .245), (.126, .250), (.128, .245), (.124, .235), (.098, .014), (.100, .0), (.0, .0)], 'tin', 18, 40); k.lathe([(.0, .03), (.094, .03), (.118, .245)], 'tin', 18, 60); k.tube(curve([V(-.122, .225, 0), V(-.128, .15, .10), V(-.05, .125, .155), V(.05, .125, .155), V(.128, .15, .10), V(.122, .225, 0)], 3), .0035, 'rusty', 5)
    for x_, lean, kind in ((1.94, .04, 0), (1.80, -.05, 1)):
        with k.at(T(x_, -.10, OF - .15) @ R('z', lean) @ R('x', .11)):
            k.rod((0, .30, 0), (0, 1.02, 0), .015, 'grey', 8); k.box((0, 1.04, 0), (.13, .032, .028), 'grey', .010, 0); k.tube([V(0, .22, .0), V(0, .34, .0)], .019, 'rusty', 8)
            if kind: [k.tube(curve([V(q * .3, .225, 0), V(q, .19, -.012), V(q, .10, -.02), V(q * .95, .0, -.010)], 2), [.006, .006, .006, .006, .005, .004, .002], 'rusty', 5) for q in (-.075, -.025, .025, .075)]
            else: k.box((0, .115, -.006), (.17, .24, .005), 'rusty', .002, 1)
    k.bake('hut_out', 1024, dict(board=wood((.37, .285, .20), (.15, .11, .075), grey=.25, crack=1.), beam=wood((.27, .195, .13), (.10, .068, .044), grey=.15, crack=1.), grey=wood((.47, .43, .37), (.22, .19, .155), grey=.75, crack=1.), stave=wood((.34, .29, .235), (.15, .12, .095), grey=.6, crack=1.), iron_roof=sheet(), iron_ridge=sheet(False), quoin=stone((.40, .385, .355), .35, .8), pot=flat((.42, .235, .16), .85, 0, 1.4), soot=flat((.02, .018, .017), .95), water=flat((.03, .035, .03), .06, 0, 0.)), 36, .012, .9, None, -.1, [(x, y, z) for x in (-3, 0, 3) for y in (1.0, 1.8) for z in (-9, -4, -2.2)] + [(0, 1.6, .2), (-.3, 1.0, 1.2), (.6, 1.6, 1.0)], .3, keep=('roof',))
def sheet(waves=True):
    """Corrugated iron: galvanised once, rust from the laps and the nails down."""
    def c(g):
        p = g.w; a = fbm(p * V(2.2, .9, .9) + 3, 4); b = fbm(p * 14, 3); f = fbm(p * 60, 2); s = clamp(step(.40, .66, a + .35 * (b - .5)) + .35 * (1 - g.cav), 0, 1); C = V(.34, .345, .35) * (.7 + .45 * b)[:, None]; R0 = mix(np.tile((.20, .095, .052), (len(p), 1)), (.40, .21, .115), f); C = mix(C, R0, s)
        if waves: C = C * (.86 + .14 * np.sin(p[:, 0] * 2 * np.pi / .076))[:, None]
        C, r = _grime(g, C, .50 + .4 * s, .8); return C, r, clamp(.6 * (1 - s), 0, 1)
    return c, lambda g: .0006 * fbm(g.w * 50, 3)

def lantern():
    """The storm lantern on the tie beam: origin at the hook. Nodes: lamp, globe (glass), flame."""
    k = Kit()
    with k.node('lamp'):
        k.tube(curve([V(0, .012, 0), V(0, -.012, 0), V(.012, -.024, 0), V(.0, -.036, 0), V(-.010, -.026, 0)], 3), .0028, 'iron', 6)
        k.tube([V(np.cos(t) * .074, -.105 + np.sin(t) * .075, 0) for t in np.linspace(.15, np.pi - .15, 12)], .0022, 'wire', 5)
        k.lathe([(.0, -.078), (.016, -.080), (.020, -.088), (.036, -.094), (.040, -.100), (.034, -.104), (.034, -.116), (.045, -.121), (.047, -.127), (.036, -.131), (.030, -.140), (.0, -.139)], 'paint', 26, 35); [k.bolt((.035 * np.cos(t), -.110, .035 * np.sin(t)), (np.cos(t), 0, np.sin(t)), .0035, 'black', 'dome') for t in np.arange(8) / 8 * 6.2832]
        for s in (-1, 1): k.tube(curve([V(s * .034, -.110, 0), V(s * .066, -.113, 0), V(s * .077, -.135, 0), V(s * .077, -.250, 0), V(s * .072, -.283, 0), V(s * .050, -.292, 0)], 3), .0072, 'paint', 8, flat=.8); k.tube([V(s * .0775, -.150, 0), V(s * .083, -.146, 0), V(s * .083, -.138, 0), V(s * .077, -.134, 0)], .002, 'wire', 5)
        for t in (np.pi / 2, -np.pi / 2): k.tube([V(.074 * np.cos(q), -.195, .050 * np.sin(q) * np.sin(t)) for q in np.linspace(0, np.pi, 11)], .0016, 'wire', 5)
        k.lathe([(.026, -.253), (.031, -.256), (.031, -.264), (.020, -.268), (.020, -.274), (.050, -.280), (.064, -.286), (.066, -.292), (.066, -.318), (.069, -.321), (.069, -.326), (.062, -.328), (.0, -.327)], 'paint', 28, 35); k.lathe([(.0, -.246), (.008, -.246), (.012, -.252), (.026, -.254)], 'brass', 16)
        with k.at(T(.045, -.279, .024)): k.lathe([(.0, .012), (.010, .011), (.011, .003), (.014, .0), (.014, -.004)], 'brass', 12)
        k.tube([V(.028, -.260, .0), V(.052, -.262, .012), V(.060, -.262, .016)], .0016, 'wire', 5)
    with k.node('globe'): k.lathe([(.028, -.136), (.034, -.150), (.042, -.176), (.045, -.198), (.042, -.222), (.033, -.244), (.029, -.254)], 'glass', 22, 80)
    with k.node('flame'): k.loft([[V(np.cos(t) * w * 1.5, y, np.sin(t) * w * .6) for t in np.arange(8) / 8 * 6.2832] for y, w in ((-.247, .003), (-.240, .0065), (-.230, .0072), (-.216, .0050), (-.203, .0022), (-.194, .0004))], 'glass', (True, True), 80)
    k.bake('hut_lamp', 512, dict(paint=paint((.16, .235, .20), .7, rust=.8), wire=iron((.25, .24, .23), .5), glass=flat((.6, .6, .55), .1)), 40, .004, .10, None, None, None, .3, keep=('globe', 'flame'))

if __name__ == '__main__':
    for q in sys.argv[1:]: globals()[q]()
