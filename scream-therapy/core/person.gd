class_name Person
extends Node3D
## Someone in a gown and mask. Origin is on the floor between their feet, facing +z.

const EYE := Vector3(0.0315, 0.0080, 0.0745)
const EYE_R := 0.0122
const KEY := {"index": [.62, 1.15, .55], "middle": [.86, 1.30, .60], "ring": [1.02, 1.36, .62], "pinky": [1.10, 1.32, .60]}
const FINE := {"index": [.816, .738, .261], "middle": [.916, .788, .261], "ring": [.98, .82, .30], "pinky": [1.02, .84, .32]}
const FINE_THUMB: Array[Vector2] = [Vector2(.249, .214), Vector2(.279, .239), Vector2(.327, .275)]
const KEY_THUMB: Array[Vector2] = [Vector2(.10, .10), Vector2(.05, .16), Vector2(0, .05)]

var off := {}                            # and which way: from where the hand was sent to where it is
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
var across := {"L": 0.0, "R": 0.0}      # 1: that arm reaches over to the other side, and its elbow may come round in front
var nudge := {"L": Vector3.ZERO, "R": Vector3.ZERO}      # where that elbow would rather be, seen from its shoulder; the longer, the more it matters
var elbow_at := {"L": Vector3.ZERO, "R": Vector3.ZERO}
const NECK := .84                        # how far a head turns on its shoulders, either way: 48 degrees, and the eyes go on from there
var _glance := 0.0
var _about := 0.0
var _turned := 0.0
var sway_arms := 0.0                     # how far the arms swing: walking
var rest_later := false                  # let the arms hang
var busy := {"L": false, "R": false}     # but not this one: it carries something, or it is on its way, and goes where it is told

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
var _elbow := {}                         # which way each elbow points, kept from one moment to the next
var _round := {}                         # how fast it is going round just now
var _over_to := {}                       # and the better place it has seen on the other side of a worse one, on its way there
var _push := {"L": Vector3.ZERO, "R": Vector3.ZERO}                                # how far each hand is held out of the body just now
var _went := Vector3.INF                   # where they stood a moment ago
var _speed := 0.0
var _stride := 0.0
var _lead := Vector2.ZERO                # the body goes along with what the hands do: how far it turns, and how far it bends
var _leads := Vector2.ZERO               # and how fast
var _stoop := 0.0                        # whoever looks at something right below them bends for it: the neck does not do that alone
var _turning := 0.0                      # how fast the head is going round
var _face_to := INF                      # and how far round it is, on the shoulders
var going := {"L": Vector3.ZERO, "R": Vector3.ZERO}      # how fast each hand is on its way, in metres a second
var _hand_was := {}
var _pose := {}                          # chest, neck and head as they are now, seen from the person: what a hand has to go round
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
		var m := ShaderMaterial.new(); m.shader = load("res://core/sleeve.gdshader"); m.set_shader_parameter("poses", poses); m.set_shader_parameter("weave", load("res://art/weave.png")); m.set_shader_parameter("rows", int(poses.get_meta("rows"))); m.set_shader_parameter("seam", int(poses.get_meta("seam")))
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
func shoulder(left: bool) -> Vector3: var o := Vector3(.185 if left else -.185, .195, -.010); return global_transform * ((_pose.chest * o) if not _pose.is_empty() else o + Vector3(0, 1.25, -.010))
func wrist(left: bool) -> Vector3: return (hand_l if left else hand_r).origin

## A wrist target: where, which way the fingers point, which way the palm faces.
static func grip(at: Vector3, fingers: Vector3, palm: Vector3) -> Transform3D:
	var f := fingers.normalized(); var up := -(palm - f * palm.dot(f)).normalized()
	return Transform3D(Basis(f, up, f.cross(up)), at)

