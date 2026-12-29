extends Episode
## THE EYE OF THE NEEDLE. Trypanophobia, about eight minutes, sitting down.
##
## The last appointment of the day at an eye clinic. Dr. Amory is kind, tidy, very experienced, and cannot see. Nobody says so.
## The drops are made from your own blood, so first there is a bag to be filled. Somebody has to stop it when it is full. Nobody does.
## Scene frame: you sit at the origin and look along -z at the letter chart. The doctor's left hand is on your right.

const ROOM := [-1.90, 1.90, -3.30, 1.10]         # left, right, front, back: the same as in tools/build_clinic_props.py
const TALL := 2.70
const DOOR := [-1.52, -.68, 2.06]
const SKY := [-.45, .45, -1.75, -.95]
const WINDOW := [-1.10, -.20, 1.12, 1.96]        # in the right wall: from, to, sill, top
const SIT := Vector3(0, 1.22, 0)
const UP := .08                                  # the chair goes up by this much
const POST := Vector3(.62, 0, .10)               # everything that swings in, swings in from here
const REST := Vector3(0, -.115, -.030)           # from the place where your chin lies to between your eyes, turned round
const TRAY := .857
const CART := AABB(Vector3(-.300, .79, -.195), Vector3(.600, .068, .390))      # the top of the trolley
const EVENING := Color(.70, .84, .88)            # what the lamp on the ceiling gives
const HALF := .032                               # from the middle of your face to an eye
const LOW := -.28                                # someone on the stool
const HOLD := Vector3(.104, -.071, .029)         # between thumb and finger, seen from the wrist (a left hand; the right is its mirror)
const ARM := .771                                # the top of the arm of the chair, before it went up
const WRIST := Vector3(.325, .0215, -.150)       # your wrist on it: y is above the top
const VEINS := [Vector3(.004, .0132, -.060), Vector3(-.013, .0141, -.052), Vector3(-.0142, .0138, -.060)]          # on the back of a right hand. The first is not one
const PEN := [Vector3(-.33, .30, -.88), Vector3(-.28, -.93, -.22), Vector3(-.56, .50, -.66), Vector3(-.70, -.71, .05)]      # how he holds it: by its tail, hand flat, coming a little from the outside, so that his wrist stays straight; and when it stands up steeply. For a right hand
const HOOK := Vector3(-.62, 0, -.80)             # the stand for the bag, when it is your left hand
const SHELF := .965                              # two rods on the stand, for the dish
const GIVE := Vector3(-.49, .990, -.355)          # where she gives him things and he gives them back: above the arm of the chair, on the outside
const HANGER := Vector3(1.866, .955, -1.22)      # the button at the end of its cable, on the wall under the rail
const PLUG := Vector3(1.880, .560, -1.27)        # and where the cable goes into the wall
const SPARKS := [Vector2(-14, 6), Vector2(19, -5), Vector2(-27, -9), Vector2(4, 15), Vector2(28, 9), Vector2(-7, -14), Vector2(-33, 8), Vector2(13, 4), Vector2(31, -12), Vector2(-19, 16), Vector2(2, -4)]

var env: Environment
var doctor: Person
var nurse: Person
var room: Node3D
var door: Array[Node3D] = []
var chart: ShaderMaterial
var chart_light: OmniLight3D
var lamp: SpotLight3D
var lamp_glow: MeshInstance3D
var fill: OmniLight3D
var bounce: OmniLight3D
var glint: OmniLight3D                            # what your own face throws back onto the point of it
var hall: OmniLight3D
var pane: StandardMaterial3D
var chair: Node3D
var mask: Node3D
var lens: Array[Node3D] = []
var film: Array[StandardMaterial3D] = []
var rest: Node3D
var trolley: Node3D
var syringe: Node3D
var plunger: Node3D
var dregs: MeshInstance3D                       # what is left in it from this morning
var cap: Node3D
var clip: Array[Node3D] = []
var drops: Node3D
var file: Node3D
var button: Node3D
var press: Node3D
var stool: Node3D
var loupes: Node3D
var tears: ShaderMaterial
var thin: ShaderMaterial                         # the needle, when only one eye is shown it
var spark: MeshInstance3D
var spark_mat: ShaderMaterial
var glints: Array[ShaderMaterial] = []
var big: Array[ShaderMaterial] = []              # the doctor's eyes at the ends of the magnifiers
var cord: ShaderMaterial
var solid := Solid.new()
var seat: Node3D                                 # what goes up with you
const LEAST := Color(.105, .088, .074)           # on your own hands, also when he has pulled the lamp down
var strap: Node3D
var strap_mat: ShaderMaterial
var _loop: PackedVector3Array                    # how the strap lies when it is closed, and as it is now
var _bent: PackedVector3Array
var band: MeshInstance3D                        # the strip of rubber above your wrist, tied
var rubber: MeshInstance3D                       # and before: over the top of his apron, then in his fingers
var rubber_mat: ShaderMaterial
var _rub := {"taken": 0.0, "under": 0.0, "wrap": .5, "slack": 1.0, "swap": 0.0}
var strip: MeshInstance3D                        # a piece of tape, stuck to his apron until he needs it
var shelf: Node3D
var plug: Node3D                                 # the end of the line
var _joined := true                              # and whether it is on the needle
var _hung := true                                # the needle hangs on the stand
var _cover := 0.0                                # how far the cloth has been pulled over your wrist
var wings: Node3D
var stand: Node3D
var pointer: Node3D
var bag: MeshInstance3D
var bag_mat: ShaderMaterial
var line: ShaderMaterial                         # from the needle to the bag
var tape_mat: ShaderMaterial
var sheets: Array[ShaderMaterial] = []            # over your lap, and over your arm
var doctors: ShaderMaterial                      # his gown and his gloves
var sleeve: MeshInstance3D

var _now := 0.0
var _tied: Hand = null                           # the hand on the arm of the chair
var _at_arm := -1.0                              # -1 it is your left one
var _stick := {"v": 0, "deep": -.030, "yaw": 0.0, "pitch": .34, "slide": 0.0}       # the winged needle: which place, how deep, and how he turns it about
var _in_hand := false                            # he lets go of it and it stays
var _flow := 0.0                                 # how fast the bag fills. 1 is about a minute to the mark
var _level := 0.0
var _drip := 0.0
var _ran := Vector3.ZERO                         # down the back of your hand: from the first hole, from where the piece came out, and from the last
var _holes := Vector4.ZERO
var _full := 0.0                                 # your veins, with the band on
var _splash := 0.0
var _blue := 0.0
var _loops := {}
var _loose := false                              # nobody has hold of the needle and it is not in you
var _lump := 0.0                                 # what swells up where he went through
var _lost := 0.0                                 # above 0 a piece of needle is on its way up your hand
var _pull := 0.0                                 # how far the tweezers have come back out, in metres (negative is out)
var _open := .1
var _caught := false
var _dribble := 0.0                              # how far it has run on him
var _prick: ShaderMaterial
var jet: ShaderMaterial
var jet_mesh: MultiMeshInstance3D
var stub: Node3D
var tweezers: Node3D
var dish: Node3D
var _legs: Array[Node3D] = []
var apron: ShaderMaterial
var mess: MultiMeshInstance3D                    # what fell short of him
var line_mesh: MeshInstance3D
var cord_mesh: MeshInstance3D                    # from the button to the wall
var _held := {}                                  # node -> {who, left, grip, at (Callable), rel}
var _does := {}                                  # person -> "L", "R" -> what that hand is on its way to
var _pressed := false
var _press := 0.0
var _have: Hand = null                           # the hand with the button in it
var _offer := 0                                  # 1 the nurse holds it out, 2 it is yours
var _face := Transform3D.IDENTITY                # your head, a little late, and never turned so far that he could not follow
var _swing := {"mask": 1.0, "rest": 1.0}         # 1 folded away behind you, 0 in front of your face
var _rest_at := Vector3.ZERO
var _in := false                                 # your chin is on it
var _tip := Vector3(.20, -.10, -.30)             # the point, from the eye it is meant for
var _back := Vector3(.42, -.18, -.89)            # and the way it lies
const ALONG := Vector3(.30, -.10, -.95)          # nearly straight at you: you look into the end of it
var _shake := 1.0
var _side := 1.0                                 # 1 your right eye, -1 the left
var _near := false                               # he follows your face on the stool
var _far := .62
var _hangs_over := false
const OVER := .46                                # how far he bends over you: the stool stays in front of your knees
var _rolled := 0.0
var _heard := 0.0                                # the buzzer next door: he lifts his head
var _alone := false                              # nobody is there to hear it
var _dark_eye := [false, false]
var _forced := false                             # your lids are held open
var beyond: Node3D                               # the room next door
var shod: StandardMaterial3D
var bore: Bore                                   # the long one itself, near enough to look into
var fallen: MultiMeshInstance3D                  # what went past the arm of the chair, onto the floor
var _falls: MeshInstance3D                       # and what is still on its way down
var _fall := -1.0
var _speed := 0.0
var _gone := false                               # he has gone home

func run() -> void:
	Snd.trim = -6.0; _build()
	p.wants_out.connect(func(): set_process(false))
	p.place(SIT, Vector3.FORWARD, Vector3.UP); p.limits = AABB(); p.lids(1.0); p.pulse = 62.0; p.breathing = true; p.eyes_back(); Snd.muffle(20000.0)
	for h in p.hands: h.walls = _firm
	p.walls = solid.out
	await prepare()
	if from == "": await _chart()
	if from in ["", "lights"]: await _lights()
	if from in ["", "lights", "draw"]: await _draw()
	if from in ["", "lights", "draw", "snap"]: await _snapped()
	if from in ["", "lights", "draw", "snap", "burst"]: await _burst()
	if from in ["", "lights", "draw", "snap", "burst", "lens"]: await _lenses()
	if from in ["", "lights", "draw", "snap", "burst", "lens", "rest"]: await _lean_in()
	if from in ["", "lights", "draw", "snap", "burst", "lens", "rest", "clip"]: await _drops_and_clip()
	if from in ["", "lights", "draw", "snap", "burst", "lens", "rest", "clip", "needle"]: await _needle()
	if from in ["", "lights", "draw", "snap", "burst", "lens", "rest", "clip", "needle", "which"]: await _which()
	await _better()
	finished.emit()

# ================================================================ the script

func _chart() -> void:
	_stand(nurse, Vector3(.86, 0, -2.72), -.25); _stand(doctor, Vector3(-1.22, 0, -2.12), -1.45); doctor.look = Vector3(-1.9, 1.4, -2.3); nurse.look = doctor.head_at() + Vector3(-1.2, 0, 0)
	p.tween_dark(1.0, 0.0, 3.5); await wait(4.2)
	nurse.look = _face_of(doctor); await say("y1", nurse); await wait(.5)
	doctor.look = Vector3(-.35, 1.35, .3); turn(doctor, .55, 1.6); await wait(1.0)
	await say("y2", doctor); nurse.look = p.eye()
	_motor(2.6); tween(2.6, _go_up); await wait(2.9)
	walk(doctor, Vector3(-.62, 0, -1.72), .30, 1.8)
	var point := Person.grip(Vector3(.60, 1.16, -3.02), Vector3(-.8, .15, -.6), Vector3(0, -1, .3)); move_hand(nurse, false, point, 1.1); nurse.curl_r = .15; await say("y3", nurse)
	await wait(6.5)
	# The lamp behind the letters goes. Nobody says anything. He has not noticed.
	Snd.play("e_pop", Vector3(.30, 1.52, -3.2), 0.0); _chart_on(0.0); await wait(.12); _chart_on(.5); await wait(.08); _chart_on(0.0); tween(1.5, func(v): lamp.light_energy = v, lamp.light_energy, 1.1)
	nurse.look = Vector3(.30, 1.5, -3.3); _free(nurse, false); await wait(3.6)
	await say("y4", doctor); nurse.look = _face_of(doctor); await wait(1.7)
	await say("y5", nurse, 1.0); doctor.look = Vector3(.2, 1.5, -3.2); nurse.look = HANGER; walk(nurse, Vector3(1.41, 0, -1.27), PI * .5, 2.3); await wait(.8); await say("y6", doctor, 1.0); await wait(.5)
	take(button, nurse, false, Vector3(0, -.01, 0), _by_her, 1.6, Vector3(0, 0, -1), Vector3.LEFT); await wait(1.0)

func _lights() -> void:
	if from == "lights": _stage(.0); _stand(nurse, Vector3(1.41, 0, -1.27), PI * .5); _stand(doctor, Vector3(-.62, 0, -1.72), .3); p.tween_dark(1.0, 0.0, .5); _raise(); await wait(.1); take(button, nurse, false, Vector3(0, -.01, 0), _by_her, .1, Vector3.LEFT, Vector3.LEFT)
	doctor.look = Vector3(-.2, 1.2, -.2); nurse.look = p.eye()
	walk(nurse, Vector3(.42, 0, -.92), -.16, 2.7); await wait(1.85); say("y7", nurse); hold(button, nurse, false, Vector3(0, -.01, 0), Vector3(.25, -.10, 1), Vector3(1, 0, 0), func(): return Transform3D(Basis(Vector3.BACK, .25), p.eye() * Vector3(1, 0, 1) + Vector3(.26, 1.075, -.42)), .9); await wait(.5); _offer = 1; var t := 0.0
	while _offer == 1 and t < 11.0: await get_tree().process_frame; t += get_process_delta_time()
	# Whoever does not take it has it put into their hand, or beside it.
	if _offer == 1: var h := _nearest(); _have = h; _offer = 3; walk(nurse, Vector3(.10 if h.left else .49, 0, -.80 if h.left else -.72), -.35, 1.2 if h.left else .9); tween(1.0, func(v): nurse.lean = v, nurse.lean, .40); take(button, nurse, false, Vector3(0, .01, 0), func(): return _in_palm(h), 1.3); await wait(1.4); _give(h)
	drop(button); _free(nurse, false); tween(1.0, func(v): nurse.lean = v, nurse.lean, 0.0); await wait(maxf(3.6 - t, .6))
	nurse.look = Vector3(1.25, 1.3, -3.2); walk(nurse, Vector3(1.05, 0, -2.45), -.4, 2.6); Snd.play("switch", Vector3(1.2, 1.2, -3.2), 0.0)
	tween(2.2, _stage, 0.0, 1.0); await wait(2.4)
	doctor.visible = false; await wait(.6)
	for i in SPARKS.size():
		await _spark(SPARKS[i], .95 - .02 * i); await wait([1.3, .8, 1.7, 1.1, .7, 1.9, 1.0, 1.4, .8, 2.1, 1.2][i])
		if i == 7: _set_stand(); Snd.play("e_stool1", stand, -9.0); Snd.play("e_steel1", stand, -14.0)                       # and something on wheels
		if i == 6: sit(Vector3(-.02, LOW, -.86), 0.0); doctor.visible = true; doctor.look = p.eye() + Vector3(-.05, .03, .2); roll(Vector3(.01, LOW, -.74), 0.0, 1.6, -16.0)
	# Two more, side by side. These do not go out.
	await wait(.8); tween(2.0, func(v): for g in glints: g.set_shader_parameter("on", v), 0.0, .55); await wait(4.6)
	nurse.look = _face_of(doctor); Snd.play("switch", Vector3(1.2, 1.2, -3.2), 0.0); tween(1.3, _stage, 1.0, 0.0); for g in glints: g.set_shader_parameter("on", 0.0)
	await wait(1.6); await say("y8", nurse); await wait(.9)

## Your hand is strapped to the arm of the chair. He finds the vein with his fingertips, and then he does not.
func _draw() -> void:
	if from == "draw": _stage(0.0); sit(Vector3(.01, LOW, -.74), 0.0); loupes.visible = false; _stand(nurse, Vector3(1.05, 0, -2.45), -.4); p.tween_dark(1.0, 0.0, .5); _raise(); _give(_nearest()); _set_stand()
	var s := _at_arm; loupes.visible = false; var nl := s < 0.0                         # her hand on the side of the stand
	doctor.look = p.eye(); roll(_side_by(Vector3(-.05, LOW, -.98)), .15 * s, 1.6); walk(nurse, _side_by(Vector3(-.60, 0, -1.25)), .30 * -s, 2.2); nurse.look = p.eye(); await wait(1.2)
	await say("y30", nurse); await wait(.4); walk(nurse, _side_by(Vector3(-.80, 0, -.27)), PI * .5 * -s, 1.7, .38 * -s); nurse.look = _on_arm(Vector3(0, .02, -.06)); say("y31", nurse); await wait(1.4)
	var t := 0.0; _tied = p.hands[0] if s < 0.0 else p.hands[1]
	while t < 9.0 and not (_tied.seen and _tied.palm().distance_to(_on_arm(Vector3(0, .03, -.05))) < .13): t += get_process_delta_time(); await get_tree().process_frame
	await wait(maxf(.4 - t, 0.0)); await _strap_down()
	_light_on(_on_arm(Vector3(.02, 0, -.07)), 1.45, 1.6); Snd.play("strap_creak1", lamp, -6.0, "World", 1.0, .8)
	# He would rather do it himself. First the band, then his fingertips.
	roll(_side_by(Vector3(-.38, LOW, -.735)), .10 * -s, 1.7); await wait(.5); doctor.look = Vector3(-.9 * -s, 1.35, .6); say("y32", doctor); nurse.look = _face_of(doctor); await wait(1.2)
	get_tree().create_timer(2.5).timeout.connect(func(): tween(1.5, func(v): nurse.lean = v, nurse.lean, .34); take(wings, nurse, nl, Vector3(0, .002, .018), _given, 2.0, Vector3.DOWN, Vector3.DOWN))
	await _tie_band()
	var feel := s < 0.0; var stick := not feel                                       # the hand he feels with, and the one he sticks with
	for i in 3:
		move_hand(doctor, feel, _fingers(Vector3([.005, -.012, .006][i], .030, -.066)), .55); await wait(.6); Snd.play("pat%d" % i, _on_arm(Vector3(0, .02, -.05)), -9.0); _tied.buzz(.18, .03)
		# She has it ready for him. He holds out his hand, and it is put into it.
		if i == 1: _in_hand = true; _stick.deep = -.060; _hold_wings(true, 2.2)
	nurse.look = _on_arm(Vector3(0, .02, -.06)); tween(1.6, func(v): nurse.lean = v, nurse.lean, .04); await wait(1.2); _keep_still(.8)
	_poke("deep", -.012, 1.6); await wait(.9); await say("y33", doctor)
	# One. It is not a vein, and he goes right through it looking for one.
	_poke("deep", .009, .35, Tween.TRANS_QUAD); await wait(.2); _hurt(1.0); await wait(.9); say("y34", doctor)
	for q in [["yaw", .34, .9], ["deep", .014, .6], ["yaw", -.36, 1.0], ["deep", .004, .5], ["pitch", .16, .5], ["yaw", -.42, .8]]: _poke(q[0], q[1], q[2]); await wait(q[2] * .55); _hurt(.45); await wait(q[2] * .45 + .12)
	p.pulse = 94.0; say("y35", nurse); await wait(1.5); _poke("yaw", .40, .7); await wait(.7); _hurt(.5); await wait(.8); _poke("yaw", -.30, .9); await wait(.7)
	_poke("pitch", .60, .30); _poke("deep", .019, .22, Tween.TRANS_QUAD); await wait(.15); _hurt(1.0); Snd.play("e_prick", strap, -5.0, "World", 1.0, 1.35); tween(9.0, func(v): _lump = v, 0.0, 1.0, Tween.TRANS_QUAD, Tween.EASE_OUT); await wait(1.0); await say("y41", doctor)
	_poke("deep", -.024, .40); _poke("pitch", .34, .6); await wait(.3); Snd.play("e_prick", strap, -8.0); _bleed(0, .46, 12.0); _bruise(.5, 8.0); await wait(.9)
	# He lets go of it. He has to look for it with his hands: down on his knees, one hand on the arm of the chair, the other flat on the floor in small circles.
	drop(wings); _loose = true; var from_ := wings.global_transform; var down := _side_by(Vector3(-.36, .010, -.58)); var at := doctor.position
	tween(.40, func(v): wings.global_transform = Transform3D(from_.basis.rotated(Vector3.RIGHT, -2.2 * v), from_.origin.lerp(down, v) * Vector3(1, 0, 1) + Vector3(0, lerpf(from_.origin.y, down.y, v * v), 0)), 0.0, 1.0, Tween.TRANS_LINEAR); await wait(.40); Snd.play("e_pin", down, 0.0); _grime(.72); nurse.look = down; await wait(.5)
	say("y42", doctor); doctor.look = Vector3(-.9 * -s, .5, .9); _kneel(1.0, 2.0, at); move_hand(doctor, stick, _flat_on(_side_by(Vector3(-.60, .012, -.62)), stick), 2.0)
	for i in 4: move_hand(doctor, feel, _flat_on(down + _side_by([Vector3(.11, 0, .06), Vector3(-.07, 0, .07), Vector3(-.05, 0, -.06), Vector3(.02, 0, .01)][i]), feel), 2.0 if i == 0 else .46); await wait(2.05 if i == 0 else .52); Snd.play("pat%d" % (i % 3), down, -10.0)
	var sec := take(wings, doctor, feel, Vector3(0, .003, .026), func(): return Transform3D(doctor.global_basis * _tail(Vector3(.40 * s, .05, -.88), Vector3.UP), _breast(Vector3(.01 * s, .04, .37))), 2.1); await wait(sec * .40); _kneel(0.0, 2.3, at); tween(2.3, _hold_easy.bind(wings, doctor, feel, Vector3(0, .003, .026))); doctor.look = Vector3(-.9 * -s, 1.35, .6); _send(doctor, stick, func(): return _ease(doctor, stick, _breast(Vector3(.17 * s, -.16, .34))), 1.9); await wait(sec * .60 - .5)
	await wait(hold(wings, doctor, stick, Vector3(0, .005, .043), PEN[0], PEN[1], _wiping, 1.3))
	nurse.look = Vector3(-1.9, 1.3, -.6); for i in 3: Snd.play("e_wipe%d" % (i % 2), doctor, -4.0); await wait(.46)
	say("y43", doctor); await wait(.8)

