#!/usr/bin/env python3
"""What shows under the hem at the eye clinic: python3 tools/build_clinic_feet.py [his hers]
his: the brown street shoes of a man who came in from outside this morning, one lace undone, and wool trousers. hers: white lace-ups and white stockings.
All of it is a right foot, on the floor (y = 0), toes along +z, the ankle over the origin; the other foot is its mirror. The legs stand on the ankle and go up along y. core/legs.gd puts them under somebody."""
import sys
import numpy as np
import sculpt
from sculpt import *
from hard import write
step = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(clamp((x - a) / (b - a), 0, 1))
mix = lambda a, b, w: np.asarray(a) * (1 - w[..., None]) + np.asarray(b) * w[..., None]
bump = lambda x, w: np.exp(-(x / w) ** 2)
FAR = 1.0                                                              # the leg stands this far to the side while it is painted

def print_(p):
    """The outline of the sole, from above."""
    q = np.stack([p[..., 0], 0 * p[..., 0], p[..., 2]], -1); d = capsule(q, (.0, 0, -.044), (-.006, 0, .030), .0335, .0325); d = smin(d, capsule(q, (-.006, 0, .030), (-.003, 0, .108), .0325, .0480), .020); return smin(d, capsule(q, (-.003, 0, .108), (.010, 0, .178), .0480, .0370), .014)
class Shoe:
    def __init__(s, heel, sole, cap, laces, size): s.heel, s.sole, s.cap, s.size = heel, sole, cap, size; s.eyes = []; s.strings = []; s.tie(laces)
    def base(s, z): return s.sole + (s.heel - s.sole) * step(.055, .005, z) + .011 * clamp((z - .125) / .09, 0, 1) ** 2                             # what the upper stands on
    def upper(s, p):
        z = p[..., 2]; y = p[..., 1] - s.base(z); q = np.stack([p[..., 0], y, z], -1)
        d = ellipsoid(q, (.0070, .008, .163), (.0425, .0400, .0580)); d = smin(d, ellipsoid(q, (-.0020, .010, .100), (.0490, .0520, .0760)), .018); d = smin(d, capsule(q, (-.0010, .022, .084), (0, .058, .016), .0385, .0385), .020)
        d = smin(d, ellipsoid(q, (0, .030, -.036), (.0335, .0560, .0420)), .020); d = smin(d, capsule(q, (0, .045, -.010), (0, .080, -.006), .0350, .0375), .018); d = smax(d, y - .078 - .10 * clamp(z + .01, -.05, .05), .003); return smax(d, -capsule(q, (0, .072, -.006), (0, .14, -.006), .0315, .0330), .003)
    def plain(s, p):
        z = p[..., 2]; y = p[..., 1] - s.base(z); return smax(s.upper(p), -y - .001, .002)
    def top(s, x, z):
        """How high the leather is there."""
        lo, hi = .02, .16
        for _ in range(40): m = (lo + hi) / 2; lo, hi = (m, hi) if s.plain(V(x, m, z)[None])[0] < 0 else (lo, m)
        return lo
    def tie(s, how):
        zs = (.0830, .0690, .0550, .0410); s.eyes = [(k * .0135, s.top(k * .0135, z), z) for z in zs for k in (-1, 1)]; c = lambda a, b, lift=.0022: s.strings.append((V(a[0], a[1] + lift, a[2]), V(b[0], b[1] + lift, b[2])))
        for i in range(0, 8, 2): m = (0, max(s.top(0, s.eyes[i][2]), (s.eyes[i][1] + s.eyes[i + 1][1]) / 2 + .0006), s.eyes[i][2]); c(s.eyes[i], m); c(m, s.eyes[i + 1])
        def line(P): P = [np.array(q, float) for q in P]; s.strings += list(zip(P[:-1], P[1:]))
        a, b = V(*s.eyes[6]) + V(0, .0022, 0), V(*s.eyes[7]) + V(0, .0022, 0)
        if how == 'undone':                                             # he cannot see it either
            line([a, (-.026, s.top(-.026, .046) + .0020, .046), (-.0400, s.top(-.040, .054) + .0020, .054), (-.0520, .040, .062), (-.0580, .016, .070), (-.0640, .0022, .080), (-.0720, .0018, .096), (-.0700, .0018, .114), (-.0790, .0018, .128)]); line([b, (.024, s.top(.024, .050) + .0020, .050), (.0350, s.top(.035, .064) + .0020, .064), (.0480, .030, .078), (.0560, .010, .086), (.0610, .0020, .094), (.0700, .0018, .090), (.0820, .0018, .098)])
        else:
            z = .0385; y = s.top(0, z) + .0040
            for k in (-1, 1): line([(0, y, z), (k * .012, y + .004, z + .004), (k * .023, s.top(k * .023, z + .007) + .0045, z + .007), (k * .020, s.top(k * .020, z + .014) + .0026, z + .014), (k * .008, y + .0005, z + .006), (0, y, z)]); line([(0, y, z), (k * .010, s.top(k * .010, z + .012) + .0024, z + .012), (k * .017, s.top(k * .017, z + .026) + .0020, z + .026)])
    def parts(s, p):
        x, z = p[..., 0], p[..., 2]; b = s.base(z); y = p[..., 1] - b; o = print_(p); d = s.plain(p)
        front = .094 - .85 * clamp(np.abs(x) - .010, 0, .06) - z; over = step(-.0010, .0010, front) * (y > 0); d = d - .0016 * over; d = d + .0020 * step(.0075, .0060, np.abs(x)) * step(-.002, .004, front) * step(.02, .03, y)      # the sides are laced together over the tongue
        d = d - .0012 * step(-.0008, .0008, z - s.cap) if s.cap else d; d = d - .0014 * step(-.0008, .0008, -.030 - z - .25 * (y - .02))                                          # the cap, and the counter at the heel
        d = d + (.0016 * bump(z - .112 - .006 * np.sin(x * 60), .0035) + .0012 * bump(z - .122 + .004 * np.sin(x * 90 + 1), .0030)) * step(.020, .035, y)                                     # it bends there
        sole = smax(o - .0040, np.abs(y + .0050) - .0048, .0025); block = smax(smax(o - .0008, z - .012 - .10 * np.abs(x), .002), np.abs(p[..., 1] - (b - .009) / 2) - (b - .009) / 2 + .0006, .0018); st = np.min([capsule(p, a, e, .0017) for a, e in s.strings], 0); return d, np.minimum(sole, block), st
    def sdf(s, p): p = p / s.size; return np.min(np.stack(s.parts(p)), 0) * min(s.size)

