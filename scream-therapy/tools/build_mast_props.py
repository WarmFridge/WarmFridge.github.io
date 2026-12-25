#!/usr/bin/env python3
"""What stands at the foot of the mast in Warning Light, in full detail: the riggers' car, the little brick house with its transmitter, the winch, the fence, the blocks the stays are
tied to, and the village and trees round about. Made with tools/hard.py.  python3 tools/build_mast_props.py car hut site anchors country places ground
(ground after build_mast_textures.py site, which wants the shadows of car, hut and site first)"""
import os, sys, json; import numpy as np
from hard import *; from hard import _grime, _o
import build_field_props as F
HERE = os.path.dirname(os.path.abspath(__file__)); SUN = V(-.459, .30, .888)                          # from the scene: the way to the sun at the start
CAR, YAW = V(-6.0, 0, 10.6), .42                                                                     # where the car stands, from the foot of the mast
both = [S(1), S(-1, 1, 1)]

# ---------------------------------------------------------------- the car
def car():
    """An old estate car, nose towards -z. The skin is stretched between real body lines, so panels are curved, the wheels sit in arches and you look in through the glass."""
    k = Kit(); r = np.random.RandomState(4); AX, WR, AR = (-1.32, 1.30), .315, .365
    # the outline from above, at its widest: middle of the nose, round the corner, along the side, round the tail
    nose = curve([V(0, -2.17, 0), V(.30, -2.155, 0), V(.52, -2.115, 0), V(.67, -2.045, 0), V(.765, -1.93, 0), V(.805, -1.78, 0)], 2); tail = curve([V(.812, 1.80, 0), V(.79, 1.98, 0), V(.735, 2.11, 0), V(.62, 2.185, 0), V(.33, 2.225, 0), V(0, 2.235, 0)], 2)
    side_x = lambda z: float(np.interp(z, [-1.78, -1.32, -.8, 0, .8, 1.30, 1.80], [.805, .826, .834, .838, .834, .828, .812]))
    arc = lambda c: [c - AR * np.cos(t) for t in np.linspace(0, np.pi, 13)]
    zs = arc(AX[0]) + [-.82, -.62, -.40, -.15, .10, .35, .60, .80] + arc(AX[1]); line = [q[:2] for q in nose] + [V(side_x(z), z) for z in zs] + [q[:2] for q in tail]; line = np.array(line); n0 = len(nose); n1 = n0 + len(zs)
    d = np.gradient(line, axis=0); out = np.stack([d[:, 1], -d[:, 0]], -1); out /= np.linalg.norm(out, axis=1)[:, None]; out[0], out[-1] = (0, -1), (0, 1)
    belt = lambda z: float(np.interp(z, [-2.17, -2.05, -1.80, -1.32, -.90, -.62, 0, .8, 1.6, 2.24], [.700, .725, .772, .838, .888, .922, .938, .950, .962, .972]))
    lean = lambda f, z: np.interp(f, [0, .10, .24, .42, .60, .70, .80, .90, .96, 1.], [-.060, -.026, -.008, 0, -.001, -.004, -.010, -.020, -.032, -.055]) - (.030 * step(.45, 1., f) * step(-1.9, -2.1, z))
    def bottom(z):
        for c in AX:
            if abs(z - c) <= AR + 1e-6: return max(.205, WR - .02 + np.sqrt(max(AR * AR - (z - c) ** 2, 0)))
        return .205
    fr = np.array([0, .10, .24, .42, .60, .70, .80, .90, .96, 1.])
    def skin(i, f, o=0.): z = line[i, 1]; y = .205 + (belt(z) - .205) * f; p = line[i] + out[i] * (lean(f, z) + o); return V(p[0], y, p[1])
    def flank(z, y, o=0.):                                                              # a point on the side, for all that sits on it
        f = (y - .205) / (belt(z) - .205); return V(side_x(z) + lean(f, z) + o, y, z)
    def front(x, y, o=0., rear=False):
        q = tail[::-1] if rear else nose; z = float(np.interp(abs(x), q[:, 0], q[:, 1])); f = (y - .205) / (belt(z) - .205); s = 1 if rear else -1; return V(x, y, z + s * (lean(f, z) + o))
    rows = []
    for i in range(len(line)):
        z = line[i, 1]; b = bottom(z); f0 = (b - .205) / (belt(z) - .205); rows.append([skin(i, f0 + (1 - f0) * f) for f in fr])
    B = np.array(rows).transpose(1, 0, 2); top = B[-1]
    for m in both:
        with k.at(m):
            k.grid(B, 'body', 40); k.grid([B[0], B[0] * V(.93, 1, .985) + V(0, .012, 0)], 'under', 40, flip=True)                                # the lower edge, turned in
            for c in AX:                                                                                                                             # wheel house, and the lip of the arch
                t = np.linspace(-.12, np.pi + .12, 14); k.grid([[V(x, WR - .02 + (AR + .012) * np.sin(a), c - (AR + .012) * np.cos(a)) for a in t] for x in (.80, .46)], 'under', 60, flip=False)
                k.grid([[V(.465, .20 + q * (WR - .02 + AR * np.sin(a) - .20), c - AR * np.cos(a)) for a in np.linspace(0, np.pi, 9)] for q in (0, 1)], 'under', 30); t = np.linspace(.0, np.pi, 17); k.tube([flank(c - AR * np.cos(a), WR - .02 + AR * np.sin(a) if a not in (0, np.pi) else .24, .002) for a in t], .010, 'body', 5)
            # bonnet edge to screen, the crease above the lamps
            j0 = int(np.argmin(np.hypot(line[:n0, 0] - .67, line[:n0, 1] + 2.045))); j1 = int(np.argmin(np.abs(line[n0:n1, 1] + .82))) + n0; k.tube([top[i] + V(-.004, .002, 0) for i in range(j0, j1 + 1)], .0045, 'gap', 4)
            # doors: the gap round them, and round the filler flap
            f_ = [flank(z, y, .001) for z, y in [(-.655, .915), (-.70, .75), (-.715, .52), (-.69, .33), (-.64, .262), (-.40, .245), (0, .243), (.19, .245), (.225, .30), (.235, .55), (.24, .925)]]; k.tube(curve(f_, 2), .0055, 'gap', 4)
            k.tube(curve([flank(z, y, .001) for z, y in [(.23, .262), (.50, .245), (.72, .25), (.815, .33), (.875, .50), (.955, .62), (1.05, .70), (1.085, .80), (1.09, .945)]], 2), .0055, 'gap', 4); k.tube([flank(1.52 + .075 * np.cos(a), .80 + .075 * np.sin(a), .0005) for a in np.arange(14) / 14 * 6.283], .0035, 'gap', 4, closed=True)
            for z0, z1, y in ((.02, .19, .845), (.83, 1.0, .855)):                                                                                   # handles in their dishes
                k.grid([[flank(z, y + dy, .0015) for z in np.linspace(z0 + .02, z1 - .02, 5)] for dy in (.022, -.022)], 'gap', 30, flip=True); k.tube([flank(z0 + (z1 - z0) * q, y + .010, o) for q, o in ((0, .002), (.10, .024), (.5, .029), (.90, .024), (1, .002))], .0095, 'trim_', 6, flat=.8)
            k.bolt(flank(.215, .80, 0), (1, 0, 0), .009, 'chrome')
            # the rubbing strip, along doors and wings
            for z0, z1 in ((-.93, -.735), (-.695, .215), (.25, .885)): k.loft([[flank(z, .555 + dy, o) for dy, o in ((-.026, -.002), (-.020, .013), (.020, .013), (.026, -.002))] for z in np.linspace(z0, z1, 7)], 'trim_', (True, True), 30)
            # bumpers, one piece of grey plastic round each corner
            for a, b in ((0, n0 + 1), (n1 - 1, len(line))):
                ix = range(a, b); pr = [(-.03, .235), (.018, .238), (.046, .262), (.056, .32), (.058, .40), (.052, .462), (.034, .492), (-.02, .505)]; k.grid([[V(*(np.array([line[i, 0], line[i, 1]]) + out[i] * o)[[0]], y, (line[i] + out[i] * o)[1]) for i in ix] for o, y in pr], 'plastic', 40)
                k.grid([[V((line[i] + out[i] * o)[0], y, (line[i] + out[i] * o)[1]) for i in ix] for o, y in ((.0595, .372), (.064, .380), (.064, .412), (.0585, .420))], 'trim_', 40)
            e = V(side_x(-1.70) + .04, 0, -1.70)
            # mirror
            k.loft([[V(.845 + a, .985 + b, -.500 - q) for a, b in ((-.02, -.03), (.02, -.03), (.02, .03), (-.02, .03))] for q in (0, .06)], 'trim_', (True, True), 40); k.tube([V(.80, .965, -.53), V(.845, .985, -.53)], .020, 'trim_', 6)
            with k.at(T(.925, 1.015, -.52)): k.loft([[V(.088 * s * np.sign(np.cos(a)) * abs(np.cos(a)) ** .6, .060 * s * np.sign(np.sin(a)) * abs(np.sin(a)) ** .6, z) for a in np.arange(14) / 14 * 6.283] for s, z in ((.25, -.085), (.72, -.075), (.95, -.045), (1., .0), (1., .022), (.93, .028))], 'body', (True, False), 50); k.box((0, 0, .022), (.155, .100, .006), 'mirror', 0, 0)
    # the front between the lamps: a dark mouth with slats in it, in a frame
    k.grid([[front(x, y, .003) for x in np.linspace(-.40, .40, 9)] for y in (.545, .665)], 'gap', 40, flip=False)
    for y in (.560, .583, .606, .629, .652): k.tube([front(x, y, .008) for x in np.linspace(-.40, .40, 9)], .0065, 'plastic', 4, flat=1.5)
    P = [front(x, .541, .008) for x in np.linspace(-.415, .415, 9)] + [front(x, .672, .008) for x in np.linspace(.415, -.415, 9)]; k.tube(P, .0085, 'chrome', 5, closed=True);
    with k.at(look(front(0, .608, .012), (0, .05, -1))): k.to(R('x', np.pi / 2)); k.lathe([(.0, .010), (.030, .009), (.036, .004), (.037, -.006)], 'chrome', 14, 50)
    k.grid([[front(x, y, .0590) for x in np.linspace(-.34, .34, 7)] for y in (.268, .345)], 'gap', 40)                                             # the slot in the bumper
    for y in (.287, .306, .325): k.tube([front(x, y, .061) for x in np.linspace(-.34, .34, 7)], .0045, 'trim_', 4)
    for s in (-1, 1):                                                                                                                                # headlamps, wrapped round the corners, and the tail lamps
        with k.at(R('y', np.pi)): k.fine(1.4).__enter__(); k.grid([[front(-x, y, .006) * V(-1, 1, -1) for x in (np.linspace(.44, .745, 9) if s < 0 else np.linspace(-.745, -.44, 9))] for y in (.548, .682)], 'lamp' if s > 0 else 'lampm', 60, flip=True, grain=1)
        k._den = 1.; ln = [front(s * x, .545, .007) for x in np.linspace(.435, .750, 8)] + [front(s * x, .686, .007) for x in np.linspace(.750, .435, 8)]; k.tube(ln, .006, 'gap', 4, closed=True)
        k.grid([[front(x, y, .007, True) for x in (np.linspace(.545, .775, 9) if s > 0 else np.linspace(-.775, -.545, 9))] for y in (.60, .90)][::-1], 'tail' if s > 0 else 'tailm', 60, flip=False, grain=1)
        ln = [front(s * x, .597, .007, True) for x in np.linspace(.54, .778, 7)] + [front(s * x, .903, .007, True) for x in np.linspace(.778, .54, 7)]; k.tube(ln, .006, 'gap', 4, closed=True); [k.tube([front(s * x, y, .010, True) for x in np.linspace(.545, .775, 6)], .0032, 'tail_', 4) for y in np.arange(.625, .89, .025)]
    # bonnet: one skin from the nose to the screen, with a raised middle
    L = top[j0:j1 + 1]; M = np.concatenate([(top[1:j0 + 1] * V(-1, 1, 1))[::-1], top[0:j0 + 1]]); cowl = np.array([V(x, .922 + .034 * (1 - (x / .78) ** 2), -.82 - .10 * (1 - (x / .78) ** 2)) for x in np.linspace(-1, 1, 25) * L[-1, 0]]); cowl[0], cowl[-1] = L[-1] * V(-1, 1, 1), L[-1]
    bul = lambda u, v: .026 * (4 * u * (1 - u)) ** .55 * (4 * min(v + .02, .5) * (1 - min(v + .02, .5))) ** .7 * (1 - .55 * step(.6, 1, v)) + .007 * (step(.20, .235, u) - step(.765, .80, u)) * step(0, .12, v) * step(1, .9, v)
    k.grid(coons(even(M, 25), cowl, even(L * V(-1, 1, 1), 15), even(L, 15), bul), 'body', 35); k.tube([q + V(0, .001, -.003) for q in even(M, 25)], .005, 'gap', 4)
    k.grid([even(cowl, 13) + V(0, .001, 0), even(cowl, 13) * V(.98, 1, 1) + V(0, .008, .10)], 'gap', 40)
    # roof, screens and posts
    hx, HZ, RZ = .565, -.10, 1.90; head = np.array([V(x, 1.372 + .022 * (1 - (x / hx) ** 2), HZ - .07 * (1 - (x / hx) ** 2)) for x in np.linspace(-hx, hx, 15)]); back = np.array([V(x, 1.352 + .022 * (1 - (x / hx) ** 2), RZ + .055 * (1 - (x / hx) ** 2)) for x in np.linspace(-hx, hx, 15)])
    rail = curve([V(hx, 1.372, HZ), V(.592, 1.402, .30), V(.600, 1.412, .85), V(.592, 1.398, 1.45), V(hx, 1.352, RZ)], 4); k.grid(coons(head, back, rail * V(-1, 1, 1), rail, lambda u, v: .040 * (4 * u * (1 - u)) ** .6 * (4 * v * (1 - v)) ** .5), 'body', 40)
    k.grid(coons(head, back, rail * V(-1, 1, 1), rail) - V(0, .016, 0), 'lining', 40, flip=True)
    base = np.array([V(x, .940 + .030 * (1 - (x / .735) ** 2), -.735 - .125 * (1 - (x / .735) ** 2)) for x in np.linspace(-.735, .735, 15)]); rbase = np.array([V(x, .985, 2.085 + .075 * (1 - (x / .665) ** 2)) for x in np.linspace(-.665, .665, 15)])
    post = curve([base[-1], V(.655, 1.165, -.425), head[-1]], 5); rpost = curve([rbase[-1], V(.622, 1.18, 2.005), back[-1]], 4)
    sbelt = even([V(q[0] - .012, q[1] + .012, q[2]) for q in top[j1 + 1:n1 + 3]], 21); A_ = curve([sbelt[0], V(.690, 1.165, -.375), rail[0] + V(.008, -.012, .03)], 5); C_ = curve([sbelt[-1], V(.690, 1.175, 1.800), rail[-1] + V(.006, -.012, -.05)], 5); srail = even(np.array([A_[-1]] + [q + V(.010, -.016, 0) for q in rail[2:-2]] + [C_[-1]]), 21)
    pane_ = coons(sbelt, srail, A_, C_, lambda u, v: .016 * 4 * v * (1 - v)); U = lambda u, v, o=0.: _on(pane_, u, v, o)
    for m in both:
        with k.at(m):
            k.loft([[p + V(*q) for q in ((.018, .004, .010), (.024, -.004, .040), (-.020, -.020, .040), (-.030, .0, .005))] for p in post], 'body', (True, True), 40); k.tube([p + V(-.012, .010, -.012) for p in post], .009, 'trim_', 5)
            cr = even(C_, 9); k.grid(coons(cr, rpost, even([sbelt[-1], top[n1 + 5] * .5 + rbase[-1] * .5, rbase[-1]], 6), even([C_[-1], back[-1] + V(.014, -.004, -.02), back[-1]], 6), lambda u, v: -.018 * 4 * v * (1 - v)), 'body', 50, flip=True)
            k.tube(np.concatenate([[A_[-1] + V(.002, .010, -.02)], [q + V(.006, .001, 0) for q in rail[1:-1]], [C_[-1] + V(0, .012, .02)]]), .016, 'body', 7); k.tube([q + V(.017, .006, 0) for q in rail[1:-1]], .0045, 'gap', 4)
            k.tube([q + V(.004, -.006, 0) for q in sbelt], .010, 'trim_', 5); k.tube([U(u, .985, .004) for u in np.linspace(.01, .99, 12)], .008, 'trim_', 5); k.tube([A_[i] + V(.002, 0, .004) for i in range(len(A_))], .010, 'trim_', 5); k.tube([C_[i] + V(.002, 0, -.004) for i in range(len(C_))], .010, 'trim_', 5)
            for (a, b), (c, d_) in (((.325, .355), (.350, .378)), ((.655, .685), (.660, .688))): k.grid([[U(a + (c - a) * v, v, o) for v in np.linspace(0, 1, 6)] for a, c, o in ((a, c, -.004), (a, c, .006), (b, d_, .006), (b, d_, -.004))], 'trim_', 35, flip=True)
            k.tube([U(.085 + .02 * v, v, .003) for v in np.linspace(0, 1, 5)], .008, 'trim_', 5)
    k.tube([q + V(0, .004, -.006) for q in base], .011, 'trim_', 5); k.tube([q + V(0, .002, -.008) for q in head], .010, 'trim_', 5); k.tube([q + V(0, -.002, .008) for q in back], .010, 'trim_', 5); k.tube([q + V(0, .004, .006) for q in rbase], .011, 'trim_', 5)
    # tailgate: its gap, handle, plate, wiper, a worn sticker
    k.tube([front(s * x, y, .001, True) for s, x, y in [(-1, .53, .955), (-1, .53, .56), (-1, .45, .525), (1, .45, .525), (1, .53, .56), (1, .53, .955)]], .005, 'gap', 4); k.box(front(0, .735, .012, True), (.42, .055, .030), 'trim_', .010, 0); rb = top[n1:]; k.tube(np.concatenate([(rb * V(-1, 1, 1))[:-1], rb[::-1]]) + V(0, .001, 0), .006, 'gap', 4)
    k.grid([even(np.concatenate([(rb * V(-1, 1, 1))[4:-1], rb[4:][::-1]]), 13), even(rbase, 13) + V(0, -.004, .004)], 'body', 50, flip=True)
    for at_, f, yy in ((front(0, .315, .068), -1, .33), (front(0, .645, .008, True), 1, .645)): sign_(k, at_, (.50, .105, .010), 'platew' if f < 0 else 'platey', 0 if f > 0 else np.pi, 2.2)
    for x, u in ((-.42, .25), (.12, .25)): b_ = V(x, .952, -.86 + .10 * (x / .75) ** 2); e_ = V(x + .46, 1.030, -.720 + (x + .23 > .3) * .03); k.rod(b_ + V(0, -.02, 0), b_ + V(0, .02, 0), .012, 'trim_', 6); k.tube([b_ + V(0, .015, 0), (b_ + e_) / 2 + V(0, .012, -.02), e_ + V(0, .008, -.008)], [.006, .005, .004], 'trim_', 4); k.tube([e_ + V(-.25, -.020, -.028), e_ + V(.10, .004, .014)], .005, 'gap', 4)
    k.tube([V(-.60, .955, -.70), V(-.60, 1.03, -.64), V(-.40, 1.40, -.45)], [.006, .003, .0015], 'gap', 4)
    # roof rack with a ladder lashed to it, and the orange lamp
    for z in (.15, 1.35):
        k.tube([V(x, 1.492 + .012 * (1 - (x / .62) ** 2), z) for x in np.linspace(-.62, .62, 7)], .013, 'chrome', 6)
        for s in (-1, 1): k.tube([V(s * .60, 1.49, z), V(s * .605, 1.44, z), V(s * .612, 1.405, z)], [.016, .020, .024], 'trim_', 6)
    for x in (-.30, .06): k.box((x, 1.535, .72), (.030, .065, 2.55), 'alu', .006, 2)
    for z in np.arange(-.45, 1.95, .27): k.rod((-.30, 1.535, z), (.06, 1.535, z), .014, 'alu', 7)
    for x, z in ((-.30, .15), (.06, .15), (-.30, 1.35), (.06, 1.35)): k.tube([V(x + .032 * np.cos(a), 1.532 + .052 * np.sin(a), z + .01 * np.sin(2 * a)) for a in np.arange(9) / 9 * 6.283], .007, 'rope', 4, closed=True)
    with k.at(T(.36, 1.448, .42)): k.lathe([(.0, .115), (.040, .110), (.056, .090), (.060, .030), (.062, .028)], 'amber', 14, 50); k.lathe([(.070, .030), (.074, .022), (.076, -.02), (.0, -.03)], 'gap', 14, 50)
    # underneath
    k.box((0, .235, .05), (1.40, .05, 3.7), 'under', .01, 2); k.tube([V(.32, .21, -.8), V(.34, .19, .5), V(.36, .20, 1.4), V(.46, .19, 2.0), V(.48, .20, 2.30)], .024, 'rusty', 7); k.rod((.47, .20, 1.62), (.48, .20, 2.02), .070, 'rusty', 9)
    for z in AX: k.rod((-.70, WR, z), (.70, WR, z), .032, 'under', 6)
    k.tube([V(0, .30, 2.18), V(0, .29, 2.36), V(0, .36, 2.40)], .018, 'under', 6);
    with k.at(T(0, .385, 2.40)): k.lathe([(.0, .026), (.018, .019), (.025, .0), (.018, -.019), (.010, -.026)], 'chrome', 10, 60)
    for m in both:
        with k.at(m):
            for z in AX: k.box((.70, .27, z + .40), (.19, .22, .010), 'gap', .003, 1)
    # wheels: tyre with its tread, pressed steel, a dented plastic cover with slots
    with k.many([T(s * .715, WR, z) @ R('x', q) @ R('z', -s * np.pi / 2) for q, (z, s) in enumerate([(z, s) for z in AX for s in (-1, 1)])]), k.fine(1.3):
        k.lathe([(.190, .070), (.200, .080), (.232, .088), (.268, .088), (.294, .078), (.309, .062), (.315, .036), (.316, 0), (.315, -.036), (.309, -.062), (.294, -.078), (.268, -.088), (.232, -.088), (.195, -.080)], 'tyre', 30, 60)
        k.lathe([(.0, .066), (.040, .066), (.052, .062), (.066, .052), (.120, .046), (.150, .052), (.176, .064), (.190, .080), (.198, .084), (.203, .078), (.200, .062)], 'cover', 30, 45); k.lathe([(.196, -.07), (.17, -.03), (.0, -.02)], 'under', 14, 60)
        for a in np.arange(10) / 10 * 6.2832:
            with k.at(R('y', a) @ T(.136, .0495, 0) @ R('z', .22) @ R('x', -np.pi / 2)): k.prism([(-.026, -.008), (.026, -.013), (.030, 0), (.026, .013), (-.026, .008)], .008, 'gap', 0)
        for a in np.arange(4) / 4 * 6.2832 + .3: k.bolt((.030 * np.cos(a), .066, .030 * np.sin(a)), (0, 1, 0), .008, 'under', 'hex')
    # inside: tub, dash and wheel, two seats and a bench, the things a rigger leaves about
    I = [[V(q[0] * .925 - .01, y, q[2] * .97) for q in (B[-1][j1 - 2:n1 + 4])] for y in (.30, .60, .93)]
    for m in both:
        with k.at(m): k.grid(I, 'lining', 40, flip=True); k.box((.735, .945, .55), (.075, .020, 2.3), 'lining', .006, 2); [k.box((.725, .74, z), (.030, .22, .55), 'trim_', .010, 2) for z in (-.22, .62)]
    k.box((0, .30, .6), (1.5, .02, 2.9), 'lining', 0); k.box((0, .60, 1.72), (1.44, .02, .86), 'lining', .004)
    k.loft([[V(x, y, z) for y, z in ((.62, -.52), (.66, -.40), (.80, -.36), (.885, -.40), (.915, -.52), (.925, -.84), (.62, -.84))] for x in np.linspace(-.72, .72, 5)], 'dash', (True, True), 35); k.loft([[V(x, y, z) for y, z in ((.905, -.60), (.965, -.56), (.970, -.46), (.90, -.395))] for x in (.18, .22, .52, .56)], 'dash', (True, True), 45)
    with k.at(look((.36, .885, -.235), (0, .42, 1))): k.tube([V(.182 * np.cos(t), .182 * np.sin(t), 0) for t in np.arange(20) / 20 * 6.2832], .0135, 'gap', 6, closed=True, up=(0, 0, 1)); [k.box((.09 * np.cos(t), .09 * np.sin(t), -.010), (.18, .034, .014), 'gap', .005, 0, R('z', t)) for t in (.15, np.pi - .15, 1.5 * np.pi)]; k.box((0, 0, -.004), (.11, .075, .030), 'gap', .012)
    k.tube([V(.36, .84, -.42), V(.36, .88, -.25)], .022, 'gap', 6); k.tube([V(0, .40, -.10), V(0, .62, -.06)], .008, 'gap', 5); k.box((0, .635, -.058), (.040, .050, .040), 'gap', .015)
    for s in (-.36, .36):
        k.box((s, .47, .10), (.50, .15, .50), 'seat', .045, 0, R('x', .10)); k.box((s, .78, .42), (.47, .60, .13), 'seat', .050, 1, R('x', -.24)); k.box((s, 1.14, .50), (.27, .15, .085), 'seat', .035, 0, R('x', -.24)); [k.rod((s + q, 1.03, .475), (s + q, 1.12, .495), .006, 'chrome', 5) for q in (-.06, .06)]
        for q in (-.12, .12): k.tube([V(s + q, .56 + .5 * t, .295 + .125 * t) for t in np.linspace(0, 1, 5)], .004, 'gap', 4)
    k.box((0, .47, .96), (1.34, .15, .46), 'seat', .045, 0, R('x', .08)); k.box((0, .76, 1.26), (1.34, .52, .12), 'seat', .045, 0, R('x', -.22))
    k.box((-.30, .985, -.60), (.21, .010, .30), 'paper', .002, 1, R('y', .3)); k.box((-.28, .720, 1.68), (.50, .22, .28), 'tool', .012, 0); k.rod((-.42, .85, 1.68), (-.14, .85, 1.68), .010, 'chrome', 6)                             # a road map on the dash, a tool box
    for i in range(5): a = np.arange(16) / 16 * 6.283; k.tube([V(.34 + (.15 + .006 * (i % 2)) * np.cos(q), .632 + .024 * i, 1.72 + (.15 + .006 * (i % 3)) * np.sin(q)) for q in a], .012, 'rope', 5, closed=True)
    with k.at(T(.02, .632, 1.98)): k.lathe([(.0, .145), (.060, .138), (.105, .105), (.125, .050), (.130, .012), (.150, .004), (.152, .0), (.13, -.002)], 'hat', 18, 60, lambda p: p * V(1., 1, 1.15)); k.box((0, .10, .0), (.030, .10, .29), 'hat', .012, 2)
    # the sign on the doors
    for s in (-1, 1):
        with k.at(R('y', s * np.pi / 2)), k.fine(1.5): k.grid([[R('y', -s * np.pi / 2)[:3, :3] @ (flank(-s * u if s > 0 else u, y, .0025) * V(s, 1, 1)) for u in (np.linspace(-.02, .50, 6) if s > 0 else np.linspace(-.50, .02, 6))] for y in np.linspace(.62, .80, 5)], 'sign', 60, grain=1, flip=True)
    q4 = lambda P, mat='pane', fl=False: k.grid(P, mat, 60, flip=fl)
    with k.node('glass'):
        q4(coons(base + V(0, .004, 0), head, post * V(-1, 1, 1), post, lambda u, v: .018 * 4 * v * (1 - v))); q4(coons(rbase, back, rpost * V(-1, 1, 1), rpost, lambda u, v: -.012 * 4 * v * (1 - v)), fl=True)
        for m in both:
            with k.at(m): q4(pane_)
    import re
    def lamp(im, d, flip=False):
        W, H = im.size; d.rectangle([0, 0, W, H], fill=(150, 152, 150))
        for x in range(0, W, 6): d.line([(x, 0), (x, H)], fill=(118, 122, 122), width=2)
        d.rectangle([int(W * .74), 0, W, H], fill=(186, 92, 22)); [d.line([(x, 0), (x, H)], fill=(150, 66, 14), width=2) for x in range(int(W * .74), W, 7)]
        for cx, q in ((.24, .40), (.55, .34)): d.ellipse([W * cx - H * q, H * (.5 - q), W * cx + H * q, H * (.5 + q)], fill=(208, 208, 200), outline=(60, 62, 62), width=3); d.ellipse([W * cx - H * q * .5, H * (.5 - q * .5), W * cx + H * q * .5, H * (.5 + q * .5)], fill=(96, 100, 100)); d.ellipse([W * cx - H * .07, H * .43, W * cx + H * .07, H * .57], fill=(236, 230, 206))
    def tailp(im, d):
        W, H = im.size; d.rectangle([0, 0, W, H], fill=(118, 16, 12)); d.rectangle([0, 0, W, H * .22], fill=(168, 78, 18)); d.rectangle([0, H * .66, W, H * .82], fill=(166, 160, 152))
        for x in range(0, W, 8): d.line([(x, 0), (x, H)], fill=(84, 10, 8), width=2)
        for y in range(0, H, 10): d.line([(0, y), (W, y)], fill=(90, 14, 10), width=1)
    def door(im, d): W, H = im.size; d.rectangle([0, 0, W, H], fill=(214, 206, 180)); d.rectangle([5, 5, W - 6, H - 6], outline=(40, 58, 74), width=4); d.text((W / 2, H * .34), 'HOLT & SONS', fill=(40, 58, 74), font=letters(int(H * .30), True, 'Sans'), anchor='mm'); d.text((W / 2, H * .68), 'MASTS  AERIALS  RIGGING', fill=(128, 34, 26), font=letters(int(H * .155), True, 'Sans'), anchor='mm')
    plate = lambda c: (256, 54, lambda im, d: (d.rectangle([0, 0, 256, 54], fill=c), d.rectangle([2, 2, 253, 51], outline=(30, 30, 30), width=2), d.text((128, 28), 'MST 306', fill=(24, 24, 24), font=letters(42, True, 'Sans'), anchor='mm')))
    pic = lambda W, H, f: (lambda im: (f(im, __import__('PIL.ImageDraw').ImageDraw.Draw(im)), im)[1])(__import__('PIL.Image').Image.new('RGB', (W, H)))
    L_, T_ = pic(256, 112, lamp), pic(110, 150, tailp); fl = lambda im: im.transpose(0)
    def mud(C, P, N, ao): y = P[:, 1] + .30 * (fbm(P * 5, 4) - .5); near = np.minimum(np.abs(P[:, 2] - AX[0]), np.abs(P[:, 2] - AX[1])); d_ = step(.62, .22, y - .16 * step(.75, .35, near)) * (.50 + .50 * step(.4, .6, fbm(P * 26, 3))); dust = .22 * clamp(N[:, 1], 0, 1) * step(.30, .65, fbm(P * 3.5, 3)) + .10 * step(.5, .9, fbm(P * V(9, 1.2, 9), 3)); return mix(mix(C, (.32, .255, .185), clamp(d_ * .80, 0, 1)), (.42, .37, .29), dust)
    place = lambda v: put(T(*CAR) @ R('y', YAW), v); sun = R('y', -YAW)[:3, :3] @ SUN
    k.bake('mast_car', 1024, dict(pane=pane((.10, .115, .12), .6), body=paint((.335, .072, .060), .16, (.36, .34, .32), .55, .22, .35, .8, .15), plastic=rubber((.115, .115, .118), .55), trim_=rubber((.048, .048, .050), .45), gap=flat((.016, .016, .017), .7, 0, .3), under=iron((.10, .095, .09), .6), tyre=F.lugs(.0045, 46, .088), cover=paint((.52, .53, .53), .30, (.12, .12, .12), 0., .45, .2, 1.1, .1), chrome=chrome(.2), mirror=chrome(.1), alu=tin((.52, .53, .54), .1), amber=flat((.78, .30, .04), .2, 0, .5), tail_=flat((.12, .012, .010), .3, 0, .4), lining=flat((.105, .105, .110), .95, 0, .8, .2, .001), dash=flat((.060, .060, .064), .7, 0, .9), seat=cloth((.155, .165, .200)), paper=image((128, 180, lambda im, d: (d.rectangle([0, 0, 128, 180], fill=(196, 188, 150)), [d.line([(r.randint(0, 128), 0), (r.randint(0, 128), 180)], fill=c, width=w) for c, w in (((180, 60, 40), 3), ((70, 110, 160), 2), ((90, 130, 70), 2), ((180, 60, 40), 2))]))), tool=paint((.10, .20, .42), .5), rope=F.twist(), hat=flat((.72, .66, .52), .45, 0, .8), lamp=image(fl(L_), .12, .25), lampm=image(L_, .12, .25), tail=image(T_, .16, .25), tailm=image(fl(T_), .16, .25), sign=image((420, 146, door), .5, .5), platew=image(plate((206, 204, 192)), .5, .6), platey=image(plate((204, 164, 40)), .5, .6)), near=.012, far=.8, tone=mud, floor=0., sun=sun, eyes=None)

