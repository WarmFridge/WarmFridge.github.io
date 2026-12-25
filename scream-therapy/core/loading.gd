class_name Loading
extends MeshInstance3D
## The name of the game on black, while something loads. It hangs a little way in front of you and comes along when you turn your head.

const FAR := 2.4
const LEAST := 1.0                       # seconds. Anything shorter is a flicker

var p: Player
var _m := ShaderMaterial.new()
var _on := false
var _up := 0.0
var _t := 0.0

func setup(player: Player) -> void:
	p = player; top_level = true; visible = false; process_priority = 30; process_mode = Node.PROCESS_MODE_ALWAYS; cast_shadow = SHADOW_CASTING_SETTING_OFF
	var q := QuadMesh.new(); q.size = Vector2(1.36, .68); mesh = q; _m.shader = load("res://core/loading.gdshader"); _m.render_priority = 127; _m.set_shader_parameter("word", load("res://art/title_word_a.png")); material_override = _m

## Comes up, and is really on the screen before this returns: what follows may hold everything up for a while.
func come() -> void:
	if not _on: _on = true; _t = 0.0; visible = true; global_transform = _ahead()
	while _on and _up < 1.0: await get_tree().process_frame
	for _i in 2: await get_tree().process_frame

func away() -> void:
	while _on and _t < LEAST: await get_tree().process_frame
	_on = false
	while not _on and _up > 0.0: await get_tree().process_frame

func _ahead() -> Transform3D: return p.cam.global_transform.orthonormalized() * Transform3D(Basis.IDENTITY, Vector3(0, 0, -FAR))
func _process(dt: float) -> void:
	if not visible: return
	dt = minf(dt, .05); _t += dt; _up = move_toward(_up, 1.0 if _on else 0.0, dt / (.35 if _on else .50)); _m.set_shader_parameter("up", smoothstep(0.0, 1.0, _up) * (.94 + .04 * sin(_t * 7.0) + .02 * sin(_t * 23.0)))
	var to := _ahead(); global_transform = to if global_position.distance_to(to.origin) > FAR else global_transform.orthonormalized().interpolate_with(to, 1.0 - exp(-dt * 3.5))
	if not _on and _up <= 0.0: visible = false