## She lays your hand down and keeps hers on it, pulls the cloth over your wrist, and brings the strap over.
func _strap_down() -> void:
	var by := _at_arm > 0.0; nurse.look = _on_arm(Vector3(0, .02, -.08)); tween(1.1, func(v): nurse.lean = v, nurse.lean, .44)
	move_hand(nurse, not by, _ease(nurse, not by, _on_arm(Vector3(.016, .052, -.112))), 1.1); var hem := func() -> Vector3: return sleeve.global_transform * Vector3(.004, .062, -.118)
	_send(nurse, by, _with(nurse, by, hem), 1.15); await wait(1.1); _pin_down(); _tied.buzz(.3, .10); Snd.play("cloth0", strap, -4.0)
	tween(.75, _pull_cloth, 0.0, 1.0); await wait(.85); _send(nurse, by, _with(nurse, by, func() -> Vector3: return strap.global_transform * _bent[14]), .65); await wait(.68)
	tween(1.25, _close, 0.0, 1.0); await wait(.65); Snd.play("e_strap", strap, 3.0); await wait(.60); _tied.buzz(.6, .16); p.pulse = 78.0; Snd.play("strap_creak0", strap, -3.0); await wait(.35)
	_hands_away(nurse, 1.0); tween(1.2, func(v): nurse.lean = v, nurse.lean, .04); await wait(.3)

## The strip of rubber hangs over the top of his apron. It goes under your wrist, up on both sides, across itself, and tight.
func _tie_band() -> void:
	var s := _at_arm; var feel := s < 0.0; var stick := not feel; var by := func(x: float, y: float) -> Vector3: return _on_arm(Vector3(x, y, .052))
	_send(doctor, stick, _with(doctor, stick, _apex, doctor.global_basis * Vector3(0, -.3, -1)), .85); tween(1.7, func(v): doctor.lean = v, doctor.lean, .34); _fine(doctor, stick, 1.0, .8); await wait(.87)
	_rub.taken = 1.0; Snd.play("cloth1", doctor, -14.0); move_hand(doctor, stick, _ease(doctor, stick, by.call(.088, .050), Vector3(-s * .5, -1, 0)), .95); move_hand(doctor, feel, _ease(doctor, feel, by.call(-.088, .050), Vector3(s * .5, -1, 0)), .95); await wait(.90)
	_fine(doctor, feel, 1.0, .4); tween(.55, func(v): _rub.under = v); await wait(.56)
	for l in [stick, feel]: move_hand(doctor, l, _ease(doctor, l, by.call(.020 if l == stick else -.020, .108), Vector3(-s * .4 if l == stick else s * .4, -1, 0)), .50)
	tween(.50, func(v): _rub.wrap = v, .5, 1.0); await wait(.50); tween(.12, func(v): _rub.swap = v); await wait(.10)
	for l in [stick, feel]: move_hand(doctor, l, _ease(doctor, l, by.call(.100 if l == stick else -.100, .092), Vector3(-s * .4 if l == stick else s * .4, -1, 0)), .42)
	tween(.42, func(v): _rub.slack = v, 1.0, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN); await wait(.40); Snd.play("e_glove", strap, -8.0, "World", 1.0, 1.3); _tied.buzz(.5, .12); tween(6.0, func(v): _full = v, _full, 1.0); await wait(.12)
	for l in [stick, feel]: move_hand(doctor, l, _ease(doctor, l, by.call(.014 if l == stick else -.014, .078), Vector3(-s * .4 if l == stick else s * .4, -1, 0)), .36)
	await wait(.36); band.visible = true; rubber.visible = false; await wait(.10); _fine(doctor, feel, 0.0, .3); _fine(doctor, stick, 0.0, .3); _free(doctor, stick, .9)

## It goes in dirty, and it does not all come out.
func _snapped() -> void:
	if from == "snap": await _halfway(); _grime(.72); _lump = 1.0; _bleed(0, .46, .1); _bruise(.5, .1); _holes.x = 1.0; _hung = false; hold(wings, doctor, _at_arm > 0.0, Vector3(0, .005, .043), PEN[0], PEN[1], _wiping, .1)
	var s := _at_arm; var feel := s < 0.0; var stick := not feel; var nl := feel
	_stick = {"v": 1, "deep": -.034, "yaw": 0.0, "pitch": .34, "slide": 0.0}; _hold_wings(true, .9); _keep_still(1.0); nurse.look = _on_arm(Vector3(0, .02, -.06)); await wait(1.0); _poke("deep", -.005, .7); await wait(.9); _poke("deep", .009, .30, Tween.TRANS_QUAD); await wait(.16); _hurt(1.0); await wait(.9)
	for q in [["yaw", -.30, .8], ["deep", .015, .6], ["yaw", .34, .9], ["deep", .018, .5], ["yaw", -.22, .8]]: _poke(q[0], q[1], q[2]); await wait(q[2] * .6); _hurt(.55); await wait(q[2] * .4 + .1)
	p.pulse = 104.0; _poke("pitch", .86, .55, Tween.TRANS_QUAD); await wait(.42); Snd.play("strap_creak0", strap, -4.0); await wait(.10)
	Snd.play("e_snap", strap, 5.0, "World", 1.6); _tied.buzz(1.0, .30); _prick.set_shader_parameter("snap", .0205); _lost = .01; p.pulse = 118.0; Snd.play("breath_sharp", null, -3.0, "Body"); await wait(.35)
	# He holds it in front of his chest and feels for the end of it with a finger. It is not where it was.
	var up := func(): return doctor.global_transform * Transform3D(_tail(Vector3(.24 * s, .05, -.96), Vector3.UP), Vector3(.015 * s, 1.17, .335))
	hold(wings, doctor, stick, Vector3(0, .005, .043), PEN[0], PEN[1], up, 1.0); _poke("pitch", .34, .8); doctor.look = p.eye() + Vector3(.35 * s, .15, 0); nurse.look = _on_arm(Vector3(0, .02, -.05))
	_send(doctor, feel, _with(doctor, feel, func() -> Vector3: return (up.call() as Transform3D) * Vector3(0, .004, .018), doctor.global_basis * Vector3(s * .5, -.6, -.6)), 1.15); _fine(doctor, feel, .7, 1.0); await wait(1.2); await say("y44", doctor); await wait(.7)
	# She takes it from him, and hangs it up again.
	_fine(doctor, feel, 0.0, .3); _free(doctor, feel, 1.0); hold(wings, doctor, stick, Vector3(0, .005, .043), PEN[0], PEN[1], _given, .9); nurse.look = _given().origin; get_tree().create_timer(.35).timeout.connect(func(): var sec := take(wings, nurse, nl, Vector3(0, .002, .018), _hang, 2.1); get_tree().create_timer(sec + .05).timeout.connect(func(): drop(wings); _hung = true; _prick.set_shader_parameter("snap", 0.0); _grime(.38); _dish_over(true)))
	doctor.look = p.eye(); say("y45", doctor); tween(13.0, func(v): _lost = v, .01, 1.0, Tween.TRANS_LINEAR)
	for i in 3: await wait(1.05); _hurt(.30)
	# He finds it, by pressing until you jump.
	tween(1.0, func(v): doctor.lean = v, doctor.lean, .44)
	doctor.look = Vector3(.9 * s, 1.35, .6)
	for i in 5:
		move_hand(doctor, feel, _fingers(_lost_at() + Vector3([.020, -.016, .012, -.006, .0][i], .012, -.004)), .42); await wait(.46); Snd.play("pat%d" % (i % 3), strap, -9.0); _hurt([.25, .30, .45, .70, 1.0][i])
		if i == 2: say("y46", doctor)
	await wait(1.7)
	# Tweezers: they lie in the dish she holds for him.
	_keep_still(1.1); hold(tweezers, doctor, stick, Vector3(0, .006, .074), PEN[2], PEN[3], _tweeze, 1.7); _pull = -.030; _open = .11; await wait(1.75)
	for i in 2:
		tween(.9, func(v): _pull = v, _pull, -.004 if i == 0 else .004); await wait(1.0); _hurt(.8); await wait(.4); tween(.25, func(v): _open = v, _open, .006); await wait(.3); Snd.play("e_pick%d" % i, strap, 0.0); _hurt(1.0)
		if i == 0: tween(.18, func(v): _pull = v, _pull, -.022, Tween.TRANS_QUAD); tween(.15, func(v): _open = v, _open, .10); Snd.play("e_pick1", strap, 2.0, "World", 1.0, 1.3); await wait(1.1)
	_caught = true; stub.visible = true; say("y47", doctor); _holes.z = 1.0; _bleed(1, .92, 9.0); _bleed(0, .66, 8.0); _bruise(.85, 6.0); Snd.play("e_draw", strap, 1.0); p.pulse = 124.0
	for i in 7: tween(.34, func(v): _pull = v, _pull, .004 - .0062 * (i + 1), Tween.TRANS_QUAD); _tied.buzz(.45, .28); await wait([.62, .50, .74, .52, .66, .48, .3][i])
	tween(.5, func(v): _pull = v, _pull, -.075); _lost = 0.0; await wait(.5)
	# Into the dish with it, and the tweezers after it.
	var over := func(): return dish.global_transform * Transform3D(_tail(_dish_end() * .72 + Vector3(0, .70, 0), Vector3.UP), Vector3(0, .050, 0))
	hold(tweezers, doctor, stick, Vector3(0, .006, .074), PEN[0], PEN[1], over, .9); await wait(.95)
	_open = .10; _caught = false; var fell := dish.global_transform.affine_inverse() * stub.global_transform; tween(.09, func(v): _in_dish = fell.interpolate_with(Transform3D(Basis(Vector3.UP, .7), Vector3(.012, .0075, .004)), v), 0.0, 1.0, Tween.TRANS_QUAD, Tween.EASE_IN); Snd.play("e_steel4", dish, 2.0); await wait(.5); hold(tweezers, doctor, stick, Vector3(0, .006, .074), PEN[0], PEN[1], _tweezers_home, .5); await wait(.55); drop(tweezers); _free(doctor, stick, .9); _fine(doctor, feel, 0.0, .5); _free(doctor, feel, 1.0); _dish_over(false)

## And that is not a vein either.
func _burst() -> void:
	if from == "burst": await _halfway(); _grime(.38); _lump = 1.0; _bleed(0, .66, .1); _bleed(1, .92, .1); _bruise(.85, .1); _holes = Vector4(1, 1, 1, 0); doctor.lean = .44; nurse.lean = .04
	var s := _at_arm; var feel := s < 0.0; var stick := not feel; var nl := feel
	say("y36", doctor); while _held.has(dish): await get_tree().process_frame
	_joined = false; var sec := take(wings, nurse, nl, Vector3(0, .002, .018), _given, 1.7); tween(1.2, func(v): nurse.lean = v, nurse.lean, .32); await wait(sec - .7)      # she gives him the other one, and the line stays where it is
	_stick = {"v": 2, "deep": -.040, "yaw": .16, "pitch": .30, "slide": 0.0}; _in_hand = true; _hold_wings(true, 1.9); await wait(1.1); tween(1.6, func(v): nurse.lean = v, nurse.lean, .04); await wait(.3); _keep_still(.9); nurse.look = _on_arm(Vector3(0, .02, -.06)); await wait(.7)
	_poke("deep", -.004, .8); await wait(1.0); _poke("deep", .016, .22, Tween.TRANS_QUAD); await wait(.14); _hurt(1.0); Snd.play("e_prick", strap, -3.0, "World", 1.0, 1.25); await wait(.45)
	_spurt(true); _bleed(2, 1.0, 8.0); _bleed(0, 1.0, 16.0); _bruise(1.0, 20.0); p.pulse = 126.0; tween(2.6, _bloody, 0.0, 1.0, Tween.TRANS_LINEAR); tween(3.0, func(v): lamp.light_color = Color(1.0, .93, .82).lerp(Color(1.0, .82, .72), v)); await wait(.5); tween(.6, func(v): tears.set_shader_parameter("flecks", v), 0.0, 1.0); nurse.look = _face_of(doctor); await wait(1.0)
	say("y49", doctor); await wait(2.3); say("y48", nurse); await wait(.7)
	# She fetches the end of the line meanwhile.
	tween(1.2, func(v): nurse.lean = v, nurse.lean, .20); take(plug, nurse, nl, Vector3(0, 0, .010), func(): return wings.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0, .046)), 2.7); await wait(.6)
	move_hand(doctor, feel, _ease(doctor, feel, wings.global_transform * Vector3(-.012 * s, .010, .020), Vector3(s * .5, -1, 0)), .7); await wait(.6); jet.set_shader_parameter("weak", 1.0); await wait(1.5)
	_spurt(false); drop(plug); _joined = true; _free(nurse, nl); tween(1.2, func(v): nurse.lean = v, nurse.lean, .04); Snd.play("e_click1", strap, 0.0); p.tween_lids(1.0, 0.0, .10); await wait(.16); p.tween_lids(0.0, 1.0, .20); tween(9.0, func(v): tears.set_shader_parameter("flecks", v), .8, 0.0)
	tween(3.2, func(v): line.set_shader_parameter("fill", v), 0.0, 1.0, Tween.TRANS_LINEAR); await wait(.6); doctor.look = Vector3(1.0 * s, 1.5, .8); say("y37", doctor); tween(12.0, func(v): _dribble = v, 0.0, 1.0)
	# The tape has been sticking to his apron all the time.
	take(strip, doctor, feel, Vector3(.018 * s, 0, 0), func(): return Transform3D(Basis.IDENTITY, _on_arm(Vector3(0, .047, -.078))), 1.9, doctor.global_basis * Vector3(0, -.3, -1), Vector3.DOWN); _poke("yaw", 0.0, .7); _poke("pitch", .03, .7); await wait(2.0); Snd.play("e_tape", strap, -4.0)
	drop(strip); strip.visible = false; tape.visible = true; tween(45.0, func(v): tape_mat.set_shader_parameter("soak", v), .06, 1.0, Tween.TRANS_QUAD, Tween.EASE_OUT); move_hand(doctor, feel, _fingers(Vector3(.012, .034, -.070)), .35); await wait(.5); _hold_wings(false, .5); _hands_away(doctor, 1.0); tween(1.4, func(v): doctor.lean = v, doctor.lean, .10); await wait(1.6); _flow = 1.0; Snd.play("plop", bag, -10.0); nurse.look = bag.global_position; await wait(1.2); p.pulse = 92.0
	await say("y38", nurse); nurse.look = p.eye(); await wait(.8); doctor.look = p.eye()

## Strapped down, with him in front of it, for testing.
func _halfway() -> void:
	_stage(0.0); loupes.visible = false; _raise(); _give(p.hands[1]); _set_stand(); _tied = p.hands[0]; _tie(); _light_on(_on_arm(Vector3(.02, 0, -.07)), 1.45, .1)
	sit(Vector3(-.38, LOW, -.735), .10); doctor.lean = .38; _stand(nurse, Vector3(-.80, 0, -.27), PI * .5); nurse.look = p.eye(); p.tween_dark(1.0, 0.0, .5); await wait(.3)

func _lenses() -> void:
	if from == "lens": _bleeding(.12); _stage(0.0); sit(Vector3(.01, LOW, -.74), 0.0); _stand(nurse, Vector3(1.05, 0, -2.45), -.4); p.tween_dark(1.0, 0.0, .5); _raise(); _give(_nearest())
	nurse.look = Vector3(.90, 1.4, -3.2); walk(nurse, Vector3(.90, 0, -2.30), -.2, 4.8 if _at_arm < 0.0 else 3.2, 0.0 if from == "lens" else -1.25 if _at_arm < 0.0 else .28); get_tree().create_timer(4.0).timeout.connect(func(): nurse.look = p.eye()); _light_on(Vector3(.02, .9, -.62), 1.1, 2.0); loupes.visible = false; doctor.look = p.eye(); roll(Vector3(-.14, LOW, -1.02), .10, 1.5)
	_motor(2.2); tween(2.2, func(v): _swing.mask = v, 1.0, 0.0); await wait(2.5)
	Snd.play("e_click0", mask, 0.0); await say("y9", doctor); await wait(2.6)
	# Or with two: everything a little greener, there is a trolley, and he has your notes.
	await _flip(1, func(): hold(file, doctor, false, Vector3(.108, -.02, -.001), Vector3(0, -.50, -.87), Vector3(-1, 0, 0), func(): return doctor.global_transform * Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, .35), Vector3(-.02, 1.12, .32)), .1); trolley.visible = true; trolley.transform = Transform3D(Basis(Vector3.UP, -.12), Vector3(.66, 0, -1.16)); _lay_out(0); _stand(nurse, Vector3(.74, 0, -1.62), 0.05); nurse.look = Vector3(.66, .9, -1.1); _hands_on(nurse, Vector3(.66, .93, -1.20)))
	await say("y10", doctor); Snd.play("e_steel1", trolley, -3.0); await wait(1.5); Snd.play("e_steel3", trolley, -5.0); await wait(1.4)
	# One again. It is all laid out, and the nurse stands by the door.
	await _flip(0, func(): _lay_out(1); trolley.position = Vector3(.58, 0, -.98); _stand(nurse, Vector3(-.86, 0, -2.62), .28); nurse.look = _face_of(doctor))
	await say("y11", doctor); await wait(1.8)
	await say("y13", nurse); doctor.look = doctor.head_at() + Vector3(-.4, .1, 1.0); await say("y14", doctor); await wait(.7)
	nurse.look = p.eye(); await say("y15", nurse, 1.0); await wait(.4); await say("y16", doctor); nurse.look = p.eye(); await wait(1.3)
	# Two. He is right there. So is the long one.
	await _flip(1, func(): _lay_out(2); trolley.position = Vector3(.64, 0, -.59); drop(file); file.visible = false; sit(Vector3(.02, LOW, -.68), .12); doctor.look = Vector3(-.10, 1.22, .5); loupes.visible = true; _hands_on(doctor, Vector3(.40, .93, -.54), true); _stand(nurse, Vector3(-1.06, 0, -3.02), PI); nurse.look = Vector3(-1.1, 1.4, -5.0); _door(-1.25); hall.light_energy = 1.1)
	_feel_along(); await say("y12", doctor); await wait(.7); nurse.look = Vector3(-.51, 1.3, -3.2); await say("y40", nurse, 2.0); await wait(1.1); nurse.look = p.eye(); await say("y17", nurse, 2.0)
	walk(nurse, Vector3(-1.10, 0, -4.2), PI, 1.8); await wait(1.2); tween(1.1, _door, -1.25, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN); await wait(1.05); Snd.play("door_shut", Vector3(-1.1, 1.1, -3.3), -3.0); nurse.visible = false; _alone = true
	for i in 7: get_tree().create_timer(.5 + i * .58).timeout.connect(func(): Snd.play("step%d" % (i % 4), Vector3(-1.1 - i * .7, .1, -4.2), -9.0 - 1.6 * i))
	await wait(2.4); tween(1.4, func(v): hall.light_energy = v; pane.emission_energy_multiplier = v, .55, 0.0); await wait(1.0)
	var g := fill.light_color; _motor(2.0); tween(2.0, func(v): _swing.mask = v; fill.light_color = g.lerp(EVENING, v), 0.0, 1.0); await wait(2.1)

