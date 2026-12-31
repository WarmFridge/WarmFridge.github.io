extends Episode
## IT NEVER RAINS... Astraphobia, about seven minutes, sitting down. What happens and why is in STORY.md.

const SEAT := Vector3(0, 1.12, 0)
const EYE := Vector3(0, 1.60, 0)
const POST := Vector3(-.42, 0, -.46)
const DRAIN := Vector3(.78, 0, -1.32)
const PANE := Vector3(1.90, 1.81, -1.90)
const REST := Transform3D(Basis(Vector3.UP, .16), Vector3(.640, .660, -.20))      # the remote control, on the arm of the sofa
const LEAST := Color(.050, .042, .036)           # on your own hands, however dark it gets
const BENCH := Transform3D(Basis(Vector3.UP, -1.02), Vector3(.760, .922, -.400))
const AXLE := Vector3(.036, .062, .042)
const HIGH := 1.38                       # over the highest line on the post, and still a hand's breadth on from there: up to your neck

var house := StormHouse.new()
var pull := Pull.new()
var flood := Flood.new()
var twist := Twister.new()
var breaks := Breakup.new()
var hail := Hail.new()
var rattle := Rattle.new()
var town := Town.new()
var shards := Shards.new()
var doom := 0.0                          # how much of the world is ending: the other twisters, the fires, bolt after bolt
var env: Environment
var sun: SpotLight3D
var fill: OmniLight3D
var lamp: OmniLight3D
var dial: OmniLight3D
var slit: ShaderMaterial
var slit_pane: MeshInstance3D
var panes: ShaderMaterial
var dust: ShaderMaterial
var sparks: ShaderMaterial
var stake: Node3D
var jam: Node3D                          # the sofa you were sitting on
var near := 0.0                          # how small the basement has got

var stage := "den"
var gloom := 0.0
var rain := 0.0
var power := 1.0                         # the lamp, the fan and everything else that runs off the wall
var bulb := 0.0
var sky_light := 0.0                     # once there is no floor above you
var fair := 0.0                          # the eye
var pale := 0.0                          # how much of the day comes through once there is nothing round you any more
var juice := .30                         # what you have wound into the radio
var _bolt_t := 99.0
var _in_window := Vector4.ZERO           # what is coming down the street
var _bolt_p := 0.0
var _flash := 0.0
var show := 1
var picture := 1.0
var shrink := 0.0
var torn := 0.0
var _film := 0.0
var _colours := PackedColorArray()
var _loops := {}
var _has := {}                           # hand -> what it has hold of
var _was := {}
var _said := 0.0                         # somebody is talking
var _duck := 0.0
var _ajar := 0.0                         # the door to the basement, as long as you are still upstairs
var _deaf := 0.0
var _press := 0.0                        # the weight on your ears before the big one
var _now := 0.0
var _fan := 0.0
var _wind := 0.0
var _crank := 0.0
var _lift := 0.0
var _grip_post := {}
var _storm := false                      # it is pulling at you
var _rise := Vector3.ZERO
var _lean := Basis.IDENTITY
var _remote_free := true
var _click_was := false
var _radio_at: Dictionary
var _nail_v := Vector3.ZERO
var _pinned_by: Hand

func run() -> void:
	_build(); _begin.call()
	await prepare()
	var order := ["", "power", "cellar", "hail", "flood", "still", "twister", "eye", "end", "sky", "drop"]; var i := maxi(order.find(from), 0)
	if i < 2: _seat(); await _den(i)
	else: _stand(i); p.dark(1.0); if i > 2: p.tween_dark(1.0, 0.0, 1.2)
	for q in [["cellar", _thunder], ["hail", _hail], ["flood", _flood], ["still", _still], ["twister", _twister], ["eye", _eye], ["end", _end], ["sky", _sky], ["drop", _drop_you]]:
		if i > order.find(q[0]): continue
		if Snd.trace: print("PART %s at %.1f" % [q[0], _now])
		await q[1].call()
	Snd.muffle(20000.0); Snd.duck(0.0); Snd.duck_body(0.0); finished.emit()

var _begin := func() -> void: pass
func _exit_tree() -> void: p.cam.far = 60.0

