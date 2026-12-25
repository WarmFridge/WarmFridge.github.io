class_name Grasp
## How your hand closes round the things in the cage, and how they lie in it. Everything is laid out in the right hand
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
	return Transform3D(Basis.IDENTITY, BAR)

static func sample(kind: String, at: Node3D) -> Node3D:
	var n := Node3D.new(); at.add_child(n); var m := StandardMaterial3D.new(); m.albedo_color = Color(.9, .6, .1); m.roughness = .5
	match kind:
		"radio": m.albedo_color = Color(.12, .12, .12); Build.box(n, Vector3(0, .06, -.0165), Vector3(.062, .124, .032), m); Build.tube(n, Vector3(.020, .12, -.016), Vector3(.020, .215, -.016), .0060, m, 10)
		"bulb": Build.model(n, "lamp", m)
		"hook": Build.model(n, "hook", m).scale = Vector3.ONE * 1.35
		"bar": Build.tube(n, Vector3(-.12, 0, 0), Vector3(.12, 0, 0), .017, m, 12)
	return n
