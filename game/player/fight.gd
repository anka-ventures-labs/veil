extends Node
## Hand to hand, after the freeflow of the Arkham games and the balance of Sifu.
## One key, one thing, and never another:
##
##   left button   hits whoever he points at with the way he goes. From the third
##                 hit on he reaches men who stand far off. Pressed once, on the
##                 beat, the next hit counts double
##   R             a heavy blow. Certain strings of the two keys are moves that a
##                 master teaches: game/story/moves.json
##   Q             a cut with the knife, quick and deadly, in the middle of anything.
##                 The knife is out for the cut only
##   Space         defends. While blows are on their way it turns all of them; the
##                 later, the better. Otherwise a step aside; towards a man, past him.
##                 A red blow cannot be turned, only stepped out of
##   right button  the hands go up. Each blow taken so wears his own balance down
##   E             finishes one who has lost his balance, or, with the bar full, anybody
##   F             takes hold: see grab.gd. A blow is loud and wears him down,
##                 a hold is quiet and one move ends it
##
## A hit in the empty air, a hit taken, or a pause ends the string of hits.
##
## Friends are never picked, whatever is pressed.

## act, seconds until it lands, seconds until the next, harm, metres it reaches
const Streak := preload("res://game/player/streak.gd")
const FISTS := [["jab", 0.15, 0.28, 22.0, 1.50], ["cross", 0.20, 0.36, 32.0, 1.50], ["kick", 0.28, 0.52, 30.0, 1.70], ["hook", 0.25, 0.50, 45.0, 1.45]]
const KNIFE := [["slash", 0.24, 0.38, 52.0, 1.55], ["stab", 0.20, 0.40, 70.0, 1.60]]
## Out of the belt and back.
const CUT := [["slash", 0.21, 0.36, 42.0, 1.55], ["stab", 0.19, 0.38, 46.0, 1.60]]
const SWORD := [["cut", 0.33, 0.56, 75.0, 1.95, 1.65], ["cut", 0.33, 0.56, 75.0, 1.95, 1.65], ["thrust", 0.40, 0.62, 95.0, 2.0, 1.75]]
const SPEAR := [["thrust", 0.38, 0.62, 70.0, 2.7, 1.8]]
## Nobody stands closer than this to the man he fights, metres.
const ROOM := 1.05
## How far he steps in for a blow, and how far off a man still counts.
const LUNGE := 2.6
## Metres a second that he goes in with, at most.
const RUSH := 11.0
const LOCK := 9.0
## Seconds of a step aside, the part of it in which he cannot be hit, its speed and its breath.
const DODGE := 0.42
const SAFE := 0.34
const DASH := 5.6
const WIND := 0.08
## The heavy blow that he brings with him, on its own key.
const HEAVY := ["kick", 0.30, 0.58, 36.0, 1.75]
## What the moves of game/story/moves.json do: [motion, seconds until it lands,
## until the next, harm, reach]. `sends` metres a second, `stuns` seconds,
## `round` all who stand within so many metres and not only one.
const TAUGHT := {
	"elbow": [["elbow", 0.20, 0.44, 48.0, 1.45], {"stuns": 1.2}],
	"sweep_low": [["sweep_low", 0.42, 0.78, 26.0, 1.70], {"stuns": 2.2, "round": 2.0}],
	"palm": [["palm", 0.25, 0.54, 66.0, 1.60], {"sends": 7.5, "stuns": 1.8}],
	"shoulder": [["shoulder", 0.22, 0.52, 52.0, 1.60], {"sends": 6.0, "stuns": 2.0}],
	# He is swung round the hip and lands behind the thrower, on whoever stands there.
	"hip_throw": [["hip_throw", 0.34, 0.80, 58.0, 1.50], {"stuns": 3.0, "sends": 6.5, "aside": true}],
	# Both blades once round. With a sword in the hand, and a second one carried.
	"twin": [["twin", 0.34, 0.86, 92.0, 2.05], {"stuns": 1.4, "round": 2.4}],
	"spin": [["spin", 0.38, 0.80, 92.0, 1.80], {"sends": 5.0, "stuns": 1.6, "round": 1.9}]}
