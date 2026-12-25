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
var _did := {}


func _init(of: Node3D) -> void:
	game = of
	rows = game.story.read("lessons")


## Tells that something was done, by the name of its key.
func did(what: String) -> void:
	_did[what] = true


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
		"night": return game.world.night > 0.6
		"curfew": return game.curfew()
		"holding": return p.holding != null
		"rope": return game.reach.use.get("label", "") in ["Climb", "Climb down"] and game.state.has("hook")
		"lock": return game.reach.use.get("label", "") == "Pick the lock"
		"body": return p.carrying != null
		"guard": return game.around(p.global_position, 16.0).any(func(o: Node3D) -> bool: return o.is_in_group("watch") and o.up())
		"target": return not game.guide.target().is_empty()
	return _did.has(word) or game.riding.now(word)


func tick(dt: float) -> void:
	var p: Node3D = game.player
	var look := Vector2(p.yaw, p.pitch)
	_turned += absf(wrapf(look.x - _was.x, -PI, PI)) + absf(look.y - _was.y)
	_was = look
	var step := p.global_position.distance_to(_at)
	if step < 2.0: _went += step
	_at = p.global_position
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
	if age < LEAST: return
	var learnt: bool = row.get("done", []).any(_now)
	# What it is about has gone by: a guard walked on, a rope is out of reach.
	var past: bool = row.get("while", false) and not row.get("now", []).all(_now)
	if learnt or (row.has("secs") and age > float(row.secs)):
		game.state.facts["lesson." + row.id] = true
		over = 0.9 if learnt else 0.01
		if learnt: game.cues.play("choose")
	elif past:
		row = {}
		_rest = 2.0


func _next() -> void:
	_did.clear()
	for r: Dictionary in rows:
		if knows(r.id) or (r.has("after") and not knows(r.after)): continue
		if not game.story.holds(r.get("when", [])) or not r.get("now", []).all(_now): continue
		# Done already without being told: nothing to teach.
		row = r
		age = 0.0
		over = -1.0
		_turned = 0.0
		_went = 0.0
		return
