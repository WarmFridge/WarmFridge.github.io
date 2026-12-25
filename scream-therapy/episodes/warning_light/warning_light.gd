extends Episode
## WARNING LIGHT. Acrophobia, about six minutes, standing up.
##
## An open steel cage on the side of a three hundred metre radio mast, a man on the radio, and a red bulb to change at the top.
## Scene frame: the cage floor stays at y = 0 round the origin and the world moves. You face -z, the mast is on your right.

const TOP := 300.0
const FLOOR := Vector3(-1.25, 0, 0)              # the cage floor, seen from the middle of the mast
const WIRE := Vector3(.30, 0, -.62)              # the safety wire, in the cage
const RAIL := Vector3(-.12, 1.115, -.505)        # where the yellow hook hangs
const HIP := Vector3(.165, .02, -.045)           # the radio, from your hips
const SOCKET := Vector3(.03, 1.06, -.99)         # the lamp holder, with the cage at the top
const BAG := Vector3(-.395, .985, -.12)
const FALL := Vector3(-.2, 0, -.9798)            # the way it goes
const BACK := [Vector3(.2, 0, .9798), Vector3(-.9485, 0, -.3167), Vector3(.7485, 0, -.6631)]
const LEVELS := [74.0, 148.0, 222.0, 296.0]
const STRAP := 1.12
const HOOK := .150                       # from the eye of the hook to the middle of its mouth

var env: Environment
var sun: DirectionalLight3D
var body: SeaBody
var land: Node3D                         # the ground and all that stands on it
var mast: Node3D
var cage: Node3D
var gate: Node3D
var head: Node3D                         # the top of the mast
var outside: ShaderMaterial
var stays: ShaderMaterial
var lattice: ShaderMaterial
var wire: ShaderMaterial
var strap: ShaderMaterial
var rain: ShaderMaterial
var hook: Node3D
var radio: Node3D
var bag: Node3D
var old: Node3D
var fresh: Array[Node3D] = []            # new bulbs left in the bag
var frays: Array[Node3D] = []

var _air: Array[ShaderMaterial] = []
var _now := 0.0
var _h := .35                            # the cage floor above the ground
var _v := 0.0
var _go := 0.0                           # where the winch is taking you
var _speed := 4.3
var _dusk := 0.0
var _storm := 0.0
var _lean := 0.0                         # the mast, in radians
var _lean_v := 0.0
var _lean_to := 0.0
var _going := false                      # nothing is holding it any more
var _hang := false                       # and nothing is under your feet
var _c := Vector3.ZERO                   # your chest, from the foot of the mast
var _cv := Vector3.ZERO
var _foot := Vector3.ZERO
var _gone := Vector4(-1, -1, -1, -1)
var _clipped := false
var _hook_at := RAIL
var _have := {}                          # what each hand holds: hand -> [node, transform in the hand]
var _radio_state := 0                    # 0 on your hip and calling, 1 answered
var _turn := 0.0
var _lamp := 0                           # 0 the old one is in, 1 it is out, 2 a new one is in, 3 given up
var _lit: Node3D
var _drops: Array = []                   # [node, height above the ground, speed, sideways]
var _glow: MeshInstance3D
var _lamp_light: OmniLight3D
var _loops := {}
var _creak := 3.0
var _busy := 1.0                         # how much the steel complains
var _flow := Vector3.ZERO
var _tracks: Array[ShaderMaterial] = []
var _smashed := 0
var _over := false                       # you have leaned out

func run() -> void:
	p.cam.far = 3200.0; p.cam.near = .05
	_build()
	p.wants_out.connect(func(): set_process(false))
	_stand()
	p.dark(1.0); p.lids(1.0); p.pulse = 0.0; p.breathing = false; Snd.muffle(20000.0)
	await _warm(); await prepare()
	if from == "": await _bottom()
	if from in ["", "ride"]: await _ride()
	if from in ["", "ride", "top"]: await _bulb()
	if from in ["", "ride", "top", "down"]: await _ticking()
	if from in ["", "ride", "top", "down", "snap"]: await _snap()
	await _falls()
	await _after()
	finished.emit()

func _exit_tree() -> void: p.cam.far = 60.0; p.cam.near = .02

## Your real floor is the cage floor, if you are standing. If you are not, you still stand here.
func _stand() -> void:
	var tall := p.cam.transform.origin.y if p.xr else 1.62
	p.place(Vector3(0, tall if tall > 1.32 and tall < 2.02 else 1.60, .14), Vector3.FORWARD, Vector3.UP); p.limits = AABB(Vector3(-.43, .25, -.60), Vector3(.86, 1.82, 1.02))

func _warm() -> void:
	set_process(false); for n in frays: n.visible = true
	_h = TOP; _place()
	for _i in 3: await get_tree().process_frame
	_h = .35; _place()
	for _i in 2: await get_tree().process_frame
	for n in frays: n.visible = false
	_go = _h; set_process(true)

# ================================================================ the script

func _bottom() -> void:
	_loop("field", "field_loop", -8.0, 3.0); await wait(.8)
	p.tween_dark(1.0, 0.0, 3.0); Snd.play("crow1", _ground(Vector3(-60, 12, -90)), 16.0, "World", 6.0); await wait(4.2)
	Snd.play("squelch", radio, 1.0); await wait(.25); await say("m0")
	if not await _until(func(): return _radio_state == 1, 11.0): _radio_state = 1; Snd.play("unclip", radio, 0.0)
	await wait(.5); await say("m1"); await wait(.8)
	await say("m2")
	var did := await _until(func(): return _clipped, 17.0)
	if not did: _clip()
	await wait(1.0); await say("m3" if did else "m3b"); await wait(.7)
	await say("m4")

