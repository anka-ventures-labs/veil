extends "res://tests/game_campaign.gd"
## A new game, the old side ride, and leaving a lesson in progress.
const Saves := preload("res://game/saves.gd")

func play() -> void:
	await campaign()
	var old: Dictionary = game.packed().duplicate(true)
	old.version = 8
	old.state.version = 8
	var r: Node3D = game.riding
	var s: Node3D = r.steeds.front()
	await put(s.beside(-1.,1.))
	check(not r.independent() and not r.can_ride(s), "no riding before Lan")
	check(r.offers(game.player.global_position).is_empty() and r.hint().is_empty(), "no horse prompts by a real horse")
	r.take(s)
	await seconds(.8)
	check(not r.mounted() and not s.stolen and game.watch.calm(), "no theft, mount or fine")
	var close: Array = ["mount","ride","gallop","dismount","call","steal","drag","yard","saddle_fight","drive"]
	check(not close.any(r.lesson_allows), "no early riding tutorials")
	var at:Dictionary=old.duplicate(true)
	at.state.missions = {"at":{"two_of_you":1},"done":["warm_room"],"act":1,"told":1,"followed":"two_of_you"}
	game.begin(Saves.bring_up(at, game.State.VERSION))
	check(step()=="two_of_you/walk" and game.acts.mains(1).size()==15 and not game.acts.mains(1).has(game.missions.row("roll_call")),"keep a walk in progress and skip a missed introduction")
	# An older save before or after the stable follows the right path.
	at=old.duplicate(true)
	at.version=11
	at.state.version=11
	at.state.missions={"at":{"first_horse":5},"done":["warm_room","roll_call","two_of_you"],"act":1,"told":1,"followed":"first_horse"}
	game.begin(Saves.bring_up(at,game.State.VERSION))
	check(step()=="first_horse/call" and game.ford.modern() and game.acts.mains(1).size()==16 and game.missions.row("first_horse").then.has("begin bread_money"),"a rider still learning with Lan goes on to the food mission",step())
	at=old.duplicate(true)
	at.version=11
	at.state.version=11
	at.state.missions={"at":{"red_thread":0},"done":["warm_room","roll_call","two_of_you","first_horse"],"act":1,"told":1,"followed":"red_thread"}
	game.begin(Saves.bring_up(at,game.State.VERSION))
	check(not game.ford.modern() and game.acts.mains(1).size()==8 and game.missions.row("camp").act==2 and not game.acts.row(1).dossier.has("learned"),"existing story stays on the former route without changing the journal",step())
	check(game.save("1") and game.load_save("1") and not game.ford.modern() and game.acts.mains(1).size()==8,"a second load keeps the old story")
	at=old.duplicate(true)
	at.state.missions = {"at":{},"done":["warm_room","two_of_you"],"act":1,"told":1,"followed":"","next":"mountain_kept"}
	game.begin(Saves.bring_up(at, game.State.VERSION))
	check(step()=="mountain_kept/climb" and game.acts.mains(1).size()==4 and game.missions.row("first_horse").side,"old pending transition resumes once")
	check(not game.riding.independent(),"old non-rider still needs Lan")
	at=old.duplicate(true)
	at.state.missions = {"at":{"barrow":0,"first_horse":3},"done":["warm_room","two_of_you","mountain_kept","thunder"],"act":2,"told":2,"followed":"first_horse"}
	at.state.bag.coin=57
	at.state.facts["move.sweep"]=true
	at.state.facts["did.mounted"]=true
	for was:int in [0,1,2,3,4,5]:
		var copy:Dictionary=at.duplicate(true)
		copy.state.missions.at.first_horse=was
		var migrated:=Saves.bring_up(copy, game.State.VERSION)
		var expected:int=was+(2 if was>=3 else 0)
		check(migrated.state.missions.at.first_horse==expected and Saves.bring_up(migrated,game.State.VERSION).state.missions.at.first_horse==expected,"old step %d converts exactly once"%was)
	game.begin(Saves.bring_up(at,game.State.VERSION))
	check(step()=="first_horse/call" and game.acts.progress(1)==[4,4] and game.riding.independent(),"a returning rider keeps access and stays at the whistle",step())
	check(game.fight.knows("sweep") and game.state.bag.coin==57 and game.state.bonds==old.state.bonds and not "torn_webbing" in game.state.papers,"keep moves, coin and bonds without inventing a find")
	check(game.save("1") and game.load_save("1") and step()=="first_horse/call","read a converted save twice",step())
	at=old.duplicate(true)
	at.state.missions = {"at":{},"done":["warm_room","two_of_you","mountain_kept","thunder"],"act":3,"told":3,"followed":""}
	game.begin(Saves.bring_up(at,game.State.VERSION))
	check(game.riding.independent(),"a border campaign can keep riding")
	game.new_campaign("marksman")
	game.player.puppet=true
	check(game.acts.mains(1).size()==16 and not game.missions.row("first_horse").get("side",false),"start fresh after an old campaign")
	game.missions.begin("open_hand")
	await do_errand()
	await seconds(.5)
	check(game.yard.live(),"Wei arrives")
	if not game.yard.live():return
	var center:Vector3=game.player.global_position
	await put(center-Vector3(12,0,0))
	await seconds(.5)
	check(not game.yard.live() and game.brawls.fighters.is_empty() and not game.state.know("ford.combo"),"leave safely without credit")
	await put(center)
	await seconds(.5)
	check(game.yard.live() and game.brawls.fighters.size()==1,"come back without a duplicate")
	_beat("fire")
	await seconds(.2)
	_beat("reload")
	await until(func()->bool:return game.yard.topic=="guard",3.)
	var all:Dictionary=game.packed().duplicate(true)
	game.begin(all)
	game.open("")
	await seconds(1.)
	check(step()=="open_hand/cover" and game.yard.live() and game.brawls.fighters.size()==1,"resume in the middle of a lesson", [step(),game.yard.topic])
