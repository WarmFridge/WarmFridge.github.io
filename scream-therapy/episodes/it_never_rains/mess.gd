class_name Mess
extends Node3D
## Breakfast. The bowl walks, goes over, and what was in it runs over the table, over the edge of it, and into the carpet at your feet. The coffee goes its own way.
## Everything here is in the space of the living room: see StormHouse.DEN.

const TOP := .4215
const EDGE := -.730                      # the side of the table that is towards you
const LIP := [[.034, .0], [.056, .010], [.070, .032], [.078, .064]]          # half of the bowl, cut through: how far out, how high
const RINGS := 26
const DROPS := 12
var house: StormHouse
var bowl: Node3D
var milk: Node3D
var tilt := 0.0
var _at := Vector3.ZERO                  # where the bowl stands
var _top: ShaderMaterial
var _front: ShaderMaterial
var _down: ShaderMaterial
var _film: MeshInstance3D                # what sticks to the inside of the bowl
var _wool: ShaderMaterial
var _brown: ShaderMaterial
var _brown_on: MeshInstance3D
var _t := -1.0                           # since it went over
var _rings: MultiMesh
var _ring := []                          # each of them: where from, where to, when, over the edge or not
var _drops: MultiMesh
var _drop := []
var _wait := 0.0
var _landed := 0.0
var _coffee := -1.0
var _shown: Array[Node3D] = []

