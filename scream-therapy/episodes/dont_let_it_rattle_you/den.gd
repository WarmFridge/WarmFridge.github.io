class_name Den
extends Node
## Where the small ones go, and when. snakes.gd can lay a snake along a path; this makes the path.

const SILL := -1.78                      # the lower edge of the door, and it is as high as your wrist is thick

var camp: Camp
var sn: Snakes
var p: Player
var all: Array[Goer] = []
var stopped := false                     # they have all heard it
var crossing := true                     # they may go over your hands
var busy := 0.0                          # how much is moving, for the sound of it
var _t := 0.0
var _r := RandomNumberGenerator.new()

class Goer:
	var s: Snakes.Snake
	var pace := .0; var want := .1; var usual := .1
	var way := 0.0                       # which way it goes on the whole, and how far through its next bend it is
	var bend := 0.0; var curl := .8
	var aim := Vector2.ZERO; var calm := 0.0; var stay := 0.0
	var state := "roam"                  # roam, led (somebody else says where), flee, gone
	var hand: Hand; var at := 0.0; var base := Vector3.ZERO; var off := Vector3.ZERO; var slipped := false; var rest := 0.0
	var neck := false; var neck_at := 0.0; var neck_base := Vector3.ZERO
	var lick := 0.0; var ends: Callable
	var over := false; var side := 1.0   # over your legs, or round the bag, and on which side of it
	var free := Vector2i(1 << 30, -1)    # the part of its path where it does not lie on the ground: over your hand, round your neck
	var since := PackedFloat32Array(); var stamped := 0          # when its nose came by each point of its path

func setup(c: Camp, q: Snakes, player: Player) -> void: camp = c; sn = q; p = player; _r.seed = 11; _raise(LH)

# ---------------------------------------------------------------- the ground they go over
# The big one under the floor lifts the bag, and whatever lies on it. How far, in squares, and only worked out anew when it moves: other cores read this too.
const LX := -1.0; const LZ := -1.85; const LS := .05; const LW := 41; const LH := 50
var _lift := PackedFloat32Array(); var _lift_of := PackedVector4Array(); var _lift_row := 0; var _lift_new := PackedFloat32Array()
func _raise(rows: int) -> void:
	if _lift_row == 0:
		if camp.root == _lift_of: return
		_lift_of = camp.root.duplicate(); _lift_new = PackedFloat32Array(); _lift_new.resize(LW * LH)
	for k in rows:
		if _lift_of.size() > 1:
			for i in LW: _lift_new[_lift_row * LW + i] = camp.lift(LX + i * LS, LZ + _lift_row * LS)
		_lift_row += 1
		if _lift_row >= LH: _lift = _lift_new; _lift_row = 0; return
func _lift_at(x: float, z: float) -> float:
	var g := _lift; if g.is_empty() or z < LZ or z > .59 or absf(x) > .99: return 0.0
	var u := (x - LX) / LS; var v := (z - LZ) / LS; var i := int(u); var j := int(v); var k := j * LW + i; return lerpf(lerpf(g[k], g[k + 1], u - i), lerpf(g[k + LW], g[k + LW + 1], u - i), v - j)

func floor_at(x: float, z: float) -> float:
	var y := camp.flat(x, z) + _lift_at(x, z); if absf(x) < .55: var d := (z - SILL) / .05; y = maxf(y, .060 * exp(-d * d))
	return maxf(y, Camp.log_at(x, z)) if z < -2.2 else y
## Where the middle of something this thick is when it lies there and nothing is under it. In the water it swims, with its back out.
func _bed(x: float, z: float, r: float) -> float: var y := floor_at(x, z) + r * .86; return maxf(y, Camp.WATER - .004) if z < -1.9 else y

# ---------------------------------------------------------------- and over each other
# Every part of every body, by where it is. One picture after the other goes over one snake: writes down where it lies, and has a look at what is under it.
const CELL := .05; const CW := 72; const CH := 82        # from x -1.8 and z -3.4
class Book:
	var first := PackedInt32Array(); var next := PackedInt32Array(); var x := PackedFloat32Array(); var y := PackedFloat32Array(); var z := PackedFloat32Array(); var r := PackedFloat32Array(); var who := PackedInt32Array(); var nth := PackedInt32Array(); var since := PackedFloat32Array()
	func _init() -> void: first.resize(CW * CH); wipe()
	func wipe() -> void: first.fill(-1); next.clear(); who.clear(); nth.clear(); since.clear(); x.clear(); y.clear(); z.clear(); r.clear()
	func add(q: Vector3, thick: float, me: int, k: int, t: float) -> void:
		var i := int((q.x + 1.8) / CELL); var j := int((q.z + 3.4) / CELL); if q.x < -1.8 or q.z < -3.4 or i >= CW or j >= CH: return
		var c := j * CW + i; next.append(first[c]); first[c] = x.size(); x.append(q.x); y.append(q.y); z.append(q.z); r.append(thick); who.append(me); nth.append(k); since.append(t)