func _ride() -> void:
	if from == "ride": p.dark(0.0); _clip(); _radio_state = 1; _loop("field", "field_loop", -8.0, .1)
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
	while _h < TOP - .25: await wait(.05)
	_h = TOP; _v = 0.0; _stop_hoist(); _jolt(.35); await wait(3.0)

func _bulb() -> void:
	if from == "top": p.dark(0.0); _clip(); _radio_state = 1; _h = TOP; _go = TOP; _dusk = .30; _loop("wind", "wind_loop", -10.0, .1)
	p.pulse = 80.0; p.breathing = true
	await say("m8"); await wait(.6)
	Snd.play("gate_drop", gate, 5.0, "World", 1.0); var t := create_tween(); t.tween_property(gate, "rotation:x", -PI + .05, .62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); t.tween_property(gate, "rotation:x", -PI + .22, .22); t.tween_property(gate, "rotation:x", -PI + .05, .25)
	await wait(.55); _jolt(.5); p.limits = AABB(Vector3(-.43, .25, -1.02), Vector3(.86, 1.82, 1.44)); p.pulse = 92.0
	await wait(2.6); await say("m9")
	tween(70.0, func(v): _dusk = v, _dusk, .46, Tween.TRANS_LINEAR); tween(80.0, func(v): _storm = v, 0.0, .34, Tween.TRANS_LINEAR)
	if not await _until(func(): return _lamp == 1, 16.0):
		await say("m9b")
		if not await _until(func(): return _lamp == 1, 17.0): await _blown_out()
	if _held(old): await wait(.8); await say("m10"); await _until(func(): return not _held(old), 14.0); _let_go(old)
	_busy = .25
	await _until(func(): return _smashed > 0, 10.0)
	await wait(1.3); await say("m11"); await wait(1.0)
	if _lamp == 1 and not _holding_new(): await say("m12")
	await _until(func(): return _lamp == 2 or _drops_new(), 30.0)
	if _lamp != 2 and _drops_new():
		await wait(2.0); await say("m12b"); await _until(func(): return _lamp == 2 or (fresh.is_empty() and not _holding_new()), 26.0)
	if _lamp == 2: await wait(1.2); await say("m13")
	else: _lamp = 3; await say("m13b")
	_busy = 1.0; await wait(1.5)

func _ticking() -> void:
	if from == "down": p.dark(0.0); _clip(); _radio_state = 1; _h = TOP; _dusk = .46; _storm = .34; gate.rotation.x = -PI + .05; _loop("wind", "wind_loop", -10.0, .1); _light(fresh.pop_back()); p.pulse = 92.0; p.breathing = true; p.limits = AABB(Vector3(-.43, .25, -1.02), Vector3(.86, 1.82, 1.44))
	_loop("gale", "gale_loop", -34.0, .1); Snd.fade(_loops["gale"], 28.0, 20.0); tween(26.0, func(v): _storm = v, _storm, 1.0); tween(30.0, func(v): _dusk = v, _dusk, .60); tween(20.0, func(v): rain.set_shader_parameter("amount", v), 0.0, .8)
	await say("m14"); await wait(.4)
	Snd.play("hoist_go", cage, 2.0, "World", 1.2); await wait(.5); _loop("hoist", "hoist_loop", -8.0, .4); _speed = .55; _go = TOP - 4.75
	_strand(); await wait(3.4); _strand(); await wait(2.7); _strand(); await wait(1.8)
	while _h > _go + .02: await wait(.05)
	_v = 0.0; _stop_hoist(); _jolt(.4); _busy = 0.0; p.pulse = 104.0
	await wait(1.5); _strand(); await wait(1.6); await say("m15"); await wait(1.4); _strand(); await wait(1.6)

func _snap() -> void:
	if from == "snap": await _skip_to_snap()
	say("m16")
	for d in [1.5, 1.15, .9, .62, .45, .30, .20, .13]: _strand(); await wait(d)
	await wait(.75)
	Snd.play("stay_go", cage.to_global(Vector3(.6, .8, 1.1)), 12.0, "World", 1.6); _gone.w = 0.0; _lean_to = .062; _lean_v = .050; _buzz(1.0, .5); _hurt(); p.pulse = 122.0
	await wait(.25); Snd.play("lurch", _on_mast(-3.0), 8.0, "World", 2.0); Snd.play("bag_go", bag, 3.0); _swing_bag = 1.0
	await wait(4.4); _groan(1, 4.0); await wait(2.2)
	await say("m17"); await wait(1.2); await say("m18"); _groan(3, 3.0); await wait(1.8); await say("m19"); await wait(1.0); _groan(0, 4.0); await wait(1.8); await say("m20")
	await wait(2.4); p.pulse = 112.0
	for d in [1.9, 1.3, .8, .45, .25]: Snd.play("strand%d" % (randi() % 4), _on_mast(-22.0), 14.0, "World", 4.0, .8); await wait(d)
	Snd.play("stay_go_far", _on_mast(-30.0), 16.0, "World", 5.0); _gone.z = 0.0; _lean_to = .135; _lean_v += .030; _buzz(.8, .4); _hurt(); await wait(1.0); Snd.play("lurch", _on_mast(-4.0), 6.0, "World", 2.0, .9); p.pulse = 130.0
	await wait(1.6); await say("m21"); await wait(.5); say("m22"); await wait(3.4)

