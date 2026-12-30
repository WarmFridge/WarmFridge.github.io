extends Episode
## BIRDS OF A FEATHER. Ornithophobia, about six minutes, standing up with your arms out.
##
## A ploughed field above the sea. You are standing in for the scarecrow, just for an hour. Nothing arrives while you are watching it.
## Scene frame: you are at the origin, feet on y = 0, facing -z towards the lane. The old school is on your right, the sun is behind you.

const EVENING := Vector3(.26, 0, .966)           # where the sun goes down
const MOON := Vector3(-.50, .42, -.76)
const HUT := Vector3(-3.6, .10, 9.0)            # the hut behind you. Its shutters look out over the field
const PARKED := Vector3(-.4, 0, 1.4)              # side-on, so its lights go past the hut and not into it
const PARKED_AT := 118.0
const Headlamps := preload("res://episodes/birds_of_a_feather/headlamps.gd")
const SCHOOL_BELL := Vector3(21, 9.4, -7.9)
const HEARTH := Vector3(-5.65, .55, 9.14)        # the ways into the hut
const WINDOW := Vector3(-1.73, 1.48, 9.56)
const EYE_R := .0185
const SLUMP := Vector2(.30, -.16)               # how her head lies, over and back against the door

var env: Environment
var sun: DirectionalLight3D
var sky: ShaderMaterial
var flock: Flock
var body: SeaBody
var truck: Node3D
var hut: Hut
var _in := false                         # you are in the hut
var _pokes := false                      # beaks come through the holes
var _poke := 0.0
var _bite := 0.0
var _near := 0.0
var lamp: SpotLight3D
var beams: Array = []                    # the headlamps of the truck and of the van
var bell: Node3D                         # in the tower over there
var farmer: Figure
var _mouth: Node3D
var van: Node3D                          # her son's
var radio: Node3D                        # hers, on a nail by the shutters
var _led: MeshInstance3D
var _lit := 0.0
var _nail: Transform3D
var _radio_by: Hand = null
var _on = null                           # what she is looking at, if it is not you
var hat: Node3D
var clapper: Node3D
var boards: Array[Node3D] = []
var string: Node3D                       # it hangs from this, and in your hand it dangles
var _dangle := Vector3.UP
var crows: Array[Visitor] = []
var hers: Array[Visitor] = []            # the three that went for her
var little: Array[Little] = []           # the first to come down the chimney
var _loose: Array = []                   # eyes, on the floor
var _strand: MeshInstance3D
var _string: Array = []
var robin: Node3D
var arms: Array = []                     # for each hand: {out, up, last, known, ghost, sleeve nodes}

var _tall := 1.60
var _bar := 1.36                         # how high the crosspiece is
var _dusk := 0.0
var _beam := 0.0                         # the headlights
var _veil := 0.0                         # a cloud over the moon
var _stare := 0.0
var _fury := 0.0
var _rage: Tween
var _race: Tween
var _loops := {}
var _want := 0                           # how many birds there ought to be by now
var _where: Array = []                   # and on what
var _tick := 0.0
var _pass := 0.0
var _hit := 0.0
var _back := 1.0                         # the clapper on its way back to its nail
var _let := Transform3D.IDENTITY
var _claps := 0                          # shakes of the clapper that were worth something
var _burst: Array[float] = []
var _taught := false
var _have: Hand = null                   # which hand has the clapper
var _v := Vector3.ZERO
var _clap_way := Vector3.ZERO
var _was := Vector3.ZERO
var _open := 0.0
var _open_v := 0.0
var _low := 0.0                          # how long your arms have been down
var _drop := []                          # the hat, once it is off
var _tired := false                      # they are allowed to come close when your arms go down
var _rob := 0.0
var _now := 0.0
var _hush := 0.0                         # when the next landing may be heard

func run() -> void:
	p.cam.far = 900.0; p.cam.near = .05
	_stand(); _build()
	p.dark(1.0); p.lids(1.0); p.pulse = 0.0; p.breathing = false; Snd.muffle(20000.0)
	var one := _an_eye(farmer.iris); one.visible = false; await prepare(); one.queue_free()
	var parts := ["job", "alone", "strike", "hut", "in", "her", "calm", "eye", "round", "left", "coat"]; var at := maxi(parts.find(from), 0)
	if at <= 0: await _the_job()
	if at <= 1: await _alone()
	if at <= 2: await _strike()
	await _inside()
	if at <= 3: await _siege()
	if at <= 4: await _getting_in()
	if at <= 5: await _her_turn()
	if at <= 6: await _calm()
	if at <= 7: await _the_eye()
	if at <= 8: await _round()
	if at <= 9: await _left()
	await _coat()
	await _after()
	finished.emit()

func _exit_tree() -> void:
	p.eyes_back()
	p.cam.far = 60.0; p.cam.near = .02
	if is_instance_valid(hat): hat.queue_free()

func _stand() -> void:
	var tall := p.cam.transform.origin.y if p.xr else 1.62; _tall = tall if tall > 1.32 and tall < 2.02 else 1.60; _bar = _tall - .255
	p.place(Vector3(0, _tall, 0), Vector3.FORWARD, Vector3.UP); p.limits = AABB(Vector3(-.40, .30, -.55), Vector3(.80, 1.80, .62))

## Everything is drawn once in the dark, so that nothing has to be got ready later.
# ================================================================ the script

func _the_job() -> void:
	_loop("lark", "field_loop", -9.0, 3.0); _loop("still", "still_loop", -6.0, 3.0); _loop("idle", "truck_idle_loop", 4.0, 3.0, truck, 3.0)
	for i in [2, 9, 15]: flock.sit(flock.kinds["lane"][i])
	farmer.position = Vector3(.57, 0, -1.72); farmer.rotation.y = -.32; farmer.visible = true; farmer.stand_still(); farmer.drowse = .13; await wait(.6); p.tween_dark(1.0, 0.0, 3.0); await wait(3.6)
	farmer.arms = Figure.OUT; farmer.quick = 4.0; await say("f_b0"); var ok := await _until(func(): return _both_out(), 9.0 if p.xr else .8); await wait(.5)
	if ok: await say("f_b1")
	else: await say("f_b1b"); await _until(func(): return _both_out(), 6.0)
	farmer.arms = Figure.HANG; await wait(1.0); for i in 5: flock.fly_in(flock.kinds["fence"][i], 9.0 + i * 1.3)
	await say("f_b2"); await wait(.5); await say("f_b8"); await wait(.9)
	farmer.arms = Figure.POINT; farmer.point_with = 0; farmer.reach_for = clapper.global_position; await say("f_b3"); await wait(.3); farmer.arms = Figure.HANG
	ok = await _until(func(): return _claps > 0, 13.0); _taught = true
	if ok: await wait(1.6); await say("f_b4")
	else: flock.scare(1.0, 40.0); Snd.play("off1", Vector3(-8, 1, -20), 12.0, "World", 4.0); await wait(.6); await say("f_b4b")
	await wait(1.0); await say("f_b5"); await wait(.7); farmer.arms = Figure.POINT; farmer.point_with = 1; farmer.reach_for = HUT + Vector3(0, 1.5, 0); await say("f_b7"); farmer.arms = Figure.HANG; await wait(.6)
	_stroll([Vector3(.57, 0, -1.72), Vector3(.98, 0, -2.6), Vector3(.92, 0, -6.4), Vector3(-.2, 0, -12.8), Vector3(-.75, 0, -19.8), Vector3(-.5, 0, -22.6), Vector3(-1.0, 0, -25.2)], 18.0); await wait(3.2); await say("f_b6", 7.0)
	await wait(13.2); farmer.visible = false; Snd.play("truck_door", truck, 8.0, "World", 4.0); await wait(1.5); Snd.fade(_loops["idle"], -40.0, 1.0, true); Snd.play("truck_go", truck, 8.0, "World", 4.0)
	_drive([[-2.6, -23.9, 90.0], [-16.0, -23.9, 90.0], [-80.0, -23.9, 90.0]], 9.0, .0); await wait(9.0); truck.visible = false

## Very little happens, and then a little more. Every bird can be watched all the way in.
func _alone() -> void:
	if from == "alone": p.dark(0.0); _loop("lark", "field_loop", -9.0, .2); _loop("still", "still_loop", -6.0, .2); truck.visible = false; _taught = true
	_tired = true; p.pulse = 62.0; _claps = 0; tween(88.0, func(v): _dusk = v, 0.0, .33, Tween.TRANS_LINEAR); _where = ["lane", "fence", "wire"]
	flock.fly_in(flock.kinds["lane"][20], 11.0, false, .15); var grow := tween(84.0, func(v): _want = int(1 + 11.0 * v + 420.0 * pow(maxf(v - .16, 0.0) / .84, 2.3)), 0.0, 1.0, Tween.TRANS_LINEAR)
	await wait(11.0); Snd.play("crow1", flock.spots[flock.kinds["lane"][20]][0], 10.0, "World", 4.0); await wait(7.0); Snd.play("claw0", Vector3(.3, _bar, .9), 2.0); await wait(6.0)
	_where = ["frame", "wire", "tree", "fence", "lane"]; Snd.play("crow1", Vector3(12, 4, -8), 10.0, "World", 4.0); await wait(8.0)
	Snd.fade(_loops["lark"], -40.0, .8, true); await wait(3.0)                                       # the skylark has stopped
	var top: Vector3 = Vector3(0, _tall + .20, .235); crows[2].come(Vector3(16, 9.5, 26), func(): return Transform3D(Basis(Vector3.UP, .35), top), 4.6); await wait(4.5); Snd.play("claw2", top, 4.0); p.pulse = 70.0
	_where = ["frame", "wire", "tree", "fence", "roof", "ground", "ground"]; await wait(6.0); Snd.play("tok0", top + Vector3(0, .25, -.05), 2.0); await wait(4.0)
	Snd.play("school_bell", SCHOOL_BELL, 14.0, "World", 5.0); create_tween().tween_method(func(t): bell.rotation.x = .62 * minf(t * 1.4, 1.0) * exp(-maxf(t - 6.0, 0.0) * .55) * sin(t * TAU / 1.9), 0.0, 13.0, 13.0); await wait(3.0)
	_visit(0, 0, Vector3(-24, 10, -20), 4.8); await wait(8.0); Snd.play("gull1", Vector3(-20, 8, 30), 12.0, "World", 6.0); _where = ["wire", "roof", "ground", "ground", "hedge", "tree"]; await wait(5.0)
	crows[0].caw("caw0", 0.0); await wait(1.0); Snd.play("caw2", top, 2.0); await wait(.8); Snd.play("caw1", Vector3(9, 3, -7), 9.0, "World", 4.0); await wait(1.1); Snd.play("caw3", Vector3(-9, 5, 8), 9.0, "World", 4.0); p.pulse = 80.0; p.breathing = true
	_where = ["ground", "ground", "near", "wire", "frame", "tree"]; await wait(7.0); _loop("roost", "roost_loop", -22.0, 1.0); Snd.fade(_loops["roost"], -11.0, 9.0); await wait(10.0)
	# and then not one of them makes a sound
	grow.kill(); _want = 0; await wait(3.0); Snd.fade(_loops["roost"], -40.0, .5, true); Snd.fade(_loops["still"], -26.0, .8); tween(.7, func(v): _stare = v); for c in crows: c.watch = 1.0
	p.pulse = 88.0; await wait(5.5)

func _strike() -> void:
	if from == "strike": p.dark(0.0); _loop("still", "still_loop", -10.0, .2); truck.visible = false; _taught = true; _dusk = .33; _stare = 1.0; flock.gather(["lane", "fence", "wire", "tree", "frame", "ground", "roof"], 330, .06, true); p.breathing = true; p.pulse = 88.0; _visit(0, 0, Vector3(-3, 3, 1), 1.7); await wait(2.5)
	_tired = false
	# one gull, a long way off, coming straight for you
	var g := crows[1]; g.gull(true); var c := p.eye(); g.come(c + Vector3(-.6, 5.0, -34.0), func(): return Transform3D(Basis.IDENTITY, p.eye() + Vector3(.02, -.04, -.10)), 3.3)
	await wait(2.5); Snd.play("gull_hit", p.cam, 3.0, "World", .16); await wait(.78); g.go(Vector3(.25, .55, .9)); _blow(1.0, .55); _hat_off(); p.pulse = 118.0; Snd.play("breath_sharp", null, -2.0, "Body")
	await wait(1.15); g.gull(false)
	# they get up, and those that are far off begin to come in
	Snd.fade(_loops["still"], -40.0, .4, true); Snd.play("lift", null, 2.0); _stare = 0.0; flock.scare(1.0, 99.0, 3.2); for cc in crows: cc.go()
	_loop("mob", "mob_loop", -14.0, 1.0); Snd.fade(_loops["mob"], 1.0, 11.0); flock.mobs.visible = true
	tween(17.0, func(v): flock.mob.set_shader_parameter("amount", v), 0.0, 1.0, Tween.TRANS_QUAD); _rage = tween(12.0, func(v): _fury = v); tween(26.0, func(v): _dusk = v, _dusk, .52, Tween.TRANS_LINEAR); _race = tween(12.0, func(v): p.pulse = v, 118.0, 140.0); await wait(3.4)
	for k in 9: _at_face(k % 3); await wait([2.9, 2.6, 2.2, 1.9, 1.7, 1.5, 1.4, 1.3, 1.2][k])
	# somebody is leaning on a horn
	truck.visible = true; tween(1.0, func(v): _beam = v); Snd.play("truck_come", truck, 12.0, "World", 5.0); _drive([[62.0, -23.9, 90.0], [16.0, -23.9, 90.0], [3.6, -24.0, 92.0], [-1.2, -23.2, 140.0], [-2.3, -20.6, 180.0], [-2.5, -13.0, 180.0], [-2.3, -6.4, 178.0]], 6.4, .75); await wait(2.4); Snd.play("horn", truck, 9.0, "World", 7.0)
	for k in 2: _at_face(k); await wait(1.0)
	Snd.play("horn", truck, 8.0, "World", 5.0); await wait(1.3); say("f_c0", 9.0, truck); _at_face(2); await wait(Snd.length("f_c0") + .15); say("f_c1", 7.0, truck); await wait(1.2)

