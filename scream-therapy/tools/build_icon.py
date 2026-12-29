#!/usr/bin/env python3
"""The app's icon: one window with something somebody cannot stand behind every pane, and the title pasted across it.
A real little scene, drawn with Cycles. Needs Blender as a module, and so an environment of its own:
  uv venv v && uv pip install --python v/bin/python bpy pillow scipy && v/bin/python tools/build_icon.py [size] [samples] [where to]
It writes icon.png at 512, unless there are fewer than 100 samples: then it is only a look. One picture unit is half the icon: x to the right, z up, and the room is at y < 0."""
import math, os, sys, tempfile
import bpy, bmesh
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage
HERE = os.path.dirname(os.path.abspath(__file__)); ART = os.path.join(HERE, '..', 'art'); TMP = tempfile.mkdtemp()
SIZE = int(sys.argv[1]) if len(sys.argv) > 1 else 1024; SPP = int(sys.argv[2]) if len(sys.argv) > 2 else 224; OUT = sys.argv[3] if len(sys.argv) > 3 else ''
rnd = np.random.default_rng(11)
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
P = lambda x, y, z=0.: Vector(((x - 512) / 512, z, (512 - y) / 512))              # a place in the 1024 picture, z towards the sky

# ---------------------------------------------------------------- materials
def new(name):
    m = bpy.data.materials.new(name); m.use_nodes = True; n = m.node_tree.nodes; return m, n, m.node_tree.links, n['Principled BSDF']
def tex(n, path, colour=True, ext='REPEAT'):
    t = n.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(os.path.abspath(path), check_existing=True); t.extension = ext
    if not colour: t.image.colorspace_settings.name = 'Non-Color'
    return t
def plain(name, c, rough=.5, metal=0., **more):
    m, n, l, b = new(name); b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Roughness'].default_value = rough; b.inputs['Metallic'].default_value = metal
    for k, v in more.items(): b.inputs[k.replace('_', ' ')].default_value = v
    return m
def ramp(n, l, src, lo, hi, a=(0, 0, 0, 1), b=(1, 1, 1, 1)):
    r = n.new('ShaderNodeValToRGB'); e = r.color_ramp.elements; e[0].position, e[1].position = lo, hi; e[0].color, e[1].color = a, b; l.new(src, r.inputs[0]); return r.outputs[0]
def noise(n, l, scale, detail=8., rough=.6, vec=None):
    t = n.new('ShaderNodeTexNoise'); t.inputs['Scale'].default_value = scale; t.inputs['Detail'].default_value = detail; t.inputs['Roughness'].default_value = rough
    if vec: l.new(vec, t.inputs['Vector'])
    return t.outputs['Fac']
def mix(n, l, f, a, b, how='MIX'):
    m = n.new('ShaderNodeMix'); m.data_type = 'RGBA'; m.blend_type = how
    for k, v in ((0, f), (6, a), (7, b)):
        if hasattr(v, 'links') or isinstance(v, bpy.types.NodeSocket): l.new(v, m.inputs[k])
        else: m.inputs[k].default_value = v
    return m.outputs[2]
def baked(name, lift=1., normal=1., only_a=False, rough=.5):
    """name_a, name_n, name_r out of art/: colour, relief, and how rough (green) and how metal (blue) it is."""
    m, n, l, b = new(name); a = tex(n, f'{ART}/{name}_a.png')
    if lift != 1.: g = n.new('ShaderNodeGamma'); g.inputs[1].default_value = lift; l.new(a.outputs[0], g.inputs[0]); l.new(g.outputs[0], b.inputs['Base Color'])
    else: l.new(a.outputs[0], b.inputs['Base Color'])
    if only_a: b.inputs['Roughness'].default_value = rough; return m
    t = tex(n, f'{ART}/{name}_n.png', False); k = n.new('ShaderNodeNormalMap'); k.inputs[0].default_value = normal; l.new(t.outputs[0], k.inputs[1]); l.new(k.outputs[0], b.inputs['Normal'])
    r = tex(n, f'{ART}/{name}_r.png', False); s = n.new('ShaderNodeSeparateColor'); l.new(r.outputs[0], s.inputs[0]); l.new(s.outputs[1], b.inputs['Roughness']); l.new(s.outputs[2], b.inputs['Metallic']); return m
def thing(name, verts, faces, mat, smooth=True, uv=None, bevel=0., seg=3):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in verts], [], [tuple(f) for f in faces]); me.validate(); g = bmesh.new(); g.from_mesh(me); bmesh.ops.recalc_face_normals(g, faces=g.faces); g.to_mesh(me); g.free(); o = bpy.data.objects.new(name, me); sc.collection.objects.link(o); me.materials.append(mat)
    for q in me.polygons: q.use_smooth = smooth
    if uv is not None:
        u = me.uv_layers.new(name='UVMap').data
        for q in me.polygons:
            for i in q.loop_indices: u[i].uv = uv(me.vertices[me.loops[i].vertex_index].co, q.normal)
    if bevel: b = o.modifiers.new('b', 'BEVEL'); b.width = bevel; b.segments = seg; b.limit_method = 'ANGLE'
    return o
def lathe(name, prof, mat, n=64):
    """prof: (radius, along). It turns about its own z."""
    v, f = [], []
    for r, h in prof: v += [(r * math.cos(a), r * math.sin(a), h) for a in np.arange(n) / n * 2 * math.pi]
    for i in range(len(prof) - 1): f += [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for k in range(n)]
    return thing(name, v, f, mat)
