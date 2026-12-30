shader_type spatial;
// The dry country one can walk: gravel plain, sand, red beds, and the trodden
// clay of a town and its roads. The same picture of heights as in
// country.gdshader moves the vertices, so every level stands on one land.
#include "res://world/surface_maps.gdshaderinc"

uniform highp sampler2D heights : filter_nearest, repeat_disable;
// Normal x and z, sky seen, bare rock.
uniform sampler2D land : filter_linear_mipmap_anisotropic, repeat_disable;
// Sand, clay, trodden, stones of the river.
uniform sampler2D cover : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D dusk_a : filter_linear, repeat_disable;
uniform sampler2D dusk_b : filter_linear, repeat_disable;
// As in country.gdshader, only unused cloud maps may reach shadow unit 13.
#include "res://nature/air.gdshaderinc"
#include "res://world/surface.gdshaderinc"
#include "res://world/loess.gdshaderinc"
#include "res://world/dry.gdshaderinc"

uniform vec2 corner;
uniform vec2 far_corner;
// Rammed earth, dried mud, leaves, rock, gravel.
uniform float lay[5];

varying flat vec3 eye;
varying vec4 east;
varying vec4 west;

void vertex() {
	vec2 q = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz - corner;
	VERTEX.y += texelFetch(heights, ivec2(q + 0.5), 0).r;
	SURFACE_VERTEX
	eye = MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	vec2 uv = (q + 0.5) / (far_corner - corner + 1.0);
	vec4 a = textureLod(dusk_a, uv, 0.0), b = textureLod(dusk_b, uv, 0.0);
	east = a * a * 1.2;
	west = b * b * 1.2;
}

float sunlit(vec3 to) {
	const float BEARING[8] = { 116.0, 125.0, 136.0, 152.0, 208.0, 224.0, 234.0, 243.0 };
	float bearing = mod(degrees(atan(to.x, -to.z)) + 360.0, 360.0);
	float line = bearing < 116.0 ? east.x : west.w;
	for (int k = 0; k < 7; k++) {
		if (bearing >= BEARING[k] && bearing < BEARING[k + 1]) {
			float a = k < 4 ? east[k] : west[k - 4], b = k < 3 ? east[k + 1] : west[k - 3];
			line = mix(a, b, (bearing - BEARING[k]) / (BEARING[k + 1] - BEARING[k]));
		}
	}
	return smoothstep(-0.02, 0.05, asin(clamp(to.y, -1.0, 1.0)) - line);
}

float grey(vec3 c) { return dot(c, vec3(0.3, 0.6, 0.1)); }

// Ripples run across the wind, a hand apart, and larger ones among them. x the
// height, yz the slope on the ground.
vec3 ripples(vec2 p, float grain) {
	const vec2 WIND = vec2(0.819, 0.574);
	float bend = (surface_cloud(p * 0.33) - 0.5) * 2.6 + (surface_cloud(p * 1.1 + 9.0) - 0.5) * 0.7;
	float a = dot(p, WIND), f = 6.2831853 / 0.145;
	float w = (a + bend * 0.16) * f;
	float near = 1.0 - smoothstep(0.012, 0.038, grain);
	// Steep on the lee side.
	float s = sin(w) + 0.35 * sin(2.0 * w + 0.9);
	float d = cos(w) + 0.70 * cos(2.0 * w + 0.9);
	float b = (a * 0.98 + bend * 0.9) * 6.2831853 / 2.3;
	float far = 1.0 - smoothstep(0.22, 0.8, grain);
	return vec3(s * near, WIND * (d * 0.34 * near + cos(b) * 0.10 * far));
}

