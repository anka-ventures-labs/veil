extends CharacterBody3D
## The player's body. Walks with some weight, climbs what a fit man can climb,
## and knows what it is busy with. What the hands do is in reach.gd, what the
## eyes see in view.gd, and the rifle in rifle.gd.

const Senses := preload("res://game/watch/senses.gd")

const LAYER := 4
const GRAVITY := 12.0
const JUMP := 4.7
## An edge he can pull himself onto, and one that takes a run at the wall.
## Seconds that he can run for. Everybody else has half of it: walker.gd.
const RUNS := 22.0
const REACH_UP := 2.25
const SCRAMBLE := 2.95
## A sill or a step is walked up, not jumped. The highest here is 0.55 m.
const STEP := 0.6
## The longest rope anybody carries, and the least wall that is worth it.
const ROPE := 19.5
const WORTH := 2.4
const STAND := 1.78
const LOW := 1.15
const PACE := {"walk": 3.0, "run": 6.0, "crouch": 1.7, "aim": 1.0, "carry": 1.45, "wade": 1.5, "hold": 0.9}
## A drop is felt from this speed on, about three metres.
const HARD := 8.7

signal struck(from: Vector3)
signal fell

var game: Node3D
var person: Node3D
var yaw := 0.0
var pitch := -0.1
var armed := false
var scoped := false
var crouched := false
var running := false
var hidden := false
var hiding_at := Vector3.ZERO
var _hide_from := Vector3.INF
## Taken by the watch, or out of the story.
var gone := false
## Hands on someone.
var taking := false
var carrying: Node3D
## Someone alive, with an arm round his neck. See grab.gd.
var holding: Node3D
## What the whole body is busy with: ladder, mantle, dress, take, sit, pray, sweep, hide.
var doing := ""
const Hook := preload("res://game/player/rope.gd")
var _hook: MeshInstance3D
var stamina := 1.0
## How much the last hit took, before the plates.
var hurt_by := 0.0
var winded := false
## Kept by rifle.gd, which has the lungs.
var breath := 1.0
## Whose words they are, below the picture.
var title := "You"
var holding_breath := false
## What the hands hold that is no gun: "", knife, sword, spear or crossbow.
var wields := "": set = _wield
var knife: bool: get = _has_knife
## The crossbow is at the shoulder.
var drawn := false
## Set by fight.gd: a step in or aside, and which way the body looks for it.
var push := Vector3.ZERO
var facing := INF
var lean := 0.0
## Where the legs are told to go, -1 to 1 right and back. Scripts may drive.
var wish := Vector2.ZERO
var puppet := false
var want_run := false
var want_lean := 0.0

var _shape := CollisionShape3D.new()
var _capsule := CapsuleShape3D.new()
var _walked := 0.0
var _fall := 0.0
var _mantle := {}
## Which way the body looks while the view goes round it, or INF for free.
var heading := INF
var _goal := {}
var _stood := Vector3.ZERO
var _ladder := {}
var _until := 0.0
var _then: Callable
var _was_floor := true
var _look := Vector3.ZERO
## Metres that the eye has yet to come up after a step.
var _behind := 0.0
var _room_probe := CapsuleShape3D.new()
var _room_ask := PhysicsShapeQueryParameters3D.new()
var _step_col := KinematicCollision3D.new()
var _tower_world: Node3D
var _tower_pos := PackedVector3Array()

const _ABOVE_DOING := {"": true, "take": true, "reach": true, "busy": true, "step": true}


func setup(of: Node3D) -> void:
	game = of
	name = "Player"
	collision_layer = LAYER
	# Walls, and horses: riding/steed.gd.
	collision_mask = 1 | 16
	floor_max_angle = deg_to_rad(48)
	floor_snap_length = 0.35
	_capsule.radius = 0.3
	_shape.shape = _capsule
	add_child(_shape)
	_size(STAND)
	_room_probe.radius = 0.27
	_room_ask.shape = _room_probe
	_room_ask.collision_mask = 1
	dress(game.state.worn)


func _wield(what: String) -> void:
	if what == wields: return
	wields = what
	drawn = false
	if person == null: return
	person.knife(what == "knife")
	person.hold(what if what != "knife" else "")
	if not holding: person.pose("idle")


func _has_knife() -> bool:
	return wields == "knife"


## A blow or a bolt from somebody, which may be blocked or stepped out of.
func struck_at(amount: float, from: Vector3, red := false, brawl := false, zone := "") -> bool:
	var much: float = game.fight.takes(from, red)
	if much <= 0.0: return false
	# The same decision owns the damage, animation and sound. Breaking
	# through a tired guard (.7) must still read as a clean hit.
	var guarded: bool = zone != "" and game.fight.absorbed
	hurt(amount * much, from, brawl, "guard" if guarded else zone)
	return true


