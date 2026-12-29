class_name Studio
extends MeshInstance3D
## Whose game this is. The first thing you see: a fridge in the dark with a light on in it, and it opens. Everything behind it is being loaded meanwhile.

const FAR := 2.6
const OPENS := 1.80                      # seconds. The sound has them too (tools/build_menu_real.py studio)
const SHUTS := 4.22

var _m := ShaderMaterial.new()

func show_to(p: Player) -> void:
	top_level = true; process_priority = 30; cast_shadow = SHADOW_CASTING_SETTING_OFF; var q := QuadMesh.new(); q.size = Vector2(2.46, 1.5375); mesh = q
	_m.shader = load("res://core/studio.gdshader"); _m.render_priority = 127; _m.set_shader_parameter("both", load("res://art/studio_a.png")); material_override = _m
	var at := func() -> Transform3D: return p.cam.global_transform.orthonormalized() * Transform3D(Basis.IDENTITY, Vector3(0, 0, -FAR))
	global_transform = at.call(); await get_tree().create_timer(.5).timeout
	global_transform = at.call(); Snd.play("studio", null, -4.0); var t := 0.0; var shaken := false
	while t < SHUTS:
		await get_tree().process_frame; t += minf(get_process_delta_time(), .1); global_transform = global_transform.orthonormalized().interpolate_with(at.call(), 1.0 - exp(-get_process_delta_time() * 3.0))
		var o := smoothstep(OPENS, OPENS + .16, t); var bad := t > OPENS + .10 and t < OPENS + .62 and fmod(t * 9.7, 1.0) < .42          # the bulb needs a moment
		_m.set_shader_parameter("up", smoothstep(.35, 1.3, t) * (.86 + .14 * sin(t * 11.0) * sin(t * 4.3))); _m.set_shader_parameter("open", o); _m.set_shader_parameter("bulb", .15 if bad else .97 + .03 * sin(t * 31.0))
		if o > 0.0 and not shaken: shaken = true; for h in p.hands: h.buzz(.25, .10)
	visible = false; for h in p.hands: h.buzz(.8, .10)
	await get_tree().create_timer(1.1).timeout; queue_free()