## Black, running, and a door. When you can see again you are in the hut.
func _inside() -> void:
	if from in ["", "alone", "strike"]:
		p.tween_dark(0.0, 1.0, .30); await wait(.32); Snd.play("run_in", null, 3.0, "Body"); Snd.fade(_loops["mob"], -14.0, 3.0); await wait(3.42); Snd.stop_all(.25)
	else: p.dark(1.0); _taught = true
	for t: Tween in [_rage, _race]: if t: t.kill()
	_loops.clear(); _fury = 0.0; _tired = false; _want = 0; _in = true; flock.mobs.visible = false; for c in crows: c.off()
	if is_instance_valid(hat): hat.visible = false
	_drop.clear(); clapper.visible = false; if _have: _have.clasp = PackedVector3Array(); _have = null
	for a in arms: a.ghost = null; a.out = false; a.bird = -1; p.hands[arms.find(a)].ghost = null
	body.planted = false; body.ground = HUT.y; p.place(HUT + Vector3(0, _tall, 0), Vector3.FORWARD, Vector3.UP); p.limits = AABB(HUT + Vector3(-.75, .30, -.52), Vector3(1.50, 1.75, 1.35))
	flock.move_to(HUT, 2.0, 16.0); flock.mid = HUT + Vector3(0, 1.3, -15.4)
	for m in [flock.small, flock.large]: m.set_shader_parameter("door", HEARTH); m.set_shader_parameter("door2", HUT + Vector3(0, 1.42, Hut.Z0 - .06)); m.set_shader_parameter("door3", WINDOW + Vector3(.14, 0, 0)); m.set_shader_parameter("low", HUT + Vector3(Hut.X0 + .30, .30, Hut.Z0 + .26)); m.set_shader_parameter("high", HUT + Vector3(Hut.X1 - .26, 2.20, Hut.Z1 - .30))
	flock.small.set_shader_parameter("ways", Vector2(.50, .72)); flock.small.set_shader_parameter("opened", 99999.0); flock.large.set_shader_parameter("ways", Vector2.ZERO); flock.large.set_shader_parameter("opened", -1.0)
	truck.visible = true; truck.position = PARKED; truck.rotation.y = deg_to_rad(PARKED_AT); lamp.shadow_enabled = true; _beam = 1.0; _dusk = .50; hut.set_process(true); hut.lamp_on = 1.25; hut.fire = 1.0; radio.visible = true; farmer.visible = true; farmer.scale = Vector3.ONE * .935; await wait(.35)

## They cannot get at you. So they set about getting in.
func _siege() -> void:
	farmer.drowse = 0.0
	farmer.position = HUT + Vector3(1.06, 0, .16); farmer.rotation.y = -2.2; farmer.stand_still(); farmer.fear = .8; farmer.arms = Figure.POINT; farmer.point_with = 1; farmer.reach_for = HUT + Vector3(.1, 1.35, -.8); p.pulse = 130.0; p.breathing = true; flock.mobs.visible = true; flock.mob.set_shader_parameter("amount", 1.0); flock.mob.set_shader_parameter("close", 0.0)
	_loop("fire", "fire_loop", 0.0, .5, HUT + Vector3(Hut.X0, .3, .14), 1.0); _loop("tin", "tin_loop", -3.0, 1.0, HUT + Vector3(.2, 2.75, .7), 1.4); _loop("mob", "mob_loop", -2.0, .4, HUT + Vector3(0, 1.4, -2.6), 2.2); _loop("idle", "truck_idle_loop", -4.0, .5, truck, 3.0); tween(118.0, func(v): _dusk = v, .50, .66, Tween.TRANS_LINEAR)
	hut.angle = [1.30, 1.22]; hut.spin = [0.0, 0.0]; hut.push = 0.0; hut.barred = false; Snd.fade(_loops["mob"], 3.0, .1); p.tween_dark(1.0, 0.0, .45); await wait(.5); say("f_s0", 5.0); Clock.wait(2.6).connect(_at_the_door); var tries := 0; var q := 0.0; var most := 15.0 if p.hands.any(func(h): return h.seen) else 3.6
	while q < most and hut.angle.max() > .07:                                       # they can see you as long as it is open
		await wait(.1); q += .1; if q > 1.4 + 2.6 * tries: tries += 1; _at_face(tries % 3, HUT + Vector3(randf_range(-.6, .6), 2.6, -13.0))
	if hut.angle.max() > .07: var a0: Array = hut.angle.duplicate(); tween(.55, func(v): for i in 2: hut.angle[i] = lerpf(a0[i], .012, v); hut.spin[i] = 0.0); await wait(.55)
	hut.latched = true; for i in 2: hut.angle[i] = .012; hut.spin[i] = 0.0
	Snd.play("shutter", HUT + Vector3(0, 1.4, Hut.Z0), 5.0); Snd.play("bar_in", HUT + Vector3(0, 1.4, Hut.Z0), -4.0, "World", 1.0, 1.35); for h in p.hands: h.buzz(.7, .08)
	Snd.fade(_loops["mob"], -9.0, .25); Snd.fade(_loops["tin"], -12.0, .25); for c in crows: c.go()
	await wait(.7); farmer.fear = .25; farmer.ease_up(); _shift(HUT + Vector3(1.10, 0, .02), -1.9, .9); say("f_s0b", 2.0); await wait(2.7)
	# it does not hold them
	hut.latched = false; hut.push = 1.0; Snd.play("splint1", HUT + Vector3(0, 1.4, Hut.Z0), 5.0); hut.thump(1.5); farmer.jolt(1.5); farmer.fear = .9; for i in 2: hut.spin[i] = 4.6
	Snd.fade(_loops["mob"], -2.0, .2); Snd.fade(_loops["tin"], -3.0, .4); p.pulse = 142.0; for h in p.hands: h.buzz(1.0, .2)
	await wait(.45); _at_the_door(); say("f_s1", 5.0)
	for k in 9:                                                                    # hold them shut
		await wait([1.0, 1.7, 1.3, 1.9, 1.2, 1.6, 1.4, 1.1, 1.5][k]); hut.thump(randf_range(.7, 1.2)); farmer.jolt(randf_range(.5, 1.0)); hut.push = [1.0, 1.1, 1.0, 1.2, 1.0, 1.25, 1.0, 1.3, 1.1][k]
		if k % 2 == 0: _peek(3 + (k / 2) % 2)
		if k == 3: say("f_s2", 5.0)
		if hut.angle.max() > .75 and not hut.held.has(true): _at_face(k % 2, HUT + Vector3(0, 2.4, -13.0))            # let go, and they are in your face
		if k in [2, 5, 7]: hut.rattle(); farmer.jolt(1.2)
	# nothing
	hut.push = 0.0; hut.assist = true; for k in ["mob", "tin"]: Snd.fade(_loops[k], -40.0, .35, true)
	for c in crows: c.off()
	flock.mobs.visible = false; tween(3.0, func(v): p.pulse = v, 130.0, 96.0); await wait(1.7); farmer.fear = .3; farmer.ease_up(); _shift(HUT + Vector3(1.12, 0, .04), -1.2, 1.4); await say("f_s3", 0.0); await wait(1.5); _on = HUT + Vector3(.4, 2.7, .5); await wait(.4); Snd.play("claw2", HUT + Vector3(.3, 2.7, .5), 6.0); await wait(1.1); await say("f_s4", 2.0); await wait(1.5)
	Snd.play("peckw0", HUT + Vector3(-.18, 1.5, Hut.Z0), 4.0); hut.leaf[0].rotation.y -= .01; _on = HUT + Vector3(-.18, 1.5, Hut.Z0); await wait(1.5); Snd.play("peckw1", HUT + Vector3(1.2, 1.4, Hut.Z0), 5.0); _on = HUT + Vector3(1.2, 1.4, Hut.Z0); farmer.jolt(1.0); await wait(1.0); Snd.play("glass_tap1", WINDOW, 3.0); _tap_glass(); _on = WINDOW; await wait(.8); Snd.play("peckw2", HUT + Vector3(.2, 1.4, Hut.Z0), 6.0)
	_loop("peck", "peck_loop", 1.0, 4.5, HUT + Vector3(.15, 1.45, Hut.Z0 - .1), 1.0); _loop("tin", "tin_loop", 0.0, 5.0, HUT + Vector3(.2, 2.75, .7), 1.4); tween(6.0, func(v): p.pulse = v, 96.0, 126.0); farmer.fear = .8; await wait(3.6)
	_pokes = true; _on = HUT + Vector3(-.2, 1.5, Hut.Z0); hut.break_hole(0); await wait(1.0); say("f_s5", 5.0); await wait(1.2); hut.break_hole(1); await wait(1.4); _on = null; hut.break_hole(6); farmer.jolt(1.4); await wait(1.1); hut.break_hole(2); await wait(.9)
	# the bar
	hut.assist = false; hut.push = .75; hut.thump(1.0); hut.leaning = true; _at_the_shutters(); say("f_s6", 5.0); _show_bar(); flock.mobs.visible = true; _loop("mob", "mob_loop", -5.0, .6, HUT + Vector3(0, 1.4, -2.6), 2.2); var t := 0.0
	while t < 12.0 and not hut.barred: await wait(1.5); t += 1.5; if not hut.barred: hut.thump(.8); farmer.jolt(.8)
	if not hut.barred: await _she_bars()
	hut.push = 0.0; hut.leaning = false; await wait(.5); farmer.ease_up(); _shift(HUT + Vector3(1.14, 0, .06), -1.3, 1.1); await wait(.6); hut.thump(1.1); hut.break_hole(3); await wait(1.0); hut.break_hole(9); Snd.play("glass_tap2", WINDOW, 4.0); await wait(1.1); hut.break_hole(4); hut.rattle(); await wait(.8); hut.break_hole(7); await wait(1.0)

## Down the chimney. One, and then another one.
func _getting_in() -> void:
	if from == "in": _barricaded()
	for k in ["mob", "peck", "tin"]: if _loops.has(k): Snd.fade(_loops[k], -12.0, 3.0)
	_loop("flue", "flue_loop", -4.0, 2.5, HUT + Vector3(Hut.X0 - .1, .9, .14), 1.0); Snd.play("soot", HUT + Vector3(Hut.X0 - .1, .7, .14), 6.0, "World", 1.2); farmer.fear = .4; _on = HEARTH; await wait(1.4); hut.burst("soot"); tween(1.0, func(v): hut.fire = v, 1.0, .70); await wait(.6); say("f_s7", 6.0); await wait(3.8)
	# it has lost its way, that is all
	_another(0, 3.1, [Vector3(-.95, 1.28, -.10), Vector3(-.34, 1.76, -.38), Vector3(.50, 1.80, -.36), Vector3(.60, 1.58, -.36)]); _on = little[0]; await wait(1.9); hut.swing_v += Vector2(.4, .2); farmer.fear = .05; await say("f_k1", 3.0); await wait(.7)
	_another(1, 2.2); await wait(1.0); _on = little[1]; say("f_k2", 2.0); await wait(1.9); farmer.fear = .2
	for k in 3: _another(2 + k, 2.3); _on = little[2 + k]; await wait([1.7, 1.4, 1.1][k])
	_shift(HUT + Vector3(.98, 0, .30), -1.45, 1.1); farmer.fear = .45; say("f_k3", 3.0)
	for k in 5: _another(5 + k, 2.0); await wait([.8, .65, .5, .4, .3][k])
	# they have all found somewhere to sit
	_on = null; Snd.fade(_loops["flue"], -40.0, .8); for k in ["mob", "peck", "tin"]: if _loops.has(k): Snd.fade(_loops[k], -26.0, 1.2)
	await wait(1.9); for l in little: l.alert = 1.0
	await wait(1.9)
	# and the chimney lets go
	flock.rooms.visible = true; flock.small.set_shader_parameter("born", flock.now - 3.6); flock.small.set_shader_parameter("left", 99999.0); flock.large.set_shader_parameter("born", 99999.0); flock.small.set_shader_parameter("share", 0.0)
	Snd.play("burst", HEARTH, 0.0, "World", 1.0, 1.25); hut.burst("soot"); hut.swing_v += Vector2(1.3, .6); farmer.jolt(1.3); farmer.fear = .7; for l in little: l.loose()
	Snd.fade(_loops["flue"], 6.0, 1.5); for k in ["mob", "peck", "tin"]: if _loops.has(k): Snd.fade(_loops[k], 0.0, 4.0)
	_loop("room", "inside_loop", -26.0, .1); Snd.fade(_loops["room"], 23.0, 40.0); _rage = tween(44.0, func(v): _fury = v, 0.0, 1.0, Tween.TRANS_QUAD); _race = tween(40.0, func(v): p.pulse = v, 112.0, 148.0); await wait(3.2)
	hut.burst("soot"); hut.break_hole(5); farmer.jolt(.8); await wait(3.4)

