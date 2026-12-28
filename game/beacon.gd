extends Node3D
## The bright spot where the mission goes on: a shaft of light to be seen over
## the roofs, and a ring on the ground as wide as one may stand from it. Gold
## until he is in it, then green. What is done there says the screen. If it is on
## another floor, chevrons run up or down the shaft and the ring has a hue of its own.

const HIGH := 16.0
const GOLD := Color(1.0, 0.70, 0.18)
const GREEN := Color(0.35, 1.0, 0.62)
const ABOVE := Color(0.42, 0.80, 1.0)
const BELOW := Color(0.80, 0.56, 1.0)
## From so many metres on it counts as over him or under him.
const FLOOR := 2.5
const _HIDE_KINDS := {"shoot": true, "deal": true, "look": true}
const _NARROW_KINDS := {"use": true, "go": true, "chest": true, "board": true, "shelter": true}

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
var _chevrons: Array[MeshInstance3D] = []
var _arrow := StandardMaterial3D.new()
var _drift := 0.0
var _last_away := -1.0
var _ring_on := true
var _chevrons_on := false
var _chevron_way := 0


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
	_build_chevrons()
	top_level = true


## 1 if a place is over him, -1 if it is under him, 0 on his own level.
static func storey(up: float) -> int:
	return 0 if absf(up) <= FLOOR else (1 if up > 0.0 else -1)


## Three broad angles that point up, always turned to the eye.
func _build_chevrons() -> void:
	var paint := _arrow
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.disable_fog = true
	paint.disable_receive_shadows = true
	paint.render_priority = 2
	# A dark one behind the light one, so that it reads on sky and on wall.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer: Array in [[Color("0e161c"), 0.09, -0.01], [Color.WHITE, 0.0, 0.01]]:
		var g: float = layer[1]
		var tip := Vector3(0, 0.42 + g * 1.3, layer[2])
		var notch := Vector3(0, 0.08 - g * 1.3, layer[2])
		for x: float in [-1.0, 1.0]:
			var high := Vector3(x * (0.62 + g), -0.06 + g * 0.5, layer[2])
			var low := Vector3(x * (0.62 + g), -0.40 - g * 1.2, layer[2])
			for v: Vector3 in [tip, high, low, tip, low, notch]:
				st.set_color(layer[0])
				st.add_vertex(v)
	var mesh := st.commit()
	mesh.surface_set_material(0, paint)
	for i in 3:
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		m.visible = false
		add_child(m)
		_chevrons.append(m)


## They run along the shaft at about the height of his eyes, the way he has to go.
func _run_chevrons(dt: float, way: int, away: float) -> void:
	var show := way != 0 and away < 140.0
	if show != _chevrons_on:
		_chevrons_on = show
		for m: MeshInstance3D in _chevrons: m.visible = show
	if not show: return
	_drift = fposmod(_drift + dt * 0.55, 1.0)
	if way != _chevron_way:
		_chevron_way = way
		_arrow.albedo_color = ABOVE if way > 0 else BELOW
	var big := clampf(0.75 + away * 0.028, 0.9, 3.2)
	var step := big * 1.25
	var eye: Vector3 = game.view.global_position
	var foot := clampf(eye.y - _ground.y - step * (1.0 if way > 0 else 2.6), 0.9, HIGH * 0.55)
	var rot := Basis(Vector3.UP, atan2(eye.x - _ground.x, eye.z - _ground.z))
	var n := _chevrons.size()
	var inv_n := 1.0 / float(n)
	for i in n:
		var k := (i + _drift) * inv_n
		if way < 0: k = 1.0 - k
		# They grow out of nothing at one end and go at the other.
		var full := big * clampf(minf(k, 1.0 - k) * 6.0, 0.05, 1.0)
		var ch := _chevrons[i]
		ch.position = Vector3(0.0, foot + k * step * 3.0, 0.0)
		ch.basis = rot * Basis.from_scale(Vector3(full, full * way, full))


func tick(dt: float) -> void:
	_clock -= dt
	if _clock <= 0.0:
		_clock = 0.25
		goal = game.guide.goal()
	var who: Variant = goal.get("who")
	if who != null and is_instance_valid(who): goal.at = who.global_position
	var pg: String = game.page
	var shown: bool = not game.yard.live() and not goal.is_empty() and not _HIDE_KINDS.has(goal.kind) and game.settings.of("beacon") and not game.player.gone and (pg == "" or pg == "pause")
	if visible != shown: visible = shown
	inside = false
	if goal.is_empty(): return
	var off: Vector3 = goal.at - game.player.global_position
	var rad := maxf(float(goal.radius), 1.2)
	inside = (off.x * off.x + off.z * off.z) <= rad * rad and absf(off.y) < 3.2
	if inside and goal.get("kind", "") == "talk" and game.missions.step_of("warm_room").get("id", "") == "rise":
		if visible: hide()
	if not visible: return
	# On the floor under it, not on the table where the paper lies.
	if _asked == Vector3.INF or _asked.distance_squared_to(goal.at) > 0.09:
		_asked = goal.at
		var hit: Dictionary = game.ray(goal.at + Vector3(0, 0.5, 0), goal.at - Vector3(0, 2.5, 0), 1)
		_ground = hit.position if hit else goal.at
		global_position = _ground
	var away: float = game.view.global_position.distance_to(_ground)
	var wide := clampf(float(goal.radius), 0.7, 9.0)
	if _NARROW_KINDS.has(goal.kind): wide = minf(wide, 2.2)
	if who != null: wide = 0.8
	if wide != _width:
		_width = wide
		_ring.scale = Vector3(wide, 1.0, wide)
		_paint.set_shader_parameter("metres", wide)
	var ring_on := away < 90.0
	if ring_on != _ring_on:
		_ring_on = ring_on
		_ring.visible = ring_on
	# Thicker the farther off, or it would be a hair.
	if absf(away - _last_away) > 0.02:
		_last_away = away
		var thick := clampf(0.42 + away * 0.012, 0.42, 3.4)
		var sy := 1.0 + away * 0.012
		_shaft.scale = Vector3(thick, sy, thick)
		_shaft.position.y = HIGH * 0.5 * sy
	var way := 0 if inside else storey(off.y)
	_run_chevrons(dt, way, away)
	var c: Color = GREEN if inside else (GOLD if way == 0 else (ABOVE if way > 0 else BELOW))
	if c != _colour:
		_colour = c
		_light.set_shader_parameter("hue", c)
		_paint.set_shader_parameter("hue", c)
	# He stands in it: the ring is enough, and the shaft would blind.
	var strength := clampf((away - 1.5) / 4.0, 0.0, 1.0) * (0.25 if inside else 1.0)
	if absf(_strength - strength) > 0.0005 or (strength == 0.0 and _strength != 0.0) or (strength == 1.0 and _strength != 1.0):
		_strength = strength
		_light.set_shader_parameter("strong", strength)
