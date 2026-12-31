extends Node3D
## Horses and what one does with them: getting on and off, taking somebody
## else's, whistling for one's own, stables, and those who ride past. Who gets
## what key while he sits is `key`; what the hands are offered on foot is
## `offers`. Where anything stands is in places.json beside this file, in the
## frame of places the world knows, so nothing here has a name of the country.

const Steed := preload("res://game/riding/steed.gd")
const Cart := preload("res://game/riding/cart.gd")
const Folk := preload("res://game/riding/folk.gd")
const Company := preload("res://game/riding/company.gd")
const Stalls := preload("res://game/riding/stalls.gd")
const Road := preload("res://game/riding/road.gd")
const Ride := preload("res://people/ride.gd")
const Senses := preload("res://game/watch/senses.gd")
const FILE := "res://game/riding/places.json"

## Horses that a stable keeps for him.
const MOST := 4
## The pelvis over the feet of a man who stands.
const HIP := 0.93
## Metres within which a horse hears him, and how much farther if it trusts him.
const HEARS := 90.0
const TRUSTS := 260.0
## Out of so many metres it comes into sight when it was brought from a stable.
const COMES_FROM := 75.0
const FINDS := 22.0
## Radians to either side of the horse's head within which he can shoot.
const SHOOTS := 2.25
const NAMES := ["Cloud", "Pepper", "Autumn", "Swallow", "Ember", "Willow", "Thunder", "Barley", "Frost", "Magpie", "Copper", "River"]
## What the hands may hold in the saddle.
const HANDY := ["", "pistol", "sword", "crossbow"]

var game: Node3D
var steeds: Array[Node3D] = []
var folk: Array[Node3D] = []
## What he sits on, or is getting on or off, or null.
var on: Node3D
var favourite := 0
## Somebody of the story who rides along. See company.gd.
var company: RefCounted
## The stables as places and as a page, and who else is on horseback.
var stalls: Node3D
var road: RefCounted
## {id, name, at, yaw, rail: [{at, yaw}], post, keeper, row}
var yards: Array[Dictionary] = []
## C lets it walk, however long W is held.
var walks := false

var _move := {}
var _off := false
var _next_id := 1
## When he last called.
var _called := -9.0
var _last := 0
var _clock := 0.0
var _grabbed := 0
var _grabbed_at := -9.0
var _swing := {}
var _side := 1.0
var _pistol: Node3D
var _late: Array = []
var _follow_look := 0.0
var _rode := 0.0
var _last_page := ""
## Dice of its own, so that nothing else in the game rolls differently for it.
var _rng := RandomNumberGenerator.new()


func setup(of: Node3D) -> void:
	game = of
	_rng.seed = 5150
	company = Company.new(game)
	stalls = Stalls.new()
	stalls.game = game
	stalls.riding = self
	add_child(stalls)
	road = Road.new()
	road.game = game
	road.riding = self
	if game.sparring or game.title_stage or game.needs_pack("campaign"): return
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	var book: Dictionary = game.world.city.places if game.world.get("city") else game.world._places
	for r: Dictionary in game.story.here(data.stables):
		var from: Dictionary = game.world.place(r.place)
		if from.is_empty(): continue
		var yaw: float = from.yaw + float(r.get("yaw", 0.0))
		var at := _ground(from.at + Basis(Vector3.UP, from.yaw) * Vector3(r.off[0], r.off[1], r.off[2]))
		var y := {"id": r.id, "name": r.name, "at": at, "yaw": yaw, "row": r, "keeper": null, "gone": -999.0, "rail": []}
		for i in 4: y.rail.append(_stand_by(at, yaw, Vector3(-2.7 + 1.8 * i, 0, -0.55), 0.0))
		y.post = _stand_by(at, yaw, Vector3(4.6, 0, 1.4), PI)
		yards.append(y)
		book[r.id] = {"id": r.id, "kind": "stable", "tag": "stable", "at": at, "yaw": yaw, "size": Vector3(10, 3, 6)}
		stalls.build(y)
		for h: Dictionary in r.get("horses", []): _put_out(h, y.rail[int(h.slot)], r.name)
	for r: Dictionary in game.story.here(data.tethers):
		var from: Dictionary = game.world.place(r.place) if r.place != "" else {"at": Vector3.ZERO, "yaw": 0.0}
		if from.is_empty(): continue
		var at := _ground(from.at + Basis(Vector3.UP, from.yaw) * Vector3(r.off[0], r.off[1], r.off[2]))
		stalls.post(at)
		_put_out(r, {"at": at + Basis(Vector3.UP, from.yaw + float(r.yaw)) * Vector3(0, 0, 1.15), "yaw": from.yaw + float(r.yaw)}, r.whose)
	var land: Variant = game.world.get("country")
	var road_spec: Variant = data.roads.get(game.state.place, "")
	var road_list: Array = road_spec if road_spec is Array else ([road_spec] if road_spec is String and road_spec != "" else [])
	for entry: Variant in road_list:
		var pts := PackedVector3Array()
		if entry is String:
			if land and land.has_method("ways"):
				var way: Dictionary = land.ways().get(entry, {})
				for p: Array in way.get("points", []): pts.append(Vector3(p[0], p[1], p[2]))
		elif entry is Dictionary and entry.has("line"):
			pts = _sample_road(entry.line)
		road.add_way(pts)
	_mark_known_stables()


func _sample_road(knots: Array) -> PackedVector3Array:
	var pts := PackedVector3Array()
	if knots.size() < 2: return pts
	for i in knots.size() - 1:
		var a := Vector3(float(knots[i][0]), float(knots[i][1]), float(knots[i][2]))
		var b := Vector3(float(knots[i + 1][0]), float(knots[i + 1][1]), float(knots[i + 1][2]))
		var steps := maxi(1, int(floorf(a.distance_to(b) / 2.0)))
		for s in range(0 if i == 0 else 1, steps + 1):
			pts.append(_ground(a.lerp(b, float(s) / float(steps))))
	return pts


func _mark_known_stables() -> void:
	for y in yards:
		if y.row.get("known", false):
			game.state.found["stable " + y.id] = true


func _ground(at: Vector3) -> Vector3:
	var hit: Dictionary = game.ray(at + Vector3(0, 6.0, 0), at - Vector3(0, 6.0, 0), 1)
	return hit.position if hit else at


func _stand_by(at: Vector3, yaw: float, off: Vector3, turn: float) -> Dictionary:
	return {"at": _ground(at + Basis(Vector3.UP, yaw) * off), "yaw": yaw + turn}


func _put_out(h: Dictionary, spot: Dictionary, whose: String) -> void:
	var s := add(h.kind, int(h.seed))
	s.owner_of = whose
	s.title = Steed.KINDS[h.kind].name
	s.put(spot.at, spot.yaw)
	s.set_meta("stands", [spot.at, spot.yaw])
	s.body.pose("tied")
	if h.has("cart"): _harness(s, h.cart)


func add(kind: String, looks: int) -> Node3D:
	var s: Node3D = Steed.new()
	add_child(s)
	s.setup(game, _next_id, kind, looks)
	_next_id += 1
	steeds.append(s)
	s.threw.connect(_threw.bind(s))
	s.died.connect(_died.bind(s))
	return s


func _harness(s: Node3D, what: String) -> void:
	_unharness(s)
	if what == "": return
	var c: Node3D = Cart.new()
	add_child(c)
	c.setup(game, what)
	s.cart = c
	c.hitch(s)


func _unharness(s: Node3D) -> void:
	if s.cart == null: return
	for who: Node3D in s.cart.inside.duplicate(): s.cart.let_out(who)
	s.cart.queue_free()
	s.cart = null


func remove(s: Node3D) -> void:
	if s == on: _loose()
	_unharness(s)
	if is_instance_valid(s.load_on): _lay_down(s)
	steeds.erase(s)
	s.queue_free()


# -------------------------------------------------------------------- frame

func _process(_dt: float) -> void:
	# In a scene somebody plays them who can speak. Only toggle when page changes.
	var pg: String = game.page
	if pg == _last_page: return
	_last_page = pg
	var show_k: bool = pg != "scene"
	for y in yards:
		if is_instance_valid(y.keeper): y.keeper.visible = show_k



func mounted() -> bool:
	return on != null and _move.is_empty() and game.player.doing == "ride"


## Somebody whose hands are free of the reins.
func drawn() -> bool:
	var p: Node3D = game.player
	return p.armed or p.wields == "crossbow" and (p.drawn or game.bow.winding >= 0.0)


func tick(dt: float) -> void:
	if game.sparring or game.title_stage or game.needs_pack("campaign"): return
	var p: Node3D = game.player
	var p_pos: Vector3 = p.global_position
	var frame: int = Engine.get_physics_frames()
	if on != null and (not is_instance_valid(on) or p.gone or p.doing != "ride" and _move.is_empty() and p.doing != "step"): _loose()
	for i in range(steeds.size() - 1, -1, -1):
		var s: Node3D = steeds[i]
		s.away = s.global_position.distance_to(p_pos)
		if s.rider != null:
			if not is_instance_valid(s.rider) or s.rider.is_queued_for_deletion():
				s.rider = null
				if s.away > 40.0:
					remove(s)
					continue
				s.mode = s.LOOSE
			else: s.carry(s.rider, dt)
		elif s != on: s.tick(dt)
		if s.cart: s.cart.follow(s, dt)
		if s.load_on != null: _hang(s)
	# A rider can leave during think(), including on this very tick.
	for i in range(folk.size() - 1, -1, -1):
		var f: Variant = folk[i]
		if not is_instance_valid(f) or f.is_queued_for_deletion():
			folk.remove_at(i)
			continue
		f.stride(dt)
		var f_every: int = 18 if f.away < 45.0 else (45 if f.away < 95.0 else 90)
		if (frame + f.id) % f_every == 0: f.think(f_every * dt)
	if not _late.is_empty():
		var li := 0
		var ln: int = _late.size()
		while li < ln:
			var row: Array = _late[li]
			row[0] -= dt
			if row[0] <= 0.0:
				_late.remove_at(li)
				ln -= 1
				row[1].call()
			else:
				li += 1
	_come(dt)
	_blade(dt)
	company.tick(dt)
	_clock -= dt
	if _clock <= 0.0:
		_clock = 1.0
		_second()


