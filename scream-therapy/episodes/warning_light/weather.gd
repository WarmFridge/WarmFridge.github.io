class_name Weather
extends Node3D
## The squall over the mast: rain, sheets of it further off, drops on the bars, lightning and its thunder, and whatever breaks loose.

const DROPS := 1500
var ep: Node3D
var amount := 0.0                        # how hard it rains, 0 to 1
var flash := 0.0                         # how bright the lightning is right now
var near := false                        # it is overhead: lightning comes by itself

var _drops: ShaderMaterial
var _far: ShaderMaterial
var _bars: ShaderMaterial
var _sparks: ShaderMaterial
var _curtain: MeshInstance3D
var _splash: MultiMeshInstance3D
var _spark: MultiMeshInstance3D
var _bolts: Array[MeshInstance3D] = []
var _bits: Array = []                    # [node, place from the foot of the mast, speed, spin]
var _bit := 0
var _flow := Vector3.ZERO
var _loop: Snd.Voice
var _next := 5.0
var _coming: Array = []                  # [seconds from now, how bright, which bolt or -1]
var _rng := RandomNumberGenerator.new()

func setup(e: Node3D) -> void:
	ep = e; _rng.seed = 5
	_drops = ep._shader("rain", "", false); add_child(_many(DROPS, _drops, 900.0))
	_far = ep._shader("curtain"); _far.set_shader_parameter("streaks", load("res://art/rain_sheet.png")); _far.render_priority = 1; var c := CylinderMesh.new(); c.top_radius = 9.0; c.bottom_radius = 9.0; c.height = 52.0; c.radial_segments = 40; c.rings = 8; c.cap_top = false; c.cap_bottom = false; _curtain = Build.mesh(self, c, Vector3.ZERO, _far); _curtain.extra_cull_margin = 30.0
	_bars = ep._shader("splash", "", false); _splash = _many(64, _bars, 60.0); ep.head.add_child(_splash)
	_sparks = ep._shader("sparks", "", false); _spark = _many(70, _sparks, 80.0); ep.cage.add_child(_spark)
	for i in 3: _bolts.append(_bolt(i))
	var steel := Mat.plain(Color(.42, .43, .44), .5, .5)
	for i in 14: var n := Node3D.new(); add_child(n); var l := _rng.randf_range(.10, .55); Build.tube(n, Vector3(0, -l, 0), Vector3(_rng.randf_range(-.05, .05), l, 0), _rng.randf_range(.010, .026), steel, 7); n.visible = false; _bits.append([n, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	for o in [_curtain, _splash, _spark]: o.visible = false
	for o: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false) + [_splash, _spark]: o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _many(n: int, m: Material, room: float) -> MultiMeshInstance3D:
	var q := QuadMesh.new(); q.size = Vector2(1, 1); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = n
	for i in n: mm.set_instance_transform(i, Transform3D.IDENTITY); mm.set_instance_custom_data(i, Color(_rng.randf(), _rng.randf(), _rng.randf(), _rng.randf()))
	var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.material_override = m; o.custom_aabb = AABB(Vector3.ONE * -room, Vector3.ONE * room * 2.0); return o

## One fork of lightning, half a kilometre high, with a few branches that go nowhere.
func _bolt(_i: int) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var k := 0; var todo: Array = [[Vector3(_rng.randf_range(-60, 60), 620, 0), Vector3(_rng.randf_range(-40, 40), -10, 0), 5.0, 0.0, 34]]
	while not todo.is_empty():
		var b: Array = todo.pop_back(); var a: Vector3 = b[0]; var e: Vector3 = b[1]; var n: int = b[4]; var at := a; var off := 0.0
		for i in n + 1:
			var u := i / float(n); off += _rng.randf_range(-1, 1) * a.distance_to(e) * .024; off *= .93; var q := a.lerp(e, u) + Vector3(off + _rng.randf_range(-3, 3), 0, 0) * (1.0 if i > 0 else 0.0)
			var way := (q - at).normalized() if i > 0 else Vector3.DOWN; var side := Vector3(-way.y, way.x, 0) * (b[2] as float) * (1.0 - .45 * u)
			for s in [-1.0, 1.0]: st.set_uv(Vector2(s * .5 + .5, u)); st.set_uv2(Vector2(b[3], 0)); st.add_vertex(q + side * s)
			if i > 0: for v in [0, 1, 2, 1, 3, 2]: st.add_index(k - 2 + v)
			k += 2; at = q
			if b[3] < .5 and i > 4 and i < n - 5 and _rng.randf() < .20: todo.append([q, q + Vector3(_rng.randf_range(-170, 170), _rng.randf_range(-190, -70), 0), 2.6, 1.0, 11])
	var m: ShaderMaterial = ep._shader("bolt", "", false); var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = m; o.visible = false; o.extra_cull_margin = 200.0; add_child(o); return o

func rain(to: float, sec: float) -> void: create_tween().tween_property(self, "amount", to, sec)
func sparks(v: float) -> void: _sparks.set_shader_parameter("amount", v); _spark.visible = v > 0.0

## 0 miles away, 1 the next village, 2 nearly on top of you. First you see it, and then you have to wait for it.
func thunder(how: int) -> void:
	var i := -1 if how == 0 else _rng.randi() % 3; var b: float = [.16, .55, 1.0][how]; _at(i, [1500.0, 1300.0, 620.0][how]); for q in [[0.0, .6], [.09, 1.0], [.26, .7]] + ([[.41, .9]] if how > 1 else []): _coming.append([q[0], q[1] * b, i])
	_later([4.2, 2.3, .55][how], "thunder%d" % how, [-2.0, 1.0, 4.0][how])
	_next = _rng.randf_range(6.0, 11.0)

func _later(sec: float, id: String, vol: float) -> void: await get_tree().create_timer(sec).timeout; Snd.play(id, null, vol); (ep.p as Player).hands.map(func(h): h.buzz(.3, .5))
## This one hits.
func strike() -> void:
	var i := _rng.randi() % 3; _at(i, 210.0); for q in [[0.0, 1.9], [.07, 1.2], [.16, 1.9], [.34, 1.1]]: _coming.append([q[0], q[1], i])
	Snd.play("strike", null, 5.0); _next = _rng.randf_range(5.0, 9.0)

func _at(i: int, far: float) -> void:
	var g := -(ep.p as Player).cam.global_basis.z; var a := atan2(g.x, -g.z) + _rng.randf_range(-.65, .65); var d := Vector3(sin(a), 0, -cos(a)); ep.outside.set_shader_parameter("flash_at", (d + Vector3(0, .32, 0)).normalized())
	if i < 0: return
	var o := _bolts[i]; o.position = ep._foot + d * far; o.basis = Basis(Vector3.UP.cross(-d), Vector3.UP, -d) * Basis.from_scale(Vector3.ONE * clampf(far / 900.0, .34, 1.3)) if far < 300.0 else Basis(Vector3.UP.cross(-d), Vector3.UP, -d); o.set_meta("from", d * far)

## Things that shake loose up here and come past you.
func debris(n: int) -> void:
	var e := (ep.p as Player).eye()
	for i in n:
		var b: Array = _bits[_bit]; _bit = (_bit + 1) % _bits.size(); var side := -1.0 if _rng.randf() < .5 else 1.0
		b[1] = e - ep._foot + ep._you * Vector3(side * _rng.randf_range(.7, 2.6), _rng.randf_range(1.0, 3.5), _rng.randf_range(-2.8, .2)); b[2] = ep._cv * .8 + Vector3(_rng.randf_range(-1.5, 1.5), _rng.randf_range(-3.0, 1.0), _rng.randf_range(-2.0, .5)); b[3] = Vector3(_rng.randf_range(-7, 7), _rng.randf_range(-4, 4), _rng.randf_range(-7, 7)); b[0].visible = true

func tick(dt: float, v: Vector3) -> void:
	var storm: float = ep._storm; var wind: Vector3 = Vector3(1.4, -7.5, 2.4).lerp(Vector3(8.5, -9.5, 3.4), storm) * (1.0 + .35 * ep._gust); var rush: Vector3 = wind - v; _flow += rush * dt
	_drops.set_shader_parameter("amount", amount); _drops.set_shader_parameter("flow", _flow); _drops.set_shader_parameter("rush", rush); _drops.set_shader_parameter("now", ep._now); _drops.set_shader_parameter("flash", flash); _drops.set_shader_parameter("tint", Vector3(.62, .66, .72) * (1.0 - .35 * ep._dusk))
	_far.set_shader_parameter("now", ep._now); _far.set_shader_parameter("slant", .25 + .75 * storm); _curtain.visible = amount > .03; _curtain.position = (ep.p as Player).eye()
	_bars.set_shader_parameter("amount", amount); _bars.set_shader_parameter("now", ep._now); _bars.set_shader_parameter("flash", flash); _bars.set_shader_parameter("at", ep._up - ep.TOP - ep.BAR0); _splash.visible = amount > .05 and ep._on_bars
	_sparks.set_shader_parameter("now", ep._now); _sparks.set_shader_parameter("speed", -ep._v)
	if amount > .01:
		if _loop == null: _loop = Snd.play("rain_loop", null, 0.0)
		_loop.gain = lerpf(-34.0, 3.0, sqrt(amount)) + 2.0 * ep._gust
	# lightning
	flash *= exp(-dt * 11.0)
	for q in _coming.duplicate():
		q[0] -= dt
		if q[0] <= 0.0: flash = maxf(flash, q[1]); _coming.erase(q); if q[2] >= 0: _bolts[q[2]].set_meta("on", 1.0)
	for o in _bolts:
		var on: float = o.get_meta("on", 0.0) * exp(-dt * 7.0); o.set_meta("on", on); o.visible = on > .04
		if o.visible: (o.material_override as ShaderMaterial).set_shader_parameter("power", on * 1.4); o.position = ep._foot + (o.get_meta("from") as Vector3)
	if near:
		_next -= dt
		if _next < 0.0: thunder(1 if _rng.randf() < .45 else 2)
	for b in _bits:
		if not b[0].visible: continue
		b[2] += Vector3(0, -9.81, 0) * dt; b[2] += (wind * .6 - b[2]) * dt * .05; b[1] += b[2] * dt; b[0].position = ep._foot + b[1]; b[0].rotation += b[3] * dt
		if b[1].y < 0.0: b[0].visible = false
