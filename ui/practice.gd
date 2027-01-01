extends RefCounted
## The practice rooms use the campaign's actual bindings and combat controller.
const Controls := preload("res://game/controls.gd")
const Ink := preload("res://ui/ink.gd")

const ROUNDS := [
	["gauntlet", "Sixteen fighters", "Unarmed", "Four at a time", "The others come in pairs. Start with a grab and throw the first man into the second. Watch the next man's hands as you turn."],
	["duel", "Duel", "Unarmed", "One practice partner", "Your partner can take a long string of blows. Try a sweep, wait for him to get up, then catch the next punch."],
	["finish", "Finishing moves", "Unarmed", "Start with a full bar", "Each partner fills your bar. Finish from across the square for a flying kick. Let him close in to try the tornado kick or the spinning elbow."],
	["disarm", "Disarm and catch", "Sword / spear", "Turn his weapon on him", "Close the gap and grab the wrist. Wait for the catch prompt. Take the weapon as it falls, then strike. Each new guard carries a different weapon."],
	["bolts", "Slip a bolt", "Crossbow", "Read the shot", "Wait for the bolt to leave the bow. Dodge on the prompt to slip sideways. Follow up at close range. Each new archer starts down the street."],
	["knife", "Knife work", "Knife", "Cut into an elbow", "Start with the knife drawn. Follow one cut with a heavy blow to slip an elbow past his guard. Two light attacks alternate a cut and a stab."],
	["sword", "Two swords", "Sword", "Draw a second blade", "Land two cuts. Press heavy as the second cut lands to draw the spare sword and turn through both blades. Walk back a step if he crowds you."],
	["spear", "Spear work", "Spear", "Change the reach", "Start at the end of the spear. Thrust, then step in. When he gets inside the point, strike with the shaft. Try mixing in a knife cut."],
	["brawl", "Market brawl", "Unarmed", "Four townsmen", "Hold a direction as you strike to change targets. After three hits you can cross a wider gap."],
	["patrol", "Street patrol", "Armed", "Four guards", "Step past a point, close the distance and strike. The captain carries a sword."],
	["surround", "Surrounded", "Armed", "Six guards", "A guard at either shoulder and four more on the way. Counter the first man and look to the other side."],
	["pressure", "Palace guards", "Armed", "Sixteen guards", "Six guards close in. As they fall, fresh pairs take their place. Save room to dodge the heavy blows."],
]

## How the page is laid out: the two that are no rooms side by side on top, and
## below them the rooms, two in a line. By where they stand among the rows.
const LINES := [[12, 13], [0, 1], [2, 3], [4, 5], [6, 7], [8, 9], [10, 11]]


## The row beside, above or below another, as they are laid out.
static func beside(at: int, way: Vector2i) -> int:
	for y in LINES.size():
		var x: int = LINES[y].find(at)
		if x >= 0: return LINES[posmod(y + way.y, LINES.size())][posmod(x + way.x, 2)]
	return 0


static func rounds(game: Node3D, out: Array[Dictionary]) -> void:
	var endless: bool = game.practice_endless
	for mode: Array in ROUNDS:
		var label: String = "Market gauntlet" if endless and mode[0] == "gauntlet" else mode[1]
		var topic: String = "Six guards at a time" if endless and mode[0] == "pressure" else mode[3]
		var lesson: String = mode[4]
		if endless: lesson += " Fresh opponents keep coming. If you fall, you get back up."
		out.append({"id": mode[0], "label": label, "note": mode[2], "topic": topic, "lesson": lesson, "act": game.practice.bind(mode[0], endless)})
	out.append({"label": "Endless practice", "note": "On" if endless else "Off", "topic": "Set the length of a fight",
		"lesson": "Turn this off for a single round with a fixed number of opponents. Turn it on to keep fighting and track your best run.",
		"act": func() -> void:
			game.practice_endless = not endless
			game.open("practice")})
	out.append({"label": "Fighting moves", "topic": "Learn the combinations", "lesson": "Review your buttons, from the first strike to a throw or a finish.", "act": game.open.bind("forms")})


static func summary(game: Node3D) -> String:
	if game.ring: return "Endless practice"
	if game.player.gone: return "Round lost"
	if game.round_left() == 0: return "Round won"
	return "Practice paused"


static func paused(game: Node3D, out: Array[Dictionary]) -> void:
	if game.ring or (not game.player.gone and game.round_left() > 0):
		out.append({"label": "Resume", "act": game.open.bind("")})
	out.append({"label": "Reset practice" if game.ring else "Fight again", "note": "" if Controls.touch else "Enter", "act": game._market_fight})
	out.append({"label": "Choose a round", "act": game.open.bind("practice")})
	out.append({"label": "Fighting moves", "act": game.open.bind("forms")})
	out.append({"label": "Controls", "act": game.open.bind("controls")})
	out.append({"label": "Settings", "act": game.open.bind("settings")})
	out.append({"label": "Return to title", "act": game.to_title})