def sign_(k, at_, size, mat, turn, den):
    with k.at(T(*at_) @ R('y', turn)): k.box((0, 0, 0), size, mat, .001, 1); k.parts[-1]['den'] = den; k.box((0, 0, -size[2] * .5 - .002), (size[0] * .995, size[1] * .995, .003), 'galv', 0, 1); k.parts[-1]['den'] = .5
def _on(P, u, v, o=0.):
    """A point of a skin (rows by columns), o above it."""
    n, m = P.shape[:2]; a, b = np.clip(v * (n - 1), 0, n - 1.0001), np.clip(u * (m - 1), 0, m - 1.0001); i, j = int(a), int(b); f, g = a - i, b - j; q = lambda i, j: P[min(i, n - 1), min(j, m - 1)]; p = (1 - f) * ((1 - g) * q(i, j) + g * q(i, j + 1)) + f * ((1 - g) * q(i + 1, j) + g * q(i + 1, j + 1)); N = np.cross(q(i + 1, j) - q(i, j), q(i, j + 1) - q(i, j)); return p + N / max(np.linalg.norm(N), 1e-9) * o * (1 if N[0] > 0 else -1)

# ---------------------------------------------------------------- the little house
HUT = T(-9.9, 0, 5.5) @ R('y', np.pi / 2)                                                             # its front looks at the mast: local z is towards the mast, local x away from the car
def danger(im, d):
    W, H = im.size; d.rectangle([0, 0, W, H], fill=(214, 172, 34)); d.rectangle([4, 4, W - 5, H - 5], outline=(24, 22, 20), width=4); c = W / 2; d.polygon([(c, H * .07), (W * .86, H * .52), (W * .14, H * .52)], fill=(24, 22, 20)); d.polygon([(c, H * .125), (W * .78, H * .492), (W * .22, H * .492)], fill=(214, 172, 34))
    d.polygon([(c + W * .06, H * .18), (c - W * .09, H * .36), (c - W * .005, H * .355), (c - W * .06, H * .475), (c + W * .10, H * .315), (c + W * .015, H * .32)], fill=(24, 22, 20)); d.text((c, H * .64), 'DANGER', fill=(24, 22, 20), font=letters(int(H * .13), True, 'Sans'), anchor='mm'); d.text((c, H * .77), 'HIGH VOLTAGE', fill=(24, 22, 20), font=letters(int(H * .066), True, 'Sans'), anchor='mm'); d.text((c, H * .87), 'KEEP OUT', fill=(24, 22, 20), font=letters(int(H * .085), True, 'Sans'), anchor='mm')