## How a hand takes hold of something there if nobody thinks about it: the elbow hangs, and the fingers go on where the forearm was going, so that the wrist stays straight. off: the place between thumb and finger, seen from the wrist (of a left hand; the right is its mirror).
func easy(left: bool, at: Vector3, palm: Vector3, off: Vector3) -> Transform3D:
	var sx := 1.0 if left else -1.0; var o := shoulder(left); var down := (global_basis * Vector3(.42 * sx, -.90, -.08)).normalized(); var h := off * Vector3(1, 1, sx); var up: float = _rest["armL"].distance_to(_rest["foreL"]); var fore: float = _rest["foreL"].distance_to(_rest["handL"]); var g := grip(at, at - o - down * .25, palm)
	for i in 5: var v := at - g.basis * h - o; var l := clampf(v.length(), .14, .515); var d := v.normalized(); var ca := (up * up + l * l - fore * fore) / (2.0 * up * l); var e := d * up * ca + (down - d * down.dot(d)).normalized() * up * sqrt(maxf(1.0 - ca * ca, 0.0)); g = grip(at, d * l - e, palm)
	g.origin = at - g.basis * h; return g

var _rested := {}                        # a hand sinks to its side from wherever it is: since when, from where, and how long it takes
var _stride_known := false
## Beside the thigh, a hand's breadth away from it, with the elbow a little bent.
func rest_hands(which: Array = ["L", "R"]) -> void:
	for k: String in which:
		var sx := 1.0 if k == "L" else -1.0; var w := sin(_stride + (0.0 if sx > 0.0 else PI)) * sway_arms; var a := .42 * w; var up := .10 * maxf(w, 0.0)      # from the shoulder, and a little more bend in front than behind
		var o := Vector3(.262 * sx, 1.43, -.02) + Basis(Vector3.RIGHT, -a) * Vector3(0, -.500, .055) + Vector3(0, up * .3, 0)
		var gt := global_transform * Transform3D(Basis(Vector3.UP, _turned), Vector3.ZERO); var g := grip(gt * o, gt.basis * (Basis(Vector3.RIGHT, -a * 1.2) * Vector3(-.03 * sx, -1.0, .30)), gt.basis * Vector3(-sx, -.05, -.25))
		if sx > 0.0: hand_l = g
		else: hand_r = g
func _sink(k: String, dt: float) -> void:
	var g := global_transform; var was := g.affine_inverse() * (hand_l if k == "L" else hand_r); rest_hands([k])
	if not _rested.has(k): _rested[k] = [0.0 if _stride_known else 1.0, was.orthonormalized(), clampf(.45 + .9 * was.origin.distance_to(g.affine_inverse() * (hand_l if k == "L" else hand_r).origin), .55, 1.3)]
	var r: Array = _rested[k]; r[0] = minf(float(r[0]) + dt / float(r[2]), 1.0); if r[0] >= 1.0: return
	var h := g * (r[1] as Transform3D).interpolate_with((g.affine_inverse() * (hand_l if k == "L" else hand_r)).orthonormalized(), smooth(r[0]))
	if k == "L": hand_l = h
	else: hand_r = h