def rod(a, b, r, mat, n=12, r1=None):
    a, b = Vector(a), Vector(b); L = (b - a).length; o = lathe('bar', [(0, 0), (r, 0), (r if r1 is None else r1, L), (0, L)], mat, n); o.matrix_world = Matrix.Translation(a) @ (b - a).to_track_quat('Z', 'Y').to_matrix().to_4x4(); return o
def model(name, mat):
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(f'{ART}/{name}.glb')); o = [q for q in bpy.context.selected_objects if q.type == 'MESH'][0]; o.data.materials.clear(); o.data.materials.append(mat); o.data.transform(o.matrix_world); o.matrix_world = Matrix(); o.parent = None
    return o                                                                      # the importer turns y up into z up: (x, y, z) has become (x, -z, y)

# ---------------------------------------------------------------- what is outside
def fbm(n, k, o=7, seed=0):
    r = np.random.default_rng(seed); s = np.zeros((n, n))
    for i in range(o): m = min(k * 2 ** i, n); s += np.asarray(Image.fromarray(r.random((m + 2, m + 2)).astype(np.float32)).resize((n, n), Image.BICUBIC, box=(.5, .5, m + .5, m + .5)), float) * .5 ** i
    return (s - s.min()) / (s.max() - s.min())
n = 2048; y, x = np.mgrid[0:n, 0:n] / n; a, b = fbm(n, 3, 8, 3), fbm(n, 5, 8, 9); wx = np.clip(np.stack([(y + .10 * a) * n, (x + .16 * b) * n]), 0, n - 1); c = ndimage.map_coordinates(fbm(n, 4, 8, 21), wx, order=1, mode='mirror')
d = np.hypot((x - .217) * 1.0, (y - .204)); moon = np.clip((.036 - d) / .0012, 0, 1); crater = np.clip(1.06 - .62 * np.clip((fbm(n, 34, 5, 5) - .46) * 3.2, 0, 1), 0, 1) * (1 - .35 * np.clip(d / .036, 0, 1) ** 4); veil = np.clip((c - .36) * 2.6, 0, 1); glow = np.exp(-(d / .10) ** 1.1) * .50 + np.exp(-(d / .30) ** 1.6) * .20
low = np.exp(-(((x - .5) / .55) ** 2 + ((y - .80) / .17) ** 2)); lamp = np.exp(-(np.hypot(x - .702, y - .205) / .11) ** 1.3)
sky = (np.array([.006, .013, .024]) + (glow * (.25 + 1.3 * veil))[..., None] * np.array([.30, .44, .50]) + (low * (.12 + 1.15 * veil ** 1.4))[..., None] * np.array([.090, .150, .176]) + (veil ** 1.6 * .30)[..., None] * np.array([.06, .10, .13])
       + (lamp * (.2 + .9 * veil))[..., None] * np.array([.36, .024, .016]) + (moon * crater * (1 - .40 * veil))[..., None] * np.array([.80, .81, .74]))
