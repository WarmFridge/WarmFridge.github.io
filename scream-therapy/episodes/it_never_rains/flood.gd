class_name Flood
extends Node3D
## The water in the basement, what it comes in through, and what floats on it.

const STAIR := Vector3(-.15, 0, -.86)
const PANE := Vector3(1.05, 0, -1.90)
const DRAIN := Vector3(.78, 0, -1.32)
const BODY := .20                        # half of you, across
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
var now := 0.0
var top: ShaderMaterial
var plane: MeshInstance3D
var spray: ShaderMaterial
var floats := []
var _down: ShaderMaterial
var _jet: ShaderMaterial
var _leak: ShaderMaterial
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
	for n: MeshInstance3D in house.cellar.get_children(): if n.has_meta("wall") and n.get_meta("wall") == "block": _walls.append(n.material_override)
	var pm := PlaneMesh.new(); pm.size = Vector2(4.26, 5.22); pm.center_offset = Vector3(-.275, 0, -1.10); pm.subdivide_width = 44; pm.subdivide_depth = 54; plane = _quiet(Build.mesh(self, pm, Vector3.ZERO, top)); _quiet(Build.mesh(plane, _dish(.30, 14, 36), Vector3.ZERO, top))
	_down = _shader("fall"); _quiet(Build.mesh(self, _cascade(), Vector3.ZERO, _down)); _jet = _shader("jet"); _quiet(Build.mesh(self, _tubes([[Vector3(1.90, 1.80, -1.90), .43, .17, 1.0]], 26, 30), Vector3.ZERO, _jet)); _jet.set_shader_parameter("hard", 3.0)
	_leak = _shader("jet"); _leak.set_shader_parameter("aim", Vector3(0, 0, 1)); _leak.set_shader_parameter("hard", 2.1); var w := StormHouse.WALL + .03
	_quiet(Build.mesh(self, _tubes([[Vector3(.755, 1.62, w), .040, .014, .8], [Vector3(.97, 1.40, w), .034, .012, 1.1], [Vector3(1.10, 1.18, w), .055, .016, .7], [Vector3(1.245, .96, w), .028, .016, 1.25], [Vector3(.685, 1.02, w), .026, .012, .6], [Vector3(1.42, 1.78, w), .044, .012, .95]], 10, 18), Vector3.ZERO, _leak))
	for m in [_down, _jet, _leak]: m.set_shader_parameter("sea", sea)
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
		for j in long + 1: for i in round_ + 1: st.set_uv(Vector2(i / float(round_), .74 * j / long)); st.set_uv2(Vector2(q[1], q[2])); st.set_color(Color(q[3] / 1.5, fposmod(o * .137, 1.0), 0)); st.set_normal(Vector3.UP); st.add_vertex(q[0])
		for j in long: for i in round_: var k := o + j * (round_ + 1) + i; for z in [k, k + 1, k + round_ + 2, k, k + round_ + 2, k + round_ + 1]: st.add_index(z)
		o += (long + 1) * (round_ + 1)
	return st.commit()
## The first of it sets off now.
func begin(what: String) -> void: _since[what] = now

func set_level(v: float) -> void: level = v
## The same waves as in the shader.
func height(q: Vector2) -> float: return level + chop * clampf(level / .14, 0.0, 1.0) * (.030 * sin(q.y * 3.1 - now * 3.3 + q.x * 1.3) + .022 * sin(q.x * 4.3 + now * 3.9 + q.y * 1.1) + .012 * sin(q.y * 7.7 + now * 6.1 - q.x * 4.7)) + .0025 * sin(q.x * 5.0 + now * 1.1) * sin(q.y * 4.0 - now * .9)
func ring(q: Vector2, power: float) -> void: _rings[_next] = Vector4(q.x, q.y, power, now); _next = (_next + 1) % 4

