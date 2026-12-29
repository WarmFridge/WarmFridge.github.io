class_name WindowRoom
extends Node3D
## The main menu. A room with twelve windows, one for each fear, and the title on the wall in front of you. The windows that are ready can be opened:
## look at one, pinch, and lift the sash. None of them shows you what is going to happen, but something always gets in.

signal chosen(i: int)

const SIDES := 12                        # windows
const ROUND := 2.4854                    # from the middle of the room to every corner
const HALF := deg_to_rad(19.0)           # the wall with the title is wider than the others: this much to either side
const STEP := (TAU - 2.0 * HALF) / SIDES
const R := ROUND * cos(STEP * .5)        # from the middle to a window
const SIDE := 2.0 * ROUND * sin(STEP * .5)
const FRONT := ROUND * cos(HALF)
const WIDE := 2.0 * ROUND * sin(HALF)
const SILL := .80
const W := .80
const H := 1.16
const TALL := 2.78
const SIGN := 2.215                      # the middle of the name above each window
const TOP := 2.42                        # the picture of the title hangs from here
const ORDER: Array[int] = [11, 0, 10, 1, 9, 2, 8, 3, 7, 4, 6, 5]     # window number to wall, nearest the title first
const LATER: Array[String] = ["w_clowns_loop", "w_spiders_loop"]

var p: Player
var episodes: Array = []
var opened := false

var _walls: Array[Node3D] = []           # twelve windows, and then the title
var _out: Array[Vector3] = []            # which way each of them faces, from the middle
var _far: Array[float] = []
var _in: Array[Transform3D] = []
var _sash := {}
var _lit: Array[float] = []
var _tell: Array[Callable] = []          # called each frame with (how awake 0..1, seconds)
var _glass: Array[ShaderMaterial] = []   # what is behind each window
var _signs: Array[ShaderMaterial] = []
var _spills := {}
var tempest := {}                        # the weather behind the ninth window
var nest: ShaderMaterial                 # what somebody has filled the seventh window with
var night: NightSill                     # the candle behind the eighth
var surgeon: Surgeon                     # behind the curtain of the window with the needles
var tickets: Node3D                       # what comes down when you try a window that is nailed shut
var _coming := {}                        # and those that are just coming off
var _nailed := {}                        # window number to the boards on it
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
var _hang: Node3D
var _flame: ShaderMaterial
var _title: SpotLight3D
var _bulb: StandardMaterial3D
var _paper_flat: Array = []              # the sheets on the floor
var _creep := 0.0
var _dim := 1.0
var _wind := 0.0
var _ang := Vector2(.014, .006)          # how far the lamp hangs from straight down, and how fast that changes
var _vel := Vector2.ZERO
var _up := 1.0                           # how far the room has come to life
var _shine := 1.0                        # the light over the title
var _next_creak := 6.0
var _form: Consent                       # the first time: nothing else is there until it is signed
var _floor: Node3D
var _r := RandomNumberGenerator.new()

func setup(player: Player, list: Array) -> void:
	p = player; episodes = list
	var we := WorldEnvironment.new(); _env = Environment.new(); _env.background_mode = Environment.BG_COLOR; _env.background_color = Color.BLACK
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; _env.ambient_light_color = Color(.150, .155, .170); _env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; _env.tonemap_white = 3.0
	we.environment = _env; add_child(we)
	_build()
	for i in episodes.size(): var s := Spill.new(); _walls[ORDER[i]].add_child(s); s.setup(self, episodes[i]["window"]); _spills[i] = s
	if not Consent.done: _form = Consent.new(); add_child(_form); _form.setup(self, p)
	_day(0.0)
	p.walls = solid
	for h: Hand in p.hands: h.walls = _solid_for.bind(h); h.hit.connect(_knock)

## The room, and the stand in front of you unless the hand is busy with what lies on it.
func _solid_for(q: Vector3, near: float, h: Hand) -> Vector3:
	var o := solid(q, near); if o != Vector3.ZERO: return o
	if tickets.visible: return tickets.out(q, near)
	return Vector3.ZERO if _form == null or _form.has(h) else _form.out(q, near)

## One after the other, all round you, the windows come off their catches.
func _unlock() -> void:
	var r := range(episodes.size()); r.sort_custom(func(a, b): return _out[ORDER[a]].x < _out[ORDER[b]].x)
	for i: int in r: if not _nailed.has(i): _click(i); await get_tree().create_timer(_r.randf_range(.24, .40)).timeout
func _click(i: int) -> void:
	Snd.play("latch%d" % (_r.randi() % 3), _walls[ORDER[i]].global_transform * Vector3(0, SILL + H * .5, .02), 0.0, "World", 1.6, _r.randf_range(.92, 1.08)); _jolt(i, .016)
func _jolt(i: int, y: float) -> void: var t := create_tween(); t.tween_method(func(k: float): _set_sash(i, k), 0.0, y, .07); t.tween_method(func(k: float): _set_sash(i, k), y, .0, .16)

func _exit_tree() -> void:
	if _form: _form.let_go()
	tickets.let_go(); Shop.changed.disconnect(_freed)
	p.walls = Callable()
	for h in p.hands: h.walls = Callable()

