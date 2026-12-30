extends "res://game/people/civilian.gd"
## Somebody of Lingzhou with errands. Comes out of a gate, joins the others at
## a stall or in a queue, goes home, and minds what is done in front of them.

enum Mood { OUT, BUSY, HOME, FLEE, TELL, CHAT, DRINK, BRAWL }

const NAMES := {"merchant": "a stallholder", "farmer": "a porter", "servant": "a servant", "elder": "an old neighbour", "monk": "a monk",
	"townswoman": "a townswoman", "townsman": "a townsman"}
## How often one who saw it tells, by how the ward stands to the stranger, -3 to 3.
const TELLS := [1.0, 0.85, 0.65, 0.45, 0.2, 0.0, 0.0]

var mood := Mood.OUT
var field: Dictionary
var home := Vector3.ZERO
var errands := 3
## A stallholder stays put.
var stall: Dictionary = {}
## The group they are of, and which place in it is theirs. See sites.gd.
var site: Dictionary = {}
var slot := 0
var saw_at := Vector3.ZERO
var partner: Node3D

var _rest := 0.0
var _left := 0.0
var _calm := 0.0


func begin(into: Dictionary, from: Vector3, place_now: bool) -> void:
	field = into
	home = from
	title = NAMES.get(kind, "a townsman")
	add_to_group("townsfolk")
	if not stall.is_empty():
		var behind: Vector3 = stall.at
		if place_now: jump_to(behind)
		else: go(behind, 1.2)
		errands = 99
	else:
		var to := _next_place()
		# Nobody sees them come if they come from where he cannot look.
		if place_now or not game.crowd.in_view(to): jump_to(to)
		else: go(to, randf_range(1.05, 1.45))


## A place in a group, or for a few of them any spot of the street.
func _next_place() -> Vector3:
	if randf() > game.crowd.TOGETHER and kind != "farmer" or not game.crowd.place_for(self, field):
		site = {}
		return _somewhere()
	return game.crowd.file_place(site, slot) if site.kind == "file" else site.slots[slot].at


func talk_id() -> String:
	return "street" if mood in [Mood.OUT, Mood.BUSY, Mood.HOME] else ""


func _somewhere() -> Vector3:
	var b: Array = field.box
	return game.crowd.on_street(randf_range(b[0], b[2]), randf_range(b[1], b[3]))


func think(dt: float) -> void:
	if not up() or busy > 0.0 or held_by or mood in [Mood.DRINK, Mood.BRAWL]: return
	_calm = maxf(0.0, _calm - dt)
	match mood:
		Mood.OUT:
			if walking(): return
			mood = Mood.BUSY
			_rest = randf_range(5.0, 16.0)
			if not site.is_empty():
				_keep_company()
			elif not stall.is_empty():
				_rest = 8.0
				face(global_position + Vector3(sin(stall.yaw + PI), 0, cos(stall.yaw + PI)))
				pose("work" if randf() < 0.4 else "idle")
			elif field.what == "pray" and randf() < 0.6: pose("kneel")
			elif field.what == "work": pose("sweep" if kind == "servant" else "work")
			else:
				pose("idle")
				_turn_to_company()
		Mood.BUSY:
			if walking(): return
			if not site.is_empty():
				# A file goes when its men go, and a place that has closed is left.
				if site.kind == "file": return
				if held != "talk" and held != "listen" or randf() < 0.02: _keep_company(false)
			_rest -= dt
			if _rest > 0.0: return
			if not stall.is_empty():
				mood = Mood.OUT
				return
			errands -= 1
			mood = Mood.OUT
			pose("carry_pole" if kind == "farmer" else "idle")
			face(null)
			if errands <= 0: leave()
			else: go(_next_place(), randf_range(0.95, 1.4))
		Mood.HOME, Mood.FLEE:
			if walking(): return
			if mood == Mood.FLEE and away < 20.0 and _calm > 0.0:
				pose("kneel")
				return
			game.crowd.dismiss(self)
		Mood.TELL:
			_left -= dt
			var g: Node3D = game.crowd.nearest_guard(global_position)
			if g == null or _left < 0.0:
				leave()
				return
			if g.global_position.distance_to(global_position) < 4.0:
				act("point")
				game.watch.call_out(self, "report")
				game.watch.reported(saw_at, g)
				if g.mind != g.Mind.HUNT:
					g.search_at(saw_at, 40.0)
					g._know(saw_at)
				game.disguise.describe(game.state.worn, game.state.elapsed)
				leave()
			elif not walking() or bound_for().distance_squared_to(g.global_position) > 16.0: go(g.global_position, 3.4, true)


## What one does in a group: look where the others look.
func _keep_company(fresh := true) -> void:
	if fresh: _rest = randf_range(35.0, 100.0)
	if site.kind == "file":
		pose("carry_pole")
		face(site.ends[site.leg])
		return
	var s: Dictionary = site.slots[slot]
	face(s.look)
	pose("talk" if s.pose == "listen" and randf() < 0.2 else s.pose)


func _turn_to_company() -> void:
	for other: Node3D in game.around(global_position, 2.6):
		if other != self and other.up():
			face(other.global_position)
			if randf() < 0.5: pose("talk")
			return


func leave() -> void:
	mood = Mood.HOME
	stall = {}
	site = {}
	pose("idle")
	face(null)
	go(home, 1.3)


## Return home after a street fight, including after a save and reload.
func came_round() -> void:
	if mood == Mood.HOME: leave()


## Runs to the nearest of the watch with it.
func tell(where: Vector3) -> void:
	if not up() or mood in [Mood.FLEE, Mood.TELL, Mood.CHAT, Mood.BRAWL]: return
	saw_at = where
	site = {}
	stall = {}
	pose("idle")
	face(null)
	mood = Mood.TELL
	_left = 40.0


## Something terrible. Those who saw who did it may tell, unless the ward is
## with the stranger.
func fright(at: Vector3, saw_player: bool) -> void:
	if not up() or held_by or mood in [Mood.FLEE, Mood.TELL, Mood.BRAWL] or mood == Mood.CHAT and at.distance_to(global_position) > 30.0: return
	pose("idle")
	face(null)
	stall = {}
	site = {}
	_calm = 14.0
	act("startle")
	busy = 0.3
	saw_at = game.player.global_position if saw_player else at
	var tells: float = TELLS[game.crowd.standing(global_position) + 3] * (0.33 if game.state.know("lists.burnt") else 1.0)
	if saw_player and randf() < tells and game.crowd.nearest_guard(global_position) != null:
		mood = Mood.TELL
		_left = 40.0
		return
	mood = Mood.FLEE
	var out: Vector3 = home if home.distance_to(at) > 25.0 else global_position + (global_position - at).normalized() * 30.0
	go(out, randf_range(3.4, 4.6), true)
