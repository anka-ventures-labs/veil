extends RefCounted
## What is wrong with the player, as anybody looking would see it. 0 nothing,
## 1 enough to draw a sword. Weighed a few times a second for all watchers.

## Seconds a described face stays in the watch's mind.
const REMEMBERED := 240.0
## Shorter recognition & wanted windows early on, before the player has a guard
## uniform or spare disguises to change into.
const REMEMBERED_EARLY := 75.0
const WANTED_EARLY := 45.0
const WANTED_LATE := 110.0
const GOES_UNDER := 0.6
const CLOSE := 4.5
const EDGE := 7.0

var offence := 0.0
## The heaviest reason, in words for the screen.
var why := ""
## All of them, the worst first: [weight, words, what helps]. The last may name
## a key as {action}.
var reasons: Array = []
var zone := {"rank": 0, "tag": "street", "box": []}
## How well he goes under among the people about him, 0 to 1. From GOES_UNDER
## on he is one of them.
var degree := 0.0
var blended := false
## The pace of those he walks along with, or 0.
var company := 0.0
var curfew := false
## Clothes the watch is looking for, and until when.
var described := {}
## What he wore when they last went for him, and until when (if out of sight).
var wanted_in := ""
var wanted_until := 0.0

## Metres from which the weapon in his hands is seen for what it is. 0: none,
## INF: as far as anybody sees.
var _shown := 0.0
var _unarmed := 0.0


func weigh(game: Node3D) -> void:
	var p: Node3D = game.player
	var state: RefCounted = game.state
	var at: Vector3 = p.global_position
	zone = game.zones.at(at, state.hour)
	curfew = game.curfew()
	var outfit: Dictionary = game.story.goods.clothes[state.worn]
	var passes := allowed(outfit, zone, game.story)
	# Those who keep this ground may have become his friends.
	var friends: Array = game.world.site.friends.get(zone.tag, [])
	if friends.is_empty(): friends = game.world.site.friends.get(game.world.district(at), [])
	if not friends.is_empty() and game.story.holds(friends): passes = true
	var worst := 0.0
	var all := 1.0
	why = ""
	reasons = []
	_shown = 0.0
	# A knife in the open hand is seen from a few steps off.
	if p.wields != "" and not (p.wields == "spear" and state.worn == "watchman"): _shown = maxf(_shown, 9.0 if p.knife else 16.0)
	if p.armed: _shown = game.rifle.shows() if game.rifle.has_method("shows") else INF
	if p.carrying: reasons.append([1.0, "Carrying a body", "{use} to put it down"])
	# After a thief he may run and lay hands on somebody: everybody sees why.
	var chases: bool = game.encounters.now.get("id", "") == "thief"
	if p.taking and not chases: reasons.append([1.0, "Hands on somebody", ""])
	if zone.rank > 0 and not passes: reasons.append([[0.0, 0.45, 0.72, 1.0][zone.rank], game.zones.NAMES[zone.rank], _way_in(game)])
	elif zone.rank == 0 and curfew and not state.know("lantern_pass") and state.worn != "watchman" and not game.at_home(): reasons.append([0.6, "Out after curfew", "wear a guard's uniform" if "watchman" in state.clothes else "until 5:00"])
	if p.doing in ["ladder", "mantle"] and zone.tag != "country" and not game.zones.over_roofs(at) and state.worn != "watchman": reasons.append([0.5, "Climbing", ""])
	# A terrace or a gallery that stairs lead up to is no roof.
	elif game.over(at) > 2.4 and zone.tag != "wall" and not p.on_lookout() and not game.zones.over_roofs(at) and not game.watch.climbs.way_to(at).is_empty(): reasons.append([0.5, "On a roof", "get down"])
	if state.worn == "field": reasons.append([0.34, "Army uniform", "{dress} to change clothes"])
	if p.crouched and not p.hidden: reasons.append([0.24, "Crouching", "{crouch} to stand up"])
	if p.running and not chases: reasons.append([0.3 if zone.rank or curfew else 0.14, "Running", "walk"])
	reasons.append_array(game.riding.reasons())
	var can_swap := has_spare_disguise(state)
	if described.get(state.worn, 0.0) > state.elapsed:
		reasons.append([0.55, "Coat recognised", "Hide, then {dress} to change" if can_swap else "Stay out of sight until it passes"])
	# While they are after him everybody has been told what he looks like now,
	# whatever it is that he wears. Left to Act II onward (never in Act I);
	# other clothes, an end of the hunt, or staying out of sight undo it.
	if int(state.missions.get("act", 0)) == 1:
		if wanted_in != "": clear_wanted()
	elif wanted_in == state.worn:
		var hot: Dictionary = game.watch.heat()
		if hot.level >= 2:
			var secs: float = WANTED_EARLY if early_wanted(state) else WANTED_LATE
			if hot.seen or game.watch.eyes.guards > 0:
				wanted_until = maxf(wanted_until, state.elapsed + secs)
			elif wanted_until <= 0.0:
				wanted_until = state.elapsed + secs
			if wanted_until > state.elapsed:
				reasons.append([0.92, "Wanted: they know you", "hide, or {dress} to change" if can_swap else "stay out of sight until they lose you"])
			else:
				clear_wanted()
		else:
			clear_wanted()
	elif wanted_in != "" and game.watch.heat().level < 2:
		clear_wanted()
	for r: Array in reasons:
		all *= 1.0 - r[0]
		if r[0] > worst:
			worst = r[0]
			why = r[1]
	offence = 1.0 - all
	degree = _blends(game, p, passes)
	blended = degree >= GOES_UNDER
	if worst < 0.9: offence *= lerpf(1.0, 0.12, clampf(degree * 1.25, 0.0, 1.0))
	if p.hidden: offence = maxf(offence, 0.5)
	_unarmed = offence
	# With a weapon it is the same for whoever is near enough to make it out.
	if _shown > 0.0: reasons.append([1.0, {"knife": "Knife", "sword": "Sword", "spear": "Spear", "crossbow": "Crossbow"}.get(p.wields, "Gun") + (" in hand" if _shown == INF else " in hand, within %d m" % roundi(_shown)), "{slot1} to put away"])
	if reasons.size() > 1: reasons.sort_custom(_cmp_reason)
	# A weapon only counts with those near enough to see it.
	if _shown > 0.0:
		var seen_weapon := _shown == INF
		if not seen_weapon:
			var shown_sq := _shown * _shown
			for g: Node3D in game.watch.guards:
				if g.visible and g.up() and g.global_position.distance_squared_to(at) <= shown_sq:
					seen_weapon = true
					break
		if seen_weapon:
			offence = 1.0
			why = "Weapon in hand" if game.rifle.has_method("shows") else "Rifle in hand"