trees = np.zeros((n, n)); r = np.random.default_rng(4); h = .822 + .018 * np.interp(np.arange(n), np.arange(0, n + 64, 64), r.random(n // 64 + 1))
for i in range(190):                                                               # a line of spruces a long way off
    cx = r.random(); top = np.interp(cx * n, np.arange(n), h) - r.uniform(.010, .040); w = r.uniform(.006, .011); q = np.s_[int(top * n):, max(int((cx - w) * n) - 2, 0):int((cx + w) * n) + 2]; X, Y = x[q], y[q]; k = np.clip((Y - top) / .06, 0, 1); trees[q] = np.maximum(trees[q], np.clip((w * k * (.62 + .38 * np.abs(np.sin((Y - top) * 420 + i))) - np.abs(X - cx)) * n / 2, 0, 1))
trees = np.maximum(trees, (y > h[None, :]) * 1.); sky = sky * (1 - .80 * trees[..., None]) + trees[..., None] * np.array([.010, .017, .022])
img = bpy.data.images.new('sky', n, n, float_buffer=True); img.colorspace_settings.name = 'Non-Color'; img.pixels.foreach_set(np.dstack([sky[::-1], np.ones((n, n))]).astype(np.float32).ravel()); img.pack()
m, nn, l, b = new('sky'); nn.remove(b); t = nn.new('ShaderNodeTexImage'); t.image = img; e = nn.new('ShaderNodeEmission'); l.new(t.outputs[0], e.inputs[0]); e.inputs[1].default_value = 1.; l.new(e.outputs[0], nn['Material Output'].inputs[0])
thing('sky', [(-1.25, 1.6, -1.25), (1.25, 1.6, -1.25), (1.25, 1.6, 1.25), (-1.25, 1.6, 1.25)], [(0, 1, 2, 3)], m, uv=lambda v, _: ((v.x / 1.25 + 1) / 2, (v.z / 1.25 + 1) / 2))

# ---------------------------------------------------------------- the window
F, B, M = 72, 22, 512                                                              # rails, half the bars, the middle
planks = Image.open(f'{ART}/planks_a.png').convert('RGB'); plank_n = Image.open(f'{ART}/planks_n.png').convert('RGB')
def board(k, name):
    """One board out of the planks, so that no two parts of the frame are alike."""
    w = 1024 // 8; box = (k * w + 7, 0, (k + 1) * w - 7, 1024); A = planks.crop(box).resize((512, 4096), Image.LANCZOS); q = np.asarray(A, float); q = np.clip((q / q.mean() - 1) * 1.55 + 1, .12, 3) * 56; g = fbm(1024, 6, 6, 40 + k); g = np.asarray(Image.fromarray((g * 255).astype(np.uint8)).resize((512, 4096), Image.BICUBIC), float) / 255
    r = np.random.default_rng(k); streak = lambda a, w: np.asarray(Image.fromarray(r.normal(size=(a, w)).astype(np.float32)).resize((512, 4096), Image.BICUBIC), float); fine = .17 * streak(26, 46) + .17 * streak(40, 110) + .10 * streak(90, 256); q = q * np.clip(1 + fine[..., None], .25, 2) * (.72 + .5 * g[..., None]) * np.array([1.16, .92, .70])
    Image.fromarray(np.clip(q, 0, 255).astype(np.uint8)).save(f'{TMP}/b{k}.png')
    m, n, l, b = new(name); a = tex(n, f'{TMP}/b{k}.png', ext='MIRROR'); worn = noise(n, l, 9., 10., .7); geo = n.new('ShaderNodeNewGeometry'); edge = ramp(n, l, geo.outputs['Pointiness'], .52, .60)
    c = mix(n, l, edge, a.outputs[0], (.30, .20, .11, 1)); dirt = ramp(n, l, worn, .40, .66); ao = n.new('ShaderNodeAmbientOcclusion'); ao.inputs['Distance'].default_value = .09; c = mix(n, l, .85, c, ramp(n, l, ao.outputs[1], .25, .95, (.10, .08, .07, 1)), 'MULTIPLY'); l.new(c, b.inputs['Base Color'])
    l.new(ramp(n, l, dirt, 0, 1, (.42, .42, .42, 1), (.80, .80, .80, 1)), b.inputs['Roughness']); bw = n.new('ShaderNodeRGBToBW'); l.new(a.outputs[0], bw.inputs[0]); u = n.new('ShaderNodeBump'); u.inputs['Strength'].default_value = .8; u.inputs['Distance'].default_value = .012; l.new(bw.outputs[0], u.inputs['Height']); l.new(u.outputs[0], b.inputs['Normal']); return m
def beam(x0, y0, x1, y1, y_front, y_back, k, across, bevel=.012, shift=0.):
    a, b = P(x0, y1), P(x1, y0); v = [(X, Y, Z) for Y in (y_front, y_back) for X, Z in ((a.x, a.z), (b.x, a.z), (b.x, b.z), (a.x, b.z))]
    def uv(q, nrm):
        along, over = (q.x, q.z) if across else (q.z, q.x); lo, hi = (a.z, b.z) if across else (a.x, b.x); o = (over - lo) / (hi - lo) if abs(nrm.y) > .5 else (q.y - y_front) / .14; return (o, along * .5 + .5 + shift)
    return thing('beam', v, [(0, 1, 2, 3), (5, 4, 7, 6), (4, 5, 1, 0), (3, 2, 6, 7), (1, 5, 6, 2), (4, 0, 3, 7)], board(k, f'board{k}'), uv=uv, bevel=bevel, smooth=True)
beam(-30, -30, F, 1054, -.060, .10, 0, False); beam(1024 - F, -30, 1054, 1054, -.060, .10, 5, False, shift=.31)
beam(F - 3, -30, 1027 - F, F, -.052, .10, 2, True); beam(F - 3, 1024 - F, 1027 - F, 1054, -.052, .10, 6, True, shift=.2)
beam(M - B, F - 3, M + B, 1027 - F, -.022, .07, 3, False, .010); beam(F - 3, M - B, 1027 - F, M + B, -.018, .07, 4, True, .010)
putty = plain('putty', (.30, .285, .245), .85); panes = [(F, F, M - B, M - B), (M + B, F, 1024 - F, M - B), (F, M + B, M - B, 1024 - F), (M + B, M + B, 1024 - F, 1024 - F)]
for x0, y0, x1, y1 in panes:                                                       # a bead of old putty all round the glass
    q = [P(x0, y0), P(x1, y0), P(x1, y1), P(x0, y1)]; mid = P((x0 + x1) / 2, (y0 + y1) / 2); v = []
    for p in q: d = Vector((math.copysign(1, mid.x - p.x), 0, math.copysign(1, mid.z - p.z))); v += [p + Vector((0, -.012, 0)), p + d * .017 + Vector((0, .032, 0)), p + Vector((0, .034, 0))]
    o = thing('putty', v, [(i * 3 + j, ((i + 1) % 4) * 3 + j, ((i + 1) % 4) * 3 + j + 1, i * 3 + j + 1) for i in range(4) for j in range(2)], putty, smooth=False); s = o.modifiers.new('s', 'SUBSURF'); s.subdivision_type = 'SIMPLE'; s.levels = s.render_levels = 6; tx = bpy.data.textures.new('c', 'CLOUDS'); tx.noise_scale = .035; w = o.modifiers.new('d', 'DISPLACE'); w.texture = tx; w.strength = .012; w.texture_coords = 'GLOBAL'
rust = plain('rust', (.060, .036, .024), .62, .75); steel = plain('steel', (.62, .63, .62), .22, 1.)
def screw(x, y, front, turn):                                                      # a slotted screw, sunk a little
    r = .0135; o = lathe('screw', [(0, -.004), (r * .7, -.0035), (r, -.0005), (r, .006)], rust, 28); o.matrix_world = Matrix.Translation(P(x, y, front)) @ Matrix.Rotation(-math.pi / 2, 4, 'X')
    s = thing('slot', [(sx * r * .86, sy * .0060, sz * .0022) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], plain('slot', (.004, .003, .003), 1.), smooth=False); s.matrix_world = Matrix.Translation(P(x, y, front - .0005)) @ Matrix.Rotation(turn, 4, 'Y')
for x, y, t in ((36, 44, .4), (988, 40, 1.3), (36, 984, 2.2), (988, 986, .9)): screw(x, y, -.0600, t)
for x, y, t in ((270, 34, .2), (742, 35, 1.9), (268, 990, 1.1), (756, 989, 2.6)): screw(x, y, -.0520, t)
# the glass: nearly nothing, but dusty towards the edges, and with rain on it
for i, (x0, y0, x1, y1) in enumerate(panes):
    m, n, l, b = new('pane'); n.remove(b); co = n.new('ShaderNodeTexCoord'); se = n.new('ShaderNodeSeparateXYZ'); l.new(co.outputs['UV'], se.inputs[0])
    def math_(op, a, b=None):
        q = n.new('ShaderNodeMath'); q.operation = op
        for k, v in enumerate((a, b)):
            if v is None: continue
            if isinstance(v, bpy.types.NodeSocket): l.new(v, q.inputs[k])
            else: q.inputs[k].default_value = v
        return q.outputs[0]
    ex = math_('ABSOLUTE', math_('SUBTRACT', se.outputs[0], .5)); ez = math_('ABSOLUTE', math_('SUBTRACT', se.outputs[1], .5)); far = math_('MAXIMUM', ex, ez); f = math_('MULTIPLY', ramp(n, l, far, .36, .50), math_('ADD', noise(n, l, 14., 9.), -.22)); f = math_('ADD', math_('MULTIPLY', f, .62), .012)
    tr = n.new('ShaderNodeBsdfTransparent'); du = n.new('ShaderNodeBsdfDiffuse'); du.inputs[0].default_value = (.42, .43, .40, 1); g = n.new('ShaderNodeBsdfGlossy'); g.inputs['Roughness'].default_value = .04; fr = n.new('ShaderNodeFresnel'); fr.inputs[0].default_value = 1.45
    m1 = n.new('ShaderNodeMixShader'); l.new(f, m1.inputs[0]); l.new(tr.outputs[0], m1.inputs[1]); l.new(du.outputs[0], m1.inputs[2]); m2 = n.new('ShaderNodeMixShader'); l.new(fr.outputs[0], m2.inputs[0]); l.new(m1.outputs[0], m2.inputs[1]); l.new(g.outputs[0], m2.inputs[2]); l.new(m2.outputs[0], n['Material Output'].inputs[0])
    a, c = P(x0, y1, .034), P(x1, y0, .034); thing('pane', [a, (c.x, a.y, a.z), c, (a.x, a.y, c.z)], [(0, 1, 2, 3)], m, uv=lambda v, _: ((v.x - a.x) / (c.x - a.x), (v.z - a.z) / (c.z - a.z)))
water, n, l, b = new('water'); n.remove(b); g = n.new('ShaderNodeBsdfRefraction'); g.inputs['IOR'].default_value = 1.33; g.inputs['Roughness'].default_value = 0.; k = n.new('ShaderNodeBsdfGlossy'); k.inputs['Roughness'].default_value = .12; k.inputs[0].default_value = (.35, .35, .35, 1); fr = n.new('ShaderNodeFresnel'); fr.inputs[0].default_value = 1.33; mx = n.new('ShaderNodeMixShader'); l.new(fr.outputs[0], mx.inputs[0]); l.new(g.outputs[0], mx.inputs[1]); l.new(k.outputs[0], mx.inputs[2]); l.new(mx.outputs[0], n['Material Output'].inputs[0])
def bead(x, y, r, tall=1.):
    v, f = [], []; K, N = 6, 14
    for k in range(K): t = k / K * math.pi / 2; v += [(math.cos(t) * math.cos(a) * r, -math.sin(t) * r * .55, math.cos(t) * math.sin(a) * r * (tall if math.sin(a) > 0 else 1.)) for a in np.arange(N) / N * 2 * math.pi]
    v.append((0, -r * .55, 0)); f = [(k * N + i, (k + 1) * N + i, (k + 1) * N + (i + 1) % N, k * N + (i + 1) % N) for k in range(K - 1) for i in range(N)] + [((K - 1) * N + i, K * N, (K - 1) * N + (i + 1) % N) for i in range(N)] + [tuple(range(N))]
    o = thing('bead', v, f, water); o.location = P(x, y, .0335)
for i in range(110):
    q = panes[rnd.integers(4)]; r = .0030 + .0075 * rnd.random() ** 2.6; x, y = rnd.uniform(q[0] + 14, q[2] - 14), rnd.uniform(q[1] + 14, q[3] - 14); bead(x, y, r, rnd.uniform(1., 1.5) if r > .005 else 1.)

# ---------------------------------------------------------------- one: a crow on the edge of the sign
crow = model('crow_hi', baked('crow_hi', .80, 1.2)); k = 1.62; crow.matrix_world = Matrix.Translation(P(300, 318, .20)) @ Matrix.Rotation(math.radians(6), 4, 'Y') @ Matrix.Rotation(math.radians(-72), 4, 'Z') @ Matrix.Scale(k, 4)

# ---------------------------------------------------------------- two: the mast and its red lamp
cx, top = 770, 160; red, white = plain('red', (.36, .030, .020), .5, .2), plain('white', (.52, .50, .45), .55, .2)
def at(px, py, d): return P(px, py, .50 + d)
for s in (-1, 1):
    for d in (-.05, .05):
        for i in range(8): y0, y1 = top + i * 30, top + i * 30 + 30; w0, w1 = 22 + .22 * (y0 - top), 22 + .22 * (y1 - top); rod(at(cx + s * w0, y0, d * (1 + .006 * (y0 - top))), at(cx + s * w1, y1, d * (1 + .006 * (y1 - top))), .0085, red if i % 4 < 2 else white)
for i in range(8):
    y0, y1 = top + i * 30, top + i * 30 + 30; w0, w1 = 22 + .22 * (y0 - top), 22 + .22 * (y1 - top); m = red if i % 4 < 2 else white
    for d in (-.05, .05): e0, e1 = d * (1 + .006 * (y0 - top)), d * (1 + .006 * (y1 - top)); rod(at(cx - w0, y0, e0), at(cx + w1, y1, e1), .0042, m, 8); rod(at(cx + w0, y0, e0), at(cx - w1, y1, e1), .0042, m, 8); rod(at(cx - w0, y0, e0), at(cx + w0, y0, e0), .0050, m, 8)
for s in (-1, 1): rod(at(cx + s * 24, top + 14, 0), at(cx + s * 215, top + 330, .2), .0032, steel, 6)
thing('deck', [tuple(at(cx + sx * 34, top - 2 + sz * 4, sy * .075)) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], rust, smooth=False)
o = lathe('base', [(0, 0), (.044, 0), (.044, .020), (.034, .026), (.034, .040), (0, .040)], rust, 40); o.location = at(cx, top - 6, 0)
m, n, l, b = new('lamp'); b.inputs['Base Color'].default_value = (.9, .02, .01, 1); b.inputs['Emission Color'].default_value = (1., .045, .020, 1); lw = n.new('ShaderNodeLayerWeight'); lw.inputs[0].default_value = .35; l.new(ramp(n, l, lw.outputs[1], .0, .95, (9., 9., 9., 1), (1.6, 1.6, 1.6, 1)), b.inputs['Emission Strength'])
ribs = [(.030 + .0018 * math.sin(i * 1.9), .040 + i * .0032) for i in range(20)]; o = lathe('lamp', ribs + [(.026, .108), (.018, .116), (.008, .120), (0, .121)], m, 48); o.location = at(cx, top - 6, 0)
for i in range(6): a = i / 6 * 2 * math.pi + .3; q = at(cx, top - 6, 0); rod(q + Vector((.040 * math.cos(a), .040 * math.sin(a), .022)), q + Vector((.036 * math.cos(a), .036 * math.sin(a), .116)), .0022, rust, 6)
L = bpy.data.lights.new('red', 'POINT'); L.energy = 1.1; L.color = (1, .06, .03); L.shadow_soft_size = .04; o = bpy.data.objects.new('red', L); o.location = at(cx, top - 40, -.10); sc.collection.objects.link(o)

# ---------------------------------------------------------------- three: a syringe, all of it below the sign
A0, A1 = P(122, 822, .115), P(468, 908, .115); ax = (A1 - A0).normalized(); T = Matrix.Translation(A0) @ ax.to_track_quat('Z', 'Y').to_matrix().to_4x4(); LEN = (A1 - A0).length; R = .068
LOW = ('fluid', 'stopper', 'rod', 'thumb', 'grips', 'ring', 'hub', 'needle', 'marks', 'drop', 'barrel')
def on(o): o.matrix_world = T @ o.matrix_world; return o
glass, n, l, b = new('glass'); n.remove(b); tr = n.new('ShaderNodeBsdfTransparent'); tr.inputs[0].default_value = (.95, .97, .975, 1); g = n.new('ShaderNodeBsdfGlossy'); g.inputs['Roughness'].default_value = .05; lw = n.new('ShaderNodeLayerWeight'); lw.inputs[0].default_value = .5; mx = n.new('ShaderNodeMixShader'); l.new(ramp(n, l, lw.outputs[1], .45, 1., (.030, .030, .030, 1), (.60, .60, .60, 1)), mx.inputs[0]); l.new(tr.outputs[0], mx.inputs[1]); l.new(g.outputs[0], mx.inputs[2]); l.new(mx.outputs[0], n['Material Output'].inputs[0])
u = lambda t: t * LEN; b0, b1 = u(.27), u(.735)
on(lathe('barrel', [(R, b0), (R, b1), (R * .80, b1 + .010), (R * .30, b1 + .018), (R * .30, b1 + .040), (R * .16, b1 + .040), (R * .16, b1 + .012), (R * .74, b1 + .002), (R * .87, b1 - .006), (R * .87, b0), (R, b0)], glass, 96))
grey, n, l, b = new('grey'); f = noise(n, l, 16., 7., .62); c = ramp(n, l, f, .30, .72, (.26, .27, .275, 1), (.66, .675, .675, 1)); l.new(c, b.inputs['Base Color']); b.inputs['Roughness'].default_value = .16; b.inputs['Subsurface Weight'].default_value = .35; b.inputs['Subsurface Radius'].default_value = (.03, .03, .03); b.inputs['Coat Weight'].default_value = .6
f0 = u(.455); q = R * .855; on(lathe('fluid', [(0, f0), (q, f0), (q, b1 - .008), (R * .72, b1), (R * .15, b1 + .008), (0, b1 + .008)], grey, 96))
rubber = plain('rubber', (.014, .014, .015), .55); on(lathe('stopper', [(0, f0 - .058), (q, f0 - .058), (q, f0 - .046), (q * .93, f0 - .043), (q * .93, f0 - .030), (q, f0 - .027), (q, f0 - .012), (q * .93, f0 - .009), (q * .55, f0 + .002), (0, f0 + .006)], rubber, 72))
for a in (0, math.pi / 2):                                                         # the rod of the plunger is a cross
    c_, s_ = math.cos(a), math.sin(a); w, t = R * .50, .0055; on(thing('rod', [((i * w) * c_ - (j * t) * s_, (i * w) * s_ + (j * t) * c_, h) for i in (-1, 1) for j in (-1, 1) for h in (u(.018), f0 - .055)], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], steel, smooth=False, bevel=.0015))
on(lathe('thumb', [(0, 0), (R * 1.02, 0), (R * 1.12, .004), (R * 1.12, .010), (R * 1.02, .014), (0, .014)], steel, 72))
g = on(thing('grips', [(sx * .108, sy * .046, h) for sx in (-1, 1) for sy in (-1, 1) for h in (b0 - .013, b0 + .003)], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], steel, bevel=.007))
on(lathe('ring', [(R * .87, b1 - .016), (R * 1.07, b1 - .016), (R * 1.07, b1 + .002), (R * .84, b1 + .013), (R * .80, b1 + .010)], steel, 72)); on(lathe('ring', [(R * .90, b0), (R * 1.09, b0), (R * 1.09, b0 + .016), (R * .90, b0 + .016)], steel, 72))
on(lathe('hub', [(0, b1 + .012), (R * .42, b1 + .012), (R * .46, b1 + .022), (R * .46, b1 + .042), (R * .30, b1 + .052), (R * .24, b1 + .085), (R * .13, b1 + .096), (0, b1 + .096)], steel, 48))
nd = lathe('needle', [(0, b1 + .09), (.0058, b1 + .09), (.0058, LEN)], steel, 24); me = nd.data
for v in me.vertices:
    if v.co.z > LEN - .001: v.co.z += (v.co.y / .0058) * .013 - .013
