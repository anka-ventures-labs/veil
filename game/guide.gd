extends RefCounted
## Where to go and how to get there: the point the mission wants, or one the
## player set on the map, the way to it on foot, and the cards that say that
## a mission has begun, moved on or been done.

## Seconds between two looks at the way.
const EVERY := 1.2
## What `tracked` begins with when it is a point set on the map: "@12.0,33.5".
const PIN := "@"

var game: Node3D
## The way on foot, from the player to the target. Empty if there is none.
var route := PackedVector3Array()
var metres := 0.0
## Cards waiting to be shown: {kind: begun, step, done, won or lost, title, text, left, long}
var cards: Array[Dictionary] = []
var _clock := 0.0
## What has an edge of gold now -> its meshes.
var _edged := {}
var _gold: StandardMaterial3D


func _init(of: Node3D) -> void:
	game = of


## {at, name, kind: mission, pin or person}, or empty.
func target() -> Dictionary:
	var id: String = game.state.tracked
	if id.begins_with(PIN):
		var p: PackedStringArray = id.substr(1).split(",")
		var at := Vector3(p[0].to_float(), 0.0, p[1].to_float())
		return {"at": game.ways.nearest(at + Vector3(0, _height(at), 0)), "name": "Waypoint", "kind": "pin"}
	if id == "trader":
		if game.state.place == "lingzhou" and int(game.state.missions.get("act", 1)) < 2 and not game.state.know("ma.met"):
			game.state.tracked = ""
			id = ""
		else:
			return {"at": game.marks.of("trader")[0].at, "name": game.world.site.trader, "kind": "person"} if not game.marks.of("trader").is_empty() else {}
	if id == "hideout": return {"at": _shelter(), "name": "Shelter", "kind": "pin"}
	if id != "":
		var who: Node3D = game.court.who(id)
		# Nobody is led to a place where nobody stands.
		if who and who.up() and not who.gone_away and (who.visible or who.away > 300.0 and not who.stop.get("away", false)): return {"at": who.global_position, "name": who.title, "kind": "person", "who": who}
		return {}
	var row: Dictionary = game.missions.followed()
	if row.is_empty() or game.missions.shut(row.id): return {}
	if row.id == "weather" and game.missions.two_roads() and game.missions.chosen(row.id).is_empty(): return {}
	if row.id == "bread_money" and game.state.know("bread.alert"):
		return {"at": game.spot("levy_post", [12, 0, 6]), "name": "Behind the cart", "kind": "mission"}
	var mark: Dictionary = game.missions.now(row.id).get("mark", {})
	var to: Variant = _where(row.id, mark)
	if to == null: return {}
	var f: Node3D = game.court.who(mark.who) if mark.has("who") else null
	var name_: String = f.title.left(1).to_upper() + f.title.substr(1) if f else ""
	if mark.has("perch"): name_ = game.perch(mark.perch).get("name", "")
	elif mark.has("notice"): name_ = "Notice board"
	elif mark.has("stop"): name_ = "To " + game.Places.row(mark.stop).name
	return {"at": to, "name": name_, "kind": "mission"}


## When and where somebody can be seen again who cannot be now.
func absent(id: String) -> String:
	var who: Node3D = game.court.who(id)
	if who == null: return ""
	for i in range(1, 49):
		var hour := fposmod(floorf(game.state.hour * 2.0) * 0.5 + i * 0.5, 24.0)
		if not who._stop_at(hour).get("away", false):
			var where: String = game.world.district(who.place_at(hour))
			return "not to be seen before %d:%02d, then in %s" % [int(hour), int(fmod(hour, 1.0) * 60.0), where]
	return "not to be seen"


## Those of a stage who look alike, while nobody can tell which of them counts:
## until one of the others falls, or he is struck or made out through a glass.
## Empty once he is known, and for any other stage.
func alike(id: String) -> Array:
	var s: Dictionary = game.scenes.stages.get(id, {})
	if s.is_empty() or s.over or not s.row.has("shades") or not s.row.has("ends_with"): return []
	var lord: Variant = s.who.get(s.row.ends_with)
	if not is_instance_valid(lord) or not lord.up(): return []
	if lord.hurt_at > 0.0 or lord.grit < lord.full_grit() or game.state.know("%s.%s.marked" % [id, s.row.ends_with]): return []
	var all: Array = [lord]
	for tag: String in s.row.shades:
		if not s.who.has(tag): continue
		var other: Variant = s.who[tag]
		if not is_instance_valid(other) or not other.up(): return []
		all.append(other)
	return all if all.size() > 1 else []


