class_name Shards
extends Node3D
## Glass, nails and split wood, point first. Some of it goes past your face, some of it stays in the post next to you, and some of it stays in your hands.

const FAST := 21.0                       # metres a second
const LONG := .80                        # so long you can see it coming
# where it goes in and which way it is going then, in a right hand: -x the thumb, y the back, -z the fingers. How long the thing is and how much of it is in there
const SPOTS := [["nail", Vector3(-.0135, .0130, -.0640), Vector3(.25, -1.0, .18), .072, .034], ["glass", Vector3(.0190, .0105, -.0400), Vector3(-.35, -.90, -.35), .088, .019], ["wood", Vector3(.0020, .0135, -.0290), Vector3(.30, -.42, -.86), .115, .034], ["nail", Vector3(.0270, .0085, -.0700), Vector3(-.30, -1.0, -.10), .064, .031], ["glass", Vector3(-.0290, .0030, -.0420), Vector3(.75, -.62, -.15), .074, .016], ["nail", Vector3(.0085, .0130, -.0820), Vector3(-.10, -1.0, .35), .070, .028], ["wood", Vector3(.0230, .0100, -.0180), Vector3(-.85, -.40, -.45), .098, .030], ["glass", Vector3(-.0060, .0135, -.0180), Vector3(.12, -.85, .55), .060, .013]]
var rate := 0.0                          # how many a second
var hurts := 0                           # how many of them may still find your hands
var post: Node3D
var post_at: Callable                    # the middle of it at your height, as the crow flies
var p: Player
var house: StormHouse
var cuts := {}                           # the hands that have been cut
var _air := []
var _in := []                            # those in your hands
var _next := .5
var _turn := 0
var _mesh := {}
var _mats := {}
var _spot := {}

func setup(h: StormHouse, of: Player) -> void:
	house = h; p = of; var cloud := load("res://art/cloud.png")
	for k in ["nail", "wood", "glass", "nail_red", "wood_red", "glass_red"]:
		var m := Flood._shader("shard_glass" if k.begins_with("glass") else "shard"); m.set_shader_parameter("cloud", cloud); _mats[k] = m; if k.begins_with("glass"): house.skies.append(m)
		if k.begins_with("nail"): m.set_shader_parameter("metal", 1.0)
	var r := RandomNumberGenerator.new(); r.seed = 5; _mesh.nail = [_nail()]; _mesh.glass = []; _mesh.wood = []; for i in 5: _mesh.glass.append(_glass(r))
	for i in 3: _mesh.wood.append(_wood(r))
	for k in _mats: var n := Build.mesh(self, _mesh[k.split("_")[0]][0], Vector3(0, -5, 0), _mats[k]); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.visible = false      # so that nothing has to be got ready when the first one comes

# ---- what they look like. The point is at the origin and the rest of it lies along +z, one metre long
func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, edge := 0.0, uv := Vector2.ZERO) -> void:
	var n := (c - a).cross(b - a).normalized(); for v: Vector3 in [a, b, c]: st.set_normal(n); st.set_color(Color(edge, 0, 0)); st.set_uv(uv + Vector2(v.x * .5, v.z * .25)); st.add_vertex(v)
func _glass(r: RandomNumberGenerator) -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var rim := [Vector2(0, 0)]; var w := r.randf_range(.17, .30)
	rim.append(Vector2(w * .55, r.randf_range(.30, .42))); rim.append(Vector2(w, r.randf_range(.66, .86))); rim.append(Vector2(r.randf_range(.02, .10), r.randf_range(.92, 1.0))); rim.append(Vector2(-w * r.randf_range(.5, .9), r.randf_range(.68, .82))); rim.append(Vector2(-w * .30, r.randf_range(.25, .40)))
	var t := .016; var mid := Vector2(0, .55); var bev := func(q: Vector2, y: float) -> Vector3: var i := q.lerp(mid, .07); return Vector3(i.x, y, i.y)
	for i in rim.size():
		var a: Vector2 = rim[i]; var b: Vector2 = rim[(i + 1) % rim.size()]; var a0 := Vector3(a.x, 0, a.y); var b0 := Vector3(b.x, 0, b.y); for y in [t, -t]: _tri(st, bev.call(a, y), bev.call(b, y), Vector3(mid.x, y, mid.y)); _tri(st, a0, b0, bev.call(b, y), 1.0); _tri(st, a0, bev.call(b, y), bev.call(a, y), 1.0)
	return st.commit()
func _nail() -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var ways := 8; var rings := [[0.0, .0], [.024, .07], [.028, .10], [.028, .955], [.075, .965], [.078, .99], [.062, 1.0], [0.0, 1.002]]
	for j in rings.size() - 1: for i in ways:
		var c := func(q: Array, k: int) -> Vector3: var a := TAU * k / ways; return Vector3(cos(a) * q[0], sin(a) * q[0], q[1])
		var a: Vector3 = c.call(rings[j], i); var b: Vector3 = c.call(rings[j], i + 1); var d: Vector3 = c.call(rings[j + 1], i); var e: Vector3 = c.call(rings[j + 1], i + 1); _tri(st, a, e, b); _tri(st, a, d, e)
	return st.commit()