on(nd)
# the marks and the numbers, printed on the glass on the side that faces the room
mark = Image.new('L', (1400, 420), 0); d = ImageDraw.Draw(mark)
from PIL import ImageFont
font = ImageFont.truetype(f'{HERE}/fonts/old-standard-tt-700.ttf', 92)
for i in range(21): X = 60 + i * 64; h = 130 if i % 5 == 0 else 74; d.rectangle((X - 5, 20, X + 5, 20 + h), fill=255)
for i in range(1, 5): X = 60 + (i * 5 - 0) * 64; s = str(5 - i); w = d.textlength(s, font); d.text((X - w / 2, 150), s, fill=255, font=font)
mk = np.asarray(mark, float) / 255 * (fbm(1400, 40, 4, 8)[:420] > .20); Image.fromarray((mk * 255).astype(np.uint8)).save(f'{TMP}/marks.png')
m, n, l, b = new('marks'); t = tex(n, f'{TMP}/marks.png', False, 'CLIP'); b.inputs['Base Color'].default_value = (.010, .010, .012, 1); b.inputs['Roughness'].default_value = .5; l.new(t.outputs[0], b.inputs['Alpha'])
v, f, N = [], [], 24; toward = (T.inverted().to_3x3() @ Vector((0, -1, 0))).normalized(); up = (T.inverted().to_3x3() @ Vector((0, 0, 1))); up = (up - Vector((0, 0, 1)) * up.z).normalized()
for h in (u(.44), b1 - .020): v += [toward * math.cos(a) * R * 1.012 + up * math.sin(a) * R * 1.012 + Vector((0, 0, h)) for a in np.linspace(math.radians(58), math.radians(-6), N)]
o = thing('marks', v, [(i, i + 1, N + i + 1, N + i) for i in range(N - 1)], m); uvl = o.data.uv_layers.new(name='UVMap').data
for p in o.data.polygons:
    for i in p.loop_indices: k = o.data.loops[i].vertex_index; uvl[i].uv = ((k >= N) * 1., 1 - (k % N) / (N - 1))
