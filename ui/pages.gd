extends RefCounted
## What each page offers and what it says beside it. A row has a label, a note
## on the right, and either something to do or a value to slide.

const Controls := preload("res://game/controls.gd")
const Saves := preload("res://game/saves.gd")
const Settings := preload("res://game/settings.gd")
const Practice := preload("res://ui/practice.gd")
const Ink := preload("res://ui/ink.gd")

var game: Node3D
var _moves_from := "pause"
var closing: Array[String] = []
var leaf := 0
var _from := ""
var _slots_for := "load"


func _init(of: Node3D) -> void:
	game = of


func came_from(was: String) -> void:
	if was in ["practice", "pause", ""]: _moves_from = was
	if was not in ["settings", "sound", "keys", "slots", "level", "read", "credits", "controls"]: _from = was


func title(kind: String) -> String:
	match kind:
		"pause": return Practice.summary(game) if game.sparring else "Paused"
		"practice": return "Combat practice"
		"forms": return "Fighting moves"
		"controls": return "Controls"
		"settings": return "Settings"
		"sound": return "Sound and words"
		"keys": return "Keys and buttons"
		"credits": return "Who made what"
		"slots": return "Continue a campaign" if _slots_for == "load" else "Save the campaign"
		"level": return "A new campaign"
		"trade": return "Ma Kuan's caravan"
		"hideout": return ["An empty shelter", "Your shelter", "Your workshop", "Your cellar"][game.state.tier]
		"wait": return "Let time pass"
		"sleep": return "Sleep"
		"chest": return "Your safehouse" if game.chests.is_stash(game.chest_open) else "Chest"
		"su_closet": return "Su Yin's closet"
		"food": return "Food store"
		"stable": return game.riding.here.get("name", "Stable")
		"talk": return game.talking.get("name", "")
		"crossing": return "Return to the convoy?" if game.missions.winter.leaving() else "Stay in Stone Ford?"
		"leave": return "The way out"
	return kind.capitalize()


func corner(kind: String) -> String:
	if kind in ["settings", "sound", "keys", "level", "credits", "controls"]: return ""
	if kind in ["slots", "practice", "forms"] or game.sparring: return ""
	return "Day %d    %s    %d coin" % [game.state.day, Ink.clock(game.state.hour), game.state.bag.coin]


