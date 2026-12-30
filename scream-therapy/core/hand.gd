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
const BEND := 1.85                      # no finger joint goes further than this
const SKIN := 0.0085                    # half a finger's thickness
## Somebody else in every episode: the back of the hand, the palm, the nails, and how much darker the knuckles are.
const TONES := {
	"": [Vector3(.42, .300, .243), Vector3(.45, .300, .250), Vector3(.50, .350, .310), .10],
	"pale": [Vector3(.50, .365, .310), Vector3(.52, .340, .295), Vector3(.56, .390, .350), .06],
	"tan": [Vector3(.315, .190, .122), Vector3(.41, .262, .195), Vector3(.45, .310, .255), .22],
	"brown": [Vector3(.170, .088, .052), Vector3(.33, .190, .135), Vector3(.35, .225, .180), .34],
	"dark": [Vector3(.098, .046, .028), Vector3(.255, .138, .100), Vector3(.270, .165, .130), .42]}

signal hit(where: Vector3, speed: float)
signal slid(where: Vector3, amount: float)
signal scraped(from: Vector3, to: Vector3, normal: Vector3)   ## one fingernail dragged along something

var left := false
var seen := false
var real: PackedVector3Array             # joints in world space, closed round what you hold
var read: PackedVector3Array             # the joints as they are tracked, whatever you hold: only these can tell that you let go
var shown: PackedVector3Array            # joints after collisions
var speed := 0.0
var stick := .045                        # a hand on a wall stays where it is until you have moved it this far
var solids: Array[Callable] = []         # each takes a point and returns how far to push it, Vector3.ZERO if free
var walls: Callable                      # a whole room, at any angle: takes a point and how near it may come, returns the way out
var tracker: XRHandTracker
var controller: XRController3D
var near_eyes := false
var closing := false                     # nearly there, and the palm is turned to your face
var ghost = null                         # a Transform3D: where the hand is when nothing can see it
var guessed := false                     # it is there now
var raw := 0.0:                          # 0 whole, 1 ruined
	set(v):
		raw = clampf(v, 0.0, 1.0)
		if _mat: _mat.set_shader_parameter("raw", raw)

var alive := 1.0:                        # 0 is morgue pale
	set(v):
		alive = v
		if _mat: _mat.set_shader_parameter("alive", v)

## Closed round something: 25 joints as in REST, or empty for your own fingers. See closed().
var clasp := PackedVector3Array():
	set(v):
		if v != clasp: clasp = v; _jump = true
## Holding on to something that does not move with you: where the wrist is, as frame() gives it. null when it is free.
var pinned = null:
	set(v):
		if (v == null) != (pinned == null): _jump = true
		pinned = v

## The hand of somebody who is larger than life: pinned has to be as large then.
var big := 1.0:
	set(v):
		if v != big: big = v; global_transform = Transform3D(Basis.from_scale(Vector3(-v if left else v, v, v)), global_position)

var _mesh: MeshInstance3D
var _bones := PackedVector4Array()      # what the shader bends the skin with, see _pose()
var _from := 0                           # who told us where the fingers are: 1 the headset, 2 the buttons, 3 nobody
var _shift := Vector3.ZERO
var _anchor := Vector3.ZERO
var _touching := Vector3.ZERO
var _last := Vector3.ZERO
var _slide := 0.0
var _pinch := false
var _shut := false
var _jump := false                       # the hand is about to be somewhere else: go there, do not appear there
var _was := PackedVector3Array()
var _glide := PackedVector3Array()
var _gliding := 0.0
var _mat: ShaderMaterial
var _nail: PackedVector3Array = [Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF]

func setup(is_left: bool) -> void:
	left = is_left
	_mat = ShaderMaterial.new(); _mat.shader = load("res://core/hand.gdshader")
	for k in ["a", "n", "r", "w", "t"]: _mat.set_shader_parameter("tex_" + k, load("res://art/hand_%s.png" % k))
	real.resize(BONES); read.resize(BONES); shown.resize(BONES); _was.resize(BONES); _glide.resize(BONES)
	_mesh = MeshInstance3D.new(); _mesh.mesh = load("res://art/hand_mesh.res"); add_child(_mesh); _bones.resize(BONES * 3)
	_mesh.material_override = _mat; _mesh.layers = 3      # layer 2: things that are allowed to shadow a small lamp
	_mesh.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))      # wide enough never to be culled while you can see it
	top_level = true
	# The left hand is the right hand in a mirror.
	global_transform = Transform3D(Basis.from_scale(Vector3(-1 if left else 1, 1, 1)), Vector3.ZERO)
	visible = false