## The first time there is only a form to sign, in a light of its own. Signed, it goes down through the floor, and it is dark. Then the title, under a lamp that takes a moment to catch, and then the room.
## After that the room is simply there.
func enter(first: bool) -> void:
	_t = 0.0; _ready_at = 9e9 if _form else 5.2 if first else 1.2
	_sounds["attic"] = Snd.play("attic_loop", null, -15.0, "World"); var asked := _form != null
	if asked: _shine = 0.0; _day(0.0); await _paper(); _t = 0.0; _ready_at = 7.0
	var music := func(sec: float): for q in [["record", "m_record_loop", _far_room(), -3.0, 4.0], ["strings", "m_strings_loop", null, -15.0, 1.0]]: var v = Snd.play(q[1], q[2], q[3], "World", q[4]); v.gain = -40.0; Snd.fade(v, 0.0, sec); _sounds[q[0]] = v
	if not first and not asked: _day(1.0); music.call(2.5); return
	_shine = 0.0; _day(0.0)
	for q in [[1.0, .55], [1.08, 0.0], [1.42, .35], [1.47, .0], [1.60, .8], [1.68, .25], [1.76, 1.0]]:
		await _until(q[0]); _shine = q[1]
		if q[0] in [1.0, 1.42, 1.60]: Snd.play("m_lamp%d" % (0 if q[0] == 1.0 else 1), _title.global_position, -2.0, "World", 1.4, _r.randf_range(.95, 1.08))
	music.call(3.0); await _until(4.4); await create_tween().tween_method(_day, 0.0, 1.0, 2.2).set_trans(Tween.TRANS_SINE).finished
	if asked: _unlock()
func _paper() -> void:
	await _until(1.0); await _form.wake(); await _form.signed; await get_tree().create_timer(.9).timeout
	await _floor.go(_form, func(v: float): _form.beam = v, p.hands); await get_tree().create_timer(.5).timeout
	_form.queue_free(); _form = null
func _until(t: float) -> void: while _t < t: await get_tree().process_frame
func _far_room() -> Vector3: return Vector3(3.2, .4, 5.4)
func _day(v: float) -> void:
	_up = v; _env.ambient_light_energy = v
	for m in _glass + _signs: m.set_shader_parameter("room_up", v)

# ---------------------------------------------------------------- the room

func _build() -> void:
	var wood := Mat.baked("planks", 1.0).duplicate() as StandardMaterial3D; wood.albedo_color = Color(.62, .58, .55)
	var trim := Mat.baked("planks", 1.0).duplicate() as StandardMaterial3D; trim.albedo_color = Color(.36, .33, .31)
	var pale := Mat.baked("planks", 1.0)
	var paper := Mat.baked("paper", 1.0)
	var still := Node3D.new(); add_child(still)
	# floor boards and a roof that comes to a point
	_floor = load("res://menu/trap.gd").new(); add_child(_floor); _floor.setup(wood, trim, Consent.done)
	var under := trim.duplicate() as StandardMaterial3D; under.cull_mode = BaseMaterial3D.CULL_DISABLED; under.albedo_color = Color(.50, .46, .43); var tip := Vector3(0, 3.75, 0)
	for w in SIDES + 1:
		var a := HALF + (w + .5) * STEP if w < SIDES else 0.0; var half := STEP * .5 if w < SIDES else HALF; var n := Node3D.new(); add_child(n); _walls.append(n); _out.append(Vector3(sin(a), 0, -cos(a))); _far.append(R if w < SIDES else FRONT)
		n.transform = Transform3D(Basis(Vector3.UP, -a), _out[w] * _far[w]); _in.append(n.transform.affine_inverse())                # local: x to the right, z back into the room
		var still_w := Node3D.new(); n.add_child(still_w)
		if w < SIDES: _wall(still_w, SIDE, wood, trim, paper, w)
		else: _front(n, still_w, trim, paper)
		Build.merge(still_w)
		var e0 := Vector3(sin(a - half), 0, -cos(a - half)) * ROUND + Vector3(0, TALL, 0); var e1 := Vector3(sin(a + half), 0, -cos(a + half)) * ROUND + Vector3(0, TALL, 0); var nn := (tip - e0).cross(e1 - e0).normalized(); nn = -nn if nn.y > 0.0 else nn; var span := e0.distance_to(e1) / 1.2
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q in [[e0, Vector2(0, 0)], [e1, Vector2(span, 0)], [tip, Vector2(span * .5, 2.1)]]: st.set_normal(nn); st.set_tangent(Plane((e1 - e0).normalized(), 1.0)); st.set_uv(q[1]); st.add_vertex(q[0])
		for k in [0, 2, 1]: st.add_index(k)
		var roof := MeshInstance3D.new(); roof.mesh = st.commit(); roof.material_override = under; still.add_child(roof)
		var r := Build.beam(still, Vector3.ZERO, Vector3(.07, .09, 2.72), trim, w % 8); var from := e0 - Vector3(0, .02, 0); var z := (tip - from).normalized(); var x := Vector3.UP.cross(z).normalized(); r.transform = Transform3D(Basis(x, z.cross(x), z), (from + tip) * .5)
	Build.beam(still, HOOK + Vector3(0, .054, 0), Vector3(1.24, .11, .10), trim, 5)
	Build.merge(still)
	for i in episodes.size(): _window(i)
	for i in range(episodes.size(), SIDES): _shuttered(i, pale, trim)
	tickets = load("res://menu/tickets.gd").new(); add_child(tickets); tickets.setup(self, p, pale)
	for i in episodes.size(): if Shop.locked(_folder(i)): var b: Node3D = load("res://menu/boards.gd").new(); _walls[ORDER[i]].add_child(b); b.setup(SILL, pale, i); _nailed[i] = b
	Shop.changed.connect(_freed)
	for i in SIDES: _sign(i, trim)
	_lit.resize(SIDES); _lit.fill(0.0)
	_light(); _sheets()

func _folder(i: int) -> String: return (episodes[i]["script"] as String).get_base_dir().get_file()

