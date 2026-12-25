class_name Flock
extends Node3D
## Every bird that is not on you. They sit on a list of perches in three levels of detail. Every one of them is seen to come from somewhere: a speck over the wood, then a bird, then a bird on a post.

const Perches := preload("res://episodes/birds_of_a_feather/perches.gd")
const TRIPS := 720
const NEVER := -99.0

var p: Player
var now := 0.0
var spots: Array = []                    # [position, angle, kind, distance, level]
var shown := PackedByteArray()
var gulls := PackedByteArray()
var kinds := {}                          # kind -> spot numbers, in a shuffled order
var sat := 0                             # how many are sitting
var mats: Array[ShaderMaterial] = []     # sitting
var air: ShaderMaterial                  # coming and going
var mob: ShaderMaterial                  # round your head
var mid := Vector3.INF                   # what the mob goes round, if it is not you
var small: ShaderMaterial                # little ones, loose in the hut
var large: ShaderMaterial
var rooms: Node3D
var centre := Vector3.ZERO
var mobs: Node3D
var landed: Array = []                   # [when, spot]: on the way in
var on_way := PackedByteArray()          # and these are the places they are making for
var out_there := Vector2(-.45, -.90)     # most of them come from over here
var touched: Callable                    # called with the place each time one comes down

var _mm: Array[MultiMesh] = []
var _who: Array = [[], [], []]           # level -> which spot each copy is on
var _at := {}                            # spot -> its place in that list
var _trips: MultiMesh
var _shade: MultiMesh                    # one shadow for every place on the ground
var shade: ShaderMaterial
var _trip := 0
var _free_at := PackedFloat32Array()
var _r := RandomNumberGenerator.new()

func setup(player: Player) -> void:
	p = player; _r.seed = 4
	for q in [["wire", Perches.WIRE], ["lane", Perches.LANE], ["fence", Perches.FENCE], ["frame", Perches.FRAME], ["tree", Perches.TREE], ["roof", Perches.ROOF], ["hedge", Perches.HEDGE], ["hutroof", Perches.HUTROOF], ["room", Perches.ROOM], ["ground", Perches.GROUND]]:
		kinds[q[0]] = []
		var a: Array = q[1]
		for i in range(0, a.size(), 4):
			var v := Vector3(a[i], a[i + 1], a[i + 2]); var d := v.length(); var k: String = "near" if q[0] == "ground" and d < 7.0 else q[0]
			if not kinds.has(k): kinds[k] = []
			kinds[k].append(spots.size()); spots.append([v, a[i + 3], q[0], d, 0 if d < 8.0 else 1 if d < 17.0 else 2])
	for k in kinds: _mix(kinds[k])
	shown.resize(spots.size()); gulls.resize(spots.size()); on_way.resize(spots.size())
	var count := [0, 0, 0]; for s in spots: count[s[4]] += 1
	for level in 3:
		var id: String = ["crow_mid", "crow_low", "crow_far"][level]; var m := ShaderMaterial.new(); m.shader = load("res://episodes/birds_of_a_feather/bird.gdshader")
		if level < 2:
			for t in ["a", "n", "r"]: m.set_shader_parameter("tex_" + t, load("res://art/%s_%s.png" % [id, t]))
			m.set_shader_parameter("tex_b", load("res://art/%s_a.png" % id.replace("crow", "gull")))
		else: m.set_shader_parameter("plain", true); m.set_shader_parameter("tex_a", load("res://art/crow_fly_a.png"))
		mats.append(m); _mm.append(_many(id, count[level], m, level == 0))
	var pl := PlaneMesh.new(); pl.size = Vector2(1, 1); pl.subdivide_depth = 11; _shade = MultiMesh.new(); _shade.transform_format = MultiMesh.TRANSFORM_3D; _shade.mesh = pl; _shade.instance_count = spots.size() - (kinds["near"] + kinds["ground"]).min()
	for i in _shade.instance_count: _shade.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * .001), Vector3.ZERO))
	shade = ShaderMaterial.new(); shade.shader = load("res://episodes/birds_of_a_feather/shade.gdshader"); var sh := MultiMeshInstance3D.new(); sh.multimesh = _shade; sh.material_override = shade; sh.custom_aabb = AABB(Vector3(-90, -5, -90), Vector3(180, 40, 180)); sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(sh)
	air = _wing(0); _trips = _many("crow_fly", TRIPS, air, false); _free_at.resize(TRIPS); _free_at.fill(NEVER)
	for i in TRIPS: _trips.set_instance_transform(i, _pack(Vector3.ZERO, Vector3.FORWARD, NEVER, .1, 0.0, 1.0, 0.0))
	mob = _wing(1); mob.set_shader_parameter("amount", 0.0); mobs = Node3D.new(); add_child(mobs); mobs.visible = false
	for q in [["crow_fly", 250, 0.0, .24], ["crow_fly_hi", 44, .31, 1.0]]:
		var n: int = q[1]; var mm := _many(q[0], n, mob, false); (get_child(get_child_count() - 1) as Node).reparent(mobs)
		for i in n: mm.set_instance_transform(i, Transform3D(Vector3(_r.randf(), _r.randf(), _r.randf()), Vector3(i / float(n), _r.randf_range(q[2], q[3]), _r.randf()), Vector3(_r.randf(), _r.randf(), _r.randf()), Vector3.ZERO))
		mm.visible_instance_count = n

	rooms = Node3D.new(); add_child(rooms); rooms.visible = false; small = _wing(2); large = _wing(2); sparrow(small); small.set_shader_parameter("big", .32); small.set_shader_parameter("rate", 13.0); small.set_shader_parameter("spread", 52.0); large.set_shader_parameter("big", .95); large.set_shader_parameter("gulls", .4); large.set_shader_parameter("spread", 24.0)
	for q in [["sparrow_fly", 230, small], ["crow_fly_hi", 11, large]]:
		var rm := _many(q[0], q[1], q[2], false); (get_child(get_child_count() - 1) as Node).reparent(rooms); rm.visible_instance_count = q[1]
		for i in q[1]: rm.set_instance_transform(i, Transform3D(Vector3(_r.randf(), _r.randf(), _r.randf()), Vector3(i / float(q[1]), _r.randf(), _r.randf()), Vector3(_r.randf(), _r.randf(), _r.randf()), Vector3.ZERO))

