extends CharacterBody3D
## The player's body. Walks with some weight, climbs what a fit man can climb,
## and knows what it is busy with. What the hands do is in reach.gd, what the
## eyes see in view.gd, and the rifle in rifle.gd.

const Senses := preload("res://game/watch/senses.gd")

const LAYER := 4
const GRAVITY := 12.0
const JUMP := 4.7
## An edge he can pull himself onto, and one that takes a run at the wall.
const REACH_UP := 2.25
const SCRAMBLE := 2.95
## A sill or a step is walked up, not jumped. The highest here is 0.55 m.
const STEP := 0.6
## The longest rope anybody carries, and the least wall that is worth it.
const ROPE := 11.8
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
## Taken by the watch, or out of the story.
var gone := false
## Hands on someone.
var taking := false
var carrying: Node3D
## Someone alive, with an arm round his neck. See grab.gd.
var holding: Node3D
## What the whole body is busy with: ladder, mantle, dress, take, sit, pray, sweep, hide.
var doing := ""
var stamina := 1.0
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
var _ladder := {}
var _until := 0.0
var _then: Callable
var _was_floor := true
var _look := Vector3.ZERO
## Metres that the eye has yet to come up after a step.
var _behind := 0.0


func setup(of: Node3D) -> void:
	game = of
	name = "Player"
	collision_layer = LAYER
	collision_mask = 1
	floor_max_angle = deg_to_rad(48)
	floor_snap_length = 0.35
	_capsule.radius = 0.3
	_shape.shape = _capsule
	add_child(_shape)
	_size(STAND)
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
func struck_at(amount: float, from: Vector3) -> bool:
	var much: float = game.fight.takes(from)
	if much <= 0.0: return false
	hurt(amount * much, from)
	return true


func dress(clothes: String) -> void:
	if person == null:
		person = game.make_person("player", 1)
		add_child(person)
	person.wear(game.story.goods.clothes[clothes].wear)


func eye() -> Vector3:
	var side := Basis(Vector3.UP, yaw).x * lean * 0.45
	return global_position + Vector3(0, (1.02 if low() else 1.62) - _behind, 0) + side - Vector3(0, absf(lean) * 0.08, 0)


func chest() -> Vector3:
	return global_position + Vector3(0, 0.7 if low() else 1.2, 0)


func low() -> bool:
	return crouched or doing in ["sit", "pray", "hide"]


func speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


func forward() -> Vector3:
	return Basis(Vector3.UP, yaw) * Vector3.FORWARD


func in_water() -> bool:
	return global_position.y < -0.9


func on_lookout() -> bool:
	for p: Dictionary in game.world.places("lookout"):
		if absf(p.at.x - global_position.x) < 4.2 and absf(p.at.z - global_position.z) < 4.2: return true
	return false


func _size(tall: float) -> void:
	_capsule.height = tall
	_shape.position.y = tall * 0.5


# ------------------------------------------------------------------- wishes

func read_input() -> void:
	if puppet: return
	wish = Input.get_vector("left", "right", "forward", "back")
	if game.settings.of("hold_run"): want_run = Input.is_action_pressed("run")
	elif Input.is_action_just_pressed("run"): want_run = not want_run
	if wish == Vector2.ZERO and not game.settings.of("hold_run"): want_run = false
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
	if doing != "" or carrying: return
	if game.fight.dodge(): return
	if try_mantle(): return
	if is_on_floor() and stamina > 0.05:
		crouch(false)
		if crouched: return
		velocity.y = JUMP
		stamina -= 0.06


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
		global_position = game.ways.nearest(hiding_at + Vector3(0, 0, 1.6)) + Vector3(0, 0.05, 0)
	person.pose("idle")


# -------------------------------------------------------------------- frame

func tick(dt: float) -> void:
	read_input()
	var wading := in_water()
	lean = move_toward(lean, want_lean if _lean_room() else 0.0, dt * 5.0)
	match doing:
		"ladder": _on_ladder(dt)
		"mantle": _on_mantle(dt)
		"": _on_foot(dt, wading)
		_:
			velocity = Vector3.ZERO
			if _until > 0.0:
				_until -= dt
				if _until <= 0.0:
					var after := _then
					stop_doing()
					if after: after.call()
			elif wish.length() > 0.5 and doing in ["sit", "pray", "sweep"]: stop_doing()
	if carrying: _haul()
	_show(dt)


