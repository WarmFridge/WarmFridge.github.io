extends SceneTree
## Lets a dish and a heap of syringes really fall over a window sill, once, and writes down where everything was: art/needle_fall.res, which menu/spill.gd plays back.
## Also writes what hit what, when and how hard, for the sound (tools/build_menu_real.py needles).
## Run it in an empty project that uses Jolt, 480 steps a second and ten times the gravity (everything is ten times as big in here, so that a needle is not too thin for it):
##   godot --headless --fixed-fps 480 --path <empty project> -s fall_menu_needles.gd -- <needle_fall.res> <hits.json> <seed>
const K := 10.0
const RATE := 60                # pictures a second
const SEC := 4.6
const INSIDE := 9               # lie in the dish; the others come after it
const MANY := 34
const TOP := .829               # of the sill, as in menu/menu.gd

class Thing extends RigidBody3D:
	var hits := []; var last := {}; var now := -9.0; var stuck := false; var needle := true; var speed := 0.0
	func _integrate_forces(s: PhysicsDirectBodyState3D) -> void:
		for i in s.get_contact_count():
			var o := s.get_contact_collider_object(i); var j := s.get_contact_impulse(i).length() / K; var id := o.get_instance_id() if o else 0
			if j > .0035 and now - (last.get(id, -9.0) as float) > .045: last[id] = now; hits.append([now, j, String(o.name) if o else "", name, s.get_contact_collider_position(i) / K])
		speed = s.linear_velocity.length() / K
		if needle and not stuck:                          # point first, steep enough and fast enough: it stays in the wood
			var tip := s.transform.origin; var down := -(-s.transform.basis.z).dot(Vector3.UP)
			if tip.y < .06 and down > .70 and s.linear_velocity.y < -12.0: stuck = true; hits.append([now, .03, "stuck", name, tip / K])

var hits_last := []
func _shape(b: Node3D, s: Shape3D, at: Vector3, turn := Basis.IDENTITY) -> void: var c := CollisionShape3D.new(); c.shape = s; c.transform = Transform3D(turn, at * K); b.add_child(c)
func _box(size: Vector3) -> BoxShape3D: var s := BoxShape3D.new(); s.size = size * K; s.margin = .01; return s
func _rod(r: float, h: float) -> CylinderShape3D: var s := CylinderShape3D.new(); s.radius = r * K; s.height = h * K; s.margin = .005; return s
func _wall(name_: String, size: Vector3, at: Vector3, rub := .55, bounce := .25) -> StaticBody3D:
	var b := StaticBody3D.new(); b.name = name_; _shape(b, _box(size), at); var m := PhysicsMaterial.new(); m.friction = rub; m.bounce = bounce; b.physics_material_override = m; root.add_child(b); return b
func _bean(r: float, y: float, a: float) -> Vector3: return Vector3(r * (1.0 + .10 * cos(2.0 * a)) * cos(a) * 1.55, y, r * sin(a) * (1.0 - .22 * sin(a)) + .020 * cos(a) * cos(a))

func _syringe(i: int) -> Thing:
	var b := Thing.new(); b.name = "n%d" % i; var up := Basis(Vector3.RIGHT, PI / 2)
	_shape(b, _rod(.0078, .071), Vector3(0, 0, .1205), up); _shape(b, _rod(.0016, .080), Vector3(0, 0, .042), up); _shape(b, _box(Vector3(.071, .0060, .020)), Vector3(0, 0, .156)); _shape(b, _rod(.0024, .048), Vector3(0, 0, .182), up); _shape(b, _box(Vector3(.026, .0045, .026)), Vector3(0, 0, .216))
	b.mass = .055; b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM; b.center_of_mass = Vector3(0, 0, .125) * K; var m := PhysicsMaterial.new(); m.friction = .30; m.bounce = .30; b.physics_material_override = m; b.contact_monitor = true; b.max_contacts_reported = 8; b.continuous_cd = true; b.angular_damp = .4; b.can_sleep = false; root.add_child(b); return b

