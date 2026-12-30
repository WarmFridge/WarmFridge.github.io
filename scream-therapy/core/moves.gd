class_name Moves
## How people move. The numbers in here were measured on real people (the motion capture database of Carnegie Mellon University, mocap.cs.cmu.edu, free to use:
## 142_07 and 137_33 old people walking, 111_34 and 113_25 women walking slowly, 113_15, 114_06 and 143_18 sitting down and getting up, 18_08, 19_08 and 139_25 talking with
## their hands, 79_23 and 80_15 putting something round their shoulders) and brought down to a few curves. Nothing in here knows about a skeleton: it hands out places, angles and times.

const FALL := 3.4                                # how quickly a body tips over that is not above its feet: sqrt(9.81 / .85)
const HEEL := Vector3(0, 0, -.045)               # what a shoe lands on
const BALL := Vector3(0, .012, .120)             # what it rolls over when the heel comes up
const TOE := Vector3(0, .029, .160)              # and then, further than BEND, over this
const FLAT := .073                               # how it is tipped when it stands on the floor
const BEND := .40
const EARLY := .30                              # and how much of that before the other foot has come down
const STEP := .45                                # length of a step at one metre a second. It grows with the root of the speed
const APART := .150                              # between her feet when she walks
const BESIDE := .184                             # and when she stands
const TOES_OUT := .13

