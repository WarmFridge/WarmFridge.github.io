class_name Spill
extends Node3D
## What comes in when you open a window. A taste of the thing, and no more than that. Everything is in the window's own measure: x along the sill, y up from the floor, z into the room.

const DROP := preload("res://menu/blow.gdshader")
const LASTS := {"sea": 4.7, "neon": 4.7, "height": 4.5, "feather": 4.6, "brick": 5.2, "needle": 4.9, "holes": 5.0, "match": 5.3, "storm": 5.4, "snakes": 5.8}

var room: WindowRoom
var kind := ""
var sill := .8
var age := -1.0                          # seconds since the window went up

var _blow: Array = []                    # [material, starts at]
var _move: Array[Callable] = []          # called each frame with (age, dt)
var _r := RandomNumberGenerator.new()

func setup(of: WindowRoom, what: String) -> void:
	room = of; kind = what; sill = of.SILL; _r.seed = hash(what)
	match kind:
		"sea": _sea()
		"neon": _bugs()
		"height": _gust()
		"feather": _birds()
		"brick": _cold()
		"needle": _needles()
		"holes": _holes()
		"match": _matches()
		"storm": _tempest()
		"snakes": _snakes()
	visible = false; set_process(false)

func go() -> void:
	age = 0.0; visible = true; set_process(true)
	Snd.play({"sea": "spill_sea", "neon": "spill_bugs", "height": "spill_gust", "feather": "spill_birds", "brick": "spill_brick", "needle": "spill_needles", "holes": "spill_holes", "match": "spill_dark", "storm": "spill_storm", "snakes": "spill_snakes"}[kind], global_transform * Vector3(0, sill + .3, .1), 3.0 if kind == "needle" else -1.0, "World", 1.7)
	for h in room.p.hands: h.buzz(.5, .25)

func _process(dt: float) -> void:
	age += dt
	for b in _blow: b[0].set_shader_parameter("age", age - b[1])
	for m in _move: m.call(age, dt)

func _wait(sec: float, what: Callable) -> void: get_tree().create_timer(sec).timeout.connect(func(): if is_inside_tree(): what.call())

func _drops(k: int, n: int, at: float, most: float, tone: Color, strong := 1.0) -> void:
	var q := QuadMesh.new(); q.size = Vector2.ONE; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = n
	for i in n: mm.set_instance_transform(i, Transform3D.IDENTITY); mm.set_instance_custom_data(i, Color(_r.randf(), _r.randf(), _r.randf(), _r.randf()))
	var m := ShaderMaterial.new(); m.shader = DROP; m.set_shader_parameter("kind", k); m.set_shader_parameter("most", most); m.set_shader_parameter("tone", tone); m.set_shader_parameter("sill", sill); m.set_shader_parameter("strong", strong)
	var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.material_override = m; o.custom_aabb = AABB(Vector3(-3, -.2, -1), Vector3(6, 4, 6)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); _blow.append([m, at])

