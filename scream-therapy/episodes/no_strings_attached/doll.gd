class_name Doll
extends Node3D
## One of the nine, or Penny. Modelled two and a half times too large (tools/build_dolls.py), and made small again here.
## They stand on their origin and face +z. When they sit, the origin is the place under them, so that y is the height of the board.
## Every joint turns the way it would on a real one, in little jerks, and you can hear it. They are not people: they rock from one stiff leg to the other, and there is
## always a stop in between. The dummies are strung loosely, and everything on them comes a little later than they do.
##
## pose = X clicks over to another pose, snap(X) is there at once. step_to, face_to, drop, get_up, climb, hold_on and tug take their time and say how many seconds.
## Every place they are given is one in the scene, even when they stand in something that is turned or larger than life.

signal stepped(left: bool)               ## a foot has come down
signal knocked(how_hard: float)          ## she has hit something, 0 to 1
signal arrived                           ## at the end of step_to, face_to or climb
signal done(what: String)                ## "drop", "up", "climb", "steps"

enum { STAND, SIT, PERCH, LIE, REACH, HANG, CLIMB, PROP,
	STAND_ONE, STAND_SKIRT, STAND_SHY, STAND_PROUD,                                      # on her feet, each of them her own way: for rose, for curls, for bonnet, for Penny
	SIT_LEAN, SIT_LAP, SIT_EDGE, SIT_SHY, SIT_PROUD, SIT_SLEEPY,                          # on the shelf: for rose, for bonnet, for curls, and one more for each: curls, rose, bonnet. Made for these skirts: nothing goes into anything
	BENCH_SLUMP, BENCH_CROSS, BENCH_LEAN, BENCH_BACK,                                    # the dummies on the edge of the bench
	FLAT, CRUMPLE, LIMP, PRONE, PULLED, CROUCH, TUG }                                    # what they need for themselves
