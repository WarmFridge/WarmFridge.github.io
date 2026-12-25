extends Episode
## MEET YOUR MATCH. Nyctophobia, about six minutes.
##
## The power goes. Ruth from across the road says it is only your house: the breaker, down in the basement. You have seven matches. He only moves while they are out, and nobody says so.
## You move in the dark too: every time a match dies you feel your way on, and the next one shows you where you have got to. Nobody ever slides you through a room.
## Two places in one frame, and only one of them there at a time. The bedroom: you sit against the headboard at the origin and look along -z at the chest of drawers, with the window in the left wall.
## The basement: you stand at the origin with the breaker box in front of you. The wall it hangs on stops on your left, and the stairs go up on your right. Everything is lit by one flame at a time.

const ROOM := [-1.95, 1.85, -3.35, .36]          # left, right, front, back: the same as in tools/build_dark_props.py
const TALL := 2.45
const DOOR := [.55, 1.35, 2.02]
const WINDOW := [-1.92, -.88, .82, 2.02]
const TOP := .62
const EYE := Vector3(0, 1.28, 0)
const TABLE := Vector3(.81, 0, 0)
const LAMP := Vector3(.925, TOP, -.115)
const PHONE := Vector3(.735, TOP, .055)
const CLOCK := Vector3(-.36, .9215, -3.07)
const HOOK := Vector3(-1.102, .036, -2.712)
const YARD := Vector3(-7.5, -2.4, -3.5)
const DOWN := Vector3(1.9, -2.2, -5.2)
const HOLD_UP := Vector3(4.34, Cellar.UP + 1.50, -.14)       # the top of the stairs
const STAND := Vector3(0, 1.50, 0)               # at the breaker box
const BOARD := Vector3(.10, 1.36, -.62)
const PHONE2 := Vector3(.62, Cellar.BENCH, -.43)
const PHONE2_YAW := -.45
const SEAT := Vector3(-1.62, .49, -1.60)
const AWAY := -2.35                              # from there, with his back to you
const CORNER := Vector3(-.30, 0, -1.02)
const BESIDE := Vector3(.60, 0, .14)
const EAR := Vector3(.078, -.026, .082)
const MOUTH := Vector3(.034, -.100, -.052)

var env: Environment
var bedroom: Node3D
var cellar: Cellar
var street: Node3D
var board: Board
var him: Him
var m: Matches
var stir := Stir.new()                           # whoever is about
var solid := Solid.new()
var deep: Solid
var lamp: OmniLight3D                            # the only one with shadows
var near: OmniLight3D                            # the same flame again, only for what is right next to it
var far: OmniLight3D                             # what the walls give back
var shade_mat: ShaderMaterial
var hung: Node3D
var phone: Node3D
var handset: Node3D
var cord: ShaderMaterial
var slit_mats: Array[ShaderMaterial] = []

var _now := 0.0
var _loops := {}
var _at := "bed"                                 # bed, stairs, box, street
var _lamp_on := 1.0                              # the one by the bed
var _bulb := 0.0                                 # and the one in the basement
var _halt := 0.0                                 # a spark makes him stop in his tracks
var _adapt := 0.0                                # your eyes get used to it
var _his := 0.0                                  # his own match
var _his_flame: Flame
var _his_stick: MeshInstance3D
var _his_mat: ShaderMaterial
var _left := 7
var _blown := false

func run() -> void:
	_build()
	p.wants_out.connect(func(): set_process(false))
	p.place(EYE, Vector3.FORWARD, Vector3.UP); p.limits = AABB(); p.lids(1.0); p.pulse = 60.0; p.breathing = true; Snd.muffle(20000.0)
	for h in p.hands: h.tone("brown"); h._mesh.layers = 2; h.stick = .004
	_be_at("bed")
	if from != "": _jump_to()
	await prepare()
	var parts := {"": _evening, "call": _ruth, "stairs": _to_the_stairs, "box": _at_the_box, "home": _somebody_answers, "legs": _on_the_stairs, "fuse": _he_brings_one, "chair": _in_the_chair, "again": _ruth_again, "corner": _round_the_corner, "let": _let_me, "end": _across}
	var on := false
	const NOISE := {"": .0, "call": .12, "stairs": .28, "box": .38, "home": .50, "legs": .58, "fuse": .64, "chair": .70, "again": .80, "corner": .88, "let": 1.0, "end": 1.0}
	for k: String in parts:
		if k == from: on = true
		if on: stir.level = NOISE[k]; await (parts[k] as Callable).call()
		if not is_inside_tree(): return
	finished.emit()

# ================================================================ the story

## 1. Your own bedroom. Then the house runs down.
func _evening() -> void:
	p.dark(1.0); p.tween_dark(1.0, 0.0, 2.5); await wait(3.4); Snd.play("far_pot", YARD, 2.0, "World", 1.4); await wait(3.4)                    # that was in the yard, and it could be the wind
	await _flicker([.35, 1.0]); await wait(3.0); await _flicker([.5, 1.0, .25, .9]); await wait(1.6)
	Snd.play("big_switch", DOWN, 6.0, "World", 1.6); _lamp_on = 0.0; Snd.play("lamp_click", LAMP, -12.0); _loops.clock.gain = -3.0; _loops.rain.gain = -3.0; p.pulse = 70.0; stir.where = "downstairs"
	await wait(1.9); stir.now("far_shuf1", DOWN, 3.0); await wait(1.7); await _strike(); await _until(func(): return m.fire <= 0.0, 4.5)