func rows(kind: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	match kind:
		"title": _title(out)
		"pause":
			if game.sparring: Practice.paused(game, out)
			else: _pause(out)
		"practice": Practice.rounds(game, out)
		"forms": Practice.moves(game, out, _moves_from)
		"level":
			for id: String in Settings.LEVELS: out.append({"label": Settings.LEVELS[id].name, "id": id, "act": game.new_campaign.bind(id)})
		"slots": _slots(out)
		"settings": _settings(out)
		"sound": _sound(out)
		"keys", "controls": _keys(out)
		"credits": _credits(out)
		"trade": _trade(out)
		"hideout": _hideout(out)
		"chest": _chest(out)
		"su_closet": _su_closet(out)
		"food": _food(out)
		"stable": game.riding.page(out)
		"wait": _wait(out, false)
		"sleep":
			_wait(out, true)
			out.append({"label": "Get up", "act": game.open.bind("")})
		"talk":
			for c: Dictionary in game.choices(): out.append({"label": Controls.expand(c.say), "act": game.choose.bind(c)})
		"crossing":
			out.append({"label":"I still have goodbyes to make", "act":game.open.bind("")})
			out.append({"label":"Return to the convoy" if game.missions.winter.leaving() else "Stay in Stone Ford", "act":game.missions.winter.confirm})
		"leave":
			out.append({"label": "Stay a while longer", "act": func() -> void:
				game.state.facts.erase("boat.leaving")
				game.open("")})
			out.append({"label": "Leave Lingzhou and see the ending", "act": show_epilogue})
		"epilogue": out.append({"label": "Go on", "act": _next_leaf})
		"tale": out.append({"label": "Go on", "act": game.turn_tale})
		"scene": out.append({"label": "Go on", "act": game.cinema.hurry})
		"read": out.append({"label": "Put it away", "act": game.ui.put_away})
	return out


func back(kind: String) -> void:
	match kind:
		"title": return
		"read": game.ui.put_away()
		"settings":
			if game.player.gone and not game.sparring: game.open("title")
			elif _from in ["map", "bag", "craft", "clothes"]: game.open("")
			else: game.open("pause")
		"slots", "credits": game.open("title" if _from in ["title", ""] and game.player.gone else "pause")
		"controls": game.open("title" if game.player.gone and not game.sparring else "")
		"sound", "keys":
			game.open("settings")
		"level": game.open("title")
		"practice": game.open("pause" if game.sparring else "title")
		"forms": game.open(_moves_from)
		"pause":
			if game.sparring and game.player.gone and not game.ring: return
			game.open("")
		"epilogue": _next_leaf()
		"tale": game.turn_tale()
		"scene": game.cinema.skip()
		"talk": game.speak("")
		_: game.open("")


# ------------------------------------------------------------------ the pages

func _title(out: Array[Dictionary]) -> void:
	var last := Saves.newest()
	# A save from before there was a story starts in the middle of one.
	var old := last != "" and Saves.before_story(last)
	if old: out.append({"label": "New campaign", "note": "start of the story", "act": game.open.bind("level")})
	if last != "":
		var info := Saves.headline(last)
		if info.get("ending", false):
			var stamp: String = info.get("last_call", "")
			if not stamp.is_empty() and Saves.headline("storm").get("last_call", "") == stamp:
				out.append({"label":"Before the last choice", "note":_when("storm"), "act":game.load_save.bind("storm")})
			out.append({"label":"Replay the ending", "note":_when(last), "act":game.load_save.bind(last)})
		else: out.append({"label":"Continue", "note":_when(last), "act":game.load_save.bind(last)})
		out.append({"label": "Load", "act": _open_slots.bind("load")})
	if not old: out.append({"label": "New campaign", "act": game.open.bind("level")})
	out.append({"label": "Combat practice", "act": game.open.bind("practice")})
	out.append({"label": "Replay opening", "note": "keeps your saves", "act": game.replay_opening})
	out.append({"label": "Controls", "act": game.open.bind("controls")})
	out.append({"label": "Settings", "act": game.open.bind("settings")})
	out.append({"label": "Credits", "act": game.open.bind("credits")})
	if not OS.has_feature("web"): out.append({"label": "Quit", "act": game.close})


func _when(slot: String) -> String:
	var h := Saves.headline(slot)
	return "day %d, %s" % [h.day, Ink.clock(h.hour)] if not h.is_empty() else ""


func _pause(out: Array[Dictionary]) -> void:
	out.append({"label": "Resume", "act": game.open.bind("")})
	if game.riding.mounted(): out.append({"label": "Horse stuck? Put it on open ground", "act": func() -> void:
		game.riding.on.reset()
		game.open("")})
	out.append({"label": "Save", "act": _open_slots.bind("save"), "off": game.watch.hunted() or game.player.gone})
	out.append({"label": "Load", "act": _open_slots.bind("load")})
	out.append({"label": "Save and go to the title", "act": func() -> void:
		if game.save("auto"): game.to_title()})
	if not OS.has_feature("web"):
		out.append({"label": "Save and quit", "act": func() -> void:
			if game.save("auto"): game.close()})


func _open_slots(what: String) -> void:
	_slots_for = what
	game.open("slots")


func _slots(out: Array[Dictionary]) -> void:
	for slot: String in Saves.SLOTS:
		if slot in ["auto", "prototype"] and _slots_for == "save": continue
		var h := Saves.headline(slot)
		if slot == "prototype" and h.is_empty(): continue
		var row := {"label": "Autosave" if slot == "auto" else "Slot " + slot, "slot": slot, "note": _when(slot) if not h.is_empty() else "empty"}
		if slot == "prototype": row.label = "Prototype campaign"
		if _slots_for == "load":
			row.off = h.is_empty()
			row.act = func() -> void:
				if not game.load_save(slot): game.cues.play("refuse")
		else: row.act = func() -> void:
			if game.save(slot):
				game.open("")
				game.note("Saved in slot %s." % slot)
		out.append(row)


func _slide(out: Array[Dictionary], label: String, key: String, low: float, high: float, shown: Callable, help := "") -> void:
	var v: float = game.settings.of(key)
	var step := (high - low) / 20.0
	var to := func(x: float) -> void:
		game.settings.change(key, snappedf(clampf(x, low, high), 0.01))
		game.settings.apply(game.get_viewport(), game.world if key == "quality" else null)
		if game.pace and key == "scale": game.pace.arrived()
	out.append({"label": label, "level": inverse_lerp(low, high, v), "note": shown.call(v), "help": help,
		"slide": func(way: int) -> void: to.call(float(game.settings.of(key)) + way * step),
		"set_level": func(k: float) -> void: to.call(lerpf(low, high, k))})


func _pick(out: Array[Dictionary], label: String, key: String, of: Array, names: Array, help := "", world := false) -> void:
	var i := maxi(0, of.find(game.settings.of(key)))
	out.append({"label": label, "note": names[i], "help": help, "slide": func(way: int) -> void:
		var chosen: Variant = of[posmod(i + way, of.size())]
		game.settings.change(key, chosen)
		# Picking a manual Quality on a phone turns off Automatic so the manual
		# choice sticks; turning Automatic back On resumes the adaptive ladder.
		if Controls.touch and key == "quality" and game.settings.of("auto_scale"):
			game.settings.change("auto_scale", false)
		game.settings.apply(game.get_viewport(), game.world if world else null)
		if game.pace and key in ["quality", "auto_scale"]:
			game.pace.reset_saved()
			game.pace.arrived(false)})


func _settings(out: Array[Dictionary]) -> void:
	var percent := func(v: float) -> String: return "%d%%" % roundi(v * 100)
	if Controls.touch: _thumbs(out, percent)
	out.append({"label": "Picture", "head": true})
	if Controls.touch: _pick(out, "Automatic quality", "auto_scale", [true, false], ["On", "Off"], "Adjusts resolution, shadows, crowd and distant detail in real time to hold a steady frame rate. Pick Quality below for manual control.")
	_pick(out, "Quality", "quality", Settings.TIERS, Settings.TIERS, "Shadows, reflections, edges and how many lamps are lit. Medium is meant for a laptop without a fan.", true)
	_slide(out, "Resolution", "scale", 0.5, 1.0, percent, "Share of the window's resolution the city is drawn at. The words stay sharp.")
	_slide(out, "Field of view", "fov", 50.0, 90.0, func(v: float) -> String: return "%d°" % roundi(v), "Up and down, with the rifle away or lowered.")
	if not OS.has_feature("web"): _pick(out, "Full screen", "fullscreen", [false, true], ["Off", "On"])
	_slide(out, "Camera shake", "shake", 0.0, 1.0, percent)
	out.append({"label": "Help on the screen", "head": true})
	_slide(out, "HUD size", "hud_size", .85, 1.25, percent, "Size of the minimap, status bars and prompts.")
	_slide(out, "Subtitle size", "subtitle_size", .85, 1.5, percent, "Conversations, passing voices and scenes.")
	_pick(out, "Tutorial", "lessons", [true, false], ["On", "Off"], "Cards that teach each key when you first need it.")
	_pick(out, "Mission tracker", "tracker", [true, false], ["On", "Off"], "What to do next, at the top right.")
	_pick(out, "Minimap", "minimap", [true, false], ["On", "Off"], "The streets around you and the way to your goal.")
	_pick(out, "Trail on the ground", "trail", [true, false], ["On", "Off"], "Arrows on the ground that lead to your goal.")
	_pick(out, "Mission light", "beacon", [true, false], ["On", "Off"], "A shaft of light where the mission goes on.")
	_pick(out, "Key hints", "strip", [true, false], ["On", "Off"], "The most useful keys, along the bottom.")
	out.append({"label": "Fighting", "head": true})
	_pick(out, "Blood", "blood", [true, false], ["On", "Off"])
	_pick(out, "Slow motion", "slow", [true, false], ["On", "Off"], "Slow the fight for counters, dodges and impacts. Button prompts remain visible when this is off.")
	_pick(out, "Fight lighting", "fight_light", [true, false], ["On", "Off"], "Shade the street during slow motion and light the point of contact.")
	_pick(out, "Impact shockwave", "shockwave", [true, false], ["On", "Off"], "Briefly ripple the air around heavy hits, counters and knockouts.")
	_pick(out, "Fight camera", "fight_view", [true, false], ["On", "Off"], "Frame your opponent and zoom in on impact. Camera shake controls the kick.")
	_pick(out, "Takedown camera", "closeup", [true, false], ["On", "Off"], "Shows takedowns from the side.")
	if not Controls.touch:
		out.append({"label": "Mouse and keys", "head": true})
		_slide(out, "Sensitivity", "sensitivity", 0.2, 3.0, percent)
		_slide(out, "In the scope", "scope_sensitivity", 0.2, 2.0, percent, "On top of the above. Magnification is already allowed for.")
		_pick(out, "Look up and down", "invert", [false, true], ["Normal", "Inverted"])
		_pick(out, "Aiming", "hold_aim", [true, false], ["Hold or tap", "Tap only"], "With Hold or tap, a quick press keeps the aim until the next press.")
		_pick(out, "Crouching", "hold_crouch", [false, true], ["Press once", "Hold"])
		_pick(out, "Running", "hold_run", [true, false], ["Hold", "Press once"])
		out.append({"label": "Keys and buttons", "act": game.open.bind("keys")})
	out.append({"label": "Sound and words", "act": game.open.bind("sound")})
	if not game.player.gone:
		var ids := Settings.LEVELS.keys()
		var i := ids.find(game.state.difficulty)
		out.append({"label": "Difficulty", "note": Settings.LEVELS[ids[i]].name, "help": "Can be changed at any time.", "slide": func(way: int) -> void: game.state.difficulty = ids[posmod(i + way, ids.size())]})


## What only a touch screen has.
func _thumbs(out: Array[Dictionary], percent: Callable) -> void:
	out.append({"label": "Touch", "head": true})
	out.append({"label": "Move the buttons", "help": "Drag buttons to move them.", "act": func() -> void:
		if game.fingers: game.fingers.arrange()})
	_slide(out, "Button size", "touch_size", 0.8, 1.15, percent)
	_slide(out, "Button transparency", "touch_clear", 0.0, 0.8, percent)
	_slide(out, "Look speed", "sensitivity", 0.2, 3.0, percent)
	_slide(out, "Look speed in the scope", "scope_sensitivity", 0.2, 2.0, percent, "On top of Look speed. Zoom is already adjusted for.")
	_pick(out, "Look up and down", "invert", [false, true], ["Normal", "Inverted"])
	_pick(out, "Look stick", "look_stick", [true, false], ["On", "Off"], "Hold it to keep turning. You can always swipe to look.")
	_pick(out, "Aim help", "aim_help", [true, false], ["On", "Off"], "Pulls your sights onto a nearby enemy when you aim, and slows turning over them.")
	_pick(out, "Tap to use", "tap_use", [true, false], ["On", "Off"], "Tap a nearby door, chest or person to use it.")
	_pick(out, "Swipe to dodge", "swipe", [true, false], ["On", "Off"], "In a fight, a quick swipe on the right dodges that way.")
	if preload("res://ui/touch.gd").can_buzz(): _pick(out, "Vibration", "buzz", [true, false], ["On", "Off"], "For shots, hits and wounds.")
	_pick(out, "Aiming", "hold_aim", [true, false], ["Hold or tap", "Tap only"], "With Hold or tap, a quick press keeps the aim until the next press.")
	_pick(out, "Crouching", "hold_crouch", [false, true], ["Press once", "Hold"])
	_pick(out, "Running", "hold_run", [true, false], ["Push the stick", "Hold a button"])


func _sound(out: Array[Dictionary]) -> void:
	var percent := func(v: float) -> String: return "%d%%" % roundi(v * 100)
	for pair: Array in [["Master", "Everything"], ["World", "The city"], ["Voices", "Voices"], ["Interface", "Pages and signals"]]: _slide(out, pair[1], pair[0], 0.0, 1.0, percent)
	_pick(out, "Subtitles", "subtitles", [true, false], ["On", "Off"], "What people say near you, and who says it.")
	_slide(out, "Text size", "text", 0.9, 1.35, percent)


func _keys(out: Array[Dictionary]) -> void:
	for action: String in Controls.ACTIONS:
		out.append({"id": action, "label": Controls.ACTIONS[action][0], "act": game.ui.page.listen.bind(action)})


func _credits(out: Array[Dictionary]) -> void:
	for part: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://game/story/credits.json")):
		out.append({"label": part.head, "head": true})
		for row: Dictionary in part.rows:
			var words: String = row.what if (row.what as String).length() < 44 else (row.what as String).left(42) + "…"
			out.append({"label": words, "note": row.by, "help": "\n".join([row.what, row.by, row.licence, row.page].filter(func(w: String) -> bool: return w != "")),
				"act": OS.shell_open.bind(row.page) if row.page else func() -> void: pass})


func _takes(from: Dictionary) -> String:
	return ",  ".join(from.keys().map(func(i: String) -> String: return "%d %s" % [int(from[i]), game.story.goods.items[i].name.to_lower()]))


func _trade(out: Array[Dictionary]) -> void:
	out.append({"label": "Buy", "head": true})
	for item: String in game.story.goods.trade:
		if not game.missions.needs_lesson(item).is_empty(): continue
		var row: Dictionary = game.story.goods.items[item]
		var paid: bool = game.economy.credited(item)
		var cost: int = 0 if paid else game.economy.price(item, true)
		out.append({"label": _lot(row), "reserved": paid, "note": "On Ma’s account" if paid else "%d coin" % cost, "item": item, "off": game.state.bag.get("coin",0) < cost, "act": func() -> void:
			if game.economy.buy(item): game.cues.play("coin")})
	if not "servant" in game.state.clothes and game.missions.needs_lesson("servant").is_empty():
		out.append({"label": "Servant's clothes", "note": "6 coin", "item": "servant", "off": game.state.bag.coin < 6, "act": func() -> void:
			game.state.give("coin", -6)
			game.state.clothes.append("servant")
			game.cues.play("coin")})
	out.append({"label": "Sell", "head": true})
	for item: String in ["timber", "salvage", "medicine", "bolt", "spear", "sword", "crossbow"]:
		var row: Dictionary = game.story.goods.items[item]
		out.append({"label": _lot(row), "note": "%d coin" % game.economy.price(item, false), "item": item, "off": not game.state.has(item, int(row.lot)), "act": func() -> void:
			if game.economy.sell(item): game.cues.play("coin")})
	out.append({"label": "That's all", "act": game.open.bind("")})


func _lot(row: Dictionary) -> String:
	return row.name if int(row.lot) == 1 else "%s, %d" % [row.name, int(row.lot)]


## A chest that is empty, or one that is a safehouse.
func _chest(out: Array[Dictionary]) -> void:
	var c: Dictionary = game.chest_open
	if c.is_empty(): return
	if not game.chests.is_stash(c):
		if c.body == null:
			out.append({"label": "Hide inside", "help": "Slip inside the chest out of sight. Guards who did not see you climb in will not find you, and the search cools three times as fast.", "act": func() -> void: game.chests.climb_in(c)})
		var need: Dictionary = game.chests.FOUND
		var can: bool = need.keys().all(func(i: String) -> bool: return game.state.has(i, need[i])) and game.state.stashes.size() < game.chests.MOST
		out.append({"label": "Make this a safehouse", "note": _takes(need), "off": not can, "help": "Upgrade into a stash the guards do not know about, with faster cooling, sleep and changing clothes. You can have %d. The chest then stays here." % game.chests.MOST, "act": func() -> void: game.chests.found_house(c)})
		out.append({"label": "Carry the chest", "act": func() -> void:
			game.open("")
			game.chests.lift(c)})
		out.append({"label": "Close", "act": game.open.bind("")})
		return
	var kept: Dictionary = game.state.stashes[game.chests.number(c)]
	out.append({"label": "Hide inside", "help": "Guards who did not see you climb in will not find you, and they give up four times as fast.", "act": func() -> void: game.chests.climb_in(c)})
	out.append({"label": "Sleep here", "off": not game.watch.calm(), "act": game.open.bind("sleep")})
	out.append({"label": "Change clothes", "act": game.open.bind("clothes")})
	var carried: Array = game.chests.KEEPS.filter(func(i: String) -> bool: return game.state.has(i))
	if "watchman" in game.state.clothes and game.state.worn != "watchman": carried.append("uniform")
	if not kept.is_empty():
		out.append({"label": "In the stash", "head": true})
		out.append({"label": "Take everything", "act": func() -> void: for i: String in kept.keys(): game.chests.move(c, i, false)})
		for i: String in kept: out.append({"label": game.Spoils.title(i, game.story.goods), "note": "x%d" % int(kept[i]), "icon": i, "act": game.chests.move.bind(c, i, false)})
	if not carried.is_empty():
		out.append({"label": "On you", "head": true})
		out.append({"label": "Put everything in", "act": func() -> void: for i: String in carried: game.chests.move(c, i, true)})
		for i: String in carried: out.append({"label": game.Spoils.title(i, game.story.goods), "note": "x%d" % (int(game.state.bag.get(i, 0)) if i != "uniform" else 1), "icon": i, "act": game.chests.move.bind(c, i, true)})
	out.append({"label": "Close", "act": game.open.bind("")})


func _su_closet(out: Array[Dictionary]) -> void:
	var kept: Dictionary = game.state.su_stash
	var closet: Variant = game.healing.su_closet_at()
	if closet != null:
		out.append({"label": "Hide inside", "help": "Guards who did not see you slip in will not find you, and they give up four times as fast.", "act": func() -> void:
			game.open("")
			game.reach._hide(closet)})
	out.append({"label": "Sleep here", "off": not game.watch.calm(), "help": "Rest safely upstairs at Su Yin's teahouse. Restores full health and energy.", "act": game.open.bind("sleep")})
	out.append({"label": "Change clothes", "act": game.open.bind("clothes")})
	var carried: Array = game.chests.KEEPS.filter(func(i: String) -> bool: return game.state.has(i))
	if "watchman" in game.state.clothes and game.state.worn != "watchman": carried.append("uniform")
	if not kept.is_empty():
		out.append({"label": "In the closet", "head": true})
		out.append({"label": "Take everything", "act": func() -> void: for i: String in kept.keys(): game.healing.su_closet_move(i, false)})
		for i: String in kept: out.append({"label": game.Spoils.title(i, game.story.goods), "note": "x%d" % int(kept[i]), "icon": i, "act": game.healing.su_closet_move.bind(i, false)})
	if not carried.is_empty():
		out.append({"label": "On you", "head": true})
		out.append({"label": "Put everything in", "act": func() -> void: for i: String in carried: game.healing.su_closet_move(i, true)})
		for i: String in carried: out.append({"label": game.Spoils.title(i, game.story.goods), "note": "x%d" % (int(game.state.bag.get(i, 0)) if i != "uniform" else 1), "icon": i, "act": game.healing.su_closet_move.bind(i, true)})
	out.append({"label": "Close", "act": game.open.bind("")})


func _food(out: Array[Dictionary]) -> void:
	out.append({"label": "Eat here", "head": true})
	out.append({"label": "Hot noodles and broth", "note": "%d coins" % game.healing.MEAL_COST, "help": "Eat at the counter right away. Restores 65 health and 20 energy.", "off": not game.state.has("coin", game.healing.MEAL_COST), "act": func() -> void:
		if game.healing.buy_meal(): game.open("")})
	out.append({"label": "Hot tea", "note": "%d coin" % game.healing.TEA_COST, "help": "Drink a cup of strong tea to boost energy (+40 energy, +10 health).", "off": not game.state.has("coin", game.healing.TEA_COST), "act": func() -> void:
		if game.healing.drink_tea(false): game.open("")})
	out.append({"label": "Buy for the road", "head": true})
	for item: String in ["bun", "haws", "ration"]:
		var row: Dictionary = game.story.goods.items[item]
		var cost: int = game.economy.price(item, true)
		out.append({"label": row.name, "note": "%d coin%s" % [cost, "" if cost == 1 else "s"], "item": item, "off": game.state.bag.get("coin", 0) < cost, "act": func() -> void:
			if game.economy.buy(item): game.cues.play("coin")})
	out.append({"label": "That's all", "act": game.open.bind("")})


func _hideout(out: Array[Dictionary]) -> void:
	var tier: int = game.state.tier
	if tier < 3:
		var next: Dictionary = game.story.goods.hideout[tier]
		var can := true
		if not game.has_building_supplies():
			for i: String in next.takes: can = can and game.state.has(i, int(next.takes[i]))
		out.append({"label": next.name, "note": _takes(next.takes), "off": not can, "help": next.line, "act": func() -> void: game.build()})
	if tier > 0:
		_wait(out, true)
		out.append({"label": "Craft: half price here", "act": game.open.bind("craft"), "help": "Weapons, ammunition, grenades and medicine cost half the materials in your hideout."})
	out.append({"label": "Go out" if tier > 0 else "Leave it", "act": game.open.bind("")})


func _wait(out: Array[Dictionary], sleep: bool) -> void:
	# Hidden, or lost by them, he can sit it out.
	var hot: Dictionary = game.watch.heat()
	var lost: bool = not hot.seen and (not game.watch.hunted() or game.watch.cooling() >= game.watch.HIDDEN)
	var off: bool = not game.watch.calm() and not lost and not (sleep and game.state.tier >= 3)
	if not sleep and hot.level > 0 and lost:
		var hours: float = maxf(1.0, ceilf(hot.left / 60.0))
		out.append({"label": "Wait until they stop looking for you", "note": "%d hour%s" % [int(hours), "" if hours < 1.5 else "s"], "act": game.wait_until.bind(fmod(game.state.hour + hours, 24.0), false)})
	if not sleep and game.player.hidden:
		out.append({"label": "Sleep in this hiding place", "note": "3 hours · safe", "off": off, "help": "Catch three hours of sleep while hidden. Safe from pickpockets; restores energy and health.", "act": game.healing.sleep_in_hiding})
	elif not sleep and not game.at_home() and not game.at_the_farm() and not game.healing.at_su_closet():
		out.append({"label": "Sleep here in the street", "note": "4 hours · unsafe", "off": not game.watch.calm(), "help": "Restores energy and health, but someone may go through your pockets while you sleep. Weapons are never taken.", "act": game.healing.sleep_on_street.bind(false)})
	var row: Dictionary = game.missions.followed()
	# For a dated event, skipping to an earlier occurrence of the same
	# hour strands the player for a whole day. Offer the actual date.
	var m: Dictionary = game.state.missions
	var phase: String = game.missions.step_of(row.id).get("id","") if not row.is_empty() else ""
	var printing: bool = row.get("id","") == "steward" and phase == "copies" and m.has("print_day")
	var radio: bool = row.get("id","") == "weather" and phase == "wait" and m.has("call_day")
	if printing or radio:
		var date: int = m.print_day if printing else m.call_day
		var at := 6.0 if printing else 5.0
		var what := "the copies are ready" if printing else "the dawn call"
		out.append({"label":("Sleep until " if sleep else "Wait until ") + what, "note":"Day %d, %s" % [date, Ink.clock(at)], "off":off, "act":game.wait_until.bind(at,sleep,date)})
	if not row.is_empty() and game.missions.opens_in(row.id) > 0.0:
		var from: float = game.missions.now(row.id).open[0]
		out.append({"label": "%s until %s, for your mission" % ["Sleep" if sleep else "Wait", Ink.clock(from)], "note": row.title, "off": off, "act": game.wait_until.bind(from, sleep)})
	for h: Array in [[5.0, "the dawn drum"], [8.0, "the market opening"], [12.0, "noon"], [16.5, "lamp lighting"], [19.0, "the evening drum"], [22.0, "late evening"], [2.0, "the dead of night"]]:
		out.append({"label": ("Sleep until " if sleep else "Until ") + h[1], "note": Ink.clock(h[0]), "off": off, "act": game.wait_until.bind(h[0], sleep)})
	if not sleep: out.append({"label": "Don't wait", "act": game.open.bind("")})


func show_epilogue() -> void:
	closing = game.finish()
	leaf = 0
	game.open("epilogue")


func _next_leaf() -> void:
	leaf += 1
	game.ui.page._age = 0.0
	if leaf >= closing.size():
		leaf = 0
		game.to_title()


# -------------------------------------------------------------- what is beside

func side(kind: String, row: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var state: RefCounted = game.state
	match kind:
		"talk":
			var said: String = game.talking.get("say", "")
			out.append({"text": said, "size": 21})
			if game.talking.get("id", "") == "street": out.append({"text": _trust_words(), "size": 15, "ink": Ink.MUTE})
		"practice", "forms": Practice.explain(row, out)
		"pause":
			if game.sparring:
				Practice.score(game, out)
				return out
			var on: Dictionary = game.missions.followed()
			if not on.is_empty():
				out.append({"head": "Current mission"})
				out.append({"big": on.title})
				if not Controls.touch and game.settings.of("text") < 1.25: out.append({"text": game.missions.said(on.why), "size": 16})
				out.append({"text": Controls.expand(game.missions.said(game.missions.now(on.id).get("text", ""))), "size": 16, "ink": Ink.GOLD})
			out.append({"head": "Progress"})
			out.append({"big": game.legend.title()})
			out.append({"pair": [game.acts.row(game.acts.reached()).name, "%s, %d of %d" % ([game.acts.row(game.acts.reached()).title] + game.acts.progress(game.acts.reached()))]})
			out.append({"pair": ["Offices changed", str(state.fates.size())]})
			out.append({"pair": ["Papers read", "%d of %d" % [state.papers.size(), game.story.papers.size()]]})
			out.append({"pair": ["Talk overheard", str(state.heard.size())]})
			out.append({"pair": ["People killed", str(state.tally.killed)]})
			out.append({"pair": ["Alarms raised", str(state.tally.raised)]})
			out.append({"text": _trust_words(), "size": 16, "ink": Ink.MUTE})
		"level":
			out.append({"text": {"traveller": "Guards take longer to be sure of you and give up sooner. Blows cost less.", "marksman": "Guards flank you and strike one at a time.",
				"ghost": "Two guards can strike together. They spot you quickly and search longer. The scope gives no distances."}.get(row.get("id", ""), "")})
		"slots":
			var h := Saves.headline(row.get("slot", ""))
			if not h.is_empty():
				out.append({"big": h.ward if h.ward != "" else "Lingzhou"})
				out.append({"pair": ["Day", "%d, %s" % [h.day, Ink.clock(h.hour)]]})
				out.append({"pair": ["Played", "%d min" % int(h.elapsed / 60.0)]})
				out.append({"pair": ["Offices changed", str(h.vacant)]})
		"settings", "sound":
			if row.has("level"): out.append({"big": row.note})
			out.append({"text": row.get("help", ""), "ink": Ink.MUTE})
		"credits": out.append({"text": row.get("help", ""), "size": 16})
		"sleep": out.append({"text": "Four hours of sleep restore all of your health and energy.\n\nHealth: %d of %d\nEnergy: %d%%" % [ceili(state.health), int(state.full()), roundi(state.energy)]})
		"wait": out.append({"text": "Waiting restores 18 health an hour, but does not restore energy. Drink tea or find a place to sleep when tired.\n\nEnergy: %d%%\n\n" % roundi(state.energy) + ("The city goes on without you. You cannot wait while a guard sees you. Hide first." if row.get("off", false) else "The city goes on without you, and everyone will be where that hour has them.")})
		"su_closet":
			out.append({"text": row.get("help", "Su Yin's upstairs linen closet. Hide from the guards, store gear, change clothes, or sleep safely here.")})
			out.append({"pair": ["Health", "%d of %d" % [ceili(state.health), int(state.full())]]})
			out.append({"pair": ["Energy", "%d%%" % roundi(state.energy)]})
		"crossing": out.append({"text":"This ends Eli’s story. From the title screen you can replay this ending or return to this moment."})
		"leave": out.append({"text": "The boat goes before light. It does not come back. What you did here stays done, and what you left alone stays as it was."})
		_: _bag(out, row)
	return out


func _bag(out: Array[Dictionary], row: Dictionary) -> void:
	var state: RefCounted = game.state
	if row.has("item") and game.story.goods.items.has(row.item): out.append({"text": game.story.goods.items[row.item].line})
	elif row.get("item", "") == "servant": out.append({"text": game.story.goods.clothes.servant.line})
	elif row.has("help"): out.append({"text": row.help})
	if game.page=="hideout" and game.has_building_supplies():
		out.append({"head":"Set aside for the shelter"})
		for item:String in game.story.goods.hideout[0].takes:
			out.append({"pair":[game.story.goods.items[item].name, str(int(game.story.goods.hideout[0].takes[item]))]})
		return
	out.append({"head": "In your bag"})
	for item: String in ["coin", "timber", "salvage", "rounds", "pistol", "bolt", "medicine", "medkit", "ration", "bun", "stone", "cracker", "flash", "smoke", "thunder", "hook", "haws", "strings", "ribbon", "hairpin"]:
		if int(state.bag.get(item, 0)) == 0 and item in ["pistol", "bolt", "medkit", "ration", "bun", "flash", "smoke", "hook", "haws", "strings", "ribbon", "hairpin"]: continue
		out.append({"pair": [game.story.goods.items[item].name, str(state.bag.get(item, 0))]})
	out.append({"pair": ["Health", "%d of %d" % [ceili(state.health), int(state.full())]]})
	out.append({"pair": ["Energy", "%d%%" % roundi(state.energy)]})


func _trust_words() -> String:
	var t: int = game.state.trust.get(game.ward, 0)
	return "%s: %s" % [game.ward, ["they would hand you over", "doors shut when you pass", "wary of you", "they do not know you", "they nod to you", "they look the other way for you", "they would hide you"][t + 3]]
