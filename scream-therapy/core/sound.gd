extends Node
## Plays every sound. Placed sounds get their own channel with a separate delay and level for each
## ear, so you can tell exactly where something is, down to a bug beside your head.

const CHANNELS := 14
const HEAD := 0.0875        # metres, half the distance between the ears
const SPEED := 343.0

class Voice:
	var player: AudioStreamPlayer
	var bus := -1
	var node: Node3D
	var pos := Vector3.ZERO
	var placed := false
	var ref := 1.0          # distance in metres at which the sound has its own loudness
	var vol := 0.0
	var gain := 0.0         # fades, in dB
	var delay: AudioEffectDelay
	var low: AudioEffectLowPassFilter
	var fresh := true

var ear: Node3D
var _cache := {}
var _free: Array[int] = []
var _chan := {}
var _live: Array[Voice] = []
var _world: AudioEffectLowPassFilter
var _steel: AudioEffectReverb

func _ready() -> void:
	process_priority = 100
	_world = AudioEffectLowPassFilter.new()
	_world.cutoff_hz = 20000.0
	_world.db = AudioEffectFilter.FILTER_12DB
	_bus("World", "Master", [_world])
	_steel = AudioEffectReverb.new()
	_steel.room_size = 0.22; _steel.damping = 0.25; _steel.wet = 0.30; _steel.dry = 0.9; _steel.spread = 0.6; _steel.hipass = 0.08; _steel.predelay_msec = 20.0
	_bus("Steel", "Master", [_steel])
	_bus("Body", "Master", [])
	var squash := AudioEffectCompressor.new(); squash.threshold = -20.0; squash.ratio = 3.5; squash.gain = 5.0; squash.attack_us = 2000.0; squash.release_ms = 130.0
	_bus("Radio", "Master", [squash])                                    # a voice you have to be able to follow, whatever the weather does
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, lim)
	_reader = Thread.new(); _reader.start(_read_all, Thread.PRIORITY_LOW)
	for i in CHANNELS:
		var low := AudioEffectLowPassFilter.new()
		low.db = AudioEffectFilter.FILTER_6DB
		var d := AudioEffectDelay.new()
		d.dry = 0.0; d.feedback_active = false
		d.tap1_active = true; d.tap1_pan = -1.0; d.tap1_delay_ms = 0.0
		d.tap2_active = true; d.tap2_pan = 1.0; d.tap2_delay_ms = 0.0
		var b := _bus("S%d" % i, "World", [low, d])
		_chan[b] = [low, d]
		_free.append(b)

func _bus(bus_name: String, to: String, fx: Array) -> int:
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, bus_name)
	AudioServer.set_bus_send(i, to)
	for e in fx: AudioServer.add_bus_effect(i, e)
	return i

## Holds the whole outside world back a little, for a voice that has to be heard over it.
func duck(db: float) -> void: AudioServer.set_bus_volume_db(AudioServer.get_bus_index("World"), db)
## The same for your own heart and breath, while somebody says something you ought to hear.
func duck_body(db: float) -> void: AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Body"), db)

## How muffled the outside world is. 20000 is clear, 300 is through steel.
func muffle(hz: float) -> void: _world.cutoff_hz = hz
func muffled() -> float: return _world.cutoff_hz

func stream(id: String) -> AudioStream:
	_lock.lock(); var s: AudioStream = _cache.get(id); _lock.unlock()
	return s if s else _open(id)

func _open(id: String) -> AudioStream:
	var s: AudioStream = load("res://audio/%s.ogg" % id)
	if s is AudioStreamOggVorbis and id.ends_with("_loop"): s.loop = true
	_lock.lock(); _cache[id] = s; _lock.unlock()
	return s

## Every sound in the game, read in quietly on the side while you are still choosing a window. Reading one at the moment it is needed holds up the picture.
var _lock := Mutex.new()
var _reader: Thread
var _enough := false

func _read_all() -> void:
	var ids: Array = Array(ResourceLoader.list_directory("res://audio")).filter(func(f): return f.ends_with(".ogg")).map(func(f): return f.trim_suffix(".ogg"))
	var first := func(f: String) -> bool: return f.begins_with("w_") or f.begins_with("m_") or f.begins_with("spill") or f.begins_with("sash") or f.begins_with("shutter") or f == "attic_loop" or f.begins_with("sn_slide")
	ids.sort_custom(func(a, b): return first.call(a) and not first.call(b) if first.call(a) != first.call(b) else a < b)
	for id in ids:
		if _enough: return
		_lock.lock(); var have := _cache.has(id); _lock.unlock()
		if not have: _open(id)

## Waits until they are all in, but never longer than this.
func ready_in(most: float) -> void:
	var t := 0.0
	while _reader and _reader.is_alive() and t < most: await get_tree().process_frame; t += get_process_delta_time()

func _exit_tree() -> void:
	_enough = true
	if _reader: _reader.wait_to_finish()

func length(id: String) -> float: return stream(id).get_length()
func length_of(s: AudioStream) -> float: return INF if s is AudioStreamOggVorbis and s.loop else s.get_length()