func _wood(r: RandomNumberGenerator) -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var uv := Vector2(r.randf(), r.randf()); var turns := 7; var rings := [0.0, .12, .30, .55, .80, 1.0]; var put := []
	var teeth := []; for i in turns: teeth.append(r.randf_range(-.20, .10))
	for j in rings.size():
		var row := []; for i in turns: var a := TAU * i / turns; var f: float = sqrt(rings[j]) * (1.0 + r.randf_range(-.18, .18)); row.append(Vector3(cos(a) * .070 * f, sin(a) * .036 * f, rings[j] + (teeth[i] if j == rings.size() - 1 else 0.0)))
		put.append(row)
	for j in rings.size() - 1: for i in turns: var k := (i + 1) % turns; _tri(st, put[j][i], put[j + 1][k], put[j][k], 0.0, uv); _tri(st, put[j][i], put[j + 1][i], put[j + 1][k], 0.0, uv)
	for i in turns: _tri(st, put[-1][i], Vector3(0, 0, .84), put[-1][(i + 1) % turns], 0.0, uv)
	return st.commit()

func _piece(kind: String, size: float, to: Node3D, red := false) -> MeshInstance3D:
	var n := Build.mesh(to, _mesh[kind].pick_random(), Vector3.ZERO, _mats[kind + ("_red" if red else "")]); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.set_meta("size", size); return n
## Lying so that it goes point first along that way.
static func along(way: Vector3, roll := 0.0) -> Basis: var z := -way.normalized(); var x := (Vector3.UP if absf(z.y) < .9 else Vector3.RIGHT).cross(z).normalized(); return Basis(x, z.cross(x), z) * Basis(Vector3(0, 0, 1), roll)

func update(dt: float) -> void:
	_next -= dt * rate; if rate > 0.0 and _next <= 0.0: _next = randf_range(.6, 1.4); _one()
	for i in range(_air.size() - 1, -1, -1): if _fly(_air[i], dt): _air.remove_at(i)
	for q in _in: var h: Hand = q.h; var c := h.carry(); q.n.visible = h.seen and visible; q.t += dt; q.n.global_transform = Transform3D(c.basis.orthonormalized() * (q.b as Basis) * Basis(Vector3(1, 0, 0), .10 * exp(-q.t * 7.0) * sin(q.t * 70.0)), c * (q.at as Vector3)).scaled_local(Vector3.ONE * q.size)

func _one() -> void:
	_turn += 1; var what: String = ["miss", "post", "hand", "miss", "hand", "post"][_turn % 6]; if what == "hand" and (hurts <= 0 or not _to_hand()): what = "post" if _turn % 2 == 0 else "miss"
	if what == "post": _to_post()
	elif what == "miss": _past_you()
func _ahead() -> Vector3: var g := -p.cam.global_basis.z; g.y = 0.0; return g.normalized()

func _to_post() -> void:
	var c: Vector3 = post_at.call(); var from_you := c - p.eye(); from_you.y = 0.0; from_you = from_you.normalized(); var side := 1.0 if randf() < .5 else -1.0; var way := -(from_you.rotated(Vector3.UP, side * randf_range(.75, 1.35))); way.y = randf_range(-.28, .10); way = way.normalized(); var kind: String = ["wood", "nail", "glass", "wood"].pick_random()
	var size: float = {"wood": randf_range(.26, .55), "nail": randf_range(.085, .12), "glass": randf_range(.16, .30)}[kind]; var up := randf_range(-.42, .16)
	_air.append({"n": _piece(kind, size, self), "way": way, "t": 0.0, "kind": kind, "to": "post", "at": Vector3(0, up, 0) - way * .052, "deep": size * (.12 if kind == "wood" else .32), "roll": randf() * TAU, "bend": Vector3(randf() - .5, randf() * .4, randf() - .5) * 5.0})
func _past_you() -> void:
	var way := -(_ahead().rotated(Vector3.UP, randf_range(-.45, .45))); way.y = randf_range(-.16, .06); way = way.normalized(); var side := way.cross(Vector3.UP) * (1.0 if randf() < .5 else -1.0); var kind: String = ["glass", "wood", "wood", "glass", "nail"].pick_random()
	_air.append({"n": _piece(kind, {"wood": randf_range(.45, 1.1), "nail": .11, "glass": randf_range(.22, .46)}[kind], self), "way": way, "t": 0.0, "kind": kind, "to": "miss", "at": side * randf_range(.19, .34) + Vector3(0, randf_range(-.10, .16), 0), "deep": 0.0, "roll": randf() * TAU, "bend": Vector3(randf() - .5, randf() * .4, randf() - .5) * 5.0})
