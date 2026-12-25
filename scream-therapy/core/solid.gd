class_name Solid
## A set of rooms you cannot leave through the walls, and the things standing in them. Works for a head and for a fingertip: say how near the point may come, and it returns the way back out.

var rooms: Array[AABB] = []              # where there is air. They may overlap: a doorway is a room that sticks into both
var blocks: Array = []                   # [what is solid, the hollow in the top of it if it has one]

func block(from: Vector3, to: Vector3, hollow := AABB()) -> void: blocks.append([AABB(from, to - from), hollow])

func out(q: Vector3, near: float) -> Vector3:
	var push := Vector3.ZERO
	for _i in 4:
		var was := push; push += _into_a_room(q + push, near)
		for b: Array in blocks: push += _off(b, q + push, near)
		if push.is_equal_approx(was): break
	return push

func _into_a_room(q: Vector3, near: float) -> Vector3:
	var least := INF; var way := Vector3.ZERO
	for r in rooms:
		var m := (r.size * .5 - Vector3.ONE * .001).min(Vector3.ONE * near); var c := q.clamp(r.position + m, r.end - m); var d := c.distance_squared_to(q)
		if d < least: least = d; way = c - q
		if d < 1e-10: return Vector3.ZERO
	return way

func _off(b: Array, q: Vector3, near: float) -> Vector3:
	var g: AABB = (b[0] as AABB).grow(near)
	if not g.has_point(q): return Vector3.ZERO
	var h: AABB = b[1]
	if h.size.y > 0.0:                                     # over the hollow you can go down as far as the bottom of it
		var c := q.clamp(h.position + Vector3.ONE * near, h.end - Vector3(near, -9.0, near))
		if h.size.x > near * 2.0 and (absf(c.x - q.x) + absf(c.z - q.z)) < .02 + near: return c - q
	var least := INF; var way := Vector3.ZERO
	for i in 6:
		var w := Vector3.ZERO; var k := i / 2; w[k] = (g.end[k] - q[k] + .0005) if i % 2 == 0 else (g.position[k] - q[k] - .0005); var l := absf(w[k])
		if l < least and _into_a_room(q + w, near).length_squared() < 1e-8: least = l; way = w
	return way
