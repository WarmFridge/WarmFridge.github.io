class_name Rattle
extends Node3D
## The living room when the ground moves, and when the wind has hold of the house: what trembles, what swings, what walks to the edge and goes over it.
## It hangs in the living room itself, so that whatever has fallen shakes with the floor it lies on. Your own head is left alone: it is the room that moves, a few millimetres of it.

signal dusty(at: Vector3, much: float)   # something comes down from the ceiling here
const TOP := .4215
const KITCHEN := Vector3(-3.85, 1.55, -2.15)
const GLASS := Vector3(1.50, 1.40, -2.92)
const CRAYONS := [.5, -.3, 1.2]          # which way each of them lies
const FLAT := 1.157                      # a bowl that lies on its rim
var quake := 0.0                         # how hard the ground shakes, 0 to 1
var wind := 0.0                          # how hard the wind has hold of the walls, 0 to 1
var tumble := Tumble.new()
var mess := Mess.new()
var house: StormHouse
var p: Player
var running := true
var _t := 0.0
var _stand := {}                         # what only stands there -> where, how easily it moves, and whether it is on its way somewhere
var _swing: Array[Dictionary] = []       # what hangs from something, or rocks on its foot
var _cup: Array[Dictionary] = []
var _lamp := {}                          # the last of them
var _curtains: Array[ShaderMaterial] = []
var _shards: Array[MeshInstance3D] = []
var _voices := {}
var _tick := 0.0
var _slosh := Vector2.ZERO
var _slosh_v := Vector2.ZERO
var _bowl_at := Vector3(.06, TOP, -1.04)
var _tilt := 0.0
var _spoon_out := false
var _first := {}                         # what has hit the floor already
var _buzz := 0.0

func setup(h: StormHouse, player: Player, blocks: Array) -> void:
	house = h; p = player; h.den.add_child(self); add_child(mess); mess.setup(h); mess.pat.connect(func(at: Vector3, hard: float): Snd.play("st_pat%d" % (randi() % 4), _world(at), -9.0 + minf(hard, 4.0) * 1.4, "World", .8, randf_range(.9, 1.15)))
	for b: Array in blocks: tumble.blocks.append(b[0])
	tumble.carpet = 7.0; tumble.blocks.append(AABB(Vector3(-5, -.5, -4), Vector3(8, 3, 1.1))); tumble.hit.connect(_hit); var q := h.parts
	# loose things that stand about
	for k in [["mug", .8], ["spoon", 1.3], ["cray0", .8], ["cray1", .9], ["cray2", .7], ["photo", .9], ["vase", .8], ["book0", .25], ["book1", .25], ["book2", .25]]: _stand[q[k[0]]] = {"at": (q[k[0]] as Node3D).transform, "k": k[1], "s": _stand.size() * 1.7, "walk": Vector3.ZERO}
	q.coffee.reparent(q.mug); q.second.reparent(q.clock); q.needle.reparent(q.baro); q.fan.reparent(q.rod)
	# and what hangs. How fast it swings, how far in the quake, how far in the wind
	for k in [[["rod"], [Vector3(1, 0, 0), Vector3(0, 0, 1)], 4.6, .15, .10], [["pic0"], [Vector3(0, 0, 1)], 5.2, .13, .09], [["pic1"], [Vector3(1, 0, 0)], 5.7, .17, .12], [["pic2"], [Vector3(0, 0, 1)], 6.6, .16, .0], [["clock"], [Vector3(0, 0, 1)], 7.4, .07, .05], [["baro"], [Vector3(0, 0, 1)], 8.0, .08, .05], [["lamp", "shade"], [Vector3(1, 0, 0), Vector3(0, 0, 1)], 7.0, .055, .030]]:
		var s := {"id": k[0][0], "n": k[0].map(func(i): return q[i]), "ax": k[1], "w": k[2], "q": k[3], "g": k[4], "a": [0.0, 0.0], "v": [0.0, 0.0], "to": 0.0, "s": _swing.size() * 2.3}; s.b = s.n.map(func(n): return (n as Node3D).basis); _swing.append(s); _lamp = s
	for i in 2: _cup.append({"n": q["cup%d" % i], "a": 0.0, "v": 0.0, "way": 1.0 - 2.0 * i, "next": 1.0 + i})
	for k in ["cur0", "cur1"]: var m: ShaderMaterial = (q[k] as MeshInstance3D).material_override.duplicate(); (q[k] as MeshInstance3D).material_override = m; h.mats.append(m); h.upstairs.append(m); _curtains.append(m); (q[k] as MeshInstance3D).extra_cull_margin = .3
	_crack(); _break_up(q.vase); for k in ["book0", "book1", "book2", "pic2", "vase", "spoon"]: Tumble.hull(q[k].mesh)

