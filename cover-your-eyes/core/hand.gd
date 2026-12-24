class_name Hand
extends Node3D
## One of your hands. Follows hand tracking (or a controller), but stops dead against anything solid
## and grips the surface instead of sliding along it.

const BONES := 25
const REST: Array[Vector3] = [Vector3(0, 0, 0),
	Vector3(-.024, -.014, -.028), Vector3(-.043, -.021, -.058), Vector3(-.056, -.026, -.089), Vector3(-.064, -.029, -.114),
	Vector3(-.017, 0, -.034), Vector3(-.026, .001, -.095), Vector3(-.029, 0, -.135), Vector3(-.030, -.003, -.160), Vector3(-.030, -.007, -.182),
	Vector3(-.003, .001, -.034), Vector3(-.004, .003, -.097), Vector3(-.004, .002, -.142), Vector3(-.004, -.002, -.171), Vector3(-.004, -.006, -.194),
	Vector3(.010, 0, -.033), Vector3(.016, .001, -.091), Vector3(.019, 0, -.132), Vector3(.020, -.004, -.159), Vector3(.021, -.008, -.181),
	Vector3(.021, -.002, -.031), Vector3(.034, -.002, -.082), Vector3(.039, -.004, -.114), Vector3(.041, -.007, -.134), Vector3(.043, -.010, -.153)]
const TIPS: Array[int] = [4, 9, 14, 19, 24]
const SKIN := 0.0085                    # half a finger's thickness

signal hit(where: Vector3, speed: float)
signal slid(where: Vector3, amount: float)

var left := false
var seen := false
var real: PackedVector3Array             # tracked joints in world space
var shown: PackedVector3Array            # joints after collisions
var speed := 0.0
var solids: Array[Callable] = []         # each takes a point and returns how far to push it, Vector3.ZERO if free
var tracker: XRHandTracker
var controller: XRController3D
var near_eyes := false

var _skel: Skeleton3D
var _mesh: MeshInstance3D
var _shift := Vector3.ZERO
var _anchor := Vector3.ZERO
var _touching := Vector3.ZERO
var _last := Vector3.ZERO
var _slide := 0.0

func setup(is_left: bool, material: Material) -> void:
	left = is_left
	real.resize(BONES); shown.resize(BONES)
	var root: Node = load("res://art/hand.glb").instantiate()
	add_child(root)
	_skel = root.find_children("*", "Skeleton3D", true, false)[0]
	_mesh = root.find_children("*", "MeshInstance3D", true, false)[0]
	_mesh.material_override = material; _mesh.layers = 3      # layer 2: things that are allowed to shadow a small lamp
	_mesh.custom_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40))
	top_level = true
	# The left hand is the right hand in a mirror.
	global_transform = Transform3D(Basis.from_scale(Vector3(-1 if left else 1, 1, 1)), Vector3.ZERO)
	visible = false

func update(origin: Transform3D, dt: float) -> void:
	seen = _read(origin)
	visible = seen
	if not seen:
		_touching = Vector3.ZERO; _shift = Vector3.ZERO
		return
	var c := (real[0] + real[11]) * 0.5
	speed = lerpf(speed, (c - _last).length() / maxf(dt, 0.001), 0.4) if _last != Vector3.ZERO else 0.0
	_last = c
	_collide(c, dt)
	_pose()

func _read(origin: Transform3D) -> bool:
	if has_meta("pose"):                   # set by the developer tool
		canned(get_meta("pose"), .25, .15)
		return true
	if tracker != null and tracker.has_tracking_data:
		for i in BONES:                    # XRHandTracker has the palm first, then the same order as ours
			real[i] = origin * tracker.get_hand_joint_transform(i + 1).origin
		return real[0].distance_to(real[11]) > 0.02
	if controller != null and controller.get_is_active() and controller.get_has_tracking_data():
		var g := controller.global_transform.orthonormalized()
		var b := Basis(-g.basis.z, -g.basis.x, g.basis.y) if left else Basis(g.basis.z, g.basis.x, g.basis.y)
		var curl := 0.35 + 0.9 * controller.get_float("grip")
		var point := 0.30 + 0.9 * controller.get_float("trigger")
		canned(Transform3D(b, g.origin + b * Vector3(0, .015, .062)), curl, point)
		return true
	return false

