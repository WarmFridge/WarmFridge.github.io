#!/usr/bin/env python3
"""The shop in "No Strings Attached": python3 tools/build_doll_shop.py [room near things shade]
You stand at the origin and look along -z at the counter. The door and the shop window are on your right (+x), the shelves with the dolls on your left, the cabinet and the bench with the dummies behind you.
Put in place by episodes/no_strings_attached/shop.gd. The wallpaper and the other surfaces come from tools/build_doll_textures.py."""
import os, sys
import numpy as np
from hard import *
from hard import OUT, _grime, _o
from build_motel_props import rrect, slab, panelled, hinge, knob, pull, china, load_tris, dialplate
from build_clinic_props import quad
from build_dark_props import ball, walnut
import things as TH
from things import *
HP = np.pi / 2
ROOM = (-1.30, 1.30, -2.35, 1.55); TALL = 2.60; DOOR = (-.86, -.06, 2.08); WINDOW = (.15, 1.25, .66, 2.10); BAY = .42
SHELF = (-1.30, -1.00, -.95, .85); BOARDS = (.28, .74, 1.34, 1.96); COUNTER = (-1.30, .74, -1.42, -.92, .92); CAB = (-1.28, -.40, 1.13, 1.55, 1.95); BENCH = (-.26, .98, 1.17, 1.53, .46); STOOL = (-.35, -1.86, .60); LAMP = (-.05, 1.86, -1.02)
SEE = [(x, y, z) for x in (-.6, 0, .7) for y in (1.0, 1.6) for z in (-.6, .1, .7)] + [(0, 1.95, .1), (-.6, 1.95, -.5), (.7, 1.95, -.5), (.5, 1.95, .7), (0, .45, .1), (.4, .5, -.4), (-.5, .5, .5), (-1.02, .95, -.3), (-1.02, .95, .35)]      # standing, tall, on the floor, and from the shelf at the end
def shell():
    """The walls, so that they shade what stands against them."""
    l, r, f, b = ROOM; H = TALL; t = quad((l, 0, f), (r, 0, f), (r, 0, b), (l, 0, b)) + quad((l, H, f), (r, H, f), (r, H, b), (l, H, b)) + quad((l, 0, f), (l, H, f), (l, H, b), (l, 0, b)) + quad((l, 0, f), (r, 0, f), (r, H, f), (l, H, f)) + quad((l, 0, b), (r, 0, b), (r, H, b), (l, H, b))
    for a, c, y0, y1 in ((f, DOOR[0], 0, H), (DOOR[0], DOOR[1], DOOR[2], H), (DOOR[1], WINDOW[0], 0, H), (WINDOW[0], WINDOW[1], 0, WINDOW[2]), (WINDOW[0], WINDOW[1], WINDOW[3], H), (WINDOW[1], b, 0, H)): t += quad((r, y0, a), (r, y1, a), (r, y1, c), (r, y0, c))
    return np.array(t)

# ---------------------------------------------------------------- what it is made of
mahog = lambda tone=(.175, .078, .042), shine=.30: walnut(tone, shine)
OAK = timber((.265, .165, .090), (.115, .064, .034), ring=.0050, gloss=.55, crack=.35, knots=1); PINE = timber((.400, .285, .165), (.225, .140, .075), ring=.0060, gloss=.75, crack=.4, knots=2)
GREEN = coated((.135, .185, .140), OAK, .40, (.300, .280, .200), .38); CREAM = coated((.560, .515, .400), OAK, .42, (.40, .37, .28), .42); DEEP = coated((.180, .052, .046), PINE, .45, (.40, .36, .28), .34); BLUE = coated((.085, .140, .215), PINE, .5, None, .40); YELLOW = coated((.560, .390, .115), PINE, .5, None, .42); RED = coated((.430, .065, .050), PINE, .5, None, .36); WHITE = coated((.640, .610, .530), PINE, .55, None, .45)
def plush(tone): return textile(tone, .0012, 1.4, .97, .7)
def eyeball(iris):
    """Glass, looking along its own z."""
    def c(g):
        q = g.q / np.maximum(np.linalg.norm(g.q, axis=1), 1e-9)[:, None]; a = np.arccos(np.clip(q[:, 2], -1, 1)); C = np.tile(V(.74, .72, .66), (len(q), 1)); th = np.arctan2(q[:, 1], q[:, 0]); C = mix(C, np.asarray(iris) * (.6 + .7 * noise(np.stack([np.cos(th) * 9, np.sin(th) * 9, a * 3], -1)))[:, None], step(.50, .46, a)); C = mix(C, V(.03, .03, .03), step(.06, .0, np.abs(a - .48)) * .8); return mix(C, V(.008, .008, .010), step(.23, .20, a)), np.full(len(q), .08), np.zeros(len(q))
    return c, None
def pic(W, H, f, **k): return art(W, H, f, **k)
def says(lines, ink=(56, 34, 22), bg=(214, 196, 150, 255), W=512, H=160):
    def f(d, w, h): n = len(lines); [d.text((w / 2, h * (i + .5) / n), t, font=font(h / n * s), fill=ink, anchor='mm') for i, (t, s) in enumerate(lines)]; d.rectangle([w * .02, h * .05, w * .98, h * .95], outline=ink, width=max(int(h * .02), 1))
    return art(W, H, f, bg)
def curved(k, r, h0, h1, mat, n=24): k.lathe([(r, h1), (r, h0)], mat, n)

# ---------------------------------------------------------------- the shop
def case(k, W, H, D, boards, mat, back=None, post=.045, lip=True):
    """Shelves W wide from the origin along x, their front at z = 0 and their back at -D."""
    for x in (post / 2, W - post / 2): k.box((x, H / 2, -D / 2), (post, H, D), mat, .004, 1)
    if back: k.box((W / 2, H / 2, -D + .006), (W - post * 2, H, .010), back, 0, 1)
    for y in boards:
        k.box((W / 2, y - .012, -D / 2), (W - post * 2, .024, D - .012), mat, .002, 0)
        if lip: k.box((W / 2, y - .016, .004), (W - post * 2, .034, .010), mat, .003, 0)
    k.trim([(0, H), (W, H)], [(0, 0)], mat) if False else k.loft([[V(x, H + y, z) for x, z in ((-o, -D), (W + o, -D), (W + o, o), (-o, o))] for y, o in ((-.02, .0), (.0, .004), (.012, .020), (.030, .034), (.046, .036), (.052, .030))], mat, (True, True), 30, grain=0)
    k.box((W / 2, .045, -D / 2 - .004), (W - .01, .09, D - .03), mat, .003, 0)
def skirting(k, a, b, n):
    a, b, n = V(a[0], 0, a[1]), V(b[0], 0, b[1]), V(*n); d = b - a; L = np.linalg.norm(d); u = d / L
    k.loft([[a + u * t + V(0, y, 0) + n * z for y, z in ((.0, .0), (.0, .020), (.125, .020), (.140, .014), (.156, .010), (.162, .0))] for t in np.linspace(0, L, max(2, int(L / .7) + 1))], 'dado', (True, True), 40, grain=2)
def dado(k, a, b, n, top=.94):
    """Matchboarding up to the rail."""
    a, b, n = V(a[0], 0, a[1]), V(b[0], 0, b[1]), V(*n); d = b - a; L = np.linalg.norm(d); u = d / L; m = max(1, int(round(L / .085))); w = L / m
    for i in range(m): k.loft([[a + u * (w * (i + q)) + V(0, y, 0) + n * z for q, z in ((0, .001), (.0, .006), (.06, .011), (.94, .011), (1, .006), (1, .001))] for y in (.155, top - .02)], 'dado', (False, False), 30, grain=2)
    k.loft([[a + u * t + V(0, top + y, 0) + n * z for y, z in ((-.040, .0), (-.040, .014), (-.020, .018), (-.008, .034), (.006, .036), (.012, .030), (.012, .0))] for t in np.linspace(0, L, max(2, int(L / .7) + 1))], 'dado', (True, True), 40, grain=2); skirting(k, a[[0, 2]], b[[0, 2]], n)
