extends "res://tests/game_lab.gd"
## Draws the guns as the player sees them, small and at Low, for a machine
## without a graphics card.
##   arms_views.gd -- OUT [world] [size=WxH] [at=X,Y,Z,YAW] [hour=H] name ...
## rifle, aim_rifle, scope, kick, bolt, reload, pistol, aim_pistol, pistol_kick,
## pistol_reload, lying, robe, hits, person, wake, blast

var _screen := SubViewport.new()
var _out := ""
var _names: Array = []
## Where the camera stands and which way it looks, in the greybox or the city.
var _place := Vector3(0, 0, 40)
var _yaw := 0.0
var _hour := 10.0


func _begin() -> void:
	seed(821)
	var args := Array(OS.get_cmdline_user_args())
	_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	var size := Vector2i(960, 540)
	for a: String in args.slice(1):
		if a.begins_with("size="): size = Vector2i(a.get_slice("=", 1).get_slice("x", 0).to_int(), a.get_slice("x", 1).to_int())
		elif a.begins_with("at="):
			var v := a.get_slice("=", 1).split(",")
			_place = Vector3(v[0].to_float(), v[1].to_float(), v[2].to_float())
			_yaw = deg_to_rad(v[3].to_float())
		elif a.begins_with("hour="): _hour = a.get_slice("=", 1).to_float()
		elif a != "world": _names.append(a)
	RenderingServer.render_loop_enabled = false
	_screen.size = size
	_screen.size_2d_override = Vector2i(1440, 810)
	_screen.size_2d_override_stretch = true
	_screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(_screen)
	game = load("res://main.tscn").instantiate()
	game.greybox = not "world" in args
	game.testing = true
	var t := Time.get_ticks_msec()
	_screen.add_child(game)
	game.settings.change("quality", "Low")
	game.settings.apply(_screen, game.world)
	# Mesa's software Vulkan has no two samples, and its depth picture is then empty: no marks.
	_screen.msaa_3d = Viewport.MSAA_4X
	_screen.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	await seconds(0.2)
	print("made ", Time.get_ticks_msec() - t)
	for name_: String in _names:
		await fresh(_hour, "townsman" if name_ == "robe" else "field")
		await empty_streets()
		await put(_place, _yaw)
		await call("_" + name_)
	quit()


func shoot(name_: String, frames := 2) -> void:
	_screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for i in frames:
		await process_frame
		RenderingServer.force_draw(false)
	_screen.get_texture().get_image().save_png("%s/%s.png" % [_out, name_])
	_screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	print(name_, " draws")


func _hold(id: String, aimed := false, pitch := -0.06) -> void:
	if game.rifle.which != id: game.rifle.swap()
	game.draw_rifle(true)
	game.player.pitch = pitch
	game.player.scoped = aimed
	await seconds(1.0)


func _doing(what: String, phase: float) -> void:
	for i in 400:
		if game.rifle.gun.doing == what and game.rifle.gun.phase() >= phase: return
		await physics_frame


func _rifle() -> void:
	await _hold("rifle")
	await shoot("rifle")


func _robe() -> void:
	await _hold("rifle")
	await shoot("robe_rifle")
	game.rifle.swap()
	await seconds(1.0)
	await shoot("robe_pistol")


func _scope() -> void:
	one_guard(_place + Vector3(3, 0, -90), PI)
	one_guard(_place + Vector3(-1, 0, -120), 0.4)
	await _hold("rifle", true)
	aim_at(_place + Vector3(3, 1.2, -90))
	await seconds(0.6)
	await shoot("scope")
	game.rifle.pull()
	for k in 3:
		for i in [2, 4, 12][k]: await physics_frame
		await shoot("scope_%d" % k)
	await seconds(0.6)
	await shoot("scope_after")


## Through the scope at whoever is nearest to eighty metres, standing at the rail.
func _street() -> void:
	game.crowd.fill()
	game.watch.settle()
	await _hold("rifle", true, -0.1)
	var seen: Array = game.crowd.people.filter(func(o: Node3D) -> bool: return o.visible and game.clear(game.player.eye(), o.global_position + Vector3(0, 1.0, 0)))
	seen.sort_custom(func(a: Node3D, b: Node3D) -> bool: return absf(a.away - 80.0) < absf(b.away - 80.0))
	if seen:
		for i in 30:
			aim_at(seen[0].global_position + Vector3(0, 1.3, 0))
			await physics_frame
	print("rested ", game.rifle.rested(), " seen ", seen.size())
	await shoot("street_scope")
	game.player.scoped = false
	await seconds(0.7)
	await shoot("street")


func _bolt() -> void:
	await _hold("rifle")
	game.rifle.pull()
	await seconds(0.06)
	await shoot("rifle_kick")
	await seconds(0.7)
	game.rifle.let_go()
	for k: float in [0.12, 0.38, 0.7]:
		await _doing("bolt", k)
		await shoot("bolt_%d" % int(k * 100))


func _reload() -> void:
	await _hold("rifle")
	game.rifle.load_gun(1)
	game.rifle.reload()
	for k: float in [0.12, 0.4, 0.7]:
		await _doing("reload", k)
		await shoot("reload_%d" % int(k * 100))


func _pistol() -> void:
	await _hold("pistol")
	await shoot("pistol")


func _aim_pistol() -> void:
	one_guard(_place + Vector3(0, 0, -15), PI)
	await _hold("pistol", true, 0.0)
	aim_at(_place + Vector3(0, 1.2, -15))
	await seconds(0.4)
	await shoot("pistol_aim")
	game.rifle.fire()
	for i in 3: await physics_frame
	await shoot("pistol_kick")


