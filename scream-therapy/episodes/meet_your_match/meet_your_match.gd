extends Episode
## MEET YOUR MATCH. Nyctophobia, about five and a half minutes, sitting up in your own bed.
##
## The power goes. Ruth from across the road says to light a candle and stay in bed. You have one candle and the last match, and you never leave the bed.
## Every time the flame nearly goes out, something is not where it was. It gets shorter all night. Then it goes out. And then somebody lights it again.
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
var m: Matches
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
var _his_flame: Flame
var _his_stick: MeshInstance3D
var _his_mat: ShaderMaterial
var _his := 0.0                                  # his own match

const NOISE := {"": .0, "call": .10, "down": .28, "door": .42, "hook": .55, "under": .78, "again": .85, "dark": 1.0, "face": 1.0}
func run() -> void:
	_build()
	p.wants_out.connect(func(): set_process(false))
	p.place(EYE, Vector3.FORWARD, Vector3.UP); p.limits = AABB(); p.lids(1.0); p.pulse = 60.0; p.breathing = true; Snd.muffle(20000.0); p.walls = solid.out
	for h in p.hands: h.tone("brown"); h._mesh.layers = 2; h.stick = .004; h.walls = solid.out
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

## 1. Your own bedroom. Then the house runs down.
func _evening() -> void:
	p.dark(1.0); p.tween_dark(1.0, 0.0, 2.5); await wait(3.2); Snd.play("far_pot", YARD, 2.0, "World", 1.4); await wait(3.0)                    # that was in the yard, and it could be the wind
	await _flicker([.35, 1.0]); await wait(2.6); await _flicker([.5, 1.0, .25, .9]); await wait(1.4)
	Snd.play("big_switch", DOWN, 6.0, "World", 1.6); _lamp_on = 0.0; Snd.play("lamp_click", LAMP, -12.0); _loops.clock.gain = -3.0; _loops.rain.gain = -4.0; p.pulse = 70.0; stir.where = "downstairs"
	await wait(2.2); stir.now("far_shuf1", DOWN, 3.0); await wait(1.6)

## 2. Ruth, from across the road. She stays on the line until there is a light.
func _ruth() -> void:
	p.dark(0.0); _ringing = true; _ring(); await _answered(14.0)
	await say("r_1", handset); await wait(.5); await say("r_2", handset); await wait(1.0); await say("r_3", handset); await wait(.4); await say("r_14", handset); await _light_the_candle()
	await wait(1.6); stir.now("far_pane", DOWN + Vector3(-1, 0, 0), 7.0); p.pulse = 78.0; await wait(1.4); await say("r_4", handset); await wait(.5); await say("r_15", handset); await wait(.4); _hang_up(); await wait(1.2)

## The last match in the box. Hold it to the wick. Nobody can get this wrong for long.
func _light_the_candle() -> void:
	var held := 0.0; var tries := 0; var t := 0.0; m.may = true; m.want = true
	while is_inside_tree() and not candle.lit:
		await get_tree().process_frame; var dt := get_process_delta_time(); t += dt
		if m.fire > 0.0:
			if held == 0.0: tries += 1
			held += dt; var reach: float = 9.0 if m._lone or t > 80.0 else .050 + .09 * smoothstep(1.5, 5.0, held) + [0.0, .0, .35, 2.0][mini(tries, 3)] * smoothstep(4.0, 9.0, held)
			if m.tip.distance_to(candle.tip()) < reach: _it_catches()
		else: held = 0.0; m.may = true; m.want = true
func _it_catches() -> void:
	candle.light(); Snd.play("match_light2", candle.flame, -13.0, "World", .6, .72); m.may = false; m.want = false; p.pulse = 66.0; for h in p.hands: h.buzz(.25, .06)
	await wait(1.3); m.snuff(); m.empty = true; m.few.visible = false; m.full.visible = false