def stuff():
    return Shop(mahog=mahog(), burl=mahog((.215, .100, .050), .46), oak=OAK, pine=PINE, dado=GREEN, cream=CREAM, deep=DEEP, blue=BLUE, yellow=YELLOW, red=RED, white=WHITE, gap=flat((.010, .008, .007), .95, 0, 0), bras=brass((.50, .35, .14), shine=.6), dull=brass((.36, .26, .12), shine=.3, green=.4), box=carton((.42, .33, .22), .3), card=flat((.60, .53, .40), .85), tinny=tin((.42, .43, .44), .2), brown=plush((.215, .130, .068)), wool=plush((.33, .12, .10)), coat=plush((.060, .058, .070)), linen=plush((.55, .50, .40)), china=china((.66, .62, .54), .4), black=flat((.018, .017, .017), .35), felt=plush((.045, .110, .070)), hair=flat((.24, .14, .07), .95), leather=flat((.155, .072, .038), .50), green=flat((.05, .16, .09), .18), iron=iron())
def room():
    k = stuff(); l, r, f, b = ROOM; rs = np.random.RandomState(5)
    # ---- round the walls
    for a, c, n in (((l, b), (l, SHELF[3] + .02), (1, 0, 0)), ((CAB[1], b), (r, b), (0, 0, -1)), ((r, WINDOW[1] + .06), (r, b), (-1, 0, 0)), ((r, WINDOW[0] - .06), (r, DOOR[1] + .07), (-1, 0, 0)), ((r, f), (r, DOOR[0] - .07), (-1, 0, 0))): dado(k, a, c, n)
    dado(k, (r, WINDOW[0] - .06), (r, WINDOW[1] + .06), (-1, 0, 0), WINDOW[2] - .05)
    for a, c, n in (((l, f), (r, f), (0, 0, 1)), ((r, f), (r, b), (-1, 0, 0)), ((r, b), (l, b), (0, 0, -1)), ((l, b), (l, f), (1, 0, 0))):
        a, c, n = V(a[0], 0, a[1]), V(c[0], 0, c[1]), V(*n); d = c - a; L = np.linalg.norm(d); u = d / L; k.loft([[a + u * t + V(0, TALL + y, 0) + n * z for y, z in ((-.10, .0), (-.098, .008), (-.070, .014), (-.040, .040), (-.024, .062), (-.012, .068), (.0, .070), (.0, .0))] for t in np.linspace(0, L, 5)], 'cream', (False, False), 40, True, grain=2)['stay'] = True
    # ---- the door case, and the frame of the shop window with its deep sill
    for z in DOOR[:2]: s = -1 if z == DOOR[0] else 1; k.box((r - .010, DOOR[2] / 2, z + s * .040), (.030, DOOR[2], .080), 'dado', .006, 1); k.box((r + .06, DOOR[2] / 2, z + s * .004), (.13, DOOR[2], .018), 'dado', .003, 1)
    zc = (DOOR[0] + DOOR[1]) / 2; k.box((r - .012, DOOR[2] + .045, zc), (.034, .090, .98), 'dado', .006, 2); k.box((r + .06, DOOR[2] + .004, zc), (.13, .018, .80), 'dado', .003, 2); k.box((r + .05, .008, zc), (.16, .020, .80), 'oak', .004, 2)
    z0, z1, y0, y1 = WINDOW; zm = (z0 + z1) / 2
    for z, s in ((z0, -1), (z1, 1)): k.box((r - .010, (y0 + y1) / 2, z + s * .034), (.030, y1 - y0 + .10, .068), 'dado', .006, 1); k.box((r + BAY / 2, (y0 + y1) / 2, z + s * .008), (BAY, y1 - y0, .022), 'cream', .002, 1)
    k.box((r - .012, y1 + .050, zm), (.034, .100, z1 - z0 + .17), 'dado', .006, 2); k.box((r + BAY / 2, y1 + .010, zm), (BAY, .022, z1 - z0), 'cream', .002, 2); k.box((r + BAY / 2 - .02, y0 - .012, zm), (BAY + .08, .026, z1 - z0 + .02), 'oak', .005, 2)
    for z in (z0 + .010, z0 + (z1 - z0) / 3, z0 + (z1 - z0) * 2 / 3, z1 - .010): k.box((r + BAY + .012, (y0 + y1) / 2, z), (.034, y1 - y0, .030), 'dado', .006, 1)
    for y in (y0 + .012, y1 - .34, y1 - .012): k.box((r + BAY + .012, y, zm), (.032, .030, z1 - z0), 'dado', .006, 2)
    for z in (z0 + .03, z1 - .03): k.box((r - .035, y1 + .015, z), (.030, .050, .012), 'dull', .002, 1)                           # what the blind hangs in
    k.rod((r - .035, y1 + .018, z0 + .035), (r - .035, y1 + .018, z1 - .035), .016, 'pine', 12)
    # ---- a stool for her, a cushion on it
    sx, sz, sy = STOOL
    with k.at(T(sx, 0, sz)):
        k.lathe([(.0, sy - .030), (.165, sy - .030), (.172, sy - .038), (.172, sy - .052), (.160, sy - .062), (.0, sy - .062)], 'oak', 28); k.lathe([(.0, sy + .010), (.070, sy + .010), (.130, sy + .002), (.160, sy - .014), (.160, sy - .026), (.140, sy - .032)], 'wool', 26, 70)
        for a in np.arange(4) * HP + .785: c, s = np.cos(a), np.sin(a); turned(k, (c * .205, 0, s * .205), (c * .125, sy - .060, s * .125), ((0, .014), (.10, .017), (.13, .012), (.16, .019), (.45, .021), (.70, .015), (.74, .021), (.78, .015), (1, .017)), 'oak', 10)
        for a in np.arange(4) * HP: c, s = np.cos(a), np.sin(a); k.rod(((c - s) * .125, .20, (s + c) * .125), ((c + s) * .125, .20, (s - c) * .125), .0085, 'oak', 8)
    # ---- behind her: more shelves, with what she mends them with
    with k.at(T(l + .02, 0, f + .25)):
        W = 1.90; case(k, W, 2.02, .25, (.50, .92, 1.28, 1.64), 'oak', 'pine'); free = {0: 1.40, 1: .48}
        for j, y in enumerate((.92, 1.28, 1.64)):
            x = .10
            while x < W - .10:
                what = (j * 5 + int(x * 7.3)) % 6; hgt = .30
                if j in free and x > free[j] - .16: x += .012; print('a jar of eyes can stand at', round(l + .02 + x + .045, 3), y); x += .112; free.pop(j)                       # the glass ones are put there by shop.gd
                turn_ = rs.uniform(-.2, .2); need = {0: .27, 1: .10, 2: .16, 3: .18, 4: .10, 5: .11}[what]
                if x + need > W - .055: break                                                # nothing sticks out through the side of the case
                with k.at(T(x + (.02 if turn_ < 0 and what in (0, 3) else 0), y, -.12) @ R('y', turn_ * (.5 if what in (0, 3) else 1))):
                    if what == 0: bw = rs.uniform(.16, .22); k.box((bw / 2, .055, 0), (bw, .11, .18), ('box', 'cream', 'deep')[j], .002, 0); k.box((bw / 2, .108, 0), (bw + .006, .026, .186), ('box', 'cream', 'deep')[j], .002, 0); x += bw + .03
                    elif what in (1, 4): rr = rs.uniform(.032, .045); hh = rs.uniform(.10, .15); k.lathe([(.0, hh + .018), (rr * .72, hh + .018), (rr * .76, hh + .012), (rr * .76, hh)], 'dull', 18); k.lathe([(rr * .74, hh), (rr * .95, hh - .012), (rr, hh - .024), (rr, .006), (rr * .92, .0), (.0, .0)], ('green', 'china')[what == 4], 18); x += rr * 2 + .035
                    elif what == 2: [k.tube(curve([V(q * .022, .012, .02), V(q * .022, .026, -.01), V(q * .022 + .004, .012, -.05)], 3), .009, 'linen', 7) for q in range(4)]; k.box((.04, .004, 0), (.13, .008, .15), 'pine', .002, 0); x += .16
                    elif what == 3:                                                                       # books of patterns
                        q = 0.
                        for _ in range(5): t = rs.uniform(.018, .034); hh = rs.uniform(.17, .23); k.box((q + t / 2, hh / 2, .01), (t, hh, .15), ('deep', 'blue', 'dado', 'leather')[rs.randint(4)], .003, 1); q += t + .001
                        x += q + .03
                    else: k.lathe([(.040, .080), (.036, .082), (.034, .075), (.030, .010), (.0, .008)], 'tinny', 16); k.lathe([(.040, .080), (.034, .0), (.0, .0)], 'tinny', 16); [k.rod((.012 * np.cos(q), .02, .012 * np.sin(q)), (.045 * np.cos(q), .19 + .02 * np.sin(q * 3), .045 * np.sin(q)), .0028, 'pine', 6) or k.rod((.045 * np.cos(q), .19 + .02 * np.sin(q * 3), .045 * np.sin(q)), (.052 * np.cos(q), .215 + .02 * np.sin(q * 3), .052 * np.sin(q)), .0040, 'hair', 6, .001, .0015) for q in np.arange(6) * 1.05]; x += .12
    # ---- a clock in a wooden case
    with k.at(T(.95, 1.62, f)), k.fine(1.9): clock(k)
    # ---- the bench the dummies sit on, and the trunk they came in
    x0, x1, za, zb, h = BENCH; w = x1 - x0; k.box(((x0 + x1) / 2, h - .016, (za + zb) / 2), (w, .032, zb - za), 'oak', .006, 0); [k.prism([(-.15, 0), (-.10, 0), (-.05, .09), (.05, .09), (.10, 0), (.15, 0), (.12, h - .032), (-.12, h - .032)], .028, 'oak', .003, m=None) if False else k.box((x, (h - .03) / 2, (za + zb) / 2), (.030, h - .03, .28), 'oak', .004, 1) for x in (x0 + .10, x1 - .10)]; k.box(((x0 + x1) / 2, .17, (za + zb) / 2), (w - .2, .05, .022), 'oak', .004, 0)
    with k.at(T(.42, 0, 1.33)):
        k.box((0, .165, 0), (.66, .25, .26), 'leather', .008, 0); [k.box((sx * .33, .165, sz * .13), (.030, .26, .030), 'dull', .004, 1) for sx in (-1, 1) for sz in (-1, 1)]; [k.box((s * .20, .165, 0), (.040, .258, .268), 'pine', .003, 1) for s in (-1, 1)]; k.box((0, .215, -.133), (.67, .012, .008), 'dull', .002, 0); k.box((0, .205, -.139), (.060, .070, .010), 'dull', .003, 1)
        for i, (t, x, y, a, bg) in enumerate((('CHESTER & CO', -.02, .12, .05, (196, 62, 44, 255)), ('BLACKPOOL', -.27, .15, -.10, (56, 92, 120, 255)), ('GAIETY', .28, .13, .12, (214, 178, 90, 255)))): im = art(256, 120, lambda d, W_, H_: d.text((W_ / 2, H_ / 2), t, font=font(H_ * .30), fill=(246, 234, 200, 255) if i < 2 else (60, 30, 20, 255), anchor='mm'), bg); k.box((x, y, -.1312), (.12, .056, .0012), k.on('card', P_(im, .118, .055, T(x, y, -.1318) @ R('y', np.pi), deep=.005, age=.6)), 0, 0)
    # ---- the bell over the door, and a hook for the pole
    zb_ = zc; k.box((r - .035, DOOR[2] + .13, zb_), (.004, .09, .030), 'dull', .001, 1)
    with k.node('bell', pivot=V(r - .035, DOOR[2] + .17, zb_)) if False else k.node('bell'):
        c = V(r - .125, DOOR[2] + .085, zb_); k.tube(curve([V(r - .036, DOOR[2] + .15, zb_), V(r - .055, DOOR[2] + .20, zb_), V(r - .10, DOOR[2] + .195, zb_), c + V(0, .045, 0)], 5), .0024, 'dull', 6, flat=1.)
        with k.at(T(*c)): k.lathe([(.0, .046), (.010, .045), (.017, .036), (.021, .018), (.027, .004), (.036, -.006), (.034, -.008), (.024, .002), (.017, .016), (.012, .032), (.0, .036)], 'bras', 22); k.rod((0, .030, 0), (0, -.008, 0), .0016, 'dull', 6); k.add(*[q + (V(0, -.011, 0) if j == 0 else 0) for j, q in enumerate(ball(.0055, 10, 6))], 'dull', 80)
    k.pivot['bell'] = V(r - .036, DOOR[2] + .15, zb_)
    # ---- loose: the door, its sign, the doors of the cabinet, the pendulum
    with k.node('door'), k.fine(1.35), k.at(T(r + .055, .02, DOOR[0] + .004) @ R('y', -HP)):
        W, H = DOOR[1] - DOOR[0] - .008, DOOR[2] - .03; panelled(k, W, H, .040, [(.11, .20, W - .11, .74)], 'dado', 'dado', (1, -1), .1, .014, .022) if False else None
        for x in (.055, W - .055): k.box((x, H / 2, 0), (.110, H, .040), 'dado', .004, 1)
        for y, q in ((.10, .20), (.86, .16), (H - .07, .14)): k.box((W / 2, y, 0), (W - .216, q, .0392), 'dado', .004, 0)
        k.box((W / 2, .49, 0), (W - .20, .60, .016), 'dado', .002, 0); [k.loft([[V(x, y, s * z) for x, y in ((.11 + o, .20 + o), (W - .11 - o, .20 + o), (W - .11 - o, .78 - o), (.11 + o, .78 - o))][::s] for z, o in ((.0195, .0), (.0195, .006), (.013, .016), (.008, .022))], 'dado', (False, False), 30) for s in (1, -1)]
        k.box((W / 2, .11, .0212), (W - .05, .17, .0016), 'bras', .0005, 0); k.box((W / 2, .11, -.0212), (W - .05, .17, .0016), 'bras', .0005, 0)
        for s in (1, -1):
            with k.at(T(W - .055, .98, s * .020) @ (R('y', 0) if s > 0 else R('y', np.pi))): k.box((0, 0, .0015), (.044, .19, .003), 'bras', .001, 1); knob(k, .026, .058, 'bras', .024); k.to(T(0, 0, 0)); k.rod((0, -.055, .002), (0, -.055, .006), .006, 'black', 10)
        t = art(512, 128, lambda d, W_, H_: d.text((W_ / 2, H_ / 2), 'PLEASE SHUT THE DOOR', font=font(H_ * .34), fill=(224, 188, 104, 255), anchor='mm')); k.box((W / 2, .86, -.0202), (.36, .055, .002), k.on('black', P_(t, .34, .085, T(W / 2, .86, -.0205) @ R('y', np.pi), deep=.004, age=.4)), .0006, 0)
    k.pivot['door'] = V(r + .055, 0, DOOR[0] + .004)
    with k.node('sign'), k.fine(2.2):                                                                                  # OPEN on one side, CLOSED on the other
        c = V(r + .030, 1.44, zc)
        def card(word, ink, bg): return art(640, 256, lambda d, W_, H_: (d.rectangle([10, 10, W_ - 10, H_ - 10], outline=ink, width=8), d.rectangle([24, 24, W_ - 24, H_ - 24], outline=ink, width=3), d.text((W_ / 2, H_ * .50), word, font=font(H_ * .56), fill=ink, anchor='mm')), bg)
        with k.at(T(*c) @ R('y', -HP)): m = k.on('card', P_(card('CLOSED', (128, 26, 22, 255), (226, 212, 172, 255)), .300, .120, T(0, 0, .0020), deep=.003, age=.18), P_(card('OPEN', (26, 62, 48, 255), (226, 212, 172, 255)), .300, .120, T(0, 0, -.0020) @ R('y', np.pi), deep=.003, age=.18)); k.box((0, 0, 0), (.304, .124, .0042), m, .001, 0)
        with k.at(T(*c) @ R('y', -HP)): [k.tube([V(s * .10, .058, 0), V(0, .165, 0)], .0011, 'linen', 5) for s in (-1, 1)]
    k.pivot['sign'] = V(r + .030, 1.605, zc)
    with k.node('pendulum'), k.at(T(.95, 1.62, f)): k.rod((0, .02, .050), (0, -.22, .050), .0022, 'bras', 6); turned_z(k, [(.0, .056), (.022, .055), (.030, .052), (.030, .048), (.022, .045), (.0, .044)], V(0, -.235, 0), 'bras')
    k.pivot['pendulum'] = V(.95, 1.62, f + .050)
    k.bake('shop_room', 2048, None, 40, .014, eyes=SEE + [(-.35, 1.4, -1.8)], away=.30, walls=shell(), loose=('door', 'sign', 'pendulum', 'bell'), keep=('door', 'sign'))