## Is this one of several who look alike, and is it not known yet who he is?
func masked(who: Node3D) -> bool:
	return who.has_meta("stage") and who in alike(str(who.get_meta("stage")).get_slice(".", 0))


## Where it is. Somebody who is not there yet will be where his day has him then.
func _where(id: String, mark: Dictionary) -> Variant:
	if mark.has("stage"):
		# Between them, so that the mark does not give him away.
		var same := alike(mark.stage)
		if not same.is_empty():
			var mid := Vector3.ZERO
			for w: Node3D in same: mid += w.global_position / same.size()
			return mid
	if mark.has("who") and game.missions.opens_in(id) > 0.0:
		var who: Node3D = game.court.who(mark.who)
		if who and who.up() and not who.gone_away: return who.place_at(float(game.missions.now(id).open[0]) + 0.1)
	return game.find(mark)


## The very spot where the step is done, and what is done there:
## {at, kind, does: words for the screen, radius: metres within which it can be
## done, who}. Kinds: talk, deal, shoot, look, listen, use, paper, chest, board,
## shelter, go. Empty where there is nothing to go to.
func goal() -> Dictionary:
	if game.state.tracked == "trader" and game.state.place == "lingzhou" and int(game.state.missions.get("act", 1)) < 2 and not game.state.know("ma.met"):
		game.state.tracked = ""
	if game.state.tracked != "":
		var t := target()
		if t.is_empty(): return {}
		var out := {"at": t.at, "kind": "go", "does": t.name, "radius": 4.0}
		if t.has("who"): out.merge({"kind": "talk", "does": "Talk to %s" % t.name, "radius": 2.0, "who": t.who}, true)
		return out
	var row: Dictionary = game.missions.followed()
	if row.is_empty() or game.missions.shut(row.id): return {}
	if row.id == "weather" and game.missions.two_roads() and game.missions.chosen(row.id).is_empty(): return {}
	var s: Dictionary = game.missions.now(row.id)
	var mark: Dictionary = s.get("mark", {})
	if row.id == "bread_money" and game.state.know("bread.alert"):
		return {"at": game.spot("levy_post", [12, 0, 6]), "kind": "go", "does": "Crouch behind the cart.", "radius": 3.0}
	if s.get("look", false) and (mark.has("stage") or mark.has("who")):
		var whom := objects()
		if whom.is_empty(): return {}
		return {"at": whom[0].global_position, "kind": "look", "does": s.text, "radius": 0.0, "who": whom[0]}
	# Something that the hands do there says best what it is. The first that may be done.
	for u: Dictionary in s.get("use", []):
		if u.has("when") and not game.story.holds(u.when): continue
		return {"at": game.task_position(u), "kind": "use", "does": u.label, "radius": float(u.get("reach", 3.0))}
	var to: Variant = _where(row.id, mark)
	if to == null: return {}
	# He is early. She will stand here, and does not yet.
	if mark.has("who") and game.missions.opens_in(row.id) > 0.0: return {"at": to, "kind": "go", "does": s.text, "radius": 4.0}
	if row.id=="ning_chest" and s.id=="bind":
		return {"at":to,"kind":"go","does":"Bandage Luo’s arm","radius":2.6}
	if row.id=="sand_school" and s.id=="row" and mark.has("stage"):
		return {"at":to,"kind":"go","does":"Strike from the saddle","radius":2.0}
	if s.get("escort",false): return {"at":to, "kind":"go", "does":s.text, "radius":3.0}
	if mark.has("horse"): return {"at": to, "kind": "use", "does": game.riding.mount_label(game.riding.mission_horse()), "radius": 2.8}
	if mark.has("stable"): return {"at": to, "kind": "use", "does": game.riding.stable_label(), "radius": 5.0}
	if mark.has("stop"): return {"at": to, "kind": "use", "does": "Travel", "radius": 4.0}
	if mark.has("listen"): return {"at": to, "kind": "listen", "does": "Listen", "radius": 9.0}
	if mark.has("talkers"): return {"at": to, "kind": "listen", "does": "Listen", "radius": 8.0}
	if mark.has("home"): return {"at": to, "kind": "go", "does": "Sleep here", "radius": 3.0, "sleep": true} if game.player.carrying == null else {"at": to, "kind": "go", "does": "Put him down here", "radius": 6.0}
	if mark.has("hideout"): return {"at": to, "kind": "shelter", "does": "Build your hideout", "radius": 3.0}
	if mark.has("group"): return {"at": to, "kind": "go", "does": "Stand in this group", "radius": 3.0}
	if mark.has("paper"): return {"at": to, "kind": "paper", "does": game.story.papers[mark.paper].title, "radius": 2.0}
	if mark.has("evidence"): return {"at": to, "kind": "chest", "does": "Take your weapons", "radius": 2.0}
	if mark.has("notice"): return {"at": to, "kind": "board", "does": "Notice board", "radius": 2.0}
	if mark.has("shelter"): return {"at": to, "kind": "shelter", "does": "Build your hideout", "radius": 3.0}
	if mark.has("who"):
		var who: Node3D = game.court.who(mark.who)
		# Dialogue and confrontation can have the same wording. Only an
		# explicit action on a person, such as searching them, needs a body.
		var deal: bool = s.get("deal", false)
		if who and not who.up():
			return {"at": to, "kind": "body" if deal else "wait", "does": s.text if deal else "Wait until %s wakes up" % who.title, "radius": 2.0, "who": who}
		return {"at": to, "kind": "deal" if deal else "talk", "does": s.text if deal else "Talk to %s" % who.title, "radius": 2.0, "who": who}
	if mark.has("stage"):
		var all := objects()
		if not all.is_empty() and all[0] is StaticBody3D: return {"at": all[0].global_position, "kind": "shoot", "does": s.text, "radius": 0.0}
		return {"at": to, "kind": "deal" if s.get("deal", false) else "talk", "does": s.text, "radius": 3.0, "who": all[0] if not all.is_empty() and alike(mark.stage).is_empty() else null}
	return {"at": to, "kind": "go", "does": s.text, "radius": s.get("radius",6.0)}