var _book := Book.new()                  # how it was when everybody had been looked at
var _new := Book.new()                   # and what is being written now
var _whose := 0

## How high the middle of a body has to be here: over whatever was there first. What is ahead of its nose goes over everything.
func rest(x: float, z: float, r: float, me := -1, k := 0, since := INF) -> float: return _rest(_book, x, z, r, me, k, since)
func _rest(book: Book, x: float, z: float, r: float, me: int, k: int, since: float) -> float:
	var o := _bed(x, z, r); var most := o + .085; var i := int((x + 1.8) / CELL); var j := int((z + 3.4) / CELL); if x < -1.8 or z < -3.4: return o
	for b in range(maxi(j - 1, 0), mini(j + 2, CH)):
		for a in range(maxi(i - 1, 0), mini(i + 2, CW)):
			var e := book.first[b * CW + a]
			while e >= 0:
				var dx := book.x[e] - x; var dz := book.z[e] - z; var R := book.r[e] + r; var d := dx * dx + dz * dz; var h := book.y[e]
				if d < R * R and (k - book.nth[e] > 16 if book.who[e] == me else book.since[e] < since or (book.since[e] == since and book.who[e] < me)): o = maxf(o, h + sqrt(R * R - d) * .94)
				e = book.next[e]
	return minf(o, most)          # two that climb on each other at the same time would never stop

# It is a lot to work out, so another core does it, a few snakes at a time, while the game goes on. This is what it is given, and what comes back.
class Look:
	var g: Goer; var whose := 0; var a := 0; var b := 0; var now := 0; var thick := .0; var step := .0; var head := .0; var settled := .0; var t := .0; var roam := false; var free := Vector2i.ZERO
	var pts: PackedVector3Array; var to: PackedFloat32Array; var since: PackedFloat32Array
	var goal := PackedFloat32Array()     # how high each point of its path has to be; empty if it lies well as it is
var _looks: Array[Look] = []; var _task := -1
var apart := DisplayServer.get_name() != "headless"

func _look(dt: float) -> void:
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task): return
		WorkerThreadPool.wait_for_task_completion(_task); _task = -1; _found()
	if all.is_empty(): return
	_raise(1)
	for i in clampi(roundi(dt * 72.0), 1, 4):
		_whose += 1
		if _whose >= maxi(all.size(), 14):
			if _looks.size() > 0: _whose -= 1; break          # the new picture of everybody is ready once these are in it
			_whose = 0; _book = _new; _new = Book.new()
		if _whose >= all.size(): continue
		var g := all[_whose]; var s := g.s; if not s.shown or g.state == "gone": continue
		var j := Look.new(); j.g = g; j.whose = _whose; j.a = maxi(ceili(s.head - s.long() / s.step), s.many - Snakes.LONG + 3); j.b = s.many - 1; j.now = mini(int(s.head + .06 / s.step), j.b); j.thick = s.thick(); j.step = s.step; j.head = s.head; j.settled = s.settled; j.t = _t; j.roam = g.state == "roam"; j.free = g.free
		j.pts = s.pts.duplicate(); j.to = s.to.duplicate(); j.since = g.since.duplicate(); s.same = 1 << 30; _looks.append(j)
	if _looks.is_empty(): return
	if apart: _task = WorkerThreadPool.add_task(_work.bind(_looks, _book, _new), true)
	else: _work(_looks, _book, _new); _found()
func _found() -> void:
	for j in _looks: if j.goal.size() > 0 and j.g.state == "roam": sn.sink(j.g.s, j.a, j.goal)
	_looks = []
func _exit_tree() -> void: if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task); _task = -1

