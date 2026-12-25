class_name Monster extends Node3D
## What has been living in the pipes. One cockroach, half a metre without the feelers.
## You say where its body is going and where its feet should be; it works out its own legs. +z is its head, +y its back.

const HIPS := [Vector3(.105, -.090, .130), Vector3(.125, -.100, -.030), Vector3(.140, -.103, -.205)]
const LONG := [[.22, .22, .14], [.27, .29, .18], [.33, .42, .22]]
const HEAD := Vector3(0, -.058, .335)

signal stepped(at: Vector3)

var big := .60
var from := Transform3D.IDENTITY         # it is on its way from here
var to := Transform3D.IDENTITY           # to here
var way := 1.0                           # and this far along
var strain := 0.0                        # how hard it is pulling
var hold := false                        # somebody else moves it
var want: Array[Vector3] = []            # where the feet should be: right front, middle, back, then left. In the world
var face: Array[Vector3] = []            # and which way out of the surface is, there
var free := [false, false, false, false, false, false]      # this one is feeling about in the air
var toes: Array[Vector3] = []
var spread := 0.0                        # wings
var buzz := 0.0
var gape := .12                          # jaws
var chew := 0.0
var reach := Vector3.ZERO                # what the feelers are after
var root := Transform3D.IDENTITY         # if only the feelers are out: where they come from
var only_feelers := false
var out := 0.0                           # how much of the feelers there is
var clip := -9.0
var mats: Array[ShaderMaterial] = []

var _now := 0.0
var _legs: Array = []
var _step: Array = []
var _jaws: Array[Node3D] = []
var _palps: Array[Node3D] = []
var _wings: Array[Node3D] = []
var _under: Array[Node3D] = []
var _feel: Array[ShaderMaterial] = []
var _tip: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _shell: Node3D

func setup(layer: int) -> void:
	_shell = Node3D.new(); add_child(_shell); Build.model(_shell, "big_body", _mat("big_body"))
	for s: float in [1.0, -1.0]:
		var j := _part("big_jaw", Vector3(1, 1, 1) if s > 0.0 else Vector3(-1, 1, 1)); j.position = HEAD + Vector3(.030 * s, -.050, .010); _jaws.append(j)
		var q := _part("big_palp", Vector3(s, 1, 1) * .82); q.position = HEAD + Vector3(.036 * s, -.066, .004); _palps.append(q)
		var u := _part("big_wing", Vector3(s * 1.02, 1, .98), Vector3(1.9, 1.7, 1.3)); u.position = Vector3(.012 * s, .034, .165); _under.append(u)
		var w := _part("big_wing", Vector3(s, 1, 1)); w.position = Vector3(.010 * s, .048 + .004 * s, .165); _wings.append(w)
	for i in 6: _legs.append([_part("big_thigh"), _part("big_shin"), _part("big_foot")]); want.append(Vector3.ZERO); face.append(Vector3.UP); toes.append(Vector3.ZERO); _step.append([1.0, Vector3.ZERO, Vector3.ZERO])
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 90
	for i in n + 1: for k in 6: st.set_normal(Vector3.UP); st.set_uv(Vector2(i / float(n), k / 5.0)); st.add_vertex(Vector3.ZERO)
	for i in n: for k in 5: for q: int in [i * 6 + k, i * 6 + k + 6, i * 6 + k + 1, i * 6 + k + 1, i * 6 + k + 6, i * 6 + k + 7]: st.add_index(q)
	var mesh := st.commit()
	for i in 2: var o := MeshInstance3D.new(); o.mesh = mesh; var m := ShaderMaterial.new(); m.shader = load("res://episodes/no_vacancy/feeler.gdshader"); o.material_override = m; o.custom_aabb = AABB(Vector3.ONE * -9, Vector3.ONE * 18); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); _feel.append(m); mats.append(m)
	for g: Node in find_children("*", "GeometryInstance3D", true, false): (g as GeometryInstance3D).layers = layer

func _mat(id: String, tint := Vector3.ONE) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://episodes/no_vacancy/shell.gdshader"); for k in ["a", "n", "r"]: m.set_shader_parameter("tex_" + k, load("res://art/%s_%s.png" % [id, k]))
	m.set_shader_parameter("tint", tint); m.set_shader_parameter("glow", .30); mats.append(m); return m
func _part(id: String, s := Vector3.ONE, tint := Vector3.ONE) -> Node3D: var n := Node3D.new(); _shell.add_child(n); var o := Build.model(n, id, _mat(id, tint)); o.scale = s; return n

## Off it goes to a new place, while its feet look after themselves.
func go(there: Transform3D) -> void: from = global_transform.orthonormalized(); to = there; way = 0.0
func stand(i: int, at: Vector3, up := Vector3.UP) -> void: want[i] = at; face[i] = up; free[i] = false
func snap() -> void: for i in 6: toes[i] = want[i]; _step[i][0] = 1.0

