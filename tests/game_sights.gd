extends "res://tests/game_lab.gd"
## A hit can delete an object after the ray was measured and before the
## next draw. Cover the exact lifetime boundary and exercise the whole range.

func play() -> void:
	await fresh(8.0)
	await empty_streets()
	var view: Node3D = game.view
	var body := StaticBody3D.new()
	var actor := Node3D.new()
	root.add_child(body)
	root.add_child(actor)
	body.set_meta("who", actor)
	var sample := {"collider":body, "position":Vector3.ZERO}
	view.aim = sample
	check(view.who_in_sight()==actor, "a living actor is identified")
	actor.queue_free()
	check(view.who_in_sight()==null, "the target is leaving")
	body.queue_free()
	check(view.who_in_sight()==null, "the shape is leaving")
	await seconds(.1)
	view.aim = sample
	check(view.who_in_sight()==null,"the scope tolerates the previous frame's freed collider")
	view.aim={}
	game.state.missions.at.clear()
	game.missions.begin("mountain_kept")
	game.missions.go("mountain_kept","zero")
	game.state.facts["has.rifle"] = true
	game.rifle.load_gun(5)
	await put(game.spot("hermitage", [0,0,-2.4]))
	await seconds(.48)
	check(game.guide.goal().kind=="go" and game.guide.objects().is_empty(),"point to the shooting position from the case")
	var at:Vector3=game.guide.goal().at
	if game.greybox:
		# The greybox represents the temple floor but not the forest.
		await put(at)
	else:
		check(await walk_to(at,false,1.2,12.),"the firing line is accessible on foot")
	await seconds(1.5)
	check(game.guide.goal().kind=="shoot" and game.guide.objects().size()==3 and game.guide.route.is_empty(),"three targets, no path over the cliff")
	if game.greybox: return
	for dx: int in [-1,0,1]:
		for dz: int in [-1,0,1]:
			var from:Vector3=Vector3(486.0+dx*1.42,65.62,-151.0+dz*1.42)
			for jar: Node3D in game.guide.objects():
				check(game.ray(from,jar.global_position+Vector3.UP*.21,1).get("collider")==jar,"a clear line to "+jar.get_meta("thing"),from)
	beat("slot4")
	await seconds(1.)
	beat("scope")
	await seconds(1.2)
	check(game.player.scoped,"magnified sight")
	for i in 3:
		if game.guide.objects().is_empty():break
		var target: Node3D=game.guide.objects()[0]
		var name_:String=target.get_meta("thing")
		aim_at(target.global_position+Vector3.UP*.23)
		await seconds(.72)
		check(game.view.aim.get("collider")==target, "reticle on "+name_,game.view.aim.get("position"))
		beat("fire")
		await seconds(1.55)
		check(game.state.know(name_+".down") and view.who_in_sight()==null, "the round broke "+name_)
	check(game.missions.step_of("mountain_kept").id=="radio" and game.rifle.gun.count()==2,"three rounds and straight on to the radio")


func beat(action:String) -> void:
	press(action)
	press(action,false)
