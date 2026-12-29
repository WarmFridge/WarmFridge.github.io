class_name Snakes
extends Node3D
## Every snake there is. Each has a path, and its body lies along it. See snake.gdshaderinc.

const LONG := 256                        # points in a path
const COLS := 10
const SKIN := {"diamondback": 0, "cottonmouth": 1, "corn": 2, "rat": 3, "water": 4, "king": 5, "coral": 6, "racer": 7, "python": 8}
## how long the model is, the hinge of its jaw (y, z), how far open the mouth is in it, where the neck begins, how long the head is, scales across and along, columns in snake_skins, belly, how thick it is
const KIND := {
	"viper": {"long": 1.70, "jaw": Vector4(.00072, .062, 1.05, .1209), "head": .062, "count": Vector4(27, 256, 27, .13), "thick": .0385, "keel": true},
	"colubrid": {"long": 1.10, "jaw": Vector4(.0001, .027, .9, .0527), "head": .027, "count": Vector4(21, 200, 21, .14), "thick": .0125, "keel": false},
	"python": {"long": 7.2, "jaw": Vector4(.0018, .215, 1.15, .376), "head": .215, "count": Vector4(58, 380, 40, .12), "thick": .160, "keel": false}}

class Snake:
	var kind := ""; var row := 0; var size := 1.0; var skin := 0; var step := .03
	var many := 0                        # how many points its path has had so far
	var head := 0.0                      # where on it the head is, in points
	var pts := PackedVector3Array(); var ups := PackedVector3Array()
	var to := PackedFloat32Array(); var settled := 1.0      # how high each point will be once it lies on what is under it, and how far it has come with that
	var same := 0                        # up to here its path is still the one that somebody has had a look at
	var jaw := 0.0; var tongue := 0.0; var rattle := 0.0
	var look := Vector3.FORWARD; var looks := 0.0
	var lift := Vector3.ZERO; var reach := .3                       # the front part of it held somewhere else than on its path
	var tail := Vector3.ZERO; var tail_reach := .2
	var held := [Vector4.ZERO, Vector3.ZERO, Vector4.ZERO, Vector3.ZERO]          # where it lies over a hand: [point on the path, how wide, how firmly], and how far the hand has taken it
	var swell := 0.0; var stretch := 0.0; var flick := 0.0
	var shown := true
	var way: Array = []                  # what comes next: see Den
	var set_ := {}

	func long() -> float: return KIND[kind]["long"] * size
	func thick() -> float: return KIND[kind]["thick"] * size
	func left() -> float: return (many - 2 - head) * step                 # how much path there is ahead of it, in metres
	func _p(i: int) -> Vector3: var k := posmod(i, LONG); var q := pts[k]; q.y = lerpf(q.y, to[k], settled); return q
	## Where it is, this far behind the tip of its nose.
	func at(back := 0.0) -> Vector3:
		var q := head - back / step; var i := floori(q); var p := _p(i).cubic_interpolate(_p(i + 1), _p(i - 1), _p(i + 2), q - i)
		for h in [0, 2]: if held[h].z > 0.0: var w: float = (q - held[h].x) / held[h].y; p += held[h + 1] * held[h].z * exp(-w * w)
		var k := clampf(1.0 - back / maxf(reach, .001), 0.0, 1.0); return p + lift * k * k * (3.0 - 2.0 * k)
	func up(back := 0.0) -> Vector3: var q := head - back / step; var i := floori(q); return ups[posmod(i, LONG)].lerp(ups[posmod(i + 1, LONG)], q - i).normalized()
	func heading(back := 0.0) -> Vector3: return (at(back) - at(back + step * 1.5)).normalized()

var all: Array[Snake] = []
var _ways := PackedFloat32Array(); var _now := PackedFloat32Array(); var _rows := 0; var _by_row: Array[PackedFloat32Array] = []
var _ways_img: Image; var _now_img: Image; var ways: ImageTexture; var now: ImageTexture
var _dirty := false
var _herds := {}                         # kind -> MultiMeshInstance3D
var mats: Array[ShaderMaterial] = []; var big: Array[ShaderMaterial] = []        # and the big one's own skin and face

