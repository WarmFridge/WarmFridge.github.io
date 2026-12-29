extends Episode
## WARNING LIGHT. Acrophobia, about nine minutes, standing up.
##
## An open steel cage on the side of a three hundred metre radio mast, a man on the radio, and two red bulbs to change at the top.
## The lift takes you to the first. It dies there, so you hook on to the mast itself and climb the bars to the second, and then the lift goes
## all the way down without you.
## Scene frame: you stay where you are and the world moves. You face -z, the mast is on your right. Its top is laid out as if the floor of the lift,
## at three hundred metres, were at the origin (the "head"), and "your place" is the same thing at the height you have got to.

const TOP := 300.0
const FLOOR := Vector3(-1.25, 0, 0)              # the cage floor, seen from the middle of the mast
const WIRE := Vector3(.47, 0, -.60)              # the safety wire beside the lift
const LADDER := Vector3(.20, 0, -1.14)           # the bars up the mast
const MAST_WIRE := Vector3(.47, 0, -1.10)        # and the wire beside them
const RUNG := .30
const DEAD := .90                                # how far the lift still gets after the first bulb
const SOCKETS := [Vector3(-.24, 1.06, -.97), Vector3(.20, 9.55, -1.14)]
const RAIL := Vector3(-.12, 1.10, -.532)         # where the yellow hook hangs
const HIP := Vector3(.152, .030, -.174)          # the radio, from your hips: far enough forward to see it when you look down
const BELT := Vector3(-.150, .055, -.190)        # and the bulb, far enough forward to see it when you look down
const TIED := Vector3(-.52, 1.10, -.12)          # where the bag of bulbs is tied to the railing
const CORD := .058                               # how far under it the handles hang
const HANDLE := .131                             # from the handles down to the rim of the bag
const BAG_TURN := .55
const WIDE := 1.25                               # three bulbs have to go into it
const MIDDLE := {"radio": Vector3(0, .06, -.016), "bulb": Vector3(0, .10, 0), "hook": Vector3.ZERO}     # of the things you can carry
const FALL := Vector3(-.2, 0, -.9798)            # the way it goes
const BACK := [Vector3(.2, 0, .9798), Vector3(-.9485, 0, -.3167), Vector3(.7485, 0, -.6631)]
const STRAP := 1.12
const HOOK := .150                               # from the eye of the hook to the middle of its mouth
const RING := Vector3(-.50, 0, .85)              # which way the rings on the wires stick out
const GAIN := 1.35                               # a pull on the bars takes you a little further than your arm went
const IN_LIFT := AABB(Vector3(-.43, .25, -.60), Vector3(.86, 1.82, 1.02))
const LEANING := AABB(Vector3(-.43, .25, -1.00), Vector3(.86, 1.82, 1.42))
const ON_BARS := AABB(Vector3(-.12, .25, -.96), Vector3(.62, 2.00, .36))

class Late extends Node:                 # the half of a frame that comes after your hands have been read
	var f: Callable
	func _process(dt: float) -> void: f.call(dt)

var env: Environment
var sun: DirectionalLight3D
var body: SeaBody
var land: Node3D                         # the ground and all that stands on it
var mast: Node3D
var cage: Node3D
var guide: Node3D                        # what runs past the lift: wire and rails
var gate: Node3D
var head: Node3D                         # the top of the mast
var outside: ShaderMaterial
var stays: ShaderMaterial
var lattice: ShaderMaterial
var wire: ShaderMaterial
var strap: ShaderMaterial
var hook: Node3D
var radio: Node3D
var bag: Node3D
var swing: Swing                         # how it hangs
var pouch: Node3D                        # what the radio sits in, on your belt
var rope: Node3D                         # what the lift hangs from
var tail: Node3D                         # and what is left of it
var puff: MeshInstance3D
var late: Late
var fresh: Array[Node3D] = []            # new bulbs left in the bag
var frays: Array[Node3D] = []
var rings: Array[Node3D] = []            # one on the wire of the lift, one on the wire of the mast
var weather: Weather

var _air: Array[ShaderMaterial] = []
var _wet: Array = []                     # [material, roughness, colour] of all bare steel
var _now := 0.0
var _h := .35                            # the cage floor above the ground
var _v := 0.0
var _go := 0.0                           # where the winch is taking you
var _speed := 4.3
var _loose := false                      # nothing is holding the lift
var _landed := false
var _up := .35                           # the height of your own place
var _up_to := .35
var _low := .35                          # as far down, and as far up, as you can climb
var _high := .35
var _side := Vector3.ZERO                # and where it is, seen from above
var _side_to := Vector3.ZERO
var _on_bars := false                       # you are on the bars, not in the lift
var _box := IN_LIFT                      # where your head can be
var _your := Transform3D.IDENTITY        # your place, in the scene
var _you := Basis.IDENTITY               # which way up you are
var _dusk := 0.0
var _storm := 0.0
var _lean := 0.0                         # the mast, in radians
var _lean_v := 0.0
var _lean_to := 0.0
var _sway := Vector2.ZERO
var _sway_v := Vector2.ZERO
var _gust := 0.0
var _going := false                      # nothing is holding it any more
var _hang := false                       # and nothing is under your feet
var _torn := false                       # not even the strap
var _c := Vector3.ZERO                   # your chest, from the foot of the mast
var _cv := Vector3.ZERO
var _foot := Vector3.ZERO
var _gone := Vector4(-1, -1, -1, -1)
var _on := ""                            # what the hook is on: "", "lift" or "mast"
var _rehook := false                     # it may be taken off again
var _ring_y: Array[float] = [1.28, DEAD + 1.30]
var _have := {}                          # what each hand carries: hand -> [node, kind]
var _holds := {}                         # what each hand holds on to: hand -> {node, a, b, kind, local}
var _lead: Hand                          # the hand that is pulling you up
var _lead_y := 0.0
var _radio_state := 0                    # 0 on your hip and calling, 1 answered
var _lamps: Array = []                   # {at, old, state: 0 the old one is in, 1 it is out, 2 a new one is in, 3 given up; turn, lit, glow, light}
var _which := 0
var _belting := false
var _belt: Node3D
var _drops: Array = []                   # [node, height above the ground, speed]
var _loops := {}
var _creak := 3.0
var _busy := 1.0                         # how much the steel complains
var _tracks: Array[ShaderMaterial] = []
var _smashed := 0
var _over := false                       # you have leaned out
var _rods: Array = []                    # everything a hand can hold or bump into: [node, from, to, radius, kind]
var _near: Array = [[], []]
var _feet := [{"k": 0, "was": 0, "t": 1.0}, {"k": 1, "was": 1, "t": 1.0}]
var _tall := 1.6

func run() -> void:
	p.cam.far = 3200.0; p.cam.near = .05
	_build()
	p.wants_out.connect(func(): set_process(false); late.set_process(false))
	_stand()
	p.dark(1.0); p.lids(1.0); p.pulse = 0.0; p.breathing = false; Snd.muffle(20000.0)
	_go = _h; await get_tree().process_frame; await prepare()
	var parts := ["bottom", "ride", "top", "bars", "climb", "tip", "snap", "falls"]; var first := maxi(parts.find(from), 0)
	if first > 0: _skip_to(parts[first])
	for i in range(first, parts.size()): await call("_" + parts[i])
	await _after()
	finished.emit()

func _exit_tree() -> void:
	p.cam.far = 60.0; p.cam.near = .02; p.walls = Callable(); Snd.duck(0.0)

## Your real floor is the cage floor, if you are standing. If you are not, you still stand here.
func _stand() -> void:
	var tall := p.cam.transform.origin.y if p.xr else 1.62; _tall = tall if tall > 1.32 and tall < 2.02 else 1.60
	p.place(Vector3(0, _tall, .14), Vector3.FORWARD, Vector3.UP); p.walls = _room

# ================================================================ the script

func _bottom() -> void:
	_loop("field", "field_loop", -8.0, 3.0); await wait(.8)
	p.tween_dark(1.0, 0.0, 3.0); Snd.play("crow1", _ground(Vector3(-60, 12, -90)), 16.0, "World", 6.0); await wait(4.2)
	Snd.play("squelch", radio, 1.0); await wait(.25); await say("m0")
	if not await _until(func(): return _radio_state == 1, 11.0): _radio_state = 1; Snd.play("unclip", radio, 0.0)
	await wait(.5); await say("m1"); await wait(.8)
	await say("m2")
	var did := await _until(func(): return _on == "lift", 17.0)
	if not did: _clip("lift")
	await wait(1.0); await say("m3" if did else "m3b"); await wait(.7)
	await say("m4")

func _ride() -> void:
	Snd.play("hoist_go", cage, 2.0, "World", 1.2); await wait(.7)
	_loop("hoist", "hoist_loop", -7.0, .8); _loop("wind", "wind_loop", -30.0, .1); _go = 163.0; tween(95.0, func(v): _dusk = v, 0.0, .30, Tween.TRANS_LINEAR)
	Snd.fade(_loops["field"], -34.0, 15.0); Snd.fade(_loops["wind"], 20.0, 34.0)
	while _h < 56.0: await wait(.1)
	await say("m5"); p.pulse = 66.0
	while _h < 104.0: await wait(.1)
	await say("m5b")
	while _h < 162.7: await wait(.05)
	# Half way up it stops.
	_v = 0.0; _stop_hoist(); _jolt(.6); p.pulse = 78.0; _busy = 0.0
	await wait(3.6); _groan(3, 3.0); await wait(3.2); await say("m6"); await wait(1.4); Snd.play("mast_ping0", _on_mast(6.0), 2.0, "World", 2.0); await wait(1.2)
	Snd.play("hoist_go", cage, 2.0, "World", 1.2); await wait(.5); _loop("hoist", "hoist_loop", -7.0, .5); _busy = 1.4; _go = TOP
	while _h < 214.0: await wait(.1)
	await say("m7")
	while _h < TOP - .004: await wait(.02)
	_h = TOP; _v = 0.0; _stop_hoist(); _jolt(.35); await wait(3.0)

func _top() -> void:
	p.pulse = 80.0; p.breathing = true
	await say("m8"); await wait(.6)
	Snd.play("gate_drop", gate, 5.0, "World", 1.0); var t := create_tween(); t.tween_property(gate, "rotation:x", -PI + .05, .62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); t.tween_property(gate, "rotation:x", -PI + .22, .22); t.tween_property(gate, "rotation:x", -PI + .05, .25)
	await wait(.55); _jolt(.5); _box = LEANING; p.pulse = 92.0
	await wait(2.6); await say("m9")
	tween(70.0, func(v): _dusk = v, _dusk, .46, Tween.TRANS_LINEAR); tween(80.0, func(v): _storm = maxf(_storm, v), 0.0, .34, Tween.TRANS_LINEAR)
	if not await _until(func(): return _lamps[0].state == 1, 16.0):
		await say("m9b")
		if not await _until(func(): return _lamps[0].state == 1, 17.0): await _blown_out()
	var old: Node3D = _lamps[0].old
	if _held(old): await wait(.8); await say("m10"); await _until(func(): return not _held(old), 14.0); _let_go(old)
	_busy = .25
	await _until(func(): return _smashed > 0, 10.0)
	await wait(1.3); await say("m11"); await wait(1.0)
	if _lamps[0].state == 1 and not _holding_new(): await say("m12")
	await _until(func(): return _lamps[0].state == 2 or _drops_new(), 30.0)
	if _lamps[0].state != 2 and _drops_new():
		await wait(2.0); await say("m12b"); await _until(func(): return _lamps[0].state == 2 or (fresh.size() < 2 and not _holding_new()), 26.0)
	if _lamps[0].state == 2: await wait(1.2); await say("m13")
	else: _lamps[0].state = 3; await say("m13b")
	_busy = 1.0; await wait(1.2)

## The lift dies, and the hook goes from the lift to the mast.
func _bars() -> void:
	_which = 1; _belting = true; _show_belt(5); await say("t1")
	var did := await _until(func(): return _belt != null, 17.0)
	if not did:
		_show_belt(4)
		for h in _have.keys(): if _have[h][0].has_meta("new"): _hang_on(_have[h][0]); _free(h)
		if _belt == null and not fresh.is_empty(): _hang_on(fresh.pop_back())
		await say("t1b")
	else: await wait(.6)
	_belting = false; await say("t1c"); await wait(.4)
	Snd.play("hoist_go", cage, 2.0, "World", 1.2); await wait(.5); _loop("hoist", "hoist_loop", -8.0, .4); _speed = .62; _go = TOP + DEAD
	while _h < TOP + DEAD - .004: await wait(.02)
	_h = TOP + DEAD; _go = _h; _v = 0.0; _stop_hoist(); _jolt(.8); _hurt(); p.pulse = 90.0; _busy = 0.0
	await wait(1.4); await say("t2"); await wait(1.2); Snd.play("hoist_go", cage, -1.0, "World", 1.2, .92); await wait(.35); _jolt(.5); await wait(1.4)
	weather.thunder(0); await wait(.8); await say("t3"); await wait(1.0); _blow(.6); _busy = 1.0; await wait(1.2); await say("t4"); await wait(.4)
	_rehook = true; await say("t4b")
	if not await _until(func(): return _on == "mast", 18.0):
		await say("t4c")
		if not await _until(func(): return _on == "mast", 14.0): _let_go(hook); _clip("mast")
	await wait(.7); await say("t4d"); await wait(.3)

