extends Episode
## SLACK WATER. Thalassophobia, about seven minutes, sitting down.
##
## A rowing boat on a flat blue sea, and a friend on the radio who can see further than you can.
## World frame: the surface is y = 0, the bow points at -z, +x is your right. The boat stays near the origin and the sea bed slides under it.

const EYE := Vector3(0, 1.10, .55)
const START := 38.0                      # how far back over the shelf you begin
const REEL := Vector3(.60, .50, -.16)
const REST := Vector3(.655, .462, .14)   # the lead, lying on the gunwale
const EDGE := Vector3(.738, .481, -.10)    # where the line goes over
const HANG := -231.0                     # where the rope stops
const SCREW := -118.8                    # where it stops the first time
const BIG := 3.0                         # the squid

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
var wound: Node3D                        # the line that is still on it
const LINE := 130.0                      # metres of it
var _pay := 4.2                          # how fast it runs out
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
var squid_ball: MeshInstance3D           # its eye, which follows you
var whale_ball: MeshInstance3D
var beak: Array[Node3D] = []
var maw: Node3D                          # the open mouth of the last whale: the roof of it, and the jaw on its hinge
var jaw: Node3D
var gut: Node3D                          # and what is behind it
var gullet: ShaderMaterial
var slop: ShaderMaterial
var slop_mesh: MeshInstance3D
var cheeks: ShaderMaterial
var heap: Node3D
var spray: ShaderMaterial
var spray_mesh: Node3D
var radio_lamp: OmniLight3D
var squid_eye: ShaderMaterial
var arms: Array[ShaderMaterial] = []
var torch: Node3D
var light: Node3D                        # the same one, while it still lies in the boat
var _fell := -1.0                        # how long ago the sea knocked it off the bench
const BENCH := Transform3D(Vector3(.342, .226, -.912), Vector3(.0, .971, .240), Vector3(.940, -.082, .331), Vector3(.085, .3175, -.445))
static var RADIO_AT := Transform3D(Basis.from_euler(Vector3(-.12, .22, 0)), Vector3(-.12, .292, -.40))
const BOARDS := Vector3(.215, -.004, -.30)
var spot: SpotLight3D
var spill: OmniLight3D
var beam: ShaderMaterial
var glass: MeshInstance3D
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
var _gone := -1.0                        # seconds since they left
var _held := 0                           # torch: 0 nowhere, 1 sinking towards you, 2 in your hand, 3 on its cord
var _torch_at := Vector3.ZERO
var _torch_dir := Vector3.FORWARD
var _wander := Vector3.ZERO
var _flee := 0.0
var _radio_v := 0.0

func run() -> void:
	p.cam.far = 1600.0; p.cam.near = .03
	_common(); _above(); _below(); low.visible = false
	add_child(preload("res://episodes/slack_water/reef.gd").new().dress(self))
	p.wants_out.connect(func(): set_process(false))
	p.place(EYE, Vector3.FORWARD, Vector3.UP)
	p.dark(1.0); p.lids(1.0); p.pulse = 0.0; p.breathing = false; Snd.muffle(20000.0)
	await prepare()
	if from in ["", "line"]: await _calm()
	if from in ["", "line", "deep"]: await _deep()
	if from in ["", "line", "deep", "wave", "climb"]: await _swamped()
	if from in ["", "line", "deep", "wave", "climb", "under"]: await _under()
	if from in ["", "line", "deep", "wave", "climb", "under", "drag"]: await _dragged()
	if from != "gut": await _dark()
	await _inside()
	await _after()
	finished.emit()

func _exit_tree() -> void: p.cam.far = 60.0; p.cam.near = .02; Snd.duck(0.0)

## Draws everything once behind closed eyes, so nothing stutters the first time you see it.
# ================================================================ the script

func _calm() -> void:
	var s := Snd.play("sea_loop", null, SEA); s.gain = -30.0; Snd.fade(s, 0.0, 4.0); _loops["sea"] = s
	await wait(.6)
	p.tween_dark(1.0, 0.0, 3.5)
	_gulls(); _creaks()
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
	await say("w6"); tween(14.0, func(v): _rough = v, _rough, 1.0)
	await wait(2.0)

func _deep() -> void:
	if from == "deep": p.dark(0.0); _drift = 14.0; tween(30.0, func(v): _drift = v, 14.0, 0.0, Tween.TRANS_LINEAR); var s := Snd.play("sea_loop", null, SEA); _loops["sea"] = s; _gulls(); _drop(); _out = 60.0
	while _drift > 15.5: await wait(.1)
	_pay = clampf((LINE - _out) / (Snd.length("w7") + Snd.length("w8") + Snd.length("w9") + 7.0), 2.6, 7.5)      # so that the last of it goes over the side when he has finished
	await say("w7")
	await wait(3.2)
	await say("w8")
	await wait(1.6)
	await say("w9")
	await wait(2.0)
	# The reel runs out.
	_paying = false; _out = maxf(_out, LINE); Snd.stop(_loops.get("line")); Snd.play("line_end", reel, 4.0); _shove(Vector2(-.02, .22)); _taut = 1.0
	await wait(5.0)
	_tug(0, .10); await wait(2.6)
	_tug(1, .14); await wait(.55); _tug(0, .10)
	await wait(3.4)
	_tug(1, .75); Snd.play("boat_creak2", boat, 5.0); p.pulse = 72.0
	await wait(1.1)
	_mode = 3; _taut = 0.0; Snd.play("boat_creak0", boat, 0.0)                  # let go, or cut
	await wait(3.0)
	Snd.fade(_loops["sea"], -4.5, 5.0)
	tween(4.0, func(v): _shape_on = v, 0.0, 1.0)
	tween(17.0, func(v): _shape_at = v, 0.0, 1.0, Tween.TRANS_LINEAR)
	await wait(8.6)
	_shove(Vector2(.05, -.05)); Snd.play("boat_creak1", boat, 2.0); Snd.play("groan2", Vector3(0, -9, 0), 6.0, "World", 5.0, .8)
	await wait(8.0)
	_shape_on = 0.0