func setup(h: StormHouse) -> void:
	house = h; bowl = h.parts.bowl; milk = h.parts.milk; _at = bowl.position; var r := RandomNumberGenerator.new(); r.seed = 5
	_top = _sheet(Vector3(-.36, TOP + .0009, -1.12), Vector3(.75, 0, 0), Vector3(0, 0, .3905), 0, [[.060, -.850, .070, .0], [.078, -.790, .066, .10], [.052, -.725, .052, .20], [.150, -.812, .054, .26], [-.012, -.805, .050, .30], [.200, -.748, .044, .46], [-.066, -.770, .042, .55], [.135, -.905, .044, .34], [-.020, -.905, .038, .50], [.236, -.806, .034, .82], [.110, -.728, .046, .30], [-.006, -.738, .040, .36]]); _top.set_shader_parameter("from", Vector2(.060, -.885))
	_front = _sheet(Vector3(-.12, TOP + .0026, EDGE + .0016), Vector3(.40, 0, 0), Vector3(0, -.060, 0), 1, [[.050, .029, .0066, .60], [.114, .036, .0058, .72], [.022, .022, .0046, 1.05], [.158, .027, .0050, 1.02], [.079, .019, .0040, .80]])
	_down = _sheet(Vector3(-.12, TOP - .010, EDGE + .002), Vector3(.40, 0, 0), Vector3(0, -.42, 0), 3, [[.050, 1.9, .0042, .66], [.112, 1.5, .0036, .80], [.022, .8, .0026, 1.10], [.158, .55, .0022, 1.20], [.074, .9, .0030, .74]])
	_wool = _sheet(Vector3(-.22, .0035, -.755), Vector3(.62, 0, 0), Vector3(0, 0, .33), 2, [[.060, -.660, .070, .0], [.120, -.640, .060, .10], [.010, -.675, .050, .25], [.165, -.670, .045, .35], [.085, -.600, .045, .50], [-.040, -.650, .036, .60]])
	_brown = _sheet(Vector3(-.25, .0036, -.20), Vector3(.5, 0, 0), Vector3(0, 0, .40), 2, [[.0, .0, .062, .0], [.050, .030, .044, .12], [-.036, .040, .040, .22], [.082, -.010, .030, .35], [.020, .078, .030, .45]]); _brown.set_shader_parameter("color", Color(.10, .045, .018)); _wool.set_shader_parameter("color", Color(.60, .56, .48)); _brown_on = _shown[4]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var cut := [[.001, .0104], [.029, .0104], [.0530, .0235], [.0628, .0405], [.0660, .0470]]
	for i in 30: for j in range(1, 4): for q in [[0, 0], [1, 1], [0, 1], [0, 0], [1, 0], [1, 1]]: var a: float = TAU * (i + q[0]) / 30.0; var c: Array = cut[j + q[1]]; var deep: float = float(j + q[1]) / 4.0; var lit := clampf(.52 + .44 * sin(a) * deep, 0.0, 1.0); var wet := smoothstep(-.10, .55, sin(a) * (.35 + .65 * deep) + .10 * sin(a * 7.0 + 2.0 * deep) + .06 * sin(a * 13.0)); st.set_color(Color(lit * .97, lit, lit * .99, wet)); st.set_smooth_group(0); st.add_vertex(Vector3(cos(a) * c[0], c[1] + (.0045 * sin(a * 5.0 + 1.0) + .0025 * sin(a * 11.0) if j + q[1] == 4 else 0.0), sin(a) * c[0]))
	st.generate_normals(); _film = Build.mesh(bowl, st.commit(), Vector3.ZERO, _white()); _film.visible = false; _film.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var fm := _film.material_override as StandardMaterial3D; fm.cull_mode = BaseMaterial3D.CULL_DISABLED; fm.vertex_color_use_as_albedo = true; fm.roughness = .28; fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; fm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS          # it has run to the side that lies lowest: above that you see the china again
	# lying on its side it is lit from below, as hollow things are, and a few of them have stuck to it
	for q in [[.4, .058, .031], [1.25, .062, .037], [1.95, .050, .021], [2.6, .061, .036]]: var a: float = q[0]; var out := Vector3(cos(a), 0, sin(a)); var g := Build.mesh(_film, house.parts.ring.mesh, out * float(q[1]) * .955 + Vector3(0, float(q[2]) + .003, 0), house.parts.bowl.material_override); g.basis = Basis(Vector3.UP.cross(out).normalized(), -.95) * Basis(Vector3.UP, a * 3.0); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rings = _many(house.parts.ring.mesh, RINGS, house.parts.bowl.material_override); _drops = _many(_bead(), DROPS + 8, _white())
	for i in RINGS:
		var over := i % 5 == 0; var a := r.randf() * TAU; var s := Vector3(.060 + cos(a) * .040 * sqrt(r.randf()), TOP + .030, -.930 + sin(a) * .030); var q: Array = [[.060, -.850, .058], [.078, -.790, .055], [.150, -.812, .042], [-.012, -.805, .038], [.200, -.755, .030], [.052, -.752, .018], [.135, -.900, .030]][i % 7]; a = r.randf() * TAU; var d := sqrt(r.randf()) * float(q[2])
		_ring.append({"a": s, "b": Vector3(r.randf_range(-.01, .14), TOP + .004, EDGE - .002) if over else Vector3(q[0] + cos(a) * d, TOP + .0045, minf(q[1] + sin(a) * d, -.748)), "t": r.randf_range(.02, .55) + (.12 if over else 0.0), "over": over, "v": Vector3(r.randf_range(-.12, .16), r.randf_range(-.05, .15), r.randf_range(.18, .42)), "turn": r.randf() * TAU, "lean": Vector3(r.randf() - .5, 0, r.randf() - .5) * .5, "low": r.randf_range(.0055, .0065)})
	for i in DROPS + 8: _drop.append({"on": false}); _hide(_drops, i)
	for i in RINGS: _hide(_rings, i)

