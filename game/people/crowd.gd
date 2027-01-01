extends Node3D
## Fills the streets by the hour: how many in each field of the plan, who they
## are, where they come from, and what they do when something happens. There
## are only so many people, so most of them are where the player is. They stand
## together, at stalls and in queues and in talk, with room between.

const Doors := preload("res://game/doors.gd")
const Townsman := preload("res://game/people/townsman.gd")
const Sites := preload("res://game/people/sites.gd")
const Mobile := preload("res://game/mobile.gd")
## Those of the streets, and what two overheard talks may add to them.
const MOST := 64
const MOST_PHONE := 24
const EVER := 70
## How full a field is by how far off the player is: [metres, share]. The one
## he stands in is as full as such a street gets.
const NEAR := [[12.0, 1.6], [45.0, 1.1], [90.0, 0.6], [150.0, 0.3], [9999.0, 0.12]]
## Fewer than this round the player would not hide anybody, and on a long quay
## they are further apart.
const COMPANY := [11, 16]
const COMPANY_PHONE := [7, 10]
const LONG := 80.0
## Of ten, so many keep together. The others go about alone.
const TOGETHER := 0.86
## Share of a field's fullest hour, by what brings people there: [hour, share].
const HOURS := {
	"market": [[0, 0.0], [5.5, 0.1], [8, 0.8], [12, 1.0], [14, 0.75], [16.5, 1.0], [18.6, 0.8], [19.3, 0.08], [21, 0.0], [24, 0.0]],
	"walk": [[0, 0.0], [5, 0.3], [8, 0.8], [12, 0.8], [18, 1.0], [19.3, 0.15], [21, 0.0], [24, 0.0]],
	"work": [[0, 0.0], [5, 0.5], [7, 1.0], [12, 0.6], [16, 1.0], [18, 0.5], [19.2, 0.0], [24, 0.0]],
	"pray": [[0, 0.0], [5, 0.9], [8, 1.0], [10, 0.4], [17, 1.0], [19, 0.1], [20, 0.0], [24, 0.0]],
}
const KINDS := {
	"market": ["townsman", "townswoman", "servant", "elder", "townswoman", "townsman", "farmer"],
	"walk": ["townsman", "townswoman", "servant", "elder", "farmer"],
	"work": ["farmer", "servant", "townsman", "farmer"],
	"pray": ["elder", "townswoman", "monk", "townsman"],
}

var game: Node3D
var people: Array[Node3D] = []
var fields: Array = []
var _homes: Array[Vector3] = []
var _stalls: Array = []
var _next_id := 5000
var _clock := 0.0
var _turn := 0
var _worry := 0.0
## By field: the places people could gather, those in use now, and a file of porters.
var _sites := {}
var _open := {}
var _files := {}
var _warned := -99.0
var _tick_buf: Array[Node3D] = []
var _field_counts := {}
## Optional adaptive civilian cap set by game/pace.gd (-1 uses platform default).
var _adapt_cap := -1
## Nobody comes out, until the next hour that is slept or waited through.
var shut := false


func setup(of: Node3D) -> void:
	game = of
	if game.sparring:
		shut = true
		return
	fields = game.world.areas("crowd").filter(func(f: Dictionary) -> bool: return not Doors.shut_off(game, Vector3(f.box[0], 0, f.box[1])))
	for d: Dictionary in game.world.doors:
		if game.world.place(d.get("place", d.id)).get("kind", "") == "house_gate" and d.tag in game.world.site.homes: _homes.append(d.at + Vector3(sin(d.yaw), 0, cos(d.yaw)) * 1.5)
	for m: Dictionary in game.world.marks("home"): if not Doors.shut_off(game, m.at): _homes.append(m.at)
	if _homes.is_empty():
		for m: Dictionary in game.marks.of("chest"):
			if m.at.y < 1.0: _homes.append(m.at)
	# Behind the counter, or at the door of a shop, where the town has them.
	for m: Dictionary in game.marks.of("trader") + game.marks.of("post"):
		var of_: String = m.get("in", "")
		if of_.begins_with("stall") or of_.begins_with("shop"): _stalls.append({"at": m.at, "yaw": m.yaw + PI})
	if _stalls.is_empty(): _stalls = game.marks.of("stall")
	_stalls.shuffle()
	for f: Dictionary in fields: _sites[f.id] = Sites.of_field(f, game.marks.of("stall"), game)
	fill()