func _on_foot(dt: float, wading: bool) -> void:
	var go := wish.limit_length(1.0)
	if game.fight.busy(): go = Vector2.ZERO
	running = want_run and go.length() > 0.6 and not crouched and not scoped and not carrying and not holding and stamina > 0.0 and go.y < 0.35 and not wading and not game.fight.locked
	stamina = clampf(stamina + (-dt / 12.0 if running else dt / 8.0), 0.0, 1.0)
	var pace: float = PACE.walk
	if running: pace = PACE.run
	elif carrying: pace = PACE.carry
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
	velocity.x = flat.x
	velocity.z = flat.z
	if not floor_:
		velocity.y -= GRAVITY * dt
		_fall = minf(_fall, velocity.y)
		if go.y < -0.3 and not puppet and Input.is_action_pressed("jump"): try_mantle()
		if doing != "": return
	if floor_ and goal.length() > 0.3: _step_up(goal.normalized())
	_behind = move_toward(_behind, 0.0, dt * maxf(1.6, _behind * 9.0))
	move_and_slide()
	if is_on_floor() and not _was_floor: _land()
	_was_floor = is_on_floor()
	if _was_floor:
		_fall = 0.0
		_walked += speed() * dt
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
		var on := KinematicCollision3D.new()
		if not test_move(over.translated(dir * far), -up, on): return
		var rise := STEP - on.get_travel().length()
		if rise < 0.04: return
		if on.get_normal().y < 0.62: continue
		global_position += dir * far + Vector3(0, rise, 0)
		_behind += rise
		return


func _step() -> void:
	var surface := "water" if in_water() else str(game.world.surface_at(global_position))
	game.watch.noise(global_position, Senses.step(surface, speed(), crouched), "step")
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
		if not game.clear(feet + Vector3(0, 0.9, 0), feet + Vector3(0, rise + 0.5, 0)): continue
		var low_only := not _room(on, STAND)
		if low_only and not _room(on, LOW): continue
		_mantle = {"from": feet, "to": on, "time": 0.0, "length": 0.28 + rise * (0.36 if rise <= REACH_UP else 0.48), "low": low_only}
		doing = "mantle"
		velocity = Vector3.ZERO
		_fall = 0.0
		stamina = maxf(0.0, stamina - (0.05 if rise <= REACH_UP else 0.3))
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
	if _mantle.low and not crouched:
		crouched = true
		_size(LOW)


func _room(at: Vector3, tall: float) -> bool:
	var probe := CapsuleShape3D.new()
	probe.radius = 0.27
	probe.height = tall - 0.12
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = probe
	ask.transform = Transform3D(Basis.IDENTITY, at + Vector3(0, tall * 0.5 + 0.06, 0))
	ask.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_shape(ask, 1).is_empty()


## Where a rope with a hook would hold: a ladder that is there for one climb.
## Up a wall in front of him, or down from the edge he stands at.
func rope() -> Dictionary:
	if not is_on_floor() or doing != "" or carrying or holding: return {}
	var dir := forward()
	var feet := global_position
	var wall: Dictionary = game.ray(feet + Vector3(0, 1.3, 0), feet + Vector3(0, 1.3, 0) + dir * 1.8, 1)
	if wall and absf(wall.normal.y) < 0.3:
		var out := Vector3(wall.normal.x, 0, wall.normal.z).normalized()
		var foot := Vector3(wall.position.x, feet.y, wall.position.z) + out * 0.35
		for off: float in [0.5, 0.9, 1.4, 2.0, 2.7]:
			var over: Vector3 = foot - out * (0.35 + off)
			var top: Dictionary = game.ray(over + Vector3(0, ROPE + 0.4, 0), over + Vector3(0, WORTH, 0), 1)
			if not top or top.normal.y < 0.7 or top.position.y - feet.y > ROPE or not _room(top.position + Vector3(0, 0.03, 0), STAND): continue
			return {"at": foot, "yaw": atan2(out.x, out.z), "height": top.position.y - feet.y, "land": top.position + Vector3(0, 0.05, 0), "up": true}
	# Nothing to climb, or only a battlement: then over it and down.
	for off: float in [0.9, 1.5, 2.2]:
		var over := feet + dir * off
		var ground: Dictionary = game.ray(over + Vector3(0, 1.9, 0), over - Vector3(0, ROPE, 0), 1)
		if not ground or feet.y - ground.position.y < WORTH or ground.normal.y < 0.6 or not _room(ground.position + Vector3(0, 0.03, 0), STAND): continue
		return {"at": ground.position, "yaw": atan2(dir.x, dir.z), "height": feet.y - ground.position.y, "land": feet, "up": false}
	return {}


