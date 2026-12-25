class_name Glass
extends Node3D
## The magnifier on its arm. What lies under it is drawn a second time, bigger and further away, only inside the ring (core/lens.gdshaderinc).

const POST := Vector3(.455, .84, -.700)  # the joint on top of the post. All measures as in tools/build_skin_props.py
const ARM := Vector2(.36, .34)
const TAIL := Vector3(0, .122, -.004)    # where the arm holds the ring, seen from the middle of the glass

var parts := {}
var lay := Transform3D.IDENTITY          # where the middle of the glass is, z towards you, y towards the arm
var lamp: SpotLight3D
var ring: StandardMaterial3D
var on := 0.0: set = _light
var _copies: Array = []                  # [the thing, its copy, its material]
var _was := Transform3D.IDENTITY

func setup(all: Node3D, mat: Material) -> void:
	for k in ["arm_a", "arm_b", "head"]:
		var m: MeshInstance3D = all.find_child(k, true, false); m.get_parent().remove_child(m); m.owner = null; add_child(m); m.material_override = mat; m.transform = Transform3D.IDENTITY; m.extra_cull_margin = .3; parts[k] = m
	parts["glow"] = _tube_of_light(); add_child(parts.glow)
	ring = StandardMaterial3D.new(); ring.albedo_color = Color(.55, .56, .54); ring.emission_enabled = true; ring.cull_mode = BaseMaterial3D.CULL_DISABLED; ring.emission = Color(.93, .97, 1.0); ring.emission_energy_multiplier = 0.0; parts.glow.material_override = ring; parts.glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pane := ShaderMaterial.new(); pane.shader = load("res://episodes/hole_in_one/pane.gdshader"); pane.render_priority = 5; var c := CylinderMesh.new(); c.top_radius = .0752; c.bottom_radius = .0752; c.height = .0004; c.radial_segments = 48; c.rings = 0
	var d := Build.mesh(parts.head, c, Vector3(0, 0, .0026), pane); d.basis = Basis(Vector3.RIGHT, PI * .5); d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp = SpotLight3D.new(); add_child(lamp); lamp.light_color = Color(.94, .975, 1.0); lamp.spot_angle = 58; lamp.spot_angle_attenuation = .8; lamp.spot_range = .75; lamp.spot_attenuation = .35; lamp.light_specular = .55; lamp.light_energy = 0.0; _light(0.0)

func _light(v: float) -> void: on = v; ring.emission_energy_multiplier = 2.6 * v; lamp.light_energy = .46 * v; lamp.visible = v > .01

static func laid(at: Vector3, tilt: float, turn := 0.0) -> Transform3D: return Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, tilt) * Basis(Vector3.RIGHT, -PI * .5), at)

## Makes the magnified copy of something. Hands bring their own material.
func under(m: MeshInstance3D, own: ShaderMaterial = null) -> MeshInstance3D:
	var g := own
	if g == null:
		g = ShaderMaterial.new(); g.shader = load("res://core/in_glass.gdshader"); var s := m.material_override as StandardMaterial3D
		g.set_shader_parameter("tint", s.albedo_color)
		if s.albedo_texture: g.set_shader_parameter("tex_a", s.albedo_texture)
		if s.normal_texture: g.set_shader_parameter("tex_n", s.normal_texture); g.set_shader_parameter("bump", s.normal_scale)
		if s.roughness_texture: g.set_shader_parameter("tex_r", s.roughness_texture); g.set_shader_parameter("rough", 1.0); g.set_shader_parameter("metal", 1.0)
		else: g.set_shader_parameter("rough", s.roughness)
	var c := MeshInstance3D.new(); c.mesh = m.mesh; c.material_override = g; c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; c.custom_aabb = m.custom_aabb; c.extra_cull_margin = .4; m.add_child(c); _copies.append([m, c, g]); return c

func follow() -> void:
	parts.head.global_transform = lay; parts.glow.global_transform = lay
	lamp.global_transform = lay * Transform3D(Basis.IDENTITY, Vector3(.0, .030, -.026))
	# two bones from the post to the ring, the elbow up
	var a := POST; var c := lay * TAIL; var v := c - a; var l := clampf(v.length(), .05, ARM.x + ARM.y - .002); var d := v.normalized(); var side := d.cross(Vector3.UP).normalized(); var up := side.cross(d).normalized()
	var x := (ARM.x * ARM.x + l * l - ARM.y * ARM.y) / (2.0 * l); var y := sqrt(maxf(ARM.x * ARM.x - x * x, 0.0)); var e := a + d * x + up * y
	parts.arm_a.global_transform = _along(a, e, side); parts.arm_b.global_transform = _along(e, c, side)
	var inv := Projection(lay.affine_inverse())
	for q: Array in _copies:
		if not is_instance_valid(q[0]) or not is_instance_valid(q[1]): continue
		if on >= 0.0: q[2].set_shader_parameter("glass", inv)
static func _along(a: Vector3, b: Vector3, side: Vector3) -> Transform3D: var z := (b - a).normalized(); var y := z.cross(side).normalized(); return Transform3D(Basis(y.cross(z), y, z), a)

## The ring of light under the rim.
static func _tube_of_light() -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var prof := [[.0958, -.0222, .8], [.0940, -.0262, .4], [.0880, -.0285, 0.0], [.0820, -.0262, -.4], [.0800, -.0222, -.8]]
	for i in 49:
		for q: Array in prof: var a := i / 48.0 * TAU; var out := Vector3(cos(a), sin(a), 0); st.set_normal((out * float(q[2]) + Vector3(0, 0, -1)).normalized()); st.add_vertex(out * float(q[0]) + Vector3(0, 0, q[1]))
	for i in 48:
		for k in 4: for c in [[0, k], [0, k + 1], [1, k], [0, k + 1], [1, k + 1], [1, k]]: st.add_index((i + c[0]) * 5 + c[1])
	var m := MeshInstance3D.new(); m.mesh = st.commit(); return m
