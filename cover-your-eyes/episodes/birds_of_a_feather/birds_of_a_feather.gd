extends Episode
## BIRDS OF A FEATHER. Ornithophobia, about six minutes, standing up with your arms out.
##
## A ploughed field above the sea. You are standing in for the scarecrow, just for an hour. Nothing arrives while you are watching it.
## Scene frame: you are at the origin, feet on y = 0, facing -z towards the lane. The old school is on your right, the sun is behind you.

const EVENING := Vector3(.26, 0, .966)           # where the sun goes down
const MOON := Vector3(-.50, .42, -.76)
const SCHOOL_BELL := Vector3(21, 9.4, -8)

var env: Environment
var sun: DirectionalLight3D
var sky: ShaderMaterial
var flock: Flock
var body: SeaBody
var truck: Node3D
var lamp: SpotLight3D
var flares: Array[MeshInstance3D] = []
var farmer: Node3D
var her_arm: Node3D
var hat: Node3D
var clapper: Node3D
var boards: Array[Node3D] = []
var crows: Array[Visitor] = []
var robin: Node3D
var arms: Array = []                     # for each hand: {out, up, last, known, ghost, sleeve nodes}

var _tall := 1.60
var _bar := 1.36                         # how high the crosspiece is
var _dusk := 0.0
var _beam := 0.0                         # the headlights
var _veil := 0.0                         # a cloud over the moon
var _stare := 0.0
var _fury := 0.0
var _loops := {}
var _want := 0                           # how many birds there ought to be by now
var _where: Array = []                   # and on what
var _tick := 0.0
var _pass := 0.0
var _hit := 0.0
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

func run() -> void:
	p.cam.far = 900.0; p.cam.near = .05
	_stand(); _build()
	p.dark(1.0); p.lids(1.0); p.pulse = 0.0; p.breathing = false; Snd.muffle(20000.0)
	await _warm()
	if from == "": await _the_job()
	if from in ["", "alone"]: await _alone()
	if from in ["", "alone", "strike"]: await _strike()
	if from in ["", "alone", "strike", "calm"]: await _calm()
	if from in ["", "alone", "strike", "calm", "round"]: await _round()
	await _left()
	await _after()
	finished.emit()

func _exit_tree() -> void:
	p.cam.far = 60.0; p.cam.near = .02
	if is_instance_valid(hat): hat.queue_free()

func _stand() -> void:
	var tall := p.cam.transform.origin.y if p.xr else 1.62; _tall = tall if tall > 1.32 and tall < 2.02 else 1.60; _bar = _tall - .255
	p.place(Vector3(0, _tall, 0), Vector3.FORWARD, Vector3.UP); p.limits = AABB(Vector3(-.40, .30, -.55), Vector3(.80, 1.80, .62))

## Everything is drawn once in the dark, so that nothing has to be got ready later.
func _warm() -> void:
	set_process(false); flock.gather(["wire", "frame", "near", "ground"], 60, .3, true); flock.mobs.visible = true; flock.mob.set_shader_parameter("amount", 1.0); _light(); truck.visible = true; robin.visible = true
	for c in crows: c._show(2)
	for _i in 3: await get_tree().process_frame
	for c in crows: c._show(1)
	for _i in 2: await get_tree().process_frame
	for c in crows: c.off()
	robin.visible = false; flock.mobs.visible = false; flock.mob.set_shader_parameter("amount", 0.0); flock.clear(); set_process(true)

# ================================================================ the script

func _the_job() -> void:
	_loop("lark", "field_loop", -9.0, 3.0); _loop("still", "still_loop", -6.0, 3.0); _loop("idle", "truck_idle_loop", 4.0, 3.0, truck, 3.0)
	for i in [2, 9, 15]: flock.sit(flock.kinds["lane"][i])
	farmer.position = Vector3(-.95, 0, -5.0); farmer.rotation.y = PI + .19; farmer.visible = true; await wait(.6); p.tween_dark(1.0, 0.0, 3.0); await wait(3.6)
	_her(1.42, .5); await say("b0"); var ok := await _until(func(): return _both_out(), 9.0 if p.xr else .8); await wait(.5)
	if ok: await say("b1")
	else: await say("b1b"); await _until(func(): return _both_out(), 6.0)
	_her(0.0, .7); await wait(1.0); await say("b2"); await wait(.9)
	for i in 5: flock.fly_in(flock.kinds["fence"][i], 2.2 + i * .35)
	_her(1.15, .5); await say("b3"); await wait(.2); _her(0.0, .7)
	ok = await _until(func(): return _claps > 0, 13.0); _taught = true
	if ok: await wait(1.6); await say("b4")
	else: flock.scare(1.0, 40.0); Snd.play("off1", Vector3(-8, 1, -20), 12.0, "World", 4.0); await wait(.6); await say("b4b")
	await wait(1.0); await say("b5"); await wait(.9); _walk(farmer, [Vector3(-.95, 0, -5.0), Vector3(-1.0, 0, -8.7), Vector3(-1.05, 0, -12.4), Vector3(-1.0, 0, -16.1), Vector3(-.8, 0, -19.8), Vector3(-.5, 0, -22.6), Vector3(-1.0, 0, -25.2)], 14.5); await wait(2.2); await say("b6", -3.0)
	await wait(9.0); farmer.visible = false; Snd.play("truck_door", truck, 8.0, "World", 4.0); await wait(1.5); Snd.fade(_loops["idle"], -40.0, 1.0, true); Snd.play("truck_go", truck, 8.0, "World", 4.0)
	_drive([[-2.6, -23.9, 90.0], [-16.0, -23.9, 90.0], [-80.0, -23.9, 90.0]], 9.0, .0); await wait(9.0); truck.visible = false