## Puts something else on the water, the radio for one.
func float_it(n: Node3D, q: Vector2, wide: float, yaw: float, stay := true) -> Dictionary: var f := {"node": n, "at": q, "v": Vector2.ZERO, "yaw": yaw, "spin": 0.0, "rest": -9.0, "tilt": Vector2.ZERO, "up": true, "home": q if stay else null, "fly": -1.0}; _shape(f, Vector2(wide, wide * .5), Vector2.ZERO); floats.append(f); return f
## Something else comes in: from up there, through the air, and into the water.
func drop_in(id: String, q: Vector2, from := Vector3.INF, yaw := 0.0) -> void:
	for f in floats: if f.node == house.parts["f_" + id]: f.at = q; f.yaw = yaw; f.node.visible = true; f.up = true; if from != Vector3.INF: f.drop = 0.0; f.from = from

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
	now += dt; var you := Vector2(eye.x, eye.z); _you_v = _you_v.lerp((you - _you) / maxf(dt, .001), 1.0 - exp(-dt * 12.0)).limit_length(1.5); _you = you if eye.y < level + 1.75 else Vector2(99, 99); visible = true; plane.visible = puddle > .02; top.set_shader_parameter("now", now); top.set_shader_parameter("level", level); top.set_shader_parameter("chop", chop); top.set_shader_parameter("puddle", puddle); top.set_shader_parameter("well", well); for m in _walls: m.set_shader_parameter("seep", seep)
	top.set_shader_parameter("shiver", shiver); top.set_shader_parameter("suck", suck)
	var foot := Vector2(STAIR.x, -.98 - .235 * clampf(level / (2.45 / 11.0), 0.0, 9.0) + .10); var fell := sqrt(maxf(1.80 - level, .05) / 4.905); var land := 3.0 * (.35 + .65 * jet) * .667 * fell; top.set_shader_parameter("pours", [Vector4(foot.x, foot.y + .08, .34, stairs * float(now - _since.stairs > 2.8)), Vector4(1.90 - land, PANE.z, .34, jet * float(now - _since.jet > fell))]); top.set_shader_parameter("surge", surge)
	for i in 2:
		var h := hands[i]; if not h.seen: _palm[i] = Vector3(0, 99, 0); continue
		var q := h.palm(); _palm_v[i] = (_palm_v[i] as Vector2).lerp(Vector2(q.x - _palm[i].x, q.z - _palm[i].z) / maxf(dt, .001), 1.0 - exp(-dt * 20.0)).limit_length(3.0); _palm[i] = q; var w := height(Vector2(q.x, q.z)); var under := q.y < w and puddle > 5.0 and h.pinned == null
		if under != _wet[i]: _wet[i] = under; ring(Vector2(q.x, q.z), 1.0 + minf(h.speed, 2.0)); Snd.play(("st_slosh%d" % (randi() % 5)) if h.speed > .9 else ("st_dip%d" % (randi() % 4)), Vector3(q.x, w, q.z), -8.0 + minf(h.speed, 2.0) * 3.0, "World", .7, randf_range(.9, 1.1)); h.buzz(.25, .05)
		elif absf(q.y - w) < .06 and h.speed > .35 and now - _rings[(_next + 3) % 4].w > .22 and puddle > 5.0: ring(Vector2(q.x, q.z), minf(h.speed, 1.5) * .8)
	top.set_shader_parameter("rings", _rings)
	var y := maxf(level, .0); var n := 0
	for m in [_down, _jet, _leak]: var id: String = ["stairs", "jet", "leaks"][n]; n += 1; m.set_shader_parameter("now", now); m.set_shader_parameter("bright", bright); m.set_shader_parameter("door", door); m.set_shader_parameter("level", level if puddle > 5.0 else 0.0); m.set_shader_parameter("amount", get(id)); m.set_shader_parameter("front", (now - _since[id]) * (1.32 if id == "stairs" else 1.0))
	spray.set_shader_parameter("now", now); spray.set_shader_parameter("at", [Vector4(foot.x, y + .02, foot.y + .08, .38), Vector4(1.90 - land, maxf(y, .02), PANE.z, .30), Vector4(1.02, y + .01, StormHouse.WALL + .62, .35) if leaks > .01 else Vector4(DRAIN.x, y + .03, DRAIN.z, .05), Vector4(-.15, 0, 0, (now - _since.stairs) * 1.1), Vector4(1.86, 1.80, PANE.z, .40)])
	spray.set_shader_parameter("how", [Vector4(stairs * float(now - _since.stairs > 2.8), 1.7, .9, .012), Vector4(jet * float(now - _since.jet > fell), 2.6, 1.3, .015), Vector4(leaks * .7, 1.1, .7, .008) if leaks > .01 else Vector4(well * .30, 1.0, .22, .006), Vector4(stairs, 0, 0, .011), Vector4(jet, 3.0 * (.35 + .65 * jet) * .667, 0, .013)]); _drops.visible = stairs + jet + leaks + well > .01; _cloud.visible = stairs + jet > .01; spray.set_shader_parameter("bright", .10 + bright)
	mist.set_shader_parameter("now", now); mist.set_shader_parameter("at", [Vector4(foot.x, y, foot.y + .10, stairs * float(now - _since.stairs > 2.8)), Vector4(1.90 - land, y, PANE.z, jet * float(now - _since.jet > fell))]); mist.set_shader_parameter("tone", Vector3(.10, .095, .080) * (1.9 + 3.0 * bright) + door * .035)
	_drift(dt, held, foot, hands)

