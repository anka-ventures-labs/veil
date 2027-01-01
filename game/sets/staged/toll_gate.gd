extends "res://game/sets/stage.gd"
## The end of act III, in whichever of its three ways. Sunrise at the toll gate, and
## the army that would have burnt Lingzhou walks home past a breakfast table. Act III
## began with one empty bowl; here they stand emptied on a table, with a coin in each.
## Where the army broke up there is a bowl and no coin; where Roshan is dead it is Eli
## who leaves one. Behind them all, far off over the fort, stands the copper storm.
## Metres of the toll: +z is east, the road home and the sun; the gate is at z = -22.
const Ranks := preload("res://game/sets/staged/act3_ranks.gd")
const Cart := preload("res://game/sets/staged/act3_cart.gd")
const Horse := preload("res://animals/horse.gd")
const Town := preload("res://props/props.gd")
const TABLE := Vector3(-2.75, 0, 3.0)
const TOP := .76
## The bowl that gets its coin while we look, from the middle of the table.
const BOWL := Vector3(.08, TOP, .22)
var _how := ""
var _men: Node3D
var _coin: MeshInstance3D
var _steam: CPUParticles3D
var _cart: Node3D
var _mule: Node3D
## The storm's own paint, so far off that no lightning is seen in it.
var _far: ShaderMaterial


func _init() -> void:
	room = "Field"
	bed = "desert"
	bed_db = -27.0


func begin() -> void:
	_how = String(cinema.id).trim_prefix("end_act_3").trim_prefix("_")
	_lay_table()
	_men = Ranks.new()
	add_child(_men)
	var where := []
	if _how == "":
		for r in 58:
			for side: float in [-.72, .72]:
				var q := at(.35 + side + .07 * sin(r * 2.7 + side), 0, 7.0 - 1.85 * r + .09 * cos(r * 1.9 + side * 4.))
				where.append(_afoot(q, .05 * sin(r * 3.1 + side)))
		_men.muster(game, [["guard", 441, "spear", "idle"], ["guard", 442, "", "idle"], ["guard", 443, "", "idle"]], where, 1, true)
	else:
		# In threes and fours, and nobody in step.
		for g in 7:
			for i in 3 + g % 2:
				where.append(_afoot(at(.5 * sin(g * 2.1) + [-.9, .1, .9, .3][i], 0, 4.0 - 11.5 * g - [0., .8, .2, 1.9][i]), .12 * sin(g + i * 2.)))
		_men.muster(game, [["guard", 441, "", "idle"], ["guard", 442, "", "idle"]], where, 1, true)
	_cart = Cart.new()
	add_child(_cart)
	_cart.load_up()
	_cart.global_position = _floor(at(-6.3, 0, 10.2))
	_cart.global_basis = global_basis * Basis(Vector3.UP, PI + .2)
	_mule = Horse.create("mule", 11)
	add_child(_mule)
	_mule.tack(false)
	_mule.global_position = _floor(_cart.to_global(Vector3(0, 0, -2.45)))
	_mule.global_basis = _cart.global_basis.orthonormalized()
	_storm(false)


func _afoot(q: Vector3, turn: float) -> Transform3D:
	return Transform3D(global_basis * Basis(Vector3.UP, PI + turn), _floor(q))


func _floor(q: Vector3) -> Vector3:
	var hit: Dictionary = game.ray(q + Vector3.UP * 1.6, q - Vector3.UP * 4.0, 1)
	return hit.position if hit else q


func _bowl(p: RefCounted, on: Vector3, k: int) -> void:
	p.of = "wood"
	p.lathe([[.0, .0], [.030, .0], [.032, .008], [.052, .020], [.070, .042], [.077, .062], [.0735, .063], [.066, .043], [.048, .024], [.0, .016]], on, ["6b472a", "74502f", "5f3e25"][k % 3], Basis(Vector3.UP, k * 1.1), 32)


func _penny(p: RefCounted, on: Vector3, tilt: Vector3) -> void:
	# Round, with the square hole they are strung by.
	p.of = "bare"
	p.disc(on, .0085, .0042, "b98a4a", tilt)
	p.disc(on, .0122, .0012, "a3763a", tilt)


