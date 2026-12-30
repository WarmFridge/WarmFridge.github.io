#!/usr/bin/env python3
"""The gramophone under the clock ("No Strings Attached"): python3 tools/build_doll_gram.py
A horn gramophone from about 1908 on a small table, with her records below. The origin is on the floor under the middle of the record. The horn looks along +z.
What moves has a node of its own: disc (turns clockwise seen from above, about y), arm (about y, with the needle), crank (about x). Put in place by episodes/no_strings_attached/gramophone.gd, which has the same measurements."""
import numpy as np
from build_doll_shop import *
from build_doll_shop import _o
TOP_ = .64; BOX = TOP_ + .175                                     # the table, and the lid of the box
DISC = .0248                                                     # the record above the lid
ARM = V(0, BOX + .105, -.165); REACH = .178                       # where the arm turns, and how far it is from there to the needle
PETALS = 10

def horn_paint(tone, line=(.50, .34, .12)):
    """Lacquer with a gold line on both sides of every seam and a gold leaf in the middle of every petal.
    q holds how far from the middle of the petal (0 to 1), how far along the horn (0 to 1), and half the width of the petal there, in metres."""
    B = flat(tone, .24, 0, .5)
    def gold(g):
        a, s, w = g.q[:, 0], g.q[:, 1], g.q[:, 2]; d = (1 - a) * w; m = a * w                       # metres from the seam, and from the middle
        ln = step(.0018, .0009, np.abs(d - .0070)) * step(.50, .56, s) * step(.952, .946, s); rim_ = step(.0085, .0055, np.abs(s - .945)) * step(.0056, .0068, d)
        t = (s - .790) / .105; half_ = .0150 * np.sqrt(clamp(1 - t * t, 0, 1)) * (1 - .45 * t); lf = step(.0017, .0008, np.abs(m - half_)) * (np.abs(t) < .995); vein = step(.0016, .0008, m) * (s > .60) * (s < .845)
        return clamp(ln + rim_ + lf + vein, 0, 1) * step(.22, .36, fbm(g.w * 60, 3))
    def bare(g): s = g.q[:, 1]; return clamp(step(.70, .74, fbm(g.w * 38, 4) + .12 * step(.95, 1., s)) + step(.990, .998, s + .014 * fbm(g.w * 90, 2)), 0, 1)
    def c(g):
        C, r, z = B[0](g); s = g.q[:, 1]; k = gold(g); b = bare(g); C = C * (.80 + .40 * fbm(g.w * 9, 3))[:, None]; C = mix(C, C * .30, step(.45, .05, s)); C = mix(C, np.asarray(line) * (.8 + .5 * fbm(g.w * 200, 2))[:, None], k); C = mix(C, V(.090, .070, .052), b)
        return C, r * (1 - .3 * k) + .35 * b, z * (1 - k) + .55 * k + .25 * b
    return c, lambda g: .00030 * gold(g) - .00025 * bare(g)
