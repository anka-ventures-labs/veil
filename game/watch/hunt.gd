extends RefCounted
## What the watch makes of a shot. Those who heard it know roughly the line it
## came along. They go back along that in twos and threes, a stretch at a time,
## and remember places that were shot from before.

const FAR := 450.0
const STRETCH := 35.0
const MOST := 12
const SAME := 22.0
## A second round from there this soon belongs to the first.
const AT_ONCE := 90.0

var game: Node3D
## {to, back, shots, origin, left, wait, heard, sectors: [{at, high, by}]}
var line := {}
## {men, sector, at, side, going, look}
var parties: Array[Dictionary] = []
## Places somebody has shot from: {at, count, when}.
var minded: Array[Dictionary] = []

var _clock := 0.0


func _init(of: Node3D) -> void:
	game = of


# ------------------------------------------------------------------- a shot

## `near` is where men close to the rifle believe it stood, or null.
func shot(from: Vector3, to: Vector3, heard: Array, near: Variant) -> void:
	if heard.is_empty(): return
	_mind(from)
	var shots := 1
	if not line.is_empty() and line.origin.distance_to(from) < SAME: shots = line.shots + 1
	var back := from - to
	back.y = 0.0
	if back.length() < 1.0: return
	# Every round from the same place makes them surer of the line.
	var off := deg_to_rad(randf_range(5.0, 14.0)) / shots * (1.0 if randf() < 0.5 else -1.0)
	back = back.normalized().rotated(Vector3.UP, off)
	for g: Node3D in heard:
		if not line.is_empty() and not g in line.heard: line.heard.append(g)
	var all: Array = heard if line.is_empty() else line.heard
	line = {"to": to, "back": back, "shots": shots, "origin": from, "left": 420.0 * game.level().patience, "wait": 1.6, "heard": all, "sectors": []}
	if near != null: line.sectors.append(_sector(near))
	var begin := on_ground(to)
	for k in range(1, int(FAR / STRETCH) + 1): line.sectors.append(_sector(on_ground(begin + back * STRETCH * k)))
	if near != null:
		# The end that was heard comes first, then outwards from it.
		var rest: Array = line.sectors.slice(1)
		rest.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.distance_to(near) < b.at.distance_to(near))
		line.sectors = [line.sectors[0]] + rest


## Straight down, or up, to the land there.
func on_ground(p: Vector3) -> Vector3:
	return p - Vector3(0, game.over(p), 0)


func _sector(at: Vector3) -> Dictionary:
	return {"at": at, "high": _perch_near(at, 20.0), "by": null, "done": false}


## A platform or a remembered perch close to a point, or null.
func _perch_near(at: Vector3, reach: float) -> Variant:
	var best: Variant = null
	var list: Array = minded.filter(func(m: Dictionary) -> bool: return game.over(m.at) > 2.2).map(func(m: Dictionary) -> Vector3: return m.at)
	for l: Dictionary in game.marks.of("ladder"): list.append(game.watch.Climbs.top(l))
	for p: Vector3 in list:
		var d := Vector2(p.x - at.x, p.z - at.z).length()
		if d < reach:
			reach = d
			best = p
	return best


## A noise from above, near a platform, came from the platform.
func likely(at: Vector3) -> Vector3:
	if game.over(at) < 4.0: return at
	var perch: Variant = _perch_near(at, 14.0)
	return perch if perch != null and absf(perch.y - at.y) < 4.0 else at


# ---------------------------------------------------------------- the search

func tick(dt: float) -> void:
	if line.is_empty(): return
	line.left -= dt
	if line.wait > 0.0:
		line.wait -= dt
		if line.wait <= 0.0: _form()
		return
	_clock -= dt
	if _clock > 0.0: return
	_clock = 0.5
	for i in range(parties.size() - 1, -1, -1):
		if i < parties.size(): _lead(parties[i])
	if parties.is_empty() or line.left <= 0.0: call_off()


func call_off() -> void:
	for p in parties:
		for g: Variant in p.men:
			if is_instance_valid(g) and g.up() and is_same(g.party, p):
				g.party = {}
				if g.mind == g.Mind.SEARCH: g.turn_to(g.Mind.RETURN)
	parties.clear()
	line = {}


func _fit(g: Variant) -> bool:
	return is_instance_valid(g) and g.up() and g.visible and not g.runner and g.mind != g.Mind.HUNT and g.mind != g.Mind.CHALLENGE and g.duty.kind != "escort" and not g.has_meta("stage") and g.party.is_empty() and game.watch.climbs.way_to(g.global_position).is_empty()