## What the step is about, as things in the world: jars and weights to be shot,
## whoever is to be met or dealt with. Drawn with an edge of gold and brackets.
func objects() -> Array:
	if game.state.tracked != "": return []
	var row: Dictionary = game.missions.followed()
	if row.is_empty() or not game.missions.here(row.id) or game.missions.opens_in(row.id) > 0.0: return []
	# While he is led to where he stands for it, what he will aim at shows already.
	var s: Dictionary = game.missions.now(row.id)
	var mark: Dictionary = s.get("mark", {})
	if s.has("stand"): mark = game.missions.step_of(row.id).get("mark", {})
	if mark.has("stage"):
		var stage: Dictionary = game.scenes.stages.get(mark.stage, {})
		# Only one of them is meant.
		if mark.has("tag"):
			var same := alike(mark.stage)
			if not same.is_empty(): return same
			var one: Node3D = game.scenes.actor("%s.%s" % [mark.stage, mark.tag])
			return [one] if one and one.up() else []
		var things_dict: Dictionary = stage.get("things", {})
		if not things_dict.is_empty():
			var things: Array = []
			for t: Variant in things_dict.values():
				if is_instance_valid(t) and t.visible: things.append(t)
			if not things.is_empty(): return things
		if stage.is_empty(): return []
		var out: Array = []
		for w: Variant in game.scenes._meant(mark.stage):
			if is_instance_valid(w) and w.up(): out.append(w)
		return out
	if mark.has("who"):
		var who: Node3D = game.court.who(mark.who)
		if who and who.up() and who.visible and not who.gone_away and (s.get("look", false) or not game.missions.options(row.id).is_empty()): return [who]
	return []


## The edge of gold round what is to be shot, as thick as it needs to be seen.
func edge() -> void:
	var objs := objects()
	var now: Array = []
	for o: Variant in objs:
		if o is StaticBody3D: now.append(o)
	if not _edged.is_empty():
		var drop: Array = []
		for o: Variant in _edged:
			if not is_instance_valid(o) or not (o in now):
				for m: Variant in _edged[o]: if is_instance_valid(m): m.material_overlay = null
				drop.append(o)
		for o: Variant in drop: _edged.erase(o)
	if now.is_empty(): return
	if _gold == null:
		_gold = StandardMaterial3D.new()
		_gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_gold.cull_mode = BaseMaterial3D.CULL_FRONT
		_gold.grow = true
		_gold.disable_fog = true
	_gold.albedo_color = Color(1.0, 0.72, 0.18).lerp(Color(1.0, 0.93, 0.62), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.005))
	var p_pos: Vector3 = game.player.global_position
	for o: Node3D in now:
		if not _edged.has(o): _edged[o] = o.find_children("*", "MeshInstance3D", true, false)
		_gold.grow_amount = clampf(o.global_position.distance_to(p_pos) * 0.0005, 0.012, 0.09)
		for m: MeshInstance3D in _edged[o]:
			m.material_overlay = _gold
			m.visibility_range_end = 0.0


