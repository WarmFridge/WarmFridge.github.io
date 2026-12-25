extends Episode
## NO VACANCY. Entomophobia, about five minutes, standing up and walking about.
##
## The last room in a dirty motel. First the kitchen, then, when the kitchen is no longer yours, the bathroom.
## Scene frame: you face -z. The wall between the two rooms is at z = 0. Kitchen in front of it (+z), bathroom behind (-z).
## Everything you need is within two metres by two. If you have less, or stay where you are, the script carries you.

const TALL := 2.35
const K := [-1.55, 1.15, .05, 1.60]              # kitchen walls: left, right, near the bathroom, wallpaper
const B := [-1.25, 1.15, -1.45, -.05]            # bathroom walls
const DOOR := [.30, 1.02, 2.02]                  # left edge, hinge, height
const START := Vector3(-.05, 0, 1.0)
const PHONE := Vector3(-.36, 1.40, .05)
const CRADLE := Vector3(-.062, 0, .082)
const STRIP := Vector3(-.15, 1.83, 1.598)        # the top middle of the loose width of wallpaper
const WIDE := .60
const HIGH := 1.10
const EAR := Vector3(.078, -.026, .082)          # the right ear, seen from between the eyes
const MOUTH := Vector3(.034, -.100, -.052)       # and where the mouthpiece goes
const HOLE := Vector3(-.17, 1.30, 1.60)
const HEAD := Vector3(-.905, 1.945, -.75)        # the shower head
const TAP := Vector3(-1.235, 1.10, -.75)
const LAMP := Vector3(-.10, 2.02, -.62)
const HANDS := 11                                # how many can be on each hand

var env: Environment
var body: SeaBody
var kitchen: Node3D
var bath: Node3D
var door: Node3D
var handset: Node3D
var cord: ShaderMaterial
var strip: Node3D
var peel: ShaderMaterial
var tap: Node3D
var rose: Node3D                         # the shower head and its arm
var lamp: Node3D
var tube: OmniLight3D
var neon: OmniLight3D
var bulb: OmniLight3D
var spill: SpotLight3D
var pane: ShaderMaterial
var roaches: Array[Roach] = []

var _now := 0.0
var _black := 1.0
var _swarms := {}                        # name -> array of materials
var _loops := {}
var _phone := 0                          # 0 on the wall, 1 in your hand, 2 let go of
var _ringing := false
var _have := {}                          # hand -> [node, transform in the hand]
var _off := .19                          # how much of the wallpaper has come away
var _end := Vector3(0, -.24, .10)
var _pulled := false
var _torn := false
var _can_peel := false
var _lumps := 0.0
var _rip := 0.0
var _tube := 1.0
var _tube_to := 1.0
var _bulb := 1.0
var _no := 0.0
var _sign := 1.0
var _shut := 0.0                         # the bathroom door: 0 wide open, 1 shut
var _door_free := false
var _door_grab := {}
var _turn := 0.0                         # the shower tap
var _turn_from := {}
var _can_turn := false
var _on := [0.0, 0.0]                    # how many are on each hand
var _on_to := [0.0, 0.0]
var _bug: Array = []                     # those on your hands, one entry each
var _on_hands: MultiMesh
var _on_mats: Array[ShaderMaterial] = []
var _was := [Vector3.ZERO, Vector3.ZERO]
var _loose: Array = []                   # shaken off, on their way down
var _creep := 0.0                        # how fast they find you
var _face: Array[Node3D] = []
var _swing := Vector2.ZERO
var _swing_v := Vector2.ZERO
var _tall := 1.62
var _breaker := 0.0

func run() -> void:
	_build()
	p.wants_out.connect(func(): set_process(false))
	_tall = p.cam.transform.origin.y if p.xr else 1.62; _tall = _tall if _tall > 1.05 and _tall < 2.05 else 1.62
	p.place(START + Vector3(0, _tall, 0), Vector3.FORWARD, Vector3.UP); p.limits = AABB()
	p.lids(1.0); p.pulse = 0.0; p.breathing = false; Snd.muffle(20000.0)
	_walls(); p.walls = _head_room.out
	for h in p.hands: h.walls = _hand_room.out
	for _i in 4: await get_tree().process_frame
	for n in ["hole", "burst", "gap", "fall", "pool", "walls", "bowl", "geyser", "chest", "lampbugs"]: _amount(n, 0.0)
	await prepare()
	if from in ["", "ear"]: await _arrive()
	if from in ["", "ear", "wall"]: await _wall()
	if from in ["", "ear", "wall", "burst"]: await _burst()
	if from in ["", "ear", "wall", "burst", "bath"]: await _hide()
	if from in ["", "ear", "wall", "burst", "bath", "tap"]: await _wash()
	if from in ["", "ear", "wall", "burst", "bath", "tap", "pour"]: await _pour()
	await _drain()
	await _after()
	finished.emit()

# ================================================================ the script

func _arrive() -> void:
	_room_loops(); tween(3.0 if from == "" else .1, func(v): _black = v, 1.0, 0.0)
	if from == "": await wait(2.6); Snd.play("tube_tick", tube, -4.0, "World", 1.2); _tube = .25; await wait(1.6)
	_ringing = true; _ring(); await wait(1.2); _send(0)
	if from == "ear": _pick_up_for_you()
	elif not await _until(func(): return _phone == 1, 20.0): _pick_up_for_you()
	_ringing = false; _send(1); _call = true
	# Somebody very quiet on the line, so you bring it to your ear.
	await wait(.45); Snd.play("n7", handset, -9.0, "World", .30); await _in_one_ear()
	await say("n2b"); await wait(.5)
	# The way in for whatever comes next: she asks you for it, and it flaps when she does.
	_can_peel = true; _lure = true; _flap = 1.0; Snd.play("paper_tick", STRIP + Vector3(0, -.05, -.05), 3.0, "World", 1.0); await say("n3"); _flap = 1.0; Snd.play("paper_tick", STRIP + Vector3(0, -.05, -.05), 3.0, "World", 1.0, .9); await wait(.7)
	Snd.play("scuttle2", HOLE + Vector3(0, .1, .05), -4.0, "World", .9, .9); await say("n3b"); await wait(.4); await say("n4"); await wait(.3)
	Snd.play("phone_up", handset, -8.0, "World", .5); _loop("dial", "dial_loop", handset, -16.0, .22); _call = false

## Something has been living in the earpiece. You never see it go in. You hear it on that side, then inside, then it is on its way across, and then you see what it was.
func _in_one_ear() -> void:
	if await _until(func(): return _stuck >= 1.0, 9.0 if not _have.is_empty() else 1.2):
		Snd.play("scuttle0", handset, 0.0, "World", .11); _buzz_side(_side, .25, .30); await wait(.65); Snd.play("scuttle1", handset, 3.0, "World", .11, 1.1); _buzz_side(_side, .35, .25); await wait(.55)
	else:
		# Nobody has the phone to their ear, so it comes across the room.
		_side = 1.0 if handset.global_position.distance_to(_ear_spot(1.0)) < handset.global_position.distance_to(_ear_spot(-1.0)) else -1.0
		var fly := Node3D.new(); add_child(fly); var o: Vector3 = handset.global_transform * Vector3(0, .082, 0); fly.global_position = o; Snd.play("flutter0", fly, 4.0, "World", .35); var k := 0.0
		while k < 1.0: k = minf(k + get_process_delta_time() / .9, 1.0); fly.global_position = o.lerp(_ear_spot(_side), k * k); await get_tree().process_frame
		fly.queue_free()
	# In.
	_ear_at.position = Vector3(.10 * _side, -.01, 0); Snd.play("ear_in", _ear_at, 1.0, "Body", .10); Snd.play("breath_sharp", null, -5.0, "Body"); _buzz_side(_side, .8, 1.6); p.pulse = 104.0; _swim(1.0, 0.0, .5)
	create_tween().tween_method(func(v): Snd.muffle(v), 18000.0, 900.0, 1.3).set_trans(Tween.TRANS_EXPO); await wait(2.0)
	# Across. She goes on talking, a long way off.
	Snd.play("n1", handset, -1.0, "World", .13); var sec := Snd.length("ear_across"); Snd.play("ear_across", _ear_at, 1.0, "Body", .10); var t := 0.0; var tick := 0.0
	while t < sec:
		await get_tree().process_frame; var dt := get_process_delta_time(); t += dt; var k := clampf(t / sec, 0.0, 1.0); var x := lerpf(1.0, -1.0, smoothstep(.06, .94, k + .025 * sin(t * 7.0))) * _side; _ear_at.position = Vector3(.10 * x, .012 * sin(t * 5.0), .015 * sin(t * 3.1)); tick -= dt
		if tick <= 0.0: tick = randf_range(.07, .16); _buzz_side(signf(x), .25 + .45 * absf(x), .04)
		_black = .30 * pow(maxf(sin(t * 5.2), 0.0), 6.0) * (1.0 - absf(x)); p.pulse = 104.0 + 22.0 * (1.0 - absf(x))
	# And out of the other one.
	_black = 0.0; _ear_at.position = Vector3(-.10 * _side, -.01, 0); Snd.play("ear_out", _ear_at, 2.0, "Body", .10); _buzz_side(-_side, 1.0, .5); create_tween().tween_method(func(v): Snd.muffle(v), 900.0, 20000.0, .8).set_trans(Tween.TRANS_EXPO); Snd.play("breath_sharp", null, 0.0, "Body")
	await wait(Snd.length("ear_out") * .55); await _flies_off(-_side); p.pulse = 88.0

func _buzz_side(side: float, a: float, sec: float) -> void:
	for h in p.hands: if h.left == (side < 0.0): h.buzz(a, sec)
func _swim(_a: float, to: float, sec: float) -> void: tween(sec, func(v): _black = v, .35, to)

## It leaves past your cheek, takes one turn round your face and goes home: in under the loose corner of the wallpaper.
func _flies_off(side: float) -> void:
	var fly := Node3D.new(); add_child(fly); var o := _single("roach", 1.8, 7); fly.add_child(o); o.rotation.y = PI; o.visible = true; var wings: Array[MeshInstance3D] = []
	for s: float in [1.0, -1.0]: var w := MeshInstance3D.new(); var q := SphereMesh.new(); q.radius = .5; q.height = 1.0; q.radial_segments = 12; q.rings = 6; w.mesh = q; var m := StandardMaterial3D.new(); m.albedo_color = Color(.62, .46, .27, .55); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = .3; w.material_override = m; w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; fly.add_child(w); wings.append(w); w.set_meta("s", s)
	var c := p.cam.global_transform.orthonormalized(); var f := -c.basis.z; f.y = 0.0; f = f.normalized(); var x := f.cross(Vector3.UP) * side; var e := c.origin; var land := STRIP + Vector3(.10, .035, -.012); var path := Curve3D.new(); path.bake_interval = .02
	var pts: Array[Vector3] = [_ear_spot(side), e + x * .17 + f * .04, e + x * .20 + f * .20 + Vector3(0, .01, 0), e + f * .29 - Vector3(0, .01, 0), e - x * .17 + f * .27 - Vector3(0, .05, 0), e - x * .06 + f * .36 + Vector3(0, .07, 0), e + x * .25 + f * .26 + Vector3(0, .05, 0), e + x * .46 - f * .06 + Vector3(0, .10, 0), land + Vector3(-.10, .12, -.30), land]
	for i in pts.size(): var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) * .18; path.add_point(pts[i], -d, d)
	var L := path.get_baked_length(); var v := Snd.play("fly_loop", fly, 2.0, "World", .30); var at := 0.0; var was := pts[0]
	while at < L:
		var dt := get_process_delta_time(); at = minf(at + dt * (.72 if at < L * .50 else 1.5), L); var q := path.sample_baked(at, true) + Vector3(sin(_now * 31.0), sin(_now * 37.0 + 1.0), sin(_now * 29.0 + 2.0)) * .004; var go := q - was; was = q; fly.global_position = q
		if go.length() > .0004: fly.global_basis = Basis(fly.global_basis.get_rotation_quaternion().slerp((Basis.looking_at(go.normalized(), Vector3.UP) * Basis(Vector3.RIGHT, .5)).get_rotation_quaternion(), 1.0 - exp(-dt * 14.0)))
		for w in wings: var s: float = w.get_meta("s"); var a := sin(_now * 210.0) * .9 + .25; w.transform = Transform3D(Basis(Vector3.UP, -.35 * s) * Basis(Vector3.BACK, a * s), Vector3(.003 * s, .004, -.003)) * Transform3D(Basis.from_scale(Vector3(.040, .0008, .016)), Vector3.ZERO); w.position += w.basis.orthonormalized().x * .021 * s
		await get_tree().process_frame
	Snd.stop(v); for w in wings: w.visible = false
	Snd.play("paper_tick", land, 4.0, "World", 1.0); _flap = 1.0; fly.global_basis = Basis(Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN).inverse(); fly.look_at_from_position(land, land + Vector3(0, -1, 0), Vector3.FORWARD); Snd.play("scuttle0", land, 2.0, "World", 1.0); at = 0.0
	while at < .5: at += get_process_delta_time(); fly.global_position = land + Vector3(-.03 * at, -.34 * at, .004 + .03 * at); await get_tree().process_frame
	fly.queue_free()

## Where an ear is. side: 1 right, -1 left.
func _ear_spot(side: float) -> Vector3: return p.cam.global_transform * Vector3(EAR.x * side, EAR.y, EAR.z)
var _ear_at: Node3D
var _pan: Node3D                         # the toilet bowl
var _lure := false                       # the loose corner wants to be found
var _flap := 0.0

