class_name Hut
extends Node3D
## The stone hut behind the scarecrow. You stand at its origin with the shutters in front of you: hearth on your left, a small window on your right.
## The shutters are real: they push, and only your hands (or the bar) keep them shut.

const X0 := -1.95
const X1 := 1.75
const Z0 := -.62
const Z1 := 2.45
const EAVE := 2.08
const WIDE := 1.36                       # radians
const RIDGE := 2.92
const ZR := .915
const SLOT := Vector3(0, 1.36, -.584)    # where the bar lies: in the irons, across the front of both shutters

var p: Player
var ep: Episode
var leaf: Array[Node3D] = []
var angle := [1.15, 1.05]                # how far open each shutter is
var spin := [0.0, 0.0]
var push := 0.0                          # what is leaning on them
var barred := false
var assist := false                      # somebody else is holding them
var held := [false, false]               # by you
var bar: Node3D
var bar_hand: Hand = null
var bar_from: Transform3D
var bar_free := false                    # you may take it out again
var bar_out := false
var door: Node3D
var ajar := 0.0
var holes: Array = []                    # {node, open, where}
var lamp: Node3D
var lamp_light: OmniLight3D
var fire_light: OmniLight3D
var lamp_on := 1.0
var fire := 1.0
var moon_light: OmniLight3D              # what comes in by the roof, afterwards
var moon := 0.0
var swing := Vector2(.10, 0)
var swing_v := Vector2.ZERO
var glass := 0                           # 0 whole, 1 cracked, 2 worse, 3 gone
var panes: Array = []

var _wood: StandardMaterial3D
var _dark: StandardMaterial3D
var _roof: Node3D
var _pitch := atan2(RIDGE - EAVE, ZR - Z0)
var latched := false
var hooked := false                       # folded right back on their hooks. Nothing shuts them any more
var leaning := false                     # somebody else has a shoulder to them: they only jump about
var _side := {}                           # which face of a shutter a hand is on
var _flames: Array[ShaderMaterial] = []
var _embers: Array[MeshInstance3D] = []
var _bits := {}                          # name -> [material, age]
var _t := 0.0
var _knock := 0.0
var _rattle := 0.0

