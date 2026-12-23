extends Node3D
## What falls and what rises: rain round the eye, kept off covered ground by a
## height field, and smoke over the roofs when stoves are lit.

const AROUND := 34.0

var rain := GPUParticles3D.new()
var roofs := GPUParticlesCollisionHeightField3D.new()
var _smoke: Array[GPUParticles3D] = []
var _haze := StandardMaterial3D.new()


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
	streak.size = Vector2(0.006, 0.17)
	var water := StandardMaterial3D.new()
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.albedo_color = Color(0.75, 0.8, 0.88, 0.2)
	water.roughness = 0.1
	water.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	water.cull_mode = BaseMaterial3D.CULL_DISABLED
	streak.material = water
	rain.amount = 5000
	rain.lifetime = 2.4
	rain.process_material = fall
	rain.draw_pass_1 = streak
	rain.visibility_aabb = AABB(Vector3(-AROUND, -20, -AROUND), Vector3(AROUND, 24, AROUND) * 2.0)
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.emitting = false
	add_child(rain)
	roofs.size = Vector3(AROUND * 1.3, 40.0, AROUND * 1.3)
	roofs.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_512
	roofs.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
	roofs.visible = false
	add_child(roofs)


## Stove flues. at: just over a roof ridge.
func add_smoke(at: Vector3, seed_value: int) -> void:
	if _smoke.is_empty(): _dress_smoke()
	var node := GPUParticles3D.new()
	node.amount = 22
	node.lifetime = 11.0
	node.preprocess = 11.0
	node.use_fixed_seed = true
	node.seed = seed_value
	node.position = at
	node.draw_pass_1 = _smoke[0].draw_pass_1 if _smoke else _puff()
	node.process_material = _smoke[0].process_material if _smoke else _rise()
	node.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(22, 14, 14))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 170.0
	node.visibility_range_end_margin = 30.0
	node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(node)
	_smoke.append(node)


func update(eye: Vector3, amount: float, stoves: float) -> void:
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
	for node in _smoke:
		node.visible = stoves > 0.05
		node.amount_ratio = clampf(stoves, 0.1, 1.0)


func _dress_smoke() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	var size := 128
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var d := Vector2(x - size * 0.5, y - size * 0.5).length() / (size * 0.5)
			var n := noise.get_noise_2d(x * 2.2, y * 2.2) * 0.5 + 0.5
			image.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - smoothstep(0.15, 1.0, d)) * smoothstep(0.25, 0.75, n + 0.2 * (1.0 - d)), 0, 1)))
	image.generate_mipmaps()
	_haze.albedo_texture = ImageTexture.create_from_image(image)
	_haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_haze.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_haze.billboard_keep_scale = true
	_haze.vertex_color_use_as_albedo = true
	_haze.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	_haze.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	_haze.albedo_color = Color(0.9, 0.9, 0.93)
	_haze.proximity_fade_enabled = true
	_haze.proximity_fade_distance = 1.2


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
