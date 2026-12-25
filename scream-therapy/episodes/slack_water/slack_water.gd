extends Episode
## SLACK WATER. Thalassophobia, about six minutes, sitting down.
##
## A rowing boat on a flat blue sea, and a friend on the radio who can see further than you can.
## World frame: the surface is y = 0, the bow points at -z, +x is your right. The boat stays near the origin and the sea bed slides under it.

const EYE := Vector3(0, 1.10, .55)
const START := 38.0                      # how far back over the shelf you begin
const REEL := Vector3(.60, .50, -.16)
const REST := Vector3(.655, .462, .14)   # the lead, lying on the gunwale
const EDGE := Vector3(.80, .43, -.10)    # where the line goes over
const HANG := -231.0                     # where the rope stops
const SCREW := -118.8                    # where it stops the first time

var top: Node3D                          # everything above the surface
var low: Node3D                          # everything below it
var boat: Node3D
var body: SeaBody
var env: Environment
var sun: DirectionalLight3D
var ocean: ShaderMaterial
var wave: ShaderMaterial
var wave_mesh: MeshInstance3D
var sky: ShaderMaterial
var birds: Array[MeshInstance3D] = []
var buoys: Array[Node3D] = []
var reel: Node3D
var lead: Node3D
var radio: Node3D
var line: ShaderMaterial
var line_mesh: MeshInstance3D
var anchor: Node3D
var rope: ShaderMaterial
var rope_mesh: MeshInstance3D
var loops: Node3D
var under: ShaderMaterial
var snow: ShaderMaterial
var fizz: ShaderMaterial
var capsized: Node3D
var wreck: Node3D
var screw: Node3D
var whales: Array[Node3D] = []
var whale_mats: Array[ShaderMaterial] = []
var whale_eye: ShaderMaterial
var squid: Node3D
var squid_eye: ShaderMaterial
var arms: Array[ShaderMaterial] = []
var torch: Node3D
var spot: SpotLight3D
var spill: OmniLight3D
var beam: ShaderMaterial
var lens: StandardMaterial3D

var _now := 0.0
var _drift := START
var _timed: Array[ShaderMaterial] = []
var _lit: Array[ShaderMaterial] = []
var _tilt := Vector2.ZERO                # x: bow up, y: right side down
var _tilt_v := Vector2.ZERO
var _seat := Transform3D.IDENTITY
var _gloom := 0.0
var _out := 0.0                          # line paid out
var _mode := 0                           # line: 0 resting, 1 in your hand, 2 over the side, 3 slack
var _taut := 0.0
var _hold: Hand
var _wz := -5000.0
var _wave_on := false
var _climb := 0.0
var _fall := 0.0                         # how fast you are going down
var _depths := 0.0
var _anchor_y := 0.0
var _roped := 0                          # 0 none, 1 falling past, 2 round your ankle
var _power := 0.0
var _held := 0                           # torch: 0 nowhere, 1 sinking towards you, 2 in your hand, 3 on its cord
var _torch_at := Vector3.ZERO
var _torch_dir := Vector3.FORWARD
var _wander := Vector3.ZERO
var _flee := 0.0
var _radio_v := 0.0
var _radio_glow: MeshInstance3D

func run() -> void:
	p.cam.far = 1600.0; p.cam.near = .03
	_common(); _above(); _below(); low.visible = false
	p.wants_out.connect(func(): set_process(false))
	p.place(EYE, Vector3.FORWARD, Vector3.UP)
	p.dark(1.0); p.lids(1.0); p.pulse = 0.0; p.breathing = false; Snd.muffle(20000.0)
	await _warm(); await prepare()
	if from in ["", "line"]: await _calm()
	if from in ["", "line", "deep"]: await _deep()
	if from in ["", "line", "deep", "wave"]: await _swamped()
	if from in ["", "line", "deep", "wave", "under"]: await _under()
	if from in ["", "line", "deep", "wave", "under", "drag"]: await _dragged()
	await _dark()
	await _after()
	finished.emit()

func _exit_tree() -> void: p.cam.far = 60.0; p.cam.near = .02

## Draws everything once behind closed eyes, so nothing stutters the first time you see it.
func _warm() -> void:
	set_process(false); p.dark(1.0); low.visible = true; wave_mesh.visible = true; wave.set_shader_parameter("wz", -150.0)
	var later: Array = [torch, squid, anchor, rope_mesh, loops]; later.append_array(whales); var was := low.position; low.position = Vector3(0, -HANG, -3)
	for n: Node3D in later: n.visible = true
	for w in whales: w.global_transform = Transform3D((w.get_meta("home") as Transform3D).basis, Vector3(0, 0, -14))
	torch.position = Vector3(0, HANG + 1, 2); squid.position = Vector3(0, HANG + 1, -1); anchor.position = Vector3(.5, HANG + 1, 1); wreck.position.y = HANG
	for _i in 4: await get_tree().process_frame
	for n: Node3D in later: n.visible = false
	low.position = was; low.visible = false; wave_mesh.visible = false; wreck.position = _wreck_at; set_process(true)

# ================================================================ the script

func _calm() -> void:
	var s := Snd.play("sea_loop", null, -4.0); s.gain = -30.0; Snd.fade(s, 0.0, 4.0); _loops["sea"] = s
	await wait(.6)
	p.tween_dark(1.0, 0.0, 3.5)
	_gulls()
	if from == "line": _drift = 27.0
	else:
		await wait(5.5)
		await say("w1")
		var saw := await _until(_waving, 7.0)
		await wait(.7)
		await say("w2" if saw else "w2b")
		await wait(1.5)
	tween((_drift - .0) * 2.45, func(v): _drift = v, _drift, 0.0, Tween.TRANS_LINEAR)
	if from != "line":
		await say("w3")
		await _until(_peering, 7.0)
		await wait(1.6)
		await say("w4")
		await wait(3.0)
	await say("w5")
	await _until(func(): return _mode == 2, 13.0)
	if _mode != 2: _drop()                              # it was close to the edge anyway
	await wait(4.5)
	await say("w6")
	await wait(2.0)

func _deep() -> void:
	if from == "deep": p.dark(0.0); _drift = 14.0; tween(30.0, func(v): _drift = v, 14.0, 0.0, Tween.TRANS_LINEAR); var s := Snd.play("sea_loop", null, -4.0); _loops["sea"] = s; _gulls(); _drop(); _out = 60.0
	while _drift > 15.5: await wait(.1)
	await say("w7")
	await wait(3.2)
	await say("w8")
	await wait(1.6)
	await say("w9")
	await wait(2.0)
	# The reel runs out.
	_paying = false; Snd.stop(_loops.get("line")); Snd.play("line_end", reel, 4.0); _shove(Vector2(-.02, .22)); _taut = 1.0
	await wait(5.0)
	_tug(0, .10); await wait(2.6)
	_tug(1, .14); await wait(.55); _tug(0, .10)
	await wait(3.4)
	_tug(1, .75); Snd.play("boat_creak2", boat, 5.0); p.pulse = 72.0
	await wait(1.1)
	_mode = 3; _taut = 0.0; Snd.play("boat_creak0", boat, 0.0)                  # let go, or cut
	await wait(3.0)
	Snd.fade(_loops["sea"], -9.0, 5.0)
	tween(4.0, func(v): _shape_on = v, 0.0, 1.0)
	tween(17.0, func(v): _shape_at = v, 0.0, 1.0, Tween.TRANS_LINEAR)
	await wait(8.6)
	_shove(Vector2(.05, -.05)); Snd.play("boat_creak1", boat, 2.0); Snd.play("groan2", Vector3(0, -9, 0), 6.0, "World", 5.0, .8)
	await wait(8.0)
	_shape_on = 0.0