## Ruth, from across the road.
func _ruth() -> void:
	_ringing = true; _ring(); await _answered(15.0)
	await say("r_1", handset); await wait(.6); await say("r_2", handset); await wait(1.2); await say("r_3", handset); await wait(.4); await say("r_31", handset); await wait(.5); await say("r_32", handset); await wait(.3); stir.now("far_pane", DOWN + Vector3(-1, 0, 0), 7.0); await wait(1.3); await say("r_4", handset); await wait(.5); _hang_up()
	await _burnt_out(); stir.where = ""; await wait(.8); stir.now("far_drawer", DOWN, 6.0); await wait(2.3); stir.now("board1", Vector3(1.0, .0, -3.9), -3.0); await wait(1.5); stir.now("shuf1", Vector3(-.2, .05, -2.9), -4.0); await wait(1.2); stir.now("robe1", HOOK + Vector3(0, 1.2, .15), 0.0); p.pulse = 80.0; await wait(1.9)

## 2. The top of the basement stairs.
func _to_the_stairs() -> void:
	p.tween_dark(0.0, 1.0, .5); for i in 3: Snd.play("sock%d" % i, EYE + Vector3(.2 * (i % 2), -1.2, -.2), 1.0); await wait(.62)
	_be_at("stairs"); await wait(.2); Snd.play("bedroom_knob", HOLD_UP + Vector3(-.2, -.45, -.1), 2.0); await wait(.9); Snd.play("bedroom_door", HOLD_UP + Vector3(-.2, -.2, -.1), 0.0); await wait(3.0); Snd.play("sock1", HOLD_UP + Vector3(0, -1.4, 0), 0.0); await wait(.7); Snd.play("bedroom_shut", HOLD_UP + Vector3(.35, -.4, 0), -2.0)
	p.tween_dark(1.0, 0.0, .8); _loops.under = Snd.play("tin_loop", Vector3(-2.2, 1.6, -2.6), -26.0, "World", 1.2); await wait(.8); stir.now("far_thing", Vector3(.6, .3, 1.2), 7.0); await wait(2.2); stir.where = "room"; await _strike(); await _until(func(): return m.fire <= 0.0, 6.0)
	if m.fire > 0.0:                                                                                     # a draught comes up from below
		Snd.play("h_wind1", Vector3(2.6, 1.4, -.1), 0.0, "World", 1.5); tween(.7, func(v): m.draught = Vector3(4.2, .4, 0) * v, 0.0, 1.0); await wait(1.0)
		if m.fire > 0.0: m.snuff()
		m.draught = Vector3.ZERO
	stir.where = ""; await wait(.8); stir.now("shuf3", Vector3(1.9, .6, .6), 2.0); await wait(1.3)

## 3. Eleven steps down. You stop. Then there is one more.
func _at_the_box() -> void:
	p.pulse = 84.0
	for i in 9:
		Snd.play("tread%d" % (i % 8), p.eye() + Vector3(-.15, -1.45, .1 * (i % 2)), -1.0, "World", 1.0, .92); await wait(.66)
		if i == 3: p.tween_dark(0.0, 1.0, .5)
		if i == 6: stir.now("board2", HOLD_UP + Vector3(.3, -1.4, 0), 6.0)                                 # and the landing, after you have left it
	_be_at("box"); Snd.play("sock2", Vector3(0, .05, 0), 0.0); await wait(.6); Snd.play("sock3", Vector3(0, .05, 0), 0.0); p.tween_dark(1.0, 0.0, .8); await wait(1.5); Snd.play("tread5", Cellar.step_at(9), 3.0, "World", 1.5); p.pulse = 92.0
	await wait(1.7); stir.now("shuf0", Cellar.step_at(9) + Vector3(.5, 0, 0), 6.0); await wait(1.5); stir.where = "above"; m.life = 19.0; await _strike(); await _burnt_out(); stir.where = ""

