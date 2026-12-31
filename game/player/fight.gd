extends Node
## Hand to hand. Aim with movement, even during recovery or while guarding.
## One key, one thing, and never another:
##
##   left button   hits whoever he points at with the way he goes. From the third
##                 hit on he reaches men who stand far off. Pressed once, on the
##                 beat, the next hit counts double
##   R             a heavy blow. Certain strings of the two keys are moves that a
##                 master teaches: game/story/moves.json
##   Q             a cut with the knife, quick and deadly, in the middle of anything.
##                 The knife is out for the cut only
##   Space         step aside in combat. Slip a red attack to earn a reply.
##   C             press to counter, hold to guard. Red attacks cannot be blocked.
##   E             finishes one who has lost his balance, or, with the bar full, anybody
##   F             grab from rest, trap an arm mid-string, throw from the trap
##
## A hit in the empty air, a hit taken, or a pause ends the string of hits.
##
## A civilian joins only after a deliberate challenge or a street provocation.

## act, seconds until it lands, seconds until the next, harm, metres it reaches
const Book := preload("res://people/v25/repertoire.gd")
const Motion := preload("res://people/fight.gd")
const Flight := preload("res://game/people/knockback.gd")
const WeaponCatch := preload("res://game/player/weapon_catch.gd")
const Sweep := preload("res://people/v25/sweep.gd")
const Story := preload("res://game/story.gd")
const Controls := preload("res://game/controls.gd")
const LONG_WIELDS := {"sword": true, "spear": true, "crossbow": true}
const LOW_ARRIVE := {"kick": true, "spin": true, "sweep_low": true, "catch_knee": true, "knee": true}
const KNIFE_FORMS := {"slash": true, "stab": true, "return_cut": true, "off_cut": true, "off_stab": true}
const SMEAR_LEN := {"knife": 0.24, "sword": 0.85, "spear": 0.9}
const NO_SMEAR_FORMS := {"reap": true, "leg_turn": true, "lift_palm": true}
var snatch := WeaponCatch.new()
const GRIP_WINDOW := 1.0
const THROW_SPEED := 5.17
const Streak := preload("res://game/player/streak.gd")
# Origin spacing at extension, measured from the rig with room for the
# knuckles/sole and the target's body. Separate from acquisition range.
const SPACING := {
	"clinch": 0.78, "knee": 0.75, "hip_throw": 0.71,
	"turn_left": 1.04, "turn_right": 1.04,
	"catch_knee": 0.73, "wrist_palm": 0.93,
	"jab": 0.96, "cross": 1.0, "kick": 1.13, "hook": 0.90,
	"drive": 1.16, "flying": 1.21, "parry": 1.06, "rib": 0.97, "rising": 0.89, "smash": 1.07,
	"palm": 0.98, "elbow": 0.84, "shoulder": 0.86, "spin": 1.16, "sweep_low": 1.02,
}
const CLINCH := ["clinch", 0.19, 0.34, 12.0, 1.45]
const KNEE_STRIKE := ["knee", 0.22, 0.42, 40.0, 1.40]
const PARRY := ["parry", 0.18, 0.31, 26.0, 1.55]
const KNEE := ["catch_knee", 0.22, 0.39, 26.0, 1.50]
const PALM := ["wrist_palm", 0.23, 0.38, 26.0, 1.50]
const RISING := ["rising", 0.22, 0.39, 34.0, 1.46]
const SMASH := ["smash", 0.32, 0.56, 42.0, 1.52]
const FISTS := [["jab", 0.15, 0.28, 22.0, 1.50], ["cross", 0.20, 0.36, 32.0, 1.50], ["kick", 0.28, 0.52, 30.0, 1.70], ["hook", 0.25, 0.42, 39.0, 1.45],
	["rib", 0.18, 0.31, 26.0, 1.48], RISING]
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
## A single early press can still be on time. Repeated presses never earn it.
const EARLY := 0.10
## Leave room for a jab at the opposite shoulder during a wind-up.
const DEFENCE_REACH := 3.2
## A timed evasion opens the attacker to a follow-up, even after stepping away.
const EVADE_WINDOW := 0.34
const REPLY := 0.95
## A blow turned so late breaks the balance of him who struck it.
const PERFECT := 0.30
## What finishing somebody gives back.
const GIVES := 12.0
## What each blow does to him who gets it: where it lands, how hard, which limb
## it comes from, and the length of the visible follow-through.
const FEEL := {
	"clinch": ["body", 0.82, "L Hand", 0.065], "knee": ["body", 1.74, "R Calf", 0.105],
	"turn_left": ["side", 1.32, "R Hand", 0.085], "turn_right": ["side", 1.32, "L Hand", 0.085],
	"catch_knee": ["body", 1.77, "R Calf", 0.09], "wrist_palm": ["head", 1.61, "R Hand", 0.085],
	"drive": ["head", 1.33, "R Hand", 0.062], "flying": ["body", 1.65, "L Foot", 0.082],
	"rising": ["head", 1.48, "R Hand", 0.074], "rib": ["body", 1.0, "L Hand", 0.048],
	"parry": ["head", 1.40, "R Hand", 0.062], "smash": ["side", 1.82, "R Hand", 0.09],
	"jab": ["head", 0.75, "L Hand", 0.055], "cross": ["head", 1.1, "R Hand", 0.075], "kick": ["body", 1.5, "R Foot", 0.105], "hook": ["side", 1.7, "L Hand", 0.12],
	"palm": ["body", 2.1, "R Hand", 0.13], "elbow": ["head", 1.7, "R Forearm", 0.11], "spin": ["side", 2.3, "R Foot", 0.15], "sweep_low": ["body", 1.2, "R Foot", 0.09], "shoulder": ["body", 2.0, "L UpperArm", 0.12],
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
var _duration := 0.0
var _turn_from := 0.0
var _turn_arc := 0.0
var _entry_rate := 0.0
var _entry_velocity := Vector3.ZERO
# A buffered switch starts during recoil. Keep the old victim until
# impact and carry the actual turn rate into the next wind-up.
var _pivot: Node3D
var _pivot_from := 0.0
var _pivot_arc := 0.0
var _pivot_age := 0.0
var _pivot_rate := 0.0
var _pivot_span := 0.0
var _start := Vector3.ZERO
var _bend := Vector3.ZERO
var _spacing := ROOM
var _travel := 0.0
var _countering := false
var _heavy := false
var _whom: Node3D
var _safe := 0.0
var _step := Vector3.ZERO
var _step_left := 0.0
var _bolt_step := false
var _bolt_facing := 0.
var _past_from := Vector3.ZERO
var _past_by := Vector3.ZERO
var _past_to := Vector3.ZERO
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
var last_finish := ""
var flow_at := -9.0
var _streak: MeshInstance3D
var form := ""
var landed_form := ""
var _feel: Array = []
var _whistle := false
var _crossing := 0.0
var _falls: Array[Dictionary] = []
var _arc := Sweep.new()
var _swung := 9.0
var _plant_at := INF
var _landing := false
var _touchdown := .12
var _follow := 0.0
var _limb := "R Hand"
## The keys of this string so far, "L" and "H", and what the last blow does besides.
var _keys := ""
var _hip_target: Node3D
var _rise_next := false
var _does := {}
var _next_heavy := "L"
# One extra change of technique can be entered during a long recovery.
var _tail := ""
var _tail_direction := Vector3.ZERO
var _caught: Node3D
var _grip_left := 0.0
var _aim_held := false
var throw_preview := {}
var _ground_until := -1.0
var _next_direction := Vector3.ZERO
var _early := false
var _direction := Vector3.ZERO
## The one press the player can make now. The HUD and slowdown share it.
var cue: Node3D
var _evaded: Node3D
var _reply_left := 0.0
var _reply := false
var _finisher := false
## The armed endings: whether the guard was knocked aside yet, when the feet come
## down, and the way he runs out past a man he has cut.
var _opened := false
var _airborne := false
var _dust_at := INF
var _pass_age := -1.0
var _pass_from := Vector3.ZERO
var _pass_by := Vector3.ZERO
var _pass_to := Vector3.ZERO
var _pass_facing := 0.0
var _edge_was := Vector3.ZERO
var _spend := false
## Smoothed by the view so a flanking attacker widens the shot gradually.
var pressure := 0.0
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
	moves = Story.read("moves")
	_streak = Streak.new()
	# After every body, which run at the usual priority.
	process_priority = 20
	add_child(_streak)


## Pushed back by one who would not be held.
func shoved(way: Vector3) -> void:
	_cancel()
	_wait = 0.75
	_step = way
	_step_left = DODGE * 0.8
	_safe = 0.0
	flow = 0


## He was hit: whatever was running is over.
func broken() -> void:
	flow = 0
	charge = maxi(0, charge - 3)
	_cancel()


func _release_partner() -> void:
	if not is_instance_valid(_whom) or _blow.is_empty(): return
	if not _countering and not _does.has("aim") and not (game.player.person._flow and _blow[0]=="hip_throw"): return
	if _whom.person._act == Motion.RECEIVES[_blow[0]]: _whom.person.interrupt_strike()


func _drop_pivot() -> void:
	if _pivot_age > 0.0: game.player.person.lead_turn(0.0)
	_pivot = null
	_pivot_age = 0.0
	_pivot_rate = 0.0


func _cancel() -> void:
	_hip_target = null
	_rise_next = false
	snatch.clear()
	_arc.clear()
	if _shown>0. and game.player.person._flow and game.player.wields!="knife":
		game.player.person.knife(false)
		_shown=.0
	if _both > 0.0:
		game.player.person.second(false)
		_both = 0.0
	_release_partner()
	_drop_pivot()
	_landing = false
	if not _blow.is_empty(): game.player.person.interrupt_strike()
	_countering = false
	_follow = 0.0
	_bend = Vector3.ZERO
	_step_left = 0.0
	_bolt_step=false
	_round = 0.0
	_next = false
	_tail = ""
	_caught = null
	_grip_left = 0.0
	_aim_held = false
	throw_preview = {}
	_blow = []
	_ending = false
	_finisher = false
	_opened = false
	_airborne = false
	_dust_at = INF
	_pass_age = -1.0
	_spend = false
	_crit = false
	_reply = false
	_reply_left = 0.0
	_presses = 0
	_at = 0
	if drill.is_empty(): _keys = ""
	_does = {}
	_idle = 9.0


func on_beat() -> bool:
	return flow >= 2 and _blow.is_empty() and _wait <= EARLY and _idle < BEAT and _step_left <= 0.0


func reply_to() -> Node3D:
	return _evaded if _reply_left > 0.0 and hostile(_evaded) else null


func full() -> bool:
	return charge >= FULL


# Per-round figures. This controller is recreated by begin().
var longest := 0
var counters := 0
var slips := 0
var contacts := {}

func _scored(much: int) -> void:
	flow += much
	longest = maxi(longest, flow)
	charge = mini(FULL, charge + much)
	flow_at = game.state.elapsed


## Is there anybody to fight here at all?
## Anything may be handed in, also somebody who has left the world.
static func hostile(who: Variant) -> bool:
	return is_instance_valid(who) and who.up() and who.visible and (who.is_in_group("watch") or who.has_meta("runs") or who.is_in_group("brawlers"))


## An active attacker. A fleeing thief can be hit but hunts nobody.
static func after(who: Variant) -> bool:
	return hostile(who) and (who.is_in_group("brawlers") or who.is_in_group("watch") and who.mind == who.Mind.HUNT)


## In a fight: somebody near is after him, or he has just hit somebody.
## Is somebody after him close by? Then the hands are for fighting, and nobody
## picks up a body instead.
func hot() -> bool:
	if on(): return true
	for g: Node3D in game.around(game.player.global_position, 12.0):
		if after(g): return true
	return false


func on() -> bool:
	if locked and hostile(foe): return true
	var p_pos: Vector3 = game.player.global_position
	if game.state.elapsed - hit_at < 4.0 and hostile(last) and last.global_position.distance_squared_to(p_pos) < 36.0: return true
	for g: Node3D in game.around(p_pos, 5.0):
		if after(g) and not g.using_bow(): return true
	return false


func safe() -> bool:
	return _safe > 0.0


func blocking() -> bool:
	return locked and p_free() and _blow.is_empty() and _step_left <= 0.0 and game.player.stamina > 0.03 and not game.player.armed


func p_free() -> bool:
	return game.player.wields != "crossbow"


func striking() -> bool:
	return not _blow.is_empty()


## Previewing a turn never counts as an attack or grants invulnerability.
func pivoting() -> bool:
	return is_instance_valid(_pivot) and _pivot_age > 0.0


func next_foe() -> Node3D:
	return _pivot if hostile(_pivot) else null


## Only lead the camera while the body is about to leave the hip or
## is actually travelling. End the pan immediately on contact.
func throw_path() -> Vector3:
	if _does.has("aim") and striking() and hostile(_whom):
		var way: Vector3 = _does.aim
		if way == Vector3.ZERO:
			way = ((game.player.global_position - _whom.global_position) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, 0.7)
		return way * 1.6
	if hostile(last) and last.get("_flight") != null:
		return last._flight.way * minf(1.6, last._flight.speed * last._flight.speed / (2.0 * last._flight.DRAG))
	return Vector3.ZERO


func busy() -> bool:
	return not _blow.is_empty() or _step_left > 0.0


## The hands are free for it.
func able() -> bool:
	var p: Node3D = game.player
	return not p.gone and p.doing == "" and not p.carrying and not p.holding and not p.laden() and p.is_on_floor() and not p.scoped


# -------------------------------------------------------------------- whom

## Resolve movement into world space at the instant the button goes down.
func _intent() -> Vector3:
	var p: Node3D = game.player
	# A mouse press and a direction can arrive in the same input flush.
	var stick: Vector2 = p.wish if p.puppet else Input.get_vector("left", "right", "forward", "back")
	if stick.length() <= 0.3: return Vector3.ZERO
	return Basis(Vector3.UP, p.yaw) * Vector3(stick.x, 0, stick.y).normalized()


func _getting_up(g: Variant) -> bool:
	if not game.player.person._flow or not is_instance_valid(g) or not g.person._flow: return false
	var hold = g.person._flow.pair
	return hold != null and hold.grounded(g.person)


func _eligible(g: Variant) -> bool:
	if game.yard.live() and g != game.yard.partner: return false
	return hostile(g) and not _getting_up(g) and (not game.brawls.active_chain() or after(g))


func _reachable(g: Node3D) -> bool:
	var p: Node3D = game.player
	return absf(g.global_position.y - p.global_position.y) <= 1.3 and game.clear(p.chest(), g.global_position + Vector3.UP * 1.2) and _ground_to(g.global_position)


func pick(reach := 3.4) -> Node3D:
	return _target(reach, _intent())


func _target(reach: float, direction: Vector3, reply_reach := 0.0) -> Node3D:
	var p: Node3D = game.player
	var p_pos: Vector3 = p.global_position
	if direction != Vector3.ZERO:
		var meant := _along(direction, reach, 0.95, 0.35, 2.6)
		if meant: return meant
	var answer := reply_to()
	var answer_r: float = maxf(reach, reply_reach)
	if answer and p_pos.distance_squared_to(answer.global_position) <= answer_r * answer_r and _reachable(answer): return answer
	if locked and _eligible(foe) and foe.global_position.distance_squared_to(p_pos) <= reach * reach and _reachable(foe): return foe
	# Keep an unsteered follow-up on a living opponent. After a knockout
	# the next nearby attacker can be behind the player.
	var last_r: float = minf(reach, 2.8)
	if flow > 0 and _eligible(last) and last.global_position.distance_squared_to(p_pos) <= last_r * last_r and _reachable(last): return last
	var fwd: Vector3 = p.forward()
	var front := _along(fwd, reach, 1.9, 1.0, 1.1)
	if front or flow < FREE: return front
	return _along(fwd, minf(reach, 4.5), PI, 1.0, 0.3)


## The best of those within an angle of a way: how much metres count, and how much radians.
func _along(way: Vector3, reach: float, wide: float, metres: float, radians: float) -> Node3D:
	var p: Node3D = game.player
	var p_pos: Vector3 = p.global_position
	var best: Node3D
	var least := INF
	for g: Node3D in game.around(p_pos, reach):
		if not _eligible(g): continue
		var g_pos: Vector3 = g.global_position
		if absf(g_pos.y - p_pos.y) > 1.3: continue
		var to := Vector3(g_pos.x - p_pos.x, 0.0, g_pos.z - p_pos.z)
		var to_l2: float = to.x * to.x + to.z * to.z
		var off: float = maxf(way.angle_to(to), 0.0)
		if off > wide and (wide < 1.0 or to_l2 > 1.96): continue
		if not _reachable(g): continue
		var score: float = sqrt(to_l2) * metres + off * radians
		if score < least:
			least = score
			best = g
	return best


## Is there something to run on all the way?
func _ground_to(at: Vector3) -> bool:
	var from: Vector3 = game.player.global_position
	if from.distance_squared_to(at) < 5.76: return true
	var on1: Vector3 = from.lerp(at, 0.33)
	if game.ray(on1 + Vector3(0, 0.9, 0), on1 - Vector3(0, 1.1, 0), 1).is_empty(): return false
	var on2: Vector3 = from.lerp(at, 0.66)
	return not game.ray(on2 + Vector3(0, 0.9, 0), on2 - Vector3(0, 1.1, 0), 1).is_empty()


func lock(on_: bool) -> void:
	locked = false
	if not on_: return
	var near := pick(LOCK)
	if near == null: return
	foe = near
	locked = true
	game.player.crouch(false)


# ------------------------------------------------------------------- blows

## The person deliberately singled out gets the first blow.
func open_street(who: Node3D, heavy: bool) -> void:
	_cancel()
	_direction = Vector3.ZERO
	_keys = "H" if heavy else "L"
	_at = 0 if heavy else 1
	foe = who
	locked = true
	_swing(HEAVY if heavy else FISTS[0], who)


## A light blow, or with `heavy` the other key.
func strike(heavy := false) -> void:
	_press("H" if heavy else "L")


func slash() -> void:
	_press("K")


func chain_grab() -> bool:
	if game.player.armed or game.player.wields == "crossbow" or game.throwing.held or not able(): return false
	if not game.sparring and game.brawls.fighters.is_empty() and not (clinched() or busy() or _wait > 0.0 or (flow > 0 and _since <= STRING)): return false
	_press("G")
	return true


func clinched() -> bool:
	return _grip_left > 0.0 and hostile(_caught) and _caught == last and _caught.staggered > 0.0 and game.player.global_position.distance_squared_to(_caught.global_position) <= 1.65 * 1.65


func _track_grip(dt: float) -> void:
	if _grip_left <= 0.0: return
	_grip_left = maxf(0.0, _grip_left - dt)
	if not clinched() or game.player.wields != "" or game.player.armed or game.player.gone:
		_caught = null
		_grip_left = 0.0
		_aim_held = false
		throw_preview = {}
		return
	var way := _intent()
	if not Input.is_action_pressed("takedown"): _aim_held = false
	if way.is_zero_approx():
		way = ((game.player.global_position - _caught.global_position) * Vector3(1,0,1)).normalized().rotated(Vector3.UP, .7)
	throw_preview = Flight.preview(_caught, way, THROW_SPEED)


## Don't make the player hold for another fifth of a second after
## a long approach. If the arrow is up, a direction and release count.
func aiming_throw() -> bool:
	return _aim_held and clinched() and not _next


func release_to_throw() -> bool:
	return aiming_throw() and not _intent().is_zero_approx()


func release_grab() -> void:
	var toss := release_to_throw()
	_aim_held = false
	if toss: chain_grab()


func _press(key: String) -> void:
	if not able() or game.player.armed: return
	_presses += 1
	if busy() or _wait > 0.0:
		var direction := _intent()
		if _next and game.player.person._flow:
			# Keep the first buffered direction. A third press can change the
			# follow-up, but cannot overwrite a queued counter finish.
			if _next_heavy == "E": return
			if key != _next_heavy or key == "G" or _tail != "":
				if key != _next_heavy or _tail == "" or key == "G":
					_tail = key
					_tail_direction = direction
				_early = false
				return
		if _next and _next_heavy != "E" and (key != _next_heavy or key == "G"):
			_tail = key
			_tail_direction = direction
			_early = false
			return
		_tail = ""
		if not direction.is_equal_approx(_next_direction): _drop_pivot()
		_next = true
		_next_heavy = key
		_next_direction = direction
		_early = _presses == 1 and on_beat()
		return
	_direction = _intent()
	_go(key, _presses == 1 and on_beat())


func _go(key: String, beat: bool) -> void:
	_presses = 0
	if not able() or game.player.armed:
		_drop_pivot()
		return
	snatch.clear()
	# Stow the weapon at the end of its current strike. F can already
	# be in the buffer when the edge lands.
	if key == "G" and game.player.wields in ["knife","sword","spear"]: game.equip("")
	var partner := _caught if clinched() else null
	_caught = null
	_grip_left = 0.0
	_aim_held = false
	throw_preview = {}
	if _both>0. and game.player.person._flow:
		_both=.0
		game.player.person.second(false)
	if key != "K" and _shown > 0.0 and game.player.wields != "knife":
		game.player.person.knife(false)
		_shown = 0.0
	if key == "K" and not game.has_hand("knife"):
		_drop_pivot()
		_tail = ""
		return
	if key in ["L", "H", "K"] and not game.sparring and game.brawls.fighters.is_empty() and not in_exchange() and _target(4.1, _direction) == null:
		var victim: Node3D = game.brawls.direct_target()
		if victim != null and not victim.is_in_group("watch"):
			game.brawls.start(victim, true)
	_crit = beat
	# An elbow or a learned move consumes its recipe, but a light follow-up
	# still rises out of the heavy beat that ended it.
	var rising := _rise_next and _since <= STRING
	_rise_next = false
	if _since > STRING:
		_at = 0
		_keys = ""
	_keys = (_keys + key).right(4)
	_does = {}
	# A second grab aims the throw. A directed punch can still leave the
	# trap and hit someone else. Check reach again after buffering.
	if partner and key == "G" and game.player.global_position.distance_to(partner.global_position) <= 1.65 and _reachable(partner):
		_keys = ""
		_at = 0
		_does = {"sends": 6.0, "stuns": 1.5, "aside": true, "aim": _direction}
		_swing(["hip_throw", 0.32, 0.65, 36.0, 1.5], partner)
		return
	if partner and key in ["L", "H"] and _target(3.2, _direction) == partner:
		_keys = ""
		_at = 0
		match key:
			"L":
				_does = {"stuns": 0.65}
				_swing(["elbow", 0.18, 0.34, 32.0, 1.45], partner)
			"H":
				_does = {"stuns": 0.85}
				_swing(KNEE_STRIKE, partner)
		return
	if key == "G":
		_does = {"stuns": GRIP_WINDOW + .035, "trap": true}
		_swing(CLINCH)
		return
	# Tang can already box in close. Hong later teaches him how to trap
	# the arm and turn the elbow into a much longer stun.
	if game.player.wields == "" and _keys.ends_with("LH") and not _keys.ends_with("LLH") and (not knows("elbow") or game.yard.topic == "elbow"):
		_does = {"close_elbow": true, "stuns": .49}
		_swing(["elbow", .194, .386, 30.0, 1.45])
		_rise_next = true
		_keys = ""
		_at = 0
		return
	var one := _taught()
	if not one.is_empty():
		_does = TAUGHT[one.move][1]
		game.player.person.second(one.move == "twin")
		if one.move == "twin" and _shown > 0.0:
			game.player.person.knife(false)
			_shown = 0.0
		_both = 0.95 if one.move == "twin" else 0.0
		_swing(TAUGHT[one.move][0])
		_rise_next = key == "H"
		_keys = ""
		_at = 0
		game.ui.hud.tell(one.name, false)
		_practised(one.id)
		return
	if key == "K":
		if game.player.wields != "knife":
			game.player.person.knife(true)
			_shown = .451 if game.player.wields in ["sword","spear"] else .62
		_swing(CUT[_at % 2])
		_at += 1
		return
	if game.player.wields == "" and _keys.ends_with("KH"):
		_does = {"sends": 3.4}
		_swing(["shoulder", 0.23, 0.46, 38.0, 1.55])
		return
	if key == "H":
		_swing(SMASH if game.player.wields == "" and (_keys.ends_with("LH") or _keys.ends_with("HH")) else HEAVY)
		_at = 0
		return
	var set_: Array = {"knife": KNIFE, "sword": SWORD, "spear": SPEAR}.get(game.player.wields, FISTS)
	if game.player.wields == "" and (rising or _keys.ends_with("HL")):
		_swing(RISING)
	else:
		_swing(set_[_at % set_.size()])
	_at += 1


func knows(id: String) -> bool:
	return game.state.know("move." + id) or drill.get("id", "") == id or game.yard.teaching(id)


## The open sandbox has no teachers. In the campaign, a trial grants
## its own technique only inside the exercise until it lands.
func trained(id: String) -> bool:
	return game.sparring or game.missions.act() == 0 or knows(id)


## Match the same heavy-to-light link that _taught will accept, including
## the end of a buffered kick. A clinch uses its own elbow instead.
func hip_ready() -> bool:
	return _keys == "H" and knows("throw") and (_since <= STRING or busy()) and not game.player.running and _ran <= 0.0 and not clinched() and not _next and _same_for_throw(_intent())


func _same_for_throw(direction: Vector3) -> bool:
	# Master Hong's solo form drill has no live opponent in the yard; let H -> L
	# run in the air just like the other taught drills when nobody is fighting.
	if drill.get("id", "") == "throw" and not on(): return true
	if not _eligible(_hip_target) or is_instance_valid(_pivot): return false
	var reach := float(TAUGHT.hip_throw[0][4])
	return _target(reach + (LEAP if flow >= FREE else LUNGE), direction, reach + LEAP) == _hip_target


## The longest move that the keys so far end in.
func _taught() -> Dictionary:
	var best := {}
	for m: Dictionary in moves:
		if not knows(m.id) or not _keys.ends_with(m.keys): continue
		if m.get("exact", false) and _keys != m.keys and drill.get("id", "") != m.id: continue
		if m.id == "throw" and not _same_for_throw(_direction): continue
		# Some are done with a blade in the hand, and only then.
		if m.get("with", "") != "":
			if game.player.wields != m.with: continue
			var on_loan: bool = m.id == "twin" and game.yard.teaching("twin")
			if not on_loan and not game.state.has(m.with,int(m.get("many",1))): continue
		if m.get("run", false) != (game.player.running or _ran > 0.0): continue
		if best.is_empty() or m.keys.length() > best.keys.length() or m.keys.length() == best.keys.length() and m.has("with"): best = m
	return best


## The master shows him one. It is paid for, and his own once he has done it
## three times. Walked away from, it is not learnt, and the money is back.
func practise(id: String, free: bool = false) -> void:
	for m: Dictionary in moves: if m.id == id:
		var price := 0 if free else int(m.coin)
		if price > 0:
			if not game.state.has("coin",price): return
			game.state.give("coin", -price)
		drill = {"id": id, "left": 3, "at": game.player.global_position, "coin": price}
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
		game.note("%s   •   %s Review your moves in the Training tab." % [m.name, m.line])
	game.cues.play("learnt")


# This envelope is read before the contact freeze takes over. No timer
# survives a cancel, a lost target, a pause or a captain's rally.
func finishing_beat() -> float:
	if not _finisher or not _ending or not hostile(_whom): return 0.0
	var airborne := form in Book.LEAP
	return 1.0 - smoothstep(.029, .19 if Book.is_armed(form) else (.154 if airborne else .11), _lands)


func finish_form(who: Node3D) -> String:
	var offset: Vector3 = who.global_position - game.player.global_position
	var gap := Vector2(offset.x,offset.z).length()
	if game.yard.topic == "close": return "turning_elbow"
	if game.yard.topic == "finale": return "tornado"
	if not trained("flight"):
		# These use the same prepared approach, contact and exit as the
		# aerial finishers. Keep an elbow inside and a hammer fist outside.
		if last_finish == "turning_elbow": return "hammer"
		if last_finish == "hammer" or gap < 1.83: return "turning_elbow"
		return "hammer"
	return Book.finish_move(gap, last_finish)


## With a long weapon out: the next of its three that the place has room for.
## With no room for any of them it is the plain thrust.
func armed_form(who: Node3D) -> String:
	var offset: Vector3 = who.global_position - game.player.global_position
	return Book.armed_finish(game.player.wields, Vector2(offset.x, offset.z).length(), last_finish, func(id: String) -> bool: return room_for(id, who))


## The body leaves the ground and the capsule does not, so nothing else would
## stop a leap under a beam or a wheel with a wall at the elbow.
func room_for(id: String, who: Node3D) -> bool:
	var need: Array = Book.ROOM[id]
	var from: Vector3 = game.player.global_position
	var to: Vector3 = (who.global_position - from) * Vector3(1, 0, 1)
	var way := to.normalized()
	var at := from + way * maxf(0.0, to.length() - float(Book.BEATS[id][2]))
	at.y = who.global_position.y
	for spot: Vector3 in [from, from.lerp(at, 0.5), at]:
		for off: Vector3 in [Vector3.ZERO, way * 0.4, -way * 0.4]:
			if not game.clear(spot + off + Vector3.UP * 0.9, spot + off + Vector3.UP * float(need[0])): return false
	var heights := [1.1, 2.0] if id in Book.LEAP else [1.1]
	for high: float in heights:
		var mid := at + Vector3.UP * high
		for i in 8:
			if not game.clear(mid, mid + way.rotated(Vector3.UP, TAU * i / 8.0) * float(need[1])): return false
	return need[2] <= 0.0 or _run_out(at, who.global_position, way, float(need[2])) != Vector3.INF


## Where a pass by the shoulder ends, or INF with a wall or a drop in the way.
func _run_out(from: Vector3, by: Vector3, way: Vector3, far: float) -> Vector3:
	# The other man stays on the side of the sword.
	var side := Vector3.UP.cross(way) * 0.95
	var beside := by + side
	var to := beside + way * far
	var up := Vector3.UP * 0.9
	if not game.clear(from + up, beside + up) or not game.clear(beside + up, to + up + way * 0.35): return Vector3.INF
	for spot: Vector3 in [beside, to]:
		var floor_: Dictionary = game.ray(spot + up, spot - Vector3.UP * 0.5, 1)
		if floor_.is_empty() or absf(floor_.position.y - from.y) > 0.4: return Vector3.INF
	return to


## A stagger or a full bar opens E. Commit to the move before taking a step.
func finish(who: Node3D, sharp: bool) -> void:
	if not able() or busy() or not hostile(who) or _getting_up(who) or not _reachable(who): return
	_cancel()
	_finisher = true
	cue = null
	_spend = who.staggered <= 0.0
	_ending = not (float(who.tough) > 0.0 and not who.rallied)
	var final: Array
	var choice := ""
	var long: String = game.player.wields
	if sharp and game.player.knife: final = KNIFE[1]
	elif Book.ARMED.has(long):
		final = SWORD[2] if long == "sword" else SPEAR[0]
		if game.player.person._flow:
			choice = armed_form(who)
			if Book.is_armed(choice):
				var beat: Array = Book.BEATS[choice]
				final = [Book.BASE[choice], beat[0], beat[0] + beat[1], final[3], final[4]]
			else: choice = ""
	elif sharp: final = SPEAR[0]
	elif game.player.person._flow:
		choice = finish_form(who)
		var beat: Array = Book.BEATS[choice]
		final = [Book.BASE[choice], beat[0], beat[0] + beat[1], 48.0, 1.7]
	else:
		var endings := [SMASH, RISING, TAUGHT.palm[0] if trained("palm") else FISTS[2], FISTS[3]]
		final = endings[_ends % endings.size()]
		_ends += 1
	_swing(final, who, choice)
	_safe = _lands + (0.45 if Book.is_armed(choice) else 0.35)


## Whom E would finish now: one who has lost his balance, or with the bar full
## anybody he points at.
func open() -> Node3D:
	if game.yard.live(): return game.yard.finisher()
	var p: Node3D = game.player
	if not able() or p.armed or busy() or snatch.recovering() or snatch.ready(self): return null
	if p.person._flow and (not _falls.is_empty() or _next and _wait > 0.0): return null
	var p_pos: Vector3 = p.global_position
	var best: Node3D
	var least2 := 10.24
	for g: Node3D in game.around(p_pos, 3.2):
		if not _eligible(g) or not (g.is_in_group("watch") or g.is_in_group("brawlers")): continue
		var g_pos: Vector3 = g.global_position
		if g.staggered <= 0.0 or absf(g_pos.y - p_pos.y) > 1.3: continue
		var d2: float = g_pos.distance_squared_to(p_pos)
		if d2 < least2 and _reachable(g):
			least2 = d2
			best = g
	if best or not full() or not on(): return best
	var aimed := pick(LEAP)
	return aimed if aimed and (aimed.is_in_group("watch") or aimed.is_in_group("brawlers")) else null


## Accept a follow-up just before the return lands. This window belongs
## only to the staggered partner, never to a different guard in the crowd.
func counter_open(who: Variant) -> bool:
	return _countering and form not in ["reap","leg_turn"] and _lands <= 0.07 and hostile(who) and approaching(who) and who.staggered > 0.0


## E. True if there was somebody.
func end_it() -> bool:
	if counter_open(_whom) and able() and not game.player.armed:
		_tail = ""
		_next = true
		_next_heavy = "E"
		_next_direction = Vector3.ZERO
		return true
	var who := open()
	if who == null: return false
	finish(who, game.blade())
	return true


func _coast(g:Node3D, until:float) -> Vector3:
	if not is_instance_valid(g) or until<=.0:return Vector3.ZERO
	var drift=g.get("_flight")
	if drift==null:return Vector3.ZERO
	var t:=minf(until,drift.speed/drift.DRAG)
	return drift.way*minf(2.514,t*(drift.speed-.5*t*drift.DRAG))


## Keep a lunging strike's hands, planted foot and target on one clock. The
## final push still goes through CharacterBody3D and is checked after sliding.
func _swing(blow: Array, at_whom: Node3D = null, finish_choice := "") -> void:
	var p: Node3D = game.player
	var reach := float(blow[4]) + (LEAP if flow >= FREE else LUNGE)
	# A new arrival cannot steal an already steered press. A departing
	# target still has to pass the normal distance, floor and wall checks.
	if at_whom == null and _eligible(_pivot) and _pivot.global_position.distance_squared_to(p.global_position) <= reach * reach and _reachable(_pivot):
		at_whom = _pivot
	_whom = at_whom if at_whom else _target(reach, _direction, float(blow[4]) + LEAP)
	_hip_target = _whom if _keys == "H" and not _countering and blow[0] == "kick" else null
	var carry := pivoting() and _whom == _pivot
	var planned := _pivot_arc if carry else 0.0
	_entry_rate = _pivot_rate if carry else 0.0
	_entry_velocity = (p.velocity * Vector3(1, 0, 1)).limit_length(3.2) if carry or reply_to() else Vector3.ZERO
	_drop_pivot()
	_reply = _whom != null and _whom == reply_to()
	_reply_left = 0.0
	_heavy = _finisher or blow[0] in ["kick", "hook", "rising", "smash"] or not _does.is_empty()
	_start = p.global_position
	_turn_from = p.person.rotation.y
	_travel = 0.0
	_bend = Vector3.ZERO
	var distance := 0.0
	var turn := 0.0
	if _whom:
		var to: Vector3 = (_whom.global_position - _start) * Vector3(1, 0, 1)
		distance = to.length()
		turn = angle_difference(_turn_from, atan2(-to.x, -to.z))
		if carry and absf(turn) > PI - 0.35 and turn * planned < 0.0:
			turn += signf(planned) * TAU
		if _does.is_empty() and not _countering and not _finisher and blow[0] in ["jab", "cross", "kick", "hook", "rib", "rising", "smash"]:
			var redirect := is_instance_valid(last) and last != _whom and flow > 0
			var change := planned if carry else turn
			# Substituting the approach preserves the chosen attack's damage
			# and button history. A long approach is never a jab on skates.
			if redirect and absf(change) > 1.05 and distance <= 3.35 and blow[0] in ["jab", "cross", "hook", "rib"]:
				blow = ["turn_left" if change > 0.0 else "turn_right", 0.234, 0.40, blow[3], 1.52]
			elif distance > 2.95 or distance > 2.40 and blow[0] == "kick":
				blow = ["flying", 0.32, 0.54, blow[3], 1.70] if trained("flight") else ["drive", .23, .39, blow[3], 1.50]
			elif distance > 2.05 or (_reply and _heavy):
				blow = ["drive", 0.23, 0.39, blow[3], 1.50]
			elif redirect and blow[0] == "jab":
				blow = ["rib", 0.18, 0.30, blow[3], 1.48]
		before = _whom
		if locked: foe = _whom
		# An arc around the outside of a crossing gives the shoulders room.
		var side := Vector3.UP.cross(to.normalized())
		_bend = side * signf(turn) * minf(0.36, maxf(distance - 0.95, 0.0) * 0.18) * smoothstep(0.55, 1.90, absf(turn))
		if _whom.has_method("plant"): _whom.plant()
	_turn_arc = turn
	_spacing = SPACING.get(blow[0], maxf(ROOM, float(blow[4]) - 0.35))
	form = blow[0]
	_feel = FEEL[form]
	if p.person._flow:
		var performer = p.person._flow
		var receiving = _whom.person if is_instance_valid(_whom) else null
		if receiving: receiving.prepare_combat()
		var history: String = performer.last_form if performer.time - performer.previous_form_time < 1.14 else ""
		var caught: bool = performer.pair != null and performer.pair.name == "clinch" and performer.pair.other == receiving
		var incoming: String = receiving._flow.last_form if receiving and receiving._flow else ""
		form = finish_choice if finish_choice != "" else Book.choose(blow[0], history, _keys, _finisher, _countering, _reply, caught, distance, planned if carry else turn, incoming)
		if _does.has("close_elbow"): form = "short_elbow"
		if form == "long_palm" and not trained("palm"): form = "drive"
		if form in ["thread_palm","wrist_palm","lift_palm"] and not trained("palm"):
			form = "high_guard" if blow[0] == "parry" else "catch_elbow"
		if game.yard.topic == "flight" and blow[0] == "flying": form = "flying"
		if form in ["thrust","cut"] and not _finisher:
			form = Book.armed(form, p.wields, distance, _heavy or history in ["cut","thrust","guard_palm","shaft"])
		if blow[0] in ["slash","stab"] and p.wields in ["sword","spear"]:
			form = "off_cut" if blow[0]=="slash" else "off_stab"
		# Two hands around a belt are unavailable with a weapon in
		# the right hand. Take the sleeve and reap the outside leg.
		if p.wields in ["knife","sword","spear"]:
			if blow[0]=="hip_throw" and not _countering and receiving:
				form="reap"
				var line:Vector3=((_whom.global_position-_start)*Vector3(1,0,1)).normalized()
				_does=_does.duplicate()
				_does.aim=line.rotated(Vector3.UP,.374)
			elif form=="elbow":
				form="short_elbow"
			elif form=="palm":
				form="shaft" if p.wields=="spear" else "guard_palm"
			elif form=="long_palm":
				form="side_kick"
		_spacing = Book.spacing(form, p.person, receiving)
		if form == "thrust" and p.wields == "spear": _spacing = 2.21
		# The training catalogue and save IDs are shared across actors.
		# Only this particular performance changes timing and contact.
		blow = blow.duplicate()
		var row: Array = Book.BEATS[form]
		blow[1] = row[0]
		blow[2] = row[0] + row[1]
		_feel = Book.EFFECT.get(form, _feel)
		performer.pending_form = form
	_blow = blow
	# Let the same leg that caught the flight plant for the next turn.
	_touchdown = .207 if form == "flying_side" else (.199 if form == "tornado" else .12)
	_travel = maxf(0.0, distance - _spacing)
	# Leave the strike fast even after a long crossing. The extra time is
	# spent in the preparation, never stretching the recoil or recovery.
	var quick := 1.18 if _crit or _reply else 1.0
	_duration = maxf(float(blow[1]) / quick, 1.35 * _travel / _speed())
	if p.person._flow and not _countering:
		# Reserve the step and the catch on a crossing. Quick entries
		# still arrive immediately in the pocket, including chain hits.
		var dash:=12.3 if form in Book.LEAP else (11.4 if flow>=FREE else 10.6)
		# A target still recoiling from the preceding blow is moving.
		# Include that distance in the step, keeping the actual strike
		# as short as its original beat. Collisions remain authoritative.
		# A second estimate matters for a chase after a palm strike.
		# The longer the approach, the further the other body travels.
		var moving:=is_instance_valid(_whom) and _whom.get("_flight")!=null
		for n in (3 if moving else 1):
			if moving:
				var glide:=_coast(_whom,_duration)
				var more:float=((_whom.global_position+glide-_start)*Vector3(1,0,1)).length()-_spacing
				_travel=maxf(_travel,more)
			var launch:=smoothstep(.385,1.132,_travel)
			_duration = maxf(_duration, .091*launch+1.36*_travel/dash)
	if _whom and _countering and p.person._flow:
		# Interrupt now, then give the return enough time for a foot
		# to land underneath the turn. A knee behind us must first
		# cover the distance from the old opponent to the new one.
		var pivot:=smoothstep(.615,2.93,absf(turn))
		var stride:=smoothstep(.39,1.42,_travel)
		_duration=maxf(_duration,.156+.187*pivot+.027*stride)
		_duration=maxf(_duration,.087*stride+1.42*_travel/_speed())
	elif _whom and not _countering:
		_duration = maxf(_duration, 0.29 * absf(turn) / PI)
	_crossing = clampf(1.0 - float(blow[1]) / quick / _duration, 0.0, 0.8)
	_lands = _duration
	_wait = _duration + (float(blow[2]) - float(blow[1])) / quick
	_look = _duration + 0.17
	_since = 0.0
	_idle = 0.0
	_swung = 0.0
	_follow = 0.0
	_after = 0.0
	p.crouch(false)
	if p.hidden: p.stop_doing()
	p.stamina = maxf(0.0, p.stamina - (0.006 if _countering else 0.012) / game.training.wind())
	if blow.size() > 5 and not p.person._flow: quick *= float(blow[5])
	var step := absf(distance - _spacing) if _whom else 0.0
	_plant_at = INF
	_landing = false
	if blow[0] != "flying" and (step > 0.085 or absf(turn) > 0.56):
		_plant_at = 0.62 if blow[0] in ["kick", "spin", "sweep_low", "catch_knee", "knee"] else (0.94 if blow[0] == "drive" else 0.84)
	p.person.act(blow[0], quick, step, turn)
	if p.person._flow:
		var touch: Array = _feel
		p.person._flow.accent = _finisher or _crit or _countering
		p.person._flow.meet(_whom.person if is_instance_valid(_whom) else null, touch[2], touch[0])
		p.person._flow.aim_throw(_does.get("aim", Vector3.ZERO))
		# These bring their own feet. A long dash still takes real strides.
		if _whom and (not Book.is_armed(form) or form == "swallow_cut"): p.person._flow.reach.gait.approach(p.person, _whom.global_position+_coast(_whom,_duration), _spacing)
	if _does.has("aim") or (p.person._flow and blow[0]=="hip_throw" and is_instance_valid(_whom)):
		_whom.person.act("tipped")
		_whom.person.strike_frame("tipped", 0.0)
		p.person.pair_with(_whom.person)
	if _countering:
		if _blow[0] != "parry": p.person.pair_with(_whom.person)
		_whom.person.strike_frame(Motion.RECEIVES[blow[0]], 0.0)
	p.person.strike_frame(blow[0], 0.0)
	_arc.clear()
	if p.person._flow and _does.has("round"):
		_arc.enter(p.person,_whom,float(blow[3]),float(_does.round))
	_whistle = p.person._flow != null
	if not _whistle: game.cues.play("swing", p.global_position)
	game.watch.noise(p.global_position, 5.0, "struggle")


func _speed() -> float:
	if game.player.person._flow:
		if _countering:return 10.58
		return 12.3 if form in Book.LEAP else (11.4 if flow>=FREE else 10.6)
	return SWIFT if flow >= FREE or _finisher or _reply or _countering else RUSH


func approaching(who: Node3D) -> bool:
	return not _blow.is_empty() and who == _whom


## Read the next opponent once, after contact. Release the steering input
## at any time. The turn still follows the guard, even past the yaw seam.
func _wind_into_next(dt: float) -> void:
	var p: Node3D = game.player
	if p.person._flow and form in ["hip_throw","reap","leg_turn"] and _swung < .267: return
	if _follow <= 0.0 or _next_heavy == "E" or (_next_heavy == "G" and clinched()) or _swung > 0.4 or not able():
		_drop_pivot()
		return
	if not hostile(_pivot):
		_drop_pivot()
		if _wait <= 0.0 or (_next_direction == Vector3.ZERO and _eligible(last)): return
		var target := _target(1.45 + (LEAP if flow >= FREE else LUNGE), _next_direction)
		if target == null or target == last: return
		var to: Vector3 = target.global_position - p.global_position
		_pivot_from = p.person.rotation.y
		_pivot_arc = angle_difference(_pivot_from, atan2(-to.x, -to.z))
		if absf(_pivot_arc) < 0.38: return
		_pivot = target
		_pivot_span = lerpf(0.205, 0.288, absf(_pivot_arc) / PI)
	# Do not spin a foot still in the air. The recovery itself is the
	# first step of the turn, once the body can take weight again.
	var foot := _limb.ends_with("Foot")
	var vault := form in ["flying_side", "tornado"]
	var delay := _touchdown if vault else (.098 if _landing else (.074 if foot else .03))
	var turn_at := delay + .061 if vault else (.178 if foot else .123)
	_wait = minf(_wait, maxf(0.0, turn_at - _swung))
	if _swung <= delay or _wait <= 0.0: return
	_pivot_age += minf(dt, _swung - delay)
	var u := clampf(_pivot_age / _pivot_span, 0.0, 1.0)
	p.facing = _pivot_from + _pivot_arc * smoothstep(0.0, 1.0, u)
	_pivot_rate = _pivot_arc * 6.0 * u * (1.0 - u) / _pivot_span
	var line: Vector3 = (_pivot.global_position - p.global_position) * Vector3(1, 0, 1)
	var way := line.normalized()
	var arc := Vector3.UP.cross(way) * signf(_pivot_arc)
	var pace := smoothstep(0.0, 0.105, _pivot_age)
	var push := (way * clampf((line.length() - 1.24) * 1.85, 0.0, 2.65) + arc * 0.82) * pace
	var at: Vector3 = p.global_position + push * dt
	if not game.ray(at + Vector3.UP * 0.5, at - Vector3.UP * 0.65, 1).is_empty(): p.push = push
	p.person.lead_turn(_pivot_arc * smoothstep(0.0, 0.096, _pivot_age))


func _approach(dt: float) -> void:
	var p: Node3D = game.player
	_lands = 0.0 if _lands <= dt + 0.00001 else _lands - dt
	if _whistle and _lands <= minf(.126, _duration * (.51 if _heavy else .45)):
		_whistle = false
		game.cues.wind_up(form, p.global_position)
	if not hostile(_whom): return
	var to: Vector3 = _whom.global_position - p.global_position
	to.y = 0.0
	var face := atan2(-to.x, -to.z)
	var t := 1.0 - _lands / _duration
	var aim: Vector3 = _whom.global_position - _start
	aim.y = 0.0
	# A cubic with the incoming angular velocity and zero final velocity.
	# Follow a moving target on the original arc, not a freshly chosen
	# shortest path each frame as the opponent crosses directly behind.
	var turn_time := 0.90 if not _countering else 0.82
	var a := minf(t / turn_time, 1.0)
	var goal := lerp_angle(atan2(-aim.x, -aim.z), face, smoothstep(0.52, 1.0, t))
	var arc := _turn_arc + angle_difference(_turn_from + _turn_arc, goal)
	var tangent := clampf(_entry_rate * _duration * turn_time, minf(0.0, arc * 2.35), maxf(0.0, arc * 2.35))
	p.facing = _turn_from + arc * smoothstep(0.0, 1.0, a) + tangent * a * (1.0 - a) * (1.0 - a)
	# When the outside foot is down, a small sidestep by the target
	# should not reverse the pivot on the very frame the fist connects.
	if a >= 1.0 and _entry_rate != 0.0:
		var correction := angle_difference(p.person.rotation.y, p.facing)
		if correction * _entry_rate < 0.0 and absf(correction) < 0.045:
			p.facing = p.person.rotation.y
	if p.person._flow and not _countering:
		aim += _coast(_whom, _lands) * (1.0 - smoothstep(.52, .93, t))
	var aim_len: float = sqrt(aim.x * aim.x + aim.z * aim.z)
	var aim_dir: Vector3 = aim / aim_len if aim_len > 1e-6 else Vector3.ZERO
	var advance: float = aim_len - _spacing
	# Transfer from the back shoe, cover the ground, then punch from a
	# planted lead leg. A flying kick carries momentum all the way in.
	var arrive := 0.82
	var blow_name: String = _blow[0]
	if LOW_ARRIVE.has(blow_name): arrive = 0.62
	if blow_name == "drive" or _travel > 0.85: arrive = 0.94
	if blow_name == "flying": arrive = 1.0
	var leave := 0.075 if _entry_velocity == Vector3.ZERO else 0.0
	if Book.is_armed(form):
		# Gather first, then cover the ground in the air or in the turn.
		leave = 0.14
		arrive = 0.96
	var u: float = smoothstep(leave, arrive, t)
	var step: Vector3 = _start + aim_dir * (advance * u) + _bend * (4.0 * u * (1.0 - u)) - p.global_position
	var v: float = minf(t / arrive, 1.0)
	step += _entry_velocity * (_duration * arrive * v * (1.0 - v) * (1.0 - v))
	step.y = 0.0
	if t >= 0.85:
		var to_len: float = sqrt(to.x * to.x + to.z * to.z)
		var to_dir: Vector3 = to / to_len if to_len > 1e-6 else Vector3.ZERO
		var settle: Vector3 = to_dir * ((to_len - _spacing) * (dt / maxf(dt, _lands + dt)))
		step = step.lerp(settle, smoothstep(0.85, 1.0, t))
	# Never cross a pit or use a mantle to reach a target. Sliding checks walls.
	if step.length_squared() > 0.000001:
		step = step.limit_length(_speed() * dt)
		var at: Vector3 = p.global_position + step
		if not game.ray(at + Vector3.UP * 0.5, at - Vector3.UP * 0.65, 1).is_empty():
			p.push = step / dt


## Called immediately after move_and_slide. Root position, facing and the
## contact frame must all be current before a hit can throw the other body.
func after_move(dt: float) -> void:
	if _blow.is_empty(): return
	var p: Node3D = game.player
	if not able() or p.armed:
		_cancel()
		return
	if _lands <= 0.0 and hostile(_whom) and _after < 0.12:
		var dx: float = _whom.global_position.x - p.global_position.x
		var dz: float = _whom.global_position.z - p.global_position.z
		var gap2: float = dx * dx + dz * dz
		var lo: float = _spacing + 0.12
		var hi: float = _spacing + 1.4
		if gap2 > lo * lo and gap2 < hi * hi and _reachable(_whom):
			_after += dt
			_lands = dt
			_wait += dt
	var phase := 1.0 - _lands / _duration
	if p.person._flow:p.person._flow.reach.gait.progress = phase
	if phase >= _plant_at:
		_plant_at = INF
		p.plant_step(false)
	if p.person._flow and _crossing > .018:
		# A long approach gets an extra step, not a slowed-down punch.
		var start := .41 + .57 * _crossing
		phase = .41 * phase / start if phase < start else lerpf(.41, 1., (phase - start) / (1. - start))
	if (_countering or _does.has("aim") or (p.person._flow and _blow[0]=="hip_throw")) and hostile(_whom):
		_whom.person.strike_frame(Motion.RECEIVES[_blow[0]], phase)
	p.person.strike_frame(_blow[0], phase)
	if Book.is_armed(form): _on_the_way(phase)
	if _lands > 0.0: return
	_landing = _blow[0] == "flying"
	_land()
	_swung = 0.0
	_blow = []
	_countering = false
	_bend = Vector3.ZERO
	p.push = Vector3.ZERO
	p.velocity *= Vector3(0.06, 1.0, 0.06)


## What is seen and heard of an armed ending before it lands: the feet leaving
## the ground, and the first turn of the weapon taking the guard out of the way.
## Nobody is harmed by it. That waits for the contact.
func _on_the_way(phase: float) -> void:
	var p: Node3D = game.player
	if not _airborne and form in Book.LEAP and phase >= (.56 if form == "crescent_drop" else .25):
		_airborne = true
		_dust_at = Book.BEATS[form][1] * .25
		game.fx.dust(p.global_position + Vector3.UP * .05, Vector3.UP, .4)
		game.cues.play("swing", p.global_position, 2.0)
	if _opened or not Book.OPENS.has(form) or phase < Book.OPENS[form][0]: return
	_opened = true
	if not hostile(_whom) or _whom.has_meta("partner"): return
	var way: Vector3 = ((_whom.global_position - p.global_position) * Vector3(1, 0, 1))
	if way.length() > float(Book.BEATS[form][2]) + 1.1: return
	if _whom.get("striking") != null: _whom.striking = -1.0
	if _whom.person._flow: _whom.person.act(Book.OPENS[form][1])
	var at: Vector3 = _whom.global_position - way.normalized() * .34 + Vector3.UP * (.35 if form == "crescent_drop" else 1.2)
	if _whom.person._prop != "":
		game.fx.spark(at, .45)
		game.cues.play("parry", at)
	else: game.cues.play("hit", at, 6.0)
	game.view.jolt(.12)


func _run_past(dt: float) -> void:
	var p: Node3D = game.player
	_pass_age += dt
	p.facing = _pass_facing
	var t := minf(_pass_age / .36, 1.0)
	if t >= 1.0:
		# Stand with the back to him for half a beat.
		if _pass_age > .62: _pass_age = -1.0
		return
	var s := 1.0 - (1.0 - t) * (1.0 - t)
	var step: Vector3 = _pass_from.lerp(_pass_by, s).lerp(_pass_by.lerp(_pass_to, s), s) - p.global_position
	step.y = 0.0
	step = step.limit_length(13.0 * dt)
	var at: Vector3 = p.global_position + step
	if not game.ray(at + Vector3.UP * 0.5, at - Vector3.UP * 0.65, 1).is_empty(): p.push = step / dt


## Into the empty air, with somebody there who could have been hit.
func _missed() -> void:
	_hip_target = null
	_rise_next = false
	if game.player.person._flow: game.player.person._flow.separate()
	_arc.clear()
	_release_partner()
	if _next_heavy == "E": _next = false
	_tail = ""
	_ending = false
	_finisher = false
	_spend = false
	flow = 0
	if drill.is_empty():
		_keys = ""
		_at = 0


func _land() -> void:
	var p: Node3D = game.player
	var blow := _blow
	if not hostile(_whom) or not _reachable(_whom):
		_missed()
		return
	var to: Vector3 = _whom.global_position - p.global_position
	var limit: float = _spacing + 0.19 if SPACING.has(blow[0]) else float(blow[4]) + 0.20
	if to.x * to.x + to.z * to.z > limit * limit or absf(to.y) > 1.05:
		_missed()
		return
	last = _whom
	hit_at = game.state.elapsed
	var way := (to * Vector3(1, 0, 1)).normalized()
	var feel: Array = _feel
	_limb = feel[2]
	_follow = float(feel[3])
	var sharp: bool = blow[0] in ["slash", "stab", "cut", "thrust", "twin"] and form not in ["shaft","guard_palm"]
	var heavy := _heavy
	var street := _whom.is_in_group("brawlers")
	if _does.has("aside"):
		var aim: Vector3 = _does.get("aim", Vector3.ZERO)
		way = aim if aim.length_squared() > 0.01 else (-way).rotated(Vector3.UP, 0.7)
	var place: Vector3 = _whom.global_position + Vector3(0, {"head": 1.58, "side": 1.5, "body": 1.12}[feel[0]], 0) - way * 0.16
	if SPACING.has(blow[0]):
		# The wrist, forearm or ankle is the origin of the impact, including
		# on low sweeps. Keep particles at the surface of the target.
		var tip: Vector3 = p.person.limb(feel[2]) + way * 0.09
		place = tip.lerp(_whom.global_position + Vector3.UP * (tip.y - _whom.global_position.y), 0.25)
	if p.person._flow:
		place = p.person._flow.contact(_limb)
		if blow[0] == "hip_throw": place = _whom.person.limb("Pelvis")
	if _whom.has_method("struck_by_hand"): _whom.struck_on = place
	if p.person._flow: p.person._flow.connect_hit(p.person)
	var last_one := _ending
	if _finisher:
		# Commit only at contact. A cancelled finisher must never drain health or charge.
		if _spend: charge = 0
		if not _whom.has_meta("partner"): _whom.grit = 1.0 if _ending else minf(_whom.grit, _whom.tough * 0.5 + 4.0)
		heavy = true
		_spend = false
		_finisher = false
	_ending = false
	# Only a guard stands more than one.
	var how := "down"
	if _countering:
		how = _whom.counter_hit(way)
	elif _whom.has_method("struck_by_hand"):
		how = _whom.struck_by_hand(float(blow[3]) * (1.5 if _crit or _reply else 1.0), heavy or _reply, sharp, way)
	if how in ["rallied","blocked"] and p.person._flow: p.person._flow.separate()
	if how == "rallied":
		game.view.jolt(0.42)
		game.hit_pulse(1.9)
		return
	if how == "blocked":
		_whom.unbalance(0.24)
		game.ui.hud.tell("Guard up · " + Controls.hint("reload") + " to break it", false)
		_whom.person.reel(way, 0.4, "body")
		game.cues.play("parry", _whom.eye())
		game.fx.spark(place, 0.25)
		game.view.jolt(0.14)
		game.hit_pulse(0.9)
		if not street: game.watch.noise(p.global_position, 9.0, "struggle", _whom)
		return
	var disarmed := false
	var released: String = _whom.person._prop
	if p.person._flow and blow[0] in ["clinch","hip_throw"] and _whom.has_method("lose_weapon") and how=="hit":
		disarmed = _whom.lose_weapon()
	landed_form = form
	if _whom.has_meta("partner"): game.yard.hit(self, blow[0])
	if form == "swallow_cut" and not _whom.has_meta("partner"):
		_pass_to = _run_out(p.global_position, _whom.global_position, way, Book.ROOM[form][2])
		if _pass_to != Vector3.INF:
			_pass_from = p.global_position
			_pass_by = _pass_from.lerp(_whom.global_position, .4) + Vector3.UP.cross(way) * 1.25
			_pass_facing = atan2(-way.x, -way.z)
			_pass_age = 0.0
	if not _whom.has_meta("partner") and (form in Book.FINISHES or last_one and form == "hammer"): last_finish = form
	if game.sparring: contacts[form] = int(contacts.get(form, 0)) + 1
	if not _countering: _scored(2 if _crit or _reply else 1)
	var much: float = feel[1] * (1.25 if _crit or _reply else 1.0)
	if _reply:
		game.ui.hud.tell("Riposte", false)
		strain = maxf(0.0, strain - 0.35)
	elif _crit:
		game.cues.play("choose")
		if _does.is_empty(): game.ui.hud.tell("Perfect", false)
	if how != "down" and not _countering and _whom.has_method("unbalance"): _whom.unbalance(0.13 * much + (0.14 if heavy else 0.0))
	if how == "down":
		_whom.person.reel(way, much, feel[0])
	else:
		_besides(_whom, way)
		if _does.has("trap") and _whom.get("grit") != null:
			_caught = _whom
			_grip_left = GRIP_WINDOW
			_aim_held = Input.is_action_pressed("takedown")
			_track_grip(.0)
			if disarmed: snatch.offer(self, _whom, released)
			_whom._shove = Vector3.ZERO
			_whom.person.act("drawn", 0.82)
			game.ui.hud.tell("Disarmed" if disarmed else ("Sleeve caught" if p.person._flow else "Arm trapped"), false)
		elif _does.has("aside"):
			# An aimed grab has no lesson card. Keep the teacher's
			# move title for the learned heavy-to-light version.
			if _does.has("aim"): game.ui.hud.tell(Book.TITLES.get(form, "Hip throw"), false)
			_whom.person.act("over_hip")
			_drive(_whom, way)
		else: _react(_whom, blow[0], way, much)
		var launch := _reply and (_heavy or form in ["drive", "chase", "palm", "shoulder", "flying", "switch_knee"])
		if not _does.has("aside") and (launch or _does.has("sends")) and _whom.get("grit") != null:
			_drive(_whom, way)
		elif p.person._flow and form in ["shaft","guard_palm"] and how=="hit" and _whom.has_method("drive"):
			# A hilt check creates room to use the edge on the next
			# beat. Flight still stops at a wall or another body.
			_whom.drive(way, 3.94 if form=="shaft" else 2.94)
	if _does.has("round"):
		if p.person._flow: _arc.sample(self)
		else: _all_round(float(_does.round),float(blow[3]),way)
	if much >= 1.55 or how == "down": _make_room(_whom, way)
	var force := much + (0.39 if _countering else 0.0)
	var push := _impulse(form, way, much, last_one)
	var final_hit := how == "down" and not _more(_whom)
	# A light strike that happens to empty one opponent's grit still looks
	# light. Save the longest camera accent for finishers and the last KO.
	if p.person._flow and blow[0] != "clinch":
		p.person._flow.landed(push, force)
		for other in game.brawls.fighters:
			if not is_instance_valid(other) or other == _whom or not other.person._flow: continue
			if other.striking >= 0.0 or other.person.dead or other.held_by: continue
			var delta: Vector3 = other.global_position - place
			delta.y = 0.0
			var amount := (1.0 - smoothstep(.61, 2.48, delta.length())) * minf(force * .66, 1.0)
			other.person._flow.flinch(amount, signf(way.cross(delta).y))
	var toss: bool = p.person._flow != null and blow[0] == "hip_throw"
	var trap: bool = p.person._flow != null and blow[0] == "clinch" and how != "down"
	if toss:
		var delay := .207 if form in ["reap","leg_turn"] else .252
		_falls.append({"left": delay, "actor": _whom.person, "force": force, "final": final_hit, "dir": way, "start": place})
		game.cues.play("body_lift", place)
		force = .71
	elif trap:
		game.cues.grip(place)
		force = .46
	else:
		game.view.contact(place, push, force, last_one or final_hit)
		if how == "down": force = 2.15 if last_one else 1.84
		game.fx.impact_at(place, push.normalized(), much)
		if sharp: game.fx.blood(place, way, 1.0 if how != "down" else 1.6)
		if Book.is_armed(form): game.fx.spark(place, .3)
		if p.person._flow: game.cues.strike(form, place, force, sharp, how == "down")
		else:
			if not sharp and blow[0] != "clinch": game.cues.thump(force)
			game.cues.play("knife" if sharp else "hit", _whom.eye())
			game.cues.play("impact_body", place, lerpf(14.0, 2.0, smoothstep(0.7, 1.8, much)))
			if much > 1.2: game.cues.play("body_fall", place, 3.0 if _countering or how == "down" else 8.0)
	if how == "down":
		if not toss: game.view.jolt(0.35)
		game.hit_pulse(force, (last_one or final_hit) and not toss)
		if sharp: game.killed(_whom, push, "knife")
		else: game.knocked(_whom, push)
		if last_one:
			p.stamina = 1.0
			strain = 0.0
			game.healing.add(GIVES)
		if foe == _whom and locked: lock(true)
	else:
		if not toss and not trap: game.view.jolt(0.05 + 0.085 * much + 0.08 * smoothstep(0.6, 4.0, _travel))
		game.hit_pulse(force)
	if not street: game.watch.noise(p.global_position, 9.0, "struggle", _whom)


# Score at release, play the heavy accent once the body reaches the
# ground. Use the current pelvis to account for collisions and ragdolls.
func _landing_beats(dt: float) -> void:
	for i in range(_falls.size() - 1, -1, -1):
		var f := _falls[i]
		f.left -= dt
		var who = f.actor
		if not is_instance_valid(who) or not who.is_inside_tree():
			_falls.remove_at(i)
			continue
		var centre: Vector3 = who.limb("Pelvis")
		var height: float = centre.y - who.global_position.y
		if f.left > -.139 and height > .24: continue
		if f.left > .065: continue
		_falls.remove_at(i)
		var power: float = clampf(f.force, 1.65, 2.42)
		game.cues.slam(centre, power)
		game.fx.impact_at(centre, Vector3.UP, power)
		game.fx.dust(centre, Vector3.UP, .68)
		# Keep an incoming cue and a fresh contact in control of the lens.
		if is_instance_valid(cue) or not _blow.is_empty(): continue
		game.view.contact(centre, f.dir * .72 + Vector3.DOWN, power, f.final)
		game.view.jolt(.306)
		game.hit_pulse(power, f.final)

## Impact direction comes from the striking limb. A hook carries the
## shoulders across the line, an uppercut lifts and an overhand drives down.
func _impulse(clip: String, way: Vector3, power: float, finish: bool) -> Vector3:
	var side := 0.0
	var rise := 0.24
	match clip:
		"rising", "wrist_palm", "shovel", "chase", "scoop", "thread_palm": rise = 1.3
		"catch_knee", "knee", "switch_knee": rise = 0.83
		"smash", "hammer", "overhand", "axe_kick": rise = -.94
		"reap","leg_turn": return way * 2.32 + Vector3.DOWN * .72
		"hip_throw": return way * 4.6 + Vector3.UP * 1.65
		"hook", "turn_right", "short_hook", "reverse_elbow", "pole_elbow", "short_elbow": side = -.61
		"spin", "elbow", "turn_left", "backfist", "sickle", "catch_elbow", "hilt_turn", "return_cut", "off_cut": side = .66
		"flying_side": return way * 5.06 + Vector3.UP * .83
		"tornado": side = -.97; rise = .72
		"turning_elbow": side = .86; rise = -.36
		"stamp": side = -.418; rise = -.65
		"whirlwind_slash": side = .52; rise = -.7
		"crescent_cut": side = .78; rise = .35
		"swallow_cut": side = -.86; rise = -.2
		"vault_spear": return way * 2.1 + Vector3.DOWN * 1.3
		"dragon_spin": return way * 5.3 + Vector3.UP * .95
		"crescent_drop": return way * 1.5 + Vector3.DOWN * 1.8
		"sweep_low": side = 0.65; rise = -0.34
	return (way + Vector3.UP.cross(way) * side).normalized() * (3.4 if finish else clampf(power * 1.5, 1.4, 3.3)) + Vector3.UP * rise


func _react(who: Node3D, clip: String, way: Vector3, power: float) -> void:
	var place: String = FEEL[clip][0]
	if who.person._flow and form != "":
		clip = form
		place = _feel[0]
	var stagger := "rock"
	var side := 1.0
	match clip:
		"jab","centre_left": stagger = "flinch"
		"rising", "wrist_palm", "shovel", "chase", "scoop", "thread_palm": stagger = "lifted"
		"smash", "sweep_low", "stamp", "hammer", "axe_kick", "crescent_drop": stagger = "buckle"
		"hook", "slash", "turn_right", "short_hook", "reverse_elbow", "pole_elbow", "short_elbow", "swallow_cut":
			stagger = "reel_right"
			side = -1.0
		"spin", "elbow", "cut", "turn_left", "catch_elbow", "hilt_turn", "sickle", "overhand", "backfist", "return_cut", "off_cut", "whirlwind_slash", "crescent_cut":
			stagger = "reel_left"
			place = "side"
		_:
			if place == "body": stagger = "fold"
	# A committed weapon still has to follow its own arc.
	if who.get("striking") == null or who.striking >= 0.0:
		who.person.reel(way, power, place, side)
		return
	who.person.act(stagger, clampf(1.48 - power * 0.26, 0.91, 1.32))
	who.person.reel(way, power * 0.68, place, side)
	if stagger in ["reel_left", "reel_right"]:
		who._shove = who._shove.rotated(Vector3.UP, side * 0.50)


## Let the body travel before reacting to a wall or a second fighter.
func _drive(who: Node3D, way: Vector3) -> void:
	if game.player.person._flow and form in ["hip_throw","reap","leg_turn"]:
		who.drive(way, 2.63 if form in ["reap","leg_turn"] else THROW_SPEED)
		who.busy = maxf(who.busy, .788)
	else: who.drive(way, maxf(who._shove.length(), 5.0))


## A hard blow makes the nearest free spectator recoil. Leave a fighter in
## the path of the blow where the player aimed, and never cancel a tell.
func _make_room(who: Node3D, way: Vector3) -> void:
	if who.has_meta("partner"): return
	var nearest: Node3D
	var dist2 := 6.5025
	var w_pos: Vector3 = who.global_position
	var w_eye: Vector3 = who.eye()
	for g: Node3D in game.around(w_pos, 2.55):
		if g == who or not after(g) or not g.can_brace(): continue
		var line: Vector3 = g.global_position - w_pos
		if absf(line.y) > 0.9: continue
		var l2: float = line.length_squared()
		if l2 >= dist2: continue
		if line.dot(way) > 0.0 and line.slide(way).length_squared() < 0.6084: continue
		if not game.clear(w_eye, g.eye()): continue
		nearest = g
		dist2 = l2
	if nearest: nearest.brace(w_pos)


## What a taught move does to him who is still on his feet.
func _besides(whom: Node3D, way: Vector3) -> void:
	if whom.get("grit") == null: return
	if _does.has("stuns"):
		whom.staggered = maxf(whom.staggered, float(_does.stuns))
		whom.striking = -1.0
	if _does.has("sends"): whom._shove = way * float(_does.sends)


## And to the others who stand about.
func _all_round(reach: float, harm: float, _way: Vector3) -> void:
	var p: Node3D = game.player
	for g: Node3D in game.around(p.global_position, reach + 0.4):
		if g == _whom or not _eligible(g) or not g.has_method("struck_by_hand") or not _reachable(g): continue
		var out: Vector3 = ((g.global_position - p.global_position) * Vector3(1, 0, 1)).normalized()
		g.struck_on = g.global_position + Vector3(0, 1.1, 0)
		var how: String = g.struck_by_hand(harm * 0.7, true, false, out)
		_scored(1)
		if how == "down": game.knocked(g, out * 2.2 + Vector3(0, 0.3, 0))
		elif how == "hit":
			_besides(g, out)
			_react(g, _blow[0], out, 1.4)


## Is there anybody else to fight here?
func _more(but: Node3D) -> bool:
	for g: Node3D in game.around(game.player.global_position, 9.0):
		if g != but and after(g): return true
	return false


# --------------------------------------------------------------- step aside

## Resolve the input once, using the same priority for the prompt and the
## actual button. Recheck on press since a weapon can be interrupted.
func _defence() -> Array:
	var p: Node3D = game.player
	var nearby: Array = game.around(p.global_position, DEFENCE_REACH)
	var come := _coming(nearby)
	# A red wind-up on the far side must not swallow the earlier counter.
	# If both windows are open, the unblockable still owns the button.
	var danger: Node3D
	for g: Node3D in nearby:
		if not hostile(g) or g.get("red") != true or g.using_bow() or g.striking < 0.0 or not _reachable(g): continue
		if danger == null or g.striking < danger.striking: danger = g
	if not come.is_empty() and (not danger or danger.striking > EVADE_WINDOW and come[0].striking < danger.striking):
		return come
	if danger and danger.striking <= EVADE_WINDOW and _step_left <= 0.0 and p.stamina >= WIND:
		return [danger]
	return []


func read_attack() -> void:
	cue = null
	# A protected E already beats an incoming blow. Leave manual
	# cancels live, but don't ask for a second answer in midair.
	if _finisher and safe(): return
	if not game.watch.swinging or game.wheel_up or game.page != "": return
	if not able() or game.player.armed or game.riding.on != null or game.player.wields == "crossbow" or game.throwing.held: return
	if not (locked or _threat()): return
	var live := _defence()
	if not live.is_empty(): cue = live[0]


func can_counter() -> bool:
	if game.yard.topic == "guard": return false
	return trained("counter")


func counter() -> bool:
	if not can_counter(): return false
	if not able() or game.player.armed or not (locked or _threat()): return false
	var come := _defence()
	if come.is_empty() or come[0].red: return false
	cue = null
	foe = come[0]
	_counter(come)
	return true


## A missed input, a dropped target or the last knockout must not turn
## the next defensive step into a jump.
func in_exchange() -> bool:
	return locked or busy() or game.state.elapsed < _ground_until or _threat()


## Bank an attack during a reed step just as with a melee dodge.
## Keep the previous string. Score the save once the shaft passes.
func slip_bolt(out:Vector3, velocity:Vector3, eta:float) -> void:
	var p:Node3D=game.player
	var keep:=_next and _next_heavy!="E"
	var more:=_tail
	var keys:=_keys if _since<=STRING else ""
	var chain:=_at if _since<=STRING else 0
	_cancel()
	cue=null
	p.crouch(false)
	p.stamina=maxf(.0,p.stamina-WIND/game.training.wind())
	_at=chain
	_keys=keys
	_since=.0
	_idle=.0
	_next=keep
	if keep:_tail=more
	_wait=.0
	_early=false
	_step=out
	_step_left=DODGE
	_ground_until=game.state.elapsed+DODGE+.22
	_safe=SAFE
	_bolt_step=true
	_bolt_facing=atan2(velocity.x,velocity.z)
	var side:=signf(out.dot(Basis(Vector3.UP,_bolt_facing).x))
	var clip:="slip_right" if side>0 else "slip_left"
	p.person.act(clip)
	if p.person._flow: p.person._flow.defence.enter(clip,"bolt",side,eta,false)
	game.cues.play("cloth",p.global_position)


func dodge() -> bool:
	var p: Node3D = game.player
	if game.bolts.try_slip(_intent()):return true
	if p.armed or not in_exchange(): return false
	if not able() or _step_left > 0.0 or p.stamina < WIND: return true
	var come := _defence()
	cue = null
	var danger: Node3D = come[0] if not come.is_empty() and come[0].red else null
	var way := _intent()
	var out := way if way != Vector3.ZERO else Basis(Vector3.UP, p.yaw).z
	var perfect := danger != null
	var keep:bool = perfect and p.person._flow != null and _next and _next_heavy!="E"
	var keys := _keys if _since <= STRING else ""
	var kind:String = danger._attack_form if danger and danger.person._flow else ""
	var arrives:float = danger.striking if danger else .172
	var chain := _at if _since <= STRING else 0
	_safe = SAFE
	_cancel()
	_wait = 0.0
	p.stamina -= WIND / game.training.wind()
	p.crouch(false)
	var clip := "dodge"
	game.cues.play("cloth", p.global_position)
	if perfect:
		# Slip across the attacker's line if the stick is neutral. An
		# explicit direction can still take us around or away from him.
		var line: Vector3 = ((danger.global_position - p.global_position) * Vector3(1, 0, 1)).normalized()
		var left := Vector3.UP.cross(line)
		if way == Vector3.ZERO:
			for side: Vector3 in [left, -left]:
				var end: Vector3 = p.global_position + side * 1.6
				if game.clear(p.chest(), p.chest() + side * 1.6) and not game.ray(end + Vector3.UP * 0.5, end - Vector3.UP * 0.68, 1).is_empty():
					out = side
					break
		if absf(out.dot(left)) > 0.46: clip = "slip_left" if out.dot(left) > 0.0 else "slip_right"
		before = danger
		_look = DODGE
		_at = chain
		_since = 0.0
		danger.slipped(REPLY)
		if danger.has_meta("partner"): game.yard.dodge(danger)
		_evaded = danger
		slips += 1
		_reply_left = REPLY
		_scored(1)
		strain = maxf(0.0, strain - 0.25)
		game.ui.hud.tell("Perfect dodge", false)
		game.hit_pulse(1.55)
	p.person.act(clip)
	if keep:
		_next = true
		_next_direction = Vector3.ZERO
		_early = false
		_keys = keys
	# A recovered dodge can launch the queued attack at the opponent
	# who just missed. The ring still decides whether the path is clear.
	var by := _along(out, 2.3, 0.6, 1.0, 1.0) if way.length() > 0.3 else null
	if p.person._flow:
		var side: float = signf(out.dot(p.person._world().basis.x))
		if absf(side)<.1:side = -1. if chain%2 else 1.
		p.person._flow.defence.enter(clip, kind, side, arrives, by!=null)
	if by:
		_past(by, out)
		return true
	_step = out
	_step_left = DODGE
	return true


## Answer the first weapon due to land, even if the other is nearer.
func _coming(nearby: Array = game.around(game.player.global_position, DEFENCE_REACH)) -> Array:
	var out: Array[Node3D] = []
	for g: Node3D in nearby:
		if not hostile(g) or g.get("striking") == null or g.using_bow() or g.red: continue
		var s: float = g.striking
		if s < 0.0 or s > g.PARRY or not _reachable(g): continue
		var inserted := false
		for i: int in out.size():
			if s < out[i].striking:
				out.insert(i, g)
				inserted = true
				break
		if not inserted:
			if out.size() < 3: out.append(g)
		elif out.size() > 3:
			out.pop_back()
	return out


## All of them with one press. He turns to the first and answers him.
func _counter(all: Array) -> void:
	var p: Node3D = game.player
	var best := false
	var chain := _at if _since <= STRING else 0
	# Accept fresh follow-ups during the return, discard attacks aimed
	# at the old opponent. The defence still preserves the combo rhythm.
	var keys := _keys if _since <= STRING else ""
	_cancel()
	if p.person._flow: _keys = keys
	_at = chain
	var first: Node3D = all[0]
	var reply := PARRY
	if first.striking <= PERFECT and p.wields == "" and not is_instance_valid(first.steed):
		reply = PALM if first.captain else KNEE
	if p.person._flow and first.person._flow and first.person._prop=="spear" and first.person._flow.last_form in ["thrust","shaft"]:
		reply=PALM if first.striking<=PERFECT else PARRY
	if p.person._flow and first.person._flow and first._bare and p.wields == "":
		var incoming: String = first.person._flow.last_form
		if first.striking <= PERFECT:
			if incoming == "kick" and trained("sweep"):
				reply = ["hip_throw", .346, .661, 26., 1.5]
				var axis: Vector3 = ((first.global_position - p.global_position) * Vector3(1, 0, 1)).normalized()
				_does = {"stuns": 1.55, "sends": 2.63, "aside": true, "aim": axis.rotated(Vector3.UP, .374)}
			elif incoming in ["low_cross", "shovel", "short_hook", "folding_arm", "palm"]: reply = KNEE
			elif incoming in ["cross", "drive", "jab", "hook"]:
				reply = KNEE if counters % 2 else (PARRY if incoming == "hook" else PALM)
		elif incoming in ["jab", "folding_arm","kick"]: reply = PALM
	if reply == PALM and not trained("palm"):
		reply = KNEE if first._bare and first.striking <= PERFECT else PARRY
	# Parry all live weapons now. Only the chosen attacker takes the return
	# blow, and only when it connects. Defence can interrupt a queued attack.
	for g: Node3D in all:
		var perfect: bool = g.striking <= PERFECT
		best = best or perfect
		counters += 1
		g.deflected(perfect, Motion.RECEIVES[reply[0]] if g == first else "opened")
		if not (g.person._flow and g._bare): game.fx.spark(g.eye() + g.forward() * .55, .5)
		_scored(1)
	_countering = true
	_direction = Vector3.ZERO
	_swing(reply, first)
	_safe = _lands + (.287 if form in ["reap","leg_turn"] else .18)
	strain = maxf(0.0, strain - 0.3)
	if p.person._flow and first._bare: game.cues.grip(first.eye())
	else: game.cues.play("parry", first.eye())
	game.view.jolt(0.19)
	game.hit_pulse(1.10 if best else 0.75)
	game.ui.hud.tell(["", "Perfect counter" if best else "Counter", "Double counter", "Triple counter"][all.size()], false)


## Close by somebody and round to his back, where he can be taken hold of.
func _past(who: Node3D, way: Vector3) -> void:
	var p: Node3D = game.player
	var flat := (way * Vector3(1, 0, 1)).normalized()
	var to: Vector3 = who.global_position + flat * 1.05
	if not game.clear(p.chest(), to + Vector3(0, 1.0, 0)) or game.ray(to + Vector3(0, 0.9, 0), to - Vector3(0, 0.9, 0), 1).is_empty():
		_step = flat.cross(Vector3.UP)
		_step_left = DODGE
		return
	# Follow a quadratic arc using the normal physics step, so a wall or
	# an interruption stops the dodge and no delayed tween can take over.
	_past_from = p.global_position
	_past_by = who.global_position + flat.cross(Vector3.UP) * 1.65
	_past_to = to
	_step = flat
	_step_left = DODGE
	_round = DODGE + 0.10
	if who.has_method("lose_sight"): who.lose_sight(0.9)


func _evade(dt: float) -> void:
	var p: Node3D = game.player
	if _bolt_step:p.facing=_bolt_facing
	var step := _step * DASH * smoothstep(0.0, 0.25, _step_left) * dt
	if _round > 0.0:
		var t := smoothstep(0.0, DODGE - 0.05, DODGE - _step_left)
		var target := _past_from.lerp(_past_by, t).lerp(_past_by.lerp(_past_to, t), t)
		step = target - p.global_position
		step.y = 0.0
		step = step.limit_length(14.0 * dt)
		p.facing = atan2(_step.x, _step.z)
	var at: Vector3 = p.global_position + step
	if not game.ray(at + Vector3.UP * 0.5, at - Vector3.UP * 0.75, 1).is_empty():
		p.push = step / dt


func _threat() -> bool:
	for g: Node3D in game.around(game.player.global_position, 4.0):
		if after(g) and not g.using_bow(): return true
	return false


# -------------------------------------------------------------------- frame

## Before the player moves. What it leaves in `push` he goes by.
func tick(dt: float) -> void:
	var p: Node3D = game.player
	if not _falls.is_empty(): _landing_beats(dt)
	_since += dt
	_track_grip(dt)
	snatch.tick(self, dt)
	if locked or striking() or is_instance_valid(cue):
		_ground_until = game.state.elapsed + 0.55
	_reply_left = maxf(0.0, _reply_left - dt)
	if (busy() or _next) and (p.armed or p.gone or p.carrying or p.holding or p.doing != ""): _cancel()
	if _arc.live: _arc.sample(self)
	_swung += dt
	if _landing and _swung >= _touchdown:
		_landing = false
		if p.person._act == "flying": p.plant_step(true)
	_ran = 0.35 if p.running else maxf(0.0, _ran - dt)
	if not drill.is_empty() and p.global_position.distance_squared_to(drill.at) > 625.0:
		if drill.coin > 0: game.state.give("coin", drill.coin)
		drill = {}
		game.note("You left before the lesson was over.")
	if _shown > 0.0:
		if p.person._flow and striking() and KNIFE_FORMS.has(form):
			_shown = maxf(.119, _shown - dt)
		else: _shown -= dt
		if _shown <= 0.0 and p.wields != "knife": p.person.knife(false)
	if _both > 0.0:
		_both = 0.0 if p.wields != "sword" else _both - dt
		if _both <= 0.0: p.person.second(false)
	if _blow.is_empty() and _wait <= 0.0: _idle += dt
	var elapsed: float = game.state.elapsed
	if flow > 0 and elapsed - flow_at > COOLS: flow = 0
	var fighting: bool = on()
	if charge > 0 and elapsed - flow_at > 12.0 and not fighting: charge = 0
	if not blocking(): strain = maxf(0.0, strain - 0.14 * dt * game.training.wind())
	if not Book.is_armed(form): _smear(dt)
	if _swung >= _dust_at and _blow.is_empty():
		_dust_at = INF
		p.plant_step(true)
		game.fx.dust(p.global_position + Vector3.UP * .05, Vector3.UP, .6)
	if not is_instance_valid(foe): foe = null
	_look -= dt
	if _blow.is_empty() and (_look <= 0.0 or before != null and not hostile(before)):
		_look = 0.12
		before = foe if locked else (pick(4.5) if fighting and not p.armed and not p.running and not p.drawn else null)
		pressure = 0.0
		if before and not p.armed:
			for g: Node3D in game.around(p.global_position, 6.0):
				if g != before and after(g) and not g.using_bow(): pressure = minf(1.0, pressure + 0.6)
	if hostile(before) and p.doing == "" and not p.running:
		var way: Vector3 = before.global_position - p.global_position
		p.facing = atan2(-way.x, -way.z)
	if not is_instance_valid(last): last = null
	if not is_instance_valid(_whom): _whom = null
	_wait = maxf(0.0, _wait - dt)
	_safe = maxf(0.0, _safe - dt)
	_step_left = maxf(0.0, _step_left - dt)
	p.push = Vector3.ZERO
	if locked and (not hostile(foe) or foe.global_position.distance_squared_to(p.global_position) > (LOCK + 3.0) * (LOCK + 3.0) or p.armed or (p.doing != "" and p.doing != "take")):
		lock(p.doing == "" and not p.armed)
		fighting = on()
	if locked and not game.settings.of("fight_view"):
		var to: Vector3 = foe.eye() - Vector3(0, 0.35, 0) - p.eye()
		p.yaw = lerp_angle(p.yaw, atan2(-to.x, -to.z), 1.0 - exp(-9.0 * dt))
		p.pitch = lerpf(p.pitch, clampf(atan2(to.y + 0.35, sqrt(to.x * to.x + to.z * to.z) + 2.5) - 0.06, -0.35, 0.35), 1.0 - exp(-6.0 * dt))
	var long_wield: bool = LONG_WIELDS.has(p.wields)
	var guard_up := fighting
	if p.person._flow:
		# A KO may take the only nearby target out of the focus list.
		# Keep the measuring hand up for the next entry.
		guard_up = guard_up or (flow > 0 and _since < 1.23) or (game.sparring and game._pairs_left > 0)
	# With a blade in hand "idle" is a stroll, so the guard has to last as long as with fists.
	if long_wield and p.doing == "" and not p.drawn: p.person.pose("ready" if guard_up else "idle")
	if p.laden():
		p.person.raise("box")
		p.person.look_at_point(null)
		return
	p.person.raise("" if long_wield or p.armed or p.carrying or p.holding or p.doing != "" else ("block" if blocking() else ("fists" if guard_up else "")))
	p.person.look_at_point(foe.eye() if locked else null)
	_round = maxf(0.0, _round - dt)
	# Launch the buffered reply as the outside foot catches our weight.
	# Vaults still have to clear the other body before turning back.
	if _next and _round <= 0.0 and _step_left > 0.0 and _step_left <= 0.12 and (reply_to() or _bolt_step): _step_left = 0.0
	if _step_left <= .0: _bolt_step = false
	if _step_left > 0.0:
		_evade(dt)
		return
	if _pass_age >= 0.0 and _blow.is_empty():
		if _next and _wait <= 0.0: _pass_age = -1.0
		else:
			_run_past(dt)
			return
	if _next and _blow.is_empty(): _wind_into_next(dt)
	if _next and _wait <= 0.0 and _blow.is_empty() and _getting_up(last):
		# Redirect immediately to an available opponent. In a duel keep
		# the buffered button for the first upright beat after the fall.
		if _target(1.45 + (LEAP if flow >= FREE else LUNGE), _next_direction) == null and _swung < .799:
			return
	if _next and _wait <= 0.0 and _blow.is_empty():
		_next = false
		_direction = _next_direction
		if _next_heavy == "E":
			if hostile(_whom) and _whom.staggered > 0.0 and p.global_position.distance_squared_to(_whom.global_position) <= 10.24:
				finish(_whom, game.blade())
		else:
			_go(_next_heavy, _early and flow >= 2)
			if _tail != "" and not _blow.is_empty():
				_next = true
				_next_heavy = _tail
				_next_direction = _tail_direction
				_early = false
			_tail = ""
	if not _blow.is_empty():
		_approach(dt)
	elif _round > 0.0 or pivoting(): return
	elif hostile(before) and p.doing == "" and not p.armed:
		var off := Vector3(p.global_position.x - before.global_position.x, 0.0, p.global_position.z - before.global_position.z)
		# Whoever walks at him comes to stand before him, and not inside him.
		var goes := Basis(Vector3.UP, p.yaw) * Vector3(p.wish.x, 0, p.wish.y)
		if goes.length_squared() >= 0.04 and goes.dot(-off) <= 0.0: return
		if p.person._flow and clinched(): return
		var off_l2: float = off.x * off.x + off.z * off.z
		if _swung > 0.115 and off_l2 < (ROOM - 0.1) * (ROOM - 0.1) and off_l2 > 0.0025: p.push = off * (1.6 / sqrt(off_l2))


## A turning weapon is drawn after the body has taken its new pose. From the
## physics tick the arc would trail a whole frame behind the steel.
func _process(dt: float) -> void:
	if game.player and Book.is_armed(form): _smear(dt)


## The part of a turning weapon that leaves light behind it: the last quarter.
const BAND := .76
var _held_was := Vector3.ZERO


func _smear(dt: float) -> void:
	if DisplayServer.get_name() == "headless": return
	var p: Node3D = game.player
	var long_arc: bool = Book.is_armed(form)
	var lead := _duration * .84 if long_arc else 0.11
	var drawn: bool = not _blow.is_empty() and _lands < lead or _blow.is_empty() and _swung < _follow and not _streak._edge.is_empty()
	if not drawn: _edge_was = Vector3.ZERO
	if drawn and long_arc and p.person._flow:
		# A full turn covers a hand's breadth of degrees in every frame. Fill
		# the arc between two of them, or it is seen as a row of slats.
		var held: Vector3 = p.person.limb("R Hand")
		var edge: Vector3 = p.person._flow.contact("R Hand") - held
		if _edge_was != Vector3.ZERO and _edge_was.angle_to(edge) < 2.6:
			# Three degrees to a piece, so that its outer line is round.
			var pieces := clampi(ceili(_edge_was.angle_to(edge) / .055), 2, 14)
			for k in range(1, pieces):
				var u := float(k) / pieces
				var part: Vector3 = _edge_was.slerp(edge, u)
				var hand: Vector3 = _held_was.lerp(held, u)
				_streak.add(hand + part * BAND, hand + part)
		_streak.add(held + edge * BAND, held + edge)
		_held_was = held
		_edge_was = edge
	elif drawn:
		var limb: String = _feel[2] if not _blow.is_empty() else _limb
		var hand: Vector3 = p.person._flow.contact(limb) if p.person._flow else p.person.limb(limb)
		var from: Vector3 = p.chest() if not limb.ends_with("Foot") else p.global_position + Vector3(0, 0.9, 0)
		var along := (hand - from).normalized()
		var long: float = 0.24 if _shown > 0.0 else float(SMEAR_LEN.get(p.wields, 0.07))
		if p.person._flow:
			if form in Book.STEEL: _streak.add(p.person.limb(limb).lerp(hand, .58), hand)
			elif not (form in Book.TRAPS) and not NO_SMEAR_FORMS.has(form): _streak.add(hand - along * .058, hand + along * .036)
		else: _streak.add(hand - along * .07, hand + along * long)
	_streak.tick(dt, Color(0.80, 0.90, 1.0, 0.56 if long_arc else 0.42) if p.wields != "" else Color(1.0, 0.94, 0.84, 0.22))


var absorbed := false


## A blow at the player. How much of it gets through, 0 to 1.
func takes(from: Vector3, red := false) -> float:
	absorbed = false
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
	if strain < 1.0:
		absorbed = true
		return 0.2
	strain = 0.0
	_wait = 1.2
	_next = false
	_drop_pivot()
	lock(false)
	p.person.act("hit")
	game.ui.hud.tell("Your guard is broken")
	return 0.7
