extends RefCounted
## The first ten minutes: one short line at a time, and the next only when the
## thing was done. The steps are in game/story/opening.json.

var game: Node3D
var _shown := 0.0


func _init(of: Node3D) -> void:
	game = of


func step() -> Dictionary:
	if game.state.know("taught"): return {}
	for s: Dictionary in game.story.opening:
		if not game.state.know("did." + s.id): return s
	return {}


## Whoever does as the hints say, up on the first platform, is left in peace:
## nobody looks up there until a shot is fired.
func sheltered() -> bool:
	return not step().is_empty() and game.state.tally.shots == 0 and game.player.global_position.y > 4.0 and game.player.on_lookout()


func tick(dt: float) -> void:
	var s := step()
	if s.is_empty(): return
	_shown += dt
	if game.story.holds(s.done) or (s.has("skip") and game.story.holds(s.skip)):
		game.state.facts["did." + s.id] = true
		_shown = 0.0
		if step().is_empty(): game.state.facts["taught"] = true


## The line for the screen, with the keys that are bound now.
func line(controls: GDScript) -> String:
	var s := step()
	if s.is_empty(): return ""
	var text: String = s.text
	for action: String in s.get("keys", []): text = text.replace("{" + action + "}", controls.hint(action))
	return text