## 3. The telephone again. You pick it up, and somebody downstairs has picked it up as well.
func _somebody_answers() -> void:
	await wait(1.6); stir.now("far_drawer", DOWN, 6.0); await wait(3.4); stir.now("far_shuf0", DOWN, 5.0); await wait(2.6); stir.now("far_plate", DOWN + Vector3(-1.4, 0, 0), 8.0); p.pulse = 84.0; await wait(3.4)
	_ringing = true; _ring(); await _answered(9.0); Snd.play("extension", handset, 2.0); await wait(.7); await say("r_5", handset); Snd.play("man_in", handset, 0.0); await wait(1.4)
	await say("h_1", handset, 5.0); await wait(.4); await say("r_6", handset); await say("r_7", handset); Snd.play("extension", handset, -2.0); await wait(.7); Snd.play("man_line", handset, 3.0); p.pulse = 100.0; await wait(3.4); Snd.play("extension", handset, 3.0); await wait(.4); _hang_up()
	await wait(1.4); stir.now("far_drag", DOWN + Vector3(0, .4, 0), 8.0); await wait(1.8)

## 4. Up the stairs. He takes his time.
func _at_the_door() -> void:
	stir.where = ""
	for i in 8:
		Snd.play("tread%d" % ((i * 5) % 8), Vector3(2.6 - .20 * i, -2.0 + .25 * i, -4.6), lerpf(3.0, 8.0, i / 7.0), "World", 1.5); await wait(.86 if i < 6 else 1.35)
		if i == 3: candle.dip(.5, .1, .9, .55)
	p.pulse = 108.0; await wait(.9); Snd.play("board1", LANDING, 6.0, "World", 1.3); await wait(2.6)                               # and then nothing for a while
	Snd.play("bedroom_knob", _knob(), 7.0, "World", 1.0); await wait(1.5); Snd.play("bedroom_door", _knob(), 4.0, "World", 1.0, 1.0); tween(3.4, func(v): door.rotation.y = v, 0.0, .40)
	await wait(1.5); Snd.play("h_wind1", _knob(), 3.0, "World", 1.3); _he_holds_the_door(); await candle.dip(.8, .9, 1.3, .07, Vector3(.4, .1, -1.9)); p.pulse = 118.0                        # the draught gets here first
	await wait(3.2); Snd.play("man_out", door.global_transform * EDGE, 4.0, "World", .9); await wait(1.6)
	for k in 14: _curl = k / 13.0; await wait(.05)                                                          # one finger after the other
	him.gone(); await wait(1.0); Snd.play("sock2", LANDING + Vector3(-.1, 0, .3), 5.0, "World", 1.2); await wait(1.5)

## 5. Every time the flame goes down, something has moved.
func _off_the_hook() -> void:
	stir.where = "room"; await wait(1.4); Snd.play("robe1", HOOK + Vector3(0, 1.2, .1), 5.0, "World", 1.1); _dips(func(): hung.transform = Transform3D(Basis(Vector3.UP, .30), Vector3(-.26, .03, -2.22)), 1.0); await wait(5.4)
	Snd.play("robe0", HOOK + Vector3(0, 1.0, .2), 7.0, "World", 1.1); _dips(func(): hung.visible = false; Snd.play("m_tick", CLOCK, 4.0, "World", 1.4); Snd.fade(_loops.clock, -60.0, .05, true), 1.5); p.pulse = 112.0; await wait(6.6)               # that was the clock
	for i in 3: Snd.play("sock%d" % i, Vector3(-.3 + .62 * i, .05, -2.75), 6.0, "World", 1.1); await wait(.72)
	_dips(func(): him.be("stand", CORNER, PI * .80); him.nod = .22; stir.where = "him", 1.2); await wait(3.4); Snd.play("bricks0", CORNER + Vector3(.1, 1.2, -.2), 6.0, "World", 1.1); p.pulse = 126.0; await wait(4.6)                             # with his face to the wall
	_dips(func(): him.gone(); stir.where = ""; door.rotation.y = 0.0, 1.3); await wait(1.1); Snd.play("bedroom_shut", _knob(), 4.0, "World", 1.1); await wait(2.4); Snd.play("key_turns", _knob(), 7.0, "World", 1.1); await wait(2.6)
