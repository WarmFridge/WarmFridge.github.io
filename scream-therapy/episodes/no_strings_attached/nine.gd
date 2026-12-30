class_name Nine
extends Node3D
## The nine who live in the shop, in the order in which Penny counts them, and Penny herself: who they are, and where each of them belongs.
## Two stand on the upper board, two sit on the lower one, two sit in the window, and the three dummies on the bench.

enum { ROSE, FERN, BONNET, CURLS, BLUE, MOURNING, CHESTER, SAILOR, GENT }
const HIGH := .56                                         # how tall the ones of porcelain are
const TALL := .82                                         # and the wooden ones
## [model, what she wears, the colour of her eyes, how she stands or sits, where, which way]. The height is that of the board under her.
const WHO := [
	["doll_rose", "doll_rose", Color(.13, .24, .38), Doll.STAND_ONE, Vector3(-1.14, 1.34, .10), 1.62],
	["doll_curls", "doll_fern", Color(.17, .26, .15), Doll.STAND_PROUD, Vector3(-1.15, 1.34, -.50), 1.44],
	["doll_bonnet", "doll_bonnet", Color(.26, .15, .08), Doll.SIT_LAP, Vector3(-1.205, .74, -.44), 1.69],
	["doll_curls", "doll_curls", Color(.13, .24, .38), Doll.SIT_EDGE, Vector3(-1.069, .74, .22), 1.47],
	["doll_rose", "doll_blue", Color(.15, .28, .36), Doll.SIT_LEAN, Vector3(1.50, .661, .305), -1.57],
	["doll_bonnet", "doll_mourning", Color(.10, .10, .11), Doll.SIT_LAP, Vector3(1.52, .661, .81), -1.47],
	["doll_dummy", "doll_dummy", Color(.13, .24, .38), Doll.BENCH_CROSS, Vector3(-.02, .46, 1.31), 3.04],
	["doll_dummy", "doll_sailor", Color(.17, .26, .15), Doll.BENCH_LEAN, Vector3(.36, .46, 1.31), 3.19],
	["doll_dummy", "doll_gent", Color(.10, .09, .08), Doll.BENCH_BACK, Vector3(.74, .46, 1.31), 3.30]]
const PENNY := Vector3(-.02, .92, -1.10)

var all: Array[Doll] = []
var penny: Doll

func setup() -> Nine:
	for q: Array in WHO:
		var d := Doll.new(); add_child(d); d.setup(q[0], q[1], TALL if q[0] == "doll_dummy" else HIGH, q[2]); d.name = "n%d_%s" % [all.size(), (q[1] as String).trim_prefix("doll_")]; d.set_meta("whole", d.body.mesh); all.append(d); home(d)
	penny = Doll.new(); add_child(penny); penny.setup("doll_penny", "", HIGH, Color(.12, .27, .45)); penny.name = "penny"; penny.position = PENNY; return self

func of(d: Doll) -> int: return all.find(d)
## Back where she belongs, at once, and as she was.
func home(d: Doll) -> void:
	var q: Array = WHO[of(d)]; d.visible = true; d.scale = Vector3.ONE; d.position = q[4]; d.rotation = Vector3(0, q[5], 0); _cloth(d, d.pose if false else int(q[3])); d.snap(q[3]); d.ground = 0.0
## Her skirt does not bend. While she sits on something she wears another one, that was made sitting.
func _cloth(d: Doll, pose: int) -> void:
	if d.wood: return
	var low := pose in [Doll.SIT_LEAN, Doll.SIT_LAP, Doll.SIT_EDGE, Doll.SIT_SHY, Doll.SIT_PROUD, Doll.SIT_SLEEPY]; if low == d.has_meta("sits"): return
	if not low: d.remove_meta("sits"); d.body.mesh = d.get_meta("whole"); d.body.material_override = d.mat; return
	d.set_meta("sits", true); var q: Array = WHO[of(d)]
	if not d.has_meta("sitting"):
		var g: Node = load("res://art/%s_sit.glb" % q[0]).instantiate(); d.set_meta("sitting", (g.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh); g.free()
		var m: ShaderMaterial = d.mat.duplicate(); for k in ["n", "r"]: m.set_shader_parameter("tex_" + k, load("res://art/%s_sit_%s.png" % [q[0], k]))
		m.set_shader_parameter("tex_a", load("res://art/%s_sit_a.png" % q[1])); d.set_meta("lap", m)
	d.body.mesh = d.get_meta("sitting"); d.body.material_override = null; d.body.set_surface_override_material(0, d.mat); d.body.set_surface_override_material(1, d.get_meta("lap"))
## Somewhere else, at once, while nobody can see it. From then on she is on her feet.
func put(d: Doll, at: Vector3, yaw: float, pose := Doll.STAND) -> void: d.visible = true; _cloth(d, pose); d.position = at; d.rotation = Vector3(0, yaw, 0); d.snap(pose)
func put_looking(d: Doll, at: Vector3, to: Vector3, pose := Doll.STAND) -> void: put(d, at, atan2(to.x - at.x, to.z - at.z), pose)
func look(at: Vector3) -> void: for d in all: d.look = at
func lit(pane: Color, tone := .86) -> void:
	for d in all + [penny]: d.lit(pane, tone); if d.has_meta("lap"): (d.get_meta("lap") as ShaderMaterial).set_shader_parameter("tone", tone); (d.get_meta("lap") as ShaderMaterial).set_shader_parameter("pane", pane)