## Nothing in here may touch what the game is using at the same time.
func _work(looks: Array[Look], book: Book, new: Book) -> void: for j in looks: _look_at(j, book, new)
func _look_at(j: Look, book: Book, new: Book) -> void:
	var a := j.a; var n := j.b - a + 1; var r := j.thick; var me := j.whose; if n < 5: return
	var at := PackedVector3Array(); at.resize(n)
	for i in n: var m := posmod(a + i, Snakes.LONG); var q := j.pts[m]; q.y = lerpf(q.y, j.to[m], j.settled); at[i] = q
	var k := a
	while k <= j.now:
		if k < j.free.x or k > j.free.y: new.add(at[k - a], r, me, k, j.since[posmod(k, Snakes.LONG)] if k <= j.head else j.t)
		k += 1
	if not j.roam: return
	var to := PackedFloat32Array(); to.resize(n); var hi := PackedFloat32Array(); hi.resize(n)
	for i in n: var q := at[i]; to[i] = q.y if a + i >= j.free.x and a + i <= j.free.y else _rest(book, q.x, q.z, r, me, a + i, INF if a + i > j.head + 1.0 else j.since[posmod(a + i, Snakes.LONG)])
	# in a bow over everything, as tight as it can bend, and then without corners
	var bow := .5 / (r * 3.0) * j.step * j.step; var fall := .9 * j.step
	for i in n:
		var m := to[i]
		for d in range(1, 6): var c := minf(bow * d * d, fall * d); m = maxf(m, maxf(to[maxi(i - d, 0)], to[mini(i + d, n - 1)]) - c)
		hi[i] = m
	for t in 2: for i in range(1, n - 1): hi[i] = maxf(lerpf(hi[i], (hi[i - 1] + hi[i + 1]) * .5, .5), to[i] - r * .12)
	var most := 0.0; for i in n: most = maxf(most, absf(hi[i] - at[i].y))
	if most > .0012: j.goal = hi

## Points on the ground, made into something a snake can do: up and down not too steeply, and its belly where the ground is.
func _settle(line: PackedVector3Array, r: float, from: Vector3, before: Vector3, me := -1, k0 := 0, up := Vector3.UP) -> Array:
	var n := line.size(); var y := PackedFloat32Array(); y.resize(n)
	for i in n: y[i] = rest(line[i].x, line[i].z, r, me, k0 + i)
	# over every bump in a bow as tight as its body can go, and no tighter
	var k := .5 / (r * 3.0); var hi := y.duplicate()
	for i in n:
		for j in range(maxi(i - 6, 0), mini(i + 7, n)): var d := Vector2(line[i].x - line[j].x, line[i].z - line[j].z).length(); hi[i] = maxf(hi[i], y[j] - minf(k * d * d, 1.2 * d))
	var rise := clampf((from.y - before.y) / maxf(Vector2(from.x - before.x, from.z - before.z).length(), .005), -1.2, 1.2); var gone := 0.0; var was := from
	for i in n: gone += Vector2(line[i].x - was.x, line[i].z - was.z).length(); was = line[i]; var t := clampf(gone / (r * 7.0 + .04), 0.0, 1.0); hi[i] = lerpf(maxf(from.y + rise * gone * (1.0 - .5 * t), y[i] - r * .3), hi[i], t * t * (3.0 - 2.0 * t))
	for t in 4:
		var b := from.y
		for i in n: var c := hi[mini(i + 1, n - 1)]; var v := (b + c) * .5; b = hi[i]; hi[i] = lerpf(b, v, .6)
	for i in n: line[i].y = maxf(hi[i], y[i] - r * .3)
	var u := PackedVector3Array()
	for i in n: var a := line[maxi(i - 1, 0)]; var b := line[mini(i + 1, n - 1)]; var f := (b - a).normalized(); var e := .02; var g := Vector3(clampf(-(floor_at(line[i].x + e, line[i].z) - floor_at(line[i].x - e, line[i].z)) / (2.0 * e), -.8, .8), 1.0, clampf(-(floor_at(line[i].x, line[i].z + e) - floor_at(line[i].x, line[i].z - e)) / (2.0 * e), -.8, .8)).normalized(); up -= f * up.dot(f); g -= f * g.dot(f); up = (up.normalized() + g * .22).normalized(); u.append(up)
	return [line, u]

