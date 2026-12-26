extends "res://tests/game_views.gd"
## What a frame of the real game costs, crowd and all, at 1280 by 720.
##   tools/godot.sh --fixed-fps 60 --audio-driver Dummy --script res://tests/game_pace.gd -- OUT world [place=ID] [plain=METRES] [Low Medium High Ultra] [view ...]
## plain=0 draws no block of houses in its simple form, to see what those save.

const Places := preload("res://places/places.gd")
const Pace := preload("res://addons/anka_world/lab/pace.gd")
const PLACES := {"market": [Vector3(38, 0, 1), 0.5, 16.0], "market at night": [Vector3(38, 0, 1), 0.5, 18.6], "avenue": [Vector3(0, 0, 44), 0.0, 10.0],
	"roofs": [Vector3(74.5, 8, 0), 0.5, 15.0], "palace": [Vector3(-14, 0, -74), -0.1, 13.0], "canal": [Vector3(-30, 0, 98), -0.4, 16.0]}
## Elsewhere: where he stands, half turns, hour.
const ELSEWHERE := {"capital": {"avenue": [Vector3(1.5, 0, 88), 0.0, 10.0], "reeds roofs": [Vector3(-90, 6.8, 173), 0.25, 15.0], "harbour": [Vector3(-14, 0, 290), 0.5, 10.0], "west market": [Vector3(-93, 0, 88), 0.0, 10.0], "south wall": [Vector3(20, 10.1, 228), 0.0, 13.0], "hill": [Vector3(92, 21.7, 481.2), 0.08, 13.0]}}


func _play_views() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var tiers: Array = _only.filter(func(t: String) -> bool: return t in game.settings.TIERS)
	var place := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("place="): place = a.trim_prefix("place=")
		if a.begins_with("plain="): Places.row(place).plain_from = a.trim_prefix("plain=").to_float()
	var all: Dictionary = ELSEWHERE.get(place, PLACES)
	var some: Array = all.keys().filter(func(n: String) -> bool: return n.replace(" ", "_") in OS.get_cmdline_user_args())
	if place != "":
		await fresh(10.0)
		game.state.reached[place] = true
		await game.travel.go(place)
	for tier: String in tiers if tiers else ["Medium"]:
		game.settings.change("quality", tier)
		game.settings.apply(_screen, game.world)
		print("--- ", tier)
		for name_: String in some if some else all.keys():
			var at: Array = all[name_]
			if place == "": await fresh(at[2])
			else: game.wait_until(at[2], false)
			await put(at[0], at[1] * PI)
			game.player.pitch = -0.08
			await seconds(2.0)
			await shoot("pace_%s_%s" % [tier, name_.replace(" ", "_")], 25)
			var pace := await Pace.measure(self, Callable(), 40)
			print("%-16s mean %5.1f ms  p95 %5.1f  %.2f M triangles  %d draws  %d MB" % [name_, pace.mean, pace.p95,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576])


func _pages() -> void: pass
