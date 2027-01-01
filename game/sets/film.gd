extends Node3D
## How a scene is photographed: the lens and the print, a key and an edge on
## its people by day, and what hangs in the air. A scene asks for it by its
## `mood` in cutscenes.json: the name of a row of MOODS, or {of: name} with
## whatever else is different. The place, its sun and its hour stay as they are.
##
##   key, rim    colour, strength of the light on faces and behind heads
##   side        -1: the key comes from the left of the picture, 1: from the right
##   haze        volumetric fog where the renderer has it: density, colour, and
##               `shine`, how much of the sun stands in it. Hills, plains and
##               the horizon have an air of their own and take none of this, so it
##               thins as a picture widens (see `_thin`); a shot may set its own
##               share of it with "haze": 0 to 1
##   air         particles: dust, motes, mist, snow, chaff
##   print       numbers for glass.gdshader
##   storm       0 to 1: the wall of dust over the horizon, from `bearing` degrees
const Props := preload("res://game/sets/props.gd")
const Rig := preload("res://people/v25/light.gd")
const Mobile := preload("res://game/mobile.gd")
const MOODS := {
	# Low sun through the smoke of the first stoves.
	"morning": {"key": ["ffe0b8", 1.15], "rim": ["ffc27c", 2.6], "side": -1, "haze": [0.0065, "ffe9cf", 1.3], "air": "motes",
		"print": {"gain": 1.42, "contrast": 1.10, "shade_tint": "eff6ff", "light_tint": "fff3df", "vignette": 0.43, "halation": 0.16}},
	"farewell": {"key": ["ffd9a6", 1.3], "rim": ["ffb566", 3.4], "side": 1, "haze": [0.013, "ffd6a0", 2.2], "air": "chaff",
		"print": {"gain": 1.50, "contrast": 1.11, "shade_tint": "f0f5ff", "light_tint": "fff0d6", "vignette": 0.45, "halation": 0.22}},
	# A sick room at the end of an afternoon.
	"vigil": {"key": ["ffd2a0", 1.5], "rim": ["ffb56e", 2.2], "side": -1, "haze": [0.012, "ffdcae", 2.0], "air": "motes",
		"print": {"gain": 1.9, "contrast": 1.12, "shade_tint": "f4f4fa", "light_tint": "fff0da", "vignette": 0.56, "halation": 0.18}},
	# One window, and a room that would rather not be seen.
	"shadow": {"key": ["ffdfb8", 1.7], "rim": ["a9c4e8", 2.0], "side": 1, "haze": [0.010, "d9d8d8", 0.55], "air": "motes",
		"print": {"gain": 1.35, "contrast": 1.17, "saturation": 0.92, "shade_tint": "e8f0ff", "light_tint": "fff2de", "vignette": 0.68, "halation": 0.14}},
	# Loess and a sun like brass.
	"desert": {"key": ["ffdcae", 1.1], "rim": ["ffc684", 2.8], "side": -1, "haze": [0.006, "f2c78d", 1.8], "air": "dust",
		"print": {"gain": 1.20, "contrast": 1.12, "shade_tint": "f6f4f2", "light_tint": "ffefd2", "vignette": 0.45, "halation": 0.24}},
	# Stone, frost and red lacquer.
	"court": {"key": ["fff0dc", 1.8], "rim": ["d3e3ff", 2.2], "side": -1, "haze": [0.007, "dfe6f0", 1.3], "air": "snow",
		"print": {"gain": 1.30, "contrast": 1.16, "saturation": 0.95, "shade_tint": "e6efff", "light_tint": "fff6e8", "vignette": 0.52, "halation": 0.12}},
	"empty": {"key": ["fff0dc", 0.8], "rim": ["d3e3ff", 1.8], "side": 1, "haze": [0.016, "dbe2ea", 1.2], "air": "mist",
		"print": {"gain": 1.25, "contrast": 1.12, "saturation": 0.8, "shade_tint": "e4eeff", "light_tint": "fbf6ee", "vignette": 0.61, "halation": 0.1}},
	# The water takes the last of the sun.
	"harbour": {"key": ["ffc48a", 1.6], "rim": ["ff9a52", 3.6], "side": -1, "haze": [0.013, "ffb27c", 1.5], "air": "mist",
		"print": {"gain": 1.40, "contrast": 1.12, "saturation": 1.05, "shade_tint": "e9ecff", "light_tint": "ffeacc", "vignette": 0.50, "halation": 0.3}},
	"river": {"key": ["ffe3c4", 1.2], "rim": ["ffd2a0", 2.4], "side": 1, "haze": [0.008, "f0e8dc", 1.1], "air": "mist",
		"print": {"gain": 1.35, "contrast": 1.11, "shade_tint": "e9f2ff", "light_tint": "fff1dc", "vignette": 0.49, "halation": 0.18}},
	"lantern": {"key": ["ffc88e", 1.3], "rim": ["9fb8e8", 1.8], "side": -1, "haze": [0.010, "ffcf9c", 1.2], "air": "motes",
		"print": {"gain": 1.05, "contrast": 1.12, "shade_tint": "ecf0ff", "light_tint": "ffeed4", "vignette": 0.58, "halation": 0.26}},
	"copper": {"key": ["ffb27a", 1.5], "rim": ["ff9550", 3.2], "side": 1, "haze": [0.012, "c98150", 1.8], "air": "dust", "storm": 1.0, "bearing": 0,
		"print": {"gain": 1.50, "contrast": 1.15, "saturation": 0.95, "shade_tint": "fff2e8", "light_tint": "ffe2bf", "vignette": 0.61, "halation": 0.26}},
	"field": {"key": ["ffe2ba", 0.0], "rim": ["ffc582", 0.0], "side": 1, "haze": [0.020, "ffe8cc", 0.75], "air": "mist", "print": {"gain": 1.22, "saturation": 1.02}},
	"hearth": {"key": ["ffd2a0", 0.0], "rim": ["ffb56e", 0.0], "side": -1, "haze": [0.011, "f6e6d2", 1.2], "air": "motes", "print": {"gain": 1.10, "saturation": 0.94, "shade_tint": "f6f5f8", "light_tint": "fff4e6"}},
}
const KEPT := ["volumetric_fog_enabled", "volumetric_fog_density", "volumetric_fog_albedo", "volumetric_fog_emission", "volumetric_fog_emission_energy",
	"volumetric_fog_length", "volumetric_fog_anisotropy", "volumetric_fog_ambient_inject", "volumetric_fog_detail_spread", "volumetric_fog_sky_affect", "volumetric_fog_gi_inject",
	"volumetric_fog_temporal_reprojection_enabled", "ssao_enabled", "ssil_enabled", "ssil_radius", "ssil_intensity", "ssao_light_affect"]

