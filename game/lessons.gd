extends RefCounted
## Teaches by doing. One card at a time says which key does what, when it is
## first of use, and goes when it has been done. game/story/lessons.json, in
## order:
##   id     and `after`, a lesson that has to be learnt first
##   when   words of story.gd that must hold       now   words of _now below
##   text   what to press, {action} is drawn as a key
##   thumbs the same for a touch screen, where it is done in another way
##   done   words of _now, one of which ends it    secs  or it goes by itself
##   at     followed mission/step names which make this instruction useful
##   priority   a momentary opportunity can interrupt a general reminder
## Everything is remembered in the campaign, and can be turned off.

const LEAST := 1.6

var game: Node3D
var rows: Array = []
var notes: RefCounted
## The lesson on the screen, and for how long. `over` counts down once it is done.
var row := {}
var age := 0.0
var over := -1.0
var _rest := 0.0
var _turned := 0.0
var _went := 0.0
var _was := Vector2.ZERO
var _at := Vector3.ZERO
var _did := {}
var _step := ""
var _observing := false


func _init(of: Node3D) -> void:
	game = of
	rows = game.story.read("lessons")
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("priority",0)) > int(b.get("priority",0)))
	notes = preload("res://game/fieldbook.gd").new(game)


## Tells that something was done, by the name of its key.
func did(what: String) -> void:
	_did[what] = true
	# A book may open, advance a mission and close between two ticks.
	if what in ["help", "manual", "map", "bag", "wait"]:
		game.state.facts["lesson." + what] = true


func knows(id: String) -> bool:
	return game.state.know("lesson." + id)


func _now(word: String) -> bool:
	var p: Node3D = game.player
	if word.begins_with("!"): return not _now(word.substr(1))
	match word:
		"turned": return _turned > 0.7
		"walked": return _went > 2.5
		"armed": return p.armed
		"scoped": return p.scoped
		"breath": return p.holding_breath
		"rifle": return game.state.know("has.rifle")
		"crouched": return p.crouched
		"running": return p.running
		"climbed": return p.doing == "mantle" or _did.has("jump")
		"empty": return p.armed and game.rifle.gun.count() <= 2 and game.rifle.spare() > 0
		"watched":
			for g: Node3D in game.watch.watchers:
				if is_instance_valid(g) and g.up() and g.meter > 0.08: return true
			return false
		"hunted": return game.watch.hunted()
		"behind":
			var grip: Dictionary = game.reach.grip
			return grip.has("who") and is_instance_valid(grip.who) and grip.who.is_in_group("watch") and grip.get("how","")=="" and not game.watch.hunted()
		"unaware_guard":
			if game.watch.hunted(): return false
			var pp: Vector3 = p.global_position
			for g: Node3D in game.watch.guards:
				if g.visible and g.up() and not g.active() and g.global_position.distance_squared_to(pp) <= 324.0: return true
			return false
		"offer": return not game.reach.use.is_empty()
		"hurt": return game.state.health < game.state.full() * 0.6 and game.healing.best() != ""
		"open": return game.fight.open() != null
		"melee": return game.fight.on() and not p.armed
		"coming": return game.reach.coming() and not p.armed
		"night": return game.world.night > 0.6
		"curfew": return game.curfew()
		"holding": return p.holding != null
		"rope": return game.reach.use.get("label", "") in ["Climb", "Climb down"] and game.state.has("hook")
		"ladder": return game.reach.use.get("label", "") in ["Climb the ladder", "Climb down"]
		"knife": return p.knife
		"lock": return game.reach.use.get("label", "") == "Pick the lock"
		"down_body": return game.reach.use.get("label", "") == "Search the body"
		"body": return p.carrying != null
		"guard":
			var pp: Vector3 = p.global_position
			for g: Node3D in game.watch.guards:
				if g.visible and g.up() and g.global_position.distance_squared_to(pp) <= 256.0: return true
			return false
		"target": return not game.guide.target().is_empty()
	return _did.has(word) or game.riding.now(word)


