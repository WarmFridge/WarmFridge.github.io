class_name Tumble
extends RefCounted
## Small hard things that fall, hop, roll and come to rest. There is no physics engine in this game: a handful of points on each of them, boxes to land on, and it stops once it lies still.
## Everything is meant in the space of whoever holds the nodes: each one is moved by its `transform`.

signal hit(t: Dictionary, at: Vector3, fast: float)          # it knocks against something, that hard (metres a second)
const STEP := 1.0 / 150.0
var blocks: Array[AABB] = []
var ground := 0.0
var carpet := 0.0                        # how much the floor swallows of what rolls on it
var jolt := Vector3.ZERO                 # the whole room is being shaken, and this is what it does to everything that is loose (m/s2)
var balls: Array[Vector4] = []           # hands: where, and how big
var things: Array[Dictionary] = []
static var _hulls := {}

## The points of a mesh that stick out furthest, all round. That is all of it that ever touches anything.
static func hull(mesh: Mesh, most := 14) -> PackedVector3Array:
	var key := [mesh.get_rid(), most]; if _hulls.has(key): return _hulls[key]
	var all: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]; var out := PackedVector3Array()
	for d: Vector3 in [Vector3(1, 1, 1), Vector3(1, 1, -1), Vector3(1, -1, 1), Vector3(1, -1, -1), Vector3(-1, 1, 1), Vector3(-1, 1, -1), Vector3(-1, -1, 1), Vector3(-1, -1, -1), Vector3(1, .1, .1), Vector3(-1, .1, -.1), Vector3(.1, 1, .1), Vector3(-.1, -1, .1), Vector3(.1, .1, 1), Vector3(-.1, .1, -1)]:
		var best := -INF; var q := Vector3.ZERO
		for v in all: var k := v.dot(d); if k > best: best = k; q = v
		if out.size() < most and not out.has(q): out.append(q)
	_hulls[key] = out; return out
## Round things need more: rings of points, [height, radius], round the y axis.
static func rings(q: Array, n := 8) -> PackedVector3Array:
	var out := PackedVector3Array(); for r in q: for i in n: var a := TAU * i / n; out.append(Vector3(cos(a) * r[1], r[0], sin(a) * r[1]))
	return out

## From now on it is loose. `frame`: which way its own axes point, for something round that was not modelled along one of them.
func add(n: Node3D, pts: PackedVector3Array, v := Vector3.ZERO, w := Vector3.ZERO, e := .22, rub := .45, frame := Basis.IDENTITY) -> Dictionary:
	var lo := Vector3.INF; var hi := -Vector3.INF; for q in pts: lo = lo.min(q); hi = hi.max(q)
	var mid := (lo + hi) * .5; var about := PackedVector3Array(); var far := 0.0; var i := Vector3.ZERO
	for q in pts: var r := q - mid; about.append(r); far = maxf(far, r.length()); i += Vector3(r.y * r.y + r.z * r.z, r.x * r.x + r.z * r.z, r.x * r.x + r.y * r.y)
	i = i / pts.size() * .55 + Vector3.ONE * 1e-6          # solid, not hollow: a little less than its points say
	var b := n.basis.orthonormalized() * frame; var t := {"n": n, "pts": about, "x": n.position + b * mid, "mid": mid, "b": b, "back": frame.inverse(), "v": v, "w": w, "inv": Vector3.ONE / i, "r": far, "e": e, "mu": rub, "still": 0.0, "asleep": false, "touch": false, "pull": Vector3.ZERO, "said": 0.0, "wakes": 2.0, "soft": carpet}
	things.append(t); return t
## A thin round stick, which has to roll: only the lowest point of each end touches. Its length is the y axis of `frame`.
func stick(n: Node3D, half: float, wide: float, frame: Basis, v := Vector3.ZERO) -> Dictionary:
	var t := add(n, rings([[-half, wide], [half, wide]], 6), v, Vector3.ZERO, .12, .40, frame); t.stick = Vector2(half, wide); return t
func drop(n: Node3D) -> void: for i in things.size(): if things[i].n == n: things.remove_at(i); return
func of(n: Node3D) -> Dictionary:
	for t in things: if t.n == n: return t
	return {}

func step(dt: float) -> void:
	dt = minf(dt, .05); if dt <= 0.0 or things.is_empty(): return
	var n := ceili(dt / STEP); for t in things: t.said = maxf(t.said - dt, 0.0); if not t.asleep or jolt.length() > t.wakes or not balls.is_empty(): _go(t, dt, n)

