extends RefCounted
## A shoulder, riposte or throw moves one fighter along a short lane.
## Resolve the nearest obstruction on each physics step. Nobody at the
## predicted destination is committed until the moving body reaches them.
const FLAT := Vector3(1, 0, 1)
const RADIUS := 0.285
const WIDTH := 0.64
const DRAG := 7.5

var way: Vector3
var speed: float
var _start_y: float


func _init(direction: Vector3, metres_per_second: float, height: float) -> void:
	way = (direction * FLAT).normalized()
	speed = metres_per_second
	_start_y = height


func advance(who: Node3D, dt: float) -> bool:
	var game: Node3D = who.game
	if who.held_by or not game.fight.after(who) or is_instance_valid(who.steed): return false
	var start := who.global_position
	var next := maxf(0.0, speed - DRAG * dt)
	var travel := (speed + next) * 0.5 * minf(dt, speed / DRAG)
	var scan := lane(who, way, travel)
	var stop: float = scan.distance
	var wall: Dictionary = scan.wall
	var low: bool = scan.low
	var partner: Node3D = scan.partner
	var to := start + way * stop
	var floor_hit: Dictionary = game.ray(to + Vector3.UP * 0.29, to - Vector3.UP * 0.51, 1)
	# No pathfinding shortcut over a railing, a pit or a roof edge.
	if floor_hit.is_empty() or floor_hit.normal.y < 0.58: return false
	to.y = floor_hit.position.y
	who._track = to
	who._drop = 0.0
	if partner:
		if game.fight.after(partner):
			partner.stun(0.85)
			partner._shove = way * minf(3.5, speed * 0.68)
			partner.person.act("rock")
			partner.person.reel(way, 1.1, "body")
			_hit(who, "fold", to.lerp(partner.global_position, 0.5) + Vector3.UP, -way)
		return false
	if wall:
		game.cues.hit(game.stuff_of(wall), wall.position)
		game.fx.dust(wall.position, wall.normal, 0.65)
		_hit(who, "buckle" if low else "rock", wall.position, wall.normal)
		return false
	if _start_y - to.y >= 0.30:
		_hit(who, "buckle", to + Vector3.UP * 0.18, Vector3.UP)
		return false
	speed = next
	return speed > 0.05


func _hit(who: Node3D, reaction: String, point: Vector3, normal: Vector3) -> void:
	var game: Node3D = who.game
	who.stun(1.6 if reaction == "rock" else 1.1)
	who.person.act(reaction)
	who.person.reel(-way, 0.84, "head" if reaction == "rock" else "body")
	game.cues.play("impact_body", point)
	game.fx.impact_at(point, normal, 0.9)
	# Keep a subsequent player hit or defence cue in control of the lens.
	if not game.fight.striking() and not is_instance_valid(game.fight.cue) and not game.view.showing_finish():
		game.view.jolt(0.22)

## A prediction must never stun an onlooker or move either actor.
static func lane(who: Node3D, way: Vector3, travel: float) -> Dictionary:
	var game: Node3D = who.game
	var start := who.global_position
	var stop := travel
	var wall: Dictionary
	var low := false
	# Shoulder and thigh height distinguish a wall from a bench or table.
	# A stair tread lower than the shin is sampled as floor below.
	for height: float in [1.16, 0.38]:
		var from := start + Vector3.UP * height
		var hit: Dictionary = game.ray(from, from + way * (travel + RADIUS), 1)
		if hit.is_empty(): continue
		var room := maxf(0.0, from.distance_to(hit.position) - RADIUS)
		if room > stop or (not wall.is_empty() and room >= stop - 0.015): continue
		stop = room
		wall = hit
		low = height < 1.0
	var partner: Node3D
	for g: Node3D in game.around(start, travel + 1.15):
		if g == who or not g.up() or g.held_by or g.climbing or is_instance_valid(g.steed): continue
		var offset := g.global_position - start
		if absf(offset.y) > 0.72: continue
		var along := offset.dot(way)
		var side := (offset * FLAT - way * along).length_squared()
		if along <= 0.0 or side >= WIDTH * WIDTH: continue
		var room := maxf(0.0, along - sqrt(WIDTH * WIDTH - side))
		if room >= stop or not game.clear(who.eye(), g.eye()): continue
		partner = g
		stop = room
	return {"distance": stop, "wall": wall, "low": low, "partner": partner}


static func preview(who: Node3D, way: Vector3, speed: float) -> Dictionary:
	var origin := who.global_position
	var path := lane(who, way, speed * speed / (2.0 * DRAG))
	var length: float = path.distance
	var end := origin
	var blocked: bool = not path.wall.is_empty() and path.partner == null
	for i in range(1, 7):
		var point := origin + way * (length * float(i) / 6.0)
		point.y = end.y
		var floor_hit: Dictionary = who.game.ray(point + Vector3.UP * 0.29, point - Vector3.UP * 0.51, 1)
		if floor_hit.is_empty() or floor_hit.normal.y < 0.58:
			blocked = true
			path.partner = null
			break
		end = floor_hit.position
		if origin.y - end.y >= 0.30:
			blocked = true
			path.partner = null
			break
	return {"start": origin, "end": end, "way": way, "wall": blocked, "actor": path.partner}