## Seconds after which a string of blows begins again.
const STRING := 0.9
## Hits after which E finishes anybody, once.
const FULL := 8
## Seconds without a hit after which the string is over.
const COOLS := 3.0
## From so many hits on he goes to whom he points at, so many metres, so fast.
const FREE := 3
const LEAP := 6.0
const SWIFT := 16.0
## Seconds after a blow is over in which the next one is on the beat.
const BEAT := 0.24
## A blow turned so late breaks the balance of him who struck it.
const PERFECT := 0.30
## What finishing somebody gives back.
const GIVES := 12.0
## What each blow does to him who gets it: where it lands, how hard, which limb
## it comes from, seconds that the world stands still.
const FEEL := {
	"jab": ["head", 0.75, "L Hand", 0.055], "cross": ["head", 1.1, "R Hand", 0.075], "kick": ["body", 1.5, "R Foot", 0.105], "hook": ["side", 1.7, "L Hand", 0.12],
	"palm": ["body", 2.1, "R Hand", 0.13], "elbow": ["head", 1.7, "R Hand", 0.11], "spin": ["side", 2.3, "R Foot", 0.15], "sweep_low": ["body", 1.2, "R Foot", 0.09], "shoulder": ["body", 2.0, "L Hand", 0.12],
	"hip_throw": ["body", 1.9, "R Hand", 0.13], "twin": ["side", 1.9, "R Hand", 0.12],
	"slash": ["side", 1.0, "R Hand", 0.08], "stab": ["body", 1.3, "R Hand", 0.10], "cut": ["side", 1.4, "R Hand", 0.10], "thrust": ["body", 1.5, "R Hand", 0.11]}

var game: Node3D
## Who the eyes are kept on, and whether the hands are up before him.
var foe: Node3D
var locked := false
var _wait := 0.0
var _next := false
var _at := 0
var _since := 9.0
var _blow: Array = []
## On his way round somebody, and nothing holds him off meanwhile.
var _round := 0.0
## How long the blow has gone after somebody who stepped back.
var _after := 0.0
var _lands := 0.0
var _whom: Node3D
var _safe := 0.0
var _step := Vector3.ZERO
var _step_left := 0.0
## Hits without one taken, and how far the bar for E has come.
var flow := 0
var charge := 0
## How far his own balance is worn down, 0 to 1.
var strain := 0.0
## For the beat: seconds since he could strike again, and how often it was pressed since.
var _idle := 9.0
var _presses := 0
var _crit := false
var _ending := false
var _ends := 0
var flow_at := -9.0
var _streak: MeshInstance3D
var _swung := 9.0
var _limb := "R Hand"
## The keys of this string so far, "L" and "H", and what the last blow does besides.
var _keys := ""
var _does := {}
var _next_heavy := "L"
## Seconds that the knife is still seen in the hand of somebody who carries none.
var _shown := 0.0
## And that the second sword is in the other.
var _both := 0.0
## Seconds since he ran, counted down: out of a run some moves are others.
var _ran := 0.0
## The move he is practising with the master: {id, left}, or empty.
var drill := {}
var moves: Array = []
## For the screen: how long ago something was hit, and the last one hit.
var hit_at := -9.0
## Whom he faces without having to be told, while there is one.
var before: Node3D
var _look := 0.0
var last: Node3D


func setup(of: Node3D) -> void:
	game = of


func _ready() -> void:
	moves = preload("res://game/story.gd").read("moves")
	_streak = Streak.new()
	add_child(_streak)


## Pushed back by one who would not be held.
func shoved(way: Vector3) -> void:
	_blow = []
	_next = false
	_wait = 0.75
	_step = way
	_step_left = DODGE * 0.8
	_safe = 0.0
	flow = 0


## He was hit: whatever was running is over.
func broken() -> void:
	flow = 0
	charge = maxi(0, charge - 3)
	_at = 0


func full() -> bool:
	return charge >= FULL


func _scored(much: int) -> void:
	flow += much
	charge = mini(FULL, charge + much)
	flow_at = game.state.elapsed


## Is there anybody to fight here at all?
## Anything may be handed in, also somebody who has left the world.
static func hostile(who: Variant) -> bool:
	return is_instance_valid(who) and who.up() and who.visible and (who.is_in_group("watch") or who.has_meta("runs"))


## One of the watch who is after him. A thief can be hit, but hunts nobody.
static func after(who: Variant) -> bool:
	return hostile(who) and who.is_in_group("watch") and who.mind == who.Mind.HUNT


## In a fight: somebody near is after him, or he has just hit somebody.
## Is somebody after him close by? Then the hands are for fighting, and nobody
## picks up a body instead.
func hot() -> bool:
	return on() or game.around(game.player.global_position, 12.0).any(func(g: Node3D) -> bool: return after(g))


