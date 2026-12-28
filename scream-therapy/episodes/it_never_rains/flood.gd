class_name Flood
extends Node3D
## The water in the basement, what it comes in through, and what floats on it.

const STAIR := Vector3(-.15, 0, -.86)
const PANE := Vector3(1.05, 0, -1.90)
var house: StormHouse
var level := -.05
var chop := 0.0
var puddle := 0.0
var shiver := 0.0
var suck := 0.0
var stairs := 0.0                        # how much comes down the stairs, 0 to 1
var front := 0.0                         # and how far it has got
var jet := 0.0                           # through the window
var leaks := 0.0                         # through the wall
var bright := 0.0
var now := 0.0
var top: ShaderMaterial
var plane: MeshInstance3D
var spray: ShaderMaterial
var floats := []
var _down: ShaderMaterial
var _jet: ShaderMaterial
var _leak: ShaderMaterial
var _rings := [Vector4(0, 0, 0, -99), Vector4(0, 0, 0, -99), Vector4(0, 0, 0, -99), Vector4(0, 0, 0, -99)]
var _next := 0
var _wet := [false, false]
var _knock := 0.0
var _drops: MultiMeshInstance3D

static func _shader(id: String) -> ShaderMaterial: var q := ShaderMaterial.new(); q.shader = load("res://episodes/it_never_rains/%s.gdshader" % id); return q
func _quiet(m: GeometryInstance3D) -> GeometryInstance3D: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.custom_aabb = AABB(Vector3(-4, -1, -5), Vector3(8, 10, 8)); return m

func setup(h: StormHouse) -> void:
	house = h; var sea := load("res://art/sea.png"); top = _shader("flood"); top.set_shader_parameter("sea", sea); top.set_shader_parameter("cloud", load("res://art/cloud.png")); house.skies.append(top)
	var pm := PlaneMesh.new(); pm.size = Vector2(4.26, 5.22); pm.center_offset = Vector3(-.275, 0, -1.10); pm.subdivide_width = 44; pm.subdivide_depth = 54; plane = _quiet(Build.mesh(self, pm, Vector3.ZERO, top))
	_down = _shader("fall"); _down.set_shader_parameter("sea", sea); _down.set_shader_parameter("speed", 2.4); _quiet(Build.mesh(self, _steps(), Vector3.ZERO, _down))
	_jet = _shader("fall"); _jet.set_shader_parameter("sea", sea); _jet.set_shader_parameter("speed", 3.4); _quiet(Build.mesh(self, _sheets([[1.72, -1.50, -2.30, .72], [1.84, -1.53, -2.27, .92], [1.95, -1.50, -2.30, 1.12]], 1.83, false), Vector3.ZERO, _jet))
	_leak = _shader("fall"); _leak.set_shader_parameter("sea", sea); _leak.set_shader_parameter("speed", 3.0); _leak.set_shader_parameter("aim", Vector3(0, 0, 1)); _quiet(Build.mesh(self, _sheets([[1.62, .72, .79, .8], [1.40, .94, 1.00, 1.1], [1.18, 1.05, 1.15, .7], [.96, 1.22, 1.27, 1.2], [1.02, .66, .71, .6], [1.78, 1.38, 1.46, .9]], StormHouse.WALL + .03, true), Vector3.ZERO, _leak))
	spray = _shader("spray"); _drops = _many(self, 260, spray)
	var all: Node3D = load("res://art/storm_adrift.glb").instantiate(); var m := house._mat("storm_adrift")
	for q in [["ball", 1.32, -.72, .30], ["plank0", -1.55, .62, .5], ["plank1", -1.95, -.30, 1.9], ["basket", 1.30, .42, .4], ["jug", -1.42, -1.05, .9], ["tin", -1.62, -.58, .2], ["carton", -1.98, .42, .3], ["chair", -1.20, -2.95, 2.2], ["sheet", .92, -2.62, .6], ["limb", 0, 0, 0], ["picture", 0, 0, 0]]:
		var n := house._take(all, q[0], m, self, "f_" + q[0]); var box: AABB = n.mesh.get_aabb(); var f := {"node": n, "at": Vector2(q[1], q[2]), "v": Vector2.ZERO, "yaw": q[3], "spin": 0.0, "rest": -box.position.y + .002, "wide": clampf(maxf(box.size.x, box.size.z) * .42, .08, .42), "tilt": Vector2.ZERO, "up": false, "fly": -1.0}
		n.set_meta("box", box); if q[0] in ["limb", "picture"]: f.rest = -9.0; n.visible = false
		floats.append(f)
	house._take(all, "stake", m, self, "f_stake"); house.parts.page = all.find_child("page", true, false).mesh; all.free(); set_level(-.05)