## In the dark: the telephone down here rings, and somebody upstairs picks it up as well.
func _somebody_answers() -> void:
	await wait(.6); stir.now("far_shuf1", Vector3(2.4, 2.6, 1.2), 5.0); await wait(1.2); _ringing = true; _ring(); await _answered(12.0); Snd.play("extension", handset, 2.0); await wait(.8); await say("r_5", handset); Snd.play("man_in", handset, 0.0); await wait(1.4)
	await say("h_1", handset, 5.0); await wait(.4); await say("r_6", handset); await say("r_7", handset); Snd.play("extension", handset, -2.0); await wait(.8); Snd.play("man_line", handset, 3.0); await wait(3.4); Snd.play("extension", handset, 3.0); await wait(.4); _hang_up(); p.pulse = 104.0; await wait(.8)
	stir.now("far_drag", Vector3(-1.6, 2.6, .9), 9.0); await wait(3.0); await _halted(); stir.now("far_plate", Vector3(-1.0, 2.6, .6), 10.0); await wait(1.9)                              # something heavy, and then something that was in the way
	for i in 4: await _halted(); Snd.play("board%d" % (i % 3), Vector3(-1.0, 2.5, .6).lerp(Vector3(4.6, 2.5, .8), i / 3.0), 3.0, "World", 1.4); await wait(.95)
	Snd.play("bedroom_knob", cellar.door.global_position + Vector3(0, 1, -.4), 5.0); await wait(.8); Snd.play("bedroom_door", cellar.door.global_position + Vector3(0, 1, -.4), 5.0, "World", 1.0, 1.15); tween(2.6, func(v): cellar.door.rotation.y = -PI * .5 + v, 0.0, 1.35); await wait(1.7)
	await say("h_2", Vector3(4.4, 3.8, -.1), 9.0); await wait(1.0); await say("h_3", Vector3(4.2, 3.7, -.1), 9.0); await wait(1.2)

## 4. Between the ceiling and the stairs.
func _on_the_stairs() -> void:
	him.be("stand", Cellar.step_at(10), -PI * .5); him.stare = true
	for i in range(9, 4, -1):
		if i == 7: stir.now("bricks0", Cellar.step_at(i) + Vector3(0, 1.0, -.4), 5.0)
		await _tread(i, 1.05)
	await wait(.6); stir.where = "him"; await _strike(); stir.where = ""; _breathes(null, 2.0); await _burnt_out()

## In the dark: he comes down the rest of them, and right up to you.
func _he_brings_one() -> void:
	await wait(.5)
	for i in range(4, 0, -1): await _tread(i, .95)
	him.position.y = 0.0; await steps(Vector3(1.20, 0, .10), 1, .8, 3.0); await _halted(); cellar.jars_fall(); Snd.play("jars_fall", Vector3(1.12, .5, -.30), 4.0, "World", 1.0); p.pulse = 124.0; for h in p.hands: h.buzz(.4, .06)
	await wait(3.0); await _halted(); stir.now("on_glass0", Vector3(1.1, .02, 0), 5.0); await wait(1.0); await _halted(); stir.now("on_glass1", Vector3(.95, .02, .15), 5.0); await wait(.5)                   # in his socks
	await steps(Vector3(.62, 0, .34), 2, .8, 2.0); him.face_you(); him.tilt = .12; p.pulse = 116.0; await wait(.7)
	await say("h_4", him.head, 5.0); board.he_pulls(); await wait(1.0); board.offer(); await wait(.9); Snd.play("robe0", him, 1.0); him.rotation.y = PI
	await steps(Vector3(-.62, 0, .30), 3, .75, 2.0); await steps(Vector3(-1.05, 0, -1.10), 3, .8, 2.0); await _halted(); Snd.play("chair_drawn", Vector3(-1.62, .2, -1.5), 6.0, "World", 1.2); cellar.put_chair(Vector3(SEAT.x, 0, SEAT.z), AWAY); await wait(2.4); him.be("sit", SEAT, AWAY); him.nod = .10; Snd.play("chair_sat", SEAT, 4.0, "World", 1.2); await wait(1.0); cellar.tin_goes(); await wait(.5)

## 5. There is a new fuse on the bench, and somebody on the chair.
func _in_the_chair() -> void: await _strike(); cellar.tin_comes(); await _burnt_out(); p.pulse = 108.0

## In the dark: Ruth again. Somebody does not want you to say anything.
func _ruth_again() -> void:
	await wait(.6); Snd.play("chair_sat", SEAT, 5.0, "World", 1.2, 1.1); him.gone(); await wait(.8); stir.now("scurry0", Vector3(-1.2, .05, .5), 4.0); await wait(1.2); _ringing = true; _ring(); await _answered(12.0)
	stir.now("shuf2", Vector3(-1.3, .05, 1.0), 5.0); await say("r_8", handset); stir.now("drags0", Vector3(.2, .05, 1.7), 6.0); await wait(.6); await say("r_9", handset); stir.now("shuf4", Vector3(.9, .05, 1.0), 6.0); await wait(1.5)
	await say("r_10", handset); stir.now("small1", Vector3(-.05, .95, -.32), 5.0); await wait(1.0); stir.now("shuf3", Vector3(-.40 * _side, .05, .45), 6.0); await wait(1.2); Snd.play("shush", p.cam.global_transform * Vector3(-.13 * _side, .0, .03), 5.0, "World", .35); p.pulse = 124.0; await wait(1.3); Snd.play("r_11", handset, 3.0); await wait(.9)
	Snd.play("cord_pulled", handset, 5.0, "World", .4); _hang_up(); for h in p.hands: h.buzz(.5, .08)
	await wait(1.0); stir.now("pipe2", Vector3(.4, 1.93, -.30), 6.0); await wait(1.6); await _halted(); board.he_fits(); await wait(.4)
	for i in 3: Snd.play("sock%d" % i, Vector3(-.35 - .1 * i, .05, .1 - .55 * i), 2.0, "World", 1.0); await wait(.7)
	await _halted(); stir.now("bricks1", Vector3(-.32, 1.3, -.66), 6.0); _he_looks_round(); await wait(1.5); stir.where = "him"

