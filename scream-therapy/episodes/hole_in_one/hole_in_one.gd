extends Episode
## HOLE IN ONE. Trypophobia, about six minutes, sitting down.
##
## Room two of the clinic, on the evening of The Eye of the Needle, which goes on behind the wall on your right. You have brought some in a matchbox.
## There is nothing on your hand. Dr. Pell knows that as soon as she slides the box open, and never once says that she can see them.
## Scene frame: you sit at the origin and look along -z over the table at the doctor.

const ROOM := [-1.50, 1.45, -2.45, 1.15]         # left, right, front, back: the same as in tools/build_skin_props.py
const TALL := 2.55
const DOOR := [.54, 1.30, 2.04]
const WINDOW := [-1.52, -.52, 1.02, 1.98]        # in the left wall
const LAMP := [-.31, .31, -1.36, -.14]
const TOP := .74
const EYE := Vector3(0, 1.20, 0)
const SEAT := Vector3(0, -.28, -1.10)            # where she sits
const PUSHED := Vector3(-.40, 0, -1.47)          # and where the stool goes when she gets up
const HOME := Vector3(.006, .0285, -.262)        # your wrist on the towel, from the top of the table. For a right hand
const TURNED := .11
const OVER := Vector3(0, .115, -.285)            # the middle of the glass over it
const TILT := .35
const SWITCH := Vector3(.405, 1.145, -2.42)
const NEXT_DOOR := Vector3(1.9, 1.45, -1.0)
const PEN_TIP := .040
const TW_TIP := .052
const LAST := 95                                 # the hole with the thread in it
const THUMB: Array[Vector3] = [Vector3(-.024, -.014, -.028), Vector3(-.046, -.016, -.056), Vector3(-.064, -.016, -.084), Vector3(-.076, -.018, -.106)]

var env: Environment
var room: Node3D
var pell: Person
var pell_mat: ShaderMaterial
var legs: Legs
var glass: Glass
var pits: Pits
var hers: Hand                                   # her own hand, as it looks under the glass
var her_pits: Pits
var solid := Solid.new()
var door: Array[Node3D] = []
var swivel: Node3D
var lamp: SpotLight3D
var lamp_glass: StandardMaterial3D
var fill: OmniLight3D
var hall: OmniLight3D
var dusk: OmniLight3D
var ground: ShaderMaterial                       # the ground glass in the door
var phone: Node3D
var cable: ShaderMaterial
var box: Node3D
var drawer: Node3D
var bits: Array[Node3D] = []
var dish: Node3D
var body: SeaBody
var roll: Node3D
var pen: Node3D
var cap: Node3D
var biro: Node3D
var folder: Node3D
var tw: Node3D
var blades: Array[Node3D] = []
var strip: Node3D
var strip_mats: Array[ShaderMaterial] = []
var thread: Node3D
var thread_mats: Array[ShaderMaterial] = []
var grubs: Array[Node3D] = []                    # [0] is the one to copy
var fluffs: Array[Node3D] = []
var wraps: Array[ShaderMaterial] = []
var wrap_mesh: MeshInstance3D

var own: Hand                                    # the one with the holes: the one you did not sign with
var other: Hand
var sx := -1.0                                   # -1 it is your left
var _own_glass: ShaderMaterial
var _other_glass: ShaderMaterial
var _now := 0.0
var _held := {}
var _loops := {}
var _gaze := "you"                               # what she looks at: you, glass, down, or a place
var _gaze_at := Vector3.ZERO
var _on_towel := false                           # she has asked for it
var _laid := false                               # and there it is
var _lay_at := Vector3.ZERO
var _lay_yaw := 0.0
var _itch := 0.0
var _relief := 0.0
var _next_itch := 0.0
var _may_scratch := false
var _nail := [Vector3.INF, Vector3.INF, Vector3.INF]
var _scratched := 0.0
var _scratch_sound := 0.0
var _peel := 0.0
var _peeling: Hand = null
var _peel_from := Vector3.ZERO
var _has := ""                                   # what is in your other hand
var _pen_ready := false
var _tw_ready := false
var _tools_from := Vector3.ZERO                  # where the tool in your hand came from
var _inked := 0.0
var _ink_at := Vector2.INF
var _up_for := 0.0
var _shut_was := false
var _open := 1.0                                 # how far the tweezers are open
var _by_grip := false
var _catch := -1
var _load: Node3D = null
var _pulled := 0
var _th := {"on": false, "out": .009, "gone": false, "held": false, "tight": 0.0, "pulls": 0}
var _lift := 0.0                                 # how far the thread lifts your finger
var _limp := 0.0                                 # it has come away: the finger stays bent
var _dark := false
var _roll := 0.0
var _heights: Image

func run() -> void:
	_build()
	p.wants_out.connect(func(): set_process(false))
	p.place(EYE, Vector3.FORWARD, Vector3.UP); p.limits = AABB(); p.lids(1.0); p.pulse = 64.0; p.breathing = true; Snd.muffle(20000.0)
	for h in p.hands: h.walls = _out if h == other else solid.out
	p.walls = solid.out
	if from != "": _jump_to()
	await prepare()
	var parts := {"": _room_two, "glass": _under_the_glass, "line": _the_line, "bell": _room_one, "alone": _alone, "thread": _the_long_one, "light": _the_light, "cover": _covered, "call": _first_one, "end": _how_many}
	var on := false
	for k: String in parts:
		on = on or k == from
		if on: await parts[k].call()
	finished.emit()

# ================================================================ the script

func _room_two() -> void:
	pell.visible = false; _gaze = "down"
	p.tween_dark(1.0, 0.0, 4.0); await wait(7.5)
	# somebody in the corridor, then the door
	_stand(Vector3(.95, 0, -3.45), .0); pell.visible = true; _look_to(Vector3(.92, 1.3, -1.0)); tween(.8, func(v): hall.light_energy = v, hall.light_energy, .55)
	for i in 3: Snd.play("step%d" % i, Vector3(1.3 - .1 * i, .1, -3.7 + .1 * i), -9.0 + i); await wait(.52)
	Snd.play("latch", Vector3(.62, 1.0, -2.42), -6.0); move_hand(true, Person.grip(Vector3(.70, 1.02, -2.62), Vector3(-.2, .1, 1), Vector3(0, -1, .2)), .4); await wait(.45)
	Snd.play("hinge", Vector3(1.28, 1.2, -2.42), -13.0); tween(1.1, _door, 0.0, 1.32); await wait(.65)
	walk(Vector3(.84, 0, -2.10), .0, 1.5); _gaze = "you"; await wait(.9); say("s1"); await wait(.7)
	hands_down(.6); tween(1.2, _door, 1.32, 0.0, Tween.TRANS_SINE); Clock.wait(1.15).connect(func(): Snd.play("door_shut", Vector3(.92, 1.0, -2.45), -15.0); tween(1.0, func(v): hall.light_energy = v, .55, .16))
	turn(-.9, .8); await wait(.8); walk(Vector3(.20, 0, -1.52), -.35, 1.7); await wait(1.75); walk(Vector3(SEAT.x, 0, SEAT.z), 0.0, .9); await wait(1.0)
	await _sit(); await wait(1.2)
	_look_to(_at(box)); await say("s2"); await wait(.3)
	# She slides it open, and looks for as long as it takes to be sure.
	hold(box, true, Vector3(-.012, 0, 0), Vector3(-.35, -.2, .9), Vector3(.9, -.2, .2), func(): return _box_up(), .9); _held[box].grip = IN_PALM; Snd.play("h_box", box, -6.0); await wait(1.0)
	move_hand(false, _at_drawer(), .7); await wait(.7); on_drawer = true
	Snd.play("h_box", box, -1.0); tween(.9, func(v): drawer.position.x = v, 0.0, -.040); await wait(1.0); on_drawer = false; move_hand(false, _on_table(false, Vector3(-.19, 0, -.70)), .8)
	_gaze = "box"; await wait(3.4); _gaze = "you"; await wait(2.0); _gaze = "box"; await wait(1.4); _gaze = "you"
	await say("s3"); await wait(3.0); await say("s4")
	move_hand(false, _at_drawer(), .6); await wait(.6); on_drawer = true; Snd.play("h_box", box, -3.0); tween(.5, func(v): drawer.position.x = v, -.040, 0.0); await wait(.6); on_drawer = false
	_put_box_away(); await wait(1.4); await _gloves(); await wait(.4)

func _under_the_glass() -> void:
	_on_towel = true; _gaze = "towel"; say("s5"); move_hand(true, _on_table(true, Vector3(.13, 0, -.56), .5), .7); await wait(.6); _look_to(Vector3(0, TOP, -.33)); await wait(4.4); _gaze = "you"
	await _until(func(): return _laid, 14.0)
	await wait(.6)
	# the lamp with the glass in it
	move_hand(false, _on_ring(false), .8); _gaze = "ring"; await wait(.85); Snd.play("lamp_on", glass.parts.head, -9.0, "World", .6); _ring_on(); await wait(.7); hands_follow_ring = true
	Snd.play("e_stool0", glass.parts.arm_a, -14.0, "World", 1.0, 1.7); glide(_over(), 1.9); await wait(1.0); await say("s6"); hands_follow_ring = false; hands_rest(.8); await wait(1.6)
	_gaze = "glass"; await wait(1.8); await say("s7"); _peel_ready = true
	await _until(func(): return _peel >= 1.0, 11.0)
	if _peel < 1.0: await _she_peels()
	_peel_ready = false; await wait(.7); await _she_shows(); _itch = .12; await wait(.4); _gaze = "you"; await wait(2.6); _gaze = "glass"; await wait(3.6); _gaze = "you"; await wait(.8)
	# the ring
	_give_pen(); await say("s8"); _pen_ready = true
	await _until(func(): return _ringed(), 9.0)
	if not _ringed() and _inked < .01: await say("s9"); await _until(func(): return _ringed(), 10.0)
	if _inked > .01 and not _ringed(): await _until(func(): return _ringed(), 9.0)
	if _inked < .02: await _she_draws()
	_pen_ready = false; if _has == "pen": _let_go()
	await wait(.6); _pen_away(); _gaze = "you"; await say("s10"); await wait(4.0); _gaze = "glass"; await wait(1.2); await say("s11"); await wait(.6)
	pits.least = 1.0; pits.want[2] = .35; own.buzz(.12, .5); await wait(2.6); pits.want[2] = -1.0; pits.least = 0.0; _gaze = "you"; await wait(1.4)
	await say("s12"); await wait(3.4); await say("s13"); await wait(1.0)

func _the_line() -> void:
	_may_scratch = true; say("s14"); await wait(1.6); _take_notes(); _itch = .35; _spread(1.0, 26, 2.1, 1.3); await wait(6.0)
	_write_for(3.0); await wait(3.4); tween(14.0, func(v): _itch = v, .35, .80); _gaze = "you"; await say("s15"); _gaze = "notes"; _write_for(4.0); await wait(4.6)
	await say("s16"); _write_for(3.6); await wait(4.4); _gaze = "you"; await wait(.6); await say("s17"); await wait(1.0); _write_for(2.4); _gaze = "notes"; await wait(2.8); _gaze = "you"; await say("s18"); _gaze = "notes"; await wait(2.0)

func _room_one() -> void:
	for i in 4:
		Snd.play("e_buzz", NEXT_DOOR, -4.0 + i)
		if i == 1: _look_to(NEXT_DOOR)
		await wait([.9, 1.25, 1.2, 1.2][i])
	await say("s19"); Snd.play("e_buzz", NEXT_DOOR, 0.0); Clock.wait(1.2).connect(func(): Snd.play("e_buzz", NEXT_DOOR, 0.0)); _drop_notes(); await wait(.7)
	hands_down(.8); await _rise(); _gaze = "you"; await say("s20"); _look_to(_at(tw)); await wait(1.0); _gaze = "you"; await wait(.6)
	_look_to(Vector3(.92, 1.3, -2.4)); walk(Vector3(.36, 0, -1.70), PI + .0, 1.5); await wait(1.3); walk(Vector3(.90, 0, -2.02), PI, 1.0); await wait(.9)
	Snd.play("latch", Vector3(.62, 1.0, -2.42), -8.0); tween(.9, _door, 0.0, 1.30); hall.light_energy = .5; await wait(.55); walk(Vector3(.90, 0, -3.35), PI, 1.6); await wait(1.3); tween(1.0, _door, 1.30, 0.0); await wait(.95)
	Snd.play("door_shut", Vector3(.92, 1.0, -2.45), -13.0); tween(.8, func(v): hall.light_energy = v, .5, .16); pell.visible = false; _gaze = "down"
	for i in 4: Snd.play("step%d" % i, Vector3(1.2 + .35 * i, .1, -3.3), -14.0 - 2.0 * i); await wait(.5)

