extends "res://tests/game_campaign.gd"
## Campaign lessons exercised through the player's input path. Sparring
## must be safe, optional and teach a move only when it connects.

func play() -> void:
	await _temple()
	await _well()
	await _opera()
	await _earned()


func _setup(place:String, act:int, key:String, after:String) -> void:
	land=place
	await fresh(12.)
	await empty_streets()
	game.gossip.rows.clear()
	var done:Array = game.missions.rows.filter(func(m:Dictionary)->bool: return not m.get("side",false) and m.act<act).map(func(m:Dictionary)->String: return m.id)
	var mainline: bool = not game.missions.row(key).get("side",false)
	if mainline:
		for m: Dictionary in game.missions.rows:
			if m.id == key: break
			if m.act == act and not m.get("side",false): done.append(m.id)
	else: done.append(after)
	game.state.missions={"at":{}, "done":done, "act":act, "told":act, "followed":"", "closed":[]}
	game.state.bag.erase("coin")
	game.state.facts["has.knife"]=true
	game.court.settle()
	if mainline:
		var lead: Dictionary = game.missions.row(after)
		check("begin "+key in lead.get("then",[]), "predecessor leads into "+key, lead.get("then",[]))
		game.missions.lead_on(key)
	game.missions.look()
	check(game.missions.doing(key),key+" offered after "+after)
	game.missions.follow(key)
	game.equip("")
	await seconds(.45)


func _topic(name:String, wait:=3.) -> bool:
	var ok:=await until(func()->bool: return game.yard.live() and game.yard.topic==name, wait)
	check(ok, "live lesson "+name, [step(), game.page, game.yard.topic, game.fight.form, game.fight.landed_form, game.in_hand(),game.fight._keys])
	return ok


func _choice(text:String) -> bool:
	for c:Dictionary in game.choices():
		if c.say.begins_with(text):
			game.choose(c)
			return true
	return false


func _temple() -> void:
	part("Master Hong. An elbow he knows, a counter and sweep he does not.")
	await _setup("",2,"old_master","borrowed_coat")
	var f:Node=game.fight
	var y:RefCounted=game.yard
	var s:RefCounted=game.state
	check(not f.can_counter() and not f.trained("sweep") and not f.trained("palm") and not f.trained("flight"),"early campaign guard and grounded strikes")
	check(await speak_to("hong",["Men in","Mantis Elbow"]),"Hong shows a free stun",[step(),f.drill])
	for i in 3:
		_beat("fire")
		await seconds(.207)
		_beat("reload")
		await seconds(1.42)
	check(game.missions.done("old_master") and game.missions.doing("turning_gate"),"the first lesson offers the next")
	game.missions.follow("turning_gate")
	check(s.know("move.elbow") and f.drill.is_empty() and step()=="turning_gate/begin","three elbow combinations open the yard", [step(),f.drill])
	if step()!="turning_gate/begin":return
	check(not f.can_counter(), "the demonstration alone does not unlock a counter")
	await do_errand()
	if not await _topic("counter"):return
	var hp:float=s.health
	await seconds(3.35)
	check(not s.know("move.counter") and s.health==hp,"missing the teacher's blow costs nothing")
	if not await until(func()->bool: return is_instance_valid(f.cue),5.):
		check(false,"a readable counter cue", [y.partner.striking,f.able(), game.page])
		return
	_beat("counter")
	if not await _topic("sweep"):return
	check(f.can_counter() and s.know("move.counter"), "counter is retained at contact")
	_beat("reload")
	await seconds(.29)
	_beat("reload")
	check(await until(func()->bool:return game.missions.done("turning_gate"),3.),"two kicks become a sweep",[step(),f._keys,f.landed_form])
	await seconds(2.5)
	check(not y.live() and f.can_counter() and f.knows("sweep") and not f.knows("palm"),"only the temple moves remain")
	check(s.health==hp and not game.watch.hunted(), "Hong's yard is safe")
	check(game.missions.doing("back_way") and not game.missions.doing("still_water") and game.training.offers("hong").is_empty(),"Hong waits until the ridge visit before offering qigong")
	game.state.missions.at.clear()
	game.state.missions.done.append("ledge")
	game.missions.begin("still_water")
	check(game.missions.doing("still_water"),"breathing exercise offered in journal")
	game.missions.follow("still_water")
	var full:float=s.full()
	var master:Node3D=game.court.who("hong")
	await put(game.ways.nearest(master.global_position+Vector3(1,0,0)))
	game.talk(master)
	check(_choice("Teach me qigong") and _choice("Full Lake") and game.training.on(),"four breaths free even without a coin",game.page)
	if not game.training.on():return
	press("use")
	await seconds(1.2)
	check(master.held=="qi" and is_equal_approx(master.person._share,game.player.person._share),"Hong demonstrates the same breath")
	press("use",false)
	check(game.training.now.done==0,"one short breath is a retry")
	for i in 4:
		press("use")
		await seconds(3.)
		press("use",false)
		await seconds(2.75)
	check(s.full()==full+15. and s.health==s.full() and not game.training.on() and game.missions.done("still_water"),"active exercise earns permanent health",[step(),s.training])
	check(master.held!="qi" and game.training.master==null,"the teacher resumes his day")
	check(game.training._price(game.training.book[0])>0 and int(s.bag.get("coin",0))==0,"future lessons paid, no debt")