func on() -> bool:
	if locked and hostile(foe): return true
	if game.state.elapsed - hit_at < 4.0 and hostile(last) and last.global_position.distance_to(game.player.global_position) < 6.0: return true
	for g: Node3D in game.around(game.player.global_position, 5.0):
		if after(g) and not g.ranged: return true
	return false


func safe() -> bool:
	return _safe > 0.0


func blocking() -> bool:
	return locked and p_free() and _blow.is_empty() and _step_left <= 0.0 and game.player.stamina > 0.03 and not game.player.armed


func p_free() -> bool:
	return game.player.wields != "crossbow"


func busy() -> bool:
	return not _blow.is_empty() or _step_left > 0.0


## The hands are free for it.
func able() -> bool:
	var p: Node3D = game.player
	return not p.gone and p.doing == "" and not p.carrying and not p.holding and not p.laden() and p.is_on_floor() and not p.scoped


# -------------------------------------------------------------------- whom

## The man he means: the one he is locked on, or the nearest along his look or
## the way he goes.
func pick(reach := 3.4) -> Node3D:
	if locked and hostile(foe) and foe.global_position.distance_to(game.player.global_position) < reach + 1.0: return foe
	var p: Node3D = game.player
	if p.wish.length() > 0.3:
		var meant := _along(Basis(Vector3.UP, p.yaw) * Vector3(p.wish.x, 0, p.wish.y).normalized(), reach, 0.95, 0.35, 2.6)
		if meant: return meant
	return _along(p.forward(), reach, 1.9, 1.0, 1.1)


## The best of those within an angle of a way: how much metres count, and how much radians.
func _along(way: Vector3, reach: float, wide: float, metres: float, radians: float) -> Node3D:
	var p: Node3D = game.player
	var best: Node3D
	var least := INF
	for g: Node3D in game.around(p.global_position, reach):
		if not hostile(g) or absf(g.global_position.y - p.global_position.y) > 1.3: continue
		var to: Vector3 = g.global_position - p.global_position
		to.y = 0.0
		var off := maxf(way.angle_to(to), 0.0)
		if off > wide and (wide < 1.0 or to.length() > 1.4): continue
		if not game.clear(p.chest(), g.global_position + Vector3(0, 1.2, 0)) or not _ground_to(g.global_position): continue
		var score := to.length() * metres + off * radians
		if score < least:
			least = score
			best = g
	return best


## Is there something to run on all the way?
func _ground_to(at: Vector3) -> bool:
	var from: Vector3 = game.player.global_position
	if from.distance_to(at) < 2.4: return true
	for k: float in [0.33, 0.66]:
		var on := from.lerp(at, k)
		if game.ray(on + Vector3(0, 0.9, 0), on - Vector3(0, 1.1, 0), 1).is_empty(): return false
	return true


func lock(on_: bool) -> void:
	locked = false
	if not on_: return
	var near := pick(LOCK)
	if near == null: return
	foe = near
	locked = true
	game.player.crouch(false)


# ------------------------------------------------------------------- blows

## A light blow, or with `heavy` the other key. Certain strings of the two are
## moves of their own, once the master has taught them.
func strike(heavy := false) -> void:
	_press("H" if heavy else "L")


func slash() -> void:
	_press("K")


func _press(key: String) -> void:
	if not able(): return
	_presses += 1
	if not _blow.is_empty() or _wait > 0.0:
		# Pressed a little early: it follows by itself, but it is not on the beat.
		_next = true
		_next_heavy = key
		return
	_go(key, flow >= 2 and _presses == 1 and _idle < BEAT)


func _go(key: String, beat: bool) -> void:
	if not able(): return
	_crit = beat
	_presses = 0
	if _since > STRING:
		_at = 0
		_keys = ""
	_keys += key
	_does = {}
	var one := _taught()
	if not one.is_empty():
		_does = TAUGHT[one.move][1]
		game.player.person.second(one.move == "twin")
		if one.move == "twin": _shown = 0.0
		_both = 0.95 if one.move == "twin" else 0.0
		_swing(TAUGHT[one.move][0])
		_keys = ""
		_at = 0
		game.ui.hud.tell(one.name, false)
		_practised(one.id)
		return
	if key == "K":
		if game.player.wields != "knife":
			game.player.person.knife(true)
			_shown = 0.62
		_swing(CUT[_at % 2])
		_at += 1
		return
	if key == "H":
		_swing(HEAVY)
		_at = 0
		return
	var set_: Array = {"knife": KNIFE, "sword": SWORD, "spear": SPEAR}.get(game.player.wields, FISTS)
	_swing(set_[_at % set_.size()])
	_at += 1