var mood := {}
var material: ShaderMaterial
var _camera: Camera3D
var _screen: MeshInstance3D
var _env: Environment
var _sun: DirectionalLight3D
var _was := {}
var _air: CPUParticles3D
var _front: ShaderMaterial
var _wall: MeshInstance3D
var _clock := 0.0
var _cut := 0
var _air_colour := Color.WHITE
var _cinema
var _reproj := true
## What the shot changes of the two lights (see stage.gd, `light`), and how open the lens is.
var over := {}
var iris := 1.0
var _last_focal := -1.0
var _last_aperture := -1.0
static var _soft_dot: GradientTexture2D


## The pane every graded scene is seen through. It lies before everything that
## is drawn with transparency, so breath, steam and water are laid over it.
static func pane(camera: Camera3D, quality: String) -> MeshInstance3D:
	var made := ShaderMaterial.new()
	made.shader = preload("res://game/sets/glass.gdshader")
	made.render_priority = -121
	made.set_shader_parameter("rays", 5 if Mobile.on() else {"Low": 10, "Medium": 14}.get(quality, 30))
	var card := QuadMesh.new()
	card.size = Vector2(2, 2)
	var glass := MeshInstance3D.new()
	glass.mesh = card
	glass.material_override = made
	glass.ignore_occlusion_culling = true
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	glass.extra_cull_margin = 10.0
	glass.position.z = -0.4
	camera.add_child(glass)
	return glass


