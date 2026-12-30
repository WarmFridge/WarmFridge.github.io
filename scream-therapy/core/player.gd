class_name Player
extends XROrigin3D
## The headset, the hands, your eyelids and your breath.

signal wants_out                         ## held both hands over the eyes, or B / Y

var cam: XRCamera3D
var hands: Array[Hand] = []
var xr := false
var flat_look := Vector2.ZERO            # desktop preview only
var limits := AABB()                     # the head cannot leave this box
var walls: Callable                      # or this room: takes a point and how near it may come, returns the way out
var awake := false                       # the headset is on and showing the game
var breathing := false
var pulse := 0.0                         # heart rate, 0 = silent
var breath := 0.0                        # -1..1, chest movement for the sheet

var _lids: ShaderMaterial
var _pads: Array[XRController3D] = []
var _eye := Vector3(0, 1.5, 0)
var _gaze := Vector3.FORWARD
var _crown := Vector3.UP
var _out := 0.0
var _beat := 0.0
var _next_breath := 0.0
var _hard := false
var _which := 0
var _in := true
var _breath_t := 0.0
var _breath_len := 1.0
var _bumped := false
var still := 0.0                         # how much the hands have been moving, for people to notice

func _ready() -> void:
	cam = XRCamera3D.new(); cam.near = 0.02; cam.far = 60.0; cam.fov = 80
	add_child(cam)
	Snd.ear = cam
	var ball := MeshInstance3D.new()
	var s := SphereMesh.new(); s.radius = 0.06; s.height = 0.12; s.radial_segments = 48; s.rings = 32
	ball.mesh = s
	_lids = ShaderMaterial.new(); _lids.shader = load("res://core/lids.gdshader"); _lids.render_priority = 126      # only the loading title comes after them
	ball.material_override = _lids
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ball.extra_cull_margin = 10.0
	cam.add_child(ball)
	for i in 2:
		var c := XRController3D.new()
		c.tracker = "left_hand" if i == 0 else "right_hand"; c.pose = "grip"
		add_child(c); _pads.append(c)
		var h := Hand.new(); add_child(h); h.setup(i == 0); h.controller = c
		hands.append(h)
	_start_xr()

func _start_xr() -> void:
	var o := XRServer.find_interface("OpenXR") as OpenXRInterface
	if o == null or not o.is_initialized(): return
	xr = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	get_viewport().use_xr = true
	o.session_begun.connect(func():
		var rates := o.get_available_display_refresh_rates()
		if rates.has(72.0): o.display_refresh_rate = 72.0
		Engine.physics_ticks_per_second = 72)
	o.session_focussed.connect(func(): awake = true; rest(false))
	for s in [o.session_visible, o.session_synchronized, o.session_stopping]: s.connect(func(): if awake: rest(true))
	o.pose_recentered.connect(func(): place(_eye, _gaze, _crown))

## The headset's own menu is open, or nobody is wearing it: the game stands still, you can still look about, and your hands are gone until you are back.
func rest(on: bool) -> void:
	get_tree().paused = on
	if on: for h in hands: h.visible = false
	elif _out > 0.0: _out = 0.0

## Puts your eyes at a point in the scene, looking along gaze with the top of your head towards crown.
## Works whether you are really lying down or sitting up.
func place(eye: Vector3, gaze: Vector3, crown: Vector3) -> void:
	_off = Vector3.ZERO; _eye = eye; _gaze = gaze.normalized(); _crown = crown.normalized()
	var h := cam.transform if xr else Transform3D.IDENTITY
	var g := -h.basis.z
	var up: Vector3
	if g.y > 0.55:                         # flat on your back, looking at the ceiling
		g = Vector3.UP
		up = h.basis.y; up.y = 0.0; up = up.normalized()
	else:                                  # upright: straight ahead is straight up at the lamp
		g.y = 0.0; g = g.normalized(); up = Vector3.UP
	var here := Basis(g.cross(up), up, -g)
	var there := Basis(_gaze.cross(_crown), _crown, -_gaze)
	global_basis = there * here.transposed()
	global_position = eye - global_basis * h.origin

