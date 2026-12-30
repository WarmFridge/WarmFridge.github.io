class_name Gran
extends Him
## Your grandmother. She walks and turns the way the man in "Snuffed Out" does, on her own skirt; sitting down she has another one (tools/build_gran.py).

const SIT_HIPS := .52                            # her hips over the floor when she sits
var lens: ShaderMaterial
var _skirt: MeshInstance3D
var _lap: Node3D
var _all: Array[ShaderMaterial] = []

func setup_gran(who: Player) -> void:
	neck = Vector3(0, 1.545, .006); setup(who, _of, "gran", "res://episodes/no_strings_attached/says.json", Color(.76, .56, .48), "pale")
	# her skirt hangs on the same bones
	var n := Build.model(self, "gran_skirt", _of("gran_skirt")); _skirt = n.find_children("*", "MeshInstance3D", true, false)[0]; _skirt.get_parent().remove_child(_skirt); _s.add_child(_skirt); _skirt.skeleton = NodePath(".."); _skirt.custom_aabb = AABB(Vector3(-1, -.7, -1), Vector3(2, 2.4, 2)); n.queue_free()
	_lap = Build.model(self, "gran_lap", _of("gran_lap"))
	var face := head.get_child(1) as Node3D          # small eyes, brown ones, and never quite as wide open as other people's
	eye_size = .84
	for q in face.get_children(): (q as Node3D).scale = Vector3.ONE * .84
	for q in _eyes: ((q as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("iris", Color(.30, .185, .10)); ((q as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("sore", .10)
	for q in _lids: q.set_shader_parameter("worn", .30)
	lens = ShaderMaterial.new(); lens.shader = load("res://episodes/no_strings_attached/lens.gdshader"); var disc := CylinderMesh.new(); disc.top_radius = .0222; disc.bottom_radius = .0222; disc.height = .0002; disc.radial_segments = 28; disc.rings = 0; disc.cap_bottom = false
	for sx: float in [1.0, -1.0]: var q := Build.mesh(face, disc, Vector3(.0335 * sx, -.0065, .0985), lens); q.basis = Basis(Vector3.UP, .20 * sx) * Basis(Vector3.RIGHT, -.10) * Basis.from_scale(Vector3(.893, 1.087, 1)) * Basis(Vector3.RIGHT, PI / 2); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sit(false)
func _of(id: String) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://episodes/no_strings_attached/gran.gdshader"); _all.append(m); for k in ["a", "n", "r"]: m.set_shader_parameter("tex_" + k, load("res://art/%s_%s.png" % [id, k]))
	return m
func be(what: String, at: Vector3, yaw: float) -> void: super(what, at, yaw); wide = .0; close = .26; quick = 2.6
## On her stool, or on her feet. Say it after be().
func sit(yes: bool) -> void:
	_skirt.visible = not yes; _lap.visible = yes; crouch = .80 - SIT_HIPS if yes else 0.0; _now = true
func light(tone: float, lamp: Vector3, strong := 1.0) -> void:
	for m in _all: m.set_shader_parameter("tone", tone)
	lens.set_shader_parameter("lamp", lamp); lens.set_shader_parameter("strong", strong)
func _process(dt: float) -> void:
	super(dt)
	if _lap.visible: var h := _s.get_bone_pose(_b.hips); _lap.transform = Transform3D(Basis.IDENTITY, Vector3(h.origin.x, SIT_HIPS, h.origin.z + .010))
