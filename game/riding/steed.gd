extends CharacterBody3D
## One horse, mule or ox as the game has it: what carries it over the ground,
## what it dares and what it does not, how it tires, trusts, bolts and falls.
## How it looks and steps is animals/horse.gd, a child of this.
##
## It stands on two short pillars, shoulder and hip, that hang over the ground.
## So it takes steps and slopes without a stumble, slides along walls and never
## has a leg in one. How high it stands is asked with rays under both.

const Horse := preload("res://animals/horse.gd")

## Bullets find it here, and the walking player goes round it.
const LAYER := 16
const WALK := 1.8
const TROT := 4.0
const CANTER := 7.0
const BACKS := 1.3
const FALLS := 12.0
## Radius of the pillars and how high they hang.
const THICK := 0.34
const HANGS := 0.55
## Metres that the ground may rise or drop within a step of it.
const RISES := 0.6
const DROPS := 1.1
## The highest thing that it jumps.
const LEAPS := 1.3

## gallop m/s, seconds it can gallop for, health, nerve: how much of a fright
## it takes without a care (0 to 1), coin.
const KINDS := {
	"pony": {"name": "Pony", "gallop": 12.0, "wind": 24.0, "health": 90.0, "nerve": 0.40, "coin": 20},
	"courier": {"name": "Courier's horse", "gallop": 14.0, "wind": 38.0, "health": 100.0, "nerve": 0.45, "coin": 45},
	"war": {"name": "War horse", "gallop": 13.0, "wind": 32.0, "health": 170.0, "nerve": 0.85, "coin": 70},
	"mule": {"name": "Mule", "gallop": 9.0, "wind": 50.0, "health": 110.0, "nerve": 0.65, "coin": 14},
	"ox": {"name": "Ox", "gallop": 2.4, "wind": 90.0, "health": 180.0, "nerve": 0.80, "coin": 16}}
## How quickly it turns, radians a second, by how fast it goes.
const TURNS := [[0.0, 1.9], [1.8, 1.9], [4.0, 1.5], [7.0, 1.05], [10.0, 0.75], [14.0, 0.58]]

## TIED to a rail, LOOSE where it was left, RIDDEN by the player, LED under
## somebody else, COMING to a whistle, BOLTING, HOME on its way to a stable, DEAD.
enum { TIED, LOOSE, RIDDEN, LED, COMING, BOLTING, HOME, DEAD }

signal threw(why: String)
signal died

var game: Node3D
var id := 0
var kind := "pony"
var seed := 1
var title := ""
## His own, or whose it is, in words.
var mine := false
var owner_of := ""
## Taken, and when its brand is known to the watch: seconds played, INF for never.
var stolen := false
var known_at := INF
## 0 a stranger, 1 would go through fire.
var trust := 0.1
var wind := 1.0
var blown := false
var health := 90.0
var gear := {}
var fed_on := -1
var groomed_on := -1
var mode := TIED
var yaw := 0.0
var speed := 0.0
var spin := 0.0
var pitch := 0.0
var body: Node3D
## Somebody who lies across it, and what it draws.
var load_on: Node3D
var cart: Node3D
## Who sits on it, if it is not the player.
var rider: Node3D
## Metres to the player.
var away := 999.0
## It is in the air, and how fast it goes up.
var flying := false
var lift := 0.0
## It does as it likes for so many seconds.
var wild := 0.0
## What it would not do just now, for the screen: "wall", "edge", "spears" or "".
var refuses := ""

static var _pillar_shape: CapsuleShape3D = null
static var _man_shape: CapsuleShape3D = null
static var _probe_shape: CapsuleShape3D = null

var _long := 0.65
var _fore := CollisionShape3D.new()
var _hind := CollisionShape3D.new()
var _man := CollisionShape3D.new()
var _probe := PhysicsShapeQueryParameters3D.new()
var _settled := false
var _dressed_static := false
var _body_paused := false
var _body_lod := -1
var _ahead := 99.0
var _look := 0.0
## Which way it would go round what stands before it: 1 left, -1 right, 0 straight on.
var _round := 0.0
## A fence before it, how high, and so many seconds in which it means to jump it.
var _fence := 0.0
var _leaping := 0.0
## Seconds of pushing on where there is no way, and of stepping back from it.
var _balked := 0.0
var _backing := 0.0
var _free_side := 0.0
var _pushed := 0.0
var _way := PackedVector3Array()
var _leg := 0
var _pace := 0.0
var _good: Array[Transform3D] = []
var _good_in := 0.0
var _stuck := 0.0
var _hoof := 0.0
var _idle := 3.0
var _busy := 0.0
var _under := 0.0
## Its own dice, so that nothing else in the game rolls differently for it.
var _rng := RandomNumberGenerator.new()