## Say how many there will be, and of what: {"viper": 2, "colubrid": 24, "python": 1}. "shade": only their shadows, on cloth.
func setup(how_many: Dictionary) -> void:
	for k in how_many: _rows += how_many[k]
	_ways.resize(LONG * _rows * 2 * 4); _now.resize(COLS * _rows * 4)
	for i in _rows: _by_row.append(_now.slice(0, COLS * 4))
	_ways_img = Image.create_from_data(LONG, _rows * 2, false, Image.FORMAT_RGBAF, _ways.to_byte_array()); _now_img = Image.create_from_data(COLS, _rows, false, Image.FORMAT_RGBAF, _now.to_byte_array()); ways = ImageTexture.create_from_image(_ways_img); now = ImageTexture.create_from_image(_now_img)
	var row := 0
	for k: String in how_many:
		var model: String = "colubrid" if k == "shade" else k; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.use_colors = true; mm.mesh = _mesh(model, k == "shade"); mm.instance_count = how_many[k]; mm.visible_instance_count = 0
		for i in how_many[k]: mm.set_instance_transform(i, Transform3D.IDENTITY); mm.set_instance_color(i, Color.WHITE); mm.set_instance_custom_data(i, Color(row + i, 0, 0, 0))
		var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.set_meta("needs", "res://art/snake_%s.glb" % model); o.custom_aabb = AABB(Vector3(-6, -3, -9), Vector3(12, 7, 14)); add_child(o); _herds[k] = [o, row, 0]; row += how_many[k]
		if k == "shade": o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func herd(k: String) -> MultiMeshInstance3D: return _herds[k][0]
func _mesh(k: String, shade: bool) -> Mesh:
	var m: ArrayMesh = Build.mesh_in("snake_" + k).duplicate(); var K: Dictionary = KIND[k]; var names := ["snake_head_big", "snake_big", "snake_bits"] if k == "python" else ["snake_head", "snake", "snake_bits"]
	for i in 3:
		var q := ShaderMaterial.new(); q.shader = load("res://episodes/dont_let_it_rattle_you/%s.gdshader" % ("snake_shade" if shade else names[i])); q.set_shader_parameter("ways", ways); q.set_shader_parameter("now", now); q.set_shader_parameter("jaw_at", K.jaw); q.set_shader_parameter("fang_at", Vector4(.030 * K.head, .150 * K.head, K.head, 0)); mats.append(q)
		if k == "python" and i < 2: big.append(q); q.set_shader_parameter("flesh_a", load("res://art/gut_a.png")); q.set_shader_parameter("flesh_n", load("res://art/gut_n.png"))
		m.surface_set_material(i, q)
		if shade: continue
		if i == 0:
			for t in ["a", "n", "r"]: q.set_shader_parameter("tex_" + t, load("res://art/snake_%s_%s.png" % [k, t]))
			if k == "viper": q.set_shader_parameter("tex_b", load("res://art/snake_cotton_a.png"))
			q.set_shader_parameter("skins", load("res://art/snake_skins_a.png")); q.set_shader_parameter("by_skin", 1.0 if k == "colubrid" else 0.0)
		elif i == 1:
			var id: String = "keel" if K.keel else "smooth"; q.set_shader_parameter("skins", load("res://art/snake_skins_a.png")); q.set_shader_parameter("skins_far", load("res://art/snake_skins_a.png")); q.set_shader_parameter("tile_n", load("res://art/snake_%s_n.png" % id)); q.set_shader_parameter("tile_r", load("res://art/snake_%s_r.png" % id)); q.set_shader_parameter("tile_id", load("res://art/snake_ids.png")); q.set_shader_parameter("count", K.count)
		else: q.set_shader_parameter("strip", load("res://art/snake_bits_a.png"))
		if k == "python" and i < 2: q.set_shader_parameter("sheen", 1.0)
	return m

