class_name Person
extends Node3D
## Someone in a gown and mask. Origin is on the floor between their feet, facing +z.

const EYE := Vector3(0.0315, 0.0080, 0.0745)
const EYE_R := 0.0122
const KEY := {"index": [.62, 1.15, .55], "middle": [.86, 1.30, .60], "ring": [1.02, 1.36, .62], "pinky": [1.10, 1.32, .60]}
const FINE := {"index": [.816, .738, .261], "middle": [.916, .788, .261], "ring": [.98, .82, .30], "pinky": [1.02, .84, .32]}
const FINE_THUMB: Array[Vector2] = [Vector2(.249, .214), Vector2(.279, .239), Vector2(.327, .275)]
const KEY_THUMB: Array[Vector2] = [Vector2(.10, .10), Vector2(.05, .16), Vector2(0, .05)]

var short := {}                          # how far each hand is from where it was told to be, because the arm is not long enough
var lean := 0.0                          # radians, bending at the waist
var twist := 0.0
var look := Vector3.ZERO                 # world point they are looking at
var hand_l := Transform3D()              # world wrist targets: x fingers, y back of the hand
var hand_r := Transform3D()
var curl_l := 0.35
var curl_r := 0.35
var pinch_l := 0.0
var pinch_r := 0.0
var fine_l := 0.0                        # holding something small: thumb and first finger meet
var fine_r := 0.0
var key_l := 0.0                         # holding something thin: thumb on top, first finger curled under it
var key_r := 0.0
var elbow_out := 0.35
var across := {"L": 0.0, "R": 0.0}      # 1: that arm reaches over to the other side, and its elbow comes round in front
var rest_later := false                  # let the arms hang

## What they wear: the gown, and the two sleeves with the cloth that really folds.
var gown: MeshInstance3D
var sleeves := {}
var _sleeve := {}
func dye(c: Color, white := false) -> void: for k in _sleeve: _sleeve[k].set_shader_parameter("tint", c); _sleeve[k].set_shader_parameter("bleach", float(white))
## Blood on the sleeves: how much of it is spattered, and how far it has run.
func stain(spatter: float, run: float) -> void: for k in _sleeve: _sleeve[k].set_shader_parameter("spatter", spatter); _sleeve[k].set_shader_parameter("run", run)

var _s: Skeleton3D
var _b := {}
var _rest := {}
var _head: Node3D
var _skin: ShaderMaterial
var _eyes: Array[Node3D] = []
var _lids: Array[ShaderMaterial] = []
var _look := Vector3.ZERO
var _t := randf() * 10.0
var _blink := 2.0
var _dart := Vector3.ZERO
var _next_dart := 0.0

## The gown: its colour, and that of the gloves, or of the hands if there are none.
static func wear(cloth: Color, hands: Color, gloves := true) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://core/gown.gdshader"); m.set_shader_parameter("weave", load("res://art/weave.png"))
	for k in [["cloth", "a"], ["bumps", "n"], ["orm", "r"]]: m.set_shader_parameter(k[0], load("res://art/gown_%s.png" % k[1]))
	m.set_shader_parameter("tint", cloth); m.set_shader_parameter("skin", hands); m.set_shader_parameter("gloves", float(gloves)); return m

