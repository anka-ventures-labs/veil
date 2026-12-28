extends RefCounted
## Teaches by doing. One card at a time says which key does what, when it is
## first of use, and goes when it has been done. game/story/lessons.json, in
## order:
##   id     and `after`, a lesson that has to be learnt first
##   when   words of story.gd that must hold       now   words of _now below
##   text   what to press, {action} is drawn as a key
##   done   words of _now, one of which ends it    secs  or it goes by itself
## Everything is remembered in the campaign, and can be turned off.

const LEAST := 1.6
const QUICK := 0.25
const STALE := 22.0

var game: Node3D
var rows: Array = []
## The lesson on the screen, and for how long. `over` counts down once it is done.
var row := {}
var age := 0.0
var over := -1.0
var _rest := 0.0
var _turned := 0.0
var _went := 0.0
var _was := Vector2.ZERO
var _at := Vector3.ZERO
var _seeded := false
var _did := {}
var _ever := {}
var _counts := {}


func _init(of: Node3D) -> void:
	game = of
	rows = game.story.read("lessons")
	for r: Dictionary in rows:
		for w: String in r.get("done", []): _counts[w] = int(_counts.get(w, 0)) + 1


## Tells that something was done, by the name of its key.
func did(what: String) -> void:
	_did[what] = true
	_ever[what] = true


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
		"watched": return game.watch.watchers.any(func(g: Node3D) -> bool: return is_instance_valid(g) and g.up() and g.meter > 0.08)
		"hunted": return game.watch.hunted()
		"behind": return game.reach.grip.has("who")
		"offer": return not game.reach.use.is_empty()
		"hurt": return game.state.health < game.state.full() * 0.6 and game.healing.best() != ""
		"open": return game.fight.open() != null
		"melee": return game.fight.on() and not p.armed
		"coming": return game.reach.coming() and not p.armed
		"red_coming": return game.reach.red_coming() and not p.armed
		"has_disguise": return game.state.clothes.any(func(c: String) -> bool: return c != "townsman" and c != "field")
		"drum": return game.marks.of("drum").any(func(m: Dictionary) -> bool: return m.at.distance_to(p.global_position) < 7.0 and not game.state.know("cut." + str(m.at)))
		"down_near": return not game.fight.hot() and game.bodies.rows.any(func(r: Dictionary) -> bool: return not r.hidden and not r.stripped and is_instance_valid(r.who) and r.who != p.carrying and game.state.elapsed - r.get("since", -9.0) > 1.0 and r.who.global_position.distance_to(p.global_position) < 3.5)
		"hide_spot": return (_now("watched") or _now("hunted")) and p.doing != "hide" and _near_hide(p.global_position)
		"has_gadget": return game.state.has("flash") or game.state.has("smoke") or game.state.has("cracker") or game.state.has("thunder") or game.in_hand() in ["flash", "smoke", "thunder", "stone", "cracker"]
		"night": return game.world.night > 0.6
		"curfew": return game.curfew()
		"holding": return p.holding != null
		"rope": return game.reach.use.get("label", "") in ["Climb", "Climb down"] and game.state.has("hook")
		"lock": return game.reach.use.get("label", "") == "Pick the lock"
		"body": return p.carrying != null
		"guard": return game.around(p.global_position, 16.0).any(func(o: Node3D) -> bool: return o.is_in_group("watch") and o.up())
		"target": return not game.guide.target().is_empty()
	return _did.has(word) or game.riding.now(word)


func _near_hide(at: Vector3) -> bool:
	for m: Dictionary in game.marks.of("hide"):
		if m.at.distance_to(at) < 6.0: return true
	for m: Dictionary in game.marks.of("barrel"):
		if m.at.distance_to(at) < 5.0 and game.reach.room_in(m.at, 1): return true
	for c: Dictionary in game.chests.rows:
		if game.chests.is_stash(c) and not game.chests.fixed(c) and c.at.distance_to(at) < 5.0: return true
	return false


func tick(dt: float) -> void:
	var p: Node3D = game.player
	var look := Vector2(p.yaw, p.pitch)
	if not _seeded or p.gone:
		_was = look
		_at = p.global_position
		_seeded = not p.gone
	else:
		_turned += absf(wrapf(look.x - _was.x, -PI, PI)) + absf(look.y - _was.y)
		_was = look
		var step := p.global_position.distance_to(_at)
		if step < 2.0: _went += step
		_at = p.global_position
		if p.armed: _ever["armed"] = true
		if p.scoped: _ever["scoped"] = true
		if p.holding_breath: _ever["breath"] = true
		if p.running: _ever["running"] = true
		if p.crouched: _ever["crouched"] = true
	if not game.settings.of("lessons") or p.gone:
		row = {}
		return
	if row.is_empty():
		_rest -= dt
		if _rest <= 0.0: _next()
		return
	age += dt
	if over >= 0.0:
		over -= dt
		if over <= 0.0:
			row = {}
			over = -1.0
			_rest = 0.8
		return
	var learnt: bool = age >= QUICK and row.get("done", []).any(_now)
	if learnt:
		game.state.facts["lesson." + row.id] = true
		over = 0.9
		game.cues.play("choose")
		return
	if age < LEAST: return
	# What it is about has gone by: a guard walked on, a rope is out of reach, or the mission moved on.
	var past: bool = (row.get("while", false) and not row.get("now", []).all(_now)) or (row.has("when") and not game.story.holds(row.when))
	if row.has("secs") and age > float(row.secs):
		game.state.facts["lesson." + row.id] = true
		over = 0.01
	elif not row.has("secs") and not row.id in ["look", "walk"] and age > STALE:
		game.state.facts["lesson." + row.id] = true
		over = 0.01
	elif past:
		row = {}
		_rest = 2.0


func _already_done(r: Dictionary) -> bool:
	if r.id in ["look", "walk"]: return false
	for w: String in r.get("done", []):
		if _ever.has(w) and int(_counts.get(w, 0)) == 1 and not w in ["reload", "kill", "jump"]: return true
		if not w in ["turned", "walked", "climbed"] and not _did.has(w) and _now(w): return true
	return false


func _next() -> void:
	for r: Dictionary in rows:
		if knows(r.id) or (r.has("after") and not knows(r.after)): continue
		if r.id == "draw" and _now("rifle") and (_ever.has("armed") or _now("armed")):
			game.state.facts["lesson.draw"] = true
			continue
		if not game.story.holds(r.get("when", [])) or not r.get("now", []).all(_now): continue
		# Done already without being told: nothing to teach.
		if _already_done(r):
			game.state.facts["lesson." + r.id] = true
			continue
		row = r
		age = 0.0
		over = -1.0
		_turned = 0.0
		_went = 0.0
		_did.clear()
		return