static func score(game: Node3D, out: Array[Dictionary]) -> void:
	var f: Node = game.fight
	out.append({"head": "Your session" if game.ring else "Your round"})
	out.append({"big": "Best combo   %d" % f.longest})
	out.append({"pair": ["Distinct moves landed", str(f.contacts.size())]})
	out.append({"pair": ["Counters", str(f.counters)]})
	out.append({"pair": ["Perfect dodges", str(f.slips)]})
	if game.ring:
		out.append({"pair": ["Opponents beaten", str(game.ring.beaten)]})
		out.append({"pair": ["Best run without falling", str(game.ring.best_run)]})
		out.append({"pair": ["Times down", str(game.ring.downs)]})
	else:
		out.append({"pair": ["Opponents left", str(game.round_left())]})


static func explain(row: Dictionary, out: Array[Dictionary]) -> void:
	if not row.has("topic"): return
	out.append({"head": "Combination" if row.has("follow") else ("Market square   ·   " + row.note if row.has("id") else "Practice")})
	out.append({"big": row.topic})
	out.append({"text": row.lesson})
	out.append({"text": row.get("follow", "All moves are unlocked. Practice leaves your campaign untouched."), "size": 16, "ink": Ink.MUTE})


static func moves(game: Node3D, out: Array[Dictionary], origin: String) -> void:
	var l := Controls.hint("fire")
	var h := Controls.hint("reload")
	var q := Controls.hint("kill")
	var g := Controls.hint("takedown")
	var c := Controls.hint("counter")
	var d := Controls.hint("jump")
	var e := Controls.hint("use")
	var rows := [
		["Strike and turn", l, "Pick the next man", "Tap %s to strike. As it lands, point toward the next opponent and tap again." % l, "After three hits, you can cover a wider gap. A well-timed hit earns extra charge."],
		["Counter and guard", c, "Catch the blow", "Tap %s when the key appears above your opponent. Wait for gold to land a perfect counter." % c, "Hold %s to guard your front. Turn to face the threat." % c],
		["Dodge and return", d, "Red means dodge", "Press %s on red. Give a direction to choose your exit, or let your feet carry you across the line of attack." % d, "Tap %s straight away to strike back." % l],
		["Heavy attacks", h, "Break the guard", "Press %s for a heavy strike. Press it twice to sweep the legs of everyone in reach." % h, "Hold %s to run and press %s for a shoulder charge." % [Controls.hint("run"), h]],
		["Hip throw", "%s  then  %s" % [h, l], "Turn your back and lift", "Press %s, then %s as the heavy lands. Your hip goes under your opponent and you throw them behind you." % [h, l], "In the campaign, learn this from Sai Feng in Yunjing. To aim a throw from a grab, use %s twice." % g],
		["Elbow, palm and spin", "%s  then  %s" % [l, h], "Count the light blows", "One %s then %s gives you an elbow. Two lights then heavy gives you a palm strike. Three then heavy brings the heel around." % [l, h], "Use the palm near a wall. Save the spin for a crowd."],
		["Clinch and throw", "%s  then  %s + %s" % [g, Controls.movement(), g], "Steer with movement", "Tap %s once. Tang puts a melee weapon away as he grabs. Aim with %s and tap %s again before the bar empties." % [g, Controls.movement(), g], "You can also hold %s through the grab, steer, then release it. The arrow turns green if a second fighter is in the way. Use %s for an elbow or %s for a knee." % [g, l, h]],
		["Knife and shoulder", q, "Cut and close", "Press %s to cut, then %s to drive your shoulder in. You can go straight into another strike or grab." % [q, h], "The knife can kill. In the campaign, witnesses remember."],
		["Finish", e, "Choose your distance", "Press %s when an opponent staggers to finish for free. With all eight marks lit, you can spend them on any opponent in reach." % e, "Try a flying side kick from a distance, a tornado kick at striking range, or a spinning elbow up close. Repeat at the same distance to change the finish."],
		["Disarm and catch", "%s  then  %s" % [g, e], "Take a sword or spear", "Tap %s once to grab an armed guard. Wait for the weapon to leave his hand. Tap %s while the catch bar is up, then press %s to strike." % [g, e, l], "Pressing another attack first commits to that move. If you miss the catch, aim a throw instead. Ranged weapons stay with their owners."],
		["Knife work", "%s  then  %s" % [l, h], "Slip inside the guard", "Select your knife with %s. Tap %s to cut, then %s for a short elbow. Keep tapping light to alternate cuts and stabs." % [Controls.hint("wheel"), l, h], "With a sword or spear drawn, %s cuts with the knife in your other hand. Press %s to stow your weapon and grab." % [q, g]],
		["Two swords", "Light, light, heavy", "Draw the spare", "Draw a sword and carry another. Tap %s twice, then %s to sweep both blades. With one sword, keep striking to cut and thrust." % [l, h], "With a blade drawn, the hip throw becomes an outside reap. Keep the weapon in your right hand and trip him over your leg."],
		["Spear work", l, "Fight at two distances", "Select a spear with %s. Tap %s at full reach for a thrust. Press the same button at close range to strike with the shaft." % [Controls.hint("wheel"), l], "Press %s as the thrust lands to close with an elbow. Slip in a knife cut with %s or grab with %s." % [h, q, g]],
	]
	for entry: Array in rows:
		out.append({"label": entry[0], "note": entry[1], "topic": entry[2], "lesson": entry[3], "follow": entry[4], "act": game.open.bind(origin)})
