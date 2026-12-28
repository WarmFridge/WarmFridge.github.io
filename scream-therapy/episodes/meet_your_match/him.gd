class_name Him
extends Node3D
## Whoever is in the house. He is sculpted once for every place you find him in, and never moves by the light of your matches.

const NECK := Vector3(0, 1.500, -.004)           # standing, from the floor
const SEAT_NECK := .570                          # sitting, from the seat, before he leans
const SIT_BEND := .06
const LEAN := 1.0                                # bent over from the hips, as in tools/build_dark_people.py
const MOST := .84                                # no neck turns further than this
const WRISTS := {"stand": [Vector3(.262, .905, .045), Vector3(-.262, .905, .045)], "sit": [Vector3(.150, .175, .315), Vector3(-.150, .175, .315)], "lean": [Vector3(.130, 1.010, .600), Vector3(-.165, 1.075, .640)]}

var pose := ""
var head: Node3D
var nod := 0.0                                   # chin on the chest
var turn := 0.0
var tilt := 0.0
var stare := false                               # he looks at you
var close := 0.0                                 # his eyes
var wide := .35
var held := {}                                   # a hand put somewhere by itself: 0 his left, 1 his right -> Transform3D
var fists := {}                                  # and how it is closed
var hands: Array[Hand] = []
var tall := 1.75
var _poses := {}
var _eyes: Array[Node3D] = []
var _lids: Array[ShaderMaterial] = []
var _breath := 0.0
var _blink := 3.0
var _p: Player

func setup(who: Player, mats: Callable) -> void:
	_p = who
	for k in ["stand", "sit", "lean"]: var n := Build.model(self, "him_" + k, mats.call("him_" + k)); n.visible = false; _poses[k] = n
	head = Node3D.new(); add_child(head); Build.model(head, "him_head", mats.call("him_head")); var face := Node3D.new(); head.add_child(face); face.scale = Figure.HEAD
	var em := ShaderMaterial.new(); em.shader = load("res://core/eye.gdshader"); em.set_shader_parameter("iris", Color(.34, .40, .42)); em.set_shader_parameter("sore", .30); em.set_shader_parameter("pupil", .20); var ball := SphereMesh.new(); ball.radius = Figure.BALL; ball.height = Figure.BALL * 2.0; ball.radial_segments = 26; ball.rings = 15
	for sx: float in [1.0, -1.0]:
		var c := Vector3(Figure.EYES_AT.x * sx, Figure.EYES_AT.y, Figure.EYES_AT.z); _eyes.append(Build.mesh(face, ball, c, em))
		for sd: float in [1.0, -1.0]:
			var m := ShaderMaterial.new(); m.shader = load("res://core/eyelid.gdshader"); m.set_shader_parameter("side", sd); m.set_shader_parameter("skin", Color(.44, .33, .28)); m.set_shader_parameter("radius", Figure.BALL * 1.10); m.set_shader_parameter("worn", .55)
			var g := PlaneMesh.new(); g.size = Vector2.ONE; g.subdivide_width = 16; g.subdivide_depth = 8; var l := Build.mesh(face, g, c, m); l.custom_aabb = AABB(Vector3.ONE * -.03, Vector3.ONE * .06); _lids.append(m)
	for i in 2: var h := Hand.new(); add_child(h); h.setup(i == 0); h.tone("pale"); h.set_process(false); hands.append(h)
	gone()

func gone() -> void: pose = ""; held.clear(); fists.clear(); head.visible = false; for k in _poses: _poses[k].visible = false
func be(what: String, at: Vector3, yaw: float) -> void:
	pose = what; position = at; rotation = Vector3(0, yaw, 0); held.clear(); fists.clear(); nod = 0.0; turn = 0.0; tilt = 0.0; stare = false; close = 0.0; wide = .35; head.visible = true
	for k in _poses: _poses[k].visible = k == what
	for h in hands: h._mesh.layers = 2 if what == "lean" else 1; h._mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if what == "lean" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON          # too near the flame
