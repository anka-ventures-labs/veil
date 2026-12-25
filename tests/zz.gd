extends "res://tests/game_border.gd"
func play():
	await _come()
	var eye: Vector3 = game.perch("beacon_top").at + Vector3(0,1.6,0)
	print("EYE ", eye, " floor ", game.ray(eye, eye-Vector3(0,3,0),1).get("position"))
	for t in [Vector3(-168, 1.5, 26), Vector3(-200, 1.5, 0), Vector3(-150,10.5,0)]: 
		var h = game.ray(eye, t, 1); print("HIT ", h.get("position"), " ", h.get("normal"))
	for id in ["bluff","tower","camel"]:
		var pts = game.world.country.roads()[id].points
		var last = 0
		for i in pts.size():
			var a = Vector3(pts[i][0],pts[i][1],pts[i][2])
			var on = game.ways.nearest(a)
			if on.distance_to(a) > 0.7 or _gap(STREET, a) > 1.0: print("OFF ", id, " ", i, "/", pts.size(), " ", a, " ground ", game.world.country.height(a.x,a.z), " near ", on, " gap ", _gap(STREET,a)); last += 1
			if last > 6: break