func _wall() -> void:
	if from == "wall": _black = 0.0; _room_loops(); _phone = 2
	_loop("inwall", "inwall_loop", HOLE + Vector3(0, 0, .05), -30.0, .9); Snd.fade(_loops["inwall"], -4.0, 5.0)
	p.pulse = 74.0; _can_peel = true; _scuttling()
	tween(9.0, func(v): _lumps = v, 0.0, 1.0)
	await wait(2.2); Snd.play("paper_tick", HOLE, -2.0); await wait(1.0)
	Snd.play("tube_tick", tube, -2.0, "World", 1.2); _tube = .3
	if not await _until(func(): return _pulled, 9.0):
		# Still not looking at it: it comes away a little further by itself, twice.
		Snd.play("paper_rip0", STRIP, 0.0); _curl(.24); _flap = 1.0; await wait(.4); Snd.play("scuttle1", HOLE, 2.0)
		if not await _until(func(): return _pulled, 8.0): Snd.play("paper_rip1", STRIP, 2.0); _curl(.36); _flap = 1.0; Snd.play("scuttle2", HOLE, 4.0)
	_amount("hole", .85)
	if not await _until(func(): return _off > .52, 14.0):
		Snd.play("paper_rip1", STRIP, -4.0); _curl(.60); await wait(1.4)
	p.pulse = 84.0; _send(2); _creep = .10
	_tease(); await wait(1.7); Snd.play("scuttle0", HOLE, 2.0)
	await _until(func(): return _off > .95, 6.0)
	await wait(1.2)

func _burst() -> void:
	if from == "burst": _black = 0.0; _room_loops(); _phone = 2; _can_peel = true; _off = .7; _end = Vector3(0, -.95, .16); _loop("inwall", "inwall_loop", HOLE + Vector3(0, 0, .05), -9.0, .9)
	if _stuck > 0.0: _drop_phone()
	_amount("hole", 1.0); Snd.fade(_loops["inwall"], 6.0, 2.5); p.pulse = 96.0; p.breathing = true
	await wait(1.6)
	Snd.play("tube_die", tube, 4.0, "World", 1.2); _tube_to = 0.0; Snd.stop(_loops.get("tube")); await wait(.9)
	# From here on you only see them when the sign comes round.
	_loop("swarm", "swarm_loop", HOLE + Vector3(0, -.3, -.15), -30.0, 1.0); Snd.fade(_loops["swarm"], 24.0, 9.0)
	_start("burst", 0.0); _amount("burst", 1.0)
	if not _torn: _tear()
	_creep = .55; _door_free = true; await wait(3.0); Snd.play("scuttle1", Vector3(.8, .2, 1.3), 3.0); p.pulse = 118.0
	if not await _until(func(): return _in_bath(), 13.0): await _carry()
	await wait(.6)

func _hide() -> void:
	if from == "bath": _black = 0.0; _phone = 2; _tube = 0.0; _tube_to = 0.0; _start("burst", -20.0); _amount("burst", 1.0); _loop("swarm", "swarm_loop", Vector3(.5, .4, .7), -6.0, 1.0); p.place(Vector3(.30, _tall, -.50), Vector3.FORWARD, Vector3.UP); _creep = .3; p.pulse = 110.0; p.breathing = true; _door_free = true
	Snd.fade(_loops["swarm"], 0.0, .5)
	if not await _until(func(): return _shut > .93, 5.0):
		while _shut < .99: _shut = minf(_shut + get_process_delta_time() * 3.2, 1.0); await get_tree().process_frame
	_shut = 1.0; _door_free = false; Snd.play("bathdoor_shut", Vector3(.6, 1.0, 0), 2.0, "World", 1.2); _swing_v += Vector2(.9, .4); _buzz(.9, .12)
	Snd.fade(_loops["swarm"], -15.0, .15); _creep = .06; _start("gap", 0.0); _amount("gap", .22); _hide_kitchen(); p.pulse = 104.0
	_loop("drip", "neon_loop", LAMP, -22.0, .5)
	await wait(4.5); Snd.play("bathdoor_rattle", Vector3(.6, .3, 0), -5.0); p.pulse = 92.0; await wait(3.6); Snd.play("scuttle2", Vector3(.6, .02, -.05), 0.0); await wait(2.4)
	# The phone, in the other room.
	Snd.muffle(20000.0)
	for i in 3: Snd.play("phone_ring", PHONE, -9.0, "World", 1.1); await wait(3.3 if i < 2 else 1.6)
	Snd.play("machine_beep", PHONE, -9.0); await wait(1.5); await say("n8", PHONE, 3.0); await wait(.6)
	_amount("gap", .6); _creep = .16

func _wash() -> void:
	if from == "tap": _black = 0.0; _phone = 2; _tube = 0.0; _tube_to = 0.0; _shut = 1.0; _hide_kitchen(); _start("gap", -9.0); _amount("gap", .6); _loop("swarm", "swarm_loop", Vector3(.5, .4, .7), -15.0, 1.0); p.place(Vector3(-.20, _tall, -.55), Vector3.FORWARD, Vector3.UP); _creep = .16; p.pulse = 92.0; p.breathing = true
	_can_turn = true
	Snd.play("tap_drip1", HEAD + Vector3(0, -1.8, 0), 2.0, "World", 1.0); await wait(1.4); Snd.play("pipe_knock0", HEAD + Vector3(-.3, .4, 0), 0.0, "World", 1.0)
	var i := 0; var t0 := _now
	while _turn < 1.0 and _now - t0 < 28.0:
		await wait(.1); i += 1
		if i % 38 == 0 and _turn < .1: Snd.play("tap_drip%d" % (randi() % 3), HEAD + Vector3(0, -1.8, 0), 2.0, "World", 1.0)
	if _turn < 1.0: Snd.play("tap_turn0", tap, 0.0); create_tween().tween_property(self, "_turn", 1.0, 1.2); await wait(1.3)
	_turn = 1.0; _can_turn = false

func _pour() -> void:
	if from == "pour": _black = 0.0; _phone = 2; _tube = 0.0; _tube_to = 0.0; _shut = 1.0; _hide_kitchen(); _start("gap", -9.0); _amount("gap", .6); _loop("swarm", "swarm_loop", Vector3(.5, .4, .7), -15.0, 1.0); p.place(Vector3(-.45, _tall, -.55), Vector3.FORWARD, Vector3.UP); p.pulse = 92.0; p.breathing = true; _turn = 1.0
	await wait(.5); Snd.play("pipe_knock1", HEAD + Vector3(-.3, .5, 0), 4.0, "World", 1.0); _shudder(.3); await wait(.6)
	var g = Snd.play("gurgle", HEAD + Vector3(-.2, .1, 0), 2.0, "World", 1.0); p.pulse = 100.0; var t := 0.0
	while t < 1.9: _shudder(.10 + .05 * t); await wait(.12); t += .12
	Snd.fade(g, -40.0, .25, true)
	# One.
	_let_fall(rose.global_transform * Vector3(0, -.075, .345), Vector3(.35, -.1, .06), 1); Snd.play("scuttle0", HEAD, -2.0); await wait(.62); Snd.play("pat2", Vector3(-.55, .1, -.7), 4.0); await wait(1.0)
	# All of them.
	Snd.play("shower_cough", HEAD, 7.0, "World", 1.0); _shudder(1.0); _start("fall", 0.0); _amount("fall", .55); _start("pool", .4); _amount("pool", 1.0); p.pulse = 128.0
	_loop("pour", "pour_loop", HEAD + Vector3(.2, -.6, 0), -14.0, 1.0); Snd.fade(_loops["pour"], 17.0, 3.0); _start("chest", 0.0); _amount("chest", .45); _creep = 1.6
	_pats(15.0); await wait(3.4)
	_start("lampbugs", 0.0); _amount("lampbugs", 1.0); tween(8.0, func(v): _bulb = v, 1.0, .30)
	# The other drain.
	var g2 = Snd.play("gurgle", _pan.position + Vector3(0, .3, 0), 7.0, "World", 1.0, .72); for i in 9: await wait(.2); if i == 5: Snd.play("pipe_knock2", _pan.position + Vector3(0, .5, -.3), 4.0, "World", 1.0, .8)
	Snd.fade(g2, -40.0, .3, true); Snd.play("shower_cough", _pan.position + Vector3(0, .4, 0), 8.0, "World", 1.0, .78); _start("geyser", 0.0); _amount("geyser", 1.0); _start("bowl", 0.0); _amount("bowl", 1.0); _swing_v += Vector2(-.9, 1.1); p.pulse = 134.0
	await wait(3.4); _amount("geyser", .35)
	Snd.play("head_off", HEAD + Vector3(0, -.3, 0), 6.0, "World", 1.0); _head_comes_off(); _start("walls", 0.0); _amount("walls", 1.0); _bang(); _amount("fall", 1.0); _amount("chest", 1.0); Snd.fade(_loops["pour"], 21.0, .4); _loop("big", "swarm_big_loop", null, -26.0); Snd.fade(_loops["big"], 18.0, 5.0); _swing_v += Vector2(1.6, -1.1); p.pulse = 140.0
	await wait(3.6); _on_face(0); await wait(1.3); _on_face(1); await wait(.9); _on_face(2); _on_face(3)
	await wait(2.4); _flick(); await wait(1.2)

## Then every one of them wants to be somewhere else, and you find out why.
func _drain() -> void:
	if from in ["drain", "climb", "leap"]:
		_black = 0.0; _phone = 2; _tube = 0.0; _tube_to = 0.0; _shut = 1.0; _hide_kitchen(); _loop("swarm", "swarm_loop", Vector3(.5, .4, .7), -15.0, 1.0); p.place(Vector3(-.25, _tall, -.62), Vector3(1, 0, -.45), Vector3.UP); p.breathing = true; _turn = 1.0; _bulb = .3; rose.visible = false
		_start("pool", -30.0); _amount("pool", 1.0); _start("walls", -30.0); _amount("walls", 1.0); _loop("big", "swarm_big_loop", null, -8.0); _loop("pour", "pour_loop", HEAD, -8.0); _start("bowl", -10.0); _amount("bowl", 1.0); _on = [6.0, 5.0]; _on_to = [6.0, 5.0]; await wait(.6)
	if from == "drain" or from != "leap" and from != "climb": await _they_leave(); await _feel_about()
	if from != "leap": await _it_comes()
	await _it_leaps()

func _they_leave() -> void:
	p.pulse = 146.0; _creep = 0.0; Snd.play("scatter", null, 2.0, "Body")
	for n in ["pool", "walls"]: for m: ShaderMaterial in _swarms[n]: m.set_shader_parameter("flee", _now - m.get_meta("t0", 0.0))
	for n in ["fall", "geyser", "bowl"]: for m: ShaderMaterial in _swarms[n]: m.set_shader_parameter("stop", _now - m.get_meta("t0", 0.0))
	create_tween().tween_method(func(v): _amount("chest", v), _amount_of("chest"), 0.0, 1.6); create_tween().tween_method(func(v): _amount("gap", v), _amount_of("gap"), 0.0, 1.2); create_tween().tween_method(func(v): _amount("lampbugs", v), _amount_of("lampbugs"), 0.0, 1.0)
	for k in ["pour", "big"]: if _loops.has(k): Snd.fade(_loops[k], -60.0, 3.4, true)
	Snd.fade(_loops["swarm"], -30.0, 3.0); tween(2.6, func(v): _bulb = v, _bulb, .92)
	for i in 14:
		await wait(.13)
		if i % 3 == 0 and i / 3 < _face.size(): _face[i / 3].visible = false
		for k in 2: if _on[k] >= 1.0 and p.hands[k].seen: _let_fall(_bug_at(k, int(_on[k]) - 1).origin, Vector3(randf_range(-.8, .8), .4, randf_range(-.8, .8)), 1); _on[k] -= 1.0; _on_to[k] = _on[k]
	_on_to = [0.0, 0.0]; await wait(1.6); p.pulse = 118.0; await wait(1.2)
	for i in 2: Snd.play("basin_drip%d" % i, DRAIN, 3.0, "World", 1.0); await wait(1.5)

func _feel_about() -> void:
	Snd.play("basin_gurgle", DRAIN, 6.0, "World", 1.0); p.pulse = 126.0; await wait(1.2); _swing_v += Vector2(.5, -.3); await _until(func(): return _sees(DRAIN), 6.0)
	# Two feelers, through a hole you could not get your thumb into.
	big.visible = true; big.only_feelers = true; big.clip = DRAIN.y - .03; big.root = Transform3D(Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), DRAIN + Vector3(0, -.05, 0)); big.reach = p.eye()
	tween(2.8, func(v): big.out = v, 0.0, .62); for i in 5: Snd.play("feel%d" % (i % 3), DRAIN + Vector3(0, .1, 0), 1.0, "World", .8, randf_range(.9, 1.1)); await wait(.62)
	await wait(1.7); Snd.play("feel_gone", DRAIN, 4.0, "World", .8); tween(.22, func(v): big.out = v, .62, 0.0); await wait(1.9); big.visible = false; big.only_feelers = false

