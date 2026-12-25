class_name WindowRoom
extends Node3D
## The main menu. A round room with twelve windows, one for each fear. The ones that are ready can be opened:
## look at one, pinch, and lift the sash. None of them shows you what is going to happen.

signal chosen(i: int)

const SIDES := 12
const R := 2.30                          # from the middle of the room to each window
const SILL := .86
const W := .80
const H := 1.26
const ORDER: Array[int] = [11, 0, 10, 1, 9, 2, 8, 3, 7, 4, 6, 5]     # episode number to wall, nearest the front first

var p: Player
var episodes: Array = []
var opened := false

var _walls: Array[Node3D] = []
var _sash: Array[Node3D] = []
var _lit: Array[float] = []
var _tell: Array[Callable] = []          # called each frame with (how awake 0..1, seconds)
var _name: Label3D
var _about: Label3D
var _looking := -1
var _held := false
var _grab_y := 0.0
var _grab_t := 0.0
var _grab_hand: Hand
var _lift := 0.0
var _rumble
var _sounds := {}
var _env: Environment
var _t := 0.0
var _ready_at := 1.2
var _lamp: OmniLight3D

func setup(player: Player, list: Array) -> void:
	p = player; episodes = list
	var we := WorldEnvironment.new(); _env = Environment.new(); _env.background_mode = Environment.BG_COLOR; _env.background_color = Color.BLACK
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; _env.ambient_light_color = Color(.150, .155, .170); _env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; _env.tonemap_white = 3.0
	we.environment = _env; add_child(we)
	_build()
	_sounds["attic"] = Snd.play("attic_loop", null, -13.0, "World")

# ---------------------------------------------------------------- the room

func _build() -> void:
	var wood := Mat.baked("planks", 1.0).duplicate() as StandardMaterial3D; wood.albedo_color = Color(.62, .58, .55)
	var trim := Mat.baked("planks", 1.0).duplicate() as StandardMaterial3D; trim.albedo_color = Color(.36, .33, .31)
	var pale := Mat.baked("planks", 1.0)
	var paper := Mat.baked("paper", 1.0)
	var still := Node3D.new(); add_child(still)
	# floor boards and a roof that comes to a point
	Build.panel(still, Vector3.ZERO, Vector2(5.4, 5.4), Vector3.UP, Vector3.FORWARD, wood, Rect2(0, 0, 4.5, 4.5))
	var side := 2.0 * R * tan(PI / SIDES)
	for w in SIDES:
		var a := (w + .5) * TAU / SIDES; var n := Node3D.new(); add_child(n); _walls.append(n)
		n.transform = Transform3D(Basis(Vector3.UP, -a), Vector3(sin(a), 0, -cos(a)) * R)                # local: x to the right, z back into the room
		var still_w := Node3D.new(); n.add_child(still_w); _wall(still_w, side, wood, trim, paper, w)
		Build.merge(still_w)
		var m := Node3D.new(); still.add_child(m); m.transform = n.transform
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var tip := Vector3(0, 3.75, -.0) + Vector3(0, 0, R)
		var e0 := Vector3(-side * .5, 2.78, 0); var e1 := Vector3(side * .5, 2.78, 0); var nn := (tip - e0).cross(e1 - e0).normalized()
		for q in [[e0, Vector2(0, 0)], [e1, Vector2(1.0, 0)], [tip, Vector2(.5, 2.1)]]: st.set_normal(-nn if nn.y > 0 else nn); st.set_tangent(Plane(Vector3.RIGHT, 1.0)); st.set_uv(q[1]); st.add_vertex(q[0])
		for k in [0, 2, 1]: st.add_index(k)
		var roof := MeshInstance3D.new(); roof.mesh = st.commit(); var rm := trim.duplicate() as StandardMaterial3D; rm.cull_mode = BaseMaterial3D.CULL_DISABLED; rm.albedo_color = Color(.50, .46, .43); roof.material_override = rm; m.add_child(roof)
		var r := Build.beam(m, Vector3.ZERO, Vector3(.07, .09, 2.5), trim, w % 8); var from := Vector3(-side * .5, 2.76, 0); var z := (tip - from).normalized(); var x := Vector3.UP.cross(z).normalized(); r.transform = Transform3D(Basis(x, z.cross(x), z), (from + tip) * .5)
	Build.merge(still)
	for i in episodes.size(): _window(i)
	for i in range(episodes.size(), SIDES): _shuttered(i, pale, trim)
	_lit.resize(SIDES); _lit.fill(0.0)
	_lamp = OmniLight3D.new(); _lamp.position = Vector3(0, 2.50, 0); _lamp.omni_range = 5.5; _lamp.light_color = Color(1.0, .72, .44); _lamp.light_energy = 1.5; _lamp.omni_attenuation = 1.1; _lamp.light_specular = .4; add_child(_lamp)
	var metal := Mat.plain(Color(.10, .09, .08), .5, .7)
	Build.tube(self, Vector3(0, 2.74, 0), Vector3(0, 3.7, 0), .006, metal, 6)
	var cap := CylinderMesh.new(); cap.top_radius = .03; cap.bottom_radius = .10; cap.height = .07; Build.mesh(self, cap, Vector3(0, 2.72, 0), metal)
	var flame := SphereMesh.new(); flame.radius = .022; flame.height = .06; Build.mesh(self, flame, Vector3(0, 2.62, 0), Mat.glow(Color(1.0, .70, .34), 1.0))
	# lettering
	_text("Scream Therapy", Vector3(0, 2.555, -2.12), 150, Color(.80, .77, .70))
	_text("Every window is a session. Look at one, pinch, and lift it open.\nTo stop at any time, hold both hands over your eyes, or hold B or Y.", Vector3(0, 2.355, -2.10), 40, Color(.70, .68, .62))
	_name = _text("", Vector3.ZERO, 104, Color(.88, .86, .78)); _about = _text("", Vector3.ZERO, 50, Color(.70, .70, .66))

