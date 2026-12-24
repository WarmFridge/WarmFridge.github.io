extends Node3D
## Title, then the episode, then the title again. Nothing else ever appears on screen.

const EPISODES := [{"name": "Cold Storage", "about": "Claustrophobia. About five minutes.", "script": "res://episodes/cold_storage/cold_storage.gd"}]

var p: Player
var title: Node3D
var episode: Episode
enum { TITLE, LIE, STILL, GO }
var _step := TITLE
var _held := 0.0
var _released := true
var _calm := 0.0
var _flat := false
var _aim := Vector3.BACK
var _ready_at := 0.0

func _ready() -> void:
	p = Player.new(); add_child(p)
	p.wants_out.connect(_leave)
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	if (args.has("shots") or args.has("film")) and ResourceLoader.exists("res://core/dev_shots.gd"):                 # developer tool, see README
		var d: Node = load("res://core/dev_shots.gd").new(); add_child(d); d.setup(p, args)
	if args.has("from") or args.has("play"): _start(args.get("from", ""))
	else: _show_title()

func _show_title() -> void:
	_ready_at = Time.get_ticks_msec() * .001 + 1.2
	p.limits = AABB(); p.pulse = 0.0; p.breathing = false
	p.place(Vector3(0, 1.4, 0), Vector3.FORWARD, Vector3.UP)
	p.lids(1.0); p.glare(0.0); p.tween_dark(1.0, 0.0, 1.5); p.rearm()
	title = Node3D.new(); add_child(title)
	_text("Cover Your Eyes", Vector3(0, 1.72, -2.2), 150, Color(.86, .84, .78))
	_text(EPISODES[0]["name"], Vector3(0, 1.46, -2.2), 74, Color(.62, .78, .78))
	_text(EPISODES[0]["about"], Vector3(0, 1.355, -2.2), 40, Color(.50, .54, .53))
	_text("Pinch or pull the trigger to begin.\nTo leave at any time, hold both hands over your eyes, or hold B or Y.", Vector3(0, 1.17, -2.2), 38, Color(.56, .58, .56))
	_step = TITLE

func _text(t: String, at: Vector3, size: int, c: Color) -> void:
	var l := Label3D.new(); l.text = t; l.font = load("res://art/covered_by_your_grace.ttf"); l.font_size = size; l.pixel_size = .0016; l.modulate = c; l.outline_size = 0; l.position = at; l.line_spacing = 6
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	title.add_child(l)

func _pinched() -> bool:
	var on := Input.is_key_pressed(KEY_SPACE)
	for h in p.hands:
		if h.controller.get_float("trigger") > .6: on = true
		if h.tracker != null and h.tracker.has_tracking_data and h.seen and h.real[4].distance_to(h.real[9]) < .018: on = true
	return on

## Flat on your back, going by the headset itself.
func _lying() -> bool: return p.xr and -p.cam.transform.basis.z.y > .72

func _process(dt: float) -> void:
	if title == null or Time.get_ticks_msec() * .001 < _ready_at: return
	_held = _held + dt if _pinched() else 0.0
	if _held == 0.0: _released = true
	var pinch := _held > .35 and _released
	if pinch: _released = false
	match _step:
		TITLE:
			if pinch: _prompt("Lie down on your back.", "If you can't, sit back, look straight ahead, and pinch again."); _step = LIE; _calm = 0.0
		LIE:
			_calm = _calm + dt if _lying() else 0.0
			if pinch or _calm > 1.2:
				_flat = _calm > 1.2; _step = STILL; _calm = 0.0; _aim = p.cam.transform.basis.z
				_prompt("Don't move.", "Look straight up. Hands by your sides." if _flat else "Look straight ahead. Hands in your lap.")
		STILL:
			if _flat and not _lying(): _step = LIE; _calm = 0.0; _prompt("Lie down on your back.", "If you can't, sit back, look straight ahead, and pinch again.")
			# Counts only while your head really is still.
			var z := p.cam.transform.basis.z
			if z.angle_to(_aim) > .12: _aim = z; _calm = minf(_calm, 1.0)
			_calm += dt
			if _calm > 5.0: _step = GO; _begin()
	if _step == LIE or _step == STILL: _follow(dt)

## One line in front of you, wherever you are facing.
func _prompt(big: String, small: String) -> void:
	for c in title.get_children(): c.queue_free()
	_text(big, Vector3(0, .06, 0), 120, Color(.86, .84, .78)); _text(small, Vector3(0, -.13, 0), 44, Color(.56, .60, .59))
	title.global_transform = _ahead()

func _ahead() -> Transform3D: return p.cam.global_transform.orthonormalized() * Transform3D(Basis.IDENTITY, Vector3(0, 0, -2.0))
func _follow(dt: float) -> void: title.global_transform = title.global_transform.orthonormalized().interpolate_with(_ahead(), 1.0 - exp(-dt * 3.0))

func _begin() -> void:
	p.tween_dark(0.0, 1.0, 1.5)
	await get_tree().create_timer(1.8).timeout
	_start("")

func _start(from: String) -> void:
	if title: title.queue_free(); title = null
	episode = load(EPISODES[0]["script"]).new(); episode.p = p; episode.from = from
	add_child(episode)
	episode.finished.connect(_end.bind(2.0))
	p.rearm()
	episode.run()

func _leave() -> void:
	if episode == null: p.rearm(); return
	_end(.35)

func _end(sec: float) -> void:
	if episode == null: return
	var e := episode; episode = null
	p.tween_dark(0.0, 1.0, minf(sec, .35)); p.pulse = 0.0; p.breathing = false
	Snd.stop_all(sec)
	await get_tree().create_timer(sec + .4).timeout
	for h in p.hands:
		h.solids.clear()
		for s in [h.hit, h.slid]:
			for c in s.get_connections(): s.disconnect(c["callable"])
	e.queue_free(); Snd.muffle(20000.0)
	_show_title()
