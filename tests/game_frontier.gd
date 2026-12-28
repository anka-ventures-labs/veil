extends "res://tests/game_campaign.gd"
## The lessons use the same collision bodies, controls, projectiles,
## movement, costs and saved missions as the campaign.

func play()->void:
	var jobs:=OS.get_cmdline_user_args()
	if "meet" in jobs or jobs.size()==0:await _meet()
	if "coat" in jobs or jobs.size()==0:await _spare()
	if "old" in jobs or jobs.size()==0:await _old_route()
	if "keep" in jobs or jobs.size()==0:await _sealed()
	if "march" in jobs or jobs.size()==0:await _march("butts")
	if "second" in jobs:await _march("pay_caravan")
	if "late" in jobs:await _march("held_letters")
	if "cell" in jobs:await _march("the_cells")
	if "west" in jobs or jobs.size()==0:await _middle()
	if "ride" in jobs or jobs.size()==0:
		await _front_start("sand_school","border",10.)
		await speak_to("gan")
		check(step()=="sand_school/hu" and game.state.know("gan.book"),"a red stain directs Tang to Hu",step())
		await speak_to("hu")
		check(step()=="sand_school/mount","Hu makes the ride a condition of the job",step())
		await _mount()
		await _ride_posts(true)
		await speak_to("gan")
		check(step()=="pay_caravan/hu","a second clue, then the request to ride with Hu",step())
		await speak_to("hu")
		check(step()=="pay_caravan/mount","Hu has a departure conversation of his own",step())
	if "shoulder" in jobs or jobs.size()==0:
		await _front_start("hu_lessons","border",10.)
		await _shoulder_lesson(true)
		await speak_to("hu")
		check(step()=="toll_post/ask","Hu sends Tang to Roshan",step())
	if "care" in jobs or jobs.size()==0:
		await _front_start("ning_chest","border",10.)
		await speak_to("ning")
		check(step()=="ning_chest/take","Ning describes the supplies",step())
		await do_errand()
		game.watch.forget_all()
		await speak_to("ning")
		check(step()=="ning_chest/wash","Ning hands Tang a dressing",step())
		if step()=="ning_chest/wash":await do_errand()
		game.state.health=game.state.full()
		await _bandage_driver()
		await speak_to("driver_luo")
		check(step()=="borrowed_steel/begin" and game.state.has("medkit"),"Luo remembers Hu and the blade",step())
		game.state.health-=80
		check(not game.healing.offers("ning").is_empty(),"Ning will treat Tang afterwards")
		game.healing.care("ning")
		check(game.healing.missing()<.1,"Ning restores his health")
	if "line" in jobs or jobs.size()==0:
		await _at_dawn(true)
		await _at_dawn(false)


func _meet() -> void:
	await _front_start("the_cells","border",9.)
	var m: RefCounted = game.missions
	var place: Vector3 = game.spot("barbican_gate",[-4,0,13])
	await put(game.spot("prison",[2,0,1]))
	game.story.apply(["fact meng.freed"])
	m.go("the_cells","out")
	await seconds(.2)
	var sand: Node3D=game.riding.by_name("Sand")
	check(sand!=null and sand.global_position.distance_to(place)<4.,"Meng’s escape horse arrives before the escort reaches the gate",place)
	if not sand:return
	var gate: Vector3=game.spot("barbican_gate",[0,0,9])
	await put(gate)
	m.go("the_cells","ride")
	await seconds(.4)
	check(game.guide.target().at.distance_to(place)<4. and game.guide.metres < 14.,"no cross-town route to the old stable",game.guide.metres)
	sand.put(game.spot("horse_yard",[1,0,1]),0.)
	await seconds(.24)
	check(m.now("the_cells").text.contains("{horse}"),"a stranded rider knows to whistle",m.now("the_cells").text)


func _spare() -> void:
	for id: String in ["held_letters", "the_cells"]:
		await _front_start(id,"border",9.)
		var m: RefCounted=game.missions
		if id=="held_letters":
			game.story.apply(["fact nara.camp","fact pei.heard"])
			m.go(id,"letters")
		await seconds(.36)
		var before: String=step()
		var destination: Dictionary=m.now(id).mark
		game.state.clothes.erase("watchman")
		game.state.worn="townsman"
		await seconds(.2)
		var spare: Dictionary=m.frontier.COAT
		var near: Vector3=game.task_position(spare)
		check(game.guide.goal().get("does","")==spare.label and near.distance_to(Vector3(42.25,0,51.1))<2.0,"a replacement when the coat is lost", [id,near,game.guide.goal()])
		await put(near)
		check(use_named(spare.label),"the red cords at the stables")
		await seconds(1.72)
		check("watchman" in game.state.clothes and game.state.worn=="townsman", "change in cover, never automatically")
		check(step()==before and m.now(id).mark==destination,"the original uncompleted objective is restored",step())
		check(not game.errands(near).any(func(u:Dictionary)->bool:return u.label==spare.label),"no duplicate coat")