## A hundred seconds of nothing at all, unless you look round.
func _alone() -> void:
	if from == "alone": p.dark(0.0); _loop("lark", "field_loop", -9.0, .2); _loop("still", "still_loop", -6.0, .2); truck.visible = false; _taught = true
	_tired = true; p.pulse = 62.0; _claps = 0; tween(98.0, func(v): _dusk = v, 0.0, .33, Tween.TRANS_LINEAR); _where = ["lane", "fence", "wire", "tree"]; tween(96.0, func(v): _want = int(5 + 340.0 * pow(v, 1.75)), 0.0, 1.0, Tween.TRANS_LINEAR)
	await wait(16.0); Snd.play("claw0", Vector3(.3, _bar, .9), 2.0); await wait(8.0)
	_where = ["frame", "frame", "wire", "tree", "fence", "lane"]; Snd.play("crow1", Vector3(12, 4, -8), 10.0, "World", 4.0); await wait(9.0)
	Snd.fade(_loops["lark"], -40.0, .8, true); await wait(3.5)                                       # the skylark has stopped
	var top: Vector3 = Vector3(0, _tall + .20, .235); crows[2].come(Vector3(5, 4.5, 7), func(): return Transform3D(Basis(Vector3.UP, .35), top), 1.9); await wait(1.8); Snd.play("claw2", top, 4.0); p.pulse = 70.0
	_where = ["frame", "wire", "tree", "fence", "roof", "ground", "ground"]; await wait(8.0); Snd.play("tok0", top + Vector3(0, .25, -.05), 2.0); await wait(5.0)
	flock.sit(flock.kinds["roof"][3]); Snd.play("school_bell", SCHOOL_BELL, 14.0, "World", 5.0); await wait(6.0)
	_visit(0, 0, Vector3(-9, 5, 4)); await wait(7.0); Snd.play("gull1", Vector3(-20, 8, 30), 12.0, "World", 6.0); _where = ["wire", "roof", "ground", "ground", "hedge"]; await wait(6.0)
	crows[0].caw("caw0", 0.0); await wait(1.0); Snd.play("caw2", top, 2.0); await wait(.8); Snd.play("caw1", Vector3(9, 3, -7), 9.0, "World", 4.0); await wait(1.1); Snd.play("caw3", Vector3(-9, 5, 8), 9.0, "World", 4.0); p.pulse = 80.0; p.breathing = true
	_where = ["ground", "ground", "near", "wire", "frame"]; await wait(9.0); _loop("roost", "roost_loop", -14.0, 5.0); await wait(6.0)
	# and then not one of them makes a sound
	Snd.fade(_loops["roost"], -40.0, .5, true); Snd.fade(_loops["still"], -26.0, .8); _want = 0; tween(.7, func(v): _stare = v); for c in crows: c.watch = 1.0
	p.pulse = 88.0; await wait(5.5)

func _strike() -> void:
	if from == "strike": p.dark(0.0); _loop("still", "still_loop", -10.0, .2); truck.visible = false; _taught = true; _dusk = .33; _stare = 1.0; flock.gather(["lane", "fence", "wire", "tree", "frame", "ground", "roof"], 330, .06, true); p.breathing = true; p.pulse = 88.0; _visit(0, 0, Vector3(-3, 3, 1)); await wait(2.5)
	_tired = false
	# one gull, a long way off, coming straight for you
	var g := crows[1]; g.gull(true); var c := p.eye(); g.come(c + Vector3(-.6, 5.0, -34.0), func(): return Transform3D(Basis.IDENTITY, p.eye() + Vector3(.02, -.04, -.10)), 3.3)
	await wait(2.5); Snd.play("gull_hit", p.cam, 3.0, "World", .16); await wait(.78); g.go(Vector3(.25, .55, .9)); _blow(1.0, .55); _hat_off(); p.pulse = 118.0; Snd.play("breath_in0", null, -2.0, "Body")
	await wait(1.15); g.gull(false)
	# all of them
	Snd.fade(_loops["still"], -40.0, .4, true); Snd.play("lift", null, 2.0); _stare = 0.0; flock.scare(1.0, 99.0, 2.6); for cc in crows: cc.go()
	_loop("mob", "mob_loop", 1.0, 2.2); flock.mobs.visible = true
	tween(3.0, func(v): flock.mob.set_shader_parameter("amount", v); _fury = v); tween(24.0, func(v): _dusk = v, _dusk, .52, Tween.TRANS_LINEAR); p.pulse = 132.0; await wait(2.6)
	for k in 9: _at_face(k % 3); await wait(1.75 if k < 5 else 1.45)
	# somebody is leaning on a horn
	truck.visible = true; tween(1.0, func(v): _beam = v); Snd.play("truck_come", truck, 12.0, "World", 5.0); _drive([[62.0, -23.9, 90.0], [16.0, -23.9, 90.0], [3.6, -24.0, 92.0], [-1.2, -23.2, 140.0], [-2.2, -20.6, 180.0]], 5.0, .75); await wait(1.7); Snd.play("horn", truck, 15.0, "World", 7.0)
	await wait(1.6); Snd.play("horn", truck, 15.0, "World", 7.0); await wait(1.2); say("c1", 8.0); await wait(.9)
	tween(1.7, func(v): flock.mob.set_shader_parameter("amount", v); _fury = v, 1.0, 0.0); Snd.fade(_loops["mob"], -40.0, 2.0, true); Snd.play("away", null, 1.0); _everyone_out(); for cc in crows: cc.go()
	await wait(2.2); flock.mobs.visible = false

