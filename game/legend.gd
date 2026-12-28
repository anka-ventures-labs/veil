extends RefCounted
## What the city believes about the stranger on the ridge. Two numbers, and
## they pull apart: `fear` grows from what nobody can explain, `known` from
## what somebody saw. Fear makes the watch hesitate and keeps men out of dark
## lanes. Being known puts up posts, lamps and drawings of a face.

const NAMES := ["Nobody", "The Ridge Demon", "The Ghost", "The Ghost of Cloud Mountain"]
const SAID := ["", "At the mill they whisper about a demon on the ridge.", "Nobody says \"demon\" any more. They say \"the Ghost\", and look at the mountain.",
	"Mothers use you to get children indoors. Officials use you to explain their honesty."]
const FAME := [0.0, 0.10, 0.34, 0.72]
## A shot that nobody could place, by whom it struck.
const UNSEEN := {"watch": 0.03, "figure": 0.12}

var game: Node3D
var state: RefCounted
var _seen_at := -999.0
var _was_hunted := false


func _init(of: Node3D) -> void:
	game = of
	state = of.state


var fear: float:
	get: return state.legend.fear
var known: float:
	get: return state.legend.known


func title() -> String:
	return NAMES[stage()]


func stage() -> int:
	return int(state.legend.stage)


func at_least(name_: int) -> void:
	if fear < FAME[name_]: add("fear", FAME[name_] - fear + 0.001)


func add(what: String, much: float) -> void:
	state.legend[what] = clampf(float(state.legend[what]) + much, 0.0, 1.0)
	var fame := maxf(fear, known * 0.7)
	while stage() < FAME.size() - 1 and fame >= FAME[stage() + 1]:
		state.legend.stage = stage() + 1
		game.note(SAID[stage()])
		game.cues.play("learnt")


## Somebody was killed. How it is told depends on who saw it done.
func killed(who: Node3D, how: String) -> void:
	var seen: bool = game.watch.hunted() or state.elapsed - _seen_at < 12.0
	if seen:
		add("known", 0.05)
		return
	var kind := "watch" if who.is_in_group("watch") else ("figure" if who.is_in_group("figures") else "")
	if kind == "": add("fear", 0.02)
	else: add("fear", UNSEEN[kind] * (1.0 if how == "shot" else 0.5))
	if game.world.night > 0.5 and game.light_at(who.global_position) < 0.25: add("fear", 0.02)


## A shot that struck beside a man and let him live is worth more than one
## that did not: he tells it himself.
func spared() -> void:
	add("fear", 0.06)


func tick(_dt: float) -> void:
	var hunted: bool = game.watch.hunted()
	if hunted:
		if not _was_hunted and game.player.armed: add("known", 0.03)
		_seen_at = state.elapsed
	elif _was_hunted and not game.player.gone: add("fear", 0.015)
	_was_hunted = hunted


## Hours pass, and people have other things to talk about. The name stays.
func fade(hours: float) -> void:
	state.legend.known = maxf(0.0, known - hours * 0.004)
	state.legend.fear = maxf(FAME[stage()] * 0.6, fear - hours * 0.001)
