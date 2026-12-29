class_name Grasp
## How your hand closes round things, and how they lie in it. Everything is laid out in the right hand
## (fingers -z, back of the hand +y, thumb -x, wrist at the origin); the left hand is its mirror.

static var SHAPE := {
	# fitted to the skin of the hand, so that nothing goes into it: tips on the front, thumb round the near side
	"radio": Hand.bent([[.64, .875, .53], [.695, .925, .53], [.56, .84, .525], [.255, .72, .56]], [Vector3(-.024, -.014, -.028), Vector3(-.0599, -.0136, -.0325), Vector3(-.0762, -.0428, -.0394), Vector3(-.0770, -.0688, -.0455)]),
	"bar": Hand.closed(.95, 1.50, .90, [Vector3(-.024, -.014, -.028), Vector3(-.036, -.040, -.046), Vector3(-.034, -.064, -.064), Vector3(-.018, -.074, -.080)]),
	"bulb": Hand.closed(.50, .75, .35, [Vector3(-.024, -.014, -.028), Vector3(-.034, -.044, -.020), Vector3(-.036, -.075, -.013), Vector3(-.034, -.099, -.018)]),
	"hook": Hand.closed(1.02, 1.60, 1.00, [Vector3(-.024, -.014, -.028), Vector3(-.038, -.038, -.048), Vector3(-.036, -.056, -.070), Vector3(-.026, -.060, -.094)])}
const BAR := Vector3(0, -.035, -.078)          # the middle of a rail you are holding
const BULB := Vector3(0, -.074, -.078)

## Where it lies in the hand, for Hand.carry().
static func hold(kind: String, left: bool) -> Transform3D:
	var s := 1.0 if left else -1.0
	match kind:
		"radio": return Transform3D(Basis(Vector3(0, 0, -s), Vector3(s, 0, 0), Vector3(0, -1, 0)), Vector3(-s * .035, -.0543, -.0842))                    # its back in your palm, the aerial past your thumb
		"bulb": return Transform3D(Basis(Vector3(0, 0, -s), Vector3(s, 0, 0), Vector3(0, -1, 0)), BULB + Vector3(-s * .100, 0, 0))                       # by the glass, the cap past your little finger
		"hook": return Transform3D(Basis(Vector3(0, 0, s), Vector3(-s, 0, 0), Vector3(0, -1, 0)), BAR + Vector3(-s * .036, 0, 0))                        # by the eye, the mouth past your thumb
		"clapper": return _lay(Basis(Vector3(0, s, 0), Vector3(-s, 0, 0), Vector3(0, 0, 1)), "clapper", Vector3(0, -.050, 0))                           # like a hammer: the boards past your thumb, and they open the way you swing
		"lead": return _lay(Basis(Vector3(0, s, 0), Vector3(s, 0, 0), Vector3(0, 0, -1)), "lead", Vector3(0, -.004, 0))                                       # in your fist, the line past your thumb
		"torch": return _lay(Basis(Vector3(0, -s, 0), Vector3(0, 0, 1), Vector3(-s, 0, 0)), "torch", Vector3(0, 0, .032))                                 # the light past your thumb, the switch on top
		"syringe": return _lay(Basis(Vector3(0, -s, 0), Vector3(0, 0, 1), Vector3(-s, 0, 0)), "syringe", Vector3(0, 0, .118))                             # the needle past your thumb
		"candle": return _lay(Basis(Vector3(0, 0, -s), Vector3(s, 0, 0), Vector3(0, -1, 0)), "candle", Vector3(0, .075, 0))                              # upright in your fist, the flame past your thumb
		"phone": return _lay(Basis(Vector3(0, 0, -s), Vector3(s, 0, 0), Vector3(0, -1, 0)), "phone", Vector3(0, 0, -.0318))                               # the ear end by your thumb, both cups looking out of the hand
		"remote", "remote_down": var k := sqrt(.5); return Transform3D(Basis(Vector3(k * s, 0, k), Vector3(0, -1, 0), Vector3(-k * s, 0, k)) * Basis(Vector3(0, 0, 1), -.55), Vector3(-s * REMOTE.x, REMOTE.y, REMOTE.z))          # slantwise in your fingers, pointing where you point, its buttons turned up to your thumb
		"lighter", "lighter_down": return Transform3D(Basis(Vector3(0, 0, 1), Vector3(s, 0, 0), Vector3(0, s, 0)), Vector3(s * ZIP.x, ZIP.y, ZIP.z))           # upright in your fingers, its wheel under your thumb
	return Transform3D(Basis.IDENTITY, BAR)
static func _lay(b: Basis, kind: String, at: Vector3) -> Transform3D: return Transform3D(b, middle(STICKS[kind][0], STICKS[kind][1]) - b * at)