func _alone() -> void:
	_may_scratch = true; _tw_ready = true; pits.least = 1.0; tween(30.0, func(v): _itch = v, _itch, 1.0); tween(26.0, func(v): pits.stir = v, 0.0, .9); _spread(0.0, 100, 1.9, 1.0)
	_loops["squirm"] = Snd.play("h_squirm_loop", own, -40.0, "World", .35); tween(24.0, func(v): _loops.squirm.gain = v, 0.0, 30.0)
	await wait(3.0); Snd.play("e_buzz", NEXT_DOOR, -3.0); await wait(3.6); Snd.play("latch", NEXT_DOOR + Vector3(0, -.4, 1.2), -16.0); await wait(1.2)
	await say("s21", NEXT_DOOR + Vector3(0, 0, .5)); await wait(1.1); await say("s22", NEXT_DOOR); await wait(1.2)
	if _pulled == 0: await say("s38", NEXT_DOOR + Vector3(0, 0, .5), 5.0); await wait(1.4)
	for i in 5: Snd.play("step%d" % (i % 4), Vector3(1.6 - .10 * i, .1, -3.2 + .02 * i), -17.0 + 1.6 * i); await wait(.62)
	# He turns out the lights on his way. There is nobody there who would have said anything.
	ground.set_shader_parameter("near", .35); tween(1.5, func(v): ground.set_shader_parameter("who", v), .55, .02, Tween.TRANS_QUAD, Tween.EASE_OUT); await wait(1.6); tween(.7, func(v): ground.set_shader_parameter("near", v), .35, 1.0); await wait(2.3)
	Snd.play("switch", Vector3(.95, 1.2, -2.7), -2.0); _lights(false); p.pulse = 84.0; ground.set_shader_parameter("who", 9.0); await wait(1.2)
	for i in 4: await wait(.62); Snd.play("step%d" % (i % 4), Vector3(.9 - .35 * i, .1, -3.3), -11.0 - 2.2 * i)
	var t := 0.0
	var more := false; var tick := 5.0
	while _pulled < 5 and t < (44.0 if _pulled > 0 or _has != "" else 27.0):          # who has not touched the tweezers by now is not going to
		await wait(.25); t += .25
		if _has == "" and _pulled == 0 and t > tick: tick += 8.0; Snd.play("e_steel3", tw, -10.0, "World", .8, 1.3); other.buzz(.25, .05); own.buzz(.5, .3)      # they shift a little where they lie
		if not more and (_pulled >= 2 or t > 16.0 and _pulled == 1): more = true; say("s39", NEXT_DOOR + Vector3(0, 0, .5), 5.0)
	await wait(3.0)

func _the_long_one() -> void:
	if _dark == false: _lights(false)
	if not pits.there(LAST): pits.begin(LAST, 1.6); pits.pace[LAST] = .7
	await wait(3.0); _th.on = true; thread.visible = true; pits.up[LAST] = Pits.NOBODY; pits.want[LAST] = Pits.NOBODY; tween(3.0, func(v): _th.out = v, .001, .010)
	var t := 0.0; var most := 34.0 if _pulled > 0 or _has != "" else 20.0
	while not _th.gone and t < most:
		await wait(.25); t += .25
		if _th.held or _catch >= 0: most = maxf(most, t + 14.0) if t < 80.0 else most
	if _th.gone: await wait(3.8)
	else: _tw_ready = false

func _the_light() -> void:
	for i in 5: Snd.play("step%d" % (i % 4), Vector3(1.7 - .18 * i, .1, -3.3), -14.0 + 1.6 * i); await wait(.5)
	_stand(Vector3(.92, 0, -3.2), 0.0); pell.visible = true; _gaze = "you"; Snd.play("latch", Vector3(.62, 1.0, -2.42), -5.0); hall.light_energy = .42; tween(.9, _door, 0.0, 1.32); await wait(.5)
	walk(Vector3(.80, 0, -2.26), 0.0, 1.4); say("s23", null, 8.5); _look_to(Vector3(1.6, 1.4, -2.0)); await wait(3.4); _gaze = "you"; await wait(maxf(Snd.length("s23") - 3.2, .3)); await wait(.9)
	move_hand(false, Person.grip(SWITCH + Vector3(.03, 0, .035), Vector3(-.1, .25, -1), Vector3(0, -1, 0)), 1.0); await say("s24"); await wait(.25)
	Snd.play("switch", SWITCH, 0.0); _lights(true); _see(); p.pulse = 118.0; Snd.fade(_loops.squirm, -60.0, .05, true); _loops.erase("squirm"); await wait(1.5)
	if _pulled == 0 and not _th.gone: await _whole(); return
	hands_up(); _gaze = "hand"; say("s25"); await wait(.9); walk(Vector3(.22, 0, -1.55), .12, 1.0); await wait(.9); walk(Vector3(SEAT.x, 0, SEAT.z), 0.0, .8); await wait(.9); await _sit(); await wait(.3)
	_tw_ready = false; if _has == "tweezers": _take_from_you()
	_gaze = "you"; await say("s26"); await wait(.7); await say("s27"); await wait(1.0)
	if not _th.gone: return
	_gaze = "tweezers"; await wait(1.4); _gaze = "you"; await say("s28"); await wait(1.2); _gaze = "hand"; await say("s29"); await wait(4.5); _gaze = "you"; await say("s30"); await wait(.6)

func _covered() -> void:
	if _pulled == 0 and not _th.gone: return
	_glide_off(1.6); hold(roll, false, Vector3(0, .012, 0), Vector3(-.2, -.4, .9), Vector3(.3, -.9, .1), _roll_at, .8); await wait(.9)
	move_hand(true, _hold_hand(), .8); await wait(.8); hand_held = true; tween(.9, func(v): _raised = v; pell.lean = .13 + 3.6 * v, 0.0, .085); await wait(.9)
	wrap_mesh.visible = true; _winding = true; var t := tween(9.0, func(v): _round = v, 0.0, 7.4)
	for i in 6: Clock.wait(.6 + 1.4 * i).connect(func(): Snd.play("cloth%d" % (i % 3), own, -13.0, "World", .5); own.buzz(.10, .4))
	_gaze = "hand"; await t.finished; _winding = false; tween(.4, func(v): pell.curl_r = v, .75, .35); tween(.8, func(v): _raised = v; pell.lean = .13 + 3.6 * v, .085, 0.0); await wait(.8); hand_held = false; drop(roll); roll.visible = false; Snd.play("e_tape", own, -8.0); await wait(.9); _gaze = "you"; hands_down(.7); await wait(.8)

## The first one comes through while she is on the telephone.
func _first_one() -> void:
	if _pulled == 0 and not _th.gone: return
	await _rise(); _look_to(phone.global_position); walk(Vector3(.40, 0, -1.72), PI, 1.6); await wait(1.8)
	Snd.play("phone_up", phone, -4.0); _take_phone(_at_her_ear, .8); await wait(1.2)
	for i in 3: Snd.play("e_click%d" % i, Vector3(.405, 1.42, -2.40), -10.0); await wait(.24)
	await wait(1.0); turn(-.30, 1.7); _gaze = "you"; tween(8.0, func(v): _seep(0, v)); say("s31"); await wait(2.2); _scratches(true); await wait(maxf(Snd.length("s31") - 2.0, 1.0)); await wait(.5)
	_scr = false; tween(.4, func(v): pell.curl_l = v, .8, .35); move_hand(true, _side_hand(true), .45); await wait(.45); _look_to(_phone_home.origin); turn(PI * .95, .9); await wait(.55); Snd.play("phone_up", phone, -8.0); _put_back_phone(); await wait(1.4); _look_to(Vector3(0, TOP, -.33)); walk(pell.position, PI * .10, 1.2); await wait(1.3); _gaze = "you"; await say("s32"); await wait(.8)
	for i in 4: tween(5.0, func(v): _seep(i + 1, v)); await wait(.55)
	await wait(1.4)

## You left them alone.
func _whole() -> void:
	hands_down(.5); walk(Vector3(.22, 0, -1.55), .12, 1.4); await wait(1.4); walk(Vector3(SEAT.x, 0, SEAT.z), 0.0, 1.0); await wait(1.0); await _sit(); await wait(.6)
	_gaze = "glass"; await wait(1.6); _gaze = "you"; await say("s34"); await wait(1.2); await say("s35"); await wait(2.4); _scratches(true); await wait(2.2); _itch = 0.0

func _how_many() -> void:
	if pell.position.y > -.1: walk(Vector3(.22, 0, -1.55), .1, 1.5); await wait(1.5); walk(Vector3(SEAT.x, 0, SEAT.z), 0.0, 1.0); await wait(1.0); await _sit()
	_scratches(true); await wait(1.0); _gaze = "down"; _scratches(false); await _bare(); await wait(.3)
	# She pulls the glass over, to look at her own.
	_on_towel = false; hers_on = true; move_hand(true, _her_hand(), 1.1); _look_to(Vector3(.02, TOP, -.50)); await wait(1.2); move_hand(false, _on_ring(false), .7); await wait(.7); hands_follow_ring = true
	if glass.on < .5: _ring_on(); Clock.wait(.3).connect(func(): glass.on = .62)
	tween(1.6, func(v): lamp.light_energy = v, lamp.light_energy, lamp.light_energy * .42); glide(Glass.laid(Vector3(.024, TOP + .115, -.392), .46), 1.8); await wait(2.0); _gaze = "glass"; await wait(3.6)
	her_pits.least = 1.0; her_pits.stir = .8; _gaze = "you"; await say("s33"); her_pits.begin(her_pits.next(), .3); await wait(2.6); for i in 3: her_pits.begin(her_pits.next(), .3); await wait(.35)
	await wait(.8); p.dark(1.0); Snd.play("switch", SWITCH, -4.0); Snd.stop_all(.4); await wait(2.4)

# ================================================================ what she does

func say(id: String, who = null, vol := 3.0) -> void:
	Snd.play(id, pell._head if who == null else who, vol); await wait(maxf(Snd.length(id) - .25, .4))
func _until(done: Callable, most: float) -> void:
	var t := 0.0
	while not done.call() and t < most: await Clock.frame; t += get_process_delta_time()
func _at(n: Node3D) -> Vector3: return n.global_position
func _look_to(v: Vector3) -> void: _gaze = "at"; _gaze_at = v
func _stand(at: Vector3, yaw: float) -> void: pell.position = at; pell.rotation.y = yaw; pell.rest_later = true; pell._look = Vector3.ZERO; pell.lean = 0.0
func turn(yaw: float, sec: float) -> void:
	var a := pell.rotation.y
	tween(sec, func(k):
		var y := lerp_angle(a, yaw, k); var o := pell.position; var d := Basis(Vector3.UP, y - pell.rotation.y); pell.rotation.y = y
		for h in ["hand_l", "hand_r"]: var g: Transform3D = pell.get(h); pell.set(h, Transform3D(d * g.basis, o + d * (g.origin - o))))
func walk(to: Vector3, yaw: float, sec: float) -> void:
	if _held.is_empty(): pell.rest_later = true
	tween(sec, pell.stroll(to, yaw), 0.0, 1.0, Tween.TRANS_LINEAR)
func _sit() -> void:
	_stool_to(Vector3(SEAT.x, 0, SEAT.z), PI, .55); await wait(.35); Snd.play("e_stool1", SEAT + Vector3(0, .6, 0), -5.0); hands_rest(.9); tween(.9, func(k): pell.position.y = lerpf(0.0, SEAT.y, k); pell.lean = .13 * k + .20 * sin(k * PI)); await wait(.95)
func _stool_to(at: Vector3, yaw: float, sec: float) -> void: var a := swivel.position; var b := swivel.rotation.y; Snd.play("e_stool0", a.lerp(at, .5) + Vector3(0, .1, 0), -13.0, "World", 1.0, 1.25); tween(sec, func(k): swivel.position = a.lerp(at, k); swivel.rotation.y = lerp_angle(b, yaw, k), 0.0, 1.0, Tween.TRANS_SINE, Tween.EASE_OUT)
func _rise() -> void: Snd.play("e_stool0", SEAT + Vector3(0, .6, 0), -6.0); hands_down(.7); tween(.8, func(k): pell.position.y = lerpf(SEAT.y, 0.0, k); pell.lean = .13 * (1.0 - k) + .22 * sin(k * PI)); await wait(.85); _stool_to(PUSHED, PI + 1.1, .9)          # she shoves it back with her legs
func _low() -> bool: return pell.position.y < -.1
func _side_hand(left: bool) -> Transform3D:
	var g := pell.global_transform; var s := 1.0 if left else -1.0
	return Person.grip(g * Vector3(.13 * s, .86, .24), g.basis * Vector3(-.4 * s, -.3, 1.0), Vector3.DOWN) if _low() else Person.grip(g * Vector3(.255 * s, .925, .040), g.basis * Vector3(-.08 * s, -1.0, .22), g.basis * Vector3(-s, -.05, -.25))
