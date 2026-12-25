extends Episode
## COLD STORAGE. Claustrophobia, about five minutes, lying down.
##
## You come to under a sheet, on something with wheels. Two doctors talk over you as if you were not there.
## World frame: +y is up towards the lamp, +z is towards your feet, +x is your left.

const EYE := Vector3(0, 1.04, 0)
const WALL_Z := -1.35                    # face of the drawer wall, behind your head
const IN_MIN := Vector3(-0.355, 0.905, -3.75)
const IN_MAX := Vector3(0.355, 1.345, -1.37)
const HL := .58                          # how far each of them leans over you
const RL := .48
const DEPTH := -3.30                     # how far the tray slides
const NEXT := Vector3(.50, 1.10, -3.22)  # the drawer beside yours, at the height of your ear

var you: Node3D                          # everything that travels with the tray
var room: Node3D
var drawer: Node3D
var glim: OmniLight3D                    # bulb light coming back up off your sheet
var fronts: Node3D                       # the closed drawers around yours
var harlan: Person
var reyes: Person
var sheet: ShaderMaterial
var lamp: SpotLight3D
var fill: OmniLight3D
var bounce: OmniLight3D                 # lamp light coming back up off the sheet
var bulb: OmniLight3D
var halo: Array[ShaderMaterial] = []
var bulb_mat: StandardMaterial3D
var bulb_halo: ShaderMaterial
var lens: StandardMaterial3D
var lens_at: Node3D
var door: Node3D
var tag: Node3D
var pen_light: Node3D
var pen_spot: SpotLight3D
var foot: Node3D
var roach: Roach
var marks: Scratches
var env: Environment

var _bars_z := 0.0
var _speed := 0.0
var _bars_on := 0.0
var _blobs := PackedVector4Array()
var _edge := -0.34
var _tag_v := Vector2.ZERO
var _tag_a := Vector2.ZERO
var _tag_hold := Vector3.ZERO
var _tag_last := Vector3.ZERO
var _tag_mode := 0                        # 0 hidden, 1 carried, 2 on the toe
var _flick := 1.0
var _bulb_e := 0.0
var _knocks := 0
var _moved := false
var _watch := false
var _penning := 0.0
var _pen_on := 0.0                       # 0 his hand is his own, 1 it goes wherever your face goes
var _pen_off := Vector3(.02, .02, -.20)  # where the little light is, as seen from between your eyes
var _pen_was := Transform3D.IDENTITY
var _pen_face := Transform3D.IDENTITY
var _blind := 0.0                        # how much the lamp hurts at the moment

func run() -> void:
	for h in p.hands: h.alive = 0.0
	_build()
	p.wants_out.connect(func(): set_process(false))
	for h in p.hands:
		h.hit.connect(_hit.bind(h)); h.slid.connect(_slid.bind(h)); h.scraped.connect(_scraped.bind(h))
	p.place(EYE, Vector3.UP, Vector3.FORWARD)
	p.limits = AABB(EYE + Vector3(-.16, -.05, -.12), Vector3(.32, .16, .26))
	p.dark(1.0); p.lids(0.0)
	p.pulse = 56.0; p.breathing = true
	Snd.muffle(380.0); await prepare()
	if from in ["", "ride"]: await _ride()
	if from in ["", "ride", "table"]: await _table()
	if from in ["", "ride", "table", "tag"]: await _tag()
	if from != "dark": await _slide()
	if from != "dark": await _ajar()
	else: _jump_to_drawer()
	await _dark()
	finished.emit()

# ================================================================ the script

func _ride() -> void:
	_solids([_under_sheet])
	await wait(5.0)
	var wheels := Snd.play("gurney_loop", EYE + Vector3(0, -.8, .55), 4.0, "World", 1.0); wheels.gain = -30.0
	Snd.fade(wheels, 0.0, 5.0)
	p.dark(0.0)
	_speed = 1.15; _bars_on = 1.0
	await wait(3.0)
	p.tween_lids(0.0, .34, 3.5)                     # you can only just open your eyes
	await wait(4.5)
	p.tween_lids(.34, .05, .5); await wait(.7); p.tween_lids(.05, .62, 2.2)
	await wait(2.5)
	await say("a1", Vector3(.1, 1.75, -.9))
	await wait(1.6)
	await say("a2", Vector3(-.75, 1.65, .5))
	await say("a3", Vector3(.1, 1.75, -.9))
	await wait(1.0)
	await say("a4", Vector3(-.75, 1.65, .5))
	await wait(.8)
	await say("a5", Vector3(.1, 1.75, -.9))
	tween(3.0, Snd.muffle, 380.0, 620.0)
	await wait(7.5)
	await say("a6", Vector3(.1, 1.75, -.9))
	await wait(1.2)
	Snd.play("doors_bang", EYE + Vector3(0, .1, 1.6), 5.0)
	_jolt(.010); p.pulse = 63.0
	await wait(2.6)
	tween(3.2, func(v): _speed = v, 1.15, 0.0)
	Snd.fade(wheels, -40.0, 3.0, true)
	await wait(3.4)
	await say("a7", Vector3(.1, 1.72, -.8))
	Snd.play("cloth1", EYE + Vector3(0, .1, .5), 3.0, "World", .6)
	sheet.set_shader_parameter("flutter", 1.0)
	tween(.55, func(v): p.slide_by(Vector3(0, v - _lift, 0)); _lift = v, 0.0, .07)
	await wait(.85)
	tween(.30, func(v): p.slide_by(Vector3(0, v - _lift, 0)); _lift = v, .07, 0.0, Tween.TRANS_QUAD)
	await wait(.30)
	Snd.play("table_clank", EYE + Vector3(0, -.2, .4), 5.0, "World", .8); _jolt(.006)
	tween(1.4, func(v): sheet.set_shader_parameter("flutter", v), 1.0, 0.0)
	await wait(1.6)
	await say("a8", Vector3(-1.1, 1.65, 1.6))
	await say("c0", Vector3(.62, 1.68, .15))
	_walk_off(Vector3(-1.2, .1, 1.6), Vector3(-2.0, .1, 5.0), 6, "World")
	await wait(2.8)
	Snd.play("far_door", Vector3(-1.5, 1.2, 5.5), 0.0)
	await wait(2.0)

var _lift := 0.0