func _swamped() -> void:
	if from == "wave": p.dark(0.0); _drift = 0.0; _mode = 3; _out = 400.0; var s := Snd.play("sea_loop", null, -4.0); _loops["sea"] = s; _gulls()
	_wz = -640.0; _wave_on = true; wave_mesh.visible = true
	var far := Snd.play("wave_far_loop", null, -2.0); far.gain = -40.0; Snd.fade(far, -14.0, 14.0)
	_scatter = 1.0; Snd.play("gull2", birds[0], 9.0, "World", 5.0); Snd.play("gull1", birds[2], 8.0, "World", 5.0)
	await wait(2.6)
	await say("w10")
	Snd.fade(_loops["sea"], -30.0, 6.0)
	while _wz < -330.0: await wait(.05)
	p.pulse = 84.0
	await say("w11")
	while _wz < -185.0: await wait(.05)
	await say("w12")
	Snd.fade(far, -4.0, 5.0)
	var near := Snd.play("wave_near_loop", null, 0.0); near.gain = -40.0; Snd.fade(near, -10.0, 5.0)
	tween(4.0, func(v): _gloom = v)
	say("w13")
	p.pulse = 112.0
	while _wz < -62.0: await wait(.03)
	Snd.fade(near, 3.0, 2.6); Snd.fade(far, 4.0, 2.0); Snd.play("boat_creak2", boat, 4.0)
	while _wz < -7.0: await wait(.015)
	Snd.play("wave_crash", null, 2.0, "Body"); Snd.fade(near, -50.0, .8, true); Snd.fade(far, -50.0, 1.5, true); Snd.fade(_loops["sea"], -60.0, .4, true)
	for h in p.hands: h.buzz(1.0, .5)
	tween(.16, func(v): p.glare(v, Color(.70, .86, .88)), 0.0, 1.0, Tween.TRANS_LINEAR)
	await wait(.30)

func _under() -> void:
	_go_under()
	if from == "under": p.dark(0.0)
	tween(1.6, func(v): p.glare(v, Color(.30, .55, .60)), 1.0, 0.0)
	Snd.play("bubbles0", null, 2.0, "Body")
	tween(6.5, func(v): fizz.set_shader_parameter("amount", v), 1.0, .05)
	tween(9.0, func(v): under.set_shader_parameter("churn", v), 1.0, .25)
	_wander = Vector3(.5, -.42, -.3); p.pulse = 104.0
	await wait(2.2)
	tween(4.0, func(v): _wander = v, _wander, Vector3(0, -.05, 0))
	await wait(3.0)
	Snd.play("bubbles1", null, -7.0, "Body")
	await wait(1.4)
	# His voice comes down past you.
	radio.visible = true; radio.global_position = p.eye() + Vector3(.30, 1.15, -.62); _radio_v = .34
	var v := Snd.play("w14", radio, 6.0, "World", .8)
	await wait(3.8)
	tween(6.0, func(k): _radio_v = k, .34, 1.9)
	await wait(5.2)
	Snd.fade(v, -26.0, 3.0)
	await wait(1.6)
	# And then the anchor.
	_roped = 1; anchor.visible = true; rope_mesh.visible = true; _anchor_y = p.eye().y + 2.4
	var r := Snd.play("rope_loop", p.eye() + Vector3(.35, -.2, -.6), 2.0, "World", .8); Snd.play("groan1", Vector3(1, 0, -3), -6.0, "World", 3.0, 1.3)
	await wait(3.1)
	Snd.stop(r)
	_roped = 2; loops.visible = true
	Snd.play("yank", body.ankle, 6.0, "World", .8)
	for h in p.hands: h.buzz(1.0, .25)

func _dragged() -> void:
	if from == "drag": _go_under(); p.dark(0.0); fizz.set_shader_parameter("amount", .05); _roped = 2; loops.visible = true; anchor.visible = true; rope_mesh.visible = true; _anchor_y = p.eye().y - 12.0
	Snd.play("bubbles0", null, 0.0, "Body"); fizz.set_shader_parameter("amount", .5); tween(5.0, func(v): fizz.set_shader_parameter("amount", v), .5, .02)
	tween(.9, func(v): body.pull = v)
	var dive := Snd.play("dive_loop", null, -2.0); dive.gain = -30.0; Snd.fade(dive, 0.0, 1.6)
	_wander = Vector3.ZERO; p.pulse = 118.0
	tween(1.8, func(v): _fall = v, 0.0, 6.2)
	while p.eye().y > SCREW + 13.0: await wait(.05)
	Snd.play("groan0", wreck.global_position + Vector3(6, 3, 0), 9.0, "World", 5.0)
	# It fouls on something for a moment, beside the biggest thing you have ever been close to.
	tween(3.4, func(k): _fall = 6.2 * (1.0 - k), 0.0, 1.0)
	Snd.fade(dive, -22.0, 3.2)
	while _fall > .3: await wait(.03)
	Snd.play("yank", body.ankle, -4.0, "World", .8, .8)
	await wait(2.6)
	Snd.play("groan1", wreck.global_position + Vector3(2, 2, 0), 8.0, "World", 5.0, .85)
	p.pulse = 96.0
	tween(4.2, func(k): _screw = k, 0.0, .34)
	await wait(4.4)
	Snd.play("yank", body.ankle, 4.0, "World", .8); Snd.play("bubbles1", null, -5.0, "Body")
	Snd.fade(dive, 0.0, 1.2); tween(1.4, func(k): _fall = k, 0.0, 7.4)
	while p.eye().y > HANG + 20.0: await wait(.05)
	tween(4.6, func(k): _fall = 7.4 * (1.0 - k), 0.0, 1.0)
	Snd.fade(dive, -50.0, 4.6, true)
	await wait(4.7)
	_fall = 0.0

