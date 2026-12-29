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
const SLOT := Vector3(0, 1.36, -.600)    # where the bar lies, in the hook of each shutter

var p: Player
var ep: Episode
var leaf: Array[Node3D] = []
var angle := [1.15, 1.05]                # how far open each shutter is
var spin := [0.0, 0.0]
var push := 0.0                          # what is leaning on them
var barred := false
var _bar_was: Transform3D                 # it drops into the hooks from here
var _drop := 1.0
var _lifted := false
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
	p = player; ep = episode; var lime := ShaderMaterial.new(); lime.shader = load("res://episodes/birds_of_a_feather/stone.gdshader"); for k in ["a", "n", "r"]: lime.set_shader_parameter("tex_" + k, load("res://art/stone_%s.png" % k))
	lime.set_shader_parameter("tint", Color(.62, .66, .74)); lime.set_shader_parameter("inside", Z0 - .045); lime.set_shader_parameter("beyond", X1 + .14); Build.model(self, "hut", lime); var r := RandomNumberGenerator.new(); r.seed = 7
	# everything made of wood, and all that stands about: tools/build_field_props.py. The parts that move come out of it as nodes of their own
	var inside := Build.model(self, "hut_in", Mat.baked("hut_in")); var outside := Build.model(self, "hut_out", Mat.baked("hut_out")); _roof = _part(outside, "roof")
	for m: MeshInstance3D in inside.find_children("*", "MeshInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for q in [[-.24, .15, .16, .34, .30], [-.20, .20, .06, .20, .22], [-.26, .20, .27, .22, .24]]:
		var m := ShaderMaterial.new(); m.shader = load("res://episodes/birds_of_a_feather/fire.gdshader"); m.set_shader_parameter("cloud", load("res://art/cloud.png")); var pl := QuadMesh.new(); pl.size = Vector2(q[3], q[4] * 1.5); pl.center_offset = Vector3(0, q[4] * .75, 0); var f := Build.mesh(self, pl, Vector3(X0 + q[0], q[1], q[2]), m); f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; f.custom_aabb = AABB(Vector3(-.5, -.5, -.5), Vector3(1, 1.5, 1)); _flames.append(m)
	for k in 5: _embers.append(ep.glow(self, Vector3(X0 - .30 + .05 * k, .155, .0 + .07 * k), .16, Color(1.0, .25, .05), .8))
	fire_light = Build.soft_light(self, Vector3(X0 + .28, .42, .16), Color(1.0, .46, .17), 1.6, 4.8); fire_light.light_specular = .4
	# the lamp
	lamp = Node3D.new(); add_child(lamp); lamp.position = Vector3(-.75, 1.972, 1.05); var tin := Build.model(lamp, "hut_lamp", Mat.baked("hut_lamp")); var clear_ := StandardMaterial3D.new(); clear_.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; clear_.albedo_color = Color(.86, .80, .66, .16); clear_.roughness = .06; clear_.metallic_specular = .8
	(tin.find_child("globe", true, false) as MeshInstance3D).material_override = clear_; var fl := tin.find_child("flame", true, false) as MeshInstance3D; fl.material_override = Mat.glow(Color(1.0, .76, .40), 1.9); fl.reparent(lamp, false); for m: MeshInstance3D in lamp.find_children("*", "MeshInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp_light = Build.soft_light(lamp, Vector3(0, -.21, 0), Color(1.0, .72, .40), 1.7, 5.0); lamp_light.light_specular = .5; ep.glow(lamp, Vector3(0, -.215, 0), .62, Color(1.0, .66, .30), .35).name = "halo"
	moon_light = Build.soft_light(self, Vector3(.42, 2.02, .38), Color(.62, .74, 1.0), 0.0, 3.4); moon_light.light_specular = .8; moon_light.visible = false
	# shutters, bar, door
	for i in 2: leaf.append(_part(inside, "leaf%d" % i))
	bar = _part(inside, "bar"); _lean(); _irons(); door = _part(inside, "door")
	for q in [[0, Vector2(-.205, 1.52)], [1, Vector2(.130, 1.44)], [0, Vector2(-.075, 1.285)], [1, Vector2(.270, 1.245)], [0, Vector2(-.330, 1.40)], [1, Vector2(.225, 1.555)]]: _hole(leaf[q[0]], Vector3(q[1].x - leaf[q[0]].position.x, q[1].y, .0135), Vector3.BACK, Vector3.UP, r.randf_range(.135, .165), "shutter")
	for q in [Vector2(1.18, 1.38), Vector2(1.42, .82), Vector2(1.08, .62)]: _hole(door, Vector3(q.x - door.position.x, q.y, .0155), Vector3.BACK, Vector3.UP, r.randf_range(.14, .17), "door")
	var a := _pitch
	for q in [Vector2(-.25, .10), Vector2(.95, .35), Vector2(-1.15, 1.45)]: var s := -1.0 if q.y < ZR else 1.0; var n := Vector3(0, -cos(a), -s * sin(a)); _hole(_roof, Vector3(q.x, RIDGE - absf(q.y - ZR) * tan(a), q.y) + n * .013, n, Vector3(0, sin(a), -s * cos(a)), .17, "roof")
	for n in [leaf[0], leaf[1], door, _roof]: _peckable(n)
	# the small window
	var clear := StandardMaterial3D.new(); clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; clear.albedo_color = Color(.55, .62, .66, .10); clear.roughness = .05; panes.append(Build.panel(self, Vector3(X1 + .12, 1.38, .56), Vector2(.52, .52), Vector3.LEFT, Vector3.UP, clear))
	for k in 2: var c := StandardMaterial3D.new(); c.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; c.albedo_texture = load("res://art/crack%d_a.png" % k); c.roughness = .3; var q := Build.panel(self, Vector3(X1 + .118 - .002 * k, 1.38, .56), Vector2(.52, .52), Vector3.LEFT, Vector3.UP, c); q.visible = false; panes.append(q)
	for q in panes: q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_make_bits()

## A piece that moves, under a node of its own that sits where it turns.
func _part(from: Node3D, id: String) -> Node3D:
	var m := from.find_child(id, true, false) as MeshInstance3D; var n := Node3D.new(); add_child(n); n.position = m.position; m.reparent(n, false); m.position = Vector3.ZERO; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON; return n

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

## One splinter of a plank: long, thin, torn to a point at both ends.
func _chip() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var a := Vector3(-.024, .001, 0); var e := Vector3(.028, -.0015, .001); var ring := [Vector3(-.006, .0036, .0012), Vector3(.004, -.0030, .0016), Vector3(-.001, -.0012, -.0022)]
	for i in 3: var x: Vector3 = ring[i]; var y: Vector3 = ring[(i + 1) % 3]; for q: Vector3 in [a, x, y, e, y, x]: st.set_uv(Vector2(q.x, q.y)); st.add_vertex(q)
	st.generate_normals(); return st.commit()
func _way_in(id: String) -> Vector3: return (holes[int(id.trim_prefix("chips"))].node as Node3D).basis.z

func _make_bits() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 3; var tri := ArrayMesh.new(); var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-.030, -.022, 0), Vector3(.034, -.012, 0), Vector3(-.006, .038, 0)]); arr[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK]); arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN]); tri.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var from: Node = load("res://art/plume.glb").instantiate(); var plume: Mesh = from.find_children("*", "MeshInstance3D", true, false)[0].mesh; from.free(); var q := QuadMesh.new(); q.size = Vector2(1, 1); var drop := SphereMesh.new(); drop.radius = .0042; drop.height = .0105; drop.radial_segments = 6; drop.rings = 3
	var all := [["glass", 0, 70, tri], ["down", 1, 46, plume], ["soot", 2, 16, q]]; var chip := _chip()
	for i in holes.size(): all.append(["chips%d" % i, 0, 22, chip])          # a set for every hole: what lies on the floor stays there
	for i in 4: all.append(["blood%d" % i, 0, 34, drop])
	for k in all:
		var m := ShaderMaterial.new(); m.shader = load("res://episodes/birds_of_a_feather/bits.gdshader"); m.set_shader_parameter("kind", k[1]); m.set_shader_parameter("age", -1.0); m.set_shader_parameter("tex_a", load("res://art/crow_fly_a.png")); m.set_shader_parameter("tone", Color(.025, .022, .020)); m.set_shader_parameter("way", Vector3(1, .2, 0) if k[0] == "soot" else Vector3(-.5, .15, .25) if k[3] == drop else _way_in(k[0]) if k[3] == chip else Vector3(-1, 0, 0)); m.set_shader_parameter("blood", k[3] == drop); m.set_shader_parameter("wood", k[3] == chip)
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = k[3]; mm.instance_count = k[2]
		for i in k[2]:
			var at := Vector3(X1 + .11, 1.38 + r.randf_range(-.25, .25), .56 + r.randf_range(-.25, .25)) if k[0] == "glass" else Vector3(r.randf_range(X0 + .3, X1 - .2), r.randf_range(1.3, 2.5), r.randf_range(Z0 + .15, 2.1)) if k[0] == "down" else Vector3(r.randf_range(-.05, .05), r.randf_range(-.06, .06), r.randf_range(-.04, .04)) if k[3] in [drop, chip] else Vector3(X0 - .10, r.randf_range(.15, .6), r.randf_range(-.1, .4)); mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, at)); mm.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf(), r.randf()))
		var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.material_override = m; o.custom_aabb = AABB(Vector3(-3, -1, -2), Vector3(6, 5, 6)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); o.visible = false; _bits[k[0]] = [m, -1.0, o]

