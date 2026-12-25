extends RefCounted
## Qigong: a stance, slow breathing, and a body that can do more afterwards.
## game/story/training.json has what is trained; state.training how far he is.
##
## The exercise is in time with the breath: hold the key while the ring fills,
## let go when it is full, and wait while it empties. Four times well done and the
## level is his. A breath that went wrong is taken again, nothing is lost by it.

const IN := 3.0
const OUT := 2.4
## How early or late he may let go, in seconds.
const EASY := 0.55
const ROUNDS := 4
## A level for each act from the second on, and one lesson in so many seconds of the game's clock.
const AGAIN := 480.0

var game: Node3D
var book: Array
## What is being trained now: {row, done, time, phase: "wait" "in" "out", says}, or empty.
var now := {}


func _init(of: Node3D) -> void:
	game = of
	book = game.story.read("training")


func level(id: String) -> int:
	return int(game.state.training.get(id, 0))


## What the levels are worth.
func wind() -> float: return 1.0 + 0.12 * level("breath")
func harm() -> float: return 1.0 - 0.07 * level("iron")


func _cap() -> int:
	return maxi(0, int(game.state.missions.act) - 1)


## Beside what the master has to say.
func offers(id: String) -> Array:
	return [{"say": "Teach me qigong", "act": menu}] if id == "hong" and game.state.know("hong.met") else []


func menu(line := "") -> void:
	var out: Array = []
	for row: Dictionary in book:
		var n := level(row.id)
		if n >= int(row.most): continue
		if n < _cap(): out.append({"say": "%s, level %d: %s. %d coins" % [row.name, n + 1, row.gain, _price(row)], "act": _begin.bind(row)})
	if line == "":
		if out.is_empty(): line = "You have learned all that I can teach you now. Go and use it. When you have seen more of the world, there is more."
		elif not _rested(): line = "Once a day is enough. Come back tomorrow."
		else: line = "Qigong is breathing, and standing still. It is harder than hitting people. What do you want to be stronger in?"
	if not _rested(): out = []
	out.append({"say": "Not now", "act": game.speak.bind("")})
	game.say_own(line, out)


func _price(row: Dictionary) -> int:
	return int(row.coin) * (level(row.id) + 1)


func _rested() -> bool:
	return game.state.elapsed - float(game.state.training.get("last", -1e9)) > AGAIN


func _begin(row: Dictionary) -> void:
	if not game.state.has("coin", _price(row)):
		menu("That is %d coins. The temple roof is not free." % _price(row))
		return
	game.speak("")
	game.equip("")
	game.player.crouch(false)
	now = {"row": row, "done": 0, "time": 0.0, "phase": "wait", "says": ""}
	game.player.begin("busy", 1e6, Callable())
	game.player.person.pose("qi")


## Is the exercise under way? Then the keys are for it.
func on() -> bool:
	return not now.is_empty()


func input(e: InputEvent) -> void:
	if e.is_action_pressed("pause") or e.is_action_pressed("jump"): stop("You stop. You can begin again whenever you like.")
	elif e.is_action_pressed("use") and now.phase == "wait": _turn("in", "")
	elif e.is_action_released("use") and now.phase == "in":
		if absf(now.time - IN) <= EASY: _good()
		else: _turn("wait", "Too early. Hold it until the ring is full." if now.time < IN else "Too late. Let go when the ring is full.")


func tick(dt: float) -> void:
	if now.is_empty(): return
	if game.player.doing != "busy" or game.watch.hunted():
		stop("The lesson was interrupted. You can begin again.")
		return
	now.time += dt
	match now.phase:
		"in": if now.time > IN + EASY: _turn("wait", "Too late. Let go when the ring is full.")
		"out": if now.time >= OUT:
			if now.done >= ROUNDS: _learnt()
			else: _turn("wait", "")
	if not now.is_empty(): game.player.person.at(breath())


## How full he is, 0 to 1.
func breath() -> float:
	match now.get("phase", ""):
		"in": return clampf(now.time / IN, 0.0, 1.0)
		"out": return 1.0 - clampf(now.time / OUT, 0.0, 1.0)
	return 0.0


## What to do at this moment, for the screen.
func says() -> String:
	return {"wait": "Hold {use} and breathe in", "in": "Let go of {use} now" if now.time > IN - EASY * 0.8 else "Keep holding {use}", "out": "Breathe out"}[now.phase]


func _turn(phase: String, words: String) -> void:
	now.phase = phase
	now.time = 0.0
	now.says = words


func _good() -> void:
	now.done += 1
	game.cues.play("choose")
	_turn("out", "Good.")


func stop(words: String) -> void:
	now = {}
	if game.player.doing == "busy": game.player.stop_doing()
	if words != "": game.note(words)


func _learnt() -> void:
	var row: Dictionary = now.row
	stop("")
	game.state.give("coin", -_price(row))
	game.state.training[row.id] = level(row.id) + 1
	game.state.training.last = game.state.elapsed
	game.state.health = game.state.full()
	game.player.stamina = 1.0
	game.cues.play("learnt")
	game.guide.card("done", "%s, level %d" % [row.name, level(row.id)], "%s   ·   %s" % [row.gain, row.line])
	game.autosave()
