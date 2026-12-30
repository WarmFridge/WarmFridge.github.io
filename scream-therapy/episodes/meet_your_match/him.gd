class_name Him
extends Node3D
## Whoever is in the house. He walks on his own feet, bends from the hips, breathes, and his sleeves follow his hands.
## Sitting on the end of your bed is a sculpture of its own, of which only the chest turns.
##
## be() puts him somewhere at once, for when nobody can see it. Everything after that takes its time: say what you want of him (bow, crouch, nod, turn, held...) and he gets there the way a body does.

signal stepped(at: Vector3)

const NECK := Vector3(0, 1.565, -.012)           # where his skull sits on it, standing
const SKULL := Vector3(0, .075, .022)            # and from there to the middle of his head
const SIT_NECK := Vector3(0, .637, .092)
const MOST := .84                                # no neck turns further than this
const ARM := [.281, .237]
const LEG := [.3601, .3921]
const REST_THUMB: Array[Vector3] = [Vector3(-.024, -.014, -.028), Vector3(-.040, -.020, -.058), Vector3(-.048, -.026, -.088), Vector3(-.050, -.032, -.112)]
const KNEES := [Vector3(.150, .175, .315), Vector3(-.150, .175, .315)]
const SOLES := {"him": [Vector3(0, 0, -.045), Vector3(0, .002, .095), Vector3(0, .024, .150)], "wes": [Vector3(0, 0, -.080), Vector3(0, 0, .170), Vector3(0, 0, .195)]}          # what he comes down on, what he rolls over, and what is last on the floor: socks, and rubber boots
const STRIDE := .56                              # how long a step is at one metre a second. It grows with the root of the speed

## Something with weight: it goes where it is told, but not at once.
class Slow:
	var x := 0.0
	var v := 0.0
	func go(to: float, quick: float, dt: float, now := false) -> float:
		if now: x = to; v = 0.0; return x
		var n := ceili(dt / .02)
		for i in n: v += (quick * quick * (to - x) - 2.0 * quick * v) * dt / n; x += v * dt / n
		return x

var pose := ""
var neck := NECK
var head: Node3D
var bow := 0.0                                   # bent over from the hips, radians
var crouch := 0.0                                # how far down on his haunches, metres
var twist := 0.0                                 # his shoulders, to his left
var nod := 0.0                                   # chin on the chest
var turn := 0.0
var tilt := 0.0
var stare := false                               # he looks at you
var close := 0.0                                 # his eyes
var wide := .35
var quick := 3.2                                 # how quickly he does all this
var held := {}                                   # a hand put somewhere by itself: 0 his left, 1 his right -> Transform3D in the scene
var fists := {}                                  # and how it is closed
var elbows := {}                                 # and where its elbow would rather be, seen from his chest
var hands: Array[Hand] = []
var _poses := {}
var _s: Skeleton3D
var _seat: Skeleton3D
var _b := {}
var _r := {}                                     # where the joints are to begin with
var _eyes: Array[Node3D] = []
var _lids: Array[ShaderMaterial] = []
var eye_size := 1.0
var _face: ShaderMaterial
var _slow := {}
var _t := 0.0
var _blink := 3.0
var _now := true
var _p: Player
var _was := Vector3.INF
var _v := Vector3.ZERO
var _foot := [Transform3D.IDENTITY, Transform3D.IDENTITY]
var _foot_from := [Transform3D.IDENTITY, Transform3D.IDENTITY]
var _swing := [-1.0, -1.0]
var _lasts := [.4, .4]                           # how long that step takes him
var _idle := 0.0
var _stood := [9.0, 9.0]                         # and since when a foot has been standing
var _tip := [0.0, 0.0]                           # how far its heel is up. Below nothing it is his toes
var _tip0 := [0.0, 0.0]
var _soles: Array = SOLES.him
var _haste := Vector3.ZERO                       # he is getting quicker, or slower
var _veer := 0.0                                 # how quickly he turns round, to his left
var _faced := 0.0
var _astride := Slow.new()                         # how far his left foot is in front of the right one
var _sunk := 0.0                                 # how far his hips are down, because a step needs it
var _sees := 0.0                                 # his eyes are on you
var _sought := false
var _about := [1.0, 1.0, 0.0, 0.0, 0.0]          # turning round to you: how far, in how many seconds, from where, by how much, and where he is now
var _hand := [Transform3D.IDENTITY, Transform3D.IDENTITY]
var _mix := [0.0, 0.0]
var _last: Array = [null, null]                  # where a hand was told to be, one picture ago
var _from := [Transform3D.IDENTITY, Transform3D.IDENTITY]
var _gone := [1.0, 1.0]                          # and how far it has come on its way to the new place
var _takes := [.3, .3]
var _reach := [.4, .4]
var _says := {}
var _saying: Array = []
var _said := 0.0
var _only := false
var _inside: Array[MeshInstance3D] = []          # his arms, as far as you can look into his sleeves

