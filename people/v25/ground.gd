extends MultiMeshInstance3D
## Local sky occlusion. A sole contact stays dark in the shade of
## the eaves, even on machines without screen-space ambient occlusion.
## Each cast member adds one transparent draw call, including a fall.
const Mobile := preload("res://game/mobile.gd")
const Person := preload("res://people/person.gd")
static var pad: PlaneMesh
var count := 0
var _tick := 0
var space: PhysicsDirectSpaceState3D
var ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO,Vector3.DOWN,1)
var scale_ := 1.

static func sheet() -> Mesh:
	if pad: return pad
	var light := Gradient.new()
	light.offsets = PackedFloat32Array([.0,.232,.48,.745,1.])
	light.colors = PackedColorArray([Color.BLACK,Color(.0,.0,.0,.865),Color(.0,.0,.0,.47),Color(.0,.0,.0,.123),Color(.0,.0,.0,.0)])
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(.5,.5)
	tex.fill_to = Vector2(.5,1.)
	tex.gradient = light
	tex.use_hdr = false
	tex.width = 64
	tex.height = 64
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = tex
	mat.disable_receive_shadows = true
	mat.render_priority = -3
	pad = PlaneMesh.new()
	pad.size = Vector2(2.,2.)
	pad.material = mat
	return pad

func _init() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ignore_occlusion_culling = true
	process_priority = 213
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = sheet()
	multimesh.instance_count = 8
	multimesh.visible_instance_count = 0

var _inv_xform := Transform3D.IDENTITY

func cast(at: Vector3, axis: Vector3, radius: Vector2, press: float, free: float, amount: float) -> void:
	ray.from = at + Vector3.UP * .133
	ray.to = at - Vector3.UP * free
	var floor_ := space.intersect_ray(ray)
	if floor_.is_empty() or floor_.normal.y < .65: return
	var up: Vector3 = floor_.normal
	var start: Vector3 = floor_.position
	var dist := maxf(.0, (at-start).dot(up))
	var dim := smoothstep(press,free,dist)
	if dim>.98: return
	var a := (1.-dim)*amount
	var wide := radius * scale_ * (1.+dim*.925)
	var side := up.cross(axis)
	if side.length_squared()<.0003: side = up.cross(Vector3.BACK)
	side = side.normalized()
	var frame := Basis(side*wide.x, up, side.cross(up)*wide.y)
	var contact := Transform3D(frame,start + .009 * up)
	multimesh.set_instance_transform(count,_inv_xform*contact)
	multimesh.set_instance_color(count,Color(.0,.0,.0,a))
	count+=1

func _process(_dt: float) -> void:
	var person := get_parent()
	if Mobile.on():
		if Person.far_anim_mult >= 4:
			visible = false
			return
		_tick += 1
		if ((_tick + person.seed) & 1) != 0 and visible:
			return
	var camera := get_viewport().get_camera_3d()
	if not camera or not person.is_visible_in_tree() or not (person._in_combat or person._v25_body or person._tumble or person.dead):
		visible = false
		return
	var cam_pos := camera.global_position
	if person.global_position.distance_squared_to(cam_pos) > 225.:
		visible = false
		return
	var hips:Vector3 = person.limb("Pelvis")
	var off := hips-cam_pos
	if off.length_squared()>144.:
		visible = false
		return
	var chest:Vector3 = person.limb("Spine2")
	space = get_world_3d().direct_space_state
	_inv_xform = global_transform.affine_inverse()
	count = 0
	scale_ = person.height/1.81
	# Broad falloff from the torso. As the body drops, separate it
	# into the actual load points so a raised shoulder stays clear.
	cast(hips,chest-hips,Vector2(.406,.488),.15,1.34,.409)
	if chest.y-person.global_position.y<.929:
		cast(chest,chest-hips,Vector2(.373,.461),.18,.91,.593)
		cast(person.head(),chest-hips,Vector2(.212,.238),.12,.507,.52)
	var world_xform: Transform3D = person._world()
	for side in ["L","R"]:
		var ankle:Vector3 = person.limb(side+" Foot")
		var toe:Vector3 = world_xform * person._bones.get_bone_global_pose(person._flow.ids[side+" Toe0"]).origin
		cast(ankle.lerp(toe,.477),toe-ankle,Vector2(.143,.241),.079,.371,.59)
		var knee:Vector3 = person.limb(side+" Calf")
		if knee.y-person.global_position.y<.428:
			cast(knee,ankle-knee,Vector2(.171,.296),.108,.408,.453)
	multimesh.visible_instance_count = count
	visible = count>0
	space = null
	if person._still and person.dead:set_process(false)