## 6. He looks round the corner of the wall, an arm's length away.
func _round_the_corner() -> void:
	await _strike(); stir.where = ""; _breathes(null, 3.0); await _burnt_out(); await wait(1.0)
	if not _blown:                                                                                       # he does it for you, and for as long as it holds you hear how close he is
		him.held.clear(); him.be("reach", Vector3(.62, 0, -.12), PI); him.rotation.y = PI + .35; him.stare = true; him.tilt = .14; board.he_pushes(); await wait(.2); await _it_blows()
	await wait(1.1); him.gone(); stir.now("scurry1", Vector3(-.9, .05, .5), 8.0); await wait(1.5); stir.now("drags1", Vector3(.6, .3, 1.9), 9.0); await wait(1.2)
	cellar.shelf_falls(); Snd.play("shelf_falls", Vector3(.4, .4, .95), 4.0, "World", 1.1); p.pulse = 140.0; await wait(.62); for h in p.hands: h.buzz(.9, .35)
	await wait(3.6); stir.now("scurry0", Vector3(1.0, .05, .5), 7.0); await wait(2.0)

## 7. The last one. And then one more.
func _let_me() -> void:
	p.pulse = 132.0; m.may = false; him.held.clear(); him.be("stand", Vector3(1.04, 0, .08), 0.0); him.face_you(); him.stare = true; him.tilt = .10; stir.where = "room"; await wait(.8); m.brittle = true; m.want = true; await _until(func(): return m.broke, 24.0)
	stir.where = ""; m.want = false; m.may = false; await wait(2.2); await steps(BESIDE, 2, .8, 2.0); him.be("reach", BESIDE, 0.0); him.face_you(); him.stare = true; him.wide = .60; him.nod = .16; Snd.play("robe1", him.head, 0.0); await wait(1.0)
	Snd.play("box_few", _his_hand(), 4.0, "World", .5); await wait(1.0); await say("h_5", him.head, 5.0); await wait(.3)
	Snd.play("match_light3", _his_hand(), 5.0, "World", .6); _his_stick.visible = true; _his_flame.flare(); _his = 1.0; var l := Snd.play("match_loop", _his_flame, -6.0, "World", .5); p.pulse = 140.0; await wait(4.4)
	tween(1.6, func(v): _closer = v, 0.0, 1.0); await wait(1.9); Snd.play("blow", him.head, 4.0, "World", .5); await wait(.28); _his = 0.0; _his_flame.goes_out(); Snd.stop(l); _his_mat.set_shader_parameter("ember", .7); tween(.8, func(v): _his_mat.set_shader_parameter("ember", v), .7, 0.0)
	await wait(1.4); await say("h_6", p.cam.global_transform * Vector3(.05, 0, -.10), 5.0); await wait(.5); Snd.play("robe0", him, 2.0); him.gone(); m.visible = false; await wait(2.2)
	# and there it is: light, nobody, and the door at the top of the stairs
	board.he_pushes(true); await wait(.35); Snd.play("light_on", Cellar.LAMP, 2.0); for v in [.5, .0, .25, .0, .8, .3, 1.0]: _bulb = v; await wait(.07)
	p.pulse = 96.0; await wait(5.8); cellar.door.rotation.y = -PI * .5; Snd.play("bedroom_shut", Vector3(4.7, 3.4, -.1), 10.0, "World", 1.6); await wait(1.3); Snd.play("key_turns", Vector3(4.7, 3.3, -.1), 9.0, "World", 1.6); p.pulse = 120.0; await wait(1.5)
	Snd.play("lamp_click", Vector3(4.6, 3.6, -.1), 6.0, "World", 1.6); _bulb = 0.0; await wait(1.6); p.breathing = false; p.tween_dark(0.0, 1.0, .8); p.pulse = 0.0; await wait(1.4)
var _closer := 0.0

## The end. From across the road it all looks very cosy.
func _across() -> void:
	p.dark(1.0); him.gone(); _be_at("street"); p.breathing = false; p.pulse = 0.0; for k in _loops: Snd.fade(_loops[k], -50.0, .5, true)
	_loops = {"rain2": Snd.play("window_rain_loop", street.position + Vector3(0, 1.4, -.8), -7.0, "World", 1.2)}; _windows([]); await wait(.6); p.tween_dark(1.0, 0.0, 2.0); await wait(1.8)
	Snd.play("lamp_click", street.position + Vector3(0, 1.4, -1.2), -20.0)
	for i in 4: _windows(range(i + 1)); await wait(.55)
	await say("r_12", street.position + Vector3(.55, 1.45, .35), 4.0); await wait(1.0); _waves = true; him.be("wave", street.position + WAVER, 0.0); await wait(1.1); await say("r_13", street.position + Vector3(.55, 1.45, .35), 4.0); await wait(3.4)
	p.tween_dark(0.0, 1.0, 1.8); await wait(1.5); Snd.play("far_plate", street.position + Vector3(-.6, 0, -8.2), 14.0, "World", 1.2); await wait(1.6); Snd.stop_all(1.2); await wait(1.4)