func _it_comes() -> void:
	p.pulse = 138.0; await _until(func(): return _sees(DRAIN), 3.0)
	for i in 2:
		Snd.play("china_hit%d" % i, DRAIN, 6.0 + 2.0 * i, "World", 1.2); _jolt = .030 + .015 * i; _swing_v += Vector2(.8, -.6); _buzz(.5 + .2 * i, .10)
		if i == 1: _flick()
		await wait([.95, .55][i])
	Snd.play("china_break", DRAIN, 9.0, "World", 1.4); basin[0].visible = false; basin[1].visible = true; _jolt = .05; _burst_china(); _buzz(1.0, .22); _swing_v += Vector2(-1.8, 1.4); p.pulse = 152.0
	big.visible = true; big.out = 1.0; big.clip = DRAIN.y - .035; var a := _pose(0); big.global_transform = Transform3D(a.basis.scaled(Vector3.ONE * big.big), a.origin); big.from = a; big.to = a; big.way = 1.0; big.strain = 1.0; big.gape = .2; big.chew = .3
	for i in 6: var s := 1.0 if i < 3 else -1.0; big.stand(i, DRAIN + Vector3(-.04, -.10 - .05 * (i % 3), .04 * s)); big.free[i] = false
	big.snap(); await wait(.35)
	_step_out(0, _rim(0)); Snd.play("big_step0", _rim(0), 4.0); await wait(.42); _step_out(3, _rim(3)); Snd.play("big_step1", _rim(3), 4.0); await wait(.45)
	Snd.play("big_haul", DRAIN + Vector3(0, .1, 0), 6.0, "World", 1.0); _climb(1, 1.5); await wait(1.3)
	for i in [1, 4]: _step_out(i, _rim(i)); await wait(.2)
	big.strain = .35; await wait(.9)
	Snd.play("big_haul", DRAIN + Vector3(0, .2, 0), 7.0, "World", 1.0, .9); big.strain = .9; _climb(2, 1.6); await wait(.8)
	for i in [2, 5]: _step_out(i, _rim(i)); await wait(.22)
	await wait(.8); big.strain = .1; big.clip = -9.0; big.chew = .55
	# It has found you.
	await wait(1.5); Snd.play("feel0", big, 2.0); await wait(1.2)

func _it_leaps() -> void:
	if from == "leap":
		big.visible = true; big.out = 1.0; basin[0].visible = false; basin[1].visible = true; _bulb = .92; var a := _pose(2); big.global_transform = Transform3D(a.basis.scaled(Vector3.ONE * big.big), a.origin); big.from = a; big.to = a; for i in 6: big.stand(i, _rim(i))
		big.snap(); _perched = 2; await wait(1.2)
	Snd.play("big_hiss", big, 9.0, "World", 1.0); _climb(3, .8); big.chew = 1.0; tween(.7, func(v): big.spread = v, 0.0, .55)
	for i in [0, 3]: big.free[i] = true
	_rearing = true; p.pulse = 160.0; _flick(); await wait(1.45)
	# Up, and at you.
	_rearing = false; _perched = -1; big.hold = true; big.spread = 1.0; big.buzz = 1.0; _fly0 = big.global_transform.orthonormalized(); _fly = 0.0; Snd.play("big_wings", big, 8.0, "World", 1.0); Snd.play("breath_sharp", null, 0.0, "Body")
	for i in 6: big.free[i] = true
	await wait(FLIGHT); Snd.play("big_land", null, 6.0, "Body"); _loops["face"] = Snd.play("big_face_loop", null, 3.0, "Body"); _buzz(1.0, 1.0); p.pulse = 176.0; Snd.muffle(4200.0)
	await wait(.5); big.buzz = .35; _buzz(.8, 1.0); await wait(1.0); _buzz(1.0, 1.0); _flick(); await wait(.55)
	tween(.30, func(v): big.gape = v, .2, 1.15); big.chew = 0.0; await wait(.42)
	Snd.play("big_bite", null, 8.0, "Body"); _black = 1.0; _buzz(1.0, .4); Snd.stop(_loops["face"]); p.pulse = 0.0; p.breathing = false; big.visible = false
	for k in ["swarm", "drip"]: if _loops.has(k): Snd.fade(_loops[k], -60.0, .4, true)

func _after() -> void:
	set_process(false); p.dark(1.0); await wait(1.7); Snd.stop_all(.5); Snd.muffle(20000.0); await wait(.7)

# ---------------------------------------------------------------- the big one

const BASIN := Vector3(1.15, 0, -1.06)   # on the right-hand wall, facing into the room
const DRAIN := Vector3(.935, .67, -1.06)
const FLIGHT := .40
var big: Monster
var basin: Array[Node3D] = []            # whole, and not
var _jolt := 0.0
var _perched := -1
var _rearing := false
var _fly := -1.0
var _fly0 := Transform3D.IDENTITY
var _bits: Array = []
var _bit_mesh: MultiMesh
var _mirror: ShaderMaterial

func _by_basin(v: Vector3) -> Vector3: return BASIN + Vector3(-v.z, v.y, v.x)
func _rim(i: int) -> Vector3: var s := 1.0 if i < 3 else -1.0; return _by_basin([Vector3(.150 * s, .826, .405), Vector3(.262 * s, .826, .275), Vector3(.225 * s, .826, .085)][i % 3])
func _sees(q: Vector3) -> bool: return (-p.cam.global_basis.z).normalized().dot((q - p.eye()).normalized()) > .80
func _step_out(i: int, at: Vector3) -> void: big.stand(i, at)
func _climb(k: int, sec: float) -> void: _perched = k; big.go(_pose(k)); create_tween().tween_property(big, "way", 1.0, sec)

## 0 down in the pipe, 1 half out, 2 on the edge of the basin, 3 reared up. Always with its belly to you.
func _pose(k: int) -> Transform3D:
	var o := p.eye() - DRAIN; o.y = 0.0; o = o.normalized(); if o.x > -.5: o = Vector3(-.5, 0, signf(o.z) * .87).normalized()
	var z: Vector3 = [Vector3.UP, Vector3.UP * .95 + o * .22, Vector3.UP * .62 + o * .78, Vector3.UP * .97 + o * .20][k]; z = z.normalized(); var x := (-o).cross(Vector3.UP).normalized(); var y := z.cross(x)
	return Transform3D(Basis(x, y, z), DRAIN + [Vector3(0, -.34, 0), Vector3(0, .05, 0), Vector3(0, .285, 0) + o * .02, Vector3(0, .36, 0) - o * .03][k])

func _monster(dt: float) -> void:
	_jolt = move_toward(_jolt * exp(-dt * 9.0), 0.0, dt * .002); for b in basin: b.position = BASIN + Vector3(sin(_now * 83.0) * .25, absf(sin(_now * 61.0)), sin(_now * 71.0) * .25) * _jolt
	for q in _bits:
		if q[3]: continue
		q[1].y -= 9.8 * dt; q[0] += q[1] * dt; q[2] += dt
		if q[0].y < .012: q[0].y = .012; q[1] = Vector3(q[1].x * .35, -q[1].y * .22, q[1].z * .35); if absf(q[1].y) < .25: q[3] = true
		q[0].x = clampf(q[0].x, B[0] + .02, B[1] - .02); q[0].z = clampf(q[0].z, B[2] + .02, B[3] - .03)
	for i in _bits.size(): _bit_mesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(i * 1.3 + _bits[i][2] * 9.0, i * 2.1, i + _bits[i][2] * 7.0) if not _bits[i][3] else Vector3(.1 * sin(i), i * 2.1, .12 * cos(i))).scaled(Vector3.ONE * _bits[i][4]), _bits[i][0]))
	if not big.visible: return
	var e := p.eye(); big.reach = big.reach.lerp(e, 1.0 - exp(-dt * 5.0))
	for h in p.hands:
		if not h.seen or _fly >= 0.0 or h.palm().distance_to(DRAIN + Vector3(0, .25, 0)) > .34: continue
		big.reach = h.palm()                                                     # a hand is closer than a face
		if fmod(_now, .4) < dt: h.buzz(.25, .05)
	if _perched >= 0 and big.way >= 1.0:
		var t := _pose(_perched); big.to = Transform3D(Basis(big.to.basis.get_rotation_quaternion().slerp(t.basis.get_rotation_quaternion(), 1.0 - exp(-dt * 2.0))), big.to.origin.lerp(t.origin, 1.0 - exp(-dt * 2.0)))
	if _rearing:
		for i in [0, 3]: var s := 1.0 if i < 3 else -1.0; big.want[i] = big.global_transform * Vector3(.46 * s, -.26, .50 + .05 * sin(_now * 6.0 + i))
	if _fly >= 0.0:
		_fly += dt; var c: Transform3D = p.cam.global_transform.orthonormalized(); var k := clampf(_fly / FLIGHT, 0.0, 1.0); var on := _fly - FLIGHT; var grab := maxf(on, 0.0)
		var face := c * Transform3D(Basis(Vector3.RIGHT, Vector3(0, .05, -1).normalized(), Vector3(0, 1, .05).normalized()), Vector3(.006 * sin(grab * 23.0), -.190 + .008 * sin(grab * 31.0) + .030 * smoothstep(1.9, 2.4, on), -.180 + .012 * sin(grab * 17.0) + .040 * smoothstep(2.05, 2.45, on)))
		var t := _fly0.interpolate_with(face, k * k * (1.6 - .6 * k)) if k < 1.0 else face; t.origin += Vector3.UP * sin(PI * k) * .10; big.global_transform = Transform3D(t.basis.scaled(Vector3.ONE * big.big), t.origin)
		for i in 6: var s := 1.0 if i < 3 else -1.0; big.want[i] = c * ([Vector3(.150 * s, .115, -.03), Vector3(.170 * s, -.04, .01), Vector3(.155 * s, -.26, -.03)][i % 3] + Vector3(0, .03 * sin(_now * 11.0 + i * 2.0), .02 * sin(_now * 13.0 + i)))
		if k < 1.0:
			for i in 6: big.toes[i] = big.toes[i].lerp(big.want[i], 1.0 - exp(-dt * 16.0))
	big.tick(dt)

func _burst_china() -> void:
	for i in 30: var a := randf() * TAU; _bits.append([DRAIN + Vector3(cos(a) * .07, .06, sin(a) * .07), Vector3(cos(a) * randf_range(.3, 1.6), randf_range(1.2, 3.4), sin(a) * randf_range(.3, 1.6)), 0.0, false, randf_range(.35, 1.0)])
	_bit_mesh.visible_instance_count = 30

func _make_basin() -> void:
	for id in ["basin", "basin_broken"]: var n := Node3D.new(); bath.add_child(n); n.position = BASIN; n.rotation.y = -PI * .5; Build.model(n, id, Mat.baked(id)); basin.append(n)
	basin[1].visible = false; var chrome := _tex("enamel", Color(.50, .49, .44)); var dark := Mat.plain(Color(.012, .010, .008), .8); var n := Node3D.new(); bath.add_child(n)
	for b in basin: var sp := Build.model(b, "spout", chrome); sp.scale = Vector3.ONE * .82; sp.position = Vector3(0, .862, .052)
	for i in 5: Build.box(basin[0], Vector3(0, .672, .203 + .006 * i), Vector3(.034, .002, .0022), dark)
	Build.tube(n, _by_basin(Vector3(-.12, .30, .02)), _by_basin(Vector3(-.12, .72, .02)), .009, chrome, 8); Build.tube(n, _by_basin(Vector3(.12, .30, .02)), _by_basin(Vector3(.12, .72, .02)), .009, chrome, 8)
	# a little cupboard with a mirror that has nearly gone
	var tin := _all_round("enamel", Color(.60, .58, .50), 1.6); Build.box(n, _by_basin(Vector3(0, 1.45, .055)), Vector3(.11, .50, .40), tin); var glass := ShaderMaterial.new(); glass.shader = load("res://episodes/no_vacancy/mirror.gdshader"); glass.set_shader_parameter("tile", load("res://art/tiles_a.png")); glass.set_shader_parameter("dirt", load("res://art/stain_a.png")); glass.set_shader_parameter("lamp", LAMP); _mirror = glass
	Build.panel(n, _by_basin(Vector3(0, 1.45, .1115)), Vector2(.35, .45), Vector3.LEFT, Vector3.UP, glass, Rect2(0, 0, 1, 1)); Build.box(n, _by_basin(Vector3(.10, .836, .075)), Vector3(.045, .018, .07), Mat.plain(Color(.62, .55, .34), .45)); Build.merge(n)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; var sh: Node = load("res://art/basin_shard.glb").instantiate(); mm.mesh = (sh.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh; sh.free(); mm.instance_count = 30; mm.visible_instance_count = 0; _bit_mesh = mm
	for i in 30: mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * .001), DRAIN))
	var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.material_override = Mat.baked("basin_shard"); o.custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 4, 6)); bath.add_child(o)
	big = Monster.new(); add_child(big); big.setup(4); big.visible = false; big.process_mode = Node.PROCESS_MODE_DISABLED; big.stepped.connect(func(at: Vector3): Snd.play("big_step%d" % (randi() % 3), at, -1.0, "World", 1.0, randf_range(.9, 1.1)))

# ---------------------------------------------------------------- the walls

var _head_room := Solid.new()
var _hand_room := Solid.new()

## What is solid right now: that changes with the door, and with the hole in the wall.
func _walls() -> void:
	var kit := AABB(Vector3(K[0], 0, K[2]), Vector3(K[1] - K[0], TALL, K[3] - K[2])); var ba := AABB(Vector3(B[0], 0, B[2]), Vector3(B[1] - B[0], TALL, B[3] - B[2])); var w: float = DOOR[1] - DOOR[0]
	var shut := _shut > .60 or _bath_on; var e := p.cam.global_position; var there := e.z < -.02; var between := absf(e.z) < .40 and e.x > DOOR[0] - .1
	if shut: _head_room.rooms.assign([ba]); _hand_room.rooms.assign([ba])
	else:
		_head_room.rooms.assign([kit, ba, AABB(Vector3(DOOR[0], 0, -.45), Vector3(w, DOOR[2], .90))]); var hands: Array[AABB] = [AABB(Vector3(DOOR[0], 0, -1.0), Vector3(w, DOOR[2], 2.0))]
		if not there or between: hands.append(kit); hands.append(AABB(Vector3(K[0] - .06, 1.15, .15), Vector3(.5, .80, .70)))
		if there or between: hands.append(ba)
		if _off > .5: hands.append(AABB(Vector3(HOLE.x - .22, HOLE.y - .34, 1.3), Vector3(.44, .68, .44)))
		_hand_room.rooms.assign(hands)
	if _head_room.blocks.is_empty():
		for r in [_head_room, _hand_room]:
			r.block(Vector3(-1.55, 0, .05), Vector3(-.97, .90, 1.0), AABB(Vector3(-1.43, .76, .27), Vector3(.34, .30, .46))); r.block(Vector3(-1.55, 0, 1.0), Vector3(-.935, 1.56, 1.60))
			r.block(Vector3(-.08, 0, -1.45), Vector3(.36, .78, -1.25)); r.block(Vector3(-.05, 0, -1.25), Vector3(.33, .425, -.80), AABB(Vector3(.0, .24, -1.17), Vector3(.28, .4, .30)))
			r.block(Vector3(.70, .60, -1.345), Vector3(1.15, .825, -.775), AABB(Vector3(.76, .67, -1.25), Vector3(.30, .4, .38))); r.block(Vector3(1.04, 1.20, -1.26), Vector3(1.15, 1.70, -.86))
			r.block(Vector3(B[0], 1.93, -.79), Vector3(-.93, 2.06, -.71))
	_head_room.blocks[0][1] = AABB()

