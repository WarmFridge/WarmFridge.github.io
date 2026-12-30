class_name Twister
extends Node3D
## How the house goes, what goes round in it, and the sky that is there afterwards.

signal gave(n: Node3D, at: Vector3, how: float)          # a nail lets go up there. 1: that was the last one, and it is off
const EDGE := 6                          # this piece of the floor stays, with the television on it
var house: StormHouse
var over: ShaderMaterial
var dome: MeshInstance3D
var rim: Node3D
var turn := 1.0                          # how fast it goes round
var now := 0.0
var _round := []
var _up := []
var _pages := []
var water: Flood                         # what they land on
var car: Node3D                          # goes round with its lights on
var nose := Vector3(0, .62, -2.25)       # where they are
var ahead := -1.0                        # which way it drives, along z
var hold_car := false
var near := 0.0                          # how much of the last one is over you
var tall := 0.0                          # how high up in it you are: everything that goes round goes up with you
var flung := 0.0                         # and at the top it lets go of all of it
var far := []                            # whole houses, so far off that they are specks
var beast := Vector4(-1.139, 4.4, .80, 0)  # the last one: which way, how far off, how wide, and whether it is there

func setup(h: StormHouse) -> void:
	house = h; over = Flood._shader("over"); over.set_shader_parameter("cloud", load("res://art/cloud.png")); over.render_priority = -90; var s := SphereMesh.new(); s.radius = 46.0; s.height = 92.0; s.radial_segments = 40; s.rings = 20
	dome = Build.mesh(self, s, Vector3.ZERO, over); dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; rim = Build.model(self, "storm_rim", house._mat("storm_rim")); var r := RandomNumberGenerator.new(); r.seed = 11
	var den := func(k: String) -> Mesh: return house.parts[k].mesh
	for q in [[den.call("sofa"), "storm_den", 5.2, 7.5, 1.0], [den.call("lamp"), "storm_den", 4.2, 9.5, 1.3], [Build.mesh_in("motel_fridge"), "motel_fridge", 7.0, 11.0, 1.0], [Build.mesh_in("mast_car"), "mast_car", 9.5, 14.5, 1.0], [Build.mesh_in("elm"), "bark", 10.5, 9.5, .8], [house.door.mesh, "storm_cellar", 4.6, 6.4, 1.0]]:
		var hub := _circle(q[0], house._outside(q[1]), q[2], q[3], q[4], r)
		if q[1] == "mast_car": car = hub; nose -= (q[0] as Mesh).get_aabb().get_center()
	var wood := house._outside("storm_floor"); for i in 9: _circle(house.bits[[0, 1, 2, 3, 5, 9, 10, 11, 13][i]].mesh, wood, r.randf_range(4.0, 11.0), r.randf_range(6.0, 17.0), r.randf_range(.5, 1.0), r)
	var loose := house._outside("storm_adrift"); for i in 10: _circle(house.parts["f_" + ["plank0", "plank1", "carton", "chair", "sheet", "picture", "basket", "plank0", "plank1", "sheet"][i]].mesh, loose, r.randf_range(3.2, 8.0), r.randf_range(5.0, 13.0), r.randf_range(1.0, 1.6), r)
	var paper := house._mat("storm_adrift"); for i in 16:
		var n := Build.mesh(self, house.parts.page, Vector3.ZERO, paper); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _pages.append({"n": n, "at": _somewhere(r, 7.0 + i * .85), "s": r.randf() * 9.0, "down": false})
	var all := house._open("storm_yard"); for q in [[all.find_child("house", true, false).mesh, "storm_yard", 8, .15], [Build.mesh_in("elm"), "bark", 5, .20], [house.bits[1].mesh, "storm_floor", 18, .30]]:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = q[0]; mm.instance_count = q[2]; var g := MultiMeshInstance3D.new(); g.multimesh = mm; g.material_override = house._outside(q[1], Vector3.ONE * .55); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.custom_aabb = AABB(Vector3(-50, -5, -50), Vector3(100, 80, 100)); add_child(g); var c: Vector3 = (q[0] as Mesh).get_aabb().get_center()
		for i in q[2]: far.append({"mm": mm, "i": i, "c": c, "a": r.randf() * TAU, "r": r.randf_range(24.0, 38.0), "y": r.randf_range(5.0, 46.0), "size": q[3] * r.randf_range(.75, 1.3), "axis": Vector3(r.randf() - .5, r.randf() - .5, r.randf() - .5).normalized(), "s": r.randf() * 9.0, "k": r.randf()})
	all.free(); house.skies.append(over); visible = false; for q in _pages: q.n.visible = false