func _falls() -> void:
	if from == "falls": await _skip_to_snap(); _gone = Vector4(-1, -1, 4, 9); _lean = .135; _lean_to = .135
	_gone.y = 0.0; Snd.play("stay_go_far", _on_mast(-40.0), 14.0, "World", 6.0, .85); _loops["fall"] = Snd.play("mast_falls", _on_mast(0.0), 9.0, "World", 2.5); _going = true; _lean_v = maxf(_lean_v, .010); p.pulse = 138.0
	while _lean < .215: await wait(.02)
	# The floor is too steep to stand on.
	Snd.play("feet_go", null, 2.0, "Body"); _let_go_all(); _drop_you()
	await wait(1.4); Snd.play("breath_sharp", null, -4.0, "Body"); Snd.play("strap_creak1", hook, 6.0)
	_loop("rush", "rush_loop", -44.0, .1); var on := true
	while on:
		await get_tree().process_frame; var fast := _cv.length(); (_loops["rush"] as Snd.Voice).gain = lerpf(12.0, 47.0, clampf(fast / 62.0, 0.0, 1.0)); on = _c.y > 7.0 and _lean < 1.62
	p.dark(1.0); Snd.stop_all(.05); set_process(false); _buzz(1.0, .4)

func _after() -> void:
	p.pulse = 0.0; p.breathing = false; p.limits = AABB(); _hang = false; await wait(3.6)
	var s := Snd.play("field_loop", null, -14.0); s.gain = -30.0; Snd.fade(s, 0.0, 5.0); await wait(3.6); Snd.play("crow0", Vector3(-7, 3, -12), 4.0, "World", 4.0); await wait(2.4)
	radio.global_position = p.eye() + Vector3(.55, -.25, -.45); radio.visible = true; Snd.play("squelch", radio, -3.0); await wait(.3)
	await say("k1" if _lamp == 2 else "k1b", -4.0); await wait(2.6); await say("k2", -4.0); await wait(.2); Snd.play("squelch", radio, -5.0); await wait(3.2); Snd.fade(s, -40.0, 2.0); await wait(1.4)

# ================================================================ pieces of it

func say(id: String, vol := 2.0) -> void: Snd.play(id, radio, vol, "World", .8); await wait(Snd.length(id) + .05)

func _until(f: Callable, most: float) -> bool:
	var t := 0.0
	while t < most:
		if f.call(): return true
		await get_tree().process_frame; t += get_process_delta_time()
	return false

func _loop(key: String, id: String, vol: float, sec: float) -> void: var v := Snd.play(id, null, vol); v.gain = -40.0; Snd.fade(v, 0.0, sec); _loops[key] = v
func _stop_hoist() -> void: Snd.fade(_loops.get("hoist"), -40.0, .25, true); Snd.play("hoist_stop", cage, 4.0, "World", 1.2)
func _buzz(a: float, s: float) -> void: for h in p.hands: h.buzz(a, s)
func _jolt(a: float) -> void: _shake = a; _buzz(a, .15); Snd.play("mast_ping%d" % (randi() % 3), _on_mast(2.0), 1.0, "World", 1.6)
func _hurt() -> void: _shake = 1.0; Snd.play("breath_sharp", null, -4.0, "Body")
func _on_mast(up: float) -> Vector3: return mast.global_transform * Vector3(-.4, _h + up, .2)
func _groan(i: int, vol: float) -> void: Snd.play("mast_creak%d" % i, _on_mast(randf_range(-7.0, 5.0)), vol, "World", 2.6, randf_range(.88, 1.08))
func _ground(v: Vector3) -> Vector3: return _foot + v
func _clip() -> void: _clipped = true; Snd.play("hook_on", hook, 4.0); _buzz(.7, .08); _let_go(hook)
func _held(n: Node3D) -> bool: return _have.values().any(func(q): return q[0] == n)
func _holding_new() -> bool: return _have.values().any(func(q): return q[0].has_meta("new"))
func _drops_new() -> bool: return _drops.any(func(q): return q[0].has_meta("new")) or _smashed > 1
func _strand() -> void:
	Snd.play("strand%d" % (randi() % 4), mast.global_transform * Vector3(-.55, 296.0, 1.0), 9.0, "World", 1.5, randf_range(.94, 1.08)); _buzz(.25, .03); _twang = 1.0
	for n in frays:
		if not n.visible: n.visible = true; break

func _blown_out() -> void:                    # you never took hold of it, so the wind does
	_groan(0, 5.0); _shake = .7; await wait(.8); Snd.play("bulb_twist", old, 4.0); await wait(.5); _lamp = 1; _fall_away(old)

func _skip_to_snap() -> void:
	p.dark(0.0); _clip(); _radio_state = 1; _h = TOP - 4.75; _go = _h; _dusk = .60; _storm = 1.0; gate.rotation.x = -PI + .05; _loop("gale", "gale_loop", -6.0, .1); _light(fresh.pop_back()); rain.set_shader_parameter("amount", .8); p.breathing = true; p.pulse = 104.0; await wait(.5)

func _light(n: Node3D) -> void:
	_lamp = 2; _lit = n; n.reparent(head); n.transform = Transform3D(Basis.IDENTITY, _socket()); _shine(n, 1.0); _glow.visible = true; _lamp_light.visible = true

func _shine(n: Node3D, on: float) -> void: (n.get_meta("mat") as ShaderMaterial).set_shader_parameter("on", on)
func _socket() -> Vector3: return SOCKET + Vector3(0, .0, 0)

func _fall_away(n: Node3D) -> void: var at := n.global_position; n.reparent(self); _drops.append([n, at - _foot, Vector3(-.6, 0, -.5) * (.4 + _storm)])

# ================================================================ your hands