func take_rope(line: Dictionary) -> void:
	game.cues.play("bolt_hit", line.land, 8.0)
	game.watch.noise(line.land, 7.0, "climb")
	take_ladder(line)


func take_ladder(ladder: Dictionary) -> void:
	_ladder = ladder
	doing = "ladder"
	armed = false
	scoped = false
	crouched = false
	_size(STAND)
	velocity = Vector3.ZERO
	var out := Vector3(sin(ladder.yaw), 0, cos(ladder.yaw))
	var top: bool = global_position.y > ladder.at.y + ladder.height * 0.6
	global_position = ladder.at + Vector3(0, ladder.height - 0.3 if top else 0.05, 0)
	yaw = atan2(out.x, out.z)
	person.pose("ladder")


func _on_ladder(dt: float) -> void:
	var rate := -wish.y * (1.5 if wish.y < 0.0 else (3.2 if want_run else 2.0))
	velocity = Vector3(0, rate, 0)
	var before := global_position.y
	global_position.y += rate * dt
	_walked += absf(global_position.y - before)
	if _walked > 0.6:
		_walked = 0.0
		game.cues.play("ladder", global_position)
		game.watch.noise(global_position, 3.0, "step")
	var out := Vector3(sin(_ladder.yaw), 0, cos(_ladder.yaw))
	if global_position.y >= _ladder.at.y + _ladder.height:
		global_position = _ladder.land if _ladder.has("land") else _ladder.at - out * 1.45 + Vector3(0, _ladder.height + 0.05, 0)
		stop_doing()
	elif global_position.y <= _ladder.at.y:
		global_position = _ladder.at + Vector3(0, 0.02, 0)
		stop_doing()


func _lean_room() -> bool:
	if want_lean == 0.0: return true
	var from := global_position + Vector3(0, 1.02 if low() else 1.62, 0)
	return game.clear(from, from + Basis(Vector3.UP, yaw).x * signf(want_lean) * 0.65)


# --------------------------------------------------------------------- body

func hide_in(at: Vector3) -> void:
	armed = false
	scoped = false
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


func hurt(amount: float, from: Vector3) -> void:
	if gone: return
	amount *= game.level().harm
	# The plates take most of it for as long as they last.
	if game.state.armor > 0.0:
		var kept := minf(amount * 0.75, game.state.armor)
		game.state.armor -= kept
		amount -= kept
	game.state.health = maxf(0.0, game.state.health - amount)
	if amount > 6.0 and doing == "" and not armed and not game.fight.busy(): person.act("hit")
	game.cues.play("hit")
	if doing in ["dress", "take", "sit", "pray", "sweep"]: stop_doing()
	if holding: game.reach.grab.let_go()
	struck.emit(from)
	if game.state.health <= 0.0: fell.emit()


func _haul() -> void:
	var back := global_position + Vector3(0, 1.15, 0) + Basis(Vector3.UP, person.global_rotation.y) * Vector3(0.18, 0, 0.12)
	carrying.global_position = back
	carrying.global_rotation = Vector3(0, person.global_rotation.y + PI * 0.5, 0)


func _show(dt: float) -> void:
	var flat := Vector3(velocity.x, 0, velocity.z)
	var turn := yaw
	if facing != INF: turn = facing
	elif drawn: turn = yaw
	elif not armed and not holding and not game.fight.locked and flat.length() > 0.3 and doing == "": turn = atan2(-flat.x, -flat.z)
	facing = INF
	person.position.y = -_behind
	person.rotation.y = lerp_angle(person.rotation.y, turn, 1.0 - exp(-11.0 * dt))
	person.move(velocity, crouched)


func pack() -> Dictionary:
	return {"at": global_position if doing != "hide" else hiding_at, "yaw": yaw, "pitch": pitch, "crouched": crouched, "armed": armed, "hiding": doing == "hide",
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
	if data.hiding: hide_in(data.at)
	if data.get("ladder", {}):
		_ladder = data.ladder
		doing = "ladder"
		person.pose("ladder")
