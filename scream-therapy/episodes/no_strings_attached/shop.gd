class_name DollShop
extends Node3D
## Harrow's dolls, sold and mended: the room of "No Strings Attached". You look along -z at the counter. Door and window on your right, the dolls on your left, the cabinet and the bench behind you.
## The measurements are the same as in tools/build_doll_shop.py.

const ROOM := [-1.30, 1.30, -2.35, 1.55]
const TALL := 2.60
const DOOR := [-.86, -.06, 2.08]
const WINDOW := [.15, 1.25, .66, 2.10]
const BOARDS := [.28, .74, 1.34, 1.96]                    # the shelves for the dolls. The two in the middle are theirs
const TOP := .92                                          # the counter
const LAMP := Vector3(-.05, 1.86, -1.02)
const POST := Vector3(3.6, 3.35, 1.05)                    # the lamp in the street
const PHONE := Vector3(.44, TOP, -1.12)
const PENNY := Vector3(-.02, TOP, -1.10)
const STOOL := Vector3(-.35, .60, -1.86)
const SILL := .66
const SEAT := .46                                         # the bench the dummies sit on
const BENCH_Z := 1.40
const BLIND := Vector3(1.265, 2.118, .70)
const LONG := 1.42
const CAB := [-1.28, -.40, 1.13]                          # the cabinet: from, to, its front
const DOOR_W := .437

const GRAM := Vector3(.95, 0, -2.055)                     # the gramophone, under the clock

signal rung

var lamp: OmniLight3D
var under: OmniLight3D                                    # what the counter throws back up, into their faces
var below := .55
var window: OmniLight3D                                   # what comes in from the street, whichever way
var street: SpotLight3D                                   # and what draws the shadows on the blind
var door: Node3D
var sign_: Node3D
var bell: Node3D
var pendulum: Node3D
var shade: Node3D                                         # the lamp over the counter hangs from this
var cab: Array[Node3D] = []
var phone: Node3D
var ear: Node3D
var key: Node3D
var mirror: Node3D
var pull: Node3D
var toys := {}                                            # what stands in the window
var gram: Gramophone
var blind: ShaderMaterial
var mats := {}
var down := 0.0: set = _blind_to
var on := 1.0                                             # the lamp
var post := 0.0                                           # the street lamp
var day := 1.0
var swing := .004                                         # how far the lamp over the counter swings
var warm := Color(1.0, .74, .44)
var large := 1.0                                          # when everything is larger than life, the light has to go as much further
var _bulb: ShaderMaterial
var _hood: ShaderMaterial
var _far: ShaderMaterial
var _near: ShaderMaterial
var _head: MeshInstance3D
var _jar: ShaderMaterial
var _ring := 0.0
var _t := 0.0

func stuff(id: String, shaded := "", tint := Vector3.ONE) -> ShaderMaterial:
	var q := ShaderMaterial.new(); q.shader = load("res://episodes/no_strings_attached/shop.gdshader")
	for k in ["a", "n", "r"]: q.set_shader_parameter("tex_" + k, load("res://art/%s_%s.png" % [id, k]))
	if shaded != "": q.set_shader_parameter("shade", load("res://art/%s.png" % shaded))
	q.set_shader_parameter("tint", tint); return q

func setup() -> DollShop:
	var paper := stuff("shop_paper", "shop_shade"); var w: float = ROOM[1] - ROOM[0]; var d: float = ROOM[3] - ROOM[2]; var u := func(z: float) -> float: return z - ROOM[2]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in ["front", "back"]: _side(st, k, Rect2(0, 0, w, TALL), 1.2)
	_side(st, "left", Rect2(0, 0, d, TALL), 1.2); var a: float = u.call(DOOR[0]); var b: float = u.call(DOOR[1]); var e: float = u.call(WINDOW[0]); var g: float = u.call(WINDOW[1])
	for q in [Rect2(0, 0, a, TALL), Rect2(a, DOOR[2], b - a, TALL - DOOR[2]), Rect2(b, 0, e - b, TALL), Rect2(e, 0, g - e, WINDOW[2]), Rect2(e, WINDOW[3], g - e, TALL - WINDOW[3]), Rect2(g, 0, d - g, TALL)]: _side(st, "right", q, 1.2)
	_wall(st, paper); st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); _side(st, "floor", Rect2(0, 0, w, d), 1.6); _wall(st, stuff("shop_floor", "shop_shade")); st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); _side(st, "ceiling", Rect2(0, 0, w, d), .6); _wall(st, stuff("shop_tin", "shop_shade"))
	for k in ["shop_room", "shop_near", "shop_things"]: mats[k] = stuff(k)
	var all: Node3D = load("res://art/shop_room.glb").instantiate()
	for k in ["mesh", "door", "sign", "bell", "pendulum"]: _node(all, k, "shop_room")
	door = get_node("door"); sign_ = get_node("sign"); bell = get_node("bell"); pendulum = get_node("pendulum"); sign_.reparent(door); sign_.rotation.y = PI; all.free()          # to begin with you read OPEN
	all = load("res://art/shop_near.glb").instantiate(); for k in ["mesh", "cab_l", "cab_r"]: _node(all, k, "shop_near", "counter" if k == "mesh" else k)
	cab = [get_node("cab_l"), get_node("cab_r")]; all.free(); _things(); _outside(); _lights(); return self

