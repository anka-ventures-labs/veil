extends "res://tests/game_campaign.gd"
const Lips:=preload("res://game/sets/lips.gd")
## Act V. Exercise the return, the two kinds of evidence, the gate and
## the decision in person. Late saves must keep their original steps.
const FIVE := ["cold_tea","receipts","witnesses","night_tea","empty_granary","chair","first_cart","last_cup","owens_letter","seed_return","supper","weather"]


func play() -> void:
	var keys := OS.get_cmdline_user_args()
	if not keys or "return" in keys: await _long_way("cold_tea")
	if "gate" in keys: await _long_way("night_tea")
	if "stitch" in keys: await _long_way("first_cart")
	if not keys or "cross" in keys: await _both()
	if not keys or "older" in keys: await _original_return()
	if not keys or "paths" in keys: await _absent()
	if not keys or "air" in keys: await _transmission()


func _start(key: String) -> void:
	land = ""
	await fresh(14.)
	await empty_streets()
	var prior: Array = []
	for m: Dictionary in game.missions.rows:
		if m.id == key: break
		if not m.get("side",false): prior.append(m.id)
	game.state.missions = {"done":prior, "act":5, "told":5, "at":{}, "followed":"", "closed":[1,2,3,4]}
	game.state.fates={"wu":"persuaded","lin":"warned","shen":"exposed","cao":"exposed","jin":"warned","qiao":"warned"}
	game.story.apply(["fact place.palace.open","fact has.knife","fact su.met","fact su.hand","fact su.deal","fact tian.met","fact tian.after","fact lan.met","fact zhou.fed","fact levy.over","fact levy.spared","fact lu.home","fact pike.tag","fact pike.with","paper owens_tag"])
	if "empty_granary" in prior: game.story.apply(["fact count.copied","paper granary_count","paper clan_letters","fact zhao.ill"])
	if "chair" in prior: game.state.fates.zhao="persuaded"
	if "seed_return" in prior: game.story.apply(["fact seed.sent","fact letter.sealed"])
	game.missions.begin(key)
	game.equip("")
	game.court.settle()
	await seconds(.7)
	await turn_pages()


func _long_way(first:String) -> void:
	await _start(first)
	var m:RefCounted=game.missions
	var order: Array = game.acts.mains(5).map(func(q:Dictionary)->String:return q.id)
	check(order==FIVE,"one return through the city and the farm",order)
	check(not m.doing("seed_return") and not m.doing("owens_letter"),"no grain or goodbyes before the audience")
	var prev:=""
	var seen: Array=[]
	for i in 54:
		var now:=step()
		print("RETURN ",now,"  at ",game.state.day," / %.2f"%game.state.hour)
		if now.is_empty() or now==prev:
			check(false,"stuck on "+now,[game.page,game.player.global_position,game.state.worn,game.watch.calm(),game.disguise.why,game.talking])
			return
		var id:=now.get_slice("/",0)
		if not id in seen:seen.append(id)
		prev=now
		if now=="weather/choose":break
		if now=="night_tea/bundle":
			check(not game.state.know("zhao.ill") and not game.missions.doing("chair"),"no watchword without the watch")
			check(not game.story.holds(game.story.papers.granary_count.when),"the ledger is out of reach before the gate")
		if now=="night_tea/pass":
			game.story.apply(["wear townsman"])
			await put(Vector3(0,0,-72))
			await seconds(.7)
			check(step()==now,"wearing the wrong coat cannot pass the lesson")
			game.story.apply(["wear servant"])
		if now=="supper/tian":check(game.state.know("seed.sent") and game.state.know("letter.sealed"),"letter and barrow before supper")
		if now=="weather/wait":
			var day:int=game.state.missions.call_day
			game.save("2")
			game.load_save("2")
			await seconds(.5)
			await turn_pages()
			var count: int=game.state.later.filter(func(r:Array)->bool:return r[1]=="fact storm.back").size()
			check(day==game.state.missions.call_day and count==1 and not game.state.know("storm.back"),"one dawn survives a save",[day,count])
		if not await _palace_step(now):check(false,"no step "+now);return
		game.watch.forget_all()
		await seconds(.7)
		await turn_pages()
		await seconds(.36)
	check(seen==order.slice(order.find(first)) and step()=="weather/choose","the two roads are open",seen)
	check(game.state.know("radio.reached") and game.state.day==game.state.missions.call_day and absf(game.state.hour-5.)<.42,"the call comes at first light or later")
	check(game.missions.doing("six_chests"),"the player can still follow the ship")