## at: Vector3, Node3D or null for a sound inside your own head.
var trim := 0.0                          # an episode that is too loud next to its voices turns everything else down by this
var _written := 0.0
var trace: Node                          # the developer tool, when it wants a log of what plays when

func play(id: String, at = null, vol := 0.0, out := "World", ref := 1.0, pitch := 1.0) -> Voice:
	if trace: print("%.2f %s" % [trace._t, id])
	var v := Voice.new()
	v.player = AudioStreamPlayer.new()
	v.player.stream = stream(id)
	v.player.pitch_scale = pitch
	v.vol = vol + trim
	v.ref = ref
	add_child(v.player)
	v.placed = at != null
	if at is Node3D: v.node = at
	elif at is Vector3: v.pos = at
	if v.placed and not _free.is_empty():
		v.bus = _free.pop_back()
		v.low = _chan[v.bus][0]; v.delay = _chan[v.bus][1]
		AudioServer.set_bus_send(v.bus, out)
		v.player.bus = AudioServer.get_bus_name(v.bus)
	else:
		v.player.bus = out
	_update(v, 1.0)
	v.player.play()
	_live.append(v)
	return v

func fade(v: Voice, to_db: float, sec: float, then_stop := false) -> void:
	if v == null or not is_instance_valid(v.player): return
	var t := create_tween()
	t.tween_property(v, "gain", to_db, sec)
	if then_stop: t.tween_callback(stop.bind(v))

func stop(v: Voice) -> void:
	if v != null and is_instance_valid(v.player): v.player.stop()

func stop_all(sec := 0.0) -> void:
	for v in _live.duplicate():
		if sec > 0.0: fade(v, -60.0, sec, true)
		else: stop(v)

func _process(dt: float) -> void:
	if trace and trace.get("mix"): _written += dt
	if _written > .2:
		_written = 0.0; for v in _live: print("MIX %.2f %s %.1f %s" % [trace._t, v.player.stream.resource_path.get_file().trim_suffix(".ogg"), minf(v.vol + v.gain - (20.0 * log(maxf(ear.global_position.distance_to(v.pos), .10) / v.ref) / log(10.0) if v.delay and ear else 0.0), 14.0), v.player.bus if v.bus < 0 else AudioServer.get_bus_send(v.bus)])
	for i in range(_live.size() - 1, -1, -1):
		var v := _live[i]
		if not v.player.playing:
			v.player.queue_free()
			if v.bus >= 0: _free.append(v.bus)
			_live.remove_at(i)
		else:
			_update(v, 1.0 - exp(-dt * 24.0))

func _update(v: Voice, k: float) -> void:
	if not v.placed or v.delay == null or ear == null:
		_loud(v, v.vol + v.gain)
		return
	if is_instance_valid(v.node): v.pos = v.node.global_position
	var l := ear.global_transform.orthonormalized().affine_inverse() * v.pos
	var d := maxf(l.length(), 0.09)
	var side := clampf(l.x / d, -1.0, 1.0)                    # +1 is straight into the right ear
	var az := asin(side)
	var itd := HEAD / SPEED * (absf(az) + absf(side)) * 1000.0
	var near := clampf((0.55 - d) / 0.45, 0.0, 1.0)           # close things sit almost wholly in one ear
	var ild := absf(side) * (7.0 + 13.0 * near)
	var att := -20.0 * log(maxf(d, 0.10) / v.ref) / log(10.0)
	var total := minf(v.vol + v.gain + att, 14.0)
	var lt := total - (ild if side > 0.0 else -absf(side) * 2.0)
	var rt := total - (ild if side < 0.0 else -absf(side) * 2.0)
	var back := clampf(l.z / d, 0.0, 1.0)
	var cut := lerpf(18500.0, 5200.0, back * (1.0 - near * 0.5)) / (1.0 + maxf(d - 3.0, 0.0) * 0.18)
	if v.fresh:
		# A sound reaches the far ear a little later. That is settled once, when a short sound starts, and never touched again:
		# moving a delay while something plays through it skips samples, which is a crackle every time you turn your head.
		v.fresh = false; var brief := length_of(v.player.stream) < 1.5
		v.delay.tap1_delay_ms = itd if brief and side > 0.0 else 0.0
		v.delay.tap2_delay_ms = itd if brief and side < 0.0 else 0.0
	v.delay.tap1_level_db = clampf(lerpf(v.delay.tap1_level_db, lt, k), -60.0, 0.0) if total <= 0.0 else clampf(lt - total, -60.0, 0.0)
	v.delay.tap2_level_db = clampf(lerpf(v.delay.tap2_level_db, rt, k), -60.0, 0.0) if total <= 0.0 else clampf(rt - total, -60.0, 0.0)
	_loud(v, maxf(total, 0.0))
	v.low.cutoff_hz = lerpf(v.low.cutoff_hz, clampf(cut, 700.0, 19000.0), k)

## Only touch the volume when it really changes. Every change makes the engine swap a small record that the audio thread may
## still be reading, and it throws the old one away two frames later. Doing that for every sound on every frame has crashed it.
func _loud(v: Voice, db: float) -> void:
	if absf(v.player.volume_db - db) > .04 or (db == 0.0 and v.player.volume_db != 0.0): v.player.volume_db = db