static func read(wanted: Variant) -> Dictionary:
	if wanted is String: return MOODS[wanted].duplicate(true)
	var out: Dictionary = MOODS[wanted.of].duplicate(true)
	for key: String in wanted:
		if key == "print": out.print.merge(wanted.print, true)
		elif key != "of": out[key] = wanted[key]
	return out


## `lens`: false where another set already looks through a pane of its own.
func setup(cinema, wanted: Variant, lens := true) -> void:
	mood = read(wanted)
	_camera = cinema._camera
	_cinema = cinema
	if DisplayServer.get_name() == "headless": return
	var game: Node3D = cinema.game
	var quality: String = game.settings.values.quality
	if lens:
		_screen = pane(_camera, quality)
		material = _screen.material_override
		grade(material)
		material.set_shader_parameter("grade", 1.0)
	_env = cinema._set.environment if cinema._set else (game.world.daylight.environment if game.world.get("daylight") else null)
	if game.world.get("daylight"): _sun = game.world.daylight.rig.sun
	var forward := RenderingServer.get_current_rendering_method() == "forward_plus" and quality != "Low"
	if _env and forward:
		for key: String in KEPT: _was[key] = _env.get(key)
		_reproj = bool(_env.volumetric_fog_temporal_reprojection_enabled)
		_was.sun = _sun.light_volumetric_fog_energy if _sun else 1.0
		_env.ssao_enabled = true
		_env.ssao_light_affect = 0.12
		_env.ssil_enabled = quality in ["High", "Ultra"]
		_env.ssil_radius = 2.4
		_env.ssil_intensity = 0.7
		_env.volumetric_fog_enabled = true
		_env.volumetric_fog_density = mood.haze[0]
		_env.volumetric_fog_albedo = Color(mood.haze[1])
		_env.volumetric_fog_emission_energy = 0.0
		_env.volumetric_fog_length = float(mood.get("deep", 70.0))
		_env.volumetric_fog_detail_spread = 1.7
		_env.volumetric_fog_anisotropy = 0.66
		_env.volumetric_fog_ambient_inject = 0.45
		_env.volumetric_fog_sky_affect = 0.35
		if _sun and _set_free(cinema): _sun.light_volumetric_fog_energy = mood.haze[2]
	_breath(mood.get("air", ""), quality)
	if float(mood.get("storm", 0.0)) > 0.0: _raise(cinema)


func grade(pane_: ShaderMaterial) -> void:
	for key: String in mood.print:
		var v: Variant = mood.print[key]
		if v is String:
			var c := Color(v)
			v = Vector3(c.r, c.g, c.b) * 1.02
		pane_.set_shader_parameter(key, v)


func _set_free(cinema) -> bool:
	return cinema._set == null


## The two lights the cast alone receives, in the colours of the scene.
func light(key: OmniLight3D, rim: OmniLight3D, look: Vector3, amount: float) -> void:
	var power: float = float(mood.key[1]) * float(over.get("power", 1.0))
	var on := power > 0.0 and amount > 0.0
	key.visible = on
	rim.visible = on
	if not on: return
	var side: float = over.get("side", mood.side)
	var right := _camera.global_basis.x
	var back := right.cross(Vector3.UP).normalized()
	key.light_color = Color(over.get("colour", mood.key[0]))
	rim.light_color = Color(over.get("edge", mood.rim[0]))
	key.global_position = look + Vector3.UP * float(over.get("high", 1.15)) + back * 2.3 + right * 2.9 * side
	rim.global_position = look + Vector3.UP * 1.9 - back * 3.6 - right * 2.0 * side
	key.light_energy = power * amount
	rim.light_energy = float(mood.rim[1]) * float(over.get("rim", 1.0)) * 0.6 * amount


