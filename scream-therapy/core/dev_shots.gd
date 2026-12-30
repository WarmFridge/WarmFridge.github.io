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
var backs := false                       # --backs  you see the backs of them, not the palms
var mix := false                         # --mix  with --log: every sound that can be heard, and how loud, five times a second
var claw := false                        # --claw  the hands scratch back and forth
var reach: Array = []                    # --reach=sec:x:y:z:shut,...  the right hand goes from point to point in the scene, open (0), closed (1) or closed and out of sight (2)
var reach_left: Array = []               # --left=  the same for the left hand
var walk: Array = []                     # --walk=sec:x:y:z,...  the head moves about, from where it was put
var _t := 0.0
var studio := false                      # pictures of the very first screen: time begins at once
var _i := 0
var _wait := 0
var _off := [Vector3(-.038, .030, .105), Vector3(.038, .030, .105)]
var _skip := 0.0
var film: Array[Vector3] = []
var spikes := 0.0
var _last_us := 0
var needs := false                       # --needs  prints every file the scene is made of, for tools/build_needs.py
var opening := -1                         # --open=number  opens that window as soon as the menu is there, and counts the seconds from then
var rub := false                         # --rub  head and hands keep running into the walls, and it reports how far any of them ever got in
var rest: Array = []                     # --rest=every:long  the headset's menu opens that often, for that long. Nothing may happen between REST and BACK
var cover := -1.0                        # --cover=sec  both hands go up over the eyes at that second, and the cameras lose them on the way
var clip := ""                           # --clip=file --clips=2,8.5  writes the whole scene to file_<second>.bin at those seconds, for tools/clip_check.py. Needs no screen
var clips: Array[float] = []
var _deep := {"hand": 0.0, "head": 0.0, "jump": 0.0}
var _goals := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _were := [Vector3.ZERO, Vector3.ZERO]
var spy: Camera3D                       # --cam=x:y:z:tx:ty:tz:fov  look from anywhere instead of from your eyes

func setup(player: Player, a: Dictionary) -> void:
	if a.has("log"): Snd.trace = self
	mix = a.has("mix")
	if a.has("fetch"): Needs.fetch(get_parent()._folder(int(a.get("episode", "0"))))      # --fetch  the way it goes when you come from the menu
	Warm.skip = a.has("cold")                 # --cold  straight into the scene, nothing got ready first
	p = player; dir = a.get("shots", "")
	if a.has("film"):
		for s in a["film"].split(","):
			var v: PackedStringArray = s.split(":"); film.append(Vector3(float(v[0]), float(v[1]), float(v[2])))
	if a.has("shots"):
		for s in a.get("at", "1").split(","): at.append(float(s))
	for s in a.get("look", "0:0").split(","):
		var v: PackedStringArray = s.split(":"); look.append(Vector2(float(v[1]), float(v[0])) * PI / 180.0)
	backs = a.has("backs")
	if a.has("hands"):
		var v: PackedStringArray = a["hands"].split(":"); hand = Vector3(float(v[0]), float(v[1]), float(v[2]))
	for s in a.get("reach", "").split(",", false): reach.append(Array(s.split(":")).map(func(q): return float(q)))
	for s in a.get("left", "").split(",", false): reach_left.append(Array(s.split(":")).map(func(q): return float(q)))
	for s in a.get("walk", "").split(",", false): walk.append(Array(s.split(":")).map(func(q): return float(q)))
	clip = a.get("clip", ""); for s in a.get("clips", "").split(",", false): clips.append(float(s))
	studio = a.has("studio"); claw = a.has("claw"); needs = a.has("needs"); grip = float(a.get("grip", "-1"))
	if a.has("eye"): p.cam.h_offset = float(a["eye"])    # --eye=.032  what the right eye sees, not what is halfway between the two
	if a.has("fov"): p.cam.fov = float(a["fov"])    # --fov=60  closer than you would see it
	if a.has("cam"):
		cams = a["cam"].split(","); spy = Camera3D.new(); add_child(spy); spy.near = .01; _spy(Vector3.FORWARD if a.has("up") else Vector3.UP)      # several: one for each picture
	Engine.time_scale = float(a.get("speed", "1"))
	process_priority = -10
	spikes = float(a.get("spikes", "0")) * 1000.0      # --spikes=ms  prints every frame that took longer than this (use it without a screen, or drawing is all you measure)
	_skip = float(a.get("skipto", "0"))     # run fast up to this second
	hold = float(a.get("hold", ".6")); opening = int(a.get("open", "-1")); if opening >= 0 or a.has("signed"): Consent.done = true
	if a.has("rest"): rest = Array(a["rest"].split(":")).map(func(q): return float(q)); rest.append(rest[0])
	rub = a.has("rub"); cover = float(a.get("cover", "-1"))
	if cover >= 0.0: p.wants_out.connect(func(): print("OUT %.2f after %.2f s, episode %s" % [_t, _t - cover, "running" if get_parent().episode else "none"]))
	if a.has("press"):                      # taps the space bar at these seconds
		for t in a["press"].split(","): get_tree().create_timer(float(t)).timeout.connect(_tap)