func hands_down(sec: float) -> void: for left in [true, false]: move_hand(left, _side_hand(left), sec)
func _on_table(left: bool, at: Vector3, across := .55) -> Transform3D: var s := 1.0 if left else -1.0; return Person.grip(Vector3(at.x, TOP + .034, at.z), Vector3(-across * s, -.10, 1.0), Vector3(0, -1, .12))
func hands_rest(sec: float) -> void: for left in [true, false]: move_hand(left, _on_table(left, Vector3(.13 if left else -.13, 0, -.70)), sec)
func hands_up() -> void: var h := pell.head_at(); var b := pell.global_basis; for left in [true, false]: var s := 1.0 if left else -1.0; move_hand(left, Person.grip(h + b * Vector3(.035 * s, -.075, .135), Vector3(0, .9, 0) + b * Vector3(-.42 * s, 0, .05), b * Vector3(-.1 * s, 0, -1)), .45)
func move_hand(left: bool, to: Transform3D, sec: float) -> void:
	pell.rest_later = false; var go := pell.way(pell.hand_l if left else pell.hand_r, to)
	var f := func(k: float):
		if left: pell.hand_l = go.call(k)
		else: pell.hand_r = go.call(k)
	_still(left); pell.set_meta("tw_l" if left else "tw_r", tween(sec, f, 0.0, 1.0, Tween.TRANS_LINEAR))
func _still(left: bool) -> void:
	var key := "tw_l" if left else "tw_r"
	if pell.has_meta(key) and pell.get_meta(key).is_valid(): pell.get_meta(key).kill()

const HOLD := Vector3(.104, -.071, .029)         # between thumb and finger, seen from the wrist (a left hand; the right is its mirror)
func _grip(left: bool, at: Vector3, fingers: Vector3, palm: Vector3) -> Transform3D:
	var g := Person.grip(Vector3.ZERO, fingers, palm); g.origin = at - g.basis * (HOLD * Vector3(1, 1, 1 if left else -1)); return g
## She picks a thing up, and it goes where to() says. at, fingers and palm are in the frame of the thing. Her hand goes with it.
func hold(n: Node3D, left: bool, at: Vector3, fingers: Vector3, palm: Vector3, to: Callable, sec: float, fist := false) -> void:
	_still(left); pell.rest_later = false; n.visible = true; _held[n] = {"left": left, "grip": _grip(left, at, fingers, palm), "at": to, "was": n.global_transform, "w": 0.0, "hand": pell.hand_l if left else pell.hand_r, "fist": fist}
	var e: Dictionary = _held[n]; tween(sec, func(v): e.w = v)
	if fist: tween(minf(sec, .4), func(v): pell.set("curl_l" if left else "curl_r", v), .35, .62); return
	if left: tween(minf(sec, .4), func(v): pell.fine_l = v, pell.fine_l, 1.0)
	else: tween(minf(sec, .4), func(v): pell.fine_r = v, pell.fine_r, 1.0)
func drop(n: Node3D) -> void:
	if not _held.has(n): return
	var e: Dictionary = _held[n]; _held.erase(n)
	if e.fist: tween(.3, func(v): pell.set("curl_l" if e.left else "curl_r", v), .62, .35); return
	if e.left: tween(.3, func(v): pell.fine_l = v, 1.0, 0.0)
	else: tween(.3, func(v): pell.fine_r = v, 1.0, 0.0)
func _carry() -> void:
	for n: Node3D in _held.keys():
		if n == roll and _winding: n.global_transform = _held[n].at.call(); continue
		var e: Dictionary = _held[n]; var to: Transform3D = e.at.call(); var pick := smoothstep(0.0, .35, float(e.w)); var lift := smoothstep(.30, 1.0, float(e.w)); n.global_transform = (e.was as Transform3D).interpolate_with(to, lift) if e.w < 1.0 else to
		var g := n.global_transform.orthonormalized() * (e.grip as Transform3D); g = (e.hand as Transform3D).orthonormalized().interpolate_with(g.orthonormalized(), pick if e.w < 1.0 else 1.0)
		if e.left: pell.hand_l = g
		else: pell.hand_r = g
func _put(n: Node3D, to: Transform3D, sec: float) -> void: var a := n.global_transform; tween(sec, func(k): n.global_transform = a.interpolate_with(to, k))

# ---- the matchbox
func _box_home() -> Transform3D: return Transform3D(Basis(Vector3.UP, .35), Vector3(-sx * .045, TOP + .0077, -.585))
func _box_up() -> Transform3D: return Transform3D(Basis(Vector3.UP, .04), Vector3(.0, TOP + .0077, -.600))
var on_drawer := false
var IN_PALM := _grip(true, Vector3(.027, .005, -.004), Vector3(-.50, -.42, .80), Vector3(.05, -1, -.3))      # she holds it down by one end, so you can see into it
func _at_drawer() -> Transform3D: var b := box.global_transform; return _grip(false, b * Vector3(drawer.position.x - .030, .002, 0), b.basis * Vector3(.50, -.42, .80), b.basis * Vector3(-.05, -1, -.3))
func _box_away() -> Transform3D: return Transform3D(Basis(Vector3.UP, -.25), Vector3(-.33, TOP + .0077, -.63))
func _put_box_away() -> void:
	hold(box, true, Vector3(-.012, 0, 0), Vector3(-.35, -.2, .9), Vector3(.9, -.2, .2), _box_away, .9); _held[box].grip = IN_PALM; hands_rest_one(false); await wait(.95); drop(box); Snd.play("h_box_down", box, -6.0); hands_rest_one(true)
func hands_rest_one(left: bool) -> void: move_hand(left, _on_table(left, Vector3(.13 if left else -.13, 0, -.70)), .7)
func _gloves() -> void:
	hands_down(.6); _gaze = "down"; await wait(.8); Snd.play("e_glove", SEAT + Vector3(.1, .9, .3), -5.0); await wait(1.1); pell_mat.set_shader_parameter("gloves", 1.0); pell_mat.set_shader_parameter("skin", GLOVE); Snd.play("e_glove", SEAT + Vector3(-.1, .9, .3), -4.0, "World", 1.0, .94); await wait(.9); _gaze = "you"; hands_rest(.7); await wait(.5)
func _bare() -> void:
	hands_down(.6); await wait(.7); Snd.play("e_glove", SEAT + Vector3(.1, .9, .3), -3.0, "World", 1.0, .9); await wait(.8); Snd.play("e_glove", SEAT + Vector3(-.1, .9, .3), -4.0, "World", 1.0, .85); pell_mat.set_shader_parameter("gloves", 0.0); pell_mat.set_shader_parameter("skin", SKIN); await wait(.7)
const GLOVE := Color(.30, .43, .53)
const SKIN := Color(.55, .395, .325)

# ---- the glass
var hands_follow_ring := false
func _over() -> Transform3D: return Glass.laid(OVER + Vector3(0, TOP, 0), TILT)
func _aside() -> Transform3D: return Glass.laid(Vector3(.34, TOP + .30, -.60), .95, -.5)
func _on_ring(left: bool) -> Transform3D: var s := 1.0 if left else -1.0; return _grip(left, glass.lay * Vector3(.0885 * s, .012, -.004), Vector3(-.35 * s, -.25, 1.0), Vector3(-.7 * s, -.5, 0))
func glide(to: Transform3D, sec: float) -> void: var a := glass.lay; tween(sec, func(k): glass.lay = a.interpolate_with(to, k).translated(Vector3(0, .05 * sin(k * PI), 0)))
func _ring_on() -> void: for q in [[.0, .7], [.07, .15], [.16, 1.0]]: Clock.wait(q[0] + .001).connect(func(): glass.on = q[1])
func _glide_off(sec: float) -> void: move_hand(false, _on_ring(false), .5); await wait(.5); hands_follow_ring = true; glide(_aside(), sec); await wait(sec); hands_follow_ring = false

# ---- the plaster, if you would rather not
var _peel_ready := false
func _strip_end() -> Vector3: return own.frame() * Vector3(.0036 + .034 * cos(.16), .012, -.0572 - .034 * sin(.16))
func _she_peels() -> void:
	move_hand(false, _grip(false, _strip_end() + Vector3(0, .012, 0), Vector3(-.2, -.75, .7), Vector3(.1, -.6, -.5)), .8); tween(.5, func(v): pell.fine_r = v); await wait(.85); Snd.play("h_plaster", own, -2.0, "World", .5)
	var a := pell.hand_r; tween(1.5, func(v): _peel = maxf(_peel, v); pell.hand_r = a.translated((own.frame().basis * Vector3(-.055, .035, 0)) * v), _peel, 1.0); own.buzz(.3, 1.2); await wait(1.55); _strip_down(); tween(.4, func(v): pell.fine_r = v, 1.0, 0.0); hands_rest_one(false)
var _strip_free = null
func _strip_down() -> void:
	_peel = 1.0; var a := strip.global_transform; _strip_free = a; var to := Transform3D(Basis(Vector3.UP, .9) * Basis(Vector3.BACK, PI), Vector3(-sx * .185, TOP + .016, -.47)) * Transform3D(Basis.IDENTITY, Vector3(0, -.012, .057)); if a.basis.determinant() < 0.0: to.basis = to.basis * Basis.from_scale(Vector3(-1, 1, 1))
	tween(.7, func(k): _strip_free = Transform3D(Basis(a.basis.x.lerp(to.basis.x, k), a.basis.y.lerp(to.basis.y, k), a.basis.z.lerp(to.basis.z, k)), a.origin.lerp(to.origin, k) + Vector3(0, .05 * sin(k * PI), 0)))

# ---- a bit of fluff, and what tweezers are for
var _fluff: Node3D
var _fluff_on := false                           # it sticks to your hand
var _tip_now := Vector3.ZERO
var _tip_v := Vector3.ZERO
var _tip_to := Callable()
func _fluff_at() -> Vector2: return _five() + Vector2(.014, -.017)
func _on_fluff(up: float) -> Vector3: var f := own.frame(); var at := _fluff_at(); return f * Vector3(at.x, _height(at.x, at.y) + .0007, at.y) + Vector3(0, up, -up * .5)
func _above(v: Vector3) -> Vector3: return v
func _she_shows() -> void:
	if _fluff == null: return
	var left := sx < 0.0; var s := 1.0 if left else -1.0; var lie := _tw_home(); var on := Basis(Vector3.UP, PI - .45 * s) * Basis(Vector3.RIGHT, -.86)
	_gaze = "hand"; _open = 1.0; say("s36"); tween(1.0, func(v): pell.lean = v, pell.lean, .30); _tip_now = lie.origin + Vector3(0, .06, -.02); _tip_to = _on_fluff.bind(.050)
	Snd.play("e_steel2", tw, -7.0, "World", .6); hold(tw, left, Vector3(0, 0, .052), Vector3(.05 * s, -.3, -1), Vector3(.2 * s, -1, .1), func(): return Transform3D(on, _tip_now), 1.1)
	await wait(1.5)
	_tip_to = _on_fluff.bind(.0); await wait(maxf(Snd.length("s36") - 1.4, .7))
	say("s37"); await wait(.5); tween(.25, func(v): _open = v, 1.0, 0.0); Snd.play("e_pick0", tw, -5.0, "World", .5); own.buzz(.35, .05); await wait(.75)
	_tip_to = _on_fluff.bind(.007); _fluff_on = false; own.buzz(.25, .4); await wait(.55); own.buzz(.6, .05); Snd.play("h_open1", own, -9.0, "World", .4)      # that is all there is to it
	_tip_to = _on_fluff.bind(.085); await wait(.8); _gaze = "you"; var c := dish.global_position; _tip_to = _above.bind(c + Vector3(0, .040, 0)); await wait(1.0)
	_gaze = "tweezers"; tween(.2, func(v): _open = v, 0.0, 1.0); await wait(.15); var a := _fluff.global_transform; tween(.12, func(k): _fluff.global_transform = Transform3D(a.basis, a.origin.lerp(c + Vector3(.004, .003, .002), k)), 0.0, 1.0, Tween.TRANS_QUAD, Tween.EASE_IN); await wait(.5)
	tween(.6, func(v): pell.lean = v, pell.lean, .56); var from_ := tw.global_transform; tween(.7, func(k): _lay_down = k); _held[tw].at = _laying.bind(from_, lie); await wait(.75); Snd.play("e_steel3", tw, -9.0, "World", .6); drop(tw); tween(.8, func(v): pell.lean = v, pell.lean, .13); hands_rest_one(left); _tip_to = Callable(); await wait(.5)
var _lay_down := 0.0
func _laying(a: Transform3D, b: Transform3D) -> Transform3D: return a.interpolate_with(b, _lay_down).translated(Vector3(0, .03 * sin(_lay_down * PI), 0))

# ---- the pen
func _pen_home() -> Transform3D: return Transform3D(Basis(Vector3.UP, .25 * sx) * Basis(Vector3.RIGHT, .012), Vector3(-sx * .150, TOP + .0064, -.36))
func _give_pen() -> void:
	pen.global_transform = Transform3D(Basis(Vector3.UP, PI), pell.global_transform * Vector3(-.12, .95, .20)); hold(pen, false, Vector3(0, 0, .085), Vector3(.1, -.35, -1), Vector3(0, -1, .2), _pen_home, 1.3); await wait(1.4); Snd.play("pen_down", pen, -8.0); drop(pen); cap.visible = true; cap.global_transform = _pen_home() * Transform3D(Basis(Vector3.UP, .5), Vector3(.030, .0, .035)); hands_rest_one(false)