const EYE := Vector3(.0430, .010, .0790)         # the same as in tools/build_dolls.py
const BALL := .0285
const HEAD := Vector3(0, 1.300, 0)
const NECK := Vector3(0, 1.180, 0)
const HIPS := .66
const SEAT := .105                       # from the board up to her hips when she sits
const SEAT_WOOD := .138
const THIGH := .28
const SHIN := .275
const APART := .070                      # from the middle to each foot
const ANKLE := .087
const MIDDLE := Vector3(0, .14, 0)       # from her hips to the middle of her weight
const ROUND := .17                       # how hard she is to turn over
const STEP := 1.0 / 240.0
const HOLD := Vector3(0, 1.425, .20)     # where her hands are when she hangs: her arms are stretched
const ELBOW := Vector3(.55, -.75, -.35)
const PULL := .46                        # climbing: seconds for each hand
const FOLD := .95                        # and for going over the edge
const FLICK := 22.0                      # radians a second
const WAIST := .80
const REACH_UP := 1.32
## How far they stick out, seen from the side: the edge of the shoes, of the skirt, and the side and the top of the head or the hat, each as (outwards, height). In front of them, behind, to the side.
const OUT := {
	"doll_rose": [[Vector2(.110, 0), Vector2(.304, .093), Vector2(.254, 1.391), Vector2(.02, 1.470)], [Vector2(.048, 0), Vector2(.262, .075), Vector2(.254, 1.285), Vector2(.02, 1.470)], [Vector2(.100, 0), Vector2(.324, .085), Vector2(.210, 1.397), Vector2(.02, 1.470)]],
	"doll_bonnet": [[Vector2(.110, 0), Vector2(.287, .027), Vector2(.114, 1.360), Vector2(.02, 1.483)], [Vector2(.060, 0), Vector2(.243, .015), Vector2(.161, 1.345), Vector2(.02, 1.480)], [Vector2(.110, 0), Vector2(.320, .016), Vector2(.169, 1.330), Vector2(.02, 1.480)]],
	"doll_curls": [[Vector2(.110, 0), Vector2(.307, .115), Vector2(.123, 1.361), Vector2(.02, 1.530)], [Vector2(.048, 0), Vector2(.265, .095), Vector2(.163, 1.335), Vector2(.02, 1.500)], [Vector2(.100, 0), Vector2(.332, .110), Vector2(.187, 1.495), Vector2(.02, 1.530)]],
	"doll_penny": [[Vector2(.100, 0), Vector2(.277, .395), Vector2(.115, 1.410), Vector2(.02, 1.520)], [Vector2(.040, 0), Vector2(.246, .364), Vector2(.171, 1.345), Vector2(.02, 1.510)], [Vector2(.095, 0), Vector2(.307, .372), Vector2(.181, 1.385), Vector2(.02, 1.520)]],
	"doll_dummy": [[Vector2(.148, 0), Vector2(.133, 1.270), Vector2(.104, 1.353), Vector2(.02, 1.452)], [Vector2(.057, 0), Vector2(.112, .592), Vector2(.140, 1.338), Vector2(.02, 1.450)], [Vector2(.119, 0), Vector2(.168, .619), Vector2(.109, 1.363), Vector2(.02, 1.450)]],
}
const BONES := ["chest", "neck", "head", "armL", "foreL", "handL", "armR", "foreR", "handR", "thighL", "shinL", "footL", "thighR", "shinR", "footR"]
## Which way every joint is turned, in degrees: x is forward and back, y round, z out to the side. "arm" is for both, "armL" and "armR" for one of them (her left and her right).
## hips turns all of her. at is where her hips are from her origin, on: where her feet stand (to her left, forward, toes out in degrees, first left then right). mouth: how far it hangs open.
## wristL, wristR: a place for that wrist, from her origin, and elbowL, elbowR which way the elbow points. fingersL, palmL and so on: which way the fingers point and the palm looks.
const POSE := {
	STAND: {"arm": Vector3(-6, 0, 4), "fore": Vector3(-14, 0, 0), "on": [Vector3(.070, 0, 0), Vector3(-.070, 0, 0)]},
	SIT: {"arm": Vector3(-26, 0, 6), "fore": Vector3(-26, 0, -8), "thigh": Vector3(-86, 6, 0), "foot": Vector3(8, 0, 0), "sits": true},
	PERCH: {"arm": Vector3(-16, 0, 4), "fore": Vector3(-40, 0, -10), "thigh": Vector3(-84, 7, 0), "shin": Vector3(80, 0, 0), "sits": true},
	LIE: {"arm": Vector3(-10, 0, 52), "fore": Vector3(-30, 0, 0), "thigh": Vector3(-6, 0, 9), "chest": Vector3(4, 0, 3)},
	REACH: {"arm": Vector3(-88, -8, 2), "fore": Vector3(-14, 0, 0), "chest": Vector3(6, 0, 0), "on": [Vector3(.070, 0, 0), Vector3(-.070, 0, 0)]},
	HANG: {"armL": Vector3(-158, 0, -6), "armR": Vector3(-150, 0, -2), "fore": Vector3(-14, 0, 0), "thighL": Vector3(-14, 0, 6), "thighR": Vector3(-4, 0, 3), "shinL": Vector3(26, 0, 0), "shinR": Vector3(14, 0, 0), "foot": Vector3(24, 0, 0)},
	CLIMB: {"arm": Vector3(8, 0, 16), "fore": Vector3(-8, 0, 0), "thigh": Vector3(0, 0, 7), "shin": Vector3(16, 0, 0), "foot": Vector3(8, 0, 0), "neck": Vector3(-6, 0, 0), "head": Vector3(-18, 0, 0)},
	PROP: {"arm": Vector3(-20, 0, 10), "fore": Vector3(-20, 0, 0), "thigh": Vector3(-78, 14, 0), "shin": Vector3(18, 0, 0), "chest": Vector3(-10, 0, 5), "sits": true},
	# her weight on her left foot, the other one a little in front, and one hand laid over the other
	STAND_ONE: {"hips": Vector3(0, -7, 3.2), "at": Vector2(.016, 0), "chest": Vector3(3, 3, -7), "head": Vector3(3, 1, -10), "wristL": Vector3(.059, .815, .165), "fingersL": Vector3(-.91, -.42, -.03), "palmL": Vector3(.25, .36, -.9), "wristR": Vector3(-.092, .818, .151), "fingersR": Vector3(.75, -.36, .55), "palmR": Vector3(.21, -.28, -.93), "on": [Vector3(.050, -.012, 6), Vector3(-.076, .062, 16)], "elbowL": Vector3(.39, -.52, .76), "elbowR": Vector3(.81, -.52, -.25)},
	# on her right foot, one hand at her waist and one on her skirt
	STAND_SKIRT: {"hips": Vector3(0, 8, -3.4), "at": Vector2(-.018, 0), "chest": Vector3(.3, -5.9, 6.6), "head": Vector3(-4.8, -9.2, 22.5), "wristL": Vector3(.163, .775, .069), "fingersL": Vector3(-.14, -.95, .26), "palmL": Vector3(-.95, -.28, -.12), "wristR": Vector3(-.123, .862, .072), "fingersR": Vector3(.11, -.53, .84), "palmR": Vector3(.47, -.38, -.8), "on": [Vector3(.090, .050, 20), Vector3(-.050, -.012, 4)], "elbowL": Vector3(.34, -.85, .41), "elbowR": Vector3(.6, -.8, .05), "neck": Vector3(-1.5, -4.5, -2)},
	# toes in, her fingers in one another, and she does not know where to look
	STAND_SHY: {"hips": Vector3(0, 4, 2), "at": Vector2(.008, -.004), "chest": Vector3(5, 4, -4), "head": Vector3(18, 15, 7), "wristL": Vector3(.053, .771, .205), "fingersL": Vector3(-.37, -.85, .37), "palmL": Vector3(-.53, .18, -.83), "wristR": Vector3(-.047, .796, .179), "fingersR": Vector3(.4, -.79, .47), "palmR": Vector3(.4, .12, -.91), "on": [Vector3(.066, .030, -14), Vector3(-.062, -.010, -9)], "elbowL": Vector3(.74, -.67, .04), "elbowR": Vector3(.76, -.65, .08), "neck": Vector3(3, 8, -3)},
	# very straight, one hand behind her
	STAND_PROUD: {"hips": Vector3(0, -5, -2.4), "at": Vector2(-.012, .004), "chest": Vector3(-7, 9, -1), "head": Vector3(-7, 12, -4), "wristL": Vector3(.067, .852, -.119), "elbowL": Vector3(.96, -.21, -.19), "fingersL": Vector3(-.98, -.15, .12), "palmL": Vector3(-.26, .79, -.55), "on": [Vector3(.078, .044, 14), Vector3(-.058, -.010, 10)], "wristR": Vector3(-.192, .777, .053), "fingersR": Vector3(0, -.83, .55), "palmR": Vector3(.98, -.21, -.01), "elbowR": Vector3(.93, -.36, -.11), "neck": Vector3(1, -3, 3)},
	# for rose, whose legs are to her left: she leans a little on her right hand
	SIT_LEAN: {"sits": true, "chest": Vector3(3, 6, 8), "neck": Vector3(1, -2, -4), "head": Vector3(1.4, 12.9, -9), "wristR": Vector3(-.163, .231, .09), "fingersR": Vector3(-.46, -.4, .79), "palmR": Vector3(.35, -.92, -.2), "wristL": Vector3(.129, .292, .207), "fingersL": Vector3(.34, -.28, .9), "thighL": Vector3(-80, 40, 0), "thighR": Vector3(-80, -34, 0), "shin": Vector3(84, 0, 0), "palmL": Vector3(.02, -1, .07), "elbowL": Vector3(.61, -.28, -.74), "elbowR": Vector3(.34, -.83, -.45)},
	# for bonnet, her legs straight out: one hand on top of the other
	SIT_LAP: {"sits": true, "chest": Vector3(6, -4, 1), "neck": Vector3(2, 0, 0), "head": Vector3(9, -13, 8), "wristL": Vector3(.083, .334, .188), "fingersL": Vector3(-.48, -.25, .84), "wristR": Vector3(-.042, .311, .146), "fingersR": Vector3(.71, -.11, .69), "thighL": Vector3(-86, -9, 0), "thighR": Vector3(-83, -9, 0), "foot": Vector3(12, 0, 0), "palmL": Vector3(-.26, -.82, -.52), "elbowL": Vector3(.62, -.74, -.27), "palmR": Vector3(.26, -.57, -.78), "elbowR": Vector3(.38, -.92, .1)},
	# for curls, on the edge (.085 of a metre in front of her): one hand beside her on her skirt, one on her knee
	SIT_EDGE: {"sits": true, "chest": Vector3(-2.1, 5.8, -6.8), "neck": Vector3(1.8, 1.5, -.2), "head": Vector3(0, -17.8, 18), "wristL": Vector3(.239, .203, -.018), "fingersL": Vector3(.61, -.16, .78), "palmL": Vector3(.29, -.95, -.14), "wristR": Vector3(-.079, .216, .244), "fingersR": Vector3(-.08, -.57, .82), "thighL": Vector3(-84, 5, 0), "thighR": Vector3(-86, 2, 0), "shinL": Vector3(82, 0, 0), "shinR": Vector3(70, 0, 0), "foot": Vector3(0, -12, 0), "elbowL": Vector3(.33, -.83, -.46), "palmR": Vector3(-.12, -.99, .07), "elbowR": Vector3(.57, -.8, -.16)},
	# her chin on her chest and both hands in her lap
	SIT_SHY: {"sits": true, "chest": Vector3(10.9, 5.6, -2.8), "neck": Vector3(2.6, 2.8, .7), "head": Vector3(15.1, 11, -15.2), "wristL": Vector3(.06, .212, .251), "fingersL": Vector3(-.3, -.42, .86), "palmL": Vector3(-.6, -.79, .09), "wristR": Vector3(-.019, .259, .251), "fingersR": Vector3(-.07, -.41, .91), "palmR": Vector3(.58, -.81, -.09), "thighL": Vector3(-86, -4, 0), "thighR": Vector3(-84, -5, 0), "shinL": Vector3(76, 0, 0), "shinR": Vector3(84, 0, 0), "elbowL": Vector3(.6, .19, .78), "elbowR": Vector3(.82, -.51, -.27)},
	# upright, both hands on her left knee, and she looks past you
	SIT_PROUD: {"sits": true, "chest": Vector3(-3, 12, -2), "neck": Vector3(-1, -4, 1), "head": Vector3(-7, -25, 7), "wristL": Vector3(.208, .305, .105), "fingersL": Vector3(.03, -.15, .99), "wristR": Vector3(.18, .321, .225), "fingersR": Vector3(.71, -.63, .3), "thighL": Vector3(-86, 4, 0), "thighR": Vector3(-83, 10, 0), "foot": Vector3(8, 0, 0), "palmL": Vector3(-.51, -.82, .27), "elbowL": Vector3(.37, -.84, -.4), "palmR": Vector3(.34, -.46, -.82), "elbowR": Vector3(.93, .21, .3)},
	# nodding off to one side, a hand on her skirt
	SIT_SLEEPY: {"sits": true, "chest": Vector3(9, -3, -11), "neck": Vector3(4, 0, -5), "head": Vector3(11, -8, -14), "wristL": Vector3(.228, .204, .089), "fingersL": Vector3(.41, -.2, .89), "palmL": Vector3(.01, -1, .02), "wristR": Vector3(-.175, .307, .107), "fingersR": Vector3(.59, -.37, .72), "palmR": Vector3(.25, .26, -.93), "thighL": Vector3(-86, 9, 0), "thighR": Vector3(-84, 5, 0), "shin": Vector3(20, 0, 0), "elbowL": Vector3(.54, -.76, -.35), "elbowR": Vector3(.97, -.2, -.14)},
	# fallen over to his right, and his mouth hangs open
	BENCH_SLUMP: {"sits": true, "up": .14, "hips": Vector3(-4, 6, 7), "chest": Vector3(13, 7, 19), "neck": Vector3(3.9, -.6, 8.2), "head": Vector3(2.7, -4.3, 19.4), "thighL": Vector3(-90.8, 24.8, -.5), "thighR": Vector3(-85, 2, -5), "shinL": Vector3(74, 0, 0), "shinR": Vector3(84, 0, 0), "footL": Vector3(17, 13, 0), "footR": Vector3(24, -20, 0), "mouth": .9, "wristR": Vector3(-.278, .041, .067), "fingersR": Vector3(-.08, -1, .01), "palmR": Vector3(.73, -.01, -.68), "wristL": Vector3(.17, .243, .15), "fingersL": Vector3(0, -.59, .8), "palmL": Vector3(-.55, -.84, -.02), "elbowL": Vector3(0, -.98, .21), "elbowR": Vector3(.3, -.72, -.63)},
	# one leg over the other with a hand on it, and the other arm hangs
	BENCH_CROSS: {"sits": true, "up": .136, "hips": Vector3(-7, -6, -2), "chest": Vector3(8, 6, -5), "head": Vector3(-7, -12, 9), "thighL": Vector3(-80, -7, -9), "thighR": Vector3(-118, -27, 12), "shinL": Vector3(82, 3, 1), "shinR": Vector3(68, -3, 5), "footL": Vector3(2, 6, 0), "footR": Vector3(30, 0, 0), "wristR": Vector3(-.13, .366, .148), "fingersR": Vector3(.38, -.63, .68), "wristL": Vector3(.232, .113, -.002), "fingersL": Vector3(.05, -.99, .15), "palmL": Vector3(-.88, -.29, -.38), "elbowL": Vector3(.06, -.95, -.29), "palmR": Vector3(.6, -.79, -.13), "elbowR": Vector3(.8, -.6, -.1)},
	# against whoever sits to his left, his knees apart
	BENCH_LEAN: {"sits": true, "hips": Vector3(-3, 4, -8), "chest": Vector3(5, -7, -15), "neck": Vector3(-1, .1, -3.9), "head": Vector3(5.8, 15.9, -12), "thighL": Vector3(-86.9, 11.9, -5.9), "thighR": Vector3(-91.6, 36.5, -13.9), "shinL": Vector3(83, 0, 0), "shinR": Vector3(70, 0, 0), "footL": Vector3(20, -10, 0), "footR": Vector3(12, 24, 0), "mouth": .16, "wristL": Vector3(.186, .206, .167), "fingersL": Vector3(.09, -.26, .96), "wristR": Vector3(-.132, .259, .217), "fingersR": Vector3(-.26, -.69, .67), "palmL": Vector3(-.23, -.96, .13), "elbowL": Vector3(.88, -.46, -.12), "palmR": Vector3(.19, -.98, .1), "elbowR": Vector3(.24, -.9, -.37), "up": .138},
	# he has slid down, and stares at the ceiling
	BENCH_BACK: {"sits": true, "up": .138, "at": Vector2(0, .05), "hips": Vector3(-24, -5, 3), "chest": Vector3(4, 5, -5), "neck": Vector3(-8, 0, 1), "head": Vector3(-30, 9, -9), "thighL": Vector3(-66, 20, 3), "thighR": Vector3(-58, 9, 5), "shinL": Vector3(62, 0, 0), "shinR": Vector3(80, 0, 0), "footL": Vector3(22, 16, 0), "footR": Vector3(14, -6, 0), "mouth": .7, "wristL": Vector3(.176, .22, .135), "fingersL": Vector3(-.06, -.55, .83), "wristR": Vector3(-.232, .139, -.109), "fingersR": Vector3(-.07, -.99, .1), "palmR": Vector3(.97, .06, -.25), "palmL": Vector3(-.24, -.93, -.28), "elbowL": Vector3(.53, -.84, -.13), "elbowR": Vector3(.57, -.77, -.3)},
	# how they lie there when they have fallen over
	FLAT: {"armL": Vector3(-4, 10, 60), "armR": Vector3(-34, 0, 26), "foreL": Vector3(-16, 0, 0), "foreR": Vector3(-34, 0, -8), "thighL": Vector3(-5, 0, 7), "thighR": Vector3(3, 0, 4), "shin": Vector3(4, 0, 0), "head": Vector3(0, 14, 5)},
	CRUMPLE: {"sits": true, "at": Vector2(0, -.23), "up": .152, "hips": Vector3(-8, 6, 5), "chest": Vector3(29, 6, 9), "neck": Vector3(16, 0, 0), "head": Vector3(26, 0, 10), "armL": Vector3(-20, 0, 26), "armR": Vector3(-27, 16, 15), "fore": Vector3(-8, 0, 0), "on": [Vector4(.13, .02, 24, 0), Vector4(-.10, .05, 14, 0)], "foreL": Vector3(-8, 0, 0), "foreR": Vector3(-2, 4, -10)},
	LIMP: {"sits": true, "at": Vector2(0, -.23), "hips": Vector3(-86, 6, 0), "chest": Vector3(3, 0, 7), "neck": Vector3(-6, 0, 0), "head": Vector3(-8, 30, 5), "armL": Vector3(0, 13, 72), "armR": Vector3(0, 10, 112), "foreL": Vector3(-12, 0, 0), "foreR": Vector3(-24, 0, 26), "on": [Vector4(.20, .03, 52, 0), Vector4(-.15, .29, 34, 74)], "mouth": .8},
	PRONE: {"sits": true, "at": Vector2(0, .50), "up": .125, "hips": Vector3(88, 0, 0), "chest": Vector3(-3, 4, 5), "neck": Vector3(-10, 0, 0), "head": Vector3(-12, 52, 0), "armL": Vector3(0, -8, 118), "armR": Vector3(2, 3, 69), "foreL": Vector3(-24, -1, 33), "foreR": Vector3(-6, 5, 3), "thighL": Vector3(3, 0, 9), "thighR": Vector3(2, 0, 5), "shinL": Vector3(6, 0, 0), "shinR": Vector3(3, 0, 0), "footL": Vector3(70, 16, 0), "footR": Vector3(66, -20, 0), "mouth": .3},
	PULLED: {"sits": true, "at": Vector2(0, -.23), "up": .155, "hips": Vector3(-7, 5, -3), "chest": Vector3(6, 0, 8), "neck": Vector3(10, 0, 0), "head": Vector3(26, 0, 15), "armL": Vector3(4, 0, 13), "armR": Vector3(-16, 0, 9), "foreL": Vector3(-8, 0, 0), "foreR": Vector3(-14, 0, 0), "on": [Vector4(.17, .03, 34, 0), Vector4(-.13, .29, 22, 70)], "mouth": .5},
	CROUCH: {"hips": Vector3(18, 0, 0), "at": Vector2(-.026, -.093), "low": .36, "chest": Vector3(23, 0, 14), "neck": Vector3(14, 0, 0), "head": Vector3(20, 0, 10), "arm": Vector3(-52, 0, 4), "fore": Vector3(-6, 0, 0), "on": [Vector3(.085, .03, 12), Vector3(-.080, -.02, 14)], "armL": Vector3(-49, 1, 5), "foreL": Vector3(-20, -2, 3), "armR": Vector3(-59, 4, 34), "foreR": Vector3(-10, 1, -3)},
	TUG: {"chest": Vector3(5, 0, 0), "arm": Vector3(-76, 6, -8), "fore": Vector3(-8, 0, 0), "on": [Vector3(.074, .055, 6), Vector3(-.072, -.045, 10)]},
}
static var _pair: ArrayMesh
static var _lines := {}                  # how far the mouth is open, thirty times a second: tools/build_doll_says.py
var size := .4                           # real metres for one of the sculptor's
var wood := false                        # a dummy: it has a jaw, and knees that bend
var pose := STAND: set = _take
var quick := 9.0                         # how fast the joints get where they are going
var look := Vector3.INF                  # what her head turns to. INF: straight on
var eyes := Vector3.INF                  # and only her eyes
var turned := Vector2.ZERO               # her head by hand: round, and down
var most := 1.30                         # how far round it goes
var jerk := .16                          # her head goes round in steps this large. 0: smoothly
var clicks := true
var jaw := 0.0
var lid := 0.0                           # 1: eyes shut
var weighted := true                     # they shut by themselves when she is laid down
var pace := 0.0                          # for a script that moves her by itself: so many metres a second, and her feet go along
var shiver := 0.0
var ground := 0.0                        # how high the floor is that she falls on, in whatever she is in
var rig: Node3D
var s: Skeleton3D
var mat: ShaderMaterial
var glass: ShaderMaterial
var body: MeshInstance3D
var loose := .10                         # how much her limbs swing after her: the dummies 1
var _b := {}
var _ix := PackedInt32Array()
var _poses := {}                         # what is in POSE, ready to use
var _w: Array[Quaternion] = []           # where the joints want to be
var _q: Array[Quaternion] = []           # where they are
var _from: Array[Quaternion] = []
var _f: Array[Quaternion] = []           # and what you see: with everything that swings
var _hips := Transform3D(Basis.IDENTITY, Vector3(0, HIPS, 0))
var _hips_w := Transform3D.IDENTITY
var _hips_from := Transform3D.IDENTITY
var _k := 1.0
var _over := .5                          # seconds from one pose to the next
var _falls := false                      # and that she lets herself fall into it
var _mouth := 0.0
var _next_poses: Array = []              # [pose, seconds, falls, how hard she hits it]
var _hit := 0.0
var _act := ""                           # fall, fold, down, up, unfold, climb, hold, hang, tug
var _after := Callable()                 # and what she does then
var _u := 0.0
var _tilt := Transform3D.IDENTITY        # all of her, leaning, lying or hanging: in her own measure
var _th := 0.0                           # leaning over that far, and how fast
var _om := 0.0
var _way := Vector3.FORWARD
var _dizzy := 0.0                        # rocking to and fro until she stands
# falling: the middle of her, along _way and up
var _cor: Array[Vector2] = []
var _cx := Vector2.ZERO
var _cv := Vector2.ZERO
var _aside := Vector3.ZERO
var _low := 0.0
var _rest := 0.0
var _left := 0.0
var _hinge := NAN
var _foot_at := Vector2.ZERO             # the corner she stands on, from her middle
var _pushed := false
var _quiet := 0.0
var _loud := false
# steps: everything in the space of whatever she stands in
var _walks := false
var _path := PackedVector2Array()
var _sum := PackedFloat32Array()
var _s := 0.0
var _fast := .2
var _end := NAN
var _foot: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _toes: Array[float] = [0.0, 0.0]
var _mid := Vector2.ZERO
var _facing := 0.0
var _swing := 1
var _su := 0.0
var _long := .45
var _a := Vector2.ZERO
var _b2 := Vector2.ZERO
var _z := Vector2.ZERO
var _ma := Vector2.ZERO
var _mz := Vector2.ZERO
var _ya := 0.0
var _yz := 0.0
var _fa := 0.0
var _fz := 0.0
var _wag := 0.0
var _wa := 0.0
var _wagz := 0.0
var _down := true
# holding on to something
var _grip: Array[Vector3] = [Vector3.INF, Vector3.INF]          # in the space she is in
var _held: Array[float] = [0.0, 0.0]
var _over_it: Array[float] = [0.0, 0.0]
var _lies: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]          # climbing: which way the fingers point there, and which way the palm looks
var _c0 := Vector3.ZERO
var _c1 := Vector3.ZERO
var _hung := Vector3.ZERO
var _start := Vector3.ZERO
var _along := Vector3.BACK
var _up := false
var _pulls := 1
var _nf := 9999
var _n := 0
var _stride := .2
var _total := 0.0
var _wall := 0.0
var _rim := INF
var _off := .3
var _yc := 1.0
var _knee := 0.0
# what swings after her: arms, forearms, thighs, shins, the head. Two angles each, and how fast
var _lag := PackedVector2Array()
var _lagv := PackedVector2Array()
var _was := Vector3.ZERO
var _v := Vector3.ZERO
var _fresh := true
# nothing jumps: what you saw last, and how far that is from where she should be, going to nothing
var _seen: Array[Quaternion] = []
var _seen_h := Transform3D.IDENTITY
var _miss: Array[Quaternion] = []
var _miss_q := Quaternion.IDENTITY
var _miss_p := Vector3.ZERO
var _melt := 0.0
var _new := false
var _still := true                       # there is nothing before this picture
var _id := "doll_rose"
var _dt := .014
var _yaw := 0.0
var _nod := 0.0
var _gaze := Vector2.ZERO
var _shut := 0.0
var _said := 0.0
var _say := ""
var _j := 0.0
var _t := randf() * 9.0
var _blink := 4.0
var _head_fix := Basis.IDENTITY