func _dark() -> void:
	if from in ["dark", "eye"]: _go_under(); p.dark(0.0); _roped = 2; loops.visible = true; anchor.visible = true; rope_mesh.visible = true; body.pull = .8; fizz.set_shader_parameter("amount", .02)
	var e := p.eye(); p.slide_by(Vector3(0, HANG - e.y, 0)); _anchor_y = HANG - 13.0
	tween(3.0, func(v): body.pull = v, body.pull, .35)
	p.pulse = 78.0; Snd.fade(_loops["under"], -8.0, 4.0)
	for w in whales: w.visible = true
	if from != "eye":
		await wait(5.0)
		Snd.play("bubbles2", null, -10.0, "Body")
		# A light, a long way up.
		_held = 1; torch.visible = true; _torch_at = p.eye() + Vector3(.16, 11.0, -.62); _power = 5.0
		var got := await _until(func(): return _held >= 2, 24.0)
		if not got: _held = 3
		Snd.play("switch", torch, -16.0, "World", .5, .7); p.pulse = 70.0
		await wait(2.4)
		# They are asleep. They sleep standing up.
		await _until(_on_whale, 7.0)
		p.pulse = 92.0
		await wait(3.2)
		Snd.play("coda0", whales[1].global_position, 8.0, "World", 8.0)
		await wait(3.0)
		Snd.play("coda1", whales[3].global_position, 9.0, "World", 9.0)
		await wait(2.6)
		tween(.9, func(v): whale_eye.set_shader_parameter("lid", v), 1.0, .22)
		await wait(2.8)
		Snd.play("creak_clicks", whales[0].global_position + Vector3(-.6, 4.5, 1), 5.0, "World", 5.0)
		await _haptic_clicks()
		Snd.play("coda2", whales[2].global_position, 9.0, "World", 9.0)
		await wait(1.0)
		# Every one of them goes, all at once, and not because of you.
		Snd.play("whale_go", null, 1.0); Snd.play("bubbles0", null, -6.0, "Body"); tween(1.0, func(v): whale_eye.set_shader_parameter("lid", v), .22, .0)
		tween(5.5, func(v): _flee = v, 0.0, 1.0, Tween.TRANS_LINEAR)
		_shoved = 1.0; p.pulse = 108.0
		await wait(6.0)
		for w in whales: w.visible = false
		Snd.fade(_loops["under"], -20.0, 3.0)
		await wait(4.0)
		# Two pulls on the rope.
		_pulled(.10); await wait(2.0); _pulled(.16)
		await wait(3.0)
	else:
		for w in whales: w.visible = false
		_held = 3; torch.visible = true; _power = 5.0
		await wait(2.0)
	Snd.play("torch_flick", torch, 2.0, "World", .5)
	for k in [.10, .06, .22, .05]: _power = 0.0; await wait(k); _power = 4.0; await wait(k * .7)
	_power = 0.0
	await wait(1.7)
	_bring_squid()
	await wait(.35)
	Snd.play("torch_flick", torch, -4.0, "World", .5, 1.2); _power = 2.4; await wait(.07); _power = 0.0; await wait(.16); _power = 4.6
	p.pulse = 0.0                                       # your heart just stops
	Snd.play("groan2", squid.global_position, -4.0, "World", 2.0, .7)
	await wait(.55)
	tween(.9, func(v): squid_eye.set_shader_parameter("pupil", v), .70, .30)
	await wait(1.9)
	p.pulse = 128.0
	tween(2.2, func(v): _reach = v)
	await wait(1.7)
	Snd.play("torch_flick", torch, 2.0, "World", .5)
	for k in [.08, .05, .14]: _power = 0.0; await wait(k); _power = 3.0; await wait(k)
	_power = 0.0; lens.albedo_color = Color(.05, .05, .05)
	await wait(1.5)
	Snd.play("arm_touch", body.ankle + Vector3(0, .5, 0), 6.0, "World", .8)
	for h in p.hands: h.buzz(.5, .7)
	await wait(1.9)
	Snd.play("taken", null, 2.0, "Body")
	for h in p.hands: h.buzz(1.0, .8)
	tween(.35, func(v): _fall = v, 0.0, 9.0)
	await wait(.75)
	p.dark(1.0); p.pulse = 0.0
	Snd.fade(_loops["under"], -60.0, 1.2, true)
	await wait(4.2)

func _after() -> void:
	set_process(false); low.visible = false; body.visible = false; radio.global_position = p.eye() + Vector3(.4, -.5, -.9)
	Snd.muffle(20000.0)
	var s := Snd.play("sea_loop", null, -6.0); s.gain = -30.0; Snd.fade(s, 0.0, 4.0)
	await wait(4.5)
	await say("w15")
	await wait(3.4)
	await say("w16")
	await wait(3.0)
	Snd.fade(s, -60.0, 2.5, true)
	await wait(2.6)

# ================================================================ small actions

var _loops := {}
var _paying := false
var _shape_on := 0.0
var _shape_at := 0.0
var _scatter := 0.0
var _screw := 0.0
var _shoved := 0.0
var _reach := 0.0
var _wreck_at := Vector3.ZERO
var _up := [0.0, 0.0]

func say(id: String) -> void:
	Snd.play(id, radio, 3.0, "World", 1.0); await wait(Snd.length(id) + .05)

## Waits for something you do, but never for ever. Says whether you did it.
func _until(f: Callable, most: float) -> bool:
	var t := 0.0
	while t < most:
		if f.call(): return true
		await get_tree().process_frame; t += get_process_delta_time()
	return false

func _waving() -> bool:
	for h in p.hands:
		if h.seen and h.palm().y > p.eye().y - .06 and h.speed > .5: return true
	return Input.is_key_pressed(KEY_SPACE)

func _peering() -> bool:
	var g := -p.cam.global_basis.z; return g.y < -.42 and absf(p.eye().x + g.x * 1.2) > .5

func _on_whale() -> bool:
	var d := (whales[0].global_position + Vector3(-.6, 3.0, 1) - _torch_at).normalized(); return d.dot(_torch_dir) > .80

func _gulls() -> void:
	while is_inside_tree() and _scatter == 0.0 and top.visible:
		await wait(randf_range(5.0, 11.0))
		if _scatter == 0.0 and top.visible: Snd.play("gull%d" % (randi() % 2), birds[randi() % birds.size()], 1.0, "World", 6.0, randf_range(.92, 1.06))

func _shove(v: Vector2) -> void: _tilt_v += v

func _tug(i: int, hard: float) -> void:
	Snd.play("tug%d" % i, reel, 3.0 + hard * 6.0); _shove(Vector2(-hard * .15, hard)); _taut = 1.0 + hard * 2.0
	for h in p.hands: h.buzz(.3 + hard * .6, .08)

func _pulled(hard: float) -> void:
	Snd.play("yank", body.ankle, -9.0 + hard * 30.0, "World", .8, .85); body.pull = 1.0; tween(1.2, func(v): body.pull = v, 1.0, .35)
	tween(.18, func(v): _dip(v), 0.0, hard, Tween.TRANS_QUAD); _dipped = 0.0
	for h in p.hands: h.buzz(.7, .12)

var _dipped := 0.0
func _dip(v: float) -> void: p.slide_by(Vector3(0, _dipped - v, 0)); _dipped = v

func _haptic_clicks() -> void:
	var gap := .34; var t := 0.0
	while t < 2.2:
		for h in p.hands: h.buzz(.35 + .3 * t / 2.2, .02)
		await wait(gap); t += gap; gap = maxf(gap * .90, .03)

func _drop() -> void:
	_mode = 2; _hold = null; Snd.play("plop", Vector3(.82, 0, -.05), 2.0); _paying = true
	var l := Snd.play("line_loop", reel, -5.0); _loops["line"] = l

func _go_under() -> void:
	top.visible = false; low.visible = true; _wave_on = false; line_mesh.visible = false; body.boat = null; boat.visible = false
	env.ambient_light_energy = 1.0; env.tonemap_exposure = 1.9
	sun.light_color = Color(.66, .94, 1.0); sun.shadow_enabled = false
	p.place(Vector3(0, -3.0, 0), Vector3.FORWARD, Vector3.UP); radio.reparent(low); radio.visible = false
	Snd.muffle(1500.0); _loops["under"] = Snd.play("under_loop", null, 0.0)

func _bring_squid() -> void:
	# It is wherever you are looking, as long as that is not straight up.
	var d := _torch_dir; var g := -p.cam.global_basis.z; d = (d + g).normalized(); var flat := Vector3(d.x, 0, d.z).normalized(); var down := clampf(asin(d.y), -.95, -.12)
	d = flat * cos(down) + Vector3.UP * sin(down); var at := p.eye() + d * 1.30; var x := -d; var z := (Vector3.UP * .75 + flat.cross(Vector3.UP) * .45); z = (z - x * z.dot(x)).normalized()
	var b := Basis(x, z.cross(x), z).scaled(Vector3.ONE * 1.5); squid.global_transform = Transform3D(b, at - b * Vector3(.255, .02, 0)); squid.visible = true

# ================================================================ every frame

func _process(dt: float) -> void:
	_now += dt
	for m in _timed: m.set_shader_parameter("now", _now)
	if top.visible: _on_top(dt)
	if low.visible: _in_deep(dt)