func setup(of: Node3D, number: int, what: String, looks: int) -> void:
	game = of
	id = number
	_rng.seed = hash([number, what])
	kind = what
	seed = looks
	name = "%s_%d" % [what, number]
	health = KINDS[kind].health
	collision_layer = LAYER
	collision_mask = 1
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	set_meta("horse", self)
	body = Horse.create(kind, looks)
	add_child(body)
	if body.has_signal("hoof"): body.hoof.connect(_hoof_down)
	_long = clampf(float(body.size.length) * 0.5 - THICK - 0.04, 0.35, 0.8)
	if _pillar_shape == null:
		_pillar_shape = CapsuleShape3D.new()
		_pillar_shape.radius = THICK
		_pillar_shape.height = 1.0
	for row: Array in [[_fore, -_long], [_hind, _long]]:
		row[0].shape = _pillar_shape
		row[0].position = Vector3(0, HANGS + 0.5, row[1])
		add_child(row[0])
	if _man_shape == null:
		_man_shape = CapsuleShape3D.new()
		_man_shape.radius = 0.24
		_man_shape.height = 0.95
	_man.shape = _man_shape
	# He bends his head under a lintel.
	_man.position = Vector3(0, 1.56, 0.05)
	_man.disabled = true
	add_child(_man)
	if _probe_shape == null:
		_probe_shape = CapsuleShape3D.new()
		_probe_shape.radius = THICK - 0.05
		_probe_shape.height = 0.9
	_probe.shape = _probe_shape
	_probe.collision_mask = 1


func _set_body_active(active: bool) -> void:
	var paused: bool = not active
	if paused == _body_paused: return
	_body_paused = paused
	if is_instance_valid(body):
		body.set_process(active)


# ----------------------------------------------------------- what it can do

func top() -> float:
	return (KINDS[kind].gallop + (0.8 if gear.has("shoes") else 0.0)) * (0.62 if health < full() * 0.35 else 1.0)


## What a walker's pace is on four legs: a stroll, a trot, a hurry, or all it has.
func paces(on_foot: float) -> float:
	return WALK if on_foot < 2.2 else (TROT if on_foot < 2.8 else (5.6 if on_foot < 3.2 else minf(10.5, top() * 0.86)))


func full() -> float:
	return KINDS[kind].health + (60.0 if gear.has("armour") else 0.0)


## Seconds that it gallops for: farther for somebody it trusts.
func breath() -> float:
	return KINDS[kind].wind * (1.0 + 0.7 * trust) * (1.0 if fed_on >= game.state.day - 1 or not mine else 0.8)


func nerve() -> float:
	return KINDS[kind].nerve + trust * 0.55


func forward() -> Vector3:
	return Basis(Vector3.UP, yaw) * Vector3.FORWARD


func side() -> Vector3:
	return Basis(Vector3.UP, yaw).x


func alive() -> bool:
	return mode != DEAD


func spare() -> bool:
	return mode in [TIED, LOOSE, COMING, HOME] and rider == null


## The brand is looked at from close by.
func branded() -> bool:
	return stolen and game.state.elapsed >= known_at


## Where one stands to get on, `way` -1 for the left side and 1 for the right.
func beside(way: float, far := 0.62) -> Vector3:
	var at := global_position + side() * way * (float(body.size.width) * 0.5 + far - 0.2) + forward() * -0.02
	var under: Dictionary = game.ray(at + Vector3(0, 1.0, 0), at - Vector3(0, 1.2, 0), 1)
	return under.position if under else at


# ------------------------------------------------------------------ ground

## The height of the ground there, or NAN where it would not set a hoof.
func _floor(at: Vector3, from_y: float) -> float:
	var hit: Dictionary = game.ray(Vector3(at.x, from_y + 1.15, at.z), Vector3(at.x, from_y - DROPS - 0.5, at.z), 1)
	if hit.is_empty() or hit.normal.y < 0.45: return NAN
	if hit.position.y < -0.55 and game.reach.water_at(hit.position): return NAN
	return hit.position.y


## Puts it on the ground, with the slope under it.
func _settle(dt: float) -> void:
	var y := global_position.y
	var a := _floor(global_position + forward() * _long, y)
	var b := _floor(global_position - forward() * _long, y)
	var to := y
	if is_nan(a) and is_nan(b): to = NAN
	elif is_nan(a): to = b
	elif is_nan(b): to = a
	else: to = (a + b) * 0.5
	_under = to
	if flying:
		lift -= FALLS * dt
		y += lift * dt
		if not is_nan(to) and y <= to and lift < 0.0: _land(to)
		else: global_position.y = y
		pitch = lerpf(pitch, clampf(lift * 0.07, -0.35, 0.35), 1.0 - exp(-8.0 * dt))
		if y < -9.0: reset()
		return
	if is_nan(to) or to < y - 0.6:
		# Nothing under it: it falls until there is.
		flying = true
		lift = 0.0
		return
	global_position.y = lerpf(y, to, 1.0 - exp(-16.0 * dt))
	var slope := 0.0 if is_nan(a) or is_nan(b) else atan2(a - b, 2.0 * _long)
	pitch = lerpf(pitch, clampf(slope, -0.6, 0.6), 1.0 - exp(-9.0 * dt))


