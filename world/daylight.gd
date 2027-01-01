extends Node3D
## Sun, moon, sky, air and weather over a town, on Atum World's light rig.
## Set `latitude` and `declination`, then call show_time() every frame.

const Rig := preload("res://addons/anka_world/lighting/light_rig.gd")
const Hills := preload("res://nature/hills.gd")
const Mobile := preload("res://game/mobile.gd")

# Loess plateau in early December. AERONET's Beijing and Xianghe winters have a
# clear-day optical depth of 0.1 to 0.2 at 500 nm; the evening inversion with
# its cooking smoke is the haze layer below.
const AIR := {
	"atmosphere": {"aerosol_depth": 0.2, "mie_anisotropy": 0.7, "stratosphere_depth": 0.02},
	"adaptation": 0.46,
	"glow_meter": 1.0,
	"twilight": 2,
	"night_meter": 2.0e-5,
	"cloud_amount": 0.55,
	"cloud_height": 2100.0,
	# An hour passes in a minute here. Cloud at sixty times its pace would
	# streak; this sits between the two clocks.
	"cloud_wind": Vector2(30.0, 12.0),
	"high_wind": Vector2(70.0, 26.0),
	"haze_extinction": 0.16,
	"haze_height": 0.3,
	"sun_disc": 26.0,
	# A night to find one's way in: an eye used to the dark reads the ground,
	# the walls and the ridge by the moon. By day none of this counts.
	"moon_sky": 0.14,
	"moon_direction": Vector3(-0.42, 0.66, 0.62),
	# A dull noon in winter has a tenth of the sun's light. A camera opens up to
	# it by a stop and more, and so does an eye.
	"overcast_gain": 2.5,
	"overcast_tint": Color(0.86, 0.92, 1.0),
	# Light off loess and grey brick.
	"bounce_day": Color("e6cda6"),
	"bounce_night": Color("8aa6de"),
	# The fill by day and by night: what is left in the shade of the moon.
	"bounce_energy": Vector2(0.3, 0.2),
}
const MOON := Color(0.56, 0.72, 1.0)
## Of a full moon in a clear sky.
const MOONLIGHT := 0.75

## What sets the air of one place off from AIR and forecast(), from its folder:
##   light {}   values of AIR, colours as "#rrggbb"
##   clear      share of the clouds that never come     dry  share of the rain
##   smoke      haze of fires, 1 as in a town           thin haze that never lifts
##   dust       0 to 1: how much sand the wind brings, on the hours it blows
var climate := {}
## How high the land stands before the sky toward a direction, in radians.
var ridge: Callable = Hills.skyline
var latitude := 37.2
var declination := -21.8
var rig := Rig.new()
var moon := DirectionalLight3D.new()
var environment: Environment
## Results, all 0 to 1.
var night := 0.0
## Lamps are lit from sunset and put out at sunrise.
var lamplight := 0.0
var cover := 0.0
var rain := 0.0
var haze := 0.0
var wet := 0.0
## How many stoves are lit: the morning meal and the evening one.
var stoves := 0.0
## Sand in the wind.
var blowing := 0.0

var _noise := FastNoiseLite.new()
var _sky_clock := 9.0
var _drawn_hour := -99.0
var _drawn_cover := -1.0
var _drawn_haze := -1.0
var _last_night_param := -1.0
var _last_wet_param := -1.0
static var _sky_textures: Array[Resource] = []