func setup(head_id: String, skin: Color, iris: Color, glasses := false) -> void:
	var body := Build.model(self, "gown", wear(Color.WHITE, Color.WHITE))
	_s = body.find_children("*", "Skeleton3D", true, false)[0]
	var mi: MeshInstance3D = body.find_children("*", "MeshInstance3D", true, false)[0]
	mi.custom_aabb = AABB(Vector3(-1.2, -0.2, -1.2), Vector3(2.4, 2.4, 2.4)); gown = mi
	var poses: Texture2D = load("res://art/sleeve_poses.res"); var at: Array = Array(poses.get_meta("angles"))
	for k in ["L", "R"]:
		var m := ShaderMaterial.new(); m.shader = load("res://core/sleeve.gdshader"); m.set_shader_parameter("poses", poses); m.set_shader_parameter("weave", load("res://art/weave.png")); m.set_shader_parameter("rows", int(poses.get_meta("rows")))
		m.set_shader_parameter("angles_a", Vector4(at[0], at[1], at[2], at[3])); m.set_shader_parameter("angles_b", Vector2(at[4], at[5])); m.set_shader_parameter("side", 1.0 if k == "L" else -1.0)
		var o := MeshInstance3D.new(); o.mesh = load("res://art/sleeve_%s.res" % k.to_lower()); o.material_override = m; o.custom_aabb = mi.custom_aabb; add_child(o); sleeves[k] = o; _sleeve[k] = m
	for i in _s.get_bone_count():
		_b[_s.get_bone_name(i)] = i
		_rest[_s.get_bone_name(i)] = _s.get_bone_global_rest(i).origin
	_head = Node3D.new(); add_child(_head)
	_skin = ShaderMaterial.new(); _skin.shader = load("res://core/head.gdshader"); _skin.set_shader_parameter("depth", .55)
	for k in {"skin": "a", "bumps": "n", "orm": "r"}: if ResourceLoader.exists("res://art/%s_%s.png" % [head_id, {"skin": "a", "bumps": "n", "orm": "r"}[k]]): _skin.set_shader_parameter(k, load("res://art/%s_%s.png" % [head_id, {"skin": "a", "bumps": "n", "orm": "r"}[k]]))
	Build.model(_head, head_id, _skin)
	var eye_mat := ShaderMaterial.new(); eye_mat.shader = load("res://core/eye.gdshader"); eye_mat.set_shader_parameter("iris", iris)
	var ball := SphereMesh.new(); ball.radius = EYE_R; ball.height = EYE_R * 2; ball.radial_segments = 24; ball.rings = 14
	for sx in [1.0, -1.0]:
		var c := Vector3(EYE.x * sx, EYE.y, EYE.z)
		_eyes.append(Build.mesh(_head, ball, c, eye_mat))
		for sd in [1.0, -1.0]:
			var m := ShaderMaterial.new(); m.shader = load("res://core/eyelid.gdshader")
			m.set_shader_parameter("side", sd); m.set_shader_parameter("skin", skin)
			var g := PlaneMesh.new(); g.size = Vector2(1, 1); g.subdivide_width = 14; g.subdivide_depth = 6
			var l := Build.mesh(_head, g, c, m)
			l.custom_aabb = AABB(Vector3.ONE * -0.03, Vector3.ONE * 0.06)
			_lids.append(m)
	if glasses: _add_glasses()

func _add_glasses() -> void:
	var metal := Mat.plain(Color(.22, .20, .17), 0.28, 0.9)
	var glass := Mat.plain(Color(.75, .85, .85, .10), 0.04, 0.0); glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; glass.metallic_specular = 0.9
	for sx in [1.0, -1.0]:
		var t := TorusMesh.new(); t.inner_radius = 0.0215; t.outer_radius = 0.0232; t.rings = 32; t.ring_segments = 8
		var r := Build.mesh(_head, t, Vector3(0.0335 * sx, 0.002, 0.103), metal)
		r.basis = Basis(Vector3.UP, 0.12 * sx) * Basis(Vector3.RIGHT, PI / 2 - 0.10) * Basis.from_scale(Vector3(1.08, 1, 0.86))
		var d := CylinderMesh.new(); d.top_radius = 0.0215; d.bottom_radius = 0.0215; d.height = 0.0006; d.radial_segments = 28; d.rings = 0
		Build.mesh(_head, d, r.position, glass).basis = r.basis
		Build.tube(_head, Vector3(0.0575 * sx, 0.006, 0.099), Vector3(0.0800 * sx, 0.010, -0.010), 0.0011, metal, 8)
	Build.tube(_head, Vector3(-0.0115, 0.006, 0.106), Vector3(0.0115, 0.006, 0.106), 0.0012, metal, 8)

func head_at() -> Vector3: return _head.global_position
func wrist(left: bool) -> Vector3: return (hand_l if left else hand_r).origin

## A wrist target: where, which way the fingers point, which way the palm faces.
static func grip(at: Vector3, fingers: Vector3, palm: Vector3) -> Transform3D:
	var f := fingers.normalized(); var up := -(palm - f * palm.dot(f)).normalized()
	return Transform3D(Basis(f, up, f.cross(up)), at)

