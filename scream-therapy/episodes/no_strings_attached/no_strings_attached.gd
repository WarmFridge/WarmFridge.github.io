extends Episode
## NO STRINGS ATTACHED. Pediophobia, about seven minutes, standing up, a step now and then.
##
## 1930s. Your grandmother has a shop where dolls are sold and mended, and you close it up for her. There are nine of them. There are always nine.
## Scene frame: you face -z, the counter. The door and the shop window are on your right, the shelves on your left, the cabinet and the bench with the dummies behind you.
## Everything you need is one step from where you start. If you stay where you are, or do nothing, it happens by itself, and that is not better.

const START := Vector3(.15, 0, .05)
const EAR := Vector3(.078, -.026, .082)          # the right ear, seen from between the eyes
const CLOCK := Vector3(.95, 1.9, -2.28)
const FORK := Vector3(.0, .02, .03)              # where the cord comes out of the telephone, seen from its foot
const COUNT := [.03, .52, .93, 1.31, 1.64, 1.99, 2.35, 2.71, 3.12]          # when Penny says which number
const STAGES := ["", "close", "fall", "phone", "dark", "seek", "boys", "hold", "eight", "knee", "shelf"]
const KNOB := .0092

var env: Environment
var world: Node3D                                # everything there is, so that it can all be larger than you in the end
var shop: DollShop
var nine: Nine
var gran: Gran
var cord: ShaderMaterial

var _now := 0.0
var _black := 1.0
var _tall := 1.62
var _loops := {}
var _head_room := Solid.new()
var _hand_room := Solid.new()

func run() -> void:
	p.dark(1.0); _build(); _tall = p.cam.transform.origin.y
	if not (_tall > 1.05 and _tall < 2.05): _tall = 1.62
	p.place(START + Vector3(0, _tall, 0), Vector3.FORWARD, Vector3.UP); p.limits = AABB(); p.lids(1.0); p.pulse = 0.0; p.breathing = false; Snd.muffle(20000.0)
	_walls(); p.walls = _head_room.out
	for h in p.hands: h.walls = _hand_room.out; h.least(Color(.016, .013, .012))
	for _i in 4: await Clock.frame
	await prepare()
	for i in range(maxi(STAGES.find(from), 0), STAGES.size()):
		if i == STAGES.find(from) and i > 0: _as_if(i)
		await [_evening, _closing, _falls, _rings, _dark, _seek, _boys, _hangers, _eight, _knee, _shelf][i].call()
	finished.emit()

## Straight to a later part, for testing: what has happened until then has happened.
func _as_if(i: int) -> void:
	_black = 0.0; gran.gone(); _loop("clock", "dl_clock_loop", CLOCK, -17.0, 1.2); shop.day = lerpf(1.0, .0, minf(i / 4.0, 1.0)); nine.penny.rotation.y = 0.0
	if i == 1: shop.day = .9; nine.penny.rotation.y = _AWAY; shop.gram.play(60.0, LOUD); return
	_turned = 1.0; _sign_done = true; shop.sign_.rotation.y = 0.0; shop.down = 1.0; _blind_done = true; _wound = true
	if i == 2: shop.gram.play(100.0, LOUD)
	if i > 2: nine.all[Nine.ROSE].wear("doll_rose_broken")
	if i > 4:
		shop.on = 1.0 if i > 7 else 0.0
		for d in nine.all: d.visible = false

# ================================================================ 1. Closing up

const LOUD := -9.0
const _AWAY := PI - .42                          # Penny sits with her back to you, so that you see the key

func _evening() -> void:
	shop.day = 1.0; shop.gram.play(14.0, LOUD); _loop("clock", "dl_clock_loop", CLOCK, -17.0, 1.2); tween(3.4, func(v): _black = v, 1.0, 0.0)
	tween(150.0, func(v): shop.day = v, 1.0, .22, Tween.TRANS_LINEAR)
	gran.be("stand", Vector3(.80, 0, -.62), 0.0); gran.face_you(); gran.stare = true; gran.rest_hands(true); await wait(3.0)
	await tell("dl_g1"); await wait(.7)
	gran.look_to(Vector3(.2, .95, -.98)); gran.point_at(Vector3(.2, .95, -.98), false); Snd.play("dl_g2", gran.head, 1.0, "World", 1.0); gran.says("dl_g2"); await wait(2.9)
	gran.point_at(shop.sign_.global_position, true); gran.look_to(shop.sign_.global_position); await wait(1.5); gran.point_at(Vector3(1.24, 1.55, .5), true); gran.look_to(Vector3(1.24, 1.5, .6)); await wait(1.6); gran.look_to(nine.penny.head_at()); gran.rest_hands(); await wait(2.4)
	gran.look_to(Vector3.INF); gran.gesture("count", 3); await tell("dl_g3"); await wait(.5)
	await _leaves()

func _leaves() -> void:
	gran.go([Vector3(1.02, 0, -.50)]); await _until(func(): return not gran.busy(), 3.0); Snd.play("bedroom_door", shop.door, -9.0, "World", .8); shop.ring(); tween(1.1, func(v): shop.door.rotation.y = v, 0.0, OPEN); await wait(.5)
	gran.face_you(); gran.gesture("calm"); await tell("dl_g4"); await wait(.3); gran.stare = false
	gran.go([Vector3(1.30, 0, -.46), Vector3(2.05, 0, -.30), Vector3(2.25, 0, .60), Vector3(2.35, 0, 3.6)], .72); await _until(func(): return gran.global_position.x > 2.0, 7.0)
	tween(1.3, func(v): shop.door.rotation.y = v, OPEN, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN); await wait(1.25); Snd.play("bedroom_shut", shop.door, -6.0, "World", .9); shop.ring(-8.0); _gone_later()
const OPEN := -1.45
func _gone_later() -> void: await _until(func(): return gran.global_position.z > 3.3, 9.0); gran.gone()

## Turn the sign, pull down the blind, wind up Penny. In whichever order you like.
func _closing() -> void:
	_may_turn = true; _may_pull = true; _may_wind = true; var since := _now
	while not (_sign_done and _blind_done and _wound):
		await Clock.frame
		if _busy_since > since: since = _busy_since
		var idle := _now - since; _hint = smoothstep(9.0, 12.0, idle)
		if idle > 21.0:                                                          # you are not doing it. Then somebody else does
			since = _now
			if not _sign_done: Snd.play("dl_bell", shop.bell, -16.0, "World", 1.0); await _flip()
			elif not _blind_done: Snd.play("dl_blind0", shop.pull, -4.0); await _drops_it()
			elif not _wound: _by_itself = true; await _until(func(): return _wound, 9.0); _by_itself = false; _wound = true
	_hint = 0.0; await wait(.7); await _counts()

func _counts() -> void:
	var y := nine.penny; await wait(y.face_to(p.eye()) + .2); y.look = p.eye(); await tell("dl_p1", y); await wait(.5); await _numbers(9); y.look = p.eye(); await wait(.35); await tell("dl_p2", y); await wait(.6); y.look = Vector3.INF
	_unwinds = false

## Penny looks at every one of them while she counts them. many: at which one she stops.
func _numbers(many: int, who: Array = nine.all) -> void:
	var y := nine.penny; y.say("dl_pn"); _pn = Snd.play("dl_pn", _mouth_of(y), 1.0, "World", .8); _unwinds = true; var from_ := _now
	for i in many:
		await _until(func(): return _now - from_ >= float(COUNT[i]) - .12, 2.0); y.look = (who[i] as Doll).head_at() if who[i] is Doll else p.eye()
	if many < 9: await _until(func(): return _now - from_ >= float(COUNT[many]) - .06, 2.0); Snd.fade(_pn, -50.0, .03, true); y.hush()
	else: await wait(.7)
	_unwinds = false
var _pn: Snd.Voice

# ---------------------------------------------------------------- the sign

var _may_turn := false
var _sign_done := false
var _turned := 0.0
var _busy_since := 0.0
var _hint := 0.0
var _marks := {}                                 # what shines a little when you do not know what to do
func _flip() -> void:
	if _sign_done: return
	_sign_done = true; _busy_since = _now; Snd.play("dl_sign", shop.sign_, 0.0, "World", .8); tween(.7, func(v): shop.sign_.rotation.y = PI * (1.0 - v), 0.0, 1.0, Tween.TRANS_BACK, Tween.EASE_OUT); await wait(.7)
func _signs(_dt: float) -> void:
	if not _may_turn or _sign_done: return
	for h in p.hands:
		if not h.seen: continue
		var q := h.grip(); var tip := h.shown[9]; var c := shop.sign_.global_position + Vector3(0, -.11, 0)
		for at: Vector3 in [q, tip]:
			if absf(at.x - c.x) < .11 and absf(at.y - c.y) < .15 and absf(at.z - c.z) < .18: h.buzz(.3, .05); _flip(); return

