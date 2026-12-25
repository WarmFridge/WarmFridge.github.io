extends Node3D
## The two headlamps of a car. Silvered bowls behind ribbed glass (that part is in the model), which light up;
## a small glow on each glass, and a little light in the dust of the lane in front of them.

var car: Node3D
var _glass: ShaderMaterial
var _halo: Array[MeshInstance3D] = []
var _dust: ShaderMaterial

func setup(of: Node3D, x: float, y: float, z: float) -> void:
	car = of; car.add_child(self); _glass = ShaderMaterial.new(); _glass.shader = load("res://episodes/birds_of_a_feather/lens.gdshader")
	for m: MeshInstance3D in car.find_children("*lens*", "MeshInstance3D", true, false): m.material_override = _glass; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dust = ShaderMaterial.new(); _dust.shader = load("res://episodes/birds_of_a_feather/dust_beam.gdshader"); _dust.set_shader_parameter("cloud", load("res://art/cloud.png")); var cone := _cone()
	for s: float in [-1.0, 1.0]:
		var m := ShaderMaterial.new(); m.shader = load("res://episodes/birds_of_a_feather/halo.gdshader"); var q := QuadMesh.new(); q.size = Vector2(1.5, 1.5)
		var h := Build.mesh(self, q, Vector3(x * s, y, z), m); h.extra_cull_margin = 1.0; h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _halo.append(h)
		var b := Build.mesh(self, cone, Vector3(x * s, y, z), _dust); b.rotation = Vector3(-.035, 0, 0); b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light(0.0, Vector3.ZERO)

## power 0 to 1; eye: where you are
func light(power: float, eye: Vector3) -> void:
	var on := power > .01 and car.is_visible_in_tree(); _glass.set_shader_parameter("power", power if on else 0.0); _dust.set_shader_parameter("power", power)
	for c in get_children(): (c as Node3D).visible = on
	if not on: return
	for h in _halo:                                                              # a lamp is only blinding when it points at you
		var f := (-global_basis.z).normalized().dot((eye - h.global_position).normalized()); (h.material_override as ShaderMaterial).set_shader_parameter("power", power * (.30 * smoothstep(-.1, .5, f) + .55 * smoothstep(.70, 1.0, f) + .9 * pow(maxf(f, 0.0), 40.0)))

func _cone() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 20
	for k in 6:
		var a := float(k) / 6.0; var b := float(k + 1) / 6.0
		for i in n:
			for q: Vector2 in [Vector2(i, a), Vector2(i + 1, b), Vector2(i, b), Vector2(i, a), Vector2(i + 1, a), Vector2(i + 1, b)]:
				var t := q.x / n * TAU; var r := .085 + 1.15 * q.y; st.set_uv(Vector2(q.x / n, q.y)); st.set_normal(Vector3(cos(t), sin(t), .16).normalized()); st.add_vertex(Vector3(cos(t) * r, sin(t) * r * .8, -9.0 * q.y))
	return st.commit()