on(o)
def drip(p, r, mat, tail=2.1):                                                     # a drop with its tail
    pr = [(0, r * tail)] + [(r * math.sin(t) * (1 - .0) * (math.sin(t / 2) ** .9 if t < math.pi / 2 * 1.2 else 1.), r * math.cos(t) * (tail if t < math.pi / 2 else 1.)) for t in np.linspace(.10, math.pi, 26)]
    o = lathe('drop', pr[::-1], mat, 40); o.location = p; return o
wet, n, l, b = new('wet'); b.inputs['Base Color'].default_value = (.42, .435, .44, 1); b.inputs['Roughness'].default_value = .10; b.inputs['Coat Weight'].default_value = 1.
drip(A1 + Vector((-.004, 0, -.040)), .0175, wet)

# ---------------------------------------------------------------- four: a cockroach on the glass
m = baked('skin_roach', .92, only_a=True, rough=.24); b = m.node_tree.nodes['Principled BSDF']; b.inputs['Coat Weight'].default_value = .5; b.inputs['Coat Roughness'].default_value = .12
roach = model('bug_roach_hi', m); roach.matrix_world = Matrix.Translation(P(748, 858, .030)) @ Matrix.Rotation(math.radians(-38), 4, 'Y') @ Matrix.Rotation(math.radians(90), 4, 'X') @ Matrix.Scale(4.7, 4)

