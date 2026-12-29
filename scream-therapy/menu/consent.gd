class_name Consent
extends Node3D
## A form on a clipboard, and a pen, in the only light there is. Nothing else begins until you have picked up the pen and signed.
## Either hand can take the pen, and the other can hold the board if you want to. You really write: the ink goes where the tip goes.

signal signed

const HIGH := 1.03                       # the middle of the top of the stand, and how far it leans. The same as in tools/build_menu_desk.py
const LEAN := .50
const SHEET := Vector2(.235, .325)
const OFF := Vector3(0, -.014, .0006)    # the sheet on the board
const LINE := -.122                      # the line you sign on, and the one under it, on the board
const NEXT := -.0345                     # from one to the other
const LEAST := .050                      # metres of ink. A cross or two initials will do
const TIP := .040                        # from your fingertips to the point of the pen
const WIDE := .0011

## Where the pen lies: across the paper, its end against the edge of the stand, and once you have signed, along that edge.
static var ON_PAPER: Transform3D = Transform3D(Basis(Vector3(-.885, -.465, 0), Vector3(0, 0, 1), Vector3(-.465, .885, 0) * -1.0).orthonormalized(), Vector3(-.004, -.062, .0066))

static var kept: Array[PackedVector2Array] = []      # what you wrote stays there until you leave the game
static var done := false
static var writer := 1                   # the hand you wrote with: 0 left, 1 right

static var GRASP: PackedVector3Array = Hand.bent([[.62, .82, .42], [.74, .98, .50], [.92, 1.20, .62], [1.02, 1.30, .66]], [Vector3(-.024, -.014, -.028), Vector3(-.036, -.040, -.040), Vector3(-.038, -.058, -.068), Vector3(-.036, -.066, -.094)])
## The fingers that do not hold the pen, from loose to folded right in: over a paper they fold as far as they have to, and never go through it.
static var FOLDS: Array = range(6).map(func(i: int) -> PackedVector3Array: var k := i / 5.0; return Hand.bent([[.62, .82, .42], [lerpf(.62, 1.42, k), lerpf(.90, 1.75, k), lerpf(.45, 1.05, k)], [lerpf(.80, 1.52, k), lerpf(1.10, 1.78, k), lerpf(.55, 1.05, k)], [lerpf(.90, 1.58, k), lerpf(1.20, 1.78, k), lerpf(.60, 1.05, k)]], [Vector3(-.024, -.014, -.028), Vector3(-.036, -.040, -.040), Vector3(-.038, -.058, -.068), Vector3(-.036, -.066, -.094)]))
var _fold := 0.0
static var PINCH: PackedVector3Array = Hand.closed(.42, .62, .30, [Vector3(-.024, -.014, -.028), Vector3(-.040, -.036, -.050), Vector3(-.046, -.052, -.080), Vector3(-.046, -.060, -.106)])

var room: WindowRoom
var p: Player
var _desk: Node3D
var _board: Node3D
var _pen: Node3D
var _rest_b: Transform3D
var _rest_p: Transform3D
var _has := {}                           # hand to "pen" or "board"
var _in := Transform3D.IDENTITY          # the board in the hand
var _was := [false, false]
var _ink: StandardMaterial3D
var _now := PackedVector2Array()         # the line being drawn
var _mesh: MeshInstance3D
var _at := Vector2.INF
var _down := false
var _long := 0.0
var _up_for := 0.0
var _scratch
var _quiet := 0.0                        # seconds without anything happening
var _light: SpotLight3D
var _shaft: ShaderMaterial               # as much of that light as hangs in the dust
var beam := 0.0                          # how much of it is on
const HANG := Vector3(0, 3.12, .03)      # it comes from up between the beams
const CONE := .155                       # how fast it gets wider
var _glow := 1.0
var _busy := false
var _asked := 0
var _since := 0.0
var _clear := false                      # the pen has been off the paper since you picked it up
var _t := 0.0

