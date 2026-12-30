extends Node3D
## The stables: how they are built, what whoever keeps one has to offer, and the
## ride from one to the next. Which horses there are is riding.gd's to say.

const Steed := preload("res://game/riding/steed.gd")
const Cart := preload("res://game/riding/cart.gd")
const Props := preload("res://props/props.gd")
## Coin for a new brand, a day's food, and what can be put on a horse.
const BRAND := 8
const FOOD := 1
const GEAR := {"shoes": ["Iron shoes", 10, "Faster"], "saddle": ["High saddle", 14, "Hard to throw you off"], "armour": ["Quilted armor", 24, "Takes more hits"]}

var game: Node3D
var riding: Node3D


## A rail with a trough, an awning for whoever keeps it, hay and wood.
func build(y: Dictionary) -> void:
	var turn := Transform3D(Basis(Vector3.UP, y.yaw), y.at)
	for x: float in [-3.7, -1.2, 1.3, 3.6]: _pole(turn * Vector3(x, 0, -1.75), 1.12, 0.055)
	_pole(turn * Vector3(-3.95, 1.02, -1.75), 7.8, 0.045, turn.basis * Vector3.RIGHT)
	_pole(turn * Vector3(-3.95, 0.55, -1.75), 7.8, 0.035, turn.basis * Vector3.RIGHT)
	for row: Array in [["trough", Vector3(-1.9, 0, -2.25), 0.0], ["trough", Vector3(1.6, 0, -2.25), 0.0], ["stall", Vector3(4.8, 0, -0.6), 0.0], ["firewood", Vector3(-5.4, 0, -2.3), 0.2], ["sacks", Vector3(5.0, 0, -2.2), 0.3], ["bucket", Vector3(3.4, 0, -1.5), 0.4], ["spade", Vector3(3.1, 0, -1.6), 0.0], ["lantern_post", Vector3(-4.6, 0, -1.4), PI * 0.5]]:
		_prop(row[0], turn * (row[1] as Vector3), y.yaw + float(row[2]))


func _prop(what: String, at: Vector3, yaw: float) -> void:
	at = riding._ground(at)
	var solid: Shape3D = Props.solid(what) if what != "stall" else null
	var node := StaticBody3D.new()
	node.collision_mask = 0
	node.set_meta("stuff", "wood" if what != "trough" else "stone")
	node.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	add_child(node)
	if solid:
		var shape := CollisionShape3D.new()
		shape.shape = solid
		if solid is BoxShape3D or solid is CylinderShape3D: shape.position.y = Props.size(what).y * 0.5
		node.add_child(shape)
	if DisplayServer.get_name() == "headless": return
	var look: Node3D = Props.make(what)
	(look as GeometryInstance3D).visibility_range_end = 140.0
	node.add_child(look)


func _pole(at: Vector3, long: float, thick: float, way := Vector3.UP) -> void:
	var node := StaticBody3D.new()
	node.collision_mask = 0
	node.set_meta("stuff", "wood")
	var y := way.normalized()
	var x := Vector3.RIGHT if way == Vector3.UP else Vector3.UP
	node.transform = Transform3D(Basis(x, y, x.cross(y)), (riding._ground(at) if way == Vector3.UP else at) + way * long * 0.5)
	add_child(node)
	var shape := CollisionShape3D.new()
	var round_ := CylinderShape3D.new()
	round_.radius = thick
	round_.height = long
	shape.shape = round_
	node.add_child(shape)
	if DisplayServer.get_name() == "headless": return
	# A trunk of the woodpile, as thin as a pole.
	var look: MeshInstance3D = Props.make("log")
	var s := Props.size("log")
	look.transform = Transform3D(Basis(Vector3.BACK, PI * 0.5).scaled(Vector3(thick * 2.0 / s.y, long / s.x, thick * 2.0 / s.z)), Vector3(0, 0, -thick))
	look.visibility_range_end = 140.0
	node.add_child(look)


## A single post to tie a horse to.
func post(at: Vector3) -> void:
	_pole(at, 1.15, 0.07)