func _swell(at: Vector2) -> float: return .045 * sin(at.x * .32 + at.y * .21 + _now * .9) + .035 * sin(at.y * .46 - at.x * .17 + _now * 1.17) + .012 * sin(at.x * 1.1 - at.y * .7 + _now * 1.9)

## Height and slope of the face of the wave, that far in front of its crest. Same curve as wave.gdshader.
func _face(ahead: float) -> Vector2:
	var hh := 26.0 * (1.0 + .045 * sin(_now * .25)); var k: float = _curl() * .976
	var a := Vector2(48, -.5); var b := Vector2(14.4, 0); var c := Vector2(lerpf(2, -9, k), hh * .55); var e := Vector2(lerpf(-1, 9, k), hh * lerpf(1.0, .84, k))
	if ahead > 47.0: return Vector2.ZERO
	var lo := 0.0; var hi := .56
	for _i in 14:
		var m := (lo + hi) * .5
		if a.bezier_interpolate(b, c, e, m).x > ahead: lo = m
		else: hi = m
	var q := a.bezier_interpolate(b, c, e, lo); var d := a.bezier_derivative(b, c, e, lo); return Vector2(maxf(q.y, 0.0), atan2(d.y, -d.x))

func _curl() -> float: return smoothstep(-120.0, -14.0, _wz)

func _on_top(dt: float) -> void:
	var drift := Vector2(0, _drift); var h := _swell(drift); var ride := 0.0; var climb := 0.0
	if _wave_on:
		_wz += dt * 15.5
		var f := _face(-_wz - 1.7); ride = f.x; climb = minf(f.y, .95)
		wave.set_shader_parameter("wz", _wz); wave.set_shader_parameter("curl", _curl()); ocean.set_shader_parameter("wave_z", _wz); ocean.set_shader_parameter("wave_h", 25.0)
		sun.light_energy = 2.1 * (1.0 - .90 * smoothstep(-100.0, -55.0, _wz)); env.ambient_light_energy = 1.0 - .45 * smoothstep(-110.0, -45.0, _wz)
	# the boat: a damped spring in roll and pitch, on the swell
	var sx := (_swell(drift + Vector2(.6, 0)) - _swell(drift - Vector2(.6, 0))) / 1.2; var sz := (_swell(drift + Vector2(0, -1.4)) - _swell(drift + Vector2(0, 1.4))) / 2.8
	var lean := clampf((p.eye().x - boat.position.x) * .10, -.05, .05)
	for _i in 4: var q := minf(dt, .2) * .25; _tilt_v += ((Vector2(sz * .9, -sx * .9 + lean) - _tilt) * 26.0 - _tilt_v * 2.6) * q; _tilt += _tilt_v * q
	boat.transform = Transform3D(Basis(Vector3.RIGHT, _tilt.x + climb) * Basis(Vector3.BACK, -_tilt.y), Vector3(0, h + ride, 0))
	# You go up and down with it, and only when it matters do you tip with it.
	_climb = lerpf(_climb, climb, 1.0 - exp(-dt * 5.0))
	var seat := Transform3D(Basis(Vector3.RIGHT, _climb * .42), Vector3(0, h + ride, 0)); var step := seat * _seat.affine_inverse(); p.slide_by(step * p.global_position - p.global_position); p.global_basis = step.basis * p.global_basis; _seat = seat
	sky.set_shader_parameter("gloom", _gloom); ocean.set_shader_parameter("gloom", _gloom * .8)
	ocean.set_shader_parameter("drift", drift); ocean.set_shader_parameter("to_boat", boat.global_transform.affine_inverse())
	var s := Vector2(lerpf(-30, 34, _shape_at), lerpf(-9, 6, _shape_at)); ocean.set_shader_parameter("shape", Vector4(s.x, s.y, atan2(15, 64), _shape_on * smoothstep(0.0, .15, _shape_at) * smoothstep(1.0, .85, _shape_at)))
	for i in buoys.size():
		var b := buoys[i]; var a: Vector3 = b.get_meta("at"); b.position = Vector3(a.x, _swell(Vector2(a.x, a.z)) * 1.5, a.z - _drift); b.rotation = Vector3(sin(_now * .8 + i) * .05, i, cos(_now * .7 + i) * .06)
		if _wave_on and b.position.z < _wz + 30.0: b.visible = false
	for i in birds.size():
		var b := birds[i]; var ph := i * 1.3; var t := _now * (.16 + .02 * i) + ph; var r := 17.0 + 4.0 * i; var at := Vector3(sin(t) * r + 4.0, 13.0 + i * 2.2 + sin(t * 2.0) * 1.5, -cos(t) * r - 16.0); var go := Vector3(cos(t), 0, sin(t))
		if _scatter > 0.0: b.set_meta("gone", b.get_meta("gone", 0.0) + dt); var g: float = b.get_meta("gone"); at += Vector3(sin(i * 9.0) * 5.0, 1.6, 13.0) * g * minf(g, 1.0); go = go.lerp(Vector3(sin(i * 9.0) * .3, 0, 1), minf(g, 1.0)).normalized(); (b.material_override as ShaderMaterial).set_shader_parameter("hard", 1.0)
		b.global_transform = Transform3D(Basis.looking_at(go, Vector3.UP) * Basis(Vector3.BACK, -.35 if _scatter == 0.0 else 0.0), at)
	_line(dt)

func _line(dt: float) -> void:
	var r := boat.global_transform * REEL; var home := boat.global_transform * REST
	if _mode == 0:
		lead.global_transform = boat.global_transform * Transform3D(Basis(Vector3.RIGHT, PI * .5), REST)
		for h in p.hands:
			if h.seen and h.holding() and h.palm().distance_to(home) < .15: _mode = 1; _hold = h; h.buzz(.4, .05); Snd.play("tug0", home, -14.0, "World", .5, 1.8)
	if _mode == 1:
		var at := _hold.palm() + _hold.palm_normal() * .035 if _hold.seen else lead.global_position; lead.global_transform = Transform3D(Basis.IDENTITY, at); var l := boat.global_transform.affine_inverse() * at
		if not _hold.seen or not _hold.holding():
			if l.x > .60 or l.x < -.60: _drop()
			else: _mode = 0
		elif l.y < .02 and absf(l.x) > .6: _drop()
	var a: PackedVector3Array = []; var e := boat.global_transform * EDGE
	if _mode < 2:
		var q := lead.global_position + Vector3(0, .03 if _mode == 1 else 0.0, 0)
		for i in 16: var t := i / 15.0; a.append(r.lerp(q, t) + Vector3(0, -.05 * sin(t * PI), 0))
	else:
		lead.visible = false
		if _paying: _out += dt * (4.2 if _out > 6.0 else 2.4); reel.rotation.x += dt * 26.0
		_taut = lerpf(_taut, 1.0 if _mode == 2 and not _paying else 0.0, 1.0 - exp(-dt * 3.0))
		var w := Vector3(.84, 0, -.10); var shake := .010 * maxf(_taut - 1.0, 0.0) * sin(_now * 70.0) + (.004 * sin(_now * 40.0) if _paying else 0.0); w.y = _swell(Vector2(w.x, w.z + _drift)) - .03
		if _mode == 3: w = Vector3(.90, w.y, .10)
		for i in 16:
			if i < 6: a.append(r.lerp(e, i / 5.0) + Vector3(0, -.03 * sin(i / 5.0 * PI) * (1.0 - _taut * .8), 0))
			else: var t := (i - 5) / 10.0; a.append(e.lerp(w, t) + Vector3(shake * sin(t * PI), 0, (.10 if _mode == 3 else 0.0) * sin(t * PI)))
		ocean.set_shader_parameter("line", Vector4(w.x, w.z, _out if _mode == 2 else 2.0, 1.0))
	line.set_shader_parameter("pts", a)