## It is over. It really does look as if it is over.
func _calm() -> void:
	if from == "calm": p.dark(0.0); truck.visible = true; truck.position = Vector3(-2.2, 0, -20.6); truck.rotation.y = PI; _beam = 1.0; _dusk = .52; _taught = true; _hat_off(); p.pulse = 120.0; p.breathing = true
	_fury = 0.0; _loop("idle", "truck_idle_loop", 4.0, 1.5, truck, 3.0); _loop("still", "still_loop", -5.0, 4.0); await wait(1.0); Snd.play("truck_door", truck, 8.0, "World", 4.0); farmer.position = Vector3(-.62, 0, -20.3); farmer.rotation.y = PI; farmer.visible = true
	tween(16.0, func(v): p.pulse = v, p.pulse, 70.0); tween(46.0, func(v): _dusk = v, _dusk, .80, Tween.TRANS_LINEAR); await wait(1.4); _walk(farmer, [farmer.position, Vector3(-.75, 0, -17.6), Vector3(-1.0, 0, -14.9), Vector3(-1.15, 0, -12.2), Vector3(-1.1, 0, -9.4), Vector3(-1.0, 0, -7.0)], 9.5); await wait(2.4)
	await say("c2"); await wait(1.6); await say("c3"); _her(.5, .5); await _until(func(): return _both_down(), 6.0 if p.xr else 1.5); _her(0.0, .6); _ghosts_down(); await wait(1.2); p.breathing = false
	await say("c4"); await wait(1.5); await say("c5"); await wait(.7)
	_walk(farmer, [farmer.position, Vector3(-1.1, 0, -10.3), Vector3(-1.1, 0, -13.7), Vector3(-.9, 0, -17.1), Vector3(-.6, 0, -20.5), Vector3(-.9, 0, -23.4)], 10.5); await wait(10.5); farmer.visible = false; Snd.play("truck_door", truck, 8.0, "World", 4.0); await wait(1.2)

## She turns the truck round. For half a minute you have no light, and a robin.
func _round() -> void:
	if from == "round": p.dark(0.0); truck.visible = true; truck.position = Vector3(-2.2, 0, -20.6); truck.rotation.y = PI; _beam = 1.0; _dusk = .80; _taught = true; _hat_off(); _ghosts_down(); _loop("idle", "truck_idle_loop", 4.0, .2, truck, 3.0); _loop("still", "still_loop", -5.0, .2); p.pulse = 70.0
	Snd.fade(_loops["idle"], -9.0, .5); Snd.play("truck_turn", truck, 6.0, "World", 4.0); _drive([[-2.2, -20.6, 180.0], [-2.2, -23.0, 180.0], [-.2, -24.6, 128.0], [3.4, -24.4, 90.0], [2.6, -24.3, 90.0]], 7.0, .5)
	tween(12.0, func(v): _dusk = v, _dusk, 1.0, Tween.TRANS_LINEAR); await wait(5.4)
	# something small, and quite harmless
	await wait(1.2); await _robin()
	tween(2.2, func(v): _veil = v); await wait(2.0); flock.gather(["near"], 170, .05, true); flock.gather(["ground"], 1050, .06, true); flock.gather(["wire", "fence", "frame", "tree", "lane"], 420, .06, true); _stare = 1.0
	Snd.fade(_loops["still"], -40.0, 1.5, true); await wait(2.2); _loop("roost", "roost_loop", -12.0, 3.0); await wait(1.6)
	# the lights come round
	Snd.play("truck_turn", truck, 5.0, "World", 4.0); _drive([[2.6, -24.3, 90.0], [.4, -24.2, 100.0], [-1.6, -23.4, 140.0], [-2.2, -21.8, 180.0], [-2.2, -21.4, 214.0], [-2.2, -21.2, 222.0]], 7.5, .5); await wait(3.2); p.pulse = 92.0; await wait(2.0); p.pulse = 110.0; p.breathing = true; await wait(2.3)
	_drive([[-2.2, -21.2, 222.0], [-2.2, -21.1, 200.0], [-2.2, -21.1, 176.0]], 3.6, .5); await wait(4.6); Snd.fade(_loops["idle"], -4.0, 1.0)

