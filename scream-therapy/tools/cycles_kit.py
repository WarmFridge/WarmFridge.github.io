"""What the scenes drawn with Cycles share: materials, simple solids, the game's own models, lamps. Importing it empties Blender.
  uv venv v && uv pip install --python v/bin/python bpy pillow scipy"""
import math, os, tempfile
import bpy, bmesh
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage
HERE = os.path.dirname(os.path.abspath(__file__)); ART = os.path.join(HERE, '..', 'art'); TMP = tempfile.mkdtemp()
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene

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
def fbm(n, k, o=7, seed=0):
    r = np.random.default_rng(seed); s = np.zeros((n, n))
    for i in range(o): m = min(k * 2 ** i, n); s += np.asarray(Image.fromarray(r.random((m + 2, m + 2)).astype(np.float32)).resize((n, n), Image.BICUBIC, box=(.5, .5, m + .5, m + .5)), float) * .5 ** i
    return (s - s.min()) / (s.max() - s.min())
def area(name, at_, to, size, watt, c):
    L = bpy.data.lights.new(name, 'AREA'); L.energy = watt; L.color = c; L.size = size; o = bpy.data.objects.new(name, L); o.location = at_; o.rotation_euler = (Vector(to) - Vector(at_)).to_track_quat('-Z', 'Y').to_euler(); sc.collection.objects.link(o); return o
