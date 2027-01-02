extends Node3D
## The last road of the squad: a desert, a Humvee, and the storm that takes
## it. Far above the city, where nothing else is, and only while it is
## watched. The car stands still and the ground runs. Metres; the car's nose
## points along +Z and its left side is +X. Sizes are the M1151's own:
## 4.9 m long, 2.2 wide, 1.9 high, wheels 0.94 across and 3.3 apart.
##
## What a shot may set, each a number or [from, to]:
##   storm  0 clear evening, 0.5 the front stands over the car, 1 inside it
##   speed  metres a second      car, screen  0 takes away the car, or its windscreen

const Props := preload("res://game/sets/props.gd")
const Stones := preload("res://addons/anka_world/stones/stones.gd")
const Mobile := preload("res://game/mobile.gd")
const WHEELBASE := 3.3
## Distant desert geometry excluded from the 6 m cabin spotlights.
const DESERT_LAYER := 1 << 10

var environment := Environment.new()
var game: Node3D
var _now := {"storm": 0.0, "speed": 15.0, "car": 1.0, "screen": 1.0}
var _gone := 0.0
var _time := 0.0
var _car := Node3D.new()
var _wheels: Array[Node3D] = []
var _screen: Array[Node3D] = []
## The desert floor comes round again every so many metres.
const ROUND := 240.0
var _field := Node3D.new()
var _ground := ShaderMaterial.new()
var _front := ShaderMaterial.new()
var _wall := MeshInstance3D.new()
var _sun := DirectionalLight3D.new()
var _dust := CPUParticles3D.new()
var _open := false
var _wake := CPUParticles3D.new()
var _beams: Array[SpotLight3D] = []
var _wind: AudioStreamPlayer
var _motor: AudioStreamPlayer
var _score: AudioStreamPlayer
var _flash := 0.0
var _next_flash := 1.2
var _chance := RandomNumberGenerator.new()
var convoy: RefCounted
## What the car is made of, and in which colour. Parts named so go into one mesh.
var _paint := "paint:9a7f59"
var _dark := "steel:2a2823"
var _canvas := "cloth:6b6046"
var _shell := Props.new()
var _glass := ShaderMaterial.new()
var shell_mesh: ArrayMesh
var wheel_mesh: ArrayMesh
var _veils := CPUParticles3D.new()
var _drift: CPUParticles3D
var _motes := CPUParticles3D.new()
## Light that stands in the dust. Only where the renderer has it.
var misty := false
var _lamp := StandardMaterial3D.new()
static var _lump_tex: ImageTexture
static var _wav_cache: Array[AudioStreamWAV] = []


func setup(of: Node3D) -> void:
	game = of
	_air()
	_land()
	_materials()
	add_child(_car)
	_humvee()
	_shell.dusty = .5
	shell_mesh = _shell.mesh()
	_put(shell_mesh, null, Vector3.ZERO)
	_flying_sand()
	convoy=preload("res://game/sets/convoy.gd").new(self)
	if DisplayServer.get_name() != "headless": _sounds()
	show_shot({}, 0.0, 0.0)


## The world's own sun belongs to another day.
func _other_suns(on: bool) -> void:
	var light: Node = game.world.get("daylight")
	if light == null: return
	light.rig.sun.visible = on
	light.moon.visible = on


func _exit_tree() -> void:
	_other_suns(true)


func show_shot(wanted: Dictionary, k: float, dt: float) -> void:
	for key: String in wanted: _now[key] = lerpf(wanted[key][0], wanted[key][1], k) if wanted[key] is Array else float(wanted[key])
	_other_suns(false)
	_time += dt
	var storm: float = _now.storm
	var inside := smoothstep(0.5, 0.95, storm)
	_gone += _now.speed * dt
	_ground.set_shader_parameter("gone", _gone)
	_field.visible = storm < 0.88
	_field.position.z = -fposmod(_gone, ROUND)
	for w in _wheels: w.rotate_object_local(Vector3.RIGHT, _now.speed * dt / 0.47)
	_car.visible = _now.car > 0.5
	for m in _screen: m.visible = _now.screen > 0.5
	# Ruts, felt in the springs.
	var rough: float = clampf(_now.speed / 15.0, 0.0, 1.0)
	_car.position.y = (sin(_time * 7.3) * 0.012 + sin(_time * 11.9 + 1.0) * 0.008) * rough + sin(_time * 5.0) * 0.012 * inside
	_car.rotation.z = (sin(_time * 5.1) * 0.006) * rough + sin(_time * 2.7) * 0.014 * inside
	_wall.position = Vector3(0, 0, lerpf(1500.0, 26.0, smoothstep(0.0, 0.62, storm)))
	_wall.visible = storm < 0.8
	_front.set_shader_parameter("near", inside)
	environment.fog_sky_affect = lerpf(0.0, 1.0, smoothstep(0.45, 0.75, storm))
	_sun.light_energy = lerpf(2.6, 0.0, smoothstep(0.35, 0.7, storm))
	for b in _beams:
		b.light_energy = 14.0 * smoothstep(0.35, 0.6, storm) * _now.car
		b.visible = b.light_energy > 0.001
	_lamp.emission_energy_multiplier = lerpf(1.0, 9.0, smoothstep(0.35, 0.6, storm))
	# Dry lightning inside it: a flicker, and the roll a moment later.
	_flash = maxf(0.0, _flash - dt * 5.0)
	if storm > 0.55 and dt > 0.0:
		_next_flash -= dt
		if _next_flash <= 0.0:
			_next_flash = _chance.randf_range(0.12, 0.2) if _flash <= 0.0 and _chance.randf() < 0.5 else _chance.randf_range(1.1, 2.6)
			_flash = 1.0
			_flash *= .3
	_front.set_shader_parameter("flash", _flash)
	_in_the_open(_now.car < 0.5 and storm > 0.8)
	_dust.emitting = storm > 0.45
	_veils.emitting = storm > 0.5
	_motes.emitting = _now.car > 0.5
	_wake.emitting = _now.speed > 3.0 and storm < 0.7
	convoy.step(_now,dt)
	# `thick`: it closes over whoever is in it.
	var thick: float = _now.get("thick", 0.0) if _open else 0.0
	if thick > 0.0:
		environment.fog_density += 3.2 * thick * thick
		if _drift == null and DisplayServer.get_name() != "headless": _rolling()
		var veil: StandardMaterial3D = _veils.mesh.material
		veil.albedo_color.a = lerpf(0.42, 0.9, thick)
		veil.distance_fade_min_distance = lerpf(0.9, 0.15, thick)
		veil.distance_fade_max_distance = lerpf(2.4, 0.7, thick)
	if not _wind: return
	# `hush`: nobody hears anything but the wind.
	var hush: float = _now.get("hush", 0.0)
	_wind.volume_db = maxf(lerpf(-36.0, -19.0, smoothstep(0.0, 0.9, storm)), lerpf(-60.0, -20.0, hush))
	_wind.pitch_scale = lerpf(0.8, 1.15, storm)
	_score.volume_db = lerpf(-39.0, -22.0, smoothstep(0.05, 0.8, storm)) if _now.car > .5 else -46.
	_score.volume_db -= 24.0 * hush
	_motor.volume_db = -36.0 if _now.car > 0.5 and _now.speed > 0.5 else -60.0
	_motor.pitch_scale = lerpf(0.75, 1.0, rough)