func _circle(mesh: Mesh, mat: Material, wide: float, high: float, size: float, r: RandomNumberGenerator) -> Node3D:
	var hub := Node3D.new(); add_child(hub); var c := mesh.get_aabb().get_center(); var n := Build.mesh(hub, mesh, -c, mat); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _round.append({"hub": hub, "a": r.randf() * TAU, "r": wide, "y": high, "axis": Vector3(r.randf() - .5, r.randf() - .5, r.randf() - .5).normalized(), "spin": r.randf_range(1.2, 4.0), "size": size, "s": r.randf() * 9.0}); return hub

## All at once: it rattles for a moment, and then it is gone.
func rip(i: int, loose := .7) -> void:
	var n := house.bits[i]; var side := Vector3(1 if n.position.x > 0 else -1, 0, .4).normalized(); _up.append({"n": n, "from": n.transform, "t": 0.0, "loose": loose, "axis": side.cross(Vector3.UP), "v": Vector3(side.x * 1.5, 3.0, -1.0), "mid": n.mesh.get_aabb().get_center(), "w": Vector3(randf() - .5, randf() - .5, randf() - .5) * 6.0, "soft": .25})
func lift(n: Node3D, loose := .3) -> void: _up.append({"n": n, "from": n.transform, "t": 0.0, "loose": loose, "axis": Vector3(1, 0, .3).normalized(), "v": Vector3(-1.0, 4.0, -2.0), "mid": _middle(n), "w": Vector3(.6, .3, -.5), "soft": .25})
## The way a floor really comes off. It is nailed down along one side. It gets bent up round that side, one nail after the other, for `hold` seconds, then it stands up over `up` more, and only then does it go: slowly at first, because it is heavy.
func haul(n: Node3D, hinge: Vector3, axis: Vector3, hold: float, up: float, reach := .62, loud := true) -> void:
	var r := RandomNumberGenerator.new(); r.seed = int(hold * 1000.0 + n.position.x * 37.0 + n.position.z * 91.0); var jerks := []
	for i in 5: jerks.append(Vector2(hold * (.10 + .90 * pow((i + r.randf_range(.15, .75)) / 5.0, .80)), r.randf_range(.012, .022) * (1.0 + .25 * i)))
	for i in 3: jerks.append(Vector2(hold + up * (.22 + .24 * i + r.randf_range(0.0, .10)), r.randf_range(.018, .034)))
	_up.append({"n": n, "from": n.transform, "t": 0.0, "h": hinge, "axis": axis, "hold": hold, "up": up, "reach": reach, "jerks": jerks, "next": 0, "loud": loud, "mid": _middle(n), "s": r.randf() * 9.0, "a": 0.0, "w": Vector3(r.randf() - .5, r.randf() - .5, r.randf() - .5) * 2.6, "soft": 1.7})
## One piece of the floor over your head.
func pry(i: int, hold: float, up: float) -> void:
	var n := house.bits[i]; var b := n.mesh.get_aabb(); var at := n.position; var q: Array = [Vector3(at.x + b.position.x, 2.27, at.z), Vector3(0, 0, 1)] if i < 6 else [Vector3(at.x + b.end.x, 2.27, at.z), Vector3(0, 0, -1)] if i < 12 else [Vector3(at.x, 2.27, at.z + b.end.z), Vector3(1, 0, 0)]
	haul(n, q[0], q[1], hold, up)