func _dish() -> Thing:
	var b := Thing.new(); b.name = "dish"; b.needle = false; var n := 22
	var floor_ := ConvexPolygonShape3D.new(); var pts := PackedVector3Array()
	for i in n: for y in [0.0, .003]: pts.append(_bean(.043, y, i * TAU / n) * K)
	floor_.points = pts; _shape(b, floor_, Vector3.ZERO)
	for i in n:
		var c := ConvexPolygonShape3D.new(); var q := PackedVector3Array()
		for a in [i * TAU / n, (i + 1) * TAU / n]: q.append_array([_bean(.0425, .0, a) * K, _bean(.0385, .003, a) * K, _bean(.0615, .036, a) * K, _bean(.0575, .036, a) * K])
		c.points = q; _shape(b, c, Vector3.ZERO)
	b.mass = .16; var m := PhysicsMaterial.new(); m.friction = .25; m.bounce = .32; b.physics_material_override = m; b.contact_monitor = true; b.max_contacts_reported = 12; b.continuous_cd = true; b.angular_damp = .25; b.can_sleep = false; root.add_child(b); return b

## The last one is pushed out slowly, point first. It tips over the edge when more than half of it has gone, slides off and comes down on its point.
## A rod on an edge: s is how far its middle is past it, a how steeply it points down.
const LAST := 2.80
func _last(v: float) -> Dictionary:
	var out := {}; var k2 := .0052; var edge := Vector2(.12, TOP + .008); var s := -.37; var a := 0.0; var w := 0.0; var t := LAST; var dt := 1.0 / 480.0; var free := false; var at := Vector2.ZERO; var go := Vector2.ZERO; var landed := -1.0; var n := 0
	while t < SEC + .1:
		if not free:
			if s < 0.0: s += v * dt
			else: var push := 9.81 * sin(a) + s * w * w; w += (9.81 * s * cos(a) - 2.0 * s * v * w) / (k2 + s * s) * dt; v += push * dt; s += v * dt; a += w * dt
			var d := Vector2(cos(a), -sin(a)); at = edge + d * s
			if s > .100: free = true; go = d * v + Vector2(-sin(a), -cos(a)) * s * w
		elif landed < 0.0:
			go.y -= 9.81 * dt; at += go * dt; a += w * dt; var tip := at + Vector2(cos(a), -sin(a)) * .125
			if tip.y < -.011: landed = t
		if n % 8 == 0: var d := Vector2(cos(a), -sin(a)); var tip := at + d * .125; out[n / 8] = Transform3D(Basis.looking_at(Vector3(.10, d.y, d.x).normalized(), Vector3.UP if absf(d.y) < .95 else Vector3.BACK) * Basis(Vector3.BACK, .4), Vector3(-.065 + .10 * (tip.x - .12), tip.y, tip.x))
		n += 1; t += dt
	out["landed"] = landed; out["steep"] = rad_to_deg(a); out["z"] = at.x; return out

