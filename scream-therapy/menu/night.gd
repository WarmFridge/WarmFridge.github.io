class_name NightSill
extends Node3D
## Behind the window of the dark: a deep sill of bare boards with a candle on it that has nearly burned down.

const DEEP := .30                        # from the glass to where the dark begins
const AT := Vector3(-.115, .021, -.245)  # the candle, from the middle of the sill
const SPOTS := [Vector3(0, 0, 9), Vector3(.35, 0, 3.24), Vector3(.35, .05, 2.25), Vector3(.30, .13, 1.35), Vector3(.235, .23, .64)]          # where he is, each time it goes out. The first time there is nobody
const BURNS := 2.6; const DARK := 2.7

var candle: Candle
var pane: ShaderMaterial                 # the dark
var taken := false                       # and somebody has carried it off
var gone := false                        # it has started: whatever you do now
var _glass: ShaderMaterial
var _light: OmniLight3D
var _room: WindowRoom
var _u := 0.0
var _n := 0
var _was := 0.0
var _used := 0.0
var _fog := 0.0

## n: the wall it is in, sill and high: its opening.
func setup(room: WindowRoom, inv: Transform3D, glass: ShaderMaterial, sill: float, wide: float, high: float, wood: Material) -> void:
	_room = room; _glass = glass; glass.set_shader_parameter("dirty", .45); glass.set_shader_parameter("mouth", Vector2(.735, .19)); position = Vector3(0, sill, 0); var z0 := -.125; var z1 := z0 - DEEP; var mid := (z0 + z1) * .5; var w := wide + .02
	for s in [-1.0, 1.0]: Build.panel(self, Vector3(s * w * .5, high * .5, mid), Vector2(DEEP, high + .02), Vector3(-s, 0, 0), Vector3.UP, wood, Rect2(.25 + .1 * s, .1, DEEP / 1.2, high / 1.2))
	Build.panel(self, Vector3(0, .020, mid), Vector2(w, DEEP), Vector3.UP, Vector3.FORWARD, wood, Rect2(.1, .5, w / 1.2, DEEP / 1.2)); Build.panel(self, Vector3(0, high, mid), Vector2(w, DEEP), Vector3.DOWN, Vector3.FORWARD, wood, Rect2(.3, .7, w / 1.2, DEEP / 1.2))
	pane = ShaderMaterial.new(); pane.shader = load("res://menu/night_window.gdshader"); pane.set_shader_parameter("to_window", inv); pane.set_shader_parameter("man", load("res://art/night_man.png")); Build.panel(self, Vector3(0, high * .5, z1), Vector2(w, high + .02), Vector3.BACK, Vector3.UP, pane)
	candle = stick(room.p, self, Transform3D(Basis(Vector3.UP, .6), AT), .20)
	_light = Build.soft_light(self, AT + Vector3(0, .26, .02), Color(1.0, .60, .28), 0.0, 2.6); _light.omni_attenuation = 1.3

static func stick(p: Player, to: Node3D, at: Transform3D, left: float) -> Candle:
	var all: Node3D = load("res://art/dark_table.glb").instantiate(); var m := ShaderMaterial.new(); m.shader = load("res://episodes/meet_your_match/night.gdshader"); m.set_shader_parameter("street", 0.0)
	for k in ["a", "n", "r"]: m.set_shader_parameter("tex_" + k, load("res://art/dark_table_%s.png" % k))
	var c := Candle.new(); to.add_child(c); c.may_hold = false; c.setup(p, all, m, at); c.left = left; all.free(); for q: MeshInstance3D in [c.stick, c.wax]: q.layers = 1; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return c

## k: how long you have been looking at it, 0..1.
func tell(k: float, t: float) -> void:
	var dt := clampf(t - _was, 0.0, .1); _was = t; var up := _room._up; var at := global_transform * (AT + Vector3(0, .2, .1))
	if up > .3 and not gone and not candle.lit and _u < BURNS: candle.light(); candle.flame.up = 0.0
	if not gone:
		var on := k > .35 and up > .9
		if on or _u > BURNS: _u += dt
		elif k < .04: _u = 0.0; _n = 0
		else: _u = maxf(_u - dt, 0.0)
		var low := smoothstep(BURNS - 1.0, BURNS - .1, _u) if _u < BURNS else 1.0; candle.low = 1.0 - .72 * low; candle.air = Vector3(.9 * sin(t * 9.0), 0, .7) * low
		if _u >= BURNS and candle.lit: candle.out("blow", -15.0); pane.set_shader_parameter("spot", SPOTS[_n]); pane.set_shader_parameter("side", 1.0 if _n >= 3 else 0.0); _knocked = false
		if _n == 4 and _u > BURNS + 1.25 and not _knocked: _knocked = true; Snd.play("knock2", global_transform * Vector3(.1, .5, -.05), -9.0, "World", 1.0, 1.25)
		if _u >= BURNS + DARK: _u = .4; _n = _n % 4 + 1; candle.light(); Snd.play("match_light2", at, -14.0, "World", .8, .72)
	_used = move_toward(_used, 0.0 if candle.lit else 1.0, dt * (9.0 if candle.lit else .85)); pane.set_shader_parameter("used", _used * _used * (3.0 - 2.0 * _used))
	_fog = move_toward(_fog, 1.0 if _n == 4 and not candle.lit and not gone else 0.0, dt * (.55 if _n == 4 else 1.4)); _glass.set_shader_parameter("fog", _fog * (.55 + .25 * sin(t * 1.5)))
	var b := candle.bright(); pane.set_shader_parameter("fire", b); _light.light_energy = up * b * .62; _light.visible = _light.light_energy > .002; candle.visible = (up > .02 or gone) and not taken
var _knocked := false