var _wounds := [preload("res://core/hand_hurt.gdshader"), preload("res://art/hurt_a.png"), preload("res://art/hurt_b.png"), preload("res://art/spat.png")]      # for the nail, so that nothing has to be fetched then
func _build() -> void:
	var we := WorldEnvironment.new(); env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; we.environment = env; add_child(we)
	add_child(house); house.setup(); add_child(flood); flood.setup(house); add_child(twist); twist.setup(house); twist.water = flood; twist.gave.connect(_gives); add_child(breaks); breaks.setup(house); add_child(town); town.setup(house); add_child(shards); shards.setup(house, p); shards.post = house.parts.post; shards.post_at = _post_at;
	for h in p.hands: h.shades(false)
	var sore := ShaderMaterial.new(); sore.shader = _wounds[0]; spare(sore, p.hands[0]._mesh.mesh)
	add_child(pull); house.parts.peg.reparent(self); pull.setup(house, house.parts.peg)
	sun = SpotLight3D.new(); add_child(sun); sun.shadow_enabled = true; sun.spot_range = 18.0; sun.spot_attenuation = .3; sun.shadow_bias = .05; sun.shadow_normal_bias = 3.0; sun.shadow_blur = 1.8; sun.light_specular = .5
	fill = _omni(6.0, .1); lamp = _omni(5.0, .4); dial = _omni(3.6, .4)
	slit = _made("slit"); slit.set_shader_parameter("cloud", load("res://art/cloud.png")); slit.set_shader_parameter("sea", load("res://art/sea.png")); house.skies.append(slit); var q := QuadMesh.new(); q.size = Vector2(.92, .44); slit_pane = Build.mesh(house.cellar, q, Vector3(1.968, 1.81, -1.90), slit); slit_pane.rotation.y = -PI * .5; slit_pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(hail); hail.setup(flood, slit); hail.struck.connect(_struck)
	panes = _made("panes"); panes.set_shader_parameter("cloud", load("res://art/cloud.png")); house.skies.append(panes); q = QuadMesh.new(); q.size = Vector2(1.24, 1.20); var g := Build.mesh(house.den, q, Vector3(1.50, 1.40, -2.955), panes); house.parts.pane = g; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# no light through the crack on the side of the hinges: it comes out in steps
	for v in [[Vector3(.40, 2.6, .10), Vector3(-.685, StormHouse.UP + 1.2, -3.47)], [Vector3(.40, 2.6, .10), Vector3(.385, StormHouse.UP + 1.2, -3.47)], [Vector3(1.5, .50, .10), Vector3(-.15, StormHouse.UP + 2.14, -3.47)]]: var bm := BoxMesh.new(); bm.size = v[0]; Build.mesh(house.shaft, bm, v[1], Mat.plain(Color.BLACK)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for i in 4: _puffs.append(_made("dust")); flood._many(self, 70, _puffs[i])
	dust = _made("dust"); flood._many(self, 240, dust); sparks = _made("spark"); flood._many(self, 90, sparks)
	var note: MeshInstance3D = house.parts.note; _write(note); note.transform = Transform3D(Basis(Vector3.UP, .30) * Basis(Vector3(1, 0, 0), -.06).scaled(Vector3.ONE * 1.30), Vector3(-.408, 1.62, -.402))
	house.parts.radio.transform = BENCH; _radio_at = flood.float_it(house.parts.radio, Vector2(BENCH.origin.x, BENCH.origin.z), .16, -1.02); stake = house.parts.f_stake; stake.visible = false
	jam = Node3D.new(); add_child(jam); Build.mesh(jam, Build.mesh_in("storm_sofa"), Vector3.ZERO, house._mat("storm_sofa")); jam.visible = false
	var im: Image = (load("res://art/storm_film_light.png") as Texture2D).get_image(); if im.is_compressed(): im.decompress()
	for i in im.get_width(): _colours.append(im.get_pixel(i, 0))
	house.parts.remote.global_transform = house.DEN * REST; house.parts.lid.rotation.y = -.10
	_radio_box = (house.parts.radio as MeshInstance3D).mesh.get_aabb(); _furniture(); rattle.setup(house, p, _den_things.blocks.filter(func(b): return (b[0] as AABB).end.y > .01)); rattle.dusty.connect(func(at: Vector3, much: float): _puff(house.DEN * at, much)); for h in p.hands: h.walls = _solid.bind(h); h.stick = .010; h.least(LEAST); h.hit.connect(func(_at: Vector3, fast: float): if fast > .25: h.buzz(.12, .02))
	# the car goes round with its lights on. Nobody is in it
	var car: Node3D = twist.car; for x in [-.66, .66]: var l := glow(car, twist.nose + Vector3(x, 0, 0), 1.7, Color(1, .95, .82), 1.0); l.name = "lamp%d" % int(x > 0)

func _made(id: String) -> ShaderMaterial: return Flood._shader(id)
func _omni(reach: float, shine: float) -> OmniLight3D: var l := OmniLight3D.new(); add_child(l); l.omni_range = reach; l.light_specular = shine; l.omni_attenuation = 1.0; return l

# ---------------------------------------------------------------- where you are
func _seat() -> void:
	stage = "den"; house.cellar.visible = false; for b in house.bits: b.visible = false
	flood.visible = false; pull.visible = false; house.parts.peg.visible = false; house.parts.radio.visible = false; house.parts.crank.visible = false; _ajar = 0.0; house.open(0.0); p.place(house.DEN * SEAT, -house.DEN.basis.z, Vector3.UP); p.limits = house.DEN * AABB(Vector3(-.8, .5, -.9), Vector3(1.6, 1.35, 1.4))
func _stand(i := 2) -> void:
	rattle.done(); stage = "cellar"; show = 0; power = 0.0; gloom = 1.6; rain = 1.0; house.cellar.visible = true; for b in house.bits: b.visible = true
	flood.visible = true; pull.visible = true; house.parts.peg.visible = true; house.parts.radio.visible = true; house.parts.crank.visible = true; house.parts.remote.visible = false; pull.a = .9; pull.wind = .6; p.place(EYE, Vector3.FORWARD, Vector3.UP); p.bump = _bumps; _walled = true; _room()
	for h in p.hands: _drop(h)
	if i >= 4: for q in PUNCHED: hail.punch(q[0], q[1], q[2])
	if i >= 5: _filled()
	if i >= 7: _bare()
## Your head stays in the room, and above the water: it comes up to your neck, and wherever you lean it is right under your chin.
var _walled := false
func _room() -> void:
	if not _walled: return
	var e := p.eye(); var low := maxf(.45, flood.level + .075 + .064 * flood.chop + flood.suck * (.03 + .16 * exp(-Vector2(e.x, e.z + .9).length_squared() * 1.6))); p.limits = AABB(Vector3(-.95, low + _lift, -.95), Vector3(1.75, maxf(2.15 - .05 * near - low, .20), 1.8))
func _bumps(way: Vector3) -> void:
	var e := p.eye(); if way.y > absf(way.x) + absf(way.z) and flood.level > .3: flood.ring(Vector2(e.x, e.z), 1.6); Snd.play("st_dip%d" % (randi() % 4), e - Vector3(0, .14, 0), -6.0, "World", .5, .85); return
	Snd.play("m_thud", e - way.normalized() * .12, -9.0, "World", .4, .8); for h in p.hands: h.buzz(.4, .05)
## The window is gone: nothing but a hole in the wall, with the yard and the sky in it, and brown water that stands up to its edge.
func _burst_in() -> void: _behind = 1.0; slit.set_shader_parameter("bare", 2.0); tween(1.5, func(u: float): slit.set_shader_parameter("full", lerpf(.93, .20, u)))
## For starting in the middle: the water is in already, or the house is off already.
func _filled() -> void: flood.puddle = 99.0; flood.seep = 3.0; flood.level = HIGH; pull.nail = false; house.parts.nail.visible = false; pull.slip = .6; _burst_in(); house.every("wet", HIGH + .02); _close(1.0); jam.visible = true; jam.transform = _jammed(1.0); flood.drop_in("limb", Vector2(.78, -1.75), Vector3.INF, 1.45); flood.drop_in("picture", Vector2(-.95, -.9))
func _bare() -> void:
	pull.gone = true; pull.visible = false; house.parts.peg.visible = false; house.door.visible = false; house.den.visible = false; house.parts.cover.visible = false; house.shaft.visible = false; twist.visible = true; twist.orbit(false); for k in house.bits.size(): if k != Twister.EDGE: house.bits[k].visible = false; house.bits[k].set_meta("off", true)
	house.parts.beam.visible = false; house.parts.bulb.visible = false; jam.visible = false; slit_pane.visible = false; _close(0.0); sky_light = 1.0; gloom = 1.8; pale = .24; _telly_up()

# ---------------------------------------------------------------- sounds that go on
func _loop(id: String, at = null, db := 0.0, sec := 2.0, ref := 1.5) -> void:
	if _loops.has(id) and is_instance_valid(_loops[id].player): _to(id, db, sec); return
	var v := Snd.play(id, at, 0.0, "World", ref); v.gain = -60.0; _loops[id] = v; Snd.fade(v, db, sec)
func _to(id: String, db: float, sec: float) -> void: if _loops.has(id): Snd.fade(_loops[id], db, sec)
func _off(id: String, sec := 1.0) -> void:
	if _loops.has(id): Snd.fade(_loops[id], -60.0, sec, true); _loops.erase(id)
func _all_off(sec: float) -> void: for k in _loops.keys(): _off(k, sec)
## The machine says something, and everything else holds back a little.
func _say(id: String, pause := .6) -> void:
	var tv: bool = id in ["x1", "x2", "x3", "x12", "x17", "x18", "x19", "x20"]; var n := Snd.length(id); _said = n; Snd.play(id, house.DEN * StormHouse.SCREEN if tv and stage == "den" else (house.parts.tv as Node3D) if tv else (house.parts.radio as Node3D), (3.0 if tv else 1.0) + (4.0 if id in ["x10", "x15", "x7"] else 0.0), "Radio", 2.2 if tv else 1.0); await wait(n + pause)

# ---------------------------------------------------------------- lightning
var _bolt_a := 0.0
var _bolt_n := 0.0
func _bolt(much: float, way := 99.0) -> void: _bolt_t = 0.0; _bolt_p = much; _bolt_n += 1.0; _bolt_a = way if way < 90.0 else twist.beast.x + randf_range(-1.1, 1.1) if twist.beast.w > .5 else randf() * TAU
func _shake(much: float) -> void: dust.set_shader_parameter("hit", _now); dust.set_shader_parameter("much", much); for h in p.hands: h.buzz(minf(much, 1.0), .25)
func _jars(much: float) -> void:
	Snd.play("st_jars%d" % (randi() % 3), Vector3(-2.1, 1.3, -1.7), -8.0 + 7.0 * much, "World", 1.6)
	for i in 8: var j: Node3D = house.parts["jar%d" % i]; var x := j.position; var go := minf(x.x + randf() * .035 * much, -2.105); tween(.9, func(u: float): j.position = Vector3(lerpf(x.x, go, u), x.y + absf(sin(u * 40.0 + i)) * .004 * (1.0 - u) * much, x.z + sin(u * 23.0 + i) * .003 * (1.0 - u)); j.rotation.y += .01 * much * sin(u * 50.0))

# ---------------------------------------------------------------- the living room
func _glass() -> Vector3: return house.DEN * Vector3(1.5, 1.4, -3.4)
## The current comes and goes: how much of it there is, and for how long.
func _dips(q: Array) -> void:
	for k in q:
		power = k[0]; torn = maxf((1.0 - k[0]) * .9, .25 * rattle.quake)
		if k[0] < 1.0: Snd.play("tube_tick", house.DEN * StormHouse.SCREEN, -8.0)
		await wait(k[1])
func _den(i: int) -> void:
	var way := house.DEN.basis * Vector3(1.52, 0, -2.95); _in_window = Vector4(atan2(way.z, way.x), 7.0, .42, 0)          # you do not get to see what it is
	_loop("st_cartoon_loop", house.DEN * StormHouse.SCREEN, -7.0, .3); _film = 0.0; _loop("st_fan_loop", house.DEN * Vector3(0, 2.1, -1.4), -10.0); _loop("fridge_loop", house.DEN * Vector3(-3.7, .8, -1.3), -14.0); p.tween_dark(1.0, 0.0, 2.2)
	if i == 0:
		_loop("st_yard_loop", _glass(), -9.0); await wait(9.0)
		# it clouds over, and it comes closer
		tween(12.0, func(u: float): gloom = .86 * u); _to("st_yard_loop", -60.0, 8.0); await wait(2.6); Snd.play("st_far1", _glass(), 3.0, "World", 4.0); await wait(4.4); Snd.play("gust0", _glass(), -10.0, "World", 2.0); _loop("st_rain_loop", _glass(), -15.0, 6.0, 2.0); tween(7.0, func(u: float): rain = .7 * u); await wait(1.6)
		await _dips([[.35, .10], [1.0, .30]]); _bolt(.55, _in_window.x + .2); await wait(1.9); Snd.play("st_mid1", _glass(), 4.0, "World", 4.0); tween(1.8, func(u: float): rattle.wind = .20 * sin(PI * u)); await wait(3.4)
	else: gloom = .86; rain = .7; _loop("st_rain_loop", _glass(), -15.0, 1.0, 2.0); await wait(1.5)
	await _quake(); await _warning()

## At first you take it for the thunder. But it does not stop, and the spoon starts to ring in your bowl.
func _quake() -> void:
	_bolt(1.0, _in_window.x - .1); await wait(.7); Snd.play("st_near0", null, -5.0); tween(4.8, func(u: float): rattle.quake = .30 * u, 0.0, 1.0, Tween.TRANS_QUAD); p.pulse = 86.0; await wait(2.3); _puff(house.DEN * Vector3(-.3, 2.42, -1.5), .25); rattle.crayon(2, .34); await wait(1.0); rattle.crayon(1, .55); await wait(.2); _dips([[.5, .08], [1.0, .2]]); await wait(1.2)
	# and then it is not a tremble any more
	Snd.play("st_quake_hit", null, 0.0); tween(.30, func(u: float): rattle.quake = lerpf(.30, 1.0, u)); p.pulse = 116.0; _bolt(.7, _in_window.x + .3); for h in p.hands: h.buzz(.9, .3)
	_puff(house.DEN * Vector3(.2, 2.42, -1.3), .6); _puff(house.DEN * Vector3(-1.5, 2.42, -2.4), .5); rattle.crayon(0, .42); rattle.mug(); _dips([[.3, .09], [1.0, .25], [.5, .06], [1.0, .1]]); await wait(.7); rattle.spill(); await wait(1.1); rattle.book(0); await wait(1.0)
	rattle.picture(); Snd.play("st_groan1", house.DEN * Vector3(-.5, 2.4, -1.5), -3.0, "World", 2.0); await wait(1.2); rattle.photo(); Snd.play("st_quake_hit", null, -4.0, "World", 1.0, .84); _puff(house.DEN * Vector3(1.3, 2.42, -1.9), .6); for h in p.hands: h.buzz(.8, .25)
	_dips([[.2, .12], [1.0, .1], [.4, .1], [1.0, .1]]); await wait(1.9)
	# it lets go, and it takes the power with it. All that is left is what drips from the table
	tween(3.0, func(u: float): rattle.quake = 1.0 - u, 0.0, 1.0, Tween.TRANS_QUAD, Tween.EASE_OUT); await wait(1.1); await _blackout(); p.pulse = 92.0; await wait(1.4); Snd.play("st_groan3", house.DEN * Vector3(1.6, 2.4, -2.0), -12.0, "World", 2.0); await wait(3.0)
	Snd.play("st_unlatch", house.knob(), -2.0, "World", 2.0); await wait(.7); Snd.play("hinge", house.knob(), -9.0, "World", 2.0); tween(4.2, func(u: float): _ajar = 1.24 * u, 0.0, 1.0, Tween.TRANS_SINE, Tween.EASE_IN_OUT); await wait(4.6)

func _blackout() -> void:
	for k in 2: power = .2; torn = 1.0; Snd.play("tube_tick", house.DEN * StormHouse.SCREEN, -4.0); await wait(.09); power = 1.0; torn = .3; await wait(.16 + .2 * k)
	power = 0.0; torn = 0.0; Snd.play("tube_die", house.DEN * StormHouse.SCREEN, -2.0); Snd.play("st_fridge_off", house.DEN * Vector3(-3.7, .8, -1.3), -5.0, "World", 2.0); Snd.play("st_fan_stop", house.DEN * Vector3(0, 2.1, -1.4), -10.0); _all_off(.06); tween(.75, func(u: float): shrink = u, 0.0, 1.0, Tween.TRANS_QUAD, Tween.EASE_OUT); await wait(.8); show = 0; shrink = 0.0

## The warning comes on by itself. And while it talks, the wind leans on the house: at first you hardly notice, and in the end nothing in this room stands still.
func _warning() -> void:
	var tv: Vector3 = house.DEN * StormHouse.SCREEN; Snd.play("tube_tick", tv, 0.0); show = 3; torn = .5; picture = .7; _loop("st_static_loop", tv, -8.0, .05); await wait(1.3); _off("st_static_loop", .1); show = 4; torn = .06; picture = 1.0
	var n := Snd.length("x_alarm"); Snd.play("x_alarm", tv, -1.0, "Radio", 2.0); _leans(.24, n, 1.12, .85); _loop("st_rain_loop", _glass(), -13.0, 7.0, 2.0); _loop("st_gale_loop", _glass(), -19.0, 9.0, 2.0); await wait(n * .55); Snd.play("gust0", _glass(), -7.0, "World", 2.0); await wait(n * .45 + .3); await _say("x1", .7)
	_loop("st_siren", house.DEN * Vector3(6, 3, -16), -3.0, 1.5, 6.0); _leans(.56, 9.5, 1.42, .95); _to("st_gale_loop", -10.0, 9.0); _to("st_rain_loop", -9.0, 9.0); _later(3.6, func(): rattle.book(1)); _later(4.8, func(): Snd.play("gust0", _glass(), -4.0, "World", 2.0)); _later(8.7, func(): Snd.play("gust1", _glass(), 0.0, "World", 2.0)); _later(9.0, func(): Snd.play("st_groan2", house.DEN * Vector3(.8, 2.4, -1.6), -3.0, "World", 2.0); _puff(house.DEN * Vector3(.8, 2.42, -1.6), .4)); await _say("x2", .35)
	Snd.play("x_over", tv, -1.0, "Radio", 2.0); _leans(.72, 2.6, 1.6, 1.0); Snd.play("hinge", house.knob(), -4.0, "World", 2.0); tween(2.2, func(u: float): _ajar = lerpf(1.24, 1.42, u)); await wait(Snd.length("x_over") + .25)
	# it has seen it. And so has the house. What breaks breaks between the sentences, so that every word can be understood
	show = 5; _said = 4.7; Snd.play("x3", tv, 7.0, "Radio", 2.2); _leans(1.0, 7.4, 2.0, 1.0); tween(7.2, func(u: float): _dusk = u); _to("st_gale_loop", -6.0, 7.2); _to("st_rain_loop", -7.0, 7.2)
	_later(4.7, func(): rattle.crooked()); _later(5.5, func(): rattle.vase()); _later(6.3, func(): _bolt(.8, _in_window.x + .16)); _later(6.6, func(): Snd.play("gust2", _glass(), 4.0, "World", 2.0)); await wait(1.0); p.pulse = 124.0; await wait(6.4)
	# and the wind answers
	_to("st_gale_loop", -1.0, .8); _to("st_rain_loop", -4.0, .8); torn = .5; rattle.dishes(); rattle.book(2); tween(1.4, func(u: float): _ajar = lerpf(1.42, 1.60, u)); await wait(1.0); torn = .15; _puff(house.DEN * Vector3(-.4, 2.42, -1.6), .8); Snd.play("st_joist", house.DEN * Vector3(.4, 2.4, -1.4), 2.0, "World", 2.0); await wait(1.2); torn = .4; await wait(.5)
	# and then the window comes in
	_bolt(1.8, _in_window.x - .13); await wait(.13); Snd.play("st_near1", null, 0.0); await wait(.42); Snd.play("st_shatter", _glass(), 7.0, "World", 2.5); _bolt(2.2, _in_window.x + .1); var s := _now; while _now < s + .55: rattle.burst(_flash); await Clock.frame
	p.dark(1.0); show = 0; rattle.done(); _all_off(.5); await wait(1.5); for k in 5: Snd.play("st_groan%d" % (k % 5), Vector3(-.15, 2.0 - k * .3, -2.8 + k * .4), -22.0, "World", 1.0, 1.5); await wait(.42)
	_stand()
## How hard the wind has hold of the house by then, how dark it is, and how much of it is rain.
func _leans(to: float, sec: float, dark_: float, wet: float) -> void: var a := rattle.wind; var g := gloom; var r := rain; tween(sec, func(u: float): rattle.wind = lerpf(a, to, u); gloom = lerpf(g, dark_, u); rain = lerpf(r, wet, u), 0.0, 1.0, Tween.TRANS_LINEAR)
func _later(sec: float, f: Callable) -> void: await wait(sec); if stage == "den": f.call()

# ---------------------------------------------------------------- the basement: thunder
func _thunder() -> void:
	_loop("st_howl_loop", house.knob(), -5.0, 1.5, 2.5); _loop("st_rain_loop", PANE, -10.0, 1.5, 1.5); _loop("st_gale_loop", null, -17.0, 2.0); _loop("st_static_loop", house.parts.radio, -22.0, 1.0, 1.0); p.tween_dark(1.0, 0.0, 1.8); pull.wind = .9; await wait(3.0)
	Snd.play("st_radio_on", house.parts.radio, -3.0); await wait(.7); Snd.play("x_wake", house.parts.radio, 0.0, "Radio"); await wait(Snd.length("x_wake") + .15); await _say("x4", .25); Snd.play("st_radio_on", house.parts.radio, -8.0, "World", 1.0, .8); await wait(1.0); await _say("x14", 2.2)
	pull.wind = 1.25; Snd.play("gust1", house.knob(), 0.0, "World", 2.5); await wait(4.0)
	_bolt(.55); await wait(4.6); Snd.play("st_mid0", null, -5.0); _shake(.10); _jars(.2); await wait(4.6)
	_bolt(.95); await wait(2.0); Snd.play("st_near0", null, -4.0); _shake(.3); _jars(.6); pull.wind = 1.5; await wait(4.8)
	# this one never comes
	_bolt(1.1); tween(3.0, func(u: float): pull.wind = lerpf(1.5, .1, u)); _to("st_howl_loop", -30.0, 3.0); _to("st_rain_loop", -26.0, 4.0); _to("st_gale_loop", -40.0, 3.0); await wait(6.8)
	_bolt(2.4); Snd.play("st_strike", null, 1.0); Snd.play("st_breaker", Vector3(-1.58, 1.42, -3.5), 4.0, "World", 2.5); sparks.set_shader_parameter("hit", _now); sparks.set_shader_parameter("much", 1.0); _shake(1.0); _jars(1.0); var lid: Node3D = house.parts.lid; tween(.5, func(u: float): lid.rotation.y = lerpf(-.10, -1.9, u), 0.0, 1.0, Tween.TRANS_BOUNCE, Tween.EASE_OUT); bulb = 2.2; pull.wind = 2.4; pull._va += 3.0
	await wait(.14); bulb = 0.0; _to("st_howl_loop", 0.0, .3); _to("st_rain_loop", -4.0, .5); _to("st_gale_loop", -10.0, .5); await wait(1.4); Snd.play("st_spark0", Vector3(-1.58, 1.42, -3.5), -4.0, "World", 1.5); sparks.set_shader_parameter("hit", _now); sparks.set_shader_parameter("much", .25); await wait(2.6); Snd.play("st_groan0", null, -9.0); await wait(1.8)
	_bolt(.8); await wait(.5); Snd.play("st_mid1", null, -5.0); tween(6.0, func(u: float): pull.wind = lerpf(2.4, .7, u)); _to("st_rain_loop", -12.0, 6.0); _to("st_gale_loop", -22.0, 6.0); _to("st_howl_loop", -12.0, 6.0); await wait(3.4)
	await _say("x5", .8); await _say("x6", .5)

func _hail() -> void:
	for q in [[1.0, -4.0], [.8, -4.0], [.5, -3.0], [.8, -4.0], [.3, -2.0], [.35, -3.0], [.2, -1.0], [.2, 0.0]]: Snd.play("st_stone%d" % (randi() % 4), Vector3(randf_range(-1.5, 1.3), 2.6, randf_range(-2.0, 1.0)), 4.0 + q[1], "World", 1.5, randf_range(.6, .8)); await wait(q[0])
	_loop("st_hail_loop", Vector3(0, 2.9, -.6), 1.0, 4.0, 2.0); await wait(3.6); _bolt(.7); await wait(1.4); Snd.play("st_near2", null, -7.0); _shake(.25); await wait(1.4)
	# the window: a star in it, a hole, and then one after the other. What comes through does not care what is in its way
	for id in ["jar1", "jar4", "jar5"]: hail.jars[id] = (house.parts[id] as Node3D).global_position + Vector3(0, .08, 0)
	hail.punch(-1.66, 1.80, 0.0); Snd.play("st_pane_crack", PANE, 3.0, "World", 1.6); await wait(2.4)
	_through(-2.12, 1.85, .030, "lid", .056); await wait(1.9); _through(-1.66, 1.80, .036, "feet", .060); _to("st_rain_loop", -4.0, .5); await wait(1.5); _through(-1.53, 1.92, .022, "lid"); _bolt(.6); await wait(1.0); hail.rate = 3.0; _through(-2.01, 1.71, .030, "you", .044); await wait(1.4)
	_through(-2.25, 1.93, .022, "feet"); await wait(.8); _through(-1.80, 1.69, .028, "jar4", .040); await wait(1.0); hail.rate = 7.0; _through(-2.02, 1.94, .026, "lid", .050); await wait(.8); _through(-1.52, 1.72, .032, "hand", .036); await wait(1.1)
	_bolt(1.0); _to("st_hail_loop", 4.0, .8); await wait(.5); Snd.play("st_near1", null, -8.0); hail.rate = 13.0; _through(-2.27, 1.76, .030, "head", .038); _jars(.4); _shake(.3); await wait(.9); _through(-1.76, 1.93, .034, "radio", .046); await wait(.8); _through(-2.15, 1.67, .026, "jar1", .040); await wait(1.0); _again("you"); await wait(.9); hail.rate = 20.0; _again("lid"); await wait(.7); _again("hand"); await wait(1.2); _again("jar5"); _bolt(.8); await wait(1.0); _again("you"); await wait(1.3)
	hail.rate = 0.0; _off("st_hail_loop", .7); await wait(.5); for k in 3: Snd.play("st_stone%d" % k, Vector3(.4, 0, -1.2), -8.0, "World", 1.0, 1.2); await wait(.5 + .3 * k)
	_to("st_rain_loop", -16.0, 3.0); await wait(2.8); await _say("x16", 2.4)

## One of them, through the glass and on to something.
func _through(z: float, y: float, wide: float, to: String, size := .0) -> void: var i := hail.punch(z, y, wide); _last_punch = (_last_punch + 1) % 6; Snd.play("st_punch%d" % _last_punch, PANE, 4.0, "World", 1.7, randf_range(.92, 1.08)); _aim(to, i, size)
func _again(to: String) -> void: _aim(to, randi() % 9, randf_range(.032, .046))
func _aim(to: String, hole: int, size: float) -> void:
	var goal := Vector3(randf_range(.3, .8), 0, randf_range(-1.1, -.5)); var fast := 7.5; var e := p.eye()
	match to:
		"lid": goal = Vector3(randf_range(1.32, 1.62), .91, randf_range(-2.2, -1.3)); fast = 5.0
		"you": goal = e - Vector3(.02, .34, 0); fast = 8.5
		"head": goal = e; fast = 8.5
		"hand": var h: Hand = p.hands[1] if p.hands[1].seen else p.hands[0]; goal = h.palm() if h.seen else e - Vector3(0, .34, 0); fast = 8.5
		"radio": goal = (house.parts.radio as Node3D).global_position + Vector3(0, .10, 0); fast = 8.0; juice = maxf(juice - .3, .1)
		_: if to.begins_with("jar"): goal = (house.parts[to] as Node3D).global_position + Vector3(0, .08, 0); fast = 10.0
	hail.at(goal, hole, fast, size)
var _last_punch := 0
const PUNCHED := [[-2.12, 1.85, .030], [-1.66, 1.80, .036], [-1.53, 1.92, .022], [-2.01, 1.71, .030], [-2.25, 1.93, .022], [-1.80, 1.69, .028], [-2.02, 1.94, .026], [-1.52, 1.72, .032], [-2.27, 1.76, .030], [-1.76, 1.93, .034], [-2.15, 1.67, .026]]
## What it does where it lands: it hurts, or something is broken.
func _struck(what: String, at: Vector3, hard: float, who: Hand) -> void:
	if Snd.trace: print("STRUCK %s %.1f at %.1f" % [what, hard, _now])
	match what:
		"lid": for h in p.hands: h.buzz(.12, .03)
		"head":
			Snd.play("st_hitme%d" % (randi() % 4), at, 4.0, "World", .5, 1.08); p.pulse += 6.0; for h in p.hands: h.buzz(.8, .12)
			tween(.42, func(u: float): p.lids(1.0 - .72 * sin(minf(u * 2.2, 1.0) * PI)); p.glare(.30 * (1.0 - u) * (1.0 - u)), 0.0, 1.0, Tween.TRANS_LINEAR)          # you flinch
		"body": Snd.play("st_hitme%d" % (randi() % 4), at, 2.0, "World", .5, randf_range(.84, .96)); p.pulse += 4.0; for h in p.hands: h.buzz(.55, .09)
		"hand": Snd.play("st_hitme%d" % (randi() % 4), at, 2.0, "World", .4, randf_range(1.0, 1.15)); who.buzz(1.0, .18); who.raw = minf(who.raw + .24, .72)
		_: if what.begins_with("jar"): hail.broken(house.parts[what]); _bolt(1.1); Snd.play("st_jar_break%d" % (randi() % 3), at, 3.0, "World", 1.6, randf_range(.92, 1.08))
var _behind := 0.0                       # how high the water stands behind the glass, 0 to 1

func _flood() -> void:
	Snd.play("st_gurgle", DRAIN, 1.0, "World", 1.4); _loop("st_rain_loop", PANE, 0.0, 5.0); _loop("st_seep_loop", DRAIN, -10.0, 4.0); flood.level = -.024; flood.puddle = .001; tween(1.6, func(u: float): flood.well = .35 * u); tween(10.0, func(u: float): flood.puddle = .19 * u; flood.level = lerpf(-.024, -.012, u)); tween(14.0, func(u: float): flood.seep = 1.5 * u); await wait(4.6); Snd.play("st_burp", DRAIN, 2.0, "World", 1.4); flood.ring(Vector2(DRAIN.x, DRAIN.z), 3.0); tween(1.6, func(u: float): flood.well = lerpf(1.25, .60, u), 0.0, 1.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	tween(21.0, func(u: float): _behind = .93 * u; slit.set_shader_parameter("full", _behind)); _loop("st_fill_loop", PANE, -4.0, 6.0); await wait(3.6); await _say("x7", .4); tween(6.0, func(u: float): flood.puddle = lerpf(.19, .52, u); flood.level = lerpf(-.012, -.004, u); flood.seep = lerpf(1.5, 3.0, u)); tween(3.0, func(u: float): pull.wind = lerpf(.7, 2.0, u)); _to("st_howl_loop", -3.0, 3.0); await wait(3.0)
	# the nail, and with it the door, and with that the water
	pull.nail = false; pull.on_nail = false; Snd.play("st_nail", Pull.NAIL, 4.0, "World", .8); _nail_v = Vector3(.5, 1.6, 2.2); tween(.5, func(u: float): pull.slip = .62 * u); pull._va = 3.2; await wait(.45); Snd.play("st_slam0", house.knob(), 3.0, "World", 2.5)
	flood.stairs = .9; flood.begin("stairs"); _loop("st_stairs_loop", Vector3(-.15, 2.4, -3.2), -6.0, .8, 1.8); await wait(1.0); _loops.st_stairs_loop.pos = Vector3(-.15, 1.0, -2.0); _to("st_stairs_loop", 1.0, 1.6); await wait(1.7)
	Snd.play("st_slosh3", Vector3(-.15, .1, -.9), 3.0); _loop("st_pour_loop", Vector3(-.15, .2, -1.0), -1.0, .5, 1.6); flood.chop = .30; tween(3.8, func(u: float): flood.surge = 1.30 * u, 0.0, 1.0, Tween.TRANS_QUAD, Tween.EASE_OUT); await wait(1.2); Snd.play("st_slosh1", Vector3(0, .1, .2), 0.0); p.breathing = true; p.pulse = 92.0
	_rises(.44, 8.5); tween(3.0, func(u: float): flood.chop = lerpf(.30, .55, u)); await wait(2.4); flood.puddle = 99.0; flood.surge = 0.0; tween(3.0, func(u: float): flood.well = .60 * (1.0 - u)); _bolt(.7); await wait(1.5); Snd.play("st_near0", null, -8.0); Snd.play("st_groan3", PANE, 0.0, "World", 2.0); await wait(2.0)
	_burst_in(); hail.out(); house.parts.frame.visible = false; Snd.play("st_burst", PANE, 5.0, "World", 2.2); Snd.play("st_pane_break", PANE, 3.0, "World", 1.8); _off("st_fill_loop", .3); flood.jet = 1.0; flood.begin("jet"); tween(1.0, func(u: float): flood.chop = lerpf(.55, 1.0, u)); flood.drop_in("limb", Vector2(.78, -1.75), Vector3(1.72, 1.80, -1.90), 1.45); _shake(.3); _to("st_pour_loop", 3.0, .4); _rises(.88, 9.0); p.pulse = 104.0; await wait(2.8)
	# the sofa you were sitting on comes down after you, and that is the way out gone
	_closer(.35, .7); await wait(1.7); jam.visible = true; Snd.play("st_groan2", house.knob(), 3.0, "World", 2.0, .7); tween(1.15, func(u: float): jam.transform = _jammed(u); flood.stairs = lerpf(.9, .55, u), 0.0, 1.0, Tween.TRANS_QUAD, Tween.EASE_IN); for k in 5: Clock.wait(.30 + .17 * k).connect(func(): Snd.play("st_slam%d" % (randi() % 2), jam, -5.0, "World", 1.8, .7))
	await wait(1.15); Snd.play("st_wall_go", Vector3(-.15, 1.6, -2.0), 1.0, "World", 1.8, .8); Snd.play("st_slam0", jam, 5.0, "World", 1.8, .6); _shake(.7); flood.ring(Vector2(-.15, -1.0), 3.0); await wait(1.6)
	Snd.play("st_groan2", Vector3(1.1, 1.2, -3.6), 2.0, "World", 2.0); await wait(1.3); Snd.play("st_wall_go", Vector3(1.1, 1.0, -3.6), 4.0, "World", 2.2); _shake(.5); tween(.40, _gives_way, 0.0, 1.0, Tween.TRANS_BACK, Tween.EASE_OUT); for i in 3: _block(i)
	flood.begin("leaks"); tween(.6, func(u: float): flood.leaks = u); flood.drop_in("picture", Vector2(.86, -2.0), Vector3(1.0, 1.55, -3.4), .5); _rises(HIGH, 20.0, Tween.TRANS_QUAD, Tween.EASE_OUT); await wait(2.6); _closer(.70, .6); p.pulse = 116.0; await wait(4.4)
	_bolt(1.0); await wait(.8); Snd.play("st_mid2", null, -5.0); await wait(2.2); _closer(1.0, .5); Snd.play("st_joist", Vector3(.1, 2.0, 0), 3.0, "World", 1.0); p.pulse = 126.0
	# up to your neck: every wave slaps at your chin
	for k in 4:
		if k == 2: _tries()
		await wait([1.9, 1.7, 2.1, 1.7][k]); var e := p.eye(); Snd.play("st_slosh%d" % [2, 4, 0, 1][k], Vector3(e.x + [.3, -.3, .1, -.2][k], flood.level, e.z - .2), -3.0 + k, "World", .5, randf_range(.95, 1.15)); flood.ring(Vector2(e.x, e.z), 1.5); if k == 2: Snd.play("breath_sharp", null, -4.0)
	# and there it stops
	tween(2.6, func(u: float): flood.stairs = .55 * (1.0 - u); flood.jet = 1.0 - u; flood.leaks = 1.0 - u); for k in ["st_stairs_loop", "st_pour_loop", "st_seep_loop"]: _off(k, 2.4)
	_to("st_rain_loop", -60.0, 3.0); _to("st_howl_loop", -60.0, 3.0); _to("st_gale_loop", -60.0, 3.0); tween(9.0, func(u: float): flood.chop = lerpf(1.0, .10, u), 0.0, 1.0, Tween.TRANS_SINE, Tween.EASE_OUT); tween(3.0, func(u: float): pull.wind = lerpf(2.0, .12, u)); await wait(3.0); tween(8.0, func(u: float): p.pulse = lerpf(116.0, 84.0, u))

## The bulb comes on for as long as it takes to see how little air is left.
func _tries() -> void:
	Snd.play("st_spark0", Vector3(-1.58, 1.42, -3.5), -3.0, "World", 1.8); sparks.set_shader_parameter("hit", _now); sparks.set_shader_parameter("much", .4)
	for q in [[1.1, .07], [.1, .10], [1.4, .9], [.3, .06], [1.2, .5], [.5, .08], [1.0, .25]]: bulb = q[0]; await wait(q[1])
	bulb = 0.0; Snd.play("tube_tick", house.parts.bulb, -6.0)
## The wall comes in by a hand's length, with the boards that were to hold it.
func _gives_way(u: float) -> void:
	for b: Node3D in [house.parts.bulge, house.parts.props]: b.position.z = .17 * u; b.rotation.x = .035 * u
## And three of its blocks come out over the top of it and go into the water.
func _block(i: int) -> void:
	await wait([.12, .45, 1.05][i]); var n: Node3D = house.parts["block%d" % i]; var at := Vector3([.78, 1.42, 1.08][i], 2.06, -3.52); var v := Vector3([-.3, .2, .05][i], .3, [1.5, 1.2, 1.9][i]); var w := Vector3([2.0, 3.1, 2.6][i], [.6, -.8, .3][i], .4); var t := 0.0; var wet := false
	Snd.play("bricks%d" % (i % 2), at, -1.0, "World", 1.6, .9 + .1 * i)
	while t < 1.6:
		t += get_process_delta_time(); var q := at + v * t - Vector3(0, 4.9 * t * t, 0)
		if not wet and q.y < flood.level: wet = true; flood.ring(Vector2(q.x, q.z), 3.0); Snd.play("st_slosh%d" % [3, 1, 4][i], Vector3(q.x, flood.level, q.z), 2.0, "World", 1.4, .85)
		n.transform = Transform3D(Basis.from_euler(w * t), q if q.y > -.5 else Vector3(0, -5, 0)); await Clock.frame
func _rises(to: float, sec: float, trans := Tween.TRANS_LINEAR, side := Tween.EASE_IN) -> void: var a := flood.level; tween(sec, func(u: float): flood.level = lerpf(a, to, u); house.every("wet", maxf(flood.level, 0.0) + .015), 0.0, 1.0, trans, side)

func _still() -> void:
	_loop("st_still_loop", null, -8.0, 2.0); if from == "still": p.tween_dark(1.0, 0.0, 1.5)
	await wait(5.2); Snd.play("st_groan1", Vector3(1.0, 2.2, -2.0), -10.0, "World", 2.0); await wait(2.4)
	# somebody has mended something, somewhere
	var box := Vector3(-1.58, 1.42, -3.5); Snd.play("st_breaker", box, -8.0, "World", 2.0); power = 1.0; bulb = 1.0; _loop("bulb_loop", house.parts.bulb, -10.0, .1, .8); _loop("st_upstairs_loop", house.DEN * StormHouse.SCREEN, 4.0, .4, 3.0); await wait(3.0)
	for q in [[.35, .2], [1.0, .9], [.5, .07], [1.0, 2.2]]: bulb = q[0]; if q[0] < 1.0: Snd.play("st_spark%d" % (randi() % 3), box, 0.0, "World", 1.8); sparks.set_shader_parameter("hit", _now); sparks.set_shader_parameter("much", .35)
	await wait(4.0); Snd.play("st_spark1", box, 3.0, "World", 1.8); sparks.set_shader_parameter("hit", _now); sparks.set_shader_parameter("much", .8); for h in p.hands: if h.palm().y < flood.level + .05: h.buzz(1.0, .35)
	for k in 5: bulb = .2 if k % 2 == 0 else 1.5; await wait(.07)
	bulb = 0.0; power = 0.0; _off("bulb_loop", .03); _off("st_upstairs_loop", .05); Snd.play("tube_die", house.parts.bulb, -4.0); await wait(2.6); await _say("x8", .8); await _say("x9", 1.4)

# ---------------------------------------------------------------- the twister
func _twister() -> void:
	if from == "twister": p.tween_dark(1.0, 0.0, 1.0); _loop("st_still_loop", null, -8.0, 1.0)
	_loop("ears_loop", null, -16.0, 4.0); tween(4.0, func(u: float): _press = lerpf(.42, 1.0, u)); p.pulse = 120.0; _to("st_still_loop", -60.0, 4.0); tween(12.0, func(u: float): flood.shiver = u); await wait(4.5); await _say("x15", 1.2); _loop("st_train_loop", null, -30.0, .5); _to("st_train_loop", -9.0, 17.0); _storm_grip = true; await _say("x10", .4)
	_loop("st_howl_loop", house.knob(), 0.0, 5.0, 2.5); tween(9.0, func(u: float): pull.wind = lerpf(.2, 3.0, u); twist.shudder = u; flood.chop = lerpf(.10, .5, u)); tween(3.0, func(u: float): _press = 1.0 - .75 * u); Snd.play("st_groan0", null, -5.0); await wait(3.0); _jars(1.0); _shake(.3); _bolt(.8); await wait(2.6); _loop("st_scream_loop", null, -12.0, 4.0); Snd.play("st_groan4", null, -2.0); _shake(.4); await wait(2.8)
	# the door, and what is behind it now
	Snd.play("st_hinges_go", house.knob(), 6.0, "World", 2.5); for h in p.hands: if _has.get(h, "") == "peg": h.buzz(1.0, .5); _drop(h)
	pull.tear(); _bolt(1.8); twist.lift(house.door, .05); twist.visible = true; house.den.visible = false; house.parts.cover.visible = false; house.parts.loft.visible = true; slit_pane.visible = false; _telly_up(); tween(4.0, func(u: float): gloom = lerpf(gloom, 1.8, u); pale = .24 * u); twist.turn = 1.0; tween(1.0, func(u: float): sky_light = .35 * u); tween(2.0, func(u: float): near = 1.0 - u; flood.crowd = 1.0 - u); _shake(.8); await wait(2.3)
	# the board right over your head first: it is bent up, one nail after the other, and the light comes in along the edge
	twist.pry(12, 2.6, 2.6); _creaks(Vector3(-.1, 2.2, .2), 5.2, 4.0); tween(5.0, func(u: float): sky_light = lerpf(.35, .7, u)); await wait(2.1); _bolt(1.2); Snd.play("st_near2", null, -7.0); await wait(3.7)
	for k in [7, 4]: twist.pry(k, 1.5, 2.0); _creaks(house.bits[k].position, 3.5, 1.0); await wait(1.25)
	# through the hole you have been looking up into your own living room. Now that goes, in one piece, like the lid of a box
	_bolt(1.3); twist.haul(house.parts.loft, Vector3(0, 2.47, 1.45), Vector3(1, 0, 0), 1.9, 2.3, .62); await wait(.4); twist.pry(13, 1.5, 2.0); await wait(1.2); Snd.play("st_house_go", null, 6.0); _dip = 9.0; _shake(.9); _bolt(1.6); await wait(1.3)
	# and then everything that is left, with what holds it up
	Snd.play("st_groan0", null, 4.0, "World", 1.0, .8); _to("st_train_loop", -3.0, 3.0); _to("st_scream_loop", -5.0, 3.0); _shake(.7); _bolt(1.3); var k := 0
	for q in [8, 1, 10, 3, 5, 9, 0, 2, 11]: Clock.wait(.28 * k).connect(twist.pry.bind(q, 1.5, 1.9)); k += 1
	_creaks(Vector3(0, 2.2, .6), 4.4, -2.0); twist.haul(house.parts.beam, Vector3(0, 2.0, 1.5), Vector3(1, 0, 0), 1.8, 2.6, .35); twist.haul(house.parts.bulb, Vector3(0, 2.0, 1.5), Vector3(1, 0, 0), 1.8, 2.6, .35, false); tween(3.6, func(u: float): sky_light = lerpf(.7, 1.0, u)); await wait(1.0)
	_creaks(Vector3(-.15, 2.6, -2.4), 3.9, 1.0); twist.haul(house.shaft, Vector3(-.15, 2.25, -3.45), Vector3(-1, 0, 0), 1.4, 2.5, .35); await wait(3.8)
	Snd.play("st_wall_torn1", null, 1.0, "World", 1.0, .85); _dip = 9.0; _shake(1.0); _bolt(1.7); twist.lift(jam, .5); sky_light = 1.0; _storm = true; for h in p.hands: h.hurt(true)
	shards.hurts = 3; Clock.wait(1.6).connect(shards.set.bind("rate", .75)); dust.set_shader_parameter("up", 1.0); dust.set_shader_parameter("much", 1.0); tween(3.0, func(u: float): flood.suck = u); flood.spray.set_shader_parameter("up", Vector3(0, 6, 0)); _loop("st_horn_loop", twist.car, 3.0, 2.0, 5.0); await wait(2.6)
	for id in ["sheet", "carton", "basket", "picture", "ball", "tin"]:
		for f in flood.floats: if f.node == house.parts["f_" + id]: f.fly = 0.0
		if id in ["carton", "ball"]: _bolt(randf_range(.8, 1.6)); Snd.play("st_near%d" % (randi() % 3), null, -7.0)
		await wait(1.0)
	_bolt(1.5); Snd.play("st_near1", null, -5.0); await wait(2.5); shards.let_go()

## Wood that is being bent until it breaks, so that the worst of it falls on the moment when it goes.
func _creaks(at: Vector3, sec: float, db: float) -> void:
	_creak = (_creak + 1) % 4; var v := Snd.play("st_strain%d" % _creak, at, db, "World", 1.8, minf(4.6 / sec, 1.0)); if sec < 4.6: v.player.seek(4.6 - sec)
var _creak := 0
var _popped := -9.0
var _ripped := -9.0
var _rips := 0
var _tears := []
var _dip := 0.0                          # the wind holds back a little for whatever breaks, or you would not hear it
## A nail lets go somewhere over your head, or the last one does.
func _gives(n: Node3D, at: Vector3, how: float) -> void:
	if how < 1.0:
		if _now - _popped < .14: return
		_popped = _now; _dip = maxf(_dip, 3.0); Snd.play("st_pop%d" % (randi() % 6), at, 5.0 + 8.0 * how, "World", 1.8, randf_range(.82, 1.08)); _puff(at, .35 + how * .6); for h in p.hands: h.buzz(.25 + .5 * how, .05)
	elif n != house.shaft:
		_dip = 9.0; if _now - _ripped < .45: return
		_tears = _tears.filter(func(v): return is_instance_valid(v) and v.player.playing and v.player.get_playback_position() < 1.6); if _tears.size() > 2: return          # three at once is all that anybody can hear
		_ripped = _now; _rips = (_rips + 1) % 6; var tear := Snd.play("st_rip%d" % _rips, at, 7.0, "World", 2.0, randf_range(.86, 1.04)); if tear != null: _tears.append(tear)
		_puff(at, 1.0); _shake(.55); if randf() < .4: _bolt(randf_range(.6, 1.2))
var _puffs := []
var _puffed := 0
func _puff(at: Vector3, much: float) -> void: var m: ShaderMaterial = _puffs[_puffed]; _puffed = (_puffed + 1) % _puffs.size(); m.set_shader_parameter("spot", Vector4(at.x, at.y, at.z, .22 + .25 * much)); m.set_shader_parameter("hit", _now); m.set_shader_parameter("much", clampf(much, .25, 1.0))

## It gets smaller: the ceiling comes down, the light goes, everything that floats comes to you, and it all sounds as if it were in here with you.
func _close(u: float) -> void: near = u; twist.sag = u; flood.crowd = u; _press = .42 * u
func _closer(to: float, sec: float) -> void: var a := near; tween(sec, func(u: float): _close(lerpf(a, to, u)), 0.0, 1.0, Tween.TRANS_BACK, Tween.EASE_OUT); Snd.play("st_groan%d" % (randi() % 5), Vector3(.2, 2.1, -.3), 3.0, "World", .8, .8); Snd.play("st_dust", Vector3(0, 2.0, -.3), -4.0, "World", .8); _shake(.35)
## Your sofa, on its way down the stairs, end first. It gets as far as the middle of them.
func _jammed(u: float) -> Transform3D:
	var a := atan2(2.45 / 11.0, .235); var along := Vector3(0, -sin(a), cos(a)); var b := Basis(along, Vector3(-1, 0, 0), along.cross(Vector3(-1, 0, 0))); var v := lerpf(-2.3, 0.0, u);          # with the seat towards you, so that you know it again
	return Transform3D(b.scaled(Vector3.ONE * .90) * Basis(Vector3(0, 1, 0), .05 * u) * Basis(Vector3(1, 0, 0), .07 * u), Vector3(-.15, 1.84, -2.10) + along * v)

## The television has stayed: on its side of a piece of floor that is still nailed to one joist, with the corner knocked off it and its back open.
func _telly_up() -> void:
	var tv: Node3D = house.parts.tv; var at := Transform3D(Basis(Vector3.UP, -.36) * Basis(Vector3(1, 0, 0), .16), Vector3(.70, 2.315, -2.24)); var w: Node3D = house.parts.wreck; var l: Node3D = house.parts.ledge
	house.parts.set.visible = false; tv.reparent(self); tv.global_transform = at; tv.visible = true; w.reparent(tv); w.transform = Transform3D.IDENTITY; l.global_transform = at; w.visible = true; l.visible = true

func _eye() -> void:
	if from == "eye": p.tween_dark(1.0, 0.0, 1.0)
	_storm = false; p.pulse = 78.0; tween(3.2, func(u: float): fair = u); tween(4.0, func(u: float): twist.turn = lerpf(1.0, .08, u); flood.suck = 1.0 - u; flood.chop = lerpf(.5, .03, u); flood.shiver = 1.0 - u; _press = .25 * (1.0 - u)); dust.set_shader_parameter("much", 0.0); for k in ["st_train_loop", "st_scream_loop", "st_howl_loop", "ears_loop", "st_horn_loop"]: _off(k, 2.2)
	await wait(2.0); twist.orbit(false); _loop("st_eye_loop", null, -8.0, 4.0); twist.paper(); await wait(5.6); await _say("x11", 4.6)

# ---------------------------------------------------------------- the other side of it
func _end() -> void:
	if from == "end": fair = 1.0; twist.turn = .08; twist.paper(); p.tween_dark(1.0, 0.0, 1.0); _loop("st_eye_loop", null, -8.0, 1.0); await wait(1.5)
	# the television comes on by itself. Nothing in this street has any power
	var tv: Node3D = house.parts.tv; Snd.play("tube_tick", tv, 3.0, "World", 2.0); show = 3; torn = .4; picture = 1.0; await wait(.7); show = 4; torn = .1; Snd.play("x_call", tv, 0.0, "Radio", 2.2); await wait(Snd.length("x_call") + .2); show = 6; await _say("x12", 1.3); show = 8; torn = .5; tween(.4, func(u: float): torn = lerpf(.5, .1, u)); await _say("x17", 1.6)
	# and it knows how long you have. It gets dark from the edge of the sky inwards, and the wall of it closes
	twist.beast.w = 1.0; twist.beast.y = 4.6; show = 9; p.pulse = 96.0; _off("st_eye_loop", 6.0); _loop("st_yard_loop", null, -9.0, 5.0); _loop("st_howl_loop", null, -20.0, 6.0); await _say("x18", .35)
	tween(9.8, func(u: float): twist.near = u; twist.over.set_shader_parameter("close", u); _dim(u), 0.0, 1.0, Tween.TRANS_QUAD, Tween.EASE_IN); tween(9.8, func(u: float): twist.turn = lerpf(.08, 1.2, u * u); flood.chop = lerpf(.03, .6, u * u); flood.shiver = u; _press = .30 * u)
	Snd.play("x19", tv, 4.0, "Radio", 2.4); _said = 10.5
	for i in 10:
		show = 10 + i; if i == 3: Snd.play("st_wall_comes", null, -2.0)
		if i in [4, 6, 8]: _shake(.15 + .05 * i); _jars(.3 + .08 * i); Snd.play("st_groan%d" % (i / 2), POST, -4.0 + i, "World", 1.5, .9)
		p.pulse = 96.0 + 5.0 * i; await wait(1.0)
	# one. And then nothing at all: no light, no wind, only you
	Snd.play("tube_die", tv, 3.0, "World", 2.0); show = 0; _all_off(.12); _said = 0.0; _press = 0.0; pale = 0.0; gloom = 2.0; var turning := twist.turn; twist.turn = .05; flood.chop = .02; flood.shiver = 0.0; twist.beast.y = 1.55; p.dark(1.0); breaks.ready_to_go(); twist.rim.visible = false; house.parts.hole.visible = false; await wait(.7); p.tween_dark(1.0, .55, .5); await wait(2.2)
	p.dark(0.0); _bolt(2.0, twist.beast.x - .2); Snd.play("st_near1", null, 3.0); for h in p.hands: h.buzz(1.0, .3)
	await wait(.55); tween(1.5, func(u: float): doom = u); shards.hurts = 3; shards.rate = 1.0; twist.turn = turning; tween(1.2, func(u: float): twist.turn = lerpf(turning, 1.9, u); flood.chop = lerpf(.02, .9, u); flood.shiver = u); p.pulse = 150.0; show = 3; torn = .9
	_storm_grip = true; _loop("st_train_loop", null, 1.0, 1.6); _loop("st_scream_loop", null, -3.0, 1.2); _loop("st_gale_loop", null, -6.0, .5); twist.orbit(true); _loop("st_horn_loop", twist.car, 4.0, 1.0, 5.0); await wait(1.0)
	# it takes the walls
	tween(2.6, func(u: float): pale = lerpf(.10, .42, u); gloom = lerpf(2.0, 1.52, u)); _storm = true; tween(1.8, func(u: float): flood.top.set_shader_parameter("gone", u)); for q in twist._pages: q.down = false; breaks.throw(q.n, randf() * .8, .1, Vector3(randf() - .5, 3.0, randf() - .5) * 2.0)
	for h in p.hands: h.hurt(true)
	shards.rate = 1.7; shards.hurts += 6; dust.set_shader_parameter("up", 1.0); dust.set_shader_parameter("much", 1.0); flood.suck = 1.0; Snd.play("st_tv_falls", tv, -2.0); show = 0; breaks.throw(tv, 0.0, .15, Vector3(2, 5, -3)); breaks.throw(house.parts.ledge, .35, .10, Vector3(-1, 4, -4)); twist.rip(Twister.EDGE, .15); _bolt(1.6); await wait(.5)
	# each side leans first, and grinds, and only then does it go
	_dip = 9.0; Snd.play("st_wall_torn0", Vector3(1.8, 1.2, -1), 7.0, "World", 2.5); breaks.go("right", 2.0, 1.2); for q in ["laundry", "well", "frame"]: breaks.throw(house.parts[q], 1.2 + .5 * randf(), .5, Vector3(3.5, 2.5, randf() - .5))
	_runs_out(0, 1.5); Clock.wait(1.5).connect(func(): tween(7.0, func(u: float): flood.level = lerpf(HIGH, -.4, u); house.every("wet", HIGH), 0.0, 1.0, Tween.TRANS_QUAD, Tween.EASE_OUT)); _shake(1.0); tween(7.5, func(u: float): for h in p.hands: h.raw = .85 * u); await wait(2.0)
	_dip = 9.0; Snd.play("st_rip2", Vector3(0, 1.5, -3.5), 5.0, "World", 2.0); Snd.play("st_wall_torn1", Vector3(-.5, 1.2, -3.6), 6.0, "World", 2.5); breaks.go("end", 1.8, 1.1); _runs_out(1, 1.4); for q in ["bulge", "props", "box", "lid", "heater"]: breaks.throw(house.parts[q], .9 + .7 * randf(), .5, Vector3(randf() - .5, 2.0, -3.0))
	_shake(.8); _bolt(1.8); await wait(1.8); breaks.go("left", 1.6, 1.0); _runs_out(2, 1.2); breaks.throw(house.parts.shelf, .8, .5, Vector3(-3, 2, 0)); for i in 8: breaks.throw(house.parts["jar%d" % i], .5 + .1 * i, .1, Vector3(-1.0 + randf(), 2.5, randf() - .5))
	_dip = 9.0; Snd.play("st_wall_torn2", Vector3(-2.3, 1.2, -1), 6.0, "World", 2.5); breaks.go("back", 1.4, 1.0); _runs_out(3, 1.1); breaks.throw(house.parts.behind, .9, .5, Vector3(0, 2, 3)); breaks.throw(house.parts.stairs, 1.0, .7, Vector3(.5, 4, -1.5)); Snd.play("st_house_go", null, 2.0); _shake(1.0); await wait(2.0)
	breaks.throw(house.parts.bench, .1, .5, Vector3(3, 2, .5)); _radio_at.fly = 0.0; _off("st_static_loop", .2); for q in breaks.town: if randf() < .75: breaks.throw(q, randf() * 1.5, 2.0, Vector3(0, 6, 0))
	# there is nothing between you and it any more
	tween(9.0, func(u: float): twist.beast.y = lerpf(1.55, 1.0, u)); _to("st_train_loop", 4.0, 2.0); _bolt(1.8, twist.beast.x - .5); Snd.play("st_near2", null, -3.0); await wait(2.2); _bolt(1.6, twist.beast.x + .45); Snd.play("st_near0", null, -3.0); await wait(1.6)

## A side is open, and what stood in here runs out through it.
func _runs_out(side: int, after: float) -> void: await wait(after); var at := [Vector3(1.9, .8, -1.1), Vector3(-.3, .8, -3.7), Vector3(-2.4, .8, -1.1), Vector3(-.3, .8, 1.5)][side] as Vector3; Snd.play("st_burst", at, 3.0, "World", 2.5, .72 + .05 * side); Snd.play("st_slosh3", at, 2.0, "World", 2.0, .7); tween(1.7, func(u: float): flood.burst[side] = u, 0.0, 1.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
var _storm_grip := false
var _dusk := 0.0                          # how far the daylight has gone out of the living room
var _shut_at := {}
func _dim(u: float) -> void: fair = 1.0 - smoothstep(.12, .62, u)

## Something that was part of a house goes through your hand, and into the post if that is what you are holding.
func _nailed() -> void:
	var h: Hand = null; for q in p.hands: if q.seen and (_has.get(q, "") == "post" or h == null and not _has.values().has("post")): h = q
	if h == null: await wait(1.0); return
	if Snd.trace: print("NAILED ", p.hands.find(h), " ", _has, " eye ", p.eye(), " grip ", p.hands[0].grip(), p.hands[0].holding(), p.hands[0].seen)
	_pinned_by = h; _tug = 0.0; if _has.get(h, "") == "post": _grip_post[h].stay = true; _strain(h, 0.0)
	stake.visible = true; Snd.play("st_stab", h.palm(), 6.0, "World", .5); h.buzz(1.0, .6); p.hands[1 - p.hands.find(h)].buzz(.5, .2); h.raw = 1.0; _bolt(1.7); p.pulse = 170.0; tween(.05, func(u: float): _stuck = u); tween(2.6, func(u: float): _blood = u, 0.0, 1.0, Tween.TRANS_SINE, Tween.EASE_OUT); await wait(1.9)
var _stuck := 0.0
var _blood := 0.0

func _sky() -> void:
	if from == "sky": _gone_already(); await wait(1.0)
	await _nailed(); await _taken()
## For starting in the sky: the basement has been taken apart already.
func _gone_already() -> void:
	doom = 1.0; flood.burst = Vector4.ONE; flood.top.set_shader_parameter("gone", 1.0); for h in p.hands: h.hurt(true); shards.cuts[h] = true
	shards.hurts = 5; shards.rate = 1.7; fair = 0.0; pale = .42; gloom = 1.52; twist.near = 1.0; twist.beast = Vector4(twist.beast.x, 1.0, twist.beast.z, 1.0); twist.turn = 1.9; twist.orbit(true); twist.rim.visible = false; breaks.ready_to_go(); house.parts.hole.visible = false; flood.level = -.4; flood.suck = 1.0; for s in breaks.bits: for n in breaks.bits[s]: n.visible = false
	for q in ["laundry", "well", "frame", "bulge", "props", "box", "lid", "heater", "shelf", "behind", "stairs", "bench", "tv"]: house.parts[q].visible = false
	for i in 8: house.parts["jar%d" % i].visible = false
	house.bits[Twister.EDGE].visible = false; _storm = true; _storm_grip = true; p.pulse = 150.0; p.tween_dark(1.0, 0.0, .6); _loop("st_train_loop", null, 4.0, .5); _loop("st_scream_loop", null, -3.0, .5); _loop("st_gale_loop", null, -6.0, .5); _loop("st_horn_loop", twist.car, 4.0, 1.0, 5.0)

## First you weigh nothing any more, and it goes quiet. Then it takes you.
func _taken() -> void:
	Snd.play("st_hinges_go", POST, 5.0, "World", 1.5, .7); Snd.play("st_groan2", POST, 3.0, "World", 1.5, 1.4); _shake(.8); _walled = false; p.limits = AABB(); _bolt(1.3); _calm = true; shards.rate = 0.0
	tween(4.2, func(u: float): _rise = Vector3(.30 * u, 2.9 * u + .05 * sin(_now * 1.7) * u, -.35 * u); _lean = Basis(Vector3(.8, .1, .5).normalized(), .30 * u), 0.0, 1.0, Tween.TRANS_SINE, Tween.EASE_IN_OUT)
	tween(2.6, func(u: float): _press = .80 * u); _to("st_train_loop", -10.0, 2.6); _to("st_scream_loop", -20.0, 2.6); _to("st_gale_loop", -24.0, 2.0)
	# the car goes by. There is nobody in it
	var hub: Node3D = twist.car; twist.hold_car = true; var from_ := hub.global_transform; var g := -p.cam.global_basis.z; g.y = 0.0; g = g.normalized(); var side := g.cross(Vector3.UP); if _pinned_by == p.hands[1]: side = -side
	var e := p.eye() + Vector3(0, 2.0, 0); var a := e + g * 17.0 + side * 2.6 + Vector3(0, 3.0, 0); tween(.95, func(u: float): hub.global_transform = Transform3D(Basis(Vector3(.3, .9, .2).normalized(), u * 1.6) * from_.basis, from_.origin.lerp(a, u) + Vector3(0, 3.0 * sin(u * PI), 0)))
	await wait(1.0); var turned := hub.global_basis.orthonormalized(); var horn: Snd.Voice = _loops["st_horn_loop"]; horn.vol = 9.0; var b := e - g * 15.0 + side * 2.2 - Vector3(0, 3.4, 0); var d := (b - a).normalized(); var face := Basis.looking_at(d if twist.ahead < 0.0 else -d, Vector3.UP); var by := false; var t := 0.0
	while t < 1.0:
		await Clock.frame; t += get_process_delta_time() / 1.45; var u := clampf(t, 0.0, 1.0); var k := u * (.55 + .45 * u); var at := a.lerp(b, k); hub.global_transform = Transform3D(Basis(d, 2.4 * u) * turned.slerp(face, smoothstep(0.0, .5, u)), at); var near_ := (p.eye() - at).dot(g); _beam = smoothstep(0.0, .4, u) * float(near_ < -1.0)
		if near_ > -3.0 and not by: by = true; horn.player.pitch_scale = .84; Snd.play("gust2", hub, 8.0, "World", 2.0, 1.25); for h in p.hands: h.buzz(.8, .2)
	_beam = 0.0; p.beam(Vector3.ZERO, 0.0); _off("st_horn_loop", .1); Snd.play("st_smash", b, 0.0, "World", 4.0); hub.visible = false; await wait(1.3)
	await _swallowed()

const SKY := 340.0                        # and how high the cloud is
const FAST := 55.0                        # nobody falls faster than this
const TOP := 215.0                        # how high it takes you, in metres
var _flown := Vector3.ZERO                # how far the lamps have to come along
## Up the inside of it. You hang on to a post that hangs on to nothing.
func _swallowed() -> void:
	_calm = false; _next = .3; shards.rate = 1.5; shards.hurts = 5; p.cam.far = 520.0; town.visible = true; for l in [house.den]: l.visible = false
	Snd.play("st_rip4", null, 5.0); Snd.play("gust1", null, 8.0, "World", 1.0, 1.2); Snd.play("st_house_go", null, 0.0, "World", 1.0, .8); for k in ["st_train_loop", "st_scream_loop", "st_gale_loop"]: _to(k, 5.0, .15)
	tween(.55, func(u: float): p.glare(1.0 - smoothstep(.22, 1.0, u), Color(.86, .92, 1.0))); _press = 0.0; _bolt(2.0); p.pulse = 175.0; for h in p.hands: h.buzz(1.0, .8)
	var a0 := _rise; var l0 := _lean; tween(.9, func(u: float): twist.over.set_shader_parameter("inside", u)); tween(1.5, func(u: float): breaks.waste.set_shader_parameter("clear", u)); tween(2.0, func(u: float): twist.turn = lerpf(1.9, 2.6, u))
	var up := func(t: float) -> void:
		var u := t / 11.5; var v := u - .035 * (1.0 - exp(-u / .035)); var s := 1.0 - pow(1.0 - clampf(v / .965, 0.0, 1.0), 1.55); var a := 6.4 * s; var wide := 2.8 * smoothstep(0.0, .25, s)
		_rise = a0 + Vector3(sin(a) * wide, (TOP - a0.y) * s, (1.0 - cos(a)) * wide); _lean = Basis(Vector3(cos(a), .1, sin(a)).normalized(), .26 * smoothstep(0.0, .1, u) * (.7 + .3 * sin(t * 1.9))) if t > .6 else l0.slerp(Basis(Vector3(cos(a), .1, sin(a)).normalized(), .26 * smoothstep(0.0, .1, u) * (.7 + .3 * sin(t * 1.9))), t / .6)
		twist.tall = maxf(_rise.y, .01); twist.over.set_shader_parameter("high", _rise.y / 13.0); town.ground.set_shader_parameter("blow", _now)
	tween(11.5, up, 0.0, 11.5, Tween.TRANS_LINEAR); await wait(1.4)
	# the house from over the road
	var seen := -p.cam.global_basis.z; _past(breaks.town[0], 2.9, 8.8, 15.0, 1.0, .5); _light_in(breaks.town[0], 1.0); Snd.play("st_house_go", breaks.town[0], 7.0, "World", 5.0, .9); await wait(1.15); _bolt(2.1, atan2(seen.z, seen.x) + .25); Snd.play("st_near0", null, 2.0); await wait(.75); _bolt(1.6, atan2(seen.z, seen.x) - .3); await wait(1.0)
	# and your own television, still on
	var tv: Node3D = house.parts.tv; for i in range(breaks._air.size() - 1, -1, -1): if breaks._air[i].n == tv: breaks._air.remove_at(i)
	show = 20; torn = .35; picture = 1.0; tv.visible = true; _tv_comes(tv); await wait(.9); _said = 5.2; Snd.play("x20", tv, 11.0, "Radio", 2.6); await wait(Snd.length("x20") + .1); var out := Snd.play("x_over", tv, 3.0, "Radio", 2.6); await wait(1.55); torn = 1.0; await wait(.25); Snd.stop(out); show = 0; Snd.play("st_tv_falls", tv, 2.0, "World", 2.0); _bolt(1.6); await wait(.9)
	# into the cloud
	for h in p.hands: h.buzz(1.0, 1.0)
	tween(.5, func(u: float): p.dark(u)); Snd.play("gust2", null, 8.0, "World", 1.0, .9); await wait(1.15)

func _light_in(n: Node3D, much: float) -> void:
	var m := n as MeshInstance3D; if m == null or not m.material_override is ShaderMaterial: return
	m.material_override = m.material_override.duplicate(); m.material_override.set_shader_parameter("lamps", much); house.skies.append(m.material_override)
## Something big comes up from under you, turns once in front of you, and goes on. It is always the same way round from where you look, so that you see what it is.
func _past(n: Node3D, sec: float, wide: float, from_below: float, size: float, spin: float) -> void:
	for i in range(breaks._air.size() - 1, -1, -1): if breaks._air[i].n == n: breaks._air.remove_at(i)
	var g := -p.cam.global_basis.z; var a0 := atan2(g.z, g.x) - .9; var mid: Vector3 = (n as MeshInstance3D).mesh.get_aabb().get_center(); n.visible = true
	tween(sec, func(u: float):
		var a := a0 + 1.8 * u; var c := p.eye() + Vector3(cos(a) * wide, lerpf(-from_below, from_below * .9, u), sin(a) * wide); var b := (Basis(Vector3(.6, .3, .7).normalized(), .5 + spin * 3.0 * u) * Basis(Vector3.UP, a)).scaled(Vector3.ONE * size); n.global_transform = Transform3D(b, c - b * mid), 0.0, 1.0, Tween.TRANS_LINEAR).finished.connect(func(): n.visible = false)
func _tv_comes(tv: Node3D) -> void:
	var g := -p.cam.global_basis.z; var a0 := atan2(g.z, g.x); var side := Vector3(-sin(a0), 0, cos(a0))
	tween(6.1, func(u: float):
		var k := smoothstep(0.0, .21, u); var out := smoothstep(.80, 1.0, u); var ahead_ := Vector3(cos(a0), 0, sin(a0)); var c := p.eye() + ahead_ * (lerpf(5.5, 1.75, k) + 9.0 * out) + side * (lerpf(-4.0, .25, k) + 5.0 * out) + Vector3(0, lerpf(-6.0, -.05, k) + .10 * sin(_now * 2.3) + 5.0 * out, 0)
		var face := Basis.looking_at(-(p.eye() - c).normalized(), Vector3.UP); tv.global_transform = Transform3D(Basis(ahead_, .22 * sin(_now * 1.6) + 2.0 * out) * face * Basis(Vector3.UP, .35 * sin(_now * .9)), c - face * Vector3(0, .25, 0)), 0.0, 1.0, Tween.TRANS_LINEAR).finished.connect(func(): tv.visible = false)

## Out over the top, and it lets go. No sound, and no weight. Then all the way back.
func _drop_you() -> void:
	_walled = false; p.limits = AABB()
	if from == "drop": _gone_already(); _all_off(.1); p.dark(1.0); p.cam.far = 520.0; town.visible = true; breaks.waste.set_shader_parameter("clear", 1.0); _rise = Vector3(0, TOP, 0); await wait(.3)
	stage = "thrown"; _storm = false; _calm = true; shards.let_go(); twist.over.set_shader_parameter("inside", 0.0); twist.flung = 1.0; gloom = 1.45; pale = .50; _all_off(.35); _press = .55; _loop("wind_loop", null, -20.0, .6)
	twist.beast = Vector4(twist.beast.x, .50, .15, 1.0); twist.turn = .8; var g := -p.cam.global_basis.z; g.y = 0.0; g = g.normalized(); twist.beast.x = atan2(g.z, g.x) + .62; for q in twist._round: q.hub.visible = false
	var h: Hand = _pinned_by; var side := g.cross(Vector3.UP); p.pulse = 120.0; tween(.35, func(u: float): p.dark(1.0 - u)); _bolt_a = twist.beast.x + .3; await wait(.7); _bolt(1.9, twist.beast.x + .35)
	# the post goes its own way, and your hand comes off the nail
	if h != null: Snd.play("st_stab", h.palm(), 3.0, "World", .5, .80); h.buzz(1.0, .4)
	if _pinned_by: _holed = _pinned_by
	_pinned_by = null; stake.reparent(house.parts.post); for q in p.hands: _grip_post.erase(q); _has.erase(q); q.pinned = null; q.clasp = PackedVector3Array()
	var r0 := _rise; var l0 := _lean; tween(3.4, func(u: float): _rise = r0 + (g * 5.0 - side * 1.2) * u + Vector3(0, 1.8 * u - 5.0 * u * u * u, 0); _lean = Basis(side, -1.1 * u) * l0, 0.0, 1.0, Tween.TRANS_LINEAR); await wait(1.0)
	Snd.play("st_far1", null, -4.0); await wait(.9); _bolt(1.7, twist.beast.x - .2); await wait(.5)
	await _thrown(g, side)

## From up there it takes more than seven seconds. You tip over once, slowly, and then you see all of it coming.
func _thrown(g: Vector3, side: Vector3) -> void:
	var start := p.global_transform; var eye0 := p.eye(); var mine := p.cam.transform.origin; var look := p.cam.global_basis.orthonormalized(); var hit := Vector3(g.x * 5.2 - .3, 0, g.z * 5.2 - 1.0) - side * 1.5; hit.y = breaks.high.call(hit.x, hit.z) + .17; var tall := eye0.y - hit.y; var sec := FAST / 9.8 * acosh(exp(tall * 9.8 / (FAST * FAST)))
	# what you were sitting on when it began comes down beside you
	var sofa := Build.mesh(self, Build.mesh_in("storm_sofa"), Vector3.ZERO, house._mat("storm_sofa")); sofa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var middle := sofa.mesh.get_aabb().get_center()
	var q2 := Quaternion((Basis.looking_at(Vector3.DOWN, g) * look.inverse()).orthonormalized()); var t := 0.0; var warned := false; p.pulse = 180.0; _press = 0.0; _off("wind_loop", 1.0); _loops["rush"] = Snd.play("rush_loop", null, 0.0); (_loops["rush"] as Snd.Voice).gain = -40.0; _loop("st_gale_loop", null, -30.0, .05); Snd.play("gust0", null, 0.0, "World", 1.0, 1.2)
	while true:
		await Clock.frame; t += get_process_delta_time(); var u := clampf(t / sec, 0.0, 1.0); var q := Quaternion.IDENTITY.slerp(q2, smoothstep(.15, 2.3, t)); var at := eye0.lerp(hit, u); at.y = eye0.y - FAST * FAST / 9.8 * log(cosh(9.8 * t / FAST)) if t < sec else hit.y
		var by := smoothstep(.4, 3.2, t); sofa.global_basis = Basis(Vector3(.4, .3, .85).normalized(), .9 + t * 1.15); sofa.global_position = at + side * lerpf(9.0, 2.9, by) + g * (1.3 + .5 * sin(t * .8)) + Vector3(0, lerpf(5.0, -4.2, by) - 5.0 * smoothstep(sec * .62, sec, t), 0) - sofa.global_basis * middle
		p.global_basis = Basis(Vector3.UP, .75 * smoothstep(1.2, sec, t)) * Basis(q) * start.basis; p.global_position = at - p.global_basis * mine; if _loops.has("rush"): (_loops["rush"] as Snd.Voice).gain = lerpf(-22.0, 9.0, tanh(9.8 * t / FAST) * 1.12); (_loops["st_gale_loop"] as Snd.Voice).gain = lerpf(-30.0, 2.0, u)
		for h in p.hands: if randf() < .35: h.buzz(.15 + .85 * u, .03)
		_next -= get_process_delta_time(); if _next < 0.0: _next = randf_range(.35, .75); _bolt(randf_range(.9, 1.6))
		if not warned and sec - t < 1.1: warned = true; _bolt(1.9, twist.beast.x); Snd.play("gust2", null, 6.0, "World", 1.0, 1.4)
		if u >= 1.0: break
	sofa.queue_free(); p.dark(1.0); p.glare(0.0); p.pulse = 0.0; p.breathing = false; Snd.stop_all(); Snd.play("st_crack", null, 4.0); for h in p.hands: h.buzz(1.0, .35); h.hurt(false); h.raw = 0.0
	_loops.clear(); stage = "gone"; town.visible = false; await wait(2.8)
var _calm := false                       # for a moment it lets you hang there
var _beam := 0.0
var _next := .6                          # and in the middle of it, it hardly ever stops flashing

# ---------------------------------------------------------------- your hands
func _near(h: Hand) -> String:
	var g := h.grip(); var best := ""; var far := .13
	if stage == "den":
		var r: Node3D = house.parts.remote; var a := r.global_transform * Vector3(0, 0, -.08); if _remote_free and minf(g.distance_to(Geometry3D.get_closest_point_to_segment(g, a, r.global_transform * Vector3(0, 0, .08))), h.palm().distance_to(r.global_position)) < .19: best = "remote"
	elif stage == "cellar":
		if not pull.gone and pull.by == null and g.distance_to(pull.at) < far: best = "peg"; far = g.distance_to(pull.at)
		var k := _crank_knob(); if g.distance_to(k) < minf(far, .10): best = "crank"; far = g.distance_to(k)
		var d := Vector2(g.x - POST.x, g.z - POST.z).length(); if house.parts.post.visible and (d < .18 if best == "" else d < minf(far, .12)) and g.y > .1 and g.y < 1.95: best = "post"
	return best
func _crank_knob() -> Vector3: return (house.parts.crank as Node3D).global_transform * Vector3(0, .054, .028)
func _drop(h: Hand) -> void:
	var what: String = _has.get(h, ""); if what == "": return
	_has.erase(h); h.clasp = PackedVector3Array(); h.pinned = null
	if Snd.trace: print("DROP %s %.1f" % [what, _now])
	match what:
		"remote": _remote_free = true; _lies = false; _rv = _rv.limit_length(4.0)
		"peg": if pull.by == h and pull.let_go(): Snd.play("e_steel2", Pull.NAIL, -4.0, "World", .6); h.buzz(.4, .06)
		"post": _grip_post.erase(h)
func _take(h: Hand, what: String) -> void:
	if Snd.trace: print("TAKE %s %.1f" % [what, _now])
	_has[h] = what; h.buzz(.35, .04)
	match what:
		"remote": _remote_free = false; Grasp.taken(house.parts.remote, h, "remote"); _click_was = true; Snd.play("m_thud", h.palm(), -20.0, "World", .5, 2.0)
		"peg": h.clasp = Grasp.fingers("peg"); pull.take(h)
		"crank": h.clasp = Grasp.fingers("knob")
		"post":
			h.clasp = Grasp.fingers("post"); var g := h.grip(); var out := Vector3(h.palm().x - POST.x, 0, h.palm().z - POST.z); out = out.normalized() if out.length() > .02 else Vector3(0, 0, 1); var y := out; var x := Vector3(0, 1, 0) if h.left else Vector3(0, -1, 0); var b := Basis(x, y, x.cross(y)); if h.left: b = b * Basis.from_scale(Vector3(-1, 1, 1))
			_grip_post[h] = {"f": Transform3D(b, Vector3(POST.x, clampf(g.y, .2, 1.95), POST.z) - b * Grasp.middle(.046, .046)), "stay": false}; Snd.play("m_thud", g, -14.0, "World", .6, 1.3)

## Nothing you can put a hand on is made of air: the sofa and the two tables, and downstairs the bench, the stairs, the washers, the radio and the post.
var _den_things := Solid.new()
var _things := Solid.new()
func _furniture() -> void:
	var air := AABB(Vector3(-6, -.5, -7), Vector3(12, 9, 12)); _den_things.rooms = [air]; _things.rooms = [air]
	for q in [[-1.355, 0, -.375, -1.15, .645, .46], [.46, 0, -.375, .655, .645, .46], [-1.33, 0, -.35, .63, .450, .30], [-1.15, .40, .28, .45, .90, .50], [-.63, .24, -1.23, .39, .4215, -.73], [.75, .39, -.25, 1.21, .570, .21], [1.01, .57, 0, 1.07, .84, .06], [.87, .84, -.14, 1.21, 1.05, .20], [-5, -.5, -4, 3, 0, 2]]: _den_things.block(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]))
	for q in [[.53, 0, -.66, 1.02, .92, .16], [.57, .92, .01, .70, 1.07, .13], [1.19, 0, -2.43, 1.88, .91, -1.01], [-4, -.5, -4, 3, 0, 2]]: _things.block(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]))