## The breath after the flash: nothing moves and hardly anything is heard. Then
## he lands, and all of it comes down on him at once.
func hold(still: bool, down: bool, since: float) -> void:
	_dust.speed_scale = 0.03 if still else 1.0
	_veils.speed_scale = 0.05 if still else 1.0
	if _wind and not down: _wind.volume_db = -46.0
	elif _wind: _wind.volume_db = lerpf(-8.5, _wind.volume_db, smoothstep(0.15, 1.6, since))


## Low clouds that come in from the side of the lens and go over whoever lies there.
func _rolling() -> void:
	_drift = CPUParticles3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(1.1, 0.8)
	var m := _airborne(Color(0.66, 0.36, 0.19, 0.55), _lump(0.1), Vector2(0.10, 0.45))
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sheet.material = m
	_drift.mesh = sheet
	_drift.amount = 46
	_drift.lifetime = 1.5
	_drift.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_drift.emission_box_extents = Vector3(0.5, 0.35, 1.7)
	_drift.position = Vector3(1.5, 0.35, -1.0)
	_drift.direction = Vector3(-1, 0.03, -0.35)
	_drift.spread = 8.0
	_drift.gravity = Vector3.ZERO
	_drift.initial_velocity_min = 1.3
	_drift.initial_velocity_max = 2.4
	_drift.angle_max = 360.0
	_drift.angular_velocity_max = 40.0
	_drift.scale_amount_min = 0.6
	_drift.scale_amount_max = 1.5
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	_drift.color_ramp = fade
	add_child(_drift)


## Sand thrown up by whatever has struck the ground at `at`.
func burst(at: Vector3) -> void:
	if DisplayServer.get_name() == "headless": return
	for row: Array in [[70, 0.42, 1.5, 3.4, 1.5, 0.30], [90, 0.035, 2.2, 4.6, 0.8, 0.9]]:
		var p := CPUParticles3D.new()
		var sheet := QuadMesh.new()
		sheet.size = Vector2.ONE * row[1]
		var m := _airborne(Color(0.80, 0.55, 0.33, row[5]), _lump(0.1), Vector2(0.25, 0.7))
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		sheet.material = m
		p.mesh = sheet
		p.amount = row[0]
		p.one_shot = true
		p.explosiveness = 0.96
		p.lifetime = row[4]
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(0.22, 0.02, 0.32)
		p.direction = Vector3(0, 0.55, 0)
		p.spread = 82.0
		p.initial_velocity_min = row[2] * 0.4
		p.initial_velocity_max = row[3] * 0.7
		p.gravity = Vector3(-2.6, -3.4 if row[1] > 0.1 else -9.0, -1.1)
		p.damping_min = 1.2
		p.damping_max = 2.4
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.4
		p.angle_max = 360.0
		var fade := Gradient.new()
		fade.set_color(0, Color.WHITE)
		fade.set_color(1, Color(1, 1, 1, 0))
		p.color_ramp = fade
		add_child(p)
		p.global_position = at
		p.emitting = true
		p.finished.connect(p.queue_free)


# ----------------------------------------------------------------- building

func _air() -> void:
	var sky := Sky.new()
	var paint := ProceduralSkyMaterial.new()
	paint.sky_top_color = Color("5f7690")
	paint.sky_horizon_color = Color("e0ad75")
	paint.ground_horizon_color = Color("c08f5c")
	paint.ground_bottom_color = Color("6b4a2c")
	paint.sky_curve = 0.22
	sky.sky_material = paint
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.fog_enabled = true
	environment.tonemap_agx_contrast = 1.32
	var mobile := Mobile.on()
	environment.glow_enabled = true
	environment.glow_bloom = 0.03
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	environment.glow_hdr_threshold = 1.0
	environment.glow_intensity = 0.62
	var forward := RenderingServer.get_current_rendering_method() == "forward_plus" and DisplayServer.get_name() != "headless"
	var level: String = game.settings.values.quality
	misty = forward and level != "Low"
	environment.ssao_enabled = misty
	environment.ssao_radius = 0.42
	environment.ssao_intensity = 2.6
	environment.ssao_power = 1.5
	environment.ssao_light_affect = 0.22
	environment.ssil_enabled = forward and level in ["High", "Ultra"]
	environment.ssil_radius = 1.6
	environment.ssil_intensity = 0.8
	environment.volumetric_fog_enabled = misty
	environment.volumetric_fog_length = 46.0
	environment.volumetric_fog_detail_spread = 1.6
	environment.volumetric_fog_anisotropy = 0.62
	environment.volumetric_fog_ambient_inject = 0.35
	environment.volumetric_fog_temporal_reprojection_amount = 0.82
	_sun.light_color = Color("ffc48a")
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if mobile else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	_sun.directional_shadow_max_distance = 32.0 if mobile else 40.0
	add_child(_sun)
	# Low and behind the right shoulder of whoever drives.
	_sun.look_at_from_position(Vector3(-6, 2.6, -5), Vector3.ZERO)