func _mesh_of(id: String) -> Mesh: var n: Node = load("res://art/%s.glb" % id).instantiate(); var m: Mesh = (n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh; n.free(); return m

# ---------------------------------------------------------------- snakes

## They come over the sill, drop, and go off along the floor. The last one stays up there and has a look at you.
func _snakes() -> void:
	var sn := Snakes.new(); add_child(sn); var who := ["corn", "rat", "king", "coral", "water", "racer", "corn", "king", "rat"]; sn.setup({"colubrid": who.size()}); sn.set_process(false); var on: Array = []
	for i in who.size():
		var last: bool = i == who.size() - 1; var s := sn.add("colubrid", who[i], 2.3 if last else _r.randf_range(1.05, 1.7)); var r := s.thick(); var x := lerpf(-.28, .28, fmod(i * .618 + .1, 1.0)) if not last else .05; var y := sill + .036 + r
		sn.lay(s, PackedVector3Array([Vector3(x * 1.4, sill - .95, -.50), Vector3(x * 1.2, sill - .25, -.44), Vector3(x, y + .035, -.20), Vector3(x, y, -.08)])); s.head = s.many - 2.0 - .22 / s.step; var L := PackedVector3Array([Vector3(x, y, .06)])
		if last: L.append_array([Vector3(x - .06, y + .02, .15), Vector3(x - .03, y + .06, .24), Vector3(x + .01, y + .12, .33)])
		else:
			var a := _r.randf_range(-.85, .85); var q := Vector2(x + .02, .235); L.append_array([Vector3(x, y - .035, .135 + r), Vector3(x + .01, sill - .22, .175), Vector3(x + .015, .34, .185), Vector3(x + .018, .10, .195), Vector3(x + .02, r + .012, .24)])
			for k in 60: var h := a + .85 * sin(k * .52 + i); q += Vector2(sin(h), cos(h)) * .045; q.x += a * .012; L.append(Vector3(q.x, r, q.y))
		sn.on(s, L); on.append([s, .08 + .26 * i + _r.randf_range(0, .10) + (.35 if last else 0.0), last])
	_move.append(func(t: float, dt: float):
		for o in on:
			var s: Snakes.Snake = o[0]; var go: float = t - o[1]; s.tongue = smoothstep(.75, .85, sin(t * 2.6 + s.row * 1.7)); s.flick = t * 34.0
			if go < 0.0: continue
			if o[2]: s.head = minf(s.head + dt * .85 / s.step, s.many - 2.02); var u := smoothstep(.9, 2.2, go); s.reach = .42; s.lift = Vector3(.025 * sin(t * 1.1), .13 * u, .04 * u); s.looks = .95 * u; s.look = (global_transform.affine_inverse() * room.p.eye() - s.at()).normalized()
			else: s.head = minf(s.head + dt * lerpf(1.7, .62, smoothstep(.5, 1.5, go)) / s.step, s.many - 2.02)
		sn.send())
	sn.send()

# ---------------------------------------------------------------- the sea

func _sea() -> void:
	var path: Array[Vector2] = [Vector2(-.10, sill + .034), Vector2(.02, sill + .036), Vector2(.10, sill + .036), Vector2(.128, sill + .026)]          # z and y
	for k in range(1, 11): var t := .398 * k / 10.0; path.append(Vector2(.128 + .80 * t, sill + .026 - 4.905 * t * t - .13 * t))
	path[path.size() - 1].y = .012
	for k in range(1, 10): path.append(Vector2(.446 + .115 * k, .012 - .0006 * k))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var across := 17; var far := 0.0; var falls := [0.0, 0.0]
	for i in path.size():
		if i > 0: far += path[i].distance_to(path[i - 1])
		if i == 3: falls[0] = far
		if i == 13: falls[1] = far
		var a := path[maxi(i - 1, 0)]; var b := path[mini(i + 1, path.size() - 1)]; var d := (b - a).normalized(); var wide := .37 if i < 4 else lerpf(.37, .43, (i - 3) / 10.0) if i < 14 else .43 + .070 * (i - 13)
		for j in across: st.set_normal(Vector3(0, d.x, -d.y)); st.set_tangent(Plane(Vector3.RIGHT, 1.0)); st.set_uv(Vector2(j / float(across - 1), far)); st.add_vertex(Vector3((j / float(across - 1) * 2.0 - 1.0) * wide, path[i].y, path[i].x))
	for i in path.size() - 1: for j in across - 1: var k := i * across + j; for q in [k, k + 1, k + across, k + 1, k + across + 1, k + across]: st.add_index(q)
	var m := ShaderMaterial.new(); m.shader = load("res://menu/water.gdshader"); m.set_shader_parameter("drop0", falls[0]); m.set_shader_parameter("drop1", falls[1]); var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.extra_cull_margin = 1.0; add_child(o); o.sorting_offset = .3
	var pm := ShaderMaterial.new(); pm.shader = load("res://menu/puddle.gdshader"); pm.set_shader_parameter("sill", sill); var pq := PlaneMesh.new(); pq.size = Vector2(3.8, 3.4); var pu := Build.mesh(self, pq, Vector3.ZERO, pm); pq.center_offset = Vector3(0, .005, 1.70); pu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_move.append(func(t: float, _dt: float):
		m.set_shader_parameter("front", minf(t * .9, falls[0]) if t < .25 else falls[0] + 1.9 * (t - .25) + 1.4 * (t - .25) * (t - .25)); pm.set_shader_parameter("reach", 1.55 * (1.0 - exp(-maxf(t - .62, 0.0) * .62))))
	_drops(2, 110, .3, 5.0, Color(.62, .76, .78)); var mesh := _mesh_of("fish")
	for k in 2: _fish(mesh, k)

## Washed over the sill, and then they flop about on the boards.
func _fish(mesh: Mesh, k: int) -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://menu/fish.gdshader"); m.set_shader_parameter("tex_a", load("res://art/fish_a.png")); m.set_shader_parameter("tex_n", load("res://art/fish_n.png"))
	var o := Build.mesh(self, mesh, Vector3(0, -5, 0), m); o.scale = Vector3.ONE * [1.0, .84][k]; o.extra_cull_margin = .3; var from: float = [.95, 1.75][k]; var x0: float = [-.12, .19][k]; var x1: float = [-.20, .27][k]; var z1: float = [.80, .62][k]
	var hops := []; var t0 := from + .72; var at := Vector3(x1, .013, z1); var yaw: float = [.7, -2.2][k]; var side := 1.0
	for i in 12:
		var dur := _r.randf_range(.20, .34); var to := at + Vector3(_r.randf_range(-.13, .13), 0, _r.randf_range(-.06, .15)); to.z = maxf(to.z, .55); var turn := yaw + _r.randf_range(-1.5, 1.5); hops.append([t0, dur, at, to, yaw, turn, side, -side if _r.randf() < .45 else side, 4.905 * dur * dur * .25]); t0 += dur + _r.randf_range(.03, .30); at = to; yaw = turn; side = hops[i][7]
	var heard := [-1]
	_move.append(func(t: float, _dt: float):
		if t < from: o.position.y = -5.0; return
		var u := t - from; var B := Basis(Vector3.UP, [.4, -2.6][k]); var lie := side_of(hops[0][6]); var bend := 0.0; var pos: Vector3
		if u < .32: pos = Vector3(lerpf(x0, x0 + .01, u / .32), sill + .052, lerpf(-.12, .13, u / .32)); B = B * lie; bend = .5 * sin(u * 34.0)
		elif u < .72: var f := (u - .32) / .40; pos = Vector3(lerpf(x0, x1, f), lerpf(sill + .052, .013, f * f), lerpf(.13, z1, f)); B = Basis(Vector3.UP, lerpf([.4, -2.6][k], hops[0][4], f)) * Basis(Vector3.RIGHT, sin(f * PI) * 1.1) * lie; bend = .7 * sin(u * 30.0)
		else:
			var i := 0
			while i < hops.size() - 1 and t >= hops[i + 1][0]: i += 1
			var h: Array = hops[i]; var f := clampf((t - h[0]) / h[1], 0.0, 1.0); pos = (h[2] as Vector3).lerp(h[3], f); pos.y += h[8] * 4.0 * f * (1.0 - f); B = Basis(Vector3.UP, lerpf(h[4], h[5], f)) * Basis(Vector3.BACK, lerpf(h[6], h[7], f) * PI * .5); bend = h[6] * sin(f * PI * 2.0) * 1.0 if f < 1.0 else .18 * sin(t * 21.0)
			if i != heard[0]: heard[0] = i; Snd.play("fish_slap%d" % (i % 2), global_transform * pos, -9.0, "World", 1.0, _r.randf_range(.9, 1.2))
		o.transform = Transform3D(B.scaled(Vector3.ONE * [1.0, .84][k]), pos); m.set_shader_parameter("bend", bend))
func side_of(s: float) -> Basis: return Basis(Vector3.BACK, s * PI * .5)

# ---------------------------------------------------------------- the ones that live behind the wall

const CROWD := 88
func _bugs() -> void:
	var sets := []; var list := []
	for q in [["roach", CROWD - 20], ["beetle", 20]]:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = _mesh_of("bug_%s_mid" % q[0]); mm.instance_count = q[1]; var m := ShaderMaterial.new(); m.shader = load("res://episodes/no_vacancy/swarm.gdshader"); m.set_shader_parameter("mode", 3); m.set_shader_parameter("painted", true); m.set_shader_parameter("big", 1.62)
		var c: Array = {"roach": [Color(.135, .058, .024), Color(.27, .150, .060), Color(.150, .062, .026), .28, Vector3(9.5, -22, 26)], "beetle": [Color(.030, .026, .026), Color(.075, .050, .040), Color(.030, .024, .022), .22, Vector3(10.5, -14, 14)]}[q[0]]
		for k in 5: m.set_shader_parameter(["back", "edge", "limb", "gloss", "ext"][k], c[k])
		m.set_shader_parameter("skin_a", load("res://art/skin_%s_a.png" % q[0])); m.set_shader_parameter("skin_n", load("res://art/skin_%s_s.png" % q[0]))
		var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.material_override = m; o.custom_aabb = AABB(Vector3(-3, -.2, -1), Vector3(6, 4, 6)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); sets.append([mm, m])
		for i in q[1]: mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * .0001), Vector3(0, -9, 0))); mm.set_instance_custom_data(i, Color(_r.randf(), _r.randf(), .9, _r.randf()))
		for i in q[1]: list.append({"mm": mm, "i": i, "at": Vector3(0, -9, 0), "step": 0, "climbs": false})
	list.shuffle()
	for i in list.size():
		var b: Dictionary = list[i]; b["go"] = .10 + 2.3 * pow(i / float(list.size()), .85) + _r.randf() * .15; b["fast"] = _r.randf_range(.42, .85); b["climbs"] = i % 4 == 1; b["x"] = _r.randf_range(-.34, .34); b["to"] = 0.0; b["n"] = Vector3.UP; b["spin"] = _r.randf_range(-9.0, 9.0); b["w"] = _r.randf() * 6.0
	_move.append(func(t: float, dt: float):
		for s in sets: s[1].set_shader_parameter("now", t)
		for b in list: _crawl(b, t, dt))

