extends Episode
## DON'T LET IT RATTLE YOU. Ophidiophobia, about eight minutes, sitting on the floor with your legs out. What happens and why is in STORY.md.

const EYE := Vector3(0, .85, 0)
const FAR := Vector3(-1.4, 1.1, -11.0)                       # where he shouts from
const DOOR := Vector3(0, 1.10, -1.95)                       # where his voice comes from when he stands there
const STAND := Vector2(.03, -1.97)                            # and his feet
const SET := Vector3(.40, .078, -1.42)                       # the flashlight, by your feet
const SHUT := -.125                                          # the slider at the top, and as far down as it has to go
const OPEN := -.545

var camp := Camp.new()
var sn := Snakes.new()
var den := Den.new()
var maw := Maw.new()
var wes := Him.new()
var outer: OmniLight3D                                       # the moon on what comes up the bank
var _carried := false                                        # the flashlight is in his hand: where he holds it and what he shines it at
var _aim_at := Vector3.ZERO
var _aim_to := Vector3.ZERO
var env: Environment
var lamp: Node3D                                             # the flashlight: what it looks like, and its light
var beam: SpotLight3D
var lens: MeshInstance3D
var warm: OmniLight3D                                        # what comes back off the cloth
var cold: OmniLight3D
var far_lights := PackedVector4Array([Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])
var eyes: ShaderMaterial

var rattler: Snakes.Snake
var rattler_goes: Den.Goer
var big: Snakes.Snake
var cotton: Snakes.Snake
var shades: Array = []

var power := 0.0                                             # of the flashlight
var weak := 1.0
var fire := 0.0
var moon := .10
var lit := 0.0                                               # the lantern
var fear := 0.0
var _now := 0.0
var _loops := {}
var _said := 0.0
var _duck := 0.0
var _dulled := 0.0
var _pull_t := 0.0
# the zipper
var _zipping := false
var _hold: Hand
var _angry := 0.0
var _tense := 0.0
var _tooth := 0
var _idle := 0.0
var _was := {}
# the rattlesnake
var _in_bag := false
var _shake := 0.0
var _pace := 0.0                                             # how fast the rattlesnake and the big one go on
# the big one
var _big_pace := 0.0
var _coiled := false
var _tight := 0.0
var _front := 0.0
var _side := 0.0
var _heave := 0.0
var _big_look := 0.0
var _rise := Vector3.ZERO
var _near_light := 0.0
var _fill := .34
var _clear := 1.0
var _over := -9.0                                            # how far your face is into its mouth, from the tip of its nose, for a snake of size 1
var _grab := 0.0
var _walk := 0.0
var _gape := false                                           # you can see down its throat

const LATE := ["neck", "hang", "white"]                       # --from= one of these is the den, from that snake on

func run() -> void:
	_build(); await prepare()
	var order := ["", "wake", "zip", "out", "den", "leave", "root", "coil", "gulp"]; var i := maxi(order.find("den" if from in LATE else from), 0); _sit(i)
	for q in [["", _eve], ["wake", _wake], ["zip", _zip], ["out", _out], ["den", _den], ["leave", _leave], ["root", _root], ["coil", _coil], ["gulp", _gulp]]:
		if i > order.find(q[0]): continue
		if Snd.trace: print("PART %s at %.1f" % [q[0], _now])
		await q[1].call()
	p.dark(1.0); p.narrow(0.0); Snd.muffle(20000.0); Snd.duck(0.0); finished.emit()

func _build() -> void:
	var we := WorldEnvironment.new(); env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(.30, .40, .60); env.ambient_light_energy = .05; we.environment = env; add_child(we)
	add_child(camp); camp.setup(); add_child(sn); sn.setup({"viper": 3, "colubrid": 30, "python": 1, "shade": 9}); add_child(den); den.setup(camp, sn, p); add_child(maw); maw.setup(p)
	lamp = Node3D.new(); add_child(lamp); Build.model(lamp, "torch", Mat.baked("torch")); beam = SpotLight3D.new(); lamp.add_child(beam); beam.position.z = -.105; beam.spot_range = 5.0; beam.spot_angle = 58.0; beam.spot_attenuation = .28; beam.spot_angle_attenuation = .6; beam.shadow_enabled = true; beam.shadow_bias = .03; beam.shadow_normal_bias = 1.4; beam.shadow_blur = 1.2; beam.light_color = Color(1, .93, .80)
	for g: GeometryInstance3D in lamp.find_children("*", "GeometryInstance3D", true, false): g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lens = glow(lamp, Vector3(0, 0, -.108), .30, Color(1, .95, .82), 1.0); warm = _omni(3.0); cold = _omni(3.4); cold.light_color = Color(.45, .60, .85); cold.position = Vector3(0, .95, -.7); lamp.visible = false
	outer = _omni(2.1); outer.light_color = Color(.55, .70, .95); outer.position = Vector3(.30, .95, -3.05); outer.light_energy = .62
	wes.process_priority = -1; add_child(wes); wes.setup(p, _his, "wes", "res://episodes/dont_let_it_rattle_you/says.json", Color(.50, .36, .29), ""); for h in wes.hands: h.shades(false)
	eyes = ShaderMaterial.new(); eyes.shader = load("res://episodes/dont_let_it_rattle_you/eyes.gdshader"); _eyes_out_there()
	# the root, and what it really is. It has been lying there all along
	big = sn.add("python", "python", 1.1); big.lift = Vector3.ZERO; sn.lay(big, _under_path()); big.head = big.many - 2.0; big.shown = false
	rattler = sn.add("viper", "diamondback", 1.12); sn.lay(rattler, _in_the_bag()); rattler.shown = false; rattler_goes = den.own(rattler, 0.0); cotton = sn.add("viper", "cottonmouth", .74); cotton.shown = false; sn.lay(cotton, PackedVector3Array([Vector3(1.6, Camp.WATER, -3.9), Vector3(1.2, Camp.WATER, -3.2)]))
	for i in 9: _shade(i)
	# one lamp throws every shadow in here, so it may have a quarter of the picture to itself
	var vp := get_viewport(); var size := vp.positional_shadow_atlas_size; var quad := vp.positional_shadow_atlas_quad_0; vp.positional_shadow_atlas_size = 4096; vp.positional_shadow_atlas_quad_0 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1
	tree_exiting.connect(func(): vp.positional_shadow_atlas_size = size; vp.positional_shadow_atlas_quad_0 = quad)
	for s in shades: s[0].shown = false

func _his(id: String) -> ShaderMaterial:
	var q := ShaderMaterial.new(); q.shader = load("res://episodes/dont_let_it_rattle_you/wes.gdshader"); for k in ["a", "n", "r"]: q.set_shader_parameter("tex_" + k, load("res://art/%s_%s.png" % [id, k]))
	camp.wild.append(q); return q
func _omni(reach: float) -> OmniLight3D: var l := OmniLight3D.new(); add_child(l); l.omni_range = reach; l.omni_attenuation = 1.0; l.light_energy = 0.0; return l
func _eyes_out_there() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 21; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2(.030, .015); mm.mesh = q; mm.instance_count = 16
	for i in 16: var z := r.randf_range(-2.5, -4.3); var x := r.randf_range(-1.0, 1.0) * (.35 + (-z - 1.8) * .45); mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(x, maxf(Camp.land(x, z), Camp.WATER) + r.randf_range(.03, .07), z))); mm.set_instance_color(i, Color.WHITE); mm.set_instance_custom_data(i, Color(r.randf(), i / 16.0, r.randf(), 0))
	var g := MultiMeshInstance3D.new(); g.multimesh = mm; g.material_override = eyes; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; camp.parts.out.add_child(g)

# ---------------------------------------------------------------- where everything begins
func _sit(i: int) -> void:
	p.place(EYE, Vector3(0, -.16, -1), Vector3.UP); p.limits = AABB(Vector3(-.40, .70, -.32), Vector3(.80, .30, .44)); p.narrow(0.0); p.breathing = true; p.pulse = 62.0
	p.hands[0].solids = [_solid]; p.hands[1].solids = [_solid]; for h in p.hands: h.least(Color(.048, .040, .034))
	camp.root = _roots(); big.shown = false
	if i == 0: lit = 1.0; fire = 1.6; return
	lit = 0.0; fire = .18; _loop("sn_night_loop", Vector3(0, 1.0, -4.0), -9.0, .5, 4.0)
	if i >= 2: _door(1.0); _torch_down(1.0); _in_bag = true; rattler.shown = true; sn.on(rattler, _up_the_bag()); rattler.head = rattler.many - 2.0; p.dark(1.0); p.tween_dark(1.0, 0.0, 1.0)
	if i >= 3: camp.zip = OPEN; camp.spread = .115
	if i >= 4: _in_bag = false; rattler.shown = i < 5; sn.lay(rattler, _behind_you()); rattler.head = rattler.many - 2.0
	if i >= 5: for k in 24: var g := _one(k); g.s.head = g.s.many - 2.0
	if i >= 6: weak = .8; _roll(1.0); den.stopped = false; for g in den.all: g.s.shown = false; g.state = "led"
	if i >= 7: sn.on(big, _in_at_the_door()); big.head = big.many - 2.0; big.shown = true; _heave = 1.0
	if i >= 8: sn.on(big, PackedVector3Array(RING)); big.head = big.many - 2.0

func _door(v: float) -> void: camp.cloth("undone", v); camp.outside("torch", Vector3(1.0, .82, .55) * .35 * v)

# ---------------------------------------------------------------- sounds
func _loop(id: String, at = null, db := 0.0, sec := 2.0, ref := 1.5, out := "World") -> void:
	if _loops.has(id) and is_instance_valid(_loops[id].player): _to(id, db, sec); return
	var v := Snd.play(id, at, 0.0, out, ref); v.gain = -60.0; _loops[id] = v; Snd.fade(v, db, sec)