func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	_t += dt; _walking(dt)
	for k: String in busy:
		if rest_later and not busy[k]: _sink(k, dt)
		else: _rested.erase(k)
	_stride_known = true
	for k: String in going: var o := (hand_l if k == "L" else hand_r).origin; going[k] = ((going[k] as Vector3).lerp((o - (_hand_was[k] as Vector3)) / maxf(dt, .001), 1.0 - exp(-dt * 30.0))).limit_length(2.0) if _hand_was.has(k) else Vector3.ZERO; _hand_was[k] = o
	var sway := Vector3(sin(_t * .61) * .006, 0, sin(_t * .43 + 1.0) * .006)
	var br := sin(_t * 1.45) * 0.008
	# trunk
	var inv := global_transform.affine_inverse(); _follow_hands(dt, inv)
	# Whoever looks round turns the shoulders too: the neck does less than half of it.
	_look_round(dt); var to: Vector3 = inv * _look; var aside := atan2(to.x, to.z - .05) if Vector2(to.x, to.z).length() > .12 else 0.0; if absf(aside) > 2.2 and _face_to != INF and absf(_face_to) > .05 and signf(aside) != signf(_face_to): aside += TAU * signf(_face_to)       # what is right behind them they look for over the shoulder they were looking over
	# And for what is further round than that they turn on their feet, or on their stool.
	var by := absf(wrapf(aside - twist, -PI, PI)); _about = (by - .55) * signf(wrapf(aside - twist, -PI, PI)) if by > 1.20 else 0.0 if by < .95 else _about; _about = clampf(_about, -1.3, 1.3) if _speed < .25 else 0.0; _turned = lerpf(_turned, _about, 1.0 - exp(-dt * 2.6)); aside -= _turned
	_glance = lerpf(_glance, clampf((absf(aside) - .30) * .55, 0.0, .48) * signf(aside), 1.0 - exp(-dt * 3.0)); var round_ := twist + _turned + _lead.x + _glance
	var y := Basis(Vector3.UP, twist + _turned + _lead.x * .35 + _glance * .30)
	var g := {}
	g["hips"] = Transform3D(y, _rest["hips"] + sway * .3)
	var bent := minf(lean + _lead.y + _stoop, maxf(lean, 1.22))
	g["spine"] = _child(g["hips"], "hips", "spine", y * Basis(Vector3.RIGHT, bent * .45))
	g["chest"] = _child(g["spine"], "spine", "chest", Basis(Vector3.UP, round_) * Basis(Vector3.RIGHT, bent + br))
	# head follows what it is looking at, eyes get there first
	var neck0: Transform3D = _child(g["chest"], "chest", "neck", Basis.IDENTITY)
	var d := (to - neck0.origin - Vector3(0, .12, .05)).normalized()
	var on := wrapf(atan2(d.x, d.z) - round_, -PI, PI); if absf(on) > 2.0 and _face_to != INF and signf(on) != signf(_face_to): on = -on
	on = clampf(on, -NECK, NECK) * smoothstep(.08, .42, Vector2(d.x, d.z).length()); _face_to = on if _face_to == INF else _face_to + clampf(on - _face_to, -3.4 * dt, 3.4 * dt); var yaw := round_ + _face_to      # right below them there is no left or right
	# A chin goes down to the chest and a head goes back by about 45 degrees each, and it is the chest they are counted from: bent over a hand, nobody looks at the ceiling.
	var down := -asin(clampf(d.y, -1, 1)); var nod := bent * cos(yaw - round_); var pitch := clampf(down, maxf(nod - .80, -.6), nod + .80); _stoop = lerpf(_stoop, clampf((down - lean - _lead.y - .60) * .60, 0.0, .32), 1.0 - exp(-dt * 2.4))
	var hb := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, sin(_t * .37) * .03)
	g["neck"] = Transform3D(Basis(Quaternion(g["chest"].basis.orthonormalized()).slerp(Quaternion(hb), .45)), neck0.origin)
	g["head"] = _child(g["neck"], "neck", "head", hb)
	_head.transform = g["head"]; _pose = {"chest": g["chest"], "back": (g["chest"] as Transform3D).affine_inverse(), "neck": (g["neck"] as Transform3D) * Vector3(0, .02, -.012), "nape": (g["head"] as Transform3D) * Vector3(0, -.10, -.032), "head": g["head"], "face": (g["head"] as Transform3D).affine_inverse()}
	_skin.set_shader_parameter("bend", Projection(g["head"].affine_inverse() * g["neck"] * Transform3D(Basis.IDENTITY, _rest["head"] - _rest["neck"])))
	for k in ["hips", "spine", "chest", "neck", "head"]: _s.set_bone_global_pose(_b[k], g[k])
	_arm("L", 1.0, g["chest"], inv * hand_l, curl_l, pinch_l, key_l, fine_l, dt)
	_arm("R", -1.0, g["chest"], inv * hand_r, curl_r, pinch_r, key_r, fine_r, dt)
	_face(dt)

