extends Node3D
## Small things that show what happened: dust, sparks, brass, and the streak a
## bullet leaves in cold air. Without a screen it does nothing.

const Rifle := preload("res://props/rifle.gd")

var quiet := false
var _cases: Array[Dictionary] = []
var _streaks: Array[Dictionary] = []
var _ink := StandardMaterial3D.new()
var _pool: Array[CPUParticles3D] = []
var _next := 0


func _ready() -> void:
	quiet = DisplayServer.get_name() == "headless"
	if quiet: return
	_ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ink.vertex_color_use_as_albedo = true
	_ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 14:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		var quad := QuadMesh.new()
		var m := StandardMaterial3D.new()
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = _puff()
		m.proximity_fade_enabled = true
		m.proximity_fade_distance = 0.3
		quad.material = m
		p.mesh = quad
		add_child(p)
		_pool.append(p)


static func _puff() -> GradientTexture2D:
	var t := GradientTexture2D.new()
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.gradient = Gradient.new()
	t.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	t.width = 64
	t.height = 64
	return t


func _burst(at: Vector3, way: Vector3, count: int, size: float, life: float, speed: float, color: Color, fall: float, spread := 35.0, glow := false) -> void:
	if quiet: return
	var p := _pool[_next % _pool.size()]
	_next += 1
	p.global_position = at
	p.amount = count
	p.lifetime = life
	p.explosiveness = 0.95
	p.direction = way
	p.spread = spread
	p.initial_velocity_min = speed * 0.3
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -fall, 0)
	p.damping_min = speed * 0.8
	p.damping_max = speed * 1.4
	p.scale_amount_min = size * 0.6
	p.scale_amount_max = size * 1.4
	p.color = color
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([color, Color(color, 0.0)])
	p.color_ramp = ramp
	(p.mesh as QuadMesh).material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if glow else BaseMaterial3D.SHADING_MODE_PER_VERTEX
	p.restart()


func dust(at: Vector3, normal: Vector3, much: float) -> void:
	_burst(at, normal, int(14 * much) + 4, 0.22 * much, 1.1, 2.6, Color(0.55, 0.5, 0.44, 0.5), 0.6)


func hit_body(at: Vector3, way: Vector3) -> void:
	_burst(at, way, 8, 0.07, 0.5, 2.4, Color(0.24, 0.03, 0.02, 0.8), 7.0, 25.0)


func spark(at: Vector3, much: float) -> void:
	_burst(at, Vector3.UP, 12, 0.05 * much + 0.02, 0.35, 5.0, Color(1.0, 0.72, 0.36), 6.0, 90.0, true)


func muzzle(at: Vector3, way: Vector3) -> void:
	# What a silencer lets out: a little grey, gone at once.
	_burst(at, way, 5, 0.09, 0.35, 5.0, Color(0.62, 0.63, 0.65, 0.09), -0.3, 9.0)


## A case out of the port, over the right arm, turning as it goes. It lies
## where it lands for as long as anyone would look.
func brass(from: Transform3D, live: bool) -> void:
	if quiet: return
	var node: Node3D = Rifle.spent()
	add_child(node)
	node.global_transform = Transform3D(from.basis * Basis(Vector3.RIGHT, -PI * 0.5), from * Vector3(0.19, -0.13, -0.38))
	var fly := (from.basis.x * 2.2 + from.basis.y * 1.3 + from.basis.z * 0.4) * (0.5 if live else 1.0)
	_cases.append({"node": node, "fly": fly, "spin": Vector3(randf_range(9, 16), randf_range(-6, 6), randf_range(4, 9)), "age": 0.0, "lies": false})


func _fall(dt: float) -> void:
	for c in _cases.duplicate():
		c.age += dt
		if c.age > 20.0:
			_cases.erase(c)
			c.node.queue_free()
		elif not c.lies:
			var was: Vector3 = c.node.global_position
			c.fly.y -= 9.8 * dt
			var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(was, was + c.fly * dt + Vector3.DOWN * 0.01, 1))
			c.node.global_position = hit.position if hit else was + c.fly * dt
			c.node.rotate_object_local(Vector3.RIGHT, c.spin.x * dt)
			c.node.rotate_y(c.spin.y * dt)
			if hit: c.fly = c.fly.bounce(hit.normal) * 0.35
			if hit and c.fly.length() < 0.5:
				c.lies = true
				c.node.global_basis = Basis(Vector3.UP, c.spin.z)
				c.node.global_position += hit.normal * 0.006


func blast(at: Vector3) -> void:
	_burst(at, Vector3.UP, 40, 1.8, 2.6, 8.0, Color(0.32, 0.29, 0.26, 0.75), -0.3, 85.0)
	_burst(at, Vector3.UP, 26, 0.24, 0.4, 16.0, Color(1.0, 0.75, 0.4), 6.0, 90.0, true)
	if quiet: return
	var flash := OmniLight3D.new()
	flash.light_color = Color("ffc58a")
	flash.light_energy = 14.0
	flash.omni_range = 26.0
	add_child(flash)
	flash.global_position = at + Vector3(0, 1, 0)
	var t := create_tween()
	t.tween_property(flash, "light_energy", 0.0, 0.35)
	t.tween_callback(flash.queue_free)


## The streak follows the bullet and hangs for a third of a second.
func trace_begin(shot: Dictionary) -> void:
	if quiet: return
	var node := MeshInstance3D.new()
	node.mesh = ImmediateMesh.new()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_streaks.append({"shot": shot, "from": shot.muzzle, "node": node, "age": 0.0})


func tick(dt: float, eye: Vector3) -> void:
	_fall(dt)
	for s in _streaks.duplicate():
		s.age += dt
		if s.age > 0.45:
			_streaks.erase(s)
			s.node.queue_free()
			continue
		var a: Vector3 = s.from
		var b: Vector3 = s.shot.position
		var mesh: ImmediateMesh = s.node.mesh
		mesh.clear_surfaces()
		if a.distance_to(b) < 0.5: continue
		var across := (b - a).cross(eye + Vector3(0, 0.1, 0) - a).normalized()
		var fade: float = 0.3 * (1.0 - s.age / 0.45)
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _ink)
		for i in 9:
			var k := i / 8.0
			var p := a.lerp(b, k)
			mesh.surface_set_color(Color(0.86, 0.88, 0.92, fade * sin(PI * k)))
			var w := 0.006 + p.distance_to(eye) * 0.0007
			mesh.surface_add_vertex(p - across * w)
			mesh.surface_set_color(Color(0.86, 0.88, 0.92, fade * sin(PI * k)))
			mesh.surface_add_vertex(p + across * w)
		mesh.surface_end()