# ---------------------------------------------------------------- the sign
t = Image.open(f'{ART}/title_a.png').convert('RGB'); q = np.asarray(t.filter(ImageFilter.GaussianBlur(3)), float); pale = q.max(2) > 118; hole, k = ndimage.label(ndimage.binary_closing(pale, iterations=12)); pale = ndimage.binary_fill_holes(hole == 1 + np.argmax(ndimage.sum(pale, hole, range(1, k + 1)))); pale = ndimage.binary_opening(pale, iterations=5)
al = Image.fromarray((pale * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.5)); X0, Y0, X1, Y1 = al.getbbox(); W, H = X1 - X0, Y1 - Y0; col = np.asarray(t.crop((X0, Y0, X1, Y1)), float) / 255; mask = np.asarray(al.crop((X0, Y0, X1, Y1)), float) / 255
ins = ndimage.distance_transform_edt(mask > .5); fib = fbm(2048, 90, 4, 2)[:H, :W]; blot = fbm(2048, 5, 8, 6)[:H, :W]; ink = np.clip((col[..., 0] - np.maximum(col[..., 1], col[..., 2]) - .16) / .14, 0, 1)
torn = np.clip(1 - ins / (13 + 15 * blot), 0, 1); paper = col * (1 - ink[..., None]) + ink[..., None] * np.array([.50, .44, .35]); paper = np.clip(paper * np.array([1.06, 1.08, 1.10]), 0, 1) ** .78 * (.90 + .20 * fib[..., None]) * (1.03 - .24 * np.clip((blot - .52) * 3, 0, 1)[..., None]); paper = paper * (1 - .75 * torn[..., None]) + .75 * torn[..., None] * np.array([.80, .77, .69]) * (.80 + .35 * fib[..., None]); shade = np.clip(1 - (ins - 20) / 70, 0, 1) * (ins > 20); paper *= (1 - .06 * shade[..., None])
worn = np.clip((fbm(2048, 120, 3, 12)[:H, :W] - .30) * 5, 0, 1); I = ink * (.80 + .20 * worn); red_ = np.array([.46, .008, .009]) * (.80 + .40 * blot[..., None]); out = paper * (1 - I[..., None]) + red_ * I[..., None]
Image.fromarray((np.clip(np.dstack([out, mask]), 0, 1) * 255).astype(np.uint8)).save(f'{TMP}/sign.png'); Image.fromarray((I * 255).astype(np.uint8)).save(f'{TMP}/ink.png')
crack = np.clip(np.asarray(Image.open(f'{ART}/title_n.png').convert('RGB').crop((X0, Y0, X1, Y1)), float) / 255, 0, 1); creases = ndimage.gaussian_filter(fbm(2048, 7, 3, 31)[:H, :W], 6)
lines = np.minimum.reduce([np.abs(ndimage.gaussian_filter(fbm(2048, k, 4, 50 + k)[:H, :W], 3) - .5) for k in (3, 5)]); fold = np.clip(1 - lines / .006, 0, 1) * .55; hgt = .50 + .12 * (fib - .5) - .30 * fold * (blot > .42) - .28 * np.clip(1 - np.abs(crack[..., 2] * 2 - 1) * 1.02, 0, 1) * 3 + .10 * I - .30 * torn * (.4 + fib); Image.fromarray((np.clip(hgt, 0, 1) * 65535).astype(np.uint16)).save(f'{TMP}/relief.png')
m, n, l, b = new('sign'); a = tex(n, f'{TMP}/sign.png', ext='CLIP'); i = tex(n, f'{TMP}/ink.png', False, 'CLIP'); h = tex(n, f'{TMP}/relief.png', False, 'EXTEND'); l.new(a.outputs[0], b.inputs['Base Color']); l.new(a.outputs[1], b.inputs['Alpha']); l.new(ramp(n, l, i.outputs[0], 0, 1, (.88, .88, .88, 1), (.34, .34, .34, 1)), b.inputs['Roughness']); u_ = n.new('ShaderNodeBump'); u_.inputs['Strength'].default_value = .8; u_.inputs['Distance'].default_value = .012; l.new(h.outputs[0], u_.inputs['Height']); l.new(u_.outputs[0], b.inputs['Normal']); b.inputs['Specular IOR Level'].default_value = .35
w = (1024 - 44) / 512; hh = w * H / W; NX, NY = 220, 140; far = ndimage.distance_transform_edt(np.pad(mask > .5, 60))[60:-60, 60:-60]; far = ndimage.gaussian_filter(np.minimum(far, 160.), 24); verts = []
for jy in range(NY + 1):
    for ix in range(NX + 1): U, V_ = ix / NX, jy / NY; e = far[min(int(V_ * H), H - 1), min(int(U * W), W - 1)] / 160; cr = creases[min(int(V_ * H), H - 1), min(int(U * W), W - 1)]; verts.append(((U - .5) * w, -.074 - .050 * (1 - e) ** 2 * (.25 + 1.5 * cr) - .020 * cr, (.5 - V_) * hh))
