extends RefCounted
## Acts: how far one is, how one ends, and the card that says so. An Act is over
## when all of its main missions are done. The last of them is about its boss.
## What an Act is called, where it plays, who its boss is and how he can end is
## in the `acts` of game/story/missions.json; its last scene is the one that
## `ends` "act 1" in endings.json. No names and no story in here.
##
## Kept in state.missions: `told`, the last Act whose title was shown. `from`, what
## things were like when an Act began. `closed`, the Acts whose card was turned.

var game: Node3D
var rows: Array = []
var _earned: Array = []


func _init(of: Node3D) -> void:
	game = of
	var data: Dictionary = game.story.read("missions")
	rows = game.missions.acts
	_earned = data.earned
	for a: Dictionary in rows:
		game.story.tales["act_%d" % a.id] = {"look": "act", "act": int(a.id), "lines": [{"who": a.name, "text": a.title}]}
		game.story.tales["act_%d_closed" % a.id] = {"look": "closed", "act": int(a.id), "lines": [{"who": a.name, "text": a.title}]}


func reached() -> int:
	return maxi(1, game.missions.act())


func row(n: int) -> Dictionary:
	return rows[clampi(n, 1, rows.size()) - 1]


func mains(n: int) -> Array:
	return game.missions.rows.filter(func(r: Dictionary) -> bool: return int(r.act) == n and not r.get("side", false))


## The errands of an Act that need not be done, but for those that come again.
func sides(n: int) -> Array:
	return game.missions.rows.filter(func(r: Dictionary) -> bool: return int(r.act) == n and r.get("side", false) and not r.get("again", false))


## [main missions done, how many there are].
func progress(n: int) -> Array:
	var all := mains(n)
	return [all.filter(func(r: Dictionary) -> bool: return game.missions.done(r.id)).size(), all.size()]


func over(n: int) -> bool:
	var p := progress(n)
	return p[0] == p[1]


## Whether this mission, and this step of it, is the one with the boss.
func final(id: String) -> int:
	for a: Dictionary in rows: if a.has("boss") and a.boss.mission == id: return int(a.id)
	return 0


## How the boss of an Act ended: {head, text, lost}, or empty as long as he has not.
func outcome(n: int) -> Dictionary:
	for e: Dictionary in row(n).get("boss", {}).get("ends", []):
		if not game.story.holds(e.when): continue
		if e.has("recap") and game.missions.done(row(n).boss.mission):
			return e.merged({"text":e.recap}, true)
		return e
	return {}


## Whom he may know of: those of the Acts he has reached, and whoever has been
## dealt with before his time.
func targets() -> Array:
	var out: Array = []
	for a: Dictionary in rows:
		if not a.has("dossier") or int(a.id) > reached(): continue
		var clue: String = a.dossier.get("learned", "")
		if clue != "" and reached() == int(a.id) and not game.missions.done(clue) and not game.missions.doing(a.boss.mission): continue
		out.append(a.dossier)
	return out + known()


## The same without those who only stand on a stage: these can be marked on the map.
func known() -> Array:
	return game.story.court.filter(func(n: Dictionary) -> bool: return int(n.get("act", 1)) <= reached() or game.state.fates.has(n.id))


## What became of somebody, in a word, or "".
func fate(id: String) -> String:
	for a: Dictionary in rows:
		if a.get("dossier", {}).get("id", "") != id: continue
		var e := outcome(int(a.id))
		return "" if e.is_empty() else ("got away" if e.get("lost", false) else "dealt with")
	return game.state.fates.get(id, "")


# ------------------------------------------------------------ begin and end

## A main mission has begun. The first of an Act shows its title.
func mission_began(r: Dictionary) -> void:
	if r.get("side", false): return
	var n := int(r.act)
	var kept: Dictionary = game.state.missions
	if not kept.has("from"): kept.from = {}
	if not kept.from.has(n): kept.from[n] = _now()
	if n > int(kept.get("told", 1)):
		kept.told = n
		game.tales.append("act_%d" % n)


## The boss has been dealt with, or has got what he wanted. The card for it
## waits until nobody hunts the player.
func stepped(r: Dictionary) -> void:
	var n := final(r.id)
	if n == 0: return
	var kept: Dictionary = game.state.missions
	if n in kept.get("won", []) or game.missions.step_of(r.id).get("id", "") == row(n).boss.step: return
	var e := outcome(n)
	if e.is_empty() or r.steps[0].id == game.missions.step_of(r.id).get("id", ""): return
	kept.won = kept.get("won", []) + [n]
	game.guide.card("lost" if e.get("lost", false) else "won", e.head, e.text)
	game.guide.cards[-1].act = row(n).name


## The scenes and the card that end every Act that is over and has not been
## closed yet. Asked for when a mission ends, and after loading.
func closing() -> Array[String]:
	var out: Array[String] = []
	for a: Dictionary in rows:
		var n := int(a.id)
		if n > reached() or not a.has("boss") or n in game.state.missions.get("closed", []) or not over(n): continue
		out.append_array(game.cinema.ending("act %d" % n))
		out.append("act_%d_closed" % n)
	return out


## The last page of an Act has been turned.
func turned(tale: String) -> void:
	var t: Dictionary = game.story.tales.get(tale, {})
	if t.get("look", "") != "closed": return
	var shut: Array = game.state.missions.get("closed", [])
	if not int(t.act) in shut: shut.append(int(t.act))
	game.state.missions.closed = shut
	if not game.testing: game.call_deferred("autosave")


func _now() -> Dictionary:
	var s: RefCounted = game.state
	return {"bonds": s.bonds.duplicate(), "trust": s.trust.duplicate(), "coin": int(s.bag.get("coin", 0)), "fame": int(s.legend.stage), "has": _earned.map(func(e: Array) -> String: return e[0]).filter(s.know)}


## All that the card at the end of an Act says.
func summary(n: int) -> Dictionary:
	var s: RefCounted = game.state
	# A save from before Acts were counted does not know how this one began.
	var was: Dictionary = s.missions.get("from", {}).get(n, {"bonds": {}, "trust": {}, "coin": 0, "fame": 0, "has": []})
	var out := {"row": row(n), "outcome": outcome(n), "main": progress(n), "earned": [], "people": [], "places": [], "sides": {}}
	for e: Array in _earned: if s.know(e[0]) and not e[0] in was.has: out.earned.append(e[1])
	var coin := int(s.bag.get("coin", 0)) - int(was.coin)
	if coin > 0: out.earned.append("%d coins" % coin)
	if int(s.legend.stage) > int(was.fame): out.earned.append("A name: %s" % game.legend.title())
	for f: Dictionary in game.story.folk:
		var by := int(s.bonds.get(f.id, 0)) - int(was.bonds.get(f.id, 0))
		if by != 0: out.people.append([f.name, by, game.regard.word(f.id)])
	out.people.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	for ward: String in s.trust:
		var by := int(s.trust[ward]) - int(was.trust.get(ward, 0))
		if by != 0: out.places.append([ward, by])
	out.places.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	var all := sides(n)
	var left: Array = all.filter(func(r: Dictionary) -> bool: return not game.missions.done(r.id))
	out.sides = {"done": all.size() - left.size(), "of": all.size(), "open": left.filter(func(r: Dictionary) -> bool: return game.missions.doing(r.id)).map(func(r: Dictionary) -> String: return r.title), "left": left.size()}
	return out