func _land(y: float) -> void:
	flying = false
	global_position.y = y
	var hard := -lift
	lift = 0.0
	game.cues.play("hoof_earth", global_position)
	game.watch.noise(global_position, 16.0, "step")
	if game.fx: game.fx.dust(global_position, Vector3.UP, 0.7)
	if hard > 8.5: hurt((hard - 8.5) * 9.0, Vector3.INF)


# ---------------------------------------------------- where there is no way

func _fits(at: Vector3, to: float) -> bool:
	var turn := Basis(Vector3.UP, to)
	for z: float in [-_long, _long]:
		_probe.transform = Transform3D(Basis.IDENTITY, at + turn * Vector3(0, HANGS + 0.52, z))
		if not get_world_3d().direct_space_state.intersect_shape(_probe, 1).is_empty(): return false
	return true


## Metres that its shoulders can go from there before they meet something.
func _clear_for(from: Vector3, dir: Vector3, far: float) -> float:
	_probe.transform = Transform3D(Basis.IDENTITY, from + Vector3(0, HANGS + 0.52, 0))
	_probe.motion = dir * far
	var part := get_world_3d().direct_space_state.cast_motion(_probe)
	_probe.motion = Vector3.ZERO
	return far * part[0] if part.size() > 0 else far


## Is there a roof there, low over a rider's head?
func _roof(at: Vector3) -> bool:
	return not game.clear(at + Vector3(0, 1.0, 0), at + Vector3(0, 3.3, 0))


## Metres to the next wall or edge ahead. Asked ten times a second.
func _see_ahead(far: float) -> float:
	var dir := forward()
	var y := global_position.y
	var best := _clear_for(global_position + dir * _long + Vector3(0, tan(pitch) * _long, 0), (dir + Vector3(0, tan(pitch), 0)).normalized(), far)
	var roofed := best < 9.0 and _roof(global_position)
	# And whether the ground goes on.
	var step := 0.9
	var at := _long + 0.5
	var was := y
	while at < minf(best, far) + _long:
		var on := _floor(global_position + dir * at, was)
		if is_nan(on) or on - was > RISES + step * 0.55 or was - on > DROPS:
			return minf(best, at - _long - 0.45)
		# Not on to a porch, under eaves with a wall behind them. A gate has sky behind it.
		if best < 9.0 and _long + best - at < 3.4 and not roofed and _roof(Vector3(global_position.x + dir.x * at, on, global_position.z + dir.z * at)):
			return minf(best, maxf(0.0, at - _long - 0.6))
		was = on
		at += step
		step = minf(step * 1.35, 3.0)
	return best


## Something slim in the way: a trunk, a post, a stall, the corner of a house.
## It goes round that by itself, on the side where there is more room.
func _way_round(asked: float) -> float:
	if _ahead > minf(asked - 0.1, 2.2 + speed * 0.9): return 0.0
	var best := 0.0
	var most := _ahead + 0.7
	for off: float in [0.45, -0.45, 0.9, -0.9, 1.35, -1.35]:
		var dir := forward().rotated(Vector3.UP, off)
		var far := _clear_for(global_position + dir * (_long * 0.8), dir, 6.0)
		var on := _floor(global_position + dir * (_long + 1.2), global_position.y)
		if is_nan(on) or absf(on - global_position.y) > DROPS: far = 0.0
		if far > most + absf(off) * 0.5:
			most = far
			best = signf(off)
	return best


## Turns, and gives way with the hip where there is a wall beside it.
func _turn(by: float) -> void:
	if by == 0.0: return
	var to := wrapf(yaw + by, -PI, PI)
	if _fits(global_position, to):
		yaw = to
		return
	var turn := Basis(Vector3.UP, to)
	for off: Vector3 in [Vector3(0.12, 0, 0), Vector3(-0.12, 0, 0), Vector3(0, 0, 0.14), Vector3(0, 0, -0.14), Vector3(0.12, 0, 0.12), Vector3(-0.12, 0, 0.12)]:
		if _fits(global_position + turn * off, to):
			global_position += turn * off
			yaw = to
			return
	spin = 0.0


