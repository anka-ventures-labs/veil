extends SceneTree
var game: Node3D
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var t := Time.get_ticks_msec()
	var scene: PackedScene = load("res://main.tscn")
	game = scene.instantiate()
	if game.get_script() == null or not game.has_method("begin"):
		print("FAIL main does not load")
		quit(1)
		return
	game.greybox = true
	game.testing = true
	root.add_child(game)
	print("up in ", Time.get_ticks_msec() - t)
	for i in 30: await physics_frame
	print(game.watch.guards.size(), " guards, ", game.crowd.people.size(), " people")
	quit(0)
