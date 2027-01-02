extends "res://game/sets/stage.gd"
## The Emperor is dead, and the palace shuts. The captain never raises a hand:
## what he feels is in the one that holds the spear. Then the two red leaves of
## the gate swing to on the torches of the clans, and the bar comes down.
##
## Metres of the gate: the way through is x -2.3 to 2.3 and z -5.4 to 5.4, its
## leaves hang at z = 1.2, the avenue is at z. They are the gate's own, moved
## here and put back at the end.
const LEAVES := 1.2
const SWING := 1.48
var _door := {}
var _were: Array[Basis] = []
var _bar: MeshInstance3D
var _torches: Node3D
var _flames: Array[MeshInstance3D] = []
var _marching: Array[Node3D] = []
var _dust: CPUParticles3D
var _fell := false
var _shut := 0.0
var _far: OmniLight3D


func _init() -> void:
	room = "Field"
	frost = true


func begin() -> void:
	for d: Dictionary in game.world.doors:
		if d.get("place", "") != "palace_gate" or absf((global_transform.affine_inverse() * (d.at as Vector3)).x) > .5: continue
		_door = d
	for l: Node3D in _door.get("leaves", []): _were.append(l.basis)
	_beam()
	_clans()
	_far = lamp(Vector3(0, 3.0, 30), "ff8a3c", 16.0, 4.5, .8)
	lamp(Vector3(0, 3.55, 3.4), "ffb066", 7.5, 2.3, .25, true)


## An oak beam with iron about it, and the four hooks it falls into.
func _beam() -> void:
	var p := Props.new()
	p.dusty = .3
	p.of = "wood"
	p.box(Vector3(4.30, .25, .15), Vector3.ZERO, "4a3222")
	p.of = "bare"
	for x: float in [-2.05, -1.25, -.42, .42, 1.25, 2.05]:
		p.box(Vector3(.10, .262, .162), Vector3(x, 0, 0), "2c2b2c")
		for y: float in [-.075, .075]: p.oval(Vector3(x, y, -.084), Vector3(.019, .019, .012), "4b4a4a", Vector3.ZERO, 10)
	_bar = p.build(self)
	var h := Props.new()
	h.dusty = .3
	h.of = "bare"
	for x: float in [-1.65, -.80, .80, 1.65]:
		h.box(Vector3(.09, .05, .24), Vector3(x, 1.91, LEAVES - .17), "2c2b2c")
		h.box(Vector3(.09, .26, .045), Vector3(x, 2.005, LEAVES - .285), "2c2b2c")
	h.build(self).visible = false
	_bar.hide()
	_bar.set_meta("hooks", get_child(get_child_count() - 1))
	_dust = CPUParticles3D.new()
	var card := QuadMesh.new()
	card.size = Vector2(.30, .30)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.albedo_color = Color(.62, .46, .34, .10)
	paint.albedo_texture = cinema._film._soft() if cinema._film else null
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	card.material = paint
	_dust.mesh = card
	_dust.emitting = false
	_dust.one_shot = true
	_dust.explosiveness = .95
	_dust.amount = 46
	_dust.lifetime = 2.6
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(2.0, .12, .08)
	_dust.direction = Vector3(0, .2, -1)
	_dust.spread = 50.0
	_dust.gravity = Vector3(0, -.12, 0)
	_dust.initial_velocity_min = .15
	_dust.initial_velocity_max = .7
	_dust.damping_min = .4
	_dust.damping_max = .8
	add_child(_dust)
	_dust.position = Vector3(0, 2.05, LEAVES - .25)


## The soldiers of the clans, as far off as anybody sees them: helmets, spears
## and a torch here and there, in a street that is still dark.
func _clans() -> void:
	_torches = Node3D.new()
	add_child(_torches)
	# Only their outline: shoulders, skirts of the coat, a helmet with its neck guard.
	var man := Props.new()
	for side: float in [-1., 1.]:
		man.oval(Vector3(.215 * side, 1.40, 0), Vector3(.105, .095, .12), "ffffff", Vector3.ZERO, 8)
		man.cone(Vector3(.10 * side, .0, .05 * side), Vector3(.085 * side, .62, 0), .062, "ffffff", 1.25, 7)
		man.cone(Vector3(.27 * side, .98, -.06), Vector3(.235 * side, 1.42, 0), .050, "ffffff", 1.2, 7)
	man.cone(Vector3(0, .50, 0), Vector3(0, 1.05, 0), .215, "ffffff", .78, 10)
	man.cone(Vector3(0, 1.0, 0), Vector3(0, 1.46, 0), .165, "ffffff", 1.28, 10)
	man.cone(Vector3(0, 1.42, 0), Vector3(0, 1.60, 0), .085, "ffffff", .9, 8)
	man.oval(Vector3(0, 1.64, 0), Vector3(.088, .115, .10), "ffffff", Vector3.ZERO, 10)
	man.oval(Vector3(0, 1.70, 0), Vector3(.112, .085, .125), "ffffff", Vector3.ZERO, 10)
	man.disc(Vector3(0, 1.665, 0), .115, .012, "ffffff")
	man.cone(Vector3(0, 1.76, 0), Vector3(0, 1.90, 0), .014, "ffffff", .5, 6)
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color(.020, .018, .026)
	var spear := Props.new()
	spear.of = "wood"
	spear.cone(Vector3(.30, .1, -.1), Vector3(.30, 2.55, -.1), .016, "1d1612", 1., 6)
	spear.of = "bare"
	spear.cone(Vector3(.30, 2.55, -.1), Vector3(.30, 2.82, -.1), .030, "8d8f92", .1, 6)
	var torch := Props.new()
	torch.of = "wood"
	torch.cone(Vector3(-.30, 1.1, -.16), Vector3(-.34, 1.95, -.22), .018, "1d1612", 1.3, 6)
	var bodies := man.mesh()
	var spears := spear.mesh()
	var poles := torch.mesh()
	var fire := SphereMesh.new()
	fire.radius = .062
	fire.height = .27
	fire.radial_segments = 10
	fire.rings = 6
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(2.6, 1.25, .42)
	var chance := RandomNumberGenerator.new()
	chance.seed = 7
	for i in 48:
		var n := Node3D.new()
		_torches.add_child(n)
		n.position = Vector3(-3.5 + 1.0 * (i % 8) + chance.randf_range(-.2, .2), 0, 30.0 + 2.1 * int(i / 8.) + chance.randf_range(-.45, .45))
		n.rotation.y = PI
		n.scale = Vector3.ONE * chance.randf_range(.96, 1.05)
		for m: Mesh in [bodies, spears if i % 5 else poles]:
			var piece := MeshInstance3D.new()
			piece.mesh = m
			piece.material_override = dark
			n.add_child(piece)
		if i % 5 == 0:
			var f := MeshInstance3D.new()
			f.mesh = fire
			f.material_override = glow
			f.position = Vector3(-.345, 2.10, -.23)
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(f)
			_flames.append(f)
		n.set_meta("step", chance.randf() * TAU)
		n.set_meta("from", n.position)
		_marching.append(n)


