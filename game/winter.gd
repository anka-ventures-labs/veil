extends RefCounted
## The last journey through Lingzhou. The two pieces of information that
## let a servant through the gate are the uniform and the watchword.
var game: Node3D
var _inside := 0.0
var _choice := ""
var _pail: Node3D
var _linen: Node3D
var _dust: Node3D
var _loads := {}


func _init(of: Node3D) -> void:
	game = of
	if game.state.missions.get("original_palace", false): return
	for row: Dictionary in game.story.gossip:
		if row.id == "palace_guard":
			row.must = true
			row.when = ["doing night_tea", "pot.linen", "!zhao.ill"]
			row.lines = [[0, "The kitchen sent the tea back. You left it on the steps."],
				[1, "He sent us out. Said the sound of my breathing kept him awake."],
				[0, "Then let the servant take it in. Grey coat, through the middle. No need to wake the captain."]]
			row.gives = ["fact zhao.ill", "note The guards will let a servant through the palace gate."]
	# It is possible to come to the city before the Emperor does.
	# The winter court brings its papers with it.
	for id: String in ["granary_count", "clan_letters", "physician_note"]:
		game.story.papers[id].when = ["mission night_tea"]


func entered(id: String, s: Dictionary) -> void:
	var state: RefCounted = game.state
	if state.missions.get("original_palace", false): return
	if id == "weather" and s.id == "wait":
		if state.missions.has("call_day") or state.know("storm.back"): return
		# Four hours at the very least. A meal just before dawn leaves
		# another day for the last visits. Save the absolute date.
		var day: int = state.day + (1 if state.hour >= 1.0 else 0)
		state.missions.call_day = day
		state.later.append([day * 24.0 + 5.0, "fact storm.back"])


func tick() -> void:
	var st: RefCounted = game.state
	if st.place != "lingzhou" or st.missions.get("original_palace", false): return
	var m: RefCounted = game.missions
	var phase: String = m.step_of("night_tea").get("id", "")
	if DisplayServer.get_name() != "headless":
		# Unload at each real destination, just clear of the marked approach.
		if m.doing("first_cart") or m.doing("seed_return") or _loads:
			var seam: String = m.step_of("first_cart").get("id","")
			var sacks: String = m.step_of("seed_return").get("id","")
			_stack("cart", seam in ["seam", "claim"], "palace_gate", [-5.18,0,8.42],.125)
			_stack("yard", sacks != "", "farm_yard", [-1.34,0,-.42],.73)
			_stack("mill", sacks == "share", "farm_gate", [-1.276,0,1.89],.75)
		var gust: bool = m.doing("weather") and st.know("storm.back")
		if gust and not _dust and game.world.has_method("show_now"):
			_dust = preload("res://game/sets/ford_wind.gd").new()
			game.stage.add_child(_dust)
			_dust.arrive(game.world)
		if _dust: _dust.visible = gust
		var laid: bool = phase == "bundle" or (st.know("pot.linen") and not "servant" in st.clothes and (m.doing("night_tea") or m.doing("empty_granary") or m.doing("chair")))
		if laid and not _linen:
			_linen = preload("res://game/sets/field_bundle.gd").new()
			game.stage.add_child(_linen)
			_linen.lay(game.spot("palace_arch", [-5, 0, 3.2]), false)
		if _linen: _linen.visible = laid
	if phase in ["dress", "pass"] or m.doing("empty_granary") or m.doing("chair"):
		if not "servant" in st.clothes and st.know("pot.linen"):
			var laundry: Vector3 = game.spot("palace_arch", [-5, 0, 3.2])
			if game.player.global_position.distance_to(laundry) < 3.0:
				st.clothes.append("servant")
				game.note("Madam Xu left a spare change at the arch.")
	if phase == "pass" or m.doing("empty_granary"):
		_carry(phase == "pass" or not st.know("zhao.clans"))
	elif _pail: _pail.visible = false
	if phase != "pass": return
	var p: Node3D = game.player
	var walking: bool = not p.running and not p.crouched and not p.hidden and p.doing == "" and not p.carrying and not game.riding.mounted()
	if st.worn == "servant" and walking and not p.armed and p.wields == "" and game.disguise.verdict() == 0 and game.watch.calm() and p.global_position.distance_to(Vector3(0, 0, -72)) < 3.6:
		_inside += 0.1
		if _inside >= 0.4: st.facts["pot.inside"] = true
	else: _inside = 0.0