func tick(dt: float) -> void:
	var p: Node3D = game.player
	var look := Vector2(p.yaw, p.pitch)
	if _observing:
		_turned += absf(wrapf(look.x - _was.x, -PI, PI)) + absf(look.y - _was.y)
		var distance := p.global_position.distance_to(_at)
		if distance < 2.0: _went += distance
	_observing = true
	_was = look
	_at = p.global_position
	var followed: Dictionary = game.missions.followed()
	_step = ""
	if not followed.is_empty() and game.missions.here(followed.id):
		_step = "%s/%s" % [followed.id, game.missions.step_of(followed.id).id]
	# Training ammunition is available even with optional tips disabled.
	if _step == "mountain_kept/zero" and game.state.know("has.rifle"):
		var gun: RefCounted = game.rifle.arms.rifle.gun
		if gun.count() == 0 and gun.doing == "" and game.state.bag.get("rounds",0) == 0:
			game.story.apply(["give rounds 5"])
	if not game.settings.of("lessons") or p.gone or game.yard.live() or game.bolts.lesson.live():
		_clear()
		_did.clear()
		return
	if not row.is_empty() and not row.has("range") and row.get("done", []).any(_now):
		# A successful action can leave its context before the next tick.
		# Record it before retiring that card.
		game.state.facts["lesson." + row.id] = true
	if _field_task(dt):
		_did.clear()
		return
	if _step == "mountain_kept/zero":
		_range_lesson(dt)
		_did.clear()
		return
	if row.has("range") or (not row.is_empty() and not _applies(row)):
		_clear()
	if not row.is_empty():
		age += dt
		if over >= 0.0:
			over -= dt
			if over <= 0.0:
				_clear()
				_rest = 0.4
		elif row.get("done", []).any(_now):
			game.state.facts["lesson." + row.id] = true
			over = 0.55
			if age > LEAST: game.cues.play("choose")
		elif row.get("while", false) and not row.get("now", []).all(_now):
			_clear()
		elif row.has("secs") and age >= float(row.secs):
			game.state.facts["lesson." + row.id] = true
			_clear()
			_rest = 0.4
	_rest -= dt
	_next()
	_did.clear()


func _clear() -> void:
	row = {}
	age = 0.0
	over = -1.0
	_rest = 0.0


func _applies(r: Dictionary) -> bool:
	if r.has("at") and not _step in r.at: return false
	if not game.riding.lesson_allows(r.id): return false
	# If our mount is in a mixed stable, a stolen animal is not
	# the one indicated by the story. Keep the two actions distinct.
	if r.id in ["steal","drag"] and _step in ["sand_school/mount","sand_school/row","pay_caravan/mount","pay_caravan/ride","held_letters/chase","wolf_well/mount","wolf_well/ride","the_cells/ride"]: return false
	if _step.begins_with("bread_money/") and r.id in ["steal", "drag", "yard", "whistle", "throw", "weapons", "behind", "stealth_takedown", "watched", "pin"]: return false
	# These encounters ask the player to stand their ground.
	if r.id in ["hunted", "watched"] and _step in ["pay_caravan/raid", "the_threshold/hold", "the_threshold/kou"]: return false
	if r.id == "counter" and not game.fight.can_counter(): return false
	if _step.begins_with("barrow/") and r.id in ["behind","stealth_takedown","throw","whistle","weapons","pin","regard"]: return false
	return game.story.holds(r.get("when", []))


func _next() -> void:
	for r: Dictionary in rows:
		if not row.is_empty() and r.get("priority",0) <= row.get("priority",0): break
		if _rest > 0.0 and r.get("priority",0) == 0: break
		if knows(r.id) or (r.has("after") and not knows(r.after)): continue
		if not _applies(r) or not r.get("now", []).all(_now): continue
		if r.get("done", []).any(_now):
			game.state.facts["lesson." + r.id] = true
			continue
		_clear()
		row = r
		return