# ---------------------------------------------------------------- the blind

var _may_pull := false
var _blind_done := false
var _puller: Hand
var _pull_off := 0.0
var _rasp := 0.0
func _pull_at() -> Vector3: return shop.pull.global_position + Vector3(0, -.065, 0)
func _blinds(dt: float) -> void:
	if not _may_pull: return
	if _puller == null:
		if _blind_done: return
		for h in p.hands:
			if h.seen and h.holding() and not _full(h) and h.grip().distance_to(_pull_at()) < .115: _puller = h; _pull_off = _pull_at().y - _wrist(h).y; h.clasp = Grasp.fingers("knob"); h.buzz(.35, .05); _busy_since = _now; Snd.play("dl_blind0", shop.pull, -14.0, "World", .8); break
		return
	var h := _puller; var want := _wrist(h).y + _pull_off
	if not h.holding() or _wrist(h).distance_to(_pull_at()) > .42: _let_go_blind(); return
	var was := shop.down; var to := (DollShop.BLIND.y - .075 - want) / DollShop.LONG; if to > was and not _blind_done: shop.down = minf(to, was + dt * 1.6); _busy_since = _now
	_rasp += shop.down - was
	if _rasp > .085: _rasp = 0.0; Snd.play("dl_blind%d" % (randi() % 3), shop.pull, -5.0, "World", .8, randf_range(.95, 1.08)); h.buzz(.25, .05)
	_hold_at(h, _pull_at())
	if shop.down > .90 and not _blind_done: _drops_it()
func _drops_it() -> void:
	_blind_done = true; _busy_since = _now; var was := shop.down; if was < .8: Snd.play("dl_blind1", shop.pull, 0.0, "World", .9)
	var sec := maxf((1.0 - was) * .9, .12); tween(sec, func(v): shop.down = v, was, 1.0, Tween.TRANS_QUAD, Tween.EASE_IN); await wait(sec); Snd.play("dl_blind_end", shop.pull, 0.0, "World", .9)
	if _puller: _puller.buzz(.6, .06); _let_go_blind()
func _let_go_blind() -> void: _free(_puller); _puller = null

# ---------------------------------------------------------------- Penny and her key

var _may_wind := false
var _wound := false
var _by_itself := false
var _unwinds := false
var _winder: Hand
var _turns := 0.0                                # how far she is wound up, radians
var _click := 0.0
var _roll := 0.0
var _twist := 0.0
var _key_v: Snd.Voice
const ALL := 9.4
func _winds(dt: float) -> void:
	var key := shop.key; var way := 0.0
	if _winder == null and _may_wind and not _wound:
		for h in p.hands:
			if h.seen and h.holding() and not _full(h) and h.grip().distance_to(key.global_position) < .125: _winder = h; _roll = _rolled(h); h.clasp = Grasp.fingers("knob"); h.buzz(.35, .05); _busy_since = _now; break
	if _winder:
		var h := _winder; var r := _rolled(h); _twist = lerpf(_twist, wrapf(r - _roll, -PI, PI) / maxf(dt, .001), 1.0 - exp(-dt * 14.0)); way = (clampf((absf(_twist) - .35) * 1.6, 0.0, 4.6) + .9) * dt; _roll = r; _busy_since = _now
		if not h.holding() or _wrist(h).distance_to(key.global_position) > .34 or _wound: _free(h); _winder = null
		else: _hold_at(h, key.global_position - key.global_basis.z * .012)
	if _by_itself: way = dt * 1.9
	if way > 0.0 and not _wound:
		_turns += way; _click += way; key.rotate_object_local(Vector3.BACK, way)
		if _click > 1.15:
			_click = 0.0; Snd.play("dl_wind%d" % (randi() % 3), key, -3.0, "World", .7, randf_range(.95, 1.06)); if _winder: _winder.buzz(.4, .05)
		if _turns > ALL: _wound = true; Snd.play("dl_wound", key, 0.0, "World", .8); if _winder: _winder.buzz(.8, .10); _free(_winder); _winder = null
	if _unwinds: key.rotate_object_local(Vector3.BACK, -dt * 3.2)
	if _unwinds and _key_v == null: _key_v = Snd.play("dl_key_loop", key, -9.0, "World", .8)
	elif not _unwinds and _key_v != null: Snd.fade(_key_v, -40.0, .12, true); _key_v = null
## How far a hand is turned round the way the key points.
func _rolled(h: Hand) -> float: var k := shop.key.global_basis.orthonormalized(); var u := h.frame(h.real).basis.x; return atan2(u.dot(k.y), u.dot(k.x))

# ================================================================ 2. One falls

func _falls() -> void:
	await wait(1.6); shop.gram.die(); await wait(11.0); tween(3.0, func(v): shop.swing = v, .004, .012); await _until(func(): return shop.gram.over, 14.0)
	# Nothing but the clock.
	await wait(2.6); var d := nine.all[Nine.ROSE]; await _until(func(): return _off_sight(d.global_position + Vector3(0, .25, 0)) > .75, 5.0)
	d.wear("doll_rose_broken"); await wait(d.fall(Vector3.RIGHT, .15)); _may_carry = d; p.pulse = 74.0; var since := _now; var had := false
	while _now - since < (22.0 if not had else 30.0) and not _home_again:
		if _carrier and not had: had = true; since = _now
		await Clock.frame
	_may_carry = null
	if not _home_again:                                                      # the light goes for a moment, and she is back in her place
		if _carrier: _free(_carrier); _carrier = null
		await _blinks(.35, func() -> void: nine.home(d))
	await wait(.9); _watch([Nine.ROSE, Nine.FERN, Nine.BONNET, Nine.CURLS, Nine.CHESTER, Nine.SAILOR, Nine.GENT]); for i in _look_at_you: nine.all[i].quick = 30.0
	Snd.play("dl_necks", Vector3(-.6, 1.2, .6), 2.0, "World", 1.6); await wait(3.4); for i in 9: nine.all[i].quick = 9.0

var _look_at_you: Array = []                     # these follow you with their heads
var _may_carry: Doll
var _carrier: Hand
var _home_again := false
var _swing_v := Vector3.ZERO
var _last_at := Vector3.ZERO
const WAIST := .292
## You pick her up by her waist, look at her, and put her back.
func _carries(dt: float) -> void:
	var d := _may_carry
	if d == null: return
	if _carrier == null:
		if _home_again: return
		for h in p.hands:
			if h.seen and h.holding() and not _full(h) and _near_doll(h, d) < .13: _takes(h, d); break
		return
	var h := _carrier; var place: Vector3 = Nine.WHO[Nine.ROSE][4]; var at := d.global_transform * Vector3(0, WAIST, 0); _swing_v = _swing_v.lerp((at - _last_at) / maxf(dt, .001), .3); _last_at = at
	if h.holding() or not h.seen: Grasp.settle(d, h.carry() * _in_fist(h.left), dt); return
	_free(h); _carrier = null
	if d.global_position.distance_to(place) < .34: _goes_home(d)
	else: d.ground = 0.0; d.fling(_swing_v.limit_length(2.2))
func _goes_home(d: Doll) -> void:
	_home_again = true; var q: Array = Nine.WHO[Nine.ROSE]; var a := d.global_transform.orthonormalized(); var b := Transform3D(Basis(Vector3.UP, q[5]), q[4]); tween(.35, func(v): d.global_transform = a.interpolate_with(b, v)); await wait(.35); nine.home(d); Snd.play("dl_set", d, -2.0, "World", .7)
func _takes(h: Hand, d: Doll) -> void:
	_carrier = h; var hips := d.s.global_transform * d.s.get_bone_global_pose(d.s.find_bone("hips")); d.snap(Doll.STAND); d.global_transform = Transform3D(hips.basis.orthonormalized(), hips.origin) * Transform3D(Basis.IDENTITY, Vector3(0, -Doll.HIPS * d.size, 0))
	h.clasp = Grasp.round_a(.028, .026, .025); d.set_meta("off", (h.carry() * _in_fist(h.left)).affine_inverse() * d.global_transform.orthonormalized()); h.buzz(.4, .06); Snd.play("cloth0", d, -6.0, "World", .5); _last_at = d.global_position
## Upright in your fist, and she looks at you.
func _in_fist(left: bool) -> Transform3D: var s := 1.0 if left else -1.0; var b := Basis(Vector3(0, -s, 0), Vector3(s, 0, 0), Vector3(0, 0, 1)); return Transform3D(b, Grasp.middle(.028, .026) - b * Vector3(0, WAIST, 0))
func _near_doll(h: Hand, d: Doll) -> float:
	var a := d.s.global_transform * d.s.get_bone_global_pose(d.s.find_bone("hips")).origin; var b := d.head_at(); var g := h.grip(); return g.distance_to(Geometry3D.get_closest_point_to_segment(g, a + (a - b) * .4, b))

# ================================================================ 3. The telephone

