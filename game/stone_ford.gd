extends RefCounted
## The three visits to the farm. Mission steps and durable facts live with the
## rest of the story. Only the sentry's attention and local retries are transient.

var game: Node3D
var _signal := Vector3.INF
var _attention := 0.0
var _caught := 0.0
var _spoken := -10.0
var _retry := {}
var _snap := ""
var _returning := false

func _init(of: Node3D) -> void:
	game = of


func step(id: String) -> String:
	if not game.missions.doing(id): return ""
	return game.missions.step_of(id).get("id", "")


func modern() -> bool:
	return not game.state.missions.get("original_levy", false) and not game.state.missions.get("before_field_ride", false)


func _close(place: String, off: Array, reach: float) -> bool:
	return game.player.global_position.distance_to(game.spot(place, off, false)) < reach


func _hint(words: String) -> void:
	if game.state.elapsed - _spoken < 1.4: return
	_spoken = game.state.elapsed
	game.ui.hud.tell(words, false)


func _ensure(item: String, amount: int) -> void:
	if not game.state.has(item): game.state.give(item, amount)


func _stage(id: String) -> void:
	if not game.scenes.stages.has(id): game.scenes.set_up(id)


func evening() -> void:
	if game.state.hour >= 18.6 or game.state.hour < 5.0: return
	var hours: float = game.state.until(18.6)
	game.state.pass_time(hours)
	game.state.elapsed += hours * 60.0
	game.story.run_late()
	game.hours_gone(hours)


func tick(dt: float) -> void:
	if game.player.gone or _returning or not modern(): return
	if game.missions.doing("bread_money"):
		var here := step("bread_money")
		if here in ["low", "stone", "purse", "clear"]:
			_stage("toll")
			_steal(here, dt)
	elif game.missions.doing("the_threshold"):
		var here := step("the_threshold")
		if here in ["hold", "kou"]:
			_stage("doormen" if here == "hold" else "collector")
			_checkpoint(here)
		else: _forget()
	elif game.missions.doing("night_shift"):
		match step("night_shift"):
			"make":
				if not game.state.know("ford.made"):
					_ensure("timber", 1)
					_ensure("salvage", 1)
			"dark":
				if game.goggles.on and _close("farm_field", [2, 0, 2], 4.0): game.state.facts["ford.dark"] = true
			"sound": _ensure("cracker", 2)
			"bed":
				if game.goggles.on: game.state.facts.erase("ford.off")
				else: game.state.facts["ford.off"] = true
	elif game.missions.doing("fen_tools") and step("fen_tools") == "take":
		_stage("wheelbarrow")
	elif game.missions.doing("thunder"):
		_ridge(dt)


## A stone has to land on the road. The guard then walks to that sound in
## the world. Let a beginner try again from the cart without raising a manhunt.
func landed(kind: String, at: Vector3) -> void:
	if kind == "cracker" and step("night_shift") == "sound":
		if at.distance_to(game.spot("farm_field", [2, 0, -6], false)) < 7.0:
			game.state.facts["ford.spark"] = true
		else: _hint("Aim into the marked patch of field and try again.")
	if kind != "stone" or step("bread_money") not in ["stone", "purse", "clear"]: return
	if at.distance_to(game.spot("levy_post", [8, 0, -3], false)) > 5.5:
		if not game.state.know("bread.lured"): _hint("Land a stone in the road, beyond the cart.")
		return
	if game.state.know("bread.alert") or not game.player.low(): return
	if at.distance_to(game.spot("levy_post", [2, 0, 4.4], false)) < 5.0: return
	if _attention > 17.0: return
	_distract(at)


func _distract(at: Vector3) -> void:
	var guard: Variant = game.scenes.actor("toll.sentry")
	if not is_instance_valid(guard): return
	_signal = game.ways.nearest(at)
	_attention = 26.0 if game.state.difficulty == "traveller" else 20.0
	guard.face(null)
	guard.go(_signal, 2.5, true)
	game.say(guard, "Who's on the road?", 26.0)
	game.state.facts["bread.lured"] = true