func dress(clothes: String) -> void:
	if person == null:
		person = game.make_person("player", 1)
		add_child(person)
	game.dress_tang(person, game.story.goods.clothes[clothes].wear)


func eye() -> Vector3:
	var side := Basis(Vector3.UP, yaw).x * lean * 0.45
	return global_position + Vector3(0, (1.02 if low() else 1.62) - _behind, 0) + side - Vector3(0, absf(lean) * 0.08, 0)


func chest() -> Vector3:
	return global_position + Vector3(0, 0.7 if low() else 1.2, 0)


func low() -> bool:
	return crouched or doing == "sit" or doing == "pray" or doing == "hide"


## His hands are free, on his feet or in the saddle.
func able() -> bool:
	return doing == "" or doing == "ride"


func speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


func forward() -> Vector3:
	return Basis(Vector3.UP, yaw) * Vector3.FORWARD


## With a chest in his arms.
func laden() -> bool:
	return not game.chests.borne.is_empty()


func in_water() -> bool:
	return global_position.y < -0.9


func on_lookout() -> bool:
	return _by_tower(global_position)


func _by_tower(at: Vector3) -> bool:
	if _tower_world != game.world:
		_tower_world = game.world
		_tower_pos.clear()
		for p: Dictionary in game.world.places("lookout"):
			_tower_pos.append(p.at)
	for tp: Vector3 in _tower_pos:
		if absf(tp.x - at.x) < 4.2 and absf(tp.z - at.z) < 4.2: return true
	return false


## A watchtower has one way up, its ladder, and whoever holds that holds the
## tower. Its legs, braces and rails cannot be climbed from below, nor hooked.
func only_by_ladder(from: Vector3, to: Vector3) -> bool:
	return to.y - from.y > 0.4 and game.over(to) > 1.0 and _by_tower(to) and not (game.over(from) > 6.0 and _by_tower(from))


func _size(tall: float) -> void:
	_capsule.height = tall
	_shape.position.y = tall * 0.5


# ------------------------------------------------------------------- wishes

func read_input() -> void:
	if puppet: return
	wish = Input.get_vector("left", "right", "forward", "back")
	# In the scope the same button holds his breath, always for as long as it is held.
	if scoped or game.settings.of("hold_run"): want_run = Input.is_action_pressed("run")
	elif Input.is_action_just_pressed("run"): want_run = not want_run
	if wish == Vector2.ZERO and not scoped and not game.settings.of("hold_run"): want_run = false
	want_lean = 0.0
	if scoped: want_lean = Input.get_axis("lean_left", "lean_right")
	if game.settings.of("hold_crouch"): crouch(Input.is_action_pressed("crouch"))


func crouch(on: bool) -> void:
	if on == crouched or doing != "" or on and holding: return
	if not on and not _room(global_position, STAND): return
	crouched = on
	_size(LOW if on else STAND)


func jump() -> void:
	if doing in ["sit", "pray", "sweep", "hide"]:
		stop_doing()
		return
	if holding:
		game.reach.grab.let_go()
		return
	if doing != "" or carrying or laden(): return
	if game.fight.dodge(): return
	if try_mantle(): return
	if is_on_floor() and stamina > 0.05:
		crouch(false)
		if crouched: return
		velocity.y = JUMP
		stamina -= 0.06 / game.training.wind()


## Busy with something for a while. `after` runs if nothing breaks it off.
func begin(what: String, seconds: float, after := Callable()) -> void:
	doing = what
	_until = seconds
	_then = after


func stop_doing() -> void:
	var was := doing
	doing = ""
	_then = Callable()
	taking = false
	if was == "hide":
		hidden = false
		person.visible = true
		global_position = _unhide_at()
		_hide_from = Vector3.INF
	person.pose("idle")
	person.rung_from = INF
	var was_heading := heading
	heading = INF
	# Up from a seat, and a step before it: he does not stand in the bench.
	if was == "sit" and was_heading != INF:
		var out := global_position + Basis(Vector3.UP, was_heading) * Vector3(0, 0, -0.55)
		step_to(out if _room(out + Vector3(0, 0.03, 0), STAND) else _stood, was_heading, Callable())


# ---------------------------------------------------------- the last step