func knows(id: String) -> bool:
	return game.state.know("move." + id) or drill.get("id", "") == id


## The longest move that the keys so far end in.
func _taught() -> Dictionary:
	var best := {}
	for m: Dictionary in moves:
		if not knows(m.id) or not _keys.ends_with(m.keys): continue
		# Some are done with a blade in the hand, and only then.
		if m.get("with", "") != "" and (game.player.wields != m.with or int(game.state.bag.get(m.with, 0)) < int(m.get("many", 1))): continue
		if m.get("run", false) != (game.player.running or _ran > 0.0): continue
		if best.is_empty() or m.keys.length() > best.keys.length() or m.keys.length() == best.keys.length() and m.has("with"): best = m
	return best


## The master shows him one. It is paid for, and his own once he has done it
## three times. Walked away from, it is not learnt, and the money is back.
func practise(id: String) -> void:
	for m: Dictionary in moves: if m.id == id:
		game.state.give("coin", -int(m.coin))
		drill = {"id": id, "left": 3, "at": game.player.global_position, "coin": int(m.coin)}
		_keys = ""
		if game.player.armed or game.player.wields != m.get("with", ""): game.equip(m.get("with", ""))


## Before the master a move is shown until it sits.
func _practised(id: String) -> void:
	if drill.get("id", "") != id: return
	drill.left -= 1
	game.cues.play("choose")
	if drill.left > 0: return
	drill = {}
	game.state.facts["move." + id] = true
	for m: Dictionary in moves: if m.id == id:
		game.guide.card("done", "Learned: " + m.name, m.line)
		game.note("%s: %s. All your moves are listed in the inventory." % [m.name, m.line])
	game.cues.play("learnt")


## The last blow for one who reels, from the front: with the blade, or a hook.
func finish(who: Node3D, sharp: bool) -> void:
	if not able() or not _blow.is_empty(): return
	# One whom a mission ends with is not done with at the first time: he pulls himself together.
	_ending = not (float(who.tough) > 0.0 and not who.rallied)
	who.grit = 1.0 if _ending else minf(who.grit, who.tough * 0.5 + 4.0)
	who.staggered = maxf(who.staggered, 0.6)
	_swing(KNIFE[1] if sharp and game.player.knife else (SWORD[2] if game.player.wields == "sword" else (SPEAR[0] if sharp else [FISTS[3], TAUGHT.palm[0], TAUGHT.elbow[0]][_ends % 3])), who)
	_ends += 1
	_safe = _lands + 0.35


## Whom E would finish now: one who has lost his balance, or with the bar full
## anybody he points at.
func open() -> Node3D:
	var p: Node3D = game.player
	if not able() or p.armed or not _blow.is_empty(): return null
	var best: Node3D
	var least := 3.2
	for g: Node3D in game.around(p.global_position, 3.2):
		if not hostile(g) or g.get("grit") == null or g.staggered <= 0.0 or absf(g.global_position.y - p.global_position.y) > 1.3: continue
		if g.global_position.distance_to(p.global_position) < least and game.clear(p.chest(), g.global_position + Vector3(0, 1.2, 0)):
			least = g.global_position.distance_to(p.global_position)
			best = g
	if best or not full() or not on(): return best
	var aimed := pick(LEAP)
	return aimed if aimed and aimed.get("grit") != null else null


## E. True if there was somebody.
func end_it() -> bool:
	var who := open()
	if who == null: return false
	if who.staggered <= 0.0: charge = 0
	finish(who, game.blade())
	return true


func _swing(blow: Array, at_whom: Node3D = null) -> void:
	var p: Node3D = game.player
	_blow = blow
	_lands = blow[1]
	_wait = blow[2]
	_since = 0.0
	_idle = 0.0
	_after = 0.0
	_whom = at_whom if at_whom else pick(blow[4] + (LEAP if flow >= FREE else LUNGE))
	p.crouch(false)
	if p.hidden: p.stop_doing()
	p.stamina = maxf(0.0, p.stamina - 0.012 / game.training.wind())
	# From farther off he needs longer to get there, and the blow waits for it.
	var quick: float = blow[5] if blow.size() > 5 else 1.0
	if _whom:
		var gap: float = _whom.global_position.distance_to(p.global_position) - maxf(ROOM, float(blow[4]) - 0.35)
		var late := maxf(0.0, gap / _speed() - _lands * 0.8)
		quick *= _lands / (_lands + late)
		_lands += late
		_wait += late
	p.person.act(blow[0], quick)
	_swung = 0.0
	game.cues.play("swing", p.global_position)
	game.watch.noise(p.global_position, 5.0, "struggle")


