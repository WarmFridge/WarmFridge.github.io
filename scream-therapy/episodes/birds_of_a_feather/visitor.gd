class_name Visitor
extends Node3D
## One crow with a part of its own: it comes, it sits on something (you, for instance), it looks at you, and it goes.

enum { OFF, COMING, SITTING, GOING, HOVER }
var p: Player
var state := OFF
var anchor: Callable                     # gives a Transform3D: where its feet are, facing -z
var watch := 1.0                         # how much of the time it is looking at you
var size := 1.10
var jaw := 0.0
var crouch := 0.0
var low := 0.0                           # how far down on its legs it stays
var aim := Vector3(0, 0, -.5)            # hovering: where, from your eyes
var struck: Callable                     # called when it hits you
var batted: Callable                     # called when you hit it
var prey: Callable                       # hovering: whose face, if it is not yours. Gives a Transform3D that looks along -z
var carry: Node3D                        # something in its beak
var gentle := false                      # it has only come to look
var claws_out := .9

var _sit: MeshInstance3D
var _fly: MeshInstance3D
var _sm: ShaderMaterial
var _fm: ShaderMaterial
var _t := 0.0
var _dur := 1.0
var _from := Vector3.ZERO
var _way := Vector3.UP
var _turn := Vector2.ZERO
var _want := Vector2.ZERO
var _next := 0.0
var _last := Vector3.ZERO
var _peck := 0.0
var _lunge := 0.0
var _next_hit := 1.0
var _seed := randf() * 50.0
var _speck := 1.0                        # a long way off it starts as nothing much
var _pull := 0.0

func setup(player: Player, like: ShaderMaterial) -> void:
	p = player; top_level = true
	_sm = ShaderMaterial.new(); _sm.shader = load("res://episodes/birds_of_a_feather/bird.gdshader"); _sm.set_shader_parameter("alone", true)
	for k in ["a", "n", "r"]: _sm.set_shader_parameter("tex_" + k, load("res://art/crow_hi_%s.png" % k))
	_fm = like.duplicate() as ShaderMaterial; _fm.set_shader_parameter("mode", 3); _fm.set_shader_parameter("seed", randf()); _fm.set_shader_parameter("gulls", 0.0)
	_sit = Build.model(self, "crow_hi", _sm).find_children("*", "MeshInstance3D", true, false)[0]; _fly = Build.model(self, "crow_fly_hi", _fm).find_children("*", "MeshInstance3D", true, false)[0]
	_fly.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4)); _sit.custom_aabb = AABB(Vector3(-.4, -.1, -.4), Vector3(.8, .7, .8)); _show(0)

func mats() -> Array: return [_sm, _fm]
func gull(on: bool) -> void: _fm.set_shader_parameter("gulls", 1.0 if on else 0.0); size = 1.25 if on else 1.10
func _show(k: int) -> void: _sit.visible = k == 1; _fly.visible = k == 2

func come(from: Vector3, to: Callable, sec: float) -> void: _speck = 0.0 if from.distance_to(p.eye()) > 12.0 else 1.0; anchor = to; _from = from; _dur = sec; _t = 0.0; _last = from; state = COMING; _show(2)
func sit_now(to: Callable, hole := Vector4.ZERO) -> void: _sm.set_shader_parameter("hole", hole); anchor = to; state = SITTING; _show(1)
func hover(from: Vector3, at: Vector3, sec: float, whose := Callable()) -> void: _speck = 0.0 if from.distance_to(p.eye()) > 9.0 else 1.0; prey = whose; gentle = false; aim = at; _from = from; _dur = sec; _t = 0.0; _next_hit = .7; _last = from; state = HOVER; _show(2)
func go(way := Vector3.ZERO) -> void:
	if state in [OFF, GOING]: return
	if way == Vector3.ZERO: way = (global_position - p.eye()) * Vector3(1, 0, 1); way = way.normalized().rotated(Vector3.UP, randf_range(-.5, .5)) + Vector3(0, .45, 0)
	_from = global_position + (Vector3(0, .16, 0) if state == SITTING else Vector3.ZERO); _way = way; _t = 0.0; state = GOING; _last = _from; _show(2)
func off() -> void: state = OFF; _show(0)
func caw(id: String, vol := 0.0, sec := .3) -> void:
	Snd.play(id, self, vol, "World", .8); var t := create_tween(); t.tween_property(self, "jaw", 1.0, .06); t.tween_interval(sec); t.tween_property(self, "jaw", 0.0, .12)
## The tip of its beak, in the world.
func beak() -> Vector3:
	if _fly.visible: return global_transform * Vector3(0, -.006 - .10 * claws_out * float(state == HOVER), -.196)
	var b := Basis(Vector3.UP, _turn.x) * Basis(Vector3.RIGHT, _turn.y - 1.1 * _peck); return global_transform * (Vector3(0, .262 - .06 * (maxf(crouch, low) + .7 * _peck), -.085) + b * Vector3(0, -.008, -.108))
func peck() -> void: var t := create_tween(); t.tween_property(self, "_peck", 1.0, .07); t.tween_property(self, "_peck", 0.0, .16)

