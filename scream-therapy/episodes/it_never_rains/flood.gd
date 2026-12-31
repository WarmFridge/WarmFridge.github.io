class_name Flood
extends Node3D
## The water in the basement, what it comes in through, and what floats on it.

const STAIR := Vector3(-.15, 0, -.86)
const PANE := Vector3(1.05, 0, -1.90)
const DRAIN := Vector3(.78, 0, -1.32)
var body := .20                          # half of you, across. Once it is up to your neck it is your face they come to
var house: StormHouse
var level := -.05
var chop := 0.0
var puddle := 0.0                        # how much of the floor has been reached from the drain, 0 to 1. 99 once it is all under water
var shiver := 0.0
var suck := 0.0
var stairs := 0.0                        # how much comes down the stairs, 0 to 1
var surge := 0.0                         # how much of the floor the first of that has reached, 0 to 1, and past it
var well := 0.0                          # how hard it comes up out of the drain
var seep := 0.0                          # how far it has run down the walls
var crowd := 0.0                         # everything that floats comes to you
var _since := {"stairs": INF, "jet": INF, "leaks": INF}
var jet := 0.0                           # through the window
var leaks := 0.0                         # through the wall
var bright := 0.0
var door := Vector3.ZERO
var burst := Vector4.ZERO                # how far each side of the basement is open: right, end, left, back
var now := 0.0
var top: ShaderMaterial
var plane: MeshInstance3D
var spray: ShaderMaterial
var floats := []
var _down: ShaderMaterial
var _jet: ShaderMaterial
var _leak: ShaderMaterial
var _squirt: ShaderMaterial              # out of the holes in the window, one after the other as it rises behind the glass
var _solid: Image                        # how far it is from anywhere on the water to something that does not move
var _walls: Array[ShaderMaterial] = []
var _you := Vector2.ZERO
var _you_v := Vector2.ZERO
var _palm := [Vector3.ZERO, Vector3.ZERO]
var _palm_v := [Vector2.ZERO, Vector2.ZERO]
var _rings := [Vector4(0, 0, 0, -99), Vector4(0, 0, 0, -99), Vector4(0, 0, 0, -99), Vector4(0, 0, 0, -99)]
var _next := 0
var _wet := [false, false]
var _knock := 0.0
var _drops: MultiMeshInstance3D
var mist: ShaderMaterial
var _cloud: MultiMeshInstance3D

static func _shader(id: String) -> ShaderMaterial: var q := ShaderMaterial.new(); q.shader = load("res://episodes/it_never_rains/%s.gdshader" % id); return q
func _quiet(m: GeometryInstance3D) -> GeometryInstance3D: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.custom_aabb = AABB(Vector3(-4, -1, -5), Vector3(8, 10, 8)); return m