func _sheet(o: Vector3, u: Vector3, v: Vector3, kind: int, blobs: Array) -> ShaderMaterial:
	# what falls leaves the edge with a little speed, so it falls in a curve
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var up := kind == 1 or kind == 3; var rows := 9 if kind == 3 else 1
	for r in rows: for q in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]: var k := pow((r + q.y) / rows, 1.6); st.set_normal(Vector3(0, 0, 1) if up else Vector3.UP); st.add_vertex(u * q.x + v * k + (Vector3(o.x, 0, .20 * sqrt(.42 * k / 4.9) if kind == 3 else 0.0) if up else o))
	var m := ShaderMaterial.new(); m.shader = load("res://episodes/it_never_rains/mess.gdshader"); var all := PackedVector4Array(); for b in blobs: all.append(Vector4(b[0], b[1], b[2], b[3]))
	while all.size() < 12: all.append(Vector4.ZERO)
	m.set_shader_parameter("kind", kind); m.set_shader_parameter("blobs", all); m.set_shader_parameter("sea", load("res://art/sea.png")); m.set_shader_parameter("t", -9.0); var g := Build.mesh(self, st.commit(), Vector3(0, o.y, o.z) if up else Vector3.ZERO, m); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.visible = false; g.sorting_offset = 1.0; _shown.append(g); return m
func _many(mesh: Mesh, n: int, mat: Material) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = n; var g := MultiMeshInstance3D.new(); g.multimesh = mm; g.material_override = mat; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.custom_aabb = AABB(Vector3(-1, 0, -1.3), Vector3(2, 1, 1.4)); add_child(g); return mm
func _hide(mm: MultiMesh, i: int) -> void: mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * .0001), Vector3(0, -3, 0)))
func _bead() -> Mesh: var s := SphereMesh.new(); s.radius = .0046; s.height = .0092; s.radial_segments = 8; s.rings = 5; return s
func _white() -> Material: var m := StandardMaterial3D.new(); m.albedo_color = Color(.93, .92, .88); m.roughness = .12; return m

## The bowl, tipped this far towards you. It rolls over its foot and its side until it lies on its rim, and the milk stays level until it is out.
func lean(a: float) -> void:
	tilt = a; var c := cos(a); var s := sin(a); var low := INF; var on := 0.0
	for q in LIP: var y: float = q[1] * c - q[0] * s; if y < low: low = y; on = q[0] * c + q[1] * s
	var o := _at + Vector3(0, -low, .034 - on + .040 * s); bowl.transform = Transform3D(Basis(Vector3(1, 0, 0), a), o); if not milk.visible: return
	# how high it can still stand in there, and from where to where
	var top := minf(.047, .064 * c - .078 * s - low - .002); var near := .064 + .010 * s; var far := -.066
	for i in range(1, LIP.size()): var y0: float = LIP[i - 1][0] * s + LIP[i - 1][1] * c - low; var y1: float = LIP[i][0] * s + LIP[i][1] * c - low; if top >= y0 and top <= y1: var k := (top - y0) / maxf(y1 - y0, 1e-4); far = -lerpf(LIP[i - 1][0], LIP[i][0], k) * c + lerpf(LIP[i - 1][1], LIP[i][1], k) * s; break
	if a > .15: near = .078 * c + .064 * s - .006
	var half := (near - far) * .5; if top < .006 or half < .012: milk.visible = false; return
	milk.transform = Transform3D(Basis().scaled(Vector3(clampf(half / .068, .3, 1.0) * clampf(top / .047, .45, 1.0), 1, half / .067)), Vector3(o.x, TOP + top - .0005, o.z + (near + far) * .5))

## It goes over. `slide` seconds of walking first.
func spill() -> void:
	_t = 0.0; for i in 4: _shown[i].visible = true
	_film.visible = true; _top.set_shader_parameter("t", 0.0); _front.set_shader_parameter("t", 0.0); _down.set_shader_parameter("t", 0.0); _wool.set_shader_parameter("t", 0.0)
## What shines in it: the window, and the picture of the television.
func shine(pane: Color, glow: Color) -> void: _top.set_shader_parameter("pane", Vector3(pane.r, pane.g, pane.b)); _top.set_shader_parameter("glow", Vector3(glow.r, glow.g, glow.b))
func shove(to: Vector3) -> void: _at = to; lean(tilt)
## The coffee is on the carpet now, here.
func coffee(at: Vector3) -> void: _brown_on.position = Vector3(at.x, 0, at.z); _brown_on.visible = true; _coffee = 0.0
## A few drops of it fly on the way down.
func flick(at: Vector3, v: Vector3) -> void: for i in 8: var r := Vector3(randf() - .5, randf() - .3, randf() - .5); _drop[DROPS + i] = {"on": true, "p": at + r * .03, "v": v + r * .9, "brown": true}