func _in(seconds: float, what: Callable) -> void:
	_late.append([seconds, what])


func _second() -> void:
	_mark_known_stables()
	var me: Vector3 = game.player.global_position
	for y in yards:
		if not game.player.gone and y.at.distance_to(me) < FINDS and not game.state.found.has("stable " + y.id):
			game.state.found["stable " + y.id] = true
			game.note("Stable found: %s. You can travel between stables you have found." % y.name)
		if not is_instance_valid(y.keeper): y.keeper = null
		if y.keeper == null and y.at.distance_to(me) < 110.0 and not game.crowd.shut and game.state.elapsed > y.gone + 400.0 and (y.at.distance_to(me) > 45.0 or game.state.elapsed < 5.0 or not game.crowd.in_view(y.post.at)):
			y.gone = game.state.elapsed
			var k := _person(y.row.keeper.role, int(y.row.keeper.seed), y.post.at)
			k.take_up("keeper", y.row.keeper.name, y.post.at, y.post.yaw)
			y.keeper = k
	_keep_missions()
	_stand_again()
	road.traffic(me)
	road.posse(me)
	if on and mounted():
		if on.trust < 1.0: on.trust = minf(1.0, on.trust + _rode * 0.00035)
		_rode = 0.0
		if not on.stolen and on.known_at < INF: on.known_at = INF


## What the steps under way want of horses is there, whenever they are looked
## at: `horse` {name, kind, at} is his, and `rides` somebody beside him.
func meet(id: String, phase: String) -> void:
	if not is_inside_tree() or game.riding != self or not game.missions.here(id): return
	var s: Dictionary = game.missions.step_of(id)
	if s.get("id","") != phase or not s.has("horse"): return
	if independent() or id == "first_horse": _lend(s.horse)


func _keep_missions() -> void:
	var rides := {}
	for r: Dictionary in game.missions.under_way():
		var s: Dictionary = game.missions.step_of(r.id)
		if not game.missions.here(r.id): continue
		if s.has("horse") and (independent() or r.id == "first_horse"):
			_lend(s.horse)
			if r.id == "first_horse" and not independent():
				var cloud := by_name("Cloud")
				if cloud: favourite = cloud.id
		if s.has("rides"): rides = s.rides
	company.want(rides)


## `horse` {name, kind, at, off, turn, bring}: it is his from now on. With `bring` it is
## waiting where the step begins, wherever it was left. Without a name any
## horse of his own will do, and that one only comes if he has none here.
func _lend(row: Dictionary) -> void:
	var have := by_name(row.name)
	if have == null and row.get("any", false) and own().any(func(s: Node3D) -> bool: return not in_stall(s) or s.away < 60.0): return
	if have == null:
		deed(["gift", row.kind, row.at, row.name, row.get("off", [0, 0, 0]), row.get("turn", 0.0)])
		have = by_name(row.name)
	if have == null or not row.get("bring", false) or have == on: return
	var from: Dictionary = game.world.place(row.at)
	if from.is_empty(): return
	var off: Array = row.get("off", [0, 0, 0])
	var at: Vector3 = game.ways.nearest(from.at + Basis(Vector3.UP, from.yaw) * Vector3(off[0], off[1], off[2]))
	if have.global_position.distance_to(at) < float(row.get("within",60.0)) and not in_stall(have): return
	if game.crowd.in_view(at) and at.distance_to(game.player.global_position) < 30.0: return
	have.remove_meta("stall")
	have.put(at, from.yaw + deg_to_rad(float(row.get("turn", 0.0))))
	have.mode = have.LOOSE
	if game.guide: game.guide.refresh()
	favourite = have.id
	_last = have.id


func _person(role: String, looks: int, at: Vector3) -> Node3D:
	var f: Node3D = Folk.new()
	add_child(f)
	f.setup(game, 9000 + _next_id, role, at, looks)
	_next_id += 1
	folk.append(f)
	# Brawls and the crowd can retire these actors independently of Road.
	# Remove them before their reference becomes invalid for Array[Node3D].
	f.tree_exiting.connect(_retire.bind(f), CONNECT_ONE_SHOT)
	return f


func _retire(f: Node3D) -> void:
	folk.erase(f)


## Whoever lost a horse has another a day later, and dead ones are taken away.
func _stand_again() -> void:
	for i in range(steeds.size() - 1, -1, -1):
		var s: Node3D = steeds[i]
		if s.mode == s.DEAD and s.away > 70.0 and s != on: remove(s)
		elif not s.mine and not s.has_meta("keeps") and s.mode == s.LOOSE and s.away > 160.0 and s.owner_of != "":
			if s.has_meta("stands") and not game.crowd.in_view(s.get_meta("stands")[0]):
				s.stolen = false
				s.known_at = INF
				s.health = s.full()
				s.put(s.get_meta("stands")[0], s.get_meta("stands")[1])
				s.mode = s.TIED
				s.body.pose("tied")
			elif not s.has_meta("stands"): remove(s)


# ------------------------------------------------------------ getting on, off

## The horse is a lesson, not an ambient tutorial. Keep the early
## world populated. Outside a campaign the free-roam sandbox stays open.
func independent() -> bool:
	return game.missions.act() == 0 or game.state.know("horse.trained") or game.state.know("horse.first") or game.missions.done("first_horse")


func lesson_step() -> String:
	return game.missions.step_of("first_horse").get("id", "")


func can_ride(s: Node3D) -> bool:
	if not is_instance_valid(s) or not s.alive(): return false
	if independent(): return true
	return lesson_step() in ["mount", "ride", "race", "stable"] and s.mine and s.title == "Cloud" and not s.cart


func _can_stable(s: Node3D, y: Dictionary) -> bool:
	return independent() or lesson_step() == "stable" and y.id == "stable_ford" and can_ride(s)


func lesson_allows(id: String) -> bool:
	if mounted() and id in ["fight", "finish", "behind", "grab", "block", "counter", "body", "throw", "whistle", "clothes", "crouch", "jump", "rope", "lock", "run", "walk"]: return false
	if id == "gallop" and game.disguise.zone.get("tag", "country") != "country": return false
	if independent(): return true
	var step := lesson_step()
	match id:
		"mount": return step == "mount"
		"ride": return step == "ride"
		"gallop": return step == "race"
		"dismount": return step == "stable"
		"call": return step == "call"
		"steal", "drag", "yard", "saddle_fight", "drive": return false
	return true


## Whether taking or harming this horse steals someone else's property.
## Outlaw/staged horses (owner_of == "nobody") have no lawful owner.
func _owned_by_other(s: Node3D) -> bool:
	return not s.mine and not s.stolen and s.owner_of != "" and s.owner_of != "nobody"


## The words on the prompt. The mission asks for the same.
func mount_label(s: Node3D) -> String:
	if s.cart: return "Drive the %s" % Cart.KINDS[s.cart.kind].name.to_lower() if not _owned_by_other(s) else "Steal the %s" % Cart.KINDS[s.cart.kind].name.to_lower()
	if s.mine: return "Get on %s" % s.title
	if not _owned_by_other(s): return "Get on the horse"
	return "Untie and steal the horse" if s.mode == s.TIED else "Steal the horse"


## What the hands are offered on foot.
func offers(at: Vector3) -> Array:
	var out: Array = []
	var p: Node3D = game.player
	if on != null or p.holding or game.ford.at_cart(): return out
	if not independent() and lesson_step() in ["","lan","search","trace","call"]: return out
	for s in steeds:
		if s.away > 9.0 or not can_ride(s): continue
		if not s.mine and game.ford.step("bread_money") == "return" and not s.stolen: continue
		if s.spare():
			var up: float = at.y - s.global_position.y
			var off := Vector2(s.global_position.x - at.x, s.global_position.z - at.z).length()
			if independent() and up > 1.0 and up < 5.0 and off < 3.0 and p.is_on_floor():
				out.append({"label": "Jump onto the horse" if not _owned_by_other(s) else "Jump on and steal the horse", "act": leap.bind(s), "at": at + Vector3(0, 0.6, 0), "weight": 0.5})
				continue
			if absf(up) > 1.4: continue
			var near: Vector3 = _touch(s, at)
			if near.distance_to(at) < 2.3 and not s.mode in [s.COMING, s.HOME]:
				var it := {"label": mount_label(s), "act": take.bind(s), "at": near + Vector3(0, 0.6, 0), "weight": 0.8}
				if s.load_on: it.hold = ["Take the body down", unload.bind(s)]
				elif independent() and s.mine and _feeds(s) != "": it.hold = ["Feed %s" % s.title, feed.bind(s)]
				out.append(it)
			if s.cart and s.cart.lying() and s.cart.tail().distance_to(at) < 1.9: out.append({"label": "Take the body out", "act": func() -> void:
				var who: Node3D = s.cart.lying()
				if who == null: return
				s.cart.let_out(who)
				game.reach.lift(who), "at": s.cart.tail() + Vector3(0, 0.6, 0), "weight": 0.6})
	for y in yards:
		var here: float = minf(y.at.distance_to(at), y.post.at.distance_to(at))
		if here > 6.5: continue
		var own := _to_stable()
		if own and _can_stable(own, y) and not game.watch.hunted(): out.append({"label": stable_label(), "act": put_up.bind(own, y), "at": at + Vector3(0, 0.6, 0) + (y.at - at).limit_length(1.5), "weight": 1.0})
		if independent() and y.post.at.distance_to(at) < 3.6: out.append({"label": "Talk to %s" % y.row.keeper.name, "act": open_yard.bind(y), "at": y.post.at + Vector3(0, 0.6, 0), "weight": 0.55})
	return out