func _left() -> void:
	if from == "left": p.dark(0.0); truck.visible = true; truck.position = Vector3(-2.2, 0, -21.1); truck.rotation.y = deg_to_rad(176); _beam = 1.0; _dusk = 1.0; _hat_off(); _ghosts_down(); _stare = 1.0; _veil = 1.0; flock.gather(["near", "ground", "ground", "ground", "wire", "fence", "frame", "tree", "lane"], 1500, .06, true); _loop("roost", "roost_loop", -12.0, .2); _loop("idle", "truck_idle_loop", 0.0, .2, truck, 3.0); p.pulse = 110.0; p.breathing = true
	await say("d1", 8.0); await wait(2.4); await say("d2", 8.0); await wait(3.0); Snd.play("tok1", Vector3(.7, .4, 1.2), 2.0); await wait(1.6); await say("d3", 8.0); await wait(1.3)
	Snd.fade(_loops["idle"], -30.0, 1.5, true); Snd.play("truck_creep", truck, 5.0, "World", 4.0); _drive([[-2.2, -21.1, 176.0], [-2.2, -23.4, 176.0], [-.4, -24.6, 126.0], [2.4, -24.3, 90.0], [-6.0, -24.0, 90.0], [-30.0, -24.0, 90.0], [-72.0, -24.0, 90.0]], 15.0, .35)
	await wait(3.6); await say("d4", 8.0); await wait(5.2)
	# the last of the light goes with her, and the cloud leaves the moon
	tween(7.0, func(v): _veil = v, _veil, .10)
	_visit(0, 0, Vector3(-3.5, 2.6, -2.5)); await wait(2.6); p.pulse = 124.0; _visit(1, 1, Vector3(4, 3, -1.5)); tween(2.0, func(v): _beam = v, 1.0, 0.0); await wait(2.2)
	var top := Vector3(.10, _bar + .045, .20); crows[2].come(Vector3(1.5, 3.2, 5), func(): return Transform3D(Basis(Vector3.UP, 0.0), top), 1.2); await wait(1.3); Snd.play("claw3", top, 4.0); await wait(1.4); Snd.play("tok0", top + Vector3(0, .25, -.05), 0.0); await wait(1.2)
	for i in 3: _creep(0, .30); await wait(1.5)
	Snd.fade(_loops.get("roost"), -40.0, .4, true); p.pulse = 0.0; p.breathing = false; await wait(2.3)
	crows[0].caw("caw2", 4.0, .5); await wait(.42)
	Snd.play("all_at_once", null, 4.0); flock.scare(1.0, 30.0, .25); flock.mobs.visible = true; flock.mob.set_shader_parameter("amount", 1.0); for c in crows: c.hover(c.global_position, Vector3(randf_range(-.2, .2), randf_range(-.05, .1), -.30), 9.0)
	for h in p.hands: h.buzz(1.0, .8)
	await wait(.78); p.dark(1.0); Snd.stop_all(.05); set_process(false); flock.set_process(false); for c in crows: c.off()

func _after() -> void:
	p.pulse = 0.0; p.breathing = false; p.limits = AABB(); await wait(3.8)
	var s := Snd.play("field_loop", null, -12.0); s.gain = -30.0; Snd.fade(s, 0.0, 5.0); await wait(4.6)
	Snd.play("e1", Vector3(-1.5, 1.5, -9), 2.0, "World", 6.0); await wait(Snd.length("e1") + 2.6); Snd.play("e2", Vector3(-1.5, 1.5, -9), 2.0, "World", 6.0); await wait(Snd.length("e2") + 1.2); Snd.play("caw1", Vector3(9, 5, -7), 6.0, "World", 5.0); await wait(1.6); Snd.fade(s, -40.0, 1.6); await wait(1.8)

# ================================================================ pieces of it

func say(id: String, vol := 3.0) -> void: Snd.play(id, farmer if farmer.visible else truck, vol, "World", clampf(farmer.position.length() * .62, 3.0, 8.0) if farmer.visible else 8.0); await wait(Snd.length(id) - .55)

func _until(f: Callable, most: float) -> bool:
	var t := 0.0
	while t < most:
		if f.call(): return true
		await get_tree().process_frame; t += get_process_delta_time()
	return false

func _loop(key: String, id: String, vol: float, sec: float, at = null, ref := 1.0) -> void: var v := Snd.play(id, at, vol, "World", ref); v.gain = -40.0; Snd.fade(v, 0.0, sec); _loops[key] = v
func _both_out() -> bool: return arms.all(func(a): return a.out)
func _both_down() -> bool: return arms.all(func(a): return not a.out)
func _ghosts_down() -> void: for a in arms: if not a.known: a.out = false; a.ghost = null
func _her(up: float, sec: float) -> void: create_tween().tween_property(her_arm, "rotation:z", up, sec).set_trans(Tween.TRANS_SINE)

func _walk(n: Node3D, way: Array, sec: float) -> void:
	for k in int(sec / 3.4) + 1: get_tree().create_timer(3.4 * k).timeout.connect(func(): if n.visible: Snd.play("soil_steps", n, 6.0, "World", 3.0))
	tween(sec, func(u: float):
		var k := u * (way.size() - 1); var i := mini(int(k), way.size() - 2); var a: Vector3 = way[i]; var b: Vector3 = way[i + 1]; n.position = a.lerp(b, k - i) + Vector3(0, absf(sin(u * sec * 5.6)) * .022, 0); var d := b - a; n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), .08), 0.0, 1.0, Tween.TRANS_LINEAR)

## Along a list of [x, z, heading in degrees].
func _drive(way: Array, sec: float, ease_in: float) -> void:
	tween(sec, func(u: float):
		var w := lerpf(u * u, u * u * (3.0 - 2.0 * u), clampf(ease_in * 2.0, 0.0, 1.0)) if ease_in < .7 else 1.0 - (1.0 - u) * (1.0 - u); var k := w * (way.size() - 1); var i := mini(int(k), way.size() - 2); var f := k - i; var a: Array = way[maxi(i - 1, 0)]; var b: Array = way[i]; var c: Array = way[i + 1]; var d: Array = way[mini(i + 2, way.size() - 1)]
		var q := []; for j in 3: q.append(.5 * (2.0 * b[j] + (c[j] - a[j]) * f + (2.0 * a[j] - 5.0 * b[j] + 4.0 * c[j] - d[j]) * f * f + (3.0 * b[j] - a[j] - 3.0 * c[j] + d[j]) * f * f * f))
		truck.position = Vector3(q[0], .012 * sin(_now * 9.0) * minf(4.0 * u * (1.0 - u), 1.0), q[1]); truck.rotation.y = deg_to_rad(q[2]), 0.0, 1.0, Tween.TRANS_LINEAR)