func _solid(q: Vector3, near: float, h: Hand) -> Vector3:
	if stage == "den": var d := StormHouse.DEN; return d.basis * _den_things.out(d.affine_inverse() * q, near)
	if stage != "cellar" or doom > 0.0 or h.pinned != null or _pinned_by == h: return Vector3.ZERO
	var push := _things.out(q, near); q += push
	if q.x > -.62 - near and q.x < .30 + near and q.z < -.70:          # the stairs, as a slope
		var n := Vector3(0, .726, .688); var deep := (q - Vector3(0, 0, -.76)).dot(n) - near; if deep < 0.0 and deep > -.25: push -= n * deep; q -= n * deep
	var what: String = _has.get(h, "")
	if what == "": var o: Transform3D = (house.parts.radio as Node3D).global_transform; var a := _radio_box.grow(near); var l := o.affine_inverse() * q; if a.has_point(l): var c := l - a.get_center(); var e := a.size * .5 - c.abs(); var k := e.min_axis_index(); var w := Vector3.ZERO; w[k] = e[k] * (1.0 if c[k] >= 0.0 else -1.0); push += o.basis * w; q += o.basis * w
	if what != "post" and house.parts.post.visible and q.y < 2.08: var o := Vector3(q.x - POST.x, 0, q.z - POST.z); var r := o.length(); if r < .046 + near: push += (o / r if r > .002 else Vector3(0, 0, 1)) * (.046 + near - r)
	return push
