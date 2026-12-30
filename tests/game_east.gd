extends "res://tests/game_campaign.gd"
## The stage in the capital is the last school. These are campaign controls
## and saved mission states, separate from the fully trained practice yard.
const FOUR := ["string","river_road","passage","green_flag","grain_ship","roof_runner","ear_qi","fish_cart","ears","reader","teachers_box","thunder_master","curtain","long_step","stage_lessons","stage_part","steward"]

func play() -> void:
	var keys := OS.get_cmdline_user_args()
	if not keys or "print" in keys:await _publish()
	if not keys:await _performance("thunder_master")
	if "curtain" in keys:await _performance("curtain")
	if "aboard" in keys:await _performance("thunder_master")
	if "call" in keys:await _performance("long_step")
	if not keys or "company" in keys: await _company()
	if not keys or "older" in keys: await _original()
	if not keys or "home" in keys: await _home()
	if not keys or "ford" in keys: await _ford()
	if not keys or "arrest" in keys: await _deadline()
	for start: String in ["green_flag","ear_qi","fish_cart","ears"]:
		if start in keys or not keys and start=="green_flag":await _city(start)


func _start(key: String, hour: float) -> void:
	land = "" if key in ["string","river_road","passage"] else "capital"
	await fresh(hour)
	await empty_streets()
	var order: Array = game.missions.rows.filter(func(a:Dictionary)->bool:return a.act==4 and not a.get("side",false)).map(func(a:Dictionary)->String:return a.id)
	check(order==FOUR,"one route through Yunjing",order)
	var prior: Array = []
	for m: Dictionary in game.missions.rows:
		if m.id == key: break
		if not m.get("side", false): prior.append(m.id)
	game.state.missions = {"done":prior, "act":4, "told":4, "at":{}, "followed":"", "closed":[1,2,3]}
	game.story.apply(["fact has.knife","fact qing.met","fact su.met","fact su.wheel","fact su.deal","fact yun.met","fact river.met","fact river.tally","fact tian.met","fact kong.met","fact vega.met","fact move.elbow","fact move.counter","fact move.sweep","fact move.palm","fact move.shoulder","fact move.reed","give hook 1","paper pei_order"])
	game.state.fates.wu = "persuaded"
	game.state.bag.coin=0
	game.state.clothes.append_array(["watchman","servant"])
	game.missions.begin(key)
	game.equip("")
	game.court.settle()
	await seconds(.7)
	await turn_pages()


func _original() -> void:
	var saves = preload("res://game/saves.gd")
	for version: int in [13,14]:
		for late: bool in [false,true]:
			land="capital" if late else "border"
			await fresh(10.)
			var snap: Dictionary = game.packed().duplicate(true)
			snap.version=version
			snap.state.version=version
			var prior: Array = game.missions.rows.filter(func(m:Dictionary)->bool:return m.act<4 and not m.get("side",false) and m.id!="nine_letters").map(func(m:Dictionary)->String:return m.id)
			if late: prior.append_array(["nine_letters","river_road","green_flag","roof_runner"])
			snap.state.missions={"done":prior,"act":4 if late else 3,"told":4 if late else 3,"at":{"ears":4,"string":0} if late else {"nine_letters":0},"followed":"ears" if late else "nine_letters","closed":[1,2,3] if late else [1,2]}
			game.begin(saves.bring_up(snap,game.State.VERSION))
			await seconds(.65)
			check(game.missions.rows.filter(func(m:Dictionary)->bool:return m.id=="string").size()==1,"one copy of Qing’s report")
			check(game.missions.row("string").get("side",false)==late and game.missions.row("stage_part").get("side",false)==late,"keep the correct chapter", [version,late])
			check(game.missions.row("nine_letters").then[-1]==("begin river_road" if late else "begin string"),"the right passage")
			if late:
				check(step()=="ears/wen" and game.missions.doing("string"),"an older report can run beside the arrest order",step())
				check(game.story.talks.yun.nodes.has("ship") and not game.missions.row("river_road").steps[1].get("id","")=="ink","old passage is intact")
				game.save("3")
				game.load_save("3")
				await seconds(.6)
				check(step()=="ears/wen" and game.missions.doing("string"),"both jobs survive a second save",step())
			else:
				check(game.story.talks.yun.nodes.has("return_ship") and "return_peace" in game.story.talks.qing.open,"a running frontier can lead to the new crossing")
				check(game.missions.row("ears").steps[0].id=="wen","the order has its own mission")


