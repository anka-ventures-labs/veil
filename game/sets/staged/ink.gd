extends "res://game/sets/stage.gd"
## The night Cao falls. Wen lays four sheets side by side, and the same hooked red
## stroke stands across all of them; Eli holds one against the lamp and it burns
## through the paper. Yan keeps watch at the shutters until she hears whose hand
## it is. At the end the lamp goes out, and it is morning.
## Metres of the table: see game/sets/ford_table.gd. Without Wen it is Cao's book
## that lies before Eli, and he turns its leaves.
const Papers := preload("res://game/sets/staged/ink_papers.gd")
const TOP := .757
const LAMP := Vector3(-.48, TOP, -.37)
const STACK := Vector3(.625, TOP + .012, .395)
const LAID := ["stone", "jin's", "pei's", "yunjing's"]
const LEAVES := ["stone", "jin's", "pei's", "sealed"]
const BOOK := Vector3(-.42, TOP, .06)
var _pages: Array = []
var _dawn := 0.0
var _out := 0.0
var _blue: OmniLight3D
var _panes: Array = []
var _smoke: CPUParticles3D
var _alone := false


func _init() -> void:
	room = "Room"
	duck = 3.0


func begin() -> void:
	_alone = not _cast.has("wen")
	for i in 5:
		var page = Papers.new()
		add_child(page)
		page.setup([Papers.FORD, Papers.PAY, Papers.PAY, Papers.FORD, Papers.PAY][i], [null, Papers.STORE, null, Papers.GRAIN, Papers.STORE][i],
			["d9bd8e", "d3b27f", "dfc598", "d6b887", "cfae7c"][i], .004, i + 1)
		_pages.append(page)
	# The rest of them, tied in a cloth, and the book for him who is alone.
	var b := Props.new()
	if _alone:
		for s: float in [-1., 1.]:
			b.box(Vector3(.352, .006, .275), Vector3(0, .003, s * .139), "1b2f3b")
			for i in 6: b.box(Vector3(.342, .0022, .264 - .001 * i), Vector3(.0006 * (i % 3), .007 + .0023 * i, s * (.134 - .0005 * i)), "d9bd8e" if i % 2 else "c8a873")
		b.build(self, BOOK)
	else:
		for i in 9: b.box(Vector3(.262, .0024, .342), Vector3(.0015 * sin(i * 2.7), .0015 + .0025 * i, .002 * sin(i * 1.3)), "d9bd8e" if i % 2 else "bf9d69", Vector3(0, .012 * sin(i * 3.1), 0))
		b.build(self, STACK - Vector3.UP * .012)
	# Behind the shutters it is night, and then it is not.
	for i in 4:
		var side := -1.0 if i < 2 else 1.0
		var q := QuadMesh.new()
		q.size = Vector2(1.43, 1.46)
		var sky := StandardMaterial3D.new()
		sky.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sky.disable_fog = true
		q.material = sky
		var m := MeshInstance3D.new()
		m.mesh = q
		m.rotation.y = -PI * .5 * side
		m.position = Vector3(3.603 * side, 1.71, .79 if i % 2 else -.79)
		add_child(m)
		_panes.append(sky)
	_blue = lamp(Vector3(-2.75, 2.0, .15), "86aede", 5.6, .0, 0.0, true)
	_smoke = CPUParticles3D.new()
	var card := QuadMesh.new()
	card.size = Vector2(.05, .05)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.albedo_color = Color(.70, .78, .92, .10)
	paint.albedo_texture = cinema._film._soft() if cinema._film else null
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	card.material = paint
	_smoke.mesh = card
	_smoke.amount = 60
	_smoke.lifetime = 2.4
	_smoke.spread = 4.0
	_smoke.direction = Vector3.UP
	_smoke.gravity = Vector3(.02, .03, 0)
	_smoke.initial_velocity_min = .10
	_smoke.initial_velocity_max = .14
	_smoke.scale_amount_min = .4
	_smoke.scale_amount_max = 1.5
	_smoke.emitting = false
	add_child(_smoke)
	_smoke.position = LAMP + Vector3.UP * .20
	# The sheets and books that lie there otherwise make room for these.
	if not cinema._set: return
	# One lamp, and the dark round it.
	cinema._set.environment.ambient_light_energy = .20
	for n: Node in cinema._set.get_children():
		if n is OmniLight3D and n != cinema._set._wick: n.light_energy *= .30
	if cinema._set._wick:
		cinema._set._wick.shadow_enabled = _rich()
		cinema._set._wick.shadow_bias = .03
		cinema._set._wick.shadow_blur = 2.0
	var things: Array = cinema._set.get_children()
	for i in things.size():
		var n: Node = things[i]
		if not n is MeshInstance3D: continue
		if n.get_children().any(func(c: Node) -> bool: return c is Sprite3D): n.hide()
		elif n.position.is_equal_approx(Vector3(.626, TOP + .004, .308)):
			if _alone: continue
			n.position = Vector3(.615, TOP + .004, -.40)
			n.rotation.y = PI * .5 + .1