## The nearest of those who heard it, by twos and threes. The others look about
## them where they stand and go back to their places.
func _form() -> void:
	var free: Array = line.heard.filter(_fit)
	var first: Vector3 = line.sectors[0].at
	free.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(first) < b.global_position.distance_to(first))
	var many: int = MOST - parties.reduce(func(n: int, p: Dictionary) -> int: return n + p.men.size(), 0)
	while free.size() >= 1 and many > 0:
		# Nobody goes alone if it can be helped.
		var want := 2 if free.size() in [2, 4] else 3
		var men: Array = [free.pop_front()]
		while men.size() < mini(want, many) and not free.is_empty():
			var next: Node3D = free.reduce(func(a: Node3D, b: Node3D) -> Node3D: return a if a.global_position.distance_to(men[0].global_position) < b.global_position.distance_to(men[0].global_position) else b)
			if next.global_position.distance_to(men[0].global_position) > 60.0: break
			free.erase(next)
			men.append(next)
		many -= men.size()
		var p := {"men": men, "sector": {}, "at": Vector3.ZERO, "side": Vector3.ZERO, "going": true, "look": 0.0, "lost": 0.0}
		parties.append(p)
		for g: Node3D in men:
			g.search_at(g.known, 60.0)
			g.party = p
		_next(p)
	for g: Node3D in free:
		if g.mind == g.Mind.SEARCH: g._left = minf(g._left, 14.0)


func _next(p: Dictionary) -> void:
	for s: Dictionary in line.sectors:
		if s.done or s.by != null: continue
		var on: Vector3 = game.ways.nearest(s.high if s.high != null else s.at)
		# Where nobody can walk they look out from the edge, once.
		if Vector2(on.x - s.at.x, on.z - s.at.z).length() > 30.0 and s.high == null:
			s.done = true
			if line.get("edge", false): continue
			line.edge = true
		s.by = p
		p.sector = s
		p.at = on
		p.going = true
		p.lost = 0.0
		p.side = Vector3(-line.back.z, 0, line.back.x) * 4.5
		for g: Node3D in p.men:
			g._know(on)
			g.keep_line()
		return
	parties.erase(p)
	for g: Node3D in p.men:
		g.party = {}
		if g.mind == g.Mind.SEARCH: g.turn_to(g.Mind.RETURN)


func _lead(p: Dictionary) -> void:
	var men: Array = p.men
	for i in range(men.size() - 1, -1, -1):
		var g: Variant = men[i]
		if not is_instance_valid(g) or not g.up() or g.mind != g.Mind.SEARCH or not is_same(g.party, p):
			men.remove_at(i)
	if men.is_empty():
		if p.sector and not p.sector.done: p.sector.by = null
		parties.erase(p)
		return
	if p.going:
		p.lost += 0.5
		var there := false
		var pat: Vector3 = p.at
		for g: Node3D in men:
			if g.global_position.distance_squared_to(pat) < 49.0:
				there = true
				break
		if there or p.lost > 220.0:
			p.going = false
			p.look = 24.0 if p.sector.high != null else 10.0
	else:
		p.look -= 0.5
		if p.look <= 0.0:
			p.sector.done = true
			p.sector.by = null
			_next(p)


# --------------------------------------------------------- places remembered

func _mind(at: Vector3) -> void:
	for m in minded:
		if m.at.distance_to(at) > SAME: continue
		if game.state.elapsed - m.when > AT_ONCE: m.count += 1.0
		m.when = game.state.elapsed
		return
	minded.append({"at": at, "count": 1.0, "when": game.state.elapsed})


## Half a use is forgotten each day.
func fade(hours: float) -> void:
	for m in minded: m.count -= hours / 48.0
	minded = minded.filter(func(m: Dictionary) -> bool: return m.count > 0.0)


## Places that want a man standing by them.
func to_be_watched() -> Array:
	return minded.filter(func(m: Dictionary) -> bool: return m.count > 1.5).map(func(m: Dictionary) -> Vector3: return m.at)


func suspicion_of(at: Vector3) -> float:
	var much := 0.0
	for m in minded:
		if m.at.distance_to(at) < SAME: much = maxf(much, clampf(m.count * 0.4, 0.0, 1.0))
	for p in parties:
		if p.at.distance_to(at) < 30.0: much = minf(1.0, much + 0.3)
	return much


func pack() -> Dictionary:
	return {"minded": minded.duplicate(true)}


func unpack(data: Dictionary) -> void:
	minded.assign(data.get("minded", []).duplicate(true))
