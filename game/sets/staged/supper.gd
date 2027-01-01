extends "res://game/sets/stage.gd"
## The Tians' table, twice: `four_places`, the first supper, and `end_supper`,
## the last scene of the game. The same four stools, the same first picture.
## The first time he pushes the bowl away across the table, and two hands bring
## it back. The last time he holds it out for more; there is one egg, and he
## gets it, as he did the first morning.
##
## Metres of the table: Tang sits at -x with the stove behind him, Lan at x,
## Tian at -z before the bare wall, Zhou at z before the window and the door.
## What a shot can say beside the rest of stage.gd:
##   bowls  {tag: [[second, lift], ...]}   0 on the table, 1 in both hands, 2 at the mouth
##   push   [[second, share]]   how far his bowl is out in the middle of the table
##   lay    {tag: {L, R: "table", "bowl", "lap", "own", "chin"}}   the hands that hold nothing
##   bend   {tag: [[second, radians], ...]}   forward from the hips
const Bowl := preload("res://game/sets/staged/bowl.gd")
const TOP := .757
const S := Bowl.S
const STOOL := {"me": Vector3(-1.048, 0, 0), "lan": Vector3(1.048, 0, 0), "tian": Vector3(0, 0, -.874), "zhou": Vector3(0, 0, .874)}
const PLACE := {"me": Vector3(-.535, TOP, .0), "lan": Vector3(.545, TOP, .02), "tian": Vector3(.05, TOP, -.365), "zhou": Vector3(.02, TOP, .36)}
const OUT := Vector3(-.20, TOP, .20)
const POT := Vector3(.235, TOP, -.05)
const DISH := Vector3(-.13, TOP, -.13)
const REST := {"me": {"L": "table", "R": "lap"}, "lan": {"L": "lap", "R": "table"}, "tian": {"L": "bowl", "R": "table"}, "zhou": {"L": "table", "R": "lap"}}
## The door of the house, as it stands about the table.
const DOOR := Vector3(-.58, .02, 3.23)
var first := true
var _bowls := {}
var _soup := {}
var _egg: MeshInstance3D
var _ladle: MeshInstance3D
var _latch: Node3D
var _glow: OmniLight3D
var _vapour := ShaderMaterial.new()
var _wisp: ShaderMaterial
var _caster := 0
var _hidden: Array = []
var _leaf: Node3D
var _leaf_was := Basis.IDENTITY
var _night: OmniLight3D
var _yard: Node3D


func _init() -> void:
	room = "Room"
	duck = 4.0


func begin() -> void:
	first = cinema.id == "four_places"
	# The two lights on faces throw shadows of people, not of walls: the room is small.
	_caster = cinema._key.shadow_caster_mask
	cinema._key.shadow_caster_mask = 1 << 19
	if DisplayServer.get_name() == "headless":
		_build()
		return
	_clear()
	_door()
	_build()
	_light()


## What lies on the table of the set gives way to what they use here.
func _clear() -> void:
	for n: Node in cinema._set.get_children():
		if n is MeshInstance3D and (n.position == Vector3.ZERO or absf(n.position.y - TOP) < .25 and absf(n.position.x) < .8):
			n.hide()
	for n: Node in cinema._set.get_children():
		if n is Node3D and not n is MeshInstance3D and n.position.is_equal_approx(cinema._set.HOUSE):
			for m: Node in n.get_children():
				if m is MeshInstance3D and m.position != Vector3.ZERO and m.position.z > 1.5:
					if absf(m.position.x - .15) < .7:
						_leaf = m
						_leaf_was = m.basis