## A closed hand round a stick of any thickness: half as high (from the palm down) and half as wide (from the wrist to the fingers) as this, with corners that round.
## Every finger bends until its skin meets the thing, joint by joint, and the thumb comes round the near side.
static var _made := {}
static func round_a(high: float, wide: float, corner: float) -> PackedVector3Array:
	var key := Vector3(high, wide, corner); if _made.has(key): return _made[key]
	var c := middle(high, wide); var far := func(y: float, z: float) -> float: var q := Vector2(maxf(absf(y - c.y) - high + corner, 0.0), maxf(absf(z - c.z) - wide + corner, 0.0)); return q.length() - corner + minf(maxf(absf(y - c.y) - high + corner, absf(z - c.z) - wide + corner), 0.0)
	var free := func(a: Vector3, b: Vector3, skin: float) -> bool:
		for i in 9: var q := a.lerp(b, i / 8.0); if far.call(q.y, q.z) < skin: return false
		return true
	var o := PackedVector3Array(Hand.REST)
	for f in range(1, 5):
		var first := 5 + (f - 1) * 5; var sum := 0.0; var thick := [.0095, .0084, .0076]; var most := [1.35, 1.75, 1.15]
		for i in range(2, 5):
			var bone := Hand.REST[first + i] - Hand.REST[first + i - 1]; var bend := 0.0
			while bend < most[i - 2] and free.call(o[first + i - 1], o[first + i - 1] + Basis(Vector3.RIGHT, -sum - bend - .02) * bone, (thick[i - 2] as float) * (.92 if f == 4 else 1.0)): bend += .02
			sum += bend; o[first + i] = o[first + i - 1] + Basis(Vector3.RIGHT, -sum) * bone
	var bar: Array = [Vector3(-.024, -.014, -.028), Vector3(-.036, -.040, -.046), Vector3(-.034, -.064, -.064), Vector3(-.018, -.074, -.080)]; var way := .1; o[1] = bar[0]
	for i in range(1, 4):
		var d: Vector3 = bar[i] - bar[i - 1]; var long := Vector2(d.y, d.z).length(); var skin: float = [.0125, .0118, .0165][i - 1]; var least := way - .35; var turn := least
		while turn < way + 1.35 and free.call(o[i] + Vector3(d.x, -cos(turn + .02), -sin(turn + .02)) * Vector3(0, long, long) * .5, o[i] + Vector3(d.x, -cos(turn + .02) * long, -sin(turn + .02) * long), skin): turn += .02
		way = turn; o[i + 1] = o[i] + Vector3(d.x, -cos(turn) * long, -sin(turn) * long)
	_made[key] = o; return o
## The same round something flat that lies slantwise across the palm: every finger comes round the far edge of it, as far as it will go. The thumb is given.
static func round_box(kind: String, half: Vector3, thumb: Array) -> PackedVector3Array:
	if _made.has(kind): return _made[kind]
	var t := hold(kind, false).affine_inverse(); var free := func(a: Vector3, b: Vector3, skin: float) -> bool:
		for i in 9: var q: Vector3 = (t * a.lerp(b, i / 8.0)).abs() - half; if Vector3(maxf(q.x, 0.0), maxf(q.y, 0.0), maxf(q.z, 0.0)).length() < skin: return false
		return true
	var o := PackedVector3Array(Hand.REST); for i in 4: o[i + 1] = thumb[i]
	for f in range(1, 5):
		var first := 5 + (f - 1) * 5; var sum := 0.0; var most: Array = [[.85, 1.45, .75] if kind.begins_with("lighter") else [.30, .85, .55], [1.15, 1.45, .75], [1.25, 1.50, .80], [1.30, 1.45, .80]][f - 1]
		for i in range(2, 5):
			var bone := Hand.REST[first + i] - Hand.REST[first + i - 1]; var bend := 0.0; var skin: float = [.0088, .0080, .0074][i - 2] * (.92 if f == 4 else 1.0); var y: Vector3 = o[first + i - 1]
			while bend < most[i - 2] and free.call(y + Basis(Vector3.RIGHT, -sum - bend - .02) * bone * .35, y + Basis(Vector3.RIGHT, -sum - bend - .02) * bone, skin): bend += .02
			sum += bend; o[first + i] = y + Basis(Vector3.RIGHT, -sum) * bone
	_made[kind] = o; return o
const ZIP := Vector3(.010, -.0246, -.0905)       # the foot of a lighter, in your right hand
const REMOTE := Vector3(-.026, -.0385, -.088)  # the middle of it, in your right hand
const FLAT := Vector3(.0235, .0105, .084)
static func middle(high: float, wide: float) -> Vector3: return Vector3(0, -.018 - high, -.095 + wide)