func thing(name_: String) -> Vector3:
	match name_:
		"zero": return global_position
		"flame": return at(LAMP.x, LAMP.y + .196, LAMP.z)
		"fan": return at(.285, TOP, .04)
		"stroke": return _pages[1 if _alone else 2].spot(.33, .48)
		"held": return _pages[0].spot(.36, .45)
		"page": return _pages[0].spot(.5, .5)
		"book": return at(BOOK.x, BOOK.y + .02, BOOK.z)
		"window": return at(-3.55, 1.65, .55)
	return _pages[0].global_position


# ------------------------------------------------------------- what the papers do

## Where a sheet lies once it is laid, and when it is taken up and put down.
func _place(i: int) -> Vector3:
	return Vector3(.06 + .15 * i, TOP + .006 + .0045 * i, .045 + .012 * (i % 2))

func _down(i: int) -> Vector3:
	return Vector3([.05, -.03, .035, -.045][i], 0, 1)

func _when_laid(i: int) -> Vector2:
	var till := when(LAID[i]) + .12
	return Vector2(till - .62 if i == 0 else maxf(till - .62, when(LAID[i - 1]) + .42), till)


func tick(dt: float) -> void:
	var turned := beat in ["dawn", "end"] or _alone and beat == "zhao"
	var goal := 0.0
	if beat == "end": goal = 1.0
	elif turned: goal = .55 * smoothstep(when("dawn") - 1.5, when("dawn") + 1.5, t)
	_dawn = move_toward(_dawn, goal, dt * .55)
	_out = smoothstep(1.15, 1.5, t) if beat == "end" else 0.0
	_blue.light_energy = lerpf(.16, 3.4, _dawn)
	for sky: StandardMaterial3D in _panes: sky.albedo_color = Color("0b1626").lerp(Color("9dbfe6"), _dawn)
	if cinema._set and cinema._set._wick:
		cinema._set._wick.light_energy *= 1.0 - _out
		cinema._set._flame.visible = _out < .8
		cinema._set._flame.rotation.z += .9 * smoothstep(.85, 1.3, t) if beat == "end" else 0.0
	_smoke.emitting = _out > .6
	if _alone: _leaves()
	else: _sheets()


func _sheets() -> void:
	for i in 4:
		var page = _pages[i]
		page.glow = 0.0
		page.visible = beat != "spread"
		page.rest(at(_place(i).x, _place(i).y, _place(i).z), Vector3.UP, _down(i))
		if beat == "vault":
			var w := _when_laid(i)
			var f := smoothstep(w.x, w.y, t)
			page.visible = t > w.x
			var here := (STACK + Vector3.UP * .012).lerp(_place(i), f) + Vector3.UP * .10 * sin(PI * f)
			page.rest(at(here.x, here.y, here.z), Vector3(-.30 * sin(PI * f), 1, .10 * sin(PI * f)), Vector3.BACK.lerp(_down(i), f))
	_pages[4].visible = beat in ["dawn", "end"]
	_pages[4].rest(at(-.09, TOP + .0005, .05), Vector3.UP, Vector3(-.06, 0, 1))
	if beat in ["blank", "zhao"]: _hold(1.0 if beat == "zhao" else smoothstep(.1, 1.3, t))