const SEATS := [.11, Vector3(-1.80, 1.034, .34), Vector3(.62, 2.115, -.06), -.20, Vector3(-.75, 2.115, .10), Vector3(-1.80, 1.034, -.16), Vector3(.62, 2.115, .17), .33, Vector3(-.75, 2.115, -.20), -.37]      # a number is a place on the bar in front of you
func _seat(k: int) -> Callable: var q = SEATS[k]; return func() -> Vector3: return hut.bar.global_position + Vector3(q, .034, 0) if q is float else HUT + (q as Vector3)
## The next one comes out of the hearth.
func _another(k: int, sec: float, via := []) -> void:
	var to := _seat(k); var a := HUT + Vector3(-1.38, .92 + .10 * (k % 3), .36 - .16 * (k % 2)); var q := [HEARTH, a]; for v: Vector3 in via: q.append(HUT + v)
	if via.is_empty(): q.append(a.lerp(to.call(), .5) + Vector3(.16, .34 - .08 * (k % 4), -.14 + .10 * (k % 3)))
	var l := little[k]; l.fly(q, to, sec, func(): l.chirp(-3.0)); Snd.play("flutter%d" % (k % 2), l, 1.0, "World", .8, randf_range(1.0, 1.15)); if k % 3 != 1: hut.burst("soot")

## The window. She goes to hold it, and it comes in on her.
func _her_turn() -> void:
	if from == "her": _barricaded(); flock.rooms.visible = true; flock.small.set_shader_parameter("born", flock.now - 18.0); flock.small.set_shader_parameter("left", 99999.0); flock.large.set_shader_parameter("born", 99999.0); _loop("room", "inside_loop", -14.0, .5); _loop("flue", "flue_loop", 3.0, .5, HUT + Vector3(Hut.X0 - .1, .9, .14), 1.0); _fury = .3; hut.fire = .55; await wait(.6)
	tween(6.0, func(v): hut.lamp_on = v, hut.lamp_on, 1.65); Snd.play("glass_tap0", WINDOW, 6.0); await wait(.6); hut.crack_glass(1); _on = WINDOW; farmer.fear = .9; _shift(HUT + Vector3(1.16, 0, .52), PI * .5, .95); await wait(.9); hut.break_hole(10); say("f_k4", 6.0); farmer.arms = Figure.BRACE; farmer.lean = .10; farmer.brace = [Person.grip(WINDOW + Vector3(-.12, .02, -.13), Vector3(0, 1, 0), Vector3.RIGHT), Person.grip(WINDOW + Vector3(-.12, .02, .13), Vector3(0, 1, 0), Vector3.RIGHT)]
	await wait(1.5); hut.crack_glass(2); farmer.jolt(1.0); hut.swing_v += Vector2(-.9, .8); await wait(1.1); crows[4].off(); hut.crack_glass(3); flock.large.set_shader_parameter("born", flock.now + 5.0); flock.large.set_shader_parameter("left", 99999.0); flock.small.set_shader_parameter("opened", flock.now - float(flock.small.get_shader_parameter("born")))
	farmer.quick = 14.0; farmer.arms = Figure.WARD; farmer.lean = -.16; farmer.jolt(2.2); farmer.fear = 1.0; _on = null; _shift(HUT + Vector3(.90, 0, .32), PI * .5 - .35, .8); hut.bleed(farmer.mouth_at()); farmer.hurt = .10; _cry("scream3", .5); await wait(.7)
	_go_for_her(0, WINDOW + Vector3(1.4, .5, .1), 1.35); await wait(1.5); say("f_k5", 7.0); farmer.arms = Figure.FLAIL; tween(8.0, func(v): farmer.hurt = v, .10, .48, Tween.TRANS_LINEAR); await wait(1.5)
	_go_for_her(1, WINDOW + Vector3(1.6, .3, -.2), -1.45); _shift(HUT + Vector3(.72, 0, .02), .5, 1.0); hut.swing_v += Vector2(2.0, 1.2); tween(7.0, func(v): flock.small.set_shader_parameter("share", v), 0.0, .24); await wait(1.6); _cry("scream0", 1.3); await wait(1.0)
	_go_for_her(2, WINDOW + Vector3(1.5, .7, .3), 2.7); await wait(.9); _cry("scream4", 1.3); await wait(.6); _shift(HUT + Vector3(.95, 0, -.12), -.5, .9); hut.swing_v += Vector2(-2.2, 1.0); await wait(.6)
	farmer.arms = Figure.EYES; farmer.quick = 10.0; farmer.lean = .26; farmer.hips_by = Vector3(0, -.10, 0); say("f_k6", 7.0); await wait(3.0)
	# one of them has what it came for
	for h in hers: h.set_meta("greedy", true)
	await wait(.5); farmer.arms = Figure.FLAIL; farmer.lean = -.22; farmer.jolt(2.0); farmer.pluck(0); farmer.hurt = .72; hut.bleed(farmer.eye_at(0)); Snd.play("eye0", farmer.skull, 6.0, "World", .8); Snd.play("peck0", farmer.skull, 6.0, "World", .8); _cry("scream1", 2.9); var got := _an_eye(farmer.iris); hers[0].carry = got; hers[0].prey = Callable(); hers[0].go((WINDOW - hers[0].global_position).normalized()); Clock.wait(1.0).connect(func(): hers[0].carry = null; got.queue_free(); hers[0].off())
	hut.swing_v += Vector2(3.0, -2.0); await wait(.9); _shift(HUT + Vector3(1.20, 0, -.27), -.30, .8); await wait(.9)
	# down the door
	Snd.play("fall0", HUT + Vector3(1.2, .8, -.4), 6.0, "World", 1.0); hut.rattle(); farmer.arms = Figure.WARD; farmer.supple = 3.4; farmer.tip = -.34; farmer.lean = .04; farmer.side = -.06; farmer.hips_by = Vector3(0, -.81, -.02); tween(1.0, func(v): farmer.sat = v); _shift(HUT + Vector3(1.20, 0, -.33), -.34, 1.0); tween(3.0, func(v): farmer.hurt = v, .72, .92); tween(4.0, func(v): flock.small.set_shader_parameter("share", v), .24, .42)
	hers[0].carry = null; _go_for_her(0, WINDOW + Vector3(1.2, .3, 0), 1.35); await wait(1.2); _cry("scream2", 1.6); await wait(1.9)
	# she puts out a hand
	farmer.quick = 3.2; farmer.arms = Figure.REACH; farmer.fear = .7; await wait(.8); await say("f_k7", 6.0); await wait(1.0); farmer.quick = 5.0; farmer.arms = Figure.LIMP; farmer.loll = SLUMP; tween(.9, func(v): farmer.limp = v); farmer.shout = .32; farmer.fear = 0.0; tween(1.2, func(v): farmer.drowse = v, 0.0, .10); farmer.hurt = 1.0; tween(6.0, func(v): hut.fire = v, hut.fire, .16)
	await wait(1.5); Snd.play("lamp_out", hut.lamp, 6.0); tween(.5, func(v): hut.lamp_on = v, hut.lamp_on, 0.0); await wait(1.1); Snd.play("engine_dies", truck, 6.0, "World", 5.0); Snd.stop(_loops["idle"]); tween(.7, func(v): _beam = v, 1.0, 0.0); await wait(1.4)
	# there is nobody else in here now
	tween(3.0, func(v): flock.small.set_shader_parameter("share", v), .42, 0.0); for h in hers: h.go((p.eye() - h.global_position).normalized() + Vector3(0, .3, 0))
	for k in 5: _at_face(k % 3, WINDOW + Vector3(1.2, .3, 0)); hut.rattle(.8); await wait([1.5, 1.4, 1.2, 1.1, 1.3][k])
	# and then, all at once, not
	for t: Tween in [_rage, _race]: if t: t.kill()          # or they go on for good
	_fury = 0.0; _pokes = false; for k in ["room", "mob", "peck", "tin", "flue"]: if _loops.has(k): Snd.fade(_loops[k], -40.0, .30, true)
	for m in [flock.small, flock.large]: m.set_shader_parameter("left", flock.now)
	for l in little: if l.state != Little.OFF: l.fly([l.global_position, WINDOW + Vector3(-.3, .05, 0)], func(): return WINDOW + Vector3(1.6, .5, 0), 1.3, l.off)
	for c in crows + hers: if c.state != Visitor.OFF: c.go((WINDOW - c.global_position).normalized())
	Snd.play("away", HUT + Vector3(0, 2, -8), 3.0, "World", 5.0); flock.mobs.visible = false; hut.burst("down"); await wait(2.2); flock.rooms.visible = false; for c in crows + hers: c.off()

## It is over. It really does look as if it is over.
func _calm() -> void:
	if from == "calm": _after_it(); _dusk = .66; hut.moon = 0.0; _loop("fire", "fire_loop", -5.0, 1.0, HUT + Vector3(Hut.X0, .3, .14), 1.0)
	p.breathing = true; tween(16.0, func(v): p.pulse = v, 140.0, 70.0); tween(24.0, func(v): _dusk = v, _dusk, 1.0, Tween.TRANS_LINEAR); tween(12.0, func(v): hut.moon = v, 0.0, .80); _loop("still", "still_loop", -9.0, 5.0, HUT + Vector3(0, 1.4, -3), 3.0); await wait(8.5); p.breathing = false
	# her two-way radio, on the ledge where she put it down
	Snd.play("squelch", radio, 0.0, "World", .8); _lit = 1.0; await say("f_r1", 4.0, radio); _lit = .35; await wait(2.2); _lit = 1.0; await say("f_r2", 4.0, radio); _lit = .35
	var got := await _until(func(): return _radio_by != null, 9.0 if p.xr else 1.5); await wait(1.5)
	if got: _lit = 1.0; await say("f_r3", 4.0, radio); _lit = .35; await wait(1.8)
	_lit = 1.0; await say("f_r4", 4.0, radio); await wait(.5); await say("f_r5", 4.0, radio); _lit = .12
	hut.bar_free = true; hut.assist = false; await _until(func(): return hut.bar_out, 9.0 if p.xr else 1.0); hut.bar_away(); await wait(.5)
	await _until(func(): return hut.angle.max() > .55, 6.0 if p.xr else .5); Snd.play("shutter", HUT + Vector3(0, 1.4, Hut.Z0), 0.0); hut.hooked = true; await wait(1.0); Snd.play("bar_in", HUT + Vector3(.42, 1.4, Hut.Z0), -6.0); await wait(3.2)
	await _robin(); await wait(1.2)

## Standing on the front of her coat, where it can get at the eye she has left.
func _on_her() -> Transform3D:
	var e := farmer.eye_at(1); var c := farmer.bone("chest"); var out := c.basis.z.normalized(); var f := Basis(Vector3.UP, atan2(out.x, out.z) - .30); return Transform3D(f, e + f * Vector3(0, -.225, .200))

## A crow has come for the other one. It brings it to you.
func _the_eye() -> void:
	if from == "eye": _after_it(); _dusk = 1.0; hut.moon = .80; _wide(); await wait(.5)
	var b := hers[0]; b.size = 1.1; b.watch = .8; b.come(WINDOW + Vector3(7.0, 2.1, .4), func(): return Transform3D(Basis(Vector3.UP, PI * .5 + .25), WINDOW + Vector3(-.03, -.232, 0)), 2.6)
	await wait(1.7); Snd.play("flutter1", WINDOW, 4.0, "World", 1.0); await wait(.9); Snd.play("claw1", b, 5.0, "World", .9); await wait(1.5); Snd.play("tok0", b, 4.0, "World", .8); await wait(1.4)
	b.watch = 0.0; b.come(b.global_position, _on_her, .85); Snd.play("off0", b, 2.0, "World", 1.0); await wait(.85); Snd.play("cuff1", b, 5.0, "World", .8); farmer.jolt(.35); await wait(1.0); b.watch = 1.0; await wait(1.5); b.watch = 0.0
	for k in 3: b.peck(); farmer.jolt(.45); Snd.play("peck%d" % k, b, 5.0, "World", .8); await wait([.60, .85, .5][k])
	b.peck(); await wait(.07); var it := _an_eye(farmer.iris); farmer.pluck(1); hut.bleed(farmer.eye_at(1)); Snd.play("eye0", b, 7.0, "World", .8); farmer.jolt(1.0); b.carry = it; _string = [farmer.eye_at(1), it]; p.pulse = 104.0; b.watch = 1.0; await wait(.35); _string.clear(); Snd.play("squelch_eye", b, 3.0, "World", .8); await wait(1.7)
	# wherever you go
	Snd.play("off0", b, 3.0, "World", 1.0); b.claws_out = .35; b.hover(b.global_position + Vector3(0, .2, .1), Vector3(.03, -.10, -.56), 99.0); b.gentle = true; await wait(3.4)
	b.carry = null; _toss(it, _in_front()); p.pulse = 118.0; Snd.play("breath_sharp", null, -2.0, "Body"); await wait(.35); b.caw("caw1", 2.0); await wait(.7); b.go((HUT + Vector3(0, 1.62, -1.2) - b.global_position).normalized() + Vector3(0, .12 + .35 * float(b.global_position.z > p.eye().z), 0)); b.claws_out = .9; await wait(5.0)

