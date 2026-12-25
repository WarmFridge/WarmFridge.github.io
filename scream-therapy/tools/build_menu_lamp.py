#!/usr/bin/env python3
"""The oil lamp in the room with the windows: art/menu_lamp.glb, menu_lamp_a/_n/_r.png and the sooty glass, menu_glass_a.png.

The lamp hangs from its hook at the origin and reaches down to y = -1.26. Nodes: "rose" stays on the ceiling, everything else swings round the origin.
  rose     the plate and the hook in the beam          menu_lamp textures
  lamp     chain, frame, tin shade, burner, brass oil pot  menu_lamp textures
  chimney  the glass round the flame                   menu_glass_a.png, see-through, drawn from both sides
  flame    the flame itself, its foot at the wick       glows; FLAME is its middle"""
import os
import numpy as np
from hard import *
from hard import _o
from PIL import Image

WICK, FLAME = -1.030, V(0, -1.000, 0)
def dent(p):
    """Forty years of being knocked."""
    a = np.arctan2(p[:, 2], p[:, 0]); r = np.hypot(p[:, 0], p[:, 2]); d = 1 + .010 * np.sin(2 * a + .6) + .006 * np.sin(5 * a + 2)
    for b, y, k in ((.7, -.870, .045), (3.6, -.895, .030), (5.2, -.855, .024), (2.2, -1.20, .05), (4.4, -1.17, .04)): d = d - k * np.exp(-((a % 6.283 - b) / .22) ** 2 - ((p[:, 1] - y) / .022) ** 2)
    return np.stack([p[:, 0] * d, p[:, 1] + .0035 * np.sin(3 * a + 1) * step(.10, .19, r), p[:, 2] * d], -1)