func slide_by(v: Vector3) -> void: global_position += v; _eye += v; limits.position += v
func eye() -> Vector3: return cam.global_position
func lids(v: float) -> void: _lids.set_shader_parameter("open", clampf(v, 0.0, 1.0))
var darkness := 0.0
func dark(v: float) -> void: darkness = clampf(v, 0.0, 1.0); _lids.set_shader_parameter("dark", darkness)
## Take the sight of one eye away (0 left, 1 right), or give both back.
var _lost := Vector2.ZERO
func lose_eye(i: int, sec: float) -> void: _lids.set_shader_parameter("one_view", not xr); create_tween().tween_method(func(v): _lost[i] = v; _lids.set_shader_parameter("lost", _lost), 0.0, 1.0, sec)
## The sides of your sight begin to go: 0 not at all, 1 a hole as big as a coin.
func narrow(v: float) -> void: _lids.set_shader_parameter("narrow", clampf(v, 0.0, 1.0))
func eyes_back() -> void: _lost = Vector2.ZERO; _lids.set_shader_parameter("lost", _lost)
## A light that blinds you more the straighter you look at it. 0 turns it off.
func beam(at: Vector3, v: float, c := Color(1, .96, .87)) -> void: _lids.set_shader_parameter("beam", Vector4(at.x, at.y, at.z, maxf(v, 0.0))); _lids.set_shader_parameter("beam_tint", c)
func glare(v: float, c := Color(1, .97, .9)) -> void: c.a = clampf(v, 0.0, 1.0); _lids.set_shader_parameter("glare", c)
func tween_lids(from: float, to: float, sec: float) -> void: create_tween().tween_method(lids, from, to, sec).set_trans(Tween.TRANS_SINE)
func tween_dark(from: float, to: float, sec: float) -> void: create_tween().tween_method(dark, from, to, sec)

func _process(dt: float) -> void:
	if not xr: _flat(dt)
	for i in 2:
		if hands[i].tracker == null:
			hands[i].tracker = XRServer.get_tracker("/user/hand_tracker/" + ("left" if i == 0 else "right")) as XRHandTracker
		hands[i].update(global_transform, dt)
	still = lerpf(still, maxf(hands[0].speed if hands[0].seen else 0.0, hands[1].speed if hands[1].seen else 0.0), 1.0 - exp(-dt * 3.0))
	_keep_head_in()
	_check_out(dt)
	_body(dt)

## Walls are as solid for your head as they are for your hands: the room stops, and you with it. Once you step back, it slowly comes back to where it was.
const FACE := .13
var _off := Vector3.ZERO
var _was := Vector3.ZERO
func _keep_head_out() -> void:
	var e := cam.global_position; var push := Vector3.ZERO
	for _i in 6:
		var o: Vector3 = walls.call(e + push, FACE)
		if o.length_squared() < 1e-8: break
		push += o
	if push.length_squared() > 1e-8:
		global_position += push; _off += push
		if not _bumped:
			Snd.play("m_thud", e + push - push.normalized() * .1, -16.0, "World", .5, 1.2)
			for h in hands: h.buzz(.4, .05)
		_bumped = true
	else:
		var gone := _off.limit_length(minf((e - _was).length() * .11, .02))
		if gone.length_squared() > 1e-9 and (walls.call(e - gone, FACE + .02) as Vector3) == Vector3.ZERO: global_position -= gone; _off -= gone
		if (walls.call(e, FACE + .03) as Vector3) == Vector3.ZERO: _bumped = false
	_was = cam.global_position

var bump := Callable()                   # (which way you were pushed back) instead of the knock on steel
func _keep_head_in() -> void:
	if walls.is_valid(): _keep_head_out()
	if limits.size == Vector3.ZERO: return
	var e := cam.global_position
	var q := e.clamp(limits.position, limits.end)
	var d := q - e
	if d.length() > 0.001:
		global_position += d
		if not _bumped and bump.is_valid(): bump.call(d)
		elif not _bumped:
			Snd.play("knock1", cam.global_position - d.normalized() * 0.12, -9.0, "Steel", 0.3)
			for h in hands: h.buzz(0.5, 0.06)
		_bumped = true
	elif e.distance_to(e.clamp(limits.position + Vector3.ONE * .02, limits.end - Vector3.ONE * .02)) < 0.001:
		_bumped = false