var _waves := false

# ---------------------------------------------------------------- where you are

func _be_at(what: String) -> void:
	_at = what; bedroom.visible = what == "bed"; cellar.visible = what in ["stairs", "box"]; street.visible = what == "street"; board.visible = cellar.visible; board.set_process(what == "box"); m.visible = what != "street"; m.sticky = what == "stairs"; m.bench = AABB(Vector3(-.18, .5, -.54), Vector3(1.20, Cellar.BENCH - .5, .25)) if what == "box" else AABB()
	var out: Callable = {"bed": solid.out, "stairs": Callable(), "box": deep.out, "street": Callable()}[what]; p.walls = out; for h in p.hands: h.walls = out
	match what:
		"bed": _put_phone(PHONE, -PI * .5)
		"stairs": p.place(HOLD_UP, Vector3.LEFT, Vector3.UP); m.bring(); _inside(Vector3(4.4, 3.5, -.14)); _loops.rain.gain = -16.0
		"box":
			p.place(STAND, Vector3.FORWARD, Vector3.UP); _put_phone(PHONE2, PHONE2_YAW); _inside(Vector3(.2, 1.2, .5)); m.home_is(Vector3(.16, 0, -.36))
		"street": p.place(street.position + Vector3(0, 1.42, 0), Vector3.FORWARD, Vector3.UP)
func _inside(at: Vector3) -> void: far.position = at
func _put_phone(at: Vector3, yaw: float) -> void:
	_phone_top = at.y; phone.transform = Transform3D(Basis(Vector3.UP, yaw), at); _stuck = 0.0; _back = 0.0; _lifting = null; handset.global_transform = _cradle()
var _phone_top := TOP

# ---------------------------------------------------------------- the ways he moves, and the help the story needs

func say(id: String, who = null, vol := 3.0) -> void: Snd.play(id, who, vol); await wait(maxf(Snd.length(id) - .2, .4))
func _until(done: Callable, most: float) -> void:
	var t := 0.0
	while is_inside_tree() and not done.call() and t < most: await get_tree().process_frame; t += get_process_delta_time()
func _halted() -> void: while is_inside_tree() and _halt > 0.0: await get_tree().process_frame
## Wait for somebody to strike a light.
func _strike() -> void:
	m.may = true; m.want = m.fire <= 0.0; await _until(func(): return m.fire > 0.0, 60.0); m.want = false; m.may = false; _left -= 1
	if _left <= 4: m.full.visible = false; m.few.visible = not m.empty
func _burnt_out() -> void: await _until(func(): return m.fire <= 0.0, 26.0)
## In his socks, always with his face to you. A spark stops him where he is.
func steps(to: Vector3, n: int, every: float, vol: float) -> void:
	var a := him.position
	for i in n:
		await _halted(); var c := him.position; var b := a.lerp(to, (i + 1.0) / n); tween(every * .8, func(k): if him.pose == "stand": him.position = c.lerp(b, k) + Vector3(0, .012 * sin(k * PI), 0)); Snd.play("sock%d" % (randi() % 4), Vector3(b.x, .05, b.z), vol, "World", 1.1); await wait(every)
func _tread(i: int, every: float) -> void:
	await _halted(); var a := him.position; var b := Cellar.step_at(i); tween(.4, func(k): him.position = a.lerp(b, k)); await wait(.25); Snd.play("tread%d" % ((i * 5) % 8), b, 6.0, "World", 1.4); await wait(every - .25)
func _breathes(at, vol: float) -> void:
	for i in 3:
		await wait(1.6); if m.fire <= 0.0 or not is_inside_tree(): return
		Snd.play("man_in" if i % 2 == 0 else "man_out", him.head if at == null else at, vol - 6.0); await wait(1.4)
func _flicker(v: Array) -> void:
	Snd.play("lamp_flick", LAMP + Vector3(0, .25, 0), -6.0)
	for q in v: _lamp_on = q; await wait(.07)
func _his_hand() -> Vector3: return him.hands[1].global_position if him.pose != "" else Vector3(.3, 1.2, -.1)
func _he_looks_round() -> void: him.be("stand", CORNER, 0.0); him.rotation = Vector3(.18, .25, .17); him.stare = true; him.tilt = .16; him.wide = .55

## The handle is up and a new fuse is in. It holds for as long as it takes to be glad about it.
func _it_blows() -> void:
	if _blown: return
	_blown = true; var hum := Snd.play("breaker_hum", board, 2.0, "World", .8); tween(1.5, func(v): _bulb = v, 0.0, .30); await wait(1.7); Snd.stop(hum); _bulb = 0.0; board.blow(); p.pulse = 136.0
	if m.fire > 0.0: m.snuff()