def trousers(p):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]; a = np.arctan2(x, z); k = clamp((y + .03) / .45, 0, 1); ax, az = .0545 + .016 * k, .0690 + .012 * k; r = np.hypot(x / ax, (z - .004) / az) + 1e-6; d = (r - 1) * np.minimum(ax, az)
    d = d - .0040 * bump(x, .0050) * (np.abs(z) > .03) * step(-.02, .10, y)                                   # the crease, long since pressed
    w = noise(p * V(9, 5, 9) + 3); d = d - (.0046 * bump(y - .012, .034) + .0016 * bump(y - .31, .050)) * np.sin(y * 128 + 2.6 * np.cos(a - .5) + 9 * w) - .0090 * (fbm(p * V(16, 5, 16), 3) - .5) - .0032 * bump(np.sin(a * 2.0 + y * 9 + 5 * w), .35) * step(.03, .12, y)
    d = d - .0028 * step(.0030, .0005, y + .030 - .034); hem = -.030 - .012 * np.cos(a + np.pi) ; return smax(smax(d, hem - y, .0020), y - .465, .002)
def stocking(p):
    q = p; d = capsule(q, (0, -.045, .002), (0, .085, -.004), .0345, .0350); d = smin(d, capsule(q, (0, .085, -.004), (0, .270, -.014), .0350, .0490), .05); d = smin(d, capsule(q, (0, .270, -.014), (0, .47, -.002), .0490, .0490), .05); d = smin(d, capsule(q, (0, -.03, -.030), (0, .11, -.034), .0085, .0100), .016); d = smin(d, capsule(q, (0, .06, .027), (0, .34, .040), .0060, .0100), .030)
    for k in (-1, 1): d = smin(d, ellipsoid(q, (k * .0310, .004, -.002), (.0110, .0140, .0130)), .012)
    a = np.arctan2(p[..., 0], p[..., 2]); return smax(d - .0009 * bump(p[..., 1] - .012, .022) * np.sin(p[..., 1] * 640 + 3 * np.cos(a * 2) + 5 * noise(p * 30)), p[..., 1] - .465, .002)

