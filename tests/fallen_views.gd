extends "res://tests/game_lab.gd"
## What becomes of somebody who goes down, and of what he had in his hands.
##   tools/godot.sh --fixed-fps 60 --audio-driver Dummy --script res://tests/fallen_views.gd -- OUT [world] who:how:ground ...
## who     master, guard, bow, captain, or a role of the crowd (monk, noble_1 ...)
## how     kill, knock (thrown by a blow), sink (laid down), finish, choke, throat
## ground  flat, stairs, down (his back to a fall of steps), wall, edge,
##         or in the city "court" (where the first master of the inner court stands)
## Prints how far weapon, scabbard, head and trunk are from what is under them,
## and from how many sides out of eight the body can be searched.

const OPEN := Vector3(0, 0, 40)
var _eye := Camera3D.new()
var _screen := SubViewport.new()
var _stage: Node3D
var _out := ""


func _begin() -> void:
	seed(821)
	var args := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false
	_screen.size = Vector2i(960, 540)
	_screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(_screen)
	game = load("res://main.tscn").instantiate()
	if not game.has_method("open"): # a script did not load
		quit(1)
		return
	game.greybox = not "world" in args
	game.testing = true
	_screen.add_child(game)
	_screen.add_child(_eye)
	_eye.fov = 34.0
	for layer: Node in game.find_children("*", "CanvasLayer", true, false): layer.visible = false
	_eye.near = 0.02
	await seconds(0.1)
	if game.get("cinema") == null: # a script did not load
		quit(1)
		return
	_out = args[0]
	for a: String in args.slice(1):
		if a == "world": continue
		var w := a.split(":")
		await _one(w[0], w[1], w[2])
	quit()


func _box(size: Vector3, at: Vector3, tint := Color("8f897c")) -> void:
	var b := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = size
	shape.shape = form
	b.add_child(shape)
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	m.mesh.size = size
	m.material_override = StandardMaterial3D.new()
	m.material_override.albedo_color = tint
	b.add_child(m)
	_stage.add_child(b)
	b.position = at


func _one(who: String, how: String, ground: String) -> void:
	await fresh(10.0)
	if game.page != "": game.open("")
	var masters: Array = game.watch.guards.filter(func(g: Node3D) -> bool: return g.master)
	var at := OPEN
	var way := Vector3.FORWARD
	if ground == "court":
		at = masters[0].global_position
		way = -masters[0].forward()
	await empty_streets()
	if _stage: _stage.free()
	_stage = Node3D.new()
	game.add_child(_stage)
	match ground:
		"stairs": # up behind him
			for i in 7: _box(Vector3(6, 0.17 * (i + 1), 0.33), at + Vector3(0, 0.085 * (i + 1), -0.75 - 0.33 * i))
		"down":
			for i in 7: _box(Vector3(6, 0.17 * (7 - i), 0.33), at + Vector3(0, 0.085 * (7 - i), -0.5 - 0.33 * i))
			_box(Vector3(6, 1.19, 3.2), at + Vector3(0, 0.595, 1.265))
			at.y += 1.19
		"wall": _box(Vector3(6, 3, 0.4), at + Vector3(0, 1.5, -0.95), Color("8a8378"))
		"edge":
			_box(Vector3(6, 2.4, 3.2), at + Vector3(0, 1.2, 1.2))
			at.y += 2.4
	await seconds(0.1)
	var g: Node3D
	if who in ["master", "guard", "bow", "captain"]:
		g = game.watch._enlist({"kind": "post", "at": at, "yaw": 0.0}, at, who == "bow", who == "captain", who == "master")
	else: g = game.crowd.add(who, at)
	g.global_position = at
	g.away = 2.0
	g.person.detail(0)
	var from: Vector3 = at - way * (0.6 if how in ["choke", "throat"] else 1.5)
	await put(from, atan2(-way.x, -way.z))
	var facing: Vector3 = way if how in ["choke", "throat"] else -way
	g.rotation.y = atan2(-facing.x, -facing.z)
	if g.is_in_group("watch") and how in ["kill", "knock", "finish"]:
		g.spot()
		g._reload = 60.0
	await seconds(0.5)
	if g.is_in_group("watch"): g._reload = 60.0
	var push := way * 3.0 + Vector3.UP * 0.3
	match how:
		"kill": game.killed(g, push, "sword")
		"knock": game.knocked(g, push)
		"sink": game.knocked(g, way * 0.4)
		"finish":
			g.staggered = 2.0
			game.fight.finish(g, false)
			await until(func() -> bool: return not g.up(), 4.0)
		"choke", "throat":
			game.state.facts["has.knife"] = true
			game.reach.grab.hold(g)
			await seconds(1.0)
			game.reach.grab.finish(how == "throat")
			await until(func() -> bool: return not g.up(), 4.0)
	var file := "%s/%s_%s_%s" % [_out, who, how, ground]
	print("== ", file.get_file(), "  down: ", not g.up(), " tumbles: ", g.person._tumble != null)
	await seconds(0.35)
	await _draw(file + "_0.jpg", _middle(g), 0.5)
	await until(func() -> bool: return g.person._still, 7.0)
	await seconds(1.2)
	var mid := _middle(g)
	for k in 3: await _draw(file + "_%d.jpg" % (k + 1), mid, 0.5 + k * 2.1)
	_measure(g, mid)
	await _sides(g, mid)


