extends Episode
## SNUFFED OUT. Nyctophobia, about six minutes, sitting up in your own bed.
##
## The power goes. Ruth from across the road says to light a candle and stay in bed. You have one candle, and a lighter that is nearly empty, and you never leave the bed.
## There is a shadow on the wall that nobody casts, and every time the flame nearly goes out something is not where it was. Then it goes out. And then somebody lights it again.
## You sit against the headboard at the origin and look along -z at the chest of drawers, with the window in the left wall, the bedside table on your right, and the door beyond it.

const ROOM := [-1.95, 1.85, -3.35, .36]          # left, right, front, back: the same as in tools/build_dark_props.py
const TALL := 2.45
const DOOR := [.55, 1.35, 2.02]
const WINDOW := [-1.92, -.88, .82, 2.02]
const TOP := .62
const EYE := Vector3(0, 1.28, 0)
const TABLE := Vector3(.81, 0, 0)
const LAMP := Vector3(.925, TOP, -.115)
const PHONE := Vector3(.745, TOP, .070)
const CANDLE := Transform3D(Basis.IDENTITY, Vector3(.672, TOP, -.118))
const LIGHTER := Vector3(.630, TOP, -.044)
const CLOCK := Vector3(-.36, .9215, -3.07)
const HOOK := Vector3(-1.102, .036, -2.712)
const YARD := Vector3(-7.5, -2.4, -3.5)
const DOWN := Vector3(1.9, -2.2, -5.2)
const LANDING := Vector3(1.0, 0, -3.9)
const EDGE := Vector3(-.786, 1.22, 0)            # where a hand goes round the door, from its hinges
const CORNER := Vector3(1.50, 0, -2.98)
const END := Vector3(.06, .545, -1.56)           # the end of the bed, where there is room for one
const NEAR_YOU := Vector3(-.94, 0, -.42)
const EAR := Vector3(.078, -.026, .082)
const MOUTH := Vector3(.034, -.100, -.052)

var env: Environment
var bedroom: Node3D
var him: Him
var lighter: Lighter
var candle: Candle
var stir := Stir.new()                           # whoever is about
var solid := Solid.new()
var lamp: OmniLight3D                            # the only one with shadows
var near: OmniLight3D                            # the same flame again, only for what is right next to it
var far: OmniLight3D                             # what the walls give back
var shade_mat: ShaderMaterial
var hung: Node3D
var door: Node3D
var dial: Node3D
var quilt: ShaderMaterial
var phone: Node3D
var handset: Node3D
var cord: ShaderMaterial
var slit_mats: Array[ShaderMaterial] = []

var _now := 0.0
var _loops := {}
var _lamp_on := 1.0                              # the one by the bed
var _adapt := 0.0                                # your eyes get used to it
var _shadow := false                             # whoever crosses the light from the street
var _his := 0.0                                  # your lighter, at the wick of your candle, in his hand
var _hush := 0.0                                 # a finger to his lips

const NOISE := {"": .0, "call": .10, "down": .28, "door": .42, "hook": .50, "under": .72, "again": .80, "dark": 1.0, "face": 1.0}
func run() -> void:
	_build()
	p.wants_out.connect(func(): set_process(false))
	p.place(EYE, Vector3.FORWARD, Vector3.UP); p.limits = AABB(); p.lids(1.0); p.pulse = 0.0; p.breathing = false; Snd.muffle(20000.0); p.walls = solid.out          # nothing the matter with your heart until there is
	for h in p.hands: h.tone("brown"); h._mesh.layers = 2; h.stick = .004; h.walls = _solid; h.least(Color(.030, .027, .026))
	_put_phone(PHONE, -PI * .5); far.position = Vector3(-.2, 1.5, -1.3)
	if from != "": _jump_to()
	await prepare()
	var parts := {"": _evening, "call": _ruth, "down": _somebody_answers, "door": _at_the_door, "hook": _off_the_hook, "under": _under_the_bed, "again": _ruth_again, "dark": _in_the_dark, "face": _here_let_me}
	var on := false; if from != "": _burn_down(from)
	for k: String in parts:
		if k == from: on = true
		if on: stir.level = NOISE[k]; await (parts[k] as Callable).call()
		if not is_inside_tree(): return
	finished.emit()

# ================================================================ the story

## 1. Your own bedroom. Then the house runs down, and it is quiet.
func _evening() -> void:
	p.dark(1.0); p.tween_dark(1.0, 0.0, 2.5); await wait(6.6)
	await _flicker([.35, 1.0]); await wait(2.6); await _flicker([.5, 1.0, .25, .9]); await wait(1.4)
	Snd.play("big_switch", DOWN, 6.0, "World", 1.6); _lamp_on = 0.0; Snd.play("lamp_click", LAMP, -12.0); _loops.clock.gain = -3.0; _loops.rain.gain = -4.0; await wait(5.0)

## 2. Ruth, from across the road. She stays on the line until there is a light.
func _ruth() -> void:
	p.dark(0.0); _ringing = true; _ring(); await _answered(14.0)
	await say("r_1", handset); await wait(.5); await say("r_2", handset); await wait(1.0); await say("r_3", handset); await wait(.4); await say("r_14", handset); lighter.want = true; lighter.may = true; lighter.wick = candle.tip(); await wait(.3); _keeper(); await _light_the_candle()
	await wait(1.4); while _saying_16: await get_tree().process_frame
	await say("r_4", handset); await wait(.6); await say("r_15", handset); await wait(.4); _hang_up(); await wait(3.6)
	stir.now("far_pane", DOWN + Vector3(-1, 0, 0), 7.0); p.pulse = 58.0; await wait(3.0); stir.now("far_shuf1", DOWN, 3.0); stir.where = "downstairs"; await wait(2.0)                    # and that is where your heart begins
var _saying_16 := false
func _keeper() -> void: _saying_16 = true; await say("r_16", handset); _saying_16 = false

## Lighter to the wick. Nobody can get this wrong for long.
func _light_the_candle() -> void:
	var held := 0.0; var t := 0.0
	while is_inside_tree() and not candle.lit:
		await get_tree().process_frame; var dt := get_process_delta_time(); t += dt; lighter.wick = candle.tip()
		if lighter.fire > .4:
			held += dt
			if lighter.tip.distance_to(candle.tip()) < .075 + .11 * smoothstep(1.0, 4.0, held) + (9.0 if held > 8.0 else 0.0): _it_catches()
		if t > (10.0 if lighter.lone else 45.0): _it_catches()
func _it_catches() -> void:
	candle.light(); Snd.play("match_light2", candle.flame, -13.0, "World", .6, .72); lighter.want = false; for h in p.hands: h.buzz(.25, .06)
	await wait(1.6); lighter.snuff(); lighter.may = false                                                        # and that was the last of what was in it