func setup(h: StormHouse) -> void:
	house = h; var sea := load("res://art/sea.png"); top = _shader("flood"); top.set_shader_parameter("sea", sea); top.set_shader_parameter("cloud", load("res://art/cloud.png")); house.skies.append(top); top.set_shader_parameter("flow", load("res://art/storm_flow.res")); top.set_shader_parameter("slab", load("res://art/storm_slab_a.png")); _solid = load("res://art/storm_solid.res")
	for n: Node3D in house.cellar.get_children(): if n.has_meta("wall") and n.get_meta("wall") == "block": _walls.append(n.material_override)
	plane = _quiet(Build.mesh(self, _sheet(), Vector3.ZERO, top)); _sink = _quiet(Build.mesh(plane, _dish(.30, 14, 36), Vector3.ZERO, top))
	_down = _shader("fall"); _quiet(Build.mesh(self, _cascade(), Vector3.ZERO, _down)); _jet = _shader("jet"); _quiet(Build.mesh(self, _tubes([[Vector3(1.90, 1.80, -1.90), .43, .17, 1.0]], 26, 30), Vector3.ZERO, _jet)); _jet.set_shader_parameter("hard", 3.0)
	_leak = _shader("jet"); _leak.set_shader_parameter("aim", Vector3(0, 0, 1)); _leak.set_shader_parameter("hard", 2.1); var w := StormHouse.WALL + .03
	_quiet(Build.mesh(self, _tubes([[Vector3(.755, 1.62, w), .040, .014, .8], [Vector3(.97, 1.40, w), .034, .012, 1.1], [Vector3(1.10, 1.18, w), .055, .016, .7], [Vector3(1.245, .96, w), .028, .016, 1.25], [Vector3(.685, 1.02, w), .026, .012, .6], [Vector3(1.42, 1.78, w), .044, .012, .95]], 10, 18), Vector3.ZERO, _leak))
	_squirt = _shader("jet"); _squirt.set_shader_parameter("many", true); _squirt.set_shader_parameter("hard", 2.5); _squirt.set_shader_parameter("amount", 1.0); _squirt.set_shader_parameter("front", 99.0); _thin = _quiet(Build.mesh(self, _tubes(range(11).map(func(i): return [Vector3(1.94, 1.8, -1.9), .012, .010, 1.0 + .13 * (i % 4), i / 15.0]), 8, 16), Vector3.ZERO, _squirt)); _thin.visible = false
	for m in [_down, _jet, _leak, _squirt]: m.set_shader_parameter("sea", sea)
	spray = _shader("spray"); _drops = _many(self, 620, spray); mist = _shader("mist"); mist.set_shader_parameter("sea", sea); _cloud = _many(self, 26, mist)
	var all: Node3D = load("res://art/storm_adrift.glb").instantiate(); var m := house._mat("storm_adrift")
	for q in [["ball", 1.32, -.72, .30], ["plank0", -1.55, .62, .5], ["plank1", -1.95, -.30, 1.9], ["basket", 1.30, .42, .4], ["jug", -1.42, -1.05, .9], ["tin", -1.62, -.58, .2], ["carton", -1.98, .42, .3], ["chair", -1.20, -2.95, 2.2], ["sheet", -1.45, -1.95, 1.5], ["limb", 0, 0, 0], ["picture", 0, 0, 0]]:
		var n := house._take(all, q[0], m, self, "f_" + q[0]); var box: AABB = n.mesh.get_aabb(); var f := {"node": n, "at": Vector2(q[1], q[2]), "v": Vector2.ZERO, "yaw": q[3], "spin": 0.0, "rest": -box.position.y + .002, "tilt": Vector2.ZERO, "up": false, "fly": -1.0}
		if q[0] == "limb": n.set_meta("size", .52); box = AABB(box.position * .52, box.size * .52)
		_shape(f, Vector2(box.size.x, box.size.z) * .5, Vector2(box.get_center().x, box.get_center().z))
		n.set_meta("box", box); if q[0] in ["limb", "picture"]: f.rest = -9.0; n.visible = false
		floats.append(f)
	# and more of the same: it is somebody's whole basement
	for q in [[1, 1.0, .9, 2.0], [2, .3, 1.1, .4], [6, -1.0, -2.1, 1.1], [3, -1.1, 1.0, 2.6], [4, .7, -2.9, .2], [2, -.2, -2.5, 1.7], [6, 1.45, 1.05, .8], [0, -1.7, -1.8, 0.0]]:
		var o: Dictionary = floats[q[0]]; var n: Node3D = (o.node as Node3D).duplicate(); add_child(n); var f: Dictionary = o.duplicate(); f.node = n; f.at = Vector2(q[1], q[2]); f.yaw = q[3]; floats.append(f)
	for f in floats: for k in 60: f.at = _clear(f)
	for k in 24:                                       # and nothing begins inside anything else
		for f: Dictionary in floats: if f.rest > -5.0: for g: Dictionary in floats:
			if is_same(f, g) or g.rest <= -5.0 or (f.at as Vector2).distance_to(g.at) > f.far + g.far: continue
			for o in _points(f): var s := _side(g, (f.at as Vector2) + o); if s.z < EDGE: var n := Vector2(s.x, s.y) * (EDGE - s.z) * .3; f.at += n; g.at -= n
		for f in floats: f.at = _clear(f)
	house._take(all, "stake", m, self, "f_stake"); house.parts.page = all.find_child("page", true, false).mesh; all.free(); set_level(-.05)

## The top of the water. It has more corners in it round where you stand: in the end it is right under your chin.
func _sheet() -> Mesh:
	var line := func(a: float, b: float) -> PackedFloat32Array:
		var out := PackedFloat32Array([a]); while out[-1] < b - .02: var x := out[-1]; out.append(minf(x + lerpf(.036, .118, smoothstep(.45, 1.15, absf(x + .02))), b))
		return out
	var xs: PackedFloat32Array = line.call(-2.405, 1.855); var zs: PackedFloat32Array = line.call(-3.71, 1.51); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := xs.size()
	for z in zs: for x in xs: st.set_normal(Vector3.UP); st.add_vertex(Vector3(x, 0, z))
	for j in zs.size() - 1: for i in n - 1: var q := j * n + i; for k in [q, q + 1, q + n + 1, q, q + n + 1, q + n]: st.add_index(k)
	return st.commit()
var _sink: GeometryInstance3D
## The same water with more corners in it, where it comes up out of the drain.
func _dish(wide: float, rings: int, ways: int) -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rings + 1: for i in ways + 1: var r := wide * j / rings; var a := TAU * i / ways; st.add_vertex(Vector3(DRAIN.x + cos(a) * r, 0, DRAIN.z + sin(a) * r))
	for j in rings: for i in ways: var q := j * (ways + 1) + i; for k in [q, q + ways + 2, q + 1, q, q + ways + 1, q + ways + 2]: st.add_index(k)
	st.generate_normals(); return st.commit()

