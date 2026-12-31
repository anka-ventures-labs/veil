extends RefCounted
## Pike's carabiner: a steel screw-gate, eleven centimetres long, its collar
## full of sand, with the brass key of a truck and the key of a house on it.
## One thing with one shape, on his rig in the storm and in the field after it.
const STEEL := "bcb8ad"
const COLLAR := "908c80"
const BRASS := "c29140"
const NICKEL := "aaa9a2"
const SAND := "b8955f"
## Half the height of the ring, to the middle of the steel, and its thickness.
const TALL := .050
const ROD := .0050


## The middle of the steel, once round: wider at the top, flat on its back.
static func ring(k: float) -> Vector3:
	var a := TAU * k
	var c := cos(a)
	var s := sin(a)
	var y := TALL * signf(s) * pow(absf(s), .72)
	return Vector3(.0275 * signf(c) * pow(absf(c), .50) * lerpf(.80, 1.04, y / TALL * .5 + .5), y, 0)


## `at` is the middle of the ring, x across it, y toward its top, z out of it.
## The keys hang the way `down` is, in the same frame.
static func clip(g: RefCounted, at: Transform3D, down := Vector3.DOWN) -> void:
	var axes := at.basis.orthonormalized()
	g.of = "bare"
	var start: int = g._points.size()
	var n := 72
	var m := 12
	for i in n + 1:
		var here := ring(float(i) / n)
		var way := (ring((i + .5) / n) - ring((i - .5) / n)).normalized()
		var side := way.cross(Vector3.BACK).normalized()
		for j in m + 1:
			var out := side * cos(TAU * j / m) + Vector3.BACK * sin(TAU * j / m)
			g.point(at * (here + out * ROD), axes * out, Color(STEEL))
			if i == n or j == m: continue
			var k := start + i * (m + 1) + j
			for t: int in [k, k + m + 1, k + 1, k + 1, k + m + 1, k + m + 2]: g._indices.append(t)
	# The gate is on the right: its pin, the thread, and the collar run home on it.
	var gate := Vector3(ring(0.).x, .003, 0)
	g.lathe([[.0052, -.0215], [.0088, -.0195], [.0092, -.017], [.0092, .017], [.0088, .0195], [.0052, .0215]], at * gate, COLLAR, axes, 26)
	for i in 26:
		var out := Vector3(cos(TAU * i / 26), 0, sin(TAU * i / 26)) * .0094
		g.bar(at * (gate + out + Vector3.DOWN * .0135), at * (gate + out + Vector3.UP * .0135), .0010, .0008, "a9a598", axes * out.normalized())
	for i in 4: g.cone(at * (gate + Vector3.UP * (.0215 + .0018 * i)), at * (gate + Vector3.UP * (.0224 + .0018 * i)), .0060, "7d7a70", 1., 14)
	g.cone(at * (gate + Vector3(-.0015, -.0275, -.0062)), at * (gate + Vector3(-.0015, -.0275, .0062)), .0024, "6f6c62", 1., 12)
	# Sand, packed where the collar meets the steel and caked down one side.
	g.of = "soil"
	var chance := RandomNumberGenerator.new()
	chance.seed = 77
	for i in 280:
		var a := chance.randf() * TAU
		var y: float = [.0225, -.0215][i % 2] + chance.randf_range(-.0042, .0042)
		var r := chance.randf_range(.0058, .0088)
		if i % 5 == 0:
			y = chance.randf_range(-.017, .017)
			a = chance.randf_range(.9, 2.4)
			r = .0094
		var q := chance.randf_range(.0005, .0016)
		g.oval(at * (gate + Vector3(cos(a) * r, y, sin(a) * r)), Vector3(q * 1.2, q, q), [SAND, "a5814d", "caa873"][i % 3], Vector3.ZERO, 6)
	# Both hang from the foot of the ring and stand a little open.
	var foot := at * Vector3(0, -TALL, 0)
	var fall := axes * Basis(Quaternion(Vector3.DOWN, down.normalized()))
	_key(g, foot + axes * Vector3(-.0045, .003, 0), fall * Basis(Vector3.BACK, -.20) * Basis(Vector3.UP, .30), true)
	_key(g, foot + axes * Vector3(.0065, .003, 0), fall * Basis(Vector3.BACK, .27) * Basis(Vector3.UP, -.36), false)


# A key hanging by its bow from `at`; the flat of it looks along z.
static func _key(g: RefCounted, at: Vector3, axes: Basis, truck: bool) -> void:
	var dye := BRASS if truck else NICKEL
	var wide := .0150 if truck else .0122
	var long := .040 if truck else .033
	var flat := Basis(axes.x, axes.z, -axes.y)
	g.of = "bare"
	# The bow: a flat ring, square at the shoulders on the truck's.
	var middle := at - axes.y * (wide * .52)
	var bow := TorusMesh.new()
	bow.inner_radius = wide * .46
	bow.outer_radius = wide
	bow.rings = 24
	bow.ring_segments = 10
	g._append(bow, middle, dye, flat * Basis.from_scale(Vector3(1., .34, 1.)))
	var low := middle - axes.y * wide * .86
	var blank := func(size: Vector3, off: Vector3, tint: String) -> void:
		var piece := BoxMesh.new()
		piece.size = size
		g._append(piece, low + axes * off, tint, axes)
	if truck: blank.call(Vector3(wide * 1.72, .008, .0032), Vector3(0, -.001, 0), dye)
	blank.call(Vector3(.0100 if truck else .0082, .005, .0036), Vector3(0, -.006, 0), dye)
	blank.call(Vector3(.0070 if truck else .0060, long, .0024), Vector3(.0006, -.006 - long * .5, 0), dye)
	blank.call(Vector3(.0014, long * .9, .0030), Vector3(-.0012, -.006 - long * .48, 0), Color(dye).darkened(.32).to_html(false))
	for i in 6:
		var deep: float = [.0032, .0018, .0036, .0024, .0014, .0028][i if truck else 5 - i]
		blank.call(Vector3(deep, long * .10, .0023), Vector3(.0038 + deep * .4, -.012 - long * .135 * i, 0), dye)