# ---------------------------------------------------------------- small helpers for the script

func say(id: String, at = handset, vol := -2.0) -> void: Snd.play(id, at, vol, "World", 1.0 if not at is Node3D else (.13 if _stuck > 0.0 else .42)); await wait(Snd.length(id))

func _until(f: Callable, sec: float) -> bool:
	var end := _now + sec
	while not f.call():
		if _now > end: return false
		await get_tree().process_frame
	return true

func _loop(n: String, id: String, at, vol: float, ref := 1.0) -> void:
	if _loops.has(n): Snd.stop(_loops[n])
	_loops[n] = Snd.play(id, at, vol, "World", ref)

func _room_loops() -> void:
	_loop("fridge", "fridge_loop", Vector3(-1.25, .5, 1.3), -15.0); _loop("tube", "tube_loop", tube, -23.0); _loop("tv", "tv_loop", Vector3(3.2, 1.2, .6), -9.0, 1.6); _loop("sign", "neon_loop", Vector3(-1.7, 1.6, .5), -22.0)

func _ring() -> void:
	while _ringing: Snd.play("phone_ring", PHONE, -3.0, "World", 1.0); _buzz(.05, .05); await wait(3.4)

## It moves behind the paper, and stops when it hears you.
func _scuttling() -> void:
	var i := 0
	while _can_peel and _tube_to > 0.0:
		Snd.play("scuttle%d" % (i % 3), HOLE + Vector3(randf_range(-.28, .28), randf_range(-.45, .5), -.02), lerpf(-3.0, 5.0, minf(i / 7.0, 1.0)), "World", .9, randf_range(.8, 1.1)); i += 1; await wait(randf_range(.8, 2.1))

func _pick_up_for_you() -> void: _phone = 1; Snd.play("machine_beep", PHONE, -6.0); Snd.play("phone_up", PHONE, -4.0)
func _lit_no() -> void:
	for v in [1.0, 0.0, 1.0, .2, 1.0]: _no = v; await wait(.11)
	Snd.play("tube_tick", Vector3(-1.7, 1.6, .5), -8.0)

func _tease() -> void:
	# whichever hand is on the paper finds out first
	var k := 1 if p.hands[1].seen and (not p.hands[0].seen or p.hands[1].palm().distance_to(HOLE) < p.hands[0].palm().distance_to(HOLE)) else 0
	if p.hands[k].seen and p.hands[k].palm().distance_to(HOLE) < .75: _on_to[k] = 3.0; Snd.play("scuttle1", p.hands[k], 2.0); p.hands[k].buzz(.35, .25)

func _curl(to: float) -> void: create_tween().tween_method(func(v): _off = maxf(_off, v), _off, to, .9).set_trans(Tween.TRANS_QUAD)
func _in_bath() -> bool: return p.eye().z < -.30
func _buzz(a: float, s: float) -> void: for h in p.hands: h.buzz(a, s)

## You did not walk, or could not. You are carried: a blink, and running feet.
func _carry() -> void:
	Snd.play("breath_sharp", null, -2.0, "Body"); tween(.35, func(v): _black = v, 0.0, 1.0); await wait(.45)
	for i in 3: Snd.play("knock%d" % (i + 1), p.eye() + Vector3(.1 - .2 * (i % 2), -1.5, -.1), -4.0, "World", 1.0, .62); await wait(.27)
	p.place(Vector3(.30, _tall, -.50), Vector3.FORWARD, Vector3.UP); tween(.4, func(v): _black = v, 1.0, 0.0); await wait(.2)

func _pats(sec: float) -> void:
	var end := _now + sec
	while _now < end:
		var q := p.eye() + Vector3(randf_range(-.25, .25), randf_range(-.75, .10), randf_range(-.2, .2)); Snd.play("pat%d" % (randi() % 5), q, randf_range(-7.0, 1.0), "World", .5, randf_range(.85, 1.2)); p.hands[randi() % 2].buzz(randf_range(.15, .5), .03); await wait(randf_range(.10, .34))

func _shudder(k: float) -> void: _shake = maxf(_shake, k)
var _shake := 0.0

func _flick() -> void: for v in [.12, .40, .06, .32]: _bulb = v; await wait(.13)

func _head_comes_off() -> void:
	var n := rose; _shake = 0.0; var v := Vector3(.35, .2, 0); var t := 0.0
	while t < .62 and is_instance_valid(n): var dt := get_process_delta_time(); t += dt; v.y -= 9.8 * dt; n.global_position += v * dt; n.rotate_object_local(Vector3.RIGHT, 5.0 * dt); await get_tree().process_frame
	Snd.play("head_off", Vector3(-.8, .1, -.7), 0.0)

## The rest of them would like to come in too.
func _bang() -> void:
	for i in 4: await wait([.8, 1.1, 1.6, 1.0][i]); Snd.play("bathdoor_rattle", Vector3(.6, .8, 0), 2.0 + i, "World", 1.2, 1.0 - .05 * i); _buzz(.4, .08); _swing_v += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * .8; _shudder(.4)

func _on_face(i: int) -> void:
	var n := _face[i]; n.visible = true; n.set_meta("t", 0.0); Snd.play("pat%d" % (i % 5), p.cam.global_transform * Vector3(.06 - .04 * i, .05, -.08), 3.0, "Body", .12); Snd.play("scuttle%d" % (i % 3), p.cam.global_transform * Vector3(.06 - .04 * i, .03, -.08), 2.0, "Body", .12)

# ================================================================ every frame

func _process(dt: float) -> void:
	_now += dt
	for k in _swarms: for m: ShaderMaterial in _swarms[k]: m.set_shader_parameter("now", _now - m.get_meta("t0", 0.0)); m.set_shader_parameter("shoe0", _shoe(0)); m.set_shader_parameter("shoe1", _shoe(1)); m.set_shader_parameter("you", p.eye())
	for m: ShaderMaterial in _swarms["fall"]: var to := p.eye() - HEAD; to.y = 0.0; m.set_shader_parameter("aim", to.normalized() * clampf(to.length() / .55, .30, 1.7) + Vector3(0, -.3, 0))
	for m in _on_mats: m.set_shader_parameter("now", _now)
	for r in roaches: (r.get_meta("body") as MultiMeshInstance3D).multimesh.set_instance_custom_data(0, Color(.4, .5, 1.3 if r._moving else 0.0, .5))
	_walls(); _lights(dt); _hold(dt); _paper(dt); _door(dt); _taps(dt); _crawl(dt); _faces(dt); _monster(dt); p.dark(_black)

func _shoe(i: int) -> Vector3: return body._foot[i] if body._foot[i] != Vector3.INF else Vector3(0, -9, 0)

func _lights(dt: float) -> void:
	var beat := fmod(_now, 2.3); _sign = move_toward(_sign, 1.0 if beat < 1.25 else 0.0, dt * 9.0); var s := _sign * (.93 + .07 * sin(_now * 60.0))
	pane.set_shader_parameter("lit", s); pane.set_shader_parameter("no", _no * s)
	_tube = lerpf(_tube, _tube_to, 1.0 - exp(-dt * (9.0 if _tube_to > 0.0 else 26.0))); var fl := _tube * (1.0 - .05 * absf(sin(_now * 37.0)) - (.45 if sin(_now * 1.31) + sin(_now * 2.77) + sin(_now * 7.1) > 2.25 else 0.0)); if _tube_to == 0.0 and _tube > .02: fl = _tube * float(int(_now * 21.0) % 2)
	tube.light_energy = 1.55 * fl; _tube_mat.albedo_color = Color(.82, .92, .80) * maxf(fl, .03) * 1.15; _tube_glow.set_shader_parameter("power", .34 * fl)
	neon.light_energy = (.30 + 2.6 * (1.0 - _tube)) * s; env.ambient_light_color = Color(.115, .120, .105).lerp(Color(.040, .028, .030), 1.0 - _tube) if not _bath_on else Color(.20, .155, .105) * (.25 + .75 * _bulb)
	var b := _bulb * (1.0 - .03 * sin(_now * 50.0)); bulb.light_energy = 1.7 * b; _fill.light_energy = .42 * b; _bulb_mat.albedo_color = Color(1.0, .84, .60) * maxf(b, .02); _bulb_glow.set_shader_parameter("power", .30 * b); _mirror.set_shader_parameter("lit", b)
	spill.light_energy = 2.6 * b * (1.0 - _shut); under_door.set_shader_parameter("power", .22 * s * (1.0 if _shut > .9 else 0.0))
	_swing_v += (-_swing * 17.0 - _swing_v * .35 + Vector2(sin(_now * .7), cos(_now * .9)) * .05) * dt; _swing += _swing_v * dt; lamp.rotation = Vector3(_swing.y, 0, _swing.x)
	_shake = maxf(_shake - dt * .9, 0.0); if _shake > 0.0: rose.rotation = Vector3(sin(_now * 71.0), sin(_now * 57.0) * .5, sin(_now * 63.0)) * _shake * .06

var _tube_mat: StandardMaterial3D
var _bulb_mat: StandardMaterial3D
var _tube_glow: ShaderMaterial
var _bulb_glow: ShaderMaterial
var under_door: ShaderMaterial
var _fill: OmniLight3D
var _bath_on := false

# ---------------------------------------------------------------- the phone

func _hold(_dt: float) -> void:
	if _stuck > 0.0: _on_the_ear(_dt)
	else: _in_the_hand(_dt)
	if _phone == 2 and _have.is_empty():                                   # hangs by its cord, turning
		var rest := PHONE + Vector3(-.06, -.62, .10); _fall_v += ((rest - handset.global_position) * 30.0 - _fall_v * 2.2) * _dt; handset.global_position += _fall_v * _dt
		var turn := Basis(Vector3.UP, .8 * sin(_now * 1.1)) * Basis(Vector3.BACK, PI + .12 * sin(_now * 2.0)); handset.global_basis = Basis(handset.global_basis.orthonormalized().get_rotation_quaternion().slerp(turn.get_rotation_quaternion(), 1.0 - exp(-_dt * 6.0)))
	var a := PHONE + Vector3(-.05, -.105, .025); var b := handset.global_transform * Vector3(0, -.10, -.008); var pts := PackedVector3Array(); var L := a.distance_to(b); var sag := sqrt(maxf(.80 * .80 - L * L, 0.0)) * .40
	for i in 16: var t := i / 15.0; pts.append(a.lerp(b, t) + Vector3(0, -4.0 * sag * t * (1.0 - t), 0))
	cord.set_shader_parameter("pts", pts)
var _fall_v := Vector3.ZERO
var _settle := 0.0
var _call := false                       # somebody is on the line
var _held := 0.0                         # how long it has been in your hand
var _lost := 0.0                         # and how long the hand has been out of the headset's sight
var _stuck := 0.0                        # on its way to your ear, 1 there
var _stuck_from := Transform3D.IDENTITY
var _side := 1.0                         # 1 your right ear, -1 the left

func _in_the_hand(dt: float) -> void:
	for h in p.hands:
		if _have.has(h):
			var close: bool = _call and minf(handset.global_position.distance_to(_ear_spot(1.0)), handset.global_position.distance_to(_ear_spot(-1.0))) < .32; _held += dt
			if h.holding():
				# It settles across the palm, as a phone does: the ear end by your thumb, both cups looking out of the hand.
				_lost = 0.0; _settle = minf(_settle + dt / .16, 1.0); var held: Transform3D = _have[h]; handset.global_transform = Transform3D(h.turned(), h.grip()) * held.interpolate_with(_across(h), smoothstep(0.0, 1.0, _settle))
				if close or _call and _held > 3.5: _to_the_ear(h)
			elif not h.seen and close: _to_the_ear(h)                              # the headset cannot see a hand beside your head
			elif not h.seen and _lost < .4: _lost += dt
			else: _drop_phone()
		elif _have.is_empty() and h.seen and h.holding() and _reaches(h, handset.global_position, handset.global_basis.y * .10, .12):
			_take(h); _held = 0.0
			if _phone == 0: Snd.play("phone_up", PHONE, 0.0)
			_phone = 1

func _take(h: Hand) -> void: _have[h] = Transform3D(h.turned(), h.grip()).affine_inverse() * handset.global_transform.orthonormalized(); h.buzz(.4, .05); _settle = 0.0; _lost = 0.0
func _drop_phone() -> void: _have.clear(); _stuck = 0.0; _phone = 2; Snd.play("phone_drop", handset, -4.0); _fall_v = Vector3.ZERO

func _to_the_ear(h: Hand) -> void:
	var cam: Transform3D = p.cam.global_transform.orthonormalized(); var x: float = (cam.affine_inverse() * h.grip()).x
	_side = (-1.0 if h.left else 1.0) if absf(x) < .05 else signf(x); _stuck = .001; _stuck_from = cam.affine_inverse() * handset.global_transform.orthonormalized(); h.buzz(.2, .04)

