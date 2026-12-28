class_name Matches
extends Node3D
## The box, the match between your fingers, and the only light there is.
##
## Box in one hand, match in the other. The other hand gets a match by closing near the box, and strikes it by passing the box quickly enough.
## While `may` is false a match only spits. Somebody who cannot find out how it works gets helped along, one step at a time, while `want` is true.

signal lit
signal out
signal spat

const LONG := .046
const BOX := [.0075, .0185, .0015]               # half as high, half as wide, corner: for the fingers
const HOME := Vector3(.20, 0, -.40)              # where the box lies on the quilt

var p: Player
var may := false                                 # nobody is on the move: the next good stroke catches
var want := false                                # it is dark and somebody ought to do something about it
var brittle := false                             # the last one breaks
var empty := false                               # nothing left in there
var lost := false                                # it has gone to the floor with the quilt
var held_up := false                             # no matches for the moment, your hands are wanted elsewhere
var fire := 0.0                                  # how big the flame is, 0 for none
var tip := Vector3(.02, 1.05, -.42)              # where it is
var busy: Callable = func(_h: Hand) -> bool: return false
var lap: Dictionary
var bench := AABB()                              # where the box comes to rest instead of on the quilt: the top of this
var sticky := false                              # nowhere to put it down: it stays in your hand
var life := 14.0
var draught := Vector3.ZERO

var box: Node3D
var full: Node3D
var few: Node3D
var stick: MeshInstance3D
var stick_mat: ShaderMaterial
var flame: Flame
var sparks: MeshInstance3D
var sparks_mat: ShaderMaterial
var flash := 0.0                                 # the light of the sparks
var flash_at := Vector3.ZERO
var bh: Hand                                     # has the box
var mh: Hand                                     # has the match
var broke := false

var _age := 0.0
var _given := false                              # it was put into your hand: you need not be holding on to it
var _given_m := false
var _drop_v := Vector3.ZERO
var _yaw := .5
var _lying := true
var _tip_was := Vector3.INF
var _box_was := Transform3D.IDENTITY
var _fast := 0.0
var _scrape := 0.0                               # the quickest it got while it was touching
var _rest := 0.0
var _near := 0.0
var _help := 0.0
var _loop: Snd.Voice
var _wind := Vector3.ZERO
var _off := Transform3D.IDENTITY
var _fallen: Array = []                          # [node, velocity, how long]
var _shake := 0.0
var _lone := false                               # there is no hand to be seen at all

func setup(who: Player, mat: Material) -> void:
	p = who; process_priority = 4
	lap = JSON.parse_string(FileAccess.get_file_as_string("res://episodes/meet_your_match/lap.json"))
	box = Node3D.new(); add_child(box); var all: Node3D = load("res://art/dark_match.glb").instantiate()
	for k in ["sleeve", "tray", "full", "few"]:
		var m: MeshInstance3D = all.find_child(k, true, false); m.get_parent().remove_child(m); m.owner = null; box.add_child(m); m.transform = Transform3D.IDENTITY; m.material_override = mat; m.layers = 2
		if k == "full": full = m
		if k == "few": few = m
	all.free(); few.visible = false; box.global_transform = _on_lap(HOME)
	stick_mat = ShaderMaterial.new(); stick_mat.shader = load("res://episodes/meet_your_match/stick.gdshader"); stick = MeshInstance3D.new(); stick.mesh = wood(); stick.material_override = stick_mat; stick.layers = 2; add_child(stick); stick.visible = false; stick.extra_cull_margin = .05
	flame = Flame.new(); add_child(flame); flame.setup(1.0)
	sparks_mat = ShaderMaterial.new(); sparks_mat.shader = load("res://episodes/meet_your_match/sparks.gdshader"); var q := QuadMesh.new(); q.size = Vector2(.13, .13); sparks = Build.mesh(self, q, Vector3.ZERO, sparks_mat); sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; sparks.visible = false; sparks.extra_cull_margin = .2

## A splint 2 mm square with a drop on the end.
static func wood() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var rings := []
	for i in 17: rings.append([lerpf(0.0, LONG - .0040, i / 16.0), .0011, .0])
	for q in [[LONG - .0044, .0013], [LONG - .0034, .0018], [LONG - .0020, .0020], [LONG - .0007, .0016], [LONG, .0006]]: rings.append([q[0], q[1], 1.0])
	for r in rings:
		for k in 9:
			var a := k / 8.0 * TAU; var c := Vector2(cos(a), sin(a)); var n := Vector3(c.x, 0.0, c.y)
			if r[2] == 0.0: c /= maxf(absf(c.x), absf(c.y))
			else: n.y = clampf((r[0] - LONG + .0024) / .0024, -.6, 1.0)
			st.set_normal(n.normalized()); st.set_uv(Vector2(k / 8.0, r[0] / LONG)); st.add_vertex(Vector3(c.x * r[1], r[0], c.y * r[1]))
	for i in rings.size() - 1: for k in 8: for q in [[0, k], [0, k + 1], [1, k], [0, k + 1], [1, k + 1], [1, k]]: st.add_index((i + q[0]) * 9 + q[1])
	return st.commit()

