extends Node3D
## The room on the other side of the window: the same chair, the same lamp, and somebody who has been in it since this morning.
## Everything in here is on a layer of its own, so that no light gets through the wall. The glass is dark until somebody over there turns on a lamp, or presses a button.

const FROM := Vector3(1.99, 0, -2.6)
const TO := Vector3(4.35, 2.70, .75)
const CHAIR := Vector3(2.95, .30, -.96)           # far enough from the window for the step of the chair to stay on that side of the wall
const ARM := .771
const ONLY := 2                                  # the layer

var man: Person
var lit := 0.0                                   # the lamp over the chair
var red := 0.0                                   # the glass that goes with the button
var wake := 0.0                                  # he heard that
var toward := Vector3(0, 1.3, 0)                 # where the noise comes from
var spill: OmniLight3D                           # what falls through the window into your room
var _lamp: OmniLight3D
var _signal: OmniLight3D
var _bulb: StandardMaterial3D
var _jewel: StandardMaterial3D
var _glass: StandardMaterial3D
var _t := 0.0
var _hold := 0.0
var _seat := Transform3D.IDENTITY
var _pulls := Vector2.ZERO

func build(mats: Callable) -> void:
	var tile: StandardMaterial3D = mats.call("clinic_tile", Color(.72, .74, .68)); var paint: StandardMaterial3D = mats.call("clinic_plaster", Color(.62, .64, .56)); var lino: StandardMaterial3D = mats.call("clinic_lino", Color(.6, .6, .6)); var top: StandardMaterial3D = mats.call("clinic_ceiling", Color(.6, .6, .6))
	for m in [tile, paint, lino, top]: m.ao_enabled = false
	var mid := (FROM + TO) * .5; var w := TO.x - FROM.x; var d := TO.z - FROM.z
	for q in [[Vector3(TO.x, 0, mid.z), d, Vector3.LEFT], [Vector3(mid.x, 0, FROM.z), w, Vector3.BACK], [Vector3(mid.x, 0, TO.z), w, Vector3.FORWARD]]:
		Build.panel(self, q[0] + Vector3(0, .52, 0), Vector2(q[1], 1.04), q[2], Vector3.UP, tile, Rect2(0, 0, q[1], 1.04)); Build.panel(self, q[0] + Vector3(0, 1.87, 0), Vector2(q[1], 1.66), q[2], Vector3.UP, paint, Rect2(0, 0, q[1] / 2, .83))
	Build.panel(self, Vector3(mid.x, 0, mid.z), Vector2(w, d), Vector3.UP, Vector3.FORWARD, lino, Rect2(0, 0, w / 1.6, d / 1.6)); Build.panel(self, Vector3(mid.x, TO.y, mid.z), Vector2(w, d), Vector3.DOWN, Vector3.FORWARD, top, Rect2(0, 0, w / 2.4, d / 2.4))
	# the chair, turned to the window
	var way := Vector3(-3.1, 0, .93).normalized(); var stood := Node3D.new(); add_child(stood); stood.transform = Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.z)), CHAIR); _seat = stood.transform; Build.model(stood, "clinic_chair", Mat.baked("clinic_chair"))
	man = Person.new(); add_child(man); man.setup("amory_head", Color(.6, .5, .44), Color(.3, .36, .4)); man.transform = _seat * Transform3D(Basis(Vector3.UP, PI), Vector3(0, -.36, .02)); man.elbow_out = .8
	for e in man._eyes: e.visible = false
	for c in man._head.get_children(): if c is MeshInstance3D: c.visible = false
	Build.model(man._head, "amory_wrap", Mat.baked("amory_wrap")); man._skin.set_shader_parameter("spatter", .35)
	var white := Color(.86, .84, .76); var gown := bare(white, Color(.62, .50, .42)); gown.set_shader_parameter("bleach", 1.0); man.gown.material_override = gown; man.dye(white, true); man.stain(.55, .7)
	var all: Node3D = load("res://art/clinic_draw.glb").instantiate(); var dm := Mat.baked("clinic_draw")
	for s: float in [-1.0, 1.0]: var q: MeshInstance3D = all.find_child("mesh", true, false).duplicate(); q.material_override = dm; stood.add_child(q); q.transform = Transform3D(Basis.from_scale(Vector3(s, 1, 1)), Vector3(.325 * s, ARM + .010, -.150))
	all.free()
	# the lamp, the red glass, the lining of the window
	var kit: Node3D = load("res://art/clinic_next.glb").instantiate(); var km := Mat.baked("clinic_next"); var get := func(id: String, at: Vector3) -> MeshInstance3D: var q: MeshInstance3D = kit.find_child(id, true, false).duplicate(); q.material_override = km; add_child(q); q.position = at; return q
	get.call("reveal", (kit.find_child("reveal", true, false) as Node3D).position); get.call("shade", Vector3(2.81, 2.06, -.82)); var sig: MeshInstance3D = get.call("signal", Vector3(TO.x, 1.72, -1.52)); sig.rotation.y = -PI * .5; kit.free()
	_bulb = Mat.glow(Color(1.0, .86, .62), 0.0); var b := SphereMesh.new(); b.radius = .036; b.height = .078; Build.mesh(self, b, Vector3(2.81, 2.08, -.82), _bulb)
	_jewel = Mat.glow(Color(1.0, .05, .02), 0.0); var j := SphereMesh.new(); j.radius = .029; j.height = .040; Build.mesh(self, j, Vector3(TO.x - .038, 1.72, -1.52), _jewel).rotation.z = PI * .5
	_lamp = Build.soft_light(self, Vector3(2.65, 1.96, -.78), Color(1.0, .84, .60), 0.0, 3.6); _signal = Build.soft_light(self, Vector3(TO.x - .9, 1.60, -1.40), Color(1.0, .06, .025), 0.0, 3.4)
	for g: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false): g.layers = ONLY; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for l: Light3D in [_lamp, _signal]: l.light_cull_mask = ONLY
	_glass = StandardMaterial3D.new(); _glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _glass.albedo_color = Color(.006, .008, .009, .97); _glass.render_priority = 2
	Build.panel(self, Vector3(1.945, 1.54, -.65), Vector2(.90, .84), Vector3.LEFT, Vector3.UP, _glass).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spill = Build.soft_light(self, Vector3(1.62, 1.52, -.65), Color(1.0, .80, .56), 0.0, 2.6); spill.light_cull_mask = 1
	_sit(0.0)