## To the very spot where a thing is used, turned as it wants him, and only then
## does what he came for. Whatever is sat on, climbed, searched or prayed at
## goes through here, or he does it in the air beside it.
func step_to(at: Vector3, to_yaw: float, after: Callable, how := "") -> void:
	if doing == "step": return
	velocity = Vector3.ZERO
	_goal = {"from": global_position, "to": at, "yaw": to_yaw, "time": 0.0, "length": clampf(global_position.distance_to(at) / 2.6, 0.12, 1.0), "after": after, "how": how}
	doing = "step"
	heading = to_yaw
	if how != "": person.pose(how)


func _on_step(dt: float) -> void:
	_goal.time += dt
	var k := clampf(float(_goal.time) / float(_goal.length), 0.0, 1.0)
	var way: Vector3 = _goal.to - _goal.from
	global_position = (_goal.from as Vector3).lerp(_goal.to, k)
	var flat := Vector3(way.x, 0, way.z) / float(_goal.length)
	# He walks there facing where he goes, and turns at the end.
	velocity = flat if flat.length() > 0.5 and _goal.how == "" else Vector3.ZERO
	heading = atan2(-flat.x, -flat.z) if velocity != Vector3.ZERO and k < 0.55 else float(_goal.yaw)
	if k < 1.0: return
	velocity = Vector3.ZERO
	heading = _goal.yaw
	doing = ""
	var after: Callable = _goal.after
	if after.is_valid(): after.call()
	if doing == "": heading = INF


## Sits, kneels or sweeps there, `to_yaw` the way he looks.
func settle(what: String, how: String, at: Vector3, to_yaw: float) -> void:
	armed = false
	wields = ""
	crouch(false)
	_stood = global_position
	step_to(at, to_yaw, func() -> void:
		begin(what, -1.0)
		heading = to_yaw
		person.pose(how))


# -------------------------------------------------------------------- frame

func tick(dt: float) -> void:
	read_input()
	if doing == "ride":
		game.riding.ride(dt)
		return
	var wading := in_water()
	lean = move_toward(lean, want_lean if _lean_room() else 0.0, dt * 5.0)
	match doing:
		"step": _on_step(dt)
		"ladder": _on_ladder(dt)
		"mantle": _on_mantle(dt)
		"": _on_foot(dt, wading)
		_:
			velocity = Vector3.ZERO
			if _until > 0.0:
				_until -= dt
				if _until <= 0.0:
					var after := _then
					# A timed change of clothes can finish without climbing out.
					# If he leaves cover early stop_doing cancels the change.
					if doing=="hide": _then = Callable()
					else: stop_doing()
					if after: after.call()
			elif wish.length() > 0.5 and doing in ["sit", "pray", "sweep"]: stop_doing()
	_keep_above()
	if carrying: _haul()
	_show(dt)


## The height of what one stands on there, looked for near a height.
func ground_at(at: Vector3, near: float) -> float:
	var hit: Dictionary = game.ray(Vector3(at.x, near + 1.1, at.z), Vector3(at.x, near - 1.1, at.z), 1)
	return hit.position.y if hit and hit.normal.y > 0.35 else near


## Over the ground to a spot, up and down with it. A straight line would go
## through the ridge of a roof.
func slide_to(to: Vector3, seconds: float) -> void:
	var from := global_position
	var high := [from.y]
	create_tween().tween_method(func(k: float) -> void:
		var at := from.lerp(to, k)
		high[0] = ground_at(at, high[0])
		global_position = Vector3(at.x, high[0] + 0.02, at.z), 0.0, 1.0, seconds)


## Whatever moved him, he does not come through what he stood on: where his chest
## was over a floor or a roof a moment ago and he is below it now, he is put back.
var _above := Vector3.INF


func _keep_above() -> void:
	var was := _above
	_above = global_position
	if was == Vector3.INF or not _ABOVE_DOING.has(doing) or global_position.y >= was.y or was.distance_squared_to(global_position) > 6.25: return
	var hit: Dictionary = game.ray(was + Vector3(0, 0.9, 0), global_position + Vector3(0, 0.25, 0), 1)
	if hit.is_empty() or hit.normal.y < 0.35 or hit.position.y < global_position.y + 0.25: return
	global_position.y = hit.position.y + 0.03
	velocity.y = 0.0
	_fall = 0.0
	_above = global_position