func by_cart() -> bool:
	return _close("levy_post", [12, 0, 6], 3.1)


func _steal(here: String, dt: float) -> void:
	var p: Node3D = game.player
	var flags: Dictionary = game.state.facts
	var cart := by_cart()
	if here == "low" and cart and p.low(): flags["bread.cover"] = true
	if here == "stone" or cart: _ensure("stone", 4)
	var guard: Variant = game.scenes.actor("toll.sentry")
	if not is_instance_valid(guard): return
	var purse: Vector3 = game.spot("levy_post", [2, 0, 4.4], false)
	var post: Vector3 = game.spot("levy_post", [4, 0, 1], false)
	# Stepping away from a lesson or reloading shouldn't leave the sentry
	# turning towards a chest while the player is halfway through opening it.
	if _signal == Vector3.INF and flags.has("bread.lured") and not flags.has("bread.alert"):
		_distract(game.spot("levy_post", [8, 0, -3], false))
	_attention = maxf(0.0, _attention - dt)
	if flags.has("bread.alert"):
		guard.face(p.global_position)
		if not (cart and p.low()): return
		flags.erase("bread.alert")
		_caught = 0.0
		guard.face(null)
		guard.go(post, 1.7, true)
		_hint("He lost you. Throw another stone into the road.")
		return
	if _attention <= 0.0:
		if not guard.walking():
			if guard.global_position.distance_to(post) > 1.0:
				guard.face(null)
				guard.go(post, 1.7, true)
			else: guard.face(purse)
	elif not guard.walking():
		guard.face(_signal + (_signal - purse).normalized() * 3.0)
	if here not in ["purse", "clear"]: return
	var distance: float = guard.global_position.distance_to(p.global_position)
	var facing: float = guard.forward().dot((p.global_position - guard.global_position).normalized())
	var spotted: bool = not cart and (distance < 1.5 or (distance < (8.5 if p.low() else 12.5) and (facing > 0.42 or not p.low()) and game.clear(guard.eye(), p.chest())))
	_caught = minf(1.0, _caught + dt) if spotted else maxf(0.0, _caught - dt * 1.7)
	if _caught >= 0.7:
		guard.halt()
		game.say(guard, "Step away from there!", 27.0)
		_attention = 0.0
		flags["bread.alert"] = true
		_hint("He saw you. Get low and go back to the cart.")
		return
	if here == "clear" and p.low() and _close("levy_post", [19, 0, 10], 4.0):
		flags["bread.clear"] = true


## During the first visit there is no warrant for anyone's death. All
## combat still goes through the normal combat director and damage model.
func courtyard() -> bool:
	return step("the_threshold") in ["hold", "kou"]


func visitor(who: Node3D) -> bool:
	return who.get_meta("stage", "") in ["doormen.left", "doormen.right", "collector.kou"]


func withdraw(_id: String, who: Node3D) -> void:
	if not is_instance_valid(who) or who.up() or not visitor(who): return
	# The soldiers take their own men home. They mustn't wake on their old
	# duty stations, remain lootable or be counted twice in a save.
	game.bodies.rows.erase(game.bodies.row_of(who))
	game.watch.guards.erase(who)
	who.remove_from_group("watch")
	who.visible = false
	who.queue_free()


func at_cart() -> bool:
	return modern() and step("bread_money") in ["low", "stone", "purse", "clear"] and _close("levy_post", [4,0,1], 46.0)


