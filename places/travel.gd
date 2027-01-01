extends Node
## Going from one place to another. A place says in its place.json where one
## sets off (`leave`), where one arrives, how many hours the road takes and
## which facts open it (`open`). From the second Act every place is open. One
## sets off from a stop or from the map. The game stands still behind a card
## meanwhile: this place is taken down, the other put up, and nothing of either
## is lost. A mission under way waits where it belongs.

const Places := preload("res://places/places.gd")
## Metres round a stop within which it can be used.
const Props := preload("res://props/props.gd")
const NEAR := 4.0
## When gates open, and when they are shut.
const MORNING := 6.0
const DRUM := 18.5

var _spots: Array = []
var _spots_of := 0
var game: Node3D
## The journey under way, for the card: {from, to, hours, done 0 to 1}.
var trip := {}
var _shown: Node3D
## Milliseconds the last change of place took, for docs/PLACES.md and tests.
var took := 0
## Of these, until the ground and the houses stood. The rest is people.
var built := 0
## A horse has come along.
var brought_one := false
var _brought_ids: Array[int] = []


func setup(of: Node3D) -> void:
	game = of


# ------------------------------------------------------------ what there is

func here() -> String:
	return game.state.place


## Once he has left the farm for the wider world, or somebody has shown him the
## way, or he has been there.
func open_to(id: String) -> bool:
	if id == Places.first() or game.state.reached.has(id): return true
	if game.missions.act() >= 2 or game.missions.done("barrow"): return true
	var asks: Array = Places.row(id).travel.open
	return not asks.is_empty() and game.story.holds(asks)


## Every place he may think of going to, the one he is in with them.
func known() -> Array:
	return Places.all().filter(func(id: String) -> bool: return id == here() or open_to(id))


## Is there anywhere to go at all? Until then nothing of this is shown.
func anywhere() -> bool:
	return known().size() > 1


## Nobody comes to a shut gate at night: who would be there after the drum
## camps on the way and comes when the gates open.
func hours(to: String) -> float:
	var there: Dictionary = Places.row(here()).travel.hours
	var long := float(there.get(to, Places.row(to).travel.hours.get(here(), 12.0)))
	var then := fposmod(game.state.hour + long, 24.0)
	return long + fposmod(MORNING - then, 24.0) if then >= DRUM or then < MORNING else long


## Use the same rule for the departure notice and the actual move.
func _coming(h: Dictionary, all: Dictionary) -> bool:
	return h.id == all.on or h.id == all.favourite and h.at.distance_to(game.player.global_position) < 30.0


func horses_elsewhere() -> String:
	for away: String in game.state.elsewhere:
		for h: Dictionary in game.state.elsewhere[away].get("riding", {}).get("own", []):
			if h.get("mine", false): return "%s is in %s." % [h.title, Places.row(away).name]
	return ""


func leaving() -> String:
	if not game.riding: return ""
	var all: Dictionary = game.riding.pack()
	var names := PackedStringArray()
	for h: Dictionary in all.own:
		if _coming(h, all): names.append(h.title)
	if names.size() == 1: return "%s travels with you." % names[0]
	if not names.is_empty(): return "%s travel with you." % " and ".join(names)
	if not game.riding.own().is_empty(): return "Your horses stay here. Mount up or bring your favourite within 30 m to take it along."
	return horses_elsewhere()


static func voyage(from: String, to: String) -> bool:
	return (from == Places.first() and to == "capital") or (to == Places.first() and from == "capital")


## Where one can set off from here: [{name, at, kind}].
func stops() -> Array:
	var out: Array = []
	# Asked some times a second, and where a spot lies on the map of ways is slow to find.
	if _spots_of != game.world.get_instance_id():
		_spots_of = game.world.get_instance_id()
		_spots = []
		for s: Dictionary in game.world.site.travel.leave:
			if not game.world.place(s.place).is_empty(): _spots.append({"name": s.name, "at": game.spot(s.place, s.off), "kind": s.kind})
	out.append_array(_spots)
	# Stables that somebody keeps are stops too.
	var riding: Variant = game.get("riding")
	if riding is Object and riding.has_method("stables"):
		for s: Variant in riding.stables():
			if s is Dictionary and s.get("at") is Vector3 and not out.any(func(o: Dictionary) -> bool: return o.at.distance_to(s.at) < 8.0): out.append({"name": s.get("name", "Stable"), "at": s.at, "kind": "stable"})
	return out


