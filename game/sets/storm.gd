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

const PAINT := Color("8d7450")
const WHEELBASE := 3.3

var environment := Environment.new()
var game: Node3D
var _now := {"storm": 0.0, "speed": 15.0, "car": 1.0, "screen": 1.0}
var _gone := 0.0
var _time := 0.0
var _car := Node3D.new()
var _wheels: Array[Node3D] = []
var _screen: Array[Node3D] = []
var _scrub: MultiMeshInstance3D
var _spots: Array[Vector3] = []
var _ground := ShaderMaterial.new()
var _front := ShaderMaterial.new()
var _wall := MeshInstance3D.new()
var _sun := DirectionalLight3D.new()
var _dust := CPUParticles3D.new()
var _wake := CPUParticles3D.new()
var _beams: Array[SpotLight3D] = []
var _wind: AudioStreamPlayer
var _motor: AudioStreamPlayer
var _score: AudioStreamPlayer
var _flash := 0.0
var _next_flash := 1.2
var _chance := RandomNumberGenerator.new()
var convoy: RefCounted
var _paint := StandardMaterial3D.new()
var _dark := StandardMaterial3D.new()
var _glass := StandardMaterial3D.new()
var _lamp := StandardMaterial3D.new()
var _canvas := StandardMaterial3D.new()


func setup(of: Node3D) -> void:
	game = of
	_air()
	_land()
	_materials()
	add_child(_car)
	_humvee()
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
	for i in _spots.size():
		var p := _spots[i]
		p.z = fposmod(p.z - _gone + 60.0, 240.0) - 60.0
		_scrub.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, p.x * 3.0).scaled(Vector3.ONE * p.y), Vector3(p.x, 0.0, p.z)))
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
	environment.fog_density = lerpf(0.0016, 0.13, inside * inside) + 0.004 * smoothstep(0.2, 0.5, storm)
	environment.fog_light_color = Color("d9a56c").lerp(Color("7a4a24"), smoothstep(0.2, 1.0, storm))
	environment.fog_light_energy = lerpf(0.9, 0.5, smoothstep(0.3, 1.0, storm))
	environment.fog_sky_affect = lerpf(0.0, 1.0, smoothstep(0.45, 0.75, storm))
	environment.ambient_light_energy = lerpf(0.75, 0.5, inside)
	_sun.light_energy = lerpf(2.6, 0.0, smoothstep(0.35, 0.7, storm))
	for b in _beams: b.light_energy = 14.0 * smoothstep(0.35, 0.6, storm) * _now.car
	_lamp.emission_energy_multiplier = lerpf(1.0, 9.0, smoothstep(0.35, 0.6, storm))
	# Dry lightning inside it: a flicker, and the roll a moment later.
	_flash = maxf(0.0, _flash - dt * 5.0)
	if storm > 0.55 and dt > 0.0:
		_next_flash -= dt
		if _next_flash <= 0.0:
			_next_flash = _chance.randf_range(0.12, 0.2) if _flash <= 0.0 and _chance.randf() < 0.5 else _chance.randf_range(1.1, 2.6)
			_flash = 1.0
			_flash *= .3
	environment.fog_light_color = environment.fog_light_color.lerp(Color("cfd6ff"), _flash * 0.75)
	environment.fog_light_energy += _flash * 1.6
	_front.set_shader_parameter("flash", _flash)
	_dust.emitting = storm > 0.45
	_wake.emitting = _now.speed > 3.0 and storm < 0.7
	convoy.step(_now,dt)
	if not _wind: return
	_wind.volume_db = lerpf(-36.0, -19.0, smoothstep(0.0, 0.9, storm))
	_wind.pitch_scale = lerpf(0.8, 1.15, storm)
	_score.volume_db = lerpf(-39.0, -22.0, smoothstep(0.05, 0.8, storm)) if _now.car > .5 else -46.
	_motor.volume_db = -36.0 if _now.car > 0.5 and _now.speed > 0.5 else -60.0
	_motor.pitch_scale = lerpf(0.75, 1.0, rough)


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
	environment.glow_enabled = true
	environment.glow_bloom = 0.04
	_sun.light_color = Color("ffc48a")
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 40.0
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
	_wall.extra_cull_margin = 4000.0
	add_child(_wall)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var stone := SphereMesh.new()
	stone.radius = 0.5
	stone.height = 0.55
	stone.radial_segments = 7
	stone.rings = 3
	var hue := StandardMaterial3D.new()
	hue.albedo_color = Color("6e5236")
	hue.roughness = 0.95
	stone.material = hue
	_scrub = MultiMeshInstance3D.new()
	_scrub.multimesh = MultiMesh.new()
	_scrub.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_scrub.multimesh.mesh = stone
	_scrub.multimesh.instance_count = 420
	for i in 420:
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		_spots.append(Vector3(side * (7.1 + pow(rng.randf(), 2.0) * 90.0), 0.06 + pow(rng.randf(), 3.0) * 0.92, rng.randf() * 240.0))
	add_child(_scrub)


