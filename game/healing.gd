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
const FOOD_ENERGY := {"bun": 10.0, "haws": 5.0, "ration": 15.0}
## Energy scale and thresholds.
const ENERGY_MAX := 100.0
const TIRED := 25.0
const EXHAUSTED := 10.0
const TEA_COST := 1
const TEA_ENERGY := 40.0
const SU_TEA_ENERGY := 45.0
const INN_COST := 2
const MEAL_COST := 3
const SU_CLOSET_BOND := 4
## Non-weapon items that pickpockets can lift if he falls asleep in the street.
## Weapons, ammunition, explosives, tools, gifts and clothes are never taken.
const STREET_LOOT := ["bun", "haws", "ration", "timber", "salvage", "stone", "cracker", "medicine"]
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
var _tired_warned := 0
var _spot_world: Node3D
var _su_closet_cached := false
var _su_closet_val: Variant = null
var _tea_cached := false
var _tea_val: Variant = null
var _inn_cached := false
var _inn_val: Variant = null
var _food_cached := false
var _food_val: Variant = null
var _bed_cached := false
var _bed_farm := false
var _bed_val: Variant = null


func _init(of: Node3D) -> void:
	game = of


func _check_world_cache() -> void:
	if _spot_world == game.world: return
	_spot_world = game.world
	_su_closet_cached = false
	_tea_cached = false
	_inn_cached = false
	_food_cached = false
	_bed_cached = false


func missing() -> float:
	return game.state.full() - game.state.health


## What the quick key uses: the least that makes him whole, or else the most.
## Presents are only eaten by choice.
func best() -> String:
	var need := missing()
	var last := ""
	for i: String in ["bun", "ration", "medicine", "medkit"]:
		if not game.state.has(i): continue
		if USE[i][0] >= need: return i
		last = i
	return last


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
	if FOOD_ENERGY.has(item): add_energy(FOOD_ENERGY[item])


func add(much: float) -> void:
	game.state.health = minf(game.state.full(), game.state.health + much)


func add_energy(much: float, cap := ENERGY_MAX) -> void:
	var cur: float = game.state.energy
	if much >= 0.0:
		game.state.energy = clampf(maxf(cur, minf(cap, cur + much)), 0.0, ENERGY_MAX)
	else:
		game.state.energy = clampf(cur + much, 0.0, ENERGY_MAX)
	if game.state.energy > TIRED + 5.0: _tired_warned = 0
	elif game.state.energy > EXHAUSTED + 3.0 and _tired_warned > 1: _tired_warned = 1


func tired() -> bool:
	return game.state.energy <= TIRED


func exhausted() -> bool:
	return game.state.energy <= EXHAUSTED


func stamina_rate() -> float:
	return 0.35 if exhausted() else (0.55 if tired() else 1.0)


func su_closet_open() -> bool:
	return not game.state.know("su.dead") and (game.state.know("su.closet") or game.regard.much("su") >= SU_CLOSET_BOND or game.regard.loved("su"))


## Upstairs quiet corner against the back wall of Su Yin's teahouse.
func su_closet_at() -> Variant:
	_check_world_cache()
	if not _su_closet_cached:
		_su_closet_cached = true
		if game.state.place != "lingzhou" or game.world.place("teahouse").is_empty(): _su_closet_val = null
		else: _su_closet_val = game.spot("teahouse", [-5.2, 3.9, -3.3], false)
	return _su_closet_val


func at_su_closet() -> bool:
	if not su_closet_open(): return false
	var at: Variant = su_closet_at()
	return at != null and game.player.global_position.distance_squared_to(at) < 16.0


func su_closet_move(item: String, into: bool) -> void:
	var kept: Dictionary = game.state.su_stash
	if item == "uniform":
		if into and "watchman" in game.state.clothes and game.state.worn != "watchman":
			game.state.clothes.erase("watchman")
			kept.uniform = 1
		elif not into and kept.has("uniform"):
			kept.erase("uniform")
			if not "watchman" in game.state.clothes: game.state.clothes.append("watchman")
		return
	if into:
		var n: int = game.state.bag.get(item, 0)
		if n <= 0: return
		if game.player.wields == item or game.throwing.held: game.equip("")
		if item == "crossbow": game.state.wound = false
		kept[item] = int(kept.get(item, 0)) + n
		game.state.give(item, -n)
	elif kept.has(item):
		game.state.give(item, kept[item])
		kept.erase(item)


func tea_at() -> Variant:
	_check_world_cache()
	if not _tea_cached:
		_tea_cached = true
		if not game.world.place("teahouse").is_empty():
			_tea_val = game.spot("teahouse", [0.0, 0.36, -1.8], false)
		elif not game.world.place("tea_rooms").is_empty():
			_tea_val = game.spot("tea_rooms", [0.0, 0.36, 0.0], false)
		else:
			_tea_val = null
	return _tea_val