func _rings() -> void:
	_ringing = true; _ring(); if not await _until(func(): return _phone == 1, 24.0): _falls_off()
	_ringing = false; _call = true; await _until(func(): return _stuck >= 1.0, 5.0); await wait(.4)
	await on_the_line("dl_g5"); await wait(1.7); await on_the_line("dl_g6"); await wait(.9)
	# The key in Penny's back starts to turn. Nobody has touched it.
	var y := nine.penny; var rose := nine.all[Nine.ROSE]; _watch([]); _hides = rose
	_unwinds = true; await wait(1.1); await _numbers(7); await wait(.55); y.look = Vector3(-1.14, 1.75, .10); await wait(.35); if rose.visible: await _blinks(.18, func() -> void: rose.visible = false)
	await tell("dl_p3", y); _hides = null; await wait(.4); await on_the_line("dl_g7"); await wait(.5); _watch([Nine.FERN, Nine.BONNET, Nine.CURLS, Nine.CHESTER, Nine.SAILOR, Nine.GENT]); await on_the_line("dl_g8"); await wait(1.0)
	Snd.play("line_end", _speaker(), -8.0, "World", _ref()); _call = false; y.look = p.eye(); await wait(2.2)

var _hides: Doll                                 # she is gone as soon as you look somewhere else
var _phone := 0                                  # 0 on the fork, 1 in your hand, 2 let go of
var _ringing := false
var _call := false
var _have := {}
var _held := 0.0
var _lost := 0.0
var _stuck := 0.0                                # on its way to your ear, 1 there
var _stuck_from := Transform3D.IDENTITY
var _side := 1.0
var _fall_v := Vector3.ZERO
func _speaker() -> Node3D: return shop.ear
func _ref() -> float: return .16 if _stuck >= 1.0 else .55
func on_the_line(id: String) -> void: Snd.play(id, _speaker(), 0.0, "World", _ref()); await wait(Snd.length(id))
func _ring() -> void:
	while _ringing: Snd.play("phone_ring", DollShop.PHONE + Vector3(0, .1, 0), -3.0, "World", 1.0); await wait(3.4)
func _ear_spot(side: float) -> Vector3: return p.cam.global_transform * Vector3(EAR.x * side, EAR.y, EAR.z)
## Nobody answers it, so it answers itself.
func _falls_off() -> void: _phone = 2; Snd.play("phone_drop", shop.ear, -2.0, "World", .8); _fall_v = Vector3.ZERO
func _phones(dt: float) -> void:
	var r := shop.ear
	if _stuck > 0.0: _on_the_ear(dt)
	else: _in_the_hand(dt)
	if _phone == 2 and _have.is_empty():                                   # it hangs over the edge of the counter by its cord
		var rest := Vector3(DollShop.PHONE.x + .10, .50, -.80); _fall_v += ((rest - r.global_position) * 26.0 - _fall_v * 2.0) * dt; r.global_position += _fall_v * dt; if r.global_position.z < -.84 and r.global_position.y < .98: r.global_position.y = .98; _fall_v.y = maxf(_fall_v.y, 0.0)
		var turn := Basis(Vector3.UP, .9 * sin(_now * .9)) * Basis(Vector3.BACK, PI * .5 + .12 * sin(_now * 2.1)); r.global_basis = Basis(r.global_basis.orthonormalized().get_rotation_quaternion().slerp(turn.get_rotation_quaternion(), 1.0 - exp(-dt * 6.0)))
	var a := shop.phone.global_transform * Vector3(-.03, .012, .058); var b := r.global_transform * Vector3(.080, 0, 0); var pts := PackedVector3Array(); var L := a.distance_to(b); var sag := sqrt(maxf(.95 * .95 - L * L, 0.0)) * .38; var out := r.global_basis.x.normalized() * .06
	for i in 16:
		var t := i / 15.0; var q := a.lerp(b, t) + Vector3(0, -4.0 * sag * t * (1.0 - t), 0) + out * smoothstep(.55, .86, t) * smoothstep(1.0, .86, t) * 1.6
		if q.z < -.875 and q.x < .80: q.y = maxf(q.y, .9375)                      # it lies on the counter, and hangs over the edge of it
		elif q.z < -.80 and q.y < .9375 and q.x < .80: q.z = lerpf(q.z, -.80, .8)
		pts.append(q)
	cord.set_shader_parameter("pts", pts)

func _in_the_hand(dt: float) -> void:
	var r := shop.ear
	for h in p.hands:
		if _have.has(h):
			var close: bool = _call and minf(r.global_position.distance_to(_ear_spot(1.0)), r.global_position.distance_to(_ear_spot(-1.0))) < .34; _held += dt
			if h.holding():
				_lost = 0.0; Grasp.settle(r, h.carry() * _receiver(h.left), dt)
				if close or _call and _held > 4.0: _to_the_ear(h)
			elif not h.seen and close: _to_the_ear(h)                              # the headset cannot see a hand beside your head
			elif not h.seen and _lost < .4: _lost += dt
			else: _drop_phone()
		elif _have.is_empty() and (_ringing or _phone > 0) and h.seen and h.holding() and not _full(h) and h.grip().distance_to(r.global_transform * Vector3(.02, 0, 0)) < .15:
			_have[h] = true; h.clasp = Grasp.round_a(.0125, .0125, .0125); r.set_meta("off", (h.carry() * _receiver(h.left)).affine_inverse() * r.global_transform.orthonormalized()); h.buzz(.4, .05); _held = 0.0; _lost = 0.0
			if _phone == 0: Snd.play("phone_up", DollShop.PHONE, 0.0)
			_phone = 1
## In your fist by its thin end, the cup past your thumb.
func _receiver(left: bool) -> Transform3D: var s := 1.0 if left else -1.0; var b := Basis(Vector3(-s, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -s)); return Transform3D(b, Grasp.middle(.0125, .0125) - b * Vector3(.030, 0, 0))
func _drop_phone() -> void:
	for h: Hand in _have: _free(h)
	_have.clear(); _stuck = 0.0; _phone = 2; Snd.play("phone_drop", shop.ear, -4.0); _fall_v = Vector3.ZERO
func _to_the_ear(h: Hand) -> void:
	var cam: Transform3D = p.cam.global_transform.orthonormalized(); var x: float = (cam.affine_inverse() * h.grip()).x; _side = (-1.0 if h.left else 1.0) if absf(x) < .05 else signf(x); _stuck = .001; _stuck_from = cam.affine_inverse() * shop.ear.global_transform.orthonormalized(); h.buzz(.2, .04)
## As long as somebody is talking it is part of your head. After that it leaves with your hand, or drops if your hand has already gone.
func _on_the_ear(dt: float) -> void:
	_stuck = minf(_stuck + dt / .28, 1.0); var cam: Transform3D = p.cam.global_transform.orthonormalized(); var x := Vector3(_side, -.34, .10).normalized(); var z := Vector3(0, 0, 1); var y := z.cross(x).normalized(); z = x.cross(y)
	shop.ear.global_transform = cam * _stuck_from.interpolate_with(Transform3D(Basis(x, y, z), Vector3((EAR.x + .012) * _side, EAR.y, EAR.z) + x * .034), smoothstep(0.0, 1.0, _stuck))
	if _call: return
	for h in _have.keys():
		var off: float = h.grip().distance_to(shop.ear.global_position)
		if not h.seen or off < .14: continue
		if h.holding() and off < .32: _stuck = 0.0; shop.ear.set_meta("off", (h.carry() * _receiver(h.left)).affine_inverse() * shop.ear.global_transform.orthonormalized())
		else: _drop_phone()

# ================================================================ 4. It gets dark