def lamp():
    k = Kit(); a = np.linspace(0, 2 * np.pi, 13)[:-1]
    with k.node('rose'):
        k.lathe([(.0, .004), (.060, .004), (.064, -.002), (.062, -.008), (.050, -.012), (.047, -.019), (.030, -.026), (.017, -.031), (.012, -.040), (.0, -.041)], 'iron', 20)
        for i in range(4): b = i * np.pi / 2 + .5; k.bolt((.052 * np.cos(b), -.010, .052 * np.sin(b)), (0, -1, 0), .0065, 'iron')
        k.tube([V(0, -.034, 0), V(0, -.050, 0), V(.012, -.058, 0), V(.021, -.072, 0), V(.019, -.090, 0), V(.006, -.101, 0), V(-.011, -.097, 0), V(-.019, -.083, 0), V(-.018, -.074, 0)], [.0055, .0055, .0055, .0054, .0052, .0050, .0046, .0040, .0028], 'iron', 8)
    with k.node('lamp'):
        # chain: twisted wire links, every other one turned
        y0, pit, n = -.092, .0262, 15; link = lambda: k.tube([V(.0068 * np.cos(b), (.0112 if np.sin(b) > 0 else -.0112) + .0068 * np.sin(b), 0) for b in np.linspace(0, 2 * np.pi, 11)[:-1]], .00235, 'chain', 5, closed=True, up=(0, 0, 1))
        with k.many([T(0, y0 - .009 - pit * i, 0) @ R('y', .5 * np.pi * (i % 2) + .10 * np.sin(i * 2.1)) @ R('z', .05 * np.sin(i * 1.3)) for i in range(n)]): link()
        # the frame: a ring, two bowed arms and the smoke bell between them
        top = y0 - pit * n - .010; k.tube([V(.013 * np.cos(b), top - .008 + .013 * np.sin(b), 0) for b in a], .0032, 'brass', 7, closed=True, up=(0, 0, 1)); k.lathe([(.0, top - .018), (.006, top - .018), (.0085, top - .023), (.006, top - .029), (.010, top - .034), (.013, top - .040), (.010, top - .047), (.0045, top - .052), (.0, top - .052)], 'brass', 14); k.box((0, top - .044, 0), (.052, .009, .012), 'brass', .0025)
        for s in (-1, 1):
            k.tube(curve([V(s * .022, top - .044, 0), V(s * .040, top - .050, 0), V(s * .076, top - .076, 0), V(s * .112, top - .122, 0), V(s * .142, top - .190, 0), V(s * .161, top - .280, 0), V(s * .1665, top - .360, 0), V(s * .1620, top - .440, 0), V(s * .146, top - .520, 0), V(s * .122, top - .586, 0), V(s * .102, top - .612, 0), V(s * .088, top - .6185, 0)], 2), .0042, 'brass', 7)
            for x, y in ((.1665, top - .360), (.122, top - .586)):
                with k.at(T(s * x, y, 0) @ R('z', 0 if y > top - .4 else -s * .37)): k.lathe([(.0, .010), (.0058, .009), (.0078, .003), (.0078, -.003), (.0058, -.009), (.0, -.010)], 'brass', 10)
        by = top - .150; k.rod((0, top - .050, 0), (0, by + .012, 0), .0024, 'brass', 6); k.lathe([(.0, by + .014), (.007, by + .013), (.009, by + .006), (.024, by + .001), (.046, by - .010), (.060, by - .026), (.066, by - .031), (.0665, by - .034), (.063, by - .035), (.057, by - .029), (.043, by - .014), (.020, by - .005), (.0, by - .004)], 'bell', 26, 40, dent)
        # tin shade, green outside and white inside, on a wire spider
        sy = -.800; k.lathe([(.047, sy + .010), (.0505, sy + .009), (.0515, sy + .002), (.054, sy - .004), (.078, sy - .024), (.107, sy - .049), (.132, sy - .074), (.1455, sy - .092), (.1495, sy - .099), (.1510, sy - .104), (.1488, sy - .1075)], 'green', 40, 40, dent); k.lathe([(.1488, sy - .1075), (.1460, sy - .104), (.1435, sy - .0940), (.130, sy - .0765), (.105, sy - .0515), (.076, sy - .0265), (.053, sy - .0065), (.049, sy + .001), (.047, sy + .010)], 'white', 40, 40, dent)
        for i in range(3):
            b = i * 2.0944 + 1.571; c, s = np.cos(b), np.sin(b); k.tube([V(.049 * c, sy - .001, .049 * s), V(.060 * c, sy - .020, .060 * s), V(.070 * c, sy - .080, .070 * s), V(.060 * c, sy - .150, .060 * s), V(.044 * c, sy - .190, .044 * s), V(.036 * c, sy - .212, .036 * s)], .0021, 'brass', 5)
        # gallery and burner
        g = -1.012; k.lathe([(.0345, g), (.0375, g - .001), (.0382, g - .006), (.0360, g - .010), (.0365, g - .020), (.0385, g - .023), (.0385, g - .027), (.0310, g - .030), (.0300, g - .036)], 'brass', 26); k.lathe([(.0310, g - .030), (.0335, g - .012), (.0345, g)], 'brass', 26)
        with k.many([R('y', i * 2 * np.pi / 14) for i in range(14)]): k.box((.0372, g + .006, 0), (.0014, .016, .0072), 'brass', .0006, 1, R('z', -.16))
        k.lathe([(.0060, WICK - .001), (.0085, WICK - .002), (.0165, WICK - .009), (.0225, WICK - .020), (.0250, WICK - .034)], 'sooty', 20); k.box((0, WICK - .003, 0), (.0108, .010, .0030), 'wick', .0008, 1); k.box((0, WICK - .012, 0), (.0135, .014, .0055), 'sooty', .001, 1)
        k.lathe([(.0300, -1.048), (.0305, -1.052), (.0265, -1.058), (.0265, -1.070), (.0285, -1.072), (.0285, -1.084), (.0265, -1.086), (.0265, -1.092), (.0400, -1.094)], 'brass', 26)
        with k.many([R('y', i * 2 * np.pi / 26) for i in range(26)]): k.box((.0287, -1.078, 0), (.0016, .010, .0030), 'brass', .0007, 1)
        k.rod((.020, -1.064, .012), (.058, -1.064, .035), .0021, 'brass', 6)
        with k.at(look((.0600, -1.064, .0362), (.857, 0, .515))):
            k.loft([[V(r * (1 + (.07 if i % 2 else 0)) * np.cos(i * np.pi / 14), r * (1 + (.07 if i % 2 else 0)) * np.sin(i * np.pi / 14), z) for i in range(28)] for r, z in ((.0070, -.0016), (.0092, -.0010), (.0092, .0014), (.0070, .0020))], 'brass', (True, True), 40)
        # the oil pot: pressed brass with a rib round it, a filler cap, and a ring to hang the cloth on
        k.lathe([(.0265, -1.091), (.0420, -1.094), (.0600, -1.101), (.0745, -1.113), (.0835, -1.128), (.0868, -1.141), (.0905, -1.144), (.0915, -1.148), (.0905, -1.152), (.0868, -1.155), (.0850, -1.172), (.0780, -1.193), (.0660, -1.210), (.0500, -1.2205), (.0450, -1.2235), (.0455, -1.228), (.0400, -1.232), (.0230, -1.236), (.0120, -1.2385), (.0085, -1.243), (.0100, -1.249), (.0085, -1.255), (.0040, -1.2590), (.0, -1.2595)], 'pot', 40, 35, dent)
        with k.at(T(-.052, -1.0965, .030) @ R('z', .35) @ R('x', .22)):
            k.lathe([(.0, .013), (.0090, .0125), (.0112, .0105), (.0112, .0045), (.0135, .0035), (.0140, -.0040)], 'brass', 16)
            with k.many([R('y', i * 2 * np.pi / 12) for i in range(12)]): k.box((.0112, .0075, 0), (.0012, .0052, .0026), 'brass', .0005, 1)
        for s in (-1, 1): k.box((s * .080, -1.1135, 0), (.030, .009, .011), 'brass', .002); k.bolt((s * .0945, -1.1135, 0), (s, 0, 0), .0032, 'brass')
    k.bake('menu_lamp', 1024, dict(chain=iron((.10, .075, .040), .22), pot=brass(shine=.62, green=.18), bell=smoked(brass(shine=.35)), sooty=smoked(brass(shine=.2)), wick=flat((.05, .038, .030), .95), green=enamel((.050, .098, .070), .36), white=inside()), 56, .007, .30)

