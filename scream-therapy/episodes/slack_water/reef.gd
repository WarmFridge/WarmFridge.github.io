extends Node3D
## What there is to look at in Slack Water that the story does not need: the coast with the lookout on it, and everything that grows below.
## The shapes are made by tools/build_water_props.py and tools/build_reef.py.

const LIFE := {"top": [9.0, -82.0], "mid": [-12.0, -138.0], "deep": [-52.0, -175.0], "net": [-80.0, -150.0], "shoal": [9.0, -62.0], "jelly": [-14.0, -125.0]}      # seen from this depth to that one
const TURN := 28.0                       # degrees: the coast lies behind you and to the right. Must match TURN in build_water_props.py

var e: Episode
var _shore: ShaderMaterial
var _life := {}                          # top, mid, deep: from which depth to which you can see them

func dress(on: Episode) -> Node3D:
	e = on; _coast(e.get("top")); _upside_down(e.get("capsized")); _torch(e.get("torch")); _ship(e.get("wreck"), e.get("screw")); _hook(e.get("anchor")); _grow(e.get("low")); return self

## The script turns and drops the node; this only changes what hangs from it.
func _hook(anchor: Node3D) -> void:
	for c in anchor.get_children(): c.queue_free()
	Build.model(anchor, "sea_anchor", e.call("_deep_mat", "sea_anchor"))

func _process(_dt: float) -> void:
	_shore.set_shader_parameter("gloom", e.get("_gloom"))
	var y: float = e.p.eye().y
	for id: String in LIFE: var r: Array = LIFE[id]; (_life[id] as Node3D).visible = y < r[0] and y > r[1] and not e.get("_in_gut")

## 55 degrees to either side, from 1 degree under the horizon to 6.5 over it, 1150 m away.
func _coast(to: Node3D) -> void:
	_shore = ShaderMaterial.new(); _shore.shader = load("res://episodes/slack_water/shore.gdshader"); _shore.set_shader_parameter("pic", load("res://art/shore.png")); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 40
	for i in n + 1:
		for k in 2: var a := deg_to_rad(lerpf(-55, 55, i / float(n)) + TURN); st.set_uv(Vector2(i * 2.0 / n, k)); st.add_vertex(Vector3(sin(a) * 1150.0, 2.0 + 1150.0 * tan(deg_to_rad(6.5 if k == 0 else -1.0)), cos(a) * 1150.0))
	for i in n:
		for q: int in [0, 1, 2, 2, 1, 3]: st.add_index(i * 2 + q)
	var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = _shore; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; to.add_child(o)

## The boat above you when you are under it: the same one you sat in.
func _upside_down(n: Node3D) -> void:
	for c in n.get_children(): c.queue_free()
	for id: String in ["boat", "boat_out", "boat_gear"]:
		var o := Build.model(n, id, e.call("_deep_mat", id))
		for q in ["loose", "torch", "reel"]: if o.has_node(q): o.get_node(q).queue_free()      # that is all on its way down
	for m: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## And the torch that finds you is the one that lay on the boards.
func _torch(n: Node3D) -> void:
	var beam: Material = e.get("beam"); var lens: Material = e.get("lens")
	for c in n.get_children(): if c is MeshInstance3D and (c as MeshInstance3D).material_override not in [beam, lens]: c.queue_free()
	var gear: Node3D = load("res://art/boat_gear.glb").instantiate(); var o := gear.get_node("torch") as MeshInstance3D; o.owner = null; gear.remove_child(o); gear.free(); o.transform = Transform3D.IDENTITY; o.material_override = Mat.baked("boat_gear"); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(o)

func _deep(id: String, tint: Vector3) -> ShaderMaterial:
	var m: ShaderMaterial = e.call("_deep_mat", id); m.set_shader_parameter("tint", tint); return m

## The wreck has two pictures: one for the stern, which you stop beside, and one for the rest of her. Down there only blue is left of the daylight, so they are painted as pale as they would look to eyes that got used to it.
func _ship(n: Node3D, screw: Node3D) -> void:
	for m: MeshInstance3D in n.get_child(0).find_children("*", "MeshInstance3D", true, false): m.material_override = _deep("wreck", Vector3(1.9, 3.3, 4.6))
	for m: MeshInstance3D in screw.find_children("*", "MeshInstance3D", true, false): m.material_override = _deep("screw", Vector3(1.9, 3.3, 4.6))
	Build.model(n, "wreck_fore", _deep("wreck_fore", Vector3(1.9, 3.3, 4.6)))
	for m: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Everything that is alive and does not go anywhere. Each lot is one mesh, and is only there while you are near enough to see it.
func _grow(n: Node3D) -> void:
	for id: String in ["top", "mid", "deep", "net"]:
		var m: ShaderMaterial = e.call("_shader", "snag" if id == "net" else "life"); m.set_shader_parameter("tint", Vector3(2.1, 1.12, 1.35) if id == "top" else Vector3(1.4, 1.8, 2.1) if id == "mid" else Vector3(1.4, 2.6, 3.6))
		if id != "net": m.set_shader_parameter("tex_a", load("res://art/reef_a.png"))
		var o := Build.model(n, "reef_" + id, m); _life[id] = o
		for g: GeometryInstance3D in o.find_children("*", "GeometryInstance3D", true, false): g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.extra_cull_margin = 1.0
	for m: MeshInstance3D in n.get_node("trench").find_children("*", "MeshInstance3D", true, false): _wall(m.material_override)
	for m: MeshInstance3D in n.get_node("trench_far").find_children("*", "MeshInstance3D", true, false): _wall(m.material_override)
	var r := RandomNumberGenerator.new(); r.seed = 8; var swim: ShaderMaterial = e.call("_shader", "swim"); swim.set_shader_parameter("middle", Vector3(-6.0, -15.5, 10.5)); var shoal := _many(n, "pollack", swim, 64, r); _life["shoal"] = shoal
	var js := _many(n, "jelly", e.call("_shader", "jelly"), 15, r); _life["jelly"] = js
	for i in 15: var a := r.randf_range(-2.4, 2.4) - PI * .5; var far := r.randf_range(2.6, 6.5); js.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3(r.randf_range(-1, 1), 0, r.randf_range(-1, 1)).normalized(), r.randf_range(.1, .6)).scaled(Vector3.ONE * r.randf_range(.8, 2.1)), Vector3(cos(a) * far, -30.0 - i * 5.0 + r.randf_range(-2, 2), sin(a) * far)))

func _wall(m: ShaderMaterial) -> void:
	m.set_shader_parameter("tex_a", load("res://art/seawall_a.png")); m.set_shader_parameter("tex_n", load("res://art/seawall_n.png")); m.set_shader_parameter("tint", Vector3(2, 2, 2))

func _many(to: Node3D, id: String, m: ShaderMaterial, count: int, r: RandomNumberGenerator) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = (load("res://art/%s.glb" % id).instantiate().get_child(0) as MeshInstance3D).mesh; mm.instance_count = count
	for i in count: mm.set_instance_transform(i, Transform3D.IDENTITY); mm.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf(), r.randf()))
	var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.material_override = m; o.custom_aabb = AABB(Vector3(-20, -130, -20), Vector3(40, 130, 45)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; to.add_child(o); return o