func _take(h: Hand, n: Node3D) -> void: _have[h] = [n, Transform3D(h.turned(), h.grip()).affine_inverse() * n.global_transform]; h.buzz(.4, .04)
func _let_go(n: Node3D) -> void:
	for h in _have.keys(): if _have[h][0] == n: _dropped(h)
func _let_go_all() -> void: for h in _have.keys(): _dropped(h)

func _dropped(h: Hand) -> void:
	var n: Node3D = _have[h][0]; _have.erase(h)
	if n == old or n.has_meta("new"): _fall_away(n)

func _reach(dt: float) -> void:
	for h in p.hands:
		var shut := h.seen and h.holding(); var g := h.grip() if h.seen else Vector3.INF; var fresh_grab: bool = shut and not h.get_meta("was", false); h.set_meta("was", shut)
		if _have.has(h):
			var n: Node3D = _have[h][0]
			if not h.seen: continue
			n.global_transform = Transform3D(h.turned(), g) * (_have[h][1] as Transform3D)
			if n == hook and not _clipped:
				var q := cage.to_local(n.global_transform * Vector3(0, -HOOK, 0)); var flat := Vector2(q.x - WIRE.x, q.z - WIRE.z).length()
				if flat < .11 and q.y > .5 and q.y < 2.0: _clip(); continue
			if n.has_meta("new") and _lamp == 1 and head.to_local(n.global_position).distance_to(_socket()) < .13:
				_have.erase(h); _light(n); Snd.play("bulb_in", n, 5.0); h.buzz(.8, .12); continue
			if not shut:
				if n == hook: Snd.play("hook_try", hook, -2.0)
				_dropped(h)
			continue
		if not h.seen or _hang: continue
		if g.distance_to(radio.global_position) < (.17 if fresh_grab else 0.0): _radio_state = 1; Snd.play("unclip", radio, 0.0); _have[h] = [radio, Transform3D(Basis.from_euler(Vector3(-.5, 0.0 if h.left else 0.0, 0)), Vector3(0, -.02, -.01))]; h.buzz(.4, .04); continue
		if fresh_grab and not _clipped and Geometry3D.get_closest_point_to_segment(g, hook.global_position, hook.global_transform * Vector3(0, -.19, 0)).distance_to(g) < .14: _take(h, hook); Snd.play("hook_try", hook, -4.0); continue
		if fresh_grab and _lamp == 1 and not fresh.is_empty() and g.distance_to(bag.global_position + Vector3(0, -.03, 0)) < .20: var n: Node3D = fresh.pop_back(); n.reparent(self); _have[h] = [n, Transform3D(Basis.IDENTITY, Vector3(0, -.06, 0))]; Snd.play("cloth1", bag, 0.0); h.buzz(.4, .05); continue
		if shut and _lamp == 0 and _h > TOP - .3 and Geometry3D.get_closest_point_to_segment(g, old.global_position, old.global_position + Vector3(0, .17, 0)).distance_to(g) < .13:
			if _turn == 0.0: Snd.play("bulb_twist", old, 4.0)
			_turn += dt / 1.1; old.rotation.y = -_turn * 1.6; h.buzz(.3, .03)
			if _turn >= 1.0: _lamp = 1; old.reparent(self); _take(h, old); Snd.play("hook_try", old, -2.0)
		elif _lamp == 0 and _turn > 0.0 and not shut: _turn = 0.0

# ================================================================ every frame

var _shake := 0.0
var _twang := 0.0
var _swing_bag := 0.0
var _bag_v := Vector2.ZERO
var _bag_a := Vector2.ZERO

func _process(dt: float) -> void:
	var left := minf(dt, .4)
	while left > .0001: var q := minf(left, .02); left -= q; _move(q)
	_place(); _reach(dt); _things(minf(dt, .05)); _noise(dt)

func _move(dt: float) -> void:
	_now += dt
	# the winch
	var gap := _go - _h; var want := clampf(gap * 1.4, -_speed, _speed); _v = move_toward(_v, want, dt * (1.6 if absf(want) > absf(_v) else 9.0)); _h += _v * dt
	# the mast
	if _going: _lean_v += .049 * sin(_lean) * dt
	elif _lean_to > 0.0: _lean_v += ((_lean_to - _lean) * 2.6 - _lean_v * .55) * dt
	_lean += _lean_v * dt
	for i in 4: if _gone[i] >= 0.0: _gone[i] += dt
	_shake = maxf(_shake - dt * 1.6, 0.0); _twang = maxf(_twang - dt * 3.0, 0.0)
	if _hang: _swing(dt)
	_flow += (Vector3(1.4, -7.5, 2.6) - (_cv if _hang else Vector3.UP * _v)) * dt

func _noise(dt: float) -> void:
	# steel under load is never quiet
	_creak -= dt * _busy
	if _creak < 0.0 and _h > 8.0: _creak = randf_range(3.2, 6.5) / (1.0 + _storm * .8 + absf(_v) * .08); if randf() < .72: _groan(randi() % 5, lerpf(-4.0, 3.0, _h / TOP) + 2.0 * _storm)
	else: if _creak < 0.0: _creak = 2.0
	if not _over and _h > TOP - 1.0 and p.eye().z < -.42: _over = true; _groan(0, 6.0); Snd.play("cloth0", null, -6.0, "Body"); _shake = .35; p.pulse = maxf(p.pulse, 104.0)

## How the mast stands. It sways, so three hundred metres down the ground slides about, but the cage goes with you.
func _tilt() -> Basis:
	var up := _h / TOP; var amp := (.05 + .26 * up * up) * (1.0 + 2.2 * _storm) / maxf(_h, 20.0); var x := sin(_now * .83) * amp + sin(_now * 1.31) * amp * .3; var z := cos(_now * .71) * amp * .8
	return Basis(Vector3.UP.cross(FALL).normalized(), _lean) * Basis(Vector3.BACK, x) * Basis(Vector3.RIGHT, z)

