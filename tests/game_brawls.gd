extends "res://tests/game_fight.gd"
## Street fights use the campaign's real population and the same input map as guards.

func play() -> void:
	await _challenge()
	await _drinks()
	await _weapons()
	await _friend()
	await _evening()
	await _practice()


func _street() -> void:
	await fresh()
	await empty_streets()
	await put(game.MARKET_CENTRE, PI * 0.5)
	game.player.puppet = false


func _local(offset: Vector3) -> Node3D:
	var who: Node3D = game.crowd.add("townsman", game.MARKET_CENTRE + offset)
	who.add_to_group("townsfolk")
	who.mood = who.Mood.CHAT
	who.home = game.MARKET_CENTRE + Vector3.LEFT * 15.0
	game._sort_near()
	return who


func _challenge() -> void:
	part("Picking a fight")
	await _street()
	var who := _local(Vector3.LEFT * 1.7)
	var other := _local(Vector3.RIGHT * 1.4)
	var ward: String = game.world.district(who.global_position)
	var trust: Dictionary = game.state.trust.duplicate()
	key("counter")
	check(game.brawls.marked == who, "C selects the person in front, even with someone closer behind")
	game.state.bag.coin = 1
	check(game.brawls.marked == who and "1 coin and 1 local trust" in game.brawls.preview(), "The quoted cost is capped at the money on hand")
	game.state.bag.coin = 8
	key("counter", false)
	check(game.brawls.marked == null and game.state.bag.coin == 8, "Releasing C backs out for free")
	var guard := one_guard(game.MARKET_CENTRE + Vector3.BACK * 6)
	await seconds(0.15)
	await tap("fire")
	await seconds(0.42)
	check(game.brawls.fighters == [who] and who.grit < who.full_grit(), "A direct punch starts a fight right away", who.grit)
	check(game.state.bag.coin == 5 and game.state.trust.get(ward) == trust.get(ward, 0) - 1, "Three coins and one point of local trust", [ward, game.state.bag.coin])
	check(guard.active() and game.watch.crime.stars == 1, "A guard who sees the first punch investigates", game.watch.crime)
	check(not game.fight.hostile(other) and not game.fight._eligible(guard), "Neither an onlooker nor an investigating guard is a combo target")
	game.knocked(who, Vector3.LEFT)
	check(not game.fight._eligible(guard), "A buffered follow-up cannot spill onto the guard after the knockout")
	check(not who.up() and game.bodies.row_of(who).found and game.state.bag.coin == 5, "No second fine or unexplained body for a bare-handed knockout")
	check(game.brawls.fighters.is_empty() and not game.fight.hostile(other), "The fight is over when the instigator wins")
	var saved: Dictionary = game.packed()
	game.begin(saved)
	game.open("")
	var body: Dictionary = game.bodies.rows[0]
	check(body.found and body.who.life == body.who.Life.OUT and game.state.bag.coin == 5, "The knockout and the single fine survive a reload")
	body.wakes = game.state.elapsed - 1.0
	game.bodies.tick()
	check(body.who.up() and not game.fight.hostile(body.who), "A recovering pedestrian doesn't restart the fight")


func _drinks() -> void:
	part("Drinking companions")
	await _street()
	var at: Vector3 = game.MARKET_CENTRE
	var leaving: Array = game.brawls.party(at, at + Vector3.RIGHT * 10, 2)
	for member in leaving: game.crowd.dismiss(member)
	await seconds(0.55)
	check(game.brawls._groups.is_empty(), "A party that leaves between street updates is forgotten")
	var group: Array = game.brawls.party(at, at + Vector3.LEFT * 10, 3)
	for i in group.size(): group[i].jump_to(at + Vector3.LEFT.rotated(Vector3.UP, i * 2.1) * 1.7)
	var loner: Node3D = game.brawls.party(at, at + Vector3.RIGHT * 10, 1)[0]
	loner.jump_to(at + Vector3.BACK * 4)
	var trust: Dictionary = game.state.trust.duplicate()
	game._sort_near()
	key("counter")
	check(game.brawls.marked == group[0] and "3 drunk townsmen" in game.brawls.preview(), "The prompt previews the whole pack")
	await tap("reload")
	key("counter", false)
	await seconds(0.6)
	check(game.brawls.fighters.size() == 3 and not game.fight.hostile(loner), "R draws only the challenged drunk's companions", game.brawls.fighters.size())
	check(group[0].grit < group[0].full_grit() and game.state.bag.coin == 7, "The opening heavy lands and costs one coin")
	game.knocked(group[1], Vector3.LEFT)
	check(game.state.bag.coin == 7 and game.state.trust == trust and game.watch.calm(), "One cost for the whole pack, no trust loss or alarm")
	game.player.global_position += Vector3.RIGHT * 20.0
	await seconds(0.2)
	check(game.brawls.fighters.is_empty() and not game.fight.hostile(group[2]), "They give up the chase")
	await _street()
	var who := _local(Vector3.LEFT)
	game.brawls.start(who, false)
	who.struck_by_hand(10, false, false, Vector3.LEFT)
	check(game.state.bag.coin == 8 and game.watch.calm(), "Defending yourself with fists costs nothing")
	game.state.health = 4.0
	game.player.hurt(30.0, who.global_position, true)
	check(game.state.health == 1.0 and game.brawls.fighters.is_empty() and not game.player.gone, "A lost fistfight leaves the player standing")