## For as long as somebody is talking it is part of your head: the earpiece flat on your ear, the other end at your mouth.
## After that it leaves with your hand, or drops if your hand has already gone.
func _on_the_ear(dt: float) -> void:
	_stuck = minf(_stuck + dt / .28, 1.0); var cam: Transform3D = p.cam.global_transform.orthonormalized()
	var cup := Vector3((EAR.x + .020) * _side, EAR.y, EAR.z); var y := (cup - Vector3(MOUTH.x * _side, MOUTH.y, MOUTH.z)).normalized(); var z := Vector3(-_side, 0, 0); z = (z - y * z.dot(y)).normalized()
	handset.global_transform = cam * _stuck_from.interpolate_with(Transform3D(Basis(y.cross(z), y, z), cup - y * .082), smoothstep(0.0, 1.0, _stuck))
	if _call: return
	for h in _have.keys():
		var off: float = h.grip().distance_to(handset.global_position)
		if not h.seen or off < .14: continue
		if h.holding() and off < .30: _stuck = 0.0; _take(h)
		else: _drop_phone()

## Where the handset sits in a closed hand, seen from the hand.
func _across(h: Hand) -> Transform3D:
	var up: Vector3 = (h.shown[6] - h.shown[21]).normalized(); var out := h.palm_normal(); out = (out - up * out.dot(up)).normalized(); var b := Basis(up.cross(out), up, out)
	return Transform3D(h.turned(), h.grip()).affine_inverse() * Transform3D(b, h.grip() + b * Vector3(0, 0, .024))

## Is a hand near a rod through c, reaching half to either side?
func _reaches(h: Hand, c: Vector3, half: Vector3, r: float) -> bool:
	var g := h.grip(); var q := Geometry3D.get_closest_point_to_segment(g, c - half, c + half); return g.distance_to(q) < r

# ---------------------------------------------------------------- the wallpaper

func _paper(dt: float) -> void:
	if not is_instance_valid(strip) or not strip.visible: return
	var held: Hand = null
	if _can_peel and not _torn:
		for h in p.hands:
			if not h.seen or not h.holding() or _have.has(h): _grab.erase(h); continue
			var g := strip.global_transform.affine_inverse() * h.grip()
			if not _grab.has(h):
				var tip := g.distance_to(_end) < .14 or (absf(g.x) < .36 and g.y > -_off - .10 and g.y < .10 and g.z < .16)
				_grab[h] = 1 if tip else 0
				if tip: h.buzz(.3, .04); _pulled = true; _last_end = g
			if _grab[h] == 1: held = h
	_flap = maxf(_flap - dt * .45, 0.0)
	if _lure and not _pulled:                                                      # you can feel that it is loose before you take hold of it
		_nudge -= dt
		for h in p.hands: if h.seen and _nudge < 0.0 and h.grip().distance_to(strip.global_transform * _end) < .20: _nudge = .32; h.buzz(.22, .04); _flap = maxf(_flap, .35)
	if held:
		var g := strip.global_transform.affine_inverse() * held.grip(); _end = _end.lerp(g, 1.0 - exp(-dt * 18.0)); var down := maxf(-_end.y, .02); var out := Vector2(_end.x * .5, _end.z).length()
		var want := (down * down + out * out) / (2.0 * down) * 1.02; if _end.y > -.03: want = _off + out * dt * 1.5
		var grow := clampf(want - _off, 0.0, dt * 1.5); _off = minf(_off + grow, HIGH); _rip += grow
		if _rip > .10: _rip = 0.0; Snd.play("paper_rip%d" % (randi() % 3), strip.global_transform * Vector3(0, -_off, .02), -5.0, "World", .8, randf_range(.9, 1.15)); held.buzz(.35, .06)
		if _off > .97 and out > .10: _tear()
	elif not _torn:
		var hang := Vector3(.02 * sin(_now * 1.3), -_off - .80 * (_off - .02) + .02 if _off > .16 else -_off * 1.25, .055 + .09 * _off + .008 * sin(_now * 2.1)) + Vector3(.02 * sin(_now * 9.0), .035 * absf(sin(_now * 8.0)), .06 * absf(sin(_now * 8.0)) + .03) * _flap * _flap; _end = _end.lerp(hang, 1.0 - exp(-dt * (5.0 + 9.0 * _flap)))
	else:
		_drop_v += 6.5 * dt; strip.position.y -= _drop_v * dt; strip.position.z = lerpf(strip.position.z, 1.36, dt * 2.0); strip.rotation.x = minf(strip.rotation.x + dt * 1.5, 1.2)
		if strip.position.y < .55: strip.visible = false
	peel.set_shader_parameter("off", _off); peel.set_shader_parameter("end", _end); peel.set_shader_parameter("tremble", _lumps)
	var l: Array[Vector4] = []
	for i in 6:
		var a := _now * (.35 + .09 * i) + i * 2.1; l.append(Vector4(.21 * sin(a + .5 * sin(_now * .7 + i)), -.55 + .42 * sin(a * .83 + i * 1.7), .030 + .012 * (i % 3), (.012 + .005 * (i % 2)) * _lumps * clampf(sin(_now * .9 + i * 1.3) * 2.0 + .6, 0.0, 1.0)))
	peel.set_shader_parameter("lumps", l)
var _grab := {}
var _last_end := Vector3.ZERO
var _drop_v := 0.0
var _nudge := 0.0

func _tear() -> void: _torn = true; _off = HIGH; _grab.clear(); Snd.play("paper_rip2", HOLE, 1.0); Snd.play("paper_fall", HOLE + Vector3(0, -.8, -.2), 0.0)

# ---------------------------------------------------------------- the door, and the shower tap

func _door(dt: float) -> void:
	if _door_free and _in_bath():
		for h in p.hands:
			if not h.seen: continue
			var g := h.palm() - Vector3(DOOR[1], 0, -.03); g.y = 0.0; var r := g.length(); if r > .80 or r < .15 or h.palm().y > 2.0: _door_grab.erase(h); continue
			var a := clampf(1.0 - atan2(-g.z, -g.x) / 1.55, 0.0, 1.0)                   # where your hand is, as a door angle
			if absf(a - _shut) < .16 or _door_grab.has(h):
				_door_grab[h] = true
				if a > _shut: 
					if _hinge <= 0.0: Snd.play("bathdoor_hinge", Vector3(DOOR[1], 1.0, 0), -8.0); _hinge = 2.0
					_shut = minf(lerpf(_shut, a, 1.0 - exp(-dt * 14.0)), 1.0)
	_hinge -= dt; door.rotation.y = -(1.0 - _shut) * 1.50
var _hinge := 0.0

func _taps(dt: float) -> void:
	if _can_turn:
		for h in p.hands:
			var near := h.seen and h.holding() and h.grip().distance_to(tap.global_position + Vector3(.05, 0, 0)) < .11
			if not near: _turn_from.erase(h); continue
			# the angle of your knuckles, seen along the pipe
			var k := h.turned().x; var a := atan2(k.y, k.z); var q := h.grip() - tap.global_position; if Vector2(q.y, q.z).length() > .03: a = atan2(q.y, q.z)
			if _turn_from.has(h):
				var d := absf(wrapf(a - _turn_from[h], -PI, PI)); if d < .7: _turn += d / 2.6; _squeak += d
				if _squeak > .8: _squeak = 0.0; Snd.play("tap_turn%d" % (randi() % 3), tap, -2.0, "World", 1.0, randf_range(.9, 1.1)); h.buzz(.4, .10)
			_turn_from[h] = a; _turn += dt * .10
	_turn = minf(_turn, 1.0); tap.rotation = Vector3(0, PI * .5, 0); tap.rotate_object_local(Vector3.BACK, -_turn * 3.6)
var _squeak := .5

# ---------------------------------------------------------------- the ones on you

func _crawl(dt: float) -> void:
	for i in 2:
		var h := p.hands[i]; var o := p.hands[1 - i]; var c := h.palm(); var v: Vector3 = (c - _was[i]) / maxf(dt, .001); _was[i] = c
		if not h.seen: continue
		# near a wall or floor full of them, they climb on
		var close := 0.0
		if _amount_of("burst") > 0.0 or _off > .5: close = maxf(close, smoothstep(.40, .08, c.distance_to(HOLE)))
		if _amount_of("fall") > 0.0: close = 1.0
		_on_to[i] = minf(_on_to[i] + dt * _creep * (.5 + 3.0 * close) * .8, float(HANDS))
		# rub one hand with the other, or shake it hard
		var rub := o.seen and minf(o.palm().distance_to(c), o.palm().distance_to(h.shown[0])) < .11 and absf(o.speed - h.speed) + (o.speed + h.speed) * .5 > .45
		if (rub or (h.speed > 2.1 and v.length() < 12.0)) and _on[i] > .8 and _now > _shed[i]:
			_shed[i] = _now + .16; var n := 2 if rub else 1
			for q in n: if _on[i] >= 1.0: var b := _bug_at(i, int(_on[i]) - 1); _let_fall(b.origin, v * .35 + Vector3(randf_range(-.4, .4), .5, randf_range(-.4, .4)), 1); _on[i] -= 1.0
			_on_to[i] = maxf(_on[i] - .5, 0.0); h.buzz(.3, .03); Snd.play("pat%d" % (randi() % 5), c, -8.0, "World", .5, 1.3)
	for i in 2: _on[i] = move_toward(_on[i], _on_to[i], dt * (2.2 if _on_to[i] > _on[i] else 9.0))
	var none := Transform3D(Basis.from_scale(Vector3.ONE * .0001), Vector3(0, -50, 0))
	var used := [0, 0, 0]
	for i in 2: for k in HANDS: if p.hands[i].seen and _on[i] > k + .02: var q := (k + i) % 3; _on_mesh[q].set_instance_transform(used[q], _bug_at(i, k)); used[q] += 1
	for q in 3: _on_mesh[q].visible_instance_count = used[q]
	var j := 0
	for q in _loose.duplicate():
		q[1].y -= 9.8 * dt; q[0] += q[1] * dt; q[2] += dt
		if q[0].y < .02 or q[2] > 3.0: _loose.erase(q); Snd.play("pat%d" % (randi() % 5), q[0], -13.0, "World", .6, 1.35)
	for q in 24: var m: MultiMesh = _off_mesh[q % 3]; m.set_instance_transform(q / 3, Transform3D(Basis.from_euler(Vector3(_loose[q][2] * 17.0, q, _loose[q][2] * 11.0)), _loose[q][0]) if q < _loose.size() else none)
	if _creep > 0.0 and _now > _itch:
		_itch = _now + randf_range(1.2, 3.4)
		for i in 2: if _on[i] > 1.0: Snd.play("scuttle%d" % (randi() % 3), p.hands[i], -9.0 + _on[i] * .5, "World", .35); p.hands[i].buzz(.12, .15)
var _shed := [0.0, 0.0]
var _itch := 0.0
var _on_mesh: Array[MultiMesh] = []
var _off_mesh: Array[MultiMesh] = []

## Up from a fingertip, over the knuckles, to the wrist and back. Each keeps to its own side of the hand.
func _bug_at(i: int, k: int) -> Transform3D:
	var h := p.hands[i]; var s := h.shown; var f := (k * 2 + i) % 4; var f0 := 5 + f * 5; var t := _now * (.16 + .05 * ((k * 7) % 5)) + k * 1.37; t += .7 * sin(t * 2.3 + k) / 2.3; var u := .5 - .5 * cos(t); if k % 3 == 0: u = .45 * u
	var arm := s[0] + (s[0] - s[11]).normalized() * .10; var pts := [arm, s[0], s[f0 + 1], s[f0 + 2], s[f0 + 3], s[f0 + 4]]; var x := clampf(u * 4.6, 0.0, 4.98); var j := int(x); var a: Vector3 = pts[j]; var b: Vector3 = pts[j + 1]; var at := a.lerp(b, x - j); var along := (b - a).normalized()
	var up := -h.palm_normal(); up = (up - along * up.dot(along)).normalized(); var side := along.cross(up); var r: float = [.027, .019, .0125, .0085, .0080][j]; var ang := sin(t * .6 + k * 2.0) * (.9 if j > 1 else .6) + (.25 if k % 4 != 3 else 2.4); if j == 0 or j == 1: at += side * sin(t * .9 + k) * (.020 if j == 1 else .012)
	var n := (up * cos(ang) + side * sin(ang)).normalized(); var go := along * signf(sin(t)) + side * .5 * sin(_now * 1.9 + k); go = (go - n * go.dot(n)).normalized(); var sc := .62 + .16 * ((k * 5) % 4)
	return Transform3D(Basis(go.cross(n), n, -go) * Basis.from_scale(Vector3.ONE * sc), at + n * r)

func _let_fall(at: Vector3, v: Vector3, _n: int) -> void: if _loose.size() < 24: _loose.append([at, v, 0.0])

func _faces(dt: float) -> void:
	for i in _face.size():
		var n := _face[i]; if not n.visible: continue
		var t: float = n.get_meta("t") + dt; n.set_meta("t", t); var side: float = [.35, -.42, .12, -.15][i]; var u: float = t * [.22, .17, .27, .20][i]; var a: float = .62 - u * 1.25; var y := side + .30 * sin(t * 1.3 + i * 2.0)
		var d := Vector3(sin(y) * cos(a), sin(a), -cos(y) * cos(a)).normalized(); var out := d; var go := Vector3(cos(t * 1.3 + i * 2.0) * .5, -1.0, 0); go = (go - out * go.dot(out)).normalized(); n.transform = Transform3D(Basis(go.cross(out), out, -go).orthonormalized(), d * .130)

# ---------------------------------------------------------------- the swarms

const KINDS := {"roach": ["bug_roach", Color(.140, .072, .034), Color(.27, .160, .070), Color(.155, .078, .038), .28, Vector3(9.5, -22, 26), 0.0], "beetle": ["bug_beetle", Color(.030, .026, .026), Color(.075, .050, .040), Color(.030, .024, .022), .22, Vector3(10.5, -14, 14), 0.0], "pede": ["bug_pede", Color(.27, .20, .105), Color(.12, .075, .035), Color(.36, .285, .17), .34, Vector3(4.5, -19, 19), 1.0], "moth": ["bug_moth", Color(.33, .27, .18), Color(.2, .15, .1), Color(.2, .15, .1), .9]}

