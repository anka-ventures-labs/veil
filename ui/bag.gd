extends "res://ui/ink.gd"
## The inventory: how the player is, everything he carries as tiles, and what
## can be done with the one that is chosen.

const Controls := preload("res://game/controls.gd")
const Icons := preload("res://ui/icons.gd")
const LEAVES := ["All", "Weapons", "Supplies", "Clothes", "Crafting", "Health", "Training"]
var tile := 104.0
const GAP := 10.0
var across := 5
var _training_rows := 0

var leaf := 0
var at := 0
var top := 0
var _tabs: Array[Rect2] = []
var _boxes: Array[Rect2] = []
var _button := Rect2()
var _drop_button := Rect2()
var _quick := Rect2()
var _dirty := true
var _draw_leaf := -1
var _draw_at := -1
var _draw_top := -1
var _draw_size := Vector2.ZERO
var _draw_pad := false
var _draw_hp := -1
var _draw_armor := -1
var _draw_worn := ""
var _draw_hand := ""
var _draw_coin := -1
var _draw_min := -1


func _ready() -> void:
	set_process(visible)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		set_process(visible)
		if visible:
			_dirty = true
			queue_redraw()
	elif what == NOTIFICATION_RESIZED:
		_dirty = true
		if visible: queue_redraw()


func open(on := 0) -> void:
	leaf = on
	at = 0
	top = 0
	_dirty = true
	if visible: queue_redraw()


func _process(_dt: float) -> void:
	if not visible: return
	var state: RefCounted = game.state
	var hp := ceili(state.health)
	var arm := int(state.armor)
	var worn: String = state.worn
	var hand: String = game.in_hand()
	var coin: int = state.bag.get("coin", 0)
	var minute := int(state.hour * 60.0)
	if _dirty or leaf != _draw_leaf or at != _draw_at or top != _draw_top or size != _draw_size or Controls.pad != _draw_pad or hp != _draw_hp or arm != _draw_armor or worn != _draw_worn or hand != _draw_hand or coin != _draw_coin or minute != _draw_min:
		_dirty = false
		_draw_leaf = leaf
		_draw_at = at
		_draw_top = top
		_draw_size = size
		_draw_pad = Controls.pad
		_draw_hp = hp
		_draw_armor = arm
		_draw_worn = worn
		_draw_hand = hand
		_draw_coin = coin
		_draw_min = minute
		queue_redraw()


# ------------------------------------------------------------- what there is