## Sealed ground has been opened: those who work there are there now.
func people_opened() -> void:
	for f: Dictionary in game.world.areas("crowd"):
		if fields.has(f) or Doors.shut_off(game, Vector3(f.box[0], 0, f.box[1])): continue
		fields.append(f)
		_sites[f.id] = Sites.of_field(f, game.marks.of("stall"), game)
	for m: Dictionary in game.world.marks("home"): if not m.at in _homes and not Doors.shut_off(game, m.at): _homes.append(m.at)


static func share(what: String, hour: float) -> float:
	var rows: Array = HOURS.get(what, HOURS.walk)
	for i in rows.size() - 1:
		if hour <= rows[i + 1][0]: return lerpf(rows[i][1], rows[i + 1][1], inverse_lerp(rows[i][0], rows[i + 1][0], hour))
	return 0.0


## How many the hour would bring to a field. Fear and closed doors thin them.
func wanted(field: Dictionary) -> int:
	return roundi(_by_hour(field))


func _by_hour(field: Dictionary) -> float:
	var n: float = field.most * share(field.what, game.state.hour)
	if game.watch.alarmed_anywhere(): n *= 0.35
	if field.what == "pray" and game.state.fates.get("qiao", "") == "dead": n *= 0.3
	if game.state.fates.get("zhao", "") == "dead": n *= 0.6
	return n * (1.0 - 0.35 * game.world.rain)


## Three people in a hamlet are three people.
func _in_town(field: Dictionary) -> bool:
	var b: Array = game.world.site.inside
	return field.box[0] > b[0] and field.box[2] < b[2] and field.box[1] > b[1]


static func _long(field: Dictionary) -> float:
	return maxf(field.box[2] - field.box[0], field.box[3] - field.box[1])


func set_adaptive(cap: int) -> void:
	_adapt_cap = cap


## What each field gets of the people there are, the nearest served first.
func shares() -> Dictionary:
	var at: Vector3 = game.player.global_position
	var rows: Array = []
	for f: Dictionary in fields:
		var b: Array = f.box
		var dx: float = maxf(maxf(float(b[0]) - at.x, at.x - float(b[2])), 0.0)
		var dz: float = maxf(maxf(float(b[1]) - at.z, at.z - float(b[3])), 0.0)
		rows.append([sqrt(dx * dx + dz * dz), f])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var mobile := Mobile.on()
	var left: int = MOST_PHONE if mobile else MOST
	if mobile and _adapt_cap >= 0: left = mini(left, _adapt_cap)
	var company: Array = COMPANY_PHONE if mobile else COMPANY
	if mobile and _adapt_cap >= 0 and _adapt_cap < 14:
		company = [mini(company[0], maxi(4, _adapt_cap / 2)), mini(company[1], maxi(6, int(_adapt_cap * 0.7)))]
	var out := {}
	var hour: float = game.state.hour
	var alarmed: bool = game.watch.alarmed_anywhere()
	for row: Array in rows:
		var dist: float = row[0]
		var f: Dictionary = row[1]
		var base: float = _by_hour(f)
		var n := 0.0
		for step: Array in NEAR:
			if dist <= float(step[0]):
				n = base * float(step[1])
				break
		if dist <= NEAR[0][0] and _in_town(f) and share(f.what, hour) > 0.3 and not alarmed: n = maxf(n, company[int(_long(f) > LONG)])
		out[f.id] = mini(left, roundi(n))
		left -= int(out[f.id])
	# Whoever is over goes where the hour would have them: from a lookout one
	# sees a long way.
	for row: Array in rows:
		var f: Dictionary = row[1]
		var more: int = clampi(roundi(_by_hour(f)) - int(out[f.id]), 0, left)
		out[f.id] += more
		left -= more
	return out


## Puts everybody straight where they belong, for a new hour.
func fill() -> void:
	game.brawls.reset()
	shut = false
	for p: Node3D in people.duplicate():
		if p.up() and p.mood != p.Mood.CHAT: dismiss(p)
	var each := shares()
	for f: Dictionary in fields:
		_open_sites(f, each[f.id])
		for _j in each[f.id]: _bring(f, true)


