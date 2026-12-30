extends Node3D
## The room with the windows, then a word about how to sit, then the episode, then the room again.

const LIE := "Lie down on your back."
const READY := "Squeeze both triggers to start."
const PICK_UP := "Pick up both controllers to start."
const EPISODES := [
	{"name": "Claustrophobia", "skin": "pale", "about": "Dead to the World. About five minutes, lying down.", "script": "res://episodes/cold_storage/cold_storage.gd", "window": "brick", "sound": "w_brick_loop",
		"lying": true, "first": LIE, "how": "If you can't, sit back and look straight ahead."},
	{"name": "Thalassophobia", "skin": "tan", "about": "Out of Your Depth. About seven minutes, sitting down.", "script": "res://episodes/slack_water/slack_water.gd", "window": "sea", "sound": "w_sea_loop",
		"lying": false, "first": "Sit down.", "how": "Somewhere you can lean and reach out to both sides."},
	{"name": "Acrophobia", "skin": "dark", "about": "The Bigger They Are... About seven minutes, standing up.", "script": "res://episodes/warning_light/warning_light.gd", "window": "height", "sound": "w_height_loop",
		"lying": false, "stand": true, "first": "Stand up.", "how": "With clear space all around you, and something soft to sit on nearby."},
	{"name": "Entomophobia", "skin": "brown", "about": "No Vacancy. About four minutes, standing up and walking.", "script": "res://episodes/no_vacancy/no_vacancy.gd", "window": "neon", "sound": "w_neon_loop",
		"lying": false, "stand": true, "first": "You will be walking.", "how": "Clear two metres by two. Stand at the back of it, facing in."},
	{"name": "Ornithophobia", "skin": "pale", "about": "Birds of a Feather... About nine minutes, standing up.", "script": "res://episodes/birds_of_a_feather/birds_of_a_feather.gd", "window": "feather", "sound": "w_birds_loop",
		"lying": false, "stand": true, "first": "Stand up.", "how": "With room to hold both arms straight out."},
	{"name": "Trypanophobia", "skin": "", "about": "The Eye of the Needle. About nine minutes, sitting down.", "script": "res://episodes/eye_of_the_needle/eye_of_the_needle.gd", "window": "needle", "sound": "w_needles_loop",
		"lying": false, "first": "Sit down.", "how": "Upright, with room to lean forward a little."},
	{"name": "Trypophobia", "skin": "tan", "about": "Hole in One. About six minutes, sitting down.", "script": "res://episodes/hole_in_one/hole_in_one.gd", "window": "holes", "sound": "w_holes_loop",
		"lying": false, "first": "Sit down.", "how": "Upright, with room for both hands on a table in front of you."},
	{"name": "Nyctophobia", "skin": "brown", "about": "Snuffed Out. About six minutes, sitting up in bed.", "script": "res://episodes/meet_your_match/meet_your_match.gd", "window": "night", "sound": "w_dark_loop",
		"lying": false, "first": "Sit down.", "how": "On your own bed, if you dare. Upright, with your legs out in front of you."},
	{"name": "Astraphobia", "skin": "pale", "about": "It Never Rains... About seven minutes, sitting down.", "script": "res://episodes/it_never_rains/it_never_rains.gd", "window": "storm", "sound": "w_storm_loop",
		"lying": false, "first": "Sit down.", "how": "With room to reach out in front of you and to both sides."},
	{"name": "Ophidiophobia", "skin": "pale", "about": "Don't Let It Rattle You... About eight minutes, sitting on the floor.", "script": "res://episodes/dont_let_it_rattle_you/dont_let_it_rattle_you.gd", "window": "snakes", "sound": "w_snakes_loop",
		"lying": false, "first": "Sit on the floor or on your bed.", "how": "Legs out in front of you, and lean back against something."},
	{"name": "Pediophobia", "skin": "pale", "about": "No Strings Attached. About seven minutes, standing up.", "script": "res://episodes/no_strings_attached/no_strings_attached.gd", "window": "dolls", "sound": "w_dark_loop", "soon": true,
		"lying": false, "stand": true, "first": "Stand up.", "how": "With room to take a step to every side, and to reach out."},
]