## You are somewhere else now: everything near that is drawn well, everything far from it is not.
func move_to(c: Vector3, fine: float, middling: float) -> void:
	clear(); centre = c; kinds["near"] = []; kinds["ground"] = []; var n := [0, 0, 0]
	for i in spots.size():
		var s: Array = spots[i]; s[3] = (s[0] as Vector3).distance_to(c); s[4] = 0 if s[3] < fine else 1 if s[3] < middling else 2; n[s[4]] += 1
		if s[2] == "ground": kinds["near" if s[3] < 6.5 else "ground"].append(i)
	for lv in 3: _mm[lv].instance_count = 0; _mm[lv].instance_count = maxi(n[lv], 1); _mm[lv].visible_instance_count = 0
	_mix(kinds["near"]); _mix(kinds["ground"])

func _wing(mode: int) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://episodes/birds_of_a_feather/wing.gdshader"); m.set_shader_parameter("mode", mode); m.set_shader_parameter("tex_a", load("res://art/crow_fly_a.png")); m.set_shader_parameter("tex_n", load("res://art/crow_fly_n.png")); return m

## The coat of a sparrow in the air, on top of any of the ways to fly.
static func sparrow(m: ShaderMaterial, coat := "sparrow") -> ShaderMaterial:
	m.set_shader_parameter("tex_a", load("res://art/%s_fly_a.png" % coat)); m.set_shader_parameter("tex_n", load("res://art/sparrow_fly_n.png"))
	m.set_shader_parameter("brown", true); m.set_shader_parameter("joint", Vector3(.050, .034, .130)); m.set_shader_parameter("gulls", -1.0); m.set_shader_parameter("tint", Vector3.ONE); return m