func _at_dawn(red:bool)->void:
	await _front_start("butts","",5.14)
	var lane:RefCounted=game.missions.frontier
	game.state.give("crossbow",1)
	game.equip("crossbow")
	check(game.in_hand()=="","a found crossbow waits for a teacher",step())
	await speak_to("qing")
	await seconds(.44)
	check(step()=="butts/stand","her conversation alone never counts as a shot",step())
	await put(game.spot(lane.SHRINE,lane.LINE))
	await seconds(.65)
	check(step()=="butts/shoot" and lane.targets().size()==3,"three mats at the line", [step(),game.player.global_position, game.guide.goal()])
	if lane.targets().size()!=3:return
	var target:Node3D=lane.targets().centre
	game.scenes._struck({},{"collider":target,"position":target.global_position})
	check(lane.targets().size()==3,"a rifle cannot pass this test")
	if not await _shoot_straw(red,true):return
	await speak_to("qing")
	await seconds(.6)
	check(game.state.know("qing.precise" if red else "qing.wide") and step()=="border_road/ma","Qing reads the actual grouping before referring Tang to Ma",step())
	check(game.state.bag.get("bolt",0)==6 and game.bow.drops.size()==0 and not game.state.wound,"six live bolts, no farmable felt ones")


func _middle()->void:
	var signals: Array=[]
	await _front_start("wolf_well","border",9.,func(r:Dictionary,s:Dictionary)->void:
		if r.id=="wolf_well":signals.append(s.id))
	var seen:=[]
	for i in 28:
		var now:=step()
		print("WEST ",now)
		if now.begins_with("held_letters/") or now in seen:break
		seen.append(now)
		if not await _border_errand(now):break
		game.watch.forget_all()
		await seconds(.65)
		await turn_pages()
		await seconds(.45)
		if now=="wolf_well/men":check("fight" not in signals and game.state.know("wolf.fed") and not game.state.know("wolf.fight"),"Gan supplies a peaceful resolution",game.state.bag)
		if now=="wolf_well/back":check(game.state.know("gan.done") and game.state.know("wolf.seal"),"Gan tells Tang about his son")
		if now=="toll_post/back":check(game.state.know("toll.register"),"a new name in the toll book")
		if now=="tax_wagon/chest":check(game.state.bag.get("coin",0)==12,"silver is still sealed",game.state.bag.get("coin",0))
	check(step()=="held_letters/nara" and game.state.know("nara.returned") and not game.state.know("nara.camp"),"the pay led to Pei without skipping the introduction",step())
	if step()=="held_letters/nara":
		await speak_to("nara")
		check(step()=="held_letters/ear" and game.state.know("nara.camp"),"the tip-off is separate from the introduction",step())


func _march(start:String)->void:
	await _front_start(start, "" if start=="butts" else "border",8.)
	if game.missions.done("tax_wagon"):game.story.apply(["fact nara.met","fact nara.wagon","fact nara.split","fact nara.returned"])
	if game.missions.done("held_letters"):game.story.apply(["paper held_letters","paper pei_order","fact nara.camp"])
	var seen:=[]
	for i in 105:
		var now:=step()
		var id:=now.get_slice("/",0)
		print("MARCH ",now," ",game.page)
		if now=="" or now.begins_with("string/") or now in seen:break
		if not game.missions.here(id):
			await put(game.ways.nearest(game.travel.nearest_stop()))
			if not await game.travel.go("border"):
				check(false,"the road to Last Well",game.travel.refuses("border"))
				break
			game.player.puppet=true
			await turn_pages()
			continue
		seen.append(now)
		if not await _frontier_step(now):
			match now:
				"border_road/ma":
					game.wait_until(9.,false)
					await speak_to("ma")
				"border_road/stop":await go_to({"place":"south_road","off":[1.2,0,3]})
				"last_well/inn":
					game.wait_until(10.,false)
					await speak_to("bao")
				"last_well/ear":await overhear("march_talk")
				"last_well/poster","last_well/register","the_cells/cell":await do_errand()
				"pay_caravan/mount":await _mount()
				"pay_caravan/ride","the_cells/ride":await _ride_to(game.missions.step_of(id).mark)
				"pay_caravan/raid","held_letters/chase":await _fell(id)
				"pay_caravan/roshan":await speak_to("roshan")
				"held_letters/nara":
					game.wait_until(12.,false)
					await speak_to("nara")
				"held_letters/ear":await overhear("pei_talk")
				"held_letters/letters":game.read_paper("held_letters")
				"the_cells/out":await _walk_with("meng",{"place":"barbican_gate","off":[0,0,9]})
				"nine_letters/look":
					game.wait_until(9.,false)
					await go_to({"perch":"red_bluff"})
					game.scenes.looked_at(game.court.who("wu"))
				"nine_letters/wu":
					game.wait_until(17.,false)
					await speak_to("wu",["Your nine letters","Read his orders","Your captains","Take the army home"])
				"nine_letters/clear":await go_to({"place":"inn_yard"})
				_:break
		game.watch.forget_all()
		await seconds(.65)
		await turn_pages()
		await seconds(.38)
		if now=="the_cells/voice":check(step()=="the_cells/out" and not game.state.know("wu.captains"),"no petition inside the cell")
		if now=="the_cells/told":check(step()=="the_cells/petition" and not game.state.know("wu.captains"),"the player must actually read the petition",step())
		if now=="silver_key/sign":check(game.state.know("pay.signed") and game.state.know("wu.captains"),"three witnesses release the wages")
	check(game.state.fates.get("wu","")=="persuaded" and step().begins_with("string/"),"all sixteen missions join up to the next act",[step(),game.page,game.state.missions.at])


