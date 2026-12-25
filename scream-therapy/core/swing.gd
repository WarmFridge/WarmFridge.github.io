class_name Swing
extends RefCounted
## Something heavy hanging from a rope: a pendulum on a pendulum. Everything is reckoned where the thing it is tied to stands still, so give it the
## pull it feels there. It can be pushed by hands, held in up to two places, and swung about. The rope only ever pulls.

const N := 4                             # what stands for the thing that hangs: its loop, and three points low down in it

var knot := Vector3.ZERO                 # where the rope is tied
var long := .06                          # and how long it is, to the loop
var p := PackedVector3Array()
var v := PackedVector3Array()
var rest := PackedVector3Array()         # the same points on the thing itself, its loop at the origin
var turn := Basis.IDENTITY
var held := {}                           # who holds it: [where on the thing, where the hand wants that to be]
var pushes: Array = []                   # points that push it away: [where, how near, how fast they go]
var bounds: Callable                     # takes a point of the thing and returns the way out of what is solid
var box := AABB()                        # how big it is, for the pushing
var tight := 0.0                         # how hard the rope pulls. A tug can be heard
var _from := Basis.IDENTITY
var _dist: Array = []

func setup(at: Vector3, length: float, low: float, wide: float, size: AABB) -> void:
	knot = at; long = length; box = size
	rest = PackedVector3Array([Vector3.ZERO, Vector3(wide, -low, wide * .7), Vector3(-wide, -low, wide * .7), Vector3(0, -low, -wide * 1.2)])
	p = rest.duplicate(); v.resize(N); for i in N: p[i] += at + Vector3(0, -length, 0)
	for i in N: for k in range(i + 1, N): _dist.append([i, k, rest[i].distance_to(rest[k])])
	_from = _axes(rest)

func _axes(q: PackedVector3Array) -> Basis:
	var y := (q[0] - (q[1] + q[2] + q[3]) / 3.0).normalized(); var x := q[1] - q[2]; x = (x - y * x.dot(y)).normalized(); return Basis(x, y, x.cross(y))

func place() -> Transform3D: return Transform3D(turn, p[0])

## pull: gravity and whatever else is felt there. drag: how much the air slows it. twist: how much the rope turns it back.
func tick(dt: float, pull: Vector3, drag := .55, twist := 5.0) -> void:
	var steps := clampi(ceili(dt / .0056), 1, 8); var h := dt / steps
	for _s in steps: _step(h, pull, drag, twist)

func _step(h: float, pull: Vector3, drag: float, twist: float) -> void:
	var was := p.duplicate(); var keep := exp(-h * drag)
	for i in N: v[i] = (v[i] + pull * h) * keep; p[i] += v[i] * h
	var top := 0.0
	for _i in 7:
		for q in _dist:
			var e: Vector3 = p[q[1]] - p[q[0]]; var m := e.length(); if m < 1e-5: continue
			e *= (m - (q[2] as float)) / m * .5; p[q[0]] += e; p[q[1]] -= e
		turn = _axes(p) * _from.transposed()
		for who in held: var o: Array = held[who]; _move(o[0], ((o[1] as Vector3) - (p[0] + turn * (o[0] as Vector3))) * .55)
		if bounds.is_valid(): for i in N: p[i] += bounds.call(p[i])
		var d := p[0] - knot; var l := d.length()
		if l > long: var back := d * (long / l - 1.0); top += l - long; for i in N: p[i] += back * (1.0 if i == 0 else .35)
	for q in pushes: _shove(q[0], q[1], maxf((q[2] as float) * h * 1.1, .0009))
	for i in N: v[i] = ((p[i] - was[i]) / h).limit_length(4.0)
	tight = top / h
	# a rope that is wound up wants to unwind
	turn = _axes(p) * _from.transposed(); var off := turn.x; off.y = 0.0
	if off.length_squared() > .01:
		var a := atan2(off.z, off.x); var spin := 0.0; var mid := (p[1] + p[2] + p[3]) / 3.0; var y := turn.y
		for i in range(1, N): var r := p[i] - mid; spin += y.dot(r.cross(v[i])) / maxf(r.length_squared(), 1e-5) / 3.0
		for i in range(1, N): v[i] += y.cross(p[i] - mid) * (a * twist - spin * 1.1) * h

## Moves the thing so that a point on it goes by d: nearer points go further.
func _move(at: Vector3, d: Vector3) -> void:
	var low := clampf(-at.y / maxf(-rest[1].y, .01), 0.0, 1.0); var w := [1.0 - low, 0.0, 0.0, 0.0]; var sum := 0.0
	for i in range(1, N): w[i] = 1.0 / (.03 + Vector2(at.x - rest[i].x, at.z - rest[i].z).length()); sum += w[i]
	for i in range(1, N): w[i] *= low / sum
	var k := 0.0
	for i in N: k += w[i] * w[i]
	for i in N: p[i] += d * w[i] / maxf(k, .2)

## A finger or a hand against it. It gives way.
func _shove(at: Vector3, near: float, most: float) -> void:
	var l := turn.transposed() * (at - p[0]); var c := box.get_center(); var e := box.size * .5; var q := l - c; var n := Vector3(q.x / e.x, 0, q.z / e.z)
	if absf(q.y) > e.y + near: return
	var out := Vector2(q.x, q.z); var r := out.length(); var edge := 1.0 / maxf(Vector2(n.x, n.z).length() / maxf(r, 1e-4), 1e-4)       # an oval, seen from above
	var deep := edge + near - r; if deep <= 0.0 or deep > near + .045 or r < 1e-4: return          # deeper than that it is a hand reaching in, not pushing
	_move(Vector3(l.x, clampf(l.y, rest[1].y, 0.0), l.z), turn * Vector3(-out.x / r, 0, -out.y / r) * minf(deep * .7, most))
