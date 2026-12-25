extends RefCounted
## What somebody who is down has on him. Fixed for each person, so that a
## second look finds what the first one left.

const TITLES := {"uniform": "Guard's uniform", "key": "Key"}


## item -> count, in the order it is shown.
static func of(who: Node3D) -> Dictionary:
	if who.has_meta("spoils"): return who.get_meta("spoils")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["spoils", who.id, who.kind])
	var out := {}
	if who.is_in_group("watch"):
		if who.ranged:
			out.crossbow = 1
			out.bolt = rng.randi_range(5, 9)
		elif who.captain: out.sword = 1
		else: out.spear = 1
		out.uniform = 1
		out.coin = rng.randi_range(8, 15) if who.captain else rng.randi_range(2, 5)
		if who.captain: out.key = 1
		if rng.randf() < 0.45: out.bun = rng.randi_range(1, 2)
		if rng.randf() < (0.6 if who.captain else 0.2): out.medicine = 1
		if rng.randf() < 0.12: out.cracker = 1
	else:
		out.coin = rng.randi_range(1, 4)
		if rng.randf() < 0.35: out.bun = 1
	who.set_meta("spoils", out)
	return out


static func title(item: String, goods: Dictionary) -> String:
	return TITLES.get(item, goods.items.get(item, {}).get("name", item.capitalize()))


static func line(item: String, goods: Dictionary) -> String:
	return {"uniform": "Lets you walk the streets at night and pass most gates. Guards cannot tell one uniform from another.", "key": "Opens the locked doors of this place."}.get(item, goods.items.get(item, {}).get("line", "Money."))


## Takes one thing off him, all there is of it.
static func take(who: Node3D, item: String, game: Node3D) -> void:
	var all: Dictionary = of(who)
	if not all.has(item): return
	var n: int = all[item]
	all.erase(item)
	match item:
		"uniform":
			if not "watchman" in game.state.clothes: game.state.clothes.append("watchman")
			game.disguise.described.erase("watchman")
		"key": game.state.facts["key." + game.zones.at(who.global_position, 0.0).tag] = true
		_: game.state.give(item, n)
	if item in ["spear", "sword", "crossbow"] and who.person.dropped and is_instance_valid(who.person.dropped): who.person.dropped.queue_free()
