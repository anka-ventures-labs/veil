extends "res://game/people/civilian.gd"
## Somebody with a name: one of the six, or a friend. Keeps to an hour book of
## real places, and to a refuge when the day goes wrong.

var row: Dictionary
var stop := {}
## Hour count (day * 24 + hour) until which the book is shut.
var wary_until := -1.0
var gone_away := false
## Walking with the player, or showing the way: scenes.gd moves them.
var with_me := false

var _there := false


func begin(data: Dictionary) -> void:
	row = data
	title = data.name
	add_to_group("figures")
	keep_hours(true)


func talk_id() -> String:
	return row.talk if row.has("talk") and not gone_away else ""


func wary() -> bool:
	return wary_until > game.state.day * 24.0 + game.state.hour


func keep_hours(at_once: bool) -> void:
	if is_in_group("brawlers"): return
	var next := {}
	if wary(): next = row.refuge
	else: next = _stop_at(game.state.hour)
	if next == stop and not at_once: return
	# On a first appearance there is no journey from the invisible
	# placeholder. Roshan must already be with the caravan, for example.
	if not visible and stop.get("away", false): at_once = true
	stop = next
	_there = false
	pose("idle")
	face(null)
	watch_point(null)
	var to: Vector3 = place()
	var hidden_now: bool = stop.get("away", false)
	if at_once:
		jump_to(to)
		visible = not hidden_now
		body.collision_layer = LAYER if visible else 0
	else:
		visible = true
		body.collision_layer = LAYER
		go(to, stop.get("pace", 1.15))


func _stop_at(hour: float) -> Dictionary:
	var next: Dictionary = row.day[-1]
	for s: Dictionary in row.day:
		if s.from <= hour and game.story.holds(s.get("when", [])): next = s
	return next


## Where he will be at an hour of the day.
func place_at(hour: float) -> Vector3:
	var then := _stop_at(fposmod(hour, 24.0))
	return game.spot(then.place, then.get("off", [0, 0, 0]))


func place() -> Vector3:
	return game.spot(stop.place, stop.get("off", [0, 0, 0]))


func think(_dt: float) -> void:
	if game.training and game.training.master==self: return
	if not up() or gone_away or with_me or is_in_group("brawlers"): return
	keep_hours(false)
	if walking() or _there: return
	if global_position.distance_to(place()) > 3.0 and not _there:
		go(place(), stop.get("pace", 1.15))
		return
	_there = true
	if stop.get("away", false):
		visible = false
		body.collision_layer = 0
		return
	pose(stop.get("pose", "idle"))
	face(global_position + Basis(Vector3.UP, game.world.place(stop.place).get("yaw", 0.0) + float(stop.get("turn", 0.0))) * Vector3(0, 0, 4))


## An attempt was made. He keeps indoors for a day, with the doors watched.
func scare() -> void:
	wary_until = game.state.day * 24.0 + game.state.hour + 20.0
	keep_hours(false)
	pace = 2.6


func pockets() -> Array:
	return game.court.pockets(row.id)


func pack() -> Dictionary:
	var out := super()
	out.merge({"id": row.id, "wary": wary_until, "gone": gone_away}, true)
	return out


func unpack(data: Dictionary) -> void:
	wary_until = data.wary
	gone_away = data.gone
	stop = {}
	keep_hours(true)
	jump_to(data.at)
	if gone_away:
		visible = false
		body.collision_layer = 0
	if data.life != Life.UP: go_down(data.life == Life.DEAD, forward())
