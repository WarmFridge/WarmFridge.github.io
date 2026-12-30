class_name Gran
extends Him
## Your grandmother. The figure is the one of the man in "Snuffed Out", on her own skirt; sitting down she has another one (tools/build_gran.py).
## How she moves is her own, and comes from real people: core/moves.gd.
##
## be() puts her somewhere at once, for when nobody can see it. Everything after that takes its time, can be changed at any moment, and goes on from wherever she is:
## go, face_to, look_to, point_at, rest_hands, let_go, gesture, wrap_shawl, sit_down, stand_up, hold, raise_mirror, lean_to. They all say how many seconds they are going to take.
## Every place they are given is one in the scene, even when she stands in something that is turned or larger than life.

signal arrived                                   ## she has come to the end of go()
signal done(what: String)                        ## "go", "face", "sit", "stand", "shawl" or the name of a gesture

const SIT_HIPS := .52                            # her hips over the floor when she sits
const SEAT := .47                                # and how far her feet are in front of them
const STOOP := Vector2(.060, .105)               # she does not stand up quite straight any more: in the small of her back, and between the shoulders
const REACH := .518
const GRIP := .150                               # from the middle of the mirror down to the middle of her fist
const LAID := Transform3D(Vector3(-.935, 0, .350), Vector3(.350, -.060, .935), Vector3(.021, .998, .056), Vector3(-.085, .688, .325))          # the mirror in her lap
const STICK := .0115                             # and how thick its handle is
enum { HANG, REST, POSE, PUT, POINT, TAP }
## Where a hand goes: the wrist seen from her breastbone when she stands straight (x out to that side), where the fingers point, where the back of it looks, and how it is closed.
const POSES := {
	"wrist0": [Vector3(.030, -.128, .232), Vector3(-.80, -.42, .26), Vector3(.10, .42, .90), "loose"],
	"wrist1": [Vector3(.050, -.098, .262), Vector3(-.90, -.30, -.02), Vector3(.02, .55, .82), "round"],
	"shawl0": [Vector3(.030, -.105, .235), Vector3(-.82, .22, .30), Vector3(.20, .30, .90), "pinch"],
	"shawl1": [Vector3(.055, .000, .240), Vector3(-.62, .62, .12), Vector3(.36, .20, .90), "pinch"],
	"lap0": [Vector3(.020, -.440, .215), Vector3(-.80, -.12, .60), Vector3(-.10, 1, .22), "loose"],
	"lap1": [Vector3(.030, -.410, .235), Vector3(-.78, -.10, .55), Vector3(-.05, 1, .15), "round"],
	"thigh": [Vector3.ZERO, Vector3.DOWN, Vector3.BACK, "loose"],
	"calm": [Vector3(.120, .040, .375), Vector3(-.16, .10, 1), Vector3(.10, 1, -.06), "flat"],
	"tut": [Vector3(.165, .115, .330), Vector3(-.10, 1, .30), Vector3(.34, .22, -.90), "point"],
	"wave": [Vector3(.265, .285, .285), Vector3(.06, 1, .20), Vector3(.10, .22, -1), "open"],
	"beckon": [Vector3(.130, .010, .365), Vector3(-.26, .30, 1), Vector3(-.25, -1, .30), "open"],
	"count": [Vector3(.105, -.110, .285), Vector3(-.70, .48, .34), Vector3(.45, .22, .86), "count"],
	"grab": [Vector3(.148, .080, .222), Vector3(-.58, .74, .10), Vector3(.42, .24, .86), "open"],
	"pull": [Vector3(.150, .135, .205), Vector3(-.60, .72, -.06), Vector3(.50, .20, .84), "pinch"],
	"offer": [Vector3(.150, -.070, .320), Vector3(-.34, .26, 1), Vector3(.86, -.36, .22), "open"],
	"heart": [Vector3(.070, .050, .235), Vector3(-.92, .26, .04), Vector3(.12, .20, .95), "flat"],
	"close": [Vector3(.086, .045, .245), Vector3(-.80, .50, .02), Vector3(.30, .36, .88), "pinch"],
}
## Fingers from the first to the little one, each bent at the knuckle, in the middle and at the tip. Then the thumb.
const SHAPES := {
	"loose": [[.26, .38, .22, .32, .46, .26, .38, .52, .28, .42, .54, .28], [Vector3(-.024, -.014, -.028), Vector3(-.040, -.020, -.058), Vector3(-.048, -.026, -.088), Vector3(-.050, -.032, -.112)]],
	"open": [[.06, .14, .10, .05, .14, .10, .08, .18, .12, .14, .22, .14], [Vector3(-.024, -.014, -.028), Vector3(-.044, -.020, -.057), Vector3(-.058, -.025, -.086), Vector3(-.068, -.029, -.109)]],
	"flat": [[.04, .08, .05, .03, .07, .05, .04, .09, .05, .07, .12, .06], [Vector3(-.024, -.014, -.028), Vector3(-.041, -.018, -.058), Vector3(-.048, -.021, -.089), Vector3(-.050, -.023, -.114)]],
	"point": [[.05, .12, .08, 1.18, 1.45, .75, 1.25, 1.45, .75, 1.28, 1.40, .72], [Vector3(-.024, -.014, -.028), Vector3(-.036, -.040, -.046), Vector3(-.030, -.060, -.068), Vector3(-.010, -.066, -.084)]],
	"round": [[.46, .62, .34, .52, .68, .36, .56, .70, .38, .60, .70, .38], [Vector3(-.024, -.014, -.028), Vector3(-.044, -.030, -.050), Vector3(-.050, -.052, -.072), Vector3(-.042, -.070, -.090)]],
	"pinch": [[.72, .92, .42, .78, 1.02, .50, .84, 1.08, .55, .90, 1.10, .55], [Vector3(-.024, -.014, -.028), Vector3(-.036, -.034, -.050), Vector3(-.034, -.052, -.076), Vector3(-.026, -.064, -.098)]],
	"count": [[.95, 1.30, .70, 1.00, 1.35, .72, 1.05, 1.35, .72, 1.10, 1.30, .70], [Vector3(-.024, -.014, -.028), Vector3(-.036, -.040, -.046), Vector3(-.034, -.062, -.064), Vector3(-.018, -.070, -.080)]],
	"grip": [[1.00, 1.30, .72, 1.02, 1.36, .74, 1.02, 1.34, .74, 1.00, 1.28, .70], [Vector3(-.024, -.014, -.028), Vector3(-.036, -.040, -.046), Vector3(-.034, -.064, -.064), Vector3(-.018, -.074, -.080)]],
}
var lens: ShaderMaterial
var mirror: Node3D                               # what she has in her right hand: its origin is the middle of the glass, +z looks out of it and the handle is down. As large as she is
var _skirt: MeshInstance3D
var _lap: Node3D
var _all: Array[ShaderMaterial] = []
# how she stands and walks
var _st := Moves.Steps.new()
var _gait := Moves.Gait.new()
var _set := Transform3D.IDENTITY                 # where she was put one picture ago
var _floor := 0.0
var _doing := ""                                 # go, face or sit
var _wait := -1.0                                # she is there already, and only takes a moment to say so
var _then := Callable()                          # what she does when she has got there, or got up
var _shift := 4.0
# sitting: 0 stands, 1 is on her way down, 2 sits, 3 is on her way up
var _sits := 0
var _u := 0.0
var _seat_at := Vector2.ZERO
var _seat_yaw := 0.0
var _sat := Vector3.ZERO                         # how far down, how far back, how far bent forward
var _sat_v := Vector3.ZERO
var _sat_go := Moves.Glide.new()
# her trunk
var _bow := Moves.Ease.new()
var _twist := Moves.Ease.new()
var _down := Moves.Ease.new()
var _over := Moves.Ease.new()
var _low := Moves.Ease.new()
var _needs := Moves.Ease.new()
var _side_to := Moves.Ease.new()
var _shrugs := Moves.Ease.new()
var _need := 0.0                                 # how far she has to lean over to reach something
var _lack := -1.0                                # and how much is missing, in metres
var _lean_at := Vector3.INF
var _lean := Vector3.ZERO                        # forward, to her left, turned to her left
var _shrug := 0.0
var _knee: Array[Vector3] = [Vector3(.09, .48, .05), Vector3(-.09, .48, .05)]
var _H := Transform3D.IDENTITY
var _S := Transform3D.IDENTITY
var _C := Transform3D.IDENTITY
# her eyes and her head
var _look := Vector3.INF
var _facing_at := Vector3.INF
var _glance := Vector3.INF
var _glancing := 0.0
var _gaze := Vector2.ZERO
var _saw := Vector2.ZERO
var _spot := Vector2.ZERO                        # eyes are never quite still
var _next_spot := 1.0
var _hy := Moves.Ease.new()
var _hp := Moves.Ease.new()
var _hr := Moves.Ease.new()
# what she says
var _stress := PackedVector2Array()
var _word := 0
var _loud := 0.0
var _beats := 0                                  # so many words more, and her hand goes back
var lively := true                               # she talks with her right hand as well, when it is free
var _air := Vector2.ZERO
var _airs := Moves.Ease.new()
var _airt := Moves.Ease.new()
# her hands
var _home := [HANG, HANG]
var _homes := ["", ""]
var _kind := [HANG, HANG]
var _name := ["", ""]
var _to: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]          # put somewhere in the scene
var _aim: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _sent := [-1.0, -1.0]                        # just told to go somewhere else, and how long it may take (0: as long as it takes)
var _at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _q: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _vel: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _spin: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _way := [Moves.Glide.new(), Moves.Glide.new()]
var _roll := [Moves.Glide.new(), Moves.Glide.new()]
var _sw := [0.0, 0.0]
var _wa := Vector3.ZERO
var _wq := Quaternion.IDENTITY
var _shape := ["loose", "loose"]
var _bent: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
var _bent0: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
var _thumb: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
var _thumb0: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
var _made: Array[PackedVector3Array] = [PackedVector3Array(Hand.REST), PackedVector3Array(Hand.REST)]
var _close := [1.0, 1.0]
var _close_in := [.3, .3]
var _curl := [0.0, 0.0]
var _cues: Array = []                            # [when, what to do]
var _cue_t := 0.0
var _busy := ""
var _wag := [0.0, 1.0, 0.0, 0.0, 0]              # since when, how often a second, how many times, how far, which hand
var _wag_how := ""
var _nudge := Vector3.ZERO
var _tap_on := 0
var _opened := 0
var _glass := Transform3D.IDENTITY
var _in_hand := Transform3D(Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0)), Vector3(-.17, -.04, -.08))
var _joints: Array[Vector3] = []                 # her shoulders, seen from her breastbone