## Somebody has a ticket for these: the boards come off, and the window you are looking at first.
func _freed(which: Array) -> void:
	var r := range(episodes.size()).filter(func(i): return _nailed.has(i) and _folder(i) in which); r.sort_custom(func(a, b): return _off_by(a) < _off_by(b))
	for i: int in r:
		var b: Node3D = _nailed[i]; b.off(); _coming[i] = true; b.down.connect(func(): _nailed.erase(i); _coming.erase(i); _click(i)); await get_tree().create_timer(.75).timeout
func _off_by(i: int) -> float: return -_out[ORDER[i]].dot(-p.cam.global_basis.z)

## An old lamp on a chain. It hangs from a beam, between you and the title, and it swings if you push it.
func _light() -> void:
	_hang = Node3D.new(); add_child(_hang); _hang.position = HOOK; _hang.add_child(load("res://menu/lamp.gd").new())
	_lamp = OmniLight3D.new(); _lamp.position = FLAME; _lamp.omni_range = 6.5; _lamp.light_color = Color(1.0, .72, .44); _lamp.light_energy = 1.5; _lamp.omni_attenuation = 1.1; _lamp.light_specular = .4; _hang.add_child(_lamp)

const HOOK := Vector3(0, 3.235, -.98)
const FLAME := Vector3(0, -1.0, 0)

## The wall you face: bare plaster where the paper has come away, the title on it, and a typed notice underneath.
func _front(n: Node3D, still_w: Node3D, trim: Material, paper: Material) -> void:
	var t := Mat.baked("title", 1.0); Build.panel(still_w, Vector3(0, TOP - .65, .0), Vector2(1.62, 1.30), Vector3.BACK, Vector3.UP, t)
	Build.panel(still_w, Vector3(0, (TOP + TALL) * .5, 0), Vector2(1.62, TALL - TOP), Vector3.BACK, Vector3.UP, paper, Rect2(0, -(TALL - TOP) / 1.2, 1.35, (TALL - TOP) / 1.2)); Build.panel(still_w, Vector3(0, (TOP - 1.30 + SILL) * .5, 0), Vector2(1.62, TOP - 1.30 - SILL), Vector3.BACK, Vector3.UP, paper, Rect2(0, 1.30 / 1.2, 1.35, (TOP - 1.30 - SILL) / 1.2))
	_skirt(still_w, WIDE, trim, 12)
	var note := Mat.baked("notice", 1.0); Build.panel(still_w, Vector3(.0, 1.105, .006), Vector2(.62, .458), Vector3.BACK, Vector3(.012, 1, 0).normalized(), note); var tin := Mat.plain(Color(.34, .31, .27), .45, .8)
	for s in [-1.0, 1.0]: Build.tube(still_w, Vector3(s * .285, 1.312, .004), Vector3(s * .285, 1.312, .011), .0055, tin, 8)
	_title = SpotLight3D.new(); _title.position = BULB; _title.light_color = Color(1.0, .80, .55); _title.spot_range = 3.2; _title.spot_angle = 74.0; _title.spot_angle_attenuation = .7; _title.spot_attenuation = .55; _title.light_specular = .25; n.add_child(_title); _title.look_at_from_position(n.global_transform * BULB, n.global_transform * Vector3(0, 1.52, 0), Vector3.UP)
	var o: Node3D = load("res://menu/picture_light.gd").new(); n.add_child(o); o.position = BULB - Vector3(0, .0585, .2395)

const BULB := Vector3(0, 2.60, .2395)

## What every wall has: boards up to the sill, a rail, a skirting board, a beam along the top, a post in each corner, and more wall above the roof line in case it moves.
func _skirt(n: Node3D, side: float, trim: Material, w: int) -> void:
	Build.panel(n, Vector3(0, SILL * .5, .0), Vector2(side, SILL), Vector3.BACK, Vector3.UP, trim, Rect2(.125 * w, 0, side / 1.2, SILL / 1.2)); Build.panel(n, Vector3(0, TALL + .22, .0), Vector2(side, .44), Vector3.BACK, Vector3.UP, trim, Rect2(.125 * w, 0, side / 1.2, .36))
	Build.beam(n, Vector3(0, SILL - .035, .015), Vector3(side, .05, .05), trim, w % 8); Build.beam(n, Vector3(0, .07, .012), Vector3(side, .14, .03), trim, (w + 3) % 8); Build.beam(n, Vector3(0, 2.74, .02), Vector3(side, .09, .05), trim, (w + 5) % 8)
	for s in [-1.0, 1.0]: Build.beam(n, Vector3(s * side * .5, 1.61, .0), Vector3(.07, 3.22, .07), trim, (w + 1) % 8)

func _wall(n: Node3D, side: float, wood: Material, trim: Material, paper: Material, w: int) -> void:
	var top := SILL + H; var g := (side - W) * .5; _skirt(n, side, trim, w)
	for s in [-1.0, 1.0]: Build.panel(n, Vector3(s * (W * .5 + g * .5), SILL + (TALL - SILL) * .5, 0), Vector2(g, TALL - SILL), Vector3.BACK, Vector3.UP, paper, Rect2(.1 * w + (.0 if s < 0 else (W + g) / 1.2), 0, g / 1.2, (TALL - SILL) / 1.2))
	Build.panel(n, Vector3(0, top + (TALL - top) * .5, 0), Vector2(W, TALL - top), Vector3.BACK, Vector3.UP, paper, Rect2(.1 * w + g / 1.2, 0, W / 1.2, (TALL - top) / 1.2))
	for s in [-1.0, 1.0]:
		Build.beam(n, Vector3(s * (W * .5 + .040), SILL + H * .5, .018), Vector3(.085, H + .06, .036), wood, (w + 2 + int(s)) % 8)      # casing
		Build.beam(n, Vector3(s * (W * .5 + .001), SILL + H * .5, -.07), Vector3(.016, H, .15), trim, (w + 4) % 8)                       # the depth of the wall
	Build.beam(n, Vector3(0, top + .045, .022), Vector3(W + .24, .09, .044), wood, (w + 6) % 8); Build.beam(n, Vector3(0, SILL + .012, .035), Vector3(W + .26, .034, .17), wood, (w + 7) % 8)
	Build.beam(n, Vector3(0, top - .001, -.07), Vector3(W, .016, .15), trim, (w + 4) % 8); Build.beam(n, Vector3(0, SILL + .004, -.09), Vector3(W, .016, .13), wood, (w + 7) % 8)