## Everything that floats has a shape, and nothing goes through anything: not through the stairs, not through each other, and not through you.
func _drift(dt: float, held: Array, foot: Vector2, hands: Array[Hand]) -> void:
	_knock -= dt; _bump -= dt; var pts := []; var live := []; var lying := []
	for i in floats.size():
		var f: Dictionary = floats[i]; pts.append(null); if f.node in held or not f.node.visible: continue
		if f.fly >= 0.0: _fly(f, dt); continue
		if f.has("drop"): _drop(f, dt); continue
		var q: Vector2 = f.at; var w := height(q); var rest: float = f.rest; var afloat: bool = w > rest or f.up; if f.has("home") and f.home != null: afloat = f.get("on", false)
		if not afloat:
			if not f.has("home"): f.node.global_transform = Transform3D(Basis(Vector3.UP, f.yaw), Vector3(q.x, rest, q.y)); lying.append(i); pts[i] = _points(f)
			continue
		if not f.up: f.up = true; ring(q, .8)
		pts[i] = _points(f); live.append(i)
	# who touches whom. Every pair and every wall is looked at in every second frame: that is enough, and it has to be cheap
	_tick += 1; var where := PackedVector2Array(); var far := PackedFloat32Array(); where.resize(floats.size()); far.resize(floats.size()); var all := []; all.resize(floats.size())
	for i: int in live: where[i] = floats[i].at; far[i] = floats[i].far + EDGE; all[i] = []
	for i: int in lying: where[i] = floats[i].at; far[i] = floats[i].far + EDGE; all[i] = []
	for i: int in live: for j: int in lying: if ((i + j + _tick) & 1) == 0 and where[i].distance_to(where[j]) < far[i] + far[j]: _meet(i, j, where, far, pts, all); _meet(j, i, where, far, pts, all)
	for a in live.size():
		var i: int = live[a]; var q := where[i]; var fi := far[i]
		for b in range(a + 1, live.size()):
			var j: int = live[b]; if (i + j + _tick) & 1: continue
			var reach := fi + far[j]; if q.distance_squared_to(where[j]) > reach * reach: continue
			_meet(i, j, where, far, pts, all); _meet(j, i, where, far, pts, all)
	for i: int in live:
		var f: Dictionary = floats[i]; var q: Vector2 = f.at; var v: Vector2 = f.v; var spin: float = f.spin; var heavy: float = f.heavy
		var flow := Vector2(sin(q.y * 2.1 + now * .23 + i), cos(q.x * 1.9 - now * .19 + i * 2.0)) * (.025 + .16 * chop); var push := q - foot; flow += push.normalized() * stairs * .55 * exp(-push.length() * .9); push = q - Vector2(1.90 - 1.1, PANE.z); flow += push.normalized() * jet * .6 * exp(-push.length() * 1.0); flow += (Vector2(-q.y - .9, q.x) * .5 - (q - Vector2(0, -.9)) * .15) * suck
		if crowd > 0.0 and not f.has("home") and _you.x < 50.0: var to := _you - q; flow += to.normalized() * clampf(to.length() - BODY - minf(f.half.x, f.half.y), 0.0, .6) * (.42 + .16 * sin(now * .7 + i * 1.7)) * crowd
		if f.get("home") != null: flow += ((f.home as Vector2) - q) * .8
		v += (flow - v) * dt * 1.1; spin += (v.x * .5 + sin(now * .3 + i) * .12 - spin) * dt * .8; var hit := 0.0; var by := -1
		var hits: Array = all[i]
		if (i + _tick) & 1: for o: Vector2 in pts[i]: var c := q + o; var g := _gap(c); if g < EDGE: hits.append([_away(c), EDGE - g, Vector2.ZERO, 1.0, -1, o])
		for k in 2:
			var palm: Vector3 = _palm[k]; if palm.y > level + .16 or palm.y < level - .30 or hands[k].pinned != null: continue
			var c := Vector2(palm.x, palm.z); var s := _side(f, c); if s.z < .055: hits.append([-Vector2(s.x, s.y), .055 - s.z, _palm_v[k], .9, k, c - q])
		if _you.x < 50.0: var s := _side(f, _you); if s.z < BODY: hits.append([-Vector2(s.x, s.y), BODY - s.z, _you_v, 1.0, 2, _you - Vector2(s.x, s.y) * s.z - q])
		if not hits.is_empty():
			var share := 1.0 / sqrt(float(hits.size()))
			for z: Array in hits:
				var o: Vector2 = z[5]; var n: Vector2 = z[0]; var arm := o.y * n.x - o.x * n.y; var close := (v + Vector2(o.y, -o.x) * spin - (z[2] as Vector2)).dot(n); var much := minf(z[1], .12)
				q += n * much * minf(dt * (34.0 if z[4] >= 0 else 44.0), 1.0) * float(z[3]) * share; f.yaw += arm * much / (heavy + arm * arm) * minf(dt * 26.0, 1.0) * float(z[3]) * share
				if close < 0.0: var jolt: float = -1.2 * close / (1.0 + arm * arm / heavy) * z[3]; v += n * jolt; spin += arm / heavy * jolt; f.tilt = (f.tilt as Vector2) + n * clampf(-close, 0.0, .8) * .10; if -close > hit: hit = -close; by = z[4]
		v = v.limit_length(1.6); spin = clampf(spin, -2.5, 2.5); q += v * dt; f.at = q; f.v = v; f.spin = spin; f.yaw += spin * dt
		if by >= 0 and hit > .05 and _bump <= 0.0:
			_bump = .28; ring(q.lerp(_you, .5) if by == 2 else q, .5 + hit); Snd.play("st_knock%d" % (randi() % 3), Vector3(q.x, level, q.y), -13.0 + 12.0 * minf(hit * 1.6, 1.0), "World", .7, randf_range(.80, 1.1))
			for k in 2: if by == 2 or by == k: hands[k].buzz(clampf(.18 + hit * .8, 0.0, .8) * (.6 if by == 2 else 1.0), .07)
		elif hit > .07 and _knock <= 0.0 and _you.x < 50.0: _knock = randf_range(.9, 2.6); Snd.play("st_knock%d" % (randi() % 3), Vector3(q.x, level, q.y), -16.0 + 12.0 * minf(hit * 2.0, 1.0), "World", 1.0, randf_range(.85, 1.15))
		var e := maxf(.10, maxf(f.half.x, f.half.y) * .6); var tilt := Vector2(height(q + Vector2(e, 0)) - height(q - Vector2(e, 0)), height(q + Vector2(0, e)) - height(q - Vector2(0, e))) / (2.0 * e); f.tilt = (f.tilt as Vector2).lerp(tilt * .8 + Vector2(sin(now * 1.3 + i), cos(now * 1.1 + i)) * .03, 1.0 - exp(-dt * 3.0)); _lay(f, height(q) + .006 * sin(now * 1.7 + i))