func _build() -> void:
	_furniture()
	for tag: String in PLACE:
		var made: Array = Bowl.make(self, {"me": "3d2415", "lan": "4b3a2c", "tian": "2f2a26", "zhou": "5a3b22"}[tag])
		_bowls[tag] = made[0]
		_soup[made[0]] = made[1]
		_steam(made[1], .22, .27, .42)
	# The pot they all eat from, and its ladle.
	var p := Props.new()
	p.dusty = .12
	p.of = "glaze"
	p.lathe([[.0, .0], [.07, .0], [.105, .022], [.128, .065], [.127, .105], [.113, .135], [.118, .148], [.113, .152], [.105, .146], [.106, .13], [.118, .10], [.116, .07], [.0, .06]], Vector3.ZERO, "2b1d14", Basis.IDENTITY, 48)
	p.of = "paper"
	p.lathe([[.116, .101], [.06, .104], [.0, .103]], Vector3.ZERO, "d3cbb6", Basis.IDENTITY, 36)
	for s: float in [-1., 1.]:
		p.of = "glaze"
		for i in 6:
			var a := -1.2 + i * .48
			var b := a + .48
			p.cone(Vector3(s * (.122 + .030 * cos(a)), .118, .030 * sin(a)), Vector3(s * (.122 + .030 * cos(b)), .118, .030 * sin(b)), .008, "2b1d14", 1., 10)
	_steam(p.build(self, POT), .34, .46, .8)
	var l := Props.new()
	l.dusty = .1
	l.of = "wood"
	l.lathe([[.0, .0], [.022, .002], [.036, .014], [.041, .034], [.038, .034], [.032, .016], [.0, .008]], Vector3.ZERO, "7c5230", Basis.IDENTITY, 24)
	l.cone(Vector3(.034, .026, 0), Vector3(.105, .165, 0), .0068, "7c5230", .9, 12)
	l.cone(Vector3(.105, .165, 0), Vector3(.135, .262, 0), .0062, "7c5230", 1.15, 12)
	_ladle = l.build(self, POT + Vector3(.03, .085, .03), Vector3(0, -.5, 0))
	# A plate between them: the buns of the first evening, the one egg of the last.
	var d := Props.new()
	d.dusty = .1
	d.of = "glaze"
	d.lathe([[.0, .0], [.045, .0], [.05, .006], [.078, .016], [.088, .021], [.086, .024], [.07, .018], [.045, .010], [.0, .010]], Vector3.ZERO, "8d9484", Basis.IDENTITY, 40)
	if first:
		d.of = "paper"
		for q: Array in [[Vector3(-.036, .012, .014), .047], [Vector3(.046, .012, -.014), .045]]:
			d.lathe([[.0, .0], [.86, .0], [1.02, .14], [1.05, .34], [.90, .58], [.56, .74], [.22, .80], [.10, .76], [.0, .70]].map(func(r: Array) -> Array: return [r[0] * q[1], r[1] * q[1]]), q[0], "c3ab82", Basis.IDENTITY, 30)
			# Pinched shut by hand: the folds run together at the top.
			for i in 13:
				var a: float = TAU * i / 13. + float(q[1]) * 40.
				var out := Vector3(cos(a + .35), 0, sin(a + .35))
				var top := Vector3(cos(a), 0, sin(a))
				d.cone(q[0] + out * q[1] * .74 + Vector3.UP * q[1] * .655, q[0] + top * q[1] * .13 + Vector3.UP * q[1] * .785, .0038, "b99f75", .55, 7)
	d.build(self, DISH)
	if not first:
		var e := Props.new()
		e.dusty = .0
		e.of = "paper"
		var side := []
		for i in 15:
			var a := PI * i / 14.
			side.append([.0212 * sin(a) * (1. + .10 * cos(a)), -.0275 * cos(a)])
		e.lathe(side, Vector3.ZERO, "f1e9db", Basis(Vector3.BACK, PI * .5), 28)
		_egg = e.build(self)
	# Chopsticks where nobody uses them, side by side.
	for tag: String in PLACE:
		var c := Props.new()
		c.of = "wood"
		c.dusty = .1
		for i in 2: c.cone(Vector3(.0, .004, i * .011 + .002 * i), Vector3(.215, .004, i * .012 - .002 * i), .0032, "5b3a20", .7, 8)
		var out: Vector3 = (STOOL[tag] as Vector3).normalized()
		var left := out.cross(Vector3.UP)
		c.build(self, PLACE[tag] + left * .135 * (-1. if tag in ["me", "tian"] else 1.) + out * .10, Vector3(0, atan2(out.z, -out.x) + .12, 0))
	# The lamp: oil in a small dish on a turned foot.
	var o := Props.new()
	o.dusty = .15
	o.of = "glaze"
	o.lathe([[.0, .0], [.046, .0], [.048, .008], [.018, .020], [.013, .06], [.016, .105], [.040, .118], [.047, .130], [.044, .131], [.030, .122], [.0, .120]], Vector3.ZERO, "6b4a2a", Basis.IDENTITY, 32)
	o.of = "web"
	o.cone(Vector3(.018, .124, 0), Vector3(.034, .140, 0), .0028, "20160f", 1., 8)
	o.build(self, _flame_at() - Vector3.UP * .155 - Vector3(.034, 0, 0))