## whose: which head and body, and says: how his mouth goes with what he says.
func setup(who: Player, mats: Callable, whose := "him", says_ := "res://episodes/meet_your_match/says.json", skin := Color(.44, .33, .28), hand := "pale") -> void:
	_p = who; _soles = SOLES.get(whose, SOLES.him); _face = mats.call(whose + "_head"); _face.set_shader_parameter("face", 1.0)
	for k: String in ["body", "sit"] if whose == "him" else ["body"]: var n := Build.model(self, whose + "_" + k, mats.call(whose + "_" + k)); n.visible = false; _poses[k] = n; for q: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): q.custom_aabb = AABB(Vector3(-1.3, -.7, -1.3), Vector3(2.6, 2.7, 2.6))
	_s = _poses.body.find_children("*", "Skeleton3D", true, false)[0]; _seat = _poses.sit.find_children("*", "Skeleton3D", true, false)[0] if _poses.has("sit") else null
	for i in _s.get_bone_count(): var k := _s.get_bone_name(i); _b[k] = i; _r[k] = _s.get_bone_global_rest(i).origin
	for k in ["bow", "crouch", "twist", "nod", "turn", "tilt", "sway"]: _slow[k] = Slow.new()
	head = Node3D.new(); add_child(head); Build.model(head, whose + "_head", _face); var face := Node3D.new(); head.add_child(face); face.scale = Figure.HEAD
	var em := ShaderMaterial.new(); em.shader = load("res://core/eye.gdshader"); em.set_shader_parameter("iris", Color(.34, .40, .42)); em.set_shader_parameter("sore", .30); em.set_shader_parameter("pupil", .20); var ball := SphereMesh.new(); ball.radius = Figure.BALL; ball.height = Figure.BALL * 2.0; ball.radial_segments = 26; ball.rings = 15
	for sx: float in [1.0, -1.0]:
		var c := Vector3(Figure.EYES_AT.x * sx, Figure.EYES_AT.y, Figure.EYES_AT.z); _eyes.append(Build.mesh(face, ball, c, em))
		for sd: float in [1.0, -1.0]:
			var m := ShaderMaterial.new(); m.shader = load("res://core/eyelid.gdshader"); m.set_shader_parameter("side", sd); m.set_shader_parameter("skin", skin); m.set_shader_parameter("radius", Figure.BALL * 1.10); m.set_shader_parameter("worn", .55)
			var g := PlaneMesh.new(); g.size = Vector2.ONE; g.subdivide_width = 16; g.subdivide_depth = 8; var l := Build.mesh(face, g, c, m); l.custom_aabb = AABB(Vector3.ONE * -.03, Vector3.ONE * .06); _lids.append(m)
	for i in 2: var h := Hand.new(); add_child(h); h.setup(i == 0); h.tone(hand); h.set_process(false); hands.append(h)
	var arm := CylinderMesh.new(); arm.top_radius = .0255; arm.bottom_radius = .038; arm.height = .110; arm.radial_segments = 20; arm.rings = 1
	for i in 2: var q := Build.mesh(self, arm, Vector3.ZERO, Mat.plain(skin * Color(.80, .74, .70), .8)); q.visible = false; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _inside.append(q)
	_says = JSON.parse_string(FileAccess.get_file_as_string(says_)); gone()

func gone() -> void:
	for q in _inside: q.visible = false
	pose = ""; held.clear(); fists.clear(); elbows.clear(); head.visible = false; _saying = []; for k in _poses: _poses[k].visible = false
