class_name Pull
extends Node3D
## The basement door, the wind at it, and the cord from its handle through a ring in the beam down to you.

const RING := Vector3(-.300, 2.037, -.550)
const NAIL := Vector3(-.420, 1.196, -.356)
const WIDE := 1.45

var house: StormHouse
var peg: Node3D
var by: Hand                              # who has it
var on_nail := false
var nail := true                          # it is still in the post
var slip := 0.0                           # how much the cord has given
var wind := 0.0
var gone := false
var water := -1.0                        # the peg is wood: it does not hang down into it, it lies on it
var at := Vector3.ZERO
var a := .85                              # how far the door is open
var _va := 0.0
var _whole := 0.0
var _v := Vector3.ZERO
var _t := 0.0
var _lines: Array[ShaderMaterial] = []
var _quiet := 0.0

func setup(h: StormHouse, thing: Node3D) -> void:
	house = h; peg = thing; _whole = _far(0.0) + RING.distance_to(NAIL); at = RING - Vector3(0, .4, 0)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 24:
		for i in 7:
			for q in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]: st.set_uv(Vector2((i + q[0]) / 7.0, (j + q[1]) / 24.0)); st.set_normal(Vector3.UP); st.set_tangent(Plane(1, 0, 0, 1)); st.add_vertex(Vector3.ZERO)
	var m := st.commit()
	for i in 2:
		var s := ShaderMaterial.new(); s.shader = load("res://episodes/it_never_rains/line.gdshader"); for k in ["a", "n"]: s.set_shader_parameter("tex_" + k, load("res://art/rope_%s.png" % k))
		var l := Build.mesh(self, m, Vector3.ZERO, s); l.custom_aabb = AABB(Vector3(-3, 0, -6), Vector3(6, 6, 8)); _lines.append(s)
	place(0.0)

func _knob(q: float) -> Vector3: return Vector3(-.546, 2.456, -3.44) + Basis(Vector3.UP, q) * StormHouse.PULL
func _far(q: float) -> float: return _knob(q).distance_to(RING)
## How far the door can open with this much cord to spare.
func _most(d: float) -> float:
	if d <= _far(0.0): return 0.0
	var lo := 0.0; var hi := WIDE
	for _i in 14: var m := (lo + hi) * .5; if _far(m) < d: lo = m
	else: hi = m
	return lo

## Where the peg can be, if a hand would like it to be there.
func _within(q: Vector3) -> Vector3: var most := _whole + slip - _far(0.0); var d := q - RING; return q if d.length() <= most else RING + d.normalized() * most

func take(h: Hand) -> void: by = h; on_nail = false
func let_go() -> bool:
	by = null
	if nail and not gone and at.distance_to(NAIL) < .13: on_nail = true; _v = Vector3.ZERO; return true
	return false

func update(dt: float, held_at: Vector3) -> void:
	if gone: return
	_t += dt; var most := WIDE; var was := a
	if by: var q := _within(held_at); at = q; most = _most(_whole + slip - q.distance_to(RING))
	elif on_nail: at = at.lerp(NAIL, 1.0 - exp(-dt * 18.0)); most = _most(_whole + slip - RING.distance_to(NAIL))
	var gust := sin(_t * .9) + .7 * sin(_t * 2.13 + 1.0) + .5 * sin(_t * 3.7 + 2.0); var push := wind * (2.6 + 3.4 * gust) + (.35 - a) * 1.2 * (1.0 - minf(wind, 1.0)); _va += (push - _va * 1.3) * dt; a += _va * dt
	if a > most:
		if _va > .7 and _quiet <= 0.0: _quiet = .5; Snd.play("st_unlatch", _knob(a), -8.0 + minf(_va, 3.0) * 2.0, "World", 1.6, 1.1); if by: by.buzz(.8, .12)
		a = move_toward(was, most, dt * 7.0) if was > most else most; _va = minf(_va, 0.0)
	if a <= 0.0:
		if (was - a) / dt > .55 and was > .002 and _quiet <= 0.0: _quiet = .5; Snd.play("st_slam%d" % (randi() % 2), _knob(0.0), clampf(-9.0 + 5.0 * (was - a) / dt, -9.0, 2.0), "World", 2.0)
		a = 0.0; _va = maxf(_va, 0.0)
	if a >= WIDE: a = WIDE; _va = minf(-_va * .3, 0.0)
	_quiet -= dt
	if by and wind > .3: by.buzz(clampf(.10 + .12 * wind * (1.0 + gust), 0.0, .7), .03)
	place(dt)

func place(dt: float) -> void:
	house.open(a); var tight := on_nail or by != null
	if not tight:
		var long := maxf(_whole + slip - _far(a), .05); var goal := RING - Vector3(0, long, 0); _v += ((goal - at) * 30.0 - _v * 2.4 + Vector3(sin(_t * 2.0), 0, cos(_t * 1.4)) * wind * 1.6) * dt; at += _v * dt; if at.y < water + .012: at.y = lerpf(at.y, water + .012, 1.0 - exp(-dt * 9.0)); _v.y = 0.0; _v *= exp(-dt * 2.0)
		var d := at - RING; at = RING + d.normalized() * minf(long, d.length()) if at.y < water + .03 else RING + d.normalized() * long
	else: _v = Vector3.ZERO
	var k := _knob(a); _lines[0].set_shader_parameter("a", k); _lines[0].set_shader_parameter("b", RING); _lines[0].set_shader_parameter("sag", .02 if tight else .16); _lines[0].set_shader_parameter("hum", wind if tight else 0.0); _lines[1].set_shader_parameter("a", RING); _lines[1].set_shader_parameter("b", at); _lines[1].set_shader_parameter("hum", wind * .4 if tight else 0.0)
	if by == null: var up := (RING - at).normalized(); var x := Vector3(1, 0, .2).slide(up).normalized(); peg.global_transform = Transform3D(Basis(x, up, x.cross(up)), at)

## The door goes, and takes it all with it.
func tear() -> void:
	gone = true; by = null; on_nail = false; var t := create_tween().set_parallel(); var from := at
	t.tween_method(func(u: float): var q := from.lerp(RING, minf(u * 2.0, 1.0)).lerp(_knob(1.4) + Vector3(0, 2, -4), maxf(u * 2.0 - 1.0, 0.0)); peg.global_position = q; _lines[1].set_shader_parameter("b", q if u < .5 else RING); _lines[0].set_shader_parameter("a", _knob(1.4) + Vector3(-1, 6, -6) * u * u); _lines[0].set_shader_parameter("b", RING if u < .5 else q), 0.0, 1.0, .45)
	t.chain().tween_callback(func(): visible = false; peg.visible = false)
