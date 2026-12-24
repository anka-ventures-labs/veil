extends "res://tests/scene_views.gd"
## Draws what guides the player: lessons, tracker, marker, small map, cards,
## the controls and the map.
##   tools/godot.sh --fixed-fps 60 --audio-driver Dummy --script res://tests/guide_views.gd -- OUT world Low [name ...]

var _screen: SubViewport
var _names: Array = []
var _dir := ""


func _begin() -> void:
	seed(821)
	var args := OS.get_cmdline_user_args()
	_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	_names = Array(args.slice(1)).filter(func(a: String) -> bool: return a not in ["world", "Low"])
	RenderingServer.render_loop_enabled = false
	_screen = SubViewport.new()
	_screen.size = Vector2i(1280, 720)
	_screen.size_2d_override = Vector2i(1440, 810)
	_screen.size_2d_override_stretch = true
	_screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(_screen)
	game = load("res://main.tscn").instantiate()
	game.greybox = not "world" in args
	game.testing = true
	_screen.add_child(game)
	if "Low" in args:
		game.settings.change("quality", "Low")
		game.settings.apply(_screen, game.world)
	await seconds(0.1)
	if _on("title"):
		await shot("title")
	if _on("farm"):
		await fresh(7.0)
		game.missions.begin("warm_room")
		await seconds(3.0)
		await shot("farm_start")
		game.story.apply(["fact zhou.met", "fact lesson.look", "fact lesson.walk", "fact lesson.marker"])
		var yard: Vector3 = game.spot("farm_yard", [0, 0, 6])
		await put(yard, 0.6)
		await seconds(10.0)
		await shot("farm_yard")
		game.player.yaw += PI
		await seconds(5.0)
		await shot("farm_behind")
	if _on("path"):
		await fresh(9.0)
		game.state.missions.at = {}
		game.missions.begin("mountain_kept")
		game.guide.cards.clear()
		await put(game.ways.nearest(game.spot("farm_yard", [0, 0, 4])))
		await seconds(1.5)
		for i in 26:
			var way: PackedVector3Array = game.guide.route
			var to: Vector3 = way[mini(2, way.size() - 1)]
			for k in range(1, way.size()):
				to = way[k]
				if Vector2(to.x - game.player.global_position.x, to.z - game.player.global_position.z).length() > 3.0: break
			game.player.yaw = atan2(-(to.x - game.player.global_position.x), -(to.z - game.player.global_position.z))
			game.player.wish = Vector2(0, -1)
			await seconds(0.5)
		game.player.wish = Vector2.ZERO
		await seconds(0.4)
		await shot("path")
	if _on("city"):
		await fresh(10.0)
		game.state.missions.act = 2
		game.state.missions.told = 2
		game.missions.begin("teahouse")
		await put(Vector3(38, 0, 1), PI * 0.5)
		await seconds(9.0)
		await shot("city")
		game.open("map")
		await shot("map")
		game.open("controls")
		await shot("controls")
		game.open("bag")
		await shot("bag")
		game.open("")
		game.state.health = 45.0
		game.equip("rifle")
		await seconds(1.0)
		await shot("armed")
		game._wheel(true)
		game.wheel_at = Vector2(60, 34)
		await shot("wheel")
		game._wheel(false)
	quit()


func _on(name_: String) -> bool:
	return _names.is_empty() or name_ in _names


func shot(name_: String) -> void:
	_screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for k in 2:
		await process_frame
		RenderingServer.force_draw(false)
	_screen.get_texture().get_image().save_png("%s/%s.png" % [_dir, name_])
	_screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	print("drew ", name_)