func _put(at: Vector3, dir: Vector3, roll := 0.0, pitch := 0.0) -> void:
	var z := -dir.normalized(); if absf(z.y) > .97: z = Vector3(0, 0, 1)
	var x := Vector3.UP.cross(z).normalized(); global_transform = Transform3D((Basis(x, z.cross(x), z) * Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, pitch)).scaled_local(Vector3.ONE * size * smoothstep(0.0, 1.0, _speck)), at)
	if carry != null: carry.global_position = beak()

func _process(dt: float) -> void:
	if state == OFF: return
	_t += dt; _seed += dt; _speck = minf(_speck + dt * 1.2, 1.0)
	match state:
		COMING:
			var a: Transform3D = anchor.call(); var u := clampf(_t / _dur, 0.0, 1.0); var end := a.origin + Vector3(0, .17, 0); var mid := end + Vector3(0, .35, 0) + (_from - end) * Vector3(.35, .10, .35); var at := _from.lerp(mid, u).lerp(mid.lerp(end, u), u); var v := at - _last; _last = at
			var brake := smoothstep(.62, .92, u); _put(at, v if v.length() > .0005 else -a.basis.z, sin(u * 5.0) * .3 * (1.0 - brake), brake * .75); _fm.set_shader_parameter("claws", brake); _fm.set_shader_parameter("rate", lerpf(5.5, 9.0, brake)); _fm.set_shader_parameter("glide", smoothstep(.2, .4, u) * (1.0 - brake) * .8)
			if u >= 1.0: state = SITTING; _show(1); global_transform = Transform3D(a.basis.orthonormalized().scaled_local(Vector3.ONE * size), a.origin); crouch = 1.0; create_tween().tween_property(self, "crouch", 0.0, .35)
		SITTING:
			var a: Transform3D = anchor.call(); global_transform = Transform3D(a.basis.orthonormalized().scaled_local(Vector3.ONE * size), a.origin)
			if carry != null: carry.global_position = beak()
			_next -= dt
			if _next < 0.0: _next = randf_range(.35, 1.9); _want = Vector2(randf_range(-1.3, 1.3), randf_range(-.4, .5)) if randf() > watch else Vector2.INF
			var want := _want; if want == Vector2.INF: var L := global_transform.affine_inverse() * p.eye() - Vector3(0, .262, -.09); want = Vector2(clampf(atan2(-L.x, -L.z) + .42 * sin(floorf(_seed * .8) * 2.4), -2.2, 2.2), clampf(atan2(L.y, Vector2(L.x, L.z).length()), -.8, .9))
			_turn = _turn.lerp(want, 1.0 - exp(-dt * 22.0)); _sm.set_shader_parameter("turn", _turn + Vector2(0, -1.1 * _peck)); _sm.set_shader_parameter("jaw", jaw); _sm.set_shader_parameter("crouch", maxf(crouch, low) + .7 * _peck)
		HOVER:
			var c: Transform3D = prey.call() if prey.is_valid() else p.cam.global_transform; var goal := c.origin + Basis(Vector3.UP, c.basis.get_euler().y) * aim + Vector3(sin(_seed * 3.1), cos(_seed * 3.9) * .8, sin(_seed * 2.3)) * .05; _next_hit -= dt; _lunge = maxf(_lunge - dt * 4.5, 0.0)
			if _next_hit < 0.0 and not gentle and _t > 1.3: _next_hit = randf_range(.45, .9); _lunge = 1.0; if struck.is_valid(): struck.call(self)
			goal = goal.lerp(c.origin + (goal - c.origin).normalized() * .30, sin(_lunge * PI)); var near := smoothstep(0.0, 1.0, _t / 1.3); var was := _last; _last = _last.lerp(goal, 1.0 - exp(-dt * 9.0)) if near >= 1.0 else _from.lerp(goal, 1.0 - pow(1.0 - _t / 1.3, 1.5)) + Vector3(0, sin(near * PI) * .30, 0); var fwd := (c.origin - _last + Vector3(0, .04, 0)).normalized().lerp((_last - was).normalized(), (1.0 - near) * float(_last.distance_to(was) > .001)); _put(_last, fwd, sin(_seed * 5.0) * .25, (.62 - .25 * sin(_lunge * PI)) * near); _fm.set_shader_parameter("claws", claws_out * near); _fm.set_shader_parameter("rate", 9.5); _fm.set_shader_parameter("glide", 0.0)
			if not prey.is_valid(): for h in p.hands: if h.seen and not h.guessed and h.palm().distance_to(_last) < .20 and h.speed > .5: if batted.is_valid(): batted.call(self, h); go(); return
			if _t > _dur: go()
		GOING:
			var at := _from + _way * (7.0 * _t * _t / (_t + .5)) + Vector3(0, .5 * _t, 0); var v := at - _last; _last = at; _put(at, v if v.length() > .0005 else _way, 0.0, .35 * exp(-_t * 3.0)); _fm.set_shader_parameter("claws", exp(-_t * 3.0)); _fm.set_shader_parameter("rate", 8.0); _fm.set_shader_parameter("glide", 0.0)
			if _t > 5.0: off()
