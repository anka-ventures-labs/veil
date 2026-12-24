extends RefCounted
## Where to go and how to get there: the point the mission wants, or one the
## player set on the map, the way to it on foot, and the cards that say that
## a mission has begun, moved on or been done.

## Seconds between two looks at the way.
const EVERY := 1.2
## What `tracked` begins with when it is a point set on the map: "@12.0,33.5".
const PIN := "@"

var game: Node3D
## The way on foot, from the player to the target. Empty if there is none.
var route := PackedVector3Array()
var metres := 0.0
## Cards waiting to be shown: {kind: begun, step, done or act, title, text, left, long}
var cards: Array[Dictionary] = []
var _clock := 0.0


func _init(of: Node3D) -> void:
	game = of


## {at, name, kind: mission, pin or person}, or empty.
func target() -> Dictionary:
	var id: String = game.state.tracked
	if id.begins_with(PIN):
		var p: PackedStringArray = id.substr(1).split(",")
		var at := Vector3(p[0].to_float(), 0.0, p[1].to_float())
		return {"at": game.ways.nearest(at + Vector3(0, _height(at), 0)), "name": "Waypoint", "kind": "pin"}
	if id == "trader": return {"at": game.marks.of("trader")[0].at, "name": "Ma Kuan, trader", "kind": "person"}
	if id == "hideout": return {"at": _shelter(), "name": "Shelter", "kind": "pin"}
	if id != "":
		var who: Node3D = game.court.who(id)
		if who and who.up() and not who.gone_away: return {"at": who.global_position, "name": who.title, "kind": "person"}
		return {}
	var row: Dictionary = game.missions.followed()
	if row.is_empty(): return {}
	var mark: Dictionary = game.missions.step_of(row.id).get("mark", {})
	var to: Variant = game.find(mark)
	if to == null: return {}
	var f: Node3D = game.court.who(mark.who) if mark.has("who") else null
	return {"at": to, "name": f.title.left(1).to_upper() + f.title.substr(1) if f else "", "kind": "mission"}


func _height(at: Vector3) -> float:
	var land: Variant = game.world.get("country")
	return land.height(at.x, at.z) if land else 0.0


func _shelter() -> Vector3:
	if game.state.base >= 0: return game.home_at()
	var me: Vector3 = game.player.global_position
	var best: Vector3 = game.marks.of("hideout")[0].at
	for m: Dictionary in game.marks.of("hideout"):
		if m.at.distance_to(me) < best.distance_to(me): best = m.at
	return best


## Sets a point on the map to go to, or takes it away if it was there already.
func pin(x: float, z: float) -> void:
	var was: Dictionary = target() if game.state.tracked.begins_with(PIN) else {}
	if not was.is_empty() and Vector2(was.at.x - x, was.at.z - z).length() < 14.0: game.state.tracked = ""
	else: game.state.tracked = "%s%.1f,%.1f" % [PIN, x, z]
	look()


func look() -> void:
	route = PackedVector3Array()
	metres = 0.0
	var to := target()
	if to.is_empty(): return
	var me: Vector3 = game.player.global_position
	metres = me.distance_to(to.at)
	if metres < 4.0:
		if game.state.tracked.begins_with(PIN):
			game.state.tracked = ""
			game.note("You have reached your waypoint.")
		return
	var end: Vector3 = game.ways.nearest(to.at)
	var way: PackedVector3Array = game.ways.find(me, end)
	# A way that ends far from where it should is worse than none.
	if way.size() < 2 or way[-1].distance_to(end) > 12.0: return
	route = way
	metres = 0.0
	for i in range(1, way.size()): metres += way[i - 1].distance_to(way[i])


func tick(dt: float) -> void:
	_clock -= dt
	if _clock <= 0.0:
		_clock = EVERY
		look()


# -------------------------------------------------------------------- cards

func card(kind: String, title: String, text := "") -> void:
	# A step is only worth saying if nothing larger waits to be said.
	if kind == "step" and not cards.is_empty(): return
	var long: float = {"begun": 7.5, "done": 4.0, "step": 4.5}[kind]
	cards.append({"kind": kind, "title": title, "text": text, "left": long, "long": long})


## Called while the game is played, so that no card runs out behind a page.
func turn(dt: float) -> void:
	if cards.is_empty(): return
	cards[0].left -= dt
	if cards[0].left <= 0.0: cards.pop_front()