func be(what: String, at: Vector3, yaw: float) -> void:
	pose = what; position = at; rotation = Vector3(0, yaw, 0); _about[0] = 1.0; held.clear(); fists.clear(); elbows.clear(); bow = 0.0; crouch = 0.0; twist = 0.0; nod = 0.0; turn = 0.0; tilt = 0.0; stare = false; close = 0.0; wide = .35; quick = 3.2; head.visible = true; _now = true; _saying = []
	for k: String in _poses: (_poses[k] as Node3D).visible = k == {"stand": "body", "sit": "sit"}[what]; near_flame(false); only_shadow(false)
## At once when nobody has seen him yet. Otherwise he turns round to you, on his feet.
func face_you() -> void:
	var d := _p.eye() - global_position; var to := atan2(d.x, d.z)
	if _now or pose != "stand": rotation.y = to; return
	var by := wrapf(to - rotation.y, -PI, PI); _about = [0.0, .60 + .45 * absf(by), rotation.y, by, rotation.y]
func mouth() -> Vector3: return head.global_transform * Vector3(0, -.065, .12)

## With a flame in his hand they are too near it for shadows, and have a light of their own.
func near_flame(yes: bool) -> void: for h in hands: h._mesh.layers = 2 if yes else 1; h.shades(not yes)
## Nothing to be seen of him but what he keeps the light from.
func only_shadow(yes: bool) -> void:
	_only = yes; var how := GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if yes else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for n: Node in _poses.values() + [head]: for q: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): q.cast_shadow = how
	for h in hands: h._mesh.cast_shadow = how
	for e in _eyes: e.visible = not yes
	(_eyes[0].get_parent() as Node3D).visible = not yes

## His mouth goes along with it.
func says(id: String) -> void: _saying = _says.get(id, []); _said = 0.0

## A hand of his by where the wrist is, where the fingers point and where the back of it looks.
static func wrist(left: bool, at: Vector3, fingers: Vector3, back: Vector3) -> Transform3D:
	var z := -fingers.normalized(); var y := (back - z * back.dot(z)).normalized(); var x := y.cross(z); return Transform3D(Basis(-x if left else x, y, z), at)

# ---------------------------------------------------------------- bones

static func _arc(a: Vector3, b: Vector3) -> Basis:
	var x := a.cross(b); if x.length() < .0001: return Basis.IDENTITY
	return Basis(x.normalized(), a.angle_to(b))
## Where the joint between two bones goes, bending towards pole.
static func _joint(a: Vector3, b: Vector3, long: Array, pole: Vector3) -> Vector3:
	var d := b - a; var L := clampf(d.length(), .06, (long[0] + long[1]) * .9985); var u := d.normalized(); var x: float = (long[0] * long[0] - long[1] * long[1] + L * L) / (2.0 * L); var q := (pole - u * pole.dot(u)).normalized(); return a + u * x + q * sqrt(maxf(long[0] * long[0] - x * x, 0.0))
func _bone(k: String, g: Transform3D, parent: Transform3D) -> void: var l := parent.affine_inverse() * g; _s.set_bone_pose_position(_b[k], l.origin); _s.set_bone_pose_rotation(_b[k], l.basis.get_rotation_quaternion())

