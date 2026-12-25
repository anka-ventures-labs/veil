extends "res://tests/scene_views.gd"
## Draws riders from the side and from where the player sees them.
##   tools/godot.sh --fixed-fps 60 --audio-driver Dummy --script res://tests/riding_views.gd -- OUT [world] Low [name ...]
## Names: saddle, mount, dismount, gallop, aim, sword, bench, across, kinds,
## rail, ford, east, market, ride, page, map, drag.

var _screen: SubViewport
var _names: Array = []
var _dir := ""
var _eye := Camera3D.new()


func _begin() -> void:
	seed(821)
	var args := OS.get_cmdline_user_args()
	_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	_names = Array(args.slice(1)).filter(func(a: String) -> bool: return a not in ["world", "Low"])
	RenderingServer.render_loop_enabled = false
	_screen = SubViewport.new()
	_screen.size = Vector2i(960, 540)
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
	_screen.add_child(_eye)
	_eye.fov = 34.0
	await _all()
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


## Beside the horse: `off` in its own frame, x to its right, z to its tail.
func beside(s: Node3D, off: Vector3, high := 1.25) -> void:
	_eye.make_current()
	_eye.global_position = s.global_position + Basis(Vector3.UP, s.yaw) * off
	_eye.look_at(s.global_position + Vector3(0, high, 0))


func horse(at: Vector3, yaw: float, kind := "pony") -> Node3D:
	await fresh(10.0)
	await empty_streets()
	game.state.missions.at.clear()
	game.guide.cards.clear()
	game.notices.clear()
	var s: Node3D = game.riding.add(kind, 7)
	game.riding.adopt(s, "Cloud")
	s.trust = 0.6
	s.put(at, yaw)
	s.mode = s.LOOSE
	await put(s.global_position + s.side() * -1.6, yaw)
	return s


func up(s: Node3D) -> void:
	game.riding.mount(s)
	while not game.riding.mounted(): await physics_frame
	await seconds(0.3)