func _go(dt: float) -> void:
	var motion := forward() * speed * dt
	for i in 3:
		if motion.length() < 0.0001: break
		var hit := move_and_collide(motion)
		if hit == null: break
		var n := hit.get_normal()
		var what: Object = hit.get_collider()
		n.y = 0.0
		if n.length() < 0.2: break
		n = n.normalized()
		var head := absf(forward().dot(n))
		# Along a wall it goes on, and turns to go along it. Into one it stops.
		if signf(speed) > 0.0 and head < 0.9:
			var along := forward().slide(n)
			_turn(clampf(wrapf(atan2(-along.x, -along.z) - yaw, -PI, PI), -1.6 * dt, 1.6 * dt))
		speed = move_toward(speed, 0.0, absf(speed) * head * minf(1.0, dt * 14.0))
		if head > 0.75:
			refuses = "wall"
			if speed > 5.0 and what: game.cues.play("hoof_stone", global_position)
			speed = clampf(speed, -0.4, 0.4)
		motion = hit.get_remainder().slide(n)
		motion.y = 0.0


## People in its way. It goes round them, slows for them, and at a gallop
## throws aside whoever fights him.
func _among(dt: float) -> void:
	if speed < 0.5: return
	for who: Node3D in game.around(global_position + forward() * (_long + 0.7 + speed * 0.12), 1.5):
		if not who.up() or who.held_by or who == rider or who.get("steed") != null: continue
		var to: Vector3 = who.global_position - global_position
		if absf(to.y) > 1.4: continue
		to.y = 0.0
		var ahead := to.dot(forward())
		var off := to.dot(side())
		if ahead < 0.0 or absf(off) > 0.95: continue
		var after: bool = who.is_in_group("watch") and who.mind == who.Mind.HUNT
		if after and speed > 5.0 and ahead < _long + 0.9 and absf(off) < 0.7:
			_bowls(who)
			continue
		var away_ := signf(off) if absf(off) > 0.02 else 1.0
		if speed > 2.4 and who.get("_shove") != null and ahead < _long + 1.4:
			# Out of the way with a jump.
			who._shove = side() * away_ * 3.4
			if who.is_in_group("townsfolk") and who.busy <= 0.0:
				who.act("startle")
				if speed > 6.0: who.fright(global_position, false)
		elif ahead < _long + 0.75 and absf(off) < 0.6:
			speed = move_toward(speed, minf(speed, 0.5), dt * 9.0)
		_turn(away_ * 0.5 * dt)


## Shoulder first into a man who stands in its way.
func _bowls(who: Node3D) -> void:
	if who.staggered > 0.6: return
	var way := (forward() + side() * signf((who.global_position - global_position).dot(side())) * 0.6).normalized()
	who.struck_on = who.global_position + Vector3(0, 1.2, 0)
	speed *= 0.72
	game.cues.play("impact_body", who.global_position)
	game.view.jolt(0.35)
	if who.struck_by_hand(28.0 + speed * 5.0, true, false, way) == "down": game.knocked(who, way * 3.4 + Vector3(0, 0.4, 0))
	else:
		who.staggered = maxf(who.staggered, 1.8)
		who._shove = way * 5.0


## Levelled spears ahead. Only a war horse, or one that trusts him well, goes on.
func _spears() -> bool:
	if nerve() >= 0.95: return false
	for g: Node3D in game.around(global_position + forward() * 2.2, 2.0):
		if g.is_in_group("watch") and g.up() and not g.ranged and not g.captain and g.steed == null and g.staggered <= 0.0 and g.mind == g.Mind.HUNT and g.velocity.length() < 2.5 \
			and g.forward().dot(forward()) < -0.6 and (g.global_position - global_position).normalized().dot(forward()) > 0.75: return true
	return false


# ------------------------------------------------------------------ ridden