func update(origin: Transform3D, dt: float) -> void:
	var before := seen; seen = _read(origin)
	_squeezed()
	visible = seen or pinned != null
	if not seen:
		_touching = Vector3.ZERO; _shift = Vector3.ZERO; _gliding = 0.0
		if pinned != null: _stay_put(); _pose()             # tied down: it does not go away when the controller does
		return
	if not clasp.is_empty():
		var f := frame(real); for i in range(1, BONES): real[i] = f * clasp[i]
	if not (_shift.is_finite() and is_finite(speed) and _last.is_finite()): _shift = Vector3.ZERO; speed = 0.0; _last = Vector3.ZERO; _touching = Vector3.ZERO; _gliding = 0.0; _slide = 0.0      # one bad number would hold it still for ever
	var c := (real[0] + real[11]) * 0.5
	speed = lerpf(speed, (c - _last).length() / maxf(dt, 0.001), 0.4) if _last != Vector3.ZERO else 0.0
	_last = c
	if pinned != null:
		_stay_put()
		_touching = Vector3.ZERO; _shift = Vector3.ZERO; _slide = 0.0
	elif walls.is_valid(): _lean(c, dt)
	else: _collide(c, dt)
	if _jump:
		_jump = false; _gliding = 1.0 if before else 0.0
		for i in BONES: _glide[i] = _was[i] - shown[i]
	if _gliding > .003:
		_gliding *= exp(-dt * 20.0)
		for i in BONES: shown[i] += _glide[i] * _gliding
		for f in 5:                                           # and on the way there no finger is shorter than it is
			for i in range(2 if f == 0 else 6 + (f - 1) * 5, 5 if f == 0 else 10 + (f - 1) * 5): _was[i] = shown[i] - shown[i - 1]
			for i in range(2 if f == 0 else 6 + (f - 1) * 5, 5 if f == 0 else 10 + (f - 1) * 5): shown[i] = shown[i - 1] + (_was[i].normalized() if _was[i].length() > .002 else -turned().z) * REST[i].distance_to(REST[i - 1])
	for i in BONES: _was[i] = shown[i]
	_pose()

## A hand that gets hurt has a skin of its own, with veins, and with things going on under it. The others keep the plain one.
func hurt(on := true) -> void:
	_mat.shader = load("res://core/hand_hurt.gdshader" if on else "res://core/hand.gdshader")
	if on: for k in ["hurt_a", "hurt_b"]: _mat.set_shader_parameter(k, load("res://art/%s.png" % k))
	if on: _mat.set_shader_parameter("spat_map", load("res://art/spat.png")); _mat.set_shader_parameter("tied", 0.0)
## Where the light is hard and close, the coarse shadow a hand throws on itself looks like a hole in it.
func shades(on: bool) -> void: _mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func wound(frame_of_it: Transform3D, how: Dictionary) -> void:
	_mat.set_shader_parameter("tied", 1.0); _mat.set_shader_parameter("wound", frame_of_it.affine_inverse())
	for k in how: _mat.set_shader_parameter(k, how[k])

func _stay_put() -> void:
	var f: Transform3D = pinned; var pose: PackedVector3Array = PackedVector3Array(REST) if clasp.is_empty() else clasp
	for i in BONES: shown[i] = f * pose[i]