func _dark() -> void:
	_watch([]); p.pulse = 82.0; tween(1.5, func(v): shop.day = v, shop.day, 0.0); await _flicker([.05, .12, .08, .55, .05, .07, .04, .08, .06, 1.1]); shop.on = 0.0; Snd.play("lamp_click", shop.shade, -3.0, "World", 1.0); await wait(2.6)
	# There is only the street lamp now, and what stands in the window between it and the blind.
	var blue := nine.all[Nine.BLUE]; var six := nine.all[Nine.MOURNING]; var at_b: Vector3 = Nine.WHO[Nine.BLUE][4]; var at_s: Vector3 = Nine.WHO[Nine.MOURNING][4]
	_loop("street", "neon_loop", DollShop.POST, -7.0, 2.2); await _street([.10, .10, .25, .06]); shop.post = 1.0; await wait(3.0)
	await _street([.07, .5]); nine.put(blue, at_b + Vector3(-.03, 0, 0), -1.57); shop.post = 1.0; await wait(2.0)
	await _street([.06, .5]); nine.put(blue, at_b + Vector3(-.03, 0, 0), -1.57, Doll.REACH); nine.put(six, at_s + Vector3(-.03, 0, 0), -1.57); shop.post = 1.0; Snd.play("glass_tap0", Vector3(1.27, 1.2, .4), -7.0, "World", .7); await wait(1.7)
	await _street([.05, .55]); blue.visible = false; six.visible = false; Snd.play("dl_run0", Vector3(.9, .1, .3), -1.0, "World", .9); await wait(.5); shop.post = 1.0; await wait(1.9)
	# Somebody comes in.
	shop.ring(-1.0); await wait(1.5); _street([.08, .10, .05, .20, .06, 9.0]); var c := nine.all[Nine.CHESTER]; await wait(.6)
	nine.penny.visible = false; nine.put(c, Vector3(.02, .934, -1.13), PI, Doll.STAND); _shawl.visible = true; c.turned = Vector2(0, .10); c.most = 3.2; c.quick = 3.4; await tell("dl_g9", c); await wait(.5)
	_lamp(true, .50); await _until(func(): return _off_sight(c.head_at()) < .42, 6.0); await wait(1.7)
	# Her back does not move. Only the head comes round.
	c.look = p.eye(); await wait(1.9); await tell("dl_c1", c); await wait(.9); c.turned = Vector2(PI, 0); await tell("dl_g10", c); await wait(.25); _lamp(false); p.pulse = 98.0
	Snd.play("dl_run_all", Vector3(-.4, .3, .3), 2.0, "World", 1.4); await wait(.3); c.visible = false; _shawl.visible = false; c.most = 1.30; c.quick = 9.0
	for i in 9: nine.all[i].visible = false
	await wait(2.6); nine.penny.visible = true

func _lamp(on: bool, bright := 1.0) -> void:
	Snd.play("lamp_click", shop.shade, -2.0, "World", 1.0); shop.on = bright if on else 0.0
## The light goes, for so long, and comes back for so long, and so on.
func _flicker(sec: Array) -> void:
	for i in sec.size(): shop.on = 0.12 if i % 2 == 0 else 1.0; Snd.play("tube_tick", shop.shade, -14.0, "World", .8) if i % 2 == 0 else null; await wait(sec[i])
func _street(sec: Array) -> void:
	for i in sec.size(): shop.post = .9 if i % 2 == 0 else 0.0; await wait(sec[i])
func _blinks(sec: float, then: Callable) -> void:
	Snd.play("tube_tick", shop.shade, -8.0, "World", .8); var was := shop.on; var post := shop.post; shop.on = 0.0; shop.post = 0.0; await wait(sec * .5); then.call(); await wait(sec * .5); shop.on = was; shop.post = post

# ================================================================ 5. Hide and seek

var _hangs := {}                                 # who holds on to something that moves -> where that is now
var _found: Array[Doll] = []
func _seek() -> void:
	shop.post = 0.0; shop.below = 1.5; await wait(.6); await tell("dl_p4"); Snd.play("dl_run1", Vector3(-.5, .1, .5), -3.0, "World", 1.0); await wait(1.0)
	var rose := nine.all[Nine.ROSE]; var fern := nine.all[Nine.FERN]; var bonnet := nine.all[Nine.BONNET]; var curls := nine.all[Nine.CURLS]
	await _find("dl_p5", rose, func(): nine.put_looking(rose, Vector3(clampf(p.eye().x - .34, -.75, .55), 0, -.70), _under_you(), Doll.CROUCH))
	Snd.play("dl_run0", Vector3(-.7, .6, .2), -2.0, "World", .9); await wait(.7)
	await _find("dl_p6", fern, func(): _leans(fern, Vector3(-1.005, 1.345, clampf(p.eye().z - .06, -.50, .60)), PI * .5, .66))
	Snd.play("dl_clack1", DollShop.LAMP, -4.0, "World", .8); shop.swing = .10; await wait(.8)
	await _find("dl_p7", bonnet, func():
		var f := -p.cam.global_basis.z; f.y = 0.0; var at := Vector3(p.eye().x, 2.575, maxf(p.eye().z, -.40)) + f.normalized() * .27; nine.put_looking(bonnet, at + Vector3(0, -.64, 0), _under_you()); _hangs[bonnet] = func() -> Vector3: return at)
	Snd.play("dl_run2", _behind(.9), -2.0, "World", .9); await wait(.9); _hangs.erase(bonnet)
	await _find("dl_p8", curls, func(): nine.put_looking(curls, _behind(.47), _under_you(), Doll.REACH); Snd.play("dl_laugh", _behind(.40) + Vector3(0, .8, 0), -9.0, "World", .5)); shop.swing = .12
	# And now all of them, nearer every time.
	Snd.play("dl_run_all", _behind(.7), 2.0, "World", 1.2); await wait(1.1)
	for k in 3:
		_all_there([rose, fern, bonnet, curls], k); _lamp(true, .50); p.pulse = 108.0; await wait([.55, .50, .62][k]); _lamp(false); Snd.play("dl_run%d" % (k % 3), _behind(.5), -1.0, "World", .9); await wait([.75, .65, .9][k])
	for d in [rose, fern, bonnet, curls]: d.visible = false
	await wait(1.1)

func _under_you() -> Vector3: return Vector3(p.eye().x, 0, p.eye().z)
func _behind(far: float) -> Vector3: var b := p.cam.global_basis.z; b.y = 0.0; return _on_floor(p.eye() + b.normalized() * far)
## The nearest place on the floor where one of them can stand.
func _on_floor(q: Vector3) -> Vector3: return Vector3(clampf(q.x, -.78, 1.12), 0, clampf(q.z, -.72, .98 if q.x > -.30 else 1.0))
## In front of your face, wherever you are looking: on the counter, on the shelf, or round your feet. k: 0 far, 1 nearer, 2 nearly on you.
func _all_there(who: Array, k: int) -> void:
	var e := p.eye(); var yaw := rad_to_deg(p.cam.global_rotation.y); var bend: float = [0.0, .28, .62][k]; var pose: int = [Doll.STAND, Doll.REACH, Doll.REACH][k]
	if absf(yaw) < 50.0:
		for i in 4: var x: float = clampf(e.x, -.40, .20) + [-.40, -.16, .13, .42][i]; _leans(who[i], Vector3(x, .936, [-1.06, -1.00, -.95][k] + .02 * (i % 2)), clampf(e.x - x, -.5, .5), bend)
	elif yaw >= 50.0 and yaw < 145.0:
		for i in 4: var z: float = clampf(e.z, -.12, .25) + [-.45, -.15, .15, .45][i]; _leans(who[i], Vector3([-1.10, -1.05, -1.01][k], 1.345, z), PI * .5 - clampf(e.z - z, -.5, .5), bend)
	else: _ring_of(who, [.86, .66, .48][k], .5 + k * .9, pose); return
	for d: Doll in who: d.snap(pose); d.look = e
## Bent far over an edge, further than anything can stand.
func _leans(d: Doll, at: Vector3, yaw: float, by: float) -> void: nine.put(d, at, yaw, Doll.REACH if by > 0.0 else Doll.STAND); d.rotation.x = by; d.look = p.eye()
func _ring_of(who: Array, far: float, from_: float, pose: int) -> void:
	for i in who.size(): var a := from_ + TAU * i / who.size(); nine.put_looking(who[i], _on_floor(p.eye() + Vector3(sin(a), 0, cos(a)) * far * (1.0 + .12 * (i % 2))), _under_you(), pose); who[i].look = p.eye()
## Penny says where. Then the light comes on, until you have seen it.
func _find(line: String, d: Doll, there: Callable) -> void:
	await tell(line); await wait(.45); for i in _found.size(): var a := 2.4 + 1.5 * i; nine.put_looking(_found[i], _on_floor(p.eye() + Vector3(sin(a), 0, cos(a)) * (1.15 - .13 * _found.size())), _under_you()); _found[i].look = p.eye()
	there.call(); d.look = p.eye(); await wait(.10); if _hangs.has(d): await wait(.45)
	_lamp(true, .50); var seen := await _until(func(): return _off_sight(d.head_at()) < .40, 4.6)
	d.look = p.eye(); await wait(1.25 if seen else .3); _lamp(false); d.visible = false; _found.append(d); await wait(.35)

# ================================================================ 6. The boys are in the cupboard