func _stand(dt: float) -> Transform3D:
	var walk := Vector3(_v.x, 0, _v.z).length(); var run := smoothstep(1.4, 2.3, walk); var b := _s_(&"bow", bow, dt); var cr := _s_(&"crouch", crouch, dt); var tw := _s_(&"twist", twist + .30 * _s_x("turn"), dt)
	var side := .011 * sin(_t * .71) + .006 * sin(_t * 1.13 + 1.0); var lean := _s_(&"sway", side + .020 * ((1.0 if _swing[1] >= 0.0 else 0.0) - (1.0 if _swing[0] >= 0.0 else 0.0)), dt, 6.0)          # his weight goes over to the leg he stands on
	var air := sin(_t * 1.55); var inv := global_transform.affine_inverse(); var ap := _astride.go((inv * (_foot[0] as Transform3D).origin).z - (inv * (_foot[1] as Transform3D).origin).z, 16.0, dt, _now); var hy := -.17 * ap - .06 * _veer          # a hip goes with its foot, and the shoulders the other way. When he turns round they are there before his feet
	var H := Transform3D(Basis(Vector3.UP, hy) * Basis(Vector3.RIGHT, b * .30 + .05 * run) * Basis(Vector3.BACK, -lean * 1.1), _r.hips + Vector3(lean, -cr - .014 * b, -.13 * sin(b)))
	var low := 0.0; var bob := 0.0; var round_off := lerpf(.006, .016, clampf(walk * 2.5, 0.0, 1.0))
	for i in 2:
		var h: Vector3 = H * (_r["leg_l" if i == 0 else "leg_r"] - _r.hips); var a := inv * _sole(i) * Vector3(0, _r.foot_l.y, _r.foot_l.z); var far := h.z - a.z; var w := 1.0 if _swing[i] < 0.0 else 1.0 - smoothstep(0.0, .30, _swing[i]) + smoothstep(.80, 1.0, _swing[i])
		var n := lerpf(-.05, h.y - a.y - sqrt(maxf(.5641 - (h.x - a.x) * (h.x - a.x) - far * far, .04)), w); var e := clampf(.5 + .5 * (n - low) / round_off, 0.0, 1.0); low = lerpf(low, n, e) + round_off * e * (1.0 - e)
		if _swing[i] < 0.0: bob = .055 * run * (1.0 - smoothstep(0.0, .32, absf(far)))
	low = clampf(low, 0.0, .20) + bob; _sunk = low if low > _sunk or _now else lerpf(_sunk, low, 1.0 - exp(-dt * 16.0)); H.origin.y -= _sunk          # he comes down as far as his legs have to reach, and on to the leg when he runs
	tw += .27 * ap + .11 * _veer; var S := H * Transform3D(Basis(Vector3.RIGHT, b * .35 + .03 * minf(walk, 1.0) + .07 * run) * Basis(Vector3.UP, tw * .4) * Basis(Vector3.BACK, lean * .7), _r.spine - _r.hips)
	var C := S * Transform3D(Basis(Vector3.RIGHT, b * .35 + .05 * run - .008 * air) * Basis(Vector3.UP, tw * .6), _r.chest - _r.spine + Vector3(0, .0016 * air, 0))
	_bone("hips", H, Transform3D.IDENTITY); _bone("spine", S, H); _bone("chest", C, S)
	for i in 2:
		var k := "l" if i == 0 else "r"; var out := 1.0 if i == 0 else -1.0
		# legs
		var a: Vector3 = H * (_r["leg_" + k] - _r.hips); var f := inv * _sole(i); var e := f * Vector3(0, _r["foot_" + k].y, _r["foot_" + k].z); if e.distance_to(a) > .7505: e = a + (e - a).normalized() * .7505
		var kn := _joint(a, e, LEG, inv.basis * (_foot[i] as Transform3D).basis * Vector3(out * .12, 0, 1)); var d1: Vector3 = _r["shin_" + k] - _r["leg_" + k]; var d2: Vector3 = _r["foot_" + k] - _r["shin_" + k]; var R1 := _arc(H.basis * d1, kn - a) * H.basis; var R2 := _arc(R1 * d2, e - kn) * R1; var A := Transform3D(R1, a); var B := Transform3D(R2, kn)
		_bone("leg_" + k, A, H); _bone("shin_" + k, B, A); _bone("foot_" + k, Transform3D(f.basis, e), B)
		# arms
		var sh: Vector3 = C * (_r["arm_" + k] - _r.chest); var go := clampf(-out * ap * (.34 + .12 * minf(walk, 1.2) + .47 * run), -.8, .8) + .012 * sin(_t * .63 + 2.0 * i); var up := lerpf(-.125, -.24, run) + go; var fl := lerpf(.52 + .50 * maxf(go, 0.0), 1.55 + .35 * go, run)          # an arm goes with the other leg, and when he runs it is bent
		var ch := up + atan2(.237 * sin(fl), .281 + .237 * cos(fl)); var ln := sqrt(.1351 + .1332 * cos(fl)) - .012; var hang := sh + Vector3(out * (lerpf(.050, .015, run) + .004 * sin(_t * .9 + i)), -ln * cos(ch), ln * sin(ch)); var fo := up + fl - .24 * (1.0 - run)
		var free := global_transform * wrist(i == 0, hang, Vector3(-.12 * out, -cos(fo), sin(fo)), Vector3(out, 0, .12)); var to := free
		var was: float = _mix[i]; if (was <= 0.0 and held.has(i)) or (was >= 1.0 and not held.has(i)): _reach[i] = clampf(.26 + .75 * free.origin.distance_to((held[i] as Transform3D).origin if held.has(i) else (_hand[i] as Transform3D).origin), .30, .85) * 3.2 / clampf(quick, 1.8, 6.0)
		_mix[i] = (1.0 if held.has(i) else 0.0) if _now else move_toward(_mix[i], 1.0 if held.has(i) else 0.0, dt / _reach[i])
		if held.has(i):
			# a new place is somewhere he has to reach for
			var h: Transform3D = held[i]
			if _now or was <= 0.0 or _last[i] == null: _gone[i] = 1.0
			else:
				var l: Transform3D = _last[i]; var off_ := h.origin.distance_to(l.origin); var bent := maxf(h.basis.z.angle_to(l.basis.z), h.basis.y.angle_to(l.basis.y))
				if off_ > maxf(.030, 2.6 * dt) or bent > maxf(.25, 12.0 * dt): _from[i] = _hand[i]; _gone[i] = 0.0; _takes[i] = clampf(.24 + .75 * _hand[i].origin.distance_to(h.origin) + .10 * bent, .26, .80) * 3.2 / maxf(quick, 3.2)
			_last[i] = h; _gone[i] = minf(_gone[i] + dt / _takes[i], 1.0); var k_: float = _gone[i]; _hand[i] = h if k_ >= 1.0 else _carries(_from[i], h, k_, i == 0, C)
		if _mix[i] > 0.0: to = _carries(free, _hand[i], _mix[i], i == 0, C)
		var W := inv * to; var fwd := (W.basis * Vector3(0, 0, -1)).normalized(); var end := W.origin + fwd * .014
		var far := end - sh; if far.length() > .50: sh += far.normalized() * minf(far.length() - .50, .055)                                                   # the shoulder comes along
		var past := sh.distance_to(end) - .516; if past > 0.0: var back := (end - sh).normalized() * past; end -= back; to.origin -= global_basis * back                                     # and no hand comes off its arm
		var pole: Vector3 = C.basis * (elbows.get(i, Vector3(out * .55, -.9, -.50)) as Vector3); var el := _elbow(i, sh, end, pole, fwd, C, dt); d1 = _r["fore_" + k] - _r["arm_" + k]; d2 = _open(i) ; R1 = _arc(C.basis * d1, el - sh) * C.basis; R2 = _arc(R1 * d2, end - el) * R1
		var ax := (end - el).normalized(); var ref := (R2 * Vector3(out, 0, 0)); ref = (ref - ax * ref.dot(ax)).normalized(); var bk := W.basis * Vector3.UP; bk = (bk - ax * bk.dot(ax)); var roll := 0.0 if bk.length() < .1 else ref.signed_angle_to(bk.normalized(), ax)
		_inside[i].visible = head.visible and not _only; _inside[i].layers = hands[i]._mesh.layers; var sx_ := R2 * Vector3(out, 0, 0); sx_ = (sx_ - ax * sx_.dot(ax)).normalized(); _inside[i].transform = Transform3D(Basis(sx_, ax, sx_.cross(ax) * .84), end - ax * .062)
		_bone("arm_" + k, Transform3D(R1, sh), C); _bone("fore_" + k, Transform3D(R2, el), Transform3D(R1, sh)); _bone("cuff_" + k, Transform3D(Basis(ax, clampf(roll, -1.5, 1.5) * .7) * R2, el), Transform3D(R2, el))
		if held.has(i) or _mix[i] < .5: _closes(i, fists[i] if fists.has(i) else Hand.closed(.24 + .04 * sin(_t * .8 + i) + .8 * run, .42 + .05 * sin(_t * .53 + 2.0 * i) + .7 * run, .24 + .3 * run, REST_THUMB), dt)
		hands[i].pinned = to
	return C * Transform3D(Basis.IDENTITY, neck - _r.chest)