func _both() -> void:
	await _start("weather")
	var m:RefCounted=game.missions
	game.story.apply(["fact storm.back","fact storm.listen","fact radio.reached"])
	m.go("weather","choose")
	await seconds(.45)
	check(m.now("weather").get("free",false) and m.chosen("weather").is_empty() and game.guide.target().is_empty() and game.guide.goal().is_empty(),"no automatic vote for leaving")
	for i in 2:
		m=game.missions
		var route:String=["home","stay"][i]
		if i == 1: m.choose("weather", "home")
		check(m.chosen("weather").get("id","") == ("" if i == 0 else "home"), "the destination works with or without a different marker", m.chosen("weather"))
		var u:Dictionary=m.step_of("weather").use[i]
		await put(game.spot(u.place,[0,0,0]))
		check(use_named(u.label),"offer the actual destination "+route)
		await seconds(.35)
		check(game.page=="crossing" and not m.done("weather"),"confirmation first",game.page)
		game.ui.page.pages.back("crossing")
		await seconds(.45)
		check(game.page=="" and not m.done("weather"),"cancel leaves both roads open")
		game.endings_too=true
		check(use_named(u.label),"can choose again")
		await seconds(.28)
		game.missions.winter.confirm()
		check(m.done("weather") and game.state.know(["went.home","stayed"][i]),"make the choice "+route)
		check(game.endings==["end_weather_"+route,route],"the film and the epilogue",game.endings)
		game.save("auto")
		var items:Array[Dictionary]=[]
		game.ui.page.pages._title(items)
		check(items[0].label=="Before the last choice" and items[1].label=="Replay the ending","title distinguishes the save from a film",[items[0].label,items[1].label])
		game.endings_too=false
		items[0].act.call()
		await seconds(.5)
		check(step()=="weather/choose" and not game.state.know("went.home") and not game.state.know("stayed"),"a playable moment with both destinations",step())



func _original_return() -> void:
	var saves = preload("res://game/saves.gd")
	for version: int in [14,15]:
		for current:String in ["steward","receipts","weather"]:
			land = "capital" if current=="steward" else ""
			await fresh(10.)
			var snap: Dictionary = game.packed().duplicate(true)
			snap.version = version
			snap.state.version = version
			var prior: Array = game.missions.rows.filter(func(r: Dictionary)->bool:return r.act < 5 and not r.get("side",false) and r.id!="steward").map(func(r:Dictionary)->String:return r.id)
			var choice := current=="weather"
			if choice: prior.append_array(["steward","empty_granary","chair"])
			var at: Dictionary = {current: {"steward":0,"receipts":1,"weather":2}[current]}
			if current=="receipts": at.witnesses=0
			var m:Dictionary = {"done":prior,"act":5 if choice else 4,"told":5 if choice else 4,"at":at,"followed":current,"closed":[1,2,3,4] if choice else [1,2,3]}
			snap.state.missions = m
			var restored:Dictionary = saves.bring_up(snap,game.State.VERSION)
			game.begin(restored)
			await seconds(.54)
			var old:bool=current!="steward"
			var clue:=str(version)+" "+current
			check(game.state.missions.get("original_palace",false)==old and game.missions.row("receipts").get("side",false)==old,"a running case retains its status, "+clue)
			check(game.missions.rows.filter(func(a:Dictionary)->bool:return a.id=="receipts").size()==1 and game.missions.rows.filter(func(a:Dictionary)->bool:return a.id=="witnesses").size()==1,"no duplicate case "+clue)
			check(game.missions.row("steward").then[-1]==("begin empty_granary" if old else "begin cold_tea"),"the right path home "+clue)
			if not old:
				check(game.story.talks.su.nodes.has("winter_paper") and game.cinema.book.has("five_seconds") and game.missions.row("weather").steps[2].use[0].do==["do crossing home"],"an earlier capital still leads to the new finale")
			else:
				var want: String = "weather/choose" if choice else "receipts/print"
				check(step()==want and not game.cinema.book.has("five_seconds"),"keep the previous order "+clue,step())
				check(game.missions.doing("witnesses"),"the optional investigation remains open")
				game.save("3")
				game.load_save("3")
				await seconds(.64)
				check(step()==want and not game.missions.two_roads(),"no change at the next save "+clue,step())
				game.player.puppet = true
				game.missions.follow("witnesses")
				await do_errand()
				game.missions.choose("witnesses","burn")
				await do_errand()
				check(game.missions.done("witnesses") and game.state.know("ward.burned") and game.missions.doing(current),"close a side case without moving the original save marker "+clue)