func _pen_away() -> void:
	hold(pen, false, Vector3(0, 0, .085), Vector3(.1, -.35, -1), Vector3(0, -1, .2), func(): return Transform3D(Basis(Vector3.UP, PI), pell.global_transform * Vector3(-.14, .80, .22)), 1.4); await wait(1.45); pen.visible = false; cap.visible = false; drop(pen); hands_rest_one(false)
func _five() -> Vector2:
	var c := Vector2.ZERO; for i in 5: c += Vector2(pits.at[i][0], pits.at[i][1]) / 5.0
	return c
func _ringed() -> bool: return _inked > .075 and _up_for > .9
func _she_draws() -> void:
	var c := _five(); var r := .0; for i in 5: r = maxf(r, c.distance_to(Vector2(pits.at[i][0], pits.at[i][1])) + .0065)
	var turn_ := [0.0]; hold(pen, false, Vector3(0, 0, .052), Vector3(-.15, -.30, -1), Vector3(-.2, -1, .1), func(): return _drawing_at(c, r, turn_[0]), 1.2); say("s9b"); await wait(1.3); var at := [c + Vector2(r, 0)]; var voice := Snd.play("pen_loop", own, -9.0, "World", .5)
	var t := tween(4.6, func(v): turn_[0] = v; var q := c + Vector2(cos(v), sin(v) * (1.0 + .05 * sin(v * 2.0))) * r; pits.ink(at[0], q); at[0] = q, 0.0, TAU * 1.03, Tween.TRANS_SINE); own.buzz(.07, 4.4); await t.finished; Snd.fade(voice, -50.0, .1, true); _inked = 1.0
	await wait(.3)
func _drawing_at(c: Vector2, r: float, a: float) -> Transform3D:
	var q := c + Vector2(cos(a), sin(a)) * r; var tip := own.frame() * Vector3(q.x, _height(q.x, q.y) + .0004 + (.02 if a <= 0.0 else 0.0), q.y); var tail := Vector3(-.40, .80, -.50).normalized(); var side := Vector3.UP.cross(tail).normalized(); return Transform3D(Basis(side, tail.cross(side), tail), tip)

# ---- what she writes
var _scribble := 0.0
func _take_notes() -> void:
	folder.visible = true; folder.global_transform = Transform3D(Basis(Vector3.UP, PI), pell.global_transform * Vector3(0, .98, .20)); hold(folder, true, Vector3(.105, .001, .06), Vector3(-.8, 0, .5), Vector3(0, 1, 0), _notes_at, .9); await wait(.95); Snd.play("paper", folder, -8.0); drop(folder); move_hand(true, _on_table(true, Vector3(.15, 0, -.70), .9), .5)
	biro.global_transform = Transform3D(Basis(Vector3.UP, PI), pell.global_transform * Vector3(-.10, .95, .25)); var B := _biro_at().basis.inverse(); hold(biro, false, Vector3(0, 0, .036), B * Vector3(.42, -.26, .87), B * Vector3(.74, -.66, .05), _biro_at, .8); _gaze = "notes"
func _notes_at() -> Transform3D: return Transform3D(Basis(Vector3.UP, PI + .06), Vector3(.0, TOP + .0005, -.665))
func _biro_at() -> Transform3D:
	var line := fposmod(_now * .16, 4.0); var row := floorf(line); var u := line - row; var back := smoothstep(.90, 1.0, u); var k := smoothstep(0.0, .3, _scribble) * smoothstep(0.0, .015, u) * (1.0 - smoothstep(.885, .905, u))          # at the end of a line she lifts it and goes back to where the next one starts
	var x := .052 - .10 * minf(u / .90, 1.0) + .10 * back; var tip := _notes_at() * Vector3(-x, .0024 + .006 * (1.0 - k) + .010 * sin(PI * back), .035 + .020 * lerpf(row, fposmod(row + 1.0, 4.0), back) + .0022 * sin(_now * 23.0) * k); var tail := Vector3(-.42, .78, -.46).normalized(); var side := Vector3.UP.cross(tail).normalized(); return Transform3D(Basis(side, tail.cross(side), tail), tip + Vector3(.0016 * sin(_now * 17.0) * k, 0, 0))
func _write_for(sec: float) -> void: var v := Snd.play("pen_loop", folder, -10.0, "World", .6); tween(.2, func(k): _scribble = k); await wait(sec); Snd.fade(v, -50.0, .12, true); tween(.2, func(k): _scribble = k, 1.0, 0.0)
func _drop_notes() -> void: drop(biro); _put(biro, _notes_at() * Transform3D(Basis(Vector3.UP, .9), Vector3(-.03, .0068, .02)), .35); Snd.play("pen_down", folder, -8.0)

# ---- the bandage
var _winding := false
var hand_held := false
var _round := 0.0
func _hand_middle() -> Transform3D: var f := own.frame(); return Transform3D(f.basis.orthonormalized() if f.basis.determinant() > 0.0 else (f.basis * Basis.from_scale(Vector3(-1, 1, 1))).orthonormalized(), f * Vector3(.004, -.008, -.052))
func _roll_at() -> Transform3D:
	var m := _hand_middle(); var a := -_round * TAU + .8; var z := .104 - minf(_round, 6.4) * .0165 - .052; var out_ := m.basis * Vector3(sin(a), cos(a), 0); var o := m * Vector3(sin(a) * .082, cos(a) * .050, -z); var x := m.basis.z; return Transform3D(Basis(x, out_, x.cross(out_)), o)
## Her hand round the roll: it turns half as far as the roll goes, and at the bottom it changes sides.
func _on_roll() -> Transform3D: var a := wrapf(-_round * TAU + .8, -PI, PI) * .5; var out_ := _hand_middle().basis * Vector3(sin(a), cos(a), 0); var u := smoothstep(.25, -.55, cos(-_round * TAU + .8)); return Person.grip(roll.global_position + out_ * .043, Vector3(-.15, -.12, 1.0).lerp((roll.global_position - ELBOW).normalized(), .7).lerp(Vector3(.94, .10, .32), u), -out_)          # over your hand she comes from the far side, under it from the left
const ELBOW := Vector3(-.36, 1.0, -.72)          # about where hers is while she does it: the hand goes on from the forearm and is not bent off it
## The strip of cloth from the roll to where it lies down on your hand.
var _strip: MeshInstance3D
func _unrolls() -> void:
	if _strip == null:
		_strip = MeshInstance3D.new(); _strip.mesh = ImmediateMesh.new(); _strip.top_level = true; add_child(_strip); var w := StandardMaterial3D.new(); w.albedo_color = Color(.74, .70, .60); w.roughness = .95; w.metallic_specular = .15; w.cull_mode = BaseMaterial3D.CULL_DISABLED; _strip.material_override = w
	_strip.visible = _winding and roll.visible; if not _strip.visible: return
	var m := _hand_middle(); var r := roll.global_transform; var axis := m.basis.z; var a := -_round * TAU + .8 + 1.15; var side := m.basis * Vector3(cos(a), -sin(a), 0); var down := m * Vector3(sin(a) * .044, cos(a) * .0215, 0); down += axis * (r.origin - down).dot(axis)          # where it touches: behind the roll on its way round
	var d := r.origin - down; d -= axis * d.dot(axis); var out_ := axis.cross(d.normalized()); if out_.dot(down - m.origin) < 0.0: out_ = -out_
	var up := r.origin + out_ * .0245; var g := _strip.mesh as ImmediateMesh; g.clear_surfaces(); g.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); var n := (up - down).cross(axis).normalized(); if n.dot(out_) < 0.0: n = -n
	for i in 7:
		var k := i / 6.0; var q := down.lerp(up, k) - n * sin(PI * k) * .003 + side * 0.0
		for s in [-1.0, 1.0]: g.surface_set_normal(n); g.surface_set_uv(Vector2(k * d.length() / .05, s * .5)); g.surface_add_vertex(q + axis * s * .0235)
	g.surface_end()
func _hold_hand() -> Transform3D: var m := _hand_middle(); return _grip(true, m * Vector3(.0, -.012, -.120), Vector3(-.5, .1, .8), Vector3(0, .35, .6))
func _seep(i: int, v: float) -> void:
	var q: PackedVector4Array = _seeps; var h: Array = pits.at[i]; var wide: float = [.0085, .0060, .0072, .0052, .0066][i]; q[i] = Vector4(h[0], h[1], maxf(wide * sqrt(v), .0002), smoothstep(0.0, .25, v)); _seeps = q; for m in wraps: m.set_shader_parameter("seeps", q)
var _seeps := PackedVector4Array([Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])

# ---- the telephone, and what her hands do meanwhile
var _phone_home := Transform3D.IDENTITY
## One end on her right ear, the other in front of her mouth. Her whole hand is round it.
const EAR := Vector3(-.092, -.004, -.006)
var EAR_WAY := _ear_way()
func _ear_way() -> Basis: var y := Vector3(-.16, .82, -.55).normalized(); var z := (Vector3.LEFT - y * Vector3.LEFT.dot(y)).normalized(); return Basis(y.cross(z), y, z)
func _at_her_ear() -> Transform3D: return pell._head.global_transform * Transform3D(EAR_WAY, EAR - EAR_WAY * Vector3(0, .090, -.013))
func _take_phone(to: Callable, sec: float) -> void:
	hold(phone, false, Vector3.ZERO, Vector3.FORWARD, Vector3.DOWN, to, sec, true); var g := Person.grip(Vector3.ZERO, EAR_WAY.inverse() * Vector3(.02, .96, .28), EAR_WAY.inverse() * Vector3(1, 0, -.25)); g.origin = Vector3(0, -.012, .027) - g.basis * Vector3(.082, -.034, 0); _held[phone].grip = g; pell.nudge.R = Vector3(-.14, -.72, .68) * 1.6
func _put_back_phone() -> void: _take_phone(func(): return _phone_home, .7); await wait(.75); drop(phone); pell.nudge.R = Vector3.ZERO; phone.global_transform = _phone_home; hands_down(.7)
var _scr := false
var _scr_t := 0.0
func _scratches(on: bool) -> void:
	_scr = on; _scr_t = 0.0
	if on and not _held.has(phone): move_hand(true, _back_of_hers(), .6)
	if not on: hands_down(.5); var k: String = "curl_l" if _held.has(phone) else "curl_r"; tween(.4, func(v): pell.set(k, v), pell.get(k), .35)
func _back_of_hers() -> Transform3D: var g := pell.global_transform; var y := .92 if not _low() else 1.075; return Person.grip(g * Vector3(.03, y, .30), g.basis * Vector3(-1, -.1, .15), g.basis * Vector3(0, -1, -.2))
func _her_scratching(dt: float) -> void:
	if not _scr: pell.across.L = move_toward(pell.across.L, 0.0, dt * 2.5); pell.nudge.L = Vector3.ZERO; return
	_scr_t += dt; var up := pell.hand_r if _held.has(phone) else pell.hand_l
	if _scr_t < .6: return
	var near := 1.0 - exp(-dt * 14.0 * smoothstep(.6, 1.0, _scr_t))
	var b := up.basis.orthonormalized(); var s := 1.0 if _held.has(phone) else -1.0; var on := up.origin + b * Vector3(.055 + .018 * sin(_now * 15.0), .024, 0)             # on the back of the other one
	var g := _grip(_held.has(phone), on, b * Vector3(-.3, -.35, s), b * Vector3(-.1, -1, -.2 * s)); g.origin += g.basis * Vector3(-.014, 0, 0)
	if _held.has(phone):                                    # low across the front of her, to the arm that holds the telephone
		var B := pell.global_basis.orthonormalized(); var at := up.origin.lerp(pell.global_transform * (pell.elbow_at.R as Vector3), .70 + .10 * sin(_now * 15.0)); var f := B * Vector3(-.95, .22, -.22)
		g = _grip(true, at + B * Vector3(.02, .0, .050), f, B * Vector3(-.25, .0, -1.0)); pell.nudge.L = Vector3(.30, -.72, .62) * 1.2
		pell.across.L = move_toward(pell.across.L, 1.0, dt * 2.5); pell.hand_l = pell.hand_l.interpolate_with(g, near); pell.curl_l = .8
	else: pell.hand_r = pell.hand_r.interpolate_with(g, near); pell.curl_r = .8
	if fmod(_scr_t, .42) < dt: Snd.play("h_scratch%d" % (randi() % 4), up.origin, -7.0, "World", .7, 1.05)

# ---- her own hand under the glass
var hers_on := false
const HERS := Vector3(.028, .0265, -.555)
func _her_hand() -> Transform3D: return Transform3D(Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(-1, 0, 0)), Vector3(HERS.x, TOP + HERS.y + .004, HERS.z))

