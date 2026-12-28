extends Node3D
## The wind that came for Chalk Two. Pairs with the western wall in
## the opening. The player can walk into it, leave it or circle it.
const Gust := preload("res://game/sets/road_dust.gdshader")
const Props := preload("res://game/sets/props.gd")
var sheets: Array[ShaderMaterial] = []
var lamps: Array[OmniLight3D] = []
var world: Node3D

func arrive(w: Node3D) -> void:
	world = w
	var pos: Vector3 = w.place("storm_field").at
	global_position = pos
	var way: Vector3 = w.place("farm_gate").at-pos
	rotation.y = atan2(way.x,way.z)
	for i in 3:
		var sheet := MeshInstance3D.new()
		var surface := QuadMesh.new()
		surface.size = [Vector2(61,30),Vector2(52,24),Vector2(59,25)][i]
		var m := ShaderMaterial.new()
		m.shader = Gust
		m.render_priority = i
		m.set_shader_parameter("layer",float(i))
		m.set_shader_parameter("metres",surface.size)
		sheets.append(m)
		sheet.mesh = surface
		sheet.material_override = m
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sheet)
		sheet.position = Vector3(0,surface.size.y*.315,[-1.7,1.38,5.91][i])
		sheet.rotation.y = [0.,.208,-.125][i]
	for side:float in [-1.,1.]:
		lamps.append(Props.lamp(self,Vector3(.77*side,1.2,-1.12),"ffe4a5",6.4,.83))

func _process(_dt: float) -> void:
	if not visible or not is_instance_valid(world): return
	var light: float = 1.0 - world.night
	for m in sheets: m.set_shader_parameter("daylight", light)
	for l in lamps: l.light_energy = lerpf(.59,1.54,light)