func refuses(e: InputEvent) -> bool:
	if not modern(): return false
	var bare := courtyard()
	var quiet := at_cart()
	if quiet and e.is_action_pressed("whistle"):
		_hint("A whistle brings him here. Use a stone to send him away.")
		return true
	if quiet and e.is_action_pressed("throw") and not game.throwing.held:
		game.equip("stone")
	if not bare and not quiet: return false
	if quiet and (e.is_action_pressed("fire") or e.is_action_pressed("reload") or e.is_action_pressed("takedown")):
		if game.throwing.held and game.throwing.kind == "stone" and e.is_action_pressed("fire"): return false
		_hint("Stay low. Lan needs the money back quietly.")
		return true
	for key: String in ["kill", "draw", "wheel", "swap", "slot1", "slot2", "slot3", "slot4", "slot5", "slot6", "slot7", "slot8"]:
		if not e.is_action_pressed(key): continue
		if quiet and key == "slot8":
			game.equip("stone")
			return true
		_hint("Keep it quiet. Use a stone." if quiet else "Keep the blades away from the family. Use your hands.")
		return true
	return false


func entering(id: String, here: String) -> void:
	if id == "the_threshold" and here == "hold":
		game.equip("")
		game.throwing.cancel()
	elif id == "bread_money" and here == "low":
		game.equip("")
		game.throwing.cancel()
	elif id == "bread_money" and here == "return": game.equip("")
	elif id == "night_shift" and here == "bed": game.equip("")


func _checkpoint(phase: String) -> void:
	if _snap == phase or game.page != "" or not game.tales.is_empty() or not game.endings.is_empty(): return
	_snap = phase
	_retry = game.packed().duplicate(true)


func _forget() -> void:
	_snap = ""
	_retry = {}


func can_retry() -> bool:
	return not _retry.is_empty() and (courtyard() or on_ridge())


func retry() -> void:
	if _returning or not can_retry(): return
	_returning = true
	call_deferred("_restore")


func _restore() -> void:
	if game.ford != self: return
	var caption := "Back at the gate. Hold your ground." if courtyard() else "Too late. Try the shot again from the ledge."
	game.begin(_retry)
	game.open("")
	game.note(caption)


## The climb to the lookout and the shot are separate. The bell buys time
## to get up the path. Kou raises his arm only once Tang can see the yard.
func on_ridge() -> bool:
	return modern() and step("thunder") in ["scout", "stop"] and not game.state.know("levy.over")


func clock() -> float:
	if not on_ridge(): return -1.0
	return game.state.missions.get("ridge_seconds", -1.0)


func _ridge(dt: float) -> void:
	var m: Dictionary = game.state.missions
	if step("thunder") == "ledge": return
	if not on_ridge():
		m.erase("ridge_seconds")
		_forget()
		return
	_stage("levy")
	if not game.tales.is_empty() or not game.endings.is_empty(): return
	var window := 32.0 if game.state.difficulty == "traveller" else 20.0
	if not m.has("ridge_seconds"): m.ridge_seconds = window
	var target: Variant = game.scenes.actor("levy.captain")
	if is_instance_valid(target) and game.player.scoped and game.rifle.which == "rifle" and step("thunder") == "scout":
		# Movement with a controller needn't place the reticle precisely on
		# a man's coat to recognise the group at the farm.
		var sight: Vector3 = -game.view.global_basis.z
		if sight.dot(game.view.global_position.direction_to(target.eye() - Vector3.UP * 0.43)) > 0.998:
			game.scenes.looked_at(target)
	if _snap != "ledge":
		_checkpoint("ledge")
		if _retry.is_empty(): return
		# Save/resume keeps the remaining seconds. A failed rescue always
		# retries with a full window at the perch, even after a late save.
		_retry.state.missions.ridge_seconds = window
		_retry.state.missions.at.thunder = game.missions.row("thunder").steps.find_custom(func(s: Dictionary) -> bool: return s.id == "scout")
		_retry.state.facts.erase("levy.captain.marked")
		_retry.player.at = game.perch("farm_ledge").at + Vector3.UP * 0.08
	m.ridge_seconds = maxf(0.0, float(m.ridge_seconds) - dt)
	if m.ridge_seconds <= 0.0: retry()