func _all() -> void:
	var at := Vector3(24, 0, 0)
	if _on("saddle"):
		var s: Node3D = await horse(at, -PI * 0.5)
		await up(s)
		beside(s, Vector3(-4.2, 1.5, -0.2))
		await shot("saddle_left")
		beside(s, Vector3(2.6, 1.6, -3.4))
		await shot("saddle_front")
		beside(s, Vector3(0.6, 1.9, 4.2))
		await shot("saddle_back")
		_eye.fov = 20.0
		beside(s, Vector3(-3.6, 1.5, 0.0), 1.2)
		await shot("saddle_close")
		beside(s, Vector3(-2.4, 1.9, 3.0), 1.3)
		await shot("saddle_close_back")
		_eye.fov = 34.0
	for how: String in ["mount", "dismount"]: if _on(how):
		for way: float in [-1.0, 1.0]:
			var s: Node3D = await horse(at, -PI * 0.5)
			await put(s.global_position + s.side() * way * 1.4, s.yaw)
			var r: Node3D = game.riding
			if how == "mount": r.mount(s)
			else:
				await up(s)
				game.player.wish.x = way
				r.get_off()
			while r._move.is_empty(): await physics_frame
			var long: float = r._move.long
			for i in 7:
				while not r._move.is_empty() and r._move.t < long * (0.04 + i * 0.155): await physics_frame
				beside(s, Vector3(3.4 * way, 1.5, 2.2))
				await shot("%s_%s_%d" % [how, "left" if way < 0.0 else "right", i])
			game.player.wish = Vector2.ZERO
	if _on("gallop"):
		var s: Node3D = await horse(at, -PI * 0.5, "courier")
		await up(s)
		game.player.wish = Vector2(0, -1)
		await seconds(2.2)
		beside(s, Vector3(-4.6, 1.4, -0.6))
		await shot("canter")
		game.player.want_run = true
		await seconds(2.0)
		beside(s, Vector3(-4.6, 1.4, -0.6))
		await shot("gallop")
		game.view.make_current()
		await shot("gallop_player")
		game.player.wish = Vector2.ZERO
	if _on("aim"):
		var s: Node3D = await horse(at, -PI * 0.5)
		game.state.bag.merge({"pistol": 30, "sword": 1, "crossbow": 1, "bolt": 5}, true)
		await up(s)
		game.equip("pistol")
		await seconds(0.6)
		game.player.yaw = s.yaw - 1.1
		game.riding._fired = 9.0
		await seconds(0.2)
		beside(s, Vector3(3.4, 1.7, -2.6))
		await shot("aim_right")
		game.view.make_current()
		await shot("aim_player")
		game.player.scoped = true
		await seconds(0.6)
		await shot("aim_sights")
		game.player.scoped = false
		game.equip("crossbow")
		game.state.wound = true
		game.bow.winding = -1.0
		game.player.yaw = s.yaw + 0.9
		game.bow.raise(true)
		await seconds(0.6)
		beside(s, Vector3(-3.4, 1.7, -2.6))
		await shot("aim_bow")
	if _on("sword"):
		var s: Node3D = await horse(at, -PI * 0.5)
		game.state.bag.merge({"sword": 1}, true)
		await up(s)
		game.equip("sword")
		await seconds(0.3)
		game.player.yaw = s.yaw - 0.5
		game.riding.strike()
		for i in 3:
			await seconds(0.17)
			beside(s, Vector3(3.4, 1.7, -2.6))
			await shot("sword_%d" % i)
		await seconds(0.8)
		game.equip("")
		game.riding.strike()
		await seconds(0.27)
		beside(s, Vector3(0.6, 1.5, -4.4))
		await shot("kick")
	if _on("bench"):
		for kind: String in ["cart", "carriage"]:
			var s: Node3D = await horse(at, -PI * 0.5, "mule")
			game.riding._harness(s, kind)
			await seconds(0.2)
			game.riding.mount(s)
			for i in 260:
				await physics_frame
				if not game.riding._move.is_empty() and absf(game.riding._move.t / game.riding._move.long - 0.5) < 0.012:
					beside(s, Vector3(-6.5, 2.4, 0.6), 1.0)
					await shot(kind + "_up")
				if game.riding.mounted(): break
			await seconds(0.3)
			beside(s, Vector3(-7.5, 2.0, 1.4), 1.0)
			await shot(kind + "_side")
			beside(s, Vector3(-4.0, 2.4, 7.5), 1.0)
			await shot(kind + "_back")
	if _on("across"):
		var s: Node3D = await horse(at, -PI * 0.5, "war")
		var g := one_guard(at + Vector3(0, 0, 3), 0.0)
		await seconds(0.1)
		game.knocked(g, Vector3.ZERO)
		await seconds(0.6)
		game.reach.carry(g)
		await seconds(0.1)
		game.riding._load(s)
		await up(s)
		beside(s, Vector3(-3.8, 1.8, 1.8))
		await shot("across_left")
		beside(s, Vector3(3.0, 1.9, 3.0))
		await shot("across_right")
	if _on("kinds"):
		await horse(at, -PI * 0.5)
		var x := 0.0
		for kind: String in ["pony", "courier", "war", "mule", "ox"]:
			var s: Node3D = game.riding.add(kind, 30 + int(x))
			s.put(at + Vector3(3.0 + x, 0, 2.0), 0.0)
			x += 1.7
		await seconds(0.3)
		_eye.make_current()
		_eye.global_position = at + Vector3(6.4, 1.9, -7.0)
		_eye.look_at(at + Vector3(6.4, 0.9, 2.0))
		await shot("kinds")
	for y: String in ["ford", "east", "market"]: if _on(y):
		await fresh(10.0)
		var yard: Dictionary = game.riding.yard("stable_" + y)
		var turn := Transform3D(Basis(Vector3.UP, yard.yaw), yard.at)
		await put(game.ways.nearest(turn * Vector3(0.5, 0, 5.0)), yard.yaw)
		await seconds(3.0)
		game.notices.clear()
		_eye.make_current()
		_eye.fov = 50.0
		_eye.global_position = turn * Vector3(-5.5, 3.0, 9.0)
		_eye.look_at(turn * Vector3(1.0, 0.8, -1.0))
		await shot("yard_" + y)
		_eye.global_position = turn * Vector3(9.0, 6.0, 15.0)
		_eye.look_at(turn * Vector3(0, 0.5, 0.0))
		await shot("yard_%s_far" % y)
		_eye.fov = 34.0
	if _on("lan"):
		await fresh(9.0)
		await empty_streets()
		game.state.missions.at.clear()
		game.missions.begin("first_horse")
		game.missions.follow("first_horse")
		game.missions.go("first_horse", "ride")
		game.court.settle()
		await seconds(1.2)
		var s: Node3D = game.riding.by_name("Cloud")
		game.court.who("lan").jump_to(game.ways.nearest(game.riding.front("stable_ford")))
		await put(s.beside(-1.0, 0.9))
		await up(s)
		await seconds(6.0)
		_eye.make_current()
		_eye.global_position = game.riding.front("stable_ford") + Vector3(-5, 2.2, 6)
		_eye.look_at(game.riding.front("stable_ford") + Vector3(0, 1.0, -1.5))
		await shot("lan_stable")
		var way: PackedVector3Array = game.ways.find(s.global_position, game.guide.goal().at)
		var i := 1
		for k in 60 * 22:
			while i < way.size() - 1 and Vector2(way[i].x - s.global_position.x, way[i].z - s.global_position.z).length() < 2.6: i += 1
			var d: Vector3 = way[i] - s.global_position
			var off := wrapf(atan2(-d.x, -d.z) - s.yaw, -PI, PI)
			game.player.wish = Vector2(-clampf(off * 3.0, -1, 1), -1.0 if absf(off) < 1.2 else 0.0)
			await physics_frame
		game.player.yaw = s.yaw
		game.notices.clear()
		game.view.make_current()
		await shot("lan_player")
		beside(s, Vector3(-3.0, 1.9, -7.0))
		await shot("lan_beside")
		game.player.wish = Vector2.ZERO
	if _on("ride"):
		var from: Vector3 = game.ways.nearest(Vector3(262, 5, 9))
		var s: Node3D = await horse(from, PI * 0.5, "courier")
		await up(s)
		game.riding.road.make_rider({"kind": "pony", "role": "farmer", "name": "a farmer", "pace": 1.9}, s.global_position + Vector3(-16, 0, -4.5), s.global_position + Vector3(40, 0, 0))
		game.player.wish = Vector2(0, -1)
		await seconds(2.0)
		game.view.make_current()
		await shot("ride_player")
		game.player.wish = Vector2.ZERO
	if _on("page"):
		await horse(at, -PI * 0.5)
		game.state.bag.coin = 60
		game.state.found["stable stable_east"] = true
		game.state.found["stable stable_ford"] = true
		await put(game.ways.nearest(game.riding.yard("stable_ford").post.at + Vector3(0, 0, 1.2)))
		await seconds(1.2)
		game.riding.open_yard(game.riding.yard("stable_ford"))
		await seconds(0.2)
		await shot("page")
		game.open("map")
		await seconds(0.2)
		await shot("map")
		game.open("")
	if _on("drag"):
		await horse(at + Vector3(-6, 0, 4), -PI * 0.5)
		var who: Node3D = game.riding.road.make_rider({"kind": "pony", "role": "farmer", "name": "a farmer", "pace": 1.9}, at, at + Vector3(20, 0, 0))
		await seconds(1.2)
		var s: Node3D = who.steed
		await put(s.global_position + s.side() * 1.5, s.yaw)
		game.riding.drag(who)
		for i in 6:
			await seconds(0.22)
			beside(s, Vector3(3.6, 1.6, 2.4))
			await shot("drag_%d" % i)