## 3. The telephone again. You pick it up, and somebody downstairs has picked it up as well.
func _somebody_answers() -> void:
	await wait(1.6); stir.now("far_drawer", DOWN, 6.0); p.pulse = 62.0; await wait(3.4); stir.now("far_shuf0", DOWN, 5.0); await wait(2.6); stir.now("far_plate", DOWN + Vector3(-1.4, 0, 0), 8.0); p.pulse = 72.0; await wait(3.6)
	stir.where = ""; _ringing = true; _ring(); await _answered(9.0); Snd.play("extension", handset, 2.0); await wait(.8); await say("r_5", handset); await wait(1.5)
	Snd.play("h_1f", DOWN, 3.0, "World", 1.6); await say("h_1", handset, 4.0); p.pulse = 88.0; await wait(.5); await say("r_6", handset); Snd.play("extension", handset, -2.0); await wait(2.4)          # you can hear him in the receiver, and through the floor
	Snd.play("h_2f", DOWN, 3.0, "World", 1.6); await say("h_2", handset, 5.0); p.pulse = 100.0; await wait(1.0); Snd.play("extension", handset, 3.0); await wait(.5); _hang_up()
	await wait(3.0); stir.now("far_drag", DOWN + Vector3(0, .4, 0), 8.0); await wait(1.8)

## 4. Up the stairs. He takes his time.
func _at_the_door() -> void:
	stir.where = ""
	for i in 8:
		Snd.play("tread%d" % ((i * 5) % 8), Vector3(2.6 - .20 * i, -2.0 + .25 * i, -4.6), lerpf(3.0, 8.0, i / 7.0), "World", 1.5); await wait(.86 if i < 6 else 1.35)
		if i == 3: candle.dip(.5, .1, .9, .55)
	p.pulse = 106.0; await wait(.9); Snd.play("board1", LANDING, 6.0, "World", 1.3); await wait(3.4)                               # and then nothing for a while
	Snd.play("bedroom_knob", _knob(), 7.0, "World", 1.0); await wait(1.5); Snd.play("bedroom_door", _knob(), 4.0, "World", 1.0, 1.0); tween(3.4, func(v): door.rotation.y = v, 0.0, .55)
	await wait(1.5); Snd.play("h_wind1", _knob(), 3.0, "World", 1.3); _he_holds_the_door(); await candle.dip(.8, .9, 1.6, .06, Vector3(.4, .1, -1.9)); p.pulse = 118.0                        # the draught gets here first
	await wait(3.4); him.tilt = .34; await wait(1.8)                                                              # he puts his head on one side
	for k in 14: _curl = k / 13.0; await wait(.05)                                                          # one finger after the other
	him.quick = 1.6; him.bow = 0.0; var a := him.position; tween(1.5, func(v): him.position = a + Vector3(.46, 0, -.36) * v); await wait(1.7); him.gone(); await wait(1.4)

## 5. There is a shadow on the wall that nobody is casting. And every time the flame goes down, something has moved.
func _off_the_hook() -> void:
	stir.where = ""; await wait(1.6); him.be("stand", Vector3(-1.00, 0, -2.46), PI * .5); him.only_shadow(true); him.quick = 1.3; Snd.play("robe1", HOOK + Vector3(0, 1.2, .1), 3.0, "World", 1.1); await wait(1.4)
	await _walk(Vector3(-.26, 0, -2.42), 3.0, 3.0); Snd.play("m_tick", CLOCK, 4.0, "World", 1.4); Snd.fade(_loops.clock, -60.0, .05, true); p.pulse = 112.0; await wait(2.4)                  # over the wallpaper, from left to right. And that was the clock
	him.turn = -.84; him.twist = -.2; await wait(2.4)                                                                                                          # it turns its head
	him.turn = 0.0; him.twist = 0.0; await _walk(Vector3(-.98, 0, -2.06), 2.4, 4.0); await _walk(Vector3(-1.02, 0, -.86), 3.4, 5.0); him.face_you(); await wait(1.0)
	him.bow = .42; him.fists[1] = Hand.closed(.12, .26, .16, Him.REST_THUMB); var reach_ := func(k: float) -> void: him.held[1] = Him.wrist(false, Vector3(-1.04, 1.16, -.60).lerp(Vector3(-.80, 1.36, -.36), k), Vector3(.10, .30 + .5 * k, 1.0), Vector3(-1, .1, .1))
	reach_.call(0.0); Snd.play("robe0", him.position + Vector3(0, 1.0, .2), 5.0, "World", 1.0); p.pulse = 124.0; tween(4.4, reach_); await wait(4.6)                          # all the way up to you
	_dips(func(): him.gone(); hung.visible = false, 1.7); await wait(1.0); Snd.play("cloth1", p.cam.global_transform * Vector3(-.22, -.05, .05), 2.0, "World", .5); await wait(6.0)                 # and there never was anybody. But the hook is empty
	stir.where = "room"; await wait(4.0); stir.where = ""
	_dips(func(): _to_the_wall(), 1.5); await wait(2.4)
	for i in 3: _scratch = 0.0; Snd.play("bricks0", CORNER + Vector3(.22, 1.2, -.3), 7.0, "World", 1.1, .92 + .05 * i); await tween(1.3, func(v): _scratch = v).finished; await wait(.5)
	p.pulse = 128.0; await wait(1.4); him.quick = .85; him.twist = -.42; him.turn = -.84; him.nod = .05; await wait(2.9)                                                         # he has heard you
	_dips(func(): _at_wall = false; him.gone(); door.rotation.y = 0.0, 1.5); await wait(1.1); Snd.play("bedroom_shut", _knob(), 4.0, "World", 1.1); await wait(2.6); Snd.play("key_turns", _knob(), 7.0, "World", 1.1); await wait(2.8)
func _dips(what: Callable, hold: float) -> void: candle.dipped.connect(what, CONNECT_ONE_SHOT); candle.dip(.45, hold, 1.1, .03)
## With his face to the wall, and his nails.
var _at_wall := false
var _scratch := 0.0
func _to_the_wall() -> void: him.be("stand", CORNER, PI * .80); him.nod = .12; him.bow = .06; _at_wall = true
func _wall_now() -> void:
	if not _at_wall: return
	him.fists[1] = Hand.closed(.20, .75, .55, Him.REST_THUMB); him.elbows[1] = Vector3(-.5, -.7, -.3); him.held[1] = Him.wrist(false, Vector3(1.785, 1.42 - .30 * _scratch + .05 * sin(minf(_scratch * 6.0, 1.0)), -2.64), Vector3(.22, 1.0, .10), Vector3(-1.0, .2, .1))