func _lean_in() -> void:
	if from == "rest": _bleeding(.85); _stage(0.0); _lay_out(2); trolley.visible = true; trolley.position = Vector3(.64, 0, -.59); sit(Vector3(.02, LOW, -.68), .12); nurse.visible = false; _alone = true; loupes.visible = true; p.tween_dark(1.0, 0.0, .5); _raise(); _give(_nearest()); _hands_on(doctor, Vector3(.40, .93, -.54), true)
	doctor.look = bag.global_position + Vector3(-.2, .3, 0); _free(doctor, true, 1.4); await say("y39", doctor); await wait(.5)
	roll(Vector3(.0, LOW, -.80), 0.0, 1.2); doctor.look = p.eye(); _rest_at = p.eye() + Vector3(0, 0, -.13) + REST * Vector3(1, 1, -1); _rest_at.x = clampf(_rest_at.x, -.12, .12)
	_motor(2.0); tween(2.0, func(v): _swing.rest = v, 1.0, 0.0); await wait(1.2); say("y18", doctor); await wait(1.6)
	var t := 0.0
	while t < 14.0:
		var way := _rest_at - REST * Vector3(1, 1, -1) - p.eye()
		if way.length() < .045: break
		if t > 8.0: _rest_at -= way.limit_length(.035 * get_process_delta_time() * (1.0 + (t - 8.0)))           # if you will not come to it, it comes to you
		t += get_process_delta_time(); await get_tree().process_frame
	_in = true; Snd.play("e_strap", p.cam, -2.0, "Body"); for h in p.hands: h.buzz(.3, .10)
	p.pulse = 84.0; await wait(1.0); roll(Vector3(.0, LOW, -.62), 0.0, 1.4); _near = true; _gloom(2.6); await wait(1.5)

func _drops_and_clip() -> void:
	if from == "clip": _close_up()
	doctor.look = p.eye(); hold(drops, doctor, true, Vector3(0, .050, 0), Vector3(.13, .87, .48), Vector3(-.97, 0, .26), func(): return _over(1.0), 1.7); say("y19", doctor)
	for i in 2:
		var e := 1.0 if i == 0 else -1.0
		if i == 1: _over_eye = -1.0
		await wait(2.0 if i == 0 else 1.1); Snd.play("e_drop", p.cam, -3.0, "Body"); p.tween_lids(1.0, .25, .10); await wait(.12); tween(.5, func(v): _wet(e, v), 0.0, 1.0); await wait(.2); p.tween_lids(.25, 1.0, .5); await wait(.6)
	take(drops, doctor, true, Vector3(0, .050, 0), _drops_home, 1.2); get_tree().create_timer(1.25).timeout.connect(func(): drop(drops); _free(doctor, true, 1.0); Snd.play("e_steel3", drops, -14.0))
	tween(9.0, func(v): _wet(1.0, v); _wet(-1.0, v), 1.0, .30); await wait(1.6)
	# From here on you do not blink.
	Snd.play("e_glove", doctor, -6.0); say("y20", doctor); await wait(2.2)
	var to := func(): return _over_eye_hand(true)
	move_hand(doctor, true, to.call(), 1.1); await wait(1.0); p.tween_lids(1.0, 0.0, .28); await wait(.45)
	Snd.play("e_clip", p.cam, 2.0, "Body"); clip[1].visible = true; for h in p.hands: h.buzz(.4, .06)
	await wait(.7); tween(1.3, func(v): p.lids(v), 0.0, 1.0, Tween.TRANS_BACK, Tween.EASE_OUT); _forced = true; _free(doctor, true, 1.6); await wait(3.0)
	for i in 2:                                                                                   # you try
		p.tween_lids(1.0, .80, .10); await wait(.11); Snd.play("e_clip", p.cam, -17.0, "Body", 1.0, 1.4 + .12 * i); p.tween_lids(.80, 1.0, .16); await wait(.5 + i * .5)

func _needle() -> void:
	if from == "needle": _close_up(); clip[1].visible = true; _wet(1.0, .3); _wet(-1.0, .3)
	# He finds it by counting.
	doctor.look = Vector3(-.12, 1.22, .4); say("y21", doctor); var q := trolley.global_transform
	for i in 5:
		var x: float = [-.19, -.105, -.025, .055, .150][i]
		move_hand(doctor, true, _ease(doctor, true, q * Vector3(x, TRAY + .026, .075)), .42); await wait(.44); Snd.play("e_steel%d" % (i % 5), q * Vector3(x, TRAY, 0), -9.0 if i < 4 else -4.0); await wait([.42, .40, .50, .62, .9][i])
	hold(syringe, doctor, true, Vector3(0, 0, .122), Vector3(0, .80, -.60), Vector3(.96, -.10, -.12), _aim, 1.7); _tip = Vector3(.15, .02, -.27); Snd.play("e_steel2", syringe, -4.0); await wait(1.7); _tip = Vector3(.10, .045, -.24); await say("y50", doctor); await wait(.3)
	# The cap comes off, a flick with a fingernail, a bead on the point.
	move_hand(doctor, false, _ease(doctor, false, _eye(1.0) + _face.basis * Vector3(.128, .018, -.315), Vector3(.5, -.6, -.4)), .9); await wait(1.0); Snd.play("e_flick", syringe, 0.0); _bead_later(); await wait(.35)
	take(cap, doctor, false, Vector3(0, 0, .012), func(): return syringe.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0, -.115)), 1.0, Vector3(.4, -.3, -.8)); await wait(.62); Snd.play("e_cap", syringe, -4.0); await wait(.45); hold(cap, doctor, false, Vector3(0, 0, .012), Vector3(.2, .1, 1), Vector3(.5, -1, 0), func(): return doctor.global_transform * Transform3D(Basis.IDENTITY, Vector3(-.26, .98, .10)), 1.0); get_tree().create_timer(1.05).timeout.connect(func(): drop(cap); cap.visible = false; _free(doctor, false))
	doctor.look = _eye(1.0) + Vector3(-.05, .03, .3); await say("y22", doctor); p.pulse = 104.0; p.breathing = true
	# One: past the corner of your eye, and into your cheek.
	tween(6.0, func(v): _back = v, _back, ALONG); _go(Vector3(.045, -.010, -.100), 5.5); tween(5.0, func(v): _shake = v, 1.0, 1.9); await wait(5.7); _go(Vector3(.016, -.044, -.030), 2.2); await wait(2.15)
	Snd.play("e_prick", p.cam, -9.0, "Body"); for h in p.hands: h.buzz(.7, .07)
	await wait(.5); _go(Vector3(.09, -.03, -.17), .8, Tween.TRANS_QUAD); await say("y23", doctor); await wait(.8)
	# Two: he covers the other one. Now there is only this.
	doctor.look = _eye(-1.0) + Vector3(0, 0, .3); move_hand(doctor, false, _over_eye_hand(false), 1.0); await wait(.9)
	Snd.play("e_click1", p.cam, -2.0, "Body"); tween(.45, func(v): tears.set_shader_parameter("cup", Vector2(v, 0)), 0.0, 1.0); _one_eye(1); await wait(.7); _free(doctor, false, 1.4); doctor.look = _eye(1.0) + Vector3(.06, .02, .3)
	say("y24", doctor); bore.every = 2.2; _go(Vector3(.016, -.004, -.056), 5.2); tween(5.0, func(v): _shake = v, 1.6, 2.4); p.pulse = 118.0; await wait(5.4)
	_go(Vector3(.008, -.002, -.043), 3.6); await wait(4.4); _go(Vector3(.034, .012, -.066), 1.2); await wait(1.3); _go(Vector3(.012, -.014, -.036), 1.6); await wait(2.0)
	_go(Vector3(.05, -.01, -.13), 1.1, Tween.TRANS_QUAD); doctor.look = doctor.head_at() + Vector3(-.5, .1, 1.0); await wait(2.6)
	# Three.
	doctor.look = _eye(1.0) + Vector3(.0, .0, .3); _shake = 1.5; _go(Vector3(.006, -.002, -.032), 4.2); await wait(3.4); await say("y25", doctor); await _in_it_goes(1)