func _count(field: Dictionary) -> int:
	var n := 0
	var fid: String = field.id
	for p in people:
		if p.up() and p.field.get("id", "") == fid and (p.mood == p.Mood.OUT or p.mood == p.Mood.BUSY): n += 1
	return n


## As many places to gather as there are people for, those by the player first.
func _open_sites(field: Dictionary, many: int) -> void:
	var open: Array = _open.get(field.id, [])
	var want: int = ceili(many * TOGETHER / 4.4)
	var porters: bool = field.what != "pray" and _in_town(field) and many >= 9
	if porters and _long(field) < LONG: want -= 1
	if porters and not _files.has(field.id): _files[field.id] = _file(field)
	elif not porters and _files.has(field.id):
		var closed_file: Dictionary = _files[field.id]
		_files.erase(field.id)
		for p: Variant in closed_file.who:
			if is_instance_valid(p) and is_same(p.site, closed_file): p.site = {}
	var at: Vector3 = game.player.global_position
	var want_clamped: int = maxi(0, want)
	if open.size() > want_clamped:
		open.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.distance_squared_to(at) < b.at.distance_squared_to(at))
		while open.size() > want_clamped:
			var closed: Dictionary = open.pop_back()
			for p: Variant in closed.get("who", []):
				if is_instance_valid(p) and is_same(p.site, closed): p.site = {}
	if open.size() < want_clamped:
		var spare: Array = []
		for s: Dictionary in _sites[field.id]:
			if not (s in open): spare.append(s)
		var has_teller := false
		for o: Dictionary in open:
			if o.kind == "teller":
				has_teller = true
				break
		while open.size() < want_clamped and not spare.is_empty():
			var best: Dictionary = {}
			var least := 1e9
			for s: Dictionary in spare:
				# Close to him, but not on top of another group.
				var s_at: Vector3 = s.at
				var cost: float = s_at.distance_to(at) * 0.5 + randf() * 22.0
				for o: Dictionary in open:
					var d2: float = o.at.distance_squared_to(s_at)
					if d2 < 81.0: cost += (9.0 - sqrt(d2)) * 6.0
				if s.kind == "teller" and has_teller: cost += 200.0
				if cost < least:
					least = cost
					best = s
			spare.erase(best)
			if least > 200.0: break
			if best.kind == "teller": has_teller = true
			best.who = []
			best.who.resize(best.slots.size())
			open.append(best)
	_open[field.id] = open


## Three men with poles who go up and down a street one behind the other.
func _file(field: Dictionary) -> Dictionary:
	var b: Array = field.box
	var along_x: bool = b[2] - b[0] > b[3] - b[1]
	var me: Vector3 = game.player.global_position
	var ends: Array = []
	for i in 2:
		var u := lerpf(b[0] if along_x else b[1], b[2] if along_x else b[3], 0.08 + 0.84 * i)
		var by: float = me.x if along_x else me.z
		u = clampf(u, by - 28.0, by + 28.0) if game.zones.inside(b, me, 12.0) else u
		var v: float = ((b[1] + b[3]) if along_x else (b[0] + b[2])) * 0.5
		ends.append(on_street(u, v) if along_x else on_street(v, u))
	return {"kind": "file", "ends": ends, "leg": 0, "who": [null, null, null], "rest": 4.0}


## The walkable place at a point of the map, whatever the lie of the land.
func on_street(x: float, z: float) -> Vector3:
	return game.ways.nearest(Vector3(x, -game.over(Vector3(x, 0, z)), z))


## Where the i-th man of a file stands when it has come to its end.
func file_place(file: Dictionary, i: int) -> Vector3:
	var to: Vector3 = file.ends[file.leg]
	var back: Vector3 = (file.ends[1 - file.leg] - to).normalized()
	return game.ways.nearest(to + back * Sites.APART * (i if file.leg == 0 else 2 - i))


func _tick_files(dt: float) -> void:
	for id: String in _files:
		var f: Dictionary = _files[id]
		var who_arr: Array = f.who
		var has_men := false
		var any_walking := false
		for i: int in 3:
			var p: Variant = who_arr[i]
			if is_instance_valid(p) and p.up() and is_same(p.site, f):
				has_men = true
				if p.walking():
					any_walking = true
					break
		if not has_men or any_walking: continue
		f.rest -= dt
		if f.rest > 0.0: continue
		f.rest = randf_range(5.0, 11.0)
		f.leg = 1 - f.leg
		for i: int in 3:
			var p: Variant = who_arr[i]
			if is_instance_valid(p) and p.up() and is_same(p.site, f):
				p.pose("carry_pole")
				p.face(null)
				p.go(file_place(f, i), 1.12)