# ---------------------------------------------------------------- the telephone. It is part of your head for as long as somebody is talking, so that you have both hands for the matches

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
func _phone_now(dt: float) -> void:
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
			if h.seen and h.holding() and not board.busy(h) and h.grip().distance_to(handset.global_position) < .17:
				if h == m.mh: m.snuff(); m.let_go()
				if h == m.bh: m.drop_box()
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
	_now += dt; _halt = maxf(_halt - dt, 0.0)
	if _at == "street": _waving(dt); _light_across(); return
	_phone_now(dt); _his_match(dt); _lights(dt)

func _his_match(_dt: float) -> void:
	if him.pose != "reach" or _at != "box" or not _his_stick.visible: _his_stick.visible = false; _his_flame.size = 0.0; return
	if _closer > 0.0: him.position = BESIDE + (Vector3(p.eye().x, 0, p.eye().z) - BESIDE).normalized() * .10 * _closer; him.nod = .16 + .05 * _closer
	him.fists[1] = Consent.GRASP; var at: Vector3 = him.global_transform * (Him.WRISTS.reach[1] as Vector3); him.held[1] = Him.wrist(false, at, him.global_basis * Vector3(.10, .16, .30), him.global_basis * Vector3(-1, .30, .10))
	var f := him.hands[1].frame(); var g := (f * Consent.GRASP[4] + f * Consent.GRASP[9]) * .5; var y := (f.basis.orthonormalized() * Vector3(-.75, .10, -.55) + Vector3(0, .6, 0)).normalized(); var x := y.cross(Vector3(.3, 0, 1)).normalized(); _his_stick.global_transform = Transform3D(Basis(x, y, x.cross(y)), g - y * .008)
	_his_mat.set_shader_parameter("burned", .10 + .3 * clampf(_now - _his_from, 0.0, 9.0) / 9.0 if _his > 0.0 else .35)
	if _his <= 0.0: _his_from = _now
	_his_flame.size = _his; _his_flame.global_position = _his_stick.global_transform * Vector3(0, .040, 0)
var _his_from := 0.0

## One lamp with shadows, wherever the light happens to be. Your hands and what is in them are too close to it and have one of their own.
func _lights(dt: float) -> void:
	var at := LAMP + Vector3(0, .268, 0); var power := 1.55 * _lamp_on if _at == "bed" else 0.0; var tint := Color(1.0, .76, .48); var hand_at := at; var hand_power := .55 * _lamp_on if _at == "bed" else 0.0
	var f := m.flame.bright() if m.fire > 0.0 else 0.0; var h := _his_flame.bright() if _his > 0.0 else 0.0
	if board.blue > 0.0: var b: float = board.blue * (.55 + .45 * sin(_now * 90.0)); at = BOARD + Vector3(-.10, .05, .22); power = 5.0 * b; hand_at = at; hand_power = 1.2 * b; tint = Color(.62, .78, 1.0)
	elif h > 0.0: at = _his_flame.global_position + Vector3(0, .03, 0); power = 1.0 * h; hand_at = at; hand_power = .11 * h; tint = Color(1.0, .60, .28)
	elif _bulb > .4: at = Cellar.LAMP + Vector3(0, -.05, 0); power = 1.9 * _bulb; hand_at = at; hand_power = .8 * _bulb; tint = Color(1.0, .78, .50)
	elif f > 0.0: at = m.tip + Vector3(0, .030, 0); power = 1.25 * f; hand_at = m.tip + Vector3(0, .05, .02); hand_power = .20 * f; tint = Color(1.0, .60, .28)
	elif m.flash > 0.0: at = m.flash_at; power = 1.5 * m.flash; hand_at = at; hand_power = .25 * m.flash; tint = Color(1.0, .78, .56)
	elif _bulb > 0.0: at = Cellar.LAMP + Vector3(0, -.05, 0); power = .9 * _bulb; hand_at = at; hand_power = .3 * _bulb; tint = Color(1.0, .42, .16)
	lamp.visible = power > .002; lamp.position = at; lamp.light_energy = power; lamp.light_color = tint; near.visible = hand_power > .002; near.position = hand_at; near.light_energy = hand_power; near.light_color = tint; far.visible = power > .002; far.light_energy = (.075 if _at == "bed" else .12) * power; far.light_color = tint
	shade_mat.set_shader_parameter("through", .95 * _lamp_on); cellar.bulb_mat.emission_energy_multiplier = 2.6 * _bulb; cellar.bulb_mat.emission = Color(1.0, .40, .14).lerp(Color(1.0, .78, .48), clampf(_bulb, 0.0, 1.0))
	var bright := clampf(power, 0.0, 1.5); _adapt = move_toward(_adapt, 1.0 if bright < .02 else 0.0, dt / (10.0 if bright < .02 else .5)); env.ambient_light_color = Color(.030, .034, .046).lerp(Color(.075, .056, .040), clampf(bright, 0.0, 1.0)); env.ambient_light_energy = lerpf(.30, .95, _adapt) if bright < .02 else 1.0
	for s in slit_mats: s.set_shader_parameter("street", .55 if bright < .02 else .40)

# ================================================================ building it

