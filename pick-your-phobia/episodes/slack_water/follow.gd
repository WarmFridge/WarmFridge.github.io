extends MeshInstance3D
## Keeps a sky around your head.
var ear: Player
func _process(_dt: float) -> void: global_position = ear.cam.global_position