func _climb() -> void:
	_low = TOP + DEAD; _high = _low + 2.75; _on_bars = true; p.pulse = 94.0
	say("t5"); await _climb_to(_low + .35, 17.0, "t5b")
	_box = ON_BARS; await _climb_to(_low + 1.0, 9.0); await wait(.3)
	if _up < _low + 1.7: await say("t6")          # not to somebody who is up already
	tween(60.0, func(v): _storm = maxf(_storm, v), _storm, .62, Tween.TRANS_LINEAR); weather.rain(.18, 14.0)
	await _climb_to(_low + 1.7, 9.0); await say("t7"); await _climb_to(_low + 2.5, 9.0); await wait(.8)
	await _lift_goes()
	_high = _tip_height(); weather.rain(.55, 26.0); await wait(1.0); await say("o3"); weather.thunder(1); _blow(1.0)
	await _climb_to(_low + 3.6, 12.0); await say("o4"); await wait(.8)
	await _climb_to(_low + 5.0, 9.0); await say("t8"); _blow(1.2); _strand()

## He gets it going after all.
func _lift_goes() -> void:
	Snd.play("lift_slips", cage, 9.0, "World", 2.0); _buzz(.5, .3); _jolt(.5); p.pulse = 104.0
	await wait(1.1); weather.sparks(.7); for _i in 6: _cage_shake = 1.0; await wait(.16)
	await wait(.2); Snd.play("rope_goes", head.to_global(Vector3(0, 5.4, 0)), 13.0, "World", 3.0); _loose = true; _v = 0.0; _high = _tip_height(); rope.visible = false; tail.visible = true; weather.sparks(1.0); _shake = 1.0; _twang = 1.0; _buzz(1.0, .5); _gust = maxf(_gust, .8); _sway_v += Vector2(.020, .036)
	_hurt(); p.pulse = 126.0; Snd.play("lift_falls", _on_mast(-2.0), 13.0, "World", 4.0)
	await wait(1.5); say("o1"); await _until(func(): return _landed, 14.0)
	Snd.play("lift_lands", _on_mast(-26.0), 17.0, "World", 6.0); await wait(.7); _shake = .5; _buzz(.6, .3); _groan(1, 4.0); await wait(2.0); await say("o2"); p.pulse = 108.0

func _tip() -> void:
	weather.rain(.85, 16.0); await _climb_to(_high - .05, 9.0); p.pulse = 104.0; _blow(1.0); await wait(.6); await say("t9")
	tween(40.0, func(v): _storm = maxf(_storm, v), _storm, .85, Tween.TRANS_LINEAR); tween(60.0, func(v): _dusk = maxf(_dusk, v), _dusk, .62, Tween.TRANS_LINEAR); _loop("gale", "gale_loop", -30.0, .1); Snd.fade(_loops["gale"], 18.0, 24.0)
	if not await _until(func(): return _lamps[1].state == 1, 24.0): await _blown_out()
	if _belt != null:
		await wait(1.0); _show_belt(3); await say("t10")
		if not await _until(func(): return _belt == null, 7.0): _show_belt(4); await say("t10b")
	weather.thunder(1); await _until(func(): return _lamps[1].state == 2 or (_belt == null and not _holding_new()), 34.0)
	if _lamps[1].state == 2: await wait(1.6); await say("t11")
	else: _lamps[1].state = 3; await wait(1.0); await say("t11b")
	# And now it really starts.
	weather.rain(1.0, 3.0); weather.near = true; tween(6.0, func(v): _storm = maxf(_storm, v), _storm, 1.0); Snd.fade(_loops["gale"], 30.0, 5.0); _blow(1.6); weather.thunder(2); await wait(2.4); await say("t12"); p.pulse = 112.0; _blow(1.8); await wait(1.0)
	_busy = 0.0; _strand(); await wait(1.7); _strand(); await wait(.9); weather._next = maxf(weather._next, 6.0); create_tween().tween_property(self, "_still", -8.0, .4); await say("m15"); create_tween().tween_property(self, "_still", 0.0, .8); _strand(); await wait(.5)

func _snap() -> void:
	say("m16")
	for d in [.95, .75, .58, .44, .32, .22]: _strand(); await wait(d)
	await _parts("wire_snap", head.to_global(Vector3(.65, 5.0, .9)), 11.0); _gone.w = 0.0; _lean_to = .062; _lean_v = .055; _sway_v += Vector2(.05, .02); _buzz(1.0, .7); _hurt(); _slip(); p.pulse = 126.0
	await wait(.25); Snd.play("lurch", _on_mast(-3.0), 8.0, "World", 2.0); await wait(1.2); _blow(1.8)
	await wait(1.3); _groan(1, 4.0)
	await say("m17"); _blow(2.0); p.pulse = 116.0
	for d in [.6, .42, .28]: Snd.play("strand%d" % (randi() % 4), _on_mast(-12.0), 14.0, "World", 4.0, .8); _buzz(.3, .04); await wait(d)
	await _parts("wire_snap2", _on_mast(-9.0), 13.0); _gone.z = 0.0; _lean_to = .135; _lean_v += .034; _sway_v += Vector2(-.03, .04); _buzz(.9, .6); _hurt(); _slip(); await wait(1.0); Snd.play("lurch", _on_mast(-4.0), 7.0, "World", 2.0, .9); p.pulse = 134.0
	await wait(.5); await say("m21"); say("m22"); await wait(3.0)

## A stay on its way out. It strains, everything else holds its breath for a moment, and then the crack: nobody can miss what is happening.
func _parts(id: String, at: Vector3, vol: float) -> void:
	var v := Snd.play("wire_strain", at, vol + 1.0, "Body", 4.0); _still = -13.0; _buzz(.35, 1.4); await wait(1.62); Snd.stop(v); await wait(.10)
	Snd.play(id, at, vol, "Body", 3.0); _buzz(1.0, .5); _twang = 1.0; _shake = maxf(_shake, 1.0); create_tween().tween_property(self, "_still", 0.0, 2.6).set_delay(.7).set_trans(Tween.TRANS_SINE)
var _still := 0.0                        # how far the weather is held back so that you hear it

func _falls() -> void:
	await _parts("wire_snap", head.to_global(Vector3(-.65, 4.0, .7)), 13.0); _gone.y = 0.0; await wait(1.0)      # the last one, and there is a moment in which nothing holds it any more
	weather.strike(); _loops["fall"] = Snd.play("mast_falls", _on_mast(0.0), 11.0, "World", 2.5); _going = true; _lean_v = maxf(_lean_v, .014); p.pulse = 142.0; Snd.fade(_loops["gale"], 34.0, 3.0)
	var next := 0.0
	while _lean < .230:
		await get_tree().process_frame; next -= get_process_delta_time()
		if next < 0.0: next = randf_range(.5, 1.0); _shake = randf_range(.25, .45); _buzz(.8, .2); Snd.play(["lurch", "stay_go", "gate_drop"][randi() % 3], _on_mast(randf_range(-14.0, -3.0)), randf_range(0.0, 5.0), "World", 2.4, randf_range(.7, .95)); weather.debris(2)
	# Nobody could hold on to this.
	Snd.play("feet_go", null, 4.0, "Body"); Snd.play("grip_slip", null, 6.0, "Body"); _let_go_all(); _drop_you(); weather.debris(10)
	await wait(1.4); Snd.play("breath_in1", null, -4.0, "Body"); Snd.play("strap_creak1", hook, 8.0); _buzz(1.0, .4)
	# You hang on your strap under the mast, upright, and see all of it come: nothing turns your head for you.
	_loop("rush", "rush_loop", -44.0, .1); var on := true; next = 1.2
	while on:
		await get_tree().process_frame; next -= get_process_delta_time(); var fast := _cv.length(); (_loops["rush"] as Snd.Voice).gain = lerpf(14.0, 52.0, clampf(fast / 62.0, 0.0, 1.0)); on = _c.y > 6.0 and _lean < 1.62
		if next < 0.0: next = randf_range(.7, 1.2); _buzz(clampf(fast / 50.0, .2, 1.0), .25); Snd.play(["strand0", "strand1", "strap_creak1"][randi() % 3], _on_mast(randf_range(-10.0, 0.0)), 5.0, "World", 2.4, randf_range(.6, .9))
	p.dark(1.0); Snd.stop_all(.03); Snd.play("it_lands", null, 2.0, "Body"); _buzz(1.0, .8); set_process(false); late.set_process(false); _level(Basis.IDENTITY, p.eye())

func _after() -> void:
	p.pulse = 0.0; p.breathing = false; p.walls = Callable(); _hang = false; await wait(3.4)
	var s := Snd.play("field_loop", null, -14.0); s.gain = -30.0; Snd.fade(s, 0.0, 3.0); await wait(1.8); Snd.play("crow0", Vector3(-7, 3, -12), 4.0, "World", 4.0); await wait(1.6)
	radio.global_position = p.eye() + Vector3(.55, -.25, -.45); radio.visible = true; Snd.play("squelch", radio, -3.0); await wait(.3)
	await say("k1" if _lamps[0].state == 2 and _lamps[1].state == 2 else "k1b", -4.0); await wait(1.6); await say("k2", -4.0); await wait(.2); Snd.play("squelch", radio, -5.0); await wait(1.6); Snd.fade(s, -40.0, 2.0); await wait(1.4)

# ================================================================ pieces of it

## In bad weather he speaks up, and the closer the radio is to your ear the louder he is.
func say(id: String, vol := 2.0 + 10.0 * _storm) -> void: _talk = Snd.play(id, radio, vol, "Radio", .8); await wait(Snd.length(id) + .05)
var _talk: Snd.Voice
var _hush := 0.0                         # how much of the weather he and your hand keep out of your ear

func _until(f: Callable, most: float) -> bool:
	var t := 0.0
	while t < most:
		if f.call(): return true
		await get_tree().process_frame; t += get_process_delta_time()
	return false

## Until you are this high. If nothing happens for a while he tells you again, and after that you get there anyway.
func _climb_to(y: float, patience: float, again := "") -> void:
	var best := _up; var idle := 0.0; y = minf(y, _high - .03)
	while _up < y:
		await get_tree().process_frame; idle += get_process_delta_time()
		if _up > best + .02 and _lead != null: best = _up; idle = 0.0
		if idle > patience and again != "": var line := again; again = ""; await say(line); idle = patience * .5
		elif idle > patience and _lead == null: _get_on(); _up_to = minf(_up_to + get_process_delta_time() * (.55 + .5 * sin(_now * 4.2)), _high)

func _loop(key: String, id: String, vol: float, sec: float) -> void: var v := Snd.play(id, null, vol); v.gain = -40.0; Snd.fade(v, 0.0, sec); _loops[key] = v
func _stop_hoist() -> void: Snd.fade(_loops.get("hoist"), -40.0, .25, true); Snd.play("hoist_stop", cage, 4.0, "World", 1.2)
func _buzz(a: float, s: float) -> void: for h in p.hands: h.buzz(a, s)
func _jolt(a: float) -> void: _shake = a; _buzz(a, .15); Snd.play("mast_ping%d" % (randi() % 3), _on_mast(2.0), 1.0, "World", 1.6)
func _hurt() -> void: _shake = 1.0; Snd.play("breath_sharp", null, -4.0, "Body")
func _slip() -> void:
	if not _holds.is_empty(): Snd.play("grip_slip", null, 2.0, "Body")
func _on_mast(up: float) -> Vector3: return mast.global_transform * Vector3(-.4, _up + up, .2)
func _groan(i: int, vol: float) -> void: Snd.play("mast_creak%d" % i, _on_mast(randf_range(-7.0, 5.0)), vol, "World", 2.6, randf_range(.88, 1.08))
func _ground(v: Vector3) -> Vector3: return _foot + v
func _held(n: Node3D) -> bool: return _have.values().any(func(q): return q[0] == n)
func _holding_new() -> bool: return _have.values().any(func(q): return q[0].has_meta("new"))
func _drops_new() -> bool: return _drops.any(func(q): return q[0].has_meta("new")) or _smashed > 1
func _tip_height() -> float: return TOP + SOCKETS[1].y + .10 - _tall
## A gust: you hear it come, and then the whole thing goes over a little further than you thought it could.
func _blow(a: float) -> void: Snd.play("gust%d" % (randi() % 3), p.eye() + Vector3(-5, 1, 1.5), 4.0 + 5.0 * a, "World", 3.0, randf_range(.9, 1.1)); var t := create_tween(); t.tween_interval(.55); t.tween_callback(func(): _gust = maxf(_gust, a); _sway_v += Vector2(randf_range(-.4, .4), randf_range(.6, 1.0)) * .052 * a * minf(_storm + .3, 1.0); _buzz(.25 * a, .3))
func _strand() -> void:
	Snd.play("strand%d" % (randi() % 4), head.global_transform * Vector3(.65, 5.0, .9), 9.0, "World", 1.5, randf_range(.94, 1.08)); _buzz(.25, .03); _twang = 1.0
	for n in frays:
		if not n.visible: n.visible = true; break

