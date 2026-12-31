class_name StormHouse
extends Node3D
## The house: the basement as it is, with its floor above it, and the living room up there where it belongs, on the other side of the door at the top of the stairs.
## The basement's origin is where you stand in it, looking along -z up the stairs. The living room keeps its own measure, from your place on the sofa looking along -z at the television.

const DEN := Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)), Vector3(-1.37, 2.45, -6.42))
const UP := 2.45
const WALL := -3.7                              # the end wall of the basement, the one that is cracked
const SCREEN := Vector3(-.055, .86, -2.34)       # the middle of the picture, in the living room
const TV := Vector3(.02, .561, -2.56)
const LAMP := Vector3(1.04, .95, .03)
const PULL := Vector3(.734, .985, .062)           # the knob on the stairs' side, from the hinges
const BITS := 14
const LOOSE := ["sash", "cur0", "cur1", "sill", "bowl", "milk", "spoon", "ring", "mug", "coffee", "cray0", "cray1", "cray2", "photo", "clock", "baro", "pic0", "pic1", "pic2", "books", "book0", "book1", "book2", "vase", "cup0", "cup1", "rod"]      # what is not nailed down up there: see rattle.gd
const STUFF := {"block": "storm_block", "slab": "storm_slab", "plaster": "storm_wall", "lino": "lino", "carpet": "carpet", "panel": "storm_panel"}
const TINT := {"block": Vector3(.90, .89, .84), "slab": Vector3.ONE, "plaster": Vector3(1.0, .93, .76), "lino": Vector3(.95, .90, .80), "carpet": Vector3(1.15, 1.0, .62), "panel": Vector3(.92, .86, .78)}

var cellar := Node3D.new()                        # everything below, except what comes off
var shaft := Node3D.new()                         # the walls round the stairs, and the door frame
var den := Node3D.new()
var yard := Node3D.new()
var bits: Array[MeshInstance3D] = []              # the floor
var door: MeshInstance3D
var parts := {}                                   # everything that moves, by its name
var mats: Array[ShaderMaterial] = []
var upstairs: Array[ShaderMaterial] = []          # what the living room is made of
var skies: Array[ShaderMaterial] = []
var tube: ShaderMaterial
var shade: ShaderMaterial
var bulb: ShaderMaterial
var _all := {}

func setup() -> void:
	for n in [cellar, shaft, den]: add_child(n)
	den.transform = DEN; den.add_child(yard); _walls()
	var c := _open("storm_cellar"); var m := _mat("storm_cellar")
	for k in ["mesh", "stairs", "post", "props", "well", "laundry", "bench", "box", "shelf", "heater", "behind", "beam", "nail", "bulge", "frame", "lid", "bulb", "note", "peg"] + range(8).map(func(i): return "jar%d" % i): _take(c, k, m, cellar)
	# the nail and the peg are what you are looking for in there: worn bright, and not as dark as the post they are in
	for k in ["nail", "peg"]: parts[k].material_override = _mat("storm_cellar", "", Vector3(2.3, 2.15, 1.9))
	for k in ["box", "lid"]: parts[k].position.x -= .40                          # out from behind the hand rail
	_take(c, "case", m, shaft); door = _take(c, "door", m, self); bulb = _mat("storm_cellar"); parts.bulb.material_override = bulb; parts.bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; c.free()
	var f := _open("storm_floor"); m = _mat("storm_floor"); for i in BITS: bits.append(_take(f, "f%d" % i, m, self))
	f.free(); var d := _open("storm_den"); m = _mat("storm_den"); shade = _mat("storm_den")
	upstairs.append(m); for k in ["mesh", "sofa", "lamp", "shade", "second", "needle", "fan"] + LOOSE: _take(d, k, m if k != "shade" else shade, den, "den" if k == "mesh" else k)
	parts.shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; d.free()
	var t := _open("storm_tele"); m = _mat("storm_tele"); var tv := Node3D.new(); den.add_child(tv); tv.position = TV; parts.tv = tv; _take(t, "set", m, tv); tube = _shader("tube"); tube.set_shader_parameter("film", load("res://art/storm_film.png")); tube.set_shader_parameter("cards", load("res://art/storm_cards.png")); tube.set_shader_parameter("count", load("res://art/storm_count.png")); _take(t, "screen", tube, tv)
	for k in ["remote", "radio", "crank"]: _take(t, k, m, self)
	# and what is left of it when the house has gone: see _telly_up
	var w := _open("storm_wreck"); m = _mat("storm_wreck"); for k in ["tv", "ledge"]: _take(w, k, m, self, "wreck" if k == "tv" else k).visible = false
	w.free()
	parts.dome_mat = _mat("storm_tele"); _take(t, "dome", parts.dome_mat, parts.radio).transform = Transform3D.IDENTITY; t.free(); parts.dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parts.fridge = Build.model(den, "motel_fridge", _mat("motel_fridge", "", Vector3(1.0, .98, .92))); parts.fridge.position = Vector3(-2.74, 0, -2.62); _all_round(parts.fridge); _yard(); _hole(); _loft()

