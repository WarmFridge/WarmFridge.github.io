class_name Episode
extends Node3D
## Base for one self-contained episode. Write run() as a script that awaits its beats.

signal finished

var p: Player
var loading: Loading                     # on the screen until this is ready
var from := ""                           # start at a later section, used when testing

func run() -> void: pass

## Call this once everything is built and the screen is still black.
func prepare() -> void:
	if Snd.trace: print("BUILT at %d ms" % Time.get_ticks_msec())
	await Snd.ready_in(10.0)
	if Snd.trace: print("HEARD at %d ms" % Time.get_ticks_msec())
	await Warm.scene(self, p); Needs.drop()
	if loading: await loading.away()

## Something that is only made later on: its material is got ready with everything else, on a thing nobody ever sees.
func spare(m: Material, mesh: Mesh = null) -> void: var o := MeshInstance3D.new(); o.mesh = mesh if mesh else QuadMesh.new(); o.material_override = m; o.visible = false; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.name = "spare"; add_child(o)

func wait(sec: float) -> void: await get_tree().create_timer(sec).timeout

func tween(sec: float, f: Callable, a = 0.0, b = 1.0, ease_type := Tween.TRANS_SINE, side := Tween.EASE_IN_OUT) -> Tween:
	var t := create_tween(); t.tween_method(f, a, b, sec).set_trans(ease_type).set_ease(side)
	return t

func glow(to: Node3D, at: Vector3, size: float, c: Color, power: float) -> MeshInstance3D:
	var m := ShaderMaterial.new(); m.shader = load("res://core/glow.gdshader")
	m.set_shader_parameter("tint", c); m.set_shader_parameter("power", power)
	var q := QuadMesh.new(); q.size = Vector2(size, size)
	var g := Build.mesh(to, q, at, m); g.extra_cull_margin = size
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return g