var _bump := 0.0
var _tick := 0
## The edge of one in the sides of another. Each of them hears of it: [which way it is pushed, how far it is in, how fast the other goes, how much of it this one takes, who, where from its own middle]
func _meet(i: int, j: int, where: PackedVector2Array, far: PackedFloat32Array, pts: Array, all: Array) -> void:
	var at := where[i]; var to := where[j]; var near := far[j] * far[j]; var f: Dictionary = floats[j]
	for o: Vector2 in pts[i]:
		var c := at + o; if c.distance_squared_to(to) > near: continue
		var s := _side(f, c); if s.z >= EDGE: continue
		var n := Vector2(s.x, s.y); all[i].append([n, EDGE - s.z, f.v, .5, -1, o]); all[j].append([-n, EDGE - s.z, floats[i].v, .5, -1, c - to])
func _lay(f: Dictionary, y: float) -> void:
	var b := Basis(Vector3(0, 0, 1), f.tilt.x) * Basis(Vector3(1, 0, 0), -f.tilt.y) * Basis(Vector3.UP, f.yaw); if f.node.has_meta("size"): b = b.scaled(Vector3.ONE * float(f.node.get_meta("size")))
	f.node.global_transform = Transform3D(b, Vector3(f.at.x, y, f.at.y))
func _drop(f: Dictionary, dt: float) -> void:
	f.drop += dt; var from: Vector3 = f.from; var y := height(f.at); var long := sqrt(maxf(from.y - y, .05) / 4.905); var u: float = f.drop / long
	if u >= 1.0: f.erase("drop"); f.v = (f.at - Vector2(from.x, from.z)) * .5 / long; f.tilt = Vector2(.35, .2); ring(f.at, 2.4); Snd.play("st_slosh%d" % (randi() % 5), Vector3(f.at.x, y, f.at.y), 2.0, "World", 1.2); return
	f.tilt = Vector2(.9, .5) * (1.0 - u) + Vector2(.35, .2) * u; var at: Vector2 = f.at; f.at = Vector2(from.x, from.z).lerp(at, u); _lay(f, lerpf(from.y, y, u * u)); f.at = at

func _fly(f: Dictionary, dt: float) -> void:
	f.fly += dt; var t: float = f.fly; var c := Vector2(0, -.9); var d: Vector2 = f.at - c; f.at = c + d.rotated(dt * (1.5 + t * 2.5)) * (1.0 - dt * .10); f.y = f.get("y", level) + dt * (t * t * 7.0 + .3); f.node.global_transform = Transform3D(Basis(Vector3(.6, .7, .3).normalized(), t * t * 2.2) * f.node.global_basis.orthonormalized().slerp(f.node.global_basis.orthonormalized(), 1.0), Vector3(f.at.x, f.y, f.at.y))
	if f.y > 9.0: f.node.visible = false
