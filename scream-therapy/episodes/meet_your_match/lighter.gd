class_name Lighter
extends Node3D
## Your lighter, on the bedside table. Take it, pull the trigger, and it burns until you let go of it. Then it goes back to the table by itself.
##
## Nobody can get stuck on this. Any way of taking it will do, it catches by itself once it is near the wick, it glints while somebody is looking for it, and in the end it comes to you.
## While `may` is false it only sparks.

signal lit
signal spat

const WICK := Vector3(-.001, .0535, 0)
const HINGE := Vector3(-.0182, .035, 0)
const WHEEL := Vector3(.0104, .0456, 0)

var p: Player
var may := true                                  # there is something left in it
var want := false                                # it is dark, and somebody ought to do something about it
var wick := Vector3.INF                          # what it is wanted for
var fire := 0.0
var tip := Vector3(.7, .7, -.1)
var home := Transform3D.IDENTITY
var hand: Hand
var taken = null                                 # he has it: a Transform3D
var busy: Callable = func(_h: Hand) -> bool: return false
var flame: Flame
var flash := 0.0                                 # the light of the sparks
var flash_at := Vector3.ZERO
var idle := 0.0                                  # how long it has been wanted for
var lone := false                                # there is no hand to be seen at all

var _lid: MeshInstance3D
var _wheel: MeshInstance3D
var _mat: ShaderMaterial
var _sparks: MeshInstance3D
var _sparks_mat: ShaderMaterial
var _open := 0.0
var _opens := 0.0
var _spin := 0.0
var _down := 0.0                                 # the thumb is on its way
var _was_down := false
var _had := 0.0                                  # how long you have had it
var _rest := 0.0                                 # since the last go
var _given := false                              # it came to you: you need not be holding on to it
var _back := 1.0
var _back_from := Transform3D.IDENTITY
var _loop: Snd.Voice
var _was := Vector3.INF
var _v := Vector3.ZERO

func setup(who: Player, mat: ShaderMaterial, at: Transform3D) -> void:
	p = who; home = at; transform = at; process_priority = 4; _mat = mat; var all: Node3D = load("res://art/dark_lighter.glb").instantiate()
	for k in ["case", "lid", "wheel"]:
		var q: MeshInstance3D = all.find_child(k, true, false); q.get_parent().remove_child(q); q.owner = null; add_child(q); q.transform = Transform3D.IDENTITY; q.position = {"case": Vector3.ZERO, "lid": HINGE, "wheel": WHEEL}[k]; q.material_override = mat; q.layers = 2; q.extra_cull_margin = .05
		if k == "lid": _lid = q
		if k == "wheel": _wheel = q
	all.free(); flame = Flame.new(); add_child(flame); flame.setup(.72); flame.top_level = true
	_sparks_mat = ShaderMaterial.new(); _sparks_mat.shader = load("res://episodes/meet_your_match/sparks.gdshader"); _sparks_mat.set_shader_parameter("age", 1.0); var g := QuadMesh.new(); g.size = Vector2(.13, .13); _sparks = Build.mesh(self, g, Vector3.ZERO, _sparks_mat); _sparks.top_level = true; _sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _sparks.visible = false; _sparks.extra_cull_margin = .2

func bright() -> float: return flame.bright() if fire > 0.0 else 0.0
func near_enough(h: Hand) -> float: return Geometry3D.get_closest_point_to_segment(h.grip(), global_transform * Vector3(0, -.02, 0), global_transform * Vector3(0, .07, 0)).distance_to(h.grip())
## How far off you can be and still get hold of it.
func reach() -> float: return .19 if want else .10

func take(h: Hand, given := false) -> void:
	hand = h; _given = given; _had = 0.0; _rest = .25; _back = 1.0; _was_down = h.squeezing(); Grasp.taken(self, h, "lighter"); h.buzz(.4, .05); lid(true)
func lid(up: bool) -> void:
	if (_opens > .5) == up: return
	_opens = 1.0 if up else 0.0; Snd.play("zip_open" if up else "zip_shut", self, -3.0, "World", .6)
func put_back() -> void:
	if hand: hand.clasp = PackedVector3Array()
	hand = null; snuff(); _back = 0.0; _back_from = global_transform.orthonormalized()