o = thing('sign', verts, [(jy * (NX + 1) + ix, (jy + 1) * (NX + 1) + ix, (jy + 1) * (NX + 1) + ix + 1, jy * (NX + 1) + ix + 1) for jy in range(NY) for ix in range(NX)], m, uv=lambda v, _: (v.x / w + .5, v.z / hh + .5)); o.matrix_world = Matrix.Translation(P(514, 510)) @ Matrix.Rotation(math.radians(-3.0), 4, 'Y')
for x, y in ((150, 356), (884, 318), (128, 690), (868, 668)):                      # and what it hangs on
    o = lathe('nail', [(0, -.012), (.010, -.0115), (.0165, -.006), (.0165, -.002), (.006, 0), (.006, .05)], steel if x > 500 else rust, 32); o.matrix_world = Matrix.Translation(P(x, y, -.098)) @ Matrix.Rotation(-math.pi / 2 + rnd.uniform(-.12, .12), 4, 'X') @ Matrix.Rotation(rnd.uniform(-.12, .12), 4, 'Y')

# ---------------------------------------------------------------- light, camera, picture
def area(name, at_, to, size, watt, c):
    L = bpy.data.lights.new(name, 'AREA'); L.energy = watt; L.color = c; L.size = size; o = bpy.data.objects.new(name, L); o.location = at_; o.rotation_euler = (Vector(to) - Vector(at_)).to_track_quat('-Z', 'Y').to_euler(); sc.collection.objects.link(o); return o
