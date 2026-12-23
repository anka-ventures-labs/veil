extends SceneTree
## tools/godot.sh --headless --script res://tests/sound_storm.gd [-- SECONDS]
## Everything at once, all over town, at every hour, to shake out crashes, and
## what a frame of it costs.

const Sound := preload("res://sound/sound.gd")
const Yard := preload("res://tests/sound.gd").Yard


func _initialize() -> void:
	_run()


func _run() -> void:
	create_timer(180.0).timeout.connect(quit.bind(1)) # a script error must not hold the lock
	var args := OS.get_cmdline_user_args()
	var seconds := float(args[0]) if args else 40.0
	var world := Yard.new()
	world.plan = JSON.parse_string(FileAccess.get_file_as_string("res://city/plan.json"))
	root.add_child(world)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	var sound := Sound.new()
	root.add_child(sound)
	await process_frame
	sound.setup(world)
	var names: Array = sound.table.cues.keys()
	var start := Time.get_ticks_usec()
	var last := start
	var cost := 0
	var worst := 0
	var frames := 0
	var played := 0
	while last - start < seconds * 1e6:
		await process_frame
		var now := Time.get_ticks_usec()
		var t := (now - start) / 1e6
		var eye := Vector3(sin(t * 0.7) * 150.0, 1.6, cos(t * 0.45) * 150.0)
		world.hour = fposmod(t * 1.7, 24.0)
		world.night = 1.0 if world.hour < 6.0 or world.hour > 19.0 else 0.0
		world.rain = clampf(sin(t * 0.9), 0.0, 1.0)
		world.roof = fposmod(t, 5.0) > 4.0
		camera.position = eye
		if randf() < 0.3:
			sound.play(names.pick_random(), eye + Vector3(randf_range(-30, 30), 0, randf_range(-30, 30)))
			played += 1
		if randf() < 0.01: sound.mood(["calm", "watched", "hunted", "done"].pick_random())
		if randf() < 0.004: sound.stop()
		var before := Time.get_ticks_usec()
		sound.update(Transform3D(Basis(), eye), (now - last) / 1e6)
		var took := Time.get_ticks_usec() - before
		cost += took
		worst = maxi(worst, took)
		frames += 1
		last = now
	print("%d sounds in %d frames, %.2f ms a frame, %.1f ms at worst" % [played, frames, cost / 1000.0 / frames, worst / 1000.0])
	sound.stop()
	sound.queue_free()
	world.queue_free()
	await process_frame
	quit()
