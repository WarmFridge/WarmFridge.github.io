class_name SeaBody
extends Node3D
## Your own body from the neck down, in oilskins and boots. Sits in the boat, or hangs in the water.
## The head is there too, but only its shadow: you would be looking at the inside of it.

var p: Player
var boat: Node3D                         # sitting in this, or null when you are in the water
var seat := [Vector3(0, .33, .60), Vector3(.135, .445, .175), Vector3(.145, -.02, .10)]      # there: your hip, a knee and an ankle
var pull := 0.0                          # how hard something has your right ankle
var kick := 1.0
var ground := INF                        # standing on a floor at this height
var hip_at := Vector3.ZERO               # for things that hang on your belt
var face := Basis.IDENTITY
var planted := false                     # your chest stays facing the way it is, however much you look round
var ankle := Vector3.ZERO                # where the rope goes round
var lean := Basis.IDENTITY               # what is upright for you, when the thing you stand on leans
var perch := Callable()                  # not a floor but a ladder: (which foot, your hip, dt) gives the ankle

var _torso: Node3D
var _head: MeshInstance3D
var _nape: MeshInstance3D
var _thigh: Array[Node3D] = []
var _shin: Array[Node3D] = []
var _neck := Vector3.INF
var _yaw := 0.0
var _t := 0.0
var _foot: Array[Vector3] = [Vector3.INF, Vector3.INF]
var _step := -1

func setup(player: Player) -> void:
	p = player; top_level = true; process_priority = 20
	_torso = Build.model(self, "torso", Mat.baked("torso")); var c := SphereMesh.new(); c.radius = .5; c.height = 1.0; c.radial_segments = 20; c.rings = 8; Build.mesh(_torso, c, Vector3(0, -.205, .035), Mat.plain(Color(.026, .025, .030), 1.0)).scale = Vector3(.150, .075, .150)
	_head = _unseen(_skull()); var tube := CylinderMesh.new(); tube.top_radius = .054; tube.bottom_radius = .068; tube.height = 1.0; tube.radial_segments = 12; tube.rings = 0; _nape = _unseen(tube)
	for i in 2: _thigh.append(Build.model(self, "thigh", Mat.baked("thigh"))); _shin.append(Build.model(self, "shin", Mat.baked("shin")))

func _unseen(m: Mesh) -> MeshInstance3D:
	var o := Build.mesh(self, m, Vector3.ZERO, Mat.baked("torso")); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; return o
## Skull, jaw, nose and ears in one piece, with the eyes at the middle of it.
func _skull() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var ball := SphereMesh.new(); ball.radius = .5; ball.height = 1.0; ball.radial_segments = 18; ball.rings = 10
	for q: Array in [[Vector3(0, .022, .088), Vector3(.158, .196, .200)], [Vector3(0, -.062, .040), Vector3(.118, .130, .125)], [Vector3(0, -.030, -.020), Vector3(.030, .050, .040)], [Vector3(-.080, -.012, .090), Vector3(.022, .062, .036)], [Vector3(.080, -.012, .090), Vector3(.022, .062, .036)]]:
		st.append_from(ball, 0, Transform3D(Basis.from_scale(q[1]), q[0]))
	return st.commit()

func _aim(n: Node3D, at: Vector3, y: Vector3, z: Vector3) -> void:
	y = y.normalized(); var x := y.cross(z).normalized(); n.transform = Transform3D(Basis(x, y, x.cross(y)), at)