## The light goes. They come down in the dark, and you can hear every one of them do it.
func _round() -> void:
	if from == "round": _after_it(); _dusk = 1.0; hut.moon = .80; _wide()
	tween(5.0, func(v): _veil = .78 * v); tween(6.0, func(v): hut.moon = .80 - .64 * v); tween(4.0, func(v): hut.fire = v, hut.fire, 0.0); Snd.fade(_loops["still"], -40.0, 4.0, true); if _loops.has("fire"): Snd.fade(_loops["fire"], -40.0, 4.0, true)
	_where = ["wire", "fence", "hutroof", "tree"]; tween(27.0, func(v): _want = int(4.0 * v + 800.0 * pow(maxf(v - .08, 0.0) / .92, 2.4)), 0.0, 1.0, Tween.TRANS_LINEAR); _stare = 1.0; await wait(7.0)
	_where = ["wire", "fence", "hutroof", "tree", "ground", "near", "lane"]; Snd.play("claw0", HUT + Vector3(.4, 2.6, .3), 4.0); await wait(3.0); Snd.play("claw2", HUT + Vector3(-.7, 2.6, 1.0), 5.0); _slip(); await wait(2.4); _where = ["view", "view", "ground", "view", "hutroof", "lane", "near"]; _loop("roost", "roost_loop", -34.0, .1); Snd.fade(_loops["roost"], -13.0, 14.0); p.pulse = 92.0
	for k in 12: _slip(1 + k / 3); await wait(.85)
	# somebody is coming up the lane, as he said he would
	tween(5.0, func(v): _veil = .78 + .22 * v; hut.moon = .16 * (1.0 - v)); _lights_on(van); van.visible = true; _beam = 1.0; Snd.play("truck_come", van, 9.0, "World", 5.0); _drive([[62.0, -23.9, 90.0], [16.0, -23.9, 90.0], [3.6, -24.0, 92.0], [-1.2, -23.2, 140.0], [-2.6, -20.6, 180.0], [-3.0, -13.0, 181.0], [-3.1, -6.2, 181.0]], 8.6, .75, van); await wait(5.4); _want = 0; p.pulse = 112.0; p.breathing = true; await wait(3.0)
	_loop("idle", "truck_idle_loop", 0.0, .8, van, 3.0); await wait(1.6); Snd.play("truck_door", van, 6.0, "World", 4.0); await wait(1.2); await say("f_d0", 9.0, van); await wait(3.4); Snd.play("tok1", HUT + Vector3(-.9, 1.0, 1.8), 1.0); await wait(1.6); Snd.fade(_loops["idle"], -4.0, 1.0)

func _left() -> void:
	if from == "left": _after_it(); _dusk = 1.0; _wide(); _veil = 1.0; hut.moon = 0.0; hut.fire = 0.0; _stare = 1.0; _lights_on(van); van.visible = true; van.position = Vector3(-3.1, 0, -6.2); van.rotation.y = deg_to_rad(181); _beam = 1.0; flock.gather(["near", "ground", "room", "wire", "fence", "tree", "lane"], 1500, .06, true); _loop("roost", "roost_loop", -13.0, .2); _loop("idle", "truck_idle_loop", 0.0, .2, van, 3.0); p.pulse = 112.0; farmer.pluck(1)
	p.breathing = true; await say("f_d1", 16.0, van); await wait(2.6); await say("f_d2", 7.0, van); await wait(2.0); Snd.play("claw1", HUT + Vector3(.9, 1.4, 2.0), 3.0); await wait(1.6); Snd.play("tok0", HUT + Vector3(-1.5, 1.2, .3), 0.0); await wait(1.2); await say("f_d3", 7.0, van); await wait(1.2)
	Snd.fade(_loops["idle"], -30.0, 1.5, true); Snd.play("truck_creep", van, 4.0, "World", 4.0); _drive([[-3.1, -6.2, 181.0], [-3.0, -9.5, 181.0], [-2.6, -15.0, 180.0], [-2.2, -21.0, 180.0], [-1.2, -24.0, 142.0], [3.0, -24.2, 92.0], [16.0, -24.0, 90.0]], 15.0, .30, van)
	await wait(3.0); await say("f_d4", 9.0, van); await wait(5.4)
	# the last of the light goes with him, and the cloud leaves the moon
	tween(6.5, func(v): _veil = v; hut.moon = 1.0 - v, 1.0, .05); await wait(1.4); _near = 0.0; crows[0].come(HUT + Vector3(-.6, 3.0, -14.0), func(): return Transform3D(Basis(Vector3.UP, PI), HUT + Vector3(.03, .985, lerpf(-.86, -.70, _near))), 2.6); await wait(2.6); Snd.play("claw3", crows[0], 4.0); p.pulse = 126.0; await wait(2.0)
	crows[1].process_priority = 25; crows[1].come(WINDOW + Vector3(3.0, 1.2, .8), func(): var c := body._torso.global_transform; return Transform3D(Basis(Vector3.UP, body.face.get_euler().y + .35), c * Vector3(.172, -.234, .046)), 1.3); await wait(1.3); Snd.play("claw2", crows[1], 0.0, "World", .5); await wait(1.7); Snd.play("tok0", crows[1], -4.0, "World", .4); await wait(1.5)
	for i in 3: tween(.30, func(v): _near = v, i / 3.0, (i + 1) / 3.0); Snd.play("claw%d" % i, crows[0], 0.0); await wait(1.0)

## Where the bar is: she points at it, for as long as it stands there.
func _show_bar() -> void:
	await wait(.25); if hut.barred or hut.bar_hand != null: return
	var were := farmer.arms; farmer.reach_for = hut.bar.global_position + Vector3(0, .25, 0); farmer.point_with = 1; farmer.arms = Figure.POINT
	await _until(func(): return hut.barred or hut.bar_hand != null, 3.2); if farmer.arms == Figure.POINT: farmer.arms = were

## You have not taken it: she gets one hand under it herself, and keeps the other on the shutters.
func _she_bars() -> void:
	var under := func() -> Transform3D: return Person.grip(hut.bar.global_transform * Vector3(.345, -.050, .080), Vector3(-.10, .12, -1), Vector3(0, 1, .12))
	var was := farmer.brace[0]; var lean := farmer.lean
	tween(.55, func(v): farmer.brace[0] = was.interpolate_with(under.call(), v); farmer.braced[0] = lerpf(.10, .45, v); farmer.lean = lean + .22 * v); await wait(.62)
	if hut.bar_hand == null: hut.bar_home(.95, true); tween(1.0, func(v): farmer.brace[0] = under.call(); farmer.lean = lean + .22 * (1.0 - v)); await wait(1.0)
	else:                                                                       # now you have
		tween(.4, func(v): farmer.brace[0] = (under.call() as Transform3D).interpolate_with(was, v); farmer.lean = lean + .22 * (1.0 - v)); await _until(func(): return hut.barred, 6.0); hut.bar_home(.55, true); await wait(.3)
	farmer.braced = [.10, .10]

## Up on to the front of your coat.
func _coat() -> void:
	if from == "coat": _after_it(); _dusk = 1.0; _wide(); _stare = 1.0; hut.fire = 0.0; hut.moon = 1.0; _veil = .05; _beam = 0.0; flock.gather(["near", "ground", "room", "wire", "fence", "tree", "lane"], 1500, .06, true); _loop("roost", "roost_loop", -13.0, .2); p.breathing = true; farmer.pluck(1); await wait(.6)
	Snd.fade(_loops.get("roost"), -40.0, .4, true); _facing = 0; _climb = 0.0; _to_you(0, .55); await wait(.6); Snd.play("claw1", crows[_facing], 3.0, "World", .5); for h in p.hands: h.buzz(.4, .06)
	p.pulse = 138.0; await wait(1.1)
	for i in 4: _hitch((i + 1) / 4.0, .16); Snd.play("claw%d" % (i % 3), crows[_facing], 2.0, "World", .4); Snd.play("cloth_rip%d" % (i % 2), crows[_facing], -14.0, "World", .4); for h in p.hands: h.buzz(.25, .04); await wait([.55, .75, .5, .9][i])
	Snd.play("tok0", crows[_facing], -5.0, "World", .4); await wait(1.5)
	await _take_eye(0); p.pulse = 156.0; Snd.play("gasp0", null, 3.0, "Body"); _shooed = 99.0
	# it lets the one you have left see the one you have not
	tween(.5, func(v): _tilt = v, 0.0, 1.0); await wait(2.3); Snd.play("claw2", HUT + Vector3(-1.2, 1.1, .3), 2.0); await wait(1.0); var it := crows[_facing].carry; crows[_facing].carry = null; if it != null: _toss(it, _in_front())
	await wait(1.2); Snd.play("tok1", crows[_facing], -4.0, "World", .4); await wait(1.3)
	await _take_eye(1); _shooed = 99.0; Snd.play("gasp1", null, 4.0, "Body")
	# you cannot see them now. You can hear every one of them get up
	await wait(1.0); Snd.play("all_at_once", null, 3.0); _loop("blind", "inside_loop", 3.0, .5, p.eye() + Vector3(0, .1, .2), .8); for h in p.hands: h.buzz(1.0, 1.6)
	await wait(2.1); _facing = -1; p.dark(1.0); Snd.stop_all(.05); set_process(false); flock.set_process(false); hut.set_process(false); for c in crows: c.off()

var _facing := -1                        # the one that is looking into your eyes
var _tilt := 0.0
var _stab := 0.0
var _shooed := 0.0
var _climb := 0.0                        # 0 where it lands, 1 at your collar
func _hitch(to: float, sec: float) -> void: tween(sec, func(v): _climb = v, _climb, to)
## It holds on to the front of your coat the way it would to a tree, with its back to the room, and looks up at you.
func _to_you(c: int, sec: float) -> void:
	var b := crows[c]; b.size = 1.0; b.watch = 1.0; b.low = 1.25; b.process_priority = 25
	b.come(b.global_position if b.state != Visitor.OFF else HUT + Vector3([-.6, 0.0, .9, -1.2, 1.2][c], 1.75, .2), _on_your_coat, sec)
func _on_your_coat() -> Transform3D:
	var c := body._torso.global_transform; var y := lerpf(-.50, -.335, _climb); var x := lerpf(-.012, .026, _tilt)
	var out := -c.basis.z.normalized(); var up := c.basis.y.normalized(); var a := lerpf(1.36, .80, _stab)
	var stand := out * sin(a) + up * cos(a); var head := up * sin(a) - out * cos(a); var side := stand.cross(-head)
	var t := Transform3D(Basis(side, stand, -head) * Basis(Vector3.UP, .16 * (1.0 - 2.0 * _tilt)), c * Vector3(x, y, _front(y)))
	if _stab > 0.0: t.origin += (p.cam.global_transform * Vector3(lerpf(-.032, .032, _tilt), 0, -.015) - t * Vector3(0, .185, -.185)).limit_length(.45) * _stab                # wherever your head is
	return t
## How far the coat stands out at this height.
func _front(y: float) -> float: return -lerpf(.090, .112, smoothstep(-.34, -.48, y))
## Push it away and there is another one.
func _shoo(dt: float) -> void:
	_shooed -= dt
	if _facing < 0 or _shooed > 0.0 or _stab > 0.0: return
	for h in p.hands:
		if h.seen and not h.guessed and h.speed > .45 and h.palm().distance_to(crows[_facing].global_transform * Vector3(0, .15, -.02)) < .19: h.buzz(.7, .08); Snd.play("off1", crows[_facing], 3.0, "World", 1.0); crows[_facing].go(); _facing = {0: 2, 2: 3, 3: 4, 4: 0}[_facing]; _climb = .55; _to_you(_facing, .42); _hitch(1.0, .5); _shooed = .8; return
func _take_eye(i: int) -> void:
	_shooed = 9.0; tween(.09, func(v): _stab = v); crows[_facing].peck(); await wait(.075); Snd.play("eye%d" % i, null, 5.0, "Body"); p.lose_eye(i, .16); p.glare(.75, Color(.9, .06, .02)); tween(.45, func(v): p.glare(v, Color(.7, .03, .01)), .75, 0.0); for h in p.hands: h.buzz(1.0, .35)
	Snd.play("ringing", null, 0.0, "Body"); await wait(.16); tween(.28, func(v): _stab = v, 1.0, 0.0); await wait(.3); _shooed = .5

func _after_it() -> void:                         # for looking at one part of it only
	p.dark(0.0); hut.barred = true; hut.bar.transform = Transform3D(Basis.IDENTITY, Hut.SLOT); hut.angle = [.012, .012]; hut.lamp_on = 0.0; hut.fire = .16; for i in hut.holes.size(): hut.break_hole(i)
	hut.crack_glass(3); _she_is_dead(); _beam = 0.0; _loop("still", "still_loop", -9.0, .2, HUT + Vector3(0, 1.4, -3), 3.0)
