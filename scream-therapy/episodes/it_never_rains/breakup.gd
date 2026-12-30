class_name Breakup
extends Node3D
## The basement walls, block by block. They stand in for the flat ones only once they have to come apart, and look exactly the same until then.

const THICK := .19
const SIDES := ["right", "end", "left", "back"]
var house: StormHouse
var flat: Array[Node3D] = []             # the walls as they were
var bits := {"right": [], "end": [], "left": [], "back": []}
var land: MeshInstance3D
var town := []                           # what still stands out there
var waste: ShaderMaterial
var high: Callable                       # how high the ground is
var _air := []
var _now := 0.0

func setup(h: StormHouse) -> void:
	house = h; var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://episodes/it_never_rains/rooms.json")); var span: float = d.span; var m := house._mat("storm_block", "storm_shade", StormHouse.TINT.block); var r := RandomNumberGenerator.new(); r.seed = 21
	var seeds := {}; for s in SIDES: seeds[s] = []; for i in 7: seeds[s].append(Vector2((i + .5) / 7.0 * 5.6 - 3.9 + r.randf_range(-.25, .25) if s in ["right", "left"] else (i + .5) / 7.0 * 4.6 - 2.6 + r.randf_range(-.2, .2), 1.55 if i % 2 == 0 else .55))
	var st := {}
	for w: Array in d.walls:
		if w[0] != "cellar" or w[1] != "block": continue
		var n := house._v(w[8]); var o := house._v(w[3]); var u := house._v(w[4]); var side: String = "right" if n.x < -.5 else "left" if n.x > .5 else "end" if n.z > .5 else "back"
		var u0 := o.dot(u); var u1: float = u0 + w[6]; var y0 := o.y; var y1: float = y0 + w[7]; var row := int(floor(y0 / .2 + .001))
		while row * .2 < y1 - .001:
			var off := .2 if posmod(row, 2) == 0 else 0.0; var a0 := maxf(row * .2, y0); var a1 := minf(row * .2 + .2, y1); var k := int(floor((u0 - off) / .4 + .001))
			while k * .4 + off < u1 - .001:
				var b0 := maxf(k * .4 + off, u0); var b1 := minf(k * .4 + off + .4, u1); var c := Vector2((b0 + b1) * .5, (a0 + a1) * .5); var best := 0; var far := INF
				for i in seeds[side].size(): var q: float = c.distance_to(seeds[side][i]) + .16 * sin(k * 7.3 + row * 3.1 + i); if q < far: far = q; best = i
				var key := [side, best]; if not st.has(key): var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); st[key] = t
				_block(st[key], o, u, n, u0, Vector4(b0, b1, a0, a1), w, span); k += 1
			row += 1
	for key: Array in st:
		var t: SurfaceTool = st[key]; t.generate_tangents(); var mesh := t.commit(); var c := mesh.get_aabb().get_center(); var hub := Node3D.new(); add_child(hub); hub.position = c; var g := Build.mesh(hub, mesh, -c, m); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; bits[key[0]].append(hub)
	for s in SIDES: bits[s].sort_custom(func(a, b): return a.position.y > b.position.y)
	for n: MeshInstance3D in house.cellar.get_children(): if n.has_meta("wall") and n.get_meta("wall") == "block": flat.append(n)
	_outside(r); _burn(); visible = false

func _block(t: SurfaceTool, o: Vector3, u: Vector3, n: Vector3, u0: float, b: Vector4, w: Array, span: float) -> void:
	var at := func(x: float, y: float, z: float) -> Vector3: return o + u * (x - u0) + Vector3(0, y - o.y, 0) - n * z
	var side := func(q: Array, normal: Vector3) -> void:
		var flip := (q[1][0] - q[0][0] as Vector3).cross(q[2][0] - q[0][0]).dot(normal) > 0.0
		for i in ([0, 2, 1, 0, 3, 2] if flip else [0, 1, 2, 0, 2, 3]): var p: Vector3 = q[i][0]; var l: Vector2 = q[i][1]; t.set_normal(normal); t.set_uv(Vector2(l.x, -l.y) / 1.2); t.set_uv2((Vector2(w[9], w[10]) + Vector2(clampf(l.x - u0, 0.0, w[6]), clampf(l.y - o.y, 0.0, w[7]))) / span); t.add_vertex(p)
	var c := [Vector2(b.x, b.z), Vector2(b.y, b.z), Vector2(b.y, b.w), Vector2(b.x, b.w)]; side.call(c.map(func(q): return [at.call(q.x, q.y, 0.0), q]), n); side.call(c.map(func(q): return [at.call(q.x, q.y, THICK), q]), -n)
	for i in 4:
		var p: Vector2 = c[i]; var q: Vector2 = c[(i + 1) % 4]; var out: Vector3 = (Vector3(0, -1, 0) if i == 0 else u if i == 1 else Vector3(0, 1, 0) if i == 2 else -u); var in_: Vector2 = (((c[0] as Vector2) + c[2]) * .5 - p).normalized() * .04
		side.call([[at.call(p.x, p.y, 0.0), p], [at.call(q.x, q.y, 0.0), q], [at.call(q.x, q.y, THICK), q + in_ * 2.0], [at.call(p.x, p.y, THICK), p + in_ * 2.0]], out)