# ---------------------------------------------------------------- coming in
## One more. It starts out in the grass, where you cannot see it.
func come(kind: String, skin: String, size: float, pace: float, out := Vector2(INF, 0), aim := Vector2(INF, 0)) -> Goer:
	var s := sn.add(kind, skin, size); var g := _goer(s, pace); g.pace = pace; g.lick = _r.randf_range(0, 3); g.bend = _r.randf() * TAU; g.curl = _r.randf_range(.6, .95)
	if out.x == INF: out = Vector2(_r.randf_range(.35, 1.15) * (1.0 if _r.randf() < .5 else -1.0), _r.randf_range(-3.3, -2.7))
	var far := out + Vector2(signf(out.x) * .5, -1.0).normalized() * (s.long() + .3); var L := PackedVector3Array()
	for i in 24: var q := far.lerp(out, i / 23.0) + Vector2(sin(i * .9), 0) * .06; L.append(Vector3(q.x, _bed(q.x, q.y, s.thick()), q.y))
	sn.lay(s, L); g.over = _r.randf() < .36; g.side = 1.0 if _r.randf() < .5 else -1.0; g.way = atan2(-1.78 - out.y, -out.x); g.aim = Vector2(_r.randf_range(-.26, .26), -1.70); if aim.x < INF: g.over = true
	g.set_meta("then", aim if aim.x < INF else _warm(g)); all.append(g); return g
## One that somebody else has put somewhere.
func _goer(s: Snakes.Snake, pace: float) -> Goer: var g := Goer.new(); g.s = s; g.usual = pace; g.want = pace; g.since.resize(Snakes.LONG); g.since.fill(_t); return g
func own(s: Snakes.Snake, pace: float) -> Goer: var g := _goer(s, pace); g.state = "led"; g.lick = _r.randf_range(0, 2); all.append(g); return g
## Where it is warm: along the bag, on both sides of you, and for some of them on your legs.
func _warm(g: Goer) -> Vector2:
	if g.over: g.over = _r.randf() < .72
	elif _r.randf() < .22: g.over = true
	var best := Vector2.ZERO; var least := INF
	for k in 5:
		var q := Vector2(_r.randf_range(-.24, .24), _r.randf_range(-1.30, -.60)) if g.over else Vector2(g.side * _r.randf_range(.38, .66), _r.randf_range(-1.60, .10)); var n := _many_at(q) + _r.randf() * 2.0
		if n < least: least = n; best = q
	return best
## How much lies round here already.
func _many_at(q: Vector2) -> float:
	var n := 0; var i := int((q.x + 1.8) / CELL); var j := int((q.y + 3.4) / CELL)
	for b in range(maxi(j - 2, 0), mini(j + 3, CH)):
		for a in range(maxi(i - 2, 0), mini(i + 3, CW)):
			var e := _book.first[b * CW + a]
			while e >= 0: n += 1; e = _book.next[e]
	return n

func _roam(g: Goer) -> void:
	var s := g.s; var last := s._p(s.many - 2); var before := s._p(s.many - 4); var L := PackedVector3Array(); var q := Vector2(last.x, last.z); var step := .034; var wave := .22 * s.size; var going := atan2(last.z - before.z, last.x - before.x); var n := 8 if g.state == "roam" else 22
	for i in n:
		var to := g.aim - q; if to.length() < .13: _next(g); to = g.aim - q
		if g.state == "gone": break
		g.way += clampf(angle_difference(g.way, to.angle()), -1.0, 1.0) * (.16 if g.state == "roam" else .30); g.bend += step / wave * TAU * .5
		var h := g.way + g.curl * sin(g.bend); var push := Vector2.ZERO
		if q.y > SILL + .02:
			push = Vector2(-signf(q.x) * smoothstep(.56, .70, absf(q.x)), -smoothstep(-.34, -.20, q.y))
			if not g.over and q.y > -1.60: var w := lerpf(.10, .37, smoothstep(-1.60, -1.25, q.y)); var by := signf(q.x) if absf(q.x) > .06 else g.side; push.x += by * smoothstep(w + .06, w - .02, absf(q.x)) * 1.2          # round the bag
			elif g.over: push.x += (signf(q.x) if absf(q.x) > .02 else g.side) * smoothstep(-.60, -.48, q.y) * smoothstep(.34, .22, absf(q.x))          # and not into where it is open
		elif q.y > SILL - .22: push.x = -signf(q.x) * smoothstep(.30, .42, absf(q.x))
		if push.length() > .01: h = Vector2.from_angle(h).lerp(push.normalized(), minf(push.length(), 1.0) * .9).angle()
		if q.y > SILL: # over one is all right, but round it is easier, and three on top of each other is enough
			var here := _pile(g, q, h); if here > .012: var l := _pile(g, q, h - .75); var m := _pile(g, q, h + .75); if minf(l, m) < here - .006: h += (-.75 if l < m else .75) * smoothstep(.008, .045, here)
		var most := minf(.36, step / (s.thick() * 2.6)); going += clampf(angle_difference(going, h), -most, most); var c := q + Vector2.from_angle(going) * step
		q = c; L.append(Vector3(q.x, 0, q.y))
	if L.size() < 2: return
	var e := _settle(L, s.thick(), last, before, all.find(g), s.many, s.ups[posmod(s.many - 2, Snakes.LONG)]); sn.on(s, e[0], e[1])