func _process(dt: float) -> void:
	# everything below is worked out as if you stood upright, and then the whole of you leans
	_t += dt; transform = Transform3D(lean, Vector3.ZERO)
	var c := Transform3D(lean.transposed(), Vector3.ZERO) * p.cam.global_transform.orthonormalized(); var neck := c.origin + c.basis * Vector3(0, -.09, .07) + Vector3(0, -.10, 0); neck.y -= .10 * smoothstep(.55, 1.0, c.basis.z.y)      # looking straight down you see your chest, not the inside of your collar
	var g := -c.basis.z; g -= c.basis.y * g.y; var want := atan2(-g.x, -g.z) if g.x * g.x + g.z * g.z > .04 else _yaw          # looking straight down, the top of your head says which way you face
	if boat: want = clampf(want, -.5, .5) * .5
	if planted: want = 0.0
	_yaw = lerp_angle(_yaw, want, 1.0 - exp(-dt * 1.4))
	if _neck == Vector3.INF: _neck = neck; _yaw = 0.0
	_neck = neck
	var f := Basis(Vector3.UP, _yaw); face = lean * f; var hip: Vector3; _head.transform = c
	var top := c.origin + c.basis * Vector3(0, -.055, .075); var base := neck + Vector3(0, -.07, 0) + f.z * .02; var along := (top - base).normalized(); _aim(_nape, (top + base) * .5, along, f.z); _nape.scale.y = top.distance_to(base)
	if ground != INF: _stand(f, dt); return
	if boat: hip = boat.global_transform * (seat[0] as Vector3)
	else: hip = _neck + f * Vector3(sin(_t * .6) * .02, -.565, .02 + sin(_t * .43) * .03)
	var up := (_neck - hip).normalized(); _aim(_torso, hip + up * .79, up, f.z)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0; var h := hip + f * Vector3(s * .088, -.01, -.02); var k: Vector3; var a: Vector3; var toe := -f.z
		if boat:
			k = boat.global_transform * (seat[1] * Vector3(s, 1, 1) as Vector3); a = boat.global_transform * (seat[2] * Vector3(s, 1, 1) as Vector3); toe = -boat.global_basis.z
		else:
			var w := sin(_t * 1.25 + i * 2.6) * kick; var t := (Vector3(s * .16, -1.0, -.62 - .30 * w)).normalized(); var q := (Vector3(s * .02, -1.0, .30 + .32 * sin(_t * 1.25 + i * 2.6 - .9) * kick)).normalized()
			if i == 1: t = t.lerp(Vector3(.05, -1, -.04), pull).normalized(); q = q.lerp(Vector3(-.03, -1, .02), pull).normalized()
			else: t = t.lerp(Vector3(-.30, -.72, -.75), pull * .7).normalized()
			k = h + f * t * .425; a = k + f * q * .43; toe = -f.z + f * Vector3(0, -.55 - .5 * pull * i, 0)
		k = h + (k - h).normalized() * .425
		var z := (h - k).normalized(); var x := f.x; var y := z.cross(x).normalized(); x = y.cross(z); _thigh[i].transform = Transform3D(Basis(x, y, z), h)
		_aim(_shin[i], k, k - a, -toe)
		if i == 1: ankle = lean * (k + (a - k).normalized() * .345)

## On your own two feet. They stay where they are until you have moved away from them, then follow one at a time.
func _stand(f: Basis, dt: float) -> void:
	var hip := _neck + Vector3(0, -.565, 0) + f.z * .05; hip.y = maxf(hip.y, ground + .30) if not perch.is_valid() else hip.y; hip_at = lean * hip; var up := (_neck - hip).normalized(); _aim(_torso, hip + up * .79, up, f.z)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0; var h := hip + f * Vector3(s * .088, -.01, 0); var want := Vector3(hip.x, ground, hip.z) + f * Vector3(s * .115, 0, .015)
		if _foot[i] == Vector3.INF: _foot[i] = want
		if _step == -1 and _foot[i].distance_to(want) > .16: _step = i
		if _step == i:
			_foot[i] = _foot[i].lerp(want, 1.0 - exp(-dt * 14.0))
			if _foot[i].distance_to(want) < .025: _step = -1
		var lift := .05 if _step == i and _foot[i].distance_to(want) > .05 else 0.0; var a := Vector3(_foot[i].x, ground + .062 + lift, _foot[i].z)
		if perch.is_valid(): a = lean.transposed() * (perch.call(i, hip_at, dt) as Vector3)
		var d := a - h; var L := clampf(d.length(), .30, .853); var dir := d.normalized(); var x := (L * L + .425 * .425 - .43 * .43) / (2.0 * L); var out := sqrt(maxf(.425 * .425 - x * x, .0001)); var way := -f.z if not perch.is_valid() else (f.x * s * .8 - f.z * .5).normalized(); var fw := (way - dir * dir.dot(way)).normalized(); var k := h + dir * x + fw * out
		var z := (h - k).normalized(); var y := z.cross(f.x).normalized(); _thigh[i].transform = Transform3D(Basis(y.cross(z), y, z), h); _aim(_shin[i], k, k - a, f.z)

func hidden(v: bool) -> void: visible = not v