lamp_ = area('lamp', (-1.7, -2.3, 2.1), (0, 0, .05), .55, 104, (1., .84, .64)); area('fill', (2.4, -2.6, -.6), (0, 0, 0), 2.2, 13, (.55, .72, 1.))
lamp_.visible_transmission = False; o = area('moon', (-.55, 1.35, 1.25), (-.35, .2, .4), .5, 15, (.72, .88, 1.)); o.visible_camera = False
o = area('under', (.1, .95, -1.15), (.05, .1, -.62), 1.1, 11, (.62, .85, 1.)); o.visible_camera = False
# the sign keeps the lamp off whatever hangs below it, so those two get a light that shines on nothing else
low_ = bpy.data.collections.new('low'); [low_.objects.link(q) for q in sc.objects if q.type == 'MESH' and (q.name.split('.')[0] in LOW or q == roach)]
for p, w, c in (((-1.15, -1.7, -.95), 17, (1., .93, .84)), ((.75, -1.5, -1.5), 9, (.80, .90, 1.))): o = area('below', p, (-.35 if p[0] < 0 else .30, .1, -.70), .9, w, c); o.light_linking.receiver_collection = low_; o.visible_glossy = False
wd = bpy.data.worlds.new('w'); sc.world = wd; wd.use_nodes = True; wd.node_tree.nodes['Background'].inputs[0].default_value = (.035, .042, .055, 1); wd.node_tree.nodes['Background'].inputs[1].default_value = .55
cam = bpy.data.cameras.new('c'); cam.type = 'ORTHO'; cam.ortho_scale = 2.; o = bpy.data.objects.new('c', cam); o.location = (0, -5, 0); o.rotation_euler = (math.pi / 2, 0, 0); sc.collection.objects.link(o); sc.camera = o
r = sc.render; r.engine = 'CYCLES'; r.resolution_x = r.resolution_y = SIZE; r.film_transparent = False; cy = sc.cycles; cy.samples = SPP; cy.use_denoising = True; cy.denoiser = 'OPENIMAGEDENOISE'; cy.max_bounces = 10; cy.transparent_max_bounces = 16; cy.transmission_bounces = 10; cy.sample_clamp_indirect = 4.; cy.caustics_refractive = cy.caustics_reflective = False
sc.view_settings.view_transform = 'Standard'; r.image_settings.file_format = 'OPEN_EXR'; r.image_settings.color_depth = '16'; r.filepath = f'{TMP}/shot.exr'; bpy.ops.render.render(write_still=True)
im = bpy.data.images.load(f'{TMP}/shot.exr'); q = np.zeros(SIZE * SIZE * 4, np.float32); im.pixels.foreach_get(q); q = q.reshape(SIZE, SIZE, 4)[::-1, :, :3].astype(float)
np.save(f'{TMP}/shot.npy', q); s = SIZE / 1024
bright = np.maximum(q - .95, 0); halo = sum(np.dstack([ndimage.gaussian_filter(bright[..., i], g * s) for i in range(3)]) * k for g, k in ((5, .30), (18, .42), (48, .62))); q = q + halo                                                                       # the lamp blooms
y, x = np.mgrid[0:SIZE, 0:SIZE] / SIZE; q *= (1 - .42 * np.clip(np.hypot(x - .5, y - .5) * 1.5 - .42, 0, 1))[..., None]
q = q * 1.24; q = q * (1 + q / 9.) / (1 + q * .55) * 1.10; q = np.where(q <= .0031308, q * 12.92, 1.055 * np.clip(q, 1e-9, None) ** (1 / 2.4) - .055); big = Image.fromarray((np.clip(q, 0, 1) * 255 + .5).astype(np.uint8)); big = big.filter(ImageFilter.UnsharpMask(1.1 * s, 45, 1))
if OUT: big.save(OUT)
if SPP >= 100: big.resize((512, 512), Image.LANCZOS).filter(ImageFilter.UnsharpMask(.7, 40, 1)).save(os.path.join(HERE, '..', 'icon.png'))
print('icon', SIZE, OUT or 'icon.png')