def pair(name, shoe, leg, size, paint, fine):
    legs = lambda p: leg(p - V(FAR, 0, 0)); k = shoe.size; sh = []
    for i, f, lo, hi, st, n in ((0, shoe.sdf, V(-.090, -.004, -.092) * k, V(.090, .145, .232) * k, .0017, 2200), (1, legs, V(FAR - .092, -.052, -.092), V(FAR + .092, .470, .092), .0030, 900)):
        v, t = mesh_region(f, lo, hi, st, n); t, nn = orient(f, v, t); sh.append((i, f, v, t, nn))
    got = {}; was = sculpt.write_glb; sculpt.write_glb = lambda *a, **q: got.update(a=a)
    try: bake(name, sh, size, paint, fine, ao_scale=.7, detail=.9)
    finally: sculpt.write_glb = was
    _, v, t, n, tg, uv = got['a'][:6]; out = []
    for node, side in (('shoe', v[t[:, 0], 0] < FAR / 2), ('leg', v[t[:, 0], 0] >= FAR / 2)):
        used = np.unique(t[side]); m = np.full(len(v), -1); m[used] = np.arange(len(used)); out.append((node, v[used] - V(FAR if node == 'leg' else 0, 0, 0), m[t[side]], n[used], tg[used], uv[used]))
    write(name, out); print(name, [(o[0], len(o[2])) for o in out])

def leathered(shoe, leather, sole, lace, ring, mud, drops):
    """Colour and roughness of a shoe: what is leather, what is sole, what is lace; scuffed at the toe, dirty along the welt, and drops of what fell on it."""
    def c(p, ao, cav):
        P = p / shoe.size; up, so, st = shoe.parts(P); y = P[:, 1] - shoe.base(P[:, 2]); a = fbm(P * 30, 4); b = fbm(P * 160 + 3, 3); C = np.asarray(leather) * (.70 + .50 * a + .16 * (b - .5))[:, None]; r = .40 + .25 * a
        worn = step(.50, .72, fbm(P * V(42, 42, 60) + 9, 4) + .40 * bump(P[:, 2] - .205, .040) * (y < .045) + .22 * bump(P[:, 2] + .070, .02)); C = mix(C, np.asarray(leather) * 1.1 + .085, worn * .75); r = r + .25 * worn; C *= (1 - .55 * step(.0016, .0004, np.abs(np.abs(P[:, 0]) - .0072)) * (y > .03) * step(.096, .088, P[:, 2]) * step(.020, .028, P[:, 2]))[:, None]
        for q in (shoe.cap + .0032, shoe.cap + .0052) if shoe.cap else (): C = mix(C, np.asarray(leather) * .45, step(.0007, .0003, np.abs(P[:, 2] - q)) * step(-.2, .1, np.sin(P[:, 0] * 2400)) * .8)
        for e in shoe.eyes: q = np.hypot(P[:, 0] - e[0], P[:, 2] - e[2]); C = mix(C, ring, step(.0030, .0026, q) * (y > .02)); C = mix(C, (.012, .010, .010), step(.0018, .0014, q) * (y > .02))
        s = so < np.minimum(up, st); C = np.where(s[:, None], np.asarray(sole) * (.65 + .6 * a)[:, None], C); r = np.where(s, .82, r); l = st < np.minimum(up, so) + .0002; C = np.where(l[:, None], np.asarray(lace) * (.75 + .35 * np.sin((P[:, 0] + P[:, 2]) * 2600))[:, None], C); r = np.where(l, .92, r)
        m = step(.40, .62, fbm(P * 24 + 17, 4) + 1.1 * step(.030, .0, y + .006) - .42 + .5 * (1 - cav)) * mud[1]; C = mix(C, np.asarray(mud[0]) * (.75 + .5 * b)[:, None], m); r = r * (1 - m) + .95 * m
        for x, z, q in drops:
            w = np.hypot(P[:, 0] - x, P[:, 2] - z) + .0009 * (noise(P * 500) - .5) * 2; k = step(q, q * .82, w) * (y > .004) * (P[:, 1] > .012); C = mix(C, (.075, .012, .008), k * .92); r = r * (1 - k) + .32 * k
        inside = step(.010, -.012, up + 0 * y) * 0; return C * (.34 + .66 * ao)[:, None] * (1 - inside)[:, None], r
    return c