func _on_foot(dt: float, wading: bool) -> void:
	var go := wish.limit_length(1.0)
	# While the sleeve is in hand, movement chooses where to send him.
	# Walking and accelerating here can separate the two bodies before F.
	var combat_step: bool = game.fight.busy() or game.fight.pivoting() or game.fight.clinched()
	if combat_step: go = Vector2.ZERO
	running = want_run and go.length() > 0.6 and not crouched and not scoped and not carrying and not holding and not laden() and not winded and go.y < 0.35 and not wading and not game.fight.locked
	stamina = clampf(stamina + (-dt / (RUNS * game.training.wind()) if running else dt / 9.0 * game.healing.stamina_rate()), 0.0, 1.0)
	# Out of breath he walks until a third of it is back.
	if stamina <= 0.0: winded = true
	elif stamina > 0.34: winded = false
	var pace: float = PACE.walk
	if running: pace = PACE.run
	elif carrying or laden(): pace = PACE.carry
	elif holding: pace = PACE.hold
	elif scoped: pace = PACE.aim
	elif drawn: pace = PACE.crouch
	elif crouched: pace = PACE.crouch
	# Among people who go the same way he keeps step with them.
	elif game.disguise.company > 0.5: pace = clampf(game.disguise.company * 1.1, 1.0, pace)
	if wading: pace = minf(pace, PACE.wade)
	var goal := Basis(Vector3.UP, yaw) * Vector3(go.x, 0, go.y) * pace
	if push != Vector3.ZERO: goal = push
	var floor_ := is_on_floor()
	# A body gathers speed slower than it stops, and hardly steers in the air.
	var grip := 1.6 if not floor_ else (9.0 if goal.length() > speed() else 14.0)
	if push != Vector3.ZERO: grip = 90.0
	var flat := Vector3(velocity.x, 0, velocity.z).move_toward(goal, grip * dt * maxf(1.0, pace * 0.45))
	# A strike plans each step including acceleration and braking. Applying
	# locomotion inertia again would slide past the foot plant on a switch.
	if combat_step and floor_: flat = push
	velocity.x = flat.x
	velocity.z = flat.z
	if not floor_:
		velocity.y -= GRAVITY * dt
		_fall = minf(_fall, velocity.y)
		if go.y < -0.3 and not puppet and Input.is_action_pressed("jump"): try_mantle()
		if doing != "": return
	if floor_ and goal.length() > 0.3 and not combat_step: _step_up(goal.normalized())
	_behind = move_toward(_behind, 0.0, dt * maxf(1.6, _behind * 9.0))
	move_and_slide()
	if is_on_floor() and not _was_floor: _land()
	_was_floor = is_on_floor()
	if _was_floor:
		_fall = 0.0
		# A lunging or airborne attack has an authored landing. Counting
		# root travel here would play several running steps in midair.
		if game.fight.striking() or game.fight.pivoting(): _walked = 0.0
		else: _walked += speed() * dt
		if _walked > (0.95 if running else (0.62 if crouched else 0.74)):
			_walked = 0.0
			_step()
	if global_position.y < -8.0: global_position = game.ways.nearest(global_position) + Vector3(0, 0.3, 0)


## Something low is in the way, and there is room on top of it: up onto it.
func _step_up(dir: Vector3) -> void:
	var here := global_transform
	if not test_move(here, dir * 0.06): return
	var up := Vector3.UP * STEP
	if test_move(here, up): return
	var over := here.translated(up)
	# As short a step as will stand. On a bare edge the round foot slides off.
	for far: float in [0.16, 0.3]:
		if test_move(over, dir * far): return
		if not test_move(over.translated(dir * far), -up, _step_col): return
		var rise := STEP - _step_col.get_travel().length()
		if rise < 0.04: return
		if _step_col.get_normal().y < 0.62: continue
		global_position += dir * far + Vector3(0, rise, 0)
		_behind += rise
		return


func plant_step(landing: bool) -> void:
	if gone or not is_on_floor(): return
	# The swing already alerted nearby guards. Only a separate landing
	# should be heard twice, or a short step spoils a surprise attack.
	_step(landing)
	if landing: game.cues.play("land_low", global_position)


func _step(alert := true) -> void:
	var surface := "water" if in_water() else str(game.world.surface_at(global_position))
	if alert: game.watch.noise(global_position, Senses.step(surface, speed(), crouched), "step")
	var cue := "step_" + (surface if surface in ["stone", "earth", "wood", "tile", "water"] else "stone")
	if surface == "tile" and running and randf() < 0.08: game.cues.play("tile_slip", global_position)
	game.cues.play(cue, global_position, 14.0 if crouched else (0.0 if running else 6.0))


func _land() -> void:
	var hard := -_fall
	if hard < 3.0: return
	game.watch.noise(global_position, clampf(hard * 1.6, 4.0, 24.0), "land")
	if in_water():
		game.cues.play("splash", global_position)
		return
	game.cues.play("land_low" if hard < 4.5 else ("land_mid" if hard < HARD else "land_high"), global_position)
	if game.fx: game.fx.dust(global_position, Vector3.UP, 0.5)
	for m: Dictionary in game.marks.of("hide"):
		if m.at.distance_to(global_position) < 2.0: return
	if hard > HARD: hurt((hard - HARD) * 9.0 * (0.7 if crouched else 1.0), Vector3.INF)


