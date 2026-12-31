extends RefCounted
## Eli after the flash: still in his seat, with no seat under him. A breath,
## the fall, and what is left of him on the sand while he calls for them.
##
## One timeline over the shots `drop`, `danny` and `empty`, so that a cut does
## not move him. Each channel has its own keys and goes through them without
## overshooting, so nothing swings under the ground. Points are in metres along
## the axes of the scene, from the ground under his seat: x to his left, z ahead.
const Hands := preload("res://game/sets/hands.gd")
## As high as that is above his place in the truck. The camera of `drop` stands
## higher by as much as that of `vanish`, so he keeps his place in the picture.
const LIFT := .70
## Until when he hangs there, and how long he falls from there to the sand.
const HELD := .62
const FALLS := .535
const LANDS := HELD + FALLS
## The hand he looks at, from his hip: the middle of the palm, what the palm is
## turned away from, and which way the fingers point.
const HAND := Vector3(.080, .590, .450)
const HAND_BACK := Vector3(-.06, .36, -.93)
const HAND_ALONG := Vector3(-.92, .34, .20)
const HAND_ELBOW := Vector3(.95, -.22, .10)

var hip := Vector3.ZERO
## When he calls each of them, in seconds since the flash.
var calls := []
var _keys := {}
var _from := {"vanish": 0., "drop": 0.}
var _base := Transform3D.IDENTITY
var _frame := Transform3D.IDENTITY


## `seat` is his hip in the truck, `frame` the scene, `node` how he stands in it.
func _init(seat: Vector3, frame: Transform3D, node: Transform3D, shots: Array, words: Array) -> void:
	hip = seat
	_frame = frame
	_base = node
	var t := 0.
	var lead := 0.
	for s: Dictionary in shots:
		if not s.get("beat", "") in ["drop", "danny", "empty"]: continue
		_from[s.beat] = t
		t += float(s.time)
		if s.beat == "danny": lead = float(s.get("lead", 0.))
	var call: Array = []
	for w: Array in words: if w[0] != "dolan": call.append(_from.danny + lead + float(w[1]))
	while call.size() < 4: call.append((call[-1] if call else _from.danny) + 1.2)
	calls = call
	_lay_keys(call, _from.empty)