func _to(id: String, db: float, sec: float) -> void: if _loops.has(id): Snd.fade(_loops[id], db, sec)
func _level(id: String, db: float) -> void: if _loops.has(id): _loops[id].gain = lerpf(_loops[id].gain, db, .12)
func _off(id: String, sec := 1.0) -> void: if _loops.has(id): Snd.fade(_loops[id], -60.0, sec, true); _loops.erase(id)
func _all_off(sec: float) -> void: for k in _loops.keys(): _off(k, sec)
func _say(id: String, at = DOOR, pause := .7, db := 2.0, ref := 1.6) -> void: var n := Snd.length(id); _said = n; Snd.play(id, at, db, "Radio", ref); await wait(n + pause)

# ---------------------------------------------------------------- the evening before
const WES := Vector3(-.75, .55, -2.75)
func _eve() -> void:
	camp.cloth("man", Vector4(-.75, -2.75, 1, 1)); camp.outside("fire", 1.0); _loop("sn_night_loop", Vector3(0, 1.0, -4.0), -12.0, 2.0, 4.0); _loop("sn_fire_loop", Camp.FIRE, 1.0, 2.0, 1.6); p.tween_dark(1.0, 0.0, 2.6); await wait(5.0)
	await _say("s_1", WES, 1.4, 4.0); await _say("s_2", WES, 1.5, 4.0); await _say("s_3", WES, 2.2, 4.0); await _say("s_4", WES, .4, 4.0)
	var t := 0.0; while lit > .5 and t < 26.0:
		await get_tree().process_frame; t += get_process_delta_time()
		for h in p.hands: if h.seen and h.holding() and minf(h.palm().distance_to(Camp.LANTERN - Vector3(0, .05, 0)), h.grip().distance_to(Camp.LANTERN - Vector3(0, .05, 0))) < .13: Snd.play("sn_click", Camp.LANTERN, 0.0, "World", .6); h.buzz(.5, .05); lit = 0.0; break
	if lit > .5: for k in 3: lit = .35; Snd.play("sn_click", Camp.LANTERN, -9.0, "World", .6, 1.5); await wait(.08); lit = .9 - .2 * k; await wait(.12 + .1 * k)
	lit = 0.0; await wait(1.4); await _say("s_5", WES, 2.4, 4.0)
	# he gets up and goes round the fire
	camp.cloth("pose", 1.0); Snd.play("sn_step2", WES, 0.0, "World", 1.6); await wait(1.1); camp.cloth("pose", 3.0); var k := 0
	for i in 7: tween(.55, func(u: float): camp.cloth("man", Vector4(-.75 - (i + u) * .26, -2.75 - (i + u) * .05, -1, 1.0 - .08 * (i + u)))); Snd.play("sn_step%d" % (i % 5), WES - Vector3(i * .3, .5, 0), -1.0 - i, "World", 1.6); await wait(.62)
	camp.cloth("man", Vector4.ZERO); await wait(4.0); p.tween_lids(1.0, 0.0, 2.8); await wait(1.6); p.tween_dark(0.0, 1.0, 1.4); tween(1.6, func(u: float): fire = lerpf(1.6, .18, u)); _to("sn_fire_loop", -14.0, 2.0); await wait(3.5)

# ---------------------------------------------------------------- something is in there with you
func _wake() -> void:
	camp.outside("fire", .12); fire = .18; p.dark(1.0); p.lids(0.0); rattler.shown = true; _in_bag = true; _loop("sn_night_loop", Vector3(0, 1.0, -4.0), -9.0, 1.0, 4.0); _loop("sn_crawl_loop", rattler_at(), -60.0, .1, .7); await wait(1.8)
	Snd.play("sn_slide1", Vector3(0, .2, -1.3), 4.0, "World", .8, .8); await wait(1.4); p.tween_dark(1.0, 0.0, 1.0); p.tween_lids(0.0, 1.0, 3.2); await wait(4.5)
	sn.on(rattler, _up_the_bag()); _go(.05, 7.0); await wait(5.0); p.pulse = 74.0
	# a flashlight on the cloth, and then in the door
	wes.be("stand", _dry(STAND), 0.0); wes.crouch = .34; wes.bow = .80; wes.elbows[0] = Vector3(.9, -.5, -.3); wes.elbows[1] = Vector3(-.9, -.3, -.3); _carried = true; lamp.visible = true; power = 0.0; _aim_at = Vector3(.26, .78, -1.72); _aim_to = Vector3(0, .5, -.6); _reach(0.0)
	camp.cloth("beam_wide", .22); tween(1.0, func(u: float): camp.cloth("beam", Vector4(lerpf(-.62, .16, u), .62 - .06 * u, -1.52, 2.2 * smoothstep(0, .2, u)))); Snd.play("sn_step1", Vector3(0, 0, -2.0), 0.0, "World", 1.6); await wait(.7); Snd.play("sn_step3", Vector3(0, 0, -2.0), 2.0, "World", 1.6); await _say("s_6", DOOR, .3)
	Snd.play("sn_door", Vector3(0, .6, -1.6), 3.0, "World", 1.2); tween(3.0, func(u: float): _door(u); _reach(u), 0.0, 1.0, Tween.TRANS_LINEAR); await wait(1.0)
	tween(1.3, func(u: float): power = u; camp.cloth("beam", Vector4(.16, .56, -1.52, 2.2 * (1.0 - u)))); tween(2.8, func(u: float): _aim_at = Vector3(.26 - .04 * u, .78 + .08 * u, -1.72 + .06 * u); _aim_to = Vector3(.05 * sin(u * 5.0), .42 - .16 * u, -.1 - .7 * u)); await wait(2.1)
	# what he sees, and what he does with his hands while he says it
	camp.cloth("beam", Vector4.ZERO); wes.crouch = .10; wes.bow = .74; _hand(Vector3(-.17, .66, -1.80), Vector3(.25, -.7, .6), Vector3(-.4, .5, .7)); _tell("s_7"); await _say("s_7", DOOR, .5); _go(.10, 2.6); await wait(1.2); _rattle(2.4, .8); await wait(.25)
	var a0 := wes.position; wes.quick = 8.0; wes.bow = .40; _hand(Vector3(-.30, .98, -1.76), Vector3(.1, .7, .7), Vector3(-.1, .6, -.7)); tween(.30, func(u: float): wes.position = a0.lerp(_dry(STAND + Vector2(-.04, -.16)), u)); tween(.30, func(u: float): _aim_at = Vector3(.22 + .06 * u, .86 + .10 * u, -1.66 - .14 * u)); await wait(1.05); wes.quick = 3.2; p.pulse = 92.0
	wes.bow = .66; _calm(.92); _tell("s_8"); await _say("s_8", DOOR, 1.2)
	wes.held.erase(1); wes.bow = .30; wes.twist = -.55; tween(1.2, func(u: float): _aim_at = Vector3(.28, .96 + .06 * u, -1.80 - .04 * u)); _tell("s_9"); await _say("s_9", DOOR, 1.0)
	wes.twist = 0.0; var a1 := wes.position; tween(.6, func(u: float): wes.position = a1.lerp(_dry(STAND), u); _aim_at = Vector3(.28 - .06 * u, 1.02 - .16 * u, -1.84 + .18 * u)); wes.bow = .74; wes.crouch = .10; _tell("s_10"); get_tree().create_timer(3.9).timeout.connect(_shows_you); await _say("s_10", DOOR, .7); _calm(.80); _tell("s_11"); await _say("s_11", DOOR, .8)
	# he gets down, and puts it by your feet
	wes.stare = true; wes.crouch = .56; wes.bow = .80; wes.nod = -.12; _hand(Vector3(-.30, .10, -1.70), Vector3(-.1, -.35, 1.0), Vector3(0, 1.0, .35)); _tell("s_12"); _said = Snd.length("s_12"); Snd.play("s_12", DOOR - Vector3(0, .30, 0), 2.0, "Radio", 1.6); var a := lamp.transform; var b := _rest(); var f0 := _aim_at; var t0 := _aim_to
	tween(1.6, func(u: float): _aim_at = f0.lerp(SET, u) + Vector3(0, .10 * sin(u * PI), 0); _aim_to = t0.lerp(SET - b.basis.z * 1.2, u)); await wait(1.62); _carried = false; a = lamp.transform; tween(.12, func(u: float): lamp.transform = a.interpolate_with(b, u)); Snd.play("sn_torch_set", SET, 0.0); wes.held.erase(0); wes.fists.erase(0); await wait(.4); wes.held[0] = Him.wrist(true, Vector3(.20, .30, -1.74), Vector3(-.3, -.6, .7), Vector3(.5, .7, .4)); await wait(maxf(Snd.length("s_12") - 1.4, .1))
	_tell("s_13"); await _say("s_13", DOOR - Vector3(0, .30, 0), .25, 5.5); Snd.play("sn_run", Vector3(-.6, -.1, -2.6), 2.0, "World", 2.2); await _runs(); await wait(6.0)

## The ground where somebody stands.
func _dry(q: Vector2) -> Vector3: return Vector3(q.x, Camp.land(q.x, q.y), q.y)
func _tell(id: String) -> void: wes.says(id)
## His right hand, by where the wrist is, where the fingers point and where its back looks.
func _hand(at: Vector3, fingers: Vector3, back: Vector3) -> void: wes.held[1] = Him.wrist(false, at, fingers, back); wes.fists[1] = Hand.closed(.16, .28, .18, Him.REST_THUMB)
## His hand on the zipper of the door: round the arch, from the left to the right.
func _reach(u: float) -> void:
	var a := clampf(u * 1.7 / .95, 0.0, 1.0); var th := (1.0 - a) * PI; var c := cos(th); var s := sin(th); var ro := pow(pow(absf(c), 3.0) + pow(s, 3.0), -1.0 / 3.0); var x := .56 * ro * c; var y := .055 + .90 * ro * s
	var lo := .30; var hi := .999
	for i in 12:
		var m := (lo + hi) * .5
		if Camp.skin(0, m, x / Camp.W).y > y: lo = m
		else: hi = m
	var q := Camp.skin(0, lo, x / Camp.W); wes.held[1] = Him.wrist(false, q + Vector3(-.02, .02, -.150), Vector3(.15, -.12, 1.0), Vector3(-.2, 1.0, .1)); wes.fists[1] = PINCH; wes.crouch = lerpf(.40, .06, smoothstep(0.0, .45, a)) + .26 * smoothstep(.70, 1.0, a)