func _flame_at() -> Vector3:
	return Vector3(.075, TOP + .155, .195) if first else Vector3(.02, TOP + .155, .14)


func _steam(on: Node3D, wide: float, high: float, thick: float) -> MeshInstance3D:
	var card := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(wide, high)
	card.mesh = quad
	if thick > .5:
		_vapour.shader = preload("res://game/sets/steam.gdshader")
		_vapour.set_shader_parameter("thick", thick)
		card.material_override = _vapour
	else:
		if _wisp == null:
			_wisp = ShaderMaterial.new()
			_wisp.shader = preload("res://game/sets/steam.gdshader")
			_wisp.set_shader_parameter("thick", thick)
		card.material_override = _wisp
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	card.position.y = .09 + high * .5
	on.add_child(card)
	return card


## The table and the stools again, in wood that has been scrubbed for thirty years.
func _furniture() -> void:
	var p := Props.new()
	p.dusty = .22
	p.of = "wood"
	for i in range(-3, 4):
		p.box(Vector3(1.55, .046, .1665), Vector3(.004 * (i % 2), TOP - .023 - .0012 * (i % 2), .1685 * i), ["7a5334", "84593a", "6f4a2d"][(i + 3) % 3])
	for x: float in [-.645, .645]:
		p.box(Vector3(.07, .07, 1.08), Vector3(x, TOP - .082, 0), "573a22")
		for z: float in [-.49, .49]: p.box(Vector3(.072, .71, .072), Vector3(x, .355, z), "5d3e26")
	for z: float in [-.49, .49]: p.box(Vector3(1.30, .088, .034), Vector3(0, TOP - .092, z), "613d25")
	for tag: String in STOOL:
		var on: Vector3 = STOOL[tag]
		p.lathe([[.0, .405], [.196, .405], [.205, .415], [.206, .438], [.196, .450], [.0, .447]], on, "6f4a2d", Basis.IDENTITY, 36)
		for i in 3:
			var off := Vector3(.150, 0, 0).rotated(Vector3.UP, i * TAU / 3. + .4)
			p.cone(on + off * 1.25, on + off * .8 + Vector3.UP * .41, .021, "53341e", .85, 12)
	p.build(self)


## The yard in the crack of the door, and the iron catch, up.
func _door() -> void:
	_yard = Node3D.new()
	add_child(_yard)
	var sky := MeshInstance3D.new()
	var card := QuadMesh.new()
	card.size = Vector2(2.4, 2.6)
	sky.mesh = card
	var blue := StandardMaterial3D.new()
	blue.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	blue.albedo_color = Color(.20, .31, .56)
	sky.material_override = blue
	sky.position = Vector3(.2, 1.1, 4.3)
	sky.rotation.y = PI
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_yard.add_child(sky)
	lamp(Vector3(.62, 1.5, 3.75), "7fa8ff", 2.4, 2.2)
	if _leaf == null: return
	var c := Props.new()
	c.dusty = .3
	c.of = "bare"
	c.box(Vector3(.085, .15, .008), Vector3(.985, 1.08, -.034), "332f2c")
	for y: float in [1.02, 1.14]: c.oval(Vector3(.985, y, -.040), Vector3(.008, .008, .005), "57504a", Vector3.ZERO, 8)
	# The tongue of it stands up, off its hook.
	c.bar(Vector3(.965, 1.075, -.046), Vector3(1.035, 1.215, -.046), .020, .008, "4a443e")
	c.oval(Vector3(.965, 1.075, -.050), Vector3(.014, .014, .008), "5d564e", Vector3.ZERO, 10)
	c.build(_leaf)