func gone() -> bool: return _up.is_empty()
static func _middle(n: Node3D) -> Vector3:
	if n is MeshInstance3D: return (n as MeshInstance3D).mesh.get_aabb().get_center()
	var all := AABB(); var any := false; for c in n.get_children(): if c is MeshInstance3D: var b: AABB = c.transform * (c as MeshInstance3D).mesh.get_aabb(); all = all.merge(b) if any else b; any = true
	return all.get_center()
## Bent up, so far. The free edge shakes, and every nail lets it jump a little.
func _pried(q: Dictionary) -> bool:
	var t: float = q.t; var hold: float = q.hold; var up: float = q.up; var f: Transform3D = q.from; var h: Vector3 = q.h; var a := .03 * clampf(t / hold, 0.0, 1.0); var way := (f * (q.mid as Vector3) - h) * 2.0; way.y = 0.0
	for i in q.jerks.size():
		var j: Vector2 = q.jerks[i]; var s := t - j.x; if s < 0.0: break
		a += j.y * (1.0 - exp(-s * 16.0) * cos(s * 38.0)); if i >= q.next: q.next = i + 1; if q.loud: gave.emit(q.n, h + way * lerpf(1.0, .35, i / 7.0), .25 + .06 * i)
	var w := clampf((t - hold) / up, 0.0, 1.0); a += float(q.reach) * pow(w, 1.9) + (.0035 + .016 * w) * sin(t * 47.0 + float(q.s)) * smoothstep(0.0, .4, t) * (.6 + .4 * sin(t * 5.3 + float(q.s)))
	var rise := Vector3(0, .12 * w * w, 0); q.a = a; q.n.transform = Transform3D(Basis.IDENTITY, h + rise) * Transform3D(Basis(q.axis, a), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -h) * f
	if w < 1.0: return false
	var c: Vector3 = q.n.transform * (q.mid as Vector3); q.v = (q.axis as Vector3).cross(c - h - rise) * (float(q.reach) * 1.9 / up) + Vector3(0, .24 / up, 0); gave.emit(q.n, c, 1.0); return true