def near():
    """What you stand right in front of: it gets a sheet of its own."""
    k = stuff(); l, r, f, b = ROOM; rs = np.random.RandomState(6)
    # ---- the counter: panels in front, a brass yard let into the top, a flap at the end
    x0, x1, za, zb, h = COUNTER; w = x1 - x0
    k.loft([[V(x, h + y, z) for x, z in ((x0, za - .02 + o), (x1 + .03 - o, za - .02 + o), (x1 + .03 - o, zb + .045 - o), (x0, zb + .045 - o))] for y, o in ((-.036, .010), (-.030, .002), (-.012, .0), (-.003, .004), (.0, .010))], 'burl', (True, True), 40, grain=0)
    k.box((x1 - .012, (h - .03) / 2, (za + zb) / 2), (.024, h - .04, zb - za), 'mahog', .003, 1); k.box(((x0 + x1) / 2, h * .5, zb - .030), (w, h - .06, .020), 'mahog', 0, 1); n = 4
    for i in range(n):
        with k.at(T(x0 + w * i / n, .10, zb - .012)): panelled(k, w / n, h - .15, .024, [(.055, .070, w / n - .055, h - .22)], 'mahog', 'burl', (1,), .1, .012, .020)
        k.to(T(0, 0, 0))
    for i in range(n + 1): x = min(max(x0 + w * i / n, x0 + .03), x1 - .03); k.box((x, (h - .05) / 2 + .02, zb + .006), (.044, h - .10, .016), 'mahog', .004, 1); k.loft([[V(x + s * .022, h - .07 + y, zb + z) for s in (-1, 1)] + [V(x + s * .022, h - .07 + y, zb) for s in (1, -1)] for y, z in ((-.10, .014), (-.06, .018), (-.02, .032), (.0, .040), (.03, .040))], 'mahog', (True, True), 40)
    k.box(((x0 + x1) / 2, .045, zb + .002), (w, .09, .026), 'mahog', .004, 0); k.box((-.12, h + .0004, zb + .012), (.914, .0016, .016), 'bras', .0004, 0); [k.box((-.12 - .457 + .0508 * i, h + .0013, zb + .012 + (0 if i % 3 else .002)), (.0010, .0005, .008 if i % 3 else .013), 'black', 0, 2) for i in range(19)]
    k.box((x0 + w / 2, .50, za + .15), (w - .06, .022, .28), 'pine', .002, 0)
    # ---- the shelves for the dolls
    with k.at(T(SHELF[1], 0, SHELF[3]) @ R('y', HP)):
        W = SHELF[3] - SHELF[2]; case(k, W, 2.20, .30, BOARDS, 'mahog', 'burl'); k.box((W / 2, .74, -.15), (.02, .001, .02), 'mahog')
        for x in (.0225, W - .0225): turned(k, (x, .10, .010), (x, 2.16, .010), [(q, .013 + .006 * (np.sin(q * 60) > .3) + .004 * np.sin(q * 26)) for q in np.linspace(0, 1, 44)], 'mahog', 8)
        lab = says([('HARROW\'S DOLLS', .62), ('sold and mended', .42)], (226, 186, 96), (40, 20, 14, 255), 640, 128); m = k.on('burl', P_(lab, .62, .115, T(W / 2, 2.10, .010), age=.4, deep=.02)); k.box((W / 2, 2.10, .004), (.66, .135, .012), m, .003, 0)
        for y in BOARDS[1:3]:                                                                             # what they cost
            for i in range(3): x = W * (i + .5) / 3; t = says([(('12/6', '9/11', '15/-', '8/6', '21/-', '10/-')[i + (3 if y > 1 else 0)], .8)], (120, 24, 20), (222, 208, 170, 255), 128, 72); k.box((x, y - .016, .0095), (.052, .030, .0016), k.on('card', P_(t, .050, .028, T(x, y - .016, .0095), deep=.004, age=.2)), .0004, 0); k.bolt((x, y - .006, .010), (0, 0, 1), .0018, 'bras')
        # boxes she keeps them in, along the bottom and on top
        x = .06
        for i, (bw, bh, bd, m) in enumerate(((.30, .16, .22, 'blue'), (.34, .19, .24, 'box'), (.26, .13, .22, 'deep'), (.38, .17, .25, 'cream'), (.28, .15, .22, 'box'))):
            with k.at(T(x + bw / 2, BOARDS[0], -.15) @ R('y', rs.uniform(-.05, .05))): m = m if m in ('box',) else m; k.box((0, bh * .42, 0), (bw, bh * .84, bd), m, .002, 0); k.box((0, bh * .84, 0), (bw + .008, bh * .32, bd + .008), m, .002, 0); t = says([(('No. 14', 'EYES, BLUE', 'WIGS', 'No. 22', 'HANDS')[i], .7)], (40, 30, 24), (220, 206, 168, 255), 256, 100); k.box((0, bh * .36, bd / 2 + .0008), (.11, .045, .0010), k.on('card', P_(t, .108, .043, T(0, bh * .36, bd / 2 + .001), deep=.004)), 0, 0); k.tube([V(bw * .3, 0, bd / 2 + .0055), V(bw * .3, bh * 1.005, bd / 2 + .0055), V(bw * .3, bh * 1.008, -bd / 2 - .005)], .0012, 'linen', 5)
            x += bw + .02
        for i, (x, bw, bh, m) in enumerate(((.22, .34, .12, 'box'), (.70, .30, .15, 'deep'), (1.20, .40, .11, 'box'), (1.56, .24, .14, 'blue'))):
            with k.at(T(x, 2.252, -.16) @ R('y', rs.uniform(-.12, .12))): k.box((0, bh * .42, 0), (bw, bh * .84, .24), m, .002, 0); k.box((0, bh * .84, 0), (bw + .008, bh * .30, .248), m, .002, 0)
        x = 0.
        # and what children play with, on the third board
        with k.at(T(.20, BOARDS[3], -.13)): drum(k, .085, .115)
        with k.at(T(.50, BOARDS[3], -.12) @ R('y', .2)): bear(k, .9)
        for i, (x, y, m) in enumerate(((.74, 0, 'red'), (.795, 0, 'yellow'), (.765, .050, 'blue'), (.85, 0, 'cream'))):
            with k.at(T(x, BOARDS[3] + y + .025, -.10) @ R('y', rs.uniform(-.3, .3))): t = art(64, 64, lambda d, W_, H_: d.text((W_ / 2, H_ / 2), 'ABCD'[i], font=font(H_ * .8), fill=(240, 226, 186, 255), anchor='mm')); k.box((0, 0, 0), (.050, .050, .050), k.on(m, P_(t, .040, .040, T(0, 0, .025), deep=.006, age=.4)), .003, 0)
        with k.at(T(1.12, BOARDS[3], -.12) @ R('y', -.35)): engine(k)
        with k.at(T(1.50, BOARDS[3], -.13) @ R('y', .15)): top_(k)
    # ---- on the counter: the till, her work, a pot of glue
    with k.at(T(-.98, COUNTER[4], -1.20) @ R('y', .10)), k.fine(1.7): till(k)
    with k.at(T(-.52, COUNTER[4], -1.24)):
        k.box((0, .003, 0), (.34, .006, .24), 'felt', .001, 0); k.lathe([(.0, .006), (.020, .008), (.024, .058), (.026, .064), (.030, .062)], 'iron', 16); k.lathe([(.030, .062), (.034, .050), (.034, .004), (.030, .0), (.0, .0)], 'iron', 16); k.rod((.005, .02, .002), (.045, .150, -.02), .0032, 'pine', 7)
        with k.at(T(.10, .008, .03) @ R('y', .5)): [k.rod((0, .004, s * .006), (.12, .004, s * .012), .0022, 'iron', 6) for s in (-1, 1)]; [k.tube([V(-.022 + .014 * np.cos(q), .004, s * .017 + .011 * np.sin(q)) for q in np.arange(10) / 10 * tau], .0024, 'iron', 6, closed=True) for s in (-1, 1)]
        for i, (x, z) in enumerate(((-.09, .05), (-.06, .07), (-.105, .085))): k.add(*[q + (V(x, .018, z) if j == 0 else 0) for j, q in enumerate(ball(.0115, 12, 8))], k.mat(eyeball((.10, .20, .36) if i else (.22, .12, .05))), 80, grain=1)
    # ---- the cabinet behind you. Its doors are loose
    x0, x1, za, zb, h = CAB; w = x1 - x0; xm = (x0 + x1) / 2; d = zb - za; n0 = len(k.parts)
    for x in (x0 + .012, x1 - .012): k.box((x, h / 2, (za + zb) / 2), (.024, h, d), 'deep', .003, 1)
    k.box((xm, h - .012, (za + zb) / 2), (w, .024, d), 'deep', .003, 0); k.box((xm, .11, (za + zb) / 2), (w - .04, .022, d - .01), 'deep', .003, 0); k.box((xm, .05, za + .02), (w - .02, .10, .022), 'deep', .003, 0); k.box((xm, h / 2, zb - .010), (w - .04, h - .04, .010), 'pine', 0, 1); k.loft([[V(xm + sx * (w / 2 + o), h + y, z) for sx, z in ((-1, zb), (1, zb), (1, za - o), (-1, za - o))][::-1] for y, o in ((-.02, .0), (.0, .004), (.014, .022), (.034, .036), (.050, .038), (.056, .030))], 'deep', (True, True), 30, grain=0)
    k.rod((x0 + .02, 1.70, zb - .20), (x1 - .02, 1.70, zb - .20), .011, 'dull', 10)
    for i, (x, m) in enumerate(((x0 + .20, 'coat'), (x0 + .45, 'wool'), (x0 + .68, 'coat'))):                  # small clothes on small hangers
        P = []
        for a in range(15): t = a / 14; y = 1.64 - (0 if t < .08 else (t - .08)) * .62; ww = .05 + .11 * min(t * 5, 1) + .04 * t; P.append([V(x + ww * np.sin(q) * 1.0, y - .05 * abs(np.sin(q)) * (t < .5), zb - .20 + (.030 + .030 * t) * np.cos(q) * (1 + .18 * np.sin(q * 5 + i) * t)) for q in np.arange(24) / 24 * tau])
        k.loft(P, m, (True, True), 60); k.tube(curve([V(x, 1.655, zb - .20), V(x, 1.700, zb - .20), V(x + .012, 1.722, zb - .20), V(x, 1.734, zb - .20)], 4), .0020, 'iron', 6)
    for q in k.parts[n0:]: q['stay'] = True                                                                # you do look into it, when the doors give way
    x0, x1, za, zb, h = CAB; w = x1 - x0
    for s, name in ((-1, 'cab_l'), (1, 'cab_r')):
        dw = w / 2 - .003
        with k.node(name), k.fine(1.25), k.at(T(x0 + .001 if s < 0 else x1 - .001, .125, za - .012)):
            with k.at(T(0, 0, 0) if s < 0 else T(-dw, 0, 0)): panelled(k, dw, h - .155, .022, [(.065, .075, dw - .065, .62), (.065, .70, dw - .065, h - .24)], 'deep', 'deep', (-1, 1), .1, .010, .018)
            k.to(T(0, 0, 0)); x = dw - .032 if s < 0 else -dw + .032
            with k.at(T(x, .92, -.012) @ R('y', np.pi)): k.rod((0, 0, 0), (0, 0, .016), .006, 'dull', 10); k.add(*[q + (V(0, 0, .026) if j == 0 else 0) for j, q in enumerate(ball(.0150, 14, 9))], 'dull', 80); k.box((0, 0, .001), (.026, .060, .002), 'dull', .0008, 1)
        k.pivot[name] = V(x0 if s < 0 else x1, 0, za - .001)
    k.bake('shop_near', 2048, None, 40, .012, eyes=SEE + [(-.35, 1.4, -1.8)], away=.30, walls=shell(), loose=('cab_l', 'cab_r'), keep=('cab_l', 'cab_r'))