func _lay_table() -> void:
	var p := Props.new()
	p.dusty = .4
	p.of = "wood"
	for i in 4: p.box(Vector3(.17, .04, 1.9), Vector3((i - 1.5) * .175, TOP - .02, 0), ["6a5037", "5d4630", "74593d"][i % 3])
	for x: float in [-.24, .24]:
		for z: float in [-.78, .78]: p.cone(Vector3(x * 1.2, 0, z * 1.05), Vector3(x, TOP - .03, z), .028, "4d3a27")
	var coins := Props.new()
	coins.dusty = .1
	var paid := _how == ""
	_bowl(p, BOWL, 0)
	# Those who have eaten: bowls in a row, with what each of them left.
	for i in (11 if paid else 3):
		var on := Vector3(-.14 + .20 * (i % 3) + .012 * sin(i * 3.), TOP, .02 - .19 * floorf(i / 3.) + .02 * cos(i * 2.)) if paid else Vector3([.15, -.10, .12][i], TOP, [.05, -.28, -.62][i])
		_bowl(p, on, i + 1)
		if paid:
			for c in 2 + i % 3: _penny(coins, on + Vector3(.012 * sin(c * 2.2 + i), .021 + .0035 * c, .012 * cos(c * 2.2 + i)), Vector3(.12 * sin(c + i), 0, .12 * cos(c * 2. + i)))
	if paid: for i in 5: _bowl(p, Vector3(.20, TOP + .024 * i, .48), i)
	p.build(self, TABLE)
	if paid: coins.build(self, TABLE)
	var c := Props.new()
	c.dusty = .1
	_penny(c, Vector3.ZERO, Vector3.ZERO)
	_coin = c.build(self)
	_coin.hide()
	var pot := Town.make("casserole")
	add_child(pot)
	pot.position = TABLE + Vector3(-.02, TOP, -.70)
	pot.visible = _how != "alone"
	var ladle := Town.make("ladle")
	add_child(ladle)
	ladle.position = TABLE + Vector3(.22, TOP + .01, -.44)
	_steam = CPUParticles3D.new()
	var card := QuadMesh.new()
	card.size = Vector2(.30, .30)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.albedo_color = Color(1., .90, .76, .10)
	paint.albedo_texture = cinema._film._soft() if cinema._film else null
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	card.material = paint
	_steam.mesh = card
	_steam.amount = 18
	_steam.lifetime = 2.6
	_steam.preprocess = 2.6
	_steam.direction = Vector3.UP
	_steam.spread = 14.0
	_steam.gravity = Vector3(.12, .10, 0)
	_steam.initial_velocity_min = .15
	_steam.initial_velocity_max = .34
	_steam.scale_amount_min = .5
	_steam.scale_amount_max = 1.5
	_steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_steam.emission_sphere_radius = .10
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0., .25, 1.])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)])
	_steam.color_ramp = fade
	add_child(_steam)
	_steam.position = TABLE + Vector3(-.02, TOP + .27, -.70)
	_steam.emitting = _how != "alone"


## The wall of dust stands low over the fort, in the pictures that look west.
func _storm(on: bool) -> void:
	if not cinema._film or not cinema._film._wall: return
	var wall: MeshInstance3D = cinema._film._wall
	wall.visible = on
	# Far off in the morning: paler than the one that came over the road.
	if not _far:
		_far = cinema._film._front.duplicate()
		wall.material_override = _far
	for row: Array in [["near", .0], ["lit", Color("b4794a")], ["deep", Color("54301d")], ["air", Color("bb9070")], ["flash", .0]]: _far.set_shader_parameter(row[0], row[1])
	wall.global_basis = Basis(Vector3.UP, global_basis.get_euler().y).scaled(Vector3(.5, .38, 1.))


func thing(name_: String) -> Vector3:
	match name_:
		"bowl": return at(TABLE.x + BOWL.x, BOWL.y + .03, TABLE.z + BOWL.z)
		"bowls": return at(TABLE.x, TOP + .04, TABLE.z - .12)
		"west": return at(6, 16, -300)
		"gate": return at(0, 2.5, -22)
		"east": return at(-1, 1.5, 60)
		"cart": return _cart.global_position + Vector3.UP
	return global_position


func on_cut() -> void:
	_storm(beat in ["storm", "act_four"] or _how == "alone" and beat == "storm")


func step(dt: float) -> void:
	super(dt)
	# In a picture of the storm itself the wall is there, and not behind his shoulder.
	if beat == "storm": _storm(close_up == "west" or _how == "alone" and close_up == "west")


func tick(dt: float) -> void:
	if _far: _far.set_shader_parameter("clock", age * 1.6)
	_men.march(dt, global_basis * Vector3(0, 0, 1))
	_coin.visible = false
	var giver := _giver()
	if giver == "": return
	var drop := 1.75
	if t < .15: return
	var on := at(TABLE.x + BOWL.x, BOWL.y, TABLE.z + BOWL.z)
	_coin.visible = true
	if t < drop: _coin.global_position = Hands.palm(person(giver), "R") + Vector3.DOWN * .055
	else:
		var gone := t - drop
		var y := maxf(.021, .135 - 4.9 * gone * gone)
		if gone > .155: y = .021 + .012 * absf(sin((gone - .155) * 26.)) * exp(-(gone - .155) * 13.)
		_coin.global_position = on + Vector3.UP * y
		_coin.rotation = Vector3(.5 * exp(-gone * 6.) * sin(gone * 40.), gone * 5. if gone < .5 else 2.5, .5 * exp(-gone * 6.) * cos(gone * 36.))


## Who leaves a coin in the bowl.
func _giver() -> String:
	if _how == "" and beat == "march": return "s0"
	if _how == "alone" and beat == "march": return "me"
	return ""


func act(tag: String, p: Node3D, _dt: float) -> void:
	if tag != _giver(): return
	var w := smoothstep(.0, .5, t + .6) * (1. - smoothstep(2.1, 2.9, t))
	if w <= 0.: return
	var b := p.global_basis.orthonormalized()
	var on := at(TABLE.x + BOWL.x, BOWL.y, TABLE.z + BOWL.z) + Vector3.UP * .17
	Hands.lay(p, "R", on, Vector3.UP, b * Vector3(-.12, -.25, -1), Hands.rod(on - Vector3.UP * .03, b.x, .012), .8 if t < 1.7 else .35, Vector3(-.6, -.6, -.4), memo(tag), w)
