extends SceneTree
## Pictures of props, planting, hills and the rifle for looking at.
##   tools/godot.sh --script res://tests/nature_views.gd -- <out dir> <view> [view ...]
## A view is  props:<name,name,...>[@options]  or one of the named scenes in
## _scene(). Options: hour=16.2 lamp=1 dist=3 yaw=20 pitch=10 fov=35 wide=1.2

const Daylight := preload("res://world/daylight.gd")
const Capture := preload("res://addons/anka_world/lab/capture.gd")

var day: Daylight
var stage: Node3D
var camera: Camera3D
var target: SubViewport
var _shown := -1.0

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	root.msaa_3d = Viewport.MSAA_4X
	target = Capture.attach(root)
	target.msaa_3d = Viewport.MSAA_4X
	target.mesh_lod_threshold = 1.0
	day = Daylight.new()
	root.add_child(day)
	day.setup()
	day.environment.ssao_enabled = true
	camera = Camera3D.new()
	target.add_child(camera)
	camera.current = true
	RenderingServer.global_shader_parameter_set("veil_wind", Vector4(0.8, 0.0, 0.35, 1.5))
	var args := OS.get_cmdline_user_args()
	for i in range(1, args.size()):
		var bits := args[i].split("@")
		var options := {}
		if bits.size() > 1:
			for pair in bits[1].split(";"):
				options[pair.get_slice("=", 0)] = float(pair.get_slice("=", 1))
		await _view(args[0], bits[0], options)
	quit()

func _light(hour: float) -> void:
	for i in 4: day.show_time(hour / 24.0, 100.0, 1.0)
	if not is_equal_approx(hour, _shown):
		# The sky is drawn from a table that is itself drawn a frame before,
		# and its probe fills in over several frames.
		_shown = hour
		for k in 3:
			for i in 12: await Capture.draw(self)
			day.show_time(hour / 24.0, 100.0, 1.0)

func _view(folder: String, what: String, o: Dictionary) -> void:
	if stage: stage.free()
	stage = Node3D.new()
	root.add_child(stage)
	await _light(o.get("hour", 15.6))
	var name := what.replace(":", "_").replace(",", "_").left(40) + ("_" + str(int(o.tag)) if o.has("tag") else "")
	if what.begins_with("props:"): _props(what.trim_prefix("props:").split(","), o)
	else: _scene(what, o)
	for i in int(o.get("wait", 14)): await Capture.draw(self)
	var image := target.get_texture().get_image()
	image.save_png("%s/%s.png" % [folder, name])
	print(name, " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

func _ground(slice := "court", half := 40.0) -> void:
	const Materials := preload("res://world/materials.gd")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
		st.set_uv(Vector2(p.x, p.z) * half)
		st.set_uv2(Vector2(Materials.slice(slice), 0))
		st.set_color(Color.WHITE)
		st.set_normal(Vector3.UP)
		st.add_vertex(p * half)
	st.generate_tangents()
	var ground := MeshInstance3D.new()
	ground.mesh = st.commit()
	ground.material_override = Materials.surface()
	stage.add_child(ground)

## In a row on the ground, or hung at their hook when they hang.
func _props(names: PackedStringArray, o: Dictionary) -> void:
	const Props := preload("res://props/props.gd")
	_ground()
	var x := 0.0
	var tall := 0.0
	var gap: float = o.get("gap", 0.25)
	var row := Node3D.new()
	stage.add_child(row)
	for n in names:
		var s := Props.size(n)
		var p := Props.make(n)
		var lift: float = o.get("lift", 0.0)
		p.position = Vector3(x + s.x * 0.5, lift, 0)
		p.rotation.y = deg_to_rad(o.get("turn", 0.0))
		row.add_child(p)
		x += s.x + gap
		tall = maxf(tall, s.y + lift)
		if o.get("lamp", 0.0) > 0.0 and Props.table()[n].has("light"):
			var light := OmniLight3D.new()
			light.light_color = Color(1.0, 0.62, 0.3)
			light.light_energy = o.lamp
			light.omni_range = 7.0
			light.shadow_enabled = false
			var at: Array = Props.table()[n].light
			light.position = Vector3(at[0], at[1], at[2])
			p.add_child(light)
	row.position.x = -(x - gap) * 0.5
	if o.get("side", 0.0) > 0.0:
		var key := OmniLight3D.new()
		key.position = Vector3(-1.8, tall + 0.9, 1.8)
		key.light_color = Color(1.0, 0.66, 0.36)
		key.light_energy = o.side
		key.omni_range = 9.0
		key.shadow_enabled = true
		key.light_size = 0.04
		stage.add_child(key)
	camera.fov = o.get("fov", 30.0)
	var wide := maxf((x - gap) * 0.5 + 0.1, tall * 0.55 * 16.0 / 9.0) / float(o.get("zoom", 1.0))
	var far := wide / (tan(deg_to_rad(camera.fov) * 0.5) * 16.0 / 9.0)
	var yaw := deg_to_rad(o.get("yaw", 22.0))
	var pitch := deg_to_rad(o.get("pitch", 12.0))
	var middle := Vector3(o.get("x", 0.0), tall * float(o.get("at", 0.48)), 0)
	camera.position = middle + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * (far + 0.3)
	camera.look_at(middle)

func _scene(_what: String, _o: Dictionary) -> void:
	pass