func _blown_out() -> void:                    # you never took hold of it, so the wind does
	var l: Dictionary = _lamps[_which]; _groan(0, 5.0); _shake = .7; await wait(.8); Snd.play("bulb_twist", l.old, -8.0); await wait(.5); l.state = 1; _fall_away(l.old)

## For trying out one part of it.
func _skip_to(part: String) -> void:
	p.dark(0.0); _radio_state = 1; _loop("wind", "wind_loop", -10.0, .1); _clip("lift"); var at := ["ride", "top", "bars", "climb", "tip", "snap", "falls"].find(part)
	if at < 1: _loop("field", "field_loop", -8.0, .1); return
	_h = TOP; _go = TOP; _dusk = .30; p.breathing = true; p.pulse = 92.0
	if at < 2: return
	gate.rotation.x = -PI + .05; _box = LEANING; _dusk = .46; _storm = .34; _fall_away(_lamps[0].old); _drops.clear(); _lamps[0].old.visible = false; _light(fresh.pop_back(), 0)
	if at < 3: return
	_which = 1; _hang_on(fresh.pop_back()); _h = TOP + DEAD; _go = _h; _up = _h; _up_to = _h; _rehook = true; _clip("mast")
	if at < 4: return
	_low = TOP + DEAD; _high = _tip_height(); _on_bars = true; _up = _high - (1.6 if at == 4 else 0.0); _up_to = _up; _h = .3; _loose = true; _landed = true; rope.visible = false; weather.rain(.85, .1); _storm = .7; _side_to = Vector3(LADDER.x, 0, -.86); _side = _side_to; _get_on(); _box = ON_BARS
	if at < 5: return
	_fall_away(_lamps[1].old); _drops.clear(); _lamps[1].old.visible = false; var n := _belt; _belt = null; _light(n, 1); _storm = 1.0; _dusk = .62; weather.rain(1.0, .1); weather.near = true; _loop("gale", "gale_loop", 0.0, .1)
	if at == 6: _gone = Vector4(-1, -1, 4, 9); _lean = .135; _lean_to = .135

func _light(n: Node3D, i: int) -> void:
	var l: Dictionary = _lamps[i]; l.state = 2; l.lit = n; n.reparent(head); n.transform = Transform3D(Basis.IDENTITY, l.at); _shine(n, 1.0); l.glow.visible = true; l.light.visible = true
func _shine(n: Node3D, on: float) -> void: (n.get_meta("mat") as ShaderMaterial).set_shader_parameter("on", on)
## It goes the way you threw it, or it just drops.
func _fall_away(n: Node3D, v := Vector3.ZERO) -> void:
	var at := n.global_position; n.reparent(self); var way := (v * 1.35).limit_length(14.0) + Vector3(-.6, 0, -.5) * (.4 + _storm) * clampf(1.0 - v.length() * .5, 0.0, 1.0)
	_drops.append([n, at - _foot, way - _foot_v, Vector3(way.z, .3, -way.x) * 1.6 + Vector3(2.1, .7, 1.3)]); if v.length() > 1.5: Snd.play("cloth0", n, -8.0)

# ================================================================ your hands

func _take(h: Hand, n: Node3D, kind: String) -> void:
	_have[h] = [n, kind]; _fast[h] = [n.global_position, Vector3.ZERO]; if n == radio: _reel = -1.0
	n.set_meta("off", (h.carry() * Grasp.hold(kind, h.left)).affine_inverse() * n.global_transform); h.clasp = Grasp.SHAPE[kind]; h.buzz(.4, .04)
func _free(h: Hand) -> void: swing.held.erase(h); _have.erase(h); _holds.erase(h); h.clasp = PackedVector3Array(); h.pinned = null
func _let_go(n: Node3D) -> void:
	for h in _have.keys(): if _have[h][0] == n: _dropped(h)
func _let_go_all() -> void:
	for h in _have.keys(): _dropped(h)
	for h in _holds.keys(): _free(h)
	_lead = null

func _dropped(h: Hand) -> void:
	var n: Node3D = _have[h][0]; var v: Vector3 = _fast[h][1]; _free(h)
	if n == hook: Snd.play("hook_try", hook, -2.0)
	elif n == radio: _reel = 0.0; _reel_v = v.limit_length(4.0)      # wherever you let go of it, its cord brings it back to your hip
	elif n.has_meta("new") and not _belting and _which == 0 and _by(n.global_position, n.global_transform * MIDDLE.bulb, bag.global_position) < .19: _into_bag(n)
	elif n.has_meta("new") and _belt == null and (_belting or (_which == 1 and _lamps[1].state != 2)) and n.global_position.distance_to(_belt_place().origin) < (.9 if _belting else .5): _hang_on(n)
	else: _fall_away(n, v)
var _foot_v := Vector3.ZERO              # how fast the ground goes by under a swaying mast: what you let go of sways with you first
var _fast := {}                          # how fast each hand moves what it carries: hand -> [where it was, speed]
var _reel := -1.0                        # how long the radio has been on its way back, -1 if it is not
var _reel_v := Vector3.ZERO
func _reel_in(dt: float) -> void:
	_reel += dt; var to := _hip_place(); var k := 190.0 * smoothstep(.08, .55, _reel); var at := radio.global_position; _reel_v += (Vector3(0, -9.81, 0) * (1.0 - smoothstep(.2, .6, _reel)) + (to.origin - at) * k - _reel_v * 1.7 * sqrt(k)) * dt; at += _reel_v * dt
	radio.global_transform = Transform3D(Basis(radio.global_basis.orthonormalized().get_rotation_quaternion().slerp(to.basis.orthonormalized().get_rotation_quaternion(), 1.0 - exp(-dt * 9.0 * smoothstep(.1, .5, _reel)))), at)
	if (at - to.origin).length() < .02 and _reel > .3 or _reel > 1.6: _reel = -1.0; _home(radio, to); Snd.play("unclip", radio, 2.0, "World", 1.0, .82); _buzz(.6, .06)