## One frame under the player. `go` 1 on, -1 slower and then back; `turn` 1 is
## to the left; `fast` for all it has.
func drive(dt: float, go: float, turn: float, fast: bool, walks: bool) -> void:
	_set_body_active(true)
	_settled = false
	_dressed_static = false
	refuses = ""
	_look -= dt
	if _look <= 0.0:
		_look = 0.1
		var asked := 3.0 if speed < 2.0 else clampf(speed * speed / 8.0 + 3.0, 14.0, 26.0)
		_ahead = _see_ahead(asked) if speed > -0.1 else 99.0
		_fence = _fence_ahead() if _ahead < asked and not flying and cart == null else 0.0
		_round = _way_round(asked) if go > 0.1 and not flying and _fence == 0.0 else 0.0
		if speed > 3.0 and not flying and _spears():
			refuses = "spears"
			speed = minf(speed, 1.5)
			if body.act("rear") > 0.0: game.cues.play("neigh", global_position)
			if _rng.randf() > nerve() + (0.35 if gear.has("saddle") else 0.0): threw.emit("spears")
	if _leaping > 0.0:
		_leaping -= dt
		if go < 0.0: _leaping = 0.0
		else:
			_ahead = _see_ahead(10.0)
			_try_leap()
			go = 1.0
			turn = 0.0
	# Held on against a wall, it steps back and turns to where there is room.
	_balked = _balked + dt if go > 0.1 and absf(speed) < 0.3 and _ahead < 0.9 and _fence == 0.0 else 0.0
	if _balked > 0.9:
		_balked = 0.0
		_backing = 1.1
		_free_side = 1.0 if _clear_for(global_position, forward().rotated(Vector3.UP, 1.3), 5.0) >= _clear_for(global_position, forward().rotated(Vector3.UP, -1.3), 5.0) else -1.0
	if _backing > 0.0:
		_backing -= dt
		if go > 0.1:
			go = -1.0
			turn = _free_side
		else: _backing = 0.0
	if wild > 0.0:
		# Frightened: it runs, and he can only steer a little.
		wild -= dt
		go = 1.0
		fast = true
		turn = turn * 0.45 + sin(game.state.elapsed * 2.3 + id) * 0.4
	_pushed = _pushed + dt if go > 0.1 else 0.0
	var want := 0.0
	var rate := 2.4
	if go > 0.1:
		want = WALK if walks or go < 0.5 else (CANTER if _pushed > 1.6 and _ahead > 11.0 else TROT)
		if fast and not walks: want = CANTER if blown or wind <= 0.0 else top()
		want = minf(want, top())
		if cart: want = minf(want, cart.top())
		if load_on: want = minf(want, 9.0)
		rate = 3.6 if speed < TROT else 3.0
		# It looks where it goes and does not run into a wall.
		var room := maxf(0.0, _ahead - 0.25)
		if want * want > 11.0 * room:
			want = minf(want, sqrt(11.0 * room))
			if _fence > 0.0 and room > 1.3 or _leaping > 0.0: want = maxf(want, minf(speed, CANTER))
			elif room < 0.4:
				want = 0.0
				refuses = "wall" if refuses == "" else refuses
		if want < speed: rate = 9.0 if _ahead < 9.0 else 3.0
	elif go < -0.1:
		want = 0.0 if speed > 0.25 else -BACKS * (0.6 if cart else 1.0)
		rate = 8.0 if speed > 0.25 else 2.0
	elif speed < 0.0: rate = 5.0
	if flying: rate = 0.0
	speed = move_toward(speed, want, rate * dt)
	if speed < -0.1 and not _behind_free(): speed = 0.0
	var most := _turns()
	if cart: most *= 0.55 if absf(speed) > 0.3 else 0.25
	if go > 0.1 and _round != 0.0 and turn * _round >= 0.0: turn = clampf(turn + _round * 0.75, -1.0, 1.0)
	spin = move_toward(spin, turn * most, dt * 9.0) if not flying else 0.0
	_turn(spin * dt)
	_among(dt)
	if cart and not cart.allows(self, dt):
		speed = move_toward(speed, 0.0, 14.0 * dt)
		refuses = "wall"
	else: _go(dt)
	_settle(dt)
	_tires(dt)
	_remember(dt, go)
	velocity = forward() * speed
	_dress()


func _turns() -> float:
	var v := absf(speed)
	for i in range(1, TURNS.size()):
		if v <= TURNS[i][0]: return lerpf(TURNS[i - 1][1], TURNS[i][1], inverse_lerp(TURNS[i - 1][0], TURNS[i][0], v))
	return TURNS[-1][1]


func _behind_free() -> bool:
	return not is_nan(_floor(global_position - forward() * (_long + 0.7), global_position.y))


func _tires(dt: float) -> void:
	if speed > CANTER + 0.6: wind = maxf(0.0, wind - dt / breath())
	elif speed < CANTER - 1.0: wind = minf(1.0, wind + dt / (26.0 if speed > 2.5 else 14.0))
	if wind <= 0.0 and not blown:
		blown = true
		if mode == RIDDEN: game.note("%s is out of breath. Let it trot for a while." % title)
	elif wind > 0.35: blown = false
	_steps(dt)


## Each hoof is heard when it comes down.
func _hoof_down(_foot: int, at: Vector3, hard: float) -> void:
	if away > 75.0 or game.page not in ["", "talk"]: return
	game.cues.play("hoof_stone" if game.world.surface_at(at) in ["stone", "tile", "wood"] else "hoof_earth", at, 11.0 * (1.0 - hard))


## Hooves, as loud as it goes.
func _steps(dt: float) -> void:
	if flying or absf(speed) < 0.4: return
	_hoof -= dt * absf(speed)
	if _hoof > 0.0: return
	_hoof = 1.0 if speed < 2.5 else (1.5 if speed < 5.5 else 2.6)
	var on: String = game.world.surface_at(global_position)
	if not body.has_signal("hoof"): game.cues.play("hoof_stone" if on in ["stone", "tile", "wood"] else "hoof_earth", global_position, 9.0 if speed < 2.5 else (4.0 if speed < 5.5 else 0.0))
	if mode == RIDDEN: game.watch.noise(global_position, (5.0 if speed < 2.5 else (12.0 if speed < 5.5 else 24.0)) * (1.25 if on == "stone" else 0.9), "step")