func add(kind: String, skin: String, size := 1.0, shade := false) -> Snake:
	var h: Array = _herds["shade" if shade else kind]; var s := Snake.new(); s.kind = kind; s.row = h[1] + h[2]; s.size = size; s.skin = SKIN[skin]; h[2] += 1; h[0].multimesh.visible_instance_count = h[2]
	s.pts.resize(LONG); s.ups.resize(LONG); s.to.resize(LONG); s.step = maxf(s.long() * 1.9 / LONG, .022); all.append(s); return s

## Puts it down along these points, the last one at its nose. The first ones may lie further back than it is long.
func lay(s: Snake, line: PackedVector3Array, ups := PackedVector3Array()) -> void:
	s.many = 0; var e := _even(line, ups, s.step); var p: PackedVector3Array = e[0]; var u: PackedVector3Array = e[1]
	while p.size() * s.step < s.long() + s.step * 6.0: p.insert(0, p[0] * 2.0 - p[1]); u.insert(0, u[0])
	for i in p.size(): _put(s, p[i], u[i])
	_put(s, p[-1] * 2.0 - p[-2], u[-1]); s.head = s.many - 2; _dirty = true
## And this is how it goes on from there.
func on(s: Snake, line: PackedVector3Array, ups := PackedVector3Array()) -> void:
	s.many -= 1; var last := s._p(s.many - 1); var L := PackedVector3Array([last]); L.append_array(line); var U := PackedVector3Array(); var was_up := s.ups[posmod(s.many - 1, LONG)]; if ups.size() > 0: U.append(ups[0]); U.append_array(ups)
	var e := _even(L, U, s.step, was_up); if s.kind != "python": e[0] = _ease(e[0], s._p(s.many - 2), s.step / (s.thick() * 2.3))
	for i in range(1, e[0].size()): _put(s, e[0][i], e[1][i])
	_put(s, s._p(s.many - 1) * 2.0 - s._p(s.many - 2), s.ups[posmod(s.many - 1, LONG)]); _dirty = true
## Forget what lies ahead of its nose.
func halt(s: Snake) -> void: var n := ceili(s.head) + 1; if n < s.many - 1: s.many = n; _put(s, s._p(n - 1) * 2.0 - s._p(n - 2), s.ups[posmod(n - 1, LONG)])
func _put(s: Snake, p: Vector3, u: Vector3) -> void:
	var i := posmod(s.many, LONG); s.pts[i] = p; s.ups[i] = u; s.to[i] = p.y; s.same = mini(s.same, s.many); var o := (s.row * 2 * LONG + i) * 4; var o2 := o + LONG * 4
	_ways[o] = p.x; _ways[o + 1] = p.y; _ways[o + 2] = p.z; _ways[o + 3] = p.y; _ways[o2] = u.x; _ways[o2 + 1] = u.y; _ways[o2 + 2] = u.z; s.many += 1; _dirty = true
## Somewhere else for a point of its path that is there already. For a snake that falls.
func move(s: Snake, i: int, p: Vector3, u: Vector3) -> void:
	var k := posmod(i, LONG); s.pts[k] = p; s.ups[k] = u; s.to[k] = p.y; s.same = mini(s.same, i); var o := (s.row * 2 * LONG + k) * 4; var o2 := o + LONG * 4
	_ways[o] = p.x; _ways[o + 1] = p.y; _ways[o + 2] = p.z; _ways[o + 3] = p.y; _ways[o2] = u.x; _ways[o2 + 1] = u.y; _ways[o2 + 2] = u.z; _dirty = true