func setup(id: String, colours := "", height := .60, iris := Color(.13, .24, .38), skin := Color(.80, .56, .47)) -> Doll:
	size = height / 1.5; _id = id if OUT.has(id) else "doll_rose"; wood = id == "doll_dummy"; _cor.resize(8); loose = 1.0 if wood else .10; rig = Node3D.new(); rig.scale = Vector3.ONE * size; rig.position.y = -.010 * size if id == "doll_penny" else 0.0; add_child(rig)          # Penny's soles are a little thinner
	mat = ShaderMaterial.new(); mat.shader = load("res://episodes/no_strings_attached/doll.gdshader"); wear(colours if colours != "" else id); for k in ["n", "r"]: mat.set_shader_parameter("tex_" + k, load("res://art/%s_%s.png" % [id, k]))
	var m := Build.model(rig, id, mat); s = m.find_children("*", "Skeleton3D", true, false)[0]; body = m.find_children("*", "MeshInstance3D", true, false)[0]; body.custom_aabb = AABB(Vector3(-1.2, -.6, -1.2), Vector3(2.4, 2.6, 2.4))
	for i in s.get_bone_count(): _b[s.get_bone_name(i)] = i
	_ix.clear(); for k in BONES: _ix.append(_b[k])
	_w.resize(15); _q.resize(15); _from.resize(15); _f.resize(15); _seen.resize(15); _miss.resize(15); _lag.resize(9); _lagv.resize(9)
	glass = ShaderMaterial.new(); glass.shader = load("res://episodes/no_strings_attached/glass_eye.gdshader"); glass.set_shader_parameter("iris", iris); glass.set_shader_parameter("skin", skin)
	var at := BoneAttachment3D.new(); s.add_child(at); at.bone_name = "head"; var e := MeshInstance3D.new(); e.mesh = _balls(); e.material_override = glass; e.position = HEAD - NECK; e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; at.add_child(e)
	snap(pose); return self

func wear(colours: String) -> void: mat.set_shader_parameter("tex_a", load("res://art/%s_a.png" % colours))
static func _balls() -> ArrayMesh:
	if _pair != null: return _pair
	var v := PackedVector3Array(); var n := PackedVector3Array(); var ix := PackedInt32Array(); var a := 18; var b := 10
	for sx: float in [1.0, -1.0]:
		var o := v.size()
		for j in b + 1:
			for i in a + 1: var th := PI * .72 * j / b; var ph := TAU * i / a; var d := Vector3(sin(th) * cos(ph), sin(th) * sin(ph), cos(th)); v.append(Vector3(EYE.x * sx, EYE.y, EYE.z) + d * BALL); n.append(d)
		for j in b:
			for i in a: var q := o + j * (a + 1) + i; ix.append_array([q, q + 1, q + a + 1, q + 1, q + a + 2, q + a + 1])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_INDEX] = ix; _pair = ArrayMesh.new(); _pair.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); return _pair

func _take(to: int) -> void:
	pose = to; if _inner: return
	_leave(); if _made(to)[6] or (_made(to)[4] as Array).is_empty(): _walks = false
	_go(4.6 / maxf(quick, .1), false)
## The same, but for what she does by herself.
func _own_pose(to: int, sec: float, falls := false) -> void: _inner = true; pose = to; _inner = false; _go(sec, falls)
func _go(sec: float, falls: bool) -> void:
	_k = 0.0; _over = maxf(sec, .01); _falls = falls; _hips_from = _hips; for i in 15: _from[i] = _q[i]
var _inner := false
## At once, without getting there.
func snap(to: int) -> void:
	_inner = true; pose = to; _inner = false; _leave(); _walks = false; _k = 1.0; if s == null: return
	_tilt = Transform3D.IDENTITY; _dizzy = 0.0; _fresh = true; _held[0] = 0.0; _held[1] = 0.0; _mouth = _made(pose)[3]; for i in 9: _lag[i] = Vector2.ZERO; _lagv[i] = Vector2.ZERO
	_new = false; _still = true; _melt = 0.0; _wanted(0.0); _hips = _hips_w; for i in 15: _q[i] = _w[i]
	_put(); _yaw = _aim().x; _nod = _aim().y; _gaze = Vector2.ZERO; _still = true; _put()
static func said(id: String) -> Array:
	if _lines.is_empty(): _lines = JSON.parse_string(FileAccess.get_file_as_string("res://episodes/no_strings_attached/says.json"))
	return _lines.get(id, [])
func say(id: String) -> void: _say = id; _said = 0.0
func hush() -> void: _say = ""
func head_at() -> Vector3: return s.global_transform * s.get_bone_global_pose(_b["head"]) * (HEAD - NECK)
func face() -> Vector3: return (s.global_basis * s.get_bone_global_pose(_b["head"]).basis).z.normalized()
func hand_at(left: bool) -> Vector3: return s.global_transform * s.get_bone_global_pose(_b["handL" if left else "handR"]) * Vector3((.02 if left else -.02), -.05, .02)

# ---------------------------------------------------------------- what they can be told to do

## Along these points on the floor, rocking from one foot to the other. Emits arrived. speed in metres a second, .1 to .9.
func step_to(points: Array, speed := .22) -> float:
	_stands_up(); var w := PackedVector2Array([_middle()]); var sum := PackedFloat32Array([0.0])
	for p: Vector3 in points: var o := _own(p); var f := Vector2(o.x, o.z); if f.distance_to(w[-1]) > .004: sum.append(sum[-1] + f.distance_to(w[-1])); w.append(f)
	_path = w; _sum = sum; _s = 0.0; _fast = maxf(speed / _large(), .02); _end = NAN; _starts(); return _sum[-1] / _fast + 1.0
## On the spot, a little further round with every step.
func face_to(at: Vector3) -> float:
	_stands_up(); var o := _own(at); var m := _middle(); return _walk_to(m, atan2(o.x - m.x, o.z - m.y))