static func _cmp_reason(a: Array, b: Array) -> bool:
	return a[0] > b[0]


## The same as one of them sees it who is so far away.
func offence_at(metres: float) -> float:
	return 1.0 if metres < _shown else _unarmed


## What a guard does who sees him now, as guard.gd has it: 0 nothing, 1 looks
## twice, 2 stops and questions him, 3 goes for him.
func verdict() -> int:
	return step(1.0 if _shown > 0.0 else _unarmed)


static func step(much: float) -> int:
	return 0 if much < 0.08 else (1 if much < 0.2 else (2 if much < 0.68 else 3))


## Which of his clothes would be let in here.
func _way_in(game: Node3D) -> String:
	for id: String in game.state.clothes:
		if allowed(game.story.goods.clothes[id], zone, game.story): return "wear: " + game.story.goods.clothes[id].name.to_lower()
	return "leave, or change clothes"


func shown() -> float:
	return _shown


## May these clothes be here at this hour?
static func allowed(outfit: Dictionary, where: Dictionary, story: RefCounted) -> bool:
	if where.rank == 0: return true
	for row: Dictionary in outfit.goes:
		if row.tag == where.tag and story.holds(row.get("when", [])): return true
	return false


## Three neighbours close by hide a man. So do two and some at the edge, or two
## who walk the same way. He who stands off from a crowd is half hidden.
func _blends(game: Node3D, p: Node3D, passes: bool) -> float:
	company = 0.0
	if _shown > 10.0 or p.carrying or p.running or p.crouched or p.taking or game.state.worn == "field": return 0.0
	if zone.rank > 0 and not passes: return 0.0
	if p.doing == "sit" or p.doing == "pray" or p.doing == "sweep": return 1.0
	var close := 0.0
	var edge := 0.0
	var along := 0
	var p_pos: Vector3 = p.global_position
	var going := Vector3(p.velocity.x, 0.0, p.velocity.z)
	var going_len_sq := going.length_squared()
	var going_moving := going_len_sq > 0.25
	var going_dir := going / sqrt(going_len_sq) if going_moving else Vector3.ZERO
	const CLOSE_SQ := CLOSE * CLOSE
	for who: Node3D in game.around(p_pos, EDGE):
		if not who.up() or not who.is_in_group("townsfolk") or who.held_by: continue
		var d2: float = who.global_position.distance_squared_to(p_pos)
		var much := 1.0
		if going_moving:
			var stride: Vector3 = who.walking_velocity()
			var s_len_sq := stride.length_squared()
			if s_len_sq > 0.25:
				var s_len := sqrt(s_len_sq)
				if going_dir.dot(stride / s_len) > 0.75:
					much = 1.4
					if d2 < 10.24:
						along += 1
						company += s_len
		if d2 <= CLOSE_SQ: close += much
		else: edge += 0.6 * much
	if along > 0: company /= along
	var all := close + minf(edge, 1.8)
	# Where they cannot bear him they do not stand close.
	if game.crowd.standing(p_pos) <= -2: all *= 0.6
	return clampf((all - 0.75) / 2.25, 0.0, 1.0)


func has_spare_disguise(state: RefCounted) -> bool:
	for id: String in state.clothes:
		if id != state.worn and id != "field": return true
	return false


func early_wanted(state: RefCounted) -> bool:
	return int(state.missions.get("act", 0)) < 2 or "watchman" not in state.clothes or not has_spare_disguise(state)


func remember_secs(state: RefCounted) -> float:
	return REMEMBERED_EARLY if early_wanted(state) else REMEMBERED


func mark_wanted(clothes: String, state: RefCounted) -> void:
	# Leave "Wanted: they know you" to Act II onward (not Act I).
	if int(state.missions.get("act", 0)) == 1: return
	wanted_in = clothes
	var secs: float = WANTED_EARLY if early_wanted(state) else WANTED_LATE
	wanted_until = maxf(wanted_until, state.elapsed + secs)


func clear_wanted() -> void:
	wanted_in = ""
	wanted_until = 0.0


func describe(clothes: String, now: float, seconds := REMEMBERED) -> void:
	# One guard's coat is like another.
	if clothes not in ["field", "watchman"]: described[clothes] = maxf(described.get(clothes, 0.0), now + seconds)