func _speed() -> float:
	return SWIFT if flow >= FREE or _ending else RUSH


## Into the empty air, with somebody there who could have been hit.
func _missed() -> void:
	_ending = false
	if on(): flow = 0


func _land() -> void:
	var p: Node3D = game.player
	var blow := _blow
	if not hostile(_whom): _whom = pick(blow[4] + 0.4)
	if _whom == null:
		_missed()
		return
	var to: Vector3 = _whom.global_position - p.global_position
	if Vector2(to.x, to.z).length() > float(blow[4]) + 0.35 or absf(to.y) > 1.2:
		_missed()
		return
	last = _whom
	hit_at = game.state.elapsed
	var way := (to * Vector3(1, 0, 1)).normalized()
	var feel: Array = FEEL[blow[0]]
	var sharp: bool = blow[0] in ["slash", "stab", "cut", "thrust", "twin"]
	var heavy: bool = blow[0] in ["kick", "hook"] or not _does.is_empty()
	var place: Vector3 = _whom.global_position + Vector3(0, {"head": 1.58, "side": 1.5, "body": 1.12}[feel[0]], 0) - way * 0.16
	_whom.struck_on = place
	var last_one := _ending
	_ending = false
	# Only a guard stands more than one.
	var how: String = _whom.struck_by_hand(float(blow[3]) * (1.5 if _crit else 1.0), heavy or last_one, sharp, way) if _whom.has_method("struck_by_hand") else "down"
	if how == "blocked":
		_whom.person.reel(way, 0.4, "body")
		game.cues.play("parry", _whom.eye())
		game.fx.spark(place, 0.25)
		game.view.jolt(0.14)
		game.stop_short(0.04)
		game.watch.noise(p.global_position, 9.0, "struggle", _whom)
		return
	_scored(2 if _crit else 1)
	var much: float = feel[1] * (1.25 if _crit else 1.0)
	if _crit:
		game.cues.play("choose")
		if _does.is_empty(): game.ui.hud.tell("Perfect", false)
	if how != "down" and _whom.has_method("unbalance"): _whom.unbalance(0.13 * much + (0.14 if heavy else 0.0))
	_whom.person.reel(way, much, feel[0])
	if how != "down": _besides(_whom, way)
	if _does.has("round"): _all_round(float(_does.round), float(blow[3]), way)
	game.fx.impact_at(place, way, much)
	if sharp: game.fx.blood(place, way, 1.0 if how != "down" else 1.6)
	# Three sounds, one over the other: skin, weight, and what is left of his breath.
	game.cues.play("knife" if sharp else "hit", _whom.eye())
	game.cues.play("impact_body", place, 14.0 if much < 1.0 else 7.0)
	if much > 1.2: game.cues.play("body_fall", place, 8.0)
	if how == "down":
		game.view.jolt(0.55)
		game.view.punch(1.0)
		game.stop_short(0.14)
		game.hold_breath(last_one or not _more(_whom))
		var push: Vector3 = way * (3.4 if last_one else (2.5 if heavy else 1.4)) + Vector3(0, 0.55 if last_one else 0.25, 0)
		if sharp: game.killed(_whom, push, "knife")
		else: game.knocked(_whom, push)
		if last_one:
			p.stamina = 1.0
			strain = 0.0
			game.healing.add(GIVES)
		if foe == _whom and locked: lock(true)
	else:
		game.view.jolt(0.12 + 0.16 * much)
		game.view.punch(0.45 * much)
		game.stop_short(feel[3])
	game.watch.noise(p.global_position, 9.0, "struggle", _whom)


