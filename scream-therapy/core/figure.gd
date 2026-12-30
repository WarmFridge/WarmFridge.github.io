class_name Figure
extends Person
## Someone from their scarf to their boots. Where their feet and hands go is worked out as it happens, so they can walk, push, flail and fall anywhere.
## They stand on their origin, facing +z.

enum { HANG, BRACE, FLAIL, WARD, EYES, REACH, LIMP, OUT, POINT }
const HEAD := Vector3(1.36, 1.03, 1.16)          # a little larger than life
const EYES_AT := Vector3(.0345, .0095, .0718)
const BALL := .0158
const THIGH := Vector3(.095, .930, .0)
const KNEE := Vector3(.102, .500, .012)
const ANKLE := Vector3(.108, .085, -.012)
const SOLES := [Vector3(0, 0, -.050), Vector3(0, 0, .142), Vector3(0, .016, .182)]          # what a boot comes down on, what it rolls over, and what is last on the floor

signal stepped(at: Vector3)               # and a foot has come down there
var arms := HANG
var brace: Array[Transform3D] = [Transform3D(), Transform3D()]          # in the world: left, right
var braced := [.10, .10]                 # and how far the fingers are closed there
var reach_for := Vector3.ZERO
var quick := 9.0                         # how fast her hands go where they are wanted
var hips_by := Vector3.ZERO              # how far the hips are from standing
var tip := 0.0                           # and how far they are tipped forward
var side := 0.0                          # leaning over to one side
var sat := 0.0:                          # 1: on the floor with her legs out, and the coat in her lap (tools/build_farmer_lap.py)
	set(v): sat = v; if _cloth != null and _cloth.get_blend_shape_count() > 0: _cloth.set_blend_shape_value(0, v)
var _cloth: MeshInstance3D
var limp := 0.0                          # 1: the head hangs, and nobody is looking
var loll := Vector2(.35, .55)            # which way: over, forward
var stance: Array[Vector2] = [Vector2(.115, .03), Vector2(-.115, -.02)]
var shout := 0.0                         # the mouth, when there are no words in it
var fear := 0.0
var hurt := 0.0
var drowse := 0.0                        # eyelids coming down
var point_with := 0                      # 0 her left hand, 1 her right
var _nod := 0.0
var _aside := 0.0                        # how far her head is turned
var _jolt := 0.0
var _jolt_v := 0.0

var skull: Node3D
var balls: Array[MeshInstance3D] = []
var iris := Color(.30, .40, .40)

var _mb: ShaderMaterial
var _mh: ShaderMaterial
var _hair: Node3D
var _hold: Array[Transform3D] = [Transform3D(), Transform3D()]
var _way := [Moves.Glide.new(), Moves.Glide.new()]          # what is left of the way each hand is on
var _from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]          # where it set off, and how it was held
var _held: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _aim: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _shut := [.4, .4]
var _does := [-1, -1]                    # what it is doing
var _for := [Vector3.ZERO, Vector3.ZERO]          # and where it was sent to do that
var _goes: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]          # how quick it is
var _pointing := 0.0
var _pace := Moves.Pace.new()            # how they walk, and where their feet are
var _was := Vector3.INF
var _faced := 0.0
var _eases := {}
var _hips := Moves.Drift.new()
var supple := 6.0                        # how quickly the trunk gets to where it is wanted
var _say := ""
var _said := 0.0
var _jaw := 0.0
var _afraid := 0.0
var _started := false
var _gone := [false, false]

static func skin_of(id: String) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://core/people.gdshader")
	for k in ["a", "n", "r"]: m.set_shader_parameter("tex_" + k, load("res://art/%s_%s.png" % [id, k]))
	m.set_shader_parameter("tex_b", load("res://art/%s_b_a.png" % id)); return m

