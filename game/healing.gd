extends RefCounted
## Every way to get well again, in one place: what can be eaten or used, who
## looks after him, and where he can rest.
##
##   by itself   to two thirds, when nobody is after him
##   food        a little, at once
##   medicine    more, and a med kit all of it, in a few seconds
##   sitting     slowly, to the full
##   sleep       fully, in any bed of his own or at the farm
##   people      Lan and Vega dress his wounds, Auntie Zhou feeds him

## item: [health, seconds]
const USE := {"bun": [30.0, 1.4], "haws": [15.0, 1.4], "ration": [50.0, 1.6], "medicine": [70.0, 1.5], "medkit": [150.0, 2.4]}
const FOOD := ["bun", "haws", "ration"]
## Health a second while he sits, and an hour while he waits.
const SITTING := 4.5
const WAITING := 18.0
## How much comes back by itself, as a part of the whole, and how fast.
const ALONE := 2.0 / 3.0
const MENDING := 5.0
## Who can help, what is asked of them, and hours it takes.
const CARERS := {"ning": ["Could you have a look at this wound?", 0.5], "lan": ["I'm hurt. Can you help me?", 1.0], "vega": ["Patch me up, Doc.", 0.5], "zhou": ["Is there something to eat?", 0.3]}

var game: Node3D
var _fed := -99.0


func _init(of: Node3D) -> void:
	game = of


func missing() -> float:
	return game.state.full() - game.state.health


## What the quick key uses: the least that makes him whole, or else the most.
## Presents are only eaten by choice.
func best() -> String:
	var mine: Array = ["bun", "ration", "medicine", "medkit"].filter(func(i: String) -> bool: return game.state.has(i))
	if mine.is_empty(): return ""
	for i: String in mine: if USE[i][0] >= missing(): return i
	return mine[-1]


# Separate from using supplies out of the bag. Only the heal
# action directly beside Ning's patient uses the dressing she provided.
func at_patient() -> bool:
	if game.state.place!="border" or not game.missions.doing("ning_chest"): return false
	if game.state.know("luo.bound") or game.missions.step_of("ning_chest").get("id","")!="bind": return false
	var driver:Node3D=game.court.who("driver_luo")
	return is_instance_valid(driver) and driver.up() and driver.visible and not game.riding.mounted() and game.player.global_position.distance_to(driver.global_position)<=2.65

func tend() -> void:
	var p:Node3D=game.player
	if p.doing!="" or p.carrying or p.holding:return
	p.scoped=false
	game.equip("")
	p.begin("busy",2.15,_dressed)
	p.person.pose("bandage")
	game.cues.play("cloth",p.eye())

func _dressed()->void:
	if not at_patient():return
	game.state.facts["luo.bound"]=true
	game.cues.play("choose")
	game.note("Luo can move all five fingers.")

func _reserved(item: String) -> bool:
	return item == "haws" and game.missions.doing("haws") and not game.state.has(item, 2)


func use(item := "") -> void:
	var p: Node3D = game.player
	if item == "": item = best()
	if game.state.health >= game.state.full():
		game.note("You are at full health.")
		return
	if item == "" or not game.state.has(item):
		game.note("You have no food or medicine. Buy some from Ma Kuan, or rest.")
		return
	if _reserved(item):
		game.note("Save the last stick of haws for Lan.")
		return
	if game.riding.mounted():
		# With one hand, while the horse goes on.
		p.person.act("eat")
		game.cues.play("eat" if item in FOOD else "cloth", p.eye())
		_used(item)
		return
	if p.doing != "" or p.carrying or p.holding: return
	p.scoped = false
	p.begin("busy", USE[item][1], _used.bind(item))
	if item in FOOD: p.person.act("eat")
	else: p.person.pose("bandage")
	game.cues.play("eat" if item in FOOD else "cloth", p.eye())


func _used(item: String) -> void:
	if not game.state.has(item) or _reserved(item): return
	game.state.give(item, -1)
	add(USE[item][0])


func add(much: float) -> void:
	game.state.health = minf(game.state.full(), game.state.health + much)


## Once a second.
func tick() -> void:
	var p: Node3D = game.player
	if p.gone: return
	if p.doing in ["sit", "pray"] and not game.watch.hunted(): add(SITTING)
	elif game.state.health < game.state.full() * ALONE and game.state.elapsed - game._hurt_at > game.MENDS and not game.watch.hunted(): game.state.health = minf(game.state.full() * ALONE, game.state.health + MENDING)


## Is there a bed here that is his to lie down in?
func bed(at: Vector3) -> Variant:
	if game.at_home() and game.state.tier > 0: return game.home_at()
	var farm: Dictionary = game.world.place("farm_house")
	if farm.is_empty():
		# Elsewhere it is the bed that he woke in, if the place gives him one.
		var own: Dictionary = game.world.site.get("bed", {})
		if own.is_empty(): return null
		var there: Vector3 = game.spot(own.place, own.off)
		return there if absf(there.y - at.y) < 1.5 and Vector2(there.x - at.x, there.z - at.z).length() < 2.6 else null
	if not game.state.know("zhou.fed"): return null
	var kang: Vector3 = game.spot("farm_house", [1.6, 0, -0.6])
	return kang if absf(kang.y - at.y) < 1.5 and Vector2(kang.x - at.x, kang.z - at.z).length() < 2.6 else null


## What somebody can be asked for by a man who is hurt.
func offers(id: String) -> Array:
	if not CARERS.has(id) or missing() < 3.0 or game.watch.hunted(): return []
	if id=="ning" and not game.missions.done("ning_chest"): return []
	if id == "lan" and not game.state.know("lan.met") or id == "zhou" and not game.state.know("zhou.fed") or id == "vega" and not game.state.know("vega.met"): return []
	return [{"say": CARERS[id][0], "do": ["do care " + id], "to": ""}]


func care(id: String) -> void:
	game.talking = {}
	game._after_tale = ""
	var hours: float = CARERS[id][1]
	game.state.elapsed += hours * 60.0
	game.state.pass_time(hours)
	game._set_clock()
	match id:
		"ning":
			add(game.state.full())
			game.note("Ning washes the cut and changes the dressing. You are at full health.")
		"zhou":
			add(80.0)
			game.cues.play("eat")
			game.note("Auntie Zhou gives you a hot meal.")
		"vega":
			add(game.state.full())
			game.note("Vega cleans and closes your wounds. You are at full health.")
		"lan":
			add(game.state.full())
			# Once a day it also brings them closer.
			if game.state.elapsed - _fed > 1200.0: game.story.apply(["bond lan 1"])
			_fed = game.state.elapsed
			if game.court.who("lan").global_position.distance_to(game.world.place("farm_house").get("at", Vector3.INF)) < 60.0: game.tales.append("nursed")
			else: game.note("Lan cleans and bandages your wounds. You are at full health.")
	game.open("")