func _text(t: String, at: Vector3, size: int, c: Color) -> Label3D:
	var l := Label3D.new(); l.text = t; l.font = load("res://art/covered_by_your_grace.ttf"); l.font_size = size; l.pixel_size = .0015; l.modulate = c; l.outline_size = 0; l.position = at; l.line_spacing = 6
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; l.render_priority = 5
	add_child(l)
	return l

func _wall(n: Node3D, side: float, wood: Material, trim: Material, paper: Material, w: int) -> void:
	var top := SILL + H; var g := (side - W) * .5
	for s in [-1.0, 1.0]: Build.panel(n, Vector3(s * (W * .5 + g * .5), SILL + (2.78 - SILL) * .5, 0), Vector2(g, 2.78 - SILL), Vector3.BACK, Vector3.UP, paper, Rect2(.1 * w + (.0 if s < 0 else (W + g) / 1.2), 0, g / 1.2, (2.78 - SILL) / 1.2))
	Build.panel(n, Vector3(0, top + (2.78 - top) * .5, 0), Vector2(W, 2.78 - top), Vector3.BACK, Vector3.UP, paper, Rect2(.1 * w + g / 1.2, 0, W / 1.2, (2.78 - top) / 1.2))
	Build.panel(n, Vector3(0, SILL * .5, .0), Vector2(side, SILL), Vector3.BACK, Vector3.UP, trim, Rect2(.125 * w, 0, 1.0, SILL / 1.2))
	Build.beam(n, Vector3(0, SILL - .035, .015), Vector3(side, .05, .05), trim, w % 8); Build.beam(n, Vector3(0, .07, .012), Vector3(side, .14, .03), trim, (w + 3) % 8); Build.beam(n, Vector3(0, 2.74, .02), Vector3(side, .09, .05), trim, (w + 5) % 8)
	for s in [-1.0, 1.0]:
		Build.beam(n, Vector3(s * side * .5, 1.39, .0), Vector3(.07, 2.78, .07), trim, (w + 1) % 8)
		Build.beam(n, Vector3(s * (W * .5 + .040), SILL + H * .5, .018), Vector3(.085, H + .06, .036), wood, (w + 2 + int(s)) % 8)      # casing
		Build.beam(n, Vector3(s * (W * .5 + .001), SILL + H * .5, -.07), Vector3(.016, H, .15), trim, (w + 4) % 8)                       # the depth of the wall
	Build.beam(n, Vector3(0, top + .045, .022), Vector3(W + .24, .09, .044), wood, (w + 6) % 8); Build.beam(n, Vector3(0, SILL + .012, .035), Vector3(W + .26, .034, .17), wood, (w + 7) % 8)
	Build.beam(n, Vector3(0, top - .001, -.07), Vector3(W, .016, .15), trim, (w + 4) % 8); Build.beam(n, Vector3(0, SILL + .004, -.09), Vector3(W, .016, .13), wood, (w + 7) % 8)