func _door(v: float) -> void: for d in door: d.rotation.y = v

# ================================================================ what you do

func _height(x: float, z: float) -> float:
	var q := Vector2i(int((x - pits.map[0]) / pits.map[2] * _heights.get_width()), int((z - pits.map[1]) / pits.map[3] * _heights.get_height()))
	if q.x < 0 or q.y < 0 or q.x >= _heights.get_width() or q.y >= _heights.get_height(): return -INF
	var c := _heights.get_pixelv(q); return -.040 + c.b * .064 if c.a > .5 else -INF
## The rim of the dish and the bottom of it. Over the rim is the shortest way out of the metal.
func _off_dish(q: Vector3, near: float) -> Vector3:
	var l := dish.global_transform.affine_inverse() * q
	if l.y > .034 + near or l.y < -.02: return Vector3.ZERO
	var w := Vector2(l.x / (.094 + near), (l.z + .015) / (.056 + near)).length(); if w > 1.0: return Vector3.ZERO
	var i := Vector2(l.x / (.082 - near), (l.z + .015) / (.044 - near)).length(); return Vector3.UP * (((.034 if i > 1.0 else .001) + near) - l.y) if i > 1.0 or l.y < .001 + near else Vector3.ZERO
func _out(q: Vector3, near: float) -> Vector3:
	var o := solid.out(q, near)
	if not own.visible: return o
	if dish: o += _off_dish(q + o, near)
	var f := own.frame(); var l := f.affine_inverse() * (q + o); var y := _height(l.x, l.z)
	if y > -.02 and l.y < y + near and l.y > y - .030: o += f.basis.y * (y + near - l.y)
	return o

## Your hand lies on the towel once you have put it there. It can be moved about, and it comes away when you lift it.
var _raised := 0.0                               # she lifts it
func _lay(dt: float) -> void:
	var home := Vector3(-sx * 0.0 + sx * HOME.x, TOP + HOME.y, HOME.z); var yaw := TURNED * sx
	var fake := not own.seen or not p.xr and not own.has_meta("pose")
	var over := false
	if fake: over = _on_towel or not p.xr
	else:
		var w := own.real[0]; var l := w - home; over = _on_towel and absf(l.x) < .17 and absf(l.z) < .17 and w.y < TOP + (.16 if _laid else .10); home += Vector3(clampf(l.x, -.055, .055), 0, clampf(l.z, -.045, .045)); var b := own.frame(own.real).basis; yaw = clampf(atan2(b.z.x, b.z.z), yaw - .4, yaw + .4)
	home.y += _raised; home.z -= _raised * 1.1
	if over and not _laid: _lay_at = own.real[0] if not fake else home; _lay_yaw = yaw; Snd.play("cloth0", own, -16.0, "World", .5); own.buzz(.10, .06)
	_laid = over
	if over:
		_lay_at = _lay_at.lerp(home, 1.0 - exp(-dt * 11.0)); _lay_yaw = lerp_angle(_lay_yaw, yaw, 1.0 - exp(-dt * 9.0)); own.pinned = Transform3D(Basis(Vector3.UP, _lay_yaw) * Basis.from_scale(Vector3(-1 if own.left else 1, 1, 1)), _lay_at)
	else: own.pinned = null
	var m := [.10 - .55 * _lift - .42 * _limp, .16 - .10 * _lift + .86 * _limp, .10 + .0 * _limp - .28 * _limp]; var o := [.10, .16, .10]
	if over: own.clasp = Hand.bent([[.10 - .06 * _lift, .16, .10], m, [.10 - .08 * _lift, .16, .10], o], THUMB)
	elif _limp > .01 and own.seen: own.clasp = Hand.bent([[.25, .35, .2], [.10, 1.05, .1], [.28, .38, .2], [.30, .40, .2]], THUMB)
	else: own.clasp = PackedVector3Array()

func _itching(dt: float) -> void:
	_relief = maxf(_relief - dt, 0.0); if _itch <= 0.01 or _relief > 0.0: return
	_next_itch -= dt
	if _next_itch <= 0.0: _next_itch = randf_range(.03, .16) / (.35 + _itch); own.buzz(.05 + .22 * _itch * randf(), .03)

func _scratching(dt: float) -> void:
	_scratch_sound -= dt
	if not other.seen or not _may_scratch or _has != "" or _th.gone and pits.truth: _nail = [Vector3.INF, Vector3.INF, Vector3.INF]; return
	var inv := own.frame().affine_inverse(); var ran := 0.0
	for i in 3:
		var l := inv * other.shown[[9, 14, 19][i]]; var y := _height(l.x, l.z); var on := y > -.02 and l.y < y + .0155; var was: Vector3 = _nail[i]
		if not on: _nail[i] = Vector3.INF; continue
		if was == Vector3.INF: _nail[i] = l; continue
		var d := Vector2(l.x - was.x, l.z - was.z); if d.length() < .0022: continue
		_nail[i] = l
		if d.length() / maxf(dt, .001) > 4.0: continue
		pits.scratch(Vector2(was.x, was.z), Vector2(l.x, l.z), .8); ran += d.length()
	if ran <= 0.0: return
	_scratched += ran; _relief = 1.8; own.buzz(.42, .05); other.buzz(.16, .03); p.pulse = minf(p.pulse + .3, 100.0)
	if _scratch_sound <= 0.0: _scratch_sound = .26; Snd.play("h_scratch%d" % (randi() % 4), own, -3.0, "World", .4, randf_range(.92, 1.1))
	if _scratched > .045: _scratched = 0.0; var l := inv * other.shown[14]; pits.begin(pits.next(Vector2(l.x, l.z), .05), .7)

func _shy() -> void:
	pits.shy.clear()
	if absf(own.frame().basis.determinant()) < .001: return
	var inv := own.frame().affine_inverse()
	if other.seen: for k in ([9, 14] if _has == "" else [9]): pits.shy.append(inv * other.shown[k])

## The plaster comes off in your own fingers.
func _peeling_off(dt: float) -> void:
	if _strip_free != null: strip.global_transform = _strip_free; return
	if _peel > .3 and _fluff == null: _fluff = fluffs[0].duplicate(); add_child(_fluff); _fluff.visible = true; _fluff_on = true; _dress_copy(_fluff)     # some of it stays behind
	if _peeling == null:
		if _peel_ready and other.seen and other.holding() and _peel < 1.0 and other.grip().distance_to(own.frame() * Vector3(.0036, .013, -.0572)) < .070: _peeling = other; _peel_from = own.frame().affine_inverse() * other.grip(); other.buzz(.2, .03); Snd.play("h_plaster", own, -3.0, "World", .5)
	else:
		var d := (own.frame().affine_inverse() * other.grip()).distance_to(_peel_from); var was := _peel; _peel = maxf(_peel, clampf(d / .065, 0.0, 1.0)); if _peel > was + .01: own.buzz(.25, .04)
		if _peel >= 1.0: _peeling = null; _strip_down()
		elif not other.holding(): _peeling = null
	for m in strip_mats: m.set_shader_parameter("peel", _peel)
	dt = dt

func _tw_home() -> Transform3D: return Transform3D(Basis(Vector3.UP, -2.45 * sx), Vector3(-sx * .236, TOP + .0056, -.322))
func _in_fingers(long: float) -> Dictionary:
	var f := other.frame(other.real); var by := other.carry().basis.orthonormalized(); var s := -1.0 if other.left else 1.0
	var g := (f * Consent.GRASP[4] + f * Consent.GRASP[9]) * .5; var tail := (by * Vector3(-.16 * s, .94, .30)).normalized(); var near := smoothstep(TOP + .22, TOP + .08, g.y)
	if tail.y < .60: tail = tail.lerp((tail - Vector3.UP * tail.y).normalized() * .80 + Vector3.UP * .60, near).normalized()
	return {"f": f, "tail": tail, "tip": g - tail * long, "x": by * Vector3(1, 0, 0)}
func _set_tool(n: Node3D, tip: Vector3, tail: Vector3, x: Vector3, dt: float) -> void:
	var side := (x - tail * x.dot(tail)).normalized(); var to := Transform3D(Basis(side, tail.cross(side), tail), tip); _off = _off.interpolate_with(Transform3D.IDENTITY, 1.0 - exp(-dt * 14.0)); n.global_transform = to * _off; _rel = (other.pinned if other.pinned != null else other.frame(other.real) as Transform3D).affine_inverse() * n.global_transform
var _rel := Transform3D.IDENTITY                  # how it lies in your hand: after the hand has moved it is put back like that, so it never trails behind
var _off := Transform3D.IDENTITY

func _reach_for(n: Node3D, what: String, home: Transform3D) -> void:
	var a := n.global_transform * Vector3(0, 0, .015); var b := n.global_transform * Vector3(0, 0, .115); var g := other.grip()
	if other.seen and other.holding() and not _shut_was and g.distance_to(Geometry3D.get_closest_point_to_segment(g, a, b)) < .085:
		_has = what; other.clasp = Consent.GRASP; other.buzz(.4, .04); Snd.play("pen_up" if what == "pen" else "e_steel2", n, -7.0, "World", .6); _by_grip = other.controller != null and other.controller.get_float("grip") > .4; _open = 1.0; _off = Transform3D.IDENTITY; _loose = 0.0; _fresh = true
		var q := _in_fingers(PEN_TIP if what == "pen" else TW_TIP); _set_tool(n, q.tip, q.tail, q.x, 0.0); _off = n.global_transform.affine_inverse() * home
	else: n.global_transform = n.global_transform.interpolate_with(home, 1.0 - exp(-get_process_delta_time() * 10.0))
var _loose := 0.0
var _fresh := false                              # you have not let go of the trigger since you took it

func _let_go() -> void:
	_has = ""; _self = false; _rested = 0.0; other.clasp = PackedVector3Array(); other.pinned = null; _catch_off(); _quiet_pull(); if _pen_sound: _pen_sound.gain = -50.0

func _tools(dt: float) -> void:
	var shut := other.seen and other.holding()
	if _has == "":
		if _pen_ready and not _held.has(pen): _reach_for(pen, "pen", _pen_home())
		if _tw_ready and not _held.has(tw): _reach_for(tw, "tweezers", _tw_home())
	elif not other.seen and p.xr: pass
	elif _has == "pen":
		if not shut: _let_go()
		else: _draw(dt)
	elif _has == "tweezers": _tweezing(dt)
	_shut_was = shut

var _pen_sound
func _draw(dt: float) -> void:
	var q := _in_fingers(PEN_TIP); var tip: Vector3 = q.tip; var f := own.frame(); var l := f.affine_inverse() * tip; var y := _height(l.x, l.z); var push := Vector3.ZERO; var on := y > -.02 and l.y < y + .0022 and l.y > y - .05
	if on: push = f.basis.y * (y + .0002 - l.y)
	elif tip.y < TOP + .001 and tip.y > TOP - .06: push = Vector3(0, TOP + .001 - tip.y, 0)
	other.pinned = Transform3D((q.f as Transform3D).basis, (q.f as Transform3D).origin + push) if push != Vector3.ZERO else null; _set_tool(pen, tip + push, q.tail, q.x, dt)
	if _pen_sound == null: _pen_sound = Snd.play("pen_loop", pen, -3.0, "World", .5); _pen_sound.gain = -50.0
	var at := Vector2(l.x, l.z)
	if not on: _ink_at = Vector2.INF; _up_for += dt; _pen_sound.gain = -50.0; return
	_up_for = 0.0
	if _ink_at == Vector2.INF: _ink_at = at; other.buzz(.3, .02); return
	var was := _ink_at; _ink_at = _ink_at.lerp(at, 1.0 - exp(-dt * 34.0)); var d := was.distance_to(_ink_at); _pen_sound.gain = lerpf(_pen_sound.gain, clampf(-34.0 + 34.0 * smoothstep(.0, .16, d / maxf(dt, .002)), -40.0, 0.0), 1.0 - exp(-dt * 22.0))
	if d > .0002: pits.ink(was, _ink_at); _inked += d; other.buzz(.08, .02); own.buzz(.10, .02)

