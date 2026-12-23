extends SceneTree
## What a street full of people costs: 70 alive, about 25 on screen, levels
## and distances as the game sets them (game/main.gd).
##   tools/godot.sh --script res://tests/people_cost.gd [-- 4x] [OUT.png]
## Anti-aliasing is 2x, as the game has it on medium and high; 4x is for ultra.
const Person := preload("res://people/person.gd")
const Daylight := preload("res://world/daylight.gd")
const Capture := preload("res://addons/anka_world/lab/capture.gd")
const ROLES := ["townsman", "townswoman", "trader", "farmer", "servant", "elder", "merchant", "townsman", "townswoman", "guard", "monk"]
var sky := Daylight.new()
var target: SubViewport
var camera := Camera3D.new()
var crowd: Array[Node3D] = []

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var best := args.has("4x")
	root.msaa_3d = Viewport.MSAA_4X if best else Viewport.MSAA_2X
	root.add_child(sky)
	sky.setup()
	target = Capture.attach(root)
	target.msaa_3d = root.msaa_3d
	target.add_child(camera)
	target.size = Vector2i(1920, 1200)
	camera.current = true
	camera.fov = 64; camera.far = 600
	camera.look_at_from_position(Vector3(0, 1.65, 0), Vector3(0, 1.5, -10))
	RenderingServer.viewport_set_measure_render_time(target.get_viewport_rid(), true)
	var floor_ := MeshInstance3D.new()
	var plane := PlaneMesh.new(); plane.size = Vector2(300, 300)
	floor_.mesh = plane
	root.add_child(floor_)
	var rng := RandomNumberGenerator.new(); rng.seed = 9
	var t0 := Time.get_ticks_usec()
	for i in 70:
		var p := Person.create(ROLES[i % ROLES.size()], i)
		root.add_child(p)
		p.set_process(false)
		if ROLES[i % ROLES.size()] == "guard": p.hold("spear")
		var seen := i < 25
		var far := (2.5 + 60.0 * pow(i / 25.0, 1.8)) if seen else rng.randf_range(6, 90)
		var a := rng.randf_range(-0.5, 0.5) if seen else rng.randf_range(1.1, TAU - 1.1)
		p.position = Vector3(sin(a) * far, 0, -cos(a) * far)
		p.rotation.y = rng.randf() * TAU
		if i % 4 != 0: p.move(-p.global_basis.z * rng.randf_range(0.8, 1.6))
		p.look_at_point(camera.position if i % 3 == 0 else null)
		p.detail(0 if far < 22 else (1 if far < 70 else 2))
		crowd.append(p)
	print("made 70 in %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	sky.show_time(14.6 / 24.0, 40.0, 1.0, 1.0)
	for i in 40: await frame()
	var got := []
	# The engine has no GPU clock on Metal. A frame of nothing but this is
	# bound by the slower side, so full size with people less without is the
	# best figure to be had. The tiny picture was meant to show what is not
	# pixels, but it swings by more than a millisecond either way (even below
	# nought) as the GPU changes speed: do not quote it.
	for turn in 8:
		var shown := turn % 2 == 0
		target.size = Vector2i(1920, 1200) if turn < 4 else Vector2i(192, 120)
		for p in crowd: p.visible = shown
		for i in 10: await frame()
		var sum := [0.0, 0.0, 0.0, 0.0]
		for i in 90:
			var f: Array = await frame()
			for k in 4: sum[k] += f[k] / 90.0
		got.append(sum)
		print("%s  scripts and motion %.2f ms  whole draw %.2f ms  render cpu %.2f ms  gpu %.2f ms  objects %d  draws %d  triangles %d" % (["people " if shown else "nobody "] + sum + [
			info(RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME), info(RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), info(RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)]))
	var more := func(i: int, k: int) -> float: return (got[i][k] + got[i + 2][k] - got[i + 1][k] - got[i + 3][k]) / 2
	print("people cost at %s: scripts and motion %.2f ms, whole draw %.2f ms at 1920x1200 and %.2f ms at 192x120, of it submitting %.2f ms" % ["4x" if best else "2x", more.call(0, 0), more.call(0, 1), more.call(4, 1), more.call(0, 2)])
	target.size = Vector2i(1920, 1200)
	if args.size() > 0 and args[-1].ends_with(".png"):
		for p in crowd: p.visible = true
		for i in 4: await frame()
		target.get_texture().get_image().save_png(args[-1])
	quit()

func info(what: int) -> int:
	return RenderingServer.viewport_get_render_info(target.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, what) + RenderingServer.viewport_get_render_info(target.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, what)

func frame() -> Array:
	var a := Time.get_ticks_usec()
	for p in crowd:
		if p.visible: p.position += p._velocity * 0.0001; p._process(1.0 / 60)
	var b := Time.get_ticks_usec()
	await Capture.draw(self)
	var c := Time.get_ticks_usec()
	var id := target.get_viewport_rid()
	return [(b - a) / 1000.0, (c - b) / 1000.0, RenderingServer.viewport_get_measured_render_time_cpu(id), RenderingServer.viewport_get_measured_render_time_gpu(id)]
