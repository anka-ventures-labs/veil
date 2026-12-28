extends RefCounted
## Campaigns on disk: three slots and one the game keeps by itself. A save is
## written beside the old one and only then put in its place, and the one
## before is kept, so a crash or a full disk costs nothing.

const SLOTS := ["1", "2", "3", "auto", "prototype"]
const State := preload("res://game/state.gd")


## Before the names of saves made by tests, so that they never touch real ones.
static var apart := ""


static func file(slot: String) -> String:
	if slot == "prototype": return "user://%smandate_1.save" % apart
	return "user://%sveil_%s.save" % [apart, slot]


static func write(slot: String, data: Dictionary) -> bool:
	if slot == "prototype": return false
	var path := file(slot)
	var out := FileAccess.open(path + ".new", FileAccess.WRITE)
	if out == null: return false
	out.store_var(data)
	out.flush()
	var well := out.get_error() == OK
	out.close()
	if not well or read_file(path + ".new").is_empty(): return false
	if not read_file(path).is_empty():
		if FileAccess.file_exists(path + ".old"): DirAccess.remove_absolute(path + ".old")
		if DirAccess.rename_absolute(path, path + ".old") != OK: return false
	return DirAccess.rename_absolute(path + ".new", path) == OK


static func read_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var f := FileAccess.open(path, FileAccess.READ)
	# The first four bytes say how long the rest should be.
	if f == null or f.get_length() < 8 or f.get_length() != f.get_32() + 4: return {}
	f.seek(0)
	var data: Variant = f.get_var()
	if not data is Dictionary: return {}
	if path == file("prototype"): return _prototype(data)
	return data if data.has("version") else {}


## The prototype used different streets, but the same offices and three camps.
## Start at the new lookout. Never write back into the old slot.
static func _prototype(old: Dictionary) -> Dictionary:
	if not old.has_all(["vacant", "health", "coins", "timber", "scrap", "rounds", "reserve", "charges", "tier", "camp_index", "tracking", "favor"]): return {}
	if not old.vacant is Array or old.vacant.size() != 6: return {}
	for key in ["health", "coins", "timber", "scrap", "rounds", "reserve", "charges", "tier", "camp_index", "tracking", "favor", "time"]:
		if typeof(old.get(key, 0)) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(old.get(key, 0)): return {}
	var s := State.new()
	s.health = clampf(old.health, 1, 100) * State.FULL / 100.0
	s.loaded = clampi(old.rounds, 0, 5)
	s.facts["has.rifle"] = true
	s.bag.merge({"coin": old.coins, "timber": old.timber, "salvage": old.scrap, "rounds": old.reserve, "thunder": old.charges}, true)
	s.hour = fposmod(12.0 + fposmod(old.get("time", 0.0), 420.0) * 24.0 / 420.0, 24.0)
	if old.tier > 0 and old.camp_index in [0, 1, 2]:
		s.base = old.camp_index
		s.tier = clampi(old.tier, 1, 2)
	for ward in s.trust: s.trust[ward] = clampi(old.favor - 3, -3, 0)
	var names := ["shen", "qiao", "jin", "wu", "lin", "zhao", "trader", "hideout"]
	for i in 6:
		if old.vacant[i]: s.fates[names[i]] = "dead"
	s.tally.killed = s.fates.size()
	if old.tracking >= 0 and old.tracking < names.size() and not s.fates.has(names[int(old.tracking)]): s.tracked = names[int(old.tracking)]
	return {"version": State.VERSION, "prototype": true, "state": s.pack(),
		"headline": {"day": s.day, "hour": s.hour, "ward": "Lingzhou", "elapsed": 0.0, "vacant": s.fates.size(), "written": 0.0}}


## The save, or the one before it if this one is damaged.
static func read(slot: String) -> Dictionary:
	var data := read_file(file(slot))
	return data if not data.is_empty() else read_file(file(slot) + ".old")