# ---- the tweezers
func _nip() -> bool: return other.pinching() or not p.xr and other.holding()
## Rest the points on one of them for a moment and they take hold by themselves; pull away and it comes. The trigger does the same, for whoever finds it.
func _tweezing(dt: float) -> void:
	var q := _in_fingers(TW_TIP); var tip: Vector3 = q.tip; var f := own.frame(); var push := Vector3.ZERO; var nip := _nip()
	if _fresh and not nip: _fresh = false
	if _fresh and not _by_grip: nip = false                               # that was you taking them
	if nip: _self = false
	nip = nip or _self
	var l := f.affine_inverse() * tip; var y := _height(l.x, l.z)
	if y > -.02 and l.y < y + .0006 and l.y > y - .05: push = f.basis.y * (y + .0006 - l.y)
	elif tip.y < TOP + .012 and tip.y > TOP - .06: push = Vector3(0, TOP + .012 - tip.y, 0)
	if _catch < 0 and _load == null and not _th.held:
		var on := _nearest_end(tip + push); var d := on.distance_to(tip + push)
		if d < REACH: push = (tip + push).lerp(on, .75 * smoothstep(REACH, .006, d)) - tip
		if d < REACH * .8 and not nip:
			if _rested <= 0.0: other.buzz(.12, .02)
			_rested += dt; if _rested > .65: _self = true; nip = true
		else: _rested = 0.0
	elif _self and _load != null and _catch < 0:                          # and once it is out they let go of it over the dish, or after a while
		_rested += dt; if _rested > 2.4 or _rested > .35 and _over_dish(tip): _self = false; _rested = 0.0; nip = _nip() and not (_fresh and not _by_grip)
	# what they have hold of does not come at once
	if _catch >= 0:
		var h := pits.where(_catch); var d := h.distance_to(tip); var way := (tip - h).normalized() if d > .002 else pits.out_of(_catch); way = (way + pits.out_of(_catch) * .6).normalized(); var give := .0035 + .0085 * (1.0 - exp(-d / .030)); push = h + way * give - tip; var k := clampf((d - .008) / .040, 0.0, 1.0); _tight(k)
		if d > .050: _comes_out()
	elif _th.held: push = _pulling(tip, dt) - tip
	other.pinned = Transform3D((q.f as Transform3D).basis, (q.f as Transform3D).origin + push) if push.length() > .00001 else null; _set_tool(tw, tip + push, q.tail, q.x, dt); tip += push
	var was := _open; _open = move_toward(_open, 0.0 if nip else 1.0, dt * 12.0)
	if nip and was > .5 and _open <= .5: _closes(tip)
	elif not nip and was <= .5 and _open > .5: _opens(tip)
	if _load: _load.global_transform = _in_tips(tip, q.tail)
	# put them down: open your hand over the tray, or let go of the grip
	var hold_on := other.holding(); _loose = 0.0 if hold_on else _loose + dt
	if not hold_on and _load == null and not _th.held and (_by_grip and _loose > .12 or tip.distance_to(_tw_home() * Vector3(0, 0, .05)) < .075 and _loose > .35 or tip.y > TOP + .30 and _loose > 1.2): _let_go(); Snd.play("e_steel3", tw, -11.0)

const REACH := .024
var _self := false                               # they have hold of it without the trigger
var _rested := 0.0
func _over_dish(tip: Vector3) -> bool: var q := dish.global_transform.affine_inverse() * tip; return Vector2(q.x / .080, (q.z + .012) / .046).length() < 1.0 and q.y > -.01
## A free place on the bottom of the dish, the nearest one first. When all are taken the next ones lie on top.
const BOTTOM := [Vector2(-.052, -.018), Vector2(-.026, -.030), Vector2(.002, -.036), Vector2(.028, -.028), Vector2(.054, -.016), Vector2(-.058, .006), Vector2(-.032, -.006), Vector2(-.006, -.013), Vector2(.020, -.005), Vector2(.044, .005), Vector2(.064, .010), Vector2(-.044, .016)]
var _taken: Array[int] = []
func _in_dish(tip: Vector3) -> Vector3:
	var q := dish.global_transform.affine_inverse() * tip; var layer := _taken.size() / BOTTOM.size(); var best := -1
	for i in BOTTOM.size():
		if _taken.count(i) > layer: continue
		if best < 0 or BOTTOM[i].distance_to(Vector2(q.x, q.z)) < BOTTOM[best].distance_to(Vector2(q.x, q.z)): best = i
	_taken.append(best); return dish.global_transform * Vector3(BOTTOM[best].x, .0032 + .0034 * layer, BOTTOM[best].y)
## Where it comes down if there is no dish under it: on the table, on the cloth, or past the edge of the table on the floor.
func _under(tip: Vector3) -> Vector3:
	if absf(tip.x) < .565 and tip.z > -.785 and tip.z < -.160: return Vector3(tip.x, TOP + (.0108 if absf(tip.x) < .2 and tip.z > -.49 else .0012), tip.z)
	return Vector3(clampf(tip.x, -.9, .9), .0022, clampf(tip.z, -.135, .5) if tip.z > -.4 else tip.z)
## The nearest thing to take hold of: one of them, or the end of the thread.
func _nearest_end(tip: Vector3) -> Vector3:
	if _th.on and not _th.gone and tip.distance_to(_end_of_it()) < REACH: return _end_of_it()
	var i := pits.nearest(tip, REACH); return pits.where(i) + pits.out_of(i) * .0012 if i >= 0 and not (i == LAST and _th.on) and pits.up[i] >= -1.5 else Vector3.INF
func _blades() -> void: for i in 2: blades[i].rotation.y = .046 * _open * (1.0 if i == 0 else -1.0)

func _in_tips(tip: Vector3, tail: Vector3) -> Transform3D:
	var down := -tail
	if _catch >= 0: down = (pits.where(_catch) - tip).normalized()
	var w := .55 * sin(_now * 13.0) + .35 * sin(_now * 21.0); var x := tail.cross(Vector3(.3, .2, .9)).normalized(); down = (down + x * w * (.10 if _catch >= 0 else .38)).normalized(); x = down.cross(Vector3(.2, .9, .4)).normalized(); return Transform3D(Basis(x, down.cross(x), down), tip + tail * .0012)
func _closes(tip: Vector3) -> void:
	other.buzz(.35, .03)
	if _th.on and not _th.gone and tip.distance_to(_end_of_it()) < REACH: _th.held = true; _loops["thread"] = Snd.play("h_thread_loop", own, -4.0, "World", .45); _loops.thread.gain = -40.0; own.buzz(.5, .08); Snd.play("e_pick0", tw, -6.0, "World", .5); return
	var i := pits.nearest(tip, REACH)
	if i < 0 or i == LAST and _th.on or pits.up[i] < -1.5: Snd.play("e_pick1", tw, -9.0, "World", .5); return
	_catch = i; pits.up[i] = Pits.NOBODY; pits.want[i] = Pits.NOBODY; _load = _another(0); Snd.play("e_pick0", tw, -5.0, "World", .5); own.buzz(.6, .10); _loops["pull"] = Snd.play("h_pull_loop", own, -2.0, "World", .45); _loops.pull.gain = -40.0
func _tight(k: float) -> void: if _loops.has("pull"): _loops.pull.gain = lerpf(-30.0, 0.0, sqrt(k)); own.buzz(.10 + .55 * k, .03); other.buzz(.05 + .30 * k, .03)
func _quiet_pull() -> void: for k in ["pull", "thread"]: if _loops.has(k): Snd.fade(_loops[k], -50.0, .08, true); _loops.erase(k)
func _comes_out() -> void:
	_rested = 0.0; Snd.play("h_pop%d" % (_pulled % 4), pits.where(_catch), 1.0, "World", .45); own.buzz(1.0, .12); other.buzz(.6, .05); p.pulse = minf(p.pulse + 5.0, 112.0); pits.empty(_catch); _catch = -1; _pulled += 1; _quiet_pull(); _relief = 1.2
	if _pulled in [1, 3, 5, 8]: for i in 2: pits.begin(pits.next(), .5 + .3 * i)                # and it makes room for others
func _catch_off() -> void:
	if _catch >= 0: pits.up[_catch] = -1.1; pits.want[_catch] = -.9; if _load: _load.queue_free(); grubs.erase(_load); _load = null
	_catch = -1; _th.held = false
func _opens(tip: Vector3) -> void:
	if _catch >= 0: _catch_off(); _quiet_pull(); Snd.play("h_open0", own, -8.0, "World", .4); return
	if _th.held: _th.held = false; _quiet_pull(); return
	if _load == null: return
	var g := _load; _load = null; var over := _over_dish(tip); var to := _in_dish(tip) if over else _under(tip); var a := g.global_transform; var z := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized(); var b := Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), to)
	tween(maxf(sqrt(maxf(tip.y - to.y, .002) / 4.9), .05), func(k): g.global_transform = a.interpolate_with(b, k), 0.0, 1.0, Tween.TRANS_QUAD, Tween.EASE_IN).finished.connect(func(): Snd.play("e_drip%d" % (randi() % 3) if over else "h_open1", to, -9.0, "World", .5); g.set_meta("lies", b))
func _another(i: int) -> Node3D: var g: Node3D = grubs[0].duplicate(); add_child(g); g.visible = true; grubs.append(g); _dress_copy(g); i = i; return g

# ---- the long one
func _end_of_it() -> Vector3:
	if _th.held or _th.gone: return tw.global_transform.origin
	return _thread_b
var _thread_b := Vector3.ZERO
func _pulling(tip: Vector3, dt: float) -> Vector3:
	var h := pits.where(LAST); var d := h.distance_to(tip); var way := (tip - h).normalized() if d > .003 else Vector3.UP; if way.y < .25: way = (way + Vector3.UP * .5).normalized()
	var over := maxf(d - float(_th.out), 0.0); var k := clampf(over / .055, 0.0, 1.0); _th.tight = lerpf(_th.tight, k, 1.0 - exp(-dt * 12.0)); _th.out += dt * .017 * smoothstep(.15, .9, k) * (1.0 - .72 * smoothstep(.055, .085, float(_th.out)))
	if _loops.has("thread"): _loops.thread.gain = lerpf(-36.0, 2.0, sqrt(_th.tight))
	own.buzz(.12 + .75 * _th.tight * (.75 + .25 * sin(_now * 60.0)), .03); other.buzz(.08 + .4 * _th.tight, .03); p.pulse = minf(p.pulse + dt * 3.0 * k, 124.0)
	if _th.out > .078 and _th.tight > .80: _it_goes()
	return h + way * minf(d, float(_th.out) + .010 * (1.0 - exp(-over / .02)))
func _it_goes() -> void:
	_th.gone = true; _th.held = false; _quiet_pull(); Snd.play("h_thread_snap", own, 4.0, "World", .6); own.buzz(1.0, .35); other.buzz(.9, .10); _spread_id += 1; _itch = 0.0; pits.empty(LAST); tween(.16, func(v): _limp = v, 0.0, 1.0, Tween.TRANS_BACK, Tween.EASE_OUT); tween(.12, func(v): _lift = v, _lift, 0.0); _th.tight = 0.0
	pits.stir = 0.0; for i in Pits.MANY: pits.want[i] = minf(pits.want[i], -1.0)
	if _loops.has("squirm"): Snd.fade(_loops.squirm, -60.0, .3)
	tween(6.0, func(v): p.pulse = v, p.pulse, 70.0)
func _thread_now(dt: float) -> void:
	if not thread.visible: return
	var a: Vector3; var b: Vector3; var way: Vector3; var slack := 0.0
	if _th.gone: a = tw.global_transform * Vector3(0, 0, .003); b = a + Vector3(.012 * sin(_now * 1.3), -.082, .010 * cos(_now * 1.1)); way = Vector3(.2, -.8, .1); slack = .010
	elif _th.held: a = pits.where(LAST) - pits.out_of(LAST) * .002; b = tw.global_transform.origin; way = pits.out_of(LAST); slack = .006 * (1.0 - float(_th.tight))
	else:
		a = pits.where(LAST) - pits.out_of(LAST) * .002; var n := pits.out_of(LAST); var long := float(_th.out); var fall := own.frame().basis * Vector3(.55, 0, .75); b = a + (n * minf(long, .012) + (n * .25 + fall).normalized() * maxf(long - .012, 0.0)) + Vector3(sin(_now * 1.7), 0, cos(_now * 1.4)) * .0012; way = n; slack = .004
	_thread_b = _thread_b.lerp(b, 1.0 - exp(-dt * 20.0)) if not _th.held and _thread_b.distance_to(b) < .3 else b
	if not _th.gone: _lift = lerpf(_lift, float(_th.tight), 1.0 - exp(-dt * 16.0)); if not _th.held: _th.tight = 0.0
	for m in thread_mats: m.set_shader_parameter("a", a); m.set_shader_parameter("b", _thread_b); m.set_shader_parameter("way", way); m.set_shader_parameter("slack", slack)

# ---------------------------------------------------------------- they spread
var _spread_id := 0
func _spread(_least: float, many: int, every: float, grow: float) -> void:
	_spread_id += 1; var id := _spread_id
	while id == _spread_id and pits.count() < many:
		if _dark or not _scratched_lately(): pits.begin(pits.next(), grow)
		await wait(every * randf_range(.7, 1.3) * (1.0 - .45 * clampf(pits.count() / 60.0, 0.0, 1.0)))
func _scratched_lately() -> bool: return _relief > 1.0
func _opened(_i: int, where: Vector3) -> void: Snd.play("h_open%d" % (randi() % 5), where, -10.0, "World", .35, randf_range(.9, 1.25)); own.buzz(.30, .05)