func snuff() -> void:
	if fire > 0.0: fire = 0.0; flame.goes_out(); if _loop: Snd.fade(_loop, -50.0, .1, true)
	_loop = null; lid(false)

## The thumb goes over the wheel.
func strike() -> void:
	if fire > 0.0: return
	lid(true); _down = 1.0; _spin += 2.6; _rest = .55; flash = 1.0; flash_at = global_transform * (WICK + Vector3(0, .05, 0)); _sparks.global_position = global_transform * WICK; _sparks.visible = true; _sparks_mat.set_shader_parameter("age", 0.0); _sparks_mat.set_shader_parameter("seed", randf() * 50.0)
	if hand: hand.buzz(.6, .06)
	if not may: Snd.play("zip_miss%d" % (randi() % 3), self, 4.0, "World", .7); spat.emit(); return
	Snd.play("zip_light%d" % (randi() % 2), self, 2.0, "World", .6); fire = .02; flame.flare(); flame.size = .3; _loop = Snd.play("match_loop", flame, -14.0, "World", .5); lit.emit()

func _process(dt: float) -> void:
	_held(dt); idle = idle + dt if want and fire <= 0.0 else 0.0; _helped(); _rest -= dt; _down = maxf(_down - dt * 3.5, 0.0); _spin = maxf(_spin, 0.0); flash = maxf(flash - dt * 2.2, 0.0)
	_open = move_toward(_open, _opens, dt * 9.0); _lid.rotation.z = 2.25 * smoothstep(0.0, 1.0, _open); _wheel.rotation.z = lerp_angle(_wheel.rotation.z, -_spin, 1.0 - exp(-dt * 30.0))
	if hand: var a := Grasp.fingers("lighter"); hand.clasp = Grasp.fingers("lighter_down") if _down > .25 or fire > 0.0 else a
	tip = global_transform * WICK; var v := (tip - _was) / maxf(dt, .001) if _was != Vector3.INF else Vector3.ZERO; _was = tip; _v = _v.lerp(v.limit_length(3.0), 1.0 - exp(-dt * 10.0))
	fire = move_toward(fire, 1.0, dt * 6.0) if fire > 0.0 else 0.0; flame.size = fire; flame.global_position = tip; flame.wind = _v; tip += Vector3(0, .012, 0)
	_mat.set_shader_parameter("glint", (.10 + .10 * sin(idle * 4.0)) * smoothstep(1.0, 3.5, idle) if want and hand == null else 0.0)
	if _sparks.visible: var a: float = _sparks_mat.get_shader_parameter("age") + dt * 2.6; _sparks_mat.set_shader_parameter("age", a); _sparks.visible = a < 1.0

func _held(dt: float) -> void:
	if taken != null: if hand: hand.clasp = PackedVector3Array(); hand = null
	if taken != null: _back = 1.0; global_transform = taken; return
	if hand:
		if not hand.seen and p.xr: return
		if _given and hand.holding(): _given = false
		if not _given and not hand.holding(): put_back(); return
		Grasp.settle(self, hand.carry() * Grasp.hold("lighter", hand.left), dt); _had += dt; var down := hand.squeezing(); var pulled := down and not _was_down; _was_down = down
		if fire > 0.0 or _rest > 0.0: return
		var there := wick != Vector3.INF and tip.distance_to(wick) < .32
		if pulled or want and may and (there and _had > .5 or _had > 2.6): strike()                                          # the trigger, or by itself once it is where it should be
		return
	if _back < 1.0:
		_back = minf(_back + dt / .45, 1.0); var k := smoothstep(0.0, 1.0, _back); global_transform = _back_from.interpolate_with(home, k).translated_local(Vector3(0, .06 * sin(k * PI), 0)); if _back >= 1.0: Snd.play("m_tick", self, -8.0, "World", .6, 1.2)
	for h in p.hands:
		if h.seen and h.holding() and not busy.call(h) and near_enough(h) < reach(): take(h); return

## Whoever cannot find it gets it.
func _helped() -> void:
	if not want or fire > 0.0: return
	var seen := p.hands.filter(func(h: Hand): return h.seen and not busy.call(h)); lone = seen.is_empty()
	if hand or idle < 9.0 or lone: return
	var best: Hand = seen[0]
	for h: Hand in seen: if near_enough(h) < near_enough(best): best = h
	take(best, true)