func _bug_mesh(kind: String, size := "") -> Mesh: var n: Node = load("res://art/%s%s.glb" % [KINDS[kind][0], size if kind != "moth" else ""]).instantiate(); var m: Mesh = (n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh; n.free(); return m

func _bug_mat(kind: String) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://episodes/no_vacancy/swarm.gdshader"); var c: Array = KINDS[kind]; m.set_shader_parameter("back", c[1]); m.set_shader_parameter("edge", c[2]); m.set_shader_parameter("limb", c[3]); m.set_shader_parameter("gloss", c[4]); m.set_shader_parameter("painted", c.size() > 5)
	if c.size() > 5: m.set_shader_parameter("ext", c[5]); m.set_shader_parameter("bands", c[6]); m.set_shader_parameter("skin_a", load("res://art/skin_%s_a.png" % kind)); m.set_shader_parameter("skin_n", load("res://art/skin_%s_s.png" % kind))
	return m

const MIDDLING := ["hole", "gap", "fall", "chest", "bowl", "geyser", "lampbugs"]      # near enough to need real legs

## counts: how many of each kind. set: the shader's own settings.
func _swarm(id: String, to: Node3D, counts: Dictionary, set: Dictionary, layer := 1) -> void:
	_swarms[id] = []
	for kind in counts:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = _bug_mesh(kind, "_mid" if id in MIDDLING else ""); mm.instance_count = counts[kind]; var r := RandomNumberGenerator.new(); r.seed = hash(id + kind)
		var all := []; for i in mm.instance_count: all.append(Color(_half(r.randf()), _half(r.randf()), _half(r.randf()), _half(r.randf())))
		all.sort_custom(func(a, b): return _turn_of(a) < _turn_of(b))       # in the order the shader lets them in, so the rest need not be drawn
		for i in mm.instance_count: mm.set_instance_transform(i, Transform3D.IDENTITY); mm.set_instance_custom_data(i, all[i])
		mm.set_meta("turns", all.map(_turn_of))
		var o := MultiMeshInstance3D.new(); o.multimesh = mm; var m := _bug_mat(kind); for k in set: m.set_shader_parameter(k, set[k])
		o.material_override = m; o.custom_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 5, 8)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.layers = layer; to.add_child(o); m.set_meta("node", o); _swarms[id].append(m)

## The graphics side keeps these numbers in half precision, so round them the same way before relying on them.
func _half(x: float) -> float: var b := PackedByteArray([0, 0]); b.encode_half(0, x); return b.decode_half(0)
func _turn_of(c: Color) -> float: return fposmod(c.b * 87.0 + .137 * 87.0, 1.0)

func _amount(id: String, v: float) -> void:
	for m: ShaderMaterial in _swarms[id]:
		var o: MultiMeshInstance3D = m.get_meta("node"); var n := o.multimesh.instance_count; m.set_shader_parameter("amount", v); m.set_meta("amount", v); o.visible = v > 0.0
		var turns: Array = o.multimesh.get_meta("turns"); var k := 0; while k < n and turns[k] < v + .01: k += 1
		o.multimesh.visible_instance_count = k
func _amount_of(id: String) -> float: return _swarms[id][0].get_meta("amount", 0.0)
func _start(id: String, at: float) -> void: for m: ShaderMaterial in _swarms[id]: m.set_meta("t0", _now + at)
func _hide_kitchen() -> void:
	kitchen.visible = false; _bath_on = true; neon.visible = false; tube.visible = false; bulb.shadow_enabled = true
	for n in ["hole", "burst", "moths"]: _amount(n, 0.0)

# ================================================================ building it

func _tex(id: String, c := Color(1, 1, 1), n := 1.0) -> StandardMaterial3D:
	var key := id + str(c) + str(n); if _mats.has(key): return _mats[key]
	var m := Mat.baked(id, n).duplicate() as StandardMaterial3D; m.albedo_color = c; m.metallic = 0.0; m.metallic_texture = null; _mats[key] = m; return m
func _all_round(id: String, c: Color, scale: float) -> StandardMaterial3D: var m := _tex(id, c, .8).duplicate() as StandardMaterial3D; m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * scale; return m
var _mats := {}

## A stretch of wall between two points on the floor plan, from y0 to y1, facing the side that n points to.
func _wall_at(to: Node3D, a: Vector2, b: Vector2, y0: float, y1: float, n: Vector3, m: Material, rep: float, shift := 0.0) -> void:
	var c := (a + b) * .5; var w := a.distance_to(b); if w < .001 or y1 - y0 < .001: return
	var u := Vector3.UP.cross(n); var s := Vector3(c.x, 0, c.y).dot(u) - w * .5
	Build.panel(to, Vector3(c.x, (y0 + y1) * .5, c.y), Vector2(w, y1 - y0), n, Vector3.UP, m, Rect2(s / rep + shift, (TALL - y1) / rep, w / rep, (y1 - y0) / rep))

## Dark gathered in the corners of a box of a room, all in one mesh. r: left, right, back (small z), front (large z).
func _corners(to: Node3D, r: Array, y0 := 0.0) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var k := [0]; var e := .003; var x0: float = r[0] + e; var x1: float = r[1] - e; var z0: float = r[2] + e; var z1: float = r[3] - e
	var quad := func(a: Vector3, b: Vector3, inward: Vector3):               # dark along a-b, clear at a + inward
		for q in [[a, 1.0], [b, 1.0], [b + inward, 0.0], [a + inward, 0.0]]: st.set_uv(Vector2(0, q[1])); st.set_normal(Vector3.UP); st.add_vertex(q[0])
		for i in [0, 1, 2, 0, 2, 3]: st.add_index(k[0] + i)
		k[0] += 4
	var c := [Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x1, 0, z1), Vector3(x0, 0, z1)]; var mid := Vector3((x0 + x1) * .5, 0, (z0 + z1) * .5); var T := Vector3(0, TALL - e, 0); var F := Vector3(0, y0 + e, 0)
	for i in 4:
		var a: Vector3 = c[i]; var b: Vector3 = c[(i + 1) % 4]; var way := (b - a).normalized(); var into := Vector3.UP.cross(way); if into.dot(mid - a) < 0.0: into = -into
		quad.call(a + T, b + T, Vector3(0, -.55, 0)); quad.call(a + F, b + F, Vector3(0, .42, 0)); quad.call(a + T, b + T, into * .50); quad.call(a + F, b + F, into * .38); quad.call(a + F, a + T, way * .32); quad.call(b + F, b + T, -way * .32)
	var o := MeshInstance3D.new(); o.mesh = st.commit(); var m := ShaderMaterial.new(); m.shader = load("res://episodes/no_vacancy/shade.gdshader"); m.render_priority = -5; o.material_override = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; to.add_child(o)

func _layer(n: Node, l: int) -> void:
	for m: Node in n.find_children("*", "VisualInstance3D", true, false):
		if m is GeometryInstance3D: (m as GeometryInstance3D).layers = l

func _build() -> void:
	var we := WorldEnvironment.new(); env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_white = 3.6; env.tonemap_exposure = 1.1; we.environment = env; add_child(we)
	kitchen = Node3D.new(); add_child(kitchen); bath = Node3D.new(); add_child(bath)
	_make_kitchen(); _make_bath(); _make_basin(); _make_phone(); _make_strip(); _make_door()
	_layer(kitchen, 1); _layer(bath, 4); _layer(door, 5)
	body = SeaBody.new(); add_child(body); body.setup(p); body.ground = 0.0
	for q in [[body._torso, "tee"], [body._thigh[0], "joggers"], [body._thigh[1], "joggers"], [body._shin[0], "socks"], [body._shin[1], "socks"]]:
		for m: MeshInstance3D in q[0].find_children("*", "MeshInstance3D", true, false): m.material_override = _tex(q[1], Color(1, 1, 1), .35)
	_layer(body, 3)
	_make_bugs()