func _crawl(b: Dictionary, t: float, dt: float) -> void:
	if t < b["go"]: return
	var u: float = t - b["go"]; var at: Vector3 = b["at"]; var d := Vector3.BACK; var n := Vector3.UP; var B: Basis; var turn: float = sin(t * 3.1 + b["w"]) * .9 + sin(t * 7.3 + b["w"] * 3.0) * .5
	if b["step"] == 0:                                     # in over the sill, or round the edge of the frame
		if b["climbs"]:
			var s := signf(b["x"]); at = Vector3(s * lerpf(.33, .425, minf(u / .16, 1.0)), sill + .10 + absf(b["x"]) * 1.3, .040); d = Vector3(s, .2, 0); n = Vector3.BACK
			if u > .16: b["step"] = 3; b["to"] = _r.randf_range(-.5, .5) if at.y > sill + .3 else _r.randf_range(2.4, 3.6)
		else:
			var f: float = u * b["fast"] / .22; at = Vector3(b["x"] + .05 * sin(f * 3.0 + b["w"]), sill + .031, lerpf(-.09, .125, f)); d = Vector3(.15 * cos(f * 3.0 + b["w"]), 0, 1)
			if f >= 1.0: b["step"] = 1; b["when"] = t; b["from"] = at
	elif b["step"] == 1:                                   # they do not stop at the edge
		var f: float = t - b["when"]; var from: Vector3 = b["from"]; at = from + Vector3(.10 * sin(b["w"]), 0, .42) * f; at.y = from.y - 4.905 * f * f; d = Vector3(.15 * cos(b["w"]), 0, 1); B = _stand(Vector3.UP, d) * Basis(Vector3(cos(b["w"]), .3, sin(b["w"])).normalized(), b["spin"] * f)
		if at.y <= .003: at.y = .003; b["step"] = 2; b["to"] = _r.randfn(0.0, .75); 
	elif b["step"] == 2:                                   # over the floor, to you and past you
		var a: float = b["to"] + turn * .45; d = Vector3(sin(a), 0, cos(a)); at += d * b["fast"] * 1.15 * dt; var out := Vector2(at.x, at.z - room.R)
		if out.length() > 2.05: var k := out.normalized() * 2.05; at.x = k.x; at.z = k.y + room.R; b["to"] += 2.6 * dt * signf(b["spin"])
	else:                                                  # over the wall round the window
		var a: float = b["to"] + turn * .35; d = Vector3(sin(a), cos(a), 0); n = Vector3.BACK; at += d * b["fast"] * .55 * dt; var top: float = sill + room.H
		if absf(at.x) < .415 and at.y < top + .01: at.x = .415 * signf(at.x + .0001)
		if absf(at.x) > .47: at.x = .47 * signf(at.x); b["to"] = -b["to"]
		if at.y < sill + .06 or at.y > 2.66: b["to"] = PI - b["to"]; at.y = clampf(at.y, sill + .06, 2.66)
		var z := .048 if at.y > top and at.y < top + .095 else .040 if absf(at.x) < .485 and at.y < top else .036 if at.y > room.SIGN - .14 and at.y < room.SIGN + .14 else .004; at.z = lerpf(at.z, z, 1.0 - exp(-dt * 30.0))
	b["at"] = at; var was: Vector3 = b.get("d", d); d = was.slerp(d.normalized(), 1.0 - exp(-dt * 16.0)) if was.angle_to(d) < 3.0 else d; b["d"] = d
	if b["step"] != 1: B = _stand(n, d)
	b["mm"].set_instance_transform(b["i"], Transform3D(B, at))
