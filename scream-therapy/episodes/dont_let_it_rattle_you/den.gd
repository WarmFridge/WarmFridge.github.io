class_name Den
extends Node
## Where the small ones go, and when. snakes.gd can lay a snake along a path; this makes the path.

const GRID := .025; const GW := 65; const GH := 99
const SILL := -1.78                      # the lower edge of the door, and it is as high as your wrist is thick

var camp: Camp
var sn: Snakes
var p: Player
var all: Array[Goer] = []
var stopped := false                     # they have all heard it
var crossing := true                     # they may go over your hands
var busy := 0.0                          # how much is moving, for the sound of it
var _high := PackedFloat32Array()        # how high the ones that lie there already are, and until when
var _till := PackedFloat32Array()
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

func setup(c: Camp, q: Snakes, player: Player) -> void: camp = c; sn = q; p = player; _high.resize(GW * GH); _till.resize(GW * GH); _r.seed = 11

# ---------------------------------------------------------------- the ground they go over
func _cell(x: float, z: float) -> int: var i := roundi((x + .80) / GRID); var j := roundi((z + 1.80) / GRID); return j * GW + i if i >= 0 and i < GW and j >= 0 and j < GH else -1
func floor_at(x: float, z: float) -> float:
	var y := camp.ground(x, z); if absf(x) < .55: var d := (z - SILL) / .05; y = maxf(y, .060 * exp(-d * d))
	return y
func _top(x: float, z: float) -> float:
	var y := floor_at(x, z); var c := _cell(x, z); if c < 0 or _till[c] < _t: return y
	return maxf(y, minf(_high[c], y + .10))
func _mark(q: Vector3, r: float, sec: float) -> void:
	var n := ceili(r / GRID)
	for a in range(-n, n + 1):
		for b in range(-n, n + 1): var c := _cell(q.x + a * GRID, q.z + b * GRID); if c >= 0 and (a * a + b * b) * GRID * GRID <= r * r * 1.4: _high[c] = maxf(q.y + r * .8, _high[c] if _till[c] >= _t else -9.0); _till[c] = maxf(_till[c], _t + sec)

## Points on the ground, made into something a snake can do: up and down not too steeply, and its belly where the ground is.
func _settle(line: PackedVector3Array, r: float, from: Vector3, before: Vector3) -> Array:
	var n := line.size(); var y := PackedFloat32Array(); y.resize(n)
	for i in n: y[i] = _top(line[i].x, line[i].z) + r * .86
	# over every bump in a bow as tight as its body can go, and no tighter
	var k := .5 / (r * 3.0); var hi := y.duplicate()
	for i in n:
		for j in range(maxi(i - 6, 0), mini(i + 7, n)): var d := Vector2(line[i].x - line[j].x, line[i].z - line[j].z).length(); hi[i] = maxf(hi[i], y[j] - minf(k * d * d, 1.2 * d))
	var rise := clampf((from.y - before.y) / maxf(Vector2(from.x - before.x, from.z - before.z).length(), .005), -1.2, 1.2); var gone := 0.0; var was := from
	for i in n: gone += Vector2(line[i].x - was.x, line[i].z - was.z).length(); was = line[i]; var t := clampf(gone / (r * 7.0 + .04), 0.0, 1.0); hi[i] = lerpf(maxf(from.y + rise * gone * (1.0 - .5 * t), y[i] - r * .3), hi[i], t * t * (3.0 - 2.0 * t))
	for t in 4:
		var b := from.y
		for i in n: var c := hi[mini(i + 1, n - 1)]; var v := (b + c) * .5; b = hi[i]; hi[i] = lerpf(b, v, .6)
	for i in n: line[i].y = hi[i]
	var u := PackedVector3Array()
	for i in n: var a := line[maxi(i - 1, 0)]; var b := line[mini(i + 1, n - 1)]; var f := (b - a).normalized(); var e := .02; var g := Vector3(-(camp.ground(line[i].x + e, line[i].z) - camp.ground(line[i].x - e, line[i].z)) / (2.0 * e), 1.0, -(camp.ground(line[i].x, line[i].z + e) - camp.ground(line[i].x, line[i].z - e)) / (2.0 * e)).limit_length(2.0); u.append((g - f * g.dot(f)).normalized())
	return [line, u]

# ---------------------------------------------------------------- coming in
## One more. It starts out in the grass, where you cannot see it.
func come(kind: String, skin: String, size: float, pace: float, out := Vector2(INF, 0), aim := Vector2(INF, 0)) -> Goer:
	var s := sn.add(kind, skin, size); var g := Goer.new(); g.s = s; g.usual = pace; g.want = pace; g.pace = pace; g.lick = _r.randf_range(0, 3); g.bend = _r.randf() * TAU; g.curl = _r.randf_range(.6, .95)
	if out.x == INF: out = Vector2(_r.randf_range(.35, 1.15) * (1.0 if _r.randf() < .5 else -1.0), _r.randf_range(-3.3, -2.7))
	var far := out + Vector2(signf(out.x) * .5, -1.0).normalized() * (s.long() + .3); var L := PackedVector3Array()
	for i in 24: var q := far.lerp(out, i / 23.0) + Vector2(sin(i * .9), 0) * .06; L.append(Vector3(q.x, floor_at(q.x, q.y) + s.thick() * .86, q.y))
	sn.lay(s, L); g.way = atan2(-1.78 - out.y, -out.x); g.aim = Vector2(_r.randf_range(-.26, .26), -1.70); g.set_meta("then", aim if aim.x < INF else _warm()); all.append(g); return g