func _things() -> void:
	var all: Node3D = load("res://art/shop_things.glb").instantiate(); for k in ["phone", "ear", "key", "mirror", "lamp", "bulb", "pull", "horse", "drum", "jar", "eyes"]: _node(all, k, "shop_things")
	all.free(); phone = get_node("phone"); ear = get_node("ear"); key = get_node("key"); mirror = get_node("mirror"); pull = get_node("pull"); shade = get_node("lamp"); var bulb := get_node("bulb"); bulb.reparent(shade); bulb.position = Vector3(0, LAMP.y - TALL + .012, 0)
	shade.position = Vector3(LAMP.x, TALL, LAMP.z); _hood = stuff("shop_things"); shade.material_override = _hood; _bulb = stuff("shop_things"); bulb.material_override = _bulb; bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	phone.transform = Transform3D(Basis(Vector3.UP, .10), PHONE); hang_up(); mirror.visible = false
	toys = {"horse": get_node("horse"), "drum": get_node("drum")}; toys.horse.transform = Transform3D(Basis(Vector3.UP, PI * .5 + .62).scaled(Vector3.ONE * .75), Vector3(1.52, SILL + .0012, 1.09)); toys.drum.transform = Transform3D(Basis(Vector3.UP, .4).scaled(Vector3.ONE * .71), Vector3(1.55, SILL + .0012, .583))
	for k in toys: (toys[k] as MeshInstance3D).layers = 1
	gram = Gramophone.new(); gram.name = "gram"; add_child(gram); gram.setup(stuff("shop_gram")); gram.position = GRAM; gram.rotation.y = -.30
	var pm := PlaneMesh.new(); pm.size = Vector2(.150, .202); var lm := StandardMaterial3D.new(); lm.albedo_texture = load("res://art/shop_list.png"); lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; lm.alpha_scissor_threshold = .5; lm.roughness = .85; lm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var paper := Build.mesh(self, pm, Vector3(.205, TOP + .0022, -.985), lm); paper.rotation.y = -.10; paper.name = "list"; paper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# jars full of eyes
	_jar = ShaderMaterial.new(); _jar.shader = load("res://episodes/no_strings_attached/jar.gdshader"); var gl := CylinderMesh.new(); gl.top_radius = .040; gl.bottom_radius = .041; gl.height = .146; gl.radial_segments = 24; gl.rings = 1; var lid := get_node("jar") as MeshInstance3D; var eyes := get_node("eyes") as MeshInstance3D; var n := 0
	for at: Vector3 in [Vector3(-.27, TOP, -1.26), Vector3(.041, .92 + .0015, -2.20), Vector3(-.765, 1.28 + .0015, -2.20)]:
		var o := Node3D.new(); add_child(o); o.position = at; o.rotation.y = n * 2.1; var x := lid.duplicate() if n else lid; var y := eyes.duplicate() if n else eyes
		for q in [x, y]:
			if q.get_parent(): q.reparent(o, false)
			else: o.add_child(q)
		x.position = Vector3.ZERO; y.position = Vector3(0, .004, 0); var c := Build.mesh(o, gl, Vector3(0, .073, 0), _jar); c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n += 1
	# the blind
	var grid := PlaneMesh.new(); grid.size = Vector2(1, 1); var gm := SurfaceTool.new(); gm.begin(Mesh.PRIMITIVE_TRIANGLES); var W := .53
	for i in 13:
		for j in 9: gm.set_normal(Vector3.LEFT); gm.set_uv(Vector2(j / 8.0, i / 12.0)); gm.add_vertex(Vector3(0, -LONG * i / 12.0, lerpf(-W, W, j / 8.0)))
	for i in 12:
		for j in 8: var q := i * 9 + j; for v: int in [q, q + 1, q + 9, q + 1, q + 10, q + 9]: gm.add_index(v)
	blind = ShaderMaterial.new(); blind.shader = load("res://episodes/no_strings_attached/blind.gdshader"); blind.set_shader_parameter("tall", LONG); var bm := Build.mesh(self, gm.commit(), BLIND, blind); bm.name = "blind"; bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; bm.layers = 1 | 4
	var bar := Build.box(self, BLIND, Vector3(.012, .024, W * 2.0 + .01), Mat.plain(Color(.17, .10, .06), .6)); bar.name = "batten"; down = 0.0