## Brings an older save up to today's shape, one version at a time.
static func bring_up(data: Dictionary, today: int) -> Dictionary:
	if data.get("version", today + 1) > today: return {}
	if data.version < 2: _to_campaign(data)
	if data.version < 3: _to_kit(data)
	if data.version < 4:
		# Health went to a hundred.
		data.version = 4
		data.state.health = float(data.state.get("health", 100.0)) * State.FULL / 100.0
	if data.version < 5: _to_acts(data)
	if data.version < 6: _to_border(data)
	if data.version < 7: _to_capital(data)
	# A save with the new missions must not open in a build without them.
	if data.version < 8: data.version = 8
	if data.version < 9 and today >= 9: _to_stone_ford(data)
	if data.version < 10 and today >= 10: _to_schools(data)
	# Older releases do not understand an in-progress archery lesson.
	if data.version < 11 and today >= 11:
		data.version = 11
		data.state.version = 11
	if data.version < 12 and today >= 12:
		data.version = 12
		data.state.version = 12
		# A visit to the levy post cannot be inserted after its outcome.
		# Keep a running story's original route after Cloud's first ride.
		var m: Dictionary = data.state.get("missions", {})
		var seen: Array = m.get("done",[]) + m.get("at",{}).keys()
		if m.get("before_field_ride",false) or int(m.get("act",0)) >= 2 or "first_horse" in m.get("done",[]) or seen.any(func(id:String)->bool:return id in ["red_thread","fen_tools","open_hand","mountain_kept","thunder","barrow","zhen_herbs","short_iron"]):
			m.original_levy = true
	if data.version < 13 and today >= 13:
		data.version = 13
		data.state.version = 13
		# Numerical steps in a running case cannot be reinterpreted.
		# The walk to Lingzhou is unchanged. The new order starts with Su.
		var m: Dictionary = data.state.get("missions", {})
		var begun: Array = m.get("done", []) + m.get("at", {}).keys()
		if int(m.get("act", 1)) > 2 or "barrow" in m.get("done", []) or begun.any(func(id:String)->bool: return id in ["teahouse", "second_column", "magistrate", "knot", "names", "one_part", "only_door", "mei_debt", "old_master", "turning_gate", "still_water", "haws", "ledge", "little_fish", "hua_pin", "measure", "stamp", "third_spear", "strings", "canal_walk"]):
			m.original_river = true
	if data.version < 14 and today >= 14:
		data.version = 14
		data.state.version = 14
		var m: Dictionary = data.state.get("missions", {})
		if int(m.get("act", 1)) >= 3 or "only_door" in m.get("done",[]) or m.get("at",{}).has("border_road"):
			m.original_frontier = true
	if data.version < 15 and today >= 15:
		data.version = 15
		data.state.version = 15
		var m: Dictionary = data.state.get("missions", {})
		# In the old sequence Qing's report could already be running
		# beside the boat journey. Keep both of those step indices.
		if int(m.get("act", 1)) >= 4 or "nine_letters" in m.get("done", []) or m.get("at", {}).has("river_road"):
			m.original_capital = true
	if data.version < 16 and today >= 16:
		data.version = 16
		data.state.version = 16
		var m: Dictionary = data.state.get("missions", {})
		# The register and wagon list used to run alongside the capital.
		# Preserve a live route, its choices and its time at the palace.
		var seen: Array = m.get("at", {}).keys() + m.get("done", [])
		if int(m.get("act", 1)) >= 5 or "steward" in m.get("done", []) or seen.any(func(id: String) -> bool: return id in ["receipts","witnesses","seed_return","owens_letter","empty_granary","chair","weather"]):
			m.original_palace = true
	return data


## Preserve the old counter and paid qigong, without marking the new
## partner lessons complete. A player can still visit each school.
static func _to_schools(data: Dictionary) -> void:
	data.version = 10
	var s: Dictionary = data.state
	s.version = 10
	var facts: Dictionary = s.get("facts", {})
	if facts.get("move.elbow", false) or "old_master" in s.get("missions", {}).get("done", []):
		facts["move.counter"] = true
	for id: String in ["body","iron","breath"]:
		if int(s.get("training",{}).get(id,0)) > 0: facts["school.breath"] = true
	s.facts = facts