func _pistol_reload() -> void:
	await _hold("pistol")
	game.state.bag.pistol = 20
	game.rifle.load_gun(0)
	game.rifle.reload()
	for k: float in [0.15, 0.45, 0.75]:
		await _doing("reload", k)
		await shoot("pistol_reload_%d" % int(k * 100))


## The pistol as somebody finds it, on its side on a board.
func _lying() -> void:
	var board := MeshInstance3D.new()
	board.mesh = BoxMesh.new()
	board.mesh.size = Vector3(0.7, 0.04, 0.4)
	board.mesh.material = StandardMaterial3D.new()
	board.mesh.material.albedo_color = Color("6b4a35")
	game.stage.add_child(board)
	var eye: Vector3 = game.player.eye() + Vector3(0, 0, -2.5)
	board.global_position = eye + Vector3(0, -0.5, -0.45)
	var gun: Node3D = load("res://art/pistol/pistol.gltf").instantiate()
	game.stage.add_child(gun)
	gun.global_transform = Transform3D(Basis.from_euler(Vector3(0, PI * 0.5, 0)) * Basis(Vector3.BACK, PI * 0.5), board.global_position + Vector3(0.1, 0.04, 0.0))
	var cam := Camera3D.new()
	game.stage.add_child(cam)
	cam.global_position = eye
	cam.look_at(board.global_position)
	cam.fov = 45.0
	cam.make_current()
	game.page = "scene"
	await shoot("lying")
	game.page = ""
	cam.queue_free()


## One wall of each stuff, shot a moment ago, seen from three metres.
func _hits() -> void:
	var list := ["stone", "brick", "roof", "wood", "paper", "cloth", "straw", "earth", "leaves", "snow"]
	for row in 2:
		for when: float in [0.1, 1.6]:
			for i in 5:
				var at := _place + Vector3((i - 2) * 0.9, 1.5, -3)
				game.fx.struck({"position": at + Vector3(randf() * 0.2, randf() * 0.2, 0), "normal": Vector3(0, 0, 1), "direction": Vector3(0, -0.1, -1).normalized(), "energy": 4800.0 if when < 1.0 else 430.0, "collider": null}, list[row * 5 + i])
				if when < 1.0:
					var wall := MeshInstance3D.new()
					wall.mesh = BoxMesh.new()
					wall.mesh.size = Vector3(0.88, 1.6, 0.05)
					wall.mesh.material = StandardMaterial3D.new()
					wall.mesh.material.albedo_color = [Color("8a8780"), Color("6f6d69"), Color("4d5054"), Color("6b4a35"), Color("d9cda8"), Color("8c4a3a"), Color("a88f55"), Color("75685a"), Color("5a4a38"), Color("e4e8ee")][row * 5 + i]
					game.fx.add_child(wall)
					wall.global_position = at + Vector3(0, 0, -0.03)
			if game.rifle.up < 1.0: await _hold("pistol")
			for i in 5:
				var at := _place + Vector3((i - 2) * 0.9, 1.4, -3)
				if when < 1.0: game.fx.struck({"position": at, "normal": Vector3(0, 0, 1), "direction": Vector3(0, -0.1, -1).normalized(), "energy": 4800.0, "collider": null}, list[row * 5 + i])
			game.player.pitch = -0.03
			await seconds(when)
			await shoot("hits_%d_%d" % [row, int(when * 10)])


func _person() -> void:
	var g := one_guard(_place + Vector3(0, 0, -12), PI)
	await _hold("pistol", true, 0.0)
	aim_at(g.global_position + Vector3(0, 1.1, 0))
	await seconds(0.3)
	game.rifle.fire()
	await seconds(0.1)
	await shoot("person_0")
	await seconds(0.3)
	await shoot("person_1")


## Real walls from four metres: the greybox's own, or the city's.
func _wall() -> void:
	var far: Dictionary = {}
	for i in 32:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 32.0)
		var hit: Dictionary = game.ray(_place + Vector3(0, 1.4, 0), _place + Vector3(0, 1.4, 0) + way * 40.0, 1)
		if hit and absf(hit.normal.y) < 0.2 and hit.position.distance_to(_place) > 5.0 and (far.is_empty() or hit.position.distance_to(_place) < far.position.distance_to(_place)): far = hit
	await put(far.position + far.normal * 3.0 - Vector3(0, 1.4, 0))
	await _hold("pistol")
	for i in 6:
		aim_at(far.position + far.normal.cross(Vector3.UP) * (i % 3 - 1.0) * 0.5 + Vector3(0, 0.3 - 0.5 * (i / 3), 0))
		game.player.scoped = true
		await seconds(0.5)
		game.rifle.fire()
		if i == 5: await seconds(0.08); await shoot("wall_0")
	game.player.scoped = false
	aim_at(far.position + Vector3(0, 0.3, 0))
	await seconds(2.0)
	await shoot("wall_1")
	print("on ", far.collider.get_meta("stuff", "?"), " marks ", game.fx.impact.marks(), " cases ", game.fx._brass.pistol.places[0].origin)


func _wake() -> void:
	await _hold("rifle", true, 0.02)
	game.rifle.pull()
	await seconds(0.25)
	await shoot("wake")


func _blast() -> void:
	await _hold("rifle")
	game.throwing.blast(_place + Vector3(0, 0.2, -14))
	for k in 4:
		for i in [2, 6, 20, 60][k]: await physics_frame
		await shoot("blast_%d" % k)