def turned_z(k, prof, at, mat, n=24):
    with k.at(T(*at) @ R('x', HP)): k.lathe(prof, mat, n, 45)
def drum(k, r, h):
    P = [[V(r * np.cos(a), y, r * np.sin(a)) for a in np.arange(28) / 28 * tau][::-1] for y in (h * .12, h * .88)]; k.loft(P, 'red', (False, False), 60)
    for y in (0, h * .88): k.lathe([(r * 1.0, y + h * .12), (r * 1.05, y + h * .12), (r * 1.06, y + h * .06), (r * 1.05, y), (r * 1.0, y)], 'yellow', 28)
    k.lathe([(.0, h * .985), (r * 1.0, h * .985)], 'linen', 28); n = 10
    for i in range(n): a, c, b_ = (V(np.cos(q) * r * 1.03, 0, np.sin(q) * r * 1.03) for q in np.array([i, i + .5, i + 1]) / n * tau); k.tube([a + V(0, h * .90, 0), c + V(0, h * .10, 0), b_ + V(0, h * .90, 0)], .0014, 'linen', 5)
    [k.rod((-.05 + .02 * s, h * 1.03, -.03), (.055, h * 1.03, .03 + .02 * s), .0030, 'pine', 7) for s in (0, 1)]
def blob(k, c, r, mat, n=16, m=10, rot_=None): v, t = ball(1., n, m); v = v * V(*np.broadcast_to(r, 3)); v = v if rot_ is None else v @ rot_[:3, :3].T; return k.add(v + V(*c), t, mat, 80)
def bear(k, s=1.):
    """Loved bald in places, one eye."""
    f = lambda *q: tuple(np.array(q) * s); blob(k, f(0, .085, 0), f(.058, .070, .050), 'brown'); blob(k, f(0, .185, .006), f(.052, .046, .046), 'brown'); blob(k, f(0, .172, .046), f(.022, .018, .020), 'brown', 12, 8); blob(k, f(0, .180, .066), f(.007, .005, .004), 'black', 8, 6)
    for q in (-1, 1): blob(k, f(q * .042, .226, 0), f(.018, .018, .008), 'brown', 12, 8); blob(k, f(q * .066, .100, .022), f(.018, .044, .018), 'brown', 10, 8, R('z', q * .5)); blob(k, f(q * .042, .026, .058), f(.022, .022, .048), 'brown', 10, 8)
    blob(k, f(.019, .196, .044), f(.0050, .0050, .0036), 'black', 8, 6)
