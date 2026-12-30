extends RefCounted
## What people in the street say as somebody goes by: about him, if there is
## anything about him, or else about the hour, the news and their feet. The
## lines are in game/story/remarks.json, the first that fit are used.

const EVERY := Vector2(5.0, 13.0)

var game: Node3D
var rows: Array
var _clock := 6.0
var _bump := 0.0
var _said: Array[String] = []


func _init(of: Node3D) -> void:
	game = of
	rows = of.story.read("remarks")


func tick(dt: float) -> void:
	if not game.brawls.fighters.is_empty(): return
	_clock -= dt
	_bump = maxf(0.0, _bump - dt)
	var p: Node3D = game.player
	if p.speed() > 2.0 and _bump <= 0.0:
		for who: Node3D in game.around(p.global_position, 0.75):
			if who.is_in_group("townsfolk") and who.up():
				_bump = 4.0
				who.act("startle")
				_say(who, true)
				return
	if _clock > 0.0: return
	_clock = randf_range(EVERY.x, EVERY.y)
	if game.watch.hunted() or not game.spoken.is_empty(): return
	var near: Array[Node3D] = []
	for o: Node3D in game.around(p.global_position, 5.0):
		if o.is_in_group("townsfolk") and o.up() and (o.mood == o.Mood.OUT or o.mood == o.Mood.BUSY):
			near.append(o)
	if not near.is_empty(): _say(near[randi() % near.size()], false)


func _say(who: Node3D, bumped: bool) -> void:
	var fit: Array = []
	for row: Dictionary in rows:
		if row.when == ["bumped"]:
			if bumped: fit = [row]
			if bumped: break
			continue
		if not bumped and _holds(row.when): fit.append(row)
	if fit.is_empty(): return
	# What is wrong with him comes first. The rest takes turns with small talk.
	var pick: Dictionary = fit[0] if rows.find(fit[0]) < 5 else (fit[-1] if randf() < 0.4 else fit.pick_random())
	var lines: Array = pick.lines.filter(func(l: String) -> bool: return not l in _said)
	if lines.is_empty(): return
	var line: String = lines.pick_random()
	_said.append(line)
	if _said.size() > 30: _said.pop_front()
	game.say(who, line, 9.0)
	game.cues.play("murmur", who.eye())


func _holds(list: Array) -> bool:
	for line: String in list:
		var no := line.begins_with("!")
		var w := line.trim_prefix("!").split(" ")
		var yes: bool
		match w[0]:
			"running": yes = game.player.running
			"creeping": yes = game.player.crouched
			"raining": yes = game.world.rain > 0.3
			"bumped": yes = false
			"trust": yes = int(game.state.trust.get(game.ward, 0)) >= w[2].to_int()
			_: yes = game.story.holds([line.trim_prefix("!")])
		if yes == no: return false
	return true