func rest_hands() -> void:
	hand_l = grip(global_transform * Vector3(.24, .98, .20), global_basis * Vector3(-.2, -.7, .5), global_basis * Vector3(-1, 0, 0))
	hand_r = grip(global_transform * Vector3(-.24, .98, .20), global_basis * Vector3(.2, -.7, .5), global_basis * Vector3(1, 0, 0))

func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	_t += dt
	if rest_later: rest_hands()
	var sway := Vector3(sin(_t * .61) * .006, 0, sin(_t * .43 + 1.0) * .006)
	var br := sin(_t * 1.45) * 0.008
	# trunk
	var y := Basis(Vector3.UP, twist)
	var g := {}
	g["hips"] = Transform3D(y, _rest["hips"] + sway * .3)
	g["spine"] = _child(g["hips"], "hips", "spine", y * Basis(Vector3.RIGHT, lean * .45))
	g["chest"] = _child(g["spine"], "spine", "chest", y * Basis(Vector3.RIGHT, lean + br))
	# head follows what it is looking at, eyes get there first
	_look = look if _look == Vector3.ZERO else _look.lerp(look, 1.0 - exp(-dt * 5.0))
	var inv := global_transform.affine_inverse()
	var to: Vector3 = (inv * _look)
	var neck0: Transform3D = _child(g["chest"], "chest", "neck", Basis.IDENTITY)
	var d := (to - neck0.origin - Vector3(0, .12, .05)).normalized()
	var yaw := clampf(atan2(d.x, d.z), -1.25, 1.25)
	var pitch := clampf(-asin(clampf(d.y, -1, 1)), -.6, 1.15)
	var hb := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, sin(_t * .37) * .03)
	g["neck"] = Transform3D(Basis(Quaternion(g["chest"].basis.orthonormalized()).slerp(Quaternion(hb), .45)), neck0.origin)
	g["head"] = _child(g["neck"], "neck", "head", hb)
	_head.transform = g["head"]
	_skin.set_shader_parameter("bend", Projection(g["head"].affine_inverse() * g["neck"] * Transform3D(Basis.IDENTITY, _rest["head"] - _rest["neck"])))
	for k in ["hips", "spine", "chest", "neck", "head"]: _s.set_bone_global_pose(_b[k], g[k])
	_arm("L", 1.0, g["chest"], inv * hand_l, curl_l, pinch_l, key_l, fine_l)
	_arm("R", -1.0, g["chest"], inv * hand_r, curl_r, pinch_r, key_r, fine_r)
	_face(dt)

func _child(parent: Transform3D, pn: String, n: String, b: Basis) -> Transform3D:
	return Transform3D(b.orthonormalized(), parent * (_rest[n] - _rest[pn]))