## The street after the first half of it: mud, a slope where the walls were, houses that are not going to stay.
func _outside(r: RandomNumberGenerator) -> void:
	waste = Flood._shader("waste"); waste.set_shader_parameter("cloud", load("res://art/cloud.png")); house.skies.append(waste); waste.set_shader_parameter("fires", fires()); var noise := FastNoiseLite.new(); noise.frequency = .35; noise.seed = 4
	high = func(x: float, z: float) -> float:
		var d := Vector2(maxf(maxf(-2.55 - x, x - 2.0), 0.0), maxf(maxf(-3.85 - z, z - 1.65), 0.0)).length(); return -.25 + 1.62 * smoothstep(0.0, 4.5, d) + noise.get_noise_2d(x * 2.0, z * 2.0) * .32 * smoothstep(0.0, 1.0, d) + noise.get_noise_2d(x * .3, z * .3) * 1.1 * smoothstep(5.0, 20.0, d)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var rings := 34; var ways := 64
	for j in rings + 1:
		var f := j / float(rings); var grow := pow(f, 2.2) * 44.0
		for i in ways + 1: var a := TAU * i / ways; var v := Vector2(cos(a), sin(a)); var box := minf(2.10 / maxf(absf(v.x), .001), 2.60 / maxf(absf(v.y), .001)); var q := Vector2(-.275, -1.1) + v * (box + grow); st.add_vertex(Vector3(q.x, high.call(q.x, q.y), q.y))
	for j in rings: for i in ways: var q := j * (ways + 1) + i; for k in [q, q + ways + 2, q + 1, q, q + ways + 1, q + ways + 2]: st.add_index(k)
	st.generate_normals(); land = Build.mesh(self, st.commit(), Vector3.ZERO, waste); land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var all := house._open("storm_yard"); var hm: Mesh = all.find_child("house", true, false).mesh; var pole: Mesh = all.find_child("pole", true, false).mesh; var wood := house._outside("storm_yard")
	for q in [[Vector3(17, 1.0, -13), -.9, hm, .06], [Vector3(-19, 1.0, -9), 1.0, hm, -.10], [Vector3(-6, 1.0, 21), 3.2, hm, .12], [Vector3(9, .8, -17), .3, pole, .32], [Vector3(-10, .8, -15), -.2, pole, -.24], [Vector3(13, .8, 10), 1.2, pole, .20]]:
		var n := Build.mesh(self, q[2], q[0], wood); n.basis = Basis(Vector3(0, 0, 1), q[3]) * Basis(Vector3.UP, q[1]); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; town.append(n)
	var hot := Build.mesh(self, hm, Vector3(-27, 1.0, -23), wood); hot.rotation.y = .5; hot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	all.free()
	var few := [[house.parts.f_plank0.mesh, 46, 1.0], [house.parts.f_plank1.mesh, 40, 1.1], [house.bits[1].mesh, 9, 1.0], [house.bits[9].mesh, 7, .8], [house.parts.f_sheet.mesh, 10, 1.4]]
	for q in few:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = q[0]; mm.instance_count = q[1]; var g := MultiMeshInstance3D.new(); g.multimesh = mm; g.material_override = house._outside("storm_floor" if q[2] == 1.0 and q[1] < 10 or q[1] == 7 else "storm_adrift", Vector3.ONE * .7); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.custom_aabb = AABB(Vector3(-30, -2, -30), Vector3(60, 8, 60)); add_child(g); var c: Vector3 = (q[0] as Mesh).get_aabb().get_center()
		for i in q[1]: var a := r.randf() * TAU; var f := 3.6 + 17.0 * pow(r.randf(), 1.4); var at := Vector3(cos(a) * f - .3, 0, sin(a) * f - 1.0); at.y = high.call(at.x, at.z) + r.randf_range(-.02, .12); var b := Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3(1, 0, 0), r.randfn(0.0, .22)) * Basis(Vector3(0, 0, 1), r.randfn(0.0, .30)) * Basis.from_scale(Vector3.ONE * q[2] * r.randf_range(.8, 1.25)); mm.set_instance_transform(i, Transform3D(b, at - b * c))