func _wide() -> void: hut.barred = false; hut.bar_out = true; hut.bar.transform = Transform3D(Basis(Vector3.UP, .5), Vector3(-.3, .03, .2)); hut.angle = [Hut.WIDE, Hut.WIDE]; hut.hooked = true

func _after() -> void:
	p.pulse = 0.0; p.breathing = false; p.limits = AABB(); await wait(3.8)
	var s := Snd.play("field_loop", null, -12.0); s.gain = -30.0; Snd.fade(s, 0.0, 5.0); await wait(4.6)
	Snd.play("f_e1", Vector3(-1.5, 1.5, -9), 2.0, "World", 6.0); await wait(Snd.length("f_e1") + 2.6); Snd.play("f_e2", Vector3(-1.5, 1.5, -9), 2.0, "World", 6.0); await wait(Snd.length("f_e2") + .7); Snd.play("f_e3", Vector3(-1.5, 1.5, -9), 2.0, "World", 6.0); await wait(Snd.length("f_e3") + .9); Snd.play("caw1", Vector3(9, 5, -7), 6.0, "World", 5.0); await wait(1.6); Snd.fade(s, -40.0, 1.6); await wait(1.8)

# ================================================================ pieces of it

# ---------------------------------------------------------------- the farmer

## Hers unless it is somebody else's: the radio's, or whoever is in a truck.
func say(id: String, vol := 3.0, who: Node3D = null) -> void:
	var by: Node3D = who if who != null else _mouth; var far := by.global_position.distance_to(p.eye()); Snd.play(id, by, vol, "World", .55 if by == radio else 8.0 if by == van or by == truck else clampf(far * .62, 1.2, 8.0))
	if by == _mouth: farmer.speak(id)
	await wait(Snd.length(id) - .35)
func _cry(id: String, sec: float) -> void: Snd.play(id, _mouth, 7.0, "World", 1.2); farmer.shout = 1.0; await wait(sec); if farmer.limp < .1: farmer.shout = 0.0

func _shift(to: Vector3, turn: float, sec: float) -> void:
	var t := create_tween().set_parallel(); var y0 := farmer.rotation.y; t.tween_property(farmer, "position", to, sec).set_trans(Tween.TRANS_SINE); t.tween_method(func(v): farmer.rotation.y = lerp_angle(y0, turn, v), 0.0, 1.0, sec * .7)

## Along these places at one steady pace. She turns that way first, sets off within two steps, and stops the same way. What you hear are the steps you see.
func _stroll(way: Array, sec: float) -> void:
	var c := Curve3D.new(); for i in way.size(): var a: Vector3 = way[maxi(i - 1, 0)]; var b: Vector3 = way[mini(i + 1, way.size() - 1)]; var d := (b - a) * .16; c.add_point(way[i], -d, d)
	var L := c.get_baked_length(); var was := [0.0, 0.0, 0]; var heard := func(_at: Vector3) -> void:
		if was[2] % 6 == 0 and farmer.visible: Snd.play("soil_steps", farmer, 6.0, "World", 3.0, clampf(.90 * sqrt(farmer.walks()), .92, 1.12))
		was[2] += 1
	farmer.stepped.connect(heard); Clock.wait(sec).connect(func(): farmer.stepped.disconnect(heard)); tween(sec, func(u: float):
		var t := u * sec; var x := maxf(t - .35, 0.0); var y := sec - t; var s := (x * x / 2.2 if x < 1.1 else x - .55 if y > .9 else sec - 1.35 - y * y / 1.8) / (sec - 1.35); var w := s - .035 * pow(sin(s * PI), 2.0) * (1.0 - s * 2.0); var at := c.sample_baked(w * L); var on := c.sample_baked(minf(w * L + .6, L)); farmer.position = at
		if at.distance_to(on) > .05: var to := atan2(on.x - at.x, on.z - at.z); was[1] = lerpf(was[1], clampf(wrapf(to - farmer.rotation.y, -PI, PI) * 4.0, -2.4, 2.4), 1.0 - exp(-7.0 * (t - was[0]))); _on = at + Vector3(sin(to) * 5.0, 1.45, cos(to) * 5.0)
		else: was[1] = 0.0
		farmer.rotation.y += was[1] * (t - was[0]); was[0] = t
		if u >= 1.0: _on = null, 0.0, 1.0, Tween.TRANS_LINEAR)

func _at_the_door() -> void:
	farmer.arms = Figure.BRACE; farmer.quick = 9.0; farmer.lean = .30; farmer.tip = .12; farmer.hips_by = Vector3(0, -.05, -.05); farmer.stance = [Vector2(.13, .14), Vector2(-.14, -.34)]; _shift(HUT + Vector3(1.21, 0, -.05), PI, .7); farmer.brace = [Person.grip(HUT + Vector3(1.04, 1.30, -.585), Vector3(0, 1, -.1), Vector3.FORWARD), Person.grip(HUT + Vector3(1.38, 1.20, -.585), Vector3(0, 1, -.1), Vector3.FORWARD)]
func _at_the_shutters() -> void:
	farmer.arms = Figure.BRACE; farmer.quick = 9.0; farmer.lean = .30; farmer.tip = .12; farmer.hips_by = Vector3(0, -.05, -.05); farmer.stance = [Vector2(.13, .14), Vector2(-.14, -.34)]; _shift(HUT + Vector3(.70, 0, -.04), PI + .42, .8); farmer.brace = [Person.grip(HUT + Vector3(.17, 1.47, -.60), Vector3(0, 1, -.1), Vector3.FORWARD), Person.grip(HUT + Vector3(.40, 1.20, -.60), Vector3(0, 1, -.1), Vector3.FORWARD)]

## Her head, and the way from it to you: they keep to either side of that, so that you can see.
func _her_face() -> Transform3D: var at := farmer.skull.global_transform * Vector3(0, .0, .055); var d := p.eye() - at; return Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), at)
## A crow whose business is with her. a: how far round from where you are.
func _go_for_her(k: int, start: Vector3, a: float) -> void:
	var b := hers[k]; b.size = 1.12; b.hover(start, Vector3(sin(a) * .37, .04 + .07 * k, -cos(a) * .37), 99.0, _her_face); Snd.play("flutter%d" % (k % 2), start, 4.0, "World", 1.0)
	b.struck = func(_x): farmer.jolt(.8); farmer.hurt = minf(farmer.hurt + .015, 1.0); Snd.play(["peck0", "peck1", "peck2", "cloth_rip0", "cloth_rip1"][randi() % 5], farmer.skull, 3.0, "World", .9); if randf() < .4: hut.bleed(farmer.skull.global_position + farmer.global_basis.z * .1)
	Clock.wait(1.3 + k * .4).connect(func(): if b.state == Visitor.HOVER: b.caw("caw%d" % (k + 1), 4.0, .2))

# ---------------------------------------------------------------- the radio

func _radio_hand() -> void:
	if radio == null or not radio.visible: return
	if _radio_by != null:
		if not _radio_by.seen: return
		if not _radio_by.holding() and not _radio_by.guessed: _radio_by.clasp = PackedVector3Array(); _radio_by = null; create_tween().tween_property(radio, "transform", _nail, .35).set_trans(Tween.TRANS_SINE); Snd.play("bar_in", radio, -10.0, "World", .8, 1.6); return
		Grasp.settle(radio, _radio_by.carry() * Grasp.hold("radio", _radio_by.left), get_process_delta_time()); return
	for h in p.hands: if h.seen and h.holding() and h.grip().distance_to(radio.global_position + Vector3(0, .07, 0)) < .13 and h.clasp.is_empty(): _radio_by = h; Grasp.taken(radio, h, "radio"); h.buzz(.5, .05); Snd.play("squelch", radio, -6.0, "World", .6); return

func _make_radio() -> Node3D:
	var n := Node3D.new(); add_child(n); var m := Mat.baked("walkie", .8).duplicate() as StandardMaterial3D; m.albedo_texture = load("res://art/walkie_farm_a.png"); m.emission_enabled = true; m.emission_texture = m.albedo_texture; m.emission_energy_multiplier = .10; var k := Mat.plain(Color(.030, .030, .028), .6); var g := Node3D.new(); n.add_child(g)
	Build.box(g, Vector3(0, .06, -.0165), Vector3(.062, .124, .032), k); Build.panel(g, Vector3(0, .06, .0002), Vector2(.060, .122), Vector3.BACK, Vector3.UP, m); Build.tube(g, Vector3(.020, .12, -.016), Vector3(.020, .215, -.016), .0060, k, 10); Build.tube(g, Vector3(-.014, .12, -.016), Vector3(-.014, .136, -.016), .0085, k, 12); Build.box(g, Vector3(-.033, .075, -.016), Vector3(.004, .034, .014), Mat.plain(Color(.45, .10, .03), .6)); Build.merge(g)
	_led = glow(n, Vector3(-.002, .128, .002), .10, Color(1.0, .16, .06), 0.0); return n

# ---------------------------------------------------------------- eyes that are nobody's any more

func _an_eye(iris: Color) -> Node3D:
	var n := Node3D.new(); add_child(n); var m := ShaderMaterial.new(); m.shader = load("res://core/eye.gdshader"); m.set_shader_parameter("iris", iris); m.set_shader_parameter("sore", 1.0); m.set_shader_parameter("pupil", .20); var s := SphereMesh.new(); s.radius = EYE_R; s.height = EYE_R * 2.0; s.radial_segments = 28; s.rings = 16; Build.mesh(n, s, Vector3.ZERO, m)
	var red := Mat.plain(Color(.24, .018, .015), .18); var at := Vector3(0, 0, -EYE_R * .92); var way := Vector3(0, .1, -1).normalized(); var r := RandomNumberGenerator.new(); r.seed = 5
	for k in 7: var to := at + way * .0062; Build.tube(n, at, to, .0030 - .00025 * k, red, 7); at = to; way = (way + Vector3(r.randf_range(-.4, .4), -.34, r.randf_range(-.2, .3))).normalized()
	for k in 3: var a := k * 2.1 + .4; var q := Vector3(cos(a) * .7, sin(a) * .7, -.72).normalized() * EYE_R * .97; Build.tube(n, q, q + Vector3(cos(a) * .3, sin(a) * .3 - .35, -.8) * .011, .0021, red, 6)
	return n

func _let_go(n: Node3D, v: Vector3) -> void: _loose.append({"n": n, "v": v, "still": 0.0, "by": null, "down": false, "t": 0.0})
## So that it comes down in a certain place.
func _toss(n: Node3D, to: Vector3) -> void: var a := n.global_position; var t := (.5 + sqrt(.25 + 19.6 * maxf(a.y - to.y, .05))) / 9.8; _let_go(n, Vector3((to.x - a.x) / t, .5, (to.z - a.z) / t))
## Where you would see it: in the moonlight on the sill if you are looking out, or else on the boards before you.
func _in_front() -> Vector3:
	var f := (-p.cam.global_basis.z * Vector3(1, 0, 1)).normalized(); var me := p.eye() - HUT
	return HUT + (Vector3(-.17, .985, -.70) if f.z < -.5 and absf(me.x) < .45 else Vector3(clampf(me.x + f.x * .76, Hut.X0 + .3, Hut.X1 - .2), .012, clampf(me.z + f.z * .76, Hut.Z0 + .14, Hut.Z1 - .3)))

## They fall, they roll, and when they have stopped rolling they look round for you.
func _eyeballs(dt: float) -> void:
	if not _string.is_empty() and is_instance_valid(_string[1]): _strand.visible = true; var a: Vector3 = _string[0]; var b: Vector3 = (_string[1] as Node3D).global_position; _aim(_strand, (a + b) * .5, b - a if a.distance_to(b) > .004 else Vector3.UP, Vector3.BACK, maxf(a.distance_to(b), .004))
	else: _strand.visible = false
	for c in crows + hers: if c.carry != null: var to := p.eye() - c.carry.global_position; if absf(to.normalized().y) < .99: c.carry.global_basis = Basis.looking_at(to, Vector3.UP, true) * Basis(Vector3.BACK, .16 * sin(_now * 5.0)) * Basis(Vector3.UP, .14 * sin(_now * 3.1))
	for q in _loose:
		var n: Node3D = q.n; if not is_instance_valid(n): continue
		q.t += dt; var step := minf(dt, .05)
		if q.by != null:
			var h: Hand = q.by
			if h.seen:
				var was := n.global_position; n.global_position = h.grip(); q.v = (q.v as Vector3).lerp((n.global_position - was) / maxf(dt, .001), .3)
				if not h.holding(): q.by = null; q.still = 0.0; q.t = 9.0; Snd.play("squelch_eye", n, 0.0, "World", .5)
		else:
			for h in p.hands: if h.seen and h.holding() and h.grip().distance_to(n.global_position) < .075: q.by = h; h.buzz(.35, .05); Snd.play("squelch_eye", n, 2.0, "World", .5); break
			var at := n.global_position - HUT; var sill := at.z < Hut.Z0 + .06 and absf(at.x) < .42 and at.y > .9; var low := (.985 if sill else .012) + EYE_R; q.v.y -= 9.8 * step; at += q.v * step
			if at.y <= low:
				at.y = low; if q.v.y < -.7: Snd.play("eye_drop", n, 2.0 if not q.down else -5.0, "World", .8); var keep := .35 if not q.down else .8; q.down = true; q.v = Vector3(q.v.x * keep, -q.v.y * .32, q.v.z * keep)
				else: q.v.y = 0.0; var slow := exp(-step * 2.2); q.v.x *= slow; q.v.z *= slow
			if sill: at.x = clampf(at.x, -.36, .36); at.z = clampf(at.z, -.94, -.62 if q.t < 3.0 else 9.0)
			else: at.x = clampf(at.x, Hut.X0 + .06, Hut.X1 - .06); if at.z < Hut.Z0 + .03: at.z = Hut.Z0 + .03; q.v.z = absf(q.v.z) * .3
			n.global_position = at + HUT; var flat: Vector3 = q.v * Vector3(1, 0, 1); if flat.length() > .02: n.global_basis = Basis(Vector3.UP.cross(flat).normalized(), flat.length() / EYE_R * step) * n.global_basis.orthonormalized()
			q.still = q.still + dt if flat.length() < .05 and at.y <= low + .001 else 0.0; var off := (p.eye() - n.global_position) * Vector3(1, 0, 1)
			if q.still > 1.4 and off.length() > (.80 if not sill else 1.05): q.v += off.normalized() * .70                                   # you moved. So does it
		if q.still > .35 or q.by != null:
			var to := (p.eye() - n.global_position).normalized(); if absf(to.y) < .995: n.global_basis = Basis(Quaternion(n.global_basis.orthonormalized()).slerp(Quaternion(Basis.looking_at(to, Vector3.UP, true)), 1.0 - exp(-dt * (2.4 if q.by == null else 9.0))))

