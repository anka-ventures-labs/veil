extends Node3D
## The salt carter's cart of act III: two spoked wheels with iron on them, a bed of
## old boards, sacks of salt with one of them open, jars of axle grease. It stands on
## its axle at the origin and goes to -Z; its wheels turn as far as it goes.
const Props := preload("res://game/sets/props.gd")
const Town := preload("res://props/props.gd")
const WHEEL := .62
## The mouth of the open sack.
const MOUTH := Vector3(.36, 1.42, -.66)
var _wheels: Array[Node3D] = []
var _was := Vector3.INF


func load_up() -> void:
	var p := Props.new()
	p.dusty = .55
	p.of = "wood"
	for i in 7: p.box(Vector3(.145, .045, 2.3), Vector3((i - 3) * .15, .86, .1), ["5b4630", "67503a", "554029"][i % 3])
	for z: float in [-.95, .1, 1.15]: p.box(Vector3(1.12, .07, .09), Vector3(0, .81, z), "4a3826")
	for x: float in [-.56, .56]:
		p.box(Vector3(.05, .05, 2.3), Vector3(x, 1.16, .1), "5e4830")
		p.box(Vector3(.035, .09, 2.3), Vector3(x, .93, .1), "5e4830")
		for i in 6: p.cone(Vector3(x, .88, -.95 + i * .42), Vector3(x, 1.17, -.95 + i * .42), .017, "6a5238")
		# The shafts, and the yoke bar between them.
		p.cone(Vector3(x * .92, .82, -.7), Vector3(x * .62, .98, -2.95), .036, "624a30", .72, 12)
	p.cone(Vector3(-.36, .98, -2.72), Vector3(.36, .98, -2.72), .02, "4d3a26")
	p.cone(Vector3(-.70, .62, 0), Vector3(.70, .62, 0), .05, "3f3022", 1., 14)
	p.box(Vector3(.16, .2, .22), Vector3(-.3, .72, 0), "4a3826")
	p.box(Vector3(.16, .2, .22), Vector3(.3, .72, 0), "4a3826")
	# Sacks, tied with cord, and one with its mouth rolled down.
	for s: Array in [[Vector3(-.27, .88, -.62), 0.], [Vector3(-.28, .88, .02), 1.], [Vector3(.27, .88, .0), 2.], [Vector3(-.26, .88, .66), 3.], [Vector3(.28, .88, .64), 4.], [Vector3(.0, 1.28, .3), 5.]]: _sack(p, s[0], s[1])
	_open(p, Vector3(MOUTH.x - .06, .88, MOUTH.z))
	p.of = "rubber"
	for i in 8: p.cone(Vector3(-.57 + .14 * i, 1.17 + .44 * pow(sin(PI * i / 8.), .6), .36), Vector3(-.57 + .14 * (i + 1), 1.17 + .44 * pow(maxf(0., sin(PI * (i + 1) / 8.)), .6), .36), .009, "6e5838")
	p.build(self)
	for x: float in [-.2, .22]:
		var jar := Town.make("wine_jar_one")
		add_child(jar)
		jar.position = Vector3(x, .885, 1.06)
		jar.rotation.y = x * 9.
	for x: float in [-.74, .74]: _wheel(x)


func _sack(p: RefCounted, foot: Vector3, k: float) -> void:
	p.of = "cloth"
	var tint: String = ["a08a66", "ab9470", "947e5c"][int(k) % 3]
	var lean := Vector3(.05 * sin(k * 2.), k * .7, .07 * cos(k * 3.))
	p.oval(foot + Vector3(0, .20, 0), Vector3(.255, .25, .285), tint, lean, 24)
	p.oval(foot + Vector3(.02, .11, .01), Vector3(.262, .135, .29), tint, lean, 20)
	p.cone(foot + Vector3(.01, .38, 0), foot + Vector3(.03, .50, 0), .15, tint, .34, 16)
	p.cone(foot + Vector3(.03, .49, 0), foot + Vector3(.045, .57, .01), .045, tint, 1.9, 12)
	p.of = "straw"
	for i in 3: p.disc(foot + Vector3(.03, .492 + .009 * i, 0), .055, .006, "6b5532")


func _open(p: RefCounted, foot: Vector3) -> void:
	p.of = "cloth"
	p.lathe([[.0, .0], [.20, .01], [.265, .10], [.27, .26], [.235, .40], [.205, .48], [.215, .525], [.245, .535], [.262, .505], [.25, .47]], foot, "ab9470", Basis(Vector3.UP, .3), 30)
	p.of = ""
	p.oval(foot + Vector3(0, .475, 0), Vector3(.205, .055, .205), "eee9e0", Vector3(.06, 0, -.05), 22)
	for i in 26: p.oval(foot + Vector3(.15 * sin(i * 2.4) * (i % 7) / 6., .505 + .012 * cos(i * 1.7), .15 * cos(i * 2.4) * (i % 7) / 6.), Vector3.ONE * (.012 + .005 * (i % 3)), "f6f3ec", Vector3.ZERO, 6)


func _wheel(x: float) -> void:
	var p := Props.new()
	p.dusty = .6
	p.of = "wood"
	p.disc(Vector3.ZERO, WHEEL - .055, .042, "5a4430", Vector3(0, 0, PI * .5))
	p.cone(Vector3(-.11, 0, 0), Vector3(.11, 0, 0), .085, "4b3825", .9, 18)
	for i in 14:
		var out := Vector3(0, cos(TAU * i / 14.), sin(TAU * i / 14.))
		p.cone(out * .06, out * (WHEEL - .07), .019, "6a5238", .8, 8)
	p.of = "steel"
	p.disc(Vector3.ZERO, WHEEL - .016, .016, "39332d", Vector3(0, 0, PI * .5))
	p.disc(Vector3(.10 * signf(x), 0, 0), .075, .009, "39332d", Vector3(0, 0, PI * .5))
	for i in 28:
		var out := Vector3(0, cos(TAU * i / 28.), sin(TAU * i / 28.))
		p.oval(out * (WHEEL - .006), Vector3(.018, .008, .018), "2d2823", Vector3.ZERO, 6)
	var w := p.build(self, Vector3(x, WHEEL, 0))
	_wheels.append(w)


func roll() -> void:
	if _was != Vector3.INF:
		var by := (global_position - _was).dot(-global_basis.z)
		if absf(by) < .5: for w in _wheels: w.rotate_x(-by / WHEEL)
	_was = global_position