var _door := [0.0, 0.0]                          # how far each one is open, radians
var _pushes := 0.0                               # how hard they push
var _shove := [0.0, 0.0]
var _next_shove := [0.0, 0.7]
var _kept := 0.0                                 # how long you have kept it shut
var _loose := 0.0
func _boys() -> void:
	_found.clear(); shop.on = 0.0; await wait(.5); _lamp(true); shop.swing = .02; nine.penny.look = Vector3(-.84, 1.2, 1.13); await wait(1.6)
	var a := nine.all[Nine.SAILOR]; var b := nine.all[Nine.GENT]; nine.put(a, Vector3(-1.00, .135, 1.345), PI, Doll.STAND); nine.put(b, Vector3(-.68, .135, 1.345), PI, Doll.STAND); a.look = p.eye(); b.look = p.eye()
	Snd.play("dl_push0", Vector3(-.84, 1.0, 1.15), 0.0, "World", 1.0); await wait(.8); await tell("dl_p9"); _pushes = 1.0; _kept = 0.0; _loose = 0.0; p.pulse = 112.0; await wait(1.2); Snd.play("dl_c2", Vector3(-.84, 1.05, 1.2), -1.0, "World", .8)
	var since := _now; await _until(func(): return _kept > 6.5 or _loose > 9.0, 24.0); var held := _kept > 6.5; _pushes = 0.0
	if held: Snd.play("dl_cab_shut", Vector3(-.84, 1.0, 1.13), 0.0, "World", 1.0); await wait(.5); a.visible = false; b.visible = false
	else: _pushes = 2.0; Snd.play("dl_cab_open", Vector3(-.84, 1.0, 1.13), 1.0, "World", 1.0); await wait(.7); _lamp(false); a.visible = false; b.visible = false; await wait(.7); _pushes = 0.0; _lamp(true)
	# It is quiet in there. He is not in there any more.
	var c := nine.all[Nine.CHESTER]; nine.put(c, Vector3(.13, .925, -.945), 0.0, Doll.BENCH_CROSS); c.look = p.eye(); await wait(1.5); Snd.play("dl_c3", c.head_at(), 1.0, "World", .8); c.say("dl_c3")
	await _until(func(): return _off_sight(c.head_at()) < .45, 5.0); await wait(1.1); _lamp(false); await wait(.25); c.visible = false; await wait(.9)

const HINGE := [-1.28, -.40]
func _doors(dt: float) -> void:
	if _pushes <= 0.0 and _door[0] <= 0.0 and _door[1] <= 0.0: return
	var shut := true
	for i in 2:
		var most := 1.35; var s := 1.0 if i == 0 else -1.0; var helped := false
		for h in p.hands:
			if not h.seen: continue
			var q := h.palm(); var r: float = (q.x - float(HINGE[i])) * s
			if r < .10 or r > DollShop.DOOR_W + .06 or q.y < .15 or q.y > 2.0 or q.z > 1.20 or q.z < .55: continue
			var a := asin(clampf((1.13 - q.z - .030) / r, 0.0, 1.0)); if a < float(_door[i]) + .30: most = minf(most, a); helped = true
		_next_shove[i] -= dt
		if _next_shove[i] < 0.0 and _pushes > 0.0:
			_next_shove[i] = randf_range(.75, 1.5); _shove[i] = randf_range(.7, 1.15); Snd.play("dl_push%d" % (randi() % 3), Vector3(-.84 - .2 * s, 1.0, 1.13), -3.0 if helped else -6.0, "World", 1.0, randf_range(.92, 1.08))
			if helped: for h in p.hands: if h.seen and h.palm().z > .75: h.buzz(.65, .10)
		_shove[i] = maxf(float(_shove[i]) - dt * 2.4, 0.0); var way: float = (float(_shove[i]) * 1.5 - .16 if _pushes < 2.0 else 5.0) if _pushes > 0.0 else -3.0
		var cap := minf(most, .22 + _loose * .055 if _pushes < 2.0 else 1.25 if i == 1 else .72); _door[i] = clampf(float(_door[i]) + way * dt, 0.0, maxf(cap, 0.0)); shop.cab[i].rotation.y = float(_door[i]) * s; if float(_door[i]) > .10 or not helped: shut = false
		var d := nine.all[Nine.SAILOR + i]                                         # and small fingers come round the edge
		if d.visible and _pushes > 0.0 and _pushes < 2.0:
			var e := Vector3(float(HINGE[i]) + s * (DollShop.DOOR_W + .010) * cos(float(_door[i])), 0, 1.13 - sin(float(_door[i])) * (DollShop.DOOR_W + .010) + .02); var g: float = smoothstep(.09, .20, float(_door[i])); var hand := Vector3(e.x, .62, e.z + .05)
			d.hands_on(hand if i == 1 and g > 0.0 else Vector3.INF, hand + Vector3(0, .05, 0) if i == 0 and g > 0.0 else Vector3.INF)
	if _pushes > 0.0: _kept = _kept + dt if shut else maxf(_kept - dt * .3, 0.0); _loose = _loose if shut else _loose + dt

# ================================================================ 7. Hand in hand

var _on_hand := {}                               # who hangs on which hand
var _taken := {}                                 # and who has been pulled off, and is in the other one
var _broken: Doll
var _shook := {}
func _hangers() -> void:
	var six := nine.all[Nine.MOURNING]; var blue := nine.all[Nine.BLUE]; await tell("dl_p10"); await wait(.5); var who: Hand = p.hands[0] if p.hands[0].seen or not p.hands[1].seen else p.hands[1]; var other: Hand = p.hands[1] if who.left else p.hands[0]
	_climbs_on(six, who); await wait(.9); _lamp(true); p.pulse = 118.0; await wait(3.6)
	if _broken == null: Snd.play("dl_laugh", _behind(.6), -5.0, "World", .8); await wait(.6); _climbs_on(blue, other)
	await _until(func(): return _broken != null, 18.0)
	if _broken == null: for d in _on_hand.keys(): _off_she_goes(d, Vector3(.3, .2, -.4))
	await _until(func(): return _broken != null, 4.0)
	for d in _on_hand.keys(): if d != _broken: _off_she_goes(d, Vector3(-.2, 0, -.3))
	p.pulse = 90.0; await wait(1.2)

func _hand_spot(h: Hand) -> Vector3: return h.grip() + Vector3(0, -.025, 0) if h.seen else p.cam.global_transform * Vector3(-.20 if h.left else .20, -.42, -.34)
func _climbs_on(d: Doll, h: Hand) -> void:
	var at := _hand_spot(h); nine.put_looking(d, at + Vector3(0, -.66, 0), _under_you()); _on_hand[d] = h; _shook[d] = 0.0; Snd.play("dl_grab", d, 1.0, "World", .7); h.buzz(1.0, .22); d.look = p.eye(); d.ground = 0.0
	if not d.done.is_connected(_landed.bind(d)): d.done.connect(_landed.bind(d))
func _hands_full(dt: float) -> void:
	for d: Doll in _on_hand.keys():
		var h: Hand = _on_hand[d]; var at := _hand_spot(h); d.hold_on(at); d.look = p.eye(); if h.seen and randf() < dt * 3.0: h.buzz(.22, .06)
		_shook[d] = maxf(float(_shook[d]) + (dt * 1.0 if h.seen and h.speed > 1.7 else -dt * .5), 0.0)
		if float(_shook[d]) > .34: _off_she_goes(d, h.speed * -p.cam.global_basis.z * .5); continue
		for o in p.hands:
			if o == h or not o.seen or not o.holding() or _taken.has(o): continue
			if _near_doll(o, d) < .15: _on_hand.erase(d); _taken[o] = d; _grabs(o, d); break
	for o: Hand in _taken.keys():
		var d: Doll = _taken[o]; var at := d.global_transform * Vector3(0, WAIST, 0); _swing_v = _swing_v.lerp((at - _last_at) / maxf(dt, .001), .35); _last_at = at
		if o.holding() or not o.seen: Grasp.settle(d, o.carry() * _in_fist(o.left), dt); if randf() < dt * 6.0: o.buzz(.25, .04)
		else: _taken.erase(o); _free(o); d.ground = 0.0; d.fling(_fits(at, _swing_v * 1.15 if _swing_v.length() > .5 else Vector3(0, 0, -.3)))
func _grabs(o: Hand, d: Doll) -> void:
	var hips := d.s.global_transform * d.s.get_bone_global_pose(d.s.find_bone("hips")); d.snap(Doll.REACH); d.global_transform = Transform3D(hips.basis.orthonormalized(), hips.origin) * Transform3D(Basis.IDENTITY, Vector3(0, -Doll.HIPS * d.size, 0)); o.clasp = Grasp.round_a(.028, .026, .025); d.set_meta("off", (o.carry() * _in_fist(o.left)).affine_inverse() * d.global_transform.orthonormalized()); o.buzz(.6, .08); Snd.play("dl_clack0", d, -2.0, "World", .6); _last_at = d.global_transform * Vector3(0, WAIST, 0)
func _off_she_goes(d: Doll, v: Vector3) -> void: _on_hand.erase(d); d.ground = 0.0; d.fling(_fits(d.head_at(), v))
## As fast as you threw her, but she comes down in the room.
func _fits(at: Vector3, v: Vector3) -> Vector3:
	v = v.limit_length(3.2); v.y = minf(v.y, 1.6); var sec := (v.y + sqrt(v.y * v.y + 19.6 * maxf(at.y - .1, .1))) / 9.8 + .12
	for k in 10:
		var q := at + Vector3(v.x, 0, v.z) * sec; if q.x > -.72 and q.x < 1.05 and q.z > -.66 and q.z < .92: break
		v.x *= .75; v.z *= .75
	return v