## What a stable offers: a row for each thing, in the shape of ui/pages.gd.
func page(out: Array[Dictionary]) -> void:
	if riding.here.is_empty(): return
	var coin: int = game.state.bag.coin
	var close := func() -> void: game.open("")
	var pay := func(much: int) -> void:
		game.state.give("coin", -much)
		game.cues.play("coin")
	var mine: Array = riding.own()
	var guest: Node3D = riding._to_stable()
	if guest and not guest.mine: out.append({"label": "Keep the stolen %s here" % Steed.KINDS[guest.kind].name.to_lower(), "off": mine.size() >= riding.MOST, "help": "It becomes yours. Its brand is still known until the smith changes it.", "act": func() -> void: riding.put_up(guest, riding.here)})
	for s: Node3D in mine:
		out.append({"label": s.title, "note": "%s%s" % [Steed.KINDS[s.kind].name, ", favourite" if s.id == riding.favourite else ""], "head": true})
		var about := "%s\nTrust %d%%   Health %d%%\nIt %s." % [Steed.KINDS[s.kind].name, roundi(s.trust * 100), roundi(100.0 * s.health / s.full()), "has eaten today" if s.fed_on == game.state.day else "is hungry"]
		if riding.in_stall(s) and (s.get_meta("stall") != riding.here.id or s.away > 20.0): out.append({"label": "Bring %s out" % s.title, "help": about, "act": func() -> void:
			riding.bring_out(s, riding.here)
			close.call()})
		elif not riding.in_stall(s):
			if s != riding.on and s.away > 20.0:
				out.append({"label": "Bring %s out" % s.title, "help": about, "act": func() -> void:
					riding.bring_out(s, riding.here)
					close.call()})
			out.append({"label": "Stable %s here" % s.title, "help": about, "act": func() -> void: riding.put_up(s, riding.here)})
		if s.id != riding.favourite: out.append({"label": "Make %s your favourite" % s.title, "help": "Your favourite comes when you call.", "act": func() -> void:
			riding.favourite = s.id
			game.cues.play("choose")})
		if s.fed_on != game.state.day: out.append({"label": "Feed %s" % s.title, "note": "%d coin" % FOOD, "off": coin < FOOD, "help": "Once a day. It trusts you more and runs longer.", "act": func() -> void:
			pay.call(FOOD)
			s.fed_on = game.state.day
			s.trust = minf(1.0, s.trust + 0.08)
			game.state.facts["did.fed_horse"] = true})
		if s.groomed_on != game.state.day: out.append({"label": "Groom %s" % s.title, "help": "Once a day. It trusts you more.", "act": func() -> void:
			s.groomed_on = game.state.day
			s.trust = minf(1.0, s.trust + 0.07)
			game.cues.play("cloth")})
		if s.stolen: out.append({"label": "New brand for %s" % s.title, "note": "%d coin" % BRAND, "off": coin < BRAND, "help": "The smith burns a new brand over the old one. Guards will not know the horse any more.", "act": func() -> void:
			pay.call(BRAND)
			s.stolen = false
			s.known_at = INF
			game.cues.play("build")})
		for g: String in GEAR:
			if s.gear.has(g): continue
			out.append({"label": "%s for %s" % [GEAR[g][0], s.title], "note": "%d coin" % GEAR[g][1], "off": coin < int(GEAR[g][1]), "help": GEAR[g][2] + ".", "act": func() -> void:
				pay.call(int(GEAR[g][1]))
				s.gear[g] = true
				game.cues.play("build")})
		if s.cart: out.append({"label": "Take the %s off" % Cart.KINDS[s.cart.kind].name.to_lower(), "help": "It stays here, and you can harness it again.", "act": func() -> void:
			game.state.facts["own." + s.cart.kind] = true
			riding._unharness(s)})
		else: for c: String in Cart.KINDS: if game.state.know("own." + c) and not riding.steeds.any(func(o: Node3D) -> bool: return o.mine and o.cart and o.cart.kind == c): out.append({"label": "Harness %s to the %s" % [s.title, Cart.KINDS[c].name.to_lower()], "off": riding.in_stall(s) and s.get_meta("stall") != riding.here.id, "act": func() -> void: riding._harness(s, c)})
		if s.title != "Cloud":
			out.append({"label": "Sell %s" % s.title, "note": "+%d coin" % (Steed.KINDS[s.kind].coin / 3), "off": mine.size() < 2 or s == riding.on, "help": "You cannot sell your only horse.", "act": func() -> void:
				game.state.give("coin", Steed.KINDS[s.kind].coin / 3)
				s.mine = false
				riding.remove(s)
				if riding.favourite == s.id: riding.favourite = riding.own()[0].id
				game.cues.play("coin")})
	var away: Array[Dictionary] = riding.away_horses()
	if not away.is_empty():
		out.append({"label": "In other cities", "head": true})
		for h: Dictionary in away:
			var full: bool = mine.size() >= riding.MOST
			out.append({
				"label": "Send for %s (from %s)" % [h.title, h.place_name],
				"note": Steed.KINDS[h.kind].name,
				"off": full,
				"help": "Your stable here is full." if full else "Bring %s here from %s. It will stand at the rail." % [h.title, h.place_name],
				"act": func() -> void: riding.recall_from(h.place, h.id, riding.here),
			})
	out.append({"label": "Buy", "head": true})
	for kind: String in riding.here.row.sells:
		var k: Dictionary = Steed.KINDS[kind]
		out.append({"label": k.name, "note": "%d coin" % k.coin, "off": coin < int(k.coin) or mine.size() >= riding.MOST, "help": "Top speed %d m/s, gallops for %d seconds.%s" % [k.gallop, k.wind, " Your stable is full." if mine.size() >= riding.MOST else ""], "act": func() -> void:
			pay.call(int(k.coin))
			var s: Node3D = riding.add(kind, riding._rng.randi() % 900)
			riding.adopt(s)
			riding._to_rail(s, riding.here)
			game.note("%s is yours. It stands at the rail." % s.title)})
	for c: String in Cart.KINDS:
		if game.state.know("own." + c): continue
		out.append({"label": Cart.KINDS[c].name, "note": "%d coin" % Cart.KINDS[c].coin, "off": coin < int(Cart.KINDS[c].coin), "help": "Hides two bodies, and nobody at a gate looks inside if you are dressed for the place. Harness a horse to it.", "act": func() -> void:
			pay.call(int(Cart.KINDS[c].coin))
			game.state.facts["own." + c] = true})
	var why := cannot_travel()
	var first := true
	for y in riding.yards:
		if y.id == riding.here.id or not game.state.found.has("stable " + y.id): continue
		if first: out.append({"label": "Travel", "head": true})
		first = false
		out.append({"label": "Ride to %s" % y.name, "note": game.missions.span(maxf(0.35, hours_to(y))), "off": why != "", "help": why if why != "" else "Time passes on the way.", "act": func() -> void: travel(y.id)})
	out.append({"label": "Goodbye", "act": close})