## 6. Under the bed.
func _under_the_bed() -> void:
	stir.where = ""; Snd.play("scurry0", Vector3(.9, .06, -1.6), 9.0, "World", 1.1); await wait(1.5); Snd.play("drags1", Vector3(.1, .12, -1.0), 8.0, "World", 1.0); await wait(2.4); Snd.play("shuf3", Vector3(-.1, .14, -.6), 8.0, "World", 1.0); p.pulse = 128.0; await wait(2.0)
	await _bump(Vector2(.02, -.86), .060, 0); await wait(1.9); await _bump(Vector2(-.22, -.52), .085, 1); await wait(.35); await _bump(Vector2(.06, -.26), .115, 2); p.pulse = 138.0; candle.dip(.2, .2, .8, .30); await wait(2.4)
	Snd.play("bricks1", Vector3(0, .30, -1.70), 7.0, "World", 1.0); await wait(1.6); _he_has_the_quilt(); await wait(2.4)
	for q in [[.055, .8, 1.5], [.075, .7, 1.3], [.12, 1.0, 1.7]]: await _tug(q[0], q[1]); him.crouch -= .075; await wait(q[2])                                              # a little more of him every time
	if _holding() > 0:                                                                                     # he is stronger than you, and he waits until you have noticed
		var a := _pull
		for i in 26:
			_pull = a + .020 * sin(i * 1.9) + .010 * sin(i * 3.1)
			for h in p.hands: h.buzz(.35 + .02 * i, .06)
			if i % 9 == 0: Snd.play("strap_creak%d" % (i / 9 % 2), Vector3(0, .8, -.5), 1.0, "World", .8)
			await wait(.06)
	_lets_go(); Snd.play("quilt_off", Vector3(0, .7, -1.2), 9.0, "World", 1.0); p.pulse = 146.0; for h in p.hands: h.buzz(.8, .30)
	candle.dip(.30, .5, 1.0, .42, Vector3(0, 0, 2.6)); tween(.95, func(v): _pull = v, _pull, 2.45, Tween.TRANS_QUAD, Tween.EASE_IN); him.quick = 9.0; him.crouch = 1.3; await wait(.75); him.gone(); await wait(.25); _pull = 2.45; _quilt_there(false)
	await wait(2.6); stir.where = "room"; await wait(3.4)

## 7. Ruth again. She is the only one who wants to know.
func _ruth_again() -> void:
	p.pulse = 118.0; stir.where = ""; _ringing = true; _ring(); await _answered(9.0); await say("r_8", handset); await wait(.3)
	_dips(func(): him.be("sit", END, PI); him.nod = .20, 1.6); await wait(.35); Snd.play("bed_down", END, 9.0, "World", 1.0); for h in p.hands: h.buzz(.4, .25)
	await wait(2.6); await say("r_9", handset); p.pulse = 134.0; await wait(1.9); him.quick = .85; him.twist = .34; him.turn = .84; him.nod = .04                                    # he was only waiting to be mentioned
	await wait(1.2); say("r_10", handset); tween(5.4, func(v): _gutter = v); await wait(4.0); p.pulse = 146.0; say("r_11", handset); await wait(1.6)
	candle.out("match_out", 4.0); _gutter = 0.0; candle.may_hold = false

## 8. In the dark. You have a lighter, and it has nothing left in it but sparks.
func _in_the_dark() -> void:
	candle.may_hold = false; if candle.hand: candle.put_back()
	stir.where = ""; lighter.may = false; p.pulse = 124.0; await wait(1.2); Snd.play("cord_pulled", handset, 5.0, "World", .4); if _stuck > 0.0: _hang_up()
	await wait(1.6); him.gone(); Snd.play("bed_up", END, 8.0, "World", 1.0); for h in p.hands: h.buzz(.3, .2)
	await wait(2.2); lighter.want = true; await _a_spark(8.0); await wait(1.4)                                                                       # nobody there
	him.be("stand", Vector3(-.30, 0, -2.20), -PI * .5); _shadow = true; await _walk(Vector3(-1.12, 0, -2.02), 2.6, 5.0); him.face_you(); him.stare = true; him.quick = 5.0; await wait(1.4)                 # past the light from the street
	await _a_spark(7.0); p.pulse = 140.0; await wait(1.0)
	await _walk(Vector3(-1.13, 0, -1.20), 2.2, 5.0); await wait(.5); await _walk(Vector3(-1.02, 0, -.66), 1.8, 4.0); him.face_you(); him.bow = .42; him.wide = .75; him.fists[1] = Hand.closed(.10, .22, .12, Him.REST_THUMB); him.held[1] = Him.wrist(false, Vector3(-.62, 1.06, -.30), Vector3(1, .1, .25), Vector3(0, 1, .1)); await wait(1.5)
	await _a_spark(6.0); p.pulse = 152.0; await wait(.55)
	lighter.want = false; for h in p.hands: h.buzz(.7, .22)                                                                                           # out of your hand
	Snd.play("cloth0", lighter.global_position, 4.0, "World", .5); lighter.put_back(); lighter.visible = false; lighter.taken = lighter.global_transform; Snd.play("robe1", him.head, 4.0, "World", .8); _loops.rain.gain = -14.0; p.pulse = 0.0; await wait(1.5)
	him.gone(); Snd.play("small1", CANDLE.origin, 3.0, "World", .8); candle.visible = false; await wait(1.3); _bends(); him.says("h_5"); await say("h_5", him.head, 7.0); await wait(1.5)
## Until you have tried it. If you will not, it goes off by itself.
func _a_spark(most: float) -> void:
	var done := [false]; var f := func(): done[0] = true
	lighter.spat.connect(f, CONNECT_ONE_SHOT); await _until(func(): return done[0], most)
	if not done[0]:
		if lighter.hand == null: for h in p.hands: if h.seen and lighter.hand == null and not lighter.busy.call(h): lighter.take(h, true)
		await wait(.5); lighter.strike()
	if lighter.spat.is_connected(f): lighter.spat.disconnect(f)
func _bends() -> void:
	him.be("stand", NEAR_YOU, 0.0); him.near_flame(true); him.bow = 1.0; him.face_you(); var d := Vector3(sin(him.rotation.y), 0, cos(him.rotation.y)); var e: Vector3 = p.eye(); him.position = Vector3(e.x, 0, e.z) - d * .92; him.position.x = clampf(him.position.x, -1.10, -.78); him.position.z = clampf(him.position.z, -.75, .05); him.face_you(); him.stare = true; him.wide = .62; him.tilt = .10

