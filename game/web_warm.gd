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
## Isolated light layer so the cutscene SpotLight3D warms only the temporary
## set-shader quads without triggering SPOT_LIGHT variants on city buildings.
const WARM_LAYER := 1 << 18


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
		mi.layers |= WARM_LAYER
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mi)
		mi.global_position = ahead + cam.global_basis.x * ((i - 5) * 0.28)
	# Also warm gear, plain StandardMaterial3D (opaque/emissive/alpha),
	# Label3D, SpotLight3D and glass.gdshader so the opening film cabin cut
	# compiles zero surprise shaders mid-shot.
	var std_mi := MeshInstance3D.new()
	std_mi.mesh = quad
	std_mi.material_override = SetProps.stuff(0.5, "paint", Color("9a7f59"))
	std_mi.layers |= WARM_LAYER
	std_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(std_mi)
	std_mi.global_position = ahead + Vector3.UP * 0.4
	for k in 3:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.2, 0.2, 0.2, 0.6 if k == 2 else 1.0)
		if k == 1:
			m.emission_enabled = true
			m.emission = Color("ffe9bd")
		elif k == 2:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var pmi := MeshInstance3D.new()
		pmi.mesh = quad
		pmi.material_override = m
		pmi.layers |= WARM_LAYER
		pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(pmi)
		pmi.global_position = ahead + Vector3.UP * 0.8 + cam.global_basis.x * ((k - 1) * 0.3)
	var lbl := SetProps.ink(holder, "00", Vector3.ZERO, "e5d3af", 0.08)
	lbl.layers |= WARM_LAYER
	lbl.global_position = ahead + Vector3.UP * 1.1
	var spot := SpotLight3D.new()
	spot.spot_range = 4.0
	spot.spot_angle = 45.0
	spot.light_energy = 1.5
	spot.light_cull_mask = WARM_LAYER
	holder.add_child(spot)
	spot.global_position = ahead + Vector3.UP * 1.5
	spot.rotation.x = -PI * 0.5
	var glass: MeshInstance3D = Film.pane(cam, game.settings.values.quality)
	await RenderingServer.frame_post_draw
	glass.free()
	holder.free()
	# Render one clean title overlook frame with evening lanterns settled.
	game.world.show_now(0.0)
	await RenderingServer.frame_post_draw