# ---------------------------------------------------------------- things that happen to it

## Whatever comes off somebody when a beak goes in.
var _bled := 0
func bleed(at: Vector3) -> void: var id := "blood%d" % (_bled % 4); _bled += 1; _bits[id][2].global_position = at; burst(id)
func burst(id: String) -> void: _bits[id][1] = 0.0; _bits[id][2].visible = true; (_bits[id][0] as ShaderMaterial).set_shader_parameter("floor_y", global_position.y + .012)
func thump(hard := 1.0) -> void:
	_knock = hard
	for i in 2: if not barred: spin[i] += hard * randf_range(2.0, 3.6)
	Snd.play("thump%d" % (randi() % 3), global_position + Vector3(randf_range(-.3, .3), 1.4, Z0 - .1), 1.0 + 4.0 * hard, "World", .9); swing_v += Vector2(randf_range(-.4, .4), randf_range(-.4, .4)) * hard
	for i in 2: if held[i]: for h in p.hands: h.buzz(.8 * hard, .10)
func rattle(hard := 1.0) -> void: _rattle = hard; Snd.play("thump%d" % (randi() % 3), global_position + Vector3(1.26, 1.1, Z0 - .1), 2.0, "World", 1.0)

func break_hole(i: int) -> void:
	var h: Dictionary = holes[i]; if h.open: return
	h.open = true; Snd.play("splint%d" % (randi() % 3), h.node.global_position, 3.0, "World", .7); var t := create_tween(); t.tween_method(h.set, .25, .55, .05); t.tween_interval(.30); t.tween_method(h.set, .55, 1.0, .06); var c: MultiMeshInstance3D = _bits["chips%d" % i][2]; c.global_position = h.node.global_position + h.node.global_basis.z * .02; burst("chips%d" % i)