## Palm down, twice: easy.
func _calm(y: float) -> void:
	for k in 2: _hand(Vector3(-.20, y - .02 * k, -1.64), Vector3(.18, .06, 1.0), Vector3(-.12, 1.0, 0)); await wait(.55); _hand(Vector3(-.19, y - .10 - .02 * k, -1.63), Vector3(.18, -.10, 1.0), Vector3(-.12, 1.0, .1)); await wait(.62)
## How to take the zipper down: from here to there, and slowly.
func _shows_you() -> void: tween(2.8, func(u: float): _hand(Vector3(-.10, lerpf(1.00, .70, u), -1.63), Vector3(.20, -.15, 1.0), Vector3(-.5, .85, .1)); wes.fists[1] = PINCH, 0.0, 1.0, Tween.TRANS_SINE, Tween.EASE_IN_OUT)
func _runs() -> void:
	wes.stare = false; wes.quick = 7.0; wes.held.clear(); wes.fists.clear(); wes.crouch = 0.0; wes.bow = .22; await wait(.45); tween(.55, func(u: float): wes.rotation.y = -2.15 * u); var L := [Vector2(-.05, -2.06), Vector2(-.42, -2.22), Vector2(-.95, -2.60), Vector2(-1.7, -3.05), Vector2(-2.8, -3.7)]; var was := Vector2(wes.position.x, wes.position.z)
	for i in L.size():
		var a := was; var b: Vector2 = L[i]; was = b; await tween(a.distance_to(b) / [.8, 1.5, 2.3, 2.6, 2.6][i], func(u: float): wes.position = _dry(a.lerp(b, u)), 0.0, 1.0, Tween.TRANS_LINEAR).finished
	wes.gone()
## The flashlight goes where his hand goes, and hands are never still.
func _in_his_hand() -> void:
	var at := _aim_at + Vector3(.005 * sin(_now * 1.7), .004 * sin(_now * 2.3 + 1.0), .003 * sin(_now * 1.1)); var c := Transform3D(Basis.looking_at(_aim_to - at), at) * Grasp.hold("torch", true).affine_inverse()
	wes.held[0] = Transform3D(c.basis * Basis.from_scale(Vector3(-1, 1, 1)), c.origin); wes.fists[0] = Grasp.fingers("torch"); lamp.global_transform = wes.hands[0].carry() * Grasp.hold("torch", true)
func _rest() -> Transform3D: return Transform3D(Basis.IDENTITY, SET).looking_at(Vector3(-.12, .40, .12))
func _torch_down(v: float) -> void: lamp.visible = true; power = v; lamp.transform = _rest()

# ---------------------------------------------------------------- the snake in the bag
func _in_the_bag() -> PackedVector3Array:
	var L := PackedVector3Array(); for i in 70: var t := i / 69.0; var z := lerpf(-1.52, -.92, t) + .05 * sin(t * 26.0); var x := .105 * cos(t * 26.0) * smoothstep(1.0, .8, t) + .02; L.append(Vector3(x, camp.shirt(clampf(z, -.9, 0)) + .030 + .02 * absf(sin(t * 13.0)), z))
	return L
func _up_the_bag() -> PackedVector3Array:
	var L := PackedVector3Array(); for i in range(1, 26): var t := i / 25.0; var z := lerpf(-.92, -.335, t); L.append(Vector3(.045 * sin(t * 11.0) * (1.0 - .6 * t), camp.shirt(z) + .036, z))
	return L
func rattler_at() -> Vector3: return rattler.at()
func _go(pace: float, sec := 2.0) -> void: var was := _pace; tween(sec * .5, func(u: float): _pace = lerpf(was, pace, u))
var _rattle_voice: Snd.Voice
func _rattle(sec: float, much := 1.0) -> void:
	_shake = much; var tail := rattler.at(rattler.long() * .96); Snd.play("sn_rattle_on", tail, -4.0 + 4.0 * much, "World", .9); await wait(.35); _loop("sn_rattle_loop", tail, -7.0 + 6.0 * much, .3, .9); await wait(maxf(sec - .7, .1)); _off("sn_rattle_loop", .25); Snd.play("sn_rattle_off", tail, -4.0 + 4.0 * much, "World", .9); tween(.6, func(u: float): _shake = much * (1.0 - u))

# ---------------------------------------------------------------- the zipper
func _zip() -> void:
	_go(.10, 1.0); p.pulse = 96.0; _zipping = true; _idle = 0.0; var hint := 0.0; var t := 0.0
	while camp.zip > OPEN + .012:
		await get_tree().process_frame; var dt := get_process_delta_time(); t += dt; hint += dt if _hold == null else -hint
		if hint > 9.0: hint = 0.0; _nudge()
		if _idle > 32.0 and _hold == null and _angry <= 0.0: await _by_itself()
	_zipping = false; if _hold: _hold.clasp = PackedVector3Array(); _hold.pinned = null; _hold = null
	Snd.play("sn_flap", Vector3(0, .4, -.35), -4.0, "World", .8); var a := camp.spread; tween(1.8, func(u: float): camp.spread = lerpf(a, .115, u)); await wait(1.0)
## It pushes against the inside of the cloth, right under the slider.
func _nudge() -> void: Snd.play("sn_slide%d" % (randi() % 5), Vector3(0, .4, -.3), 4.0, "World", .7, .9); tween(1.6, func(u: float): rattler.lift = Vector3(0, .030 * sin(u * PI), .035 * sin(u * PI))); rattler.reach = .22
## If you cannot bring yourself to do it, it does it.
func _by_itself() -> void:
	for k in 7:
		if camp.zip <= OPEN + .02 or _hold: break
		_nudge(); var a := camp.zip; tween(.9, func(u: float): _slide_to(lerpf(a, maxf(a - .066, OPEN), u))); await wait(1.5)
	_idle = 20.0
func _slide_to(z: float) -> void:
	camp.zip = clampf(z, OPEN, SHUT); camp.spread = .115 * smoothstep(-.16, OPEN, camp.zip); var k := int(-camp.zip / .0062)
	if k != _tooth: _tooth = k; Snd.play("sn_tooth%d" % (randi() % 6), Vector3(0, camp.seam(camp.zip), camp.zip), -4.0, "World", .45, randf_range(.9, 1.1)); if _hold: _hold.buzz(.20, .012)
func _tab() -> Vector3: return Vector3(0, camp.seam(camp.zip) + .012, camp.zip + .018)
var PINCH := Hand.bent([[.62, .78, .40], [.72, .92, .50], [.82, 1.02, .55], [.90, 1.05, .60]], [Vector3(-.024, -.014, -.028), Vector3(-.036, -.034, -.050), Vector3(-.038, -.050, -.078), Vector3(-.032, -.058, -.104)])
## Your own hand counts, not the one you see: that one may lie on top of you, where it could not go further.
func _to_tab(h: Hand) -> float:
	var t := _tab(); var d := minf(h.palm().distance_to(t), h.grip().distance_to(t)); for i in [4, 8, 9, 14]: d = minf(d, h.real[i].distance_to(t))
	return d
func _zipper(dt: float) -> void:
	_idle += dt; _angry -= dt; _tense = maxf(_tense - dt * .8, 0.0)
	if _hold and (not _hold.holding() or not _hold.seen or _hold.real[0].distance_to(_hold.shown[0]) > .32): _hold.clasp = PackedVector3Array(); _hold.pinned = null; _hold = null
	for h in p.hands:
		var shut := h.seen and h.holding(); if shut and not _was.get(h, false) and _hold == null and _to_tab(h) < .12: _hold = h; h.clasp = PINCH; h.buzz(.4, .04); Snd.play("sn_tooth5", _tab(), -2.0, "World", .45)
		_was[h] = shut
	if _hold == null: return
	_idle = 0.0; var f := _hold.frame(_hold.real); var mid := (PINCH[4] + PINCH[9]) * .5; var to := (f * mid).z - .018; var fast := clampf((camp.zip - to) / .05, 0.0, 1.0) * .30
	if _angry <= 0.0:
		if to < camp.zip: _slide_to(maxf(camp.zip - fast * dt, to))
		if fast > .10: _tense += dt * (fast * 9.0)
		if _tense > 1.0: _tense = 0.0; _angry = 3.6; _hold.buzz(1.0, .25); Snd.play("sn_hiss%d" % (randi() % 3), rattler.at(), 2.0, "World", .8); _rattle(3.0); p.pulse = 116.0; tween(.12, func(u: float): rattler.lift = Vector3(0, .045 * u, .03 * u)); get_tree().create_timer(2.6).timeout.connect(func(): tween(1.0, func(u: float): rattler.lift = Vector3(0, .045, .03) * (1.0 - u)))
	else: _hold.buzz(.35 + .2 * sin(_now * 70.0), .03)
	# the bag gets higher towards you, so your wrist has to come up with it
	var need := atan2(camp.seam(camp.zip + .11) - camp.seam(camp.zip), .11) + .26; var w := f.basis.z.normalized(); var over := clampf(need - asin(clampf(w.y, -1.0, 1.0)), 0.0, 1.2); var axis := w.cross(Vector3.UP)
	var b := Basis(axis.normalized(), over) * f.basis if axis.length() > .05 else f.basis; _hold.pinned = Transform3D(b, _tab() + Vector3(0, .004, 0) - b * mid)