func setup(player: Player, episode: Episode) -> void:
	p = player; ep = episode; _wood = Mat.baked("planks", 1.0).duplicate() as StandardMaterial3D; _wood.albedo_color = Color(.62, .54, .46); _dark = _wood.duplicate() as StandardMaterial3D; _dark.albedo_color = Color(.40, .34, .29)
	var iron := Mat.plain(Color(.07, .07, .075), .5, .4); var still := Node3D.new(); add_child(still); var lime := ShaderMaterial.new(); lime.shader = load("res://episodes/birds_of_a_feather/stone.gdshader"); for k in ["a", "n", "r"]: lime.set_shader_parameter("tex_" + k, load("res://art/stone_%s.png" % k))
	lime.set_shader_parameter("tint", Color(.62, .66, .74)); lime.set_shader_parameter("inside", Z0 - .045); lime.set_shader_parameter("beyond", X1 + .14); Build.model(self, "hut", lime); var r := RandomNumberGenerator.new(); r.seed = 7
	for i in 14: Build.beam(still, Vector3(X0 - .02 + .132 + .268 * i, -.022 + r.randf() * .004, (Z0 + Z1) * .5 - .1), Vector3(.262, .04, Z1 - Z0 + .5), _dark, i % 8)
	_roof = Node3D.new(); add_child(_roof)
	for s: float in [-1.0, 1.0]:                                          # the roof: boards inside, iron outside
		var a := atan2(RIDGE - EAVE, ZR - Z0); var L := Vector2(RIDGE - EAVE, ZR - Z0).length() + .42; var mid := Vector3((X0 + X1) * .5, RIDGE - sin(a) * L * .5, ZR + s * cos(a) * L * .5); var n := Vector3(0, -cos(a), -s * sin(a)); var up := Vector3(0, sin(a), -s * cos(a))
		for i in 9: _plank(_roof, mid + up * ((i - 4) * L / 9.0), Vector3(X1 - X0 + .7, L / 9.0 - .008, .02), Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up)), i)
		var tin := Mat.baked("zinc", 1.0).duplicate() as StandardMaterial3D; tin.albedo_color = Color(.55, .50, .47); Build.panel(_roof, mid - n * .055, Vector2(X1 - X0 + 1.0, L + .10), -n, up, tin, Rect2(0, 0, 3.4, 1.7))
		for x in [-1.62, -.75, .05, .62, 1.45]: _plank(still, Vector3(x, 0, 0) + mid * Vector3(0, 1, 1) + n * .055, Vector3(.065, L - .3, .09), Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up)), int(x * 3.0 + 9.0) % 8)
	Build.merge(_roof)
	Build.beam(still, Vector3((X0 + X1) * .5, RIDGE - .10, ZR), Vector3(X1 - X0, .12, .07), _dark, 1)
	for x in [-.75, .62]: Build.beam(still, Vector3(x, 2.05, (Z0 + Z1) * .5), Vector3(.10, .13, Z1 - Z0 + .1), _dark, 2)
	Build.beam(still, Vector3(0, 1.86, Z0 - .13), Vector3(1.16, .12, .30), _dark, 3); Build.beam(still, Vector3(1.26, 1.99, Z0 - .13), Vector3(1.0, .12, .30), _dark, 4); Build.beam(still, Vector3(X0 + .02, .955, .14), Vector3(.16, .11, 1.30), _dark, 5)
	Build.beam(still, Vector3(X0 + .10, 1.018, .14), Vector3(.24, .032, 1.22), _wood, 6); Build.beam(still, Vector3(0, .968, Z0 - .16), Vector3(.84, .030, .40), _wood, 7); Build.beam(still, Vector3(1.26, .012, Z0 - .17), Vector3(.72, .03, .36), _dark, 0)
	for x in [-.415, .415]: Build.beam(still, Vector3(x, 1.39, Z0 - .10), Vector3(.045, .84, .10), _dark, 1)
	for x in [.885, 1.635]: Build.beam(still, Vector3(x, .97, Z0 - .12), Vector3(.05, 1.94, .11), _dark, 2)
	for x in [-.47, .47]: Build.beam(still, Vector3(x, SLOT.y - .035, Z0 + .035), Vector3(.030, .022, .11), iron); Build.beam(still, Vector3(x, SLOT.y, Z0 + .082), Vector3(.030, .09, .016), iron)
	# a table, a stool, two shelves and what is on them
	Build.beam(still, Vector3(-1.05, .735, 1.95), Vector3(.98, .034, .64), _wood, 3)
	for x in [-1.48, -.62]: for z in [1.69, 2.21]: Build.beam(still, Vector3(x, .36, z), Vector3(.055, .72, .055), _dark, 4)
	Build.tube(still, Vector3(-.09, .435, 1.39), Vector3(-.09, .470, 1.39), .165, _wood, 16)
	for k in 3: var a := k * 2.094; Build.tube(still, Vector3(-.09 + cos(a) * .15, 0, 1.39 + sin(a) * .15), Vector3(-.09 + cos(a) * .09, .44, 1.39 + sin(a) * .09), .015, _dark, 6)
	for y in [.955, 1.395]:
		Build.beam(still, Vector3(1.06, y, Z1 - .12), Vector3(1.16, .028, .23), _wood, 5)
		for x in [.62, 1.5]: Build.beam(still, Vector3(x, y - .08, Z1 - .05), Vector3(.03, .14, .10), _dark, 6)
	for q in [[.62, 1.41, .040, .10, Color(.62, .58, .50)], [.80, 1.41, .034, .085, Color(.24, .33, .30)], [1.34, 1.41, .055, .15, Color(.30, .12, .09)], [.70, .97, .06, .17, Color(.10, .11, .12)], [1.02, .97, .045, .12, Color(.45, .42, .36)], [1.46, .97, .05, .14, Color(.34, .28, .12)]]: Build.tube(still, Vector3(q[0], q[1], Z1 - .12), Vector3(q[0], q[1] + q[3], Z1 - .12), q[2], Mat.plain(q[4], .45), 14)
	for i in 5: var z := .95 + .10 * (i % 3) + .05 * (i / 3); Build.tube(still, Vector3(X0 + .06, .06 + .10 * (i / 3), z), Vector3(X0 + .52, .06 + .10 * (i / 3), z + .02), .048, _dark, 8)      # firewood
	Build.beam(still, Vector3(.30, .15, 2.10), Vector3(.52, .30, .36), _wood, 2); var rope := Mat.baked("rope", 1.0); for k in 5: Build.tube(still, Vector3(.30 + cos(k * 1.257) * .11, .32, 2.10 + sin(k * 1.257) * .11), Vector3(.30 + cos((k + 1) * 1.257) * .11, .32, 2.10 + sin((k + 1) * 1.257) * .11), .016, rope, 7)
	# the hearth
	var soot := Mat.plain(Color(.018, .016, .015), .95); Build.panel(still, Vector3(X0 - .505, .45, .14), Vector2(.96, .90), Vector3.RIGHT, Vector3.UP, soot); Build.panel(still, Vector3(X0 - .26, .895, .14), Vector2(.96, .52), Vector3.DOWN, Vector3.RIGHT, soot); Build.panel(still, Vector3(X0 - .15, .004, .14), Vector2(.98, .86), Vector3.UP, Vector3.RIGHT, Mat.plain(Color(.20, .19, .18), .9))
	for k in 6: Build.tube(still, Vector3(X0 - .40, .13, -.10 + k * .095), Vector3(X0 - .08, .13, -.10 + k * .095), .009, iron, 5)
	var log := Mat.plain(Color(.045, .035, .030), .95); for q in [[Vector3(-.34, .18, -.04), Vector3(-.12, .19, .30)], [Vector3(-.13, .18, .02), Vector3(-.32, .20, .36)], [Vector3(-.24, .27, -.02), Vector3(-.22, .25, .34)]]: Build.tube(still, Vector3(X0, 0, 0) + q[0], Vector3(X0, 0, 0) + q[1], .042, log, 8)
	Build.merge(still)
	for q in [[-.24, .15, .16, .34, .30], [-.20, .20, .06, .20, .22], [-.26, .20, .27, .22, .24]]:
		var m := ShaderMaterial.new(); m.shader = load("res://episodes/birds_of_a_feather/fire.gdshader"); m.set_shader_parameter("cloud", load("res://art/cloud.png")); var pl := QuadMesh.new(); pl.size = Vector2(q[3], q[4] * 1.5); pl.center_offset = Vector3(0, q[4] * .75, 0); var f := Build.mesh(self, pl, Vector3(X0 + q[0], q[1], q[2]), m); f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; f.custom_aabb = AABB(Vector3(-.5, -.5, -.5), Vector3(1, 1.5, 1)); _flames.append(m)
	for k in 5: _embers.append(ep.glow(self, Vector3(X0 - .30 + .05 * k, .155, .0 + .07 * k), .16, Color(1.0, .25, .05), .8))
	fire_light = Build.soft_light(self, Vector3(X0 + .28, .42, .16), Color(1.0, .46, .17), 1.6, 4.8); fire_light.light_specular = .4
	# the lamp
	lamp = Node3D.new(); add_child(lamp); lamp.position = Vector3(-.75, 1.985, 1.05); Build.tube(lamp, Vector3.ZERO, Vector3(0, -.10, 0), .003, iron, 4); Build.tube(lamp, Vector3(0, -.10, 0), Vector3(0, -.13, 0), .045, iron, 12); Build.tube(lamp, Vector3(0, -.275, 0), Vector3(0, -.315, 0), .058, Mat.plain(Color(.42, .30, .12), .35, .7), 14)
	for s in [-1.0, 1.0]: Build.tube(lamp, Vector3(.052 * s, -.13, 0), Vector3(.056 * s, -.28, 0), .003, iron, 4)
	var gl := Mat.glow(Color(1.0, .72, .36), 1.4); var bulb := Build.tube(lamp, Vector3(0, -.262, 0), Vector3(0, -.150, 0), .030, gl, 12); bulb.name = "flame"; bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; lamp_light = Build.soft_light(lamp, Vector3(0, -.21, 0), Color(1.0, .72, .40), 1.7, 5.0); lamp_light.light_specular = .5; ep.glow(lamp, Vector3(0, -.21, 0), .62, Color(1.0, .66, .30), .35).name = "halo"
	moon_light = Build.soft_light(self, Vector3(.42, 2.02, .38), Color(.62, .74, 1.0), 0.0, 3.4); moon_light.light_specular = .8; moon_light.visible = false
	# shutters, bar, door
	for s: float in [-1.0, 1.0]:
		var n := Node3D.new(); add_child(n); n.position = Vector3(.395 * s, 0, Z0 - .045); leaf.append(n)
		for k in 3: Build.beam(n, Vector3(-s * (.0655 + .1315 * k), 1.39, 0), Vector3(.1275, .80 - .006 * k, .024), _wood, (k * 3 + (1 if s > 0 else 4)) % 8)
		for y in [1.11, 1.67]: Build.beam(n, Vector3(-s * .197, y, .022), Vector3(.375, .070, .020), _dark, 3 if y < 1.3 else 6)
		for y in [1.11, 1.67]: Build.beam(n, Vector3(-s * .05, y, .035), Vector3(.13, .026, .006), iron)
		Build.merge(n)
	bar = Node3D.new(); add_child(bar); Build.beam(bar, Vector3.ZERO, Vector3(1.02, .068, .040), _wood, 7); _lean()
	door = Node3D.new(); add_child(door); door.position = Vector3(1.612, 0, Z0 - .05)
	for k in 5: Build.beam(door, Vector3(-(.071 + .1435 * k), .965, 0), Vector3(.139, 1.90, .028), _wood, (k * 5 + 1) % 8)
	for y in [.32, 1.0, 1.66]: Build.beam(door, Vector3(-.356, y, .026), Vector3(.69, .085, .022), _dark, 5)
	Build.beam(door, Vector3(-.60, 1.0, .046), Vector3(.16, .036, .014), iron); Build.merge(door)
	for q in [[0, Vector2(-.205, 1.52)], [1, Vector2(.130, 1.44)], [0, Vector2(-.075, 1.285)], [1, Vector2(.270, 1.245)], [0, Vector2(-.330, 1.40)], [1, Vector2(.225, 1.555)]]: _hole(leaf[q[0]], Vector3(q[1].x - leaf[q[0]].position.x, q[1].y, .0135), Vector3.BACK, Vector3.UP, r.randf_range(.135, .165), "shutter")
	for q in [Vector2(1.18, 1.38), Vector2(1.42, .82), Vector2(1.08, .62)]: _hole(door, Vector3(q.x - door.position.x, q.y, .0155), Vector3.BACK, Vector3.UP, r.randf_range(.14, .17), "door")
	var a := _pitch
	for q in [Vector2(-.25, .10), Vector2(.95, .35), Vector2(-1.15, 1.45)]: var s := -1.0 if q.y < ZR else 1.0; var n := Vector3(0, -cos(a), -s * sin(a)); _hole(_roof, Vector3(q.x, RIDGE - absf(q.y - ZR) * tan(a), q.y) + n * .013, n, Vector3(0, sin(a), -s * cos(a)), .17, "roof")
	for n in [leaf[0], leaf[1], door, _roof]: _peckable(n)
	# the small window
	var clear := StandardMaterial3D.new(); clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; clear.albedo_color = Color(.55, .62, .66, .10); clear.roughness = .05; panes.append(Build.panel(self, Vector3(X1 + .12, 1.38, .56), Vector2(.52, .52), Vector3.LEFT, Vector3.UP, clear))
	for k in 2: var c := StandardMaterial3D.new(); c.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; c.albedo_texture = load("res://art/crack%d_a.png" % k); c.roughness = .3; var q := Build.panel(self, Vector3(X1 + .118 - .002 * k, 1.38, .56), Vector2(.52, .52), Vector3.LEFT, Vector3.UP, c); q.visible = false; panes.append(q)
	for q in panes: q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for q in [[Vector3(X1 + .12, 1.13, .56), Vector3(.05, .035, .56)], [Vector3(X1 + .12, 1.63, .56), Vector3(.05, .035, .56)], [Vector3(X1 + .12, 1.38, .305), Vector3(.05, .52, .03)], [Vector3(X1 + .12, 1.38, .815), Vector3(.05, .52, .03)]]: Build.beam(self, q[0], q[1], _dark, 1)
	_make_bits()