func _process(dt: float) -> void:
	_t += dt
	var scene: Node = get_parent().episode if get_parent().episode else get_parent().room
	if get_parent().episode == null and get_parent().loading._on and not studio: _t = 0.0; RenderingServer.render_loop_enabled = at.is_empty() or not film.is_empty(); return          # in the menu, time begins when the room does
	if needs and scene and _t > 1.0: needs = false; for f in Needs.of(scene): print("NEEDS ", f)
	if opening >= 0:
		var r: WindowRoom = get_parent().room; p.flat_look = look[0]
		if r == null or r._t < 1.5: _t = 0.0; return
		r._looking = opening; r._held = true; r._lift = 3.0; opening = -1; _t = 0.0
	if spikes > 0.0:
		var now := Time.get_ticks_usec(); if _last_us > 0 and now - _last_us > spikes: print("SPIKE %.2f %.1f ms" % [_t, (now - _last_us) / 1000.0])
		_last_us = Time.get_ticks_usec()
	if film.is_empty() and _i < at.size(): get_viewport().disable_3d = _t > (.3 if Warm.skip else 2.5) and _t < at[_i] - (.18 if Warm.skip else .5) * Engine.time_scale; RenderingServer.render_loop_enabled = not get_viewport().disable_3d      # nothing is drawn while nobody is looking
	if _skip > 0.0:
		Engine.time_scale = 4.0; get_viewport().disable_3d = true
		if _t > _skip - 1.0: Engine.time_scale = 1.0; _skip = 0.0; get_viewport().disable_3d = false
	if film.size() > 0: _film()
	else: p.flat_look = look[mini(_i, look.size() - 1)]
	if hand != Vector3.INF:
		for i in 2:
			var h := p.hands[i]; var s := 1.0 if i == 0 else -1.0
			if backs: s = -s
			var b := Basis(Vector3(-1, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, 1)).rotated(Vector3.RIGHT, -.35)
			if backs: b = Basis.IDENTITY.rotated(Vector3.RIGHT, .35)
			if h.left: b = b * Basis.from_scale(Vector3(-1, 1, 1))
			h.set_meta("pose", Transform3D(p.global_basis.orthonormalized() * b, p.eye() + p.global_basis.orthonormalized() * Vector3(hand.x * s, hand.y, hand.z) + (Vector3(sin(_t * .7) * .03, 0, sin(_t * 7.0 + i * 2.0) * .055) if claw else Vector3.ZERO)))
			h.set_meta("curl", .62 if claw else (1.15 if _t < grip else .25)); h.set_meta("hold", _t < grip)
	if not walk.is_empty(): var w := _along(walk); p.cam.position = Vector3(w[1], w[2], w[3])
	for k in 2:
		var path: Array = reach if k == 1 else reach_left; if path.is_empty(): continue
		var w := _along(path); var h := p.hands[k]; var b := p.global_basis.orthonormalized() * Basis(Vector3.RIGHT, .25); var to := Vector3(w[1], w[2], w[3]); if k == 0: b = b * Basis.from_scale(Vector3(-1, 1, 1))
		var form: Consent = get_parent().room._form if get_parent().room else null; var pen: bool = form != null and form._has.get(h, "") == "pen"      # with a pen in it, the path is the path of the point
		if h.seen and (h.pinned == null or pen) and h._shift.length() < .004: _off[k] += (to - (form._point if pen else h.grip())).limit_length(.05) * .5
		h.set_meta("pose", Transform3D(b, to + _off[k])); h.set_meta("hold", w[4] > .5); h.set_meta("curl", lerpf(.25, .95, minf(w[4], 1.0)))
		if w[4] > 1.5: h.set_meta("hold", false); h.remove_meta("pose")      # 2: closed, and out of the cameras' sight
	if rub: _rub(dt)
	if clips.size() > 0 and _t >= clips[0]:
		var how: String = "res://dev/clip_dump.gd" if FileAccess.file_exists("res://dev/clip_dump.gd") else "res://tools/clip_dump.gd"; print("CLIP %.2f %d things, eye %.2f,%.2f,%.2f" % [_t, load(how).save(get_tree().root, "%s_%07.2f.bin" % [clip, clips[0]]), p.eye().x, p.eye().y, p.eye().z]); clips.remove_at(0)
		if clips.is_empty() and at.is_empty(): get_tree().quit()
	if not rest.is_empty() and _t > rest[2]: rest[2] += rest[0]; _rest()
	if cover >= 0.0: _cover()
	if _wait > 0:
		_wait -= 1
		if _wait == 0:
			get_viewport().get_texture().get_image().save_png("%s/%s_%07.2f.png" % [dir, OS.get_environment("SHOT_NAME"), at[_i]])
			_i += 1; if spy: _spy(Vector3.UP)
			if _i >= at.size(): print("raw %.2f %.2f " % [p.hands[0].raw, p.hands[1].raw], "draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)); get_tree().quit()
	elif film.is_empty() and _i < at.size() and _t >= at[_i]: _wait = 2

var cams := PackedStringArray()
func _spy(up: Vector3) -> void: var v := cams[mini(_i, cams.size() - 1)].split(":"); spy.fov = float(v[6]); spy.look_at_from_position(Vector3(float(v[0]), float(v[1]), float(v[2])), Vector3(float(v[3]), float(v[4]), float(v[5])), up); spy.make_current()
func _rub(dt: float) -> void:
	if not p.walls.is_valid() or _t < 6.0: return
	for k in 2:
		var h := p.hands[k]
		if h.has_meta("pose"):
			var worst := 0.0; for j in range(1, 25): worst = maxf(worst, (h.walls.call(h.shown[j], .006) as Vector3).length())
			_deep["hand"] = maxf(_deep["hand"], worst); _deep["n"] = _deep.get("n", 0.0) + 1.0; _deep["bad"] = _deep.get("bad", 0.0) + (1.0 if worst > .012 else 0.0)
			if _were[k] != Vector3.ZERO: _deep["jump"] = maxf(_deep["jump"], h._shift.distance_to(_were[k]))
		_were[k] = h._shift
	_deep["head"] = maxf(_deep["head"], (p.walls.call(p.eye(), .12) as Vector3).length())
	for k in 3:
		if randf() < dt * .7: _goals[k] = Vector3(randf_range(-3.2, 3.2), randf_range(.9, 1.9), randf_range(-3.2, 3.2)) if k == 2 else Vector3(randf_range(-.55, .55), randf_range(-1.2, .5), randf_range(-.75, .2))
	p.cam.position += (_goals[2] - p.cam.position).limit_length(dt * .9)
	for k in 2:
		var h := p.hands[k]; var was: Transform3D = h.get_meta("pose", Transform3D(Basis.IDENTITY, p.eye())); var b := Basis.from_euler(Vector3(sin(_t * .9 + k) * 1.2, _t * .4 + k, sin(_t * .7) * 1.0)); if h.left: b = b * Basis.from_scale(Vector3(-1, 1, 1))
		h.set_meta("pose", Transform3D(b, was.origin + (p.eye() + p.cam.global_basis * (_goals[k] as Vector3) - was.origin).limit_length(dt * 2.2))); h.set_meta("curl", .3 + .3 * sin(_t * .5))
	if Engine.get_process_frames() % 600 == 0: print("RUB %.0f s: a hand more than 12 mm in %.2f %% of the time, deepest hand %.1f mm, deepest head %.1f mm, biggest step of a hand %.1f mm" % [_t, 100.0 * _deep.get("bad", 0.0) / maxf(_deep.get("n", 1.0), 1.0), _deep["hand"] * 1000.0, _deep["head"] * 1000.0, _deep["jump"] * 1000.0])

func _cover() -> void:
	var u := _t - cover
	if u < 0.0: return
	for k in 2:
		var h := p.hands[k]; var g := p.cam.global_transform.orthonormalized(); var b := Basis(Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(0, -1, 0)); if h.left: b = b * Basis.from_scale(Vector3(-1, 1, 1))
		if u > .55 and u < 3.2: h.remove_meta("pose"); h.set_meta("gone", true)          # too close to the headset to be seen
		elif u <= .55: h.set_meta("pose", g * Transform3D(b, Vector3((-.045 if k == 0 else .045), -.10 - .25 * (1.0 - u / .55), -.42 + .22 * u / .55))); h.set_meta("curl", .2)
	if u > 6.0: print("BACK in the menu: %s, sounds still going: %d" % [get_parent().room != null and get_parent().episode == null, Snd._live.size()]); get_tree().quit()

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

func _rest() -> void:
	var scene: Node = get_parent().episode if get_parent().episode else get_parent().room; var was := _where(scene); print("REST %.2f" % _t); p.rest(true)
	var seen := p.hands.any(func(h): return h.visible); await get_tree().create_timer(rest[1]).timeout
	var on := _where(scene); var moved := 0
	for k in was: if on.has(k) and not (was[k] as Transform3D).is_equal_approx(on[k]): moved += 1
	var loud := Snd._live.filter(func(v): return v.player.can_process()).size()
	print("BACK %.2f moved %d of %d, came %d, sounds going %d, hands %s" % [_t, moved, was.size(), on.size() - was.size(), loud, "SEEN" if seen else "gone"]); p.rest(false)
func _where(n: Node) -> Dictionary:
	var d := {}
	if n: for o in n.find_children("*", "Node3D", true, false): d[o.get_instance_id()] = o.transform
	return d
