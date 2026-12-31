class_name Hail
extends MultiMeshInstance3D
## Hailstones: lumps of ice, most of them as big as a walnut and some like a fist. Each one that comes in makes its own hole in the window. They bounce, burst, dent what they hit, and some of them hit you.

const COUNT := 200                       # as many as come in: none of them goes away while you look at it
const LOTS := 16                         # handfuls of broken glass: one for each hole, and the rest for the jars
const HOLES := 11
signal struck(what: String, at: Vector3, hard: float, who: Hand)
var rate := 0.0                          # how many a second through the holes that are there already
var flood: Flood
var pane: ShaderMaterial
var jars := {}                           # what can break on the shelf, and where it stands
var holes := PackedVector4Array()        # z, y, how big, a number of its own
var _p := PackedVector3Array()
var _v := PackedVector3Array()
var _s := PackedFloat32Array()
var _state := PackedByteArray()          # 0 lies there or was never here, 1 is on its way, 2 has hit something
var _next := 0
var _owe := 0.0
var _moves := 0
var _hurt := 0.0                         # not again before that
var _which := 0                          # never the same one twice running
var _bits: ShaderMaterial
var _born := PackedVector4Array()
var _way := PackedVector4Array()
var _thrown := HOLES
var _dents: MultiMesh
var _dented := 0
var _dent: ShaderMaterial
var _now := 0.0

func setup(f: Flood, glass: ShaderMaterial) -> void:
	flood = f; pane = glass; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = _lump(); mm.instance_count = COUNT; multimesh = mm
	var ice := Flood._shader("ice"); ice.set_shader_parameter("cloud", load("res://art/cloud.png")); material_override = ice; custom_aabb = AABB(Vector3(-3, 0, -4), Vector3(6, 3, 6)); cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var r := RandomNumberGenerator.new(); r.seed = 11
	for i in COUNT: _p.append(Vector3(0, -5, 0)); _v.append(Vector3.ZERO); _s.append(_size(r)); _state.append(0); mm.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf(), 0)); mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * .001), Vector3(0, -5, 0)))
	holes.resize(12); _born.resize(LOTS); _way.resize(LOTS); for i in LOTS: _born[i] = Vector4(0, -5, 0, -999.0)
	_bits = Flood._shader("bits"); var g := flood._many(self, LOTS * 20, _bits); g.multimesh.mesh = _chip(); dent_setup()

func _size(r: RandomNumberGenerator) -> float: return r.randf_range(.018, .038) if r.randf() < .86 else r.randf_range(.045, .062)
## No two sides of it alike.
func _lump() -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var ways := 11; var rings := 7; var noise := FastNoiseLite.new(); noise.seed = 3; noise.frequency = 1.1
	for j in rings + 1:
		for i in ways + 1:
			var a := TAU * i / ways; var b := PI * j / rings; var n := Vector3(sin(b) * cos(a), cos(b), sin(b) * sin(a)); st.add_vertex(n * .5 * (1.0 + .34 * noise.get_noise_3dv(n * 1.4)) * Vector3(1.0, .82, .92))
	for j in rings: for i in ways: var q := j * (ways + 1) + i; for k in [q, q + 1, q + ways + 2, q, q + ways + 2, q + ways + 1]: st.add_index(k)
	st.generate_normals(); return st.commit()
func _chip() -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); for q in [Vector3(-.5, 0, -.35), Vector3(.62, 0, -.10), Vector3(-.12, 0, .55)]: st.set_normal(Vector3.UP); st.add_vertex(q)
	return st.commit()
func dent_setup() -> void:
	_dent = Flood._shader("dent"); var n := flood._many(self, 26, _dent); var q := PlaneMesh.new(); q.size = Vector2.ONE; n.multimesh.mesh = q; _dents = n.multimesh; for i in 26: _dents.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * .001), Vector3(0, -5, 0)))

## A stone comes through the glass here, and takes this much of it along.
func punch(z: float, y: float, wide: float) -> int:
	var i := 0; while i < HOLES and holes[i].w > 0.0 and absf(holes[i].x - z) + absf(holes[i].y - y) > .02: i += 1
	if i >= HOLES: return HOLES - 1
	holes[i] = Vector4(z, y, wide, 1.0 + i * 1.37); var n := 0; for q in holes: if q.w > 0.0: n += 1
	pane.set_shader_parameter("holes", holes); pane.set_shader_parameter("many", n); if wide > 0.0: _throw(i, Vector3(1.93, y, z), Vector3(-2.6, .2, 0), clampf(wide * 22.0, .25, 1.0))
	return i
## All that was left of it comes in at once.
func out() -> void:
	for k in 5: _throw(HOLES + k, Vector3(1.92, 1.70 + .05 * k, -2.28 + .19 * k), Vector3(-2.2 - .4 * k, .3, .3 - .1 * k), 1.0)
func _throw(k: int, from: Vector3, way: Vector3, much: float) -> void: _born[k] = Vector4(from.x, from.y, from.z, _now); _way[k] = Vector4(way.x, way.y, way.z, much); _bits.set_shader_parameter("born", _born); _bits.set_shader_parameter("way", _way)