func face_you() -> void: var d := _p.eye() - global_position; rotation.y = atan2(d.x, d.z)
func mouth() -> Vector3: return head.global_transform * Vector3(0, -.065, .12)

## A hand of his by where the wrist is, where the fingers point and where the back of it looks.
static func wrist(left: bool, at: Vector3, fingers: Vector3, back: Vector3) -> Transform3D:
	var z := -fingers.normalized(); var y := (back - z * back.dot(z)).normalized(); var x := y.cross(z); return Transform3D(Basis(-x if left else x, y, z), at)

func _neck() -> Transform3D:
	if pose == "lean": return Transform3D(Basis(Vector3.RIGHT, LEAN * .45), Vector3(0, 1.265, .484))
	if pose != "sit": return Transform3D(Basis.IDENTITY, NECK)
	var b := Basis(Vector3.RIGHT, SIT_BEND); return Transform3D(b, b * Vector3(0, SEAT_NECK, .060))
func _process(dt: float) -> void:
	_breath += dt; var n := _neck(); var lift := .0025 * sin(_breath * 1.5); var way := Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, nod) * Basis(Vector3.BACK, tilt)
	head.transform = Transform3D(n.basis * way, n.origin + Vector3(0, lift, 0)) * Transform3D(Basis.IDENTITY, Vector3(0, .140, .010))
	if stare:
		var a := head.transform; var to := (global_transform.affine_inverse() * _p.eye() - a.origin).normalized(); var side := clampf(atan2(to.x, to.z), -MOST, MOST); var up := clampf(asin(to.y), -.9, .7); to = Vector3(sin(side) * cos(up), sin(up), cos(side) * cos(up))
		head.transform = Transform3D(Basis.looking_at(-to, Vector3.UP) * Basis(Vector3.BACK, tilt) * Basis(Vector3.RIGHT, nod), a.origin)
	_blink -= dt; var shut := 0.0
	if _blink < .16: shut = sin(clampf(_blink / .16, 0.0, 1.0) * PI)
	if _blink < 0.0: _blink = randf_range(4.0, 8.0)
	for m in _lids: m.set_shader_parameter("close", maxf(close, shut if stare else 0.0)); m.set_shader_parameter("wide", wide)
	for e in _eyes:
		var to := (e.get_parent() as Node3D).global_transform.affine_inverse() * _p.eye() - e.position; e.basis = Basis.looking_at(-to, Vector3.UP) if to.z > .02 else Basis.IDENTITY
	for i in 2:
		var h := hands[i]
		if held.has(i): h.clasp = fists.get(i, Hand.closed(.30, .42, .22, REST_THUMB)); h.pinned = held[i]
		elif pose != "":
			var at: Vector3 = WRISTS[pose][i]; var out := 1.0 if i == 0 else -1.0
			match pose:
				"stand": h.clasp = Hand.closed(.22, .40, .22, REST_THUMB); h.pinned = global_transform * wrist(i == 0, at + Vector3(0, .012, 0), Vector3(-.10 * out, -1, .10), Vector3(out, 0, .10))
				"sit": h.clasp = Hand.closed(.32, .38, .20, REST_THUMB); h.pinned = global_transform * wrist(i == 0, at, Vector3(.05 * out, -.42, 1), Vector3(.15 * out, 1, .4))
				"lean": h.clasp = Hand.closed(.32, .38, .20, REST_THUMB); h.pinned = global_transform * wrist(i == 0, at, Vector3(-.5 * out, .05, .5), Vector3(.4 * out, .6, .2))
		else: h.pinned = null
		h.update(Transform3D.IDENTITY, dt)
const REST_THUMB: Array[Vector3] = [Vector3(-.024, -.014, -.028), Vector3(-.040, -.020, -.058), Vector3(-.048, -.026, -.088), Vector3(-.050, -.032, -.112)]