func _hang_on(n: Node3D) -> void: _belt = n; n.reparent(self); _home(n, _belt_place()); Snd.play("unclip", n, -2.0); Snd.play("cloth0", n, -8.0); _buzz(.4, .05)
## The loop on your belt catches the light a few times, for when he speaks of it.
func _show_belt(times: int) -> void: var t := create_tween().set_loops(times); t.tween_property(_hivis, "emission_energy_multiplier", 1.5, .45).set_trans(Tween.TRANS_SINE); t.tween_property(_hivis, "emission_energy_multiplier", .12, .75).set_trans(Tween.TRANS_SINE)
## Close enough to your hip to clip on.
func _at_hip() -> bool: return (radio.global_transform * MIDDLE.radio).distance_to(_hip_place() * MIDDLE.radio) < .20
func _into_bag(n: Node3D) -> void: n.reparent(bag); fresh.append(n); Snd.play("cloth1", bag, -2.0); create_tween().tween_property(n, "transform", n.get_meta("lies"), .22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
## From wherever it is now it goes quickly, and not at once, to where it belongs.
func _home(n: Node3D, to: Transform3D) -> void: n.set_meta("off", to.affine_inverse() * n.global_transform)
func _settle(n: Node3D, to: Transform3D, dt: float) -> void:
	var o: Transform3D = n.get_meta("off", Transform3D.IDENTITY); o = o.interpolate_with(Transform3D.IDENTITY, 1.0 - exp(-dt * 13.0)); n.set_meta("off", o); n.global_transform = to * o
func _hip_place() -> Transform3D: var f := body.face; return Transform3D(f * Basis(Vector3.UP, PI - .42) * Basis(Vector3.RIGHT, .16), _hip() + f * HIP)
func _belt_place() -> Transform3D: var f := body.face; return Transform3D(f * Basis(Vector3.BACK, .16 + .05 * sin(_now * 2.3)) * Basis(Vector3.RIGHT, PI + .10 + .04 * sin(_now * 1.9)), _hip() + f * BELT)
func _hip() -> Vector3: return body.hip_at if body.ground != INF else p.eye() + _you * Vector3(0, -.76, 0) + body.face.z * .09

func _clip(to: String) -> void:
	_on = to; Snd.play("hook_on" if to == "lift" else "ring_on", hook, 5.0); _buzz(.7, .08)
	for h in _have.keys(): if _have[h][0] == hook: _free(h)
	if to == "mast": _ring_was = _up + _ring_y[0]

func _reach(dt: float) -> void:
	for k in 2:
		var h := p.hands[k]; var shut := h.seen and h.holding(); var now: bool = shut and not h.get_meta("was", false); h.set_meta("was", shut)
		if _have.has(h): _carry(h, h.holding(), dt); continue
		if _holds.has(h): _hold(h, h.holding(), dt); continue
		var by: bool = h.seen and _belt != null and _which == 1 and h.grip().distance_to(_belt.global_transform * MIDDLE.bulb) < .24
		if by and not _by_belt[k]: h.buzz(.55, .07)                    # your hand knows where it is before you see it
		_by_belt[k] = by
		if not shut or _hang: continue
		var g := h.grip(); var c := h.frame() * Grasp.BAR; var l: Dictionary = _lamps[_which]
		if now:
			var o := p.hands[1 - k]                         # what the other hand has goes from hand to hand
			if _have.has(o) and _by(g, c, (_have[o][0] as Node3D).global_transform * (MIDDLE[_have[o][1]] as Vector3)) < .12: var its: Array = _have[o]; _free(o); _take(h, its[0], its[1]); Snd.play("cloth1", its[0], -10.0); continue
			if not _held(radio) and _by(g, c, radio.global_transform * Vector3(0, .06, -.016)) < .16: _radio_state = 1; Snd.play("unclip", radio, 0.0); _take(h, radio, "radio"); continue
			if not _held(hook) and (_on == "" or (_rehook and _on == "lift")) and Geometry3D.get_closest_point_to_segment(c, _eye, _mouth).distance_to(c) < .15: _on = ""; _take(h, hook, "hook"); Snd.play("hook_try", hook, -2.0); continue
			if not fresh.is_empty() and _h > TOP - .3 and not _loose and _by(g, c, bag.global_position + Vector3(0, -.03, 0)) < .21 and not _holding_new() and (_belting and _belt == null or _which == 0 and l.state == 1 and fresh.size() > 1): var n: Node3D = fresh.pop_back(); n.reparent(self); _take(h, n, "bulb"); Snd.play("cloth1", bag, 0.0); continue
			if _belt != null and _which == 1 and l.state == 1 and _by(g, c, _belt.global_transform * Vector3(0, .08, 0)) < .20: var n := _belt; _belt = null; _take(h, n, "bulb"); Snd.play("cloth1", n, 0.0); continue
		if l.state == 0 and (_h > TOP - .3 if _which == 0 else _up > _high - .8) and (_which == 0 or _on_bars):
			var at: Vector3 = l.old.global_position; var up: Vector3 = l.old.global_basis.y; var q := Geometry3D.get_closest_point_to_segment(c, at + up * .02, at + up * .17)
			if minf(q.distance_to(c), q.distance_to(g)) < .12:
				var f := h.frame(h.real); var to := Transform3D(f.basis, at + up * .095 - f.basis * Grasp.BULB); _holds[h] = {"kind": "lamp", "node": l.old, "local": (l.old as Node3D).global_transform.affine_inverse() * to}; h.clasp = Grasp.SHAPE["bulb"]; Snd.play("bulb_twist", l.old, -6.0); h.buzz(.4, .05); continue
		if not now: continue
		if _on_bars and _grab_bar(h, c): continue
		if not _on_bars and _grab_bag(h, c): continue
		_grab_rail(k, h, c)

## The bag can be taken hold of anywhere: by its handles, its rim or its side.
func _grab_bag(h: Hand, c: Vector3) -> bool:
	var l := swing.place().affine_inverse() * (cage.global_transform.affine_inverse() * c); var q := Vector2(l.x, l.z); var at := Vector3(clampf(l.x, -.03, .03), clampf(l.y, -.05, 0.0), 0)
	if l.y < -.075: var o := (q.normalized() if q.length() > .01 else Vector2(1, 0)) * .139; at = Vector3(o.x, clampf(l.y, -HANDLE - .29, -HANDLE - .012), o.y)
	if at.distance_to(l) > .11: return false
	_holds[h] = {"kind": "bag", "at": at}; swing.held[h] = [at, cage.global_transform.affine_inverse() * c]; h.clasp = Grasp.SHAPE["bar"]; _pin(); Snd.play("cloth%d" % (randi() % 3), bag, 0.0); h.buzz(.35, .04); return true

func _by(a: Vector3, b: Vector3, q: Vector3) -> float: return minf(a.distance_to(q), b.distance_to(q))

func _carry(h: Hand, shut: bool, dt: float) -> void:
	var n: Node3D = _have[h][0]; var kind: String = _have[h][1]; var l: Dictionary = _lamps[_which]
	if h.seen: _settle(n, h.carry() * Grasp.hold(kind, h.left), dt)
	var was: Array = _fast[h]; var now := n.global_transform * (MIDDLE[kind] as Vector3); was[1] = (was[1] as Vector3).lerp((now - (was[0] as Vector3)) / maxf(dt, .001), 1.0 - exp(-dt * 26.0)) if (was[0] as Vector3).distance_to(now) < .5 else Vector3.ZERO; was[0] = now
	if n == radio: var there := _at_hip(); if there and not n.get_meta("there", true): h.buzz(.4, .04)            # you can feel where it goes
	if n == radio: n.set_meta("there", _at_hip())
	if n == hook:
		_eye = n.global_position; _mouth = _eye - n.global_basis.y.normalized() * HOOK; _eye_v = Vector3.ZERO; var i := 1 if _rehook else 0; var r := rings[i]
		if not _hang and (i == 1 or _on == ""):
			var q := _mouth_at(i); var local: Vector3 = (r.get_parent() as Node3D).to_local(_mouth); var flat := Vector2(local.x - r.position.x, local.z - r.position.z).length()
			if _mouth.distance_to(q) < .13 or flat < .11 and absf(local.y - r.position.y) < .5: _ring_y[i] = clampf(local.y + .02, .6, 2.6 if i == 1 else 1.9); _clip("mast" if i == 1 else "lift"); return
	elif n.has_meta("new"):
		if l.state == 1 and head.to_local(n.global_position).distance_to(l.at) < .14: _free(h); _light(n, _which); Snd.play("bulb_in", n, 5.0); h.buzz(.8, .12); return
		if _belting and _belt == null and n.global_position.distance_to(_belt_place().origin) < .17: _free(h); _hang_on(n); return
	if not shut: _dropped(h)

func _hold(h: Hand, shut: bool, dt: float) -> void:
	var q: Dictionary = _holds[h]; var y := (p.global_transform.affine_inverse() * h.real[0]).y
	if q.kind == "lamp":
		var l: Dictionary = _lamps[_which]
		if l.state != 0 or l.old != q.node: _free(h); return
		if shut:
			l.turn += dt / 1.2; (l.old as Node3D).rotation.y = -l.turn * 1.6; h.buzz(.25, .03)
			if l.turn >= 1.0: l.state = 1; var n: Node3D = l.old; _free(h); n.reparent(self); _take(h, n, "bulb"); Snd.play("hook_try", n, -6.0)
			return
		l.turn = 0.0
	elif h == _lead: _up_to = clampf(_up_to + clampf(_lead_y - y, -.12, .12) * GAIN, _low, _high); _lead_y = y
	var gap: float = h.real[0].distance_to((h.pinned as Transform3D).origin) if h.pinned != null and h.seen else 0.0
	if shut and gap < (1.1 if q.kind == "rung" else .34): return
	_free(h); h.buzz(.15, .03)
	if h == _lead:
		_lead = null
		for o in _holds: if _holds[o].kind == "rung": _lead = o; _lead_y = (p.global_transform.affine_inverse() * (o as Hand).real[0]).y

const BAR0 := -1.35                      # the lowest of the bars
const BARS := 36
## The bars up the mast. They are easy to get hold of: anywhere near one will do.
func _grab_bar(h: Hand, c: Vector3) -> bool:
	var q := head.global_transform.affine_inverse() * c
	if absf(q.x - LADDER.x) > .36 or q.z > LADDER.z + (.66 if not _mounted else .32) or q.z < LADDER.z - .22: return false
	var i := clampi(roundi((q.y - BAR0) / RUNG), 0, BARS - 1); var y := BAR0 + RUNG * i; if absf(q.y - y) > .24: return false
	var x := clampf(q.x, LADDER.x - .115, LADDER.x + .115)
	for o in _holds: if _holds[o].kind == "rung" and absf(_holds[o].at.y - y) < .05 and absf(_holds[o].at.x - x) < .13: x = LADDER.x + (-.075 if h.left else .075)
	_holds[h] = {"kind": "rung", "at": Vector3(x, y, LADDER.z)}; h.clasp = Grasp.SHAPE["bar"]; _pin(); Snd.play("grab%d" % (randi() % 3), h.shown[0], 0.0); h.buzz(.6, .05)
	_lead = h; _lead_y = (p.global_transform.affine_inverse() * h.real[0]).y; _get_on(); return true

## One step across, from the floor of the lift to the bars.
var _mounted := false
func _get_on() -> void:
	if _mounted: return
	_mounted = true; body.planted = true; var q := _your.affine_inverse() * p.eye(); _side_to = Vector3(LADDER.x - q.x * .5, 0, -.76 - q.z) if _side_to == Vector3.ZERO else _side_to
	var hy := (_your.affine_inverse() * _hip()).y + _up - TOP
	for i in 2: var k := _bar_for(i, hy); _feet[i] = {"k": k, "was": k, "t": 1.0, "over": 0.0, "off": head.global_transform.affine_inverse() * (body.lean * Vector3(body._foot[i].x, body.ground + .062, body._foot[i].z)) if body._foot[i] != Vector3.INF and body.ground != INF else Vector3.INF}
	body.perch = _step

func _bar_for(i: int, hy: float) -> int: return 2 * roundi((hy - .64 - BAR0 - i * RUNG) / (2.0 * RUNG)) + i
## Your feet find the bars for themselves, one after the other.
func _step(i: int, _hip_now: Vector3, dt: float) -> Vector3:
	var f: Dictionary = _feet[i]; var hy := (head.global_transform.affine_inverse() * _hip_now).y; var want := _bar_for(i, hy)
	if want != f.k and absf(hy - .64 - (BAR0 + RUNG * f.k)) > RUNG * 1.12 and _feet[1 - i].t > .55: f.was = f.k; f.k = want; f.t = 0.0
	var was: float = f.t; f.t = minf(f.t + dt * 3.0, 1.0); if was < .8 and f.t >= .8: Snd.play("rung%d" % (randi() % 4), head.global_transform * Vector3(LADDER.x, BAR0 + RUNG * f.k, LADDER.z), -4.0, "World", 1.0, randf_range(.93, 1.08))
	var u := smoothstep(0.0, 1.0, f.t); var y := lerpf(BAR0 + RUNG * f.was, BAR0 + RUNG * f.k, u)
	var on := Vector3(LADDER.x + (-.085 if i == 0 else .085), y + .078, LADDER.z + .10 + .10 * sin(u * PI))
	if f.get("over", 1.0) < 1.0 and f.off != Vector3.INF: f.over = minf(f.over + dt * (2.4 if i == 0 else 1.7), 1.0); var o := smoothstep(0.0, 1.0, f.over); on = (f.off as Vector3).lerp(on, o) + Vector3(0, .10, .06) * sin(o * PI)          # the first step over, one foot after the other
	return head.global_transform * on

func _grab_rail(k: int, h: Hand, c: Vector3) -> void:
	var best := .085; var pick := []
	for r in _rods:
		if r[4] == "rung": continue
		var n: Node3D = r[0]; var l := n.global_transform.affine_inverse() * c; var q := Geometry3D.get_closest_point_to_segment(l, r[1], r[2]); var d: float = q.distance_to(l) - r[3] * .5
		if d < best: best = d; pick = [n, q, (r[2] - r[1]).normalized()]
	if pick.is_empty(): return
	var n: Node3D = pick[0]; var f := h.frame(h.real); var along := (n.global_basis * (pick[2] as Vector3)).normalized(); var x := f.basis.x.normalized(); if x.dot(along) < 0.0: along = -along
	var b := (Basis(Quaternion(x, along)) if x.dot(along) < .9999 else Basis.IDENTITY) * f.basis; var at: Vector3 = n.global_transform * (pick[1] as Vector3)
	_holds[h] = {"kind": "rail", "node": n, "local": n.global_transform.affine_inverse() * Transform3D(b, at - b * Grasp.BAR)}; h.clasp = Grasp.SHAPE["bar"]; _pin(); Snd.play("grab%d" % (randi() % 3), at, -2.0); h.buzz(.5, .05); _near[k].clear()

## Hands that hold on stay on what they hold.
func _pin() -> void:
	for h: Hand in _holds:
		var q: Dictionary = _holds[h]
		if q.kind == "rung":
			var at: Vector3 = head.global_transform * (q.at as Vector3); var b := _your.basis; var to := b.transposed() * (at - p.eye() - b * Vector3(-.17 if h.left else .17, -.26, .02)); b = b * Basis(Vector3.RIGHT, clampf(atan2(to.y, -to.z), -.9, 1.2) * .8 + .12)
			if h.left: b = b * Basis.from_scale(Vector3(-1, 1, 1))
			h.pinned = Transform3D(b, at - b * Grasp.BAR)
		elif q.kind == "bag": var b := h.frame(h.real).basis; h.pinned = Transform3D(b, cage.global_transform * (swing.place() * (q.at as Vector3)) - b * Grasp.BAR)
		else: h.pinned = (q.node as Node3D).global_transform * (q.local as Transform3D)

## What each hand is close to, and which side of it the hand is on: that is the side it stays on.
var _sides := [{}, {}]
func _feel() -> void:
	for k in 2:
		var h := p.hands[k]; _near[k].clear()
		if not h.seen or _holds.has(h) or _hang: _sides[k].clear(); continue
		var c := (h.real[0] + h.real[11]) * .5; var was: Dictionary = _sides[k]; var inv := {}
		for i in _rods.size():
			var r: Array = _rods[i]; var n: Node3D = r[0]
			if not inv.has(n): inv[n] = n.global_transform.affine_inverse() * c
			var l: Vector3 = inv[n]; var q := Geometry3D.get_closest_point_to_segment(l, r[1], r[2]); var d := q.distance_to(l)
			if d > .27: was.erase(i); continue
			var g := n.global_transform; var out: Vector3 = (g.basis * (l - q)).normalized(); if was.has(i) and (g.basis * (l - q)).dot(was[i]) > -.13: out = was[i]
			var a: Vector3 = g * (r[1] as Vector3); var b: Vector3 = g * (r[2] as Vector3); var along := (b - a).normalized(); out = (out - along * out.dot(along)).normalized(); was[i] = out; _near[k].append([a, along, a.distance_to(b), r[3], out])

func _steel(q: Vector3, skin: float, k: int) -> Vector3:
	var o := Vector3.ZERO; var most := 0.0
	if not _mounted and _your_inv.basis.y.is_finite():
		var l := _your_inv * q; if l.y < skin and l.y > -.4 and absf(l.x) < .56 and absf(l.z) < .56: most = skin - l.y; o = _your.basis.y * most
	for r: Array in (_near[k] as Array):
		var w: Vector3 = q - r[0]; var t: float = w.dot(r[1]); if t < 0.0 or t > r[2]: continue
		w -= r[1] * t; var u: float = w.dot(r[4]); var need: float = r[3] + skin
		if u > need or u < -.17 or (w - r[4] * u).length_squared() > need * need: continue
		if need - u > most: most = need - u; o = r[4] * most
	return o

## How far your head can go.
func _room(e: Vector3, _near_it: float) -> Vector3: var q := _your_inv * e; return _your.basis * (q.clamp(_box.position, _box.end) - q)

# ================================================================ every frame

var _your_inv := Transform3D.IDENTITY
var _shake := 0.0
var _cage_shake := 0.0
var _twang := 0.0
var _ring_was := 0.0
var _cloth: ShaderMaterial
var _cord: ShaderMaterial
var _was_v := 0.0
var _bag_v := Vector3.ZERO
var _bag_lag := Vector3.ZERO
var _clink := 0.0
var _eye := RAIL + Vector3(0, -HOOK, 0)  # the hook: the end the strap is on, and the middle of its mouth
var _eye_v := Vector3.ZERO
var _mouth := RAIL

func _process(dt: float) -> void:
	var left := minf(dt, .4)
	while left > .0001: var q := minf(left, .02); left -= q; _move(q)
	_place(dt)

func _afterwards(dt: float) -> void: _reach(dt); _feel(); _dangle(minf(dt, .05)); _things(minf(dt, .05)); _noise(dt)

func _move(dt: float) -> void:
	_now += dt
	if _loose:
		if not _landed:
			_v += (-9.6 + _v * _v * .0015) * dt; _h += _v * dt
			if _h < .30: _h = .30; _v = 0.0; _landed = true; weather.sparks(0.0); puff.visible = true; _age = 0.0
	else: var gap := _go - _h; var want := clampf(gap * 1.4, -_speed, _speed); want = signf(gap) * maxf(absf(want), .15) if absf(gap) > .003 else 0.0; _v = move_toward(_v, want, dt * (1.6 if absf(want) > absf(_v) else 9.0)); _h = move_toward(_h, _go, absf(_v) * dt) if _v * gap > 0.0 else _h + _v * dt
	if _on_bars: _up += (_up_to - _up) * (1.0 - exp(-dt * 24.0))
	else: _up = _h; _up_to = _h
	_side += (_side_to - _side) * (1.0 - exp(-dt * 5.5))
	# the mast
	if _going: _lean_v += .049 * sin(_lean) * dt
	elif _lean_to > 0.0: _lean_v += ((_lean_to - _lean) * 2.6 - _lean_v * .55) * dt
	_lean += _lean_v * dt
	for i in 4: if _gone[i] >= 0.0: _gone[i] += dt
	_wave(dt)
	_shake = maxf(_shake - dt * 1.6, 0.0); _cage_shake = maxf(_cage_shake - dt * 2.0, 0.0); _twang = maxf(_twang - dt * 3.0, 0.0); _gust = maxf(_gust - dt * .45, 0.0); _age += dt
	if _hang: _swing(dt)

## It sways: slowly, a long way, and never quite the same. A gust gives it a push, and it takes three or four swings to forget it.
func _wave(dt: float) -> void:
	var u := _up / TOP; var a := (.0022 + .0165 * u * u) * (1.0 + 2.9 * _storm) * smoothstep(4.0, 60.0, _up)
	var still := .24 if not _going else 2.0
	if _going: a *= 1.0 - smoothstep(.14, .22, _lean)                # once it goes over it goes one way, without swinging about
	for i in 2:
		var w := 1.16 + .17 * i; var was := _sway_v[i]
		_sway_v[i] += (a * [.65, 1.0][i] * w * w * (.24 * sin(_now * w + i * 1.9) * (1.0 + .45 * sin(_now * .19 + i * 2.1)) - [.0, .22][i] * _storm) - _sway[i] * w * w - _sway_v[i] * still * w) * dt
		if was * _sway_v[i] < 0.0 and absf(_sway[i]) > .022 and not _hang:      # as far as it goes: this is where it groans
			_groan(randi() % 5, lerpf(-3.0, 4.0, clampf(absf(_sway[i]) / .09, 0.0, 1.0))); for h: Hand in _holds: h.buzz(.3, .12)
	_sway = (_sway + _sway_v * dt).limit_length(.17)

func _noise(dt: float) -> void:
	# steel under load is never quiet
	_creak -= dt * _busy
	if _creak < 0.0:
		if _up > 8.0 and randf() < .72: _groan(randi() % 5, lerpf(-4.0, 3.0, _up / TOP) + 2.0 * _storm)
		_creak = randf_range(3.2, 6.5) / (1.0 + _storm * .8 + absf(_v if not _loose else 0.0) * .08) if _up > 8.0 else 2.0
	var at := radio.global_transform * (MIDDLE.radio as Vector3); var ear := p.cam.global_transform.affine_inverse() * at; var close := 1.0 - smoothstep(.13, .42, Vector3(absf(ear.x) - .0875, ear.y, ear.z).length())
	var talks := _talk != null and is_instance_valid(_talk.player) and _talk.player.playing; var want := -close * (12.0 if talks else 5.0) if _held(radio) else 0.0
	if talks: want = minf(want, -7.0 * _storm)
	_hush = lerpf(_hush, want, 1.0 - exp(-dt * (9.0 if want < _hush else 2.5))); Snd.duck(minf(_hush, _still))
	if not _over and _h > TOP - 1.0 and not _mounted and (_your_inv * p.eye()).z < -.42: _over = true; _groan(0, 6.0); Snd.play("cloth0", null, -6.0, "Body"); _shake = .35; p.pulse = maxf(p.pulse, 104.0)

func _tilt() -> Basis: return Basis(Vector3.UP.cross(FALL).normalized(), _lean) * Basis(Vector3.BACK, _sway.x) * Basis(Vector3.RIGHT, _sway.y)

## Your own upright goes with whatever you stand on, so it is the horizon that tips.
func _level(b: Basis, about: Vector3) -> void:
	var g := p.global_transform; var was := _you.transposed(); var z := was * g.basis.z; z.y = 0.0; z = z.normalized(); var flat := Basis(Vector3.UP.cross(z), Vector3.UP, z)
	p.global_transform = Transform3D(b * flat, about + b * (was * (g.origin - about))); _you = b

func _anchor() -> Vector3: return Vector3(0, TOP + _ring_y[1], 0) + FLOOR + MAST_WIRE
## You, on the end of a strap that is fixed to something that is falling.
func _swing(dt: float) -> void:
	var turn := _tilt(); var spin := Vector3.UP.cross(FALL).normalized() * _lean_v; var a := Vector3(0, -9.81, 0) - _cv * _cv.length() * .0024
	if not _torn:
		var r := turn * _anchor(); var d := r - _c; var L := d.length(); var n := d / L; var v := spin.cross(r)
		if L > STRAP: a += n * ((L - STRAP) * 260.0 - (_cv - v).dot(n) * 9.0)
		# You go round the side of the bars, and hang in front of them. Whatever swings at you, you fend it off
		var q := turn.inverse() * _c - Vector3(0, TOP, 0) - FLOOR; var w := turn.inverse() * (_cv - v); var f := Vector3.ZERO
		if q.x > -.26: f.x = -(q.x + .26) * 60.0 - w.x * 6.0
		if q.x < -.12 and q.z > -1.50: f.z = -(q.z + 1.50) * 90.0 - w.z * 7.0
		elif q.x >= -.12 and q.z < -.72 and q.z > -1.14: f.z = (-.72 - q.z) * 60.0 - minf(w.z, .3) * 8.0
		a += turn * f - (_cv - spin.cross(_c)) * 2.6              # and the air and the strap take the swing out of it: you go down with the mast, not round it
	_cv += a * dt; _c += _cv * dt

## Puts the world where it belongs round you.
func _place(dt: float) -> void:
	var turn := _tilt(); var here := Vector3(0, _up, 0) + FLOOR + _side
	if _hang: _level(Basis(_you.get_rotation_quaternion().slerp(Quaternion.IDENTITY, 1.0 - exp(-dt * 1.7))), p.eye()); _foot = p.eye() + _you * Vector3(0, -.40, -.06) - _c
	else: _level(turn, Vector3.ZERO); _foot = -(turn * here)
	var j := Vector3(sin(_now * 61.0), cos(_now * 53.0), sin(_now * 47.0)) * .0040 * _shake + turn.y * .010 * _shake * sin(_now * 22.0); var m := Transform3D(turn, _foot + j); mast.transform = m
	_your = m * Transform3D(Basis.IDENTITY, Vector3(0, _up, 0) + FLOOR); _your_inv = _your.affine_inverse(); guide.transform = _your
	var bent := Basis.IDENTITY if not _landed else Basis(Vector3(.4, 0, 1).normalized(), .22) * Basis.from_scale(Vector3(1.15, .30, 1.10))
	cage.transform = m * Transform3D(bent, Vector3(0, _h, 0) + FLOOR); cage.position += Vector3(sin(_now * 71.0), cos(_now * 63.0), sin(_now * 57.0)) * .010 * _cage_shake
	land.position = _foot; puff.position = _foot + FLOOR + Vector3(0, 3.0, 0); body.lean = _you
	var tip := turn * Vector3(0, 306.0, 0); var low := tan(.30 - .17 * _dusk); var shade := Vector2(tip.x, tip.z) + Vector2(.459, -.888) * tip.y / low
	outside.set_shader_parameter("foot", _foot); outside.set_shader_parameter("shade", shade); outside.set_shader_parameter("now", _now); lattice.set_shader_parameter("bow", _bow()); stays.set_shader_parameter("bow", _bow())
	stays.set_shader_parameter("mast", m); stays.set_shader_parameter("foot", _foot); stays.set_shader_parameter("gone", _gone); wire.set_shader_parameter("slide", _up); for t in _tracks: t.set_shader_parameter("slide", _up)
	weather.tick(minf(dt, .1), _cv if _hang else turn * Vector3(0, _v if not _on_bars else 0.0, 0)); var fl := weather.flash
	for a in _air: a.set_shader_parameter("dusk", _dusk); a.set_shader_parameter("storm", _storm); a.set_shader_parameter("pour", weather.amount); a.set_shader_parameter("flash", fl)
	var k := (1.0 - smoothstep(.35, .95, _dusk)) * (1.0 - .88 * _storm); sun.light_energy = 2.0 * k; sun.visible = k > .02; env.ambient_light_color = Color(.44, .52, .66).lerp(Color(.26, .32, .44), _dusk).lerp(Color(.80, .88, 1.0), minf(fl, 1.0)); env.ambient_light_energy = 1.0 + 3.2 * fl
	rope.visible = not _loose; rope.scale.y = clampf(TOP + 5.78 - _h - 2.34, .01, 26.0)
	for i in 2: rings[i].position.y = (_ring_y[i] if i == 1 or _on != "mast" else _ring_was - _up)
	_pin()

func _bow() -> Vector3: return Vector3(FALL.x, 0, FALL.z) * (-14.0 * smoothstep(.2, 1.3, _lean) + .35 * sin(_now * 1.7) * _storm)

func _drop_you() -> void:
	_c = p.eye() + _you * Vector3(0, -.40, -.06) - _foot; _cv = (Vector3.UP.cross(FALL).normalized() * _lean_v).cross(_tilt() * _anchor()) + FALL * .4 + Vector3(0, .5, 0); _hang = true; p.walls = Callable(); body.perch = Callable(); body.ground = INF; body.boat = null; body.kick = 2.2; _buzz(1.0, .4)

func _chest() -> Vector3: return _hip() + body.face * Vector3(0, .15, -.136)
func _mouth_at(i: int) -> Vector3: return rings[i].global_transform * (RING.normalized() * .046 + Vector3(0, -.036, 0))

## The hook hangs from whatever its mouth is over, and the strap pulls at the other end. With nothing in its mouth it hangs from the strap.
func _dangle(dt: float) -> void:
	if _held(hook): return
	var chest := _chest(); var axis: Vector3; var g := Vector3(0, -9.81, 0) if not _hang or _torn else (chest - _eye).normalized() * 25.0
	if _on != "" or not _been:
		var i := 1 if _on == "mast" else 0; var to := _mouth_at(i) if _on != "" else gate.global_transform * (RAIL - gate.position); axis = (rings[i].global_basis * RING).normalized() if _on != "" else cage.global_basis.x
		var pull := chest - _eye; var L := pull.length(); _eye_v += (g + pull / L * (1.6 if L < STRAP * .97 else 90.0)) * dt; _eye_v *= exp(-dt * 3.2); _eye += _eye_v * dt; _mouth = _mouth.lerp(to, 1.0 - exp(-dt * 10.0)) if _mouth.distance_to(to) < .6 else to
		var d := (_eye - _mouth).normalized(); _eye = _mouth + d * HOOK; _eye_v -= d * _eye_v.dot(d)
	else:
		axis = body.face.z; var to := chest + body.face * Vector3(.03, -.54, -.15); _eye_v += ((to - _eye) * 90.0 - _eye_v * 9.0) * dt; _eye += _eye_v * dt; _mouth += Vector3(0, -9.81, 0) * dt * .35 - _eye_v * dt * .4; _mouth = _eye + (_mouth - _eye).normalized() * HOOK
	var y := (_eye - _mouth).normalized(); var z := (axis - y * axis.dot(y)).normalized(); if z.dot(hook.global_basis.z) < 0.0: z = -z
	var was := hook.global_basis.orthonormalized(); var b := Basis(y.cross(z), y, z); b = Basis(was.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), 1.0 - exp(-dt * 24.0))); hook.global_transform = Transform3D(b, _mouth + b.y * HOOK)