var p: Player
var room: WindowRoom
var note: Node3D
var loading: Loading
var episode: Episode
var which := 0
enum { MENU, SETTLE, STILL, GO }
var _step := MENU
var _first := true                       # the title has not been seen yet
var _logo := true
var _held := 0.0
var _released := true
var _calm := 0.0
var _flat := false
var _aim := Vector3.BACK

func _ready() -> void:
	p = Player.new(); add_child(p)
	p.wants_out.connect(_leave); loading = Loading.new(); add_child(loading); loading.setup(p)
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	if (args.has("shots") or args.has("film") or args.has("log") or args.has("clip")) and ResourceLoader.exists("res://core/dev_shots.gd"):                 # developer tool, see README
		var d: Node = load("res://core/dev_shots.gd").new(); add_child(d); d.setup(p, args)
	which = int(args.get("episode", "0"))
	if args.has("again"): _first = false
	_logo = not args.has("cold") or args.has("studio")
	if args.has("from") or args.has("play"): _start(args.get("from", ""))
	else: Needs.fetch("menu"); _show_room()

func _show_room() -> void:
	p.limits = AABB(); p.pulse = 0.0; p.breathing = false
	p.place(Vector3(0, 1.42, 0), Vector3.FORWARD, Vector3.UP)
	p.lids(1.0); p.glare(0.0); p.beam(Vector3.ZERO, 0.0); p.dark(1.0); p.rearm(); _step = MENU
	if _first and _logo: await _worn(); var s := Studio.new(); add_child(s); await s.show_to(p)
	await loading.come(); await Needs.ready(get_tree())
	room = WindowRoom.new(); add_child(room); room.setup(p, EPISODES.filter(func(e): return not e.has("soon"))); room.chosen.connect(_chosen)
	if Snd.trace: print("ROOM at %d ms" % Time.get_ticks_msec())
	await Warm.scene(room, p); Needs.drop()
	await loading.away()
	if _first: await Clock.wait(.4)
	p.place(Vector3(0, 1.42, 0), Vector3.FORWARD, Vector3.UP); p.rearm(); room.enter(_first); p.tween_dark(1.0, 0.0, .3 if _first else 2.0); _first = false

## Waits until you have the headset on, but not for ever.
func _worn() -> void:
	var t := 0.0
	while p.xr and not p.awake and t < 20.0: await get_tree().process_frame; t += get_process_delta_time()

func _folder(i: int) -> String: return (EPISODES[i]["script"] as String).get_file().get_basename()

func _chosen(i: int) -> void:
	which = i
	p.tween_dark(0.0, 1.0, .9)
	Snd.stop_all(1.2)
	await Clock.wait(1.3)
	room.queue_free(); room = null; Needs.fetch(_folder(i))
	note = Node3D.new(); add_child(note)
	_bare = _empty_handed(); _prompt(EPISODES[which]["first"], EPISODES[which]["how"], PICK_UP if _bare else READY)
	_calm = 0.0; _held = 0.0; _released = false; _step = SETTLE; p.rearm()
	p.tween_dark(1.0, 0.0, .6)

func _text(t: String, font: String, at: Vector3, size: int, c: Color) -> void:
	var l := Label3D.new(); l.text = t; l.font = load("res://art/" + font); l.font_size = size; l.pixel_size = .0016; l.modulate = c; l.outline_size = 0; l.position = at; l.line_spacing = 6
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	note.add_child(l)

## The headset sees your bare hands and no controller: then there is no trigger to squeeze.
var _bare := false
func _empty_handed() -> bool: return p.xr and p.hands.any(func(h: Hand): return h.seen) and not p.hands.any(func(h: Hand): return h.controller != null and h.controller.get_is_active() and h.controller.get_has_tracking_data())

## Both triggers at once. Bare hands do not count here: a pinch is too easily made by accident while you are settling down.
func _squeezed() -> bool: return Input.is_key_pressed(KEY_SPACE) or p.hands.all(func(h: Hand): return h.squeezing())

