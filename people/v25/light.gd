extends RefCounted
## Soft bounce on faces and a much warmer backlight for silhouettes.
## Only the cast receives these lights. World shadows stay in place.
const ACTOR_LAYER := 1 << 19
const Mobile := preload("res://game/mobile.gd")
var fill: OmniLight3D
var edge: OmniLight3D
var screen: MeshInstance3D
var lens: ShaderMaterial = ShaderMaterial.new()
var plane:=4.

func disable() -> void:
	if fill:fill.hide()
	if edge:edge.hide()
	if screen:screen.hide()

func mount(camera:Camera3D) -> void:
	var card:=QuadMesh.new()
	card.size=Vector2(2.,2.)
	lens=ShaderMaterial.new()
	lens.shader=preload("res://people/v25/focus.gdshader")
	lens.render_priority=-124
	screen=MeshInstance3D.new()
	screen.mesh=card
	screen.material_override=lens
	screen.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	screen.ignore_occlusion_culling=true
	screen.extra_cull_margin=4.
	screen.position.z=-.4
	camera.add_child(screen)

func light(camera: Camera3D, tint: Color) -> OmniLight3D:
	var source := OmniLight3D.new()
	source.light_color = tint
	source.light_cull_mask = ACTOR_LAYER
	source.omni_range = 10.5
	source.omni_attenuation = .61
	source.light_indirect_energy = 0.
	source.light_specular = .24
	source.shadow_enabled = false
	camera.add_child(source)
	return source

func update(camera: Camera3D, actor: Node3D, stage: Vector3, weight: float, alert: float) -> void:
	if weight <= .001:
		disable()
		return
	if not fill:
		fill = light(camera, Color("daecff"))
		edge = light(camera, Color("ffdaa8"))
	if not Mobile.on():
		if not screen: mount(camera)
		screen.show()
		var distance_m:float=(camera.global_position-actor.global_position-Vector3.UP).dot(camera.global_basis.z)
		# Keep the nearer principal sharp even when looking past a shoulder.
		var nearest:=distance_m
		for other in [camera._framed,camera._watching,camera.game.fight._whom]:
			if not is_instance_valid(other) or not other.up():continue
			var spot:Vector3=other.global_position + Vector3.UP*1.08
			var depth:float=(camera.global_position-spot).dot(camera.global_basis.z)
			if depth>1.08:nearest=minf(nearest,depth)
		plane=lerpf(plane,clampf(distance_m,2.97,6.28),.169)
		lens.set_shader_parameter("sharp",clampf(nearest,1.48,plane))
		lens.set_shader_parameter("distance_m",plane)
		lens.set_shader_parameter("amount",smoothstep(.0,.989,weight))
		lens.set_shader_parameter("beat",alert)
	fill.show()
	edge.show()
	var left := camera.global_basis.x
	var back := left.cross(Vector3.UP).normalized()
	var centre := actor.global_position + Vector3.UP * 1.08
	centre += ((stage - centre)*Vector3(1.,0.,1.)).limit_length(1.)
	fill.global_position = centre + Vector3.UP * 1.886 + back * 3.64 - left * 2.17
	edge.global_position = centre + Vector3.UP * 2.38 - back * 3.93 + left * 1.63
	fill.light_energy = weight * (1.37 + alert * .44)
	edge.light_energy = weight * (2.82 + alert * 1.42)