func _light() -> void:
	var set_: Node3D = cinema._set
	set_._flame.global_position = at(_flame_at().x, _flame_at().y, _flame_at().z)
	set_._flame.show()
	set_._wick.position = _flame_at() + Vector3.UP * .11
	set_._wick.omni_range = 5.6
	# It falls off more gently than a flame does: what is close to it would burn out.
	set_._wick.omni_attenuation = .72
	var env: Environment = set_.environment
	var fills: Array = set_.get_children().filter(func(n: Node) -> bool: return n is OmniLight3D and n != set_._wick)
	if first:
		# He is a guest: what there is of light is on the table, and the evening is in the room.
		env.ambient_light_color = Color("5f6c86")
		env.ambient_light_energy = .20
		for f: OmniLight3D in fills: f.light_energy *= .45
		_night = lamp(Vector3(.95, 1.75, 2.35), "7fa6e6", 3.6, 1.15)
		_glow = lamp(Vector3(-2.05, .55, -.55), "ff7a30", 2.6, 1.0, 1.0)
	else:
		# The same room when it is home: the fire is up, and a second lamp stands by the stove.
		env.ambient_light_color = Color("9a7252")
		env.ambient_light_energy = .30
		for f: OmniLight3D in fills: f.light_energy *= .8
		_glow = lamp(Vector3(-2.05, .62, -.45), "ff8238", 4.2, 2.6, 1.0)
		lamp(Vector3(1.9, 1.7, -1.1), "ffb066", 3.2, .9, .4)
		_night = lamp(Vector3(-.58, 1.4, 2.5), "6f97e0", 2.0, .5)


func thing(name_: String) -> Vector3:
	match name_:
		"pot": return to_global(POT + Vector3.UP * .1)
		"dish": return to_global(DISH + Vector3.UP * .03)
		"egg": return _egg.global_position if _egg else global_position
		"ladle": return _ladle.global_position
		"lamp": return to_global(_flame_at())
		"table": return to_global(Vector3(0, TOP, 0))
		"door": return to_global(DOOR + Vector3(0, 1.12, 0))
		"latch": return to_global(DOOR + Vector3(.95, 1.10, -.12))
	if _bowls.has(name_): return _bowls[name_].global_position + Vector3.UP * .06
	return global_position


func gaze(tag: String) -> Variant:
	# Who has a bowl at his mouth looks into it.
	if _lift(tag) > 1.4: return _bowls[tag].global_position
	return INF


# ------------------------------------------------------------- over the time

## A value between the rows [[second, value], ...], with half a second and more to get there.
func _along(rows: Variant, without := 0.0) -> float:
	if not rows is Array or rows.is_empty(): return without
	var v := float(rows[0][1])
	for i in range(1, rows.size()):
		v = lerpf(v, float(rows[i][1]), smoothstep(0., 1., (t - float(rows[i][0])) / (float(rows[i][2]) if rows[i].size() > 2 else .8)))
	return v


func _lift(tag: String) -> float:
	return _along(shot.get("bowls", {}).get(tag))


func _push() -> float:
	return _along(shot.get("push"))


func tick(_dt: float) -> void:
	_vapour.set_shader_parameter("clock", age)
	if _wisp: _wisp.set_shader_parameter("clock", age + 3.)
	if DisplayServer.get_name() == "headless": return
	var set_: Node3D = cinema._set
	set_._wick.light_energy *= .74 if first else .82
	set_._flame.scale = Vector3(.52, .50 + .07 * sin(age * 12.5), .52)
	if _leaf:
		var open := 1. if not first and beat in ["latch", "table"] else 0.
		_leaf.basis = _leaf_was * Basis(Vector3.UP, .115 * open)
		_yard.visible = open > 0.


## Where a bowl stands while nobody has it.
func _stands(tag: String) -> Vector3:
	return (PLACE[tag] as Vector3).lerp(OUT, _push()) if tag == "me" else PLACE[tag]


func act(tag: String, p: Node3D, _dt: float) -> void:
	var b := p.global_basis.orthonormalized()
	var bend := _along(shot.get("bend", {}).get(tag))
	if absf(bend) > .002:
		for n: String in ["Spine", "Spine1"]:
			var id: int = p._id[n]
			p._bones.set_bone_pose_rotation(id, p._bones.get_bone_pose_rotation(id) * Quaternion(Vector3.RIGHT, bend * .5))
		var neck: int = p._id.Head
		p._bones.set_bone_pose_rotation(neck, p._bones.get_bone_pose_rotation(neck) * Quaternion(Vector3.RIGHT, -bend * .72))
	var bowl: Node3D = _bowls[tag]
	var lift := _lift(tag)
	_soup[bowl].visible = lift < 1.6
	_carry(tag, p, b, bowl, lift)
	Hands.sleeves(p)
	if tag in ["zhou", "lan"]: Bowl.turn_back(p, true, .22 if tag == "zhou" else .48)
	if lift > .02:
		for s: String in ["L", "R"]: contact[tag + s] = Bowl.hold(p, s, bowl, memo(tag), smoothstep(0., .22, lift))
		if lift < .22: _idle(tag, p, b, lift)
	else: _idle(tag, p, b, 0.0)
	_work(tag, p, b)