func thing(name_: String) -> Vector3:
	match name_:
		"avenue": return at(0, 1.9, 29)
		"bar": return at(0, 2.05, LEAVES)
		"palace": return at(-.3, 1.6, -12)
		"grip": return person("cao")._world() * person("cao")._hand("R").origin
	return global_position


func on_cut() -> void:
	_fell = false
	_bar.hide()
	(_bar.get_meta("hooks") as Node3D).hide()
	# Inside, nobody carries a spear to a gate that has to be pushed.
	for tag: String in ["g", "h"]: person(tag).hold("" if beat == "drums" else "spear")


func _leaves(shut: float) -> void:
	var leaves: Array = _door.get("leaves", [])
	for i in leaves.size():
		var side := -1. if i == 0 else 1.
		leaves[i].basis = (_door.rest[i] as Basis) * Basis(Vector3.UP, -side * SWING * (1. - shut))


func tick(_dt: float) -> void:
	for n: Node3D in _marching:
		var s: float = n.get_meta("step")
		n.position = (n.get_meta("from") as Vector3) + Vector3(.03 * sin(age * 3.4 + s), .035 * absf(sin(age * 3.4 + s)), -minf(age * .42, 9.0))
		n.rotation.z = .018 * sin(age * 3.4 + s)
	for i in _flames.size():
		_flames[i].scale = Vector3(1. + .18 * sin(age * 9. + i), 1. + .28 * sin(age * 12.3 + i * 2.1), 1.)
		_flames[i].rotation.z = .22 * sin(age * 5.1 + i)
	_far.position.z = 30. - minf(age * .42, 9.0)
	if beat == "drums":
		_shut = smoothstep(0., 1., clampf((t + .55) / 3.5, 0., 1.))
		var drop := clampf((t - 3.55) / .36, 0., 1.)
		_bar.visible = t > 3.3
		(_bar.get_meta("hooks") as Node3D).visible = true
		_bar.position = Vector3(0, lerpf(2.95, 2.06, drop * drop) + .018 * exp(-9. * maxf(t - 3.91, 0.)) * absf(sin(28. * maxf(t - 3.91, 0.))), LEAVES - .19)
		_bar.rotation.z = .10 * (1. - drop)
		if drop >= 1. and not _fell:
			_fell = true
			_dust.restart()
			_dust.emitting = true
	else: _shut = 0.0
	_leaves(_shut)


func act(tag: String, p: Node3D, _dt: float) -> void:
	if beat != "drums" or not tag in ["g", "h"]: return
	# Their weight on the boards.
	var b := p.global_basis.orthonormalized()
	var leaves: Array = _door.get("leaves", [])
	var lean := .34 * (1. - smoothstep(2.7, 3.3, t))
	for n: String in ["Spine", "Spine1"]:
		var id: int = p._id[n]
		p._bones.set_bone_pose_rotation(id, p._bones.get_bone_pose_rotation(id) * Quaternion(Vector3.RIGHT, lean * .5))
	if t > 3.2:
		for s: String in ["L", "R"]: Hands.ease(p, s)
		return
	for s: String in ["L", "R"]:
		var side := -1. if s == "L" else 1.
		var on := p.global_position + b * Vector3(.17 * side, 1.28 + .05 * side, -.50)
		contact[tag + s] = Hands.lay(p, s, on, b.z, b * Vector3(-.15 * side, 1, 0), Hands.flat(on - b.z * .009, b.z), .35, Vector3(-side * .6, -.7, -.2), memo(tag))


func end() -> void:
	var leaves: Array = _door.get("leaves", [])
	for i in _were.size(): if is_instance_valid(leaves[i]): leaves[i].basis = _were[i]
