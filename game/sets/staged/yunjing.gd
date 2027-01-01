extends "res://game/sets/stage.gd"
## Yunjing from the river: the boat comes in with Eli on its foredeck, and the eye
## goes up over the wall to all those roofs. Then a pier, a clerk, and his book.
## Eli is a deckhand under a sack of rice until the book is shut; then he stands up.
## The clerk waits at the quay. There is a line in it that is still empty.
## Metres of the pier: x is to the east, z to the south; the quay is at z = -16.
const Kit := preload("res://world/kit.gd")
const Book := preload("res://game/sets/staged/clerk_book.gd")
## Where the boat lies, and where it came from.
const MOORED := Vector3(4.75, -.06, -1.0)
const STREAM := Vector3(15.0, -.06, 41.0)
var _ship: MeshInstance3D
var _book: Node3D
var _brush: MeshInstance3D
var _drop: MeshInstance3D
var _sack: MeshInstance3D
var _ranges: Array[MeshInstance3D] = []
var _down := 0.0
var _rest := Vector3.ZERO


func _init() -> void:
	room = "Field"


func begin() -> void:
	_ship = MeshInstance3D.new()
	_ship.mesh = Kit.piece("ship_river").mesh
	add_child(_ship)
	_book = Book.new()
	add_child(_book)
	var b := Props.new()
	b.of = "wood"
	b.cone(Vector3(0, .034, 0), Vector3(0, .265, 0), .0042, "b98a4c", .95, 14)
	b.of = "moulded"
	b.cone(Vector3(0, .028, 0), Vector3(0, .038, 0), .0048, "241c18", .95, 14)
	b.cone(Vector3(0, .012, 0), Vector3(0, .029, 0), .0050, "1b1613", .9, 14)
	b.cone(Vector3(0, .012, 0), Vector3(0, .0, 0), .0050, "1b1613", .05, 14)
	_brush = b.build(self)
	var d := Props.new()
	d.oval(Vector3.ZERO, Vector3(.0022, .0034, .0022), "0e0c0b")
	_drop = d.build(self)
	_drop.hide()
	_sack = _rice()
	_hills()


## The country north of the city, which is flat on the map and ends in a line
## when the eye goes up over the wall: three ranges in the morning haze.
func _hills() -> void:
	for layer in 3:
		var t := SurfaceTool.new()
		t.begin(Mesh.PRIMITIVE_TRIANGLES)
		var far := -1300.0 + 110.0 * layer
		var n := 160
		for i in n + 1:
			var x := lerpf(-1900., 1900., float(i) / n)
			var u := x * .0042 + layer * 11.3
			var high := (78.0 - 20.0 * layer) * (.52 + .26 * sin(u) + .17 * sin(u * 2.3 + 1.1) + .08 * sin(u * 5.1 + 2.0) + .03 * sin(u * 13.0))
			for top in 2:
				t.set_color(Color("5d7aa6").lerp(Color("4f688c"), layer * .5) if top else Color("9a9498"))
				t.add_vertex(Vector3(x, high if top else -25.0, far))
		for i in n:
			var q := i * 2
			for e: int in [q, q + 1, q + 2, q + 1, q + 3, q + 2]: t.add_index(e)
		var out := MeshInstance3D.new()
		out.mesh = t.commit()
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		paint.disable_fog = true
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		out.material_override = paint
		out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(out)
		_ranges.append(out)