## The bowl on its way from the table to the mouth, in the frame of whoever has it.
func _carry(tag: String, p: Node3D, b: Basis, bowl: Node3D, lift: float) -> void:
	var on := to_global(_stands(tag))
	var axes := Basis(b.z, b.y, -b.x)
	# Her sleeves are wide: she holds it higher, so that they fall back from it.
	var wide := 1. if tag == "lan" else 0.
	var chest: Vector3 = p.global_position + b * Vector3(.0, 0, -.31 + .02 * wide) + Vector3.UP * (p.mouth().y - p.global_position.y - .285 + .075 * wide)
	if tag == "me" and beat == "sit" and not first: chest = to_global(Vector3(-.47, .875, .06))
	var spot := on.lerp(chest, smoothstep(0., 1., lift)) + Vector3.UP * .05 * sin(PI * clampf(lift, 0., 1.))
	if lift > 0.: spot += Vector3(.0015 * sin(age * 1.9), .003 * sin(age * 1.3 + p.get_instance_id() % 7), 0)
	var drink := smoothstep(1., 2., lift)
	if drink > 0.:
		axes = axes * Basis(Vector3.BACK, -.62 * drink)
		var lip: Vector3 = p.mouth() + b * Vector3(0, -.006, -.016)
		spot = spot.lerp(lip - axes * Vector3(.118 * S, .105 * S, 0), drink)
	bowl.global_transform = Transform3D(axes, spot)


## What the hands do that hold nothing.
func _idle(tag: String, p: Node3D, b: Basis, lift: float) -> void:
	var of: Dictionary = (REST[tag] as Dictionary).merged(shot.get("lay", {}).get(tag, {}), true)
	for s: String in ["L", "R"]:
		var side := -1. if s == "L" else 1.
		var z := -side
		var w := 1. - lift / .22
		var elbow := Vector3(z * .62, -.55, -.5)
		match _now(of[s]):
			"lap": Hands.lap(p, s, memo(tag), .62, .098, w)
			"table":
				var on := p.global_position + b * Vector3(side * .215, 0, -.395)
				on.y = to_global(Vector3.UP * TOP).y + .019 + .001 * sin(age * 1.1 + side)
				contact[tag + s] = Hands.lay(p, s, on, Vector3.UP, b * Vector3(-side * .55, .10, -1), Hands.flat(on - Vector3.UP * .019, Vector3.UP), .5, Vector3(z * .8, -.35, -.45), memo(tag), w)
			"bowl":
				# One hand about a bowl that stands on the table, for the warmth.
				var f: Transform3D = _bowls[tag].global_transform.orthonormalized()
				var out := (f.basis * Vector3(.22, -.20, z)).normalized()
				var on := f.origin + Vector3.UP * .056 + f.basis * Vector3(.20, 0, z * .98) * .112 * S
				var thing_ := Bowl.wall(f)
				contact[tag + s] = Hands.lay(p, s, on, out, f.basis * Vector3(-.95, -.02, -z * .10), thing_, .8, Vector3(z * .85, -.45, -.25), memo(tag), w)
			"own":
				# One hand in the other, on the edge of the table.
				var mid := p.global_position + b * Vector3(.0, TOP + .030, -.30)
				if s == "L": contact[tag + s] = Hands.lay(p, s, mid - Vector3.UP * .018, Vector3.UP, b * Vector3(.9, 0, -.45), Hands.flat(mid - Vector3.UP * .03, Vector3.UP), .6, elbow, memo(tag), w)
				else: contact[tag + s] = Hands.lay(p, s, mid + Vector3.UP * .016, Vector3.UP, b * Vector3(-.9, 0, -.45), Hands.rod(mid - Vector3.UP * .012, b * Vector3(.9, 0, -.45), .018), .7, elbow, memo(tag), w)