var _radio_box := AABB()

func _click() -> void:
	Snd.play("st_remote", house.parts.remote, 0.0, "World", .6); if power < .5 or show == 0 or show > 3: return
	show = show % 3 + 1; torn = 1.0; tween(.25, func(u: float): torn = 1.0 - u); var tv := house.DEN * StormHouse.SCREEN; Snd.play("tube_tick", tv, -5.0)
	var on: String = ["", "st_cartoon_loop", "st_forecast_loop", "st_static_loop"][show]                    # every channel has its own sound
	for k in ["st_cartoon_loop", "st_forecast_loop", "st_static_loop"]: if k != on: _to(k, -60.0, .04)
	_loop(on, tv, {"st_cartoon_loop": -7.0, "st_forecast_loop": -4.0, "st_static_loop": -10.0}[on], .05)

var _rv := Vector3.ZERO                  # how fast the remote goes, in the living room's own directions
var _r_at := Vector3.ZERO
var _lies := true
var _open_for := 0.0
var _by_trigger := false
## You let go of it: it drops onto whatever is under it, and stays there.
func _falls(dt: float) -> void:
	var r: Node3D = house.parts.remote; var t := house.DEN.affine_inverse() * r.global_transform; dt = minf(dt, .03); _rv.y -= 9.8 * dt; var o := t.origin + _rv * dt; var top := -.002
	for b: Array in _den_things.blocks: var a: AABB = b[0]; if o.x > a.position.x and o.x < a.end.x and o.z > a.position.z and o.z < a.end.z and a.end.y < t.origin.y + .03: top = maxf(top, a.end.y)
	var b := t.basis.orthonormalized(); var fwd := b.z; fwd.y = 0.0; fwd = fwd.normalized() if fwd.length() > .05 else Vector3(0, 0, 1); var flat := Basis(Vector3.UP.cross(fwd), Vector3.UP, fwd)
	if o.y < top + .015:
		o.y = top + .015; var hard := -_rv.y; if hard > .5: Snd.play("m_thud", house.DEN * o, -24.0 + minf(hard, 3.0) * 4.0, "World", .6, 1.9 if top < .3 else 1.5)
		_rv = Vector3(_rv.x * .5, hard * .22 if hard > .9 else 0.0, _rv.z * .5) * (1.0 if hard > .2 else 0.0); b = b.slerp(flat, .6); if _rv.length() < .03 and b.y.y > .999: _lies = true
	else: b = b.slerp(flat, 1.0 - exp(-dt * 5.0))
	r.global_transform = house.DEN * Transform3D(b, o)