func _in_deep(dt: float) -> void:
	var move := Vector3(0, -_fall * dt, 0) + _wander * dt
	if _shoved > 0.0: _shoved = maxf(_shoved - dt * .25, 0.0); move += Vector3(sin(_shoved * 9.0) * .10, .05, .16) * _shoved * dt
	if p.eye().y + move.y > -1.2: move.y = 0.0
	p.slide_by(move); _depths += move.y
	var y := p.eye().y; var day := exp(y * .0130) * lerpf(.015, 1.0, smoothstep(-222.0, -120.0, y))
	sun.light_energy = 1.35 * day; env.ambient_light_color = Color(.10, .28, .34) * (day * 1.1) + Color(.0006, .0016, .0022); for h in p.hands: h.balance(Vector3.ONE.lerp(Vector3(1.62, .90, .74), minf(day * 1.4, 1.0) * (1.0 - .7 * clampf(_power / 4.0, 0.0, 1.0))))      # the same hands as in the boat
	for m in [snow, fizz]: m.set_shader_parameter("rush", Vector3(0, _fall, 0))
	snow.set_shader_parameter("flow", Vector3(_now * .03, -_now * .035, _now * .02) + Vector3(0, 1.0, .35) * (1.0 - _shoved) * _flee * 1.2); fizz.set_shader_parameter("flow", Vector3(0, _now * .32, 0))
	capsized.transform = Transform3D(Basis(Vector3.UP, .7) * Basis(Vector3.BACK, PI - .22 + sin(_now * .7) * .06) * Basis(Vector3.RIGHT, sin(_now * .5) * .05), Vector3(1.5, .16 + sin(_now * .9) * .05, -2.9))
	if radio.visible:
		radio.global_position += Vector3(sin(_now * 1.7) * .05, -_radio_v, cos(_now * 1.3) * .05) * dt; radio.rotate_object_local(Vector3(.3, .2, 1).normalized(), dt * .7 * minf(_radio_v, .8))
		if p.eye().distance_to(radio.global_position) > 95.0: radio.visible = false
	_rope(dt); _torch(dt)
	screw.rotation.z = _screw
	env.tonemap_exposure = 1.9 + 4.6 * smoothstep(-25.0, -108.0, y) * (1.0 - smoothstep(-135.0, -205.0, y))      # your eyes get used to it
	for i in whales.size():
		var w := whales[i]; var m := whale_mats[i]; var t: Transform3D = w.get_meta("home"); var sleep := Vector3(0, sin(_now * .22 + i * 1.9) * .30, 0)
		var go := maxf(_flee * 5.5 - i * .16, 0.0); var up := t.basis.z.normalized(); var away := Vector3(t.origin.x * .05, 0, -.55 if t.origin.z < 0 else .55)
		m.set_shader_parameter("swim", Vector2(.012 + .085 * minf(go * 1.5, 1.0), _now * .5 + go * 7.0)); w.global_transform = Transform3D(t.basis.rotated(Vector3.RIGHT, -.35 * smoothstep(.0, 2.0, go) * signf(-t.origin.z)), t.origin + sleep + (up * 1.5 + away) * go * go)
	if squid.visible:
		for i in arms.size(): var a := i * 2.4; arms[i].set_shader_parameter("bend", Vector3(.28 * sin(a), lerpf(.34 + .16 * sin(a * 1.7), -.42 - .22 * cos(a), _reach), .16 + .06 * sin(a)))
	for m in _lit: m.set_shader_parameter("torch_pos", _torch_at); m.set_shader_parameter("torch_dir", _torch_dir); m.set_shader_parameter("torch", _power)

func _rope(dt: float) -> void:
	if _roped == 0: return
	var a: PackedVector3Array = []
	if _roped == 1:                                     # paying out past you
		_anchor_y -= dt * 4.6; var x := p.eye() + Vector3(.34, 0, -.66); anchor.global_transform = Transform3D(Basis(Vector3.UP, _now * 1.1) * Basis(Vector3.BACK, .22 * sin(_now * 3.0)), Vector3(x.x, _anchor_y, x.z))
		var hi := minf(_anchor_y + 13.0, .1)
		for i in 16: var t := i / 15.0; var q := Vector3(x.x, lerpf(hi, _anchor_y + .03, t), x.z); var loose := (1.0 - t) * .16; q += Vector3(sin(t * 9.0 + _now * 5.0), 0, cos(t * 7.0 + _now * 4.0)) * loose; q = q.lerp(Vector3(body.ankle.x, q.y, body.ankle.z), smoothstep(.25, 0.0, absf(q.y - body.ankle.y) / 4.0) * smoothstep(4.0, 11.0, x.y - _anchor_y)); a.append(q)
	else:
		_anchor_y = lerpf(_anchor_y, p.eye().y - 12.5, 1.0 - exp(-dt * 6.0)); var k := body.ankle; var f := minf(_fall / 6.0, 1.0)
		for i in 5: var t := (4 - i) / 4.0; a.append(k + Vector3(sin(_now * 1.4 + t * 4.0) * .22 * t + .10 * sin(t * PI), lerpf(-.55, 1.0, f) * t * 2.6 * (1.0 if f > .3 else .8), (.32 + cos(_now * 1.1 + t * 3.0) * .18) * t))
		for i in range(5, 16): var t := (i - 4) / 11.0; a.append(k.lerp(Vector3(k.x + .3, _anchor_y, k.z - .4), t) + Vector3(sin(t * PI) * sin(_now * 9.0) * .03 * f, 0, 0))
		anchor.global_transform = Transform3D(Basis(Vector3.UP, _now * .4), Vector3(k.x + .3, _anchor_y, k.z - .4)); var up := (body.global_transform * Vector3.ZERO); loops.global_position = k; up = Vector3.UP
	rope.set_shader_parameter("pts", a)

func _torch(dt: float) -> void:
	if _held == 0: return
	var e := p.eye(); var g := -p.cam.global_basis.z
	if _held == 1:                                      # comes down turning, slows when it reaches you
		var to := e + Vector3(.16, -.16, -.46); var d := to - _torch_at; var v := clampf(-d.y * .55, 0.0, 1.5); _torch_at.y -= v * dt; _torch_at.x = lerpf(_torch_at.x, to.x + sin(_now * 1.1) * .05, 1.0 - exp(-dt * 1.2)); _torch_at.z = lerpf(_torch_at.z, to.z, 1.0 - exp(-dt * 1.2))
		_torch_dir = Vector3(sin(_now * .9) * .55, -.75, -.6 + cos(_now * .7) * .35).normalized()
		for h in p.hands:
			if h.seen and h.holding() and h.palm().distance_to(_torch_at) < .17: _held = 2; _hold = h; h.buzz(.5, .06)
	elif _held == 2:
		if not _hold.seen: _held = 3
		else: _torch_at = _hold.palm() + _hold.palm_normal() * .03; var d := (_hold.real[6] - _hold.real[21]).normalized(); _torch_dir = _torch_dir.slerp(d, 1.0 - exp(-dt * 22.0)).normalized(); _torch_at += _torch_dir * .02
	else:
		var to := e + g * .34 + p.cam.global_basis.x * .16 - p.cam.global_basis.y * .20; _torch_at = _torch_at.lerp(to, 1.0 - exp(-dt * 5.0)); _torch_dir = _torch_dir.slerp((e + g * 6.0 - _torch_at).normalized(), 1.0 - exp(-dt * 4.0)).normalized()
		for h in p.hands:
			if h.seen and h.holding() and h.palm().distance_to(_torch_at) < .15: _held = 2; _hold = h; h.buzz(.5, .06)
	torch.global_transform = Transform3D(Basis.looking_at(_torch_dir, Vector3.UP if absf(_torch_dir.y) < .95 else Vector3.BACK), _torch_at)
	spot.light_energy = _power * .9; spill.light_energy = _power * .035; beam.set_shader_parameter("power", _power); if _power > .0: lens.albedo_color = Color(3, 2.8, 2.4) * minf(_power / 4.0, 1.0)
	else: lens.albedo_color = Color(.05, .05, .05)