static func _taken(site: Dictionary, i: int) -> bool:
	var who: Variant = site.who[i]
	return is_instance_valid(who) and who.up() and is_same(who.site, site)


## A place among others for somebody, or {} if all are full: groups that have
## begun are filled up before the next is started.
func place_for(who: Node3D, field: Dictionary) -> bool:
	who.site = {}
	var fid: String = field.get("id", "")
	if _files.has(fid) and who.kind == "farmer":
		var f: Dictionary = _files[fid]
		for i: int in 3:
			if not _taken(f, i): return _give(who, f, i)
	var best := {}
	var score := -1
	for s: Dictionary in _open.get(fid, []):
		var slot_count: int = s.slots.size()
		var n := 0
		for i: int in slot_count:
			if _taken(s, i): n += 1
		var most: int = mini(slot_count, 4 if (s.kind == "stall" or s.kind == "talk") else 5)
		if n >= most: continue
		var good: int = n + 3 if (n == 1 or n == 2) else (2 if n == 0 else 1)
		if good > score:
			score = good
			best = s
	if best.is_empty(): return false
	for i: int in best.slots.size():
		if not _taken(best, i): return _give(who, best, i)
	return false


func _give(who: Node3D, site: Dictionary, i: int) -> bool:
	site.who[i] = who
	who.site = site
	who.slot = i
	return true


## A queue closes up when the first has been served.
func _shuffle_up() -> void:
	for id: String in _open:
		for s: Dictionary in _open[id]:
			if s.kind != "queue": continue
			for i in range(1, s.slots.size()):
				if _taken(s, i) and not _taken(s, i - 1) and s.who[i].mood == s.who[i].Mood.BUSY:
					var p: Node3D = s.who[i]
					s.who[i] = null
					_give(p, s, i - 1)
					p.go(s.slots[i - 1].at, 0.9)
					break


func _bring(field: Dictionary, now: bool) -> Node3D:
	var alive := 0
	for p in people: alive += int(p.up())
	var cap: int = MOST_PHONE if Mobile.on() else MOST
	if alive >= cap: return null
	var kinds: Array = KINDS.get(field.what, KINDS.walk)
	var stall := {}
	if field.what == "market" and randf() < 0.22:
		for s: Dictionary in _stalls:
			if not game.zones.inside(field.box, s.at, 3.0): continue
			var used := false
			for p in people:
				if p.stall == s:
					used = true
					break
			if not used: stall = s
	var from := _home_near(field)
	var kind: String = "merchant" if not stall.is_empty() else kinds[randi() % kinds.size()]
	if _files.has(field.id):
		var f_site: Dictionary = _files[field.id]
		for i: int in 3:
			if not _taken(f_site, i):
				kind = "farmer"
				break
	var who := add(kind, from)
	who.stall = stall
	who.errands = randi_range(2, 6)
	who.begin(field, from, now)
	return who


func add(kind: String, at: Vector3, appearance := -1) -> Node3D:
	var who: Node3D = Townsman.new()
	add_child(who)
	who.setup(game, _next_id, kind, at, _next_id if appearance < 0 else appearance)
	_next_id += 1
	people.append(who)
	return who


func _home_near(field: Dictionary) -> Vector3:
	var middle := Vector3((field.box[0] + field.box[2]) * 0.5, 0, (field.box[1] + field.box[3]) * 0.5)
	var p_pos: Vector3 = game.player.global_position
	var best := _homes[0]
	var score := 1e9
	for h in _homes:
		var d: float = h.distance_to(middle) + randf() * 60.0
		# Nobody appears out of nothing before one's eyes.
		if h.distance_squared_to(p_pos) < 900.0: d += 500.0
		if d < score:
			score = d
			best = h
	return best


## Reserve space for a drinking party within the usual crowd budget.
## Only replace distant extras who are off camera and have no scene to play.
func room_for_party(count: int) -> bool:
	var cap: int = MOST_PHONE if Mobile.on() else MOST
	var need := people.size() + count - cap
	if need <= 0: return true
	var spare: Array[Node3D] = []
	for who in people:
		if not who.up() or who.held_by or who.away < 35.0 or who.has_meta("runs"): continue
		if who.mood > Townsman.Mood.HOME or in_view(who.global_position): continue
		spare.append(who)
		if spare.size() == need:
			for extra in spare: dismiss(extra)
			return true
	return false