## One is thrown at this place, out of that hole, this fast.
func at(goal: Vector3, hole: int, fast: float, size := .0) -> void:
	var from := Vector3(1.90, holes[hole].y, holes[hole].x); var d := goal - from; var t := d.length() / fast; _send(from, d / t + Vector3(0, 4.9 * t, 0), size if size > 0.0 else _s[_next])
func _send(from: Vector3, v: Vector3, size: float) -> void: _p[_next] = from; _v[_next] = v; _s[_next] = size; _state[_next] = 1; _next = (_next + 1) % COUNT; _moves = 300

func update(dt: float, eye: Vector3, hands: Array[Hand]) -> void:
	_now += dt; _bits.set_shader_parameter("now", _now); _owe += rate * dt; _hurt -= dt; dt = minf(dt, .034)
	while _owe > 1.0:
		_owe -= 1.0; var open := []; for q in holes: if q.w > 0.0 and q.z > .010: open.append(q)
		if open.is_empty(): continue
		var q: Vector4 = open.pick_random(); _send(Vector3(1.90, q.y + randf_range(-.3, .3) * q.z, q.x + randf_range(-.3, .3) * q.z), Vector3(randf_range(-5.2, -1.8), randf_range(-.8, 1.0), randf_range(-1.3, 1.5)), minf(_s[_next], maxf(q.z * 1.7, .018)))
	if flood.puddle > 5.0 and flood.level < 1.45 and _p[0].y > -4.0: _moves = maxi(_moves, 2)
	if _moves <= 0: return
	_moves -= 1
	for i in COUNT:
		var q := _p[i]; if q.y < -4.0: continue
		var v := _v[i]; if v.length_squared() < 1e-5 and flood.puddle <= 5.0: continue              # it lies there
		var r := _s[i] * .5; v.y -= 9.8 * dt; q += v * dt; var low := 0.0; var on := ""
		if q.x > 1.19 and q.x < 1.82 and q.z > -2.45 and q.z < -1.13 and _p[i].y > .80: low = .912; on = "lid"
		elif q.x > .54 and q.x < 1.02 and q.z > -.66 and q.z < .16 and _p[i].y > .80: low = .922; on = "bench"
		var w := flood.height(Vector2(q.x, q.z)) - r * .6 if flood.puddle > 5.0 else -1.0
		if _state[i] == 1:
			var got := _hits(i, q, v, r, eye, hands); if got != Vector3.ZERO: v = got; q += v * dt
		if q.y < low + r and v.y < 0.0 and w < low:
			var hard := -v.y; if hard > 1.3 and randf() < (.9 if r > .02 else .30): _lands(q, hard, r, on)
			if r > .021 and hard > 3.4 and _state[i] < 3 and randf() < .75: _bursts(i, q, v); r = _s[i] * .5; v = _v[i]
			else: v = Vector3(v.x * .66, hard * (.30 if on == "" else .38), v.z * .66)
			q.y = low + r; if absf(v.y) < .30: v = Vector3(v.x * exp(-dt * 5.0), 0, v.z * exp(-dt * 5.0))
			if v.length_squared() < 4e-4: v = Vector3.ZERO
			else: _moves = maxi(_moves, 40)
		elif v.y < -.05 or v.length_squared() > .01: _moves = maxi(_moves, 40)
		if q.y < w: q.y = lerpf(q.y, w, 1.0 - exp(-dt * 8.0)); v = Vector3(v.x * .96, 0, v.z * .96)
		if q.x < -2.36: q.x = -2.36; v.x = absf(v.x) * .4
		if q.z > 1.46: q.z = 1.46; v.z = -absf(v.z) * .4
		var c := Vector2(q.x + .42, q.z + .46); if c.length() < .046 + r: var n := c.normalized() * (.046 + r); q.x = n.x - .42; q.z = n.y - .46; v = Vector3(-v.x, v.y, -v.z) * .35
		_p[i] = q; _v[i] = v; multimesh.set_instance_transform(i, Transform3D(Basis(Vector3(.3, .8, .5).normalized(), i * 1.3 + (q.x + q.z) * 14.0).scaled(Vector3.ONE * _s[i]), q))

func _lands(q: Vector3, hard: float, r: float, on: String) -> void:
	_which = (_which + 1 + randi() % 5) % 6; var loud := minf(hard, 5.5) + (r - .015) * 260.0
	if on == "lid" and hard > 2.0:
		Snd.play("st_lid%d" % (_which % 3), q, -12.0 + loud, "World", 1.4, randf_range(.88, 1.12))
		if r > .013 and hard > 2.6:
			_dents.set_instance_transform(_dented % 26, Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * r * randf_range(2.6, 3.6)), Vector3(clampf(q.x, 1.24, 1.76), .9135 + .0002 * (_dented % 5), q.z)))
			_dented += 1; struck.emit("lid", q, hard, null)
	else: Snd.play("st_stone%d" % _which, q, -14.0 + loud, "World", 1.0, clampf(1.25 - r * 12.0, .7, 1.2) * randf_range(.94, 1.06))