## A sack of rice as it lies over a back: x is its length. Flat at the seams of
## both ends, heavy in the middle, and it hangs a little.
func _rice() -> MeshInstance3D:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 40
	var m := 36
	for i in n + 1:
		var u := i * 2.0 / n - 1.0
		var full := pow(1.0 - pow(absf(u), 3.2), .55)
		for j in m + 1:
			var a := TAU * j / m
			var c := cos(a)
			var d := sin(a)
			var lump := 1.0 + .045 * sin(u * 9.0 + a * 2.0) + .035 * sin(u * 5.0 - a * 3.0 + 1.0)
			var gather := .006 * sin(a * 11.0) * smoothstep(.62, .98, absf(u))
			t.add_vertex(Vector3(u * .40 - u * .03 * c * c * absf(u), (.020 + .098 * full * lump) * signf(d) * pow(absf(d), .8) + gather - .075 * u * u, (.165 + .030 * full * lump) * signf(c) * pow(absf(c), .7)))
	for i in n:
		for j in m:
			var q := i * (m + 1) + j
			for e: int in [q, q + 1, q + m + 1, q + 1, q + m + 2, q + m + 1]: t.add_index(e)
	t.generate_normals()
	var out := MeshInstance3D.new()
	out.mesh = t.commit()
	var paint: ShaderMaterial = Props.stuff(.30, "cloth", Color("94866a")).duplicate()
	out.material_override = paint
	out.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(out)
	# The seams are sewn with cord, and two red stitches say whose rice it is.
	var p := Props.new()
	p.of = "cloth"
	for s: float in [-1., 1.]:
		for i in 12: p.cone(Vector3(s * .385, -.071, -.150 + i * .0265), Vector3(s * .398, -.066, -.139 + i * .0265), .0032, "5e4526", 1., 8)
	p.build(out)
	return out


func thing(name_: String) -> Vector3:
	if _cast.has(name_): return eyes(name_)
	match name_:
		"zero": return global_position
		"ship": return _ship.global_position
		"book": return _book.global_position
		"line": return _book.spot(_book.line(_book.WRITTEN) + Vector3(0, 0, .02))
		"empty": return _book.spot(_book.line(_book.EMPTY) + Vector3(0, 0, .03))
		"struck": return _book.spot(_book.line(_book.GONE) + Vector3(0, 0, .02))
		"gate": return at(34, 11, -88)
		"palace": return at(34, 20, -480)
		"ground": return at(.6, 0, -6)
		"sack": return _sack.global_position
	return global_position


func tick(dt: float) -> void:
	var sailing := beat == "harbour"
	var s := STREAM + Vector3(-.35, 0, -1.9) * t if sailing else MOORED
	_ship.global_transform = Transform3D(Basis(Vector3.UP, PI), at(s.x, s.y + .03 * sin(age * .9), s.z))
	if sailing:
		_ship.rotate_object_local(Vector3.BACK, .012 * sin(age * .7))
		for row: Array in [["me", .55, 7.1, 180.0], ["c", -.95, 6.2, 172.0]]:
			var n := node(row[0])
			n.global_position = _ship.global_transform * Vector3(row[1], -.13, row[2])
			n.rotation.y = global_rotation.y + deg_to_rad(row[3]) + PI
	for r in _ranges: r.visible = sailing or beat == "skyline"
	_sack.visible = not sailing
	_book.visible = not sailing
	_brush.visible = not sailing
	if beat == "leave": _down = smoothstep(.9, 2.0, t)
	elif beat in ["quarter", "hand", "list"]: _down = 0.0
	else: _down = 1.0
	var written := 0
	var red := 0.0
	var blot := 0.0
	if beat == "quarter": written = int(t > when("name") + .35) + int(t > when("name") + 1.0)
	elif beat != "harbour": written = 2
	if beat == "names": red = smoothstep(when("write") + .25, when("write") + 1.35, t)
	elif beat in ["skyline", "pike", "cost", "bunk", "write", "walk"]: red = 1.0
	_drop.visible = false
	if beat == "walk":
		var falls := 4.1
		blot = smoothstep(falls + .14, falls + .75, t) * 1.0
		if t > falls and t < falls + .15:
			_drop.visible = true
			_drop.global_position = _book.spot(_book.line(_book.EMPTY) + Vector3(0, .035 * (1.0 - pow((t - falls) / .15, 2.0)), -.030))
	_book.show_as(written, red, blot)


func act(tag: String, p: Node3D, _dt: float) -> void:
	if tag == "k": _clerk(p)
	elif tag == "me" and beat != "harbour": _deckhand(p)


# ---------------------------------------------------------------------- the book