func _hat_off() -> void:
	if not _drop.is_empty() or hat.get_parent() == self: return
	var g := hat.global_transform; hat.get_parent().remove_child(hat); add_child(hat); hat.global_transform = g; _drop = [Vector3(.5, 1.1, 1.5)]; Snd.play("hat_off", hat, 2.0)

func _blow(hard: float, red: float) -> void:
	for h in p.hands: h.buzz(hard, .16)
	tween(.45, func(v): p.glare(v, Color(.55, .03, .02)), red, 0.0)

## A crow comes down on your left arm (0) or your right (1), if it is there.
func _visit(c: int, arm: int, from_at: Vector3) -> void:
	var a: Dictionary = arms[arm]; a.slide = .62; a.perched = true
	crows[c].come(from_at, func() -> Transform3D:
		var q: Vector3 = _on_arm(arm, a.slide); var out: Vector3 = (a.hand - a.shoulder).normalized(); var f := out.cross(Vector3.UP).normalized() * (1.0 if arm == 0 else -1.0); f = (f if f.z < 0.0 else -f).lerp(-out, .42 if a.slide > .3 else .8).normalized(); var z := -f; var x := Vector3.UP.cross(z).normalized(); return Transform3D(Basis(x, Vector3.UP, z), q), 1.7)
	await wait(1.66); if crows[c].state == Visitor.SITTING or crows[c].state == Visitor.COMING: Snd.play("cuff%d" % (randi() % 3), crows[c], 4.0, "World", .6); p.hands[arm].buzz(.5, .10); a.bird = c

func _on_arm(arm: int, u: float) -> Vector3:
	var a: Dictionary = arms[arm]; var k: Vector3 = a.elbow; var at: Vector3 = k.lerp(a.hand, (u - .5) * 2.0) if u > .5 else (a.shoulder as Vector3).lerp(k, u * 2.0); return at + Vector3(0, .052, 0)

func _creep(arm: int, by: float) -> void:
	var a: Dictionary = arms[arm]; var from_u: float = a.slide; for k in 2: get_tree().create_timer(.16 * k).timeout.connect(func(): Snd.play("cuff%d" % (randi() % 3), crows[0], -2.0, "World", .5); p.hands[arm].buzz(.25, .05))
	tween(.36, func(v): a.slide = v, from_u, maxf(from_u - by * .62, .10))

func _at_face(c: int) -> void:
	var b := crows[c]; if b.state != Visitor.OFF and b.state != Visitor.GOING: return
	var a: float = [-.62, .58, .02][c] + randf_range(-.18, .18); b.hover(p.eye() + Vector3(sin(a) * 4.0, 1.6, -cos(a) * 4.0), Vector3(sin(a) * .50, [.02, -.04, .24][c] + randf_range(-.04, .04), -cos(a) * .50), randf_range(2.6, 3.8))
	b.struck = func(_x): _hurt(); b.batted = func(_x, h: Hand): h.buzz(.8, .10); Snd.play("caw%d" % (randi() % 4), b, 4.0, "World", .7); Snd.play("cuff0", b, 4.0, "World", .6)

func _hurt() -> void:
	Snd.play(["peck0", "peck1", "peck2", "cloth_rip0", "cloth_rip1"][randi() % 5], p.eye() + Vector3(randf_range(-.2, .2), randf_range(-.1, .15), randf_range(-.15, .15)), 0.0, "World", .25); _blow(.7, .11); var h := p.hands[randi() % 2]; h.raw = minf(h.raw + .055, .75)

func _everyone_out() -> void:                    # the ones round your head go off over the hedges
	for k in 260: var a := randf() * TAU; var q := Vector3(sin(a), 0, cos(a)); flock._send(q * randf_range(1.0, 8.0) + Vector3(0, randf_range(.6, 4.0), 0), q + Vector3(0, randf_range(.15, .5), 0), flock.now + randf() * 1.4, 7.0, 1.0, randf() < .12)

func _robin() -> void:
	var a: Dictionary = arms[0]; var on_you: bool = a.out and a.known; var perch := func() -> Vector3: return a.hand + Vector3(0, .045, 0) if on_you else Vector3(-.62, _bar + .036, .16)
	var start := Vector3(-3.5, 2.2, -1.6); robin.visible = true; robin.set_meta("fly", true); Snd.play("robin_tic", start, 0.0); var t := tween(1.0, func(u: float): var q: Vector3 = start.lerp(perch.call(), u) + Vector3(0, sin(u * PI * 2.5) * .16 * (1.0 - u), 0); robin.look_at_from_position(q, q + (perch.call() - start).normalized() * Vector3(1, .2, 1), Vector3.UP), 0.0, 1.0, Tween.TRANS_LINEAR); await t.finished
	robin.set_meta("fly", false); if on_you: p.hands[0].buzz(.10, .03)
	_rob = 1.0; robin.set_meta("perch", perch); await wait(1.2); Snd.play("robin", robin, 0.0, "World", .9); await wait(Snd.length("robin") - .6); await wait(1.3); Snd.play("robin_tic", robin, 2.0, "World", .9); await wait(1.0)
	_rob = 0.0; robin.set_meta("fly", true); var s := robin.global_position; t = tween(1.3, func(u: float): var q := s + Vector3(-1.5, 2.2, 3.0) * u * (1.0 + u); robin.look_at_from_position(q, q + Vector3(-1.5, .8, 3.0), Vector3.UP), 0.0, 1.0, Tween.TRANS_LINEAR); await t.finished; robin.visible = false