## A hard cut starts a new picture: nothing of the fog of the last is kept.
func cut() -> void:
	_cut = 2
	if _air and is_instance_valid(_air): _air.restart()
	if not _was.has("volumetric_fog_enabled") or not _cinema.book.has(_cinema.id): return
	var shots: Array = _cinema.book[_cinema.id].shots
	if _cinema._shot < 0 or _cinema._shot >= shots.size(): return
	var share := _thin(shots[_cinema._shot])
	_env.volumetric_fog_density = float(mood.haze[0]) * share
	if _sun and _set_free(_cinema): _sun.light_volumetric_fog_energy = lerpf(float(_was.sun), mood.haze[2], share)


## How much of the haze stands in a shot. It is a thing of rooms and streets: a
## camera that looks tens of metres off, or down from a roof, sees the bare
## hills behind whatever stands in it, and houses and trees would be cut out of
## them in gold. One share for the whole shot, by its widest end, so the air
## does not clear while the camera moves.
static func _thin(shot: Dictionary) -> float:
	if shot.has("haze"): return clampf(float(shot.haze), 0.0, 1.0)
	var cam: Dictionary = shot.get("cam", {})
	var wide := 0.0
	for ends: Array in [["from", "look"], ["to", "then"]]:
		var at: Variant = cam.get(ends[0], cam.get("from"))
		if not at is Array or at.size() < 3: continue
		wide = maxf(wide, (float(at[1]) - 2.0) * 2.4)
		var to: Variant = cam.get(ends[1], cam.get("look"))
		if to is Array and to.size() > 2: wide = maxf(wide, Vector3(at[0], at[1], at[2]).distance_to(Vector3(to[0], to[1], to[2])))
	return 1.0 - 0.97 * smoothstep(12.0, 38.0, wide)


func look(point: Vector3, dt: float) -> void:
	_clock += dt
	if _was.has("volumetric_fog_enabled"):
		var want_reproj := _cut <= 0
		if want_reproj != _reproj:
			_reproj = want_reproj
			_env.volumetric_fog_temporal_reprojection_enabled = want_reproj
		if _cut > 0: _cut -= 1
	if _air: _air.global_position = _camera.global_position - _camera.global_basis.z * float(_air.get_meta("ahead"))
	if _wall:
		_wall.global_position = _camera.global_position * Vector3(1, 0, 1) + _wall.global_basis.z * -760.0 + Vector3.UP * (_camera.global_position.y - 30.0)
		_front.set_shader_parameter("clock", _clock * 1.6)
		_front.set_shader_parameter("flash", pow(maxf(0.0, sin(_clock * 1.31) * sin(_clock * 3.7 + 1.0)), 24.0))
	if not material: return
	var d := _camera.global_position.distance_to(point)
	# An open lens close to a face, stopped down as the picture widens.
	var open := lerpf(0.92, 0.10, smoothstep(1.6, 11.0, d)) * float(mood.get("iris", 1.0)) * iris
	open = clampf(open * clampf(36.0 / _camera.fov, 0.6, 1.25), 0.0, 1.0)
	var focal := maxf(0.2, d - 0.06)
	if absf(focal - _last_focal) > 0.0005:
		_last_focal = focal
		material.set_shader_parameter("focal", focal)
	if absf(open - _last_aperture) > 0.0005:
		_last_aperture = open
		material.set_shader_parameter("aperture", open)
	material.set_shader_parameter("clock", _clock)


func close() -> void:
	if _screen:
		_screen.hide()
		_screen.queue_free()
	if _was:
		for key: String in KEPT: _env.set(key, _was[key])
		if _sun: _sun.light_volumetric_fog_energy = _was.sun
	_was.clear()


# ----------------------------------------------------------------- the air

func _soft() -> GradientTexture2D:
	if _soft_dot: return _soft_dot
	var dot := GradientTexture2D.new()
	dot.width = 48
	dot.height = 48
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.45, Color(1, 1, 1, 0.42))
	dot.gradient = g
	_soft_dot = dot
	return dot