func _initialize() -> void: _go()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var r := RandomNumberGenerator.new(); r.seed = int(a[2])
	_wall("sill", Vector3(1.06, .034, 1.90), Vector3(0, TOP - .017, -.83), .22, .15); _wall("edge", Vector3(.8, .8, 2.0), Vector3(0, .39, -1.000)); _wall("floor", Vector3(8, 1, 8), Vector3(0, -.5, 2.0), .5, .28)
	for s in [-1.0, 1.0]: _wall("side", Vector3(.2, 1.2, 1.8), Vector3(s * .490, TOP + .5, -.92), .3, .1)
	var dish := _dish(); dish.position = Vector3(-.05, TOP + .002, -.34) * K; dish.rotation.y = .25; var all: Array[Thing] = [dish]
	await process_frame
	var waits := {}
	for i in MANY:
		var b := _syringe(i); var lie := Basis(Vector3.UP, r.randf_range(-.5, .5) + (PI / 2 if r.randf() < .5 else -PI / 2)) * Basis(Vector3.BACK, r.randf() * TAU); var mid := Vector3(0, 0, .108)
		if i < INSIDE: b.transform = Transform3D(lie, (dish.position / K + Vector3(r.randf_range(-.02, .02), .065, r.randf_range(-.02, .02)) - lie * mid) * K)
		else:                                             # they come sliding over the sill one after the other, fewer and fewer
			var n := (i - INSIDE) / float(MANY - INSIDE - 1); var toward := r.randf() < .70; lie = Basis(Vector3.UP, r.randf_range(-.6, .6) + (PI if toward else r.randf_range(1.0, 2.1) * (1.0 if r.randf() < .5 else -1.0))) * Basis(Vector3.BACK, r.randf() * TAU)
			waits[b] = [.34 + 1.75 * pow(n, 1.35), Transform3D(lie, (Vector3(r.randf_range(-.24, .24), TOP + r.randf_range(.02, .07), -.46) - lie * mid) * K), Vector3(r.randf_range(-.35, .35), .0, r.randf_range(1.75, 2.6)) * K]; b.freeze = true; b.position = Vector3(3.0 * i, 60, -60); all.append(b); continue
		all.append(b)
		for w in 26: await physics_frame
	for w in 380: await physics_frame
	for b in all: b.hits.clear()
	dish.linear_velocity = Vector3(.10, 0, 1.95) * K; dish.angular_velocity = Vector3(0, .8, 0)
	for i in INSIDE: all[1 + i].linear_velocity = dish.linear_velocity
	var film := []; var t := 0.0; var dt := 1.0 / 480.0; var next := 0.0; var held := {}
	while t < SEC:
		for b in waits.keys():
			if t >= waits[b][0]: b.freeze = false; b.transform = waits[b][1]; b.linear_velocity = waits[b][2]; b.angular_velocity = Vector3(r.randfn(0, 1.5), r.randfn(0, 1.5), r.randfn(0, 4)); waits.erase(b)
		for b in all:
			b.now = t
			if b.stuck and not held.has(b): held[b] = t; b.freeze = true; var q := b.transform; q.origin.y = minf(q.origin.y, -.0) - .11; b.transform = q
		if t >= next:
			next += 1.0 / RATE; var row := []
			for b in all: row.append(b.transform)
			film.append(row)
		await physics_frame; t += dt
	var last := _last(.56); print("the last one lands at %.2f s, %.0f degrees, %.2f m from the wall" % [last["landed"], last["steep"], last["z"]]); hits_last = [last["landed"], .05, "stuck", "last", -.05, 0.0, last["z"]]
	var im := Image.create(all.size() * 2 + 2, film.size(), false, Image.FORMAT_RGBAH); var hits := []; var where := []
	var cols := all.size() * 2
	for f in film.size():
		var g := f - int(LAST * RATE); var q: Transform3D = last.get(g, Transform3D(Basis.IDENTITY, Vector3(0, -9, 0))); var turn := q.basis.orthonormalized().get_rotation_quaternion(); im.set_pixel(cols, f, Color(q.origin.x, q.origin.y, q.origin.z, last["landed"])); im.set_pixel(cols + 1, f, Color(turn.x, turn.y, turn.z, turn.w))
	for f in film.size(): for i in all.size():
		var q: Transform3D = film[f][i]; var rot := q.basis.orthonormalized().get_rotation_quaternion(); var at := q.origin / K if q.origin.y < 40.0 else Vector3(0, -9, 0); im.set_pixel(i * 2, f, Color(at.x, at.y, at.z, held.get(all[i], -1.0))); im.set_pixel(i * 2 + 1, f, Color(rot.x, rot.y, rot.z, rot.w))
	for b in all:
		for h in b.hits: hits.append([h[0], h[1], h[2], h[3], h[4].x, h[4].y, h[4].z])
		if waits.has(b): continue
		where.append([String(b.name), b.position.x / K, b.position.y / K, b.position.z / K, held.get(b, -1.0), b.speed])
	hits.append(hits_last); hits.sort_custom(func(x, y): return x[0] < y[0]); var file := FileAccess.open(a[1], FileAccess.WRITE); file.store_string(JSON.stringify({"hits": hits, "where": where})); file.close()
	ResourceSaver.save(im, a[0], ResourceSaver.FLAG_COMPRESS); print("stuck %d, in the room %d, furthest %.2f, still moving %d, %d hits" % [held.size(), where.filter(func(w): return w[3] > .1).size(), where.map(func(w): return w[3]).max(), where.filter(func(w): return w[5] > .05).size(), hits.size()]); quit()