## 9. There. That is better.
func _here_let_me() -> void:
	_bends(); _shadow = false; candle.visible = true; candle.left = .16; lighter.visible = true; _his_candle = true; _his = 1.0; _hush = 0.0; await get_tree().process_frame; await get_tree().process_frame
	lighter.may = true; lighter.fire = 1.0; lighter.flame.flare(); lighter.lid(true); lighter._open = 1.0; candle.light(); candle.low = 1.0; candle._fire = 1.0; Snd.play("there_he_is", candle.flame, 9.0, "World", .8); Snd.play("slam0", null, 1.0, "Body"); for h in p.hands: h.buzz(1.0, .5)
	p.pulse = 164.0; var at := him.position; var d := (Vector3(p.eye().x, 0, p.eye().z) - at).normalized(); tween(.30, func(v): him.position = at + d * .075 * v, 0.0, 1.0, Tween.TRANS_QUAD, Tween.EASE_OUT); await wait(1.9)
	tween(1.1, func(v): _his = 1.0 - v); await wait(.45); lighter.snuff(); await wait(1.3); him.says("h_6"); await say("h_6", him.head, 0.0); him.quick = 1.4; him.tilt = .30; _loops.rain.gain = -4.0; await wait(1.5)
	tween(1.0, func(v): _hush = v); await wait(1.15); him.says("h_8"); await say("h_8", him.head, 8.0); await wait(.5); tween(.8, func(v): _hush = 1.0 - v); him.quick = 4.0; await wait(.8); him.bow = 1.08; await wait(.35)
	Snd.play("blow", him.head, 7.0, "World", .5); await wait(.24); candle.out("", 0.0); him.gone(); _his_candle = false; candle.visible = false; lighter.visible = false; p.pulse = 116.0; await wait(2.2)
	_quilt_there(true); Snd.play("quilt_up", Vector3(0, .7, -.8), 7.0, "World", 1.0); tween(2.4, func(v): _pull = v, 2.3, 0.0); await wait(1.5); for h in p.hands: h.buzz(.35, .4)
	await wait(1.9); Snd.play("bed_down", Vector3(-.42, .55, -.10), 10.0, "World", .8); for h in p.hands: h.buzz(.5, .3)
	tween(.8, func(v): quilt.set_shader_parameter("bump", Vector4(-.42, -.46, .34, .17 * v))); await wait(3.4); p.pulse = 0.0; await wait(1.6)
	var ear: Vector3 = p.cam.global_transform * Vector3(-.16, -.02, .02); await say("h_7", ear, 1.0, .4); await wait(.35); p.dark(1.0); Snd.stop_all(.5); await wait(2.2)

# ---------------------------------------------------------------- the ways he moves, and the help the story needs

func say(id: String, who = null, vol := 3.0, ref := 1.0) -> void: Snd.play(id, who, vol - (4.0 if who is Node3D and who == handset else 0.0), "World", .35 if who is Node3D and who == handset else ref); await wait(maxf(Snd.length(id) - .2, .4))
func _until(done: Callable, most: float) -> void:
	var t := 0.0
	while is_inside_tree() and not done.call() and t < most: await get_tree().process_frame; t += get_process_delta_time()
## In his socks. You hear each foot where it comes down.
var _tread := 4.0
func _walk(to: Vector3, sec: float, vol: float) -> void:
	_tread = vol; var a := him.position; var y0 := him.rotation.y; var y1 := y0 + wrapf(atan2(to.x - a.x, to.z - a.z) - y0, -PI, PI); tween(minf(sec * .4, 1.0), func(k): him.rotation.y = lerpf(y0, y1, k)); await tween(sec, func(k): him.position = a.lerp(to, k)).finished
func _flicker(v: Array) -> void:
	Snd.play("lamp_flick", LAMP + Vector3(0, .25, 0), -6.0)
	for q in v: _lamp_on = q; await wait(.07)
func _knob() -> Vector3: return door.global_transform * Vector3(-.72, .98, 0)
func _busy(h: Hand) -> bool: return h == _lifting or h == candle.hand or h == lighter.hand or h in _grab
## What lies closest to your hand is what you get.
func _to_candle(h: Hand) -> float: return Geometry3D.get_closest_point_to_segment(h.grip(), candle.global_transform * Vector3(0, .02, 0), candle.tip()).distance_to(h.grip())
func _not_the_lighter(h: Hand) -> bool: return h == _lifting or h == candle.hand or h in _grab or _ringing or not lighter.want and _to_candle(h) < lighter.near_enough(h)
func _not_the_candle(h: Hand) -> bool: return h == _lifting or h == lighter.hand or h in _grab or lighter.want or lighter.near_enough(h) < _to_candle(h)

## Four fingers round the edge of the door. They go one after the other.
var _curl := 0.0
func _he_holds_the_door() -> void: _curl = 0.0; await wait(1.5); him.be("stand", Vector3(.71, 0, -3.54), -.10); him.bow = .22; him.stare = true; him.wide = .7; him.tilt = .12; _at_door = true
var _at_door := false
func _fingers_now() -> void:
	if not _at_door: return
	if _curl >= 1.0: _at_door = false; him.held.erase(0); return
	var o := smoothstep(0.0, 1.0, _curl); him.elbows[0] = Vector3(.35, -.45, -1.0); him.fists[0] = Hand.closed(lerpf(1.18, .10, o), lerpf(1.09, .20, o), lerpf(.88, .10, o), Him.REST_THUMB); var g := door.global_transform.orthonormalized()
	him.held[0] = Him.wrist(true, g * (EDGE + Vector3(.080 + .10 * o, 0, -.046 - .03 * o)), g.basis * Vector3(-1, .12, .06), g.basis * Vector3(0, 0, -1))

# ---------------------------------------------------------------- the quilt

var _pull := 0.0
var _lap: Dictionary
var _grab: Array = [null, null]                  # who has hold of it
var _where_: Array = [Vector3.ZERO, Vector3.ZERO]
var _firm := [0.0, 0.0]
var _torn := [false, false]                      # it was pulled out of that hand: open it first
var _gutter := 0.0
var _covers: Array[Node3D] = []
const FIST := [[-.31, .12], [.15, -.10]]

func _make_quilt() -> void:
	quilt = ShaderMaterial.new(); quilt.shader = load("res://episodes/meet_your_match/quilt.gdshader"); for k in ["a", "n", "r"]: quilt.set_shader_parameter("tex_" + k, load("res://art/dark_quilt_%s.png" % k))
	_lap = JSON.parse_string(FileAccess.get_file_as_string("res://episodes/meet_your_match/lap.json")); var lap := _lap; var im := Image.create(int(lap.w), int(lap.h), false, Image.FORMAT_RGH)
	for j in int(lap.h): for i in int(lap.w): im.set_pixel(i, j, Color(lap.under[j * int(lap.w) + i], lap.over[j * int(lap.w) + i], 0))
	quilt.set_shader_parameter("under", ImageTexture.create_from_image(im)); slit_mats.append(quilt)
	var n := Build.model(bedroom, "dark_quilt", quilt); _covers.append(n); for q: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): q.custom_aabb = AABB(Vector3(-1.2, -.1, -4.6), Vector3(2.4, 1.8, 5.0))
