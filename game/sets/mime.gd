extends Node
## The squad in the scenes that nobody has recorded: Vega at the gate and in the
## infirmary, Pike at the powder. Their lips go with the words that stand below,
## by tracks made from the words alone (game/story/mimed.json, written by
## `tools/install_opening_voices.py --words`). What they do with their hands and
## where they look is the scene's, as before.
const Speech := preload("res://game/sets/speech.gd")
const Lips := preload("res://game/sets/lips.gd")
const Cast32 := preload("res://people/v32/cast.gd")
const SQUAD := ["vega", "pike", "owens", "dolan"]
var speech := Speech.new()
var unit: Node
var _former := {}


## Whether this is such a scene.
static func fits(row: Dictionary) -> bool:
	return row.cast.values().any(func(c: Dictionary) -> bool: return c.get("who", "") in SQUAD)


func setup(c: Node) -> void:
	unit = c
	add_child(speech)
	speech.setup(unit, unit.book[unit.id], "Field")
	speech.book = unit.game.story.read("mimed")
	for tag: String in unit._cast:
		var p: Node3D = unit._cast[tag].person
		_former[p] = p.perform
		# Vega's own face may only come once she is near: get its lips ready now.
		if p.role in Cast32.SQUAD:
			var own: Array = Cast32.own(Cast32.SQUAD[p.role])
			if own: Lips.know(own[1])
		Lips.fit(p)
		p.perform = func(dt: float) -> void:
			# Words without a track keep the jaw that every talker in the street has.
			if speech.now == null or speech.book.has(speech.now.key): Speech.nod(p, speech.pose(p, tag, dt))


func cut(shot: Dictionary) -> void:
	speech.cut(shot, false)


func say(tag: String, words: String) -> void:
	speech.say(tag, words)


func close() -> void:
	speech.close()
	for p: Variant in _former:
		if not is_instance_valid(p): continue
		p.perform = _former[p]
		Lips.undo(p)
	Lips.forget()
