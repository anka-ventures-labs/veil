extends "res://tests/game_lab.gd"
## Every mission ends with a scene, for each way in which it can end, and every
## one of those scenes can be played to its last picture.
##   tools/godot.sh --headless --fixed-fps 60 --script res://tests/game_endings.gd [-- world]

## These have had their scene from the story itself.
const TOLD := ["knot", "ledge", "measure", "new_year", "last_table", "string", "chair"]


func play() -> void:
	var n := 0
	await fresh(10.0)
	for id: String in game.Places.all():
		land = "" if id == game.Places.first() else id
		await _ends(id)
		n += await _played(id)
	land = ""
	check(n > 60, "%d scenes in all" % n)
	await _in_its_time()
	await _without()


## A directed scene is not shown without one of those it is between, and the story goes on.
func _without() -> void:
	part("Nobody talks to the dead")
	var bad: Array = []
	var n := 0
	for id: String in ["city", "reunion", "no_tracks", "four_places"]:
		for c: Dictionary in game.cinema.book[id].cast.values():
			if not c.has("who"): continue
			await fresh(10.0)
			n += 1
			var f: Node3D = game.court.who(c.who)
			f.life = f.Life.DEAD
			game.tales.append(id)
			await seconds(0.2)
			if game.page != "" or game.cinema.id != "": bad.append([id, c.who, game.page])
			for does: String in game.cinema.book[id].get("then", []): if does.begins_with("fact ") and not game.state.know(does.substr(5)): bad.append([id, does])
	check(n > 4 and bad.is_empty(), "%d times somebody is missing" % n, bad)
	# And on one that is playing when it happens: nothing breaks.
	await fresh(10.0)
	game.court.who("lan").life = 2
	game.open("scene")
	game.cinema.play("no_tracks")
	for i in 40:
		await seconds(0.1)
		if game.cinema.id != "": game.cinema._next_shot()
	check(game.cinema.id == "", "even played without her it comes to its end")


func _ends(place: String) -> void:
	part("Every mission ends with a scene: " + place)
	await fresh(10.0)
	var none: Array = []
	for r: Dictionary in game.missions.rows:
		if land_of(r) != land: continue
		if r.id in TOLD or r.id in ["only_door", "nine_letters", "reader", "steward"]: continue
		var last: Dictionary = r.steps[-1]
		var ways: Array = last.get("any", [last.get("done", [])])
		for way: Array in ways:
			await fresh(10.0)
			for c: String in way:
				var w := c.split(" ")
				if w[0] == "fate" and w[2] != "any": game.state.fates[w[1]] = w[2]
				elif w.size() == 1: game.state.facts[c] = true
			if way.any(func(c: String) -> bool: return c.ends_with(".dead") and not c.begins_with("cao") and not c.begins_with("pike")): continue
			if game.cinema.ending(r.id).is_empty() and not way.any(func(c: String) -> bool: return c.begins_with("fate")): none.append([r.id, way])
	for f: Array in [["magistrate", "shen", ["dead", "exposed", "persuaded"]], ["only_door", "jin", ["dead", "exposed", "ransomed"]], ["names", "qiao", ["dead", "persuaded", "warned", "taken"]], ["nine_letters", "wu", ["dead", "beaten", "arrested", "persuaded"]], ["reader", "lin", ["dead", "warned", "taken"]], ["steward", "cao", ["dead", "beaten", "exposed", "taken"]]]:
		if land_of(game.missions.row(f[0])) != land: continue
		for how: String in f[2]:
			game.state.fates[f[1]] = how
			if game.cinema.ending(f[0]).is_empty(): none.append([f[0], how])
			if f[0] == "only_door" and game.cinema.ending("salt market").is_empty(): none.append(["salt market", how])
	check(none.is_empty(), "whichever way it went", none)


func _in_its_time() -> void:
	part("It comes when nobody is after him, and is followed by what he has earned")
	await fresh(10.0)
	game.endings_too = true
	game.missions.ended.emit(game.missions.row("barrow"))
	await seconds(0.2)
	check(game.page == "scene" and game.cinema.id == "end_barrow", "the scene comes", [game.page, game.cinema.id])
	game.cinema.finish()
	await seconds(0.2)
	check(game.page == "" and not game.guide.cards.is_empty() and "9 coins" in game.guide.cards[0].text, "then the card says what he got", game.guide.cards)


func _played(place: String) -> int:
	part("All of them can be played: " + place)
	await fresh(10.0)
	# Elsewhere than in the first place all of its own scenes, not only the ends.
	var brought: Variant = game.Places.brings(place, "cutscenes")
	var own: Dictionary = brought if brought else {}
	var bad: Array = []
	var n := 0
	for id: String in game.cinema.book:
		if not game.cinema.book[id].has("ends") if land == "" else not own.has(id): continue
		await fresh(10.0)
		game.state.worn = "farmer" if game.state.clothes.has("farmer") else game.state.worn
		n += 1
		game.tales.append(id)
		await seconds(0.1)
		var row: Dictionary = game.cinema.book[id]
		var most := 0.0
		for i in row.shots.size():
			if game.cinema.id != id: break
			most += game.cinema._length(row.shots[i])
			for l: Array in row.shots[i].get("says", []): if not game.cinema._cast.has(l[0]): bad.append([id, l[0], "speaks and is not there"])
			await seconds(0.1)
			# Nobody stands in a wall, and the camera sees him who speaks.
			if row.shots[i].cam.look is String and game.cinema._camera.global_position.distance_to(game.cinema._look) < 0.8: bad.append([id, i, "the camera is in somebody's face", game.cinema._camera.global_position.distance_to(game.cinema._look)])
			# And no other head hides him: Lan once spoke from behind her father's hat.
			if row.shots[i].cam.look is String and game.cinema._cast.has(row.shots[i].cam.look):
				var cam: Vector3 = game.cinema._camera.global_position
				var whom: Node3D = game.cinema._cast[row.shots[i].cam.look].node
				var to: Vector3 = (whom.global_position - cam) * Vector3(1, 0, 1)
				for tag: String in game.cinema._cast:
					var o: Node3D = game.cinema._cast[tag].node
					var off: Vector3 = (o.global_position - cam) * Vector3(1, 0, 1)
					if o != whom and o.visible and off.length() < to.length() - 0.2 and rad_to_deg(off.angle_to(to)) < 7.0 + rad_to_deg(atan(0.25 / maxf(off.length(), 0.1))): bad.append([id, i, "%s stands before %s" % [tag, row.shots[i].cam.look]])
			game.cinema._next_shot()
		if game.page == "scene": game.cinema.finish()
		if most > (95.0 if id.begins_with("arrive_") else 60.0): bad.append([id, "is too long", most])
		await seconds(0.05)
		if game.page == "scene": game.cinema.finish()
	check((n > 45 if land == "" else n == own.size()) and bad.is_empty(), "%d scenes" % n, bad)
	return n
