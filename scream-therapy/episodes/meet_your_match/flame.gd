class_name Flame
extends Node3D
## One small flame, with the glow round it. It stands upright whatever carries it, and leans away from where it is going.

var size := 0.0                                  # 0 out, 1 burning
var wind := Vector3.ZERO
var big := 1.0
var up := 0.0                                    # still flaring up
var glow_power := .42
var _mat: ShaderMaterial
var _glow: ShaderMaterial
var _now := 0.0
var _smoke: ShaderMaterial
var _puff: MeshInstance3D
var _gone := 9.0

func setup(how_big: float) -> void:
	big = how_big; _now = randf() * 40.0
	_mat = ShaderMaterial.new(); _mat.shader = load("res://episodes/meet_your_match/flame.gdshader"); _mat.set_shader_parameter("seed", randf() * 30.0); var q := QuadMesh.new(); q.size = Vector2(.05, .09); var f := Build.mesh(self, q, Vector3.ZERO, _mat); f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; f.extra_cull_margin = .1
	_glow = ShaderMaterial.new(); _glow.shader = load("res://core/glow.gdshader"); _glow.set_shader_parameter("tint", Color(1.0, .56, .20)); _glow.set_shader_parameter("power", 0.0); var g := QuadMesh.new(); g.size = Vector2(.34, .34); var h := Build.mesh(self, g, Vector3(0, .022, 0), _glow); h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; h.extra_cull_margin = .4
	_smoke = ShaderMaterial.new(); _smoke.shader = load("res://episodes/meet_your_match/smoke.gdshader"); _smoke.set_shader_parameter("age", 1.0); var s := QuadMesh.new(); s.size = Vector2(.09, .26); _puff = Build.mesh(self, s, Vector3(0, .13, 0), _smoke); _puff.top_level = true; _puff.visible = false; _puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func flare() -> void: up = 1.0
func goes_out() -> void: _gone = 0.0; _puff.visible = true; _puff.global_position = global_position + Vector3(0, .12, 0); _smoke.set_shader_parameter("seed", randf() * 9.0)
## How much light it gives just now, about 1.
func bright() -> float: return size * (1.0 + .9 * up * up) * (1.0 + .05 * sin(_now * 11.0) + .04 * sin(_now * 23.7) + .03 * sin(_now * 5.1)) * (1.0 - clampf(wind.length() * .22, 0.0, .45))
func _process(dt: float) -> void:
	_now += dt; up = maxf(up - dt * 1.8, 0.0); _gone += dt / 2.2
	if _puff.visible: _smoke.set_shader_parameter("age", _gone); _puff.visible = _gone < 1.0
	var cam := get_viewport().get_camera_3d(); var side := 0.0
	if cam: side = -wind.dot(cam.global_basis.x)
	_mat.set_shader_parameter("size", size * big * (1.0 + .8 * up)); _mat.set_shader_parameter("lean", Vector2(clampf(side * 1.1, -1.6, 1.6), clampf(wind.length() * .6 + up, 0.0, 1.0))); _glow.set_shader_parameter("power", bright() * glow_power * big)
