extends SceneTree
## Renders the kit to look at.
##   tools/godot.sh --script res://tests/kit_views.gd -- OUT_DIR shot [shot ...]
## A shot is type:view:light[:arg]. Views: eye, near, three, back, close=x,y,z,tx,ty,tz
## Lights: sun, blue. With from=DIR the GLB is read from there, without an import.
const Daylight := preload("res://world/daylight.gd")
const Capture := preload("res://addons/anka_world/lab/capture.gd")
const Mat := preload("res://world/materials.gd")

var sky := Daylight.new()
var target: SubViewport
var camera := Camera3D.new()
var folder := ""
var stage: Node3D
var paper: ShaderMaterial
var world := Node3D.new()
var last := ""

func _initialize():
	run.call_deferred()

func run():
	var args := Array(OS.get_cmdline_user_args())
	var out: String = args.pop_front()
	for a in args.duplicate():
		if a.begins_with("from="): folder = a.trim_prefix("from="); args.erase(a)
	root.msaa_3d = Viewport.MSAA_4X
	root.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	root.add_child(world)
	target = Capture.attach(root)
	target.add_child(camera)
	camera.current = true
	paper = ShaderMaterial.new()
	paper.shader = load("res://world/paper.gdshader")
	# The dry country's clay, for the pieces that stand there.
	if args.has("dry"):
		args.erase("dry")
		Mat.surface().set_shader_parameter("surface_clay", Vector3(1.35, 1.75, 2.75))
	setup_light()
	setup_ground()
	for shot in args:
		await take(shot, out)
	quit()

func setup_light():
	world.add_child(sky)
	sky.setup()

func setup_ground():
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(300, 300); plane.subdivide_width = 4; plane.subdivide_depth = 4
	var a := plane.get_mesh_arrays()
	var uv := PackedVector2Array(); var kind := PackedVector2Array(); var tint := PackedColorArray()
	for v in a[Mesh.ARRAY_VERTEX]:
		uv.append(Vector2(v.x, v.z)); kind.append(Vector2(8, 0)); tint.append(Color(0.72, 0.68, 0.62, 1))
	a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_TEX_UV2] = kind; a[Mesh.ARRAY_COLOR] = tint
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	ground.name = "ground"
	ground.mesh = mesh; ground.material_override = Mat.surface(); ground.position.y = -0.005
	world.add_child(ground)

func bring(type: String) -> Node3D:
	if folder == "": return load("res://art/city/%s.glb" % type).instantiate()
	var doc := GLTFDocument.new(); var state := GLTFState.new()
	doc.append_from_file(folder.path_join(type + ".glb"), state, 8)
	return doc.generate_scene(state)

func read(type: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string((folder if folder != "" else "res://art/city").path_join(type + ".json")))

func put(type: String, at: Vector3, yaw: float) -> Dictionary:
	var node := bring(type)
	stage.add_child(node)
	node.position = at; node.rotation.y = yaw
	for m in node.find_children("*", "MeshInstance3D", true, false):
		if m.name == "solid": m.visible = false; continue
		for i in m.mesh.get_surface_count():
			var name: String = m.mesh.surface_get_material(i).resource_name
			m.set_surface_override_material(i, paper if name == "paper" else Mat.surface())
	var info := read(type)
	for list in ["lanterns", "lamps"]:
		for p in info[list]:
			var light := OmniLight3D.new()
			light.position = Vector3(p[0], p[1], p[2])
			light.light_color = Color(1.0, 0.56, 0.22)
			light.light_energy = 1.5 if list == "lamps" else 1.0
			light.omni_range = 7.0 if list == "lamps" else 9.0
			light.omni_attenuation = 1.6
			light.shadow_enabled = info[list].size() < 4
			light.add_to_group("lamps")
			node.add_child(light)
	return info

