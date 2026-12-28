extends "res://tests/game_campaign.gd"
## A save in the original city stays in that city. A save before Su
## inherits the whole new route. The test takes the nonviolent way.
const RIVER := ["barrow","teahouse","mei_debt","borrowed_coat","old_master","turning_gate","back_way","second_column","magistrate","haws","ledge","still_water","river_tally","knot","names","one_part","stamp","third_spear","strings","canal_walk","hua_pin","little_fish","measure","only_door"]


func play()->void:
	var pieces:=OS.get_cmdline_user_args()
	if "runner" in pieces or pieces.size()==0: await _runner()
	if "runner" in pieces: return
	if "old" in pieces or pieces.size()==0: await _older()
	if "old" in pieces:return
	if "lost" in pieces or pieces.size()==0: await _bereaved()
	if "lost" in pieces: return
	var key:="teahouse"
	for id: String in RIVER:
		if id in pieces:key=id
	await _start_city(key)
	for i in 120:
		var point:=step()
		var name:=point.get_slice("/",0)
		print("ROUTE ",point," ",game.page," h ",snappedf(game.state.hour,.01))
		if name=="only_door": break
		if name not in RIVER:break
		if not await _river_step(point):
			match point:
				"teahouse/su","teahouse/deal":await speak_to("su",["Both","I'm looking","Someone who's tired"])
				"second_column/ledger":game.read_paper("second_ledger")
				"second_column/wheel":await speak_to("su",["Where"])
				"magistrate/decide":game.story.apply(["fate shen exposed"])
				"magistrate/clear":await put(Vector3(38,0,0))
				"knot/porter":await speak_to("porter.porter")
				"knot/an":await speak_to("an")
				"knot/vega":
					game.wait_until(19.5,false)
					await seconds(1.)
					await speak_to("vega",["Hey, Doc"])
				"names/ear":
					game.wait_until(9.,false)
					await overhear("bed_counters")
				"names/list":game.read_paper("arrest_list")
				"names/qiao":await speak_to("qiao",["Your name","There is a boat"])
				"one_part/ear":await overhear("clerks_lime")
				"one_part/salt":game.read_paper("salt_sample")
				"one_part/sample":await do_errand()
		game.watch.forget_all()
		await seconds(.72)
		await turn_pages()
		await seconds(.4)
		if step()==point:
			check(false,"stalled in the city", [point,game.talking,game.page,game.state.missions.at,game.player.global_position,game.player.doing, game.guide.goal(),game.state.facts])
			return
	check(game.missions.doing("only_door"),"the case reaches Jin", step())
	if key=="teahouse":
		check(game.state.know("bao.receipt") and game.state.know("school.breath") and game.state.know("move.counter") and game.state.know("line.lock") and game.state.know("cloth.through"), "a way through even without a coin")
		check(game.state.know("river.tally") and game.state.know("an.free") and game.state.know("hua.told") and game.state.know("qing.met"),"Yun, An, Hua and Qing met before heading west")
		check(not game.state.know("love.lan") and not game.state.know("love.su"),"both walks work as friendships")


func _start_city(key:String,watch_steps:=Callable())->void:
	await fresh(10.)
	var row:Array=game.missions.rows.filter(func(r: Dictionary)->bool:return int(r.act)==2 and not r.get("side",false)).map(func(r: Dictionary)->String:return r.id)
	check(row==RIVER,"case order",row)
	await empty_streets()
	game.state.missions={"done":[],"at":{},"act":2,"told":2,"closed":[1],"followed":""}
	for q:Dictionary in game.missions.rows:
		if q.id==key:break
		if not q.get("side",false):game.state.missions.done.append(q.id)
	game.story.apply(["fact has.knife","fact tian.met","fact zhou.met","fact lan.met","fact lan.horse","fact ma.met","fact ma.order","fact levy.spared","fact levy.over","fact tian.after","fact ford.compared","bond lan 3","fear 40"])
	if RIVER.find(key)>=RIVER.find("borrowed_coat"):game.story.apply(["clothes watchman","fact su.met","fact su.deal"])
	if key=="turning_gate":game.story.apply(["fact hong.met","fact move.elbow"])
	if RIVER.find(key)>=RIVER.find("back_way"):game.story.apply(["give hook 1","fact hong.met","fact move.elbow","fact move.counter","fact move.sweep"])
	if RIVER.find(key)>=RIVER.find("haws"):game.story.apply(["fact shen.ledger","fact su.wheel","fate shen exposed"])
	if RIVER.find(key)>=RIVER.find("one_part"):game.story.apply(["fact an.met","fact an.sister","fact vega.met","fate qiao warned"])
	game.state.bag.coin=0
	if watch_steps.is_valid(): game.missions.stepped.connect(watch_steps)
	game.missions.begin(key)
	game.equip("")
	game.court.settle()
	game.watch.forget_all()
	await seconds(.65)
	await turn_pages()