func _child(parent: Transform3D, pn: String, n: String, b: Basis) -> Transform3D:
	return Transform3D(b.orthonormalized(), parent * (_rest[n] - _rest[pn]))

## Off gently, quickest halfway, gently there: how people move whatever they move.
static func smooth(k: float) -> float: k = clampf(k, 0.0, 1.0); return k * k * k * (k * (k * 6.0 - 15.0) + 10.0)

## The way a hand goes from one place to another: in a bow, up and away from the chest, as deep as a sixth of the way is long. It has turned the way it wants before it is quite there. If there is a neck, a head or a chest in between it goes round.
## on_its_way: how far it would still get by itself if it was moving already; it runs out into the new movement instead of stopping first. For a tween that runs evenly.
func way(a: Transform3D, b: Transform3D, on_its_way := Vector3.ZERO) -> Callable:
	var qa := a.basis.orthonormalized().get_rotation_quaternion(); var qb := b.basis.orthonormalized().get_rotation_quaternion(); var far := a.origin.distance_to(b.origin); var mid := (a.origin + b.origin) * .5; var out_ := (mid - global_position) * Vector3(1, 0, 1); var along := (b.origin - a.origin).normalized()
	var bow := Vector3.UP * .75 + out_.normalized() * .45; bow = (bow - along * bow.dot(along)) * minf(far * .18, .085); on_its_way = on_its_way.limit_length(.9)
	var path := func(k: float, by: Vector3) -> Transform3D: var t := smooth(k); return Transform3D(Basis(qa.slerp(qb, smooth(k * 1.18))), a.origin.lerp(b.origin, t) + by * sin(PI * t))
	if not _pose.is_empty() and _in_the_way(path, bow):
		var f := global_basis.z.normalized(); var side := global_basis.x.normalized() * signf((global_transform.affine_inverse() * mid).x + .001); var best := bow; var found := false
		for by: float in [.09, .15, .22, .30, .40]:
			for d: Vector3 in [f, f + side * .6, f + Vector3.UP * .7, f - Vector3.UP * .7, side + f * .4]:
				if found: break
				var c := d.normalized(); c = (c - along * c.dot(along) * .5) * by; if not _in_the_way(path, c): best = c; found = true
		bow = best if found else (f + side * .4).normalized() * .34
	return func(k: float) -> Transform3D: var g: Transform3D = path.call(k, bow); g.origin += on_its_way * (k * (1.0 - k) * (1.0 - k) * (1.0 - k)); return g
func _in_the_way(path: Callable, by: Vector3) -> bool:
	var inv := global_transform.affine_inverse()
	for k: float in [.28, .38, .46, .54, .62, .72]:
		var g: Transform3D = path.call(k, by); for f: float in [0.0, .10]: if _from_body(inv * (g.origin + g.basis.x * f), 0.0, .040) != Vector3.ZERO: return true
	return false

## How far a point has to go to be outside of somebody: chest, skirt, neck and head, each a rounded thing. Forwards and to its own side, never out at the back.
func _from_body(p: Vector3, sx: float, room: float) -> Vector3:
	var q: Vector3 = _pose.back * p; var low := q.y < -.22
	if low: q = p; if p.y < .45: return Vector3.ZERO
	if q.y < .27:
		var n := smoothstep(.08, .27, q.y); var rx := (lerpf(.215, .165, clampf((p.y - .50) / .55, 0.0, 1.0)) if low else lerpf(.180, .135, n)) + room; var rz := (lerpf(.215, .165, clampf((p.y - .50) / .55, 0.0, 1.0)) if low else lerpf(.146, .078, n) if q.z > 0.0 else .142) + room
		var o := _to_rim(q * Vector3(1, 0, 1), Vector3(rx, 1.0, rz), Vector3(q.x, 0, maxf(q.z, .03) + .02) + Vector3(sx * .04, 0, 0)); if o != Vector3.ZERO: return o if low else (_pose.chest as Transform3D).basis * o
	var a: Vector3 = _pose.neck; var ab: Vector3 = _pose.nape - a; var off := p - a - ab * clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0); var l := off.length()
	if l < .058 + room: return (off + Vector3(sx * .01, 0, .02)).normalized() * (.058 + room - l)
	q = _pose.face * p - Vector3(0, .012, -.002); return (_pose.head as Transform3D).basis * _to_rim(q, Vector3(.087, .138, .127) + Vector3.ONE * room, q + Vector3(sx * .01, 0, .03))
