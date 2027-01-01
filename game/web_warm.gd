extends RefCounted
## Extra WebGL2 shader and street-face warm-up for phones, run once under the
## boot loading screen before veilCityReady() so mid-play camera turns, dusk
## lanterns and the opening film link far fewer shaders.

const Mobile := preload("res://game/mobile.gd")
const Stock := preload("res://people/stock.gd")
const Film := preload("res://game/sets/film.gd")
const SetProps := preload("res://game/sets/props.gd")

const SET_SHADERS := [
	"res://game/sets/desert.gdshader",
	"res://game/sets/fort.gdshader",
	"res://game/sets/gear.gdshader",
	"res://game/sets/pane.gdshader",
	"res://game/sets/road_dust.gdshader",
	"res://game/sets/standard.gdshader",
	"res://game/sets/steam.gdshader",
	"res://game/sets/strata.gdshader",
	"res://game/sets/wall.gdshader",
	"res://game/sets/wall_far.gdshader",
]


static func warm(game: Node3D) -> void:
	if not Mobile.on() or DisplayServer.get_name() == "headless": return
	# 1. Pre-load the compact phone street face meshes & skin materials so
	#    civilians entering LOD 0 mid-walk never trigger sync XHR stalls.
	Stock.open()
	for head_id: String in Stock.MEN_PHONE + Stock.WOMEN_PHONE + Stock.OLD_PHONE + Stock.SHAVED_PHONE:
		Stock.mesh("head_" + head_id)
		Stock.skin(head_id)
	for dress_id: String in ["dress_towns", "dress_labour", "dress_guard", "dress_woman", "dress_ruqun"]:
		Stock.mesh(dress_id)
		Stock.mesh(dress_id + "_1")
	# 2. Warm the evening/lantern overlook + cutscene set shaders and film lens
	#    while the loading screen is still up, then free every temporary node.
	var holder := Node3D.new()
	game.add_child(holder)
	var cam: Camera3D = game.view
	var ahead: Vector3 = cam.global_position - cam.global_basis.z * 3.5
	var quad := QuadMesh.new()
	quad.size = Vector2(0.4, 0.4)
	var albedo: Resource = load("res://art/materials/albedo.webp")
	var relief: Resource = load("res://art/materials/relief.webp")
	for i in SET_SHADERS.size():
		var path: String = SET_SHADERS[i]
		if not ResourceLoader.exists(path): continue
		var sm := ShaderMaterial.new()
		sm.shader = load(path)
		if path.ends_with("desert.gdshader") or path.ends_with("fort.gdshader") or path.ends_with("strata.gdshader"):
			sm.set_shader_parameter("surface_albedo", albedo)
			sm.set_shader_parameter("surface_relief", relief)
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = sm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.global_position = ahead + cam.global_basis.x * ((i - 5) * 0.28)
		holder.add_child(mi)
	# Also warm StandardMaterial3D (used by convoy/Humvee interior & props) and
	# the film grading lens (glass.gdshader).
	var std_mi := MeshInstance3D.new()
	std_mi.mesh = quad
	std_mi.material_override = SetProps.stuff(0.5, "paint", Color("9a7f59"))
	std_mi.global_position = ahead + Vector3.UP * 0.4
	holder.add_child(std_mi)
	var glass: MeshInstance3D = Film.pane(cam, game.settings.values.quality)
	await RenderingServer.frame_post_draw
	glass.free()
	holder.free()
	# Render one clean title overlook frame with evening lanterns settled.
	game.world.show_now(0.0)
	await RenderingServer.frame_post_draw