## How high it would have to climb if it went that way.
func _pile(g: Goer, q: Vector2, h: float) -> float:
	var o := 0.0; var r := g.s.thick(); for k in 2: var c := q + Vector2.from_angle(h) * (.05 + .06 * k); o = maxf(o, rest(c.x, c.y, r) - _bed(c.x, c.y, r))
	return o
func _next(g: Goer) -> void:
	if g.state == "flee":
		if g.aim.y > -2.0: g.aim = Vector2(_r.randf_range(.8, 1.7) * (1.0 if _r.randf() < .5 else -1.0), -3.0)
		else: g.aim = g.aim + Vector2(signf(g.aim.x) * .5, -1.6); if g.aim.y < -5.5: g.state = "gone"
		return
	if g.has_meta("then"): g.aim = g.get_meta("then"); g.remove_meta("then"); return
	g.aim = _warm(g)

## Everything out, by the door.
func flee(pace := 1.0) -> void:
	stopped = false
	for g in all:
		if g.state == "gone": continue
		sn.halt(g.s); g.state = "flee"; g.curl = .55; g.usual = pace * _r.randf_range(.8, 1.5); g.want = g.usual; g.stay = _r.randf_range(0.0, .5); g.calm = 0.0; g.s.looks = 0.0; var a := g.s.at(); g.aim = Vector2(_r.randf_range(-.28, .28), -1.86) if a.z > SILL else Vector2(_r.randf_range(.8, 1.7) * (1.0 if a.x > 0.0 else -1.0), -3.2); g.way = atan2(g.aim.y - a.z, g.aim.x - a.x) + _r.randf_range(-.6, .6)

# ---------------------------------------------------------------- over your hands
## Where it lies on a hand: on top, whichever side of it that is.
static func top_of(h: Hand) -> Vector3: return h.palm() + Vector3(0, .017, 0)
func over(g: Goer, h: Hand, leave := Vector3.INF) -> void:
	var s := g.s; sn.halt(s); var a := s._p(s.many - 2); var r := s.thick(); var c := top_of(h) + Vector3(0, r * .9, 0); var d := Vector3(c.x - a.x, 0, c.z - a.z); if d.length() < .05: d = Vector3(.05, 0, 0)
	# across it, from one side to the other: lengthwise it would come out where your wrist ends
	var f := d.normalized();
	var side := Vector3(h.frame().basis.x.x, 0, h.frame().basis.x.z); if side.length() > .3: side = side.normalized(); f = (side * (1.0 if side.dot(f) >= 0.0 else -1.0) + f * .25).normalized()
	var from := c - f * .085; var to := c + f * .090; var L := PackedVector3Array(); var gap := a.distance_to(from); var n := maxi(int(gap / .05), 1)
	var h0 := (a - s._p(s.many - 4)); h0.y = 0.0; h0 = h0.normalized() * minf(gap, .35)
	for i in range(1, n): var t := float(i) / n; var q := a.bezier_interpolate(a + h0 * .42, from - f * minf(gap, .35) * .42, from, t); q.y = maxf(lerpf(a.y, from.y - .030, t * t), floor_at(q.x, q.z) + r * .86); L.append(q)
	L.append_array([from - Vector3(0, .016, 0), c - f * .042, c, c + f * .045, to - Vector3(0, .018, 0)])
	if leave == Vector3.INF:
		var q := to; for i in 6: q += f * .035; q.y = maxf(q.y - .034, floor_at(q.x, q.z) + r * .86); L.append(q)
	var many := s.many; sn.on(s, L); g.free = Vector2i(many - 1, s.many + 2); var best := INF
	for i in range(many - 1, s.many): var e := s._p(i).distance_to(c); if e < best: best = e; g.at = i
	g.hand = h; g.base = h.palm(); g.off = Vector3.ZERO; g.slipped = false; g.way = atan2(f.z, f.x)