var _been := false                       # it has left the rail
var _age := 0.0
func _things(dt: float) -> void:
	if _on != "" or _held(hook): _been = true
	if _reel >= 0.0: _reel_in(dt)
	elif not _held(radio): _settle(radio, _hip_place(), dt)
	var ca := pouch.global_transform * Vector3(0, -.006, -.016) if pouch.is_inside_tree() else Vector3.ZERO; var cb := radio.global_transform * Vector3(0, -.001, -.0165); curl.visible = pouch.visible and radio.visible and not _hang and ca.distance_to(cb) > .03 and ca.distance_to(cb) < 1.6
	if curl.visible: _curl.set_shader_parameter("a", ca); _curl.set_shader_parameter("b", cb)
	if _belt != null: _settle(_belt, _belt_place(), dt)
	loop.global_transform = _belt_place(); pouch.global_transform = _hip_place(); var tie := loop.global_position + body.face * Vector3(0, .004, .030); var belt := _hip() + body.face * Vector3(-.128, .052, -.075); strap_.global_transform = Transform3D(Basis.looking_at(belt - tie, body.face.y) * Basis.from_scale(Vector3(1, 1, belt.distance_to(tie))), (belt + tie) * .5); plate.global_transform = Transform3D(body.face, _chest())
	# the ring slides up the wire with you
	if _on == "lift": _ring_y[0] = lerpf(_ring_y[0], clampf((_your_inv * _chest()).y + .26, .9, 1.7), 1.0 - exp(-dt * 3.0))
	elif _on == "mast" and not _hang: _ring_y[1] = lerpf(_ring_y[1], clampf(head.to_local(_chest()).y + .30, -1.0, BAR0 + RUNG * (BARS - 1)), 1.0 - exp(-dt * 6.0))
	# the strap, from your chest to the hook
	var a := _chest(); var b := hook.global_transform * Vector3(0, .012, 0); var pts := PackedVector3Array(); var limp := _torn
	if limp: b = a + (Vector3(0, .55, 0) + Vector3(sin(_now * 11.0), 0, cos(_now * 9.0)) * .22)
	var L := a.distance_to(b); var sag := sqrt(maxf(STRAP * STRAP - L * L, 0.0)) * .42 * (0.0 if limp else 1.0)
	for i in 16: var t := i / 15.0; pts.append(a.lerp(b, t) + Vector3(0, -4.0 * sag * t * (1.0 - t), 0) + (Vector3(sin(_now * 9.0 + t * 7.0), 0, cos(_now * 8.0 + t * 6.0)) * (.09 * t if limp else .010 * _storm * sin(t * PI))))
	strap.set_shader_parameter("pts", pts); strap.set_shader_parameter("across", body.face.x)
	_swing_bag(dt)
	for n in frays: n.rotation.z = sin(_now * 34.0 + n.get_index()) * .12 * _twang
	# what you let fall
	for q in _drops.duplicate():
		var n: Node3D = q[0]; q[2] += (Vector3(0, -9.81, 0) + Vector3(-.5, 0, -.4) * _storm) * dt; q[1] += q[2] * dt; n.global_position = _foot + q[1]; n.rotation += (q[3] as Vector3) * dt
		if not _on_bars and not _loose:                       # on the floor of the lift it bounces once, and rolls out at the front
			var c := cage.global_transform.affine_inverse() * n.global_position
			if c.y < .035 and c.y > -.30 and absf(c.x) < .52 and c.z > -.55 and c.z < .52: c.y = .036; n.global_position = cage.global_transform * c; q[1] = n.global_position - _foot; q[2] = cage.global_basis * Vector3(clampf(-c.x, -.3, .3), .9, -1.5 - c.z); Snd.play("bulb_clink%d" % (randi() % 3), n, 2.0)
		if q[1].y < .1: _drops.erase(q); n.visible = false; _smash(n)
	# the new lamps: dim, bright, dim, and never quite together
	for i in 2:
		var l: Dictionary = _lamps[i]; if l.lit == null: continue
		var e := .5 + .5 * sin(_now * (2.1 + .13 * i) - 1.0 - i * 1.7); e = smoothstep(.2, .8, e) * .85 + .15; _shine(l.lit, e); l.light.light_energy = 2.2 * e; (l.glow.material_override as ShaderMaterial).set_shader_parameter("power", .55 * e)
	if puff.visible: (puff.material_override as ShaderMaterial).set_shader_parameter("age", _age)
	if absf(_wet_now - weather.amount) > .01:
		_wet_now = weather.amount; for q in _wet: q[0].roughness = lerpf(q[1], .34, _wet_now); q[0].albedo_color = (q[2] as Color).lerp((q[2] as Color) * .58, _wet_now)
