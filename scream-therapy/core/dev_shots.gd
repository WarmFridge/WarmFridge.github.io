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
var reach: Array = []                    # --reach=sec:x:y:z:shut,...  the right hand goes from point to point in the scene, open (0), closed (1) or closed and out of sight (2)
var reach_left: Array = []               # --left=  the same for the left hand
var walk: Array = []                     # --walk=sec:x:y:z,...  the head moves about, from where it was put
var _t := 0.0
var _i := 0
var _wait := 0
var _off := [Vector3(-.038, .030, .105), Vector3(.038, .030, .105)]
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
	for s in a.get("reach", "").split(",", false): reach.append(Array(s.split(":")).map(func(q): return float(q)))
	for s in a.get("left", "").split(",", false): reach_left.append(Array(s.split(":")).map(func(q): return float(q)))
	for s in a.get("walk", "").split(",", false): walk.append(Array(s.split(":")).map(func(q): return float(q)))
	claw = a.has("claw"); grip = float(a.get("grip", "-1"))
	if a.has("fov"): p.cam.fov = float(a["fov"])    # --fov=60  closer than you would see it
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
	if film.is_empty() and _i < at.size(): get_viewport().disable_3d = _t > 2.5 and _t < at[_i] - .5 * Engine.time_scale      # nothing is drawn while nobody is looking
	if _skip > 0.0:
		Engine.time_scale = 4.0; get_viewport().disable_3d = true
		if _t > _skip - 1.0: Engine.time_scale = 1.0; _skip = 0.0; get_viewport().disable_3d = false
	if film.size() > 0: _film()
	else: p.flat_look = look[mini(_i, look.size() - 1)]
	if hand != Vector3.INF:
		for i in 2:
			var h := p.hands[i]; var s := 1.0 if i == 0 else -1.0
			var b := Basis(Vector3(-1, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, 1)).rotated(Vector3.RIGHT, -.35)
			if h.left: b = b * Basis.from_scale(Vector3(-1, 1, 1))
			h.set_meta("pose", Transform3D(b, p.eye() + Vector3(hand.x * s, hand.y, hand.z) + (Vector3(sin(_t * .7) * .03, 0, sin(_t * 7.0 + i * 2.0) * .055) if claw else Vector3.ZERO)))
			h.set_meta("curl", .62 if claw else (1.15 if _t < grip else .25)); h.set_meta("hold", _t < grip)
	if not walk.is_empty(): var w := _along(walk); p.cam.position = Vector3(w[1], w[2], w[3])
	for k in 2:
		var path: Array = reach if k == 1 else reach_left; if path.is_empty(): continue
		var w := _along(path); var h := p.hands[k]; var b := Basis(Vector3.RIGHT, Vector3.UP, Vector3.BACK).rotated(Vector3.RIGHT, .25); var to := Vector3(w[1], w[2], w[3]); if k == 0: b = b * Basis.from_scale(Vector3(-1, 1, 1))
		if h.seen: _off[k] += (to - h.grip()).limit_length(.05) * .5
		h.set_meta("pose", Transform3D(b, to + _off[k])); h.set_meta("hold", w[4] > .5); h.set_meta("curl", lerpf(.25, .95, minf(w[4], 1.0)))
		if w[4] > 1.5: h.set_meta("hold", false); h.remove_meta("pose")      # 2: closed, and out of the cameras' sight
	if _wait > 0:
		_wait -= 1
		if _wait == 0:
			get_viewport().get_texture().get_image().save_png("%s/%s_%06.1f.png" % [dir, OS.get_environment("SHOT_NAME"), at[_i]])
			_i += 1
			if _i >= at.size(): print("raw %.2f %.2f " % [p.hands[0].raw, p.hands[1].raw], "draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)); get_tree().quit()
	elif film.is_empty() and _i < at.size() and _t >= at[_i]: _wait = 2

func _along(path: Array) -> Array:
	var i := 0
	while i < path.size() - 1 and path[i + 1][0] <= _t: i += 1
	var a: Array = path[i]; if i == path.size() - 1 or _t < a[0]: return a
	var b: Array = path[i + 1]; var k := smoothstep(0.0, 1.0, (_t - a[0]) / maxf(b[0] - a[0], .01)); var o := []
	for j in a.size(): o.append(lerpf(a[j], b[j], k))
	if o.size() > 4: o[4] = a[4]
	return o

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