# ================================================================ the sets

func _shader(id: String, tex := "", timed := true) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://episodes/slack_water/%s.gdshader" % id); m.set_shader_parameter("sea", load("res://art/sea.png"))
	if tex != "": m.set_shader_parameter("tex_a", load("res://art/%s_a.png" % tex)); m.set_shader_parameter("tex_n", load("res://art/%s_n.png" % tex))
	if timed: _timed.append(m)
	return m

func _deep_mat(tex: String, metres := 0.0) -> ShaderMaterial:
	var m := _shader("deep", tex); m.set_shader_parameter("metres", metres); _lit.append(m); return m

func _common() -> void:
	var we := WorldEnvironment.new(); env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(.36, .46, .54); env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_white = 5.0; env.tonemap_exposure = 1.15; we.environment = env; add_child(we)
	sun = DirectionalLight3D.new(); sun.set_meta("both", true); sun.light_color = Color(1, .93, .82); sun.light_energy = 2.1; sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance = 7.0; add_child(sun); sun.look_at_from_position(Vector3(.2196, .4990, -.8385), Vector3.ZERO)
	body = SeaBody.new(); add_child(body); body.setup(p)
	radio = _make_radio()

func _dome(to: Node3D, m: Material, r: float) -> void:
	var s := SphereMesh.new(); s.radius = r; s.height = r * 2.0; s.radial_segments = 32; s.rings = 16; var o := Build.mesh(to, s, Vector3.ZERO, m); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.extra_cull_margin = 3000.0; o.set_script(load("res://episodes/slack_water/follow.gd")); o.set("ear", p)

func _above() -> void:
	top = Node3D.new(); add_child(top); sky = _shader("sky", "", false); _dome(top, sky, 1400.0)
	# the sea: rings that get wider as they get further away
	ocean = _shader("ocean"); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 72; var rings := 46
	for i in rings + 1:
		var r := .25 * (pow(1.205, i) - 1.0) * (1.0 + i * .008)
		for k in n: st.add_vertex(Vector3(cos(k * TAU / n) * r, 0, sin(k * TAU / n) * r))
	for i in rings:
		for k in n: var a := i * n + k; var b := i * n + (k + 1) % n; for q in [a, b, a + n, b, b + n, a + n]: st.add_index(q)
	var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = ocean; o.custom_aabb = AABB(Vector3(-1500, -5, -1500), Vector3(3000, 10, 3000)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; top.add_child(o)
	wave = _shader("wave"); st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var nx := 90; var ns := 60
	for i in nx + 1:
		for k in ns + 1: st.set_uv(Vector2(i * 2.0 / nx - 1.0, k / float(ns))); st.add_vertex(Vector3(i, k, 0))
	for i in nx:
		for k in ns: var a := i * (ns + 1) + k; for q in [a, a + 1, a + ns + 1, a + 1, a + ns + 2, a + ns + 1]: st.add_index(q)
	wave_mesh = MeshInstance3D.new(); wave_mesh.mesh = st.commit(); wave_mesh.material_override = wave; wave_mesh.custom_aabb = AABB(Vector3(-1000, -5, -1000), Vector3(2000, 60, 2000)); wave_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; wave_mesh.visible = false; top.add_child(wave_mesh)
	boat = Node3D.new(); add_child(boat); _make_boat(boat); body.boat = boat
	radio.reparent(boat, false); radio.position = Vector3(-.12, .292, -.40); radio.rotation = Vector3(-.12, .22, 0)
	for a in [Vector3(-13, 0, -58), Vector3(24, 0, -150), Vector3(-34, 0, -300)]: buoys.append(_make_buoy(a))
	for i in 5: birds.append(_make_bird(i))
	line = _shader("rope", "rope", false); line.set_shader_parameter("radius", .0015); line.set_shader_parameter("tint", Vector3(1.6, 1.7, 1.6)); line_mesh = _rope_mesh(line, 5); lead = Node3D.new(); add_child(lead)
	var c := CylinderMesh.new(); c.top_radius = .006; c.bottom_radius = .015; c.height = .075; c.radial_segments = 14; Build.mesh(lead, c, Vector3.ZERO, Mat.plain(Color(.20, .21, .22), .5, .7)); var e := TorusMesh.new(); e.inner_radius = .004; e.outer_radius = .008; Build.mesh(lead, e, Vector3(0, .043, 0), Mat.plain(Color(.4, .38, .30), .4, .8)).rotation.x = PI * .5

func _rope_mesh(m: ShaderMaterial, sides: int) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 90
	for i in n + 1:
		for k in sides + 1: st.set_normal(Vector3.UP); st.set_tangent(Plane(1, 0, 0, 1)); st.set_uv(Vector2(k / float(sides), i / float(n))); st.add_vertex(Vector3(k, i, 0))
	for i in n:
		for k in sides: var a := i * (sides + 1) + k; for q in [a, a + 1, a + sides + 1, a + 1, a + sides + 2, a + sides + 1]: st.add_index(q)
	var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = m; o.custom_aabb = AABB(Vector3(-50, -400, -50), Vector3(100, 420, 100)); o.top_level = true; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); return o

func _planks(c: Color) -> StandardMaterial3D: var m := Mat.baked("planks", 1.0).duplicate() as StandardMaterial3D; m.albedo_color = c; return m

