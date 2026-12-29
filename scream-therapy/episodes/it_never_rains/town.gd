class_name Town
extends Node3D
## The neighbourhood from above. It is only there for the half minute in which you are.

const ROW := 62.0
const LOT := 22.0
const CROSS := 132.0
const REACH := 330.0
var ground: ShaderMaterial
var small: ShaderMaterial
var _track := Vector2(.418, -.908)

func setup(h: StormHouse) -> void:
	ground = Flood._shader("town"); small = Flood._shader("town"); ground.set_shader_parameter("land", 1.0)
	for m in [ground, small]: m.set_shader_parameter("cloud", load("res://art/cloud.png")); m.set_shader_parameter("fires", Breakup.fires()); h.skies.append(m)
	# the ground starts where the mud round the basement ends
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var ways := 48; var rings := [40.0, 60.0, 100.0, 180.0, 460.0]
	for q: float in rings: for i in ways + 1: var a := TAU * i / ways; st.set_normal(Vector3.UP); st.set_color(Color.WHITE); st.set_uv(Vector2.ZERO); st.add_vertex(Vector3(cos(a) * q - .275, .75, sin(a) * q - 1.1))
	for j in rings.size() - 1: for i in ways: var q := j * (ways + 1) + i; for k in [q, q + ways + 2, q + 1, q, q + ways + 1, q + ways + 2]: st.add_index(k)
	_show(Build.mesh(self, st.commit(), Vector3.ZERO, ground))
	var r := RandomNumberGenerator.new(); r.seed = 77; var homes := []; var trees := []; var cars := []; var lights := []; var bits := []
	for k in range(-5, 6): for side in [-1, 1]: for i in range(-15, 16):
		var at := Vector3(i * LOT, .75, -17.0 + ROW * k + 13.0 * side); var flat := Vector2(at.x, at.z); var away := flat.length()
		if away > REACH or absf(at.x - 62.0 - CROSS * roundf((at.x - 62.0) / CROSS)) < 10.0: continue
		var hit := _scar(flat); var turn := 0.0 if side < 0 else PI
		if hit > .5:
			for _n in 5: bits.append([Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3(1, 0, 0), r.randfn(0.0, .35)) * Basis.from_scale(Vector3(r.randf_range(.8, 5.0), .25, r.randf_range(.5, 3.0))), at + Vector3(r.randfn(0.0, 5.0), .2, r.randfn(0.0, 5.0))), Color(.20, .16, .12).lerp(Color(.34, .30, .26), r.randf())])
			continue
		if away < 30.0: continue                                # those are there already, and in more detail
		var c: Color = [Color(.36, .34, .30), Color(.22, .28, .32), Color(.33, .27, .20), Color(.38, .38, .37), Color(.27, .31, .25)][r.randi() % 5]; homes.append([Transform3D(Basis(Vector3.UP, turn + r.randfn(0.0, .02)) * Basis.from_scale(Vector3(r.randf_range(.85, 1.15), r.randf_range(.9, 1.15), r.randf_range(.9, 1.1))), at), c])
		if r.randf() < .8: trees.append([Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3(1, 0, 0), r.randfn(0.0, .16)) * Basis.from_scale(Vector3.ONE * r.randf_range(.6, 1.25)), at + Vector3(r.randf_range(-9, 9), 0, 13.0 * side + r.randf_range(-3, 4))), Color(.045, .060, .022).lerp(Color(.085, .085, .035), r.randf())])
		if r.randf() < .55:
			var car := Transform3D(Basis(Vector3.UP, r.randfn(0.0, .06)), at + Vector3(7.6, 0, -8.0 * side)); cars.append([car, Color.from_hsv(r.randf(), r.randf() * .45, r.randf_range(.05, .32))]); if r.randf() < .16: lights.append([car, Color(1.0, .42, .06)])
	for i in 7: var c := Transform3D(Basis(Vector3.UP, PI * .5), Vector3(-120.0 + i * 5.7, .75, -17.0 + ROW * 2.0 + 1.8 * (i % 2))); cars.append([c, Color(.30, .30, .32)]); lights.append([c, Color(1.0, .05, .04) if i % 2 == 0 else Color(.10, .20, 1.0)])
	_many(_home(), homes); _many(_tree(), trees); _many(_box(Vector3(1.8, 1.35, 4.4), 0.0), cars); _many(_lamps(), lights); _many(_box(Vector3.ONE, 0.0), bits); visible = false