func _make_kitchen() -> void:
	var n := Node3D.new(); kitchen.add_child(n); var paper := _tex("paper70", Color(.92, .90, .86)); paper.metallic_specular = .22; var sh := .1667; var l: float = K[0]; var r: float = K[1]; var z0: float = K[2]; var z1: float = K[3]
	Build.panel(n, Vector3((l + r) * .5, 0, (z0 + z1) * .5), Vector2(r - l, z1 - z0), Vector3.UP, Vector3.FORWARD, _tex("lino"), Rect2(.1, .2, (r - l) / 1.2, (z1 - z0) / 1.2))
	Build.panel(n, Vector3((l + r) * .5, TALL, (z0 + z1) * .5), Vector2(r - l, z1 - z0), Vector3.DOWN, Vector3.FORWARD, _tex("stain", Color(.95, .95, .95)), Rect2(.02, .20, (r - l) / 2.8, (z1 - z0) / 2.8))
	# the wallpaper wall, with a place in it for the loose width
	var a: float = STRIP.x - WIDE * .5; var b: float = STRIP.x + WIDE * .5; var y1 := STRIP.y; var y0 := STRIP.y - HIGH
	_wall_at(n, Vector2(l, z1), Vector2(a, z1), 0, TALL, Vector3.FORWARD, paper, 1.2, 1.125); _wall_at(n, Vector2(b, z1), Vector2(r, z1), 0, TALL, Vector3.FORWARD, paper, 1.2, 1.125); _wall_at(n, Vector2(a, z1), Vector2(b, z1), 0, y0, Vector3.FORWARD, paper, 1.2, 1.125); _wall_at(n, Vector2(a, z1), Vector2(b, z1), y1, TALL, Vector3.FORWARD, paper, 1.2, 1.125)
	var um := StandardMaterial3D.new(); um.albedo_texture = load("res://art/under_a.png"); um.normal_enabled = true; um.normal_texture = load("res://art/under_n.png"); um.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; um.alpha_scissor_threshold = .5; um.roughness = .92
	Build.panel(kitchen, Vector3(STRIP.x, (y0 + y1) * .5, z1), Vector2(WIDE, HIGH), Vector3.FORWARD, Vector3.UP, um)
	var lath := _tex("planks", Color(.20, .15, .11)); var cz := z1 + .15; Build.panel(n, Vector3(STRIP.x, 1.28, cz), Vector2(.72, 1.2), Vector3.FORWARD, Vector3.UP, lath, Rect2(0, 0, .6, 1.0)); for s in [-1.0, 1.0]: Build.panel(n, Vector3(STRIP.x + s * .34, 1.28, z1 + .075), Vector2(.15, 1.2), Vector3(-s, 0, 0), Vector3.UP, lath, Rect2(0, 0, .12, 1.0))
	Build.panel(n, Vector3(STRIP.x, .70, z1 + .075), Vector2(.72, .15), Vector3.UP, Vector3.FORWARD, lath, Rect2(0, 0, .6, .12)); Build.panel(n, Vector3(STRIP.x, 1.86, z1 + .075), Vector2(.72, .15), Vector3.DOWN, Vector3.FORWARD, lath, Rect2(0, 0, .6, .12))
	for i in 3: Build.box(n, Vector3(STRIP.x, 1.02 + .27 * i, z1 + .13), Vector3(.70, .035, .02), lath)
	# window wall
	var wy0 := 1.15; var wy1 := 1.95; var wz0 := .15; var wz1 := .85
	_wall_at(n, Vector2(l, z0), Vector2(l, wz0), 0, TALL, Vector3.RIGHT, paper, 1.2); _wall_at(n, Vector2(l, wz1), Vector2(l, z1), 0, TALL, Vector3.RIGHT, paper, 1.2); _wall_at(n, Vector2(l, wz0), Vector2(l, wz1), 0, wy0, Vector3.RIGHT, paper, 1.2); _wall_at(n, Vector2(l, wz0), Vector2(l, wz1), wy1, TALL, Vector3.RIGHT, paper, 1.2)
	pane = ShaderMaterial.new(); pane.shader = load("res://episodes/no_vacancy/outside.gdshader"); pane.set_shader_parameter("sign_tex", load("res://art/sign.png")); pane.set_shader_parameter("dirt", load("res://art/enamel_a.png")); pane.set_shader_parameter("to_window", Transform3D(Basis(Vector3.FORWARD, Vector3.UP, Vector3.LEFT), Vector3(l - .06, wy0, .5)).affine_inverse())
	Build.panel(kitchen, Vector3(l - .06, (wy0 + wy1) * .5, .5), Vector2(wz1 - wz0, wy1 - wy0), Vector3.RIGHT, Vector3.UP, pane)
	var wood := _tex("planks", Color(.62, .55, .44)); for q in [[Vector3(l + .01, (wy0 + wy1) * .5, wz0 - .02), Vector3(.05, .90, .06)], [Vector3(l + .01, (wy0 + wy1) * .5, wz1 + .02), Vector3(.05, .90, .06)], [Vector3(l + .01, wy1 + .03, .5), Vector3(.05, .07, .80)], [Vector3(l + .03, wy0 - .02, .5), Vector3(.12, .035, .82)], [Vector3(l - .03, (wy0 + wy1) * .5, .5), Vector3(.03, .035, .70)], [Vector3(l - .03, (wy0 + wy1) * .5, wz0 + .012), Vector3(.05, .80, .025)], [Vector3(l - .03, (wy0 + wy1) * .5, wz1 - .012), Vector3(.05, .80, .025)]]: Build.beam(n, q[0], q[1], wood, 3)
	var net := _tex("curtain", Color(.85, .78, .62)); net.cull_mode = BaseMaterial3D.CULL_DISABLED; for q in [[wz0 - .02, .62, .52], [wz1 - .20, .54, .50]]: var c := Build.model(n, "curtain", net); c.transform = Transform3D(Basis(Vector3.UP, -PI * .5) * Basis.from_scale(Vector3(q[1], q[2], .5)), Vector3(l + .06, wy1 + .03, q[0]))
	Build.tube(n, Vector3(l + .06, wy1 + .035, wz0 - .06), Vector3(l + .06, wy1 + .035, wz1 + .10), .006, _tex("formica", Color(.6, .5, .3)), 6)
	# the wall towards the bathroom, the doorway, and the front door, which is behind you to the right
	_wall_at(n, Vector2(l, z0), Vector2(DOOR[0], z0), 0, TALL, Vector3.BACK, paper, 1.2); _wall_at(n, Vector2(DOOR[0], z0), Vector2(DOOR[1], z0), DOOR[2], TALL, Vector3.BACK, paper, 1.2); _wall_at(n, Vector2(DOOR[1], z0), Vector2(r, z0), 0, TALL, Vector3.BACK, paper, 1.2)
	_wall_at(n, Vector2(r, z0), Vector2(r, .74), 0, TALL, Vector3.LEFT, paper, 1.2, .3); _wall_at(n, Vector2(r, .74), Vector2(r, 1.50), 2.02, TALL, Vector3.LEFT, paper, 1.2, .3); _wall_at(n, Vector2(r, 1.50), Vector2(r, z1), 0, TALL, Vector3.LEFT, paper, 1.2, .3)
	Build.panel(n, Vector3(r + .015, 1.01, 1.12), Vector2(.76, 2.02), Vector3.LEFT, Vector3.UP, _tex("mdoor", Color(.52, .44, .38))); var brass := _tex("enamel", Color(.62, .44, .16)); var ball := SphereMesh.new(); ball.radius = .028; ball.height = .056; Build.mesh(n, ball, Vector3(r - .035, .98, 1.42), brass)
	for i in 11: Build.box(n, Vector3(r - .012 - .010 * sin(i * .3), 1.42 - .028 * sin(i / 10.0 * PI), 1.40 - .012 * i + .12), Vector3(.004, .010 if i % 2 else .004, .014), brass)
	for q in [[Vector3(r - .008, 1.01, .71), Vector3(.03, 2.08, .07)], [Vector3(r - .008, 1.01, 1.53), Vector3(.03, 2.08, .07)], [Vector3(r - .008, 2.05, 1.12), Vector3(.03, .07, .89)], [Vector3((l + r) * .5, .05, z1 - .008), Vector3(r - l, .10, .02)], [Vector3((l + DOOR[0]) * .5, .05, z0 + .008), Vector3(DOOR[0] - l, .10, .02)], [Vector3(r - .008, .05, .38), Vector3(.02, .10, .62)]]: Build.beam(n, q[0], q[1], wood, 5)
	# worktop, sink, cupboards
	var top := _all_round("formica", Color(.95, .93, .88), 1.0); var front := _all_round("formica", Color(.55, .47, .36), 1.3); var dark := Mat.plain(Color(.030, .024, .018), .9); var x0 := -1.55; var x1 := -.97; var hx0 := -1.43; var hx1 := -1.09; var hz0 := .27; var hz1 := .73
	Build.box(n, Vector3(hx1 + (x1 - hx1) * .5, .88, .525), Vector3(x1 - hx1, .04, .95), top); Build.box(n, Vector3((x0 + hx0) * .5, .88, .525), Vector3(hx0 - x0, .04, .95), top); Build.box(n, Vector3((hx0 + hx1) * .5, .88, (.05 + hz0) * .5), Vector3(hx1 - hx0, .04, hz0 - .05), top); Build.box(n, Vector3((hx0 + hx1) * .5, .88, (hz1 + 1.0) * .5), Vector3(hx1 - hx0, .04, 1.0 - hz1), top)
	var steel := _tex("enamel", Color(.34, .34, .31)); steel.roughness = .5; var hc := Vector3((hx0 + hx1) * .5, .80, .5); Build.panel(n, hc + Vector3(0, -.10, 0), Vector2(hx1 - hx0, hz1 - hz0), Vector3.UP, Vector3.FORWARD, steel); for q in [[Vector3((hx1 - hx0) * .5, 0, 0), Vector3.LEFT, hz1 - hz0], [Vector3(-(hx1 - hx0) * .5, 0, 0), Vector3.RIGHT, hz1 - hz0], [Vector3(0, 0, (hz1 - hz0) * .5), Vector3.FORWARD, hx1 - hx0], [Vector3(0, 0, -(hz1 - hz0) * .5), Vector3.BACK, hx1 - hx0]]: Build.panel(n, hc + q[0], Vector2(q[2], .20), q[1], Vector3.UP, steel, Rect2(0, 0, 1, .4))
	Build.panel(n, hc + Vector3(0, -.045, 0), Vector2(hx1 - hx0, hz1 - hz0), Vector3.UP, Vector3.FORWARD, _murk())
	Build.box(n, Vector3(-1.25, .47, .525), Vector3(.50, .78, .95), front); Build.box(n, Vector3(-1.27, .05, .525), Vector3(.48, .10, .95), dark); for i in 2:
		var d := Node3D.new(); n.add_child(d); d.position = Vector3(-.992, .47, .06 + .47 * i); d.rotation.y = .42 if i == 1 else .0; Build.box(d, Vector3(0, 0, .23), Vector3(.018, .72, .455), front); Build.box(d, Vector3(.016, .24, .40), Vector3(.012, .10, .012), brass)
	Build.box(n, Vector3(-.999, .47, .76), Vector3(.004, .70, .43), dark)
	var sp := Build.model(n, "spout", _tex("enamel", Color(.62, .61, .56))); sp.transform = Transform3D(Basis(Vector3.UP, PI * .5), Vector3(-1.485, .90, .5)); var china := _all_round("enamel", Color(.86, .82, .70), 2.2); var r2 := RandomNumberGenerator.new(); r2.seed = 5
	for i in 5: var pl := Build.model(n, "plate", china); pl.transform = Transform3D(Basis.from_euler(Vector3(r2.randf_range(-.12, .12) + (.5 if i == 4 else 0.0), r2.randf() * 6.0, r2.randf_range(-.1, .1))), Vector3(-1.27 + r2.randf_range(-.02, .02), .755 + .016 * i + (.03 if i == 4 else 0.0), .46 + r2.randf_range(-.02, .02)))
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(.55, .60, .52, .20); gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; gm.roughness = .08; gm.cull_mode = BaseMaterial3D.CULL_DISABLED; var gl := Build.model(kitchen, "glass_up", gm); gl.position = Vector3(-1.12, .901, .86)                 # somebody before you caught one
	for q in [[Vector3(-1.44, .955, .92), Color(.42, .08, .05)], [Vector3(-1.37, .955, .95), Color(.12, .22, .14)], [Vector3(-1.44, .955, .14), Color(.45, .38, .14)]]: var c := CylinderMesh.new(); c.top_radius = .033; c.bottom_radius = .033; c.height = .11; c.radial_segments = 18; Build.mesh(n, c, q[0], _tex("enamel", q[1]))
	Build.box(n, Vector3(-1.20, .922, .12), Vector3(.27, .038, .13), _tex("canvas", Color(.75, .55, .36)))
	# the fridge
	var fr := _all_round("enamel", Color(.66, .66, .47), 1.0); Build.box(n, Vector3(-1.265, .80, 1.295), Vector3(.54, 1.50, .57), fr); for q in [[1.32, .40], [.60, 1.00]]: var bx := Build.box(n, Vector3(-.975, q[0], 1.295), Vector3(.045, q[1], .55), fr); bx.name = "fridge"
	for y in [1.20, .98]: Build.tube(n, Vector3(-.935, y - .06, 1.07), Vector3(-.935, y + .06, 1.07), .009, brass, 8)
	Build.box(n, Vector3(-1.26, .03, 1.295), Vector3(.50, .06, .53), dark); Build.box(n, Vector3(-1.25, 1.60, 1.32), Vector3(.33, .10, .24), _tex("canvas", Color(.60, .42, .28)))
	Build.box(n, Vector3(.20, 1.22, z0 + .006), Vector3(.075, .115, .012), china); Build.box(n, Vector3(.20, 1.22, z0 + .015), Vector3(.012, .026, .016), china)
	# the tube
	_tube_mat = Mat.glow(Color(.82, .92, .80), 1.1); Build.tube(kitchen, Vector3(-.75, 2.265, .85), Vector3(.35, 2.265, .85), .017, _tube_mat, 10); Build.box(n, Vector3(-.2, 2.315, .85), Vector3(1.20, .06, .075), _tex("enamel", Color(.72, .70, .62)))
	tube = OmniLight3D.new(); tube.position = Vector3(-.2, 2.16, .85); tube.omni_range = 4.4; tube.light_color = Color(.88, 1.0, .80); tube.omni_attenuation = 1.0; tube.light_cull_mask = 3; add_child(tube); _tube_glow = glow(kitchen, Vector3(-.2, 2.25, .85), 1.5, Color(.75, .92, .70), .34).material_override
	neon = OmniLight3D.new(); neon.position = Vector3(-1.34, 1.62, .5); neon.omni_range = 4.2; neon.light_color = Color(1.0, .20, .13); neon.omni_attenuation = .9; neon.light_cull_mask = 3; add_child(neon)
	Build.merge(n); _corners(kitchen, K)

func _murk() -> StandardMaterial3D: var m := Mat.plain(Color(.10, .075, .035), .08); return m