# ---------------------------------------------------------------- and it comes out
func _out() -> void:
	_in_bag = true; p.pulse = 98.0; var e := p.eye(); _loop("sn_crawl_loop", rattler_at(), -8.0, .5, .6)
	sn.on(rattler, PackedVector3Array([Vector3(.004, camp.shirt(-.31) + .052, -.310), Vector3(.0, camp.shirt(-.27) + .075, -.268), Vector3(.0, camp.shirt(-.22) + .098, -.225)])); _go(.045, 1.0); await _until(rattler, .02, 7.0); _pace = 0.0
	# it looks at you
	rattler.reach = .30; tween(1.6, func(u: float): rattler.looks = .85 * u; rattler.lift = Vector3(0, .13 * u, -.030 * u)); await wait(4.2); _rattle(1.3, .35); await wait(3.4); tween(2.0, func(u: float): rattler.looks = .85 * (1.0 - u); rattler.lift = Vector3(0, .13, -.030) * (1.0 - u)); await wait(1.0)
	var hand: Hand; for h in p.hands: if h.seen and h.palm().z < -.02 and h.palm().z > -.52 and absf(h.palm().x) < .42 and h.palm().y < .60 and h.palm().distance_to(rattler.at()) > .07: hand = h
	var s := 1.0; if hand and hand.palm().x < 0.0: s = -1.0
	if hand: den.over(rattler_goes, hand, Vector3.ZERO)
	e = p.eye(); var a := rattler._p(rattler.many - 2); var L := PackedVector3Array(); var r := rattler.thick()
	if hand: L.append(Vector3(lerpf(a.x, s * .20, .5), maxf(a.y - .02, .36), lerpf(a.z, -.10, .5)))
	else: L.append(Vector3(s * .06, .37, -.165))
	L.append_array([Vector3(s * .130, .455, -.110), Vector3(s * .158, .585, -.050), Vector3(s * .170, .665, .02), Vector3(s * .174, .690, .09), Vector3(s * .174, .678, .16), Vector3(s * .184, .648, .24), Vector3(s * .210, .625, .30)]); L.append_array(_beside_the_pack(s))
	# keep the part beside your head beside your head
	var many := rattler.many; sn.on(rattler, L); var best := INF; for i in range(many - 1, rattler.many): var d := rattler._p(i).distance_to(Vector3(s * .172, .680, .05)); if d < best: best = d; rattler_goes.neck_at = i
	rattler_goes.neck = true; rattler_goes.neck_base = EYE; _go(.075, 1.4); _loop("sn_ear_loop", Vector3(s * .15, .7, .05), -60.0, .1, .5)
	while rattler.left() > .02: await get_tree().process_frame; var q: Vector3 = rattler._p(rattler_goes.neck_at) + rattler.held[3]; var past := (rattler.head - rattler_goes.neck_at) * rattler.step; if _loops.has("sn_ear_loop"): _loops["sn_ear_loop"].pos = q; _level("sn_ear_loop", -7.0 if past > -.15 and past < rattler.long() else -50.0); _in_bag = rattler.at(rattler.long()).z < -.32
	_in_bag = false; _off("sn_ear_loop", 1.0); _pace = 0.0; p.pulse = 84.0; await wait(1.2); _rattle(1.6, .5); await wait(4.0)
func _soft(to: float, sec: float) -> void: var a := _near_light; tween(sec, func(u: float): _near_light = lerpf(a, to, u))
func _until(s: Snakes.Snake, left: float, most: float) -> void: var t := 0.0; while s.left() > left and t < most: await get_tree().process_frame; t += get_process_delta_time()
## Down the side of the pack you lean on, and in a loop on the floor next to it.
func _beside_the_pack(s: float) -> PackedVector3Array:
	var y := rattler.thick() * .95; var L := PackedVector3Array([Vector3(s * .268, .606, .315), Vector3(s * .326, .545, .318), Vector3(s * .354, .440, .315), Vector3(s * .360, .300, .310), Vector3(s * .366, .165, .305), Vector3(s * .385, y + .020, .290)])
	for i in 34: var a := .9 + i * .36; var o := .115 - i * .0012; L.append(Vector3(s * (.500 + sin(a) * o), y + rattler.thick() * 1.75 * smoothstep(15.0, 19.0, i) + rattler.thick() * 1.5 * smoothstep(31.0, 34.0, i), .150 + cos(a) * o * 1.25))
	return L
func _behind_you() -> PackedVector3Array: return _beside_the_pack(-1.0)

# ---------------------------------------------------------------- the den
const MANY := ["corn", "rat", "water", "king", "racer", "coral", "corn", "water", "rat", "racer"]
func _one(k: int) -> Den.Goer: return den.come("colubrid", MANY[k % 10], [1.35, 1.80, 1.60, 1.30, 1.55, .85, 1.50, 1.40, 1.85, 1.45][k % 10], randf_range(.085, .15))
func _shade(i: int) -> void:
	var s := sn.add("colubrid", "racer", randf_range(1.2, 1.7), true); var side := [2, 3, 2, 3, 0, 2, 3, 2, 0][i] as int; var L := PackedVector3Array(); var U := PackedVector3Array(); var v: float = [-.7, .5, .3, -.5, .75, .0, -.1, .8, -.7][i]; var from := .97; var to: float = [.35, .45, .22, .30, .40, .5, .25, .4, .5][i]; var go := randf_range(-.5, .5)
	for k in 110: var t := k / 109.0; var u := v + go * t + .10 * sin(t * 21.0 + i); var h := lerpf(from, to, smoothstep(0.0, .5, t) - smoothstep(.55, 1.0, t)); var q := Camp.skin(side, h, clampf(u, -.97, .97)); var o := (q - Vector3(0, .3, Camp.ZC)).normalized(); L.append(q + o * .012); U.append(o)
	s.step = .031; for k in 44: L.append(L[-1] * 2.0 - L[-2] if k == 0 else L[-1] + (L[-1] - L[-2])); U.append(U[-1])
	sn.lay(s, L, U); shades.append([s, s.head, randf_range(.05, .09), randf_range(0.0, 1.0)]); s.head = s.long() / s.step + 2.0
var _shades_on := 0
func _den() -> void:
	rattler.shown = true; p.pulse = 78.0; tween(20.0, func(u: float): _fill = lerpf(.34, .55, u)); _loop("sn_crawl_loop", Vector3(0, .1, -1.2), -30.0, 1.0, .9); tween(20.0, func(u: float): eyes.set_shader_parameter("much", u)); tween(8.0, func(u: float): moon = lerpf(.10, .17, u))
	var at := LATE.find(from)
	if at < 0:
		# the first one is small, and pretty, and it comes to your hand
		var first := den.come("colubrid", "corn", 1.0, .12, Vector2(.18, -2.55), Vector2(.05, -1.05)); await _until_in(first, -1.45, 14.0); await wait(5.0); _shades_on = 3
		den.come("colubrid", "king", 1.05, .11, Vector2(-.45, -2.6)); await wait(3.0); den.come("colubrid", "rat", 1.4, .10, Vector2(.5, -2.7)); await wait(6.0); fear = .3
		for k in 5: _one(k + 1); await wait(1.7)
	if at < 1:
		_shades_on = 6; p.pulse = 90.0; await _necklace(den.come("colubrid", "coral", .95, .17, Vector2(-.30, -2.5), Vector2(-.12, -1.2)))
		for k in 8: _one(k + 6); await wait(.8)
	if at < 2:
		await _hanging(); _shades_on = 9
		for k in 8: _one(k + 14); await wait(.35)
	await _white(); await wait(9.0)
func _until_in(g: Den.Goer, z: float, most: float) -> void: var t := 0.0; while g.s.at().z < z and t < most: await get_tree().process_frame; t += get_process_delta_time()

## This one goes round your neck and past your face.
func _necklace(g: Den.Goer) -> void:
	await _until_in(g, -1.15, 11.0); var s := g.s; sn.halt(s); g.state = "led"; g.want = .15; g.stay = 0.0; var a := s._p(s.many - 2); var e := p.eye(); var r := s.thick(); var L := PackedVector3Array(); var n := 16
	for i in range(1, n): var t := float(i) / n; var x := lerpf(a.x, -.10, t) + .045 * sin(t * 13.0) * (1.0 - t); var z := lerpf(a.z, -.20, t); L.append(Vector3(x, maxf(den.rest(x, z, r), lerpf(a.y, .0, t)), z))
	L.append_array([Vector3(-.112, _chest(-.112, -.13, r), -.135), Vector3(-.122, _chest(-.122, -.07, r), -.085), Vector3(-.132, e.y - .165, -.045), e + Vector3(-.142, -.112, .01), e + Vector3(-.140, -.092, .075), e + Vector3(-.085, -.085, .145), e + Vector3(.0, -.088, .165), e + Vector3(.085, -.085, .140), e + Vector3(.140, -.094, .07), e + Vector3(.140, -.118, .005)])
	L.append_array([Vector3(.128, e.y - .180, -.050), Vector3(.105, _chest(.105, -.075, r), -.090), Vector3(.070, _chest(.070, -.13, r), -.135), Vector3(.02, _chest(.02, -.18, r), -.185), Vector3(-.045, _chest(-.045, -.225, r), -.225)])
	for i in 14: var t := (i + 1) / 14.0; var x := lerpf(-.07, -.52, t) + .03 * sin(t * 15.0); var z := lerpf(-.27, -.70, t); L.append(Vector3(x, den.rest(x, z, r), z))
	var many := s.many; sn.on(s, L); var best := INF; for i in range(many - 1, s.many): var d := s._p(i).distance_to(e + Vector3(0, -.078, .165)); if d < best: best = d; g.neck_at = i
	g.neck = true; g.neck_base = e; _soft(.75, 5.0); _loop("sn_ear_loop", e, -60.0, .1, .4); var t0 := 0.0; var f0 := many - 1; var f1 := s.many - 1; for i in range(many - 1, s.many): if s._p(i).distance_to(Vector3(-.112, _chest(-.112, -.13, r), -.135)) < .03 and i < g.neck_at: f0 = i
	for i in range(g.neck_at, s.many): if s._p(i).distance_to(Vector3(-.045, _chest(-.045, -.225, r), -.225)) < .03: f1 = i
	g.ends = func(): g.free = Vector2i(f0 - 2, f1 + 2); g.state = "roam"; g.way = 2.4; g.aim = Vector2(-.60, -1.0)
	while (s.head - g.neck_at) * s.step < s.long() + .28 and t0 < 34.0: await get_tree().process_frame; t0 += get_process_delta_time(); var past := (s.head - g.neck_at) * s.step; _level("sn_ear_loop", -4.0 if past > -.24 else -50.0); if _loops.has("sn_ear_loop"): _loops["sn_ear_loop"].pos = s.at(clampf(past, 0.0, s.long())) if past > 0.0 else s.at(); p.pulse = 104.0; var y := clampf((past - .10) / .10, 0.0, 1.0) * clampf((.62 - past) / .12, 0.0, 1.0); y = y * y * (3.0 - 2.0 * y); s.reach = .30; s.lift = Vector3(.012 * sin(_now * 2.0), .170 * y, -.050 * y); s.looks = .75 * y; s.look = (p.eye() + Vector3(0, -.02, 0) - s.at()).normalized(); g.want = lerpf(.15, .055, y)
	s.looks = 0.0; s.lift = Vector3.ZERO; _off("sn_ear_loop", 1.0); _soft(0.0, 5.0)