## She topples over, that way (backwards, if you do not say), and stays on what she stands on. A porcelain doll goes in one piece, a dummy folds up.
func drop(way := Vector3.INF) -> float:
	if _act == "down": done.emit.call_deferred("drop"); return .1
	var l := _level(way, Vector3.FORWARD); _leave()
	if wood: _walks = false; _own_pose(CRUMPLE, .38, true); _next_poses = [[LIMP, .42, true, .7]]; _hit = 1.0; _act = "fold"; return .85
	_launch(l, Vector2.ZERO, 0.0, 0.0); _act = "fall"; _own_pose(FLAT, 1.0); return 1.4
## Off the board she sits or stands on and down to the floor, which is at ground. edge: how many metres it is from her to the edge.
func fall(way := Vector3.INF, edge := .05) -> float:
	var l := _level(way, Vector3.BACK); _leave(); _launch(l, Vector2.ZERO, 0.0, (ground - position.y) / size); _hinge = edge / size; _pushed = true; _act = "fall"; return 1.6 + sqrt(maxf(position.y - ground, 0.0) * 2.0 / 9.8)
## Thrown, with this speed (metres a second, as the hand had it). She turns over in the air and lies where she comes down, on ground.
func fling(v: Vector3) -> float:
	var l := _level(v, Vector3.BACK); var o := v / _large(); var from := (_tilt * _hips).origin; _leave(); _launch(l, Vector2(Vector2(o.x, o.z).length(), o.y) / size, randf_range(5.0, 8.0), (ground - position.y) / size); _act = "fall"; _own_pose(FLAT, .5)
	var h := maxf(position.y + from.y * size - ground - .1, 0.0); return (o.y + sqrt(maxf(o.y * o.y + 19.6 * h, 0.0))) / 9.8 + .7
## And on her feet again, a little at a time, as if somebody pulled her up by her head.
func get_up() -> float:
	if _act == "fall" or _act == "fold": _after = get_up; return 4.0
	if _act != "down": pose = STAND; return .5
	_u = 0.0; if wood: _next_poses = [[CROUCH, .85, false, .25], [STAND, 1.1, false, .2]] if pose == LIMP else [[STAND, 1.1, false, .2]]; _own_pose(PULLED if pose == LIMP else CROUCH, .95); _hit = .3; _act = "unfold"; return 2.9 if pose == PULLED else 2.05
	_act = "up"; _c0.x = _th; _own_pose(STAND, 2.4); return 2.4
## Hand over hand from here to there, her face to it. Both places are on what she climbs, where her feet are. over: there is an edge up there, she goes over it and stands on top, there.
## If she stands somewhere else she walks to the foot of it first.
func climb(from: Vector3, to: Vector3, over := false) -> float:
	_c0 = _own(from); _c1 = _own(to); _up = over; var d := _c1 - _c0; _z = Vector2(_c1.x, _c1.z); _along = Vector3(d.x, 0, d.z); _along = _along.normalized() if _along.length() > .02 else _ahead(rotation.y)
	_wall = d.y / size if over else d.length() / size; _off = OUT[_id][0][1].x + .02 if not wood else .17; var stride := .25 if wood else .20; _rim = d.y / size if over else INF; if over: _c1 = Vector3(_c0.x, _c1.y, _c0.z)
	_total = _wall - _front(1).y + .30 if over else _wall; _pulls = maxi(1, ceili(_total / stride)); _stride = _total / _pulls; _nf = clampi(ceili((_wall - WAIST) / _stride), 0, _pulls) if over else 9999
	var foot := _c0 - _along * (_off + .05) * size; var long := _pulls * PULL + (FOLD + 2.6 if over else 0.0); _leave()
	if absf(position.y - _c0.y) < .06 * size and Vector2(foot.x - position.x, foot.z - position.z).length() > .04 * size: _stands_up(); _after = _starts_climbing; return long + _walk_to(Vector2(foot.x, foot.z), atan2(_along.x, _along.z))
	_starts_climbing(); return long
## She hangs from this place by her hands, wriggles, and swings when it moves. Say it again and again for something that moves. INF: she lets go and falls.
func hold_on(at: Vector3) -> void:
	if at == Vector3.INF:
		if _act == "hang": fling(_around().basis * _v)
		return
	_c1 = _own(at); if _act == "hang": return
	var h := _own((hand_at(true) + hand_at(false)) * .5); _leave(); _walks = false; _act = "hang"; _u = 0.0; _z = Vector2(1.4, 0); _c0 = h; _start = h; _total = clampf(h.distance_to(_c1) / size * .22, .22, .7); _was = h; _v = Vector3.ZERO; _hung = h; _lag[8] = Vector2.ZERO; _lagv[8] = Vector2.ZERO; _own_pose(HANG, .3)
## Both hands on it, and she throws herself back, again and again. She walks up to it if it is too far away. INF: she lets go.
func tug(on: Vector3) -> void:
	if on == Vector3.INF:
		if _act == "tug" or _after == _starts_tugging: _leave(); _own_pose(STAND, .5)
		return
	_c1 = _own(on); if _act == "tug" or _walks and _after == _starts_tugging: return
	_leave(); var o := Vector2(_c1.x - position.x, _c1.z - position.z); var up := _c1.y - position.y - 1.06 * size; var far := sqrt(maxf(.050 * size * size - up * up, .012 * size * size)); var to := Vector2(_c1.x, _c1.z) - o.normalized() * far
	if absf(o.length() - far) > .05 * size or absf(wrapf(atan2(o.x, o.y) - rotation.y, -PI, PI)) > .3: _stands_up(); _after = _starts_tugging; _walk_to(to, atan2(o.x, o.y)); return
	_starts_tugging()
## Her hands at these places, and there they stay, whatever the rest of her does. INF for a hand that is let go.
func hands_on(left: Vector3, right: Vector3) -> void: _grip[0] = _own(left) if left != Vector3.INF else left; _grip[1] = _own(right) if right != Vector3.INF else right
## Whether she sits, or is on her way to sitting.
func sits() -> bool: return _made(pose)[6]
## Whether she is still at something she was told to do.
func busy() -> bool: return _walks or _act in ["fall", "fold", "unfold", "up", "climb"]

# ---------------------------------------------------------------- how that comes about

static func _ahead(yaw: float) -> Vector3: return Vector3(sin(yaw), 0, cos(yaw))
func _around() -> Transform3D: var n := get_parent_node_3d(); return n.global_transform if n != null else Transform3D.IDENTITY
func _large() -> float: return _around().basis.x.length()
func _own(p: Vector3) -> Vector3: return _around().affine_inverse() * p
## A direction in the scene as she sees it, level.
func _level(v: Vector3, other: Vector3) -> Vector3:
	if v == Vector3.INF: return other
	var l := global_basis.inverse() * v; l.y = 0.0; return l.normalized() if l.length() > .0001 else other
func _middle() -> Vector2: return (_foot[0] + _foot[1]) * .5 if _walks else Vector2(position.x, position.z)
## Whatever she was at, she stops, and goes on from there.
func _leave() -> void:
	_new = true; _act = ""; _next_poses.clear(); _after = Callable(); _path = PackedVector2Array(); _end = NAN; _grip[0] = Vector3.INF; _grip[1] = Vector3.INF; _hinge = NAN
	if _tilt != Transform3D.IDENTITY: _hips = _tilt * _hips; _tilt = Transform3D.IDENTITY; _go(.5, false)
func _stands_up() -> void: _leave(); var P := _made(pose); if (P[4] as Array).is_empty() or P[6] or P[5] > 0.0 or pose == TUG: _own_pose(STAND, .6)
func _walk_to(at: Vector2, yaw: float) -> float:
	var m := _middle(); _path = PackedVector2Array([m]); _sum = PackedFloat32Array([0.0]); var d := m.distance_to(at); if d > .004: _path.append(at); _sum.append(d)
	_s = 0.0; _fast = .22; _end = yaw; _starts(); return d / _fast + absf(wrapf(yaw - _facing, -PI, PI)) / .5 * .45 + .5
func _goes_on() -> void: if _after.is_valid(): var f := _after; _after = Callable(); f.call()
## Her origin somewhere else (as she sees it, and turned by yaw), and she herself where she was.
func _moves_origin(o: Vector3, yaw: float) -> void:
	var M := Transform3D(Basis(Vector3.UP, yaw), o); _tilt = M.affine_inverse() * _tilt; position += transform.basis * (o * size); rotation.y += yaw

## A pose, ready to use: the joints, her hips, how far the mouth hangs open, where the feet stand, how far she is down, whether she sits.
func _made(p: int) -> Array:
	if _poses.has(p): return _poses[p]
	var q: Dictionary = POSE[p]; var js: Array[Quaternion] = []; for k: String in BONES:
		var right := k.ends_with("R"); var e: Vector3 = q.get(k, q.get(k.left(-1), Vector3.ZERO) if right or k.ends_with("L") else Vector3.ZERO); if right: e = Vector3(e.x, -e.y, -e.z)
		js.append(Quaternion.from_euler(e * PI / 180.0))
	var sit := q.has("sits"); var hem := .12 if _id == "doll_bonnet" and not sit else 1.0; var at: Vector2 = q.get("at", Vector2.ZERO) * hem          # her skirt reaches the floor, and would go through it if she put her weight on one foot
	var h := Transform3D(Basis.from_euler((q.get("hips", Vector3.ZERO) as Vector3) * Vector3(hem, 1, hem) * PI / 180.0), Vector3(at.x, float(q.get("up", SEAT_WOOD if wood else SEAT)) if sit else HIPS, at.y))
	# a skirt is no trousers: her legs do not go far apart in it
	if not wood and not sit: for i: int in [9, 10, 12, 13]: js[i] = Quaternion.IDENTITY.slerp(js[i], .28)
	var C := h * Transform3D(Basis(js[0]), Vector3(0, .16, 0)); for i in 2: var w: Vector3 = q.get("wristL" if i == 0 else "wristR", Vector3.INF); if w != Vector3.INF: _arm(js, i, C.affine_inverse() * w, 0.0, 1.0, q.get("elbowL" if i == 0 else "elbowR", ELBOW))
	for i in 2:
		var to: Vector3 = q.get("fingersL" if i == 0 else "fingersR", Vector3.ZERO); if to == Vector3.ZERO: continue
		var palm: Vector3 = q.get("palmL" if i == 0 else "palmR", Vector3.DOWN); var n := 3 + 3 * i; js[n + 2] = (C.basis.get_rotation_quaternion() * js[n] * js[n + 1]).inverse() * _flat(i, to, palm)
	var on: Array = q.get("on", []).duplicate(); if hem < 1.0: for i in on.size(): var f: Vector3 = on[i]; var x := APART * (1.0 - 2.0 * i); on[i] = Vector3(lerpf(x, f.x, hem), f.y * hem, f.z)
	if sit: for i in on.size(): var f: Vector4 = on[i]; var pitch := deg_to_rad(f.w); var up := ANKLE * cos(pitch) + .057 * sin(pitch); var y := deg_to_rad(f.z) * (1.0 - 2.0 * i); _leg(js, h, i, Vector3(f.x, up, f.y), Quaternion(Vector3.UP, y) * Quaternion(Vector3.RIGHT, -pitch), Vector3(sin(y), 1.2, cos(y)))
	_poses[p] = [js, h, 0, float(q.get("mouth", 0.0)), on, float(q.get("low", 0.0)), sit]; return _poses[p]