func _which() -> void:
	if from == "which": _close_up(); clip[1].visible = true; _one_eye(1); tears.set_shader_parameter("cup", Vector2(1, 0)); _dark_eye[1] = true; p.lose_eye(1, .05); hold(syringe, doctor, true, Vector3(0, 0, .122), Vector3(0, .80, -.60), Vector3(.96, -.10, -.12), _aim, .1); cap.visible = false
	# Nothing to see at all. A stool, paper.
	drop(syringe); syringe.visible = false; _free(doctor, true, .6); await wait(1.4); await say("y26", doctor); await wait(1.2)
	_near = false; roll(Vector3(-.03, LOW, -.80), 0.0, 1.4); Snd.play("paper", doctor, 0.0); _far = .80; await wait(1.6)
	file.visible = true; hold(file, doctor, false, Vector3(.012, -.148, -.001), Vector3(-.43, .87, -.25), Vector3(-.21, .17, .96), func(): return doctor._head.global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(.004, -.02, .205)), .1); doctor.look = doctor.head_at() + Vector3(0, -.10, 1.0)
	Snd.play("e_click2", p.cam, -2.0, "Body"); tween(.6, func(v): tears.set_shader_parameter("cup", Vector2(v, 0)), 1.0, 0.0); _side = -1.0; await wait(2.2)
	# He reads it with his nose.
	tween(4.0, func(v): _scan = v, 0.0, 1.0); var f: Dictionary = _held[file]; f.at = func(): return doctor._head.global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(lerpf(-.05, .05, _scan), -.02 + .03 * _scan, .168)); await wait(1.6)
	await say("y27", doctor); await wait(.5); _turn_file(); await wait(3.2)
	doctor.look = p.eye(); await say("y28", doctor); await wait(.6)
	# He puts it away under the stool, behind your knees.
	take(file, doctor, false, Vector3(.012, -.148, -.001), func(): return doctor.global_transform * Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 1.2), Vector3(-.20, .80, .16)), 1.5); tween(1.3, func(v): doctor.lean = v, .10, .34); await wait(1.55); drop(file); file.visible = false; tween(1.4, func(v): doctor.lean = v, .34, .10); await _this_morning(); _motor(1.6); p.pulse = 126.0
	# The other hand, from the other side. It does not stop this time.
	p.tween_lids(1.0, 0.0, .3); await wait(.5); Snd.play("e_clip", p.cam, 2.0, "Body"); clip[0].visible = true; await wait(.5); tween(1.0, func(v): p.lids(v), 0.0, 1.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	_near = true; _far = .62; syringe.visible = true; plunger.position = Vector3.ZERO; bore.on = true; bore.every = 1.8; _tip = Vector3(.17, .0, -.27); _shake = 2.2; hold(syringe, doctor, false, Vector3(0, 0, .122), Vector3(0, .80, -.60), Vector3(-.96, -.10, -.12), _aim, .1); _one_eye(0); doctor.look = _eye(-1.0) + Vector3(0, 0, .3); await wait(1.4)
	_go(Vector3(.012, -.004, -.046), 5.0); await wait(5.2); Snd.play("breath_sharp", p.cam, -4.0, "Body"); await wait(.7); _go(Vector3(.004, 0, -.030), 1.6); await wait(1.4); await _in_it_goes(0)

## Somebody presses a button, and it is not you.
func _this_morning() -> void:
	_free(doctor, false, .7); beyond.toward = p.eye(); await wait(1.0); _ring(1.1); await wait(1.0); doctor.look = Vector3(1.9, 1.5, -.7); p.pulse = 104.0; await wait(.7); _ring(.4); await wait(.65); _ring(2.6); tween(.5, func(v): beyond.lit = v, 0.0, 1.0, Tween.TRANS_BOUNCE, Tween.EASE_OUT); await wait(1.9)
	await say("y51", doctor); await wait(3.4)
	doctor.look = p.eye(); _near = true; _far = .56; tween(3.0, func(v): beyond.lit = v, 1.0, .55); await wait(.8)
	var up := func(l: bool) -> Transform3D: return Person.grip(doctor._head.global_transform * Vector3(.146 if l else -.146, -.095, .165), doctor._head.global_basis * Vector3(-.06 if l else .06, .84, -.46), doctor._head.global_basis * Vector3(-1.0 if l else 1.0, 0, .1))
	for l in [true, false]: move_hand(doctor, l, up.call(l), 1.0)
	await wait(1.05); Snd.play("e_click2", doctor._head, 0.0); tween(.8, _lift); for l in [true, false]: var a: Transform3D = up.call(l); a.origin += Vector3(0, .055, -.02); move_hand(doctor, l, a, .8)
	await wait(1.0); _hands_away(doctor, 1.2); p.pulse = 112.0; await wait(1.3); await say("y52", doctor); await wait(.7); _far = .47; await say("y53", doctor); await wait(.8)
	beyond.press(.5); Snd.play("e_buzz", Vector3(2.6, 1.5, -.9), -12.0); await wait(.5); await say("y54", doctor); await wait(1.2); tween(.25, func(v): beyond.lit = v, .55, 0.0); Snd.play("switch", Vector3(2.0, 1.5, -.7), -4.0)
	tween(.5, _lift, 1.0, 0.0); Snd.play("e_click0", doctor._head, 0.0); await wait(.6); await say("y55", doctor); await wait(.3); _near = false
func _ring(sec: float) -> void: beyond.press(sec); var v = Snd.play("e_buzz", Vector3(2.6, 1.5, -.9), -3.0); for i in int(sec / .16): get_tree().create_timer(.15 * (i + 1)).timeout.connect(func(): Snd.play("e_buzz", Vector3(2.6, 1.5, -.9), -3.0)); v = v
## The magnifiers go up on his forehead.
func _lift(v: float) -> void: var h := Vector3(0, .052, .080); loupes.transform = Transform3D(Basis.IDENTITY, h) * Transform3D(Basis(Vector3.RIGHT, -1.25 * v), Vector3(0, .030 * v, .004 * v)) * Transform3D(Basis.IDENTITY, -h)

## Both of them done. He asks whether you can see a light, and goes on asking.
func _better() -> void:
	if from == "better": _close_up(); _side = -1.0; p.lose_eye(1, .05); _dark_eye[1] = true; clip[0].visible = true; _forced = true; p.pulse = 126.0; tween(1.0, func(v): _milk(0, v), 0.0, 1.0)
	_seen = 1.0; drop(syringe); syringe.visible = false; _free(doctor, false, .8); tween(9.0, func(v): p.pulse = v, 126.0, 92.0)
	_night(.34, 5.0); await wait(1.6); Snd.play("e_clip", p.cam, 0.0, "Body"); clip[0].visible = false; _forced = false; p.lids(1.0); await wait(1.4)
	await say("y58", doctor); await wait(.5)
	# A pocket torch. You can tell that it is there.
	Snd.play("e_click2", p.cam, -2.0, "Body"); _shine(Vector4(-.42, .10, .42, 0.0), Vector4(-.42, .10, .42, .95), .15); await wait(.7); _shine(Vector4(-.42, .10, .42, .95), Vector4(.40, .02, .40, .70), 3.2); _night(.62, 3.4); say("y59", doctor); await wait(3.6)
	_shine(Vector4(.40, .02, .40, .70), Vector4(.40, .02, .40, 0.0), .10); Snd.play("e_click1", p.cam, -4.0, "Body"); _night(.80, 2.4); await wait(2.8)
	# And then that it was there a moment ago. He is still holding it up.
	Snd.play("e_click2", p.cam, -2.0, "Body"); _shine(Vector4(.0, .0, .34, 0.0), Vector4(.0, .0, .34, .42), .15); await wait(.6); _shine(Vector4(.0, .0, .34, .42), Vector4(.0, -.02, .24, 0.0), 4.4); _night(1.0, 4.6); p.pulse = 108.0; await wait(1.5); await say("y60", doctor); await wait(3.6)
	p.lose_eye(0, .4); _dark_eye[0] = true; await say("y61", doctor); await wait(1.3); await say("y62", doctor); await wait(.8); Snd.play("e_click1", p.cam, -4.0, "Body"); await wait(1.0)
	# He gets up, takes off his gloves, and feels his way along the wall.
	_near = false; room.visible = false; Snd.play("e_stool0", Vector3(0, .3, -.8), 0.0); await wait(1.2); for i in 2: Snd.play("e_glove", Vector3(-.2, 1.1, -1.1), 0.0, "World", 1.0, 1.0 - .08 * i); await wait(.8)
	for i in 6:
		var at := Vector3(-.1, .1, -1.2).lerp(Vector3(-1.05, .1, -2.85), i / 5.0); Snd.play("step%d" % (i % 4), at, -3.0); await wait(.36); if i > 1: Snd.play("pat%d" % (i % 3), at + Vector3(-.35, 1.2, -.2), -8.0)
		await wait(.36)
	await wait(.5); await say("y63", Vector3(-1.05, 1.6, -2.85), 10.0); await wait(.7); Snd.play("switch", Vector3(-1.45, 1.2, -3.2), 3.0); await wait(1.0)
	Snd.play("door_shut", Vector3(-1.1, 1.1, -3.3), 1.0); for i in 7: get_tree().create_timer(.7 + i * .70).timeout.connect(func(): Snd.play("step%d" % (i % 4), Vector3(-1.1 - i * .8, .1, -4.2), -5.0 - 1.8 * i))
	# Only the clock now, and the bag that somebody has to stop when it is full. And whoever is next door.
	_gone = true; tween(26.0, func(v): p.pulse = v, p.pulse, 42.0); for i in 14: get_tree().create_timer(1.0 + i * 1.75).timeout.connect(func(): Snd.play("e_drip%d" % (i % 3), Vector3(HOOK.x * -_at_arm, .02, HOOK.z), -1.0))
	await wait(6.5); _ring(.35); await wait(.8); _ring(.35); await wait(4.6); _ring(.35); await wait(.7); _ring(1.6); await wait(5.4)
	for k in _loops: Snd.fade(_loops[k], -60.0, 3.0, true)
	p.breathing = false; await wait(2.4); p.pulse = 0.0; set_process(false); await wait(2.6); p.eyes_back()
var _dusk := 0.0
var _seen := 0.0                                 # how much of him still gets through
func _night(to: float, sec: float) -> void: tween(sec, func(v): _dusk = maxf(_dusk, v); tears.set_shader_parameter("night", _dusk), _dusk, to)
func _shine(a: Vector4, b: Vector4, sec: float) -> void: tween(sec, func(k): tears.set_shader_parameter("glow", a.lerp(b, k)))

var _scan := 0.0
var _over_eye := 1.0

func _in_it_goes(i: int) -> void:
	bore.on = false
	_go(Vector3(0, 0, .004), .55, Tween.TRANS_QUAD); await wait(.42); Snd.play("e_prick", null, 3.0, "Body"); for h in p.hands: h.buzz(1.0, .18)
	_shake = .5; await wait(.8); Snd.play("e_fill", null, 0.0, "Body"); tween(1.9, func(v): plunger.position.z = v, 0.0, -.034)
	tween(4.2, func(v): _milk(i, v), 0.0, 1.0); for h in p.hands: h.buzz(.35, 1.6)
	if i == 0: await wait(3.8); return                                                             # that one takes its time
	await wait(3.4); p.lose_eye(i, 3.2); _dark_eye[i] = true; await wait(3.4); clip[i].visible = false

# ================================================================ small things

func say(id: String, who, vol := 3.0) -> void:
	Snd.play(id, who._head if who is Person else who, vol + (8.0 if who is Person and who == nurse else 2.0) - Snd.trim); await wait(maxf(Snd.length(id) - .25, .4))
func _face_of(who: Person) -> Vector3: return who.head_at() + Vector3(0, .02, 0)
func _wet(e: float, v: float) -> void: var w: Vector2 = tears.get_shader_parameter("wet"); w[1 if e > 0.0 else 0] = v; tears.set_shader_parameter("wet", w)
func _milk(i: int, v: float) -> void: var w: Vector2 = tears.get_shader_parameter("milk"); w[i] = v; tears.set_shader_parameter("milk", w)
func _go_up(v: float) -> void: var by := UP * v - seat.position.y; seat.position.y += by; p.slide_by(Vector3(0, by, 0))
func _raise() -> void: _go_up(1.0)
func _motor(sec: float) -> void: var v = Snd.play("e_motor_loop", Vector3(0, .4, .1), -5.0); v.gain = -40.0; Snd.fade(v, 0.0, .15); get_tree().create_timer(sec - .15).timeout.connect(func(): Snd.fade(v, -50.0, .25, true))
func _chart_on(v: float) -> void: chart.set_shader_parameter("on", v); chart_light.light_energy = 1.25 * v
func _go(to: Vector3, sec: float, how := Tween.TRANS_SINE) -> void:
	if _going and _going.is_valid(): _going.kill()
	_going = tween(sec, func(v): _tip = v, _tip, to, how)
var _going: Tween

## He pulls the lamp right down over the two of you, and the rest of the room is not there any more.
func _gloom(sec: float) -> void:
	var a := [lamp.light_energy, bounce.light_energy, fill.light_energy, env.ambient_light_energy, pane.emission_energy_multiplier, hall.light_energy]; var b := [.62, .34, .020, .12, .05, 0.0]
	tween(sec, func(v): lamp.light_energy = lerpf(a[0], b[0], v); bounce.light_energy = lerpf(a[1], b[1], v); fill.light_energy = lerpf(a[2], b[2], v); env.ambient_light_energy = lerpf(a[3], b[3], v); pane.emission_energy_multiplier = lerpf(a[4], b[4], v); hall.light_energy = lerpf(a[5], b[5], v); tears.set_shader_parameter("lit", lerpf(1.0, .16, v)))
## How far the room has been darkened for the little lights.
func _stage(v: float) -> void:
	lamp.light_energy = lerpf(1.1, 0.0, minf(v * 1.3, 1.0)); lamp_glow.visible = v < .7; fill.light_energy = lerpf(.34, .010, v); env.ambient_light_energy = lerpf(.62, .04, v); pane.emission_energy_multiplier = lerpf(.55, .04, v); hall.light_energy = 0.0
	if from != "": _chart_on(0.0)

func _spark(at: Vector2, on: float) -> void:
	var d := Basis(Vector3.UP, -deg_to_rad(at.x)) * Basis(Vector3.RIGHT, deg_to_rad(at.y)) * Vector3.FORWARD; spark.position = SIT + Vector3(0, UP, 0) + d * 1.6; spark.visible = true
	await tween(.22, func(v): spark_mat.set_shader_parameter("on", v), 0.0, on).finished; await wait(.42); await tween(.30, func(v): spark_mat.set_shader_parameter("on", v), on, 0.0).finished; spark.visible = false

## A lens goes past the hole, and behind it the room has changed.
func _flip(to: int, change: Callable) -> void:
	Snd.play("e_click%d" % (randi() % 3), mask, 1.0); tween(.30, func(v): for l in lens: l.rotation.z = v, 0.0, TAU); await wait(.05); p.tween_dark(0.0, 1.0, .06); await wait(.09); change.call()
	for m in film: m.albedo_color = Color(.52, .66, .42, .20) if to == 1 else Color(1.0, .86, .62, .07)
	fill.light_color = Color(.70, .86, .62) if to == 1 else Color(.78, .88, .95); await wait(.10); p.tween_dark(1.0, 0.0, .10); await wait(.2)

func _lay_out(n: int) -> void: syringe.visible = n == 2; cap.visible = n == 2; cloth.visible = n == 0; drops.visible = n == 2
func _put_back() -> void: if drops.visible and not _held.has(drops): drops.global_transform = _drops_home()
func _drops_home() -> Transform3D: return trolley.global_transform * Transform3D(Basis.IDENTITY, Vector3(-.150, TRAY + .002, .165))
func _door(v: float) -> void: for d in door: d.rotation.y = v
func _bead_later() -> void: await wait(1.2); tween(1.1, bore.fill, 0.0, 1.0); await wait(.7); bore.on = true
var _only := -1
func _one_eye(i: int) -> void: _only = i; thin.set_shader_parameter("only", _for_whom(i)); bore.only(_for_whom(i))
## Without a headset there is only one picture, and it is the left one: whatever is for the eye you look through is for that picture.
func _for_whom(i: int) -> int: return i if p.xr or p.cam.h_offset <= 0.0 else 1 - i if i >= 0 else -1
func _turn_file() -> void:
	var a: Transform3D = file.global_transform; var b := Transform3D(Basis(Vector3.RIGHT, .22), _eye(-1.0) + Vector3(.01, -.02, -.45)); Snd.play("paper", file, -4.0); hold(file, doctor, false, Vector3(.012, -.148, -.001), Vector3(.25, .97, .07), Vector3(.62, -.21, .75), func(): return b, 1.4)
	doctor.look = p.eye() + Vector3(.1, .03, .3)

func _eye(side: float) -> Vector3: return p.cam.global_transform * Vector3(HALF * side, 0, 0)
## Where the point is, and how it lies. It gets there in the end, wherever you look.
func _aim() -> Transform3D:
	var t := _now; var j := Vector3(sin(t * 37.0) + .6 * sin(t * 53.0 + 1.0), sin(t * 41.0 + 2.0) + .5 * sin(t * 61.0), .4 * sin(t * 33.0 + 1.0)) * .00055 + Vector3(sin(t * 1.7) + .5 * sin(t * 3.1 + 1.0), sin(t * 2.1 + 2.0) + .4 * sin(t * 4.3), .5 * sin(t * 1.3)) * .0018
	var o := (_tip + j * _shake * smoothstep(.002, .03, _tip.length())) * Vector3(_side, 1, 1); var z := (_face.basis * (_back * Vector3(_side, 1, 1))).normalized(); var x := _face.basis.y.cross(z).normalized()
	return Transform3D(Basis(x, z.cross(x), z), _eye(_side) + _face.basis * o)
## A hand that comes up to one of your eyes from below, with a straight wrist.
func _over_eye_hand(left: bool) -> Transform3D: var s := 1.0 if left else -1.0; return _in_view(left, _eye(s) + _face.basis * Vector3(0, -.015, -.045), Vector3(.10 * s, .74, .67), Vector3(-.94 * s, -.24, .24))
func _in_view(left: bool, at: Vector3, fingers: Vector3, palm: Vector3) -> Transform3D: var g := Person.grip(at, _face.basis * fingers, _face.basis * palm); g.origin -= g.basis * (HOLD * Vector3(1, 1, 1 if left else -1)); return g
func _over(_s: float) -> Transform3D: return Transform3D(Basis(_face.basis.x.normalized(), Vector3.UP, Vector3.BACK), _eye(_over_eye) + _face.basis * Vector3(0, .055, -.075))

func _nearest() -> Hand:
	for h in p.hands: if h.seen and not h.left: return h
	for h in p.hands: if h.seen: return h
	return p.hands[1]
func _give(h: Hand) -> void:
	if button.visible and _offer > 0: _was_at = button.global_transform; tween(.35, func(v): _glide = v, 0.0, 1.0)
	else: _glide = 1.0
	_offer = 2; _have = h; _let = false; _gripped = 0.0; button.visible = true; h.clasp = Hand.closed(1.02, 1.55, .85, [Vector3(-.024, -.014, -.028), Vector3(-.044, -.022, -.050), Vector3(-.066, -.030, -.066), Vector3(-.070, -.036, -.086)]); h.buzz(.4, .05); Snd.play("cuff0", button, -6.0)

## A person on the floor, or on the stool.
func _stand(who: Person, at: Vector3, yaw: float) -> void:
	if who == nurse: _faces = yaw
	who.position = at; who.rotation.y = yaw; who.rest_later = true; who.busy = {"L": false, "R": false}; _does[who] = {}; who.fresh(); who.visible = true
func sit(at: Vector3, yaw: float) -> void: _stand(doctor, at, yaw); doctor.lean = .10; doctor.rest_later = false; _free(doctor, true, .1); _free(doctor, false, .1)
func turn(who: Person, yaw: float, sec: float) -> void: var a := who.rotation.y; tween(sec, func(k): who.rotation.y = lerp_angle(a, yaw, k))
func roll(to: Vector3, yaw: float, sec: float, vol := -4.0) -> void:
	var a := doctor.position; var b := doctor.rotation.y; Snd.play("e_stool%d" % (randi() % 2), doctor.position + Vector3(0, .35, 0), vol); tween(sec, func(k): doctor.position = a.lerp(to, k); doctor.rotation.y = lerp_angle(b, yaw, k))
	for left in [true, false]: if not _has(doctor, left): _free(doctor, left, sec)
func walk(who: Person, to: Vector3, yaw: float, sec: float, round_by := 0.0) -> void:
	who.rest_later = true; if who == nurse: _faces = yaw
	tween(sec, who.stroll(to, yaw, round_by), 0.0, 1.0, Tween.TRANS_LINEAR); for left in [true, false]: if not _has(who, left): _free(who, left)
func _has(who: Person, left: bool) -> bool: return _held.values().any(func(q): return q.who == who and q.left == left)
## Down on his knees beside the stool, and up again. at is where he sits.
var _down := 0.0
func _kneel(to: float, sec: float, at: Vector3) -> void: var a := _down; tween(sec, func(v): _down = lerpf(a, to, v); doctor.lean = lerpf(.38, .86, _down); doctor.position = at + Vector3(0, -.46, -.21) * _down)
## Where the hands of somebody who sits are when they have nothing to do: at the ends of the thighs, and never on your lap.
func _at_side(who: Person, left: bool) -> Transform3D:
	var g := who.global_transform; var s := 1.0 if left else -1.0; var beside := smoothstep(.06, .34, absf(g.origin.x)); var out := beside * float(s == signf(g.origin.x)); var at := g * Vector3(.280 * s, 1.055, .215).lerp(Vector3(.272 * s, .965, .075), out); var over := smoothstep(-.76, -.62, at.z) * float(absf(g.origin.x) < .6)
	at.x = lerpf(at.x, lerpf(maxf(at.x * s, .29) * s, .29 * signf(g.origin.x), beside * float(s != signf(g.origin.x))), over); at.z = lerpf(at.z, maxf(minf(at.z, -.50), g.origin.z + .13), over); at.y += .11 * sin(PI * beside) * over * float(s != signf(g.origin.x))      # when he moves over to one side, that hand comes along over your knees
	var f := who.easy(left, at, Vector3.DOWN, Vector3.ZERO).basis.x; f.y = maxf(f.y, -.40 * Vector2(f.x, f.z).length())                                   # and the other one, with nothing under it, hangs
	return Person.grip(at, f.normalized().lerp(g.basis * Vector3(-.04 * s, -.92, .36), out), g.basis * Vector3(-.15 * s, -1, 0).lerp(Vector3(-s, -.10, -.20), out))
func _hands_on(who: Person, at: Vector3, only_left := false) -> void:
	who.fresh(); move_hand(who, true, _ease(who, true, at + Vector3(.06, -.02, .03)), .1); if not only_left: move_hand(who, false, _ease(who, false, at + Vector3(-.09, -.03, .04)), .1)
func _hands_away(who: Person, sec: float) -> void: for left in [true, false]: _free(who, left, sec)
func _feel_along() -> void:
	for i in 4: get_tree().create_timer(.3 + i * .75).timeout.connect(func(): move_hand(doctor, true, _ease(doctor, true, Vector3(.46 + .05 * i, .885, -.52 - .006 * i)), .6); Snd.play("e_steel%d" % i, trolley, -13.0))

## A hand sets off for somewhere. to() may move in the meantime: it gets there all the same, and stays with it. The way there does not stop dead and start again if it was moving already.
func _send(who: Person, left: bool, to: Callable, sec: float, then := Callable(), after := 0.0) -> void:
	var k := "L" if left else "R"; var a := who.hand_l if left else who.hand_r; var b := (to.call() as Transform3D).orthonormalized(); who.busy[k] = true
	if sec <= .1:
		_does[who][k] = {"to": to}; _put(who, left, b); if then.is_valid(): then.call()
		return
	_does[who][k] = {"to": to, "go": who.way(a, b, who.going[k] * sec if after <= 0.0 else Vector3.ZERO), "a": who.global_transform.affine_inverse() * a, "a0": a, "b0": b, "t": -after / sec, "sec": sec, "then": then}
	var qa := a.basis.orthonormalized().get_rotation_quaternion(); var qb := b.basis.get_rotation_quaternion(); _does[who][k].qa = qa; _does[who][k].qb = qb if qa.dot(qb) >= 0.0 else -qb
## The same turn, told from the side it was told from a moment ago.
func _same(q: Quaternion, was: Quaternion) -> Quaternion: return q if q.dot(was) >= 0.0 else -q
func _put(who: Person, left: bool, g: Transform3D) -> void:
	if left: who.hand_l = g
	else: who.hand_r = g
func move_hand(who: Person, left: bool, to: Transform3D, sec: float) -> void: _send(who, left, func(): return to, sec)
## Nothing to do for this one: it hangs, or it lies where hands lie when somebody sits.
func _free(who: Person, left: bool, sec := 1.0) -> void:
	if not who.rest_later: _send(who, left, func(): return _at_side(who, left), sec); return
	_does[who].erase("L" if left else "R"); who.busy["L" if left else "R"] = false
func _fine(who: Person, left: bool, to: float, sec: float) -> void: tween(sec, func(v): who.set("fine_l" if left else "fine_r", v), who.fine_l if left else who.fine_r, to)
func _ease(who: Person, left: bool, at: Vector3, palm := Vector3.DOWN) -> Transform3D: return who.easy(left, at, palm, HOLD)
## The same for a place that moves: the hand keeps the way it lies.
func _with(who: Person, left: bool, at: Callable, palm := Vector3.DOWN) -> Callable: var o: Vector3 = at.call(); var g := _ease(who, left, o, palm); return func() -> Transform3D: return Transform3D(g.basis, g.origin + (at.call() as Vector3) - o)

## How a wrist sits on a thing: which point of it is between thumb and finger, which way the fingers go, where the palm is. All in the thing's own frame.
func _grip(left: bool, at: Vector3, fingers: Vector3, palm: Vector3) -> Transform3D:
	var g := Person.grip(Vector3.ZERO, fingers, palm); g.origin = at - g.basis * (HOLD * Vector3(1, 1, 1 if left else -1)); return g
## Somebody picks a thing up, and it goes where at() says. The hand goes to the thing first, and then the thing goes with the hand. Says how long that takes: nobody is quicker than they can be.
func hold(n: Node3D, who: Person, left: bool, at: Vector3, fingers: Vector3, palm: Vector3, to: Callable, sec: float) -> float:
	if left and n == tweezers: fingers.x *= -1.0; palm.x *= -1.0
	var g := _pen(left) if n == wings else _grip(left, at, fingers, palm); var known := n in [wings, tweezers, syringe, file, drops, dish]                # these have been tried out until wrist, elbow and shoulder were at ease
	return _fetch_it(n, who, left, g if n == tweezers or n == wings else n.global_transform.orthonormalized().affine_inverse() * _from_there(who, left, n.global_transform.orthonormalized() * at, Vector3.DOWN), g if known else _easier(who, left, (to.call() as Transform3D).orthonormalized(), g, at), to, sec)
## How a thing is held is one half how it should look and the other how that wrist can bend.
func _easier(who: Person, left: bool, on: Transform3D, g: Transform3D, at: Vector3) -> Transform3D:
	var a := on.basis * g.basis; var b := _ease(who, left, on * at, -a.y).basis; var q := on.basis.inverse() * Basis(a.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), .62 + .38 * smoothstep(1.0, 1.6, a.get_rotation_quaternion().angle_to(b.get_rotation_quaternion())))); return Transform3D(q, at - q * (HOLD * Vector3(1, 1, 1 if left else -1)))
## The same, but it is taken the way it lies best in the hand, and turns between the fingers until it lies well where it has to go.
func take(n: Node3D, who: Person, left: bool, at: Vector3, to: Callable, sec: float, palm := Vector3.DOWN, palm_there := Vector3.DOWN) -> float:
	var a := n.global_transform.orthonormalized(); var lies := func() -> Transform3D: var b := (to.call() as Transform3D).orthonormalized(); return b.affine_inverse() * _from_there(who, left, b * at, palm_there)
	return _fetch_it(n, who, left, a.affine_inverse() * _from_there(who, left, a * at, palm), lies.call(), to, sec, lies)
## What is beside or behind her she does not reach for over her shoulder: beside your chair she turns to it, half the way, and back to you with it.
var _faces := 0.0
func _turned_to(at: Vector3) -> float: var d := at - nurse.position; var off := wrapf(atan2(d.x, d.z) - _faces, -PI, PI); return _faces + (clampf(off * .60, -.85, .85) if absf(off) > .5 else 0.0)
func _turn_to(at: Vector3, sec: float) -> void: if _tied != null: turn(nurse, _turned_to(at), sec)
## How she will take hold of it once she has turned.
func _from_there(who: Person, left: bool, at: Vector3, palm: Vector3) -> Transform3D:
	if who != nurse or _tied == null: return _ease(who, left, at, palm)
	var was := nurse.rotation.y; nurse.rotation.y = _turned_to(at); var g := _ease(who, left, at, palm); nurse.rotation.y = was; return g
## Nobody is quicker than this with a hand, for the distance and for how far it has to turn on the way.
func _takes(a: Transform3D, b: Transform3D) -> float: return .42 + .80 * a.origin.distance_to(b.origin) + .22 * maxf(absf((a.basis.orthonormalized().inverse() * b.basis.orthonormalized()).get_rotation_quaternion().get_angle()) - 1.0, 0.0)
func _fetch_it(n: Node3D, who: Person, left: bool, first: Transform3D, last: Transform3D, to: Callable, sec: float, again := Callable()) -> float:
	n.visible = true; var had = _held.get(n); var e := {"who": who, "left": left, "grip": last, "at": to, "rel": last.affine_inverse()}; var there := func() -> Transform3D: return (e.at.call() as Transform3D).orthonormalized() * (e.grip as Transform3D)
	if had != null and had.who == who and had.left == left: e.rel = _hand_of(e).affine_inverse() * n.global_transform.orthonormalized(); _held[n] = e; _send(who, left, there, sec); return sec
	if sec <= .1:
		if had != null: _free(had.who, had.left)
		_held[n] = e; _send(who, left, there, .0); _fine(who, left, 1.0, .05); n.global_transform = to.call(); return 0.0
	var here := func() -> Transform3D:                                            # what somebody else is bringing is taken where they bring it
		var h = _held.get(n); return (n.global_transform.orthonormalized() if h == null or h.who == who else (h.at.call() as Transform3D).orthonormalized()) * first
	var a: Transform3D = here.call(); var one := _takes(who.hand_l if left else who.hand_r, a); var two := _takes(a, there.call())
	if had != null and had.who != who: var d: Dictionary = _does[had.who]["L" if had.left else "R"]; if d.has("go"): one = maxf(one, (1.0 - d.t) * d.sec + .10)
	var see := .22 if who == nurse else 0.0; var slow := maxf((sec - see) / (one + two + .08), 1.0)
	if who == nurse: who.look = n.global_position; _turn_to(a.origin, one * slow + see)      # she looks before she reaches. He does not
	var there_now := func() -> void:
		var old = _held.get(n); _held[n] = e; if n == wings: _loose = false
		if again.is_valid(): e.grip = again.call()                              # they have leaned over by now
		e.rel = _hand_of(e).affine_inverse() * n.global_transform.orthonormalized(); _send(who, left, there, two * slow, Callable(), .08)
		if who == nurse: who.look = (to.call() as Transform3D).origin; _turn_to(who.look, two * slow)
		if old != null: _fine(old.who, old.left, 0.0, .3); _free(old.who, old.left, 1.2)
	_fine(who, left, 1.0, one * slow + see); _send(who, left, here, one * slow, there_now, see)
	return (one + two) * slow + .08 + see
