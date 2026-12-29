extends Node3D
## The floor of the room, with a square in it that goes down like the lift of an old theatre. What stands on it goes along. Then two halves of a hatch slide in from the sides
## and lock level with the boards, and nobody could say where it was.

const HOLE := Rect2(-.36, -.92, .72, .72)
const DEEP := 1.80
const LIP := .030                        # how thick the boards are
const UNDER := .036                      # how far below them the hatch waits
const FULL := 2.7                        # the floor is this far to every side of the middle

var _lift: Node3D
var _leaf: Array[Node3D] = []

func setup(wood: Material, trim: Material, whole: bool) -> void:
	var a := HOLE.position; var b := HOLE.end
	if whole:
		for q in [Rect2(-FULL, -FULL, FULL, FULL), Rect2(0, -FULL, FULL, FULL), Rect2(-FULL, 0, FULL, FULL), Rect2(0, 0, FULL, FULL)]: _boards(self, q, wood)          # in four pieces: no more than eight lights can fall on one
		return
	for q in [Rect2(-FULL, -FULL, FULL, FULL + a.y), Rect2(0, -FULL, FULL, FULL + a.y), Rect2(-FULL, b.y, FULL, FULL - b.y), Rect2(0, b.y, FULL, FULL - b.y), Rect2(-FULL, a.y, FULL + a.x, HOLE.size.y), Rect2(b.x, a.y, FULL - b.x, HOLE.size.y)]: _boards(self, q, wood)
	var c := HOLE.get_center()
	for q in [[Vector3(a.x, 0, c.y), Vector3.RIGHT, .072], [Vector3(b.x, 0, c.y), Vector3.LEFT, .072], [Vector3(c.x, 0, a.y), Vector3.BACK, LIP], [Vector3(c.x, 0, b.y), Vector3.FORWARD, LIP]]:
		Build.panel(self, q[0] - Vector3(0, LIP * .5, 0), Vector2(.72, LIP), q[1], Vector3.UP, trim, Rect2(0, .3, .6, LIP / 1.2)); var top: float = q[2]; Build.panel(self, q[0] - Vector3(0, (top + 2.3) * .5, 0), Vector2(.72, 2.3 - top), q[1], Vector3.UP, trim, Rect2(.125, 0, .6, (2.3 - top) / 1.2))
	_lift = Node3D.new(); add_child(_lift); _boards(_lift, HOLE.grow(-.0025), wood); Build.beam(_lift, Vector3(c.x, -.017, c.y), Vector3(.712, .030, .712), trim, 3)
	for s in [-1.0, 1.0]:
		var n := Node3D.new(); add_child(n); _leaf.append(n); var r := Rect2(a.x if s < 0.0 else c.x + .001, a.y + .002, HOLE.size.x * .5 - .001, HOLE.size.y - .004); _boards(n, r, wood)
		var m := r.get_center(); Build.beam(n, Vector3(m.x, -.0135, m.y), Vector3(r.size.x - .0004, .026, r.size.y - .0004), trim, 5); n.position = Vector3(s * (HOLE.size.x * .5 + .02), -UNDER, 0)

func _boards(to: Node3D, r: Rect2, wood: Material) -> void:
	var c := r.get_center(); Build.panel(to, Vector3(c.x, 0, c.y), r.size, Vector3.UP, Vector3.FORWARD, wood, Rect2((r.position + Vector2(FULL, FULL)) / 1.2, r.size / 1.2))

## Down it goes, with what stands on it. glow is told how much light should still be on it.
func go(cargo: Node3D, glow: Callable, hands: Array) -> void:
	var c := HOLE.get_center(); var at := Vector3(c.x, -.1, c.y); var from := cargo.position.y; var put := func(y: float): _lift.position.y = y; cargo.position.y = from + y
	Snd.play("trap_latch", at, 0.0, "World", 1.4); for h: Hand in hands: h.buzz(.35, .06)
	await create_tween().tween_method(put, 0.0, -.010, .07).finished; await get_tree().create_timer(.75).timeout
	Snd.play("trap_down", at, 0.0, "World", 1.4); var sec := 4.7; for i in 14: get_tree().create_timer(.2 + i * .3).timeout.connect(func(): for h: Hand in hands: h.buzz(.05, .12))
	var t := create_tween(); t.set_parallel(true); t.tween_method(put, -.010, -DEEP, sec).set_trans(Tween.TRANS_SINE); t.tween_method(func(v: float): glow.call(1.0 - .55 * smoothstep(.0, 1.0, v)), 0.0, 1.0, sec * .42).set_delay(sec * .56)
	await get_tree().create_timer(sec * .80).timeout; Snd.play("trap_slide", at, -3.0, "World", 1.4)
	var u := create_tween(); u.set_parallel(true); for i in 2: u.tween_property(_leaf[i], "position:x", 0.0, 1.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await u.finished; cargo.visible = false; _lift.visible = false
	var w := create_tween(); w.set_parallel(true); for i in 2: w.tween_property(_leaf[i], "position:y", 0.0, .07)
	Snd.play("trap_shut", at, 2.0, "World", 1.4); for h: Hand in hands: h.buzz(.6, .09)
	await w.finished; glow.call(0.0)                                                                       # and that takes the light with it