## How a hand is turned when its fingers point there and its palm looks that way.
static func _flat(i: int, to: Vector3, palm: Vector3) -> Quaternion: var sx := 1.0 - 2.0 * i; return Quaternion(Basis.looking_at(-to, -palm) * Basis.looking_at(-Vector3(.534 * sx, -.685, .495), -Vector3(-.489 * sx, -.728, -.48)).inverse())

## Where every joint wants to be now.
func _wanted(dt: float) -> void:
	var P := _made(pose); var js: Array = P[0]; for i in 15: _w[i] = js[i]
	_hips_w = P[1]; var on: Array = P[4]
	if _walks: _on_feet(dt)
	elif not on.is_empty() and not P[6]:
		var l: Vector3 = on[0]; var r: Vector3 = on[1]; _stand(Vector2(l.x, l.y), deg_to_rad(l.z), 0.0, Vector2(r.x, r.y), -deg_to_rad(r.z), 0.0, P[5])
	if _act == "climb":
		# the leg on the side that pulls comes up, and a dummy's legs hang down when he lies on the edge
		var hang := clampf(_th - .06, 0.0, 2.0) * smoothstep(.64, .78, _yc) if wood else 0.0; var room := .26 if _th < .1 else 0.0; for i in 2: var up := _knee if i == _n % 2 else 0.0; _w[9 + 3 * i] = Quaternion(Vector3.RIGHT, -hang - up * (room if wood else .10) - (.12 if wood else 0.0)) * _w[9 + 3 * i]; _w[10 + 3 * i] = _w[10 + 3 * i] * Quaternion(Vector3.RIGHT, up * (room * 2.2 if wood else .08))

## Both feet on the floor, and her hips as high as her legs let them be. up: how far a foot is in the air.
func _stand(l: Vector2, ly: float, lu: float, r: Vector2, ry: float, ru: float, low: float) -> void:
	var H := _hips_w; var B := H.basis; var jl := H.origin + B * Vector3(.066, -.02, 0); var jr := H.origin + B * Vector3(-.066, -.02, 0); var long := THIGH + SHIN - .001 - (.012 if wood else 0.0)
	var hl := ANKLE + lu + sqrt(maxf(long * long - (jl.x - l.x) * (jl.x - l.x) - (jl.z - l.y) * (jl.z - l.y), .01)) - (jl.y - H.origin.y); var hr := ANKLE + ru + sqrt(maxf(long * long - (jr.x - r.x) * (jr.x - r.x) - (jr.z - r.y) * (jr.z - r.y), .01)) - (jr.y - H.origin.y)
	_hips_w.origin.y = minf(hl, hr) - low; _leg(_w, _hips_w, 0, Vector3(l.x, ANKLE + lu, l.y), Quaternion(Vector3.UP, ly), _ahead(ly) + Vector3(0, .5, 0)); _leg(_w, _hips_w, 1, Vector3(r.x, ANKLE + ru, r.y), Quaternion(Vector3.UP, ry), _ahead(ry) + Vector3(0, .5, 0))
	if _id != "doll_bonnet": return
	# hers reaches the floor: it hangs straight down, whatever goes on under it, and only the tips of her shoes come out
	var Q := _hips_w.basis.get_rotation_quaternion(); var level := Quaternion(Vector3.UP, atan2(_hips_w.basis.z.x, _hips_w.basis.z.z))
	for i in 2:
		var n := 9 + 3 * i; var R1 := level.slerp(Q * _w[n], .10); var R2 := Q * _w[n] * _w[n + 1]; var toes := R2 * _w[n + 2]
		var sx := 1.0 - 2.0 * i; var c := R2 * Vector3(.001 * sx, -.2748, -.010); var d := Q * _w[n] * Vector3(.003 * sx, -.28, .006) - R1 * Vector3(.003 * sx, -.28, .006) + c; d.y = 0.0; d = d.limit_length(.20); d.y = -sqrt(.0756 - d.length_squared()); R2 = Quaternion(c.normalized(), d.normalized()) * R2
		_w[n] = Q.inverse() * R1; _w[n + 1] = R1.inverse() * R2; _w[n + 2] = R2.inverse() * toes
## One leg, to an ankle that is there with its toes that way, and a knee that points to pole.
func _leg(into: Array[Quaternion], H: Transform3D, i: int, at: Vector3, toes: Quaternion, pole: Vector3) -> void:
	var sx := 1.0 - 2.0 * i; var d := at - H * Vector3(.066 * sx, -.02, 0); var D := clampf(d.length(), .06, THIGH + SHIN - .0005); d = d.normalized(); var ca := clampf((THIGH * THIGH + D * D - SHIN * SHIN) / (2.0 * THIGH * D), -1.0, 1.0); var f := (pole - d * pole.dot(d)).normalized()
	var k := d * ca + f * sqrt(1.0 - ca * ca); var g := (d * D - k * THIGH).normalized(); var B := H.basis.get_rotation_quaternion(); var R1 := Quaternion((B * Vector3(.0107 * sx, -.99971, .0214)).normalized(), k) * B; var R2 := Quaternion((R1 * Vector3(.0036 * sx, -.99933, -.0363)).normalized(), g) * R1
	var n := 9 + 3 * i; into[n] = B.inverse() * R1; into[n + 1] = R1.inverse() * R2; into[n + 2] = R2.inverse() * toes
## An arm to a place as her chest sees it. short: how far before it the wrist stops.
func _arm(into: Array[Quaternion], i: int, at: Vector3, short: float, much: float, pole: Vector3) -> void:
	var sx := 1.0 - 2.0 * i; var d := at - Vector3(.128 * sx, .265, -.004); var D := clampf(d.length() - short, .08, .3605); d = d.normalized(); var ca := clampf((.0371 + D * D - .0287) / (2.0 * .1927 * D), -1.0, 1.0); var p := Vector3(pole.x * sx, pole.y, pole.z); p = (p - d * p.dot(d)).normalized()
	var k := d * ca + p * sqrt(1.0 - ca * ca); var g := (d * D - k * .1927).normalized(); var R1 := Quaternion(Vector3(.3529 * sx, -.9343, .0519).normalized(), k); var R2 := Quaternion((R1 * Vector3(.2598 * sx, -.9447, .2008).normalized()).normalized(), g) * R1; var n := 3 + 3 * i
	into[n] = into[n].slerp(R1, much); into[n + 1] = into[n + 1].slerp(R1.inverse() * R2, much)
## Where that wrist is, as her chest sees it.
func _wrist(i: int) -> Vector3: var sx := 1.0 - 2.0 * i; var n := 3 + 3 * i; return Vector3(.128 * sx, .265, -.004) + _f[n] * (Vector3(.068 * sx, -.180, .010) + _f[n + 1] * Vector3(.044 * sx, -.160, .034))
## Neither feet nor hands go through what she lies or stands on, whatever swings. H: where her hips are, low: how high that is.
func _keeps_up(H: Transform3D, low: float, arms: bool) -> void:
	var B := H.basis.get_rotation_quaternion(); var C := H * Transform3D(Basis(_f[0]), Vector3(0, .16, 0)); var Q := B * _f[0]
	for i in 2:
		var n := 9 + 3 * i; var sx := 1.0 - 2.0 * i; var J := H * Vector3(.066 * sx, -.02, 0); var q := B * _f[n]; var K := J + q * Vector3(.003 * sx, -.28, .006); q = q * _f[n + 1]; var A := K + q * Vector3(.001 * sx, -.2748, -.010); q = q * _f[n + 2]
		var kneel := low + .055 - K.y; if kneel > 0.0: var e := K - J; var dy := clampf(e.y + kneel, -THIGH, THIGH); e.y = 0.0; e += B * Vector3(0, .01, .01) * Vector3(1, 0, 1); e = J + e.normalized() * sqrt(THIGH * THIGH - dy * dy) + Vector3(0, dy, 0); A += e - K; K = e
		var deep := A.y + minf((q * Vector3(0, -.084, -.045)).y, (q * Vector3(0, -.078, .115 if not wood else .148)).y) - low; if deep < -.001 or kneel > 0.0: _leg(_f, H, i, A - Vector3(0, minf(deep, 0.0), 0), q, (K - J.lerp(A, .5)).normalized() + Vector3(0, .15, .05) * minf(-deep * 20.0, 1.0))
		if not arms: continue
		# an arm that would go into the floor is pushed aside and lies on it
		n = 3 + 3 * i; J = C * Vector3(.128 * sx, .265, -.004); q = Q * _f[n]; K = J + q * Vector3(.068 * sx, -.180, .010); q = q * _f[n + 1]; A = K + q * Vector3(.044 * sx, -.160, .034); q = q * _f[n + 2]
		deep = minf(K.y - .035, minf(A.y - .025, (A + q * Vector3(.035 * sx, -.075, .035)).y - .012)) - low; if deep >= 0.0: continue
		var d := A - J; var long := d.length(); var down := clampf(J.y - low - .068, -.2, long * .97); d.y = 0.0; d += (B * Vector3(0, .10, .02)) * Vector3(1, 0, 1); d = d.normalized() * sqrt(long * long - down * down) - Vector3(0, down, 0)
		var pole := C.basis.inverse() * Vector3.UP; pole.x *= sx; _arm(_f, i, C.affine_inverse() * (J + d), 0.0, smoothstep(0.0, .05, -deep), pole)

# ---- steps

func _starts() -> void:
	if _walks: return
	_walks = true; _mid = Vector2(position.x, position.z); _facing = rotation.y; _down = true; _su = 1.0; _swing = 0 if randf() < .5 else 1; _wag = 0.0; _wa = 0.0; _wagz = 0.0; _mz = _mid; _fz = _facing; var on: Array = _made(pose)[4]
	for i in 2: var o: Vector3 = on[i] if on.size() == 2 and on[i] is Vector3 else Vector3(APART * (1.0 - 2.0 * i), 0, 0); _foot[i] = _mid + _turn(Vector2(o.x, o.y), _facing) * size; _toes[i] = _facing + deg_to_rad(o.z) * (1.0 - 2.0 * i)
static func _turn(v: Vector2, yaw: float) -> Vector2: var c := cos(yaw); var n := sin(yaw); return Vector2(v.x * c + v.y * n, -v.x * n + v.y * c)
## Which foot, where to, how fast. false: she is where she wanted to be, and stands.
func _next() -> bool:
	var N := Vector2(position.x, position.z); var own := not _path.is_empty(); var fast := _fast if own else pace; var most_ := (.36 if wood else (.20 if _id == "doll_bonnet" else .30)) * size; _long = clampf(most_ / maxf(fast, .001), .13, .46); var c := minf(fast * _long, most_ * 1.28)
	for _try in 2:
		_swing = 1 - _swing; var i := _swing; var o := APART * size * (1.0 - 2.0 * i); var y: float; var b: Vector2; var s2 := _s
		if own:
			var all := _sum[-1]; var goal := _facing; if _s < all - .001: goal = Moves.Steps._tangent(_path, _sum, minf(_s + c * .5, all)) if is_nan(_end) or all - _s > .8 * size else _end
			elif not is_nan(_end): goal = _end
			var turn := wrapf(goal - _facing, -PI, PI); var now := clampf(turn, -.5, .5); y = _facing + now; s2 = minf(_s + c * smoothstep(.9, .15, absf(turn - now)), all); if all - s2 < c * .25: s2 = all
			b = Moves.Steps._on(_path, _sum, s2) + _turn(Vector2(o, 0), y)
		else: y = rotation.y; b = N + _turn(Vector2(o, c * 1.5 if pace > 0.0 else 0.0), y)
		b = _past(i, b, y)
		if b.distance_to(_foot[i]) < .012 * size and absf(wrapf(y - _toes[i], -PI, PI)) < .05: continue
		_s = s2; _a = _foot[i]; _b2 = b; _ya = _toes[i]; _yz = y; _ma = _mid; _mz = (_foot[1 - i] + b) * .5; _fa = _facing; _fz = y; _wa = _wag; _wagz = (.17 if i == 1 else -.17) * clampf(c / most_, .25, 1.0) * (1.0 if _s < (_sum[-1] if own else INF) else 0.0); return true
	return false