func _to_rim(q: Vector3, r: Vector3, d: Vector3) -> Vector3:
	var k := q / r; var c := k.length_squared() - 1.0; if c >= 0.0: return Vector3.ZERO
	d = d.normalized(); var e := d / r; var a := e.length_squared(); var b := k.dot(e); return d * ((-b + sqrt(maxf(b * b - a * c, 0.0))) / a)
## A hand lies on somebody, it is never in them. Wrist, knuckles and fingertips; nothing to work out while it is well away.
func _clear(w: Transform3D, sx: float) -> Vector3:
	if not _pose.has("back"): return Vector3.ZERO          # the farmer moves by herself, see figure.gd
	var m := w.origin + w.basis.x * .08; var q: Vector3 = _pose.back * m; if minf(Vector2(q.x, q.z).length(), Vector2(m.x, m.z).length()) > .36 and (_pose.face * m as Vector3).length() > .30: return Vector3.ZERO
	var push := Vector3.ZERO
	for _i in 2: for f: float in [0.0, .085, .155]: push += _from_body(w.origin + w.basis.x * f + push, sx, .013)
	return push

## The eyes are there at once and the head comes after them, off gently and there gently, round by the side and never over the top.
func _look_round(dt: float) -> void:
	var o := _head.global_position; var a := _look - o; var b := look - o
	if _look == Vector3.ZERO or _pose.is_empty() or a.length() < .05 or b.length() < .05: _look = look; _turning = 0.0; return
	var far := a.angle_to(b); var h := minf(dt, .04); _turning = clampf(_turning + (far * 42.0 - _turning * 13.0) * h, 0.0, 3.2)
	if far < .0005: _look = look; return
	var k := minf(_turning * h / far, 1.0); var y := lerp_angle(atan2(a.x, a.z), atan2(b.x, b.z), k); var q := lerpf(asin(clampf(a.y / a.length(), -1, 1)), asin(clampf(b.y / b.length(), -1, 1)), k); _look = o + Vector3(sin(y) * cos(q), sin(q), cos(y) * cos(q)) * lerpf(a.length(), b.length(), k)

## They are suddenly somewhere else, or somebody else: nothing is on its way any more.
func fresh() -> void: _rested.clear(); _push = {"L": Vector3.ZERO, "R": Vector3.ZERO}; _hand_was.clear(); _elbow.clear(); _round.clear(); _over_to.clear(); going = {"L": Vector3.ZERO, "R": Vector3.ZERO}; _look = Vector3.ZERO; _turning = 0.0; _stride_known = false; _about = 0.0; _turned = 0.0; _glance = 0.0; _stoop = 0.0; _face_to = INF