func _land() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(3000, 3000)
	_ground.shader = load("res://game/sets/desert.gdshader")
	var land := MeshInstance3D.new()
	land.mesh = plane
	land.material_override = _ground
	land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(land)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400, 1, 400)
	shape.shape = box
	shape.position.y = -0.5
	body.add_child(shape)
	add_child(body)
	var cliff := QuadMesh.new()
	cliff.size = Vector2(3600, 420)
	cliff.center_offset = Vector3(0, 190, 0)
	_front.shader = load("res://game/sets/wall.gdshader")
	_wall.mesh = cliff
	_wall.material_override = _front
	_wall.rotation.y = PI
	_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wall.extra_cull_margin = 4000.0
	add_child(_wall)
	for name_: String in ["surface_albedo", "surface_relief"]: _ground.set_shader_parameter(name_, load("res://art/materials/%s.webp" % name_.trim_prefix("surface_")))
	add_child(_field)
	if DisplayServer.get_name() != "headless": _litter()


## Scanned boulders, gravel, and dry thorn that has caught the sand. The same
## ground lies there twice, so that its end is never seen.
func _litter() -> void:
	var mobile := Mobile.on()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var stones := Stones.new()
	_field.add_child(stones)
	stones.open("res://art/stones")
	var rows := []
	var stone_n := 130 if mobile else 250
	for i in stone_n:
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var out := 6.6 + pow(rng.randf(), 1.7) * 74.0
		var size := 0.09 + pow(rng.randf(), 3.4) * (1.5 if out > 14.0 else 0.4)
		for turn_ in 2: rows.append([side * out - 1.84, float(i) / float(stone_n) * ROUND - 40.0 + turn_ * ROUND, size * rng.randf_range(1.0, 1.7), size, size * rng.randf_range(0.5, 0.8), rng.randf() * TAU])
	stones.lay(rows, func(_x: float, _z: float) -> float: return 0.0, {"tones": [Color("8a6a4a"), Color("a07f5a"), Color("74563c"), Color("967250")], "hue": 0.5, "cell": 120.0 if mobile else 60.0, "reach": 180.0 if mobile else 260.0, "detail": 0.06 if mobile else 0.2})
	for child in stones.get_children():
		if child is MultiMeshInstance3D:
			var sm := child as MultiMeshInstance3D
			sm.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			sm.layers = DESERT_LAYER
			if mobile or absf(sm.position.x) > 36.0:
				sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pebble := SphereMesh.new()
	pebble.radius = 0.5
	pebble.height = 0.62
	pebble.radial_segments = 5 if mobile else 8
	pebble.rings = 2 if mobile else 4
	# Keep the RNG stream aligned with the baseline mobile pebble count (320) while
	# only emitting every 3rd pebble, so thorn bushes land in the exact same spots.
	_strew(pebble, Props.stuff(0.75, "moulded", Color("7a5c40")), 320 if mobile else 1300, 5.7, 22.0, func() -> float: return 0.02 + pow(rng.randf(), 3.0) * 0.07, rng, 0.004, 3 if mobile else 1)
	var thorn := Props.new()
	thorn.of = "wood"
	thorn.dusty = 0.45
	var main_sides := 3 if mobile else 4
	for i in 46:
		var a := rng.randf() * TAU
		var lean := rng.randf_range(0.25, 1.15)
		var way := Vector3(cos(a) * lean, 1.0, sin(a) * lean).normalized()
		var from := Vector3(cos(a), 0.0, sin(a)) * 0.05
		var mid := from + way * rng.randf_range(0.16, 0.34)
		var emit_branch := (not mobile) or (i % 2 == 0)
		if emit_branch:
			thorn.cone(from, mid, 0.008 if mobile else 0.006, "6d5636", 0.7, main_sides)
		for j in 3:
			var tip := mid + (way + Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.2, 0.5), rng.randf_range(-0.7, 0.7))).normalized() * rng.randf_range(0.10, 0.24)
			if emit_branch and ((not mobile) or j < 2):
				thorn.cone(mid, tip, 0.0056 if mobile else 0.0042, "84693f" if j else "93794a", 0.2, 3)
	var thorn_mesh: ArrayMesh = thorn.mesh()
	_strew(thorn_mesh, null, 140 if mobile else 170, 6.6, 58.0, func() -> float: return rng.randf_range(0.7, 1.9), rng, 0.0)


