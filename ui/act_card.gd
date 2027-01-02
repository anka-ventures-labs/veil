extends RefCounted
## What is drawn about an Act: its title as it begins, the card as it ends, and
## the strength of its boss while he is fought. What they say comes from
## game/acts.gd.


## The title: which Act, what it is called, where it plays and what it is about.
static func title(on: Control, a: Dictionary, k: float) -> void:
	var m := on.size * Vector2(0.5, 0.43)
	on.txt(m - Vector2(0, 74), a.name.to_upper(), 20, Color(on.GOLD, k), on.BOLD, 1)
	on.txt(m, a.title, 66, Color(on.PAPER, k), on.SERIF, 1)
	on.draw_line(m + Vector2(-130 * k, 30), m + Vector2(130 * k, 30), Color(on.GOLD, k), 1.4)
	on.txt(m + Vector2(0, 66), a.place, 21, Color(on.PAPER, k), on.BOLD, 1)
	var low := _middle(on, m.y + 108, a.line, 20, Color(on.PAPER, k))
	# The first card closes the rescue. Lessons belong in play.
	if a.get("id", 0) == 1 or not a.has("new"): return
	on.txt(m + Vector2(0, 176 + low), "NEW IN THIS ACT", 14, Color(on.GOLD, k), on.BOLD, 1)
	_middle(on, m.y + 204 + low + on.pt(17) - 17, a.new, 17, Color(on.MUTE, k))


## Words about the middle, in as many lines as the screen needs. Returns how
## much further down it went than one line does.
static func _middle(on: Control, y: float, words: String, size_: float, hue: Color) -> float:
	var wide := minf(on.size.x - 120., 1300.)
	var pt: int = on.pt(size_)
	on.draw_multiline_string(on.SANS, Vector2((on.size.x - wide) * .5, y), words, HORIZONTAL_ALIGNMENT_CENTER, wide, pt, -1, hue)
	return on.SANS.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, wide, pt).y - on.SANS.get_height(pt)