## What stands at a stop, so that one sees it: a cart with its load, a lantern, a
## cloth with a sign. Only once there is somewhere to go. The plan of a place that
## has always had caravans needs none of it.
func show_stops() -> void:
	if (is_instance_valid(_shown) and _shown == game.stage) or not anywhere(): return
	_shown = game.stage
	for s: Dictionary in game.world.site.travel.leave:
		for t: Array in s.get("things", []):
			var from: Dictionary = game.world.place(s.place)
			var at: Vector3 = game.spot(s.place, [float(s.off[0]) + t[1], 0, float(s.off[2]) + t[2]], false)
			var under: Dictionary = game.ray(at + Vector3(0, 2.5, 0), at - Vector3(0, 2.5, 0), 1)
			var body := StaticBody3D.new()
			body.collision_mask = 0
			body.set_meta("stuff", "wood")
			var shape := Props.solid(t[0])
			if shape:
				var holder := CollisionShape3D.new()
				holder.shape = shape
				holder.position = Props.solid_offset(t[0])
				body.add_child(holder)
			if DisplayServer.get_name() != "headless": body.add_child(Props.make(t[0]))
			game.stage.add_child(body)
			body.global_transform = Transform3D(Basis(Vector3.UP, float(from.yaw) + float(t[3])), under.position if under else at)


## The nearest of them, or null.
func nearest_stop() -> Variant:
	var best: Variant = null
	for s: Dictionary in stops():
		if best == null or s.at.distance_to(game.player.global_position) < best.distance_to(game.player.global_position): best = s.at
	return best


## The stop he stands at, or {}.
func at_stop() -> Dictionary:
	for s: Dictionary in stops():
		if s.at.distance_to(game.player.global_position) < NEAR: return s
	return {}


# ------------------------------------------------------------- may he, now?

## Why he cannot set off, in words for the screen, or "".
func refuses(to := "") -> String:
	var p: Node3D = game.player
	if game.watch.hunted(): return "Not while guards are chasing you."
	if game.watch.searched() or game.watch.alarmed(game.ward): return "Not while guards are searching for you."
	if p.carrying != null: return "Put the body down first."
	if not game.chests.borne.is_empty(): return "Put the chest down first."
	if p.gone or p.holding or p.taking or not p.doing in ["", "sit", "ride"]: return "Finish what you are doing first."
	var riding: Variant = game.get("riding")
	if p.doing == "ride" and riding is Object and riding.has_method("mounted") and not riding.mounted(): return "Finish what you are doing first."
	if not game.scenes.along.is_empty(): return "Somebody is walking with you. Finish that first."
	if to == "" or to == here(): return ""
	if not open_to(to): return "You do not know the way."
	return ""


func offers(at: Vector3) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not anywhere(): return out
	for s: Dictionary in stops():
		if s.at.distance_to(at) < NEAR: out.append({"label": "Travel", "act": game.open.bind("places"), "at": s.at + Vector3(0, 0.6, 0), "weight": 0.9})
	return out


# ------------------------------------------------------------------- going

## Sets off. Returns whether he did, once he is there.
func go(to: String) -> bool:
	var why := refuses(to)
	if to == here(): why = "You are already there."
	if why != "":
		game.note(why)
		game.cues.play("refuse")
		return false
	if not await game.prepare_packs(to): return false
	await _pass(to, hours(to))
	return true


func _pass(to: String, long: float) -> void:
	var began := Time.get_ticks_msec()
	trip = {"from": here(), "to": to, "hours": long, "done": 0.0}
	var fresh: bool = not game.state.reached.has(to)
	game.open("journey")
	var by_water := voyage(here(), to)
	if not by_water: game.cues.play("cart")
	# The card is on the screen before the work begins.
	if not game.testing: for i in 3: await get_tree().process_frame
	var data: Dictionary = game.packed()
	var left: Dictionary = game.left_here(data)
	_horses(data, left, game.state.elsewhere.get(to, {}))
	var was: Dictionary = game.state.move_to(to, left)
	was.erase("riding")
	for part: String in game.LEFT: data.erase(part)
	data.merge(was)
	game.state.elapsed += long * 60.0
	game.state.pass_time(long)
	data.state = game.state.pack()
	await game.raise_world(to, Callable() if game.testing else func(much: float, _next: float) -> void: trip.done = much * 0.9)
	var stands := Time.get_ticks_msec()
	game.begin(data)
	game.evict_world_packs()
	_arrive(long)
	trip.done = 1.0
	took = Time.get_ticks_msec() - began
	built = stands - began
	# Long enough to be read, however fast the machine is.
	if not game.testing:
		while Time.get_ticks_msec() - began < 3200: await get_tree().process_frame
	trip = {}
	game.open("")
	game.hours_gone(long)
	var travel_time := "%d hours by boat" if by_water else "%d hours on the road"
	game.note("%s after %s. %s" % [Places.row(to).name, travel_time % roundi(long), Places.row(to).travel.arrive.get("words", "")])
	if fresh and game.cinema.has("arrive_" + to) and not game.testing: game.tales.append("arrive_" + to)
	elif to == Places.first() and game.missions.doing("cold_tea") and not game.state.know("winter.arrived") and not game.testing:
		game.tales.append_array(game.cinema.ending("arrive_winter"))
	game.autosave()


