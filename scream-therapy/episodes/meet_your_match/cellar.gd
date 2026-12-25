class_name Cellar
extends Node3D
## The basement: the flat walls out of cellar.json (tools/build_dark_cellar.py), everything that stands in it, and the door at the top of the stairs.

const FOOT := 1.45
const GO := .235
const RISE := 2.34 / 11.0
const UP := 2.34
const BENCH := .92
const LAMP := Vector3(.16, 1.795, .20)
const STUFF := {"brick": "cellar_brick", "paper": "bedpaper", "boards": "planks", "flags": "cellar_flags"}

var chair: Node3D
var bulb_mat: StandardMaterial3D
var door: Node3D

## mats(id, shade, tint) makes the material of a baked surface.
func setup(mats: Callable) -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://episodes/meet_your_match/cellar.json")); var span: float = d.span; var by := {}
	for w: Array in d.walls: by.get_or_add(w[0], []).append(w)
	for k: String in by:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for w: Array in by[k]:
			var o := _v(w[2]); var u := _v(w[3]); var v := _v(w[4]); var n := _v(w[7]); var flip := u.cross(v).dot(n) > 0.0; var flat := absf(n.y) > .5; var c := []
			for q in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: c.append([o + u * w[5] * q.x + v * w[6] * q.y, Vector2(w[5] * q.x, w[6] * q.y)])
			for i in ([0, 2, 1, 0, 3, 2] if flip else [0, 1, 2, 0, 2, 3]):
				var at: Vector3 = c[i][0]; var l: Vector2 = c[i][1]; var uv := Vector2(at.dot(u.abs()), at.z if flat else -at.y); st.set_normal(n); st.set_uv(uv / float(w[1])); st.set_uv2((Vector2(w[8], w[9]) + l) / span); st.add_vertex(at)
		st.generate_tangents(); var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = mats.call(STUFF[k], "dark_dim", {"brick": Vector3(.95, .92, .86), "boards": Vector3(.80, .78, .76), "paper": Vector3(.92, .90, .86), "flags": Vector3.ONE}[k]); add_child(m)
	var all: Node3D = load("res://art/dark_cellar.glb").instantiate(); var mat: Material = mats.call("dark_cellar", "", Vector3.ONE)
	for k in ["mesh", "chair", "bulb", "jars", "paint"]:
		var n: MeshInstance3D = all.find_child(k, true, false); n.get_parent().remove_child(n); n.owner = null; add_child(n); n.material_override = mat
		if k == "chair": chair = n
		if k == "jars": _jars = n
		if k == "paint": _paint = n
		if k == "bulb": n.transform = Transform3D(Basis.IDENTITY, LAMP); bulb_mat = StandardMaterial3D.new(); bulb_mat.albedo_color = Color(.55, .53, .47); bulb_mat.roughness = .2; bulb_mat.emission_enabled = true; bulb_mat.emission = Color(1.0, .78, .48); bulb_mat.emission_energy_multiplier = 0.0; n.material_override = bulb_mat; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	all.free(); all = load("res://art/dark_wreck.glb").instantiate(); mat = mats.call("dark_wreck", "", Vector3.ONE)
	for k in ["smash", "wreck", "tin"]: var n: MeshInstance3D = all.find_child(k, true, false); n.get_parent().remove_child(n); n.owner = null; add_child(n); n.material_override = mat; n.visible = false; _lies[k] = n
	all.free(); all = load("res://art/dark_room.glb").instantiate(); door = all.find_child("door", true, false); door.get_parent().remove_child(door); door.owner = null; add_child(door); (door as MeshInstance3D).material_override = mats.call("dark_room", "", Vector3.ONE); all.free()
	door.transform = Transform3D(Basis(Vector3.UP, -PI * .5), Vector3(4.722, UP, .236)); put_chair(Vector3(-1.62, 0, -1.60), .4)

# ---- what gets knocked over
var _jars: MeshInstance3D
var _paint: MeshInstance3D
var _lies := {}
const ROLL_FROM := Vector3(-.98, .057, -.74)
const ROLL_TO := Vector3(-.36, .057, -.02)
var _rolled := -1.0                      # how far the tin still has to go, -1 when it is not there
var _rolls: Snd.Voice
var _slows := false
func jars_fall() -> void: _jars.visible = false; _lies.smash.visible = true
func shelf_falls() -> void: _paint.visible = false; _lies.wreck.visible = true; _lies.tin.visible = false
## Somebody has set a tin rolling. You hear it in the dark, and when there is a light it comes out of it, slower and slower, up to your foot.
func tin_goes() -> void: _rolled = 1.0; _slows = false; _lies.tin.visible = true; _rolls = Snd.play("tin_roll_loop", _lies.tin, 0.0, "World", 1.0); _tin()
func tin_comes() -> void:
	if _rolled < 0.0: tin_goes()
	_slows = true
func _tin() -> void:
	var way := ROLL_TO - ROLL_FROM; var gone := way.length() * (1.0 - _rolled); var ax := way.normalized().cross(Vector3.UP); _lies.tin.transform = Transform3D(Basis(ax, -gone / .056) * Basis(Vector3.UP, atan2(ax.x, ax.z)), ROLL_FROM.lerp(ROLL_TO, 1.0 - _rolled))
func _process(dt: float) -> void:
	if _rolled < 0.0: return
	_rolled -= dt * (.02 if not _slows else (.085 + .62 * _rolled) * smoothstep(0.0, .06, _rolled + .02)); _tin()
	if _rolls: _rolls.gain = -14.0 * (1.0 - clampf(_rolled * 1.6 + .1, 0.0, 1.0)); _rolls.player.pitch_scale = .72 + .45 * _rolled
	if _rolled <= .012: _rolled = -1.0; Snd.fade(_rolls, -50.0, .12, true); _rolls = null; Snd.play("tin_stops", _lies.tin, -8.0, "World", .8, 1.2)
func put_chair(at: Vector3, yaw: float) -> void: chair.transform = Transform3D(Basis(Vector3.UP, yaw), at)
func _v(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
## Where a foot goes on step i, counted from the bottom.
static func step_at(i: int) -> Vector3: return Vector3(FOOT + (i - .5) * GO, i * RISE, -.12)

## Where you can go down there, and the wall and the bench you cannot go through.
static func solid() -> Solid:
	var s := Solid.new(); s.rooms = [AABB(Vector3(-3.0, 0, -.62), Vector3(6.9, 1.96, 2.92)), AABB(Vector3(-3.0, 0, -3.4), Vector3(2.73, 1.96, 3.5)), AABB(Vector3(-3.0, 0, -3.4), Vector3(4.4, 1.96, 2.55)), AABB(Vector3(2.30, 1.5, -.62), Vector3(2.45, 3.2, .96))]
	s.block(Vector3(-.24, .86, -.62), Vector3(1.10, .92, -.24)); s.block(Vector3(-.21, 1.13, -.62), Vector3(.41, 1.59, -.594)); s.block(Vector3(.15, 1.215, -.62), Vector3(.35, 1.525, -.506)); return s
