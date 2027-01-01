extends Node3D
## What falls and what rises: rain round the eye, kept off covered ground by a
## height field, and smoke over the roofs when stoves are lit.

const AROUND := 34.0
const Mobile := preload("res://game/mobile.gd")

var rain := GPUParticles3D.new()
var roofs := GPUParticlesCollisionHeightField3D.new()
var _smoke: Array[GPUParticles3D] = []
var _haze := StandardMaterial3D.new()
var _sand: GPUParticles3D
var _smoke_range := 110.0
var _smoke_eye := Vector3.INF
var _smoke_stoves := -1.0


func setup() -> void:
	# Drops of 1 to 2 mm fall at 4 to 6.5 m/s (Gunn and Kinzer 1949) and draw a
	# streak of 6.5 cm in a hundredth of a second.
	var fall := ParticleProcessMaterial.new()
	fall.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	fall.emission_box_extents = Vector3(AROUND * 0.5, 1.0, AROUND * 0.5)
	fall.direction = Vector3(0.12, -1, 0.05)
	fall.spread = 2.0
	fall.initial_velocity_min = 5.0
	fall.initial_velocity_max = 6.8
	fall.gravity = Vector3.ZERO
	fall.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	var streak := QuadMesh.new()
	streak.size = Vector2(0.007, 0.2)
	var water := StandardMaterial3D.new()
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.albedo_color = Color(0.8, 0.84, 0.9, 0.3)
	water.roughness = 0.1
	water.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	water.cull_mode = BaseMaterial3D.CULL_DISABLED
	streak.material = water
	rain.amount = 3500
	rain.lifetime = 2.4
	rain.process_material = fall
	rain.draw_pass_1 = streak
	rain.visibility_aabb = AABB(Vector3(-AROUND, -20, -AROUND), Vector3(AROUND, 24, AROUND) * 2.0)
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	rain.emitting = false
	add_child(rain)
	roofs.size = Vector3(AROUND * 1.3, 40.0, AROUND * 1.3)
	roofs.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_256
	roofs.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
	roofs.visible = false
	add_child(roofs)


## Stove flues. at: just over a roof ridge.
func add_smoke(at: Vector3, seed_value: int) -> void:
	if _smoke.is_empty(): _dress_smoke()
	var node := GPUParticles3D.new()
	node.amount = 14
	node.lifetime = 11.0
	node.preprocess = 11.0
	node.use_fixed_seed = true
	node.seed = seed_value
	node.position = at
	node.draw_pass_1 = _smoke[0].draw_pass_1 if _smoke else _puff()
	node.process_material = _smoke[0].process_material if _smoke else _rise()
	node.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(22, 14, 14))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.visibility_range_end = _smoke_range
	node.visibility_range_end_margin = 20.0
	node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	node.emitting = false
	node.visible = false
	add_child(node)
	_smoke.append(node)


## Veils of sand that run along the ground, for places that have it.
func dust(most: float) -> void:
	if most <= 0.0: return
	if _haze.albedo_texture == null: _dress_smoke()
	var veil := _haze.duplicate() as StandardMaterial3D
	veil.albedo_color = Color(0.72, 0.58, 0.42)
	veil.proximity_fade_distance = 2.0
	var quad := QuadMesh.new()
	quad.size = Vector2(3.4, 1.5)
	quad.material = veil
	var run := ParticleProcessMaterial.new()
	run.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	run.emission_box_extents = Vector3(26, 0.5, 26)
	# As the ripples and the crests of the dunes lie: out of the north-west.
	run.direction = Vector3(0.82, 0.03, 0.57)
	run.spread = 6.0
	run.initial_velocity_min = 5.0
	run.initial_velocity_max = 9.0
	run.gravity = Vector3.ZERO
	run.angle_min = -14.0
	run.angle_max = 14.0
	run.scale_min = 0.7
	run.scale_max = 2.4
	run.turbulence_enabled = true
	run.turbulence_noise_strength = 1.2
	run.turbulence_noise_scale = 5.0
	run.turbulence_influence_min = 0.02
	run.turbulence_influence_max = 0.08
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.0))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	fade.add_point(0.3, Color(1, 1, 1, 0.16))
	fade.add_point(0.7, Color(1, 1, 1, 0.12))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	run.color_ramp = ramp
	_sand = GPUParticles3D.new()
	_sand.amount = 90
	_sand.lifetime = 4.0
	_sand.process_material = run
	_sand.draw_pass_1 = quad
	_sand.visibility_aabb = AABB(Vector3(-40, -4, -40), Vector3(100, 10, 100))
	_sand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sand.emitting = false
	add_child(_sand)