func _stand(n: Vector3, d: Vector3) -> Basis: var x := n.cross(-d).normalized(); return Basis(x, n, x.cross(n)) if x.length() > .5 else Basis.IDENTITY

# ---------------------------------------------------------------- the wind

func _gust() -> void:
	_drops(0, 210, .05, 4.6, Color(.62, .66, .74))
	# the sheets that were lying about on the floor go round the room with it
	_move.append(func(t: float, _dt: float): room.swing(2.6 * smoothstep(0.0, .3, t) * smoothstep(4.4, 3.0, t)); room.dim(1.0 - .45 * smoothstep(.2, .5, t) * (.5 + .5 * sin(t * 23.0) * sin(t * 9.0))))
	_move.append(func(t: float, dt: float): room.whirl(t, dt))

# ---------------------------------------------------------------- the birds

func _birds() -> void:
	var n := 84; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = _mesh_of("plume"); mm.instance_count = n; var mat := StandardMaterial3D.new(); mat.albedo_texture = load("res://art/crow_fly_a.png"); mat.albedo_color = Color(.30, .31, .38); mat.roughness = .6; mat.metallic_specular = .25; mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.material_override = mat; o.custom_aabb = AABB(Vector3(-3, -.2, -1), Vector3(6, 4, 6)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); var all := []
	for i in n:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * .0001), Vector3(0, -9, 0)))
		all.append([.05 + pow(_r.randf(), 1.7) * 1.7, Vector3(_r.randf_range(-.32, .32), sill + _r.randf_range(.08, .52), .0), Vector3(_r.randfn(0, 1.5), _r.randf_range(-.2, 2.6), _r.randf_range(1.6, 6.2)), _r.randf_range(1.5, 2.5), Vector3(_r.randf(), _r.randf(), _r.randf()) * TAU, _r.randf_range(.42, .85), _r.randf_range(.24, .42)])
	_move.append(func(t: float, _dt: float):
		for i in n:
			var f: Array = all[i]; var u: float = t - f[0]
			if u < 0.0: continue
			var slow: float = (1.0 - exp(-f[3] * u)) / f[3]; var at: Vector3 = f[1] + f[2] * slow; var down: float = f[6] * maxf(u - .35, 0.0); at.y -= down; var calm := smoothstep(.3, 1.2, u); var ph: Vector3 = f[4]; at += Vector3(sin(u * 2.6 + ph.x), 0, cos(u * 2.1 + ph.y)) * .10 * calm; at.y = maxf(at.y, .006 + .012 * ph.z / TAU)
			var on: bool = at.y < .02; var B := Basis.from_euler(Vector3(.0 if on else ph.x * (1.0 - calm) + .55 * sin(u * 2.6 + ph.x) * calm + u * 9.0 * (1.0 - calm), ph.y + (0.0 if on else u * 1.3), 0.0 if on else .7 * sin(u * 2.1 + ph.y) * calm)); mm.set_instance_transform(i, Transform3D(B.scaled(Vector3.ONE * f[5]), at)))
	for k in 2: _crow(k)