func _many(to: Node3D, count: int, m: ShaderMaterial) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2(1, 1); mm.mesh = q; mm.instance_count = count; var r := RandomNumberGenerator.new(); r.seed = 5
	for i in count: mm.set_instance_transform(i, Transform3D.IDENTITY); mm.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf(), r.randf()))
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = m; to.add_child(n); _quiet(n); return n

func _steps() -> Mesh:
	var rise := 2.45 / 11.0; var pts := [[2.47, -3.62, .2], [2.47, -3.40, .2]]
	for i in range(10, 0, -1):
		var y := i * rise; var z0 := -.98 - i * .235; var out := z0 + .235 + .040; pts.append_array([[y + rise * .55, z0 + .062, .5], [y + .030, z0 + .085, 1.0], [y + .014, z0 + .150, .6], [y + .012, out - .012, .2]])
	pts.append_array([[.12, -.90, .6], [.0, -.86, 1.0]]); return _strip(pts.map(func(q): return [Vector3(0, q[0], q[1]), q[2]]), 14, -.575, .275)
func _strip(rows: Array, n: int, x0: float, x1: float) -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var s := 0.0
	for j in rows.size():
		if j > 0: s += (rows[j][0] as Vector3).distance_to(rows[j - 1][0])
		for i in n + 1: var x := lerpf(x0, x1, i / float(n)); st.set_uv(Vector2(i / float(n), s)); st.set_uv2(Vector2(x, s)); st.set_color(Color(1, 0, rows[j][1])); st.add_vertex((rows[j][0] as Vector3) + Vector3(x, .006 * sin(x * 31.0 + j * 1.7), .010 * sin(x * 17.0 + j)))
	for j in rows.size() - 1: for i in n: var q := j * (n + 1) + i; for k in [q, q + 1, q + n + 2, q, q + n + 2, q + n + 1]: st.add_index(k)
	st.generate_normals(); st.generate_tangents(); return st.commit()
## Sheets of water that leave a wall at some height: [height, from, to, how fast compared to the others].
func _sheets(list: Array, wall: float, front_wall: bool) -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var o := 0
	for q: Array in list:
		var n := maxi(int(absf(q[2] - q[1]) / .09), 2)
		for j in 17:
			for i in n + 1:
				var u := i / float(n); var side := lerpf(q[1], q[2], u); var t := j / 16.0 * .66; st.set_uv(Vector2(u, t)); st.set_uv2(Vector2(side + q[0], t)); st.set_color(Color(q[3], 1.0, .7)); st.set_normal(Vector3(0, .7, .7) if front_wall else Vector3(-.7, .7, 0)); st.set_tangent(Plane(1, 0, 0, 1) if front_wall else Plane(0, 0, 1, 1)); st.add_vertex(Vector3(side, q[0], wall) if front_wall else Vector3(wall, q[0] + .02 * sin(u * 9.0), side))
		for j in 16: for i in n: var k := o + j * (n + 1) + i; for z in [k, k + 1, k + n + 2, k, k + n + 2, k + n + 1]: st.add_index(z)
		o += 17 * (n + 1)
	return st.commit()

func set_level(v: float) -> void: level = v
## The same waves as in the shader.
func height(q: Vector2) -> float: return level + chop * (.030 * sin(q.y * 3.1 - now * 3.3 + q.x * 1.3) + .022 * sin(q.x * 4.3 + now * 3.9 + q.y * 1.1) + .012 * sin(q.y * 7.7 + now * 6.1 - q.x * 4.7)) + .0025 * sin(q.x * 5.0 + now * 1.1) * sin(q.y * 4.0 - now * .9)
func ring(q: Vector2, power: float) -> void: _rings[_next] = Vector4(q.x, q.y, power, now); _next = (_next + 1) % 4

