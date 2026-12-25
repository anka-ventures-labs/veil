extends SceneTree
## Draws any place, without the game.
##   tools/godot.sh --fixed-fps 60 --audio-driver Dummy --script res://tests/place_views.gd -- OUT place=border [Low] [size=960x540] view[@hour] ...
## A view is a name of VIEWS or six numbers and the degrees of the lens: x,y,z,to x,to y,to z,fov

const Places := preload("res://places/places.gd")
const VIEWS := {
	"border": {
		"street": [Vector3(20, 1.7, 1.5), Vector3(70, 3.0, -1.0), 68.0], "street_back": [Vector3(60, 1.7, 0.6), Vector3(-10, 7.0, 0), 62.0],
		"road": [Vector3(262, 2.8, 8), Vector3(150, 5.0, 0), 50.0], "arrive": [Vector3(372, 2.4, 12), Vector3(150, 8, 0), 60.0],
		"wall": [Vector3(-60, 10.7, 77.6), Vector3(-100, 3, 0), 72.0], "wall_out": [Vector3(-100, 10.7, 78.4), Vector3(-70, 3, 190), 66.0],
		"bluff": [Vector3(-58, 32.7, -212), Vector3(-60, 0, 0), 62.0], "bluff_town": [Vector3(-58, 32.7, -212), Vector3(60, 0, -20), 60.0], "camel": [Vector3(-34, 20.7, 295), Vector3(-60, 0, 120), 60.0], "tower": [Vector3(288, 24.7, -83), Vector3(120, 0, 10), 55.0],
		"beacon": [Vector3(-233.0, 11.3, -33), Vector3(-100, 0, 0), 68.0], "beacon_foot": [Vector3(-214, 1.9, -22), Vector3(-240, 6, -36), 62.0], "dunes": [Vector3(-222, 2.2, 104), Vector3(-330, 10, 90), 60.0], "dune_top": [Vector3(-300, 16.4, 82), Vector3(-150, 2, 20), 62.0],
		"drill": [Vector3(-54, 1.7, 12), Vector3(-110, 4, 44), 68.0], "headquarters": [Vector3(-84, 1.7, -3), Vector3(-84, 4, -40), 62.0], "hq_court": [Vector3(-68, 1.7, -14), Vector3(-90, 4, -44), 72.0], "prison": [Vector3(-125, 1.7, -24), Vector3(-134, 2, -50), 66.0], "cells": [Vector3(-133.5, 1.75, -46.8), Vector3(-126, 1.2, -53), 80.0],
		"inn": [Vector3(126, 1.7, 36), Vector3(108, 2.5, 72), 72.0], "inn_gate": [Vector3(117, 1.7, 12), Vector3(117, 3, 40), 66.0], "homes": [Vector3(61, 1.7, -58), Vector3(20, 2, -60), 66.0], "smithy": [Vector3(12, 1.7, 21), Vector3(5, 1.4, 33), 62.0], "shrine": [Vector3(113, 1.7, -24), Vector3(113, 5, -72), 60.0],
		"camp": [Vector3(-146, 1.8, 141), Vector3(-90, 1, 176), 66.0], "camp_lane": [Vector3(-104, 1.8, 163), Vector3(-60, 1, 164), 66.0], "gate": [Vector3(178, 1.8, 6), Vector3(150, 4, 0), 62.0], "west": [Vector3(-206, 2, 60), Vector3(-160, 7, 0), 66.0], "square": [Vector3(14, 1.7, 6), Vector3(-10, 7, -4), 72.0],
		"room": [Vector3(97.4, 1.75, 49.4), Vector3(96, 0.9, 44), 82.0], "roofs": [Vector3(48.6, 4.6, -86), Vector3(-10, 5, -40), 66.0], "above": [Vector3(210, 120, 210), Vector3(-10, 0, 10), 60.0], "river": [Vector3(224, 0.6, 60), Vector3(222, 0, -60), 62.0], "south": [Vector3(60, 12, 100), Vector3(20, 40, 900), 62.0]},
}


func _initialize() -> void: call_deferred("_run")


func _run() -> void:
	var args := Array(OS.get_cmdline_user_args())
	var out: String = args.pop_front()
	var site: Dictionary = Places.row(Places.first())
	var tier := "Medium"
	var size := Vector2i(960, 540)
	for a: String in args.duplicate():
		if a.begins_with("place="): site = Places.row(a.trim_prefix("place="))
		elif a in ["Low", "Medium", "High", "Ultra"]: tier = a
		elif a.begins_with("size="): size = Vector2i(a.get_slice("=", 1).get_slice("x", 0).to_int(), a.get_slice("x", 1).to_int())
		else: continue
		args.erase(a)
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false
	var screen := SubViewport.new()
	screen.size = size
	screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	screen.msaa_3d = Viewport.MSAA_4X if tier != "Low" else Viewport.MSAA_DISABLED
	root.add_child(screen)
	var world: Node3D = load("res://world/world.gd").new()
	world.site = site
	screen.add_child(world)
	world.set_process(false)
	world.set_quality(tier)
	print("missing %s" % [[world.city.missing, world.dressing.missing]])
	var camera := Camera3D.new()
	camera.near = 0.08
	camera.far = 40000.0
	screen.add_child(camera)
	camera.make_current()
	world.camera = camera
	for a: String in args:
		var name_ := a.get_slice("@", 0)
		var view: Array = VIEWS.get(site.id, {}).get(name_, [])
		if view.is_empty():
			var n := name_.split_floats(",")
			view = [Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5]), n[6]]
			name_ = "view_%d_%d" % [n[0], n[2]]
		world.hour = a.get_slice("@", 1).to_float() if "@" in a else 10.0
		world.day = 0
		camera.fov = view[2]
		# A height of an eye is over the ground, that of a ledge or a wall over the sea of streets.
		var from: Vector3 = view[0]
		if from.y < 3.0: from.y += maxf(0.0, world.country.height(from.x, from.z))
		camera.look_at_from_position(from, view[1])
		screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		# The field of open sky is resolved over some frames, and so is the sky.
		for i in 10:
			world.show_now(1.0 if i == 0 else 0.016)
			await process_frame
			RenderingServer.force_draw(false)
		screen.get_texture().get_image().save_png("%s/%s_%s.png" % [out, name_, a.get_slice("@", 1) if "@" in a else "10"])
		screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
		print("drawn ", a, "  ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
