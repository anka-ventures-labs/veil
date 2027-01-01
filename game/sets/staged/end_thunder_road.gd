extends "res://game/sets/stage.gd"
## Before sunrise at the gate of the farm. The lantern still burns on the post
## and lights the two women; the sky behind the road is red, and that is where
## the men stand. Zhou ties up what they are to eat. Her hand finds the sleeve
## of the coat that was her son's. He bows to them, as it is done here, and the
## gate stays open behind him.
## Metres of the gate: the yard is behind z = 0, the lantern at [1.5, .6], the
## sun comes up over +x, the road to Lingzhou goes to -x. Danny lies at [53, 39].
const LAMP := Vector3(1.5, 1.62, .78)
const POST := Vector2(50.6, 35.4)
var _bundle: Node3D
var _post: Node3D
var _swing := Vector3.ZERO
var _was := Vector3.ZERO
var _fill: OmniLight3D


func _init() -> void:
	room = "Field"


func begin() -> void:
	_bundle = Node3D.new()
	add_child(_bundle)
	_cloth()
	_marker()
	lamp(LAMP, "ff9a48", 5.2, 1.5, .30, true)
	# The red of the sky on what the hands do, which the two of them would stand before.
	_fill = lamp(Vector3(1.5, 1.55, 2.5), "ffae80", 2.6, 1.7)


## A square of blue cloth, its four corners knotted over what is in it. Its
## frame hangs from the knot: everything else is below.
func _cloth() -> void:
	var g := Props.new()
	g.of = "cloth"
	g.dusty = .2
	var n := 56
	var m := 22
	for i in n + 1: for j in m + 1:
		var a := TAU * i / n
		var v := float(j) / m
		# Flat bread lies in it: wider than high, and the cloth runs up to the knot in folds.
		var h := -.215 + .205 * v
		var r := .125 * pow(sin(PI * clampf(.10 + v * .78, 0.0, 1.0)), .62) * (1.0 - .84 * smoothstep(.50, 1.0, v)) + .010
		var fold := smoothstep(.30, .95, v)
		r *= 1.0 + fold * (.16 * sin(a * 9.0 + 1.3 * sin(a * 2.0)) + .08 * sin(a * 17.0)) + .025 * sin(a * 3.0 + v * 5.0) * (1.0 - fold)
		var q := Vector3(cos(a) * r * 1.12, h + .010 * sin(a * 4.0) * (1.0 - v), sin(a) * r * .88)
		var dye := Color("64799c").lerp(Color("3f5274"), .5 + .5 * sin(a * 9.0 + 1.3 * sin(a * 2.0) + .5) * fold).lerp(Color("8b9ab4"), .25 * absf(sin(a * 5.0 + v * 9.0)) * (1.0 - fold))
		g.point(q, Vector3(cos(a), .55 * (v * 2.0 - 1.0) * (1.0 - fold) + .35 * fold, sin(a)).normalized(), dye)
		if i == n or j == m: continue
		var k := i * (m + 1) + j
		for p: int in [k, k + 1, k + m + 1, k + 1, k + m + 2, k + m + 1]: g._indices.append(p)
	# The knot, and two ears of it.
	g.oval(Vector3(0, .004, 0), Vector3(.024, .019, .020), "566a8c", Vector3(0, 0, .2), 14)
	g.oval(Vector3(.006, .014, .004), Vector3(.018, .013, .023), "64799c", Vector3(.3, .5, 0), 14)
	for s: float in [-1.0, 1.0]:
		var at_ := Vector3(.016 * s, .012, 0)
		g.oval(at_ + Vector3(.026 * s, .010, .003), Vector3(.034, .0055, .019), "64799c", Vector3(.25, .2 * s, .38 * s), 18)
		g.oval(at_ + Vector3(.050 * s, .010, .009), Vector3(.022, .0035, .011), "586d8f", Vector3(.4, .5 * s, -.25 * s), 14)
	g.build(_bundle)


## The post Lan set for Danny: his letters, as she copied them.
func _marker() -> void:
	_post = Node3D.new()
	add_child(_post)
	_post.position = Vector3(POST.x, cinema._on_ground([POST.x, POST.y]).y - global_position.y, POST.y)
	_post.rotation.y = 1.16
	var g := Props.new()
	g.of = "wood"
	g.dusty = .3
	g.box(Vector3(.085, 1.10, .055), Vector3(0, .50, 0), "8a6844", Vector3(0, .05, 0))
	g.box(Vector3(.40, .165, .026), Vector3(0, .82, .040), "a07c52")
	g.box(Vector3(.40, .004, .027), Vector3(0, .795, .0405), "6f5236", Vector3(0, 0, .01))
	for x: float in [-.18, .18]: g.disc(Vector3(x, .82, .054), .005, .003, "3a3632", Vector3(PI * .5, 0, 0))
	g.of = "soil"
	for i in 34:
		var a := i * 2.4
		var r := .55 * sqrt(i / 34.0)
		g.oval(Vector3(cos(a) * r * .8, .02, .75 + sin(a) * r * 1.7), Vector3(.17, .10 * (1.15 - r), .15), ["6a523a", "5d4733", "775d42"][i % 3], Vector3(a, a, 0), 7)
	g.build(_post)
	Props.ink(_post, "OWENS", Vector3(0, .822, .0545), "2a2019", .098)