## Puts something else on the water, the radio for one.
func float_it(n: Node3D, q: Vector2, wide: float, yaw: float, stay := true) -> Dictionary: var f := {"node": n, "at": q, "v": Vector2.ZERO, "yaw": yaw, "spin": 0.0, "rest": -9.0, "wide": wide, "tilt": Vector2.ZERO, "up": true, "home": q if stay else null, "fly": -1.0}; floats.append(f); return f
func drop_in(id: String, q: Vector2) -> void: for f in floats: if f.node == house.parts["f_" + id]: f.at = q; f.node.visible = true; ring(q, 2.0)

func update(dt: float, hands: Array[Hand], held: Array) -> void:
	now += dt; visible = true; plane.visible = puddle > .02; top.set_shader_parameter("now", now); top.set_shader_parameter("level", level); top.set_shader_parameter("chop", chop); top.set_shader_parameter("puddle", puddle); top.set_shader_parameter("shiver", shiver); top.set_shader_parameter("suck", suck)
	var foot := Vector2(STAIR.x, -.98 - .235 * clampf(level / (2.45 / 11.0), 0.0, 9.0) + .10); var land := sqrt(maxf(1.80 - level, .05) / 4.9) * 2.6; top.set_shader_parameter("pours", [Vector4(foot.x, foot.y, .34, stairs), Vector4(1.83 - land * .92, PANE.z, .36, jet)])
	for i in 2:
		var h := hands[i]; if not h.seen: continue
		var q := h.palm(); var w := height(Vector2(q.x, q.z)); var under := q.y < w and puddle > 5.0 and h.pinned == null
		if under != _wet[i]: _wet[i] = under; ring(Vector2(q.x, q.z), 1.0 + minf(h.speed, 2.0)); Snd.play(("st_slosh%d" % (randi() % 5)) if h.speed > .9 else ("st_dip%d" % (randi() % 4)), Vector3(q.x, w, q.z), -8.0 + minf(h.speed, 2.0) * 3.0, "World", .7, randf_range(.9, 1.1)); h.buzz(.25, .05)
		elif absf(q.y - w) < .06 and h.speed > .35 and now - _rings[(_next + 3) % 4].w > .22 and puddle > 5.0: ring(Vector2(q.x, q.z), minf(h.speed, 1.5) * .8)
	top.set_shader_parameter("rings", _rings)
	for m in [_down, _jet, _leak]: m.set_shader_parameter("now", now); m.set_shader_parameter("bright", bright)
	_down.set_shader_parameter("amount", stairs); _down.set_shader_parameter("front", front); _jet.set_shader_parameter("amount", jet); _jet.set_shader_parameter("sweep", 1.2 + 1.8 * jet); _leak.set_shader_parameter("amount", leaks); _leak.set_shader_parameter("sweep", .5 + 1.3 * leaks)
	var y := maxf(level, .0); spray.set_shader_parameter("now", now); spray.set_shader_parameter("at", [Vector4(foot.x, y + .02, foot.y, .36), Vector4(1.83 - land * .92, maxf(y, .02), PANE.z, .34), Vector4(1.1, y + .01, StormHouse.WALL + .5, .35), Vector4(-.15, 1.2, -2.2, .4)])
	spray.set_shader_parameter("how", [Vector4(stairs * .9 * smoothstep(4.0, 5.0, front), 1.5, .8, .011), Vector4(jet, 2.2, 1.1, .014), Vector4(leaks * .6, 1.0, .6, .008), Vector4(stairs * .6 * smoothstep(2.0, 3.0, front), .9, .5, .009)]); _drops.visible = stairs + jet + leaks > .01
	_drift(dt, held, foot)