## While he straightens up his wrist goes with it.
func _hold_easy(_k: float, n: Node3D, who: Person, left: bool, at: Vector3) -> void:
	if not _held.has(n) or _held[n].who != who or _held[n].left != left: return
	var b := (_held[n].at.call() as Transform3D).orthonormalized(); _held[n].grip = b.affine_inverse() * _ease(who, left, b * at)
func _hand_of(e: Dictionary) -> Transform3D: return ((e.who as Person).hand_l if e.left else (e.who as Person).hand_r).orthonormalized()
func drop(n: Node3D) -> void:
	if not _held.has(n): return
	var e: Dictionary = _held[n]; _held.erase(n); var g := _hand_of(e); _does[e.who]["L" if e.left else "R"] = {"to": func(): return g}; _fine(e.who, e.left, 0.0, .3)

## Straight to the moment you have your chin on the rest, for testing.
func _close_up() -> void:
	_bleeding(1.1); _raise(); _lay_out(2); trolley.visible = true; trolley.position = Vector3(.64, 0, -.59); nurse.visible = false; _alone = true; loupes.visible = true; _stage(0.0); _gloom(.05)
	_rest_at = p.eye() + REST * Vector3(1, 1, -1); rest.visible = true; _swing.rest = 0.0; _in = true; _near = true; sit(Vector3(0, LOW, -.62), 0.0); _give(_nearest()); p.tween_dark(1.0, 0.0, .5)

# ================================================================ the blood

## A place on the arm of the chair: x towards your little finger, y up from its top, z towards your elbow, from the middle of your wrist.
func _on_arm(v: Vector3) -> Vector3: return Vector3(WRIST.x * _at_arm + v.x * _at_arm, ARM + seat.position.y + v.y, WRIST.z + v.z)
func _hand_frame() -> Transform3D: return Transform3D(Basis.from_scale(Vector3(_at_arm, 1, 1)), _on_arm(Vector3(0, WRIST.y, 0)))
## A place in front of his chest, however far he bends; and the needle there, going up and down his apron.
func _breast(v: Vector3) -> Vector3: return doctor._s.global_transform * doctor._s.get_bone_global_pose(doctor._b["chest"]) * v
func _wiping() -> Transform3D: return Transform3D(doctor.global_basis * _tail(Vector3(.93 * _at_arm, -.10, -.34), Vector3.UP), _breast(Vector3(.0, -.10 + .040 * sin(_now * 8.0), .186)))
func _side_by(v: Vector3) -> Vector3: return Vector3(v.x * -_at_arm, v.y, v.z)
## What is brought in for this and stands there when the light comes back: the stand, with a dish on it and the needle beside it; on the arm of the chair a strap, open, and a cloth.
func _set_stand() -> void:
	_at_arm = -1.0 if _have == null or not _have.left else 1.0; var out := Vector3(_at_arm, 1, 1); stand.position = HOOK * Vector3(-_at_arm, 1, 1); strap.scale.x = _at_arm; strap.position = Vector3(WRIST.x * _at_arm, ARM, WRIST.z); fallen.scale.x = _at_arm; sleeve.get_parent_node_3d().scale.x = _at_arm; sheets[0].set_shader_parameter("source", Vector3(WRIST.x * _at_arm, ARM - .06, WRIST.z - .06)); shelf.scale.x = _at_arm; strip.scale.x = 1.0
	for n: Node3D in [stand, bag, strap, sleeve, dish, tweezers, wings, plug, rubber, strip]: n.visible = true
	band.visible = false; _hung = true; _joined = true; _close(0.0); _pull_cloth(0.0)
## A place on the stand. x: away from you.
func _on_stand(v: Vector3) -> Vector3: return stand.position + v * Vector3(_at_arm, 1, 1)
func _tail(z: Vector3, up: Vector3) -> Basis: z = z.normalized(); var x := up.cross(z).normalized(); return Basis(x, z.cross(x), z)
func _hang() -> Transform3D: return Transform3D(_tail(Vector3.UP, Vector3.BACK), _on_stand(Vector3(.335, SHELF - .036, .036)))
func _given() -> Transform3D: return Transform3D(_tail(Vector3(.10 * _at_arm, .32, -.94), Vector3.UP), _side_by(GIVE))
func _dish_home() -> Transform3D: return Transform3D(Basis.IDENTITY, _on_stand(Vector3(.215, SHELF + .005, .006)))
func _dish_here() -> Transform3D: return Transform3D(Basis(Vector3.UP, PI * .5 * _at_arm), _on_arm(Vector3(.150, .040, -.115)))
func _dish_end() -> Vector3: return Vector3(_at_arm, 0, 0)                      # the end of it that he has in front of him
func _tweezers_home() -> Transform3D: return dish.global_transform * Transform3D(_tail(_dish_end() * .955 + Vector3(0, .29, 0), Vector3.UP), Vector3(-.045 * _at_arm, .0065, -.004))
var _in_dish := Transform3D.IDENTITY
## She holds the dish for him, beside your hand; and hangs it back.
func _dish_over(on: bool) -> void:
	var nl := _at_arm < 0.0
	if on: tween(1.3, func(v): nurse.lean = v, nurse.lean, .34); hold(dish, nurse, nl, Vector3(.0, .034, .046), Vector3(.45 if nl else -.45, -.50, -.74), Vector3(0, -.82, .56), _dish_here, 2.0); return
	tween(1.6, func(v): nurse.lean = v, nurse.lean, .04); var sec := take(dish, nurse, nl, Vector3(.0, .034, .046), _dish_home, 1.2); get_tree().create_timer(sec + .03).timeout.connect(func(): drop(dish); _free(nurse, nl); Snd.play("e_steel3", dish, -12.0))
func _pin_down() -> void:
	_tied.pinned = _hand_frame(); _tied.clasp = Hand.closed(.10, .16, .10, [Vector3(-.024, -.014, -.028), Vector3(-.046, -.016, -.056), Vector3(-.064, -.016, -.084), Vector3(-.076, -.018, -.106)])
func _tie() -> void: _pin_down(); _close(1.0); _pull_cloth(1.0); band.visible = true; rubber.visible = false; tween(7.0, func(v): _full = v, _full, 1.0)
## The strap: 0 it stands open, away from the wrist, and curls the way leather does, 1 it is closed. It is fixed on the inside.
func _close(v: float) -> void:
	var at := _loop[0]; _bent.resize(16); _bent[0] = at
	for i in 15:
		var d := _loop[i + 1] - _loop[i]; var u := i / 14.0; var shut := atan2(d.y, d.x); if shut < -PI * .75: shut += TAU
		var a := lerpf(PI * .5 + 1.35 * smoothstep(.10, .50, u) + .75 * smoothstep(.55, 1.0, u), shut, smoothstep(0.0, 1.0, clampf(v * 1.35 - .35 * u, 0.0, 1.0))); at += Vector3(cos(a), sin(a), 0) * d.length(); _bent[i + 1] = at
	if v >= 1.0: _bent = _loop.duplicate()
	strap_mat.set_shader_parameter("pts", _bent)
## The cloth lies pushed back on the arm of the chair, flat. She pulls it over your wrist.
func _pull_cloth(v: float) -> void: _cover = v; sleeve.scale = Vector3(1, lerpf(.24, 1.0, v), lerpf(.72, 1.0, v)); sleeve.position = Vector3(WRIST.x, ARM, WRIST.z + .128 + .22 * (1.0 - sleeve.scale.z))
## Where the band hangs over his apron, and where it runs. It starts in his fingers.
func _apex() -> Vector3: return _breast(Vector3(-.052 * _at_arm, .066, .1490))
func _pinch(left: bool) -> Vector3: return (doctor.hand_l if left else doctor.hand_r).orthonormalized() * (HOLD * Vector3(1, 1, 1 if left else -1))
func _run_rubber() -> void:
	var c := doctor._s.global_transform * doctor._s.get_bone_global_pose(doctor._b["chest"]); var stick := _at_arm > 0.0; var a := _apex().lerp(_pinch(stick), _rub.taken); var fr := (c.basis * Vector3(0, .02, .012)) * (1.0 - float(_rub.taken)); var pts := PackedVector3Array(); var under: float = _rub.under; var swap: float = _rub.swap
	var p0 := _pinch(stick).lerp(_pinch(not stick), swap); var p1 := _pinch(not stick).lerp(_pinch(stick), swap)
	for i in 16:
		var u := i / 15.0; var l := (u - .36) * .34; var over := 1.0 if l > 0.0 else -1.0; l = absf(l); var q := a + (Vector3(0, -l, 0) if _rub.taken > 0.0 else c.basis * Vector3(0, -l * .97, .24 * minf(l, .02) + .10 * maxf(l - .02, 0.0))) + fr * 0.0 + doctor.global_basis * Vector3(.0, 0, over * .006 * minf(l * 40.0, 1.0)) + Vector3(sin(_now * 2.1) * .06, 0, cos(_now * 1.7) * .04) * l * float(_rub.taken)
		if under > 0.0:
			var t := (u - .5) * 2.0 * 1.12; var b := clampf(t, -1.0, 1.0) * float(_rub.wrap) * PI; var r := 1.0 + .22 * float(_rub.slack); var ring := _on_arm(Vector3(sin(-b) * .056 * r, .022 - cos(b) * .042 * r, .052)); var ends := p0 if t < 0.0 else p1; ring = ring.lerp(ends, smoothstep(.72, 1.12, absf(t))); q = q.lerp(ring, smoothstep(0.0, 1.0, clampf(under * 1.5 - .5 * (1.0 - u), 0.0, 1.0)))
		pts.append(q)
	rubber_mat.set_shader_parameter("pts", pts); rubber_mat.set_shader_parameter("wide", (doctor.global_basis.x * (1.0 - under) + Vector3(0, 0, 1) * under).normalized())
## His fingertips on the back of your hand, and flat on the floor.
func _fingers(v: Vector3) -> Transform3D: var left := _at_arm < 0.0; var g := _ease(doctor, left, _on_arm(v), Vector3(_at_arm * .15, -1, 0)); g.origin += Vector3(0, .012, 0); return g
func _flat_on(at: Vector3, left: bool) -> Transform3D: var f := (at - doctor.shoulder(left)) * Vector3(1, 0, 1); f = f.normalized() + Vector3(0, -.30, 0); return Person.grip(at - f.normalized() * .115 + Vector3(0, .036, 0), f, Vector3.DOWN)
## The other hand holds your fingers down and draws the skin tight with its thumb, a little below the place.
func _keep_still(sec: float) -> void: var left := _at_arm < 0.0; move_hand(doctor, left, _ease(doctor, left, _on_arm(Vector3(-.040, .016, -.122)), Vector3(_at_arm * .75, -.65, 0)), sec); _fine(doctor, left, .55, sec)
## Straight to where it has all been done, for testing.
func _bleeding(level: float) -> void:
	_set_stand(); _tied = p.hands[0]; _tie(); _hung = false; strip.visible = false; tape.visible = true; tape_mat.set_shader_parameter("soak", .8); _holes = Vector4.ONE; _stick = {"v": 2, "deep": .016, "yaw": 0.0, "pitch": .03, "slide": 0.0}; line.set_shader_parameter("fill", 1.0); _flow = 1.0; _level = level; for i in 3: _bleed(i, 1.0, .1)
	_bruise(1.0, .1); _lump = 1.0; _grime(.38); _bloody(1.0); _dribble = 1.0; lamp.light_color = Color(1.0, .82, .72)
func _poke(k: String, v: float, sec: float, how := Tween.TRANS_SINE) -> void: tween(sec, func(q): _stick[k] = q, _stick[k], v, how)
func _hurt(v: float) -> void:
	_blue = maxf(_blue, .05 + _blue * 1.12 + .03 * v) if _blue < .7 else _blue; _tied.buzz(v, .05 + .12 * v); Snd.play("e_prick", strap, -14.0 + 9.0 * v, "Body", 1.0, 1.25 - .25 * v); p.pulse = minf(p.pulse + 2.0, 112.0)
func _hold_wings(on: bool, sec: float) -> void:
	var left := _at_arm > 0.0
	if on: _hung = false; hold(wings, doctor, left, Vector3(0, .005, .043), PEN[0], PEN[1], _wings_at, sec)
	else: drop(wings); _in_hand = false
## The steeper it stands, the further his hand comes round with it.
func _pen(left: bool) -> Transform3D: var k := smoothstep(.34, .80, float(_stick.pitch)); var m := Vector3(-1 if left else 1, 1, 1); return _grip(left, Vector3(0, .005, .043), (PEN[0] as Vector3).lerp(PEN[2], k) * m, (PEN[1] as Vector3).lerp(PEN[3], k) * m)
## The point of the winged needle goes into the back of your hand from the side of the knuckles, along the vein.
func _wings_at() -> Transform3D:
	var f := _hand_frame(); var v: Vector3 = VEINS[_stick.v]; var b := Basis(Vector3.UP, _stick.yaw) * Basis(Vector3.RIGHT, _stick.pitch); var z: Vector3 = b * Vector3.FORWARD
	return Transform3D(Basis(-b.x, b.y, z), v - z * float(_stick.deep)) if _at_arm > 0.0 and false else _in_scene(f, v - z * float(_stick.deep), Basis(-b.x, b.y, z))
func _in_scene(f: Transform3D, at: Vector3, b: Basis) -> Transform3D: var z := f.basis * b.z; var y := f.basis * b.y; return Transform3D(Basis(y.cross(z), y, z).orthonormalized(), f * at)
func _bleed(which: int, to: float, sec: float) -> void: tween(sec, func(q): _ran[which] = maxf(q, _ran[which]), _ran[which], maxf(to, _ran[which]), Tween.TRANS_QUAD, Tween.EASE_OUT)
func _bruise(to: float, sec: float) -> void: tween(sec, func(q): _blue = maxf(q, _blue), _blue, maxf(to, _blue))
func _grime(v: float) -> void: _prick.set_shader_parameter("grime", v); _prick.set_shader_parameter("fresh", 1.0)
## Where the broken piece has got to under your skin, in the frame of _on_arm.
func _lost_at() -> Vector3: var t := smoothstep(0.0, 1.0, _lost); return (VEINS[1] as Vector3) + Vector3(lerpf(.0, .016, t) + .0014 * sin(_now * 5.0) * (1.0 - t), .0003 + WRIST.y + .0088 * t, lerpf(.006, .0105, t))
func _tweeze() -> Transform3D:
	var l := _lost_at() - Vector3(0, WRIST.y, .008); var b := Basis(Vector3.UP, .30) * Basis(Vector3.RIGHT, .52); var z: Vector3 = b * Vector3.FORWARD; var j := Vector3(sin(_now * 31.0), sin(_now * 37.0 + 1.0), 0) * .0004
	return _in_scene(_hand_frame(), l + z * -_pull + j, Basis(-b.x, b.y, z))
## It is under pressure, and it was not joined to anything.
func _spurt(on: bool) -> void:
	jet_mesh.visible = true; jet.set_shader_parameter("weak", 0.0)
	if not on: jet.set_shader_parameter("on_to", _now); Snd.fade(_loops.spurt, -50.0, .3, true); _loops.erase("spurt"); return
	jet.set_shader_parameter("on_from", _now); jet.set_shader_parameter("on_to", 1e6); _loops["spurt"] = Snd.play("e_spurt_loop", strap, 2.0)
	for i in 9: get_tree().create_timer(.15 + i * .5).timeout.connect(func(): Snd.play("e_splat%d" % (i % 3), doctor, -3.0 - .5 * i); _tied.buzz(.5, .08))
func _bloody(v: float) -> void:
	_splash = v; apron.set_shader_parameter("amount", v); for m in sheets: m.set_shader_parameter("amount", v)
	doctors.set_shader_parameter("spatter", v * .5); doctors.set_shader_parameter("red", v * .75); doctor.stain(v * .7, .06); doctor._skin.set_shader_parameter("spatter", v * .62); mess.visible = v > .01; mess.multimesh.visible_instance_count = int(v * mess.multimesh.instance_count); fallen.visible = v > .1; fallen.multimesh.visible_instance_count = int(v * fallen.multimesh.instance_count)

func _blood(dt: float) -> void:
	if not strap.visible: return
	if not _held.has(dish): dish.global_transform = _dish_home()
	if not _held.has(wings) and not _loose: wings.global_transform = _hang() if _hung else _wings_at()
	if not _held.has(plug): plug.global_transform = wings.global_transform.orthonormalized() * Transform3D(Basis.IDENTITY, Vector3(0, 0, .046)) if _joined else Transform3D(_tail(Vector3.UP, Vector3.BACK), _on_stand(Vector3(.335, SHELF + .010, .036)))
	if not _held.has(tweezers): tweezers.global_transform = _tweezers_home()
	if strip.visible and not _held.has(strip): strip.global_transform = doctor._s.global_transform * doctor._s.get_bone_global_pose(doctor._b["chest"]) * Transform3D(Basis(Vector3.RIGHT, PI * .5 - .10) * Basis(Vector3.UP, .12), Vector3(.052 * _at_arm, .036, .1535))
	if rubber.visible: _run_rubber()
	apron.set_shader_parameter("run", _dribble); jet.set_shader_parameter("clock", _now)
	if jet_mesh.visible: var j := wings.global_transform; var o := j * Vector3(0, 0, .046); jet.set_shader_parameter("source", o); var to := doctor.head_at() + Vector3(0, -.10, .10) - o; var tt := .27; jet.set_shader_parameter("way", (to + Vector3(0, 4.9 * tt * tt, 0)) / tt); var nn := (to * Vector3(1, 0, 1)).normalized(); jet.set_shader_parameter("wall", Vector4(nn.x, nn.y, nn.z, -nn.dot(o + to)))
	# From your fingertips it drips on the floor.
	if _splash > .5 and _tied != null and room.visible:
		if _fall < 0.0:
			_fall += dt
			if _fall >= 0.0: _falls.global_position = _tied.shown[[14, 9, 19][randi() % 3]] + Vector3(0, -.010, 0); _speed = 0.0
		else:
			_speed += 9.8 * dt; _falls.global_position.y -= _speed * dt; _falls.visible = true; _falls.scale = Vector3(.0019, .0019 * (1.0 + _speed * .5), .0019)
			if _falls.global_position.y < .004: _falls.visible = false; _fall = -randf_range(1.1, 2.6); Snd.play("e_drip%d" % (randi() % 3), _falls.global_position, -14.0)
	if tweezers.visible:
		for i in 2: _legs[i].rotation.x = _open * (1.0 if i == 0 else -1.0) * .5
		if stub.visible: stub.global_transform = tweezers.global_transform if _caught else dish.global_transform * _in_dish
	var w := wings.global_transform; var under := Vector4.ZERO; var up := 0.0; var deep := float(_stick.deep)
	if deep > .0 and wings.visible and not _loose and (_held.has(wings) or tape.visible):
		var v: Vector3 = VEINS[_stick.v]; var tip := v - Basis(Vector3.UP, _stick.yaw) * Basis(Vector3.RIGHT, _stick.pitch) * Vector3.FORWARD * deep; _holes[[0, 1, 3][_stick.v]] = 1.0
		under = Vector4(v.x, v.z, tip.x, tip.z); up = (.0011 + .0004 * sin(_now * 9.0)) * smoothstep(.0, .005, deep) * (1.0 - .8 * smoothstep(.35, .75, _stick.pitch))
	if _lost > 0.0: var c := _lost_at(); var a_ := .35 * sin(_now * 1.3) - .5 * _lost; var half := Vector2(sin(a_), cos(a_)) * .0088; under = Vector4(c.x - half.x, c.z - half.y, c.x + half.x, c.z + half.y); up = .0013 + .0003 * sin(_now * 7.0)
	if _tied != null and _tied.pinned != null: _tied.wound(_hand_frame(), {"bled": _ran, "holes": _holes, "blue": _blue, "swell": _lump, "full": _full, "splash": _splash, "under": under, "under_up": up})
	if tape.visible: tape.global_transform = _hand_frame()
	w = plug.global_transform; var a := w * Vector3(0, 0, .016); var b := bag.global_transform * Vector3(0, -.024, 0); var out := a + w.basis.z * .05 + Vector3(0, .004, 0); var pts := PackedVector3Array()
	for i in 16: var t := i / 15.0; var q := a.lerp(out, minf(t * 7.0, 1.0)).lerp(b, smoothstep(.10, 1.0, t)); q.y -= .16 * sin(clampf((t - .08) / .92, 0, 1) * PI); pts.append(q)
	line.set_shader_parameter("pts", pts); line_mesh.visible = true
	_level += _flow * dt / 62.0 * (1.0 if _level < 1.0 else .42); bag_mat.set_shader_parameter("level", _level); bag_mat.set_shader_parameter("swing", .05 * sin(_now * 1.9) * exp(-_level)); bag.rotation.z = .012 * sin(_now * 1.4); pointer.rotation.z = -TAU * _level * 27.0 / 72.0 * (1.0 + .006 * sin(_now * 6.0))
	var faint := smoothstep(1.05, 1.9, _level) * .62; tears.set_shader_parameter("faint", faint * (1.0 + .12 * sin(_now * p.pulse / 60.0 * TAU)))
	if _level > 1.25:                                                              # it has begun to run over
		_drip -= dt
		if _drip < 0.0: _drip = randf_range(1.0, 2.4); Snd.play("e_drip%d" % (randi() % 3), Vector3(stand.position.x, .02, stand.position.z), -10.0)
		puddle.visible = true; puddle.scale = Vector3.ONE * minf((_level - 1.2) * 1.3, 1.0)

