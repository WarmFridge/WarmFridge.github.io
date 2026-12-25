class_name Board
extends Node3D
## The breaker box in the basement. One of the fuses is black. Pull it out, put a new one in, push the big handle up.
## You need one hand for the match, so whatever you do here you do with the other one. If that one still has the matchbox, it puts it down first.

signal tried                                     # the handle went up and came back
signal pulled
signal fitted
signal up

const ON := .08                                  # the handle: 0 is straight up, and it comes down towards you
const OFF := 2.72
const SLOTS := [-.235, -.165, -.095, -.025]
const SLOT := Vector3(-.235, -.005, .0680)
const PIVOT := Vector3(.262, .010, .070)
const GRIP := Vector3(.072, .128, 0)
const BAR := .0142
const PINCH_THUMB: Array[Vector3] = [Vector3(-.024, -.014, -.028), Vector3(-.040, -.034, -.050), Vector3(-.038, -.052, -.076), Vector3(-.030, -.062, -.100)]
const NEW_AT := Vector3(-.06, .932, -.335)

var p: Player
var m: Matches
var lever: Node3D
var dead: Node3D
var fresh: Node3D
var dead_mat: ShaderMaterial
var fresh_mat: ShaderMaterial
var turn := OFF
var dead_in := true
var fresh_in := false
var burnt := false
var held_on := false                             # the handle stays up
var blue := 0.0                                  # the light of it blowing

var _was := {}
var _pull := 0.0                                 # how far out your hand was when it took hold
var _by := {}                                    # how long a hand with something in it has been waiting here
var _lh: Hand                                    # has the handle
var _fh: Hand                                    # has a fuse
var _which: Node3D
var _off := Transform3D.IDENTITY
var _drop := {}
var _v := 0.0
var _pinch := Hand.bent([[.62, .52, .22], [.70, .52, .22], [.78, .54, .22], [.86, .56, .22]], PINCH_THUMB)

func setup(who: Player, matches: Matches, mats: Callable) -> void:
	p = who; m = matches; process_priority = 3; var all: Node3D = load("res://art/dark_fuse.glb").instantiate(); var mat: ShaderMaterial = mats.call("dark_fuse")
	_take(all, "mesh", mat, self); lever = _take(all, "lever", mat, self); var src: MeshInstance3D = all.find_child("fuse", true, false)
	for i in 5:
		var n := MeshInstance3D.new(); n.mesh = src.mesh; var q := mat; if i == 0 or i == 4: q = mat.duplicate()
		n.material_override = q; add_child(n); n.position = Vector3(SLOTS[i % 4], SLOT.y, SLOT.z)
		if i == 0: dead = n; dead_mat = q; q.set_shader_parameter("tint", Vector3(.10, .080, .070))
		if i == 4: fresh = n; fresh_mat = q; n.visible = false
	var tin := _take(all, "tin", mat, self); tin.global_transform = Transform3D(Basis(Vector3.UP, .25), Vector3(.35, .921, -.44)); var lid := _take(all, "lid", mat, self); lid.global_transform = Transform3D(Basis(Vector3.UP, -.4), Vector3(.485, .921, -.36)); all.free()
func _take(all: Node3D, id: String, mat: Material, to: Node3D) -> MeshInstance3D: var q: MeshInstance3D = all.find_child(id, true, false); q.get_parent().remove_child(q); q.owner = null; to.add_child(q); q.material_override = mat; return q

func offer() -> void: fresh.visible = true; fresh.global_transform = Transform3D(Basis(Vector3.UP, .5) * Basis(Vector3.RIGHT, -PI * .5), NEW_AT); Snd.play("fuse_down", fresh, 2.0, "World", .6)
func busy(h: Hand) -> bool: return h == _lh or h == _fh
func bar() -> Vector3: return lever.global_transform * GRIP
func _seat() -> Transform3D: return global_transform * Transform3D(Basis.IDENTITY, SLOT)
func done() -> bool: return fresh_in and not burnt

# ---------------------------------------------------------------- how it lies in your fingers