## You, on the end of a strap that is fixed to something that is falling.
func _swing(dt: float) -> void:
	var d := _tilt() * (Vector3(0, _h, 0) + FLOOR + Vector3(WIRE.x, 1.30, WIRE.z)) - _c; var L := d.length(); var n := d / L; var a := Vector3(0, -9.81, 0) - _cv * _cv.length() * .0024
	if L > STRAP: a += n * ((L - STRAP) * 260.0 - (_cv - _hook_v()).dot(n) * 9.0)
	# You hang in front of the cage. Whatever swings at you, you fend it off.
	var turn := _tilt(); var q := turn.inverse() * _c - Vector3(0, _h, 0) - FLOOR; var w := turn.inverse() * (_cv - _hook_v()); var room := Vector3(-.12, 0, -1.05)
	for ax in [0, 2]:
		if q[ax] > room[ax]: var f := Vector3.ZERO; f[ax] = -(q[ax] - room[ax]) * 60.0 - maxf(w[ax], -.3) * 7.0; a += turn * f
	_cv += a * dt; _c += _cv * dt

## Puts the world where it belongs round you.
func _place() -> void:
	var turn := _tilt(); var at := turn * (Vector3(0, _h, 0) + FLOOR)
	if _hang:
		_foot = p.eye() + Vector3(0, -.40, -.06) - _c
	else: _foot = -at
	var m := Transform3D(turn, _foot); mast.transform = m
	cage.transform = m * Transform3D(Basis.IDENTITY, Vector3(0, _h, 0) + FLOOR)
	if not _hang: cage.position += Vector3(sin(_now * 61.0), cos(_now * 53.0), sin(_now * 47.0)) * .0035 * _shake; cage.position.y += .012 * _shake * sin(_now * 22.0)
	land.position = _foot
	var tip := turn * Vector3(0, 306.0, 0); var low := tan(.30 - .17 * _dusk); var shade := Vector2(tip.x, tip.z) + Vector2(.459, -.888) * tip.y / low
	outside.set_shader_parameter("foot", _foot); outside.set_shader_parameter("shade", shade); outside.set_shader_parameter("now", _now); lattice.set_shader_parameter("bow", _bow()); stays.set_shader_parameter("bow", _bow())
	stays.set_shader_parameter("mast", m); stays.set_shader_parameter("foot", _foot); stays.set_shader_parameter("gone", _gone); wire.set_shader_parameter("slide", _h); for t in _tracks: t.set_shader_parameter("slide", _h)
	for a in _air: a.set_shader_parameter("dusk", _dusk); a.set_shader_parameter("storm", _storm)
	var k := (1.0 - smoothstep(.35, .95, _dusk)) * (1.0 - .88 * _storm); sun.light_energy = 2.0 * k; sun.visible = k > .02; env.ambient_light_color = Color(.44, .52, .66).lerp(Color(.26, .32, .44), _dusk)
	rain.set_shader_parameter("flow", _flow); rain.set_shader_parameter("rush", Vector3(1.4, -7.5, 2.6) - (_cv if _hang else Vector3.ZERO))

func _bow() -> Vector3: return Vector3(FALL.x, 0, FALL.z) * (-14.0 * smoothstep(.2, 1.3, _lean) + .35 * sin(_now * 1.7) * _storm)
func _hook_v() -> Vector3: var turn := _tilt(); return (Vector3.UP.cross(FALL).normalized() * _lean_v).cross(turn * (Vector3(0, _h, 0) + FLOOR + Vector3(WIRE.x, 1.30, WIRE.z)))

func _drop_you() -> void:
	_c = p.eye() + Vector3(0, -.40, -.06) - _foot; _cv = _hook_v() + FALL * 1.1 + Vector3(0, .3, 0); _hang = true; p.limits = AABB(); body.ground = INF; body.boat = null; body.kick = 1.6; _buzz(1.0, .3)

func _chest() -> Vector3: return p.eye() + Vector3(0, -.40, 0) - body.face.z * .105
func _hook_to(mouth: Vector3, y: Vector3, z: Vector3, dt: float) -> void: hook.global_transform = hook.global_transform.orthonormalized().interpolate_with(Transform3D(Basis(y.cross(z), y, z), mouth + y * HOOK), 1.0 - exp(-dt * 16.0))