void fragment() {
	vec2 p = at.xz;
	vec2 dx = dFdx(p), dy = dFdy(p);
	vec2 uv = (p - corner + 0.5) / (far_corner - corner + 1.0);
	vec4 a = texture(land, uv);
	vec4 c = texture(cover, uv);
	float grain = max(length(dFdx(at)), length(dFdy(at)));
	vec3 n = vec3(a.r * 2.0 - 1.0, 0.0, a.g * 2.0 - 1.0);
	n.y = sqrt(max(1.0 - dot(n, n), 0.02));
	float steep = length(n.xz) / n.y;
	vec3 side = cross(dFdx(at), dFdy(at));
	float upright = length(side.xz) / max(abs(side.y), 1e-5 + 0.05 * length(side));
	vec2 down = n.xz / max(length(n.xz), 1e-3);
	float broad = surface_cloud(p * 0.11 + 5.0);
	float mid = surface_cloud(p * 0.13 + 11.0);
	float fine = surface_cloud(p * 1.3);
	float specks = surface_noise(p * 6.0);
	float wide = surface_cloud(p * 0.021 + 3.0);

	// The skin of the plain: small dark stones pressed into silt.
	Lay path = lay_read(lay[4], p * 0.83, dx * 0.83, dy * 0.83);
	Lay mud = lay_read(lay[1], p * 0.7 + 3.0, dx * 0.7, dy * 0.7);
	float pebble = smoothstep(0.42, 0.7, path.relief.a * 0.7 + fine * 0.35);
	float stony = smoothstep(0.22, 0.60, wide * 0.55 + mid * 0.45);
	vec3 albedo = mix(DRY_CLAY * grey(mud.albedo) / 0.170, DRY_STONES * grey(path.albedo) / 0.190 * mix(vec3(1.0), vec3(1.25, 0.96, 0.78), step(0.72, surface_noise(p * 2.7)) * (1.0 - smoothstep(0.01, 0.05, grain))), pebble * mix(0.35, 0.9, stony));
	albedo = mix(albedo, mix(DRY_CLAY, DRY_STONES, 0.45 + 0.40 * stony), smoothstep(0.05, 0.3, grain) * 0.75);
	albedo *= mix(0.78, 1.02, wide) * mix(0.93, 1.07, mid);
	vec3 bump = vec3(path.relief.x * 2.0 - 1.0, 0.0, 1.0 - path.relief.y * 2.0) * 0.8;
	float roughness = 0.93, hollow = mix(path.relief.a, 1.0, 0.4);

	// Clay where water has stood: paler, cracked.
	float pan = smoothstep(0.45, 0.8, c.g + (mid - 0.5) * 0.5);
	if (pan > 0.005) {
		Lay crack = lay_read(lay[1], p * 1.7, dx * 1.7, dy * 1.7);
		albedo = mix(albedo, DRY_CLAY * 1.12 * grey(crack.albedo) / 0.170, pan * 0.40);
		bump = mix(bump, vec3(crack.relief.x * 2.0 - 1.0, 0.0, 1.0 - crack.relief.y * 2.0), pan);
	}

	// The bed of the river: washed stones, grey and round.
	if (c.a > 0.03) {
		Lay big = lay_read(lay[4], p * 0.31 + 5.0, dx * 0.31, dy * 0.31);
		// The banks are clay, cut upright. Stones lie on the bed.
		float w = smoothstep(0.3, 0.65, c.a + (fine - 0.5) * 0.5) * (1.0 - smoothstep(0.22, 0.5, steep));
		vec3 stones = vec3(0.205, 0.192, 0.172) * grey(mix(big.albedo, path.albedo, 0.4)) / 0.190 * mix(0.8, 1.15, specks);
		albedo = mix(albedo, mix(stones, DRY_SAND * 0.8, smoothstep(0.55, 0.75, mid) * 0.8), w);
		bump = mix(bump, vec3(big.relief.x * 2.0 - 1.0, 0.0, 1.0 - big.relief.y * 2.0) * 1.3, w);
		hollow = mix(hollow, big.relief.a, w);
	}

	// Feet, hooves and wheels: dust, and two ruts where a road is.
	float trod = smoothstep(0.30, 0.62, c.b + (fine - 0.5) * 0.35 + (mid - 0.5) * 0.2);
	if (trod > 0.005) {
		Lay bare = loess(lay[0], lay[1], p, dx, dy, broad);
		vec3 dust = mix(DRY_CLAY, vec3(grey(DRY_CLAY)), 0.18) * 1.04 * grey(bare.albedo) / 0.135 * mix(0.9, 1.1, wide);
		// Darker where beasts have stood and water was thrown, with chaff and small stones trodden in.
		float stale = smoothstep(0.46, 0.68, surface_cloud(p * 0.075 + 51.0) * 0.6 + broad * 0.4);
		dust *= mix(vec3(1.0), vec3(0.70, 0.67, 0.64), stale * 0.8);
		dust = mix(dust, DRY_STONES * grey(path.albedo) / 0.190 * 1.15, pebble * 0.45 * (1.0 - smoothstep(0.02, 0.1, grain)) * smoothstep(0.4, 0.6, mid));
		dust = mix(dust, vec3(0.42, 0.33, 0.17), smoothstep(0.70, 0.80, surface_noise(p * 11.0)) * smoothstep(0.52, 0.66, surface_cloud(p * 0.19 + 70.0)) * 0.35 * (1.0 - smoothstep(0.01, 0.05, grain)));
		albedo = mix(albedo, dust, trod);
		bump = mix(bump, vec3(bare.relief.x * 2.0 - 1.0, 0.0, 1.0 - bare.relief.y * 2.0), trod);
	}

	// Sand, thin in the lee of every stone and deep on the dunes.
	float deep = smoothstep(0.30, 0.75, c.r + (mid - 0.5) * 0.35 + (fine - 0.5) * 0.25 - (path.relief.a - 0.6) * 0.35 * (1.0 - smoothstep(0.7, 0.95, c.r))) * (1.0 - trod * 0.8);
	vec3 sand = DRY_SAND * mix(0.90, 1.08, wide) * mix(0.94, 1.06, specks);
	if (deep > 0.01) {
		vec3 r = ripples(p, grain);
		// None on a slip face, where it is still running down.
		float still = (1.0 - smoothstep(0.42, 0.56, steep)) * smoothstep(0.45, 0.85, c.r);
		albedo = mix(albedo, sand * (1.0 + 0.07 * r.x * still), deep);
		bump = mix(bump, vec3(r.y, 0.0, r.z) * still, deep);
		hollow = mix(hollow, 1.0, deep);
		roughness = mix(roughness, 0.88, deep);
	}

	// Red beds, where the ground is rock or too steep for anything to lie.
	float rock = smoothstep(0.30, 0.70, a.a + (mid - 0.5) * 0.5 + smoothstep(0.9, 1.6, upright) * 0.6 - deep * 0.5);
	rock *= smoothstep(0.20, 0.45, max(steep, upright * 0.8) + (fine - 0.5) * 0.2);
	if (rock > 0.01) {
		float along = dot(p, vec2(-down.y, down.x));
		vec3 stone = dry_beds(at, along, grain);
		Lay face_ = lay_read(lay[3], vec2(along, at.y) * 0.9, vec2(dot(dx, vec2(-down.y, down.x)), dFdx(at.y)) * 0.9, vec2(dot(dy, vec2(-down.y, down.x)), dFdy(at.y)) * 0.9);
		float gully = surface_cloud(vec2(along * 0.32, at.y * 0.05) + 12.0);
		stone *= clamp(grey(face_.albedo) / 0.205, 0.5, 1.5) * mix(0.66, 1.16, gully);
		stone = mix(stone, sand * 0.85, smoothstep(0.80, 0.94, n.y + (fine - 0.5) * 0.2) * 0.6);
		albedo = mix(albedo, stone, rock);
		bump = mix(bump, vec3(-down.y, 0.0, down.x) * ((face_.relief.x - 0.5) * 1.6 + (gully - 0.5) * 1.2) + vec3(down.x, 0.0, down.y) * (surface_cloud(vec2(at.y * 0.55 + 20.0, along * 0.01)) - 0.5) * 0.9, rock);
		hollow = mix(hollow, face_.relief.a, rock);
	}

	vec4 env = anka_field(at);
	float nook = 1.0 - smoothstep(0.35, 0.8, env.x);
	albedo *= mix(vec3(1.0), vec3(0.80, 0.75, 0.68), nook * 0.5);
	float reached = veil_wet * smoothstep(0.35, 0.6, env.x);
	albedo *= mix(1.0, 0.55, reached * 0.9);
	roughness = mix(roughness, 0.4, reached * 0.7);
	n = normalize(n + bump);

	vec4 fog;
	vec3 lost = veil_air(eye, at, fog);
	FOG = dry_air(fog);
	vec2 open = anka_field_occlusion(env.x, env.y);
	ALBEDO = albedo * lost;
	ROUGHNESS = roughness;
	SPECULAR = 0.2;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	AO = min(open.x, a.b) * mix(0.8, 1.0, hollow);
	AO_LIGHT_AFFECT = open.y * step(a.b * 0.98, 2.0);
}

void light() {
	float open = LIGHT_IS_DIRECTIONAL ? sunlit((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz) : 1.0;
	float to = max(dot(NORMAL, LIGHT), 0.0);
	vec3 h = normalize(VIEW + LIGHT);
	float half_ = max(dot(LIGHT, h), 0.0), more = 2.0 * half_ * half_ * ROUGHNESS - 0.5;
	float burley = to * (1.0 + more * pow(1.0 - to, 5.0)) * (1.0 + more * pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 5.0));
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * open * burley / PI;
	float a2 = ROUGHNESS * ROUGHNESS * ROUGHNESS * ROUGHNESS + 1e-4;
	float d = dot(NORMAL, h);
	d = d * d * (a2 - 1.0) + 1.0;
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * open * to * min(a2 / (PI * d * d) * 0.01 / max(to + 0.1, 0.1), 40.0);
}