func inn_at() -> Variant:
	_check_world_cache()
	if not _inn_cached:
		_inn_cached = true
		_inn_val = game.spot("inn", [0.0, 0.36, -1.8], false) if not game.world.place("inn").is_empty() else null
	return _inn_val


func food_store_at() -> Variant:
	_check_world_cache()
	if not _food_cached:
		_food_cached = true
		if not game.world.place("shop_a_001").is_empty():
			_food_val = game.spot("shop_a_001", [0.0, 0.36, 1.8], false)
		elif not game.world.place("flat_shop_001").is_empty():
			_food_val = game.spot("flat_shop_001", [0.0, 0.36, 1.8], false)
		else:
			_food_val = null
	return _food_val


func drink_tea(at_su := false) -> bool:
	var state: RefCounted = game.state
	var free_cup: bool = at_su and not state.know("su.dead") and (su_closet_open() or game.regard.much("su") >= 3)
	var cost: int = 0 if free_cup else TEA_COST
	if cost > 0 and not state.has("coin", cost):
		game.note("Tea costs %d coin." % cost)
		return false
	if cost > 0: state.give("coin", -cost)
	add_energy(SU_TEA_ENERGY if at_su else TEA_ENERGY)
	add(10.0)
	game.player.stamina = 1.0
	game.player.winded = false
	if game.page == "" and game.player.doing == "": game.player.person.act("eat")
	game.cues.play("eat", game.player.eye())
	if free_cup: game.note("Su Yin pours you a pot of strong tea on the house. Energy restored.")
	else: game.note("You drink a hot cup of tea. Energy restored.")
	return true


func buy_meal() -> bool:
	var state: RefCounted = game.state
	if not state.has("coin", MEAL_COST):
		game.note("A hot meal costs %d coins." % MEAL_COST)
		return false
	state.give("coin", -MEAL_COST)
	add(65.0)
	add_energy(20.0)
	game.cues.play("eat", game.player.eye())
	game.note("You eat a hot bowl of noodles and broth. Health and energy restored.")
	return true


func rent_inn() -> void:
	if game.watch.hunted():
		game.note("Not while guards are chasing you.")
		return
	if not game.state.has("coin", INN_COST):
		game.note("A room at the inn costs %d coins." % INN_COST)
		return
	game.state.give("coin", -INN_COST)
	game.cues.play("coin")
	game.note("You take a room upstairs.")
	game.open("sleep")


func sleep_in_hiding() -> void:
	if game.watch.hunted() and game.watch.cooling() < game.watch.HIDDEN:
		game.note("Not while guards are right on you. Lose them first.")
		return
	var state: RefCounted = game.state
	var hours := 3.0
	var sheltered: bool = game.watch.sheltered()
	add(hours * state.full() * (0.25 if sheltered else 0.16))
	add_energy(100.0 if sheltered else 65.0, ENERGY_MAX if sheltered else 85.0)
	game.disguise.described.clear()
	game.disguise.clear_wanted()
	state.tally.nights += 1
	state.elapsed += hours * 60.0
	state.pass_time(hours)
	game.story.run_late()
	game.legend.fade(hours)
	game.hours_gone(hours)
	game.open("")
	game.autosave()
	game.note("You sleep soundly in your shelter." if sheltered else "You catch three hours of sleep in hiding. Rested enough to keep moving.")


func _suspend_exhaustion() -> bool:
	var p: Node3D = game.player
	if game.yard != null and game.yard.live(): return true
	if game.bolts != null and game.bolts.lesson != null and game.bolts.lesson.live(): return true
	if game.fight != null and (game.fight.hot() or game.fight.on() or game.fight.busy() or game.fight.clinched()): return true
	if game.brawls != null and not game.brawls.fighters.is_empty(): return true
	if game.riding != null and (game.riding.mounted() or not game.riding._move.is_empty()): return true
	if p.holding != null or p.taking or p.carrying != null or p.laden(): return true
	if p.doing != "" and not p.doing in ["sit", "pray", "hide"]: return true
	return false