func _lay_keys(call: Array, end: float) -> void:
	var up := hip.y + LIFT
	var l := LANDS
	var d: float = _from.danny
	# Down he goes by gravity alone, whatever the rest of him does.
	_track("y", [[l, .135], [l + .10, .175], [l + .21, .13], [d, .13], [d + .9, .125], [end + 1., .125]])
	_track("z", [[0., 0.], [HELD, 0.], [l, -.03], [l + .25, .01], [d, .01]])
	# How far he lies back, how far over on his left side, how far he is bent.
	_track("back", [[0., 0.], [HELD, 0.], [HELD + .25, 10.], [l, 34.], [l + .13, 72.], [l + .24, 87.], [l + .42, 83.], [l + .60, 86.], [d + .10, 86.], [call[0] - .12, 58.], [call[1], 57.], [call[1] + .5, 60.], [call[2], 60.], [call[2] + .5, 64.], [call[3], 63.], [end + .10, 66.], [end + .85, 88.5], [end + 1.1, 87.], [end + 1.4, 87.5]])
	_track("side", [[l + .5, 0.], [d + .10, 0.], [call[0] - .12, 17.], [call[2], 18.], [end + .10, 17.], [end + .9, 0.]])
	_track("lean", [[0., .044], [HELD, .044], [HELD + .3, .30], [l, .62], [l + .20, .30], [l + .45, .04], [d + .10, .05], [call[0] - .12, .34], [end + .10, .34], [end + .85, -.07]])
	_track("nod", [[0., 0.], [.18, 0.], [HELD, .10], [HELD + .3, .14], [l, .26], [l + .20, .42], [l + .33, -.10], [l + .5, .02], [d + .10, .04], [call[0] - .12, .10], [end + .10, .12], [end + .55, .05], [end + .95, -.07], [end + 1.2, -.04]])
	# The left hand: up before him, thrown out, flat on the sand, under him as he
	# props himself on that elbow, and at the last on his belly.
	_way("L", [[0., HAND + Vector3(0, up, 0)], [HELD, HAND + Vector3(0, up, 0)], [HELD + .28, Vector3(.50, up + .32, .26)], [l, Vector3(.66, .98, .10)], [l + .13, Vector3(.70, .52, -.22)], [l + .25, Vector3(.70, .09, -.42)], [l + .36, Vector3(.70, .13, -.42)], [l + .46, Vector3(.70, .09, -.41)], [d + .10, Vector3(.70, .09, -.41)], [d + .38, Vector3(.61, .15, -.34)], [call[0] - .12, Vector3(.47, .098, -.20)], [end + .10, Vector3(.47, .098, -.20)], [end + .55, Vector3(.34, .22, -.20)], [end + .95, Vector3(.05, .27, -.25)]])
	_way("R", [[0., Vector3(-.14, up + .12, .329)], [HELD, Vector3(-.14, up + .12, .329)], [HELD + .28, Vector3(-.52, up + .12, .34)], [l, Vector3(-.66, .92, .18)], [l + .15, Vector3(-.70, .55, -.18)], [l + .29, Vector3(-.72, .09, -.36)], [l + .39, Vector3(-.72, .11, -.36)], [l + .49, Vector3(-.72, .09, -.36)], [d + .10, Vector3(-.72, .09, -.36)], [d + .5, Vector3(-.45, .45, -.25)], [call[0] - .1, Vector3(-.16, .86, -.30)], [end, Vector3(-.16, .62, -.18)], [end + .30, Vector3(-.36, .40, -.10)], [end + .62, Vector3(-.50, .09, -.06)]])
	# Feet up over him, then the heels come down, one after the other, and jump.
	_way("lf", [[0., Vector3(.162, up - .329, .46)], [HELD, Vector3(.162, up - .329, .46)], [HELD + .28, Vector3(.20, up - .35, .62)], [l, Vector3(.22, .52, .74)], [l + .18, Vector3(.24, .80, .55)], [l + .46, Vector3(.22, .09, .74)], [l + .55, Vector3(.22, .17, .75)], [l + .65, Vector3(.22, .09, .75)], [d + .1, Vector3(.22, .09, .75)], [end + .2, Vector3(.22, .09, .75)], [end + 1.1, Vector3(.17, .09, .79)]])
	_way("rf", [[0., Vector3(-.162, up - .327, .46)], [HELD, Vector3(-.162, up - .327, .46)], [HELD + .28, Vector3(-.18, up - .22, .60)], [l, Vector3(-.20, .66, .68)], [l + .20, Vector3(-.22, .86, .48)], [l + .54, Vector3(-.20, .09, .58)], [l + .62, Vector3(-.20, .14, .59)], [l + .71, Vector3(-.20, .09, .59)], [d + .1, Vector3(-.20, .09, .59)], [call[0] - .2, Vector3(-.20, .09, .52)], [end + .3, Vector3(-.20, .09, .52)], [end + 1.2, Vector3(-.19, .09, .74)]])
	# Which way elbows and knees point.
	_way("le", [[0., HAND_ELBOW], [HELD, HAND_ELBOW], [HELD + .28, Vector3(.6, -.7, -.3)], [l, Vector3(.6, -.7, -.4)], [l + .2, Vector3(.3, .12, -.9)], [d + .1, Vector3(.3, .12, -.9)], [call[0] - .12, Vector3(.35, -.9, -.45)], [end + .1, Vector3(.35, -.9, -.45)], [end + .8, Vector3(1., -.35, -.1)]])
	_way("re", [[0., Vector3(-.38, -.86, -.73)], [HELD, Vector3(-.38, -.86, -.73)], [l, Vector3(-.6, -.7, -.4)], [l + .2, Vector3(-.3, .12, -.9)], [d + .1, Vector3(-.3, .12, -.9)], [call[0] - .1, Vector3(-.75, -.45, .35)], [end + .1, Vector3(-.75, -.45, .35)], [end + .6, Vector3(-.7, .3, -.4)]])
	_way("lk", [[0., Vector3(.24, .35, 1.)], [HELD, Vector3(.24, .35, 1.)], [l, Vector3(.25, 1., .3)], [l + .3, Vector3(.25, 1., .2)]])
	_way("rk", [[0., Vector3(-.24, .35, 1.)], [HELD, Vector3(-.24, .35, 1.)], [l, Vector3(-.25, 1., .3)], [l + .3, Vector3(-.25, 1., .2)]])
	# How much of the hand before his face there is once he calls, and how high.
	_track("ward", [[d + .35, 0.], [call[0] - .1, 1.], [end, 1.], [end + .22, 0.]])
	_track("sinks", [[call[0] + .3, 0.], [call[1], .22], [call[2], .5], [call[3], .8], [end, 1.]])
	_track("shut", [[end + .35, 0.], [end + .62, .55], [end + .85, .30], [end + 1.35, 1.]])


func _track(name_: String, keys: Array) -> void:
	_keys[name_] = keys