const FIRES := [[-27.0, -21.0, 8.0], [31.0, -30.0, 9.0], [-36.0, 16.0, 9.0], [16.0, 37.0, 8.0], [66.0, -92.0, 11.0], [-88.0, -66.0, 10.0], [-66.0, 58.0, 10.0], [110.0, 32.0, 11.0], [22.0, -154.0, 12.0], [-154.0, 20.0, 12.0], [176.0, -128.0, 13.0], [-132.0, -190.0, 13.0], [88.0, 156.0, 12.0], [-44.0, 218.0, 13.0], [220.0, 60.0, 14.0], [-220.0, -92.0, 14.0]]
var blaze: ShaderMaterial
func _burn() -> void:
	blaze = Flood._shader("blaze"); blaze.set_shader_parameter("cloud", load("res://art/cloud.png")); house.skies.append(blaze); var q := QuadMesh.new(); q.size = Vector2(1, 1); q.center_offset = Vector3(0, .5, 0); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = q; mm.instance_count = FIRES.size()
	for i in FIRES.size(): var f: Array = FIRES[i]; mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(f[2] * 1.9, f[2] * 2.3, 1.0)), Vector3(f[0], .6, f[1])))
	var g := MultiMeshInstance3D.new(); g.multimesh = mm; g.material_override = blaze; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.custom_aabb = AABB(Vector3(-400, -5, -400), Vector3(800, 60, 800)); add_child(g)
static func fires() -> Array: return FIRES.slice(0, 10).map(func(f): return Vector4(f[0], f[1], f[2], 1.0))

## From here on they can go.
func ready_to_go() -> void: visible = true; for n in flat: n.visible = false
## One side of the basement: the top goes first. `loose` is how long each piece leans and grinds before it lets go. From half a second on it does not shoot off either: it is stone, and it has to be got moving.
func go(side: String, sec: float, loose := .30) -> void:
	var out := Vector3(1, 0, 0) if side == "right" else Vector3(-1, 0, 0) if side == "left" else Vector3(0, 0, -1) if side == "end" else Vector3(0, 0, 1); var i := 0
	for n in bits[side]: throw(n, sec * i / maxf(bits[side].size(), 1) + .02, loose, out * randf_range(2.0, 6.0) + Vector3(randf() - .5, 1.6, randf() - .5) * 3.0); i += 1
func throw(n: Node3D, after: float, loose: float, v: Vector3) -> void: _air.append({"n": n, "from": n.global_transform, "t": -after, "loose": loose, "v": v, "w": Vector3(randf() - .5, randf() - .5, randf() - .5) * 7.0, "mid": (n as MeshInstance3D).mesh.get_aabb().get_center() if n is MeshInstance3D else Vector3.ZERO, "off": Vector3.ZERO, "turn": Basis.IDENTITY})

func update(dt: float) -> void:
	_now += dt; if visible: waste.set_shader_parameter("now", _now)
	for i in range(_air.size() - 1, -1, -1):
		var q: Dictionary = _air[i]; q.t += dt; if q.t < 0.0: continue
		var f: Transform3D = q.from; var u: float = minf(q.t / q.loose, 1.0); var c: Vector3 = f * (q.mid as Vector3)
		var slow: bool = q.loose >= .5
		if u < 1.0:
			var g := u * u * (.6 + .4 * u); q.turn = Basis((q.w as Vector3).normalized(), (.22 if slow else .10) * g + (.004 + .010 * u) * sin(q.t * 70.0) * (.5 + .5 * sin(q.t * 9.0))); q.off = (q.v as Vector3).normalized() * (.20 if slow else .10) * g
		else:
			if slow and not q.has("go"): q.go = q.v; q.v = (q.v as Vector3).normalized() * .45
			var at: Vector3 = c + q.off; var k := smoothstep(0.0, 1.2, q.t - q.loose) if slow else 1.0; q.v += (Vector3(-at.z - .9, 0, at.x) * 1.5 * k + Vector3(0, lerpf(1.0, 11.0, k), 0)) * dt; if slow: q.v += (q.go as Vector3) * dt * 1.1 * k
			q.off += q.v * dt; q.turn = Basis((q.w as Vector3).normalized(), dt * (q.w as Vector3).length() * lerpf(.10, 1.0, k)) * q.turn
		q.n.global_transform = Transform3D(q.turn * f.basis, c + q.off - (q.turn * f.basis) * (q.mid as Vector3)); if (q.off as Vector3).length() > 34.0: q.n.visible = false; _air.remove_at(i)
