extends SceneTree
## The bench the game's tests stand on: the real main scene in the greybox,
## a player that scripts can walk about, and a count of what held.
## A suite extends this and writes play().

var game: Node3D
var passed := 0
## The place in which `fresh` begins, or "" for the first.
var land := ""
var failed := 0


func _initialize() -> void:
	call_deferred("_begin")


func _begin() -> void:
	if not OS.get_user_data_dir().contains("veil-test"):
		printerr("Run tests/check.sh, which keeps test saves apart from yours.")
		quit(1)
		return
	seed(821)
	var scene: PackedScene = load("res://main.tscn")
	game = scene.instantiate()
	if not game.has_method("begin"):
		printerr("game/main.gd does not load")
		quit(1)
		return
	game.greybox = not OS.get_cmdline_user_args().has("world")
	game.testing = true
	root.add_child(game)
	await seconds(0.1)
	await play()
	print("%d held, %d did not" % [passed, failed])
	quit(1 if failed or passed == 0 else 0)


func play() -> void:
	pass


func check(ok: bool, what: String, seen: Variant = null) -> void:
	if ok: passed += 1
	else: failed += 1
	print("  ok    " if ok else "  FAIL  ", what, "" if seen == null else "  (%s)" % str(seen))


func part(name_: String) -> void:
	print(name_)


func seconds(much: float) -> void:
	for i in maxi(1, roundi(much * 60.0)): await physics_frame


## Waits until something holds, and says whether it did in time.
func until(what: Callable, most: float) -> bool:
	for i in ceili(most * 10.0):
		if what.call(): return true
		await seconds(0.1)
	return what.call()


## A new campaign at an hour, with a player that only does as told.
func fresh(hour := 10.0, clothes := "townsman") -> void:
	if land == "": game.new_campaign("marksman")
	else:
		# Straight there, without the journey.
		var there: RefCounted = game.State.new()
		there.place = land
		there.reached[land] = true
		there.facts["place.%s.open" % land] = true
		game.begin({"state": there.pack()})
		game.open("")
	game.state.hour = hour
	give_guns()
	game.state.bag = {"coin": 8, "timber": 2, "salvage": 2, "rounds": 6, "stone": 3, "cracker": 1, "thunder": 1, "medicine": 1}
	if clothes != "field": game.state.clothes.append(clothes)
	game.state.worn = clothes
	game.player.dress(clothes)
	game._set_clock()
	game.watch.settle()
	game.court.settle()
	game.crowd.fill()
	game.player.puppet = true
	await seconds(0.1)


## Both guns, which the story hands out in play.
func give_guns(ids: Array = ["rifle", "pistol"]) -> void:
	for id: String in ["rifle", "pistol"]:
		if id in ids: game.state.facts["has." + id] = true
		else: game.state.facts.erase("has." + id)


## Everybody of the watch well out of the way, but for those named.
func empty_streets(but: Array = []) -> void:
	for g: Node3D in game.watch.guards.duplicate():
		if not g in but:
			game.watch.guards.erase(g)
			game.ways.forget(g)
			g.free()
	if but.is_empty():
		game.watch._alarm_at_time = -999.0
		game.watch._report_at = -999.0
		game.watch._wave_cd = 0.0
	for p: Node3D in game.crowd.people.duplicate():
		if not p in but: game.crowd.dismiss(p)
	game._near.clear()
	game.crowd.shut = true
	await seconds(0.1)
	for p: Node3D in game.crowd.people.duplicate():
		if not p in but: game.crowd.dismiss(p)


## Everything that can be stood at, in whichever place: id -> true.
func places_everywhere() -> Dictionary:
	var out := {}
	for id: String in game.Places.all():
		var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(game.Places.row(id).plan))
		for b: Dictionary in plan.buildings + plan.spots: out[b.id] = true
		for m: Dictionary in plan.marks: if m.get("kind", "") == "perch" and m.has("id"): out[m.id] = true
	for r: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://game/riding/places.json")).stables: out[r.id] = true
	return out


## Everybody with a name, wherever he lives: id -> true.
func people_everywhere() -> Dictionary:
	var out := {}
	for p: Dictionary in game.story.court + game.story.folk: out[p.id] = true
	for id: String in game.Places.all():
		var more: Variant = game.Places.brings(id, "folk")
		if more: for p: Dictionary in more: out[p.id] = true
	return out