## How high the thing is that it would run into next, if that can be jumped, or 0.
func _fence_ahead() -> float:
	if _ahead > 9.0: return 0.0
	var high := 0.0
	for more: float in [0.12, 0.3, 0.5]:
		var over := global_position + forward() * (_long + THICK + _ahead + more)
		var hit: Dictionary = game.ray(over + Vector3(0, 2.6, 0), over + Vector3(0, 0.2, 0), 1)
		if hit: high = maxf(high, hit.position.y - global_position.y)
	return high if high > 0.35 and high <= LEAPS else 0.0


## Over what lies before it. Pressed early, it jumps when it gets there. At a
## stand, with nothing to jump over, it rears instead, and whoever holds its
## reins lets go. Says whether it jumps.
func jump() -> bool:
	if flying or cart: return false
	_ahead = _see_ahead(10.0)
	_fence = _fence_ahead()
	if _fence == 0.0 and speed < 2.8:
		body.act("rear")
		_busy = 0.9
		game.cues.play("neigh", global_position, 4.0)
		return false
	if _fence == 0.0 and _ahead < 2.0:
		body.act("shy")
		game.note("That is too high for %s." % title)
		return false
	_leaping = 2.5
	_try_leap()
	return true


## Takes off, if this is the place for it.
func _try_leap() -> void:
	var up := sqrt(2.0 * FALLS * maxf(0.85, _fence + 0.25))
	var go_on := maxf(speed, 5.0)
	var long := go_on * 2.0 * up / FALLS
	if _fence > 0.0 and _ahead > maxf(0.9, long * 0.32): return
	_leaping = 0.0
	# And where does it come down? Nobody jumps into a wall or a canal.
	var dir := forward()
	var room := false
	for part: float in [1.0, 0.8, 1.2]:
		var to := _floor(global_position + dir * long * part, global_position.y + 0.8)
		if not is_nan(to) and _fits(Vector3(global_position.x, to, global_position.z) + dir * long * part, yaw):
			go_on *= part
			room = true
			break
	if not room:
		body.act("shy")
		game.note("There is no room to land there.")
		return
	speed = go_on
	lift = up
	flying = true
	game.cues.play("cloth", global_position)


## Seconds since something went well are kept as places to go back to.
func _remember(dt: float, go: float) -> void:
	_good_in -= dt
	if _good_in <= 0.0 and not flying:
		_good_in = 0.5
		if _fits(global_position, yaw) and not is_nan(_under):
			_good.append(Transform3D(Basis(Vector3.UP, yaw), global_position))
			if _good.size() > 12: _good.pop_front()
	# Wedged so that it can neither go nor turn: out of it, without being asked.
	_stuck = _stuck + dt if not _fits(global_position, yaw) and (absf(go) > 0.2 or absf(speed) < 0.25) else 0.0
	if _stuck > 1.0: reset()


## Out of whatever it has got into.
func reset() -> void:
	_stuck = 0.0
	speed = 0.0
	flying = false
	lift = 0.0
	while not _good.is_empty():
		var t: Transform3D = _good.pop_back()
		if t.origin.distance_to(global_position) < 0.7 and not _good.is_empty(): continue
		yaw = t.basis.get_euler().y
		if _fits(t.origin, yaw):
			global_position = t.origin
			_dress()
			return
	put(game.ways.nearest(global_position), yaw)


## Straight to a place, on its feet.
func put(at: Vector3, to: float) -> void:
	_set_body_active(true)
	_settled = false
	_dressed_static = false
	_way.clear()
	speed = 0.0
	spin = 0.0
	flying = false
	lift = 0.0
	wild = 0.0
	yaw = to
	pitch = 0.0
	var under: Dictionary = game.ray(at + Vector3(0, 1.2, 0), at - Vector3(0, 2.5, 0), 1)
	global_position = under.position if under else at
	if not _fits(global_position, yaw):
		for i in 24:
			var off := Vector3(0.45 + 0.3 * (i / 8), 0, 0).rotated(Vector3.UP, TAU * i / 8.0)
			for turn: float in [0.0, PI * 0.5, 0.8, -0.8]:
				var y := _floor(global_position + off, global_position.y)
				if is_nan(y) or not _fits(Vector3(global_position.x + off.x, y, global_position.z + off.z), yaw + turn): continue
				global_position = Vector3(global_position.x + off.x, y, global_position.z + off.z)
				yaw += turn
				_dress()
				return
	_dress()