func _make_boat(to: Node3D) -> void:
	var paint := Mat.baked("hull", 1.0).duplicate() as StandardMaterial3D; paint.cull_mode = BaseMaterial3D.CULL_DISABLED; var wood := _planks(Color(1.25, 1.18, 1.05)); wood.cull_mode = BaseMaterial3D.CULL_DISABLED; var pale := _planks(Color(1.5, 1.42, 1.28)); var gone := _planks(Color(.75, .70, .64))
	Build.model(to, "boat_hull", paint); Build.model(to, "boat_wood", wood); var s := Node3D.new(); to.add_child(s)
	for i in 7: var x := (i - 3) * .112; var far := 1.05 - absf(i - 3) * .12; Build.beam(s, Vector3(x, -.050, (1.62 - far) * .5), Vector3(.104, .016, 1.62 + far), gone, i)
	for z in [[.62, .285, .62], [-.45, .280, .62], [1.42, .285, .53]]:                                        # thwarts
		for k in 2: Build.beam(s, Vector3(0, z[1], z[0] + (k - .5) * .135), Vector3(z[2] * 2.0, .026, .128), pale, k + int(z[0] * 7.0) + 3)
	for x in [-.30, .30]: Build.beam(s, Vector3(x, .115, .62), Vector3(.03, .33, .05), wood, 2); Build.beam(s, Vector3(x, .115, -.45), Vector3(.03, .33, .05), wood, 5)
	for k in 2:                                                                                             # oars, shipped along the sides
		var x := -.40 if k == 0 else .37; Build.tube(s, Vector3(x, .315, 1.25), Vector3(x * .78, .335, -1.15), .019, pale, 10); Build.beam(s, Vector3(x * .74, .336, -1.32), Vector3(.115, .014, .42), pale, 4 + k); Build.tube(s, Vector3(x, .315, 1.38), Vector3(x, .315, 1.25), .014, gone, 8)
	var steel := Mat.plain(Color(.34, .35, .35), .45, .8)
	for x in [-1.0, 1.0]: Build.tube(s, Vector3(x * .69, .42, .22), Vector3(x * .69, .50, .22), .008, steel, 8); Build.tube(s, Vector3(x * .69, .50, .18), Vector3(x * .69, .53, .18), .006, steel, 6); Build.tube(s, Vector3(x * .69, .50, .26), Vector3(x * .69, .53, .26), .006, steel, 6); Build.tube(s, Vector3(x * .69, .50, .18), Vector3(x * .69, .50, .26), .006, steel, 6)
	var tin := CylinderMesh.new(); tin.top_radius = .125; tin.bottom_radius = .095; tin.height = .21; tin.cap_top = false; var tm := Mat.plain(Color(.30, .42, .46), .5, .3); tm.cull_mode = BaseMaterial3D.CULL_DISABLED; Build.mesh(s, tin, Vector3(-.27, .065, -.78), tm)
	var rp := Mat.baked("rope", 1.0).duplicate() as StandardMaterial3D; rp.uv1_scale = Vector3(26, 1, 1)
	for k in 6: var t := TorusMesh.new(); t.inner_radius = .105 + .012 * (k % 3); t.outer_radius = t.inner_radius + .017; t.rings = 28; t.ring_segments = 7; var m := Build.mesh(s, t, Vector3(.05 + .01 * sin(k * 2.0), -.03 + .013 * k, -1.02 + .01 * cos(k * 3.0)), rp); m.rotation = Vector3(.05 * sin(k * 1.7), k, .06 * cos(k * 2.1))
	var iron := Mat.baked("rust", 1.0); var a := Build.model(s, "anchor", iron); a.transform = Transform3D(Basis(Vector3.UP, .4) * Basis(Vector3.RIGHT, -1.12), Vector3(.02, .22, -1.62)); a.scale = Vector3.ONE * .9
	var y := Mat.plain(Color(.75, .52, .05), .45); Build.tube(s, Vector3(.22, .0, -.20), Vector3(.30, .0, -.36), .022, y, 12); Build.tube(s, Vector3(.30, .0, -.36), Vector3(.318, .0, -.396), .031, y, 14)       # the torch you will want later
	Build.merge(s)
	reel = Node3D.new(); to.add_child(reel); reel.position = REEL
	for x in [-.045, .045]:
		for q in 2: var b := Build.beam(reel, Vector3(x, 0, 0), Vector3(.012, .17, .026), wood, 3 + q); b.rotation.x = q * PI * .5
	for q in 4: var a2 := q * PI * .5; Build.tube(reel, Vector3(-.055, cos(a2) * .066, sin(a2) * .066), Vector3(.055, cos(a2) * .066, sin(a2) * .066), .006, wood, 8)
	var lm := Mat.baked("rope", 1.0).duplicate() as StandardMaterial3D; lm.albedo_color = Color(1.5, 1.6, 1.5); lm.uv1_scale = Vector3(6, 14, 1); var dr := CylinderMesh.new(); dr.top_radius = .060; dr.bottom_radius = .060; dr.height = .072; Build.mesh(reel, dr, Vector3.ZERO, lm).rotation.z = PI * .5; Build.merge(reel)
	for x in [-.06, .06]: Build.beam(to, REEL + Vector3(x, -.05, 0), Vector3(.012, .14, .03), wood, 6)
	Build.tube(to, REEL + Vector3(-.09, 0, 0), REEL + Vector3(.075, 0, 0), .005, steel, 8)

func _make_radio() -> Node3D:
	var n := Node3D.new(); add_child(n); var m := Mat.baked("radio", 1.0).duplicate() as StandardMaterial3D; m.emission_enabled = true; m.emission_texture = m.albedo_texture; m.emission_energy_multiplier = .35; var k := Mat.plain(Color(.032, .034, .036), .6)
	Build.box(n, Vector3(0, .07, -.0165), Vector3(.068, .140, .032), k); Build.panel(n, Vector3(0, .07, .0002), Vector2(.066, .138), Vector3.BACK, Vector3.UP, m); Build.tube(n, Vector3(.022, .14, -.016), Vector3(.022, .255, -.016), .0065, k, 10); Build.tube(n, Vector3(-.018, .14, -.016), Vector3(-.018, .155, -.016), .009, k, 12); Build.tube(n, Vector3(.0, .14, -.016), Vector3(.0, .150, -.016), .007, k, 12)
	return n

func _make_buoy(at: Vector3) -> Node3D:
	var n := Node3D.new(); top.add_child(n); n.set_meta("at", at); var r := Mat.baked("hull", 1.0).duplicate() as StandardMaterial3D; r.albedo_color = Color(1.0, .13, .07); r.uv1_scale = Vector3(3, 2, 1); var k := Mat.plain(Color(.10, .10, .10), .6)
	var c := CylinderMesh.new(); c.top_radius = .95; c.bottom_radius = .95; c.height = .9; Build.mesh(n, c, Vector3(0, .1, 0), r); var d := CylinderMesh.new(); d.top_radius = .38; d.bottom_radius = .92; d.height = .35; Build.mesh(n, d, Vector3(0, .72, 0), r)
	for i in 4: var a := i * PI * .5; Build.tube(n, Vector3(cos(a) * .55, .8, sin(a) * .55), Vector3(cos(a) * .20, 3.0, sin(a) * .20), .035, r, 6); Build.tube(n, Vector3(cos(a) * .40, 1.8, sin(a) * .40), Vector3(cos(a + PI * .5) * .40, 1.8, sin(a + PI * .5) * .40), .025, r, 5)
	Build.box(n, Vector3(0, 2.35, 0), Vector3(.62, .8, .03), r); Build.box(n, Vector3(0, 2.35, 0), Vector3(.03, .8, .62), r); var e := CylinderMesh.new(); e.top_radius = .13; e.bottom_radius = .13; e.height = .28; Build.mesh(n, e, Vector3(0, 3.18, 0), k); Build.merge(n)
	return n

func _make_bird(i: int) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var v := [Vector3(0, 0, -.24), Vector3(0, 0, .22)]
	for s in [-1.0, 1.0]: for q in [v[0], Vector3(s * .33, 0, -.14), v[1], v[1], Vector3(s * .33, 0, -.14), Vector3(s * .30, 0, .06), Vector3(s * .33, 0, -.14), Vector3(s * .68, 0, .06), Vector3(s * .30, 0, .06)]: st.add_vertex(q)
	for q in [Vector3(-.05, .02, -.25), Vector3(.05, .02, -.25), Vector3(0, -.03, .34)]: st.add_vertex(q)
	var m := _shader("bird"); m.set_shader_parameter("phase", i * .37); var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.scale = Vector3.ONE; top.add_child(o); return o

