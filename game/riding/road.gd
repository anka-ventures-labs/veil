extends RefCounted
## Who else is on horseback: people on the country road, and two of the watch
## when he rides away from those on foot.

const Steed := preload("res://game/riding/steed.gd")
## Metres of road on which so many riders are about, by day.
const TRAFFIC := 3

var game: Node3D
var riding: Node3D
## The road, point by point.
var way := PackedVector3Array()
var hunted := 0.0
var _posse_at := -999.0


func traffic(me: Vector3) -> void:
	if way.size() < 4 or game.crowd.shut or game.player.gone: return
	var at := 0
	for i in range(0, way.size(), 4): if way[i].distance_to(me) < way[at].distance_to(me): at = i
	if way[at].distance_to(me) > 170.0: return
	var hour: float = game.state.hour
	var want := TRAFFIC if game.state.between(hour, 6.0, 18.5) else (1 if game.state.between(hour, 5.0, 21.0) else 0)
	var have: int = riding.folk.filter(func(f: Variant) -> bool: return is_instance_valid(f) and not f.is_queued_for_deletion() and f.job == "rider" and f.up()).size()
	if have >= want: return
	# From round a bend, some way ahead or behind.
	var step: int = riding._rng.randi_range(45, 85) * (1 if riding._rng.randf() < 0.65 else -1)
	var from: int = at + step
	if from < 1 or from > way.size() - 2: from = at - step
	if from < 1 or from > way.size() - 2: return
	var from_: Vector3 = game.ways.nearest(way[from])
	if game.crowd.in_view(from_) and from_.distance_to(me) < 110.0: return
	var row: Dictionary = riding._one([{"kind": "courier", "role": "servant", "name": "a courier", "pace": 3.0}, {"kind": "pony", "role": "farmer", "name": "a farmer", "pace": 1.9}, {"kind": "mule", "role": "merchant", "name": "a merchant", "pace": 1.9},
		{"kind": "pony", "role": "townsman", "name": "a traveller", "pace": 2.6}])
	# Past him, whichever way that is.
	make_rider(row, from_, game.ways.nearest(way[2] if from > at else way[way.size() - 3]))


## Somebody in a saddle on his way from one place to another.
func make_rider(row: Dictionary, here_: Vector3, to: Vector3) -> Node3D:
	var who: Node3D = riding._person(row.role, riding._rng.randi() % 900, here_)
	who.take_up("rider", row.name, here_, atan2(-(to - here_).x, -(to - here_).z))
	who.to = to
	who.home = to
	who.quick = row.pace
	var s: Node3D = riding.add(row.kind, riding._rng.randi() % 900)
	s.owner_of = row.name
	s.title = Steed.KINDS[row.kind].name
	riding.seat(who, s)
	who.go(who.to, row.pace)
	return who


## At the end of his way, out of sight.
func rode_off(who: Node3D) -> void:
	if game.crowd.in_view(who.global_position) and who.away < 80.0:
		who.to = game.ways.nearest(way[2] if way[2].distance_to(who.global_position) > 60.0 else way[way.size() - 3])
		return
	var s: Node3D = who.steed
	riding.folk.erase(who)
	game.ways.forget(who)
	who.queue_free()
	if is_instance_valid(s):
		s.rider = null
		riding.remove(s)


## Two of the watch on horses, when he rides away from those on foot. They are
## faster than a tired horse and slower than a good one.
func posse(me: Vector3) -> void:
	if not riding.mounted() or not game.watch.wanted() or game.watch.heat().level < 2:
		hunted = maxf(0.0, hunted - 0.5)
		return
	hunted += 1.0
	if hunted < 9.0 or game.state.elapsed - _posse_at < 120.0: return
	if game.watch.guards.any(func(g: Node3D) -> bool: return g.up() and g.steed != null): return
	# In behind him, where he cannot see them come.
	for i in 14:
		var a: float = riding.on.yaw + PI + riding._rng.randf_range(-1.2, 1.2)
		var at: Vector3 = game.ways.nearest(me + Vector3(-sin(a), 0, -cos(a)) * riding._rng.randf_range(55.0, 80.0))
		if game.crowd.in_view(at) or at.distance_to(me) < 45.0 or absf(at.y - me.y) > 25.0 or game.over(at) > 1.5: continue
		var path: PackedVector3Array = game.ways.find(at, me)
		if path.size() < 2 or path[-1].distance_to(me) > 6.0: continue
		_posse_at = game.state.elapsed
		for k in 2:
			var g: Node3D = game.watch._enlist({"kind": "reserve"}, game.ways.nearest(at + Vector3(1.6 * k, 0, 0.6)), false, false)
			g.title = "Mounted guard"
			g.person.hold("sword")
			var s: Node3D = riding.add("war" if k == 0 else "courier", 400 + riding._rng.randi() % 90)
			s.owner_of = "the watch"
			s.title = Steed.KINDS[s.kind].name
			riding.seat(g, s)
			g._know(me)
			g.meter = 1.0
			g.mind = g.Mind.HUNT
			g.go(me, 5.0, true)
		game.note("Mounted guards are coming after you.")
		return