# ---------------------------------------------------------------- where things come to rest

func ground(x: float, z: float) -> float:
	if bench.has_volume(): return bench.end.y
	var u := clampf((x - lap.x0) / lap.step, 0.0, lap.w - 1.001); var v := clampf((z - lap.z0) / lap.step, 0.0, lap.h - 1.001); var i := int(u); var j := int(v); var w := int(lap.w); var y: Array = lap.y
	return lerpf(lerpf(y[j * w + i], y[j * w + i + 1], u - i), lerpf(y[(j + 1) * w + i], y[(j + 1) * w + i + 1], u - i), v - j)
func _on_lap(at: Vector3) -> Transform3D:
	var x := clampf(at.x, bench.position.x, bench.end.x) if bench.has_volume() else clampf(at.x, -.46, .40); var z := clampf(at.z, bench.position.z, bench.end.z) if bench.has_volume() else clampf(at.z, -.85, -.24); var y := ground(x, z); var n := Vector3(ground(x - .02, z) - ground(x + .02, z), .04, ground(x, z - .02) - ground(x, z + .02)); n = Vector3(n.x, 0, n.z).limit_length(.022) + Vector3(0, .04, 0); n = n.normalized()
	var f := Vector3(sin(_yaw), 0, cos(_yaw)); f = (f - n * f.dot(n)).normalized(); return Transform3D(Basis(n.cross(f), n, f), Vector3(x, y, z) + n * .0085)

# ---------------------------------------------------------------- the box

func _box_in(h: Hand) -> Transform3D:
	var s := 1.0 if h.left else -1.0; var c := Grasp.middle(BOX[0], BOX[1]); return h.carry() * Transform3D(Basis(Vector3(s, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, -s)), c + Vector3(s * .010, 0, -.002))
func take_box(h: Hand, given := false) -> void:
	bh = h; _given = given; _lying = false; h.clasp = Grasp.round_a(BOX[0], BOX[1], BOX[2]); h.buzz(.4, .05); Snd.play("box_one" if empty else ("box_few" if few.visible else "box_up"), box, -4.0, "World", .6); _off = _box_in(h).affine_inverse() * box.global_transform.orthonormalized(); _near = -.2
## You have it with you, wherever you have got to.
## What it was lying on has gone. Unless you have it in your hand, so has the box.
func lose() -> void: lost = true; box.visible = bh != null
func bring() -> void:
	if bh: return
	for h in [p.hands[0], p.hands[1]]: if h.seen and h != mh and not busy.call(h): take_box(h, true); return
func home_is(at: Vector3) -> void: if bh == null: lay(at)
func lay(at: Vector3) -> void: box.global_transform = _on_lap(at); _lying = true
func drop_box() -> void:
	if bh: bh.clasp = PackedVector3Array()
	bh = null; _drop_v = Vector3.ZERO; var f := box.global_basis.z; _yaw = atan2(f.x, f.z)
func _box_now(dt: float) -> void:
	if bh:
		if not bh.seen and p.xr: return
		if _given and bh.holding(): _given = false
		if not _given and not sticky and not bh.holding():
			drop_box(); if lost: Snd.play("box_one", box, -4.0, "World", .8); box.visible = false
			return
		_off = _off.interpolate_with(Transform3D.IDENTITY, 1.0 - exp(-dt * 13.0)); box.global_transform = _box_in(bh) * _off; return
	if lost: return
	if not _lying:
		_drop_v.y -= 9.8 * dt; box.global_position += _drop_v * dt; var to := _on_lap(box.global_position); box.global_basis = Basis(box.global_basis.orthonormalized().get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), 1.0 - exp(-dt * 12.0)))
		box.global_position.x = lerpf(box.global_position.x, to.origin.x, 1.0 - exp(-dt * 8.0)); box.global_position.z = lerpf(box.global_position.z, to.origin.z, 1.0 - exp(-dt * 8.0))
		if box.global_position.y <= to.origin.y: _lying = true; box.global_transform = to; Snd.play("box_one", box, -9.0, "World", .5)
	# In the dark you only have to feel for it.
	var r := .34 if fire <= 0.0 and want else .15
	for h in p.hands:
		if h == mh or not h.seen or not h.holding() or busy.call(h): continue
		if h.grip().distance_to(box.global_position) < r: take_box(h); return

# ---------------------------------------------------------------- the match

