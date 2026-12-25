class_name Roach
extends Node3D
## One American cockroach, 4 cm long. Walks along a list of points on the steel, stops to feel around,
## and bolts if a hand comes near.

signal arrived

var path: Array = []                     # [position, surface normal, pause in seconds]
var hurry := 1.0
var hands: Array[Hand] = []
var parent_offset := Vector3.ZERO

var _i := 0
var _wait := 0.0
var _walk := 0.0
var _mats: Array[ShaderMaterial] = []
var _dir := Vector3.FORWARD
var _n := Vector3.UP
var _legs
var _moving := false

func _ready() -> void:
	var sh: Shader = load("res://episodes/cold_storage/roach.gdshader")
	var m := ShaderMaterial.new(); m.shader = sh
	for k in ["a", "n", "r"]: m.set_shader_parameter("tex_" + k, load("res://art/roach_%s.png" % k))
	var body := Build.model(self, "roach", m); body.scale = Vector3.ONE * 0.0112
	var am := ShaderMaterial.new(); am.shader = sh; am.set_shader_parameter("antenna", true)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [Vector3(.14, .56, 1.8), Vector3(.45, .80, 2.3), Vector3(.80, .98, 2.9), Vector3(1.15, 1.0, 3.6), Vector3(1.45, .85, 4.3), Vector3(1.65, .60, 4.9)]
	for s in [1.0, -1.0]:
		for i in pts.size() - 1:
			var a: Vector3 = pts[i] * Vector3(s, 1, 1); var b: Vector3 = pts[i + 1] * Vector3(s, 1, 1)
			var ra := lerpf(.045, .012, i / 5.0); var rb := lerpf(.045, .012, (i + 1) / 5.0)
			for ax in [Vector3.RIGHT, Vector3.UP]:
				for q in [[a - ax * ra, i], [a + ax * ra, i], [b + ax * rb, i + 1], [a - ax * ra, i], [b + ax * rb, i + 1], [b - ax * rb, i + 1]]:
					st.set_normal(Vector3.UP); st.set_uv(Vector2(0, q[1] / 5.0)); st.add_vertex(q[0])
	var ant := MeshInstance3D.new(); ant.mesh = st.commit(); ant.material_override = am; ant.scale = Vector3.ONE * 0.0112
	add_child(ant)
	am.set_shader_parameter("feel", 1.0)
	_mats = [m, am]
	if not path.is_empty(): _set_at(path[0][0], path[0][1])

func go() -> void:
	_i = 1; _wait = 0.0; set_process(true)
	_legs = Snd.play("roach_loop", self, -4.0, "Steel", 0.30)

func quiet() -> void: Snd.stop(_legs)

func _set_at(p: Vector3, n: Vector3) -> void: position = p; _n = n

func _process(dt: float) -> void:
	if _i == 0 or path.is_empty(): return
	for h in hands:
		if h.seen and h.palm().distance_to(global_position) < 0.13: hurry = 3.2; _wait = 0.0
	hurry = lerpf(hurry, 1.0, 1.0 - exp(-dt * 0.8))
	_moving = false
	if _wait > 0.0: _wait -= dt
	elif _i < path.size():
		var goal: Vector3 = path[_i][0]; var to := goal - position; var step := 0.085 * hurry * dt * (0.75 + 0.5 * absf(sin(_walk * .11)))
		_moving = true
		if to.length() <= step:
			position = goal; _wait = path[_i][2]; _i += 1
			if _i >= path.size(): arrived.emit()
		else:
			_dir = to.normalized(); position += _dir * step; _walk += step / 0.0112
			_n = _n.slerp(path[_i][1], 1.0 - exp(-dt * 7.0)).normalized()
	if _legs != null and is_instance_valid(_legs.player): _legs.gain = lerpf(_legs.gain, 0.0 if _moving else -42.0, 1.0 - exp(-dt * 14.0))
	var f := (_dir - _n * _dir.dot(_n))
	if f.length() > 0.05:
		f = f.normalized().rotated(_n, sin(_walk * .05) * .16)
		basis = basis.slerp(Basis(_n.cross(f), _n, f).orthonormalized(), 1.0 - exp(-dt * 11.0)).orthonormalized()
	_mats[0].set_shader_parameter("walk", _walk)