func _table() -> void:
	if from == "table": p.dark(0.0); p.lids(.62); Snd.muffle(620.0)
	# The sheet comes off your face.
	_enter_room()
	_people(true)
	harlan.look = EYE; reyes.look = EYE
	harlan.lean = HL; reyes.lean = RL
	_hands_at_rest()
	await say("c1", harlan)
	move_hand(harlan, true, Person.grip(EYE + Vector3(.17, .17, -.20), Vector3(-1, -.15, -.15), Vector3(-.1, -1, 0)), .8)
	move_hand(harlan, false, Person.grip(EYE + Vector3(.24, .15, -.27), Vector3(-1, -.15, .1), Vector3(-.1, -1, 0)), .8)
	harlan.pinch_l = .9; harlan.pinch_r = .9
	await wait(.9)
	Snd.play("cloth1", EYE + Vector3(0, .12, .05), 6.0, "World", .35)
	p.tween_lids(.62, .02, .45)
	tween(1.5, func(v): _set_edge(v), -.34, .235)
	move_hand(harlan, true, Person.grip(EYE + Vector3(.20, .12, .40), Vector3(-1, -.2, .2), Vector3(0, -1, 0)), 1.5)
	move_hand(harlan, false, Person.grip(EYE + Vector3(.27, .10, .32), Vector3(-1, -.2, .2), Vector3(0, -1, 0)), 1.5)
	await wait(1.6)
	_solids([_on_table]); p.limits = AABB(EYE + Vector3(-.20, -.04, -.14), Vector3(.40, .20, .34))
	sheet.set_shader_parameter("see_through", 0.0)
	var ring := Snd.play("ears_loop", null, -26.0, "Body")
	p.glare(.85); p.lids(0.0)
	tween(6.0, func(v): p.glare(v), .85, .10)
	p.tween_lids(0.0, .5, 1.0); await wait(1.5)
	p.tween_lids(.5, .0, .22); await wait(.4)
	p.tween_lids(0.0, .82, 1.5)
	tween(16.0, Snd.muffle, 620.0, 20000.0, Tween.TRANS_EXPO)
	move_hand(harlan, true, Person.grip(Vector3(.44, 1.0, .52), Vector3(-1, -.35, .1), Vector3(0, -1, 0)), 1.4)
	harlan.pinch_l = 0.0; harlan.pinch_r = 0.0
	await wait(1.6)
	await say("c2", harlan)
	move_hand(harlan, false, Person.grip(Vector3(.36, 1.80, .02), Vector3(-.3, 1, 0), Vector3(-1, 0, 0)), .9)
	harlan.look = Vector3(.12, 2.2, .1)
	await wait(1.0)
	Snd.play("lamp_on", lamp, 2.0); Snd.play("lamp_loop", lamp, -20.0)
	_lamp(1.0); p.glare(1.0); p.tween_lids(.82, .25, .15); tween(9.0, func(v): _blind = v, 2.2, .95)
	tween(3.5, func(v): p.glare(v), 1.0, .0)
	await wait(1.2)
	harlan.look = EYE; move_hand(harlan, false, Person.grip(Vector3(.46, 1.0, -.06), Vector3(-1, -.35, .1), Vector3(0, -1, 0)), 1.2)
	p.tween_lids(.25, .9, 2.0)
	Snd.fade(ring, -40.0, 9.0, true)
	await wait(2.2)
	p.tween_lids(.9, .1, .12); await wait(.18); p.tween_lids(.1, 1.0, .35)
	_watch = true; p.pulse = 68.0
	await say("c3", reyes); reyes.look = _face(harlan)
	await say("c4", harlan)
	reyes.look = EYE + Vector3(-.3, -.1, .6); await wait(.7)
	await say("c5", reyes); reyes.look = EYE
	harlan.look = _face(reyes); await wait(.4)
	await say("c6", harlan)
	harlan.look = EYE
	await wait(1.2)
	# penlight
	tween(1.2, func(v): harlan.lean = v, HL, .80)
	harlan.pinch_r = 1.0; pen_light.visible = true
	Snd.play("penlight", harlan, 0.0, "World", .6)
	_pen_was = harlan.hand_r; _pen_face = p.cam.global_transform; _pen_off = Vector3(.050, .02, -.21); await tween(1.0, func(v): _pen_on = v, 0.0, 1.0).finished
	pen_spot.visible = true; _penning = 1.0
	await _pen_to(Vector3(.034, .004, -.125), .5); await wait(.6)
	await _pen_to(Vector3(.080, .010, -.135), .5); await _pen_to(Vector3(.028, .002, -.120), .5)
	await say("c7", harlan)
	await _pen_to(Vector3(-.034, .004, -.125), .7); await wait(.7)
	await _pen_to(Vector3(-.080, .012, -.135), .5); await _pen_to(Vector3(-.030, .002, -.120), .5)
	await say("c8", harlan)
	_penning = 0.0; pen_spot.visible = false; _pen_on = 0.0; tween(6.0, func(v): _blind = v, 1.5, .55)                # everything swims for a while
	Snd.play("penlight", harlan, 0.0, "World", .6)
	tween(1.4, func(v): harlan.lean = v, .80, HL)
	move_hand(harlan, false, Person.grip(Vector3(.50, 1.02, -.02), Vector3(-1, -.3, .1), Vector3(0, -1, 0)), 1.2)
	await wait(1.2); pen_light.visible = false; harlan.pinch_r = 0.0
	# she takes your wrist
	move_hand(reyes, true, Person.grip(EYE + Vector3(-.36, .02, .52), Vector3(1, -.25, .1), Vector3(0, -1, 0)), 1.3)
	reyes.look = EYE + Vector3(-.3, -.1, .5)
	await wait(1.5); Snd.play("cloth2", EYE + Vector3(-.3, -.05, .5), 0.0, "World", .4); p.hands[1].buzz(.25, .12)
	await say("c9", reyes)
	harlan.look = _face(reyes)
	await say("c10", harlan)
	move_hand(reyes, true, _rest_hand(reyes, true), 1.2)
	await wait(.8)
	if _moved: await _twitch()
	else:
		# Nobody saw anything. She looks a little longer than she needs to.
		reyes.look = EYE; tween(2.0, func(v): reyes.lean = v, RL, .76); await wait(4.5)
		tween(1.6, func(v): reyes.lean = v, .76, RL); await wait(1.2)

func _twitch() -> void:
	reyes.look = EYE + Vector3(-.2, 0, .4)
	tween(.35, func(v): reyes.lean = v, RL, .18)
	await say("v1", reyes); harlan.look = _face(reyes)
	await say("v2", harlan)
	reyes.look = _face(harlan)
	await say("v3", reyes); harlan.look = EYE + Vector3(.1, 0, .4)
	await wait(1.6)
	harlan.look = EYE; tween(1.5, func(v): harlan.lean = v, HL, .88)     # he bends right down to you
	await wait(4.2)
	tween(1.4, func(v): harlan.lean = v, .88, HL); harlan.look = _face(reyes)
	await say("v4", harlan)
	tween(1.5, func(v): reyes.lean = v, .18, RL)
	await wait(.8)

func _tag() -> void:
	if from == "tag": _enter_room(); _people(true); _lamp(1.0); _set_edge(.235); sheet.set_shader_parameter("see_through", 0.0); _hands_at_rest(); p.dark(0.0); p.lids(1.0); Snd.muffle(20000.0); harlan.lean = HL; reyes.lean = RL; harlan.look = EYE
	_watch = false
	# She fills in the tag above your chest.
	_tag_mode = 1; _tag_flip = 1.0; _lifted = 1.0; reyes.pinch_l = 1.0; reyes.key_r = 1.0
	move_hand(reyes, false, _key(EYE + Vector3(-.25, .25, .40), Vector3(.95, 0, -.3), true), .9)
	move_hand(reyes, true, Person.grip(EYE + Vector3(-.16, .31, .56), Vector3(.75, -.25, -.65), Vector3(-.3, -.8, -.4)), .9)
	reyes.look = EYE + Vector3(-.2, .2, .5)
	await wait(1.0)
	await say("d1", reyes); harlan.look = Vector3(.4, 2.0, 3.8)          # the clock
	await wait(.9)
	await say("d2", harlan); harlan.look = _face(reyes)
	Snd.play("pen", EYE + Vector3(-.25, .22, .5), 4.0, "World", .4); _scribble = 2.2
	await wait(2.7)
	move_hand(reyes, true, _rest_hand(reyes, true), 1.0); reyes.pinch_l = 0.0
	await say("d3", reyes)
	# She holds it out across you, blank side down. He is looking at the clock again and closes his fingers on nothing.
	move_hand(reyes, false, _key(EYE + Vector3(-.190, .42, .03), Vector3(1, .06, 0), true), 1.6)
	reyes.look = _face(harlan)
	await wait(1.0)
	harlan.look = Vector3(.4, 2.0, 3.8)
	move_hand(harlan, false, _key(EYE + Vector3(.232, .405, .035), Vector3(-1, .10, 0), false), 1.4); tween(.5, func(v): harlan.key_r = v, 0.0, .62)   # open, waiting for it
	await wait(1.35)
	tween(.16, func(v): reyes.key_r = v, 1.0, .55); tween(.14, func(v): harlan.key_r = v, .62, 1.0)
	_tag_mode = 3; _fall_from = tag.global_transform; _brush = Vector2.ZERO
	tween(.62, func(v): _fall = v, 0.0, 1.0, Tween.TRANS_QUAD)
	tween(.5, func(v): tag_blur(v), 0.0, 1.0)
	get_tree().create_timer(.10).timeout.connect(func():
		move_hand(harlan, false, Person.grip(EYE + Vector3(.22, .30, .05), Vector3(-1, -.45, 0), Vector3(-.3, -1, .5)), .28); tween(.2, func(v): harlan.key_r = v, 1.0, 0.0); harlan.curl_r = .22; harlan.look = EYE; reyes.look = EYE)
	await wait(.46)
	p.tween_lids(1.0, .0, .10); await wait(.14)
	Snd.play("paper", EYE + Vector3(0, .03, .01), 7.0, "World", .25); p.pulse = 84.0
	await wait(.30); p.tween_lids(.0, 1.0, .45)
	# The lamp comes through the card. Your breath moves it.
	await wait(1.5)
	await say("d3a", harlan)
	await wait(.5)
	await say("d3b", reyes)
	# He picks it off your face by the corner, and for a moment you are the only one reading it.
	var c := tag.global_position
	tween(.7, func(v): harlan.key_r = v, 0.0, .6); harlan.curl_r = .35
	move_hand(harlan, false, _key(c + Vector3(.200, .034, .01), Vector3(-1, -.12, 0), false), 1.1)
	await wait(1.15)
	tween(.2, func(v): harlan.key_r = v, .6, 1.0); Snd.play("paper", EYE + Vector3(.06, .04, 0), 2.0, "World", .25)
	await wait(.25)
	_tag_from = harlan; _tag_flip = 0.0; _lift_from = tag.global_basis.orthonormalized(); _tag_hold = tag.global_position; _tag_last = _tag_hold; _tag_mode = 1
	tween(1.3, func(v): _lifted = v)
	tween(1.5, func(v): tag_blur(v), 1.0, 0.0)
	move_hand(harlan, false, _key(EYE + Vector3(.202, .240, -.005), Vector3(-1, .05, 0), false), 1.8)
	move_hand(reyes, false, _rest_hand(reyes, false), 1.4); tween(.6, func(v): reyes.key_r = v, .55, 0.0)
	await wait(2.2); p.pulse = 94.0
	await wait(4.4)                                                         # long enough to read every line
	move_hand(harlan, false, _key(EYE + Vector3(.268, .42, .05), Vector3(-1, .18, 0), false), 1.4)
	harlan.look = EYE + Vector3(.1, .42, .04)
	tween(.9, func(v): _tag_flip = v)                                     # he turns it over to read it himself
	await wait(1.5)
	await say("d4", harlan)
	reyes.look = Vector3(-.2, 1.1, WALL_Z); await wait(.5)
	await say("d5", reyes); harlan.look = _face(reyes); reyes.look = _face(harlan)
	await say("d6", harlan); await wait(.5)
	await say("d7", reyes); await wait(.6)
	await say("d8", harlan)
	p.pulse = 98.0
	# On the toe.
	move_hand(reyes, false, _key(EYE + Vector3(-.130, .42, .045), Vector3(1, .10, 0), true), .9); tween(.7, func(v): reyes.key_r = v, 0.0, .6)
	await wait(1.0); _tag_from = reyes; tween(.2, func(v): reyes.key_r = v, .6, 1.0); tween(.3, func(v): harlan.key_r = v, 1.0, 0.0); move_hand(harlan, false, _rest_hand(harlan, false), 1.0)
	await say("d9", harlan)
	reyes.look = EYE + Vector3(.1, .1, 1.7)
	walk(reyes, Vector3(-.60, 0, 1.55), PI / 2, 2.4)
	move_hand(reyes, false, _key(EYE + Vector3(-.06, .10, 1.68), Vector3(1, -.25, 0), true), 2.6)
	await wait(2.8)
	reyes.lean = .5
	for i in 2:
		Snd.play("paper", EYE + Vector3(.1, .05, 1.7), 2.0, "World", .8)
		tween(.18, func(v): foot.rotation.x = v, 0.0, -.10); await wait(.2); tween(.4, func(v): foot.rotation.x = v, -.10, 0.0); await wait(.9)
		p.hands[0].buzz(.15, .05)
	_tag_mode = 2; tween(.3, func(v): reyes.key_r = v, 1.0, 0.0)
	tween(1.0, func(v): reyes.lean = v, .5, .1)
	move_hand(reyes, false, _rest_hand(reyes, false), 1.0)
	await wait(1.0)