## How high the quilt is, there.
func _ground(x: float, z: float) -> float:
	var u := clampf((x - _lap.x0) / _lap.step, 0.0, _lap.w - 1.001); var v := clampf((z - _lap.z0) / _lap.step, 0.0, _lap.h - 1.001); var i := int(u); var j := int(v); var w := int(_lap.w); var y: Array = _lap.y; return lerpf(lerpf(y[j * w + i], y[j * w + i + 1], u - i), lerpf(y[(j + 1) * w + i], y[(j + 1) * w + i + 1], u - i), v - j)
## For your hands: the furniture, and the quilt with your legs in it, or your legs.
func _solid(q: Vector3, near_: float) -> Vector3:
	var push := solid.out(q, near_); if q.x < -.66 or q.x > .58 or q.z < -1.80 or q.z > .10 or _lap.is_empty(): return push
	var y := _ground(q.x, clampf(q.z, -1.70, -.16)) + near_ - (0.0 if _covers.size() > 0 and _covers[0].visible and _pull < .4 else .045)
	if q.y + push.y < y and q.y > y - .45: push.y = y - q.y
	return push
func _quilt_there(yes: bool) -> void: for n in _covers: n.visible = yes
func _holding() -> int: return _grab.filter(func(h): return h != null).size()
func _lets_go() -> void: for i in 2: if _grab[i]: (_grab[i] as Hand).clasp = PackedVector3Array(); _grab[i] = null; _torn[i] = true
## Take hold of it wherever you like, and lift it, or hang on to it.
func _quilt_now(dt: float) -> void:
	quilt.set_shader_parameter("pull", _pull)
	for i in 2:
		var h: Hand = p.hands[i]
		if _grab[i]:
			if not h.holding() or not h.seen: h.clasp = PackedVector3Array(); _grab[i] = null; Snd.play("cloth%d" % i, _where_[i], -8.0, "World", .7)
			else: _firm[i] = minf(_firm[i] + dt * 8.0, 1.0); quilt.set_shader_parameter("off%d" % i, (h.grip() - (_where_[i] as Vector3)).limit_length(.26))
		else:
			_firm[i] = maxf(_firm[i] - dt * 4.0, 0.0); if not h.holding(): _torn[i] = false
			if h.seen and h.holding() and not _torn[i] and _firm[i] <= 0.0 and _pull < 1.0 and _covers[0].visible and not _busy(h) and h.clasp.is_empty():
				var g := h.grip(); var y := _ground(g.x, g.z)
				if g.x > -.66 and g.x < .46 and g.z > -1.2 and g.z < -.02 and absf(g.y - y) < .10: _grab[i] = h; _where_[i] = Vector3(g.x, y, g.z); h.clasp = CLOTH; h.buzz(.25, .04); Snd.play("cloth%d" % i, g, -6.0, "World", .7)
		quilt.set_shader_parameter("at%d" % i, Vector4(_where_[i].x, _where_[i].y, _where_[i].z, smoothstep(0.0, 1.0, _firm[i])))
static var CLOTH: PackedVector3Array = Hand.closed(1.02, 1.55, .95, [Vector3(-.024, -.014, -.028), Vector3(-.036, -.040, -.046), Vector3(-.034, -.060, -.068), Vector3(-.022, -.068, -.088)])
## Something pushes from below.
func _bump(at: Vector2, high: float, i: int) -> void:
	Snd.play("bed_bump%d" % i, Vector3(at.x, .30, at.y), 8.0 + i, "World", 1.0); for h in p.hands: h.buzz(.35 + .2 * i, .16)
	tween(.11, func(v): quilt.set_shader_parameter("bump", Vector4(at.x, at.y, .13, high * v)), 0.0, 1.0, Tween.TRANS_QUAD, Tween.EASE_OUT); await wait(.13); tween(.42, func(v): quilt.set_shader_parameter("bump", Vector4(at.x, at.y, .13, high * v)), 1.0, 0.0); await wait(.45)
## It goes a hand's breadth further down the bed.
func _tug(by: float, sec: float) -> void:
	Snd.play("quilt_tug%d" % (randi() % 3), Vector3(0, .65, -1.2), 9.0, "World", 1.0); var a := _pull; if _holding() > 0: by *= .5; for h: Hand in _grab.filter(func(q): return q != null): h.buzz(.6, sec * .8)
	tween(sec, func(v): _pull = a + by * v, 0.0, 1.0, Tween.TRANS_QUAD, Tween.EASE_OUT); await wait(sec)
## Two hands over the end of the bed, and then the brim of a hat.
var _at_end := false
func _he_has_the_quilt() -> void: him.be("stand", Vector3(-.10, 0, -2.42), 0.0); him.crouch = 1.16; him.bow = .50; him.stare = true; him.wide = .8; him.quick = 1.8; _at_end = true; _reach = 0.0; Snd.play("cloth0", Vector3(0, .55, -1.85), 6.0, "World", .9); tween(.9, func(v): _reach = v); await wait(.9); him.crouch = .98
var _reach := 0.0
func _hands_now() -> void:
	if not _at_end: return
	if _pull > 1.2: _at_end = false; him.held.clear(); return
	for i in 2: var s := 1.0 if i == 0 else -1.0; him.elbows[i] = Vector3(s * .8, -.6, -.3); him.fists[i] = Hand.closed(.34, 1.02, .50, Him.REST_THUMB); him.held[i] = Him.wrist(i == 0, Vector3(-.10 + .17 * s, lerpf(.36, .535, _reach), -1.895 - minf(_pull, .42)), Vector3(-.12 * s, .92, .40), Vector3(0, .40, -.92))

# ---------------------------------------------------------------- the telephone. It is part of your head for as long as somebody is talking, so that you have both hands for the lighter

var _ringing := false
var _stuck := 0.0
var _stuck_from := Transform3D.IDENTITY
var _side := 1.0
var _back := 0.0
var _back_from := Transform3D.IDENTITY
var _lifting: Hand
var _held_for := 0.0
func _answered(most: float) -> void:
	await _until(func(): return _stuck >= 1.0, most)
	if _stuck <= 0.0: _to_the_ear(_lifting)
	_ringing = false; await wait(.8)
func _cradle() -> Transform3D: return phone.global_transform * Transform3D(Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0)), Vector3(0, .1125, -.026))
func _ring() -> void:
	while _ringing and is_inside_tree(): Snd.play("phone_ring", phone, 1.0, "World", .9); await wait(3.4)