# ================================================================ every frame

func _process(dt: float) -> void:
	if doctor == null: return
	_now += dt
	_follow(dt); _put_back(); _carry(dt); _blood(dt); her_light.light_energy = 1.5 * fill.light_energy
	rest.transform = _about(POST, _swing.rest * 1.7) * Transform3D(Basis.IDENTITY, _rest_at)
	stool.position = Vector3(doctor.position.x, 0, doctor.position.z - .24 * _down); stool.visible = doctor.visible and doctor.position.y < -.1; stool.rotation.y = _rolled * 3.0
	var look := (doctor.look - doctor.head_at()); var d := doctor._head.global_basis.inverse() * look.normalized()
	for i in 2: big[i].set_shader_parameter("look", Vector2(d.x, d.y) * .35 + Vector2(.03 * sin(_now * 1.3), .02 * sin(_now * .9)))
	tears.set_shader_parameter("one_view", not p.xr); tears.set_shader_parameter("seen_by", -1.0 if _only < 0 or _dark_eye[_only] else float(_only))
	if _seen > 0.0: var h: Vector3 = p.cam.global_transform.affine_inverse() * (doctor.head_at() + Vector3(.03 * sin(_now * .7), .02 * sin(_now * 1.1), 0)); tears.set_shader_parameter("him", Vector3(h.x / maxf(-h.z, .05) * .75, h.y / maxf(-h.z, .05) * .75, _seen if h.z < 0.0 else 0.0))
	glint.visible = _forced and syringe.visible; if glint.visible: glint.position = _eye(_side) + _face.basis * Vector3(-.030 * _side, .045, .004)
	if _forced and p.pulse > 90.0: bounce.position = _eye(0.0) + Vector3(0, -.22, -.30)

class Later extends Node:
	var f: Callable
	func _process(dt: float) -> void: f.call(dt)

func _about(at: Vector3, a: float) -> Transform3D: return Transform3D(Basis.IDENTITY, at) * Transform3D(Basis(Vector3.UP, a), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -at)
func _yaw() -> float: var f := -p.cam.global_basis.z; return atan2(-f.x, -f.z)
## Nothing so near to an eye is sharp: the edge of each hole goes soft.
func _rims() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var R := [.0165, .0195, .0222, .0275]; var A := [0.0, .30, .92, 1.0]
	for s: float in [-1.0, 1.0]:
		for i in 48:
			for j in 3:
				for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var a := TAU * (i + q.x) / 48.0; var r: float = R[j + q.y]; st.set_color(Color(.004, .004, .005, A[j + q.y])); st.add_vertex(Vector3(s * .0365 + r * cos(a), r * sin(a), .0044))
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.render_priority = 20
	var k := MeshInstance3D.new(); k.mesh = st.commit(); k.material_override = m; mask.add_child(k); k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## The lenses sit on your face, and go wherever it goes. Only on their way there and back do they hang from their arm.
func _worn(_dt: float) -> void:
	if mask != null:                                                                  # folded away it hangs still behind you; on its way round it finds your face
		var home := Transform3D(Basis.IDENTITY, SIT + Vector3(0, UP, 0)); mask.global_transform = _about(POST, _swing.mask * 1.9) * p.cam.global_transform.orthonormalized().interpolate_with(home, smoothstep(.35, 1.0, _swing.mask)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -.026))

func _follow(dt: float) -> void:
	var f := -p.cam.global_basis.z; var b := Basis(Vector3.UP, clampf(_yaw(), -.60, .60)) * Basis(Vector3.RIGHT, clampf(asin(clampf(f.y, -1, 1)), -.45, .45))
	_face = Transform3D(Basis(_face.basis.orthonormalized().get_rotation_quaternion().slerp(b.get_rotation_quaternion(), 1.0 - exp(-dt * 6.0))), p.eye())
	if not _near:
		if _hangs_over: _hangs_over = false; tween(1.4, func(v): doctor.lean = v, doctor.lean, .10)
		return
	_hangs_over = true
	# Lean back and the stool comes after you, very politely.
	doctor.lean = lerpf(doctor.lean, OVER, 1.0 - exp(-dt * 1.3)); var to := Vector3(clampf(p.eye().x, -.35, .35), LOW, p.eye().z - _far - .45 * (sin(doctor.lean) - sin(.10))); var was := doctor.position; doctor.position = was.lerp(to, 1.0 - exp(-dt * 2.2)); var by := was.distance_to(doctor.position); _rolled += by
	if by / maxf(dt, .001) > .10 and _now > _creaked: _creaked = _now + 1.4; Snd.play("e_stool%d" % (randi() % 2), doctor.position + Vector3(0, .35, 0), -8.0)
	# It stands where it stands. Only when your chin is well off it is it brought to you again.
	var chin := p.eye() + REST * Vector3(1, 1, -1); var off := _rest_at.distance_to(chin); if off > .050: _fetch = true
	if _fetch: _rest_at = _rest_at.lerp(chin, 1.0 - exp(-dt * 3.0)); _fetch = off > .006
var _fetch := false
var _creaked := 0.0

## What a hand cannot go through: the room, the two of them, and the trolley.
func _firm(q: Vector3, near: float) -> Vector3:
	var push := solid.out(q, near)
	if room.visible:
		push += _on_lap(q + push, near)
		for who: Person in [doctor, nurse]:
			if not who.visible: continue
			var c: Transform3D = who._s.global_transform * who._s.get_bone_global_pose(who._b["chest"]); push += _round(q + push, c * Vector3(0, -.30, 0), c * Vector3(0, .10, 0), Vector2(.170, .125), c.basis, near); push += _round(q + push, who.head_at() + Vector3(0, -.03, 0), who.head_at() + Vector3(0, .05, 0), Vector2(.085, .105), c.basis, near)
		if trolley.visible:
			var l := trolley.global_transform.affine_inverse() * (q + push); var g := CART.grow(near)
			if g.has_point(l): push += trolley.global_basis * Vector3(0, g.end.y - l.y + .0005, 0)
	return push + solid.out(q + push, near)
## Out of something upright and oval: half as wide as x, half as deep as y.
func _round(q: Vector3, a: Vector3, b: Vector3, r: Vector2, turned: Basis, near: float) -> Vector3:
	var ab := b - a; var t := clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0); var d := q - (a + ab * t); var x := turned.x.normalized(); var z := x.cross(ab.normalized()).normalized(); var u := d.dot(x) / (r.x + near); var v := d.dot(z) / (r.y + near); var w := d.dot(ab.normalized()) / (r.y + near); var l := sqrt(u * u + v * v + w * w)
	return Vector3.ZERO if l >= 1.0 or l < 1e-4 else d * (1.0 / l - 1.0)

func _afterwards(dt: float) -> void: _button(dt); _worn(dt)
func _button(dt: float) -> void:
	if button == null or not is_processing(): return
	if _offer == 1:
		for h in p.hands: if h.seen and h.holding() and h.grip().distance_to(button.global_position) < .13: _give(h); break
	var down := false
	if _offer == 2:
		if _let:
			for h in p.hands: if h.seen and h.pinned == null and h.holding() and minf(h.grip().distance_to(button.global_position), h.palm().distance_to(button.global_position)) < .16: _give(h); break
		else:
			for h in p.hands: if h.squeezing() or h.has_meta("press"): down = true
			# It is yours, but you need not hold it: whoever has closed the hand round it and opens it again puts it down on the arm of the chair.
			if _have.seen and _gripping(_have): _gripped += dt
			elif _gripped > .30 and not down: _let = true; _have.clasp = PackedVector3Array(); _was_at = button.global_transform; tween(.40, func(v): _glide = v, 0.0, 1.0, Tween.TRANS_QUAD, Tween.EASE_IN); get_tree().create_timer(.38).timeout.connect(func(): Snd.play("cuff0", button, -10.0))
			else: _gripped = 0.0
		var g := _in_palm(_have); button.global_transform = g if _glide >= 1.0 else _was_at.interpolate_with(g, _glide)
		if down and not _pressed:
			Snd.play("e_button", button, -4.0); Snd.play("e_buzz", Vector3(2.6, 1.5, -.9), -7.0); _have.buzz(.35, .03); _heard = 1.4 if _alone else 0.0; beyond.toward = p.eye()
			if _gone: get_tree().create_timer(1.1).timeout.connect(func(): _ring(.30))                # he hears you, and that is all that he can do
		if down: beyond.press(.16)
	_pressed = down; _press = lerpf(_press, 1.0 if down else 0.0, 1.0 - exp(-dt * 30.0)); press.position.y = -.0035 * _press
	if _gone: _heard = 0.0
	if _heard > 0.0: _heard -= dt; doctor.look = doctor.look.lerp(Vector3(1.9, 1.5, -.5), 1.0 - exp(-dt * 5.0))
	_run_cord()
var _was_at := Transform3D.IDENTITY
var _glide := 1.0
var _let := false                                # it lies on the arm of the chair
var _gripped := 0.0
## The grip button alone, or the whole hand. The trigger is for the button on it.
func _gripping(h: Hand) -> bool: return h.get_meta("hold") if h.has_meta("hold") else h.controller.get_float("grip") > .45 if h.controller != null and h.controller.get_is_active() else h.holding()
## How the button lies in a hand, or beside it on the arm of the chair if that hand is not there.
func _in_palm(h: Hand) -> Transform3D:
	var s := 1.0 if h.left else -1.0; if h.seen and not _let: return h.carry() * Transform3D(Basis(Vector3(0, 0, -s), Vector3(s, 0, 0), Vector3(0, -1, 0)), Vector3(s * .006, -.036, -.080))
	return Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(-WRIST.x * s, ARM + seat.position.y + .0135, -.12))
func _by_her() -> Transform3D: return Transform3D(nurse.global_basis * Basis(Vector3.BACK, .15), nurse.global_transform * Vector3(-.17, 1.09, .31))
## The cable: over the outer edge of the arm of the chair, down, across the floor, and up to where it goes into the wall. It has a plug on every wall it was ever seen against.
func _run_cord() -> void:
	var a := button.global_transform * Vector3(0, -.078, 0); var way := -button.global_basis.y.normalized(); var top := ARM + seat.position.y; var yours := (_glide if _offer == 2 else 0.0) * (1.0 if _have != null else 0.0); var lefty := _have != null and _have.left
	var foot := Vector3(a.x, .012, a.z); var edge := a.lerp(foot, .5); var sd := -1.0 if lefty else 1.0
	if yours > 0.0: foot = foot.lerp(Vector3(.47 * sd, .012, -.16), yours); edge = edge.lerp(Vector3(.385 * sd, top - .015, -.165), yours)
	var lap := a.lerp(edge, .5) + way * .02
	var wall := Vector3(PLUG.x - .06, .012, PLUG.z + .10); var off := (wall - foot) * Vector3(1, 0, 1); var aside := Vector3(off.z, 0, -off.x).normalized() * minf(.16 + .10 * off.length(), .34); var far := clampf(off.length() / .8, 0.0, 1.0)
	var k := [a, a + way * .035, lap, edge, edge.lerp(foot, .55) + Vector3(.012, 0, 0), foot + Vector3(0, .05, 0), foot + off * .06 + aside * .22]
	var behind := [Vector3(-.66, .012, .30), Vector3(-.40, .012, .74), Vector3(.22, .012, .82), Vector3(.82, .012, .42), Vector3(1.34, .012, -.50)]; var i := 0
	for q: float in [.24, .42, .60, .78, .92]: k.append((foot + off * q + aside * sin(q * TAU * 1.15 + .6) * lerpf(1.3, 1.0, far)).lerp(behind[i], yours if lefty else 0.0)); i += 1
	k.append(wall); k.append(PLUG + Vector3(-.035, -.34, .05)); k.append(PLUG + Vector3(-.030, -.07, .008)); k.append(PLUG)
	cord.set_shader_parameter("pts", PackedVector3Array(k)); cord_mesh.visible = button.is_visible_in_tree()

func _carry(dt: float) -> void:
	if _held.has(wings) and _held[wings].who == doctor and _held[wings].left == (_at_arm > 0.0): var h: Dictionary = _held[wings]; h.grip = _pen(h.left)
	for who: Person in _does:
		for k: String in ["L", "R"]:
			var e = _does[who].get(k); if e == null: continue
			var b := (e.to.call() as Transform3D).orthonormalized(); if not e.has("go"): _put(who, k == "L", b); continue
			e.t += dt / float(e.sec)
			if e.t >= 1.0:
				e.erase("go"); _put(who, k == "L", b); if e.then.is_valid(): e.then.call()
				continue
			var t := Person.smooth(e.t); var g: Transform3D = e.go.call(maxf(e.t, 0.0)); var a: Transform3D = who.global_transform * (e.a as Transform3D); g.origin += (a.origin - (e.a0 as Transform3D).origin) * (1.0 - t) + (b.origin - (e.b0 as Transform3D).origin) * t
			e.qa = _same(a.basis.orthonormalized().get_rotation_quaternion(), e.qa); e.qb = _same(b.basis.get_rotation_quaternion(), e.qb); g.basis = Basis((e.qa as Quaternion).slerpni(e.qb, Person.smooth(e.t * 1.18)).normalized()); _put(who, k == "L", g.orthonormalized())
	for n: Node3D in _held:
		var e: Dictionary = _held[n]; var d: Dictionary = _does[e.who]["L" if e.left else "R"]; if not d.has("go"): n.global_transform = e.at.call(); continue
		n.global_transform = _hand_of(e) * (e.rel as Transform3D).interpolate_with((e.grip as Transform3D).affine_inverse(), Person.smooth(d.t))
# ================================================================ the set

var tape: MeshInstance3D
var puddle: MeshInstance3D
var nurse_mat: ShaderMaterial
var cloth: MeshInstance3D

func _build() -> void:
	process_priority = -5; var l_ := Later.new(); l_.f = _afterwards; l_.process_priority = 5; add_child(l_)          # what you hold yourself moves after your hand has
	var we := WorldEnvironment.new(); env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(.060, .072, .074); env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_white = 3.4; env.tonemap_exposure = 1.1; we.environment = env; add_child(we)
	room = Node3D.new(); add_child(room); _walls(); _things(); _people(); _lamps(); _near_you()
	for l: Light3D in find_children("*", "Light3D", true, false): if not beyond.is_ancestor_of(l): l.light_cull_mask = 1
	_loops = {"clock": Snd.play("e_clock_loop", Vector3(1.30, 2.10, -3.27), -9.0), "rain": Snd.play("e_rain_loop", Vector3(0, TALL, -1.35), -6.0, "World", 1.6), "air": Snd.play("room_loop", null, -16.0)}
	_stage(0.0); _chart_on(1.0 if from == "" else 0.0); lamp.light_energy = .55 if from == "" else 1.1

func _flat(id: String, tint := Color.WHITE, n := 1.0) -> StandardMaterial3D:
	var m := Mat.baked(id, n).duplicate() as StandardMaterial3D; m.albedo_color = tint; m.metallic = 0.0; m.metallic_texture = null; m.ao_texture = load("res://art/clinic_shade.png"); m.ao_on_uv2 = true; m.ao_light_affect = .75; return m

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

func _walls() -> void:
	var tile := _flat("clinic_tile"); var paint := _flat("clinic_plaster"); var w: float = ROOM[1] - ROOM[0]; var d: float = ROOM[3] - ROOM[2]; var up := 1.04; var x0: float = DOOR[0] - ROOM[0]; var x1: float = DOOR[1] - ROOM[0]
	for s in [["back", w], ["left", d], ["right", d]]: _side_of(s[0], tile, Rect2(0, 0, s[1], up), 1.0); if s[0] != "right": _side_of(s[0], paint, Rect2(0, up, s[1], TALL - up), 2.0)
	var u0: float = WINDOW[0] - ROOM[2]; var u1: float = WINDOW[1] - ROOM[2]; for q in [Rect2(0, up, u0, TALL - up), Rect2(u1, up, d - u1, TALL - up), Rect2(u0, up, u1 - u0, WINDOW[2] - up), Rect2(u0, WINDOW[3], u1 - u0, TALL - WINDOW[3])]: _side_of("right", paint, q, 2.0)
	_side_of("front", tile, Rect2(0, 0, x0, up), 1.0); _side_of("front", tile, Rect2(x1, 0, w - x1, up), 1.0); _side_of("front", paint, Rect2(0, up, x0, TALL - up), 2.0); _side_of("front", paint, Rect2(x1, up, w - x1, TALL - up), 2.0); _side_of("front", paint, Rect2(x0, DOOR[2], x1 - x0, TALL - DOOR[2]), 2.0)
	_side_of("floor", _flat("clinic_lino"), Rect2(0, 0, w, d), 1.6)
	var c := _flat("clinic_ceiling"); var sx: float = SKY[0] - ROOM[0]; var ex: float = SKY[1] - ROOM[0]; var sz: float = SKY[2] - ROOM[2]; var ez: float = SKY[3] - ROOM[2]
	_side_of("ceiling", c, Rect2(0, 0, w, sz), 2.4); _side_of("ceiling", c, Rect2(0, ez, w, d - ez), 2.4); _side_of("ceiling", c, Rect2(0, sz, sx, ez - sz), 2.4); _side_of("ceiling", c, Rect2(ex, sz, w - ex, ez - sz), 2.4)
	# the evening over the roof light, and the corridor
	Build.panel(room, Vector3(0, TALL + .29, -1.35), Vector2(.92, .82), Vector3.DOWN, Vector3.FORWARD, Mat.glow(Color(.060, .078, .098)))
	var h := _flat("clinic_plaster", Color(.75, .78, .72)); h.ao_enabled = false; var f := _flat("clinic_lino", Color(.7, .7, .7)); f.ao_enabled = false; var mx: float = (DOOR[0] + DOOR[1]) / 2; var z := -3.36
	Build.panel(room, Vector3(mx, 0, z - .8), Vector2(3.2, 1.6), Vector3.UP, Vector3.FORWARD, f, Rect2(0, 0, 2, 1)); Build.panel(room, Vector3(mx, 1.3, z - 1.6), Vector2(3.2, 2.6), Vector3.BACK, Vector3.UP, h, Rect2(0, 0, 1.6, 1.3)); Build.panel(room, Vector3(mx, 2.6, z - .8), Vector2(3.2, 1.6), Vector3.DOWN, Vector3.FORWARD, h, Rect2(0, 0, 1.6, .8))
	solid.rooms = [AABB(Vector3(ROOM[0], 0, ROOM[2]), Vector3(w, TALL, d))]; solid.block(Vector3(1.50, 0, -2.75), Vector3(1.95, 2.05, -1.48)); solid.block(Vector3(.03, 1.05, -3.31), Vector3(.57, 1.98, -3.17))