func _old_route() -> void:
	var saves=preload("res://game/saves.gd")
	for started:bool in [false,true]:
		land="border" if started else ""
		await fresh(10.)
		var snap:Dictionary=game.packed().duplicate(true)
		snap.version=13
		snap.state.version=13
		var first:Array=game.missions.rows.filter(func(r:Dictionary)->bool:return not r.get("side",false) and r.act<3 and r.id!="only_door").map(func(r:Dictionary)->String:return r.id)
		if started:first.append_array(["only_door","border_road","last_well","pay_caravan","held_letters"])
		snap.state.missions={"done":first,"act":3 if started else 2,"told":3 if started else 2,"at":{"the_cells":1,"ning_chest":1} if started else {"only_door":0},"closed":[1,2] if started else [1],"followed":"the_cells" if started else "only_door"}
		snap.state.facts["meng.freed"]=started
		snap.state.facts["ning.asked"]=started
		game.begin(saves.bring_up(snap,game.State.VERSION))
		await seconds(.54)
		check(game.missions.row("ning_chest").get("side",false)==started,"only an ongoing side job stays optional")
		check(game.missions.row("only_door").then[-1]==("begin border_road" if started else "begin butts"),"one road to Last Well")
		check(game.missions.row("sand_school").is_empty()==started and game.missions.row("silver_key").is_empty()==started,"no unfinished lesson is placed behind a player")
		if started:
			check(step()=="the_cells/out" and game.missions.step_of("ning_chest").id=="take","both original step numbers survive",step())
			check(game.story.talks.meng.nodes.told.get("do",[]).has("paper captains_note"),"old Meng still knows how to grant the petition")
			game.save("3")
			game.load_save("3")
			await seconds(.6)
			check(step()=="the_cells/out" and game.missions.step_of("ning_chest").id=="take","both jobs survive a second save",step())
		else:
			check(game.missions.row("the_cells").steps[1].id=="voice","a player still in the city gets the new border")


func _sealed()->void:
	await _front_start("tax_wagon","border",9.)
	await speak_to("nara")
	var detail: Array = game.scenes.stages.wagon.who.values()
	for guard: Node3D in detail:
		guard.mind = guard.Mind.SEARCH
		guard.away = 24.0
	var at: Vector3 = detail[0].global_position
	game.watch.send_runner(detail[0].ward, at)
	check(detail.size() == 4 and not detail.any(func(g: Node3D) -> bool: return g.runner), "the four wagon guards cannot run off to the fort")
	var relief: Node3D = one_guard(at + Vector3(9,0,0), 0.)
	relief.ward = detail[0].ward
	game.watch.send_runner(relief.ward, at)
	check(relief.runner, "a passing patrol can still carry the alarm")
	game.watch.forget_all()
	await _fell("tax_wagon")
	game.watch.forget_all()
	await seconds(.55)
	if step()!="tax_wagon/chest":
		check(false,"Nara's wagon",step())
		return
	await do_errand()
	game.watch.forget_all()
	await turn_pages()
	await seconds(.5)
	check(not game.state.has("coin",1) and step()=="tax_wagon/back","the sealed coins cannot be spent before the decision",step())
	await speak_to("nara",["I’m keeping"])
	await seconds(.5)
	check(game.state.bag.get("coin",0)==40 and game.state.know("nara.kept") and not game.state.know("nara.returned") and step()=="held_letters/nara","one payment and a different reaction",[step(),game.state.bag.get("coin",0)])
	check("end_tax_wagon_kept" in game.cinema.ending("tax_wagon"),"Nara objects to the choice")
	await speak_to("nara")
	check(game.state.bag.get("coin",0)==40 and step()=="held_letters/ear","Nara will work without repeating the payment")