func _weapons() -> void:
	part("Drawing a blade during a brawl")
	await _street()
	game.state.facts["has.knife"] = true
	var guard := one_guard(game.MARKET_CENTRE + Vector3.BACK * 5.0)
	var who := _local(Vector3.LEFT * 1.25)
	who.drinking = 9
	game.brawls.start(who, false)
	await seconds(0.1)
	await tap("kill")
	await seconds(0.45)
	check(who.grit < 58 and game.watch.crime.stars >= 2 and guard.active(), "Even in self-defence a witnessed cut triggers the armed assault rules", [who.grit, game.watch.crime])
	check(game.state.bag.coin == 8, "The street fine is not stacked on the weapon offence")
	await _street()
	game.state.facts["has.knife"] = true
	var bystander := _local(Vector3.LEFT * 1.4)
	var witness := one_guard(game.MARKET_CENTRE + Vector3.BACK * 5.0)
	await seconds(0.1)
	await tap("kill")
	await seconds(0.45)
	check((not bystander.up() or bystander.grit < bystander.full_grit()) and game.watch.crime.stars >= 2 and witness.active(), "A direct knife slash connects on a civilian and alerts the watch", [bystander.up(), bystander.grit, game.watch.crime])


func _friend() -> void:
	part("A friend can yield without losing their story")
	await _street()
	var friend: Node3D = game.court.who("lan")
	friend.visible = true
	friend.with_me = true
	friend.jump_to(game.MARKET_CENTRE + Vector3.LEFT * 1.55)
	game._sort_near()
	key("counter")
	await tap("fire")
	key("counter", false)
	await seconds(0.5)
	check(friend in game.brawls.fighters and friend.grit < friend.full_grit(), "A named friend can fight back")
	game.knocked(friend, Vector3.LEFT)
	check(friend.up() and not game.fight.hostile(friend) and friend.talk_id() != "", "An unarmed knockout makes a friend yield and stay available to talk")
	game.state.facts["has.knife"] = true
	await seconds(0.6)
	friend.jump_to(game.player.global_position + game.player.forward() * 1.4)
	game._sort_near()
	var left: float = friend.grit
	await tap("kill")
	await seconds(0.55)
	check(not friend.up() or friend.grit < left, "A direct blade hit connects freely on a named friend", [friend.up(), friend.grit, left])
	if friend.up():
		game.bow._hurts(friend, {"kind": "bolt", "v": Vector3.LEFT * 50.0}, {"position": friend.eye()})
	check(not friend.up(), "Crossbow bolts hit and kill named friends freely without friendly protection")
	var keeper: Node3D = game.riding._person("townsman", 19, game.MARKET_CENTRE + Vector3.RIGHT)
	keeper.take_up("keeper", "Stablekeeper", keeper.global_position, 0.0)
	game.brawls.start(keeper, true)
	game.knocked(keeper, Vector3.RIGHT)
	check(keeper.up() and keeper.mood == keeper.Mood.OUT and game.watch.calm(), "A stablekeeper returns to work without reporting a horse theft")


func _evening() -> void:
	part("The evening market")
	await fresh(17.0)
	await put(game.MARKET_CENTRE)
	game.crowd.fill()
	game._sort_near()
	game.brawls._next_party = 0.0
	game.brawls._street()
	var groups: Array = game.brawls._groups
	check(groups.size() == 1 and groups[0].people.size() == 3, "An evening party spawns off camera near the market", groups.size())
	if groups.is_empty(): return
	check(game.crowd.people.size() <= game.crowd.EVER, "The group fits the pedestrian budget")
	var who: Node3D = groups[0].people[0]
	var was: Vector3 = who.global_position
	await seconds(2.5)
	check(who.global_position.distance_to(was) > 1.0, "The party walks through town", who.global_position.distance_to(was))
	await until(func() -> bool: return is_instance_valid(game.brawls.warning), 42.0)
	var by: Vector3 = game.player.global_position
	check(is_instance_valid(game.brawls.warning) and game.brawls.fighters.is_empty(), "First a warning, with room to walk away")
	await put(by + Vector3.RIGHT * 7)
	await seconds(0.6)
	check(not game.brawls.warning and game.brawls.fighters.is_empty(), "Leaving during the warning avoids the fight")
	await put(by)
	await seconds(3.5)
	check(game.brawls.fighters.size() >= 2 and game.state.bag.coin == 8, "Stay and the group attacks first", game.brawls.fighters.size())


func _practice() -> void:
	part("Four against one")
	game.sparring = true
	game._pub = true
	game._market_fight()
	var b: RefCounted = game.brawls
	check(b.fighters.size() == 4 and game.watch.guards.is_empty(), "Practice gives four opponents, no watch")
	var start_health: float = game.state.health
	var seen := {}
	var overlap := false
	var defended := 0
	var wait := 0
	for step in 960:
		await physics_frame
		var active := 0
		for who: Node3D in b.fighters:
			if who.striking >= 0.0:
				active += 1
				seen[who.id] = true
		overlap = overlap or active > 1
		if game.fight.cue:
			wait += 1
			if wait == 8:
				var action := "jump" if game.fight.cue.red else "counter"
				key(action)
				key(action, false)
				defended += 1
		else: wait = 0
	check(seen.size() >= 3 and defended >= 3, "Different attackers take turns and offer playable defences", [seen.size(), defended])
	check(not overlap, "No two punches wind up together")
	check(game.state.health == start_health and game.state.armor == 100, "The prompted buttons defend every swing", [game.state.health, game.state.armor])
	game._market_fight()
	check(game.brawls.fighters.size() == 4, "Restart replaces the party")