## The front of you, from the side it can be climbed from.
func _chest(x: float, z: float, r: float) -> float: return maxf(camp.ground(x, z), camp.shirt(z)) + r

## One comes in over the edge of the door and up the pole, wound round it, hangs down past the lantern until its head is as high as yours, has a look at you, and lets go.
func _pole(s: float) -> Vector3: return Vector3(Camp.W * s, Camp.rise(absf(s)) - .013, Camp.ZC - Camp.D * s)          # the one from the corner on the right, over the middle, and down behind you on the left
var _bulge: Array[Vector4] = []           # where it lies on top of the pole it pushes the cloth up
func _hanging() -> void:
	var s := sn.add("colubrid", "racer", 1.45); var r := s.thick(); sn.lay(s, PackedVector3Array([Vector3(1.30, .02, -2.10), Vector3(1.02, .12, -1.93), Vector3(.80, .38, -1.76), Vector3(.62, .57, -1.60)])); var g := den.own(s, .14)
	var L := PackedVector3Array([Vector3(.512, .665, -1.478)]); var U := PackedVector3Array([Vector3(-.6, .6, .5).normalized()]); var gone := 0.0; const TURN := .32; var o0 := Vector3.ZERO; var n := 62
	for i in n:
		var t := lerpf(.655, -.150, i / float(n - 1)); var c := _pole(t); var f := (_pole(t - .01) - _pole(t + .01)).normalized(); gone = t * 1.459; var up := (Vector3.UP - f * f.y).normalized(); var sd := up.cross(f); var a := PI - gone / TURN * TAU
		var out := up * cos(a) + sd * sin(a); var wide := .0072 + r + .024 * exp(-pow(t / .035, 2.0)); L.append(c + out * wide); U.append(out)
		if i > 0 and o0.dot(up) < .985 and out.dot(up) >= .985: _bulge.append(Vector4(c.x, c.y, c.z, 0.0)); _bulge[-1] -= Vector4(up.x, up.y, up.z, 0) * .030
		o0 = out
	sn.on(s, L, U); g.pace = .20; g.want = .23; Snd.play("sn_slide0", Vector3(.5, .7, -1.4), 4.0, "World", .9); _soft(.8, 5.0); _bulges(s, g)
	# straight down, and the last of it bent towards you
	var c := L[-1]; var D := PackedVector3Array(); for i in range(1, 15): var b := maxf(i - 6, 0.0); var k := smoothstep(0.0, 9.0, i); D.append(Vector3(lerpf(c.x, .006, k) + .012 * sin(i * .75), c.y - .010 - i * .0285 + b * b * .0026, lerpf(c.z, -.375, k) + b * b * .0022))
	sn.on(s, D); await _until(s, .95, 14.0); Snd.play("sn_slide1", Vector3(.05, 1.0, -.6), 3.0, "World", .8); g.want = .15; await _until(s, .42, 14.0); g.want = .09; Snd.play("sn_slide2", Vector3(.05, .9, -.4), 2.0, "World", .8); await _until(s, .03, 9.0); g.want = 0.0; p.pulse = 108.0
	tween(4.6, func(u: float): var on := smoothstep(0.0, .22, u); s.reach = .42; s.looks = .60 * on; s.look = (p.eye() - s.at()).normalized(); s.lift = Vector3(.045 * sin(u * 8.0), .020 * on + .012 * sin(u * 13.0), .030 * on)); await wait(4.7)
	# it lets go, and all of it comes down after its head, into your lap
	var bent := s.lift; tween(.22, func(u: float): s.lift = bent * (1.0 - u); s.looks = .60 * (1.0 - u)); sn.halt(s); var h := s._p(s.many - 2); var F := PackedVector3Array([h + Vector3(0, -.012, .030), Vector3(h.x, h.y - .060, h.z + .042), Vector3(h.x, h.y - .140, h.z + .030), Vector3(.010, lerpf(h.y, .36, .75), h.z - .010), Vector3(.012, camp.ground(.012, -.30) + r + .020, -.295)])
	for i in 60: var a := i * .50 + .55 * sin(i * .19); var x := (.112 + .044 * sin(i * .27 + .9)) * sin(a) + .026 * sin(i * .13 + 2.0); var z := -.36 - i * .0078 - .010 * sin(i * .21 + 1.0) + x * .42 * sin(i * .075 + .6); F.append(Vector3(x, camp.ground(x, z) + r * .9 + .010 * absf(cos(a)), z))
	sn.on(s, F); var run := s.long() + .62; var h0 := s.head; var fast := 0.0; Snd.play("sn_slide3", Vector3(0, .9, -.4), 3.0, "World", .7, 1.25); var hit := 0
	while (s.head - h0) * s.step < run:
		await get_tree().process_frame; var dt := get_process_delta_time(); var past := (s.head - h0) * s.step; fast = minf(fast + dt * 5.5, 2.5) if past < run - .30 else lerpf(.25, 2.5, clampf((run - past) / .30, 0.0, 1.0)); g.want = fast; g.pace = fast
		if hit == 0 and past > .50: hit = 1; Snd.play("sn_drop0", Vector3(0, .35, -.35), 5.0, "World", .8); p.pulse = 118.0; for q in p.hands: q.buzz(.5, .08)
		elif hit == 1 and past > 1.10: hit = 2; Snd.play("sn_drop2", Vector3(.05, .35, -.45), 3.0, "World", .8)
		elif hit == 2 and past > run - .15: hit = 3; Snd.play("sn_drop1", Vector3(-.05, .35, -.40), 0.0, "World", .8); for q in p.hands: q.buzz(.3, .06)
	_soft(0.0, 4.0); g.want = .02; g.pace = .05; await wait(.9); g.want = .08; g.state = "roam"; g.usual = .10; g.aim = Vector2(.5, -.9)
## The cloth over it: up while it is there, and down again.
func _bulges(s: Snakes.Snake, g: Den.Goer) -> void:
	var t := 0.0
	while t < 60.0:
		await get_tree().process_frame; var dt := get_process_delta_time(); t += dt; var P: Array[Vector4] = []; var any := false
		for i in _bulge.size():
			var q := _bulge[i]; var c := Vector3(q.x, q.y, q.z); var near := INF; var back := 0.0
			while back < s.long(): near = minf(near, s.at(back).distance_squared_to(c)); back += .05
			q.w = move_toward(q.w, .088 if near < .0100 else 0.0, dt * .30); _bulge[i] = q; P.append(q); any = any or q.w > .0
		var n := P.size(); P.resize(8); camp.cloth("push", P); camp.cloth("pushes", n if any else 0)
		if g.state == "roam" and not any: return

## The cottonmouth, and what is left of the light.
func _white() -> void:
	var g := den.own(cotton, .16); cotton.shown = true; var L := PackedVector3Array(); for q in [Vector2(.75, -2.6), Vector2(.36, -2.1), Vector2(.22, -1.80), Vector2(.36, -1.66), Vector2(.60, -1.50), Vector2(.66, -1.22), Vector2(.52, -1.02), Vector2(.42, -.90), Vector2(.52, -.78), Vector2(.64, -.86), Vector2(.60, -1.00), Vector2(.47, -.98), Vector2(.42, -.84), Vector2(.47, -.70)]: L.append(Vector3(q.x, den.floor_at(q.x, q.y) + .030 + (.045 if L.size() > 9 else 0.0), q.y))
	sn.on(cotton, L); g.want = .26; g.pace = .26; await _until(cotton, .03, 13.0); g.want = 0.0; cotton.reach = .34
	tween(1.1, func(u: float): cotton.lift = Vector3(-.03, .13, .03) * u; cotton.looks = .9 * u); await wait(1.3); Snd.play("sn_hiss2", cotton.at(), 5.0, "World", .9); tween(.5, func(u: float): cotton.jaw = 1.0 * u); p.pulse = 112.0; await wait(4.6); tween(.7, func(u: float): cotton.jaw = 1.0 - u); await wait(1.4)
	# it goes for the light
	tween(.4, func(u: float): cotton.looks = .9 * (1.0 - u)); await wait(.9); var b := cotton.lift; var d := (SET + Vector3(0, .03, 0)) - cotton.at() ; cotton.reach = .62; cotton.jaw = 1.0; cotton.look = d.normalized(); cotton.looks = 1.0; tween(.09, func(u: float): cotton.lift = b + d * u, 0.0, 1.0, Tween.TRANS_QUAD, Tween.EASE_IN); await wait(.08)
	Snd.play("sn_strike", SET, 6.0, "World", 1.2); Snd.play("sn_torch_roll", SET - Vector3(.3, 0, 0), 6.0, "World", 1.1); p.pulse = 124.0; weak = .25; tween(2.4, _roll, 0.0, 1.0, Tween.TRANS_CUBIC, Tween.EASE_OUT); await wait(.10); weak = 1.0; cotton.jaw = 0.0; tween(.5, func(u: float): cotton.lift = (b + d) * (1.0 - u) + Vector3(0, .02, 0) * u; cotton.looks = 1.0 - u)
	await wait(.6); Snd.play("sn_click", lamp.position, -2.0, "World", .8, .8); weak = .15; await wait(.07); weak = .9; await wait(1.6); g.state = "roam"; g.usual = .08; g.aim = Vector2(.55, -1.3); _soft(.45, 6.0)