## Too big and too fast for concrete: it flies apart, and what flies on is small.
func _bursts(i: int, q: Vector3, v: Vector3) -> void:
	Snd.play("st_burst%d" % (randi() % 3), q, -4.0, "World", 1.4, randf_range(.9, 1.1)); _state[i] = 3; var big := _s[i]; _s[i] = big * .55; _v[i] = Vector3(v.x * .5, 1.1, v.z * .5)
	for k in 5: var a := TAU * (k + randf()) / 5.0; _send(q + Vector3(cos(a), .3, sin(a)) * big * .3, Vector3(cos(a) * 1.3 + v.x * .35, randf_range(.7, 1.9), sin(a) * 1.3 + v.z * .35), big * randf_range(.20, .38)); _state[(_next + COUNT - 1) % COUNT] = 3

## Does it hit you, or something that breaks? Then this is how it goes on from there.
func _hits(i: int, q: Vector3, v: Vector3, r: float, eye: Vector3, hands: Array[Hand]) -> Vector3:
	var fast := v.length(); if fast < 2.2: return Vector3.ZERO
	var away := Vector3.ZERO; var what := ""; var who: Hand = null; var d := q - (eye - Vector3(0, .02, 0)); if d.length() < .125 + r: away = d; what = "head"
	if what == "": var b := Vector3(q.x - eye.x, 0, q.z - eye.z); if b.length() < .19 + r and q.y < eye.y - .15 and q.y > eye.y - 1.0: away = b; what = "body"
	if what == "": for h in hands: if h.seen and q.distance_to(h.palm()) < .075 + r: away = q - h.palm(); what = "hand"; who = h
	if what == "":
		for id: String in jars.keys():
			if q.distance_to(jars[id]) > .075 + r: continue
			_state[i] = 2; if _thrown < LOTS: _throw(_thrown, jars[id], Vector3(.7, .4, .3), 1.0); _thrown += 1
			jars.erase(id); struck.emit(id, q, fast, null); return v * .25
		return Vector3.ZERO
	_state[i] = 2; away = away.normalized(); if _hurt <= 0.0: _hurt = .45; struck.emit(what, q, fast * _s[i] / .03, who)
	return (v - away * 1.4 * minf(v.dot(away), 0.0)) * .28 + away * .5
func melt() -> void: visible = false
func shine(much: float) -> void: (material_override as ShaderMaterial).set_shader_parameter("lit", much); _bits.set_shader_parameter("lit", much)
## What is left of a jar: the foot of it with an edge like teeth, what was in it, and that running over the board and down.
func broken(n: MeshInstance3D) -> void:
	var a := n.mesh.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var no: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var ta: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var box := n.mesh.get_aabb(); var mid := box.get_center(); var wide := box.size.x * .5
	var edge := func(q: Vector3) -> float: var g := atan2(q.z - mid.z, q.x - mid.x); return box.position.y + box.size.y * (.38 + .13 * sin(g * 2.0 + mid.x * 9.0) + .10 * absf(fposmod(g * 2.2, 2.0) - 1.0))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, ix.size(), 3):
		var over := 0; for k in 3: if v[ix[i + k]].y > edge.call(v[ix[i + k]]): over += 1
		if over == 3: continue
		for k in 3: var j := ix[i + k]; st.set_normal(no[j]); st.set_uv(uv[j]); st.set_tangent(Plane(ta[j * 4], ta[j * 4 + 1], ta[j * 4 + 2], ta[j * 4 + 3])); st.add_vertex(Vector3(v[j].x, minf(v[j].y, edge.call(v[j])), v[j].z))
	n.mesh = st.commit(); var wet := StandardMaterial3D.new(); wet.albedo_color = Color(.115, .040, .016); wet.roughness = .07; wet.metallic_specular = .8
	# the inside of it, and the puddle: neither of them is round
	var r := RandomNumberGenerator.new(); r.seed = int(mid.x * 1000.0) + 5; var foot := box.position.y + .0014
	for q in [[wide * .95, box.position.y + box.size.y * .20, .02, 0.0], [wide * 1.75, foot, .30, .35]]:
		st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var rim := []; for i in 22: var g := TAU * i / 22.0; rim.append(Vector3(mid.x + cos(g) * q[0] * (1.0 + q[2] * (r.randf() - .5)), q[1], mid.z + sin(g) * q[0] * (1.0 + q[2] * (r.randf() - .5)) + q[3] * wide))
		for i in 22: for k in [Vector3(mid.x, q[1] + .0006, mid.z), rim[i], rim[(i + 1) % 22]]: st.set_normal((Vector3.UP + (k - Vector3(mid.x, q[1], mid.z)) * 4.0).normalized()); st.add_vertex(k)
		var m := Build.mesh(n, st.commit(), Vector3.ZERO, wet); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