func setup_gran(who: Player) -> void:
	neck = Vector3(0, 1.545, .006); setup(who, _of, "gran", "res://episodes/no_strings_attached/says.json", Color(.76, .56, .48), "pale")
	# her skirt hangs on the same bones
	var n := Build.model(self, "gran_skirt", _of("gran_skirt")); _skirt = n.find_children("*", "MeshInstance3D", true, false)[0]; _skirt.get_parent().remove_child(_skirt); _s.add_child(_skirt); _skirt.skeleton = NodePath(".."); _skirt.custom_aabb = AABB(Vector3(-1, -.7, -1), Vector3(2, 2.4, 2)); n.queue_free()
	_lap = Build.model(self, "gran_lap", _of("gran_lap"))
	var face := head.get_child(1) as Node3D          # small eyes, brown ones, and never quite as wide open as other people's
	eye_size = .84
	for q in face.get_children(): (q as Node3D).scale = Vector3.ONE * .84
	for q in _eyes: ((q as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("iris", Color(.30, .185, .10)); ((q as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("sore", .10)
	for q in _lids: q.set_shader_parameter("worn", .30)
	lens = ShaderMaterial.new(); lens.shader = load("res://episodes/no_strings_attached/lens.gdshader"); var disc := CylinderMesh.new(); disc.top_radius = .0222; disc.bottom_radius = .0222; disc.height = .0002; disc.radial_segments = 28; disc.rings = 0; disc.cap_bottom = false
	for sx: float in [1.0, -1.0]: var q := Build.mesh(face, disc, Vector3(.0335 * sx, -.0065, .0985), lens); q.basis = Basis(Vector3.UP, .20 * sx) * Basis(Vector3.RIGHT, -.10) * Basis.from_scale(Vector3(.893, 1.087, 1)) * Basis(Vector3.RIGHT, PI / 2); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in ["arm_l", "arm_r"]: _joints.append(_r[k] - _r.chest)
	for i in 2: _bent[i].resize(12); _bent0[i].resize(12); _thumb[i].resize(4); _thumb0[i].resize(4)
	sit(false)
func _of(id: String) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://episodes/no_strings_attached/gran.gdshader"); _all.append(m); for k in ["a", "n", "r"]: m.set_shader_parameter("tex_" + k, load("res://art/%s_%s.png" % [id, k]))
	return m
func light(tone: float, lamp: Vector3, strong := 1.0) -> void:
	for m in _all: m.set_shader_parameter("tone", tone)
	lens.set_shader_parameter("lamp", lamp); lens.set_shader_parameter("strong", strong)

# ---------------------------------------------------------------- what she can be told to do

func be(what: String, at: Vector3, yaw: float) -> void:
	super(what, at, yaw); wide = .0; close = .26; quick = 2.6; _floor = at.y; _sits = 0; _sat = Vector3.ZERO; _u = 0.0; _doing = ""; _wait = -1.0; _then = Callable(); _look = Vector3.INF; _facing_at = Vector3.INF; _glancing = 0.0; _lean_at = Vector3.INF; _lean = Vector3.ZERO; _need = 0.0; _stress = PackedVector2Array(); mirror = null; _stop()
	for i in 2: _home[i] = HANG; _kind[i] = HANG; _name[i] = ""; _sent[i] = -1.0; _fingers(i, "loose", 0.0)
## On her stool, or on her feet, at once. Say it after be().
func sit(yes: bool) -> void: _sits = 2 if yes else 0; _sat = _sat_now(); _skirts(yes); _now = true

## Along these points on the floor. Emits arrived.
func go(points: Array, speed := .55) -> float:
	if _sits > 0: var s0 := stand_up(); _then = go.bind(points, speed); return s0
	var w := PackedVector2Array(); for p: Vector3 in points: w.append(_own(p))
	_facing_at = Vector3.INF; return _off_she_goes("go", _st.walk(w, speed))
## She turns to it on the spot: her eyes, her head, her shoulders, her feet.
func face_to(at: Vector3) -> float:
	_facing_at = at; if _sits > 0: return .9
	var here := _st.ends(); var d := _own(at) - here; return _off_she_goes("face", _st.place(here, atan2(d.x, d.y)))
func face_you() -> void:
	if _now: super()
	else: face_to(_p.eye())
func _off_she_goes(what: String, sec: float) -> float: _doing = what; _then = Callable(); _wait = .5 if sec == 0.0 else -1.0; return maxf(sec, .5)
## Her eyes, and her head after them. INF: wherever she likes.
func look_to(at: Vector3) -> void: _look = at
func point_at(at: Vector3, left := false) -> float:
	var i := 0 if left else 1; _stop(); _aim[i] = at; _send(i, POINT, "", .95, "point"); if _look == Vector3.INF: _peek(at, 1.3)
	return .95
## In front of her, one hand round the other wrist; shawl: holding the edge of her shawl together. Sitting: in her lap.
func rest_hands(shawl := false) -> float:
	_stop(); for i in 2: _home[i] = REST; _homes[i] = "shawl" if shawl else "wrist"; _send(i, REST, "", 1.0 + .12 * i)
	return 1.15
## Her arms down by her sides, or on her thighs when she sits.
func let_go() -> float:
	_stop(); for i in 2: _home[i] = HANG; _send(i, HANG, "", .9 + .1 * i)
	return 1.0
## "count" on her fingers (so many), "calm" with a flat hand, "tut" with a finger, "wave" goodbye, "beckon".
func gesture(kind: String, many := 3) -> float:
	_stop(); _busy = kind; var sec := 0.0
	match kind:
		"count":
			many = clampi(many, 1, 5); _tap_on = 0; _opened = 0; _send(0, POSE, "count", .80); _later(.10, _send.bind(1, TAP, "", .80, "point")); _later(.25, func() -> void: _peek(_out(_at[0] + Vector3(0, .05, 0)), .75))
			for j in many:
				_later(.88 + .60 * j, func() -> void: _opened = j + 1; _fingers(0, "count", .22))
				if j > 0: _later(.58 + .60 * j, func() -> void: _tap_on = j; _send(1, TAP, "", .36, "point"))
			sec = .88 + .60 * many + .30
		"calm": _send(1, POSE, "calm", .80); _swing_it(.72, 1.05, 3.0, .034, "pat"); sec = 3.60
		"tut": _send(1, POSE, "tut", .80); _swing_it(.66, 1.90, 4.0, .20, "wag"); sec = 2.85
		"wave": _send(1, POSE, "wave", .90); _swing_it(.74, 1.70, 4.0, .26, "wave"); sec = 3.20
		"beckon": _send(1, POSE, "beckon", .80); _swing_it(.72, 1.25, 3.0, .85, "curl"); sec = 3.20
		_: _busy = ""; return 0.0
	_later(sec, _home_again.bind(0)); _later(sec + .11, _home_again.bind(1)); _later(sec + .9, _has.bind(kind)); return sec + .9
## She pulls it up on her shoulders and together in front.
func wrap_shawl() -> float:
	_stop(); _busy = "shawl"; _send(0, POSE, "grab", .76); _later(.09, _send.bind(1, POSE, "grab", .78)); _peek(_out(_C * Vector3(.05, .05, .26)), .9)
	_later(.80, _fingers.bind(0, "pinch", .16)); _later(.88, _fingers.bind(1, "pinch", .16)); _later(1.00, func() -> void: _shrug = .030; _send(0, POSE, "pull", .54)); _later(1.05, _send.bind(1, POSE, "pull", .54))
	_later(1.56, func() -> void: _shrug = 0.0; _send(0, POSE, "close", .64)); _later(1.64, _send.bind(1, POSE, "close", .64)); _later(2.26, _fingers.bind(0, "open", .22)); _later(2.32, _fingers.bind(1, "open", .22))
	_later(2.38, _home_again.bind(0)); _later(2.47, _home_again.bind(1)); _later(3.3, _has.bind("shawl")); return 3.3
## On a seat at this place, facing that way (as it is turned in the scene). She goes there first and turns her back to it, if she is not there yet.
func sit_down(seat: Vector3, yaw: float) -> float:
	if _sits == 1 or _sits == 2: return 0.0
	if _sits == 3 and _own(seat).distance_to(_seat_at) > .05: _then = sit_down.bind(seat, yaw); return 6.0
	_seat_at = _own(seat); _seat_yaw = yaw - _turned_by(); _facing_at = Vector3.INF; var foot := _seat_at + Moves.ahead(_seat_yaw) * SEAT; var far := _st.ends().distance_to(foot); var sec := _st.walk(PackedVector2Array([foot]), .5, _seat_yaw) if far > .70 else _st.place(foot, _seat_yaw)
	_doing = "sit"; _wait = -1.0; if sec == 0.0: _sinks()
	return sec + 3.0
func stand_up() -> float:
	if _sits == 0 or _sits == 3: return 0.0
	_turns(3, 2.8); _lean_at = Vector3.INF; _lean = Vector3.ZERO; for i in 2: if _kind[i] == HANG or _kind[i] == REST or _name[i] == "thigh": _send(i, POSE, "thigh", .8)
	return 2.8 * (1.0 - _u) + .3
## Her left hand behind something, at this place, and it stays there. normal: which way the palm looks (away from her, if you do not say).
func hold(at: Vector3, normal := Vector3.INF) -> float:
	_stop(0); var first: bool = _kind[0] != PUT; var p := _in(at); var n := Vector3(0, 0, 1) if normal == Vector3.INF else (global_basis.inverse() * normal).normalized()
	# palm against it, and the fingers as far as they can in line with her arm
	var f := (p - _C * _joints[0]).normalized() * .55 + Vector3(-.85, .25, 0); f = (f - n * f.dot(n)).normalized(); _to[0] = global_transform * wrist(true, p - n * .030 - f * .080, f, -n); _send(0, PUT, "", 1.05 if first else 0.0, "loose"); return 1.05
## Her right hand brings a mirror there. at is the middle of the glass, normal the way it looks. Set mirror to a node of your own and she carries it. INF: she puts it down in her lap.
func raise_mirror(at: Vector3, normal := Vector3.BACK) -> float:
	_stop(1); if at == Vector3.INF: _send(1, PUT, "laid", 1.3, "grip"); return 1.3
	var first: bool = _name[1] != "glass"; var z := normal.normalized(); var up := global_basis.y.normalized(); var y := (up - z * up.dot(z)).normalized(); _glass = Transform3D(Basis(y.cross(z), y, z), at); _send(1, PUT, "glass", 1.30 if first else 0.0, "grip"); return 1.30
## Her face comes down close beside this place. INF: she sits up again.
func lean_to(at: Vector3) -> float: _lean_at = at; _lean = Vector3.ZERO if at == Vector3.INF else _bends_to(_in(at)); return 1.6
func says(id: String) -> void: super(id); _stress = Moves.stresses(_saying); _word = 0
## Whether she is still at something she was told to do.
func busy() -> bool: return _st.walking() or _sits == 1 or _sits == 3 or _busy != ""

# ---------------------------------------------------------------- how that comes about

func _around() -> Transform3D: var n := get_parent_node_3d(); return n.global_transform if n != null else Transform3D.IDENTITY
func _turned_by() -> float: var z := _around().basis.z; return atan2(z.x, z.z)
func _own(p: Vector3) -> Vector2: return Moves.flat(_around().affine_inverse() * p)
func _in(p: Vector3) -> Vector3: return global_transform.affine_inverse() * p
func _out(p: Vector3) -> Vector3: return global_transform * p
func _later(sec: float, f: Callable) -> void:
	if _cues.is_empty(): _cue_t = 0.0
	_cues.append([_cue_t + sec, f])
func _has(what: String) -> void: if _busy == what: _busy = ""; done.emit(what)
## Whatever her hands were doing, they stop doing it. but: the one that is about to do something else.
func _stop(but := -1) -> void:
	_cues.clear(); _busy = ""; _wag_how = ""; _shrug = 0.0
	for i in 2: if i != but and (_kind[i] == POSE or _kind[i] == TAP or _kind[i] == POINT) and _name[i] != "thigh": _send(i, _home[i], "", 0.0)
func _peek(at: Vector3, sec: float) -> void: _glance = at; _glancing = sec
func _send(i: int, kind: int, what := "", sec := 0.0, shape := "") -> void:
	_kind[i] = kind; _name[i] = what; _sent[i] = sec; held.erase(i); _last[i] = null; if shape == "": shape = POSES[what][3] if POSES.has(what) else POSES[_resting(i)][3] if kind == REST else "loose"
	_fingers(i, shape, .34 if sec <= 0.0 else sec * .55)
func _home_again(i: int) -> void: if _kind[i] != _home[i]: _send(i, _home[i])
func _resting(i: int) -> String: return ("lap" if _sits == 1 or _sits == 2 else str(_homes[i]) if _homes[i] != "" else "wrist") + str(i)
func _fingers(i: int, shape: String, sec: float) -> void:
	_shape[i] = shape; _close[i] = 0.0; _close_in[i] = maxf(sec, .01)
	for k in 12: _bent0[i][k] = _bent[i][k]
	for k in 4: _thumb0[i][k] = _thumb[i][k]
	if sec <= 0.0: _close[i] = 1.0; _bend_fingers(i, 1.0)
func _swing_it(late: float, often: float, many: float, far: float, how: String) -> void: _later(late, func() -> void: _wag = [0.0, often, many, far, 1]; _wag_how = how)
func _sinks() -> void:
	_turns(1, 3.0); _peek(_out(Vector3(.45, .3, .15)), .8); for i in 2: _send(i, POSE, "thigh", 1.2 + .1 * i)
## Down, or up again, from wherever she is on her way.
func _turns(to: int, sec: float) -> void:
	var from := _sat; _sits = to; _u = 0.0
	if to == 1: while _u < 1.0 and Moves.curve(Moves.DOWN_LOW, _u) < from.x: _u += .02
	else: while _u < 1.0 and Moves.curve(Moves.UP_LOW, _u) > from.x: _u += .02
	var a := _sat_now(); _u += .01; var b := _sat_now(); _u -= .01; _sat_go.start(from - a, _sat_v - (b - a) / (.01 * sec), .5)
func _skirts(sitting: bool) -> void: _skirt.visible = not sitting; _lap.visible = sitting
func _sat_now() -> Vector3:
	if _sits == 1: return Vector3(Moves.curve(Moves.DOWN_LOW, _u), Moves.curve(Moves.DOWN_BACK, _u), Moves.curve(Moves.DOWN_BEND, _u) * .74)
	if _sits == 3: return Vector3(Moves.curve(Moves.UP_LOW, _u), Moves.curve(Moves.UP_BACK, _u), Moves.curve(Moves.UP_BEND, _u) * .80)
	return Vector3(1, 1, 0) if _sits == 2 else Vector3.ZERO

func _process(dt: float) -> void:
	dt = minf(dt, .05); _t += dt
	if pose == "": for h in hands: h.pinned = null; h.update(Transform3D.IDENTITY, dt)
	if pose == "": return
	if _now: _start()
	elif not transform.is_equal_approx(_set): _moved()
	if not _cues.is_empty():
		_cue_t += dt; var i := 0
		while i < _cues.size():
			if _cues[i][0] <= _cue_t: var f: Callable = _cues[i][1]; _cues.remove_at(i); f.call()
			else: i += 1
	_stands(dt); var N := _trunk_now(dt); if not _lap.visible: _legs()
	_lack = -1.0; for i in 2: _arm(i, dt)
	_head(N, dt)
	for h in hands: h.update(Transform3D.IDENTITY, dt)
	if mirror != null: mirror.global_transform = hands[1].pinned * _in_hand
	if _lap.visible: _lap.transform = Transform3D(Basis.IDENTITY, Vector3(0, SIT_HIPS, _r.hips.z + .010))
	_now = false

func _start() -> void:
	_floor = position.y; var at := Moves.flat(position); var ys := rotation.y; if _sits == 2: _seat_at = at; _seat_yaw = ys; at += Moves.ahead(ys) * SEAT
	_st.put(at, ys); _set = transform; _way[0].t = 9.0; _way[1].t = 9.0; _roll[0].t = 9.0; _roll[1].t = 9.0
	_hy.go(ys, 1.0, 0.0, true); _gaze = Vector2(ys, 0); _saw = _gaze; for i in 2: _sw[i] = 0.0; _vel[i] = Vector3.ZERO; _spin[i] = Vector3.ZERO; _sent[i] = -1.0
## Somebody has put her somewhere else by hand: her feet come along.
func _moved() -> void:
	var turned := wrapf(rotation.y - _set.basis.get_euler().y, -PI, PI); var d := Transform2D(-turned, Vector2.ZERO); var by := Transform2D(-turned, Moves.flat(position) - d * Moves.flat(_set.origin)); _st.carry(by, turned); _seat_at = by * _seat_at; _seat_yaw += turned; _hy.x += turned; _hy._m += turned; _gaze.x += turned; _saw.x += turned; _floor = position.y; _set = transform

## Her feet, and where the rest of her is over them.
func _stands(dt: float) -> void:
	if _sits == 0 and not _st.walking():
		_shift -= dt; if _shift < 0.0: _shift = randf_range(4.0, 10.0); _st.weight = -signf(_st.weight + randf_range(-.2, .2)) * randf_range(.12, .50)          # from one leg to the other, now and then
	_st.on(dt); if _st.landed >= 0: stepped.emit(_around() * Vector3(_st.foot[_st.landed].x, _floor, _st.foot[_st.landed].y))
	if _wait > 0.0: _wait -= dt; if _wait <= 0.0: _there()
	if _st.arrived: _there()
	if _sits == 1 or _sits == 3:
		_u += dt / (3.0 if _sits == 1 else 2.8); var was := _sat; _sat = _sat_now() + _sat_go.on(dt); _sat_v = (_sat - was) / maxf(dt, .001)
		if _sits == 1 and not _lap.visible and _sat.x > .955: _skirts(true)
		if _sits == 3 and _lap.visible and _sat.x < .985: _skirts(false)
		if _u >= 1.0:
			var up := _sits == 3; _sits = 0 if up else 2; _sat = _sat_now(); _sat_v = Vector3.ZERO; for i in 2: if _name[i] == "thigh": _send(i, _home[i], "", 1.0 + .15 * i)
			done.emit("stand" if up else "sit"); if up and _then.is_valid(): var f := _then; _then = Callable(); f.call()
	var c := _st.at.lerp(_seat_at, _sat.y); position = Vector3(c.x, _floor, c.y); rotation = Vector3(0, lerp_angle(_st.facing, _seat_yaw, _sat.y), 0); _set = transform
func _there() -> void:
	var was := _doing; _doing = ""; _wait = -1.0
	match was:
		"go": arrived.emit(); done.emit("go")
		"face": _facing_at = Vector3.INF; done.emit("face")
		"sit": _sinks()

## From her hips up: how far she bends (b with all of her, hip from the hips alone), leans to her left and turns to it, low: how far down she is.
func _trunk(b: float, hip: float, side: float, tw: float, low: float) -> void:
	var g := _gait; var sits := _sat.x; var air := _breath(); var w: float = _st._w.x * (1.0 - sits) * (1.0 - minf(_st.much, 1.0)); var hr := g.hips_roll + .050 * w; var sr := -(side + g.side) - hr; var yy := g.chest_yaw - g.hips_yaw
	_H = Transform3D(Basis(Vector3.UP, g.hips_yaw + tw * .12) * Basis(Vector3.BACK, hr) * Basis(Vector3.RIGHT, b * lerpf(.30, .22, sits) + hip * .62), _r.hips + Vector3(0, -low, -.13 * sin(b) * (1.0 - sits)))
	_S = _H * Transform3D(Basis(Vector3.RIGHT, STOOP.x + b * .33 + hip * .20 + g.bend) * Basis(Vector3.UP, tw * .36 + yy * .5) * Basis(Vector3.BACK, sr * .5), _r.spine - _r.hips)
	_C = _S * Transform3D(Basis(Vector3.RIGHT, STOOP.y + b * lerpf(.37, .45, sits) + hip * .18 - .010 * air + .020 * _loud) * Basis(Vector3.UP, tw * .52 + yy * .5) * Basis(Vector3.BACK, sr * .5 + .004 * sin(_t * .83)), _r.chest - _r.spine + Vector3(0, .0022 * air, 0))
func _breath() -> float: var p := _t * 1.46; return sin(p + .45 * sin(p))
func _trunk_now(dt: float) -> Transform3D:
	_need = clampf(_need + clampf(_lack, -.10, .20) * 2.2 * dt, 0.0, .75) if _lack > -1.0 else maxf(_need - dt * .8, 0.0)
	_gait.at(_st.phase, _st.much); var b := _bow.go(bow, quick * 1.5, dt, _now) + _over.go(_lean.x, 3.4, dt, _now) + _needs.go(_need, 7.0, dt, _now)
	var yaw := wrapf(_hy.x - rotation.y, -PI, PI); var tw := _twist.go(twist + _lean.z + clampf(yaw * .36, -.42, .42) * smoothstep(.12, .5, absf(yaw)), quick * 1.7, dt, _now); var side := _side_to.go(_lean.y, 3.4, dt, _now) + .006 * sin(_t * .61) + .004 * sin(_t * 1.07 + 1.0)
	var low := _down.go(crouch, quick * 1.5, dt, _now) + _sat.x * (float(_r.hips.y) - SIT_HIPS); _trunk(b, _sat.z, side, tw, low)
	if _sat.x < .5:
		# she comes down far enough for both legs to reach the floor
		var least := .010 + .022 * _st.much - _gait.up - low; var inv := transform.affine_inverse(); var k := .024
		for i in 2: var h: Vector3 = _H * (_r["leg_l" if i == 0 else "leg_r"] - _r.hips); var a := inv * _shoe(i) * Vector3(0, .09, -.018); var n := h.y - a.y - sqrt(maxf(.5610 - (h.x - a.x) * (h.x - a.x) - (h.z - a.z) * (h.z - a.z), .01)); var e := clampf(.5 + .5 * (n - least) / k, 0.0, 1.0); least = lerpf(least, n, e) + k * e * (1.0 - e)
		least = _low.go(maxf(least, 0.0), 40.0, dt, _now); _H.origin.y -= least; _S.origin.y -= least; _C.origin.y -= least
	_bone("hips", _H, Transform3D.IDENTITY); _bone("spine", _S, _H); _bone("chest", _C, _S); return _C * Transform3D(Basis.IDENTITY, neck - _r.chest)
func _shoe(i: int) -> Transform3D: var t := _st.shoe(i); t.origin.y += _floor; return t
func _legs() -> void:
	var inv := transform.affine_inverse()
	for i in 2:
		var k := "l" if i == 0 else "r"; var out := 1.0 if i == 0 else -1.0; var a: Vector3 = _H * (_r["leg_" + k] - _r.hips); var f := inv * _shoe(i); var e := f * Vector3(0, _r["foot_" + k].y, _r["foot_" + k].z)
		var kn := _joint(a, e, LEG, f.basis.x * out * .10 + Vector3(f.basis.z.x, 0, f.basis.z.z)); _knee[i] = kn; var d1: Vector3 = _r["shin_" + k] - _r["leg_" + k]; var d2: Vector3 = _r["foot_" + k] - _r["shin_" + k]; var R1 := _arc(_H.basis * d1, kn - a) * _H.basis; var R2 := _arc(R1 * d2, e - kn) * R1; var A := Transform3D(R1, a); var B := Transform3D(R2, kn)
		_bone("leg_" + k, A, _H); _bone("shin_" + k, B, A); _bone("foot_" + k, Transform3D(f.basis, e), B)

## How she has to bend for her face to come there.
func _bends_to(at: Vector3) -> Vector3:
	var x := Vector3(.25, 0, 0); var off := (_face_at(Vector3.ZERO, at) - at) * Vector3(1, .45, 1); if off.length() < .05: off = Vector3(-1, .3, .2)
	var to := at + off.normalized() * .165
	for _j in 7:
		var m := _face_at(x, at); var e := to - m; if e.length() < .004: break
		var J := Basis((_face_at(x + Vector3(.02, 0, 0), at) - m) / .02, (_face_at(x + Vector3(0, .02, 0), at) - m) / .02, (_face_at(x + Vector3(0, 0, .02), at) - m) / .02); var T := J.transposed(); var A := T * J; A.x.x += .004; A.y.y += .004; A.z.z += .004
		x += (A.inverse() * (T * e)).limit_length(.35); x = Vector3(clampf(x.x, -.10, 1.05), clampf(x.y, -.30, .30), clampf(x.z, -.55, .55))
	return x
func _face_at(x: Vector3, at: Vector3) -> Vector3:
	_trunk(x.x, 0.0, x.y, x.z, float(_r.hips.y) - SIT_HIPS if _sits == 2 else 0.0); var n: Vector3 = _C * (neck - _r.chest); return n + Vector3(0, .055, 0) + (at - n - Vector3(0, .07, 0)).normalized() * .135

# ---------------------------------------------------------------- arms

## Where a hand should be now, seen from her.
func _want(i: int, sh: Vector3) -> void:
	var out := 1.0 if i == 0 else -1.0; var up := _C * Transform3D(Basis(Vector3.RIGHT, -STOOP.x - STOOP.y), Vector3.ZERO)
	match _kind[i]:
		HANG:
			if _sits == 1 or _sits == 2: _posed(i, "thigh", up)
			else:
				var a: float = _gait.arm[i] + .05; var f: float = .34 + _gait.fore[i]; _wa = sh + Vector3(out * .073, -.281 * cos(a) - .231 * cos(a + f) + .003 * sin(_t * .9 + i), .281 * sin(a) + .231 * sin(a + f)); _face_of(Vector3(-.14 * out, -cos(a + f), sin(a + f) * .9), Vector3(out, 0, .22))
		REST: _posed(i, _resting(i), up)
		POSE: _posed(i, _name[i], up)
		PUT:
			var inv := global_transform.affine_inverse()
			if held.has(i): var l: Transform3D = inv * (held[i] as Transform3D); _wa = l.origin; _face_of(-l.basis.z, l.basis.y)
			elif _name[i] == "glass" or _name[i] == "laid":
				var m := (inv * _glass).orthonormalized() if _name[i] == "glass" else LAID; var grip := m.origin - m.basis.y * GRIP; var d := grip - sh; var f := (d - m.basis.y * d.dot(m.basis.y)).normalized() - m.basis.z * .35; f = (f - m.basis.y * f.dot(m.basis.y)).normalized()
				var w := wrist(false, Vector3.ZERO, f, f.cross(m.basis.y)); w.origin = grip - w.basis * Grasp.middle(STICK, STICK); _in_hand = w.affine_inverse() * m; _wa = w.origin; _face_of(-w.basis.z, w.basis.y)
			else: var l := inv * _to[i]; _wa = l.origin; _face_of(-l.basis.z, l.basis.y)
		POINT: var t := _in(_aim[i]); var d := (t - sh).normalized(); d.y = clampf(d.y, -.75, .55); d = d.normalized(); _wa = sh + d * .410 + Vector3(0, -.020, 0); _face_of(t - _wa, Vector3(out * .55, 1, 0))
		TAP: _face_of(Vector3(.80, -.24, .16), Vector3(-.10, .74, .66)); _wa = _at[0] + _q[0] * (Hand.REST[[4, 9, 14, 19, 24][_tap_on]] * Vector3(-1, 1, 1) + Vector3(0, -.024, .004)) + Vector3(0, .014, .010) - _wq * Vector3(-.030, -.020, -.184)
func _posed(i: int, what: String, up: Transform3D) -> void:
	var m := Vector3(1.0 if i == 0 else -1.0, 1, 1); var p: Array = POSES[what]
	if what == "thigh":          # flat on it, wherever that is just now
		var a: Vector3 = _H * (_r["leg_l" if i == 0 else "leg_r"] - _r.hips); var d := (_knee[i] - a).normalized(); var n := Vector3(0, d.z, -d.y).normalized(); var t := smoothstep(.60, 1.0, _sat.x)
		_wa = (a + d * .235 + n * .175 + Vector3(.045 * m.x, 0, 0)).lerp(Vector3(.135 * m.x, SIT_HIPS + .140, .275), t); _face_of(d + Vector3(-.15 * m.x, 0, 0) + n * .10, n + Vector3(.25 * m.x, 0, 0)); return
	_wa = up * ((p[0] as Vector3) * m); _face_of(up.basis * ((p[1] as Vector3) * m), up.basis * ((p[2] as Vector3) * m))
	if _sat.x > .55 and what.begins_with("lap"): var s := Vector3(.045, .135, .235) if i == 0 else Vector3(.020, .165, .235); _wa = _wa.lerp(s * m + Vector3(0, SIT_HIPS, 0), smoothstep(.55, 1.0, _sat.x))
## fingers and back make a hand, whichever it is.
func _face_of(fingers: Vector3, back: Vector3) -> void: var z := -fingers.normalized(); var y := (back - z * back.dot(z)).normalized(); _wq = Quaternion(Basis(y.cross(z), y, z))
static func _apart(a: Quaternion, b: Quaternion) -> Vector3:
	var r := a * b.inverse(); if r.w < 0.0: r = -r
	var s := Vector3(r.x, r.y, r.z); var l := s.length(); return s * 2.0 if l < .0005 else s / l * 2.0 * atan2(l, r.w)

func _arm(i: int, dt: float) -> void:
	var k := "l" if i == 0 else "r"; var out := 1.0 if i == 0 else -1.0; var sh := _C * _joints[i]
	if held.has(i):          # somebody puts it somewhere himself. When that is suddenly somewhere else, it is a new way to go
		var h: Transform3D = held[i]; if _last[i] == null or h.origin.distance_to((_last[i] as Transform3D).origin) > maxf(.030, 2.6 * dt) or h.basis.z.angle_to((_last[i] as Transform3D).basis.z) > .4: _sent[i] = 0.0; _shape[i] = ""
		_kind[i] = PUT; _name[i] = "held"; _last[i] = h
	elif _name[i] == "held": _send(i, _home[i])
	_want(i, sh)
	if _now: _at[i] = _wa; _q[i] = _wq; _sent[i] = -1.0
	elif _sent[i] >= 0.0:
		var off := _at[i] - _wa; var far := off.length(); var rv := _apart(_q[i], _wq); var sec: float = _sent[i]; if sec <= 0.0: sec = maxf(Moves.takes(far), .35 + .32 * rv.length())
		sec = maxf(sec, far / .62); var n := Vector3(out * .7, .35, .75); if far > .03: n -= off * (n.dot(off) / (far * far))
		_way[i].start(off, _vel[i].limit_length(1.2), sec, n.normalized() * minf(far, .5) * .10 if far > .03 else Vector3.ZERO); _roll[i].start(rv, _spin[i].limit_length(5.0), sec * .92); _sent[i] = -1.0
	var p: Vector3 = _wa + _way[i].on(dt); var rot: Vector3 = _roll[i].on(dt); var q := _wq; if rot.length_squared() > 1e-9: q = Quaternion(rot.normalized(), rot.length()) * _wq
	# the small things on top of it: her words, and what the gesture is about
	if _wag_how != "" and _wag[4] == i: q = _wags(i, q, dt); p += _nudge
	elif _loud > .001 and (_kind[i] == POSE or _kind[i] == REST): var f := _loud * (.036 if _kind[i] == POSE else .010); p += Vector3(0, -f, f * .6)
	p = _round_her(p); if dt > 0.0 and not _now: _vel[i] = _vel[i].lerp((p - _at[i]) / dt, .5); _spin[i] = _spin[i].lerp(_apart(q, _q[i]) / dt, .5)
	_at[i] = p; _q[i] = q
	# the shoulder comes along
	var fwd := q * Vector3(0, 0, -1); var end := p + fwd * .014; var d := end - sh; var L := d.length(); var Ci := _C.basis.inverse(); var sg := _shrugs.go(_shrug, 9.0, dt, _now) if i == 0 else _shrugs.x
	sh += d / maxf(L, .01) * .050 * smoothstep(.34, .56, L) + _C.basis * Vector3(-out * .25 * sg, sg + .030 * smoothstep(-.10, .28, (Ci * d).y) + .0022 * _breath(), 0); d = end - sh; L = d.length(); if _kind[i] == PUT: _lack = maxf(_lack, L - .488)
	var past := L - REACH + .0145; if past > 0.0: var pull := past * past / .048 if past < .024 else past - .012; end -= d / L * pull; p = end - fwd * .014; L -= pull          # no hand comes off its arm
	# the elbow: where elbows go, unless her wrist would have to bend further than wrists do
	var u := (end - sh) / maxf(L, .01); var dl := Ci * (end - sh) / REACH; var pole: Vector3 = _C.basis * ((elbows[i] as Vector3) if elbows.has(i) else Moves.elbow(Vector3(dl.x * out, dl.y, dl.z)) * Vector3(out, 1, 1)); var a: float = _sw[i]
	if _now: for _j in 24: a -= clampf(_strains(sh, end, pole, u, a, fwd, out, Ci) * .5, -.12, .12)
	else: a -= clampf(_strains(sh, end, pole, u, a, fwd, out, Ci) * 55.0 * dt, -2.4 * dt, 2.4 * dt)
	_sw[i] = a; var el := _joint(sh, end, ARM, pole.rotated(u, a)); var ax := (end - el).normalized(); q = _wrist_can(q, ax, out)
	var R1 := _arc(_C.basis * (_r["fore_" + k] - _r["arm_" + k]), el - sh) * _C.basis; var R2 := _arc(R1 * _open(i), end - el) * R1; var ref := R2 * Vector3(out, 0, 0); ref = (ref - ax * ref.dot(ax)).normalized(); var bk := q * Vector3.UP; bk = bk - ax * bk.dot(ax); var roll := 0.0 if bk.length() < .1 else ref.signed_angle_to(bk.normalized(), ax)
	_inside[i].visible = head.visible and not _only; _inside[i].layers = hands[i]._mesh.layers; _inside[i].transform = Transform3D(Basis(ref, ax, ref.cross(ax) * .84), end - ax * .062)
	_bone("arm_" + k, Transform3D(R1, sh), _C); _bone("fore_" + k, Transform3D(R2, el), Transform3D(R1, sh)); _bone("cuff_" + k, Transform3D(Basis(ax, clampf(roll, -1.5, 1.5) * .7) * R2, el), Transform3D(R2, el))
	if _close[i] < 1.0: _close[i] = minf(_close[i] + dt / _close_in[i], 1.0); _bend_fingers(i, Moves.soft(_close[i]))
	hands[i].clasp = fists[i] if held.has(i) and fists.has(i) else _hand_shape(i); var B := Basis(q); if i == 0: B.x = -B.x
	hands[i].big = global_basis.x.length(); hands[i].pinned = global_transform * Transform3D(B, p)
## Not through her own front: the shawl and what is under it is an oval, and hands go round it.
func _round_her(p: Vector3) -> Vector3:
	var l := _S.affine_inverse() * p; var k := smoothstep(-.34, -.20, l.y) * smoothstep(.55, .42, l.y) * (1.0 - smoothstep(.35, .75, _sat.x) * smoothstep(SIT_HIPS + .30, SIT_HIPS + .14, p.y)); if k <= 0.0: return p
	var z := l.z + .012; var r := sqrt(l.x * l.x + z * z) / .205; if r > 1.12 or r < .01: return p
	var to := 1.0 + (r - .88) * (r - .88) / .48 if r > .88 else 1.0; return p.lerp(_S * Vector3(l.x * to / r, l.y, z * to / r - .012), k)
## How uncomfortable an elbow is there, and to which side it is better.
func _strains(sh: Vector3, end: Vector3, pole: Vector3, u: Vector3, a: float, fwd: Vector3, out: float, Ci: Basis) -> float: return (_strain(sh, end, pole.rotated(u, a + .06), a + .06, fwd, out, Ci) - _strain(sh, end, pole.rotated(u, a - .06), a - .06, fwd, out, Ci)) * .5
func _strain(sh: Vector3, end: Vector3, pole: Vector3, a: float, fwd: Vector3, out: float, Ci: Basis) -> float:
	var e := _joint(sh, end, ARM, pole); var w := maxf((end - e).angle_to(fwd) - .60, 0.0); var l := Ci * (e - sh); return w * w * 2.2 + .045 * a * a + 5.0 * maxf(-.045 - out * l.x, 0.0) + 2.0 * maxf(l.y - .02, 0.0)
## A wrist goes sixty-five degrees down and sixty up, twenty to the thumb and thirty to the other side.
func _wrist_can(q: Quaternion, fa: Vector3, out: float) -> Quaternion:
	var v := q.inverse() * fa; var side := asin(clampf(v.x, -1.0, 1.0)); var up := atan2(v.y, -v.z); var s2 := clampf(side * out, -.50, .38) * out; var u2 := clampf(up, -1.05, 1.15)
	return q if absf(s2 - side) + absf(u2 - up) < .001 else (q * Quaternion(_arc(Vector3(sin(s2), sin(u2) * cos(s2), -cos(u2) * cos(s2)), v))).normalized()
## Patting, wagging, waving, beckoning: so many times, growing and fading.
func _wags(i: int, q: Quaternion, dt: float) -> Quaternion:
	_wag[0] += dt; var t: float = _wag[0]; var all: float = _wag[2] / _wag[1]; _nudge = Vector3.ZERO; _curl[i] = 0.0; if t >= all: _wag_how = ""; return q
	var much := smoothstep(0.0, .22, t) * smoothstep(0.0, .30, all - t); var w: float = TAU * _wag[1] * t; var s := sin(w) * much; var c := (.5 - .5 * cos(w)) * much; var far: float = _wag[3]
	match _wag_how:
		"pat": _nudge = Vector3(0, -far * c, 0); q = q * Quaternion(Vector3.RIGHT, -.10 * s)
		"wag": _nudge = Vector3(.014 * s, 0, 0); q = Quaternion(Vector3.BACK, -far * s) * q
		"wave": _nudge = Vector3(.045 * s, -.006 * s * s, 0); q = Quaternion(Vector3.BACK, -far * sin(w - .45) * much) * q
		"curl": _curl[i] = far * c; _nudge = Vector3(0, .022 * c, -.030 * c); q = q * Quaternion(Vector3.RIGHT, -.30 * c)
	return q
func _bend_fingers(i: int, u: float) -> void:
	if not SHAPES.has(_shape[i]): return
	var b: Array = SHAPES[_shape[i]][0]; var counts: bool = _shape[i] == "count"; var t: Array = SHAPES["open" if counts and _opened > 0 else _shape[i]][1]
	for k in 12:
		var to: float = b[k] if not counts or k / 3 >= _opened - 1 else [.10, .16, .10][k % 3]; _bent[i][k] = lerpf(_bent0[i][k], to, u)
	for k in 4: _thumb[i][k] = _thumb0[i][k].lerp(t[k], u)
func _hand_shape(i: int) -> PackedVector3Array:
	if (_name[i] == "glass" or _name[i] == "laid") and _close[i] >= 1.0: return Grasp.round_a(STICK, STICK, STICK)
	var o := _made[i]; var b := _bent[i]; for k in 4: o[1 + k] = _thumb[i][k]
	for f in 4:
		var first := 5 + f * 5; var a := 0.0; var more := .025 * sin(_t * (.8 + .13 * f) + f * 1.9 + 3.0 * i); var c := 1.0; var s := 0.0
		for k in range(1, 5):
			if k > 1: a += b[f * 3 + k - 2] + _curl[i] * (1.05 - .15 * k) + more; c = cos(a); s = sin(a)
			var d := Hand.REST[first + k] - Hand.REST[first + k - 1]; o[first + k] = o[first + k - 1] + Vector3(d.x, d.y * c + d.z * s, -d.y * s + d.z * c)
	_made[i] = o; return o

## Now and then she lifts her hand for a few words. It is there on the next one she leans on.
func _hands_talk() -> void:
	var left := _stress.size() - _word
	if _name[1] == "offer" or _name[1] == "heart":
		_beats -= 1; if _beats <= 0 or left <= 0: _send(1, _home[1])
	elif lively and left > 1 and _busy == "" and _kind[1] == _home[1] and _way[1].done() and not _st.walking() and _sits != 1 and _sits != 3 and (_word == 2 or randf() < .5): _beats = randi_range(2, 4); _send(1, POSE, "heart" if randf() < .25 else "offer", clampf(_stress[_word].x - _said, .55, 1.0))

# ---------------------------------------------------------------- her head

func _head(N: Transform3D, dt: float) -> void:
	# what she looks at
	var mid := N * SKULL; var at := Vector3.INF; if _glancing > 0.0: _glancing -= dt; at = _glance
	elif _look != Vector3.INF: at = _look
	elif _facing_at != Vector3.INF: at = _facing_at
	elif stare: at = _p.eye()
	elif _lean_at != Vector3.INF: at = _lean_at
	var free := at == Vector3.INF; var g := Vector2.ZERO; _next_spot -= dt; if _next_spot < 0.0: _next_spot = randf_range(.6, 2.6) * (1.6 if free else 1.0); _spot = Vector2(randfn(0.0, .12), randfn(0.0, .05)) if free else Vector2(randfn(0.0, .013), randfn(0.0, .010))
	var far := 3.0; if free: g = Vector2(_st.ahead_yaw(1.1) if _st.walking() else rotation.y + twist * .8, .10 + .06 * _st.much)
	else: var d := _in(at) - mid; far = clampf(d.length(), .15, 6.0); g = Vector2(rotation.y + atan2(d.x, d.z), -atan2(d.y, Vector2(d.x, d.z).length()))
	var side := wrapf(g.x - rotation.y, -PI, PI); var now_side := wrapf(_hy.x - rotation.y, -PI, PI); if absf(side) > 2.7 and absf(now_side) > .1: side = absf(side) * signf(now_side)
	side = clampf(side, -1.40, 1.40); g.x = rotation.y + side
	# her eyes are there first, and she blinks on the way when it is far
	if Vector2(wrapf(g.x - _saw.x, -PI, PI), g.y - _saw.y).length() > .36 and _blink > .5 and not _now: _blink = .24
	_saw = g; var e := g + _spot; var quickly := 1.0 if _now else 1.0 - exp(-dt * 34.0); _gaze.x += wrapf(e.x - _gaze.x, -PI, PI) * quickly; _gaze.y += (e.y - _gaze.y) * quickly
	# what she says goes through her head
	_said += dt; var i_ := _said * 30.0; var j := 0.0; if i_ < _saying.size() - 1: j = lerpf(_saying[int(i_)], _saying[int(i_) + 1], fmod(i_, 1.0))
	_face.set_shader_parameter("jaw", j); _loud = 0.0
	if _word < _stress.size():
		for k in range(_word, mini(_word + 2, _stress.size())): _loud += _stress[k].y * Moves.bell((_said - _stress[k].x + .21) / .50)
		if _said > _stress[_word].x + .29: _word += 1; _air = Vector2(randf_range(-.10, .10), randf_range(-.075, .075)); _hands_talk()
	elif i_ > _saying.size() + 6: _air = Vector2.ZERO
	# and then her head
	var bent := _C.basis.get_euler().x - .165; var ty := rotation.y + side * (.86 if absf(side) > .20 else .55) + turn + _airs.go(_air.x, 5.0, dt, _now) + .014 * sin(_t * .47); _hy.go(_hy._m + wrapf(ty - _hy._m, -PI, PI), 9.0, dt, _now)
	var wag := .045 * sin(TAU * _wag[1] * _wag[0] + .6) * smoothstep(0.0, .3, _wag[0]) * smoothstep(0.0, .3, _wag[2] / _wag[1] - _wag[0]) if _wag_how == "wag" else 0.0; var roll := _hr.go(tilt + _lean.y * .3 + .009 * sin(_t * .39), 5.0, dt, _now) + _airt.go(_air.y, 4.0, dt, _now)
	var pitch := _hp.go(clampf(g.y * .80, -.75, .70) + nod + bent * (.45 if free else .06) + .011 * sin(_t * .61 + 1.0), 9.0, dt, _now) + .075 * _loud
	var R := N.basis.inverse() * Basis(Vector3.UP, wrapf(_hy.x - rotation.y, -PI, PI) + wag) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll - .25 * _gait.side); var eu := R.get_euler(); R = Basis.from_euler(Vector3(clampf(eu.x, -.95, .62), clampf(eu.y, -1.0, 1.0), clampf(eu.z, -.45, .45)))
	head.transform = Transform3D(N.basis * R, N.origin + N.basis * (R * SKULL)); _face.set_shader_parameter("nape", R.inverse())
	# lids, eyes
	_blink -= dt; var shut := smoothstep(.24, .16, _blink) * smoothstep(-.02, .13, _blink) if _blink < .24 else 0.0; if _blink < -.02: _blink = randf_range(2.2, 7.0)
	var l := (transform.basis.orthonormalized() * head.transform.basis).inverse() * Vector3(sin(_gaze.x) * cos(_gaze.y), -sin(_gaze.y), cos(_gaze.x) * cos(_gaze.y)); var ey := clampf(atan2(l.x, l.z), -.62, .62); var ep := clampf(atan2(l.y, Vector2(l.x, l.z).length()), -.50, .38)
	var to := Vector3(sin(ey) * cos(ep), sin(ep), cos(ey) * cos(ep)) * far + Vector3(0, Figure.EYES_AT.y, Figure.EYES_AT.z); var c := clampf(close - ep * .55, 0.0, .8)
	for m in _lids: m.set_shader_parameter("close", maxf(c, shut)); m.set_shader_parameter("wide", wide)
	for q in _eyes: q.basis = Basis.looking_at(q.position - to, Vector3.UP) * Basis.from_scale(Vector3.ONE * eye_size)