def waves(k, x0, x1, y0, z0, y1, z1, mat, flip, step_=.150, deep=.024, lap=0.):
    """A corrugated sheet from one edge to the other: real waves, so that the eave is wavy too."""
    n = int(round((x1 - x0) / step_ * 4)); up = V(0, y1 - y0, z1 - z0); up /= np.linalg.norm(up); nrm = np.cross(up, V(1, 0, 0)); nrm = nrm if nrm[1] > 0 else -nrm; P = [[V(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * q, z0 + (z1 - z0) * q) + nrm * (deep * np.cos(i * np.pi / 2) + lap * (1 - q)) for i in range(n + 1)] for q in (0, 1)]
    k.grid(P, mat, 85, flip=flip, grain=0); k.grid([P[0], [p - nrm * .010 for p in P[0]]], mat, 60, flip=flip, grain=0)
def hut():
    k = Kit(); r = np.random.RandomState(12); W, D, H, RISE = 2.2, 1.6, 2.42, 1.05; B = 'brick'
    with k.at(HUT):
        k.box((0, .06, 0), (2 * W + .30, .18, 2 * D + .30), 'concrete', .02, 0); k.box((-.90, .05, D + .42), (1.30, .16, .62), 'concrete', .025, 0)
        # front wall round the door and the window, the other three, gables
        t = .22; zf = D - t / 2; wall = lambda x0, x1, y0, y1: (k.box(((x0 + x1) / 2, (y0 + y1) / 2, zf), (x1 - x0, y1 - y0, t), B, .004, 0), k.parts[-1].update(stay=True))
        wall(-W, -1.36, .14, H); wall(-1.36, -.44, 2.26, H); wall(-.44, .38, .14, H); wall(.38, 1.58, .14, .98); wall(.38, 1.58, 2.12, H); wall(1.58, W, .14, H); k.box((0, (H + .14) / 2, -zf), (2 * W, H - .14, t), B, .004, 0); k.parts[-1]['den'] = .12
        for s in (-1, 1): k.box((s * (W - t / 2), (H + .14) / 2, 0), (t, H - .14, 2 * D - 2 * t), B, .004, 2); k.loft([[V(s * (W - t / 2) + q, H - .001, -D + .02), V(s * (W - t / 2) + q, H - .001, D - .02), V(s * (W - t / 2) + q, H + RISE - .05, 0)] for q in (-t / 2, t / 2)], B, (True, True), 30)
        k.box((-.90, 2.18, zf + .008), (1.22, .16, t + .02), 'concrete', .008, 0); k.box((.98, 2.04, zf + .008), (1.50, .16, t + .02), 'concrete', .008, 0); k.box((.98, .955, zf + .05), (1.44, .07, t + .10), 'concrete', .012, 0, R('x', .06))
        # steel door: frame, ledges, louvres low down, hinges, lever, hasp and padlock, two notices
        for x in (-1.33, -.47): k.box((x, 1.13, zf + .03), (.06, 1.98, .10), 'frame', .006, 1)
        k.box((-.90, 2.08, zf + .03), (.92, .05, .10), 'frame', .006, 0); k.box((-.90, 1.12, zf + .02), (.79, 1.92, .045), 'door', .006, 1)
        for y in (.20, 1.10, 2.02): k.box((-.90, y, zf + .046), (.74, .055, .012), 'door', .004, 0)
        for x in (-1.265, -.535): k.box((x, 1.12, zf + .046), (.045, 1.84, .012), 'door', .004, 1)
        for i in range(7): k.box((-.90, .42 + .062 * i, zf + .054), (.46, .050, .012), 'door', .003, 0, R('x', -.55))
        for y in (.42, 1.82): k.rod((-1.300, y - .07, zf + .058), (-1.300, y + .07, zf + .058), .013, 'iron', 7)
        k.box((-.585, 1.15, zf + .050), (.045, .20, .014), 'chrome', .005, 1); k.tube([V(-.585, 1.17, zf + .055), V(-.585, 1.17, zf + .095), V(-.605, 1.17, zf + .100), V(-.71, 1.165, zf + .098)], .009, 'chrome', 6)
        k.box((-.52, 1.42, zf + .052), (.13, .035, .010), 'iron', .003, 0); k.box((-.560, 1.375, zf + .070), (.045, .042, .020), 'brass', .006); k.tube([V(-.575, 1.39, zf + .070), V(-.575, 1.425, zf + .070), V(-.545, 1.425, zf + .070), V(-.545, 1.39, zf + .070)], .0045, 'chrome', 5)
        with k.fine(1.7): k.box((-.93, 1.66, zf + .0545), (.30, .43, .004), 'danger', 0, 1)
        with k.fine(1.5): k.box((-.93, 1.345, zf + .0535), (.26, .13, .003), 'plate', 0, 1)
        # the lamp over the door, with its conduit
        with k.at(T(-.12, 1.98, D) @ R('x', np.pi / 2)): k.lathe([(.078, .055), (.090, .050), (.098, .030), (.100, .0)], 'iron', 16, 50)
        for a in (0, np.pi / 2): k.tube([V(-.12 + .083 * np.cos(a) * q, 1.98 + .083 * np.sin(a) * q, D + .055 + .062 * np.sqrt(max(1 - q * q, 0))) for q in np.linspace(-1, 1, 9)], .0045, 'iron', 4)
        k.tube([V(-.12, 1.89, D + .012), V(-.12, .85, D + .012)], .011, 'pipe', 6); k.box((-.12, .78, D + .035), (.16, .22, .08), 'grey', .008, 1)
        # window: steel frame, bars, a guard of welded mesh standing off the wall
        for x in (.40, 1.56): k.box((x, 1.55, zf + .02), (.045, 1.14, .05), 'frame', .005, 1)
        for y in (1.005, 2.095 - .14): k.box((.98, y, zf + .02), (1.16, .045, .05), 'frame', .005, 0)
        for x in (.79, 1.17): k.box((x, 1.48, zf + .02), (.026, .92, .034), 'frame', .004, 1)
        k.box((.98, 1.64, zf + .02), (1.14, .026, .034), 'frame', .004, 0)
        for i in range(12): k.rod((.42 + .1018 * i, .98, D + .055), (.42 + .1018 * i, 1.98, D + .055), .0042, 'mesh_', 4)
        for i in range(8): k.rod((.38, 1.02 + .135 * i, D + .060), (1.58, 1.02 + .135 * i, D + .060), .0042, 'mesh_', 4)
        for x in (.40, 1.56): [k.rod((x, y, D - .01), (x, y, D + .066), .007, 'mesh_', 5) for y in (1.02, 1.96)]
        # roof: cement sheets in two rows a side, the ridge, boards, gutters
        ov, e = .26, .20; slope_ = RISE / D; Y = lambda z: H + RISE - abs(z) * slope_ + .03
        for s in (-1, 1):
            for q0, q1, lap in ((D + ov, .82, .0), (.90, .0, .018)): waves(k, -W - e, W + e, Y(q0) + lap, s * q0, Y(q1) + lap, s * q1, 'cement', s > 0); k.parts[-1]['den'] = k.parts[-2]['den'] = .62
            k.grid([[V(x, Y(q) - .055, s * q) for x in (-W - e + .02, W + e - .02)] for q in (D + ov - .02, .0)], 'under', 30, flip=s < 0); k.parts[-1]['den'] = .1; k.box((0, Y(D + ov) - .075, s * (D + ov - .05)), (2 * W + 2 * e - .02, .12, .025), 'board', .004, 0)
            k.box((0, Y(D + ov - .10) - .012, s * (D + ov - .10)), (2 * W + 2 * e - .06, .085, .02), 'under', 0, 0); k.parts[-1]['den'] = .1
            for x in (-W - e + .012, W + e - .012): k.loft([[V(x + q, Y(D + ov) - .155, s * (D + ov)), V(x + q, Y(D + ov) + .01, s * (D + ov)), V(x + q, Y(0) + .01, 0), V(x + q, Y(0) - .16, 0)] for q in (-.014, .014)], 'board', (True, True), 30, grain=2)
            k.loft([[V(x, Y(D + ov) - .07 + .058 * np.sin(a), s * (D + ov + .055) + .058 * np.cos(a)) for a in np.linspace(np.pi, 2 * np.pi, 7)] + [V(x, Y(D + ov) - .062 + .050 * np.sin(a), s * (D + ov + .055) + .050 * np.cos(a)) for a in np.linspace(2 * np.pi, np.pi, 7)] for x in (-W - e, W + e)], 'pipe', (True, True), 60, grain=0)
            [k.box((x, Y(D + ov) - .075, s * (D + ov + .055)), (.022, .135, .135), 'pipe', .003, 1) for x in np.linspace(-W - e + .1, W + e - .1, 6)]
        k.loft([[V(x, Y(0) + .050 - .10 * abs(np.sin(a)) ** 1.3 * 1.1 + .0, .15 * np.sin(a)) for a in np.linspace(-np.pi / 2, np.pi / 2, 7)] + [V(x, Y(0) - .075, .10), V(x, Y(0) - .075, -.10)] for x in np.linspace(-W - e - .02, W + e + .02, 7)], 'cement', (True, True), 50, grain=0); [k.box((x, Y(0) - .008, 0), (.035, .11, .325), 'cement', .01, 2) for x in np.linspace(-1.6, 1.6, 4)]
        k.tube([V(W + .10, Y(D + ov) - .11, D + ov + .05), V(W + .10, Y(D + ov) - .20, D + ov + .02), V(W + .07, H - .42, D + .05), V(W + .07, .92, D + .05)], .034, 'pipe', 8); [k.box((W + .07, y, D + .02), (.10, .025, .06), 'pipe', .004) for y in (1.2, 1.9)]
        with k.at(T(W + .30, .0, D + .02)): k.lathe([(.0, .84), (.24, .845), (.262, .86), (.268, .85), (.262, .82), (.275, .60), (.283, .43), (.275, .25), (.258, .02), (.0, .0)], 'butt', 20, 40); [k.lathe([(q + .005, y + .022), (q + .010, y + .016), (q + .010, y - .016), (q + .005, y - .022)], 'rusty', 20) for q, y in ((.268, .74), (.278, .28))]; k.rod((0, .16, .27), (0, .16, .34), .012, 'brass', 6)
        # the side the cables come out of: gland plate, feeders dropping into the trough, louvres, a fan, a cupboard
        k.box((W + .010, 1.90, -.55), (.03, .50, .62), 'iron', .004, 1)
        for i, (z, y) in enumerate([(-.75, 2.02), (-.62, 2.02), (-.49, 2.02), (-.36, 2.02), (-.68, 1.84), (-.54, 1.84), (-.40, 1.84)]): rr_ = .024 if i % 3 else .034; k.rod((W + .02, y, z), (W + .05, y, z), rr_ + .012, 'brass', 8); k.tube(curve([V(W + .03, y, z), V(W + .20 + .03 * (i % 3), y - .02, z), V(W + .30 + .035 * (i % 2), y - .30, z * .9 - .03), V(W + .30 + .035 * (i % 2), .9, z * .55 - .20), V(W + .30 + .03 * (i % 2), .02, z * .5 - .24)], 3), rr_, 'cable', 7)
        k.box((W + .30, 1.02, -.47), (.025, .035, .50), 'galv', .004, 2); [k.box((W + .16, 1.02, z), (.30, .030, .030), 'galv', .004, 0) for z in (-.70, -.25)]
        k.box((W + .015, 1.72, .66), (.05, .56, .62), 'frame', .006, 1); [k.box((W + .035, 1.48 + .066 * i, .66), (.020, .060, .54), 'grey', .004, 2, R('z', .6)) for i in range(8)]
        k.box((W + .10, .92, .92), (.20, .62, .46), 'grey', .012, 1); k.box((W + .205, .92, .92), (.012, .56, .40), 'grey', .004, 1); k.box((W + .216, .92, .77), (.014, .06, .022), 'chrome', .004, 1)
        # a pole at the back corner with a dish and a whip, the lightning tape
        k.rod((W + .05, .1, -D - .10), (W + .05, 4.6, -D - .10), .030, 'galv', 8); [k.box((W + .02, y, -D - .06), (.10, .05, .12), 'galv', .005) for y in (.8, 2.1)]; k.rod((W + .05, 4.6, -D - .10), (W + .05, 6.4, -D - .10), .008, 'galv', 5)
        with k.at(look((W + .13, 3.95, -D - .10), (.8, .25, .6))): k.to(R('x', np.pi / 2)); k.lathe([(.0, .02), (.15, .045), (.28, .11), (.34, .17), (.346, .165), (.285, .10), (.15, .032), (.0, .005)], 'galv', 20, 50); [k.rod((.30 * np.cos(a), .13, .30 * np.sin(a)), (.02 * np.cos(a), .36, .02 * np.sin(a)), .006, 'galv', 4) for a in (.4, 2.5, 4.6)]; k.rod((0, .33, 0), (0, .41, 0), .035, 'grey', 8)
        k.tube([V(-W - .012, Y(0) + .02, .0), V(-W - .012, .1, .05)], .010, 'copper', 4, flat=.4); k.rod((-W, Y(0) - .05, 0), (-W, Y(0) + .85, 0), .009, 'copper', 5)
        # what leans and stands about: gas bottles, a pallet, a broom, a crate of old lamps, weeds along the wall
        for x, z, c in ((-W - .28, .55, 'gas'), (-W - .30, .18, 'gas2')):
            with k.at(T(x, .0, z)): k.lathe([(.0, 1.03), (.045, 1.03), (.050, 1.01), (.050, .96), (.03, .95), (.04, .93), (.13, .89), (.155, .82), (.158, .78), (.158, .06), (.145, .02), (.14, .0), (.0, .0)], c, 18, 40); k.rod((0, .98, 0), (.075, .98, 0), .014, 'brass', 6)
        k.tube(curve([V(-W - .20, .98, .55), V(-W - .10, 1.02, .50), V(-W - .04, 1.30, .40), V(-W - .02, 1.7, .36)], 3), .010, 'cable', 5)
        with k.at(T(1.98, .60, D + .17) @ R('x', .17)):
            for x in (-.0,): [k.box((x, -.52 + .20 * i, .055), (.80, .11, .018), 'pallet', .003, 0) for i in range(6)]; [k.box((q, -.02, .0), (.09, 1.12, .085), 'pallet', .004, 1) for q in (-.35, 0, .35)]; [k.box((x, -.45 + .43 * i, -.055), (.80, .11, .018), 'pallet', .003, 0) for i in range(3)]
        k.rod((-1.62, .12, D + .30), (-1.72, 1.52, D + .04), .013, 'pallet', 6); k.box((-1.612, .16, D + .305), (.30, .11, .06), 'broom', .012, 1, R('x', .18))
        with k.at(T(.42, .12, D + .34) @ R('y', .25)): k.box((0, .0, 0), (.44, .22, .32), 'pallet', .006, 0)
        # the room behind the window, lit by one lamp: racks with dials, a desk, a mug, a coat, a calendar
        with k.node('inside'), k.fine(.45):
            k.grid([[V(x, y, -.55) for x in (.05, 2.0)] for y in (.7, 2.41)], 'plaster', 30, flip=True); k.grid([[V(.05, y, z) for z in (-.55, D - t)] for y in (.7, 2.41)], 'plaster', 30, flip=True); k.grid([[V(1.97, y, z) for z in (-.55, D - t)] for y in (.7, 2.41)], 'plaster', 30); k.grid([[V(x, 2.405, z) for x in (.05, 2.0)] for z in (-.55, D - t)], 'plaster', 30, flip=True); k.box((1.0, 1.0, D - .62), (1.9, .05, .72), 'pallet', .008, 0)
            for x in (.32, .84):
                k.box((x, 1.50, -.38), (.50, 1.5, .34), 'grey', .01, 1); [k.box((x, y, -.205), (.45, .17, .015), 'rack', .004, 1) for y in (1.22, 1.42, 1.62, 1.82, 2.02)]
                for y in (1.42, 1.82): [k.box((x + q, y + .02, -.196), (.075, .075, .008), 'dial', .003, 1) for q in (-.13, 0, .13)]
                for y in (1.22, 1.62): [k.rod((x + q, y, -.20), (x + q, y, -.180), .010, m_, 6) for q, m_ in ((-.17, 'red_'), (-.12, 'green_'), (-.07, 'green_'), (.05, 'black'), (.12, 'black'))]
            with k.at(T(1.36, 1.03, D - .50)): k.lathe([(.040, .095), (.043, .092), (.041, .088), (.038, .01), (.0, .01)], 'white', 12, 50); k.lathe([(.0, .080), (.038, .080)], 'black', 12); k.lathe([(.043, .092), (.041, .0), (.0, .0)], 'white', 12, 50)
            k.box((.62, 1.035, D - .48), (.30, .014, .21), 'white', .002, 1, R('y', .2)); k.box((1.75, 1.60, -.50), (.42, .62, .12), 'coat', .05, 1); k.box((1.36, 1.80, -.54), (.24, .34, .006), 'calendar', 0, 1)
            k.tube([V(1.12, 2.40, D - .80), V(1.12, 2.16, D - .80)], .005, 'black', 4)
            with k.at(T(1.12, 2.02, D - .80)): k.lathe([(.022, .15), (.030, .145), (.034, .10), (.120, .045), (.150, .0), (.146, .0), (.116, .040), (.030, .092)], 'enamel', 18, 50)
        with k.node('bulb'):
            with k.at(T(1.12, 2.00, D - .80)): k.lathe([(.0, .06), (.020, .055), (.032, .025), (.030, .0), (.018, -.022), (.0, -.030)], 'white', 10, 60)
            with k.at(T(-.12, 1.98, D) @ R('x', np.pi / 2)): k.lathe([(.0, .108), (.035, .102), (.062, .080), (.076, .050)], 'white', 14, 70)
        with k.node('glass'): k.box((.98, 1.48, zf + .018), (1.13, .92, .004), 'pane', 0, 1)
    # the oil tank, on two brick piers behind the house's far end
    with k.at(T(-10.3, 0, 8.72)):
        for x in (-.62, .62): k.box((x, .30, 0), (.24, .62, .80), 'brick', .01, 0)
        k.loft([[V(x, 1.06 + rr * np.sin(a), rr * np.cos(a)) for a in np.arange(20) / 20 * 6.2832] for x, rr in ((-1.03, .20), (-1.00, .36), (-.94, .43), (-.90, .45), (-.30, .45), (-.29, .458), (-.27, .458), (-.26, .45), (.30, .45), (.31, .458), (.33, .458), (.34, .45), (.90, .45), (.94, .43), (1.0, .36), (1.03, .20))], 'tank', (True, True), 40, grain=0)
        k.rod((0, 1.48, 0), (0, 1.60, 0), .055, 'tank', 10); k.rod((0, 1.60, 0), (0, 1.63, 0), .066, 'iron', 10); k.tube([V(.5, 1.49, 0), V(.5, 1.78, 0), V(.5, 1.84, .05), V(.5, 1.80, .11)], .020, 'tank', 6); k.tube([V(-.98, .72, .0), V(-1.12, .70, 0), V(-1.12, .20, 0), V(-1.12, .20, -1.0)], .013, 'copper', 5); k.box((1.045, 1.06, 0), (.008, .52, .035), 'white', .002, 1)
    def rain_(C, P, N, ao): d_ = step(.55, .15, P[:, 1] + .30 * (fbm(P * 3.1, 3) - .5)) * step(.5, .2, np.abs(N[:, 1])); g_ = step(.50, .72, fbm(P * V(2.6, .30, 2.6) + 3, 3)) * step(1.2, 2.9, P[:, 1]) * step(.4, .1, np.abs(N[:, 1])); return mix(mix(C, C * V(.62, .66, .52), g_ * .5), (.26, .25, .15), d_ * .45)
    k.bake('mast_hut', 1024, dict(brick=bricks_(), concrete=stone((.50, .485, .45), .28, .7), frame=paint((.30, .33, .30), .5, rust=.9, gloss=.5), door=paint((.150, .265, .225), .45, (.30, .27, .25), 1., .5, .45, 1.1, .6), mesh_=iron((.20, .20, .20), .5), cement=sheets(), under=flat((.07, .06, .055), .95), board=flaky((.62, .62, .58), None, .45), pipe=iron((.12, .125, .13), .45), butt=wood((.24, .165, .115), (.09, .07, .055), grey=.35, wear=.4), cable=rubber((.030, .030, .032), .45), galv=tin((.46, .47, .48), .18), grey=paint((.42, .45, .43), .4, rust=.7, gloss=.5), copper=flat((.22, .33, .27), .7, 0, 1.), gas=paint((.58, .20, .045), .5, rust=.8), gas2=paint((.12, .20, .36), .5, rust=.8), pallet=wood((.42, .34, .25), (.20, .155, .115), grey=.55, crack=.9), broom=wood((.35, .22, .11), (.14, .08, .05)), tank=paint((.16, .25, .17), .4, rust=.9, gloss=.55, streak=.9), plaster=flat((.52, .50, .42), .95, 0, 1.), rack=paint((.13, .145, .15), .3, rust=.2), dial=image((64, 64, lambda im, d: (d.rectangle([0, 0, 64, 64], fill=(222, 214, 180)), d.arc([8, 12, 56, 60], 200, 340, fill=(30, 28, 26), width=3), d.line([(32, 46), (46, 22)], fill=(170, 30, 20), width=3))), .3, .2), red_=flat((.9, .06, .03), .3, 0, 0), green_=flat((.12, .75, .16), .3, 0, 0), white=flat((.70, .69, .64), .5, 0, .8), coat=cloth((.50, .27, .05)), calendar=image((120, 170, lambda im, d: (d.rectangle([0, 0, 120, 170], fill=(220, 214, 198)), d.rectangle([0, 0, 120, 78], fill=(78, 110, 128)), d.polygon([(0, 78), (40, 30), (70, 60), (95, 40), (120, 78)], fill=(60, 78, 52)), [d.text((14 + 16 * (i % 7), 96 + 14 * (i // 7)), str(i + 1), fill=(40, 40, 44), font=letters(11, False, 'Sans'), anchor='mm') for i in range(31)])), .8, .5), danger=image((300, 430, danger), .4, .7), plate=image((260, 130, lambda im, d: (d.rectangle([0, 0, 260, 130], fill=(206, 204, 194)), write_lines(d, 260, [(34, 'TRANSMITTER HOUSE', 21, (28, 34, 60), 'Sans'), (68, 'Two persons at all times', 18, (28, 34, 60), 'Sans'), (98, 'when the mast is climbed', 18, (28, 34, 60), 'Sans')]))), .4, .7), enamel=enamel((.16, .30, .22)), pane=pane((.12, .13, .13), .7)), near=.02, far=1.2, tone=rain_, floor=0., sun=SUN, eyes=[V(-1.25, 1.95, .1), V(-1.25, 12, .1), V(-1.25, 40, .1)], away=.13, keep=('inside', 'bulb'))
def bricks_():
    """Old red bricks, no two alike, some of them blown or patched."""
    c, h = F.bricks((.40, .185, .125), (.40, .375, .33))
    def c2(g): C, r, m = c(g); a = fbm(g.w * V(.9, .9, .9) + 7, 4); C = mix(C, C * V(.55, .52, .50), step(.55, .8, a) * .7); C = mix(C, V(.52, .48, .42) * (.8 + .4 * fbm(g.w * 25, 3))[:, None], step(.66, .74, fbm(g.w * 2.1 + 31, 3)) * .5); return C, r, m
    return c2, h
def sheets():
    """Cement roof sheets: grey, streaked black, with moss in the valleys and yellow rings of lichen."""
    def c(g):
        p = g.w; a, b = fbm(p * V(1.2, .4, 1.2), 4), fbm(p * 16, 4); C = V(.40, .395, .365) * (.62 + .55 * b + .25 * (a - .5))[:, None]; C = mix(C, C * .45, step(.50, .80, fbm(p * V(.5, .5, 5.) + 3, 4)) * .8); m = step(.52, .70, fbm(p * 4.5 + 9, 4) + .22 * (1 - g.cav)); C = mix(C, V(.155, .175, .070) * (.6 + .9 * b)[:, None], m * .85); L = step(.70, .74, fbm(p * 9 + 40, 3)); C = mix(C, (.55, .47, .20), L * .5); return C, np.full(len(p), .95), np.zeros(len(p))
    return c, lambda g: .003 * fbm(g.w * 40, 3)

# ---------------------------------------------------------------- the foot of the mast, the winch, the fence, the blocks at the ends of the stays
LEGS = [V(-.6, 0, .9), V(-.6, 0, -.9), V(.96, 0, 0)]; BACK = [V(.2, 0, .9798), V(-.9485, 0, -.3167), V(.7485, 0, -.6631)]
def strand(k, far, leg, lev, a, b):
    """A piece of a stay, from a to b metres off its lower end, along the line the shader draws it on (stay.gdshader)."""
    top = leg + V(0, lev, 0); L = np.linalg.norm(top - far); q = lambda s: far + (top - far) * (s / L) - V(0, .012 * L * 4 * (s / L) * (1 - s / L), 0); return q(a), q(b)
def stones(k, r):
    """Pebbles kicked out of the gravel: five shapes, put down many times."""
    D = lambda t, b: V(np.sin(t) * np.cos(b), np.cos(t), np.sin(t) * np.sin(b)); spots = [(r.uniform(-.2, 3.8), 3.86 + r.normal(0, .16)) for _ in range(60)] + [(r.uniform(-8.6, -4.6), 3.6 + r.normal(0, .9)) for _ in range(45)] + [(-4.62 + r.normal(0, .12), r.uniform(1.6, 3.9)) for _ in range(25)] + [(r.uniform(-8, -1), r.uniform(4.2, 8.5)) for _ in range(75)]; r.shuffle(spots)
    for q in range(5):
        with k.many([T(x, .006, z) @ R('y', r.uniform(0, 6.283)) @ S(*(V(1.25, .72, 1.) * r.uniform(.011, .030))) for x, z in spots[q::5]]): c = r.uniform(0, 9, 3); k.grid([[D(t, b) * (1 + .5 * (noise(np.array([D(t, b) * 1.7 + c]))[0] - .5)) for b in np.arange(5) / 5 * 6.2832] for t in (.05, 1.0, 1.9)], 'pebble', 50, True, True); k.parts[-1]['den'] = 60.
def site():
    k = Kit(); r = np.random.RandomState(21)
    # what holds the legs down (the slab they stand on is part of the ground)
    for i, l in enumerate(LEGS):                                                                          # a plinth, grout, a steel shoe with fins, four long bolts with two nuts each
        with k.at(T(*l)), k.fine(2.):
            k.loft([[V(sx * w, y, sz * w) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y, w in ((-.05, .185), (.115, .175), (.135, .155))], 'lid', (False, True), 30); k.box((0, .142, 0), (.27, .022, .27), 'lid', .008, 0); k.box((0, .164, 0), (.25, .024, .25), 'steel', .004, 0)
            for sx in (-1, 1):
                for sz in (-1, 1): b = V(sx * .096, .176, sz * .096); k.rod(b, b + V(0, .085, 0), .011, 'steel', 6); k.bolt(b + V(0, .004, 0), (0, 1, 0), .021, 'steel', 'hex'); k.bolt(b + V(0, .030, 0), (0, 1, 0), .019, 'steel', 'hex')
            k.lathe([(.053, .33), (.066, .33), (.066, .19), (.080, .176)], 'steel', 14, 40)
            for j in range(4):
                with k.at(R('y', j * np.pi / 2)): k.prism([(.060, .176), (.118, .176), (.118, .192), (.072, .31), (.060, .31)], .012, 'steel', .002)
    k.tube(curve([V(-.53, .31, .90), V(-.38, .20, .93), V(-.36, .03, .97), V(-.1, .010, 1.05), V(.6, .010, 1.7), V(1.6, .010, 2.4)], 4), .008, 'copper', 4, flat=.4)
    # cables: down the far leg, into a trough with lids that runs to the house
    way = curve([V(1.04, 1.9, .10), V(1.05, .9, .12), V(1.08, .30, .20), V(1.12, .07, .50), V(1.12, .05, 1.2), V(.95, .05, 2.6)], 4)
    for q in range(5): k.tube(way + V(.045 * (q % 3), .035 * (q // 3), .04 * (q % 2)), .017 if q else .026, 'cable', 6)
    for y in (.55, 1.25): k.box((1.09, y, .13), (.20, .035, .06), 'galv', .004, 0)
    lid = [V(.95 - .52 * i, 0, 2.85) for i in range(16)]
    with k.many([T(p[0] + r.uniform(-.01, .01), .014 + r.uniform(0, .010), p[2] + r.uniform(-.012, .012)) @ R('y', r.uniform(-.03, .03) + np.pi * (i % 2)) for i, p in enumerate(lid)]), k.fine(5.): k.box((0, 0, 0), (.495, .055, .50), 'lid', .010, 0); k.box((0, .027, 0), (.10, .010, .028), 'hole', .003, 0)
    # the winch: bed, drum full of rope, gears, brake, a finned motor, a lever box, a mesh guard
    with k.at(T(2.35, 0, 4.15) @ R('y', -.12)):
        for z in (-.46, .46): k.box((0, .07, z), (1.9, .14, .09), 'yellow', .006, 0)
        for x in (-.86, -.30, .32, .86): k.box((x, .07, 0), (.08, .12, .86), 'yellow', .006, 2)
        with k.at(T(-.29, .52, 0) @ R('z', np.pi / 2)):
            k.lathe([(.0, .36), (.05, .36), (.055, .325), (.40, .322), (.41, .312), (.41, .296), (.40, .288), (.23, .286)], 'yellow', 26, 40); k.lathe([(.23, -.286), (.40, -.288), (.41, -.296), (.41, -.312), (.40, -.322), (.055, -.325), (.05, -.36), (.0, -.36)], 'yellow', 26, 40)
            pr = [(.318 + .011 * np.cos(i * np.pi), .286 - .572 * i / 44) for i in range(45)]; k.lathe(pr, 'rope', 24, 70); k.lathe([(.424, .318), (.436, .31), (.436, .27), (.424, .262)], 'steel', 26, 40)
        for x in (-.66, .08): k.loft([[V(x + q, y, z) for y, z in ((.14, -.30), (.14, .30), (.44, .11), (.62, .09), (.66, 0), (.62, -.09), (.44, -.11))] for q in (-.022, .022)], 'yellow', (True, True), 30, grain=1); k.rod((x - .05, .52, 0), (x + .05, .52, 0), .075, 'steel', 12)
        k.box((.36, .46, .03), (.42, .60, .50), 'gear', .035, 1); k.box((.36, .79, .03), (.30, .07, .36), 'gear', .02, 0); [k.bolt((.36 + a * .17, .46 + b * .24, .285), (0, 0, 1), .014, 'steel', 'hex') for a in (-1, 1) for b in (-1, 0, 1)]
        with k.at(T(.80, .44, .03) @ R('z', -np.pi / 2)):
            k.lathe([(.0, .27), (.10, .265), (.165, .24), (.175, .20)], 'gear', 18, 50); k.lathe([(.150, .20), (.150, -.20)], 'gear', 18); [k.box((.163 * np.cos(a), 0, .163 * np.sin(a)), (.045, .38, .008), 'gear', .002, 1, R('y', -a)) for a in np.arange(20) / 20 * 6.2832]
        k.box((.80, .66, .03), (.17, .10, .13), 'gear', .01, 0); k.tube(curve([V(.80, .66, .10), V(.84, .62, .34), V(.86, .20, .48), V(.80, .03, .62), V(.2, .02, .9)], 3), .014, 'cable', 5)
        k.box((.10, .86, .50), (.26, .36, .16), 'grey', .012, 1); k.rod((.10, .16, .50), (.10, .70, .50), .024, 'grey', 7); [k.rod((.10 + q, .93, .58), (.10 + q, .93, .604), .022, m_, 10) for q, m_ in ((-.07, 'green_'), (.0, 'black'), (.07, 'red_'))]; k.rod((.21, .82, .50), (.27, .82, .50), .014, 'steel', 6); k.rod((.265, .82, .50), (.30, 1.02, .52), .010, 'steel', 6)
        with k.at(T(.303, 1.035, .522)): k.lathe([(.0, .024), (.017, .017), (.024, .0), (.017, -.017), (.0, -.024)], 'red_', 10, 70)
        for z in (-.52, .52): k.tube([V(-.84, .14, z), V(-.84, .98, z), V(-.80, 1.02, z), V(.0, 1.02, z)] if z < 0 else [V(-.84, .14, z), V(-.84, .98, z)], .016, 'yellow', 6)
        for i in range(9): k.rod((-.84, .20 + .095 * i, -.52), (-.84, .20 + .095 * i, .52), .004, 'steel', 4)
        for i in range(10): k.rod((-.84, .16, -.50 + .111 * i), (-.84, 1.0, -.50 + .111 * i), .004, 'steel', 4)
        k.tube([V(-.29, .20, -.22), V(-.30, .16, -.60)], .010, 'rope', 5)
    # where the rope turns up the mast: a sheave in its cheeks, bolted to the slab
    with k.at(T(.62, .02, .62) @ R('y', .62)):
        k.box((0, .02, 0), (.24, .03, .44), 'steel', .004, 2); [k.loft([[V(q + w_, y, z) for y, z in ((.03, -.18), (.03, .18), (.30, .10), (.30, -.10))] for w_ in (-.007, .007)], 'yellow', (True, True), 30) for q in (-.050, .050)]
        with k.at(T(0, .20, 0) @ R('z', np.pi / 2)): k.lathe([(.0, .026), (.12, .026), (.150, .030), (.128, .0), (.150, -.030), (.12, -.026), (.0, -.026)], 'steel', 20, 40); k.rod((0, -.075, 0), (0, .075, 0), .016, 'steel', 8)
    # a wooden drum with what is left of a stay on it, a stack of blocks, a toolbox, buckets, a barrow of ropes
    with k.at(T(4.9, .55, 7.2) @ R('y', .5) @ R('x', .0)):
        for s in (-1, 1):
            with k.at(T(0, 0, s * .34) @ R('x', np.pi / 2)): k.lathe([(.0, .023), (.545, .023), (.55, .018), (.55, -.018), (.545, -.023), (.0, -.023)], 'drum', 30, 40)
            for i in range(-2, 3): h_ = np.sqrt(.545 ** 2 - (.18 * i) ** 2); k.box((.18 * i, 0, s * .3632), (.007, 2 * h_, .003), 'hole', 0, 1)
            k.box((0, 0, s * .372), (.80, .14, .030), 'drum', .004, 0); k.bolt((0, 0, s * .39), (0, 0, s), .04, 'steel', 'hex'); [k.bolt((x, 0, s * .388), (0, 0, s), .014, 'steel', 'hex') for x in (-.3, .3)]
        with k.at(R('x', np.pi / 2)): k.lathe([(.33 + .010 * np.cos(i * np.pi), .318 - .636 * i / 40) for i in range(41)], 'rope', 26, 70)
        k.tube(curve([V(.33, -.05, .1), V(.36, -.35, .1), V(.55, -.52, .12), V(1.1, -.54, .4), V(1.5, -.53, .2)], 3), .012, 'rope', 5)
    for i in range(7): k.box((6.1 + .46 * (i % 3) + r.uniform(-.02, .02), .11 + .225 * (i // 3), 6.0 + r.uniform(-.02, .02)), (.44, .215, .215), 'block', .008, 0, R('y', r.uniform(-.05, .05)))
    with k.at(T(-4.75, .0, 3.65)): k.lathe([(.150, .28), (.156, .28), (.156, .27), (.120, .0), (.0, .0)], 'galv', 16, 40); k.lathe([(.0, .02), (.116, .02), (.150, .28)], 'galv', 16, 40); k.tube([V(.153 * np.cos(a), .28 + .15 * np.sin(a), 0) for a in np.linspace(0, np.pi, 9)], .004, 'steel', 4)
    # the fence: concrete posts with their tops bent out, wires through them, a pair of steel gates, one of them open
    x0, x1, z0, z1 = -18., 12., -11., 19.; P = []; gate = (-5.4, -1.4)
    for i in range(10): P += [(x0 + 3 * i, z0, 0), (x1, z0 + 3 * i, np.pi / 2 * 3), (x0, z1 - 3 * i, np.pi / 2)]; P += [(x1 - 3 * i, z1, np.pi)] if not (gate[0] - .5 < x1 - 3 * i < gate[1] + .5) else []
    P += [(gate[0], z1, np.pi), (gate[1], z1, np.pi)]
    with k.many([T(x, 0, z) @ R('y', a) for x, z, a in P]), k.fine(1.2): k.loft([[V(sx * w_ / 2, y, z + sz * w_ / 2) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y, z, w_ in ((-.05, 0, .125), (1.82, 0, .105), (1.90, -.02, .10), (2.22, -.30, .085), (2.24, -.315, .06))], 'post', (True, True), 30)
    def run(a, b, ys, out):
        a, b = V(*a), V(*b); n = max(1, int(round(np.linalg.norm(b - a) / 3)))
        for y in ys: k.tube([a + (b - a) * i / n + V(0, y, 0) - V(0, .015, 0) * (i % 2) for i in range(n + 1)], .0075, 'wire', 3); k.parts[-1]['den'] = .06
        for h_, w_ in ((2.02, .115), (2.13, .21), (2.22, .29)): k.tube([a + (b - a) * i / n + V(0, h_, 0) + out * w_ - V(0, .02, 0) * (i % 2) for i in range(n + 1)], .0075, 'wire', 3); k.parts[-1]['den'] = .06
    for a, b, o in (((x0, 0, z0), (x1, 0, z0), V(0, 0, -1)), ((x1, 0, z0), (x1, 0, z1), V(1, 0, 0)), ((x0, 0, z0), (x0, 0, z1), V(-1, 0, 0)), ((x0, 0, z1), (gate[0], 0, z1), V(0, 0, 1)), ((gate[1], 0, z1), (x1, 0, z1), V(0, 0, 1))):
        run(a, b, (.10, .95, 1.78), o); a, b = V(*a), V(*b); L = np.linalg.norm(b - a)
        with k.node('net'): k.add([a + V(0, .05, 0), b + V(0, .05, 0), b + V(0, 1.80, 0), a + V(0, 1.80, 0)], [(0, 1, 2), (0, 2, 3)], 'wire'); k.parts[-1]['den'] = .01
    for x, turn, s in ((gate[0], -1.95, 1), (gate[1], .0, -1)):
        with k.at(T(x + s * .10, 0, z1) @ R('y', turn if s > 0 else 0)):
            w = 1.86; k.tube([V(0, .14, 0), V(s * w, .14, 0), V(s * w, 1.86, 0), V(0, 1.86, 0)], .024, 'galv', 7, closed=True)
            k.rod((0, 1.0, 0), (s * w, 1.0, 0), .017, 'galv', 6); k.tube([V(.02 * s, .16, 0), V(s * w * .98, .98, 0)], .013, 'galv', 5); [k.box((s * -.05, y, 0), (.10, .05, .05), 'steel', .006) for y in (.35, 1.65)]; k.box((s * w * .94, 1.05, .03), (.16, .10, .03), 'steel', .006)
            for q in range(13): k.rod((s * (.10 + .14 * q), .15, 0), (s * (.10 + .14 * q), 1.85, 0), .005, 'galv', 4)
            sign_(k, V(s * w * .5, 1.35, -.030), (.42, .60, .006), 'danger', np.pi, 1.6); sign_(k, V(s * w * .5, 1.35, .030), (.42, .60, .006), 'danger', 0, 1.)
    [sign_(k, V(x, 1.30, z), (.42, .60, .006), 'danger', a, 1.6) for x, z, a in ((-4.5, z0 + .012, 0), (x0 + .012, 1.0, np.pi / 2), (x1 - .012, 2.5, -np.pi / 2))]
    stones(k, r)
    k.bake('mast_site', 1024, dict(pebble=stone((.46, .425, .36), .15, 60.), lid=stone((.345, .335, .30), .45, 3.), post=stone((.45, .44, .41), .35, .7), block=stone((.44, .43, .40), .25, 1.), steel=iron((.21, .20, .195), .55), copper=flat((.20, .31, .25), .7, 0, 1.), cable=rubber((.030, .030, .032), .5), galv=tin((.46, .47, .48), .2), hole=flat((.02, .02, .02), .9), yellow=paint((.62, .40, .055), .5, rust=.9, gloss=.5, streak=.7), gear=paint((.20, .27, .24), .45, rust=.7, gloss=.5), grey=paint((.42, .45, .43), .4, rust=.7, gloss=.5), rope=ropes(), drum=wood((.44, .36, .26), (.21, .165, .12), grey=.6, crack=.9), wire=iron((.26, .26, .26), .4), red_=flat((.55, .035, .025), .35, 0, .4), green_=flat((.05, .33, .09), .35, 0, .4), danger=image((300, 430, danger), .4, .9)), near=.02, far=1.2, floor=0., sun=SUN, room=near_things(), eyes=[V(-1.25, 1.95, .1), V(-1.25, 8, .1)], away=.3, keep=('net',))
def ropes():
    """Wire rope laid turn by turn."""
    def f(g): return np.abs(np.sin((g.w[:, 0] * .9 + g.w[:, 1] + g.w[:, 2] * 1.2) * 170))
    def c(g): a = f(g); p = g.w; C = mix(np.tile((.10, .095, .090), (len(p), 1)), (.40, .39, .37), a); C = mix(C, (.27, .16, .09), step(.55, .75, fbm(p * 9, 3)) * .7); return C * (.4 + .7 * g.cav)[:, None], np.full(len(p), .5), np.zeros(len(p))
    return c, lambda g: .002 * f(g)
def near_things(nodes=('mesh',), ids=('mast_hut', 'mast_car')):
    """Triangles of the car and the house, so that they throw their shadows on the rest."""
    import struct; out = []
    for id_ in ids:
        m = T(*CAR) @ R('y', YAW) if id_ == 'mast_car' else np.eye(4)
        try: d = open(os.path.join(OUT, id_ + '.glb'), 'rb').read()
        except OSError: continue
        L = struct.unpack('<I', d[12:16])[0]; j = json.loads(d[20:20 + L]); b = d[28 + L:]
        for nd in j['nodes']:
            if nd.get('name') not in nodes or 'mesh' not in nd: continue
            for pr in j['meshes'][nd['mesh']]['primitives']: a = lambda i, t, n: np.frombuffer(b, t, j['accessors'][i]['count'] * n, j['bufferViews'][j['accessors'][i]['bufferView']]['byteOffset']); v = a(pr['attributes']['POSITION'], np.float32, 3).reshape(-1, 3); t = a(pr['indices'], np.uint32 if j['accessors'][pr['indices']]['componentType'] == 5125 else np.uint16, 1).reshape(-1, 3); out.append(put(m, v)[t])
    return np.concatenate(out) if out else None
def anchors():
    """A block of concrete at the end of each group of stays, with the plate, the screws and a rail round it. Three close by, three further out."""
    k = Kit()
    for far, levs in ((108., (74., 148.)), (196., (222., 305.))):
        with k.many([T(*(b * far)) @ R('y', np.arctan2(-b[0], -b[2])) for b in BACK]):
            k.loft([[V(x, y, z) for y, z in ((-.3, -1.5), (.62, -1.5), (.80, -1.25), (.80, .55), (.30, 1.45), (-.3, 1.45))] for x in (-.95, .95)], 'block', (True, True), 25); k.box((0, .0, -.05), (2.5, .30, 3.7), 'block', .03, 2); [k.box((x, -.02, .5), (2.27, .16, 6.4), 'apron', .02, 2) for x in (-1.145, 1.145)]
            for x in (-.055, .055): k.loft([[V(x + q, y, z) for y, z in ((.5, -.35), (.55, 1.0), (1.05, 1.62), (1.28, 1.50), (1.62, 1.02), (1.50, .82), (.80, -.35))] for q in (-.014, .014)], 'steel', (True, True), 30)
            for lev in levs:
                q0, q1 = strand(k, V(0, 0, 0), V(0, 0, far), lev, 0, 1); f = q1 - q0; f = f / np.linalg.norm(f); at_ = lambda s: f * s
                k.rod(at_(1.62) + V(-.10, 0, 0), at_(1.62) + V(.10, 0, 0), .035, 'steel', 10); k.tube([at_(1.62), at_(1.95)], .045, 'steel', 8); [k.tube([at_(1.95) + V(x, 0, 0), at_(2.75) + V(x, 0, 0)], .020, 'steel', 6) for x in (-.055, .055)]; k.rod(at_(1.93), at_(2.03), .080, 'steel', 8); k.rod(at_(2.67), at_(2.77), .080, 'steel', 8); k.rod(at_(1.95), at_(2.30), .026, 'thread', 8); k.rod(at_(2.42), at_(3.05), .026, 'thread', 8); k.rod(at_(3.05), at_(3.75), .042, 'steel', 10); [k.box(at_(3.95 + .22 * i), (.09, .07, .05), 'steel', .008, None, look((0, 0, 0), f)[:3, :3]) for i in range(3)]
            for x, z in ((-1.7, -2.2), (1.7, -2.2), (1.7, 3.2), (-1.7, 3.2)): k.box((x, .55, z), (.11, 1.2, .11), 'rail', .008, 1)
            for y in (.55, 1.0): [k.rod((-1.7, y, z), (1.7, y, z), .028, 'rail', 6) for z in (-2.2, 3.2)]; [k.rod((x, y, -2.2), (x, y, 3.2), .028, 'rail', 6) for x in (-1.7, 1.7)]
    def green_(C, P, N, ao): return mix(C, (.13, .16, .06), step(.34, .12, P[:, 1] + .3 * (fbm(P * 3, 3) - .5)) * step(.06, .10, P[:, 1]) * .55)
    k.bake('mast_anchor', 512, dict(block=stone((.62, .60, .55), .25, .9), apron=stone((.70, .675, .61), .22, 1.2), steel=iron((.24, .235, .23), .5), thread=flat((.42, .41, .39), .35, 0, .5), rail=paint((.70, .69, .64), .4, rust=.8)), near=.04, far=2., tone=green_, floor=0., sun=SUN)

# ---------------------------------------------------------------- the ground itself, and the grass on it
def lie(X, Z):
    """How high the ground lies. Flat where things stand, uneven in the grass, worn into ruts, sunk under the slab."""
    import build_mast_textures as M; X, Z = np.asarray(X, float), np.asarray(Z, float); P = np.stack([X, Z * 0, Z], -1).reshape(-1, 3); a = fbm(P * .45, 3).reshape(X.shape) - .5; b = fbm(P * 1.7 + 9, 3).reshape(X.shape) - .5; rim = np.maximum(np.abs(X - M.MID[0]), np.abs(Z - M.MID[1]))
    rut = np.minimum(np.abs(X - M.track_x(Z) - .78), np.abs(X - M.track_x(Z) + .78)); h = .10 * a + .05 * b - .05 * step(.35, .05, rut) * step(12.5, 14, Z); still = np.maximum.reduce([step(.6, 0, np.maximum(np.abs(X - x) - w, np.abs(Z - z) - d)) for x, z, w, d in ((-9.9, 5.5, 1.9, 2.7), (-10.3, 8.72, 1.4, .6), (CAR[0], CAR[2], 1.9, 2.6), (2.35, 4.15, 1.3, .9), (4.9, 7.2, 1.0, 1.0), (6.6, 6.0, .8, .4), (-3.2, 2.85, 5.2, .5))])
    h = h * (1 - still) - .012 * still; h = np.minimum(h, .035); slab = np.maximum(np.abs(X + .32) - 4.23, np.abs(Z - .55) - 3.30); return (h - .22 * step(-.10, -.45, slab)) * step(23, 18, rim)
def ground():
    import build_mast_textures as M
    fine = lambda c, a, b, d0, d1: np.unique(np.round(np.concatenate([np.arange(c - a, c + a + .01, d0), np.arange(c - b, c + b + .01, d1)]), 3)); xs, zs = fine(-1.5, 6.5, 23., .5, 1.), fine(1.5, 6.5, 23., .5, 1.); xs = np.unique(np.r_[xs[(xs > M.MID[0] - 23.5) & (xs < M.MID[0] + 23.5)], M.MID[0] - 23.5, M.MID[0] + 23.5]); zs = np.unique(np.r_[zs[(zs > M.MID[1] - 23.5) & (zs < M.MID[1] + 23.5)], M.MID[1] - 23.5, M.MID[1] + 23.5])
    X, Z = np.meshgrid(xs, zs); H = lie(X, Z); v = [np.stack([X, H, Z], -1).reshape(-1, 3)]; a, b = X.shape; k = lambda i, j: i * b + j; t = [np.array([q for i in range(a - 1) for j in range(b - 1) for q in ((k(i, j), k(i + 1, j), k(i + 1, j + 1)), (k(i, j), k(i + 1, j + 1), k(i, j + 1)))])]
    # out to where the air swallows it, ring by ring
    edge = [k(0, j) for j in range(b)] + [k(i, b - 1) for i in range(1, a)] + [k(a - 1, j) for j in range(b - 2, -1, -1)] + [k(i, 0) for i in range(a - 2, 0, -1)]; m = 64; an = np.arange(m) / m * 2 * np.pi; mid = V(M.MID[0], 0, M.MID[1]); n0 = len(v[0]); rings = []
    for q, R_ in enumerate((60, 130, 280, 600, 1300, 2820)): v.append(np.stack([mid[0] * (R_ < 100) + R_ * np.cos(an), 0 * an, mid[2] * (R_ < 100) + R_ * np.sin(an)], -1)); rings.append(n0 + q * m)
    for q in range(5): i, j = np.arange(m), (np.arange(m) + 1) % m; A, B_ = rings[q], rings[q + 1]; t.append(np.concatenate([np.stack([A + i, A + j, B_ + j], -1), np.stack([A + i, B_ + j, B_ + i], -1)]))
    E = np.array(edge); ea = np.arctan2(v[0][E, 2] - mid[2], v[0][E, 0] - mid[0]) % (2 * np.pi); o = np.argsort(ea); E, ea = E[o], ea[o]; ia = ib = 0; band = []; near_ = lambda i: (ea[i % len(E)] + 2 * np.pi * (i // len(E))); far_ = lambda i: an[i % m] + 2 * np.pi * (i // m)
    while ia < len(E) or ib < m:
        if ib >= m or (ia < len(E) and near_(ia + 1) <= far_(ib + 1)): band.append((E[ia % len(E)], E[(ia + 1) % len(E)], rings[0] + ib % m)); ia += 1
        else: band.append((E[ia % len(E)], rings[0] + (ib + 1) % m, rings[0] + ib % m)); ib += 1
    t.append(np.array(band)); v, t = np.concatenate(v), np.concatenate(t); up = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])[:, 1]; t[up < 0] = t[up < 0][:, ::-1]; nn = np.zeros_like(v); f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); [np.add.at(nn, t[:, i], f) for i in range(3)]; nn /= np.maximum(np.linalg.norm(nn, axis=1), 1e-9)[:, None]
    flat_ = lambda v_, t_, n_: (v_, t_, n_, np.tile((1., 0, 0, 1), (len(v_), 1)), v_[:, [0, 2]] * .1)
    K_ = Kit(); [K_.box(((x0 + x1) / 2, -.18, .55), (x1 - x0, .36, 6.6), 'slab', .022, 2) for x0, x1 in ((-4.55, -1.72), (-1.70, 1.00), (1.02, 3.9))]; sv, st, sn, off = [], [], [], 0
    for p in K_.parts: w = p['v'][p['t']]; q = np.cross(w[:, 1] - w[:, 0], w[:, 2] - w[:, 0]); q /= np.linalg.norm(q, axis=1)[:, None]; sv.append(w.reshape(-1, 3)); sn.append(np.repeat(q, 3, 0)); st.append(np.arange(len(w) * 3).reshape(-1, 3) + off); off += len(w) * 3
    write('mast_ground', [('ground', *flat_(v, t, nn)), ('slab', *flat_(np.concatenate(sv), np.concatenate(st), np.concatenate(sn)))]); print('mast_ground', len(t) + sum(len(q) for q in st), 'tris')
    # grass: tufts of blades where nobody walks, thickest along the slab, the walls and the posts. u is where a blade is in its sway, v how far up it is
    from PIL import Image; r = np.random.RandomState(31); A = np.asarray(Image.open(os.path.join(OUT, 'site_b.png')), float) / 255; at_ = lambda x, z: A[int(np.clip((z - M.MID[1]) / M.SPAN * 1024 + 512, 0, 1023)), int(np.clip((x - M.MID[0]) / M.SPAN * 1024 + 512, 0, 1023))]; spots = []
    for _ in range(3600):
        x, z = r.uniform(-15, 9), r.uniform(-10.8, 14); d = np.hypot(x + 1.25, z); g, c, _, w = at_(x, z); 
        if g > .35 or c > .1 or w > .2 or r.rand() > 1.15 * np.exp(-max(d - 3.5, 0) / 4.2): continue
        spots.append((x, z, r.uniform(.05, .15)))
    slab = [(x, z) for x in np.arange(-4.5, 3.9, .13) for z in (-2.80, 3.90)] + [(x, z) for z in np.arange(-2.75, 3.9, .13) for x in (-4.60, 3.96)] + [(x + r.uniform(-.1, .1), z) for x in np.arange(-8.12, -8.06, .1) for z in np.arange(3.3, 7.7, .12)] + [(-11.75 + r.uniform(0, 3.4), 3.22) for _ in range(34)]; spots += [(x + r.uniform(-.05, .05), z + r.uniform(-.05, .05), r.uniform(.07, .24)) for x, z in slab if r.rand() < .45]
    P, U, I = [], [], []
    for x, z, h in spots:
        y = float(lie(np.array([x]), np.array([z]))[0]); u0 = r.rand()
        for j in range(r.randint(4, 7)):
            a = r.uniform(0, 6.283); q = r.uniform(.4, 1.1); w = V(np.cos(a), 0, np.sin(a)); s = V(-w[2], 0, w[0]) * r.uniform(.0035, .0065); root = V(x, y - .01, z) + w * r.uniform(0, .035); tip = root + w * h * q * .75 + V(0, h * r.uniform(.7, 1.25), 0); mid_ = root * .55 + tip * .45 + V(0, h * .16, 0); b = len(P); P += [root - s, root + s, mid_ - s * .8, mid_ + s * .8, tip]; U += [(u0, 0), (u0, 0), (u0, .5), (u0, .5), (u0, 1)]; I += [(b, b + 1, b + 3), (b, b + 3, b + 2), (b + 2, b + 3, b + 4)]
    lawn = 0
    for _ in range(60000):
        x, z = r.uniform(-7.5, 6.5), r.uniform(-7.5, 7.5); g, c, _, w = at_(x, z); d = max(-4.62 - x, x - 3.95, -2.80 - z, z - 3.90, 0)
        if lawn >= 4600 or c > .1 or g > .45 or w > .2 or r.rand() > np.exp(-max(d - .5, 0) / 1.5): continue
        y = float(lie(np.array([x]), np.array([z]))[0]); u0 = r.rand(); lawn += 1
        for j in range(4): a = r.uniform(0, 6.283); h = r.uniform(.030, .075); w = V(np.cos(a), 0, np.sin(a)); s = V(-w[2], 0, w[0]) * r.uniform(.0035, .006); root = V(x, y - .006, z) + w * r.uniform(0, .045); b = len(P); P += [root - s, root + s, root + w * h * r.uniform(.2, .9) + V(0, h, 0)]; U += [(u0, .1), (u0, .1), (u0, .85)]; I += [(b, b + 1, b + 2)]
    P, U, I = np.array(P), np.array(U), np.array(I); write('mast_grass', [('grass', P, I, np.tile((0., 1, 0), (len(P), 1)), np.tile((1., 0, 0, 1), (len(P), 1)), U)]); print('mast_grass', len(spots), 'tufts', len(I), 'tris')

# ---------------------------------------------------------------- further off: trees, hedges, the farm, the village and its church
def clump(k, c, s, r, n=5, m=8, mat='leaf', flat_=.74, rough=1.3):
    D = lambda t, b: V(np.sin(t) * np.cos(b), flat_ * np.cos(t), np.sin(t) * np.sin(b)); k.grid([[c + D(t, b) * s * (1 + rough * (noise(np.array([D(t, b) * 2.7 + c * 3]))[0] - .5)) for b in np.arange(m) / m * 6.2832] for t in np.linspace(.02, np.pi - .02, n)], mat, 85, True, True)
def country():
    """Everything that is only seen from afar, each on its own place in one sheet: warning_light.gd puts them out in numbers. Trees are one metre high in crown radius, houses are full size."""
    k = Kit(); r = np.random.RandomState(8); put_ = lambda nm, i, j=0: (k.pivot.__setitem__(nm, V(26. * i, 0, 34. * j)), T(26. * i, 0, 34. * j))[1]
    for i in range(4):                                                                                    # tree0 to tree3 close by, far0 to far3 in the distance: the same crowns with fewer clumps
        for nm, j, N, a_, b_ in ((f'tree{i}', 0, (11, 13, 9, 12)[i], 5, 8), (f'far{i}', 1, 4, 4, 5)):
            with k.node(nm), k.at(put_(nm, i, j)), k.fine(3.6 if j == 0 else 2.4):
                rr = np.random.RandomState(40 + i); h, wide = ((2.5, 1.), (2.9, .92), (3.7, .62), (2.2, 1.15))[i]
                k.tube([V(0, -.1, 0), V(.03, h * .20, .02), V(-.02, h * .42, .0)], [.13, .095, .07], 'bark', 6 if j == 0 else 4, caps=False)
                for q in range(N):
                    f = (q + .5) / N; a = q * 2.4 + rr.uniform(-.3, .3); d = wide * (1. - .72 * f) * rr.uniform(.45, .80); c = V(np.cos(a) * d, h * (.36 + .50 * f), np.sin(a) * d); s_ = wide * rr.uniform(.42, .58) * (1.12 - .35 * f) * (1. if j == 0 else 1.30); clump(k, c, s_, rr, a_, b_)
                    if j == 0 and q < 4: k.tube([V(0, h * .33, 0), c - V(0, .1, 0)], [.05, .02], 'bark', 4, caps=False)
    for i in range(3):
        nm = f'bush{i}'
        with k.node(nm), k.at(put_(nm, i + 4, 0)), k.fine(3.):
            for q in range(2): clump(k, V(-.45 + .9 * q, .30 + r.uniform(-.05, .12), r.uniform(-.12, .12)), r.uniform(.78, .92), r, 4, 6, 'leaf', .72, .45)
    # houses. The front looks along z
    def house(nm, i, j, w, d, h, rise, wall, roof, bays, doors=(0,), stacks=1, porch=False, wing=False, white='white', far=False):
        with k.node(nm), k.at(put_(nm, i, j)), k.fine(.6 if far else 1.):
            def shell(w, d, h, rise, x0=0, z0=0, turn=False):
                with k.at(T(x0, 0, z0) @ R('y', np.pi / 2 if turn else 0)):
                    k.box((0, h / 2 - .2, 0), (w, h + .4, d), wall, 0, 1); [k.loft([[V(s * (w / 2 - .02) + q, h - .02, -d / 2), V(s * (w / 2 - .02) + q, h - .02, d / 2), V(s * (w / 2 - .02) + q, h + rise, 0)] for q in (-.02, .02)], wall, (True, True), 30) for s in (-1, 1)]
                    for s in (-1, 1):
                        sl = rise / (d / 2); P = [[V(x, h + rise + .10 - q * sl, s * q) for x in np.linspace(-w / 2 - .25, w / 2 + .25, 2 if far else 5)] for q in (0, d / 4, d / 2 + .35)]; P[1] = [p - V(0, .05, 0) for p in P[1]]; k.grid(P, roof, 40, flip=s < 0); k.grid([P[2], [p - V(0, .14, 0) for p in P[2]]], 'trim', 40, flip=s < 0)
                        if far: continue
                        k.grid([[p - V(0, .16, 0) for p in P[2]], [p - V(0, .16, 0) for p in P[0]]], 'dark', 40, flip=s < 0)
                        for e in (-1, 1): k.loft([[V(e * (w / 2 + .25) + q, h + rise + .12, 0), V(e * (w / 2 + .25) + q, h + rise + .12 - sl * (d / 2 + .35), s * (d / 2 + .35)), V(e * (w / 2 + .25) + q, h + rise - .08 - sl * (d / 2 + .35), s * (d / 2 + .35)), V(e * (w / 2 + .25) + q, h + rise - .08, 0)] for q in (-.03, .03)], 'trim', (True, True), 30)
                    if not far: k.rod((-w / 2 - .27, h + rise + .10, 0), (w / 2 + .27, h + rise + .10, 0), .10, 'ridge', 5)
            shell(w, d, h, rise)
            if wing: shell(d * .62, w * .42, h * .82, rise * .7, w * .30, d * .5 + d * .20, True)
            low_ = h > 4.
            for s in (1, -1):
                for x in np.linspace(-w / 2 + w / (2 * bays), w / 2 - w / (2 * bays), bays):
                    for y, hh in (((1.35, 1.25), (3.75, 1.15)) if low_ else ((1.45, 1.15),)):
                        if s > 0 and y < 2 and any(abs(x - q) < .6 for q in doors): k.box((x, 1.02, d / 2 + .02), (.95, 2.04, .08), 'door', 0, 1); far or k.box((x, 2.12, d / 2 + .03), (1.15, .10, .12), 'trim', 0, 0); continue
                        if wing and s > 0 and x > w * .05: continue
                        if far: k.box((x, y, s * (d / 2 + .02)), (1.05, hh + .08, .04), 'glazing', 0, 1); continue
                        k.box((x, y, s * (d / 2 + .010)), (1.12, hh + .16, .05), white, 0, 1); k.box((x, y, s * (d / 2 + .028)), (.94, hh - .02, .03), 'glazing', 0, 1); k.box((x, y - hh / 2 - .10, s * (d / 2 + .06)), (1.25, .08, .16), 'trim', 0, 0)
            for q in range(stacks): x = (-1, 1)[q] * (w / 2 - .45); k.box((x, h + rise + .35, 0), (.62, 1.7, .75), 'brick', 0, 1); [] if far else k.box((x, h + rise + 1.12, 0), (.74, .14, .87), 'brick', 0, 0); [] if far else [k.rod((x, h + rise + 1.15, z), (x, h + rise + 1.52, z), .11, 'pot', 6) for z in (-.18, .18)]
            if porch: k.box((doors[0] * 1., 2.45, d / 2 + .55), (1.7, .12, 1.2), roof, 0, 0); [k.box((doors[0] + s * .7, 1.2, d / 2 + 1.0), (.10, 2.4, .10), 'trim', 0, 1) for s in (-1, 1)]
        with k.node(nm + '_lit'), k.at(put_(nm + '_lit', i, j)):
            xs = np.linspace(-w / 2 + w / (2 * bays), w / 2 - w / (2 * bays), bays)
            for x, y, s in ((xs[0], 1.4, 1), (xs[-1], 1.4, -1), (xs[len(xs) // 2 - 1], 3.75 if low_ else 1.45, -1)): k.box((x, y, s * (d / 2 + .036)), (.92, 1.08, .03), 'lamplight', 0, 1)
    for q, a in enumerate(((9.5, 6.4, 5.1, 2.7, 'render', 'slate', 3, (0,), 2, True), (8.2, 6.0, 4.9, 2.9, 'brick', 'tile', 3, (-2.73,), 1, False, True), (10.5, 6.2, 2.7, 2.6, 'stone', 'slate', 4, (1.31,), 2), (7.2, 6.8, 5.0, 2.5, 'cream', 'tile', 2, (1.8,), 1, True))): house(f'home{q}', q, 3, *a, far=True); q in (1, 2) and house(f'house{q}', q, 2, *a)
    with k.node('barn'), k.at(put_('barn', 4, 2)):                                                        # the farm's big shed, and a silo beside it
        k.box((0, 2.3, 0), (18, 5., 9.5), 'boards', 0, 1); [k.loft([[V(s * 8.98 + q, 4.78, -4.75), V(s * 8.98 + q, 4.78, 4.75), V(s * 8.98 + q, 7.7, 0)] for q in (-.02, .02)], 'boards', (True, True), 30) for s in (-1, 1)]
        for s in (-1, 1): k.grid([[V(x, 7.85 - q * .62, s * q) for x in np.linspace(-9.4, 9.4, 7)] for q in (0, 2.6, 5.1)], 'iron_', 40, flip=s < 0); k.grid([[V(x, 7.70 - q * .62, s * q) for x in (-9.4, 9.4)] for q in (5.1, 0)], 'dark', 40, flip=s < 0)
        k.box((-2.5, 2.0, 4.78), (4.6, 4.0, .10), 'dark', 0, 1); k.box((2.4, 2.0, 4.86), (4.8, 4.1, .10), 'bdoor', 0, 1); k.box((0, 4.1, 4.90), (10, .16, .12), 'dark', 0, 0); [k.box((x, 3.0, -4.8), (1.5, 1.1, .08), 'glazing', 0, 1) for x in (-6, -2, 2, 6)]
        with k.at(T(11.3, 0, -1.5)): k.lathe([(.0, 9.1), (.8, 8.95), (1.45, 8.45), (1.75, 7.8), (1.75, 5.2), (1.80, 5.15), (1.75, 5.1), (1.75, 2.7), (1.80, 2.65), (1.75, 2.6), (1.75, -.1)], 'iron_', 14, 40)
    with k.node('church'), k.at(put_('church', 5, 2)):
        k.box((0, 4.3, 0), (10, 9.0, 24), 'stone', 0, 1); [k.loft([[V(-5, 8.78, s * 11.98 + q), V(5, 8.78, s * 11.98 + q), V(0, 14.3, s * 11.98 + q)] for q in (-.02, .02)], 'stone', (True, True), 30) for s in (-1, 1)]
        for s in (-1, 1): k.grid([[V(s * q, 14.6 - q * 1.08, z) for z in np.linspace(-12.3, 12.3, 5)] for q in (0, 2.8, 5.5)], 'slate', 40, flip=s > 0); [(k.box((s * 5.35, 2.8, z), (.8, 6.0, .7), 'stone', 0, 1), k.box((s * 5.2, 6.3, z), (.5, 1.2, .7), 'stone', 0, 1)) for z in (-11, -5.5, 0, 5.5)]; [k.loft([[V(s * (5.02 + q), y, z + w_) for y, w_ in ((2.6, -.7), (2.6, .7), (5.4, .7), (6.6, 0), (5.4, -.7))] for q in (0, .04)], 'glazing', (True, True), 30) for z in (-8.2, -2.7, 2.7, 8.2)]
        k.box((0, 10.8, 15.4), (7, 22, 7), 'stone', 0, 1); [k.box((sx * 3.4, 6 + 6 * q, 15.4 + sz * 3.4), (1.2 - .2 * q, 12 + 1, 1.2 - .2 * q), 'stone', 0, 1) for sx in (-1, 1) for sz in (-1, 1) for q in (0, 1)]; k.box((0, 21.9, 15.4), (7.6, .5, 7.6), 'stone', 0, 0); k.box((0, 14.2, 15.4), (7.3, .3, 7.3), 'stone', 0, 0)
        for a in range(4):
            with k.at(T(0, 0, 15.4) @ R('y', a * np.pi / 2)): k.loft([[V(w_, y, 3.51 + q) for y, w_ in ((16.4, -.9), (16.4, .9), (18.8, .9), (20.1, 0), (18.8, -.9))] for q in (0, .04)], 'dark', (True, True), 30); [k.box((q, 22.5, 3.55), (1.0, .8, .35), 'stone', 0, 0) for q in (-3.1, -1.05, 1.05, 3.1)]
        a = np.arange(8) / 8 * 6.2832 + .3927; k.loft([[V(q * np.cos(t), y, 15.4 + q * np.sin(t)) for t in a] for q, y in ((3.55, 22.0), (2.5, 27.5), (1.35, 34.5), (.04, 44.))], 'slate', (True, True), 30); k.rod((0, 43.8, 15.4), (0, 46.0, 15.4), .06, 'dark', 4); k.box((0, 45.3, 15.4), (.9, .10, .10), 'dark', 0, 0)
        k.loft([[V(w_, y, 18.92 + q) for y, w_ in ((-.1, -1.0), (-.1, 1.0), (2.6, 1.0), (3.8, 0), (2.6, -1.0))] for q in (0, .05)], 'door', (True, True), 30)
    def far_(C, P, N, ao): d_ = step(1.5, .2, P[:, 1] + .8 * (fbm(P * 1.1, 3) - .5)) * step(.5, .2, np.abs(N[:, 1])); return mix(C, C * V(.62, .64, .52), d_ * .6)
    k.bake('mast_far', 1024, dict(leaf=F.leaves((.105, .150, .042), (.360, .410, .150)), bark=wood((.20, .16, .12), (.09, .07, .05), grey=.5, crack=1.), render=F.limewash(), cream=flat((.60, .54, .40), .9, 0, 1.2), brick=F.bricks((.40, .20, .14), (.42, .39, .34), .45, .16), stone=stone((.46, .43, .36), .25, 1.4), slate=tiles((.165, .175, .20)), tile=tiles((.36, .165, .105)), ridge=flat((.22, .15, .12), .9), trim=flaky((.62, .61, .56), None, .25), white=flaky((.68, .67, .62), None, .15), glazing=panes_(), door=paint((.13, .20, .18), .3), dark=flat((.05, .045, .04), .95), pot=flat((.42, .22, .14), .85), boards=wood((.20, .17, .14), (.09, .075, .06), grey=.6, crack=1.), bdoor=paint((.26, .09, .065), .5), iron_=F.corrugated(), lamplight=flat((1., .62, .28), .9, 0, 0.)), near=.10, far=3., tone=far_, floor=.12, sun=SUN, keep=tuple(f'{a}{i}_lit' for i in range(4) for a in ('home', 'house')))
def tiles(tone):
    """A roof from afar: rows of slates, some darker, some mossy."""
    def c(g):
        p = g.w; u = np.where(np.abs(g.n[:, 0]) > np.abs(g.n[:, 2]), p[:, 2], p[:, 0]); j = np.floor(p[:, 1] / .22); i = np.floor(u / .42 + .5 * (j % 2)); q = np.sin(i * 12.99 + j * 78.2) * 43758.5; q -= np.floor(q); edge = step(.75, .98, p[:, 1] / .22 - j); C = np.asarray(tone) * (.62 + .60 * q + .5 * (fbm(p * 1.3, 4) - .5))[:, None] * (1 - .45 * edge)[:, None]; m = step(.56, .74, fbm(p * .8 + 5, 4)); return mix(C, (.16, .17, .075), m * .55), np.full(len(p), .85), np.zeros(len(p))
    return c, None
def panes_():
    """A window from afar: dark glass, and the bars across it."""
    def c(g): u, v = g.q[:, 1] / np.maximum(g.half[:, 1], 1e-3), g.q[:, 2] / np.maximum(g.half[:, 2], 1e-3); b = np.maximum(step(.14, .06, np.abs(u)), step(.10, .04, np.abs(np.abs(v) - .0))); return mix(np.tile((.045, .055, .065), (len(u), 1)), (.55, .54, .50), b), mix(np.full((len(u), 1), .14), .8, b)[:, 0], np.zeros(len(u))
    return c, None

def places():
    """Where all of it stands, from tools/land.json: x, z, turn, size, written to episodes/warning_light/places.gd."""
    d = json.load(open(os.path.join(HERE, 'land.json'))); r = np.random.RandomState(6); out = {}; free = lambda x, z, m=7.: all(np.hypot(x - b[0] * f, z - b[2] * f) > m for b in BACK for f in (108., 196.)) and np.hypot((x + 62) / 24, (z + 168) / 17) > .98
    add = lambda k, x, z, a, s_: out.setdefault(k, []).extend((round(float(x), 1), round(float(z), 1), round(float(a), 2), round(float(s_), 2)))
    T_ = sorted((t for t in d['trees'] if np.hypot(t[0], t[1]) > 42 and free(t[0], t[1])), key=lambda t: np.hypot(t[0], t[1])); near = [t for t in T_ if np.hypot(t[0], t[1]) < 260]; rest = [t for t in T_ if np.hypot(t[0], t[1]) >= 260]
    for x, z, s_ in near: add(f'tree{r.choice(4, p=[.34, .28, .10, .28])}', x, z, r.uniform(-.5, .5), s_ * .92)
    for x, z, s_ in rest[:640]: add(f'far{r.choice(4, p=[.34, .28, .10, .28])}', x, z, r.uniform(-.5, .5), s_ * .95)
    for a, s_ in ((-2.6, 4.6), (-1.9, 5.2), (-2.2, 3.9), (1.9, 4.4)): add(f'tree{r.randint(4)}', -62 + 25 * np.cos(a), -168 + 18 * np.sin(a), 0, s_)                                      # round the farm
    for x, z, s_ in d['bushes']:
        if free(x, z): add(f'bush{r.randint(3)}', x, z, r.uniform(-.4, .4) + (0 if r.rand() < .5 else 1.57), s_ * 1.05)
    add('house1', -73, -163, .45, 1.); add('barn', -53, -176, .25, 1.); add('house2', -46, -159, -1.1, .8); done = []
    for x, z in d['houses']:
        if np.hypot(x, z) < 60 or any(np.hypot(x - a, z - b) < 12.5 for a, b in done): continue
        done.append((x, z)); add(f'home{r.choice(4, p=[.27, .27, .22, .24])}', x, z, (.25 if x * z > 0 else -.3) + r.randint(4) * np.pi / 2 + r.uniform(-.15, .15), r.uniform(.9, 1.1))
    add('church', -316, -470, .35, 1.)
    open(os.path.join(HERE, '..', 'episodes', 'warning_light', 'places.gd'), 'w').write('extends RefCounted\n## Written by tools/build_mast_props.py places: x, z, turn and size of every tree, bush and house, from the foot of the mast.\nconst ALL := {' + ', '.join(f'"{k}": [{", ".join(f"{q:g}" for q in v)}]' for k, v in sorted(out.items())) + '}\n'); print({k: len(v) // 4 for k, v in sorted(out.items())})

if __name__ == '__main__':
    for q in sys.argv[1:] or ['car', 'hut', 'site', 'anchors', 'country', 'places', 'ground']: globals()[q]()