## What a taught move does to him who is still on his feet.
func _besides(whom: Node3D, way: Vector3) -> void:
	if whom.get("grit") == null: return
	if _does.has("stuns"):
		whom.staggered = maxf(whom.staggered, float(_does.stuns))
		whom.striking = -1.0
	if _does.has("sends"): whom._shove = way * float(_does.sends)
	if not _does.has("aside"): return
	# Past the one who throws him, over the hip, and into his friends.
	var past := (-way).rotated(Vector3.UP, 0.7)
	whom._shove = past * float(_does.sends)
	for g: Node3D in game.around(whom.global_position + past * 1.8, 1.5):
		if g == whom or not hostile(g) or g.get("grit") == null or not g.up(): continue
		g.staggered = maxf(g.staggered, 1.8)
		g.striking = -1.0
		g.person.reel(past, 1.3, "body")
		g._shove = past * 3.0


## And to the others who stand about.
func _all_round(reach: float, harm: float, _way: Vector3) -> void:
	var p: Node3D = game.player
	for g: Node3D in game.around(p.global_position, reach + 0.4):
		if g == _whom or not hostile(g) or not g.has_method("struck_by_hand"): continue
		var out: Vector3 = ((g.global_position - p.global_position) * Vector3(1, 0, 1)).normalized()
		g.struck_on = g.global_position + Vector3(0, 1.1, 0)
		var how: String = g.struck_by_hand(harm * 0.7, true, false, out)
		g.person.reel(out, 1.4, "side")
		_scored(1)
		if how == "down": game.knocked(g, out * 2.2 + Vector3(0, 0.3, 0))
		else: _besides(g, out)


## Is there anybody else to fight here?
func _more(but: Node3D) -> bool:
	return game.around(game.player.global_position, 9.0).any(func(g: Node3D) -> bool: return g != but and after(g))


# --------------------------------------------------------------- step aside

## Whether Space means to defend himself here rather than a jump.
func dodge() -> bool:
	var p: Node3D = game.player
	if not able() or p.armed or not (locked or _threat()): return false
	var come := _coming()
	if not come.is_empty():
		_counter(come)
		return true
	if _step_left > 0.0 or p.stamina < WIND: return true
	var way := Vector3(p.wish.x, 0, p.wish.y)
	var out := Basis(Vector3.UP, p.yaw) * (way.normalized() if way.length() > 0.3 else Vector3(0, 0, 1))
	_safe = SAFE
	_blow = []
	_ending = false
	_next = false
	p.stamina -= WIND / game.training.wind()
	p.crouch(false)
	p.person.act("dodge")
	game.cues.play("cloth", p.global_position)
	# Out of a red one, just in time: that costs him who struck it.
	for g: Node3D in game.around(p.global_position, 3.2):
		if hostile(g) and g.get("red") == true and g.striking >= 0.0 and g.striking < 0.5:
			_scored(1)
			strain = maxf(0.0, strain - 0.25)
			g.unbalance(0.45)
			game.ui.hud.tell("Dodged", false)
	var by := _along(out, 2.3, 0.6, 1.0, 1.0) if way.length() > 0.3 else null
	if by:
		_past(by, out)
		return true
	_step = out
	_step_left = DODGE
	return true


## Those whose blow can be turned at this moment, the nearest first.
func _coming() -> Array:
	var p: Node3D = game.player
	var out: Array = game.around(p.global_position, 3.0).filter(func(g: Node3D) -> bool: return hostile(g) and g.get("striking") != null and not g.ranged and not g.red and g.striking >= 0.0 and g.striking <= g.PARRY)
	out.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(p.global_position) < b.global_position.distance_squared_to(p.global_position))
	return out.slice(0, 3)


## All of them with one press. He turns to the first and answers him.
func _counter(all: Array) -> void:
	var p: Node3D = game.player
	var best := false
	for g: Node3D in all:
		var perfect: bool = g.striking <= PERFECT
		best = best or perfect
		var way: Vector3 = ((g.global_position - p.global_position) * Vector3(1, 0, 1)).normalized()
		g.struck_on = g.global_position + Vector3(0, 1.4, 0)
		g.countered(perfect, way)
		g.person.reel(way, 1.8 if perfect else 1.3, "head")
		game.fx.spark(g.eye() + g.forward() * 0.6, 0.5)
		game.fx.impact_at(g.struck_on, way, 1.4)
		_scored(1)
	var first: Node3D = all[0]
	var to: Vector3 = first.global_position - p.global_position
	p.facing = atan2(-to.x, -to.z)
	last = first
	hit_at = game.state.elapsed
	_safe = 0.55
	_blow = []
	_next = false
	_ending = false
	_wait = 0.2
	_since = 0.0
	strain = maxf(0.0, strain - 0.3)
	p.crouch(false)
	p.person.act("elbow" if _ends % 2 == 0 else "cross", 1.25)
	_ends += 1
	game.cues.play("parry", first.eye())
	game.cues.play("hit", first.eye())
	game.view.jolt(0.4)
	game.view.punch(0.8)
	game.stop_short(0.11 if best else 0.08)
	game.watch.noise(p.global_position, 9.0, "struggle", first)
	game.ui.hud.tell(["", "Perfect counter" if best else "Counter", "Double counter", "Triple counter"][all.size()], false)
	for g: Node3D in all: if g.grit <= 0.0: game.knocked(g, (g.global_position - p.global_position).normalized() * 2.0 + Vector3(0, 0.3, 0))