func _plank(to: Node3D, at: Vector3, size: Vector3, b: Basis, board: int) -> MeshInstance3D: var m := Build.beam(to, Vector3.ZERO, size, _wood if board % 3 else _dark, board % 8); m.transform = Transform3D(b.orthonormalized(), at); return m

func _hole(to: Node3D, at: Vector3, n: Vector3, up: Vector3, size: float, where: String) -> void:
	var a := Node3D.new(); to.add_child(a); a.transform = Transform3D(Basis(up.cross(n), up, n), at); var seed := .37 + holes.size() * .37; var k: int = _cuts.get_or_add(to, []).size()
	_cuts[to].append(Vector4(at.y / sin(_pitch), at.x, size, seed if at.z < ZR else -seed) if where == "roof" else Vector4(at.x, at.y, size, seed)); var bits := _splinters(a, size, holes.size(), where == "roof")
	holes.append({"node": a, "open": false, "where": where, "size": size, "set": func(v: float): _opened(to, k, v); bits.visible = v > .6})

## What is left sticking out of the edges.
func _splinters(to: Node3D, size: float, seed: int, across: bool) -> MeshInstance3D:
	var r := RandomNumberGenerator.new(); r.seed = seed + 20; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var W := size * .33; var H := size * .52
	for i in 17:
		var x := r.randf_range(-.92, .92); var s := 1.0 if i % 2 else -1.0; var y := s * H * sqrt(1.0 - x * x) * r.randf_range(.80, 1.12); var w := r.randf_range(.0016, .0042); var L := r.randf_range(.014, .046) * (1.0 if r.randf() < .7 else 1.5); var lean := r.randf_range(.10, .95); var base := Vector3(x * W, y + s * .010, -.004); var tip := base + Vector3(r.randf_range(-.006, .006), -s * cos(lean) * L - s * .010, sin(lean) * L + .003)
		var A := base + Vector3(-w, 0, 0); var B := base + Vector3(w, 0, 0); var C := base + Vector3(0, 0, .0036)
		for f in [[A, B, tip], [B, C, tip], [C, A, tip]]:
			st.set_color(Color.WHITE * r.randf_range(.6, 1.15))
			for q: Vector3 in f: st.add_vertex(Vector3(q.y, q.x, q.z) if across else q)
	st.generate_normals(); var m := StandardMaterial3D.new(); m.albedo_color = Color(.40, .30, .19); m.vertex_color_use_as_albedo = true; m.roughness = .95; m.cull_mode = BaseMaterial3D.CULL_DISABLED; var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = m; o.visible = false; to.add_child(o); return o