# ================================================================ every frame

func _process(dt: float) -> void:
	_now += dt; _light(); _arm_things(dt); _clapper(dt); _gather(dt); _mob(dt)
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
	sun.visible = sun.light_energy > .01; var amb := Color(.46, .50, .60).lerp(Color(.30, .29, .40), smoothstep(.1, .5, _dusk)).lerp(Color(.070, .088, .145), smoothstep(.5, 1.0, _dusk)); env.ambient_light_color = amb * (1.0 - .45 * _veil)
	var fog := Color(.70, .60, .52).lerp(Color(.34, .24, .25), smoothstep(.1, .5, _dusk)).lerp(Color(.022, .027, .044), smoothstep(.5, 1.0, _dusk)); env.fog_light_color = fog; env.background_color = fog
	sky.set_shader_parameter("dusk", _dusk); sky.set_shader_parameter("sun", Vector3(EVENING.x, sin(el), EVENING.z)); sky.set_shader_parameter("moon", MOON); sky.set_shader_parameter("haze", fog); sky.set_shader_parameter("now", _now); sky.set_shader_parameter("veil", _veil)
	lamp.light_energy = 22.0 * _beam; lamp.visible = _beam > .01 and truck.visible; for f in flares: f.visible = lamp.visible; (f.material_override as ShaderMaterial).set_shader_parameter("power", 1.1 * _beam * clampf(-truck.global_basis.z.dot((p.eye() - truck.global_position).normalized()), 0.0, 1.0))
	for m: ShaderMaterial in flock.all_mats() + _crow_mats(): m.set_shader_parameter("air", Vector3(amb.r, amb.g, amb.b)); m.set_shader_parameter("sun", to); m.set_shader_parameter("day", day); m.set_shader_parameter("stare", _stare); m.set_shader_parameter("lamp", lamp.global_position); m.set_shader_parameter("beam", -lamp.global_basis.z); m.set_shader_parameter("power", _beam if lamp.visible else 0.0); m.set_shader_parameter("now", flock.now); m.set_shader_parameter("you", p.eye())
func _crow_mats() -> Array:
	var a := []; for c in crows: a.append_array(c.mats())
	return a

func _aim(n: Node3D, at: Vector3, y: Vector3, z: Vector3, long := 1.0) -> void:
	y = y.normalized(); var x := y.cross(z).normalized(); n.global_transform = Transform3D(Basis(x, y * long, x.cross(y)), at)

## Your sleeves, and where your arms are when nothing can see them. A headset loses hands that are held out to the side, so the game carries on holding them there.
func _arm_things(dt: float) -> void:
	for i in 2:
		var a: Dictionary = arms[i]; var h := p.hands[i]; var s := -1.0 if i == 0 else 1.0; var f := Basis.IDENTITY; var sh := p.eye() + Vector3(0, -.225, 0) + f * Vector3(s * .165, 0, .085); a.known = h.seen and not h.guessed; a.shoulder = sh
		if a.known:
			var q := f.inverse() * (h.real[0] - sh); a.out = q.x * s > .24 and absf(q.y) < .34; a.last = h.real[0]; a.blend = 0.0
		if not a.known and a.out:
			a.blend = minf(a.blend + dt * 2.5, 1.0); var to := sh + f * Vector3(s * .50, -.035 + .008 * sin(_now * 1.1 + i), -.02 + .006 * sin(_now * .8)); var at: Vector3 = to if a.last == Vector3.INF else (a.last as Vector3).lerp(to, smoothstep(0.0, 1.0, a.blend))
			h.ghost = Transform3D(f * (Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-s, 0, 0)) * Basis(Vector3(1, 0, 0), -.10)), at)
		else: h.ghost = null
		var w: Vector3 = h.shown[0] if h.seen else sh + f * Vector3(s * .05, -.50, .03); a.hand = w; if h.seen: w += h.turned().z.normalized() * .034      # the cuff goes round the wrist, whichever way the hand is bent
		var d := w - sh; var L := clampf(d.length(), .12, .60); d = d.normalized(); var u := .298; var lo := .262; var stretch := maxf(L / (u + lo - .002), 1.0); u *= stretch; lo *= stretch; var x := clampf((L * L + u * u - lo * lo) / (2.0 * L), -u, u); var o := sqrt(maxf(u * u - x * x, 0.0)); var pole := (Vector3(0, -1, 0) + f.z * .45 + f.x * s * .35); pole = (pole - d * pole.dot(d)).normalized(); var e := sh + d * x + pole * o; a.elbow = e
		_aim(a.up, sh, sh - e, f.z, stretch); _aim(a.low, e, e - w, f.z, stretch); _aim(a.straw, w + (e - w).normalized() * .012, e - w, f.z)
		if a.get("bird", -1) >= 0:               # shake it off
			var c := crows[a.bird]
			if c.state != Visitor.SITTING: a.bird = -1
			elif a.known and (h.speed > 1.7 or not a.out): c.caw("caw%d" % (randi() % 4), 2.0, .15); Snd.play("off0", c, 0.0); c.go(); a.bird = -1; h.buzz(.4, .08)

