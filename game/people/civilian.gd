extends "res://game/people/melee.gd"
## A passerby keeps the same body, face and identity when a quarrel starts.
## Only actual participants are eligible for combo targeting.

# Only a designated practice partner brings a loaned weapon.
var weapon_taken := false

func lose_weapon() -> bool:
	if not has_meta("partner") or game.yard.topic != "catch" or _bare or not up() or weapon_taken or person._prop != "spear": return false
	var away_from: Vector3 = ((global_position - game.player.global_position) * FLAT).normalized()
	var side := Vector3.UP.cross(away_from)
	if side.dot(person.limb("R Hand") - global_position) < 0: side = -side
	person.yield_weapon(side + away_from*.27, game.cues.play)
	_bare = true
	person.raise("fists")
	return true


var drinking := 0  # The company they came with. Zero for a sober pedestrian.


func full_grit() -> float:
	if game and game.sparring: return 560.0 if game._duel else 212.0
	return 58.0 if drinking != 0 else 72.0


func join_brawl(delay: float) -> void:
	add_to_group("brawlers")
	plant()
	busy = 0.0
	seen = true
	passed = -9.0
	grit = full_grit()
	_reload = delay
	think_time = 0.0
	pose("idle")
	person.raise("fists")


func leave_brawl() -> void:
	remove_from_group("brawlers")
	seen = false
	striking = -1.0
	_swing_span = 0.0
	_miss_left = 0.0
	_sidestepping = false
	red = false
	sway = 0.0
	staggered = 0.0
	person.raise("")
	watch_point(null)
	face(null)
	halt()


func box(dt: float) -> void:
	if has_meta("partner"):
		game.yard.box(self, dt)
		return
	advance_blow(dt)
	think_time += dt
	if think_time < 0.10: return
	var step := think_time
	think_time = 0.0
	_reload = maxf(0.0, _reload - step)
	staggered = maxf(0.0, staggered - step)
	if held_by or busy > 0.0 or staggered > 0.0 or striking >= 0.0 or _miss_left > 0.0: return
	var p: Node3D = game.player
	seen = true
	face(p.global_position)
	if game.fight.approaching(self):
		plant()
		return
	if _sidestepping:
		if game.state.elapsed < _flank_until and walking(): return
		plant()
	var gap := global_position.distance_to(p.global_position)
	if person._flow:
		person._flow.opponent = p.person
		# Idle fighters keep their guards up and work around the outside.
		# Only the committed attacker makes a striking preparation.
		if gap < 2.23 and game.watch.melee_until > game.state.elapsed + .254 and _circle(): return
	if gap > (HAND_STEP if person._flow else 1.34) or not game.clear(eye(), p.chest()):
		if gap < 4.0 and _circle(): return
		if not walking() or bound_for().distance_to(p.global_position) > 0.8:
			go(p.global_position, 3.45 if drinking else 3.9, true)
		return
	plant()
	if _reload <= 0.0 and _my_turn(): _begin_blow(gap)
	elif gap > 0.9: _circle()


func struck_by_hand(harm: float, heavy: bool, sharp: bool, push: Vector3) -> String:
	if not is_in_group("brawlers"): return "down"  # A fleeing thief.
	if has_meta("partner"): harm = 0.0
	game.brawls.contact(self, sharp)
	grit -= harm
	hurt_at = game.state.elapsed
	grab_after = hurt_at + 0.4
	if grit <= 0.0: return "down"
	_shove = push * (2.3 if heavy else 0.9)
	if not red or heavy or sharp:
		striking = -1.0
		_reload = 0.8 if heavy else 0.48
		busy = 0.28
	return "hit"


func counter_hit(way: Vector3) -> String:
	return struck_by_hand(26.0, true, false, way)