## The window again, but in splinters, small ones in the middle and long ones at the sides. Until it breaks nobody sees that.
func _crack() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_custom_format(0, SurfaceTool.CUSTOM_RGB_FLOAT); var r := RandomNumberGenerator.new(); r.seed = 8; var n := 10; var at := PackedVector3Array()
	for j in n + 1:
		for i in n + 1: var u := 2.0 * i / n - 1.0; var v := 2.0 * j / n - 1.0; var a := .30 * Vector2(r.randf() - .5, r.randf() - .5); u += a.x * float(i > 0 and i < n); v += a.y * float(j > 0 and j < n); at.append(Vector3(1.5 + .62 * signf(u) * pow(absf(u), 1.3), 1.4 + .60 * signf(v) * pow(absf(v), 1.3), -2.955))
	for j in n:
		for i in n:
			var q := j * (n + 1) + i; var two := [[q, q + 1, q + n + 2], [q, q + n + 2, q + n + 1]] if r.randf() < .5 else [[q, q + 1, q + n + 1], [q + 1, q + n + 2, q + n + 1]]
			for k: Array in two:
				var mid := (at[k[0]] + at[k[1]] + at[k[2]]) / 3.0; st.set_color(Color(r.randf(), r.randf(), r.randf(), r.randf())); st.set_custom(0, Color(mid.x, mid.y, mid.z)); st.set_normal(Vector3.BACK)
				for m in 3: st.set_uv(Vector2(float(m == 0), float(m == 1))); st.add_vertex(at[k[m]])
	_splinters = Build.mesh(house.den, st.commit(), Vector3.ZERO, Flood._shader("burst")); _splinters.custom_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 4, 8)); _splinters.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _splinters.visible = false
## And in it comes.
func burst(flash: float) -> void:
	if _since < 0.0: _since = 0.0; house.parts.pane.visible = false; _splinters.visible = true; _splinters.material_override.set_shader_parameter("eye", house.den.global_transform.affine_inverse() * p.eye()); wind = 1.8
	_splinters.material_override.set_shader_parameter("t", _since); _splinters.material_override.set_shader_parameter("flash", flash)
var _splinters: MeshInstance3D
var _since := -1.0
func _world(at: Vector3) -> Vector3: return StormHouse.DEN * at
func _n(f: float, s: float) -> float: var a := _t * TAU * f + s * 3.1; return .6 * sin(a) + .4 * sin(a * 1.37 + s * 5.3)
## Where the light of the lamp has gone to.
func sway() -> Vector3: var s := _lamp; return (Basis(Vector3(1, 0, 0), s.a[0]) * Basis(Vector3(0, 0, 1), s.a[1])) * Vector3(0, .38, 0) - Vector3(0, .38, 0)

