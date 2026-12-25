class_name Scratches
extends MultiMeshInstance3D
## Every line your nails leave on the steel, oldest forgotten first.

const MOST := 2600
var _n := 0

func _ready() -> void:
	var q := QuadMesh.new(); q.size = Vector2.ONE
	multimesh = MultiMesh.new(); multimesh.transform_format = MultiMesh.TRANSFORM_3D; multimesh.use_custom_data = true; multimesh.mesh = q; multimesh.instance_count = MOST; multimesh.visible_instance_count = 0
	var m := ShaderMaterial.new(); m.shader = load("res://episodes/cold_storage/scratches.gdshader"); m.render_priority = 1; material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-1, .5, -4.5), Vector3(2, 1.5, 3.5))

func add(a: Vector3, b: Vector3, normal: Vector3, blood: float) -> void:
	var x := b - a; var l := x.length()
	if l < .0005: return
	x /= l; var y := normal.cross(x).normalized()
	var w := lerpf(.0024, .0075, blood) * randf_range(.8, 1.2)
	var i := _n % MOST; _n += 1
	multimesh.set_instance_transform(i, Transform3D(Basis(x * (l * 1.12), y * w, normal), (a + b) * .5 + normal * (.0006 + .0004 * randf())))
	multimesh.set_instance_custom_data(i, Color(blood, randf(), 0, 0))
	multimesh.visible_instance_count = mini(_n, MOST)
