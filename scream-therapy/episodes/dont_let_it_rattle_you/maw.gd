class_name Maw
extends Node3D
## Its throat, with you in it. It stands wherever your head was; -z is where you are going.

const WIDE := .172
var mat: ShaderMaterial
var tube: MeshInstance3D
var slid := 0.0; var shut := 0.0; var glow := 0.0; var beat := 0.0; var tight := 0.0; var ring := -9.0; var pull := Vector2.ZERO; var last := Vector3.ZERO
var shine: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO]
var on := false; var front := 9.0; var room := 0.0            # room: how much your head pushes it out
var p: Player
var wet: OmniLight3D

func setup(player: Player) -> void:
	p = player; mat = ShaderMaterial.new(); mat.shader = load("res://episodes/dont_let_it_rattle_you/maw.gdshader"); mat.set_shader_parameter("tex_a", load("res://art/gut_a.png")); mat.set_shader_parameter("tex_n", load("res://art/gut_n.png")); mat.set_shader_parameter("skins", load("res://art/snake_skins_a.png"))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 132; var zs := PackedFloat32Array(); var z := .56
	while z > -1.62: zs.append(z); z -= .0125 if z > -.55 else .03
	for k in zs:
		for i in n + 1: st.set_normal(Vector3.UP); st.set_tangent(Plane(1, 0, 0, 1)); st.set_uv(Vector2(i / float(n), 0)); st.add_vertex(Vector3(0, 0, k))
	for k in zs.size() - 1:
		for i in n: var a := k * (n + 1) + i; for q: int in [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]: st.add_index(q)
	tube = Build.mesh(self, st.commit(), Vector3.ZERO, mat); tube.custom_aabb = AABB(Vector3(-1, -1, -2), Vector3(2, 2, 3)); tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wet = OmniLight3D.new(); add_child(wet); wet.omni_range = 1.4; wet.light_color = Color(1, .45, .32); wet.light_energy = 0.0; wet.light_specular = 1.6; visible = false

## How far out you can press: it gives, and then it does not.
func _out(q: Vector3, near: float) -> Vector3:
	var l := to_local(q); var r := Vector2(l.x, l.y / .94); var most := WIDE + .055 - near; if l.z < -.45: most *= lerpf(1.0, .35, smoothstep(-.45, -.95, l.z))
	var o := Vector3.ZERO; if r.length() > most: var k := r.normalized() * (most - r.length()); o = Vector3(k.x, k.y * .94, 0)
	if l.z < -.78: o.z = -.78 - l.z
	if l.z > .34: o.z = .34 - l.z
	return global_basis * o
func head(q: Vector3, _near: float) -> Vector3:
	var l := to_local(q); var r := Vector2(l.x, l.y); var o := Vector3.ZERO; if r.length() > .085: var k := r.normalized() * (.085 - r.length()); o = Vector3(k.x, k.y, 0)
	o.z = clampf(l.z, -.16, .14) - l.z; return global_basis * o

func _process(_dt: float) -> void:
	if not visible: return
	mat.set_shader_parameter("now", Time.get_ticks_msec() / 1000.0); mat.set_shader_parameter("slid", slid); mat.set_shader_parameter("front", front); mat.set_shader_parameter("shut", shut); mat.set_shader_parameter("glow", glow); mat.set_shader_parameter("beat", beat); mat.set_shader_parameter("tight", tight); mat.set_shader_parameter("ring", ring); mat.set_shader_parameter("pull", pull); mat.set_shader_parameter("last", last); mat.set_shader_parameter("shine", shine)
	var a: Array[Vector4] = []; var e := to_local(p.eye()); a.append(Vector4(e.x, e.y, e.z + .06, .125 * room))
	for h in p.hands: for i in ([9, 6] if on and h.seen else []): var f := to_local((h.shown[i] + h.shown[i + 5]) * .5); a.append(Vector4(f.x, f.y, f.z, .050 if i == 9 else .058))
	a.resize(5); mat.set_shader_parameter("push", a)