# ---------------------------------------------------------------- birds coming down

## One gets in by the window, and sits somewhere behind you.
func _slip(n := 1) -> void:
	for _k in n:
		var list: Array = flock.kinds["room"]; var i: int = list[randi() % list.size()]; if flock.shown[i] == 1 or flock.on_way[i] == 1: continue
		flock.slip_in(i, (WINDOW if flock.spots[i][0].x > HUT.x + .3 else HUT + Vector3(0, 1.45, Hut.Z0 - .1)), 2.6)
	if randf() < .5: Clock.wait(2.6).connect(func(): Snd.play("claw%d" % (randi() % 4), HUT + Vector3(randf_range(-1.4, 1.2), randf_range(.8, 2.0), randf_range(.3, 2.0)), 1.0))

func _came_down(at: Vector3) -> void:
	if _now < _hush: return
	var d := at.distance_to(p.eye()); if d > 26.0 or randf() > 1.6 / (1.0 + d * .22): return
	_hush = _now + randf_range(.10, .32); Snd.play("land%d" % (randi() % 4), at, 5.0, "World", 1.8, randf_range(.92, 1.1))

func _lights_on(n: Node3D) -> void: if lamp.get_parent() != n: lamp.reparent(n, false)
func _barricaded() -> void:
	p.dark(0.0); hut.barred = true; hut.bar.transform = Transform3D(Basis.IDENTITY, Hut.SLOT); hut.angle = [.012, .012]; for i in [0, 1, 2, 3, 4, 6, 7, 9]: hut.break_hole(i)
	farmer.position = HUT + Vector3(1.14, 0, .06); farmer.rotation.y = -1.3; farmer.stand_still(); _pokes = true; _tap_glass(); _dusk = .62; p.breathing = true; _loop("idle", "truck_idle_loop", -4.0, .5, truck, 3.0); _loop("fire", "fire_loop", 0.0, .5, HUT + Vector3(Hut.X0, .3, .14), 1.0); _loop("mob", "mob_loop", -5.0, .4, HUT + Vector3(0, 1.4, -2.6), 2.2); _loop("peck", "peck_loop", 1.0, 1.0, HUT + Vector3(.15, 1.45, Hut.Z0 - .1), 1.0); _loop("tin", "tin_loop", 0.0, 1.0, HUT + Vector3(.2, 2.75, .7), 1.4); flock.mobs.visible = true; flock.mob.set_shader_parameter("amount", 1.0); flock.mob.set_shader_parameter("close", 0.0)
func _she_is_dead() -> void:
	farmer.visible = true; farmer.position = HUT + Vector3(1.20, 0, -.33); farmer.rotation.y = -.34; farmer.stand_still(); farmer.sat = 1.0; farmer.tip = -.34; farmer.lean = .04; farmer.side = -.06; farmer.hips_by = Vector3(0, -.81, -.02); farmer.arms = Figure.LIMP; farmer.limp = 1.0; farmer.loll = SLUMP; farmer.shout = .32; farmer.drowse = .10; farmer.hurt = 1.0; farmer.pluck(0)

func _until(f: Callable, most: float) -> bool:
	var t := 0.0
	while t < most:
		if f.call(): return true
		await Clock.frame; t += get_process_delta_time()
	return false

func _loop(key: String, id: String, vol: float, sec: float, at = null, ref := 1.0) -> void: var v := Snd.play(id, at, vol, "World", ref); v.gain = -40.0; Snd.fade(v, 0.0, sec); _loops[key] = v
func _both_out() -> bool: return arms.all(func(a): return a.out)
func _both_down() -> bool: return arms.all(func(a): return not a.out)
func _ghosts_down() -> void: for a in arms: if not a.known: a.out = false; a.ghost = null
## Along a list of [x, z, heading in degrees].
func _drive(way: Array, sec: float, ease_in: float, who: Node3D = null) -> void:
	var car := truck if who == null else who
	tween(sec, func(u: float):
		var w := lerpf(u * u, u * u * (3.0 - 2.0 * u), clampf(ease_in * 2.0, 0.0, 1.0)) if ease_in < .7 else 1.0 - (1.0 - u) * (1.0 - u); var k := w * (way.size() - 1); var i := mini(int(k), way.size() - 2); var f := k - i; var a: Array = way[maxi(i - 1, 0)]; var b: Array = way[i]; var c: Array = way[i + 1]; var d: Array = way[mini(i + 2, way.size() - 1)]
		var q := []; for j in 3: q.append(.5 * (2.0 * b[j] + (c[j] - a[j]) * f + (2.0 * a[j] - 5.0 * b[j] + 4.0 * c[j] - d[j]) * f * f + (3.0 * b[j] - a[j] - 3.0 * c[j] + d[j]) * f * f * f))
		car.position = Vector3(q[0], .012 * sin(_now * 9.0) * minf(4.0 * u * (1.0 - u), 1.0), q[1]); car.rotation.y = deg_to_rad(q[2]), 0.0, 1.0, Tween.TRANS_LINEAR)

func _hat_off() -> void:
	if not _drop.is_empty() or hat.get_parent() == self: return
	var g := hat.global_transform; hat.get_parent().remove_child(hat); add_child(hat); hat.global_transform = g; _drop = [Vector3(.5, 1.1, 1.5)]; Snd.play("hat_off", hat, 2.0)

func _blow(hard: float, red: float) -> void:
	for h in p.hands: h.buzz(hard, .16)
	tween(.45, func(v): p.glare(v, Color(.55, .03, .02)), red, 0.0)

## A crow comes down on your left arm (0) or your right (1), if it is there.
func _visit(c: int, arm: int, from_at: Vector3, sec := 1.7) -> void:
	var a: Dictionary = arms[arm]; a.slide = .62; a.perched = true
	crows[c].come(from_at, func() -> Transform3D:
		var q: Vector3 = _on_arm(arm, a.slide); var out: Vector3 = (a.hand - a.shoulder).normalized(); var f := out.cross(Vector3.UP).normalized() * (1.0 if arm == 0 else -1.0); f = (f if f.z < 0.0 else -f).lerp(-out, .42 if a.slide > .3 else .8).normalized(); var z := -f; var x := Vector3.UP.cross(z).normalized(); return Transform3D(Basis(x, Vector3.UP, z), q), sec)
	await wait(sec - .04); if crows[c].state == Visitor.SITTING or crows[c].state == Visitor.COMING: Snd.play("cuff%d" % (randi() % 3), crows[c], 4.0, "World", .6); p.hands[arm].buzz(.5, .10); a.bird = c

func _on_arm(arm: int, u: float) -> Vector3:
	return Vector3((-1.0 if arm == 0 else 1.0) * lerpf(.20, .72, u), _bar + .036, .160)                # on the crosspiece, right beside your arm

func _creep(arm: int, by: float) -> void:
	var a: Dictionary = arms[arm]; var from_u: float = a.slide; for k in 2: Clock.wait(.16 * k).connect(func(): Snd.play("cuff%d" % (randi() % 3), crows[0], -2.0, "World", .5); p.hands[arm].buzz(.25, .05))
	tween(.36, func(v): a.slide = v, from_u, maxf(from_u - by * .62, .10))

func _at_face(c: int, start := Vector3.INF) -> void:
	var b := crows[c]; if b.state != Visitor.OFF and b.state != Visitor.GOING: return
	var a: float = [-.62, .58, .02][c] + randf_range(-.18, .18); b.hover(p.eye() + Vector3(sin(a) * 12.0, 4.6, -cos(a) * 12.0), Vector3(sin(a) * .50, [.02, -.04, .24][c] + randf_range(-.04, .04), -cos(a) * .50), randf_range(2.6, 3.8))
	if _in: b.hover(HUT + ([Vector3(-.2, 1.7, -.4), Vector3(1.3, 1.5, .5), Vector3(-1.3, 1.3, .4)][c] as Vector3), Vector3(sin(a) * .46, [.02, -.04, .20][c], -cos(a) * .46), randf_range(2.0, 3.0))
	if start != Vector3.INF: b.hover(start, Vector3(sin(a) * .40, [.02, -.04, .10][c], -cos(a) * .42), 1.9)
	b.struck = func(_x): _hurt(); b.batted = func(_x, h: Hand): h.buzz(.8, .10); Snd.play("caw%d" % (randi() % 4), b, 4.0, "World", .7); Snd.play("cuff0", b, 4.0, "World", .6)

func _hurt() -> void:
	Snd.play(["peck0", "peck1", "peck2", "cloth_rip0", "cloth_rip1"][randi() % 5], p.eye() + Vector3(randf_range(-.2, .2), randf_range(-.1, .15), randf_range(-.15, .15)), 0.0, "World", .25); _blow(.7, .11); var h := p.hands[randi() % 2]; h.raw = minf(h.raw + .055, .75)

## One of them gets its head in where the shutters meet.
func _peek(c: int) -> void:
	var b := crows[c]; var s := -1.0 if c % 2 else 1.0; b.sit_now(func(): return Transform3D(Basis(Vector3.UP, PI - s * .25), HUT + Vector3(s * .11, .985, Hut.Z0 - .20 + .13 * clampf(hut.angle.max() * 2.0, 0.0, 1.0))))
	if hut.angle.max() > .12: b.caw("caw%d" % (randi() % 4), 3.0)
	await wait(1.5); if b.state == Visitor.SITTING: b.off()

func _tap_glass() -> void:
	var b := crows[4]; b.come(HUT + Vector3(Hut.X1 + 13.0, 6.0, 4.0), func(): return Transform3D(Basis(Vector3.UP, PI * .5 + .1), HUT + Vector3(Hut.X1 + .36, 1.14, .56)), 1.5); await wait(1.6)
	while b.state == Visitor.SITTING and hut.glass < 3: await wait(randf_range(1.2, 3.2)); if b.state == Visitor.SITTING and hut.glass < 3: b.peck(); Snd.play("glass_tap%d" % (randi() % 3), b, 2.0, "World", 1.0)

## Beaks, then whole heads, wherever there is a hole.
func _beaks(dt: float) -> void:
	_poke -= dt; _bite -= dt
	if not _pokes: return
	if _poke < 0.0:
		_poke = randf_range(.35, .9); var free: Array = [3, 0, 1, 2].filter(func(c): return crows[c].state == Visitor.OFF); var open: Array = range(hut.holes.size()).filter(func(i): return hut.holes[i].open and not hut.holes[i].get("busy", false))
		if _fury > 0.0: free = free.filter(func(c): return c == 3)
		if not free.is_empty() and not open.is_empty(): _put_through(free[0], open.pick_random())
	if _bite < 0.0:
		for i in hut.holes.size():
			if hut.holes[i].get("busy", false): for h in p.hands: if h.seen and h.palm().distance_to((hut.holes[i].node as Node3D).global_position) < .115: _bite = .7; h.raw = minf(h.raw + .06, .8); h.buzz(.9, .08); Snd.play("peck%d" % (randi() % 3), h.palm(), 2.0, "World", .5)
func _put_through(c: int, i: int) -> void:
	var b := crows[c]; var q: Dictionary = hut.holes[i]; q.busy = true; var d := {"x": -.09}; b.size = 1.0; var by := Vector2(.33, .52) * (q.size as float) if q.where != "roof" else Vector2(.52, .33) * (q.size as float)
	b.sit_now(func(): b._sm.set_shader_parameter("hole", Vector4(by.x, by.y, -.150 + d.x / b.size, 1.0)); return hut.through(i, d.x, b.size), Vector4(by.x, by.y, -.24, 1.0)); var t := create_tween(); t.tween_method(func(v): d.x = v, -.09, randf_range(.015, .075), .09); t.tween_interval(.15)
	for k in 1 + randi() % 4: t.tween_callback(func(): b.peck(); Snd.play("peckw%d" % (randi() % 4), b, 1.0, "World", .8) if randf() < .6 else b.caw("caw%d" % (randi() % 4), -1.0, .15)); t.tween_interval(randf_range(.25, .55))
	t.tween_method(func(v): d.x = v, .02, -.10, .12); t.tween_callback(func(): q.busy = false; b.size = 1.10; if b.state == Visitor.SITTING: b.off())

