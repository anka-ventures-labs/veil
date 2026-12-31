extends "res://tests/sound.gd"
## tools/godot.sh --headless --script res://tests/sound_town.gd [-- FOLDER]
## The same ears in the real town: does the sound find its walls, roofs, lamps
## and places in the world the game is played in?

const World := preload("res://world/world.gd")


class Game extends Node:
	var world: Node3D


var _wall_start := 0


func _check_watchdog() -> void:
	if Time.get_ticks_msec() - _wall_start > 180000:
		printerr("FAILED: wall-time watchdog exceeded 180 s")
		_cleanup()
		quit(1)


func _cleanup() -> void:
	if sound != null and is_instance_valid(sound): sound.stop()
	for i in range(AudioServer.get_bus_effect_count(0) - 1, -1, -1):
		if AudioServer.get_bus_effect(0, i) == capture:
			AudioServer.remove_bus_effect(0, i)
	if sound != null and is_instance_valid(sound): sound.queue_free()
	if world != null and is_instance_valid(world): world.queue_free()
	if camera != null and is_instance_valid(camera): camera.queue_free()


func _run() -> void:
	_wall_start = Time.get_ticks_msec()
	process_frame.connect(_check_watchdog)
	var args := OS.get_cmdline_user_args()
	if args: folder = args[0]
	world = World.new()
	var game := Game.new()
	game.world = world
	root.add_child(game)
	game.add_child(world)
	camera = Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	sound = Sound.new()
	game.add_child(sound)
	for i in 6: await process_frame
	await physics_frame
	check(sound.world == world, "it does not find the world by itself")
	capture.buffer_length = 12.0
	AudioServer.add_bus_effect(0, capture)
	var town: Node = sound.town
	print("%d places with a sound, %d callers, %d trees" % [town._sources.size(), town._calls.size(), town._trees.size()])
	for c: Dictionary in town._calls: check(c.has("roams") or c.get("trees", false) or not c.spots.is_empty(), "nowhere for " + c.cue)
	for clip: String in ["hearth", "tavern", "monks", "loom", "water", "pine", "bamboo", "bare"]:
		check(town._sources.any(func(s: Dictionary) -> bool: return s.row.clip == clip), "nowhere for " + clip)
	await _stand("market_11h", 11.0, Vector3(30, 1.6, 0))
	check(sound.town._crowd.level > 0.05, "no crowd in the market")
	check(sound.town._around["town"].level > 0.05, "no town hum in the market")
	# Exercise the periodic sweep while a bed is playing and a large effect
	# is idle. The next request must read that effect from the still-open bank.
	var hum: AudioStreamPlayer = town._around["town"].player
	var playing := hum.stream
	var idle: AudioStreamWAV = sound.bank.stream("boom_far")
	for clip: String in sound.bank.clips:
		if sound.bank._streams.size() > 48: break
		sound.bank.stream(clip)
	sound._evict_clock = 29.99
	sound.update(camera.global_transform, 0.02)
	check(hum.playing and hum.stream == playing, "the sweep interrupted a playing bed")
	check(not sound.bank._streams.has("boom_far/0"), "idle boom was not evicted")
	var again: AudioStreamWAV = sound.bank.stream("boom_far")
	check(again != idle and again.data == idle.data, "evicted recording did not reload intact")
	await _stand("farm_11h", 11.0, _v(world.place("farm_house").at) + Vector3(0, 1.6, 0))
	check(sound.town._around["town"].level < 0.01, "town hum reaches Stone Ford farm")
	await _stand("dinner_stage", 11.0, Vector3(0, 3000.0, 0))
	check(sound.town._around["town"].level < 0.01 and sound.town._crowd.level < 0.01 and sound.town._around["wind_wall"].level < 0.01, "market or sky wind plays on a floating dinner set")
	await _stand("quay_11h", 11.0, Vector3(10, 1.6, 82))
	check(_heard("water"), "no water at the quay")
	await _stand("teahouse_11h", 11.0, _v(world.place("teahouse").at) + Vector3(0, 1.8, 0))
	check(sound.inside, "the teahouse has no roof")
	check(_heard("tavern"), "nobody talks in the teahouse")
	print("  indoors: ", sound._room, " ", sound._around)
	await _stand("temple_17h", 17.2, _v(world.place("temple_hall").at) + Vector3(0, 1.8, 16))
	check(_heard("monks"), "no monks at the temple")
	await _stand("street_1h", 1.0, Vector3(0, 1.6, -30))
	print("  street: ", sound._room, " ", snappedf(sound.walled, 0.01), " ", sound._around)
	var lit: Array = world.lamps.filter(func(l: Dictionary) -> bool: return world.lanterns.burning(l, 20.0) > 0.5 and l.at.y < 4.0)
	check(not lit.is_empty(), "no lamp burns at eight")
	if lit:
		await _stand("lamp_20h", 20.0, lit[0].at + Vector3(1.0, 0, 0))
		check(_heard("fire"), "a flame is not heard from a metre away")
	for id: String in ["bell", "drum"]:
		sound.stop()
		var made: Dictionary = sound.play("bell" if id == "bell" else "dawn_drum")
		check(made.get("seconds", 0.0) > 1.0, id + " is silent from the middle of town")
		await listen(id + "_from_middle", 2.0, Vector3(0, 1.6, 0))
	print("%d passed, %d failed" % [passed, failed])
	if process_frame.is_connected(_check_watchdog): process_frame.disconnect(_check_watchdog)
	_cleanup()
	if is_instance_valid(game): game.queue_free()
	await process_frame
	quit(1 if failed else 0)


func _v(a: Variant) -> Vector3:
	return a if a is Vector3 else Vector3(a[0], a[1], a[2])


func _stand(name: String, hour: float, at: Vector3) -> void:
	world.hour = hour
	await listen("", 1.5, at)
	await listen(name, 3.0, at)


func _heard(clip: String) -> bool:
	return sound.town._sources.any(func(s: Dictionary) -> bool: return s.row.clip == clip and s.bed != null and s.bed.level > 0.01)