## One that somebody else has put somewhere.
func own(s: Snakes.Snake, pace: float) -> Goer: var g := Goer.new(); g.s = s; g.usual = pace; g.want = pace; g.pace = 0.0; g.state = "led"; g.lick = _r.randf_range(0, 2); all.append(g); return g
func _warm() -> Vector2: return Vector2(_r.randf_range(-.24, .24), _r.randf_range(-1.0, -.22)) if _r.randf() < .68 else Vector2(_r.randf_range(-.66, .66), _r.randf_range(-1.62, -.20))

func _roam(g: Goer) -> void:
	var s := g.s; var last := s._p(s.many - 2); var before := s._p(s.many - 4); var L := PackedVector3Array(); var q := Vector2(last.x, last.z); var step := .034; var wave := .22 * s.size; var going := atan2(last.z - before.z, last.x - before.x); var n := 14 if g.state == "roam" else 22
	for i in n:
		var to := g.aim - q; if to.length() < .13: _next(g); to = g.aim - q
		if g.state == "gone": break
		g.way += clampf(angle_difference(g.way, to.angle()), -1.0, 1.0) * (.16 if g.state == "roam" else .30); g.bend += step / wave * TAU * .5
		var h := g.way + g.curl * sin(g.bend); var push := Vector2.ZERO
		if q.y > SILL + .02: push = Vector2(-signf(q.x) * smoothstep(.56, .70, absf(q.x)), -smoothstep(-.34, -.20, q.y))
		elif q.y > SILL - .22: push.x = -signf(q.x) * smoothstep(.30, .42, absf(q.x))
		if push.length() > .01: h = Vector2.from_angle(h).lerp(push.normalized(), minf(push.length(), 1.0) * .9).angle()
		var most := minf(.36, step / (s.thick() * 2.6)); going += clampf(angle_difference(going, h), -most, most); var c := q + Vector2.from_angle(going) * step
		q = c; L.append(Vector3(q.x, 0, q.y))
	if L.size() < 2: return
	var e := _settle(L, s.thick(), last, before); sn.on(s, e[0], e[1]); var sec := s.long() / maxf(g.usual, .03); for v in e[0]: if v.z > -1.80: _mark(v, s.thick(), sec)
func _next(g: Goer) -> void:
	if g.state == "flee":
		if g.aim.y > -2.0: g.aim = Vector2(_r.randf_range(.8, 1.7) * (1.0 if _r.randf() < .5 else -1.0), -3.0)
		else: g.aim = g.aim + Vector2(signf(g.aim.x) * .5, -1.6); if g.aim.y < -5.5: g.state = "gone"
		return
	if g.has_meta("then"): g.aim = g.get_meta("then"); g.remove_meta("then"); return
	g.aim = _warm()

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
	var many := s.many; sn.on(s, L); var best := INF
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
	_t += dt; busy = 0.0
	for g in all:
		var s := g.s; if not s.shown: continue
		g.rest -= dt; g.stay -= dt
		if g.state == "roam": g.calm -= dt; if g.calm <= 0.0: g.calm = _r.randf_range(1.2, 5.0); g.want = g.usual * (_r.randf_range(.55, 1.35) if _r.randf() > .22 or g.hand else .06)
		var want := 0.0 if stopped or g.stay > 0.0 else g.want; g.pace = move_toward(g.pace, want, dt * (.9 if g.state != "flee" else 4.0))
		if g.state in ["roam", "flee"] and s.left() < .30: _roam(g)
		if not stopped and fmod(_t + s.row * .37, 1.0) < dt: _look_for_hands(g)
		s.head = minf(s.head + g.pace * dt / s.step, s.many - 2.01); _held(g, dt); busy += g.pace * s.size
		if g.neck: s.held[2] = Vector4(g.neck_at, .34 / s.step, 1.0, 0.0); s.held[3] = s.held[3].lerp((p.eye() - g.neck_base).limit_length(.30), 1.0 - exp(-dt * 24.0)); if (s.head - g.neck_at) * s.step > s.long() + .3: g.neck = false; s.held[2] = Vector4.ZERO
		if g.state == "led" and g.ends.is_valid() and s.left() < .02: var c := g.ends; g.ends = Callable(); c.call()
		if g.state == "gone" and s.left() < .05: s.shown = false
		# they taste the air: out, up and down, and in again
		g.lick -= dt; if g.lick < -.55: g.lick = _r.randf_range(.8, 3.4) if not stopped else 9.0
		s.tongue = smoothstep(0.0, -.10, g.lick) * smoothstep(-.55, -.42, g.lick); s.flick = _t * 34.0