func dismiss(who: Node3D) -> void:
	people.erase(who)
	game.ways.forget(who)
	who.queue_free()


func nearest_guard(at: Vector3) -> Node3D:
	var best: Node3D
	var reach2 := 14400.0
	for g: Node3D in game.watch.guards:
		if not g.up() or not g.visible or g.alone or game.over(g.global_position) > 2.5: continue
		var d2: float = g.global_position.distance_squared_to(at)
		if d2 < reach2:
			reach2 = d2
			best = g
	return best


func tick(dt: float) -> void:
	_turn += 1
	# A decision can dismiss a neighbour. Reuse a scratch array to preserve
	# iteration order without a per-frame heap copy.
	_tick_buf.assign(people)
	var mobile := Mobile.on()
	for p: Townsman in _tick_buf:
		if not is_instance_valid(p) or p.is_queued_for_deletion(): continue
		p.stride(dt)
		var every: int
		if mobile:
			every = 24 if p.away < 25.0 else (60 if p.away < 65.0 else 120)
		else:
			every = 18 if p.away < 45.0 else (45 if p.away < 95.0 else 90)
		if (_turn + p.id) % every == 0: p.think(every * dt)
	_tick_buf.clear()
	_clock -= dt
	if _clock <= 0.0:
		_clock = 1.0
		_tick_files(1.0)
		_shuffle_up()
		_even_out()
	_worry -= dt
	if _worry <= 0.0:
		_worry = 0.4
		_notice()


## Fields that are short are filled, two at a time if need be, and fields with
## too many let them go. Out of his sight it takes no time.
func _even_out() -> void:
	if shut: return
	var each := shares()
	_field_counts.clear()
	for p: Townsman in people:
		if p.up() and (p.mood == Townsman.Mood.OUT or p.mood == Townsman.Mood.BUSY):
			var pfid: String = p.field.get("id", "")
			if pfid != "": _field_counts[pfid] = int(_field_counts.get(pfid, 0)) + 1
	var gap := 0
	var where := {}
	for f: Dictionary in fields:
		var fid: String = f.id
		_open_sites(f, each[fid])
		var short: int = int(each[fid]) - int(_field_counts.get(fid, 0))
		if short > gap:
			gap = short
			where = f
		elif short < 0:
			for i in range(people.size() - 1, -1, -1):
				var p: Townsman = people[i]
				if p.up() and p.field.get("id", "") == fid and (p.mood == Townsman.Mood.BUSY or p.mood == Townsman.Mood.OUT):
					if p.away > 60.0 and not in_view(p.global_position):
						dismiss(p)
						short += 1
						if short >= 0: break
					elif short < -1 and p.mood == Townsman.Mood.BUSY and p.site.is_empty():
						p.leave()
						break
	for _k in mini(gap, 1 if Mobile.on() else 3): _bring(where, false)


## Would he see somebody appear there?
func in_view(at: Vector3) -> bool:
	var p: Node3D = game.player
	if p.gone: return false
	var far2: float = at.distance_squared_to(p.global_position)
	var max_r: float = 400.0 if p.scoped else 90.0
	return far2 < max_r * max_r and (far2 < 196.0 or game.clear(p.eye(), at + Vector3(0, 1.3, 0)))


## How this ward stands to him, -3 to 3.
##   3  they send the watch the wrong way    -1  they tell more often
##   2  they warn him, and never tell        -2  they will not talk or stand near
##   1  they look away                       -3  they fetch the watch at sight of him
func standing(at: Vector3) -> int:
	return clampi(game.state.trust.get(game.world.district(at), 0), -3, 3)