## The name of a fear, on a board over its window.
func _sign(i: int, trim: Material) -> void:
	var n := _walls[ORDER[i]]; var b := Node3D.new(); n.add_child(b); b.position = Vector3(0, SIGN, .020); b.rotation.z = [.006, -.008, .003, -.004, .009, -.012, .010, -.006, .012, -.010, .005, -.008][i]
	var s := Node3D.new(); b.add_child(s); var tin := Mat.plain(Color(.30, .27, .24), .5, .8)
	for k in [-1.0, 1.0]: Build.beam(s, Vector3(0, k * .0705, 0), Vector3(1.105, .137, .022), trim, (i + int(k) + 1) % 8)
	for x in [-.525, .525]: for y in [-.070, .070]: Build.tube(s, Vector3(x, y, .010), Vector3(x, y, .0145), .0052, tin, 7)
	Build.merge(s)
	var m := ShaderMaterial.new(); m.shader = load("res://menu/board.gdshader"); m.set_shader_parameter("ink", load("res://art/names.png")); m.set_shader_parameter("wood_a", load("res://art/planks_a.png")); m.set_shader_parameter("wood_n", load("res://art/planks_n.png"))
	m.set_shader_parameter("part", Vector4((i % 2) * .5, (i / 2) / 6.0, .5, 1.0 / 6.0)); m.set_shader_parameter("board", float((i * 3) % 7)); m.set_shader_parameter("ready", 1.0 if i < episodes.size() else 0.0); _signs.append(m)
	Build.panel(b, Vector3(0, 0, .0118), Vector2(1.10, .275), Vector3.BACK, Vector3.UP, m)

## Session sheets, lying where they fell.
func _sheets() -> void:
	var plane := PlaneMesh.new(); plane.size = Vector2(.21, .297); plane.subdivide_width = 5; plane.subdivide_depth = 7; _r.seed = 11; var a := load("res://art/form_a.png"); var b := load("res://art/form_n.png")
	for i in 8:
		var m := ShaderMaterial.new(); m.shader = load("res://menu/sheet.gdshader"); m.set_shader_parameter("tex_a", a); m.set_shader_parameter("tex_n", b); m.set_shader_parameter("curl", _r.randf_range(.04, .30)); m.set_shader_parameter("seed", _r.randf())
		var an := [.10, -.62, .95, -1.75, 2.35, 3.05, -2.55, 1.6][i] as float; var d := _r.randf_range(1.55, 2.12); var o := Build.mesh(self, plane, Vector3(sin(an) * d, .010 + .001 * i, -cos(an) * d), m); o.rotation.y = -an + _r.randf_range(-.8, .8); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.extra_cull_margin = .3
		_paper_flat.append([o, m, o.transform, _r.randf_range(.0, .55), _r.randf_range(.55, 1.55), _r.randf_range(.9, 2.05), _r.randf_range(1.5, 2.6), _r.randf() * TAU, an, d])

# ---------------------------------------------------------------- what the room does when something gets in

func swing(much: float) -> void: _wind = much
func _sway(dt: float) -> void:
	_vel += (-9.6 * _ang - .22 * _vel + Vector2(sin(_t * 1.9), 1.0 + sin(_t * 2.7)) * _wind) * dt; if _ang.length() < .012: _vel += Vector2(sin(_t * .7), cos(_t * .9)) * .012 * dt
	var at := HOOK + Vector3(_ang.x, -1.08, _ang.y)
	for h in p.hands:
		if not h.seen: continue
		for i in [4, 9, 14, 19, 24, 11, 6, 21]:
			var d := at - h.shown[i]; var flat := Vector2(d.x, d.z); var far := flat.length()
			if absf(d.y) < .20 and far < .165 and far > .001:
				var by := flat / far * (.165 - far); _ang += by; _vel = _vel.lerp(by / maxf(dt, .005) * .35, .5).limit_length(2.6)
				if _t > _next_clink: _next_clink = _t + .5; Snd.play("m_lamp1", at, -8.0, "World", .8, _r.randf_range(.9, 1.1)); h.buzz(.25, .04)
	_ang = _ang.limit_length(.75); _hang.rotation = Vector3(-_ang.y, 0, _ang.x)
var _next_clink := 0.0
func dim(v: float) -> void: _dim = v
func shine(v: float) -> void: _shine = v
## All the walls come in by this many metres.
func creep(by: float) -> void:
	_creep = by
	for w in SIDES + 1: var o := _out[w]; var a := atan2(o.x, -o.z); _walls[w].transform = Transform3D(Basis(Vector3.UP, -a) * Basis.from_scale(Vector3((_far[w] - by) / _far[w], 1, 1)), o * (_far[w] - by)); _in[w] = _walls[w].transform.affine_inverse()
	for q in _paper_flat: var d := minf(q[9], R - by - .19); (q[0] as Node3D).position = Vector3(sin(q[8]) * d, (q[2] as Transform3D).origin.y, -cos(q[8]) * d)