func _things(dt: float) -> void:
	# the hook: on the rail, in your hand, or on the wire
	if _clipped:
		var on := cage.global_transform * Vector3(WIRE.x, 1.30 if _hang else 1.24, WIRE.z); var y := (_chest() - on).normalized(); var up := cage.global_basis.y
		if not _hang: y = (y - up * y.dot(up) * .75).normalized()
		_hook_to(on, y, (up - y * up.dot(y)).normalized(), dt)
	elif not _held(hook): _hook_to(cage.global_transform * RAIL, cage.global_basis * Vector3(0, .26, .966), cage.global_basis * Vector3.LEFT, dt)
	# the radio: on your hip or in your hand
	if not _held(radio):
		var f := body.face; var q := body.hip_at if body.ground != INF else p.eye() + Vector3(0, -.76, 0) + f.z * .05; radio.global_transform = Transform3D(f * Basis(Vector3.UP, -1.05) * Basis(Vector3.RIGHT, .10), q + f * HIP)
	# the strap, from your chest to the hook
	var f2 := body.face; var a := _chest(); var b := hook.global_transform * Vector3(0, .012, 0); var pts := PackedVector3Array(); var L := a.distance_to(b); var sag := sqrt(maxf(STRAP * STRAP - L * L, 0.0)) * .42
	for i in 16: var t := i / 15.0; pts.append(a.lerp(b, t) + Vector3(0, -4.0 * sag * t * (1.0 - t), 0) + (Vector3(sin(_now * 9.0 + t * 7.0), 0, cos(_now * 8.0 + t * 6.0)) * .006 * _storm * sin(t * PI)))
	strap.set_shader_parameter("pts", pts); strap.set_shader_parameter("across", f2.x)
	# the bag swings
	var push := Vector2(sin(_now * .83) * .02, cos(_now * .9) * .02) * (1.0 + 2.0 * _storm); if _swing_bag > 0.0: _bag_v += Vector2(1.6, 2.4); _swing_bag = 0.0
	_bag_v += ((push - _bag_a) * 26.0 - _bag_v * 1.1) * dt; _bag_a += _bag_v * dt; bag.global_basis = Basis(Vector3.RIGHT, _bag_a.y) * Basis(Vector3.BACK, _bag_a.x)
	for n in frays: n.rotation.z = sin(_now * 34.0 + n.get_index()) * .12 * _twang
	# what you let fall
	for q in _drops.duplicate():
		var n: Node3D = q[0]; q[2] += Vector3(0, -9.81, 0) * dt; q[1] += q[2] * dt; n.global_position = _foot + q[1]; n.rotation += Vector3(2.1, .7, 1.3) * dt
		if q[1].y < .1: _drops.erase(q); n.visible = false; _smash(n)
	# the new lamp: dim, bright, dim
	if _lit != null:
		var e := .5 + .5 * sin(_now * 2.1 - 1.0); e = smoothstep(.2, .8, e) * .85 + .15; _shine(_lit, e); _lamp_light.light_energy = 2.2 * e; (_glow.material_override as ShaderMaterial).set_shader_parameter("power", .55 * e)

func _smash(n: Node3D) -> void:
	Snd.play("squelch", radio, -4.0); Snd.play("bulb_smash", radio, 0.0); await wait(.35); _smashed += 2 if n.has_meta("new") else 1

# ================================================================ building it

func _shader(id: String, tex := "", airy := true) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://episodes/warning_light/%s.gdshader" % id)
	if tex != "": for k in ["a", "n", "r"]: m.set_shader_parameter("tex_" + k, load("res://art/%s_%s.png" % [tex, k]))
	if airy: _air.append(m)
	return m