func _build() -> void:
	var we := WorldEnvironment.new(); env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(.075, .056, .040); we.environment = env; add_child(we)
	bedroom = Node3D.new(); add_child(bedroom); street = Node3D.new(); add_child(street); street.position = Vector3(0, 0, 60)
	lamp = OmniLight3D.new(); add_child(lamp); lamp.omni_range = 7.0; lamp.omni_attenuation = .8; lamp.shadow_enabled = true; lamp.shadow_bias = .04; lamp.shadow_normal_bias = 1.0; lamp.light_cull_mask = 1; lamp.shadow_caster_mask = 1; lamp.light_specular = .5
	near = OmniLight3D.new(); add_child(near); near.omni_range = 2.5; near.omni_attenuation = .9; near.light_cull_mask = 2; near.light_specular = .4
	far = OmniLight3D.new(); add_child(far); far.omni_range = 6.0; far.omni_attenuation = .5; far.light_specular = 0.0; far.position = Vector3(-.2, 1.5, -1.3)
	_bedroom(); cellar = Cellar.new(); add_child(cellar); cellar.setup(_mat); deep = Cellar.solid(); _street()
	m = Matches.new(); add_child(m); m.setup(p, _mat("dark_match")); board = Board.new(); add_child(board); board.position = BOARD; board.setup(p, m, func(id): return _mat(id)); m.busy = func(h: Hand) -> bool: return board.busy(h) or h == _lifting
	m.spat.connect(func(): _halt = .9); board.up.connect(_it_blows)
	him = Him.new(); add_child(him); him.setup(p, func(id): return _mat(id)); _his_flame = Flame.new(); add_child(_his_flame); _his_flame.setup(1.0)
	_his_mat = m.stick_mat.duplicate(); _his_stick = MeshInstance3D.new(); add_child(_his_stick); _his_stick.mesh = m.stick.mesh; _his_stick.material_override = _his_mat; _his_stick.layers = 2; _his_stick.visible = false
	add_child(stir); stir.him = him; stir.room = AABB(Vector3(-2.2, .06, -.4), Vector3(3.9, 1.0, 2.2)); stir.lit = func() -> bool: return m.fire > 0.0 or _halt > 0.0 or _lamp_on > .3 or _bulb > .25 or _his > 0.0 or _at == "street"
	_loops = {"rain": Snd.play("window_rain_loop", Vector3(-1.8, 1.4, -1.4), -8.0, "World", 1.0), "clock": Snd.play("clock_loop", CLOCK, -12.0, "World", 1.0)}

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
	var all: Node3D = load("res://art/dark_room.glb").instantiate(); var rm := _in_bed("dark_room"); for k in ["mesh", "door", "key"]: _node(all, k, rm, bedroom)
	all.free(); Build.model(bedroom, "dark_bed", _in_bed("dark_bed")); hung = Build.model(bedroom, "him_hung", _in_bed("him_hung")); hung.position = HOOK
	all = load("res://art/dark_table.glb").instantiate(); var tm := _in_bed("dark_table"); shade_mat = _in_bed("dark_table"); _node(all, "table", tm, bedroom).position = TABLE; _node(all, "lamp", tm, bedroom).position = LAMP; var sh := _node(all, "shade", shade_mat, bedroom); sh.position = LAMP; sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	phone = _node(all, "phone", tm, self); handset = _node(all, "handset", tm, self); var c := _node(all, "clock", tm, bedroom); c.transform = Transform3D(Basis(Vector3.UP, .10), CLOCK); var b := _node(all, "book", tm, bedroom); b.transform = Transform3D(Basis(Vector3.UP, .35), Vector3(.70, TOP, -.145)); all.free()
	var dm := ShaderMaterial.new(); dm.shader = load("res://episodes/meet_your_match/dial.gdshader"); var q := QuadMesh.new(); q.size = Vector2(.096, .096); Build.mesh(c, q, Vector3(0, .066, .0225), dm)
	var pm := ShaderMaterial.new(); pm.shader = load("res://episodes/meet_your_match/pane.gdshader"); var g := QuadMesh.new(); g.size = Vector2(WINDOW[1] - WINDOW[0], WINDOW[3] - WINDOW[2]); var pn := Build.mesh(bedroom, g, Vector3(ROOM[0] - .075, (y0 + y1) * .5, (WINDOW[0] + WINDOW[1]) * .5), pm); pn.rotation.y = PI * .5
	cord = ShaderMaterial.new(); cord.shader = load("res://episodes/no_vacancy/cord.gdshader"); cord.set_shader_parameter("pts", PackedVector3Array()); var cm := Build.mesh(self, _coil(), Vector3.ZERO, cord); cm.top_level = true; cm.custom_aabb = AABB(Vector3(-9, -3, -9), Vector3(18, 12, 18))
	solid.rooms = [AABB(Vector3(ROOM[0], 0, ROOM[2]), Vector3(w, TALL, d))]; solid.block(Vector3(-.72, 0, -1.80), Vector3(.52, .60, .36)); solid.block(Vector3(.60, 0, -.22), Vector3(1.02, TOP, .22))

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

# ---------------------------------------------------------------- the other side of the road