var _wet_now := 0.0

## The bag of bulbs hangs from the railing by a cord. It feels what the lift does, the wind, and your hands.
func _swing_bag(dt: float) -> void:
	var c := cage.global_transform; var inv := c.basis.inverse(); var up := clampf((_v - _was_v) / maxf(dt, .001), -9.8, 14.0); _was_v = _v
	var wind := Vector3(sin(_now * .83) + .5 * sin(_now * 2.1 + 1.0), 0, cos(_now * .71) + .4 * sin(_now * 2.7)) * (.16 + 1.1 * _storm + 2.2 * _gust) * (1.0 if not _landed else 0.0)
	var jolt := Vector3(sin(_now * 41.0), sin(_now * 47.0) * .5, cos(_now * 37.0)) * (7.0 * _cage_shake + 5.0 * _shake)
	var pull := inv * (Vector3(0, -9.81 - up, 0) + wind + jolt + Vector3(-_sway_v.x, 0, _sway_v.y) * 9.0)
	swing.pushes.clear()
	for h in p.hands:
		if swing.held.has(h): swing.held[h][1] = c.affine_inverse() * (h.frame(h.real) * Grasp.BAR); continue
		if not h.seen or _have.has(h) or _holds.has(h) or _hang: continue
		if h.shown[11].distance_to(bag.global_position) > .55: continue
		for i in [0, 8, 13, 18, 23]: swing.pushes.append([c.affine_inverse() * h.shown[i], .012, h.speed])
		swing.pushes.append([c.affine_inverse() * ((h.shown[0] + h.shown[11]) * .5), .028, h.speed])
	swing.tick(dt, pull, .55 if swing.held.is_empty() else 3.0)
	var at := swing.place(); bag.transform = at * Transform3D(Basis(Vector3.UP, BAG_TURN), Vector3(0, -HANDLE, 0))
	# the cloth comes after, and the glass in it knocks together
	var v := (swing.v[1] + swing.v[2] + swing.v[3]) / 3.0; var knock := (v - _bag_v).length() / maxf(dt, .001); _bag_v = v; _clink -= dt; var back := Basis(Vector3.UP, -BAG_TURN) * at.basis.transposed()
	_bag_lag = _bag_lag.lerp((back * v * -.055).limit_length(.030), 1.0 - exp(-dt * 11.0)); _cloth.set_shader_parameter("lag", Vector3(_bag_lag.x, 0, _bag_lag.z))
	if knock > 26.0 and _clink < 0.0 and fresh.size() > 1 and _now > 1.0: _clink = randf_range(.16, .4); Snd.play("bulb_clink%d" % (randi() % 3), bag, clampf(-20.0 + knock * .16, -18.0, -4.0), "World", .8, randf_range(.93, 1.08))
	for n in fresh: var l: Transform3D = n.get_meta("lies"); if not n.position.is_equal_approx(l.origin) and n.position.distance_to(l.origin) > .03: continue; n.basis = Basis(Vector3.BACK, _bag_lag.x * -1.6) * Basis(Vector3.RIGHT, _bag_lag.z * 1.6) * l.basis
	var grip := [Vector4.ZERO, Vector4.ZERO]; var i := 0
	for h in swing.held: var q: Vector3 = Basis(Vector3.UP, -BAG_TURN) * ((swing.held[h][0] as Vector3) + Vector3(0, HANDLE, 0)); grip[i] = Vector4(q.x / WIDE, q.y, q.z / WIDE, 1.0 if q.y < 0.0 else 0.0); i += 1
	_cloth.set_shader_parameter("pull_a", grip[0]); _cloth.set_shader_parameter("pull_b", grip[1])
	_cord.set_shader_parameter("pts", _cord_pts(at))

## A ring of cord: over the railing, down, through under both handles, and up again. When the bag is lifted it goes slack.
func _cord_pts(at: Transform3D) -> PackedVector3Array:
	var o := PackedVector3Array(); var low := at.origin; var along := (at.basis * (Basis(Vector3.UP, BAG_TURN) * Vector3.RIGHT)).normalized(); var side := along.cross(Vector3.UP).normalized(); if side.x < 0.0: side = -side
	var span := TIED.distance_to(low); var slack := sqrt(maxf(pow(CORD + .021, 2.0) - span * span, 0.0)) * .55; var down := (low - TIED).normalized()
	for i in 10: var a := deg_to_rad(lerpf(200.0, -20.0, i / 9.0)); o.append(TIED + Vector3(cos(a), sin(a), 0) * .0215 + Vector3(0, 0, lerpf(-.004, .004, i / 9.0)))
	for i in 3: var t := (i + 1) / 4.0; o.append((TIED + Vector3(.0202, -.0074, .004)).lerp(low + side * .010, t) + (Vector3(1, -.5, 0).normalized()) * slack * sin(t * PI))
	for i in 8: var a := PI * i / 7.0; o.append(low + side * cos(a) * .0105 + down * sin(a) * .0105)
	for i in 3: var t := (i + 1) / 4.0; o.append((low - side * .010).lerp(TIED + Vector3(-.0202, -.0074, -.004), t) + Vector3(-1, -.5, 0).normalized() * slack * sin(t * PI))
	return o

func _make_bag() -> void:
	bag = Node3D.new(); cage.add_child(bag); _cloth = _shader("bag", "canvas", false); Build.model(bag, "bag", _cloth).scale = Vector3(WIDE, 1, WIDE); swing = Swing.new(); swing.setup(TIED, CORD, HANDLE + .20, .055, AABB(Vector3(-.142, -HANDLE - .30, -.142), Vector3(.284, .30, .284)))
	swing.bounds = func(q: Vector3) -> Vector3:          # the railing it hangs from, and the one below it
		var out := Vector3.ZERO
		for r in [[1.10, .030], [.56, .05]]: var d := Vector2(q.x + .52, q.y - (r[0] as float)); var l := d.length(); if l < r[1] and l > .0001: d *= ((r[1] as float) - l) / l; out += Vector3(d.x, d.y, 0)
		return out
	for i in 3: var n := _make_lamp(0.0); n.set_meta("new", true); bag.add_child(n); var a := TAU * i / 3.0 + .4; n.position = Vector3(cos(a) * .064, -.176 - .012 * i, sin(a) * .064); n.rotation = Vector3(sin(a) * .06, i * 2.0, -cos(a) * .06); n.set_meta("lies", n.transform); fresh.append(n)
	# the cord, and the knot in it
	_cord = _shader("rope_loop", "", false); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var N := 96; var M := 7
	for i in N + 1: for j in M + 1: st.set_normal(Vector3.UP); st.set_tangent(Plane(1, 0, 0, 1)); st.set_uv(Vector2(j / float(M), i / float(N))); st.add_vertex(Vector3.ZERO)
	for i in N: for j in M: var a := i * (M + 1) + j; for q in [0, 1, M + 2, 0, M + 2, M + 1]: st.add_index(a + q)
	var c := MeshInstance3D.new(); c.mesh = st.commit(); c.material_override = _cord; c.custom_aabb = AABB(TIED - Vector3.ONE * .2, Vector3.ONE * .4); cage.add_child(c)
	var tie := Mat.plain(Color(.40, .35, .26), .92); var knot := Node3D.new(); cage.add_child(knot); knot.position = TIED + Vector3(.0225, .004, 0)
	for q in [[Vector3(0, 0, 0), Vector3(.35, .2, 1.3)], [Vector3(.002, -.003, .001), Vector3(1.2, .5, .2)]]: var t := TorusMesh.new(); t.inner_radius = .0025; t.outer_radius = .0098; t.rings = 14; t.ring_segments = 8; Build.mesh(knot, t, q[0], tie).rotation = q[1]
	var end := Vector3(.004, -.004, .004)
	for i in 4: var to := end + Vector3(.0045 - .002 * i, -.010, .003); Build.tube(knot, end, to, .0036, tie, 7); end = to
	Build.merge(knot); swing.tick(.02, Vector3(0, -9.81, 0))

func _smash(n: Node3D) -> void:
	Snd.play("squelch", radio, -4.0); Snd.play("bulb_smash", radio, 0.0); await wait(.35); _smashed += 2 if n.has_meta("new") else 1

# ================================================================ building it

var plate: Node3D                        # where the strap is made fast to you
var loop: Node3D                         # on your belt, for the bulb
var _hivis: StandardMaterial3D
var _by_belt := [false, false]

func _shader(id: String, tex := "", airy := true) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://episodes/warning_light/%s.gdshader" % id)
	if tex != "": for k in ["a", "n", "r"]: m.set_shader_parameter("tex_" + k, load("res://art/%s_%s.png" % [tex, k]))
	if airy: _air.append(m)
	return m