## The way somebody walks: they turn to where they are going, go there at an even pace, and turn to what they came for as they arrive. A step or two they take sideways. Moves the person; for a tween that runs evenly.
## round_by: how far they go out of the straight line on the way, to their right or (below 0) to their left, if there is something in it.
func stroll(to: Vector3, yaw: float, round_by := 0.0) -> Callable:
	var a := position; var ya := rotation.y; var d := (to - a) * Vector3(1, 0, 1); var far := d.length(); var head := atan2(d.x, d.z) if far > .01 else yaw; var side := Vector3(d.z, 0, -d.x).normalized(); var turns := smoothstep(.35, .80, far); var off := clampf(.24 + .11 * absf(wrapf(head - ya, -PI, PI)), .30, .54); var on := clampf(.24 + .11 * absf(wrapf(yaw - head, -PI, PI)), .30, .44); var d0 := wrapf(yaw - ya, -PI, PI); var d1 := wrapf(head - ya, -PI, PI); var d2 := wrapf(yaw - head, -PI, PI); if absf(d1 + d2 - d0) > .1: turns = 1.0 if far > .55 else 0.0          # round the other way than the short way: then one of the two, and nothing in between      # the further round, the longer they take over it
	return func(k: float) -> void:
		var r := .24; var t := (k * k / (2.0 * r) if k < r else k - r * .5 if k < 1.0 - r else 1.0 - r - (1.0 - k) * (1.0 - k) / (2.0 * r)) / (1.0 - r); var busy := smoothstep(0.0, .12, t) * smoothstep(1.0, .88, t); var steps := far * t * 4.6
		position = a.lerp(to, t) + side * (sin(steps) * .011 * busy - round_by * sin(PI * t)) + Vector3.UP * (-.013 * (.5 - .5 * cos(steps * 2.0)) * busy)
		var bend := atan(round_by * PI * cos(PI * t) / maxf(far, .1)); rotation.y = wrapf(ya + lerpf(d0 * smooth(k), (d1 - bend) * smooth(k / off) + (d2 + bend) * smooth((k - 1.0 + on) / on), turns), -PI, PI)

## How fast they are going, for the swing of the arms.
func _walking(dt: float) -> void:
	var o := global_position; var by := 0.0 if _went == Vector3.INF else Vector2(o.x - _went.x, o.z - _went.z).length(); _went = o
	if by > .3: by = 0.0; fresh()
	_speed = lerpf(_speed, by / maxf(dt, .001), 1.0 - exp(-dt * 7.0)); _stride += by * 4.6; sway_arms = clampf(_speed * .75, 0.0, .85) if o.y > -.1 else 0.0

## Nobody reaches with an arm alone: the chest turns a little towards what they reach for, and bends to it. Past about four fifths of an arm's length it does a good part of the way: it is less tiring than an arm held straight out.
func _follow_hands(dt: float, inv: Transform3D) -> void:
	var idle: bool = rest_later and not busy.L and not busy.R; var l := inv.origin + inv.basis * hand_l.origin; var r := inv.origin + inv.basis * hand_r.origin; var far := maxf(maxf(l.z, r.z) - .34, 0.0); var to := Vector2(clampf((r.z - l.z) * .42 - (l.x + r.x) * -.16, -.24, .24), clampf(far * .5, 0.0, .10)) if not idle else Vector2(-.10 * sin(_stride) * sway_arms, 0.0)
	if not idle:
		var b := Basis(Vector3.UP, twist + _turned); var up := Vector3(0, 1.08, 0) + Basis(Vector3.RIGHT, lean * .45) * Vector3(0, .17, -.01); var c := Basis(Vector3.RIGHT, lean)
		for sx: float in [1.0, -1.0]: var v := (l if sx > 0.0 else r) - b * (up + c * Vector3(.185 * sx, .195, -.01)); var over := maxf(v.length() - .44, 0.0) * clampf(v.z / v.length(), 0.0, 1.0); to += Vector2(-sx * over * 1.5, over * 2.2)
		to = Vector2(clampf(to.x, -.34, .34), clampf(to.y, 0.0, .36))
	if _elbow.is_empty(): _lead = to; _leads = Vector2.ZERO; return
	var h := minf(dt, .04); _leads += ((to - _lead) * 25.0 - _leads * 10.0) * h; _lead += _leads * h