func _home() -> void:
	await _start("string",6.)
	game.story.apply(["fact love.su","fact levy.jar.down","fact levy.spared"])
	check(await speak_to("qing",["Meng earned","Zhou’s wine","Write down","I’ll"]),"the two families",game.talking)
	check(game.state.know("qing.named") and step()=="string/case","Wu came home and the jar was broken",step())
	await do_errand()
	check("brass_case" in game.state.papers and game.state.know("pike.alive") and step()=="river_road/su","Pike's hand reaches the river",step())
	await speak_to("su",["I missed","I found a message","Which one","Clear a space"])
	check(game.state.know("su.reunion") and step()=="river_road/ink","a personal welcome comes before the seal",step())
	await do_errand()
	check("tea_bill" in game.state.papers and step()=="passage/yun","Su keeps the bill",step())
	await speak_to("yun",["Would he","Thank you","An empty","I’ll keep"])
	check(step()=="passage/fare" and not game.state.know("place.capital.open"),"Yun needs time to find a captain",step())
	await do_errand()
	check(step()=="passage/pier" and not game.state.know("place.capital.open") and game.missions.opens_in("passage")>0,"the ship comes in at dusk",step())
	var u: Dictionary = game.missions.step_of("passage").use[0]
	await put(game.spot(u.place,u.off))
	check(not use_named(u.label),"no morning boarding")
	game.wait_until(19.,false)
	await do_errand()
	check(step()=="green_flag/inn" and game.state.know("place.capital.open"),"the map and the destination agree", step())


func _ford() -> void:
	for example: Array in [["dead","levy.captain.dead","I’m sorry","Kou had","If they","qing.with"], ["beaten","levy.spared","That the men","I wanted","Write down","qing.named"], ["arrested","levy.left","I’ll tell","They left","If they","qing.with"],["arrested","levy.clear","I’ll tell","I won’t","Leave","qing.against"]]:
		await _start("string",6.)
		game.state.fates.wu = example[0]
		game.state.facts[example[1]]=true
		check(await speak_to("qing",example.slice(2,5)),"her father and the farm",example)
		check(game.state.know(example[5]) and step()=="string/case","different reports, same evidence", [example,step()])


func _city(start:String) -> void:
	await _start(start,10.0)
	game.story.apply(["fact lu.family", "fact lu.son", "fact bai.feng"] if start!="green_flag" else ["fact lu.family"])
	for i in 75:
		var now:=step()
		print("EAST ",now," ",game.page," at ",snappedf(game.state.hour,.01))
		if now=="thunder_master/in":break
		if not await _east_step(now):
			check(false,"unexpected stop in the capital", [now, game.page])
			return
		game.watch.forget_all()
		await seconds(.65)
		await turn_pages()
		await seconds(.45)
		if step()==now:
			check(false,"where it stopped", [now, game.page, game.state.hour,game.player.global_position, game.talking,game.guide.goal(),game.state.facts])
			return
	check(step()=="thunder_master/in" and game.state.know("lu.found"),"Lu's son is alive",step())
	check(game.state.know("lin.oars") and game.state.fates.get("lin","")=="warned","a witness has a boat")
	if start=="green_flag":
		check(game.state.know("ear.ping") and game.state.know("ear.qi") and game.state.know("ear.wen") and game.state.know("yan.met"),"complete chain of introductions")
		check(game.state.know("lu.mark") and game.state.know("lu.son") and game.state.know("bai.feng") and game.state.know("quay.tally"),"the discrepancy, the boy and the scale")


func _deadline() -> void:
	await _start("reader",21.4)
	game.story.apply(["paper arrest_order"])
	var date: int = game.state.day+3
	var sheet: String = game.story.papers.arrest_order.text
	check(sheet.contains("Day %d, at 01:00"%date),"Wen's dated copy",sheet)
	check(game.missions.time_left("reader")>51. and game.missions.time_left("reader")<52.,"the exact hour",game.state.later)
	game.wait_until(5.,false)
	await seconds(.5)
	game.save("3")
	game.load_save("3")
	await seconds(.7)
	check(game.story.papers.arrest_order.text==sheet and game.missions.time_left("reader")>43. and game.missions.time_left("reader")<44.1,"neither the date nor the countdown reset",game.state.later)
	game.state.pass_time(game.missions.time_left("reader")-.1)
	game._second()
	await seconds(.35)
	check(step()=="reader/lin","six minutes remaining",step())
	game.state.pass_time(.15)
	game._second()
	await seconds(.6)
	check(step()=="reader/hand" and game.state.fates.get("lin","")=="taken","the watch arrives exactly once",[step(),game.state.fates])
	await _start("teachers_box",19.)
	game.story.apply(["fate lin dead","fact wen.met"])
	await speak_to("wen")
	check(game.state.know("wen.angry") and game.regard.offers("wen").is_empty(),"Wen does not offer a date to her teacher's killer")
	await do_errand()
	await speak_to("wen")
	check(game.missions.done("teachers_box") and not game.state.has("coin") and not game.regard.visits.ready("wen"),"return the box without receiving the reward",step())