func update(dt: float) -> void:
	if not running: return
	if _since >= 0.0: _since += dt
	_t += dt; var q := quake; var w := wind; var a := maxf(q, w * .62)
	var big := .0036 * q + .0022 * w * w; house.den.transform = StormHouse.DEN if big < .00002 else StormHouse.DEN * Transform3D(Basis.from_euler(Vector3(_n(8.3, 0), .5 * _n(6.1, 1), _n(9.7, 2)) * big * .36), Vector3(_n(9.1, 3), .5 * _n(11.3, 4), _n(7.7, 5)) * big)
	for n: Node3D in _stand.keys(): _tremble(n, _stand[n], a, dt)
	for s in _swing: _swings(s, dt)
	for c in _cup: _claps(c, dt)
	_bowl(a, dt); var lift := .015 * w + .10 * w * w * w; for m in _curtains: m.set_shader_parameter("sway", Vector4(lift + .004 * q, .003 * q + .012 * w + .05 * w * w * w, 3.0 + 7.0 * w, _t))
	house.parts.sash.position = Vector3(1.5 + .0012 * a * _n(12.7, 7), 1.4 + .0008 * a * absf(_n(10.9, 8)), -2.985 + .0016 * a * _n(14.1, 9)); house.parts.tv.position = StormHouse.TV + Vector3(_n(9.9, 11), absf(_n(12.3, 12)), _n(8.7, 13)) * .0022 * a
	tumble.jolt = Vector3(sin(_t * 31.0) + sin(_t * 47.0 + 1.0), 0, sin(_t * 37.0 + 2.0) + sin(_t * 53.0)) * 1.7 * q; tumble.balls.clear()
	for h in p.hands: if h.seen: var o := StormHouse.DEN.affine_inverse() * h.palm(); if o.y < 1.0: tumble.balls.append(Vector4(o.x, o.y, o.z, .045))
	tumble.step(dt); mess.update(dt); _sounds(q, w)
	# and you feel it in what you hold, in fits
	_buzz -= dt; if _buzz < 0.0 and maxf(q, w * .5) > .02: _buzz = randf_range(.04, .12); for h in p.hands: h.buzz(clampf(.05 + maxf(q, w * .5) * randf_range(.15, .55), 0.0, .6), .06)

func _sounds(q: float, w: float) -> void:
	_voice("st_quake_loop", null, linear_to_db(maxf(pow(q, .75), .30 * w * w)) + 1.0); _voice("st_rattle_loop", _world(GLASS), linear_to_db(maxf(.75 * q, .85 * pow(w, 1.3))) + 2.0); _voice("st_dishes_loop", _world(KITCHEN), linear_to_db(maxf(.80 * q, .55 * pow(w, 1.6))) + 2.0)
	_tick -= dt_of(); if _tick < 0.0 and maxf(q, w * .6) > .015 and _tilt < .3: _tick = randf_range(.10, .42) if q > .1 else randf_range(.25, .9); Snd.play("st_spoon%d" % (randi() % 3), _world(_bowl_at), -13.0 + 9.0 * maxf(q, w * .6), "World", .8, randf_range(.95, 1.06))
func dt_of() -> float: return get_process_delta_time()
func _voice(id: String, at, db: float) -> void:
	if db < -44.0: if _voices.has(id): Snd.fade(_voices[id], -60.0, .4, true); _voices.erase(id)
	if db < -44.0: return
	if not _voices.has(id): _voices[id] = Snd.play(id, at, 0.0, "World", 2.0); _voices[id].gain = -60.0
	var v: Snd.Voice = _voices[id]; v.gain = lerpf(v.gain, db, .16)

func _tremble(n: Node3D, s: Dictionary, a: float, dt: float) -> void:
	var at: Transform3D = s.at; var go: Vector3 = s.walk
	if go != Vector3.ZERO: at.origin += go * dt * (.35 + 1.3 * absf(_n(1.7, s.s))); at.basis = Basis(Vector3.UP, dt * .5 * _n(.6, s.s)) * at.basis; s.at = at
	var m: float = a * float(s.k); if m < .004: n.transform = at; return
	var i: float = s.s; n.transform = Transform3D(Basis.from_euler(Vector3(_n(10.3, i), 1.4 * _n(7.9, i + 1.0), _n(11.7, i + 2.0)) * .014 * m) * at.basis, at.origin + Vector3(_n(9.7, i + 3.0) * .0011, absf(_n(12.1, i + 4.0)) * .0024 * (.5 + .5 * _n(1.3, i)), _n(10.9, i + 5.0) * .0011) * m)
func _swings(s: Dictionary, dt: float) -> void:
	var b := Basis.IDENTITY; var w: float = s.w; var far: float = quake * s.q + wind * wind * s.g; var c := 1.1
	for i in s.ax.size(): s.v[i] += (-w * w * (s.a[i] - (s.to if i == 0 else 0.0)) - c * s.v[i] + far * c * w * 1.25 * sin(_t * w * (.96 + .05 * i) + s.s + i * 1.9 + .8 * sin(_t * .7 + s.s))) * dt; s.a[i] += s.v[i] * dt; b = b * Basis(s.ax[i], s.a[i])
	for i in s.n.size(): (s.n[i] as Node3D).basis = b * (s.b[i] as Basis)