## What the player does in plain view, and bodies left lying.
func _notice() -> void:
	var p: Node3D = game.player
	var p_pos: Vector3 = p.global_position
	var here: int = standing(p_pos)
	var bodies_rows: Array = game.bodies.rows
	if (p.gone or p.hidden) and here < 3 and bodies_rows.is_empty(): return
	if not p.gone and not p.hidden:
		var far: float = 16.0 if p.carrying or p.taking else minf(16.0, game.disguise.shown())
		var seen_one := false
		var p_chest: Vector3 = p.chest()
		for who: Node3D in game.around(p_pos, 16.0):
			if not who.up() or not who.is_in_group("townsfolk") or who.held_by or who.is_in_group("brawlers"): continue
			if who.away >= far and not (here == -3 and who.away < 6.0 or here >= 2 and who.away < 8.0 and not seen_one): continue
			if who.forward().dot(p_pos - who.global_position) <= 0.0 or not game.clear(who.eye(), p_chest): continue
			if who.away < far:
				if here >= 1 and randf() < here * 0.5:
					_look_away(who)
					continue
				who.fright(p_pos, true)
				game.cues.play("scream", who.eye())
				game.watch.noise(who.global_position, 22.0, "scream")
			elif here == -3 and who.away < 6.0 and not game.disguise.blended and _warned < game.state.elapsed - 60.0 and nearest_guard(who.global_position):
				_warned = game.state.elapsed
				game.watch.call_out(who, "accuse")
				who.tell(p_pos)
			elif here >= 2 and who.away < 8.0 and not seen_one:
				seen_one = true
				_speak_up(who)
	if here >= 3: _mislead()
	for r: Dictionary in game.bodies.rows:
		if r.hidden or r.found or game.bodies.unreported(r): continue
		var at: Vector3 = r.who.global_position
		var body_mid: Vector3 = at + Vector3(0, 0.4, 0)
		# A dark corner keeps it longer than a lit street.
		for who: Node3D in game.around(at, lerpf(3.0, 9.0, clampf(game.light_at(body_mid) * 1.6, 0.0, 1.0))):
			if who.up() and who.is_in_group("townsfolk") and game.clear(who.eye(), body_mid):
				game.bodies.find(r)
				game.cues.play("scream", who.eye())
				game.watch.noise(at, 32.0, "scream")
				fright(at, 16.0, false)
				break


func _look_away(who: Node3D) -> void:
	if who.mood == who.Mood.CHAT: return
	who.halt()
	who.face(who.global_position * 2.0 - game.player.global_position)
	who._rest = maxf(who._rest, 6.0)
	if randf() < 0.3: game.watch.call_out(who, "look_away")


## A neighbour says that the watch is near, once in a while.
func _speak_up(who: Node3D) -> void:
	if _warned > game.state.elapsed - 40.0: return
	for g: Node3D in game.watch.guards:
		if g.up() and g.visible and g.away > 7.0 and g.away < 32.0 and g.mind != g.Mind.HUNT and (g.active() or game.disguise.offence > 0.2 and g.velocity.dot(game.player.global_position - g.global_position) > 0.0):
			_warned = game.state.elapsed
			game.watch.call_out(who, "warn")
			return


## Men who are looking for him are shown where he did not go.
func _mislead() -> void:
	for g: Node3D in game.watch.guards:
		if g.mind != g.Mind.SEARCH or not g.up() or g.away > 60.0 or g.away < 6.0 or g.has_meta("misled") and g.get_meta("misled") > game.state.elapsed: continue
		for who: Node3D in game.around(g.global_position, 5.0):
			if not who.up() or not who.is_in_group("townsfolk") or who.held_by or who.is_in_group("brawlers"): continue
			g.set_meta("misled", game.state.elapsed + 60.0)
			who.act("point")
			game.watch.call_out(who, "wrong_way")
			var off: Vector3 = (g.global_position - game.player.global_position).normalized() * 45.0
			g.search_at(game.ways.nearest(g.global_position + off), 30.0)
			break


func fright(at: Vector3, reach: float, saw: bool) -> void:
	for who: Node3D in game.around(at, reach):
		if who.is_in_group("townsfolk") and not who.held_by: who.fright(at, saw and game.clear(who.eye(), game.player.chest()))


## Everybody under the bullet's way hears it. Few know where from.
func shot(from: Vector3, to: Vector3) -> void:
	for who in people:
		if not who.up(): continue
		var pos: Vector3 = who.global_position
		var off2: float = Geometry3D.get_closest_point_to_segment(pos, from, to).distance_squared_to(pos)
		var from2: float = pos.distance_squared_to(from)
		if off2 < 2025.0 or from2 < 3025.0:
			who.fright(to, from2 < 196.0 and game.clear(who.eye(), from))
