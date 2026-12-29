extends "res://tools/workshop/lead32.gd"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	app = args[0]
	Stock.open()
	for master in ["nell", "lucia"]:
		_save(_run(master), args[1].path_join(master + "_run.res"))
	quit()