func _to_the_ear(h: Hand) -> void:
	var cam: Transform3D = p.cam.global_transform.orthonormalized(); _side = 1.0 if h == null else (signf((cam.affine_inverse() * h.grip()).x) if absf((cam.affine_inverse() * h.grip()).x) > .05 else (-1.0 if h.left else 1.0))
	_stuck = .001; _back = 0.0; _stuck_from = cam.affine_inverse() * handset.global_transform.orthonormalized(); if h: h.clasp = PackedVector3Array()
	_lifting = null
func _hang_up() -> void: _stuck = 0.0; _back = .001; _back_from = handset.global_transform.orthonormalized()
var phone_mat: ShaderMaterial
var _seen := 0.0                                 # while it rings in the dark you can just make it out
func _phone_now(dt: float) -> void:
	_seen = move_toward(_seen, 1.0 if _ringing and _adapt > .0 else 0.0, dt / 2.0); phone_mat.set_shader_parameter("glint", _seen * (.85 + .30 * sin(_now * 3.0)))
	if _back > 0.0:
		_back += dt / .55; handset.global_transform = _back_from.interpolate_with(_cradle(), smoothstep(0.0, 1.0, minf(_back, 1.0))).translated(Vector3(0, .12 * sin(minf(_back, 1.0) * PI), 0))
		if _back >= 1.0: _back = 0.0; handset.global_transform = _cradle(); Snd.play("phone_up", phone, -4.0, "World", .7, .9)
	elif _stuck > 0.0:
		_stuck = minf(_stuck + dt / .30, 1.0); var cam: Transform3D = p.cam.global_transform.orthonormalized(); var cup := Vector3((EAR.x + .020) * _side, EAR.y, EAR.z); var y := (cup - Vector3(MOUTH.x * _side, MOUTH.y, MOUTH.z)).normalized(); var z := Vector3(-_side, 0, 0); z = (z - y * z.dot(y)).normalized()
		handset.global_transform = cam * _stuck_from.interpolate_with(Transform3D(Basis(y.cross(z), y, z), cup - y * .082), smoothstep(0.0, 1.0, _stuck))
	elif _lifting:
		_held_for += dt; Grasp.settle(handset, _lifting.carry() * Grasp.hold("phone", _lifting.left), dt)
		if _held_for > .55 and (not _lifting.holding() or _held_for > 1.6 or handset.global_position.distance_to(p.eye()) < .34): _to_the_ear(_lifting)
	elif _ringing:
		for h in p.hands:
			if h.seen and h.holding() and not _busy(h) and h.grip().distance_to(handset.global_position) < .17:
				if h == lighter.hand: lighter.put_back()
				_lifting = h; _held_for = 0.0; Grasp.taken(handset, h, "phone"); h.buzz(.4, .05); Snd.play("phone_up", phone, 0.0, "World", .7); break
	var a := phone.global_transform * Vector3(-.080, .012, -.070); var b := handset.global_transform * Vector3(0, -.116, -.008); var pts := PackedVector3Array(); var L := a.distance_to(b); var sag := sqrt(maxf(.62 * .62 - L * L, 0.0)) * .40; var pc := phone.global_position
	for i in 16:
		var t := i / 15.0; var q := a.lerp(b, t) + Vector3(0, -4.0 * sag * t * (1.0 - t), 0)
		if absf(q.x - pc.x) < .30 and absf(q.z - pc.z) < .20: q.y = maxf(q.y, _phone_top + .007)
		pts.append(q)
	cord.set_shader_parameter("pts", pts)


# ================================================================ every frame

func _process(dt: float) -> void:
	if bedroom == null: return
	_now += dt; _phone_now(dt); _quilt_now(dt); _fingers_now(); _hands_now(); _wall_now(); _his_things(); _lights(dt)
	if candle.lit and not _his_candle: candle.left = maxf(candle.left - dt / 300.0, .02)
	if _gutter > 0.0: candle.low = clampf(1.0 - .80 * _gutter + .30 * _gutter * sin(_now * 9.0) * sin(_now * 5.3), .06, 1.0); candle.air = Vector3(.5, .1, 1.2) * _gutter
	for q in slit_mats: q.set_shader_parameter("body", Vector4(him.position.x, him.position.z, 1.80, .20) if _shadow and him.pose == "stand" else Vector4(0, -50, 1.75, .20))

## The candle in his left hand, and your lighter in his right. Then a finger to his lips.
var _his_candle := false
func _his_things() -> void:
	candle.taken = null
	if not _his_candle: return
	var g := him.global_transform; him.fists[0] = Grasp.fingers("candle"); him.held[0] = g * Him.wrist(true, Vector3(.130, 1.010, .600), Vector3(-.62, .10, .55), Vector3(.55, .0, .62)); candle.taken = him.hands[0].carry() * Grasp.hold("candle", true)
	var hold := Grasp.hold("lighter", false); var b := Him.wrist(false, Vector3.ZERO, Vector3(.66, .02, .75), Vector3(-.74, .12, .66)).basis; var there := g.affine_inverse() * candle.tip() - b * (hold * (Lighter.WICK + Vector3(0, .004, 0))); var low := Vector3(-.30, .86, .46)
	var at := low.lerp(there, smoothstep(0.0, 1.0, _his)); him.fists[1] = Grasp.fingers("lighter_down"); var t := Transform3D(b, at)
	him.elbows[1] = Vector3(-1.0, -.35, .10).lerp(Vector3(-.30, -1.0, .45), smoothstep(0.0, 1.0, _hush)); him.twist = .38 * smoothstep(0.0, 1.0, _hush)          # out to the side, and then right under his hand, with that shoulder forward
	if _hush > 0.0:
		him.fists[1] = SHH; var q := Him.wrist(false, Vector3.ZERO, Vector3(.40, .88, .10), Vector3(-.62, .18, .76)); var lips := g.affine_inverse() * (him.head.global_transform * Vector3(.004, -.066, .128)); t = Him._between(Transform3D(b, low), Transform3D(q.basis, lips - q.basis * (SHH[9] + Vector3(0, -.004, .012))), smoothstep(0.0, 1.0, _hush), false)
	him.held[1] = g * t; lighter.visible = _hush <= 0.0 and _his > .02; lighter.taken = him.hands[1].carry() * hold
static var SHH: PackedVector3Array = Hand.bent([[.10, .06, .04], [1.25, 1.62, .85], [1.32, 1.62, .85], [1.36, 1.60, .85]], [Vector3(-.024, -.014, -.028), Vector3(-.036, -.040, -.046), Vector3(-.030, -.060, -.066), Vector3(-.014, -.068, -.082)])