func crack_glass(k: int) -> void:
	glass = k
	for i in [1, 2]: panes[i].visible = k == i
	panes[0].visible = k < 3
	if k == 3: burst("glass"); Snd.play("glass_smash", global_position + Vector3(X1, 1.38, .56), 6.0, "World", 1.2); swing_v += Vector2(1.2, .5)
	else: Snd.play("glass_crack%d" % (k - 1), global_position + Vector3(X1, 1.38, .56), 5.0, "World", 1.0)

## Where a bird's feet are when its head is through hole i. d = 0: the tip of its beak is out.
func through(i: int, d: float, size: float) -> Transform3D:
	var a: Transform3D = (holes[i].node as Node3D).global_transform; var b := Basis(-a.basis.x, a.basis.y, -a.basis.z).orthonormalized(); return Transform3D(b, a.origin - b * (Vector3(0, .255, -.150) * size) + a.basis.z.normalized() * d)

## What is solid in here for a fingertip: the walls with the window in them, the two shutters at whatever angle they stand, the bar in its hooks, the table, and her.
var _firm: Solid
func firm(q: Vector3, near: float, h: Hand, who: Figure) -> Vector3:
	var l := to_local(q)
	if absf(l.x) > 2.6 or l.z < -1.5 or l.z > 3.0: return Vector3.ZERO
	if _firm == null:
		_firm = Solid.new(); _firm.rooms = [AABB(Vector3(X0 + .02, .015, Z0 + .012), Vector3(X1 - X0 - .04, 2.6, Z1 - Z0 - .03)), AABB(Vector3(-.385, .99, Z0 - .40), Vector3(.77, .80, .50)), AABB(Vector3(-2.6, -.3, -2.4), Vector3(5.2, 4.0, 2.4 + Z0 - .36))]; _firm.block(Vector3(-1.54, .0, 1.62), Vector3(-.56, .755, 2.28)); _firm.block(Vector3(X0, .99, -.49), Vector3(X0 + .225, 1.04, .77))
	var push := Vector3.ZERO
	for _k in 2:
		push += _firm.out(l + push, near)
		for i in 2:
			var a := leaf[i].transform; var u := a.affine_inverse() * (l + push); var w := -u.x if i == 0 else u.x; w = -w
			if w < -.02 or w > .405 + near or u.y < .985 - near or u.y > 1.80 + near: continue
			var front := .0135 if absf(u.y - 1.11) > .045 and absf(u.y - 1.67) > .045 else .034; var on_it: bool = _side.get([h, i], u.z > 0.0)
			if on_it and u.z < front + near and u.z > (-.60 if angle[i] < .5 else -.20): push += a.basis.z * (front + near - u.z)
			elif not on_it and u.z > -.0135 - near and u.z < .05: push -= a.basis.z * (u.z + .0135 + near)
		if barred and bar_hand == null:
			var b := bar.transform.affine_inverse() * (l + push); var e := Vector3(.41, .0347, .0204) + Vector3.ONE * near
			if absf(b.x) < e.x and absf(b.y) < e.y and b.z > -.06 and b.z < e.z: push += bar.transform.basis * (Vector3(0, 0, e.z - b.z) if e.z - b.z < e.y - absf(b.y) or b.z < 0.0 else Vector3(0, signf(b.y) * (e.y - absf(b.y)), 0))
	if who and who.visible:
		var g := global_transform * (l + push); var c := Geometry3D.get_closest_point_to_segment(g, who.bone("hips").origin, who.bone("chest").origin + who.bone("chest").basis.y * .10); var o := g - c; var r := .150 + near
		if o.length_squared() < r * r: push += global_basis.inverse() * (o.normalized() * (r - o.length()))
		o = g - who.bone("head").origin - who.bone("head").basis.y * .07; r = .098 + near
		if o.length_squared() < r * r: push += global_basis.inverse() * (o.normalized() * (r - o.length()))
	return global_basis * push