func _hold(dt: float) -> void:
	for h in p.hands:
		var shut := h.seen and h.holding(); var what: String = _has.get(h, "")
		if shut and not _was.get(h, false): _shut_at[h] = _now
		if shut and what == "" and _now - _shut_at.get(h, -9.0) < .45: what = _near(h); if what != "": _take(h, what)          # a hand that closed a little too early still gets it
		if h.holding(): _open_for = 0.0; _by_trigger = h.controller != null and h.controller.get_float("grip") < .4
		elif what == "remote" and _by_trigger and _open_for < .22: _open_for += dt; continue          # held with the trigger alone: a quick let go and squeeze is a press of the button
		if what != "" and not h.holding() and not (_grip_post.has(h) and _grip_post[h].stay): _drop(h); what = ""
		_was[h] = shut
		if _pinned_by == h and not (_grip_post.has(h) and h.holding()): h.clasp = Hand.closed(.42, .55, .35, [Vector3(-.024, -.014, -.028), Vector3(-.044, -.022, -.050), Vector3(-.060, -.036, -.066), Vector3(-.066, -.050, -.084)])
	if not _remote_free:
		for h in p.hands: if _has.get(h, "") == "remote":
			Grasp.settle(house.parts.remote, h.carry() * Grasp.hold("remote", h.left), dt); var on := h.squeezing() or h.pinching(); h.clasp = Grasp.fingers("remote_down" if on else "remote"); if on and not _click_was: _click(); h.buzz(.35, .03)
			_click_was = on; var at := house.DEN.affine_inverse() * (house.parts.remote as Node3D).global_position; _rv = _rv.lerp((at - _r_at) / maxf(dt, .001), 1.0 - exp(-dt * 18.0)); _r_at = at
	elif stage == "den" and not _lies: _falls(dt)
	var held := Vector3.ZERO
	for h in p.hands:
		match _has.get(h, ""):
			"peg":
				var f := h.frame(h.real); held = f * Grasp.middle(.0142, .0142); var at := pull._within(held); var b := f.basis; h.pinned = Transform3D(b, at - b * Grasp.middle(.0142, .0142)); var c := h.carry().basis.orthonormalized(); house.parts.peg.global_transform = Transform3D(Basis(c.x, c.y, c.z), at)
			"post" when _grip_post[h].stay: _strain(h, dt)
			"post": h.pinned = _on_post() * (_grip_post[h].f as Transform3D); if h.seen and h.real[0].distance_to(h.pinned.origin) > .42 and not _grip_post[h].stay and not _storm_grip: _drop(h)
	for h: Hand in _grip_post: if h.seen and h.pinned != null and _rise != Vector3.ZERO: h._stay_put(); h._pose()          # the post goes up fast: the hand goes with it now, not a picture later
	if stage != "den": pull.update(dt, held)
	_turn_crank(dt); _splinter()