func _dips(what: Callable, hold: float) -> void: candle.dipped.connect(what, CONNECT_ONE_SHOT); candle.dip(.45, hold, .9, .035)

## 6. Under the bed.
func _under_the_bed() -> void:
	stir.where = ""; Snd.play("scurry0", Vector3(.9, .06, -1.6), 9.0, "World", 1.1); await wait(1.5); Snd.play("drags1", Vector3(.1, .12, -1.0), 8.0, "World", 1.0); await wait(2.4); Snd.play("shuf3", Vector3(-.1, .14, -.6), 8.0, "World", 1.0); p.pulse = 128.0; await wait(2.0)
	await _bump(Vector2(.02, -.86), .060, 0); await wait(1.9); await _bump(Vector2(-.22, -.52), .085, 1); await wait(.35); await _bump(Vector2(.06, -.26), .115, 2); p.pulse = 138.0; candle.dip(.2, .2, .8, .30); await wait(2.4)
	Snd.play("bricks1", Vector3(0, .30, -1.70), 7.0, "World", 1.0); await wait(1.6); _he_has_the_quilt(); await wait(1.9)
	for q in [[.055, .8, 1.5], [.075, .7, 1.1], [.12, 1.0, 1.7]]: await _tug(q[0], q[1]); await wait(q[2])
	if _holding() > 0:                                                                                     # he is stronger than you, and he waits until you have noticed
		var a := _pull
		for i in 26:
			_pull = a + .020 * sin(i * 1.9) + .010 * sin(i * 3.1)
			for h in p.hands: h.buzz(.35 + .02 * i, .06)
			if i % 9 == 0: Snd.play("strap_creak%d" % (i / 9 % 2), Vector3(0, .8, -.5), 1.0, "World", .8)
			await wait(.06)
	_lets_go(); Snd.play("quilt_off", Vector3(0, .7, -1.2), 9.0, "World", 1.0); p.pulse = 150.0; Snd.play("gasp0", null, 0.0, "Body"); for h in p.hands: h.buzz(.8, .30)
	candle.dip(.30, .5, 1.0, .42, Vector3(0, 0, 2.6)); tween(.95, func(v): _pull = v, _pull, 2.45, Tween.TRANS_QUAD, Tween.EASE_IN); await wait(.55); m.lose(); him.gone(); await wait(.45); _pull = 2.45; _quilt_there(false); Snd.play("box_one", Vector3(.2, .05, -2.3), 3.0)
	await wait(2.6); stir.where = "room"; await wait(2.0)

## 7. Ruth again. She is the only one who wants to know.
func _ruth_again() -> void:
	p.pulse = 122.0; _ringing = true; _ring(); await _answered(9.0); await say("r_8", handset); await wait(.3)
	_dips(func(): him.be("sit", END, PI); him.nod = .20; stir.where = "", 1.6); await wait(.35); Snd.play("bed_down", END, 9.0, "World", 1.0); for h in p.hands: h.buzz(.4, .25)
	await wait(2.3); await say("r_9", handset); p.pulse = 134.0; await wait(1.7); tween(5.2, func(v): him.position.y = END.y; him.rotation.y = PI + .62 * v; him.turn = .80 * v; him.nod = .20 - .16 * v)                                    # he was only waiting to be mentioned
	await wait(1.0); Snd.play("r_10", handset, 3.0); tween(5.0, func(v): _gutter = v); await wait(3.6); p.pulse = 146.0; Snd.play("r_11", handset, 3.0); await wait(1.5)
	candle.out("match_out", 4.0); _gutter = 0.0; candle.may_hold = false