func _company() -> void:
	await _start("stage_lessons",11.)
	var s:RefCounted=game.state
	s.facts["feng.met"]=true
	s.facts["feng.told"]=true
	s.facts["move.flight"]=true
	s.give("sword",-int(s.bag.get("sword",0)))
	var spot:Vector3=game.ways.nearest(game.spot("opera_back",[-2,0,-2]))
	await do_errand()
	check(await until(func()->bool:return game.yard.topic=="hip",4.),"the wedding call", [step(),game.page])
	if game.yard.topic!="hip":return
	_beat("fire")
	await seconds(1.3)
	check(not s.know("move.throw") and game.yard.cue()[0]=="reload","a loose punch earns nothing")
	if not await learn_part("throw","HL"):return
	if not await learn_part("spin","LLLH"):return
	check(await until(func()->bool:return game.in_hand()=="sword",4.),"two prop swords")
	check(not s.has("sword") and not s.know("move.twin"),"no inventory grant for picking them up")
	await put(game.ways.nearest(spot+Vector3(0,0,15)))
	await seconds(.7)
	check(not game.yard.live() and game.in_hand()=="" and not game.fight.knows("twin") and s.know("move.spin"),"leaving keeps only the two earned moves",game.in_hand())
	await put(spot)
	check(await until(func()->bool:return game.in_hand()=="sword",4.),"borrow them again")
	var saved:Dictionary=game.packed().duplicate(true)
	game.begin(saved)
	game.open("")
	await seconds(1.5)
	s=game.state
	check(not s.has("sword") and game.yard.live() and game.brawls.fighters.size()==1 and not s.know("move.twin"),"reload cannot duplicate stage property or partners")
	if not await learn_part("twin","LLH"):return
	await seconds(2.)
	check(game.in_hand()=="" and not s.has("sword") and step()=="stage_lessons/back","return both props",step())
	await speak_to("feng")
	check(s.bag.get("sword",0)==2 and not s.has("coin") and step().begins_with("stage_part/"),"a pair on completion, no tuition",[step(),s.bag])

func _performance(start:String) -> void:
	await _start(start,13.5)
	game.story.apply(["fact lu.found","fact lu.son","paper owens_tag","paper brass_case","paper torn_webbing","fact ear.wen","fact ear.ping","fact ear.qi"])
	if start=="long_step":game.story.apply(["fact feng.met","fact feng.told","clothes silk"])
	for i in 36:
		var now:=step()
		print("THEATRE ",now," ",game.page," at ",snappedf(game.state.hour,.01))
		if now=="steward/look":break
		if not await _east_step(now):
			check(false,"unexpected stop", [now, game.page])
			return
		game.watch.forget_all()
		await seconds(.65)
		await turn_pages()
		await seconds(.45)
		if step()==now:
			check(false,"where it stopped", [now, game.page, game.state.hour,game.player.global_position, game.talking,game.guide.goal(),game.state.facts])
			return
	if start=="thunder_master":check(game.state.know("pike.tag") and game.state.know("pike.with"),"Danny’s tag reaches Pike")
	check(step()=="steward/look" and game.state.know("feng.clapped") and game.state.know("move.spin") and game.state.has("sword",2),"tickets honoured and the tower marked",step())
	check(not game.scenes.stages.has("play") and game.state.bag.get("coin",0)==15,"the company packs up and pays the Ghost", game.state.bag)

func _publish() -> void:
	await _start("steward",10.)
	game.story.apply(["fact yan.met","fact seen.cao","paper guild_book","paper cao_ledger","fact feng.clapped"])
	game.court.settle()
	await seconds(.75)
	var m:RefCounted = game.missions
	check(m.chosen("steward").get("id","")=="papers","both ledgers suggest the peaceful route",step())
	var yan:Node3D=game.court.who("yan")
	check(yan.visible and game.guide.target().at.distance_to(yan.global_position)<1.5,"find the runner by the well",game.guide.target())
	await speak_to("yan",["Match","Can you","Let me"])
	check(step()=="steward/cao" and not game.state.know("yan.copies"),"retain the originals and think")
	await speak_to("yan")
	check(step()=="steward/folio" and game.state.know("yan.copies") and not game.state.fates.has("cao"),"the testimony still needs to travel",step())
	if step()!="steward/folio":return
	await do_errand()
	if step()!="steward/copies":
		check(false,"reach the copyists",[step(),game.page])
		return
	var day:int=game.state.day+1
	check(game.state.missions.print_day==day and ("day %d" %day) in game.missions.now("steward").help,"one night to write",day)
	game.wait_until(5.94,false)
	await seconds(.8)
	game.save("3")
	game.load_save("3")
	await turn_pages()
	await seconds(.6)
	check(step()=="steward/copies" and not game.state.fates.has("cao") and game.state.missions.print_day==day,"the clerk works through the night across reload",step())
	game.wait_until(6.19,false)
	await seconds(.61)
	check(step()=="steward/well" and not game.state.fates.has("cao"),"the page still has to go up",[step(),game.state.later])
	if step()!="steward/well":return
	await do_errand()
	await seconds(1.)
	check(game.state.fates.get("cao")=="exposed" and game.state.know("copies.posted") and game.missions.done("steward"),"the public sees the page before the arrest",step())
