extends "res://game/people/melee.gd"
## A passerby keeps the same body, face and identity when a quarrel starts.
## Only actual participants are eligible for combo targeting.

var drinking := 0  # The company they came with. Zero for a sober pedestrian.


func full_grit() -> float:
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
	if gap > 1.34 or not game.clear(eye(), p.chest()):
		if gap < 4.0 and _circle(): return
		if not walking() or bound_for().distance_to(p.global_position) > 0.8:
			go(p.global_position, 3.45 if drinking else 3.9, true)
		return
	plant()
	if _reload <= 0.0 and _my_turn(): _begin_blow(gap)
	elif gap > 0.9: _circle()


func struck_by_hand(harm: float, heavy: bool, sharp: bool, push: Vector3) -> String:
	if not is_in_group("brawlers"): return "down"  # A fleeing thief.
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