## The wind takes the sheets off the floor and round the room.
func whirl(t: float, _dt: float) -> void:
	for q in _paper_flat:
		var u: float = t - .25 - q[3]; if u < 0.0: continue
		var o: MeshInstance3D = q[0]; var k := smoothstep(0.0, 1.1, u); var an: float = q[8] + q[6] * (u * u / (u + .7)); var d := lerpf(q[9], q[4], k); var y := lerpf(.01, q[5] + .22 * sin(u * 2.3 + q[7]), k * k)
		var B := Basis(Vector3.UP, -an) * Basis.from_euler(Vector3(sin(u * 5.1 + q[7]) * 1.1 + u * 2.0, u * 1.7, cos(u * 3.7 + q[7]) * .9) * k); o.transform = Transform3D(Basis((q[2] as Transform3D).basis.get_rotation_quaternion().slerp(B.get_rotation_quaternion(), k)), Vector3(sin(an) * d, y, -cos(an) * d)); (q[1] as ShaderMaterial).set_shader_parameter("wind", k)

# ---------------------------------------------------------------- solid walls

## Everything in the room you can touch: floor, walls, window frames and glass, sills. near is how close a point may come. Returns the way out.
func solid(q: Vector3, near: float) -> Vector3:
	var out := Vector3(0, near - q.y, 0) if q.y < near else Vector3.ZERO
	if Vector2(q.x, q.z).length() < R - _creep - .14 - near: return out
	var most := 0.0; var side := Vector3.ZERO
	for w in SIDES + 1:
		if _out[w].x * q.x + _out[w].z * q.z < _far[w] - _creep - .14 - near: continue
		var l := _in[w] * q; var o := _in_wall(w, l, near); var d := o.length()
		if d > most: most = d; side = _walls[w].basis * o
	return side if most > out.y else out

func _in_wall(w: int, l: Vector3, near: float) -> Vector3:
	var window := w < SIDES
	if window and absf(l.x) < W * .5 + .13 + near and l.y > SILL - .005 - near and l.y < SILL + .029 + near and l.z < .12 + near and l.z > -.03:       # the sill sticks out
		var above := SILL + .029 + near - l.y; var below := l.y - SILL + .005 + near; var before := .12 + near - l.z
		return Vector3(0, 0, before) if before <= above and before <= below else Vector3(0, above, 0) if above <= below or l.z < .0 else Vector3(0, -below, 0)
	if l.z >= near: return Vector3.ZERO
	var out := Vector3(0, 0, near - l.z)
	if not window: return out
	# in the opening you can go as far as the glass
	var over := Vector2(maxf(absf(l.x) - W * .5 + near, 0.0) * -signf(l.x), minf(SILL + H - near - l.y, 0.0)); if l.y < SILL + .029: return out
	var glass := maxf(-.034 + near - l.z, 0.0); var by := Vector3(over.x, over.y, glass); return by if by.length() < out.z else out

