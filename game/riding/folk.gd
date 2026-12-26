extends "res://game/people/townsman.gd"
## People who belong to horses: whoever keeps a stable, and whoever rides past
## on the road. Robbed or frightened they do what anybody of the street does.

## "keeper" or "rider".
var job := "keeper"
var post := Vector3.ZERO
var looks := 0.0
## Where a rider is bound for.
var to := Vector3.ZERO
var quick := 4.0


func take_up(what: String, name_: String, at: Vector3, yaw: float) -> void:
	job = what
	title = name_
	post = at
	looks = yaw
	home = at
	field = {}
	errands = 99
	rotation.y = yaw
	add_to_group("townsfolk")


func talk_id() -> String:
	return ""


func think(dt: float) -> void:
	if not up() or busy > 0.0 or held_by or mood == Mood.BRAWL: return
	if mood in [Mood.FLEE, Mood.TELL, Mood.HOME]:
		super(dt)
		return
	if job == "rider":
		if not walking():
			if _flat_to(to) < 6.0: game.riding.road.rode_off(self)
			else: go(to, quick)
		return
	if walking(): return
	if global_position.distance_to(post) > 1.2:
		go(post, 1.4)
		return
	if away < 6.0 and not game.player.hidden:
		face(game.player.global_position)
		watch_point(game.player.eye())
		pose("idle")
	else:
		watch_point(null)
		face(post + Basis(Vector3.UP, looks) * Vector3(0, 0, -4))
		_rest -= dt
		if _rest <= 0.0:
			_rest = game.riding._rng.randf_range(9.0, 24.0)
			pose(game.riding._one(["idle", "work", "idle", "sweep"]))


func _flat_to(p: Vector3) -> float:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length()


## On his feet again after somebody pulled him out of the saddle.
func came_round() -> void:
	mood = Mood.OUT
	home = to if job == "rider" else post
	game.say(self, "Thief! That is my horse!", 40.0)
	game.cues.play("shout", eye())
	saw_at = game.player.global_position
	if game.crowd.nearest_guard(global_position) != null: tell(saw_at)
	else:
		mood = Mood.HOME
		go(home, 2.6)