var _cuts := {}
var _cut_mats := {}
## The planks of a shutter or a door, as something that can be pecked through.
func _peckable(n: Node3D) -> void:
	_cut_mats[n] = []; var hs := PackedVector4Array(_cuts[n]); while hs.size() < 3: hs.append(Vector4(9, 9, 1, 0))
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var was := m.material_override as StandardMaterial3D; if was == null or was.albedo_texture == null: continue
		var o := ShaderMaterial.new(); o.shader = load("res://episodes/birds_of_a_feather/pecked.gdshader"); o.set_shader_parameter("tint", was.albedo_color); o.set_shader_parameter("holes", hs)
		if n == _roof: o.set_shader_parameter("slope", sin(_pitch)); o.set_shader_parameter("ridge", ZR)
		o.set_shader_parameter("tex_a", was.albedo_texture); o.set_shader_parameter("tex_n", was.normal_texture); o.set_shader_parameter("tex_r", was.roughness_texture)
		m.material_override = o; _cut_mats[n].append(o)
	n.set_meta("open", Vector3.ZERO)
func _opened(n: Node3D, k: int, v: float) -> void:
	var o: Vector3 = n.get_meta("open"); o[k] = v; n.set_meta("open", o); for m in _cut_mats[n]: m.set_shader_parameter("open", o)