func _everyone_out() -> void:                    # the ones round your head go off over the hedges
	for k in 260: var a := randf() * TAU; var q := Vector3(sin(a), 0, cos(a)); flock._send(q * randf_range(1.0, 8.0) + Vector3(0, randf_range(.6, 4.0), 0), q + Vector3(0, randf_range(.15, .5), 0), flock.now + randf() * 1.4, 7.0, 1.0, randf() < .12)

func _robin() -> void:
	var on_you := false; var perch := func() -> Vector3: return HUT + Vector3(.03, .984, -.70)
	var start := HUT + Vector3(-1.6, 2.1, -3.5); robin.visible = true; robin.set_meta("fly", true); Snd.play("robin_tic", start, 0.0); var t := tween(1.0, func(u: float): var q: Vector3 = start.lerp(perch.call(), u) + Vector3(0, sin(u * PI * 2.5) * .16 * (1.0 - u), 0); robin.look_at_from_position(q, q + (perch.call() - start).normalized() * Vector3(1, .2, 1), Vector3.UP), 0.0, 1.0, Tween.TRANS_LINEAR); await t.finished
	robin.set_meta("fly", false); if on_you: p.hands[0].buzz(.10, .03)
	_rob = 1.0; robin.set_meta("perch", perch); await wait(1.2); Snd.play("robin", robin, 0.0, "World", .9); await wait(Snd.length("robin") - .6); await wait(1.3); Snd.play("robin_tic", robin, 2.0, "World", .9); await wait(1.0)
	_rob = 0.0; robin.set_meta("fly", true); var s := robin.global_position; t = tween(1.3, func(u: float): var q := s + Vector3(-1.0, .9, -2.6) * u * (1.0 + u); robin.look_at_from_position(q, q + Vector3(-1.0, .4, -2.6), Vector3.UP), 0.0, 1.0, Tween.TRANS_LINEAR); await t.finished; robin.visible = false

# ================================================================ every frame

func _process(dt: float) -> void:
	_now += dt; _light(); _arm_things(dt); _gather(dt); _mob(dt); farmer.look = (_on as Node3D).global_position if _on is Node3D else _on if _on != null else p.eye()
	if farmer.arms == Figure.REACH: farmer.reach_for = p.eye() - Vector3(0, .40, 0)
	if _in: _beaks(dt); _shoo(dt); _radio_hand(); _eyeballs(dt); flock.small.set_shader_parameter("prey", farmer.skull.global_position)
	else: _clapper(dt)
	if not _drop.is_empty():
		_drop[0] += Vector3(0, -7.0, 0) * dt; hat.position += _drop[0] * dt; hat.rotate_x(3.2 * dt); hat.rotate_z(1.4 * dt)
		if hat.position.y < .05: hat.position.y = .03; hat.rotation = Vector3(.12, .4, 2.95); _drop.clear()
	if _rob > 0.0:                               # small birds do not turn, they are simply facing another way
		var k := floorf(_now * 2.3); var y := sin(k * 12.9) * 1.3; robin.global_position = (robin.get_meta("perch") as Callable).call() + Vector3(0, absf(sin(_now * 14.0)) * .006 * (1.0 if fmod(k, 3.0) == 0.0 else 0.0), 0); robin.rotation = Vector3(.10 * sin(k * 7.7), y - .3, 0)
	(robin.get_child(0) as Node3D).visible = not robin.get_meta("fly", false); (robin.get_child(1) as Node3D).visible = robin.get_meta("fly", false)

func _light() -> void:
	var el := .175 - _dusk * .36; var to := (EVENING + Vector3(0, tan(el), 0)).normalized(); var day := 1.0 - smoothstep(.39, .49, _dusk); var night := smoothstep(.62, .95, _dusk)
	if night > 0.0: sun.look_at_from_position(MOON, Vector3.ZERO); sun.light_color = Color(.55, .68, 1.0); sun.light_energy = .85 * night * (1.0 - .92 * _veil)
	else: sun.look_at_from_position(Vector3(to.x, maxf(to.y, .04), to.z), Vector3.ZERO); sun.light_color = Color(1.0, .83, .62).lerp(Color(1.0, .50, .25), smoothstep(.05, .40, _dusk)); sun.light_energy = 2.3 * day
	sun.visible = sun.light_energy > .01; var amb := Color(.46, .50, .60).lerp(Color(.30, .29, .40), smoothstep(.1, .5, _dusk)).lerp(Color(.070, .088, .145), smoothstep(.5, 1.0, _dusk)); env.ambient_light_color = amb * (1.0 - .45 * _veil) * (.42 if _in else 1.0) + (Color(.105, .076, .050) * (.65 * minf(hut.lamp_on, 1.0) + .35 * hut.fire) + Color(.010, .012, .018) if _in else Color.BLACK)          # the lamp and the fire on all that stone: nothing in there is quite black
	var fog := Color(.70, .60, .52).lerp(Color(.34, .24, .25), smoothstep(.1, .5, _dusk)).lerp(Color(.022, .027, .044), smoothstep(.5, 1.0, _dusk)); env.fog_light_color = fog; env.background_color = fog
	sky.set_shader_parameter("dusk", _dusk); sky.set_shader_parameter("sun", Vector3(EVENING.x, sin(el), EVENING.z)); sky.set_shader_parameter("moon", MOON); sky.set_shader_parameter("haze", fog); sky.set_shader_parameter("now", _now); sky.set_shader_parameter("veil", _veil)
	for h in p.hands: h.least(Color(.24, .20, .135) * (_beam if _in and lamp.visible else 0.0) + Color(.030, .032, .040))       # what comes back off the boards round about when there are only headlights in front of you
	lamp.light_energy = (8.0 if _in else 22.0) * _beam; var car := lamp.get_parent() as Node3D; lamp.visible = _beam > .01 and car.visible; for b in beams: b.light(_beam if b.car == car else 0.0, p.eye())
	(_led.material_override as ShaderMaterial).set_shader_parameter("power", _lit * (.85 + .15 * sin(_now * 21.0)))
	for m: ShaderMaterial in flock.all_mats() + _crow_mats(): m.set_shader_parameter("air", Vector3(amb.r, amb.g, amb.b)); m.set_shader_parameter("sun", to); m.set_shader_parameter("day", day); m.set_shader_parameter("stare", _stare); m.set_shader_parameter("lamp", lamp.global_position); m.set_shader_parameter("beam", -lamp.global_basis.z); m.set_shader_parameter("power", _beam if lamp.visible else 0.0); m.set_shader_parameter("now", flock.now); m.set_shader_parameter("you", p.eye())
	if _in: var warm := Color(.12, .080, .050) * hut.lamp_on + Color(.09, .042, .016) * hut.fire + amb * .30 + Color(.20, .26, .40) * hut.moon; for m: ShaderMaterial in [flock.small, flock.large] + _crow_mats(): m.set_shader_parameter("air", Vector3(warm.r, warm.g, warm.b))
func _crow_mats() -> Array:
	var a := []; for c in crows + hers: a.append_array(c.mats())
	return a

func _aim(n: Node3D, at: Vector3, y: Vector3, z: Vector3, long := 1.0) -> void:
	y = y.normalized(); var x := y.cross(z).normalized(); n.global_transform = Transform3D(Basis(x, y * long, x.cross(y)), at)

## Your sleeves, and where your arms are when nothing can see them. A headset loses hands that are held out to the side, so the game carries on holding them there.
func _arm_things(dt: float) -> void:
	for i in 2:
		var a: Dictionary = arms[i]; var h := p.hands[i]; var s := -1.0 if i == 0 else 1.0; var f := body.face if _in else Basis.IDENTITY; var sh := p.eye() + Vector3(0, -.225, 0) + f * Vector3(s * .165, 0, .085); a.known = h.seen and not h.guessed; a.shoulder = sh
		if a.known:
			var q := f.inverse() * (h.real[0] - sh); a.out = not _in and q.x * s > .24 and absf(q.y) < .34; a.last = h.real[0]; a.blend = 0.0
		if not a.known and a.out:
			a.blend = minf(a.blend + dt * 2.5, 1.0); var to := sh + f * Vector3(s * .50, -.035 + .008 * sin(_now * 1.1 + i), -.02 + .006 * sin(_now * .8)); var at: Vector3 = to if a.last == Vector3.INF else (a.last as Vector3).lerp(to, smoothstep(0.0, 1.0, a.blend))
			h.ghost = Transform3D(f * (Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-s, 0, 0)) * Basis(Vector3(1, 0, 0), -.10)), at)
		else: h.ghost = null
		var w: Vector3 = h.shown[0] if h.seen else sh + f * Vector3(s * .05, -.50, .03); a.hand = w
		if h.seen: w += h.turned().z.normalized() * .034      # the cuff goes round the wrist, whichever way the hand is bent
		var d := w - sh; var L := clampf(d.length(), .12, .60); d = d.normalized(); var u := .298; var lo := .262; var stretch := maxf(L / (u + lo - .002), 1.0); u *= stretch; lo *= stretch; var x := clampf((L * L + u * u - lo * lo) / (2.0 * L), -u, u); var o := sqrt(maxf(u * u - x * x, 0.0)); var pole := (Vector3(0, -1, 0) + f.z * .45 + f.x * s * .35); pole = (pole - d * pole.dot(d)).normalized(); var e := sh + d * x + pole * o; a.elbow = e
		_aim(a.up, sh, sh - e, f.z, stretch); _aim(a.low, e, e - w, f.z, stretch); _aim(a.straw, w + (e - w).normalized() * .012, e - w, f.z)
		if a.get("bird", -1) >= 0:               # shake it off
			var c := crows[a.bird]
			if c.state != Visitor.SITTING: a.bird = -1
			elif a.known and (h.speed > 1.7 or not a.out): c.caw("caw%d" % (randi() % 4), 2.0, .15); Snd.play("off0", c, 0.0); c.go(); a.bird = -1; h.buzz(.4, .08)

func _clapper(dt: float) -> void:
	if _have == null:
		for h in p.hands: if h.seen and h.holding() and h.grip().distance_to(clapper.global_position + Vector3(0, -.08, 0)) < .19: _have = h; Grasp.taken(clapper, h, "clapper"); h.buzz(.5, .05); Snd.play("claw0", clapper, 0.0); _was = clapper.global_position; break
		if _have == null: _back = minf(_back + dt / .35, 1.0); var nail := Transform3D(Basis(Vector3.BACK, sin(_now * 1.3) * .05), Vector3(.40, _bar - .09, .12)); clapper.global_transform = nail if _back >= 1.0 else _let.interpolate_with(nail, smoothstep(0.0, 1.0, _back)); string.basis = Basis.IDENTITY; _dangle = Vector3.UP; _swing(dt, 0.0); return
	var h := _have; if not h.seen: return
	if not h.holding() and not h.guessed: h.clasp = PackedVector3Array(); _have = null; _back = 0.0; _let = clapper.global_transform; return
	Grasp.settle(clapper, h.carry() * Grasp.hold("clapper", h.left), dt); var tip := clapper.global_transform * Vector3(0, -.10, 0); var v := (tip - _was) / maxf(dt, .001) if _was.distance_to(tip) < .5 else Vector3.ZERO; _was = tip; _dangle = _dangle.lerp((Vector3(0, -1, 0) - v * .5).normalized(), 1.0 - exp(-dt * 9.0)); if _dangle.length() > .1: string.basis = Basis(Quaternion(Vector3.UP, (clapper.global_basis.orthonormalized().inverse() * _dangle).normalized()))
	var old := _v; _v = _v.lerp(v, 1.0 - exp(-dt * 30.0)); _swing(dt, (_v - old).dot(clapper.global_basis.z) * 9.0)
	if _v.length() > .75 and (_clap_way == Vector3.ZERO or _v.normalized().dot(_clap_way) < -.1):
		_clap_way = _v.normalized(); Snd.play("clap%d" % (randi() % 4), clapper, clampf(_v.length() * 3.0 - 3.0, -4.0, 5.0), "World", .8, randf_range(.95, 1.05)); h.buzz(.8, .04); _open_v += 9.0; _burst.append(_now); _burst = _burst.filter(func(t): return t > _now - 1.4)
		if _burst.size() >= 4: _burst.clear(); _clapped()
func _swing(dt: float, push: float) -> void: _open_v += (push - _open * 160.0 - _open_v * 7.0) * dt; _open = clampf(_open + _open_v * dt, 0.0, .75); _open_v = maxf(_open_v, 0.0) if _open == 0.0 else _open_v; boards[0].rotation.x = _open; boards[1].rotation.x = -_open