func _blind_to(v: float) -> void:
	down = clampf(v, .06, 1.0); if blind == null: return
	blind.set_shader_parameter("down", down); var y := BLIND.y - LONG * down; get_node("batten").position = Vector3(BLIND.x, y, BLIND.z); pull.position = Vector3(BLIND.x - .012, y - .010, BLIND.z)
## The receiver hangs in the fork by its thin end, with the end for your ear below.
func hang_up() -> void: ear.transform = phone.transform * Transform3D(Basis(Vector3.BACK, PI * .5), Vector3(-.0655, .1386, 0))

func _outside() -> void:
	var q := QuadMesh.new(); q.size = Vector2(19.0, 9.5); _far = ShaderMaterial.new(); _far.shader = load("res://episodes/no_strings_attached/street.gdshader"); _far.set_shader_parameter("tex", load("res://art/shop_street.png")); var m := Build.mesh(self, q, Vector3(9.8, 3.85, .4), _far); m.rotation.y = -PI * .5; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var f := PlaneMesh.new(); f.size = Vector2(8.6, 19.0); _near = _far.duplicate(); _near.set_shader_parameter("ground", 1.0); m = Build.mesh(self, f, Vector3(5.72, -.03, .4), _near); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var iron := Mat.plain(Color(.020, .024, .022), .6); var p := Node3D.new(); add_child(p); p.position = Vector3(POST.x, 0, POST.z)
	for k in [[0.0, .30, .085], [.30, .42, .060], [.42, 3.05, .036], [3.05, 3.14, .055]]: Build.tube(p, Vector3(0, k[0], 0), Vector3(0, k[1], 0), k[2], iron, 10).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.tube(p, Vector3(0, 2.86, -.22), Vector3(0, 2.86, .22), .012, iron, 8).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var hat := CylinderMesh.new(); hat.top_radius = .02; hat.bottom_radius = .17; hat.height = .13; hat.radial_segments = 6; Build.mesh(p, hat, Vector3(0, 3.62, 0), iron).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var g := CylinderMesh.new(); g.top_radius = .15; g.bottom_radius = .085; g.height = .40; g.radial_segments = 6; _head = Build.mesh(p, g, Vector3(0, 3.35, 0), Mat.glow(Color(1, .70, .36), .2)); _head.material_override = _head.material_override.duplicate(); _head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _lights() -> void:
	lamp = OmniLight3D.new(); add_child(lamp); lamp.omni_range = 5.2; lamp.omni_attenuation = 1.25; lamp.shadow_enabled = true; lamp.shadow_bias = .04; lamp.shadow_normal_bias = 1.0; lamp.light_specular = .6
	under = Build.soft_light(self, Vector3(.05, .86, -.40), Color(1, .58, .32), 0.0, 2.0)
	window = OmniLight3D.new(); add_child(window); window.position = Vector3(.98, 1.42, .70); window.omni_range = 4.6; window.omni_attenuation = 1.0; window.light_specular = .35
	street = SpotLight3D.new(); add_child(street); street.look_at_from_position(Vector3(3.9, 1.95, .86), Vector3(1.3, 1.36, .70)); street.spot_range = 5.0; street.spot_angle = 24.0                                                 # lower than the lamp hangs, so that the shadows stand on the sill
	street.spot_attenuation = .4; street.spot_angle_attenuation = .3; street.shadow_enabled = true; street.shadow_bias = .02; street.light_cull_mask = 4; street.shadow_blur = 1.6; street.light_color = Color(1, .62, .28)