func _landed(what: String, d: Doll) -> void:
	if what != "drop" or _broken != null or _on_hand.has(d): return
	_broken = d; _breaks(d)

## The first one that hits the floor: her head goes in pieces, and one of her eyes rolls back to you.
var _bits: Array = []                            # [node, speed, spin, how thick, still]
func _breaks(d: Doll) -> void:
	var at := d.head_at(); Snd.play("dl_smash", at, 3.0, "World", 1.0); d.s.set_bone_pose_scale(d.s.find_bone("head"), Vector3.ONE * .001); for h in p.hands: h.buzz(.5, .1)
	var r := RandomNumberGenerator.new(); r.randomize()
	for i in 18:
		var m := Build.mesh(self, _shards[i % _shards.size()], at + Vector3(r.randf_range(-.03, .03), r.randf_range(.0, .05), r.randf_range(-.03, .03)), _china if i % 6 else _hair); m.scale = Vector3.ONE * r.randf_range(.55, 1.25); m.basis = Basis(Vector3(r.randf() - .5, r.randf() - .5, r.randf() - .5).normalized(), r.randf() * TAU) * Basis.from_scale(m.scale)
		_bits.append([m, Vector3(r.randf_range(-1, 1), r.randf_range(.3, 1.5), r.randf_range(-1, 1)) * .8, Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)) * 14.0, .004, false])
	var to := (_under_you() - at) * Vector3(1, 0, 1); _eye_ball.global_position = Vector3(at.x, .013, at.z); _eye_ball.visible = true; _eye_v = to.normalized() * sqrt(2.0 * .16 * maxf(to.length() - .24, .05))
var _shards: Array[ArrayMesh] = []
var _china := StandardMaterial3D.new()
var _hair := StandardMaterial3D.new()
var _eye_ball: MeshInstance3D
var _eye_v := Vector3.ZERO
func _pieces(dt: float) -> void:
	for b: Array in _bits:
		if b[4]: continue
		var m: MeshInstance3D = b[0]; b[1] += Vector3(0, -9.8 * dt, 0); m.global_position += b[1] * dt; var w: Vector3 = b[2]; if w.length() > .01: m.global_basis = Basis(w.normalized(), w.length() * dt) * m.global_basis
		if m.global_position.y < float(b[3]):
			m.global_position.y = b[3]; b[1] = (b[1] as Vector3) * Vector3(.55, -.28, .55); b[2] = w * .5
			if absf((b[1] as Vector3).y) < .22: b[4] = true; var s := m.global_basis.get_scale(); m.global_basis = Basis(Vector3.UP, randf() * TAU) * Basis(Vector3.RIGHT, 0.0 if randf() < .6 else PI) * Basis.from_scale(s)
	if _eye_ball.visible and _eye_v.length() > .004:
		_eye_ball.global_position += _eye_v * dt; var ax := Vector3.UP.cross(_eye_v.normalized()); _eye_ball.global_basis = Basis(ax, _eye_v.length() * dt / .013) * _eye_ball.global_basis; _eye_v = _eye_v.move_toward(Vector3.ZERO, .16 * dt)
		if _eye_v.length() <= .004: var z := (p.eye() - _eye_ball.global_position).normalized(); var x := Vector3.UP.cross(z).normalized(); var a := _eye_ball.global_basis.get_rotation_quaternion(); var b := Basis(x, z.cross(x), z).get_rotation_quaternion(); tween(.5, func(v): _eye_ball.global_basis = Basis(a.slerp(b, v)))
	elif _eye_ball.visible and _stares: _eye_ball.look_at(p.eye(), Vector3.UP, true)
var _stares := false

# ================================================================ 8. Eight

func _eight() -> void:
	if _broken == null: _broken = nine.all[Nine.MOURNING]; nine.put(_broken, Vector3(.35, 0, -.45), .6, Doll.FLAT); _breaks(_broken); await wait(1.0)
	_stares = true; var left: Array[Doll] = []
	for d in nine.all: if d != _broken: left.append(d)
	await _blinks(.7, func() -> void:
		var spots := [Vector3(-.62, 0, -.52), Vector3(-.76, 0, .02), Vector3(-.60, 0, .62), Vector3(1.05, 0, -.38), Vector3(1.10, 0, .22), Vector3(.95, 0, .72), Vector3(.35, 0, .88), Vector3(-.28, 0, .90)]
		for i in left.size():
			var at: Vector3 = spots[i]; var off := at - _under_you()
			if off.length() < .62: at = _on_floor(_under_you() + off.normalized() * .70)
			nine.put_looking(left[i], at, _under_you()); left[i].look = _broken.global_position)
	nine.penny.look = _broken.global_position; await wait(2.8); for d in left: d.quick = 30.0
	Snd.play("dl_necks", p.eye() + Vector3(0, -.8, .5), 3.0, "World", 1.4); for d in left: d.look = p.eye()
	nine.penny.look = p.eye(); await wait(1.3); await tell("dl_p11"); await wait(1.3); await tell("dl_p12"); await wait(.7)
	# They do not hide it any more.
	for d in left: d.quick = 9.0
	tween(4.0, func(v): shop.on = v, 1.0, .42); p.pulse = 126.0; p.breathing = true; var crowd := Snd.play("dl_crowd_loop", p.eye() + Vector3(0, -1.0, .3), -4.0, "World", 1.2)
	for i in left.size(): var d := left[i]; var off := (d.global_position - _under_you()).normalized(); d.step_to([_under_you() + off * (.31 + .05 * (i % 2))], .13 + .03 * (i % 3))
	await wait(2.0); Snd.play("dl_laugh_all", p.eye() + Vector3(0, -.9, 0), 0.0, "World", 1.2); await wait(2.4)
	for h in p.hands: h.buzz(1.0, .3)
	Snd.play("dl_grab", p.eye() + Vector3(0, -.8, -.2), 2.0, "World", .8); for d in left: d.look = p.eye()
	p.walls = Callable(); p.limits = AABB(); var low := maxf(p.eye().y - .60, .0); var gone_ := [0.0]
	tween(2.6, func(v): p.slide_by(Vector3(0, gone_[0] - v, 0)); gone_[0] = v, 0.0, low, Tween.TRANS_BOUNCE, Tween.EASE_OUT); for k in 3: await wait(.62); Snd.play("dl_grab", p.eye() + Vector3(randf_range(-.3, .3), -.3, -.2), 1.0, "World", .8); for h in p.hands: h.buzz(.8, .15)
	# Two small hands, from behind.
	await wait(.55); var c := nine.all[Nine.CHESTER]; Snd.play("dl_c3", p.eye() + p.cam.global_basis.z * .16, -2.0, "World", .3); _covers = c; c.visible = true; await wait(.75); p.tween_lids(1.0, 0.0, .16); await wait(.2); _black = 1.0; _covers = null; Snd.fade(crowd, -50.0, .5, true); p.breathing = false; for d in nine.all: nine.home(d)
var _covers: Doll

# ================================================================ 9. On her knee

const K := 2.2
const LAP := Vector3(-.24, 1.13, -1.57)          # where your eyes are then, in the shop
func _to(v: Vector3) -> Vector3: return world.global_transform * v
func _larger(eye: Vector3, gaze: Vector3) -> void: world.transform = Transform3D(Basis.from_scale(Vector3.ONE * K), eye - eye * K); shop.large = K; p.place(eye, gaze, Vector3.UP); p.limits = AABB(eye - Vector3(.32, .30, .32), Vector3(.64, .55, .64)); p.walls = Callable(); for h in p.hands: h.walls = Callable()