## One lamp with shadows, wherever the light happens to be. Your hands and what is in them are too close to it and have one of their own.
func _lights(dt: float) -> void:
	var at := LAMP + Vector3(0, .268, 0); var power := 2.7 * _lamp_on; var tint := Color(1.0, .76, .48); var hand_at := at; var hand_power := .55 * _lamp_on
	var c := candle.bright(); var f := lighter.bright()
	if c > 0.0: at = candle.tip() + Vector3(0, .030, 0); power = (.20 if _his_candle else .72) * c; var stands := candle.hand == null and not _his_candle; hand_at = candle.tip() + Vector3(0, .32 if stands else .05, .02); hand_power = (.10 if _his_candle else (.62 if stands else .20)) * c; tint = Color(1.0, .60, .28)
	elif f > 0.0: at = lighter.tip + Vector3(0, .030, 0); power = .42 * f; hand_at = lighter.tip + Vector3(0, .05, .02); hand_power = .16 * f; tint = Color(1.0, .60, .28)
	elif lighter.flash > 0.0: var bit := lighter.flash * (.62 + .38 * sin(lighter.flash * 41.0)); at = lighter.flash_at; power = 1.45 * bit; hand_at = at; hand_power = .24 * bit; tint = Color(1.0, .87, .70)
	lamp.visible = power > .002; lamp.position = at; lamp.light_energy = power; lamp.light_color = tint; near.visible = hand_power > .002; near.position = hand_at; near.light_energy = hand_power; near.light_color = tint; far.visible = power > .002; far.light_energy = (.16 if _his_candle else .020) * power; far.light_color = tint
	if _his_candle: var d: Vector3 = p.eye() - at; d.y = 0.0; at += d.limit_length(.022); lamp.position = at                               # on his face, not under it
	shade_mat.set_shader_parameter("through", 2.4 * _lamp_on)
	var bright := clampf(power, 0.0, 1.5); _adapt = move_toward(_adapt, 1.0 if bright < .02 else 0.0, dt / (6.0 if bright < .02 else .5)); env.ambient_light_color = Color(.030, .034, .046).lerp(Color(.026, .019, .015), clampf(bright, 0.0, 1.0)); env.ambient_light_energy = lerpf(.60, 4.0, _adapt) if bright < .02 else 1.0
	for s in slit_mats: s.set_shader_parameter("street", .55 if bright < .02 else .40)

# ================================================================ building it

func _build() -> void:
	var we := WorldEnvironment.new(); env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(.075, .056, .040); we.environment = env; add_child(we)
	bedroom = Node3D.new(); add_child(bedroom)
	var vp := get_viewport(); var size := vp.positional_shadow_atlas_size; var quad := vp.positional_shadow_atlas_quad_0; vp.positional_shadow_atlas_size = 4096; vp.positional_shadow_atlas_quad_0 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1          # one light, and all the sharpness for it
	tree_exiting.connect(func(): vp.positional_shadow_atlas_size = size; vp.positional_shadow_atlas_quad_0 = quad)
	lamp = OmniLight3D.new(); add_child(lamp); lamp.omni_range = 7.5; lamp.omni_attenuation = 1.75; lamp.shadow_enabled = true; lamp.shadow_bias = .04; lamp.shadow_normal_bias = 1.0; lamp.light_cull_mask = 1; lamp.shadow_caster_mask = 1; lamp.light_specular = .5
	near = OmniLight3D.new(); add_child(near); near.omni_range = 2.5; near.omni_attenuation = .9; near.light_cull_mask = 2; near.light_specular = .4
	far = OmniLight3D.new(); add_child(far); far.omni_range = 6.0; far.omni_attenuation = .5; far.light_specular = 0.0
	_bedroom()
	lighter = Lighter.new(); add_child(lighter); lighter.setup(p, _mat("dark_lighter"), Transform3D(Basis(Vector3.UP, .55), LIGHTER)); lighter.busy = _not_the_lighter; candle.busy = _not_the_candle
	him = Him.new(); add_child(him); him.setup(p, func(id): return _mat(id)); him.stepped.connect(func(at: Vector3): Snd.play("sock%d" % (randi() % 4), at + Vector3(0, .05, 0), _tread, "World", 1.1))
	add_child(stir); stir.him = him; stir.room = AABB(Vector3(-1.8, .06, -3.0), Vector3(3.5, 1.0, 3.2)); stir.lit = func() -> bool: return _lamp_on > .3
	_loops = {"rain": Snd.play("window_rain_loop", Vector3(-1.8, 1.4, -1.4), -9.0, "World", 1.0), "clock": Snd.play("clock_loop", CLOCK, -12.0, "World", 1.0)}

func _mat(id: String, shade := "", tint := Vector3.ONE) -> ShaderMaterial:
	var q := ShaderMaterial.new(); q.shader = load("res://episodes/meet_your_match/night.gdshader")
	for k in ["a", "n", "r"]: q.set_shader_parameter("tex_" + k, load("res://art/%s_%s.png" % [id, k]))
	if shade != "": q.set_shader_parameter("shade", load("res://art/%s.png" % shade))
	q.set_shader_parameter("tint", tint); q.set_shader_parameter("street", 0.0); return q
func _in_bed(id: String, shade := "", tint := Vector3.ONE) -> ShaderMaterial: var q := _mat(id, shade, tint); slit_mats.append(q); return q