func _things() -> void:
	var n: Node3D = load("res://art/clinic_room.glb").instantiate(); room.add_child(n)
	pane = _own("clinic_room"); pane.emission_enabled = true; pane.emission = Color(.62, .66, .50); pane.emission_energy_multiplier = .55
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): m.material_override = pane if m.name == "glass" else Mat.baked("clinic_room"); if m.name in ["glass", "door"]: door.append(m)
	chart = ShaderMaterial.new(); chart.shader = load("res://episodes/eye_of_the_needle/chart.gdshader"); chart.set_shader_parameter("letters", load("res://art/clinic_chart.png")); Build.panel(room, Vector3(.30, 1.52, -3.3 + .099), Vector2(.504, .860), Vector3.BACK, Vector3.UP, chart)
	for q in [["dial", Vector3(1.30, 2.10, -3.3 + .028), Vector2(.254, .254), Vector3.BACK], ["section", Vector3(-1.895, 1.66, -.42), Vector2(.44, .60), Vector3.RIGHT], ["photo", Vector3(.88, 1.62, -3.295), Vector2(.31, .40), Vector3.BACK], ["colour", Vector3(-1.895, 1.62, -1.22), Vector2(.32, .44), Vector3.RIGHT], ["wash", Vector3(1.30, 1.50, -3.295), Vector2(.28, .40), Vector3.BACK]]:
		var m := StandardMaterial3D.new(); m.albedo_texture = load("res://art/clinic_%s.png" % q[0]); m.roughness = .35 if q[0] != "wash" else .7; m.metallic_specular = .3; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; Build.panel(room, q[1], q[2], q[3], Vector3.UP, m)
	_glass_eyes(); _left_behind()
	seat = Node3D.new(); room.add_child(seat); chair = Build.model(seat, "clinic_chair", Mat.baked("clinic_chair")); _cape(); _feet(); _for_blood()
	mask = Build.model(room, "clinic_mask", Mat.baked("clinic_mask")); for q in ["lens_l", "lens_r"]: lens.append(mask.find_child(q, true, false))
	_rims()
	for s in [-1.0, 1.0]:
		var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1.0, .86, .62, .07); film.append(m); var c := CylinderMesh.new(); c.top_radius = .0347; c.bottom_radius = .0347; c.height = .0004; c.radial_segments = 40; c.rings = 1; var g := Build.mesh(lens[0 if s < 0 else 1], c, Vector3(0, -.074, 0), m); g.rotation.x = PI / 2; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rest = Build.model(room, "clinic_rest", Mat.baked("clinic_rest"))
	# the trolley, and what can be picked up from it
	var all: Node3D = load("res://art/clinic_tools.glb").instantiate(); var mat := Mat.baked("clinic_tools"); trolley = Node3D.new(); room.add_child(trolley); trolley.visible = false; trolley.position = Vector3(.64, 0, -.59)
	thin = ShaderMaterial.new(); thin.shader = load("res://episodes/eye_of_the_needle/lone.gdshader"); for k in [["skin", "a"], ["bumps", "n"], ["orm", "r"]]: thin.set_shader_parameter(k[0], load("res://art/clinic_tools_%s.png" % k[1]))
	var get := func(id: String, to: Node3D, m: Material) -> MeshInstance3D: var q: MeshInstance3D = all.find_child(id, true, false).duplicate(); q.transform = Transform3D.IDENTITY; q.material_override = m; to.add_child(q); return q
	get.call("mesh", trolley, mat); cloth = Build.mesh(trolley, _draped(), Vector3(0, TRAY, 0), _own("sheet", Color(.15, .27, .25)))
	syringe = Node3D.new(); trolley.add_child(syringe); syringe.position = Vector3(.150, TRAY + .008, -.075); thin.set_shader_parameter("hollow", true); get.call("syringe", syringe, thin); plunger = get.call("plunger", syringe, thin)
	var g := Mat.plain(Color(.80, .88, .86, .20), .05); g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; g.metallic_specular = .8; Build.tube(syringe, Vector3(0, 0, .0918), Vector3(0, 0, .1518), .0064, g, 20)
	dregs = Build.tube(syringe, Vector3(0, 0, .0935), Vector3(0, 0, .1290), .0054, Mat.plain(Color(.30, .085, .030), .12), 18); dregs.material_override = _lone(Color(.30, .085, .030)); for i in 5: var a := i * 1.7; Build.mesh(syringe, _speck(), Vector3(cos(a) * .0055, sin(a) * .0055, .098 + .007 * i), dregs.material_override).scale = Vector3(1, 1, 1.6 + i % 3)
	cap = get.call("cap", syringe, mat); cap.position = Vector3(0, 0, -.004); bore = Bore.new(); syringe.add_child(bore); bore.fell.connect(func(at: Vector3): Snd.play("e_plip%d" % (randi() % 3), at, -13.0, "World", .3, randf_range(.9, 1.1)))
	for i in 2: var c: MeshInstance3D = get.call("clip", p.cam, _for_eye(i)); c.position = Vector3(HALF * (1 if i == 1 else -1), 0, -.036); c.scale = Vector3(1.64 * (1 if i == 1 else -1), 1.64, 1.64); c.visible = false; c.extra_cull_margin = 1.0; clip.append(c)
	drops = get.call("drops", room, mat); drops.visible = false; button = Node3D.new(); room.add_child(button); button.position = HANGER; get.call("button", button, mat); press = get.call("press", button, mat)
	var bake := Mat.plain(Color(.045, .030, .024), .30); Build.box(room, Vector3(1.8935, PLUG.y, PLUG.z), Vector3(.013, .088, .088), bake); Build.tube(room, Vector3(1.888, PLUG.y, PLUG.z), Vector3(1.868, PLUG.y, PLUG.z), .017, bake, 16); Build.box(room, Vector3(1.8935, HANGER.y - .012, HANGER.z), Vector3(.013, .070, .046), bake); for q in [-1.0, 1.0]: Build.box(room, Vector3(1.872, HANGER.y - .020, HANGER.z + .0185 * q), Vector3(.034, .018, .006), bake)
	file = Node3D.new(); room.add_child(file); Build.model(file, "clinic_file", Mat.baked("clinic_file")); var pm := StandardMaterial3D.new(); pm.albedo_texture = load("res://art/clinic_form.png"); pm.albedo_color = Color(.70, .68, .63); pm.roughness = .8; pm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; Build.panel(file, Vector3(.002, -.001, .0014), Vector2(.210, .296), Vector3.BACK, Vector3.UP, pm); file.visible = false; file.position = Vector3(-.9, .9, -1.7); all.free()
	for q in [drops, button, file, syringe]: for m: GeometryInstance3D in q.find_children("*", "GeometryInstance3D", true, false): m.extra_cull_margin = .2
	cord = ShaderMaterial.new(); cord.shader = load("res://episodes/eye_of_the_needle/cable.gdshader"); cord.set_shader_parameter("skin", Color(.10, .10, .10)); var o := _flex(cord); room.add_child(o); cord_mesh = o; o.visible = false
	stool = Node3D.new(); room.add_child(stool); var dark := Mat.plain(Color(.03, .03, .032), .45); Build.tube(stool, Vector3(0, .10, 0), Vector3(0, .46, 0), .028, dark)
	for i in 5: var a := TAU * i / 5.0; var e := Vector3(cos(a) * .27, .055, sin(a) * .27); Build.tube(stool, Vector3(0, .13, 0), e + Vector3(0, .03, 0), .016, dark, 8); Build.tube(stool, e + Vector3(-sin(a) * .016, -.027, cos(a) * .016), e + Vector3(sin(a) * .016, -.027, -cos(a) * .016), .028, dark, 14)

func _lone(c: Color) -> StandardMaterial3D: return Mat.plain(c, .12)
func _speck() -> Mesh: var b := SphereMesh.new(); b.radius = .0011; b.height = .0022; b.radial_segments = 8; b.rings = 4; return b
func _own(id: String, tint := Color.WHITE) -> StandardMaterial3D: var m := Mat.baked(id).duplicate() as StandardMaterial3D; m.albedo_color = tint; return m
func _for_eye(i: int) -> ShaderMaterial: var m := thin.duplicate() as ShaderMaterial; m.set_shader_parameter("only", _for_whom(i)); m.set_shader_parameter("shine", .8); return m

## By the door: the coat and the hat somebody came in with this morning. And the room on the other side of the wall.
func _left_behind() -> void:
	var kit: Node3D = load("res://art/clinic_next.glb").instantiate(); var m := Mat.baked("clinic_next")
	for q in [["coat", Vector3(-.51, 1.690, -3.236)], ["hat", Vector3(-.33, 1.735, -3.250)]]: var o: MeshInstance3D = kit.find_child(q[0], true, false).duplicate(); o.material_override = m; room.add_child(o); o.position = q[1]
	kit.free(); beyond = preload("res://episodes/eye_of_the_needle/next_door.gd").new(); room.add_child(beyond); beyond.build(_flat); beyond.toward = SIT

## Two trays of glass eyes in the cupboard. All of them look at the chair.
func _glass_eyes() -> void:
	var ball := SphereMesh.new(); ball.radius = .0122; ball.height = .0244; ball.radial_segments = 16; ball.rings = 10; var i := 0
	for q in [[1.187, Color(.17, .25, .29)], [1.447, Color(.16, .085, .035)]]:
		var m := ShaderMaterial.new(); m.shader = load("res://core/eye.gdshader"); m.set_shader_parameter("iris", q[1]); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = ball; mm.instance_count = 18
		for a in 9:
			for b in 2:
				var at := Vector3(1.745 + .055 * b, q[0] + .006, -2.72 + .15 + a * .1125); mm.set_instance_transform(a * 2 + b, Transform3D(Basis.looking_at(at - SIT, Vector3.UP) if i != 13 else Basis.looking_at(Vector3(0, 1, .2), Vector3.RIGHT), at)); i += 1
		var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.material_override = m; room.add_child(o)

## The strap, the needle with wings, the stand with its balance, and the bag.
func _for_blood() -> void:
	var all: Node3D = load("res://art/clinic_draw.glb").instantiate(); var mat := Mat.baked("clinic_draw"); var get := func(id: String, to: Node3D) -> MeshInstance3D: var q: MeshInstance3D = all.find_child(id, true, false).duplicate(); q.transform = Transform3D.IDENTITY; q.material_override = mat; to.add_child(q); return q
	strap = Node3D.new(); seat.add_child(strap); band = get.call("band", strap); band.position = Vector3(0, 0, .052); strap.visible = false; strap_mat = ShaderMaterial.new(); strap_mat.shader = load("res://episodes/eye_of_the_needle/ribbon.gdshader"); for k in [["skin", "a"], ["bumps", "n"], ["orm", "r"]]: strap_mat.set_shader_parameter(k[0], load("res://art/clinic_draw_%s.png" % k[1]))
	rubber_mat = strap_mat.duplicate(); var leather := Build.mesh(strap, _unrolled((all.find_child("mesh", true, false) as MeshInstance3D).mesh), Vector3.ZERO, strap_mat); leather.custom_aabb = AABB(Vector3(-.4, -.2, -.1), Vector3(.8, .6, .2)); rubber = Build.mesh(room, _strip_of(band.mesh), Vector3.ZERO, rubber_mat); rubber.custom_aabb = AABB(Vector3(-2, 0, -3), Vector3(4, 2.6, 4)); rubber.visible = false; wings = get.call("wings", room); _prick = ShaderMaterial.new(); _prick.shader = load("res://episodes/eye_of_the_needle/prick.gdshader"); for k in [["skin", "a"], ["bumps", "n"], ["orm", "r"]]: _prick.set_shader_parameter(k[0], load("res://art/clinic_draw_%s.png" % k[1]))
	wings.material_override = _prick; wings.visible = false; wings.extra_cull_margin = .1
	stand = Node3D.new(); room.add_child(stand); get.call("stand", stand); pointer = get.call("pointer", stand); pointer.position = Vector3(0, 1.02, .034); stand.visible = false; stand.scale = Vector3(1, .92, 1)
	shelf = Node3D.new(); stand.add_child(shelf); var rod := Mat.plain(Color(.16, .15, .14), .38, .7); var hi := SHELF / .92; for q in [[Vector3(0, hi, .010), Vector3(.345, hi, .036)], [Vector3(0, hi, -.010), Vector3(.315, hi, -.040)], [Vector3(.315, hi, -.040), Vector3(.318, hi, .034)], [Vector3(.345, hi, .036), Vector3(.352, hi + .014, .036)]]: Build.tube(shelf, q[0], q[1], .0036, rod, 8)
	Build.tube(shelf, Vector3(0, hi - .022, 0), Vector3(0, hi + .022, 0), .016, rod, 14)
	plug = Node3D.new(); room.add_child(plug); Build.tube(plug, Vector3(0, 0, -.004), Vector3(0, 0, .018), .0029, Mat.plain(Color(.70, .71, .68), .35), 10); plug.visible = false; strip = Build.box(room, Vector3.ZERO, Vector3(.058, .0007, .013), Mat.plain(Color(.60, .57, .49), .85)); strip.visible = false
	bag_mat = ShaderMaterial.new(); bag_mat.shader = load("res://episodes/eye_of_the_needle/bag.gdshader"); bag_mat.set_shader_parameter("label", load("res://art/clinic_bag.png")); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 0
	for s in [1.0, -1.0]:
		for j in 25: for i in 17: st.set_uv(Vector2(i / 16.0, j / 24.0)); st.set_normal(Vector3(0, 0, s)); st.add_vertex(Vector3((i / 16.0 * 2.0 - 1.0) * .056, j / 24.0 * .172, s))
		for j in 24: for i in 16: var a := n + j * 17 + i; for q in ([a, a + 17, a + 1, a + 1, a + 17, a + 18] if s > 0.0 else [a, a + 1, a + 17, a + 1, a + 18, a + 17]): st.add_index(q)
		n += 25 * 17
	bag = MeshInstance3D.new(); bag.mesh = st.commit(); bag.material_override = bag_mat; bag.custom_aabb = AABB(Vector3(-.08, -.04, -.05), Vector3(.16, .24, .10)); stand.add_child(bag); bag.position = Vector3(0, .655, .004); bag.visible = false; get.call("ports", bag)
	line = ShaderMaterial.new(); line.shader = load("res://episodes/eye_of_the_needle/cable.gdshader"); line.set_shader_parameter("r", .0019); line.set_shader_parameter("skin", Color(.50, .52, .49)); line.set_shader_parameter("rough", .15); line.set_shader_parameter("fill", 0.0); line_mesh = _flex(line); room.add_child(line_mesh); line_mesh.visible = false
	var ball := SphereMesh.new(); ball.radius = 1.0; ball.height = 2.0; ball.radial_segments = 16; ball.rings = 10
	tape_mat = ShaderMaterial.new(); tape_mat.shader = load("res://episodes/eye_of_the_needle/tape.gdshader"); tape = Build.mesh(room, preload("res://episodes/eye_of_the_needle/tape.gd").strips(), Vector3.ZERO, tape_mat); tape.visible = false; tape.top_level = true; tape.extra_cull_margin = .1
	for h in p.hands: h.hurt(); h.least(LEAST)
	var pool := CylinderMesh.new(); pool.top_radius = .17; pool.bottom_radius = .18; pool.height = .003; pool.radial_segments = 40; pool.rings = 0; puddle = Build.mesh(stand, pool, Vector3(.03, .002, .06), Mat.plain(Color(.055, .003, .002), .05)); puddle.visible = false; all.free(); _for_mishaps(ball)

func _for_mishaps(ball: Mesh) -> void:
	var all: Node3D = load("res://art/clinic_mishap.glb").instantiate(); var mat := Mat.baked("clinic_mishap"); tweezers = Node3D.new(); room.add_child(tweezers); dish = Node3D.new(); room.add_child(dish)
	for id in ["leg_a", "leg_b", "dish"]: var q: MeshInstance3D = all.find_child(id, true, false).duplicate(); q.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0, .118) if id != "dish" else Vector3.ZERO); q.material_override = mat; q.extra_cull_margin = .1; (dish if id == "dish" else tweezers).add_child(q); if id != "dish": _legs.append(q)
	tweezers.visible = false; dish.visible = false; all.free()
	stub = Node3D.new(); room.add_child(stub); stub.top_level = true; stub.visible = false; var bloody := Mat.plain(Color(.20, .020, .014), .12); var steel := Mat.plain(Color(.55, .54, .52), .25, .5)
	for i in 5: var a := i / 5.0; var b := (i + 1) / 5.0; Build.tube(stub, Vector3(.0022 * a * a, -.0016 * a * a, .003 - .026 * a), Vector3(.0022 * b * b, -.0016 * b * b, .003 - .026 * b), .00062, steel if i == 0 or i == 2 else bloody, 8)
	var bead_ := Build.mesh(stub, ball, Vector3(.0010, -.0010, -.0135), bloody); bead_.scale = Vector3(.0012, .0017, .0013)
	jet = ShaderMaterial.new(); jet.shader = load("res://episodes/eye_of_the_needle/jet.gdshader"); var drop_ := SphereMesh.new(); drop_.radius = 1.0; drop_.height = 2.0; drop_.radial_segments = 6; drop_.rings = 3; var r := RandomNumberGenerator.new(); r.seed = 5
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = drop_; mm.instance_count = 420; for i in 420: mm.set_instance_transform(i, Transform3D.IDENTITY); mm.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf(), r.randf()))
	jet_mesh = MultiMeshInstance3D.new(); jet_mesh.multimesh = mm; jet_mesh.material_override = jet; jet_mesh.custom_aabb = AABB(Vector3(-2, 0, -3), Vector3(4, 3, 4)); jet_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; room.add_child(jet_mesh); jet_mesh.visible = false
	# What falls short of him comes down where there is something: on the arm of the chair, which is eight centimetres wide and ends under your fingers, and past it on the floor.
	var red := Mat.plain(Color(.17, .006, .004), .08); var me := MultiMesh.new(); me.transform_format = MultiMesh.TRANSFORM_3D; me.mesh = drop_; me.instance_count = 13
	for i in 13: var k := .0012 + .0026 * pow(r.randf(), 2.0); var out := 1.0 if i % 2 == 0 else -1.0; me.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis.from_scale(Vector3(k, .0005, k * r.randf_range(1.0, 1.6))), Vector3(out * r.randf_range(.022, .034), -.0025 - .002 * r.randf(), r.randf_range(-.150, -.045))))
	mess = MultiMeshInstance3D.new(); mess.multimesh = me; mess.material_override = red; strap.add_child(mess); mess.visible = false
	var fl := MultiMesh.new(); fl.transform_format = MultiMesh.TRANSFORM_3D; fl.mesh = drop_; fl.instance_count = 74
	for i in 74:
		var away := Vector2(r.randfn(0.0, .10), -.30 - absf(r.randfn(0.0, .22))); var k := .0016 + .0075 * pow(r.randf(), 3.0); fl.set_instance_transform(i, Transform3D(Basis(Vector3.UP, atan2(away.x, away.y + .1) + r.randf_range(-.2, .2)) * Basis.from_scale(Vector3(k, .0007, k * (1.0 + 1.4 * absf(away.y + .3)))), Vector3(WRIST.x + away.x, .0012, WRIST.z + away.y)))
	fallen = MultiMeshInstance3D.new(); fallen.multimesh = fl; fallen.material_override = red; room.add_child(fallen); fallen.visible = false
	_falls = Build.mesh(room, drop_, Vector3.ZERO, red); _falls.visible = false; _falls.top_level = true; _falls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## The strap as it was made is closed. This lays it out straight: how far each corner is along it, and how far out from its middle. _loop is what it was bent round.