func _height(at: Vector3) -> float:
	var land: Variant = game.world.get("country")
	return land.height(at.x, at.z) if land else 0.0


func _shelter() -> Vector3:
	if game.state.base >= 0: return game.home_at()
	var me: Vector3 = game.player.global_position
	var best: Vector3 = game.marks.of("hideout")[0].at
	for m: Dictionary in game.marks.of("hideout"):
		if m.at.distance_to(me) < best.distance_to(me): best = m.at
	return best


## Sets a point on the map to go to, or takes it away if it was there already.
func pin(x: float, z: float) -> void:
	var was: Dictionary = target() if game.state.tracked.begins_with(PIN) else {}
	if not was.is_empty() and Vector2(was.at.x - x, was.at.z - z).length() < 14.0: game.state.tracked = ""
	else: game.state.tracked = "%s%.1f,%.1f" % [PIN, x, z]
	look()


func look() -> void:
	route = PackedVector3Array()
	metres = 0.0
	var to := target()
	if to.is_empty(): return
	var me: Vector3 = game.player.global_position
	metres = me.distance_to(to.at)
	# The crosshairs should move to the terrace. Never guide the player's
	# feet over the edge of the shrine to the physical jars below it.
	if game.state.tracked=="" and game.missions.followed().get("id","")=="butts" and game.missions.frontier and game.missions.frontier.at_line():return
	if game.state.tracked=="" and game.missions.step_of("back_way").get("id","") in ["box","down"] and game.player.global_position.y > 2.45: return
	if game.state.tracked=="" and game.missions.followed().get("id","")=="mountain_kept" and game.missions.now("mountain_kept").get("id","")=="zero": return
	var pin: bool = game.state.tracked.begins_with(PIN)
	if metres < (4.0 if pin else 1.45):
		if pin:
			game.state.tracked = ""
			game.note("You have reached your waypoint.")
		return
	var end: Vector3 = game.ways.nearest(to.at)
	var way: PackedVector3Array = game.ways.find(me, end)
	# The shortest foot route clips the outside of the eastern tower.
	# Lead the rider along Hu's practice road, then rejoin the caravan line.
	if game.state.place=="border" and game.riding.on and game.state.tracked=="" and game.missions.followed().get("id","")=="pay_caravan" and me.x<181. and end.x>290. and absf(me.z)<90.:
		var gate:Vector3=game.ways.nearest(Vector3(191,0,6.3))
		var road:PackedVector3Array=game.ways.find(me,gate)
		var rest:PackedVector3Array=game.ways.find(gate,end)
		if road.size()>1 and rest.size()>1 and road[-1].distance_to(gate)<2. and rest[0].distance_to(gate)<2.:
			road.append_array(rest.slice(1))
			way = road
	# A way that ends far from where it should is worse than none.
	if way.size() < 2 or way[-1].distance_to(end) > 12.0: return
	route = way
	metres = 0.0
	for i in range(1, way.size()): metres += way[i - 1].distance_to(way[i])


func refresh() -> void:
	_clock = 0.0


func tick(dt: float) -> void:
	if DisplayServer.get_name() != "headless" and (not _edged.is_empty() or Engine.get_physics_frames() % 4 == 0): edge()
	_clock -= dt
	if _clock <= 0.0:
		_clock = EVERY
		look()


# -------------------------------------------------------------------- cards

func retire(id: String) -> void:
	for i in range(cards.size()-1,-1,-1):
		var c := cards[i]
		if c.kind=="step" or c.get("mission","")==id and c.kind=="begun":
			cards.remove_at(i)


func card(kind: String, title: String, text := "") -> void:
	# A step is only worth saying if nothing larger waits to be said.
	if kind == "step" and not cards.is_empty(): return
	var long: float = {"begun": 7.5, "done": 6.5, "step": 4.5, "won": 7.0, "lost": 7.0}[kind]
	cards.append({"kind": kind, "title": title, "text": text, "left": long, "long": long})


## Called while the game is played, so that no card runs out behind a page.
func turn(dt: float) -> void:
	if cards.is_empty(): return
	cards[0].left -= dt
	if cards[0].left <= 0.0: cards.pop_front()