## Not through the foot she stands on, but round it.
func _past(i: int, at: Vector2, yaw: float) -> Vector2:
	var o := 1 - i; var d := _turn(at - _foot[o], -_toes[o]) / size; var st := 1.0 - 2.0 * i; var w := .118 + .10 * minf(absf(wrapf(yaw - _toes[o], -PI, PI)), .8) - 1.0 * d.y * d.y; return at + _turn(Vector2(maxf(w - d.x * st, 0.0) * st, 0), _toes[o]) * size
func _stepping(dt: float) -> void:
	if not _walks:
		if pace > .001 and not (_made(pose)[4] as Array).is_empty() and not _made(pose)[6] and _act == "": _starts()
		else: return
	if _k < 1.0 and _su >= 1.0: return                 # on her feet first
	_su += dt / _long; if _su >= _lands() and not _down:
		_down = true; _foot[_swing] = _b2; _toes[_swing] = _yz; _dizzy = maxf(_dizzy, .55); stepped.emit(_swing == 0); if clicks: Snd.play(("dl_shoe%d" % (randi() % 4)) if wood else ("dl_foot%d" % (randi() % 6)), self, -9.0, "World", .5, randf_range(.94, 1.06))
	if _su >= 1.0:
		var rest := _su - 1.0; _mid = _mz; _facing = _fz; _wag = _wagz
		if not _next():
			_walks = false; var way := not _path.is_empty(); _path = PackedVector2Array(); _end = NAN; _go(.35, false)
			if way: position = Vector3(_mid.x, position.y, _mid.y); rotation.y = _facing; _wanted(0.0); if _after.is_valid(): _goes_on()
			if way and not _walks and _act == "": arrived.emit(); done.emit("steps")
			return
		_su = minf(rest * .5, .1); _down = false
	# falling forward, and stopping dead
	var x := clampf((_su - .14) / (_lands() - .14), 0.0, 1.0); var g := x * x * (1.6 - .6 * x); _mid = _ma.lerp(_mz, g); _facing = _fa + wrapf(_fz - _fa, -PI, PI) * g; _wag = lerpf(_wa, _wagz, g)
	if not _path.is_empty(): position = Vector3(_mid.x, position.y, _mid.y); rotation.y = _facing
## When a foot is down again: early, and then she waits. In a hurry there is hardly time for that.
func _lands() -> float: return lerpf(.64, .84, smoothstep(.40, .16, _long))
## The same, on her legs.
func _on_feet(_dt: float) -> void:
	var N := Vector2(position.x, position.z); var y := rotation.y; var i := _swing; var st := 1.0 - 2.0 * (1 - i); var x := clampf((_su - .08) / (_lands() - .08), 0.0, 1.0); var b := 4.0 * x * (1.0 - x) if not _down else 0.0; var f: Vector2 = _foot[i]; var fy: float = _toes[i]
	if not _down: var g := x * x * (1.7 - .7 * x); fy = _ya + wrapf(_yz - _ya, -PI, PI) * g; f = _past(i, _a.lerp(_b2, g), fy)
	var m := _turn(_mid - N, -y) / size; var lift := (.030 if not wood else .022) * b; var B := Basis(Vector3.UP, _facing - y + _wag); _hips_w = Transform3D(B, Vector3(m.x, HIPS, m.y) + B * Vector3(.040 * b * st, 0, 0))
	var pl := _turn((_foot[0] if i == 1 else f) - N, -y) / size; var pr := _turn((_foot[1] if i == 0 else f) - N, -y) / size; var ul := lift if i == 0 else 0.0; var ur := lift if i == 1 else 0.0; var long := THIGH + SHIN - .001 - (.012 if wood else 0.0)
	# as far over as it takes to get that foot off the floor
	var jl := _hips_w * Vector3(.066, -.02, 0); var jr := _hips_w * Vector3(-.066, -.02, 0); var hl := ul + sqrt(maxf(long * long - (jl.x - pl.x) * (jl.x - pl.x) - (jl.z - pl.y) * (jl.z - pl.y), .01)); var hr := ur + sqrt(maxf(long * long - (jr.x - pr.x) * (jr.x - pr.x) - (jr.z - pr.y) * (jr.z - pr.y), .01))
	_hips_w.basis = B * Basis(Vector3.BACK, asin(clampf((hl - hr) / .132, -.32, .32))); var up := (.030 if wood else 0.0) * b
	_stand(pl, (_toes[0] if i == 1 else fy) - y, ul * .8 + (up if i == 0 else 0.0), pr, (_toes[1] if i == 0 else fy) - y, ur * .8 + (up if i == 1 else 0.0), 0.0)
	_w[1] = Quaternion(Vector3.BACK, -.10 * b * st) * _w[1]

# ---- falling: she is one stiff thing with eight corners

## The corners which can touch the floor when she goes that way: four in front of her, four behind.
func _outline() -> void:
	var o: Array = OUT[_id]; var c := _way.z * _way.z; var f: Array = o[0 if _way.z > 0.0 else 1]; var b: Array = o[1 if _way.z > 0.0 else 0]; var s_: Array = o[2]
	for i in 4: _cor[i] = (f[i] as Vector2) * c + (s_[i] as Vector2) * (1.0 - c); var q := (b[i] as Vector2) * c + (s_[i] as Vector2) * (1.0 - c); _cor[4 + i] = Vector2(-q.x, q.y)
func _launch(way: Vector3, v: Vector2, spin: float, low: float) -> void:
	_walks = false; _way = way; _outline(); var c := _hips * MIDDLE; _th = 0.0; _om = spin; _cx = Vector2(c.dot(way), c.y); _cv = v; _aside = c - way * _cx.x - Vector3(0, c.y, 0); _low = low; _rest = 0.0; _left = 0.0; _hinge = NAN; _quiet = 0.0; _foot_at = Vector2.ZERO; _pushed = v != Vector2.ZERO; _loud = true; _dizzy = 0.0
## Always in the same small steps, so that she falls the same way at every frame rate. true: she lies still.
func _tumbles(dt: float) -> bool:
	_left += dt; var g := 9.8 / size; var tall: float = MIDDLE.y + HIPS
	while _left >= STEP:
		_left -= STEP; _quiet -= STEP
		if not is_nan(_hinge):
			# over the edge: slowly at first, and then there is nothing under her
			var r := _cx - Vector2(_hinge, 0); var pull := g * r.x / (r.length_squared() + ROUND); if r.x < .03: pull = maxf(pull, 0.0) + 1.7
			_om += pull * STEP; _th += _om * STEP; r = r.rotated(-_om * STEP); _cx = Vector2(_hinge, 0) + r; _cv = Vector2(r.y, -r.x) * _om; if r.x > r.length() * .86: _hinge = NAN; _own_pose(FLAT, .30)
			continue
		# until she is past the point where she would come back
		if not _pushed: if _th < maxf(atan2(_cor[0].x, tall), atan2(_cor[1].x, tall - _cor[1].y)) + .02: _om += (g * maxf(_foot_at.x, 0.0) + 1.7 * (_foot_at.length_squared() + ROUND)) / ROUND * STEP
		_cv.y -= g * STEP; _cx += _cv * STEP; _om *= 1.0 - .5 * STEP; _th += _om * STEP; var ca := cos(_th); var sa := sin(_th); var deep := 0.0; var on := 0; var hit := 0.0; var from := INF; var to := -INF
		for i in 8:
			var q := _cor[i]; var h := q.y - tall; var r := Vector2(q.x * ca + h * sa, h * ca - q.x * sa); var y := _cx.y + r.y - _low; if y < .012: on += 1; from = minf(from, r.x); to = maxf(to, r.x)
			if y > .001: continue
			if y <= deep: deep = y; _foot_at = r
			var vy := _cv.y - _om * r.x; if vy >= 0.0: continue
			var j := -(1.20 if vy < -1.6 else 1.0) * vy / (1.0 + r.x * r.x / ROUND); var f := clampf(-(_cv.x + _om * r.y) / (1.0 + r.y * r.y / ROUND), -.6 * j, .6 * j); _cv += Vector2(f, j); _om += (r.y * f - r.x * j) / ROUND; hit = maxf(hit, -vy)
		_cx.y -= deep
		# nobody stands on her head: the neck gives way
		if on > 0 and ca < -.30: _om += signf(wrapf(_th - PI, -PI, PI)) * (22.0 if wood else 13.0) * STEP
		var lying := to - from > .6; if lying: _cv *= .95; _om *= .95
		if hit * size > .45 and _quiet <= 0.0: _quiet = .07; _hits(clampf(hit * size / 3.2, 0.0, 1.0))
		_rest = _rest + STEP if lying and _cv.length() < .30 and absf(_om) < .30 else 0.0
	return _rest > .10
func _hits(hard: float) -> void:
	knocked.emit(hard); _kick(hard * .6); if not clicks: return
	if hard > .35 and _loud: _loud = false; Snd.play("dl_fall_wood" if wood else "dl_fall", self, lerpf(-10.0, 0.0, hard), "World", .8, randf_range(.95, 1.05))
	elif hard > .10 and not _loud and wood: Snd.play("dl_clack%d" % (randi() % 4), self, lerpf(-20.0, -8.0, hard), "World", .5, randf_range(.9, 1.1))
func _round(th: float) -> Basis: return Basis(Vector3.UP.cross(_way).normalized(), th)
## Leaning over by th, on whatever corner is on the floor then: she rolls from her shoes on to her skirt and on to her hat.
func _roll(th: float) -> Transform3D:
	var o := 0 if th >= 0.0 else 4; var sg := 1.0 if th >= 0.0 else -1.0; var p := _cor[o]; var x := p.x
	for i in 3:
		var q := _cor[o + i + 1]; var d := q - p; if absf(th) <= atan2(d.y, d.x * sg): break
		x += sg * d.length(); p = q
	var R := _round(th); return Transform3D(R, _way * x - R * (_way * p.x + Vector3(0, p.y, 0)))
## She lies still. Her origin goes to where her feet will be when she gets up again, and a dummy rolls on to his back or his face.
func _settles() -> void:
	_new = true; _act = "down"; _th = wrapf(_th, -PI, PI)
	if not wood: _moves_origin(_tilt.origin - _roll(_th).origin, 0.0); return
	var H := _tilt * _hips; var back := H.basis.z.y >= 0.0; var h := H.basis.y; var yaw := atan2(h.x, h.z) + (PI if back else 0.0); var to: Transform3D = _made(LIMP if back else PRONE)[1]; var o := H.origin - Basis(Vector3.UP, yaw) * Vector3(to.origin.x, 0, to.origin.z); o.y = _low
	_moves_origin(o, yaw); _hips = _tilt * _hips; _tilt = Transform3D.IDENTITY; _own_pose(LIMP if back else PRONE, .32, true)

