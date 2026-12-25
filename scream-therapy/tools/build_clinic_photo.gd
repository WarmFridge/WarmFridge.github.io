extends SceneTree
# the photograph of Dr. Amory that hangs on the clinic's wall
func _init() -> void:
	root.size = Vector2i(900, 1150); var w := Node3D.new(); root.add_child(w); var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(.20, .20, .20); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(.20, .20, .21); e.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC; w.add_child(e)
	for q in [[Vector3(-.9, 2.35, 1.3), 1.5], [Vector3(1.1, 1.8, .6), .5], [Vector3(.5, 2.2, -.9), 1.2]]: var l := SpotLight3D.new(); w.add_child(l); l.light_energy = q[1] * 1.15; l.spot_range = 5; l.spot_angle = 40; l.look_at_from_position(q[0], Vector3(0, 1.62, 0)); l.shadow_enabled = true
	var P: GDScript = load("res://core/person.gd"); var a: Node3D = P.new(); w.add_child(a); a.setup("amory_head", Color(.6, .5, .44), Color(.3, .36, .4)); a.dye(Color(1.0, .99, .96))
	a._skin.set_shader_parameter("skin", ImageTexture.create_from_image(Image.load_from_file("/tmp/claude-0/s/459055747523/scratchpad/amory_clean_a.png")))
	var gm: StandardMaterial3D = load("res://core/mat.gd").baked("gown", .4).duplicate(); gm.albedo_color = Color(1.0, .99, .96); a.gown.material_override = gm
	for c in a._head.get_children(): if c is MeshInstance3D: c.visible = false
	var sk := Node3D.new(); a._head.add_child(sk); sk.scale = Vector3(1.36, 1.03, 1.16)
	var em := ShaderMaterial.new(); em.shader = load("res://core/eye.gdshader"); em.set_shader_parameter("iris", Color(.30, .38, .42)); em.set_shader_parameter("sore", .1); var ball := SphereMesh.new(); ball.radius = .0158; ball.height = .0316; ball.radial_segments = 32; ball.rings = 20
	for sx: float in [1.0, -1.0]:
		var c := Vector3(.0345 * sx, .0095, .0718); var o := MeshInstance3D.new(); o.mesh = ball; o.material_override = em; sk.add_child(o); o.position = c; a._eyes.append(o)
		for sd: float in [1.0, -1.0]:
			var m := ShaderMaterial.new(); m.shader = load("res://core/eyelid.gdshader"); m.set_shader_parameter("side", sd); m.set_shader_parameter("skin", Color(.62, .47, .38)); m.set_shader_parameter("radius", .0158 * 1.10); m.set_shader_parameter("worn", 1.0)
			var g := PlaneMesh.new(); g.size = Vector2.ONE; g.subdivide_width = 16; g.subdivide_depth = 8; var l := MeshInstance3D.new(); l.mesh = g; l.material_override = m; sk.add_child(l); l.position = c; l.custom_aabb = AABB(Vector3.ONE * -.03, Vector3.ONE * .06); a._lids.append(m)
	var metal := StandardMaterial3D.new(); metal.albedo_color = Color(.05, .05, .05); metal.roughness = .3
	for sx: float in [1.0, -1.0]: var t := TorusMesh.new(); t.inner_radius = .0265; t.outer_radius = .0300; t.rings = 40; var o := MeshInstance3D.new(); o.mesh = t; o.material_override = metal; a._head.add_child(o); o.position = Vector3(.047 * sx, .008, .121); o.basis = Basis(Vector3.UP, .16 * sx) * Basis(Vector3.RIGHT, PI / 2 - .06)
	var br := MeshInstance3D.new(); var bm := CapsuleMesh.new(); bm.radius = .0018; bm.height = .038; br.mesh = bm; br.material_override = metal; a._head.add_child(br); br.position = Vector3(0, .012, .125); br.rotation.z = PI / 2
	a.look = Vector3(-.1, 1.70, 3.0); a._t = 3.0; a._blink = 99.0; var c := Camera3D.new(); w.add_child(c); c.fov = 17; c.current = true; c.look_at_from_position(Vector3(-.10, 1.66, 1.75), Vector3(0, 1.60, 0))
	for i in 40: await process_frame
	root.get_texture().get_image().save_png("/tmp/claude-0/s/459055747523/scratchpad/photo_raw.png"); quit()