## {id, icon, kind, name, count, line, on, act, does, off, needs}
func things() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var state: RefCounted = game.state
	var items: Dictionary = game.story.goods.items
	# The family's wood is a separate stack, kept out of shop sales,
	# crafting and robbery. It cannot vanish before the first build.
	if leaf in [0, 2] and game.has_building_supplies():
		var checked: bool = state.know("camp.counted")
		out.append({"name":"Shelter supplies", "icon":"timber", "count":-1,
			"line":"Four beams for the roof. Two bundles of salvage for hinges and nails. These stay here until you build the shelter.",
			"facts":[["Timber", "4 / 4"],["Salvage", "2 / 2"]],
			"does":"Counted" if checked else "Check materials", "off":checked,
			"act":game.check_building_supplies})
	if leaf in [0, 1]:
		for id: String in ["rifle", "pistol", "knife"]:
			if id == "knife":
				if game.has_hand(id): out.append({"icon": id, "name": "Tactical knife", "count": -1, "on": game.in_hand() == id, "does": "Equip", "act": game.equip.bind(id), "line": "Fast and quiet. Kills in two or three blows, or in one from behind."})
			elif game.rifle.have(id): out.append({"icon": id, "name": game.rifle.GUNS[id].name, "count": -1, "on": game.in_hand() == id, "does": "Equip", "act": game.equip.bind(id),
				"line": {"rifle": "A bolt-action sniper rifle with a scope. Very accurate and very loud: people hear it all over the city.", "pistol": "A quiet pistol for short distances. Only people within about 18 metres hear it."}[id],
				"facts": [["Loaded", str(game.rifle.arms[id].gun.count())], ["Spare rounds", str(state.bag.get(game.rifle.GUNS[id].bag, 0))]]})
		for id: String in ["sword", "spear", "crossbow", "flash", "smoke", "stone", "cracker", "thunder"]:
			if state.has(id):
				var entry := _item(id, items[id], "Equip", game.equip.bind(id), game.in_hand() == id)
				if id in ["sword", "spear", "crossbow"]:
					entry["drop"] = game.drop_weapon.bind(id)
				out.append(entry)
		# What the guards took is still his, and it says where it is.
		for id: String in ["rifle", "pistol", "sword", "spear", "crossbow"]:
			if game.watch.seized(id) and not game.has_hand(id): out.append({"icon": id, "hue": MUTE, "name": game.rifle.GUNS[id].name if id in ["rifle", "pistol"] else items[id].name, "count": -1, "off": true, "does": "Locked up",
				"line": "The guards took this. It is in the evidence chest in %s. Follow the mission \"Get Your Weapons Back\"." % state.evidence.name})
	if leaf in [0, 2]:
		if state.know("has.vest"): out.append({"icon": "armor", "name": "Body armor", "count": int(state.armor), "line": "Takes most of the damage for you until it is used up. Repair it under Crafting.", "does": ""})
		if state.know("has.glass"): out.append({"icon": "glass", "name": "Binoculars", "count": -1, "line": "Look at a guard for a moment to mark him. He then shows on your map and through walls.", "does": "Use", "act": game._raise_glass})
		if state.know("has.goggles"): out.append({"icon": "goggles", "name": "Night vision", "count": -1, "on": false, "line": "Lets you see in the dark.", "does": "Take off" if game.goggles.on else "Put on", "act": func() -> void: game.goggles.on = not game.goggles.on})
	if leaf in [0, 2, 5]:
		for id: String in ["medkit", "medicine", "ration", "bun"]:
			if state.has(id): out.append(_item(id, items[id], "Eat" if id in game.Healing.FOOD else "Use", game.healing.use.bind(id), false, state.health >= state.full()))
	if leaf == 5 and state.has("haws"): out.append(_item("haws", items.haws, "Eat", game.healing.use.bind("haws"), false, state.health >= state.full()))
	if leaf in [0, 2]:
		for id: String in ["rounds", "pistol", "bolt", "coin", "timber", "salvage", "hook", "haws", "strings", "ribbon", "hairpin"]:
			if state.has(id): out.append(_item(id, items[id]))
	if leaf in [0, 3]:
		for id: String in state.clothes:
			var c: Dictionary = game.story.goods.clothes[id]
			var lesson: String = game.missions.needs_lesson(id)
			var known: bool = game.disguise.described.get(id, 0.0) > state.elapsed
			out.append({"icon": "coat", "hue": {"field": Color("8d8a6a"), "townsman": Color("6d8796"), "servant": Color("a9a9a4"), "monk": Color("c98a4a"), "watchman": Color("b0564a")}.get(id, GOLD), "name": c.name, "count": -1,
				"on": state.worn == id, "does": "Wear" if lesson.is_empty() else "Later", "off": not lesson.is_empty(), "act": game.change_clothes.bind(id), "line": lesson if not lesson.is_empty() else c.line + (" The guards are looking for these clothes right now." if known else "")})
	if leaf == 4:
		for r: Dictionary in game.story.goods.recipes:
			if not game.economy.shown(r): continue
			var shop: bool = int(r.get("tier", 0)) > 0 and not (game.at_home() and state.tier >= int(r.tier))
			var gives: String = r.gives.keys()[0]
			out.append({"icon": "small" if gives == "pistol" else gives, "name": r.name, "count": -1, "does": "Make", "off": shop or not game.economy.can_make(r) or false, "act": func() -> void:
				var first: bool = game.economy.lesson()
				if not game.economy.make(r): return
				game.cues.play("build")
				if first:
					game.open("")
					game.ui.hud.tell("Two signals ready. Take them to Lan.", false),
				"line": "Only at your hideout, once it has a workshop." if shop else ("Restores 60 armor." if gives == "armor" else items[gives].line), "needs": game.economy.cost(r)})
	return out


