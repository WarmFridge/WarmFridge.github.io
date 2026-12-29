class_name Camp
extends Node3D
## The tent you lie in, what is in it, and what can be seen of the swamp through its door.
## You sit at the origin and look along -z, down your own legs, at the door. skin() is the same as in tools/build_camp_props.py.

const W := .80; const D := 1.22; const ZC := -.56; const TALL := 1.14
const DOOR := .055
const FIRE := Vector3(-1.10, .25, -3.60)
const WATER := -.235
const LOG := [Vector4(-.70, -.115, -2.40, .066), Vector4(-.30, -.085, -2.33, .078), Vector4(.12, -.078, -2.31, .083), Vector4(.55, -.092, -2.35, .076), Vector4(1.05, -.150, -2.45, .060)]          # a dead tree across the way up from the water, and how thick it is
const LANTERN := Vector3(-.31, .895, -.52)           # from a loop in the roof, and not in front of the door
const ZIP := Vector2(-.125, -.760)

var cloths: Array[ShaderMaterial] = []            # front, back, left, right, and the door
var mats: Array[ShaderMaterial] = []              # everything that knows what is under it
var parts := {}
var glass: ShaderMaterial
var bag: ShaderMaterial
var you: ShaderMaterial
var water: ShaderMaterial
var wild: Array[ShaderMaterial] = []              # outside
var root := PackedVector4Array()                  # what is under the floor
var under := PackedVector4Array()                 # what is in the bag
var zip := ZIP.x                                  # where the slider is
var spread := 0.0
var lean := Vector3.ZERO
var _g := {}; var _x0 := 0.0; var _z0 := 0.0; var _step := 1.0; var _w := 1; var _h := 1
var _y := PackedFloat32Array()

static func rise(s: float) -> float: return TALL * pow(maxf(1.0 - pow(s, 2.3), 0.0), .74)
static func skin(side: int, s: float, v: float) -> Vector3:
	var sag := .070 * (1.0 - v * v) * sin(PI * clampf(s * .92 + .02, 0.0, 1.0)); var y := rise(s) - .35 * sag; var a := D if side < 2 else W; var b := W if side < 2 else D; var o := s * a - sag; var q := s * b * v; var g: float = [-1.0, 1.0, -1.0, 1.0][side]
	return Vector3(q, y, ZC + g * o) if side < 2 else Vector3(g * o, y, ZC + q)
## How high the roof is above a point on the ground.
static func roof(x: float, z: float) -> float: return rise(clampf(maxf(absf(x) / W, absf(z - ZC) / D), 0.0, 1.0))

