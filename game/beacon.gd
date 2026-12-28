extends Node3D
## The bright spot where the mission goes on: a shaft of light to be seen over
## the roofs, and a ring on the ground as wide as one may stand from it. Gold
## until he is in it, then green. What is done there says the screen.

const HIGH := 16.0
const GOLD := Color(1.0, 0.70, 0.18)
const GREEN := Color(0.35, 1.0, 0.62)

var game: Node3D
## What guide.gd says there is to do, and whether he is where it can be done.
var goal := {}
var inside := false
var _shaft := MeshInstance3D.new()
var _ring := MeshInstance3D.new()
var _light := ShaderMaterial.new()
var _paint := ShaderMaterial.new()
var _clock := 0.0
var _ground := Vector3.INF
var _asked := Vector3.INF
var _width := -1.0
var _colour := Color.TRANSPARENT
var _strength := -1.0


func setup(of: Node3D) -> void:
	game = of
	var tube := CylinderMesh.new()
	tube.top_radius = 1.0
	tube.bottom_radius = 1.0
	tube.height = HIGH
	tube.cap_top = false
	tube.cap_bottom = false
	tube.radial_segments = 32
	_shaft.mesh = tube
	_light.shader = load("res://game/beacon.gdshader")
	_shaft.material_override = _light
	var flat := QuadMesh.new()
	flat.size = Vector2(2, 2)
	flat.orientation = PlaneMesh.FACE_Y
	_ring.mesh = flat
	_ring.position.y = 0.07
	_paint.shader = load("res://game/beacon_ring.gdshader")
	_paint.render_priority = 1
	_ring.material_override = _paint
	for m: MeshInstance3D in [_shaft, _ring]:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		add_child(m)
	top_level = true


func tick(dt: float) -> void:
	_clock -= dt
	if _clock <= 0.0:
		_clock = 0.25
		goal = game.guide.goal()
	var who: Variant = goal.get("who")
	if who != null and is_instance_valid(who): goal.at = who.global_position
	var shown: bool = not game.yard.live() and not goal.is_empty() and not goal.kind in ["shoot", "deal", "look"] and game.settings.of("beacon") and not game.player.gone and game.page in ["", "pause"]
	visible = shown
	inside = false
	if goal.is_empty(): return
	var off: Vector3 = goal.at - game.player.global_position
	inside = Vector2(off.x, off.z).length() <= maxf(float(goal.radius), 1.2) and absf(off.y) < 3.2
	if inside and game.missions.step_of("warm_room").get("id","") == "rise" and goal.get("kind","") == "talk":
		hide()
	if not visible: return
	# On the floor under it, not on the table where the paper lies.
	if _asked.distance_to(goal.at) > 0.3:
		_asked = goal.at
		var hit: Dictionary = game.ray(goal.at + Vector3(0, 0.5, 0), goal.at - Vector3(0, 2.5, 0), 1)
		_ground = hit.position if hit else goal.at
		global_position = _ground
	var away: float = game.view.global_position.distance_to(_ground)
	var wide := clampf(float(goal.radius), 0.7, 9.0)
	if goal.kind in ["use", "go", "chest", "board", "shelter"]: wide = minf(wide, 2.2)
	if who != null: wide = 0.8
	if wide != _width:
		_width = wide
		_ring.scale = Vector3(wide, 1, wide)
		_paint.set_shader_parameter("metres", wide)
	_ring.visible = away < 90.0
	# Thicker the farther off, or it would be a hair.
	var thick := clampf(0.42 + away * 0.012, 0.42, 3.4)
	_shaft.scale = Vector3(thick, 1.0 + away * 0.012, thick)
	_shaft.position.y = HIGH * 0.5 * _shaft.scale.y
	var c := GREEN if inside else GOLD
	if c != _colour:
		_colour = c
		_light.set_shader_parameter("hue", c)
		_paint.set_shader_parameter("hue", c)
	# He stands in it: the ring is enough, and the shaft would blind.
	var strength := clampf((away - 1.5) / 4.0, 0.0, 1.0) * (0.25 if inside else 1.0)
	if _strength != strength:
		_strength = strength
		_light.set_shader_parameter("strong", strength)
