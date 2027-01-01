extends Node3D
## The order Captain Kou let fall in the yard: the seal of Magistrate Shen, one
## half of it gone, and Zhou's three red stitches drawn at its foot, as she sews
## them on her sacks. Open, as it is held up, and folded, as it is put away.
## In its own frame it stands up: x across it, y to its head, z out of its face.
const Props := preload("res://game/sets/props.gd")
const WIDE := .205
const TALL := .275
var open: Node3D
var folded: Node3D


func _init() -> void:
	open = Node3D.new()
	folded = Node3D.new()
	add_child(open)
	add_child(folded)
	folded.hide()
	_sheet()
	_packet()


## How far the sheet stands out at a point of it: it has been folded in three,
## dropped, and trodden on.
static func bow(x: float, y: float) -> float:
	var out := .010 * pow(x / WIDE * 2.0, 2.0) + .0030 * sin(x * 44.0 + y * 17.0) + .004 * sin(y * 31.0 + 1.0) * (x / WIDE)
	for f: float in [-.046, .046]: out += -.0042 * exp(-pow((y - f) / .007, 2.0))
	return out + .020 * pow(maxf(.0, -x / WIDE - y / TALL - .62), 1.4) * 4.0


func _lay(g: Props, x: float, y: float, w: float, h: float, tint: String, turn := 0.0, over := .0012) -> void:
	g.box(Vector3(w, h, .0005), Vector3(x, y, bow(x, y) + over), tint, Vector3(0, 0, turn))


func _sheet() -> void:
	var g := Props.new()
	g.of = "paper"
	g.dusty = .25
	var nx := 20
	var ny := 28
	for face: float in [1.0, -1.0]:
		var start: int = g._points.size()
		for i in nx + 1: for j in ny + 1:
			var x := (float(i) / nx - .5) * WIDE
			var y := (float(j) / ny - .5) * TALL
			# A torn edge is never straight.
			if i == 0 or i == nx: x += .0016 * sin(y * 140.0 + i)
			if j == 0 or j == ny: y += .0014 * sin(x * 170.0 + j)
			var n := Vector3(-(bow(x + .002, y) - bow(x - .002, y)) / .004, -(bow(x, y + .002) - bow(x, y - .002)) / .004, 1.0).normalized()
			var worn := clampf(.45 * absf(sin(x * 60.0 + y * 23.0)) * absf(cos(y * 41.0)) + .55 * smoothstep(.40, .5, maxf(absf(x) / WIDE, absf(y) / TALL)), 0.0, 1.0)
			g.point(Vector3(x, y, bow(x, y) + .0002 * face), n * face, Color("e2c998").lerp(Color("b08f5d"), worn * .75))
			if i == nx or j == ny: continue
			var k := start + i * (ny + 1) + j
			for m: int in ([k, k + 1, k + ny + 1, k + 1, k + ny + 2, k + ny + 1] if face > 0.0 else [k, k + ny + 1, k + 1, k + 1, k + ny + 1, k + ny + 2]): g._indices.append(m)
	# The clerk's columns, from the right.
	var hand := RandomNumberGenerator.new()
	hand.seed = 1012
	for c in 7:
		var x := .079 - c * .0225
		for i in (11 if c != 6 else 6) - c % 3:
			var y := .116 - i * .0158
			if x < -.022 and y < .022: continue
			for s in hand.randi_range(4, 7):
				var up := s % 2 == 0
				_lay(g, x + hand.randf_range(-.0045, .0045), y + hand.randf_range(-.005, .005), .0013 if up else hand.randf_range(.005, .011), hand.randf_range(.005, .0115) if up else .0013, "2c241b", hand.randf_range(-.25, .25))
	# The seal: a square of red, its characters left open, and a corner of it broken off.
	for r in 9: for c in 9:
		if r + c < 5 or c > 6 and r < 3 or r == 4 and c > 2 and c < 7 or c == 4 and r % 3 == 1 or r == 6 and c in [1, 2, 6]: continue
		_lay(g, -.071 + c * .0062, .058 - (8 - r) * .0062, .0058, .0058, "a3281b" if (r * 3 + c) % 4 else "b83a26", .03 * sin(r * 2.0 + c))
	# What is drawn at the foot of it: three crosses in red, and the line of a seam.
	for i in 3:
		for side: float in [-1.0, 1.0]:
			# In short pieces, so that it lies on the paper however that is bent.
			var turn := side * .72 + .05 * sin(i * 2.0)
			for j in 9:
				var v := (j - 4) * .0044
				_lay(g, -.052 + i * .052 - sin(turn) * v, -.103 + cos(turn) * v, .0046 - .0003 * absi(j - 4), .0052, "b0231a", turn, .0016)
	for i in 15: _lay(g, -.090 + i * .0128, -.103 + .001 * sin(i * 1.7), .0068, .0011, "3d3226", .05 * sin(i * 3.0))
	g.build(open)


func _packet() -> void:
	var g := Props.new()
	g.of = "paper"
	g.dusty = .25
	for i in 4: g.box(Vector3(.103 - .0016 * i, .092 - .001 * i, .0008), Vector3(.0011 * i, .0009 * i, -.0017 + i * .0011), "dfc592" if i % 2 else "c9aa73", Vector3(0, 0, .008 * i))
	# The red is to be seen on the outside of it, and a little of the seal.
	for face: float in [1.0, -1.0]:
		for i in 2: for side: float in [-1.0, 1.0]: g.box(Vector3(.0034, .024, .0005), Vector3(-.012 + i * .030, -.026, .0024 * face), "b0231a", Vector3(0, 0, side * .72))
		for i in 7: g.box(Vector3(.0015, .006 + .003 * (i % 3), .0005), Vector3(.034 - .009 * (i % 4), .030 - .011 * (i / 4), .0024 * face), "2c241b", Vector3(0, 0, .2 * (i % 3) - .2))
	g.build(folded)


func fold(on: bool) -> void:
	open.visible = not on
	folded.visible = on


## Its middle at `at`, its face to `out`, its head to `up`.
func stand(where: Vector3, out: Vector3, up: Vector3) -> void:
	var z := out.normalized()
	var y := up.slide(z).normalized()
	global_transform = Transform3D(Basis(y.cross(z), y, z), where)
