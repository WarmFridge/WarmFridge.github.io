extends Node3D
## A piece of board on two ropes that comes down out of the dark under the roof when you try a window that is nailed shut. Two tickets hang on it: one for this window and another one,
## and one for all of them. Tear one off and it is yours. Look away and the board goes up again.

const WOOD := Vector3(.250, .310, .018)
const PAPER := Vector2(.190, .0851)
const TOPS := [.0815, -.0125]            # where the two tickets hang from
const CELL := {"scream_pack_deep_water_storms": 0, "scream_pack_bugs_snakes": 1, "scream_pack_needles_holes": 2, "scream_pack_birds_dark": 3, "scream_everything": 4}
const ROPE := 1.75                       # how far it comes down
const NEAR := .47                        # from your eyes
const TEAR := .050

var room: WindowRoom
var p: Player
var down := false                        # it is there, or on its way
var _sign: Node3D
var _t: Array = []                       # for each ticket: node, material, price, sku, state (0 hangs, 1 you have hold of it, 2 yours, 3 falling, 4 on the floor), who, where on it, how it lay in the hand, how fast it falls
var _small: Label3D
var _off := ROPE
var _v := 0.0
var _caught := false
var _lean := Vector2.ZERO
var _lean_v := Vector2.ZERO
var _was := {}
var _busy := false
var _age := 0.0
var _r := RandomNumberGenerator.new()

func setup(r: WindowRoom, player: Player, wood: Material) -> void:
	room = r; p = player; _sign = Node3D.new(); add_child(_sign); var hung := Node3D.new(); _sign.add_child(hung); var tin := Mat.plain(Color(.30, .27, .24), .5, .8); var hemp := Mat.baked("rope", 1.0)
	for k in 2: Build.beam(hung, Vector3(0, (.5 - k) * WOOD.y * .5, 0), Vector3(WOOD.x, WOOD.y * .5 - .002, WOOD.z), wood, 2 + 3 * k)
	for s in [-1.0, 1.0]:
		var o := Vector3(s * .100, WOOD.y * .5 - .012, 0); Build.beam(hung, Vector3(s * .105, 0, -.014), Vector3(.022, WOOD.y - .03, .012), wood, 6)
		Build.tube(hung, o, o + Vector3(-.03 * s, 2.35, 0), .0042, hemp, 8); Build.tube(hung, o + Vector3(0, -.010, 0), o + Vector3(0, .012, 0), .0085, hemp, 10)
		for y in TOPS: Build.tube(hung, Vector3(s * .083, y - .0062, WOOD.z * .5), Vector3(s * .083, y - .0062, WOOD.z * .5 + .0030), .0036, tin, 8)
	Build.merge(hung); _paper(_sign, 5, Vector3(0, TOPS[0] + .0312, WOOD.z * .5 + .0012), Vector2(PAPER.x, .0624), Rect2(0, .267, 1, .733))
	for k in 2: var m := _paper(_sign, 0, Vector3(0, TOPS[k], WOOD.z * .5 + .0012), PAPER, Rect2(0, 0, 1, 1)); var l := _text(m[0], "old_standard_bold", Color(.075, .05, .045)); _t.append([m[0], m[1], l, "", 0, null, Vector2.ZERO, Transform3D.IDENTITY, Vector3.ZERO])
	_small = _text(_sign, "special_elite", Color(.86, .78, .62)); _small.position = Vector3(0, -.126, WOOD.z * .5 + .0012); _put(_small, "Test version. Nothing is charged.", .205, .0120)
	visible = false; _sign.visible = true

func _paper(to: Node3D, cell: int, top: Vector3, size: Vector2, cut: Rect2) -> Array:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var nx := 12; var ny := 8
	for j in ny + 1: for i in nx + 1: var u := Vector2(i / float(nx), j / float(ny)); st.set_normal(Vector3.BACK); st.set_uv(u); st.add_vertex(Vector3((u.x - .5) * size.x, -u.y * size.y, 0))
	for j in ny: for i in nx: for q in [0, 1, nx + 1, 1, nx + 2, nx + 1]: st.add_index(j * (nx + 1) + i + q)
	var m := ShaderMaterial.new(); m.shader = load("res://menu/ticket.gdshader"); m.set_shader_parameter("tex", load("res://art/tickets_a.png")); var n := MeshInstance3D.new(); n.mesh = st.commit(); n.material_override = m; n.position = top if to != _sign or cell != 5 else top + Vector3(0, size.y * .5, 0); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.extra_cull_margin = .1; to.add_child(n)
	m.set_shader_parameter("part", _cell(cell, cut)); m.set_shader_parameter("curl", 0.0 if cell == 5 else .0035); m.set_shader_parameter("pull", Vector3.ZERO)
	return [n, m]
