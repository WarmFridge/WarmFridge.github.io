extends Node3D
## The oil lamp over your head. The plate in the beam stays where it is, everything below it swings.

var _flame: Node3D
var _hot: StandardMaterial3D

func _ready() -> void:
	var root: Node3D = load("res://art/menu_lamp.glb").instantiate(); add_child(root); var tin := Mat.baked("menu_lamp", 1.0)
	var glass := StandardMaterial3D.new(); glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; glass.albedo_texture = load("res://art/menu_glass_a.png"); glass.roughness = .08; glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	_hot = Mat.glow(Color(1, .74, .38), 1.5)
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.material_override = {"chimney": glass, "flame": _hot}.get(String(m.name), tin)
		if m.name == "flame": _flame = m
		if m.name == "rose": m.reparent.call_deferred(get_parent().get_parent())

## 1 is a good flame, 0 is out.
func burn(v: float) -> void:
	if _flame == null: return
	var c := Color(1, .74, .38) * (1.5 * clampf(v, 0.0, 1.2)); c.a = 1.0; _hot.albedo_color = c; _flame.scale = Vector3(1.0, clampf(.35 + .65 * v, .3, 1.2), 1.0); _flame.position.y = -1.03 * (1.0 - _flame.scale.y); _flame.visible = v > .03
