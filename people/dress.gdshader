shader_type spatial;
render_mode cull_disabled;
// Clothes, hats, hair pieces and things in the hand: every stuff in one
// material, dyed for each person. UV is metres on the cloth. UV2.x is the dye
// slot + 16 * the stuff (order in people/make/weave.py), UV2.y a badge. On
// the vertices: R open sky, G distance from an edge (1 = 8 cm), B sway.
#include "light.gdshaderinc"

uniform sampler2DArray weave : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D badges : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// By stuff: metres a tile, roughness, fuzz, light let through
uniform vec4 stuffs[20];
// By stuff: strength of relief, metal, tint of the pattern, darkening in gaps
uniform vec4 habits[20];
global uniform vec4 veil_wind;
instance uniform vec4 dye_main = vec4(0.12, 0.16, 0.24, 1.0);
instance uniform vec4 dye_under = vec4(0.72, 0.68, 0.58, 1.0);
instance uniform vec4 dye_trim = vec4(0.05, 0.05, 0.08, 1.0);
instance uniform vec4 dye_sash = vec4(0.30, 0.07, 0.05, 1.0);
instance uniform vec4 dye_legs = vec4(0.25, 0.22, 0.17, 1.0);
instance uniform vec4 dye_shoe = vec4(0.02, 0.02, 0.022, 1.0);
instance uniform vec4 dye_metal = vec4(0.50, 0.49, 0.47, 1.0);
instance uniform vec4 dye_extra = vec4(0.20, 0.10, 0.05, 1.0);
instance uniform vec4 dye_skin = vec4(0.62, 0.44, 0.33, 1.0);
instance uniform vec4 dye_hair = vec4(0.028, 0.022, 0.02, 0.0);
instance uniform vec4 dye_hat = vec4(0.02, 0.02, 0.022, 1.0);
instance uniform vec4 dye_band = vec4(0.02, 0.02, 0.022, 1.0);
// x fading and wear, y dirt at the hem, z which badge, w seed
instance uniform vec4 worn = vec4(0.3, 0.3, 0.0, 0.0);
instance uniform float lit_paper = 0.0;

varying flat float code;
varying flat float mark;
varying vec3 rest_at;

void vertex() {
	code = UV2.x;
	mark = UV2.y;
	// Loose ends stir in the wind.
	vec3 w = (inverse(MODEL_MATRIX) * vec4(veil_wind.xyz, 0.0)).xyz;
	float t = TIME * 2.3 + worn.w * 7.0 + VERTEX.y * 5.0 + VERTEX.x * 3.0;
	VERTEX += (w * (0.010 + 0.012 * sin(t)) + NORMAL * 0.006 * sin(t * 1.7 + 1.0)) * COLOR.b * COLOR.b * veil_wind.w * 0.6;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	rest_at = VERTEX;
}