func setup() -> void:
	_g = JSON.parse_string(FileAccess.get_file_as_string("res://episodes/dont_let_it_rattle_you/ground.json")); _y = PackedFloat32Array(_g.y); _x0 = _g.x0; _z0 = _g.z0; _step = _g.step; _w = int(_g.w); _h = int(_g.h)
	for i in 5: _cloth(i)
	var f := _made("floor"); _weave(f); mats.append(f); var pm := PlaneMesh.new(); pm.size = Vector2(1.60, 2.44); pm.subdivide_width = 44; pm.subdivide_depth = 66; parts.floor = Build.mesh(self, pm, Vector3.ZERO, f); (parts.floor as MeshInstance3D).mesh = _moved(pm, Vector3(0, 0, ZC))
	var t: Node3D = load("res://art/camp_tent.glb").instantiate(); var stand := _camp("camp_tent", 0); var poles := _camp("camp_tent", 3); glass = _camp("camp_tent", 4)
	for k in ["mat", "things", "pack", "phone"]: _take(t, k, stand)
	_take(t, "tent", poles); _take(t, "lantern", poles); _take(t, "glass", glass).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; t.free(); (parts.mat as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var b: Node3D = load("res://art/camp_bag.glb").instantiate(); bag = _camp("camp_bag", 1); you = _camp("camp_bag", 2); _take(b, "bag", bag); _take(b, "you", you); _take(b, "slider", _camp("camp_bag", 5)); b.free()
	for k in ["lantern", "glass"]: parts[k].position = LANTERN
	for k in parts: (parts[k] as MeshInstance3D).extra_cull_margin = 1.0
	_swamp(); send()

func _made(id: String) -> ShaderMaterial: var q := ShaderMaterial.new(); q.shader = load("res://episodes/dont_let_it_rattle_you/%s.gdshader" % id); return q
func _camp(id: String, kind: int) -> ShaderMaterial:
	var q := _made("camp"); for k in ["a", "n", "r"]: q.set_shader_parameter("tex_" + k, load("res://art/%s_%s.png" % [id, k]))
	q.set_shader_parameter("kind", kind); mats.append(q); return q
func _weave(q: ShaderMaterial) -> void: q.set_shader_parameter("weave", load("res://art/camp_cloth_a.png")); q.set_shader_parameter("weave_n", load("res://art/camp_cloth_n.png")); q.set_shader_parameter("crease", load("res://art/camp_crease_n.png"))
func _take(all: Node3D, id: String, mat: Material) -> MeshInstance3D: var q: MeshInstance3D = all.find_child(id, true, false); q.get_parent().remove_child(q); q.owner = null; add_child(q); q.material_override = mat; parts[id] = q; return q
func _moved(m: Mesh, by: Vector3) -> Mesh: var st := SurfaceTool.new(); st.append_from(m, 0, Transform3D(Basis.IDENTITY, by)); return st.commit()

## One side of it: 0 front, 1 back, 2 left, 3 right. 4 is the door, which is the front once more.
func _cloth(i: int) -> void:
	var side := 0 if i == 4 else i; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 34; var m := 30; var mid := Vector3(0, .35, ZC)
	for a in n + 1:
		for c in m + 1:
			var s := pow(float(a) / n, .85) * .999 + .001; var v := float(c) / m * 2.0 - 1.0; var q := skin(side, s, v); var ds := skin(side, minf(s + .01, 1.0), v) - skin(side, maxf(s - .01, .001), v); var dv := skin(side, s, minf(v + .02, 1.0)) - skin(side, s, maxf(v - .02, -1.0)); var o := ds.cross(dv).normalized(); if o.dot(q - mid) < 0.0: o = -o
			st.set_normal(o); st.set_tangent(Plane(dv.normalized(), 1.0)); st.set_uv(Vector2(v, s)); st.set_uv2(Vector2(q.x if side < 2 else q.z, q.y)); st.add_vertex(q)
	for a in n:
		for c in m: var k := a * (m + 1) + c; for j in [k, k + 1, k + m + 1, k + 1, k + m + 2, k + m + 1]: st.add_index(j)
	var q := _made("cloth"); _weave(q); q.set_shader_parameter("shapes", load("res://art/camp_wes.png")); q.set_shader_parameter("part", 1 if i == 0 else 2 if i == 4 else 0); q.set_shader_parameter("fire_at", FIRE); cloths.append(q); mats.append(q)
	parts["cloth%d" % i] = Build.mesh(self, st.commit(), Vector3.ZERO, q); parts["cloth%d" % i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func cloth(what: String, v: Variant) -> void: for q in cloths: q.set_shader_parameter(what, v)
func every(what: String, v: Variant) -> void: for q in mats: q.set_shader_parameter(what, v)
func outside(what: String, v: Variant) -> void: for q in wild: q.set_shader_parameter(what, v)

# ---------------------------------------------------------------- how high everything is
static func _smax(a: float, b: float, k: float) -> float: var h := clampf(.5 + .5 * (a - b) / k, 0.0, 1.0); return lerpf(b, a, h) + k * h * (1.0 - h)
func lift(x: float, z: float) -> float:
	var y := 0.0; var p := Vector2(x, z)
	for i in root.size() - 1:
		var a := root[i]; var b := root[i + 1]; var d := Vector2(b.x - a.x, b.z - a.z); var t := clampf((p - Vector2(a.x, a.z)).dot(d) / maxf(d.length_squared(), 1e-6), 0.0, 1.0); var q := a.lerp(b, t); var r := maxf(q.w, .001); var e := p - Vector2(q.x, q.z); y = _smax(y, q.y + r - e.length_squared() / (2.6 * r), .03)
	return maxf(y - .0075, 0.0)
## The top of whatever is there: the floor, the bag, the things beside you.
func ground(x: float, z: float) -> float:
	return flat(x, z) + (lift(x, z) if root.size() > 1 else 0.0)
## The same without what pushes up from below. Another core may ask for this one while the game goes on.
func flat(x: float, z: float) -> float:
	var u := clampf((x - _x0) / _step, 0.0, _w - 1.001); var v := clampf((z - _z0) / _step, 0.0, _h - 1.001); var i := int(u); var j := int(v); var w := _w; var a := lerpf(_y[j * w + i], _y[j * w + i + 1], u - i); var b := lerpf(_y[(j + 1) * w + i], _y[(j + 1) * w + i + 1], u - i); var y := lerpf(a, b, v - j)
	if z < -1.80 or absf(x) > .80: y = 0.0 if z > -1.80 else Camp.land(x, z)
	return y
## The top of the bag along its zipper, and you underneath.
func seam(z: float) -> float: var k := clampf(-z / .01, 0.0, 89.99); var i := int(k); return lerpf(_g.top[i], _g.top[i + 1], k - i)
func shirt(z: float) -> float: var k := clampf(-z / .01, 0.0, 89.99); var i := int(k); return lerpf(_g.you[i], _g.you[i + 1], k - i)
## The ground outside: it is higher under the tent than anywhere else, and that is all the dry land there is.
## The water is a step from the door, and the bank is steep. To the left it goes on to where the fire is.
static func land(x: float, z: float) -> float:
	var q := Vector2(x, z); var d := minf(Vector2(x * .72, z + .9).length(), q.distance_to(Geometry2D.get_closest_point_to_segment(q, Vector2(-1.35, -1.0), Vector2(-1.20, -3.60))) + .95)
	return -.02 - .34 * smoothstep(1.2, 1.95, d) + .012 * sin(x * 5.0 + z * 3.0) * sin(z * 7.0 - x * 2.0) * smoothstep(1.0, 1.4, d)
## The top of the dead tree, or far below everything where there is none.
static func log_at(x: float, z: float) -> float:
	if z > -2.20 or z < -2.56 or x < -.72 or x > 1.07: return -9.0
	for i in LOG.size() - 1:
		var a: Vector4 = LOG[i]; var b: Vector4 = LOG[i + 1]; if x > b.x: continue
		var q := a.lerp(b, clampf((x - a.x) / (b.x - a.x), 0.0, 1.0)); var d := (z - q.z) / q.w; return q.y + q.w * sqrt(1.0 - d * d) if absf(d) < 1.0 else -9.0
	return -9.0

func _process(_dt: float) -> void: send()
func send() -> void:
	var t := Time.get_ticks_msec() / 1000.0; var r := root.duplicate(); r.resize(14); var u := under.duplicate(); u.resize(12)
	for q in mats: q.set_shader_parameter("now", t); q.set_shader_parameter("root", r); q.set_shader_parameter("roots", root.size()); q.set_shader_parameter("lean", lean)
	for q in [bag, you]: q.set_shader_parameter("under", u); q.set_shader_parameter("unders", under.size()); q.set_shader_parameter("zip", zip); q.set_shader_parameter("spread", spread)
	outside("now", t); var y := seam(zip); var s: Node3D = parts.slider; s.position = Vector3(0, y + (lift(0, zip) if root.size() > 1 else 0.0), zip); s.rotation.x = -atan2(seam(zip - .02) - seam(zip + .02), .04)

# ---------------------------------------------------------------- outside
func _swamp() -> void:
	var o := Node3D.new(); add_child(o); parts.out = o; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var nx := 36; var nz := 40
	for j in nz + 1:
		for i in nx + 1: var x := (float(i) / nx * 2.0 - 1.0) * 4.2; var z := -1.70 - pow(float(j) / nz, 1.3) * 4.3; st.set_uv(Vector2(x, z)); st.add_vertex(Vector3(x, land(x, z), z))
	for j in nz:
		for i in nx: var k := j * (nx + 1) + i; for q in [k, k + nx + 1, k + 1, k + 1, k + nx + 1, k + nx + 2]: st.add_index(q)
	st.generate_normals(); var g := _made("mud"); g.set_shader_parameter("soil", load("res://art/soil_a.png")); wild.append(g); Build.mesh(o, st.commit(), Vector3.ZERO, g)
	water = _made("water"); wild.append(water); var pm := PlaneMesh.new(); pm.size = Vector2(70, 46); var wm := Build.mesh(o, pm, Vector3(0, WATER, -25.4), water); wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bm := QuadMesh.new(); bm.size = Vector2(120, 34); var b := _made("back"); wild.append(b); Build.mesh(o, bm, Vector3(0, 10, -46), b)
	# the dead tree, and what is left of the fire
	var bark := _made("trunk"); bark.set_shader_parameter("bark", load("res://art/bark_a.png")); wild.append(bark); var wood := SurfaceTool.new(); wood.begin(Mesh.PRIMITIVE_TRIANGLES); _limb(wood, LOG, 14); _limb(wood, [Vector4(.42, -.05, -2.35, .026), Vector4(.50, .02, -2.42, .018), Vector4(.53, .09, -2.52, .007)], 8); _limb(wood, [Vector4(-.12, -.05, -2.33, .022), Vector4(-.17, -.01, -2.25, .010)], 7)
	var f := Vector3(FIRE.x, land(FIRE.x, FIRE.z), FIRE.z); for i in 7: var a := i * 2.4; var u := Vector3(cos(a), 0, sin(a)); var p := f + u * .24 + Vector3(0, .02, 0); var q := f - u * .10 + Vector3(0, .07 + .012 * i, 0); _limb(wood, [Vector4(p.x, p.y, p.z, .024), Vector4((p.x + q.x) * .5, (p.y + q.y) * .5 + .012, (p.z + q.z) * .5, .025), Vector4(q.x, q.y, q.z, .018)], 7)
	wood.generate_normals(); Build.mesh(o, wood.commit(), Vector3.ZERO, bark).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ash := PlaneMesh.new(); ash.size = Vector2(.62, .62); ash.subdivide_width = 14; ash.subdivide_depth = 14; var embers := _made("embers"); wild.append(embers); Build.mesh(o, ash, f + Vector3(0, .030, 0), embers).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# cypresses: wide and folded at the foot, straight above it
	var r := RandomNumberGenerator.new(); r.seed = 5; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = _trunk(); mm.instance_count = 34
	for i in 34:
		var z: float = -5.2 - pow(r.randf(), .8) * 30.0 if i > 5 else [-5.0, -6.4, -5.7, -8.2, -9.5, -7.3][i]; var x: float = r.randf_range(-1.0, 1.0) * (-z) * .85 if i > 5 else [-1.55, .62, 2.3, -.75, 1.5, -2.9][i]; var k := r.randf_range(.7, 1.35); mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(k, 1.0, k)), Vector3(x, -.30, z)))
	var t := MultiMeshInstance3D.new(); t.multimesh = mm; t.material_override = bark; t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.add_child(t)
	# sawgrass, thick at the edge of the water
	var gm := MultiMesh.new(); gm.transform_format = MultiMesh.TRANSFORM_3D; gm.use_custom_data = true; gm.use_colors = true; gm.mesh = _tuft(r); gm.instance_count = 420
	for i in 420:
		var a := r.randf() * TAU; var d := r.randf_range(1.05, 3.1); var at := Vector3(cos(a) * d * 1.5, 0, -1.2 - absf(sin(a)) * d); if at.z > -1.95: at.z = -1.95 - r.randf() * 1.6
		if absf(at.x) < .34 + .10 * sin(at.z * 3.0): at.x = signf(at.x + .001) * r.randf_range(.36, 1.6)
		if absf(at.z + 2.36) < .10 and at.x > -.8 and at.x < 1.1: at.z -= .24          # none of it grows through the dead tree
		at.y = land(at.x, at.z) - .01; var k := r.randf_range(.45, 1.25) * lerpf(.40, 1.0, smoothstep(-1.9, -2.9, at.z)); gm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(k, k, k)), at)); gm.set_instance_color(i, Color.WHITE); gm.set_instance_custom_data(i, Color(r.randf(), r.randf(), 0, 0))
	var gr := MultiMeshInstance3D.new(); gr.multimesh = gm; gr.material_override = _made("sedge"); wild.append(gr.material_override); gr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.add_child(gr)