## The sticks there are: [half as high, half as wide, corner].
const STICKS := {"lead": [.0145, .0145, .0145], "clapper": [.014, .009, .003], "torch": [.0192, .0192, .0192], "phone": [.0105, .0135, .0085], "plank": [.034, .020, .007], "flat_plank": [.020, .034, .007], "syringe": [.0078, .0078, .0078], "candle": [.0122, .0122, .0122], "post": [.0460, .0460, .0460], "knob": [.0092, .0092, .0092], "peg": [.0142, .0142, .0142]}
static func fingers(kind: String) -> PackedVector3Array:
	if kind == "remote": return round_box(kind, FLAT, [Vector3(-.024, -.014, -.028), Vector3(-.0582, -.0178, -.0387), Vector3(-.0564, -.0419, -.0626), Vector3(-.0511, -.0549, -.0859)])
	if kind == "remote_down": return round_box(kind, FLAT, [Vector3(-.024, -.014, -.028), Vector3(-.0583, -.0185, -.0381), Vector3(-.0561, -.0436, -.0609), Vector3(-.0494, -.0507, -.0856)])          # the thumb on a button
	if kind == "lighter": return round_box(kind, Vector3(.0182, .045, .0063), [Vector3(-.024, -.014, -.028), Vector3(-.051, -.018, -.049), Vector3(-.075, -.0200, -.0690), Vector3(-.0600, -.0246, -.0885)])
	if kind == "lighter_down": return round_box(kind, Vector3(.0182, .045, .0063), [Vector3(-.024, -.014, -.028), Vector3(-.048, -.019, -.052), Vector3(-.067, -.0255, -.0760), Vector3(-.0500, -.0385, -.0880)])
	return SHAPE[kind] if SHAPE.has(kind) else round_a(STICKS[kind][0], STICKS[kind][1], STICKS[kind][2])

## So that it does not jump into your hand but settles there. Call taken() once, and then this on every frame.
static func taken(n: Node3D, h: Hand, kind: String) -> void:
	h.clasp = fingers(kind); var to := h.carry() * hold(kind, h.left)
	n.set_meta("off", Transform3D.IDENTITY if is_zero_approx(to.basis.determinant()) else to.affine_inverse() * n.global_transform.orthonormalized())          # a hand that has not been seen yet has no place
static func settle(n: Node3D, to: Transform3D, dt: float) -> void: var o: Transform3D = n.get_meta("off", Transform3D.IDENTITY); o = o.interpolate_with(Transform3D.IDENTITY, 1.0 - exp(-dt * 13.0)); n.set_meta("off", o); n.global_transform = to * o

static func sample(kind: String, at: Node3D) -> Node3D:
	var n := Node3D.new(); at.add_child(n); var m := StandardMaterial3D.new(); m.albedo_color = Color(.9, .6, .1); m.roughness = .5
	match kind:
		"clapper": Build.box(n, Vector3(0, -.055, 0), Vector3(.028, .13, .018), m); Build.box(n, Vector3(0, -.19, 0), Vector3(.078, .14, .03), m)
		"phone": Build.model(n, "handset", m)
		"candle": Build.tube(n, Vector3(0, .0, 0), Vector3(0, .13, 0), .0118, m, 14); Build.tube(n, Vector3.ZERO, Vector3(0, .01, 0), .05, m, 20); Build.tube(n, Vector3(0, .13, 0), Vector3(0, .137, 0), .033, m, 20)
		"torch": Build.model(n, "torch", m)
		"plank", "flat plank": Build.box(n, Vector3.ZERO, Vector3(.40, .068, .040) if kind == "plank" else Vector3(.40, .040, .068), m)
		"radio": m.albedo_color = Color(.12, .12, .12); Build.box(n, Vector3(0, .06, -.0165), Vector3(.062, .124, .032), m); Build.tube(n, Vector3(.020, .12, -.016), Vector3(.020, .215, -.016), .0060, m, 10)
		"bulb": Build.model(n, "lamp", m)
		"lighter", "lighter_down": m.albedo_color = Color(.5, .5, .5); Build.box(n, Vector3(0, .0175, 0), Vector3(.0364, .035, .0126), m); Build.box(n, Vector3(0, .042, 0), Vector3(.0165, .014, .0094), m); Build.tube(n, Vector3(.0104, .0456, -.0027), Vector3(.0104, .0456, .0027), .004, m, 12); Build.box(n, Vector3(-.0364, .044, 0), Vector3(.021, .036, .0126), m)
		"remote", "remote_down": m.albedo_color = Color(.10, .10, .11); Build.box(n, Vector3.ZERO, Vector3(.052, .022, .172), m); var red := StandardMaterial3D.new(); red.albedo_color = Color(.8, .1, .1); Build.box(n, Vector3(-.014, .0125, -.066), Vector3(.009, .005, .009), red); var pale := StandardMaterial3D.new(); pale.albedo_color = Color(.7, .7, .7); for i in 9: Build.box(n, Vector3(-.014 + .014 * (i % 3), .0122, -.044 + .014 * (i / 3)), Vector3(.009, .004, .008), pale)
		"hook": Build.model(n, "hook", m).scale = Vector3.ONE * 1.35
		"bar": Build.tube(n, Vector3(-.12, 0, 0), Vector3(.12, 0, 0), .017, m, 12)
	return n