func _build() -> void:
	process_priority = -5; var we := WorldEnvironment.new(); env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(.44, .52, .66); env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_white = 5.0; env.tonemap_exposure = 1.12; we.environment = env; add_child(we)
	sun = DirectionalLight3D.new(); sun.light_color = Color(1, .74, .46); sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance = 6.0; sun.shadow_bias = .03; add_child(sun); sun.look_at_from_position(Vector3(-.459, .30, .888), Vector3.ZERO)
	outside = _shader("outside"); outside.render_priority = -100; outside.set_shader_parameter("land", load("res://art/land_a.png")); outside.set_shader_parameter("cloud", load("res://art/cloud.png"))
	var ball := SphereMesh.new(); ball.radius = 2900.0; ball.height = 5800.0; ball.radial_segments = 32; ball.rings = 16; var sky := Build.mesh(self, ball, Vector3.ZERO, outside); sky.extra_cull_margin = 6000.0; sky.set_script(load("res://episodes/slack_water/follow.gd")); sky.set("ear", p)
	# on the ground
	land = preload("res://episodes/warning_light/land.gd").new(); add_child(land); land.setup(_shader, outside)
	# the mast
	mast = Node3D.new(); add_child(mast); lattice = _shader("mast", "mast"); for m: MeshInstance3D in Build.model(mast, "mast", lattice).find_children("*", "MeshInstance3D", true, false): m.extra_cull_margin = 40.0
	stays = _shader("stay"); _make_stays()
	head = Node3D.new(); mast.add_child(head); head.position = Vector3(0, TOP, 0) + FLOOR; guide = Node3D.new(); add_child(guide); _make_head()
	_make_footing(); cage = Node3D.new(); add_child(cage); _make_cage()
	hook = Node3D.new(); add_child(hook); Build.model(hook, "hook", _yellow()).scale = Vector3.ONE * 1.35; hook.global_position = RAIL; strap = ShaderMaterial.new(); strap.shader = load("res://episodes/warning_light/strap.gdshader"); strap.set_shader_parameter("tex_a", load("res://art/strap_a.png")); strap.set_shader_parameter("tex_n", load("res://art/strap_n.png")); strap.set_shader_parameter("metres", STRAP); strap.set_shader_parameter("wide", .034); _strap_mesh()
	body = SeaBody.new(); add_child(body); body.setup(p); body.ground = 0.0
	var leather := Mat.plain(Color(.07, .05, .035), .8); radio = _make_radio(); pouch = _make_pouch(); _make_curl(); loop = Node3D.new(); add_child(loop); _hivis = Mat.plain(Color(1.0, .27, .03), .75); _hivis.emission_enabled = true; _hivis.emission = Color(1.0, .30, .05); _hivis.emission_energy_multiplier = .12; var strip := Mat.plain(Color(.78, .80, .78), .28, .2)
	for q in [[0.0, .0265, .0340, 2.4, _hivis], [0.0, .0268, .0346, .7, strip]]: var t := TorusMesh.new(); t.inner_radius = q[1]; t.outer_radius = q[2]; t.rings = 22; t.ring_segments = 8; Build.mesh(loop, t, Vector3(0, .012 + (q[0] as float), 0), q[4]).scale.y = q[3]
	Build.box(loop, Vector3(.034, -.034, 0), Vector3(.006, .105, .034), _hivis); Build.box(loop, Vector3(.0374, -.034, 0), Vector3(.0010, .105, .010), strip); Build.merge(loop)
	strap_ = Node3D.new(); add_child(strap_); for q in [[0.0, .034, .0045, _hivis], [.0026, .010, .0008, strip]]: Build.box(strap_, Vector3(0, q[0], 0), Vector3(q[1], q[2], 1.0), q[3])      # and what it is sewn to
	plate = Node3D.new(); add_child(plate); var steel := Mat.plain(Color(.40, .40, .40), .38, .8); Build.box(plate, Vector3(0, 0, .006), Vector3(.062, .070, .010), leather); var d := TorusMesh.new(); d.inner_radius = .018; d.outer_radius = .026; d.rings = 20; d.ring_segments = 8; Build.mesh(plate, d, Vector3(0, -.004, -.006), steel).basis = Basis(Vector3.RIGHT, PI * .5 - .5); Build.merge(plate)
	puff = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(9, 9); puff.mesh = q; var pm := _shader("puff"); pm.set_shader_parameter("cloud", load("res://art/cloud.png")); puff.material_override = pm; puff.extra_cull_margin = 60.0; puff.visible = false; add_child(puff)
	weather = Weather.new(); add_child(weather); weather.setup(self)
	for o: Node in land.find_children("*", "GeometryInstance3D", true, false): (o as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for o in [sky, puff]: o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 2: p.hands[k].balance(Vector3(1.75, 1.66, 1.60)); p.hands[k].walls = _steel.bind(k); p.hands[k].hit.connect(func(at: Vector3, fast: float): if fast > .35: Snd.play("grab%d" % (randi() % 3), at, linear_to_db(clampf(fast, .1, 1.6)) - 10.0))
	late = Late.new(); late.f = _afterwards; late.process_priority = 5; add_child(late)

func _yellow() -> StandardMaterial3D: var m := Mat.baked("zinc", .5).duplicate() as StandardMaterial3D; m.albedo_color = Color(1.9, 1.25, .10); m.metallic = .15; return m
func _zinc(c := Color(1, 1, 1), scale := 1.0) -> StandardMaterial3D: var m := Mat.baked("zinc", .8).duplicate() as StandardMaterial3D; m.albedo_color = c; m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * scale; _wet.append([m, m.roughness, c]); return m
## A round bar that hands know about. drawn is what it looks like, on is the thing it moves with.
func _rod(drawn: Node3D, on: Node3D, a: Vector3, b: Vector3, r: float, m: Material, kind := "rail", sides := 10) -> void:
	_rods.append([on, a, b, r, kind]); if m != null: Build.tube(drawn, a, b, r, m, sides)

func _make_stays() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 28; var base := 0; var legs := [Vector3(-.6, 0, .9), Vector3(-.6, 0, -.9), Vector3(.96, 0, 0)]
	for k in 3:
		for lev in 4:
			var far: Vector3 = BACK[k] * (108.0 if lev < 2 else 196.0); var leg: Vector3 = legs[k]
			for i in n + 1: for s in 2: st.set_color(Color(leg.x * .5 + .5, leg.z * .5 + .5, 0)); st.set_normal(Vector3.UP); st.set_uv(Vector2(s, i / float(n))); st.set_uv2(Vector2(lev, [1.0, -1.0, 0.0][k]));          # the one that goes past the bars is made fast below them: you never climb through it st.add_vertex(far)
			for i in n: for q in [0, 1, 2, 1, 3, 2]: st.add_index(base + i * 2 + q)
			base += (n + 1) * 2
	var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = stays; o.custom_aabb = AABB(Vector3(-400, -400, -400), Vector3(800, 800, 800)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)

func _ring(to: Node3D, at: Vector3, m: Material) -> Node3D:
	var n := Node3D.new(); to.add_child(n); n.position = at; var d := RING.normalized(); var t := TorusMesh.new(); t.inner_radius = .0195; t.outer_radius = .0275; t.rings = 26; t.ring_segments = 10
	var o := Build.mesh(n, t, d * .046, m); o.basis = Basis(d, d.cross(Vector3.UP), Vector3.UP); Build.tube(n, Vector3(0, -.040, 0), Vector3(0, .040, 0), .0165, m, 16); for y in [-.036, .036]: Build.tube(n, Vector3(0, y - .005, 0), Vector3(0, y + .005, 0), .021, m, 16)
	Build.box(n, d * .018, Vector3(.012, .030, .012), m); Build.merge(n); return n

## The top of the mast, laid out as if the cage floor, at three hundred metres, were at its origin.
func _make_head() -> void:
	var z := _zinc(Color(1, 1, 1), 2.0); var red := _zinc(Color(1.25, .17, .09), 2.0); red.metallic = .1; var y1 := _zinc(Color(1.5, 1.0, .16), 2.0); y1.metallic = .1; var fixed := Node3D.new(); head.add_child(fixed); var black := Mat.plain(Color(.05, .05, .05), .5)
	# the first lamp, on an arm off the near leg
	var leg := Vector3(.65, .94, -.9); var s: Vector3 = SOCKETS[0]
	Build.tube(fixed, leg, Vector3(s.x + .02, s.y - .10, s.z), .019, z, 10); Build.tube(fixed, leg + Vector3(0, -.42, 0), Vector3(.10, .955, -.94), .013, z, 8)
	for i in 4: Build.tube(fixed, leg + Vector3(-.02, .02, .02), leg.lerp(s + Vector3(0, -.09, 0), (i + 1) / 4.0) + Vector3(0, -.024, 0), .0045, Mat.plain(Color(.03, .03, .03), .7), 6)
	for y in [.5, 1.45]: Build.box(fixed, Vector3(.65, y, -.9), Vector3(.13, .07, .13), z)
	# the bars
	var foot := BAR0 - .16; var lid := BAR0 + RUNG * (BARS - 1) + .20
	for x in [-.18, .18]: _rod(fixed, head, Vector3(LADDER.x + x, foot, LADDER.z), Vector3(LADDER.x + x, lid, LADDER.z), .0195, y1, "stile", 12)
	for i in BARS:
		var y := BAR0 + RUNG * i; _rod(fixed, head, Vector3(LADDER.x - .18, y, LADDER.z), Vector3(LADDER.x + .18, y, LADDER.z), .0145, z, "rung", 10)
		for x in [-.156, .156]: Build.tube(fixed, Vector3(LADDER.x + x - .005, y, LADDER.z), Vector3(LADDER.x + x + .005, y, LADDER.z), .0175, z, 10)
	for i in 5: var y := -.9 + 1.5 * i; Build.tube(fixed, Vector3(.65, y, -.9), Vector3(LADDER.x + .18, y, LADDER.z), .013, z, 8); Build.tube(fixed, Vector3(.65, y, -.9), Vector3(LADDER.x - .18, y + .02, LADDER.z - .02), .013, z, 8); Build.box(fixed, Vector3(.65, y, -.9), Vector3(.12, .06, .12), z)
	# from the end of the lattice they go on up a single pole
	var pole := Vector3(LADDER.x, 0, LADDER.z - .13); Build.tube(fixed, pole + Vector3(0, 3.7, 0), pole + Vector3(0, 9.41, 0), .042, red, 18); Build.tube(fixed, pole + Vector3(0, 9.41, 0), pole + Vector3(0, 9.44, 0), .050, z, 18)
	for y in [3.8, 5.0, 5.9]: Build.tube(fixed, Vector3(.65, y, -.9), pole + Vector3(0, y, 0), .022, z, 10); Build.box(fixed, pole + Vector3(0, y, 0), Vector3(.12, .09, .12), z)
	for i in 5: var y := 4.4 + 1.05 * i; for x in [-.18, .18]: Build.tube(fixed, pole + Vector3(0, y, 0), Vector3(LADDER.x + x, y, LADDER.z), .011, z, 8)
	s = SOCKETS[1]; Build.tube(fixed, pole + Vector3(0, 9.32, 0), Vector3(s.x, s.y - .10, s.z), .019, z, 10); Build.tube(fixed, pole + Vector3(.03, 3.9, .045), pole + Vector3(.03, 9.31, .045), .0060, Mat.plain(Color(.03, .03, .03), .7), 6)
	for q: Vector3 in SOCKETS: Build.tube(fixed, q + Vector3(0, -.115, 0), q + Vector3(0, -.03, 0), .034, z, 14); Build.tube(fixed, q + Vector3(0, -.035, 0), q + Vector3(0, -.002, 0), .046, black, 18)
	# the wire beside them
	var cab := Mat.baked("cable", 1.0).duplicate() as StandardMaterial3D; cab.uv1_scale = Vector3(1, 6, 1); var w := MAST_WIRE; var fine := cab.duplicate() as StandardMaterial3D; fine.uv1_scale = Vector3(1, 120, 1); _rod(fixed, head, w + Vector3(0, foot, 0), w + Vector3(0, lid - .05, 0), .0065, fine, "wire", 8)
	for y in [foot + .02, lid - .06]: Build.box(fixed, Vector3((w.x + LADDER.x + .18) * .5, y, (w.z + LADDER.z) * .5), Vector3(.13, .030, .05), z)
	# the end of the lattice, and the wheel the lift hangs from
	Build.box(fixed, Vector3(1.25, 6, 0), Vector3(1.5, .08, 1.7), z); Build.tube(fixed, Vector3(1.25, 6, 0), Vector3(1.25, 7.3, 0), .05, red, 12); Build.box(fixed, Vector3(.50, 5.93, 0), Vector3(1.35, .10, .08), z); Build.box(fixed, Vector3(-.02, 5.83, 0), Vector3(.05, .16, .12), z); Build.tube(fixed, Vector3(0, 5.80, -.022), Vector3(0, 5.80, .022), .105, Mat.plain(Color(.10, .10, .10), .45, .6), 24)
	# where the top stay is made fast, and the strands coming off it
	var a := Vector3(.65, 5.0, .9); Build.box(fixed, a, Vector3(.15, .22, .15), z); var way: Vector3 = (BACK[0] * 196.0 + Vector3(0, -305, 0) - Vector3(-.6, 0, .9)).normalized()
	Build.tube(fixed, a, a + way * .34, .036, z, 12); Build.merge(fixed)
	var r := RandomNumberGenerator.new(); r.seed = 9; var bright := Mat.plain(Color(.55, .55, .53), .35, .8)
	for i in 14:
		var n := Node3D.new(); head.add_child(n); n.position = a + way * (.40 + .035 * (i % 5)); var ang := r.randf() * TAU; var x := way.cross(Vector3.RIGHT).normalized(); var out := x * cos(ang) + way.cross(x) * sin(ang); var q := out * .016; var dir := (way * .7 + out * .5).normalized()
		for j in 9: var e := q + dir * .030; Build.tube(n, q, e, .0022, bright, 5); q = e; dir = (dir + out * .32 - way * .20 * j * .35).normalized()
		Build.merge(n); n.visible = false; frays.append(n)
	for i in 2:
		var old := _make_lamp(1.0); head.add_child(old); old.position = SOCKETS[i]; var g := glow(head, SOCKETS[i] + Vector3(0, .11, 0), 1.5, Color(1, .10, .05), .5); g.visible = false; var l := Build.soft_light(head, SOCKETS[i] + Vector3(0, .14, 0), Color(1, .12, .06), 2.0, 3.2); l.visible = false
		_lamps.append({"at": SOCKETS[i], "old": old, "state": 0, "turn": 0.0, "lit": null, "glow": g, "light": l})
	# what runs past the lift all the way up: its safety wire, and what its rollers run on
	wire = _shader("wire", "cable"); wire.set_shader_parameter("start", .60); var c := CylinderMesh.new(); c.top_radius = .0065; c.bottom_radius = .0065; c.height = 40.0; c.radial_segments = 8; c.rings = 0; Build.mesh(guide, c, Vector3(WIRE.x, 0, WIRE.z), wire); _rods.append([guide, WIRE + Vector3(0, .2, 0), WIRE + Vector3(0, 2.4, 0), .0065, "wire"])
	var track := _shader("wire", "zinc"); track.set_shader_parameter("scale", .6); track.set_shader_parameter("tint", .8); _tracks.append(track); for q in [-.52, .52]: var t := CylinderMesh.new(); t.top_radius = .020; t.bottom_radius = .020; t.height = 40.0; t.radial_segments = 10; t.rings = 0; Build.mesh(guide, t, Vector3(.655, 0, q), track)
	var y2 := _yellow(); rings = [_ring(guide, WIRE + Vector3(0, _ring_y[0], 0), y2), _ring(head, MAST_WIRE + Vector3(0, _ring_y[1], 0), y2)]

## Where it all ends at the bottom: nothing runs into the ground, everything is bolted to it.
func _make_footing() -> void:
	var n := Node3D.new(); land.add_child(n); n.position = FLOOR; var z := _zinc(Color(.85, .85, .85), 3.0); var y := _yellow(); var bolt := Mat.plain(Color(.22, .21, .20), .5, .6); var w := WIRE
	# the safety wire: a plate on four bolts, a shackle, and a bottle screw to keep it tight
	Build.box(n, Vector3(w.x, .045, w.z), Vector3(.24, .09, .24), Mat.plain(Color(.40, .39, .37), .95)); Build.box(n, Vector3(w.x, .097, w.z), Vector3(.20, .014, .20), z)
	for i in 4: var b := Vector3(w.x + (.075 if i % 2 else -.075), .104, w.z + (.075 if i > 1 else -.075)); Build.tube(n, b, b + Vector3(0, .012, 0), .015, bolt, 6); Build.tube(n, b, b + Vector3(0, .034, 0), .008, bolt, 8)
	for s in [-1.0, 1.0]: Build.box(n, Vector3(w.x + s * .017, .140, w.z), Vector3(.009, .075, .050), z)
	Build.tube(n, Vector3(w.x - .034, .152, w.z), Vector3(w.x + .034, .152, w.z), .009, bolt, 10); Build.tube(n, Vector3(w.x, .148, w.z), Vector3(w.x, .26, w.z), .0085, z, 10)
	for s in [-1.0, 1.0]: Build.box(n, Vector3(w.x + s * .017, .355, w.z), Vector3(.009, .21, .020), y)
	for h in [.250, .460]: Build.tube(n, Vector3(w.x, h - .012, w.z), Vector3(w.x, h + .012, w.z), .023, y, 12)
	Build.tube(n, Vector3(w.x, .45, w.z), Vector3(w.x, .56, w.z), .0085, z, 10); Build.tube(n, Vector3(w.x, .55, w.z), Vector3(w.x, .66, w.z), .013, bolt, 12)
	# and what the lift runs on stands on feet of its own
	for q in [-.52, .52]:
		Build.box(n, Vector3(.655, .030, q), Vector3(.17, .06, .17), Mat.plain(Color(.40, .39, .37), .95)); Build.box(n, Vector3(.655, .066, q), Vector3(.14, .012, .14), z); Build.tube(n, Vector3(.655, .07, q), Vector3(.655, .16, q), .028, z, 14)
		for i in 4: var b := Vector3(.655 + (.052 if i % 2 else -.052), .072, q + (.052 if i > 1 else -.052)); Build.tube(n, b, b + Vector3(0, .012, 0), .011, bolt, 6)
	Build.merge(n)

func _make_lamp(dirt: float) -> Node3D:
	var n := Node3D.new(); var m := _shader("lamp", "", false); m.set_shader_parameter("dirty", dirt); Build.model(n, "lamp", m); n.set_meta("mat", m); return n

func _make_cage() -> void:
	var z := _zinc(Color(1, 1, 1), 2.0); var y := _zinc(Color(1.5, 1.0, .16), 2.0); y.metallic = .1; var dark := _zinc(Color(.62, .62, .62), 3.0); var W := .52; var f := Node3D.new(); cage.add_child(f)
	for i in 27: Build.box(f, Vector3(-W + .04 * i, -.016, 0), Vector3(.0045, .030, W * 2.0), dark)          # a grating: you can see straight through it
	for i in 11: Build.box(f, Vector3(0, -.006, -W + .104 * i), Vector3(W * 2.0, .008, .006), dark)
	for s in [-1.0, 1.0]: Build.box(f, Vector3(s * W, -.03, 0), Vector3(.05, .08, W * 2.0 + .05), z); Build.box(f, Vector3(0, -.03, s * W), Vector3(W * 2.0, .08, .05), z)
	for x in [-1.0, 1.0]: for q in [-1.0, 1.0]: Build.box(f, Vector3(x * W, 1.05, q * W), Vector3(.040, 2.16, .040), z); _rod(f, cage, Vector3(x * W, .05, q * W), Vector3(x * W, 2.10, q * W), .022, null, "post")
	for h in [.56, 1.10]:
		for x in [-1.0, 1.0]: _rod(f, cage, Vector3(x * W, h, -W), Vector3(x * W, h, W), .017, y if h > 1.0 else z)
		_rod(f, cage, Vector3(-W, h, W), Vector3(W, h, W), .017, y if h > 1.0 else z)
	for x in [-1.0, 1.0]: Build.box(f, Vector3(x * W, .06, 0), Vector3(.004, .11, W * 2.0), z)
	Build.box(f, Vector3(0, .06, W), Vector3(W * 2.0, .11, .004), z)
	for s in [-1.0, 1.0]: Build.box(f, Vector3(s * W, 2.13, 0), Vector3(.045, .045, W * 2.0), z); Build.box(f, Vector3(0, 2.13, s * W), Vector3(W * 2.0, .045, .045), z); _rod(f, cage, Vector3(-W, 2.13, s * W), Vector3(W, 2.13, s * W), .024, null, "post"); _rod(f, cage, Vector3(s * W, 2.13, -W), Vector3(s * W, 2.13, W), .024, null, "post")
	for i in 9: Build.box(f, Vector3(-W + .13 * i, 2.15, 0), Vector3(.004, .004, W * 2.0), dark); Build.box(f, Vector3(0, 2.154, -W + .13 * i), Vector3(W * 2.0, .004, .004), dark)
	Build.box(f, Vector3(0, 2.20, 0), Vector3(W * 2.0, .10, .07), z); Build.box(f, Vector3(0, 2.29, 0), Vector3(.10, .12, .05), y)
	for h in [.25, 1.85]: for q in [-W, W]: Build.box(f, Vector3(W + .045, h, q), Vector3(.06, .08, .07), z); Build.tube(f, Vector3(W + .078, h, q - .032), Vector3(W + .078, h, q + .032), .036, Mat.plain(Color(.05, .05, .05), .7), 14)
	Build.merge(f)
	# what it hangs from: one metre of rope, drawn as long as it has to be, and the end that is left when it goes
	var steel := Mat.plain(Color(.16, .16, .16), .5, .5); rope = Node3D.new(); cage.add_child(rope); rope.position = Vector3(0, 2.34, 0); Build.tube(rope, Vector3.ZERO, Vector3(0, 1, 0), .0085, steel, 8)
	tail = Node3D.new(); cage.add_child(tail); var at := Vector3(0, 2.34, 0); for i in 14: var to := at + Vector3(.05 * sin(i * .9) + .012 * i, .30 - .012 * i, .04 * cos(i * 1.3)); Build.tube(tail, at, to, .0085, steel, 6); at = to
	Build.merge(tail); tail.visible = false
	gate = Node3D.new(); cage.add_child(gate); gate.position = Vector3(0, .0, -W - .012); for h in [.56, 1.10]: _rod(gate, gate, Vector3(-W + .03, h, 0), Vector3(W - .03, h, 0), .017, y if h > 1.0 else z)
	for x in [-1.0, 0.0, 1.0]: _rod(gate, gate, Vector3(x * (W - .035), .02, 0), Vector3(x * (W - .035), 1.10, 0), .013, z, "rail", 8)
	Build.box(gate, Vector3(0, .06, 0), Vector3(W * 2.0 - .06, .11, .004), z); Build.merge(gate)
	_make_bag()

func _strap_mesh() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 48; var k := 0
	for side in 2:
		for i in n + 1: for s in 2: st.set_normal(Vector3.UP); st.set_tangent(Plane(1, 0, 0, 1)); st.set_uv(Vector2(s, i / float(n))); st.set_uv2(Vector2(side, 0)); st.add_vertex(Vector3.ZERO)
		for i in n: for q in ([0, 1, 2, 1, 3, 2] if side == 0 else [0, 2, 1, 1, 2, 3]): st.add_index(k + i * 2 + q)
		k += (n + 1) * 2
	var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = strap; o.top_level = true; o.custom_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40)); add_child(o)