func _arm(k: String, sx: float, chest: Transform3D, w: Transform3D, curl: float, pinch: float, key: float, fine: float) -> void:
	var cl := _child(chest, "chest", "clav" + k, chest.basis)
	var reach: Vector3 = (w.origin - cl * (_rest["arm" + k] - _rest["clav" + k]))
	cl.basis = Basis(Vector3.BACK, clampf(reach.y * .35, -.12, .28) * sx) * Basis(Vector3.UP, clampf(-reach.z * .5, -.35, .2) * sx) * cl.basis
	var s: Vector3 = cl * (_rest["arm" + k] - _rest["clav" + k])
	var a: float = _rest["arm" + k].distance_to(_rest["fore" + k]); var b: float = _rest["fore" + k].distance_to(_rest["hand" + k])
	var v: Vector3 = w.origin - s; var l := clampf(v.length(), .12, (a + b) * .995); var dir := v.normalized()
	var wr: Vector3 = s + dir * l; short[k] = v.length() - l
	var hang := clampf(-dir.y, 0.0, 1.0) ** 2 if _sleeve.has(k) else 0.0      # an elbow that hangs points back, not out
	var bend := (Vector3(sx * elbow_out * (1.0 - .80 * hang), -1.0, -.35 - .65 * hang)) + Vector3(0, .75, 2.2) * float(across[k]); bend = (bend - dir * bend.dot(dir)).normalized()
	var ca := (a * a + l * l - b * b) / (2 * a * l); var sa := sqrt(maxf(1 - ca * ca, 0))
	var e: Vector3 = s + dir * a * ca + bend * a * sa
	var rest := _frame(Vector3(sx, 0, 0), Vector3(0, 0, -1)).transposed()
	_s.set_bone_global_pose(_b["clav" + k], cl)
	_s.set_bone_global_pose(_b["arm" + k], Transform3D(_frame((e - s) / a, bend) * rest, s))
	# The forearm turns the hand over, and the end of the sleeve goes round with it.
	var fr := _frame((wr - e).normalized(), bend); var back := w.basis.y; var turn := 0.0 if not _sleeve.has(k) else clampf(wrapf(atan2(back.dot(fr.z), back.dot(fr.y)) - sx * PI * .5, -PI, PI), -1.9, 1.9)
	_s.set_bone_global_pose(_b["fore" + k], Transform3D(Basis(fr.x, turn) * fr * rest, e))
	if _sleeve.has(k):                     # somebody in a coat has sleeves of their own
		var straight := Transform3D(rest.transposed(), _rest["arm" + k]); var m: ShaderMaterial = _sleeve[k]; var up := _frame((e - s) / a, bend)
		m.set_shader_parameter("arm", Projection(Transform3D(up, s))); m.set_shader_parameter("clav", Projection(cl * Transform3D(Basis.IDENTITY, -_rest["clav" + k]) * straight)); m.set_shader_parameter("chest", Projection(chest * Transform3D(Basis.IDENTITY, -_rest["chest"]) * straight))
		m.set_shader_parameter("bend", up.x.angle_to(fr.x)); m.set_shader_parameter("twist", turn)
	var hrest := Basis(Vector3(sx, 0, 0), Vector3.UP, Vector3(sx, 0, 0).cross(Vector3.UP)).transposed()
	_s.set_bone_global_pose(_b["hand" + k], Transform3D((w.basis.orthonormalized() * hrest).orthonormalized(), wr))
	var ax := Vector3(0, 0, -sx)
	for f in ["index", "middle", "ring", "pinky"]:
		for i in [1, 2, 3]:
			var c := curl * (1.0 if i > 1 else .75)
			if f == "index" or f == "middle": c = lerpf(c, [.62, .75, .35][i - 1], pinch)
			c = lerpf(lerpf(c, (KEY[f] as Array)[i - 1], key), (FINE[f] as Array)[i - 1], fine)
			_s.set_bone_pose_rotation(_b[f + str(i) + k], Quaternion(ax, c))
	for i in [0, 1, 2]:
		var q := Quaternion(ax, lerpf(curl * .25, .30, pinch)) * Quaternion(Vector3.UP, sx * lerpf(curl * .30, .34, pinch))
		_s.set_bone_pose_rotation(_b["thumb" + str(i) + k], q.slerp(Quaternion(ax, KEY_THUMB[i].x) * Quaternion(Vector3.UP, sx * KEY_THUMB[i].y), key).slerp(Quaternion(ax, FINE_THUMB[i].x) * Quaternion(Vector3.UP, sx * FINE_THUMB[i].y), fine))

func _frame(dir: Vector3, side: Vector3) -> Basis:
	var x := dir.normalized(); var y := (side - x * side.dot(x)).normalized()
	return Basis(x, y, x.cross(y))

func _face(dt: float) -> void:
	_next_dart -= dt
	if _next_dart <= 0.0:
		_next_dart = randf_range(.35, 1.7); _dart = Vector3(randfn(0, .014), randfn(0, .010), randfn(0, .014))
	for e in _eyes:
		var to := _head.global_transform.affine_inverse() * (look + _dart) - e.position
		var ey := clampf(atan2(to.x, to.z), -.6, .6); var ep := clampf(-atan2(to.y, Vector2(to.x, to.z).length()), -.4, .5)
		e.basis = Basis(Vector3.UP, ey) * Basis(Vector3.RIGHT, ep)
	_blink -= dt
	if _blink < -.16: _blink = randf_range(1.8, 5.5)
	var c := 0.0 if _blink > 0 else sin(clampf(-_blink / .16, 0, 1) * PI)
	for i in _lids.size(): _lids[i].set_shader_parameter("close", maxf(c, .13))