## 8. In the dark.
func _in_the_dark() -> void:
	candle.may_hold = false; if candle.hand: candle.put_back()
	stir.where = ""; p.pulse = 128.0; await wait(1.2); Snd.play("cord_pulled", handset, 5.0, "World", .4); if _stuck > 0.0: _hang_up()
	await wait(1.0); him.gone(); Snd.play("bed_up", END, 8.0, "World", 1.0); for h in p.hands: h.buzz(.3, .2)
	him.be("stand", Vector3(-.20, 0, -2.15), PI); him.rotation.y = 0.0; _shadow = true; await wait(1.8); await steps(Vector3(-1.10, 0, -2.05), 2, .85, 5.0); await wait(.7); await steps(Vector3(-1.16, 0, -1.02), 3, .95, 5.0)                 # past the light from the street
	him.face_you(); await wait(.9); Snd.play("small1", CANDLE.origin, 3.0, "World", .8); candle.visible = false; await wait(1.5); Snd.play("man_in", him.head, 5.0, "World", .8); await wait(1.6)                          # he has the candle
	Snd.play("box_few", him.global_transform * Vector3(0, 1.1, .3), 8.0, "World", .6); await wait(1.3); him.stare = true; _spark(0); await wait(2.3)
	await steps(Vector3(-1.00, 0, -.62), 1, .8, 3.0); him.face_you(); Snd.play("box_few", him.global_transform * Vector3(0, 1.1, .3), 8.0, "World", .6); await wait(1.0); _spark(1); p.pulse = 150.0; await wait(1.7)
	Snd.play("robe1", him.head, 4.0, "World", .8); him.head.visible = false; await wait(.9); him.gone(); _bends(); await say("h_5", him.head, 7.0); _loops.rain.gain = -14.0; p.breathing = false; p.pulse = 0.0; await wait(1.7)
func _spark(i: int) -> void: Snd.play("match_miss%d" % i, him.global_transform * Vector3(-.1, 1.22, .34), 8.0, "World", .8); m._spark(him.global_transform * Vector3(-.1, 1.24, .36))
func _bends() -> void:
	him.be("lean", NEAR_YOU, 0.0); him.face_you(); var d := Vector3(sin(him.rotation.y), 0, cos(him.rotation.y)); var e: Vector3 = p.eye(); him.position = Vector3(e.x, 0, e.z) - d * .98; him.position.x = clampf(him.position.x, -1.10, -.82); him.position.z = clampf(him.position.z, -.75, .05); him.face_you(); him.stare = true; him.wide = .75; him.tilt = .10

## 9. There. That is better.
func _here_let_me() -> void:
	_bends(); _shadow = false; candle.visible = true; candle.left = .16; _his_candle = true; await get_tree().process_frame; await get_tree().process_frame
	_his = 1.0; _his_stick.visible = true; _his_flame.flare(); candle.light(); candle.low = 1.0; candle._fire = 1.0; Snd.play("there_he_is", candle.flame, 9.0, "World", .8); Snd.play("slam0", null, 1.0, "Body"); for h in p.hands: h.buzz(1.0, .5)
	p.pulse = 168.0; p.breathing = true; var at := him.position; var d := (Vector3(p.eye().x, 0, p.eye().z) - at).normalized(); tween(.30, func(v): him.position = at + d * .075 * v, 0.0, 1.0, Tween.TRANS_QUAD, Tween.EASE_OUT); await wait(.22); Snd.play("gasp1", null, 3.0, "Body")
	await wait(1.5); tween(.5, func(v): _his = v, 1.0, 0.0); await wait(1.0); _his = 0.0; _his_stick.visible = false; await say("h_6", him.head, 5.0); tween(1.6, func(v): him.tilt = v, .10, .30); _loops.rain.gain = -4.0; await wait(1.7)
	Snd.play("man_out", him.head, 2.0, "World", .7); await wait(1.3); await say("h_8", him.head, 5.0); await wait(.5); tween(.35, func(v): him.position = at + d * lerpf(.075, .115, v)); await wait(.3)
	Snd.play("blow", him.head, 7.0, "World", .5); await wait(.24); candle.out("", 0.0); him.gone(); _his_candle = false; candle.visible = false; p.pulse = 120.0; await wait(1.8)
	_quilt_there(true); Snd.play("quilt_up", Vector3(0, .7, -.8), 7.0, "World", 1.0); tween(2.4, func(v): _pull = v, 2.3, 0.0); await wait(1.5); for h in p.hands: h.buzz(.35, .4)
	await wait(1.9); Snd.play("bed_down", Vector3(-.42, .55, -.10), 10.0, "World", .8); for h in p.hands: h.buzz(.5, .3)
	tween(.8, func(v): quilt.set_shader_parameter("bump", Vector4(-.42, -.46, .34, .17 * v))); await wait(2.4); var ear: Vector3 = p.cam.global_transform * Vector3(-.16, -.02, .02); Snd.play("man_in", ear, 4.0, "World", .35); p.breathing = false; p.pulse = 0.0; await wait(2.3)
	await say("h_7", ear, 6.0); await wait(.35); p.dark(1.0); Snd.stop_all(.5); await wait(2.2)

