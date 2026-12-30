class_name Gramophone
extends Node3D
## The gramophone under the clock, with "A Broken Doll" on it. The record turns exactly as fast as the music plays, also while the spring runs down.
## The measurements are the same as in tools/build_doll_gram.py. The speeds are the same as in tools/build_doll_real.py, which slowed the song down with them.

const BOX := .815                                         # the lid, and what turns on it
const ARM := Vector3(0, .920, -.165)
const REACH := .178                                       # from the joint of the arm to the needle
const MOUTH := Vector3(0, 1.167, .19)
const SONG := 173.85                                      # all of it but the last line
const LAST := 21.6                                        # and the last line, with the silence after it
const DIES := [[0.0, 1.0], [3.2, 1.0], [5.0, .985], [7.0, .94], [9.0, .86], [11.0, .74], [13.0, .59], [15.0, .42], [17.0, .25], [18.6, .11], [19.6, .035], [20.2, 0.0]]
const TURN := 78.26 / 60.0 * TAU

signal died

var disc: Node3D
var arm: Node3D
var crank: Node3D
var speed := 0.0                                          # 1 is how fast it ought to turn
var vol := 0.0
var over := true                                          # nobody has put a record on, or it has stopped
var _v: Snd.Voice
var _t := 0.0                                             # how far into the song
var _dying := -1.0
var _a := 0.0

func setup(mat: Material) -> Gramophone:
	var all: Node3D = load("res://art/shop_gram.glb").instantiate()
	for k in ["mesh", "disc", "arm", "crank"]:
		var q: MeshInstance3D = all.find_child(k, true, false); q.get_parent().remove_child(q); q.owner = null; add_child(q); q.name = "stand" if k == "mesh" else k; q.material_override = mat
	all.free(); disc = get_node("disc"); arm = get_node("arm"); crank = get_node("crank"); _place(); return self

## It has been playing for a while when you come in, or somebody has just put the needle down.
func play(at := 0.0, loud := 0.0) -> void:
	hush(); over = false; vol = loud; _t = at; _dying = -1.0; speed = 1.0; _v = Snd.play("dl_record", to_global(MOUTH), vol, "World", 1.1)
	if at > 0.0 and _v != null: _v.player.seek(at)
## The needle jumps to the last line, and the spring gives out. `died` when it stands still.
func die() -> void:
	if _dying >= 0.0 or over: return
	if _v != null: Snd.fade(_v, -40.0, .05, true)
	_dying = 0.0; _t = SONG; _v = Snd.play("dl_record_dies", to_global(MOUTH), vol, "World", 1.1)
func hush(sec := .05) -> void:
	if _v != null: Snd.fade(_v, -50.0, sec, true)
	_v = null; speed = 0.0; _dying = -1.0; over = true

func _process(dt: float) -> void:
	if speed <= 0.0 and _dying < 0.0: return
	_t += dt * speed
	if _dying >= 0.0:
		_dying += dt; speed = _fast(_dying)
		if _dying > float(DIES[-1][0]): _dying = -1.0; speed = 0.0; over = true; died.emit()
	elif _t > SONG: die()
	_a = fposmod(_a + TURN * speed * dt, TAU); _place()

func _fast(t: float) -> float:
	for i in range(1, DIES.size()):
		if t < float(DIES[i][0]): return lerpf(DIES[i - 1][1], DIES[i][1], inverse_lerp(DIES[i - 1][0], DIES[i][0], t))
	return 0.0
func _place() -> void:
	disc.transform = Transform3D(Basis(Vector3.UP, -_a) * Basis(Vector3.RIGHT, .0065), Vector3(0, BOX, 0))                 # no old record is quite flat
	var r := lerpf(.116, .056, clampf(_t / (SONG + 14.0), 0.0, 1.0)); var d := Vector2(ARM.x, ARM.z).length(); var c := (d * d + REACH * REACH - r * r) / (2.0 * d * REACH); var yaw := acos(clampf(c, -1.0, 1.0)); var on := Vector3(sin(yaw), 0, cos(yaw)) * REACH + Vector3(0, 0, ARM.z); var rise := (disc.transform * (disc.transform.affine_inverse() * Vector3(on.x, BOX, on.z) * Vector3(1, 0, 1))).y - BOX
	arm.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -rise / REACH), ARM); crank.transform = Transform3D(Basis(Vector3.RIGHT, .5), Vector3(.176, .728, .035))
