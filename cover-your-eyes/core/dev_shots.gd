extends Node
## Or a film: --film=sec:pitch:yaw,...  smooth camera moves, quits after the last one. Use with Godot's --write-movie.
## Developer tool: plays an episode without a headset and saves pictures at given seconds.
## --shots=<folder> --at=2,8.5 --speed=4  --look=pitch:yaw,...  (degrees, one per time or one for all)  --hands=x:y:z (from the eyes)

var p: Player
var dir := ""
var at: Array[float] = []
var look: Array[Vector2] = []
var hand := Vector3.INF
var hold := .6                            # --hold  how long each press lasts
var grip := -1.0                          # --grip=sec  the hands stay closed until then
var claw := false                        # --claw  the hands scratch back and forth
var _t := 0.0
var _i := 0
var _wait := 0
var _skip := 0.0
var film: Array[Vector3] = []
var spy: Camera3D                       # --cam=x:y:z:tx:ty:tz:fov  look from anywhere instead of from your eyes

func setup(player: Player, a: Dictionary) -> void:
	if a.has("log"): Snd.trace = self
	p = player; dir = a.get("shots", "")
	if a.has("film"):
		for s in a["film"].split(","):
			var v: PackedStringArray = s.split(":"); film.append(Vector3(float(v[0]), float(v[1]), float(v[2])))
	if a.has("shots"):
		for s in a.get("at", "1").split(","): at.append(float(s))
	for s in a.get("look", "0:0").split(","):
		var v: PackedStringArray = s.split(":"); look.append(Vector2(float(v[1]), float(v[0])) * PI / 180.0)
	if a.has("hands"):
		var v: PackedStringArray = a["hands"].split(":"); hand = Vector3(float(v[0]), float(v[1]), float(v[2]))
	claw = a.has("claw"); grip = float(a.get("grip", "-1"))
	if a.has("cam"):
		var v: PackedStringArray = a["cam"].split(":"); spy = Camera3D.new(); add_child(spy); spy.near = .01; spy.fov = float(v[6])
		spy.look_at_from_position(Vector3(float(v[0]), float(v[1]), float(v[2])), Vector3(float(v[3]), float(v[4]), float(v[5])), Vector3.FORWARD if a.has("up") else Vector3.UP); spy.make_current()
	Engine.time_scale = float(a.get("speed", "1"))
	process_priority = -10
	_skip = float(a.get("skipto", "0"))     # run fast up to this second
	hold = float(a.get("hold", ".6"))
	if a.has("press"):                      # taps the space bar at these seconds
		for t in a["press"].split(","): get_tree().create_timer(float(t)).timeout.connect(_tap)

func _process(dt: float) -> void:
	_t += dt
	if _skip > 0.0:
		Engine.time_scale = 4.0
		if _t > _skip - 1.0: Engine.time_scale = 1.0; _skip = 0.0
	if film.size() > 0: _film()
	else: p.flat_look = look[mini(_i, look.size() - 1)]
	if hand != Vector3.INF:
		for i in 2:
			var h := p.hands[i]; var s := 1.0 if i == 0 else -1.0
			var b := Basis(Vector3(-1, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, 1)).rotated(Vector3.RIGHT, -.35)
			if h.left: b = b * Basis.from_scale(Vector3(-1, 1, 1))
			h.set_meta("pose", Transform3D(b, p.eye() + Vector3(hand.x * s, hand.y, hand.z) + (Vector3(sin(_t * .7) * .03, 0, sin(_t * 7.0 + i * 2.0) * .055) if claw else Vector3.ZERO)))
			h.set_meta("curl", .62 if claw else (1.15 if _t < grip else .25)); h.set_meta("hold", _t < grip)
	if _wait > 0:
		_wait -= 1
		if _wait == 0:
			get_viewport().get_texture().get_image().save_png("%s/%s_%06.1f.png" % [dir, OS.get_environment("SHOT_NAME"), at[_i]])
			_i += 1
			if _i >= at.size(): print("raw %.2f %.2f " % [p.hands[0].raw, p.hands[1].raw], "draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)); get_tree().quit()
	elif film.is_empty() and _i < at.size() and _t >= at[_i]: _wait = 2

func _film() -> void:
	var n := film.size()
	if _t > film[n - 1].x: get_tree().quit(); return
	var i := 0
	while i < n - 2 and film[i + 1].x < _t: i += 1
	var k := smoothstep(0.0, 1.0, clampf((_t - film[i].x) / maxf(film[i + 1].x - film[i].x, .01), 0.0, 1.0))
	var v := film[i].lerp(film[i + 1], k)
	# nobody holds their head perfectly still
	p.flat_look = Vector2(v.z + sin(_t * .9) * .6 + sin(_t * 2.3) * .2, v.y + sin(_t * 1.1 + 1.0) * .5 + sin(_t * 2.9) * .15) * PI / 180.0

func _tap() -> void:
	for down in [true, false]:
		var e := InputEventKey.new(); e.keycode = KEY_SPACE; e.pressed = down; Input.parse_input_event(e)
		await get_tree().create_timer(hold).timeout
