extends "res://tests/scene_views.gd"
## The same pictures at 1080p with what a frame of each costs, and after it one
## close-up of everybody in the shot:
##   GODOT --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/squad_views.gd -- OUT world [land=capital] storm#3 ...
## TIME_ONLY=1 before it leaves the close-ups out.
var lens := Camera3D.new()


func _draw(screen: SubViewport, file: String) -> void:
	screen.size = Vector2i(1920, 1080)
	# A short shot would be over before it is measured.
	Engine.time_scale = 0.0
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var id := screen.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(id, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	# Metal does not say what a frame costs the GPU. With nothing to wait for but
	# the GPU itself, the time from picture to picture does.
	var wall := []
	var cpu := []
	var before := Time.get_ticks_usec()
	for k in 150:
		await process_frame
		RenderingServer.force_draw(false)
		var now := Time.get_ticks_usec()
		if k >= 30: wall.append((now - before) / 1000.0)
		before = now
		if k < 30: continue
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(id))
	wall.sort()
	cpu.sort()
	var prims := RenderingServer.viewport_get_render_info(id, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
	print("%s  frame %.2f ms (best tenth %.2f)  cpu %.2f ms  %.2fM primitives" % [file.get_file(), wall[wall.size() / 2], wall[wall.size() / 10], cpu[cpu.size() / 2], prims / 1e6])
	screen.get_texture().get_image().save_png(file)
	if OS.get_environment("TIME_ONLY") == "":
		if not lens.is_inside_tree(): screen.add_child(lens)
		var old := screen.get_camera_3d()
		lens.near = .02
		lens.far = old.far
		lens.environment = old.environment
		lens.attributes = old.attributes
		game.ui.hide()
		for tag: String in game.cinema._cast:
			var c: Dictionary = game.cinema._cast[tag]
			if not c.node.is_visible_in_tree(): continue
			var p: Node3D = c.person
			var top: Transform3D = p._world() * p._bones.get_bone_global_pose(p._b_head)
			var b := top.basis.orthonormalized()
			for side: Array in [["front", Vector3(.10, .02, .60)], ["side", Vector3(.52, .03, .22)]]:
				lens.fov = 30.0
				lens.look_at_from_position(p.head() + b * side[1], p.head() + b * Vector3(0, -.01, 0), b.y)
				lens.make_current()
				for k in 12:
					await process_frame
					RenderingServer.force_draw(false)
				screen.get_texture().get_image().save_png(file.get_basename() + "_%s_%s.png" % [tag, side[0]])
		old.make_current()
		game.ui.show()
	screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	Engine.time_scale = 1.0
