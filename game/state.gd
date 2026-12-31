extends RefCounted
## One campaign: everything that is true about the player and the city apart
## from where people stand. All of it goes into a save.

const Places := preload("res://places/places.gd")
const VERSION := 16
## Health of a man in one piece. More than anybody else here has.
const FULL := 150.0
## And what is a whole man for him who has trained for it.
func full() -> float:
	return FULL + 15.0 * int(training.get("body", 0))


const WARDS := ["Silk Market", "Old Quarter", "South Ward", "Bell Temple", "West Gardens", "Grand Canal", "East Exchange", "The Yamen",
	"Archive Ward", "Red Barracks", "Jade Palace", "Stone Ford"]
const KEPT := ["day", "hour", "elapsed", "health", "energy", "bag", "clothes", "worn", "facts", "fates", "trust", "papers", "heard", "base", "tier",
	"emptied", "tracked", "tally", "loaded", "sidearm", "weapon", "difficulty", "found", "missions", "bonds", "legend", "later", "met_with", "evidence", "armor", "wound", "stashes", "su_stash", "regards", "training", "place", "reached", "elsewhere", "introduced"]
## What belongs to one place: it stays there when he goes to another, and is
## there when he comes back. In `elsewhere`, by place, with whatever else
## main.gd wants kept of it.
const LOCAL := ["base", "tier", "emptied", "stashes", "evidence", "found", "later", "tracked"]

var day := 1
var hour := 6.4
## Seconds played.
var elapsed := 0.0
var health := FULL
## Waking energy, 0 to 100. Drains through the day; restored by sleep or tea.
var energy := 100.0
## What is left in the plates of the vest, 0 to 100.
var armor := 0.0
## The crossbow is wound and has a bolt in it.
var wound := false
## What lies in his safehouses: number of the chest -> {item: count}.
var stashes := {}
## What lies in Su Yin's upstairs closet safehouse at the teahouse.
var su_stash := {}
var bag := {"coin": 0, "timber": 0, "salvage": 0, "rounds": 0, "stone": 0, "cracker": 0, "thunder": 0, "medicine": 0, "pistol": 0, "bun": 0, "ration": 0, "medkit": 0, "flash": 0, "smoke": 0, "spear": 0, "sword": 0, "crossbow": 0, "bolt": 0}
## Rounds in the rifle.
var loaded := 5
## And in the pistol. Neither gun is there before its fact, `has.rifle` or `has.pistol`.
var sidearm := 15
## The gun last in the hands.
var weapon := "rifle"
var clothes: Array = ["townsman"]
var worn := "townsman"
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
## What the watch took and where it lies: {place, name, at, items}.
var evidence := {}
var tracked := ""
var tally := {"killed": 0, "guards": 0, "knocked": 0, "shots": 0, "raised": 0, "taken": 0, "helped": 0, "nights": 0}
var difficulty := "marksman"
## Missions under way with the number of their step, those done, the act
## reached, and the one that is followed on the screen. acts.gd adds its own.
var missions := {"at": {}, "done": [], "act": 0, "followed": ""}
## How fond somebody is of the player, 0 to 10.
var bonds := {}
## When he last talked with, gave to, courted: id -> {what: seconds played}.
var regards := {}
## Levels of qigong, and when he last had a lesson. See player/training.gd.
var training := {}
var legend := {"fear": 0.0, "known": 0.0, "stage": 0}
## What will happen by itself: [hour count, result].
var later: Array = []
## When something last happened to him in the street, by its name.
var met_with := {}
## Whose card has been on the screen (ui/intro.gd), by the name on it. "before"
## stands for everybody met in a save that is older than the cards.
var introduced := {}


## Which place he is in, where he has been, and what is left of his in each.
var place: String = Places.first()
var reached := {place: true}
var elsewhere := {}


func _init() -> void:
	for ward in WARDS: trust[ward] = 0


## From one place to another. `left` stays with what was his there. Returns
## what was left where he now is, or {} if he has never been.
func move_to(to: String, left: Dictionary) -> Dictionary:
	var stays := left.duplicate(true)
	for key: String in LOCAL: stays[key] = get(key)
	elsewhere[place] = stays
	var was: Dictionary = elsewhere.get(to, {})
	elsewhere.erase(to)
	var fresh: RefCounted = get_script().new()
	for key: String in LOCAL: set(key, was[key] if was.has(key) else fresh.get(key))
	place = to
	reached[to] = true
	return was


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
	if not data.has("introduced") and not data.is_empty(): introduced = {"before": true}
	for key: String in KEPT:
		if data.has(key) and key == "bag":
			# What an older save had never heard of he has none of.
			for item: String in data.bag: bag[item] = data.bag[item]
		elif data.has(key): set(key, data[key].duplicate(true) if data[key] is Array or data[key] is Dictionary else data[key])