func _absent() -> void:
	await _start("first_cart")
	var c:Node=game.cinema
	for branch: String in ["guest","friend","love","alone"]:
		if branch=="friend": game.story.apply(["fact su.friend"])
		if branch=="love": game.story.apply(["fact love.su"])
		if branch=="alone": game.story.apply(["fact su.dead"])
		check(c.ending("last_cup")==["end_last_cup_"+branch],"the right goodbye for "+branch,c.ending("last_cup"))
	check(c.ending("drivers")==["end_chair_grain"],"a public count",c.ending("drivers"))
	game.state.fates.zhao="dead"
	check(c.ending("drivers")==["end_cart_taken"] and c.ending("seed_return")==["end_seed_short"],"the number of sacks depends on the stores opening")
	game.story.apply(["fact claims.up","fact seed.sent","fact an.dead","fact ward.hidden"])
	check(c.ending("witnesses")==["end_witnesses_hidden_after"] and c.ending("first_cart")==["end_first_cart_drivers"],"the drivers remember the clerk and the novice")
	check(game.finish().any(func(t:String)->bool:return t.contains("one cart of seed")),"one cart for the whole village")
	game.story.apply(["fact zhou.dead","fact farm.broken","fact lan.dead","fact tian.dead"])
	check(c.ending("owens_letter")==["end_owens_alone"] and c.ending("seed_return")==["end_seed_alone"] and c.ending("supper")==["end_supper_after"],"no one is brought back for supper")
	game.state.fates.zhao="persuaded"
	check(c.ending("drivers")==["end_cart_spare"],"Xu can still find the red stitches")
	game.tales.assign(["stay"])
	game._next_tale()
	check(game.page=="tale" and game.telling.id=="stay_after","the wheel comes off at the mill")
	game.telling={}
	game.open("")


func _transmission() -> void:
	await _start("weather")
	var c: Node=game.cinema
	var performances:Dictionary=game.story.read("performances")
	var heard := {}
	for key:String in ["last_carrier","five_seconds","end_weather_stay"]:
		game.open("scene")
		c.play(key)
		var credits:Node=c._call
		var last: int=-1
		var hand := .0
		var moved := false
		var quiet := true
		var initial: float=game.world.hour
		for i in 3300:
			await physics_frame
			if c.id!=key: break
			var s: Dictionary=c.book[key].shots[c._shot]
			if c._shot!=last and s.has("voice") and c._line == 0:
				last=c._shot
				var track: Array=performances[s.voice]
				var path: String="res://game/sets/lines/%s.ogg"%str(s.voice)
				heard[s.voice]=true
				if ResourceLoader.exists(path):
					var clip: AudioStream=load(path)
					check(s.says.size()==1 and credits.speech.now.tag==s.says[0][0] and absf(track[0]-clip.get_length())<.04 and s.lead+track[-1].off<=s.time+.005 and absf(track[1].size()/60.-track[0])<.04 and track[2].size()==track[1].size(),"complete recording and performance "+s.voice)
				else:
					check(not FileAccess.file_exists(path) and not credits.speech.now.sounding,"silent speech "+str(s.voice))
					check(s.says.size()==1 and credits.speech.now.tag==s.says[0][0] and float(track[0])>=1.59 and s.lead+float(track[0])<=s.time+.005 and absf(track[1].size()/60.-float(track[0]))<.04 and track[2].size()==track[1].size(),"readable silent performance "+str(s.voice))
			if c._cast.has("dolan") and c._cast.dolan.node.visible: quiet=false
			if credits.person:
				if Lips.gap(credits.person)>.1: moved=true
				if credits._age>.54: hand=maxf(hand,credits.contact)
		check(c.id.is_empty() and not c._call and quiet and game.page=="","the air clears after "+key,[initial,game.world.hour])
		if key!="last_carrier" and DisplayServer.get_name()!="headless": check(hand<.052 and moved,"the mouth and handset move with Tang",hand)
	check(heard.size()==17,"all seventeen takes are in the film",heard.size())
	game.open("scene")
	c.play("five_seconds")
	await seconds(1.15)
	c.skip()
	check(c.id=="five_seconds","one stray key doesn't silence the call")
	c.skip()
	await seconds(.15)
	check(not c._call and c.id.is_empty() and not c._camera.current and game.page=="","skip releases cast, player and viewpoint")