func _item(id: String, row: Dictionary, does := "", act := Callable(), on := false, off := false) -> Dictionary:
	return {"icon": {"pistol": "small", "bolt": "bolt_ammo"}.get(id, id), "name": row.name, "count": int(game.state.bag[id]), "line": row.get("line", "Money. Buy supplies from Ma Kuan in the market."), "does": does, "act": act, "on": on, "off": off}


# ------------------------------------------------------------------- input

func move(way: Vector2i) -> void:
	if leaf == 6 and phone_hub():
		top = clampi(top + way.y, 0, maxi(0, _training_rows - 6))
		_dirty = true
		return
	var n := things().size()
	if n == 0: return
	at = clampi(at + way.x + way.y * across, 0, n - 1)
	_dirty = true
	if visible: queue_redraw()
	game.cues.play("focus")


func turn_leaf(way: int) -> void:
	leaf = posmod(leaf + way, LEAVES.size())
	at = 0
	top = 0
	_dirty = true
	if visible: queue_redraw()
	game.cues.play("paper")


func choose() -> void:
	var all := things()
	if at >= all.size(): return
	var t := all[at]
	if t.get("on", false) and t.does == "Equip":
		game.cues.play("choose")
		game.open("")
		game.equip("")
		_dirty = true
		if visible: queue_redraw()
		return
	if t.does == "" or t.get("off", false) or t.get("on", false):
		game.cues.play("refuse")
		return
	game.cues.play("choose")
	# What the hands have to do is done back in the world.
	if t.does != "Make": game.open("")
	t.act.call()
	_dirty = true
	if visible: queue_redraw()


func _slot(t: Dictionary) -> int:
	if t.get("does", "") == "Equip":
		for i in game.RACK.size():
			if t.icon in game.RACK[i]: return i
	return -1


func prefer() -> void:
	var all := things()
	if at >= all.size(): return
	var t := all[at]
	var slot := _slot(t)
	if slot < 0 or game.RACK[slot].size() < 2: return
	var picks: Dictionary = game.settings.of("quick")
	if picks.get(slot, "") == t.icon: picks.erase(slot)
	else: picks[slot] = t.icon
	game.settings.write(Controls)
	game.cues.play("choose")
	_dirty = true


func drop_selected() -> void:
	var all := things()
	if at >= all.size(): return
	var t := all[at]
	if not t.has("drop"): return
	t.drop.call()
	_dirty = true
	if visible: queue_redraw()


func number(i: int) -> void:
	if i < LEAVES.size(): turn_leaf(i - leaf)


func back() -> void: game.open("")
func let_go() -> void: pass
func wheel(way: int) -> void: move(Vector2i(0, way))


func point(p: Vector2, _by: Vector2, _held: bool) -> void:
	for i in _boxes.size():
		if _boxes[i].has_point(p):
			var next := i + top
			if next != at:
				at = next
				_dirty = true
				if visible: queue_redraw()
			return


func click(p: Vector2) -> void:
	for i in _tabs.size():
		if _tabs[i].has_point(p):
			turn_leaf(i - leaf)
			return
	for i in _boxes.size():
		if _boxes[i].has_point(p):
			at = top + i
			return
	if _quick.has_point(p):
		prefer()
		return
	if _button.has_point(p): choose()
	elif _drop_button.has_point(p): drop_selected()


# ----------------------------------------------------------------- drawing

func _bar(p: Vector2, wide: float, icon: String, label: String, much: float, shown: String, hue: Color) -> void:
	Icons.draw(self, icon, p + Vector2(12, 14), 12, hue)
	txt(p + Vector2(34, 19), label, 16, PAPER, BOLD)
	txt(p + Vector2(wide, 19), shown, 16, PAPER, BOLD, 2)
	draw_rect(Rect2(p + Vector2(0, 32), Vector2(wide, 12)), Color(1, 1, 1, 0.10))
	draw_rect(Rect2(p + Vector2(0, 32), Vector2(wide * clampf(much, 0.0, 1.0), 12)), hue)