func _held(g: Goer, dt: float) -> void:
	var s := g.s; if g.hand == null: return
	var past := (s.head - g.at) * s.step; var on := past > -.04 and past < s.long() + .05
	if past > s.long() + .05: g.hand = null; g.rest = 9.0; s.held[0] = Vector4.ZERO; return
	var to := g.hand.palm() - g.base; if not g.slipped and (not g.hand.seen or to.length() > .24 or g.hand.speed > 1.5):
		g.slipped = true; if on: Snd.play("sn_drop%d" % (randi() % 3), g.base, -13.0, "World", .5, 1.4)
	if g.slipped: var y := floor_at(g.base.x, g.base.z) + s.thick() * .86 - (g.base.y + .017 + s.thick()); to = Vector3(0, minf(y, 0.0), 0)
	g.off = g.off.lerp(to, 1.0 - exp(-dt * (7.0 if g.slipped else 30.0))); s.held[0] = Vector4(g.at, .15 / s.step, 1.0, 0.0); s.held[1] = g.off
	if on and not g.slipped and g.pace > .01:
		g.hand.buzz(.07 + .07 * absf(sin(past * 90.0)) + (.10 if absf(past) < .03 else 0.0) + 2.0 * s.thick(), .03)
func _look_for_hands(g: Goer) -> void:
	if not crossing or g.state != "roam" or g.hand or g.rest > 0.0 or g.s.at().z < SILL + .1: return
	var a := g.s.at()
	for h in p.hands:
		if not h.seen: continue
		var c := h.palm(); var d := Vector2(c.x - a.x, c.z - a.z).length(); if d > .34 or d < .10 or c.y > floor_at(c.x, c.z) + .22 or c.z > -.02 or absf(c.x) > .66: continue
		var n := 0; for o in all: if o.hand == h: n += 1
		if n < 3: over(g, h); return

# ---------------------------------------------------------------- and all of it, every picture
func _process(dt: float) -> void:
	_t += dt; busy = 0.0; if not stopped: _look(dt)
	var ease_ := 1.0 - exp(-dt * 8.0); var planned := 0
	for g in all:
		var s := g.s; if not s.shown: continue
		g.rest -= dt; g.stay -= dt
		if g.state == "roam": g.calm -= dt; if g.calm <= 0.0: g.calm = _r.randf_range(1.2, 5.0); g.want = g.usual * (_r.randf_range(.55, 1.35) if _r.randf() > .22 or g.hand else .06)
		var want := 0.0 if stopped or g.stay > 0.0 else g.want; g.pace = move_toward(g.pace, want, dt * (.9 if g.state != "flee" else 4.0))
		if g.state in ["roam", "flee"] and s.left() < .30 and (planned == 0 or (planned < 2 if g.state == "flee" else s.left() < .10)): planned += 1; _roam(g)          # one of them in one picture, the others can wait for the next
		if not stopped and fmod(_t + s.row * .37, 1.0) < dt: _look_for_hands(g)
		s.head = minf(s.head + g.pace * dt / s.step, s.many - 2.01)
		if g.stamped < s.head - Snakes.LONG or g.stamped > s.many: g.stamped = int(s.head) - 1
		while g.stamped < int(s.head): g.stamped += 1; g.since[posmod(g.stamped, Snakes.LONG)] = _t
		_held(g, dt); busy += g.pace * s.size
		if not stopped: s.settled += (1.0 - s.settled) * ease_
		if g.state == "roam" and not stopped and g.hand == null and not g.neck: var a := s.at(); var wet := 1.0 if a.z < -2.3 and a.y < Camp.WATER + .05 else 0.0; s.reach = .20; s.lift = s.lift.lerp(Vector3(0, .034 * wet, 0), 1.0 - exp(-dt * 3.0))          # it holds its head out of the water
		if g.neck: s.held[2] = Vector4(g.neck_at, .34 / s.step, 1.0, 0.0); s.held[3] = s.held[3].lerp((p.eye() - g.neck_base).limit_length(.30), 1.0 - exp(-dt * 24.0)); if (s.head - g.neck_at) * s.step > s.long() + .3: g.neck = false; s.held[2] = Vector4.ZERO
		if g.state == "led" and g.ends.is_valid() and s.left() < .02: var c := g.ends; g.ends = Callable(); c.call()
		if g.state == "gone" and s.left() < .05: s.shown = false
		# they taste the air: out, up and down, and in again
		g.lick -= dt; if g.lick < -.55: g.lick = _r.randf_range(.8, 3.4) if not stopped else 9.0
		s.tongue = smoothstep(0.0, -.10, g.lick) * smoothstep(-.55, -.42, g.lick); s.flick = _t * 34.0