## Across the floor in front of the door, and the beam goes with it.
func _roll(u: float) -> void:
	var a := _rest(); var end := Transform3D(Basis.IDENTITY, Vector3(-.50, .036, -1.10)).looking_at(Vector3(.22, .30, -1.80)); var at := a.origin.lerp(end.origin, u); at.y = lerpf(.078, .036, minf(u * 5.0, 1.0)); var f0 := -a.basis.z; var f1 := -end.basis.z
	var way := lerpf(atan2(f0.z, f0.x), atan2(f1.z, f1.x), u); var rise := lerpf(asin(f0.y), asin(f1.y), smoothstep(.0, 1.0, u) if u > .6 else .0) if u > .6 else lerpf(asin(f0.y), .02, minf(u * 4.0, 1.0)); lamp.transform = Transform3D(Basis.looking_at(Vector3(cos(way) * cos(rise), sin(rise), sin(way) * cos(rise))) * Basis(Vector3.BACK, -u * 24.0), at)

# ---------------------------------------------------------------- they have heard something
func _leave() -> void:
	if from == "leave": _soft(.45, 1.0)
	await wait(1.0); for i in 3: far_lights[i] = Vector4([-2.6, -1.2, -3.6][i], [.6, .4, .8][i], [-24.0, -26.0, -29.0][i], 0.0)
	tween(4.0, func(u: float): for i in 3: far_lights[i].w = u); Snd.play("s_14", FAR, 5.0, "Radio", 5.0); _said = 3.0; await wait(Snd.length("s_14") + .8)
	den.stopped = true; den.crossing = false; _off("sn_crawl_loop", .25); _off("sn_night_loop", .5); _loop("sn_still_loop", null, 0.0, 2.0); p.pulse = 0.0; _shades_on = -1; await wait(1.5)
	for g in den.all: if g.s.shown and g.state != "led" or g.s == cotton: _down(g.s)
	await wait(3.2); Snd.play("sn_leave", Vector3(0, .1, -1.1), 5.0, "World", 1.4); rattler_goes.state = "gone"; rattler.shown = false; den.flee(1.15)
	tween(3.0, func(u: float): eyes.set_shader_parameter("much", 1.0 - u)); await wait(6.5); for g in den.all: if g.s != rattler: g.s.shown = false; g.state = "gone"
	p.pulse = 70.0; _soft(0.0, 4.0); await wait(1.0); await _say("s_15", FAR + Vector3(.4, 0, 3.0), 2.5, 5.0, 5.0)
## Every head turns the same way.
func _down(s: Snakes.Snake) -> void: var a := s.heading(); s.look = (a + Vector3(0, -2.2, 0)).normalized(); s.reach = .16; tween(.8, func(u: float): s.looks = .9 * u; s.lift = Vector3(0, .022 * sin(u * PI * .5), 0))

# ---------------------------------------------------------------- it is not a root
func _under_path() -> PackedVector3Array: return PackedVector3Array([Vector3(-1.4, -.30, 3.2), Vector3(-.7, -.22, 2.5), Vector3(.3, -.16, 2.0), Vector3(.50, -.11, 1.4), Vector3(.14, -.085, .80), Vector3(.10, -.082, .30), Vector3(.30, -.080, -.15), Vector3(.16, -.080, -.60), Vector3(-.22, -.078, -.86), Vector3(-.60, -.072, -.98), Vector3(-.95, -.03, -1.20), Vector3(-1.22, .05, -1.62)])
func _in_at_the_door() -> PackedVector3Array: return PackedVector3Array([Vector3(-1.18, .06, -2.02), Vector3(-.90, .02, -2.40), Vector3(-.44, .10, -2.48), Vector3(-.08, .20, -2.24), Vector3(.02, .27, -1.92), Vector3(.03, .335, -1.70), Vector3(.03, .385, -1.45), Vector3(.02, .34, -1.18)])
## What of it lies under the floor just now. It is a muscle, so it is thicker in one place than in the next, and that travels.
func _roots() -> PackedVector4Array:
	var o := PackedVector4Array(); var back := 0.0; var most := big.long(); var started := false
	while back < most and o.size() < 14:
		var q := big.at(back); var inside := q.y < -.02 and absf(q.x) < 1.0 and q.z > -1.8 and q.z < .9
		if inside: started = true; o.append(Vector4(q.x, q.y, q.z, _r(back) * (1.0 + .07 * sin(back * 6.5)) + .012))
		elif started: break
		back += .22
	return o
const THICK := [.050, .0714, .0999, .129, .156, .160, .152, .099, .046, .004]; const WHERE := [.03, .06, .12, .20, .35, .50, .70, .85, .95, 1.0]
func _r(back: float) -> float:
	var u := back / big.long(); if u <= WHERE[0]: return THICK[0] * big.size
	for i in 9: if u < WHERE[i + 1]: return lerpf(THICK[i], THICK[i + 1], (u - WHERE[i]) / (WHERE[i + 1] - WHERE[i])) * big.size
	return .004
func _root() -> void:
	p.pulse = 66.0; await wait(3.0); big.shown = true; Snd.play("sn_root", Vector3(.15, 0, -.2), 5.0, "World", .9); _loop("sn_big_loop", Vector3(.1, -.05, .1), -4.0, 2.5, .9); sn.on(big, _in_at_the_door()); tween(3.0, func(u: float): _big_pace = .20 * u); tween(6.0, func(u: float): _heave = u); p.pulse = 86.0
	for h in p.hands: h.buzz(.5, .6)
	await wait(4.0); Snd.play("sn_squeeze0", Vector3(-.7, .3, -1.0), 2.0, "World", 1.0); await wait(3.0); p.pulse = 100.0
	await _until_big(-1.95, 20.0); Snd.play("sn_squeeze3", Vector3(0, .3, -1.8), 2.0, "World", 1.0); await _until(big, .10, 8.0); tween(1.0, func(u: float): _big_pace = .20 * (1.0 - u)); p.pulse = 112.0; await wait(1.0)
	big.reach = 1.0; tween(2.6, func(u: float): _rise = Vector3(0, .10 * u, 0); _big_look = .50 * u); await wait(3.0); Snd.play("sn_big_hiss", big.at(), 1.0, "World", 1.0); await wait(4.6); tween(1.8, func(u: float): _rise = Vector3(0, .10 * (1.0 - u), 0); _big_look = .50 * (1.0 - u)); await wait(.8)
func _until_big(z: float, most: float) -> void: var t := 0.0; while (big.at().z < z or big.at().x < -.3) and t < most: await get_tree().process_frame; t += get_process_delta_time()

# ---------------------------------------------------------------- round you, and round you again
const RING := [Vector3(.02, .315, -1.00), Vector3(.10, .35, -.80), Vector3(.32, .29, -.60), Vector3(.50, .24, -.28), Vector3(.56, .20, .12), Vector3(.46, .19, .52), Vector3(.10, .20, .74), Vector3(-.30, .21, .66), Vector3(-.52, .25, .32), Vector3(-.51, .31, -.06), Vector3(-.36, .37, -.33), Vector3(-.08, .410, -.425), Vector3(.20, .410, -.40), Vector3(.40, .42, -.34), Vector3(.53, .52, -.50), Vector3(.47, .66, -.72), Vector3(.27, .755, -.88), Vector3(.05, .80, -.89), Vector3(-.03, .83, -.74)]
func _coil() -> void:
	sn.on(big, PackedVector3Array(RING)); _coiled = true; den.crossing = false; tween(2.0, func(u: float): _big_pace = .34 * u); _soft(1.0, 6.0); p.pulse = 116.0; _to("sn_big_loop", 0.0, 2.0); var k := 0; var t := 0.0
	while big.left() > .05 and t < 36.0:
		await wait(3.2); t += 3.2; if k == 2: _lantern_falls()
		Snd.play("sn_squeeze%d" % (k % 4), [Vector3(.5, .25, .1), Vector3(0, .25, .6), Vector3(-.5, .3, .1), Vector3(0, .4, -.45)][k % 4], 0.0, "World", .9); k += 1
	tween(1.2, func(u: float): _big_pace = .34 * (1.0 - u)); _to("sn_big_loop", -14.0, 2.0); await wait(.6)
	_face_you(); tween(.8, func(u: float): _big_pace = .12 * u); big.reach = .55; tween(3.0, func(u: float): _big_look = .95 * u); await _until(big, .03, 7.0); p.breathing = true
	# every breath you let out, it keeps
	_pull_t = 1.0; for i in 4: await wait(3.6); _squeeze(i)