func _specks(m: ShaderMaterial, count: int) -> void:
	var q := QuadMesh.new(); q.size = Vector2(1, 1); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = count; var r := RandomNumberGenerator.new(); r.seed = count
	for i in count: mm.set_instance_transform(i, Transform3D.IDENTITY); mm.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf(), r.randf()))
	var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.material_override = m; o.custom_aabb = AABB(Vector3(-300, -600, -300), Vector3(600, 700, 600)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; low.add_child(o)

func _below() -> void:
	low = Node3D.new(); add_child(low); under = _shader("below"); _dome(low, under, 700.0)
	snow = _shader("specks"); snow.set_shader_parameter("size", .0065); snow.set_shader_parameter("box", 5.6); _lit.append(snow); _specks(snow, 1500); fizz = _shader("specks"); fizz.set_shader_parameter("size", .030); fizz.set_shader_parameter("box", 3.4); fizz.set_shader_parameter("bubble", 1.0); _lit.append(fizz); _specks(fizz, 420)
	var rock := _deep_mat("rock", 7.0); rock.set_shader_parameter("sandy", 1.0); rock.set_shader_parameter("tint", Vector3(2.0, 2.0, 2.0)); Build.model(low, "trench", rock); var far := _deep_mat("rock", 23.0); far.set_shader_parameter("tint", Vector3(2.0, 2.0, 2.0)); Build.model(low, "trench_far", far)
	capsized = Node3D.new(); low.add_child(capsized); Build.model(capsized, "boat_hull", _deep_mat("hull")); Build.model(capsized, "boat_wood", _deep_mat("planks"))
	var steel := _deep_mat("rust", 4.0); steel.set_shader_parameter("cull_dark", 1.0); steel.set_shader_parameter("tint", Vector3(1.5, 3.4, 5.0)); wreck = Node3D.new(); low.add_child(wreck); Build.model(wreck, "wreck", steel); var bronze := _deep_mat("rust", 2.0); bronze.set_shader_parameter("tint", Vector3(3.0, 7.0, 8.0)); screw = Build.model(wreck, "screw", bronze); screw.position = Vector3(0, 1.95, -.30)
	var z := Vector3(-.98, .05, .20).normalized(); var x := Vector3(-.06, 1, -.17).normalized().cross(z).normalized(); var wb := Basis(x, z.cross(x), z); wreck.transform = Transform3D(wb, Vector3(2.5, SCREW + 1.9, -4.7) - wb * Vector3(0, 1.95, -.3))
	_wreck_at = wreck.position
	anchor = Build.model(low, "anchor", _deep_mat("rust")); anchor.visible = false; rope = _shader("rope", "rope", false); rope.set_shader_parameter("radius", .0075); rope.set_shader_parameter("metres", 14.0); rope.set_shader_parameter("wet", 1.0); rope_mesh = _rope_mesh(rope, 9); rope_mesh.visible = false
	loops = Node3D.new(); low.add_child(loops); loops.visible = false; var rp := Mat.baked("rope", 1.0).duplicate() as StandardMaterial3D; rp.uv1_scale = Vector3(14, 1, 1)
	for k in 3: var t := TorusMesh.new(); t.inner_radius = .056; t.outer_radius = .072; t.rings = 24; t.ring_segments = 8; Build.mesh(loops, t, Vector3(0, -.012 + .013 * k, .004), rp).rotation = Vector3(.10 * sin(k * 2.2), 0, .12 * cos(k * 1.4))
	# the ones that sleep standing up
	for d in [[Vector3(.34, -2.95, -5.7), 0.0, 10.0], [Vector3(8.5, -5.5, -13), 2.1, 10.6], [Vector3(-9.0, -1.0, -14), 4.4, 9.0], [Vector3(3.0, 5.5, -23), 1.0, 11.0], [Vector3(-4.5, -11, -19), 5.4, 10.2], [Vector3(12, 1.5, 9), 3.0, 9.6], [Vector3(-11, -3.5, 7), .8, 10.4]]:
		var n := Node3D.new(); low.add_child(n); var m := _deep_mat("whale"); m.set_shader_parameter("gloss", .10); Build.model(n, "whale", m); whale_mats.append(m); whales.append(n); n.visible = false
		var b := Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)).rotated(Vector3.UP, d[1]).rotated(Vector3(sin(d[1] * 3.0), 0, cos(d[1] * 5.0)).normalized(), .09).scaled(Vector3.ONE * d[2]); n.set_meta("home", Transform3D(b, d[0] + Vector3(0, HANG, 0)))
	whale_eye = _shader("eye", "", false); _lit.append(whale_eye); whale_eye.set_shader_parameter("lid", 1.0); whale_eye.set_shader_parameter("pupil", .34); whale_eye.set_shader_parameter("iris", Vector3(.10, .055, .025)); whale_eye.set_shader_parameter("pale", .22); whale_eye.set_shader_parameter("skin", Vector3(.030, .031, .034))
	var s := SphereMesh.new(); s.radius = .0122; s.height = .0244; Build.mesh(whales[0], s, Vector3(.1192, -.062, .325), whale_eye).basis = Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0))
	squid = Node3D.new(); low.add_child(squid); squid.visible = false; var sm := _deep_mat("squid"); sm.set_shader_parameter("gloss", .9); Build.model(squid, "squid", sm)
	squid_eye = _shader("eye", "", false); _lit.append(squid_eye); squid_eye.set_shader_parameter("pupil", .70); var q := SphereMesh.new(); q.radius = .139; q.height = .278; q.radial_segments = 48; q.rings = 32; Build.mesh(squid, q, Vector3(.262, .02, 0), squid_eye).basis = Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0))
	for i in 8:
		var a := (i + .5) * PI / 4.0; var m := _deep_mat("arm"); m.set_shader_parameter("gloss", 1.2); arms.append(m); var n := Build.model(squid, "arm", m); var o := Vector3(cos(a), sin(a), 0); var f := (o * .42 + Vector3(0, 0, 1)).normalized(); var ax := o.cross(f).normalized(); n.transform = Transform3D(Basis(ax, f.cross(ax), f), o * .165 + Vector3(0, 0, .58))
		for g: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): g.extra_cull_margin = 3.0
	# the torch
	torch = Node3D.new(); low.add_child(torch); torch.visible = false; var y := Mat.plain(Color(.75, .52, .05), .4); var k := Mat.plain(Color(.03, .03, .03), .6); lens = Mat.glow(Color(1, 1, 1), 1.0)
	Build.tube(torch, Vector3(0, 0, .10), Vector3(0, 0, -.055), .0185, y, 16); Build.tube(torch, Vector3(0, 0, -.05), Vector3(0, 0, -.095), .029, y, 18); Build.tube(torch, Vector3(0, 0, -.088), Vector3(0, 0, -.099), .0315, k, 18); Build.tube(torch, Vector3(0, 0, .10), Vector3(0, 0, .112), .015, k, 12); Build.box(torch, Vector3(0, .020, -.01), Vector3(.012, .006, .024), k)
	var disc := CylinderMesh.new(); disc.top_radius = .026; disc.bottom_radius = .026; disc.height = .002; Build.mesh(torch, disc, Vector3(0, 0, -.1), lens).rotation.x = PI * .5
	spot = SpotLight3D.new(); torch.add_child(spot); spot.position.z = -.09; spot.spot_range = 5.0; spot.spot_angle = 24.0; spot.light_color = Color(1, .93, .78); spot.light_energy = 0.0; spill = Build.soft_light(torch, Vector3(0, .06, .12), Color(1, .93, .78), 0.0, .9)
	beam = _shader("beam", "", false); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 2:
		for j in 29: var a := j * TAU / 28.0; var r := .026 if i == 0 else 1.9; st.set_normal(Vector3(cos(a), sin(a), .26).normalized()); st.set_uv(Vector2(j / 28.0, i)); st.add_vertex(Vector3(cos(a) * r, sin(a) * r, -.1 - i * 7.0))
	for j in 28: for v in [j, j + 1, j + 29, j + 1, j + 30, j + 29]: st.add_index(v)
	var c := MeshInstance3D.new(); c.mesh = st.commit(); c.material_override = beam; torch.add_child(c)
	for o: Node in low.find_children("*", "GeometryInstance3D", true, false): (o as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