## Close by somebody and round to his back, where he can be taken hold of.
func _past(who: Node3D, way: Vector3) -> void:
	var p: Node3D = game.player
	var flat := (way * Vector3(1, 0, 1)).normalized()
	var to: Vector3 = who.global_position + flat * 1.05
	if not game.clear(p.chest(), to + Vector3(0, 1.0, 0)) or game.ray(to + Vector3(0, 0.9, 0), to - Vector3(0, 0.9, 0), 1).is_empty():
		_step = flat.cross(Vector3.UP)
		_step_left = DODGE
		return
	# Round him and not through him.
	var side: Vector3 = who.global_position + flat.cross(Vector3.UP) * 0.8
	p.slide_to(side, 0.14)
	game.get_tree().create_timer(0.15).timeout.connect(func() -> void:
		if not is_instance_valid(who) or p.gone or p.doing != "": return
		p.slide_to(to, 0.14)
		p.facing = atan2(-(who.global_position - to).x, -(who.global_position - to).z))
	who.lose_sight(0.9)
	_round = 0.5


func _threat() -> bool:
	for g: Node3D in game.around(game.player.global_position, 4.0):
		if after(g) and not g.ranged: return true
	return false


# -------------------------------------------------------------------- frame

## Before the player moves. What it leaves in `push` he goes by.
func tick(dt: float) -> void:
	var p: Node3D = game.player
	_since += dt
	_swung += dt
	_ran = 0.35 if p.running else maxf(0.0, _ran - dt)
	if not drill.is_empty() and p.global_position.distance_to(drill.at) > 25.0:
		game.state.give("coin", drill.coin)
		drill = {}
		game.note("You left before the lesson was over.")
	if _shown > 0.0:
		_shown -= dt
		if _shown <= 0.0 and p.wields != "knife": p.person.knife(false)
	if _both > 0.0:
		_both -= dt
		if _both <= 0.0: p.person.second(false)
	if _blow.is_empty() and _wait <= 0.0: _idle += dt
	if game.state.elapsed - flow_at > COOLS: flow = 0
	if game.state.elapsed - flow_at > 12.0 and not on(): charge = 0
	if not blocking(): strain = maxf(0.0, strain - 0.14 * dt * game.training.wind())
	_smear(dt)
	if not is_instance_valid(foe): foe = null
	_look -= dt
	if _look <= 0.0 or not hostile(before):
		_look = 0.15
		before = foe if locked else (pick(4.5) if on() and not p.armed and not p.running and not p.drawn else null)
	if hostile(before) and p.doing == "" and not p.running:
		var way: Vector3 = before.global_position - p.global_position
		p.facing = atan2(-way.x, -way.z)
	if not is_instance_valid(last): last = null
	if not is_instance_valid(_whom): _whom = null
	_wait = maxf(0.0, _wait - dt)
	_safe = maxf(0.0, _safe - dt)
	_step_left = maxf(0.0, _step_left - dt)
	p.push = Vector3.ZERO
	if locked and (not hostile(foe) or foe.global_position.distance_to(p.global_position) > LOCK + 3.0 or p.armed or not p.doing in ["", "take"]): lock(p.doing == "" and not p.armed)
	if locked and not game.settings.of("fight_view"):
		var to: Vector3 = foe.eye() - Vector3(0, 0.35, 0) - p.eye()
		p.yaw = lerp_angle(p.yaw, atan2(-to.x, -to.z), 1.0 - exp(-9.0 * dt))
		p.pitch = lerpf(p.pitch, clampf(atan2(to.y + 0.35, Vector2(to.x, to.z).length() + 2.5) - 0.06, -0.35, 0.35), 1.0 - exp(-6.0 * dt))
	if p.wields in ["sword", "spear", "crossbow"] and p.doing == "" and not p.drawn: p.person.pose("ready" if on() else "idle")
	if p.laden():
		p.person.raise("box")
		p.person.look_at_point(null)
		return
	p.person.raise("" if p.wields in ["sword", "spear", "crossbow"] or p.armed or p.carrying or p.holding or p.doing != "" else ("block" if blocking() else ("fists" if on() else "")))
	p.person.look_at_point(foe.eye() if locked else null)
	if _step_left > 0.0:
		p.push = _step * DASH * smoothstep(0.0, 0.25, _step_left)
		return
	if not _blow.is_empty():
		_lands -= dt
		# He steps back meanwhile: the blow goes after him for a moment, and not into the air.
		if _lands <= 0.0 and _after < 0.35 and hostile(_whom):
			var off: Vector3 = _whom.global_position - p.global_position
			if absf(off.y) < 1.2 and Vector2(off.x, off.z).length() > float(_blow[4]) + 0.3 and Vector2(off.x, off.z).length() < float(_blow[4]) + 2.6:
				_after += 0.06
				_lands = 0.06
				_wait += 0.06
		if hostile(_whom):
			# In, until the arm reaches, facing him.
			var to: Vector3 = _whom.global_position - p.global_position
			to.y = 0.0
			p.facing = atan2(-to.x, -to.z)
			var gap := to.length() - maxf(ROOM, float(_blow[4]) - 0.35)
			if gap > 0.05 and _lands > 0.0: p.push = to.normalized() * minf(gap / maxf(_lands, 0.04), _speed())
			elif to.length() < ROOM: p.push = -to.normalized() * 2.2
		if _lands <= 0.0:
			_land()
			_blow = []
			# He stops where he hit, and does not run on into him.
			p.velocity *= Vector3(0.1, 1.0, 0.1)
	elif _next and _wait <= 0.0:
		_next = false
		_go(_next_heavy, false)
	elif _round > 0.0: _round -= dt
	elif hostile(before) and p.doing == "" and not p.armed:
		var off: Vector3 = p.global_position - before.global_position
		off.y = 0.0
		# Whoever walks at him comes to stand before him, and not inside him.
		var goes := Basis(Vector3.UP, p.yaw) * Vector3(p.wish.x, 0, p.wish.y)
		if goes.length() >= 0.2 and goes.dot(-off) <= 0.0: return
		if off.length() < ROOM - 0.1 and off.length() > 0.05: p.push = off.normalized() * 1.6


