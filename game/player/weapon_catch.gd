extends RefCounted
## A caught wrist can offer the *one* weapon that just left it. The guard
## owns it until the E input. A late press leaves ordinary spoils intact.
const Spoils := preload("res://game/people/spoils.gd")
const WINDOW := .49
var item := ""
var source: Node3D
var body: RigidBody3D
var handle: MeshInstance3D
var left := .0
var from_hold := false
var _grace := .0

func recovering() -> bool:
	return _grace > .0

func clear() -> void:
	from_hold = false
	item = ""
	source = null
	body = null
	handle = null
	left = .0

func offer(fight: Node, guard: Node3D, kind: String, front_hold := false) -> void:
	clear()
	if kind not in ["sword","spear"] or fight._next or fight._countering: return
	if not fight.game.missions.needs_lesson(kind).is_empty(): return
	if guard.weapon_taken or fight.game.in_hand() != "": return
	if not (front_hold or fight.clinched()): return
	if not is_instance_valid(guard.person.dropped) or not guard.person.dropped is RigidBody3D: return
	body = guard.person.dropped
	for child: Node in body.get_children():
		if child is MeshInstance3D:
			handle = child
			break
	if not is_instance_valid(handle):
		clear()
		return
	from_hold = front_hold
	source = guard
	item = kind
	left = WINDOW
	# The wrist turns the hilt up between both torsos. Keep the spear
	# close to vertical. If ignored the original physics body falls free.
	var hand: Vector3 = fight.game.player.person.limb("R Hand")
	var across := (hand - handle.global_position) * Vector3(1,0,1)
	body.linear_velocity = across.limit_length(.39) * 2.05 + Vector3.UP * 1.59
	body.angular_velocity *= .24 if item == "spear" else .41

func ready(fight: Node) -> bool:
	if left <= 0.0 or not is_instance_valid(source) or not is_instance_valid(body) or not is_instance_valid(handle): return false
	if fight._next: return false
	if from_hold:
		if fight.game.reach.grab.who != source or fight.game.player.holding != source or fight.game.player.doing != "": return false
	elif not fight.clinched() or fight._caught != source or not fight.able(): return false
	if body.is_queued_for_deletion() or source.is_queued_for_deletion() or source.weapon_taken or not source._bare: return false
	if source.person.dropped != body or not source.up(): return false
	var game: Node3D = fight.game
	return game.in_hand() == "" and game.riding.on == null and not game.player.gone and game.player.person.limb("R Hand").distance_to(handle.global_position) <= 1.85

func tick(fight: Node, dt: float) -> void:
	_grace = maxf(.0, _grace - dt)
	if left <= 0.0: return
	left = maxf(0.0, left - dt)
	if not ready(fight):
		if left <= .0 and not from_hold and fight.clinched() and fight._caught == source:
			# A slightly late catch should never turn into a kill.
			_grace = maxf(_grace, fight._grip_left)
		clear()

func take(fight: Node) -> bool:
	if not ready(fight): return false
	var game: Node3D = fight.game
	var p: Node3D = game.player
	var guard := source
	var weapon := item
	var from := handle.global_transform
	# Clear the offer before applying rewards or calling any inventory
	# hooks. A second E event can never grant another copy.
	body.hide()
	body.queue_free()
	guard.person.dropped = null
	guard.weapon_taken = true
	var loot := Spoils.of(guard)
	loot.erase("sword")
	loot.erase("spear")
	if from_hold:
		# The prisoner is facing out. Release the collar, giving the rear
		# hand room to take the weapon. No harm or combo point for a hold.
		game.reach.grab.lost()
		guard.person.release_collar()
		guard.jump_to(guard.global_position)
		guard._know(p.global_position)
		guard.turn_to(guard.Mind.HUNT)
		guard.staggered = maxf(guard.staggered, .81)
		guard._shove = p.forward() * 3.46
		guard.person.reel(p.forward(), .6, "body")
	clear()
	# A double tap to take a blade must not also execute its owner.
	_grace = .32
	if p.person._flow: p.person._flow.separate()
	fight._cancel()
	fight._wait = .113
	fight._since = .0
	if not game.sparring or not game.state.has(weapon): game.state.give(weapon, 1)
	game.equip(weapon)
	if guard.has_meta("partner"): game.yard.caught(guard,weapon)
	p.person.catch_weapon(from)
	fight.flow_at = game.state.elapsed
	game.ui.hud.tell("Caught the " + weapon, false)
	return true