## His fingers take a moment to close as well.
var _fist: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
func _closes(i: int, to: PackedVector3Array, dt: float) -> void:
	var o := _fist[i]; var k := 1.0 - exp(-dt * 13.0)
	if _now or o.size() != to.size(): o = to.duplicate()
	else: for j in to.size(): o[j] = o[j].lerp(to[j], k)
	_fist[i] = o; hands[i].clasp = o
## His elbow is where it was asked to be, unless his wrist would have to bend further than a wrist does: then the whole forearm comes round.
var _round := [Slow.new(), Slow.new()]
func _elbow(i: int, sh: Vector3, end: Vector3, pole: Vector3, fwd: Vector3, C: Transform3D, dt: float) -> Vector3:
	var u := (end - sh).normalized(); var best := 0.0; var out := 1.0 if i == 0 else -1.0; var e0 := _joint(sh, end, ARM, pole); var bend := (end - e0).angle_to(fwd)
	if bend > .85:
		var least := INF
		for k in range(-12, 13):
			var a := k * .16; var e := _joint(sh, end, ARM, pole.rotated(u, a)); var w := (end - e).angle_to(fwd); var l := C.affine_inverse() * e; var c := pow(maxf(w - .55, 0.0), 2.0) + .035 * a * a + 6.0 * maxf(.12 - out * l.x, 0.0) * (1.0 if l.z < .12 else .2) + .25 * maxf(l.y - .20, 0.0) * 4.0
			if c < least: least = c; best = a
	return _joint(sh, end, ARM, pole.rotated(u, _round[i].go(best, 7.0, dt, _now)))