func _cell(k: int, cut := Rect2(0, 0, 1, 1)) -> Vector4: return Vector4((k % 2 + cut.position.x) * .5, (k / 2 + cut.position.y) / 3.0, cut.size.x * .5, cut.size.y / 3.0)
func _text(to: Node3D, font: String, c: Color) -> Label3D:
	var l := Label3D.new(); l.font = load("res://art/%s.ttf" % font); l.font_size = 72; l.outline_size = 0; l.modulate = c; l.shaded = true; l.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS; l.double_sided = false; l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; to.add_child(l); return l
## As high as asked, but never wider.
func _put(l: Label3D, t: String, wide: float, high: float) -> void: l.text = t; var s := l.font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size); l.pixel_size = minf(wide / maxf(s.x, 1.0), high / (l.font_size * .72))

## episode: the window you tried. to: which way it is from you.
func offer(episode: String, to: Vector3) -> void:
	if down or _busy: return
	down = true; _age = 0.0; _off = ROPE; _v = 0.0; _caught = false; _lean = Vector2.ZERO; _lean_v = Vector2.ZERO; to.y = 0.0; to = to.normalized(); var e := p.eye(); var at := e + to * NEAR
	position = Vector3(at.x, clampf(e.y - .25, .74, 1.44), at.z); basis = Basis(to.cross(Vector3.UP).normalized(), Vector3.UP, -to); var skus := [Shop.pack_of(episode), Shop.ALL]
	for k in 2:
		var q: Array = _t[k]
		if q[4] >= 2: _fresh(k); q = _t[k]                  # the last one is still lying about somewhere
		q[3] = skus[k]; q[4] = 0; q[1].set_shader_parameter("part", _cell(CELL[skus[k]])); (q[2] as Label3D).modulate = Color(.90, .80, .58) if skus[k] == Shop.ALL else Color(.075, .05, .045); _put(q[2], Shop.price(skus[k]), .0335, .0125); _hang(k)
	_small.visible = Shop.trial; if Shop.trial: _put(_small, "Test version. Nothing is charged.", .205, .0120)
	for h in p.hands: _was[h] = true
	visible = true; Snd.play("sign_run", global_position + Vector3(0, .9, 0), -3.0, "World", .9); _pose()

func _fresh(k: int) -> void:
	var m := _paper(_sign, 0, Vector3(0, TOPS[k], WOOD.z * .5 + .0012), PAPER, Rect2(0, 0, 1, 1)); var l := _text(m[0], "old_standard_bold", Color(.075, .05, .045)); _t[k] = [m[0], m[1], l, "", 0, null, Vector2.ZERO, Transform3D.IDENTITY, Vector3.ZERO]
func _hang(k: int) -> void:
	var q: Array = _t[k]; var n: Node3D = q[0]; if n.get_parent() != _sign: n.reparent(_sign, false)
	n.transform = Transform3D(Basis.IDENTITY, Vector3(0, TOPS[k], WOOD.z * .5 + .0012)); q[1].set_shader_parameter("curl", .0035); _bend(q, Vector3.ZERO); q[5] = null; q[4] = 0
func _bend(q: Array, by: Vector3) -> void:
	var at: Vector2 = q[6]; var h := maxf(at.y, .25); q[1].set_shader_parameter("pull", by); q[1].set_shader_parameter("held", at.y); var k := .5 / h; var w := k * k * (1.6 - .6 * k) if k < 1.0 else 1.0 + (k - 1.0) * 1.1
	var l: Label3D = q[2]; l.position = Vector3((650.0 / 768.0 - .5) * PAPER.x, -.5 * PAPER.y, .0016 + float(q[1].get_shader_parameter("curl")) * .4) + by * w; l.rotation.x = -by.z * 9.0

func lift() -> void:
	if not down: return
	down = false; _v = 0.0; Snd.play("sign_up", global_position + Vector3(0, .5, 0), -5.0, "World", .9)
	for q: Array in _t: if q[4] == 1: _let(q)

