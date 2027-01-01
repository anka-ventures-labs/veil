extends Node3D
## Danny's two steel tags on their chain, as they lie in a palm.
const Props := preload("res://game/sets/props.gd")


func _init() -> void:
	var p := Props.new()
	for i in 2:
		var at := Vector3(-.006 + .013 * i, .0016 + .0022 * i, .004 - .009 * i)
		var turn := .25 - .62 * i
		var b := Basis(Vector3.UP, turn)
		# A plate with round ends, its rolled rim, and five lines of letters.
		p.box(Vector3(.0285, .0012, .034), at, "b9bcbd", Vector3(0, turn, 0))
		for e: float in [-1., 1.]: p.disc(at + b * Vector3(0, 0, .017 * e), .01425, .0012, "b9bcbd")
		for e: float in [-1., 1.]: p.cone(at + b * Vector3(.0143 * e, .0003, -.017), at + b * Vector3(.0143 * e, .0003, .017), .0009, "8f9293")
		for l in 5: p.box(Vector3([.019, .013, .021, .010, .016][l], .0004, .0017), at + b * Vector3(-.001, .0008, -.012 + l * .0058), "6e7172", Vector3(0, turn, 0))
		p.disc(at + b * Vector3(0, .0004, -.0265), .0022, .0011, "2b2c2e")
	var last := Vector3(-.004, .002, -.024)
	for i in 70:
		var a := i * .19
		var r := .024 + .010 * sin(i * .21)
		var q := Vector3(-.004 + r * sin(a) * .8, .0022 + .0014 * absf(sin(i * .7)), -.030 + .020 * cos(a) * .9 - .0002 * i)
		if i: q = last + (q - last).limit_length(.0036)
		p.oval(q, Vector3.ONE * .0011, "a7aaab", Vector3.ZERO, 5)
		last = q
	p.build(self)


func rest(at: Vector3, axes: Basis) -> void:
	global_transform = Transform3D(axes, at)