## What it costs to have the elbow there: an arm hangs if it can, the wrist does not like to bend, the elbow does not go through the chest, and never behind the back or over the shoulder.
func _cost(sx: float, s: Vector3, w: Vector3, dir: Vector3, bend: Vector3, up: float, out_: float, h: Basis, chest: Transform3D, over: float, want: Vector3) -> float:
	var e := s + dir * up + bend * out_; var ua := (e - s).normalized(); var fo := (w - e).normalized()
	var wrist := acos(clampf(fo.dot(h.x), -1.0, 1.0)); var side := absf(asin(clampf(fo.dot(h.z), -1.0, 1.0)))                    # bent up or down, and bent sideways, which it can hardly do at all
	var c := .55 * wrist * wrist + 1.1 * side * side + 6.0 * maxf(wrist - 1.05, 0.0) + want.length() * 3.0 * (1.0 - ua.dot(want.normalized()))
	var hinge := fo.cross(ua)
	if hinge.length() > .05: hinge = hinge.normalized(); var a := absf(atan2(h.y.dot(fo.cross(hinge)), h.y.dot(hinge) * sx)); c += .8 * maxf(a - 1.45, 0.0) ** 2        # palm down, thumb up or palm up, but no further round
	c += .75 * (ua.y + 1.0) + 9.0 * maxf(ua.y + .05, 0.0) + 2.2 * maxf(-ua.z - .72, 0.0) + (1.0 - over) * 2.6 * maxf(-sx * ua.x - .10, 0.0) + 2.4 * maxf(sx * ua.x - .20, 0.0) * smoothstep(.55, -.35, ua.y)
	var q := chest.affine_inverse() * e; var in_ := 1.0 - Vector2(q.x / .235, (q.z + .01) / .165).length(); c += 9.0 * maxf(in_, 0.0) * float(q.y > -.45)
	q = chest.affine_inverse() * (e.lerp(w, .4)); in_ = 1.0 - Vector2(q.x / .20, (q.z + .01) / .155).length(); c += 7.0 * maxf(in_, 0.0) * float(q.y > -.45)
	return c + 7.0 * maxf(1.0 - Vector2(q.x / .135, (q.z - .015) / .160).length(), 0.0) * float(q.y > .16)      # nor through the neck or the face