func _slide() -> void:
	if from in ["slide", "ajar"]: _enter_room(); _people(true); _lamp(1.0); _set_edge(.235); sheet.set_shader_parameter("see_through", 0.0); _hands_at_rest(); p.dark(0.0); p.lids(1.0); Snd.muffle(20000.0); _tag_mode = 2; harlan.look = EYE
	drawer.visible = true
	Snd.play("latch", Vector3(-.3, 1.1, WALL_Z), -4.0, "World", .8)
	await wait(.7)
	Snd.play("hinge", Vector3(-.4, 1.1, WALL_Z), -2.0, "World", .8)
	tween(2.2, func(v): door.rotation.y = v, 0.0, 1.95)
	tween(1.0, func(v): _bulb_e = v, 0.0, 1.0)
	Snd.play("bulb_loop", bulb, 2.0, "Steel", .5)
	walk(harlan, Vector3(.64, 0, -.55), -PI / 2, 2.0); walk(reyes, Vector3(-.64, 0, -.10), PI / 2, 2.6)
	harlan.look = EYE; reyes.look = EYE
	await wait(2.0)
	harlan.lean = .30
	await say("d10", harlan)
	p.pulse = 102.0
	_solids([_on_table, _door_frame])
	var r := Snd.play("rollers_loop", EYE + Vector3(0, -.15, -.6), 3.0, "World", .8); r.gain = -20.0; Snd.fade(r, 0.0, .8)
	p.limits = AABB(EYE + Vector3(-.18, -.04, -.14), Vector3(.36, .18, .30))
	var sec := 11.0 if from != "ajar" else .2
	var t := create_tween()
	t.tween_method(_ride_tray, 0.0, DEPTH, sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	r.node = you
	await wait(sec * .45)
	tween(3.0, Snd.muffle, 20000.0, 3800.0, Tween.TRANS_EXPO)
	harlan.look = you.position + Vector3(0, 0, .5); reyes.look = harlan.look
	await wait(sec * .55)
	Snd.stop(r)
	Snd.play("tray_stop", you.position + Vector3(0, -.12, -.3), 4.0, "Steel", .5); _jolt(.007)
	for h in p.hands: h.buzz(.9, .1)
	_solids([_in_steel]); p.limits = AABB(Vector3(-.23, .985, -3.60), Vector3(.46, .235, .52))
	walk(harlan, Vector3(.42, 0, -.72), PI - .35, 2.2); walk(reyes, Vector3(-.52, 0, -.62), PI + .3, 2.2)
	harlan.rest_later = true; reyes.rest_later = true
	await wait(2.2)

func _ajar() -> void:
	# The door is not shut yet, so the light stays on. You can see how dirty it is.
	fronts.visible = false
	await say("e1", reyes)
	await say("e2", harlan)
	Snd.play("hinge", Vector3(-.3, 1.1, WALL_Z), -4.0, "World", .7)
	tween(2.4, func(v): door.rotation.y = v, 1.95, .17)
	await wait(1.8)
	tween(1.5, Snd.muffle, 3800.0, 1100.0)
	p.pulse = 104.0
	Snd.play("pen", Vector3(.1, 1.2, WALL_Z + .3), -2.0, "World", .6)
	await wait(3.2)
	roach.go()
	await wait(8.0)
	# It comes from the drawer beside yours. They think it is the machinery.
	Snd.play("knock1", NEXT, -15.0, "Steel", .6, .92); await wait(.55); Snd.play("knock3", NEXT, -13.0, "Steel", .6, .92)
	await wait(1.7)
	await say("e3", Vector3(-.4, 1.5, WALL_Z + .7), 2.0); await wait(.6)
	await say("e4", Vector3(.4, 1.55, WALL_Z + .7), 2.0)
	await wait(5.5)
	_flick = .5; Snd.play("bulb_cool", bulb, 0.0, "Steel", .5); await wait(2.5)
	_flick = 1.0
	await wait(4.5)
	await say("e9", Vector3(.4, 1.55, WALL_Z + .7), 2.0)
	p.pulse = 112.0
	tween(.42, func(v): door.rotation.y = v, .17, 0.0, Tween.TRANS_QUAD)
	await wait(.40)
	Snd.play("door_shut", Vector3(0, 1.1, WALL_Z), 7.0, "Steel", 1.4)
	for h in p.hands: h.buzz(1.0, .15)
	_jolt(.006); Snd.muffle(340.0)
	await wait(1.7)
	Snd.play("latch", Vector3(-.25, 1.1, WALL_Z), 7.0, "Steel", 1.4)
	await wait(.49)                                                         # the bolt goes home, and the switch with it
	_lights_out()

func _lights_out() -> void:
	_dead_bulb()
	room.visible = false; harlan.visible = false; reyes.visible = false; lamp.visible = false; fill.visible = false; bounce.visible = false
	Snd.play("bulb_cool", bulb, 2.0, "Steel", .5)

func _dead_bulb() -> void:
	_bulb_e = 0.0; bulb.visible = false; glim.visible = false; bulb_halo.set_shader_parameter("power", 0.0); bulb_mat.albedo_color = Color.BLACK
	env.ambient_light_energy = 0.0

## The switch is in the door. A hard enough knock closes it again for a moment.
func _spark(sec: float) -> void:
	_bulb_e = 1.0; _flick = .12; bulb.visible = true; glim.visible = true; env.ambient_light_energy = 1.0
	_sparks += 1; var me := _sparks
	await wait(sec)
	if me == _sparks: _dead_bulb()

func _next_door(vol: float, light := 0.0) -> void:
	Snd.play("bang%d" % (randi() % 4), NEXT + Vector3(0, randf_range(-.10, .12), randf_range(-.18, .22)), vol, "Steel", .5, randf_range(.95, 1.04))
	_jolt(.0045 * clampf((vol + 12.0) / 14.0, .2, 1.2))
	for h in p.hands: h.buzz(clampf((vol + 14.0) / 16.0, .15, 1.0), .09)
	if light > 0.0: _spark(light)

func _jump_to_drawer() -> void:
	_enter_room(); _set_edge(.235); sheet.set_shader_parameter("see_through", 0.0); p.dark(0.0); p.lids(1.0); drawer.visible = true
	_ride_tray(DEPTH); _solids([_in_steel]); p.limits = AABB(Vector3(-.23, .985, -3.60), Vector3(.46, .235, .52)); Snd.muffle(340.0); _lights_out()

func _dark() -> void:
	await wait(1.2)
	await say("f1", Vector3(-.5, 1.5, WALL_Z + 1.0), 4.0)
	Snd.play("f2", Vector3(.5, 1.5, WALL_Z + 1.4), 6.0, "World", 1.0)
	var a := Vector3(.2, .1, WALL_Z + 1.0); var b := Vector3(-1.8, .1, 4.6)
	for i in 7:
		Snd.play("step%d" % (i % 4), a.lerp(b, i / 6.0), 9.0, "World", 1.2)
		await wait(.54)
	Snd.play("switch", Vector3(-1.8, 1.2, 4.4), 8.0, "World", 1.5)
	await wait(1.1)
	Snd.play("far_door", Vector3(-1.8, 1.2, 5.0), 9.0, "World", 1.5)
	await wait(4.4)
	# You are not the only one they got wrong.
	Snd.play("next_nails", NEXT, -7.0, "Steel", .5)
	await wait(2.4)
	p.breathing = false                                                     # you hold your breath to listen
	Snd.play("next_nails", NEXT + Vector3(0, .05, -.05), -3.0, "Steel", .5, .93)
	await wait(3.4)
	roach.path = [[Vector3(.012, IN_MAX.y - .001, DEPTH + .015), Vector3.DOWN, 0.0], [Vector3(.0, IN_MAX.y - .001, DEPTH - .03), Vector3.DOWN, .5], [Vector3(.16, IN_MAX.y - .001, DEPTH - .16), Vector3.DOWN, 60.0]]
	roach.position = roach.path[0][0]; roach.quiet()
	_next_door(10.0, .34)
	p.pulse = 134.0
	await wait(.9); p.breathing = true; roach.go()
	await wait(1.0)
	Snd.play("g2", NEXT, 5.0, "Steel", .5)
	for g in [.30, .27, .62, .29, .26, .31, .95, .28, .33, .27]: _next_door(randf_range(2.0, 8.0), .20 if randf() < .55 else 0.0); await wait(g)
	Snd.play("g3", NEXT, 5.0, "Steel", .5)
	await wait(.8)
	for g in [.34, .31, .58, .36, .33, .9, .52]: _next_door(randf_range(0.0, 6.0), .26 if randf() < .6 else 0.0); await wait(g)
	roach.quiet()
	_next_door(-3.0); await wait(1.25); _next_door(-8.0); await wait(1.6)
	Snd.play("g4", NEXT, 1.0, "Steel", .5)
	await wait(2.4)
	# Knock now, and you get an answer.
	_knocks = 0
	for i in 10:
		await wait(.4)
		if _knocks > 0: await wait(1.3); Snd.play("knock1", NEXT, -10.0, "Steel", .6, .92); await wait(1.2); break
	Snd.play("far_door", Vector3(-1.8, 1.2, 5.0), 9.0, "World", 1.5)
	await wait(1.6)
	await say("g1", Vector3(-1.2, 1.5, 3.4), 13.0)
	await wait(.7)
	Snd.play("far_door", Vector3(-1.8, 1.2, 5.0), 7.0, "World", 1.5)
	tween(6.0, func(v): p.pulse = v, 134.0, 84.0)
	await wait(4.0)
	Snd.play("next_nails", NEXT, -12.0, "Steel", .5, .88)
	await wait(3.0)
	p.breathing = false; p.pulse = 0.0
	await wait(1.5)

# ================================================================ stage directions

func say(id: String, who, vol := 3.0) -> void:
	Snd.play(id, _mouth(who) if who is Person else who, vol - (3.0 if who is Person and who == reyes else 0.0), "World", 1.0)
	await wait(maxf(Snd.length(id) - (.75 if id[0] in ["c", "d", "e", "f", "v"] else 1.3), .4))

func _mouth(who: Person) -> Node3D: return who._head
func _face(who: Person) -> Vector3: return who.head_at() + Vector3(0, .02, 0)

func move_hand(who: Person, left: bool, to: Transform3D, sec: float) -> void:
	var a := who.hand_l if left else who.hand_r
	var qa := a.basis.orthonormalized().get_rotation_quaternion(); var qb := to.basis.orthonormalized().get_rotation_quaternion()
	var f := func(k: float):
		var o := a.origin.lerp(to.origin, k) + Vector3(0, sin(k * PI) * .035 * minf(a.origin.distance_to(to.origin) * 3.0, 1.0), 0)
		var t := Transform3D(Basis(qa.slerp(qb, k)), o)
		if left: who.hand_l = t
		else: who.hand_r = t
	var key := "tw_l" if left else "tw_r"
	if who.has_meta(key) and who.get_meta(key).is_valid(): who.get_meta(key).kill()
	who.set_meta(key, tween(sec, f))

func _rest_hand(who: Person, left: bool) -> Transform3D:
	var g := who.global_transform; var s := 1.0 if left else -1.0
	return Person.grip(g * Vector3(.21 * s, 1.0, .235), g.basis * Vector3(-.25 * s, -.35, 1.0), Vector3.DOWN)

func _hands_at_rest() -> void:
	for w in [harlan, reyes]: w.hand_l = _rest_hand(w, true); w.hand_r = _rest_hand(w, false)

func walk(who: Person, to: Vector3, yaw: float, sec: float) -> void:
	var a := who.position; var ya := who.rotation.y
	tween(sec, func(k):
		who.position = a.lerp(to, k) + Vector3(0, -absf(sin(k * sec * 5.0)) * .012 * sin(k * PI), 0)
		who.rotation.y = lerp_angle(ya, yaw, k))
	for i in int(sec / .6): get_tree().create_timer(i * .6 + .1).timeout.connect(func(): Snd.play("step%d" % (randi() % 4), who, -7.0))

func _walk_off(a: Vector3, b: Vector3, n: int, out: String) -> void:
	for i in n: get_tree().create_timer(i * .55).timeout.connect(func(): Snd.play("step%d" % (i % 4), a.lerp(b, float(i) / n), 2.0, out))

func _pen_to(o: Vector3, sec: float) -> void: await tween(sec, func(v): _pen_off = v, _pen_off, o).finished

## He keeps the light in your face. Turn away and his hand comes round with you.
func _pen_follow(dt: float) -> void:
	if _pen_on <= 0.0: return
	var c := p.cam.global_transform.orthonormalized(); _pen_face = _pen_face.interpolate_with(c, 1.0 - exp(-dt * 16.0)); var tip := _pen_face * _pen_off
	var back := (-_pen_face.basis.z * .55 + (harlan.head_at() + Vector3(.10, -.12, -.10) - tip).normalized()).normalized()
	var h := Person.grip(tip, -back, _pen_face.basis.z); h.origin = tip - h.basis * Vector3(.167, -.059, -.030)
	harlan.hand_r = _pen_was.interpolate_with(h, smoothstep(0.0, 1.0, _pen_on)); harlan.look = c.origin

## The lamp over the table. It hurts while it is new, and you never quite get used to it. A head in the way helps.
func _dazzle() -> void:
	if _penning > 0.0: p.beam(pen_spot.global_position, 2.5, Color(.93, .97, 1.0)); return
	var at := lens_at.global_position; var from_eye := p.eye(); var way := at - from_eye; var open := 1.0
	for who in [harlan, reyes]:
		if who.is_visible_in_tree(): var h: Vector3 = who.head_at() + Vector3(0, .03, 0) - from_eye; var k := clampf(h.dot(way) / way.length_squared(), 0.0, 1.0); open *= .30 + .70 * smoothstep(.09, .20, (h - way * k).length())
	open *= smoothstep(-.55, -.12, you.position.z)                # not once the roof of the drawer is over you
	p.beam(at, _blind * open if lamp.visible else 0.0)

func _ride_tray(z: float) -> void:
	p.slide_by(Vector3(0, 0, z - you.position.z)); you.position.z = z

func _set_edge(v: float) -> void: _edge = v; sheet.set_shader_parameter("edge", v)

func _jolt(a: float) -> void:
	tween(.35, func(k): p.slide_by(Vector3(0, a * sin(k * 18.0) * (1.0 - k) - _j, 0)); _j = a * sin(k * 18.0) * (1.0 - k), 0.0, 1.0, Tween.TRANS_LINEAR)
var _j := 0.0
var _sparks := 0
var _scrape_len := 0.0
var _scrape_at := 0.0
var _scribble := 0.0
var _tag_from: Person
var _tag_flip := 0.0
var _fall := 0.0
var _fall_from := Transform3D.IDENTITY
var _lift_from := Basis.IDENTITY
var _lifted := 1.0
var _brush := Vector2.ZERO
var _tag_mats: Array[ShaderMaterial] = []

func tag_blur(v: float) -> void:
	for m in _tag_mats: m.set_shader_parameter("blur", v)

## Where the card lies when it has landed on you: across the bridge of the nose, print side down.
func _on_face() -> Transform3D:
	var c := p.cam.global_transform; var b := c.basis
	var lift := .036 + .0025 * p.breath
	return Transform3D(Basis(-b.x, -b.z, -b.y).rotated(b.z, .16 + _brush.x * 2.0).rotated(b.x, .05 * p.breath), c.origin - b.z * lift + b.x * _brush.x + b.y * (_brush.y - .004))

func _enter_room() -> void: room.visible = true; _bars_on = 0.0; fill.visible = true; env.ambient_light_energy = 1.0

func _people(on: bool) -> void: harlan.visible = on; reyes.visible = on

func _lamp(v: float) -> void:
	if v > 0.0 and _blind <= 0.0: _blind = .55
	lamp.visible = v > 0.0; lamp.light_energy = 7.0 * v; bounce.light_energy = .66 * v; bounce.visible = v > 0.0
	lens.albedo_color = Color(1.0, .95, .84) * (1.0 if v > 0 else .16); lens.albedo_color.a = 1.0
	for h in halo: h.set_shader_parameter("power", .62 * v)

# ================================================================ what your hands can and cannot do

func _solids(s: Array) -> void:
	for h in p.hands:
		h.solids.clear()
		for c in s: h.solids.append(c)

func _under_sheet(q: Vector3) -> Vector3:
	var r := q - you.position - EYE; var o := Vector3.ZERO
	o.x = clampf(r.x, -.40, .40) - r.x
	var top := lerpf(.185, .13, clampf(r.z / .9, 0, 1))
	o.y = clampf(r.y, -.115, top) - r.y
	return o

func _on_table(q: Vector3) -> Vector3:
	var r := q - you.position - EYE
	if absf(r.x) < .42 and r.y < -.115 and r.y > -.30: return Vector3(0, -.115 - r.y, 0)
	return Vector3.ZERO

func _door_frame(q: Vector3) -> Vector3:
	if q.z > WALL_Z: return Vector3.ZERO
	return _in_steel(q)

func _in_steel(q: Vector3) -> Vector3:
	var k := Hand.SKIN
	return q.clamp(IN_MIN + Vector3(k, k, k), IN_MAX - Vector3(k, k, k)) - q

func _hit(where: Vector3, speed: float, h: Hand) -> void:
	var steel := where.z < WALL_Z
	h.buzz(clampf(.15 + speed * .55, 0, 1), .05 + minf(speed, 1.5) * .05)
	if steel:
		if speed > .25: Snd.play(("bang%d" % (randi() % 4)) if speed > 1.3 else ("knock%d" % (randi() % 5)), where, -14.0 + minf(speed, 2.2) * 8.0, "Steel", .5, randf_range(.95, 1.06))
		if speed > .7: _knocks += 1
	elif speed > .3: Snd.play("cloth2", where, -14.0 + minf(speed, 2.0) * 5.0, "Body", .4)

func _slid(where: Vector3, _amount: float, h: Hand) -> void:
	h.buzz(.12, .05)
	Snd.play("skin_slide" if where.z < WALL_Z else "cloth2", where, -15.0, "Steel" if where.z < WALL_Z else "World", .4, randf_range(.9, 1.15))

## Your nails on the steel. It marks the steel, and it marks you.
func _scraped(a: Vector3, b: Vector3, normal: Vector3, h: Hand) -> void:
	if a.z > WALL_Z: return
	var l := a.distance_to(b)
	marks.add(a, b, normal, smoothstep(.22, .85, h.raw))
	h.raw += l / 9.0
	h.buzz(.30 + .45 * h.raw, .03)
	_scrape_len += l
	if _scrape_len > .05 and _t - _scrape_at > .17:
		_scrape_len = 0.0; _scrape_at = _t
		Snd.play("nails%d" % (randi() % 4), b, -7.0 + clampf(h.speed * 9.0, 0.0, 7.0) - 5.0 * h.raw, "Steel", .35, randf_range(.9, 1.1) * (1.0 - .12 * h.raw))

# ================================================================ every frame

var _t := 0.0

func _process(dt: float) -> void:
	if sheet == null: return
	_t += dt
	sheet.set_shader_parameter("body", you.position + EYE)
	sheet.set_shader_parameter("breath", p.breath)
	var tips := PackedVector3Array(); tips.resize(10); tips.fill(Vector3(0, -9, 0))
	if _edge < 0.0:
		for h in 2:
			if p.hands[h].seen:
				for i in 5: tips[h * 5 + i] = p.hands[h].shown[Hand.TIPS[i]] - you.position - EYE
	sheet.set_shader_parameter("tips", tips)
	var head := p.eye() - you.position - EYE
	sheet.set_shader_parameter("head", head)
	if _bars_on > 0.0: _lights_pass(dt)
	if _watch and p.still > .16 and (p.hands[0].seen or p.hands[1].seen): _moved = true
	_pen_follow(dt); _carry_tag(dt)
	pen_light.global_transform = _held(harlan, false)
	if _penning > 0.0: pen_spot.look_at(p.eye(), p.cam.global_basis.y)
	_dazzle()
	if _bulb_e > 0.0:
		# Deep in the drawer the bulb comes back off all that steel, and the blue of the room is gone.
		env.ambient_light_color = Color(.075, .105, .115).lerp(Color(.30, .20, .112), smoothstep(-1.0, -2.6, you.position.z) * _bulb_e)
		var f := 1.0
		if _flick < 1.0: f = _flick + (1.0 - _flick) * (1.0 if sin(_t * 31.0) + sin(_t * 17.3) > .2 else .15)
		f *= .97 + .03 * sin(_t * 20.0)
		bulb.light_energy = 1.75 * _bulb_e * f; glim.light_energy = .34 * _bulb_e * f * smoothstep(-1.0, -2.6, you.position.z); bulb_mat.albedo_color = Color(1.0, .78, .42) * (.25 + .9 * f * _bulb_e); bulb_mat.albedo_color.a = 1.0
		bulb_halo.set_shader_parameter("power", .34 * f * _bulb_e)

func _lights_pass(dt: float) -> void:
	_bars_z = fposmod(_bars_z - _speed * dt, 2.4)
	var b := PackedVector4Array()
	for i in 6:
		var z := _bars_z + (i - 3) * 2.4
		var flick := .35 if i == 4 and fmod(_t, 1.3) < .08 else 1.0
		b.append(Vector4(.08, 2.55, z, _bars_on * flick * clampf(1.0 - absf(z) / 7.0, 0, 1)))
	sheet.set_shader_parameter("bars", b)
	var s := sin(_t * 5.5) * .012 * _speed
	sheet.set_shader_parameter("blobs", PackedVector4Array([Vector4(.05 + s, 1.72, -.62, .10), Vector4(.05 + s, 1.42, -.80, .21), Vector4(-.70, 1.64 - s, .42, .095), Vector4(-.78, 1.34, .42, .19), Vector4(0, 0, 0, 0), Vector4(0, 0, 0, 0)]))

## Holding something thin and flat: fingers this way, thumb on top. Both of them use their right hand for it.
func _key(at: Vector3, fingers: Vector3, _hers: bool) -> Transform3D: return Person.grip(at, fingers, Vector3.UP.cross(fingers))

## Between thumb and first finger.
func _held(who: Person, left: bool) -> Transform3D:
	var w := who.hand_l if left else who.hand_r
	if not left and who.key_r > .5: return Transform3D(w.basis, w.origin + w.basis * Vector3(.112, -.034, -.0425))
	return Transform3D(w.basis, w.origin + w.basis * Vector3(.115, -.045, (.030 if left else -.030)))

func _carry_tag(dt: float) -> void:
	tag.visible = _tag_mode > 0 and drawer != null
	if _tag_mode == 0: return
	var at := Vector3.ZERO
	if _tag_mode == 1:
		var who := _tag_from if _tag_from != null else reyes
		at = _held(who, false).origin + who.hand_r.basis.x * Vector3(1, 0, 1) * (.080 if who == harlan else .072)
		if _scribble > 0.0:
			_scribble -= dt
			reyes.hand_l.origin += Vector3(sin(_t * 23.0) * .0015, 0, cos(_t * 31.0) * .0012)
	else: at = you.position + EYE + Vector3(.105, .035, 1.785)
	if _tag_mode == 3:
		var f := _on_face()
		for h in p.hands:                  # you can bat it aside
			if h.seen and _fall >= 1.0:
				for i in Hand.TIPS:
					var d: Vector3 = f.origin - h.shown[i]
					if d.length() < .055:
						d = p.cam.global_basis.inverse() * d; _brush = (_brush + Vector2(d.x, d.y).normalized() * dt * .35).limit_length(.15); h.buzz(.12, .03)
		var k := _fall; var rock := sin(k * PI * 3.0) * (1.0 - k)
		tag.global_position = _fall_from.origin.lerp(f.origin, k) + Vector3(rock * .06, 0, rock * .03)
		tag.global_basis = Basis(_fall_from.basis.orthonormalized().get_rotation_quaternion().slerp(f.basis.orthonormalized().get_rotation_quaternion(), smoothstep(0.0, .9, k))) * Basis(Vector3.BACK, rock * .7)
		return
	if _tag_hold == Vector3.ZERO: _tag_hold = at; _tag_last = at
	_tag_hold = at if _tag_mode == 2 else _tag_hold.lerp(at, 1.0 - exp(-dt * 14.0))
	# a card on a string: it swings, and your fingers can knock it
	var v := (_tag_hold - _tag_last) / maxf(dt, .001); _tag_last = _tag_hold
	var push := Vector2(-v.x, -v.z) * 1.6
	for h in p.hands:
		if h.seen:
			for i in Hand.TIPS:
				if h.shown[i].distance_to(tag.global_position) < .05: push += Vector2(randf_range(-1, 1), 1.0) * 3.0; h.buzz(.2, .03)
	_tag_v += (push - _tag_a * 46.0 - _tag_v * 2.4) * dt; _tag_a = (_tag_a + _tag_v * dt).clamp(Vector2.ONE * -.7, Vector2.ONE * .7)
	tag.global_position = _tag_hold
	# held flat above your face, hanging free at the toe
	tag.global_basis = (Basis(Vector3.RIGHT, -_tag_flip * PI + _tag_a.y * .35) * Basis(Vector3.BACK, _tag_a.x * .35 + .04)) if _tag_mode == 1 else (Basis(Vector3.BACK, _tag_a.x) * Basis(Vector3.RIGHT, .30 + _tag_a.y) * Basis(Vector3.BACK, PI * .5))
	if _lifted < 1.0: tag.global_basis = Basis(_lift_from.get_rotation_quaternion().slerp(tag.global_basis.orthonormalized().get_rotation_quaternion(), _lifted))

# ================================================================ the set

func _build() -> void:
	var we := WorldEnvironment.new(); env = Environment.new()
	env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(.075, .105, .115); env.ambient_light_energy = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_white = 3.0
	we.environment = env; add_child(we)
	you = Node3D.new(); add_child(you)
	room = Node3D.new(); add_child(room); room.visible = false
	drawer = Node3D.new(); add_child(drawer); drawer.visible = false
	_build_body(); _build_room(); _build_drawer(); _build_props()
	harlan = Person.new(); add_child(harlan); harlan.setup("head_a", Color(.62, .44, .36), Color(.17, .25, .29), true)
	harlan.position = Vector3(.60, 0, .08); harlan.rotation.y = -PI / 2
	reyes = Person.new(); add_child(reyes); reyes.setup("head_b", Color(.53, .355, .27), Color(.13, .075, .035))
	reyes.position = Vector3(-.60, 0, .16); reyes.rotation.y = PI / 2; reyes.scale = Vector3.ONE * .96
	_people(false)

func _build_body() -> void:
	var steel := Mat.baked("inside", .8)
	Build.panel(you, Vector3(0, .905, .86), Vector2(.70, 2.30), Vector3.UP, Vector3.FORWARD, steel, Rect2(0, .6, .3, .4))
	for s in [1.0, -1.0]: Build.box(you, Vector3(.355 * s, .905, .86), Vector3(.018, .035, 2.30), Mat.plain(Color(.30, .31, .30), .4, .8))
	var pl := PlaneMesh.new(); pl.size = Vector2(1.04, 2.38); pl.center_offset = Vector3(0, 0, .81); pl.subdivide_width = 68; pl.subdivide_depth = 128
	sheet = ShaderMaterial.new(); sheet.shader = load("res://episodes/cold_storage/sheet.gdshader")
	sheet.set_shader_parameter("cloth", load("res://art/sheet_a.png")); sheet.set_shader_parameter("weave", load("res://art/weave.png"))
	var m := Build.mesh(self, pl, Vector3.ZERO, sheet); m.custom_aabb = AABB(Vector3(-3, -1, -6), Vector3(6, 4, 10)); m.layers = 3
	var skin := Mat.baked("foot", 1.0)
	for s in [1.0, -1.0]:
		var f := Node3D.new(); you.add_child(f); f.position = EYE + Vector3(.105 * s, -.085, 1.70)
		var g := Build.model(f, "foot", skin); g.scale = Vector3(s, 1, 1)
		if s > 0: foot = f

func _build_room() -> void:
	var wall := Mat.baked("wall", 1.0); var ceil_m := Mat.baked("ceiling", .35)
	var W := Vector2(4.8, 2.4)
	# room is 5 m x 5.4 m; the lower 2.4 m is tile and paint, a dark strip runs above it
	Build.panel(room, Vector3(2.9, 1.2, 1.3), Vector2(5.4, 2.4), Vector3.LEFT, Vector3.UP, wall, Rect2(0, 0, 1.125, 1))
	Build.panel(room, Vector3(-2.1, 1.2, 1.3), Vector2(5.4, 2.4), Vector3.RIGHT, Vector3.UP, wall, Rect2(.3, 0, 1.125, 1))
	Build.panel(room, Vector3(.4, 1.2, 4.0), Vector2(5.0, 2.4), Vector3.FORWARD, Vector3.UP, wall, Rect2(.55, 0, 1.04, 1))
	var dark := Mat.plain(Color(.10, .115, .11), .9)
	for q in [[Vector3(2.9, 2.6, 1.3), 5.4, Vector3.LEFT], [Vector3(-2.1, 2.6, 1.3), 5.4, Vector3.RIGHT], [Vector3(.4, 2.6, 4.0), 5.0, Vector3.FORWARD], [Vector3(.4, 2.6, WALL_Z), 5.0, Vector3.BACK]]:
		Build.panel(room, q[0], Vector2(q[1], .4), q[2], Vector3.UP, dark)
	Build.panel(room, Vector3(.4, 2.8, 1.3), Vector2(5.0, 5.4), Vector3.DOWN, Vector3.FORWARD, ceil_m, Rect2(0, 0, 2.08, 2.25))
	Build.panel(room, Vector3(.4, 0, 1.3), Vector2(5.0, 5.4), Vector3.UP, Vector3.FORWARD, Mat.baked("floor", 1.0), Rect2(0, 0, 2, 2))
	# pipes and a dead strip light
	var pipe := Mat.plain(Color(.15, .17, .16), .55, .5); var rust := Mat.plain(Color(.19, .10, .055), .85, .1)
	Build.tube(room, Vector3(-2.1, 2.55, -.55), Vector3(2.9, 2.55, -.55), .055, pipe); Build.tube(room, Vector3(-2.1, 2.62, -.72), Vector3(2.9, 2.62, -.72), .032, rust)
	Build.tube(room, Vector3(1.35, 2.58, -1.35), Vector3(1.35, 2.58, 4.0), .045, pipe)
	for x in [-1.4, .5, 2.2]: Build.box(room, Vector3(x, 2.66, -.6), Vector3(.03, .28, .30), pipe)
	Build.box(room, Vector3(-1.0, 2.75, 1.6), Vector3(.22, .08, 1.25), Mat.plain(Color(.34, .35, .33), .6)); Build.box(room, Vector3(-1.0, 2.70, 1.6), Vector3(.05, .03, 1.15), Mat.plain(Color(.30, .31, .30), .3))
	# clock: ten past eleven
	var c := CylinderMesh.new(); c.top_radius = .17; c.bottom_radius = .17; c.height = .04; c.radial_segments = 36
	var ck := Build.mesh(room, c, Vector3(.45, 2.15, 3.97), Mat.plain(Color(.55, .54, .48), .5)); ck.rotation.x = -PI / 2
	var rim := TorusMesh.new(); rim.inner_radius = .16; rim.outer_radius = .185; Build.mesh(room, rim, Vector3(.45, 2.15, 3.95), Mat.plain(Color(.07, .07, .07), .4)).rotation.x = PI / 2
	for h in [[deg_to_rad(335.0), .085, .014], [deg_to_rad(60.0), .130, .009]]:
		var n := Node3D.new(); room.add_child(n); n.position = Vector3(.45, 2.15, 3.945); n.rotation.z = h[0]
		Build.box(n, Vector3(0, h[1] * .5, 0), Vector3(h[2], h[1], .003), Mat.plain(Color(.03, .03, .03), .5))
	# someone else is waiting on the next table
	var tb := Mat.plain(Color(.33, .35, .34), .35, .85)
	Build.box(room, Vector3(-1.62, .86, 1.1), Vector3(.72, .05, 2.1), tb); Build.box(room, Vector3(-1.62, .42, 1.1), Vector3(.12, .84, .5), tb)
	var other := ShaderMaterial.new(); other.shader = sheet.shader
	for k in ["cloth", "weave"]: other.set_shader_parameter(k, sheet.get_shader_parameter(k))
	other.set_shader_parameter("see_through", 0.0); other.set_shader_parameter("body", Vector3(-1.62, 1.02, .28)); other.set_shader_parameter("edge", -.29)
	var far := PackedVector3Array(); far.resize(10); far.fill(Vector3(0, -9, 0)); other.set_shader_parameter("tips", far)
	var pl := PlaneMesh.new(); pl.size = Vector2(1.0, 2.2); pl.center_offset = Vector3(0, 0, .80); pl.subdivide_width = 44; pl.subdivide_depth = 80
	Build.mesh(room, pl, Vector3.ZERO, other).custom_aabb = AABB(Vector3(-3, 0, -2), Vector3(3, 2, 5))
	for s in [1.0, -1.0]:
		var f := Build.model(room, "foot", Mat.baked("foot", 1.0)); f.position = Vector3(-1.62 + .10 * s, .935, 1.98); f.scale = Vector3(s, 1, 1)
	# trolley with instruments
	Build.box(room, Vector3(1.55, .88, .55), Vector3(.5, .02, .75), tb)
	for i in 6: Build.box(room, Vector3(1.42 + .05 * i, .896, .5 + .02 * (i % 3)), Vector3(.012, .008, .16 + .03 * (i % 2)), Mat.plain(Color(.55, .56, .56), .22, 1.0))
	for q in [Vector3(1.34, 0, .22), Vector3(1.76, 0, .22), Vector3(1.34, 0, .88), Vector3(1.76, 0, .88)]: Build.tube(room, q, q + Vector3(0, .88, 0), .012, tb)
	_build_wall_of_drawers()
	_build_lamp()
	Build.merge(room, [fronts])
	fill = OmniLight3D.new(); fill.position = Vector3(-.6, 2.3, 2.6); fill.omni_range = 7.0; fill.light_color = Color(.36, .60, .66); fill.light_energy = .55; fill.omni_attenuation = .9; fill.light_specular = .3; add_child(fill); fill.visible = false
	bounce = Build.soft_light(self, Vector3(0, 1.32, .55), Color(.94, .92, .80), 0.0, 1.9)

func _build_wall_of_drawers() -> void:
	var front := Mat.baked("door", 1.0); var steel := Mat.plain(Color(.40, .41, .39), .34, .9); var gap := Mat.plain(Color(.035, .04, .04), .9)
	var font: FontFile = load("res://art/covered_by_your_grace.ttf")
	fronts = Node3D.new(); room.add_child(fronts)
	var n := 0
	for row in 3:
		for c in 6:
			n += 1
			var at := Vector3(-1.64 + .82 * c, 1.78 - .68 * row, WALL_Z)
			if at.y < 2.2: _frame_strip(at, gap)
			if n == 9: continue
			_door_face(fronts, at, n, front, steel, font)
	Build.panel(room, Vector3(.4, 2.28, WALL_Z), Vector2(5, .32), Vector3.BACK, Vector3.UP, gap); Build.panel(room, Vector3(.4, .05, WALL_Z), Vector2(5, .14), Vector3.BACK, Vector3.UP, gap)
	door = Node3D.new(); add_child(door); door.position = Vector3(-.37, 1.10, WALL_Z); 
	var holder := Node3D.new(); door.add_child(holder); holder.position = Vector3(.37, 0, 0)
	_door_face(holder, Vector3.ZERO, 9, front, steel, font)
	Build.merge(fronts); Build.merge(holder)
	Build.panel(holder, Vector3(0, 0, -.004), Vector2(.73, .60), Vector3.FORWARD, Vector3.UP, front, Rect2(1, 0, -1, 1))

func _frame_strip(at: Vector3, m: Material) -> void:
	Build.panel(room, at + Vector3(.41, 0, -.002), Vector2(.09, .68), Vector3.BACK, Vector3.UP, m); Build.panel(room, at + Vector3(0, .34, -.002), Vector2(.82, .09), Vector3.BACK, Vector3.UP, m)
	if at.x < -1.6: Build.panel(room, at + Vector3(-.43, 0, -.002), Vector2(.13, .68), Vector3.BACK, Vector3.UP, m)

func _door_face(to: Node3D, at: Vector3, n: int, front: Material, steel: Material, font: Font) -> void:
	Build.panel(to, at + Vector3(0, 0, .035), Vector2(.73, .60), Vector3.BACK, Vector3.UP, front, Rect2(0, 0, 1, 1) if n % 2 else Rect2(1, 0, -1, 1))
	for s in [1.0, -1.0]:
		Build.panel(to, at + Vector3(.365 * s, 0, .015), Vector2(.04, .60), Vector3(s, 0, 0), Vector3.UP, steel); Build.panel(to, at + Vector3(0, .30 * s, .015), Vector2(.73, .04), Vector3(0, s, 0), Vector3.FORWARD, steel)
	Build.box(to, at + Vector3(.27, 0, .05), Vector3(.07, .15, .03), steel); Build.tube(to, at + Vector3(.27, .03, .08), at + Vector3(.14, .03, .085), .011, steel)
	for y in [.18, -.18]: Build.box(to, at + Vector3(-.33, y, .045), Vector3(.07, .06, .025), steel)
	Build.box(to, at + Vector3(-.02, .16, .037), Vector3(.11, .07, .004), Mat.plain(Color(.52, .50, .42), .6))
	var l := Label3D.new(); l.text = str(n); l.font = font; l.font_size = 110; l.pixel_size = .0006; l.modulate = Color(.05, .05, .05); l.outline_size = 0; l.shaded = true
	l.position = at + Vector3(-.02, .16, .0405); to.add_child(l)

func _build_lamp() -> void:
	var enamel := Mat.plain(Color(.34, .38, .36), .35, .2); var chrome := Mat.plain(Color(.5, .5, .48), .2, 1.0)
	var at := Vector3(.10, 2.12, .16); var aim := Vector3(.0, 1.0, .12)
	var head := Node3D.new(); room.add_child(head); head.look_at_from_position(at, aim, Vector3.FORWARD); head.rotate_object_local(Vector3.RIGHT, PI / 2); lens_at = head
	var dish := CylinderMesh.new(); dish.top_radius = .17; dish.bottom_radius = .40; dish.height = .15; dish.radial_segments = 40; dish.cap_bottom = false
	Build.mesh(head, dish, Vector3(0, .08, 0), enamel)
	var inner := Mat.plain(Color(.60, .60, .55), .22, .8); inner.cull_mode = BaseMaterial3D.CULL_FRONT; Build.mesh(head, dish, Vector3(0, .078, 0), inner)
	var ring := TorusMesh.new(); ring.inner_radius = .385; ring.outer_radius = .415; ring.rings = 40; Build.mesh(head, ring, Vector3.ZERO, chrome)
	lens = Mat.glow(Color(1, .95, .84), .16)
	for i in 7:
		var o := Vector3.ZERO if i == 6 else Vector3(cos(i * PI / 3), 0, sin(i * PI / 3)) * .245
		var d := CylinderMesh.new(); d.top_radius = .072; d.bottom_radius = .072; d.height = .02; d.radial_segments = 24
		Build.mesh(head, d, o + Vector3(0, .035, 0), lens)
		var r := TorusMesh.new(); r.inner_radius = .070; r.outer_radius = .084; Build.mesh(head, r, o + Vector3(0, .024, 0), chrome)
	halo.append(glow(room, at - Vector3(0, .05, 0), 1.9, Color(1, .92, .76), 0.0).material_override)
	Build.tube(room, at + Vector3(0, .14, 0), Vector3(.10, 2.44, .16), .028, enamel); Build.tube(room, Vector3(.10, 2.44, .16), Vector3(.75, 2.52, .60), .026, enamel); Build.tube(room, Vector3(.75, 2.50, .60), Vector3(.75, 2.8, .60), .036, enamel)
	for c in room.find_children("*", "MeshInstance3D", true, false):
		if not str(c.get_path()).contains("foot"): c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in head.get_children(): c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp = SpotLight3D.new(); add_child(lamp); lamp.look_at_from_position(at, aim, Vector3.FORWARD)
	lamp.spot_range = 4.5; lamp.spot_angle = 52; lamp.spot_angle_attenuation = 1.3; lamp.spot_attenuation = 1.1; lamp.light_color = Color(1, .925, .79); lamp.light_specular = .8
	lamp.shadow_enabled = true; lamp.shadow_bias = .06; lamp.shadow_normal_bias = 3.2; lamp.shadow_blur = 2.2; lamp.visible = false

func _build_drawer() -> void:
	var m := Mat.baked("inside", 1.15)
	var c := (IN_MIN + IN_MAX) * .5; var s := IN_MAX - IN_MIN
	# Texture x runs from the head end to the feet.
	Build.panel(drawer, Vector3(0, IN_MAX.y, c.z), Vector2(s.z, s.x), Vector3.DOWN, Vector3.RIGHT, m, Rect2(0, 0, 1, .594))
	Build.panel(drawer, Vector3(IN_MAX.x, c.y, c.z), Vector2(s.z, s.y), Vector3.LEFT, Vector3.UP, m, Rect2(1, .594, -1, .406))
	Build.panel(drawer, Vector3(IN_MIN.x, c.y, c.z), Vector2(s.z, s.y), Vector3.RIGHT, Vector3.UP, m, Rect2(0, .594, 1, .406))
	Build.panel(drawer, Vector3(0, IN_MIN.y - .012, c.z), Vector2(s.z, s.x), Vector3.UP, Vector3.LEFT, m, Rect2(0, .594, 1, .406))
	Build.panel(drawer, Vector3(0, c.y, IN_MIN.z), Vector2(s.x, s.y), Vector3.BACK, Vector3.UP, m, Rect2(.0, .60, .30, .39))
	for x in [IN_MAX.x, IN_MIN.x]: Build.box(drawer, Vector3(x - signf(x) * .012, .93, c.z), Vector3(.024, .022, s.z), Mat.plain(Color(.24, .22, .19), .5, .7))
	# caged bulb
	var at := Vector3(.20, IN_MAX.y - .045, -2.58)
	bulb_mat = Mat.glow(Color(1, .78, .42), .2)
	var b := SphereMesh.new(); b.radius = .021; b.height = .050; Build.mesh(drawer, b, at, bulb_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var wire := Mat.plain(Color(.16, .13, .10), .6, .6)
	var base := CylinderMesh.new(); base.top_radius = .045; base.bottom_radius = .040; base.height = .022; Build.mesh(drawer, base, at + Vector3(0, .036, 0), wire).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 6:
		var a := i * PI / 3; var o := Vector3(cos(a), 0, sin(a)) * .037
		for seg in [[at + o + Vector3(0, .028, 0), at + o * .95 + Vector3(0, -.014, 0)], [at + o * .95 + Vector3(0, -.014, 0), at + Vector3(0, -.040, 0)]]: Build.tube(drawer, seg[0], seg[1], .0018, wire, 6)
	bulb = OmniLight3D.new(); bulb.position = at + Vector3(-.01, -.03, 0); bulb.omni_range = 2.6; bulb.omni_attenuation = 1.15; bulb.light_color = Color(1.0, .74, .44); bulb.light_energy = 0.0; bulb.light_specular = .7
	bulb.shadow_enabled = true; bulb.shadow_caster_mask = 2; bulb.omni_shadow_mode = OmniLight3D.SHADOW_CUBE; bulb.shadow_bias = .04; bulb.shadow_normal_bias = 1.0; drawer.add_child(bulb)
	glim = Build.soft_light(drawer, Vector3(0, .99, -3.10), Color(1.0, .76, .48), 0.0, 1.25)
	bulb_halo = glow(drawer, at, .34, Color(1, .72, .36), 0.0).material_override
	Build.merge(drawer)
	marks = Scratches.new(); add_child(marks)
	# Whoever had this drawer before you.
	var r := RandomNumberGenerator.new(); r.seed = 9
	for k in 5:
		var at0 := Vector3(-.13 + .05 * k + r.randf_range(-.02, .02), IN_MAX.y, -3.02 - .045 * (k % 3))
		for f in 4:
			var q := at0 + Vector3(.019 * f, 0, -.012 * absf(f - 1.4))
			for i in 12:
				var n2 := q + Vector3(r.randf_range(-.0012, .0012) + .0015 * (k - 2), 0, .0085)
				marks.add(q, n2, Vector3.DOWN, .55 * smoothstep(3.0, 12.0, i) * float(k > 2)); q = n2
	roach = Roach.new(); roach.hands = p.hands
	var up := Vector3.DOWN; var y := IN_MAX.y - .001; var wx := IN_MAX.x - .001
	roach.path = [[Vector3(.27, y, -2.40), up, 0.0], [Vector3(.05, y, -2.62), up, 1.4], [Vector3(-.06, y, -2.90), up, .8], [Vector3(.03, y, -3.12), up, 2.4], [Vector3(-.015, y, -3.29), up, 6.5], [Vector3(.10, y, -3.38), up, .7], [Vector3(.24, y, -3.33), up, .3], [Vector3(wx, y - .01, -3.32), Vector3(-1, -1, 0).normalized(), .1], [Vector3(wx, 1.15, -3.31), Vector3.LEFT, 1.8], [Vector3(wx, .955, -3.29), Vector3.LEFT, .4], [Vector3(.30, .912, -3.28), Vector3.UP, 3.0]]
	drawer.add_child(roach)
	for part in roach.find_children("*", "MeshInstance3D", true, false): part.layers = 3

func _build_props() -> void:
	tag = Node3D.new(); add_child(tag); tag.visible = false
	for side in ["tag_a", "tag_b"]:
		var m := ShaderMaterial.new(); m.shader = load("res://episodes/cold_storage/tag.gdshader"); m.set_shader_parameter("card", load("res://art/%s.png" % side)); m.set_shader_parameter("grain", load("res://art/tag_n.png")); m.set_shader_parameter("back", 1.0 if side == "tag_b" else 0.0); _tag_mats.append(m)
		var card := PlaneMesh.new(); card.size = Vector2(.170, .085); card.subdivide_width = 14; card.subdivide_depth = 4
		var q := Build.mesh(tag, card, Vector3(0, .0005 if side == "tag_b" else 0.0, 0), m)
		if side == "tag_a": q.rotation.z = PI                             # print side down, reading left to right for someone on their back
	# its string, through the hole at the end
	var string := Mat.plain(Color(.42, .36, .27), .95); var hole := Vector3(.069, 0, 0)
	Build.tube(tag, hole, hole + Vector3(.030, .004, .008), .0008, string, 5); Build.tube(tag, hole + Vector3(.030, .004, .008), hole + Vector3(.050, -.012, .014), .0008, string, 5); Build.tube(tag, hole, hole + Vector3(.034, -.006, -.006), .0008, string, 5)
	pen_light = Node3D.new(); add_child(pen_light); pen_light.visible = false
	var steel := Mat.plain(Color(.10, .10, .11), .3, .7)
	Build.tube(pen_light, Vector3(-.055, .020, 0), Vector3(.045, -.012, 0), .0055, steel); Build.tube(pen_light, Vector3(.045, -.012, 0), Vector3(.052, -.0142, 0), .0062, Mat.plain(Color(.6, .6, .6), .2, 1.0))
	pen_spot = SpotLight3D.new(); pen_light.add_child(pen_spot); pen_spot.position = Vector3(.054, -.015, 0); pen_spot.rotation = Vector3(-PI / 2, 0, 0); pen_spot.spot_range = .8; pen_spot.spot_angle = 24; pen_spot.light_energy = 2.0; pen_spot.light_color = Color(.92, .96, 1); pen_spot.visible = false
	glow(pen_spot, Vector3.ZERO, .16, Color(.92, .96, 1), 1.5)
