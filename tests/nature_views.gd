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

func _camera(o: Dictionary, middle: Vector3, far: float) -> void:
	camera.fov = o.get("fov", 40.0)
	var yaw := deg_to_rad(o.get("yaw", 200.0))
	var pitch := deg_to_rad(o.get("pitch", 3.0))
	camera.position = middle + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * far
	camera.position.y = maxf(camera.position.y, 0.3)
	camera.look_at(middle)

## trees:<species_n,...>  in a row; level=1 shows only the middle meshes.
func _trees(names: PackedStringArray, o: Dictionary) -> void:
	const Trees := preload("res://nature/trees.gd")
	_ground("earth", 120.0)
	Trees.samples(4)
	if o.has("gain"): Trees.leaf("all", true).set_shader_parameter("gain", o.gain)
	var x := 0.0
	var tall := 0.0
	var row := Node3D.new()
	stage.add_child(row)
	for n in names:
		var kind := n.get_slice("_", 0)
		var which := int(n.get_slice("_", 1))
		var r := Trees.row(kind, which)
		var node := MeshInstance3D.new()
		node.mesh = Trees.mesh(kind, which, "mid" if o.get("level", 0.0) > 0.0 else "near", "all")
		var wide: float = r.spread * float(o.get("gap", 0.9))
		node.position.x = x + wide * 0.5
		node.rotation.y = deg_to_rad(o.get("turn", 0.0))
		row.add_child(node)
		x += wide
		tall = maxf(tall, r.height)
	var yaw := deg_to_rad(o.get("yaw", 200.0))
	row.rotation.y = yaw
	row.position = Basis(Vector3.UP, yaw) * Vector3(-x * 0.5, 0, 0)
	var fov: float = o.get("fov", 40.0)
	var need := maxf(x * 0.5, tall * 0.56 * 16.0 / 9.0) / (tan(deg_to_rad(fov) * 0.5) * 16.0 / 9.0)
	_camera(o, Vector3(0, tall * float(o.get("at", 0.5)), 0), o.get("dist", need))

func _scene(what: String, o: Dictionary) -> void:
	if what.begins_with("trees:"): _trees(what.trim_prefix("trees:").split(","), o)
	elif what.begins_with("wood"): _wood(o)
	elif what.begins_with("plants:"): _plants(what.trim_prefix("plants:").split(","), o)
	elif what == "far": _swap(o)
	elif what == "hills": _hills(o)
	elif what == "rifle": _rifle(o)

## The country from the wall walk, looking along a bearing.
func _hills(o: Dictionary) -> void:
	const Hills := preload("res://nature/hills.gd")
	var ground: Node3D = load("res://world/ground.gd").new()
	stage.add_child(ground)
	ground.build([])
	var hills := Hills.build()
	stage.add_child(hills)
	hills.bind(day.rig)
	camera.fov = o.get("fov", 55.0)
	camera.far = 20000.0
	camera.position = Vector3(o.get("x", 0.0), o.get("up", 9.0), o.get("z", 0.0))
	camera.rotation = Vector3(deg_to_rad(o.get("pitch", 3.0)), -deg_to_rad(o.get("bearing", 241.0)), 0)

## One species near, middle and photographed, side by side at one distance.
func _swap(o: Dictionary) -> void:
	const Trees := preload("res://nature/trees.gd")
	_ground("earth", 200.0)
	Trees.samples(4)
	var kind: String = Trees.species()[int(o.get("kind", 0))]
	var which := int(o.get("which", 1))
	var r := Trees.row(kind, which)
	var step: float = r.spread * 1.15
	var turn := deg_to_rad(o.get("turn", 0.0))
	for i in 2:
		var node := MeshInstance3D.new()
		node.mesh = Trees.mesh(kind, which, ["near", "mid"][i], "all")
		node.position.x = (i - 1) * step
		node.rotation.y = turn
		stage.add_child(node)
	Trees.far().set_shader_parameter("level_span", Vector4(-2, -1, 1e6, 1e6))
	var card := Trees._many(Trees._card(), [Transform3D(Basis(Vector3.UP, turn), Vector3(step, 0, 0))], [Color(r.layer, r.frame * 0.5, 0.5, Trees.TONE.get(kind, 0.75))])
	card.custom_aabb = AABB(Vector3(-20, 0, -20), Vector3(40, 30, 40))
	stage.add_child(card)
	_camera(o, Vector3(0, r.height * 0.5, 0), o.get("dist", 60.0))