func _well() -> void:
	part("Sergeant Hu. Dropping a spear is different from taking it.")
	await _setup("border",3,"borrowed_steel","ning_chest")
	var f:Node=game.fight
	var y:RefCounted=game.yard
	var s:RefCounted=game.state
	var n:int=s.bag.get("spear",0)
	check(not f.trained("palm") and not f.trained("flight") and not f.can_counter(),"Hong is optional")
	await do_errand()
	if not await _topic("palm"):return
	var hp:float=s.health
	_beat("fire")
	await seconds(.20)
	_beat("fire")
	await seconds(.22)
	_beat("reload")
	if not await _topic("catch"):return
	check(s.know("move.palm") and not y.teaching("palm") and not f.knows("sweep"),"palm joins the repertoire")
	for i in 2:
		var ready:=await until(func()->bool:return not y.partner._bare and not f.busy() and y.partner.global_position.distance_to(game.player.global_position)<1.79,6.)
		check(ready,"Song brings his spear",[i,y.partner._bare,y.partner.person._prop, y.partner.global_position.distance_to(game.player.global_position)])
		if not ready:return
		_beat("takedown")
		var catchable:=await until(func()->bool: return f.snatch.ready(f),2.)
		check(catchable,"a real catch window after the grab",[f.form, f._keys, game.page, f._wait, f.snatch.left, y.partner.person._prop])
		if not catchable:return
		if i==0:
			await seconds(2.)
			check(not f.snatch.ready(f) and s.bag.get("spear",0)==n and y.topic=="catch","a missed catch grants no weapon")
		else:
			_beat("use")
			_beat("use")
	if not await _topic("point"):return
	check(game.in_hand()=="spear" and int(s.bag.get("spear",0))==n+1 and y.partner.up(),"take one spear without hurting Song")
	await seconds(.35)
	_beat("fire")
	check(await until(func()->bool:return game.missions.done("borrowed_steel"),3.),"strike with the captured weapon",[step(),f.form,f.landed_form])
	await seconds(2.5)
	check(not y.live() and game.in_hand()=="spear" and s.health==hp and s.bag.get("spear",0)==n+1 and not game.watch.hunted(),"the gift remains, there is no assault or injury",[game.in_hand(),game.watch.hunted(),s.bag])


func _opera() -> void:
	part("Sai Feng. The long step and the turn.")
	await _setup("capital",4,"long_step","curtain")
	var f:Node=game.fight
	var y:RefCounted=game.yard
	var s:RefCounted=game.state
	await do_errand()
	if not await _topic("flight"):return
	var dist:float=y.partner.global_position.distance_to(game.player.global_position)
	check(y.teaching("flight") and not s.know("move.flight") and dist>3.15 and not f.open(),"the first take starts apart",dist)
	var hp:float=s.health
	var saved:Dictionary=game.packed().duplicate(true)
	game.begin(saved)
	game.open("")
	await seconds(1.25)
	f=game.fight
	y=game.yard
	s=game.state
	check(y.live() and y.topic=="flight" and not s.know("move.flight") and game.brawls.fighters.size()==1,"reloading creates one pupil and grants no move")
	if not y.live():return
	_beat("fire")
	if not await _topic("finale"):return
	check(f.trained("flight") and s.know("move.flight"),"the flying kick has landed")
	check(await until(func()->bool:return is_instance_valid(f.open()),5.),"the acrobat steps back in",[step(),f.charge,y.partner.global_position.distance_to(game.player.global_position)])
	game.endings_too=true
	_beat("use")
	check(await until(func()->bool:return game.missions.done("long_step"),3.),"finish with a tornado",[step(),f.form,f.landed_form,game.page])
	check(y.live() and game.page=="", "let the landing play before the curtain call")
	check(await until(func()->bool:return game.page=="scene",4.),"a real closing film after the last move", game.page)
	check(not y.live() and game.cinema.id=="end_long_step","the acting cast takes over once",game.cinema.id)
	game.endings_too=false
	await turn_pages()
	check(not y.live() and f.trained("flight") and s.health==hp and not f.full() and not game.watch.hunted(),"no free finisher charge or health after rehearsal")


func _earned() -> void:
	await _setup("",2,"old_master","borrowed_coat")
	var s:RefCounted=game.state
	s.facts["hong.met"]=true
	s.facts["move.elbow"]=true
	s.training["body"]=1
	s.missions.at.erase("old_master")
	s.missions.done.append("old_master")
	s.facts["move.sweep"]=true
	var prev:Dictionary=game.packed().duplicate(true)
	prev.version=9
	prev.state.version=9
	var saves=preload("res://game/saves.gd")
	var old:Dictionary=saves.bring_up(prev,game.State.VERSION)
	game.begin(old)
	await seconds(1.)
	check(game.fight.can_counter() and game.fight.knows("sweep") and game.state.know("school.breath") and game.state.full()==game.State.FULL+15.,"a returning student keeps earned techniques and health")
	check(game.missions.doing("turning_gate") and not game.missions.doing("still_water"),"old campaign can spar with Bo without repeating qigong")