func _build() -> void:
	var we := WorldEnvironment.new(); env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(.44, .52, .66); env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_white = 5.0; env.tonemap_exposure = 1.12; we.environment = env; add_child(we)
	sun = DirectionalLight3D.new(); sun.light_color = Color(1, .74, .46); sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance = 6.0; sun.shadow_bias = .03; add_child(sun); sun.look_at_from_position(Vector3(-.459, .30, .888), Vector3.ZERO)
	outside = _shader("outside"); outside.render_priority = -100; for k in ["land", "site"]: outside.set_shader_parameter(k, load("res://art/%s_a.png" % k)); outside.set_shader_parameter("cloud", load("res://art/cloud.png"))
	var ball := SphereMesh.new(); ball.radius = 2900.0; ball.height = 5800.0; ball.radial_segments = 32; ball.rings = 16; var sky := Build.mesh(self, ball, Vector3.ZERO, outside); sky.extra_cull_margin = 6000.0; sky.set_script(load("res://episodes/slack_water/follow.gd")); sky.set("ear", p)
	# on the ground
	land = Node3D.new(); add_child(land); var things := _shader("props"); for id in ["trees", "village", "site"]: Build.model(land, id, things)
	# the mast
	mast = Node3D.new(); add_child(mast); lattice = _shader("mast", "mast"); for m: MeshInstance3D in Build.model(mast, "mast", lattice).find_children("*", "MeshInstance3D", true, false): m.extra_cull_margin = 40.0
	stays = _shader("stay"); _make_stays()
	head = Node3D.new(); mast.add_child(head); head.position = Vector3(0, TOP, 0) + FLOOR; _make_head()
	cage = Node3D.new(); add_child(cage); _make_cage()
	hook = Node3D.new(); add_child(hook); Build.model(hook, "hook", _yellow()).scale = Vector3.ONE * 1.35; hook.global_position = RAIL; strap = ShaderMaterial.new(); strap.shader = load("res://episodes/warning_light/strap.gdshader"); strap.set_shader_parameter("tex_a", load("res://art/strap_a.png")); strap.set_shader_parameter("tex_n", load("res://art/strap_n.png")); strap.set_shader_parameter("metres", STRAP); strap.set_shader_parameter("wide", .034); _strap_mesh()
	body = SeaBody.new(); add_child(body); body.setup(p); body.ground = 0.0
	radio = _make_radio(); _make_rain()
	for o: Node in land.find_children("*", "GeometryInstance3D", true, false): (o as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _yellow() -> StandardMaterial3D: var m := Mat.baked("zinc", .5).duplicate() as StandardMaterial3D; m.albedo_color = Color(1.9, 1.25, .10); m.metallic = .15; return m
func _zinc(c := Color(1, 1, 1), scale := 1.0) -> StandardMaterial3D: var m := Mat.baked("zinc", .8).duplicate() as StandardMaterial3D; m.albedo_color = c; m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * scale; return m

func _make_stays() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 28; var base := 0; var legs := [Vector3(-.6, 0, .9), Vector3(-.6, 0, -.9), Vector3(.96, 0, 0)]
	for k in 3:
		for lev in 4:
			var far: Vector3 = BACK[k] * (108.0 if lev < 2 else 196.0); var leg: Vector3 = legs[k]
			for i in n + 1: for s in 2: st.set_color(Color(leg.x * .5 + .5, leg.z * .5 + .5, 0)); st.set_normal(Vector3.UP); st.set_uv(Vector2(s, i / float(n))); st.set_uv2(Vector2(lev, 1.0 if k == 0 else 0.0)); st.add_vertex(far)
			for i in n: for q in [0, 1, 2, 1, 3, 2]: st.add_index(base + i * 2 + q)
			base += (n + 1) * 2
	var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = stays; o.custom_aabb = AABB(Vector3(-400, -400, -400), Vector3(800, 800, 800)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)

## The top of the mast, laid out as if the cage floor were at its origin.
func _make_head() -> void:
	var z := _zinc(Color(1, 1, 1), 2.0); var fixed := Node3D.new(); head.add_child(fixed); var leg := Vector3(.65, .94, -.9); var s := _socket()
	Build.tube(fixed, leg, Vector3(s.x + .02, s.y - .10, s.z), .019, z, 10); Build.tube(fixed, leg + Vector3(0, -.42, 0), Vector3(.30, .955, -.955), .013, z, 8); Build.tube(fixed, Vector3(s.x, s.y - .115, s.z), Vector3(s.x, s.y - .03, s.z), .034, z, 14); Build.tube(fixed, Vector3(s.x, s.y - .035, s.z), Vector3(s.x, s.y - .002, s.z), .046, Mat.plain(Color(.05, .05, .05), .5), 18)
	for i in 4: Build.tube(fixed, leg + Vector3(-.02, .02, .02), leg.lerp(s + Vector3(0, -.09, 0), (i + 1) / 4.0) + Vector3(0, -.024, 0), .0045, Mat.plain(Color(.03, .03, .03), .7), 6)
	for y in [.5, 1.45]: Build.box(fixed, Vector3(.65, y, -.9), Vector3(.13, .07, .13), z)
	Build.tube(fixed, Vector3(1.25, 6, 0), Vector3(1.25, 13, 0), .06, z, 8); Build.box(fixed, Vector3(1.25, 6, 0), Vector3(1.5, .08, 1.7), z)
	# where the top stay is made fast, and the strands coming off it
	var a := Vector3(.65, -4.0, .9); Build.box(fixed, a, Vector3(.15, .22, .15), z); var way: Vector3 = (BACK[0] * 196.0 + Vector3(0, -296, 0) - Vector3(-.6, 0, .9)).normalized(); var cab := Mat.baked("cable", 1.0).duplicate() as StandardMaterial3D; cab.uv1_scale = Vector3(1, 6, 1)
	Build.tube(fixed, a, a + way * .34, .036, z, 12); Build.merge(fixed)
	var r := RandomNumberGenerator.new(); r.seed = 9; var bright := Mat.plain(Color(.55, .55, .53), .35, .8)
	for i in 14:
		var n := Node3D.new(); head.add_child(n); n.position = a + way * (.40 + .035 * (i % 5)); var ang := r.randf() * TAU; var x := way.cross(Vector3.RIGHT).normalized(); var out := x * cos(ang) + way.cross(x) * sin(ang); var q := out * .016; var dir := (way * .7 + out * .5).normalized()
		for j in 9: var e := q + dir * .030; Build.tube(n, q, e, .0022, bright, 5); q = e; dir = (dir + out * .32 - way * .20 * j * .35).normalized()
		Build.merge(n); n.visible = false; frays.append(n)
	old = _make_lamp(1.0); head.add_child(old); old.position = s
	_glow = glow(head, s + Vector3(0, .11, 0), 1.5, Color(1, .10, .05), .5); _glow.visible = false; _lamp_light = Build.soft_light(head, s + Vector3(0, .14, 0), Color(1, .12, .06), 2.0, 3.2); _lamp_light.visible = false

func _make_lamp(dirt: float) -> Node3D:
	var n := Node3D.new(); var m := _shader("lamp", "", false); m.set_shader_parameter("dirty", dirt); Build.model(n, "lamp", m); n.set_meta("mat", m); return n

func _make_cage() -> void:
	var z := _zinc(Color(1, 1, 1), 2.0); var y := _zinc(Color(1.5, 1.0, .16), 2.0); y.metallic = .1; var dark := _zinc(Color(.62, .62, .62), 3.0); var W := .52; var f := Node3D.new(); cage.add_child(f)
	for i in 27: Build.box(f, Vector3(-W + .04 * i, -.016, 0), Vector3(.0045, .030, W * 2.0), dark)          # a grating: you can see straight through it
	for i in 11: Build.box(f, Vector3(0, -.006, -W + .104 * i), Vector3(W * 2.0, .008, .006), dark)
	for s in [-1.0, 1.0]: Build.box(f, Vector3(s * W, -.03, 0), Vector3(.05, .08, W * 2.0 + .05), z); Build.box(f, Vector3(0, -.03, s * W), Vector3(W * 2.0, .08, .05), z)
	for x in [-1.0, 1.0]: for q in [-1.0, 1.0]: Build.box(f, Vector3(x * W, 1.05, q * W), Vector3(.040, 2.16, .040), z)
	for h in [.56, 1.10]:
		for x in [-1.0, 1.0]: Build.tube(f, Vector3(x * W, h, -W), Vector3(x * W, h, W), .017, y if h > 1.0 else z, 10)
		Build.tube(f, Vector3(-W, h, W), Vector3(W, h, W), .017, y if h > 1.0 else z, 10)
	for x in [-1.0, 1.0]: Build.box(f, Vector3(x * W, .06, 0), Vector3(.004, .11, W * 2.0), z)
	Build.box(f, Vector3(0, .06, W), Vector3(W * 2.0, .11, .004), z)
	for s in [-1.0, 1.0]: Build.box(f, Vector3(s * W, 2.13, 0), Vector3(.045, .045, W * 2.0), z); Build.box(f, Vector3(0, 2.13, s * W), Vector3(W * 2.0, .045, .045), z)
	for i in 9: Build.box(f, Vector3(-W + .13 * i, 2.15, 0), Vector3(.004, .004, W * 2.0), dark); Build.box(f, Vector3(0, 2.154, -W + .13 * i), Vector3(W * 2.0, .004, .004), dark)
	Build.box(f, Vector3(0, 2.20, 0), Vector3(W * 2.0, .10, .07), z); Build.box(f, Vector3(0, 2.29, 0), Vector3(.10, .12, .05), y); Build.tube(f, Vector3(0, 2.34, 0), Vector3(0, 24.0, 0), .0085, Mat.plain(Color(.16, .16, .16), .5, .5), 8)
	for h in [.25, 1.85]: for q in [-W, W]: Build.box(f, Vector3(W + .045, h, q), Vector3(.06, .08, .07), z); Build.tube(f, Vector3(W + .078, h, q - .032), Vector3(W + .078, h, q + .032), .036, Mat.plain(Color(.05, .05, .05), .7), 14)
	Build.merge(f)
	gate = Node3D.new(); cage.add_child(gate); gate.position = Vector3(0, .0, -W - .012); for h in [.56, 1.10]: Build.tube(gate, Vector3(-W + .03, h, 0), Vector3(W - .03, h, 0), .017, y if h > 1.0 else z, 10)
	for x in [-1.0, 0.0, 1.0]: Build.tube(gate, Vector3(x * (W - .035), .02, 0), Vector3(x * (W - .035), 1.10, 0), .013, z, 8)
	Build.box(gate, Vector3(0, .06, 0), Vector3(W * 2.0 - .06, .11, .004), z); Build.merge(gate)
	wire = _shader("wire", "cable"); var c := CylinderMesh.new(); c.top_radius = .0065; c.bottom_radius = .0065; c.height = 40.0; c.radial_segments = 8; c.rings = 0; Build.mesh(cage, c, Vector3(WIRE.x, 0, WIRE.z), wire)
	var track := _shader("wire", "zinc"); track.set_shader_parameter("scale", .6); track.set_shader_parameter("tint", .8); _tracks.append(track); for q in [-W, W]: var t := CylinderMesh.new(); t.top_radius = .020; t.bottom_radius = .020; t.height = 40.0; t.radial_segments = 10; t.rings = 0; Build.mesh(cage, t, Vector3(W + .135, 0, q), track)        # what the rollers run on
	bag = Node3D.new(); cage.add_child(bag); bag.position = BAG; var cv := Mat.baked("canvas", 1.0).duplicate() as StandardMaterial3D; cv.cull_mode = BaseMaterial3D.CULL_DISABLED; cv.uv1_scale = Vector3(3, 3, 1); Build.model(bag, "bag", cv)
	for i in 2: var n := _make_lamp(0.0); n.set_meta("new", true); bag.add_child(n); n.position = Vector3(-.035 + .075 * i, -.155 - .02 * i, .01 - .03 * i); n.rotation = Vector3(.18, 0, .12 - .3 * i); fresh.append(n)

func _strap_mesh() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 48; var k := 0
	for side in 2:
		for i in n + 1: for s in 2: st.set_normal(Vector3.UP); st.set_tangent(Plane(1, 0, 0, 1)); st.set_uv(Vector2(s, i / float(n))); st.set_uv2(Vector2(side, 0)); st.add_vertex(Vector3.ZERO)
		for i in n: for q in ([0, 1, 2, 1, 3, 2] if side == 0 else [0, 2, 1, 1, 2, 3]): st.add_index(k + i * 2 + q)
		k += (n + 1) * 2
	var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = strap; o.top_level = true; o.custom_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40)); add_child(o)

