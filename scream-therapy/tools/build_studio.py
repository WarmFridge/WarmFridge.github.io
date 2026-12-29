#!/usr/bin/env python3
"""Warm Fridge Games: a fridge standing in the dark with the light on in it, and somebody in there holding the door. Drawn with Cycles (see cycles_kit.py).
  v/bin/python tools/build_studio.py icon|open|shut WIDTH SAMPLES OUT.png
icon is the square one, with a wall behind it. open and shut are the two pictures of the game's first screen, on black, so that only light is added; build_studio_logo.py puts the letters under them."""
import sys, json, struct
from cycles_kit import *
WHAT, W, SPP, OUT = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4]
OPEN = math.radians(0. if WHAT == 'shut' else 41.); ICON = WHAT == 'icon'; EYE = (1.12, -3.75, 1.02)
WD, HT, DP, UP = .74, 1.46, .62, .075                                              # the fridge: wide, tall, deep, and how far off the floor

# ---------------------------------------------------------------- what it is made of
def enamel():                                                                      # old white paint: yellowed, streaked, chipped down to the rust along the edges
    m, n, l, b = new('enamel'); g = n.new('ShaderNodeTexCoord'); o = g.outputs['Object']
    s = n.new('ShaderNodeMapping'); s.inputs['Scale'].default_value = (11, 11, .55); l.new(o, s.inputs[0]); run = ramp(n, l, noise(n, l, 1., 6, .6, s.outputs[0]), .60, .92)
    c = mix(n, l, ramp(n, l, noise(n, l, 2.6, 8, .6, o), .35, .70), (.56, .60, .52, 1), (.70, .70, .58, 1)); c = mix(n, l, run, c, (.34, .30, .20, 1)); 
    v = n.new('ShaderNodeBevel'); v.inputs[0].default_value = .022; v.samples = 8; k = n.new('ShaderNodeNewGeometry'); d = n.new('ShaderNodeVectorMath'); d.operation = 'DOT_PRODUCT'; l.new(v.outputs[0], d.inputs[0]); l.new(k.outputs['Normal'], d.inputs[1])
    e = ramp(n, l, d.outputs['Value'], .90, .995, (1, 1, 1, 1), (0, 0, 0, 1)); q = n.new('ShaderNodeMath'); q.operation = 'MULTIPLY_ADD'; l.new(e, q.inputs[0]); q.inputs[1].default_value = .15; z = n.new('ShaderNodeSeparateXYZ'); l.new(o, z.inputs[0]); z = ramp(n, l, z.outputs[2], .02, .42, (.060, .060, .060, 1), (0, 0, 0, 1)); a = n.new('ShaderNodeMath'); l.new(z, a.inputs[0]); l.new(noise(n, l, 17., 9, .68, o), a.inputs[1]); l.new(a.outputs[0], q.inputs[2])
    chip = ramp(n, l, q.outputs[0], .675, .70); rust = mix(n, l, noise(n, l, 60., 6, .7, o), (.040, .013, .006, 1), (.20, .060, .018, 1)); halo = ramp(n, l, q.outputs[0], .60, .69); c = mix(n, l, halo, c, (.42, .26, .11, 1)); l.new(mix(n, l, chip, c, rust), b.inputs['Base Color'])
    l.new(mix(n, l, chip, (.26, .26, .26, 1), (.85, .85, .85, 1)), b.inputs['Roughness']); u = n.new('ShaderNodeBump'); u.inputs['Strength'].default_value = .5; u.inputs['Distance'].default_value = .004; u.invert = True; l.new(chip, u.inputs['Height'])
    w = n.new('ShaderNodeBump'); w.inputs['Strength'].default_value = .10; w.inputs['Distance'].default_value = .02; l.new(noise(n, l, 5., 2, .5, o), w.inputs['Height']); l.new(u.outputs[0], w.inputs['Normal']); l.new(w.outputs[0], b.inputs['Normal']); b.inputs['Coat Weight'].default_value = .5; b.inputs['Coat Roughness'].default_value = .12; return m