func _open(id: String) -> Node3D: return load("res://art/%s.glb" % id).instantiate()
## Takes one part out of a model, and puts it where it belongs.
func _take(all: Node3D, id: String, mat: Material, to: Node3D, name_ := "") -> MeshInstance3D:
	var q: MeshInstance3D = all.find_child(id, true, false); q.get_parent().remove_child(q); q.owner = null; to.add_child(q); q.material_override = mat; parts[name_ if name_ != "" else id] = q; return q
func _shader(id: String) -> ShaderMaterial: var q := ShaderMaterial.new(); q.shader = load("res://episodes/it_never_rains/%s.gdshader" % id); return q
## In the motel one side of the fridge stands against the wall, and nobody made it. Here it is seen: it gets the other side once more, the other way round, and the same laid over the top, under what stands there.
func _all_round(fridge: Node3D) -> void:
	var of: MeshInstance3D = fridge.find_children("*", "MeshInstance3D", true, false)[0]; var a := of.mesh.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, ix.size(), 3):
		var t := [ix[i], ix[i + 1], ix[i + 2]]; var n := (v[t[2]] - v[t[0]]).cross(v[t[1]] - v[t[0]]).normalized()
		if n.z > -.3 or maxf(v[t[0]].z, maxf(v[t[1]].z, v[t[2]].z)) > 1.032: continue
		for k: int in [t[0], t[2], t[1]]: st.set_normal(Vector3(n.x, n.y, -n.z)); st.set_uv(uv[k]); st.add_vertex(Vector3(v[k].x, v[k].y, 2.588 - v[k].z))
		if n.z > -.9: continue
		for k: int in [t[0], t[2], t[1]]: st.set_normal(Vector3.UP); st.set_uv(uv[k]); st.add_vertex(Vector3(v[k].x, 1.5515, 1.572 - (v[k].y - .06) / 1.47 * .545))
	st.generate_tangents(); var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = of.material_override; of.add_child(m)
func _mat(id: String, dim := "", tint := Vector3.ONE) -> ShaderMaterial:
	var q := _shader("storm"); for k in ["a", "n", "r"]: q.set_shader_parameter("tex_" + k, load("res://art/%s_%s.png" % [id, k]))
	if dim != "": q.set_shader_parameter("shade", load("res://art/%s.png" % dim))
	q.set_shader_parameter("tint", tint); mats.append(q); return q
func every(what: String, v: Variant) -> void: for q in mats: q.set_shader_parameter(what, v)
func lift(c: Color) -> void: for q in upstairs: q.set_shader_parameter("lift", Vector3(c.r, c.g, c.b))
func weather(what: String, v: Variant) -> void: for q in skies: q.set_shader_parameter(what, v)

func _walls() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://episodes/it_never_rains/rooms.json")); var span: float = d.span; var by := {}
	for w: Array in d.walls: by.get_or_add([w[0], w[1]], []).append(w)
	for k: Array in by:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for w: Array in by[k]:
			var o := _v(w[3]); var u := _v(w[4]); var v := _v(w[5]); var n := _v(w[8]); var flip := u.cross(v).dot(n) > 0.0; var flat := absf(n.y) > .5; var c := []
			for q in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: c.append([o + u * w[6] * q.x + v * w[7] * q.y, Vector2(w[6] * q.x, w[7] * q.y)])
			for i in ([0, 2, 1, 0, 3, 2] if flip else [0, 1, 2, 0, 2, 3]):
				var at: Vector3 = c[i][0]; var l: Vector2 = c[i][1]; var uv := Vector2(at.dot(u.abs()), at.z if flat else -at.y); st.set_normal(n); st.set_uv(uv / float(w[2])); st.set_uv2((Vector2(w[9], w[10]) + l) / span); st.add_vertex(at)
		st.generate_tangents(); var q := Build.mesh({"cellar": cellar, "shaft": shaft, "den": den}[k[0]], st.commit(), Vector3.ZERO, _mat(STUFF[k[1]], "storm_shade", TINT[k[1]])); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED; q.set_meta("wall", k[1]); if k[0] != "cellar": upstairs.append(q.material_override)
	_backs(d.walls); _skirt(); _cover()