func _make_radio() -> Node3D:
	var n := Node3D.new(); add_child(n); var m := Mat.baked("walkie", .8).duplicate() as StandardMaterial3D; m.emission_enabled = true; m.emission_texture = m.albedo_texture; m.emission_energy_multiplier = .25; var k := Mat.plain(Color(.030, .030, .028), .6)
	Build.box(n, Vector3(0, .06, -.0165), Vector3(.062, .124, .032), k); Build.panel(n, Vector3(0, .06, .0002), Vector2(.060, .122), Vector3.BACK, Vector3.UP, m); Build.tube(n, Vector3(.020, .12, -.016), Vector3(.020, .215, -.016), .0060, k, 10); Build.tube(n, Vector3(-.014, .12, -.016), Vector3(-.014, .136, -.016), .0085, k, 12); Build.box(n, Vector3(-.033, .075, -.016), Vector3(.004, .034, .014), Mat.plain(Color(.45, .10, .03), .6)); Build.merge(n)
	return n

func _make_rain() -> void:
	rain = _shader("rain", "", false); var q := QuadMesh.new(); q.size = Vector2(1, 1); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = 700; var r := RandomNumberGenerator.new(); r.seed = 5
	for i in 700: mm.set_instance_transform(i, Transform3D.IDENTITY); mm.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf(), r.randf()))
	var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.material_override = rain; o.custom_aabb = AABB(Vector3(-900, -900, -900), Vector3(1800, 1800, 1800)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)
