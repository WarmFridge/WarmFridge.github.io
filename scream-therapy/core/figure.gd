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
var _foot: Array[Vector3] = [Vector3.INF, Vector3.INF]
var _from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _go := [1.0, 1.0]
var _lean := 0.0                         # where the trunk has got to, on its way to where it is wanted
var _tip := 0.0
var _side := 0.0
var _hips := Vector3.ZERO
var supple := 6.0
var _yaw := [0.0, 0.0]
var _yaw0 := [0.0, 0.0]
var _was := Vector3.INF
var _vel := Vector3.ZERO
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
func stand_still() -> void: _foot[0] = Vector3.INF; _was = Vector3.INF; _vel = Vector3.ZERO; _started = false; _look = Vector3.ZERO

func _process(dt: float) -> void:
	if not is_visible_in_tree() or dt <= 0.0: return
	_t += dt; var here := global_position; if _was == Vector3.INF: _was = here
	var js := minf(dt, .03); _jolt_v += (-_jolt * 120.0 - _jolt_v * 11.0) * js; _jolt += _jolt_v * js
	_vel = _vel.lerp((here - _was) / dt * Vector3(1, 0, 1), 1.0 - exp(-dt * 8.0)); _was = here; _feet(dt)
	var ks := 1.0 - exp(-dt * supple) if _started else 1.0; _lean = lerpf(_lean, lean, ks); _tip = lerpf(_tip, tip, ks); _side = lerpf(_side, side, ks); _hips = _hips.lerp(hips_by, ks)
	var inv := global_transform.affine_inverse(); var pace := minf(_vel.length(), 1.6); var up := 1.0 - sat
	var bob: float = (sin(_go[0] * PI) + sin(_go[1] * PI)) * .016 * minf(pace, 1.0); var over: float = (sin(_go[1] * PI) - sin(_go[0] * PI)) * .022 * minf(pace * 1.5, 1.0)
	var br := sin(_t * (1.45 + 2.4 * fear)) * (.008 + .010 * fear) * (1.0 - limp); var sway := Vector3(sin(_t * .61) * .006, 0, sin(_t * .43 + 1.0) * .006) * up * (1.0 - limp); var y := Basis(Vector3.UP, twist); var fwd := _lean + pace * .05 * up - _jolt
	var g := {}; g["hips"] = Transform3D(y * Basis(Vector3.RIGHT, _tip) * Basis(Vector3.BACK, _side * .25), _rest["hips"] + _hips + sway + Vector3(over, bob - .018 * minf(pace, 1.0) * up, 0))
	g["spine"] = _child(g["hips"], "hips", "spine", y * Basis(Vector3.RIGHT, lerpf(_tip, fwd, .5)) * Basis(Vector3.BACK, _side * .6)); g["chest"] = _child(g["spine"], "spine", "chest", y * Basis(Vector3.UP, over * -3.0) * Basis(Vector3.RIGHT, fwd + br) * Basis(Vector3.BACK, _side))
	_look = look if _look == Vector3.ZERO else _look.lerp(look, 1.0 - exp(-dt * 5.0)); var neck0 := _child(g["chest"], "chest", "neck", Basis.IDENTITY); var d := (inv * _look - neck0.origin - Vector3(0, .12, .05)).normalized()
	var aside := atan2(d.x, d.z)
	if absf(aside) > 1.9 and absf(_aside) > .2 and signf(aside) != signf(_aside): aside = 1.15 * signf(_aside)          # what she looks at goes round behind her: her head stays on the side where it is
	aside = clampf(aside, -1.15, 1.15); _aside = move_toward(_aside, lerpf(_aside, aside, 1.0 - exp(-dt * 14.0)), dt * 6.0) if _started else aside
	var nod := clampf(-asin(clampf(d.y, -1, 1)), -.65, .75); _nod = move_toward(_nod, lerpf(_nod, nod, 1.0 - exp(-dt * 14.0)), dt * 5.0) if _started else nod
	var hb := Basis(Vector3.UP, _aside) * Basis(Vector3.RIGHT, _nod) * Basis(Vector3.BACK, sin(_t * .37) * .03 + _side * .4 + fear * .05 * sin(_t * 13.0)); var hung: Basis = (g["chest"] as Transform3D).basis * Basis(Vector3.RIGHT, loll.y) * Basis(Vector3.BACK, loll.x)
	hb = Basis(Quaternion(hb.orthonormalized()).slerp(Quaternion(hung.orthonormalized()), limp)); g["neck"] = Transform3D(Basis(Quaternion((g["chest"] as Transform3D).basis.orthonormalized()).slerp(Quaternion(hb), .45)), neck0.origin); g["head"] = _child(g["neck"], "neck", "head", hb); _head.transform = g["head"]
	for k in ["hips", "spine", "chest", "neck", "head"]: _s.set_bone_global_pose(_b[k], g[k])
	_leg("L", 0, g["hips"], inv); _leg("R", 1, g["hips"], inv); _arms(dt, inv, g["chest"])
	_arm("L", 1.0, g["chest"], _hold[0], curl_l, 0.0, 0.0, 0.0, dt); _arm("R", -1.0, g["chest"], _hold[1], curl_r, 0.0, 0.0, 0.0, dt); _finger(); hand_l = global_transform * _hold[0]; hand_r = global_transform * _hold[1]; _face(dt)
	_started = true