func _draw() -> void:
	var frame := hub_frame()
	hub_header(frame)
	var wide := frame.size.x
	var touch := phone_hub()
	across = 4 if touch else 5
	tile = 178. if touch else 104.
	var high := frame.size.y - 78
	var o := frame.position + Vector2(0, 78)
	if not touch: txt(o + Vector2(36, 57), "Inventory", 31, PAPER, SERIF)
	_tabs.clear()
	var x := o.x + 316
	for i in LEAVES.size():
		if touch:
			var step := (wide - 48.) / LEAVES.size()
			var box := Rect2(frame.position + Vector2(24 + i * step, 106), Vector2(step - 6., 94))
			_tabs.append(box)
			draw_rect(box, Color("403b30") if i == leaf else Color("1d2d33"))
			txt(box.get_center() + Vector2(0, 9), LEAVES[i], 21, GOLD if i == leaf else PAPER, BOLD, 1)
			if i == leaf: draw_rect(Rect2(box.position.x, box.end.y - 4, box.size.x, 4), GOLD)
			continue
		var w := width(LEAVES[i], 16, BOLD)
		txt(Vector2(x, o.y + 58), LEAVES[i], 16, GOLD if i == leaf else Color(PAPER, 0.55), BOLD)
		if i == leaf: draw_rect(Rect2(x, o.y + 70, w, 3), GOLD)
		_tabs.append(Rect2(x - 10, o.y + 30, w + 20, 48))
		x += w + 26
	if not touch:
		rule(o + Vector2(36, 86), o + Vector2(wide - 36, 86))
		_self(o + Vector2(36, 112), 240.0)
	var all := things()
	at = clampi(at, 0, maxi(0, all.size() - 1))
	if touch:
		var start := frame.position + Vector2(30, 220)
		if leaf == 6:
			_moves(start, wide - 60)
			return
		if leaf == 5:
			for i in 4:
				var delta := Vector2((i % 2) * 380., floori(i / 2.) * 70.)
				var state: RefCounted = game.state
				var level: float = [state.health / state.full(), game.player.stamina, state.energy / 100., state.armor / 100.][i]
				_bar(start + delta, 350., ["heart", "bolt", "energy", "armor"][i], ["Health", "Stamina", "Energy", "Armor"][i], level, "%d%%" % roundi(level * 100), [JADE, Color("7fb4d8"), GOLD, MUTE][i])
			_tiles(start + Vector2(0, 154), 412, all)
		else: _tiles(start, 570, all)
		_about(start + Vector2(780, 0), wide - 818, all[at] if at < all.size() else {})
		return
	if leaf == 6: _moves(o + Vector2(316, 102), wide - 352)
	else: _tiles(o + Vector2(316, 112), high - 190, all)
	if leaf == 5: _ways(o + Vector2(316, 112 + (tile + GAP) * (1 + maxi(0, all.size() - 1) / across) + 16), across * (tile + GAP) - GAP)
	var side := o.x + 316 + across * (tile + GAP) + 22
	_about(Vector2(side, o.y + 112), o.x + wide - 36 - side, all[at] if at < all.size() else {})
	hub_foot(frame, "X   Category     A   Use     Y   Drop     R3   Quick slot" if Controls.pad else ("Tap an item to inspect it" if Controls.touch else "Tab   Category     Enter   Use     Delete   Drop     P   Quick slot"))


## How he is, and what others see in him.
func _self(p: Vector2, wide: float) -> void:
	var state: RefCounted = game.state
	_bar(p, wide, "heart", "Health", state.health / state.full(), "%d / %d" % [ceili(state.health), int(state.full())], RED if state.health < state.full() * 0.3 else Color("8fc98a"))
	_bar(p + Vector2(0, 54), wide, "bolt", "Stamina", game.player.stamina, "%d / %d" % [roundi(game.player.stamina * 100 * game.training.wind()), roundi(100 * game.training.wind())], Color("7fb4d8"))
	var en_col := RED if game.healing.exhausted() else (Color("d98a5b") if game.healing.tired() else Color("e5be6b"))
	_bar(p + Vector2(0, 108), wide, "energy", "Energy", clampf(state.energy / 100.0, 0.0, 1.0), "%d%%" % roundi(state.energy), en_col)
	_bar(p + Vector2(0, 162), wide, "armor", "Armor", state.armor / 100.0, "%d / 100" % int(state.armor) if state.know("has.vest") else "none", Color("8aa0c8"))
	var y := p.y + 226
	var hand: String = game.in_hand()
	for row: Array in [["Money", "%d coins" % state.bag.get("coin",0)], ["In your hands", {"": "Nothing", "knife": "Knife", "sword": "Sword", "spear": "Spear", "crossbow": "Crossbow"}.get(hand, game.rifle.GUNS[hand].name if hand in ["rifle", "pistol"] else game.throwing.NAMES.get(hand, ""))],
		["Wearing", game.story.goods.clothes[state.worn].name], ["Known as", game.legend.title()], ["Time", "Day %d, %s" % [state.day, clock(state.hour)]]]:
		txt(Vector2(p.x, y), row[0], 13, MUTE, BOLD)
		txt(Vector2(p.x, y + 20), row[1], 17, PAPER, BOLD)
		y += 46