## Round the room once and a bit, close enough to feel.
func _crow(k: int) -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://episodes/birds_of_a_feather/wing.gdshader"); m.set_shader_parameter("mode", 3); m.set_shader_parameter("tex_a", load("res://art/crow_fly_a.png")); m.set_shader_parameter("tex_n", load("res://art/crow_fly_n.png")); m.set_shader_parameter("gulls", 0.0); m.set_shader_parameter("seed", .2 + .4 * k); m.set_shader_parameter("air", Vector3(.20, .19, .17)); m.set_shader_parameter("rate", 6.0)
	var o := Build.mesh(self, _mesh_of("crow_fly_hi"), Vector3(0, -9, 0), m); o.custom_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var from: float = [.18, .85][k]; var way: float = [1.0, -1.0][k]
	var where := func(u: float) -> Vector3:
		var a := maxf(u - .38, 0.0) * 2.75 * way; var ring := Vector3(-sin(a) * 1.32, 1.62 + .22 * sin(u * 2.2 + k) + .10 * k, room.R - cos(a) * 1.32)
		var into := Vector3(.05 * way, sill + .34 + .75 * u, -.35 + 3.6 * u); return into.lerp(ring, smoothstep(.12, .62, u))
	_move.append(func(t: float, _dt: float):
		m.set_shader_parameter("now", t + k * 3.0)
		if t < from: return
		var u := t - from; var at: Vector3 = where.call(u); var d: Vector3 = (where.call(u + .03) as Vector3) - at; var hug := 1.0 - smoothstep(.05, .22, u); m.set_shader_parameter("glide", 0.0); if d.length() < .0001: return
		var B := Basis.looking_at(d.normalized(), Vector3.UP); B = B * Basis(Vector3.BACK, .55 * way * smoothstep(.3, .8, u)); o.transform = Transform3D(B.scaled(Vector3.ONE * (1.10 - .45 * hug)), at))

# ---------------------------------------------------------------- the needles

## A dish and a heap of syringes really did fall over a sill like this one (tools/fall_menu_needles.gd). This plays it back: two texels for each of them in every picture, where it was and how it was turned, and with the first the second in which it stuck in the floor.
func _needles() -> void:
	var film: Image = load("res://art/needle_fall.res"); var many := film.get_width() / 2; var got: Node = load("res://art/menu_needles.glb").instantiate(); var mat := Mat.baked("menu_needles").duplicate() as StandardMaterial3D; mat.metallic = .40; mat.metallic_specular = .8; mat.albedo_color = Color(1.05, 1.05, 1.02); var steel: Mesh = (got.find_child("needle", true, false) as MeshInstance3D).mesh; var bowl: Mesh = (got.find_child("dish", true, false) as MeshInstance3D).mesh; got.free()
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = steel; mm.instance_count = many - 2; var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.material_override = mat; o.custom_aabb = AABB(Vector3(-3, -.2, -1), Vector3(6, 4, 6)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)
	var dish := Build.mesh(self, bowl, Vector3(0, -9, 0), mat); var last := Build.mesh(self, steel, Vector3(0, -9, 0), mat); Build.tube(last, Vector3(0, 0, .0895), Vector3(0, 0, .1515), .0063, Mat.plain(Color(.17, .006, .006), .12), 10); for q in [dish, last]: q.extra_cull_margin = .3
	var spot := ShaderMaterial.new(); spot.shader = load("res://menu/blot.gdshader"); var pq := PlaneMesh.new(); pq.size = Vector2(.17, .17); var blot := Build.mesh(self, pq, Vector3(0, -9, 0), spot); blot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var rows := film.get_height(); var heard := {}
	_move.append(func(t: float, _dt: float):
		if t < .05: room.surgeon.leave()
		var f := clampf(t * 60.0, 0.0, rows - 1.001); var a := int(f)
		for i in many:
			var p0 := film.get_pixel(i * 2, a); var p1 := film.get_pixel(i * 2, a + 1); var q0 := film.get_pixel(i * 2 + 1, a); var q1 := film.get_pixel(i * 2 + 1, a + 1); var w := f - a if p0.g > -1.0 else 1.0
			var B := Basis(Quaternion(q0.r, q0.g, q0.b, q0.a).normalized().slerp(Quaternion(q1.r, q1.g, q1.b, q1.a).normalized(), w)); var at := Vector3(p0.r, p0.g, p0.b).lerp(Vector3(p1.r, p1.g, p1.b), w); var u: float = t - p0.a
			if p0.a > 0.0 and u > 0.0:               # it is still humming
				B = Basis(B.x.normalized(), .15 * exp(-u * 4.2) * sin(u * 82.0)) * B
				if not heard.has(i): heard[i] = true; Snd.play("stick%d" % (i % 3) if i < many - 1 else "stick_last", global_transform * at, -7.0 if i < many - 1 else 1.0, "World", 1.2, _r.randf_range(.9, 1.15) if i < many - 1 else 1.0)
			if i == 0: dish.transform = Transform3D(B, at)
			elif i < many - 1: mm.set_instance_transform(i - 1, Transform3D(B, at))
			else:
				last.transform = Transform3D(B, at)
				if u > 0.0 and p0.a > 0.0: blot.position = Vector3(at.x, .004, at.z); spot.set_shader_parameter("grown", .85 * (1.0 - exp(-u * 1.6)))
		room.dim(1.0 - .62 * smoothstep(4.05, 4.5, t)))