func thing(name_: String) -> Vector3:
	match name_:
		"bundle": return _bundle.global_position + Vector3.DOWN * .06
		"lantern": return at(LAMP.x, LAMP.y + .1, .6)
		"post": return _post.global_position + Vector3.UP * .82
		"sleeve": return _sleeve().origin
		"door": return at(-8.9, 1.7, -18.9)
		"road": return at(-16, 1.2, 9.5)
	return global_position


func _sleeve() -> Transform3D:
	var f := bone("me", "L Forearm")
	f.origin = f.origin.lerp(bone("me", "L Hand").origin, .45)
	return f


## Who has it: she ties it, she gives it, he has it.
func _given() -> float:
	if beat == "gate": return 0.0
	if beat == "bundle": return smoothstep(when("don't") - .9, when("don't") - .1, t)
	return 1.0


func tick(dt: float) -> void:
	_bundle.visible = beat != "act_two"
	_lamps[1][1] = 3.6 if close_up == "tie" else 1.7
	var hand := beat == "coat" and close_up == ""
	_fill.visible = hand or close_up in ["give", "tie", "post"]
	_fill.position = Vector3(1.5, 1.55, 2.5) if close_up == "give" else Vector3(-.9, 1.5, 1.0) if hand else Vector3(POST.x + 1.5, _post.position.y + 1.7, POST.y + 1.0) if close_up == "post" else Vector3(-.5, 1.5, .8)
	if beat == "gate" or beat == "bundle" and _given() < 1.0: return
	# It hangs from his hand, and swings as he goes.
	var h := Hands.palm(person("me"), "R")
	var v := (h - _was) / maxf(dt, .001) if _was != Vector3.ZERO and h.distance_to(_was) < .5 else Vector3.ZERO
	_was = h
	_swing = _swing.lerp(-v.limit_length(1.6) * .16, 1.0 - exp(-5.0 * dt))
	var up := (Vector3.UP - _swing).normalized()
	var x := node("me").global_basis.orthonormalized().x.slide(up).normalized()
	_bundle.global_transform = Transform3D(Basis(x, up, x.cross(up)), h - up * .020)


func act(tag: String, p: Node3D, _dt: float) -> void:
	var b := p.global_basis.orthonormalized()
	match tag:
		"zhou": _zhou(p, b)
		"me": _eli(p, b)


func _zhou(p: Node3D, b: Basis) -> void:
	if beat == "gate" or beat == "bundle" and _given() < 1.0:
		var w := _given()
		var tie := 1.0 - smoothstep(2.6, 3.2, t) if beat == "gate" else 0.0
		var pull := .5 + .5 * sin(age * 2.7)
		var mid := p.global_position + b * Vector3(0, lerpf(1.02, 1.05, w), lerpf(-.27, -.44, w))
		if beat == "gate":
			mid = p.global_position + b * Vector3(0, 1.02 + .006 * pull * tie, -.28)
			var tilt := b * Basis(Vector3.BACK, .06 * sin(age * 2.7) * tie)
			_bundle.global_transform = Transform3D(tilt, mid)
			for s: String in ["L", "R"]:
				var side := 1.0 if s == "R" else -1.0
				var on := mid + b * Vector3(side * (.040 + .022 * pull * tie), .012 + .012 * pull * tie, -.002)
				contact["zhou" + s] = Hands.grip(p, s, on, b * Vector3(-side, .30, -.25), .010, Vector3(-side * .6, -.75, -.25), memo("zhou"))
		else:
			_bundle.global_transform = Transform3D(b, mid)
			# One hand under it, one over the knot.
			contact["under"] = Hands.lay(p, "L", mid + Vector3.DOWN * .222 + b * Vector3(-.03, 0, .01), Vector3.DOWN, b * Vector3(.45, 0, -1), Hands.flat(mid + Vector3.DOWN * .214, Vector3.DOWN), .5, Vector3(.55, -.8, -.2), memo("zhou"))
			contact["knot"] = Hands.grip(p, "R", mid + Vector3.DOWN * .012, b * Vector3(-.8, .1, -.5), .014, Vector3(-.6, -.7, -.2), memo("zhou"))
		return
	if beat == "bundle":
		for s: String in ["L", "R"]: Hands.ease(p, s)
	elif beat == "coat":
		# Down the sleeve, over the seam she sewed once, and there it stays.
		var go := smoothstep(.2, when("coat") + .6, t)
		var f := _sleeve()
		var down := (bone("me", "L Hand").origin - bone("me", "L Forearm").origin).normalized()
		var c := node("me").global_basis.orthonormalized()
		var out := (-c.x * .85 + c.y * .25 - c.z * .45).slide(down).normalized()
		var on := f.origin + down * lerpf(-.10, .02, go) + .006 * sin(age * 1.4) * down
		contact["sleeve"] = Hands.lay(p, "R", on + out * .056, out, (down * .35 + c.z * 1.0 - c.x * .2), Hands.rod(on, down, .052), .7, Vector3(-.55, -.75, -.15), memo("zhou"))
		Hands.ease(p, "L")
	elif beat in ["hill", "look", "lingzhou"]:
		_clasp(p, b, "zhou", .93)


