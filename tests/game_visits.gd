extends "res://tests/game_lab.gd"
## All the personal scenes, both responses, and the callback on the
## other side of a disk save. Exercise the real dialogue action and camera.
const GROUPS := {
	"": ["tian","lan","zhou","fen","zhen","mei","hua","yun","su","qing","geng","an","ma","hong","vega"],
	"border": ["roshan","nara","ning","hu"],
	"capital": ["yan","wen","feng","bai","ferryman","qi","pike"]
}


func play() -> void:
	var count := 0
	var lines: Array[String] = []
	for pick in 2:
		for region: String in GROUPS:
			land = region
			await fresh()
			var visits: RefCounted = game.regard.visits
			var names: Array = GROUPS[land]
			check(visits.paths.size() == 26 and game.regard.book.size() == 26, "the whole cast is covered")
			for id: String in names:
				var data: Dictionary = visits.paths[id]
				var gates := {}
				for m: String in data.after:
					gates[m] = true
					check(not game.missions.row(m).is_empty(), "%s knows %s" % [id,m])
				check(gates.size()==4 and data.topics.size()==4 and data.reply.size()==2, "%s has four different milestones" % id)
				game.state.facts[id + ".met"] = true
				game.state.bonds[id] = 10
				check(not visits.ready(id) and not visits.invitation(id) and not visits.propose(id), "points never skip the story for " + id)
			# A conversation is offered only after the shared job. Each
			# region gets a save after the second set of conversations.
			for chapter in 4:
				game.state.day += 1
				for id: String in names:
					var job: String = visits.paths[id].after[chapter]
					if not game.missions.done(job): game.state.missions.done.append(job)
				# Returning late, after another job in a different region.
				if chapter>0: game.state.missions.done.append(["","two_of_you","red_thread","chair"][chapter])
				for id: String in names:
					var who:Node3D = game.court.who(id)
					if not is_instance_valid(who): check(false, id + " missing"); continue
					var scene: String = visits.key(id, chapter)
					if not visits.ready(id):
						check(false, "cannot visit " + scene, game.regard.next(id))
						continue
					game.player.global_position = who.global_position + Vector3.RIGHT
					game.talking={"who":who,"name":who.title}
					var choices: Array = game.regard.offers(id)
					game.say_own(game.regard._greets(id),choices)
					check(not game.talking.say.is_empty() and choices[0].say==visits.topic(id, chapter), scene + " has its own invitation")
					game.choose(choices[0])
					if chapter==1:
						check(game.page=="talk" and game.choices().size()==3 and game.endings.is_empty(), scene+" waits for the answer")
						game.choose(game.choices()[2])
						check(game.endings.is_empty() and visits.ready(id), scene+" can wait")
						game.talking={"who":who,"name":who.title}
						game.say_own(game.regard._greets(id),choices)
						game.choose(choices[0])
						game.choose(game.choices()[pick])
					check(game.endings==[scene],scene+" queued exactly once")
					await seconds(.05)
					if game.cinema.id != scene:
						check(false, "wrong scene for " + scene, [game.page,game.cinema.id])
						return
					var shots:Array=game.cinema.book[scene].shots
					if chapter in [1,3]:
						var branch:Array=visits.paths[id].reply[pick]
						if chapter==1:
							check(shots[1].says==[["me",branch[0]]] and shots[2].says==[[id,branch[1]]], scene+" reacts to the line")
						else:
							check(shots.size()==5 and shots[3].says==[[id,branch[2]]] and branch[2] not in lines,scene+" remembers the answer")
							lines.append(branch[2])
					while game.cinema.id==scene: game.cinema._next_shot()
					check(game.state.know(scene) and not visits.ready(id) and not visits.invitation(id), scene+" is saved, no immediate second invitation")
					count += 1
				if chapter==1:
					check(game.save("1") and game.load_save("1"), "reload the answers in " + game.state.place)
					visits = game.regard.visits
					for id:String in names:
						check(game.state.regards[id].reply==pick and not visits.ready(id), "answer and day survived for " + id)
	check(count==208 and lines.size()==52, "both paths through 104 memories", [count, lines.size()])
	await specific()


func specific() -> void:
	land=""
	await fresh(19.5)
	game.state.facts["su.met"]=true
	game.state.facts["su.deal"]=true
	game.state.bonds.su=10
	game.state.missions.act=3
	game.state.missions.done=["barrow","teahouse","strings","magistrate","canal_walk"]
	game.missions.look()
	check(not game.missions.doing("last_table") and not game.regard.visits.invitation("su"),"the bridge alone is too soon")
	for i in 3:game.state.facts[game.regard.visits.key("su",i)]=true
	game.regard.visits.mark("su","visit")
	game.state.day += 5
	game.missions.look()
	check(not game.missions.doing("last_table"),"five mornings can't substitute for new work")
	game.state.missions.done.append("teahouse")
	game.missions.look()
	check(not game.missions.doing("last_table"),"doing the same job twice does not count")
	game.state.missions.done.append("held_letters")
	game.missions.look()
	check(game.missions.doing("last_table"), "Su Yin makes time at her own pace")
	var su:Node3D=game.court.who("su")
	game.talk(su)
	check(game.talking.node=="love_ask" and game.choices().size()==3,"an explicit choice after hours",game.talking.node)
	if game.talking.node=="love_ask":
		game.choose(game.choices()[2])
		game.speak("")
		check(game.state.know("su.friend") and not game.regard.loved("su"),"friendship stays open after an invitation")
	await fresh(6.0)
	game.state.fates.wu="persuaded"
	game.state.facts["qing.met"]=true
	game.state.bonds.qing=10
	game.state.missions.done=["measure","butts","nine_letters"]
	game.missions.begin("string")
	# The crossing is now a main mission. Read the Act IV card before
	# beginning the interview it introduces.
	await seconds(.14)
	for page in 12:
		if game.page != "tale": break
		game.turn_tale()
	game.talk(game.court.who("qing"))
	check(game.talking.node=="return_peace","Qing knows her father returned")
	for i in 3:
		if game.page=="talk" and game.choices().size()>0:game.choose(game.choices()[0])
	check(game.talking.node=="return_named" and not str(game.choices()).contains("Kiss"),"accountability is professional",game.talking.node)
	check(not game.regard.visits.invitation("qing") and not game.regard.loved("qing"),"the report is not a romance trigger")

	game.speak("")
	game.state.facts["qing.against"] = true
	game.state.missions.done.append("string")
	check(not game.regard.visits.ready("qing") and not game.regard.visits.invitation("qing"),"a signed accusation cannot lead to a private confession")
	game.state.facts["su.met"]=true
	game.state.facts["love.su"]=true
	game.state.facts["su.deal"]=true
	game.missions.begin("river_road")
	game.talk(game.court.who("su"))
	check(game.talking.node=="back_late" and not str(game.choices()).contains("Personal"),"urgent news before routine visits", game.talking.node)
	game.speak("")
	var coins:int=game.state.bag.get("coin",0)
	var started:float=game.state.hour
	game.regard._perk("su")
	check(game.state.bag.get("coin",0)==coins+5 and is_equal_approx(game.state.hour,started+1.0) and not game.regard._may("su","perk"),"a paid shift takes an hour, once a day")
	game.state.facts["nara.met"]=true
	game.state.facts["qi.met"]=true
	var rows:Array=game.ui.book._friends().map(func(row:Dictionary)->String:return row.id)
	check("su" in rows and "nara" in rows and "qi" in rows,"the People page remembers other provinces")