func _materials() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.012
	noise.fractal_octaves = 5
	var dust := NoiseTexture2D.new()
	dust.noise = noise
	dust.seamless = true
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.72, 0.70, 0.66))
	ramp.set_color(1, Color(1.08, 1.04, 0.98))
	dust.color_ramp = ramp
	for m: StandardMaterial3D in [_paint, _dark, _canvas]:
		m.albedo_texture = dust
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.6
	_paint.albedo_color = PAINT
	_paint.roughness = 0.72
	_dark.albedo_color = Color("26241f")
	_dark.roughness = 0.85
	_canvas.albedo_color = Color("5c5440")
	_canvas.roughness = 0.95
	_glass.albedo_color = Color(0.35, 0.36, 0.32, 0.16)
	_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass.roughness = 0.12
	_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	_lamp.albedo_color = Color("fff3d8")
	_lamp.emission_enabled = true
	_lamp.emission = Color("ffe9bd")


func _put(mesh: Mesh, of: Material, at: Vector3, turn := Vector3.ZERO, on: Node3D = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = of
	m.position = at
	m.rotation = turn
	(on if on else _car).add_child(m)
	return m


func _box(size: Vector3, of: Material, at: Vector3, turn := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _put(b, of, at, turn)


func _tube(r: float, long: float, of: Material, at: Vector3, turn := Vector3.ZERO, sides := 16) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = long
	c.radial_segments = sides
	c.rings = 1
	return _put(c, of, at, turn)


## A side view, [z, y] going round, made as wide as from x0 to x1. `lean` draws
## the points above 1.27 m in towards the middle, as the cabin does.
func _slab(outline: Array, x0: float, x1: float, of: Material, lean := 0.0) -> void:
	var pts := PackedVector2Array()
	for p: Array in outline: pts.append(Vector2(p[0], p[1]))
	if not Geometry2D.is_polygon_clockwise(pts): pts.reverse()
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	var at := func(p: Vector2, x: float) -> Vector3: return Vector3(x - signf(x) * maxf(0.0, p.y - 1.27) * lean, p.y, p.x)
	var tri := Geometry2D.triangulate_polygon(pts)
	for i in range(0, tri.size(), 3):
		for k: int in [0, 1, 2]: s.add_vertex(at.call(pts[tri[i + k]], x1))
		for k: int in [2, 1, 0]: s.add_vertex(at.call(pts[tri[i + k]], x0))
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		for v: Vector3 in [at.call(a, x0), at.call(b, x1), at.call(a, x1), at.call(a, x0), at.call(b, x0), at.call(b, x1)]: s.add_vertex(v)
	s.generate_normals()
	# Whichever way the outline ran, both sides are drawn.
	var m: StandardMaterial3D = of.duplicate()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_put(s.commit(), m, Vector3.ZERO)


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
	_screen.append(_box(Vector3(0.07, 0.62, 0.09), _paint, Vector3(0, 1.55, 0.42), Vector3(-0.29, 0, 0)))
	for x: float in [-0.5, 0.5]: _screen.append(_box(Vector3(0.86, 0.54, 0.012), _glass, Vector3(x, 1.55, 0.42), Vector3(-0.29, 0, 0)))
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
	for x: float in [-0.9, 0.9]: _tube(0.008, 2.1, _dark, Vector3(x, 2.25, -2.2), Vector3(-0.16, 0, x * 0.05), 6)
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


func _wheel(at: Vector3) -> void:
	var w := Node3D.new()
	w.position = at
	_car.add_child(w)
	_wheels.append(w)
	var flat := Vector3(0, 0, PI * 0.5)
	for row: Array in [[0.47, 0.22, _dark], [0.445, 0.31, _dark], [0.24, 0.325, _paint], [0.09, 0.345, _dark]]:
		var c := CylinderMesh.new()
		c.top_radius = row[0]
		c.bottom_radius = row[0]
		c.height = row[1]
		c.radial_segments = 28
		_put(c, row[2], Vector3.ZERO, flat, w)
	var lug := BoxMesh.new()
	lug.size = Vector3(0.30, 0.03, 0.06)
	for i in 24:
		var a := TAU * i / 24.0
		_put(lug, _dark, Vector3(0, sin(a) * 0.47, cos(a) * 0.47), Vector3(-a + PI * 0.5, 0, 0), w)


func _flying_sand() -> void:
	var grain := QuadMesh.new()
	grain.size = Vector2(0.012, 0.5)
	var hue := StandardMaterial3D.new()
	hue.albedo_color = Color(0.86, 0.66, 0.42, 0.34)
	hue.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hue.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hue.cull_mode = BaseMaterial3D.CULL_DISABLED
	grain.material = hue
	_dust.mesh = grain
	_dust.amount = 900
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
	cloud.size = Vector2(1.6, 1.6)
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.02)
	var g := Gradient.new()
	g.set_color(0, Color(0.80, 0.60, 0.40, 0.16))
	g.set_color(1, Color(0.80, 0.60, 0.40, 0.0))
	soft.gradient = g
	var puff := StandardMaterial3D.new()
	puff.albedo_texture = soft
	puff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	puff.vertex_color_use_as_albedo = true
	cloud.material = puff
	_wake.mesh = cloud
	_wake.amount = 130
	_wake.lifetime = 2.4
	_wake.preprocess = 2.4
	_wake.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_wake.emission_box_extents = Vector3(1.0, 0.1, 0.3)
	_wake.position = Vector3(0, 0.35, -2.2)
	_wake.direction = Vector3(0, 0.12, -1)
	_wake.spread = 12.0
	_wake.gravity = Vector3(0, 0.35, 0)
	_wake.initial_velocity_min = 8.0
	_wake.initial_velocity_max = 14.0
	_wake.scale_amount_min = 0.7
	_wake.scale_amount_max = 2.6
	add_child(_wake)


## Wind and a diesel, made from numbers. Both close on themselves.
func _sounds() -> void:
	# The headless opening skips audio. Only allocate these nodes when
	# the set will attach them and own their lifetime.
	_wind = AudioStreamPlayer.new()
	_motor = AudioStreamPlayer.new()
	_score = AudioStreamPlayer.new()
	_wind.stream = _loop(4.0, func(i: int, n: int, was: PackedFloat32Array, r: float) -> float:
		was[0] = lerpf(was[0], r, 0.035)
		was[1] = lerpf(was[1], was[0], 0.12)
		return was[1] * 5.5 * (0.7 + 0.3 * sin(TAU * 2.0 * i / n) * sin(TAU * 3.0 * i / n + 1.0)))
	_motor.stream = _loop(1.0, func(i: int, n: int, was: PackedFloat32Array, r: float) -> float:
		was[0] = lerpf(was[0], r, 0.08)
		var beat := TAU * i / n
		return (sin(beat * 38.0) * 0.32 + sin(beat * 76.0) * 0.18 + sin(beat * 114.0 + 0.6) * 0.10) * (0.8 + 0.2 * sin(beat * 19.0)) + was[0] * 0.5)
	# Three low strings and one that will not agree with them, breathing slowly.
	_score.stream = _loop(12.0, func(i: int, n: int, _was: PackedFloat32Array, _r: float) -> float:
		var t := 12.0 * i / n
		var out := 0.0
		# Whole turns in twelve seconds, so that it closes on itself.
		for v: Array in [[880, 0.30, 0.0], [883, 0.22, 1.0], [1320, 0.16, 2.0], [1398, 0.12, 4.0], [440, 0.34, 0.5]]:
			var swell := 0.55 + 0.45 * sin(TAU * t / 12.0 * (1.0 + fmod(v[2], 2.0)) + v[2])
			var a: float = TAU * v[0] * i / n
			out += (sin(a) + 0.35 * sin(a * 2.0) + 0.16 * sin(a * 3.0)) * v[1] * swell
		# A drum, twice in the loop.
		var beat := fmod(t, 6.0)
		return out * 0.45 + sin(TAU * 46.0 * beat - 3.0 * exp(-14.0 * beat)) * exp(-2.6 * beat) * 0.5)
	for p: AudioStreamPlayer in [_wind, _motor, _score]:
		p.bus = &"World"
		add_child(p)
		p.play()


static func _loop(long: float, wave: Callable) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * long)
	var over := rate / 4
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var was := PackedFloat32Array([0.0, 0.0])
	var raw := PackedFloat32Array()
	for i in n + over: raw.append(wave.call(i, n, was, rng.randf_range(-1.0, 1.0)))
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		# The end runs over into the beginning.
		var v := raw[i] if i >= over else lerpf(raw[n + i], raw[i], float(i) / over)
		data.encode_s16(i * 2, int(clampf(v, -0.98, 0.98) * 32000.0))
	var out := AudioStreamWAV.new()
	out.format = AudioStreamWAV.FORMAT_16_BITS
	out.mix_rate = rate
	out.data = data
	out.loop_mode = AudioStreamWAV.LOOP_FORWARD
	out.loop_end = n
	return out