func _many(id: String, n: int, m: Material, shadow: bool) -> MultiMesh:
	var from: Node = load("res://art/%s.glb" % id).instantiate(); var mesh: Mesh = from.find_children("*", "MeshInstance3D", true, false)[0].mesh; from.free()
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = n; mm.visible_instance_count = 0
	var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.material_override = m; o.custom_aabb = AABB(Vector3(-90, -5, -90), Vector3(180, 40, 180)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); return mm

func _mix(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1): var j := _r.randi_range(0, i); var t = a[i]; a[i] = a[j]; a[j] = t

func all_mats() -> Array: return mats + [air, mob, shade, small, large]
func set_all(k: String, v) -> void: for m: ShaderMaterial in all_mats(): m.set_shader_parameter(k, v)

func _process(dt: float) -> void:
	now += dt; set_all("now", now); set_all("you", p.eye()); if mid != Vector3.INF: mob.set_shader_parameter("you", mid)
	for k in range(landed.size() - 1, -1, -1):
		var q: Array = landed[k]
		if now >= q[0]: landed[k] = landed[landed.size() - 1]; landed.pop_back(); on_way[q[1]] = 0; sit(q[1], gulls[q[1]] == 1); if touched.is_valid(): touched.call(spots[q[1]][0])

# ---------------------------------------------------------------- sitting

func unseen(v: Vector3) -> bool: return (v - p.eye()).normalized().dot(-p.cam.global_basis.z) < .42

func sit(i: int, gull := false) -> void:
	if shown[i] == 1: return
	var s: Array = spots[i]; shown[i] = 1; gulls[i] = 1 if gull else 0; sat += 1; var lv: int = s[4]; var n: int = _who[lv].size(); _who[lv].append(i); _at[i] = n
	var to := atan2(s[0].x - centre.x, s[0].z - centre.z); var yaw: float                         # which way is towards you
	if s[2] == "ground": yaw = to + _r.randfn(0.0, .75)
	elif s[2] == "room": yaw = to + _r.randfn(0.0, .35)
	else: yaw = s[1] + PI * .5; yaw += PI if cos(yaw - to) < 0.0 else 0.0; yaw += PI if _r.randf() < .14 else 0.0; yaw += _r.randf_range(-.18, .18)
	if s[2] == "ground": _shade.set_instance_transform(i - spots.size() + _shade.instance_count, Transform3D(Basis.IDENTITY, s[0]))
	var b := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * _r.randf_range(1.02, 1.20) * (1.10 if gull else 1.0)); _mm[lv].set_instance_transform(n, Transform3D(b, s[0])); _mm[lv].set_instance_custom_data(n, Color(_r.randf(), 1.0 if gull else 0.0, 0, 0)); _mm[lv].visible_instance_count = n + 1

func gone(i: int) -> void:
	if shown[i] == 0: return
	if spots[i][2] == "ground": _shade.set_instance_transform(i - spots.size() + _shade.instance_count, Transform3D(Basis.from_scale(Vector3.ONE * .001), Vector3.ZERO))
	shown[i] = 0; sat -= 1; var lv: int = spots[i][4]; var n: int = _at[i]; var last: int = _who[lv].size() - 1
	if n != last: var j: int = _who[lv][last]; _who[lv][n] = j; _at[j] = n; _mm[lv].set_instance_transform(n, _mm[lv].get_instance_transform(last)); _mm[lv].set_instance_custom_data(n, _mm[lv].get_instance_custom_data(last))
	_who[lv].pop_back(); _at.erase(i); _mm[lv].visible_instance_count = last

## Puts up to n more on these perches, only where you cannot see. Returns where the last of them came down.
func gather(from: Array, n: int, gull := .06, any := false) -> Variant:
	var where = null
	for _k in n:
		var kind: String = from[_r.randi() % from.size()]; var list: Array = kinds[kind]
		for _try in 14:
			var i: int = list[_r.randi() % list.size()]
			if shown[i] == 0 and on_way[i] == 0 and (any or unseen(spots[i][0])): sit(i, _r.randf() < gull); where = spots[i][0]; break
	return where