func setup(r: WindowRoom, player: Player) -> void:
	room = r; p = player; position = Vector3(0, 0, -.56)
	var m := Mat.baked("menu_desk", 1.0); var all: Node3D = load("res://art/menu_desk.glb").instantiate(); add_child(all)
	for q: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false): q.material_override = m; q.position = Vector3.ZERO
	_desk = all.find_child("desk", true, false); _board = Node3D.new(); add_child(_board); _pen = Node3D.new(); add_child(_pen)
	all.find_child("board", true, false).reparent(_board, false); all.find_child("pen", true, false).reparent(_pen, false)
	var top := Transform3D(Basis(Vector3.RIGHT, LEAN), Vector3(0, HIGH, 0))
	_rest_b = top * Transform3D(Basis(Vector3.RIGHT, -PI * .5), Vector3(-.018, .0046, .0085)); _rest_p = top * Transform3D(Basis(Vector3.UP, -PI * .5 - .06) * Basis(Vector3.BACK, .4), Vector3(.118, .0345, .2145))
	_board.transform = _rest_b; _pen.transform = _home()
	var note := Mat.baked("consent", 1.0); Build.panel(_board, OFF, SHEET, Vector3.BACK, Vector3.UP, note)
	_ink = StandardMaterial3D.new(); _ink.albedo_color = Color(.016, .022, .085); _ink.roughness = .45; _ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	_light = SpotLight3D.new(); _light.light_color = Color(1.0, .84, .62); _light.spot_range = 6.0; _light.spot_angle = 11.5; _light.spot_attenuation = .5; _light.spot_angle_attenuation = 1.1; _light.light_specular = .15; room.add_child(_light); _light.look_at_from_position(position + HANG, position + Vector3(0, HIGH, .03), Vector3.FORWARD)
	_dust()
	set_process(true)

func has(h: Hand) -> bool: return _has.has(h)

const LIGHT := 3.2
var _beam: MeshInstance3D
func _dust() -> void:
	_shaft = ShaderMaterial.new(); _shaft.shader = load("res://menu/shaft.gdshader"); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 36; var low := .98
	for i in n + 1:
		var a := TAU * i / n; var d := Vector3(cos(a), 0, sin(a)); for y in [HANG.y, low]: st.set_normal((d + Vector3(0, CONE, 0)).normalized()); st.set_uv(Vector2(0, y)); st.set_uv2(Vector2.ZERO); st.add_vertex(d * (HANG.y - y) * CONE + Vector3(0, y, 0))
	for i in n: for k in [0, 1, 2, 2, 1, 3]: st.add_index(i * 2 + k)
	var at := n * 2 + 2
	for i in 60:
		for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: st.set_normal(Vector3.BACK); st.set_uv(c); st.set_uv2(Vector2((i + 1) / 61.0, 0)); st.add_vertex(Vector3(0, 1.5, 0))
		for k in [0, 1, 2, 0, 2, 3]: st.add_index(at + i * 4 + k)
	_beam = MeshInstance3D.new(); _beam.mesh = st.commit(); _beam.material_override = _shaft; _beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; room.add_child(_beam); _beam.position = position + Vector3(0, 0, HANG.z)

## The light comes on over it, not at the first try.
func wake() -> void:
	for q in [[.45, .06], [.0, .34], [.7, .07], [.15, .09], [1.0, .0]]:
		if q[0] in [.45, .7]: Snd.play("m_lamp%d" % (0 if q[0] == .45 else 1), _light.global_position, 0.0, "World", 1.6)
		beam = q[0]; if q[1] > 0.0: await get_tree().create_timer(q[1]).timeout
	_quiet = 2.5

## The stand is solid, for a hand that is not busy with what is on it. The same kind of answer as WindowRoom.solid.
func out(q: Vector3, near: float) -> Vector3:
	if done: return Vector3.ZERO
	var l := q - position; var r := Vector2(l.x, l.z)
	if l.y < .92 and l.y > .25 and r.length() < .033 + near and r.length() > .001: var o := r / r.length() * (.033 + near - r.length()); return Vector3(o.x, 0, o.y)
	var t := Transform3D(Basis(Vector3.RIGHT, LEAN), Vector3(0, HIGH, 0)); var k := t.affine_inverse() * l
	if absf(k.x) > .210 + near or absf(k.z) > .222 + near: return Vector3.ZERO
	var over := .0065 + near - k.y; if over <= 0.0 or k.y < -.035 - near: return Vector3.ZERO
	return t.basis * (Vector3(0, over, 0) if k.y > -.018 else Vector3(0, -.035 - near - k.y, 0))