## Flat on your back, going by the headset itself.
func _lying() -> bool: return p.xr and -p.cam.transform.basis.z.y > .72

func _process(dt: float) -> void:
	if note == null or _step == GO: return
	_held = _held + dt if _squeezed() else 0.0
	if _held == 0.0: _released = true
	var ready := _held > .20 and _released
	if ready: _released = false; for h in p.hands: h.buzz(.7, .12)
	var down: bool = EPISODES[which]["lying"]
	match _step:
		SETTLE:
			if _bare != _empty_handed(): _bare = not _bare; _prompt(EPISODES[which]["first"], EPISODES[which]["how"], PICK_UP if _bare else READY)
			if ready:
				_flat = down and _lying(); _step = STILL; _calm = 0.0; _aim = p.cam.transform.basis.z
				if down: _prompt("Don't move.", "Look straight up. Hands by your sides." if _flat else "Look straight ahead. Hands in your lap.")
				else: _prompt("Look straight ahead.", "Stand where you are. Keep still for a moment." if EPISODES[which].has("stand") else "Hands on your knees. Keep still for a moment.")
		STILL:
			if _flat and not _lying(): _step = SETTLE; _calm = 0.0; _prompt(EPISODES[which]["first"], EPISODES[which]["how"], PICK_UP if _bare else READY)
			# Counts only while your head really is still.
			var z := p.cam.transform.basis.z
			if z.angle_to(_aim) > .12: _aim = z; _calm = minf(_calm, 1.0)
			_calm += dt
			if _calm > (5.0 if down else 3.5): _step = GO; _begin()
	note.global_transform = note.global_transform.orthonormalized().interpolate_with(_ahead(), 1.0 - exp(-dt * 3.0))

## One line in front of you, wherever you are facing.
func _prompt(big: String, small: String, last := "") -> void:
	for c in note.get_children(): c.queue_free()
	_text(big, "old_standard_bold.ttf", Vector3(0, .07, 0), 104, Color(.80, .77, .69)); _text(small, "special_elite.ttf", Vector3(0, -.12, 0), 46, Color(.62, .63, .58))
	if last != "": _text(last, "special_elite.ttf", Vector3(0, -.30, 0), 54, Color(.80, .20, .16))
	note.global_transform = _ahead()

func _ahead() -> Transform3D: return p.cam.global_transform.orthonormalized() * Transform3D(Basis.IDENTITY, Vector3(0, 0, -2.0))

func _begin() -> void:
	p.tween_dark(0.0, 1.0, 1.5)
	await Clock.wait(1.8)
	_start("")

func _start(from: String) -> void:
	if note: note.queue_free(); note = null
	p.dark(1.0); await loading.come()
	await Needs.ready(get_tree())
	if Snd.trace: print("START at %d ms" % Time.get_ticks_msec())
	episode = load(EPISODES[which]["script"]).new(); episode.p = p; episode.from = from; episode.loading = loading
	for h in p.hands: h.tone(EPISODES[which]["skin"])
	add_child(episode)
	episode.finished.connect(_end.bind(2.0))
	p.rearm()
	episode.run()

func _leave() -> void:
	if episode != null: _end(.35)
	elif note != null and _step != GO: _back()
	else: p.rearm()

## You have opened a window, and think better of it.
func _back() -> void:
	_step = GO; p.tween_dark(p.darkness, 1.0, .35); Needs.fetch("menu"); await Clock.wait(.6)
	if note: note.queue_free(); note = null
	for h in p.hands: h.reset()
	_show_room()

func _end(sec: float) -> void:
	if episode == null: return
	var e := episode; episode = null
	p.tween_dark(p.darkness, 1.0, minf(sec, .35)); p.pulse = 0.0; p.breathing = false
	Snd.stop_all(sec); Needs.fetch("menu")
	await Clock.wait(sec + .4)
	for h in p.hands: h.reset()
	e.queue_free(); Snd.muffle(20000.0)
	_show_room()
