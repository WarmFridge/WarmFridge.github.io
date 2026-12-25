class_name Surgeon
extends Node3D
## Whoever is behind the curtain of the sixth window. You only get the shadow, until something comes through the cloth.
## Look at the curtain and a hand comes up with a syringe in it, flicks it, presses until it drips, and goes. Then the shadow comes closer.

const LOOP := 12.5
var cloth: ShaderMaterial
var _clock := 0.0
var _was := 0.0
var _said := {}
var _steel: Node3D
var _drop: MeshInstance3D
var flood := 0.0                         # how much more light comes in now that the window is open
var _gone := -1.0                        # seconds since the window went up
var _at := Vector3(.47, .44, 0)          # where it comes through: metres from the top left corner of the curtain
var _corner := Vector3.ZERO              # that corner

func setup(m: ShaderMaterial, corner: Vector3) -> void:
	cloth = m; _corner = corner; cloth.set_shader_parameter("poke", Vector3(_at.x, _at.y, 0)); _steel = Node3D.new(); add_child(_steel); _steel.visible = false; _steel.basis = Basis.from_euler(Vector3(.42, -.50, 0))          # at a slant, or you would only see its end
	var s := Mat.plain(Color(.72, .73, .72), .22, .75); s.emission_enabled = true; s.emission = Color(.30, .34, .32); s.emission_energy_multiplier = .55
	var c := CylinderMesh.new(); c.bottom_radius = .0013; c.top_radius = .0002; c.height = .012; c.radial_segments = 8; var tip := Build.mesh(_steel, c, Vector3(0, 0, -.006), s); tip.rotation.x = PI / 2; Build.tube(_steel, Vector3(0, 0, -.012), Vector3(0, 0, -.080), .0013, s, 8)
	var b := SphereMesh.new(); b.radius = 1.0; b.height = 2.0; b.radial_segments = 12; b.rings = 6; var wet := Mat.plain(Color(.60, .62, .50), .05); wet.emission_enabled = true; wet.emission = Color(.22, .26, .20); _drop = Build.mesh(self, b, Vector3.ZERO, wet); _drop.visible = false

func _once(id: String, sound: String, gain: float, speed := 1.0) -> void:
	if _said.has(id): return
	_said[id] = true; Snd.play(sound, global_transform * (_corner + Vector3(.45, -.50, .05)), gain, "World", 1.4, speed)

## The window is open. The hand is gone at once, and something heavy is pushed along the sill.
func leave() -> void: _gone = 0.0

func tell(k: float, t: float) -> void:
	var dt := clampf(t - _was, 0.0, .1); _was = t
	if _gone >= 0.0: _go(dt); return
	if k < .04: _clock = 0.0; _said.clear()
	elif k > .30: _clock += dt
	if _clock > LOOP: _clock = .2; _said.clear()
	var s := _clock; var live := smoothstep(.02, .3, k); cloth.set_shader_parameter("awake", k)
	# up into the light, three flicks with a finger, a little out of the end, and away again
	var up := smoothstep(.15, 1.30, s) * (1.0 - smoothstep(4.0, 5.0, s)); var near := smoothstep(.3, 1.5, s) * (1.0 - smoothstep(3.9, 4.9, s)); var shake := 0.0
	for q in [1.70, 1.94, 2.16]: if s > q: shake += exp(-(s - q) * 13.0) * sin((s - q) * 75.0)
	var drip := 2.95; var push := .55 * smoothstep(drip, drip + .30, s) * (1.0 - smoothstep(4.8, 5.2, s))
	cloth.set_shader_parameter("hand", Vector4(.565 + .012 * sin(t * 1.1) + .004 * shake, lerpf(1.62, .185 + .006 * sin(t * 1.7), up), lerpf(1.50, 1.16, near), lerpf(4.6, 1.5, near))); cloth.set_shader_parameter("turn", .19 + .02 * sin(t * .9) + .055 * shake); cloth.set_shader_parameter("press", push); cloth.set_shader_parameter("squirt", s - drip - .06)
	# then he comes to the curtain
	var close := smoothstep(4.6, 6.4, s) * (1.0 - smoothstep(9.6, 11.2, s)); cloth.set_shader_parameter("body", Vector4(lerpf(.205, .400, close) + .010 * sin(t * .63), lerpf(.350, .340, close) + .006 * sin(t * 1.25), lerpf(1.0, 1.30, close), lerpf(.70, .88, close) * lerpf(.88, 1.0, live)))
	var out := smoothstep(6.5, 7.6, s) * (1.0 - smoothstep(9.0, 9.6, s)); cloth.set_shader_parameter("poke", Vector3(_at.x, _at.y, out)); _steel.visible = s > 7.0 and out > .3
	var tip := .066 * smoothstep(7.05, 7.75, s) * (1.0 - smoothstep(9.0, 9.5, s)); _steel.position = _corner + Vector3(_at.x, -_at.y, -.008) + _steel.basis.z * tip + Vector3(.0012 * sin(t * 2.3), .0012 * sin(t * 1.9), 0)
	var fat := smoothstep(7.8, 8.7, s); _drop.visible = fat > .02 and s < 9.4; var fall := maxf(s - 8.75, 0.0); _drop.position = _steel.position + Vector3(0, -.0030 * fat - 4.9 * fall * fall, 0) - _steel.basis.z * .001; _drop.scale = Vector3(1.0, 1.15 + .5 * smoothstep(8.55, 8.75, s) * (1.0 - smoothstep(.0, .1, fall)), 1.0) * .0034 * maxf(fat, .01)
	if s > 1.62: _once("flick", "e_flick", -9.0)
	if s > 7.74: _once("glass", "e_pin", -11.0, 1.25)

func _go(dt: float) -> void:
	_gone += dt; var s := _gone; flood = smoothstep(0.0, .4, s); _steel.visible = false; _drop.visible = false; cloth.set_shader_parameter("poke", Vector3(_at.x, _at.y, 0)); cloth.set_shader_parameter("squirt", -1.0); cloth.set_shader_parameter("hand", Vector4(.55, 1.70, 1.4, 4.0))
	# he leans in and shoves, and then there is nobody
	var lean := smoothstep(0.0, .35, s) * (1.0 - smoothstep(1.9, 2.9, s)); cloth.set_shader_parameter("body", Vector4(lerpf(.30, .41, lean), lerpf(.36, .46, lean), lerpf(1.1, 1.45, lean), .82 * (1.0 - smoothstep(2.2, 3.4, s))))
	cloth.set_shader_parameter("lift", (smoothstep(.0, .22, s) * (.85 + .15 * sin(s * 11.0))) * (1.0 - .70 * smoothstep(2.1, 2.9, s)) + .10 * smoothstep(2.75, 3.0, s) * (1.0 - smoothstep(3.5, 3.9, s)))
	cloth.set_shader_parameter("lamp", (1.0 - .93 * smoothstep(4.05, 4.12, s)) * (1.0 - .5 * smoothstep(.97, 1.0, sin(s * 9.0) * sin(s * 5.3))))