func _unrolled(m: Mesh) -> ArrayMesh:
	var a := m.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var tt: PackedFloat32Array = a[Mesh.ARRAY_TANGENT] if a[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array(); var mid := Vector3(.0, -.018, 0); var least := PackedFloat32Array(); least.resize(37); least.fill(9.0)
	var turn := func(q: Vector3) -> float: return clampf((fposmod(-atan2(q.y - mid.y, q.x - mid.x) + PI * 1.5, TAU) - PI * .5) / PI * 1.0, -.6, 1.6)      # 0 on the inside, half at the top, 1 on the outside
	var lo := 9.0; var hi := -9.0; for q in v: var u: float = turn.call(q); lo = minf(lo, u); hi = maxf(hi, u)
	for q in v: var i := clampi(roundi((turn.call(q) - lo) / (hi - lo) * 36.0), 0, 36); least[i] = minf(least[i], Vector2(q.x - mid.x, q.y - mid.y).length())
	for i in 37: if least[i] > 1.0: least[i] = least[i - 1] if i > 0 and least[i - 1] < 1.0 else least[mini(i + 1, 36)]
	var fine := PackedVector3Array(); for i in 37: var r := (least[maxi(i - 1, 0)] + 2.0 * least[i] + least[mini(i + 1, 36)]) * .25; var g := PI - (lo + (hi - lo) * i / 36.0) * PI; fine.append(mid + Vector3(cos(g), sin(g), 0) * r)
	var long := PackedFloat32Array([0.0]); for i in 36: long.append(long[i] + fine[i].distance_to(fine[i + 1]))
	_loop = PackedVector3Array(); var k := 0
	for i in 16:
		var want := long[36] * i / 15.0; while k < 35 and long[k + 1] < want: k += 1
		_loop.append(fine[k].lerp(fine[k + 1], (want - long[k]) / maxf(long[k + 1] - long[k], 1e-6)))
	for i in v.size():
		var q := v[i]; var c := clampi(int((turn.call(q) - lo) / (hi - lo) * 36.0), 0, 35); var best := 9.0; var at := Vector3.ZERO; var f := Vector3.UP
		for j in range(maxi(c - 2, 0), mini(c + 3, 36)):
			var d := fine[j + 1] - fine[j]; var t := clampf((q - fine[j]).dot(d) / d.length_squared(), 0.0, 1.0); var off := (q - fine[j] - d * t) * Vector3(1, 1, 0); if off.length() < best: best = off.length(); f = d.normalized(); at = Vector3(Vector3.BACK.cross(f).dot(off), (long[j] + t * d.length()) / long[36], q.z)
		var out := Vector3.BACK.cross(f); v[i] = at; nn[i] = Vector3(nn[i].dot(out), nn[i].dot(f), nn[i].z); if tt.size() > i * 4 + 3: var w := Vector3(tt[i * 4], tt[i * 4 + 1], tt[i * 4 + 2]); tt[i * 4] = w.dot(out); tt[i * 4 + 1] = w.dot(f)
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = nn; if tt.size() > 0: a[Mesh.ARRAY_TANGENT] = tt
	var o := ArrayMesh.new(); o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); _bent = _loop.duplicate(); return o
## A length of what the band is made of, not tied yet.
func _strip_of(m: Mesh) -> ArrayMesh:
	var uv: Vector2 = (m.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[0]; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 0
	for side: float in [1.0, -1.0]:
		for i in 49: for z: float in [-1.0, 1.0]: st.set_uv(uv + Vector2(.0006 * z, .0)); st.set_tangent(Plane(0, 0, 1, 1)); st.set_normal(Vector3(side, 0, 0)); st.add_vertex(Vector3(side * .0006, i / 48.0, z * .0085))
		for i in 48: var a := n + i * 2; for q in [a, a + 1, a + 2, a + 1, a + 3, a + 2]: st.add_index(q)
		n += 98
	return st.commit()

func _flex(m: ShaderMaterial) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 91: for s in 7: st.set_normal(Vector3.UP); st.set_uv(Vector2(s / 6.0, i / 90.0)); st.add_vertex(Vector3.ZERO)
	for i in 90: for s in 6: for q in [[0, s], [1, s], [0, s + 1], [0, s + 1], [1, s], [1, s + 1]]: st.add_index((i + q[0]) * 7 + q[1])
	var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = m; o.custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 4, 6)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return o

## A sheet over your lap, tucked in behind.
const LAP := [Vector3(0, 1.00, .06), Vector3(0, .90, -.02), Vector3(0, .77, -.09), Vector3(0, .700, -.19), Vector3(0, .682, -.34), Vector3(0, .680, -.50), Vector3(0, .655, -.60), Vector3(0, .56, -.655), Vector3(0, .40, -.670), Vector3(0, .26, -.660)]
const LAP_HALF := [.15, .20, .225, .25, .25, .25, .245, .24, .245, .25]; const LAP_UP := .015
## Your hands lie on it, and not in it.
func _on_lap(q: Vector3, near: float) -> Vector3:
	var l := seat.global_transform.affine_inverse() * q - Vector3(0, LAP_UP, 0); if absf(l.x) > .32 or l.z > .06 or l.z < -.64 or l.y > 1.05 or l.y < .30: return Vector3.ZERO
	var k := 0
	while k < 6 and l.z < (LAP[k + 1] as Vector3).z: k += 1
	var a: Vector3 = LAP[k]; var b: Vector3 = LAP[k + 1]; var f := clampf((l.z - a.z) / (b.z - a.z), 0.0, 1.0); var w := lerpf(LAP_HALF[k], LAP_HALF[k + 1], f); var r := minf(absf(l.x) / w, 1.0); var y := lerpf(a.y, b.y, f) - .16 * pow(r, 5.0) + .012 + near
	var up := y - l.y; var side := w + near - absf(l.x); if up <= 0.0 or side <= 0.0: return Vector3.ZERO
	if l.z > -.12 and up > .02: return seat.global_basis * Vector3(0, 0, -minf(up * .6, .12))          # against your own chest it is forwards, and on your legs up
	return seat.global_basis * (Vector3(0, up, 0) if up < side * 2.0 else Vector3(signf(l.x) * side, 0, 0))
func _cape() -> void:
	Build.mesh(seat, _over_lap(LAP, LAP_HALF, []), Vector3(0, LAP_UP, 0), _sheet(.50, false))
	# and over the arm that is strapped down, as far as the wrist
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var U := 36; var T := 46
	for j in T + 1:
		var t := pow(j / float(T), 1.5); var z := lerpf(-.126, .22, t); var hem := exp(-t * 14.0); var wide := smoothstep(0.0, .5, t); var far := z + .128; var strapped := 1.0 - smoothstep(.019, .036, far); var banded := smoothstep(.034, .045, far) * (1.0 - smoothstep(.060, .072, far)); var held := maxf(strapped, banded)
		for i in U + 1:
			var u := i / float(U) * 2.0 - 1.0; var a := clampf(absf(u) * 1.5, 0.0, 1.0) * PI * .5; var fall := maxf(absf(u) * 1.5 - 1.0, 0.0); var side := smoothstep(.1, .5, absf(u))
			var crease := .0075 * pow(absf(sin(u * 4.3 + z * 21.0 + .9 * sin(z * 17.0 + u * 2.0))), 5.0) * (1.0 - hem) + .0045 * pow(absf(sin(z * 34.0 - u * 6.0 + 1.3)), 4.0) * side + .0016 * sin(z * 95.0 + u * 14.0)
			var up := Vector3(signf(u) * sin(a), maxf(cos(a), .15), 0).normalized(); var w := lerpf(lerpf(lerpf(.049, .064, wide), .0510, banded), .0475, strapped); var hi := lerpf(lerpf(lerpf(.060, .074, wide), .0600, banded), .0470, strapped)
			st.set_uv(Vector2(u * .3 + .3, t * .3)); st.add_vertex(Vector3(signf(u) * (sin(a) * w + fall * .046 + .010 * sin(z * 40.0 + 1.0) * fall), cos(a) * hi - fall * .26 * (1.0 + .3 * sin(z * 30.0)), z + (.007 * sin(u * 8.0) + .004 * sin(u * 19.0)) * hem) + up * (crease * (1.0 - held)))
	for j in T: for i in U: var a := j * (U + 1) + i; for q in [a, a + 1, a + U + 1, a + 1, a + U + 2, a + U + 1]: st.add_index(q)
	st.generate_normals(); st.generate_tangents(); var piv := Node3D.new(); seat.add_child(piv); sleeve = Build.mesh(piv, st.commit(), Vector3(WRIST.x, ARM, WRIST.z + .128), _sheet(.24, true)); sleeve.visible = false      # one side only: in a mirror the other one would be lit from below
	sheets[1].set_shader_parameter("source", Vector3(0, .024, -.188))
## A sheet from the chest over the knees and down to the shins. line runs down its middle, half is how wide it is there, and round_ (if there is any) how far back a chest goes under it, every 4 cm from the middle.
func _over_lap(line: Array, half: Array, round_: Array) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var N := 20; var last := line.size() - 1; var more := last - 9; var rows := 36 + more * 4
	for j in rows + 1:
		var a_ := j / float(rows) * last; var k := mini(int(a_), last - 1); var f := a_ - k; var o: Vector3 = (line[k] as Vector3).cubic_interpolate(line[k + 1], line[maxi(k - 1, 0)], line[mini(k + 2, last)], f); var w: float = lerpf(half[k], half[k + 1], f); var hug := not round_.is_empty(); var t := a_ - more; var hem := smoothstep(.0, 1.6, a_) if hug else 1.0; var chest := hem * (1.0 - smoothstep(4.4, 6.0, a_)) if hug else 0.0
		for i in N + 1:
			var u := (i / float(N) * 2.0 - 1.0); var r := absf(u); var side := pow(r, 5.0) * (smoothstep(5.0, 6.4, a_) if hug else 1.0); var legs := .022 * cos(u * PI * 2.0) * smoothstep(2.0, 4.0, t) * (1.0 - side); var fold := .006 * sin(u * 17.0 + t * 1.3) * smoothstep(4.0, 9.0, t) + .007 * sin(u * 9.0 - t * 2.1 + sin(t * 1.7) * .8) + .005 * pow(absf(sin(u * 5.0 + t * 1.4 + sin(u * 3.0))), 6.0); fold *= hem
			var back := smoothstep(6.2, 7.6, t); var x := u * w; st.set_uv(Vector2(u * .5, t * .13)); var deep_ := 0.0
			if hug: var c := clampf(absf(x) / .04, 0.0, 3.999); var ci := int(c); var cf := smoothstep(0.0, 1.0, c - ci) * .4 + (c - ci) * .6; deep_ = lerpf(lerpf(round_[k][ci], round_[k][ci + 1], cf), lerpf(round_[k + 1][ci], round_[k + 1][ci + 1], cf), f) - chest * (.0030 * sin(x * 58.0 + 1.6 * sin(o.y * 13.0)) + .0050 * pow(absf(sin(x * 21.0 + o.y * 5.0 + .6)), 7.0))
			st.add_vertex(o + Vector3(x, (-.16 * side + fold) * (1.0 - back) - legs * (1.0 - back), (.10 * side + fold * 2.0 - legs) * back + deep_))
	for j in rows: for i in N: var a := j * (N + 1) + i; for q in [a, a + N + 1, a + 1, a + 1, a + N + 1, a + N + 2]: st.add_index(q)
	st.generate_normals(); st.generate_tangents(); return st.commit()
## Two shoes on the footrest. You only see them if you lean right out.
func _feet() -> void:
	var all: Node3D = load("res://art/legs_hers.glb").instantiate(); shod = _own("legs_hers", Color(.36, .25, .19))
	for s in [-1.0, 1.0]:
		var at := Transform3D(Basis(Vector3.UP, PI - .10 * s), Vector3(.098 * s, .1195, -.640)); var up := (Vector3(.090 * s, .62, -.47) - at * Legs.ANKLE).normalized(); var x := up.cross(at.basis.z).normalized()
		for k in ["shoe", "leg"]: var q: MeshInstance3D = all.find_child(k, true, false).duplicate(); seat.add_child(q); q.owner = null; q.material_override = shod; q.transform = (at if k == "shoe" else Transform3D(Basis(x, up, x.cross(up)), at * Legs.ANKLE)) * Transform3D(Basis.from_scale(Vector3(s, 1, 1)), Vector3.ZERO)
	all.free()
func _sheet(reach: float, one: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://episodes/eye_of_the_needle/cloth%s.gdshader" % ("_one" if one else "")); for k in [["skin", "sheet_a"], ["weave", "weave"], ["spat_map", "spat"]]: m.set_shader_parameter(k[0], load("res://art/%s.png" % k[1]))
	m.set_shader_parameter("reach", reach); m.set_shader_parameter("tint", Color(.17, .25, .24)); sheets.append(m); return m

func _draped() -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 17:
		for i in 25:
			var u := i / 24.0 * 2.0 - 1.0; var v := j / 16.0 * 2.0 - 1.0; var y := .004; for q in [Vector4(-.65, .1, .10, .022), Vector4(-.36, .1, .09, .012), Vector4(-.10, .1, .07, .012), Vector4(.2, .1, .06, .012), Vector4(.55, .05, .06, .016)]: y = maxf(y, q.w * exp(-pow((u - q.x) / q.z, 2.0) - pow((v - q.y) / .62, 4.0)))
			var over := maxf(absf(u) - .94, 0.0) + maxf(absf(v) - .94, 0.0); st.set_uv(Vector2(u, v) * .35); st.add_vertex(Vector3(u * .285, y + .003 * sin(u * 14.0 + v * 5.0) - over * .25, v * .195))
	for j in 16: for i in 24: var a := j * 25 + i; for q in [a, a + 1, a + 25, a + 1, a + 26, a + 25]: st.add_index(q)
	st.generate_normals(); st.generate_tangents(); return st.commit()

func _people() -> void:
	doctor = Person.new(); add_child(doctor); doctor.setup("head_c", Color(.60, .45, .38), Color(.24, .32, .36)); nurse = Person.new(); add_child(nurse); nurse.setup("head_d", Color(.36, .23, .165), Color(.10, .055, .028))
	_does = {doctor: {}, nurse: {}}
	for e in doctor._eyes: ((e as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("cloud", .85)
	var his := Color(.74, .72, .62); var hers := Color(.66, .76, .84)
	doctors = Person.wear(his, his); doctor.gown.material_override = doctors; doctor.dye(his); nurse_mat = Person.wear(hers, hers); nurse.gown.material_override = nurse_mat; nurse.dye(hers)
	for q in [[doctor, "legs_his"], [nurse, "legs_hers"]]: var l := Legs.new(); add_child(l); l.setup(q[0], q[1]); l.trod.connect(func(at): Snd.play("step%d" % (randi() % 4), at + Vector3(0, .05, 0), -20.0 if l.low() else -8.0))
	for m: ShaderMaterial in [doctors, doctor._skin, doctor._sleeve.L, doctor._sleeve.R]: m.set_shader_parameter("spat_map", load("res://art/spat.png"))
	var ap: Node3D = load("res://art/apron.glb").instantiate(); apron = ShaderMaterial.new(); apron.shader = load("res://episodes/eye_of_the_needle/apron.gdshader"); for k in [["skin", "a"], ["bumps", "n"], ["orm", "r"]]: apron.set_shader_parameter(k[0], load("res://art/apron_%s.png" % k[1]))
	apron.set_shader_parameter("spat_map", load("res://art/spat.png"))
	var sk: MeshInstance3D = ap.find_children("*", "MeshInstance3D", true, false)[0]; sk.get_parent().remove_child(sk); doctor._s.add_child(sk); sk.owner = null; sk.skeleton = NodePath(".."); sk.material_override = apron; sk.custom_aabb = AABB(Vector3(-1.2, -.2, -1.2), Vector3(2.4, 2.4, 2.4)); ap.free()
	for who: Node in [nurse] + get_children().filter(func(c): return c is Legs and c.who == nurse): for m: GeometryInstance3D in who.find_children("*", "GeometryInstance3D", true, false): m.layers |= HERS
	loupes = Build.model(doctor._head, "clinic_loupes", Mat.baked("clinic_loupes")); loupes.visible = false; for m: GeometryInstance3D in loupes.find_children("*", "GeometryInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF       # two hard shadows like holes in his mask
	for s in [-1.0, 1.0]:
		var at := Transform3D(Basis.IDENTITY, Vector3(.0315 * s, .004, .0965)) * Transform3D(Basis(Vector3.UP, -.10 * s) * Basis(Vector3.RIGHT, .10), Vector3.ZERO); var m := ShaderMaterial.new(); m.shader = load("res://episodes/eye_of_the_needle/loupe.gdshader"); big.append(m)
		var q := QuadMesh.new(); q.size = Vector2(.0212, .0212); var o := Build.mesh(loupes, q, Vector3.ZERO, m); o.transform = at * Transform3D(Basis.IDENTITY, Vector3(0, 0, .0325)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var g := ShaderMaterial.new(); g.shader = load("res://episodes/eye_of_the_needle/spark.gdshader"); glints.append(g); var k := QuadMesh.new(); k.size = Vector2(.030, .030); var w := Build.mesh(doctor._head, k, Vector3(.0315 * s, .006, .140), g); w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## He pulls the lamp over: from where it hangs, onto this place.
func _light_on(to: Vector3, power: float, sec: float) -> void:
	var a := lamp.quaternion; var b := Transform3D(Basis.IDENTITY, lamp.position).looking_at(to, Vector3.FORWARD).basis.get_rotation_quaternion(); var e := lamp.light_energy
	tween(sec, func(v): lamp.quaternion = a.slerp(b, v); lamp.light_energy = lerpf(e, power, v))
func _lamps() -> void:
	chart_light = Build.soft_light(self, Vector3(.30, 1.52, -2.95), Color(1.0, .94, .80), 1.25, 3.4)
	lamp = SpotLight3D.new(); add_child(lamp); lamp.look_at_from_position(Vector3(.20, 1.98, -.22), Vector3(.02, .9, -.62), Vector3.FORWARD); lamp.spot_range = 3.0; lamp.spot_angle = 44; lamp.spot_angle_attenuation = 1.7; lamp.spot_attenuation = 1.0; lamp.light_color = Color(1.0, .93, .82); lamp.shadow_enabled = true; lamp.shadow_bias = .05; lamp.shadow_normal_bias = 2.0; lamp.shadow_blur = 1.8
	lamp_glow = glow(self, lamp.position, .26, Color(1.0, .90, .74), .9)
	fill = Build.soft_light(self, Vector3(-.25, 2.35, -1.45), EVENING, .34, 4.6); her_light = Build.soft_light(self, Vector3(.05, 1.75, .25), Color(.80, .88, .90), 0.0, 3.4); her_light.light_cull_mask = HERS; bounce = Build.soft_light(self, Vector3(0, 1.05, -.32), Color(1.0, .88, .74), .16, 1.3); glint = Build.soft_light(self, Vector3.ZERO, Color(1.0, .90, .74), .16, .20); glint.visible = false; hall = Build.soft_light(self, Vector3(-1.1, 2.2, -4.1), Color(.92, .95, .74), 0.0, 2.6)

func _near_you() -> void:
	tears = ShaderMaterial.new(); tears.shader = load("res://episodes/eye_of_the_needle/tears.gdshader"); tears.render_priority = 110; for k in ["wet", "milk", "cup"]: tears.set_shader_parameter(k, Vector2.ZERO)
	var q := QuadMesh.new(); q.size = Vector2(.9, .9); film_near = Build.mesh(p.cam, q, Vector3(0, 0, -.12), tears); film_near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; film_near.extra_cull_margin = 2.0
	spark_mat = ShaderMaterial.new(); spark_mat.shader = load("res://episodes/eye_of_the_needle/spark.gdshader"); var s := QuadMesh.new(); s.size = Vector2(.060, .060); spark = Build.mesh(self, s, Vector3(0, 1.3, -1.6), spark_mat); spark.visible = false; spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
var film_near: MeshInstance3D
## She stands with her back to the lamp on the ceiling. So that her clothes stay clothes there is some light for her alone, as much as the room has.
var her_light: OmniLight3D
const HERS := 1 << 9

func _exit_tree() -> void:
	Snd.trim = 0.0
	if is_instance_valid(film_near): film_near.queue_free()
	for c in clip: if is_instance_valid(c): c.queue_free()