func _make_bits() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 3; var tri := ArrayMesh.new(); var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-.030, -.022, 0), Vector3(.034, -.012, 0), Vector3(-.006, .038, 0)]); arr[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK]); arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN]); tri.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var from: Node = load("res://art/plume.glb").instantiate(); var plume: Mesh = from.find_children("*", "MeshInstance3D", true, false)[0].mesh; from.free(); var q := QuadMesh.new(); q.size = Vector2(1, 1); var drop := SphereMesh.new(); drop.radius = .0042; drop.height = .0105; drop.radial_segments = 6; drop.rings = 3
	for k in [["glass", 0, 70, tri], ["down", 1, 46, plume], ["soot", 2, 16, q], ["chips", 0, 24, tri], ["blood", 0, 34, drop]]:
		var m := ShaderMaterial.new(); m.shader = load("res://episodes/birds_of_a_feather/bits.gdshader"); m.set_shader_parameter("kind", k[1]); m.set_shader_parameter("age", -1.0); m.set_shader_parameter("tex_a", load("res://art/crow_fly_a.png")); m.set_shader_parameter("tone", Color(.025, .022, .020)); m.set_shader_parameter("way", Vector3(1, .2, 0) if k[0] == "soot" else Vector3(-.5, .15, .25) if k[0] == "blood" else Vector3(-1, 0, 0)); m.set_shader_parameter("blood", k[0] == "blood")
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = k[3]; mm.instance_count = k[2]
		for i in k[2]:
			var at := Vector3(X1 + .11, 1.38 + r.randf_range(-.25, .25), .56 + r.randf_range(-.25, .25)) if k[0] == "glass" else Vector3(r.randf_range(X0 + .3, X1 - .2), r.randf_range(1.3, 2.5), r.randf_range(Z0 + .15, 2.1)) if k[0] == "down" else Vector3(r.randf_range(-.05, .05), r.randf_range(-.06, .06), r.randf_range(-.04, .04)) if k[0] == "blood" else Vector3(X0 - .10, r.randf_range(.15, .6), r.randf_range(-.1, .4)); mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, at)); mm.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf(), r.randf()))
		var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.material_override = m; o.custom_aabb = AABB(Vector3(-3, -1, -2), Vector3(6, 5, 6)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); o.visible = false; _bits[k[0]] = [m, -1.0, o]