# ---------------------------------------------------------------- the holes

## The wall opens round the window, one hole after another, and the ones who live in them let themselves fall.
func _holes() -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://menu/holes_wall.gdshader"); var half := room.SIDE * .5 - .04
	Build.panel(self, Vector3(0, 1.43, .0035), Vector2(half * 2.0, 2.56), Vector3.BACK, Vector3.UP, m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var got: Node = load("res://art/skin_tools.glb").instantiate(); var grub: Mesh = (got.find_child("grub", true, false) as MeshInstance3D).mesh; got.free(); const MANY := 170
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = grub; mm.instance_count = MANY; var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.material_override = Mat.baked("skin_tools"); o.custom_aabb = AABB(Vector3(-3, -.2, -1), Vector3(6, 4, 6)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); var all := []
	for i in MANY:
		var from: Vector3; var v: Vector3; var go: float; var s := 1.0 if _r.randf() < .5 else -1.0; var k := i % 5
		if k < 3: from = Vector3(_r.randf_range(-.34, .34), sill + _r.randf_range(.24, .52), -.09); v = Vector3(_r.randf_range(-.2, .2), _r.randf_range(-.1, .5), _r.randf_range(1.0, 1.7)); go = .15 + 2.7 * _r.randf()
		elif k == 3: from = Vector3(_r.randf_range(-half, half), _r.randf_range(.20, .70), .0); v = Vector3(_r.randf_range(-.1, .1), .1, _r.randf_range(.25, .7)); go = 1.2 + 2.3 * _r.randf()
		else: from = Vector3(_r.randf_range(.10, .50) * s, _r.randf_range(2.38, 2.66), .0); v = Vector3(0, 0, _r.randf_range(.45, .8)); go = 1.9 + 1.9 * _r.randf()
		all.append({"from": from, "v": v, "go": go, "big": _r.randf_range(2.7, 4.2), "yaw": _r.randf() * TAU, "ax": Vector3(_r.randf() - .5, _r.randf() - .5, _r.randf() - .5).normalized(), "sp": _r.randf_range(6.0, 15.0), "w": _r.randf() * 9.0, "land": (v.y + sqrt(v.y * v.y + 19.6 * from.y)) / 9.8, "heard": false}); mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * .0001), Vector3(0, -9, 0)))
	_move.append(func(t: float, _dt: float):
		room.nest.set_shader_parameter("age", t); m.set_shader_parameter("age", t); room.dim(1.0 - .35 * smoothstep(3.6, 4.6, t))
		for i in MANY:
			var b: Dictionary = all[i]; var u: float = t - b.go; if u < 0.0: continue
			var big: float = b.big; var B: Basis; var at: Vector3; var f: Vector3 = b.from
			if u < .30: at = f + Vector3(0, 0, .004 * big * (u / .30 - .5)); B = Basis(Vector3(1, 0, 0), .3 * sin(u * 40.0))                            # it works itself loose
			else:
				var w := minf(u - .30, b.land); at = f + (b.v as Vector3) * w - Vector3(0, 4.9 * w * w, 0); B = Basis(b.ax, float(b.sp) * w)
				if u - .30 >= b.land:                                      # one small bounce, and then it lies there and curls
					var e: float = u - .30 - b.land; var hop := minf(e, .16); at += Vector3((b.v as Vector3).x, 0, (b.v as Vector3).z) * hop * .5; at.y = .0022 * big + maxf(.78 * hop - 4.9 * hop * hop, 0.0); var lie := Basis(Vector3.UP, float(b.yaw) + .5 * sin(t * 3.1 + float(b.w))) * Basis(Vector3.BACK, .5 * sin(t * 7.0 + float(b.w))); B = Basis(B.get_rotation_quaternion().slerp(lie.get_rotation_quaternion(), smoothstep(0.0, .16, e)))
					if not b.heard: b.heard = true; if i % 6 == 0: Snd.play("h_open%d" % (i % 5), global_transform * at, -13.0, "World", 1.0, _r.randf_range(.6, .9))
			mm.set_instance_transform(i, Transform3D(B.scaled(Vector3.ONE * big), at)))