static func _open(i: int) -> Vector3: return .237 * Vector3((1.0 if i == 0 else -1.0) * sin(.62), -cos(.62), .10)
## From one place to another, for a hand that may be a mirror of one.
static func _between(a: Transform3D, b: Transform3D, k: float, left: bool) -> Transform3D:
	var f := Basis.from_scale(Vector3(-1, 1, 1)) if left else Basis.IDENTITY; var q := Quaternion((a.basis * f).orthonormalized()).slerp(Quaternion((b.basis * f).orthonormalized()), k); return Transform3D(Basis(q) * f, a.origin.lerp(b.origin, k))
## The same for the way of a whole hand, which is slow, quick, slow, and never quite straight: it goes round a little, away from him. u is how much of the time is over.
func _carries(a: Transform3D, b: Transform3D, u: float, left: bool, C: Transform3D) -> Transform3D:
	var o := _between(a, b, Moves.soft(u), left); var way := b.origin - a.origin; var far := way.length(); if far < .03 or u >= 1.0: return o
	var n := global_basis * (C.basis * Vector3(.7 if left else -.7, .35, .75)); n -= way * (n.dot(way) / (far * far)); o.origin += n.normalized() * minf(far, .5) * .10 * (16.0 * u * u * (1.0 - u) * (1.0 - u)); return o
func _s_(k: StringName, to: float, dt: float, how := 0.0) -> float: return _slow[String(k)].go(to, how if how > 0.0 else quick, dt, _now)
func _s_x(k: String) -> float: return _slow[k].x

func _sit(dt: float) -> Transform3D:
	var tw := _s_(&"twist", twist + .38 * _s_x("turn"), dt); var c: Vector3 = _seat.get_bone_global_rest(1).origin; var B := Basis(Vector3.UP, tw) * Basis(Vector3.RIGHT, _s_(&"bow", bow, dt) - .010 * sin(_t * 1.55)); _seat.set_bone_pose_rotation(1, B.get_rotation_quaternion())
	for i in 2: var out := 1.0 if i == 0 else -1.0; hands[i].clasp = Hand.closed(.32 + .03 * sin(_t * .7 + i), .38, .20, REST_THUMB); hands[i].pinned = global_transform * wrist(i == 0, KNEES[i], Vector3(.05 * out, -.42, 1), Vector3(.15 * out, 1, .4))
	return Transform3D(B, c + B * (SIT_NECK - c))