# ---------------------------------------------------------------- things that happen to it

## Whatever comes off somebody when a beak goes in.
func bleed(at: Vector3) -> void: _bits["blood"][2].global_position = at; burst("blood")
func burst(id: String) -> void: _bits[id][1] = 0.0; _bits[id][2].visible = true; (_bits[id][0] as ShaderMaterial).set_shader_parameter("floor_y", global_position.y + .012)
func thump(hard := 1.0) -> void:
	_knock = hard
	for i in 2: if not barred: spin[i] += hard * randf_range(2.0, 3.6)
	Snd.play("thump%d" % (randi() % 3), global_position + Vector3(randf_range(-.3, .3), 1.4, Z0 - .1), 1.0 + 4.0 * hard, "World", .9); swing_v += Vector2(randf_range(-.4, .4), randf_range(-.4, .4)) * hard
	for i in 2: if held[i]: for h in p.hands: h.buzz(.8 * hard, .10)
func rattle(hard := 1.0) -> void: _rattle = hard; Snd.play("thump%d" % (randi() % 3), global_position + Vector3(1.26, 1.1, Z0 - .1), 2.0, "World", 1.0)

func break_hole(i: int) -> void:
	var h: Dictionary = holes[i]; if h.open: return
	h.open = true; Snd.play("splint%d" % (randi() % 3), h.node.global_position, 3.0, "World", .7); var t := create_tween(); t.tween_method(h.set, .25, .55, .05); t.tween_interval(.30); t.tween_method(h.set, .55, 1.0, .06); var c: MultiMeshInstance3D = _bits["chips"][2]; c.global_position = h.node.global_position - Vector3(X0 - .10, .37, .15) * Vector3(1, 1, 1); burst("chips")