## Something round and crooked, through points that say how thick it is.
func _limb(st: SurfaceTool, L: Array, n: int) -> void:
	var P: Array[Vector4] = []; for i in L.size() - 1: for k in 5: P.append((L[i] as Vector4).cubic_interpolate(L[i + 1], L[maxi(i - 1, 0)], L[mini(i + 2, L.size() - 1)], k / 5.0))
	P.append(L[-1]); var V: Array[Vector3] = []; var U: Array[Vector2] = []; var gone := 0.0
	for j in P.size():
		var c := Vector3(P[j].x, P[j].y, P[j].z); var a := P[maxi(j - 1, 0)]; var b := P[mini(j + 1, P.size() - 1)]; var f := Vector3(b.x - a.x, b.y - a.y, b.z - a.z).normalized(); var s := f.cross(Vector3.UP if absf(f.y) < .9 else Vector3.RIGHT).normalized(); var u := s.cross(f); var w := P[j].w; if j > 0: gone += c.distance_to(Vector3(P[j - 1].x, P[j - 1].y, P[j - 1].z))
		for i in n + 1: var t := float(i) / n * TAU; var rr := w * (1.0 + .07 * sin(t * 3.0 + gone * 9.0) + .05 * sin(t * 5.0 - gone * 21.0)); V.append(c + (s * cos(t) + u * sin(t)) * rr); U.append(Vector2(float(i) / n * 2.0, gone * 1.6))
	for j in P.size() - 1:
		for i in n: var k := j * (n + 1) + i; for q in [k, k + n + 1, k + 1, k + 1, k + n + 1, k + n + 2]: st.set_uv(U[q]); st.set_smooth_group(0); st.add_vertex(V[q])
	for e in [0, P.size() - 1]:
		var c := Vector3(P[e].x, P[e].y, P[e].z); for i in n: var k: int = e * (n + 1) + i; for q: Vector3 in ([c, V[k], V[k + 1]] if e == 0 else [c, V[k + 1], V[k]]): st.set_uv(Vector2(.5, .5) + Vector2(q.x - c.x, q.y - c.y) * 3.0); st.set_smooth_group(1); st.add_vertex(q)