func _process(dt: float) -> void:
	if visible:
		_age += dt
		if down:
			if _off > 0.0 and not _caught: _v = maxf(_v - 6.0 * dt, -3.3)
			else:
				if not _caught: _caught = true; Snd.play("sign_catch", global_position, 0.0, "World", .7); _lean_v = Vector2(_r.randf_range(.25, .4) * (1.0 if _r.randf() < .5 else -1.0), .30); for h in p.hands: h.buzz(.12, .05)
				_v += (-230.0 * _off - 11.0 * _v) * dt
			_off += _v * dt
		else:
			_v = minf(_v + 5.0 * dt, 2.6); _off += _v * dt; if _off > ROPE + .15 and not _mine(): visible = false
		var tug := Vector2.ZERO; for q: Array in _t: if q[4] == 1: var by: Vector3 = q[1].get_shader_parameter("pull"); tug += Vector2(by.x, by.z) * 26.0
		_lean_v += (-_lean * 6.5 - _lean_v * .9 + tug) * dt; _lean += _lean_v * dt; _pose()
	for k in 2: _ticket(k, dt)
	if not (visible and down) or _busy: return
	for h in p.hands:
		var on: bool = h.seen and (h.holding() or h.pinching()); var fresh: bool = on and not _was.get(h, true); _was[h] = on
		if fresh and _caught: _take(h)
	# the one you are reaching for lifts its edge a little
	var near := [false, false]; for h in p.hands: if h.seen and not (h.holding() or h.pinching()): var a := _at(h); var k: int = a[0]; if k >= 0: near[k] = true; _over[h] = [k, a[1], _age]
	for k in 2: if _t[k][4] == 0: _lift[k] = lerpf(_lift[k], 1.0 if near[k] else 0.0, 1.0 - exp(-dt * 9.0)); _bend(_t[k], Vector3(0, .002, .016) * _lift[k])
func _mine() -> bool: return _t.any(func(q): return q[4] in [1, 2])
func _pose() -> void: var b := Basis(Vector3.BACK, _lean.x * .11) * Basis(Vector3.RIGHT, -_lean.y * .11 - .10); _sign.transform = Transform3D(b, Vector3(0, _off + ROPE, 0) - b * Vector3(0, ROPE, 0))

## Which ticket this hand is at, and where on it.
func _at(h: Hand) -> Array:
	var best := .085; var it := -1; var spot := Vector2.ZERO
	for k in 2:
		if _t[k][4] != 0: continue
		var l: Vector3 = (_t[k][0] as Node3D).global_transform.affine_inverse() * h.grip(); var c := Vector3(clampf(l.x, -PAPER.x * .5, PAPER.x * .5), clampf(l.y, -PAPER.y, 0), 0); var d := l.distance_to(c); if d < best: best = d; it = k; spot = Vector2(c.x / PAPER.x + .5, -c.y / PAPER.y)
	return [it, spot]
func _take(h: Hand) -> void:
	var a := _at(h); if _over.has(h) and _age - float(_over[h][2]) < .35 and _t[_over[h][0]][4] == 0: a = _over[h]          # the one that had lifted. Closing your fingers moves them
	var it: int = a[0]; var spot: Vector2 = a[1]
	if it < 0: return
	var q: Array = _t[it]; q[4] = 1; q[5] = h; q[6] = Vector2(clampf(spot.x, .1, .9), maxf(spot.y, .55)); h.clasp = Consent.PINCH; h.buzz(.35, .04); _from = h.palm(); Snd.play("paper_tick", h.grip(), -6.0, "World", .5)
var _from := Vector3.ZERO
var _over := {}
var _lift: Array[float] = [0.0, 0.0]

