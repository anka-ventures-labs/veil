extends RefCounted
## What the player has to demonstrate personally on the way to Shen's
## ledger. A rented uniform or a previously visited roof isn't a lesson.

const HAY := Vector3(-20,0,53.5)
const BESIDE := [-18.55,0,53.25]
const YARD := Vector3(-42,0,42)
const HOOK := Vector3(30.8,0,108.95)
var game: Node3D
var _passed := 0.0
var _rope := false


func _init(of: Node3D) -> void:
	game = of


func _step(id: String) -> String:
	return game.missions.step_of(id).get("id","")


func _at_cart() -> bool:
	return game.player.doing == "hide" and game.player.hiding_at.distance_to(HAY) < 2.1


func tick() -> void:
	if game.state.place != "lingzhou": return
	var phase := _step("borrowed_coat")
	if phase != "": _uniform(phase)
	if game.missions.doing("back_way"): _climb()
	elif _rope: _rope = false


func _uniform(phase: String) -> void:
	var p: Node3D = game.player
	var state: RefCounted = game.state
	var at_hay := _at_cart()
	var guard: bool = state.worn == "watchman"
	# If the player lost the coat on arrest they can return to Mei's
	# bundle. Never reimburse the arrest or touch an owned outfit.
	if at_hay and not "watchman" in state.clothes and phase in ["hide","coat","street","gate","copy"]:
		state.clothes.append("watchman")
		game.note("Mei left a second uniform under the straw.")
	if phase == "hide" and at_hay: state.facts["cloth.sheltered"] = true
	if phase == "coat" and at_hay and guard: state.facts["cloth.dressed"] = true
	if phase == "street" and guard and not p.hidden and p.doing == "": state.facts["cloth.out"] = true
	if phase == "gate":
		var legal: bool = guard and p.global_position.distance_to(YARD) < 3.0 and not p.hidden and not p.armed and p.wields == "" and not p.carrying and not p.crouched and not p.running
		if legal and game.disguise.verdict() == 0 and not game.watch.hunted():
			_passed += 0.1
			if _passed >= .55: state.facts["cloth.through"] = true
		else: _passed = 0.0
	if phase == "back" and at_hay: state.facts["cloth.back"] = true
	if phase == "change" and at_hay and state.worn == "townsman": state.facts["cloth.home"] = true
	if phase == "leave" and not p.hidden and p.doing == "" and state.worn == "townsman": state.facts["cloth.left"] = true


func _climb() -> void:
	var p: Node3D = game.player
	var s: RefCounted = game.state
	var phase := _step("back_way")
	if not s.has("hook") and phase in ["wall","up","box","down"]:
		s.give("hook",1)
	# The ladder used here has a real landing from the hook's ray test.
	# Crossing the eaves by jumping from another roof doesn't count.
	if p.doing == "ladder" and p._ladder.has("land") and p._ladder.at.distance_to(HOOK) < 6.5:
		_rope = true
	var at: Vector3 = p.global_position
	if phase in ["wall","up"] and at.distance_to(HOOK) < 2.4 and at.y < 1.:
		s.facts["line.under"] = true
	if _rope and phase in ["wall","up"] and at.y > 2.5 and p.doing == "" and absf(at.z-112.)<3.8 and absf(at.x-HOOK.x)<5.:
		s.facts["line.above"] = true
		_rope = false
	if phase == "down" and p.doing == "" and at.y < 1.0 and at.distance_to(HOOK) < 5.5 and at.z < 110.:
		s.facts["line.below"] = true


func return_line(feet: Vector3, dir: Vector3) -> Dictionary:
	if feet.y < 2.45 or feet.y>5.5 or absf(feet.x-HOOK.x)>5.5 or feet.z < 109.9 or feet.z>114.25 or dir.z > -.51: return {}
	if _step("back_way") not in ["up","box","down"] and not game.state.know("line.above"): return {}
	var edge := Vector3(feet.x,0,109.56)
	var ground: Dictionary = game.ray(edge+Vector3.UP, edge-Vector3.UP, 1)
	if ground.is_empty(): return {}
	var top: Dictionary = game.ray(Vector3(feet.x,6.5,112.015),Vector3(feet.x,1.8,112.015),1)
	if top.is_empty(): return {}
	var floor_: Vector3 = ground.position
	var tiles: Vector3 = top.position + Vector3.UP*.05
	if not game.player._room(tiles, game.player.STAND): return {}
	return {"at":floor_, "yaw":PI, "height":tiles.y-floor_.y, "land":tiles, "up":false}


func _to(s: Dictionary, text: String, help: String, at: Array) -> Dictionary:
	var out := s.merged({"text":text,"help":help,"mark":{"spot":at},"radius":1.3},true)
	out.erase("use")
	return out


func instructions(id: String, s: Dictionary) -> Dictionary:
	var p: Node3D = game.player
	var state: RefCounted = game.state
	if id == "borrowed_coat":
		var need_coat: bool = s.id in ["coat","street","gate","copy"] and state.worn != "watchman"
		var need_change: bool = s.id in ["change","leave"] and state.worn != "townsman"
		if (s.id in ["coat","change"] or need_coat or need_change) and not _at_cart():
			return _to(s,"Get back under the straw.","Use {use} at the hay cart. You can change safely inside.",BESIDE)
		if _at_cart() and (need_coat or need_change):
			var coat := "Guard’s uniform" if need_coat else "Farmer’s coat"
			return _to(s,"Change into the %s." % coat, "Open clothes with {dress}. Pick %s and wait for the change to finish before you climb out." % coat,BESIDE)
		if s.id in ["gate","copy"] and p.hidden:
			return _to(s,"Climb back out.","Press {use}. Walk between the two guards with empty hands.",BESIDE)
		# Passing between them is the point of the lesson. A direct
		# diagonal to the cart goes straight through the east guard.
		if s.id=="back" and p.global_position.z < 51.4 and p.global_position.distance_to(YARD) < 23.:
			return _to(s,"Walk out between the guards.","Stay in uniform. Go straight through, then turn left to the hay cart.",[-42,0,54])
		if s.id == "gate" and p.global_position.distance_to(YARD) < 4.:
			if p.armed or p.wields != "": return s.merged({"help":"Stow your weapon. A uniform won’t hide a gun."},true)
			return s.merged({"help":"Stand still and upright. Watch the suspicion meter clear."},true)
	if id == "back_way":
		if s.id in ["wall","up","box","down"] and p.doing=="ladder":
			var dir := "{back}" if s.id=="down" else "{forward}"
			return _to(s, "Lower yourself to the street." if s.id=="down" else "Climb onto the tiles.", "Hold %s until both feet are clear." % dir, [30.8,0,108.95])
		if s.id in ["up","box"] and p.global_position.y < 1.0:
			return _to(s, "Climb to the roof beside the teahouse.", "Face the wall from one pace back. Press {use} when Climb appears, then hold {forward} to the top.",[30.8,0,108.95])
	if id in ["haws","strings"] and s.id=="buy" and game.state.know("paid."+id) and not state.has(id):
		return s.merged({"help":"Ma covered the first one. Trade with him for another in the market."},true)
	if id == "third_spear" and s.id == "roll" and state.worn != "watchman":
		return s.merged({"help":"Wear Mei’s uniform before entering the barracks. You can change with {dress} in cover."}, true)
	return s