## The nearest point of the horse to him, from nose to tail.
func _touch(s: Node3D, at: Vector3) -> Vector3:
	var half: float = s.forward().length() * float(s.body.size.length) * 0.36
	return Geometry3D.get_closest_point_to_segment(Vector3(at.x, s.global_position.y, at.z), s.global_position + s.forward() * half, s.global_position - s.forward() * half) if s.cart == null else Geometry3D.get_closest_point_to_segment(Vector3(at.x, s.global_position.y, at.z), s.global_position + s.forward() * half, s.cart.global_position)


## Whoever walks with him rides along, out of sight, and climbs out when he does.
func _friends_in() -> void:
	for f: Node3D in game.court.folk: if f.with_me and f.up() and f.away < 12.0 and on.cart.room(): on.cart.take_in(f)


## Gets on it. Somebody else's is untied first, and that is theft.
func take(s: Node3D) -> void:
	if not can_ride(s) or not s.spare() or on != null: return
	if not _owned_by_other(s) or s.cart and s.mode != s.TIED:
		mount(s)
		return
	if s.mode != s.TIED:
		theft(s)
		mount(s)
		return
	var bit: Vector3 = s.global_position + s.forward() * (float(s.body.size.length) * 0.42) + s.side() * 0.55 * _way_of(s)
	game.reach.at_it(_ground(bit), 0.45, "busy", 0.9, "fiddle", func() -> void:
		theft(s)
		mount(s))
	game.cues.play("cloth", bit)


## The side of it that he is on: -1 left, 1 right.
func _way_of(s: Node3D) -> float:
	return 1.0 if (game.player.global_position - s.global_position).dot(s.side()) > 0.0 else -1.0


func _foot(s: Node3D, way: float) -> Vector3:
	if s.cart == null: return s.beside(way, 0.72)
	var b: Transform3D = s.cart.bench()
	return _ground(b.origin + Basis(Vector3.UP, s.cart.yaw) * Vector3(1.12 * way, 0, -0.1))


## Is there room for his feet there, and ground under them?
func _stands(at: Vector3, s: Node3D) -> bool:
	return absf(at.y - s.global_position.y) < 0.9 and game.player._room(at + Vector3(0, 0.05, 0), game.player.STAND) and not (at.y < -0.55 and game.reach.water_at(at))


func mount(s: Node3D) -> void:
	if not can_ride(s): return
	var p: Node3D = game.player
	if on != null or not s.alive() or p.gone or not p.doing in ["", "step"]: return
	if p.armed: game.draw_rifle(false)
	game._lower_glass()
	game.throwing.cancel()
	game.throwing.held = false
	game.fight.lock(false)
	p.crouch(false)
	if not p.wields in HANDY: p.wields = ""
	var way := _way_of(s)
	if not _stands(_foot(s, way), s) and _stands(_foot(s, -way), s): way = -way
	var at := _foot(s, way)
	on = s
	s.mode = s.RIDDEN
	s.speed = 0.0
	s.body.pose("stand")
	s.body.move(Vector3.ZERO, 0.0)
	walks = false
	_off = false
	# Where there is no room beside it he gets on from where he is.
	if not _stands(at, s): _up(s, way)
	else: p.step_to(at, (s.cart.yaw if s.cart else s.yaw) + 0.95 * way, _up.bind(s, way))


func _up(s: Node3D, way: float) -> void:
	var p: Node3D = game.player
	if on != s or not s.alive():
		_loose()
		return
	p.doing = "ride"
	p.heading = INF
	p.velocity = Vector3.ZERO
	_move = {"t": 0.0, "long": Ride.UP, "way": way, "off": false, "from": p.global_position}
	p.person.seat = _pose
	p.person.pose("idle")
	if s.cart == null: s.body.act("mount_dip")
	game.cues.play("cloth", p.global_position)


## In one jump from above, onto its back.
func leap(s: Node3D) -> void:
	if not independent(): return
	var p: Node3D = game.player
	if on != null or not s.spare(): return
	if _owned_by_other(s): theft(s)
	if p.armed: game.draw_rifle(false)
	p.crouch(false)
	if not p.wields in HANDY: p.wields = ""
	on = s
	s.mode = s.RIDDEN
	walks = false
	_off = false
	p.doing = "ride"
	p.velocity = Vector3.ZERO
	_move = {"t": 0.0, "long": 0.55, "way": _way_of(s), "off": false, "from": p.global_position, "leap": true}
	p.person.seat = _pose
	game.cues.play("cloth", p.global_position)


## Reins in, and off as soon as it stands.
func get_off() -> void:
	if on == null or not _move.is_empty(): return
	_off = true


func _down() -> void:
	var p: Node3D = game.player
	var way := -1.0
	if p.wish.x > 0.3: way = 1.0
	var at := _foot(on, way)
	if not _stands(at, on):
		way = -way
		at = _foot(on, way)
	if not _stands(at, on):
		# Wedged on both sides: behind it, or wherever there is ground at all.
		at = _ground(on.global_position - on.forward() * (float(on.body.size.length) * 0.5 + 0.7))
		if not _stands(at, on): at = game.ways.nearest(on.global_position)
	if p.armed: game.draw_rifle(false)
	p.scoped = false
	if p.drawn: game.bow.raise(false)
	_off = false
	_move = {"t": 0.0, "long": Ride.DOWN, "way": way, "off": true, "to": at}
	game.cues.play("cloth", p.global_position)


## Off, however it came about: the player is his own again.
func _loose() -> void:
	var p: Node3D = game.player
	var s := on
	on = null
	_move = {}
	_off = false
	_swing = {}
	if is_instance_valid(p.person): p.person.seat = Callable()
	if p.doing == "ride": p.doing = ""
	p.heading = INF
	p.velocity = Vector3.ZERO
	p._fall = 0.0
	if is_instance_valid(_pistol): _pistol.visible = false
	if is_instance_valid(s) and s.cart: for who: Node3D in s.cart.inside.duplicate(): if is_instance_valid(who) and who.get("with_me") == true: s.cart.let_out(who)
	if not is_instance_valid(s) or not s.alive(): return
	s.manned(false)
	s.speed = 0.0
	s.mode = s.LOOSE
	_last = s.id
	for y in yards: if y.at.distance_to(s.global_position) < 6.0: s.mode = s.TIED
	s.body.pose("tied" if s.mode == s.TIED else "stand")


## The pose of whoever sits there, asked for each picture.
func _pose() -> Dictionary:
	if on == null or not is_instance_valid(on): return {}
	var p: Node3D = game.player
	var k := 1.0
	if not _move.is_empty():
		k = clampf(float(_move.t) / float(_move.long), 0.0, 1.0)
		if _move.off: k = 1.0 - k
	if on.cart: return Ride.bench(on.cart.bench(), k, float(_move.get("way", -1.0)), on.cart.global_position.y)
	if _move.has("leap"):
		var end := Ride.sit(on.body)
		var from: Vector3 = _move.from + Vector3(0, HIP, 0)
		var at: Vector3 = from.lerp(end.hip, k) + Vector3(0, 0.7 * sin(PI * k), 0)
		for limb: String in ["L", "R", "lf", "rf"]: end[limb] = (end[limb] as Vector3) + (at - end.hip) * (1.0 - smoothstep(0.7, 1.0, k))
		end.hip = at
		end.w = smoothstep(0.0, 0.5, k)
		return end
	if not _move.is_empty(): return Ride.climb(on.body, float(_move.way), k)
	var o := {"speed": on.speed, "turn": on.spin, "low": 0.6 if on.flying else 0.0}
	if p.armed: o.aim = _aim_way() if p.scoped or _fired > 0.0 else on.forward().lerp(_aim_way(), 0.35) + Vector3(0, -0.55, 0)
	elif p.wields == "crossbow" and (p.drawn or game.bow.winding >= 0.0):
		o.upper = "aim" if p.drawn else "work"
		o.wring = clampf(wrapf(p.yaw - on.yaw, -PI, PI), -1.5, 1.5)
	if not _swing.is_empty():
		var w := sin(PI * clampf(float(_swing.t) / float(_swing.long), 0.0, 1.0))
		if _swing.how == "kick": o.kick = _swing.side * w
		else: o.wring = -_swing.side * 0.85 * w
	return Ride.sit(on.body, o)


func _aim_way() -> Vector3:
	var p: Node3D = game.player
	return Basis.from_euler(Vector3(p.pitch, p.yaw, 0)) * Vector3.FORWARD


# ------------------------------------------------------------------ on it

var _fired := 0.0