func take(shot: String, out: String):
	var parts := shot.split(":")
	var type := parts[0]; var view := parts[1]; var hour := parts[2] if parts.size() > 2 else "sun"
	if stage: stage.free()
	stage = Node3D.new(); world.add_child(stage)
	var info: Dictionary
	if type == "street":
		# Two facing rows of shops, eight metres either side, as on the market street.
		var kinds := parts[3].split(",") if parts.size() > 3 and parts[3] != "" else PackedStringArray(["shop_a", "shop_b", "shop_a_2", "shop_a_3"])
		for s in [-1, 1]:
			var x := -22.0
			for i in 5:
				var kind := kinds[(i + (0 if s < 0 else 2)) % kinds.size()]
				var box := read(kind)
				var wide := roundf((box.high[0] - box.low[0]) * 2) / 2
				info = put(kind, Vector3(x + wide / 2, 0, s * 12.0), 0.0 if s < 0 else PI)
				x += wide + 0.02
		if parts.size() > 4:
			var stalls := ["stall_a", "stall_b", "stall_c"]
			for i in 6: put(stalls[i % 3], Vector3(-14 + i * 5.2, 0, -5.3 if i % 2 == 0 else 5.3), 0.0 if i % 2 == 0 else PI)
	else: info = put(type, Vector3.ZERO, 0.0)
	world.get_node("ground").position.y = -1.1 if type.begins_with("bridge") or type.begins_with("quay") or type == "water_gate" else -0.005
	aim(view, info, type)
	light(hour, info)
	for i in (40 if hour != last else 6):
		light(hour, info)
		await Capture.draw(self)
	last = hour
	var image := target.get_texture().get_image()
	var path := out.path_join("%s_%s_%s.png" % [type, view.get_slice("=", 0) + (str(absi(hash(view)) % 1000) if "=" in view else ""), hour])
	image.save_png(path)
	print(path, "  ", RenderingServer.viewport_get_render_info(target.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))

func light(name: String, info: Dictionary):
	var hour := 14.6
	if name == "blue": hour = 17.42
	if name == "late": hour = 16.2
	if name == "night": hour = 20.0
	# The eye opens up indoors, as world.gd has it.
	var local := 1.0
	for r in info.get("rooms", []):
		if AABB(Vector3(r.at[0], r.at[1], r.at[2]) - Vector3(r.size[0], r.size[1], r.size[2]) * 0.5, Vector3(r.size[0], r.size[1], r.size[2])).has_point(camera.position): local = 0.3
	# Fronts look south in the plan; here they look +Z, which is south as well.
	sky.show_time(hour / 24.0, 40.0, 1.0, local)
	var lit := smoothstep(0.02, 0.3, sky.night)
	for l in get_nodes_in_group("lamps"): l.visible = lit > 0.0

func aim(view: String, info: Dictionary, type: String):
	var lo := Vector3(info.low[0], info.low[1], info.low[2]); var hi := Vector3(info.high[0], info.high[1], info.high[2])
	var w := hi.x - lo.x; var h := hi.y; var front := hi.z
	camera.fov = 55
	var eye := Vector3(w * 0.28, 1.65, front + maxf(6.0, h * 0.95)); var look := Vector3(-w * 0.06, minf(h * 0.42, 8.0), 0)
	if view == "near": eye = Vector3(1.2, 1.65, front + 1.3); look = Vector3(-1.2, 1.9, front - 1.5)
	elif view == "eave": eye = Vector3(0.6, 1.65, front + 0.9); look = Vector3(-1.6, 3.9, front - 0.6)
	elif view == "three": eye = Vector3(w * 0.95, h * 1.05, front + w * 0.8); look = Vector3(0, h * 0.38, 0); camera.fov = 45
	elif view == "back": eye = Vector3(-w * 0.75, 1.65, lo.z - maxf(6.0, h * 0.8)); look = Vector3(0, h * 0.4, 0)
	elif view.begins_with("close="):
		var v := view.trim_prefix("close=").split_floats(",")
		eye = Vector3(v[0], v[1], v[2]); look = Vector3(v[3], v[4], v[5])
	if type == "street" and not view.begins_with("close="): eye = Vector3(17, 1.65, 1.2); look = Vector3(-10, 2.9, -2.0); camera.fov = 58
	camera.global_position = eye
	camera.look_at(look)
	camera.near = 0.05; camera.far = 600