## Everything that makes him well again, and whether he can have it now.
func _ways(p: Vector2, wide: float) -> void:
	txt(p + Vector2(0, 14), "Health, food and rest", 17, GOLD, BOLD)
	var y := p.y + 34
	var known := func(fact: String) -> bool: return game.state.know(fact)
	for row: Array in [["Food & tea", "Buy food at the market stall for health; drink tea at a teahouse for energy.", true],
		["Sleep", "Inn, Tians' farm, hideout, Su Yin's closet, or a hiding place when tired.", true],
		["Street sleep", "Possible if exhausted, but pickpockets take coin or supplies (never weapons).", true],
		["Sit down", "On any bench: restores health and catches your breath.", true],
		["Ask Lan", "She bandages your wounds. Full health.", known.call("lan.met")],
		["Ask Auntie Zhou", "A hot meal. 80 health and energy.", known.call("zhou.fed")], ["Ask Vega", "She is a medic. Full health.", known.call("vega.met")]]:
		if not row[2]: continue
		txt(Vector2(p.x, y + 14), row[0], 15, PAPER, BOLD)
		y += maxf(26., passage(Vector2(p.x + 138, y), row[1], wide - 138, 14, Color("d5dcda")) + 6.)


## What he can do with his hands, and what he could learn, and from whom.
func _moves(p: Vector2, wide: float) -> void:
	_boxes.clear()
	var fire := Controls.hint("fire")
	var rows: Array = [["Strike", [fire], "Steer with movement. Press once on the beat for double points.", true, ""],
		["Arm trap", [Controls.hint("takedown")], "Hold, steer and release. After a disarm, press %s to catch." % Controls.hint("use"), true, ""],
		["Heavy kick", [Controls.hint("reload")], "Follow a punch with an elbow. Use a kick to break guard.", true, ""],
		["Knife cut", [Controls.hint("kill")], "A lethal cut. Chain attacks with a knife, spear or sword.", true, ""],
		["Counter" if game.fight.can_counter() else "Guard", [Controls.hint("counter")], "Tap as a blow comes in. Hold to guard." if game.fight.can_counter() else "Hold to block. Rest between blows. Bo teaches counters in Act II.", true, ""],
		["Dodge", [Controls.hint("jump")], "Dodge on red. Slip bolts as the key appears." if game.bolts.learned() else "Dodge on red. Nara teaches bolt dodging in Act III.", true, ""],
		["Finish", [Controls.hint("use")], "Break their balance or fill eight bars. Get close for the spinning elbow.", true, ""],
		["Flying kick", [fire], "Strike across a gap. Finishers now include aerial kicks.", game.fight.trained("flight"), "Sai Feng, Act IV"]]
	for m: Dictionary in game.fight.moves: rows.append([m.name, game.ui.hud.keys_of(m), m.line, game.fight.knows(m.id), m.where])
	if phone_hub():
		for t: Dictionary in game.training.book:
			rows.append([t.name, ["%d / %d" % [game.training.level(t.id), int(t.most)]], t.line + "   " + str(t.gain) + " per level", true, ""])
		_training_rows = rows.size()
		for i in range(top, mini(rows.size(), top + 6)):
			var r: Array = rows[i]
			var box := Rect2(p + Vector2(0, (i - top) * 97), Vector2(wide, 92))
			draw_rect(box, Color("1d2d33"))
			txt(box.position + Vector2(18, 55), r[0], 20, GOLD, BOLD)
			var keys: String = " / ".join(r[1]) if r[3] else r[4]
			txt(Vector2(box.end.x - 20, box.position.y + 55), keys, 18, PAPER, BOLD, 2)
			var room := wide - 342. - width(keys, 18, BOLD)
			var high := passage_high(r[2], room, 17)
			passage(box.position + Vector2(286, (92. - high) * .5), r[2], room, 17, MUTE)
		return
	for i in rows.size(): _move(Rect2(p.x, p.y + i * 26, wide, 24), rows[i])
	var y := p.y + rows.size() * 26 + 6
	txt(Vector2(p.x, y + 14), "Qigong", 17, GOLD, SERIF)
	txt(Vector2(p.x + 90, y + 14), "Four timed breaths with Hong. Your gains are permanent and always active.", 14, MUTE)
	y += 24
	for t: Dictionary in game.training.book:
		var n: int = game.training.level(t.id)
		var box := Rect2(p.x, y, wide, 30)
		draw_rect(box, Color(1, 1, 1, 0.07 if n > 0 else 0.025))
		draw_rect(Rect2(box.position, Vector2(4, 30)), GOLD if n > 0 else MUTE)
		txt(box.position + Vector2(18, 23), t.name, 17, PAPER if n > 0 else MUTE, BOLD)
		txt(box.position + Vector2(200, 23), "%s   %s per level" % [t.line, t.gain], 14, Color("d5dcda") if n > 0 else MUTE)
		for k in int(t.most): diamond(Vector2(box.end.x - 24 - (int(t.most) - 1 - k) * 22, y + 17), 6, GOLD if k < n else MUTE, k < n)
		y += 32


