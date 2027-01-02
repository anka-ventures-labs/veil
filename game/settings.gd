extends RefCounted
## What the player set for this machine. Kept apart from campaigns.

const Dense := preload("res://addons/anka_world/display/panel.gd")
const Mobile := preload("res://game/mobile.gd")
const FILE := "user://settings.cfg"
const TIERS := ["Low", "Medium", "High", "Ultra"]
const BUSES := ["World", "Voices", "Interface"]
const LEVELS := {
	## How fast a watcher is sure of you, what a hit takes, how long
	## they look, and how many strike at the same time.
	"traveller": {"name": "Traveller", "sight": 0.65, "harm": 0.6, "patience": 0.7, "crowd": 1},
	"marksman": {"name": "Marksman", "sight": 1.0, "harm": 1.0, "patience": 1.0, "crowd": 1},
	"ghost": {"name": "Ghost", "sight": 1.4, "harm": 1.5, "patience": 1.4, "crowd": 2},
}

var values := {
	"quick": {}, "hud_size": 1.0, "subtitle_size": 1.0,
	"quality": "High", "scale": 1.0, "fov": 64.0, "sensitivity": 1.0, "scope_sensitivity": 1.0, "invert": false, "fullscreen": false,
	"Master": 0.9, "World": 1.0, "Voices": 1.0, "Interface": 0.8, "subtitles": true, "text": 1.0,
	"hold_aim": true, "hold_crouch": false, "hold_run": true, "shake": 1.0,
	"lessons": true, "strip": true, "minimap": true, "tracker": true, "trail": true, "beacon": true, "blood": true, "slow": true, "fight_light": true, "shockwave": true, "closeup": true, "fight_view": true,
	# Touch screens only. `touch_places` holds the buttons that were moved.
	"auto_scale": true, "touch_size": 1.0, "touch_clear": 0.0, "look_stick": true, "tap_use": true, "swipe": true, "aim_help": true, "buzz": true, "touch_places": {},
}
## What game/pace.gd found this phone can draw, never written to the file.
var _pace := 1.0
var _full := 1.0
## True once the player explicitly changed Quality, so existing phones
## upgraded to phone defaults do not stay stuck on an old default Medium/High.
var _quality_manual := false


func of(key: String) -> Variant:
	return values[key]


func change(key: String, value: Variant) -> void:
	values[key] = value
	if key == "quality": _quality_manual = true


func read(controls: GDScript) -> void:
	var file := ConfigFile.new()
	if file.load(FILE) != OK:
		# Phones start on Low to stay cool and steady; shared-memory laptops start on Medium.
		if Mobile.on(): values.quality = "Low"
		elif RenderingServer.get_video_adapter_type() != RenderingDevice.DEVICE_TYPE_DISCRETE_GPU: values.quality = "Medium"
		return
	for key: String in values: values[key] = file.get_value("settings", key, values[key])
	_quality_manual = bool(file.get_value("settings", "quality_manual", false))
	if Mobile.on() and not _quality_manual:
		values.quality = "Low"
	# Some older files contain Resource.changed (a Signal) instead of
	# a dictionary. Keep the other settings and restore playable defaults.
	var keys: Variant = file.get_value("settings", "keys", {})
	controls.take(keys if keys is Dictionary else {}, file.get_value("settings", "look_bindings", false))


func write(controls: GDScript) -> void:
	var file := ConfigFile.new()
	for key: String in values: file.set_value("settings", key, values[key])
	file.set_value("settings", "quality_manual", _quality_manual)
	file.set_value("settings", "keys", controls.saved_keys())
	file.set_value("settings", "look_bindings", true)
	file.save(FILE)


static func make_buses() -> void:
	for bus: String in BUSES:
		if AudioServer.get_bus_index(bus) >= 0: continue
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)