func _to_hand() -> bool:
	var h: Hand = p.hands[_turn / 3 % 2]; if not h.seen: h = p.hands[1 - p.hands.find(h)]
	if not h.seen or _spot.get(h, 0) >= SPOTS.size(): return false
	var k: int = _spot.get(h, 0) + (3 if h.left else 0); var s: Array = SPOTS[k % SPOTS.size()]; _spot[h] = _spot.get(h, 0) + 1; hurts -= 1; var m := Vector3(-1, 1, 1) if h.left else Vector3.ONE
	_air.append({"n": _piece(s[0], s[3], self, true), "h": h, "local": s[1] * m, "dir": (s[2] * m).normalized(), "t": 0.0, "kind": s[0], "to": "hand", "deep": s[4], "size": s[3], "roll": randf_range(-.5, .5), "bend": Vector3(randf() - .5, randf() * .4, randf() - .5) * 4.0}); return true

func _fly(q: Dictionary, dt: float) -> bool:
	q.t += dt; var n: MeshInstance3D = q.n; var left: float = LONG - q.t; var way: Vector3; var goal: Vector3; var size: float = n.get_meta("size")
	if Snd.trace and q.t == dt: print("SHARD %s %s" % [q.kind, q.to])
	match q.to:
		"hand": var c: Transform3D = q.h.carry(); way = (c.basis.orthonormalized() * (q.dir as Vector3)).normalized(); goal = c * (q.local as Vector3)
		"post": way = q.way; goal = (post_at.call() as Vector3) + q.at
		_: way = q.way; goal = p.eye() + q.at if left > 0.0 else q.get("last", p.eye() + q.at); q.last = goal
	if not q.has("said") and left < .13: q.said = true; Snd.play("st_fly%d" % (randi() % 4), n if q.to == "miss" else goal, 5.0 if q.to == "miss" else -5.0, "World", .8, randf_range(.85, 1.2) * (.8 if q.kind == "wood" else 1.05))
	if left <= 0.0 and q.to != "miss": _hits(q, way, goal); return true
	var far := clampf(left / LONG, 0.0, 1.0); n.global_transform = Transform3D(along(way, q.roll + left * 9.0) * Basis(Vector3(1, 0, 0), .5 * far * sin(q.t * 17.0)), goal - way * FAST * left + (q.bend as Vector3) * far * far).scaled_local(Vector3.ONE * size)
	if left < -.45: n.queue_free(); return true
	return false

func _hits(q: Dictionary, way: Vector3, goal: Vector3) -> void:
	var n: MeshInstance3D = q.n; var size: float = n.get_meta("size")
	if q.to == "post":
		n.reparent(post); n.global_transform = Transform3D(along(way, q.roll), goal + way * q.deep).scaled_local(Vector3.ONE * size); Snd.play("st_shatter" if q.kind == "glass" else "st_stick%d" % (randi() % 3), goal, 4.0, "World", .8, randf_range(.9, 1.15)); for h in p.hands: h.buzz(.55, .06)
		var b := n.basis; var t := create_tween(); t.tween_method(func(u: float): if is_instance_valid(n): n.basis = b * Basis(Vector3(1, 0, 0), .13 * exp(-u * 6.0) * sin(u * 85.0)), 0.0, .8, .8)
	else:
		if Snd.trace: print("CUT ", p.hands.find(q.h), " at ", goal, " palm ", (q.h as Hand).palm(), " way ", way)
		var h: Hand = q.h; var c := h.carry(); var b := c.basis.orthonormalized().inverse() * along(way, q.roll); _in.append({"n": n, "h": h, "b": b, "at": (q.local as Vector3) + (q.dir as Vector3) * q.deep, "size": q.size, "t": 0.0, "hole": q.local}); _mats[q.kind + "_red"].set_shader_parameter("bloody", (q.deep + .010) / q.size)
		Snd.play("st_stab", goal, 2.0, "World", .5, randf_range(1.15, 1.4)); h.buzz(1.0, .30); cuts[h] = true
## Where it comes out, for the skin. The hand's own mirror is in the frame it is worked out in, so a left one is written down as a right one.
func bleeding(h: Hand) -> PackedVector4Array:
	var all := PackedVector4Array(); for q in _in: if q.h == h and all.size() < 8: var m := Vector3(-1, 1, 1) if h.left else Vector3.ONE; var at: Vector3 = (q.hole as Vector3) * m; all.append(Vector4(at.x, at.y, at.z, 1.0 - exp(-q.t * .45)))
	while all.size() < 8: all.append(Vector4.ZERO)
	return all
func let_go() -> void:
	rate = 0.0; for q in _air: q.n.queue_free()
	_air.clear()
