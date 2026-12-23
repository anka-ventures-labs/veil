extends SceneTree
## Draws the town from named places at given hours, without a window.
##   tools/godot.sh --script res://tests/world_views.gd -- OUT [view@hour ...]
const Capture := preload("res://addons/anka_world/lab/capture.gd")
const Pace := preload("res://addons/anka_world/lab/pace.gd")
# eye, target, field of view
const VIEWS := {
	"tower": [Vector3(75, 9.65, 0.4), Vector3(-40, 5, 0), 62.0],
	"market": [Vector3(44, 1.65, 1.2), Vector3(0, 3.4, 0), 68.0],
	"avenue": [Vector3(2.5, 1.65, 40), Vector3(0, 4.5, 0), 65.0],
	"palace": [Vector3(3, 1.65, -48), Vector3(0, 6, -114), 62.0],
	"court": [Vector3(-14, 1.65, -76), Vector3(4, 7, -114), 66.0],
	"temple": [Vector3(-68, 1.7, 3), Vector3(-96, 14, -1), 75.0],
	"canal": [Vector3(-28, 1.6, 98), Vector3(4, 0, 89), 65.0],
	"alley": [Vector3(38, 1.65, 52), Vector3(10, 1.6, 51.6), 65.0],
	"yard": [Vector3(31, 1.65, -24), Vector3(30, 2.2, -36), 72.0],
	"wall": [Vector3(148.5, 11.7, 60), Vector3(80, 0, -20), 65.0],
	"above": [Vector3(110, 85, 150), Vector3(-5, 0, 0), 55.0],
	"smoke": [Vector3(40, 3, 50), Vector3(40, 7, 30), 65.0],
	"archive": [Vector3(-96, 1.65, -74), Vector3(-116, 2.5, -90), 68.0],
	"barracks": [Vector3(82, 1.65, -92), Vector3(112, 2.5, -112), 68.0],
	"garden": [Vector3(-90, 1.65, 71), Vector3(-116, 2.0, 62), 65.0],
	"moat": [Vector3(26, 11.7, 171), Vector3(90, 0, 215), 70.0],
	"yamen_in": [Vector3(-42, 2.5, 31), Vector3(-42, 2.0, 24), 75.0],
	"mansion_in": [Vector3(108, 2.2, 28.5), Vector3(107, 1.6, 22), 78.0],
	"teahouse_in": [Vector3(14, 2.1, 103.5), Vector3(24, 1.5, 106), 75.0],
	"throne_in": [Vector3(4, 6.4, -109.6), Vector3(0, 7.4, -118), 72.0],
	"gate": [Vector3(6, 1.65, 120), Vector3(0, 7, 170), 62.0],
	"shelter": [Vector3(-104, 1.65, 128), Vector3(-110, 1.2, 120), 65.0],
	"ground": [Vector3(8, 1.65, 22), Vector3(2, 0, 16), 65.0],
}


func _initialize() -> void: call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var began := Time.get_ticks_msec()
	var world: Node3D = load("res://world/world.gd").new()
	root.add_child(world)
	world.set_process(false)
	world.set_quality("High")
	print("built in %d ms, missing %s" % [Time.get_ticks_msec() - began, [world.city.missing, world.dressing.missing]])
	var target := Capture.attach(root)
	var camera := Camera3D.new()
	camera.near = 0.08
	camera.far = 16000.0
	target.add_child(camera)
	camera.make_current()
	world.camera = camera
	for a in args.slice(1):
		if a.begins_with("--"): continue
		var view: Array = VIEWS[a.get_slice("@", 0)]
		world.hour = a.get_slice("@", 1).to_float() if "@" in a else 16.4
		camera.fov = view[2]
		camera.look_at_from_position(view[0], view[1])
		for i in 70:
			_step(world)
			await Capture.draw(self)
		var image := target.get_texture().get_image()
		image.save_png("%s/%s_%s.png" % [out, a.get_slice("@", 0), a.get_slice("@", 1) if "@" in a else "x"])
		if "--pace" in args:
			var pace := await Pace.measure(self, _step.bind(world), 50)
			print("%s: mean %.1f ms, p95 %.1f, %d draws, %.2f M triangles, %d MB video" % [a, pace.mean, pace.p95,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576])
	world.free()
	for i in 3: await process_frame
	quit()


func _step(world: Node3D) -> void: world.show_now(1.0 / 60.0)