## Every stable of this place, for the map: [{id, name, at, found}].
func stables() -> Array:
	return riding.yards.map(func(y: Dictionary) -> Dictionary: return {"id": y.id, "name": y.name, "at": y.at, "found": game.state.found.has("stable " + y.id)})


func hours_to(y: Dictionary) -> float:
	return game.player.global_position.distance_to(y.at) / 420.0


## Why not now, in words, or "".
func cannot_travel() -> String:
	if game.watch.hunted() or not game.watch.calm(): return "Not while guards are looking for you."
	if game.player.carrying: return "Not with somebody on your shoulder."
	if game.player.gone: return "Not now."
	return ""


## From where he is to a stable that he has found. His horse comes along.
## Says whether it went.
func travel(id: String) -> bool:
	var y: Dictionary = riding.yard(id)
	if y.is_empty() or not game.state.found.has("stable " + id): return false
	var why := cannot_travel()
	if why != "":
		game.note(why)
		return false
	var hours := maxf(0.35, hours_to(y))
	var s: Node3D = riding.on if riding.on else riding.fav()
	if riding.on: riding._loose()
	game.open("")
	game.state.elapsed += hours * 60.0
	game.state.pass_time(hours)
	game._set_clock()
	game.watch.pass_hours(hours)
	var p: Node3D = game.player
	p.doing = ""
	p.velocity = Vector3.ZERO
	p.global_position = game.ways.nearest(y.at + Basis(Vector3.UP, y.yaw) * Vector3(1.0, 0, 2.6)) + Vector3(0, 0.05, 0)
	p.yaw = y.yaw
	game.court.settle()
	game.crowd.fill()
	if s and s.alive() and (s.mine or s.stolen) and not s.cart:
		s.remove_meta("stall")
		riding._to_rail(s, y)
		s.remove_meta("stall")
		riding._last = s.id
	game.cues.play("hoof_earth")
	game.note("%s. %s later." % [y.name, game.missions.span(hours).capitalize()])
	game.autosave()
	return true