func _read(origin: Transform3D) -> bool:
	guessed = false
	if has_meta("pose"):                   # set by the developer tool
		canned(get_meta("pose"), get_meta("curl", .25), get_meta("curl", .15)); read = real.duplicate()
		return true
	if tracker != null and tracker.has_tracking_data:
		for i in BONES:                    # XRHandTracker has the palm first, then the same order as ours
			read[i] = origin * tracker.get_hand_joint_transform(i + 1).origin
			if not tracker.get_hand_joint_flags(i + 1) & XRHandTracker.HAND_JOINT_FLAG_POSITION_VALID: read[i] = Vector3.INF
		if _fit(): _told_by(1); return true
	if controller != null and controller.get_is_active() and controller.get_has_tracking_data():
		var g := controller.global_transform.orthonormalized()
		var b := Basis(g.basis.z, -g.basis.x, g.basis.y) if left else Basis(g.basis.z, g.basis.x, g.basis.y)      # a left hand is a right hand in a mirror: the thumb is at the front on both
		var curl := 0.35 + 0.9 * controller.get_float("grip")
		var point := 0.30 + 0.9 * controller.get_float("trigger")
		canned(Transform3D(b, g.origin + b * Vector3(0, .015, .062)), curl, point); read = real.duplicate(); _told_by(2)
		return true
	if ghost != null:                      # the cameras have lost it, but the episode knows where it must be
		canned(ghost, .28, .20); read = real.duplicate(); guessed = true; _told_by(3)
		return true
	return false

## When another one takes over, the fingers go there; they do not appear there.
func _told_by(who: int) -> void: if who != _from: _from = who; _jump = true

## Whatever a headset says about your fingers, they stay these fingers: it only says which way every bone points, never how long it is or that it bends backwards round.
func _fit() -> bool:
	for i in [0, 6, 21]: if not read[i].is_finite(): return false
	var a := read[0].distance_to(read[6]); var b := read[6].distance_to(read[21]); if a < .05 or a > .16 or b < .025 or b > .12: return false
	var f := frame(read); real[0] = read[0]
	for n in 5:
		var first := 1 if n == 0 else 5 + (n - 1) * 5; var count := 4 if n == 0 else 5; var fast := 1 if n == 0 else 2      # the bones in the palm do not move
		for i in fast: real[first + i] = f * REST[first + i]
		var was := (f.basis * (REST[first + fast] - REST[first + fast - 1])).normalized()
		for i in range(fast, count):
			var k := first + i; var l := REST[k].distance_to(REST[k - 1]); var d := read[k] - read[k - 1]; var far := d.length()
			if not d.is_finite() or far < l * .3 or far > l * 2.5: d = was
			d = d.normalized(); var turn := was.angle_to(d); if turn > BEND: d = was.slerp(d, BEND / turn).normalized() if turn < 3.0 else was
			real[k] = real[k - 1] + d * l; was = d
	return true

func tone(id: String) -> void:
	var t: Array = TONES[id]; for i in 4: _mat.set_shader_parameter(["back", "front", "nails", "folds"][i], t[i])
## Carved and painted, like a dummy's. 1 is all of it.
func wooden(v: float) -> void: _mat.set_shader_parameter("wood", v)
## In coloured light, such as under water: how much of each colour to give back.
func balance(c: Vector3) -> void: _mat.set_shader_parameter("balance", c)

## In a very dark room: how much light there is on them all the same.
func least(c: Color) -> void: _mat.set_shader_parameter("least", Vector3(c.r, c.g, c.b))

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
	var claw := _clawing(push) if on != Vector3.ZERO else false
	var slack := .012 if claw else .045
	if on != Vector3.ZERO:
		if _touching == Vector3.ZERO:
			_anchor = c
			hit.emit(c + push, speed)
		# Skin grips: the hand stays planted until you drag it about a hand's width. Nails give sooner, and scrape.
		for a in 3:
			if on[a] == 0.0:
				var gap := c[a] - _anchor[a]
				if absf(gap) > slack:
					var moved := absf(gap) - slack
					_anchor[a] += signf(gap) * moved
					_slide += moved
				goal[a] = _anchor[a] - c[a]
		if _slide > 0.05:
			if not claw: slid.emit(c + push, _slide)
			_slide = 0.0
	else:
		_slide = 0.0
	_touching = on
	_shift = goal if on != Vector3.ZERO else _shift.lerp(Vector3.ZERO, 1.0 - exp(-dt * 18.0))
	for i in BONES: shown[i] = real[i] + _shift
	_scrape(push, claw)

