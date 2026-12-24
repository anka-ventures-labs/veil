extends RefCounted
## One campaign: everything that is true about the player and the city apart
## from where people stand. All of it goes into a save.

const VERSION := 1
const WARDS := ["Silk Market", "Old Quarter", "South Ward", "Bell Temple", "West Gardens", "Grand Canal", "East Exchange", "The Yamen",
	"Archive Ward", "Red Barracks", "Jade Palace"]
const KEPT := ["day", "hour", "elapsed", "health", "bag", "clothes", "worn", "facts", "fates", "trust", "papers", "heard", "base", "tier",
	"emptied", "tracked", "tally", "loaded", "sidearm", "weapon", "difficulty", "found"]

var day := 1
var hour := 16.5
## Seconds played.
var elapsed := 0.0
var health := 100.0
var bag := {"coin": 8, "timber": 2, "salvage": 2, "rounds": 6, "stone": 3, "cracker": 1, "thunder": 1, "medicine": 1, "pistol": 0}
## Rounds in the rifle.
var loaded := 5
## And in the pistol. Neither gun is there before its fact, `has.rifle` or `has.pistol`.
var sidearm := 15
## The gun last in the hands.
var weapon := "rifle"
var clothes: Array = ["field"]
var worn := "field"
## What has been learnt or done, by name.
var facts := {}
## How an office fell vacant: dead, exposed, persuaded, ransomed or warned.
var fates := {}
## -3 to 3 in each ward.
var trust := {}
var papers: Array = []
var heard: Array = []
## Places marked on the map by having been near them.
var found := {}
## Which hideout, and how far it is built.
var base := -1
var tier := 0
## Chest number to the second at which it is full again.
var emptied := {}
var tracked := ""
var tally := {"killed": 0, "guards": 0, "knocked": 0, "shots": 0, "raised": 0, "taken": 0, "helped": 0, "nights": 0}
var difficulty := "marksman"


func _init() -> void:
	for ward in WARDS: trust[ward] = 0


func has(item: String, count := 1) -> bool:
	return bag.get(item, 0) >= count


func give(item: String, count := 1) -> void:
	bag[item] = maxi(0, bag.get(item, 0) + count)


func know(fact: String) -> bool:
	return bool(facts.get(fact, false))


func office_held(noble: String) -> bool:
	return not fates.has(noble)


func shift_trust(ward: String, by: int) -> void:
	if trust.has(ward): trust[ward] = clampi(trust[ward] + by, -3, 3)


## Hours from now until the clock next reads `h`.
func until(h: float) -> float:
	return fposmod(h - hour, 24.0)


static func between(h: float, from: float, to: float) -> bool:
	return fposmod(h - from, 24.0) < fposmod(to - from, 24.0) or fposmod(to - from, 24.0) == 0.0


func pass_time(hours: float) -> void:
	hour += hours
	while hour >= 24.0:
		hour -= 24.0
		day += 1


func pack() -> Dictionary:
	var out := {"version": VERSION}
	for key: String in KEPT: out[key] = get(key)
	return out.duplicate(true)


func unpack(data: Dictionary) -> void:
	for key: String in KEPT:
		if data.has(key): set(key, data[key].duplicate(true) if data[key] is Array or data[key] is Dictionary else data[key])
	# In campaigns from before there were two guns he always had the rifle.
	if not data.has("sidearm"): facts["has.rifle"] = true