def horn(k):
    """A morning glory of ten petals. It rises behind the record, bends over it and opens towards the room."""
    C = curve([V(0, BOX + .112, -.165), V(0, BOX + .165, -.174), V(0, BOX + .225, -.166), V(0, BOX + .272, -.130), V(0, BOX + .298, -.072), V(0, BOX + .312, -.006), V(0, BOX + .325, .060), V(0, BOX + .340, .125), V(0, BOX + .352, .172)], 3); n = len(C); s = np.linspace(0, 1, n)
    Rr = np.interp(s, [0, .12, .25, .37, .50, .62, .75, .875, 1], [.0125, .0150, .0195, .0275, .0410, .0620, .0960, .1450, .2080]); F = np.gradient(C, axis=0); F /= np.linalg.norm(F, axis=1)[:, None]; U = np.stack([0 * s, F[:, 2], -F[:, 1]], 1); X = V(1, 0, 0); m = 8; N = PETALS * m; ph = np.arange(N) / N * tau; a = np.abs(((np.arange(N) / m + .5) % 1) - .5) * 2; a = 1 - a                      # 1 at the seams, 0 in the middle
    P = np.zeros((n, N, 3))
    for i in range(n):
        o = step(.35, 1., s[i]); r = Rr[i] * (1 + o * (.060 * (1 - a * a) - .030)); P[i] = C[i] + (np.cos(ph) * r)[:, None] * X + (np.sin(ph) * r)[:, None] * U[i] + F[i] * (.020 * step(.86, 1., s[i]) * (1 - a * a))[:, None]
    Q = np.zeros((n, N, 3)); Q[..., 0] = a; Q[..., 1] = s[:, None]; Q[..., 2] = (Rr * np.pi / PETALS)[:, None]
    # both sides of the tin: the inner one lies a little further in
    G = np.stack([np.cross(np.gradient(P, axis=0)[i], np.roll(P[i], -1, 0) - np.roll(P[i], 1, 0)) for i in range(n)]); G /= np.linalg.norm(G, axis=2)[..., None]; sgn = np.sign(((P - C[:, None]) * G).sum(2).mean()); G *= sgn; I = P - G * .0016
    for S_, mt, fl in ((P, 'horn_out', False), (I, 'horn_in', True)):
        v, t, q = S_.reshape(-1, 3), [], Q.reshape(-1, 3)
        for i in range(n - 1):
            for j in range(N): x = [i * N + j, i * N + (j + 1) % N, (i + 1) * N + (j + 1) % N, (i + 1) * N + j]; t += [(x[0], x[1], x[2]), (x[0], x[2], x[3])]
        t = np.array(t); f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); out = np.sign((f * G.reshape(-1, 3)[t[:, 0]]).sum(1).mean()) * (-1 if fl else 1); p = k.add(v, t if out > 0 else t[:, ::-1], mt, 38); p['q'] = q; p['bent'] = True; p['stay'] = True
    for j in range(PETALS):                                                     # the seams
        i = np.unique(np.r_[np.arange(5, n, 2), n - 1]); k.tube(P[i, j * m] + G[i, j * m] * .0006, np.interp(s[i], [0, 1], [.0010, .0021]), 'bras', 5)
    k.tube(P[-1] - F[-1] * .001, .0027, 'bras', 6, closed=True, up=F[-1]); at = lambda q: (np.array([np.interp(q, s, C[:, x]) for x in range(3)]), np.interp(q, s, Rr))
    for q, w in ((.015, .008), (.30, .007)): c, r = at(q); c2, r2 = at(q + .035); d = (c2 - c) / np.linalg.norm(c2 - c); k.tube([c - d * w, c - d * w * .6, c + d * w * .6, c + d * w], [r * .95, r + .0042, r + .0046, r2 * .95], 'bras', 18, False, 50)
def table(k):
    w, d, h = .54, .46, TOP_
    k.loft([[V(sx * (w / 2 - o), h + y, sz * (d / 2 - o)) for sx, sz in ((-1, -1), (-1, 1), (1, 1), (1, -1))] for y, o in ((-.026, .016), (-.020, .006), (-.012, .001), (-.004, .0), (.0, .004))], 'mahog', (True, True), 40, grain=0)
    for sx in (-1, 1):
        for sz in (-1, 1): x, z = sx * (w / 2 - .045), sz * (d / 2 - .045); k.box((x, h - .066, z), (.040, .080, .040), 'mahog', .003, 1); turned(k, (x, h - .104, z), (x, .02, z), ((0, .016), (.02, .020), (.05, .012), (.10, .018), (.28, .0215), (.52, .014), (.66, .0125), (.70, .019), (.74, .019), (.77, .012), (.93, .0095), (.96, .0145), (1, .012)), 'mahog', 12)
    for sz in (-1, 1): k.box((0, h - .066, sz * (d / 2 - .045)), (w - .12, .062, .016), 'burl', .002, 0)
    for sx in (-1, 1): k.box((sx * (w / 2 - .045), h - .066, 0), (.016, .062, d - .12), 'burl', .002, 2)
    y = .166; k.box((0, y - .008, 0), (w - .066, .016, d - .066), 'mahog', .003, 0); r_ = np.random.RandomState(3); x = -.205
    for i in range(30):                                                                 # her records, in their paper covers
        t = r_.uniform(.0030, .0052); lean = .10 if x > .05 else r_.uniform(-.012, .012)
        if x > .165: break
        with k.at(T(x, y, .012 + r_.uniform(-.012, .014)) @ R('z', -lean)): k.box((0, .1285, 0), (t, .257, .257), ('card', 'box', 'card', 'coat_', 'green_')[r_.randint(5)], .0006, 1)
        x += t + r_.uniform(.0008, .0035) + (.004 if lean > .05 else 0)