func _many(to: Node3D, count: int, m: ShaderMaterial) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2(1, 1); mm.mesh = q; mm.instance_count = count; var r := RandomNumberGenerator.new(); r.seed = 5
	for i in count: mm.set_instance_transform(i, Transform3D.IDENTITY); mm.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf(), r.randf()))
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = m; to.add_child(n); _quiet(n); return n

## The way the water takes: off the edge of a stair at walking pace, down in a curve, onto the next one, and off that. UV.y is the time it takes to get there.
func _cascade() -> Mesh:
	var rise := 2.45 / 11.0; var speed := .80; var drop := sqrt(rise / 4.905); var rows := [[Vector2(-3.62, 2.462), 0.0, .2, 0.0], [Vector2(-3.45, 2.464), .20, .2, 0.0]]; var t := .20
	for i in range(11, 0, -1):
		var z := -.705 - .235 * i; var y := rise * i + .014; t += (z - (rows[-1][0] as Vector2).x) / .85; rows.append([Vector2(z, y), t, .30, 0.0])
		for k in range(1, 6): var f := drop * k / 5.0; rows.append([Vector2(z + speed * f, y - 4.905 * f * f), t + f, .30 + .55 * pow(k / 5.0, 2.0), 0.0])
		t += drop; if i > 1: rows.append([Vector2(z + .188, y - rise + .020), t + .03, 1.0, 1.0]); rows.append([Vector2(z + .214, y - rise + .012), t + .06, .75, .4])
	var n := 22; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in rows: for i in n + 1: var x := lerpf(-.585, .285, i / float(n)); st.set_uv(Vector2(i / float(n), q[1])); st.set_uv2(Vector2(x, 0)); st.set_color(Color(q[3], 0, q[2])); st.add_vertex(Vector3(x, q[0].y, q[0].x))
	for j in rows.size() - 1: for i in n: var q := j * (n + 1) + i; for k in [q, q + 1, q + n + 2, q, q + n + 2, q + n + 1]: st.add_index(k)
	st.generate_normals(); st.generate_tangents(); return st.commit()
## Tongues of water: [where it comes in, half as wide, half as high, how fast compared to the others]
func _tubes(list: Array, round_: int, long: int) -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var o := 0
	for q: Array in list:
		for j in long + 1: for i in round_ + 1: st.set_uv(Vector2(i / float(round_), .74 * j / long)); st.set_uv2(Vector2(q[1], q[2])); st.set_color(Color(q[3] / 1.5, fposmod(o * .137, 1.0), q[4] if q.size() > 4 else 0.0)); st.set_normal(Vector3.UP); st.add_vertex(q[0])
		for j in long: for i in round_: var k := o + j * (round_ + 1) + i; for z in [k, k + 1, k + round_ + 2, k, k + round_ + 2, k + round_ + 1]: st.add_index(z)
		o += (long + 1) * (round_ + 1)
	return st.commit()
var _thin: GeometryInstance3D
## The water stands this high behind the window, and comes in through every hole that is under it.
func through(holes: PackedVector4Array, high: float) -> void:
	var each := PackedFloat32Array(); each.resize(12); var any := false
	for i in holes.size(): each[i] = smoothstep(.0, .13, high - holes[i].y) * float(holes[i].z > .004); any = any or each[i] > .01
	_thin.visible = any
	if any: _squirt.set_shader_parameter("holes", holes); _squirt.set_shader_parameter("each", each); _squirt.set_shader_parameter("now", now); _squirt.set_shader_parameter("bright", bright); _squirt.set_shader_parameter("level", level if puddle > 5.0 else 0.0)
## The first of it sets off now.
func begin(what: String) -> void: _since[what] = now

func set_level(v: float) -> void: level = v
## How far the water has fallen away here because a wall next to it has gone, 0 to 1. The same curve as in the shader.
func _open(q: Vector2) -> Vector4:
	var s := Vector4(1.85 - q.x, q.y + 3.70, q.x + 2.40, 1.50 - q.y); var f := Vector4.ZERO; for i in 4: if burst[i] > .001: f[i] = pow(clampf(1.0 - s[i] / (.35 + 2.1 * burst[i]), 0.0, 1.0), 2.0)
	return f
## The same waves as in the shader.
func height(q: Vector2) -> float:
	var y := _waves(q); if burst == Vector4.ZERO: return y
	var f := _open(q); return lerpf(y, -.23, 1.0 - (1.0 - f.x) * (1.0 - f.y) * (1.0 - f.z) * (1.0 - f.w))