## Nailed to the post, and still your hand: it gives a little where you pull, it turns on the nail, and the fingers are yours. Whoever means it gets it off.
var _tug := 0.0
var _wet := 0.0
func _strain(h: Hand, dt: float) -> void:
	var at := _on_post() * (_grip_post[h].f as Transform3D); var mirror := Basis.from_scale(Vector3(-1, 1, 1)) if h.left else Basis.IDENTITY; _nail_in = Transform3D(at.basis * mirror, at.origin)
	if not h.seen: h.pinned = at; return
	# What counts is what your own hand has done since it happened, not what the post and the storm do with the two of you.
	var rig := p.global_transform.orthonormalized(); var own := rig.affine_inverse() * h.frame(h.real); var q: Dictionary = _grip_post[h]; if not q.has("from"): q.from = own
	var was := q.from as Transform3D; var d := rig.basis * (own.origin - was.origin); var far := d.length(); var give := .032 * (1.0 - exp(-far / .10)); var nail := _nail_in * Vector3(0, .002, -.052)
	var turn := rig.basis * Basis(Quaternion.IDENTITY.slerp((own.basis * was.basis.inverse()).orthonormalized().get_rotation_quaternion(), .16)) * rig.basis.inverse()
	h.pinned = Transform3D(turn * at.basis, nail + turn * (at.origin - nail) + (d / far * give if far > .001 else Vector3.ZERO))
	if h.holding(): h.clasp = Grasp.fingers("post")
	if far > .05: h.buzz(clampf(far * 2.4, .1, .9), .03)
	_wet -= dt; if far > .10 and _wet < 0.0: _wet = randf_range(.5, .8); Snd.play("st_stab", nail, -15.0 + 30.0 * minf(far, .3), "World", .5, randf_range(.62, .74))
	_tug = _tug + dt * (1.6 if far > .30 else 1.0) if far > .17 else maxf(_tug - dt * 2.0, 0.0)
	if _tug > .85 and _stuck >= 1.0: _off_the_nail(h)
