extends Node3D
## The little brass lamp over the title.

var _hot: StandardMaterial3D

func _ready() -> void:
	var root: Node3D = load("res://art/menu_picture_light.glb").instantiate(); add_child(root); _hot = Mat.glow(Color(1, .86, .62), 1.6)
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.material_override = _hot if m.name == "bulb" else Mat.baked("menu_picture_light", 1.0)

func burn(v: float) -> void: var c := Color(1, .86, .62) * (.05 + 1.55 * v); c.a = 1.0; _hot.albedo_color = c