## One frame in the saddle. player.gd calls it in place of his legs.
func ride(dt: float) -> void:
	var p: Node3D = game.player
	if on == null:
		p.doing = ""
		return
	_fired = maxf(0.0, _fired - dt)
	p.running = false
	p.lean = 0.0
	p.stamina = minf(1.0, p.stamina + dt / 9.0)
	p.person.move(Vector3.ZERO, false)
	p.person.position.y = 0.0
	if not _move.is_empty():
		_moving(dt)
		return
	var go: float = -p.wish.y
	var turn: float = -p.wish.x
	if _off:
		go = -1.0 if on.speed > 0.3 else 0.0
		if absf(on.speed) < 0.5 and not on.flying and on.wild <= 0.0:
			on.speed = 0.0
			on.drive(dt, 0.0, 0.0, false, false)
			_sit()
			_down()
			return
	var fast: bool = p.want_run and go > 0.1
	if fast: walks = false
	on.drive(dt, go, turn, fast, walks)
	if on == null: return
	_rode += absf(on.speed) * dt
	if on.speed > 9.0: game.state.facts["did.galloped"] = true
	if on.flying: game.state.facts["did.leapt"] = true
	_sit()
	_look_ahead(dt)
	_gun_in_hand()


## His feet are drawn from the horse; what the watch, the bolts and the view
## ask for hangs from the pelvis.
func _sit() -> void:
	var p: Node3D = game.player
	var now := _pose()
	if now.is_empty(): return
	p.global_position = (now.hip as Vector3) - Vector3(0, HIP, 0)
	p.velocity = on.velocity
	p.person.rotation.y = on.cart.yaw if on.cart else on.yaw


func _moving(dt: float) -> void:
	var p: Node3D = game.player
	_move.t += dt
	on.speed = 0.0
	on.velocity = Vector3.ZERO
	on.body.move(Vector3.ZERO, 0.0)
	_sit()
	p.velocity = Vector3.ZERO
	if float(_move.t) < float(_move.long): return
	if not _move.off:
		var leapt: bool = _move.has("leap")
		_move = {}
		on.manned(true)
		_last = on.id
		if on.cart: _friends_in()
		game.state.facts["did.mounted"] = true
		# The prompt disappears as soon as a mount begins. Credit the
		# completed animation even if the player pressed E immediately.
		game.state.facts["lesson.mount"] = true
		game.cues.play("saddle", p.global_position)
		if on.title == "" : on.title = NAMES[on.seed % NAMES.size()]
		if leapt and on.nerve() < 0.7: on.frighten(on.nerve() + 0.3, p.global_position)
		# A horse knows who sits on it. A strange one has its doubts.
		elif on.trust < 0.08 and on.nerve() < 0.6 and _rng.randf() < 0.3: on.frighten(on.nerve() + 0.2, p.global_position)
		return
	var at: Vector3 = _move.to
	_loose()
	p.global_position = at + Vector3(0, 0.05, 0)
	p._was_floor = true
	game.state.facts["did.dismounted"] = true
	game.state.facts["lesson.dismount"] = true


## Left alone for a moment, the view swings round behind the horse. A hand on
## the mouse has it at once.
func _look_ahead(dt: float) -> void:
	var p: Node3D = game.player
	if p.puppet or p.scoped or p.drawn or absf(on.speed) < 1.2 or game.view._left_alone < 1.4: 
		_follow_look = 0.0
		return
	_follow_look = minf(1.0, _follow_look + dt * 0.8)
	var ease_ := 1.0 - exp(-(1.6 + 0.12 * on.speed) * _follow_look * dt)
	p.yaw = lerp_angle(p.yaw, on.yaw, ease_)
	p.pitch = lerpf(p.pitch, -0.14 + on.pitch * 0.6, ease_ * 0.7)


# -------------------------------------------------------------------- keys

## A key while he sits. True if it was for this.
func key(e: InputEvent) -> bool:
	if e.is_action_pressed("horse"):
		if not game.player.scoped: call_horse()
		return true
	if e.is_action_pressed("whistle"):
		if not game.player.scoped: game.reach.whistle()
		return true
	if on == null: return false
	var p: Node3D = game.player
	if not _move.is_empty(): return true
	if e.is_action_pressed("use"):
		if p.scoped: return false
		if game.reach.use.has("act") and game.reach.use.get("gate", false): game.reach.use.act.call()
		else: get_off()
		return true
	if e.is_action_pressed("jump"):
		_spur()
		return true
	if e.is_action_pressed("crouch"):
		walks = not walks
		return true
	if e.is_action_pressed("fire") and not p.armed and p.wields != "crossbow":
		strike()
		return true
	if e.is_action_pressed("fire") and p.armed and not _in_reach():
		game.note("You cannot shoot behind you from the saddle.")
		return true
	if e.is_action_pressed("fire") and p.armed: _fired = 0.8
	if e.is_action_pressed("aim") and not p.armed and p.wields != "crossbow":
		game.equip("pistol")
		return true
	if e.is_action_pressed("scope") and not p.armed and p.wields != "crossbow": return true
	# These want both feet on the ground.
	for action: String in ["takedown", "kill", "throw", "dress", "glass"]:
		if e.is_action_pressed(action):
			if action == "takedown": game.note("Get off first: %s." % preload("res://game/controls.gd").hint("use"))
			return true
	if e.is_action_pressed("reload") and not p.armed and p.wields != "crossbow": return true
	return false


## May he take that in his hands up here?
func handy(id: String) -> bool:
	if on == null or id in HANDY: return true
	game.note("You cannot use that on horseback. Pistol, sword and crossbow work.")
	return false


func _in_reach() -> bool:
	return absf(wrapf(game.player.yaw - (on.cart.yaw if on.cart else on.yaw), -PI, PI)) < SHOOTS


## Space: over what is in the way, and at a stand it rears and shakes off
## whoever has hold of it.
func _spur() -> void:
	if on.cart:
		game.note("A horse cannot jump with a cart behind it.")
		return
	game.lessons.did("jump")
	if on.jump() or on._busy <= 0.0: return
	_grabbed = 0
	for g: Node3D in game.around(on.global_position, 3.0):
		if not g.is_in_group("watch") or not g.up() or g.staggered > 0.5: continue
		var way: Vector3 = (g.global_position - on.global_position) * Vector3(1, 0, 1)
		if way.normalized().dot(on.forward()) < 0.2 and g.striking < 0.0: continue
		g.staggered = 1.8
		g.striking = -1.0
		g._shove = way.normalized() * 4.0
		g.act("hit")


## The blade to one side, or with empty hands a kick from the stirrup.
func strike() -> void:
	var p: Node3D = game.player
	if not _swing.is_empty() or on.cart: return
	var blade: bool = p.wields == "sword"
	var whom := _within(2.7 if blade else 2.1)
	if not whom and game.missions.frontier:
		whom=game.missions.frontier.post_near(4.0)
	var look := wrapf(p.yaw - on.yaw, -PI, PI)
	_side = signf((whom.global_position - on.global_position).dot(on.side())) if whom else (-1.0 if look > 0.0 else 1.0)
	if _side == 0.0: _side = 1.0
	_swing = {"how": "blade" if blade else "kick", "t": 0.0, "long": 0.75 if blade else 0.55, "side": _side, "hit": false}
	if blade: p.person.act("cut", 1.25)
	game.cues.play("swing", p.global_position)


func _within(reach: float) -> Node3D:
	var best: Node3D
	var least := INF
	for who: Node3D in game.around(on.global_position + on.forward() * on.speed * 0.2, reach + 0.6):
		if not game.fight.hostile(who): continue
		var to: Vector3 = who.global_position - on.global_position
		var off := absf(to.dot(on.side()))
		if off > reach or to.dot(on.forward()) < -1.0 or absf(to.y) > 1.6: continue
		if to.length() < least:
			least = to.length()
			best = who
	return best


func _blade(dt: float) -> void:
	if _swing.is_empty(): return
	_swing.t += dt
	if on == null or float(_swing.t) >= float(_swing.long):
		_swing = {}
		return
	# The whole arc of it cuts, not one moment: at a gallop that is three metres.
	if _swing.hit or float(_swing.t) < float(_swing.long) * 0.2 or float(_swing.t) > float(_swing.long) * 0.8: return
	var blade: bool = _swing.how == "blade"
	var who := _within(2.5 if blade else 1.9)
	if who == null:
		if game.scenes.cut_down(on.global_position, 2.6 if blade else 2.0):
			_swing.hit = true
			game.cues.play("hit", on.global_position)
			game.view.punch(0.5)
		return
	_swing.hit = true
	var way: Vector3 = (on.forward() * maxf(1.0, on.speed) * 0.3 + on.side() * _side).normalized()
	who.struck_on = who.global_position + Vector3(0, 1.45, 0)
	game.fight.last = who
	game.fight.hit_at = game.state.elapsed
	# The horse is behind the blow.
	var harm: float = (70.0 if blade else 34.0) + absf(on.speed) * (9.0 if blade else 4.0)
	var how: String = who.struck_by_hand(harm, true, blade, way) if who.has_method("struck_by_hand") else "down"
	who.person.reel(way, 1.8, "side")
	game.cues.play("knife" if blade else "hit", who.eye())
	game.cues.play("impact_body", who.eye(), 6.0)
	if blade: game.fx.blood(who.struck_on, way, 1.3)
	game.view.jolt(0.3)
	game.view.punch(0.7)
	game.stop_short(0.08)
	if how == "down":
		if blade: game.killed(who, way * 2.6, "sword")
		else: game.knocked(who, way * 2.2)