## It works. Then it does not work as well. Then they only look at you.
func _clapped() -> void:
	_claps += 1; if not _taught: flock.scare(1.0, 45.0, .5); Snd.play("off1", Vector3(-6, 1, -19), 12.0, "World", 4.0); return
	var n := flock.scare([1.0, .55, .16, 0.0][mini(_claps - 1, 3)], 40.0) if _fury == 0.0 and _stare == 0.0 else 0
	if n > 3:
		Snd.play("off%d" % clampi(n / 12, 0, 2), Vector3(3, 2, -8), 9.0, "World", 4.0)
		for c in crows: if c.state == Visitor.SITTING and _claps < 3: c.go()
	elif _fury == 0.0 and _stare == 0.0 and _claps > 2 and flock.due() > 5: var was := _stare; tween(.5, func(v): _stare = v, was, 1.0); await wait(4.0); if _want > 0: tween(2.0, func(v): _stare = v, 1.0, 0.0)

## The places on the ground that you can see from inside the hut, out through the opening.
func _in_view() -> Array:
	var e := HUT + Vector3(0, 1.45, 0); var out: Array = []
	for k in ["near", "ground"]:
		for i in flock.kinds[k]: var d: Vector3 = flock.spots[i][0] - e; if d.z < -2.6 and d.z > -26.0 and absf(d.x) < -d.z * .70: out.append(i)
	return out

## However many there ought to be by now, less those that are here or on their way. They all have to fly here.
func _gather(dt: float) -> void:
	_tick -= dt; if _tick > 0.0: return
	_tick = .22; var short := _want - flock.due(); if short > 0: flock.fetch(_where, mini(1 + short / 3, 30), 11.0 if not _in else 8.0)
	if _tired:                                   # let your arms drop and they come in
		_low = _low + .22 if arms.all(func(a): return not a.out) else 0.0
		if _low > 2.5: flock.fetch(["near"], 1, 5.0, .06, 3.0); _low = 1.6
		elif _low == 0.0 and randf() < .10: for i in flock.kinds["near"]: if flock.shown[i] == 1 and flock.spots[i][3] < 3.4: flock.rise(i, Vector3.ZERO); Snd.play("off0", flock.spots[i][0], 0.0); break

func _mob(dt: float) -> void:
	if _fury < .05: return
	_pass -= dt * _fury; _hit -= dt * smoothstep(.25, 1.0, _fury)
	if _pass < 0.0: _pass = randf_range(.28, .75); var a := randf() * TAU; Snd.play("pass%d" % (randi() % 5), p.eye() + Vector3(sin(a) * .5, randf_range(-.2, .4), cos(a) * .5), 2.0, "World", .6, randf_range(.9, 1.15))
	if _hit < 0.0: _hit = randf_range(1.0, 2.1); _hurt()

# ================================================================ building it

func _tex(id: String, c := Color(1, 1, 1), n := 1.0, scale := 1.0) -> StandardMaterial3D: var m := Mat.baked(id, n).duplicate() as StandardMaterial3D; m.albedo_color = c; m.metallic = 0.0; m.metallic_texture = null; m.uv1_scale = Vector3(scale, scale, 1); return m
func _shader(id: String) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://episodes/birds_of_a_feather/%s.gdshader" % id); return m
func _quiet(n: Node) -> void: for m in n.find_children("*", "GeometryInstance3D", true, false): (m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build() -> void:
	var we := WorldEnvironment.new(); env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_white = 4.0; env.tonemap_exposure = 1.08; env.fog_enabled = true; env.fog_density = .0055; env.fog_sky_affect = 0.0; we.environment = env; add_child(we)
	sun = DirectionalLight3D.new(); sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance = 14.0; sun.shadow_bias = .04; sun.shadow_normal_bias = 1.0; add_child(sun)
	sky = _shader("sky"); sky.render_priority = -100; sky.set_shader_parameter("cloud", load("res://art/cloud.png")); var ball := SphereMesh.new(); ball.radius = 850.0; ball.height = 1700.0; ball.radial_segments = 32; ball.rings = 16; var o := Build.mesh(self, ball, Vector3.ZERO, sky); o.extra_cull_margin = 2000.0; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.set_script(load("res://episodes/slack_water/follow.gd")); o.set("ear", p)
	var g := _shader("ground"); for k in ["a", "n", "r"]: g.set_shader_parameter("soil_" + k, load("res://art/soil_%s.png" % k))
	g.set_shader_parameter("cloud", load("res://art/cloud.png")); _quiet(Build.model(self, "field", g))
	_quiet(Build.model(self, "hedge", _tex("hedge", Color(1, 1, 1), 1.4))); Build.model(self, "elm", _tex("bark", Color(.60, .53, .46), 1.2)); Build.model(self, "poles", Mat.baked("poles")); for k in ["yard", "farm", "church"]: var far := Build.model(self, k, Mat.baked(k)); _quiet(far); bell = far.find_child("*bell*", true, false) if k == "church" else bell
	var w := _shader("cable"); _quiet(Build.model(self, "wires", w))
	var lit := Mat.glow(Color(1.0, .66, .30), .9); Build.panel(self, Vector3(-13.6, 1.7, -44.90), Vector2(.92, 1.42), Vector3.BACK, Vector3.UP, lit)
	flock = Flock.new(); add_child(flock); flock.setup(p); flock.kinds["view"] = _in_view(); flock.touched = _came_down; for i in 8: var c := Visitor.new(); add_child(c); c.setup(p, flock.air); (crows if i < 5 else hers).append(c)
	var coat := StandardMaterial3D.new(); coat.albedo_texture = load("res://art/sparrow_a.png"); coat.normal_enabled = true; coat.normal_texture = load("res://art/robin_n.png"); coat.roughness = .8; for i in SEATS.size(): var l := Little.new(); add_child(l); l.setup(p, flock.air, coat); l.room = AABB(HUT + Vector3(Hut.X0 + .3, .5, Hut.Z0 + .26), Vector3(Hut.X1 - Hut.X0 - .5, 1.8, Hut.Z1 - Hut.Z0 - .6)); _quiet(l); little.append(l)
	hut = Hut.new(); add_child(hut); hut.position = HUT; hut.setup(p, self); for h in p.hands: h.walls = func(q: Vector3, near: float) -> Vector3: return hut.firm(q, near, h, farmer) if _in else Vector3.ZERO; hut.set_process(false); hut.lamp_light.visible = false; hut.fire_light.visible = false
	body = SeaBody.new(); add_child(body); body.setup(p); body.ground = 0.0; body.planted = true
	for q in [[body._torso, "torso"], [body._thigh[0], "thigh"], [body._thigh[1], "thigh"], [body._shin[0], "shin"], [body._shin[1], "shin"]]: var m := Mat.baked(q[1]).duplicate() as StandardMaterial3D; m.albedo_texture = load("res://art/tweed_%s_a.png" % q[1]); for k in q[0].find_children("*", "MeshInstance3D", true, false): k.material_override = m
	_make_cross(); _make_truck(); _make_wear()
	farmer = Figure.new(); add_child(farmer); farmer.dress("farmer", Color(.56, .41, .32)); farmer.scale = Vector3.ONE * .935; farmer.quick = 5.0; farmer.visible = false; _mouth = Node3D.new(); farmer.skull.add_child(_mouth); _mouth.position = Vector3(0, -.066, .095)
	radio = _make_radio(); _nail = Transform3D(Basis(Vector3.UP, .10) * Basis(Vector3.BACK, -.05), HUT + Vector3(.645, 1.235, Hut.Z0 + .060)); radio.transform = _nail; radio.visible = false
	_strand = Build.tube(self, Vector3(0, -.5, 0), Vector3(0, .5, 0), .0017, Mat.plain(Color(.24, .018, .015), .18), 6); _strand.visible = false
	robin = Node3D.new(); add_child(robin); robin.visible = false; Build.model(robin, "robin", Mat.baked("robin", 1.0)).scale = Vector3.ONE * .1; var fm := Flock.sparrow(flock.air.duplicate() as ShaderMaterial, "robin"); fm.set_shader_parameter("mode", 3); fm.set_shader_parameter("rate", 15.0); fm.set_shader_parameter("gulls", 0.0); var fl := Build.model(robin, "sparrow_fly_hi", fm); fl.scale = Vector3.ONE * .30; fl.set_script(load("res://episodes/birds_of_a_feather/beat.gd")); fl.set("m", fm); _quiet(robin)

func _make_cross() -> void:
	var n := Node3D.new(); add_child(n); var wood := Mat.baked("planks", 1.0).duplicate() as StandardMaterial3D; wood.albedo_color = Color(.66, .60, .53)
	Build.beam(n, Vector3(0, (_tall + .16) * .5, .235), Vector3(.085, _tall + .16, .075), wood, 2); Build.beam(n, Vector3(0, _bar, .165), Vector3(1.62, .072, .055), wood, 5); var rope := Mat.baked("rope", 1.0) if ResourceLoader.exists("res://art/rope_a.png") else Mat.plain(Color(.40, .32, .20))
	for k in 4: Build.tube(n, Vector3(-.06 + .02 * k, _bar - .05, .130), Vector3(.01 + .02 * k, _bar + .05, .130), .0052, rope, 6); Build.tube(n, Vector3(.06 - .02 * k, _bar - .05, .131), Vector3(-.01 - .02 * k, _bar + .05, .131), .0052, rope, 6)
	Build.merge(n)
	var sack := Build.model(self, "sack", Mat.baked("sack", 1.0)); sack.position = Vector3(-.75, .015, -1.75); sack.rotation = Vector3(.10, 2.65, -.12)
	for q in [[0.0, 0.1, .55, .3], [-.8, -1.6, .8, 1.2], [.9, -2.8, .7, 2.2], [-1.9, .9, .6, .7], [1.6, .4, .55, 4.0], [.2, -5.2, .9, 5.1]]: var st := Build.model(self, "straw", _straw()); st.position = Vector3(q[0], .035, q[1]); st.scale = Vector3(q[2], 1, q[2]); st.rotation.y = q[3]; _quiet(st)
func _straw() -> StandardMaterial3D: var m := Mat.plain(Color(.66, .52, .28), .85); m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m

func _make_wear() -> void:
	var cloth := _tex("tweed", Color(1, .97, .92), 1.0, 1.0); cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 2: arms.append({"out": not p.xr, "known": false, "last": Vector3.INF, "blend": 1.0, "ghost": null, "slide": .6, "bird": -1, "hand": Vector3.ZERO, "elbow": Vector3.ZERO, "shoulder": Vector3.ZERO, "up": Build.model(self, "sleeve_up", cloth), "low": Build.model(self, "sleeve_low", cloth), "straw": Build.model(self, "cuff_straw", _straw())})
	for a in arms: for k in ["up", "low", "straw"]: for m: GeometryInstance3D in [a[k]] + a[k].find_children("*", "GeometryInstance3D", true, false) if a[k] is GeometryInstance3D else a[k].find_children("*", "GeometryInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY      # only in your shadow. What you see of yourself ends at the wrist
	hat = Node3D.new(); p.cam.add_child(hat); hat.position = Vector3(0, .104, .040); hat.rotation.x = .05; var felt := _tex("tweed", Color(.62, .56, .50), .7, 1.0); felt.cull_mode = BaseMaterial3D.CULL_DISABLED; Build.model(hat, "hat", felt)
	clapper = Node3D.new(); add_child(clapper); var wood := Mat.baked("planks", 1.0).duplicate() as StandardMaterial3D; wood.albedo_color = Color(1.0, .92, .80); Build.beam(clapper, Vector3(0, -.055, 0), Vector3(.028, .13, .018), wood, 1); Build.beam(clapper, Vector3(0, -.185, 0), Vector3(.078, .14, .010), wood, 3)
	for s in [1.0, -1.0]: var b := Node3D.new(); clapper.add_child(b); b.position = Vector3(0, -.122, .012 * s); Build.beam(b, Vector3(0, -.066, 0), Vector3(.074, .13, .009), wood, 4 if s > 0 else 6); boards.append(b)
	string = Node3D.new(); clapper.add_child(string); string.position = Vector3(0, .008, 0); Build.tube(string, Vector3.ZERO, Vector3(0, .067, 0), .0022, Mat.plain(Color(.45, .36, .22)), 5)

func _make_truck() -> void:
	truck = Node3D.new(); add_child(truck); truck.position = Vector3(-2.6, 0, -23.9); truck.rotation.y = PI * .5; Build.model(truck, "truck", Mat.baked("truck")); van = Node3D.new(); add_child(van); van.visible = false; var other := Mat.baked("truck").duplicate() as StandardMaterial3D; other.albedo_color = Color(.80, .82, 1.0); Build.model(van, "truck", other).find_child("*load*", true, false).visible = false
	var pane := StandardMaterial3D.new(); pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; pane.albedo_color = Color(.10, .13, .14, .34); pane.roughness = .06; pane.metallic_specular = .8
	for n: Node3D in [truck, van]:
		for m: MeshInstance3D in n.find_children("*glass*", "MeshInstance3D", true, false): m.material_override = pane; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var h := Headlamps.new(); h.setup(n, .655, .895, -2.50); beams.append(h)
	lamp = SpotLight3D.new(); lamp.set_meta("both", true); truck.add_child(lamp); lamp.position = Vector3(0, 1.0, -2.5); lamp.rotation.x = -.035; lamp.spot_range = 70.0; lamp.spot_angle = 27.0; lamp.spot_angle_attenuation = .7; lamp.spot_attenuation = .55; lamp.light_color = Color(1.0, .86, .62); lamp.light_specular = .4