def chrome():
    m, n, l, b = new('chrome'); b.inputs['Metallic'].default_value = 1.; o = n.new('ShaderNodeTexCoord').outputs['Object']; k = ramp(n, l, noise(n, l, 46., 8, .7, o), .56, .72); l.new(mix(n, l, k, (.80, .80, .78, 1), (.20, .12, .07, 1)), b.inputs['Base Color']); l.new(mix(n, l, k, (.10, .10, .10, 1), (.62, .62, .62, 1)), b.inputs['Roughness']); return m
def liner():
    m, n, l, b = new('liner'); o = n.new('ShaderNodeTexCoord').outputs['Object']; l.new(mix(n, l, ramp(n, l, noise(n, l, 5., 8, .65, o), .42, .75), (.88, .80, .62, 1), (.50, .30, .13, 1)), b.inputs['Base Color']); b.inputs['Roughness'].default_value = .42; return m
paint, metal, inside = enamel(), chrome(), liner(); rubber = plain('rubber', (.035, .033, .030), .6); wire = plain('wire', (.62, .58, .50), .3, 1.); dark = plain('dark', (.006, .005, .005), .9)

# ---------------------------------------------------------------- the fridge
def outline(w, h, top, low, n=14):
    """A rounded oblong seen from the front, always with the same number of points."""
    p = []
    for cx, cz, r, a in ((w / 2, h, top, 0), (-w / 2, h, top, 90), (-w / 2, 0, low, 180), (w / 2, 0, low, 270)):
        r = max(r, .002); x, z = cx - math.copysign(r, cx), cz - r if cz else r
        p += [(x + r * math.cos(math.radians(a + 90 * k / n)), z + r * math.sin(math.radians(a + 90 * k / n))) for k in range(n + 1)]
    return p
def shell(name, rings, mat, w=WD, h=HT, cap=True):
    """rings: (how far in from the outline, y)"""
    v, f = [], []
    for q, y in rings: v += [(x, y, z + q) for x, z in outline(w - 2 * q, h - 2 * q, .17 - q, .05 - q * .4)]
    n = len(v) // len(rings)
    for i in range(len(rings) - 1): f += [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for k in range(n)]
    if cap: f += [tuple(range(n)), tuple(range(len(v) - n, len(v)))]
    return thing(name, v, f, mat)
def domed(d, r=.034, k=8): return [(r * (1 - math.sin(a)), -d + r * (1 - math.cos(a))) for a in np.linspace(math.pi / 2, 0, k)][::-1]
T = .085                                                                           # the door is this thick
box = shell('box', [(.10, DP), (.03, DP - .004), (.006, DP - .03), (0, DP - .07), (0, .012), (.004, .003), (.012, 0), (.050, 0), (.058, .004), (.062, .012), (.066, DP - .10), (.10, DP - .06)], paint)
box.data.materials.append(inside)
for q in box.data.polygons:
    c = q.center; edge = min(WD / 2 - abs(c.x), c.z, HT - c.z)
    if edge > .055 and c.y < DP - .02 or (len(q.vertices) > 6 and c.y < DP - .03): q.material_index = 1
bend = [(.040 * (1 - math.sin(a)), -T - .012 + .040 * (1 - math.cos(math.pi / 2 - a))) for a in np.linspace(0, math.pi / 2, 9)]
face = [(.0, -.010), (0, -T + .030)] + [(.034 * (1 - math.cos(a)), -T + .030 - .034 * math.sin(a)) for a in np.linspace(.15, math.pi / 2, 9)] + [(.034 + g * .30, -T - .004 - .022 * math.sin(g * math.pi / 2)) for g in np.linspace(.1, 1., 12)]
door = shell('door', [(.06, -.006), (.010, -.006)] + face, paint); gasket = shell('gasket', [(.030, .004), (.016, .004), (.014, -.004), (.030, -.006)], rubber, cap=False)
parts = [door, gasket]
def trim(z, h, x0, x1, y, mat, r=.004): 
    o = thing('trim', [(x, yy, zz) for x in (x0, x1) for yy in (y, y + .012) for zz in (z, z + h)], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], mat, smooth=False, bevel=r); parts.append(o); return o
