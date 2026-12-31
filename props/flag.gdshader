shader_type spatial;
render_mode cull_disabled;
// A flag that hangs by its pole and streams as far as veil_wind lifts it.
// The mesh is the cloth laid out; CUSTOM0.xy = metres from the pole and
// metres under the top edge, and everything else is worked out here.
#include "res://props/part.gdshaderinc"
#include "res://props/made.gdshaderinc"
global uniform vec4 veil_wind;

varying vec2 lie;

vec3 hang(vec2 c, vec2 to, float force, float t) {
	// The free corner falls when the wind drops: each metre out goes partly down.
	float fall = mix(1.18, 0.16, smoothstep(0.0, 0.9, force)) - 0.10 * c.y;
	float along = c.x * cos(fall), down = c.y + c.x * sin(fall) * (1.0 - 0.35 * c.y);
	float wave = sin(c.x * 11.0 - t * (3.0 + 5.0 * force) + c.y * 2.6) * 0.055 + sin(c.x * 23.0 - t * (5.0 + 8.0 * force) - c.y * 5.0) * 0.016;
	// Folds that stay when the air is still.
	float fold = sin(c.x * 26.0 + c.y * 3.0) * 0.030 * (1.0 - smoothstep(0.1, 0.7, force));
	float side = (wave * (0.25 + force) + fold) * smoothstep(0.0, 0.25, c.x);
	vec3 way = vec3(to.x, 0.0, to.y), off = vec3(-to.y, 0.0, to.x);
	return way * along + off * side - vec3(0.0, down, 0.0);
}

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float seed = fract(dot(root, vec3(0.731, 0.517, 0.913)));
	float gust = 0.45 + 0.55 * smoothstep(-0.4, 0.9, sin(TIME * 1.3 / max(veil_wind.w, 0.3) + dot(root.xz, vec2(0.11, 0.07))));
	float force = clamp(veil_wind.z * gust * 1.5, 0.0, 1.0);
	float turn = 0.35 * sin(TIME * 0.7 + seed * 6.3) * (1.0 - 0.6 * force);
	vec2 to = length(veil_wind.xy) > 0.01 ? normalize(veil_wind.xy) : vec2(1.0, 0.0);
	to = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * to;
	to = normalize((vec4(to.x, 0.0, to.y, 0.0) * MODEL_MATRIX).xz);
	lie = CUSTOM0.xy;
	vec3 top = vec3(0.034, VERTEX.y + lie.y, 0.0);
	float t = TIME + seed * 40.0;
	vec3 p = hang(lie, to, force, t);
	vec3 a = hang(lie + vec2(0.01, 0.0), to, force, t) - p, b = hang(lie + vec2(0.0, 0.01), to, force, t) - p;
	VERTEX = top + p;
	NORMAL = normalize(cross(b, a));
	TANGENT = normalize(a);
	BINORMAL = normalize(-b);
	SURFACE_VERTEX
}

void fragment() {
	PART
	Surface s = made_read(UV, UV2, COLOR, FRONT_FACING);
	// Hem, and threads gone along the free edge.
	if (lie.x > 0.50 && surface_noise(lie * vec2(90.0, 260.0)) + (lie.x - 0.50) * 3.4 > 0.93) { discard; }
	ALBEDO = min(s.albedo, vec3(0.9));
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	NORMAL_MAP = s.normal;
	BACKLIGHT = s.albedo * 0.55;
	AO = s.open;
	AO_LIGHT_AFFECT = 0.0;
}