def gram():
    k = stuff(); k.mats.update(horn_out=horn_paint((.105, .020, .018)), horn_in=horn_paint((.215, .024, .022), (.62, .42, .15)), shellac=flat((.011, .010, .010), .20, 0, .35), steel=chrome(.35), coat_=carton((.30, .20, .13), .3), green_=carton((.24, .26, .19), .3), cast=flat((.020, .019, .018), .42, 0, .8))
    with k.fine(.8): table(k)
    # ---- the box with the spring in it
    y0 = TOP_; W = .352
    k.loft([[V(sx * (W / 2 + o), y0 + y, sz * (W / 2 + o)) for sx, sz in ((-1, -1), (-1, 1), (1, 1), (1, -1))] for y, o in ((.0, .020), (.014, .022), (.020, .018), (.026, .008), (.034, .0))], 'oak', (True, False), 40, grain=0)
    for sx, sz, g in ((0, 1, 0), (0, -1, 0), (1, 0, 2), (-1, 0, 2)): n_ = V(sx, 0, sz); c = n_ * (W / 2 - .008); u = V(sz, 0, -sx) if sz else V(0, 0, 1); k.box(c + V(0, y0 + .088, 0), (W if sz else .016, .118, W if sx else .016), 'oak', .001, g); k.box(n_ * (W / 2 + .001) + V(0, y0 + .088, 0), ((W - .10) if sz else .006, .070, (W - .10) if sx else .006), 'oak', .0024, g)
    for sx in (-1, 1):
        for sz in (-1, 1): turned(k, (sx * (W / 2 - .003), y0 + .034, sz * (W / 2 - .003)), (sx * (W / 2 - .003), y0 + .145, sz * (W / 2 - .003)), ((0, .012), (.06, .013), (.10, .009), (.16, .011), (.5, .0125), (.84, .011), (.90, .009), (.94, .013), (1, .012)), 'oak', 10)
    k.loft([[V(sx * (W / 2 + o), y0 + y, sz * (W / 2 + o)) for sx, sz in ((-1, -1), (-1, 1), (1, 1), (1, -1))] for y, o in ((.142, .0), (.148, .010), (.156, .018), (.166, .021), (.172, .019), (.175, .012))], 'oak', (False, True), 40, grain=0)
    name = art(512, 128, lambda d, a, b: (d.ellipse([a * .02, b * .05, a * .98, b * .95], outline=(60, 36, 14, 255), width=int(b * .05)), d.text((a / 2, b * .5), 'THE NIGHTINGALE', font=font(b * .34), fill=(52, 30, 12, 255), anchor='mm')) and None)
    a = np.arange(28) / 28 * tau; k.loft([[V(.058 * c_ * np.cos(q), y0 + .088 + .016 * c_ * np.sin(q), W / 2 + z) for q in a] for c_, z in ((1, .003), (1, .0052), (.95, .0062))], k.on('bras', P_(name, .116, .032, T(0, y0 + .088, W / 2 + .0062), deep=.004, age=.3)), (False, True), 50)
    # ---- the bracket at the back that carries the horn and the arm
    k.tube(curve([V(0, BOX - .06, -W / 2 - .010), V(0, BOX + .010, -W / 2 - .026), V(0, BOX + .060, -W / 2 - .018), V(0, BOX + .088, -.168)], 4), np.linspace(.0135, .0100, 13), 'cast', 10, flat=.7); k.box((0, BOX - .055, -W / 2 - .004), (.060, .085, .010), 'cast', .003, 1); [k.bolt((x, BOX - .055 + y, -W / 2 - .009), (0, 0, -1), .005, 'bras') for x in (-.02, .02) for y in (-.028, .028)]
    with k.at(T(0, BOX, ARM[2])): k.lathe([(.0, .1165), (.0135, .1165), (.0160, .113), (.0160, .101), (.0195, .098), (.0195, .088), (.0145, .084), (.0, .083)], 'bras', 20)
    with k.fine(1.35): horn(k)
    # ---- on the lid: the lever that starts it, and needles in a cup
    with k.at(T(.135, BOX, .135)): k.lathe([(.0, .006), (.012, .006), (.014, .004), (.014, .0)], 'steel', 16); k.rod((0, .007, 0), (-.030, .010, .012), .0022, 'steel', 6); blob(k, (-.032, .0105, .0128), .0042, 'steel', 8, 6)
    with k.at(T(-.138, BOX, .138)): k.lathe([(.0, .0028), (.0130, .0030), (.0145, .0080), (.0165, .0085)], 'steel', 18); k.lathe([(.0165, .0085), (.0185, .0060), (.0195, .0)], 'steel', 18); r_ = np.random.RandomState(2); [k.rod((r_.uniform(-.006, .006) - .005 * np.cos(q), .0040 + .0008 * i_, r_.uniform(-.006, .006) - .005 * np.sin(q)), (.006 * np.cos(q), .0052 + .0008 * i_, .006 * np.sin(q)), .0006, 'steel', 4, 0) for i_, q in enumerate(r_.uniform(0, tau, 7))]
    # ---- the record on its plate
    def face(d, a, b):
        c = a / 2; rs = np.random.RandomState(1)
        for i in range(260): r = c * (.985 - i / 260 * .60); v = int(13 + 5 * np.sin(i * .9) + rs.uniform(-3, 5) + (10 if i in (70, 133, 134, 190) else 0)); d.ellipse([c - r, c - r, c + r, c + r], fill=(v, v, v, 255))
        r = c * .338; d.ellipse([c - r, c - r, c + r, c + r], fill=(104, 20, 18, 255)); r = c * .322; d.ellipse([c - r, c - r, c + r, c + r], outline=(196, 152, 70, 255), width=int(a * .004)); r = c * .10; d.ellipse([c - r, c - r, c + r, c + r], outline=(196, 152, 70, 255), width=int(a * .002)); g = (214, 172, 88, 255)
        d.text((c, c - a * .115), 'NIGHTINGALE', font=font(a * .030), fill=g, anchor='mm'); d.text((c, c - a * .075), 'RECORDS', font=font(a * .015), fill=g, anchor='mm'); d.text((c, c + a * .066), 'A BROKEN DOLL', font=font(a * .030), fill=g, anchor='mm'); d.text((c, c + a * .097), 'Song, with orchestra', font=font(a * .017), fill=g, anchor='mm'); d.text((c, c + a * .122), '1917', font=font(a * .015), fill=g, anchor='mm')
        for s_ in (-1, 1): d.line([(c + s_ * a * .05, c), (c + s_ * a * .14, c)], fill=g, width=int(a * .002))
        for i in range(3): r = c * (.93 - i * .19); q = rs.uniform(0, 360); d.arc([c - r, c - r, c + r, c + r], q, q + 24, fill=(46, 44, 42, 255), width=2)
    with k.node('disc'), k.fine(1.5), k.at(T(0, BOX, 0)):
        k.lathe([(.0, .0215), (.1270, .0215), (.1285, .0205), (.1285, .0130), (.1270, .0120), (.0, .0120)], 'felt', 44); k.lathe([(.1286, .0205), (.1296, .0195), (.1296, .0135), (.1286, .0125)], 'steel', 44)
        k.lathe([(.0, DISC), (.0420, DISC), (.1230, DISC), (.1252, DISC - .0008), (.1252, DISC - .0024), (.1235, DISC - .0032), (.0, DISC - .0032)], k.on('shellac', P_(art(1024, 1024, face), .2504, .2504, T(0, DISC, 0) @ R('x', -HP), deep=.004, age=.06)), 56); k.rod((0, DISC - .002, 0), (0, DISC + .008, 0), .0034, 'steel', 10, .0012)
    k.pivot['disc'] = V(0, BOX, 0)
    # ---- the arm: hangs from its joint, at rest it points along +z
    with k.node('arm'), k.fine(1.8), k.at(T(*ARM)):
        k.tube(curve([V(0, .0, .0), V(0, .003, .030), V(0, .003, .085), V(0, -.004, .125), V(0, -.022, .150), V(0, -.034, .152)], 4), np.linspace(.0098, .0062, 21), 'steel', 12); k.lathe([(.0, .013), (.0125, .012), (.0135, .008), (.0135, -.009), (.0, -.010)], 'bras', 18)
        with k.at(T(0, -.041, .158) @ R('y', HP)): k.loft([[V(r * np.cos(q), r * np.sin(q), z) for q in np.arange(28) / 28 * tau] for r, z in ((.0205, -.0085), (.0240, -.0070), (.0248, -.0040), (.0248, .0035), (.0238, .0060), (.0205, .0066), (.0195, .0052))], 'steel', (True, False), 40); k.lathe([(.0, .0)], 'steel') if False else k.loft([[V(r * np.cos(q), r * np.sin(q), .0050) for q in np.arange(20) / 20 * tau] for r in (.0198, .004)], 'china', (False, True), 40)
        k.rod((.0085, -.041, .158), (.0070, -.066, .164), .0011, 'steel', 6, 0); k.rod((.004, -.064, .160), (.004, -.071, .1665), .0030, 'steel', 8); k.rod((.002, -.0690, .1650), (.0, -.0800, REACH), .0008, 'steel', 5, 0, .0003)
    k.pivot['arm'] = ARM
    # ---- the crank, on the right
    with k.node('crank'), k.fine(1.3), k.at(T(W / 2, y0 + .088, .035)): k.rod((-.020, 0, 0), (.046, 0, 0), .0050, 'steel', 10); k.tube(curve([V(.040, .0, 0), V(.047, -.010, .0), V(.049, -.050, .0), V(.050, -.082, .0)], 3), .0046, 'steel', 8); turned(k, (.046, -.082, 0), (.104, -.082, 0), ((0, .006), (.06, .0085), (.25, .0115), (.6, .0125), (.88, .010), (1, .005)), 'black', 12); k.lathe([(.0, .0)], 'steel') if False else k.tube([V(.0005, 0, 0), V(.004, 0, 0)], .0125, 'bras', 16)
    k.pivot['crank'] = V(W / 2, y0 + .088, .035)
    k.bake('shop_gram', 2048, None, 40, .010, floor=0., eyes=[(x, y, z) for x in (-1.7, -.9, -.2, .3) for y in (1.0, 1.7) for z in (1.4, 2.4)], away=.35, loose=('disc', 'arm', 'crank'), keep=('disc', 'arm', 'crank'))
if __name__ == '__main__': gram()