# ---------------------------------------------------------------- the matches

## The wind takes the lamp, and then somebody out there flicks seven matches in, one after another, each of them burning. The last one lands at your feet. Then they go out in the same order.
func _matches() -> void:
	var wood := Matches.wood(); var all := []; var l := Build.soft_light(self, Vector3(0, 1.0, .5), Color(1.0, .58, .25), 0.0, 3.4); const LAND := [[-.22, .42], [.35, .62], [.02, .86], [-.46, 1.02], [.42, 1.24], [-.12, 1.42], [.10, 1.86]]
	for i in 7:
		var sm := ShaderMaterial.new(); sm.shader = load("res://episodes/meet_your_match/stick.gdshader"); var o := Build.mesh(self, wood, Vector3(0, -9, 0), sm); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var f := Flame.new(); add_child(f); f.setup(1.25); f.position = Vector3(0, -9, 0)
		var from := Vector3(_r.randf_range(-.10, .16), sill + _r.randf_range(.30, .46), -.16); var to := Vector3(LAND[i][0], .004, LAND[i][1]); var up := _r.randf_range(1.0, 1.7); var air := (up + sqrt(up * up + 19.6 * from.y)) / 9.8
		all.append({"o": o, "f": f, "m": sm, "from": from, "v": Vector3((to.x - from.x) / air, up, (to.z - from.z) / air), "air": air, "go": 1.15 + .34 * i, "yaw": _r.randf() * TAU, "spin": _r.randf_range(9.0, 16.0), "ax": Vector3(_r.randf() - .5, .2, _r.randf() - .5).normalized(), "end": 4.05 + .15 * i, "s": 0})
	_move.append(func(t: float, _dt: float):
		var gone := smoothstep(.30, .42, t) * (1.0 - .45 * smoothstep(.44, .48, t) * smoothstep(.56, .50, t)); room.dim(1.0 - .985 * gone); room.swing(.5 * smoothstep(.0, .3, t) * smoothstep(2.0, .6, t)); var sum := Vector3.ZERO; var many := 0.0
		for i in 7:
			var b: Dictionary = all[i]; var u: float = t - b.go; if u < 0.0: continue
			var o: Node3D = b.o; var f: Flame = b.f; var lie := Basis(Vector3.UP, float(b.yaw)) * Basis(Vector3.BACK, PI * .5 - .03); var air: float = b.air
			if b.s == 0: b.s = 1; f.flare(); Snd.play("match_light%d" % (i % 4), global_transform * (b.from as Vector3), -7.0, "World", .8, _r.randf_range(1.05, 1.3))
			if u < air: o.transform = Transform3D(Basis(b.ax, float(b.spin) * u) * lie, (b.from as Vector3) + (b.v as Vector3) * u - Vector3(0, 4.9 * u * u, 0)); f.wind = -(global_basis * (b.v as Vector3)) * .5
			else:
				var e: float = u - air; var hop := maxf(.055 * sin(minf(e / .13, 1.0) * PI), 0.0); o.transform = Transform3D(lie * Basis(Vector3.UP, 2.0 * minf(e, .13)), (b.from as Vector3) + (b.v as Vector3) * air - Vector3(0, 4.9 * air * air - hop, 0) + Vector3((b.v as Vector3).x, 0, (b.v as Vector3).z) * minf(e, .13) * .25); f.wind = Vector3.ZERO
				if b.s == 1: b.s = 2; Snd.play("m_tick", global_transform * o.position, -10.0, "World", .8, _r.randf_range(.9, 1.2))
			var on := 1.0 if t < b.end else maxf(1.0 - (t - float(b.end)) * 14.0, 0.0); f.position = o.position + o.basis.y * .040 + Vector3(0, .004, 0); f.size = on; (b.m as ShaderMaterial).set_shader_parameter("burned", minf(.08 + u * .10, .6)); (b.m as ShaderMaterial).set_shader_parameter("ember", 1.0 if t < b.end else maxf(1.0 - (t - float(b.end)) * 1.5, 0.0))
			if t >= b.end and b.s == 2: b.s = 3; f.goes_out(); Snd.play("match_out", f, -7.0, "World", .7)
			sum += f.position * on; many += on
		l.light_energy = .34 * minf(many, 5.0) * (1.0 + .05 * sin(t * 17.0)); if many > .01: l.position = sum / many + Vector3(0, .16, 0))
	for q in [[2.6, -.9, .9], [3.1, -1.1, 1.5], [3.6, -.8, 2.1], [4.4, -.3, 2.6]]: _step_at.append(q)
	_move.append(func(t: float, _dt: float):
		if not _step_at.is_empty() and t > _step_at[0][0]: var q: Array = _step_at.pop_front(); Snd.play("sock%d" % (_step_at.size() % 4), global_transform * Vector3(q[1], .05, q[2]), 0.0, "World", 1.0))