const REST := Vector3(0, .80, -.578)     # and here it waits, on two irons in the wall under the window
func _lean() -> void: bar.transform = Transform3D(Basis(Vector3.BACK, .010), REST)
func _irons() -> void:
	var n := Node3D.new(); add_child(n); var m := Mat.plain(Color(.075, .062, .052), .62)
	for x: float in [-.25, .25]:
		Build.box(n, Vector3(x, .800, -.6135), Vector3(.030, .118, .014), m); Build.box(n, Vector3(x, .7565, -.584), Vector3(.026, .012, .066), m); Build.box(n, Vector3(x, .7745, -.5475), Vector3(.026, .048, .009), m)
	Build.merge(n)
## Up, out over the lips of the hooks, and down into them.
func _on_the_way(u: float) -> Transform3D:
	if not _lifted: return _bar_was.interpolate_with(_hooked(), u)
	var t := _bar_was.interpolate_with(_hooked(), smoothstep(0.0, .80, u)); t.origin += Vector3(0, .060 * smoothstep(0.0, .20, u) * (1.0 - smoothstep(.82, 1.0, u)), .040 * smoothstep(0.0, .20, u) * (1.0 - smoothstep(.62, .80, u))); return t
## Where the hooks on the two shutters hold it just now.
func _hooked() -> Transform3D:
	var a := leaf[0].transform * Vector3(.190, SLOT.y, SLOT.z - leaf[0].position.z); var b := leaf[1].transform * Vector3(-.190, SLOT.y, SLOT.z - leaf[1].position.z); var x := (b - a).normalized(); return Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)).orthonormalized(), (a + b) * .5)
func bar_home(sec := .10, lifted := false) -> void:
	if barred: return
	_lifted = lifted
	if bar_hand: bar_hand.clasp = PackedVector3Array()
	barred = true; bar_hand = null; bar_free = false; get_tree().create_timer(maxf(sec - .12, .001)).timeout.connect(func(): Snd.play("bar_in", global_position + SLOT, 5.0, "World", .8)); _bar_was = bar.transform; _drop = 0.0; create_tween().tween_property(self, "_drop", 1.0, sec).set_trans(Tween.TRANS_LINEAR if lifted else Tween.TRANS_QUAD).set_ease(Tween.EASE_IN if sec > .2 else Tween.EASE_IN_OUT)