func _strew(mesh: Mesh, of: Material, count: int, from: float, wide: float, size: Callable, rng: RandomNumberGenerator, sunk: float, keep_every := 1) -> void:
	# Split left/right of the road and into Z strips so chunks never wrap
	# the Humvee cabin spotlights and frustum-cull cleanly behind the camera.
	var mobile := Mobile.on()
	var strip := 120.0 if mobile else 60.0
	var buckets := {}
	for i in count:
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var dist := from + pow(rng.randf(), 1.8) * wide
		var at := Vector3(side * dist - 1.84, -sunk, rng.randf() * ROUND - 40.0)
		var pose := Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3.ONE * float(size.call()))
		if keep_every > 1 and i % keep_every != 0: continue
		var near_road := 1 if (not mobile and sunk <= 0.0 and dist <= 36.0) else 0
		for turn_ in 2:
			var pos := at + Vector3(0, 0, turn_ * ROUND)
			var key := Vector3i(1 if side > 0.0 else -1, floori(pos.z / strip), near_road)
			if not buckets.has(key): buckets[key] = []
			buckets[key].append(Transform3D(pose, pos))
	var reach := (36.0 if mobile else 55.0) if sunk > 0.0 else 160.0
	for key: Vector3i in buckets:
		var list: Array = buckets[key]
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = mesh
		many.instance_count = list.size()
		for i in list.size(): many.set_instance_transform(i, list[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = of
		node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		node.layers = DESERT_LAYER
		node.visibility_range_end = reach
		if mobile: node.lod_bias = 0.60 if sunk <= 0.0 else 0.25
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (not mobile and key.z == 1) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_field.add_child(node)


func _materials() -> void:
	_glass.shader = load("res://game/sets/pane.gdshader")
	_glass.set_shader_parameter("stain", load("res://art/materials/cloud.png"))
	_lamp.albedo_color = Color("fff3d8")
	_lamp.emission_enabled = true
	_lamp.emission = Color("ffe9bd")


## Into the one mesh of the car, if it is named by what it is made of.
func _into(mesh: Mesh, of: String, at: Vector3, turn: Vector3) -> void:
	_shell.of = of.get_slice(":", 0)
	_shell._append(mesh, at, of.get_slice(":", 1), Basis.from_euler(turn))


func _put(mesh: Mesh, of: Material, at: Vector3, turn := Vector3.ZERO, on: Node3D = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = of
	m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	m.position = at
	m.rotation = turn
	(on if on else _car).add_child(m)
	return m


func _box(size: Vector3, of: Variant, at: Vector3, turn := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	if of is Material: return _put(b, of, at, turn)
	_into(b, of, at, turn)
	return null


func _tube(r: float, long: float, of: Variant, at: Vector3, turn := Vector3.ZERO, sides := 16) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = long
	c.radial_segments = sides
	c.rings = 1
	if of is Material: return _put(c, of, at, turn)
	_into(c, of, at, turn)
	return null


## A side view, [z, y] going round, made as wide as from x0 to x1. `lean` draws
## the points above 1.27 m in towards the middle, as the cabin does.
func _slab(outline: Array, x0: float, x1: float, of: String, lean := 0.0) -> void:
	var pts := PackedVector2Array()
	for p: Array in outline: pts.append(Vector2(p[0], p[1]))
	if not Geometry2D.is_polygon_clockwise(pts): pts.reverse()
	_shell.of = of.get_slice(":", 0)
	var tint := Color(of.get_slice(":", 1))
	var at := func(p: Vector2, x: float) -> Vector3: return Vector3(x - signf(x) * maxf(0.0, p.y - 1.27) * lean, p.y, p.x)
	var middle := (x0 + x1) * 0.5
	var face := func(corners: Array, away: Vector3) -> void:
		var n: Vector3 = (corners[1] - corners[0]).cross(corners[2] - corners[0]).normalized()
		if n.dot(away) < 0.0: n = -n
		for c: Vector3 in corners:
			_shell._indices.append(_shell._points.size())
			_shell.point(c, n, tint)
	var tri := Geometry2D.triangulate_polygon(pts)
	for i in range(0, tri.size(), 3):
		for x: float in [x0, x1]: face.call([at.call(pts[tri[i]], x), at.call(pts[tri[i + 1]], x), at.call(pts[tri[i + 2]], x)], Vector3(x - middle, 0, 0))
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var aside := (b - a).orthogonal().normalized()
		if Geometry2D.is_point_in_polygon((a + b) * 0.5 + aside * 0.004, pts): aside = -aside
		var out := Vector3(0, aside.y, aside.x)
		face.call([at.call(a, x0), at.call(b, x1), at.call(a, x1)], out)
		face.call([at.call(a, x0), at.call(b, x0), at.call(b, x1)], out)


func _humvee() -> void:
	var hub := WHEELBASE * 0.5
	# The tub, cut out over the wheels, and the bonnet that falls away forward.
	var sides := [[-2.38, 0.62], [-2.38, 1.24], [0.52, 1.27], [0.60, 1.25], [2.30, 1.07], [2.42, 0.98], [2.42, 0.66], [2.24, 0.62], [2.16, 0.98], [1.98, 1.07], [1.32, 1.07], [1.12, 0.96], [1.04, 0.48],
		[-1.04, 0.48], [-1.12, 0.96], [-1.32, 1.07], [-1.98, 1.07], [-2.16, 0.98], [-2.24, 0.62]]
	_slab(sides, 0.98, 1.08, _paint)
	_slab(sides, -1.08, -0.98, _paint)
	_slab([[0.52, 1.265], [0.60, 1.25], [2.30, 1.07], [2.42, 0.98], [2.42, 0.62], [2.30, 0.62], [2.30, 0.98], [0.56, 1.17]], -1.0, 1.0, _paint)
	_box(Vector3(1.98, 0.10, 4.5), _dark, Vector3(0, 0.50, 0))
	_box(Vector3(1.5, 0.5, 1.5), _dark, Vector3(0, 0.78, 1.45))
	# The cabin: posts, roof, slanted back.
	for x: Array in [[1.0, 1.07], [-1.07, -1.0]]:
		_slab([[0.56, 1.26], [0.42, 1.27], [0.24, 1.86], [0.38, 1.86]], x[0], x[1], _paint, 0.14)
		_slab([[-0.36, 1.24], [-0.50, 1.24], [-0.50, 1.86], [-0.36, 1.86]], x[0], x[1], _paint, 0.14)
		_slab([[-1.36, 1.24], [-2.38, 1.24], [-1.50, 1.86], [-1.36, 1.86]], x[0], x[1], _paint, 0.14)
	_slab([[0.40, 1.84], [0.30, 1.92], [-1.44, 1.92], [-1.54, 1.84]], -0.99, 0.99, _paint)
	_slab([[-1.50, 1.86], [-1.44, 1.90], [-2.40, 1.26], [-2.38, 1.20]], -0.97, 0.97, _paint)
	_box(Vector3(2.0, 0.52, 0.05), _paint, Vector3(0, 0.96, -2.38))
	var post := Props.new()
	post.of = "paint"
	post.box(Vector3(0.07, 0.62, 0.09), Vector3.ZERO, "9a7f59")
	for y: float in [-0.285, 0.285]: post.box(Vector3(1.86, 0.05, 0.06), Vector3(0, y, 0), "9a7f59")
	_screen.append(post.build(_car, Vector3(0, 1.55, 0.42), Vector3(-0.29, 0, 0)))
	for x: float in [-0.5, 0.5]:
		var pane := _box(Vector3(0.86, 0.54, 0.012), _glass, Vector3(x, 1.55, 0.42), Vector3(-0.29, 0, 0))
		if Mobile.on(): pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_screen.append(pane)
	_windows()
	# Ring and hatch on the roof.
	_tube(0.46, 0.09, _dark, Vector3(0, 1.95, -0.5), Vector3.ZERO, 28)
	_tube(0.40, 0.12, _paint, Vector3(0, 1.95, -0.5), Vector3.ZERO, 28)
	# Doors, hinges, handles.
	for x: float in [-1.09, 1.09]:
		for z: float in [0.02, -0.92]:
			_box(Vector3(0.025, 0.60, 0.80), _paint, Vector3(x, 0.92, z))
			_box(Vector3(0.05, 0.04, 0.14), _dark, Vector3(x * 1.01, 1.08, z - 0.28))
		_box(Vector3(0.05, 0.26, 0.17), _dark, Vector3(x * 1.17, 1.42, 0.50))
		_box(Vector3(0.18, 0.03, 0.03), _dark, Vector3(x * 1.08, 1.36, 0.48))
		_box(Vector3(0.16, 0.05, 1.9), _dark, Vector3(x * 0.99, 0.44, -0.42))
	# Seven slots, two round lamps, a flat bumper with its hooks.
	for i in 7: _box(Vector3(0.075, 0.26, 0.03), _dark, Vector3((i - 3) * 0.135, 0.84, 2.425))
	for x: float in [-0.74, 0.74]:
		_tube(0.115, 0.05, _dark, Vector3(x, 0.86, 2.42), Vector3(PI * 0.5, 0, 0), 24)
		_tube(0.095, 0.06, _lamp, Vector3(x, 0.86, 2.425), Vector3(PI * 0.5, 0, 0), 24)
		_box(Vector3(0.12, 0.07, 0.04), _canvas, Vector3(x * 1.24, 1.02, 2.38))
		var beam := SpotLight3D.new()
		beam.position = Vector3(x, 0.86, 2.5)
		beam.rotation = Vector3(-0.05, PI, 0)
		beam.spot_range = 26.0
		beam.spot_angle = 24.0
		beam.light_color = Color("ffe6bd")
		_car.add_child(beam)
		_beams.append(beam)
		_tube(0.03, 0.16, _dark, Vector3(x * 0.6, 0.56, 2.56), Vector3(PI * 0.5, 0, 0), 8)
	_box(Vector3(2.04, 0.17, 0.11), _dark, Vector3(0, 0.57, 2.48))
	_box(Vector3(1.9, 0.13, 0.10), _dark, Vector3(0, 0.58, -2.46))
	# What has gathered on it in a year: a snorkel, whips, a can, rolled canvas, packs.
	_tube(0.055, 1.05, _dark, Vector3(-0.98, 1.5, 0.66))
	_tube(0.075, 0.12, _dark, Vector3(-0.98, 2.05, 0.66))
	var whip_r := 0.016 if Mobile.on() else 0.008
	for x: float in [-0.9, 0.9]: _tube(whip_r, 2.1, _dark, Vector3(x, 2.25, -2.2), Vector3(-0.16, 0, x * 0.05), 6)
	_box(Vector3(0.17, 0.46, 0.34), _canvas, Vector3(1.0, 1.03, -2.52))
	_tube(0.13, 1.5, _canvas, Vector3(0, 2.03, -1.18), Vector3(0, 0, PI * 0.5))
	for row: Array in [[-0.45, -0.2], [0.42, 0.25]]: _box(Vector3(0.55, 0.28, 0.40), _canvas, Vector3(row[0], 1.60, -2.12), Vector3(0.59, row[1], 0))
	# Inside: a tunnel as wide as a table, four seats, the dash and a wheel.
	_box(Vector3(0.62, 0.42, 2.7), _dark, Vector3(0, 0.76, -0.75))
	for z: float in [-0.12, -1.02]:
		for x: float in [-0.66, 0.66]:
			_box(Vector3(0.48, 0.12, 0.46), _canvas, Vector3(x, 0.751, z))
			_box(Vector3(0.46, 0.52, 0.09), _canvas, Vector3(x, 1.10, z - 0.27), Vector3(-0.14, 0, 0))
	_box(Vector3(1.9, 0.22, 0.24), _dark, Vector3(0, 1.17, 0.42))

	for x: float in [-0.94, 0.94]:
		for z: float in [-hub, hub]: _wheel(Vector3(x, 0.47, z))


## Side windows: armoured panes in a steel frame, with the day's dust on them.
func _windows() -> void:
	for x: float in [-1.0, 1.0]:
		for span: Array in [[-0.36, 0.33], [-1.36, -0.50]]:
			var long: float = span[1] - span[0]
			var mid: float = (span[0] + span[1]) * 0.5
			var pane := QuadMesh.new()
			pane.size = Vector2(long, 0.56)
			var made := _put(pane, _glass, Vector3(x * 0.992, 1.555, mid), Vector3(0, x * PI * 0.5, 0))
			made.rotation.z = 0.0
			made.basis = Basis(Vector3.BACK, x * 0.139) * Basis(Vector3.UP, x * PI * 0.5)
			made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _wheel(at: Vector3) -> void:
	if wheel_mesh == null: wheel_mesh = _tyre()
	var w := Node3D.new()
	w.position = at
	_car.add_child(w)
	_wheels.append(w)
	_put(wheel_mesh, null, Vector3.ZERO, Vector3(0, 0.0 if at.x > 0.0 else PI, 0), w)


## 37 x 12.5 on a beadlock rim: a bulging sidewall with its ribs and letters,
## lugs in staggered rows, a dished steel disc and every one of its bolts.
func _tyre() -> ArrayMesh:
	var mobile := Mobile.on()
	var p := Props.new()
	p.dusty = 0.55
	var turned := Basis(Vector3.BACK, -PI * 0.5)
	p.of = "rubber"
	p.lathe([[0.228, 0.118], [0.262, 0.146], [0.330, 0.163], [0.392, 0.158], [0.432, 0.139], [0.448, 0.116], [0.451, 0.0], [0.448, -0.116], [0.432, -0.139], [0.392, -0.158], [0.330, -0.163], [0.262, -0.146], [0.228, -0.118]], Vector3.ZERO, "33302b", turned, 24 if mobile else 56)
	if not mobile:
		for row: Array in [[0.285, 0.155], [0.372, 0.162]]:
			for s: float in [-1.0, 1.0]: p.disc(Vector3(row[1] * s, 0, 0), row[0], 0.0042, "2c2a26", Vector3(0, 0, PI * 0.5))
	var lug_n := 16 if mobile else 30
	for i in lug_n:
		var a := TAU * i / float(lug_n)
		for s: float in [-1.0, 1.0]:
			var b := a + (TAU / float(lug_n * 2) if s > 0.0 else 0.0)
			var r := Vector3(0, sin(b), cos(b))
			var turn := Vector3(-b + PI * 0.5, 0, 0)
			var pose := Basis.from_euler(turn)
			var lug := BoxMesh.new()
			lug.size = Vector3(0.112, 0.030, 0.052)
			p._append(lug, r * 0.459 + Vector3(s * 0.070, 0, 0), "35322c", pose * Basis(Vector3.UP, s * 0.34))
			if not mobile:
				lug = BoxMesh.new()
				lug.size = Vector3(0.022, 0.062, 0.044)
				p._append(lug, r * 0.432 + Vector3(s * 0.142, 0, 0), "35322c", pose)
				if i % 2 == 0:
					lug = BoxMesh.new()
					lug.size = Vector3(0.005, 0.030, 0.012)
					p._append(lug, r * 0.33 + Vector3(s * 0.165, 0, 0), "2c2a26", pose)
	p.of = "paint"
	p.lathe([[0.232, 0.126], [0.240, 0.134], [0.226, 0.138], [0.208, 0.120], [0.200, 0.068], [0.186, 0.050], [0.132, 0.058], [0.116, 0.072], [0.104, 0.112], [0.086, 0.121], [0.0, 0.121]], Vector3.ZERO, "8a7150", turned, 20 if mobile else 40)
	p.lathe([[0.0, -0.10], [0.20, -0.10], [0.232, -0.126]], Vector3.ZERO, "5c4c36", turned, 12 if mobile else 28)
	p.of = "bare"
	var bolt_n := 8 if mobile else 16
	for i in bolt_n:
		var a := TAU * i / float(bolt_n)
		p.cone(Vector3(0.122, sin(a) * 0.222, cos(a) * 0.222), Vector3(0.144, sin(a) * 0.222, cos(a) * 0.222), 0.0075, "6d675c", 1.0, 5 if mobile else 6)
		if not mobile and i % 2 == 0: p.cone(Vector3(0.05, sin(a) * 0.158, cos(a) * 0.158), Vector3(0.074, sin(a) * 0.158, cos(a) * 0.158), 0.0125, "5d584f", 1.0, 6)
	p.cone(Vector3(0.118, 0, 0), Vector3(0.129, 0, 0), 0.047, "4b463d", 1.0, 12 if mobile else 20)
	if not mobile:
		for i in 4: p.cone(Vector3(0.118, 0.066 * sin(i * PI * 0.5 + 0.4), 0.066 * cos(i * PI * 0.5 + 0.4)), Vector3(0.127, 0.066 * sin(i * PI * 0.5 + 0.4), 0.066 * cos(i * PI * 0.5 + 0.4)), 0.008, "6d675c", 1.0, 6)
	return p.mesh()


## A soft lump of dust, ragged at its edge.
static func _lump(edge: float) -> ImageTexture:
	if _lump_tex: return _lump_tex
	var noise := FastNoiseLite.new()
	noise.frequency = 0.021
	noise.fractal_octaves = 5
	noise.seed = 9
	var img := Image.create(128, 128, true, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var d := Vector2(x - 63.5, y - 63.5).length() / 63.5
			var n := noise.get_noise_2d(x, y) * 0.5 + 0.5
			var light := 0.72 + 0.42 * (noise.get_noise_2d(x + 5.0, y + 9.0) - noise.get_noise_2d(x, y)) * 4.0
			img.set_pixel(x, y, Color(light, light, light, smoothstep(1.0, edge, d + (n - 0.5) * 0.7) * smoothstep(0.25, 0.75, n) * smoothstep(1.0, 0.86, d)))
	img.generate_mipmaps()
	_lump_tex = ImageTexture.create_from_image(img)
	return _lump_tex


static func _airborne(of: Color, picture: Texture2D, near_: Vector2) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = of
	m.albedo_texture = picture
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	# Not in the face of the camera, nor inside the car with it.
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = near_.x
	m.distance_fade_max_distance = near_.y
	return m


## Nobody is behind glass any more: the sand goes by right before the lens, and
## is paler than what it flies through.
func _in_the_open(on: bool) -> void:
	if on == _open: return
	_open = on
	var grain: QuadMesh = _dust.mesh
	var m: StandardMaterial3D = grain.material
	m.albedo_color = Color(1.0, 0.84, 0.62, 0.62) if on else Color(0.72, 0.47, 0.28, 0.26)
	m.distance_fade_min_distance = 0.35 if on else 1.3
	m.distance_fade_max_distance = 0.9 if on else 2.6
	grain.size = Vector2(0.007, 0.17) if on else Vector2(0.009, 0.24)
	_dust.emission_box_extents = Vector3(7, 1.8, 3.2) if on else Vector3(11, 3, 11)
	_dust.position = Vector3(6, 1.7, 1.4) if on else Vector3(6, 2.6, 4)
	var veil: StandardMaterial3D = _veils.mesh.material
	veil.albedo_color = Color(0.80, 0.50, 0.28, 0.42) if on else Color(0.62, 0.36, 0.20, 0.30)
	veil.distance_fade_min_distance = 0.9 if on else 2.0
	veil.distance_fade_max_distance = 2.4 if on else 5.0


func _flying_sand() -> void:
	var lump := _lump(0.1) if DisplayServer.get_name() != "headless" else null
	var streak := GradientTexture2D.new()
	streak.width = 16
	streak.height = 64
	streak.fill = GradientTexture2D.FILL_RADIAL
	streak.fill_from = Vector2(0.5, 0.5)
	streak.fill_to = Vector2(0.5, 0.0)
	var soft := Gradient.new()
	soft.set_color(0, Color.WHITE)
	soft.set_color(1, Color(1, 1, 1, 0))
	streak.gradient = soft
	var grain := QuadMesh.new()
	grain.size = Vector2(0.009, 0.24)
	grain.material = _airborne(Color(0.72, 0.47, 0.28, 0.26), streak, Vector2(1.3, 2.6))
	_dust.mesh = grain
	_dust.amount = 450 if Mobile.on() else 1500
	_dust.scale_amount_min = 0.4
	_dust.scale_amount_max = 1.3
	_dust.lifetime = 0.9
	_dust.preprocess = 1.0
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(11, 3, 11)
	_dust.position = Vector3(6, 2.6, 4)
	_dust.direction = Vector3(-1, -0.05, -0.45)
	_dust.spread = 7.0
	_dust.gravity = Vector3.ZERO
	_dust.initial_velocity_min = 16.0
	_dust.initial_velocity_max = 26.0
	_dust.particle_flag_align_y = true
	add_child(_dust)
	var cloud := QuadMesh.new()
	cloud.size = Vector2(1.7, 1.7)
	var puff := _airborne(Color(0.78, 0.58, 0.40, 0.26), lump, Vector2(1.6, 4.0))
	puff.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	cloud.material = puff
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.16, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	# Whole sheets of it go by between the lens and the lamps.
	var sheet := QuadMesh.new()
	sheet.size = Vector2(6.4, 4.2)
	var mobile := Mobile.on()
	var thick := _airborne(Color(0.62, 0.36, 0.20, 0.30), lump, Vector2(2.0, 5.0))
	thick.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	if not mobile:
		thick.proximity_fade_enabled = true
		thick.proximity_fade_distance = 1.4
	sheet.material = thick
	_veils.mesh = sheet
	_veils.amount = 16 if mobile else 54
	_veils.lifetime = 3.2
	_veils.preprocess = 3.2
	_veils.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_veils.emission_box_extents = Vector3(9, 2.0, 15)
	_veils.position = Vector3(11, 1.8, 3)
	_veils.direction = Vector3(-1, 0.02, -0.4)
	_veils.spread = 9.0
	_veils.gravity = Vector3.ZERO
	_veils.initial_velocity_min = 5.0
	_veils.initial_velocity_max = 11.0
	_veils.angle_max = 360.0
	_veils.angular_velocity_max = 14.0
	_veils.scale_amount_min = 0.6
	_veils.scale_amount_max = 1.7
	_veils.color_ramp = fade
	add_child(_veils)
	# And what hangs in the sun inside the cabin.
	var mote := QuadMesh.new()
	mote.size = Vector2(0.0042, 0.0042)
	var speck := _airborne(Color(1.0, 0.84, 0.62, 0.5), streak, Vector2(0.10, 0.32))
	speck.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mote.material = speck
	_motes.mesh = mote
	_motes.amount = 30 if mobile else 90
	_motes.lifetime = 6.0
	_motes.preprocess = 6.0
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_motes.emission_box_extents = Vector3(0.85, 0.30, 0.85)
	_motes.position = Vector3(0, 1.52, -0.45)
	_motes.gravity = Vector3.ZERO
	_motes.initial_velocity_max = 0.05
	_motes.scale_amount_min = 0.3
	_motes.color_ramp = fade
	_car.add_child(_motes)
	_wake.color_ramp = fade
	_wake.mesh = cloud
	_wake.amount = 30 if mobile else 150
	_wake.lifetime = 2.6
	_wake.preprocess = 2.6
	_wake.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_wake.emission_box_extents = Vector3(1.0, 0.1, 0.3)
	_wake.position = Vector3(0, 0.35, -2.2)
	_wake.direction = Vector3(0, 0.12, -1)
	_wake.spread = 12.0
	_wake.gravity = Vector3(0, 0.35, 0)
	_wake.initial_velocity_min = 8.0
	_wake.initial_velocity_max = 14.0
	_wake.scale_amount_min = 0.7
	_wake.scale_amount_max = 3.0
	_wake.angle_max = 360.0
	add_child(_wake)


## Wind and a diesel, made from numbers. Both close on themselves.
func _sounds() -> void:
	# The headless opening skips audio. Only allocate these nodes when
	# the set will attach them and own their lifetime.
	_wind = AudioStreamPlayer.new()
	_motor = AudioStreamPlayer.new()
	_score = AudioStreamPlayer.new()
	if _wav_cache.is_empty():
		_wav_cache = [_make_wind(), _make_motor(), _make_score()]
	_wind.stream = _wav_cache[0]
	_motor.stream = _wav_cache[1]
	_score.stream = _wav_cache[2]
	for p: AudioStreamPlayer in [_wind, _motor, _score]:
		p.bus = &"World"
		add_child(p)
		p.play()


static func _pack_loop(raw: PackedFloat32Array, n: int, rate: int) -> AudioStreamWAV:
	var over := rate / 4
	var inv_over := 1.0 / float(over)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in over:
		var v := lerpf(raw[n + i], raw[i], float(i) * inv_over)
		data.encode_s16(i * 2, int(clampf(v, -0.98, 0.98) * 32000.0))
	for i in range(over, n):
		data.encode_s16(i * 2, int(clampf(raw[i], -0.98, 0.98) * 32000.0))
	var out := AudioStreamWAV.new()
	out.format = AudioStreamWAV.FORMAT_16_BITS
	out.mix_rate = rate
	out.data = data
	out.loop_mode = AudioStreamWAV.LOOP_FORWARD
	out.loop_end = n
	return out


static func _make_wind() -> AudioStreamWAV:
	var rate := 11025 if Mobile.on() else 22050
	var n := rate * 4
	var total := n + rate / 4
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var w0 := 0.0
	var w1 := 0.0
	var k2 := TAU * 2.0 / float(n)
	var k3 := TAU * 3.0 / float(n)
	var raw := PackedFloat32Array()
	raw.resize(total)
	for i in total:
		w0 = lerpf(w0, rng.randf_range(-1.0, 1.0), 0.035)
		w1 = lerpf(w1, w0, 0.12)
		raw[i] = w1 * 5.5 * (0.7 + 0.3 * sin(k2 * i) * sin(k3 * i + 1.0))
	return _pack_loop(raw, n, rate)


static func _make_motor() -> AudioStreamWAV:
	var rate := 11025 if Mobile.on() else 22050
	var n := rate
	var total := n + rate / 4
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var w0 := 0.0
	var inv_n := TAU / float(n)
	var raw := PackedFloat32Array()
	raw.resize(total)
	for i in total:
		w0 = lerpf(w0, rng.randf_range(-1.0, 1.0), 0.08)
		var beat := inv_n * i
		raw[i] = (sin(beat * 38.0) * 0.32 + sin(beat * 76.0) * 0.18 + sin(beat * 114.0 + 0.6) * 0.10) * (0.8 + 0.2 * sin(beat * 19.0)) + w0 * 0.5
	return _pack_loop(raw, n, rate)


static func _make_score() -> AudioStreamWAV:
	var rate := 11025 if Mobile.on() else 22050
	var n := rate * 12
	var total := n + rate / 4
	var inv_n := 1.0 / float(n)
	var raw := PackedFloat32Array()
	raw.resize(total)
	var w_a := TAU * 880.0 * inv_n
	var w_b := TAU * 883.0 * inv_n
	var w_c := TAU * 1320.0 * inv_n
	var w_d := TAU * 1398.0 * inv_n
	var w_e := TAU * 440.0 * inv_n
	var sw1 := TAU * inv_n
	var sw2 := TAU * 2.0 * inv_n
	var sw15 := TAU * 1.5 * inv_n
	var dt_step := 12.0 * inv_n
	for i in total:
		var a := w_a * i
		var out := (sin(a) + 0.35 * sin(a * 2.0) + 0.16 * sin(a * 3.0)) * 0.30 * (0.55 + 0.45 * sin(sw1 * i))
		a = w_b * i
		out += (sin(a) + 0.35 * sin(a * 2.0) + 0.16 * sin(a * 3.0)) * 0.22 * (0.55 + 0.45 * sin(sw2 * i + 1.0))
		a = w_c * i
		out += (sin(a) + 0.35 * sin(a * 2.0) + 0.16 * sin(a * 3.0)) * 0.16 * (0.55 + 0.45 * sin(sw1 * i + 2.0))
		a = w_d * i
		out += (sin(a) + 0.35 * sin(a * 2.0) + 0.16 * sin(a * 3.0)) * 0.12 * (0.55 + 0.45 * sin(sw1 * i + 4.0))
		a = w_e * i
		out += (sin(a) + 0.35 * sin(a * 2.0) + 0.16 * sin(a * 3.0)) * 0.34 * (0.55 + 0.45 * sin(sw15 * i + 0.5))
		var beat := fmod(dt_step * i, 6.0)
		raw[i] = out * 0.45 + sin(TAU * 46.0 * beat - 3.0 * exp(-14.0 * beat)) * exp(-2.6 * beat) * 0.5
	return _pack_loop(raw, n, rate)