var _step_at: Array = []

# ---------------------------------------------------------------- the weather

## It holds its breath, it strikes, the lights go, and then it hails into the room.
func _tempest() -> void:
	_drops(0, 90, .55, 3.6, Color(.72, .78, .84), 1.0); _drops(2, 40, .8, 3.4, Color(.70, .76, .80), .8); var l := Build.soft_light(self, Vector3(0, sill + .6, .35), Color(.74, .84, 1.0), 0.0, 5.5); const COUNT := 90; const STRIKES := [[.38, 1.0], [.50, .7], [.66, .9], [2.35, .55], [2.46, .8], [3.7, .4]]
	var ball := SphereMesh.new(); ball.radius = .5; ball.height = 1.0; ball.radial_segments = 9; ball.rings = 5; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = ball; mm.instance_count = COUNT; var ice := StandardMaterial3D.new(); ice.albedo_color = Color(.80, .85, .86); ice.roughness = .16; ice.emission_enabled = true; ice.emission = Color(.05, .06, .065)
	var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.material_override = ice; o.custom_aabb = AABB(Vector3(-3, -.2, -1), Vector3(6, 4, 6)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); var stones := []
	for i in COUNT: mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * .001), Vector3(0, -5, 0))); var big := _r.randf(); stones.append({"p": Vector3(_r.randf_range(-.33, .33), sill + _r.randf_range(.10, .56), -.04), "v": Vector3(_r.randf_range(-.9, .9), _r.randf_range(-1.0, .6), _r.randf_range(1.3, 4.4)), "go": .62 + 2.7 * pow(float(i) / COUNT, .85) + _r.randf() * .12, "big": .011 + .022 * big * big, "n": 0})
	_move.append(func(t: float, dt: float):
		var fl := 0.0; for q: Array in STRIKES: if t > q[0]: fl = maxf(fl, float(q[1]) * exp(-(t - float(q[0])) * 9.0))
		l.light_energy = 9.0 * fl; if not room.tempest.is_empty(): room.tempest.flash = maxf(room.tempest.flash, fl); room.tempest.gloom = maxf(room.tempest.gloom, 1.5)
		var out := smoothstep(.62, .66, t) * (1.0 - .5 * smoothstep(3.55, 3.6, t) * smoothstep(3.75, 3.7, t)) * smoothstep(4.75, 4.5, t); room.dim(1.0 - .97 * out); room.swing(1.5 * smoothstep(.45, .8, t) * smoothstep(4.4, 2.8, t))
		for i in COUNT:
			var b: Dictionary = stones[i]; if t < b.go or b.n > 40: continue
			var q: Vector3 = b.p; var v: Vector3 = b.v; var rad: float = b.big; v.y -= 9.8 * dt; q += v * dt
			if q.z < .13 and absf(q.x) < .46 and q.y < sill + .036 + rad and q.y > sill - .1 and v.y < 0.0: q.y = sill + .036 + rad; v.y *= -.45
			if q.y < rad and v.y < 0.0:
				if v.y < -1.4 and _r.randf() < .30: Snd.play("m_stone%d" % (_r.randi() % 3), global_transform * q, -13.0 + minf(-v.y, 5.0), "World", .8, _r.randf_range(.85, 1.35))
				q.y = rad; v = Vector3(v.x * .74, -v.y * .44, v.z * .70); if v.y < .35: v = Vector3(v.x * exp(-dt * 3.5), 0, v.z * exp(-dt * 3.5))
			b.p = q; b.v = v; mm.set_instance_transform(i, Transform3D(Basis(Vector3(.3, .8, .5).normalized(), i * 1.3 + q.x * 30.0 + q.z * 22.0).scaled(Vector3(1.0, .82, .93) * rad * 2.0), q)))

# ---------------------------------------------------------------- the cold, and the walls

func _cold() -> void:
	_drops(4, 16, .1, 5.0, Color(.52, .60, .66)); _drops(3, 26, .1, 5.2, Color(.46, .54, .60)); _drops(1, 40, .55, 5.0, Color(.40, .34, .29))
	_move.append(func(t: float, _dt: float):
		var s := 0.0                                      # in jerks, like something very heavy
		for q in [[.7, .10], [1.55, .13], [2.45, .14], [3.4, .15]]: s += q[1] * smoothstep(q[0], q[0] + .55, t)
		room.creep(s); room.swing(.35 * smoothstep(.7, 1.2, t)); room.dim(1.0 - .72 * smoothstep(.6, 4.4, t) - .15 * smoothstep(.55, 1.0, sin(t * 17.0) * sin(t * 5.3))))
