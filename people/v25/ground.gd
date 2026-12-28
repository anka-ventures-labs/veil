extends MultiMeshInstance3D
## Local sky occlusion. A sole contact stays dark in the shade of
## the eaves, even on machines without screen-space ambient occlusion.
## Each cast member adds one transparent draw call, including a fall.
static var pad: PlaneMesh
var count: int = 0
var space: PhysicsDirectSpaceState3D
var ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.DOWN, 1)
var scale_: float = 1.

# Cached parent/skeleton references and bone indices.
var _person: Node3D
var _bones: Skeleton3D
var _b_pelvis: int = -1
var _b_spine2: int = -1
var _b_head: int = -1
var _b_l_foot: int = -1
var _b_r_foot: int = -1
var _b_l_toe: int = -1
var _b_r_toe: int = -1
var _b_l_calf: int = -1
var _b_r_calf: int = -1
var _ready_ids: bool = false

# Raycast height/normal cache for idle flat ground & planted feet (7 slots).
var _last_pos := Vector3.INF
var _idle_valid: bool = false
var _idle_frame: int = -1000
var _idle_normal := Vector3.UP
var _slot_x := PackedFloat32Array([0., 0., 0., 0., 0., 0., 0.])
var _slot_y := PackedFloat32Array([0., 0., 0., 0., 0., 0., 0.])
var _slot_z := PackedFloat32Array([0., 0., 0., 0., 0., 0., 0.])
var _slot_hit_y := PackedFloat32Array([0., 0., 0., 0., 0., 0., 0.])
var _slot_normal := PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
var _slot_hit := PackedByteArray([0, 0, 0, 0, 0, 0, 0])
var _slot_frame := PackedInt32Array([-1000, -1000, -1000, -1000, -1000, -1000, -1000])
var _inv_global := Transform3D.IDENTITY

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

func _bind_person(person: Node3D) -> void:
	_person = person
	_bones = person._bones
	_b_pelvis = person._b_pelvis
	_b_spine2 = person._b_spine2
	_b_head = person._b_head
	_b_l_foot = person._b_l_foot
	_b_r_foot = person._b_r_foot
	_b_l_calf = person._b_l_calf
	_b_r_calf = person._b_r_calf
	_b_l_toe = person._flow.ids["L Toe0"]
	_b_r_toe = person._flow.ids["R Toe0"]
	_ready_ids = true

func _emit_pad(at: Vector3, start: Vector3, up: Vector3, axis: Vector3, radius: Vector2, press: float, free: float, amount: float) -> void:
	var dist: float = maxf(.0, (at - start).dot(up))
	var dim: float = smoothstep(press, free, dist)
	if dim > .98: return
	var a: float = (1. - dim) * amount
	var wide: Vector2 = radius * (scale_ * (1. + dim * .925))
	var side: Vector3 = up.cross(axis)
	var side_sq: float = side.length_squared()
	if side_sq < .0003:
		side = up.cross(Vector3.BACK)
		side_sq = side.length_squared()
	if side_sq > .0: side /= sqrt(side_sq)
	var frame := Basis(side * wide.x, up, side.cross(up) * wide.y)
	var contact := Transform3D(frame, start + .009 * up)
	multimesh.set_instance_transform(count, _inv_global * contact)
	multimesh.set_instance_color(count, Color(.0, .0, .0, a))
	count += 1

func cast(at: Vector3, axis: Vector3, radius: Vector2, press: float, free: float, amount: float) -> void:
	if space == null:
		space = get_world_3d().direct_space_state
	ray.from = at + Vector3.UP * .133
	ray.to = at - Vector3.UP * free
	var floor_ := space.intersect_ray(ray)
	if floor_.is_empty() or (floor_.normal as Vector3).y < .65: return
	_inv_global = global_transform.affine_inverse()
	_emit_pad(at, floor_.position, floor_.normal, axis, radius, press, free, amount)

func _cast_slot(slot: int, at: Vector3, axis: Vector3, radius: Vector2, press: float, free: float, amount: float, use_idle: bool, can_reuse_flat: bool, frame: int) -> void:
	if use_idle and _slot_hit[slot] == 1:
		_emit_pad(at, Vector3(at.x, _slot_hit_y[slot], at.z), _slot_normal[slot], axis, radius, press, free, amount)
		return
	if can_reuse_flat and _slot_hit[slot] == 1 and _slot_normal[slot].y >= .995 and (frame - _slot_frame[slot]) < 15:
		var dx: float = at.x - _slot_x[slot]
		var dz: float = at.z - _slot_z[slot]
		if dx * dx + dz * dz < .0004 and absf(at.y - _slot_y[slot]) < .08:
			_emit_pad(at, Vector3(at.x, _slot_hit_y[slot], at.z), _slot_normal[slot], axis, radius, press, free, amount)
			return
	if space == null:
		space = get_world_3d().direct_space_state
	ray.from = at + Vector3.UP * .133
	ray.to = at - Vector3.UP * free
	var floor_ := space.intersect_ray(ray)
	_slot_x[slot] = at.x
	_slot_y[slot] = at.y
	_slot_z[slot] = at.z
	_slot_frame[slot] = frame
	if floor_.is_empty() or (floor_.normal as Vector3).y < .65:
		_slot_hit[slot] = 0
		return
	var up: Vector3 = floor_.normal
	var start: Vector3 = floor_.position
	_slot_hit[slot] = 1
	_slot_hit_y[slot] = start.y
	_slot_normal[slot] = up
	_emit_pad(at, start, up, axis, radius, press, free, amount)