func _bedroom() -> void:
	var paper := _in_bed("bedpaper", "dark_shade"); var w: float = ROOM[1] - ROOM[0]; var d: float = ROOM[3] - ROOM[2]; var x0: float = DOOR[0] - ROOM[0]; var x1: float = DOOR[1] - ROOM[0]; var u0: float = WINDOW[0] - ROOM[2]; var u1: float = WINDOW[1] - ROOM[2]; var y0: float = WINDOW[2]; var y1: float = WINDOW[3]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); _side_of(st, "back", Rect2(0, 0, w, TALL), 1.2); _side_of(st, "right", Rect2(0, 0, d, TALL), 1.2)
	for q in [Rect2(0, 0, x0, TALL), Rect2(x1, 0, w - x1, TALL), Rect2(x0, DOOR[2], x1 - x0, TALL - DOOR[2])]: _side_of(st, "front", q, 1.2)
	for q in [Rect2(0, 0, d, y0), Rect2(0, y0, u0, y1 - y0), Rect2(u1, y0, d - u1, y1 - y0), Rect2(0, y1, d, TALL - y1)]: _side_of(st, "left", q, 1.2)
	_wall(st, paper); st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); _side_of(st, "floor", Rect2(0, 0, w, d), 1.0); _wall(st, _in_bed("carpet", "dark_shade")); st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); _side_of(st, "ceiling", Rect2(0, 0, w, d), 2.0); _wall(st, _in_bed("clinic_plaster", "dark_shade", Vector3(1.0, .97, .90)))
	var all: Node3D = load("res://art/dark_room.glb").instantiate(); var rm := _in_bed("dark_room"); for k in ["mesh", "door", "key"]: var q := _node(all, k, rm, bedroom); if k == "door": door = q
	all.free(); Build.model(bedroom, "dark_bed", _in_bed("dark_bed")); _make_quilt(); hung = Build.model(bedroom, "him_hung", _in_bed("him_hung", "", Vector3.ONE * 1.5)); hung.position = HOOK
	all = load("res://art/dark_table.glb").instantiate(); var tm := _in_bed("dark_table"); shade_mat = _in_bed("dark_table"); _node(all, "table", tm, bedroom).position = TABLE; _node(all, "lamp", tm, bedroom).position = LAMP; var sh := _node(all, "shade", shade_mat, bedroom); var mid := sh.get_aabb().get_center(); sh.position = LAMP - Vector3(mid.x, 0, mid.z); sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	phone_mat = _in_bed("dark_table"); phone = _node(all, "phone", phone_mat, self); handset = _node(all, "handset", phone_mat, self); var c := _node(all, "clock", tm, bedroom); c.transform = Transform3D(Basis(Vector3.UP, .10), CLOCK); var b := _node(all, "book", tm, bedroom); b.transform = Transform3D(Basis(Vector3.UP, .22), Vector3(.930, TOP, .125))
	candle = Candle.new(); add_child(candle); candle.setup(p, all, _mat("dark_table"), CANDLE); all.free()
	dial = c; var dm := ShaderMaterial.new(); dm.shader = load("res://episodes/meet_your_match/dial.gdshader"); var q := QuadMesh.new(); q.size = Vector2(.096, .096); Build.mesh(c, q, Vector3(0, .066, .0225), dm)
	var pm := ShaderMaterial.new(); pm.shader = load("res://episodes/meet_your_match/pane.gdshader"); var g := QuadMesh.new(); g.size = Vector2(WINDOW[1] - WINDOW[0], WINDOW[3] - WINDOW[2]); var pn := Build.mesh(bedroom, g, Vector3(ROOM[0] - .075, (y0 + y1) * .5, (WINDOW[0] + WINDOW[1]) * .5), pm); pn.rotation.y = PI * .5
	cord = ShaderMaterial.new(); cord.shader = load("res://episodes/no_vacancy/cord.gdshader"); cord.set_shader_parameter("pts", PackedVector3Array()); var cm := Build.mesh(self, _coil(), Vector3.ZERO, cord); cm.top_level = true; cm.custom_aabb = AABB(Vector3(-9, -3, -9), Vector3(18, 12, 18))
	solid.rooms = [AABB(Vector3(ROOM[0], 0, ROOM[2]), Vector3(w, TALL, d))]; solid.block(Vector3(-.72, 0, -1.80), Vector3(.52, .53, .36)); solid.block(Vector3(.60, 0, -.22), Vector3(1.02, TOP, .22))

func _wall(st: SurfaceTool, mat: Material) -> void: st.generate_tangents(); Build.mesh(bedroom, st.commit(), Vector3.ZERO, mat)
func _node(all: Node3D, id: String, mat: Material, to: Node3D) -> MeshInstance3D: var q: MeshInstance3D = all.find_child(id, true, false); q.get_parent().remove_child(q); q.owner = null; to.add_child(q); q.material_override = mat; return q
## One side of the bedroom, or a piece of it, in metres from its lower left corner as you look at it. The shade in the corners was worked out beforehand.
func _side_of(st: SurfaceTool, which: String, q: Rect2, size: float) -> void:
	var w: float = ROOM[1] - ROOM[0]; var d: float = ROOM[3] - ROOM[2]; var a := .05; var g := .10; var b := a + w + g; var o: Vector2 = {"front": Vector2(a, a), "back": Vector2(a, a + TALL + g), "floor": Vector2(a, a + 2 * TALL + 2 * g), "ceiling": Vector2(b, a), "left": Vector2(b, a + d + g), "right": Vector2(b, a + d + TALL + 2 * g)}[which]
	var c: Vector3 = {"front": Vector3(ROOM[0], 0, ROOM[2]), "back": Vector3(ROOM[0], 0, ROOM[3]), "floor": Vector3(ROOM[0], 0, ROOM[2]), "ceiling": Vector3(ROOM[0], TALL, ROOM[2]), "left": Vector3(ROOM[0], 0, ROOM[2]), "right": Vector3(ROOM[1], 0, ROOM[2])}[which]; var u := Vector3.BACK if which in ["left", "right"] else Vector3.RIGHT; var v := Vector3.BACK if which in ["floor", "ceiling"] else Vector3.UP
	var n: Vector3 = {"front": Vector3.BACK, "back": Vector3.FORWARD, "floor": Vector3.UP, "ceiling": Vector3.DOWN, "left": Vector3.RIGHT, "right": Vector3.LEFT}[which]; var up := which in ["floor", "ceiling"]
	for i in ([0, 2, 1, 0, 3, 2] if u.cross(v).dot(n) > 0.0 else [0, 1, 2, 0, 2, 3]): var l: Vector2 = q.position + q.size * [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)][i]; st.set_normal(n); st.set_uv(Vector2(l.x, l.y if up else -l.y) / size); st.set_uv2((o + l) / 10.0); st.add_vertex(c + u * l.x + v * l.y)
func _coil() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 461: for k in 7: st.set_uv(Vector2(k / 6.0, i / 460.0)); st.set_normal(Vector3.UP); st.add_vertex(Vector3.ZERO)
	for i in 460: for k in 6: for q in [[0, k], [0, k + 1], [1, k], [0, k + 1], [1, k + 1], [1, k]]: st.add_index((i + q[0]) * 7 + q[1])
	return st.commit()

func _put_phone(at: Vector3, yaw: float) -> void:
	_phone_top = at.y; phone.transform = Transform3D(Basis(Vector3.UP, yaw), at); _stuck = 0.0; _back = 0.0; _lifting = null; handset.global_transform = _cradle()
var _phone_top := TOP

## Straight to a later part, for testing.
func _jump_to() -> void: p.dark(0.0); _lamp_on = 0.0
func _burn_down(k: String) -> void:
	if k == "call": return
	candle.light(); lighter.may = false; candle.left = {"down": .80, "door": .65, "hook": .55, "under": .40, "again": .25, "dark": .05, "face": .05}[k]
	if k in ["down", "door"]: return
	door.rotation.y = .40
	if k == "hook": return
	hung.visible = false; door.rotation.y = 0.0; Snd.stop(_loops.clock)
	if k == "under": return
	_pull = 2.45; _quilt_there(false)
	if k == "again": return
	candle.out(""); candle.may_hold = false