func bar_away() -> void:
	if not barred: return
	barred = false; bar_out = true; bar_free = false; bar_hand = null; Snd.play("bar_in", bar, 0.0); _fall()
func _fall() -> void:
	if bar_hand: bar_hand.clasp = PackedVector3Array()
	bar_hand = null; var from := bar.transform; var to := Transform3D(Basis(Vector3.BACK, .010), REST) if not bar_out else Transform3D(Basis(Vector3.UP, .5), Vector3(clampf(from.origin.x, -1.0, .5), .03, clampf(from.origin.z, -.3, .5))); var t := create_tween(); t.tween_method(func(u): bar.transform = from.interpolate_with(to, u), 0.0, 1.0, .42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); t.tween_callback(func(): Snd.play("bar_in", bar, 2.0))

# ---------------------------------------------------------------- every frame

func _process(dt: float) -> void:
	if not visible: return
	_t += dt; _knock = maxf(_knock - dt * 5.0, 0.0); _rattle = maxf(_rattle - dt * 4.0, 0.0); _hands(dt)
	for i in 2:                                                              # the shutters
		var s := -1.0 if i == 0 else 1.0; var most := 1.25; held[i] = false
		if hooked: spin[i] = 0.0; angle[i] = move_toward(angle[i], WIDE, dt * maxf(.25, (WIDE - angle[i]) * 4.0)); leaf[i].rotation.y = s * angle[i]; continue
		if barred: most = maxf(.035, angle[i] - dt * 7.0)                      # the hooks pull them to, they do not jump
		elif latched: most = .02
		elif push > 0.0 and (leaning or not p.hands.any(func(h): return h.seen)): most = maxf(.16 + .10 * sin(_t * 1.7), angle[i] - dt * .9)       # nobody's hands can be seen, so somebody else is leaning on them
		elif assist: most = maxf(.03, angle[i] - dt * 2.4)
		for h in p.hands:
			if not h.seen or barred: continue
			for q in [h.palm(), h.real[11], h.real[9]]:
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
	if barred: bar.transform = _on_the_way(_drop) if _drop < 1.0 else _hooked()
	var dim := Color(.26, .18, .115) * (.65 * minf(lamp_on, 1.0) + .35 * fire) + Color(.012, .014, .022)
	for k in 2: for m in _cut_mats[leaf[k]]: m.set_shader_parameter("least", dim * smoothstep(.3, 1.0, angle[k]))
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
			Grasp.settle(bar, h.carry() * bar_from, _dt)
			if not bar_out and bar.position.distance_to(SLOT) < .24: h.buzz(.9, .10); bar_home()
			elif not shut: h.clasp = PackedVector3Array(); _fall()
		elif fresh and bar_hand == null and Geometry3D.get_closest_point_to_segment(h.grip(), bar.global_transform * Vector3(-.4, 0, 0), bar.global_transform * Vector3(.4, 0, 0)).distance_to(h.grip()) < .15 and (not barred or bar_free):
			if barred: barred = false; bar_out = true; bar_free = false; Snd.play("bar_in", bar, 0.0)
			# The palm goes on whichever side it is nearest to, and the fingers go round it there.
			var c := h.carry(); var r := (c.basis.inverse() * bar.global_basis).orthonormalized(); var x := Vector3(signf(r.x.x) if r.x.x != 0.0 else 1.0, 0, 0); var y := Vector3(0, signf(r.y.y), 0) if absf(r.y.y) > absf(r.y.z) else Vector3(0, 0, signf(r.y.z)); var kind := "plank" if y.y != 0.0 else "flat_plank"
			var along := clampf((bar.global_transform.affine_inverse() * h.grip()).x, -.34, .34); var b := Basis(x, y, x.cross(y)); bar_hand = h; h.clasp = Grasp.fingers(kind); bar_from = Transform3D(b, Grasp.middle(Grasp.STICKS[kind][0], Grasp.STICKS[kind][1]) - b * Vector3(along, 0, 0))
			bar.set_meta("off", (c * bar_from).affine_inverse() * bar.global_transform.orthonormalized()); h.buzz(.5, .05)
