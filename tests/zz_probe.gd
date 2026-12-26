extends "res://tests/game_capital.gd"

func play() -> void:
	land = "capital"
	await fresh(10.0)
	await empty_streets()
	for id: String in ["ship_grain_004", "ship_river_002"]:
		var s: Dictionary = game.world.place(id)
		print(id, " ", s.at, " ", s.yaw)
		for z in range(-9, 10):
			var row := ""
			for x: float in [-2.2, -1.8, -1.4, -1.0, -0.6, -0.2, 0.2, 0.6, 1.0, 1.4, 1.8, 2.2]:
				var q: Vector3 = s.at + Basis(Vector3.UP, s.yaw) * Vector3(x, 0, z)
				var h: Dictionary = game.ray(q + Vector3(0, 3.4, 0), q - Vector3(0, 3.0, 0), 1)
				row += "%6.1f" % (h.position.y if h else -9.0)
			print("%3d " % z, row)
	for row: Array in [["wine_house", [3.4, 0, 8]], ["teahouse", [3.2, 0, 8]], ["teahouse", [-3.4, 0, 8.2]], ["drum_tower", [6.4, 0, 7.2]], ["drum_tower", [-6.5, 0, -8.5]], ["opera_back", [1.5, 0, 0.4]], ["censor_house", [2.4, 0.4, 1.4]], ["censor_house", [2.2, 0.4, -2.0]], ["steward_house", [-2.4, 0.6, 1.2]], ["hideout", [-3.4, 0, 5.6]], ["reeds_square", [-6, 0, 3]], ["steward_side_gate", [3.4, 0, 4.4]], ["archive", [-3.4, 1, -0.4]], ["archive", [4.6, 1, 0.3]], ["archive", [-6.2, 1, 0.3]], ["opera_east", [-4.6, 3.1, -0.4]], ["opera_east", [2.2, 3.1, 0]], ["steward_court", [0, 0, 1.4]], ["secretariat", [0, 0.6, 1.8]], ["steward_library", [0, 0.6, 1.4]], ["pier_e150", [0.4, 0, -4.6]], ["pier_019", [0.6, 0, 3.4]], ["ship_river_002", [4.6, 0, 9]], ["ship_river_002", [4.0, 0, -3]]]:
		var raw: Vector3 = game.world.place(row[0]).at + Basis(Vector3.UP, game.world.place(row[0]).yaw) * Vector3(row[1][0], row[1][1], row[1][2])
		var n: Vector3 = game.spot(row[0], row[1])
		print(row, " ", n.snappedf(0.1), " off ", snappedf(Vector2(raw.x - n.x, raw.z - n.z).length(), 0.1))
	passed = 1