## It pushes against the tent, and the lantern comes off its hook and ends up next to you.
func _lantern_falls(at_once := false) -> void:
	var it := [camp.parts.lantern, camp.parts.glass]; var a := Camp.LANTERN; var b := Vector3(-.10, .50, -.50); var c := Vector3(-.56, camp.ground(-.56, -.62) + .07, -.62); var set_ := func(q: Vector3, x: float, z: float): for n: Node3D in it: n.position = q; n.rotation = Vector3(x, .4 * z, z)
	if at_once: set_.call(c, .1, 1.55); return
	await tween(.30, func(u: float): set_.call(a.lerp(b, u * u), .25 * u, .5 * u), 0.0, 1.0, Tween.TRANS_LINEAR).finished; Snd.play("table_clank", b, -2.0, "World", .8, .9); p.pulse += 6.0
	await tween(.42, func(u: float): set_.call(b.lerp(c, u) + Vector3(0, .34 * u * (1.0 - u) * 1.4, 0), .25 - .15 * u, .5 + 1.05 * u), 0.0, 1.0, Tween.TRANS_LINEAR).finished; Snd.play("bulb_clink1", c, 0.0, "World", .8, .7)
func _face_you() -> void: var e := p.eye(); sn.on(big, PackedVector3Array([Vector3(e.x * .5 - .015, e.y + .055, -.62), Vector3(e.x * .9, e.y + .040, minf(e.z, .05) - .315)]))
func _squeeze(i: int) -> void:
	var a := _tight; tween(1.1, func(u: float): _tight = lerpf(a, (i + 1) / 5.0, u)); Snd.play("sn_squeeze%d" % (i % 4), Vector3(.1, .4, -.3), 3.0, "World", .8); for h in p.hands: h.buzz(.5, .5)
	if i > 0: get_tree().create_timer(.5).timeout.connect(func(): Snd.play("sn_rib", null, -8.0 + i * 2.0))
	var n := _tight; tween(2.0, func(u: float): p.narrow(lerpf(n * .75, (i + 1) / 5.0 * .75, u))); p.pulse = 124.0 + i * 5.0

# ---------------------------------------------------------------- the last thing you see is the inside
func _gulp() -> void:
	_coiled = true; var n0 := .6; if from == "gulp": _tight = .8; _near_light = 1.0; _big_look = .95; big.reach = .55; _face_you(); big.head = big.many - 2.0; p.narrow(.6); _lantern_falls(true); await wait(1.5)
	p.breathing = false; Snd.play("sn_big_hiss", big.at(), 2.0, "World", .8); await wait(1.6)
	# it opens, and goes on opening
	Snd.play("sn_gape", big.at(.1), 4.0, "World", .8); tween(3.0, func(u: float): big.jaw = 1.18 * u; big.stretch = .72 * u); tween(2.6, func(u: float): p.narrow(lerpf(n0, .12, u))); _gape = true; maw.visible = true; maw.glow = .10; await wait(4.2)
	# all at once your face is in it, and there it stays for a moment
	var a := big.head; var z0 := big.at().z; var e := p.eye(); sn.on(big, PackedVector3Array([e + Vector3(0, .02, -.26), e + Vector3(0, .015, 0), e + Vector3(0, .01, .30), e + Vector3(0, .0, .55)])); big.reach = .9; _big_pace = 0.0; _over = (z0 - e.z) / big.size
	var to := func(d: float): _over = d; big.head = clampf(a + (e.z + d * big.size - z0) / big.step, a, big.many - 2.01)
	Snd.play("sn_strike", e, 7.0, "World", 1.0, .7); tween(.12, func(u: float): _grab = u; maw.wet.light_energy = .075 * u); for m in sn.big: m.set_shader_parameter("down", 1.0); tween(.20, to, _over, .045, Tween.TRANS_QUAD, Tween.EASE_IN); for h in p.hands: h.buzz(1.0, .4)
	await wait(.20); p.narrow(0.0); p.pulse = 140.0; Snd.play("sn_rib", null, 2.0); _loop("sn_in_loop", null, -9.0, .8); await wait(1.1)
	# first one side of its jaw and then the other, a little further over you every time
	for i in 3:
		Snd.play("sn_pull%d" % i, null, 2.0); var side := -1.0 if i % 2 == 0 else 1.0; tween(.75, func(u: float): _walk = side * sin(u * PI)); tween(.75, to, _over, [.115, .185, .250][i]); for h in p.hands: h.buzz(.6, .5)
		await wait(1.15)
	await _close(); _swallowed(); _to("sn_in_loop", -3.0, 1.0); await wait(.6)
	for i in 4:
		_pull(i); p.breathing = i > 0; await wait(2.5)
	await wait(1.6); _loop("sn_still_loop", null, -8.0, 1.0)
	# somebody is standing over you with a light
	_light(0, Vector3(-.55, .55, .30), Vector3(-.26, .34, -.05), 0.0, .55, 2.6); _said = 3.0; await _say("s_16", null, .6, 0.0); _light(0, Vector3(-.26, .34, -.05), Vector3(-.70, .50, -.50), .55, .10, 2.4); await wait(.6); await _say("s_17", null, 1.2, 0.0)
	_light(0, Vector3(-.70, .50, -.50), Vector3(-.10, .36, -.16), .10, .80, 1.6); _light(1, Vector3(.70, .40, .20), Vector3(.30, .26, -.30), 0.0, .55, 2.2); await wait(.9); await _say("s_18", null, .5, 0.0); _pull(5); p.pulse = 132.0; await wait(.5); await _say("s_19", null, .15, 0.0)
	# and that is all
	Snd.play("sn_squeeze1", null, 4.0); tween(.5, func(u: float): maw.tight = .55 * u; maw.ring = -.12); for h in p.hands: h.buzz(1.0, .5)
	await wait(.42); _all_off(.12); p.dark(1.0); p.breathing = false; p.pulse = 0.0; await wait(1.4)
func _light(i: int, a: Vector3, b: Vector3, v: float, w: float, sec: float) -> void: tween(sec, func(u: float): var q := a.lerp(b, u) + Vector3(.03 * sin(u * 7.0), .02 * sin(u * 9.0 + 1.0), 0); maw.shine[i] = Vector4(q.x, q.y, q.z, lerpf(v, w, u)))
## Its mouth goes shut behind you: its throat was round your face, and now it is round all of you.
func _close() -> void:
	_gape = false; camp.visible = false; sn.visible = false; lamp.visible = false; var t0 := maw.global_transform; var c := env.ambient_light_color; var n := env.ambient_light_energy; var w0 := weak; Snd.play("sn_pull3", null, 4.0); for h in p.hands: h.buzz(.7, .8)
	await tween(1.6, func(u: float): maw.global_transform = t0.interpolate_with(Transform3D(Basis.IDENTITY, p.eye()), u); maw.front = lerpf(.03, .57, u); maw.slid = .13 * u; maw.room = u; maw.last = Vector3(1.0, .80, .60) * 1.1 * u; maw.wet.light_energy = lerpf(.075, .13, u); maw.wet.position.z = -.30 * (1.0 - u); weak = lerpf(w0, .0, u); cold.light_energy = .10 * (1.0 - u); env.ambient_light_color = c.lerp(Color(.60, .10, .06), u); env.ambient_light_energy = lerpf(n, .12, u)).finished
func _swallowed() -> void:
	_gape = false; maw.mat.set_shader_parameter("bent", 0.0); maw.front = 9.0; camp.visible = false; sn.visible = false; lamp.visible = false; den.set_process(false); sn.set_process(false); camp.set_process(false); warm.visible = false; cold.visible = false; _coiled = false; _over = -9.0; _big_pace = 0.0; p.narrow(0.0); _off("sn_big_loop", .2); _off("sn_still_loop", .3)
	maw.scale = Vector3.ONE; maw.global_transform = Transform3D(Basis.IDENTITY, p.eye()); maw.on = true; maw.visible = true; p.limits = AABB(); p.walls = maw.head; for h in p.hands: h.solids = []; h.walls = maw._out; h.stick = .02
## First one side and then the other.
func _pull(i: int) -> void:
	Snd.play("sn_pull%d" % (i % 5), null, 1.0); var a := maw.slid; var s := maw.shut; var side := i % 2; tween(1.5, func(u: float): maw.slid = a + .085 * u; maw.shut = lerpf(s, minf((i + 1) / 4.0, 1.0), u); var k := sin(u * PI); maw.pull = Vector2(k, 0) * .12 if side == 0 else Vector2(0, k) * .12)
	tween(2.1, func(u: float): maw.ring = lerpf(.45, -1.1, u); maw.tight = .34 * sin(u * PI)); for h in p.hands: h.buzz(.45, .7)

# ---------------------------------------------------------------- every picture
var _near: Array[PackedVector4Array] = [PackedVector4Array(), PackedVector4Array()]
## Its throat, behind its open mouth. The same sums as at the end of bend() in snake.gdshaderinc.
func _throat() -> void:
	var neck: float = .376 * big.size; var f := big.heading(neck).slerp(big.look, big.looks).normalized(); var x := f.cross(Vector3.UP).normalized(); var u := x.cross(f); maw.front = .03; maw.wet.position.z = -.30
	maw.global_transform = Transform3D(Basis(-x, u, f).scaled(Vector3.ONE * (.040 * big.size * (1.0 + big.stretch) / .150)), big.at(neck) + f * (.376 - .258) * big.size + u * .001)
	var into := maw.global_transform.affine_inverse(); var k := .040 * big.size * (1.0 + big.stretch) / .150; var L: Array[Vector3] = []
	for i in 9: var back := .258 * big.size + .2 * i * k; L.append(into * (big.at(neck) + f * (neck - back) if back < neck else big.at(back)))
	maw.mat.set_shader_parameter("line", L); maw.mat.set_shader_parameter("bent", 1.0 - _grab)