func _clapper(dt: float) -> void:
	if _have == null:
		for h in p.hands: if h.seen and h.holding() and h.grip().distance_to(clapper.global_position + Vector3(0, -.08, 0)) < .19: _have = h; h.buzz(.5, .05); Snd.play("claw0", clapper, 0.0); _was = h.grip(); break
		if _have == null: clapper.global_transform = Transform3D(Basis(Vector3.BACK, sin(_now * 1.3) * .05), Vector3(.40, _bar - .09, .12)); _swing(dt, 0.0); return
	var h := _have; if not h.seen: return
	if not h.holding() and not h.guessed: _have = null; return
	var b := h.turned(); clapper.global_transform = Transform3D(b * Basis(Vector3.RIGHT, PI * .5), h.grip()); var v := (h.grip() - _was) / maxf(dt, .001); _was = h.grip(); var old := _v; _v = _v.lerp(v, 1.0 - exp(-dt * 30.0)); _swing(dt, (_v - old).dot(clapper.global_basis.z) * 9.0)
	if _v.length() > .75 and (_clap_way == Vector3.ZERO or _v.normalized().dot(_clap_way) < -.1):
		_clap_way = _v.normalized(); Snd.play("clap%d" % (randi() % 4), clapper, clampf(_v.length() * 3.0 - 3.0, -4.0, 5.0), "World", .8, randf_range(.95, 1.05)); h.buzz(.8, .04); _open_v += 9.0; _burst.append(_now); _burst = _burst.filter(func(t): return t > _now - 1.4)
		if _burst.size() >= 4: _burst.clear(); _clapped()
func _swing(dt: float, push: float) -> void: _open_v += (push - _open * 160.0 - _open_v * 7.0) * dt; _open = clampf(_open + _open_v * dt, 0.0, .75); _open_v = maxf(_open_v, 0.0) if _open == 0.0 else _open_v; boards[0].rotation.x = _open; boards[1].rotation.x = -_open

## It works. Then it does not work as well. Then they only look at you.
func _clapped() -> void:
	_claps += 1; if not _taught: flock.scare(1.0, 45.0, .5); Snd.play("off1", Vector3(-6, 1, -19), 12.0, "World", 4.0); return
	var n := flock.scare([1.0, .55, .16, 0.0][mini(_claps - 1, 3)], 40.0) if _fury == 0.0 and _stare == 0.0 else 0
	if n > 3: Snd.play("off%d" % clampi(n / 12, 0, 2), Vector3(3, 2, -8), 9.0, "World", 4.0); for c in crows: if c.state == Visitor.SITTING and _claps < 3: c.go()
	elif _fury == 0.0: var was := _stare; tween(.5, func(v): _stare = v, was, 1.0); await wait(4.0); if _want > 0: tween(2.0, func(v): _stare = v, 1.0, 0.0)

func _gather(dt: float) -> void:
	_tick -= dt; if _tick > 0.0 or _want == 0: return
	_tick = .22; var short := _want - flock.sat
	if short > 0:
		var at = flock.gather(_where, mini(1 + short / 6, 34), .07)
		if at != null and randf() < .16: Snd.play("land%d" % (randi() % 4), at, 6.0, "World", 1.6)
	if _tired:                                   # let your arms drop and they come in
		_low = _low + .22 if arms.all(func(a): return not a.out) else 0.0
		if _low > 2.5: var at = flock.gather(["near"], 1, .0); if at != null: Snd.play("land%d" % (randi() % 4), at, 4.0); _low = 1.6
		elif _low == 0.0 and randf() < .10: for i in flock.kinds["near"]: if flock.shown[i] == 1 and flock.spots[i][3] < 3.4: flock.rise(i, Vector3.ZERO); Snd.play("off0", flock.spots[i][0], 0.0); break

func _mob(dt: float) -> void:
	if _fury < .3: return
	_pass -= dt; _hit -= dt
	if _pass < 0.0: _pass = randf_range(.28, .75); var a := randf() * TAU; Snd.play("pass%d" % (randi() % 5), p.eye() + Vector3(sin(a) * .5, randf_range(-.2, .4), cos(a) * .5), 2.0, "World", .6, randf_range(.9, 1.15))
	if _hit < 0.0: _hit = randf_range(1.0, 2.1); _hurt()

# ================================================================ building it