func setup() -> void:
	add_child(rig)
	var air := AIR.duplicate(true)
	for key: String in climate.get("light", {}):
		var value: Variant = climate.light[key]
		air[key] = Color(value) if value is String else ((air[key] as Dictionary).merged(value, true) if value is Dictionary else value)
	rig.setup(air)
	var low: Resource = load("res://art/sky/low.webp")
	var high: Resource = load("res://art/sky/high.webp")
	var overcast: Resource = load("res://art/sky/overcast.webp")
	if _sky_textures.is_empty() and OS.has_feature("web"):
		_sky_textures.assign([low, high, overcast])
	rig.set_clouds(low, high)
	rig.set_overcast(overcast, Vector3(0.5, 0.01538, 0.6268))
	environment = rig.environment
	if environment.sky:
		environment.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
		environment.sky.radiance_size = Sky.RADIANCE_SIZE_64
	var holder := WorldEnvironment.new()
	holder.environment = environment
	add_child(holder)
	var sun := rig.sun
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_blend_splits = false
	sun.directional_shadow_max_distance = 85.0
	sun.directional_shadow_split_1 = 0.22
	sun.directional_shadow_split_2 = 0.17
	sun.directional_shadow_split_3 = 0.42
	sun.shadow_normal_bias = 1.2
	sun.shadow_bias = 0.05
	sun.shadow_blur = 1.2
	moon.light_color = MOON
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_blend_splits = false
	moon.directional_shadow_max_distance = 65.0
	moon.shadow_normal_bias = 1.2
	moon.shadow_blur = 1.6
	moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	moon.light_specular = 0.6
	add_child(moon)
	moon.look_at_from_position(Vector3.ZERO, -(AIR.moon_direction as Vector3))
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	environment.fog_sun_scatter = 0.12
	environment.glow_enabled = true
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	environment.glow_hdr_threshold = 1.2
	environment.glow_bloom = 0.02
	environment.ssao_radius = 1.1
	environment.ssao_intensity = 1.7
	environment.ssao_power = 1.4
	environment.ssao_light_affect = 0.0
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 0.045
	_noise.seed = 11


## Cloud, rain and haze follow from the date alone, so a save needs no more
## than the hour. The first evening is always fair.
func forecast(days: float) -> Vector3:
	var hours := days * 24.0
	var wave := _noise.get_noise_1d(hours) * 0.5 + 0.5
	wave *= smoothstep(20.0, 34.0, hours)
	# The noise keeps within 0.3 and 0.7. An overcast hour in five, rain in one
	# of ten: the North China plain is drier, but this is a game about roofs.
	var clouds := smoothstep(0.5, 0.63, wave)
	var fall := smoothstep(0.645, 0.695, wave)
	var h := fposmod(hours, 24.0)
	# Smoke of the morning and evening fires lies under the inversion.
	var smoke := exp(-pow((h - 7.4) / 1.5, 2.0)) * 0.8 + exp(-pow((h - 17.8) / 1.7, 2.0)) * 0.55 + 0.14
	clouds *= 1.0 - float(climate.get("clear", 0.0))
	fall *= 1.0 - float(climate.get("dry", 0.0))
	smoke = smoke * float(climate.get("smoke", 1.0)) + float(climate.get("thin", 0.0))
	return Vector3(clouds, fall, clampf(smoke * (1.0 - fall), 0.0, 1.0))


## Sand that the wind carries, 0 to 1: a few hours of it every other day, most
## of it in the afternoon, when the ground has warmed.
func sand(days: float) -> float:
	var most: float = climate.get("dust", 0.0)
	if most <= 0.0: return 0.0
	var hours := days * 24.0
	var h := fposmod(hours, 24.0)
	var wave := _noise.get_noise_1d(hours * 1.3 + 900.0) * 0.5 + 0.5
	return most * clampf(smoothstep(0.5, 0.68, wave) * (0.35 + 0.65 * smoothstep(9.0, 13.0, h) * (1.0 - smoothstep(18.5, 21.0, h))) + 0.06, 0.0, 1.0)


