extends Node3D
## Three boards nailed across a window that is not yours yet. You can see what goes on behind them, but it does not open. With a ticket they come off, one end first.
## Each board is a rod with a nail at either end: a nail lets go, the board swings down on the other one, that one lets go too, and it falls and stays where it lands.

signal down                               # the last one has come off

const PLANKS := [[.27, 1.02, .125, .10, 4], [.585, 1.06, .150, -.045, 1], [.90, .99, .118, -.13, 6]]          # how high over the sill, how long, how wide, how crooked, which board of the picture
const THICK := .022
const NAIL := .055                       # from the end
const DT := 1.0 / 180.0

var _whole: Node3D                       # while they hold: all in one piece
var _rod: Array = []                     # node, half between the nails, end a, end b, both a step ago, which nails hold, lying down 0..1
var _r := RandomNumberGenerator.new()
var _knock := 0.0
var _sill := .80

## n: the wall. sill: how high the window begins.
func setup(sill: float, wood: Material, seed: int) -> void:
	_sill = sill; _r.seed = 70 + seed; _whole = Node3D.new(); add_child(_whole); var tin := Mat.plain(Color(.27, .24, .21), .55, .8)
	var paint := StandardMaterial3D.new(); paint.albedo_texture = load("res://art/locked_a.png"); paint.albedo_color = Color(.80, .77, .72); paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; paint.roughness = .8; paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	for k in 3:
		var q: Array = PLANKS[k]; var tilt: float = q[3] * (1.0 if seed % 2 == 0 or k == 1 else -.8) + _r.randf_range(-.02, .02); var at := Vector3(_r.randf_range(-.02, .02), sill + q[0] + _r.randf_range(-.02, .02), .050 + THICK * .5 + .005 * k); var half: float = q[1] * .5 - NAIL
		for to in [_whole, self]:
			var n := Node3D.new(); to.add_child(n); n.position = at; n.rotation.z = tilt; Build.beam(n, Vector3.ZERO, Vector3(q[1], q[2], THICK), wood, (q[4] + seed) % 8)
			for s in [-1.0, 1.0]: for y in [-.028, .030]: var o := Vector3(s * half + _r.randf_range(-.006, .006), y, THICK * .5); Build.tube(n, o, o + Vector3(_r.randf_range(-.001, .001), 0, .0035), .0062, tin, 8)
			if k == 1: Build.panel(n, Vector3(0, .0, THICK * .5 + .0008), Vector2(.66, .124), Vector3.BACK, Vector3.UP, paint)
			if to == self: Build.merge(n); n.visible = false; var x := Vector3(cos(tilt), sin(tilt), 0) * half; _rod.append([n, half, at - x, at + x, at - x, at + x, [true, true], 0.0])
	Build.merge(_whole); set_process(false)

## Somebody tries the window.
func rattle() -> void: _knock = 1.0; set_process(true)

func _process(dt: float) -> void:
	if _whole.visible:
		_knock = move_toward(_knock, 0.0, dt * 2.6); _whole.position.z = .007 * _knock * absf(sin(_knock * 31.0)); _whole.rotation.x = .006 * _knock * sin(_knock * 44.0)
		if _knock <= 0.0: _whole.transform = Transform3D.IDENTITY; set_process(false)
		return
	var still := true; _owed = minf(_owed + dt, .05)
	while _owed > DT:
		_owed -= DT; for q: Array in _rod: if _step(q): still = false
	for q: Array in _rod: _lay(q)
	if still and _done: set_process(false)
var _done := false
var _owed := 0.0

func off() -> void:
	_whole.visible = false; _knock = 0.0; for q: Array in _rod: q[0].visible = true
	set_process(true)
	for k in [2, 0, 1]:
		var q: Array = _rod[k]; var first: int = _r.randi() % 2; _let_go(q, first); await get_tree().create_timer(_r.randf_range(.40, .55)).timeout
		_let_go(q, 1 - first); await get_tree().create_timer(_r.randf_range(.16, .30)).timeout
	down.emit(); await get_tree().create_timer(2.5).timeout; _done = true

func _let_go(q: Array, e: int) -> void:
	q[6][e] = false; var out := Vector3(_r.randf_range(-.25, .25), _r.randf_range(-.1, .5), _r.randf_range(.75, 1.15)); q[4 + e] = q[2 + e] - out * DT
	Snd.play("plank_nail%d" % (_r.randi() % 3), global_transform * (q[2 + e] as Vector3), 0.0, "World", 1.6, _r.randf_range(.92, 1.10))

## One small step of time for a rod with two ends. True while it still moves.
func _step(q: Array) -> bool:
	if q[6][0] and q[6][1]: return false
	var most := 0.0
	for e in 2:
		if q[6][e]: continue
		var a: Vector3 = q[2 + e]; var v: Vector3 = (a - q[4 + e]) / DT; v.y -= 9.81 * DT; v *= 1.0 - .25 * DT; var low: float = THICK * .5 + .002 + .055 * (1.0 - q[7])
		if a.y + v.y * DT < low:
			if v.y < -.7: Snd.play("plank_fall%d" % (_r.randi() % 3), global_transform * a, clampf(-9.0 + 3.2 * -v.y, -9.0, 4.0), "World", 1.4, _r.randf_range(.92, 1.08))
			v.y = -v.y * .22 if v.y < -.5 else 0.0; v.x *= .93; v.z *= .93; a.y = maxf(a.y, low)
		q[4 + e] = a; a += v * DT; a.y = maxf(a.y, low); a.z = maxf(a.z, .062); q[2 + e] = a; most = maxf(most, v.length())
	var d: Vector3 = q[3] - q[2]; var fix: Vector3 = d * (1.0 - q[1] * 2.0 / maxf(d.length(), .001))
	if q[6][0]: q[3] -= fix
	elif q[6][1]: q[2] += fix
	else: q[2] += fix * .5; q[3] -= fix * .5
	if q[2].y < .30 and q[3].y < .30: q[7] = move_toward(q[7], 1.0, DT * 4.5)          # it goes over on its side
	return most > .02

func _lay(q: Array) -> void:
	var a: Vector3 = q[2]; var b: Vector3 = q[3]; var x := (b - a).normalized(); var n := Vector3.BACK.slerp(Vector3.UP, smoothstep(0.0, 1.0, q[7])); n = (n - x * n.dot(x)).normalized(); (q[0] as Node3D).transform = Transform3D(Basis(x, n.cross(x), n), (a + b) * .5)