func _drift(dt: float, held: Array, foot: Vector2) -> void:
	_knock -= dt
	for i in floats.size():
		var f: Dictionary = floats[i]; if f.node in held or not f.node.visible: continue
		if f.fly >= 0.0: _fly(f, dt); continue
		var q: Vector2 = f.at; var w := height(q); var rest: float = f.rest; var afloat: bool = w > rest or f.up; if f.has("home") and f.home != null: afloat = f.get("on", false)
		if not afloat:
			if not f.has("home"): f.node.global_transform = Transform3D(Basis(Vector3.UP, f.yaw), Vector3(q.x, rest, q.y))
			continue
		if not f.up: f.up = true; ring(q, .8)
		var v: Vector2 = f.v; var flow := Vector2(sin(q.y * 2.1 + now * .23 + i), cos(q.x * 1.9 - now * .19 + i * 2.0)) * (.025 + .16 * chop); var push := q - foot; flow += push.normalized() * stairs * .55 * exp(-push.length() * .9); push = q - Vector2(1.83 - 1.2, PANE.z); flow += push.normalized() * jet * .6 * exp(-push.length() * 1.0); flow += (Vector2(-q.y - .9, q.x) * .5 - (q - Vector2(0, -.9)) * .15) * suck
		if f.get("home") != null: flow += ((f.home as Vector2) - q) * .8
		v += (flow - v) * dt * 1.1; var r: float = f.wide; var hit := false
		for o in [[Vector2.ZERO, .30], [Vector2(-.42, -.46), .05]]: var d: Vector2 = q - o[0]; var need: float = o[1] + r; if d.length() < need: v += d.normalized() * (need - d.length()) * dt * 9.0; hit = hit or v.dot(d) < -.03
		for j in floats.size(): if j != i and floats[j].node.visible and floats[j].up: var d: Vector2 = q - floats[j].at; var need: float = (floats[j].wide + r) * .85; if d.length() < need and d.length() > .001: v += d.normalized() * (need - d.length()) * dt * 5.0; if v.length() > .10 and randf() < dt: hit = true
		q += v * dt; var lo := Vector2(-2.36 + r, -3.62 + r); var hi := Vector2(1.80 - r, 1.44 - r); if q != q.clamp(lo, hi): v = -v * .3; q = q.clamp(lo, hi); hit = true
		if hit and _knock <= 0.0 and v.length() > .02: _knock = randf_range(1.2, 3.5); Snd.play("st_knock%d" % (randi() % 3), Vector3(q.x, level, q.y), -16.0 + 12.0 * minf(v.length() * 3.0, 1.0), "World", 1.0, randf_range(.85, 1.15))
		f.at = q; f.v = v; f.spin += ((v.x * 2.0 + sin(now * .3 + i) * .12) - f.spin) * dt; f.yaw += f.spin * dt; var e := .10; var tilt := Vector2(height(q + Vector2(e, 0)) - height(q - Vector2(e, 0)), height(q + Vector2(0, e)) - height(q - Vector2(0, e))) / (2.0 * e); f.tilt = (f.tilt as Vector2).lerp(tilt * .8 + Vector2(sin(now * 1.3 + i), cos(now * 1.1 + i)) * .03, 1.0 - exp(-dt * 3.0))
		f.node.global_transform = Transform3D(Basis(Vector3(0, 0, 1), f.tilt.x) * Basis(Vector3(1, 0, 0), -f.tilt.y) * Basis(Vector3.UP, f.yaw), Vector3(q.x, w + .006 * sin(now * 1.7 + i), q.y))

func _fly(f: Dictionary, dt: float) -> void:
	f.fly += dt; var t: float = f.fly; var c := Vector2(0, -.9); var d: Vector2 = f.at - c; f.at = c + d.rotated(dt * (1.5 + t * 2.5)) * (1.0 - dt * .10); f.y = f.get("y", level) + dt * (t * t * 7.0 + .3); f.node.global_transform = Transform3D(Basis(Vector3(.6, .7, .3).normalized(), t * t * 2.2) * f.node.global_basis.orthonormalized().slerp(f.node.global_basis.orthonormalized(), 1.0), Vector3(f.at.x, f.y, f.at.y))
	if f.y > 9.0: f.node.visible = false