# ---------------------------------------------------------------- the ways he moves, and the help the story needs

func say(id: String, who = null, vol := 3.0) -> void: Snd.play(id, who, vol); await wait(maxf(Snd.length(id) - .2, .4))
func _until(done: Callable, most: float) -> void:
	var t := 0.0
	while is_inside_tree() and not done.call() and t < most: await get_tree().process_frame; t += get_process_delta_time()
## In his socks.
func steps(to: Vector3, n: int, every: float, vol: float) -> void:
	var a := him.position
	for i in n:
		var c := him.position; var b := a.lerp(to, (i + 1.0) / n); tween(every * .8, func(k): if him.pose == "stand": him.position = c.lerp(b, k) + Vector3(0, .012 * sin(k * PI), 0)); Snd.play("sock%d" % (randi() % 4), Vector3(b.x, .05, b.z), vol, "World", 1.1); await wait(every)
func _flicker(v: Array) -> void:
	Snd.play("lamp_flick", LAMP + Vector3(0, .25, 0), -6.0)
	for q in v: _lamp_on = q; await wait(.07)
func _knob() -> Vector3: return door.global_transform * Vector3(-.72, .98, 0)
func _busy(h: Hand) -> bool: return h == _lifting or h == candle.hand or h in _grab

## Four fingers round the edge of the door. They go one after the other.
var _curl := 0.0
func _he_holds_the_door() -> void: _curl = 0.0; await wait(1.5); him.gone(); _at_door = true; him.visible = true
var _at_door := false
func _fingers_now() -> void:
	if not _at_door: return
	if _curl >= 1.0: _at_door = false; return
	var o := smoothstep(0.0, 1.0, _curl); him.fists[1] = Hand.closed(lerpf(.12, .0, o), lerpf(1.42, .25, o), lerpf(.62, .1, o), Him.REST_THUMB); var g := door.global_transform.orthonormalized()
	him.held[1] = Him.wrist(false, g * (EDGE + Vector3(.072 + .10 * o, 0, -.050 - .03 * o)), g.basis * Vector3(-1, .12, .06), g.basis * Vector3(0, 0, -1))

# ---------------------------------------------------------------- the quilt

var _pull := 0.0
var _box_went := 0.0
var _grab: Array = [null, null]                  # who has hold of it
var _where_: Array = [Vector3.ZERO, Vector3.ZERO]
var _firm := [0.0, 0.0]
var _torn := [false, false]                      # it was pulled out of that hand: open it first
var _gutter := 0.0
var _covers: Array[Node3D] = []
const FIST := [[-.31, .12], [.15, -.10]]