func _match_in(h: Hand) -> Transform3D:
	var f := h.frame(h.real); var by := h.carry().basis.orthonormalized(); var s := -1.0 if h.left else 1.0; var g := (f * Consent.GRASP[4] + f * Consent.GRASP[9]) * .5
	var y := (by * Vector3(-.62 * s, .10, -.78)).normalized(); var x := by * Vector3(0, 1, 0); x = (x - y * x.dot(y)).normalized(); return Transform3D(Basis(x, y, x.cross(y)), g - y * .008)
func take_match(h: Hand, given := false) -> void:
	mh = h; _given_m = given; h.clasp = Consent.GRASP; h.buzz(.3, .03); _age = 0.0; broke = false; _tip_was = Vector3.INF; _rest = .25; _fast = 0.0; stick.scale = Vector3.ONE
	for k in ["burned", "ember", "curl"]: stick_mat.set_shader_parameter(k, 0.0)
	stick.visible = true; Snd.play("box_few" if few.visible else "box_full", box, -6.0, "World", .6)
func let_go(gone := false) -> void:
	if mh: mh.clasp = PackedVector3Array()
	if stick.visible and not gone:
		var n := MeshInstance3D.new(); n.mesh = stick.mesh; n.material_override = stick_mat.duplicate(); n.layers = 2; add_child(n); n.global_transform = stick.global_transform; _fallen.append([n, Vector3(0, .1, 0), 0.0])
		if _fallen.size() > 9: _fallen[0][0].queue_free(); _fallen.remove_at(0)
	stick.visible = false; mh = null
func _match_now(dt: float) -> void:
	if mh == null:
		_near_box(dt); return
	if _given_m and mh.holding(): _given_m = false
	if (mh.seen or not p.xr) and not mh.holding() and not _given_m or busy.call(mh):
		if fire > 0.0: _die("match_out")
		let_go(); return
	stick.global_transform = _match_in(mh); var top := stick.global_transform * Vector3(0, LONG * (1.0 - .72 * _age if fire > 0.0 else 1.0), 0)
	if _tip_was == Vector3.INF: _tip_was = top; _box_was = box.global_transform
	var v := (top - _tip_was) / maxf(dt, .001); _wind = _wind.lerp(v, 1.0 - exp(-dt * 12.0))
	if fire > 0.0:
		tip = top; _shake = _shake + dt if v.length() > 2.3 and _age * life > .9 else maxf(_shake - dt, 0.0)            # the stroke that lit it does not put it out again
		if _shake > .16: _die("match_out"); let_go()
	else: _stroke(top, dt)
	_tip_was = top; _box_was = box.global_transform

func _near_box(dt: float) -> void:
	if bh == null or held_up: _near = 0.0; return
	var h: Hand = p.hands[0] if bh == p.hands[1] else p.hands[1]
	if not h.seen or busy.call(h) or not h.holding() or h.grip().distance_to(box.global_position) > .18: _near = minf(_near, 0.0); return
	_near += dt
	if _near < .12: return
	_near = -.6
	if empty: Snd.play("box_one", box, -2.0, "World", .6); h.buzz(.1, .03); bh.buzz(.1, .03)
	else: take_match(h)

## Its head goes along the box, wherever on the box, in whatever direction. A slow one only scrapes.
func _stroke(top: Vector3, dt: float) -> void:
	_rest -= dt
	if bh == null: return
	var now := box.global_transform.affine_inverse() * top; var was := _box_was.affine_inverse() * _tip_was; var d := Geometry3D.get_closest_point_to_segment(now, Vector3(-.028, 0, 0), Vector3(.028, 0, 0)).distance_to(now)
	_fast = lerpf(_fast, (now - was).length() / maxf(dt, .001), 1.0 - exp(-dt * 30.0))
	if _rest > 0.0: _scrape = 0.0; return
	if d < .052 and _fast > .32: _rest = .32; _scrape = 0.0; strike(top); return
	if d < .052 and _fast > _scrape: _scrape = _fast
	elif _scrape > 0.0 and (d > .052 or _fast < _scrape * .5):                                            # over, and it never got up to speed
		if _scrape > .15: Snd.play("match_miss%d" % (randi() % 3), box, -8.0, "World", .5); mh.buzz(.2, .04); _rest = .12
		_scrape = 0.0
func strike(at: Vector3) -> void:
	for h in [mh, bh]: if h: h.buzz(.6, .07)
	if brittle: _snap(at); return
	if may: light_it(); return
	Snd.play("match_miss%d" % (randi() % 3), box, 1.0, "World", .6); _spark(at); spat.emit()
func _spark(at: Vector3) -> void: flash = 1.0; flash_at = at + Vector3(0, .05, 0); sparks.global_position = at; sparks.visible = true; sparks_mat.set_shader_parameter("age", 0.0); sparks_mat.set_shader_parameter("seed", randf() * 50.0)
func _snap(at: Vector3) -> void:
	brittle = false; empty = true; broke = true; full.visible = false; few.visible = false; Snd.play("match_snaps", at, 2.0, "World", .6); _spark(at); flash = .5; stick.scale = Vector3(1, .4, 1); let_go()

