shader_type spatial;
render_mode cull_disabled;
// Dead leaves round the eye. Each lies until a gust takes it, skips along
// with the wind and turns over as it goes. Where a leaf leaves the square it
// comes in at the other side.
// INSTANCE_CUSTOM = (which of sixteen leaves, three random numbers).
#include "res://nature/wind.gdshaderinc"
#include "res://nature/span.gdshaderinc"
#include "res://addons/anka_world/environment/foliage.gdshaderinc"

uniform sampler2D sprig_albedo : source_color, repeat_disable, filter_linear_mipmap;
uniform vec4 cell;
uniform float room = 22.0;
// The eye over the ground: x, height of the ground, z.
uniform vec3 home;
// How much that ground rises toward +x and +z.
uniform vec2 lean = vec2(0.0);

varying vec3 at;
varying vec2 page;

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	vec3 seat = MODEL_MATRIX[3].xyz;
	// How far this one has been blown: a steady creep with surges in it.
	float pace = 6.2831853 / max(veil_wind.w * 4.0, 1.0);
	float phase = own.y * 1.4;
	float keen = own.z * own.z;
	float run = TIME * pace + phase;
	float gone = (run - 0.92 * sin(run)) / pace * keen * veil_wind.z * 2.2;
	float speed = (1.0 - 0.92 * cos(run)) * keen * veil_wind.z;
	vec2 to = veil_wind.xy + vec2(-veil_wind.y, veil_wind.x) * 0.35 * sin(gone * 0.7 + own.w * 6.3);
	vec2 spot = seat.xz + veil_wind.xy * gone + to * 0.2;
	// Fixed to the ground, wrapped about the eye.
	spot = mod(spot - home.xz + room, 2.0 * room) - room;
	float hop = abs(sin(gone * 2.6 + own.w * 6.3)) * min(speed, 0.8) * (0.10 + 0.5 * own.w * own.w);
	float roll = gone * (3.0 + 5.0 * own.w) * step(0.02, speed);
	float tilt = (0.12 + own.y * 0.5) * (1.0 - min(speed * 3.0, 1.0)) + roll;
	vec3 v = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz;
	vec3 axis = normalize(vec3(cos(own.w * 6.3 + gone), 0.0, sin(own.w * 6.3 + gone)));
	float c = cos(tilt), s = sin(tilt);
	mat3 spin = mat3(
		vec3(axis.x * axis.x * (1.0 - c) + c, axis.z * s, axis.x * axis.z * (1.0 - c)),
		vec3(-axis.z * s, c, axis.x * s),
		vec3(axis.x * axis.z * (1.0 - c), -axis.x * s, axis.z * axis.z * (1.0 - c) + c));
	v = spin * v;
	at = vec3(home.x + spot.x, home.y + dot(spot, lean) + 0.012 + 0.03 * abs(s) + hop, home.z + spot.y) + v;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
	NORMAL = normalize((vec4(spin * vec3(0.0, 1.0, 0.0), 0.0) * MODEL_MATRIX).xyz);
	vec2 which = vec2(mod(own.x, 4.0), floor(own.x / 4.0));
	page = cell.xy + (which + UV) * cell.zw * 0.25;
}

void fragment() {
	vec4 a = texture(sprig_albedo, page);
	if (a.a < 0.42) { discard; }
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	vec2 light = anka_foliage_light(at, 0.0, 0.8);
	ALBEDO = a.rgb;
	ROUGHNESS = 0.75;
	SPECULAR = 0.2;
	BACKLIGHT = a.rgb * 0.5;
	AO = light.x;
}