func _trunk() -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var ys := [0.0, .18, .4, .7, 1.1, 1.7, 2.6, 5.0]; var n := 22
	for j in ys.size():
		for i in n + 1: var a := float(i) / n * TAU; var h: float = ys[j]; var rr := .115 + .30 * exp(-h * 1.9); rr *= 1.0 + (.22 * sin(a * 6.0 + 1.0) + .10 * sin(a * 11.0)) * exp(-h * 1.3); st.set_uv(Vector2(float(i) / n * 2.0, h * .8)); st.add_vertex(Vector3(cos(a) * rr, h, sin(a) * rr))
	for j in ys.size() - 1:
		for i in n: var k := j * (n + 1) + i; for q in [k, k + 1, k + n + 1, k + 1, k + n + 2, k + n + 1]: st.add_index(q)
	st.generate_normals(); return st.commit()
func _tuft(r: RandomNumberGenerator) -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var k := 0
	for i in 11:
		var a := r.randf() * TAU; var h := r.randf_range(.22, .46); var out := r.randf_range(.03, .20); var w := r.randf_range(.0030, .0055); var d := Vector3(cos(a), 0, sin(a)); var s := Vector3(-d.z, 0, d.x) * w; var b := d * r.randf_range(0.0, .05)
		for j in 5: var t := j / 4.0; var c := b + d * out * t * t + Vector3.UP * h * (t - .22 * t * t * t * out * 5.0); var ww := (1.0 - t * .92); for e in [-1.0, 1.0]: st.set_uv(Vector2(float(i) / 11.0, t)); st.add_vertex(c + s * ww * e)
		for j in 4: for q in [0, 1, 2, 1, 3, 2]: st.add_index(k + j * 2 + q)
		k += 10
	return st.commit()