func dress(who: String, lids: Color) -> void:
	_mb = skin_of(who + "_body"); var b := Build.model(self, who + "_body", _mb); _s = b.find_children("*", "Skeleton3D", true, false)[0]
	_cloth = b.find_children("*", "MeshInstance3D", true, false)[0]; _cloth.custom_aabb = AABB(Vector3(-1.4, -.4, -1.4), Vector3(2.8, 2.8, 2.8))
	for i in _s.get_bone_count(): _b[_s.get_bone_name(i)] = i; _rest[_s.get_bone_name(i)] = _s.get_bone_global_rest(i).origin
	_head = Node3D.new(); add_child(_head); skull = Node3D.new(); _head.add_child(skull); skull.scale = HEAD; _mh = skin_of(who + "_head"); _mh.set_shader_parameter("head", true); Build.model(skull, who + "_head", _mh)
	var hm := ShaderMaterial.new(); hm.shader = load("res://core/hair.gdshader"); _hair = Build.model(skull, who + "_hair", hm)
	var em := ShaderMaterial.new(); em.shader = load("res://core/eye.gdshader"); em.set_shader_parameter("iris", iris); em.set_shader_parameter("sore", .8); var ball := SphereMesh.new(); ball.radius = BALL; ball.height = BALL * 2.0; ball.radial_segments = 26; ball.rings = 15
	for sx: float in [1.0, -1.0]:
		var c := Vector3(EYES_AT.x * sx, EYES_AT.y, EYES_AT.z); var e := Build.mesh(skull, ball, c, em); _eyes.append(e); balls.append(e)
		for sd: float in [1.0, -1.0]:
			var m := ShaderMaterial.new(); m.shader = load("res://core/eyelid.gdshader"); m.set_shader_parameter("side", sd); m.set_shader_parameter("skin", lids); m.set_shader_parameter("radius", BALL * 1.10); m.set_shader_parameter("worn", 1.0)
			var g := PlaneMesh.new(); g.size = Vector2.ONE; g.subdivide_width = 16; g.subdivide_depth = 8; var l := Build.mesh(skull, g, c, m); l.custom_aabb = AABB(Vector3.ONE * -.03, Vector3.ONE * .06); l.set_meta("eye", 0 if sx > 0.0 else 1); _lids.append(m)
	for n in [_head, b]: for q in n.find_children("*", "GeometryInstance3D", true, false): (q as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func set_all(k: String, v) -> void: _mb.set_shader_parameter(k, v); _mh.set_shader_parameter(k, v)
func mats() -> Array: return [_mb, _mh]
## An eye that is no longer hers.
func pluck(i: int) -> void:
	_gone[i] = true; balls[i].visible = false
	for l in skull.get_children(): if l.get_meta("eye", -1) == i: l.visible = false
func whole() -> void:
	_gone = [false, false]; for b in balls: b.visible = true
	for l in skull.get_children(): if l.has_meta("eye"): l.visible = true
func eye_at(i: int) -> Vector3: return balls[i].global_position
func bone(n: String) -> Transform3D: return global_transform * _s.get_bone_global_pose(_b[n])
func mouth_at() -> Vector3: return skull.global_transform * Vector3(0, -.066, .095)
func speak(id: String) -> void: _say = id; _said = 0.0
func jolt(k := 1.0) -> void: _jolt_v += k * 2.6
## Everything back to simply standing there.
func ease_up() -> void: arms = HANG; lean = 0.0; tip = 0.0; side = 0.0; hips_by = Vector3.ZERO; quick = 5.0; stance = [Vector2(.115, .03), Vector2(-.115, -.02)]
func walks() -> float: return _pace.v.length()          # how quick they are, in metres a second
func stand_still() -> void: _was = Vector3.INF; _started = false; _look = Vector3.ZERO

func _process(dt: float) -> void:
	if not is_visible_in_tree() or dt <= 0.0: return
	dt = minf(dt, .05); _t += dt; var now := not _started; var here := global_position; var faces := global_rotation.y; if _was == Vector3.INF or _was.distance_to(here) > .6: _was = Vector3.INF
	var js := minf(dt, .03); _jolt_v += (-_jolt * 120.0 - _jolt_v * 11.0) * js; _jolt += _jolt_v * js; var up := 1.0 - sat; var size := global_basis.get_scale().x; var inv := global_transform.affine_inverse()
	_pace.feel(dt, here, faces, _was == Vector3.INF); var walk := minf(_pace.v.length(), 1.6) * up; var narrow := lerpf(1.0, .62, smoothstep(.3, 1.0, walk))
	for i in 2: _pace.rest[i] = Transform3D(Basis(Vector3.UP, .20 if i == 0 else -.20), Vector3(stance[i].x * narrow, 0, stance[i].y)); _pace.soles[i] = SOLES[i] * size
	_pace.soles[2] = SOLES[2] * size; if sat < .02 or _was == Vector3.INF: _pace.on(dt, global_transform, _was == Vector3.INF)          # whoever falls does not take a step
	_was = here
	for i in 2: if _pace.landed[i]: stepped.emit(_pace.foot[i].origin)
	# The hips go with the foot that is in front, the shoulders the other way, and the weight is over the leg that stands.
	var pace := _ease("astride", clampf((inv * _pace.foot[0].origin).z - (inv * _pace.foot[1].origin).z, -.8, .8), 26.0, dt, now) * up; var veer := _pace.veer * up; var k := 2.6 * supple
	var lean_ := _ease("lean", lean, k, dt, now); var tip_ := _ease("tip", tip, k, dt, now); var side_ := _ease("side", side, k, dt, now); var by := _hips.go(hips_by, k, dt, now); var over := _ease("over", .021 * ((1.0 if _pace.swing[1] >= 0.0 else 0.0) - (1.0 if _pace.swing[0] >= 0.0 else 0.0)) * up, 13.0, dt, now)
	var br := sin(_t * (1.45 + 2.4 * fear)) * (.008 + .010 * fear) * (1.0 - limp); var sway := Vector3(sin(_t * .61) * .006, 0, sin(_t * .43 + 1.0) * .006) * up * (1.0 - limp); var fwd := lean_ + walk * .05 - _jolt
	var look_ := inv * look; var hy := twist - .15 * pace - .06 * veer; var tw := .25 * pace + .11 * veer + _ease("glance", clampf((absf(_aside) - .40) * .45, 0.0, .34) * signf(_aside) * up * (1.0 - limp), 9.0, dt, now)
	var g := {}; var H := Transform3D(Basis(Vector3.UP, hy) * Basis(Vector3.RIGHT, tip_) * Basis(Vector3.BACK, side_ * .25 + over * 1.6), _rest["hips"] + by + sway + Vector3(over, 0, 0)); var down := Vector3(0, ANKLE.y * size, 0)
	if up > 0.0: H.origin.y -= _pace.sinks(H * (_rest["thighL"] - _rest["hips"]), inv * (_pace.sole(0) * down), H * (_rest["thighR"] - _rest["hips"]), inv * (_pace.sole(1) * down), .8440, dt, now) * up
	g["hips"] = H; g["spine"] = _child(H, "hips", "spine", Basis(Vector3.UP, hy + tw * .45) * Basis(Vector3.RIGHT, lerpf(tip_, fwd, .5)) * Basis(Vector3.BACK, side_ * .6)); g["chest"] = _child(g["spine"], "spine", "chest", Basis(Vector3.UP, hy + tw) * Basis(Vector3.RIGHT, fwd + br) * Basis(Vector3.BACK, side_ - over * .8))
	var neck0 := _child(g["chest"], "chest", "neck", Basis.IDENTITY); var d := (look_ - neck0.origin - Vector3(0, .12, .05)).normalized(); var aside := atan2(d.x, d.z)
	if absf(aside) > 1.9 and absf(_aside) > .2 and signf(aside) != signf(_aside): aside = 1.15 * signf(_aside)          # what she looks at goes round behind her: her head stays on the side where it is
	aside = clampf(aside, -1.15, 1.15); var turned := 0.0 if now else wrapf(faces - _faced, -PI, PI); _faced = faces; var q := 10.0 + 7.0 * fear; var e: Moves.Ease = _eases.get("aside"); if e != null: e.x -= turned; e._m -= turned          # it stays on what it looks at while she turns round
	_aside = clampf(_ease("aside", aside, q, dt, now), -1.2, 1.2); _nod = _ease("nod", clampf(-asin(clampf(d.y, -1, 1)), -.65, .75), q, dt, now)
	var hb := Basis(Vector3.UP, _aside) * Basis(Vector3.RIGHT, _nod) * Basis(Vector3.BACK, sin(_t * .37) * .03 + side_ * .4 + fear * .05 * sin(_t * 13.0)); var hung: Basis = (g["chest"] as Transform3D).basis * Basis(Vector3.RIGHT, loll.y) * Basis(Vector3.BACK, loll.x)
	hb = Basis(Quaternion(hb.orthonormalized()).slerp(Quaternion(hung.orthonormalized()), limp)); g["neck"] = Transform3D(Basis(Quaternion((g["chest"] as Transform3D).basis.orthonormalized()).slerp(Quaternion(hb), .45)), neck0.origin); g["head"] = _child(g["neck"], "neck", "head", hb); _head.transform = g["head"]
	for n in ["hips", "spine", "chest", "neck", "head"]: _s.set_bone_global_pose(_b[n], g[n])
	_leg("L", 0, H, inv, down); _leg("R", 1, H, inv, down); _arms(dt, inv, g["chest"], pace)
	_arm("L", 1.0, g["chest"], _hold[0], curl_l, 0.0, 0.0, 0.0, dt); _arm("R", -1.0, g["chest"], _hold[1], curl_r, 0.0, 0.0, 0.0, dt); _finger(dt); hand_l = global_transform * _hold[0]; hand_r = global_transform * _hold[1]; _face(dt)
	_started = true
func _ease(n: String, to: float, quick_: float, dt: float, now: bool) -> float:
	if not _eases.has(n): _eases[n] = Moves.Ease.new(); now = true
	return (_eases[n] as Moves.Ease).go(to, quick_, dt, now)

# ---------------------------------------------------------------- feet

func _leg(k: String, i: int, hips: Transform3D, inv: Transform3D, down: Vector3) -> void:
	var sx := 1.0 if i == 0 else -1.0; var h: Vector3 = hips * (_rest["thigh" + k] - _rest["hips"]); var on := _pace.sole(i); var f := inv * (on * down); var fb := (inv.basis * on.basis).orthonormalized(); var pole := (inv.basis * _pace.foot[i].basis).orthonormalized().z
	if sat > 0.0:                                                              # one leg out straight, the other as it fell. First the knees give way, and then the feet slide out from under her
		var to := Vector3(.19, .075, .69) if i == 0 else Vector3(-.17, .095, .42); var u := smoothstep(.12 if i == 0 else .28, 1.0, sat); f = f.lerp(to, u); fb = Basis(Quaternion(fb).slerp(Quaternion(Basis(Vector3.UP, .42) * Basis(Vector3.RIGHT, -1.15) if i == 0 else Basis(Vector3.UP, -.55) * Basis(Vector3.BACK, .30)), u)); pole = pole.lerp(Vector3(.35, 1.0, 0) if i == 0 else Vector3(-.85, 1.0, .1), sat)
	var a := THIGH.distance_to(KNEE); var b := KNEE.distance_to(ANKLE); var v := f - h; var L := clampf(v.length(), .14, (a + b) * .998); var dir := v.normalized(); pole = (pole - dir * pole.dot(dir)).normalized(); var ca := (a * a + L * L - b * b) / (2.0 * a * L); var kn := h + dir * a * ca + pole * a * sqrt(maxf(1.0 - ca * ca, 0.0)); var an := h + dir * L
	var r1 := _frame((KNEE - THIGH) * Vector3(sx, 1, 1), Vector3.BACK).transposed(); var r2 := _frame((ANKLE - KNEE) * Vector3(sx, 1, 1), Vector3.BACK).transposed()
	_s.set_bone_global_pose(_b["thigh" + k], Transform3D(_frame(kn - h, pole) * r1, h)); _s.set_bone_global_pose(_b["shin" + k], Transform3D(_frame(an - kn, pole) * r2, kn)); _s.set_bone_global_pose(_b["foot" + k], Transform3D(fb, an))

# ---------------------------------------------------------------- hands

func _arms(dt: float, inv: Transform3D, chest: Transform3D, pace: float) -> void:
	var hd := _head.position; elbow_out = lerpf(elbow_out, 1.3 if arms in [FLAIL, WARD] else .55 if arms == EYES else .35, 1.0 - exp(-dt * 6.0))
	for i in 2:
		var sx := 1.0 if i == 0 else -1.0; var sh: Vector3 = chest * (_rest["armL" if i == 0 else "armR"] - _rest["chest"]); var w: Transform3D; var c := .4; var t := _t + i * 1.7; var m := arms; var sent := Vector3.ZERO
		if m == REACH and i == 0: m = LIMP
		if m == POINT and i != point_with: m = HANG
		match m:
			HANG: var sw := clampf(-sx * pace * .36, -.26, .26); w = Person.grip(sh + Vector3(sx * (.080 + .004 * sin(t * .9)), -.526 + maxf(sw, 0.0) * .22 + absf(sw) * .06, .045 + sw + .005 * sin(t * .7)), Vector3(-sx * .06, -1.0, .20 + sw * 1.7), Vector3(-sx, 0, -.25)); c = .55          # an arm goes with the other leg
			BRACE: w = inv * brace[i]; w.basis = w.basis.orthonormalized(); c = braced[i]; sent = brace[i].origin
			FLAIL: w = Person.grip(hd + Vector3(sx * .26 + .11 * sin(t * 9.3), -.02 + .145 * sin(t * 11.7 + 1.3), .19 + .11 * sin(t * 8.1 + 2.0)), Vector3(sx * (.2 + .45 * sin(t * 7.0)), 1.0, .26 * sin(t * 10.0)), Vector3(-sx * .3, 0, 1.0)); c = .45 + .3 * sin(t * 8.0)
			WARD: w = Person.grip(hd + Vector3(sx * .085 + .02 * sin(t * 12.0), .055 * sx + .03 * sin(t * 9.0), .205 + .02 * sin(t * 7.0)), Vector3(-sx * .75, .65, .0), Vector3(0, .1, 1.0)); c = .35
			EYES: w = Person.grip(hd + (_head.basis * Vector3(sx * .088, -.085, .120)) + Vector3(.006 * sin(t * 23.0), .006 * sin(t * 19.0), 0), _head.basis * Vector3(-sx * .30, .95, .02), _head.basis * Vector3(0, .05, -1.0)); c = .42
			REACH: var to := (inv * reach_for - sh).normalized(); w = Person.grip(sh + to * .47 + Vector3(.012 * sin(t * 11.0), .014 * sin(t * 9.0) - .03, 0), to + Vector3(0, .12, 0), Vector3(0, .8, .5)); c = .22 + .08 * sin(t * 5.0); sent = reach_for
			OUT: w = Person.grip(sh + Vector3(sx * .505, .015 + .01 * sin(t * 1.3), .035), Vector3(sx, 0, .06), Vector3(0, -1, 0)); c = .16
			POINT: var to := (inv * reach_for - sh).normalized(); w = Person.grip(sh + to * .44 + Vector3(0, .012 * sin(t * 2.1), 0), to, Vector3(-sx, -.4, 0)); c = 1.05; sent = reach_for
			LIMP: w = Person.grip(Vector3(.13, .372, .165) if i == 0 else Vector3(-.375, .052, .10), Vector3(-.75, -.34, .55) if i == 0 else Vector3(-.35, -.06, 1.0), Vector3(-.1, -1.0, -.1) if i == 0 else Vector3(-.25, 1.0, 0)); c = .55
		# Told to do something else, it goes there round its shoulder, slowly, quickly and slowly, and takes with it the way it was moving. Once it is there it stays exactly there.
		var way: Moves.Glide = _way[i]; var was := _hold[i].origin; var rot := w.basis.get_rotation_quaternion(); if rot.dot(_aim[i]) < 0.0: rot = -rot
		if not _started: way.t = way.sec
		elif m != _does[i] or sent.distance_to(_for[i]) > maxf(.04, 2.6 * dt):
			var a := was - sh; var b := w.origin - sh; var far := was.distance_to(w.origin); var mid := (a + b) * .5; var out_ := mid if mid.length() > .12 else mid + Vector3(sx * .06, 0, .12); var round_ := maxf(.93 * (a.length() + b.length()) * .5 - mid.length(), .10 * far)
			_from[i] = was; _held[i] = _hold[i].basis.get_rotation_quaternion(); _shut[i] = curl_l if i == 0 else curl_r; if rot.dot(_held[i]) < 0.0: rot = -rot
			way.start(Vector3.ZERO, _goes[i], clampf(maxf(3.7 / quick * (.45 + .92 * far) * (1.0 if i == 0 else 1.09), .26 * acos(minf(rot.dot(_held[i]), 1.0))), .18, 1.4), out_.normalized() * round_)
		_does[i] = m; _for[i] = sent; _aim[i] = rot; var off_ := way.on(dt); var u := Moves.soft(way.t / way.sec); if u < 1.0: w = Transform3D(Basis(_held[i].slerpni(rot, u)), _from[i].lerp(w.origin, u) + off_); c = lerpf(_shut[i], c, u)
		_goes[i] = (w.origin - was) / dt if _started else Vector3.ZERO; _hold[i] = w
		if i == 0: curl_l = c
		else: curl_r = c

func _finger(dt: float) -> void:                 # the one that does the pointing
	_pointing = move_toward(_pointing, 1.0 if arms == POINT else 0.0, dt * 3.5); if _pointing <= 0.0: return
	var k := "L" if point_with == 0 else "R"; var u := smoothstep(0.0, 1.0, _pointing)
	for i in [1, 2, 3]: var b: int = _b["index" + str(i) + k]; _s.set_bone_pose_rotation(b, _s.get_bone_pose_rotation(b).slerp(Quaternion.IDENTITY, u))

# ---------------------------------------------------------------- face

func _face(dt: float) -> void:
	_next_dart -= dt * (1.0 + 2.5 * fear)
	if _next_dart <= 0.0: _next_dart = randf_range(.35, 1.7); _dart = Vector3(randfn(0, .014), randfn(0, .010), randfn(0, .014)) * (1.0 + 4.0 * fear)
	for e in _eyes:
		if limp > .8: continue                                                 # whatever they saw last
		var to := skull.global_transform.affine_inverse() * (look + _dart) - e.position; e.basis = Basis(Vector3.UP, clampf(atan2(to.x, to.z), -.55, .55)) * Basis(Vector3.RIGHT, clampf(-atan2(to.y, Vector2(to.x, to.z).length()), -.35, .45))
	_blink -= dt * (1.0 - .8 * fear) * (1.0 - limp); if _blink < -.16: _blink = randf_range(1.8, 5.5)
	var c := 0.0 if _blink > 0.0 else sin(clampf(-_blink / .16, 0, 1) * PI); _afraid = lerpf(_afraid, fear, 1.0 - exp(-dt * 7.0))
	for m in _lids: m.set_shader_parameter("close", maxf(c, .13 * (1.0 - _afraid) + drowse)); m.set_shader_parameter("wide", _afraid * (1.0 - drowse))
	var o := 0.0
	if _say != "":
		var s: String = Mouths.SAID.get(_say, ""); var i := int(_said * Mouths.RATE); _said += dt
		if i < s.length(): o = (s.unicode_at(i) - 97) / 25.0 * lerpf(.42, .70, _afraid)
		elif i > s.length() + 4: _say = ""
	_jaw = lerpf(_jaw, maxf(o, shout), 1.0 - exp(-dt * 22.0)); _mh.set_shader_parameter("open", _jaw); _mh.set_shader_parameter("fear", _afraid); set_all("hurt", hurt)