func _knock(at: Vector3, speed: float) -> void:
	if speed > .25 and _t > 1.0: Snd.play("m_thud", at, clampf(-30.0 + speed * 12.0, -28.0, -12.0), "World", .7, _r.randf_range(1.5, 1.8))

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
	var ep: String = episodes[i]["window"]; var glass := ShaderMaterial.new(); glass.shader = load("res://menu/pane.gdshader"); glass.set_shader_parameter("dirt", load("res://art/glass_a.png"))
	var low := glass.duplicate() as ShaderMaterial
	_half(n, SILL + H * .5 - .01, -.085, wood, glass, 1); _sash[i] = _half(n, SILL + .015, -.050, wood, low, 4)
	var inv := (Transform3D(n.transform.basis * Basis(Vector3.RIGHT, Vector3.UP, Vector3.FORWARD), n.transform * Vector3(0, SILL, 0))).affine_inverse()
	match ep:
		"brick":
			Build.panel(n, Vector3(0, SILL + H * .5, -.185), Vector2(W + .1, H + .1), Vector3.BACK, Vector3.UP, Mat.baked("brick", 1.3), Rect2(.1, .1, (W + .1) / 1.2, (H + .1) / 1.2))
			var l := Build.soft_light(n, Vector3(.10, SILL + H - .06, -.125), Color(.80, .92, 1.0), .5, 1.5); l.omni_attenuation = 1.4
			_tell.append(func(k: float, t: float):
				var hum := 1.0 if sin(t * 1.7) + sin(t * 4.1) > -1.5 else .35
				l.light_energy = (.55 + 1.0 * k) * hum * _up
				var br := .5 - .5 * cos(t * 1.55); low.set_shader_parameter("fog", k * (.55 + .45 * br)))
		"sea":
			var m := ShaderMaterial.new(); m.shader = load("res://menu/sea_window.gdshader"); m.set_shader_parameter("to_window", inv)
			Build.panel(n, Vector3(0, SILL + H * .5, -.135), Vector2(W + .02, H + .02), Vector3.BACK, Vector3.UP, m)
			_glass.append(m); var l2 := Build.soft_light(n, Vector3(0, SILL + .80, .30), Color(.50, .80, .95), .5, 3.6); var g2 := glow(n, Vector3(0, SILL + .74, .02), 2.3, Color(.35, .62, .75), .13)
			_tell.append(func(k: float, t: float):
				l2.light_energy = _up * (1.5 + 1.3 * k) * (1.0 + .10 * sin(t * 1.3) + .06 * sin(t * 2.9)); m.set_shader_parameter("awake", k); m.set_shader_parameter("bright", .74 + .30 * k); g2.visible = _up > .5)
		"height":
			var m := ShaderMaterial.new(); m.shader = load("res://menu/height_window.gdshader"); m.set_shader_parameter("to_window", inv)
			Build.panel(n, Vector3(0, SILL + H * .5, -.135), Vector2(W + .02, H + .02), Vector3.BACK, Vector3.UP, m)
			_glass.append(m); var l3 := Build.soft_light(n, Vector3(0, SILL + .55, .30), Color(1.0, .56, .34), .5, 3.0); glow(n, Vector3(0, SILL + .50, .02), 2.0, Color(.80, .38, .20), .08); var g3 := n.get_child(n.get_child_count() - 1)
			_tell.append(func(k: float, _t3: float): g3.visible = _up > .5; l3.light_energy = _up * (.8 + .8 * k); m.set_shader_parameter("awake", k))

		"neon":
			var m := ShaderMaterial.new(); m.shader = load("res://menu/neon_window.gdshader"); m.set_shader_parameter("cloth", load("res://art/curtain_a.png"))
			Build.panel(n, Vector3(0, SILL + H * .5, -.135), Vector2(W + .02, H + .02), Vector3.BACK, Vector3.UP, m)
			_glass.append(m); var l4 := Build.soft_light(n, Vector3(0, SILL + .70, .30), Color(1.0, .20, .12), .5, 3.0); var g4 := glow(n, Vector3(.06, SILL + .78, .02), 1.9, Color(.90, .16, .10), .10)
			_tell.append(func(k: float, t: float):
				var on := smoothstep(.0, .06, fmod(t, 2.3)) * (1.0 - smoothstep(1.35, 1.42, fmod(t, 2.3))) * (.92 + .08 * sin(t * 61.0)); l4.light_energy = _up * (.10 + 1.5 * on) * (.7 + .7 * k); g4.visible = on > .5 and _up > .5; m.set_shader_parameter("awake", k); m.set_shader_parameter("lit", on))

		"feather":
			var m := ShaderMaterial.new(); m.shader = load("res://menu/bird_window.gdshader"); m.set_shader_parameter("to_window", inv)
			Build.panel(n, Vector3(0, SILL + H * .5, -.135), Vector2(W + .02, H + .02), Vector3.BACK, Vector3.UP, m)
			_glass.append(m); var l5 := Build.soft_light(n, Vector3(0, SILL + .70, .30), Color(.86, .80, .58), .5, 3.0); var seen := {"many": .08, "was": false}
			_tell.append(func(k: float, _t5: float):
				if k > .6: seen["was"] = true
				elif k < .04 and seen["was"]: seen["was"] = false; seen["many"] = minf(seen["many"] * 1.7 + .04, .97); m.set_shader_parameter("many", seen["many"])
				l5.light_energy = _up * (.7 + .7 * k); m.set_shader_parameter("awake", k))

		"needle":
			var m := ShaderMaterial.new(); m.shader = load("res://menu/needle_window.gdshader"); m.set_shader_parameter("cloth", load("res://art/sheet_a.png")); m.set_shader_parameter("shade", load("res://art/needle_shadow.png"))
			Build.panel(n, Vector3(0, SILL + H * .5, -.135), Vector2(W + .02, H + .02), Vector3.BACK, Vector3.UP, m); surgeon = Surgeon.new(); n.add_child(surgeon); surgeon.setup(m, Vector3(-(W + .02) * .5, SILL + H * .5 + (H + .02) * .5, -.135))
			_glass.append(m); var l6 := Build.soft_light(n, Vector3(0, SILL + .72, .30), Color(.74, 1.0, .86), .5, 3.2); var g6 := glow(n, Vector3(.14, SILL + .84, .02), 2.0, Color(.46, .74, .58), .10)
			_tell.append(func(k: float, t: float):
				surgeon.tell(k, t); var on: float = m.get_shader_parameter("lamp") if m.get_shader_parameter("lamp") != null else 1.0; l6.light_energy = _up * (.95 + .75 * k) * on * (1.0 + 1.5 * surgeon.flood) * (1.0 + .015 * sin(t * 50.0)); g6.visible = _up > .5 and on > .5)

		"holes":
			var m := ShaderMaterial.new(); m.shader = load("res://menu/holes_window.gdshader"); nest = m
			Build.panel(n, Vector3(0, SILL + H * .5, -.105), Vector2(W + .02, H + .02), Vector3.BACK, Vector3.UP, m)
			_glass.append(m); var l7 := Build.soft_light(n, Vector3(0, SILL + .60, .30), Color(1.0, .64, .28), .5, 3.0); var g7 := glow(n, Vector3(.08, SILL + .56, .02), 1.9, Color(.86, .50, .20), .08)
			_tell.append(func(k: float, t: float): l7.light_energy = _up * (.62 + .60 * k) * (1.0 + .05 * sin(t * .9)); m.set_shader_parameter("awake", k); g7.visible = _up > .5)

		"night":
			night = NightSill.new(); n.add_child(night); night.setup(self, inv, low, SILL, W, H, wood); _glass.append(night.pane)
			_tell.append(func(k: float, t: float): night.tell(1.0 if opened and _looking == i else k, t))

		"storm":
			var m := ShaderMaterial.new(); m.shader = load("res://menu/storm_window.gdshader"); m.set_shader_parameter("to_window", inv); m.set_shader_parameter("cloud", load("res://art/cloud.png")); m.set_shader_parameter("sunward", Vector3(.45, .62, -.64))
			Build.panel(n, Vector3(0, SILL + H * .5, -.135), Vector2(W + .02, H + .02), Vector3.BACK, Vector3.UP, m)
			_glass.append(m); var l9 := Build.soft_light(n, Vector3(0, SILL + .72, .30), Color(.80, .90, 1.0), .5, 3.4); var g9 := glow(n, Vector3(0, SILL + .80, .02), 2.1, Color(.56, .70, .86), .10); var sky := {"gloom": 0.0, "flash": 0.0, "next": 2.0, "was": 0.0, "blow": 0.0}; tempest = sky
			_tell.append(func(k: float, t: float):
				var dt: float = clampf(t - sky.was, 0.0, .1); sky.was = t; if opened: k = 1.0 if _looking == i else 0.0
				sky.gloom = move_toward(sky.gloom, 1.72 if k > .5 else 0.0, dt * (.42 if k > .5 else .30)); sky.blow += dt * (.006 + .05 * sky.gloom); sky.flash = maxf(sky.flash - dt * (2.2 + 3.0 * float(sky.flash)), 0.0); sky.next -= dt
				if sky.gloom > 1.05 and sky.next < 0.0 and not opened and _up > .5: sky.next = _r.randf_range(3.2, 6.0); sky.flash = _r.randf_range(.6, 1.0); m.set_shader_parameter("bolt", Vector3(PI * .5 + _r.randf_range(-.30, .30), 1.0, _r.randf() * 40.0)); get_tree().create_timer(_r.randf_range(.5, 1.2)).timeout.connect(func(): Snd.play("m_far%d" % (_r.randi() % 2), n.global_transform * Vector3(0, SILL + .8, -.4), -4.0, "World", 1.8, _r.randf_range(.9, 1.1)))
				var fl: float = sky.flash * (.55 + .45 * signf(sin(t * 67.0))); var b: Vector3 = m.get_shader_parameter("bolt") if m.get_shader_parameter("bolt") != null else Vector3.ZERO; b.y = fl; m.set_shader_parameter("bolt", b); m.set_shader_parameter("flash", fl * .5); m.set_shader_parameter("gloom", sky.gloom); m.set_shader_parameter("blow", sky.blow); m.set_shader_parameter("awake", k)
				var g: float = sky.gloom; l9.light_color = Color(.80, .90, 1.0).lerp(Color(.70, .92, .50), clampf(g, 0.0, 1.0)).lerp(Color(.62, .74, .80), clampf(g - 1.0, 0.0, 1.0)); l9.light_energy = _up * (lerpf(1.35, .42, clampf(g / 1.7, 0.0, 1.0)) + 5.0 * fl); g9.visible = _up > .5 and g < .7)

		"snakes":
			var m := ShaderMaterial.new(); m.shader = load("res://menu/snakes_window.gdshader"); m.set_shader_parameter("to_window", inv); m.set_shader_parameter("cloud", load("res://art/cloud.png")); m.set_shader_parameter("skins", load("res://art/snake_skins_a.png")); m.set_shader_parameter("tile_n", load("res://art/snake_smooth_n.png")); m.set_shader_parameter("tile_r", load("res://art/snake_smooth_r.png"))
			Build.panel(n, Vector3(0, SILL + H * .5, -.135), Vector2(W + .02, H + .02), Vector3.BACK, Vector3.UP, m)
			_glass.append(m); var l10 := Build.soft_light(n, Vector3(-.1, SILL + .85, .26), Color(.58, .74, .92), .4, 2.6); var is2 := {"was": 0.0, "slid": 0.0, "go": 0.0, "hum": 0.0, "next": 0.0}
			_tell.append(func(k: float, t: float):
				var dt: float = clampf(t - is2.was, 0.0, .1); is2.was = t; if opened: k = 1.0 if _looking == i else 0.0
				var goes: bool = k > .62 and _up > .5; is2.go = move_toward(is2.go, 1.0 if goes else 0.0, dt * (.5 if goes else 1.4)); is2.slid += dt * float(is2.go) * (.15 + .05 * sin(t * .9)); is2.hum = move_toward(is2.hum, k, dt * .6); is2.next -= dt
				if is2.go > .5 and is2.next < 0.0 and not opened: is2.next = _r.randf_range(2.4, 4.5); Snd.play("sn_slide%d" % (_r.randi() % 5), n.global_transform * Vector3(0, SILL + .3, -.15), -7.0, "World", 1.0, .82)
				m.set_shader_parameter("awake", k); m.set_shader_parameter("slid", is2.slid); m.set_shader_parameter("hum", is2.hum); l10.light_energy = _up * .55)