# ---------------------------------------------------------------- feet

func _feet(dt: float) -> void:
	var far := [0.0, 0.0]; var want := [Vector3.ZERO, Vector3.ZERO]; var facing := global_rotation.y
	for i in 2: want[i] = global_transform * Vector3(stance[i].x, 0, stance[i].y) + _vel * .20; far[i] = (want[i] as Vector3).distance_to(_foot[i])
	if _foot[0] == Vector3.INF or far[0] > 1.5:
		for i in 2: _foot[i] = want[i]; _go[i] = 1.0; _yaw[i] = facing
		return
	for i in 2:
		if _go[i] >= 1.0:
			_foot[i].y = global_position.y; var turned := absf(angle_difference(_yaw[i], facing))
			if (far[i] > (.17 if _vel.length() > .2 else .06) or turned > .45) and _go[1 - i] >= .92 and far[i] >= far[1 - i] - .03: _go[i] = 0.0; _from[i] = _foot[i]; _yaw0[i] = _yaw[i]
		else: _go[i] = minf(_go[i] + dt / lerpf(.42, .27, clampf(_vel.length() / 2.0, 0.0, 1.0)), 1.0); var u := smoothstep(0.0, 1.0, _go[i]); _foot[i] = _from[i].lerp(want[i], u); _yaw[i] = lerp_angle(_yaw0[i], facing, u)

func _leg(k: String, i: int, hips: Transform3D, inv: Transform3D) -> void:
	var sx := 1.0 if i == 0 else -1.0; var h: Vector3 = hips * (_rest["thigh" + k] - _rest["hips"]); var swing := sin(_go[i] * PI); var pace := minf(_vel.length(), 1.4); var f: Vector3 = inv * _foot[i] + Vector3(0, ANKLE.y + swing * (.035 + .05 * pace), 0); var heel: float = (.55 * sin(minf(_go[i] * 1.5, 1.0) * PI) - .28 * sin(clampf(_go[i] * 2.0 - 1.0, 0, 1) * PI)) * minf(pace, 1.0)
	var fb := Basis(Vector3.UP, angle_difference(global_rotation.y, _yaw[i]) + sx * .20) * Basis(Vector3.RIGHT, heel); var pole := Vector3(sx * .16, 0, 1.0)
	if sat > 0.0:                                                              # one leg out straight, the other as it fell
		var to := Vector3(.19, .075, .69) if i == 0 else Vector3(-.17, .095, .42); f = f.lerp(to, sat); fb = Basis(Quaternion(fb.orthonormalized()).slerp(Quaternion(Basis(Vector3.UP, .42) * Basis(Vector3.RIGHT, -1.15) if i == 0 else Basis(Vector3.UP, -.55) * Basis(Vector3.BACK, .30)), sat)); pole = pole.lerp(Vector3(.35, 1.0, 0) if i == 0 else Vector3(-.85, 1.0, .1), sat)
	var a := THIGH.distance_to(KNEE); var b := KNEE.distance_to(ANKLE); var v := f - h; var L := clampf(v.length(), .14, (a + b) * .998); var dir := v.normalized(); pole = (pole - dir * pole.dot(dir)).normalized(); var ca := (a * a + L * L - b * b) / (2.0 * a * L); var kn := h + dir * a * ca + pole * a * sqrt(maxf(1.0 - ca * ca, 0.0)); var an := h + dir * L
	var r1 := _frame((KNEE - THIGH) * Vector3(sx, 1, 1), Vector3.BACK).transposed(); var r2 := _frame((ANKLE - KNEE) * Vector3(sx, 1, 1), Vector3.BACK).transposed()
	_s.set_bone_global_pose(_b["thigh" + k], Transform3D(_frame(kn - h, pole) * r1, h)); _s.set_bone_global_pose(_b["shin" + k], Transform3D(_frame(an - kn, pole) * r2, kn)); _s.set_bone_global_pose(_b["foot" + k], Transform3D(fb.orthonormalized(), an))