## One of the two sliding halves: a frame, a cross, and the glass.
func _half(to: Node3D, y: float, z: float, m: Material, glass: Material, b: int) -> Node3D:
	var n := Node3D.new(); to.add_child(n); n.position = Vector3(0, y, z); var h := H * .5 + .02; var f := Node3D.new(); n.add_child(f)
	for s in [-1.0, 1.0]: Build.beam(f, Vector3(s * (W * .5 - .022), h * .5, 0), Vector3(.040, h, .032), m, b); Build.beam(f, Vector3(0, h * .5 + s * (h * .5 - .020), 0), Vector3(W - .02, .042, .034), m, (b + 1) % 8)
	Build.beam(f, Vector3(0, h * .5, 0), Vector3(.018, h, .022), m, (b + 2) % 8); Build.beam(f, Vector3(0, h * .5, 0), Vector3(W, .018, .022), m, (b + 3) % 8)
	Build.merge(f)
	var g := Build.panel(n, Vector3(0, h * .5, 0), Vector2(W - .06, h - .06), Vector3.BACK, Vector3.UP, glass); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

func _window(i: int) -> void:
	var n := _walls[ORDER[i]]; var wood := Mat.baked("planks", 1.0).duplicate() as StandardMaterial3D; wood.albedo_color = Color(.92, .90, .86)
	var glass := ShaderMaterial.new(); glass.shader = load("res://menu/pane.gdshader"); glass.set_shader_parameter("dirt", load("res://art/glass_a.png"))
	var low := glass.duplicate() as ShaderMaterial
	_half(n, SILL + H * .5 - .01, -.085, wood, glass, 1); _sash.append(_half(n, SILL + .015, -.050, wood, low, 4))
	var inv := (Transform3D(n.transform.basis * Basis(Vector3.RIGHT, Vector3.UP, Vector3.FORWARD), n.transform * Vector3(0, SILL, 0))).affine_inverse()
	match episodes[i]["window"]:
		"brick":
			Build.panel(n, Vector3(0, SILL + H * .5, -.185), Vector2(W + .1, H + .1), Vector3.BACK, Vector3.UP, Mat.baked("brick", 1.3), Rect2(.1, .1, (W + .1) / 1.2, (H + .1) / 1.2))
			var l := Build.soft_light(n, Vector3(.10, SILL + H - .06, -.125), Color(.80, .92, 1.0), .5, 1.5); l.omni_attenuation = 1.4
			_tell.append(func(k: float, t: float):
				var hum := 1.0 if sin(t * 1.7) + sin(t * 4.1) > -1.5 else .35
				l.light_energy = (.55 + 1.0 * k) * hum
				var br := .5 - .5 * cos(t * 1.55); low.set_shader_parameter("fog", k * (.55 + .45 * br)))
		"sea":
			var m := ShaderMaterial.new(); m.shader = load("res://menu/sea_window.gdshader"); m.set_shader_parameter("to_window", inv)
			Build.panel(n, Vector3(0, SILL + H * .5, -.135), Vector2(W + .02, H + .02), Vector3.BACK, Vector3.UP, m)
			var l2 := Build.soft_light(n, Vector3(0, SILL + .80, .30), Color(.50, .80, .95), .5, 3.6); glow(n, Vector3(0, SILL + .74, .02), 2.3, Color(.35, .62, .75), .13)
			_tell.append(func(k: float, t: float):
				l2.light_energy = (1.5 + 1.3 * k) * (1.0 + .10 * sin(t * 1.3) + .06 * sin(t * 2.9)); m.set_shader_parameter("awake", k); m.set_shader_parameter("bright", .74 + .30 * k))

		"height":
			var m := ShaderMaterial.new(); m.shader = load("res://menu/height_window.gdshader"); m.set_shader_parameter("to_window", inv)
			Build.panel(n, Vector3(0, SILL + H * .5, -.135), Vector2(W + .02, H + .02), Vector3.BACK, Vector3.UP, m)
			var l3 := Build.soft_light(n, Vector3(0, SILL + .55, .30), Color(1.0, .56, .34), .5, 3.0); glow(n, Vector3(0, SILL + .50, .02), 2.0, Color(.80, .38, .20), .08)
			_tell.append(func(k: float, _t3: float): l3.light_energy = .8 + .8 * k; m.set_shader_parameter("awake", k))

		"neon":
			var m := ShaderMaterial.new(); m.shader = load("res://menu/neon_window.gdshader"); m.set_shader_parameter("cloth", load("res://art/curtain_a.png"))
			Build.panel(n, Vector3(0, SILL + H * .5, -.135), Vector2(W + .02, H + .02), Vector3.BACK, Vector3.UP, m)
			var l4 := Build.soft_light(n, Vector3(0, SILL + .70, .30), Color(1.0, .20, .12), .5, 3.0); var g4 := glow(n, Vector3(.06, SILL + .78, .02), 1.9, Color(.90, .16, .10), .10)
			_tell.append(func(k: float, t: float):
				var on := smoothstep(.0, .06, fmod(t, 2.3)) * (1.0 - smoothstep(1.35, 1.42, fmod(t, 2.3))) * (.92 + .08 * sin(t * 61.0)); l4.light_energy = (.10 + 1.5 * on) * (.7 + .7 * k); g4.visible = on > .5; m.set_shader_parameter("awake", k); m.set_shader_parameter("lit", on))

		"feather":
			var m := ShaderMaterial.new(); m.shader = load("res://menu/bird_window.gdshader"); m.set_shader_parameter("to_window", inv)
			Build.panel(n, Vector3(0, SILL + H * .5, -.135), Vector2(W + .02, H + .02), Vector3.BACK, Vector3.UP, m)
			var l5 := Build.soft_light(n, Vector3(0, SILL + .70, .30), Color(.86, .80, .58), .5, 3.0); var seen := {"many": .08, "was": false}
			_tell.append(func(k: float, _t5: float):
				if k > .6: seen["was"] = true
				elif k < .04 and seen["was"]: seen["was"] = false; seen["many"] = minf(seen["many"] * 1.7 + .04, .97); m.set_shader_parameter("many", seen["many"])
				l5.light_energy = .7 + .7 * k; m.set_shader_parameter("awake", k))