## Its mouth round your head, wherever you hold that. Your eyes stay halfway between its jaws.
func _around(e: Vector3) -> void:
	var z := big.size; var f := Vector3(.10 * _walk, lerpf(.62, .04, smoothstep(.02, .25, _over)), 1.0).normalized(); var x := f.cross(Vector3.UP).normalized(); var u := x.cross(f); var low := maxf(.215 - _over, 0.0) * tan(big.jaw * .5) * .8 + .010
	big.look = big.look.slerp(f, _grab); big.looks = lerpf(big.looks, 1.0, _grab); var neck := .376 * z; var k := 1.0 - neck / big.reach; k = k * k * (3.0 - 2.0 * k)
	big.lift += (e + f * (_over - .376) * z + u * low * z + x * _walk * .012 - big.at(neck)) / k * _grab
## What your hands cannot go into: the ground, the bag, and it.
func _solid(q: Vector3) -> Vector3:
	var o := Vector3.ZERO; var y := camp.ground(q.x, q.z) + .008; if q.y < y and y - q.y < .34: o.y = y - q.y
	for b in _near[0]: var d := Vector3(q.x - b.x, q.y + o.y - b.y, q.z - b.z); var l := d.length(); if l < b.w: o += d / maxf(l, .001) * (b.w - l)
	return o
func _big_near() -> void:
	_near[0].clear(); if not big.shown or not (p.hands[0].seen or p.hands[1].seen): return
	var back := .10; while back < big.long() * .8:
		var q := big.at(back); var r := _r(back) + .010
		for h in p.hands: if h.seen and h.palm().distance_to(q) < r + .20: _near[0].append(Vector4(q.x, q.y, q.z, r)); break
		back += .09

func _process(dt: float) -> void:
	_now += dt; var e := p.eye()
	if _zipping: _zipper(dt)
	if _carried: _in_his_hand()
	_swimmers()
	# the rattlesnake
	rattler_goes.want = _pace; rattler.rattle = _shake * (.55 if Engine.get_process_frames() % 2 == 0 else -.55); rattler.look = (e - rattler.at()).normalized()
	if not maw.on: camp.under = _lump() if _in_bag else PackedVector4Array(); _veil(camp.zip - .012 if _in_bag else -99.0)
	if cotton.shown and cotton.looks < .95: cotton.look = (e - cotton.at()).normalized()
	# the big one
	if big.shown and not maw.on:
		big.head = minf(big.head + _big_pace * dt / big.step, big.many - 2.01); camp.root = _roots(); big.lift = _rise + Vector3(.018 * sin(_now * .9), .012 * sin(_now * 1.3), 0) * _big_look; var to := (e - big.at()).normalized(); big.look = (to + Vector3(0, .55 * big.jaw, 0)).normalized(); big.looks = _big_look; if _over > -8.0: _around(e)
		var f := fmod(_now, 3.1); big.tongue = smoothstep(0.0, .12, f) * smoothstep(.85, .7, f) if big.jaw < .05 else 0.0; big.flick = _now * 26.0
		if _coiled:
			var out_ := .5 - .5 * p.breath; if _front <= 0.0 and big.left() < 1.2: _front = _nearest(big, Vector3(.0, .412, -.42)); _side = _nearest(big, Vector3(-.51, .31, -.06))
			if _front > 0.0: big.held[0] = Vector4(_front, .50 / big.step, 1, 0); big.held[1] = big.held[1].lerp(Vector3(0, .010 * out_, .100 * _tight + .018 * out_ * _pull_t), 1.0 - exp(-dt * 5.0)); big.held[2] = Vector4(_side, .45 / big.step, 1, 0); big.held[3] = Vector3(.10 * _tight, 0, 0)
		if _gape: _throat(); for m in sn.big: m.set_shader_parameter("gullet", Projection(maw.global_transform.affine_inverse()))
		_big_near(); var P: Array[Vector4] = []; var back := 0.0
		while back < big.long() and P.size() < 8: var q := big.at(back); back += .14; if q.x < -.62 and q.y > -.04: P.append(Vector4(q.x, q.y + .02, q.z, _r(back - .14) + .03))
		var n := P.size(); P.resize(8); camp.cloth("push", P); camp.cloth("pushes", n); var go := clampf(_big_pace / .2, 0.0, 1.0); camp.lean = camp.lean.lerp(Vector3(.045 * sin(_now * .8) + .03, .03 * sin(_now * .57), .55 * go) * _heave * (1.0 if not _coiled else .35), 1.0 - exp(-dt * 1.5))
	# shadows on the cloth of the ones that have not found the door yet
	for i in shades.size():
		var a: Array = shades[i]; var s: Snakes.Snake = a[0]; if i < _shades_on and not s.shown: s.shown = true; s.head = a[1]
		if s.shown and not den.stopped: s.head += (a[2] if _shades_on >= 0 else .8) * dt / s.step
		if s.shown and s.left() < .10: s.shown = false; if _shades_on < 0: a[1] = 0.0
	# light
	var flick := 1.0 + .10 * sin(_now * 11.0) * sin(_now * 4.3) + .06 * sin(_now * 23.0); camp.cloth("fire", fire * flick); camp.cloth("moon", moon); camp.outside("fire", clampf(fire / 1.6, 0.0, 1.0) * flick); camp.outside("moon", 1.5); camp.glass.set_shader_parameter("lit", lit); var w := power * weak * (1.0 - .04 * sin(_now * 31.0) * sin(_now * 7.0))
	beam.light_energy = 3.2 * w; for q in [camp.bag, camp.you]: q.set_shader_parameter("lamp_at", Vector4(lamp.position.x, lamp.position.y, lamp.position.z, 3.2 * w if lamp.visible else 0.0))
	(lens.material_override as ShaderMaterial).set_shader_parameter("power", 1.1 * w); lens.visible = w > .01; cold.light_energy = .10 if _over < -8.0 or _gape else cold.light_energy
	if lit > .01: warm.position = Camp.LANTERN - Vector3(0, .11, 0); warm.light_color = Color(1, .74, .42); warm.light_energy = .85 * lit
	elif w > .01 or _near_light > 0.0:       # what the cloth throws back, and more of it from behind you for whatever comes close to your face
		var q := lamp.position - lamp.basis.z * 1.0; var n := smoothstep(0.0, 1.0, _near_light); warm.position = Vector3(clampf(q.x, -.45, .45), .78 - .26 * _heave, clampf(q.z, -1.3, -.1)).lerp(Vector3(.10, 1.02, -.02), n); warm.light_color = Color(1, .81, .57); warm.light_energy = lerpf((_fill + .20 * _heave) * w, .60 * maxf(w, .4), n) * (1.0 - maw.room)
	else: warm.position = Vector3(-.4, .5, -.9); warm.light_color = Color(1, .50, .20); warm.light_energy = .13 * fire * flick
	if not maw.on:
		var clear := 1.0                                     # a hand in front of it, and it does not dazzle you
		for h in p.hands: if h.seen: clear = minf(clear, smoothstep(.045, .085, Geometry3D.get_closest_point_to_segment(h.palm(), e, lamp.position).distance_to(h.palm())))
		_clear = lerpf(_clear, clear, 1.0 - exp(-dt * 14.0)); var way := -lamp.basis.z; p.beam(lamp.position, .22 * _clear * w * smoothstep(.55, 1.0, way.dot((e - lamp.position).normalized())) if lamp.visible and not _coiled else 0.0); camp.outside("search", far_lights)
		if _loops.has("sn_crawl_loop"):
			if _in_bag or rattler.left() > .05: _loops["sn_crawl_loop"].pos = rattler.at(.2); _level("sn_crawl_loop", linear_to_db(clampf(rattler_goes.pace * 7.0, .001, .9)) + (2.0 if _in_bag else 0.0))
			else: _loops["sn_crawl_loop"].pos = Vector3(.1 * sin(_now * .3), .2, -.9); _level("sn_crawl_loop", linear_to_db(clampf(den.busy * .75, .001, 1.3)))
	else: p.beam(Vector3.ZERO, 0.0); maw.beat = exp(-fmod(_now * .75, 1.0) * 5.0)
	_said -= dt; _duck = move_toward(_duck, 1.0 if _said > 0.0 else 0.0, dt * 4.0); Snd.duck(-6.0 * _duck)
## Of the one in the bag there is nothing to be seen but what has come out of it.
var _veiled := -99.0
func _veil(z: float) -> void:
	if absf(z - _veiled) < .0005: return
	_veiled = z; var m := sn.herd("viper").multimesh.mesh; for i in m.get_surface_count(): (m.surface_get_material(i) as ShaderMaterial).set_shader_parameter("veil", z)
## The hump in the bag.
func _lump() -> PackedVector4Array:
	var o := PackedVector4Array(); var n := rattler.long()
	for i in range(11, -1, -1):
		var back := n * .92 * i / 11.0; var q := rattler.at(back); if q.z > camp.zip - .015: break
		o.append(Vector4(q.x, q.y - .004, q.z, rattler.thick() * (.62 + .55 * sin(PI * clampf(back / n, 0.0, 1.0))) + .006))
	return o
## The water shows where they swim.
func _swimmers() -> void:
	var o: Array[Vector4] = []
	for s in sn.all:
		if o.size() == 6: break
		if s.shown and s != big: var q := s.at(); if q.z < -2.35 and q.y < Camp.WATER + .06: var f := s.heading(.02); var h := Vector2(f.x, f.z).normalized(); o.append(Vector4(q.x, q.z, h.x, h.y))
	camp.water.set_shader_parameter("swims", o.size()); o.resize(6); camp.water.set_shader_parameter("swim", o)
func _nearest(s: Snakes.Snake, q: Vector3) -> float:
	var b := INF; var k := 0; for i in range(maxi(s.many - 120, 0), s.many): var d := s._p(i).distance_to(q); if d < b: b = d; k = i
	return k