# ------------------------------------------------------------------ climbing

## Looks for an edge ahead that the hands can reach, and room on it.
func try_mantle() -> bool:
	var dir := forward()
	if wish.length() > 0.3: dir = (Basis(Vector3.UP, yaw) * Vector3(wish.x, 0, wish.y)).normalized()
	var feet := global_position
	for off: float in [0.6, 0.8, 1.05, 1.3]:
		var over := feet + dir * off
		var hit: Dictionary = game.ray(over + Vector3(0, SCRAMBLE + 0.35, 0), over + Vector3(0, 0.45, 0), 1)
		if not hit or hit.normal.y < 0.7: continue
		var rise: float = hit.position.y - feet.y
		if rise < 0.45 or rise > SCRAMBLE or (rise > REACH_UP and stamina < 0.3): continue
		var on: Vector3 = hit.position + Vector3(0, 0.03, 0)
		if only_by_ladder(feet, on) or not _free_way(feet, on): continue
		var low_only := not _room(on, STAND)
		if low_only and not _room(on, LOW): continue
		_mantle = {"from": feet, "to": on, "time": 0.0, "length": 0.28 + rise * (0.36 if rise <= REACH_UP else 0.48), "low": low_only}
		doing = "mantle"
		velocity = Vector3.ZERO
		_fall = 0.0
		stamina = maxf(0.0, stamina - (0.05 if rise <= REACH_UP else 0.3) / game.training.wind())
		person.act("mantle")
		game.cues.play("climb", feet)
		game.watch.noise(feet, 3.5 if rise <= REACH_UP else 6.0, "climb")
		return true
	return false


func _on_mantle(dt: float) -> void:
	_mantle.time += dt
	var k: float = clampf(_mantle.time / _mantle.length, 0.0, 1.0)
	var up := smoothstep(0.0, 0.72, k)
	var over := smoothstep(0.55, 1.0, k)
	var from: Vector3 = _mantle.from
	var to: Vector3 = _mantle.to
	global_position = Vector3(lerpf(from.x, to.x, over), lerpf(from.y, to.y, up), lerpf(from.z, to.z, over))
	if k < 1.0: return
	doing = ""
	heading = INF
	if _mantle.low and not crouched:
		crouched = true
		_size(LOW)


func _room(at: Vector3, tall: float) -> bool:
	_room_probe.height = tall - 0.12
	_room_ask.transform = Transform3D(Basis.IDENTITY, at + Vector3(0, tall * 0.5 + 0.06, 0))
	return get_world_3d().direct_space_state.intersect_shape(_room_ask, 1).is_empty()


## Is there nothing over his head all the way up from `from` to the height of
## `on`, and nothing in the way from there to it? Asked at both shoulders too.
## `over` metres more may be climbed first, for a parapet before the landing.
func _free_way(from: Vector3, on: Vector3, over := 0.0) -> bool:
	var way := (on - from) * Vector3(1, 0, 1)
	var side := way.normalized().cross(Vector3.UP) * 0.22 if way.length() > 0.05 else Vector3(0.22, 0, 0)
	var more := 0.0
	while more <= over:
		var high := on.y - from.y + 1.0 + more
		var free := true
		for off: Vector3 in [Vector3.ZERO, side, -side]:
			var a := from + off + Vector3(0, high, 0)
			var b := on + off + Vector3(0, 1.0 + more, 0)
			free = free and game.clear(from + off + Vector3(0, 0.9, 0), a) and game.clear(a, b) and game.clear(b, on + off + Vector3(0, 0.6, 0))
		if free: return true
		more += 0.8
	return false