func _shuttered(i: int, pale: Material, trim: Material) -> void:
	var n := _walls[ORDER[i]]; var r := RandomNumberGenerator.new(); r.seed = 40 + i; var s := Node3D.new(); n.add_child(s)
	var tints := [Color(.55, .42, .22), Color(.22, .30, .42), Color(.40, .22, .16), Color(.30, .40, .28), Color(.27, .25, .21)]
	var m := ShaderMaterial.new(); m.shader = load("res://menu/behind.gdshader"); m.set_shader_parameter("tint", tints[i % 5]); m.set_shader_parameter("seed", r.randf())
	Build.panel(n, Vector3(0, SILL + H * .5, -.13), Vector2(W, H), Vector3.BACK, Vector3.UP, m)
	var lv := W * .5
	for side in [-1.0, 1.0]:
		var x: float = side * lv * .5
		for e in [-1.0, 1.0]: Build.beam(s, Vector3(x + e * (lv * .5 - .024), SILL + H * .5, -.045), Vector3(.044, H, .030), trim, r.randi() % 8)
		for y in [SILL + .035, SILL + H * .5, SILL + H - .035]: Build.beam(s, Vector3(x, y, -.045), Vector3(lv, .066, .028), trim, r.randi() % 8)
		for k in 22:
			var y: float = SILL + .085 + (H - .17) * (k + .5) / 22.0
			if absf(y - SILL - H * .5) < .05 or r.randf() < .04: continue
			var b := Build.beam(s, Vector3.ZERO, Vector3(lv - .085, .0065, .046), trim, r.randi() % 8); b.position = Vector3(x, y, -.045); b.rotation = Vector3(.72 + r.randf_range(-.05, .05), 0, r.randf_range(-.012, .012))
	for k in 1 + r.randi() % 3:
		var b := Build.beam(s, Vector3.ZERO, Vector3(W + r.randf_range(.10, .28), r.randf_range(.10, .15), .022), pale, r.randi() % 8); b.position = Vector3(r.randf_range(-.03, .03), SILL + H * (.22 + .27 * k) + r.randf_range(-.05, .05), .055 + .004 * k); b.rotation.z = r.randf_range(-.16, .16)
	Build.merge(s)
	_tell.append(func(k: float, _t2: float): m.set_shader_parameter("awake", k))

# ---------------------------------------------------------------- looking and opening

