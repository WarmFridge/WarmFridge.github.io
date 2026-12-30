class_name Doll
extends Node3D
## One of the nine, or Penny. Modelled two and a half times too large (tools/build_dolls.py), and made small again here.
## They stand on their origin and face +z. Every joint turns the way it would on a real one, in little jerks, and you can hear it.

enum { STAND, SIT, PERCH, LIE, REACH, HANG, CLIMB, PROP }
const EYE := Vector3(.0430, .010, .0790)         # the same as in tools/build_dolls.py
const BALL := .0285
const HEAD := Vector3(0, 1.300, 0)
const NECK := Vector3(0, 1.180, 0)
const HIPS := .66
## Which way every joint is turned, in degrees: x is forward and back, y round, z out to the side (of her left; the right side is the mirror image).
const POSE := {
	STAND: {"arm": Vector3(-6, 0, 4), "fore": Vector3(-14, 0, 0)},
	SIT: {"arm": Vector3(-26, 0, 6), "fore": Vector3(-26, 0, -8), "thigh": Vector3(-86, 6, 0), "foot": Vector3(8, 0, 0)},
	PERCH: {"arm": Vector3(-16, 0, 4), "fore": Vector3(-40, 0, -10), "thigh": Vector3(-84, 7, 0), "shin": Vector3(80, 0, 0)},
	LIE: {"arm": Vector3(-10, 0, 52), "fore": Vector3(-30, 0, 0), "thigh": Vector3(-6, 0, 9), "chest": Vector3(4, 0, 3)},
	REACH: {"arm": Vector3(-88, -8, 2), "fore": Vector3(-14, 0, 0), "chest": Vector3(6, 0, 0)},
	HANG: {"arm": Vector3(-158, 0, -6), "fore": Vector3(-14, 0, 0), "thigh": Vector3(-14, 0, 6), "shin": Vector3(26, 0, 0)},
	CLIMB: {"arm": Vector3(-140, 0, 8), "fore": Vector3(-34, 0, 0), "thigh": Vector3(-46, 0, 14), "shin": Vector3(58, 0, 0)},
	PROP: {"arm": Vector3(-20, 0, 10), "fore": Vector3(-20, 0, 0), "thigh": Vector3(-78, 14, 0), "shin": Vector3(18, 0, 0), "chest": Vector3(-10, 0, 5)},
}
static var _pair: ArrayMesh
static var _lines := {}                  # how far the mouth is open, thirty times a second: tools/build_doll_says.py
var size := .4                           # real metres for one of the sculptor's
var wood := false                        # a dummy: it has a jaw, and knees that bend
var pose := STAND: set = _take
var quick := 9.0                         # how fast the joints get where they are going
var look := Vector3.INF                  # what her head turns to. INF: straight on
var eyes := Vector3.INF                  # and only her eyes
var turned := Vector2.ZERO               # her head by hand: round, and down
var most := 1.30                         # how far round it goes
var jerk := .16                          # her head goes round in steps this large. 0: smoothly
var clicks := true
var jaw := 0.0
var lid := 0.0                           # 1: eyes shut
var weighted := true                     # they shut by themselves when she is laid down
var pace := 0.0                          # walking, metres a second. She rocks from one foot to the other
var shiver := 0.0
var rig: Node3D
var s: Skeleton3D
var mat: ShaderMaterial
var glass: ShaderMaterial
var body: MeshInstance3D
var _b := {}
var _now := {}                           # where the joints are
var _from := {}
var _k := 1.0
var _yaw := 0.0
var _nod := 0.0
var _gaze := Vector2.ZERO
var _shut := 0.0
var _phase := 0.0
var _said := 0.0
var _say := ""
var _j := 0.0
var _t := randf() * 9.0
var _blink := 4.0
var _head_fix := Basis.IDENTITY

