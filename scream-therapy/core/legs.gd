class_name Legs
extends Node3D
## What shows under a hem: two shoes that stay where they were put down, and step when whoever stands in them goes somewhere.

signal trod(at: Vector3)                         # a shoe comes down
const ANKLE := Vector3(0, .088, -.006)
var who: Person
var _shoe: Array[Node3D] = []
var _shin: Array[Node3D] = []
var _at: Array[Transform3D] = [Transform3D(), Transform3D()]
var _from: Array[Transform3D] = [Transform3D(), Transform3D()]
var _t: Array[float] = [1.0, 1.0]                             # how far each step has got; 1: it stands
var _long: Array[float] = [.36, .36]
var _was := Vector3.ZERO
var _v := Vector3.ZERO
var _new := true

func setup(p: Person, id: String) -> void:
	who = p; top_level = true; var all: Node3D = load("res://art/%s.glb" % id).instantiate(); var m := Mat.baked(id)
	for i in 2:
		for k in ["shoe", "leg"]:                # the models are a right foot
			var q: MeshInstance3D = all.find_child(k, true, false).duplicate(); var n := Node3D.new(); add_child(n); n.add_child(q); q.owner = null; q.transform = Transform3D(Basis.from_scale(Vector3(-1.0 if i == 0 else 1.0, 1, 1)), Vector3.ZERO); q.material_override = m; q.extra_cull_margin = .1
			(_shoe if k == "shoe" else _shin).append(n)
	all.free()

func low() -> bool: return who.global_position.y < -.1                          # on the stool
func _home(i: int) -> Transform3D:
	var s := 1.0 if i == 0 else -1.0; var g := who.global_transform; var o := g * (Vector3(.135 * s, 0, -.03) if low() else Vector3(.088 * s, 0, .012 * s)); return Transform3D(Basis(Vector3.UP, g.basis.get_euler().y + (.38 if low() else .13) * s), Vector3(o.x, 0, o.z))

func _process(dt: float) -> void:
	visible = who != null and who.is_visible_in_tree()
	if not visible: _new = true; return
	var o := who.global_position
	if _new or o.distance_to(_was) > .45:
		_new = false; _v = Vector3.ZERO; _t = [1.0, 1.0]; for i in 2: _at[i] = _home(i)
	else: _v = _v.lerp((o - _was) * Vector3(1, 0, 1) / maxf(dt, .001), 1.0 - exp(-dt * 9.0))
	_was = o; var fast := _v.length()
	for i in 2:
		var home := _home(i); var pose := _at[i]; var tip := 0.0
		if _t[i] >= 1.0:
			var off := home.origin.distance_to(_at[i].origin); var turned := absf(angle_difference(home.basis.get_euler().y, _at[i].basis.get_euler().y)); var other := home.origin.distance_to(_at[i].origin) >= _home(1 - i).origin.distance_to(_at[1 - i].origin)
			if (off > (.14 if fast > .25 else .045) or turned > .30) and _t[1 - i] >= 1.0 and other: _t[i] = 0.0; _from[i] = _at[i]; _long[i] = clampf(.46 - .14 * fast, .27, .42)
		if _t[i] < 1.0:
			_t[i] = minf(_t[i] + dt / _long[i], 1.0); var t: float = _t[i]; var to: Vector3 = home.origin + _v * (float(_long[i]) * (1.0 - t) + minf(.17, .12 / maxf(fast, .3))); var k := smoothstep(0.0, 1.0, t); var far := _from[i].origin.distance_to(to)
			var yaw := lerp_angle(_from[i].basis.get_euler().y, home.basis.get_euler().y, k); pose = Transform3D(Basis(Vector3.UP, yaw), _from[i].origin.lerp(to, k) + Vector3.UP * sin(PI * t) * clampf(far * .16, .012, .070)); tip = clampf(far * 1.6, .1, 1.0) * (.62 * sin(PI * minf(t * 1.7, 1.0)) * (1.0 - t) - .30 * sin(PI * clampf(t * 1.8 - .8, 0.0, 1.0)))
			_at[i] = Transform3D(Basis(Vector3.UP, yaw), Vector3(pose.origin.x, 0, pose.origin.z))
			if t >= 1.0: trod.emit(_at[i].origin)
		# up on the toes when it leaves, down on the heel when it lands
		var hinge := Vector3(0, 0, .120 if tip > 0.0 else -.060); var shoe := pose * Transform3D(Basis.IDENTITY, hinge) * Transform3D(Basis(Vector3.RIGHT, tip), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -hinge); _shoe[i].global_transform = shoe
		var a := shoe * ANKLE; var knee := who.global_transform * Vector3(.092 * (1.0 if i == 0 else -1.0), .56, .035); var y := (knee - a).normalized(); var x := y.cross(pose.basis.z).normalized(); _shin[i].global_transform = Transform3D(Basis(x, y, x.cross(y)), a)