## The doors of the kitchen cupboard: they come open, and clap shut again.
func _claps(c: Dictionary, dt: float) -> void:
	c.next -= dt * (quake * 1.6 + wind * 1.1); if c.next < 0.0: c.next = randf_range(.5, 1.5); if maxf(quake, wind) > .30: c.v += randf_range(1.6, 3.4) * (.6 + .7 * maxf(quake, wind))
	c.v -= 8.5 * dt * float(c.a > 0.0); c.a += c.v * dt
	if c.a <= 0.0:
		c.a = 0.0; if c.v < -.7: Snd.play("st_cup_bang%d" % (randi() % 3), _world(KITCHEN), -10.0 + 2.6 * minf(-c.v, 5.0), "World", 2.0, randf_range(.9, 1.1))
		c.v = -.30 * c.v if c.v < -.9 else 0.0
	if c.a > 1.75: c.a = 1.75; c.v = minf(c.v, 0.0)
	(c.n as Node3D).rotation.y = c.way * c.a

# ---------------------------------------------------------------- the table
func _bowl(a: float, dt: float) -> void:
	_slosh_v += (-_slosh * 190.0 - _slosh_v * 2.6 + Vector2(_n(2.1, 21), _n(2.3, 22)) * 16.0 * a) * dt; _slosh += _slosh_v * dt
	if a > .004 or _tilt > 0.0: mess.shove(_bowl_at + Vector3(_n(9.3, 31) * .0010, absf(_n(11.9, 32)) * .0016 * float(_tilt <= 0.0), _n(10.1, 33) * .0010) * a); mess.lean(_tilt + (.010 * a * _n(8.9, 34) if _tilt < .01 else 0.0))
	if mess.milk.visible and _tilt < .1: mess.milk.basis = Basis.from_euler(Vector3(clampf(_slosh.x, -.09, .09), 0, clampf(_slosh.y, -.09, .09))) * mess.milk.basis
	if not _spoon_out: var s: Dictionary = _stand[house.parts.spoon]; s.at = Transform3D((house.parts.bowl as Node3D).basis, (house.parts.bowl as Node3D).position)
