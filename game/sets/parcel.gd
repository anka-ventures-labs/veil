extends Node3D
## A courier's packet laid open on the shrine step. The sketch is
## copied from the command hall, even if Tang saw the case there.
const Props := preload("res://game/sets/props.gd")
const INK := "493423"
## Pike's hand, stroke by stroke. One unit is the height of a small letter;
## tall strokes reach 1.8 and tails drop to -.7. Last number: the advance.
const HAND := {
	"a":[[.55,.8,.3,1.,.08,.75,.08,.3,.28,0.,.5,.2,.58,.95],[.58,.95,.58,.15,.72,0.],.78],
	"b":[[.1,1.8,.1,0.],[.1,.6,.3,.98,.52,.8,.55,.35,.35,0.,.1,.15],.68],
	"c":[[.52,.8,.32,1.,.1,.75,.08,.3,.28,0.,.52,.18],.62],
	"d":[[.52,.8,.3,1.,.08,.72,.08,.28,.28,0.,.52,.22],[.55,1.8,.55,.15,.68,0.],.76],
	"e":[[.1,.5,.5,.58,.5,.85,.3,1.,.1,.75,.08,.3,.28,0.,.52,.16],.62],
	"g":[[.52,.8,.3,1.,.08,.72,.08,.3,.28,.02,.52,.25],[.55,1.,.55,-.45,.35,-.72,.1,-.55],.72],
	"h":[[.1,1.8,.1,0.],[.1,.6,.32,.98,.5,.85,.52,0.],.68],
	"i":[[.12,1.,.12,.12,.24,0.],[.12,1.38,.15,1.46],.34],
	"k":[[.1,1.8,.1,0.],[.48,1.,.1,.45],[.1,.45,.52,0.],.62],
	"m":[[.08,1.,.08,0.],[.08,.65,.26,.98,.4,.82,.4,0.],[.4,.65,.6,.98,.74,.82,.76,0.],.92],
	"n":[[.08,1.,.08,0.],[.08,.62,.3,.98,.48,.82,.5,0.],.66],
	"o":[[.3,1.,.08,.72,.08,.28,.3,0.,.52,.28,.52,.72,.3,1.],.66],
	"p":[[.1,1.,.1,-.7],[.1,.65,.32,.98,.52,.78,.54,.32,.34,0.,.1,.18],.68],
	"r":[[.1,1.,.1,0.],[.1,.62,.28,.95,.46,.9],.5],
	"s":[[.46,.85,.28,1.,.1,.8,.14,.56,.4,.42,.46,.2,.28,0.,.06,.14],.58],
	"t":[[.2,1.55,.2,.18,.34,0.,.46,.08],[.02,1.,.42,1.02],.5],
	"y":[[.08,1.,.1,.3,.28,.05,.5,.3],[.52,1.,.52,-.4,.34,-.7,.1,-.55],.7],
	"W":[[0.,1.75,.2,0.],[.2,0.,.45,1.2],[.45,1.2,.7,0.],[.7,0.,.95,1.8],1.1],
	"S":[[.7,1.5,.45,1.8,.15,1.55,.2,1.1,.6,.75,.7,.35,.42,0.,.08,.25],.85],
	"’":[[.12,1.8,.06,1.45],.26],
	".":[[.1,0.,.14,.07],.3],
}


func present() -> void:
	var paper := Props.new()
	paper.box(Vector3(.78,.39,.54), Vector3(0,-.207,0), "695545")
	paper.box(Vector3(.806,.064,.56), Vector3(0,-.053,0), "9a8462")
	paper.box(Vector3(.68,.014,.441), Vector3(.0,-.011,0), "643022")
	paper.box(Vector3(.65,.011,.416), Vector3(.0,-.005,0), "a46a44")
	# Folds, a tie and one broken wax seal.
	paper.box(Vector3(.53,.003,.352), Vector3.ZERO, "e5c990")
	for x: float in [-.182,.007,.16]:
		paper.box(Vector3(.002,.0006,.348),Vector3(x,.0017,0),"bfa578")
		paper.box(Vector3(.001,.0005,.345),Vector3(x-.002,.0017,0),"efd29c")
	for i in 2:
		var root := Vector3(.29,.003,-.045)
		paper.disc(root+Vector3(.002*i,.002*i,.045*i),.021,.004,"9f3524")
		paper.cone(root,Vector3(.36,.002,-.12+.14*i),.002,"dda25f")
	for x in [-.246,.246]:
		paper.box(Vector3(.001,.001,.212),Vector3(x,.002,-.05),"896745")
	for y in [-.156,.056]:
		paper.box(Vector3(.492,.001,.001),Vector3(0,.002,y),"896745")
	for i in 12:
		var a := -.211 + i*.0383
		for side: float in [-1.,1.]:
			var b := Vector3(a+.0105*side,.0032,-.085)
			paper.bar(b,Vector3(b.x,b.y,.028),.0018,.0005,INK,Vector3.UP)
			paper.bar(b,b+Vector3(-.004*side,0,-.015),.0016,.0005,INK,Vector3.UP)
			paper.bar(b+Vector3(-.004*side,0,-.015),b+Vector3(-.004*side,0,-.038),.0017,.0005,INK,Vector3.UP)
		for y: float in [.021,.029,-.123]:
			paper.box(Vector3(.014 if y<0. else .024,.0007,.002),Vector3(a,.0032,y),INK)
	# A thread running from the margin to the copied inscription.
	paper.box(Vector3(.056,.003,.027),Vector3(-.208,.004,.126),"9e3224")
	_write(paper,"We can’t make these here.",Vector3(-.152,.0034,.092))
	_write(paper,"Stop sending boys to test them.",Vector3(-.146,.0034,.139))
	paper.build(self)


## A quick, leaning hand with a soft pencil: the line climbs a little,
## the letters differ, and no two strokes have the same weight.
func _write(paper: RefCounted, words: String, from: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = words.length() * 31
	var unit := .0163
	var x := 0.
	for letter in words:
		if letter == " ":
			x += .46 * unit
			continue
		var shape: Array = HAND[letter]
		var size := unit * rng.randf_range(.94,1.06)
		var base := from + Vector3(x, 0., -.016 * x + unit * rng.randf_range(-.05,.05))
		for stroke: Array in shape.slice(0, -1):
			var pts := PackedVector2Array()
			for i in range(0, stroke.size(), 2): pts.append(Vector2(stroke[i], stroke[i + 1]))
			var weight := rng.randf_range(.0015,.0021)
			var last := Vector3.ZERO
			var steps := 1 if pts.size() == 2 else 4
			for i in pts.size() - 1:
				var before := pts[maxi(i - 1, 0)]
				var after := pts[mini(i + 2, pts.size() - 1)]
				for k in steps + 1:
					if i > 0 and k == 0: continue
					var at := pts[i].cubic_interpolate(pts[i + 1], before, after, k / float(steps))
					var here := base + Vector3((at.x + .24 * at.y) * size, 0., -at.y * size)
					if i > 0 or k > 0: paper.bar(last, here, weight, .0005, INK, Vector3.UP)
					last = here
		x += shape[-1] * unit