def his():
    shoe = Shoe(.026, .0105, .1480, 'undone', V(1., 1., 1.)); skin = leathered(shoe, (.175, .090, .044), (.045, .032, .024), (.095, .066, .044), (.36, .27, .13), ((.27, .205, .135), 1.), [(.012, .150, .0050), (-.018, .171, .0026), (.004, .184, .0018), (.026, .128, .0021), (-.027, .142, .0014), (-.004, .163, .0012)])
    def paint(p, n, ao, cav, s):
        c, r = skin(p, ao, cav); q = p - V(FAR, 0, 0); a = fbm(q * V(40, 16, 40), 4); w = .5 + .5 * np.sin((q[:, 0] + q[:, 1]) * 1500) * np.sin((q[:, 1] - q[:, 0]) * 1500); f = np.array([.105, .096, .086]) * (.72 + .45 * a + .22 * (w - .5))[:, None]; f = mix(f, (.215, .165, .110), step(.38, .62, fbm(q * 26 + 5, 4) + .9 * step(.045, -.040, q[:, 1]) - .30) * .85); f = mix(f, (.070, .014, .010), step(.72, .75, noise(q * V(150, 90, 150))) * step(.30, .05, q[:, 1]) * (q[:, 2] > 0) * .9)
        k = s == 1; return np.where(k[:, None], f * (.30 + .70 * ao)[:, None], c), np.where(k, .95, r)
    pair('legs_his', shoe, trousers, 1024, paint, lambda p, k: (noise(p * 900) - .5) * .00016 + (fbm(p * 210, 2) - .5) * .00050 if k == 0 else (noise((p - V(FAR, 0, 0)) * 700) - .5) * .00040)
def hers():
    shoe = Shoe(.034, .0150, 0, 'bow', V(.86, .95, .87)); skin = leathered(shoe, (.560, .535, .470), (.330, .260, .170), (.600, .580, .520), (.50, .48, .42), ((.20, .175, .140), .55), [(.010, .172, .0022), (-.014, .150, .0014), (.021, .140, .0011)])
    def paint(p, n, ao, cav, s):
        c, r = skin(p, ao, cav); q = p - V(FAR, 0, 0); a = np.arctan2(q[:, 0], q[:, 2]); thin = .55 + .45 * fbm(q * V(30, 12, 30), 3); f = mix(np.tile((.560, .525, .465), (len(p), 1)), (.300, .205, .150), clamp(.30 * thin + .35 * step(.25, .40, q[:, 1]), 0, 1)); f *= (.90 + .10 * np.sin(q[:, 1] * 2600) * np.sin(a * 90))[:, None]
        f = mix(f, (.330, .290, .240), step(.0022, .0010, np.abs(q[:, 0])) * (q[:, 2] < 0) * .8); lad = np.abs(a - .75 - .06 * np.sin(q[:, 1] * 14)) - .055 * step(.30, .16, q[:, 1]) * step(.06, .12, q[:, 1]); f = mix(f, (.400, .330, .270), step(.03, .0, lad) * step(.36, .30, q[:, 1]) * step(.05, .08, q[:, 1]) * (.55 + .45 * (np.sin(q[:, 1] * 1700) > -.2)))        # a ladder in it
        k = s == 1; return np.where(k[:, None], f * (.40 + .60 * ao)[:, None], c), np.where(k, .70, r)
    pair('legs_hers', shoe, stocking, 1024, paint, lambda p, k: (fbm(p * 210, 2) - .5) * .00036 if k == 0 else (noise((p - V(FAR, 0, 0)) * V(1100, 500, 1100)) - .5) * .00012)

if __name__ == '__main__':
    for k in sys.argv[1:] or ['his', 'hers']: globals()[k]()