## The same against a room whose walls stand at any angle: out of the wall, and the skin holds on until you drag it.
func _lean(c: Vector3, dt: float) -> void:
	var push := _out_of_walls(Vector3.ZERO)
	if push.length_squared() < 1e-8:
		_touching = Vector3.ZERO; _slide = 0.0; _shift = _shift.lerp(Vector3.ZERO, 1.0 - exp(-dt * 18.0))
		if _shift.length_squared() > 1e-8: _shift = _out_of_walls(_shift)
	else:
		var n := push.normalized()
		if _touching == Vector3.ZERO: _anchor = c; hit.emit(c + push, speed)
		var gap := c - _anchor; gap -= n * gap.dot(n); var far := gap.length()
		if far > stick: var over := far - stick; _anchor += gap / far * over; _slide += over; gap = gap / far * stick
		_touching = n; _shift = _shift.move_toward(_out_of_walls(push - gap), maxf(3.2, speed * 1.6) * dt)       # round a corner it slides, it never jumps
		if _slide > .05: slid.emit(c + push, _slide); _slide = 0.0
	for i in BONES: shown[i] = real[i] + _shift

## From a given shift, the least it takes to have every joint back in the room.
func _out_of_walls(from: Vector3) -> Vector3:
	var push := from
	for _pass in 8:
		var worst := Vector3.ZERO; var most := 1e-8
		for i in range(1, BONES):
			var o: Vector3 = walls.call(real[i] + push, SKIN); var l := o.length_squared()
			if l > most: most = l; worst = o
		if most <= 1e-8: break
		push += worst
	return push

## How far joint i would be inside something, along the way it is being pushed out.
func _depth(i: int, axis: int) -> float:
	var d := 0.0
	for s in solids: d = maxf(d, absf((s.call(real[i]) as Vector3)[axis]))
	return d

## Curled fingers: the tips are up against it and the palm is not.
func _clawing(push: Vector3) -> bool:
	var ax := push.abs().max_axis_index(); var tip := 0.0; var palm_d := 0.0
	for i in TIPS: tip = maxf(tip, _depth(i, ax))
	for i in [6, 11, 16, 21, 5, 20]: palm_d = maxf(palm_d, _depth(i, ax))
	return tip - palm_d > .020

func _scrape(push: Vector3, claw: bool) -> void:
	if not claw: _nail.fill(Vector3.INF); return
	var ax := push.abs().max_axis_index(); var n := Vector3.ZERO; n[ax] = signf(push[ax])
	var most := absf(push[ax])
	for k in 5:
		var i := TIPS[k]
		if most - _depth(i, ax) > .010: _nail[k] = Vector3.INF; continue
		var q := shown[i]; q[ax] = q[ax] - n[ax] * (SKIN + most - _depth(i, ax))
		var was := _nail[k]
		if was == Vector3.INF or was.distance_to(q) > .07: _nail[k] = q
		elif was.distance_to(q) > .005: _nail[k] = q; scraped.emit(was, q, n)

## Only a real trigger, on a controller.
func squeezing() -> bool: return controller != null and controller.get_float("trigger") > .6

## Whether the fingers themselves can be asked. With a controller in the hand they cannot: the headset makes up fingers that lie round the controller,
## and those always look closed. Then only its buttons count.
func _bare() -> bool:
	if tracker == null or not tracker.has_tracking_data or tracker.hand_tracking_source == XRHandTracker.HAND_TRACKING_SOURCE_CONTROLLER: return false
	return seen and (controller == null or not controller.get_is_active())

## Once for every picture: is it closed? It takes a little more to close it than to keep it closed, so it lets go when you do and not before.
func _squeezed() -> void:
	if _bare():
		var c := (read[0] + read[11]) * .5; var near := .072 if _shut else .062; _pinch = read[4].distance_to(read[9]) < (.030 if _pinch else .020)
		_shut = _pinch or (read[14].distance_to(c) < near and read[19].distance_to(c) < near); return
	var t := controller.get_float("trigger") if controller != null else 0.0; var g := controller.get_float("grip") if controller != null else 0.0
	_pinch = t > (.40 if _pinch else .60); _shut = maxf(t, g) > (.35 if _shut else .55)