var _nail_in := Transform3D.IDENTITY
func _off_the_nail(h: Hand) -> void:
	if Snd.trace: print("OFF THE NAIL %.1f" % _now)
	_holed = h; _pinned_by = null; stake.reparent(house.parts.post); _grip_post.erase(h); _has.erase(h); h.pinned = null; h.clasp = PackedVector3Array(); _shut_at[h] = -9.0
	Snd.play("st_stab", h.palm(), 5.0, "World", .5, .80); h.buzz(1.0, .5); h.raw = 1.0; p.pulse = 178.0

func _post_at() -> Vector3: return _on_post() * Vector3(POST.x, 1.48, POST.z)
func _on_post() -> Transform3D: var c := Vector3(POST.x, 0, POST.z); return Transform3D(_lean, c + _rise - _lean * c)

func _turn_crank(dt: float) -> void:
	var crank: Node3D = house.parts.crank; var radio: Node3D = house.parts.radio; var by: Hand = null; for h in p.hands: if _has.get(h, "") == "crank": by = h
	var base := radio.global_transform * Transform3D(Basis.IDENTITY, AXLE); var turned := 0.0
	if by:
		var q := base.affine_inverse() * (by.frame(by.real) * Grasp.middle(.0092, .0092)); if by.real[0].distance_to(by.shown[0]) > .30: _drop(by)
		elif Vector2(q.x, q.y).length() > .010: var to := atan2(-q.x, q.y); turned = angle_difference(_crank, to); turned = clampf(turned, -dt * 16.0, dt * 16.0); _crank += turned
	crank.global_transform = base * Transform3D(Basis(Vector3(0, 0, 1), _crank), Vector3.ZERO)
	if by and _has.has(by): var f := by.frame(by.real); by.pinned = Transform3D(f.basis, _crank_knob() - f.basis * Grasp.middle(.0092, .0092))
	juice = clampf(juice + absf(turned) * .013 - dt * .0065, .10, 1.0); var fast := absf(turned) / maxf(dt, .001)
	if stage == "cellar" and _loops.has("crank"): _loops.crank.gain = lerpf(_loops.crank.gain, -4.0 if fast > 1.0 else -60.0, 1.0 - exp(-dt * 14.0))
	elif stage == "cellar": _loops.crank = Snd.play("st_crank_loop", radio, 0.0, "World", .7); _loops.crank.gain = -60.0
	if fast > 1.0 and by: by.buzz(.18, .02)

var _holed: Hand
func _splinter() -> void:
	for h in p.hands:
		var big := _blood if h == _pinned_by or h == _holed else 0.0; var f := h.frame()
		if big > 0.0 or shards.cuts.has(h): h.wound(f, {"bled": Vector3.ONE * big * .11, "holes": Vector4.ZERO, "splash": big * .9, "blue": 0.0, "swell": 0.0, "full": 0.0, "cuts": shards.bleeding(h), "fall": (f.basis.inverse() * Vector3.DOWN).normalized()})
	if _pinned_by == null: return
	var c := _nail_in if _grip_post.has(_pinned_by) else _pinned_by.carry(); var b := Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)); var at := Transform3D(b, Vector3(0, .002, -.052)); at.origin += Vector3(0, .9 * (1.0 - _stuck), 0); at.basis = at.basis * Basis(Vector3(1, 0, 0), .10 + .015 * sin(_now * 31.0)) * Basis(Vector3(0, 0, 1), .35); stake.global_transform = Transform3D(c.basis.orthonormalized(), c.origin) * at