## Leaving never needs a menu: cover your eyes for a moment, or hold B or Y. It gets dark while you do, so you can tell it is working.
const HOLD := 1.5
func _check_out(dt: float) -> void:
	var over := 0; var to_eye := cam.global_transform.orthonormalized().affine_inverse()
	for h in hands:
		if h.seen:
			var q := to_eye * h.palm(); var facing := (to_eye.basis * h.palm_normal()).dot(-q.normalized())
			h.near_eyes = _covers(q, facing, h.left, .05 if h.near_eyes else 0.0); h.closing = _covers(q, facing, h.left, .15)
		elif h.closing: h.near_eyes = true            # a hand right in front of the headset covers its cameras too, so it was last seen on its way there
		if h.near_eyes: over += 1
	var held := over == 2 or _pads[0].is_button_pressed("by_button") or _pads[1].is_button_pressed("by_button") or Input.is_key_pressed(KEY_ESCAPE)
	_out = _out + dt if held else maxf(_out - dt * 2.0, 0.0)
	if held and _out > .1: for h in hands: h.buzz(.10 + .35 * _out / HOLD, .03)
	_lids.set_shader_parameter("cover", 1.0 if _out < -1.0 else smoothstep(.10, HOLD - .1, _out))
	if _out > HOLD:
		_out = -1000.0
		wants_out.emit()

## Whether a hand is in front of your eyes: q is the middle of the palm, seen from between them. With a controller in it a hand cannot come as near as a bare one: there is
## the headset, and then the controller, and nobody turns the palm quite flat. The better it faces you, the further off it may be. Somebody who is only looking at the back of a hand is not leaving.
static func _covers(q: Vector3, facing: float, left: bool, more := 0.0) -> bool:
	var side := -q.x if left else q.x
	return q.z < -.01 + more * .3 and side > -.09 - more and side < .17 + more and q.y > -.15 - more and q.y < .14 + more and q.length() < lerpf(.165, .27, smoothstep(-.10, .40, facing)) + more

func rearm() -> void:
	_out = 0.0
	for h in hands: h.near_eyes = false; h.closing = false

func _body(dt: float) -> void:
	if pulse > 0.0:
		_beat -= dt
		if _beat <= 0.0:
			_beat = 60.0 / pulse
			Snd.play("heart", null, -13.0 + clampf((pulse - 60.0) * 0.14, 0.0, 9.0), "Body")
	_breath_t += dt
	var u := clampf(_breath_t / _breath_len, 0.0, 1.0)
	breath = -cos(u * PI) * (1.0 if _in else -1.0)
	if not breathing: return
	_next_breath -= dt
	if _next_breath <= 0.0:
		_in = not _in
		var fast := clampf((pulse - 62.0) / 50.0, 0.0, 1.0)
		# Slow and soft, or short and through the mouth. The recordings are different ones: speeding one up is what makes a breath whistle.
		var hard := fast > .62 or (_hard and fast > .48); if _in: _hard = hard
		_which = (_which + 1 + randi() % (2 if _hard else 3)) % (3 if _hard else 4); var id := "breath_%s%s%d" % ["fast_" if _hard else "", "in" if _in else "out", _which]
		var p := (lerpf(.94, 1.06, clampf((fast - .5) * 2.0, 0.0, 1.0)) if _hard else lerpf(.90, 1.10, clampf(fast * 1.6, 0.0, 1.0))) * randf_range(.97, 1.03)
		Snd.play(id, null, (lerpf(-14.0, -10.0, fast) if _hard else lerpf(-18.0, -13.0, fast)) + randf_range(-1.0, 1.0), "Body", 1.0, p)
		_breath_len = Snd.length(id) / p
		_breath_t = 0.0
		_next_breath = _breath_len + ((lerpf(.12, .04, fast) if _in else lerpf(.42, .20, fast)) if _hard else (lerpf(.22, .06, fast) if _in else lerpf(1.4, .5, fast))) * randf_range(.85, 1.2)

func _flat(_dt: float) -> void:
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): flat_look -= Input.get_last_mouse_velocity() * 0.00004
	flat_look = flat_look.clamp(Vector2(-3.2, -1.35), Vector2(3.2, 1.35))
	cam.transform.basis = Basis.from_euler(Vector3(flat_look.y, flat_look.x, 0))