func set_quality(level: int) -> void:
	var mobile := Mobile.on()
	rain.amount = ([800, 1400, 2400, 3600] if mobile else [2000, 3500, 6000, 8000])[level]
	roofs.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_256 if (mobile or level < 2) else GPUParticlesCollisionHeightField3D.RESOLUTION_512
	_smoke_range = ([0.0, 48.0, 75.0, 110.0] if mobile else [80.0, 110.0, 145.0, 170.0])[level]
	for node in _smoke:
		node.visibility_range_end = _smoke_range
	_smoke_eye = Vector3.INF


func update(eye: Vector3, amount: float, stoves: float, blowing := 0.0) -> void:
	if _sand:
		_sand.emitting = blowing > 0.08
		_sand.visible = blowing > 0.04
		_sand.amount_ratio = clampf(blowing * 1.2, 0.05, 1.0)
		# Upwind of the eye and by the ground, wherever that is.
		_sand.global_position = Vector3(eye.x - 12.0, eye.y - 1.1, eye.z - 8.0)
	var on := amount > 0.02
	rain.emitting = on
	rain.visible = on
	roofs.visible = on
	rain.amount_ratio = clampf(amount, 0.05, 1.0)
	if on:
		rain.global_position = eye + Vector3(0, 9.0, 0)
		# Moved in steps, for each move draws the roofs again.
		var step := (eye / 6.0).round() * 6.0
		if not roofs.global_position.is_equal_approx(step): roofs.global_position = step
	if _smoke.is_empty(): return
	var stoves_on := stoves > 0.05 and _smoke_range > 0.0
	if _smoke_eye == Vector3.INF or eye.distance_squared_to(_smoke_eye) > 36.0 or absf(stoves - _smoke_stoves) > 0.01 or (not stoves_on and _smoke_stoves > 0.05):
		_smoke_eye = eye
		_smoke_stoves = stoves
		var max_d2 := (_smoke_range + 22.0) * (_smoke_range + 22.0)
		var ratio := clampf(stoves, 0.1, 1.0)
		for node in _smoke:
			var near := stoves_on and eye.distance_squared_to(node.position) <= max_d2
			node.visible = near
			node.emitting = near
			if near: node.amount_ratio = ratio


func _dress_smoke() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	var size := 128
	var half := size * 0.5
	var inv_half := 1.0 / half
	var data := PackedByteArray()
	data.resize(size * size * 4)
	var idx := 0
	for y in size:
		var dy := (y - half) * inv_half
		var dy2 := dy * dy
		var ny := y * 2.2
		for x in size:
			var dx := (x - half) * inv_half
			var d := sqrt(dx * dx + dy2)
			var n := noise.get_noise_2d(x * 2.2, ny) * 0.5 + 0.5
			var a := clampf((1.0 - smoothstep(0.15, 1.0, d)) * smoothstep(0.25, 0.75, n + 0.2 * (1.0 - d)), 0.0, 1.0)
			data[idx] = 255
			data[idx + 1] = 255
			data[idx + 2] = 255
			data[idx + 3] = int(roundf(a * 255.0))
			idx += 4
	var image := Image.create_from_data(size, size, false, Image.FORMAT_RGBA8, data)
	image.generate_mipmaps()
	_haze.albedo_texture = ImageTexture.create_from_image(image)
	_haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_haze.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_haze.billboard_keep_scale = true
	_haze.vertex_color_use_as_albedo = true
	_haze.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	_haze.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	_haze.albedo_color = Color(0.9, 0.9, 0.93)
	# Proximity fade triggers a full-screen depth texture resolve; chimney plumes
	# rise in open air above rooftops where soft depth fade is unneeded.


func _puff() -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	quad.material = _haze
	return quad


func _rise() -> ParticleProcessMaterial:
	var p := ParticleProcessMaterial.new()
	p.direction = Vector3(0.3, 1, 0.1)
	p.spread = 12.0
	p.initial_velocity_min = 0.7
	p.initial_velocity_max = 1.1
	# It cools within a few metres and then goes with the air.
	p.gravity = Vector3(0.09, -0.045, 0.035)
	p.damping_min = 0.02
	p.damping_max = 0.05
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -8.0
	p.angular_velocity_max = 8.0
	p.turbulence_enabled = true
	p.turbulence_noise_strength = 0.35
	p.turbulence_noise_scale = 3.0
	p.turbulence_influence_min = 0.02
	p.turbulence_influence_max = 0.06
	var grow := Curve.new()
	grow.max_value = 6.0
	grow.add_point(Vector2(0, 0.6))
	grow.add_point(Vector2(1, 5.5))
	var size := CurveTexture.new()
	size.curve = grow
	p.scale_curve = size
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.0))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	fade.add_point(0.06, Color(1, 1, 1, 0.42))
	fade.add_point(0.45, Color(1, 1, 1, 0.15))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	p.color_ramp = ramp
	return p