## Between the thumb on one side and two fingers on the other, for Hand.carry().
func _held(left: bool) -> Transform3D:
	var a := _pinch[4]; var b := (_pinch[9] + _pinch[14]) * .5; var x := (b - a).normalized(); var z := Vector3(0, 0, 1); z = (z - x * z.dot(x)).normalized(); var t := Transform3D(Basis(x, z.cross(x), z), (a + b) * .5 - z * .030)
	if left: var f := Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO); t = f * t * f
	return t
## Where the hand really is, also while it is holding on to something that will not give.
static func _real(h: Hand) -> Transform3D: var f := h.frame(h.real); return Transform3D(f.basis * Basis.from_scale(Vector3(-1, 1, 1)), f.origin) if h.left else f
static func _mirror(t: Transform3D, left: bool) -> Transform3D: return Transform3D(t.basis * Basis.from_scale(Vector3(-1, 1, 1)), t.origin) if left else t

func _process(dt: float) -> void:
	blue = maxf(blue - dt * 3.4, 0.0)
	for h in p.hands:
		var now := h.seen and h.holding(); var is_new: bool = now and not _was.get(h, false); _was[h] = now
		if h == m.mh or busy(h) or not now: _by[h] = 0.0; continue
		if m.want and (m.bh == null or m.mh == null): _by[h] = 0.0; continue           # you are feeling about for the matches: nothing else gets in the way
		var what := _near(h); _by[h] = (_by.get(h, 0.0) as float) + dt if what != "" else 0.0
		if what == "" or not (is_new or (_by[h] as float) > .55) or m.busy.call(h): continue
		if h == m.bh: m.drop_box()
		if what == "lever": _lh = h; h.clasp = Grasp.round_a(BAR, BAR, BAR); h.buzz(.4, .04); _v = 0.0
		else:
			_fh = h; _which = dead if what == "dead" else fresh; _pull = maxf((_real(h) * _held(h.left).origin - _seat().origin).dot(_seat().basis.z), -.03); h.clasp = _pinch; h.buzz(.35, .04); _drop.erase(_which); _off = (h.carry() * _held(h.left)).affine_inverse() * _which.global_transform if _which == fresh or not dead_in else Transform3D.IDENTITY
			if not _in(_which): Snd.play("fuse_out", _which, -14.0, "World", .6)
	_fuse_now(dt); _lever_now(dt)
func _in(n: Node3D) -> bool: return dead_in if n == dead else fresh_in
func _near(h: Hand) -> String:
	var g := h.grip()
	if held_on: return ""
	if fresh.visible and not fresh_in and g.distance_to(fresh.global_position) < .11: return "fresh"
	if g.distance_to(dead.global_transform * Vector3(0, 0, .03)) < .085: return "dead"
	if g.distance_to(bar()) < .13: return "lever"
	return ""

func _fuse_now(dt: float) -> void:
	for n: Node3D in _drop.keys():
		var v: float = _drop[n] - 9.8 * dt; _drop[n] = v; n.global_position.y += v * dt; n.global_basis = Basis(n.global_basis.orthonormalized().get_rotation_quaternion().slerp((Basis(Vector3.UP, .8) * Basis(Vector3.RIGHT, -PI * .5)).get_rotation_quaternion(), 1.0 - exp(-dt * 10.0))); n.global_position.z = lerpf(n.global_position.z, clampf(n.global_position.z, -.55, -.29), 1.0 - exp(-dt * 9.0)); n.global_position.x = clampf(n.global_position.x, -.19, 1.0)
		if n.global_position.y < .932: n.global_position.y = .932; _drop.erase(n); Snd.play("fuse_down", n, 0.0, "World", .6)
	if _fh == null: return
	var h := _fh; h.pinned = null; var mine := _real(h) * _held(h.left)
	if not h.seen or not h.holding(): _loose(); return
	if _in(_which):
		var seat := _seat(); var pull := (_real(h) * _held(h.left).origin - seat.origin).dot(seat.basis.z) - _pull; var out := clampf(pull * .35, 0.0, .014); _which.global_transform = seat.translated_local(Vector3(0, 0, out)); var as_held := _which.global_transform * Transform3D(Basis(Vector3.BACK, PI if h.left else 0.0), Vector3.ZERO)
		h.pinned = _mirror(as_held * _held(h.left).affine_inverse(), h.left)
		if pull > .050:
			h.pinned = null; _off = mine.affine_inverse() * _which.global_transform; Snd.play("fuse_out", _which, 3.0, "World", .6); h.buzz(.6, .07)
			if _which == dead: dead_in = false; pulled.emit()
			else: fresh_in = false
		return
	_off = _off.interpolate_with(Transform3D.IDENTITY, 1.0 - exp(-dt * 12.0)); _which.global_transform = mine * _off
	# close enough to its place, it finds the rest of the way by itself
	if not dead_in and not fresh_in and _which.global_position.distance_to(_seat() * Vector3(0, 0, .025)) < .062:
		_which.global_transform = _seat(); Snd.play("fuse_in", _which, 3.0, "World", .6); h.buzz(.7, .08); var w := _which; _let(); if w == dead: dead_in = true
		else: fresh_in = true; fitted.emit()