func _knee() -> void:
	_black = 1.0; p.lids(0.0); shop.on = 0.0; p.pulse = 64.0; for l in ["street"]: if _loops.has(l): Snd.fade(_loops[l], -40.0, 1.0, true)
	await wait(2.2); Snd.play("dl_saw", null, -6.0, "Body"); await wait(4.6); await _in_the_dark("dl_p13", Vector3(.3, 0, -.3)); await wait(.3); Snd.play("dl_sand", null, -7.0, "Body"); await wait(3.2); await _in_the_dark("dl_c4", Vector3(-.4, .1, -.2)); await wait(.4); Snd.play("dl_brush", null, -4.0, "Body"); var box := Snd.play("dl_tune_slow", p.eye() + Vector3(.8, 0, -1.0), -9.0, "World", 1.0)
	for d in nine.all: nine.home(d)
	for b: Array in _bits: (b[0] as Node3D).visible = false
	_eye_ball.visible = false; if _broken == null: _broken = nine.all[Nine.MOURNING]
	_broken.visible = false; nine.penny.rotation.y = 0.0; nine.penny.look = Vector3.INF; _phone = 0; _have.clear(); shop.hang_up(); shop.swing = .004
	# You are on her knee, and everything is twice as large as it was.
	shop.under.position = Vector3(-.55, 1.50, -1.70); shop.below = .55; _larger(LAP + Vector3(0, -.12, 0), Vector3.BACK); for h in p.hands: h.wooden(1.0)
	gran.be("stand", DollShop.STOOL * Vector3(1, 0, 1) + Vector3(0, .13, 0), 0.0); gran.sit(true); gran.hold(_to(Vector3(-.30, .78, -1.62)), Vector3.BACK); gran.look_to(p.eye()); gran.lean_to(_to(LAP + Vector3(.13, .02, -.02)))
	shop.on = 1.0; shop.day = 0.0; shop.post = .5; for i in 9: nine.all[i].most = 1.5
	await wait(2.4); Snd.play("dl_g11", gran.head, 1.0, "World", 1.4); gran.says("dl_g11"); await wait(Snd.length("dl_g11") - .5); Snd.fade(box, -40.0, 1.5, true)
	_black = 0.0; Snd.play("dl_lids", null, 0.0, "Body"); p.lids(1.0); p.pulse = 0.0; await wait(2.8)
	gran.says("dl_g12"); Snd.play("dl_g12", gran.head, 1.0, "World", 1.4); await wait(.8); var up := [0.0]; tween(1.7, func(v): p.slide_by(Vector3(0, v - up[0], 0)); up[0] = v, 0.0, .12 * K); gran.lean_to(Vector3.INF); await wait(1.0); Snd.play("dl_clack2", null, -8.0, "Body"); await wait(2.4)
	for d in nine.all: d.look = p.eye()
	gran.look_to(p.eye()); await tell("dl_g13", gran, 1.0, 1.4); await wait(.9)
	# You do not want to. Your mouth does it.
	Snd.play("dl_jaw0", null, -4.0, "Body"); await wait(.22); Snd.play("dl_me", null, 0.0, "Body"); for k in 3: await wait(.33); Snd.play("dl_jaw%d" % k, null, -9.0, "Body"); for h in p.hands: h.buzz(.2, .04)
	await wait(1.4)
	_mirror_on = true; shop.mirror.visible = true; gran.mirror = shop.mirror; var e := world.global_transform.affine_inverse() * p.eye(); _glass_at = e + Vector3(.02, -.045, .27); gran.raise_mirror(_to(_glass_at), (p.eye() - _to(_glass_at)).normalized()); await wait(1.2)
	await tell("dl_g14", gran, 1.0, 1.4); await wait(1.6); gran.raise_mirror(Vector3.INF); await wait(.9); _mirror_on = false
	await tell("dl_g15", gran, 1.0, 1.4); await wait(.4); var who: Array = []; for d in nine.all: if d != _broken: who.append(d)
	who.append(null); nine.penny.most = 3.2; await _numbers(9, who); await wait(.5); nine.penny.look = p.eye(); await tell("dl_p2", nine.penny, 1.0, 1.4); await wait(.9)
	tween(1.0, func(v): _black = v, 0.0, 1.0); await wait(1.3)
var _mirror_on := false
var _glass_at := Vector3.ZERO
func _in_the_dark(id: String, off: Vector3) -> void: Snd.play(id, p.eye() + off, 0.0, "World", .5); await wait(Snd.length(id))

# ================================================================ 10. The empty place

const SHELF := Vector3(-1.10, 1.83, .10)
func _shelf() -> void:
	_black = 1.0; p.lids(1.0); shop.mirror.visible = false; _me.visible = false; nine.penny.most = 1.3; nine.penny.look = Vector3.INF; nine.penny.rotation.y = _AWAY; for d in nine.all: nine.home(d); d.look = Vector3.INF
	if _broken == null: _broken = nine.all[Nine.MOURNING]
	# You have her place. She has the place of the one that you broke.
	var rose := nine.all[Nine.ROSE]; var w: Array = Nine.WHO[nine.of(_broken)]; nine.put(rose, w[4], w[5]); _broken.visible = false; var fern := nine.all[Nine.FERN]; fern.position = Vector3(-1.13, 1.34, -.25)
	shop.under.position = Vector3(.05, .86, -.40); shop.below = .30; _larger(SHELF, Vector3.RIGHT); for h in p.hands: h.wooden(1.0)
	shop.day = .95; shop.post = 0.0; shop.on = 1.0; shop.down = .30; shop.sign_.rotation.y = PI; shop.gram.play(150.0, LOUD + 2.0); _loop("clock", "dl_clock_loop", _to(CLOCK), -17.0, 2.4)
	gran.be("stand", Vector3(.36, 0, -.48), -.30); gran.look_to(_to(Vector3(.12, 1.62, .34))); gran.rest_hands(true); _helper(); tween(1.6, func(v): _black = v, 1.0, 0.0); await wait(2.6)
	gran.gesture("count", 3); await tell("dl_g3", gran, 2.0, 2.0); await wait(1.0); gran.look_to(_to(SHELF)); await wait(1.4); gran.look_to(Vector3.INF); shop.gram.die(); await wait(7.0)
	# Somebody next to you has had enough of it.
	fern.quick = 5.0; fern.look = p.eye(); await wait(2.6); Snd.play("dl_laugh", fern.head_at(), 0.0, "World", .8); await wait(1.7); Snd.play("dl_grab", p.eye() + Vector3(-.2, -.2, 0), 2.0, "World", .5); for h in p.hands: h.buzz(1.0, .2)
	p.limits = AABB(); var v := Vector3(1.1, 0, 0); var low := .16 * K + world.global_position.y; var t := 0.0
	while p.eye().y > low and t < 1.6: var dt := get_process_delta_time(); t += dt; v.y -= 9.8 * dt; p.slide_by(v * dt); await Clock.frame
	_black = 1.0; shop.gram.hush(); Snd.play("dl_smash", null, 4.0, "Body"); for h in p.hands: h.buzz(1.0, .5)
	for l in _loops: Snd.fade(_loops[l], -40.0, .1, true)
	await wait(3.4)
## Somebody new is helping her now.
var helper := Him.new()
func _helper() -> void: helper.be("stand", Vector3(.10, 0, .34), PI - .22); helper.stare = false; helper.nod = .06
func _his(id: String) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://episodes/no_strings_attached/gran.gdshader")
	for k: String in ["a", "n", "r"]: m.set_shader_parameter("tex_" + k, load("res://art/%s_%s.png" % [id, k]))
	return m

# ================================================================ what goes on all the time

func _process(dt: float) -> void:
	if world == null: return
	_now += dt; p.dark(_black); env.ambient_light_color = Color(.026, .024, .030) + Color(.059, .044, .025) * shop.on + Color(.050, .040, .042) * shop.day
	if gran.pose != "": gran.light(lerpf(.45, 1.0, maxf(shop.on, shop.day)), shop.lamp.global_position, shop.on)
	_signs(dt); _blinds(dt); _winds(dt); _carries(dt); _phones(dt); _doors(dt); _hands_full(dt); _pieces(dt); _glints()
	for i: int in _look_at_you: nine.all[i].look = p.eye()
	for d: Doll in _hangs: d.hold_on((_hangs[d] as Callable).call())
	if _hides and _hides.visible and _off_sight(_hides.head_at()) > .95: _hides.visible = false
	if _covers:
		var c := p.cam.global_transform.orthonormalized(); var b := c.basis; var d := _covers; d.global_transform = Transform3D(Basis(-b.x, b.y, -b.z), c.origin - b.y * .50 + b.z * .20); d.look = Vector3.INF; d.hands_on(c * Vector3(-.034, .0, -.075), c * Vector3(.034, .0, -.075))
	if _mirror_on: _reflect()

func _glints() -> void:
	var g := _hint * (.16 + .13 * sin(_now * 3.0))
	for k: String in _marks: (_marks[k] as ShaderMaterial).set_shader_parameter("glint", g if not {"sign": _sign_done, "pull": _blind_done, "key": _wound}[k] else 0.0)

## In the mirror there is somebody made of wood. He looks where you look.
var _me: Doll
var _me_mats: Array[ShaderMaterial] = []
func _reflect() -> void:
	var g := shop.mirror.global_transform; var n := g.basis.z.normalized(); g.origin += n * .0046 * K; var o := g.origin; var c := p.cam.global_transform.orthonormalized(); var b := Basis(-c.basis.x, c.basis.y, -c.basis.z) * Basis.from_scale(Vector3.ONE * K); var top := Doll.HEAD.y * _me.size
	var t := Transform3D(b, c.origin - b * Vector3(0, top + .02, -.02)); var m := Basis(Vector3(1 - 2 * n.x * n.x, -2 * n.x * n.y, -2 * n.x * n.z), Vector3(-2 * n.x * n.y, 1 - 2 * n.y * n.y, -2 * n.y * n.z), Vector3(-2 * n.x * n.z, -2 * n.y * n.z, 1 - 2 * n.z * n.z)); var r := Transform3D(m, 2.0 * o.dot(n) * n)
	_me.global_transform = r * t; _me.visible = true
	for q in _me_mats: q.set_shader_parameter("glass", g.orthonormalized().affine_inverse()); q.set_shader_parameter("wide", .0738 * K); q.set_shader_parameter("lamp", r * shop.lamp.global_position)