const HANG := [[.10, .02, -.03], [.12, .03, .02], [.10, -.02, .02], [.09, .02, .03], [.16, -.03, -.03], [.15, .02, -.04], [.10, .02, -.02], [.17, .03, .04], [.16, -.03, .03], [.08, .01, .02], [.12, -.02, .02], [.11, .02, .01], [.25, .035, .025], [.17, -.04, .02]]
var sag := 0.0                           # how far the ceiling has come down on you
var _sagged := 0.0
var shudder := 0.0                       # the whole floor over your head, before it goes
func update(dt: float) -> void:
	now += dt * maxf(turn, .06); over.set_shader_parameter("now", now)
	if shudder > 0.0 or sag != _sagged:
		_sagged = sag; for i in house.bits.size(): if not house.bits[i].has_meta("off"): var b := house.bits[i]; b.position.y = 2.25 - sag * HANG[i][0] + shudder * .007 * maxf(sin(now * (31.0 + i) + i * 2.0), 0.0); b.rotation = Vector3(HANG[i][1], 0, HANG[i][2]) * sag
		for k in ["beam", "bulb"]: if not house.parts[k].has_meta("off"): house.parts[k].position.y = (1.955 if k == "bulb" else 0.0) - .13 * sag
		house.parts.skirt.position.y = -.06 * sag
	for i in range(_up.size() - 1, -1, -1):
		var q: Dictionary = _up[i]; q.t += dt; q.n.set_meta("off", true)
		if not q.has("free"):
			var f: Transform3D = q.from
			if q.has("hold"):
				if _pried(q): q.free = 0.0
			else:
				var u: float = clampf(q.t / q.loose, 0.0, 1.0); q.n.transform = Transform3D(Basis(q.axis, .22 * u * u + .02 * u * sin(q.t * 60.0)) * f.basis, f.origin + Vector3(0, .16 * u * u + .01 * u * sin(q.t * 47.0), 0)); if u >= 1.0: q.free = 0.0
			continue
		# off: it turns round its own middle, and the wind has to get hold of it first
		q.free += dt; var k := smoothstep(0.0, float(q.soft), float(q.free)); var m: Transform3D = q.n.transform; var c: Vector3 = m * (q.mid as Vector3); q.v += (Vector3(-c.z - .9, 0, c.x) * 5.0 * k + Vector3(0, lerpf(1.2, 19.0, k), 0)) * dt; c += (q.v as Vector3) * dt
		m.basis = Basis((q.w as Vector3).normalized(), dt * (q.w as Vector3).length() * minf(q.free * 1.4, 1.6)) * m.basis; m.origin = c - m.basis * (q.mid as Vector3); q.n.transform = m
		if c.y > 22.0: q.n.visible = false; _up.remove_at(i)
	if not visible: return
	# far off they are slow. Nearer, they are not
	var out := beast.w > .5; var hub := Vector3(cos(beast.x), 0, sin(beast.x)) * 32.0; var wide := tan(asin(minf(beast.z * .66 / beast.y, .85))) * 32.0
	if tall > 0.0: _rubble(dt)
	for q in (far if tall <= 0.0 else []):
		q.a += dt * (.34 if out else .30 + .20 * q.k) * minf(turn, 1.0); var b := Basis(q.axis, now * (.5 + q.k) + q.s).scaled(Vector3.ONE * q.size * (1.6 * smoothstep(.25, .7, near) if out else 1.0)); var at := Vector3(cos(q.a) * q.r, q.y, sin(q.a) * q.r)
		if out:
			var r: float = wide * (1.02 + .55 * q.k * q.k) * (1.0 + .5 * q.y / 46.0); at = hub + Vector3(cos(q.a) * r, 2.0 + q.y * .42 + sin(now * .5 + q.s) * .8, sin(q.a) * r)
			if at.length() > hub.length() + wide * .2: b = Basis().scaled(Vector3.ONE * .0001)
		elif not _going: b = Basis().scaled(Vector3.ONE * .0001)
		q.mm.set_instance_transform(q.i, Transform3D(b, at - b * (q.c as Vector3)))
	for q in _round:
		if hold_car and q.hub == car: continue
		q.a += dt * turn * 9.5 / (q.r + 1.0); var r: float = q.r * (1.0 + .10 * sin(now * .7 + q.s)) + 60.0 * flung * flung; q.hub.transform = Transform3D(Basis(q.axis, now * q.spin + q.s).scaled(Vector3.ONE * q.size), Vector3(cos(q.a) * r, q.y + 1.2 * sin(now * .9 + q.s) + (tall * 1.03 - 5.5 if tall > 0.0 else 0.0), -.9 + sin(q.a) * r))
	for q in _pages: if q.down: _flutter(q, dt)

## What flies about up there: whole trees and half floors, near enough to duck for. A house as small as those far off would look like a toy, so there are none of those.
func _rubble(_dt: float) -> void:
	for q in far:
		var big: bool = q.size < .27 and q.mm.instance_count == 8; var r: float = 6.0 + 6.5 * q.k + 60.0 * flung * flung; var a: float = q.a + now * 9.5 / (r + 1.0); var y: float = fposmod(q.y * 2.3 + now * (1.0 + 2.0 * q.k) - tall * .35, 44.0) - 22.0
		var b := Basis(q.axis, now * (1.0 + 2.0 * q.k) + q.s).scaled(Vector3.ONE * (.0001 if big else 1.0 if q.mm.instance_count == 18 else .75) * smoothstep(22.0, 17.0, absf(y))); var at := Vector3(cos(a) * r, tall + y, -.9 + sin(a) * r); q.mm.set_instance_transform(q.i, Transform3D(b, at - b * (q.c as Vector3)))