## Thumb and first finger together, or the trigger.
func pinching() -> bool: return get_meta("hold") if has_meta("hold") else _pinch

## Closed round something: a pinch, a fist, or the grip button.
func holding() -> bool: return get_meta("hold") if has_meta("hold") else _shut

## Where something you are holding would be: between finger and thumb, or in your fist.
func grip() -> Vector3:
	if not _pinch and tracker != null and tracker.has_tracking_data: return (shown[6] + shown[21]) * .5 + palm_normal() * .035
	return (shown[4] + shown[9]) * .5

## The whole hand as one thing: from REST to the scene. A left hand is a right hand in a mirror, so its basis has the mirror in it.
func frame(q := shown) -> Transform3D:
	var m := Vector3(-1, 1, 1) if left else Vector3.ONE; var p := PackedVector3Array([q[0] * m, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, q[6] * m]); p.resize(BONES); p[21] = q[21] * m
	return Transform3D(Basis.from_scale(m) * (_palm(p).orthonormalized() * _palm(PackedVector3Array(REST)).orthonormalized().transposed()), q[0])
## The same without the mirror, for things you carry. The thumb is at -x in the right hand and at +x in the left.
func carry() -> Transform3D: var f := frame(); return Transform3D(f.basis * Basis.from_scale(Vector3(-1, 1, 1)), f.origin) if left else f

## Fingers bent by so much at the knuckle, in the middle and at the tip, and a thumb put where it belongs.
static func closed(knuckle: float, middle: float, tip: float, thumb: Array[Vector3]) -> PackedVector3Array:
	var all := [knuckle, middle, tip]; return bent([all, all, all, all], thumb)
## The same with every finger by itself, from the first to the little one.
static func bent(fingers: Array, thumb: Array[Vector3]) -> PackedVector3Array:
	var o := PackedVector3Array(REST)
	for i in 4: o[1 + i] = thumb[i]
	for f in range(1, 5):
		var bend: Array = [0.0] + (fingers[f - 1] as Array)
		var first := 5 + (f - 1) * 5; var rot := Basis.IDENTITY
		for i in range(1, 5): rot = rot * Basis(Vector3.RIGHT, -bend[i - 1]); o[first + i] = o[first + i - 1] + rot * (REST[first + i] - REST[first + i - 1])
	return o

func turned() -> Basis: return _palm(shown).orthonormalized()

## Back to an ordinary pair of hands between episodes.
func reset() -> void:
	shades(true); solids.clear(); walls = Callable(); ghost = null; clasp = PackedVector3Array(); pinned = null; raw = 0.0; stick = .045; alive = 1.0; hurt(false); tone(""); balance(Vector3.ONE); _mesh.material_override = _mat
	for s in [hit, slid, scraped]:
		for c in s.get_connections(): s.disconnect(c["callable"])

func touching() -> bool: return _touching != Vector3.ZERO

func _pose() -> void:
	var p := PackedVector3Array(shown)
	if left:
		for i in BONES: p[i].x = -p[i].x
	var palm := _palm(p) * _palm(PackedVector3Array(REST)).transposed()
	# Everything is measured from the wrist, so that it is as exact two hundred metres down as it is in the menu.
	var stand := p[0]; global_position = Vector3(-stand.x if left else stand.x, stand.y, stand.z)
	_bone(0, palm, p[0] - stand)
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
			_bone(k, r.orthonormalized(), p[k] - stand)
	_mat.set_shader_parameter("bones", _bones)

## Turned about where it is in the open hand, and put where it is now.
func _bone(k: int, b: Basis, at: Vector3) -> void:
	var o := at / big - b * REST[k]
	_bones[k * 3] = Vector4(b.x.x, b.y.x, b.z.x, o.x); _bones[k * 3 + 1] = Vector4(b.x.y, b.y.y, b.z.y, o.y); _bones[k * 3 + 2] = Vector4(b.x.z, b.y.z, b.z.z, o.z)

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