func _v(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
## No wall in this house is a sheet of paper. There are boards on the far side of those round the stairs, and under the floor of the living room: once the ceiling hangs, and once the house comes apart, you get to see them.
func _backs(walls: Array) -> void:
	for g: String in ["shaft", "den"]:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var lo := Vector3.INF; var hi := -Vector3.INF; var deep := .095 if g == "shaft" else .045; var all := walls.filter(func(w): return w[0] == g)
		var corners := func(w: Array) -> Array: return [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)].map(func(q): return _v(w[3]) + _v(w[4]) * w[6] * q.x + _v(w[5]) * w[7] * q.y)
		for w in all: for c: Vector3 in corners.call(w): lo = lo.min(c); hi = hi.max(c)
		for w: Array in all:
			var n := _v(w[8]); var c: Array = corners.call(w); for i in 4:
				var q: Vector3 = c[i]; for a in 3: if absf(n[a]) < .5: if q[a] < lo[a] + .01 and not (a == 1 and g == "shaft"): q[a] -= deep
				else: if q[a] > hi[a] - .01: q[a] += deep
				c[i] = q - n * deep
			_face(st, c, -n)
		if g == "shaft":                 # and its lower edge
			for q in [[lo.x - deep, lo.x, lo.z - deep, hi.z + deep], [hi.x, hi.x + deep, lo.z - deep, hi.z + deep], [lo.x, hi.x, hi.z, hi.z + deep]]: _face(st, [Vector3(q[0], lo.y, q[2]), Vector3(q[1], lo.y, q[2]), Vector3(q[1], lo.y, q[3]), Vector3(q[0], lo.y, q[3])], Vector3.DOWN)
		st.generate_tangents(); Build.mesh(shaft if g == "shaft" else den, st.commit(), Vector3.ZERO, _mat("planks", "", Vector3(.80, .74, .66))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
## One flat side of something made of boards, corners in order, whichever way round.
func _face(st: SurfaceTool, c: Array, n: Vector3) -> void:
	var flip: bool = ((c[1] - c[0]) as Vector3).cross(c[3] - c[0]).dot(n) > 0.0; for i in ([0, 2, 1, 0, 3, 2] if flip else [0, 1, 2, 0, 2, 3]): var q: Vector3 = c[i]; st.set_normal(n); st.set_uv((Vector2(q.x, q.z) if absf(n.y) > .5 else Vector2(q.z if absf(n.x) > .5 else q.x, -q.y)) / 1.12); st.add_vertex(q)
## The rest of the house stands on that floor. Between its boards you do not see out into the night, you see the underside of what is on top of them.
func _cover() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var y := 2.31; var x0 := -2.40; var x1 := 1.85; var z0 := -3.70; var z1 := 1.50
	for q in [[x0, -.64, z0, z1], [.34, x1, z0, z1], [-.64, .34, -.48, z1]]: _face(st, [Vector3(q[0], y, q[2]), Vector3(q[1], y, q[2]), Vector3(q[1], y, q[3]), Vector3(q[0], y, q[3])], Vector3.DOWN)
	for q in [[Vector3(x0, 2.25, z0), Vector3(x0, 2.25, z1), Vector3.RIGHT], [Vector3(x1, 2.25, z0), Vector3(x1, 2.25, z1), Vector3.LEFT], [Vector3(x0, 2.25, z0), Vector3(x1, 2.25, z0), Vector3.BACK], [Vector3(x0, 2.25, z1), Vector3(x1, 2.25, z1), Vector3.FORWARD]]: var up := Vector3(0, y - 2.25, 0); _face(st, [q[0], q[1], (q[1] as Vector3) + up, (q[0] as Vector3) + up], q[2])
	st.generate_tangents(); parts.cover = Build.mesh(cellar, st.commit(), Vector3.ZERO, _mat("planks", "", Vector3(.50, .45, .38))); parts.cover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
## Behind the wall that gives way there is earth, and the thickness of the wall. Without them you would look out through the crack beside it.
const HOLE := [.50, 1.76, 2.06, -3.70]           # from, to, how high, and where the wall is: BULGE in the tool
func _hole() -> void:
	var x0: float = HOLE[0]; var x1: float = HOLE[1]; var y: float = HOLE[2]; var z: float = HOLE[3]; var d := .34; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_face(st, [Vector3(x0 - .3, -.1, z - d), Vector3(x1 + .3, -.1, z - d), Vector3(x1 + .3, y + .3, z - d), Vector3(x0 - .3, y + .3, z - d)], Vector3.BACK); st.generate_tangents()
	var all := Node3D.new(); cellar.add_child(all); parts.hole = all; Build.mesh(all, st.commit(), Vector3.ZERO, _mat("storm_slab", "", Vector3(.34, .24, .15)))
	st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_face(st, [Vector3(x0, 0, z), Vector3(x0, 0, z - d), Vector3(x0, y, z - d), Vector3(x0, y, z)], Vector3.RIGHT); _face(st, [Vector3(x1, 0, z), Vector3(x1, 0, z - d), Vector3(x1, y, z - d), Vector3(x1, y, z)], Vector3.LEFT); _face(st, [Vector3(x0, y, z), Vector3(x0, y, z - d), Vector3(x1, y, z - d), Vector3(x1, y, z)], Vector3.DOWN)
	st.generate_tangents(); Build.mesh(all, st.commit(), Vector3.ZERO, _mat("storm_block", "", Vector3(.62, .58, .50)))
	# and the piece itself is as thick as a wall
	st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var t := .19
	_face(st, [Vector3(x0, 0, z), Vector3(x0, 0, z - t), Vector3(x0, y, z - t), Vector3(x0, y, z)], Vector3.LEFT); _face(st, [Vector3(x1, 0, z), Vector3(x1, 0, z - t), Vector3(x1, y, z - t), Vector3(x1, y, z)], Vector3.RIGHT); _face(st, [Vector3(x0, y, z), Vector3(x0, y, z - t), Vector3(x1, y, z - t), Vector3(x1, y, z)], Vector3.UP)
	st.generate_tangents(); Build.mesh(parts.bulge, st.commit(), Vector3.ZERO, _mat("storm_block", "", Vector3(.62, .58, .50)))
	for i in 3: var b := Build.box(cellar, Vector3(0, -5, 0), Vector3(.39, .19, .19), _mat("storm_block", "", Vector3(.80, .78, .72))); parts["block%d" % i] = b
## The room on top of you. You only ever see it from below, through what has been torn out of its floor, and not for long.
const FAN := Vector3(-.25, 4.58, -1.35)
func _loft() -> void:
	var a := Vector3(-2.35, 2.47, -3.65); var b := Vector3(1.80, 4.90, 1.45); var all := Node3D.new(); add_child(all); parts.loft = all; all.visible = false
	for side in 5:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if side == 0: _face(st, [Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z), b, Vector3(a.x, b.y, b.z)], Vector3.DOWN)
		elif side < 3: var x := a.x if side == 1 else b.x; _face(st, [Vector3(x, a.y, a.z), Vector3(x, a.y, b.z), Vector3(x, b.y, b.z), Vector3(x, b.y, a.z)], Vector3.RIGHT if side == 1 else Vector3.LEFT)
		else: var z := a.z if side == 3 else b.z; _face(st, [Vector3(a.x, a.y, z), Vector3(b.x, a.y, z), Vector3(b.x, b.y, z), Vector3(a.x, b.y, z)], Vector3.BACK if side == 3 else Vector3.FORWARD)
		st.generate_tangents(); var m := _mat("storm_wall" if side == 0 else "storm_panel", "", TINT.plaster if side == 0 else TINT.panel); upstairs.append(m); Build.mesh(all, st.commit(), Vector3.ZERO, m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var d := _open("storm_den"); var m := _mat("storm_den"); upstairs.append(m); var hub := Node3D.new(); all.add_child(hub); hub.position = FAN + Vector3(0, .32, 0); parts.loft_fan = hub
	for k in [["rod", Vector3.ZERO], ["fan", Vector3(0, -.32, 0)], ["pic0", Vector3(.2, -.45, -2.60) - FAN + Vector3(0, 4.40, 0)]]: var q: MeshInstance3D = d.find_child(k[0], true, false); var n := Build.mesh(hub if k[0] != "pic0" else all, q.mesh, k[1] if k[0] != "pic0" else Vector3(.55, 4.42, a.z + .004), m); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; if k[0] == "fan": parts.loft_blades = n
	d.free()
## Three boards on edge round the hole the stairs come up through, behind the plaster. When the ceiling comes down a hand's breadth they are what you see in the gap.
func _skirt() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var y0 := 2.075; var y1 := UP
	for b in [AABB(Vector3(-.646, y0, -3.40), Vector3(.020, y1 - y0, 2.906)), AABB(Vector3(.326, y0, -3.40), Vector3(.020, y1 - y0, 2.906)), AABB(Vector3(-.646, y0, -.494), Vector3(.992, y1 - y0, .020))]:
		var a: Vector3 = b.position; var e: Vector3 = b.end
		for q in [[[a, Vector3(a.x, a.y, e.z), Vector3(a.x, e.y, e.z), Vector3(a.x, e.y, a.z)], Vector3.LEFT], [[Vector3(e.x, a.y, a.z), Vector3(e.x, a.y, e.z), e, Vector3(e.x, e.y, a.z)], Vector3.RIGHT], [[a, Vector3(e.x, a.y, a.z), Vector3(e.x, e.y, a.z), Vector3(a.x, e.y, a.z)], Vector3.FORWARD], [[Vector3(a.x, a.y, e.z), Vector3(e.x, a.y, e.z), e, Vector3(a.x, e.y, e.z)], Vector3.BACK], [[a, Vector3(e.x, a.y, a.z), Vector3(e.x, a.y, e.z), Vector3(a.x, a.y, e.z)], Vector3.DOWN]]: _face(st, q[0], q[1])
	st.generate_tangents(); parts.skirt = Build.mesh(shaft, st.commit(), Vector3.ZERO, _mat("planks", "", Vector3(.50, .40, .30))); parts.skirt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _outside(id: String, tint := Vector3.ONE) -> ShaderMaterial:
	var q := _shader("yard"); for k in ["a", "n", "r"]: if ResourceLoader.exists("res://art/%s_%s.png" % [id, k]): q.set_shader_parameter("tex_" + k, load("res://art/%s_%s.png" % [id, k]))
	q.set_shader_parameter("cloud", load("res://art/cloud.png")); q.set_shader_parameter("tint", tint); skies.append(q); return q
func _yard() -> void:
	var all := _open("storm_yard"); var hm: Mesh = all.find_child("house", true, false).mesh; var fm: Mesh = all.find_child("fence", true, false).mesh; var g := -.45
	for q in [[Vector3(3.6, g, -29), 0.0, Vector3(1.0, .97, .90)], [Vector3(-11.5, g, -30), .05, Vector3(.70, .86, .95)], [Vector3(19.5, g, -30), -.08, Vector3(1.0, .82, .66)]]: var h := Build.mesh(yard, hm, q[0], _outside("storm_yard", q[2])); h.rotation.y = q[1]
	var plain := _outside("storm_yard"); for i in 9: if i != 5: Build.mesh(yard, fm, Vector3(-8.1 + i * 2.4, g, -13.2), plain)
	for q in [["box", Vector3(5.0, g, -13.6), .0], ["pole", Vector3(8.4, g, -15.0), .1], ["pole", Vector3(-9.0, g, -15.0), -.05]]: var o := Build.mesh(yard, all.find_child(q[0], true, false).mesh, q[1], plain); o.rotation.y = q[2]
	all.free(); var lawn := _shader("lawn"); lawn.set_shader_parameter("cloud", load("res://art/cloud.png")); lawn.set_shader_parameter("home", Projection(DEN.affine_inverse())); skies.append(lawn); var pm := PlaneMesh.new(); pm.size = Vector2(90, 42); Build.mesh(yard, pm, Vector3(0, g, -24.5), lawn)
	var bowl: ShaderMaterial = lawn.duplicate(); bowl.set_shader_parameter("above", true); bowl.render_priority = -100; skies.append(bowl); var qm := QuadMesh.new(); qm.size = Vector2(150, 60); Build.mesh(yard, qm, Vector3(6, 20, -46), bowl)
	for n: GeometryInstance3D in yard.find_children("*", "GeometryInstance3D", true, false): n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.layers = 4

## How far the door stands open, 0 to about 1.6. It opens into the living room.
func open(a: float) -> void: door.transform = Transform3D(Basis(Vector3.UP, a), Vector3(-.546, UP + .006, -3.44)); _door = a
var _door := 0.0
func knob() -> Vector3: return door.global_transform * PULL
