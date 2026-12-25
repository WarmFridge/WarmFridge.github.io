class_name Pits
extends Node
## The holes in the back of a hand: which are there, how far open, who sits in them, how much blood stands in them, and what has been drawn and scratched on the skin.
## The places are in the frame of the open right hand (tools/build_holes.py); core/holes.gdshaderinc draws them.

signal opened(i: int, where: Vector3)

const MANY := 96
const NOBODY := -9.0

var h: Hand
var mats: Array[ShaderMaterial] = []     # the hand itself, and the same hand in the magnifying glass
var at: Array = []                       # x, z, how wide, how high the hand is there
var map: Array = []
var stage := PackedFloat32Array()        # below 0 nothing, 0 to 1 a red spot that comes up, 1 to 2 it opens, 2 it is there
var pace := PackedFloat32Array()         # how much of that in a second
var up := PackedFloat32Array()           # who sits in it, and how high
var want := PackedFloat32Array()
var lean := PackedVector2Array()
var blood := PackedFloat32Array()
var fill := PackedFloat32Array()         # how fast that rises
var torn: Array[int] = []                # the ones you have had something out of
var stir := 0.0                          # 0 they keep still, 1 they come up to look
var shy: Array[Vector3] = []             # what they hide from: places in the frame of the hand
var truth := false
var least := 0.0                         # nobody comes higher than this while somebody else is looking
var _marks: Image
var _real: Image                         # what is really on your skin
var _tex: ImageTexture
var _dirty := false
var _a := PackedVector4Array()
var _b := PackedVector4Array()
var _t := 0.0
var _r := RandomNumberGenerator.new()

func setup(hand: Hand) -> void:
	h = hand; _r.seed = 11
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://episodes/hole_in_one/holes.json")); at = j.at; map = j.map
	for q in [stage, pace, up, want, blood, fill]: q.resize(MANY)
	lean.resize(MANY); _a.resize(MANY); _b.resize(MANY); stage.fill(-1.0); up.fill(-1.0); want.fill(-1.0)
	for i in MANY: lean[i] = Vector2(_r.randf_range(-1, 1), _r.randf_range(-1, 1))
	_marks = Image.create(448, 560, false, Image.FORMAT_RG8); _marks.fill(Color.BLACK); _real = _marks.duplicate(); _tex = ImageTexture.create_from_image(_marks)
	h._mat.shader = load("res://core/hand_holes.gdshader"); dress(h._mat)

func dress(m: ShaderMaterial) -> void:
	mats.append(m); m.set_shader_parameter("holes_map", load("res://art/holes.png")); m.set_shader_parameter("skin_grain", load("res://art/skin_grain.png")); m.set_shader_parameter("marks", _tex); m.set_shader_parameter("truth", float(truth))
	_show()

func spot(i: int) -> Vector3: return Vector3(at[i][0], at[i][3], at[i][1])
func where(i: int) -> Vector3: return h.frame() * spot(i)
func out_of(i: int) -> Vector3: return (h.frame().basis * Vector3(at[i][0] * 4.0, 1.0, 0.0)).normalized()       # away from the skin
func there(i: int) -> bool: return stage[i] >= 1.6
func shut(i: int) -> bool: return stage[i] < 0.0
func count() -> int:
	var n := 0; for i in MANY: n += int(stage[i] >= 0.0)
	return n

## They are simply there. Used for the five you come in with.
func have(ids: Array) -> void: for i in ids: stage[i] = 2.0; _sore(i, 1.0)
## A red spot comes up, and after so many seconds it opens.
func begin(i: int, sec: float) -> void: if i >= 0 and stage[i] < 0.0: stage[i] = 0.0; pace[i] = 1.0 / maxf(sec, .1)
## The next one that is not there yet, the nearest to this place on the skin; or simply the next in the order in which they were laid out.
func next(near := Vector2.INF, within := INF) -> int:
	var best := -1; var d := within
	for i in at.size() - 1:                                       # the last one is kept for last
		if stage[i] >= 0.0: continue
		if near == Vector2.INF: return i
		var l := near.distance_to(Vector2(at[i][0], at[i][1])); if l < d: d = l; best = i
	return best
## The nearest one that is open and has not been emptied.
func nearest(q: Vector3, within: float) -> int:
	var best := -1; var d := within
	for i in MANY:
		if not there(i) or i in torn: continue
		var l := q.distance_to(where(i)); if l < d: d = l; best = i
	return best

func empty(i: int) -> void: torn.append(i); up[i] = NOBODY; want[i] = NOBODY; fill[i] = _r.randf_range(.16, .30); _sore(i, .7)