func _shuttered(i: int, pale: Material, trim: Material) -> void:
	var n := _walls[ORDER[i]]; var r := RandomNumberGenerator.new(); r.seed = 40 + i; var s := Node3D.new(); n.add_child(s)
	var tints := [Color(.55, .42, .22), Color(.22, .30, .42), Color(.40, .22, .16), Color(.30, .40, .28), Color(.27, .25, .21)]
	var m := ShaderMaterial.new(); m.shader = load("res://menu/behind.gdshader"); m.set_shader_parameter("tint", tints[i % 5]); m.set_shader_parameter("seed", r.randf()); _glass.append(m)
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
	_t += dt; var flick := 1.0 + .05 * sin(_t * 7.0) + .04 * sin(_t * 11.3) + .03 * sin(_t * 23.0); _lamp.light_energy = 1.5 * _up * _dim * flick; _title.light_energy = 2.3 * _shine * (.35 + .65 * _dim) * (1.0 + .02 * sin(_t * 41.0))
	_sway(dt)
	for c in _hang.get_children(): if c.has_method("burn"): c.burn(_up * _dim * flick)
	for c in _walls[SIDES].get_children(): if c.has_method("burn"): c.burn(_shine)
	var z := -p.cam.global_basis.z; z.y = 0.0; var best := -1; var most := .962
	for w in SIDES:
		var c := _walls[w].global_position - p.eye(); c.y = 0.0; var d := c.normalized().dot(z.normalized())
		if d > most: most = d; best = ORDER.find(w)
	if tickets.down:
		_away = _away + dt if most_of(z) < .85 else 0.0
		if _away > 1.0: tickets.lift()
	elif not _held and not opened and not _trying: _look_at(best if _t > _ready_at - .6 and _up > .9 else -1)
	for i in SIDES: _lit[i] = lerpf(_lit[i], 1.0 if i == _looking else 0.0, 1.0 - exp(-dt * 2.6)); _tell[i].call(_lit[i], _t); _signs[i].set_shader_parameter("awake", _lit[i])
	_next_creak -= dt
	if _next_creak < 0.0 and not opened:                 # an old house, and not an empty one
		_next_creak = _r.randf_range(8.0, 21.0); var a := atan2(-p.cam.global_basis.z.x, p.cam.global_basis.z.z) + PI + _r.randf_range(-1.3, 1.3); Snd.play("m_creak%d" % (_r.randi() % 6), Vector3(sin(a) * 3.0, [.1, 3.2][_r.randi() % 2], -cos(a) * 3.0), -8.0, "World", 2.0, _r.randf_range(.88, 1.08))
	for h in p.hands:
		if _form and _form.has(h) or tickets.has(h): _full[h] = true
		elif not h.pinching(): _full.erase(h)             # not until you have let go of what you had
	if opened or _t < _ready_at: return
	_open(dt)