## Where a rope with a hook would hold: a ladder that is there for one climb.
## Up a house, wall or tower in front of him, or down from the edge he stands at.
func rope() -> Dictionary:
	if not is_on_floor() or doing != "" or carrying or holding: return {}
	var dir := forward()
	var feet := global_position
	# Standing directly under a low ceiling or vault: no room to swing a hook overhead.
	var can_up: bool = game.clear(feet + Vector3(0, 0.9, 0), feet + Vector3(0, 4.0, 0))
	if can_up:
		var wall: Dictionary = game.ray(feet + Vector3(0, 1.3, 0), feet + Vector3(0, 1.3, 0) + dir * 3.2, 1)
		if wall and absf(wall.normal.y) < 0.3:
			var out := Vector3(wall.normal.x, 0, wall.normal.z).normalized()
			# Try right by the wall first, then slightly farther back to clear overhanging eaves.
			for standoff: float in [0.35, 1.0, 1.6]:
				var foot := Vector3(wall.position.x, feet.y, wall.position.z) + out * standoff
				if standoff > 0.4 and (not game.clear(feet + Vector3(0, 0.9, 0), foot + Vector3(0, 0.9, 0)) or not _room(foot + Vector3(0, 0.05, 0), STAND)): continue
				for off: float in [0.5, 0.9, 1.4, 2.0, 2.7, 3.5]:
					var over: Vector3 = Vector3(wall.position.x, feet.y, wall.position.z) - out * off
					var top: Dictionary = game.ray(over + Vector3(0, ROPE + 0.4, 0), over + Vector3(0, WORTH, 0), 1)
					if not top or top.normal.y < 0.55 or top.position.y - feet.y > ROPE or not _room(top.position + Vector3(0, 0.03, 0), STAND): continue
					# Not through a vault, an eave or the gate over his head.
					if not _free_way(foot, top.position, 1.7): continue
					return {"at": foot, "yaw": atan2(out.x, out.z), "height": top.position.y - feet.y, "land": top.position + Vector3(0, 0.05, 0), "up": true}
		# Open-legged towers or eaves high above chest level: probe forward under open sky.
		for off: float in [1.4, 2.2, 3.0, 3.8]:
			var over := feet + dir * off
			var top: Dictionary = game.ray(over + Vector3(0, ROPE + 0.4, 0), over + Vector3(0, WORTH, 0), 1)
			if not top or top.normal.y < 0.55 or top.position.y - feet.y > ROPE or not _room(top.position + Vector3(0, 0.03, 0), STAND): continue
			if not _free_way(feet, top.position, 1.7): continue
			return {"at": feet, "yaw": atan2(-dir.x, -dir.z), "height": top.position.y - feet.y, "land": top.position + Vector3(0, 0.05, 0), "up": true}
	# The roof above the quay has a slot between the eaves and the outer
	# wall. A hook over the parapet must reach the street, not that slot.
	if game.missions.city_lesson and game.state.place == "lingzhou":
		var back: Dictionary = game.missions.city_lesson.return_line(feet,dir)
		if not back.is_empty(): return back
	# Nothing to climb, or only a battlement: then over it and down.
	for off: float in [0.9, 1.5, 2.2]:
		var over := feet + dir * off
		var ground: Dictionary = game.ray(over + Vector3(0, 1.9, 0), over - Vector3(0, ROPE, 0), 1)
		if not ground or feet.y - ground.position.y < WORTH or ground.normal.y < 0.6 or not _room(ground.position + Vector3(0, 0.03, 0), STAND): continue
		return {"at": ground.position, "yaw": atan2(dir.x, dir.z), "height": feet.y - ground.position.y, "land": feet, "up": false}
	return {}


func take_rope(line: Dictionary) -> void:
	var out := Vector3(sin(line.yaw), 0, cos(line.yaw))
	# It holds on the edge itself, which is a little before the place where he lands.
	var edge: Vector3 = line.at - out * 0.42 + Vector3(0, line.height + 0.03, 0)
	if _hook == null:
		_hook = Hook.new()
		_hook.game = game
		game.stage.add_child(_hook)
	_hook.throw(edge, line.at + Vector3(0, 0.1, 0), line.up)
	if not line.up:
		game.cues.play("bolt_hit", line.land, 8.0)
		game.watch.noise(line.land, 7.0, "climb")
		take_ladder(line)
		return
	armed = false
	scoped = false
	drawn = false
	wields = ""
	crouch(false)
	velocity = Vector3.ZERO
	heading = atan2(out.x, out.z)
	yaw = heading
	begin("busy", Hook.SWING + Hook.FLY + 0.12, take_ladder.bind(line))
	person.act("whirl")
	game.cues.play("swing", global_position)


func take_ladder(ladder: Dictionary) -> void:
	_ladder = ladder
	armed = false
	scoped = false
	drawn = false
	wields = ""
	crouched = false
	_size(STAND)
	var out := Vector3(sin(ladder.yaw), 0, cos(ladder.yaw))
	var to := atan2(out.x, out.z)
	yaw = to
	if global_position.y > ladder.at.y + ladder.height * 0.6:
		# From the top: to the edge, and backwards down on to the rungs.
		step_to(ladder.at - out * 1.0 + Vector3(0, ladder.height + 0.03, 0) if not ladder.has("land") else ladder.land, to, func() -> void:
			step_to(_on_rungs(ladder.height - 0.3), to, _mount.bind(to), "ladder"))
	else: step_to(_on_rungs(0.06), to, _mount.bind(to))