static func _notch(k: float, n: float) -> float: var f := k * n; var i := floorf(f); return minf((i + smoothstep(0.0, .52, f - i)) / n, 1.0)
## Up in jerks: nothing, a pull, nothing.
static func _pull(k: float, n: int) -> float: var f := k * n; var i := floorf(f); return minf((i + _jump(clampf((f - i - .30) / .42, 0.0, 1.0))) / n, 1.0)
static func _jump(x: float) -> float: return x * x * (1.7 - .7 * x)
func _tick(volume: float) -> void: Snd.play("dl_tick%d" % (randi() % 4), self, volume, "World", .5, randf_range(.85, 1.05))
func _kick(much: float) -> void: for i in 9: _lagv[i] += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * much * 8.0 * loose

func _does(dt: float) -> void:
	_u += dt
	match _act:
		"fall":
			var still := _tumbles(dt); var c := _cx + _cv * _left; var R := _round(_th + _om * _left); _tilt = Transform3D(R, _way * c.x + Vector3(0, c.y, 0) + _aside - R * (_hips * MIDDLE)); if still: _settles(); done.emit("drop"); _goes_on()
		"up":
			var k := minf(_u / 2.4, 1.0); _th = _c0.x * (1.0 - _pull(k, 5)); if clicks and floorf(k * 5.0) != floorf((k - dt / 2.4) * 5.0): _tick(-14.0)
			_tilt = _roll(_th); if k >= 1.0: _tilt = Transform3D.IDENTITY; _dizzy = 1.6; _act = ""; done.emit("up"); _goes_on()
		"climb": _climbs()
		"hang": _hangs(dt)
		"tug":
			var f := fmod(_u, .95) / .95; var back := smoothstep(.0, .16, f) * (1.0 - smoothstep(.45, .92, f)); _tilt = _roll(.03 + .22 * back); _grip[0] = _c1 + transform.basis.x * .05 * size; _grip[1] = _c1 - transform.basis.x * .05 * size; if f < dt / .95: _dizzy = maxf(_dizzy, .5); knocked.emit(.15)
		"fold", "unfold":
			if _k < 1.0: return
			# one pose after the other
			_hits(_hit) if _act == "fold" else _kick(_hit * .5)
			if _next_poses.is_empty(): var up := _act == "unfold"; _act = "" if up else "down"; _dizzy = 1.2 if up else 0.0; done.emit("up" if up else "drop"); _goes_on()
			else: var n: Array = _next_poses.pop_front(); _own_pose(n[0], n[1], n[2]); _hit = n[3]

# ---- hanging, tugging, climbing

func _starts_tugging() -> void: _new = true; _walks = false; _act = "tug"; _u = 0.0; _way = Vector3.FORWARD; _outline(); _own_pose(TUG, .4)
func _hangs(dt: float) -> void:
	# she jumps up to it, and then it takes her along
	var k := smoothstep(0.0, _total, _u); _hung = _hung.lerp(_c1, 1.0 - exp(-dt * 30.0)) if k >= 1.0 else _c1; _c0 = _start.lerp(_hung, k) + Vector3.UP * .12 * size * sin(PI * k) if k < 1.0 else _hung
	var v := (_c0 - _was) / maxf(dt, .001); _was = _c0; var kick := ((v - _v) / size).limit_length(6.0); _v = v; if _u < _total + .03: kick = Vector3.ZERO
	var l := transform.basis.orthonormalized().inverse() * kick; var a := _lag[8]; var av := _lagv[8]; av += Vector2(l.z, -l.x) * .80 - (a * 24.0 + av * .9) * dt
	# now and then she kicks
	if _u > _z.x: _z.x = _u + randf_range(1.1, 2.4); _z.y = 1.0; av += Vector2(randf_range(-.9, .4), randf_range(-.7, .7)); _kick(.5)
	_z.y = maxf(_z.y - dt * 2.2, 0.0); a = (a + av * dt).limit_length(1.2); _lag[8] = a; _lagv[8] = av
	var R := Basis(Vector3.UP, .16 * _z.y * sin(_u * 21.0)) * Basis(Vector3.RIGHT, a.x) * Basis(Vector3.BACK, a.y); _tilt = Transform3D(R, HOLD - R * HOLD); position = _c0 - transform.basis * (HOLD * size); var side := transform.basis.x * .045 * size; _grip[0] = _c0 + side; _grip[1] = _c0 - side

func _starts_climbing() -> void: _new = true; _walks = false; _act = "climb"; _u = 0.0; _start = position; _way = Vector3.BACK; _outline(); _own_pose(CLIMB, .4); _yc = 1.0; _th = 0.0; _n = 0; _knee = 0.0
## The front of her at this corner, and at this height.
func _front(i: int) -> Vector2: return OUT[_id][0][i] if not wood or i > 1 else Vector2(.10, .06)
func _front_at(y: float) -> float:
	if wood: return .130
	var h := _front(1); if y < .50: var k := clampf((y - h.y) / (.50 - h.y), 0.0, 1.0); return lerpf(maxf(h.x, .225) + .004, .218, k * k)
	return lerpf(.218, .150, (y - .50) / .25) if y < .75 else lerpf(.150, .130, minf((y - .75) / .20, 1.0))
## Where a hand holds on, that far along the way: up the front, and then on top.
func _held_at(way: float) -> Vector3:
	if way <= _rim: return _c0 + (_c1 - _c0).normalized() * way * size
	return _c1 + _along * (way - _rim) * size
func _climbs() -> void:
	var line := Vector3.UP if _up else (_c1 - _c0).normalized(); var into := _along * absf(line.y) + Vector3.DOWN * (1.0 - absf(line.y)); into = (into - line * into.dot(line)).normalized(); var x := line.cross(into); var B := Basis(x, line, into)
	var t := _u; var fold := 0.0; if _nf < 9999 and t > _nf * PULL: fold = minf((t - _nf * PULL) / FOLD, 1.0); t = maxf(t - FOLD, _nf * PULL)
	var n := mini(int(t / PULL), _pulls - 1); var f := minf(t / PULL - n, 1.0); if fold > 0.0 and fold < 1.0 and n < _nf: n = mini(_nf, _pulls - 1); f = 0.0
	if n != _n: _n = n; _kick(.05); if clicks: Snd.play(("dl_clack%d" % (randi() % 4)) if wood else ("dl_foot%d" % (randi() % 6)), self, -16.0, "World", .5, randf_range(.85, 1.0))
	var at := _stride * (n + _jump(clampf((f - .38) / .30, 0.0, 1.0))); var j := n % 2; var reach := smoothstep(.06, .32, f); _knee = sin(PI * clampf((f - .10) / .62, 0.0, 1.0))
	for i in 2:
		# this hand goes past the other one, a little off the wall, and the other one holds
		var old := _stride * (n - (2 if i == j else 1)); var way := old + REACH_UP; if i == j: way = lerpf(way, _stride * n + REACH_UP, reach)
		var b := clampf((way - _rim) / .16 + .5, 0.0, 1.0) if _up else 0.0; _over_it[i] = b; _lies[i] = line.lerp(_along, b).normalized(); _lies[2 + i] = into.lerp(Vector3.DOWN, b).normalized(); var wide := lerpf(.23, .30 if wood else (.34 if _id == "doll_rose" or _id == "doll_curls" else .27), b) if _up else .085          # round the edge, and beside her, so that she has room between her arms
		_grip[i] = _held_at(way) + (x * wide * (1.0 - 2.0 * i) - _lies[2 + i] * ((.046 if wood else .032) + (lerpf(.07, .15, b) * sin(PI * reach) if i == j else 0.0))) * size
	var lean := sin(PI * clampf(f / .66, 0.0, 1.0)) * (1.0 if j == 0 else -1.0); var hem := _front(1); var hat := _front(2); var near := maxf(atan2(hem.x - hat.x, hat.y - hem.y) - .02, 0.0) if not wood else 0.0; var P := Vector3(0, hem.y, hem.x)
	if not _up or fold <= 0.0:
		B = Basis(into, .09 * lean) * Basis(line, .10 * lean) * Basis(x, near) * B; _place((_c0 + (line * (at + hem.y) - into * (_off - hem.x)) * size - B * P * size).lerp(_start, 1.0 - smoothstep(0.0, .3, _u)), B)
		if _u >= PULL * _pulls and not _up: _act = "hold"; arrived.emit(); done.emit("climb"); _goes_on()
		return
	# over the edge: against it with her belly, head down on top, and then in, a little further with every pull
	if fold < 1.0:
		var y0 := _wall - at; var slope := atan2(hem.x - _front_at(y0), y0 - hem.y) if not wood else 0.0; var k := fold / .36
		if k < 1.0: _th = lerpf(near, slope, smoothstep(0.0, 1.0, k)); var gap := (_off - hem.x) * (1.0 - smoothstep(0.0, 1.0, k)); _yc = y0; _place(_c0 + (line * (at + hem.y) - into * gap) * size - Basis(x, _th) * B * P * size, Basis(x, _th) * B); return
		_yc = hem.y + (y0 - hem.y) * cos(slope); var full := atan2(hat.y - _yc, hat.x - _front_at(_yc)); var d := (fold - .36) / .64; _th = lerpf(slope, full, d * d); if fold > .97 and _th > full * .9 and _low < 1.0: _low = 2.0; _hits(.3)
	else:
		var y0 := _wall - _stride * _nf; var slope := atan2(hem.x - _front_at(y0), y0 - hem.y) if not wood else 0.0; var y1 := hem.y + (y0 - hem.y) * cos(slope); _yc = lerpf(y1, hem.y - .30, clampf((at - _stride * _nf) / maxf(_total - _stride * _nf, .01), 0.0, 1.0)); var c := maxf(_yc, hem.y); _th = atan2(hat.y - c, hat.x - _front_at(c)) - .035 * _knee
	var c := maxf(_yc, hem.y); var R := Basis(x, _th) * B; _place(_c1 + _along * maxf(hem.y - _yc, 0.0) * size - R * Vector3(0, c, _front_at(c)) * size, Basis(_along, .02 * lean) * R)
	if _u < PULL * _pulls + FOLD: return
	# all of her is on top now: up on her feet
	_way = Vector3.BACK; _low = (_c1.y - position.y) / size; _settles(); _grip[0] = Vector3.INF; _grip[1] = Vector3.INF; get_up(); _after = _is_up_there
func _is_up_there() -> void: done.emit("climb"); step_to([_around() * Vector3(_z.x, position.y, _z.y)], .16 * _large())
## Her origin there, and this way up.
func _place(at: Vector3, B: Basis) -> void: position = at; rotation = Vector3(0, atan2(_along.x, _along.z), 0); _tilt = Transform3D(Basis(Vector3.UP, -rotation.y) * B, Vector3.ZERO)

# ---- every picture

func _aim() -> Vector2:
	if look == Vector3.INF or s == null: return turned
	var d := (s.global_transform * s.get_bone_global_pose(_b["chest"])).affine_inverse() * look - (HEAD - Vector3(0, .82, 0)); return Vector2(clampf(atan2(d.x, d.z), -most, most), clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -.65, .70))