func _somewhere(r: RandomNumberGenerator, y: float) -> Vector3:
	var at := Vector3(0, y, 0); while Vector2(at.x, at.z).length() < .75 or at.x == 0.0: at = Vector3(r.randf_range(-1.9, 1.5), y, r.randf_range(-3.0, 1.1))
	return at
## A sheet of paper does not fall, it slides: down to one side until it stalls, tips over, and down to the other. Close over the water it is air that carries it, it puts one edge down, lies down after it, and then it goes where the water goes.
func _flutter(q: Dictionary, dt: float) -> void:
	var at: Vector3 = q.at; var top := water.height(Vector2(at.x, at.z)) + .010; var gap := at.y - top; q.t = q.get("t", 0.0) + dt
	if not q.has("wet"):
		var w: float = q.t * 2.3 + q.s; var ease_: float = smoothstep(0.0, .45, gap); var swing := cos(w); var way := Vector3(cos(q.s * 3.0), 0, sin(q.s * 3.0)); var side := way.cross(Vector3.UP); var tip := .62 * swing * lerpf(.22, 1.0, ease_)
		at += (way * sin(w) * .62 * ease_ + side * .05 * sin(w * .37)) * dt; at.y -= (.42 + .55 * absf(sin(w))) * lerpf(.45, 1.0, ease_) * dt; q.yaw = q.get("yaw", q.s) + dt * .35 * sin(w * .31 + q.s); q.tip = tip; q.way = side; q.roll = .16 * sin(w * .63); q.go = way
		if at.y <= top + .055 * absf(tip): q.wet = 0.0; q.v = way * sin(w) * .22; water.ring(Vector2(at.x, at.z), .25)
		q.n.basis = Basis(side, tip) * Basis(way, q.roll) * Basis(Vector3.UP, q.yaw)
	else:
		q.wet += dt; var v: Vector3 = q.v; var c := Vector2(at.x, at.z); var g := water._gap(c); var push := Vector2.ZERO
		if g < .14: push += water._away(c) * (.14 - g) * 3.0
		var d := c - water._you; if d.length() < .34: push += d.normalized() * (.34 - d.length()) * 3.0
		v = v.lerp(Vector3(sin(at.z * 2.1 + q.t * .23) * .035 + push.x, 0, cos(at.x * 1.9 - q.t * .19) * .035 + push.y), 1.0 - exp(-dt * 1.6)); q.v = v; at += v * dt; var lies := 1.0 - exp(-q.wet * 4.0); at.y = lerpf(at.y, water.height(Vector2(at.x, at.z)) + .010 - .004 * smoothstep(1.0, 9.0, q.wet), 1.0 - exp(-dt * 14.0)); q.tip = (q.tip as float) * exp(-dt * 5.0); q.roll = (q.roll as float) * exp(-dt * 5.0); q.yaw += dt * .06 * sin(q.s)
		var e := .10; var slope := Vector2(water.height(Vector2(at.x + e, at.z)) - water.height(Vector2(at.x - e, at.z)), water.height(Vector2(at.x, at.z + e)) - water.height(Vector2(at.x, at.z - e))) / (2.0 * e) * lies
		q.n.basis = Basis(Vector3(0, 0, 1), slope.x) * Basis(Vector3(1, 0, 0), -slope.y) * Basis(q.way, q.tip) * Basis(q.go, q.roll) * Basis(Vector3.UP, q.yaw) * Basis.from_scale(Vector3(1, lerpf(1.0, .30, lies), 1))
	q.at = at; q.n.position = at

var _going := true
func orbit(on: bool) -> void: _going = on; for q in _round: q.hub.visible = on
## Paper comes down for a long time afterwards.
func paper() -> void: for q in _pages: q.down = true; q.n.visible = true