func crack_glass(k: int) -> void:
	glass = k
	for i in [1, 2]: panes[i].visible = k == i
	panes[0].visible = k < 3
	if k == 3: burst("glass"); Snd.play("glass_smash", global_position + Vector3(X1, 1.38, .56), 6.0, "World", 1.2); swing_v += Vector2(1.2, .5)
	else: Snd.play("glass_crack%d" % (k - 1), global_position + Vector3(X1, 1.38, .56), 5.0, "World", 1.0)

## Where a bird's feet are when its head is through hole i. d = 0: the tip of its beak is out.
func through(i: int, d: float, size: float) -> Transform3D:
	var a: Transform3D = (holes[i].node as Node3D).global_transform; var b := Basis(-a.basis.x, a.basis.y, -a.basis.z).orthonormalized(); return Transform3D(b, a.origin - b * (Vector3(0, .255, -.150) * size) + a.basis.z.normalized() * d)

func _lean() -> void: bar.transform = Transform3D(Basis(Vector3.BACK, 1.45) * Basis(Vector3.RIGHT, .16), Vector3(-.80, .525, Z0 + .13))
func bar_home() -> void:
	if barred: return
	barred = true; bar_hand = null; bar_free = false; Snd.play("bar_in", global_position + SLOT, 5.0, "World", .8); var from := bar.transform; create_tween().tween_method(func(u): bar.transform = from.interpolate_with(Transform3D(Basis.IDENTITY, SLOT), u), 0.0, 1.0, .10)
func bar_away() -> void:
	if not barred: return
	barred = false; bar_out = true; bar_free = false; bar_hand = null; Snd.play("bar_in", bar, 0.0); _fall()
func _fall() -> void:
	bar_hand = null; var from := bar.transform; var to := Transform3D(Basis(Vector3.UP, .5), Vector3(clampf(from.origin.x, -1.0, .5), .03, clampf(from.origin.z, -.3, .5))); var t := create_tween(); t.tween_method(func(u): bar.transform = from.interpolate_with(to, u), 0.0, 1.0, .42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); t.tween_callback(func(): Snd.play("bar_in", bar, 2.0))

# ---------------------------------------------------------------- every frame