## He puts one foot in front of the other, and neither slides. A step is as long as people take them who are as quick as he is, and unless he runs he has both feet on the floor in between.
func _feet(dt: float) -> void:
	var v := Vector3(_v.x, 0, _v.z); var q := v.length(); var long := STRIDE * lerpf(.62, 1.0, clampf(v.dot(global_basis.z) / maxf(q, .02), 0.0, 1.0)); var lead := v * minf(long * .5 / sqrt(maxf(q, .02)), .28 / maxf(q, .02))          # sideways and backwards he takes smaller ones
	var off := [0.0, 0.0]; var round_ := [0.0, 0.0]; var behind := [0.0, 0.0]; var need := [0.0, 0.0]; var stretched := [0.0, 0.0]
	_idle = 0.0 if _now or q > .06 or absf(_veer) > .12 else _idle + dt; var settles := smoothstep(.15, .7, _idle)          # he has stopped, and his feet come together
	for i in 2:
		var at := _beside(i); if _now: _foot[i] = at; _swing[i] = -1.0; _stood[i] = 9.0; _tip[i] = 0.0; continue
		var f: Transform3D = _foot[i]; var d := at.origin - f.origin; var out := 1.0 if i == 0 else -1.0; behind[i] = d.dot(at.basis.z); stretched[i] = Vector2(d.x, d.z).length(); d += lead; d.y = 0.0; off[i] = d.length() * (1.0 if d.dot(at.basis.z) > -.02 else lerpf(.62, 1.0, settles)); round_[i] = f.basis.z.angle_to(at.basis.z)
		need[i] = off[i] + .2 * round_[i] + .03 * signf(out * _veer) * minf(absf(_veer) * 4.0, 1.0) + .03 * clampf(out * v.dot(at.basis.x) * 8.0, -1.0, 1.0)          # the foot on the side he turns to is the first
	if _now: return
	var fast := smoothstep(1.4, 2.3, q); var stiff: float = .113 / (_soles[1].z + .018); var pick := 0 if (need[0] >= need[1] and _swing[0] < 0.0) or _swing[1] >= 0.0 else 1; var o := 1 - pick; var pace := maxf(q + .7 * absf(_veer), maxf(round_[pick] * .8, off[pick] * .9)); var every := long / sqrt(maxf(pace, .05)); var both := clampf(lerpf(.25, -.32, smoothstep(.3, 2.4, pace)) * every, -.12, .34)
	var since: float = _stood[o] if _swing[o] < 0.0 else -(1.0 - _swing[o]) * _lasts[o]
	if _swing[pick] < 0.0 and (off[pick] > lerpf(.105, .045, settles) or round_[pick] > lerpf(.42, .18, settles)) and stretched[pick] >= .30 * fast and since >= (both if stretched[pick] < .36 else minf(both, 0.0)): _swing[pick] = 0.0; _lasts[pick] = clampf(every - both, .36, .60); _foot_from[pick] = _foot[pick]; _tip0[pick] = _tip[pick]
	for i in 2:
		if _swing[i] < 0.0:          # it stands: the toes come down, and later the heel goes up, because the rest of him is somewhere else by then
			_stood[i] += dt; _tip[i] = move_toward(_tip[i], (.54 + .30 * fast) * stiff * smoothstep(.05, .42, behind[i]) * smoothstep(.05, .30, q), dt * (1.6 if _tip[i] < 0.0 else 4.5)); continue
		if pace > .6: _lasts[i] = minf(_lasts[i], clampf(every - both, .36, .60))          # he is in more of a hurry than when he lifted it
		_swing[i] += dt / _lasts[i]; var u: float = minf(_swing[i], 1.0); var left: float = (1.0 - u) * _lasts[i]; var slows := v.dot(_haste) / maxf(q, .05); var till := left if slows > -.01 else minf(left, -q / slows); var then := maxf(q + slows * till, 0.0)          # where he will be when it comes down
		var to := _beside(i); to.origin += v / maxf(q, .02) * (q * till + .5 * slows * till * till + minf(long * .5 * sqrt(then), .28)); to.basis = to.basis * Basis(Vector3.UP, clampf(_veer * left, -.7, .7))
		var from: Transform3D = _foot_from[i]; var g := from.interpolate_with(to, Moves.curve(Moves.FAR, u)); var d := from.origin.distance_to(to.origin); var most := clampf(.12 + .50 * d, .12, .56) + .30 * fast; var toes := clampf(.24 * d - .02, 0.0, .17)
		g.origin.y += (.016 + .030 * minf(d / .7, 1.0) + .06 * fast) * Moves.curve(Moves.CLEAR, u); _foot[i] = g; _tip[i] = most * Moves.curve(Moves.HEEL_UP, u) - toes * Moves.curve(Moves.TOES_UP, u) + (_tip0[i] - most * Moves.HEEL_UP[0]) * (1.0 - smoothstep(0.0, .35, u))
		if _swing[i] >= 1.0: _swing[i] = -1.0; _stood[i] = 0.0; _foot[i] = to; stepped.emit(to.origin)