## The pistol, in the hand of whoever is seen from behind.
func _gun_in_hand() -> void:
	if DisplayServer.get_name() == "headless": return
	var show_it: bool = game.player.armed and not game.player.scoped
	if show_it and not is_instance_valid(_pistol):
		_pistol = (load(game.rifle.GUNS.pistol.model) as PackedScene).instantiate()
		add_child(_pistol)
	if not is_instance_valid(_pistol): return
	_pistol.visible = show_it
	if not show_it: return
	var hand: Vector3 = game.player.person.limb("R Hand")
	var way: Vector3 = _aim_way() if _fired > 0.0 else on.forward().lerp(_aim_way(), 0.35) + Vector3(0, -0.55, 0)
	_pistol.global_transform = Transform3D(Basis.looking_at(way.normalized()), hand + way.normalized() * 0.10 + Vector3(0, 0.055, 0))


# ------------------------------------------------------- blows at the rider

## A blow or a bolt meant for him. The horse takes a part, and a horse that
## stands still is a rider who can be pulled down.
func struck(amount: float, from: Vector3) -> void:
	if on == null: return
	on.hurt(amount * 0.35, from)
	if on == null: return
	if from == Vector3.INF or from.distance_to(on.global_position) > 4.0 or on.speed > 3.0: return
	_grabbed = _grabbed + 1 if game.state.elapsed - _grabbed_at < 5.0 else 1
	_grabbed_at = game.state.elapsed
	if _grabbed >= 2:
		_grabbed = 0
		_threw("hands", on)
	else: game.ui.hud.tell("They are pulling you down! Ride on, or press %s." % preload("res://game/controls.gd").hint("jump"))


func _threw(why: String, s: Node3D) -> void:
	if s != on or not _move.is_empty(): return
	var p: Node3D = game.player
	var from: Vector3 = p.global_position
	var way := 1.0 if _rng.randf() < 0.5 else -1.0
	var at := Vector3.INF
	for off: float in [way, -way]:
		var to: Vector3 = _ground(s.global_position + s.side() * off * 1.5 + s.forward() * clampf(s.speed * 0.15, 0.0, 1.5))
		if _stands(to, s) and game.clear(p.chest(), to + Vector3(0, 0.7, 0)):
			at = to
			break
	if at == Vector3.INF: at = game.ways.nearest(s.global_position)
	if p.armed: game.draw_rifle(false)
	_loose()
	p.global_position = from
	p.doing = "thrown"
	p._until = 0.0
	game.cues.play("cloth", from)
	game.ui.hud.tell({"spears": "%s will not go into the spears", "hands": "They pulled you off %s", "dead": "%s is dead", "cloud_down": "%s went down"}.get(why, "%s threw you off") % s.title)
	var t := p.create_tween()
	t.tween_method(func(k: float) -> void: p.global_position = from.lerp(at, k) + Vector3(0, 0.5 * sin(PI * k), 0), 0.0, 1.0, 0.45)
	t.tween_callback(func() -> void:
		if p.doing != "thrown": return
		p.global_position = at + Vector3(0, 0.04, 0)
		p._fall = 0.0
		game.cues.play("body_fall", at)
		game.watch.noise(at, 9.0, "land")
		game.view.jolt(0.6)
		p.person.act("stand_up")
		p.begin("up", 1.35)
		# Under a rider's own weight, from the height of a table.
		if why != "hands": p.hurt(9.0, Vector3.INF))
	if s.alive() and why != "hands": s.run_from(at, 24.0)


func _died(s: Node3D) -> void:
	var was_mine: bool = s.mine
	var is_cloud: bool = was_mine and s.title == "Cloud"
	if s == on: _threw("cloud_down" if is_cloud else "dead", s)
	if s.rider: unseat(s.rider)
	if s.load_on: _lay_down(s)
	if s.cart: _unharness(s)
	var was_fav: bool = s.id == favourite
	s.mine = false
	if is_cloud:
		_recover_cloud(s, was_fav)
		return
	if was_mine: game.note("%s is dead." % s.title)
	if was_fav:
		var left := own()
		favourite = left[0].id if not left.is_empty() else 0
	if own().is_empty(): game.state.facts["horse.dead"] = true


func _cloud_stable(near: Vector3) -> Dictionary:
	var y := nearest_yard(near, true)
	if not y.is_empty(): return y
	y = yard("stable_ford")
	if not y.is_empty(): return y
	y = nearest_yard(near, false)
	if not y.is_empty(): return y
	return yards[0] if not yards.is_empty() else {}


## Cloud is meta-persistent: if felled, Cloud recovers back at a stable with
## trust and gear intact so the player can never permanently lose Cloud.
func _recover_cloud(s: Node3D, make_fav: bool) -> void:
	var y := _cloud_stable(s.global_position)
	if y.is_empty(): return
	var back := add(s.kind, s.seed)
	adopt(back, "Cloud")
	back.trust = s.trust
	back.gear = s.gear.duplicate()
	back.fed_on = s.fed_on
	back.groomed_on = s.groomed_on
	_to_rail(back, y)
	game.state.found["stable " + y.id] = true
	game.state.facts.erase("horse.dead")
	if make_fav or fav() == null:
		favourite = back.id
		_last = back.id
	game.note("Cloud went down, but recovered at %s. Collect Cloud there or from any stable." % y.name)


## Returns Cloud cleanly back to a stable (unstuck and healed) after capture,
## sleeping, or finishing a mission while not riding or beside Cloud.
func return_cloud_to_stable(force := false) -> bool:
	var cloud := by_name("Cloud")
	if cloud == null or cloud == on or in_stall(cloud): return false
	if not force:
		if not independent(): return false
		var fits: bool = cloud._fits(cloud.global_position, cloud.yaw)
		if cloud.away < 20.0 and fits: return false
	var y := _cloud_stable(cloud.global_position)
	if y.is_empty(): return false
	if cloud.load_on: _lay_down(cloud)
	_to_rail(cloud, y)
	return true


## A bullet or a bolt that met a horse. rifle.gd, bow.gd and bolts.gd ask.
func shot(s: Node3D, much: float, from: Vector3, at: Vector3) -> void:
	if not s.alive(): return
	game.fx.blood(at, (at - from).normalized(), 0.8)
	s.hurt(much, from)
	if _owned_by_other(s) and s != on and much > 0.0: robbed(s.global_position, "A guard saw you shoot a horse.", 1)


# ------------------------------------------------------------------- theft

func theft(s: Node3D) -> void:
	if not _owned_by_other(s): return
	s.stolen = true
	s.remove_meta("stands")
	game.state.facts["did.stole_horse"] = true
	var guards := robbed(s.global_position, "A guard saw you steal a horse.", 2)
	var others := false
	for who: Node3D in game.around(s.global_position, 18.0):
		if not who.is_in_group("townsfolk") or not who.up() or not game.watch.sees(who): continue
		others = true
		who.fright(s.global_position, true)
	for y in yards:
		if is_instance_valid(y.keeper) and y.keeper.up() and y.keeper.global_position.distance_to(s.global_position) < 16.0:
			others = true
			game.say(y.keeper, "Thief! Stop! That is not your horse!", 40.0)
			game.cues.play("shout", y.keeper.eye())
			y.keeper.tell(game.player.global_position)
	# Nobody looks for a horse that nobody misses yet.
	s.known_at = game.state.elapsed + (0.0 if guards else (45.0 if others else 150.0))
	game.note("You stole a horse. Guards who come close will know its brand. A smith at a stable can change it.")


## Was it seen by the watch? Then they come, and count so many stars.
func robbed(at: Vector3, words: String, stars: int) -> bool:
	var p: Node3D = game.player
	var saw := false
	for g: Node3D in game.watch.guards:
		if not g.up() or not g.visible or g.held_by or g.alone or g.global_position.distance_to(at) > 45.0: continue
		if Senses.sight(g.eye(), g.forward(), p.chest(), game.light_on_player, false, p.speed(), 0.6) < 0.06 or not game.clear(g.eye(), p.chest()): continue
		saw = true
		g.spot()
	if saw: game.watch._accuse(stars, words)
	return saw


## Somebody in a saddle beside him who can be pulled out of it, or null.
func to_drag(at: Vector3) -> Node3D:
	if not independent(): return null
	if on != null: return null
	for s in steeds:
		if s.rider == null or not is_instance_valid(s.rider) or not s.rider.up() or game.friendly(s.rider) or absf(s.global_position.y - at.y) > 1.3: continue
		if _touch(s, at).distance_to(at) < 2.4 and s.speed < 6.5: return s.rider
	return null


## Out of the saddle with him, and into it.
func drag(who: Node3D) -> void:
	if not independent(): return
	var p: Node3D = game.player
	var s: Node3D = who.steed
	if s == null or on != null or p.doing != "": return
	who.halt()
	who.velocity = Vector3.ZERO
	s.speed = 0.0
	var way := _way_of(s)
	var at := _foot(s, way)
	if not _stands(at, s): at = p.global_position
	if p.armed: game.draw_rifle(false)
	p.wields = ""
	p.step_to(at, atan2(-(s.global_position - at).x, -(s.global_position - at).z), func() -> void:
		p.begin("take", 1.15, func() -> void: if is_instance_valid(s) and s.spare(): mount(s))
		p.heading = atan2(-(s.global_position - at).x, -(s.global_position - at).z)
		p.person.act("grab", 1.9)
		_in(0.42, func() -> void:
			if not is_instance_valid(who) or not who.up() or who.steed != s: return
			var watchman: bool = who.is_in_group("watch")
			game.cues.play("takedown", s.global_position)
			game.watch.noise(s.global_position, 12.0, "struggle", who)
			# Down on this side, past him, and not onto him.
			who.global_position = _ground(s.global_position + s.side() * way * 1.0 - s.forward() * 1.1)
			unseat(who)
			who.go_down(false, s.side() * way * 1.6 - s.forward() * 0.8)
			var r: Dictionary = game.bodies.row_of(who)
			if not r.is_empty(): r.wakes = game.state.elapsed + (9.0 if watchman else 4.5)
			if watchman: game.state.tally.knocked += 1
			theft(s)))