## The gown on somebody without gloves.
static func bare(cloth: Color, skin: Color) -> ShaderMaterial:
	return Person.wear(cloth, skin, false)

## Somebody presses, here or there: the red glass comes on for as long as that takes.
func press(sec: float) -> void: _hold = maxf(_hold, sec); wake = 1.0
func _sit(dt: float) -> void:
	# His wrists are strapped. When he hears something he lifts his head, and pulls.
	var tug := wake * wake; _pulls = _pulls.lerp(Vector2(sin(_t * 9.0), sin(_t * 7.3 + 1.0)) * tug, 1.0 - exp(-dt * 10.0))
	for s: float in [-1.0, 1.0]:
		var k: float = _pulls.x if s > 0.0 else _pulls.y; var at := _seat * Vector3(.325 * s - .006 * k, ARM + .029 + .006 * absf(k), -.146 + .010 * k); var g := Person.grip(global_transform * at, _seat.basis * Vector3(.10 * k, -.10 - .16 * absf(k), -1), Vector3.DOWN)
		if s < 0.0: man.hand_l = g                       # he sits the other way round
		else: man.hand_r = g
	man.curl_l = .30 + .55 * tug; man.curl_r = .30 + .55 * tug
	var lap := _seat * Vector3(.10 + .03 * sin(_t * .5), .55, -.62); man.look = global_transform * lap.lerp(toward + Vector3(.05 * sin(_t * 1.1), .10 * sin(_t * .8), 0), smoothstep(0.0, .4, wake)); man.lean = lerpf(man.lean, .16 - .20 * smoothstep(0.0, .4, wake), 1.0 - exp(-dt * 8.0))

func _process(dt: float) -> void:
	_t += dt; _hold -= dt; red = lerpf(red, 1.0 if _hold > 0.0 else 0.0, 1.0 - exp(-dt * (26.0 if _hold > 0.0 else 9.0))); wake = maxf(wake - dt * .28, 0.0) if lit < .05 else maxf(wake - dt * .28, .62); _sit(dt)
	var f := lit * (1.0 - .10 * maxf(sin(_t * 31.0) * sin(_t * 7.1) - .55, 0.0) * 4.0); _lamp.light_energy = 1.55 * f; _bulb.emission_energy_multiplier = 3.0 * f; _bulb.albedo_color = Color(.30, .28, .24).lerp(Color.WHITE, f); _signal.light_energy = 1.5 * red; _jewel.emission_energy_multiplier = 4.0 * red; _jewel.albedo_color = Color(.12, .01, .008).lerp(Color(1, .1, .05), red)
	_glass.albedo_color.a = lerpf(lerpf(.97, .52, red), .10, smoothstep(0.0, .35, f)); spill.light_energy = .55 * f + .10 * red; spill.light_color = Color(1.0, .80, .56).lerp(Color(1.0, .12, .05), red / maxf(red + f * 3.0, .01))
	_lamp.visible = f > .002; _signal.visible = red > .004; spill.visible = spill.light_energy > .003