# ---------------------------------------------------------------- taking things

func _process(dt: float) -> void:
	_t += dt; _quiet += dt
	for i in 2: _hand(i, p.hands[i], dt)
	if not _has.values().has("board"): _back(_board, _rest_b, dt)
	if not _has.values().has("pen"): _lift_pen(); _put_back(dt)
	if _scratch: _scratch.gain = lerpf(_scratch.gain, -40.0 if not _down else _loud, 1.0 - exp(-dt * 26.0))
	var e := beam * room._dim; _light.light_energy = LIGHT * e * _glow; _light.visible = e > .003; _shaft.set_shader_parameter("power", e * _glow); _beam.visible = e > .003
	if done or _busy: return
	# Nobody has touched it for a while: the pen gives a little roll, and the light over it comes up.
	if _quiet > (5.5 if _asked < 3 else 14.0) and beam > .95: _quiet = 0.0; _asked += 1; nudge()
	if not _down and _long > LEAST: _up_for += dt; if _up_for > 1.1: _finish()

func _home() -> Transform3D: return _rest_p if done else _board.transform * ON_PAPER

func _put_back(dt: float) -> void:
	if _pen.has_meta("away"): _back(_pen, _home(), dt)
	elif not _rolling: _pen.transform = _home()                    # it lies on the board, and goes where the board goes
var _rolling := false

func _back(n: Node3D, to: Transform3D, dt: float) -> void:
	if n.transform.is_equal_approx(to): return
	n.transform = n.transform.interpolate_with(to, 1.0 - exp(-dt * 11.0)); if n.transform.origin.distance_to(to.origin) < .0006 and n.has_meta("away"): n.remove_meta("away"); n.transform = to; Snd.play("pen_down" if n == _pen else "board_down", n.global_position, -6.0, "World", .6)

func _hand(i: int, h: Hand, dt: float) -> void:
	var on := h.seen and h.holding()
	if on and not _was[i] and not _has.has(h) and not _busy and not done and beam > .5:
		var g := h.grip(); var to_pen := _far_pen(g); var to_board := _far_board(g)
		if not _has.values().has("pen") and to_pen < .11 and to_pen < to_board + .06: _take(h, "pen")
		elif not _has.values().has("board") and to_board < .06: _take(h, "board")
	if not on and _has.has(h) and (h.seen or not h.holding()): _drop(h)
	_was[i] = on
	if _has.get(h, "") == "board":
		_board.global_transform = Transform3D(h.carry().basis.orthonormalized(), h.grip()) * _in
	elif _has.get(h, "") == "pen": _write(h, dt)

func _far_pen(g: Vector3) -> float:
	var a := _pen.global_transform * Vector3(0, 0, .01); var b := _pen.global_transform * Vector3(0, 0, .135); return g.distance_to(Geometry3D.get_closest_point_to_segment(g, a, b))
func _far_board(g: Vector3) -> float:
	var l := _board.global_transform.affine_inverse() * g; return (l - Vector3(clampf(l.x, -.131, .131), clampf(l.y, -.186, .186), 0)).length()

func _take(h: Hand, what: String) -> void:
	_has[h] = what; _quiet = 0.0; h.buzz(.45, .04); var n := _pen if what == "pen" else _board; n.set_meta("away", true); Snd.play("pen_up" if what == "pen" else "board_up", h.grip(), -4.0, "World", .6)
	if what == "pen": h.clasp = GRASP; _clear = false; _since = _t
	else: h.clasp = PINCH; _in = Transform3D(h.carry().basis.orthonormalized(), h.grip()).affine_inverse() * _board.global_transform

func _drop(h: Hand) -> void:
	if _has.get(h, "") == "pen": _lift_pen()
	_has.erase(h); h.clasp = PackedVector3Array(); h.pinned = null

func let_go() -> void: for h: Hand in _has.keys(): _drop(h)

# ---------------------------------------------------------------- writing