## It walks towards you, knocks round on its foot, and goes over.
func spill() -> void:
	Snd.play("st_bowl_over", _world(_bowl_at), 2.0, "World", 1.2); var t := create_tween(); t.tween_method(func(u: float): _bowl_at.z = lerpf(-1.04, -.965, u); _tilt = .10 * sin(u * 26.0) * sin(u * 26.0) * u, 0.0, 1.0, .50); t.tween_method(func(u: float): _tilt = u, .02, FLAT, .36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_method(func(u: float): _tilt = FLAT - .13 * sin(u * PI) * (1.0 - u * .3), 0.0, 1.0, .20); t.tween_method(func(u: float): _tilt = FLAT - .035 * sin(u * PI), 0.0, 1.0, .12)
	await Clock.wait(.72); mess.spill(); Snd.play("st_pour", _world(Vector3(.06, TOP, -.80)), 1.0, "World", 1.0); for h in p.hands: h.buzz(.3, .10)
	_spoon_out = true; loose("spoon", Vector3(.42, .55, .30), Vector3(4.0, 5.0, -3.0))

## It is not standing any more: from here on it falls the way it falls.
func loose(id: String, v: Vector3, w: Vector3, pts := PackedVector3Array(), e := .20, rub := .5) -> Dictionary:
	var n: MeshInstance3D = house.parts[id]; _stand.erase(n); for i in _swing.size(): if _swing[i].id == id: _swing.remove_at(i); break
	return tumble.add(n, pts if pts.size() > 0 else Tumble.hull(n.mesh), v, w, e, rub)
func crayon(i: int, pull := .36) -> void: var n: Node3D = house.parts["cray%d" % i]; _stand.erase(n); var l := Vector3(cos(CRAYONS[i]), 0, sin(CRAYONS[i])); tumble.stick(n, .044, .0046, Basis(l.cross(Vector3.UP), l, Vector3.UP)).pull = Vector3(-pull, 0, .05) if i == 2 else Vector3(0, 0, pull)
## The mug walks to the end of the table, and over it, where you can see it land.
func mug() -> void:
	var n: Node3D = house.parts.mug; if not _stand.has(n): return
	var s: Dictionary = _stand[n]; s.walk = Vector3(-.100, 0, .006); var k := 0.0
	while _stand.has(n) and s.at.origin.x > -.618: await Clock.frame; k -= get_process_delta_time(); if k < 0.0: k = randf_range(.16, .34); Snd.play("st_mug%d" % (randi() % 3), _world(s.at.origin), -7.0, "World", 1.0, randf_range(.94, 1.08))
	if not running: return
	loose("mug", Vector3(-.20, 0, .03), Vector3(.3, 0, 3.4), Tumble.rings([[0, .010], [.010, .036], [.094, .041]]), .12, .6); await Clock.wait(.12); house.parts.coffee.visible = false; mess.flick(n.position + Vector3(-.05, .02, 0), Vector3(-.5, .2, .05))
func book(i: int) -> void:
	var n: Node3D = house.parts["book%d" % i]; if not _stand.has(n): return
	var s: Dictionary = _stand[n]; var a: Vector3 = s.at.origin; var t := create_tween(); t.tween_method(func(u: float): s.at.origin = a + Vector3(-.128 * u, 0, 0), 0.0, 1.0, .85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); await t.finished; if running: loose("book%d" % i, Vector3(-.42, 0, 0), Vector3(.2, .4, 2.6), PackedVector3Array(), .10, .7)
func picture() -> void: loose("pic2", Vector3(0, 0, .12), Vector3(.40, 0, .6))
func crooked() -> void: for s in _swing: if s.id == "pic0": s.to = .40; Snd.play("st_mug_floor", _world(house.parts.pic0.position), -6.0, "World", 1.5, 1.7); dusty.emit(house.parts.pic0.position, .3)
## The photograph on the little table falls on its face.
func photo() -> void:
	var n: Node3D = house.parts.photo; if not _stand.has(n): return
	var at: Transform3D = _stand[n].at; _stand.erase(n); var foot := Vector3(-.059, 0, -.036); var to := func(a: float) -> void: var r := Basis(Vector3(.878, 0, .479), a); n.transform = Transform3D(r * at.basis, at.origin + foot - r * foot)
	var t := create_tween(); t.tween_method(func(u: float): to.call(1.77 * u), 0.0, 1.0, .46).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN); t.tween_callback(func(): Snd.play("st_frame", _world(at.origin), -9.0, "World", 1.0, 1.35)); t.tween_method(func(u: float): to.call(1.77 - .09 * sin(u * PI)), 0.0, 1.0, .15)
func vase() -> void:
	var n: Node3D = house.parts.vase; if not _stand.has(n): return
	var s: Dictionary = _stand[n]; s.walk = Vector3(-.17, 0, .02); while _stand.has(n) and s.at.origin.x > 2.118: await Clock.frame
	if running: loose("vase", Vector3(-.30, 0, 0), Vector3(0, .3, 1.8))
func dishes() -> void: Snd.play("st_dishes_break", _world(KITCHEN), 4.0, "World", 2.6); for c in _cup: c.v = 6.0