func land_of(row: Dictionary) -> String:
	var id: String = game.Places.of(row)
	return "" if id == game.Places.first() else id


## A single guard on open ground, on a post, looking along `yaw` (0 is north).
func one_guard(at: Vector3, yaw := 0.0, bow := false) -> Node3D:
	var g: Node3D = game.watch._enlist({"kind": "post", "at": at, "yaw": yaw + PI}, at, bow, false)
	g.rotation.y = yaw
	return g


func put(at: Vector3, yaw := 0.0) -> void:
	var p: Node3D = game.player
	p.doing = ""
	p.hidden = false
	p.wish = Vector2.ZERO
	p.velocity = Vector3.ZERO
	# A point of the map of ways floats a hand or two over the floor, and a
	# guard hears one drop from it.
	var under: Dictionary = game.ray(at + Vector3(0, 0.6, 0), at - Vector3(0, 0.9, 0), 1)
	p.global_position = (under.position if under else at) + Vector3(0, 0.05, 0)
	p.yaw = yaw
	p.person.rotation.y = yaw
	p._fall = 0.0
	await seconds(0.15)


func aim_at(target: Vector3) -> void:
	var d: Vector3 = (target - game.player.eye()).normalized()
	game.player.pitch = asin(d.y)
	game.player.yaw = atan2(-d.x, -d.z)


## Walks a found way with the legs, as a hand on the keys would.
func walk_to(goal: Vector3, run := false, near := 0.8, most := 90.0) -> bool:
	var p: Node3D = game.player
	var way: PackedVector3Array = game.ways.find(p.global_position, goal)
	p.want_run = run
	var left := most
	for i in range(1, way.size()):
		while Vector2(way[i].x - p.global_position.x, way[i].z - p.global_position.z).length() > (near if i == way.size() - 1 else 0.45):
			var d := way[i] - p.global_position
			p.yaw = atan2(-d.x, -d.z)
			p.wish = Vector2(0, -1)
			await physics_frame
			left -= 1.0 / 60.0
			if left < 0.0 or p.gone:
				p.wish = Vector2.ZERO
				return false
	p.wish = Vector2.ZERO
	p.want_run = false
	await seconds(0.3)
	return Vector2(goal.x - p.global_position.x, goal.z - p.global_position.z).length() < near + 0.8


func press(action: String, down := true) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = down
	game._unhandled_input(e)


func use() -> void:
	game.reach.look()
	if game.reach.use.has("act"): game.reach.use.act.call()


## Uses the thing here whose words begin so, whatever else is nearer.
func use_named(words: String) -> bool:
	for o: Dictionary in game.reach._offers():
		if o.label.begins_with(words):
			o.act.call()
			return true
	return false

# Actual inputs against the company's partner. The same test runs in the
# packed campaign, in isolation and on the approach to the stage fight.
func learn_part(move:String, keys:String) -> bool:
	var y:RefCounted=game.yard
	var f:Node=game.fight
	var who:String="hip" if move=="throw" else move
	if not await until(func()->bool:return y.topic==who and y.live(),4.):
		check(false,"Jinbao is ready for "+move,[y.topic,game.page,game.player.global_position,game.guide.goal()])
		return false
	if not await until(func()->bool:return not f.busy() and f._wait<=.0 and y._wait<=.0 and y.live() and y.partner.global_position.distance_to(game.player.global_position)<1.85,8.):
		check(false,"he comes back to the mark",[y.topic,game.page])
		return false
	var good:bool=true
	for k:String in keys:
		var action:String="fire" if k=="L" else "reload"
		var cue:Array=y.cue()
		good = good and not cue.is_empty() and cue[0]==action
		press(action)
		press(action,false)
		await seconds(.09)
		await until(func()->bool:return f._wait<=.065,1.3)
	var landed:bool=await until(func()->bool:return game.state.know("move."+move),1.4)
	check(good and landed,move+" follows the prompts and lands",[good,landed,f.form,f.landed_form,f._keys,game.in_hand(),y.topic,f._wait])
	return landed