func _dress() -> void:
	global_basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	# The body stands upright and finds the slope with its own hooves.
	body.rotation.x = -pitch
	body.move(forward() * speed, spin)


# ----------------------------------------------------- by itself, or led

## On its own along the ways, to somebody or away from something.
func send(way: PackedVector3Array, pace: float, as_: int) -> void:
	_set_body_active(true)
	_settled = false
	_dressed_static = false
	_way = way
	_leg = 1
	_pace = pace
	mode = as_


func walking() -> bool:
	return _leg < _way.size()


func arrived() -> bool:
	return not walking()


func _follow(dt: float) -> void:
	# It looks a little way along, so that it takes a corner in a curve.
	while _leg < _way.size() and _flat(_way[_leg] - global_position).length() < 1.1 + speed * 0.22: _leg += 1
	var goal: Vector3 = _way[mini(_leg, _way.size() - 1)]
	var to := _flat(goal - global_position)
	var left := to.length()
	for i in range(_leg + 1, _way.size()): left += _way[i].distance_to(_way[i - 1])
	var turn := wrapf(atan2(-to.x, -to.z) - yaw, -PI, PI)
	var want := minf(_pace, sqrt(maxf(0.0, left - 0.4) * 6.0))
	if absf(turn) > 0.8: want = minf(want, 2.2)
	for who: Node3D in game.around(global_position + forward() * (_long + 0.9), 0.9):
		if who.up(): want = minf(want, 0.7)
	if _leg >= _way.size() and left < 0.9: want = 0.0
	speed = move_toward(speed, want, dt * (4.0 if want > speed else 7.0))
	spin = clampf(turn * 3.0, -_turns() * 1.3, _turns() * 1.3)
	yaw = wrapf(yaw + spin * dt, -PI, PI)
	var step_to := global_position + forward() * speed * dt
	if _fits(step_to, yaw):
		global_position = step_to
	else:
		# Curve clipped a wall or corner: slide along the navigation mesh cleanly without dropping _way.
		var safe: Vector3 = game.ways.nearest(step_to)
		var slide: Vector3 = safe if safe.distance_to(step_to) < 3.5 else game.ways.nearest(goal)
		global_position = global_position.move_toward(Vector3(slide.x, global_position.y, slide.z), maxf(speed, 2.5) * dt)
	_settle(dt)
	if flying and mode != RIDDEN and lift < -6.0:
		# Not off a quay by itself.
		put(game.ways.nearest(goal), yaw)
	velocity = forward() * speed
	_steps(dt)
	_dress()
	if want == 0.0 and speed < 0.1: _way.clear()


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


## Under somebody who walks as walkers do: his way is its way.
func carry(who: Node3D, dt: float) -> void:
	_set_body_active(away < 120.0)
	_settled = false
	_dressed_static = false
	global_position = who.global_position
	var v: Vector3 = who.velocity
	v.y = 0.0
	speed = v.length()
	var was := yaw
	if speed > 0.3: yaw = lerp_angle(yaw, atan2(-v.x, -v.z), 1.0 - exp(-4.5 * dt))
	elif who._face != null: yaw = lerp_angle(yaw, who.rotation.y, 1.0 - exp(-2.0 * dt))
	spin = wrapf(yaw - was, -PI, PI) / maxf(dt, 0.001)
	if away < 60.0 and (Engine.get_physics_frames() + id) % 3 == 0:
		var a := _floor(global_position + forward() * _long, global_position.y)
		var b := _floor(global_position - forward() * _long, global_position.y)
		if not is_nan(a) and not is_nan(b): pitch = lerpf(pitch, clampf(atan2(a - b, 2.0 * _long), -0.5, 0.5), 0.3)
	velocity = v
	if away < 70.0: _steps(dt)
	global_basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	body.rotation.x = -pitch
	body.move(forward() * speed, spin)


