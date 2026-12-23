extends RefCounted
## What is wrong with the player, as anybody looking would see it. 0 nothing,
## 1 enough to draw a sword. Weighed a few times a second for all watchers.

## Seconds a described face stays in the watch's mind.
const REMEMBERED := 420.0

var offence := 0.0
## The heaviest reason, in words for the screen.
var why := ""
var zone := {"rank": 0, "tag": "street", "box": []}
var blended := false
var curfew := false
## Clothes the watch is looking for, and until when.
var described := {}


func weigh(game: Node3D) -> void:
	var p: Node3D = game.player
	var state: RefCounted = game.state
	var at: Vector3 = p.global_position
	zone = game.zones.at(at, state.hour)
	curfew = game.curfew()
	var outfit: Dictionary = game.story.goods.clothes[state.worn]
	var passes := allowed(outfit, zone, game.story)
	var worst := 0.0
	var all := 1.0
	why = ""
	var reasons: Array = []
	if p.armed: reasons.append([1.0, "Rifle in hand"])
	if p.carrying: reasons.append([1.0, "Carrying a body"])
	if p.taking: reasons.append([1.0, "Seen with your hands on someone"])
	if zone.rank > 0 and not passes: reasons.append([[0.0, 0.45, 0.72, 1.0][zone.rank], game.zones.NAMES[zone.rank]])
	elif zone.rank == 0 and curfew and not state.know("lantern_pass") and state.worn != "watchman" and not game.at_home(): reasons.append([0.6, "Out after the drum"])
	if at.y > 2.4 and zone.tag != "wall" and not p.on_lookout(): reasons.append([0.5, "On a roof"])
	if state.worn == "field": reasons.append([0.34, "Strange clothes"])
	if p.crouched and not p.hidden: reasons.append([0.24, "Creeping"])
	if p.running: reasons.append([0.3 if zone.rank or curfew else 0.14, "Running"])
	if described.get(state.worn, 0.0) > state.elapsed: reasons.append([0.55, "They know these clothes"])
	for r: Array in reasons:
		all *= 1.0 - r[0]
		if r[0] > worst:
			worst = r[0]
			why = r[1]
	offence = 1.0 - all
	blended = _blends(game, p, passes)
	if blended and worst < 0.9: offence *= 0.12
	if p.hidden: offence = maxf(offence, 0.5)


## May these clothes be here at this hour?
static func allowed(outfit: Dictionary, where: Dictionary, story: RefCounted) -> bool:
	if where.rank == 0: return true
	for row: Dictionary in outfit.goes:
		if row.tag == where.tag and story.holds(row.get("when", [])): return true
	return false


func _blends(game: Node3D, p: Node3D, passes: bool) -> bool:
	if p.armed or p.carrying or p.running or p.crouched or p.taking or game.state.worn == "field": return false
	if zone.rank > 0 and not passes: return false
	if p.doing in ["sit", "pray", "sweep"]: return true
	var near := 0
	for who: Node3D in game.around(p.global_position, 4.5):
		if who.up() and who.is_in_group("townsfolk"): near += 1
	return near >= 3


func describe(clothes: String, now: float) -> void:
	if clothes != "field": described[clothes] = now + REMEMBERED