## Keep old campaigns exactly where their owner left them. A scene that
## has already happened closes the preceding branch of the new opening.
## Do not invent a discovery, a conversation, or its relationship reward.
static func _to_stone_ford(data: Dictionary) -> void:
	data.version = 9
	var s: Dictionary = data.state
	s.version = 9
	var m: Dictionary = s.get("missions", {})
	if m.is_empty(): return
	var reached: Array = m.get("at", {}).keys() + m.get("done", [])
	if m.get("next", "") != "": reached.append(m.next)
	var past_farm: bool = int(m.get("act", 0)) >= 2 or "thunder" in reached or "mountain_kept" in reached
	if past_farm or "two_of_you" in reached: m.before_roll_call = true
	if past_farm:
		m.before_field_ride = true
		# Preserve access if the old player already rode a horse, or is
		# on the frontier where Lan can no longer supervise the first ride.
		if s.get("facts", {}).get("did.mounted", false) or int(m.get("act", 0)) >= 3:
			if not s.has("facts"): s.facts = {}
			s.facts["horse.trained"] = true
	# The previous call, race and stable steps gained two preceding
	# stops in the field. A rider already past them resumes the right one.
	if int(m.get("at", {}).get("first_horse", -1)) >= 3: m.at.first_horse += 2


## Before the campaign there was a city and no story. Whoever played in it has
## the rifle and knows the streets: they join at the second ledger.
static func _to_campaign(data: Dictionary) -> void:
	data.version = 2
	if data.has("headline"): data.headline.old = true
	var s: Dictionary = data.state
	s.trust["Stone Ford"] = 0
	for fact in ["has.rifle", "levy.over", "levy.left", "tian.after", "zhou.met", "zhou.fed", "water.given", "tian.met", "lan.met", "lan.shrine", "su.met", "su.deal", "slept"]: s.facts[fact] = true
	s.missions = {"at": {"second_column": 0}, "done": ["warm_room", "two_of_you", "mountain_kept", "thunder", "barrow", "teahouse"], "act": 2, "told": 2, "followed": "second_column"}
	if "townsman" not in s.clothes: s.clothes.append("townsman")
	s.bag["hook"] = 1


## The case at the shrine came to hold more than a rifle. Whoever had opened it
## already finds the rest in his bag.
static func _to_kit(data: Dictionary) -> void:
	data.version = 3
	var s: Dictionary = data.state
	if not s.facts.get("has.rifle", false): return
	for fact in ["has.pistol", "has.knife", "has.glass", "has.goggles", "has.vest"]: s.facts[fact] = true
	if "short_iron" in s.missions.get("done", []): s.facts["owens.pack"] = true
	s.armor = 100.0
	for row: Array in [["rounds", 30], ["pistol", 60], ["flash", 3], ["smoke", 3], ["medkit", 2], ["ration", 3]]: s.bag[row[0]] = s.bag.get(row[0], 0) + row[1]


## Vega and the abbess came after Jin Luo and in the third Act. Now they come
## before him, in the second. Whatever is under way goes on as it is; missions.gd
## (`lead_on`) then sends him to what he has not done yet.
static func _to_acts(data: Dictionary) -> void:
	data.version = 5
	var m: Dictionary = data.state.get("missions", {})
	if m.is_empty(): return
	var at: Dictionary = m.get("at", {})
	var done: Array = m.get("done", [])
	# The captain is looked for first: a step more, before the one with him.
	if int(at.get("thunder", 0)) > 0: at.thunder = int(at.thunder) + 1
	var closed: Array = []
	var second: bool = not at.has("knot") and not at.has("names") and "names" in done and "only_door" in done
	if "thunder" in done: closed.append(1)
	if second: closed.append(2)
	elif int(m.get("act", 0)) == 3:
		m.act = 2
		m.told = 2
	if "nine_letters" in done: closed.append(3)
	if "steward" in done: closed.append(4)
	m.closed = closed