func _breath(kind: String, quality: String) -> void:
	if kind == "" or quality == "Low" or (Mobile.on() and quality != "Ultra"): return
	# size, how many, life, half of the room they fill, way they go, speed, fall, colour, how far ahead
	var row: Array = {
		"motes": [0.006, 90, 7.0, Vector3(1.9, 1.1, 1.6), Vector3(0.3, 0.05, 0.1), 0.07, 0.0, Color(1.0, 0.88, 0.68, 0.42), 2.2],
		"chaff": [0.010, 90, 7.0, Vector3(4.5, 1.8, 3.6), Vector3(1.0, 0.02, 0.25), 0.55, -0.03, Color(1.0, 0.85, 0.58, 0.45), 4.6],
		"dust": [0.012, 160, 4.0, Vector3(6.0, 2.0, 4.6), Vector3(1.0, 0.06, 0.2), 2.3, 0.0, Color(0.95, 0.72, 0.46, 0.36), 5.4],
		"snow": [0.013, 150, 7.0, Vector3(5.0, 3.0, 4.2), Vector3(0.6, -0.5, 0.1), 0.5, -0.06, Color(0.95, 0.97, 1.0, 0.6), 5.0],
		"mist": [3.2, 16, 12.0, Vector3(8.0, 0.35, 5.0), Vector3(1.0, 0.0, 0.1), 0.16, 0.0, Color(0.96, 0.92, 0.86, 0.060), 8.0]}[kind]
	_air = CPUParticles3D.new()
	var card := QuadMesh.new()
	card.size = Vector2.ONE * float(row[0])
	if kind == "mist": card.size.y *= 0.42
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.albedo_color = row[7]
	paint.albedo_texture = _soft()
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.disable_fog = true
	paint.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	paint.distance_fade_min_distance = 0.35 if kind != "mist" else 1.6
	paint.distance_fade_max_distance = 1.0 if kind != "mist" else 5.0
	if kind == "mist":
		paint.proximity_fade_enabled = true
		paint.proximity_fade_distance = 0.9
	card.material = paint
	_air.mesh = card
	_air.amount = row[1]
	_air.lifetime = row[2]
	_air.preprocess = row[2]
	_air.local_coords = false
	_air.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_air.emission_box_extents = row[3]
	_air.direction = row[4]
	_air.spread = 40.0
	_air.gravity = Vector3(0, row[6], 0)
	_air.initial_velocity_min = float(row[5]) * 0.4
	_air.initial_velocity_max = row[5]
	_air.scale_amount_min = 0.35
	_air.scale_amount_max = 1.2
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 0.75, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	_air.color_ramp = fade
	_air.set_meta("ahead", row[8])
	add_child(_air)


## The storm over the hills: the same wall as on the road, eight hundred metres
## off, and the light of the day gone to copper under it.
func _raise(cinema) -> void:
	_front = ShaderMaterial.new()
	_front.shader = preload("res://game/sets/wall_far.gdshader")
	_front.set_shader_parameter("span", 2600.0)
	_front.set_shader_parameter("tall", 760.0)
	_front.set_shader_parameter("near", 0.3)
	_front.set_shader_parameter("lit", Color("c97a40"))
	_front.set_shader_parameter("deep", Color("3a1c10"))
	_front.set_shader_parameter("air", Color("a86a40"))
	var cliff := QuadMesh.new()
	cliff.size = Vector2(2600, 760)
	cliff.center_offset = Vector3(0, 340, 0)
	_wall = MeshInstance3D.new()
	_wall.mesh = cliff
	_wall.material_override = _front
	_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wall.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_wall.ignore_occlusion_culling = true
	add_child(_wall)
	_wall.global_basis = Basis(Vector3.UP, cinema._frame.basis.get_euler().y + deg_to_rad(float(mood.get("bearing", 0.0))))