# ---------------------------------------------------------------- hands

func _arms(dt: float, inv: Transform3D, chest: Transform3D) -> void:
	var hd := _head.position; elbow_out = lerpf(elbow_out, 1.3 if arms in [FLAIL, WARD] else .55 if arms == EYES else .35, 1.0 - exp(-dt * 6.0))
	for i in 2:
		var sx := 1.0 if i == 0 else -1.0; var sh: Vector3 = chest * (_rest["armL" if i == 0 else "armR"] - _rest["chest"]); var w: Transform3D; var c := .4; var t := _t + i * 1.7; var m := arms
		if m == REACH and i == 0: m = LIMP
		if m == POINT and i != point_with: m = HANG
		match m:
			HANG:
				var a: Vector3 = inv * _foot[1 - i]; var b: Vector3 = inv * _foot[i]; var sw := clampf((a.z - b.z) * .42, -.26, .26); w = Person.grip(sh + Vector3(sx * .085, -.49 + absf(sw) * .10, .05 + sw), Vector3(-sx * .06, -1.0, .16 + sw * 1.4), Vector3(-sx, 0, -.25)); c = .55
			BRACE: w = inv * brace[i]; w.basis = w.basis.orthonormalized(); c = braced[i]
			FLAIL: w = Person.grip(hd + Vector3(sx * .26 + .13 * sin(t * 9.3), -.02 + .17 * sin(t * 11.7 + 1.3), .19 + .13 * sin(t * 8.1 + 2.0)), Vector3(sx * (.2 + .5 * sin(t * 7.0)), 1.0, .3 * sin(t * 10.0)), Vector3(-sx * .3, 0, 1.0)); c = .45 + .3 * sin(t * 8.0)
			WARD: w = Person.grip(hd + Vector3(sx * .085 + .02 * sin(t * 12.0), .055 * sx + .03 * sin(t * 9.0), .205 + .02 * sin(t * 7.0)), Vector3(-sx * .75, .65, .0), Vector3(0, .1, 1.0)); c = .35
			EYES: w = Person.grip(hd + (_head.basis * Vector3(sx * .088, -.085, .120)) + Vector3(.006 * sin(t * 23.0), .006 * sin(t * 19.0), 0), _head.basis * Vector3(-sx * .30, .95, .02), _head.basis * Vector3(0, .05, -1.0)); c = .42
			REACH: var to := (inv * reach_for - sh).normalized(); w = Person.grip(sh + to * .47 + Vector3(.012 * sin(t * 11.0), .014 * sin(t * 9.0) - .03, 0), to + Vector3(0, .12, 0), Vector3(0, .8, .5)); c = .22 + .08 * sin(t * 5.0)
			OUT: w = Person.grip(sh + Vector3(sx * .505, .015 + .01 * sin(t * 1.3), .035), Vector3(sx, 0, .06), Vector3(0, -1, 0)); c = .16
			POINT: var to := (inv * reach_for - sh).normalized(); w = Person.grip(sh + to * .44 + Vector3(0, .012 * sin(t * 2.1), 0), to, Vector3(-sx, -.4, 0)); c = 1.05
			LIMP: w = Person.grip(Vector3(.13, .372, .165) if i == 0 else Vector3(-.375, .052, .10), Vector3(-.75, -.34, .55) if i == 0 else Vector3(-.35, -.06, 1.0), Vector3(-.1, -1.0, -.1) if i == 0 else Vector3(-.25, 1.0, 0)); c = .55
		var k := 1.0 - exp(-dt * quick) if _started else 1.0; _hold[i] = Transform3D(Basis(Quaternion(_hold[i].basis.orthonormalized()).slerp(Quaternion(w.basis.orthonormalized()), k)), _hold[i].origin.lerp(w.origin, k))
		if i == 0: curl_l = lerpf(curl_l, c, k)
		else: curl_r = lerpf(curl_r, c, k)

func _finger() -> void:                          # the one that does the pointing
	if arms != POINT: return
	var k := "L" if point_with == 0 else "R"
	for i in [1, 2, 3]: _s.set_bone_pose_rotation(_b["index" + str(i) + k], Quaternion.IDENTITY)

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