## Up against the lamp, where he and we can read it.
func _hold(w: float) -> void:
	var page = _pages[0]
	var c := Vector3(-.52, .93, -.03).lerp(Vector3(-.60, 1.135, -.15), w)
	var out := (Vector3(-1.08, 1.42, .26) - c).normalized()
	page.rest(at(c.x, c.y, c.z), Vector3(-.2, 1, .2).lerp(out, w), Vector3(.25, -.2, 1).lerp(Vector3(0, -1, 0), w))
	page.glow = lerpf(.03, .55, w) * (1.0 + .05 * sin(age * 7.7) + .04 * sin(age * 17.6))


## The leaves of the book, each turned at its word: from his left to his right.
func _leaves() -> void:
	var read := -1
	var next := 5
	for i in 5:
		var page = _pages[i]
		page.glow = 0.0
		var f := 1.0 if i < 4 else 0.0
		if beat in ["spread", "book"]:
			var w := when(LEAVES[i]) if i < 4 and beat == "book" else INF
			f = smoothstep(w - .45, w + .15, t)
		# Only the top of each pile is drawn: ink does not show through nine leaves.
		if f >= 1.0: read = i
		elif f <= 0.0: next = mini(next, i)
		var a := PI * f
		var side := Vector3(0, sin(a), -cos(a))
		var mid := BOOK + Vector3(0, .0235, 0) + side * (.131 + .004) + Vector3.UP * (.0012 * (i if f > .5 else 4 - i))
		page.rest(at(mid.x, mid.y, mid.z), Vector3(0, cos(a), sin(a)) * (1.0 if f < .5 else -1.0), Vector3(-1, 0, 0))
	for i in 5: _pages[i].visible = i == read or i == next or (i > read and i < next)


# ------------------------------------------------------------------- what they do

func _lean_in(p: Node3D, by: float) -> void:
	for row: Array in [["Spine", .5], ["Spine1", .5], ["Neck", -.45]]:
		var b: int = p._id[row[0]]
		p._bones.set_bone_pose_rotation(b, p._bones.get_bone_pose_rotation(b) * Quaternion(Vector3.RIGHT, by * row[1]))


## The flat hand with only its first finger out.
func _point(p: Node3D, side: String, w := 1.0) -> void:
	var fold := Hands._fold(p, side)
	for f: int in [2, 3, 4]:
		var id: int = p._bones.find_bone("%s Finger%d" % [side, f])
		for j in 3: p._bones.set_bone_pose_rotation(id + j, p._bones.get_bone_pose_rotation(id + j).slerp(Quaternion(fold, [1.0, 1.35, .7][j]), w))


func _on_table(tag: String, p: Node3D, side: String, x: float, z: float, along: Vector3, most := .45) -> void:
	var on := at(x, TOP + .002, z)
	contact[tag + side] = Hands.lay(p, side, on, Vector3.UP, along, Hands.flat(on, Vector3.UP), most, p.global_basis.orthonormalized() * Vector3(.6 if side == "R" else -.6, -.5, .2), memo(tag))


func act(tag: String, p: Node3D, _dt: float) -> void:
	match tag:
		"wen": _wen(p)
		"me": _eli(p)
		"yan": _yan(p)