func _make_quilt() -> void:
	quilt = ShaderMaterial.new(); quilt.shader = load("res://episodes/meet_your_match/quilt.gdshader"); for k in ["a", "n", "r"]: quilt.set_shader_parameter("tex_" + k, load("res://art/dark_quilt_%s.png" % k))
	var lap: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://episodes/meet_your_match/lap.json")); var im := Image.create(int(lap.w), int(lap.h), false, Image.FORMAT_RGH)
	for j in int(lap.h): for i in int(lap.w): im.set_pixel(i, j, Color(lap.under[j * int(lap.w) + i], lap.over[j * int(lap.w) + i], 0))
	quilt.set_shader_parameter("under", ImageTexture.create_from_image(im)); slit_mats.append(quilt)
	var n := Build.model(bedroom, "dark_quilt", quilt); _covers.append(n); for q: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): q.custom_aabb = AABB(Vector3(-1.2, -.1, -4.6), Vector3(2.4, 1.8, 5.0))
func _quilt_there(yes: bool) -> void: for n in _covers: n.visible = yes
func _holding() -> int: return _grab.filter(func(h): return h != null).size()
func _lets_go() -> void: for i in 2: if _grab[i]: (_grab[i] as Hand).clasp = PackedVector3Array(); _grab[i] = null; _torn[i] = true
## Take hold of it wherever you like, and lift it, or hang on to it.
func _quilt_now(dt: float) -> void:
	quilt.set_shader_parameter("pull", _pull); if m.bh == null and m._lying and _pull > _box_went and not m.lost: m.lay(m.box.global_position + Vector3(0, 0, _box_went - _pull))            # the box goes with it
	_box_went = _pull
	for i in 2:
		var h: Hand = p.hands[i]
		if _grab[i]:
			if not h.holding() or not h.seen: h.clasp = PackedVector3Array(); _grab[i] = null; Snd.play("cloth%d" % i, _where_[i], -8.0, "World", .7)
			else: _firm[i] = minf(_firm[i] + dt * 8.0, 1.0); quilt.set_shader_parameter("off%d" % i, (h.grip() - (_where_[i] as Vector3)).limit_length(.26))
		else:
			_firm[i] = maxf(_firm[i] - dt * 4.0, 0.0); if not h.holding(): _torn[i] = false
			if h.seen and h.holding() and not _torn[i] and _firm[i] <= 0.0 and _pull < 1.0 and _covers[0].visible and not _busy(h) and h != m.bh and h != m.mh and h.clasp.is_empty():
				var g := h.grip(); var y := m.ground(g.x, g.z)
				if g.x > -.66 and g.x < .46 and g.z > -1.2 and g.z < -.02 and absf(g.y - y) < .075 and (not m.box.visible or g.distance_to(m.box.global_position) > .14): _grab[i] = h; _where_[i] = Vector3(g.x, y, g.z); h.clasp = CLOTH; h.buzz(.25, .04); Snd.play("cloth%d" % i, g, -6.0, "World", .7)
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
## Two hands over the end of the bed.
var _at_end := false
func _he_has_the_quilt() -> void: him.gone(); _at_end = true; Snd.play("cloth0", Vector3(0, .55, -1.85), 6.0, "World", .9); tween(.8, func(v): _reach = v)
var _reach := 0.0
func _hands_now() -> void:
	if not _at_end: return
	if _pull > 1.2: _at_end = false; return
	for i in 2: var s := 1.0 if i == 0 else -1.0; him.fists[i] = Hand.closed(.34, 1.02, .50, Him.REST_THUMB); him.held[i] = Him.wrist(i == 0, Vector3(-.10 - .17 * s, lerpf(.36, .535, _reach), -1.895), Vector3(-.12 * s, .92, .40), Vector3(0, .40, -.92))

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
			if h.seen and h.holding() and not _busy(h) and h.grip().distance_to(handset.global_position) < .17:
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
	_now += dt; _phone_now(dt); _quilt_now(dt); _fingers_now(); _hands_now(); _his_things(); _lights(dt)
	if candle.lit and not _his_candle: candle.left = maxf(candle.left - dt / 300.0, .02)
	if _gutter > 0.0: candle.low = clampf(1.0 - .80 * _gutter + .30 * _gutter * sin(_now * 9.0) * sin(_now * 5.3), .06, 1.0); candle.air = Vector3(.5, .1, 1.2) * _gutter
	for q in slit_mats: q.set_shader_parameter("body", Vector4(him.position.x, him.position.z, 1.75, .20) if _shadow and him.pose == "stand" else Vector4(0, -50, 1.75, .20))