func _ticket(k: int, dt: float) -> void:
	var q: Array = _t[k]; var h: Hand = q[5]; var n: Node3D = q[0]
	match q[4]:
		1:
			var by := h.palm() - _from                    # the palm, because the fingers are still closing
			if not (h.holding() or h.pinching()): _let(q); return
			_bend(q, n.global_basis.inverse() * by.limit_length(.075) * smoothstep(0.0, .012, by.length())); h.buzz(clampf(by.length() * 4.0, 0.0, .2), .02)
			if by.length() > TEAR: _tear(k)
		2:
			var c := h.carry().basis.orthonormalized(); var to := Transform3D(c, h.grip()) * (q[7] as Transform3D); n.global_transform = n.global_transform.interpolate_with(to, 1.0 - exp(-dt * 16.0))
			if h.seen and not (h.holding() or h.pinching()): _let(q)
		3:
			var v: Vector3 = q[8]; var t := Time.get_ticks_msec() * .001; v.y = maxf(v.y - 5.0 * dt, -.62); v.x = lerpf(v.x, .34 * sin(t * 4.2 + k), dt * 5.0); v.z = lerpf(v.z, .22 * cos(t * 3.1 + k), dt * 5.0); q[8] = v; n.global_position += v * dt
			var flat := Basis(Vector3.UP, 1.1 + k) * Basis(Vector3.RIGHT, -PI * .5); var near := smoothstep(.25, .02, n.global_position.y); n.global_basis = n.global_basis.orthonormalized().slerp(flat * Basis(Vector3.RIGHT, (1.0 - near) * .7 * sin(t * 4.2 + k)) * Basis(Vector3.UP, (1.0 - near) * .5 * cos(t * 3.1 + k)), 1.0 - exp(-dt * 5.0)).orthonormalized()
			if n.global_position.y < .008 + .002 * k: n.global_position.y = .008 + .002 * k; n.global_basis = flat; q[4] = 4

func _let(q: Array) -> void:
	var h: Hand = q[5]; if h: h.clasp = PackedVector3Array()
	q[5] = null
	if q[4] == 1: q[4] = 0; var by: Vector3 = q[1].get_shader_parameter("pull"); create_tween().tween_method(func(k: float): if q[4] == 0: _bend(q, by * k), 1.0, 0.0, .35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	elif q[4] == 2: q[4] = 3; q[8] = Vector3(0, -.05, 0)
func has(h: Hand) -> bool: return _t.any(func(q): return q[5] == h)
func let_go() -> void: for q: Array in _t: if q[5]: _let(q)

func _tear(k: int) -> void:
	var q: Array = _t[k]; var h: Hand = q[5]; var n: Node3D = q[0]; q[4] = 2; Snd.play("paper_rip1", h.grip(), 2.0, "World", .6); h.buzz(.7, .10); _lean_v += Vector2(.0, .5); var by: Vector3 = q[1].get_shader_parameter("pull")
	n.reparent(room, true); var spot := Vector3((q[6].x - .5) * PAPER.x, -q[6].y * PAPER.y, 0); n.global_position += n.global_basis * by; var held := Transform3D(h.carry().basis.orthonormalized(), h.grip()).affine_inverse(); q[7] = Transform3D(held.basis * n.global_basis.orthonormalized(), Vector3.ZERO); q[7].origin = -(q[7].basis * spot); q[1].set_shader_parameter("curl", .010); _bend(q, Vector3.ZERO)
	_busy = true; var sku: String = q[3]; var got: int = await Shop.buy(sku)
	if got == Shop.BOUGHT: await get_tree().create_timer(.5).timeout; _busy = false; lift(); return
	# nothing has happened, and nothing has been paid: the ticket goes back to where it was
	if q[5]: q[5].clasp = PackedVector3Array(); q[5] = null
	q[4] = 0; n.reparent(_sign, true); var a := n.transform; var b := Transform3D(Basis.IDENTITY, Vector3(0, TOPS[k], WOOD.z * .5 + .0012)); await create_tween().tween_method(func(u: float): n.transform = a.interpolate_with(b, u), 0.0, 1.0, .5).set_trans(Tween.TRANS_SINE).finished
	_hang(k); _small.visible = true; _put(_small, "Not bought. Nothing was charged." if got == Shop.NOT_BOUGHT else "The store does not answer. Try later.", .205, .0120); _busy = false

## Solid, for a hand that is not pulling at a ticket.
func out(q: Vector3, near: float) -> Vector3:
	if not visible: return Vector3.ZERO
	near *= .3; var g := _sign.global_transform; var l := g.affine_inverse() * q; if absf(l.x) > WOOD.x * .5 + near or absf(l.y) > WOOD.y * .5 + near or l.z > WOOD.z * .5 + near or l.z < -.10: return Vector3.ZERO
	return g.basis * Vector3(0, 0, WOOD.z * .5 + near - l.z)
