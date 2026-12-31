shader_type spatial;
render_mode cull_disabled;
// Silk or paper over ribs with a flame inside, and the wood, cord and tassel
// that carry it, in one draw. Light through the paper is worked out from the
// flame: near and square to it the sheet is bright and pale, at the rim the
// light has crossed more dyed paper and comes out deep red.
//
// Paper has UV2.x = 100. There UV is (ribs round, 0 bottom to 1 top), UV2.y
// the bay's own number and COLOR.rgb the dye, coded as in made.gdshader. Everything else is as in
// world/surface.gdshader. CUSTOM0 = (weight in the wind, glow from the flame).
#include "res://props/part.gdshaderinc"
#include "res://props/made.gdshaderinc"

// 0 dark, 1 a tallow candle or oil wick at full burn.
uniform float lit = 1.0;
uniform float glow = 1.0;
uniform vec3 flame = vec3(1.0, 0.56, 0.21);
// Height of the wick and of the hook in the prop's own metres.
uniform float wick = 0.18;
uniform float hook = 0.6;
uniform float girth = 0.2;
uniform float swing = 1.0;
// How far in front of the origin it hangs, on a post.
uniform float out_ = 0.0;
global uniform vec4 veil_wind;
global uniform float veil_night;

varying vec3 inside;
varying vec3 eye_inside;
varying vec4 extra;
varying float beat;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float seed = fract(dot(root, vec3(0.731, 0.517, 0.913)));
	extra = CUSTOM0;
	// A lantern is a pendulum on its hook. The tassel follows late.
	float length_ = max(hook, 0.2);
	float rate = 0.5 * sqrt(9.8 / length_);
	float t = TIME * rate + seed * 40.0 - extra.x * 0.9;
	float gust = 0.35 + 0.65 * smoothstep(-0.2, 0.9, sin(TIME * 0.31 / max(veil_wind.w, 0.3) + dot(root.xz, vec2(0.11, 0.07))));
	float push = veil_wind.z * gust * swing;
	vec2 lean = veil_wind.xy * push * 0.10 + vec2(sin(t), cos(t * 0.83 + seed * 6.0)) * push * 0.045;
	float drop = VERTEX.y - hook;
	vec3 blow = (vec4(lean.x, 0.0, lean.y, 0.0) * MODEL_MATRIX).xyz;
	float fly = 1.0 + 1.6 * extra.x;
	vec3 v = VERTEX;
	v.xz -= blow.xz * drop * fly;
	inside = VERTEX - vec3(0.0, 0.0, out_);
	eye_inside = (inverse(MODEL_MATRIX) * INV_VIEW_MATRIX[3]).xyz - vec3(0.0, 0.0, out_);
	VERTEX = v;
	beat = 0.86 + 0.09 * sin(TIME * 7.3 + seed * 50.0) * sin(TIME * 2.9 + seed * 9.0) + 0.07 * sin(TIME * 1.1 + seed * 31.0);
	SURFACE_VERTEX
}

void fragment() {
	PART
	vec3 n = normalize(facing);
	if (UV2.x > 50.0) {
		if (!FRONT_FACING) { n = -n; }
		vec3 dye = COLOR.rgb * COLOR.rgb * 6.0;
		// Weave: fine warp and weft, thicker threads here and there.
		vec2 thread = vec2(UV.x * 34.0, UV.y * girth * 1300.0);
		float fine = surface_noise(thread * vec2(1.0, 0.13) + UV2.y * 17.0) * 0.5 + surface_noise(thread * vec2(0.13, 1.0) + 7.0) * 0.5;
		float broad = surface_cloud(vec2(UV.x * 0.9 + UV2.y * 3.7, UV.y * 4.0));
		float width_ = fwidth(UV.x);
		float bay = abs(fract(UV.x) - 0.5) * 2.0;
		float rib = smoothstep(0.86, 0.97, bay) * clamp(1.0 - width_ * 4.0, 0.25, 1.0);
		float age = smoothstep(0.46, 0.8, broad);
		vec3 toward = vec3(0.0, wick, 0.0) - inside;
		// The flame wanders a little, and with it the bright patch.
		toward.xz += vec2(sin(TIME * 1.7 + inside.x), cos(TIME * 1.3)) * girth * 0.05;
		float far = length(toward);
		vec3 to_flame = toward / far;
		vec3 view = normalize(inside - eye_inside);
		vec3 local_n = normalize(vec3(inside.x, (inside.y - wick) * 0.8, inside.z));
		float square_ = clamp(dot(-to_flame, local_n), 0.0, 1.0);
		float fall = girth * girth / (far * far);
		// Paper passes most light nearly straight on: a soft core around the flame.
		float ahead = max(dot(view, to_flame), 0.0);
		float core = 0.9 * pow(ahead, 26.0) + 0.7 * pow(ahead, 6.0);
		float bounced = 0.12;
		float slant = 1.0 / max(abs(dot(view, local_n)), 0.22);
		float thick = 1.05 + 0.32 * (slant - 1.0) + 0.6 * (fine - 0.5) + 0.8 * (broad - 0.5) + 0.35 * age;
		vec3 through = pow(max(dye, vec3(0.004)), vec3(clamp(thick, 0.45, 3.2)));
		// Between the threads some light comes past the dye, straight from the flame.
		through += dye.r * vec3(0.30, 0.17, 0.03) * core * (0.5 + fine) * (1.0 - 0.6 * age);
		float light = (fall * square_ * (0.28 + core) + bounced) * (1.0 - 0.86 * rib);
		// Soot under the top opening.
		light *= 1.0 - 0.45 * smoothstep(0.78, 1.0, UV.y);
		EMISSION = through * flame * light * glow * lit * beat;
		vec3 skin = dye * mix(vec3(0.62), vec3(0.5, 0.44, 0.4), age);
		skin *= 0.86 + 0.28 * fine;
		skin = mix(skin, skin * 0.45, rib * 0.8);
		float dust = smoothstep(0.35, 0.95, n.y) * (0.4 + 0.6 * broad);
		// The lamp that lights the street stands inside the paper. What it adds
		// here has been counted above.
		float own = 1.0 - 0.75 * min(lit, 1.0) * veil_night;
		ALBEDO = own * mix(skin, vec3(0.16, 0.12, 0.09), dust * 0.4);
		ROUGHNESS = 0.62 + 0.25 * fine;
		SPECULAR = 0.35;
		BACKLIGHT = dye * 0.5 * (1.0 - rib) * own * own;
		vec2 env = anka_field_surface(at, n);
		AO = min(anka_field_occlusion(env.x, env.y).x, 1.0) * COLOR.a;
		AO_LIGHT_AFFECT = 0.0;
	} else {
		Surface s = made_read(UV, UV2, COLOR, FRONT_FACING);
		ALBEDO = min(s.albedo, vec3(0.92));
		ROUGHNESS = s.roughness;
		METALLIC = s.metallic;
		SPECULAR = s.specular;
		NORMAL_MAP = s.normal;
		AO = s.open;
		AO_LIGHT_AFFECT = 0.0;
		EMISSION = s.albedo * flame * extra.y * lit * beat * 1.4;
	}
}