var _loud := -40.0
var _point := Vector3.ZERO               # where the tip would be without the paper
## The pen sits between your finger and thumb and points away from the back of your hand. Close to the paper it stands up far enough to write, so no wrist has to bend for it.
func _write(h: Hand, dt: float) -> void:
	var f := h.frame(h.real); var by := h.carry().basis.orthonormalized(); var s := -1.0 if h.left else 1.0
	var g := (f * GRASP[4] + f * GRASP[9]) * .5; var tail := (by * Vector3(-.16 * s, .94, .30)).normalized()
	var b := _board.global_transform.orthonormalized(); var in_b := b.affine_inverse()
	var near := in_b * (g - tail * TIP); var over := absf(near.x) < SHEET.x * .5 + .03 and absf(near.y) < .20
	var k := smoothstep(.10, .02, near.z) if over else 0.0; var up := tail.dot(b.basis.z); if up < .60: tail = tail.lerp((tail - b.basis.z * up).normalized() * .80 + b.basis.z * .60, k).normalized()
	var tip := g - tail * TIP; _point = tip; var l := in_b * tip; var push := Vector3.ZERO; var paper := OFF.z + .0002
	if over and l.z < paper + .004 and l.z > -.12: push = b.basis.z * (paper - l.z); l.z = paper                     # you cannot push it through
	if (l.z > paper + .014 or not over) and _t > _since + .30: _clear = true
	h.pinned = Transform3D(f.basis, f.origin + push) if push != Vector3.ZERO else null
	var need := 0.0
	if over:
		need = 5.0
		for i in 6:
			var low := INF; for j in range(10, 25): low = minf(low, (in_b * (f * (FOLDS[i] as PackedVector3Array)[j] + push)).z)
			if low > paper + .0095: need = float(i); break
	_fold = lerpf(_fold, need, 1.0 - exp(-dt * 14.0)); var i0 := mini(int(_fold), 4); var mix_ := PackedVector3Array(FOLDS[i0]); for j in mix_.size(): mix_[j] = mix_[j].lerp(FOLDS[i0 + 1][j], _fold - i0)
	h.clasp = mix_
	var side := b.basis.x if absf(tail.dot(b.basis.x)) < .9 else b.basis.y; side = (side - tail * side.dot(tail)).normalized(); _pen.global_transform = Transform3D(Basis(side, tail.cross(side), tail), tip + push)
	var q := Vector2(l.x, l.y); var on := push != Vector3.ZERO and _clear and absf(l.x) < SHEET.x * .5 - .003 and absf(l.y - OFF.y) < SHEET.y * .5 - .003 and not done and not _busy
	if not on: _lift_pen(); return
	if not _down: _down = true; _at = q; _now = PackedVector2Array([q]); _mesh = null; h.buzz(.35, .02); if _scratch == null: _scratch = Snd.play("pen_loop", _pen, 0.0, "World", .5); _scratch.gain = -40.0
	var was := _at; _at = _at.lerp(q, 1.0 - exp(-dt * 34.0)); var v := was.distance_to(_at) / maxf(dt, .002); _loud = clampf(-34.0 + 34.0 * smoothstep(.0, .22, v), -40.0, 0.0); _quiet = 0.0
	if _now[_now.size() - 1].distance_to(_at) > .0007:
		_long += _now[_now.size() - 1].distance_to(_at); _now.append(_at); h.buzz(clampf(.05 + v * .35, .05, .22), .02)
		_mesh = _line(_now, _mesh); _up_for = 0.0

func _lift_pen() -> void:
	if not _down: return
	_down = false; _up_for = 0.0; if _now.size() > 1: kept.append(_now)
	_now = PackedVector2Array(); _mesh = null