void fragment() {
	int stuff = int(floor(code / 16.0 + 0.01));
	int slot = int(code + 0.5) - stuff * 16;
	vec4 table = stuffs[stuff];
	vec4 habit = habits[stuff];
	vec4 dye = slot == 0 ? dye_main : slot == 1 ? dye_under : slot == 2 ? dye_trim : slot == 3 ? dye_sash : slot == 4 ? dye_legs : slot == 5 ? dye_shoe : slot == 6 ? dye_metal : slot == 7 ? dye_extra : slot == 8 ? dye_hat : dye_band;
	NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	vec3 n0 = NORMAL;
	bool is_hair = stuff == 16;
	bool is_skin = stuff == 17;
	bool is_badge = stuff == 19;

	// A frame along the cloth's own threads, from the pictures' slopes.
	vec3 px = dFdx(VERTEX), py = dFdy(VERTEX);
	vec2 ux = dFdx(UV), uy = dFdy(UV);
	vec3 ax = cross(py, n0), ay = cross(n0, px);
	vec3 t = ax * ux.x + ay * uy.x;
	vec3 b = ax * ux.y + ay * uy.y;
	float s = inversesqrt(max(max(dot(t, t), dot(b, b)), 1e-20));
	t *= s; b *= s;

	vec2 uv = UV / table.x + vec2(worn.w * 0.37, 0.0);
	if (is_badge) uv = UV * 0.28 / table.x;
	vec4 w = texture(weave, vec3(uv, float(stuff)));
	vec3 n = vec3(w.rg * 2.0 - 1.0, 0.0) * habit.x;
	NORMAL = normalize(n0 + t * n.x + b * n.y);
	float pattern = w.a;
	// Creases finer than the hung cloth can hold, along the fall of it.
	float crease = 0.5;
	bool pliant = stuff <= 4 || stuff == 14;
	if (pliant && fwidth(UV.x) < 0.012) {
		vec2 f = stuff == 14 ? vec2(15.0, 11.0) : vec2(13.0, 2.6);
		vec2 q = UV * f + vec2(worn.w * 3.0, 0.0);
		q.x += 1.6 * person_noise(UV * vec2(3.0, 2.2) + worn.w);
		float h0 = person_noise(q) + 0.45 * person_noise(q * 2.3 + 7.0);
		float hx = person_noise(q + vec2(0.12, 0.0)) + 0.45 * person_noise((q + vec2(0.12, 0.0)) * 2.3 + 7.0);
		float hy = person_noise(q + vec2(0.0, 0.12)) + 0.45 * person_noise((q + vec2(0.0, 0.12)) * 2.3 + 7.0);
		float much = (stuff == 4 ? 0.10 : stuff == 14 ? 0.60 : stuff == 3 ? 0.30 : 0.45) * smoothstep(0.25, 0.75, person_noise(UV * vec2(2.7, 2.1) + 3.0 + worn.w));
		NORMAL = normalize(NORMAL - (t * (hx - h0) * f.x / f.x + b * (hy - h0) * f.y / f.x) / 0.12 * much);
		crease = h0 / 1.45;
	}
	vec3 c = dye.rgb;
	float metal = habit.y;
	float rough = table.y;
	float fuzz = table.z;
	float skin = 0.0;
	float hair = 0.0;

	// Broad unevenness of dye and wear, never repeating with the weave.
	float broad = person_noise(UV * 3.1 + worn.w * 13.0) * 0.6 + person_noise(UV * 9.0 + worn.w * 5.0) * 0.4;
	float edge = 1.0 - smoothstep(0.0, 0.10, COLOR.g + (broad - 0.5) * 0.03);
	c *= 1.0 + (pattern - 0.5) * habit.z;
	if (stuff == 3) {        // damask: the pattern lies in the same colour, turned to the light
		c = mix(c * 0.95, c * 1.12 + 0.003, pattern);
		rough = mix(0.76, 0.58, pattern);
	} else if (stuff == 4) { // quilting
		c *= mix(0.55, 1.0, pattern);
	} else if (stuff == 5) { // studs through cloth
		c = mix(c, dye_metal.rgb, pattern);
		metal = pattern; rough = mix(rough, 0.36, pattern); fuzz *= 1.0 - pattern;
	} else if (stuff == 6) { // lames and their lacing
		c = mix(dye_trim.rgb * 0.7, dye_metal.rgb * mix(0.75, 1.05, broad), pattern);
		metal = pattern; rough = mix(0.85, 0.36 + 0.14 * broad, pattern);
	} else if (stuff == 13 || stuff == 15) {
		// Iron dulls and rusts in its pits; gilding rubs through on the edges.
		rough = mix(rough + 0.22, rough, smoothstep(0.25, 0.7, pattern));
		c *= mix(0.62, 1.0, smoothstep(0.2, 0.6, pattern));
		if (stuff == 15 && slot == 6) c = mix(c, dye_metal.rgb * vec3(1.05, 0.95, 0.75), 0.4);
	} else if (is_badge) {
		vec2 q = mark > 0.5 && mark < 1.5 ? vec2(0.0, 1.0) : vec2(mod(worn.z, 2.0), floor(worn.z / 2.0));
		vec3 pic = texture(badges, (clamp(UV, 0.004, 0.996) + q) * 0.5).rgb;
		c = pic * (1.0 + (pattern - 0.5) * 0.35);
		rough = 0.55;
	} else if (is_hair) {
		hair = 1.0;
		float g = dye_hair.a;
		c = slot == 0 ? mix(mix(dye_hair.rgb, vec3(0.13, 0.125, 0.12), g) * (0.55 + 1.3 * pattern), vec3(0.46, 0.44, 0.41), g * smoothstep(0.55 - g * 0.6, 1.05 - g * 0.2, pattern)) : dye.rgb * (0.45 + 0.9 * pattern);
		// Strands thin out toward their ends.
		if (COLOR.g < 0.98 && pattern + 0.10 < 1.0 - COLOR.g * 1.25) discard;
	} else if (is_skin) {
		skin = 1.0; metal = 0.0;
		c = mix(dye_skin.rgb * UV.y, mix(dye_hair.rgb, vec3(0.4), dye_hair.a * 0.8), clamp(UV.x, 0.0, 1.0));
		hair = clamp(UV.x, 0.0, 1.0); skin = 1.0 - hair;
		NORMAL = n0;
	} else if (stuff == 10 && COLOR.g < 2.0) { // gauze over black
		c *= mix(0.55, 1.0, pattern);
	}
	if (mark > 1.5 && mark < 2.5) {
		// A mantle pieced from patches, sewn in long and short fields.
		vec2 g = UV * vec2(7.5, 4.2);
		g.y += 0.4 * floor(mod(floor(g.x), 2.0));
		vec2 e = abs(fract(g) - 0.5) / vec2(7.5, 4.2);
		float seam = smoothstep(0.004, 0.0, min(0.5 / 7.5 - e.x, 0.5 / 4.2 - e.y) - 0.002);
		c = mix(c * (0.92 + 0.16 * person_hash(floor(g))), vec3(0.20, 0.13, 0.035), seam * 0.8);
	}
	if (mark > 8.5) {        // lantern paper
		float glow = lit_paper * (0.55 + 0.45 * smoothstep(1.1, 0.2, abs(n0.y)));
		EMISSION = vec3(1.0, 0.43, 0.13) * glow;
		c *= vec3(0.95, 0.82, 0.62);
	}
	if (skin + hair < 0.5) {
		float cloth = 1.0 - metal;
		// Sun and washing pale the shoulders and the folds that stand out.
		float up = clamp((INV_VIEW_MATRIX * vec4(n0, 0.0)).y, 0.0, 1.0);
		float grey = dot(c, vec3(0.3, 0.5, 0.2));
		c = mix(c, mix(vec3(grey), c, 0.72) * 1.28 + 0.008, clamp(worn.x * (0.35 * broad + 0.45 * up + 0.30 * edge), 0.0, 1.0) * cloth);
		// Hems drag through the street.
		float low = 1.0 - smoothstep(0.02, 0.42, rest_at.y + (broad - 0.5) * 0.35);
		float dirt = clamp(worn.y * (low * 0.95 + (slot == 1 || slot == 5 ? 1.4 * smoothstep(0.09, 0.0, rest_at.y) : 0.0) + edge * 0.35 + smoothstep(0.62, 0.9, broad) * 0.25), 0.0, 0.85);
		c = mix(c, vec3(0.150, 0.118, 0.082) * (0.7 + 0.6 * broad), dirt * 0.8 * mix(1.0, 0.5, metal));
		rough = mix(rough, 0.92, dirt * 0.8);
		if (!FRONT_FACING) c *= 0.8;
	}
	if (!is_skin) c *= mix(1.0, w.b, habit.w) * (pliant ? 0.88 + 0.24 * crease : 1.0);
	float reach = veil_wet * clamp(0.5 + (INV_VIEW_MATRIX * vec4(n0, 0.0)).y, 0.0, 1.0);
	c *= mix(1.0, 0.6, reach * (1.0 - metal));
	rough = mix(rough, min(rough, 0.42), reach);
	ALBEDO = max(c, 0.0);
	METALLIC = metal;
	ROUGHNESS = is_hair ? 0.5 : clamp(rough, 0.12, 1.0);
	SPECULAR = is_hair ? 0.3 : 0.38;

	flat_n = n0;
	strand = normalize(b + 1e-5);
	part = vec4(skin, hair, 0.0, clamp(1.0 - skin - hair, 0.0, 1.0));
	misc = vec4(COLOR.r, (pattern - 0.5) * 2.0, fuzz, table.w);
	wrap = vec3(0.24, 0.12, 0.07);
	LIGHT_VERTEX = VERTEX + n0 * 0.008;

	vec3 out_normal = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec2 env = anka_field_surface(place, out_normal);
	vec2 cover = anka_field_occlusion(env.x, env.y);
	AnkaBounce near = anka_bounce_at(place, out_normal);
	IRRADIANCE = vec4(anka_bounce_light(near, out_normal), near.weight);
	AO = mix(cover.x, 1.0, near.weight) * (is_skin ? mix(0.22, 1.0, smoothstep(0.0, 0.75, COLOR.r)) : mix(0.16, 1.0, COLOR.r) * mix(1.0, w.b, 0.6));
	AO_LIGHT_AFFECT = 0.30;
}