## The candle in his left hand and the match in his right.
var _his_candle := false
func _his_things() -> void:
	candle.taken = null
	if him.pose != "lean": _his_stick.visible = false; _his_flame.size = 0.0; return
	if not _his_candle: return
	var k := him.hands[0]; him.fists[0] = Grasp.fingers("candle"); him.held[0] = him.global_transform * Him.wrist(true, Him.WRISTS.lean[0], Vector3(-.62, .10, .55), Vector3(.55, .0, .62)); candle.taken = k.carry() * Grasp.hold("candle", true); var f: Transform3D
	him.fists[1] = Consent.GRASP; him.held[1] = him.global_transform * Him.wrist(false, Him.WRISTS.lean[1], Vector3(.72, -.05, .45), Vector3(-.40, .60, .50)); f = him.hands[1].frame(); var g: Vector3 = (f * Consent.GRASP[4] + f * Consent.GRASP[9]) * .5; var y: Vector3 = (candle.tip() + Vector3(0, .012, 0) - g).normalized(); var x: Vector3 = y.cross(Vector3(.3, .1, 1)).normalized(); _his_stick.global_transform = Transform3D(Basis(x, y, x.cross(y)), g - y * .008)
	_his_mat.set_shader_parameter("burned", .25); _his_flame.size = _his; _his_flame.global_position = _his_stick.global_transform * Vector3(0, .040, 0)

## One lamp with shadows, wherever the light happens to be. Your hands and what is in them are too close to it and have one of their own.
func _lights(dt: float) -> void:
	var at := LAMP + Vector3(0, .268, 0); var power := 2.7 * _lamp_on; var tint := Color(1.0, .76, .48); var hand_at := at; var hand_power := .55 * _lamp_on
	var c := candle.bright(); var f := m.flame.bright() if m.fire > 0.0 else 0.0
	if c > 0.0: at = candle.tip() + Vector3(0, .030, 0); power = (.20 if _his_candle else .88) * c; hand_at = candle.tip() + Vector3(0, .05, .02); hand_power = (.10 if _his_candle else .20) * c; tint = Color(1.0, .60, .28)
	elif f > 0.0: at = m.tip + Vector3(0, .030, 0); power = 1.0 * f; hand_at = m.tip + Vector3(0, .05, .02); hand_power = .20 * f; tint = Color(1.0, .60, .28)
	elif m.flash > 0.0: at = m.flash_at; power = 1.5 * m.flash; hand_at = at; hand_power = .25 * m.flash; tint = Color(1.0, .78, .56)
	lamp.visible = power > .002; lamp.position = at; lamp.light_energy = power; lamp.light_color = tint; near.visible = hand_power > .002; near.position = hand_at; near.light_energy = hand_power; near.light_color = tint; far.visible = power > .002; far.light_energy = (.16 if _his_candle else .035) * power; far.light_color = tint
	if _his_candle: var d: Vector3 = p.eye() - at; d.y = 0.0; at += d.limit_length(.022); lamp.position = at                               # on his face, not under it
	shade_mat.set_shader_parameter("through", .95 * _lamp_on)
	var bright := clampf(power, 0.0, 1.5); _adapt = move_toward(_adapt, 1.0 if bright < .02 else 0.0, dt / (10.0 if bright < .02 else .5)); env.ambient_light_color = Color(.030, .034, .046).lerp(Color(.046, .034, .025), clampf(bright, 0.0, 1.0)); env.ambient_light_energy = lerpf(.30, .95, _adapt) if bright < .02 else 1.0
	for s in slit_mats: s.set_shader_parameter("street", .55 if bright < .02 else .40)

# ================================================================ building it