func _waves(q: Vector2) -> float: return level + chop * clampf(level / .14, 0.0, 1.0) * (.030 * sin(q.y * 3.1 - now * 3.3 + q.x * 1.3) + .022 * sin(q.x * 4.3 + now * 3.9 + q.y * 1.1) + .012 * sin(q.y * 7.7 + now * 6.1 - q.x * 4.7)) + .0025 * sin(q.x * 5.0 + now * 1.1) * sin(q.y * 4.0 - now * .9)
func ring(q: Vector2, power: float) -> void: _rings[_next] = Vector4(q.x, q.y, power, now); _next = (_next + 1) % 4

## Puts something else on the water, the radio for one.
func float_it(n: Node3D, q: Vector2, wide: float, yaw: float, stay := true) -> Dictionary: var f := {"node": n, "at": q, "v": Vector2.ZERO, "yaw": yaw, "spin": 0.0, "rest": n.global_position.y, "tilt": Vector2.ZERO, "up": false, "home": q if stay else null, "fly": -1.0}; _shape(f, Vector2(wide, wide * .5), Vector2.ZERO); floats.append(f); return f
## Something else comes in: from up there, through the air, and into the water.
func drop_in(id: String, q: Vector2, from := Vector3.INF, yaw := 0.0) -> void:
	for f in floats: if f.node == house.parts["f_" + id]: f.at = q; f.yaw = yaw; f.see = q; f.see_yaw = yaw; f.y = level; f.push = [Vector2.ZERO, Vector2.ZERO]; f.twist = [0.0, 0.0]; f.touch = 0.0; f.node.visible = true; f.up = true; if from != Vector3.INF: f.drop = 0.0; f.from = from

## What it is like to bump into: a box, whichever way it lies. It feels round its own edge with a row of points.
const EDGE := .02
func _shape(f: Dictionary, half: Vector2, mid: Vector2) -> void:
	f.half = half; f.mid = mid; f.far = half.length(); f.heavy = maxf(half.length_squared() / 3.0, .010); var e := (half - Vector2.ONE * EDGE).max(Vector2.ONE * .005); var row := PackedVector2Array()
	var nx := clampi(ceili(e.x * 2.0 / .26), 1, 5); var ny := clampi(ceili(e.y * 2.0 / .26), 1, 5)
	for i in nx + 1: var x := lerpf(-e.x, e.x, i / float(nx)); row.append(mid + Vector2(x, -e.y)); row.append(mid + Vector2(x, e.y))
	for i in range(1, ny): var y := lerpf(-e.y, e.y, i / float(ny)); row.append(mid + Vector2(-e.x, y)); row.append(mid + Vector2(e.x, y))
	f.row = row
## From a point to the side of such a box: which way out, and how far. Below 0: that far inside it.
func _side(f: Dictionary, c: Vector2) -> Vector3:
	var l := _turned(c - (f.at as Vector2), -float(f.yaw)) - (f.mid as Vector2); var q := l.abs() - (f.half as Vector2); var s := Vector2(1.0 if l.x >= 0.0 else -1.0, 1.0 if l.y >= 0.0 else -1.0); var n: Vector2; var d: float
	if q.x > 0.0 and q.y > 0.0: d = q.length(); n = q / maxf(d, .0001) * s
	elif q.x > q.y: d = q.x; n = Vector2(s.x, 0)
	else: d = q.y; n = Vector2(0, s.y)
	n = _turned(n, f.yaw); return Vector3(n.x, n.y, d)