## What was there all along.
func see(on: bool) -> void:
	truth = on; _tex.update(_real if on else _marks)
	for m in mats: m.set_shader_parameter("truth", float(on))
	_show()

# ---------------------------------------------------------------- pen and fingernails
func _px(q: Vector2) -> Vector2: return Vector2((q.x - map[0]) / map[2] * 448.0, (q.y - map[1]) / map[3] * 560.0)
func _sore(i: int, much: float) -> void: _dab([_marks], _px(Vector2(at[i][0], at[i][1])), at[i][2] * 4000.0 * 1.6 + 7.0, 1, .62 * much, 1.6)
## A line from a to b on the skin (in the frame of the hand, seen from above).
func ink(a: Vector2, b: Vector2) -> void: _line(a, b, 2.4, 0, .95, 1.0)
func scratch(a: Vector2, b: Vector2, hard: float) -> void:
	var side := (b - a).orthogonal().normalized() * .0016
	for k in 3: _line(a + side * (k - 1), b + side * (k - 1), 3.0 + k % 2, 1, .30 * hard, 1.2)
func _line(a: Vector2, b: Vector2, r: float, ch: int, much: float, sharp: float) -> void:
	var p := _px(a); var q := _px(b); var n := maxi(int(p.distance_to(q) / 2.0), 1); for i in n + 1: _dab([_marks, _real], p.lerp(q, float(i) / n), r, ch, much, sharp)
func _dab(to: Array, c: Vector2, r: float, ch: int, much: float, sharp: float) -> void:
	for y in range(maxi(int(c.y - r * 1.7), 0), mini(int(c.y + r * 1.7) + 1, 560)):
		for x in range(maxi(int(c.x - r * 1.7), 0), mini(int(c.x + r * 1.7) + 1, 448)):
			var v := exp(-pow(Vector2(x, y).distance_to(c) / r, 2.0) * sharp) * much; if v < .01: continue
			for im: Image in to: var o := im.get_pixel(x, y); o[ch] = 1.0 - (1.0 - o[ch]) * (1.0 - v); im.set_pixel(x, y, o)
	_dirty = true

func _process(dt: float) -> void:
	if h == null: return
	_t += dt
	if _dirty and Engine.get_process_frames() % 2 == 0: _dirty = false; _tex.update(_real if truth else _marks)
	for i in MANY:
		var s := stage[i]; if s < 0.0: continue
		if s < 2.0:
			var fast := pace[i] if s < 1.0 else 2.6; stage[i] = minf(s + dt * fast, 2.0)
			if s < 1.0 and stage[i] >= 1.0: _sore(i, 1.0); opened.emit(i, where(i)); up[i] = -1.1; want[i] = -.75
		if fill[i] > 0.0: blood[i] = minf(blood[i] + dt * fill[i], 1.0)
		if up[i] > -2.0:
			if _r.randf() < dt * (.15 + 1.1 * stir): want[i] = lerpf(-.95, _r.randf_range(-.85, .55), stir) if _r.randf() < .75 else -1.0; lean[i] = lean[i].lerp(Vector2(_r.randf_range(-1, 1), _r.randf_range(-1, 1)), .7)
			var goal := minf(want[i], least)
			for q in shy: if q.distance_to(spot(i)) < .022: goal = -1.15
			up[i] = move_toward(up[i], goal, dt * (3.2 if goal < up[i] else .55))
	_show()

func _show() -> void:
	for i in MANY:
		if i >= at.size() or stage[i] < 0.0 or (truth and not i in torn): _a[i] = Vector4.ZERO; _b[i] = Vector4(NOBODY, 0, 0, 0); continue
		var q: Array = at[i]; var s := stage[i]; var wide: float = q[2]
		if s < 1.0: _a[i] = Vector4(q[0], q[1], wide, q[3]); _b[i] = Vector4(NOBODY, 0, 0, -maxf(smoothstep(0.0, .85, s), .01)); continue
		var k := clampf(s - 1.0, 0.0, 1.0); var o := smoothstep(0.0, .7, k) * (1.0 + .22 * sin(minf(k / .75, 1.0) * PI) * float(k > .3))
		var wob := .10 * sin(_t * (1.7 + i % 5 * .3) + i) if up[i] > -1.0 else 0.0
		_a[i] = Vector4(q[0], q[1], maxf(wide * o, .0001), q[3]); _b[i] = Vector4(up[i], lean[i].x * .8 + wob, lean[i].y * .8 + wob * .7, blood[i])
	for m in mats: m.set_shader_parameter("pits", _a); m.set_shader_parameter("pits_in", _b)