## A mixed wood out to 300 m, as the town would plant it.
func _wood(o: Dictionary) -> void:
	const Trees := preload("res://nature/trees.gd")
	_ground("earth", 400.0)
	Trees.samples(4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var records := []
	var kinds := Trees.species()
	for i in int(o.get("count", 260)):
		var a := rng.randf() * TAU
		var far := sqrt(rng.randf()) * float(o.get("reach", 260.0))
		var kind := kinds[rng.randi() % kinds.size()]
		var at := Vector3(cos(a) * far, 0, sin(a) * far)
		if at.length() < 8.0: continue
		records.append({"kind": kind, "variant": rng.randi_range(1, 3), "at": at, "yaw": rng.randf() * TAU, "scale": rng.randf_range(0.85, 1.1)})
	for i in int(o.get("low", 500)):
		var kind: String = ["grass", "grass_low", "weed", "rosette", "carpet_thin"][rng.randi() % 5]
		records.append({"kind": kind, "at": Vector3(rng.randf_range(-20, 20), 0, rng.randf_range(-20, 20)), "yaw": rng.randf() * TAU, "scale": rng.randf_range(0.7, 1.2)})
	var began := Time.get_ticks_usec()
	Trees.scatter(stage, records)
	print("scattered ", records.size(), " in ", (Time.get_ticks_usec() - began) / 1000, " ms")
	Trees.zoom(o.get("zoom", 1.0))
	_camera(o, Vector3(0, o.get("up", 1.7), 0), 0.01)
	camera.position = Vector3(0, o.get("up", 1.7), 0)
	camera.rotation = Vector3(deg_to_rad(-float(o.get("pitch", 0.0))), deg_to_rad(o.get("yaw", 200.0)), 0)

## Low plants in a row, two of each; creepers against a wall.
func _plants(names: PackedStringArray, o: Dictionary) -> void:
	const Trees := preload("res://nature/trees.gd")
	_ground("earth", 40.0)
	Trees.samples(4)
	var records := []
	var step: float = o.get("step", 0.8)
	var wall := false
	for i in names.size():
		var x := (i - (names.size() - 1) * 0.5) * step
		if names[i].begins_with("creeper"):
			wall = true
			if not o.has("yaw"): o.yaw = 20.0
			records.append({"kind": names[i], "at": Vector3(x, 1.0, 0), "up": Vector3.BACK})
		elif names[i] == "drift":
			var d := Trees.drift()
			stage.add_child(d)
		else:
			for k in int(o.get("many", 1)):
				records.append({"kind": names[i], "at": Vector3(x, 0, 0) + Vector3(sin(k * 9.1), 0, cos(k * 5.3)) * 0.35 * step * signf(k), "yaw": k * 2.1, "scale": 1.0 - 0.07 * k})
	if wall:
		var brick := BoxMesh.new()
		brick.size = Vector3(names.size() * step + 1.0, 3, 0.3)
		var node := MeshInstance3D.new()
		node.mesh = brick
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.55, 0.53, 0.5)
		node.material_override = m
		node.position = Vector3(0, 1.5, -0.15)
		stage.add_child(node)
	Trees.scatter(stage, records)
	_camera(o, Vector3(0, o.get("at", 0.3), 0), o.get("dist", 3.0))

## The rifle level at one metre; low=1 for the light one, bolt= and reload=
## for its moves, bipod=1.
func _rifle(o: Dictionary) -> void:
	const Rifle := preload("res://props/rifle.gd")
	_ground("court", 20.0)
	var it: Node3D = Rifle.low() if o.get("low", 0.0) > 0.0 else Rifle.create()
	it.position.y = 1.0
	stage.add_child(it)
	if it.has_method("cycle"):
		it.cycle(o.get("bolt", 0.0))
		it.reload(o.get("reload", 0.0))
		it.bipod(o.get("bipod", 0.0) > 0.0)
	var case_ := Rifle.spent()
	case_.position = Vector3(0.12, 1.0, 0.0)
	stage.add_child(case_)
	_camera(o, Vector3(0, 1.0 + float(o.get("up", 0.0)), o.get("z", -0.32)), o.get("dist", 1.7))