# ---------------------------------------------------------------- every frame
func _process(dt: float) -> void:
	if house.parts.loft.visible: house.parts.loft_blades.rotation.y = _now * 2.4; house.parts.loft_fan.rotation = Vector3(.16 * sin(_now * 3.1), 0, .20 * sin(_now * 2.3 + 1.0))
	if house.tube == null: return
	dt = minf(dt, .1); _now += dt; _bolt_t += dt; if _storm and not _calm and _bolt_t > _next: _next = randf_range(.45, 1.5) * (1.0 - .55 * doom); _bolt(randf_range(.25, .8) + .5 * doom * randf())
	var t := _bolt_t; _flash = _bolt_p * maxf(exp(-t * 16.0), maxf(.85 * exp(-(t - .14) * 11.0) * float(t > .14), .45 * exp(-(t - .36) * 6.0) * float(t > .36))); if _flash < .004: _flash = 0.0
	if stage == "den": rattle.update(dt); house.open(maxf(_ajar + (.045 * rattle.wind * sin(_now * 5.3) * sin(_now * 1.7) if _ajar > .0 else .004 * rattle.quake * absf(sin(_now * 61.0))), 0.0))
	_hold(dt); shards.update(dt); _light(dt); _tube(dt); _ears(dt); _weight(dt)
	if stage == "cellar": _room(); pull.water = flood.level if flood.puddle > 5.0 else -1.0; flood.update(dt, p.hands, [], p.eye()); hail.update(dt, p.eye(), p.hands); flood.through(hail.holes, 1.60 + .42 * _behind if slit_pane.visible and _behind < 1.0 else 0.0); sparks.set_shader_parameter("low_", maxf(flood.level, 0.0) + .02)
	twist.update(dt); breaks.update(dt); dust.set_shader_parameter("now", _now); sparks.set_shader_parameter("now", _now); for m in _puffs: m.set_shader_parameter("now", _now)
	if _dip > 0.0: _dip = maxf(_dip - dt * 4.0, 0.0); for k in ["st_train_loop", "st_scream_loop", "st_howl_loop", "st_gale_loop"]: if _loops.has(k): (_loops[k] as Snd.Voice).vol = Snd.trim - _dip
	var secs: Node3D = house.parts.second; if power > .5: secs.rotation.z -= dt * TAU / 60.0
	_fan = lerpf(_fan, 9.0 * power, 1.0 - exp(-dt * (.55 if power < .5 else 3.0))); house.parts.fan.rotation.y += _fan * dt; house.parts.needle.rotation.z = lerpf(house.parts.needle.rotation.z, 1.25 * minf(gloom, 1.6), 1.0 - exp(-dt * .5))
	var n: Node3D = house.parts.nail; if _nail_v != Vector3.ZERO and n.visible: _nail_v.y -= 9.8 * dt; n.position += _nail_v * dt; n.rotation += Vector3(9, 5, 3) * dt; if n.position.y < 0.0: n.visible = false; Snd.play("st_stone0", n.position, -12.0, "World", 1.0, 2.0)
	if _rise != Vector3.ZERO or _lean != Basis.IDENTITY: house.parts.post.global_transform = _on_post(); house.parts.note.visible = false; house.parts.nail.visible = false

## The sheet on the post: it hangs from its nail and has curled a little, the way paper does down here.
func _write(note: MeshInstance3D) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 12; var at := func(i: int, j: int) -> Vector3: var x := i / float(n) - .5; var t := j / float(n); return Vector3(x * .100, -.1348 * t + .006, .003 + .016 * t * t + .016 * x * x * (.3 + t) + .003 * sin(x * 9.0 + t * 5.0) * t)
	for face in 2:
		for j in n + 1: for i in n + 1: st.set_smooth_group(face); st.set_uv(Vector2(i / float(n), j / float(n)) if face == 0 else Vector2(.80, .045)); st.add_vertex(at.call(i, j))
		for j in n: for i in n: var q := face * (n + 1) * (n + 1) + j * (n + 1) + i; for k in ([q, q + 1, q + n + 2, q, q + n + 2, q + n + 1] if face == 0 else [q, q + n + 2, q + 1, q, q + n + 1, q + n + 2]): st.add_index(k)
	st.generate_normals(); st.generate_tangents(); note.mesh = st.commit(); var m := house._shader("storm"); m.set_shader_parameter("tex_a", load("res://art/storm_note_a.png")); m.set_shader_parameter("tex_n", load("res://art/storm_note_n.png")); var dull := Image.create(1, 1, false, Image.FORMAT_RGB8); dull.set_pixel(0, 0, Color(1, .88, 0)); m.set_shader_parameter("tex_r", ImageTexture.create_from_image(dull)); note.material_override = m; note.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; house.mats.append(m)      # two sides of a sheet with nothing in between would only throw shadows on each other

func _light(dt: float) -> void:
	house.weather("gloom", clampf(gloom, 0.0, 2.0)); house.weather("flash", _flash); house.weather("blow", _now * (.008 + .02 * gloom)); slit.set_shader_parameter("rain", rain); panes.set_shader_parameter("rain", rain); house.weather("bolt", Vector3(_bolt_a, _flash, _bolt_n)); house.weather("spin", _now); house.weather("pack", doom); house.weather("beast", _in_window if stage == "den" else twist.beast); twist.over.set_shader_parameter("open", twist.beast.w); twist.over.set_shader_parameter("eye", fair); twist.over.set_shader_parameter("pale", pale)
	var g := minf(gloom, 1.0); var k := maxf(gloom - 1.0, 0.0); var day := Color(.80, .88, .98).lerp(Color(.62, .78, .40), g).lerp(Color(.22, .28, .27), k); var film: Color = _colours[int(_film) % 192] if _colours.size() > 191 and show == 1 else [Color.BLACK, Color(.5, .5, .5), Color(.35, .50, .58), Color(.40, .42, .44), Color(.50, .16, .10), Color(.50, .16, .10), Color(.50, .16, .10), Color(.40, .38, .40), Color(.50, .16, .10)][clampi(show, 0, 8)]
	if stage == "den":
		if house.has_meta("up"): house.remove_meta("up"); house.lift(Color.BLACK)
		sun.look_at_from_position(house.DEN * Vector3(4.2, 4.6, -7.4), house.DEN * Vector3(.35, .3, -.9)); sun.spot_angle = 24.0; sun.light_color = Color(1, .90, .74); sun.light_energy = 5.5 * pow(1.0 - g, 2.6) + 9.0 * _flash * k; if _flash > 0.0 and k > 0.0: sun.light_color = Color(.75, .85, 1)
		fill.position = house.DEN * Vector3(1.5, 1.45, -2.45); fill.omni_range = 6.5; fill.light_color = day.lerp(Color(.75, .85, 1), minf(_flash, 1.0)); fill.light_energy = (lerpf(1.15, .75, g) - .35 * k) * (1.0 - .72 * _dusk) + 2.4 * _flash
		lamp.position = house.DEN * (StormHouse.LAMP + rattle.sway()); lamp.omni_range = 3.6; lamp.light_color = Color(1, .72, .42); lamp.light_energy = .75 * power; house.shade.set_shader_parameter("through", .9 * power)
		dial.position = house.DEN * (StormHouse.SCREEN + Vector3(0, .02, .35)); dial.omni_range = 4.2; dial.light_color = film * 1.4; dial.light_energy = (1.0 if show > 0 else 0.0) * picture * (1.0 - shrink) * lerpf(.55, 1.1, g) * randf_range(.94, 1.06)
		rattle.mess.shine(day * (1.1 - .75 * _dusk) * lerpf(1.0, .45, k) + Color(1.2, 1.4, 1.7) * _flash, film * 1.6 * (1.0 if show > 0 else 0.0) * picture * (1.0 - shrink))
		env.ambient_light_color = Color(.30, .31, .32).lerp(Color(.16, .20, .11), g).lerp(Color(.045, .055, .055), k) + Color(.10, .12, .15) * _flash
	elif stage != "gone":
		var over := sky_light; var bright := fair; house.set_meta("up", true); house.lift((day * 1.1 + Color(.55, .40, .22) * power + Color(1.2, 1.4, 1.7) * _flash) * smoothstep(.0, .25, pull.a))
		if over < .5: sun.look_at_from_position(Vector3(-.15, 4.45, -5.6), Vector3(-.10, .2, -.9)); sun.spot_angle = 27.0; sun.light_color = Color(.70, .80, .80).lerp(Color(1, .82, .60), power * .7).lerp(Color(.78, .87, 1), minf(_flash, 1.0)); sun.light_energy = (lerpf(4.2, 2.6, k) + 1.6 * power) * (1.0 - .45 * near) + 11.0 * _flash; sun.light_energy *= smoothstep(.02, .22, pull.a)
		else: sun.look_at_from_position(Vector3(-3.6, 8.2, 3.2), Vector3(-.2, .8, -1.0)); sun.spot_angle = 26.0; sun.light_color = Color(.62, .68, .64).lerp(Color(1, .93, .78), bright).lerp(Color(.80, .88, 1), minf(_flash, 1.0) * (1.0 - bright)); sun.light_energy = lerpf(1.5 + 2.6 * pale, 7.5, bright) + 10.0 * _flash * (1.0 - bright)
		fill.position = Vector3(1.66, 1.78, -1.90) if over < .5 else Vector3(-.2, 3.6, -1.0); fill.omni_range = 4.6 + 3.4 * minf(_flash, 1.0) if over < .5 else 7.0; fill.light_color = day.lerp(Color(.75, .85, 1), minf(_flash, 1.0)).lerp(Color(.60, .76, 1), bright); var shut: float = slit.get_shader_parameter("full") if slit.get_shader_parameter("full") != null else 0.0; fill.light_energy = (.85 * (1.0 - .75 * shut) * (1.0 - .5 * near) + 3.0 * _flash) if over < .5 else lerpf(.7 + 1.0 * pale, 1.6, bright) + 2.2 * _flash
		lamp.position = Vector3(.62, 1.86, -1.10); lamp.omni_range = 5.0; lamp.light_color = Color(1, .74, .46); lamp.light_energy = 1.25 * bulb; house.bulb.set_shader_parameter("through", 5.0 * bulb)
		var talk := 1.0 if _said <= 0.0 else .85 + .25 * sin(_now * 23.0); dial.position = house.parts.radio.global_transform * Vector3(.02, .20, .10); dial.omni_range = 3.4 + .9 * near; dial.light_color = Color(1, .82, .58); dial.light_energy = (.15 + 1.25 * juice + 1.6 * near) * talk; house.parts.dome_mat.set_shader_parameter("through", 1.2 + 4.0 * juice)
		if show > 0 and over > .5: lamp.position = house.parts.tv.global_transform * Vector3(-.05, .3, .5); lamp.light_color = film * 1.5; lamp.light_energy = 1.0 * picture; lamp.omni_range = 3.0
		env.ambient_light_color = (Color(.086, .096, .092) * (1.0 + 1.9 * near)).lerp(Color(.10, .11, .10), over * (1.0 - bright)).lerp(Color(.34, .42, .52), bright) + Color(.13, .15, .11) * pale + Color(.07, .08, .10) * _flash + Color(.03, .02, .01) * (bulb + power * .5)
		hail.shine(clampf(.12 + .9 * bulb + .25 * juice + 2.5 * _flash + .5 * over, 0.0, 2.0)); flood.bright = .02 + .035 * near + .25 * _flash + .25 * over; var dl := sun.light_color * sun.light_energy * .30; flood.door = Vector3(dl.r, dl.g, dl.b); flood.top.set_shader_parameter("lamp", 1.0 - .20 * near + 2.0 * _flash + 1.5 * over); flood.top.set_shader_parameter("door", sun.light_color * (1.1 * smoothstep(0.0, .5, pull.a) + 6.0 * _flash) if over < .3 else Color.BLACK); flood.top.set_shader_parameter("open", over + bright); flood.top.set_shader_parameter("above", Vector3(.16, .34, .70))
		var spill := float(pull.a > .02 or over > .3); house.den.visible = spill > .5 and not twist.visible
	var e := p.eye(); _flown = Vector3(0, maxf(e.y - 5.2, 0.0), 0); twist.dome.position = _flown if _flown.y > 0.0 else Vector3.ZERO; house.weather("alt", (e.y / SKY) if stage == "thrown" else 0.0)
	if _flown.y > 0.0: for l: Light3D in [sun, fill]: l.global_position += Vector3(e.x, _flown.y + 3.2, e.z)
	if _flown.y > 0.0 and show > 0: lamp.omni_range = 4.0; lamp.light_energy = 2.0 * picture
	if _beam > 0.0: var c: Vector3 = twist.car.global_position; sun.look_at_from_position(c, p.eye()); sun.spot_angle = 40.0; sun.light_color = Color(1, .95, .85); sun.light_energy = 3.0 + 7.0 * _beam; p.beam(c, .35 * _beam)

func _tube(dt: float) -> void:
	_film = fmod(_film + dt * 8.0, 192.0); var m := house.tube; m.set_shader_parameter("show", 1 if show == 7 else show); m.set_shader_parameter("at", 192.0 + fmod(_now * 8.0, 12.0) if show == 7 else _film); m.set_shader_parameter("shrink", shrink); m.set_shader_parameter("torn", torn); m.set_shader_parameter("bright", picture * (1.0 if stage == "den" else 1.5))

## Cover your ears and it really is quieter. The machine's voice comes through a little better than the rest.
func _ears(dt: float) -> void:
	_said -= dt; var c := p.cam.global_transform.orthonormalized().affine_inverse(); var on := true
	for i in 2: var q: Vector3 = c * p.hands[i].palm(); on = on and absf(q.x) > .05 and absf(q.x) < .20 and absf(q.y + .01) < .13 and q.z > -.09 and q.z < .14 and _has.get(p.hands[i], "") == ""
	_deaf = move_toward(_deaf, 1.0 if on else 0.0, dt * 4.0); _duck = move_toward(_duck, 1.0 if _said > 0.0 else 0.0, dt * 5.0); Snd.muffle(20000.0 * pow(.022, _deaf) * pow(.05, _press)); Snd.duck(-16.0 * _deaf - 7.0 * _press - (17.0 if show == 20 else (9.0 if stage == "den" else 8.0)) * _duck); Snd.duck_body(-10.0 * _duck)

## It pulls at you too. Hold on to the post and it does not get you off the floor.
func _weight(dt: float) -> void:
	if stage == "thrown" or stage == "gone": return
	var held := 0; for h in p.hands: if _has.get(h, "") == "post": held += 1
	var want := (.34 if held == 0 else .10 if held == 1 else .03) * (1.0 + .3 * sin(_now * 5.1)) if _storm else 0.0; var was := _lift; _lift = lerpf(_lift, want, 1.0 - exp(-dt * (1.0 if want > _lift else 2.5))); var d := Vector3(0, _lift - was, 0)
	if _rise != Vector3.ZERO: d += _rise - _risen; _risen = _rise
	if d != Vector3.ZERO: p.slide_by(d)
	if _storm: for h in p.hands: if randf() < dt * 20.0: h.buzz(.25 + .25 * float(_has.get(h, "") == "post"), .03)
var _risen := Vector3.ZERO