func _way(name_: String, keys: Array) -> void:
	for i in 3: _keys[name_ + "xyz"[i]] = keys.map(func(k: Array) -> Array: return [k[0], k[1][i]])


## The loose ends on him: his scarf, and the tongue of a strap. They hang, float
## when nothing weighs anything, stream up as he falls, and fly in the storm.
## [place on the chest, length, width, colour]
const LOOSE := [[Vector3(.050, .205, .125), .26, .046, "6f6349"], [Vector3(.118, .085, .190), .15, .024, "4d4936"], [Vector3(-.112, .070, .195), .13, .024, "4d4936"]]
const LINKS := 12
var _ends: Array[MeshInstance3D] = []


func trail(p: Node3D, role: String, t: float) -> void:
	if DisplayServer.get_name() == "headless": return
	if _ends.is_empty(): _sew(p)
	var chest: Transform3D = p._world() * p._bones.get_bone_global_pose(p._id.Spine2)
	var b := chest.basis.orthonormalized()
	var x := _frame.basis.orthonormalized()
	var after := role != "vanish"
	var floats := smoothstep(0., .35, t) * (1. - smoothstep(HELD, HELD + .12, t)) if after else 0.
	var falls := smoothstep(HELD, HELD + .14, t) * (1. - smoothstep(LANDS, LANDS + .15, t)) if after else 0.
	var blown := smoothstep(LANDS + .1, LANDS + .5, t) if after else 0.
	var wind := x * Vector3(-.9, 0., -.40)
	wind = (wind - b.z * wind.dot(b.z)).normalized()
	for k in LOOSE.size():
		var row: Array = LOOSE[k]
		var at: Vector3 = chest * (row[0] as Vector3)
		var long: float = row[1] / LINKS
		var ribbon := _ends[k].mesh as ImmediateMesh
		ribbon.clear_surfaces()
		ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in LINKS + 1:
			var s := float(i) / LINKS
			var wave := sin(t * lerpf(2.2, 15., maxf(blown, falls)) - s * 4.2 + k * 2.1) * s
			# It leaves the cloth lying flat and only then goes its own way.
			var way := -b.y + b.z * .06
			way = way.lerp(b.y * (1.5 * s - .25) + b.z * (.85 - .35 * s) + b.x * (.30 * wave), floats)
			way = way.lerp(-b.y * (1. - 3.2 * s) + b.z * .55 + b.x * (.35 * wave), falls)
			way = way.lerp(wind - b.z * (.55 * s) + (b.z * .45 + b.x * .30) * wave * s, blown)
			way = way.normalized()
			var across := b.x if blown < .5 else b.y
			var side := (across - way * across.dot(way)).normalized().rotated(way, .5 * wave * maxf(floats, falls))
			var half := side * float(row[2]) * .5
			ribbon.surface_set_normal(way.cross(side) if way.cross(side).dot(b.z) > 0. else side.cross(way))
			ribbon.surface_add_vertex(at - half)
			ribbon.surface_add_vertex(at + half)
			at += way * long
		ribbon.surface_end()


func _sew(p: Node3D) -> void:
	for row: Array in LOOSE:
		var cloth := StandardMaterial3D.new()
		cloth.albedo_color = Color(row[3])
		cloth.roughness = 1.
		cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
		var end := MeshInstance3D.new()
		end.mesh = ImmediateMesh.new()
		end.material_override = cloth
		end.top_level = true
		end.layers = p._near[0].layers
		p.add_child(end)
		end.global_transform = Transform3D.IDENTITY
		_ends.append(end)


func close() -> void:
	for end: Variant in _ends: if is_instance_valid(end): end.queue_free()


## Seconds since the flash, for a shot and its clock.
func when(role: String, t: float) -> float:
	return 0. if role == "vanish" else float(_from[role]) + t


func value(name_: String, t: float) -> float:
	var k: Array = _keys[name_]
	if t <= k[0][0]: return k[0][1]
	if t >= k[-1][0]: return k[-1][1]
	var i := 0
	while t > k[i + 1][0]: i += 1
	var h: float = k[i + 1][0] - k[i][0]
	var s: float = (t - k[i][0]) / h
	var a := _slope(k, i) * h
	var b := _slope(k, i + 1) * h
	var s2 := s * s
	var s3 := s2 * s
	return (2. * s3 - 3. * s2 + 1.) * k[i][1] + (s3 - 2. * s2 + s) * a + (3. * s2 - 2. * s3) * k[i + 1][1] + (s3 - s2) * b


