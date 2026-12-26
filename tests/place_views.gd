extends SceneTree
## Draws any place, without the game.
##   tools/godot.sh --fixed-fps 60 --audio-driver Dummy --script res://tests/place_views.gd -- OUT place=border [Low] [size=960x540] view[@hour] ...
## A view is a name of VIEWS or six numbers and the degrees of the lens: x,y,z,to x,to y,to z,fov

const Places := preload("res://places/places.gd")
const VIEWS := {
	"capital": {
		"avenue": [Vector3(3, 1.7, 86), Vector3(-1, 6, 8), 62.0], "avenue_gate": [Vector3(4, 1.7, 196), Vector3(0, 6, 100), 64.0], "crossing": [Vector3(-40, 1.7, 9), Vector3(30, 5, 7), 64.0],
		"palace": [Vector3(-26, 1.8, -84), Vector3(8, 12, -142), 66.0], "steward": [Vector3(-196, 1.7, -116), Vector3(-196, 4, -146), 66.0], "steward_garden": [Vector3(-212, 1.7, -204), Vector3(-186, 2.5, -230), 70.0],
		"archive": [Vector3(-190, 1.7, -78), Vector3(-174, 5, -94), 70.0], "archive_in": [Vector3(-168.6, 2.8, -90.2), Vector3(-184, 2.2, -94.6), 78.0], "opera": [Vector3(52, 1.7, 77), Vector3(60, 4, 52), 68.0], "opera_top": [Vector3(37.4, 4.6, 62), Vector3(60, 2.5, 54), 68.0],
		"west_market": [Vector3(-93, 1.7, 86), Vector3(-90, 2.6, 50), 68.0], "canal": [Vector3(92, 1.7, 142), Vector3(104, 3, 190), 66.0], "canal_boat": [Vector3(100, -0.2, 150), Vector3(100, 5, 228), 66.0],
		"reeds": [Vector3(-160, 1.7, 160), Vector3(-120, 5, 159.6), 66.0], "reeds_over": [Vector3(-163, 8.3, 154.4), Vector3(-120, 5.6, 172), 68.0], "reeds_square": [Vector3(-226, 1.7, 142), Vector3(-196, 3, 154), 66.0],
		"harbour": [Vector3(-12, 1.7, 291), Vector3(-90, 4, 300), 66.0], "ships": [Vector3(-34, 1.7, 322), Vector3(-6, 9, 228), 66.0], "piers": [Vector3(70, 1.7, 296), Vector3(38, 3, 318), 66.0], "bridge": [Vector3(-240, 1.8, 374), Vector3(-120, 8, 230), 62.0],
		"reed_hill": [Vector3(92, 23.3, 481), Vector3(20, 0, 150), 56.0], "high": [Vector3(0, 21, 60), Vector3(-60, 2, -150), 66.0], "wall": [Vector3(-99, 11.7, 229.2), Vector3(-60, 0, 310), 66.0], "roofs": [Vector3(-34, 7.4, 173), Vector3(-10, 14, 20), 60.0],
		"great_court": [Vector3(-26, 1.8, -152), Vector3(6, 9, -222), 68.0], "throne_in": [Vector3(6, 6.4, -217.6), Vector3(-3, 6.4, -225), 72.0], "inner_court": [Vector3(-30, 1.8, -282.6), Vector3(0, 4, -262), 70.0], "audience": [Vector3(5, 3.2, -266.4), Vector3(-2, 2.8, -274), 74.0], "emperor_rooms": [Vector3(3.4, 3.2, -292), Vector3(-9, 2.6, -299), 76.0],
		"kitchens": [Vector3(-72, 1.7, -238), Vector3(-96, 3, -214), 70.0], "drain": [Vector3(-136, -0.7, -233.8), Vector3(-120, -0.8, -233.8), 66.0], "drain_pool": [Vector3(-94, -0.5, -234), Vector3(-80, 0.6, -233), 66.0], "stores": [Vector3(-68, 1.7, -160), Vector3(-108, 4, -180), 68.0], "ladies": [Vector3(-70, 1.7, -268), Vector3(-98, 3, -294), 68.0],
		"treasury": [Vector3(76, 1.7, -235), Vector3(96, 5, -254), 68.0], "guards": [Vector3(68, 1.7, -152), Vector3(100, 3, -188), 68.0], "lane": [Vector3(-60.5, 1.7, -200), Vector3(-60.5, 3, -260), 62.0], "palace_garden": [Vector3(-8, 1.7, -326), Vector3(-44, 3, -314), 68.0], "tower": [Vector3(66, 1.7, -266), Vector3(97, 13, -293), 72.0],
		"sky": [Vector3(92.4, 25.7, -287.8), Vector3(10, 4, -40), 70.0], "palace_roofs": [Vector3(56.6, 7.6, -156), Vector3(10, 8, -250), 68.0], "north_gate": [Vector3(-14, 1.8, -368), Vector3(2, 8, -334), 66.0],
		"above": [Vector3(-10, 210, 470), Vector3(0, 0, 60), 62.0], "road": [Vector3(336, 2.2, 14), Vector3(240, 8, 6), 54.0]},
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
		elif a.begins_with("plain="): site.plain_from = a.trim_prefix("plain=").to_float()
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
		var info := func(what: int) -> int: return RenderingServer.get_rendering_info(what)
		print("drawn %s  %d draws  %.2f M triangles  %d MB on the card" % [a, info.call(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), info.call(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, info.call(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576])
	quit()