trim(1.075, .020, -WD / 2 + .035, WD / 2 - .035, -T - .030, metal); trim(1.105, .006, -WD / 2 + .035, WD / 2 - .035, -T - .029, metal, .002)
hx = WD / 2 - .075; y0 = -T - .018                                                # the handle: two feet and a bar that bows out
for z in (1.005, .725): parts.append(rod((hx, y0 + .02, z), (hx, y0 - .040, z), .017, metal, 24, .013))
pts = [Vector((hx, y0 - .040 - .020 * math.sin(math.pi * t), .70 + .33 * t)) for t in np.linspace(0, 1, 15)]; v, f = [], []
for i, p in enumerate(pts):
    k = .0105 + .0065 * math.sin(math.pi * i / 14); v += [p + Vector((k * 1.35 * math.cos(a), k * math.sin(a), 0)) for a in np.arange(20) / 20 * 2 * math.pi]
for i in range(14): f += [(i * 20 + k, i * 20 + (k + 1) % 20, (i + 1) * 20 + (k + 1) % 20, (i + 1) * 20 + k) for k in range(20)]
f += [tuple(range(20)), tuple(range(280, 300))]; parts.append(thing('bar', v, f, metal))
badge = lathe('badge', [(0, 0), (.036, 0), (.038, .003), (.036, .008), (.030, .009), (.029, .006), (0, .006)], metal, 48); badge.matrix_world = Matrix.Translation((-.02, -T - .024, 1.235)) @ Matrix.Rotation(math.pi / 2, 4, 'X') @ Matrix.Scale(1.9, 4, (1, 0, 0)); parts.append(badge)
for z in (.16, HT - .26): parts.append(rod((-WD / 2 - .004, -.045, z), (-WD / 2 - .004, -.045, z + .09), .013, metal, 20))
for x in (-.28, .28):
    for y in (.06, DP - .08): lathe('foot', [(0, 0), (.026, 0), (.026, .012), (.014, .018), (.014, UP + .02), (0, UP + .02)], rubber, 20).matrix_world = Matrix.Translation((x, y, 0))
if WHAT != 'shut':
    for z in (1.06, ):                                                             # one wire shelf, and what has been left on it
        for x in np.linspace(-.29, .29, 20): rod((x, .16, z + UP), (x, DP - .11, z + UP), .0022, wire, 8)
        for y in (.16, .34, DP - .12): rod((-.30, y, z + UP - .003), (.30, y, z + UP - .003), .0040, wire, 8)
        glass = plain('jar', (.30, .18, .06), .12, 0., Transmission_Weight=.55); lid = plain('lid', (.30, .05, .02), .45, .6)
        for x, y, r, h in ((.235, .30, .040, .115), (.150, .40, .046, .085), (.262, .44, .030, .165)): lathe('jar', [(0, 0), (r, .002), (r, h * .78), (r * .72, h * .86), (r * .72, h * .9)], glass, 32).matrix_world = Matrix.Translation((x, y, z + UP)); lathe('lid', [(r * .78, h * .88), (r * .78, h), (0, h)], lid, 32).matrix_world = Matrix.Translation((x, y, z + UP))
for o in parts: o.matrix_world = Matrix.Translation((-WD / 2, 0, UP)) @ Matrix.Rotation(-OPEN, 4, 'Z') @ Matrix.Translation((WD / 2, 0, 0)) @ o.matrix_world
box.matrix_world = Matrix.Translation((0, 0, UP)); DOOR = Matrix.Translation((-WD / 2, 0, UP)) @ Matrix.Rotation(-OPEN, 4, 'Z') @ Matrix.Translation((WD / 2, 0, 0))