## A line of ink: thin where the pen was quick, and round at both ends.
func _line(a: PackedVector2Array, on: MeshInstance3D = null, moved := Vector2.ZERO) -> MeshInstance3D:
	if on == null: on = MeshInstance3D.new(); on.material_override = _ink; on.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _board.add_child(on)
	if a.size() < 2: return on
	var v := PackedVector3Array(); var n := PackedVector3Array(); var ix := PackedInt32Array(); var last := a.size() - 1; var w := WIDE
	for i in a.size():
		var d := (a[mini(i + 1, last)] - a[maxi(i - 1, 0)]).normalized(); var step := a[i].distance_to(a[maxi(i - 1, 0)]); w = lerpf(w, WIDE * lerpf(1.15, .62, smoothstep(.0008, .006, step)), .35); var u := Vector2(-d.y, d.x) * w * .5 * (.45 if i == 0 or i == last else 1.0); var c := a[i] + moved
		v.append(Vector3(c.x + u.x, c.y + u.y, OFF.z + .0003)); v.append(Vector3(c.x - u.x, c.y - u.y, OFF.z + .0003)); n.append(Vector3.BACK); n.append(Vector3.BACK)
		if i > 0: var k := i * 2; for q in [k - 2, k - 1, k, k - 1, k + 1, k]: ix.append(q)
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); on.mesh = mesh; return on

# ---------------------------------------------------------------- signed

## The light goes. Somebody writes. When it comes back there is a second name on the form, and it is in your hand.
func _finish() -> void:
	_busy = true; if _scratch: Snd.stop(_scratch); _scratch = null
	await get_tree().create_timer(.5).timeout
	for q in [[.35, .07], [1.0, .10], [.0, .0]]: room.dim(q[0]); if q[1] > 0.0: await get_tree().create_timer(q[1]).timeout
	Snd.play("m_lamp0", _light.global_position, -2.0, "World", 1.2)
	for h: Hand in _has.keys(): if _has[h] == "pen": writer = 0 if h.left else 1; h.buzz(.5, .06); _drop(h)          # somebody takes it out of your hand
	await get_tree().create_timer(.75).timeout
	for h: Hand in _has.keys(): h.buzz(.6, .08); _drop(h); Snd.play("board_down", _desk, -3.0, "World", .6); _board.transform = _rest_b; _board.remove_meta("away"); await get_tree().create_timer(.45).timeout          # and the board
	Snd.play("pen_sign", _board, 3.0, "World", .8)
	await get_tree().create_timer(2.1).timeout
	_witness(true); done = true; _busy = false
	Snd.play("m_lamp1", _light.global_position, -2.0, "World", 1.2); create_tween().tween_method(room.dim, .0, 1.0, .5)
	await get_tree().create_timer(1.3).timeout
	signed.emit()

func _witness(_new: bool) -> void:
	var low := INF; var high := -INF
	var mine := kept.filter(func(s: PackedVector2Array): var m := s[s.size() / 2]; return m.y > LINE - .018 and m.y < LINE + .055); if mine.is_empty(): mine = kept
	for s: PackedVector2Array in mine:
		for q in s: low = minf(low, q.y); high = maxf(high, q.y)
	if mine.is_empty(): return
	# the same strokes one line further down, with a hand that shakes a little
	var r := RandomNumberGenerator.new(); r.seed = 3; var small := minf(1.0, .030 / maxf(high - low, .001)); var mid := (low + high) * .5
	for s: PackedVector2Array in mine:
		var o := PackedVector2Array(); var i := 0
		for q in s: o.append(Vector2(q.x * lerpf(1.0, small, .5) + sin(i * .9) * .00035 + r.randf_range(-.00012, .00012), LINE + NEXT + .012 + (q.y - mid) * small + sin(i * .7 + 1.0) * .00035)); i += 1
		_line(o)

## Something to say: over here first.
func nudge() -> void:
	if done or _busy: return
	Snd.play("pen_roll", _pen, 0.0, "World", .8); var t := create_tween(); t.tween_method(func(v: float): _glow = v, 1.0, 1.9, .5).set_trans(Tween.TRANS_SINE); t.tween_interval(1.4); t.tween_method(func(v: float): _glow = v, 1.9, 1.0, 1.2).set_trans(Tween.TRANS_SINE)
	if not _has.values().has("pen"): _rolling = true; var u := create_tween(); u.tween_method(func(v: float): _pen.transform = _home() * Transform3D(Basis(Vector3.BACK, sin(v * TAU * 2.0) * 1.1 * (1.0 - v)), Vector3.ZERO), 0.0, 1.0, .9); u.finished.connect(func(): _rolling = false)