## Open at the top and at the front, so that you can see it is empty.
var strap_: Node3D
var curl: MeshInstance3D                 # the cord that keeps you from losing it
var _curl: ShaderMaterial
func _make_curl() -> void:
	_curl = _shader("curl", "", false); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var N := 300; var M := 5
	for i in N + 1: for j in M + 1: st.set_normal(Vector3.UP); st.set_tangent(Plane(1, 0, 0, 1)); st.set_uv(Vector2(j / float(M), i / float(N))); st.add_vertex(Vector3.ZERO)
	for i in N: for j in M: var a := i * (M + 1) + j; for q in [0, 1, M + 2, 0, M + 2, M + 1]: st.add_index(a + q)
	curl = MeshInstance3D.new(); curl.mesh = st.commit(); curl.material_override = _curl; curl.custom_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8)); curl.visible = false; curl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(curl)
func _make_pouch() -> Node3D:
	var n := Node3D.new(); add_child(n); var m := Mat.plain(Color(.07, .05, .035), .8); var stitch := Mat.plain(Color(.30, .24, .15), .9)
	Build.box(n, Vector3(0, .034, -.0365), Vector3(.074, .078, .005), m); Build.box(n, Vector3(0, -.006, -.0165), Vector3(.074, .005, .044), m); Build.box(n, Vector3(0, .012, .0045), Vector3(.074, .034, .005), m)
	for s in [-1.0, 1.0]: Build.box(n, Vector3(s * .0350, .030, -.0165), Vector3(.005, .070, .040), m); Build.box(n, Vector3(s * .0300, .012, .0072), Vector3(.0012, .030, .0006), stitch)
	Build.box(n, Vector3(0, .076, -.043), Vector3(.030, .050, .006), m); Build.merge(n); return n
func _make_radio() -> Node3D:
	var n := Node3D.new(); add_child(n); var m := Mat.baked("walkie", .8).duplicate() as StandardMaterial3D; m.emission_enabled = true; m.emission_texture = m.albedo_texture; m.emission_energy_multiplier = .25; var k := Mat.plain(Color(.030, .030, .028), .6)
	Build.box(n, Vector3(0, .06, -.0165), Vector3(.062, .124, .032), k); Build.panel(n, Vector3(0, .06, .0002), Vector2(.060, .122), Vector3.BACK, Vector3.UP, m); Build.tube(n, Vector3(.020, .12, -.016), Vector3(.020, .215, -.016), .0060, k, 10); Build.tube(n, Vector3(-.014, .12, -.016), Vector3(-.014, .136, -.016), .0085, k, 12); Build.box(n, Vector3(-.033, .075, -.016), Vector3(.004, .034, .014), Mat.plain(Color(.45, .10, .03), .6)); Build.merge(n)
	var hi := Mat.plain(Color(.78, .52, .02), .55); Build.tube(n, Vector3(-.014, .131, -.016), Vector3(-.014, .1385, -.016), .0088, hi, 12); Build.box(n, Vector3(.002, .1222, -.0165), Vector3(.064, .0016, .034), hi)      # yellow on top, where you look at it when it is on your hip
	var red := Mat.plain(Color(.9, .05, .02), .4); red.emission_enabled = true; red.emission = Color(1.0, .06, .02); red.emission_energy_multiplier = 2.2; Build.box(n, Vector3(.004, .1240, -.016), Vector3(.0055, .0030, .0055), red)
	return n