func sleep_on_street(forced := false) -> Dictionary:
	var p: Node3D = game.player
	if p.hidden:
		sleep_in_hiding()
		return {}
	if game.watch.hunted() or not game.watch.calm():
		if not forced: game.note("Not while guards are chasing you.")
		return {}
	if forced and (_suspend_exhaustion() or not p.is_on_floor()):
		return {}
	if game.at_home() or game.at_the_farm() or at_su_closet():
		game.wait_until(fmod(game.state.hour + 4.0, 24.0), true)
		game.note("Exhausted, you sleep four hours in safety.")
		return {}
	var state: RefCounted = game.state
	var hours := 4.0
	add(45.0)
	add_energy(55.0, 75.0)
	game.disguise.described.clear()
	game.disguise.clear_wanted()
	state.tally.nights += 1
	# Pickpockets take coin and small supplies while you sleep in the open — never weapons.
	var lost := {}
	var coins: int = int(state.bag.get("coin", 0))
	if coins > 0:
		var take_coin: int = clampi(ceili(coins * 0.25), 1, 10)
		state.give("coin", -take_coin)
		lost["coin"] = take_coin
	var stealable: Array[String] = []
	for item: String in STREET_LOOT:
		if int(state.bag.get(item, 0)) > 0: stealable.append(item)
	stealable.shuffle()
	for i in mini(2, stealable.size()):
		var item: String = stealable[i]
		var take_n: int = mini(int(state.bag[item]), 2 if int(state.bag[item]) >= 4 else 1)
		state.give(item, -take_n)
		lost[item] = take_n
	state.elapsed += hours * 60.0
	state.pass_time(hours)
	game.story.run_late()
	game.legend.fade(hours)
	game.hours_gone(hours)
	game.open("")
	game.autosave()
	var prefix := "You collapsed from exhaustion in the street." if forced else "You slept out in the street."
	if lost.is_empty():
		game.note(prefix + " You wake stiff four hours later.")
	else:
		var parts: Array[String] = []
		for k: String in lost:
			var label: String = game.story.goods.items[k].name.to_lower() if game.story.goods.items.has(k) else k
			parts.append("%d %s" % [int(lost[k]), label])
		game.note(prefix + " Someone went through your pockets — lost %s. Your weapons are untouched." % ", ".join(parts))
	return lost


## Once a second.
func tick() -> void:
	var p: Node3D = game.player
	if p.gone: return
	if p.doing in ["sit", "pray"] and not game.watch.hunted(): add(SITTING)
	elif game.state.health < game.state.full() * ALONE and game.state.elapsed - game._hurt_at > game.MENDS and not game.watch.hunted(): game.state.health = minf(game.state.full() * ALONE, game.state.health + MENDING)
	# Energy ticks only during active free play, never during cutscenes, menus, sparring, lessons, or active actions.
	if game.page != "" or game.sparring or not game.tales.is_empty() or not game.endings.is_empty() or _suspend_exhaustion(): return
	if p.doing in ["sit", "pray"]:
		add_energy(0.35, 45.0)
	else:
		var drain := 0.09
		if p.running: drain = 0.22
		elif game.fight.hot(): drain = 0.20
		elif p.doing in ["ladder", "mantle"]: drain = 0.18
		add_energy(-drain)
	if game.state.energy <= TIRED and _tired_warned < 1:
		_tired_warned = 1
		game.note("You are getting tired. Drink tea at a teahouse, or sleep at an inn, the farm, your hideout, or a hiding place.")
	elif game.state.energy <= EXHAUSTED and _tired_warned < 2:
		_tired_warned = 2
		game.note("You are exhausted. Find a bed, a hiding place, or tea before you collapse.")
	if game.state.energy <= 0.0 and (p.hidden or p.is_on_floor()) and game.watch.calm():
		sleep_on_street(true)


## Is there a bed here that is his to lie down in?
func bed(at: Vector3) -> Variant:
	if game.at_home() and game.state.tier > 0: return game.home_at()
	if su_closet_open():
		var closet: Variant = su_closet_at()
		if closet != null and absf(closet.y - at.y) < 1.5:
			var cdx: float = closet.x - at.x
			var cdz: float = closet.z - at.z
			if cdx * cdx + cdz * cdz < 6.76: return closet
	_check_world_cache()
	if not _bed_cached:
		_bed_cached = true
		var farm: Dictionary = game.world.place("farm_house")
		if farm.is_empty():
			_bed_farm = false
			var own: Dictionary = game.world.site.get("bed", {})
			_bed_val = game.spot(own.place, own.off) if not own.is_empty() else null
		else:
			_bed_farm = true
			_bed_val = game.spot("farm_house", [1.6, 0, -0.6])
	if _bed_val == null: return null
	if _bed_farm and not game.state.know("zhou.fed"): return null
	var there: Vector3 = _bed_val
	if absf(there.y - at.y) < 1.5:
		var dx: float = there.x - at.x
		var dz: float = there.z - at.z
		if dx * dx + dz * dz < 6.76: return there
	return null


## What somebody can be asked for by a man who is hurt or needs tea.
func offers(id: String) -> Array:
	var out: Array = []
	if id == "su" and not game.watch.hunted() and game.state.know("su.met"):
		var free_cup: bool = su_closet_open() or game.regard.much("su") >= 3
		out.append({"say": "Have a cup of tea · %s" % ("on the house" if free_cup else "%d coin" % TEA_COST), "act": func() -> void:
			drink_tea(true)
			game.speak("")})
	if not CARERS.has(id) or missing() < 3.0 or game.watch.hunted(): return out
	if id=="ning" and not game.missions.done("ning_chest"): return out
	if id == "lan" and not game.state.know("lan.met") or id == "zhou" and not game.state.know("zhou.fed") or id == "vega" and not game.state.know("vega.met"): return out
	out.append({"say": CARERS[id][0], "do": ["do care " + id], "to": ""})
	return out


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
			add_energy(25.0)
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