## Where he is at a height on it. Ladders lean, and he leans with them.
func _on_rungs(high: float) -> Vector3:
	return _ladder.at + Vector3(-sin(_ladder.yaw) * float(_ladder.get("lean", 0.0)) * high, high, -cos(_ladder.yaw) * float(_ladder.get("lean", 0.0)) * high)


func _mount(to: float) -> void:
	doing = "ladder"
	heading = to
	velocity = Vector3.ZERO
	person.rung_from = _ladder.at.y if _ladder.has("lean") else INF
	person.pose("ladder")


func _on_ladder(dt: float) -> void:
	var rate := -wish.y * (1.5 if wish.y < 0.0 else (3.2 if want_run else 2.0))
	velocity = Vector3(0, rate, 0)
	var high: float = global_position.y - _ladder.at.y + rate * dt
	global_position = _on_rungs(high)
	_walked += absf(rate * dt)
	if _walked > 0.6:
		_walked = 0.0
		game.cues.play("ladder", global_position)
		game.watch.noise(global_position, 3.0, "step")
	var out := Vector3(sin(_ladder.yaw), 0, cos(_ladder.yaw))
	if high >= float(_ladder.height):
		# Over the edge with the hands, not in one leap.
		var land: Vector3 = _ladder.land if _ladder.has("land") else _ladder.at - out * 1.45 + Vector3(0, _ladder.height + 0.05, 0)
		stop_doing()
		heading = atan2(out.x, out.z)
		_mantle = {"from": global_position, "to": land, "time": 0.0, "length": 0.75, "low": false}
		doing = "mantle"
		velocity = Vector3.ZERO
		person.act("mantle", 1.7)
	elif high <= 0.0:
		global_position = _ladder.at + Vector3(0, 0.02, 0)
		stop_doing()


func _lean_room() -> bool:
	if want_lean == 0.0: return true
	var from := global_position + Vector3(0, 1.02 if low() else 1.62, 0)
	return game.clear(from, from + Basis(Vector3.UP, yaw).x * signf(want_lean) * 0.65)


# --------------------------------------------------------------------- body

func _unhide_at() -> Vector3:
	var tall: float = LOW if crouched else STAND
	# Prefer the exact spot the player climbed in from (stays on the same deck/floor) if clear.
	if _hide_from.is_finite() and absf(_hide_from.y - hiding_at.y) < 1.2 and _hide_from.distance_squared_to(hiding_at) < 20.25 and _hide_from.distance_squared_to(hiding_at) > 0.16:
		var from_spot := _hide_from + Vector3(0, 0.05, 0)
		if _room(from_spot, tall): return from_spot
	# Otherwise pick a nearby clear floor spot at the same elevation (never snapping onto a roof or into the occupied chest).
	for off: Vector3 in [Vector3(0, 0, 1.4), Vector3(1.4, 0, 0), Vector3(-1.4, 0, 0), Vector3(0, 0, -1.4),
		Vector3(1.1, 0, 1.1), Vector3(-1.1, 0, 1.1), Vector3(1.1, 0, -1.1), Vector3(-1.1, 0, -1.1),
		Vector3(0, 0, 2.0), Vector3(2.0, 0, 0), Vector3(-2.0, 0, 0), Vector3(0, 0, -2.0)]:
		var cand: Vector3 = hiding_at + off
		var hit: Dictionary = game.ray(cand + Vector3(0, 1.1, 0), cand - Vector3(0, 1.2, 0), 1)
		if not hit.is_empty() and absf(hit.position.y - hiding_at.y) < 0.8:
			var spot_at: Vector3 = hit.position + Vector3(0, 0.05, 0)
			if _room(spot_at, tall): return spot_at
	for off: Vector3 in [Vector3(0, 0, 1.6), Vector3(1.6, 0, 0), Vector3(-1.6, 0, 0), Vector3(0, 0, -1.6)]:
		var near: Vector3 = game.ways.nearest(hiding_at + off)
		if absf(near.y - hiding_at.y) < 1.0 and near.distance_squared_to(hiding_at) > 0.25:
			var near_spot := near + Vector3(0, 0.05, 0)
			if _room(near_spot, tall): return near_spot
	var safe: Vector3 = game.ways.nearest(hiding_at + Vector3(0, 0, 1.8))
	if safe.distance_squared_to(hiding_at) > 0.25: return safe + Vector3(0, 0.05, 0)
	return hiding_at + Vector3(0, 0.05, 1.4)


