extends "res://tests/game_mastery.gd"
## A moving projectile, a real obstacle and player input. No target locks
## or point awards are simulated. Exercises run on the 60 Hz game clock.

func play() -> void:
	await _range()
	await _fire_lane()
	await _marksman()


func _signal(limit:=3.) -> bool:
	for tick in ceili(limit*60.):
		if game.bolts.can_slip():return true
		await physics_frame
	return false


func _range() -> void:
	part("Nara and the felt tips")
	await _setup("border",3,"reed_step","held_letters")
	check(not game.bolts.learned(),"no natural Reed Step")
	var hp:float=game.state.health
	await do_errand()
	var lesson:RefCounted=game.bolts.lesson
	var f:Node=game.fight
	check(await until(func()->bool:return lesson.live(),3.),"the archer walks out",[step(),game.page])
	if not lesson.live():return
	check(await _signal(4.),"cue during the flight",[lesson._phase,game.bolts.eta,game.player.global_position,game.page])
	await seconds(.67)
	check(game.state.health==hp and not game.state.know("range.first") and game.bolts.slips==0, "a padded shot, no injury or credit")
	_beat("jump")
	await seconds(.23)
	check(game.player.is_on_floor() and not f.busy() and not game.state.know("range.first"),"early press stays grounded")
	check(await _signal(5.),"take another try",[lesson._phase,game.bolts.eta])
	var start:Vector3=game.player.global_position
	_beat("jump")
	await seconds(.85)
	check(game.state.know("range.first") and not game.bolts.learned(),"one pass does not master it",[step(),lesson._phase,game.bolts.slips])
	check(start.distance_to(game.player.global_position)>.84,"feet cross the line",start.distance_to(game.player.global_position))
	check(f.charge==0 and f.flow==0,"cannot farm a full bar in a free lesson")
	var data:Dictionary=game.packed().duplicate(true)
	game.begin(data)
	game.open("")
	await seconds(1.)
	lesson=game.bolts.lesson
	check(lesson.live() and step()=="reed_step/read" and not game.bolts.learned(),"mid-lesson save resumes on the next bolt",[step(),game.page])
	var at:Vector3=game.player.global_position
	await put(at+Vector3.BACK*8.4)
	await seconds(.21)
	check(not lesson.live() and game.bolts._air.is_empty() and not game.bolts.can_slip() and not game.bolts.learned(),"walk away without leaving bolts or free powers")
	await put(at)
	check(await _signal(5.),"return and wait through the longer draw",[lesson._phase,game.bolts.eta,game.page])
	game.endings_too=true
	_beat("jump")
	check(await until(func()->bool:return game.missions.done("reed_step"),2.),"learn on the second real evasion", [step(),game.state.know("move.reed")])
	check(await until(func()->bool:return game.page=="scene",4.) and game.cinema.id=="end_reed_step" and not lesson.live(),"talk after landing",[game.cinema.id,game.page])
	game.endings_too=false
	await turn_pages()
	check(game.bolts.learned() and game.state.health==hp and not game.watch.hunted(),"safe lesson, skill saved")


func _launch(offset:Vector3,miss:=.0) -> void:
	var b:Node3D=game.bolts
	var aim:Vector3=game.player.chest()+Vector3.RIGHT*miss
	var from:Vector3=game.player.chest()+offset
	b.loose(null,from,aim,Vector3.ZERO)
	# Only remove dispersion, keep actual velocity and gravity.
	var duration:float=from.distance_to(aim)/b.SPEED
	b._air.back().v=(aim-from+Vector3.UP*4.9*duration*duration).normalized()*b.SPEED