## What belongs to one shot only: who pushes, who pours, who gives.
func _work(tag: String, p: Node3D, b: Basis) -> void:
	var bowl: Node3D = _bowls.me
	if first:
		if tag == "me" and beat == "sit":
			# The tips of his fingers on the near wall of it, sending it off.
			_against(tag, p, "R", bowl, Vector3(.45, 0, .89), 1. - smoothstep(1.9, 2.5, t))
		elif tag == "zhou" and beat in ["bowl", "grit"]:
			var from := 0.9 if beat == "bowl" else when("rice") - .9
			var till := 99. if beat == "bowl" else when("hot") + .6
			_against(tag, p, "L", bowl, Vector3(-.75, 0, .66), smoothstep(from - .8, from, t) * (1. - smoothstep(till, till + .8, t)))
		return
	# The last evening.
	if tag == "zhou":
		if beat == "sit":
			# Out of the pot and into the bowl he holds out to her.
			var go := smoothstep(.5, 1.7, t)
			var tip := smoothstep(1.7, 2.3, t) * (1. - smoothstep(2.9, 3.4, t))
			var over := to_global(Vector3(-.445, .985, .075))
			var out := to_global(POT + Vector3(-.01, .125, .03))
			var spot := out.lerp(over, go) + Vector3.UP * .07 * sin(PI * go)
			var axes := Basis(Vector3.UP, -1.25) * Basis(Vector3.BACK, .75 * tip)
			_ladle.global_transform = Transform3D(axes, spot)
			var way := (axes * Vector3(.030, .097, 0)).normalized()
			contact["ladle"] = Hands.grip(p, "R", spot + axes * Vector3(.122, .222, 0), way, .0075, Vector3(-.62, -.5, -.3), memo(tag))
		else:
			_ladle.transform = Transform3D(Basis(Vector3.UP, -.5), POT + Vector3(.03, .085, .03))
		if _egg and beat in ["egg", "gave"]: _gives(p)
	if tag == "me" and _egg and not beat in ["egg", "gave"]:
		# On the plate until she takes it, then in his bowl.
		if beat in ["sit", "soup", "hungry", "ask", "thirty", "spoon"]: _egg.transform = Transform3D(Basis(Vector3.UP, .5), DISH + Vector3.UP * .031)
		else:
			var f: Transform3D = _bowls.me.global_transform
			_egg.global_transform = Transform3D(f.basis * Basis(Vector3.UP, .8), f * Vector3(-.018, .079, .012))


## Two fingers and the thumb on the egg, from her side of the table into the bowl he holds out.
func _gives(p: Node3D) -> void:
	if beat == "egg":
		_egg.transform = Transform3D(Basis(Vector3.UP, .5), DISH + Vector3.UP * .031)
		return
	var f: Transform3D = _bowls.me.global_transform
	var home := f * Vector3(-.018, .079, .012)
	var go := smoothstep(.0, 1.1, t)
	var off := smoothstep(1.35, 2.1, t)
	var spot := to_global(Vector3(-.17, TOP + .15, .40)).lerp(home, go) + Vector3.UP * .05 * sin(PI * go)
	_egg.global_transform = Transform3D(f.basis * Basis(Vector3.UP, .8), spot)
	var back := (to_global(STOOL.zhou) - spot).slide(Vector3.UP).normalized()
	var hand := spot + Vector3.UP * (.052 + .10 * off) + back * (.034 + .13 * off)
	var along: Vector3 = (spot - p.head()).slide(Vector3.UP).normalized() + Vector3.DOWN * 1.15
	# From above, the wrist high: the sleeve is not to hang into the soup.
	contact["egg"] = Hands.lay(p, "L", hand, (Vector3.UP * .6 + back * .8).normalized(), along, Hands.rod(spot, along.cross(Vector3.UP), .0215), .75 if off < .2 else .3, Vector3(.7, .25, -.2), memo("zhou"), 1. - .7 * off)


## Fingers flat against the outside of a bowl, from the side `from` in metres of the table.
func _against(tag: String, p: Node3D, s: String, bowl: Node3D, from: Vector3, w: float) -> void:
	if w <= .0: return
	var f: Transform3D = bowl.global_transform.orthonormalized()
	from = global_basis * (from if tag != "me" else Vector3(-from.x, 0, from.z)).normalized()
	var out := (from + Vector3.DOWN * .18).normalized()
	var on := f.origin + Vector3.UP * .056 + from * .114 * S
	var along := Vector3.UP.cross(from) * (1. if s == "R" else -1.) + Vector3.UP * .10
	var thing_ := Bowl.wall(f)
	contact[tag + " on his bowl"] = Hands.lay(p, s, on, out, along, thing_, .8, Vector3(-.62 if s == "R" else .62, -.45, -.4), memo(tag), w)


func end() -> void:
	for tag: String in ["zhou", "lan"]: if _cast.has(tag) and is_instance_valid(_cast[tag].person): Bowl.turn_back(_cast[tag].person, false)
	cinema._key.shadow_caster_mask = _caster