func _make_bath() -> void:
	var n := Node3D.new(); bath.add_child(n); var tile := _tex("tiles", Color(.95, .95, .92)); var l: float = B[0]; var r: float = B[1]; var z0: float = B[2]; var z1: float = B[3]
	Build.panel(n, Vector3((l + r) * .5, 0, (z0 + z1) * .5), Vector2(r - l, z1 - z0), Vector3.UP, Vector3.FORWARD, _tex("mosaic", Color(1.7, 1.68, 1.6)), Rect2(0, 0, (r - l) / .8, (z1 - z0) / .8)); Build.panel(n, Vector3((l + r) * .5, TALL, (z0 + z1) * .5), Vector2(r - l, z1 - z0), Vector3.DOWN, Vector3.FORWARD, _tex("stain", Color(.92, .92, .92)), Rect2(.05, .16, .9, .56))
	_wall_at(n, Vector2(l, z0), Vector2(l, z1), 0, TALL, Vector3.RIGHT, tile, 1.2); _wall_at(n, Vector2(l, z0), Vector2(r, z0), 0, TALL, Vector3.BACK, tile, 1.2, .3); _wall_at(n, Vector2(r, z0), Vector2(r, z1), 0, TALL, Vector3.LEFT, tile, 1.2, .55)
	_wall_at(n, Vector2(l, z1), Vector2(DOOR[0], z1), 0, TALL, Vector3.FORWARD, tile, 1.2); _wall_at(n, Vector2(DOOR[0], z1), Vector2(DOOR[1], z1), DOOR[2], TALL, Vector3.FORWARD, tile, 1.2); _wall_at(n, Vector2(DOOR[1], z1), Vector2(r, z1), 0, TALL, Vector3.FORWARD, tile, 1.2)
	var wood := _tex("planks", Color(.55, .49, .38)); for s in [DOOR[0] + .012, DOOR[1] + .008]: Build.beam(n, Vector3(s, DOOR[2] * .5, 0), Vector3(.03, DOOR[2], .13), wood, 2)
	Build.beam(n, Vector3((DOOR[0] + DOOR[1]) * .5, DOOR[2] + .01, 0), Vector3(DOOR[1] - DOOR[0] + .06, .03, .13), wood, 4); Build.beam(n, Vector3((DOOR[0] + DOOR[1]) * .5, .006, 0), Vector3(DOOR[1] - DOOR[0], .012, .11), wood, 6)
	var white := _all_round("enamel", Color(.80, .79, .70), 1.2); var chrome := _tex("enamel", Color(.50, .49, .44)); var dark := Mat.plain(Color(.012, .010, .008), .8)
	# shower tray, its drain, the rail and the curtain
	Build.panel(n, Vector3(-.85, .035, -.75), Vector2(.80, 1.40), Vector3.UP, Vector3.FORWARD, _tex("enamel", Color(.62, .59, .48)), Rect2(0, 0, 1.4, 2.4)); Build.box(n, Vector3(-.455, .07, -.75), Vector3(.07, .14, 1.40), _all_round("enamel", Color(.80, .79, .70), 1.6)); var dr := CylinderMesh.new(); dr.top_radius = .045; dr.bottom_radius = .045; dr.height = .004; Build.mesh(n, dr, Vector3(-.86, .038, -.75), chrome); for i in 5: Build.box(n, Vector3(-.86, .041, -.775 + .0125 * i), Vector3(.05, .002, .005), dark)
	Build.tube(n, Vector3(-.455, 2.0, z0), Vector3(-.455, 2.0, z1), .011, chrome, 10).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var cur := _tex("curtain", Color(.92, .92, .88), .7); cur.cull_mode = BaseMaterial3D.CULL_DISABLED; cur.backlight_enabled = true; cur.backlight = Color(.42, .38, .28); var c := Build.model(n, "curtain", cur); c.transform = Transform3D(Basis(Vector3.UP, -PI * .5) * Basis.from_scale(Vector3(.66, 1, .85)), Vector3(-.455, 1.985, z0 + .015))
	Build.tube(n, Vector3(l + .018, 1.13, -.75), Vector3(l + .018, 1.98, -.75), .010, chrome, 8)
	tap = Build.model(bath, "valve", chrome); tap.position = Vector3(l, TAP.y, TAP.z); tap.rotation.y = PI * .5
	var arm := Node3D.new(); bath.add_child(arm); arm.position = Vector3(l, 2.0, -.75); arm.rotation.y = PI * .5; rose = Node3D.new(); arm.add_child(rose); Build.model(rose, "shower", chrome); Build.model(rose, "holes", dark)
	_pan = Node3D.new(); n.add_child(_pan); _pan.position = Vector3(.14, 0, z0 + .40)
	var wc := Build.model(n, "toilet", white); wc.position = Vector3(.14, 0, z0); var w := CylinderMesh.new(); w.top_radius = .085; w.bottom_radius = .085; w.height = .002; Build.mesh(n, w, Vector3(.14, .285, z0 + .40), _murk())
	Build.box(n, Vector3(.62, .72, z0 + .035), Vector3(.13, .015, .07), chrome); var roll := CylinderMesh.new(); roll.top_radius = .045; roll.bottom_radius = .045; roll.height = .10; var ro := Build.mesh(n, roll, Vector3(.62, .66, z0 + .06), Mat.plain(Color(.55, .52, .44), .95)); ro.rotation.z = PI * .5
	# the bulb, on its wire. It turns about the ceiling
	lamp = Node3D.new(); bath.add_child(lamp); lamp.position = Vector3(LAMP.x, TALL, LAMP.z); Build.tube(lamp, Vector3.ZERO, Vector3(0, -.25, 0), .0035, dark, 6); Build.tube(lamp, Vector3(0, -.24, 0), Vector3(0, -.295, 0), .017, _tex("enamel", Color(.28, .22, .16)), 12)
	_bulb_mat = Mat.glow(Color(1.0, .84, .60), 1.0); var s := SphereMesh.new(); s.radius = .030; s.height = .066; Build.mesh(lamp, s, Vector3(0, -.325, 0), _bulb_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _bulb_glow = glow(lamp, Vector3(0, -.325, 0), 1.1, Color(1.0, .74, .40), .3).material_override
	bulb = OmniLight3D.new(); bulb.set_meta("both", true); lamp.add_child(bulb); bulb.position = Vector3(0, -.36, 0); bulb.omni_range = 4.0; bulb.light_color = Color(1.0, .78, .50); bulb.omni_attenuation = 1.0; bulb.light_cull_mask = 6; bulb.shadow_bias = .04
	spill = SpotLight3D.new(); bath.add_child(spill); spill.look_at_from_position(Vector3(.40, 1.9, -.85), Vector3(.58, 0, .85)); spill.light_color = Color(1.0, .78, .50); spill.spot_range = 4.0; spill.spot_angle = 27.0; spill.spot_angle_attenuation = .6; spill.light_cull_mask = 3
	var fill := Build.soft_light(bath, Vector3(-.2, 1.5, -.7), Color(1.0, .80, .56), .42, 3.2); fill.light_cull_mask = 6; _fill = fill
	under_door = glow(bath, Vector3(.66, .02, -.075), .85, Color(1.0, .12, .08), .0).material_override
	Build.merge(n); _corners(bath, B)

func _make_door() -> void:
	door = Node3D.new(); add_child(door); door.position = Vector3(DOOR[1], 0, -.035); var m := _tex("mdoor"); var n := Node3D.new(); door.add_child(n)
	for s in [-1.0, 1.0]: Build.panel(n, Vector3(-.355, 1.025, s * .018), Vector2(.70, 1.97), Vector3(0, 0, s), Vector3.UP, m)
	Build.panel(n, Vector3(-.705, 1.025, 0), Vector2(.036, 1.97), Vector3.LEFT, Vector3.UP, m, Rect2(.02, 0, .05, 1)); Build.panel(n, Vector3(-.355, .04, 0), Vector2(.70, .036), Vector3.DOWN, Vector3.FORWARD, m, Rect2(0, .95, 1, .05))
	for s in [-1.0, 1.0]: var b := SphereMesh.new(); b.radius = .026; b.height = .046; Build.mesh(n, b, Vector3(-.645, 1.02, s * .055), _tex("enamel", Color(.62, .44, .16))); Build.tube(n, Vector3(-.645, 1.02, s * .018), Vector3(-.645, 1.02, s * .05), .010, _tex("enamel", Color(.62, .44, .16)), 8)
	Build.merge(n)

func _make_phone() -> void:
	var cream := _all_round("enamel", Color(.80, .72, .50), 1.7); var ph := Build.model(kitchen, "phone", cream); ph.position = PHONE
	handset = Node3D.new(); add_child(handset); Build.model(handset, "handset", cream); _layer(handset, 3); handset.transform = Transform3D(Basis(Vector3.UP, PI), PHONE + CRADLE)
	cord = ShaderMaterial.new(); cord.shader = load("res://episodes/no_vacancy/cord.gdshader"); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 460
	for i in n + 1: for s in 4: st.set_normal(Vector3.UP); st.set_uv(Vector2(s / 4.0, i / float(n))); st.add_vertex(Vector3.ZERO)
	for i in n: for s in 4: for q in [[0, s], [1, s], [0, (s + 1) % 4], [0, (s + 1) % 4], [1, s], [1, (s + 1) % 4]]: st.add_index((i + q[0]) * 4 + q[1])
	var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = cord; o.custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 4, 6)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; kitchen.add_child(o)

func _make_strip() -> void:
	strip = Node3D.new(); kitchen.add_child(strip); strip.position = STRIP; strip.rotation.y = PI; peel = ShaderMaterial.new(); peel.shader = load("res://episodes/no_vacancy/peel.gdshader"); for k in ["a", "n", "r"]: peel.set_shader_parameter("tex_" + k, load("res://art/paper70_%s.png" % k))
	peel.set_shader_parameter("high", HIGH); peel.set_shader_parameter("uv_rect", Vector4(1.0, (TALL - STRIP.y) / 1.2, WIDE / 1.2, HIGH / 1.2)); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var nx := 18; var ny := 44
	for j in ny + 1: for i in nx + 1: st.set_normal(Vector3.BACK); st.set_tangent(Plane(1, 0, 0, 1)); st.set_uv(Vector2(i / float(nx), j / float(ny))); st.add_vertex(Vector3((i / float(nx) - .5) * WIDE, -HIGH * j / ny, 0))
	for j in ny: for i in nx: for q in [[0, 0], [1, 0], [0, 1], [1, 0], [1, 1], [0, 1]]: st.add_index((j + q[1]) * (nx + 1) + i + q[0])
	var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = peel; o.custom_aabb = AABB(Vector3(-2, -3, -2), Vector3(4, 5, 4)); strip.add_child(o)

func _make_bugs() -> void:
	_swarm("hole", kitchen, {"roach": 170, "beetle": 110, "pede": 20}, {"origin": Vector3(STRIP.x, 1.28, K[3] + .145), "ax": Vector3.LEFT, "an": Vector3.FORWARD, "size": Vector2(.25, .42), "crowd": .5, "round_patch": true})
	_swarm("burst", kitchen, {"roach": 760, "beetle": 440, "pede": 90}, {"origin": Vector3(0, 0, K[3] - .004), "an": Vector3.FORWARD, "mid": Vector2(.02, .30), "size": Vector2(1.45, 1.80), "crowd": .30, "big": 1.12, "gate": Vector4(HOLE.x, HOLE.y, .24, .34), "folds": true, "lim": Vector3(-.95, K[1] - .004, TALL - .004), "spread": 4.5, "pace": 1.6})
	_swarm("gap", bath, {"roach": 150, "beetle": 90, "pede": 18}, {"origin": Vector3(.66, .002, B[3]), "ay": Vector3.FORWARD, "an": Vector3.UP, "mid": Vector2(-.35, .60), "size": Vector2(.80, .58), "gate": Vector4(0, -.03, .62, .02), "spread": 16.0}, 4)
	_swarm("fall", bath, {"roach": 280, "beetle": 190, "pede": 26}, {"mode": 1, "origin": HEAD, "spread": 1.0, "box": Vector4(B[0] + .06, B[1] - .06, B[2] + .06, B[3] - .05)}, 4)
	_swarm("pool", bath, {"roach": 430, "beetle": 270, "pede": 44}, {"origin": Vector3(0, .002, B[2] + .003), "an": Vector3.BACK, "mid": Vector2(-.05, -.40), "size": Vector2(1.18, 1.05), "gate": Vector4(-.62, -.74, .5, .5), "folds": true, "lim": Vector3(B[0] + .004, B[1] - .004, TALL), "spread": 12.0, "pace": 1.25}, 4)
	_swarm("walls", bath, {"roach": 310, "beetle": 190, "pede": 40}, {"origin": Vector3(0, .002, B[2] + .003), "an": Vector3.BACK, "mid": Vector2(-.95, 1.45), "size": Vector2(1.65, 1.35), "crowd": .8, "gate": Vector4(B[0] - .70, 1.97, .14, .10), "folds": true, "lim": Vector3(B[0] + .004, B[1] - .004, TALL - .004), "spread": 6.5, "pace": 1.7}, 4)
	_swarm("bowl", bath, {"roach": 100, "beetle": 66, "pede": 12}, {"mode": 5, "origin": _pan.position, "spread": 6.0, "pace": 1.15, "box": Vector4(B[0] + .06, B[1] - .06, B[2] + .06, B[3] - .05)}, 4)
	_swarm("geyser", bath, {"roach": 120, "beetle": 76, "pede": 12}, {"mode": 1, "origin": _pan.position + Vector3(0, .30, 0), "aim": Vector3(-.04, 3.15, .10), "wide": .24, "spread": 1.15, "box": Vector4(B[0] + .06, B[1] - .06, B[2] + .06, B[3] - .05)}, 4)
	_swarm("chest", body._torso, {"roach": 92, "beetle": 64, "pede": 14}, {"mode": 2, "origin": Vector3(-.80, -.24, 0), "size": Vector2(.170, .118), "mid": Vector2(1.18, 1.05), "gate": Vector4.ZERO, "spread": 7.0}, 3)
	_swarm("lampbugs", lamp, {"beetle": 26, "roach": 12}, {"mode": 2, "origin": Vector3(-.352, .0, 0), "size": Vector2(.030, .030), "mid": Vector2(.2, .2), "gate": Vector4.ZERO, "spread": 7.0}, 4)
	_swarm("moths", kitchen, {"moth": 3}, {"mode": 4, "origin": Vector3(-.05, 2.12, .85), "size": Vector2(.15, .15)}, 1); _amount("moths", 1.0)
	# on your hands, and shaken off them
	for size in ["_hi", "_mid"]: for kind in ["roach", "beetle", "pede"]:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = _bug_mesh(kind, size); mm.instance_count = HANDS if size == "_hi" else 8
		for i in mm.instance_count: mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * .0001), Vector3(0, -50, 0))); mm.set_instance_custom_data(i, Color(randf(), randf(), .8, .5))
		var o := MultiMeshInstance3D.new(); o.multimesh = mm; var m := _bug_mat(kind); m.set_shader_parameter("mode", 3); o.material_override = m; o.custom_aabb = AABB(Vector3(-9, -9, -9), Vector3(18, 18, 18)); o.layers = 3; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); (_on_mesh if size == "_hi" else _off_mesh).append(mm); _on_mats.append(m)
	# four with a part of their own
	var UP := Vector3.UP; var E := Vector3.RIGHT; var S := Vector3.BACK; var N := Vector3.FORWARD; var w0: float = K[2] + .001; var w1: float = K[3] - .001
	_roach([[Vector3(-1.07, .901, .30), UP, 0.0], [Vector3(-1.05, .901, .62), UP, .8], [Vector3(-1.10, .901, .78), UP, .2], [Vector3(-1.25, .901, .90), UP, .5], [Vector3(-1.40, .901, .84), UP, .0], [Vector3(-1.52, .901, .90), UP, .0], [Vector3(-1.547, 1.05, .93), E, 9.0]], 2.4)
	_roach([[PHONE + Vector3(.03, -.10, .002), S, .0], [PHONE + Vector3(.10, -.22, .002), S, .5], [PHONE + Vector3(.02, -.45, .002), S, .3], [PHONE + Vector3(.16, -.80, .002), S, 0.0], [Vector3(-.15, .11, w0 + .02), S, 0.0], [Vector3(-.15, .002, .12), UP, 0.0], [Vector3(-.60, .002, .10), UP, 9.0]], 3.0)
	_roach([[Vector3(-.20, 1.34, w1 + .05), N, 0.0], [Vector3(-.12, 1.52, w1), N, .5], [Vector3(-.02, 1.75, w1), N, .3], [Vector3(.22, 1.95, w1), N, .2], [Vector3(.30, 2.34, w1), N, 9.0]], 2.6)
	for i in 4: var o := _single(["roach", "beetle", "pede", "roach"][i], [1.15, 1.35, 1.2, .95][i], i); p.cam.add_child(o); _face.append(o)
	_ear_at = Node3D.new(); p.cam.add_child(_ear_at); _ear_at.position = Vector3(.095, -.01, 0)

func _single(kind: String, big: float, i: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = _bug_mesh(kind, "_hi"); mm.instance_count = 1; mm.set_instance_transform(0, Transform3D.IDENTITY); mm.set_instance_custom_data(0, Color(.3 + .1 * i, .5, 1.0, .5))
	var o := MultiMeshInstance3D.new(); o.multimesh = mm; var m := _bug_mat(kind); m.set_shader_parameter("mode", 3); m.set_shader_parameter("big", big); o.material_override = m; o.layers = 3; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _on_mats.append(m); o.visible = false; return o

func _send(i: int) -> void: roaches[i].visible = true; roaches[i].go()
func _roach(path: Array, hurry: float) -> void:
	var r := Roach.new(); r.path = path; r.hurry = hurry; r.hands = p.hands; kitchen.add_child(r); r.visible = false; roaches.append(r)
	for c in r.get_children(): c.visible = false                          # same walk, better body
	var o := _single("roach", 1.0, roaches.size()); o.rotation.y = PI; o.visible = true; r.add_child(o); r.set_meta("body", o)
func _exit_tree() -> void:
	for n in _face + [_ear_at]: if is_instance_valid(n): n.queue_free()