func setup(id: String, colours := "", height := .60, iris := Color(.13, .24, .38), skin := Color(.80, .56, .47)) -> Doll:
	size = height / 1.5; wood = id == "doll_dummy"; rig = Node3D.new(); rig.scale = Vector3.ONE * size; add_child(rig)
	mat = ShaderMaterial.new(); mat.shader = load("res://episodes/no_strings_attached/doll.gdshader"); wear(colours if colours != "" else id); for k in ["n", "r"]: mat.set_shader_parameter("tex_" + k, load("res://art/%s_%s.png" % [id, k]))
	var m := Build.model(rig, id, mat); s = m.find_children("*", "Skeleton3D", true, false)[0]; body = m.find_children("*", "MeshInstance3D", true, false)[0]; body.custom_aabb = AABB(Vector3(-1.2, -.6, -1.2), Vector3(2.4, 2.6, 2.4))
	for i in s.get_bone_count(): _b[s.get_bone_name(i)] = i
	glass = ShaderMaterial.new(); glass.shader = load("res://episodes/no_strings_attached/glass_eye.gdshader"); glass.set_shader_parameter("iris", iris); glass.set_shader_parameter("skin", skin)
	var at := BoneAttachment3D.new(); s.add_child(at); at.bone_name = "head"; var e := MeshInstance3D.new(); e.mesh = _balls(); e.material_override = glass; e.position = HEAD - NECK; e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; at.add_child(e)
	_put(); return self

func wear(colours: String) -> void: mat.set_shader_parameter("tex_a", load("res://art/%s_a.png" % colours))
static func _balls() -> ArrayMesh:
	if _pair != null: return _pair
	var v := PackedVector3Array(); var n := PackedVector3Array(); var ix := PackedInt32Array(); var a := 18; var b := 10
	for sx: float in [1.0, -1.0]:
		var o := v.size()
		for j in b + 1:
			for i in a + 1: var th := PI * .72 * j / b; var ph := TAU * i / a; var d := Vector3(sin(th) * cos(ph), sin(th) * sin(ph), cos(th)); v.append(Vector3(EYE.x * sx, EYE.y, EYE.z) + d * BALL); n.append(d)
		for j in b:
			for i in a: var q := o + j * (a + 1) + i; ix.append_array([q, q + 1, q + a + 1, q + 1, q + a + 2, q + a + 1])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_INDEX] = ix; _pair = ArrayMesh.new(); _pair.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); return _pair

func _take(to: int) -> void: pose = to; _from = _now.duplicate(); _k = 0.0
## At once, without getting there.
func snap(to: int) -> void: pose = to; _k = 1.0; _now = _want(); _yaw = _aim().x; _nod = _aim().y; _gaze = Vector2.ZERO; if s != null: _put()
static func said(id: String) -> Array:
	if _lines.is_empty(): _lines = JSON.parse_string(FileAccess.get_file_as_string("res://episodes/no_strings_attached/says.json"))
	return _lines.get(id, [])
func say(id: String) -> void: _say = id; _said = 0.0
func hush() -> void: _say = ""
func head_at() -> Vector3: return s.global_transform * s.get_bone_global_pose(_b["head"]) * (HEAD - NECK)
func face() -> Vector3: return (s.global_basis * s.get_bone_global_pose(_b["head"]).basis).z.normalized()
func hand_at(left: bool) -> Vector3: return s.global_transform * s.get_bone_global_pose(_b["handL" if left else "handR"]) * Vector3((.02 if left else -.02), -.05, .02)
func _want() -> Dictionary:
	var d := {}; var q: Dictionary = POSE[pose]
	for k in ["arm", "fore", "hand", "thigh", "shin", "foot"]:
		var e: Vector3 = q.get(k, Vector3.ZERO); d[k + "L"] = Quaternion.from_euler(e * PI / 180.0); d[k + "R"] = Quaternion.from_euler(Vector3(e.x, -e.y, -e.z) * PI / 180.0)
	for k in ["chest"]: d[k] = Quaternion.from_euler((q.get(k, Vector3.ZERO) as Vector3) * PI / 180.0)
	return d
func _aim() -> Vector2:
	if look == Vector3.INF or s == null: return turned
	var d := (s.global_transform * s.get_bone_global_pose(_b["chest"])).affine_inverse() * look - (HEAD - Vector3(0, .82, 0)); return Vector2(clampf(atan2(d.x, d.z), -most, most), clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -.65, .70))