func _swamped() -> void:
	if from in ["wave", "climb"]: p.dark(0.0); _drift = 0.0; _mode = 3; _out = 400.0; var s := Snd.play("sea_loop", null, SEA); _loops["sea"] = s; _gulls()
	# It starts as nothing at all: a line on the horizon that was not there before, and then will not go away.
	_grown = 0.0; _wz = FAR; _wave_on = true; wave_mesh.visible = true; tween(34.0 if from != "climb" else .1, func(v): _grown = v, 0.0, 1.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	var far := Snd.play("wave_far_loop", null, -2.0); far.gain = -46.0; Snd.fade(far, -15.0, 34.0)
	tween(40.0, func(v): _rough = v, _rough, 3.6); _scatter = 1.0; Snd.play("gull2", birds[0], 9.0, "World", 5.0); Snd.play("gull1", birds[2], 8.0, "World", 5.0)
	if from == "climb": _wz = -118.0
	else: await wait(3.0); await say("w10")
	Snd.fade(_loops["sea"], -30.0, 24.0)
	while _wz < -335.0: await wait(.05)
	p.pulse = 84.0
	if from != "climb": await say("w11")
	while _wz < -190.0: await wait(.05)
	# The water under you begins to run towards it.
	tween(13.0, func(v): _drift = v, _drift, _drift - 26.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	say("w12"); Snd.fade(far, -4.0, 5.0)
	var near := Snd.play("wave_near_loop", null, 0.0); near.gain = -40.0; Snd.fade(near, -10.0, 6.0)
	tween(5.0, func(v): _gloom = v)
	while _wz < -158.0: await wait(.05)
	say("w13")
	p.pulse = 112.0
	while _wz < -54.0:
		await wait(.05); var k := smoothstep(-130.0, -54.0, _wz)
		for h in p.hands: h.buzz(.05 + .22 * k, .06)
	# It takes hold of you.
	Snd.fade(near, 3.0, 2.0); Snd.fade(far, 4.0, 2.0); p.pulse = 134.0; spray_mesh.visible = true; tween(3.0, func(v): _wet = v); tween(2.2, func(v): _stand = v); tween(4.6, func(v): _broach = v, 0.0, .62, Tween.TRANS_QUAD, Tween.EASE_IN)
	var n := 0; var next := _now + .25
	while _wz < -19.0:
		var k := smoothstep(-50.0, -19.0, _wz)
		for h in p.hands: h.buzz(.25 + .55 * k, .05)
		if _now > next: _slam(n, .55 + .45 * k); n += 1; next = _now + [.62, .85, .50, .72, .44, .66][n % 6]
		await wait(.02)
	# It will not let you climb it. It takes the boat up the wall of itself, faster and faster, until the wall leans back over you.
	Snd.play("hull_crack", boat, 5.0, "World", 1.5); var t := 0.0; next = _now + .1
	while t < 1.9:
		t += get_process_delta_time(); _lift = pow(minf(t / 1.9, 1.0), 1.55); _rattle = .5 + .5 * _lift
		for h in p.hands: h.buzz(.6 + .4 * absf(sin(t * 19.0)), .05)
		if _now > next: _slam(n, .8); n += 1; next = _now + [.44, .36, .52][n % 3]
		await get_tree().process_frame
	# The top of it, upside down. Everything lets go of you for a moment.
	_going = 1.0; _rattle = 0.0; Snd.fade(near, -12.0, .2); Snd.fade(far, -12.0, .2); Snd.play("breath_sharp", null, 2.0, "Body"); t = 0.0
	while _over < 1.0 and t < 3.0:
		var was := t; t += get_process_delta_time()
		if was < .55 and t >= .55: Snd.fade(near, 6.0, .6); Snd.fade(far, 4.0, .6); Snd.play("wave_slam", null, 1.0, "Body"); Snd.play("boat_creak2", boat, 6.0, "World", 2.0, .7)
		if t > .55:
			for h in p.hands: h.buzz(minf(.2 + .5 * (t - .55), 1.0), .05)
		await get_tree().process_frame
	Snd.play("wave_crash", null, 4.0, "Body"); Snd.play("slam0", null, 5.0, "Body"); Snd.play("hull_crack", null, 2.0, "Body", 1.0, .8); Snd.fade(near, -50.0, .8, true); Snd.fade(far, -50.0, 1.5, true); Snd.fade(_loops["sea"], -60.0, .4, true)
	for h in p.hands: h.buzz(1.0, .9)
	tween(.08, func(v): p.glare(v, Color(.70, .86, .88)), 0.0, 1.0, Tween.TRANS_LINEAR)
	await wait(.14)

## The bottom of the boat comes down on the water. It goes through your seat, and some of it comes over the side.
func _slam(i: int, k: float) -> void:
	if _fell < 0.0: _fell = 0.0
	Snd.play("slam%d" % (i % 3), boat.global_transform * Vector3(0, -.1, -1.0), 2.0 + 4.0 * k, "World", 1.6, randf_range(.88, 1.08)); Snd.play("boat_creak%d" % (i % 3), boat, 3.0 + 4.0 * k, "World", 1.5, randf_range(.7, 1.0))
	var side := 1.0 if i % 2 == 0 else -1.0; _bump_v -= 1.9 * k; _tilt_v += Vector2(1.3 if i % 3 else -.9, side * 1.9) * k; _splash = maxf(_splash, k); _comes_over(side, k)
	for h in p.hands: h.buzz(1.0, .16)
	if i % 2 == 1: Snd.play("breath_sharp", null, -5.0, "Body"); tween(.30, func(v): p.glare(v, Color(.62, .80, .84)), .14 * k, 0.0)

const FAR := -1280.0
var _grown := 1.0                        # how much of the wave there is yet
var _wet := 0.0
var _splash := 0.0
var bilge: ShaderMaterial                # what has come in, and what is coming in
var bilge_mesh: MeshInstance3D
var pours: Array[ShaderMaterial] = []
var pour_meshes: Array[MeshInstance3D] = []
var _ages := [9.0, 9.0, 9.0]
var _poured := 0
var _bilge := -.20                       # how high it stands
var _lies := Vector2.ZERO
var _lies_v := Vector2.ZERO
var _ran := Vector2.ZERO
var _chop := 0.0
var _day := 1.0
var _broach := 0.0                       # turned sideways to it
var _along := 0.0                        # how far up the face the boat is, 0 at its foot
var _along_0 := -1.0
var _lift := 0.0                         # 1 when it has carried you up to its lip
var _rattle := 0.0
var _going := 0.0
var _over_w := 0.0
var _over := 0.0                         # 0 on the face, 1 upside down in the sea below it
var _over_t := 0.0
var _over_at := Vector3.ZERO
var _bump := 0.0                         # up and down, on a hard spring
var _bump_v := 0.0

func _under() -> void:
	_go_under(); spray_mesh.visible = false
	if from == "under": p.dark(0.0)
	# Over and over, in white water, and you are not the only thing in it.
	_upright = p.global_basis; _spun = 0.0; _hurl = 0.0; p.pulse = 140.0; body.kick = 2.2
	tween(3.2, func(v): _hurl = v, 0.0, 1.0, Tween.TRANS_LINEAR)
	create_tween().tween_method(_spin, 0.0, TAU * 2.0, 4.6).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_white(); _blows()
	Snd.play("bubbles0", null, 2.0, "Body")
	tween(6.5, func(v): fizz.set_shader_parameter("amount", v), 1.0, .05)
	tween(9.0, func(v): under.set_shader_parameter("churn", v), 1.0, .25)
	_wander = Vector3(1.0, -1.15, .8)
	await wait(2.4)
	tween(4.0, func(v): _wander = v, _wander, Vector3(0, -.05, 0)); tween(4.0, func(v): body.kick = v, 2.2, 1.0)
	await wait(1.4)
	# It drops out of the boat, and comes down to you turning over.
	radio.global_position = capsized.global_position + Vector3(0, -.10, .2); radio.visible = true; _radio_v = 0.0
	var out_of := radio.global_position; tween(3.6, func(k): radio.global_position = out_of.lerp(p.eye() + Vector3(.30, 1.15, -.62), k) + Vector3(sin(k * 7.0), 0, cos(k * 6.0) - 1.0) * .16 * (1.0 - k); radio.rotate_object_local(Vector3(.3, .2, 1).normalized(), .035 * (1.0 - .7 * k)), 0.0, 1.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	await wait(2.2); p.pulse = 104.0
	Snd.play("bubbles1", null, -7.0, "Body")
	await wait(1.4)
	# His voice comes down past you.
	_radio_v = .34
	var v := Snd.play("w14", radio, 6.0, "World", .8)
	await wait(3.8)
	tween(6.0, func(k): _radio_v = k, .34, 1.9)
	await wait(5.2)
	Snd.fade(v, -26.0, 3.0)
	# And then the anchor: out of the bow, up there, and past you.
	var early := clampf((-.25 - p.eye().y - 2.4) / 4.6, 0.0, 1.5)
	await wait(1.6 - early); _roped = 1; _anchor_y = p.eye().y + 2.4 + 4.6 * early; anchor.visible = true; rope_mesh.visible = true
	await wait(early)
	var r := Snd.play("rope_loop", p.eye() + Vector3(.35, -.2, -.6), 2.0, "World", .8); Snd.play("groan1", Vector3(1, 0, -3), -6.0, "World", 3.0, 1.3)
	await wait(3.1)
	Snd.stop(r)
	_roped = 2; _rope_was = _rope_is.duplicate(); _anchor_was = anchor.global_position; tween(.38, func(k): _caught = k); loops.visible = true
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
	if from in ["dark", "eye", "whales", "flee"]: _go_under(); p.dark(0.0); _roped = 2; loops.visible = true; anchor.visible = true; rope_mesh.visible = true; body.pull = .8; fizz.set_shader_parameter("amount", .02)
	var e := p.eye(); p.slide_by(Vector3(0, HANG - e.y, 0)); _anchor_y = HANG - 13.0
	tween(3.0, func(v): body.pull = v, body.pull, .35)
	p.pulse = 78.0; Snd.fade(_loops["under"], -8.0, 4.0)
	for w in whales: w.visible = true
	if from == "flee": _held = 3; torch.visible = true; _power = 5.0; whale_eye.set_shader_parameter("lid", .22); await wait(2.0); await _they_go()
	elif from != "eye":
		if from == "whales": _held = 3; torch.visible = true; _power = 5.0
		else: await wait(5.0)
		Snd.play("bubbles2", null, -10.0, "Body")
		# A light, a long way up.
		_held = 1; torch.visible = true; _torch_at = p.eye() + Vector3(.16, 11.0, -.62); _power = 5.0
		if from == "whales": _held = 3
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
		await _they_go()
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
	# It is right there, and it is looking at you.
	_bring_squid()
	await wait(.35)
	Snd.play("torch_flick", torch, -4.0, "World", .5, 1.2); _power = 2.4; await wait(.07); _power = 0.0; await wait(.16); _power = 4.6
	p.pulse = 0.0                                       # your heart just stops
	Snd.play("groan2", squid.global_position, -4.0, "World", 2.0, .7)
	await wait(.55)
	tween(.9, func(v): squid_eye.set_shader_parameter("pupil", v), .70, .30)
	await wait(2.6)
	tween(.16, func(v): squid_eye.set_shader_parameter("lid", v)); await wait(.24); tween(.30, func(v): squid_eye.set_shader_parameter("lid", v), 1.0, 0.0); await wait(.5)
	p.pulse = 128.0; tween(.5, func(v): squid_eye.set_shader_parameter("pupil", v), .30, .66)
	await wait(1.0)
	# The light goes. Every time it comes back, more of it is facing you.
	await _flicker([.09, .05, .30], 0.0)
	await wait(.5)
	_face_you(5.4); Snd.play("arm_touch", squid.global_position, 2.0, "World", 2.0); _reach = 0.0
	await wait(.35)
	Snd.play("torch_flick", torch, -2.0, "World", .5, 1.1); _power = 4.8
	await wait(1.15)
	await _flicker([.06, .04, .10], 0.0)
	await wait(.55)
	_near = 3.55; _reach = .45
	Snd.play("torch_flick", torch, -2.0, "World", .5, .9); _power = 4.8
	tween(2.6, func(v): _reach = v, .45, 1.0); tween(3.2, func(v): _near = v, 3.55, 2.72)
	for k in 3:
		tween(.34, func(v): _bite = v, _bite, 1.0); await wait(.42); tween(.09, func(v): _bite = v, 1.0, .10); Snd.play("beak_snap", beak[0], 4.0, "World", 1.0, 1.0 - .07 * k)
		for h in p.hands: h.buzz(.35, .04)
		await wait(.34 - .06 * k)
	Snd.play("arm_touch", body.ankle + Vector3(0, .5, 0), 6.0, "World", .8); _pulled(.12)
	for h in p.hands: h.buzz(.6, .7)
	tween(1.1, func(v): _near = v, 2.72, 2.42); tween(.9, func(v): _bite = v, _bite, 1.35)
	await wait(1.0)
	# Then something hits both of you with a sound.
	Snd.play("whale_bang", null, 5.0, "Body"); p.glare(.22, Color(.5, .6, .65)); tween(.5, func(v): p.glare(v, Color(.5, .6, .65)), .22, 0.0)
	for h in p.hands: h.buzz(1.0, .5)
	# It lets go of you and runs. It is not quick enough.
	tween(.22, func(v): _reach = v, 1.0, -.25); tween(1.0, func(v): _near = v, 2.42, 4.6, Tween.TRANS_QUAD); tween(.4, func(v): _bite = v, _bite, .1); create_tween().tween_method(func(v): _sink = v, 0.0, 1.0, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(1.25)
	Snd.play("whale_rise", p.eye() + Vector3(0, -9, 0), 6.0, "World", 6.0); _open_maw(); _power = 3.6; tween(1.6, func(v): _near = v, 4.6, 2.0)
	tween(1.7, func(v): _rise = v, 0.0, 1.0, Tween.TRANS_QUAD)
	for k in 16:
		for h in p.hands: h.buzz(.2 + .05 * k, .11)
		await wait(.1)
	tween(.30, func(v): _shut = v)
	await wait(.20)
	Snd.play("jaw_shut", null, 5.0, "Body")
	for h in p.hands: h.buzz(1.0, .9)
	await wait(.10)
	_power = 0.0; p.pulse = 0.0; Snd.fade(_loops["under"], -60.0, .6, true)
	await wait(.7)

## Down, in the light you have left. And then no light.
func _they_go() -> void:
	# Every one of them goes, all at once, and not because of you.
	Snd.play("whale_go", null, 1.0); Snd.play("bubbles0", null, -6.0, "Body"); tween(1.0, func(v): whale_eye.set_shader_parameter("lid", v), .22, .0)
	_gone = 0.0; tween(8.0, func(v): _flee = v, 0.0, 1.0, Tween.TRANS_LINEAR)
	_shoved = .55; p.pulse = 108.0
	await wait(6.4)
	_shoved = 1.6; Snd.play("whale_go", null, 4.0, "Body", 1.0, .7)          # and the tail goes over you
	for h in p.hands: h.buzz(.8, .8)
	await wait(7.0)
	for w in whales: w.visible = false
	Snd.fade(_loops["under"], -20.0, 3.0)
	await wait(2.0)

func _inside() -> void:
	if from == "gut": _go_under(); p.dark(0.0); var e := p.eye(); p.slide_by(Vector3(0, HANG - e.y, 0)); _held = 3; torch.visible = true; Snd.fade(_loops["under"], -60.0, .1, true)
	for n in low.get_children(): (n as Node3D).visible = false
	for w in whales: w.visible = false
	_roped = 0; loops.visible = false; rope_mesh.visible = false; anchor.visible = false; squid.visible = false; maw.visible = false; torch.visible = true; gut.visible = true; heap.visible = true; body.pull = 0.0; body.kick = .25; _tilted = 0.0
	Snd.muffle(2600.0); _wander = Vector3.ZERO; _fall = 0.0; _in_gut = true; _down = 0.0; _home = p.eye(); _gut(0.0)
	var g := Snd.play("gullet_loop", null, 0.0, "Body"); g.gain = -30.0; Snd.fade(g, 0.0, .6)
	Snd.play("gulp", null, 3.0, "Body"); p.pulse = 124.0
	create_tween().tween_method(func(v): _down = v, 0.0, 19.35, 8.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await wait(.5)
	Snd.play("torch_flick", torch, 0.0, "World", .5); _power = 3.0; await wait(.08); _power = 0.0; await wait(.14); _power = 4.4
	for k in 4:
		await wait(1.25); Snd.play("gulp", p.eye() + Vector3(0, .6, 0), 0.0 + k, "World", .6, .82 + .06 * k); for h in p.hands: h.buzz(.6, .22)
		if k == 1: await _flicker([.05, .05], 4.4)
	while _down < 17.4: await wait(.02)
	Snd.play("gut_splash", null, 2.0, "Body"); Snd.fade(g, -16.0, 2.0); tween(.4, func(v): _slosh = v); for h in p.hands: h.buzz(.7, .3)
	while _down < 19.3: await wait(.03)
	tween(6.0, func(v): _slosh = v, 1.0, .15)
	var l := Snd.play("gut_loop", null, -2.0); l.gain = -30.0; Snd.fade(l, -2.0, 1.5); _beats()
	await wait(3.6)
	await _flicker([.08, .30, .05, .12], 1.6)
	await wait(1.1)
	await _flicker([.06, .10, .05], 0.0)
	Snd.play("torch_flick", torch, -4.0, "World", .5, .7); lens.albedo_color = Color(.05, .05, .05); p.pulse = 96.0
	await wait(2.4)
	# The radio went down before you did.
	Snd.play("radio_wake", radio, 0.0, "World", .8); tween(.25, func(v): _lamp = v, 0.0, .5); Snd.muffle(6500.0)
	await wait(.9)
	await _call("w15")
	await wait(.8)
	await _call("w16")
	await wait(1.7)
	Snd.fade(l, -9.0, .6); await _call("w17", 13.0); Snd.fade(l, -2.0, 1.2)
	# It is going up for air.
	var up := Snd.play("whale_rise", null, 2.0, "Body", 1.0, .8); up.gain = -24.0; Snd.fade(up, 0.0, 2.5); tween(6.0, func(v): _tilted = v); tween(3.0, func(v): _slosh = v, _slosh, 1.0); tween(5.0, func(v): _heave = v)
	_rumble(); p.pulse = 130.0
	await wait(1.1)
	await _call("w18", 10.0)
	_in_gut = false
	Snd.play("breach", null, 5.0, "Body"); Snd.play("radio_die", radio, 4.0, "World", .8); Snd.fade(l, -60.0, .3, true); Snd.fade(g, -60.0, .3, true)
	for h in p.hands: h.buzz(1.0, 1.0)
	_lamp = 0.0; p.dark(1.0); p.pulse = 0.0
	await wait(4.6)

func _after() -> void:
	set_process(false); low.visible = false; body.visible = false; radio.visible = false; gut.visible = false; Snd.muffle(20000.0)
	var s := Snd.play("sea_loop", null, -8.0); s.gain = -30.0; Snd.fade(s, 0.0, 3.0)
	await wait(5.2)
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
var _rough := 2.1
var _stand := 0.0                        # how much of the tilt of the wave you feel
var _upright := Basis.IDENTITY
var _spun := 0.0
var _hurl := 1.0
var _near := 5.4                         # how far off the middle of the squid is, once it faces you
var _facing := false
var _sink := 0.0
var _flat_to := Vector3.FORWARD          # which way it came from
var _bite := 0.1
var _rise := 0.0
var _shut := 0.0
var _maw_at := Vector3.ZERO
var _in_gut := false
var _off := Vector3.ZERO
var _home := Vector3.ZERO                # where your head was when it swallowed you
var _down := 0.0                         # how far down the throat you are
var _slosh := 0.3
var _heave := 0.0
var _tilted := 0.0
var _lamp := 0.0
var _radio_mat: StandardMaterial3D
var _heaped: Array[ShaderMaterial] = []
var _up := [0.0, 0.0]

const SEA := -8.5                        # how loud the water is on a quiet day: under his voice, not over it
func say(id: String) -> void:
	if top.visible and not _wave_on:         # and it steps back a little further whenever he speaks
		Snd.play(id, radio, 7.0 if not _has.has("radio") else 1.0, "Radio", 1.0); tween(.35, _duck, _ducked, -3.0); await wait(Snd.length(id) + .05); tween(.9, _duck, _ducked, 0.0)
	else: Snd.play(id, radio, 3.0, "World", 1.0); await wait(Snd.length(id) + .05)
var _ducked := 0.0
func _duck(db: float) -> void: _ducked = db; Snd.duck(db)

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

func _creaks() -> void:
	while is_inside_tree() and top.visible and not _wave_on:
		await wait(randf_range(3.0, 7.0))
		if top.visible and not _wave_on: Snd.play("boat_creak%d" % (randi() % 3), boat, -9.0, "World", 1.0, randf_range(.9, 1.2))

## Turns you over, round the place where your eyes are.
func _spin(a: float) -> void:
	if not low.visible: return
	var e := p.eye(); var axis := Vector3(1, .12, .34).normalized(); p.global_basis = Basis(axis, a) * _upright if a < TAU * 2.0 - .0005 else _upright
	p.slide_by(e - p.eye()); body.lean = Basis(axis, a) if a < TAU * 2.0 - .0005 else Basis.IDENTITY; _spun = a

## White water: you see something through it now and then.
func _white() -> void:
	var t := 0.0
	while t < 3.4: p.glare(clampf(1.0 - (t - .15) * 4.0, .22 * (1.0 - t / 3.4) * (1.0 + sin(t * 17.0) * sin(t * 7.3 + 1.0)), 1.0), Color(.40, .64, .68)); under.set_shader_parameter("white", (1.0 - t / 3.4) * (.85 + .30 * sin(t * 5.0))); await get_tree().process_frame; t += get_process_delta_time()
	p.glare(0.0); under.set_shader_parameter("white", 0.0)

func _blows() -> void:
	for q: Vector2 in [Vector2(.35, 1.0), Vector2(.75, .8), Vector2(.8, .9), Vector2(.95, .5)]:
		var k: float = q.y; await wait(q.x); Snd.play("taken", null, -1.0 - 6.0 * (1.0 - k), "Body", 1.0, randf_range(.9, 1.25)); Snd.play("boat_creak%d" % (randi() % 3), p.eye() + Vector3(randf_range(-1, 1), .5, -1), 6.0, "World", 1.5, .7)
		for h in p.hands: h.buzz(k, .3)
		var d: Vector3 = Vector3(randf_range(-1, 1), randf_range(-.6, .2), randf_range(-.5, 1)) * .22 * k; var was := [Vector3.ZERO]; create_tween().tween_method(func(v: Vector3): p.slide_by(v - was[0]); was[0] = v, Vector3.ZERO, d, .16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _flicker(gaps: Array, then: float) -> void:
	Snd.play("torch_flick", torch, 2.0, "World", .5)
	for k: float in gaps: _power = 0.0; await wait(k); _power = 4.0; await wait(k * .7)
	_power = then

## Its arms open round you, with the mouth in the middle.
func _face_you(far: float) -> void:
	var g := squid.global_position - p.eye(); g = -p.cam.global_basis.z; _flat_to = Vector3(g.x, 0, g.z).normalized(); _near = far; _mark(); _facing = true

func _open_maw() -> void:
	_maw_at = p.eye(); maw.visible = true; _rise = 0.0; _shut = 0.0; whales[0].visible = true

func _call(id: String, loud := 7.0) -> void:
	var v := Snd.play(id, radio, loud, "World", 1.0); var end := Snd.length(id) + .05; var t := 0.0
	while t < end: _lamp = .42 + .30 * absf(sin(t * 9.0) * sin(t * 23.0 + 1.0)); await get_tree().process_frame; t += get_process_delta_time()
	_lamp = .40; if v == null: return

func _beats() -> void:                       # its heart, not yours
	while _in_gut:
		Snd.play("heart", null, 6.0, "Body", 1.0, .42)
		for h in p.hands: h.buzz(.35, .10)
		tween(.28, func(v): _heave = maxf(_heave, 0.0) * .9 + v * .10, 1.0, 0.0)
		await wait(2.7 - 1.3 * _tilted)

func _rumble() -> void:
	while _in_gut:
		for h in p.hands: h.buzz(.15 + .55 * _tilted, .06)
		await wait(.05)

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

## What lies on the bench in front of you: his radio, and the torch. Take either in either hand, hold it to your ear if you like; let go and it goes back.
var _has := {}
func _on_bench(dt: float) -> void:
	for q: Array in [[radio, "radio", RADIO_AT, Vector3(0, .07, -.016)], [light, "torch", BENCH, Vector3(0, 0, .03)]]:
		var n: Node3D = q[0]; var k: String = q[1]
		if _has.has(k):
			var h: Hand = _has[k]
			if h.seen and h.holding() and _going == 0.0: Grasp.settle(n, h.carry() * Grasp.hold(k, h.left), dt); continue
			_has.erase(k); h.clasp = PackedVector3Array(); Snd.play("tug0", n, -16.0, "World", .5, 1.3)
		n.transform = n.transform.orthonormalized().interpolate_with(q[2], 1.0 - exp(-dt * 9.0))
		if _lift > 0.0: continue
		for h in p.hands:
			if h.seen and h.holding() and h != _hold and not h in _has.values() and h.palm().distance_to(n.global_transform * (q[3] as Vector3)) < .12: _has[k] = h; Grasp.taken(n, h, k); h.buzz(.4, .05); Snd.play("tug0", n, -14.0, "World", .5, 1.5); break

# ---- the boat is solid, and so are you
var _solid := Solid.new()
var _to_boat := Transform3D.IDENTITY
var _over_side := {}                     # which hand hangs outside the rim
var _bones: Array = []                   # your thighs and shins in the boat's own space: from, to, how thick
func _firm() -> void:
	_solid.block(Vector3(-.62, .10, -.585), Vector3(.62, .293, -.315)); _solid.block(Vector3(-.62, .10, .485), Vector3(.62, .298, .755)); _solid.block(REEL - Vector3(.066, .085, .070), REEL + Vector3(.066, .070, .070))
	for h in p.hands: h.walls = _in_boat.bind(h)
func _feel_boat() -> void:
	_to_boat = boat.global_transform.affine_inverse(); _bones.clear()
	for i in 2: var t := _to_boat * body.global_transform * body._thigh[i].transform; var s := _to_boat * body.global_transform * body._shin[i].transform; _bones.append([t.origin, t * Vector3(0, 0, -.425), .080, .066]); _bones.append([s.origin, s * Vector3(0, -.40, 0), .066, .052])
	for h in p.hands:
		var c := _to_boat * h.real[0]; var u := (1.75 - c.z) / 3.7
		if u < 0.0 or u > 1.0 or c.y > _rim(u) + .02: _over_side[h] = absf(c.x) > _wide(u) - .01
func _rim(u: float) -> float: return .40 + .24 * pow(u, 2.5) + .07 * pow(1.0 - u, 3.0)
func _wide(u: float) -> float: var a := clampf((.42 - u) / .42, 0.0, 1.0); var b := clampf((u - .42) / .58, 0.0, 1.0); return .70 * (1.0 - .28 * a * a) * (1.0 - pow(b, 2.6)) + .012
func _in_boat(q: Vector3, near: float, h: Hand) -> Vector3:
	if not top.visible or _going > 0.0: return Vector3.ZERO
	var was := _to_boat * q; var b := was
	if b.y > .66 + near: return Vector3.ZERO
	var u := (1.75 - b.z) / 3.7
	if u > .02 and u < .98:
		var rim := _rim(u); var wide := _wide(u); var x := absf(b.x); var up := rim + .0265 + near - b.y
		if up > 0.0:
			var over := 0.0
			if _over_side.get(h, false): over = maxf(wide + .030 + near - x, 0.0)
			else:
				var bot := -.16 + .50 * pow(clampf((u - .78) / .22, 0.0, 1.0), 2.0); var c := clampf(1.0 - (b.y - bot) / (rim - bot), 0.0, 1.0); var side := wide - .042 if b.y > rim - .045 else wide * pow(maxf(1.0 - c * c, 0.0), .40) - .030; over = minf(side - near - x, 0.0)
				b.y = maxf(b.y, maxf(-.042, bot + .02) + near)
			if over != 0.0:
				if up < absf(over): b.y += up
				else: b.x += signf(b.x) * over
	b += _solid.out(b, near)
	for o: Array in [[Vector3(-.40, .3185, 1.44), Vector3(-.312, .3125, -1.12), .0205, .0205], [Vector3(.37, .3185, 1.44), Vector3(.2886, .3125, -1.12), .0205, .0205]] + _bones:
		var a: Vector3 = o[0]; var ab: Vector3 = (o[1] as Vector3) - a; var t := clampf((b - a).dot(ab) / ab.length_squared(), 0.0, 1.0); var d := b - a - ab * t; var l := d.length(); var r := lerpf(o[2], o[3], t) + near
		if l < r: b += d * ((r - l) / maxf(l, .001)) if l > .004 else Vector3(0, r, 0)
	return boat.global_basis * (b - was)

func _drop() -> void:
	if _hold != null: _hold.clasp = PackedVector3Array()
	_mode = 2; _hold = null; Snd.play("plop", Vector3(.82, 0, -.05), 2.0); _paying = true
	var l := Snd.play("line_loop", reel, -5.0); _loops["line"] = l

func _go_under() -> void:
	top.visible = false; low.visible = true; _wave_on = false; line_mesh.visible = false; body.boat = null; boat.visible = false
	env.ambient_light_energy = 1.0; env.tonemap_exposure = 1.9
	sun.light_color = Color(.66, .94, 1.0); sun.shadow_enabled = false
	for h: Hand in _has.values(): h.clasp = PackedVector3Array()
	_has.clear(); p.place(Vector3(0, -3.0, 0), Vector3.FORWARD, Vector3.UP); _mark(); radio.reparent(low); radio.visible = false
	Snd.muffle(1500.0); _loops["under"] = Snd.play("under_loop", null, 0.0)

func _bring_squid() -> void:
	# It is wherever you are looking, as long as that is not straight up.
	var d := _torch_dir; var g := -p.cam.global_basis.z; d = (d + g).normalized(); var flat := Vector3(d.x, 0, d.z).normalized(); var down := clampf(asin(d.y), -.80, -.08)
	d = flat * cos(down) + Vector3.UP * sin(down); var at := p.eye() + d * 2.35; var x := -d; var z := (Vector3.UP * .75 + flat.cross(Vector3.UP) * .45); z = (z - x * z.dot(x)).normalized()
	var b := Basis(x, z.cross(x), z).scaled(Vector3.ONE * BIG); squid.global_transform = Transform3D(b, at - b * Vector3(.255, .02, 0)); squid.visible = true; _flat_to = flat; _facing = false

# ================================================================ every frame

func _process(dt: float) -> void:
	_now += dt
	for m in _timed: m.set_shader_parameter("now", _now)
	if top.visible: _on_top(dt)
	if low.visible: _in_deep(dt)

func _swell(at: Vector2) -> float: return .045 * sin(at.x * .32 + at.y * .21 + _now * .9) + .035 * sin(at.y * .46 - at.x * .17 + _now * 1.17) + .012 * sin(at.x * 1.1 - at.y * .7 + _now * 1.9) + _rough * (.105 * sin(at.y * .23 - at.x * .05 + _now * .80) + .060 * sin(at.x * .19 + at.y * .30 + _now * 1.02) + .034 * sin(at.x * .55 - at.y * .47 + _now * 1.55))

## Height and slope of the face of the wave, that far in front of its crest. Same curve as wave.gdshader.
func _face(ahead: float) -> Vector2:
	if ahead > 47.0: return Vector2.ZERO
	var lo := 0.0; var hi := .56
	for _i in 14:
		var m := (lo + hi) * .5
		if _ridge(m).x > ahead: lo = m
		else: hi = m
	var q := _ridge(lo); _along = lo; return Vector2(maxf(q.y, 0.0), q.z)

## A point of the face, from its foot (0) to its lip (1): how far in front of the crest, how high, and how steep. Past the upright it leans over you.
func _ridge(q: float) -> Vector3:
	var hh := 26.0 * _grown * (1.0 + .045 * sin(_now * .25)); var k: float = _curl() * .976
	var a := Vector2(48, -.5); var b := Vector2(14.4, 0); var c := Vector2(lerpf(2, -9, k), hh * .55); var e := Vector2(lerpf(-1, 9, k), hh * lerpf(1.0, .84, k))
	var at := a.bezier_interpolate(b, c, e, q); var d := a.bezier_derivative(b, c, e, q); return Vector3(at.x, at.y, atan2(d.y, -d.x))

## Some of it comes in over that side, and stays.
func _comes_over(side: float, k: float) -> void:
	if _lift > .35: return
	_poured = (_poured + 1) % 3; var m := pours[_poured]; m.set_shader_parameter("side", side); m.set_shader_parameter("from", randf_range(.30, .66)); m.set_shader_parameter("reach", randf_range(.17, .26)); m.set_shader_parameter("hard", k); _ages[_poured] = 0.0
	Snd.play("gut_splash", boat.global_transform * Vector3(side * .5, .3, -.3), 1.0 + 3.0 * k, "World", 1.2, randf_range(1.05, 1.3)); create_tween().tween_property(self, "_bilge", minf(_bilge + (.045 if _bilge > -.11 else .085) * k, .17), .55).set_delay(.35); create_tween().tween_property(self, "_chop", 1.0, .3).set_delay(.3)
## The first sea over the side takes the torch off the bench. After that it lies on the boards, or floats, as it says on it.
func _light_moves(dt: float) -> void:
	if _fell < 0.0: return
	var was := _fell; _fell += dt; var u := clampf(_fell / .62, 0.0, 1.0); var a := Quaternion(BENCH.basis.orthonormalized()); var b := Quaternion(Basis.looking_at(Vector3(.45, 0, -.89).normalized(), Vector3.UP) * Basis(Vector3.BACK, 1.9)); var wet := maxf(_bilge + .012 - BOARDS.y, 0.0) if _going == 0.0 else 0.0
	var at := BENCH.origin.lerp(BOARDS, u); at.y = lerpf(BENCH.origin.y, BOARDS.y, u * u) + .05 * sin(u * PI); var afloat := smoothstep(.0, .05, wet) * u
	at += Vector3(sin(_now * 1.3) * .035, wet + .006 * sin(_now * 3.1), sin(_now * .9 + 1.0) * .03) * afloat; light.transform = Transform3D(Basis(a.slerp(b, u)) * Basis(Vector3.BACK, -TAU * u * (1.0 - u) * 2.0 + .25 * sin(_now * 1.7) * afloat), at)
	if was < .60 and _fell >= .60: Snd.play("knock2", light, -5.0, "World", .6, 1.25)
	elif was < .82 and _fell >= .82: Snd.play("knock4", light, -13.0, "World", .6, 1.4)

func _bilge_moves(dt: float) -> void:
	_light_moves(dt)
	for i in 3: _ages[i] += dt; pour_meshes[i].visible = _ages[i] < 1.25; if pour_meshes[i].visible: pours[i].set_shader_parameter("age", _ages[i]); pours[i].set_shader_parameter("level", _bilge); pours[i].set_shader_parameter("day", _day)
	if _going > 0.0: _bilge = move_toward(_bilge, -.20, dt * .45)      # and out of it again when the boat goes over
	bilge_mesh.visible = _bilge > -.17; if not bilge_mesh.visible: return
	var up := boat.global_basis.inverse() * Vector3.UP; var to := Vector2(-up.x, -up.z * .45) / maxf(up.y, .35); to = to.clamp(Vector2(-.26, -.14), Vector2(.26, .14))
	for _i in 2: var q := minf(dt, .1) * .5; _lies_v += ((to - _lies) * 34.0 - _lies_v * 2.4) * q; _lies += _lies_v * q
	_ran += _lies * dt * -1.6; _chop = maxf(_chop - dt * .55, .22); var m := bilge; m.set_shader_parameter("level", _bilge); m.set_shader_parameter("tip", _lies); m.set_shader_parameter("chop", _chop); m.set_shader_parameter("ran", _ran); m.set_shader_parameter("day", _day)
func _make_bilge() -> void:
	bilge = _shader("bilge"); bilge_mesh = _sheet(bilge, 44, 14, true)
	for i in 3: var m := _shader("pour", "", false); pours.append(m); pour_meshes.append(_sheet(m, 72, 22, false))
func _sheet(m: ShaderMaterial, nx: int, ny: int, both: bool) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in nx + 1: for k in ny + 1: var v := k / float(ny); st.set_uv(Vector2(i / float(nx), v * 2.0 - 1.0 if both else v)); st.add_vertex(Vector3(i, k, 0))
	for i in nx: for k in ny: var a := i * (ny + 1) + k; for q: int in [a, a + 1, a + ny + 1, a + 1, a + ny + 2, a + ny + 1]: st.add_index(q)
	var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = m; o.custom_aabb = AABB(Vector3(-1.5, -.5, -2.2), Vector3(3, 2.5, 4.4)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.visible = false; boat.add_child(o); return o
func _curl() -> float: return smoothstep(-120.0, -14.0, _wz)

func _on_top(dt: float) -> void:
	_day = lerpf(1.0, .84, smoothstep(-100.0, -50.0, _wz)) if _wave_on else 1.0
	var drift := Vector2(0, _drift); var h := _swell(drift); var ride := 0.0; var climb := 0.0
	if _wave_on:
		# From the horizon it comes on fast. Under you it seems to take its time.
		_wz += dt * (lerpf(15.5, 36.0, smoothstep(-180.0, -900.0, _wz)) if _wz < -58.0 else lerpf(15.5, 7.6, smoothstep(-58.0, -36.0, _wz)))
		var f := _face(-_wz - 1.7); ride = f.x; climb = minf(f.y, .95 + .25 * _stand)
		wave.set_shader_parameter("wz", _wz); wave.set_shader_parameter("h", 26.0 * _grown); wave.set_shader_parameter("curl", _curl()); wave.set_shader_parameter("hull", 1.0 if _wz > -90.0 and _over_t < .12 else 0.0); ocean.set_shader_parameter("wave_z", _wz); ocean.set_shader_parameter("wave_h", 25.0 * _grown)
		sun.light_energy = 2.1 * (1.0 - .60 * smoothstep(-100.0, -50.0, _wz)); env.ambient_light_energy = 1.0 + .40 * smoothstep(-110.0, -45.0, _wz)
	# the boat: a damped spring in roll and pitch, on the swell
	var sx := (_swell(drift + Vector2(.6, 0)) - _swell(drift - Vector2(.6, 0))) / 1.2; var sz := (_swell(drift + Vector2(0, -1.4)) - _swell(drift + Vector2(0, 1.4))) / 2.8
	var lean := clampf((p.eye().x - boat.position.x) * .10, -.05, .05)
	for _i in 4: var q := minf(dt, .2) * .25; _tilt_v += ((Vector2(sz * .9, -sx * .9 + lean) - _tilt) * 26.0 - _tilt_v * 2.6) * q; _tilt += _tilt_v * q; _bump_v += (-_bump * 150.0 - _bump_v * 9.0) * q; _bump += _bump_v * q
	var place := Vector3(0, h + ride + _bump, 0); var flip := 0.0
	var before := place
	if _lift > 0.0:                                                                 # up the wall, and past the upright
		if _along_0 < 0.0: _along_0 = _along
		var w := _ridge(lerpf(_along_0, .93, _lift)); climb = lerpf(climb, w.z, minf(_lift * 6.0, 1.0)); place = Vector3(0, maxf(w.y, 0.0) + _bump + h * (1.0 - _lift), _wz + 1.7 + w.x) + Vector3(sin(_now * 61.0), sin(_now * 47.0), 0) * .012 * _rattle; place = before.lerp(place, smoothstep(0.0, .14, _lift))
	if _going > 0.0:                                                                # and off it, upside down
		if _over_t == 0.0: _over_at = place; _over_w = climb
		_over_t += dt; place = _over_at + Vector3(.6 * _over_t, .9 * _over_t - 5.2 * _over_t * _over_t, 10.5 * _over_t); climb = _over_w; flip = .75 * _over_t + .20 * sin(_over_t * 6.0); _over = clampf((_over_at.y - place.y) / maxf(_over_at.y - 1.9, 1.0), 0.0, 1.0); _tilt_v.y += dt * 2.2
	var yaw := Basis(Vector3.UP, _broach); boat.transform = Transform3D(Basis(Vector3.RIGHT, climb + flip) * yaw * Basis(Vector3.RIGHT, _tilt.x) * Basis(Vector3.BACK, -_tilt.y), place)
	# You go up and down with it, and only when it matters do you tip with it.
	_climb = lerpf(_climb, climb, 1.0 - exp(-dt * lerpf(5.0, 16.0, minf(_lift * 2.0, 1.0))))
	var seat := Transform3D(Basis(Vector3.RIGHT, _climb * lerpf(lerpf(.42, .92, _stand), 1.0, minf(_lift * 1.5, 1.0)) + flip) * Basis(Vector3.UP, _broach * .75) * Basis(Vector3.RIGHT, _tilt.x * .70 * _stand) * Basis(Vector3.BACK, -_tilt.y * .70 * _stand), place); var step := seat * _seat.affine_inverse(); p.slide_by(step * p.global_position - p.global_position); p.global_basis = step.basis * p.global_basis; _seat = seat
	_splash = maxf(_splash - dt * 1.7, 0.0)
	if spray_mesh.visible: spray.set_shader_parameter("amount", clampf(_wet * .55 + _splash, 0.0, 1.0)); spray.set_shader_parameter("rush", Vector3(1.0, 5.0 + 6.0 * _splash, -15.0 + 9.0 * _splash))
	if _wave_on: wave.set_shader_parameter("to_boat", boat.global_transform.affine_inverse())
	_bilge_moves(dt); _feel_boat()
	ocean.set_shader_parameter("rough", _rough); spray_mesh.global_position = Vector3.ZERO
	sky.set_shader_parameter("gloom", _gloom); ocean.set_shader_parameter("gloom", _gloom * .8)
	ocean.set_shader_parameter("drift", drift); ocean.set_shader_parameter("to_boat", boat.global_transform.affine_inverse() if _lift == 0.0 else Transform3D(Basis.IDENTITY, Vector3(0, 900, 0))); line_mesh.visible = _lift == 0.0
	var s := Vector2(lerpf(-30, 34, _shape_at), lerpf(-9, 6, _shape_at)); ocean.set_shader_parameter("shape", Vector4(s.x, s.y, atan2(15, 64), _shape_on * smoothstep(0.0, .15, _shape_at) * smoothstep(1.0, .85, _shape_at)))
	for i in buoys.size():
		var b := buoys[i]; var a: Vector3 = b.get_meta("at"); b.position = Vector3(a.x, _swell(Vector2(a.x, a.z)) * 1.5, a.z - _drift); b.rotation = Vector3(sin(_now * .8 + i) * .05, i, cos(_now * .7 + i) * .06)
		if _wave_on: b.position.y += _face(b.position.z - _wz).x; b.rotation.x += minf(_face(b.position.z - _wz).y, 1.2); if b.position.z < _wz + 9.0: b.visible = false      # up it goes, and it does not come down again
	for i in birds.size():
		var b := birds[i]; var ph := i * 1.3; var t := _now * (.16 + .02 * i) + ph; var r := 17.0 + 4.0 * i; var at := Vector3(sin(t) * r + 4.0, 13.0 + i * 2.2 + sin(t * 2.0) * 1.5, -cos(t) * r - 16.0); var go := Vector3(cos(t), 0, sin(t))
		if _scatter > 0.0: b.set_meta("gone", b.get_meta("gone", 0.0) + dt); var g: float = b.get_meta("gone"); at += Vector3(sin(i * 9.0) * 5.0, 1.6, 13.0) * g * minf(g, 1.0); go = go.lerp(Vector3(sin(i * 9.0) * .3, 0, 1), minf(g, 1.0)).normalized(); (b.material_override as ShaderMaterial).set_shader_parameter("hard", 1.0)
		b.global_transform = Transform3D(Basis.looking_at(go, Vector3.UP) * Basis(Vector3.BACK, -.35 if _scatter == 0.0 else 0.0), at)
	_on_bench(dt); _line(dt)

func _line(dt: float) -> void:
	var less := lerpf(1.0, .328, clampf(_out / LINE, 0.0, 1.0)) if _mode >= 2 else 1.0; wound.scale = Vector3(1, less, less)      # every turn that goes over the side is a turn less on the reel
	var r := boat.global_transform * (REEL + Vector3(.026 * sin(_out * 1.9), 0, .062 * less)); var home := boat.global_transform * REST
	if _mode == 0:
		lead.global_transform = boat.global_transform * (boat.global_transform.affine_inverse() * lead.global_transform).orthonormalized().interpolate_with(Transform3D(Basis(Vector3.RIGHT, PI * .5), REST), 1.0 - exp(-dt * 9.0))          # put down again it goes back to its place, and not in one frame
		for h in p.hands:
			if h.seen and h.holding() and not h in _has.values() and h.palm().distance_to(home) < .20: _mode = 1; _hold = h; Grasp.taken(lead, h, "lead"); h.buzz(.4, .05); Snd.play("tug0", home, -14.0, "World", .5, 1.8)
	if _mode == 1:
		if _hold.seen: Grasp.settle(lead, _hold.carry() * Grasp.hold("lead", _hold.left), dt)
		var l := boat.global_transform.affine_inverse() * lead.global_position
		if not _hold.seen or not _hold.holding():
			if l.x > .56 or l.x < -.56: _drop()
			else: _mode = 0; _hold.clasp = PackedVector3Array(); _hold = null
		elif l.y < .02 and absf(l.x) > .6: _drop()
	var a: PackedVector3Array = []; var e := boat.global_transform * EDGE
	if _mode < 2:
		var q := lead.global_transform * Vector3(0, .062, 0)
		for i in 16: var t := i / 15.0; a.append(r.lerp(q, t) + Vector3(0, -.05 * sin(t * PI), 0))
	else:
		lead.visible = false
		if _paying: _out += dt * (_pay if _out > 6.0 else 2.4); reel.rotation.x += dt * minf(26.0 / less, 38.0)      # and the thinner it gets, the faster it spins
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
	if _shoved > 0.0: _shoved = maxf(_shoved - dt * .25, 0.0); move += Vector3(sin(_shoved * 9.0) * .22, .12, .34) * _shoved * dt
	if p.eye().y + move.y > -1.2: move.y = 0.0
	p.slide_by(move); _depths += move.y
	var y := p.eye().y; var day := exp(y * .0130) * lerpf(.015, 1.0, smoothstep(-222.0, -120.0, y))
	sun.light_energy = .80 * day; env.ambient_light_color = Color(.10, .28, .34) * (day * 1.1) + Color(.0006, .0016, .0022); for h in p.hands: h.balance(Vector3.ONE.lerp(Vector3(1.62, .90, .74), minf(day * 1.4, 1.0) * (1.0 - .7 * clampf(_power / 4.0, 0.0, 1.0))))      # the same hands as in the boat
	for m in [snow, fizz]: m.set_shader_parameter("rush", Vector3(0, _fall, 0))
	snow.set_shader_parameter("flow", Vector3(_now * .03, -_now * .035, _now * .02) + Vector3(0, 1.0, .35) * (1.0 - _shoved) * _flee * 1.2); fizz.set_shader_parameter("flow", Vector3(0, _now * .32, 0))
	var afloat := Transform3D(Basis(Vector3.UP, .7) * Basis(Vector3.BACK, PI - .22 + sin(_now * .7) * .06) * Basis(Vector3.RIGHT, sin(_now * .5) * .05), Vector3(1.5, .16 + sin(_now * .9) * .05, -2.9))
	if _hurl < 1.0:                                     # on its way there it goes past your face
		var turning := Basis(Vector3(.8, .3, .5).normalized(), 2.0 + _hurl * 11.0); var past := Transform3D(turning, _mid() + Vector3(-3.4, 1.9, -2.6).lerp(Vector3(3.6, .9, -.9), minf(_hurl * 1.6, 1.0)))
		capsized.transform = past.interpolate_with(afloat, smoothstep(.55, 1.0, _hurl))
	else: capsized.transform = afloat
	if radio.visible and not _in_gut:
		radio.global_position += Vector3(sin(_now * 1.7) * .05, -_radio_v, cos(_now * 1.3) * .05) * dt; radio.rotate_object_local(Vector3(.3, .2, 1).normalized(), dt * .7 * minf(_radio_v, .8))
		if p.eye().distance_to(radio.global_position) > 95.0: radio.visible = false
	_rope(dt); _torch(dt)
	screw.rotation.z = _screw
	env.tonemap_exposure = 1.9 + 4.6 * smoothstep(-25.0, -108.0, y) * (1.0 - smoothstep(-135.0, -205.0, y))      # your eyes get used to it
	for i in whales.size():
		var w := whales[i]; var m := whale_mats[i]; var t: Transform3D = w.get_meta("home"); var sleep := Vector3(0, sin(_now * .22 + i * 1.9) * .30, 0)
		if _gone < 0.0: m.set_shader_parameter("swim", Vector2(.010, _now * .55 + i)); w.global_transform = Transform3D(t.basis, t.origin + sleep); w.set_meta("goes", {})
		else: _swims(i, w, m, dt)
	if whales[0].visible: _look(whale_ball, whales[0], Vector3(1, 0, 0), .35, dt)
	if squid.visible:
		if _facing:
			var z := -(_flat_to + Vector3(0, -.10 + .03 * sin(_now * 1.3), 0)).normalized(); var x := Vector3.UP.cross(z).normalized(); var b := Basis(x, z.cross(x), z) * Basis(Vector3.BACK, .35 + .10 * sin(_now * .8)); squid.global_transform = Transform3D(b.scaled(Vector3.ONE * BIG), _mid() - z * _near + Vector3(0, -.18 - 6.5 * _sink, 0))
		else: _look(squid_ball, squid, Vector3(1, 0, 0), .55, dt)
		beak[0].rotation.x = -.15 - .55 * _bite; beak[1].rotation.x = .10 + .55 * _bite
		for i in arms.size():
			var a := i * 2.4; var open := Vector3(.10 * sin(a), .30 + .10 * sin(a * 1.7), .10 + .04 * sin(a)); var shut := Vector3(.16 * sin(a), -.50 - .16 * cos(a), .13 + .05 * sin(a)); var rest := Vector3(.28 * sin(a), .34 + .16 * sin(a * 1.7), .16 + .06 * sin(a))
			arms[i].set_shader_parameter("bend", (open.lerp(shut, _reach) if _facing else rest))
	if maw.visible:
		var roof := -_flat_to; maw.global_transform = Transform3D(Basis(roof.cross(Vector3.UP), roof, Vector3.UP).scaled(Vector3.ONE * 1.35), _maw_at + Vector3(0, -6.8 - 23.0 * (1.0 - _rise), 0) + roof * lerpf(1.7, .80, _shut)); jaw.rotation.x = lerpf(.74, .27, _shut); cheeks.set_shader_parameter("open", jaw.rotation.x); env.tonemap_exposure = 1.9 + .8 * _rise
		var whole := maw.global_transform; whales[0].global_transform = whole * Transform3D(Basis.from_scale(Vector3.ONE * 28.0), Vector3(0, 5.6, -7.0)); whale_mats[0].set_shader_parameter("lume", 2.5)
	if _in_gut: _gut(dt)
	if _gone >= 0.0: _gone += dt
	for i in whale_mats.size(): if not maw.visible or i > 0: whale_mats[i].set_shader_parameter("lume", .30 + 1.7 * whales[i].get_meta("goes", {}).get("push", 0.0))
	for m in _lit: m.set_shader_parameter("torch_pos", _torch_at); m.set_shader_parameter("torch_dir", _torch_dir); m.set_shader_parameter("torch", _power)

## One of them swims away: a few slow strokes, then faster, up past you first and then off into the dark, bent along the way it has come.
func _swims(i: int, w: Node3D, m: ShaderMaterial, dt: float) -> void:
	var g: Dictionary = w.get_meta("goes"); var size: float = (w.get_meta("home") as Transform3D).basis.x.length()
	if g.is_empty(): var b0 := w.global_basis.orthonormalized(); g.merge({"b": b0, "at": w.global_position + b0.z * .325 * size, "t": -[.55, .0, .95, .3, 1.35, .7, 1.1][i], "v": 0.0, "k": _now * .55 + i, "s": 0.0, "turn": 0.0, "curl": Vector2.ZERO, "push": 0.0}); w.set_meta("goes", g)
	g.t += dt; var drive := smoothstep(0.0, 4.2, g.t); g.push = drive; g.k += dt * lerpf(.55, 3.3, smoothstep(0.0, 1.6, g.t)); var stroke := 1.0 + .20 * sin(g.k * 2.0) * drive; g.v = (8.2 + i * .25) * drive * stroke; g.s += g.v * dt
	var home: Vector3 = (w.get_meta("home") as Transform3D).origin; var flat := Vector3(home.x, 0, home.z).normalized(); var to := (Vector3(-.80, .55, -.45) if i == 0 else flat * .85 + Vector3(0, .45, 0)).normalized()
	var b: Basis = g.b; var h := b.z; var want := Vector3.UP.slerp(to, smoothstep(26.0, 62.0, g.s) if i == 0 else smoothstep(4.0, 34.0, g.s)); var off := h.angle_to(want); g.turn = lerpf(g.turn, minf(off * .9, g.v / 24.0), 1.0 - exp(-dt * 1.4))
	var bent := Vector2.ZERO
	if off > .002: var c := (want - h * h.dot(want)).normalized(); b = (Basis(h.cross(c).normalized(), minf(g.turn * dt, off)) * b).orthonormalized(); var l := b.inverse() * c; bent = Vector2(l.x, l.y) * minf(g.turn / maxf(g.v, 1.0) * size, 1.1)
	g.b = b; g.curl = (g.curl as Vector2).lerp(bent, 1.0 - exp(-dt * 1.5)); g.at += b.z * g.v * dt
	m.set_shader_parameter("swim", Vector2(lerpf(.010, .088, smoothstep(.0, 2.4, g.t)), g.k)); m.set_shader_parameter("curl", g.curl); w.global_transform = Transform3D(b.scaled_local(Vector3.ONE * size), (g.at as Vector3) - b.z * .325 * size)
## An eye that follows you, a little late, and in small jumps.
func _look(ball: MeshInstance3D, on: Node3D, out: Vector3, most: float, dt: float) -> void:
	var to := (on.global_transform.affine_inverse() * p.eye() - ball.position).normalized(); var off := out.angle_to(to); if off > most: to = out.slerp(to, most / off)
	to = (to + Vector3(0, .03 * signf(sin(_now * 1.9)), .04 * signf(sin(_now * 1.3 + 1.0)))).normalized(); var z := to; var x := Vector3.UP.cross(z).normalized(); ball.basis = Basis(ball.basis.orthonormalized().get_rotation_quaternion().slerp(Basis(x, z.cross(x), z).get_rotation_quaternion(), 1.0 - exp(-dt * 11.0)))

## Where the bend of the tube is. Same as axis() in gullet.gdshader.
func _axis(y: float) -> Vector3: return Vector3(.34 * sin(y * .42), 0, .30 * sin(y * .31 + 1.0)) * smoothstep(-17.0, -13.5, y)

## Where your head was when a thing took its place in front of you. It stays there when you lean, so that you can lean away from it, or look round it.
func _mark() -> void: _off = p.eye() - p.global_position
func _mid() -> Vector3: var d := p.eye() - p.global_position - _off; return p.eye() - d.limit_length(.55)
## You are carried down it, but your head is your own: lean, turn or duck, and the walls stay where they are. They only take you along when you would go through them.
func _gut(dt: float) -> void:
	var into := smoothstep(16.6, 19.0, _down); var off := p.eye() - _home; var flat := Vector2(off.x, off.z).limit_length(lerpf(.26, 1.35, into)); _home = p.eye() - Vector3(flat.x, clampf(off.y, lerpf(-.30, -.36, into), lerpf(.30, .75, into)), flat.y)
	var e := _home; var y := -_down + .16 * sin(_now * 2.1) * smoothstep(17.0, 12.0, _down); var roll := Basis(_flat_to.cross(Vector3.UP).normalized(), .05 * sin(_now * .6) + _tilted * .42) * Basis(_flat_to, .06 * sin(_now * .43)); var room := smoothstep(16.0, 19.0, _down)
	var at := Vector3(0, y, 0) + _axis(y); gut.global_transform = Transform3D(Basis.IDENTITY.slerp(roll, room), e) * Transform3D(Basis.IDENTITY, -at)
	gullet.set_shader_parameter("ring", y + 1.15 + .40 * sin(_now * 2.1 + 1.0)); gullet.set_shader_parameter("tight", .50 * (1.0 - room)); gullet.set_shader_parameter("heave", _heave)
	slop_mesh.visible = _down > 13.0; slop_mesh.global_position = Vector3(e.x, e.y + (_down - 19.35) - .62 if _down < 19.3 else e.y - .62, e.z); slop.set_shader_parameter("slosh", _slosh); heap.global_transform = Transform3D(Basis.looking_at(_flat_to, Vector3.UP) * Basis(Vector3.BACK, .05 * sin(_now * 1.1) * (1.0 + 2.0 * _slosh)), slop_mesh.global_position + _flat_to * .84 + Vector3(0, .02 * sin(_now * 1.4) * (1.0 + 2.0 * _slosh), 0)); heap.visible = slop_mesh.visible
	radio.visible = heap.visible; radio.global_transform = heap.global_transform * Transform3D(Basis(Vector3.RIGHT, -.62) * Basis(Vector3.BACK, .34), Vector3(.03, .13, .10))
	var l := radio.global_transform * Vector3(0, .115, .05); radio_lamp.global_position = l; radio_lamp.light_energy = _lamp * .55
	for m: ShaderMaterial in [gullet, slop]: m.set_shader_parameter("lamp", Vector4(l.x, l.y, l.z, _lamp * .55))
	for m in _heaped: m.set_shader_parameter("lamp", Vector4(l.x, l.y, l.z, _lamp * .55))
	var glow := Color(.21, .115, .080) * lerpf(.70, 1.0, clampf(_lamp * 2.0, 0.0, 1.0)); for h in p.hands: h.least(glow)      # wet walls all round you throw some of it back
	(_radio_mat as StandardMaterial3D).emission_energy_multiplier = .12 + 3.2 * _lamp; if dt < 0.0: return

var _caught := 1.0                       # how far it has pulled tight round your ankle
var _rope_is: PackedVector3Array = []
var _rope_was: PackedVector3Array = []
var _anchor_was := Vector3.ZERO
func _rope(dt: float) -> void:
	if _roped == 0: return
	var a: PackedVector3Array = []
	if _roped == 1:                                     # paying out past you
		_anchor_y -= dt * 4.6; var x := _mid() + Vector3(.34, 0, -.66); var bow := capsized.global_transform * Vector3(0, .1, -1.5); var y1 := x.y + 1.6; var from_bow := func(q: Vector3) -> Vector3: return Vector3(q.x, q.y, q.z).lerp(Vector3(bow.x, q.y, bow.z), smoothstep(y1, maxf(-.2, y1 + .1), q.y))
		anchor.global_transform = Transform3D(Basis(Vector3.UP, _now * 1.1) * Basis(Vector3.BACK, .22 * sin(_now * 3.0)), from_bow.call(Vector3(x.x, _anchor_y, x.z)))
		var hi := minf(_anchor_y + 13.0, .1)
		for i in 16: var t := i / 15.0; var q := Vector3(x.x, lerpf(hi, _anchor_y + .03, t), x.z); var loose := (1.0 - t) * .16; q += Vector3(sin(t * 9.0 + _now * 5.0), 0, cos(t * 7.0 + _now * 4.0)) * loose; q = q.lerp(Vector3(body.ankle.x, q.y, body.ankle.z), smoothstep(.25, 0.0, absf(q.y - body.ankle.y) / 4.0) * smoothstep(4.0, 11.0, x.y - _anchor_y)); a.append(from_bow.call(q))
	else:
		_anchor_y = lerpf(_anchor_y, p.eye().y - 12.5, 1.0 - exp(-dt * 6.0)); var k := body.ankle; var f := minf(_fall / 6.0, 1.0)
		for i in 5: var t := (4 - i) / 4.0; a.append(k + Vector3(sin(_now * 1.4 + t * 4.0) * .22 * t + .10 * sin(t * PI), lerpf(-.55, 1.0, f) * t * 2.6 * (1.0 if f > .3 else .8), (.32 + cos(_now * 1.1 + t * 3.0) * .18) * t))
		for i in range(5, 16): var t := (i - 4) / 11.0; a.append(k.lerp(Vector3(k.x + .3, _anchor_y, k.z - .4), t) + Vector3(sin(t * PI) * sin(_now * 9.0) * .03 * f, 0, 0))
		anchor.global_transform = Transform3D(Basis(Vector3.UP, _now * .4), Vector3(k.x + .3, _anchor_y, k.z - .4).lerp(Vector3(_anchor_was.x, _anchor_y, _anchor_was.z), 1.0 - _caught)); loops.global_position = k; loops.scale = Vector3.ONE * lerpf(2.6, 1.0, _caught)
		if _caught < 1.0 and _rope_was.size() == a.size(): for i in a.size(): a[i] = _rope_was[i].lerp(a[i], _caught)
	_rope_is = a; rope.set_shader_parameter("pts", a)

func _torch(dt: float) -> void:
	if _held == 0: return
	var e := p.eye(); var g := -p.cam.global_basis.z
	if _held == 1:                                      # comes down turning, slows when it reaches you
		var to := e + Vector3(.16, -.16, -.46); var d := to - _torch_at; var v := clampf(-d.y * .55, 0.0, 1.5); _torch_at.y -= v * dt; _torch_at.x = lerpf(_torch_at.x, to.x + sin(_now * 1.1) * .05, 1.0 - exp(-dt * 1.2)); _torch_at.z = lerpf(_torch_at.z, to.z, 1.0 - exp(-dt * 1.2))
		_torch_dir = Vector3(sin(_now * .9) * .55, -.75, -.6 + cos(_now * .7) * .35).normalized()
		for h in p.hands:
			if h.seen and h.holding() and h.palm().distance_to(_torch_at) < .17: _held = 2; _hold = h; Grasp.taken(torch, h, "torch"); h.buzz(.5, .06)
	elif _held == 2:
		if not _hold.seen or not _hold.holding(): _held = 3; _hold.clasp = PackedVector3Array()      # let go, and it hangs beside you on its cord
		else: Grasp.settle(torch, _hold.carry() * Grasp.hold("torch", _hold.left), dt); _torch_at = torch.global_position; _torch_dir = -torch.global_basis.z.normalized()
	else:
		var to := e + g * .34 + p.cam.global_basis.x * .16 - p.cam.global_basis.y * .20; _torch_at = _torch_at.lerp(to, 1.0 - exp(-dt * 5.0)); _torch_dir = _torch_dir.slerp((e + g * 6.0 - _torch_at).normalized(), 1.0 - exp(-dt * 4.0)).normalized()
		for h in p.hands:
			if h.seen and h.holding() and h.palm().distance_to(_torch_at) < .15: _held = 2; _hold = h; Grasp.taken(torch, h, "torch"); h.buzz(.5, .06)
	if _held != 2: torch.global_transform = Transform3D(Basis.looking_at(_torch_dir, Vector3.UP if absf(_torch_dir.y) < .95 else Vector3.BACK), _torch_at)
	spill.global_position = _torch_at + _torch_dir * .19 + (e - _torch_at).normalized() * .13      # what the water throws back, so that you see whose hand it is
	glass.visible = _power > .0; spot.light_energy = _power * .9; spill.light_energy = _power * .035; beam.set_shader_parameter("power", _power); if _power > .0: lens.albedo_color = Color(3, 2.8, 2.4) * minf(_power / 4.0, 1.0)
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
	boat = Node3D.new(); add_child(boat); _make_boat(boat); body.boat = boat; _make_bilge()
	radio.reparent(boat, false); radio.transform = RADIO_AT; _firm()
	for a in [Vector3(-13, 0, -58), Vector3(24, 0, -150), Vector3(-34, 0, -300)]: buoys.append(_make_buoy(a))
	for i in 5: birds.append(_make_bird(i))
	spray = _shader("specks"); spray.set_shader_parameter("size", .034); spray.set_shader_parameter("box", 5.0); spray.set_shader_parameter("air", 1.0); spray.set_shader_parameter("amount", 0.0); spray.set_shader_parameter("rush", Vector3(1.0, 5.0, -15.0)); spray_mesh = _specks(spray, 1100, top); spray_mesh.visible = false
	line = _shader("rope", "rope", false); line.set_shader_parameter("radius", .0015); line.set_shader_parameter("tint", Vector3(1.6, 1.7, 1.6)); line_mesh = _rope_mesh(line, 5); lead = Node3D.new(); add_child(lead)
	# the weight: poured lead, dull and pale where it has rubbed on the rim, with a wire eye at the top
	var pb := Mat.plain(Color(.40, .41, .43), .52, .35); var was := Vector2(.0, -.0475); var st2 := SurfaceTool.new(); st2.begin(Mesh.PRIMITIVE_TRIANGLES); var ring: Array[Vector2] = [was, Vector2(.0085, -.0470), Vector2(.0128, -.0440), Vector2(.0145, -.0380), Vector2(.0146, -.0240), Vector2(.0140, -.0040), Vector2(.0122, .0160), Vector2(.0096, .0330), Vector2(.0066, .0440), Vector2(.0036, .0475), Vector2(.0, .0480)]
	for i in ring.size(): for k in 21: var a := k * TAU / 20.0; st2.set_smooth_group(0); st2.set_uv(Vector2(k / 20.0, i / 10.0)); st2.add_vertex(Vector3(cos(a) * ring[i].x, ring[i].y, sin(a) * ring[i].x))
	for i in ring.size() - 1: for k in 20: var a := i * 21 + k; for q: int in [a, a + 1, a + 21, a + 1, a + 22, a + 21]: st2.add_index(q)
	st2.generate_normals(); Build.mesh(lead, st2.commit(), Vector3.ZERO, pb); var e := TorusMesh.new(); e.inner_radius = .0040; e.outer_radius = .0066; e.rings = 18; e.ring_segments = 8; Build.mesh(lead, e, Vector3(0, .0525, 0), Mat.plain(Color(.55, .52, .42), .35, .6)).rotation.x = PI * .5; lead.global_transform = boat.global_transform * Transform3D(Basis(Vector3.RIGHT, PI * .5), REST)

func _rope_mesh(m: ShaderMaterial, sides: int) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 90
	for i in n + 1:
		for k in sides + 1: st.set_normal(Vector3.UP); st.set_tangent(Plane(1, 0, 0, 1)); st.set_uv(Vector2(k / float(sides), i / float(n))); st.add_vertex(Vector3(k, i, 0))
	for i in n:
		for k in sides: var a := i * (sides + 1) + k; for q in [a, a + 1, a + sides + 1, a + 1, a + sides + 2, a + sides + 1]: st.add_index(q)
	var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = m; o.custom_aabb = AABB(Vector3(-50, -400, -50), Vector3(100, 420, 100)); o.top_level = true; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); return o

## Made by tools/build_water_props.py: the planks from inside, the planks from outside, and everything that lies about in it. The reel turns, so it is a node of its own.
func _make_boat(to: Node3D) -> void:
	Build.model(to, "boat", Mat.baked("boat")); Build.model(to, "boat_out", Mat.baked("boat_out")); var gear := Build.model(to, "boat_gear", Mat.baked("boat_gear"))
	reel = gear.get_node("reel"); reel.reparent(to, false); reel.transform = Transform3D(Basis.IDENTITY, REEL); wound = gear.get_node("wound"); wound.reparent(reel, false); wound.transform = Transform3D.IDENTITY
	gear.get_node("torch").free(); light = Build.model(to, "torch", Mat.baked("torch")); light.transform = BENCH      # you will want it later

func _make_radio() -> Node3D:
	var n := Node3D.new(); add_child(n); var m := Mat.baked("radio", 1.0).duplicate() as StandardMaterial3D; _radio_mat = m; m.emission_enabled = true; m.emission_texture = m.albedo_texture; m.emission_energy_multiplier = .35; var k := Mat.plain(Color(.080, .084, .088), .55)
	Build.box(n, Vector3(0, .07, -.0165), Vector3(.068, .140, .032), k); Build.panel(n, Vector3(0, .07, .0002), Vector2(.066, .138), Vector3.BACK, Vector3.UP, m); Build.tube(n, Vector3(.022, .14, -.016), Vector3(.022, .255, -.016), .0065, k, 10); Build.tube(n, Vector3(-.018, .14, -.016), Vector3(-.018, .155, -.016), .009, k, 12); Build.tube(n, Vector3(.0, .14, -.016), Vector3(.0, .150, -.016), .007, k, 12)
	return n

func _make_buoy(at: Vector3) -> Node3D:
	var n := Node3D.new(); top.add_child(n); n.set_meta("at", at); var haze := 1.0 - exp(-maxf(absf(at.z) - 40.0, 0.0) * .0017); var m := Mat.baked("buoy").duplicate() as StandardMaterial3D      # the further off, the more of the sky lies over it, as on the sea
	m.albedo_color = Color(1.7, 1.6, 1.6) * (1.0 - haze); m.albedo_color.a = 1.0; m.emission_enabled = true; m.emission = Color(.46, .63, .74).linear_to_srgb() * haze; m.emission.a = 1.0; Build.model(n, "buoy", m); return n

func _make_bird(i: int) -> MeshInstance3D:
	var m := _shader("bird"); m.set_shader_parameter("phase", i * .37); var o := MeshInstance3D.new(); o.mesh = Build.mesh_in("gull"); o.material_override = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2)); top.add_child(o); return o

func _specks(m: ShaderMaterial, count: int, to: Node3D = low) -> MultiMeshInstance3D:
	var q := QuadMesh.new(); q.size = Vector2(1, 1); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = count; var r := RandomNumberGenerator.new(); r.seed = count
	for i in count: mm.set_instance_transform(i, Transform3D.IDENTITY); mm.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf(), r.randf()))
	var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.material_override = m; o.custom_aabb = AABB(Vector3(-300, -600, -300), Vector3(600, 700, 600)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; to.add_child(o); return o

func _below() -> void:
	low = Node3D.new(); add_child(low); under = _shader("below"); _dome(low, under, 700.0)
	snow = _shader("specks"); snow.set_shader_parameter("size", .0065); snow.set_shader_parameter("box", 5.6); _lit.append(snow); _specks(snow, 1500); fizz = _shader("specks"); fizz.set_shader_parameter("size", .030); fizz.set_shader_parameter("box", 3.4); fizz.set_shader_parameter("bubble", 1.0); _lit.append(fizz); _specks(fizz, 420)
	var rock := _deep_mat("seawall", 7.0); rock.set_shader_parameter("sandy", 1.0); rock.set_shader_parameter("tint", Vector3(2.0, 2.0, 2.0)); Build.model(low, "trench", rock); var far := _deep_mat("seawall", 23.0); far.set_shader_parameter("tint", Vector3(2.0, 2.0, 2.0)); Build.model(low, "trench_far", far)
	capsized = Node3D.new(); low.add_child(capsized)          # reef.gd hangs the boat into it
	wreck = Node3D.new(); low.add_child(wreck); Build.model(wreck, "wreck", _deep_mat("wreck")); screw = Build.model(wreck, "screw", _deep_mat("screw")); screw.position = Vector3(0, 1.95, -.30)
	var z := Vector3(-.98, .05, .20).normalized(); var x := Vector3(-.06, 1, -.17).normalized().cross(z).normalized(); var wb := Basis(x, z.cross(x), z); wreck.transform = Transform3D(wb, Vector3(2.5, SCREW + 1.9, -4.7) - wb * Vector3(0, 1.95, -.3))
	_wreck_at = wreck.position
	anchor = Build.model(low, "sea_anchor", _deep_mat("sea_anchor")); anchor.visible = false; rope = _shader("rope", "rope", false); rope.set_shader_parameter("radius", .0075); rope.set_shader_parameter("metres", 14.0); rope.set_shader_parameter("wet", 1.0); rope_mesh = _rope_mesh(rope, 9); rope_mesh.visible = false
	loops = Node3D.new(); low.add_child(loops); loops.visible = false; var rp := Mat.baked("rope", 1.0).duplicate() as StandardMaterial3D; rp.uv1_scale = Vector3(14, 1, 1)
	for k in 3: var t := TorusMesh.new(); t.inner_radius = .056; t.outer_radius = .072; t.rings = 24; t.ring_segments = 8; Build.mesh(loops, t, Vector3(0, -.012 + .013 * k, .004), rp).rotation = Vector3(.10 * sin(k * 2.2), 0, .12 * cos(k * 1.4))
	# the ones that sleep standing up. Forty-six metres, give or take
	for d in [[Vector3(-.10, .22, -4.3), 0.0, 28.0], [Vector3(15, -7, -21), 2.1, 28.5], [Vector3(-19, 1.0, -22), 4.4, 25.0], [Vector3(5.0, 13, -40), 1.0, 30.0], [Vector3(-8, -22, -33), 5.4, 28.0], [Vector3(23, 6, 15), 3.0, 26.0], [Vector3(-20, -6, 13), .8, 28.0]]:
		var n := Node3D.new(); low.add_child(n); var m := _deep_mat("whale"); m.set_shader_parameter("gloss", .10); m.set_shader_parameter("tex_c", load("res://art/hide_a.png")); m.set_shader_parameter("tex_d", load("res://art/hide_n.png")); m.set_shader_parameter("fine", d[2] / 3.0); Build.model(n, "whale", m); whale_mats.append(m); whales.append(n); n.visible = false
		var b := Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)).rotated(Vector3.UP, d[1]).rotated(Vector3(sin(d[1] * 3.0), 0, cos(d[1] * 5.0)).normalized(), .09 if d[1] > 0.0 else .03).scaled(Vector3.ONE * d[2]); n.set_meta("home", Transform3D(b, d[0] + Vector3(0, HANG, 0) - b * Vector3(.128, -.062, .325)))
	whale_eye = _shader("eye", "", false); _lit.append(whale_eye); whale_eye.set_shader_parameter("lid", 1.0); whale_eye.set_shader_parameter("pupil", .34); whale_eye.set_shader_parameter("iris", Vector3(.10, .055, .025)); whale_eye.set_shader_parameter("pale", .22); whale_eye.set_shader_parameter("skin", Vector3(.060, .066, .070)); whale_eye.set_shader_parameter("along", true)
	var s := SphereMesh.new(); s.radius = .0122; s.height = .0244; s.radial_segments = 48; s.rings = 32; whale_ball = Build.mesh(whales[0], s, Vector3(.1192, -.062, .325), whale_eye); whale_ball.basis = Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0))
	squid = Node3D.new(); low.add_child(squid); squid.visible = false; var sm := _deep_mat("squid"); sm.set_shader_parameter("gloss", .9); Build.model(squid, "squid", sm)
	squid_eye = _shader("eye", "", false); _lit.append(squid_eye); squid_eye.set_shader_parameter("pupil", .70); var q := SphereMesh.new(); q.radius = .139; q.height = .278; q.radial_segments = 48; q.rings = 32; squid_ball = Build.mesh(squid, q, Vector3(.262, .02, 0), squid_eye); squid_ball.basis = Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)); Build.mesh(squid, q, Vector3(-.262, .02, 0), squid_eye).basis = Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))
	for i in 10:                                        # eight arms, and the two long ones it catches things with
		var a := (i + .5) * PI / 4.0; var lng := i >= 8; if lng: a = PI * (i - 8) + .05
		var m := _deep_mat("arm"); m.set_shader_parameter("gloss", 1.2); arms.append(m); var n := Build.model(squid, "arm", m); var o := Vector3(cos(a), sin(a), 0); var f := (o * .42 + Vector3(0, 0, 1)).normalized(); var ax := o.cross(f).normalized(); n.transform = Transform3D(Basis(ax, f.cross(ax), f), o * .165 + Vector3(0, 0, .58)); if lng: n.scale = Vector3(.55, .55, 1.45)
		for g: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): g.extra_cull_margin = 9.0
	var mm := _deep_mat("squid_mouth"); mm.set_shader_parameter("gloss", 1.4); Build.model(squid, "squid_mouth", mm).transform = Transform3D(Basis.from_scale(Vector3.ONE * 1.02), Vector3(0, 0, .62))
	for id: String in ["beak_up", "beak_low"]: var bm := _deep_mat(id); bm.set_shader_parameter("gloss", 2.2); bm.set_shader_parameter("tint", Vector3.ONE * 1.5); var n := Build.model(squid, id, bm); n.position = Vector3(0, 0, .655); n.scale = Vector3.ONE * 1.35; beak.append(n)
	_throat()
	# the torch
	torch = Node3D.new(); low.add_child(torch); torch.visible = false; var y := Mat.plain(Color(.75, .52, .05), .4); var k := Mat.plain(Color(.03, .03, .03), .6); lens = Mat.glow(Color(1, 1, 1), 1.0)
	Build.tube(torch, Vector3(0, 0, .10), Vector3(0, 0, -.055), .0185, y, 16); Build.tube(torch, Vector3(0, 0, -.05), Vector3(0, 0, -.095), .029, y, 18); Build.tube(torch, Vector3(0, 0, -.088), Vector3(0, 0, -.099), .0315, k, 18); Build.tube(torch, Vector3(0, 0, .10), Vector3(0, 0, .112), .015, k, 12); Build.box(torch, Vector3(0, .020, -.01), Vector3(.012, .006, .024), k)
	var disc := CylinderMesh.new(); disc.top_radius = .0262; disc.bottom_radius = .0262; disc.height = .001; glass = Build.mesh(torch, disc, Vector3(0, 0, -.0945), lens); glass.rotation.x = PI * .5
	spot = SpotLight3D.new(); torch.add_child(spot); spot.position.z = -.09; spot.spot_range = 5.0; spot.spot_angle = 19.0; spot.spot_angle_attenuation = .5; spot.light_color = Color(1, .93, .78); spot.light_energy = 0.0; spill = Build.soft_light(torch, Vector3(0, .06, .12), Color(1, .93, .78), 0.0, .9)
	beam = _shader("beam"); _lit.append(beam); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 2:
		for j in 29: var a := j * TAU / 28.0; var r := .026 if i == 0 else 2.9; st.set_normal(Vector3(cos(a), sin(a), .26).normalized()); st.set_uv(Vector2(j / 28.0, i)); st.add_vertex(Vector3(cos(a) * r, sin(a) * r, -.1 - i * 7.0))
	for j in 28: for v in [j, j + 1, j + 29, j + 1, j + 30, j + 29]: st.add_index(v)
	var c := MeshInstance3D.new(); c.mesh = st.commit(); c.material_override = beam; torch.add_child(c)
	radio_lamp = Build.soft_light(low, Vector3.ZERO, Color(1.0, .52, .16), 0.0, 1.6)
	for o: Node in low.find_children("*", "GeometryInstance3D", true, false): (o as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## The last whale: its mouth, its throat, and what is at the bottom of it.
func _throat() -> void:
	maw = Node3D.new(); low.add_child(maw); maw.visible = false; var roof := _deep_mat("maw"); roof.set_shader_parameter("gloss", 1.1); roof.set_shader_parameter("lume", .9); Build.model(maw, "maw", roof); jaw = Node3D.new(); maw.add_child(jaw); var teeth := _deep_mat("jaw"); teeth.set_shader_parameter("gloss", 1.3); teeth.set_shader_parameter("lume", .9); Build.model(jaw, "jaw", teeth)
	cheeks = _shader("cheek", "gut"); _lit.append(cheeks); var ck := SurfaceTool.new(); ck.begin(Mesh.PRIMITIVE_TRIANGLES); var base := 0
	for side: float in [-1.0, 1.0, 0.0]:
		var nu := 20 if side != 0.0 else 48; var nv := 16
		for i in nu + 1: for k in nv + 1: ck.set_normal(Vector3.UP); ck.set_tangent(Plane(1, 0, 0, 1)); ck.set_uv(Vector2.ZERO); ck.add_vertex(Vector3(side, i / float(nu), k / float(nv)))
		for i in nu: for k in nv: var a := base + i * (nv + 1) + k; for q: int in [a, a + 1, a + nv + 1, a + 1, a + nv + 2, a + nv + 1]: ck.add_index(q)
		base += (nu + 1) * (nv + 1)
	var ch := MeshInstance3D.new(); ch.mesh = ck.commit(); ch.material_override = cheeks; ch.custom_aabb = AABB(Vector3(-4, -8, -5), Vector3(8, 10, 14)); maw.add_child(ch)
	gut = Node3D.new(); low.add_child(gut); gut.visible = false; gullet = _shader("gullet", "gut"); slop = _shader("slop"); _lit.append(gullet); _lit.append(slop)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var round := 84; var ys := PackedFloat32Array(); var y := 7.0
	while y > -21.88: ys.append(y); y -= .16 if y > -15.0 else .10
	ys.append(-21.899)
	for k in ys:
		for i in round + 1: st.set_normal(Vector3.UP); st.set_tangent(Plane(1, 0, 0, 1)); st.set_uv(Vector2(i / float(round), 0)); st.add_vertex(Vector3(0, k, 0))
	for k in ys.size() - 1:
		for i in round: var a := k * (round + 1) + i; for q: int in [a, a + round + 1, a + 1, a + 1, a + round + 1, a + round + 2]: st.add_index(q)
	var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = gullet; o.custom_aabb = AABB(Vector3(-4, -24, -4), Vector3(8, 34, 8)); gut.add_child(o)
	var d := PlaneMesh.new(); d.size = Vector2(6, 6); d.subdivide_width = 30; d.subdivide_depth = 30; slop_mesh = Build.mesh(gut, d, Vector3.ZERO, slop); slop_mesh.top_level = true
	# beaks. They are the one part of a squid that never goes away
	heap = Node3D.new(); gut.add_child(heap); heap.top_level = true; var r := RandomNumberGenerator.new(); r.seed = 9
	for id: String in ["beak_up", "beak_low"]:
		var m := _deep_mat(id); m.set_shader_parameter("gloss", 1.6); m.set_shader_parameter("tint", Vector3(1.0, .85, .75)); _heaped.append(m); var src := Build.model(heap, id, m); var mesh := (src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh; src.queue_free(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = 34
		for i in 34: var w := sqrt(r.randf()) * .46; var a := r.randf() * TAU; mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(r.randf() * TAU, r.randf() * TAU, r.randf() * TAU)).scaled(Vector3.ONE * r.randf_range(.45, 1.25)), Vector3(cos(a) * w, .10 * (1.0 - w / .46) - .02 + r.randf_range(-.02, .03), sin(a) * w)))
		var x := MultiMeshInstance3D.new(); x.multimesh = mm; x.material_override = m; heap.add_child(x)
	var wood := _deep_mat("planks"); _heaped.append(wood)
	for k: Array in [[Vector3(-.52, .03, .16), Vector3(.15, .03, .74), .5], [Vector3(.60, .02, -.10), Vector3(.13, .026, .58), -.7], [Vector3(.10, .05, -.55), Vector3(.9, .03, .12), .3]]: var n := Build.beam(heap, k[0], k[1], wood, int(absf(k[2]) * 9.0)); n.rotation = Vector3(.12, k[2], .10)