def engine(k):
    k.box((0, .034, 0), (.20, .016, .070), 'red', .003, 0); k.rod((-.02, .066, 0), (.095, .066, 0), .026, 'dado', 18, .003); k.box((-.062, .076, 0), (.066, .070, .066), 'red', .003, 1); k.box((-.062, .114, 0), (.080, .008, .078), 'black', .002, 0); k.lathe([(.013, .122), (.010, .122), (.008, .090)], 'black', 12) if False else k.rod((.070, .088, 0), (.070, .122, 0), .0085, 'black', 12, .001, .011)
    for x in (-.066, -.012, .042):
        for s in (-1, 1): turned_z(k, [(.0, .005), (.006, .005), (.007, .003), (.020, .003), (.022, .005), (.022, -.001), (.0, -.001)], V(x, .022, s * .040), 'black', 16) if s > 0 else turned_z(k, [(.0, .001), (.022, .001), (.022, -.005), (.0, -.005)], V(x, .022, s * .040), 'black', 16)
def top_(k): k.lathe([(.0, .170), (.007, .168), (.009, .160), (.005, .152), (.0045, .110), (.010, .100), (.040, .088), (.058, .068), (.060, .060)], 'yellow', 26); k.lathe([(.060, .060), (.058, .052), (.036, .030), (.012, .014), (.004, .0), (.0, .0)], 'blue', 26)
def clock(k):
    a = lambda r, n=28: [(r * np.cos(q), r * np.sin(q)) for q in np.arange(n) / n * tau]; k.box((0, -.17, .032), (.19, .24, .060), 'mahog', .006, 1); k.box((0, -.17, .0625), (.12, .16, .004), 'gap', 0, 1); k.prism(a(.150), .062, 'mahog', .010) if False else turned_z(k, [(.130, .064), (.148, .060), (.158, .040), (.158, .0), (.0, .0)], V(0, .02, 0), 'mahog', 32); turned_z(k, [(.126, .070), (.134, .072), (.138, .064)], V(0, .02, 0), 'bras', 32)
    def face(d, W, H):
        c = W / 2; d.ellipse([0, 0, W, H], fill=(226, 214, 180, 255)); [d.line([(c + c * .92 * np.sin(q / 60 * tau), c - c * .92 * np.cos(q / 60 * tau)), (c + c * (.80 if q % 5 == 0 else .86) * np.sin(q / 60 * tau), c - c * (.80 if q % 5 == 0 else .86) * np.cos(q / 60 * tau))], fill=(30, 26, 24, 255), width=int(W * (.014 if q % 5 == 0 else .006))) for q in range(60)]; [d.text((c + c * .64 * np.sin(i / 12 * tau), c - c * .64 * np.cos(i / 12 * tau)), t, font=font(W * .11), fill=(30, 26, 24, 255), anchor='mm') for i, t in enumerate(('XII', 'I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X', 'XI'))]
        for ang, L, w in ((5.83 / 12 * tau, .44, .034), (50 / 60 * tau, .70, .022)): d.line([(c, c), (c + c * L * np.sin(ang), c - c * L * np.cos(ang))], fill=(20, 18, 18, 255), width=int(W * w)); d.ellipse([c - W * .03, c - W * .03, c + W * .03, c + W * .03], fill=(20, 18, 18, 255))
    m = k.on('card', P_(art(384, 384, face), .256, .256, T(0, .02, .066), deep=.004, age=.12)); turned_z(k, [(.0, .066), (.128, .066)], V(0, .02, 0), m, 32)