func _middle(g: Node3D) -> Vector3:
	return g.person.limb("Pelvis").lerp(g.person.limb("Spine2"), 0.6)


func _under(q: Vector3) -> float:
	var hit: Dictionary = game.ray(q + Vector3(0, 0.5, 0), q - Vector3(0, 12, 0), 1)
	return q.y - hit.position.y if hit else INF


func _measure(g: Node3D, mid: Vector3) -> void:
	var p: Node3D = g.person
	var bones := {}
	for b: String in ["Head", "Spine2", "Pelvis", "L Hand", "R Hand", "L Calf", "R Calf", "L Foot", "R Foot"]: bones[b] = snappedf(_under(p.limb(b)), 0.01)
	print("  over the ground: ", bones, "  origin to trunk ", snappedf(g.global_position.distance_to(mid), 0.01))
	print("  lies along ", ((p.limb("Neck") - p.limb("Pelvis")) * Vector3(1, 0, 1)).normalized().snappedf(0.01), "  ankles apart ", snappedf(p.limb("L Foot").distance_to(p.limb("R Foot")), 0.01), "  neck to ankles ", snappedf(p.limb("Neck").distance_to(p.limb("L Foot").lerp(p.limb("R Foot"), 0.5)), 0.01))
	if p._sheath: print("  scabbard to hip ", snappedf((p._sheath.global_position - p.limb("Pelvis")).length(), 0.01), "  sword in it: ", p._sheath.get_child(0).visible, " over the ground ", _ends(p._sheath))
	if is_instance_valid(p.dropped):
		var m: MeshInstance3D = p.dropped if p.dropped is MeshInstance3D else p.dropped.get_children().filter(func(c: Node) -> bool: return c is MeshInstance3D)[0]
		print("  dropped, over the ground ", _ends(m), "  from the hand ", snappedf(m.global_position.distance_to(p.limb("R Hand")), 0.01))


func _ends(m: MeshInstance3D) -> Array:
	var box: AABB = m.mesh.get_aabb()
	var out := []
	for t: float in [0.02, 0.5, 0.98]: out.append(snappedf(_under(m.global_transform * (box.get_center() + Vector3(0, (t - 0.5) * box.size.y, 0))), 0.01))
	return out


func _sides(g: Node3D, mid: Vector3) -> void:
	var seen := ""
	for i in 8:
		var off := Vector3(0, 0, 1.0).rotated(Vector3.UP, i * TAU / 8.0)
		var hit: Dictionary = game.ray(mid + off + Vector3(0, 1.6, 0), mid + off - Vector3(0, 2.5, 0), 1)
		if hit.is_empty() or not game.player._room(hit.position + Vector3(0, 0.08, 0), game.player.STAND):
			seen += "-"
			continue
		await put(hit.position, atan2(off.x, off.z))
		game.player.doing = ""
		game.reach.look()
		var label: String = game.reach.use.get("label", "")
		seen += "S" if label == "Search the body" else ("." if label == "" else "(" + label + ")")
	print("  searched from: ", seen, "  hot ", game.fight.hot(), " row ", not game.bodies.row_of(g).is_empty())


func _draw(file: String, mid: Vector3, turn: float) -> void:
	var off := Vector3(0, 1.55, 2.5).rotated(Vector3.UP, turn)
	var hit: Dictionary = game.ray(mid + Vector3(0, 0.3, 0), mid + off, 1)
	_eye.global_position = hit.position - off.normalized() * 0.1 if hit else mid + off
	_eye.look_at(mid - Vector3(0, 0.1, 0), Vector3.UP)
	var seen: bool = game.player.person.visible
	game.player.person.visible = false
	_eye.make_current()
	_screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	Engine.time_scale = 0.0001
	for k in 5:
		await process_frame
		_eye.make_current()
		RenderingServer.force_draw(false)
	Engine.time_scale = 1.0
	_screen.get_texture().get_image().save_jpg(file, 0.9)
	_screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	game.player.person.visible = seen