func _scar(p: Vector2) -> float: var along := p.dot(_track); var off := p.dot(Vector2(-_track.y, _track.x)) + 9.0 * sin(along * .021); return smoothstep(27.0, 17.0, absf(off)) * smoothstep(-34.0, -14.0, along)
func _show(g: GeometryInstance3D) -> void: g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.extra_cull_margin = 40.0
func _many(mesh: Mesh, all: Array) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = mesh; mm.instance_count = all.size(); for i in all.size(): mm.set_instance_transform(i, all[i][0]); mm.set_instance_color(i, all[i][1])
	var g := MultiMeshInstance3D.new(); g.multimesh = mm; g.material_override = small; add_child(g); _show(g); if Snd.trace: print("TOWN %d of %d triangles" % [all.size(), mesh.get_faces().size() / 3])

## Flat faces. What they are made of goes along in the first texture coordinate: 0 anything, 1 a wall with windows in it, 2 and up a light that blinks.
func _face(st: SurfaceTool, q: Array, what: float, c := Color.WHITE) -> void:
	var n: Vector3 = (q[2] - q[0]).cross(q[1] - q[0]).normalized(); for k in range(1, q.size() - 1): for v: Vector3 in [q[0], q[k], q[k + 1]]: st.set_normal(n); st.set_color(c); st.set_uv(Vector2(what, 0)); st.add_vertex(v)
func _hull(st: SurfaceTool, a: Vector3, b: Vector3, what: float, c := Color.WHITE) -> void:
	var v := func(x: int, y: int, z: int) -> Vector3: return Vector3(b.x if x else a.x, b.y if y else a.y, b.z if z else a.z)
	for q in [[[0, 0, 1], [0, 1, 1], [1, 1, 1], [1, 0, 1]], [[1, 0, 0], [1, 1, 0], [0, 1, 0], [0, 0, 0]], [[1, 0, 1], [1, 1, 1], [1, 1, 0], [1, 0, 0]], [[0, 0, 0], [0, 1, 0], [0, 1, 1], [0, 0, 1]], [[0, 1, 1], [0, 1, 0], [1, 1, 0], [1, 1, 1]]]: _face(st, q.map(func(k): return v.call(k[0], k[1], k[2])), what, c)
func _start() -> SurfaceTool: var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); return st
func _box(size: Vector3, what: float) -> Mesh: var st := _start(); _hull(st, Vector3(-size.x * .5, 0, -size.z * .5), Vector3(size.x * .5, size.y * .55, size.z * .5), what); _hull(st, Vector3(-size.x * .44, size.y * .55, -size.z * .26), Vector3(size.x * .44, size.y, size.z * .30), what, Color(.25, .27, .30)); return st.commit()
func _lamps() -> Mesh:
	var st := _start(); for x: float in [-.7, .7]: for z: float in [-2.25, 2.25]: _hull(st, Vector3(x - .22, .5, z - .12), Vector3(x + .22, .85, z + .12), 2.0 + .1 * float(z > 0))
	return st.commit()
func _home() -> Mesh:
	var st := _start(); var roof := Color(.30, .27, .26); _hull(st, Vector3(-5.5, 0, -4.2), Vector3(5.5, 3.3, 4.2), 1.0); _hull(st, Vector3(2.0, 0, -7.2), Vector3(8.2, 2.8, -1.0), 1.0)
	for g in [[-6.0, 6.0, -4.8, 4.8, 3.2, 2.6], [1.6, 8.6, -7.6, -.6, 2.7, 1.5]]:
		var m: float = (g[2] + g[3]) * .5; var a := Vector3(g[0], g[4], g[2]); var b := Vector3(g[1], g[4], g[2]); var c := Vector3(g[1], g[4], g[3]); var d := Vector3(g[0], g[4], g[3]); var e := Vector3(g[0], g[4] + g[5], m); var f := Vector3(g[1], g[4] + g[5], m)
		_face(st, [b, f, e, a], 0.0, roof); _face(st, [d, e, f, c], 0.0, roof); _face(st, [c, f, b], 0.0); _face(st, [a, e, d], 0.0)
	_hull(st, Vector3(-3.2, 4.2, .2), Vector3(-2.4, 6.7, 1.0), 0.0, Color(.6, .35, .28)); return st.commit()
func _tree() -> Mesh:
	var st := _start(); _hull(st, Vector3(-.18, 0, -.18), Vector3(.18, 3.0, .18), 0.0, Color(1.4, 1.0, .9)); var s := SphereMesh.new(); s.radius = 2.7; s.height = 5.6; s.radial_segments = 9; s.rings = 5; var f := s.get_faces(); var noise := FastNoiseLite.new(); noise.frequency = .55
	for i in range(0, f.size(), 3):
		var q := []; for k in 3: var v := f[i + k]; q.append(v * (1.0 + .55 * noise.get_noise_3dv(v * 2.0)) + Vector3(0, 5.0, 0))
		_face(st, q, 0.0, Color.WHITE * (.8 + .4 * float((i / 3) % 3) * .5))
	return st.commit()