## Whoever sits on a horse, on the ground beside it and on his own feet.
func unseat(who: Node3D) -> void:
	var s: Node3D = who.steed
	who.steed = null
	who.raised = 0.0
	who.body.position.y = 0.0
	who.person.seat = Callable()
	if not is_instance_valid(s): return
	s.rider = null
	if s.alive():
		s.mode = s.LOOSE
		s.body.pose("stand")
		who._track = _ground(s.global_position + s.side() * 0.9)
		who._aside = Vector3.ZERO


## Puts one who walks into a saddle: from now on he goes by its legs.
func seat(who: Node3D, s: Node3D) -> void:
	who.steed = s
	s.rider = who
	s.mode = s.LED
	s.yaw = who.rotation.y
	s.global_position = who.global_position
	s.body.pose("stand")
	who.raised = s.body.saddle().origin.y - s.body.global_position.y - HIP
	who.body.position.y = who.raised
	who.pose("idle")
	who.person.seat = func() -> Dictionary: return Ride.sit(s.body, {"speed": s.speed}) if is_instance_valid(s) and s.is_inside_tree() else {}


# -------------------------------------------------------- his own horses

func by_id(id: int) -> Node3D:
	for s in steeds: if s.id == id and is_instance_valid(s): return s
	return null


func own() -> Array:
	return steeds.filter(func(s: Node3D) -> bool: return s.mine and s.alive())


func fav() -> Node3D:
	var s := by_id(favourite)
	return s if s and s.alive() else null


## Makes it his. The first is the favourite.
func adopt(s: Node3D, name_ := "") -> void:
	s.mine = true
	s.owner_of = ""
	s.remove_meta("stands")
	if name_ != "": s.title = name_
	elif s.title == "" or s.title == Steed.KINDS[s.kind].name:
		var used := own().map(func(o: Node3D) -> String: return o.title)
		for i in NAMES.size():
			s.title = NAMES[(s.seed + i) % NAMES.size()]
			if not s.title in used: break
	game.state.facts["own.horse"] = true
	if fav() == null: favourite = s.id


func stable_label() -> String:
	if fav() == null: _keep_missions()
	var s := _to_stable()
	return "Stable %s here" % s.title if s else "Stable"


## Before the rail of a stable, for a mark {"stable": id}. Null without such a one.
func front(id: String) -> Variant:
	var y := yard(id)
	return y.at + Basis(Vector3.UP, y.yaw) * Vector3(0, 0, 1.6) if not y.is_empty() else null


func in_stall(s: Node3D) -> bool:
	return s.has_meta("stall")


## The horse that would be put up here: the one that he rode last or owns.
func _to_stable() -> Node3D:
	var last := by_id(_last)
	if last and last.alive() and last != on and last.rider == null and not in_stall(last) and (last.mine or last.stolen): return last
	var f := fav()
	if f and f != on and not in_stall(f): return f
	return null


## Into the stable with it. Whatever it was, it is his now: a stolen one keeps
## its brand until a smith has been paid.
func put_up(s: Node3D, y: Dictionary) -> void:
	if not _can_stable(s, y): return
	if s == on or not s.alive(): return
	if not s.mine:
		if own().size() >= MOST:
			game.note("Your stable is full: %d horses. Sell one first." % MOST)
			game.cues.play("refuse")
			return
		adopt(s)
	if s.load_on: _lay_down(s)
	_to_rail(s, y)
	game.state.facts["did.stabled"] = true
	game.cues.play("door", y.at)
	game.note("%s is in the stable at %s. You can get it back from any stable." % [s.title, y.name])
	game.reach.look()


func _to_rail(s: Node3D, y: Dictionary) -> void:
	s.set_meta("stall", y.id)
	for spot: Dictionary in y.rail:
		if steeds.any(func(o: Node3D) -> bool: return o != s and o.alive() and o.global_position.distance_to(spot.at) < 1.2): continue
		s.put(spot.at, spot.yaw)
		break
	s.mode = s.TIED
	s.body.pose("tied")
	s.health = s.full()
	s.wind = 1.0
	if s.cart: s.cart.hitch(s)


## From its stall to the yard where he is.
func bring_out(s: Node3D, y: Dictionary) -> void:
	s.remove_meta("stall")
	_to_rail(s, y)
	s.remove_meta("stall")


func _feeds(s: Node3D) -> String:
	if s.fed_on == game.state.day: return ""
	for item: String in ["bun", "ration"]: if game.state.has(item): return item
	return ""


func feed(s: Node3D) -> void:
	var item := _feeds(s)
	if item == "": return
	game.state.give(item, -1)
	s.fed_on = game.state.day
	s.trust = minf(1.0, s.trust + 0.08)
	game.state.facts["did.fed_horse"] = true
	var nose: Vector3 = _ground(s.global_position + s.forward() * float(s.body.size.length) * 0.55)
	game.reach.at_it(nose, 0.6, "busy", 1.4, "work", func() -> void: game.note("%s trusts you more." % s.title))
	s.body.act("graze")


## Long and high: his own horse knows it.
func call_horse() -> void:
	if not independent():
		# Only Cloud may be summoned during the supervised ride. Returning
		# her after an accidental dismount must still be possible.
		if lesson_step() not in ["call", "ride", "race", "stable"]:
			if lesson_step() == "": game.note("Lan can teach you to ride in Stone Ford.")
			return
		var cloud := by_name("Cloud")
		if not cloud: return
		favourite = cloud.id
		_last = cloud.id
	var p: Node3D = game.player
	if p.gone or on != null or not p.doing in ["", "hide"]: return
	var s := fav()
	var last := by_id(_last)
	# The one he has just got off, if it is his only one or stands nearer.
	if last and last.alive() and last.rider == null and (s == null or last.mine and last.away < 60.0 and not in_stall(last)): s = last
	if s == null:
		var left: String = game.travel.horses_elsewhere()
		if not own().is_empty(): game.note("No horse here can come. Try a stable.")
		elif left != "": game.note(left + " Send for it at any stable, or buy a local mount.")
		else: game.note("You have no horse yet.")
		return
	if game.state.elapsed - _called < 1.5: return
	_called = game.state.elapsed
	game.cues.play("whistle_call", p.eye())
	p.person.act("whistle")
	game.lessons.did("called")
	if s.mode == s.COMING:
		game.note("%s is on its way." % s.title)
		return
	if s.cart:
		game.note("%s cannot find its way to you with a cart." % s.title)
		return
	var end := _meeting()
	if end == Vector3.INF:
		game.note("There is no open ground near you for %s. Go outside." % s.title)
		return
	var hears: bool = not in_stall(s) and s.away < HEARS + TRUSTS * s.trust
	if hears:
		var way := _shorter(game.ways.find(s.global_position, end), 1.6)
		if way.size() > 1 and s.away > 4.0:
			s.body.pose("stand")
			s.body.act("whinny")
			s.send(way, _comes_at(s), s.COMING)
			game.note("%s heard you and is coming." % s.title)
		else:
			game.note("%s is right here." % s.title)
			if not in_stall(s): game.state.facts["horse.came"] = true
		game.state.facts["did.called"] = true
		return
	if not s.mine: return
	# Out of hearing: the boy at the nearest stable lets it go, and it needs so long.
	var y := nearest_yard(p.global_position, true)
	# He knows no stable yet: then it sets out from where he left it.
	if y.is_empty(): y = {"at": game.ways.nearest(s.global_position), "name": "where you left it"}
	var way: PackedVector3Array = game.ways.find(y.at, end)
	var far := _long(way)
	var secs := clampf((far - COMES_FROM) / 9.0, 1.0, 16.0) * lerpf(1.3, 0.8, s.trust)
	game.state.facts["did.called"] = true
	var eta := roundi(secs + minf(far, COMES_FROM) / 8.0)
	game.note("%s is coming from %s." % [s.title, y.name] + (" About %d seconds." % eta if eta > 2 else ""))
	_in(secs, _appears.bind(s, y))


func _comes_at(s: Node3D) -> float:
	return minf(s.top(), lerpf(Steed.CANTER, 10.0, s.trust))


## It comes round a corner, some way off.
func _appears(s: Node3D, y: Dictionary) -> void:
	if not is_instance_valid(s) or not s.alive() or s == on or on != null: return
	var end := _meeting()
	if end == Vector3.INF: return
	var way: PackedVector3Array = game.ways.find(y.at, end)
	if way.size() < 2: return
	s.remove_meta("stall")
	var from: Vector3 = y.at
	var over := _long(way) - COMES_FROM
	if over > 0.0:
		var i := 1
		while i < way.size() - 1 and over > way[i].distance_to(way[i - 1]):
			over -= way[i].distance_to(way[i - 1])
			i += 1
		from = way[i - 1].move_toward(way[i], over)
		while i < way.size() - 1 and game.crowd.in_view(from) and from.distance_to(game.player.global_position) > 30.0:
			i -= 1
			if i < 1: break
			from = way[i]
	s.health = maxf(s.health, s.full() * 0.8)
	s.put(from, s.yaw)
	var on_: PackedVector3Array = _shorter(game.ways.find(from, end), 1.6)
	if on_.size() > 1: s.send(on_, _comes_at(s), s.COMING)
	game.cues.play("neigh", from)