var _full := {}                          # hands that hold something, or have only just put it down

var _away := 0.0
var _trying := false
func most_of(z: Vector3) -> float: var c := _walls[ORDER[_looking]].global_position - p.eye(); c.y = 0.0; return c.normalized().dot(z.normalized())
func _look_at(i: int) -> void:
	if i == _looking: return
	_looking = i
	if _sounds.has("w"): Snd.fade(_sounds["w"], -40.0, .9, true); _sounds.erase("w")
	for q in [["strings", -7.0], ["record", -5.0]]: if _sounds.has(q[0]): Snd.fade(_sounds[q[0]], q[1] if i >= 0 else 0.0, 1.4)
	if i < 0: return
	var at := _walls[ORDER[i]].global_transform * Vector3(0, SILL + .7, -.3); var ready := i < episodes.size()
	var v = Snd.play(episodes[i]["sound"] if ready else LATER[i - episodes.size()], at, -3.0 if ready else -7.0, "World", 1.6); v.gain = -34.0; Snd.fade(v, 0.0, 1.3); _sounds["w"] = v

func _pincher() -> Hand:
	for h in p.hands:
		if h.pinching() and not _full.has(h): return h
	return null

func _open(dt: float) -> void:
	var h := _pincher(); var on := h != null or Input.is_key_pressed(KEY_SPACE)
	if not on: _ready_at = 0.0
	if tickets.down or _coming.has(_looking): return
	if on and not _held and _nailed.has(_looking) and _ready_at == 0.0:                # it is not yours yet
		_ready_at = 9e9; get_tree().create_timer(.7).timeout.connect(func(): _ready_at = 0.0); var n := _walls[ORDER[_looking]]; Snd.play("boards_rattle%d" % (_r.randi() % 2), n.global_transform * Vector3(0, SILL + .5, 0), 0.0, "World", 1.5, _r.randf_range(.94, 1.06))
		_nailed[_looking].rattle(); _jolt(_looking, .010); if h: h.buzz(.45, .10)
		_trying = true; await get_tree().create_timer(.35).timeout; _trying = false; _away = 0.0; if _nailed.has(_looking): tickets.offer(_folder(_looking), _out[ORDER[_looking]] * _far[ORDER[_looking]] - p.eye())
		return
	if on and not _held and _looking >= episodes.size() and _ready_at == 0.0:          # it is nailed shut
		_ready_at = 9e9; get_tree().create_timer(.7).timeout.connect(func(): _ready_at = 0.0); Snd.play("shutter%d" % (_looking % 2), _walls[ORDER[_looking]].global_transform * Vector3(0, SILL + .5, 0), -5.0, "World", 1.3, _r.randf_range(.92, 1.08))
		if h: h.buzz(.3, .08)
		return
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
		if _sounds.has("w"): Snd.fade(_sounds["w"], 5.0, .8)
		for q in ["strings", "record"]: if _sounds.has(q): Snd.fade(_sounds[q], -26.0, 1.6)
		get_tree().create_timer(.25).timeout.connect(func(): _spills[v].go())
		get_tree().create_timer(.65).timeout.connect(func(): Snd.play("sash_drop", _sash[v], -9.0, "World", 1.4, 1.2))
		get_tree().create_timer(Spill.LASTS[episodes[v]["window"]]).timeout.connect(func(): chosen.emit(v))

func _set_sash(i: int, y: float) -> void: _sash[i].position.y = SILL + .015 + y

func glow(to: Node3D, at: Vector3, size: float, c: Color, power: float) -> MeshInstance3D:
	var m := ShaderMaterial.new(); m.shader = load("res://core/glow.gdshader"); m.set_shader_parameter("tint", c); m.set_shader_parameter("power", power)
	var q := QuadMesh.new(); q.size = Vector2(size, size); var g := Build.mesh(to, q, at, m); g.extra_cull_margin = size
	return g