## The third Act went to a place of its own, and the censor out of it into the
## fourth. Whoever had dealt with General Wu in the city has that Act behind him,
## and can go and look at the town. Whoever had not goes there next.
static func _to_border(data: Dictionary) -> void:
	data.version = 6
	var m: Dictionary = data.state.get("missions", {})
	if m.is_empty(): return
	var at: Dictionary = m.get("at", {})
	var done: Array = m.get("done", [])
	var closed: Array = m.get("closed", [])
	if "nine_letters" in done or data.state.get("fates", {}).has("wu"):
		var was: bool = at.has("nine_letters")
		at.erase("nine_letters")
		for id: String in ["border_road", "last_well", "pay_caravan", "held_letters", "the_cells", "nine_letters"]: if not id in done: done.append(id)
		data.state.facts["place.border.open"] = true
		if not 3 in closed: closed.append(3)
		if was: m.next = "thunder_master"
	elif int(m.get("act", 0)) >= 3:
		# The title of the new Act is still to be shown.
		m.act = 3
		m.told = 2
		if at.has("nine_letters"):
			at.erase("nine_letters")
			m.next = "border_road"
	m.closed = closed


## The fourth Act went to the capital, and what is left to do in the first city's
## palace came after it, into the fifth. Whoever was in the middle of the old one
## travels there next; what he knows, whom he has won and whom he has dealt with
## stays as it is. Whoever waits for the storm already has all of it behind him.
static func _to_capital(data: Dictionary) -> void:
	data.version = 7
	# The same names now belong to the capital. A film already earned in
	# Lingzhou keeps its original location, cast and outcome on reload.
	var pending: Array = data.get("pending_story", [])
	for i in pending.size():
		var id: String = pending[i]
		if id == "end_reader" or id.begins_with("end_thunder_master") or id.begins_with("end_steward_"):
			pending[i] = "end_legacy_" + id.trim_prefix("end_")
	var s: Dictionary = data.state
	var m: Dictionary = s.get("missions", {})
	if m.is_empty(): return
	var at: Dictionary = m.get("at", {})
	var done: Array = m.get("done", [])
	if at.has("weather") or "weather" in done:
		# The boat was part of the old main story. Do not send a second one.
		if "steward" in done and not "six_chests" in done: done.append("six_chests")
		for id: String in ["river_road", "green_flag", "roof_runner", "ears", "reader", "thunder_master", "curtain", "steward"]: if not id in done: done.append(id)
		s.facts["place.capital.open"] = true
		s.facts["place.palace.open"] = true
		return
	var on_boat: bool = at.has("steward") and s.facts.get("count.copied", false)
	var was := false
	for id: String in ["reader", "thunder_master", "empty_granary", "chair", "steward"]:
		if at.has(id): was = true
		at.erase(id)
		if id == "steward": done.erase(id)
	# A save from the public count may already be part-way through the
	# pursuit. Keep the original sailing time, route and guards at the ferry.
	if on_boat:
		at.six_chests = 1
		s.facts["cargo.checked"] = true
		for how: String in ["gone", "taken", "dead"]:
			if s.facts.get("cao." + how, false): s.facts["purser." + how] = true
		for event: Array in s.get("later", []):
			if event[1] == "fact cao.gone": event[1] = "fact purser.gone"
		if m.get("ways", {}).has("steward"):
			m.ways.six_chests = m.ways.steward
			m.ways.erase("steward")
	else:
		for fact: String in ["landing.over", "landing.seen"]: s.facts.erase(fact)
	for fact: String in ["cao.out", "cao.gone"]: s.facts.erase(fact)
	s.later = s.get("later", []).filter(func(l: Array) -> bool: return not l[1] in ["fate lin taken", "fact cao.gone"])
	if s.get("fates", {}).has("lin") and not "reader" in done: done.append("reader")
	if not was and not m.has("next") and int(m.get("act", 0)) < 4: return
	if not "nine_letters" in done:
		# With the censor before he ever was at the border.
		if was: m.next = "border_road"
		return
	# The title of the new Act is still to be shown.
	m.act = 3
	m.told = 3
	m.closed = m.get("closed", []).filter(func(n: Variant) -> bool: return int(n) < 4)
	m.next = "river_road"


static func headline(slot: String) -> Dictionary:
	var data := read(slot)
	return data.get("headline", {})


## Whether a slot was written before the campaign existed.
static func before_story(slot: String) -> bool:
	return bool(headline(slot).get("old", slot == "prototype"))


static func newest() -> String:
	var best := ""
	var when := -1.0
	for slot: String in SLOTS:
		var h := headline(slot)
		if h.get("written", -1.0) > when:
			when = h.written
			best = slot
	return best