static func _turned(v: Vector2, yaw: float) -> Vector2: return Vector2(v.x * cos(yaw) + v.y * sin(yaw), -v.x * sin(yaw) + v.y * cos(yaw))
func _points(f: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array(); for o: Vector2 in f.row: out.append(_turned(o, f.yaw))
	return out
func _gap(q: Vector2) -> float: var x := clampi(int((q.x + 2.40) * 20.0), 0, 84); var y := clampi(int((q.y + 3.70) * 20.0), 0, 103); var d := _solid.get_pixel(x, y).r; return d - (Vector2(maxf(maxf(-2.40 - q.x, q.x - 1.85), 0.0), maxf(maxf(-3.70 - q.y, q.y - 1.50), 0.0)).length())
func _away(q: Vector2) -> Vector2: var d := Vector2(_gap(q + Vector2(.05, 0)) - _gap(q - Vector2(.05, 0)), _gap(q + Vector2(0, .05)) - _gap(q - Vector2(0, .05))); return d.normalized() if d.length() > .001 else Vector2(0, 1)
func _clear(f: Dictionary) -> Vector2:
	var q: Vector2 = f.at; for o in _points(f): var g := _gap(q + o); if g < EDGE: q += _away(q + o) * minf(EDGE - g, .05)
	return q

func update(dt: float, hands: Array[Hand], held: Array, eye: Vector3) -> void:
	now += dt; var you := Vector2(eye.x, eye.z); _you_v = _you_v.lerp((you - _you) / maxf(dt, .001), 1.0 - exp(-dt * 12.0)).limit_length(1.5); _you = you if eye.y < level + 1.75 else Vector2(99, 99); visible = true; plane.visible = puddle > .02; _sink.visible = level < .12; top.set_shader_parameter("now", now); top.set_shader_parameter("level", level); top.set_shader_parameter("chop", chop); top.set_shader_parameter("puddle", puddle); top.set_shader_parameter("well", well); for m in _walls: m.set_shader_parameter("seep", seep)
	top.set_shader_parameter("shiver", shiver); top.set_shader_parameter("suck", suck); top.set_shader_parameter("burst", burst)
	var foot := Vector2(STAIR.x, -.98 - .235 * clampf(level / (2.45 / 11.0), 0.0, 9.0) + .10); var fell := sqrt(maxf(1.80 - level, .05) / 4.905); var land := 3.0 * (.35 + .65 * jet) * .667 * fell; top.set_shader_parameter("pours", [Vector4(foot.x, foot.y + .08, .34, stairs * float(now - _since.stairs > 2.8)), Vector4(1.90 - land, PANE.z, .34, jet * float(now - _since.jet > fell))]); top.set_shader_parameter("surge", surge)
	for i in 2:
		var h := hands[i]; if not h.seen: _palm[i] = Vector3(0, 99, 0); continue
		var q := h.palm(); _palm_v[i] = (_palm_v[i] as Vector2).lerp(Vector2(q.x - _palm[i].x, q.z - _palm[i].z) / maxf(dt, .001), 1.0 - exp(-dt * 20.0)).limit_length(3.0); _palm[i] = q; var w := height(Vector2(q.x, q.z)); var under := q.y < w and puddle > 5.0 and h.pinned == null
		if under != _wet[i]: _wet[i] = under; ring(Vector2(q.x, q.z), 1.0 + minf(h.speed, 2.0)); Snd.play(("st_slosh%d" % (randi() % 5)) if h.speed > .9 else ("st_dip%d" % (randi() % 4)), Vector3(q.x, w, q.z), -8.0 + minf(h.speed, 2.0) * 3.0, "World", .7, randf_range(.9, 1.1)); h.buzz(.25, .05)
		elif absf(q.y - w) < .06 and h.speed > .35 and now - _rings[(_next + 3) % 4].w > .22 and puddle > 5.0: ring(Vector2(q.x, q.z), minf(h.speed, 1.5) * .8)
	top.set_shader_parameter("rings", _rings)
	var y := maxf(level, .0); var n := 0
	for m in [_down, _jet, _leak]: var id: String = ["stairs", "jet", "leaks"][n]; n += 1; m.set_shader_parameter("now", now); m.set_shader_parameter("bright", bright); m.set_shader_parameter("door", door); m.set_shader_parameter("level", level if puddle > 5.0 else 0.0); m.set_shader_parameter("amount", get(id)); m.set_shader_parameter("front", (now - _since[id]) * (1.32 if id == "stairs" else 1.0))
	spray.set_shader_parameter("now", now); spray.set_shader_parameter("at", [Vector4(foot.x, y + .02, foot.y + .08, .38), Vector4(1.90 - land, maxf(y, .02), PANE.z, .30), Vector4(1.02, y + .01, StormHouse.WALL + .06 + .56 * sqrt(clampf((1.60 - y) / 1.60, .02, 1.0)), .35) if leaks > .01 else Vector4(DRAIN.x, y + .03, DRAIN.z, .05), Vector4(-.15, 0, 0, (now - _since.stairs) * 1.1), Vector4(1.86, 1.80, PANE.z, .40)])
	spray.set_shader_parameter("how", [Vector4(stairs * float(now - _since.stairs > 2.8), 1.7, .9, .012), Vector4(jet * float(now - _since.jet > fell), 2.6, 1.3, .015), Vector4(leaks * .7, 1.1, .7, .008) if leaks > .01 else Vector4(well * .30, 1.0, .22, .006), Vector4(stairs, 0, 0, .011), Vector4(jet, 3.0 * (.35 + .65 * jet) * .667, 0, .013)]); _drops.visible = stairs + jet + leaks + well > .01; _cloud.visible = stairs + jet > .01; spray.set_shader_parameter("bright", .10 + bright)
	mist.set_shader_parameter("now", now); mist.set_shader_parameter("at", [Vector4(foot.x, y, foot.y + .10, stairs * float(now - _since.stairs > 2.8)), Vector4(1.90 - land, y, PANE.z, jet * float(now - _since.jet > fell))]); mist.set_shader_parameter("tone", Vector3(.10, .095, .080) * (1.9 + 3.0 * bright) + door * .035)
	_drift(dt, held, foot, hands)

## Everything that floats has a shape, and nothing goes through anything: not through the stairs, not through each other, and not through you. What touches leans on each other like two boats with fenders: the closer, the harder, and never with a kick, or it all begins to shiver.
const SOFT := 13.0                       # how fast two things that float come apart, per second. Nothing bounces
const FIRM := 34.0                       # the same for your hands and for you
func _drift(dt: float, held: Array, foot: Vector2, hands: Array[Hand]) -> void:
	_knock -= dt; _bump -= dt; var pts := []; var live := []; var lying := []; body = lerpf(.20, .25, smoothstep(1.0, 1.35, level)); _soft = minf(SOFT, .21 / dt); _firm = minf(FIRM, .45 / dt)          # at a low picture rate it has to be softer, or it would overshoot
	for i in floats.size():
		var f: Dictionary = floats[i]; pts.append(null); if f.node in held or not f.node.visible: continue
		if f.fly >= 0.0: _fly(f, dt); continue
		if f.has("drop"): _drop(f, dt); continue
		var q: Vector2 = f.at; var w := height(q); var rest: float = f.rest
		if not (w > rest or f.up):
			if not f.has("home"): f.node.global_transform = Transform3D(Basis(Vector3.UP, f.yaw), Vector3(q.x, rest, q.y)); lying.append(i); pts[i] = _points(f)
			continue
		if not f.up: f.up = true; ring(q, .8)
		if not f.has("push"): f.push = [Vector2.ZERO, Vector2.ZERO]; f.twist = [0.0, 0.0]; f.see = q; f.see_yaw = f.yaw; f.y = maxf(w, rest); f.touch = 0.0
		if f.has("home"): f.draft = lerpf(f.get("draft", 0.0), .030, 1.0 - exp(-dt * .7))
		pts[i] = _points(f); live.append(i)
	# who touches whom. Every pair and every wall is looked at in every second frame, which is enough and has to be cheap, and what it pushed with holds until it is looked at again
	_tick += 1; var turn := _tick & 1; var where := PackedVector2Array(); var far := PackedFloat32Array(); where.resize(floats.size()); far.resize(floats.size())
	for i: int in live: where[i] = floats[i].at; far[i] = floats[i].far + EDGE; floats[i].push[turn] = Vector2.ZERO; floats[i].twist[turn] = 0.0; floats[i].out = Vector2.ZERO
	for i: int in lying: where[i] = floats[i].at; far[i] = floats[i].far + EDGE
	for i: int in live: for j: int in lying: if ((i + j + _tick) & 1) == 0 and where[i].distance_to(where[j]) < far[i] + far[j]: _meet(i, j, far, pts, turn, 1.0)
	for a in live.size():
		var i: int = live[a]; var q := where[i]; var fi := far[i]
		for b in range(a + 1, live.size()):
			var j: int = live[b]; if (i + j + _tick) & 1: continue
			var reach := fi + far[j]; if q.distance_squared_to(where[j]) > reach * reach: continue
			_meet(i, j, far, pts, turn, .5)
	for i: int in live:
		var f: Dictionary = floats[i]; var q: Vector2 = f.at; var v: Vector2 = f.v; var spin: float = f.spin
		var flow := Vector2(sin(q.y * 2.1 + now * .23 + i), cos(q.x * 1.9 - now * .19 + i * 2.0)) * (.025 + .16 * chop); var push := q - foot; flow += push.normalized() * stairs * .55 * exp(-push.length() * .9); push = q - Vector2(1.90 - 1.1, PANE.z); flow += push.normalized() * jet * .6 * exp(-push.length() * 1.0); flow += (Vector2(-q.y - .9, q.x) * .5 - (q - Vector2(0, -.9)) * .15) * suck
		if crowd > 0.0 and not f.has("home") and _you.x < 50.0: var to := _you - q; flow += to.normalized() * smoothstep(0.0, .5, to.length() - body - minf(f.half.x, f.half.y) - .04) * (.26 + .10 * sin(now * .7 + i * 1.7)) * crowd
		if f.get("home") != null: flow += ((f.home as Vector2) - q) * .8
		var open := Vector4.ZERO
		if burst != Vector4.ZERO:          # out with the water, over the edge, and there the wind has it
			open = _open(q); flow += Vector2(open.x - open.z, open.w - open.y) * 3.2; if q.x > 2.15 or q.x < -2.7 or q.y < -4.0 or q.y > 1.8: f.fly = 0.0; f.y = w0(f); continue
		if (i + _tick) & 1 and open.length_squared() < .01:
			var sum := Vector2.ZERO; var turning := 0.0; var n := 0
			for o: Vector2 in pts[i]:
				var c := q + o; var g := _gap(c); if g >= EDGE: continue
				var way := _away(c); var k := _against(f, o, way, EDGE - g, Vector2.ZERO, _soft * 1.3); sum += way * k.x; turning += k.y; n += 1; if g < 0.0: f.out = (f.out as Vector2) + way * -g
			if n > 0: f.push[turn] = (f.push[turn] as Vector2) + sum / n; f.twist[turn] += turning / n; f.out = (f.out as Vector2) / n
		var all: Vector2 = f.push[0] + f.push[1]; var round_: float = f.twist[0] + f.twist[1]; var by := -1; var hit := 0.0
		for k in 2:
			var palm: Vector3 = _palm[k]; if palm.y > level + .16 or palm.y < level - .30 or hands[k].pinned != null: continue
			var c := Vector2(palm.x, palm.z); var s := _side(f, c); if s.z < .055: var way := -Vector2(s.x, s.y); var g := _against(f, c - q, way, .055 - s.z, _palm_v[k], _firm); all += way * g.x; round_ += g.y; by = k; hit = maxf(hit, g.z); if s.z < .02: f.out = (f.out as Vector2) + way * (.02 - s.z)
		# the post and the cord on it are thin enough to be inside something without touching any side of it
		if level < 2.0: var s := _side(f, POLE); if s.z < .12: var way := -Vector2(s.x, s.y); var g := _against(f, POLE + way * s.z - q, way, .12 - s.z, Vector2.ZERO, _firm * .6); all += way * g.x; round_ += g.y; if s.z < .09: f.out = (f.out as Vector2) + way * (.09 - s.z)
		if _you.x < 50.0: var s := _side(f, _you); if s.z < body: var way := -Vector2(s.x, s.y); var g := _against(f, _you + way * s.z - q, way, body - s.z, _you_v, _firm * .6); all += way * g.x; round_ += g.y; by = 2; hit = maxf(hit, g.z); if s.z < body - .03: f.out = (f.out as Vector2) + way * (body - .03 - s.z)
		v += ((flow - v) * 1.1 + all.limit_length(30.0)) * dt; spin += ((v.x * .22 + sin(now * .3 + i) * .10 - spin) * 1.0 + clampf(round_, -40.0, 40.0)) * dt
		v = v.limit_length(1.6 if burst == Vector4.ZERO else 3.4); spin = clampf(spin, -2.5, 2.5); q += v * dt + (f.out as Vector2) * minf(dt * 12.0, .5); f.at = q; f.v = v; f.spin = spin; f.yaw += spin * dt
		# a knock is when something arrives, not that it is there
		var fresh: bool = f.touch <= 0.0; f.touch = .35 if by >= 0 else f.touch - dt
		if by >= 0 and hit > .07 and fresh and _bump <= 0.0:
			_bump = .35; ring(q.lerp(_you, .5) if by == 2 else q, .5 + hit); f.tilt = (f.tilt as Vector2) + v.normalized() * minf(hit, .8) * .10; Snd.play("st_knock%d" % (randi() % 3), Vector3(q.x, level, q.y), -13.0 + 12.0 * minf(hit * 1.6, 1.0), "World", .7, randf_range(.80, 1.1))
			for k in 2: if by == 2 or by == k: hands[k].buzz(clampf(.18 + hit * .8, 0.0, .8) * (.6 if by == 2 else 1.0), .07)
		# how it lies: on the water under all of it, not under its middle, and as heavy as it is
		var e := maxf(.10, maxf(f.half.x, f.half.y) * .7); var a := height(q + Vector2(e, 0)); var b := height(q - Vector2(e, 0)); var c := height(q + Vector2(0, e)); var d := height(q - Vector2(0, e)); var heavy_ := 1.0 - exp(-dt * lerpf(7.0, 3.0, clampf(e / .5, 0.0, 1.0)))
		f.tilt = (f.tilt as Vector2).lerp(Vector2(a - b, c - d) / (2.0 * e) * .8 + Vector2(sin(now * 1.3 + i), cos(now * 1.1 + i)) * .025, heavy_); f.y = lerpf(f.y, (a + b + c + d) * .25 - float(f.get("draft", 0.0)) + .006 * sin(now * 1.7 + i), 1.0 - exp(-dt * 9.0)); f.see = (f.see as Vector2).lerp(q, 1.0 - exp(-dt * 16.0)); f.see_yaw = lerpf(f.see_yaw, f.yaw, 1.0 - exp(-dt * 12.0)); _lay(f, f.y)
const POLE := Vector2(-.40, -.44)
var _bump := 0.0
var _tick := 0
var _soft := SOFT
var _firm := FIRM
## How hard something pushes at this place of it: x how much faster it gets that way in a second, y how much faster it turns, z how fast the two of them came together. It only ever pushes, and it stops pushing once they part.
func _against(f: Dictionary, o: Vector2, n: Vector2, deep: float, other: Vector2, firm: float) -> Vector3:
	var arm := o.y * n.x - o.x * n.y; var heavy: float = f.heavy; var close := ((f.v as Vector2) + Vector2(o.y, -o.x) * float(f.spin) - other).dot(n); var a := maxf(firm * firm * deep - 2.0 * firm * close, 0.0) / (1.0 + arm * arm / heavy); return Vector3(a, arm / heavy * a, maxf(-close, 0.0))
## Two of them. The edge of each in the sides of the other, and both feel it.
func _meet(i: int, j: int, far: PackedFloat32Array, pts: Array, turn: int, share: float) -> void:
	var f: Dictionary = floats[i]; var g: Dictionary = floats[j]; var both := j < pts.size() and g.has("push") and share < 1.0; var a := Vector2.ZERO; var b := Vector2.ZERO; var ta := 0.0; var tb := 0.0; var n := 0; var deep := Vector2.ZERO; var fast := 0.0
	for k in 2:
		var me: Dictionary = f if k == 0 else g; var it: Dictionary = g if k == 0 else f; var at: Vector2 = me.at; var to: Vector2 = it.at; var near := far[j if k == 0 else i]; near *= near
		for o: Vector2 in pts[i if k == 0 else j]:
			var c := at + o; if c.distance_squared_to(to) > near: continue
			var s := _side(it, c); if s.z >= EDGE: continue
			var way := Vector2(s.x, s.y); var x := _against(me, o, way, EDGE - s.z, Vector2.ZERO if share >= 1.0 else it.v, _soft); var y := _against(it, c - to, -way, EDGE - s.z, me.v, _soft); n += 1; fast = maxf(fast, x.z); if s.z < 0.0: deep += way * -s.z * (1.0 if k == 0 else -1.0)
			if k == 0: a += way * x.x; ta += x.y; b -= way * y.x; tb += y.y
			else: b += way * x.x; tb += x.y; a -= way * y.x; ta += y.y
	if n == 0: return
	if fast > .06 and _you.x < 50.0 and _knock <= 0.0 and now - float(f.get("met", -9.0)) > .6: _knock = randf_range(.9, 2.6); Snd.play("st_knock%d" % (randi() % 3), Vector3(f.at.x, level, f.at.y), -16.0 + 12.0 * minf(fast * 2.0, 1.0), "World", 1.0, randf_range(.85, 1.15))
	f.met = now; f.push[turn] = (f.push[turn] as Vector2) + a / n * share; f.twist[turn] += ta / n * share; f.out = (f.get("out", Vector2.ZERO) as Vector2) + deep / n * share
	if both: g.push[turn] = (g.push[turn] as Vector2) + b / n * share; g.twist[turn] += tb / n * share; g.out = (g.get("out", Vector2.ZERO) as Vector2) - deep / n * share
func _lay(f: Dictionary, y: float) -> void:
	var b := Basis(Vector3(0, 0, 1), f.tilt.x) * Basis(Vector3(1, 0, 0), -f.tilt.y) * Basis(Vector3.UP, f.get("see_yaw", f.yaw)); if f.node.has_meta("size"): b = b.scaled(Vector3.ONE * float(f.node.get_meta("size")))
	var at: Vector2 = f.get("see", f.at); f.node.global_transform = Transform3D(b, Vector3(at.x, y, at.y))
func _drop(f: Dictionary, dt: float) -> void:
	f.drop += dt; var from: Vector3 = f.from; var y := height(f.at); var long := sqrt(maxf(from.y - y, .05) / 4.905); var u: float = f.drop / long
	if u >= 1.0: f.erase("drop"); f.see = f.at; f.y = y; f.v = (f.at - Vector2(from.x, from.z)) * .5 / long; f.tilt = Vector2(.35, .2); ring(f.at, 2.4); Snd.play("st_slosh%d" % (randi() % 5), Vector3(f.at.x, y, f.at.y), 2.0, "World", 1.2); return
	f.tilt = Vector2(.9, .5) * (1.0 - u) + Vector2(.35, .2) * u; f.see = Vector2(from.x, from.z).lerp(f.at, u); f.see_yaw = f.yaw; _lay(f, lerpf(from.y, y, u * u))

static func w0(f: Dictionary) -> float: return f.get("y", (f.node as Node3D).global_position.y)
func _fly(f: Dictionary, dt: float) -> void:
	f.fly += dt; var t: float = f.fly; var c := Vector2(0, -.9); var d: Vector2 = f.at - c; f.at = c + d.rotated(dt * (1.5 + t * 2.5)) * (1.0 - dt * .10); f.y = f.get("y", level) + dt * (t * t * 7.0 + .3); f.node.global_transform = Transform3D(Basis(Vector3(.6, .7, .3).normalized(), minf(t * 5.0, 8.0) * dt) * f.node.global_basis.orthonormalized(), Vector3(f.at.x, f.y, f.at.y)).scaled_local(Vector3.ONE * float(f.node.get_meta("size", 1.0)))
	if f.y > 9.0: f.node.visible = false