def till(k):
    """A brass one, with keys like a typewriter's."""
    k.box((0, .055, 0), (.40, .11, .34), 'mahog', .006, 0); k.box((0, .055, .172), (.34, .070, .006), 'burl', .003, 0); k.add(*[q + (V(0, .055, .186) if j == 0 else 0) for j, q in enumerate(ball(.011, 12, 8))], 'bras', 80)
    prof = [(-.165, .110), (.150, .110), (.160, .125), (.150, .160), (.095, .215), (.040, .265), (.020, .330), (-.020, .400), (-.060, .420), (-.150, .420), (-.165, .405)]; P = [[V(x, y, z) for z, y in prof] for x in np.linspace(-.185, .185, 5)]; k.loft(P, 'bras', (True, True), 28)
    for i in range(6):
        for j in range(3): x = -.13 + .052 * i; y, z = .150 + .052 * j, .154 - .049 * j; k.rod((x, y, z), (x, y + .016, z + .022), .0030, 'dull', 6); k.rod((x, y + .014, z + .020), (x, y + .020, z + .028), .0125, 'china' if (i + j) % 4 else 'red', 12, .001)
    k.box((0, .375, -.004), (.30, .055, .010), 'gap', .002, 0) if False else None; m = k.on('black', P_(art(512, 96, lambda d, W, H: d.text((W / 2, H / 2), 'NO SALE', font=font(H * .8), fill=(230, 220, 190, 255), anchor='mm')), .26, .050, T(0, .366, .004) @ R('x', -.52), deep=.02, age=.2)); k.box((0, .362, .004), (.29, .056, .012), m, .003, 0, R('x', -.52)); k.tube(curve([V(.186, .19, -.02), V(.225, .19, -.02), V(.235, .22, .03), V(.235, .27, .07)], 4), .0060, 'dull', 8); blob(k, (.235, .280, .078), .016, 'black', 12, 8)
    for s in (-1, 1): k.tube(curve([V(s * .13, .18, .148), V(s * .17, .22, .100), V(s * .13, .28, .036)], 4), .0035, 'bras', 6)

