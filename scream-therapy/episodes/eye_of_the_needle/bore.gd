class_name Bore
extends Node3D
## The long one, as you get to see it: a tube with a slanting end that you can look into, and something in it that comes up, hangs from the point, and drops.
## The point is the origin; the needle lies along +z behind it, like the syringe.

signal fell(at: Vector3)

const R := .00108                                # outside, and inside
const IN := .00074
const SLANT := .0086                             # from the point to the heel of the cut
const LONG := .0605
const BIG := .0018                               # a drop, when it lets go

var steel := ShaderMaterial.new()
var wet := ShaderMaterial.new()
var _air := ShaderMaterial.new()
var drop: MeshInstance3D
var loose: MeshInstance3D
var every := 2.6                                 # seconds from one to the next
var on := false
var _k := 0.0
var _v := 0.0
var _far := 0.0

func _init() -> void:
	steel.shader = load("res://episodes/eye_of_the_needle/bore.gdshader"); wet.shader = load("res://episodes/eye_of_the_needle/bead.gdshader"); _air.shader = wet.shader; _air.set_shader_parameter("hang", 0.0)
	var tube := MeshInstance3D.new(); tube.mesh = _tube(); tube.material_override = steel; tube.extra_cull_margin = .2; tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(tube)
	var ball := SphereMesh.new(); ball.radius = 1.0; ball.height = 2.0; ball.radial_segments = 20; ball.rings = 12
	drop = MeshInstance3D.new(); drop.mesh = ball; drop.material_override = wet; loose = MeshInstance3D.new(); loose.mesh = ball; loose.material_override = _air
	for m in [drop, loose]: m.top_level = true; m.visible = false; m.extra_cull_margin = .1; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)

func only(i: int) -> void: for m in [steel, wet, _air]: m.set_shader_parameter("only", i)
## 0 you look down an empty hole, 1 it stands level with the edge.
func fill(v: float) -> void: steel.set_shader_parameter("fill", v)

func _process(dt: float) -> void:
	if loose.visible:
		_v += 9.8 * dt; loose.global_position.y -= _v * dt; _far += _v * dt
		if _far > .16: loose.visible = false; fell.emit(loose.global_position)
	if not is_visible_in_tree() or not on: drop.visible = false; return
	_k += dt / every; var grown := pow(clampf(_k, 0.0, 1.0), .42); steel.set_shader_parameter("bulge", .35 + .65 * (1.0 - grown))
	var r := BIG * (.22 + .78 * grown); var tip := global_transform * Vector3(0, -R, .0002)
	drop.visible = true; drop.global_transform = Transform3D(Basis.from_scale(Vector3(r, r * (.92 + .16 * grown), r)), tip + Vector3(0, -r * (1.05 + .30 * grown), 0))
	if _k >= 1.0:
		_k = -.10; _v = 0.0; _far = 0.0; loose.visible = true; loose.global_transform = Transform3D(Basis.from_scale(Vector3(BIG, BIG * 1.1, BIG)), drop.global_position)

static func _cut(y: float) -> float: return (y + R) / (2.0 * R) * SLANT
static func _tube() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var N := 28; var n := 0
	var ring := func(r: float, z: Callable, out: Callable, part: float, deep: float) -> void:
		for i in N + 1: var a := i / float(N) * TAU; var d := Vector3(cos(a), sin(a), 0); st.set_normal(out.call(d)); st.set_uv(Vector2(i / float(N), 0)); st.set_uv2(Vector2(part, deep)); st.add_vertex(d * r + Vector3(0, 0, z.call(d.y * r)))
	var join := func(a: int, b: int, turn: bool) -> void:
		for i in N: for q in ([a + i, b + i, a + i + 1, a + i + 1, b + i, b + i + 1] if turn else [a + i, a + i + 1, b + i, a + i + 1, b + i + 1, b + i]): st.add_index(q)
	var away := func(d: Vector3) -> Vector3: return d
	var inward := func(d: Vector3) -> Vector3: return -d
	var flat := Vector3(0, SLANT, -2.0 * R).normalized(); var level := func(_d: Vector3) -> Vector3: return flat
	for k in 7:
		var t := pow(k / 6.0, 1.6); ring.call(R, func(y): return lerpf(_cut(y), LONG, t), away, 0.0, 0.0)
	for k in 6: join.call(k * (N + 1), (k + 1) * (N + 1), false)
	n = 7 * (N + 1); ring.call(R, _cut, level, 1.0, 0.0); ring.call(IN, _cut, level, 1.0, 0.0); join.call(n, n + N + 1, false); n += 2 * (N + 1)
	for k in 7:
		var t := pow(k / 6.0, 1.6) * .020; ring.call(IN, func(y): return _cut(y) + t, inward, 2.0, t)
	for k in 6: join.call(n + k * (N + 1), n + (k + 1) * (N + 1), true)
	n += 7 * (N + 1)
	for k in 5: ring.call(IN * k / 4.0, _cut, func(_d): return Vector3(0, 0, -1), 3.0, 0.0)
	for k in 4: join.call(n + k * (N + 1), n + (k + 1) * (N + 1), true)
	return st.commit()
