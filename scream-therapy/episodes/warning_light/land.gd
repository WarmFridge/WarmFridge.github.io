extends Node3D
## Everything on the ground under the mast: the ground itself, which hides whatever is below it, the riggers' car, the little house, the winch, the fence,
## the blocks the stays are tied to, and the fields, farm and village round about. The origin is the foot of the mast.

const Places := preload("res://episodes/warning_light/places.gd")
const CAR := Transform3D(Basis(Vector3.UP, .42), Vector3(-6.0, 0, 10.6))

var ground: ShaderMaterial
var _lit: ShaderMaterial                  # windows in the distance, lit as it gets dark
var _room: ShaderMaterial                 # the lamp in the little house
var _sky: ShaderMaterial

func setup(shader: Callable, sky: ShaderMaterial) -> void:
	_sky = sky; ground = shader.call("ground")
	for k in ["land_a", "site_a", "site_b", "pad_a", "pad_b", "ground_h", "cloud"]: ground.set_shader_parameter(k, load("res://art/%s.png" % k))
	Build.model(self, "mast_ground", ground); Build.model(self, "mast_grass", shader.call("grass"))
	var panes: ShaderMaterial = shader.call("panes"); var net: ShaderMaterial = shader.call("net")
	for id in ["mast_hut", "mast_site", "mast_car", "mast_anchor"]:
		var o := Build.model(self, id, shader.call("props", id)); if id == "mast_car": o.transform = CAR
		for m: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false):
			match str(m.name):
				"glass": m.material_override = panes
				"net": m.material_override = net
				"inside": _room = shader.call("props", id); m.material_override = _room
				"bulb": var b: ShaderMaterial = shader.call("props", id); b.set_shader_parameter("burn", Vector3(7.5, 5.2, 2.6)); m.material_override = b
	_room.set_shader_parameter("burn", Vector3(1.35, .92, .46))
	# the country: a few shapes, each put out many times
	var far: ShaderMaterial = shader.call("props", "mast_far"); _lit = shader.call("props", "mast_far"); var set_: Node3D = load("res://art/mast_far.glb").instantiate(); var r := RandomNumberGenerator.new(); r.seed = 5
	for id: String in Places.ALL:
		var p: PackedFloat32Array = Places.ALL[id]; _many(set_, id, p, far, r)
		if set_.find_child(id + "_lit") != null: _many(set_, id + "_lit", p, _lit, r)
	set_.free()

## p: x, z, turn and size of each.
func _many(from: Node3D, id: String, p: PackedFloat32Array, mat: Material, r: RandomNumberGenerator) -> void:
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.mesh = (from.find_child(id) as MeshInstance3D).mesh; m.instance_count = p.size() / 4
	for i in m.instance_count:
		m.set_instance_transform(i, Transform3D(Basis(Vector3.UP, p[i * 4 + 2]).scaled(Vector3.ONE * p[i * 4 + 3]), Vector3(p[i * 4], 0, p[i * 4 + 1]))); var k := r.randf_range(.80, 1.16); m.set_instance_color(i, Color(k * r.randf_range(.94, 1.10), k, k * r.randf_range(.86, 1.02)) if not id.ends_with("_lit") else Color.WHITE)
	var o := MultiMeshInstance3D.new(); o.multimesh = m; o.material_override = mat; add_child(o)

func _process(_dt: float) -> void:
	for k in ["shade", "now"]: ground.set_shader_parameter(k, _sky.get_shader_parameter(k))
	var d: float = _sky.get_shader_parameter("dusk") if _sky.get_shader_parameter("dusk") != null else 0.0; _lit.set_shader_parameter("burn", Vector3(1.6, 1.0, .45) * smoothstep(.12, .7, d))