func _move(box: Rect2, row: Array) -> void:
	var has: bool = row[3]
	var o := box.position
	draw_rect(box, Color(1, 1, 1, 0.07 if has else 0.025))
	draw_rect(Rect2(o, Vector2(4, box.size.y)), GOLD if has else MUTE)
	txt(o + Vector2(18, 19), row[0], 17, PAPER if has else MUTE, BOLD)
	txt(o + Vector2(200, 19), row[2], 14, Color("d5dcda") if has else MUTE)
	if has: caps(Vector2(box.end.x - caps_wide(row[1], 12) - 14, o.y + 3), row[1], 12)
	else: txt(Vector2(box.end.x - 14, o.y + 19), row[4], 14, GOLD, BOLD, 2)


func _tiles(p: Vector2, high: float, all: Array[Dictionary]) -> void:
	_boxes.clear()
	if all.is_empty():
		var tip := "Fen teaches you to make a signal in The Night Watch." if leaf==4 else "Nothing here yet."
		passage(p + Vector2(0, 8), tip, across * (tile + GAP) - GAP, 17, MUTE)
		return
	var rows := maxi(1, int((high + GAP) / (tile + GAP)))
	var line := at / across
	var first := top / across
	first = clampi(first, line - rows + 1, line)
	top = maxi(0, first) * across
	for i in mini(rows * across, all.size() - top):
		var t := all[i + top]
		var box := Rect2(p + Vector2(i % across, i / across) * (tile + GAP), Vector2(tile, tile))
		_boxes.append(box)
		var on := i + top == at
		draw_rect(box, Color(1, 1, 1, 0.13 if on else 0.05))
		if on: draw_rect(box, GOLD, false, 2.5)
		var hue: Color = Color(t.get("hue", PAPER), 0.35 if t.get("off", false) and leaf == 4 else 1.0)
		var mid := box.position + Vector2(tile * .5, tile * (.34 if phone_hub() else .4))
		if t.icon in ["rounds", "small"]: Icons.rounds(self, mid, 26, hue, t.icon == "small")
		else: Icons.draw(self, t.icon, mid, 26, hue)
		var s := 12.0
		while s > 9.0 and width(t.name, s, BOLD) > tile - 8: s -= 0.5
		if width(t.name, s, BOLD) <= tile - 8: txt(box.position + Vector2(tile * 0.5, tile - (23 if phone_hub() else 11)), t.name, s, PAPER, BOLD, 1)
		else: draw_multiline_string(BOLD, box.position + Vector2(4, tile - (50 if phone_hub() else 25)), t.name, HORIZONTAL_ALIGNMENT_CENTER, tile - 8, pt(12) if phone_hub() else 12, 2, PAPER)
		if t.count >= 0: txt(box.position + Vector2(tile - 8, 30 if phone_hub() else 20), str(t.count), 15, GOLD, BOLD, 2)
		if t.get("on", false):
			draw_circle(box.position + Vector2(14, 14), 6, JADE)