func _clerk(p: Node3D) -> void:
	if beat == "harbour": return
	var b := p.global_basis.orthonormalized()
	var shut := smoothstep(.1, .7, t) if beat == "leave" else 0.0
	var mid := p.global_position + b * Vector3(-.05, 1.13 - .05 * shut, -.37 + .06 * shut)
	var out := (Vector3.UP + b.z * .42).normalized()
	_book.global_transform = Transform3D(Basis(b.x, out, b.x.cross(out)), mid)
	var g := _book.global_transform
	# Close to the page his thumb alone would lie on it, without a hand.
	if close_up in ["book", "empty"]: Hands.ease(p, "L")
	else: contact["kL"] = Hands.lay(p, "L", g * Vector3(-.085, -.021, .03), -out, (b.x * .75 - b.z * .5), Hands.flat(g * Vector3(0, -.021, 0), -out), .4, b * Vector3(-.5, -.9, .2), memo("k"))
	# Where the tip of the brush is, in the book.
	var tip: Vector3 = _book.line(_book.EMPTY) + Vector3(.0, .030 + .002 * sin(age * 1.7), -.030)
	if beat == "quarter" and t > when("name") - .1:
		var w := when("name")
		var j := 0 if t < w + .65 else 1
		tip = _book.line(_book.WRITTEN) + Vector3(.006 * sin(t * 17.0), .001 + .004 * maxf(0.0, sin(t * 23.0)), .0235 * j + .006 * cos(t * 11.0))
	elif beat == "names":
		var k_ := smoothstep(when("write") + .25, when("write") + 1.35, t)
		tip = _book.red_at(k_) + Vector3.UP * (.02 * (1.0 - smoothstep(when("write"), when("write") + .25, t)) + .03 * smoothstep(when("write") + 1.45, when("write") + 1.9, t))
	var way := (out * 1.0 + b.x * .16 + b.z * .18).normalized()
	_brush.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, way)), g * tip)
	contact["kR"] = Hands.grip(p, "R", g * tip + way * .165, way, .0045, b * Vector3(.8, -.45, .1), memo("k"))


# ------------------------------------------------------------- the deckhand's back

func _bend(p: Node3D, bone_: String, by: float, axis := Vector3.RIGHT) -> void:
	var i: int = p._id[bone_]
	p._bones.set_bone_pose_rotation(i, p._bones.get_bone_pose_rotation(i) * Quaternion(axis, by))


func _deckhand(p: Node3D) -> void:
	var b := p.global_basis.orthonormalized()
	var w := 1.0 - _down
	if w > .01:
		_bend(p, "Spine", .30 * w)
		_bend(p, "Spine1", .26 * w)
		_bend(p, "Neck", .06 * w)
		_bend(p, "Neck", .10 * w, Vector3.FORWARD)
		var neck: Vector3 = p._world() * p._bones.get_bone_global_pose(p._id.Neck).origin
		_rest = p.global_position + b * Vector3(.62, .15, -.15)
		var high := Transform3D(Basis(b.x, b.y, b.z).rotated(b.x, -.42).rotated(b.z, .07), neck + b * Vector3(.03, .105, .20))
		var low := Transform3D(Basis(b.x, b.y, b.z).rotated(b.y, .6), _rest)
		_sack.global_transform = high.interpolate_with(low, _down)
		_sack.global_position += b.x * .25 * sin(PI * _down)
		var hold := _sack.global_transform
		for s: String in ["L", "R"]:
			var x := 1.0 if s == "R" else -1.0
			contact["me" + s] = Hands.lay(p, s, hold * Vector3(.325 * x, -.100, -.170), (hold.basis * Vector3(.15 * x, -.55, -.8)).normalized(), hold.basis * Vector3(-.15 * x, .9, -.4), Hands.rod(hold * Vector3(.315 * x, -.03, -.08), hold.basis.x, .075), .7, b * Vector3(.55 * x, -.75, -.35), memo("me"), smoothstep(.15, .5, w))
	else:
		_sack.global_transform = Transform3D(Basis(b.x, b.y, b.z).rotated(Vector3.UP, .5), _rest) if _rest == Vector3.ZERO else Transform3D(_sack.global_basis, _rest)