BULB = V(0, .0585, .2395)                                                         # the middle of the picture light's bulb
def picture_light():
    """Brass light over a picture: art/menu_picture_light.glb. The wall is the plane z = 0 and the plate's middle is the origin. Nodes: "light" (menu_picture_light textures) and "bulb" (glows)."""
    k = Kit(); n = 20; a = np.arange(n) / n * 2 * np.pi; f = V(0, -.80, -.60); up = -f; out = V(0, -.60, .80)                       # f: where it shines
    with k.node('light'):
        oval = lambda w, h, z: [V(w * np.cos(b), h * np.sin(b), z) for b in a]; k.loft([oval(.0310, .0540, .0002), oval(.0315, .0545, .0030), oval(.0300, .0530, .0052), oval(.0262, .0490, .0060), oval(.0245, .0472, .0088), oval(.0215, .0440, .0100)], 'brass', (False, True), 40)
        for s in (-1, 1):
            q = V(0, s * .0360, .0100); k.bolt(q, (0, 0, 1), .0052, 'brass')
            with k.at(T(0, 0, .0125) @ T(*(q * V(1, 1, 0))) @ R('z', .6 + s * .5)): k.box((0, 0, .0006), (.0078, .0012, .0008), 'black', .0002)
        with k.at(look((0, .0, .0095), (0, 0, 1)) @ R('x', np.pi / 2)): k.lathe([(.0, .0150), (.0065, .0145), (.0085, .0110), (.0085, .0075), (.0125, .0050), (.0140, -.0010)], 'brass', 12)
        hub = BULB + up * .0385; k.tube(curve([V(0, 0, .018), V(0, .006, .044), V(0, .046, .072), V(0, .096, .104), V(0, .128, .158), V(0, .122, .214), hub + up * .016, hub + up * .002], 2), .0046, 'brass', 7)
        for q, d in ((V(0, .0015, .030), V(0, .35, 1)), (V(0, .1285, .180), V(0, .02, 1))):
            with k.at(look(q, d) @ R('x', np.pi / 2)): k.lathe([(.0046, .0050), (.0070, .0020), (.0070, -.0020), (.0046, -.0050)], 'brass', 9)
        # the knuckle it tilts on, with its thumbscrew
        k.rod(hub + up * .006 - V(.0125, 0, 0), hub + up * .006 + V(.0125, 0, 0), .0072, 'brass', 12, .0012); k.rod(hub + up * .006 + V(.012, 0, 0), hub + up * .006 + V(.020, 0, 0), .0024, 'brass', 7); h = hub + up * .006 + V(.0235, 0, 0)
        with k.at(look(h, (1, 0, 0), up)): k.loft([[V(r * (1 + (.08 if i % 2 else 0)) * np.cos(i * np.pi / 8), r * (1 + (.08 if i % 2 else 0)) * np.sin(i * np.pi / 8), z) for i in range(16)] for r, z in ((.0066, -.0040), (.0080, -.0030), (.0080, .0030), (.0062, .0042))], 'brass', (True, True), 40)
        with k.at(look(hub - up * .002, up)): k.box((0, 0, 0), (.034, .017, .0040), 'brass', .0012); k.bolt((-.0125, 0, .0018), (0, 0, 1), .0022, 'brass'); k.bolt((.0125, 0, .0018), (0, 0, 1), .0022, 'brass')
        # the shade: a trough 45 cm long, rolled at the lips, closed by a cap at each end
        W, r1, r0, m = .2235, .0385, .0372, 10; ang = np.linspace(-1.80, 1.80, m); at_ = lambda x, r, b: BULB + V(x, 0, 0) + (up * np.cos(b) + out * np.sin(b)) * r; X = np.array([-W, -.187, -.165, -.143, -.05, .05, .088, .118, .148, W])
        bump = lambda x, b: 1 - .070 * np.exp(-((x - .118) / .030) ** 2 - ((b - .7) / .45) ** 2) - .045 * np.exp(-((x + .165) / .022) ** 2 - ((b + .2) / .4) ** 2) + .006 * np.sin(x * 31 + b)
        k.grid([[at_(x, r1 * bump(x, b), b) for b in ang] for x in X], 'brass', 50, flip=True); k.grid([[at_(x, r0 * bump(x, b), b) for b in ang] for x in X], 'reflector', 50)
        for b in (ang[0], ang[-1]): k.tube([at_(x, (r1 - .0003) * bump(x, b), b) for x in X[[0, 2, 4, 5, 7, 9]]], .0022, 'brass', 5)
        for s in (-1, 1):
            with k.at(look(BULB + V(s * (W - .0006), 0, 0), (s, 0, 0), up)): k.prism([((r1 + .0012) * np.sin(b), (r1 + .0012) * np.cos(b)) for b in ang], .0030, 'brass', .0008)
            k.tube([at_(s * (W + .0004), r1 + .0010, b) for b in ang], .0015, 'brass', 4)
        # a holder at each end of the bulb
        for s in (-1, 1):
            with k.at(look(BULB + V(s * (W - .004), 0, 0), (-s, 0, 0)) @ R('x', np.pi / 2)): k.lathe([(.0, .0300), (.0092, .0300), (.0104, .0285), (.0104, .0060), (.0150, .0040), (.0150, .0)], 'holder', 9)
    with k.node('bulb'): k.tube([BULB + V(x, 0, 0) for x in (-.194, -.190, -.150, .0, .150, .190, .194)], [.0070, .0088, .0094, .0094, .0094, .0088, .0070], 'holder', 10)
    k.bake('menu_picture_light', 512, dict(reflector=flat((.60, .55, .42), .38, .35, .9, .5), holder=flat((.050, .036, .028), .42)), 56, .007, .16)

