class_name Stir
extends Node
## Somebody is about in the house, from the moment the lamp goes out: at first so far off that it could be the pipes, by the end all round your bed. A candle does not stop him.

const DOWNSTAIRS: Array[String] = ["far_shuf0", "far_door", "far_shuf1", "far_drawer", "far_shuf2", "far_thing"]
const ROOM: Array[String] = ["shuf0", "shuf1", "small0", "shuf2", "small1", "board2", "shuf3", "bricks0", "small3", "shuf4", "small4", "bricks1", "scurry0", "drags0", "scurry1"]          # the further on, the more of these he dares
const HIS: Array[String] = ["robe0", "shuf0", "robe1", "shuf2", "shuf1"]
const FALLS := ["far_pot", "far_pane", "far_plate", "far_thing"]                                    # nobody can stop these halfway
const LOUDER := {"far_shuf0": 3.0, "far_shuf1": 3.0, "far_shuf2": 3.0, "small0": 3.0, "small2": 3.0, "bricks0": 3.0, "bricks1": 3.0, "board0": -3.0, "board2": -3.0}

var level := 0.0                         # 0 hardly there, 1 everywhere
var where := ""                          # downstairs, room, him, or nowhere
var lit: Callable                        # is there a light on
var him: Him
var room: AABB                           # as far as he can go in it
var keep_off: Callable                   # where a sound may come from
var log := false

var _next := 2.0
var _going: Array = []
var _last := ""
var _before := ""
var _more := 0                           # what he is doing takes a few goes
var _r := RandomNumberGenerator.new()

func _ready() -> void: _r.seed = 11

## Play one now. vol is on top of the general loudness of the place.
func now(id: String, at, vol := 0.0, ref := 1.3, pitch := 1.0):
	if not (id in FALLS) and lit.call(): return null
	var v = Snd.play(id, at, vol + LOUDER.get(id, 0.0), "World", ref, pitch); _before = _last; _last = id; _next = maxf(_next, 1.2)
	if not (id in FALLS): _going.append(v)
	return v

func _process(dt: float) -> void:
	if lit.call():
		for v in _going: Snd.fade(v, -40.0, .07, true)
		_going.clear(); _next = maxf(_next, lerpf(2.2, .9, level)); return
	_going = _going.filter(func(v): return is_instance_valid(v.player))
	if where == "": return
	_next -= dt
	if _next > 0.0: return
	_more = _more - 1 if _more > 0 else _r.randi_range(0, 1 + int(level * 2.0)); _next = _r.randf_range(.9, 1.7) if _more > 0 else lerpf(9.0, 3.6, level) * _r.randf_range(.7, 1.4); var vol := lerpf(-7.0, 6.0, level); var from: Array[String]; var at: Vector3          # a few close together, and then nothing: you wait for the next one
	match where:
		"downstairs": from = DOWNSTAIRS; at = Vector3(_r.randf_range(-.5, 2.6), -2.2, _r.randf_range(-5.4, -2.4)); vol += 5.0
		"him": from = HIS; at = him.position + Vector3(0, .10 if _r.randf() < .6 else 1.1, 0)
		"room":
			from = ROOM.slice(0, clampi(int(lerpf(4.0, 15.0, level)), 4, 15)); var a := _r.randf_range(-2.5, 2.5) + PI; var d := lerpf(3.0, .95, level) * _r.randf_range(.8, 1.35)       # mostly behind you
			at = (Vector3(sin(a) * d, .06, -cos(a) * d)).clamp(room.position, room.end)
	var id := from[_r.randi() % from.size()]
	for i in 6: if id == _last or id == _before: id = from[_r.randi() % from.size()]
	if id.begins_with("bricks"): at = Vector3(clampf(at.x, -1.4, 1.4), 1.2, .34)                                             # nails along the wallpaper, behind your head
	elif id.begins_with("small"): at.y = .8
	if log: print("STIR %.2f %s %s" % [level, where, id])
	now(id, at, vol, 1.3, _r.randf_range(.92, 1.06))