## The light is on, and there is what you have done.
func _see() -> void:
	_spread_id += 1; pits.see(true); _itch = 0.0; _dark = false
	for m in thread_mats: m.set_shader_parameter("truth", 1.0)
	bits[0].visible = false; bits[1].visible = true
	for i in range(1, grubs.size()):
		if not is_instance_valid(grubs[i]): continue
		var f: Node3D = fluffs[0].duplicate(); add_child(f); f.visible = true; f.global_transform = grubs[i].global_transform; _dress_copy(f)
		if grubs[i] == _load: _load = f
		grubs[i].queue_free(); fluffs.append(f)
	grubs.resize(1)

func _take_from_you() -> void:
	var was := tw.global_transform; _let_go(); tw.global_transform = was; hold(tw, false, Vector3(0, 0, .055), Vector3(.05, -.3, -1), Vector3(-.2, -1, .1), func(): return Transform3D(Basis(Vector3.UP, .15) * Basis(Vector3.RIGHT, -1.0), Vector3(-.10, 1.075, -.66)), 1.0)

func _lights(on: bool) -> void:
	_dark = not on; var k := 1.0 if on else 0.0; lamp.light_energy = LAMP_ON * k; lamp.visible = on; lamp_glass.emission_energy_multiplier = 1.5 * k; fill.light_energy = .26 * k + .012; hall.light_energy = .16 * k; ground.set_shader_parameter("on", .42 if on else .012); env.ambient_light_energy = 1.0 if on else .30
const LAMP_ON := 1.25

# ================================================================ every frame

func _process(dt: float) -> void:
	if pell == null: return
	_now += dt
	if _tip_to.is_valid(): var to: Vector3 = _tip_to.call(); var y := _tip_now - to; var e := exp(-dt * 10.3); var k := (_tip_v + y * 10.3) * dt; _tip_v = (_tip_v - k * 10.3) * e; _tip_now = to + (y + k) * e          # it sets off gently and gets there gently
	else: _tip_v = Vector3.ZERO
	if _fluff and not _fluff_on and _tip_to.is_valid() and _open < .5: _fluff.global_transform = Transform3D(tw.global_basis.orthonormalized().scaled(Vector3.ONE * 1.5), tw.global_transform * Vector3(0, 0, -.0006))
	_lay(dt); _peeling_off(dt); _shy(); _tools(dt); _scratching(dt); _itching(dt); _look(); _carry(); _her_scratching(dt)
	if hands_follow_ring: pell.hand_r = _on_ring(false)
	if hand_held: pell.hand_l = _hold_hand()
	if on_drawer: pell.hand_r = _at_drawer()
	if _winding: pell.hand_r = pell.hand_r.orthonormalized().interpolate_with(_on_roll().orthonormalized(), 1.0 - exp(-dt * 13.0)); pell.curl_r = .75
	if _winding or _strip != null: _unrolls()
	_blades()
	if _low(): swivel.position = Vector3(pell.position.x, 0, pell.position.z); swivel.rotation.y = PI + pell.rotation.y        # the stool only turns under somebody who sits on it

func _look() -> void:
	match _gaze:
		"you": pell.look = p.eye()
		"glass": pell.look = glass.lay.origin + Vector3(0, -.05, .02)
		"hand", "towel": pell.look = own.frame() * Vector3(0, 0, -.07) if own.visible else Vector3(0, TOP, -.33)
		"ring": pell.look = glass.lay.origin
		"box": pell.look = box.global_position + Vector3(-.02, 0, 0)
		"notes": pell.look = _notes_at() * Vector3(0, 0, .03)
		"tweezers": pell.look = tw.global_position
		"down": pell.look = pell.global_transform * Vector3(0, .9, .9)
		_: pell.look = _gaze_at

## After the hands have been put where they are.
class Later extends Node:
	var f: Callable
	func _process(dt: float) -> void: f.call(dt)

func _late(dt: float) -> void:
	if _has != "" and other.seen:
		var n := pen if _has == "pen" else tw; var was := n.global_transform; n.global_transform = other.frame() * _rel
		if _load != null and _has == "tweezers": _load.global_transform = n.global_transform * was.affine_inverse() * _load.global_transform
	if _strip_free == null: strip.global_transform = own.frame()                # after the hand has got to where it is now, so that it cannot lag behind it
	if _fluff and _fluff_on: var at := _fluff_at(); var f := own.frame(); _fluff.global_transform = Transform3D(f.basis.orthonormalized() * Basis(Vector3.UP, .7), f * Vector3(at.x, _height(at.x, at.y) + .0008, at.y)).scaled_local(Vector3.ONE * 1.5)
	_thread_now(dt)
	if hers_on:
		hers.pinned = Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(-1, 1, 1)), Vector3(HERS.x, TOP + HERS.y, HERS.z)); hers.update(Transform3D.IDENTITY, dt)
	glass.follow(); _own_glass.set_shader_parameter("bones", own._bones); _other_glass.set_shader_parameter("bones", other._bones)
	if hers_on: (hers._mesh.material_override as ShaderMaterial).set_shader_parameter("bones", hers._bones); (hers._mesh.material_override as ShaderMaterial).set_shader_parameter("glass", Projection(glass.lay.affine_inverse()))
	if wrap_mesh.visible: for m in wraps: m.set_shader_parameter("bones", own._bones); m.set_shader_parameter("wound_on", _round)

# ================================================================ the room

func _build() -> void:
	process_priority = -5
	sx = 1.0 if Consent.writer == 0 else -1.0; own = p.hands[1 if sx > 0.0 else 0]; other = p.hands[0 if sx > 0.0 else 1]
	var we := WorldEnvironment.new(); env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(.070, .066, .060); env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_white = 3.4; env.tonemap_exposure = 1.1; we.environment = env; add_child(we)
	room = Node3D.new(); add_child(room); _heights = (load("res://art/holes.png") as Texture2D).get_image(); _walls(); _things(); _person(); _lamps(); _hands()
	_loops = {"clock": Snd.play("e_clock_loop", Vector3(-.9, 2.1, 1.1), -11.0), "rain": Snd.play("e_rain_loop", Vector3(ROOM[0], 1.5, -1.02), -8.0, "World", 1.4), "air": Snd.play("room_loop", null, -17.0), "next": Snd.play("h_next_loop", NEXT_DOOR, -6.0, "World", 1.3)}
	var l := Later.new(); l.f = _late; l.process_priority = 5; add_child(l)

func _flat(id: String, tint := Color.WHITE, n := 1.0) -> StandardMaterial3D:
	var m := Mat.baked(id, n).duplicate() as StandardMaterial3D; m.albedo_color = tint; m.metallic = 0.0; m.metallic_texture = null; m.ao_enabled = true; m.ao_texture = load("res://art/skin_shade.png"); m.ao_on_uv2 = true; m.ao_light_affect = .75; return m

## One side of the room, or a piece of it: q is the piece, in metres from its lower left corner as you look at it. The shade in the corners was worked out beforehand.
func _side_of(which: String, mat: Material, q: Rect2, size: float) -> void:
	var w: float = ROOM[1] - ROOM[0]; var d: float = ROOM[3] - ROOM[2]; var a := .05; var g := .10; var b := a + w + g; var o := {"front": Vector2(a, a), "back": Vector2(a, a + TALL + g), "floor": Vector2(a, a + 2 * TALL + 2 * g), "ceiling": Vector2(b, a), "left": Vector2(b, a + d + g), "right": Vector2(b, a + d + TALL + 2 * g)}
	var at := func(u: float, v: float) -> Vector3:
		match which:
			"front": return Vector3(ROOM[0] + u, v, ROOM[2])
			"back": return Vector3(ROOM[0] + u, v, ROOM[3])
			"floor": return Vector3(ROOM[0] + u, 0, ROOM[2] + v)
			"ceiling": return Vector3(ROOM[0] + u, TALL, ROOM[2] + v)
			"left": return Vector3(ROOM[0], v, ROOM[2] + u)
		return Vector3(ROOM[1], v, ROOM[2] + u)
	var n: Vector3 = {"front": Vector3.BACK, "back": Vector3.FORWARD, "floor": Vector3.UP, "ceiling": Vector3.DOWN, "left": Vector3.RIGHT, "right": Vector3.LEFT}[which]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var nx := maxi(int(q.size.x / .3), 1); var ny := maxi(int(q.size.y / .3), 1); var t: Vector3 = (at.call(1.0, 0.0) - at.call(0.0, 0.0)).normalized(); var vv: Vector3 = (at.call(0.0, 1.0) - at.call(0.0, 0.0)).normalized(); var flip := t.cross(vv).dot(n) < 0.0
	for j in ny + 1:
		for i in nx + 1:
			var u := q.position.x + q.size.x * i / nx; var v := q.position.y + q.size.y * j / ny
			st.set_normal(n); st.set_tangent(Plane(t, 1.0 if flip else -1.0)); st.set_uv(Vector2(u, -v) / size); st.set_uv2((o[which] + Vector2(u, v)) / 10.0); st.add_vertex(at.call(u, v))
	for j in ny:
		for i in nx:
			var k := j * (nx + 1) + i
			for c in ([0, nx + 1, 1, 1, nx + 1, nx + 2] if not flip else [0, 1, nx + 1, 1, nx + 2, nx + 1]): st.add_index(k + c)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = mat; room.add_child(m)

const RAIL := 1.10                               # where the tiles end
func _walls() -> void:
	var tile := _flat("skin_penny"); var paint := _flat("skin_plaster"); var w: float = ROOM[1] - ROOM[0]; var d: float = ROOM[3] - ROOM[2]; var x0: float = DOOR[0] - ROOM[0]; var x1: float = DOOR[1] - ROOM[0]; var high := TALL - RAIL
	for s in [["back", w], ["right", d]]: _side_of(s[0], tile, Rect2(0, 0, s[1], RAIL), .5); _side_of(s[0], paint, Rect2(0, RAIL, s[1], high), 2.0)
	var u0: float = WINDOW[0] - ROOM[2]; var u1: float = WINDOW[1] - ROOM[2]; var y0: float = WINDOW[2]; var y1: float = WINDOW[3]
	for q in [Rect2(0, 0, d, y0), Rect2(0, y0, u0, RAIL - y0), Rect2(u1, y0, d - u1, RAIL - y0)]: _side_of("left", tile, q, .5)
	for q in [Rect2(0, RAIL, u0, high), Rect2(u1, RAIL, d - u1, high), Rect2(u0, y1, u1 - u0, TALL - y1)]: _side_of("left", paint, q, 2.0)
	for q in [Rect2(0, 0, x0, RAIL), Rect2(x1, 0, w - x1, RAIL)]: _side_of("front", tile, q, .5)
	for q in [Rect2(0, RAIL, x0, high), Rect2(x1, RAIL, w - x1, high), Rect2(x0, DOOR[2], x1 - x0, TALL - DOOR[2])]: _side_of("front", paint, q, 2.0)
	_side_of("floor", _flat("skin_lino"), Rect2(0, 0, w, d), 1.2)
	var c := _flat("skin_board"); var ax: float = LAMP[0] - ROOM[0]; var ex: float = LAMP[1] - ROOM[0]; var az: float = LAMP[2] - ROOM[2]; var ez: float = LAMP[3] - ROOM[2]
	for q in [Rect2(0, 0, w, az), Rect2(0, ez, w, d - ez), Rect2(0, az, ax, ez - az), Rect2(ex, az, w - ex, ez - az)]: _side_of("ceiling", c, q, 1.22)
	lamp_glass = StandardMaterial3D.new(); lamp_glass.albedo_color = Color(.5, .5, .48); lamp_glass.emission_enabled = true; lamp_glass.emission = Color(1.0, .965, .87); lamp_glass.emission_energy_multiplier = 1.5; Build.panel(room, Vector3(0, TALL + .055, -.75), Vector2(.64, 1.24), Vector3.DOWN, Vector3.FORWARD, lamp_glass)
	Build.panel(room, Vector3(ROOM[0] - .15, 1.5, -1.02), Vector2(1.04, 1.0), Vector3.RIGHT, Vector3.UP, Mat.glow(Color(.050, .066, .092)))
	# the corridor
	var h := Mat.baked("skin_plaster").duplicate() as StandardMaterial3D; h.albedo_color = Color(.78, .82, .74); var f := Mat.baked("skin_lino"); var mx: float = (DOOR[0] + DOOR[1]) / 2; var z: float = ROOM[2] - .06
	Build.panel(room, Vector3(mx, 0, z - .8), Vector2(3.2, 1.6), Vector3.UP, Vector3.FORWARD, f, Rect2(0, 0, 2.6, 1.3)); Build.panel(room, Vector3(mx, 1.3, z - 1.6), Vector2(3.2, 2.6), Vector3.BACK, Vector3.UP, h, Rect2(0, 0, 1.6, 1.3)); Build.panel(room, Vector3(mx, 2.6, z - .8), Vector2(3.2, 1.6), Vector3.DOWN, Vector3.FORWARD, h, Rect2(0, 0, 1.6, .8))
	# what you see of yourself: a T-shirt, and your knees under the table
	var lap := Node3D.new(); add_child(lap); body = SeaBody.new(); add_child(body); body.setup(p); body.boat = lap; body.seat = [Vector3(0, .535, .145), Vector3(.115, .525, -.30), Vector3(.120, .085, -.27)]
	for q in [[body._torso, "tee"], [body._thigh[0], "joggers"], [body._thigh[1], "joggers"], [body._shin[0], "socks"], [body._shin[1], "socks"]]:
		for o: MeshInstance3D in q[0].find_children("*", "MeshInstance3D", true, false): o.material_override = _flat(q[1]); (o.material_override as StandardMaterial3D).metallic_specular = .15; (o.material_override as StandardMaterial3D).roughness_texture = null; (o.material_override as StandardMaterial3D).roughness = .95; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body._head.visible = false; body._nape.visible = false
	solid.rooms = [AABB(Vector3(ROOM[0], 0, ROOM[2]), Vector3(w, TALL, d))]; solid.block(Vector3(-.57, TOP - .06, -.79), Vector3(.57, TOP, -.155)); solid.block(Vector3(-1.5, 0, ROOM[2]), Vector3(.46, .878, ROOM[2] + .60))