## Fills in a believable hand when only its position is known.
func canned(t: Transform3D, curl: float, point: float) -> void:
	for f in 5:
		var first := 1 + (0 if f == 0 else 4 + (f - 1) * 5)
		var count := 4 if f == 0 else 5
		var rot := Basis.IDENTITY
		var p := REST[first]
		_put(first, t, p)
		for i in range(1, count):
			p += rot * (REST[first + i] - REST[first + i - 1])
			_put(first + i, t, p)
			if i < count - 1:
				var a := (point if f == 1 else curl) * (0.75 + 0.1 * f)
				rot = rot * (Basis(Vector3(0, 1, 0), -a * 0.35) if f == 0 else Basis(Vector3(1, 0, 0), -a))
	real[0] = t.origin

func _put(i: int, t: Transform3D, p: Vector3) -> void:
	real[i] = t * p              # the mirror is already part of the left-hand basis

func _collide(c: Vector3, dt: float) -> void:
	var push := Vector3.ZERO
	for s in solids:
		for _pass in 2:
			var worst := Vector3.ZERO
			for i in BONES:
				if i == 0: continue
				var o: Vector3 = s.call(real[i] + push)
				for a in 3:
					if absf(o[a]) > absf(worst[a]): worst[a] = o[a]
			push += worst
			if worst == Vector3.ZERO: break
	var on := Vector3(signf(push.x) if absf(push.x) > 1e-5 else 0.0, signf(push.y) if absf(push.y) > 1e-5 else 0.0, signf(push.z) if absf(push.z) > 1e-5 else 0.0)
	var goal := push
	if on != Vector3.ZERO:
		if _touching == Vector3.ZERO:
			_anchor = c
			hit.emit(c + push, speed)
		# Skin grips: the hand stays planted until you drag it about a hand's width.
		for a in 3:
			if on[a] == 0.0:
				var gap := c[a] - _anchor[a]
				if absf(gap) > 0.045:
					var moved := absf(gap) - 0.045
					_anchor[a] += signf(gap) * moved
					_slide += moved
				goal[a] = _anchor[a] - c[a]
		if _slide > 0.05:
			slid.emit(c + push, _slide); _slide = 0.0
	else:
		_slide = 0.0
	_touching = on
	_shift = goal if on != Vector3.ZERO else _shift.lerp(Vector3.ZERO, 1.0 - exp(-dt * 18.0))
	for i in BONES: shown[i] = real[i] + _shift

func touching() -> bool: return _touching != Vector3.ZERO

func _pose() -> void:
	var p := PackedVector3Array(shown)
	if left:
		for i in BONES: p[i].x = -p[i].x
	var palm := _palm(p) * _palm(PackedVector3Array(REST)).transposed()
	_skel.set_bone_global_pose(0, Transform3D(palm, p[0]))
	for f in 5:
		var first := 1 + (0 if f == 0 else 4 + (f - 1) * 5)
		var count := 4 if f == 0 else 5
		var r := palm
		for i in count:
			var k := first + i
			if i < count - 1:
				var from := r * (REST[k + 1] - REST[k]).normalized()
				var to := (p[k + 1] - p[k]).normalized()
				if to.length_squared() > 0.5: r = Basis(Quaternion(from, to)) * r
			_skel.set_bone_global_pose(k, Transform3D(r.orthonormalized(), p[k]))

static func _palm(p: PackedVector3Array) -> Basis:
	var z := (p[0] - (p[6] + p[21]) * 0.5).normalized()
	var x := (p[21] - p[6]); x = (x - z * x.dot(z)).normalized()
	return Basis(x, z.cross(x), z)

func palm_normal() -> Vector3:
	var z := (real[0] - (real[6] + real[21]) * 0.5).normalized()
	var x := (real[21] - real[6]).normalized() * (-1.0 if left else 1.0)
	return -z.cross(x).normalized()

func palm() -> Vector3: return (real[0] + real[11]) * 0.5

func buzz(amount: float, sec: float) -> void:
	if controller != null: controller.trigger_haptic_pulse("haptic", 0.0, clampf(amount, 0.0, 1.0), sec, 0.0)