func _tex(id: String, c := Color(1, 1, 1), n := 1.0, scale := 1.0) -> StandardMaterial3D: var m := Mat.baked(id, n).duplicate() as StandardMaterial3D; m.albedo_color = c; m.metallic = 0.0; m.metallic_texture = null; m.uv1_scale = Vector3(scale, scale, 1); return m
func _paints(rough := .8) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_texture = load("res://art/field_colours.png"); m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST; m.roughness = rough; return m
func _shader(id: String) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://episodes/birds_of_a_feather/%s.gdshader" % id); return m
func _quiet(n: Node) -> void: for m in n.find_children("*", "GeometryInstance3D", true, false): (m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build() -> void:
	var we := WorldEnvironment.new(); env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_white = 4.0; env.tonemap_exposure = 1.08; env.fog_enabled = true; env.fog_density = .0055; env.fog_sky_affect = 0.0; we.environment = env; add_child(we)
	sun = DirectionalLight3D.new(); sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance = 14.0; sun.shadow_bias = .04; sun.shadow_normal_bias = 1.0; add_child(sun)
	sky = _shader("sky"); sky.render_priority = -100; sky.set_shader_parameter("cloud", load("res://art/cloud.png")); var ball := SphereMesh.new(); ball.radius = 850.0; ball.height = 1700.0; ball.radial_segments = 32; ball.rings = 16; var o := Build.mesh(self, ball, Vector3.ZERO, sky); o.extra_cull_margin = 2000.0; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.set_script(load("res://episodes/slack_water/follow.gd")); o.set("ear", p)
	var g := _shader("ground"); for k in ["a", "n", "r"]: g.set_shader_parameter("soil_" + k, load("res://art/soil_%s.png" % k))
	g.set_shader_parameter("cloud", load("res://art/cloud.png")); _quiet(Build.model(self, "field", g))
	_quiet(Build.model(self, "hedge", _tex("hedge", Color(1, 1, 1), 1.4))); Build.model(self, "elm", _tex("bark", Color(1, 1, 1), 1.2)); Build.model(self, "poles", _paints()); _quiet(Build.model(self, "yard", _paints())); _quiet(Build.model(self, "farm", _paints())); var w := _shader("cable"); _quiet(Build.model(self, "wires", w))
	var lit := Mat.glow(Color(1.0, .66, .30), .9); Build.panel(self, Vector3(-13.6, 1.7, -44.90), Vector2(.92, 1.42), Vector3.BACK, Vector3.UP, lit)
	flock = Flock.new(); add_child(flock); flock.setup(p); for i in 3: var c := Visitor.new(); add_child(c); c.setup(p, flock.air); crows.append(c)
	body = SeaBody.new(); add_child(body); body.setup(p); body.ground = 0.0; body.planted = true
	for q in [[body._torso, "torso"], [body._thigh[0], "thigh"], [body._thigh[1], "thigh"], [body._shin[0], "shin"], [body._shin[1], "shin"]]: var m := Mat.baked(q[1]).duplicate() as StandardMaterial3D; m.albedo_texture = load("res://art/tweed_%s_a.png" % q[1]); for k in q[0].find_children("*", "MeshInstance3D", true, false): k.material_override = m
	_make_cross(); _make_truck(); _make_wear()
	farmer = Node3D.new(); add_child(farmer); farmer.position = Vector3(-1.5, 0, -20.4); farmer.rotation.y = PI + .08; Build.model(farmer, "farmer", Mat.baked("farmer", 1.0)); her_arm = Node3D.new(); farmer.add_child(her_arm); her_arm.position = Vector3(-.175, 1.355, 0); Build.model(her_arm, "farmer_arm", Mat.baked("farmer_arm", 1.0)); farmer.visible = false
	robin = Node3D.new(); add_child(robin); robin.visible = false; Build.model(robin, "robin", Mat.baked("robin", 1.0)).scale = Vector3.ONE * .1; var fm := flock.air.duplicate() as ShaderMaterial; fm.set_shader_parameter("mode", 3); fm.set_shader_parameter("tint", Vector3(5.5, 3.6, 2.2)); fm.set_shader_parameter("rate", 17.0); fm.set_shader_parameter("gulls", 0.0); var fl := Build.model(robin, "crow_fly", fm); fl.scale = Vector3.ONE * .30; fl.set_script(load("res://episodes/birds_of_a_feather/beat.gd")); fl.set("m", fm); _quiet(robin)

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
	hat = Node3D.new(); p.cam.add_child(hat); hat.position = Vector3(0, .104, .040); hat.rotation.x = .05; var felt := _tex("tweed", Color(.62, .56, .50), .7, 1.0); felt.cull_mode = BaseMaterial3D.CULL_DISABLED; Build.model(hat, "hat", felt)
	clapper = Node3D.new(); add_child(clapper); var wood := Mat.baked("planks", 1.0).duplicate() as StandardMaterial3D; wood.albedo_color = Color(1.0, .92, .80); Build.beam(clapper, Vector3(0, -.055, 0), Vector3(.028, .13, .018), wood, 1); Build.beam(clapper, Vector3(0, -.185, 0), Vector3(.078, .14, .010), wood, 3)
	for s in [1.0, -1.0]: var b := Node3D.new(); clapper.add_child(b); b.position = Vector3(0, -.122, .012 * s); Build.beam(b, Vector3(0, -.066, 0), Vector3(.074, .13, .009), wood, 4 if s > 0 else 6); boards.append(b)
	Build.tube(clapper, Vector3(0, .01, 0), Vector3(0, .075, 0), .0022, Mat.plain(Color(.45, .36, .22)), 5)

func _make_truck() -> void:
	truck = Node3D.new(); add_child(truck); truck.position = Vector3(-2.6, 0, -23.9); truck.rotation.y = PI * .5; Build.model(truck, "truck", _paints(.42))
	lamp = SpotLight3D.new(); truck.add_child(lamp); lamp.position = Vector3(0, 1.0, -2.5); lamp.rotation.x = -.035; lamp.spot_range = 70.0; lamp.spot_angle = 27.0; lamp.spot_angle_attenuation = .7; lamp.spot_attenuation = .55; lamp.light_color = Color(1.0, .86, .62); lamp.light_specular = .4
	for s in [-1.0, 1.0]: flares.append(glow(truck, Vector3(s * .56, .92, -2.50), 3.4, Color(1.0, .84, .58), 1.0))
