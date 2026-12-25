extends Node3D
## Crossbow bolts in the air. They fall, they take their time, and a step to
## the side is enough at range.

const SPEED := 52.0

var game: Node3D
var _air: Array[Dictionary] = []


func loose(by: Node3D, from: Vector3, at: Vector3, moving: Vector3) -> void:
	var time := from.distance_to(at) / SPEED
	var aim := at + moving * time * 0.55 + Vector3(0, 4.9 * time * time, 0)
	aim += Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * from.distance_to(at) * 0.008 / game.level().sight
	var node := MeshInstance3D.new()
	var shaft := BoxMesh.new()
	shaft.size = Vector3(0.018, 0.018, 0.42)
	node.mesh = shaft
	add_child(node)
	node.global_position = from
	_air.append({"node": node, "at": from, "v": (aim - from).normalized() * SPEED, "left": 2.2, "by": by})
	game.cues.play("twang", from)


func tick(dt: float) -> void:
	for b in _air.duplicate():
		b.left -= dt
		b.v.y -= 9.8 * dt
		var next: Vector3 = b.at + b.v * dt
		var hit: Dictionary = game.ray(b.at, next, 1 | 4 | 16)
		if hit:
			var shield: Node3D = game.player.holding
			if hit.collider == game.player and shield and (b.at - game.player.global_position).normalized().dot(game.player.forward()) > 0.2:
				game.cues.play("impact_body", hit.position)
				game.reach.grab.lost()
				game.killed(shield, b.v.normalized(), "bolt")
			elif hit.collider == game.player: _at_player(b.at)
			elif hit.collider.has_meta("horse"): game.riding.shot(hit.collider.get_meta("horse"), 30.0, b.at, hit.position)
			else: game.cues.play("bolt_hit", hit.position)
		if hit or b.left <= 0.0:
			_air.erase(b)
			b.node.queue_free()
			continue
		b.at = next
		b.node.global_position = next
		b.node.look_at(next + b.v)


func clear() -> void:
	for b in _air: b.node.queue_free()
	_air.clear()


## A step aside at the right moment is enough. Bare hands stop no bolt.
func _at_player(from: Vector3) -> void:
	if game.fight.safe(): game.cues.play("swing", from)
	else: game.player.hurt(30.0, from)