const WAVER := Vector3(-.60, -.10, -8.16)
const RECTS: Array[Vector4] = [Vector4(-1.42, .32, .62, 2.22), Vector4(1.49, 2.27, 2.07, 2.37), Vector4(-1.08, -.02, 3.46, 4.72), Vector4(1.42, 2.33, 3.46, 4.72)]
var _panes: Array[ShaderMaterial] = []           # what the light comes through: the lampshade in the front room, the fanlight, the two bedrooms
var _wet: ShaderMaterial
var _rain: Array[ShaderMaterial] = []
var _house := [0.0, 0.0, 0.0, 0.0]

func _street() -> void:
	var all: Node3D = load("res://art/dark_street.glb").instantiate(); _node(all, "mesh", _mat("dark_street"), street); _node(all, "room", _mat("dark_street"), street)
	for k in ["shade", "fan", "up0", "up1"]: var q := _mat("dark_street"); _panes.append(q); _node(all, k, q, street).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var g := _mat("dark_street"); g.set_shader_parameter("through", 1.5); _node(all, "lamp", g, street).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wet = ShaderMaterial.new(); _wet.shader = load("res://episodes/meet_your_match/wet.gdshader"); _wet.set_shader_parameter("tex_a", load("res://art/dark_street_a.png")); _wet.set_shader_parameter("rects", RECTS); _node(all, "road", _wet, street); all.free()
	for i in 3:
		var r := ShaderMaterial.new(); r.shader = load("res://episodes/meet_your_match/pour.gdshader"); r.set_shader_parameter("seed", i * 3.7); var q := QuadMesh.new(); q.size = Vector2(16, 7); Build.mesh(street, q, Vector3(0, 3.1, -2.6 - 1.7 * i), r); _rain.append(r)
	var d := ShaderMaterial.new(); d.shader = load("res://episodes/meet_your_match/drops.gdshader"); var w := QuadMesh.new(); w.size = Vector2(1.80, 1.32); Build.mesh(street, w, Vector3(0, 1.49, -.835), d); _rain.append(d)
	for q: ShaderMaterial in _rain + [_wet] as Array[ShaderMaterial]: q.set_shader_parameter("home", street.position)
## Which of the windows over there are lit.
func _windows(on: Array) -> void:
	for i in 4: _house[i] = 1.0 if i in on else 0.0
	for i in 4: _panes[i].set_shader_parameter("through", _house[i] * [1.1, .85, .62, .55][i])
	var l := Vector4(_house[0] * 1.1, _house[1] * .9, _house[2] * .8, _house[3] * .7); _wet.set_shader_parameter("lit", l)
	for r in _rain: r.set_shader_parameter("lit", _house[0])
## He waves. Somebody ought to have taught him how.
func _waving(dt: float) -> void:
	if him.pose != "wave": return
	_wave += dt; him.stare = true; him.wide = .55; him.tilt = .08 * sin(_wave * 1.1); var a := .34 * sin(_wave * 5.2) * smoothstep(0.0, .8, _wave); him.held[1] = him.global_transform * Him.wrist(false, Him.WRISTS.wave[1], Vector3(-sin(a) + .05, cos(a), .28), Vector3(0, .3, -1)); him.fists[1] = Hand.closed(.04, .08, .05, Him.REST_THUMB)
var _wave := 0.0
func _light_across() -> void:
	var o := street.position; lamp.visible = _house[0] > 0.0; lamp.position = o + Vector3(.80, 1.72, -7.92); lamp.light_energy = 1.5 * _house[0]; lamp.light_color = Color(1.0, .74, .44)
	near.visible = true; near.light_cull_mask = 3; near.omni_range = 11.0; near.omni_attenuation = 1.1; near.position = o + Vector3(3.35, 3.60, -5.95); near.light_energy = 2.6; near.light_color = Color(1.0, .78, .50)
	far.visible = true; far.position = o + Vector3(.5, 2.0, .3); far.light_energy = .05; far.light_color = Color(.70, .78, 1.0); env.ambient_light_color = Color(.020, .023, .032); env.ambient_light_energy = 1.0

## Straight to a later part, for testing.
func _jump_to() -> void:
	p.dark(0.0); _lamp_on = 0.0; _left = {"call": 6, "stairs": 6, "box": 5, "home": 4, "legs": 4, "fuse": 3, "chair": 3, "again": 2, "corner": 2, "let": 1, "end": 0}[from]
	if from in ["call", "stairs"]: return
	if from == "box": _be_at("stairs"); return
	m.life = 19.0; _be_at("box"); cellar.door.rotation.y = -PI * .5 + 1.35
	if from in ["home", "legs", "fuse"]: return
	board.he_pulls(); board.offer(); cellar.put_chair(Vector3(SEAT.x, 0, SEAT.z), AWAY)
	cellar.jars_fall()
	if from == "chair": him.be("sit", SEAT, AWAY); him.nod = .10; cellar.tin_goes(); return
	if from == "again": return
	board.he_fits()
	if from == "corner": _he_looks_round(); return
	cellar.shelf_falls(); _blown = true; board.burnt = true