func _about(p: Vector2, wide: float, t: Dictionary) -> void:
	_button = Rect2()
	_drop_button = Rect2()
	_quick = Rect2()
	if t.is_empty(): return
	draw_rect(Rect2(p, Vector2(wide, 98)), Color(1, 1, 1, 0.05))
	var mid := p + Vector2(wide * 0.5, 49)
	if t.icon in ["rounds", "small"]: Icons.rounds(self, mid, 40, t.get("hue", PAPER), t.icon == "small")
	else: Icons.draw(self, t.icon, mid, 40, t.get("hue", PAPER))
	var y := p.y + 110
	y += passage(Vector2(p.x, y), t.name, wide, 23, PAPER, BOLD) + 6
	y += passage(Vector2(p.x, y), t.line, wide, 16, Color("d5dcda")) + 14
	for f: Array in t.get("facts", []):
		txt(Vector2(p.x, y + 14), f[0], 15, MUTE, BOLD)
		txt(Vector2(p.x + wide, y + 14), f[1], 15, PAPER, BOLD, 2)
		y += 38 if phone_hub() else 26
	for need: String in t.get("needs", {}):
		var has: int = game.state.bag.get(need, 0)
		txt(Vector2(p.x, y + 14), game.story.goods.items[need].name, 15, MUTE, BOLD)
		txt(Vector2(p.x + wide, y + 14), "%d of %d" % [has, int(t.needs[need])], 15, JADE if has >= int(t.needs[need]) else RED, BOLD, 2)
		y += 38 if phone_hub() else 26
	if t.does == "": return
	y += 10
	var slot := _slot(t)
	if slot >= 0:
		var current: String = game.in_hand()
		var equipped: String = game.ui.hud._WHEEL_NAMES.get(current, current.capitalize())
		var msg := "In hand   ·   " + equipped
		if current in ["pistol", "rifle"]: msg += "   ·   %d loaded" % game.rifle.gun.count()
		y += passage(Vector2(p.x, y), msg, wide, 15, JADE, BOLD) + 12
		if game.RACK[slot].size() > 1:
			_quick = Rect2(p.x, y, wide, 94 if phone_hub() else 42)
			draw_rect(_quick, Color("304247"))
			var text := "First in slot %d" if game.settings.of("quick").get(slot, "") == t.icon else "Use first in slot %d"
			txt(_quick.get_center() + Vector2(0, 6), text % (slot + 1) + "   ·   " + Controls.hint("slot%d" % (slot + 1)), 15, PAPER, BOLD, 1)
			y += _quick.size.y + 8
	_button = Rect2(p.x, y, wide - 166 if t.has("drop") else wide, 94 if phone_hub() else 46)
	var can_put_away: bool = t.get("on", false) and t.does == "Equip"
	var off: bool = t.get("off", false) or (t.get("on", false) and not can_put_away)
	draw_rect(_button, Color(1, 1, 1, 0.10) if off else Color("ecc47f"))
	var words: String = "Put away" if can_put_away else (("Wearing" if t.does == "Wear" else "Equipped") if t.get("on", false) else t.does)
	txt(_button.get_center() + Vector2(0, 7), words, 18, Color(PAPER, 0.6) if off else INK, BOLD, 1)
	if t.has("drop"):
		_drop_button = Rect2(p.x + wide - 156, y, 156, _button.size.y)
		draw_rect(_drop_button, Color(RED, 0.18))
		draw_rect(_drop_button, Color(RED, 0.65), false, 1.5)
		txt(_drop_button.get_center() + Vector2(0, 6), "Drop", 16, PAPER, BOLD, 1)