## The end: how it went with the boss, what was earned, who thinks otherwise of
## him now, and what may still be done here.
static func closed(on: Control, s: Dictionary, k: float) -> void:
	# Larger letters under a thumb need a wider card.
	var more: float = on.pt(14) - 14.
	var wide := minf(1120.0 + more * 26., on.size.x - 80.0)
	var o := Vector2((on.size.x - wide) * 0.5, maxf(34.0, on.size.y * 0.5 - 356.0))
	var lost: bool = s.outcome.get("lost", false)
	on.txt(Vector2(on.size.x * 0.5, o.y + 24), "%s COMPLETE" % s.row.name.to_upper(), 20, Color(on.JADE, k), on.BOLD, 1)
	on.txt(Vector2(on.size.x * 0.5, o.y + 88), s.row.title, 58, Color(on.PAPER, k), on.SERIF, 1)
	on.draw_line(Vector2(on.size.x * 0.5 - 150 * k, o.y + 112), Vector2(on.size.x * 0.5 + 150 * k, o.y + 112), Color(on.GOLD, k), 1.4)
	if not s.outcome.is_empty():
		on.txt(Vector2(on.size.x * 0.5, o.y + 152), s.outcome.head, 27, Color(on.RED if lost else on.GOLD, k), on.BOLD, 1)
		on.txt(Vector2(on.size.x * 0.5, o.y + 180 + more * .5), s.outcome.text, 18, Color(on.PAPER, k), on.SANS, 1)
	var y := o.y + 222.0
	var part := (wide - 80.0) / 3.0
	var x := [o.x, o.x + part + 40.0, o.x + (part + 40.0) * 2.0]
	for i in 3:
		on.txt(Vector2(x[i], y), ["WHAT YOU EARNED", "WHAT PEOPLE THINK OF YOU", "SIDE MISSIONS HERE"][i], 14, Color(on.GOLD, k), on.BOLD)
		on.rule(Vector2(x[i], y + 10), Vector2(x[i] + part, y + 10), Color(on.RULE, k))
	var put := func(at: Vector2, words: String, room: float, hue: Color) -> float: return on.passage(at, words, room, 17, Color(hue, k)) + 6.0
	var line := y + 24.0
	line += put.call(Vector2(x[0], line), "%d of %d main missions" % s.main, part, on.PAPER)
	for e: String in s.earned.slice(0, 11): line += put.call(Vector2(x[0], line), e, part, on.PAPER)
	line = y + 24.0
	var who: Array = s.people.map(func(p: Array) -> Array: return [p[0], p[1], p[2]])
	who.append_array(s.places.map(func(p: Array) -> Array: return [p[0], p[1], "trusts you more" if p[1] > 0 else "trusts you less"]))
	if who.is_empty(): put.call(Vector2(x[1], line), "Nobody has changed their mind.", part, on.MUTE)
	for p: Array in who.slice(0, 11):
		var hue: Color = on.JADE if p[1] > 0 else on.RED
		var up := -1.0 if p[1] > 0 else 1.0
		var c := Vector2(x[1] + 7, line + 13 + more * .4)
		on.draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -4 * up), c + Vector2(6, -4 * up), c + Vector2(0, 5 * up)]), Color(hue, k))
		on.txt(Vector2(x[1] + part, line + 19 + more * .7), p[2], 14, Color(hue, k), on.BOLD, 2)
		line += put.call(Vector2(x[1] + 24, line), p[0], part - 150.0, on.PAPER)
	line = y + 24.0
	var d: Dictionary = s.sides
	if d.of == 0: put.call(Vector2(x[2], line), "There are none in this Act.", part, on.MUTE)
	elif d.left == 0: put.call(Vector2(x[2], line), "All %d done." % d.of if d.of > 1 else "Done.", part, on.JADE)
	else:
		line += put.call(Vector2(x[2], line), "%d of %d still to do." % [d.left, d.of], part, on.PAPER)
		for t: String in d.open.slice(0, 6):
			on.diamond(Vector2(x[2] + 7, line + 13 + more * .4), 4, Color(on.GOLD, k))
			line += put.call(Vector2(x[2] + 24, line), t, part - 24.0, on.PAPER)
		var hid: int = d.left - d.open.size()
		if hid > 0: line += put.call(Vector2(x[2], line), "%d more to find. People will ask you for help." % hid, part, on.MUTE)
		put.call(Vector2(x[2], line + 6), "You can come back for them at any time.", part, on.JADE)


## His name and what is left in him, while he is fought. At the mark he pulls
## himself together once. Among others in the same robe it does not say which
## he is. Drawn from `top` down. Returns where the next thing may begin.
static func strength(on: Control, game: Node3D, top := 24.0) -> float:
	var g := boss(game)
	if g:
		var at := Vector2(on.size.x * 0.5 - 210.0, top + 12.0 + on.pt(16))
		on._fill_rect(Rect2(at.x - 16.0, top, 452.0, on.pt(16) + 38.0), Color(on.INK, 0.8))
		on.txt(at + Vector2(0, -4), "WHICH OF THEM IS HE?" if game.guide.masked(g) else str(g.get_meta("boss")).to_upper(), 16, on.PAPER, on.BOLD)
		if g.staggered > 0.0: on.txt(at + Vector2(420, -4), "STUNNED", 14, on.GOLD, on.BOLD, 2)
		on._fill_rect(Rect2(at + Vector2(0, 6), Vector2(420, 12)), Color(1, 1, 1, 0.14))
		on._fill_rect(Rect2(at + Vector2(0, 6), Vector2(420.0 * clampf(g.grit / g.full_grit(), 0.0, 1.0), 12)), on.RED if g.staggered <= 0.0 else on.GOLD)
		if not g.rallied: on._fill_rect(Rect2(at + Vector2(209, 4), Vector2(2, 16)), on.PAPER)
		return top + on.pt(16) + 38.0 + 10.0
	return top


## The one a mission ends with, if he is fighting him now.
static func boss(game: Node3D) -> Node3D:
	for g: Node3D in game.watch.guards:
		if not g.has_meta("boss") or not g.up() or g.away > 14.0: continue
		if g.mind == g.Mind.HUNT or game.state.elapsed - g.hurt_at < 6.0: return g
	return null