func _runner() -> void:
	await fresh(11.)
	await empty_streets()
	await put(Vector3(0,0,40))
	var p: Node3D = game.player
	var guard := one_guard(Vector3(0,0,43))
	await seconds(.11)
	p.running = true
	game.disguise.weigh(game)
	check(game.disguise.verdict()==1, "a runner draws a glance in public", game.disguise.reasons)
	guard.hear(p.global_position, .9, "step")
	guard.hear(p.global_position, .9, "step")
	check(not guard.active(),"ordinary footsteps don't start a search",guard.mind)
	# Even if something else has put the watch on alert, running past
	# on a legal street isn't a reason to raise the alarm.
	guard.search_at(p.global_position, 25.)
	for i in 200: guard._look_for_player(.1)
	check(guard.meter < .68 and not game.watch.hunted(),"no arrest for going to the teahouse at a run",guard.meter)
	give_guns()
	game.equip("rifle")
	game.disguise.weigh(game)
	for i in 60: guard._look_for_player(.1)
	check(guard.mind==guard.Mind.HUNT,"the same guard sees a drawn rifle", [guard.meter,game.disguise.reasons])


func _older()->void:
	await fresh()
	var saves=preload("res://game/saves.gd")
	for started:bool in [true,false]:
		var snap:Dictionary=game.packed().duplicate(true)
		snap.version=12
		snap.state.version=12
		var first:Array=game.missions.rows.filter(func(r:Dictionary)->bool:return not r.get("side",false) and r.act==1).map(func(r:Dictionary)->String:return r.id)
		if started:first.append_array(["barrow","teahouse"])
		snap.state.missions={"done":first,"act":2,"told":2,"at":{"second_column":1,"mei_debt":1} if started else {"barrow":2},"closed":[1],"followed":"second_column" if started else "barrow"}
		var old:Dictionary=saves.bring_up(snap,game.State.VERSION)
		game.begin(old)
		await seconds(.45)
		check(game.missions.row("mei_debt").get("side",false)==started, "only ongoing cases keep optional debts")
		check(game.missions.row("teahouse").then[-1]==("begin second_column" if started else "begin mei_debt"),"next case is unambiguous")
		check(game.missions.row("borrowed_coat").is_empty()==started,"no impossible clothing mission retrofitted")
		if started:
			check(step()=="second_column/wheel","same place in ledger mission",step())
			check(game.regard.visits.paths.yun.after[0]=="magistrate","river woman's earlier gate retained")
			game.save("3")
			game.load_save("3")
			await seconds(.5)
			check(game.missions.row("mei_debt").get("side",false) and step()=="second_column/wheel","save that file again")



func _bereaved()->void:
	for pair:Array in [["lan","haws","ledge","still_water"],["su","strings","canal_walk","hua_pin"]]:
		var who:String=pair[0]
		await _start_city(pair[1])
		game.state.facts["ma.dead"]=true
		await seconds(.75)
		check(step()==pair[1]+"/give" and game.state.has(pair[1]),"a neighbour passes on Ma’s parcel",step())
		var before:int=game.state.bonds.get(who,0)
		game.state.facts[who+".dead"]=true
		for i in 9:
			game.missions.look()
		check(game.missions.doing(pair[3]) and not game.scenes.along.has(who), "losing "+who+" never requires walking with a ghost",step())
		check(game.state.bonds.get(who,0)==before,"no posthumous visits")
		await _start_city(pair[2])
		game.story.apply(["fact "+who+".asked"])
		game.missions.look()
		check(step()==pair[2]+"/walk" and game.scenes.along.has(who),"the companion left with Tang")
		game.story.apply(["fact "+who+".dead"])
		for i in 5:game.missions.look()
		check(game.missions.doing(pair[3]) and not game.scenes.along.has(who),"a walk can also be interrupted",step())