func _hit(t: Dictionary, at: Vector3, fast: float) -> void:
	var n: Node3D = t.n; var id := ""; for k: String in ["mug", "spoon", "cray0", "cray1", "cray2", "pic2", "vase", "book0", "book1", "book2"]: if house.parts[k] == n: id = k; break
	var new := not _first.has(n); var low := at.y < .1; var to := _world(at); var k := clampf(fast * .28, 0.0, 1.0); if low: _first[n] = true
	match id:
		"mug":
			if new and low: Snd.play("st_mug_floor", to, 2.0, "World", 1.2); mess.coffee(Vector3(at.x - .06, 0, at.z + .01)); mess.flick(at + Vector3(0, .03, 0), Vector3(-.3, 1.4, 0))
			elif fast > .6: Snd.play("st_mug%d" % (randi() % 3), to, -12.0 + 9.0 * k, "World", 1.0, .85)
		"spoon": Snd.play("st_spoon%d" % (randi() % 3), to, -4.0 + 6.0 * k, "World", 1.0, .9)
		"cray0", "cray1", "cray2": Snd.play("st_crayon%d" % (randi() % 3), to, (-14.0 if low else -5.0) + 6.0 * k, "World", .8, randf_range(.92, 1.1) * (.8 if low else 1.0))
		"book0", "book1", "book2": Snd.play("st_book%s" % id[4] if new else "st_mug_floor", to, 3.0 if new else -14.0 + 8.0 * k, "World", 1.6, 1.0 if new else .8); if new: dusty.emit(at + Vector3(0, .05, 0), .25)
		"pic2": Snd.play("st_frame" if new else "st_book1", to, 4.0 if new else -12.0 + 8.0 * k, "World", 1.8, 1.0 if new else 1.5)
		"vase": if fast > 1.5 and n.visible: _smash(t)
		_: if fast > .9: Snd.play("st_jar_break%d" % (randi() % 3), to, -26.0 + 10.0 * k, "World", 1.0, randf_range(1.2, 1.6))

## The vase in pieces: every triangle of it belongs to the nearest of a few points, and each lot is a shard, with an inside.
func _break_up(n: MeshInstance3D) -> void:
	var all := n.mesh.surface_get_arrays(0); var v: PackedVector3Array = all[Mesh.ARRAY_VERTEX]; var nn: PackedVector3Array = all[Mesh.ARRAY_NORMAL]; var uv: PackedVector2Array = all[Mesh.ARRAY_TEX_UV]; var ix: PackedInt32Array = all[Mesh.ARRAY_INDEX]; var r := RandomNumberGenerator.new(); r.seed = 11; var seeds := []
	for i in 9: var a := TAU * i * .381966; seeds.append(Vector3(cos(a) * .055, .012 + .176 * (i + .5) / 9.0, sin(a) * .055))
	var st: Array[SurfaceTool] = []; for i in seeds.size(): var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); st.append(s)
	for i in range(0, ix.size(), 3):
		var mid := (v[ix[i]] + v[ix[i + 1]] + v[ix[i + 2]]) / 3.0; var best := 0; for k in seeds.size(): if mid.distance_squared_to(seeds[k]) < mid.distance_squared_to(seeds[best]): best = k
		for side in 2: for k in ([0, 1, 2] if side == 0 else [0, 2, 1]): var j: int = ix[i + k]; st[best].set_normal(nn[j] * (1.0 - 2.0 * side)); st[best].set_uv(uv[j]); st[best].add_vertex(v[j] - nn[j] * .0035 * side)
	for s in st: s.generate_tangents(); var g := MeshInstance3D.new(); g.mesh = s.commit(); if g.mesh.get_surface_count() == 0: g.free(); continue
	else: g.material_override = n.material_override; g.visible = false; add_child(g); _shards.append(g); Tumble.hull(g.mesh, 8)
func _smash(t: Dictionary) -> void:
	var n: MeshInstance3D = t.n; n.visible = false; Snd.play("st_vase", _world(n.position), 4.0, "World", 1.6); var v: Vector3 = t.v
	for g in _shards: g.transform = n.transform; g.visible = true; var o := g.basis * g.mesh.get_aabb().get_center(); tumble.add(g, Tumble.hull(g.mesh, 8), Vector3(v.x * .5, absf(v.y) * .18 + randf() * .5, v.z * .5) + Vector3(o.x, absf(o.y) * .4, o.z) * 13.0, Vector3(randf() - .5, randf() - .5, randf() - .5) * 16.0, .28, .5)
	tumble.drop.call_deferred(n)

## The ground is still again, or you have gone downstairs.
func done() -> void:
	running = false; quake = 0.0; wind = 0.0; _since = -1.0; _splinters.visible = false; house.parts.pane.visible = true; house.den.transform = StormHouse.DEN; house.parts.tv.position = StormHouse.TV; for k in _voices.keys(): Snd.fade(_voices[k], -60.0, .3, true)
	_voices.clear()