## Every frame in which nobody rides it.
func tick(dt: float) -> void:
	var frame: int = Engine.get_physics_frames()
	if mode == DEAD:
		visible = away < 420.0
		if _body_lod != 2 and away >= 80.0:
			_body_lod = 2
			body.detail(2)
		# The horse advances its own fall clock, even beyond the idle radius.
		_set_body_active(not body._fallen)
		return
	if _busy > 0.0: _busy = maxf(0.0, _busy - dt)
	if (mode == COMING or mode == HOME or mode == BOLTING) and walking():
		visible = away < 420.0
		_set_body_active(away < 150.0)
		_settled = false
		_dressed_static = false
		if (frame + id) % 20 == 0:
			var nl: int = 0 if away < 20.0 else (1 if away < 60.0 else 2)
			if nl != _body_lod:
				_body_lod = nl
				body.detail(nl)
		_follow(dt)
		return
	if mode == BOLTING: mode = LOOSE
	if speed != 0.0:
		speed = move_toward(speed, 0.0, dt * 6.0)
		_settled = false
		_dressed_static = false
	if wind < 1.0:
		wind = minf(1.0, wind + dt / 14.0)
		if wind > 0.35: blown = false
	# Sleep out-of-range stationary horses (including their procedural IK child).
	if away > 90.0 and not flying and speed == 0.0 and _busy <= 0.0:
		if (frame + id) % 30 == 0:
			visible = away < 420.0
			if _body_lod != 2:
				_body_lod = 2
				body.detail(2)
		_set_body_active(false)
		return
	visible = true
	_set_body_active(true)
	if (frame + id) % 20 == 0:
		var nl: int = 0 if away < 20.0 else (1 if away < 60.0 else 2)
		if nl != _body_lod:
			_body_lod = nl
			body.detail(nl)
	if flying or not _settled:
		_settle(dt)
		if not flying and speed == 0.0: _settled = true
		_dressed_static = false
	spin = 0.0
	velocity = Vector3.ZERO
	if not _dressed_static or speed > 0.0:
		_dress()
		if speed == 0.0 and not flying: _dressed_static = true
	_idle -= dt
	if _idle > 0.0 or _busy > 0.0: return
	_idle = _rng.randf_range(6.0, 16.0)
	if mode == TIED: body.pose(_one(["tied", "rest", "tied"]))
	elif mode == LOOSE: body.pose(_one(["graze", "stand", "graze", "rest"]) if game.world.surface_at(global_position) == "earth" else "stand")
	if _rng.randf() < 0.12 and away < 30.0: game.cues.play("snort", global_position, 6.0)


# -------------------------------------------------------------------- harm

func hurt(much: float, from: Vector3) -> void:
	if mode == DEAD: return
	health -= much
	if health <= 0.0:
		_die()
		return
	game.cues.play("neigh", global_position)
	if from != Vector3.INF: frighten(0.75 + much * 0.004, from)


func _die() -> void:
	_set_body_active(true)
	_settled = false
	_dressed_static = false
	health = 0.0
	mode = DEAD
	speed = 0.0
	velocity = Vector3.ZERO
	_way.clear()
	body.act("fall")
	body.pose("down")
	body.move(Vector3.ZERO, 0.0)
	game.cues.play("neigh", global_position)
	game.cues.play("body_fall", global_position)
	# What lies there is low: one steps over it.
	for s: CollisionShape3D in [_fore, _hind, _man]: s.set_deferred("disabled", true)
	died.emit()


## Something loud or bright. `much` 0 to 1; what is over its nerve is fear.
func frighten(much: float, from: Vector3) -> void:
	if mode == DEAD or _busy > 0.0: return
	_set_body_active(true)
	_settled = false
	_dressed_static = false
	var fear := much - nerve() + _rng.randf_range(-0.08, 0.08)
	if fear <= 0.0:
		body.look_at_point(from)
		return
	_busy = 1.0
	game.cues.play("neigh", global_position, 3.0)
	if mode == RIDDEN:
		if fear > 0.45 and not gear.has("saddle") or fear > 0.7:
			body.act("rear")
			speed = minf(speed, 2.0)
			threw.emit("fright")
			return
		if speed < 1.5: body.act("rear" if fear > 0.2 else "shy")
		wild = clampf(fear * 7.0, 0.8, 3.2)
		if cart: wild = minf(wild, 1.2)
		return
	if mode == TIED:
		body.act("shy")
		return
	if mode == LED: return
	run_from(from, 26.0 + 30.0 * fear)


func run_from(from: Vector3, far: float) -> void:
	var out := _flat(global_position - from)
	if out.length() < 0.5: out = -forward()
	for turn: float in [0.0, 0.7, -0.7, 1.5, -1.5]:
		var to: Vector3 = game.ways.nearest(global_position + out.normalized().rotated(Vector3.UP, turn) * far)
		var way: PackedVector3Array = game.ways.find(global_position, to)
		if way.size() > 1:
			body.pose("stand")
			send(way, top() * 0.8, BOLTING)
			return


## Room over its back for somebody who sits there.
func manned(on: bool) -> void:
	_man.set_deferred("disabled", not on)


func pack() -> Dictionary:
	return {"id": id, "kind": kind, "seed": seed, "title": title, "stolen": stolen, "known_at": known_at, "trust": trust, "wind": wind, "health": health,
		"gear": gear.duplicate(), "fed_on": fed_on, "groomed_on": groomed_on, "at": global_position, "yaw": yaw}


func unpack(d: Dictionary) -> void:
	for key: String in ["title", "stolen", "known_at", "trust", "wind", "health", "gear", "fed_on", "groomed_on"]:
		if d.has(key): set(key, d[key])


func _one(of: Array) -> Variant:
	return of[_rng.randi() % of.size()]