## The prompt follows the actual state of the sights. Dropping the scope
## brings the instruction to raise it back, including after loading a save.
func _range_lesson(dt: float) -> void:
	var p: Node3D = game.player
	var gun: RefCounted = game.rifle.arms.rifle.gun
	var next := "draw"
	var line := "Stand here. Face the jars across the hollow. Choose your rifle with {slot4}."
	if game.missions.now("mountain_kept").get("id","")=="firing_line":
		next = "move_back" if p.scoped else "firing_line"
		line = "Lower the sight with {aim}. Return to the marked stone." if p.scoped else "Walk to the mark in the courtyard. The trees block your view here."
	elif game.rifle.which == "rifle" and p.armed:
		game.state.facts["lesson.draw"] = true
		if gun.doing == "reload":
			next = "loading"
			line = "Wait for the bolt to close. The number beside the rifle is the ammunition in it."
		elif gun.count() == 0 and gun.doing == "":
			next = "reload"
			line = "Your rifle is empty. Press {reload} to load another magazine."
		elif not p.scoped:
			next = "aim"
			line = "Press {scope} to look through the sight. Press again for a closer view."
		else:
			game.state.facts["lesson.aim"] = true
			if p.holding_breath: game.state.facts["lesson.breath"] = true
			if _did.has("fire"): game.state.facts["lesson.fire"] = true
			if not knows("breath"):
				next = "breath"
				line = "Put the crosshairs on a jar. Hold {run} briefly to steady the rifle."
			else:
				next = "fire"
				line = "Press {fire} once for each jar. Release {run} between shots to catch your breath."
	if row.get("range", "") == next:
		age += dt
		return
	_clear()
	row = {"range":next, "id":next, "text":line}


## These exercises always leave a way to recover a missed opportunity.
## Switch to the next instruction only after the matching action succeeds.
func _field_task(dt: float) -> bool:
	var hint := ""
	var p: Node3D = game.player
	if _step.begins_with("bread_money/") and game.state.know("bread.alert"):
		hint = "He saw you. Press {crouch} to get low and return to the cart." if not p.low() else "Stay low. Go back behind the cart and wait for him to turn."
	elif _step in ["bread_money/stone","bread_money/purse","bread_money/clear"]:
		if not p.low(): hint = "Press {crouch} to get low. Stay out of his sight."
		elif _step == "bread_money/stone" or (game.ford._attention <= .0 and game.ford.by_cart()):
			if not game.throwing.held: hint = "Press {slot8} for a stone. Keep the cart between you and the sentry."
			elif not game.throwing.aiming: hint = "Hold {throw} to aim. Land the stone on the road beyond the cart."
			else: hint = "Move the end of the arc to the road marker. Release {throw} to throw."
		elif _step == "bread_money/purse": hint = "He’s looking at the road. Stay low and press {use} at the chest." if game.ford._attention > 0.0 else "He’s coming back. Get behind the cart and throw another stone."
		else: hint = "Crouch past the cart. Keep going to the bend before you stand up."
	else:
		match _step:
			"bread_money/low": hint = "Crouch with {crouch}. Take cover behind the cart."
			"night_shift/make": hint = "Press {craft} to open Crafting. Make two firecrackers with the wood and iron Fen gave you."
			"night_shift/dark": hint = "Walk to the fence in the green light." if game.goggles.on else "Press {goggles} to put on the goggles. Find the fence beyond the gate."
			"night_shift/sound":
				if not game.throwing.held or game.throwing.kind != "cracker": hint = "Tap {slot8} until you see Firecrackers."
				elif game.throwing.aiming: hint = "Aim into the marked patch of field. Release {throw} to light the fuse."
				else: hint = "Hold {throw} to aim the signal into the open field."
			"night_shift/bed":
				if game.goggles.on: hint = "Press {goggles} to take the goggles off. Hand over lookout duty at the gate."
			"thunder/scout","thunder/stop":
				if game.ford.on_ridge():
					_clear()
					return true
	if hint == "": return false
	if row.get("text") == hint:
		age += dt
		return true
	_clear()
	row = {"range":_step, "id":_step, "text":hint}
	return true


## What to write for the one that is shown.
func words() -> String:
	return row.get("thumbs", row.text) if preload("res://game/controls.gd").touch and not preload("res://game/controls.gd").pad else row.text
