extends Node3D
## Keeps a small bird's wings going.
var m: ShaderMaterial
var _t := 0.0
func _process(dt: float) -> void: _t += dt; m.set_shader_parameter("now", _t)