def smoked(b):
    def c(g): C, r, z = b[0](g); w = clamp(.45 + 1.0 * clamp(-g.n[:, 1], 0, 1) + .9 * (fbm(g.w * 40, 3) - .5), 0, 1); return mix(C, (.020, .017, .015), w * .9), r + (.95 - r) * w * .8, z * (1 - w * .8)
    return c, b[1]
def inside():
    """White enamel over the flame: yellowed, browner towards the top where the heat goes."""
    b = enamel((.62, .60, .53), .40)
    def c(g): C, r, z = b[0](g); w = clamp(step(-.865, -.800, g.w[:, 1]) * .75 + .6 * (fbm(g.w * V(22, 9, 22), 4) - .45), 0, 1); return C * (1 - w[:, None] * V(.42, .58, .76)), r + .3 * w, z
    return c, b[1]

def glass():
    """The chimney (open at both ends, one skin, seen from both sides) and the flame, added to the baked model."""
    path = os.path.join(OUT, 'menu_lamp.glb'); raw = open(path, 'rb').read(); L = struct.unpack('<I', raw[12:16])[0]; js = json.loads(raw[20:20 + L]); bin_ = raw[28 + L:]; nodes = []
    def read(i): a = js['accessors'][i]; w = js['bufferViews'][a['bufferView']]; ty = {5126: np.float32, 5123: np.uint16, 5125: np.uint32}[a['componentType']]; n = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]; return np.frombuffer(bin_, ty, a['count'] * n, w['byteOffset']).reshape(-1, n)
    for nd in js['nodes']: p = js['meshes'][nd['mesh']]['primitives'][0]; q = p['attributes']; nodes.append((nd['name'], read(q['POSITION']), read(p['indices']).reshape(-1, 3), read(q['NORMAL']), read(q['TANGENT']), read(q['TEXCOORD_0'])))
    def turned(name, prof, n):
        prof = np.array(prof); s = np.r_[0, np.cumsum(np.hypot(*np.diff(prof, axis=0).T))]; s /= s[-1]; d = np.gradient(prof, axis=0); A = np.linspace(0, 2 * np.pi, n + 1); v, nn, uv, tg, t = [], [], [], [], []
        for (r, y), (dr, dy), h in zip(prof, d, s):
            for j, a in enumerate(A): l = np.hypot(dr, dy); v.append((r * np.cos(a), y, r * np.sin(a))); nn.append((-dy / l * np.cos(a), dr / l, -dy / l * np.sin(a))); tg.append((-np.sin(a), 0, np.cos(a), 1)); uv.append((j / n, h))
        for i in range(len(prof) - 1):
            for j in range(n): q = i * (n + 1) + j; t += [(q, q + n + 1, q + 1), (q + 1, q + n + 1, q + n + 2)]
        nodes.append((name, np.array(v), np.array(t), np.array(nn), np.array(tg), np.array(uv))); print(f'{name}: {len(t)} tris')
    turned('chimney', [(.0262, -.742), (.0272, -.745), (.0262, -.750), (.0258, -.790), (.0258, -.850), (.0264, -.900), (.0285, -.935), (.0335, -.968), (.0385, -.992), (.0405, -1.010), (.0395, -1.024), (.0350, -1.034), (.0325, -1.040)], 28)
    turned('flame', [(.0002, -.944), (.0014, -.955), (.0033, -.968), (.0056, -.982), (.0076, -.997), (.0083, -1.009), (.0072, -1.020), (.0050, -1.0275), (.0008, -1.0305)], 12); write('menu_lamp', nodes)
    n = 512; y, x = np.mgrid[0:n, 0:n] / n; a = x * 2 * np.pi; p = np.stack([np.cos(a) * .6, y * 3.2, np.sin(a) * .6], -1).reshape(-1, 3); f = fbm(p * 5, 4).reshape(n, n); g = fbm(p * V(20, 5, 20) + 9, 3).reshape(n, n); soot = clamp(step(.62, .02, y + .5 * (f - .5)) * .74 + .30 * step(.55, .85, f) * step(.75, .3, y) + .05, 0, .86); haze = .055 + .07 * step(.45, .75, g) + .25 * step(.03, .0, y) + .22 * step(.97, 1., y); al = clamp(soot + haze, 0, .9); c = (np.array([.030, .024, .020])[None, None] * soot[..., None] + np.array([.62, .60, .54])[None, None] * haze[..., None]) / (soot + haze)[..., None]
    Image.fromarray((np.dstack([c, al]) * 255).round().astype('uint8'), 'RGBA').save(os.path.join(OUT, 'menu_glass_a.png'), optimize=True)

if __name__ == '__main__':
    import sys
    for k in sys.argv[1:] or ['lamp', 'glass', 'picture_light']: globals()[k]()