func _node(all: Node3D, id: String, mat: Material, to: Node3D) -> MeshInstance3D: var m: MeshInstance3D = all.find_child(id, true, false); m.get_parent().remove_child(m); m.owner = null; to.add_child(m); m.material_override = mat; return m

func _things() -> void:
	var all: Node3D = load("res://art/skin_room.glb").instantiate(); var m := Mat.baked("skin_room"); ground = ShaderMaterial.new(); ground.shader = load("res://episodes/hole_in_one/ground.gdshader")
	for k in ["mesh", "blind", "louvre"]: _node(all, k, m, room)
	door = [_node(all, "door", m, room), _node(all, "glass", ground, room)]; phone = _node(all, "handset", m, room); _phone_home = phone.global_transform
	var chair := _node(all, "chair", m, room); chair.position = Vector3(-1.05, 0, -.35); chair.rotation.y = .75; var mine := chair.duplicate() as Node3D; room.add_child(mine); mine.position = Vector3(0, 0, .10); mine.rotation.y = PI
	swivel = _node(all, "swivel", m, room); swivel.position = PUSHED; swivel.rotation.y = PI + 1.1; all.free()
	all = load("res://art/skin_fruit.glb").instantiate(); m = Mat.baked("skin_fruit")
	for q in [["vase", Vector3(-.05, .878, -2.22), .4], ["sponge", Vector3(-1.08, .880, -2.10), .7], ["plate", Vector3(.26, .878, -2.06), .2]]: var n := _node(all, q[0], m, room); n.position = q[1]; n.rotation.y = q[2]
	all.free()
	all = load("res://art/skin_table.glb").instantiate(); m = Mat.baked("skin_table"); _node(all, "mesh", m, room); var towel := _node(all, "towel", m, room); glass = Glass.new(); add_child(glass); glass.setup(all, m); all.free(); glass.lay = _aside(); glass.under(towel)
	all = load("res://art/skin_tools.glb").instantiate(); m = Mat.baked("skin_tools"); box = Node3D.new(); room.add_child(box); drawer = Node3D.new(); box.add_child(drawer); _own_place(_node(all, "sleeve", m, box))
	_own_place(_node(all, "drawer", m, drawer)); for k in ["bits_a", "bits_b"]: bits.append(_own_place(_node(all, k, m, drawer)))
	bits[1].visible = false; box.global_transform = _box_home()
	dish = _own_place(_node(all, "dish", m, room)); dish.position = Vector3(-sx * .300, TOP, -.490); dish.rotation.y = .5 * sx; roll = _own_place(_node(all, "roll", m, room)); roll.position = Vector3(-sx * .40, TOP + .0262, -.70); roll.rotation.y = .4
	pen = _own_place(_node(all, "pen", m, room)); cap = _own_place(_node(all, "cap", m, room)); biro = _own_place(_node(all, "biro", m, room)); folder = _own_place(_node(all, "folder", m, room)); tw = Node3D.new(); room.add_child(tw)
	for k in ["tw_l", "tw_r"]: var b := _own_place(_node(all, k, m, tw)); b.position = Vector3(0, 0, .118); blades.append(b)
	tw.global_transform = _tw_home(); for n in [pen, cap, biro, folder]: n.visible = false
	Build.panel(folder, Vector3(.004, .0028, .004), Vector2(.200, .280), Vector3.UP, Vector3.FORWARD, _paper("skin_form"))
	grubs = [_own_place(_node(all, "grub", m, room))]; fluffs = [_own_place(_node(all, "fluff", m, room))]; grubs[0].visible = false; fluffs[0].visible = false
	strip = Node3D.new(); add_child(strip)
	for k in ["strip", "pad"]:
		var n := _own_place(_node(all, k, m, strip)) as MeshInstance3D; n.custom_aabb = AABB(Vector3(-.2, -.2, -.2), Vector3(.4, .4, .4)); var c := MeshInstance3D.new(); c.mesh = n.mesh; c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; c.custom_aabb = n.custom_aabb; strip.add_child(c)
		for j in 2: var sm := ShaderMaterial.new(); sm.shader = load("res://episodes/hole_in_one/strip%s.gdshader" % ["", "_glass"][j]); sm.set_shader_parameter("tex_a", m.albedo_texture); sm.set_shader_parameter("tex_n", m.normal_texture); strip_mats.append(sm); ([n, c][j] as MeshInstance3D).material_override = sm; if j == 1: glass._copies.append([n, c, sm])
	all.free(); for n in [pen, blades[0], blades[1], grubs[0], fluffs[0]]: glass.under(n)
	var tube := _tube(); thread = Node3D.new(); add_child(thread); thread.visible = false
	for j in 2: var sm := ShaderMaterial.new(); sm.shader = load("res://episodes/hole_in_one/thread%s.gdshader" % ["", "_glass"][j]); thread_mats.append(sm); var o := Build.mesh(thread, tube, Vector3.ZERO, sm); o.custom_aabb = AABB(Vector3(-2, 0, -2), Vector3(4, 3, 4)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; if j == 1: glass._copies.append([o, o, sm])
	# the pictures on the wall
	Build.panel(room, Vector3(-.10, 1.66, ROOM[2] + .006), Vector2(.40, .56), Vector3.BACK, Vector3.UP, _paper("skin_tendons")); Build.panel(room, Vector3(ROOM[1] - .006, 1.66, -1.75), Vector2(.40, .56), Vector3.LEFT, Vector3.UP, _paper("skin_layers"))
func _own_place(n: Node3D) -> Node3D: n.transform = Transform3D.IDENTITY; return n
func _paper(id: String) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_texture = load("res://art/%s.png" % id); m.roughness = .8; m.metallic_specular = .3; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; return m
func _tube() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 41: for k in 9: var a := k / 8.0 * TAU; st.set_normal(Vector3(cos(a), 0, sin(a))); st.set_uv(Vector2(k / 8.0, i / 40.0)); st.add_vertex(Vector3(cos(a), i / 40.0, sin(a)))
	for i in 40: for k in 8: for q in [[0, k], [0, k + 1], [1, k], [0, k + 1], [1, k + 1], [1, k]]: st.add_index((i + q[0]) * 9 + q[1])
	return st.commit()
func _dress_copy(g: Node3D) -> void:
	# what duplicate() made of the magnified copy still shares the material: that is fine, they all lie under the same glass
	for c in g.get_children(): if c is MeshInstance3D: glass._copies.append([g, c, c.material_override])

func _person() -> void:
	pell = Person.new(); add_child(pell); pell.setup("pell_head", Color(.55, .395, .325), Color(.20, .27, .25), true); var coat := Color(.70, .675, .61); pell_mat = Person.wear(coat, SKIN, false); pell.gown.material_override = pell_mat; pell.dye(coat, true); pell_mat.set_shader_parameter("bleach", 1.0)
	legs = Legs.new(); add_child(legs); legs.setup(pell, "legs_hers"); legs.trod.connect(func(at): Snd.play("step%d" % (randi() % 4), at + Vector3(0, .05, 0), -20.0 if legs.low() else -9.0)); _stand(Vector3(SEAT.x, 0, SEAT.z), 0.0)

func _lamps() -> void:
	lamp = SpotLight3D.new(); add_child(lamp); lamp.look_at_from_position(Vector3(0, TALL - .02, -.75), Vector3(0, 0, -.76), Vector3.FORWARD); lamp.spot_range = 4.2; lamp.spot_angle = 72; lamp.spot_angle_attenuation = .9; lamp.spot_attenuation = .75; lamp.light_color = Color(1.0, .955, .85); lamp.light_energy = LAMP_ON; lamp.shadow_enabled = true; lamp.shadow_bias = .05; lamp.shadow_normal_bias = 2.0; lamp.shadow_blur = 2.4
	fill = Build.soft_light(self, Vector3(-.1, 1.95, .35), Color(.94, .90, .84), .26, 4.4); hall = Build.soft_light(self, Vector3(1.0, 2.2, -3.5), Color(1.0, .92, .72), .16, 2.8); dusk = Build.soft_light(self, Vector3(-1.38, 1.5, -1.02), Color(.42, .56, .80), .16, 2.2)

func _hands() -> void:
	own.tone("tan"); other.tone("tan"); other.stick = .002; pits = Pits.new(); add_child(pits); pits.setup(own); pits.opened.connect(_opened); pits.have([0, 1, 2, 3, 4])
	_own_glass = own._mat.duplicate(); _own_glass.shader = load("res://core/hand_glass.gdshader"); pits.dress(_own_glass); _keep(glass.under(own._mesh, _own_glass))
	_other_glass = other._mat.duplicate(); _other_glass.shader = load("res://core/hand_glass.gdshader"); for k in ["holes_map", "skin_grain"]: _other_glass.set_shader_parameter(k, load("res://art/%s.png" % (k.trim_suffix("_map") if k == "holes_map" else k)))
	_keep(glass.under(other._mesh, _other_glass))
	wrap_mesh = MeshInstance3D.new(); wrap_mesh.mesh = own._mesh.mesh; wrap_mesh.custom_aabb = own._mesh.custom_aabb; own._mesh.add_child(wrap_mesh); _keep(wrap_mesh); wrap_mesh.visible = false; var w: ShaderMaterial = own._mat.duplicate(); w.shader = load("res://core/hand_wrap.gdshader"); wrap_mesh.material_override = w; wraps = [w]
	# and hers. You only ever see it through the glass
	hers = Hand.new(); add_child(hers); hers.setup(true); hers.tone("pale"); her_pits = Pits.new(); add_child(her_pits); her_pits.setup(hers); her_pits.have(range(24)); var g: ShaderMaterial = hers._mat.duplicate(); g.shader = load("res://core/hand_glass.gdshader"); her_pits.dress(g); hers._mesh.material_override = g; hers._mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; hers.clasp = Hand.bent([[.10, .16, .10], [.06, .14, .08], [.10, .16, .10], [.16, .2, .10]], THUMB)
## These hang on your hands, and have to go when the episode does.
var _guests: Array[Node] = []
func _keep(n: Node) -> void: _guests.append(n)
func _exit_tree() -> void: for n in _guests: if is_instance_valid(n): n.queue_free()

## Straight to a later part, for testing.
func _jump_to() -> void:
	p.dark(0.0); pell_mat.set_shader_parameter("gloves", 1.0); pell_mat.set_shader_parameter("skin", GLOVE); pell.position = SEAT; pell.lean = .13; pell.rest_later = false; for left in [true, false]: move_hand(left, _on_table(left, Vector3(.13 if left else -.13, 0, -.70)), .05)
	box.global_transform = _box_away(); _on_towel = true
	if from == "glass": return
	_strip_down()
	glass.lay = _over(); glass.on = 1.0; _gaze = "you"; var c := _five(); for i in 40: pits.ink(c + Vector2.from_angle(i / 40.0 * TAU) * .021, c + Vector2.from_angle((i + 1) / 40.0 * TAU) * .021)
	if from == "line": return
	pits.have(range(26))
	if from == "bell": _take_notes(); return
	pell.visible = false; pell.position = Vector3(0, 0, -3.4); _tw_ready = true; pits.least = 1.0; pits.stir = .8
	if from == "alone": return
	pits.have(range(70)); _loops["squirm"] = Snd.play("h_squirm_loop", own, -10.0, "World", .35)
	if from == "thread": return
	for i in [3, 11, 7, 20, 14]: pits.empty(i); pits.blood[i] = 1.0
	_pulled = 5; pits.have([LAST]); pits.empty(LAST); _th.on = true; _th.gone = true; thread.visible = true; _limp = 1.0; _lights(false)
	if from == "light": return
	pell.visible = true; _stand(SEAT, 0.0); pell.lean = .13; _lights(true); _see()
	if from in ["call", "end"]: wrap_mesh.visible = true; _round = 7.4; glass.lay = _aside(); if from == "end": for i in 5: _seep(i, 1.0)