# ---------------------------------------------------------------- what you pick up, and what stands in the window
def things():
    k = Shop(bras=brass((.50, .35, .14), shine=.6), dull=brass((.36, .26, .12), shine=.3, green=.4), nickel=chrome(.3), black=flat((.016, .015, .015), .22, 0, .5), bake=flat((.020, .017, .016), .18, 0, .5), card=flat((.60, .53, .40), .85), oak=OAK, mahog=mahog(), pine=PINE, red=RED, blue=BLUE, yellow=YELLOW, white=WHITE, cream=CREAM, dado=GREEN, linen=plush((.55, .50, .40)), felt=plush((.10, .06, .05)), hair=flat((.12, .075, .045), .95), leather=flat((.155, .072, .038), .50), brown=plush((.215, .130, .068)), gap=flat((.010, .008, .007), .95, 0, 0), enamel=enamel((.060, .135, .100), .3), inside=enamel((.62, .60, .52), .25), silver=brass((.46, .45, .42), (.10, .09, .08), .55, .0), box=carton((.42, .33, .22), .3))
    with k.node('phone'), k.fine(1.4):                                                                                 # it stands on its foot at the origin and is spoken to from +z
        k.lathe([(.0165, .230), (.0140, .226), (.0125, .215), (.0125, .060), (.0165, .052), (.0240, .046), (.0300, .036), (.0480, .030), (.0640, .022), (.0690, .012), (.0690, .002), (.0660, .0), (.0, .0)], 'bake', 32); [k.lathe([(.0128, y + .004), (.0150, y + .002), (.0150, y - .002), (.0128, y - .004)], 'nickel', 20) for y in (.066, .205)]
        with k.at(T(0, .031, .040) @ R('x', .62)): dialplate(k, 'bake', 'gap', 'nickel') if False else k.lathe([(.0, .012), (.012, .012), (.014, .010), (.027, .009), (.029, .007), (.031, .0)], 'nickel', 28); [k.lathe([(.0, .0102), (.0034, .0100), (.0040, .0085)], 'gap', 9) if False else k.rod((.0205 * np.cos(a), .0085, .0205 * np.sin(a)), (.0205 * np.cos(a), .0098, .0205 * np.sin(a)), .0038, 'gap', 10, .0002) for a in np.linspace(.3, 5.4, 10)]
        with k.at(T(0, .238, .0) @ R('x', HP - .22)): k.rod((0, -.012, 0), (0, .020, 0), .0135, 'bake', 16); k.lathe([(.0150, .024), (.0170, .034), (.0290, .056), (.0330, .063), (.0360, .062)], 'bake', 28); k.lathe([(.0150, .020), (.0200, .026), (.0230, .034), (.0350, .054), (.0375, .060), (.0360, .062)][::-1], 'bake', 28); k.lathe([(.0, .036), (.0190, .037)], 'gap', 20)
        k.tube(curve([V(-.012, .196, 0), V(-.027, .1945, 0), V(-.040, .196, 0)], 4), .0036, 'nickel', 8)
        for s in (-1, 1): k.tube(curve([V(-.038, .196, 0), V(-.043, .1965, s * .009), V(-.052, .1985, s * .0160), V(-.066, .2005, s * .0172), V(-.080, .2040, s * .0170)], 4), .0026, 'nickel', 7); blob(k, (-.0815, .2044, s * .0170), .0043, 'nickel', 10, 7)
    with k.node('ear'), k.fine(1.4):                                                                                    # hangs at the origin with its cup towards +x... the cord comes out of the bottom
        with k.at(R('z', HP)): k.lathe([(.0, .0335), (.0120, .0335), (.0240, .0320), (.0275, .0275), (.0270, .0210), (.0205, .0130), (.0165, .0040), (.0150, -.0300), (.0135, -.0610), (.0168, -.0655), (.0168, -.0735), (.0120, -.0790), (.0, -.0800)], 'bake', 28); k.rod((0, .0330, 0), (0, .0345, 0), .0060, 'gap', 14, .0003); k.lathe([(.0168, .0045), (.0185, .0025), (.0168, .0005)], 'nickel', 22)
    with k.node('key'):                                                                                    # goes into her back along -z
        k.rod((0, 0, -.030), (0, 0, .012), .0040, 'bras', 10); P = []
        for a in np.linspace(0, tau, 40, endpoint=False): P.append(V(.0215 * np.cos(a) * (1.0 if abs(np.cos(a)) > .2 else 1), .0105 * np.sin(a) * (.55 + .75 * abs(np.cos(a))), .018))
        k.tube(P, .0032, 'bras', 8, closed=True, up=(0, 0, 1)); k.box((0, 0, .016), (.010, .014, .010), 'bras', .002, 2); [k.tube([V(s * .0165 + .0055 * np.cos(q), .0055 * np.sin(q), .018) for q in np.arange(12) / 12 * tau], .0016, 'bras', 6, closed=True, up=(0, 0, 1)) for s in (-1, 1)]
    with k.node('mirror'), k.fine(1.6):                                                                                 # held by its handle: the glass is round, at the origin, and looks along +z
        a = np.arange(44) / 44 * tau; k.loft([[V(rx * np.cos(q) * .90, rx * np.sin(q), z) for q in a] for rx, z in ((.060, -.010), (.076, -.009), (.084, -.004), (.086, .002), (.083, .007), (.078, .008), (.0755, .006), (.0750, .003))], 'silver', (True, False), 60); k.grid([[V(.075 * r_ * np.cos(q) * .90, .075 * r_ * np.sin(q), .003) for q in a] for r_ in (1e-4, 1.)], 'gap', 60, True)
        for q in np.arange(16) / 16 * tau: blob(k, (.0815 * np.cos(q) * .9, .0815 * np.sin(q), .0065), .0035, 'silver', 8, 5)
        turned(k, (0, -.080, 0), (0, -.215, 0), ((0, .011), (.06, .013), (.12, .008), (.20, .010), (.50, .0115), (.80, .010), (.86, .013), (.94, .011), (1, .005)), 'silver', 14)
    with k.node('lamp'), k.fine(.7):                                                                                   # hangs from the origin
        L = TALL - LAMP[1]; k.tube([V(0, 0, 0), V(.002, -L * .5, 0), V(0, -L + .13, 0)], .0036, 'black', 6); k.lathe([(.0, 0), (.045, 0), (.045, -.012), (.030, -.026), (.0, -.028)][::-1], 'dull', 20, 40) if False else k.lathe([(.0, .0), (.046, -.001), (.046, -.012), (.028, -.026), (.0, -.027)], 'dull', 20)
        with k.at(T(0, -L, 0)): k.lathe([(.0, .150), (.014, .148), (.022, .138), (.024, .108), (.034, .100), (.062, .086), (.110, .056), (.152, .018), (.166, -.006), (.168, -.012)], 'enamel', 36); k.lathe([(.168, -.012), (.164, -.010), (.148, .016), (.106, .052), (.060, .080), (.030, .092), (.0, .093)], 'inside', 36); k.rod((0, .095, 0), (0, .052, 0), .015, 'dull', 14)
    with k.node('bulb'): k.lathe([(.0, .062), (.012, .062), (.013, .050), (.016, .040), (.026, .020), (.030, .0), (.026, -.018), (.015, -.028), (.0, -.031)], 'inside', 20)
    with k.node('pull'): k.tube([V(0, 0, 0), V(.0, -.05, 0)], .0011, 'linen', 5); k.lathe([(.0, -.048), (.005, -.050), (.009, -.060), (.010, -.070), (.007, -.080), (.0, -.083)], 'pine', 12); k.box((0, .004, 0), (.10, .012, .008), 'pine', .003, 0) if False else None
    with k.node('horse'): horse(k)
    with k.node('drum'): drum(k, .110, .150)
    with k.node('jar'): k.lathe([(.0, .164), (.032, .164), (.034, .158), (.034, .146), (.0, .146)], 'dull', 20)       # only its lid and what is in it: the glass is made in the game
    with k.node('eyes'), k.fine(1.8):
        rs = np.random.RandomState(8); pts = [];
        for y in (.013, .034, .055, .076):
            for q in range(7 if y < .07 else 4): a = q * tau / (6 if q < 6 else 1) + y * 60; rr = .026 if q < 6 else 0; pts.append(V(rr * np.cos(a), y + rs.uniform(-.002, .002), rr * np.sin(a)))
        mats = [k.mat(eyeball(c)) for c in ((.10, .20, .36), (.22, .12, .05), (.12, .24, .14), (.26, .27, .28))]
        for i, c in enumerate(pts): d = V(c[0], 0, c[2]) if i % 3 else rs.normal(size=3); d = d + rs.normal(size=3) * .3 + V(1e-3, 0, 0); m = look((0, 0, 0), d); v, t = ball(.0118, 10, 7); p = k.add(v @ m[:3, :3].T + c, t, mats[i % 4], 80); p['q'] = v
    k.pivot.update({'lamp': V(0, 0, 0)})
    names = ('phone', 'ear', 'key', 'mirror', 'lamp', 'bulb', 'pull', 'horse', 'drum', 'jar', 'eyes')
    for p in k.parts: o = V(names.index(p['node']) * 1.5, 0, 0); p['xf'] = [T(*o) @ x for x in p['xf']]                 # far apart while they are painted, or each would hide and shade the others
    k.pivot.update({n: V(i * 1.5, 0, 0) for i, n in enumerate(names)}); k.bake('shop_things', 2048, None, 40, .008, loose=names, keep=('mirror', 'lamp'), eyes=[(0, .5, 2)])