## Where a foot belongs when he stands.
func _beside(i: int) -> Transform3D: return global_transform.orthonormalized() * Transform3D(Basis(Vector3.UP, .12 if i == 0 else -.12), Vector3(.094 if i == 0 else -.094, 0, 0))
## And how it is there: it rolls over the ball of the foot, and comes down on its heel.
func _sole(i: int) -> Transform3D:
	var t: float = _tip[i]; var pin: Vector3 = _soles[1 if t > 0.0 else 0]; var B := Basis(Vector3.RIGHT, minf(t, .38)); var R := Basis(Vector3.RIGHT, t); var o := pin - B * pin; if t > .38: o += B * _soles[2] - R * _soles[2]
	return (_foot[i] as Transform3D) * Transform3D(R, o)

func _process(dt: float) -> void:
	dt = minf(dt, .05); _t += dt
	if pose == "": for h in hands: h.pinned = null; h.update(Transform3D.IDENTITY, dt)
	if pose == "": return
	if _about[0] < 1.0:
		if absf(wrapf(rotation.y - _about[4], -PI, PI)) > .002: _about[0] = 1.0          # somebody else is turning him
		else: _about[0] = minf(_about[0] + dt / _about[1], 1.0); _about[4] = _about[2] + _about[3] * Moves.soft(_about[0]); rotation.y = _about[4]
	if _now: _was = global_position; _faced = rotation.y; _v = Vector3.ZERO; _haste = Vector3.ZERO; _veer = 0.0
	var v0 := _v; _v = _v.lerp((global_position - _was) / maxf(dt, .001), 1.0 - exp(-dt * 9.0)); _haste = _haste.lerp((_v - v0) / maxf(dt, .001), 1.0 - exp(-dt * 9.0)); _was = global_position
	_veer = lerpf(_veer, clampf(wrapf(rotation.y - _faced, -PI, PI) / maxf(dt, .001), -2.6, 2.6), 1.0 - exp(-dt * 10.0)); _faced = rotation.y
	if pose == "stand": _feet(dt)
	var N := _stand(dt) if pose == "stand" else _sit(dt)
	# his head goes where he looks, and the neck stays in its collar
	var a_turn := turn; var a_nod := nod
	if stare: var to := (global_transform * Transform3D(N.basis, N * SKULL)).affine_inverse() * _p.eye(); a_turn = clampf(atan2(to.x, to.z), -MOST, MOST); a_nod = clampf(-atan2(to.y, Vector2(to.x, to.z).length()), -.62, .55) + nod
	var R := Basis(Vector3.UP, clampf(_s_(&"turn", a_turn + .012 * sin(_t * .47), dt) + (.21 * _veer - .10 * _astride.x if pose == "stand" else 0.0), -1.1, 1.1)) * Basis(Vector3.RIGHT, _s_(&"nod", a_nod + .010 * sin(_t * .61 + 1.0), dt)) * Basis(Vector3.BACK, _s_(&"tilt", tilt + .008 * sin(_t * .39), dt)); head.transform = Transform3D(N.basis * R, N.origin + N.basis * (R * SKULL)); _face.set_shader_parameter("nape", R.inverse())
	_said += dt; var i_ := _said * 30.0; var j := 0.0; if i_ < _saying.size() - 1: j = lerpf(_saying[int(i_)], _saying[int(i_) + 1], fmod(i_, 1.0))
	_face.set_shader_parameter("jaw", j)
	_blink -= dt; var shut := 0.0
	if _blink < .16: shut = sin(clampf(_blink / .16, 0.0, 1.0) * PI)
	if _blink < 0.0: _blink = randf_range(5.0, 11.0)
	for m in _lids: m.set_shader_parameter("close", maxf(close, shut)); m.set_shader_parameter("wide", wide)
	# his eyes are on you as long as he can turn them that far. They jump, but even that takes a tenth of a second
	var you := (_eyes[0].get_parent() as Node3D).global_transform.affine_inverse() * _p.eye(); var aside := absf(atan2(you.x, you.z)); _sought = aside < (.90 if _sought else .78); _sees = (1.0 if _sought else 0.0) if _now else move_toward(_sees, 1.0 if _sought else 0.0, dt * 10.0); var on := smoothstep(0.0, 1.0, _sees)
	for e in _eyes: var to := you - e.position; e.basis = Basis(Vector3.UP, clampf(atan2(to.x, to.z), -.80, .80) * on) * Basis(Vector3.RIGHT, -clampf(atan2(to.y, Vector2(to.x, to.z).length()), -.60, .60) * on) * Basis.from_scale(Vector3.ONE * eye_size)
	for h in hands: h.update(Transform3D.IDENTITY, dt)
	_now = false