# Flat at every turning point, and nowhere steeper than either side allows.
static func _slope(k: Array, i: int) -> float:
	if i == 0 or i == k.size() - 1: return 0.
	var h0: float = k[i][0] - k[i - 1][0]
	var h1: float = k[i + 1][0] - k[i][0]
	var d0: float = (k[i][1] - k[i - 1][1]) / h0
	var d1: float = (k[i + 1][1] - k[i][1]) / h1
	if d0 * d1 <= 0.: return 0.
	var w0 := 2. * h1 + h0
	var w1 := h1 + 2. * h0
	return (w0 + w1) / (w0 / d0 + w1 / d1)


func point(name_: String, t: float) -> Vector3:
	return Vector3(value(name_ + "x", t), value(name_ + "y", t), value(name_ + "z", t))


## Where his hip is, from the ground under his seat.
func seat(role: String, t: float) -> Vector3:
	if role == "vanish": return Vector3(0, hip.y, 0)
	if t < LANDS: return Vector3(0, hip.y + LIFT - (hip.y + LIFT - .135) * pow(maxf(0., t - HELD) / FALLS, 2.), value("z", t))
	return Vector3(0, value("y", t), value("z", t))


func _turn(t: float) -> Basis:
	return Basis(Vector3.BACK, -deg_to_rad(value("side", t))) * Basis(Vector3.RIGHT, -deg_to_rad(value("back", t)))


## All of him as one: how the figure is turned and where it is.
func body(role: String, t: float) -> Transform3D:
	var at := Vector3(hip.x, 0, hip.z) + seat(role, t)
	return _frame * Transform3D(_turn(t), at) * Transform3D(Basis.IDENTITY, -hip) * _frame.affine_inverse() * _base


## `air` is the breath he takes, and the jolt of a cough (speech.gd). In between he pants.
func pose(role: String, t: float, person: Node3D, air := Vector2.ZERO) -> Dictionary:
	var pant := sin(t * 7.4) * smoothstep(LANDS + .5, LANDS + 1., t) * (1. - value("shut", t)) if role != "vanish" else 0.
	var ground := Vector3(hip.x, 0, hip.z)
	var down := Vector3(0, LIFT, 0) if role == "vanish" else Vector3.ZERO
	var out := {"w": 1., "ahead": person.global_rotation.y, "hip": _frame * (ground + seat(role, t)), "lean": value("lean", t) + .014 * pant - .10 * air.x + .20 * air.y, "turn": 0., "twist": 0., "fist": .1, "tilt": 0., "nod": value("nod", t) - .010 * pant - .12 * air.x + .26 * air.y}
	for limb: String in ["L", "R", "lf", "rf"]:
		var at := point(limb, t) - down
		at.y = maxf(at.y, .085 if limb in ["lf", "rf"] else .045)
		out[limb] = _frame * (ground + at)
	var back := _turn(t).inverse()
	for pole: String in ["le", "re", "lk", "rk"]: out[pole] = back * point(pole, t)
	return out


## The hands, on whatever they are at. `up` is the hand he looks at.
func hands(p: Node3D, role: String, t: float, memo: Dictionary) -> void:
	# The arms are laid from shoulders that hang as they were modelled.
	for side: String in ["L", "R"]: p._bones.set_bone_pose_rotation(p._bones.find_bone(side + " Clavicle"), Quaternion.IDENTITY)
	var up := 1. - smoothstep(HELD, HELD + .16, t)
	var x := _frame.basis
	Hands.ease(p, "L", .15)
	var flat := value("ward", t)
	var loose := lerpf(.3, .08, flat)
	Hands.ease(p, "R", loose)
	if up > 0.:
		var shake := Vector3(.0015 * sin(t * 31.), .0018 * sin(t * 37. + 1.), 0) if role == "vanish" else Vector3.ZERO
		var on := _frame * (Vector3(hip.x, 0, hip.z) + seat(role, t) + HAND + shake)
		Hands.lay(p, "L", on, x * HAND_BACK, x * HAND_ALONG, {}, .15, _turn(t).inverse() * HAND_ELBOW, memo, up)
		Hands.lap(p, "R", memo, .70, .088, up)
		return
	if flat > 0.:
		# One hand up against the sand, on the side away from the lens. It gets heavier.
		var head: Transform3D = p._world() * p._bones.get_bone_global_pose(p._id.Head)
		var b := head.basis.orthonormalized()
		var low := value("sinks", t)
		var on := head * Vector3(-.10 - .05 * low, .20 - .12 * low, .19 + .05 * low)
		Hands.lay(p, "R", on, b * Vector3(.10, -.62, -.78), b * Vector3(.72, .66, -.10), {}, loose, _turn(t).inverse() * Vector3(-.75, -.45, .35), memo, flat)