func _go(t: Dictionary, dt: float, n: int) -> void:
	for q in balls:
		var d: Vector3 = t.x - Vector3(q.x, q.y, q.z); var r: float = q.w + t.r * .6; if d.length() < r and d.length() > .001: t.asleep = false; t.x += d.normalized() * (r - d.length()) * .5; t.v = (t.v as Vector3).lerp(d.normalized() * .6, .3)
	if t.asleep and jolt.length() <= t.wakes: return
	t.asleep = false; var h := dt / n; for i in n: _once(t, h)
	t.n.transform = Transform3D(t.b * (t.back as Basis), t.x - (t.b as Basis) * (t.mid as Vector3))

func _once(t: Dictionary, h: float) -> void:
	var v: Vector3 = t.v; var w: Vector3 = t.w; var x: Vector3 = t.x; var b: Basis = t.b; var r: float = t.r; var inv: Vector3 = t.inv; var bounce: float = t.e; var rub: float = t.mu
	v += (Vector3(0, -9.8, 0) + (jolt + t.pull if t.touch else Vector3.ZERO)) * h; x += v * h; var s := w.length(); if s > .001: b = (Basis(w / s, s * h) * b).orthonormalized()
	var near: Array[AABB] = []; for a in blocks: if a.grow(r).has_point(x): near.append(a)
	t.touch = false
	if x.y - r < ground or not near.is_empty():
		var out := Vector3.ZERO; var hard := 0.0; var at := x; var con := []
		var ps := Transform3D(b, Vector3.ZERO) * (t.pts as PackedVector3Array)
		if t.has("stick"):
			var a: Vector3 = b.y; var d := (Vector3.DOWN + a * a.y); if d.length() > .15: d = d.normalized() * t.stick.y; ps = PackedVector3Array([a * t.stick.x + d, a * t.stick.x * .4 + d, a * t.stick.x * -.4 + d, d - a * t.stick.x])
		for q in ps:
			var g := x + q; var n := Vector3.UP; var deep := ground - g.y
			for a in near:
				if not a.has_point(g): continue
				# out through the nearest side
				var c := g - a.position; var d := a.end - g; var k := d.y; var m := Vector3.UP
				if c.x < k: k = c.x; m = Vector3.LEFT
				if d.x < k: k = d.x; m = Vector3.RIGHT
				if c.z < k: k = c.z; m = Vector3.FORWARD
				if d.z < k: k = d.z; m = Vector3.BACK
				if c.y < k: k = c.y; m = Vector3.DOWN
				if k > deep: deep = k; n = m
			if deep <= 0.0: continue
			t.touch = true
			if absf(n.x) > .5: out.x = n.x * maxf(deep, absf(out.x))
			elif absf(n.y) > .5: out.y = n.y * maxf(deep, absf(out.y))
			else: out.z = n.z * maxf(deep, absf(out.z))
			var un := (v + w.cross(q)).dot(n); if -un > hard: hard = -un; at = g
			var l := q.cross(n); con.append([q, n, bounce * -un if un < -.40 else 0.0, l, 1.0 / (1.0 + n.dot((b * ((l * b) * inv)).cross(q))), 0.0])
		for pass_ in (1 if con.size() < 2 else 4):
			for c in con:
				var q: Vector3 = c[0]; var n: Vector3 = c[1]; var l: Vector3 = c[3]; var got: float = c[5]; var j: float = maxf(got + (c[2] - (v + w.cross(q)).dot(n)) * c[4], 0.0); c[5] = j; j -= got; v += n * j; w += b * (((l * j) * b) * inv)
				# and it rubs
				var u := v + w.cross(q); var ut := u - n * u.dot(n); var sp := ut.length(); if sp < .0005: continue
				var f := ut / sp; l = q.cross(f); var jt := minf(sp / (1.0 + f.dot((b * ((l * b) * inv)).cross(q))), rub * c[5]); v -= f * jt; w -= b * (((l * jt) * b) * inv)
		x += out * .55
		if hard > .45 and t.said <= 0.0: t.said = .07; t.v = v; hit.emit(t, at, hard)
		if t.touch and x.y - r * .9 < ground: w *= 1.0 - minf(t.soft * h, .5); v *= 1.0 - minf(t.soft * .4 * h, .5)
		if t.touch: var calm := 1.0 if v.length() > .16 or w.length() > 1.6 or t.has("stick") else 7.0; w *= 1.0 - 1.6 * h * calm; v *= 1.0 - .5 * h * calm
	t.still = t.still + h if t.touch and v.length() < .05 and w.length() < .6 else 0.0
	if t.still > .30: t.asleep = true; v = Vector3.ZERO; w = Vector3.ZERO
	t.v = v; t.w = w; t.x = x; t.b = b