## Where a horse can come to him, or INF: on the ground, within a few steps.
func _meeting() -> Vector3:
	var me: Vector3 = game.player.global_position
	var on_: Vector3 = game.ways.nearest(me)
	if on_.distance_to(me) < 9.0 and not (game.over(me) > 2.4 and absf(on_.y - me.y) > 1.5) and (game.over(on_) < 2.4 or game.world.district(me).contains("Mountain")) and _open(on_): return on_
	# Under a roof, or up on one: the nearest open ground, where it waits.
	for far: float in [8.0, 16.0, 26.0, 40.0]:
		var best := Vector3.INF
		for i in 12:
			var at: Vector3 = game.ways.nearest(Vector3(me.x, minf(me.y, 0.5), me.z) + Vector3(far, 0, 0).rotated(Vector3.UP, i * TAU / 12.0))
			if game.over(at) < 2.4 and me.distance_to(at) < me.distance_to(best) and _open(at): best = at
		if best != Vector3.INF: return best
	return Vector3.INF


## No roof over it: a horse does not come into the house.
func _open(at: Vector3) -> bool:
	return game.ray(at + Vector3(0, 1.0, 0), at + Vector3(0, 9.0, 0), 1).is_empty()


static func _long(way: PackedVector3Array) -> float:
	var out := 0.0
	for i in range(1, way.size()): out += way[i].distance_to(way[i - 1])
	return out


## The same way, but ending so many metres short.
static func _shorter(way: PackedVector3Array, by: float) -> PackedVector3Array:
	while way.size() > 2 and way[-1].distance_to(way[-2]) < by:
		by -= way[-1].distance_to(way[-2])
		way.remove_at(way.size() - 1)
	if way.size() >= 2 and way[-1].distance_to(way[-2]) > by: way[-1] = way[-1].move_toward(way[-2], by)
	return way


## Those on their way to him follow where he goes.
func _come(dt: float) -> void:
	for s in steeds:
		if s.mode != s.COMING: continue
		s.set_meta("again", float(s.get_meta("again", 0.0)) - dt)
		if s.walking():
			if float(s.get_meta("again")) <= 0.0:
				s.set_meta("again", 2.0)
				var end := _meeting()
				if end != Vector3.INF and s._way[-1].distance_to(end) > 5.0:
					var way := _shorter(game.ways.find(s.global_position, end), 1.6)
					if way.size() > 1: s.send(way, _comes_at(s), s.COMING)
		else:
			s.mode = s.LOOSE
			s.body.look_at_point(game.player.eye())
			game.state.facts["horse.came"] = true
			game.cues.play("snort", s.global_position)
			if s.away > 7.0: game.note("%s is waiting %d m from you, where it can stand. It is on your map." % [s.title, roundi(s.away)])


# ------------------------------------------------------ over its back, in the cart

## Where the body on his shoulder can go here, or {}.
func place_for(at: Vector3) -> Dictionary:
	if not independent(): return {}
	for s in steeds:
		if not s.spare() or s.away > 7.0: continue
		if s.cart:
			if s.cart.room() and s.cart.tail().distance_to(at) < 2.2: return {"label": "Hide the body %s" % Cart.KINDS[s.cart.kind].in, "act": _stow.bind(s)}
		elif s.load_on == null and _touch(s, at).distance_to(at) < 1.9: return {"label": "Lay the body across the horse", "act": _load.bind(s)}
	return {}


func _load(s: Node3D) -> void:
	var p: Node3D = game.player
	var who: Node3D = p.carrying
	if who == null: return
	p.carrying = null
	p.person.pose("idle")
	p.person.act("lift" if p.person.ACTS.has("lift") else "pickup")
	s.load_on = who
	who.person.limp(true)
	_hang(s)
	game.cues.play("body_lift", s.global_position)
	game.reach.look()


func _stow(s: Node3D) -> void:
	var p: Node3D = game.player
	var who: Node3D = p.carrying
	if who == null: return
	p.carrying = null
	p.person.pose("idle")
	who.person.limp(false)
	s.cart.take_in(who)
	game.cues.play("hay", s.cart.global_position)
	game.reach.look()


## Across its back behind the saddle, head on one side and feet on the other.
func _hang(s: Node3D) -> void:
	var who: Variant = s.load_on
	if not is_instance_valid(who) or who.up():
		s.load_on = null
		return
	var seat_: Transform3D = s.body.saddle()
	var flat := Basis(Vector3.UP, s.yaw)
	var turn: float = s.yaw + PI * 0.5
	var over: Vector3 = seat_.origin + flat * Vector3(0, 0, 0.42)
	who.global_position = over + Vector3(0, LAID, 0) + Basis(Vector3.UP, turn) * Vector3(0.18, 0, 0.12) + Basis(Vector3.UP, turn) * Vector3(-0.17, 0, 0.02)
	who.global_rotation = Vector3(0, turn + PI * 0.5, 0)


## How the shoulder that a body hangs over compares with a horse's back.
const LAID := -0.36


func unload(s: Node3D) -> void:
	var who: Node3D = s.load_on
	s.load_on = null
	if is_instance_valid(who): game.reach.carry(who)
	game.cues.play("body_lift", s.global_position)
	game.reach.look()


func _lay_down(s: Node3D) -> void:
	var who: Node3D = s.load_on
	s.load_on = null
	if not is_instance_valid(who): return
	who.global_position = _ground(s.global_position + s.side() * 1.0)
	who.person.limp(false)


# --------------------------------------------------------------- the yards

func nearest_yard(at: Vector3, found := false) -> Dictionary:
	var best := {}
	for y in yards:
		if found and not game.state.found.has("stable " + y.id): continue
		if best.is_empty() or y.at.distance_to(at) < best.at.distance_to(at): best = y
	return best


func yard(id: String) -> Dictionary:
	for y in yards: if y.id == id: return y
	return {}


var here := {}


func open_yard(y: Dictionary) -> void:
	if not independent(): return
	if game.watch.hunted():
		game.note("Not while guards are chasing you.")
		return
	here = y
	game.open("stable")


# ------------------------------------------------------ what others ask

## What a guard makes of him on a horse: rows as in disguise.gd.
func reasons() -> Array:
	var out: Array = []
	if on == null: return out
	if on.branded(): out.append([0.55, "Stolen horse: they know its brand", "a smith can change it"])
	if on.load_on: out.append([1.0, "A body across the horse", "{use}, then take it down"])
	var town: bool = not game.disguise.zone.tag in ["country"]
	if town and on.speed > 5.5: out.append([0.3 if game.disguise.curfew else 0.16, "Galloping through the streets", "slow down"])
	return out


## Something loud. Everything with four legs has an opinion.
func heard(at: Vector3, loud: float, kind: String) -> void:
	var much: float = {"shot": 0.85, "boom": 1.25, "cracker": 0.95, "crack": 0.7}.get(kind, 0.0)
	if much <= 0.0: return
	for s in steeds:
		var far: float = s.global_position.distance_to(at)
		if far < loud and far < 90.0: s.frighten(much * (1.0 - 0.6 * far / 90.0), at)


## Words of lessons.gd.
func now(word: String) -> bool:
	match word:
		"horse": return on == null and game.reach.use.get("label", "").begins_with("Get on")
		"steal": return on == null and "steal the horse" in game.reach.use.get("label", "")
		"riding": return mounted()
		"trotting": return mounted() and on.speed > 3.4
		"cantering": return mounted() and on.speed > 6.5
		"galloped": return mounted() and on.speed > 8.5
		"driving": return mounted() and on.cart != null
		"off_horse": return on == null and game.state.know("did.mounted")
		"own_far": return on == null and fav() != null and fav().away > 14.0 and not in_stall(fav())
		"called_it": return game.state.know("did.called")
		"yard": return on == null and not here_now().is_empty()
		"saddle_rider": return game.reach.grip.get("how", "") == "saddle"
		"leapt": return on != null and on.flying
	return false


## The keys that matter in the saddle, for the strip along the bottom.
func keys() -> Array:
	if on.cart: return [[["forward", "left", "back", "right"], "Drive"], [["use"], "Get off"], [["map"], "Map"]]
	var p: Node3D = game.player
	var out: Array = [[["forward", "left", "back", "right"], "Ride"], [["run"], "Gallop"], [["jump"], "Jump" if on.speed > 2.8 else "Rear up"]]
	if p.armed: out.append_array([[["aim"], "Aim"], [["fire"], "Fire"], [["draw"], "Put away"]])
	elif p.wields == "crossbow": out.append_array([[["aim"], "Aim"], [["fire"], "Shoot" if game.state.wound else "Load"]])
	else: out.append_array([[["fire"], "Slash" if p.wields == "sword" else "Kick"], [["crouch"], "Trot" if walks else "Walk"], [["wheel"], "Weapons"]])
	out.append([["use"], "Get off"])
	return out


## What calling the horse would do now, in words for a prompt, or "": only where a
## mission waits for it, or the first few times.
func hint() -> String:
	if not independent() and lesson_step() != "call": return ""
	var s := fav()
	if on != null or s == null or s.mode == s.COMING or game.watch.hunted() or game.state.know("horse.came") and not _asked_for(): return ""
	return "Call %s" % s.title if s.away > (4.0 if _asked_for() else 14.0) and (_asked_for() or not in_stall(s)) else ""