func _let() -> void:
	if _fh: _fh.clasp = PackedVector3Array(); _fh.pinned = null
	_fh = null; _which = null
func _loose() -> void:
	if _in(_which): _which.global_transform = _seat()
	else: _drop[_which] = 0.0
	_let()

func _lever_now(dt: float) -> void:
	if _lh:
		var h := _lh; var c := Grasp.middle(BAR, BAR); var t := _real(h); var piv := global_transform * PIVOT; var q := t * c - piv; var want := clampf(atan2(q.z, q.y) if q.z > 0.0 else (0.0 if q.y > 0.0 else PI), ON, OFF); h.pinned = null
		if not h.seen or not h.holding() or (t * c).distance_to(bar()) > .34: _off_lever()
		else:
			var was := turn; turn = lerpf(turn, want, 1.0 - exp(-dt * 16.0)); _turned()
			if absf(turn - was) > .012: h.buzz(.12, .02)
			var x := global_basis.x * (1.0 if t.basis.x.dot(global_basis.x) >= 0.0 else -1.0); var z := t.basis.z - x * t.basis.z.dot(x); z = z.normalized() if z.length() > .2 else global_basis.z; var b := Basis(x, z.cross(x), z); h.pinned = _mirror(Transform3D(b, bar() - b * c), h.left)
			if turn < .34: _at_the_top()
		return
	if held_on or turn >= OFF: return
	_v += dt * 26.0 * maxf(sin(turn), .25); turn += _v * dt
	if turn >= OFF: turn = OFF; Snd.play("lever_falls", lever, lerpf(-14.0, 3.0, clampf(_v / 9.0, 0.0, 1.0)), "World", .7); _v = 0.0
	_turned()
func _turned() -> void: lever.rotation = Vector3(turn, 0, 0)
func _off_lever() -> void:
	if _lh: _lh.clasp = PackedVector3Array(); _lh.pinned = null
	_lh = null
func _at_the_top() -> void:
	if _lh: _lh.buzz(.9, .12)
	_off_lever(); turn = ON; _turned(); Snd.play("lever_up", lever, 5.0, "World", .8)
	if done(): held_on = true; up.emit()
	else: _v = 2.5; tried.emit()

# ---------------------------------------------------------------- what somebody else does for you, in the dark, and what it does by itself

func he_pulls() -> void:
	if not dead_in: return
	if _which == dead: _let()
	dead_in = false; dead.global_position = Vector3(-.15, .99, -.42); _drop[dead] = 0.0; Snd.play("fuse_out", _seat().origin, 3.0, "World", .8); pulled.emit()
func he_fits() -> void:
	if fresh_in: return
	if _which == fresh: _let()
	he_pulls(); fresh.visible = true; _drop.erase(fresh); fresh_in = true; fresh.global_transform = _seat(); Snd.play("fuse_in", fresh, 3.0, "World", .8); fitted.emit()
func he_pushes(stays := false) -> void:
	_off_lever(); if stays: burnt = false; fresh_mat.set_shader_parameter("tint", Vector3.ONE)
	turn = ON; _turned(); held_on = true; Snd.play("lever_up", lever, 5.0, "World", 1.0)
func blow() -> void:
	burnt = true; held_on = false; _v = 6.0; blue = 1.0; fresh_mat.set_shader_parameter("tint", Vector3(.10, .080, .070)); Snd.play("breaker_blows", self, 9.0, "World", 1.2); for h in p.hands: h.buzz(1.0, .25)