func _process(dt: float) -> void:
	if not visible: return
	_t += dt; _knock = maxf(_knock - dt * 5.0, 0.0); _rattle = maxf(_rattle - dt * 4.0, 0.0); _hands(dt)
	for i in 2:                                                              # the shutters
		var s := -1.0 if i == 0 else 1.0; var most := 1.25; held[i] = false
		if hooked: spin[i] = 0.0; angle[i] = move_toward(angle[i], WIDE, dt * maxf(.25, (WIDE - angle[i]) * 4.0)); leaf[i].rotation.y = s * angle[i]; continue
		if barred: most = .035
		elif latched: most = .02
		elif push > 0.0 and (leaning or not p.hands.any(func(h): return h.seen)): most = maxf(.16 + .10 * sin(_t * 1.7), angle[i] - dt * .9)       # nobody's hands can be seen, so somebody else is leaning on them
		elif assist: most = maxf(.03, angle[i] - dt * 2.4)
		for h in p.hands:
			if not h.seen or barred: continue
			for q in [h.palm(), h.shown[11], h.shown[9]]:
				var l := to_local(q) - leaf[i].position; var r := -l.x * s; var z := l.z - .035
				var key := [h, i]; if r < .04 or r > .50 or l.y < .90 or l.y > 1.90 or z > .45: if q == h.palm(): _side.erase(key)
				if r < .04 or r > .50 or l.y < .90 or l.y > 1.90 or z > .45: continue
				var a := maxf(atan2(z, r), 0.0); if not _side.has(key): _side[key] = a > angle[i] - .12
				if h.holding() and bar_hand != h and push < .2 and absf(a - angle[i]) < .5: angle[i] = lerpf(angle[i], a, 1.0 - exp(-dt * 14.0)); spin[i] = 0.0; held[i] = true
				elif _side[key] and a < angle[i] + .10: most = minf(most, a + .02); held[i] = true
		spin[i] += (push * (4.2 + 1.6 * sin(_t * 2.3 + i * 2.0)) - spin[i] * (2.6 if push > 0.0 else 4.0) - (.35 if angle[i] < .3 and push == 0.0 else 0.0)) * dt; angle[i] += spin[i] * dt
		if angle[i] >= most: angle[i] = most; spin[i] = minf(spin[i], 0.0) - (.3 * _knock if held[i] else 0.0)
		if angle[i] <= .012: angle[i] = .012; spin[i] = maxf(spin[i], 0.0)
		leaf[i].rotation.y = s * (angle[i] + (.012 if barred or not held[i] else .030) * _knock * absf(sin(_t * 46.0 + i)))
	moon_light.light_energy = .95 * moon; moon_light.visible = moon > .01
	door.rotation.y = ajar + .010 * _rattle * sin(_t * 62.0)
	swing_v += (-swing * 24.0 - swing_v * .55) * dt; swing += swing_v * dt; swing = swing.limit_length(.9); lamp.rotation = Vector3(swing.y, 0, swing.x)
	var fl := .90 + .10 * sin(_t * 9.0) * sin(_t * 5.3) + .05 * sin(_t * 23.0); lamp_light.light_energy = 1.05 * lamp_on * fl; lamp_light.visible = lamp_on > .01; lamp.get_node("flame").visible = lamp_on > .05; lamp.get_node("halo").visible = lamp_on > .05
	var ff := .78 + .16 * sin(_t * 11.0) * sin(_t * 6.7 + 1.0) + .10 * sin(_t * 17.3); fire_light.light_energy = 1.5 * fire * ff; fire_light.visible = fire > .01
	for m in _flames: m.set_shader_parameter("now", _t); m.set_shader_parameter("power", fire)
	for i in _embers.size(): (_embers[i].material_override as ShaderMaterial).set_shader_parameter("power", (.35 + .65 * fire) * (.5 + .2 * sin(_t * 2.1 + i * 2.0)))
	for k in _bits: if _bits[k][1] >= 0.0: _bits[k][1] += dt; (_bits[k][0] as ShaderMaterial).set_shader_parameter("age", _bits[k][1])

func _hands(_dt: float) -> void:
	for h in p.hands:
		var shut: bool = h.seen and h.holding(); var fresh: bool = shut and not h.get_meta("shut", false); h.set_meta("shut", shut); if not h.seen: continue
		if bar_hand == h:
			bar.global_transform = Transform3D(h.turned(), h.grip()) * bar_from
			if not bar_out and bar.position.distance_to(SLOT) < .24: h.buzz(.9, .10); bar_home()
			elif not shut: _fall()
		elif fresh and bar_hand == null and Geometry3D.get_closest_point_to_segment(h.grip(), bar.global_transform * Vector3(-.5, 0, 0), bar.global_transform * Vector3(.5, 0, 0)).distance_to(h.grip()) < .15 and (not barred or bar_free):
			if barred: barred = false; bar_out = true; bar_free = false; Snd.play("bar_in", bar, 0.0)
			bar_hand = h; bar_from = Transform3D(h.turned(), h.grip()).affine_inverse() * bar.global_transform; h.buzz(.5, .05)
