extends "res://game/sets/stage.gd"
## The duel ground at sunrise. Wu has waited with both hands on his sword and the
## sun behind him; the other comes with nothing. Before he gives his word he
## drives the sword into the ground and leaves it there: he will have no more than
## the man before him has. What is left of them at the end is the sword, upright.
## Metres of the old fort: the sun comes at [.77, .64] through the corner where the
## wall is gone, and lies in one strip across the yard. They stand in that strip.
const WU := Vector3(1.1, 0, 7.2)
## From Wu to Eli.
const WAY := Vector3(-.766, 0, -.643)
var _sword: MeshInstance3D
var _dust: CPUParticles3D
var _mound: MeshInstance3D
## Where it stands, and how deep.
var _spot := Vector3.ZERO
var _sink := .0
## A general's sword, longer than the soldiers': his hands reach the end of it standing.
const LONG := 1.08
var _wears := ""


func _init() -> void:
	room = "Field"
	bed = "desert"
	bed_db = -25.0


func begin() -> void:
	var wu := person("wu")
	_wears = wu._prop
	# The scabbard at his side is empty.
	wu.hold("sword")
	wu._shed = true
	_sword = wu._thing("sword")
	# Bright, so that it is seen before his dark skirts.
	wu.Stock.tint(_sword, "dye_metal", wu.Stock.linear(Color("cfd2d4")))
	wu.Stock.tint(_sword, "dye_trim", wu.Stock.linear(Color("b08a44")))
	add_child(_sword)
	_spot = at(WU.x, 0, WU.z) + global_basis * WAY * .28
	_spot.y = _floor(_spot)
	var p := Props.new()
	p.of = "soil"
	for i in 16: p.oval(Vector3(.045 * cos(i * 2.4) * (.5 + .5 * sin(i * 1.3) ** 2), -.004, .045 * sin(i * 2.4)), Vector3(.022, .013, .02) * (.7 + .5 * absf(sin(i * 3.1))), ["a98258", "b58d60", "99744c"][i % 3], Vector3(0, i, 0), 8)
	_mound = p.build(self)
	_mound.global_position = _spot
	_mound.hide()
	_dust = CPUParticles3D.new()
	var card := QuadMesh.new()
	card.size = Vector2(.16, .16)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.albedo_color = Color(.86, .64, .42, .20)
	paint.albedo_texture = cinema._film._soft() if cinema._film else null
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	card.material = paint
	_dust.mesh = card
	_dust.amount = 30
	_dust.lifetime = 1.3
	_dust.one_shot = true
	_dust.explosiveness = .93
	_dust.direction = Vector3.UP
	_dust.spread = 62.0
	_dust.gravity = Vector3(.25, -.35, 0)
	_dust.initial_velocity_min = .15
	_dust.initial_velocity_max = .65
	_dust.damping_min = .6
	_dust.damping_max = 1.1
	_dust.scale_amount_min = .5
	_dust.scale_amount_max = 1.7
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	_dust.color_ramp = fade
	_dust.emitting = false
	add_child(_dust)
	_dust.global_position = _spot + Vector3.UP * .02


func _floor(p: Vector3) -> float:
	var hit: Dictionary = game.ray(p + Vector3.UP * 1.5, p - Vector3.UP * 3.0, 1)
	return hit.position.y if hit else global_position.y


func thing(name_: String) -> Vector3:
	match name_:
		"sword": return _spot + Vector3.UP * .78 * LONG
		"point": return _spot
		"hands":
			var me := person("me")
			return me.global_position + me.global_basis.orthonormalized() * Vector3(0, 1.02, -.34)
	return global_position


func on_cut() -> void:
	# It is not the sword he fights with now: no other one is drawn.
	if beat == "bow": person("wu").hold("")
	_mound.visible = beat in ["weigh", "terms", "agreed", "bow"]
	_sink = .02 if beat in ["wait", "walk", "ghost", "hands"] else .17


func tick(_dt: float) -> void:
	if beat == "weigh":
		# Up by a hand, and down with his weight on it.
		_sink = .02 - .20 * smoothstep(.35, 1.0, t) + .35 * pow(clampf((t - 1.12) / .16, 0., 1.), 2.)
		_mound.visible = t > 1.24
		if t > 1.24 and t < 1.32: _dust.emitting = true
	var b := global_basis * Basis(Vector3.UP, atan2(WAY.x, WAY.z))
	_sword.global_transform = Transform3D(b.orthonormalized() * Basis(Vector3.RIGHT, PI + .025) * Basis.from_scale(Vector3(1, LONG, 1)), _spot + Vector3.UP * (.775 * LONG - _sink))


func act(tag: String, p: Node3D, _dt: float) -> void:
	var b := p.global_basis.orthonormalized()
	var haft := _sword.global_position
	if tag == "wu" and beat in ["wait", "walk", "ghost", "hands", "weigh"]:
		# The right hand about the hilt, the left on the end of it. Then neither.
		var w := 1. - smoothstep(1.9, 2.6, t) if beat == "weigh" else 1.
		var top := haft + Vector3.UP * .172 * LONG
		if w > .99: contact["hilt"] = Hands.grip(p, "R", haft + Vector3.UP * .10, Vector3.UP, .017, Vector3(-.8, -.5, -.1), memo("r"))
		elif w > 0.: Hands.lay(p, "R", haft + Vector3.UP * (.10 + .06 * (1. - w)), b * Vector3(.7, 0, .7), b * Vector3(-.3, .1, -1), {}, .8, Vector3(-.8, -.5, -.1), memo("r"), w)
		if w > 0.: contact["pommel"] = Hands.lay(p, "L", top + Vector3.UP * .012 * (1. - w), Vector3.UP, b * Vector3(.45, 0, -1), Hands.flat(top - Vector3.UP * .012, Vector3.UP), .75, Vector3(.8, -.5, -.1), memo("l"), w)
	elif tag == "me" and beat == "hands":
		# He shows what he has brought.
		var w := smoothstep(when("just") - .35, when("hands") - .1, t) * (1. - smoothstep(when("nine") + .5, when("letters") + .9, t))
		if w <= 0.: return
		for s: String in ["L", "R"]:
			var side := -1. if s == "L" else 1.
			Hands.lay(p, s, p.global_position + b * Vector3(.15 * side, lerpf(.90, 1.03, w), -.33), -Vector3.UP + b * Vector3(.25 * side, 0, .2), b * Vector3(-.10 * side, .12, -1), {}, .5, Vector3(-.45 * side, -.9, -.25), memo("me" + s), w)
			Hands._thumb(p, s, .5 * w)


func end() -> void:
	person("wu").hold(_wears)