func _eli(p: Node3D, b: Basis) -> void:
	if beat == "act_two": return
	var w := _given()
	if beat == "bundle":
		if w > .0:
			var k_ := smoothstep(0.0, .8, w)
			# From below and from the side: a palm turned right up would wring the wrist.
			var out := (Vector3.DOWN * .75 - b.x).normalized()
			var mid := _bundle.global_position + Vector3.DOWN * .175 - b.x * .095
			if w < 1.0: contact["take"] = Hands.lay(p, "L", mid + out * .012, out, b * Vector3(.3, .1, -1), Hands.flat(mid, out), .5, Vector3(.5, -.8, -.2), memo("me"), k_)
		if w >= 1.0: _carry(p, b, smoothstep(when("don't") - .1, when("don't") + .6, t))
		Hands.ease(p, "L")
	elif beat != "gate":
		_carry(p, b, 1.0)
		if beat == "coat":
			# His arm stays where she has it.
			var at_ := p.global_position + b * Vector3(-.14, 1.04, -.45)
			Hands.lay(p, "L", at_, b * Vector3(-.9, .1, -.3), b * Vector3(.35, -.15, -1), {}, .9, Vector3(.6, -.8, -.3), memo("me"))
		else: Hands.ease(p, "L")
	if beat == "look":
		# From the hip and slowly: it is not a nod.
		var low := smoothstep(.35, 1.25, t) * (1.0 - smoothstep(2.1, 3.0, t))
		for row: Array in [["Spine", .30], ["Spine1", .17], ["Spine2", .13], ["Neck", .10]]:
			var i: int = p._bones.find_bone(row[0])
			p._bones.set_bone_pose_rotation(i, p._bones.get_bone_pose_rotation(i) * Quaternion(Vector3.RIGHT, row[1] * low))
		_carry(p, b, 1.0)
	elif beat == "lingzhou":
		# "Limp a little": he drops on one foot as long as the old man looks.
		var drop := bone("me", "L Foot").origin.y - bone("me", "R Foot").origin.y
		var i: int = p._id.Spine
		p._bones.set_bone_pose_rotation(i, p._bones.get_bone_pose_rotation(i) * Quaternion(Vector3.BACK, clampf(drop * .55, -.02, .09)))


## Its knot in his right hand, down at his side.
func _carry(p: Node3D, b: Basis, w: float) -> void:
	if w < 1.0:
		var from := p.global_position + b * Vector3(.05, 1.05, -.40)
		var to := p.global_position + b * Vector3(.29, .80, -.06)
		var mid := from.lerp(to, w) + b * Vector3(.05, 0, -.06) * sin(w * PI)
		Hands.grip(p, "R", mid, b * Vector3(0, .1, -1), .015, Vector3(-.5, -.8, -.35), memo("me"))
		return
	Hands.close(p, "R", Hands.rod((p._world() * p._hand("R")).origin, (p._world() * p._hand("R")).basis.y, .015), 1.0, memo("me"))
	Hands._thumb(p, "R", .85)


## One hand in the other before her, so as to keep them there.
func _clasp(p: Node3D, b: Basis, who: String, high: float) -> void:
	var mid := p.global_position + b * Vector3(.0, high, -.235)
	contact[who + "R"] = Hands.lay(p, "R", mid, b * Vector3(0, .35, -1), b * Vector3(-1, -.18, 0), Hands.rod(mid + b.z * .03, b.x, .03), .55, Vector3(-.65, -.7, -.1), memo(who))
	contact[who + "L"] = Hands.lay(p, "L", mid + b * Vector3(.018, .004, -.030), b * Vector3(0, .35, -1), b * Vector3(1, -.18, 0), Hands.rod(mid, b.x, .030), .7, Vector3(.65, -.7, -.1), memo(who))