func _stack(kind: String, needed: bool, place: String, offset: Array, turn: float) -> void:
	if not needed:
		if _loads.has(kind):
			_loads[kind].queue_free()
			_loads.erase(kind)
		return
	if _loads.has(kind): return
	var load_:Node3D = preload("res://game/sets/seed_cart.gd").new()
	game.stage.add_child(load_)
	var at: Vector3 = game.spot(place,offset,false)
	var floor_: Dictionary = game.ray(at+Vector3.UP, at+Vector3.DOWN*2.6, 1)
	if floor_: at.y = floor_.position.y
	load_.load_up(at,turn,kind,game.state.fates.get("zhao","")=="dead")
	_loads[kind] = load_


func _carry(delivering: bool) -> void:
	if DisplayServer.get_name() == "headless": return
	var p: Node3D = game.player
	var show: bool = delivering and game.page == "" and game.state.worn == "servant" and p.doing == "" and not p.hidden and not p.gone and not p.armed and p.wields == "" and not p.carrying and not p.crouched and not game.fight.busy() and not game.riding.mounted()
	if show and not _pail:
		_pail = preload("res://game/sets/tea_carrier.gd").new()
		game.stage.add_child(_pail)
		_pail.carry(p.person)
	if _pail: _pail.visible = show


func guide(id: String, s: Dictionary) -> Dictionary:
	var st: RefCounted = game.state
	if st.missions.get("original_palace", false): return s
	if id == "weather" and s.id == "wait" and st.missions.has("call_day"):
		return s.merged({"help":"Listen for the dawn drum on day %d at 05:00. Rest at the farm or press {wait}. You can still visit people after you hear the call." % st.missions.call_day}, true)
	if id == "weather" and s.id == "choose" and not st.missions.get("ways", {}).has("weather"):
		# No implicit vote for leaving. Both destinations are active.
		return s.merged({"mark": {"place":"farm_gate"}, "free":true}, true)
	if id in ["night_tea", "empty_granary", "chair"] and not "servant" in st.clothes and st.know("pot.linen"):
		return {"text":"Go back to the laundry bundle.", "help":"Madam Xu left a spare servant’s coat at the foot of the stone arch.", "mark":{"place":"palace_arch", "off":[-5,0,3.2]}}
	if id == "first_cart" and s.id == "seam" and st.fates.get("zhao", "") == "dead":
		return s.merged({"text":"Get the seed out in the confusion.", "help":"The drivers have one cart they can get through. Check for three red stitches, near the west post of the gate."},true)
	return s


func decision(route: String) -> void:
	if not route in ["home", "stay"] or game.missions.step_of("weather").get("id", "") != "choose": return
	_choice = route
	game.open("crossing")


func leaving() -> bool:
	return _choice == "home"


func confirm() -> void:
	if game.page != "crossing" or _choice.is_empty(): return
	if game.missions.step_of("weather").get("id","") != "choose": return
	# This slot is never in the regular Continue order. A matching stamp
	# stops an old campaign's ending linking to a different playthrough.
	var st: RefCounted = game.state
	st.missions.last_call = str(Time.get_unix_time_from_system()) + "-" + str(Time.get_ticks_usec())
	if not game.save("storm"):
		st.missions.erase("last_call")
		game.open("")
		return
	st.facts["went.home" if leaving() else "stayed"] = true
	_choice = ""
	game.open("")
	game.missions.look()