func _wen(p: Node3D) -> void:
	_lean_in(p, .34 if beat in ["vault", "stroke"] else .16)
	var elbow := Vector3(.25, -.5, -.75)
	if beat == "vault":
		_on_table("wen", p, "L", .72, .46, Vector3(-1, 0, .25))
		var to := STACK + Vector3(.10, .016, .02)
		for i in 4:
			var w := _when_laid(i)
			var mine: Vector3 = _pages[i].global_transform * Vector3(.105, .004, .03) - global_position
			if t < w.x: to = to.lerp(STACK + Vector3(.10, .016, .02), smoothstep(w.x - .35, w.x, t))
			elif t < w.y: to = mine
			else: to = mine + Vector3(.05, .03, .02) * smoothstep(w.y, w.y + .25, t)
		contact["wenR"] = Hands.lay(p, "R", at(to.x, to.y, to.z), Vector3.UP, Vector3(-1, 0, -.18), Hands.flat(at(to.x, to.y - .003, to.z), Vector3.UP), .42, elbow, memo("wen"))
	elif beat == "stroke":
		# Her finger goes down the stroke, as the brush went.
		var from := when("look")
		var down := smoothstep(from + .2, when("end") - .1, t)
		var tip: Vector3 = _pages[2].spot(lerpf(.40, .27, down), lerpf(.22, .80, down))
		_on_table("wen", p, "L", .74, .40, Vector3(-1, 0, .25))
		var along := Vector3(-.9, 0, -.45).normalized()
		contact["wenR"] = Hands.lay(p, "R", tip - along * .115 + Vector3.UP * .030, Vector3.UP, along + Vector3.DOWN * .10, {}, .15, elbow, memo("wen"))
		_point(p, "R")
	else:
		_on_table("wen", p, "R", .70, .10, Vector3(-1, 0, .30))
		_on_table("wen", p, "L", .71, .33, Vector3(-1, 0, -.15))


func _eli(p: Node3D) -> void:
	_lean_in(p, .20)
	if _alone:
		_reader(p)
		return
	if beat in ["blank", "zhao"]:
		var g: Transform3D = _pages[0].global_transform
		for s: String in ["L", "R"]:
			var x := -1.0 if s == "L" else 1.0
			contact["me" + s] = Hands.lay(p, s, g * Vector3(.118 * x, -.013, .120), -g.basis.y, g.basis * Vector3(-.62 * x, 0, -.78), Hands.flat(g * Vector3(0, -.016, 0), -g.basis.y), .22, Vector3(-.2, -.9, .5 * x), memo("me"))
	elif beat == "end":
		_on_table("me", p, "R", -.30, .22, Vector3(1, 0, -.35))
		_on_table("me", p, "L", -.66, -.12, Vector3(1, 0, .25))
	else:
		_on_table("me", p, "R", -.60, .24, Vector3(1, 0, -.35))
		_on_table("me", p, "L", -.66, -.06, Vector3(1, 0, .25))


## Alone: his left hand turns the leaves, his right keeps the book open.
func _reader(p: Node3D) -> void:
	_on_table("me", p, "R", -.60, .36, Vector3(1, 0, -.35))
	var to := BOOK + Vector3(-.10, .03, -.285)
	if beat == "book":
		for i in 4:
			var w := when(LEAVES[i])
			var g: Transform3D = _pages[i].global_transform
			var mine: Vector3 = g * Vector3(-.120 if t < w - .15 else .120, .004, .10) - global_position
			to = to.lerp(mine, smoothstep(w - .65, w - .45, t) * (1.0 - smoothstep(w - .12, w + .1, t)))
	elif beat in ["zhao"]:
		to = _pages[3].spot(.5, .9) - global_position + Vector3.UP * .012
	contact["meL"] = Hands.lay(p, "L", at(to.x, to.y, to.z), Vector3.UP, Vector3(1, 0, .2), Hands.flat(at(to.x, to.y - .004, to.z), Vector3.UP), .42, Vector3(-.5, -.5, -.7), memo("me"))


func _yan(p: Node3D) -> void:
	if beat == "clans" or beat in ["dawn", "end"]:
		if node("yan").global_position.distance_to(at(.42, 0, -.92)) < .25:
			_lean_in(p, .30)
			var on := at(.19, TOP + .002, -.50)
			contact["yanR"] = Hands.lay(p, "R", on, Vector3.UP, Vector3(-.25, 0, 1), Hands.flat(on, Vector3.UP), .45, Vector3(-.6, -.3, -.5), memo("yan"))