def horse(k):
    """A dapple-grey one on rockers, .42 m long, its head towards +x."""
    with k.at(S(.92)):
        ell = lambda c, r, m='white', a=0.: blob(k, c, r, m, 20, 12, R('z', a)); ell((0, .235, 0), (.105, .054, .050)); path = curve([V(.070, .245, 0), V(.105, .300, 0), V(.128, .350, 0), V(.140, .372, 0)], 4); k.tube(path, np.linspace(.044, .026, len(path)), 'white', 14, flat=.8); ell((.165, .368, 0), (.046, .024, .020), a=-.45); ell((.198, .350, 0), (.017, .016, .016), a=-.4); [k.prism([(.132, .385), (.146, .385), (.136, .410)], .004, 'white', .001) if False else blob(k, (.136, .396, s * .012), (.006, .015, .004), 'white', 8, 6) for s in (-1, 1)]; [blob(k, (.166, .378, s * .0190), .0042, 'black', 8, 6) for s in (-1, 1)]
        for i, t in enumerate(np.linspace(0, 1, 9)): p = path[int(t * (len(path) - 1))]; blob(k, p + V(-.030 + .006 * t, .010, .004 * np.sin(i * 2)), (.013, .024, .009), 'hair', 8, 6, R('z', .7))
        k.tube(curve([V(-.100, .262, 0), V(-.140, .262, .004), V(-.160, .215, .006), V(-.150, .160, .002)], 4), np.linspace(.010, .016, 13), 'hair', 8)
        for s in (-1, 1):
            for x, dx in ((.066, .055), (-.070, -.052)): k.tube(curve([V(x, .215, s * .026), V(x + dx * .55, .150, s * .036), V(x + dx * .75, .100, s * .040), V(x + dx * 1.15, .046, s * .046)], 4), np.linspace(.022, .0085, 13), 'white', 10); blob(k, (x + dx * 1.18, .042, s * .046), (.012, .009, .010), 'black', 10, 6)
            a = np.linspace(-1, 1, 17); k.loft([[V(q * .215, .052 * abs(q) ** 2.2 * 1.6 + .012 + dy, s * .050 + dz) for dy, dz in ((0, -.008), (0, .008), (.020, .008), (.020, -.008))] for q in a], 'red', (True, True), 40, grain=2)
        for x in (-.10, .10): k.box((x, .030, 0), (.030, .010, .116), 'red', .002, 2)
        k.lathe([(.0, .0)], 'red') if False else None; ell((-.005, .283, 0), (.048, .012, .044), 'red'); k.tube(curve([V(.182, .345, .020), V(.120, .330, .036), V(.040, .292, .030)], 5), .0022, 'leather', 5); k.tube(curve([V(.182, .345, -.020), V(.120, .330, -.036), V(.040, .292, -.030)], 5), .0022, 'leather', 5)

# ---------------------------------------------------------------- the shade in the corners, as in the bedroom
SPAN = 10.
def faces(): w, d, a, g = ROOM[1] - ROOM[0], ROOM[3] - ROOM[2], .05, .10; b = a + w + g; return dict(front=(a, a, w, TALL), back=(a, a + TALL + g, w, TALL), floor=(a, a + 2 * TALL + 2 * g, w, d), ceiling=(b, a, w, d), left=(b, a + d + g, d, TALL), right=(b, a + d + TALL + 2 * g, d, TALL))
def shade():
    from PIL import Image; from embreex import rtcore_scene; from embreex.mesh_construction import TriangleMesh; from scipy.ndimage import gaussian_filter; f32 = lambda a: np.ascontiguousarray(a, np.float32)
    sc = rtcore_scene.EmbreeScene(); TriangleMesh(sc, np.concatenate([load_tris('shop_room', skip=('sign', 'bell')), load_tris('shop_near'), shell()]).astype(np.float32)); n = 1024; g = np.random.RandomState(4); x0, x1, z0, z1 = ROOM; im = np.ones((n, n)); got = np.zeros((n, n), bool); u = (np.arange(n) + .5) / n * SPAN; U, W_ = np.meshgrid(u, u)
    for side, (a, b, w, h) in faces().items():
        m = (U > a - .04) & (U < a + w + .04) & (W_ > b - .04) & (W_ < b + h + .04); p, q = clamp(U[m] - a, .002, w - .002), clamp(W_[m] - b, .002, h - .002); o = 0 * p
        P, N = dict(front=(np.c_[x0 + p, q, o + z0], (0, 0, 1)), back=(np.c_[x0 + p, q, o + z1], (0, 0, -1)), floor=(np.c_[x0 + p, o, z0 + q], (0, 1, 0)), ceiling=(np.c_[x0 + p, o + TALL, z0 + q], (0, -1, 0)), left=(np.c_[o + x0, q, z0 + p], (1, 0, 0)), right=(np.c_[o + x1, q, z0 + p], (-1, 0, 0)))[side]; N = V(*N); O = P + N * .003; ao = 0 * o
        for i in range(80): d = g.normal(size=P.shape); d /= np.linalg.norm(d, axis=1)[:, None]; d = d + N; d /= np.maximum(np.linalg.norm(d, axis=1), 1e-6)[:, None]; t = np.minimum(np.asarray(sc.run(f32(O), f32(d), dists=np.full(len(P), 1.0, np.float32), query='DISTANCE')), 1.0); ao += t ** .6 / 80
        im[m] = clamp(ao / .97, 0, 1) ** 1.5; got |= m
    k_ = gaussian_filter(got.astype(float), 1.2); im = np.where(got, gaussian_filter(np.where(got, im, 0), 1.2) / np.maximum(k_, 1e-6), 1); Image.fromarray(np.round(im * 255).astype(np.uint8)).save(os.path.join(OUT, 'shop_shade.png'), optimize=True); print('shade', im.min(), im.mean())

if __name__ == '__main__':
    for k_ in sys.argv[1:] or ['room', 'near', 'things', 'shade']: globals()[k_]()