# Ten equal pieces of a step through the air: how far the foot has come, the heel up, the toes up, and how high it is carried
const FAR: Array[float] = [0.0, .050, .130, .232, .352, .482, .614, .748, .866, .955, 1.0]
const HEEL_UP: Array[float] = [.88, .985, .98, .89, .74, .52, .27, .07, .0, .0, .0]
const TOES_UP: Array[float] = [.0, .0, .0, .0, .0, .0, .0, .10, .55, .93, 1.0]
const CLEAR: Array[float] = [.0, .30, .62, .86, .98, 1.0, .98, .90, .72, .38, .0]
# Sitting down and getting up, twenty pieces: how far the trunk is bent forward, how far the hips are down and how far back
const DOWN_BEND: Array[float] = [.0, .04, .13, .26, .42, .58, .73, .86, .95, 1.0, .98, .90, .77, .60, .43, .27, .15, .07, .02, .0, .0]
const DOWN_LOW: Array[float] = [.0, .0, .0, .0, .005, .02, .05, .11, .21, .35, .52, .69, .84, .94, .985, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
const DOWN_BACK: Array[float] = [.0, .0, .02, .05, .10, .17, .26, .37, .49, .62, .74, .85, .93, .98, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
const UP_BEND: Array[float] = [.0, .06, .19, .37, .57, .76, .91, .99, 1.0, .96, .88, .77, .65, .52, .39, .28, .18, .10, .04, .01, .0]
const UP_LOW: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0, .995, .97, .91, .81, .68, .54, .40, .28, .18, .10, .05, .02, .005, .0, .0, .0]
const UP_BACK: Array[float] = [1.0, 1.0, 1.0, .995, .98, .95, .90, .83, .73, .61, .49, .37, .27, .18, .11, .06, .03, .01, .0, .0, .0]

## A curve of equal pieces, without corners in it.
static func curve(c: Array[float], u: float) -> float:
	var n := c.size() - 1; var f := clampf(u, 0.0, 1.0) * n; var i := mini(int(f), n - 1); f -= i; var a := c[maxi(i - 1, 0)]; var b := c[i]; var d := c[i + 1]; var e := c[mini(i + 2, n)]
	return b + .5 * f * (d - a + f * (2.0 * a - 5.0 * b + 4.0 * d - e + f * (3.0 * (b - d) + e - a)))
## From nothing to all of it the way a hand goes: slow, quick in the middle, slow.
static func soft(u: float) -> float: u = clampf(u, 0.0, 1.0); return u * u * u * (10.0 - 15.0 * u + 6.0 * u * u)
## Up and back down again, without a corner anywhere.
static func bell(u: float) -> float: var s := sin(PI * clampf(u, 0.0, 1.0)); return s * s
## How long a hand takes for a way of so many metres, when nobody is in a hurry.
static func takes(far: float) -> float: return clampf(.46 + 1.05 * far, .46, 1.25)
static func flat(v: Vector3) -> Vector2: return Vector2(v.x, v.z)
static func ahead(yaw: float) -> Vector2: return Vector2(sin(yaw), cos(yaw))
static func left_of(yaw: float) -> Vector2: return Vector2(cos(yaw), -sin(yaw))

## Something with weight: it starts slowly, is quickest in the middle and arrives slowly, wherever it is sent in the meantime, at any frame rate.
class Ease:
	var x := 0.0
	var v := 0.0
	var _m := 0.0
	var _mv := 0.0
	func go(to: float, quick: float, dt: float, now := false) -> float:
		if now: x = to; _m = to; v = 0.0; _mv = 0.0; return x
		var e := exp(-quick * dt); var y := _m - to; var k := (_mv + quick * y) * dt; _mv = (_mv - quick * k) * e; _m = to + (y + k) * e
		y = x - _m; k = (v + quick * y) * dt; v = (v - quick * k) * e; x = _m + (y + k) * e; return x

## The same for a place.
class Drift:
	var x := Vector3.ZERO
	var v := Vector3.ZERO
	var _m := Vector3.ZERO
	var _mv := Vector3.ZERO
	func go(to: Vector3, quick: float, dt: float, now := false) -> Vector3:
		if now: x = to; _m = to; v = Vector3.ZERO; _mv = Vector3.ZERO; return x
		var e := exp(-quick * dt); var y := _m - to; var k := (_mv + quick * y) * dt; _mv = (_mv - quick * k) * e; _m = to + (y + k) * e
		y = x - _m; k = (v + quick * y) * dt; v = (v - quick * k) * e; x = _m + (y + k) * e; return x

## What is left of the way when a hand has been sent somewhere else. The place it is going to may move: this only fades out what it was away from it,
## with the speed it had, so that it never starts or stops with a jerk. A little to one side, because no hand goes in a straight line.
class Glide:
	var x0 := Vector3.ZERO
	var v0 := Vector3.ZERO
	var bow := Vector3.ZERO
	var t := 1.0
	var sec := 1.0
	func start(off: Vector3, vel: Vector3, takes_: float, aside := Vector3.ZERO) -> void: x0 = off; v0 = vel; sec = maxf(takes_, .05); t = 0.0; bow = aside
	func on(dt: float) -> Vector3:
		if t >= sec: return Vector3.ZERO
		t += dt; var u := t / sec
		if u >= 1.0: t = sec; return Vector3.ZERO
		var u2 := u * u; var u3 := u2 * u; return x0 * (1.0 - u3 * (10.0 - 15.0 * u + 6.0 * u2)) + v0 * (sec * u * (1.0 - u2 * (6.0 - 8.0 * u + 3.0 * u2))) + bow * (16.0 * u2 * (1.0 - u) * (1.0 - u))
	func done() -> bool: return t >= sec

## Where an elbow goes by itself, for a hand that is so far from its shoulder (in lengths of the arm; x out to the side, y up, z forward). Measured on people who were talking.
static func elbow(d: Vector3) -> Vector3: return Vector3(.565 - .516 * d.x + .579 * d.y + .340 * d.z, -.177 - .154 * d.x - .196 * d.y - .951 * d.z, -.052 - .732 * d.x + .905 * d.y - .074 * d.z)

## What the rest of the body does in the course of two steps. phase is 0 when the left heel comes down and .5 when the right one does; all of it in radians and metres, for her left.
class Gait:
	var hips_yaw := 0.0
	var hips_roll := 0.0
	var chest_yaw := 0.0
	var side := 0.0
	var bend := 0.0
	var up := 0.0
	var arm := [0.0, 0.0]
	var fore := [0.0, 0.0]
	func at(phase: float, much: float) -> void:
		var a := TAU * phase; var c := cos(a); var s := sin(a); var c2 := c * c - s * s; var s2 := 2.0 * c * s
		hips_yaw = (-.038 * c - .044 * s) * much; hips_roll = (-.038 * c + .022 * s) * much; chest_yaw = (.034 * c - .018 * s) * much; side = (-.021 * c + .050 * s) * much
		bend = (.008 * c2 - .009 * s2) * much; up = (-.0045 * c2 - .0058 * s2) * much
		var w := (-.098 * c + .057 * s) * much; arm[0] = w; arm[1] = -w; var e := (.024 * c2 - .025 * s2) * much; var f := (-.040 * c - .012 * s) * much; fore[0] = e + f; fore[1] = e - f

## Her feet. A whole way is laid out in steps beforehand, and her weight goes over them like something that would fall over if it did not: that is where the sway,
## the leaning over before the first step and the settling after the last one come from. A foot that stands, stands.
class Steps:
	var foot: Array[Vector2] = [Vector2(.092, 0), Vector2(-.092, 0)]
	var yaw: Array[float] = [TOES_OUT, -TOES_OUT]
	var at := Vector2.ZERO                       # where her weight is over the floor
	var facing := 0.0
	var weight := 0.0                            # standing: 1 all of it on her left leg, -1 on her right
	var much := 0.0                              # how much she is walking, 0 to 1
	var phase := 0.0
	var landed := -1                             # the foot that has come down in this very moment
	var arrived := false                         # and this was the last one, and she stands
	var speed := 0.0
	var _side := PackedInt32Array()
	var _to := PackedVector2Array()
	var _yaw := PackedFloat32Array()
	var _sec := PackedFloat32Array()
	var _far := PackedFloat32Array()
	var _under := PackedVector2Array()           # what holds her up, at the beginning and at the end of every piece: both feet, one foot, both feet...
	var _long := PackedFloat32Array()
	var _tip := PackedVector2Array()             # and where her weight has to be heading for at the end of it
	var _k := -1
	var _t := 0.0
	var _from := Vector2.ZERO
	var _from_yaw := 0.0
	var _off := Vector2.ZERO
	var _was := Vector2.ZERO
	var _w := Ease.new()
	var _much := Ease.new()
	var _v := Vector2.ZERO

	func put(where: Vector2, turned: float) -> void:
		_drop(0); _k = -1; at = where; facing = turned; weight = 0.0; much = 0.0; _w.go(0.0, 1.0, 0.0, true); _much.go(0.0, 1.0, 0.0, true); _off = Vector2.ZERO; _was = where; landed = -1; arrived = false; speed = 0.0
		for i in 2: var o := 1.0 if i == 0 else -1.0; foot[i] = where + Moves.left_of(turned) * BESIDE * .5 * o; yaw[i] = turned + TOES_OUT * o
	func carry(by: Transform2D, turned: float) -> void:
		for i in 2: foot[i] = by * foot[i]; yaw[i] += turned
		at = by * at; _was = by * _was; facing += turned
		if _k >= 0: _k = -1; _drop(0); _off = Vector2.ZERO
	func walking() -> bool: return _k >= 0
	func middle() -> Vector2: return (foot[0] + foot[1]) * .5
	## And between them when she has come to the end of her way.
	func ends() -> Vector2:
		var a := foot[0]; var b := foot[1]
		for j in range(_k, _side.size()) if _k >= 0 else []:
			if _side[j] == 0: a = _to[j]
			else: b = _to[j]
		return (a + b) * .5
	func _drop(from: int) -> void: _side.resize(from); _to.resize(from); _yaw.resize(from); _sec.resize(from); _far.resize(from)
	## Where she will stand when the step she is in the middle of is over, and with which foot the next one begins.
	func _begin() -> Array:
		if _k >= _side.size(): _k = -1
		if _k < 0: _drop(0); return [foot[0], foot[1], yaw[0], yaw[1], -1]
		_drop(_k + 1); var a: Array = [foot[0], foot[1], yaw[0], yaw[1], 1 - _side[_k]]; a[_side[_k]] = _to[_k]; a[2 + _side[_k]] = _yaw[_k]; return a
	func _add(i: int, p: Vector2, turned: float, sec: float, from: Vector2) -> void: _side.append(i); _to.append(p); _yaw.append(turned + (TOES_OUT if i == 0 else -TOES_OUT)); _sec.append(sec); _far.append(from.distance_to(p))

	## Along these points, and at the end she faces that way (NAN: the way she came).
	func walk(points: PackedVector2Array, quick: float, end_yaw := NAN) -> float:
		var b := _begin(); var mid: Vector2 = (b[0] + b[1]) * .5; var y: float = _mean(b[2], b[3]); var way := PackedVector2Array([mid]); var sum := PackedFloat32Array([0.0])
		for p in points: if p.distance_to(way[-1]) > .02: sum.append(sum[-1] + p.distance_to(way[-1])); way.append(p)
		var all := sum[-1]; if all < .10: return place(way[-1], y if is_nan(end_yaw) else end_yaw)
		var long := STEP * sqrt(clampf(quick, .15, 1.4)); var sec := long / clampf(quick, .15, 1.4); var n := maxi(1, roundi(all / long + .10)); long = all / (n if n == 1 else n - .18); var s := 0.0; var i: int = b[4]; var feet: Array = [b[0], b[1]]; var turn := 0.0; var first := true
		for _j in 90:
			var goal := _tangent(way, sum, minf(s + long * .8, all)); if s >= all - .01 and not is_nan(end_yaw): goal = end_yaw
			turn = wrapf(goal - y, -PI, PI); if i < 0: i = (0 if turn > 0.0 else 1) if absf(turn) > .12 else (0 if weight < 0.0 else 1)
			if s >= all - .01 and absf(turn) < .03: break
			var here := s >= all - .01; var most := (.74 if here else .62) if (turn > 0.0) == (i == 0) else (.46 if here else .38); var now := clampf(turn, -most, most); y += now; var rest := absf(turn - now); var on := smoothstep(1.25, .25, rest) * (.82 if first and n > 1 else 1.0); if s >= all - .01: on = 0.0
			s = minf(s + long * on, all); if all - s < long * .22: s = all
			var p := _spot(way, sum, s) + Moves.left_of(y) * (APART if on > .3 else BESIDE) * (.5 if i == 0 else -.5); _add(i, p, y, sec * (1.0 if on > .3 else .92), feet[i]); feet[i] = p; i = 1 - i; first = false
		if i < 0: i = 0
		_add(i, _spot(way, sum, all) + Moves.left_of(y) * BESIDE * (.5 if i == 0 else -.5), y, sec * 1.02, feet[i])                       # and the other foot beside it
		return _lay()
	## A few small steps to a place nearby, whichever way it is, turning as she goes.
	func place(where: Vector2, turned: float) -> float:
		var b := _begin(); var mid: Vector2 = (b[0] + b[1]) * .5; var y: float = _mean(b[2], b[3]); var i: int = b[4]; var feet: Array = [b[0], b[1]]; var turned_: Array = [b[2], b[3]]; var there := 0
		for _j in 80:
			var turn := wrapf(turned - y, -PI, PI); var gap := where - mid
			if i < 0: var out := gap.dot(Moves.left_of(y)); i = (0 if turn > 0.0 else 1) if absf(turn) > .10 else ((0 if out > 0.0 else 1) if absf(out) > .03 else (0 if weight < 0.0 else 1))
			var most := .74 if (turn > 0.0) == (i == 0) else .46; var d := clampf(turn, -most, most); y += d; mid += gap.limit_length(.23)
			var p := mid + Moves.left_of(y) * BESIDE * (.5 if i == 0 else -.5); var o := TOES_OUT if i == 0 else -TOES_OUT
			if feet[i].distance_to(p) > .015 or absf(wrapf(y + o - turned_[i], -PI, PI)) > .05: _add(i, p, y, .60 + .10 * minf(absf(d), 1.0), feet[i]); feet[i] = p; turned_[i] = y + o; there = 0
			else:
				there += 1; if there > 1: break
			i = 1 - i
		return _lay()
	static func _mean(a: float, b: float) -> float: return a + wrapf(b - a, -PI, PI) * .5
	static func _on(way: PackedVector2Array, sum: PackedFloat32Array, s: float) -> Vector2:
		s = clampf(s, 0.0, sum[-1])
		for j in range(1, way.size()): if s <= sum[j]: return way[j - 1].lerp(way[j], (s - sum[j - 1]) / maxf(sum[j] - sum[j - 1], .0001))
		return way[-1]
	## She cuts the corners a little.
	static func _spot(way: PackedVector2Array, sum: PackedFloat32Array, s: float) -> Vector2:
		var r := minf(.30, minf(s, sum[-1] - s)); return (_on(way, sum, s - r) + _on(way, sum, s + r) + 2.0 * (_on(way, sum, s - r * .5) + _on(way, sum, s) + _on(way, sum, s + r * .5))) / 8.0
	static func _tangent(way: PackedVector2Array, sum: PackedFloat32Array, s: float) -> float: var d := _spot(way, sum, minf(s + .08, sum[-1])) - _spot(way, sum, maxf(s - .08, 0.0)); return atan2(d.x, d.y)
	## Which way she will be going in a moment. For her head, which is there first.
	func ahead_yaw(sec: float) -> float:
		if _k < 0 or _k >= _side.size(): return facing
		var j := _k; var t := _t + sec
		while j < _side.size() - 1 and t > _sec[j]: t -= _sec[j]; j += 1
		var a := _yaw[j] - (TOES_OUT if _side[j] == 0 else -TOES_OUT); var before := facing if j == _k else _yaw[j - 1] - (TOES_OUT if _side[j - 1] == 0 else -TOES_OUT); return before + wrapf(a - before, -PI, PI) * smoothstep(0.0, 1.0, minf(t / _sec[j], 1.0))

	## Both feet for the first part of a step, one for the rest of it.
	func _lay() -> float:
		var n := _side.size(); if n == 0: return 0.0
		var fresh := _k < 0; if fresh: _k = 0; _t = 0.0; _from = foot[_side[0]]; _from_yaw = yaw[_side[0]]
		_under.resize(2 * n + 2); _long.resize(2 * n + 1); _tip.resize(2 * n + 1); var feet: Array[Vector2] = [foot[0], foot[1]]; var turned: Array[float] = [yaw[0], yaw[1]]; var total := -_t
		for j in range(_k, n):
			if j > _k or fresh:
				var st := 1 - _side[j]; var f := Moves.ahead(turned[st]) * minf(_far[j], .6); var aside := (feet[1 - st] - feet[st]).limit_length(.012); var both := _sec[j] * .34
				if fresh and j == 0: both = .42; _sec[0] = .42 + _sec[0] * .66; _under[0] = at             # it takes a moment to get all of her on to one leg
				_under[2 * j + 1] = feet[st] + aside - f * .02; _under[2 * j + 2] = feet[st] + aside + f * .13; _long[2 * j] = both; _long[2 * j + 1] = _sec[j] - both
			feet[_side[j]] = _to[j]; turned[_side[j]] = _yaw[j]; total += _sec[j]
		_long[2 * n] = .55; _under[2 * n + 1] = (feet[0] + feet[1]) * .5; var e := _under[2 * n + 1]; _tip[2 * n] = e
		for q in range(2 * n, 2 * _k, -1): e = _before(q, 0.0); _tip[q - 1] = e
		_off = at + _v / FALL - _ref(); return total + .55
	## The place her weight is falling towards, a moment t into a piece, so that it is where it has to be at the end of it.
	func _before(q: int, t: float) -> Vector2:
		var b := (_under[q + 1] - _under[q]) / _long[q]; return _under[q] + b * t + b / FALL + (_tip[q] - _under[q + 1] - b / FALL) * exp(-FALL * (_long[q] - t))
	func _ref() -> Vector2:
		if _k < 0: return middle() + (foot[0] - foot[1]) * .5 * _w.x
		if _k >= _side.size(): return _before(2 * _k, minf(_t, _long[2 * _k]))
		var both := _long[2 * _k]; return _before(2 * _k, _t) if _t < both else _before(2 * _k + 1, minf(_t - both, _long[2 * _k + 1]))
	func on(dt: float) -> void:
		landed = -1; arrived = false; _w.go(weight, 2.0, dt)
		if _k >= 0:
			_t += dt; var n := _side.size()
			if _k < n:
				var i := _side[_k]
				if _t >= _sec[_k]:
					_t -= _sec[_k]; foot[i] = _to[_k]; yaw[i] = _yaw[_k]; landed = i; _k += 1
					if _k < n: _from = foot[_side[_k]]; _from_yaw = yaw[_side[_k]]
			if _k >= n and _t >= _long[2 * n]: _k = -1; arrived = true; weight = 0.0; _w.go(0.0, 1.0, 0.0, true); _off = at + _v / FALL - middle()
		_off *= exp(-5.5 * dt); var x := _ref() + _off; var to := (x + _was) * .5 if _was.distance_to(x) < .2 else x; _was = x; var before := at; at = to + (at - to) * exp(-FALL * dt); _v = (x - at) * FALL; speed = (at - before).length() / maxf(dt, .0001)
		var walks := _k >= 0 and _k < _side.size(); much = _much.go(clampf(_far[_k] / .62, .22, 1.15) if walks else 0.0, 5.0, dt)
		if walks: phase = (0.0 if _side[_k] == 1 else .5) + .5 * minf(_t / _sec[_k], 1.0)
		elif _k >= 0: phase = fposmod((0.0 if _side[_k - 1] == 0 else .5) + .5 * _t / _long[2 * _k], 1.0)
		facing = _mean(_turned(0), _turned(1))
	func _air() -> float: return clampf((_t - _long[2 * _k]) / _long[2 * _k + 1], 0.0, 1.0)
	func _turned(i: int) -> float:
		if _k < 0 or _k >= _side.size() or _side[_k] != i or _t < _long[2 * _k]: return yaw[i]
		return _from_yaw + wrapf(_yaw[_k] - _from_yaw, -PI, PI) * smoothstep(0.0, 1.0, _air())
	## A shoe, on the floor or in the air.
	func shoe(i: int) -> Transform3D:
		var p := foot[i]; var up := 0.0; var tip := 0.0
		if _k >= 0:
			var n := _side.size()
			if _k < n and _side[_k] == i:
				var d := _far[_k]; var most := clampf(.10 + .56 * d, .10, .56); var both := _long[2 * _k]
				if _t < both: tip = most * lerpf(.0 if _k == 0 else EARLY, HEEL_UP[0], soft_in(_t / both))
				else: var u := _air(); p = _from.lerp(_to[_k], Moves.curve(FAR, u)); tip = most * Moves.curve(HEEL_UP, u) - clampf(.24 * d - .02, .0, .17) * Moves.curve(TOES_UP, u); up = (.012 + .020 * minf(d / .7, 1.0)) * Moves.curve(CLEAR, u)
			else:
				if _k > 0 and _side[_k - 1] == i: tip = -clampf(.24 * _far[_k - 1] - .02, .0, .17) * (1.0 - smoothstep(0.0, .15, _t))
				if _k < n - 1 and _side[_k + 1] == i: tip += clampf(.10 + .56 * _far[_k + 1], .10, .56) * EARLY * soft_in(_air())          # her heel comes up before the other one is down
		tip += FLAT; var B := Basis(Vector3.UP, _turned(i)); var R := B * Basis(Vector3.RIGHT, tip); var pin := HEEL; var on_ := HEEL
		if tip > FLAT: pin = BALL; on_ = HEEL + Basis(Vector3.RIGHT, FLAT) * (BALL - HEEL)
		if tip > BEND: pin = TOE; on_ += Basis(Vector3.RIGHT, BEND) * (TOE - BALL)
		return Transform3D(R, Vector3(p.x, up, p.y) + B * on_ - R * pin)
	static func soft_in(u: float) -> float: return u * u * u * (4.0 - 3.0 * u)

## The feet of somebody who is moved about from outside, as quickly as a script likes. One goes in front of the other, and neither slides. A step is as long as people take them who are
## as quick as that, and unless they run both feet are on the floor in between: a quarter of the time when they stroll, a tenth when they hurry.
class Pace:
	var long := .59                              # how long a step is at one metre a second. It grows with the root of the speed
	var rest: Array[Transform3D] = [Transform3D(Basis(Vector3.UP, .12), Vector3(.094, 0, 0)), Transform3D(Basis(Vector3.UP, -.12), Vector3(-.094, 0, 0))]          # where a foot belongs when they stand, seen from them
	var soles: Array = [Vector3(0, 0, -.045), Vector3(0, .002, .095), Vector3(0, .024, .150)]          # what they come down on, what they roll over, and what is last on the floor
	var foot: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]          # in the scene
	var swing := [-1.0, -1.0]                    # how far it has come through the air, 0 to 1. Below nothing it stands
	var landed := [false, false]                 # in this very moment
	var v := Vector3.ZERO                        # how quick they are, over the floor
	var haste := Vector3.ZERO                    # they are getting quicker, or slower
	var veer := 0.0                              # how quickly they turn round, to their left
	var run := 0.0                               # 0 they walk, 1 they run
	var sunk := 0.0                              # how far the hips are down, because a step needs it
	var _rise := 0.0
	var _me := Transform3D.IDENTITY
	var _was := Vector3.ZERO
	var _faced := 0.0
	var _from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var _aim: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]          # where it is going to come down. That changes with how quick they are, but not from one picture to the next
	var _yaw0 := [0.0, 0.0]                      # which way it pointed when it was lifted
	var _yaw1 := [0.0, 0.0]                      # and which way it is going to, however far round that is
	var _lasts := [.4, .4]                       # how long that step takes
	var _stood := [9.0, 9.0]                     # and since when a foot has been standing
	var _tip := [0.0, 0.0]                       # how far its heel is up. Below nothing it is the toes
	var _tip0 := [0.0, 0.0]
	var _tilts := [0.0, 0.0]                     # and how quickly that changes
	var _idle := 0.0
	var _off := [0.0, 0.0]                       # how far a foot is from where it belongs
	var _round := [0.0, 0.0]
	var _behind := [0.0, 0.0]
	var _far := [0.0, 0.0]
	var _left := [0.0, 0.0]                      # how far they have already gone past it
	var _need := [0.0, 0.0]

	func feel(dt: float, at: Vector3, faces: float, now := false) -> void:
		if now: _was = at; _faced = faces; v = Vector3.ZERO; haste = Vector3.ZERO; veer = 0.0
		var by := at - _was; by.y = 0.0; var v0 := v; v = v.lerp(by / maxf(dt, .001), 1.0 - exp(-dt * 9.0)); haste = haste.lerp((v - v0) / maxf(dt, .001), 1.0 - exp(-dt * 9.0)); _was = at; run = smoothstep(1.75, 2.4, v.length())
		veer = lerpf(veer, clampf(wrapf(faces - _faced, -PI, PI) / maxf(dt, .001), -2.6, 2.6), 1.0 - exp(-dt * 10.0)); _faced = faces
	func on(dt: float, me: Transform3D, now := false) -> void:
		_me = me; landed[0] = false; landed[1] = false; var ahead := me.basis.z.normalized(); var q := v.length(); var far := long * lerpf(.62, 1.0, clampf(v.dot(ahead) / maxf(q, .02), 0.0, 1.0)); var lead := v * minf(far * .5 / sqrt(maxf(q, .02)), .28 / maxf(q, .02))          # sideways and backwards they take smaller ones
		_idle = 0.0 if now or q > .06 or absf(veer) > .12 else _idle + dt; var settles := smoothstep(.15, .7, _idle)          # they have stopped, and the feet come together
		for i in 2:
			var at := beside(i); if now: foot[i] = at; swing[i] = -1.0; _stood[i] = 9.0; _tip[i] = 0.0; continue
			var f := foot[i]; var d := at.origin - f.origin; var out := 1.0 if i == 0 else -1.0; _behind[i] = d.dot(at.basis.z); _far[i] = Vector2(d.x, d.z).length(); _left[i] = d.dot(v) / maxf(q, .02); d += lead; d.y = 0.0; _off[i] = d.length() * (1.0 if d.dot(at.basis.z) > -.02 else lerpf(.62, 1.0, settles)); _round[i] = f.basis.z.angle_to(at.basis.z)
			_need[i] = _off[i] + .2 * _round[i] + .03 * signf(out * veer) * minf(absf(veer) * 4.0, 1.0) + .03 * clampf(out * v.dot(at.basis.x) * 8.0, -1.0, 1.0)          # the foot on the side they turn to is the first
		if now: return
		var stiff: float = minf(sqrt(.16 / (soles[1].z + .018)), 1.0); var pick := 0 if (_need[0] >= _need[1] and swing[0] < 0.0) or swing[1] >= 0.0 else 1; var o := 1 - pick; var pace := maxf(q + .7 * absf(veer), maxf(_round[pick] * .8, _off[pick] * .9)); var every := far / sqrt(maxf(pace, .05))
		var both := clampf((lerpf(.30, .10, smoothstep(.3, 1.7, pace)) - .42 * run) * every, -.12, .34); var since: float = _stood[o] if swing[o] < 0.0 else -(1.0 - swing[o]) * _lasts[o]
		if swing[pick] < 0.0 and (_off[pick] > lerpf(.105, .045, settles) or _round[pick] > lerpf(.42, .18, settles)) and _far[pick] >= .30 * run and since >= (both if _far[pick] < .50 else minf(both, 0.0)):
			swing[pick] = 0.0; _lasts[pick] = clampf(every - both, .36, .60); _from[pick] = foot[pick].origin; _tip0[pick] = _tip[pick]; _aim[pick] = Vector3.INF; _yaw0[pick] = _faces(foot[pick]); _yaw1[pick] = _yaw0[pick]
		for i in 2:
			if swing[i] < 0.0:          # it stands: the toes come down, and later the heel goes up, because the rest of them is somewhere else by then. It turns on its ball if they whirl round
				var push: float = .25 * smoothstep(.08, .25, _behind[i]) * pow(minf(_stood[1 - i] / maxf(both, .04), 1.0), 2.0) if swing[1 - i] < 0.0 else 0.0; var heel := lerpf(minf(.70 * pow(maxf(_behind[i], 0.0) / .48, 2.6) + push, .95), .84 * smoothstep(.05, .42, _behind[i]), run) * stiff * smoothstep(.05, .30, q)
				_stood[i] += dt; var was: float = _tip[i]; _tip[i] = move_toward(was, heel, dt * (7.0 if heel > was and was >= 0.0 else 3.0)); _tilts[i] = (_tip[i] - was) / dt; var round_ := wrapf(_faces(beside(i)) - _faces(foot[i]), -PI, PI)
				if absf(round_) > 1.05: var B := Basis(Vector3.UP, round_ - 1.05 * signf(round_)) * foot[i].basis; foot[i] = Transform3D(B, foot[i] * soles[1] - B * soles[1])
				continue
			if pace > .6: _lasts[i] = minf(_lasts[i], clampf(every - both, .36, .60))          # they are in more of a hurry than when they lifted it
			var rate: float = 1.0 / _lasts[i]; if swing[1 - i] < 0.0 and q > .3: rate = maxf(rate, minf((1.0 - swing[i]) * q / maxf(.52 - _left[1 - i], .04), 3.8) * (1.0 - run))          # nor does the other foot wait until it is out of reach
			swing[i] += dt * rate; var u: float = minf(swing[i], 1.0); var left: float = (1.0 - u) / rate; var slows := v.dot(haste) / maxf(q, .05); var till := left if slows > -.01 else minf(left, -q / slows); var then := maxf(q + slows * till, 0.0)          # where they will be when it comes down
			var to := beside(i); var at := to.origin + v / maxf(q, .02) * (q * till + .5 * slows * till * till + minf(far * .5 * sqrt(then), .28)); _aim[i] = at if _aim[i] == Vector3.INF else _aim[i].lerp(at, 1.0 - exp(-dt * 16.0))
			_yaw1[i] += wrapf(_faces(to) - _yaw1[i], -PI, PI); var k := Moves.curve(FAR, u) - .25 * u * exp(-14.0 * u); var d := _from[i].distance_to(_aim[i]); var most := clampf(.12 + .53 * d, .12, .92) + .08 * run; var toes := clampf(.27 * d - .03, 0.0, .34) * (1.0 - .5 * run)
			foot[i] = Transform3D(Basis(Vector3.UP, _yaw1[i] + clampf((_yaw0[i] - _yaw1[i]) * (1.0 - k) + clampf(veer * left, -.7, .7) * k, -1.05, 1.05)), _from[i].lerp(_aim[i], k) + Vector3(0, (.016 + .030 * minf(d / .7, 1.0) + .06 * run) * Moves.curve(CLEAR, u), 0))
			var w := minf(u / .35, 1.0); var w2 := w * w; _tip[i] = most * Moves.curve(HEEL_UP, u) - toes * Moves.curve(TOES_UP, u) + (_tip0[i] - most * HEEL_UP[0]) * (1.0 - w * w2 * (10.0 - 15.0 * w + 6.0 * w2)) + (_tilts[i] * _lasts[i] - .525 * most) * .35 * w * (1.0 - w2 * (6.0 - 8.0 * w + 3.0 * w2)); if swing[i] >= 1.0: swing[i] = -1.0; _stood[i] = 0.0; landed[i] = true
	func _faces(t: Transform3D) -> float: return atan2(t.basis.z.x, t.basis.z.z)
	## Where a foot belongs when they stand.
	func beside(i: int) -> Transform3D: return Transform3D(_me.basis.orthonormalized() * rest[i].basis, _me * rest[i].origin)
	## And how it is there: it rolls over the ball of the foot, and comes down on its heel.
	func sole(i: int) -> Transform3D:
		var t: float = _tip[i]; var pin: Vector3 = soles[1 if t > 0.0 else 0]; var bends := atan2(soles[2].y - soles[1].y, soles[2].z - soles[1].z); var B := Basis(Vector3.RIGHT, minf(t, bends)); var R := Basis(Vector3.RIGHT, t); var o := pin - B * pin; if t > bends: o += B * soles[2] - R * soles[2]
		return foot[i] * Transform3D(R, o)
	## How far they have to come down so that both legs reach. h: where a leg begins, a: its ankle, both seen from them; long_: a whole leg. To be asked once for each picture.
	func sinks(h0: Vector3, a0: Vector3, h1: Vector3, a1: Vector3, long_: float, dt: float, now := false) -> float:
		var q := v.length(); var low := 0.0; var bob := 0.0; long_ *= 1.0 - .008 * clampf(q * 1.6, 0.0, 1.0); var round_off := lerpf(.006, .016, clampf(q * 2.5, 0.0, 1.0))
		for i in 2:
			var h := h0 if i == 0 else h1; var a := a0 if i == 0 else a1; var far := h.z - a.z; var w := 1.0 if swing[i] < 0.0 else 1.0 - smoothstep(0.0, .30, swing[i]) + smoothstep(.65, .95, swing[i])
			var n := lerpf(-.05, h.y - a.y - sqrt(maxf(long_ * long_ - (h.x - a.x) * (h.x - a.x) - far * far, .04)), w); var e := clampf(.5 + .5 * (n - low) / round_off, 0.0, 1.0); low = lerpf(low, n, e) + round_off * e * (1.0 - e)
			if swing[i] < 0.0: bob = .055 * run * (1.0 - smoothstep(0.0, .32, absf(far)))
		low = clampf(low, 0.0, .20) + bob; _rise = 0.0 if low >= sunk or now else move_toward(_rise, (sunk - low) * 16.0, dt * 7.0); sunk = low if low >= sunk or now else maxf(sunk - _rise * dt, low); return sunk          # and on to the leg when they run

## Where somebody leans on a word: the loud places of what she says (thirty numbers a second), as pairs of a time and how loud.
static func stresses(mouth: Array) -> PackedVector2Array:
	var o := PackedVector2Array(); var last := -1.0; var n := mouth.size(); var i := 1
	while i < n - 1:
		var m: float = mouth[i]
		if m > .62 and m >= (mouth[i - 1] as float) and m > (mouth[i + 1] as float):
			var low := m; for j in range(maxi(i - 9, 0), i): low = minf(low, mouth[j])
			var t := i / 30.0; var loud := clampf((m - low) * 1.1, 0.0, 1.0)
			if low < .45 and t - last > .52: o.append(Vector2(t, loud)); last = t
			elif low < .45 and o.size() > 0 and loud > o[-1].y + .15 and t - last > .15 and (o.size() < 2 or t - o[-2].x > .5): o[-1] = Vector2(t, loud); last = t
		i += 1
	return o