# ---------------------------------------------------------------- who is in there
def hand(long, bend, size):
    """The game's hand with its fingers closed round something, as points in its own frame: fingers to -z, the back up +y, the thumb at -x. bend: per finger, three joints in degrees."""
    d = open(f'{ART}/hand.glb', 'rb').read(); n = struct.unpack('<I', d[12:16])[0]; j = json.loads(d[20:20 + n]); body = d[28 + n:]
    def acc(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; k = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[a['type']]; ty = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}[a['componentType']]
        at, w = v.get('byteOffset', 0) + a.get('byteOffset', 0), np.dtype(ty).itemsize * k; st = v.get('byteStride', w); r = np.lib.stride_tricks.as_strided(np.frombuffer(body, np.uint8, count=st * (a['count'] - 1) + w, offset=at), (a['count'], w), (st, 1)).copy().view(ty).reshape(a['count'], k); return r / np.iinfo(ty).max if a.get('normalized') else r
    p = j['meshes'][0]['primitives'][0]; A = p['attributes']; V, U, J, G = (acc(A[k]).astype(float) for k in ('POSITION', 'TEXCOORD_0', 'JOINTS_0', 'WEIGHTS_0')); I = acc(p['indices']).reshape(-1, 3); sk = j['skins'][0]; inv = acc(sk['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1); names = [j['nodes'][q]['name'] for q in sk['joints']]
    rest = {k: np.linalg.inv(m) for k, m in zip(names, inv)}; now = {}; M = np.zeros((len(names), 4, 4)); rx = lambda a: np.array(Matrix.Rotation(math.radians(a), 4, 'X')); ry = lambda a: np.array(Matrix.Rotation(math.radians(a), 4, 'Y'))
    for i, k in enumerate(names):
        f = k.split('-')[0]; part = k.split('-')[-1]; chain = [q for q in names if q.split('-')[0] == f]; up = chain[chain.index(k) - 1] if chain.index(k) else ('wrist' if f != 'wrist' else None); grow = np.diag([1, 1, long, 1.]) if part in ('proximal', 'intermediate', 'distal') and f != 'thumb' else np.eye(4)
        if up is None: now[k] = (rest[k], np.eye(4))
        else:
            L = np.linalg.inv(rest[up]) @ rest[k]; L[:3, 3] = (now[up][1] @ np.r_[L[:3, 3], 1])[:3]; a = bend.get(f, (0, 0, 0)); at = {'proximal': 0, 'intermediate': 1, 'distal': 2}.get(part, -1)
            if f == 'thumb': at = {'proximal': 0, 'distal': 1}.get(part, -1)
            now[k] = (now[up][0] @ L @ (rx(-a[at]) if at >= 0 else np.eye(4)) @ (ry(bend.get('fan', {}).get(f, 0)) if at == 0 else np.eye(4)), grow)
        M[i] = now[k][0] @ now[k][1] @ inv[i]
    G = G / G.sum(1, keepdims=True); X = np.einsum('nk,nkab,nb->na', G, M[J.astype(int)], np.c_[V, np.ones(len(V))])[:, :3]; return X * size, U, I, {k: q[0][:3, 3] * size for k, q in now.items()}
def lids(mat, r=.0131):                                                            # what is round the eye: a ball with an almond cut out of it
    v, f = [], []; N, K = 64, 40
    for i in range(K + 1):
        for k in range(N): a, h = 2 * math.pi * k / N, math.pi * i / K; v.append((r * math.sin(h) * math.sin(a), -r * math.sin(h) * math.cos(a), r * math.cos(h)))
    for i in range(K):
        for k in range(N):
            q = [i * N + k, i * N + (k + 1) % N, (i + 1) * N + (k + 1) % N, (i + 1) * N + k]; x, y, z = (sum(v[t][w] for t in q) / 4 for w in range(3)); w = 1 - (x / .0118) ** 2
            if not (y < 0 and w > 0 and -.0048 * w < z < .0040 * w): f.append(q)
    return thing('lids', v, f, mat)
if WHAT != 'shut':
    m, n, l, b = new('skin'); a = tex(n, f'{ART}/hand_a.png'); h = n.new('ShaderNodeHueSaturation'); h.inputs['Saturation'].default_value = .42; h.inputs['Value'].default_value = .95; l.new(a.outputs[0], h.inputs['Color']); o = n.new('ShaderNodeTexCoord').outputs['Object']; c = mix(n, l, 1., h.outputs[0], (.80, .92, .84, 1), 'MULTIPLY'); l.new(mix(n, l, ramp(n, l, noise(n, l, 34., 8, .7, o), .55, .72), c, (.075, .055, .035, 1)), b.inputs['Base Color'])
    t = tex(n, f'{ART}/hand_n.png', False); k = n.new('ShaderNodeNormalMap'); k.inputs[0].default_value = 1.6; l.new(t.outputs[0], k.inputs[1]); l.new(k.outputs[0], b.inputs['Normal']); b.inputs['Roughness'].default_value = .52; b.inputs['Subsurface Weight'].default_value = .12; b.inputs['Subsurface Radius'].default_value = (.010, .004, .002)
    R = .0125; X, U, I, at = hand(1.50, {'index': (6, 84, 10), 'middle': (2, 86, 12), 'ring': (4, 86, 12), 'pinky': (8, 82, 14), 'thumb': (10, 20), 'fan': {'index': 3, 'pinky': -4}}, 1.55)
    pip = at['middle-finger-phalanx-intermediate']; X = X - pip                    # so its middle knuckle lies on the door's corner
    X = np.c_[X[:, 1], X[:, 2], -X[:, 0]]                                          # a left hand, thumb up, the back of it to the hinge's far side: (x, y, z) -> (y, z, x), and mirrored
    X = X + np.array([WD / 2 + R * .4, -T - .012 - R, .53]); o = thing('hand', X, I, m); u = o.data.uv_layers.new(name='UVMap').data
    for q in o.data.polygons:
        for i in q.loop_indices: u[i].uv = (U[o.data.loops[i].vertex_index][0], 1 - U[o.data.loops[i].vertex_index][1])
    o.matrix_world = DOOR; s = -pip; wrist = DOOR @ Vector((s[1] + WD / 2 + R * .4, s[2] - T - .012 - R, .53 - s[0]))
    cloth = plain('cloth', (.0035, .0032, .003), 1., Specular_IOR_Level=.05); hx_, hy_, hz_ = .018, .120, 1.045
    sh = Vector((hx_ + .15, hy_ + .06, hz_ - .26)); elbow = (wrist + sh) / 2 + Vector((.06, .02, -.10)); start = wrist + (wrist - elbow).normalized() * .012
    rod(start, elbow, .047, cloth, 32, .054); rod(elbow, sh, .054, cloth, 32, .070); bpy.ops.mesh.primitive_uv_sphere_add(radius=.055, location=elbow); bpy.context.object.data.materials.append(cloth)
    body = lathe('body', [(0, 0), (.15, 0), (.17, .30), (.185, .50), (.165, .60), (.10, .665), (.052, .70), (.048, .80), (0, .81)], cloth, 40); body.matrix_world = Matrix.Translation((hx_, hy_ + .06, UP + .06)) @ Matrix.Scale(.62, 4, (0, 1, 0))
    m, n, l, b = new('face'); l.new(mix(n, l, 1., tex(n, f'{ART}/pell_head_a.png').outputs[0], (.016, .0145, .014, 1), 'MULTIPLY'), b.inputs['Base Color']); t = tex(n, f'{ART}/pell_head_n.png', False); k = n.new('ShaderNodeNormalMap'); l.new(t.outputs[0], k.inputs[1]); l.new(k.outputs[0], b.inputs['Normal']); b.inputs['Roughness'].default_value = .6; b.inputs['Specular IOR Level'].default_value = .18
    HEAD = Matrix.Translation((hx_, hy_, hz_)) @ Matrix.Rotation(math.radians(14), 4, 'Y') @ Matrix.Rotation(math.radians(14), 4, 'Z') @ Matrix.Rotation(math.radians(6), 4, 'X') @ Matrix.Scale(1.22, 4); head = model('pell_head', m); head.matrix_world = HEAD
    e, n, l, b = new('eye'); o = n.new('ShaderNodeTexCoord').outputs['Object']; q = n.new('ShaderNodeVectorMath'); q.operation = 'DISTANCE'; l.new(o, q.inputs[0]); q.inputs[1].default_value = (0, -.0122, 0); c = ramp(n, l, q.outputs['Value'], .0052, .0062, (.004, .003, .002, 1), (.55, .46, .34, 1)); l.new(c, b.inputs['Base Color']); l.new(c, b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = .40; b.inputs['Roughness'].default_value = .05
    for sx in (-1, 1): bpy.ops.mesh.primitive_uv_sphere_add(radius=.0122, segments=48, ring_count=32); o = bpy.context.object; o.data.materials.append(e); p = HEAD @ Vector((sx * .0315, -.0745, .008)); lid = lids(m); lid.matrix_world = Matrix.Translation(p) @ HEAD.to_quaternion().to_matrix().to_4x4() @ Matrix.Scale(1.22, 4); o.matrix_world = Matrix.Translation(p) @ (Vector(EYE) - p).to_track_quat('-Y', 'Z').to_matrix().to_4x4() @ Matrix.Scale(1.22, 4)

# ---------------------------------------------------------------- the room
m, n, l, b = new('floor'); o = n.new('ShaderNodeTexCoord').outputs['Object']; ck = n.new('ShaderNodeTexChecker'); ck.inputs['Scale'].default_value = 1 / .30; mp = n.new('ShaderNodeMapping'); mp.inputs['Location'].default_value = (.05, .11, .5); l.new(o, mp.inputs[0]); l.new(mp.outputs[0], ck.inputs[0]); ck.inputs[1].default_value = (.30, .28, .23, 1); ck.inputs[2].default_value = (.035, .030, .028, 1)
br = n.new('ShaderNodeTexBrick'); br.offset = 0.; br.inputs['Scale'].default_value = 1.; br.inputs['Brick Width'].default_value = br.inputs['Row Height'].default_value = .30; br.inputs['Mortar Size'].default_value = .003; br.inputs['Color1'].default_value = br.inputs['Color2'].default_value = (1, 1, 1, 1); br.inputs['Mortar'].default_value = (0, 0, 0, 1); l.new(mp.outputs[0], br.inputs[0])
g = ramp(n, l, noise(n, l, 5., 10, .66, o), .40, .72); c = mix(n, l, g, ck.outputs[0], (.05, .038, .026, 1)); l.new(mix(n, l, br.outputs[0], (.008, .007, .006, 1), c), b.inputs['Base Color']); l.new(mix(n, l, g, (.20, .20, .20, 1), (.60, .60, .60, 1)), b.inputs['Roughness']); u = n.new('ShaderNodeBump'); u.inputs['Strength'].default_value = .35; u.inputs['Distance'].default_value = .004; l.new(br.outputs[0], u.inputs['Height']); l.new(u.outputs[0], b.inputs['Normal'])
thing('floor', [(-6, -5, 0), (6, -5, 0), (6, 3, 0), (-6, 3, 0)], [(0, 1, 2, 3)], m); FLOOR = bpy.data.objects['floor']
if ICON:
    m, n, l, b = new('wall'); a = tex(n, f'{ART}/skin_plaster_a.png'); mp = n.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = (.5, .5, .5); l.new(n.new('ShaderNodeTexCoord').outputs['UV'], mp.inputs[0]); l.new(mp.outputs[0], a.inputs[0]); l.new(mix(n, l, 1., a.outputs[0], (.30, .42, .40, 1), 'MULTIPLY'), b.inputs['Base Color']); b.inputs['Roughness'].default_value = .8
    thing('wall', [(-6, .95, 0), (6, .95, 0), (6, .95, 5), (-6, .95, 5)], [(0, 1, 2, 3)], m, uv=lambda v, _: (v.x, v.z)); thing('skirting', [(x, y, z) for x in (-6, 6) for y in (.92, .95) for z in (0, .13)], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], plain('board', (.05, .06, .055), .5), smooth=False, bevel=.006)

# ---------------------------------------------------------------- the light in it, and next to none anywhere else
if WHAT == 'shut':                                                                 # what gets out through the seal
    e, n, l, b = new('seam'); n.remove(b); q = n.new('ShaderNodeEmission'); q.inputs[0].default_value = (1., .40, .085, 1); q.inputs[1].default_value = 26.; l.new(q.outputs[0], n['Material Output'].inputs[0])
    shell('seam', [(.0055, -.0100), (.0055, .0045)], e, cap=False).matrix_world = Matrix.Translation((0, 0, UP)); area('cold', (-2.2, -3.2, 2.6), (0, 0, .8), 1.2, 7, (.62, .80, 1.))
else:
    warm = (1., .47, .135)
    e, n, l, b = new('bulb'); n.remove(b); q = n.new('ShaderNodeEmission'); q.inputs[0].default_value = (1., .62, .26, 1); q.inputs[1].default_value = 34.; l.new(q.outputs[0], n['Material Output'].inputs[0]); bpy.ops.mesh.primitive_uv_sphere_add(radius=.026, location=(.20, DP - .15, UP + 1.29)); bpy.context.object.data.materials.append(e)
    o = area('deep', (0, DP - .12, UP + .70), (.35, -3, .3), .5, 62, warm); o.data.shape = 'RECTANGLE'; o.data.size = .56; o.data.size_y = 1.15; o.visible_camera = False; o.visible_glossy = False
    area('high', (.05, .30, UP + 1.34), (.05, .30, 0), .3, 4.5, warm).visible_camera = False
    o = area('spill', (.20, -.03, UP + .62), (1.0, -2.6, .0), .2, 26, warm); o.data.shape = 'RECTANGLE'; o.data.size = .16; o.data.size_y = 1.0; o.visible_camera = o.visible_glossy = False
    area('cold', (-1.9, -3.4, 2.1), (-.1, -.2, .75), 2.2, 52 if ICON else 44, (.70, .86, 1.)); area('rim', (-2.6, .8, 1.9), (-.3, 0, .9), .7, 14, (.45, .70, 1.)).visible_camera = False
    area('look', (1.0, -2.2, 1.3), (.06, .1, 1.0), .25, .9, (1., .78, .58))
if not ICON:                                                                       # out of the black: only what the fridge itself lights can be seen of the floor
    c = bpy.data.collections.new('off the floor'); [c.objects.link(q) for q in sc.objects if q.type == 'MESH' and q != FLOOR]
    for q in sc.objects:
        if q.type == 'LIGHT' and q.name.startswith(('cold', 'rim')): q.light_linking.receiver_collection = c
wd = bpy.data.worlds.new('w'); sc.world = wd; wd.use_nodes = True; wd.node_tree.nodes['Background'].inputs[0].default_value = (.010, .016, .020, 1) if ICON else (0, 0, 0, 1); wd.node_tree.nodes['Background'].inputs[1].default_value = .5
H = W if ICON else round(W * .625); cam = bpy.data.cameras.new('c'); cam.lens = 74 if ICON else 26.5; cam.shift_y = 0 if ICON else -.075; cam.sensor_width = 36; o = bpy.data.objects.new('c', cam); o.location = EYE; aim = Vector((-.06, -.12, .80) if ICON else (.02, -.12, .80)); o.rotation_euler = (aim - o.location).to_track_quat('-Z', 'Y').to_euler(); sc.collection.objects.link(o); sc.camera = o
r = sc.render; r.engine = 'CYCLES'; r.resolution_x, r.resolution_y = W, H; cy = sc.cycles; cy.samples = SPP; cy.use_denoising = True; cy.denoiser = 'OPENIMAGEDENOISE'; cy.max_bounces = 8; cy.sample_clamp_indirect = 5.; cy.caustics_refractive = cy.caustics_reflective = False
sc.view_settings.view_transform = 'Standard'; r.image_settings.file_format = 'OPEN_EXR'; r.image_settings.color_depth = '16'; r.filepath = f'{TMP}/shot.exr'; bpy.ops.render.render(write_still=True)
im = bpy.data.images.load(f'{TMP}/shot.exr'); q = np.zeros(W * H * 4, np.float32); im.pixels.foreach_get(q); q = q.reshape(H, W, 4)[::-1, :, :3].astype(float); s = W / 1024
bright = np.minimum(np.maximum(q - .75, 0), 6); q = q + sum(np.dstack([ndimage.gaussian_filter(bright[..., i], g * s) for i in range(3)]) * k for g, k in ((4, .16), (16, .16), (54, .15), (130, .10)))
q = q * 1.15; q = q * (1 + q / 12.) / (1 + q * .55) * 1.12; q = np.where(q <= .0031308, q * 12.92, 1.055 * np.clip(q, 1e-9, None) ** (1 / 2.4) - .055)
if not ICON: y = np.mgrid[0:H, 0:W][0] / H; q = np.maximum(q - .035 * np.clip((y - .60) / .15, 0, 1)[..., None], 0) * (1 - .74 * np.clip((y - .66) / .12, 0, 1))[..., None]
Image.fromarray((np.clip(q, 0, 1) * 255 + .5).astype(np.uint8)).filter(ImageFilter.UnsharpMask(1.0 * s, 40, 1)).save(OUT); print('studio', WHAT, OUT)