func tick(dt: float) -> void:
	_now += dt
	if not hold:
		var t := from.interpolate_with(to, smoothstep(0.0, 1.0, way)); var pull := strain * Vector3(sin(_now * 9.0), sin(_now * 13.0) * .7, sin(_now * 11.0 + 1.0))
		t.basis = t.basis * Basis.from_euler(pull * .07 + Vector3(sin(_now * 1.7), sin(_now * 1.3), sin(_now * 2.1)) * .012); t.origin += t.basis * pull * .006; global_transform = Transform3D(t.basis.scaled(Vector3.ONE * big), t.origin)
	_shell.visible = not only_feelers
	for m in mats: m.set_shader_parameter("clip", clip)
	_feelers(dt)
	if only_feelers: return
	_walk(dt)
	var bite := chew * (.5 + .5 * sin(_now * 21.0)) * (.6 + .4 * sin(_now * 5.3)); for i in 2: var s := 1.0 - 2.0 * i; _jaws[i].rotation.z = s * (gape + bite * .75); _palps[i].rotation = Vector3(.25 * sin(_now * 8.0 + i * 2.0), .3 * sin(_now * 6.1 + i), s * (.15 + .22 * sin(_now * 9.3 + i * 1.4)))
	for i in 2:
		var s := 1.0 - 2.0 * i; _wings[i].rotation = Vector3(.55 * spread + .02 * sin(_now * 40.0) * buzz, s * 1.25 * spread, -s * .35 * spread)
		var f := sin(_now * 105.0 + i) * buzz; _under[i].rotation = Vector3(.18 * spread + .16 * f, s * .95 * spread, -s * (.10 * spread + .55 * f))

func _walk(dt: float) -> void:
	var inv := global_transform.affine_inverse(); var busy := 0
	for i in 6: if _step[i][0] < 1.0: busy += 1
	for i in 6:
		var q: Array = _step[i]; var side := 1.0 if i < 3 else -1.0; var k := i % 3; var goal: Vector3 = want[i]
		if free[i]: toes[i] = toes[i].lerp(goal + Vector3(sin(_now * 4.1 + i), sin(_now * 5.3 + i * 2.0), sin(_now * 3.7 + i)) * .035, 1.0 - exp(-dt * 9.0))
		elif q[0] < 1.0:
			q[0] = minf(q[0] + dt / .15, 1.0); toes[i] = (q[1] as Vector3).lerp(goal, q[0]) + face[i] * sin(PI * q[0]) * .055
			if q[0] >= 1.0: stepped.emit(goal)
		elif toes[i].distance_to(goal) > .035 and busy < 3: q[0] = 0.0; q[1] = toes[i]; busy += 1
		# From the hip to the toes, in its own size.
		var a: Vector3 = HIPS[k] * Vector3(side, 1, 1); var toe := inv * toes[i]; var up := (inv.basis * face[i]).normalized(); var l: Array = LONG[k]
		var away: Vector3 = toe - a; away -= up * away.dot(up); away = away.normalized() if away.length() > .01 else Vector3(side, 0, 0); var ankle: Vector3 = toe - away * (l[2] as float) * .86 + up * (l[2] as float) * .42
		var d: Vector3 = ankle - a; var far: float = clampf(d.length(), absf(l[0] - l[1]) + .02, (l[0] + l[1]) * .995); d = d.normalized(); ankle = a + d * far
		var pole := Vector3(side * .75, .85, [.35, .0, -.45][k]); pole = (pole - d * pole.dot(d)).normalized(); var x: float = (l[0] * l[0] - l[1] * l[1] + far * far) / (2.0 * far); var knee: Vector3 = a + d * x + pole * sqrt(maxf(l[0] * l[0] - x * x, 0.0))
		_bone(_legs[i][0], a, knee, pole, l[0]); _bone(_legs[i][1], knee, ankle, pole, l[1]); _bone(_legs[i][2], ankle, toe, up, l[2])

func _bone(n: Node3D, a: Vector3, b: Vector3, up: Vector3, l: float) -> void:
	var z := (b - a).normalized(); var x := up.cross(z).normalized(); n.transform = Transform3D(Basis(x, z.cross(x), z) * Basis.from_scale(Vector3.ONE * l), a)

func _feelers(dt: float) -> void:
	for i in 2:
		var s := 1.0 - 2.0 * i; var t := root if only_feelers else global_transform; var o: Vector3 = root * Vector3(.008 * s, 0, 0) if only_feelers else global_transform * (HEAD + Vector3(.032 * s, .004, .040)); var f := t.basis.z.normalized(); var x := t.basis.x.normalized() * s; var L := 1.15 * big * maxf(out, .02)
		var aim := reach - o; aim = aim.normalized() * L if aim.length() > L else aim; var tip := o + aim * .55 + f * L * .30 + x * L * (.34 + .16 * sin(_now * 1.9 + i * 2.0)) + Vector3(0, L * .22 * sin(_now * 2.7 + i * 3.0), 0) + t.basis.z.normalized() * L * .10 * sin(_now * 3.3 + i)
		_tip[i] = tip if _tip[i] == Vector3.ZERO or _tip[i].distance_to(tip) > 1.0 else _tip[i].lerp(tip, 1.0 - exp(-dt * 7.0)); var m := _feel[i]
		m.set_shader_parameter("p0", o); m.set_shader_parameter("p1", o + (f * .8 + x * .35).normalized() * L * .34); m.set_shader_parameter("p2", o.lerp(_tip[i], .66) + (f * .5 + x * .6) * L * .20); m.set_shader_parameter("p3", _tip[i]); m.set_shader_parameter("now", _now + i * 3.7); m.set_shader_parameter("thick", .0072 * big)