## The horse under him comes along, or his favourite if it stands by. The others
## stay where he left them. Nothing of this where there are no horses.
func _horses(data: Dictionary, left: Dictionary, there: Dictionary) -> void:
	_brought_ids.clear()
	brought_one = false
	if not data.has("riding"): return
	var all: Dictionary = data.riding
	var comes := _coming.bind(all)
	var brought: Array = all.own.filter(comes).map(func(h: Dictionary) -> Dictionary: return h.duplicate(true))
	brought_one = not brought.is_empty()
	left.riding = all.merged({"on": 0, "own": all.own.filter(func(h: Dictionary) -> bool: return not comes.call(h))}, true)
	var goes: Dictionary = there.get("riding", {"favourite": 0, "last": 0}).duplicate(true)
	var existing: Array = goes.get("own", [])
	var used_ids := {}
	var next_id: int = maxi(int(all.get("next", 1)), int(goes.get("next", 1)))
	for h: Dictionary in existing:
		used_ids[int(h.id)] = true
		next_id = maxi(next_id, int(h.id) + 1)
	var on_id: int = int(all.get("on", 0))
	var fav_id: int = int(all.get("favourite", 0))
	for h: Dictionary in brought:
		h.stall = ""
		var hid: int = int(h.id)
		if used_ids.has(hid):
			var fresh_id := next_id
			next_id += 1
			if on_id == hid: on_id = fresh_id
			if fav_id == hid: fav_id = fresh_id
			hid = fresh_id
			h.id = fresh_id
		used_ids[hid] = true
		next_id = maxi(next_id, hid + 1)
		_brought_ids.append(hid)
	goes.merge({"on": on_id, "next": next_id, "own": existing + brought}, true)
	if not brought.is_empty(): goes.merge({"favourite": fav_id, "last": int(brought[0].id)}, true)
	data.riding = goes


## On the very spot, looking along the road.
func _arrive(_long: float) -> void:
	var a: Dictionary = game.world.site.travel.arrive
	var p: Node3D = game.player
	var at: Vector3 = game.spot(a.place, a.off)
	var under: Dictionary = game.ray(at + Vector3(0, 1.5, 0), at - Vector3(0, 2.0, 0), 1)
	p.velocity = Vector3.ZERO
	p.global_position = (under.position if under else at) + Vector3(0, 0.05, 0)
	p.yaw = deg_to_rad(float(a.yaw))
	p.pitch = 0.0
	var riding: Variant = game.get("riding")
	if riding is Object and riding.get("steeds") is Array:
		var slot := 0
		var offsets: Array[Vector3] = [Vector3(1.8, 0, 2.4), Vector3(-1.8, 0, 2.4), Vector3(2.8, 0, -1.6), Vector3(-2.8, 0, -1.6)]
		for s: Node3D in riding.steeds:
			if s == riding.get("on"):
				s.put(p.global_position, p.yaw)
			elif int(s.get("id")) in _brought_ids:
				var off: Vector3 = offsets[slot % offsets.size()]
				slot += 1
				s.put(game.ways.nearest(p.global_position + off.rotated(Vector3.UP, p.yaw)), p.yaw)
		_brought_ids.clear()
	game._sort_near()
	game._weigh()


# ------------------------------------------------------------ for whoever tests

## `-- place=border` opens a place and begins there, with the kit of a man who
## has come so far. For trying a place whose story does not exist yet.
static func asked() -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("place=") and a.trim_prefix("place=") in Places.all(): return a.trim_prefix("place=")
	return ""


func begin_in(id: String) -> void:
	var state: RefCounted = game.State.new()
	state.place = id
	for each: String in Places.all():
		state.reached[each] = true
		state.facts["place.%s.open" % each] = true
	for f: String in ["has.rifle", "has.pistol", "has.knife", "has.glass", "has.goggles", "has.vest"]: state.facts[f] = true
	state.clothes = ["townsman", "field"]
	state.bag.merge({"coin": 60, "rounds": 40, "pistol": 60, "hook": 1, "stone": 5, "flash": 3, "smoke": 3, "medkit": 2, "ration": 3, "crossbow": 1, "bolt": 12, "timber": 6, "salvage": 6}, true)
	state.armor = 100.0
	state.hour = 9.0
	game.begin({"state": state.pack()})
	_arrive(0.0)
	game.open("")