func _process(dt: float) -> void:
	_t += dt; shade.rotation = Vector3(sin(_t * 1.9) * swing, 0, cos(_t * 1.63) * swing * .8); lamp.global_position = shade.global_transform * Vector3(0, LAMP.y - TALL - .03, 0); pendulum.rotation.z = sin(_t * PI) * .085
	lamp.omni_range = 5.2 * large; window.omni_range = 4.6 * large; street.spot_range = 5.0 * large
	under.omni_range = 2.0 * large; under.light_energy = below * on * large; under.visible = on > .004
	lamp.light_energy = 2.3 * on * pow(large, 1.25); lamp.light_color = warm; lamp.visible = on > .004; _bulb.set_shader_parameter("hot", 7.0 * on); _hood.set_shader_parameter("hot", 1.7 * on); _jar.set_shader_parameter("lamp", lamp.global_position); _jar.set_shader_parameter("strong", clampf(on, .06, 1.0))
	street.light_energy = 9.0 * post * pow(large, .4); street.visible = post > .004 and down > .2; var shut := lerpf(1.0, .30, smoothstep(.3, 1.0, down)); window.light_color = Color(1.0, .60, .30).lerp(Color(.95, .62, .52), clampf(day * 2.0 - post, 0.0, 1.0)); window.light_energy = (1.25 * day + .85 * post) * shut * large
	for q in [_far, _near]: q.set_shader_parameter("day", day); q.set_shader_parameter("lamp", post)
	(_head.material_override as StandardMaterial3D).albedo_color = Color(1, .70, .36) * (.10 + .15 * day + 1.6 * post)
	if _ring > 0.0: _ring = maxf(_ring - dt * .9, 0.0); bell.rotation.x = sin(_t * 31.0) * .30 * _ring * _ring

## The bell over the door.
func ring(vol := -4.0) -> void: _ring = 1.0; Snd.play("dl_bell", bell, vol, "World", 1.2); rung.emit()

func _node(all: Node3D, id: String, mat: String, as_ := "") -> void: var q: MeshInstance3D = all.find_child(id, true, false); q.get_parent().remove_child(q); q.owner = null; add_child(q); q.name = as_ if as_ != "" else id; q.material_override = mats[mat]
func _wall(st: SurfaceTool, mat: Material) -> void: st.generate_tangents(); Build.mesh(self, st.commit(), Vector3.ZERO, mat)
## One side of the room, or a piece of it, in metres from its lower left corner. The shade in the corners was worked out beforehand.
func _side(st: SurfaceTool, which: String, q: Rect2, size: float) -> void:
	var w: float = ROOM[1] - ROOM[0]; var d: float = ROOM[3] - ROOM[2]; var a := .05; var g := .10; var b := a + w + g; var o: Vector2 = {"front": Vector2(a, a), "back": Vector2(a, a + TALL + g), "floor": Vector2(a, a + 2 * TALL + 2 * g), "ceiling": Vector2(b, a), "left": Vector2(b, a + d + g), "right": Vector2(b, a + d + TALL + 2 * g)}[which]
	var c: Vector3 = {"front": Vector3(ROOM[0], 0, ROOM[2]), "back": Vector3(ROOM[0], 0, ROOM[3]), "floor": Vector3(ROOM[0], 0, ROOM[2]), "ceiling": Vector3(ROOM[0], TALL, ROOM[2]), "left": Vector3(ROOM[0], 0, ROOM[2]), "right": Vector3(ROOM[1], 0, ROOM[2])}[which]; var u := Vector3.BACK if which in ["left", "right"] else Vector3.RIGHT; var v := Vector3.BACK if which in ["floor", "ceiling"] else Vector3.UP
	var n: Vector3 = {"front": Vector3.BACK, "back": Vector3.FORWARD, "floor": Vector3.UP, "ceiling": Vector3.DOWN, "left": Vector3.RIGHT, "right": Vector3.LEFT}[which]; var up := which in ["floor", "ceiling"]
	for i in ([0, 2, 1, 0, 3, 2] if u.cross(v).dot(n) > 0.0 else [0, 1, 2, 0, 2, 3]): var l: Vector2 = q.position + q.size * [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)][i]; st.set_normal(n); st.set_uv(Vector2(l.x, l.y if up else -l.y) / size); st.set_uv2((o + l) / 10.0); st.add_vertex(c + u * l.x + v * l.y)