signal pat(at: Vector3, hard: float)
func update(dt: float) -> void:
	if _coffee >= 0.0 and _coffee < 1.0: _coffee = minf(_coffee + dt * .55, 1.0); _brown.set_shader_parameter("t", _coffee)
	_fall(dt); if _t < 0.0: return
	_t += dt; _top.set_shader_parameter("t", _t); _front.set_shader_parameter("t", _t); _down.set_shader_parameter("t", _t); _shown[2].visible = _t < 3.6;
	if _t > .95 and _t < 2.6: _landed = minf(_landed + dt * .36, 1.0)
	_wool.set_shader_parameter("t", _landed)
	if _t < 6.0:
		for i in RINGS:
			var q: Dictionary = _ring[i]; var u: float = _t - q.t; if u < 0.0: continue
			var k := clampf(u / 1.5, 0.0, 1.0); k = 1.0 - pow(1.0 - k, 3.0); var a: Vector3 = q.a; var b: Vector3 = q.b; var at := a.lerp(b, k); at.y = lerpf(a.y, b.y, minf(u * 5.0, 1.0)) + .003 * sin(minf(u * 6.0, PI)); var turn: float = q.turn + 2.6 * k; var e: Vector3 = q.lean * (1.0 - k)
			if q.over:
				var go := u - .62; if go > 0.0: var v: Vector3 = q.v; at = b + v * go - Vector3(0, 4.9 * go * go, 0); e = Vector3(go * 9.0, 0, go * 5.0); turn += go * 6.0; if at.y < q.low: var hit := (v.y + sqrt(v.y * v.y + 19.6 * (b.y - q.low))) / 9.8; at = b + v * hit; at += Vector3(v.x, 0, v.z) * .06 * (1.0 - exp(-(go - hit) * 9.0)); at.y = q.low + .018 * maxf(sin(minf((go - hit) * 22.0, PI)), 0.0); e = Vector3.ZERO
			_rings.set_instance_transform(i, Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3(1, 0, 0), e.x) * Basis(Vector3(0, 0, 1), e.z), at))
	# first it pours, then it drips, and then it only drips now and again
	if _t > .85:
		_wait -= dt
		if _wait <= 0.0:
			_wait = .16 if _t < 2.4 else .22 if _t < 4.5 else .55 + .3 * randf() if _t < 11.0 else 1.3 + 1.4 * randf()
			var x: Vector2 = [Vector2(.050, .026), Vector2(.112, .030), Vector2(.022, .028), Vector2(.158, .024)][randi() % (2 if _t < 2.4 else 4)]; var down := x.y
			for i in DROPS: if not _drop[i].on: _drop[i] = {"on": true, "p": Vector3(x.x + randf_range(-.003, .003), TOP - down - .006, EDGE + .004), "v": Vector3(randf_range(-.03, .03), 0, randf_range(.02, .28) * maxf(1.0 - _t / 4.0, .15)), "brown": false}; break
func _fall(dt: float) -> void:
	for i in _drop.size():
		var q: Dictionary = _drop[i]; if not q.on: continue
		q.v.y -= 9.8 * dt; q.p += q.v * dt; var l: float = (q.v as Vector3).length(); var d: Vector3 = q.v / maxf(l, .01); var side := d.cross(Vector3(1, 0, 0)).normalized(); var long := 1.0 + minf(l * .22, 1.0)
		if q.p.y < .004:
			q.on = false; _hide(_drops, i); if not q.brown: _landed = minf(_landed + (.030 if _landed < .7 else .006), 1.0)
			pat.emit(q.p, l); continue
		_drops.set_instance_transform(i, Transform3D(Basis(side.cross(d), d * long, side).scaled(Vector3.ONE * (.7 if q.brown else 1.0)), q.p))
