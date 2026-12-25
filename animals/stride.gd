extends RefCounted
## How a horse goes: when which foot is down, how often, and how the legs bend.
##
## Sources, for a riding horse of about 1.6 m at the withers:
##   footfall and share of the stride a hoof is down: Hildebrand, "Symmetrical
##     gaits of horses", Science 150 (1965); "The adaptive significance of tetrapod
##     gait selection", Am. Zool. 20 (1980)
##   stride length and rate, walk 1.4 to 1.8 m/s 1.57 to 1.93 m, trot 3.2 to 4.9 m/s
##     2.5 to 3.6 m, canter 3.3 to 6.0 m/s 2.0 to 3.5 m: Clayton, Equine vet. J. 26
##     and 27 (1994, 1995)
##   gallop 9 to 17 m/s, 2.0 to 2.5 strides a second, a hoof down 0.28 to 0.18 of it:
##     Witte, Hirst and Wilson, J. Exp. Biol. 209 (2006)
##   smaller horses take shorter and quicker strides at one speed, as the root of
##     their size: Heglund and Taylor, J. Exp. Biol. 138 (1988)
##   lift of withers and croup, nodding head: Buchner et al., Equine vet. J. 28 (1996);
##     Faber et al., Am. J. Vet. Res. 61 to 63 (2000 to 2002)
## The numbers were taken down from memory of these papers and not looked up again.

## metres a second -> strides a second, for 1.6 m.
const RATE := [[0.0, 0.40], [0.8, 0.62], [1.6, 0.88], [2.3, 1.06], [3.0, 1.26], [4.0, 1.42], [5.0, 1.55], [6.0, 1.66], [7.5, 1.80], [9.5, 1.98], [12.0, 2.22], [15.0, 2.45]]
## Where in the stride each foot comes down, 0 the hind foot that begins it.
## Order: right fore, left fore, right hind, left hind; the right side leads.
## The numbers run on from gait to gait so that one can turn into the next.
const DOWN := {
	"walk": [0.75, 0.25, 0.50, 0.0],
	"trot": [1.0, 0.50, 0.50, 0.0],
	"canter": [0.56, 0.29, 0.27, 0.0],
	"gallop": [0.56, 0.42, 0.12, 0.0]}
## Share of the stride a hoof is on the ground, at the slow and the fast end.
const ON := {"walk": [0.66, 0.59], "trot": [0.46, 0.36], "canter": [0.39, 0.28], "gallop": [0.27, 0.19]}
const SPAN := {"walk": [0.6, 2.3], "trot": [2.3, 5.2], "canter": [4.5, 9.0], "gallop": [8.0, 15.0]}
## Metres a hoof is lifted, fore and hind; degrees fetlock and hoof fold behind it.
const LIFT := {"walk": [0.075, 0.055], "trot": [0.15, 0.11], "canter": [0.20, 0.15], "gallop": [0.30, 0.24]}
const FOLD := {"walk": [38.0, 24.0], "trot": [62.0, 42.0], "canter": [66.0, 52.0], "gallop": [82.0, 66.0]}
## Degrees the fetlock sinks under the load.
const SINK := {"walk": 7.0, "trot": 16.0, "canter": 19.0, "gallop": 24.0}


static func rate(speed: float, tall: float) -> float:
	var k := sqrt(1.6 / tall)
	var v := speed * k
	for i in range(1, RATE.size()):
		if v <= RATE[i][0] or i == RATE.size() - 1:
			var a: Array = RATE[i - 1]
			var b: Array = RATE[i]
			return k * lerpf(a[1], b[1], minf((v - a[0]) / (b[0] - a[0]), 1.4))
	return 1.0


static func gait_for(speed: float, now: String) -> String:
	# A gait is kept a little past its bounds, so that nobody hovers between two.
	if speed < (0.10 if now == "stand" else 0.05): return "stand"
	if speed < (2.45 if now == "walk" else 2.05): return "walk"
	if speed < (5.4 if now == "trot" else 4.8): return "trot"
	if speed < (9.2 if now == "canter" else 8.4): return "canter"
	return "gallop"


static func down_share(gait: String, speed: float, tall := 1.6) -> float:
	var s: Array = SPAN[gait]
	return lerpf(ON[gait][0], ON[gait][1], clampf((speed * sqrt(1.6 / tall) - s[0]) / (s[1] - s[0]), 0.0, 1.0))


## A turn in the plane a leg walks in. x is ahead, y up; a leg swung forward turns by more than 0.
static func turned(v: Vector2, a: float) -> Vector2:
	var c := cos(a)
	var s := sin(a)
	return Vector2(v.x * c - v.y * s, v.x * s + v.y * c)