func _process(dt: float) -> void:
	_t += dt
	_lamp.light_energy = 1.5 * (1.0 + .05 * sin(_t * 7.0) + .04 * sin(_t * 11.3) + .03 * sin(_t * 23.0))
	var z := -p.cam.global_basis.z; z.y = 0.0; var best := -1; var most := .955
	for w in SIDES:
		var c := (_walls[w].global_position - p.eye()); c.y = 0.0; var d := c.normalized().dot(z.normalized())
		if d > most: most = d; best = ORDER.find(w)
	if not _held and not opened: _look_at(best)
	for i in SIDES:
		_lit[i] = lerpf(_lit[i], 1.0 if i == _looking else 0.0, 1.0 - exp(-dt * 2.6)); _tell[i].call(_lit[i], _t)
	for l in [_name, _about]: l.modulate.a = lerpf(l.modulate.a, 1.0 if _looking >= 0 else 0.0, 1.0 - exp(-dt * 6.0))
	if opened or _t < _ready_at: return
	_open(dt)

func _look_at(i: int) -> void:
	if i == _looking: return
	_looking = i
	for k in _sounds.keys():
		if k != "attic": Snd.fade(_sounds[k], -40.0, .8, true); _sounds.erase(k)
	if i < 0: return
	var n := _walls[ORDER[i]]; var at := n.global_transform * Vector3(0, SILL + .7, -.3)
	_name.global_transform = n.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, SILL - .150, .16)); _about.global_transform = n.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, SILL - .275, .16))
	if i < episodes.size():
		_name.text = episodes[i]["name"]; _about.text = episodes[i]["about"]
		var v = Snd.play(episodes[i]["sound"], at, -6.0, "World", 1.4); v.gain = -30.0; Snd.fade(v, 0.0, 1.2); _sounds["w"] = v
	else:
		_name.text = "Not yet"; _about.text = ""
		if _t > 2.0: Snd.play("shutter%d" % (i % 2), at, -10.0, "World", 1.2, randf_range(.9, 1.1))

func _pincher() -> Hand:
	for h in p.hands:
		if h.pinching(): return h
	return null

func _open(dt: float) -> void:
	var h := _pincher(); var on := h != null or Input.is_key_pressed(KEY_SPACE)
	if not on: _ready_at = 0.0
	if on and not _held and _looking >= 0 and _looking < episodes.size() and _ready_at == 0.0:
		_held = true; _grab_hand = h; _grab_y = h.palm().y if h else 0.0; _grab_t = 0.0
		_rumble = Snd.play("sash_up", _sash[_looking], -4.0, "World", 1.4)
		if h: h.buzz(.4, .05)
	if not _held: return
	_grab_t += dt
	var goal := .05
	if _grab_hand and _grab_hand.seen: goal = clampf(.05 + (_grab_hand.palm().y - _grab_y) * 1.9, .0, H * .5)
	if _grab_t > 1.1 and goal < .12 or _grab_hand == null: goal = maxf(goal, .05 + (_grab_t - .3) * .55)       # just holding on works too
	var was := _lift; _lift = lerpf(_lift, goal, 1.0 - exp(-dt * 9.0))
	if _grab_hand and absf(_lift - was) > .0008: _grab_hand.buzz(.16, .02)
	if not on and _lift < .36:
		var v := _looking; _held = false; Snd.stop(_rumble); var from := _lift; _lift = 0.0
		create_tween().tween_method(func(k): _set_sash(v, k), from, 0.0, .10 + from * .5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		get_tree().create_timer(.08 + from * .5).timeout.connect(func(): Snd.play("sash_drop", _sash[v], -4.0, "World", 1.4))
		return
	_set_sash(_looking, _lift)
	if _lift >= .36:
		opened = true; var v := _looking
		create_tween().tween_method(func(k): _set_sash(v, k), _lift, H * .5 - .06, .7).set_trans(Tween.TRANS_SINE)
		if _sounds.has("w"): Snd.fade(_sounds["w"], 9.0, .8)
		get_tree().create_timer(.65).timeout.connect(func(): Snd.play("sash_drop", _sash[v], -9.0, "World", 1.4, 1.2))
		get_tree().create_timer(1.5).timeout.connect(func(): chosen.emit(v))

func _set_sash(i: int, y: float) -> void: _sash[i].position.y = SILL + .015 + y

func glow(to: Node3D, at: Vector3, size: float, c: Color, power: float) -> MeshInstance3D:
	var m := ShaderMaterial.new(); m.shader = load("res://core/glow.gdshader"); m.set_shader_parameter("tint", c); m.set_shader_parameter("power", power)
	var q := QuadMesh.new(); q.size = Vector2(size, size); var g := Build.mesh(to, q, at, m); g.extra_cull_margin = size
	return g