# ---------------------------------------------------------------- small things

func tell(id: String, who: Node3D = null, vol := 1.0, ref := 1.0) -> void:
	if who == null: who = gran if id.begins_with("dl_g") else nine.penny
	if who is Gran: (who as Gran).says(id); Snd.play(id, (who as Gran).head, vol, "World", ref)
	else: (who as Doll).say(id); Snd.play(id, _mouth_of(who), vol, "World", ref * .8)
	await wait(Snd.length(id))
func _mouth_of(d: Doll) -> Vector3: return d.head_at() + d.face() * .04
func _watch(who: Array) -> void:
	for i: int in _look_at_you: if not who.has(i): nine.all[i].look = Vector3.INF
	_look_at_you = who
## How far something is from the middle of what you see, radians.
func _off_sight(at: Vector3) -> float: return (-p.cam.global_basis.z).angle_to(at - p.eye())
func _wrist(h: Hand) -> Vector3: return h.real[0]
## Holding on to a small thing that does not come along.
func _hold_at(h: Hand, at: Vector3) -> void: var b := h.frame(h.real).basis; h.pinned = Transform3D(b, at - b * Grasp.middle(KNOB, KNOB))
func _free(h: Hand) -> void: if h != null: h.clasp = PackedVector3Array(); h.pinned = null
func _full(h: Hand) -> bool: return h == _carrier or h == _puller or h == _winder or _have.has(h) or _taken.has(h)
func _until(f: Callable, sec: float) -> bool:
	var end := _now + sec
	while not f.call():
		if _now > end: return false
		await Clock.frame
	return true
func _loop(n: String, id: String, at, vol: float, ref := 1.0) -> void:
	if _loops.has(n): Snd.stop(_loops[n])
	_loops[n] = Snd.play(id, at, vol, "World", ref)

# ================================================================ building it

func _walls() -> void:
	_head_room.rooms.assign([AABB(Vector3(-.96, 0, -.885), Vector3(2.26, DollShop.TALL, 2.02)), AABB(Vector3(-.96, 1.10, -1.42), Vector3(2.0, 1.5, 1.0))])
	_hand_room.rooms.assign([AABB(Vector3(-1.30, 0, -2.35), Vector3(2.60, DollShop.TALL, 3.90)), AABB(Vector3(1.0, 0, -.86), Vector3(.345, 2.08, .80)), AABB(Vector3(1.0, .662, .16), Vector3(.62, 1.43, 1.08))])
	for r: Solid in [_head_room, _hand_room]: r.block(Vector3(-1.31, -.1, -1.44), Vector3(.77, .934, -.885)); r.block(Vector3(-.27, -.1, 1.17), Vector3(.99, .46, 1.56))
	for y: float in DollShop.BOARDS: _hand_room.block(Vector3(-1.31, y - .026, -.85), Vector3(-.985, y, .82))
	_hand_room.block(Vector3(-1.28, .10, 1.105), Vector3(-.40, 2.0, 1.56))

func _build() -> void:
	var we := WorldEnvironment.new(); env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(.13, .105, .095); env.ambient_light_energy = 1.0; we.environment = env; add_child(we)
	world = Node3D.new(); add_child(world); shop = DollShop.new(); world.add_child(shop); shop.setup(); nine = Nine.new(); world.add_child(nine); nine.setup(); nine.lit(Color(1, .7, .45) * .5); gran = Gran.new(); world.add_child(gran); gran.setup_gran(p); for h in gran.hands: h.shades(false)
	world.add_child(helper); helper.setup(p, _his, "wes", "res://episodes/no_strings_attached/says.json", Color(.50, .36, .29), ""); for h in helper.hands: h.shades(false)
	helper.gone()
	var dark := Mat.plain(Color(.055, .030, .020), .7); Build.box(world, Vector3(-.28, .445, -1.395), Vector3(2.04, .88, .02), dark)                 # the back of the counter, which you only see from her knee
	# the key goes into her back, between the shoulders
	var y := nine.penny; var on := BoneAttachment3D.new(); y.s.add_child(on); on.bone_name = "chest"; shop.key.reparent(on, false); var k := 1.0 / y.size; var chest := y.s.get_bone_global_rest(y.s.find_bone("chest")); shop.key.transform = Transform3D(chest.basis.inverse() * Basis(Vector3.UP, PI) * Basis.from_scale(Vector3.ONE * k), chest.affine_inverse() * Vector3(0, .93, -.080)); y.rotation.y = _AWAY
	for q in [["sign", shop.sign_], ["pull", shop.pull], ["key", shop.key]]: var m: ShaderMaterial = (q[1] as MeshInstance3D).material_override.duplicate(); (q[1] as MeshInstance3D).material_override = m; _marks[q[0]] = m
	cord = ShaderMaterial.new(); cord.shader = load("res://episodes/no_strings_attached/wire.gdshader"); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 60
	for i in n + 1: for s in 6: st.set_normal(Vector3.UP); st.set_uv(Vector2(s / 6.0, i / float(n))); st.add_vertex(Vector3.ZERO)
	for i in n: for s in 6: for q in [[0, s], [1, s], [0, (s + 1) % 6], [0, (s + 1) % 6], [1, s], [1, (s + 1) % 6]]: st.add_index((i + q[0]) * 6 + q[1])
	var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = cord; o.custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 4, 6)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); o.name = "cord"
	_china.albedo_color = Color(.80, .66, .58); _china.roughness = .22; _china.cull_mode = BaseMaterial3D.CULL_DISABLED; spare(_china); _hair.albedo_color = Color(.045, .030, .022); _hair.roughness = .8; _hair.cull_mode = BaseMaterial3D.CULL_DISABLED; spare(_hair); var r := RandomNumberGenerator.new(); r.seed = 11
	for i in 7: _shards.append(_shard(r))
	_eye_ball = MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = .013; sp.height = .026; sp.radial_segments = 24; sp.rings = 12; _eye_ball.mesh = sp; var em: ShaderMaterial = nine.all[Nine.MOURNING].glass.duplicate(); em.set_shader_parameter("lid", -.6); em.set_shader_parameter("iris", Color(.13, .24, .38)); _eye_ball.material_override = em; _eye_ball.visible = false; add_child(_eye_ball)
	_shawl_mat = nine.all[Nine.CHESTER].mat.duplicate(); _shawl = Build.model(nine.all[Nine.CHESTER], "doll_shawl", _shawl_mat); _shawl.scale = Vector3.ONE * nine.all[Nine.CHESTER].size; _shawl.visible = false
	for t: String in ["a", "n", "r"]: _shawl_mat.set_shader_parameter("tex_" + t, load("res://art/doll_shawl_%s.png" % t))
	_me = Doll.new(); world.add_child(_me); _me.setup("doll_dummy", "doll_me", Nine.TALL, Color(.13, .24, .38)); _me.clicks = false; _me.visible = false
	for i in 2: _me_mats.append(ShaderMaterial.new()); _me_mats[i].shader = load("res://episodes/no_strings_attached/reflected.gdshader"); _me_mats[i].set_shader_parameter("eyes", float(i)); _me_mats[i].set_shader_parameter("tex_a", load("res://art/doll_me_a.png")); _me_mats[i].set_shader_parameter("tex_r", load("res://art/doll_dummy_r.png"))
	_me.body.material_override = _me_mats[0]; for e: MeshInstance3D in _me.s.find_children("*", "MeshInstance3D", true, false): if e != _me.body: e.material_override = _me_mats[1]
var _shawl: Node3D
var _shawl_mat: ShaderMaterial
## A piece of a head: thin, a little curved, with a broken edge.
func _shard(r: RandomNumberGenerator) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := r.randi_range(4, 6); var rim: Array[Vector3] = []; var big := r.randf_range(.011, .024); var R := .045; var f := func(q: Vector2) -> Vector3: return Vector3(q.x, sqrt(maxf(R * R - q.length_squared(), 0.0)) - R + .004, q.y)
	for i in n: var a := TAU * (i + r.randf_range(-.25, .25)) / n; rim.append(f.call(Vector2(cos(a), sin(a)) * big * r.randf_range(.6, 1.25)))
	var mid: Vector3 = f.call(Vector2.ZERO)
	for i in n: for q: Vector3 in [mid, rim[i], rim[(i + 1) % n]]: st.set_normal(Vector3(q.x, R, q.z).normalized()); st.add_vertex(q)
	return st.commit()