func _fire_lane() -> void:
	part("Live shots")
	await _setup("border",3,"reed_step","held_letters")
	var f:Node=game.fight
	var b:Node3D=game.bolts
	var centre:Vector3=game.spot("herders",[-2,0,6])
	var line:=Vector3.BACK*17.
	await put(centre)
	await seconds(.48)
	var hp:float=game.state.health
	_launch(line)
	var warned:=await _signal(.61)
	check(not warned and game.state.health<hp,"early Tang has no guided dodge", [game.state.health,hp])
	game.state.facts["move.reed"]=true
	hp=game.state.health
	_launch(line,2.1)
	check(not await _signal(.53) and game.state.health==hp,"a bolt already missing never slows play")
	b.clear()
	var stop:=StaticBody3D.new()
	var collision:=CollisionShape3D.new()
	var wall:=BoxShape3D.new()
	wall.size=Vector3(2.,2.5,.24)
	collision.shape=wall
	stop.add_child(collision)
	game.add_child(stop)
	stop.global_position=game.player.chest()+line*.27
	await seconds(.18)
	_launch(line)
	check(not await _signal(.55) and game.state.health==hp and b._air.is_empty(),"cover along the path prevents an offer")
	stop.queue_free()
	await seconds(.22)
	_launch(line)
	check(await _signal(.75),"an incoming shot after earning it",[game.page,b.eta])
	if not b.can_slip():return
	game.testing=false
	for i in 12:game._reaction_time(1./60.)
	check(Engine.time_scale<.38,"a short read at release", Engine.time_scale)
	game.open("pause")
	check(Engine.time_scale==1.,"pause restores full rate")
	game.open("")
	game.testing=true
	var old:Vector3=game.player.global_position
	var next:int=f.charge
	game.player.yaw=0.
	game.player.wish=Vector2.RIGHT
	_beat("jump")
	game.player.wish=Vector2.ZERO
	check(not b.can_slip() and f._bolt_step and f._step_left>0. and b.slips==0,"Space commits one dodge, no early reward")
	_beat("jump")
	await seconds(.63)
	check(b.slips==1 and f.charge==next+1 and game.state.health==hp and game.player.global_position.distance_to(old)>.9,"sidestep under pressure and score once",[b.slips,game.state.health,f.charge,game.player.global_position.distance_to(old)])
	check(game.player.global_position.x>old.x+.84, "right input picks the right side",game.player.global_position-old)
	b.clear()
	await put(centre)
	await seconds(.82)
	hp=game.state.health
	# At 17 metres the lateral travel can legitimately clear both shafts.
	# Here both arrive before a single step can leave the old capsule.
	_launch(line*.158)
	_launch(line*.159)
	check(await _signal(.52),"two simultaneous projectiles can be distinguished")
	_beat("jump")
	await seconds(.61)
	check(game.state.health<hp and b.slips==2,"one slip does not turn into a shield",[game.state.health,hp,b.slips])
	b.clear()
	check(not b.can_slip() and not b.cue,"clearing the lane clears the cue")
	check(b.opening(18.) and not b.opening(16.),"two bowmen take turns")


func _marksman() -> void:
	part("Practice starts fully unlocked")
	game.practice("bolts",true)
	game.player.puppet=true
	await seconds(.31)
	var g:Node3D=game.watch.guards[0]
	check(g.ranged and game.in_hand()=="" and game.round_left()==1 and game.ring!=null,"one real crossbowman in the street", [g.ranged,game.in_hand(),g.away])
	var hp:float=game.state.health
	check(game.view.is_position_in_frustum(g.global_position+Vector3.UP),"the first bowman starts in shot",[game.player.yaw,g.global_position])
	var ok:=await _signal(6.)
	check(ok,"real guard, release and read",[g.mind,g.striking,g._reload,g.away,game.bolts.eta,game.player.global_position,g.global_position])
	if not ok:return
	_beat("jump")
	await seconds(.65)
	check(game.bolts.slips==1 and game.state.health==hp and game.fight.charge>0,"the same move works in practice")
	game.knocked(g, Vector3.RIGHT)
	await seconds(1.2)
	check(game.ring.beaten==1 and game.round_left()==1 and game.watch.guards.back().ranged,"a new archer joins without a reset")