func _asked_for() -> bool:
	var row: Dictionary = game.missions.followed()
	return not row.is_empty() and str(game.missions.now(row.id).get("any", "")).contains("did.called")


func here_now() -> Dictionary:
	var y := nearest_yard(game.player.global_position)
	return y if not y.is_empty() and y.at.distance_to(game.player.global_position) < 9.0 else {}


## Results of the story: `do horse ...`.
##   gift <kind> <stable> <name>   one of his own stands at that rail, or by that place
##   off                           he and whoever rides along stand on their feet, for a scene
func deed(w: Array) -> void:
	match w[0]:
		"gift":
			if by_name(w[3]) != null: return
			var y := yard(w[2])
			var by: Dictionary = game.world.place(w[2])
			if y.is_empty() and by.is_empty(): return
			game.state.facts.erase("horse.dead")
			var s := add(w[1], hash(w[3]) % 900)
			adopt(s, w[3])
			s.trust = 0.35
			favourite = s.id
			_last = s.id
			if y.get("id","")=="stable_ford" and w[3]=="Cloud" and lesson_step()=="mount":
				# The rental rail faces a barrier. Lan leads the training
				# mare out first and points her down the open lane.
				var start := _stand_by(y.at,y.yaw,Vector3(-2.65,0,1.5),PI+.42)
				s.put(start.at,start.yaw)
				s.mode = s.LOOSE
			elif not y.is_empty(): _to_rail(s, y)
			else:
				# Where the step leads: beside its mark.
				var off: Array = w[4] if w.size() > 4 else [0, 0, 0]
				s.put(game.ways.nearest(by.at + Basis(Vector3.UP, by.yaw) * Vector3(off[0], off[1], off[2])), by.yaw + deg_to_rad(float(w[5] if w.size() > 5 else 0.0)))
				s.mode = s.LOOSE
			s.remove_meta("stall")
		"off":
			company.off_now()
			if on == null: return
			var s := on
			var at := _foot(s, -1.0)
			if not _stands(at, s): at = _foot(s, 1.0)
			_loose()
			game.player.global_position = (at if _stands(at, s) else game.ways.nearest(s.global_position)) + Vector3(0, 0.05, 0)
		"rest":
			for s in own():
				s.health = s.full()
				s.trust = minf(1.0, s.trust + 0.05)
				s.fed_on = game.state.day
		_: push_error("Unknown deed of horses: " + " ".join(PackedStringArray(w)))


## Owned horses currently left in other cities, favourites & Cloud first.
func away_horses() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for away: String in game.state.elsewhere:
		var r: Dictionary = game.state.elsewhere[away].get("riding", {})
		var fav_id: int = int(r.get("favourite", 0))
		var place_name: String = game.Places.row(away).name
		for h: Dictionary in r.get("own", []):
			if not h.get("mine", false): continue
			out.append({
				"place": away,
				"place_name": place_name,
				"id": int(h.get("id", 0)),
				"title": str(h.get("title", "Horse")),
				"kind": str(h.get("kind", "pony")),
				"favourite": int(h.get("id", 0)) == fav_id or str(h.get("title", "")) == "Cloud",
			})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.favourite != b.favourite: return a.favourite
		return a.title < b.title)
	return out


func _elsewhere_has_cloud() -> bool:
	for away: String in game.state.elsewhere:
		for h: Dictionary in game.state.elsewhere[away].get("riding", {}).get("own", []):
			if h.get("mine", false) and str(h.get("title", "")) == "Cloud": return true
	return false


## Brings an owned horse from another city cleanly into this stable's rail,
## removing it from game.state.elsewhere so no duplicate ever exists.
func recall_from(away: String, horse_id: int, y: Dictionary) -> Node3D:
	if y.is_empty() or own().size() >= MOST: return null
	var there: Dictionary = game.state.elsewhere.get(away, {})
	var r: Dictionary = there.get("riding", {})
	var list: Array = r.get("own", [])
	var found_idx := -1
	for i in list.size():
		var row: Dictionary = list[i]
		if row.get("mine", false) and int(row.get("id", 0)) == horse_id:
			found_idx = i
			break
	if found_idx < 0: return null
	var d: Dictionary = list[found_idx].duplicate(true)
	list.remove_at(found_idx)
	var was_fav: bool = int(r.get("favourite", 0)) == horse_id
	if was_fav:
		var next_fav := 0
		for row: Dictionary in list:
			if row.get("mine", false):
				next_fav = int(row.get("id", 0))
				break
		r["favourite"] = next_fav
	if int(r.get("last", 0)) == horse_id:
		r["last"] = int(r.get("favourite", 0))
	var s := add(str(d.get("kind", "pony")), int(d.get("seed", 1)))
	var fresh_id: int = s.id
	s.unpack(d)
	s.id = fresh_id
	s.gear = d.get("gear", {}).duplicate(true)
	s.mine = true
	s.owner_of = ""
	if str(d.get("cart", "")) != "":
		game.state.facts["own." + str(d.get("cart", ""))] = true
	_to_rail(s, y)
	if fav() == null or s.title == "Cloud" or was_fav:
		favourite = s.id
	_last = s.id
	game.state.facts["own.horse"] = true
	game.cues.play("neigh", y.at)
	game.note("%s has arrived from %s and stands at the rail." % [s.title, game.Places.row(away).name])
	return s


func by_name(name_: String) -> Node3D:
	for s in steeds: if s.title == name_ and s.mine and s.alive(): return s
	return null


## A lesson points to the horse named in that lesson. Keep the player's
## stable favourite intact when Hu lends Sand or a step asks for Thistle.
func mission_horse() -> Node3D:
	var row: Dictionary = game.missions.followed()
	if not row.is_empty() and game.missions.here(row.id):
		var loan: Dictionary = game.missions.step_of(row.id).get("horse", {})
		if not loan.is_empty():
			var s := by_name(loan.name)
			if s != null or not loan.get("any", false): return s
	return fav()


func mark() -> Variant:
	var s := mission_horse()
	if s == null:
		_keep_missions()
		s = mission_horse()
	return s.global_position if s else null


## While he sits: the one thing that E does besides getting off.
func use_now() -> Dictionary:
	if absf(on.speed) < 1.5:
		for d: Dictionary in game.doors.rows:
			if d.want < 0.5 and Vector2(d.at.x - on.global_position.x, d.at.z - on.global_position.z).length() < 4.2 and game.doors.can_open(d, game.player.global_position): return {"label": "Open the gate", "act": game.doors.use.bind(d), "at": d.at, "gate": true}
	return {"label": "Get off", "act": get_off, "at": game.player.global_position}


## What Space would do now, for a prompt, or "".
func jump_hint() -> String:
	return "Jump over it" if mounted() and on.speed > 2.8 and on._fence > 0.0 and not on.flying and on._leaping <= 0.0 else ""


# ------------------------------------------------------------------- saves

func pack() -> Dictionary:
	return {"next": _next_id, "favourite": favourite, "last": _last, "on": on.id if on and mounted() else 0,
		"own": steeds.filter(func(s: Node3D) -> bool: return s.alive() and (s.mine or s.stolen and s.rider == null)).map(func(s: Node3D) -> Dictionary:
			var d: Dictionary = s.pack()
			d.merge({"mine": s.mine, "stall": s.get_meta("stall", ""), "cart": s.cart.kind if s.cart else "", "tied": s.mode == s.TIED})
			return d)}


func unpack(data: Dictionary) -> void:
	if data.is_empty(): return
	for d: Dictionary in data.own:
		var s := add(d.kind, d.seed)
		s.id = d.id
		_next_id = maxi(_next_id, int(d.id) + 1)
		s.unpack(d)
		s.mine = d.mine
		if d.stall != "": s.set_meta("stall", d.stall)
		s.put(d.at, d.yaw)
		s.mode = s.TIED if d.tied else s.LOOSE
		if d.cart != "": _harness(s, d.cart)
	_next_id = maxi(_next_id, int(data.next))
	favourite = data.favourite
	_last = data.last
	_mark_known_stables()
	# Meta-persistent Cloud: if a save already earned Cloud and lost her before,
	# put Cloud back at a stable so she is never permanently missing.
	if game.state.place == "lingzhou" and (game.state.know("horse.first") or game.state.know("horse.trained") or game.missions.done("first_horse")) and by_name("Cloud") == null and not _elsewhere_has_cloud() and not yards.is_empty():
		var y := _cloud_stable(game.player.global_position)
		if not y.is_empty():
			var back := add("pony", hash("Cloud") % 900)
			adopt(back, "Cloud")
			back.trust = 0.35
			_to_rail(back, y)
			game.state.found["stable " + y.id] = true
			game.state.facts.erase("horse.dead")
			if fav() == null: favourite = back.id
	var up := by_id(data.on)
	if up == null: return
	on = up
	up.mode = up.RIDDEN
	game.player.doing = "ride"
	_move = {}
	up.manned(true)
	game.player.person.seat = _pose
	_sit()


func _one(of: Array) -> Variant:
	return of[_rng.randi() % of.size()]


# ------------------------------------------------------------ for the others

func page(out: Array[Dictionary]) -> void:
	stalls.page(out)


## Every stable of this place, for a map: [{id, name, at, found}].
func stables() -> Array:
	return stalls.stables()


## From here to a stable that he has found, with his horse. Says whether it went.
func travel(id: String) -> bool:
	return stalls.travel(id)