func _process(_dt: float) -> void:
	var person: Node3D = _person if _ready_ids else get_parent()
	if not person.is_visible_in_tree() or not (person._in_combat or person._v25_body or person._tumble or person.dead):
		visible = false
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		visible = false
		return
	var pos: Vector3 = person.global_position
	var cam_pos: Vector3 = camera.global_position
	var coarse_sq: float = pos.distance_squared_to(cam_pos)
	if coarse_sq > 196.0: # > 14 m coarse pre-check before skeleton pose read
		visible = false
		return
	if person.role != "player" and not person._headless and coarse_sq > 16.0 and not person._seen.is_on_screen():
		visible = false
		return
	if not _ready_ids:
		_bind_person(person)
	var world: Transform3D = person._world()
	var hips: Vector3 = (world * _bones.get_bone_global_pose(_b_pelvis)).origin
	if hips.distance_squared_to(cam_pos) > 144.:
		visible = false
		return
	var frame: int = Engine.get_process_frames()
	var dx: float = pos.x - _last_pos.x
	var dz: float = pos.z - _last_pos.z
	var moved: bool = _last_pos == Vector3.INF or (dx * dx + dz * dz) > .0016 or absf(pos.y - _last_pos.y) > .02
	var active_state: bool = person._in_combat or person._tumble != null or person._act != "" or person.dead or person._pace() > .05 or person.seat.is_valid()
	var use_idle: bool = not active_state and not moved and _idle_valid and _idle_normal.y >= .96 and (frame - _idle_frame) < 60
	var can_reuse_flat: bool = not person._tumble and not person.seat.is_valid()
	if not use_idle:
		space = get_world_3d().direct_space_state
	_inv_global = global_transform.affine_inverse()
	count = 0
	scale_ = person.height / 1.81
	var chest: Vector3 = (world * _bones.get_bone_global_pose(_b_spine2)).origin
	var torso_axis: Vector3 = chest - hips
	# Broad falloff from the torso. As the body drops, separate it
	# into the actual load points so a raised shoulder stays clear.
	_cast_slot(0, hips, torso_axis, Vector2(.406, .488), .15, 1.34, .409, use_idle, can_reuse_flat, frame)
	if chest.y - pos.y < .929:
		_cast_slot(1, chest, torso_axis, Vector2(.373, .461), .18, .91, .593, use_idle, can_reuse_flat, frame)
		var head_pos: Vector3 = world * (_bones.get_bone_global_pose(_b_head) * Vector3(0, 0.085, 0.02))
		_cast_slot(2, head_pos, torso_axis, Vector2(.212, .238), .12, .507, .52, use_idle, can_reuse_flat, frame)
	var l_ankle: Vector3 = (world * _bones.get_bone_global_pose(_b_l_foot)).origin
	var l_toe: Vector3 = (world * _bones.get_bone_global_pose(_b_l_toe)).origin
	_cast_slot(3, l_ankle.lerp(l_toe, .477), l_toe - l_ankle, Vector2(.143, .241), .079, .371, .59, use_idle, can_reuse_flat, frame)
	var l_knee: Vector3 = (world * _bones.get_bone_global_pose(_b_l_calf)).origin
	if l_knee.y - pos.y < .428:
		_cast_slot(4, l_knee, l_ankle - l_knee, Vector2(.171, .296), .108, .408, .453, use_idle, can_reuse_flat, frame)
	var r_ankle: Vector3 = (world * _bones.get_bone_global_pose(_b_r_foot)).origin
	var r_toe: Vector3 = (world * _bones.get_bone_global_pose(_b_r_toe)).origin
	_cast_slot(5, r_ankle.lerp(r_toe, .477), r_toe - r_ankle, Vector2(.143, .241), .079, .371, .59, use_idle, can_reuse_flat, frame)
	var r_knee: Vector3 = (world * _bones.get_bone_global_pose(_b_r_calf)).origin
	if r_knee.y - pos.y < .428:
		_cast_slot(6, r_knee, r_ankle - r_knee, Vector2(.171, .296), .108, .408, .453, use_idle, can_reuse_flat, frame)
	if not use_idle:
		if not active_state and _slot_hit[0] == 1 and _slot_normal[0].y >= .96 and _slot_hit[3] == 1 and _slot_hit[5] == 1:
			_idle_valid = true
			_idle_frame = frame
			_idle_normal = _slot_normal[0]
			_last_pos = pos
		else:
			_idle_valid = false
			if moved: _last_pos = pos
	multimesh.visible_instance_count = count
	visible = count > 0
	space = null
	if person._still and person.dead: set_process(false)