func _process(dt: float) -> void:
	if not is_visible_in_tree() or s == null: return
	_t += dt; _k = minf(_k + dt * quick * .35, 1.0); var u := smoothstep(0.0, 1.0, _k); var w := _want()
	for k in w: _now[k] = (_from.get(k, Quaternion.IDENTITY) as Quaternion).slerp(w[k], u)
	# The neck: a peg in a socket.
	var to := _aim(); if jerk > 0.0: to.x = roundf(to.x / jerk) * jerk; to.y = roundf(to.y / jerk * 2.0) * jerk * .5
	var was := _yaw; _yaw = move_toward(_yaw, to.x, dt * quick * .55); _nod = move_toward(_nod, to.y, dt * quick * .4)
	if clicks and jerk > 0.0 and floorf(was / jerk + .5) != floorf(_yaw / jerk + .5): Snd.play("dl_tick%d" % (randi() % 4), self, -13.0 if not wood else -11.0, "World", .5, randf_range(.92, 1.1))
	# The eyes are quicker than the head.
	var g := Vector2.ZERO; var at := eyes if eyes != Vector3.INF else look
	if at != Vector3.INF: var d := (s.global_transform * s.get_bone_global_pose(_b["head"])).affine_inverse() * at - (HEAD - NECK); g = Vector2(clampf(atan2(d.x, d.z), -.62, .62), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -.34, .34))
	_gaze = _gaze.move_toward(g, dt * 7.0); var lying := smoothstep(.35, .80, (s.global_basis * s.get_bone_global_pose(_b["head"]).basis).z.normalized().y) if weighted else 0.0
	_blink -= dt; if _blink < -.14: _blink = randf_range(3.0, 9.0)
	_shut = move_toward(_shut, maxf(maxf(lid, lying), 1.0 if _blink < 0.0 and wood else 0.0), dt * 11.0)
	var o := jaw
	if _say != "":
		var m := said(_say); var i := int(_said * 30.0); _said += dt
		if i < m.size(): o = maxf(o, 1.0 if float(m[i]) > .22 else 0.0)
		elif i > m.size() + 4: _say = ""
	_j = move_toward(_j, o, dt * 16.0); _phase += pace * dt / (.17 * size * 2.5); _put()

func _put() -> void:
	if s == null: return
	if _now.is_empty(): _now = _want()
	# She does not have the knees for walking, so she rocks: on to one foot, round, on to the other, with a stop in between.
	var st := fposmod(_phase, 2.0); var side := 1.0 if st < 1.0 else -1.0; var f := fposmod(_phase, 1.0); var lift := sin(smoothstep(.0, .75, f) * PI); var go := clampf(pace * 6.0, 0.0, 1.0); var turn := lerpf(-side, side, smoothstep(.0, .70, f)); var sh := Vector3(sin(_t * 47.0), sin(_t * 53.0), sin(_t * 41.0)) * .012 * shiver
	s.set_bone_pose_rotation(_b["hips"], Quaternion.from_euler(Vector3(.05 * go + sh.x, .20 * turn * go, .12 * side * lift * go + sh.z))); s.set_bone_pose_position(_b["hips"], Vector3(-.035 * side * lift * go, HIPS + .012 * lift * go, 0))
	for k in _now:
		var q: Quaternion = _now[k]
		if k == "thighL": q = Quaternion(Vector3.RIGHT, (-.30 * turn - .10 * maxf(side, 0.0) * lift) * go) * q
		if k == "thighR": q = Quaternion(Vector3.RIGHT, (.30 * turn - .10 * maxf(-side, 0.0) * lift) * go) * q
		if k == "armL": q = Quaternion(Vector3.RIGHT, .16 * turn * go) * q
		if k == "armR": q = Quaternion(Vector3.RIGHT, -.16 * turn * go) * q
		s.set_bone_pose_rotation(_b[k], q)
	s.set_bone_pose_rotation(_b["head"], Quaternion.from_euler(Vector3(_nod + .03 * _j, _yaw, -.06 * side * lift * go + sh.y * 2.0)))
	if _b.has("jaw"): s.set_bone_pose_rotation(_b["jaw"], Quaternion(Vector3.RIGHT, .34 * _j))
	glass.set_shader_parameter("gaze", _gaze); glass.set_shader_parameter("lid", _shut)
## Everything about how she catches the light: what the window throws back, how light her colours are.
func lit(pane: Color, tone := .86) -> void: mat.set_shader_parameter("pane", pane); mat.set_shader_parameter("tone", tone); glass.set_shader_parameter("tone", tone * 1.1)
