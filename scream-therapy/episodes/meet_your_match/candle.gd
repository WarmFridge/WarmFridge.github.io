class_name Candle
extends Node3D
## The only light there is: a brass candlestick with a candle that gets shorter all night.
##
## Take it by the stem and hold it up, and look round with it. Let go and it goes back to the table by itself.
## The flame leans away from whatever moves the air, and now and then it nearly goes out. The story does that with dip().

signal dipped                                    # it is as dark as it is going to get

const FOOT := .150                               # where the wax begins, up the stick
const WICK := .0365                              # and the flame, above the last inch of it
const STEM := Vector3(0, .075, 0)
const TILT := .38                                # no further from upright than this
const LONG := .105                               # how much there is to burn before that last inch

var p: Player
var home := Transform3D.IDENTITY
var lit := false
var left := 1.0                                  # how much of it is left
var air := Vector3.ZERO                          # where the wind comes from, and how much of it there is
var low := 1.0                                   # how far the story has it turned down
var may_hold := true
var busy: Callable = func(_h: Hand) -> bool: return false
var hand: Hand
var taken = null                                 # somebody else has it: a Transform3D
var flame: Flame
var stick: MeshInstance3D
var wax: MeshInstance3D

var _wax_mat: ShaderMaterial
var _was := Vector3.INF
var _v := Vector3.ZERO
var _back := 1.0
var _back_from := Transform3D.IDENTITY
var _loop: Snd.Voice
var _spit := 6.0
var _fire := 0.0
var _r := RandomNumberGenerator.new()

func setup(who: Player, all: Node3D, mat: ShaderMaterial, at: Transform3D) -> void:
	p = who; home = at; transform = at; process_priority = 5; _r.seed = 5
	_wax_mat = mat.duplicate(); _wax_mat.set_shader_parameter("street", 0.0)
	for k in ["stick", "wax"]:
		var q: MeshInstance3D = all.find_child(k, true, false); q.get_parent().remove_child(q); q.owner = null; add_child(q); q.position = Vector3.ZERO if k == "stick" else Vector3(0, FOOT, 0); q.material_override = mat if k == "stick" else _wax_mat; q.layers = 2; q.extra_cull_margin = .15
		if k == "stick": stick = q
		else: wax = q
	flame = Flame.new(); add_child(flame); flame.setup(1.10); flame.top_level = true; _show()

func tip() -> Vector3: return global_transform * Vector3(0, FOOT + WICK + LONG * left, 0)
func bright() -> float: return flame.bright() if lit else 0.0

func light() -> void:
	if lit: return
	lit = true; _fire = .05; flame.flare(); _loop = Snd.play("match_loop", flame, -17.0, "World", .5)
func out(sound := "match_out", vol := 0.0) -> void:
	if not lit: return
	lit = false; _fire = 0.0; flame.size = 0.0; flame.goes_out(); if sound != "": Snd.play(sound, flame, vol, "World", .6)
	if _loop: Snd.fade(_loop, -50.0, .1, true); _loop = null
	_glow_for(1.8)
func _glow_for(sec: float) -> void: create_tween().tween_method(func(v): _wax_mat.set_shader_parameter("warm", v), .22, 0.0, sec)

## Something takes the air out of the room. down: how long it goes, hold: how long it stays that way, up: how long it takes to come back.
func dip(down: float, hold: float, up: float, to := .10, from_where := Vector3(1.4, .2, .4)) -> void:
	var t := create_tween(); t.tween_method(func(v): low = v, low, to, down).set_trans(Tween.TRANS_SINE); t.parallel().tween_method(func(v): air = from_where * v, 0.0, 1.0, down); await t.finished
	dipped.emit(); await get_tree().create_timer(hold).timeout
	t = create_tween(); t.tween_method(func(v): low = v, to, 1.0, up).set_trans(Tween.TRANS_SINE); t.parallel().tween_method(func(v): air = from_where * v, 1.0, 0.0, up); await t.finished

func put_back() -> void:
	if hand: hand.clasp = PackedVector3Array(); hand.pinned = null
	hand = null; _back = 0.0; _back_from = global_transform.orthonormalized()

func _process(dt: float) -> void:
	_held(dt); left = clampf(left, 0.0, 1.0); _show()
	var at := tip(); var v := (at - _was) / maxf(dt, .001) if _was != Vector3.INF else Vector3.ZERO; _was = at; _v = _v.lerp(v.limit_length(3.0), 1.0 - exp(-dt * 10.0))
	flame.global_position = at; flame.wind = _v - air
	_fire = move_toward(_fire, low if lit else 0.0, dt * 5.0); flame.size = _fire * (1.0 - .45 * clampf((_v.length() - .5) * .6, 0.0, 1.0))
	if lit:
		_wax_mat.set_shader_parameter("warm", .85 * bright()); _spit -= dt
		if _spit < 0.0: _spit = _r.randf_range(7.0, 18.0); Snd.play("match_ends", flame, -24.0, "World", .5, _r.randf_range(1.2, 1.6))

func _show() -> void: _wax_mat.set_shader_parameter("tall", LONG * left)

## However you hold it, it stays more or less upright. Your hand turns with it.
func _level() -> void:
	var f := hand.frame(hand.real); var c := Transform3D(f.basis * Basis.from_scale(Vector3(-1, 1, 1)), f.origin) if hand.left else f; var t := c * Grasp.hold("candle", hand.left); var up := t.basis.y.normalized(); var a := up.angle_to(Vector3.UP); var r := Basis.IDENTITY
	if a > TILT: var x := up.cross(Vector3.UP); r = Basis(x.normalized() if x.length() > .05 else t.basis.x.normalized(), a - TILT)
	var o := t * STEM; hand.pinned = Transform3D(r * f.basis, o + r * (f.origin - o))

func _held(dt: float) -> void:
	if taken != null: if hand: put_back()
	if taken != null:  _back = 1.0; global_transform = taken; return
	if hand:
		if not hand.seen and p.xr: return
		if not hand.holding() or not may_hold: put_back(); return
		_level()
		Grasp.settle(self, hand.carry() * Grasp.hold("candle", hand.left), dt); return
	if _back < 1.0:
		_back = minf(_back + dt / .50, 1.0); var k := smoothstep(0.0, 1.0, _back); global_transform = _back_from.interpolate_with(home, k).translated(Vector3(0, .07 * sin(k * PI), 0))
		if _back >= 1.0: Snd.play("m_tick", self, -4.0, "World", .7, .7)
		return
	if not may_hold: return
	for h in p.hands:
		if h.seen and h.holding() and not busy.call(h) and Geometry3D.get_closest_point_to_segment(h.grip(), global_transform * Vector3(0, .02, 0), global_transform * Vector3(0, FOOT + LONG * left, 0)).distance_to(h.grip()) < .085: hand = h; Grasp.taken(self, h, "candle"); h.buzz(.35, .05); Snd.play("m_tick", self, -7.0, "World", .7, .9); return