func light_it() -> void:
	may = false; want = false; _help = 0.0; _age = 0.0; _shake = 0.0; fire = .01; flame.flare(); Snd.play("match_light%d" % (randi() % 4), flame, 2.0, "World", .6); stick_mat.set_shader_parameter("ember", 1.0); _spark(tip if _lone else _tip_was if _tip_was != Vector3.INF else tip); flash = 0.0
	_loop = Snd.play("match_loop", flame, -8.0, "World", .5); lit.emit()
func _die(sound: String) -> void:
	if fire <= 0.0: return
	fire = 0.0; flame.goes_out(); Snd.play(sound, tip, -2.0, "World", .6); if _loop: Snd.fade(_loop, -50.0, .1, true)
	_loop = null; tween_ember(); out.emit()
func tween_ember() -> void: var m := stick_mat; create_tween().tween_method(func(v): m.set_shader_parameter("ember", v), .8, 0.0, 1.6)
## Whatever is burning goes out, and nobody touched it.
func snuff() -> void: if fire > 0.0: _die("match_out"); let_go()

func _burn(dt: float) -> void:
	if fire <= 0.0: return
	_age += dt / life; fire = move_toward(fire, 1.0, dt * 6.0) * (1.0 if _age < .9 else clampf((1.02 - _age) / .12, .35, 1.0)); stick_mat.set_shader_parameter("burned", lerpf(.10, .76, _age)); stick_mat.set_shader_parameter("curl", smoothstep(.1, .8, _age)); stick_mat.set_shader_parameter("ember", 1.0)
	if _age > .86 and mh: mh.buzz(.25, .03)
	if _age >= 1.0: _die("match_ends"); if mh: mh.buzz(.7, .10)
	if fire <= 0.0: let_go()

# ---------------------------------------------------------------- help

## Nobody has to know how a matchbox works. First the box, then a match, then the stroke.
func _helping(dt: float) -> void:
	if not want or fire > 0.0: _help = 0.0; return
	_help += dt; var seen := p.hands.filter(func(h: Hand): return h.seen and not busy.call(h)); _lone = seen.is_empty()
	if _lone:
		if _help > 9.0 and (may or brittle): tip = p.eye() + p.cam.global_basis * Vector3(.10, 0, 0) + Vector3(0, -.24, 0) + (p.cam.global_basis * Vector3(0, 0, -.38) * Vector3(1, 0, 1)); _done_for_you()
		return
	if bh == null and _help > 6.0:
		var h: Hand = seen[0]
		for q: Hand in seen: if q != mh and q.grip().distance_to(box.global_position) < h.grip().distance_to(box.global_position): h = q
		if h != mh: take_box(h, true); _help = 3.0
	elif bh != null and mh == null and not empty and _help > 9.0:
		for q: Hand in seen: if q != bh: take_match(q, true)
		_help = maxf(_help, 9.0) if mh else 7.0
	elif _help > 16.0 and (may or brittle): _done_for_you()
	elif bh != null and not empty and _help > 4.0 and fmod(_help, 3.0) < dt: Snd.play("box_few" if few.visible else "box_full", box, -9.0, "World", .5); bh.buzz(.15, .05)
func _done_for_you() -> void:
	_help = 0.0
	if brittle: _snap(box.global_position); return
	if mh == null and bh != null: for q in p.hands: if q != bh and q.seen: take_match(q, true)
	light_it()

func _process(dt: float) -> void:
	_box_now(dt); _match_now(dt); _burn(dt); _helping(dt); flame.size = fire
	if fire > 0.0: flame.global_position = tip; flame.wind = (_wind if mh else Vector3.ZERO) - draught
	flash = maxf(flash - dt * 9.0, 0.0)
	if sparks.visible:
		var a: float = sparks_mat.get_shader_parameter("age") + dt * 2.6; sparks_mat.set_shader_parameter("age", a); sparks.visible = a < 1.0
	for f in _fallen:
		if f[2] < 0.0: continue
		f[1] = (f[1] as Vector3) + Vector3(0, -9.8, 0) * dt; var n: Node3D = f[0]; n.global_position += f[1] * dt; n.rotate_object_local(Vector3.RIGHT, dt * 9.0); var y := ground(n.global_position.x, n.global_position.z) + .002
		if n.global_position.y <= y: n.global_position.y = y; var d := n.global_basis.y; d.y = 0.0; d = d.normalized() if d.length() > .1 else Vector3.RIGHT; var x := d.cross(Vector3.UP); n.global_basis = Basis(x, d, x.cross(d)); f[2] = -1.0
