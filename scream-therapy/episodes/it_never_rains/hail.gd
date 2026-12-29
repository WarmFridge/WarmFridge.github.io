class_name Hail
extends MultiMeshInstance3D
## Hailstones that come in through the window, bounce about and lie there.

const COUNT := 200                       # as many as come in: none of them goes away while you look at it
var rate := 0.0                          # a second
var flood: Flood
var _p := PackedVector3Array()
var _v := PackedVector3Array()
var _s := PackedFloat32Array()
var _next := 0
var _owe := 0.0
var _still := 0.0
var _which := 0                         # never the same one twice running

func setup(f: Flood) -> void:
	flood = f; var m := SphereMesh.new(); m.radius = .5; m.height = 1.0; m.radial_segments = 9; m.rings = 5; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = m; mm.instance_count = COUNT; multimesh = mm; var g := StandardMaterial3D.new(); g.albedo_color = Color(.80, .85, .86); g.roughness = .18; material_override = g; custom_aabb = AABB(Vector3(-3, 0, -4), Vector3(6, 3, 6)); cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in COUNT: _p.append(Vector3(0, -5, 0)); _v.append(Vector3.ZERO); _s.append(randf_range(.016, .034)); mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * .001), Vector3(0, -5, 0)))

func update(dt: float) -> void:
	_owe += rate * dt; _still -= dt
	while _owe > 1.0: _owe -= 1.0; _p[_next] = Vector3(1.80, randf_range(1.68, 1.94), randf_range(-2.28, -1.52)); _v[_next] = Vector3(randf_range(-4.5, -1.8), randf_range(-.6, 1.4), randf_range(-.9, 1.5)); _next = (_next + 1) % COUNT; _still = 4.0
	if _still <= 0.0 and flood.level < 0.0 or _p[0].y < -4.0 and rate <= 0.0: return
	for i in COUNT:
		var q := _p[i]; if q.y < -4.0: continue
		var v := _v[i]; if v.length_squared() < 1e-5 and flood.puddle <= 5.0: continue              # it lies there
		var r := _s[i] * .5; v.y -= 9.8 * dt; q += v * dt; var low := .0; if q.x > 1.16 and q.z > -2.46 and q.z < -1.12: low = .93
		elif q.x > .54 and q.x < 1.02 and q.z > -.66 and q.z < -.16: low = .92
		var w := flood.height(Vector2(q.x, q.z)) - r * .6 if flood.puddle > 5.0 else -1.0
		if q.y < low + r and v.y < 0.0:
			if v.y < -1.6 and randf() < .35: _which = (_which + 1 + randi() % 5) % 6; Snd.play("st_stone%d" % _which, q, -14.0 + minf(-v.y, 5.0), "World", 1.0, randf_range(.88, 1.14))
			q.y = low + r; v = Vector3(v.x * .72, -v.y * .42, v.z * .72); if absf(v.y) < .3: v = Vector3(v.x * exp(-dt * 4.0), 0, v.z * exp(-dt * 4.0)); if v.length_squared() < 4e-4: v = Vector3.ZERO
		if q.y < w: q.y = lerpf(q.y, w, 1.0 - exp(-dt * 8.0)); v = Vector3(v.x * .96, 0, v.z * .96)
		if q.x < -2.36: q.x = -2.36; v.x = -v.x * .4
		if q.z > 1.46: q.z = 1.46; v.z = -v.z * .4
		var c := Vector2(q.x + .42, q.z + .46); if c.length() < .06 + r: var n := c.normalized() * (.06 + r); q.x = n.x - .42; q.z = n.y - .46; v = -v * .4
		_p[i] = q; _v[i] = v; multimesh.set_instance_transform(i, Transform3D(Basis(Vector3(.3, .8, .5).normalized(), i * 1.3 + q.x * 30.0).scaled(Vector3(1.0, .82, .93) * _s[i]), q))
func melt() -> void: visible = false