func _arm(k: String, sx: float, chest: Transform3D, w: Transform3D, curl: float, pinch: float, key: float, fine: float, dt := 0.0) -> void:
	var push := _clear(w, sx); if _elbow.has(k) and dt < .2: push = (_push[k] as Vector3).move_toward(push, minf(.45 + 1.3 * (going[k] as Vector3).length(), 2.2) * dt)      # one that was sent right through is not thrown out at the other side, and one that keeps still does not hop
	_push[k] = push; var sent := w.origin; w.origin += push; var cl := _child(chest, "chest", "clav" + k, chest.basis)
	var reach: Vector3 = (w.origin - cl * (_rest["arm" + k] - _rest["clav" + k]))
	cl.basis = Basis(Vector3.BACK, clampf(reach.y * .45 + .05, -.10, .34) * sx) * Basis(Vector3.UP, clampf(-reach.z * .6, -.38, .2) * sx) * cl.basis
	var s: Vector3 = cl * (_rest["arm" + k] - _rest["clav" + k])
	var a: float = _rest["arm" + k].distance_to(_rest["fore" + k]); var b: float = _rest["fore" + k].distance_to(_rest["hand" + k])
	var v: Vector3 = w.origin - s; var l := clampf(v.length(), .12, (a + b) * .995); var dir := v.normalized()
	var wr: Vector3 = s + dir * l; short[k] = v.length() - l; off[k] = wr - sent
	var ca := (a * a + l * l - b * b) / (2 * a * l); var sa := sqrt(maxf(1 - ca * ca, 0))
	# The elbow can be anywhere on a circle round the line from shoulder to wrist. It looks for the best place near where it is, and goes there.
	var h := w.basis.orthonormalized(); var was: Vector3 = _elbow.get(k, Vector3.ZERO); var over: float = across[k]; var bend: Vector3
	if was == Vector3.ZERO or dt > .2:
		var u := dir.cross(Vector3.RIGHT if absf(dir.x) < .8 else Vector3.UP).normalized(); var least := INF
		for i in 36: var t := u.rotated(dir, TAU * i / 36.0); var c := _cost(sx, s, wr, dir, t, a * ca, a * sa, h, chest, over, nudge[k]); if c < least: least = c; bend = t
	else:
		was = was - dir * was.dot(dir); was = was.normalized() if was.length() > .05 else dir.cross(Vector3(sx, 0, .2)).normalized(); var least := _cost(sx, s, wr, dir, was, a * ca, a * sa, h, chest, over, nudge[k]) - .02; var to := 0.0; var there: Vector3 = _over_to.get(k, Vector3.ZERO); there -= dir * there.dot(dir)
		if there.length() > .05:          # it does not turn back on the hill in between
			there = there.normalized(); least = _cost(sx, s, wr, dir, there, a * ca, a * sa, h, chest, over, nudge[k]); var best := there
			for d: float in [.10, -.10]: var c := _cost(sx, s, wr, dir, there.rotated(dir, d), a * ca, a * sa, h, chest, over, nudge[k]); if c < least: least = c; best = there.rotated(dir, d)
			to = was.signed_angle_to(best, dir); _over_to[k] = best if absf(to) > .25 else Vector3.ZERO
		else:
			for d: float in [.06, -.06, .22, -.22, .7, -.7]: var c := _cost(sx, s, wr, dir, was.rotated(dir, d), a * ca, a * sa, h, chest, over, nudge[k]); if c < least: least = c; to = d
			var far := fposmod(_t * 2.7, 1.0) * TAU - PI; if absf(far) > .7 and _cost(sx, s, wr, dir, was.rotated(dir, far), a * ca, a * sa, h, chest, over, nudge[k]) < least * .8 - .08: to = far; _over_to[k] = was.rotated(dir, far)
		var i := minf(dt, .04); var turns: float = _round.get(k, 0.0); turns = clampf(turns + (to * 260.0 - turns * 32.0) * i, -5.0, 5.0); _round[k] = turns; bend = was.rotated(dir, turns * i)
	_elbow[k] = bend
	var e: Vector3 = s + dir * a * ca + bend * a * sa; elbow_at[k] = e
	# a wrist goes so far and no further
	var fo := (wr - e).normalized(); var off := fo.angle_to(h.x); if off > 1.15: var ax_ := h.x.cross(fo).normalized(); h = Basis(ax_, (off - 1.15) * .85) * h; w.basis = h
	var rest := _frame(Vector3(sx, 0, 0), Vector3(0, 0, -1)).transposed()
	_s.set_bone_global_pose(_b["clav" + k], cl)
	_s.set_bone_global_pose(_b["arm" + k], Transform3D(_frame((e - s) / a, bend) * rest, s))
	# The forearm turns the hand over, and the end of the sleeve goes round with it.
	var fr := _frame((wr - e).normalized(), bend); var back := w.basis.y; var turn := 0.0 if not _sleeve.has(k) else clampf(wrapf(atan2(back.dot(fr.z), back.dot(fr.y)) - sx * PI * .5, -PI, PI), -1.9, 1.9)
	_s.set_bone_global_pose(_b["fore" + k], Transform3D(Basis(fr.x, turn) * fr * rest, e))
	if _sleeve.has(k):                     # somebody in a coat has sleeves of their own
		var straight := Transform3D(rest.transposed(), _rest["arm" + k]); var m: ShaderMaterial = _sleeve[k]; var up := _frame((e - s) / a, bend)
		m.set_shader_parameter("arm", Projection(Transform3D(up, s))); m.set_shader_parameter("clav", Projection(cl * Transform3D(Basis.IDENTITY, -_rest["clav" + k]) * straight)); m.set_shader_parameter("chest", Projection(chest * Transform3D(Basis.IDENTITY, -_rest["chest"]) * straight))
		var o := cl.basis.orthonormalized(); var from_ := Basis(Quaternion(o * Vector3(sx, 0, 0), up.x)) * (o * Vector3.FORWARD); var r: float = from_.signed_angle_to(up.y, up.x); r += TAU * roundf((-.8 * sx - r) / TAU); m.set_shader_parameter("roll", r)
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