## One that you may well see arrive: sec seconds of flying, which at ten seconds is eighty metres of it.
func fly_in(i: int, sec: float, gull := false, all_round := .55) -> void:
	if shown[i] == 1 or on_way[i] == 1: return
	gulls[i] = 1 if gull else 0; on_way[i] = 1; var a := atan2(out_there.x, out_there.y) + _r.randfn(0.0, all_round); _send(spots[i][0], Vector3(sin(a), _r.randf_range(.10, .30), cos(a)), now, sec, -1.0, gull); landed.append([now + sec, i])
## n more on their way to these perches.
func fetch(to: Array, n: int, sec: float, gull := .06, all_round := .55) -> void:
	for _k in n:
		var list: Array = kinds[to[_r.randi() % to.size()]]
		for _try in 14:
			var i: int = list[_r.randi() % list.size()]
			if shown[i] == 0 and on_way[i] == 0: fly_in(i, sec * _r.randf_range(.85, 1.25), _r.randf() < gull, all_round); break
func due() -> int: return sat + landed.size()
## One that comes in by a window, in a straight line, and takes its place.
func slip_in(i: int, by: Vector3, sec: float) -> void:
	if shown[i] == 1 or on_way[i] == 1: return
	var at: Vector3 = spots[i][0]; var d := by - at; var far := maxf(Vector2(d.x, d.z).length(), .3); var t := (far + sqrt(far * far + 37.4 * far)) / 17.0; on_way[i] = 1; gulls[i] = 0; var s := (PI * (2 + _r.randi() % 7) - t * 1.3) / 30.0
	for k in TRIPS:
		var j := (_trip + k) % TRIPS
		if _free_at[j] < now: _trip = j + 1; _free_at[j] = now + sec; _trips.set_instance_transform(j, _pack(at, Vector3(d.x / far, (d.y - .20 - .55 * t) / far, d.z / far), now, sec, s, -1.0, 0.0)); _trips.visible_instance_count = maxi(_trips.visible_instance_count, j + 1); break
	landed.append([now + sec, i])

# ---------------------------------------------------------------- leaving

func _pack(at: Vector3, dir: Vector3, t0: float, dur: float, s: float, way: float, gull: float) -> Transform3D: return Transform3D(dir, Vector3(t0, dur, s), Vector3(way, gull, 0), at)

func _send(at: Vector3, dir: Vector3, t0: float, dur: float, way: float, gull: bool) -> void:
	for k in TRIPS:
		var i := (_trip + k) % TRIPS
		if _free_at[i] < now: _trip = i + 1; _free_at[i] = t0 + dur; _trips.set_instance_transform(i, _pack(at, dir, t0, dur, _r.randf(), way, 1.0 if gull else 0.0)); _trips.visible_instance_count = maxi(_trips.visible_instance_count, i + 1); return

## It gets up and goes, away from a point.
func rise(i: int, from: Vector3, wait := 0.0, dur := 7.0) -> void:
	if shown[i] == 0: return
	var at: Vector3 = spots[i][0]; var d := at - from; d.y = 0.0; d = d.normalized() if d.length() > .3 else Vector3.FORWARD; var a := atan2(d.x, d.z) + _r.randfn(0.0, .55); var g := gulls[i] == 1
	if wait > 0.0: get_tree().create_timer(wait).timeout.connect(func(): if shown[i] == 1: gone(i); _send(at, Vector3(sin(a), _r.randf_range(.22, .60), cos(a)), now, dur, 1.0, g))
	else: gone(i); _send(at, Vector3(sin(a), _r.randf_range(.22, .60), cos(a)), now, dur, 1.0, g)

## Frightens a share of the birds within reach. Returns how many went.
func scare(share: float, reach: float, spread := .7) -> int:
	var n := 0
	for lv in 3:
		for i in (_who[lv] as Array).duplicate():
			if spots[i][3] < reach and _r.randf() < share: rise(i, Vector3.ZERO, _r.randf() * spread); n += 1
	return n

func clear() -> void:
	for lv in 3: for i in (_who[lv] as Array).duplicate(): gone(i)
	landed.clear(); on_way.fill(0)