func _smear(dt: float) -> void:
	if DisplayServer.get_name() == "headless": return
	var p: Node3D = game.player
	if not _blow.is_empty() and _lands < 0.11 or _swung < 0.42 and _blow.is_empty() and _since < 0.40 and _swung > 0.0 and _streak._edge.size() > 0:
		var limb: String = FEEL[_blow[0]][2] if not _blow.is_empty() else _limb
		_limb = limb
		var hand: Vector3 = p.person.limb(limb)
		var from: Vector3 = p.chest() if limb != "R Foot" else p.global_position + Vector3(0, 0.9, 0)
		var along := (hand - from).normalized()
		var long: float = 0.24 if _shown > 0.0 else {"knife": 0.24, "sword": 0.85, "spear": 0.9}.get(p.wields, 0.07)
		_streak.add(hand - along * 0.07, hand + along * long)
	_streak.tick(dt, Color(0.9, 0.95, 1.0, 0.55) if p.wields != "" else Color(1.0, 0.96, 0.88, 0.34))


## A blow at the player. How much of it gets through, 0 to 1.
func takes(from: Vector3, red := false) -> float:
	if _safe > 0.0:
		game.cues.play("swing", from)
		return 0.0
	if red or not blocking(): return 1.0
	var p: Node3D = game.player
	var to := from - p.global_position
	to.y = 0.0
	if to.normalized().dot(-p.person.global_basis.z) < 0.2: return 1.0
	game.cues.play("parry", p.eye())
	game.fx.spark(p.eye() + p.forward() * 0.4 - Vector3(0, 0.2, 0), 0.3)
	# Holding the hands up is not for ever.
	strain += 0.34 / game.training.wind()
	if strain < 1.0: return 0.2
	strain = 0.0
	_wait = 1.2
	_next = false
	lock(false)
	p.person.act("hit")
	game.ui.hud.tell("Your guard is broken")
	return 0.7