## days: whole days and the part of one, from the midnight before the story.
func show_time(days: float, seconds: float, delta: float, local := 1.0) -> void:
	var hour := fposmod(days, 1.0) * 24.0
	var sky := forecast(days)
	cover = sky.x
	rain = sky.y
	haze = sky.z
	blowing = sand(days)
	haze = maxf(haze, blowing * 0.9)
	stoves = maxf(exp(-pow((hour - 6.9) / 1.0, 2.0)), exp(-pow((hour - 17.3) / 1.5, 2.0)))
	# Paving dries over an hour or two.
	wet = maxf(rain, move_toward(wet, rain, delta * 0.012))
	rig.sun_direction = Rig.Atmosphere.sun_direction(latitude, hour, declination)
	rig.cover = cover
	rig.haze = haze
	rig.time = seconds
	rig.local_level = local
	# The town loses the sun when the real ridges take it, not at the horizon.
	var high: float = ridge.call(rig.sun_direction)
	rig.sun_access = smoothstep(high - 0.004, high + 0.012, asin(clampf(rig.sun_direction.y, -1.0, 1.0)))
	rig.update_light()
	night = 1.0 - rig.day
	var moonlit := smoothstep(0.55, 1.0, night) * (1.0 - cover * 0.85)
	moon.visible = moonlit > 0.01 and rig.sun_energy < 0.01
	moon.light_energy = MOONLIGHT * moonlit
	environment.fog_density = 0.00035 + 0.0016 * haze + 0.004 * rain + 0.0045 * blowing
	if climate.has("dust"):
		# Lit sand hides what is behind it in its own colour, and not in the sky's.
		environment.fog_aerial_perspective = 1.0 - 0.45 * smoothstep(0.1, 0.7, blowing)
		var lit := (rig.sun_light() * 0.5 * maxf(rig.sun_direction.y + 0.1, 0.0) + rig.sky_light() * 0.9) * Vector3(0.62, 0.47, 0.32)
		environment.fog_light_color = Color(lit.x, lit.y, lit.z).linear_to_srgb()
	# Orange sun and lamps on blue sky light make violet paving on film. An eye
	# that has stood in it sees less of that.
	var dusk := exp(-pow((rad_to_deg(asin(rig.sun_direction.y)) - 1.0) / 4.0, 2.0))
	environment.adjustment_enabled = dusk > 0.01
	environment.adjustment_saturation = 1.0 - 0.3 * dusk
	environment.glow_intensity = lerpf(0.35, 0.7, night)
	lamplight = 1.0 - smoothstep(-0.05, 0.05, rig.sun_direction.y)
	if delta == 0.0 or absf(lamplight - _last_night_param) > 0.0005 or (lamplight == 0.0 and _last_night_param != 0.0) or (lamplight == 1.0 and _last_night_param != 1.0):
		_last_night_param = lamplight
		RenderingServer.global_shader_parameter_set("veil_night", lamplight)
	if delta == 0.0 or absf(wet - _last_wet_param) > 0.0005 or (wet == 0.0 and _last_wet_param != 0.0) or (wet == 1.0 and _last_wet_param != 1.0):
		_last_wet_param = wet
		RenderingServer.global_shader_parameter_set("veil_wet", wet)
	_sky_clock += delta
	var jumped := delta == 0.0 or absf(hour - _drawn_hour) > 0.05
	if environment.sky:
		# Rebuild in one frame on a time jump. Realtime forces a 256px map.
		environment.sky.process_mode = Sky.PROCESS_MODE_QUALITY if jumped else Sky.PROCESS_MODE_INCREMENTAL
	var sky_changed := absf(hour - _drawn_hour) > 0.008 or absf(cover - _drawn_cover) > 0.01 or absf(haze - _drawn_haze) > 0.01
	var mobile := Mobile.on()
	var sky_min := 8.0 if mobile else 2.0
	var sky_max := 16.0 if mobile else 4.0
	if jumped or (_sky_clock >= sky_min and sky_changed) or _sky_clock >= sky_max:
		_sky_clock = 0.0
		_drawn_hour = hour
		_drawn_cover = cover
		_drawn_haze = haze
		rig.update_sky()
		# What lies past the last hill: bare loess in the same light.
		var land := (rig.sun_light() * maxf(rig.sun_direction.y, 0.0) + rig.sky_light()) * Vector3(0.21, 0.17, 0.125)
		rig.sky_material.set_shader_parameter("anka_ground_radiance", land)