func _build() -> void:
	var we := WorldEnvironment.new(); env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(.075, .056, .040); we.environment = env; add_child(we)
	bedroom = Node3D.new(); add_child(bedroom)
	lamp = OmniLight3D.new(); add_child(lamp); lamp.omni_range = 7.5; lamp.omni_attenuation = 1.75; lamp.shadow_enabled = true; lamp.shadow_bias = .04; lamp.shadow_normal_bias = 1.0; lamp.light_cull_mask = 1; lamp.shadow_caster_mask = 1; lamp.light_specular = .5
	near = OmniLight3D.new(); add_child(near); near.omni_range = 2.5; near.omni_attenuation = .9; near.light_cull_mask = 2; near.light_specular = .4
	far = OmniLight3D.new(); add_child(far); far.omni_range = 6.0; far.omni_attenuation = .5; far.light_specular = 0.0
	_bedroom()
	m = Matches.new(); add_child(m); m.setup(p, _mat("dark_match")); m.full.visible = false; m.few.visible = true; m.busy = _busy; candle.busy = func(h: Hand) -> bool: return h == m.mh or h == m.bh or h == _lifting or h in _grab
	him = Him.new(); add_child(him); him.setup(p, func(id): return _mat(id)); _his_flame = Flame.new(); add_child(_his_flame); _his_flame.setup(1.0)
	_his_mat = m.stick_mat.duplicate(); _his_mat.set_shader_parameter("ember", 1.0); _his_stick = MeshInstance3D.new(); add_child(_his_stick); _his_stick.mesh = m.stick.mesh; _his_stick.material_override = _his_mat; _his_stick.layers = 2; _his_stick.visible = false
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
	all.free(); Build.model(bedroom, "dark_bed", _in_bed("dark_bed")); _make_quilt(); hung = Build.model(bedroom, "him_hung", _in_bed("him_hung")); hung.position = HOOK
	all = load("res://art/dark_table.glb").instantiate(); var tm := _in_bed("dark_table"); shade_mat = _in_bed("dark_table"); _node(all, "table", tm, bedroom).position = TABLE; _node(all, "lamp", tm, bedroom).position = LAMP; var sh := _node(all, "shade", shade_mat, bedroom); sh.position = LAMP; sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	phone = _node(all, "phone", tm, self); handset = _node(all, "handset", tm, self); var c := _node(all, "clock", tm, bedroom); c.transform = Transform3D(Basis(Vector3.UP, .10), CLOCK); var b := _node(all, "book", tm, bedroom); b.transform = Transform3D(Basis(Vector3.UP, .22), Vector3(.930, TOP, .125))
	candle = Candle.new(); add_child(candle); candle.setup(p, all, _mat("dark_table"), CANDLE); all.free()
	dial = c; var dm := ShaderMaterial.new(); dm.shader = load("res://episodes/meet_your_match/dial.gdshader"); var q := QuadMesh.new(); q.size = Vector2(.096, .096); Build.mesh(c, q, Vector3(0, .066, .0225), dm)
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

func _put_phone(at: Vector3, yaw: float) -> void:
	_phone_top = at.y; phone.transform = Transform3D(Basis(Vector3.UP, yaw), at); _stuck = 0.0; _back = 0.0; _lifting = null; handset.global_transform = _cradle()
var _phone_top := TOP

## Straight to a later part, for testing.
func _jump_to() -> void: p.dark(0.0); _lamp_on = 0.0
func _burn_down(k: String) -> void:
	if k == "call": return
	candle.light(); m.empty = true; m.few.visible = false; candle.left = {"down": .80, "door": .65, "hook": .55, "under": .40, "again": .25, "dark": .05, "face": .05}[k]
	if k in ["down", "door"]: return
	door.rotation.y = .40
	if k == "hook": return
	hung.visible = false; door.rotation.y = 0.0; Snd.stop(_loops.clock)
	if k == "under": return
	_pull = 2.45; _quilt_there(false); m.lose()
	if k == "again": return
	candle.out(""); candle.may_hold = false