## The same line with a point every so many metres, through the given ones without a corner.
static func _even(line: PackedVector3Array, ups: PackedVector3Array, step: float, first := Vector3.UP) -> Array:
	var P := PackedVector3Array(); var U := PackedVector3Array(); var n := line.size(); var owed := 0.0; var was := line[0]; P.append(was); U.append(ups[0] if ups.size() else first)
	for i in n - 1:
		var a := line[maxi(i - 1, 0)]; var b := line[i]; var c := line[i + 1]; var d := line[mini(i + 2, n - 1)]; var many := maxi(ceili(b.distance_to(c) / step * 2.0), 1); var ub := ups[i] if ups.size() else Vector3.UP; var uc := ups[i + 1] if ups.size() else Vector3.UP
		for k in range(1, many + 1):
			var t := float(k) / many; var q := b.cubic_interpolate(c, a, d, t); var l := was.distance_to(q); owed += l
			while owed >= step and l > 1e-6: owed -= step; var f := 1.0 - owed / l; P.append(was.lerp(q, f)); U.append(ub.lerp(uc, t).normalized())
			was = q
	if ups.size() == 0: _carry(P, U)
	return [P, U]
## No bend that is tighter than this many radians from one point to the next: it has a spine.
static func _ease(P: PackedVector3Array, before: Vector3, most: float) -> PackedVector3Array:
	var n := P.size(); var c := cos(most)
	for k in 140:
		var bad := 0; var a := P[0] - before
		for i in range(0, n - 1):
			var b := P[i + 1] - P[i]; var sharp := a.dot(b) < c * a.length() * b.length()
			if sharp:
				bad += 1
				if i == 0: P[1] = P[1].lerp(P[0] + a.normalized() * b.length(), .4)
				else: P[i] = P[i].lerp((P[i - 1] + P[i + 1]) * .5, .5)
				b = P[i + 1] - P[i]
			a = b
		if bad == 0: break
	return P
## Which way its back faces if nobody says: it keeps it as it is through every bend, and lets it come back up when it lies flat.
static func _carry(P: PackedVector3Array, U: PackedVector3Array) -> void:
	var u := U[0]
	for i in P.size():
		var f := (P[mini(i + 1, P.size() - 1)] - P[maxi(i - 1, 0)]).normalized(); u -= f * u.dot(f); var want := Vector3.UP - f * f.y; var k := .12 * smoothstep(.25, .75, want.length()); u = (u.normalized().lerp(want, k)).normalized(); U[i] = u

## From where it is now each point of its path, beginning with this one, goes to this height. The shader takes it there: see way_at.
func sink(s: Snake, first: int, y: PackedFloat32Array) -> void:
	var o0 := s.row * 2 * LONG * 4; var last := mini(first + y.size(), s.same)
	for i in range(maxi(first - 6, s.many - LONG), s.many):
		var k := posmod(i, LONG); var q := s.pts[k]; q.y = lerpf(q.y, s.to[k], s.settled); var h := y[i - first] if i >= first and i < last else q.y
		s.pts[k] = q; s.to[k] = h; var o := o0 + k * 4; _ways[o + 1] = q.y; _ways[o + 3] = h
	s.settled = 0.0; _dirty = true
func _process(_dt: float) -> void: send()
func send() -> void:
	if _rows == 0: return
	for s in all:
		var a: Vector4 = s.held[0]; var b: Vector3 = s.held[1]; var c: Vector4 = s.held[2]; var d: Vector3 = s.held[3]
		_by_row[s.row] = PackedFloat32Array([s.head, s.step, s.size if s.shown else 0.0, s.skin, s.lift.x, s.lift.y, s.lift.z, s.reach, a.x, a.y, a.z, a.w, b.x, b.y, b.z, 0.0, c.x, c.y, c.z, c.w, d.x, d.y, d.z, 0.0,
			s.jaw, s.tongue, s.looks, s.rattle, s.look.x, s.look.y, s.look.z, s.swell, s.tail.x, s.tail.y, s.tail.z, s.tail_reach, s.stretch, s.flick, s.settled, KIND[s.kind]["long"]])
	_now.clear(); for r in _by_row: _now.append_array(r)
	_now_img.set_data(COLS, _rows, false, Image.FORMAT_RGBAF, _now.to_byte_array()); now.update(_now_img)
	if _dirty: _dirty = false; _ways_img.set_data(LONG, _rows * 2, false, Image.FORMAT_RGBAF, _ways.to_byte_array()); ways.update(_ways_img)
