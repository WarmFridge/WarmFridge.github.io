class_name Little
extends Node3D
## A sparrow with a part of its own. You can follow it with your eyes from the chimney to wherever it lands.

enum { OFF, FLY, SIT, LOOSE }
var p: Player
var state := OFF
var seat := Callable()                   # gives the place its feet are
var room := AABB()                       # where it may go when it is loose
var alert := 0.0                         # 1: it does nothing but look at you

var _sit: Node3D
var _wing: Node3D
var _path := Curve3D.new()
var _t := 0.0
var _dur := 1.0
var _yaw := 0.0
var _want := 0.0
var _next := 0.0
var _hop := 0.0
var _s := randf()
var _after := Callable()
var _was := Vector3.ZERO

func setup(player: Player, like: ShaderMaterial, coat: Material) -> void:
	p = player; top_level = true; visible = false
	_sit = Build.model(self, "robin", coat); _sit.scale = Vector3.ONE * .1; _sit.position.y = -.007
	var m := like.duplicate() as ShaderMaterial; m.set_shader_parameter("mode", 3); m.set_shader_parameter("tint", Vector3(5.0, 3.5, 2.3)); m.set_shader_parameter("rate", 15.0 + 3.0 * _s); m.set_shader_parameter("gulls", 0.0); m.set_shader_parameter("seed", _s)
	_wing = Build.model(self, "crow_fly", m); _wing.scale = Vector3.ONE * .30; _wing.set_script(load("res://episodes/birds_of_a_feather/beat.gd")); _wing.set("m", m); (_wing.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))

## Through these places, and then to sit where "to" says.
func fly(via: Array, to: Callable, sec: float, then := Callable()) -> void:
	_path = Curve3D.new(); var q: Array = via.duplicate(); q.append(to.call() + Vector3(0, .05, 0))
	for i in q.size(): var d: Vector3 = (q[mini(i + 1, q.size() - 1)] - q[maxi(i - 1, 0)]) * .22; _path.add_point(q[i], -d, d)
	seat = to; _dur = sec; _t = 0.0; _after = then; _was = q[0]; state = FLY; visible = true; _show(false)
func loose() -> void: if state != OFF: state = LOOSE; _t = 0.0; _was = global_position; _show(false)
func off() -> void: state = OFF; visible = false
func chirp(vol := 0.0) -> void: Snd.play("chirp%d" % (randi() % 3), self, vol, "World", .7, randf_range(.94, 1.08))
func _show(sits: bool) -> void: _sit.visible = sits; _wing.visible = not sits

func _head(at: Vector3, dt: float) -> void:
	var v := at - _was; _was = at; global_position = at
	if v.length() > .0004: v.y *= .6; var b := Basis.looking_at(v.normalized() if absf(v.normalized().y) < .95 else Vector3.FORWARD, Vector3.UP); global_basis = global_basis.orthonormalized().slerp(b, 1.0 - exp(-dt * 16.0))

func _process(dt: float) -> void:
	if state == OFF: return
	_t += dt
	match state:
		FLY:
			var u := clampf(_t / _dur, 0.0, 1.0); var e := 1.0 - pow(1.0 - u, 1.45); var at := _path.sample_baked(e * _path.get_baked_length(), true); at.y += sin(_t * 9.0 + _s * 6.0) * .035 * sin(u * PI); _head(at, dt)
			if u >= 1.0: state = SIT; _show(true); _next = randf_range(.25, .6); _look(true); _yaw = _want; _hop = 1.0; if _after.is_valid(): _after.call()
		SIT:
			_next -= dt; _hop = maxf(_hop - dt * 7.0, 0.0)
			if _next < 0.0: _next = randf_range(.30, 1.3); _look(randf() < maxf(.45, alert)); if randf() > .55 + alert: _hop = 1.0
			_yaw = lerp_angle(_yaw, _want, 1.0 - exp(-dt * 26.0)); global_transform = Transform3D(Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, .10 * sin(floorf(_t * 2.3) * 7.7) * (1.0 - alert)), seat.call() + Vector3(0, sin(_hop * PI) * .016, 0))
		LOOSE:                                                          # round and round you, like all the others
			var w := (1.0 if _s > .5 else -1.0) * lerpf(2.2, 3.4, fposmod(_s * 7.0, 1.0)); var q := _t * w + _s * 60.0; var r := lerpf(.75, 1.45, fposmod(_s * 13.0, 1.0)) * (1.0 + .25 * sin(_t * 1.7 + _s * 31.0)); var e := p.eye(); var at := Vector3(e.x + cos(q) * r, lerpf(room.position.y + .5, room.end.y - .2, fposmod(_s * 29.0, 1.0)) + .25 * sin(_t * 2.3 + _s * 9.0), e.z + sin(q) * r)
			at = at.clamp(room.position, room.end); _head(_was.lerp(at, 1.0 - exp(-dt * minf(_t * 2.5, 6.0))), dt)
func _look(at_you: bool) -> void: var d := p.eye() - global_position; var a := atan2(-d.x, -d.z); _want = a + randf_range(-.12, .12) if at_you else a + randf_range(-1.7, 1.7)