func apply(view: Viewport, world: Node) -> void:
	for bus: String in ["Master"] + BUSES:
		var i := AudioServer.get_bus_index(bus)
		if i < 0: continue
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(values[bus], 0.0001)))
		AudioServer.set_bus_mute(i, values[bus] <= 0.0)
	if world and world.has_method("set_quality"): world.set_quality(values.quality)
	if DisplayServer.get_name() == "headless": return
	var tier := TIERS.find(values.quality)
	var compatibility := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	# One drawn pixel a point on a dense screen, rebuilt to the panel's own.
	var device := RenderingServer.get_rendering_device()
	var metal := device != null and device.has_feature(RenderingDevice.SUPPORTS_METALFX_SPATIAL)
	var fine: float = Dense.plan(Dense._density(view), true, metal).scale if view is Window else 1.0
	var mobile := Mobile.on()
	# On dense phone screens keep the HUD at panel resolution. Limit only
	# the 3D buffer so mobile GPUs stay within frame and memory budgets.
	if view is Window and (mobile or preload("res://game/controls.gd").touch): fine = minf(fine, mobile_scale(view.size))
	var tier_scale: float = ([0.72, 0.78, 0.85, 0.92] if mobile else [0.75, 0.85, 0.92, 1.0])[tier]
	_full = clampf(values.scale * fine * tier_scale, 0.5, 1.0)
	view.scaling_3d_scale = _full * (_pace if values.auto_scale else 1.0)
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if compatibility or view.scaling_3d_scale > 0.99 else (Viewport.SCALING_3D_MODE_METALFX_SPATIAL if metal else Viewport.SCALING_3D_MODE_FSR)
	# Compatibility on desktop keeps MSAA 2x as its AA floor. On phones (high PPI
	# small screen), skipping MSAA below Ultra halves tile memory and resolves.
	view.msaa_3d = (Viewport.MSAA_DISABLED if tier < 3 else Viewport.MSAA_2X) if mobile else ([Viewport.MSAA_2X if compatibility else Viewport.MSAA_DISABLED, Viewport.MSAA_2X if compatibility else Viewport.MSAA_DISABLED, Viewport.MSAA_2X if compatibility else Viewport.MSAA_DISABLED, Viewport.MSAA_2X][tier])
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if compatibility else [Viewport.SCREEN_SPACE_AA_FXAA, Viewport.SCREEN_SPACE_AA_SMAA, Viewport.SCREEN_SPACE_AA_SMAA, Viewport.SCREEN_SPACE_AA_SMAA][tier]
	view.positional_shadow_atlas_size = 0 if mobile else [512, 1024, 1536, 2048][tier]
	# The engine measures this against the whole screen. A phone draws the world
	# smaller than that, and detail finer than its pixels is only work.
	view.mesh_lod_threshold = [5.5, 4.0, 2.5, 1.0][tier] / _full if mobile else [5.5, 3.8, 2.2, 1.0][tier]
	view.anisotropic_filtering_level = ([Viewport.ANISOTROPY_DISABLED, Viewport.ANISOTROPY_2X, Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_8X] if mobile else [Viewport.ANISOTROPY_2X, Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_8X, Viewport.ANISOTROPY_16X])[tier]
	RenderingServer.directional_shadow_atlas_set_size(([1024, 1024, 1536, 2048] if mobile else [1024, 2048, 3072, 4096])[tier], true)
	var shadow_q: int = ([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW,
		RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW] if mobile else [RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW,
		RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH])[tier]
	RenderingServer.directional_soft_shadow_filter_set_quality(shadow_q)
	RenderingServer.positional_soft_shadow_filter_set_quality(shadow_q)
	if not compatibility:
		RenderingServer.environment_set_ssao_quality([RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, RenderingServer.ENV_SSAO_QUALITY_LOW, RenderingServer.ENV_SSAO_QUALITY_MEDIUM][tier],
			true, 0.5, 2, 40.0, 200.0)
	if OS.has_feature("web"): return
	var want := Window.MODE_FULLSCREEN if values.fullscreen else Window.MODE_WINDOWED
	if view is Window and view.mode != want: view.mode = want


## Only the size of the 3D picture, without touching shadows or the window.
func pace(view: Viewport, share: float) -> void:
	_pace = share
	if view: view.scaling_3d_scale = _full * (share if values.auto_scale else 1.0)


func effective_scale() -> float:
	return _full * (_pace if values.auto_scale else 1.0)


static func mobile_scale(pixels: Vector2i) -> float:
	return clampf(sqrt(1440. * 810. / maxf(float(pixels.x) * pixels.y, 1.)), .5, 1.)