func _process(dt: float) -> void:
	if not is_visible_in_tree() or s == null: return
	dt = minf(dt, .05); _dt = dt; _t += dt; _stepping(dt); var before := _k; _k = minf(_k + dt / _over, 1.0); var u := _k * _k if _falls else _notch(_k, 4.0); if clicks and not _falls and before < 1.0 and floorf(before * 4.0) != floorf(_k * 4.0): _tick(-20.0)
	_wanted(dt); if _k >= 1.0:
		_hips = _hips_w; for i in 15: _q[i] = _w[i]
	else:
		_hips = _hips_from.interpolate_with(_hips_w, u); for i in 15: _q[i] = _from[i].slerp(_w[i], u)
	if _act != "" and _act != "down" and _act != "hold": _does(dt)
	_mouth = move_toward(_mouth, _made(pose)[3], dt * 6.0); _swings(dt)
	# The neck: a peg in a socket.
	var to := _aim(); if jerk > 0.0: to.x = roundf(to.x / jerk) * jerk; to.y = roundf(to.y / jerk * 2.0) * jerk * .5
	var was := _yaw; _yaw = move_toward(_yaw, to.x, dt * quick * .55); _nod = move_toward(_nod, to.y, dt * quick * .4)
	if clicks and jerk > 0.0 and floorf(was / jerk + .5) != floorf(_yaw / jerk + .5): Snd.play("dl_tick%d" % (randi() % 4), self, -13.0 if not wood else -11.0, "World", .5, randf_range(.92, 1.1))
	# The eyes are quicker than the head.
	var g := Vector2.ZERO; var at := eyes if eyes != Vector3.INF else look
	if at != Vector3.INF: var d := (s.global_transform * s.get_bone_global_pose(_b["head"])).affine_inverse() * at - (HEAD - NECK); g = Vector2(clampf(atan2(d.x, d.z), -.62, .62), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -.34, .34))
	_gaze = _gaze.move_toward(g, dt * 7.0); var lying := smoothstep(.35, .80, (s.global_basis * s.get_bone_global_pose(_b["head"]).basis).z.normalized().y) if weighted else 0.0
	_blink -= dt; if _blink < -.14: _blink = randf_range(3.0, 9.0)
	_shut = move_toward(_shut, maxf(maxf(lid, lying), 1.0 if _blink < 0.0 and wood else 0.0), dt * 11.0)
	var o := jaw
	if _say != "":
		var m := said(_say); var i := int(_said * 30.0); _said += dt
		if i < m.size(): o = maxf(o, 1.0 if float(m[i]) > .22 else 0.0)
		elif i > m.size() + 4: _say = ""
	_j = move_toward(_j, maxf(o, _mouth) if _say == "" else o, dt * 16.0); _put()

## Limbs on strings: they stay behind when she starts, and go on when she stops.
func _swings(dt: float) -> void:
	var here := transform * (_tilt * _hips * Vector3(0, .30, 0) * size); if _fresh: _was2 = here; _v2 = Vector3.ZERO; _fresh = false
	var v := (here - _was2) / maxf(dt, .001); _was2 = here; if v.length() > 6.0: v = _v2
	var l := (transform.basis.orthonormalized() * _tilt.basis * _hips.basis).inverse() * (v - _v2) / size; _v2 = v; l = l.limit_length(5.0); var often := 5200.0 if not wood else 105.0; var stops := 26.0 if not wood else 2.6
	_dizzy = maxf(_dizzy - dt * (2.2 if _dizzy < .7 else 1.0), 0.0)
	for i in 9:
		if i == 8 and _act == "hang": continue
		var a := _lag[i]; var av := _lagv[i]; var gain := .55 * loose if i < 4 else (.30 * loose if i < 8 else -.22 * loose); if i >= 4 and i < 8 and _walks: gain = 0.0
		var n := 1 if dt < .012 else (2 if dt < .022 else 4); if not wood: n *= 2
		av += Vector2(l.z, -l.x) * gain; for _j2 in n: var h := dt / n; av -= (a * often + av * stops) * h; a += av * h
		if absf(a.x) > .8 or absf(a.y) > .6: a = Vector2(clampf(a.x, -.8, .8), clampf(a.y, -.6, .6)); av *= -.3
		if i < 4: var out := 1.0 - 2.0 * (i % 2); var least := .30 * absf(a.x) - .02; if a.y * out < least: a.y = least * out; av.y *= -.3          # an arm swings past her and not into her
		_lag[i] = a; _lagv[i] = av
var _was2 := Vector3.ZERO
var _v2 := Vector3.ZERO
static func _lean(a: Vector2) -> Quaternion: return Quaternion(Vector3.RIGHT, a.x) * Quaternion(Vector3.BACK, a.y)

func _put() -> void:
	if s == null: return
	var sh := Vector3(sin(_t * 47.0), sin(_t * 53.0), sin(_t * 41.0)) * .012 * shiver; var diz := _dizzy * exp(-2.0 * (1.0 - minf(_dizzy, 1.0))) * .045; var H := _tilt * _hips
	if diz > .0002: H = Transform3D(Basis.from_euler(Vector3(sin(_t * 19.0) * .7, 0, sin(_t * 23.0)) * diz), Vector3.ZERO) * H
	for i in 15: _f[i] = _q[i]
	var climbs := _act == "climb" or _act == "hold"
	_f[2] = _lean(_lag[8]) * _q[2] if _act != "hang" else _q[2]; _f[2] = _f[2] * Quaternion.from_euler(Vector3(_nod + .03 * _j, _yaw, sh.y * 2.0))
	for i in 2:
		var on := _grip[i] != Vector3.INF; _held[i] = move_toward(_held[i], 1.0 if on else 0.0, _dt * 4.5); if on: _grip0[i] = _grip[i]
		var n := 3 + 3 * i; if _held[i] < 1.0: var free := 1.0 - _held[i]; _f[n] = _lean(_lag[i] * _down_ness(_q[n]) * free) * _q[n]; _f[n + 1] = _lean(_lag[2 + i] * .7 * free) * _q[n + 1]
		if _held[i] > 0.0:
			# a hand goes there from where it is, and round in front of her
			var C := H * Transform3D(Basis(_f[0]), Vector3(0, .16, 0)); var goal := C.affine_inverse() * (transform.affine_inverse() * _grip0[i] / size)
			var into := (transform.basis.orthonormalized() * C.basis.orthonormalized()).inverse() * _lies[2 + i] if climbs else Vector3.ZERO; if climbs:
				# too far for her arm: her hand slides along the board, and does not float over it
				var J := Vector3(.128 - .256 * i, .265, -.004); var v := goal - J; var h := into * v.dot(into); var along := v - h; if v.length() > .355 and h.length() < .34: goal = J + h + along.normalized() * sqrt(.355 * .355 - h.length_squared())
			var m := smoothstep(0.0, 1.0, _held[i]); if m < 1.0: goal = _wrist(i).lerp(goal, m) + (Vector3(.06 - .12 * i, 0, .20) if not climbs and not _act in FLOORED else Vector3(.20 - .40 * i, 0, -.05)) * sin(PI * m)
			_arm(_f, i, goal, .045 * m if not climbs else 0.0, smoothstep(0.0, .4 if not climbs else .12, _held[i]), Vector3(1, -.30, -.45 if wood else -.80).lerp(Vector3(.8, .6, -.6), maxf(_over_it[i], clampf(_th * 1.5, 0.0, 1.0))) if climbs else ELBOW)
			if climbs:
				# flat on the wall, and on the way up there the fingers point down, then out, then up
				var up := (transform.basis.orthonormalized() * C.basis.orthonormalized()).inverse() * _lies[i]; _f[n + 2] = _f[n + 2].slerp((_f[n] * _f[n + 1]).inverse() * _flat(i, up.rotated(into, PI * (1.0 - m) * (1.0 - 2.0 * i)), into), smoothstep(0.0, .25, _held[i]))
		if wood and _k < 1.0 and _act in ["fold", "unfold"]: _f[n] = Quaternion(Vector3.BACK, (.50 - 1.0 * i) * sin(PI * _k)) * _f[n]          # his arms go round his legs
		n = 9 + 3 * i; _f[n] = _lean(_lag[4 + i]) * _q[n]; _f[n + 1] = _lean(Vector2(_lag[6 + i].x, 0)) * _q[n + 1]
	# after something new she gets there in a quarter of a second, from wherever she was
	var B := transform.basis.orthonormalized(); var here := Transform3D(B * H.basis, transform * (H.origin * size))
	if _new:
		_new = false; _melt = 1.0; _miss_q = _seen_h.basis.get_rotation_quaternion() * here.basis.get_rotation_quaternion().inverse(); _miss_p = _seen_h.origin - here.origin; for i in 15: _miss[i] = _f[i].inverse() * _seen[i]
	if _melt > 0.0:
		var e := _melt * _melt * (3.0 - 2.0 * _melt); _melt = maxf(_melt - _dt * 3.6, 0.0); here = Transform3D(Basis(Quaternion.IDENTITY.slerp(_miss_q, e)) * here.basis, here.origin + _miss_p * e); H = Transform3D(B.inverse() * here.basis, transform.affine_inverse() * here.origin / size); for i in 15: _f[i] = _f[i] * Quaternion.IDENTITY.slerp(_miss[i], e)
	if _act in FLOORED: _keeps_up(H, _low if _act == "fall" else 0.0, true)
	elif _k < 1.0 and _act == "" and not _walks and not (_made(pose)[4] as Array).is_empty(): _keeps_up(H, 0.0, false)
	# and no joint turns faster than a hand could throw it
	var turn := FLICK * _dt * (.5 if _act != "fall" else 1.0); var far := cos(minf(turn, 1.5)); for i in 15:
		var near := absf(_f[i].dot(_seen[i])); if near < far and not _still: _f[i] = _seen[i].slerp(_f[i], turn / acos(near))
		_seen[i] = _f[i]
	_seen_h = here; _still = false
	s.set_bone_pose_rotation(_b.hips, H.basis.get_rotation_quaternion() * Quaternion.from_euler(Vector3(sh.x, 0, sh.z))); s.set_bone_pose_position(_b.hips, H.origin); for i in 15: s.set_bone_pose_rotation(_ix[i], _f[i])
	if _b.has("jaw"): s.set_bone_pose_rotation(_b["jaw"], Quaternion(Vector3.RIGHT, .34 * _j))
	glass.set_shader_parameter("gaze", _gaze); glass.set_shader_parameter("lid", _shut); if not wood: _cloth(here, _dt)
## Her skirt, when she lies on the floor: how flat it is by now.
var _flatter := 0.0
func _cloth(here: Transform3D, dt: float) -> void:
	var up := here.basis.y.normalized(); var floor_ := position.y + (_low * size if _act == "fall" else 0.0); var to := smoothstep(.55, .20, absf(up.y)) * smoothstep(.50, .26, (here.origin.y - floor_) / size) if _act in FLOORED else 0.0
	if to == 0.0 and _flatter == 0.0: return
	_flatter = move_toward(_flatter, to, dt * (3.4 if to > _flatter else 6.0)); var g: Transform3D = (get_parent() as Node3D).global_transform; var big := g.basis.get_scale().x
	mat.set_shader_parameter("lies", Vector4((g * Vector3(here.origin.x, floor_, here.origin.z)).y, _flatter, size * big, HIPS - ((OUT[_id] as Array)[0][1] as Vector2).y)); mat.set_shader_parameter("hips", g * here.origin); mat.set_shader_parameter("spine", (g.basis * up).normalized())
const FLOORED := ["fall", "down", "up", "fold", "unfold"]
var _grip0: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## 1 for an arm that hangs, -1 for one that is held up.
static func _down_ness(q: Quaternion) -> float: return 1.0 - 2.0 * (q.x * q.x + q.z * q.z)
## Everything about how she catches the light: what the window throws back, how light her colours are.
func lit(pane: Color, tone := .86) -> void: mat.set_shader_parameter("pane", pane); mat.set_shader_parameter("tone", tone); glass.set_shader_parameter("tone", tone * 1.1)