func hide_in(at: Vector3) -> void:
	armed = false
	scoped = false
	_hide_from = global_position
	hiding_at = at
	global_position = at + Vector3(0, 0.3, 0)
	velocity = Vector3.ZERO
	begin("hide", -1.0)
	hidden = true
	person.visible = false
	game.cues.play("hay", at)


func dragged_out() -> void:
	if doing == "hide": stop_doing()
	hurt(8.0, global_position)


func hurt(amount: float, from: Vector3, brawl := false, zone := "") -> void:
	if gone: return
	amount *= game.level().harm * game.training.harm()
	hurt_by = amount
	# The plates take most of it for as long as they last.
	if game.state.armor > 0.0:
		var kept := minf(amount * 0.75, game.state.armor)
		game.state.armor -= kept
		amount -= kept
	game.state.health = maxf(minf(1.0, game.state.health) if brawl else 0.0, game.state.health - amount)
	if zone == "" and amount > 6.0 and doing == "" and not armed and not game.fight.busy(): person.act("hit")
	var known := from != Vector3.ZERO and from != Vector3.INF
	# It is heard on the side that it came from.
	if zone == "":
		game.cues.play("hit", global_position + Vector3(0, 1.4, 0) + ((from - global_position) * Vector3(1, 0, 1)).normalized() * 1.2 if known else global_position)
	if known and zone == "guard":
		person._flow.block_recoil()
	elif known and zone != "":
		person.reel((global_position - from) * Vector3(1, 0, 1), clampf(hurt_by / 15., .69, 1.8), zone)
		game.view.punch(.64)
		game.view.knock(from, clampf(hurt_by / 29., .33, 1.32))
	elif known:
		person.reel((global_position - from) * Vector3(1, 0, 1), clampf(amount / 14.0, 0.5, 1.8), "side" if randf() < 0.5 else "body")
		game.view.punch(0.7)
		game.view.knock(from, clampf(amount / 26.0, 0.4, 1.4))
		game.stop_short(0.07)
	if zone != "guard": game.fight.broken()
	if doing == "ride": game.riding.struck(amount, from)
	if doing in ["dress", "take", "sit", "pray", "sweep"]: stop_doing()
	if holding: game.reach.grab.let_go()
	struck.emit(from)
	if brawl and game.state.health <= 1.0:
		if game.sparring:
			fell.emit()
			return
		game.brawls.stop()
		game.note("They leave you bruised and walk away.")
	elif game.state.health <= 0.0: fell.emit()


func _haul() -> void:
	var back := global_position + Vector3(0, 1.15, 0) + Basis(Vector3.UP, person.global_rotation.y) * Vector3(0.18, 0, 0.12)
	carrying.global_position = back
	carrying.global_rotation = Vector3(0, person.global_rotation.y + PI * 0.5, 0)


func _show(dt: float) -> void:
	var flat := Vector3(velocity.x, 0, velocity.z)
	# Standing about he stays as he is, and the view goes round him.
	var turn: float = yaw if armed or scoped or holding or carrying or laden() and velocity.length() < 0.3 or crouched or doing != "" or game.throwing.aiming or game.fight.locked else person.rotation.y
	if heading != INF: turn = heading
	elif facing != INF: turn = facing
	elif drawn: turn = yaw
	elif not armed and not holding and not game.fight.locked and flat.length() > 0.3 and doing == "": turn = atan2(-flat.x, -flat.z)
	facing = INF
	person.position.y = -_behind
	person.rotation.y = turn if game.fight.striking() or game.fight.pivoting() else lerp_angle(person.rotation.y, turn, 1.0 - exp(-11.0 * dt))
	person.move(velocity, crouched)


func pack() -> Dictionary:
	return {"at": hiding_at if doing == "hide" else (_stood if doing == "sit" else global_position), "yaw": yaw, "pitch": pitch, "crouched": crouched, "armed": armed, "hiding": doing == "hide",
		"hide_from": _hide_from if doing == "hide" else Vector3.INF,
		"stamina": stamina, "carrying": carrying.id if carrying else -1, "ladder": _ladder if doing == "ladder" else {}}


func unpack(data: Dictionary) -> void:
	velocity = Vector3.ZERO
	global_position = data.at
	yaw = data.yaw
	pitch = data.pitch
	armed = data.armed
	stamina = data.stamina
	crouched = false
	crouch(data.crouched)
	if data.hiding:
		hide_in(data.at)
		var saved_from: Variant = data.get("hide_from", Vector3.INF)
		_hide_from = saved_from if saved_from is Vector3 and saved_from.is_finite() else Vector3.INF
	if data.get("ladder", {}):
		_ladder = data.ladder
		_mount(atan2(sin(_ladder.yaw), cos(_ladder.yaw)))
