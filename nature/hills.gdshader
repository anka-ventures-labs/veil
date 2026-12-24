shader_type spatial;
// The hills round the town. Shape, light and large cover come from the
// pictures of make/hills.py; ploughland, terraces, scrub and rock are drawn
// here, by the metre, so they hold through a scope.
// The air first: the sky has locals named as the surface's varyings are.
#include "res://nature/air.gdshaderinc"
#include "res://world/surface.gdshaderinc"
#include "res://nature/dusk.gdshaderinc"

uniform sampler2D land : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cover : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float earth = 0.0;

varying flat vec3 eye;

void vertex() {
	SURFACE_VERTEX
	eye = MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
}

#include "res://nature/fields.gdshaderinc"

void fragment() {
	float far = distance(at, eye);
	vec2 p = at.xz;
	vec2 uv = dusk_place(p);
	vec2 ux = dFdx(uv), uy = dFdy(uv);
	ux.x -= round(ux.x);
	uy.x -= round(uy.x);
	uv.y = min(uv.y, 0.9985);
	vec4 a = textureGrad(land, uv, ux, uy);
	vec4 c = textureGrad(cover, uv, ux, uy);
	east = dusk_angles(textureLod(dusk_a, uv, 0.0));
	west = dusk_angles(textureLod(dusk_b, uv, 0.0));
	// Metres a pixel covers along the ground.
	float grain = max(length(dFdx(at)), length(dFdy(at)));
	vec3 n = vec3(a.r * 2.0 - 1.0, 0.0, a.g * 2.0 - 1.0);
	n.y = sqrt(max(1.0 - dot(n, n), 0.02));
	float steep = length(n.xz) / n.y;
	vec2 down = n.xz / max(length(n.xz), 1e-3);
	float broad = surface_cloud(p * 0.021 + 3.0);
	float mid = surface_cloud(p * 0.13 + 11.0);
	float fine = surface_cloud(p * 0.9 + 29.0);

	// Loess, paler where it is scoured.
	vec3 loess = vec3(0.205, 0.163, 0.114) * mix(0.78, 1.18, broad) * mix(0.9, 1.1, mid);
	vec3 bump = vec3(0.0);

	Crop field = field_strips(p, grain, mid, fine);
	vec3 crop = field.albedo;
	bump.xz += field.bump;

	// Terraces follow the height: a level tread and a bank of raw loess.
	float rise = 3.4;
	float h = (at.y + (surface_cloud(p * 0.018 + 70.0) - 0.5) * 5.0) / rise;
	float step_ = floor(h), part = fract(h);
	float seen = 1.0 - smoothstep(0.25, 0.8, fwidth(h));
	float bank = edge(part - 0.66, fwidth(h)) * edge(0.985 - part, fwidth(h));
	float along = dot(p, vec2(-down.y, down.x));
	float plot = hash1(vec2(step_, floor(along / 85.0 + hash1(vec2(step_, 2.0)) * 7.0)));
	vec3 tread = tilth(plot * 0.93) * mix(0.85, 1.15, mid);
	vec3 raw = mix(vec3(0.175, 0.138, 0.094), vec3(0.120, 0.098, 0.058), fine);
	vec3 terrace = mix(tread, raw, mix(0.34, bank, seen));
	float hilly = smoothstep(0.045, 0.10, steep);
	vec3 worked = mix(crop, terrace, hilly);
	float held = smoothstep(0.35, 0.65, c.g + (mid - 0.5) * 0.5);
	vec3 albedo = mix(loess, worked, held);
	float stepped = held * hilly * seen;
	n = normalize(mix(n, mix(vec3(0.0, 1.0, 0.0), vec3(down.x * 1.5, 0.7, down.y * 1.5), bank), stepped * 0.85));
	bump *= held * (1.0 - hilly);

	// Winter scrub: vitex and wild jujube, oak that keeps its brown leaves,
	// arborvitae on the shaded side. Bushes of a metre or three.
	float bush = surface_cloud(p * 2.1 + 7.0) * 0.5 + surface_cloud(p * 0.62 + 19.0) * 0.5;
	float clump = smoothstep(0.62 - 0.36 * c.r, 0.74 - 0.30 * c.r, bush + (broad - 0.5) * 0.25);
	clump = mix(clump, c.r * 0.8, smoothstep(2.0, 7.0, grain)) * smoothstep(0.02, 0.25, c.r);
	vec3 brush = mix(vec3(0.100, 0.083, 0.056), vec3(0.135, 0.082, 0.042), smoothstep(0.45, 0.7, broad));
	float evergreen = smoothstep(0.50, 0.72, surface_cloud(p * 0.045 + 33.0) + 0.18 * -n.z);
	brush = mix(brush, vec3(0.036, 0.046, 0.024), evergreen);
	vec3 grass = vec3(0.205, 0.165, 0.098) * mix(0.8, 1.15, mid);
	albedo = mix(albedo, grass, smoothstep(0.05, 0.4, c.r) * 0.75);
	albedo = mix(albedo, brush * mix(0.75, 1.2, fine), clump);
	float shaded = (surface_cloud((p + down * 0.0 + vec2(1.4, 0.0)) * 2.1 + 7.0) - surface_cloud((p - vec2(1.4, 0.0)) * 2.1 + 7.0));
	bump.x -= shaded * 2.4 * clump * (1.0 - smoothstep(1.5, 5.0, grain));

	// Beds of limestone and red sandstone, level right through the range.
	vec2 face = vec2(along, at.y);
	float wander = (surface_cloud(p * 0.03) - 0.5) * 26.0;
	float bed = at.y + wander;
	float beds = surface_cloud(vec2(bed * 0.34, along * 0.012));
	float thin = surface_cloud(vec2(bed * 1.7 + 60.0, along * 0.05));
	float crack = surface_cloud(face * vec2(0.55, 0.09) + 12.0);
	vec3 stone = mix(vec3(0.215, 0.188, 0.150), vec3(0.225, 0.140, 0.095), smoothstep(0.46, 0.60, surface_cloud(vec2(bed * 0.05, 7.0)) + (broad - 0.5) * 0.3));
	stone *= mix(0.62, 1.28, beds) * mix(0.82, 1.16, thin) * mix(0.70, 1.12, crack);
	float bare = smoothstep(0.30, 0.70, a.a + (beds - 0.5) * 0.7 + (mid - 0.5) * 0.3);
	albedo = mix(albedo, stone, bare);
	n = normalize(n + vec3(down.x, 0.0, down.y) * (beds - 0.5) * 0.9 * bare + vec3(-down.y, 0.0, down.x) * (crack - 0.5) * 1.1 * bare);

	// The first snow holds on high ground that the sun does not reach.
	float snow = smoothstep(470.0, 760.0, at.y + (mid - 0.5) * 240.0 + (broad - 0.5) * 200.0) * smoothstep(-0.15, 0.35, -n.z + 0.1) * smoothstep(0.55, 0.85, n.y);
	albedo = mix(albedo, vec3(0.62, 0.65, 0.70), snow * 0.55 * (1.0 - 0.6 * clump));

	// By the walls it is the town's own trodden earth, from the same scan.
	float near = 1.0 - smoothstep(40.0, 230.0, far);
	float close = 1.0 - smoothstep(205.0, 330.0, max(abs(p.x) + 20.0, abs(p.y)));
	if (near > 0.0) {
		float metres = surface_table[int(earth)].x;
		mat2 turn = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
		vec3 e = mix(texture(surface_albedo, vec3(p / metres, earth)).rgb, texture(surface_albedo, vec3(turn * p * 0.31 / metres, earth)).rgb, 0.5);
		vec4 relief = mix(texture(surface_relief, vec3(p / metres, earth)), texture(surface_relief, vec3(turn * p * 0.31 / metres, earth)), 0.5);
		float ground_cloud = surface_cloud(p * 0.11 + 5.0);
		e = mix(vec3(dot(e, vec3(0.3, 0.6, 0.1))), e, 0.55) * vec3(0.80, 0.80, 0.84) * mix(0.72, 1.12, ground_cloud) * mix(0.86, 1.1, surface_cloud(p * 0.45 + 17.0));
		albedo = mix(albedo, mix(albedo * dot(e, vec3(0.33)) / 0.155, e, close), near * (1.0 - bare));
		bump.xz += (relief.xy * 2.0 - 1.0) * vec2(1.0, -1.0) * near * (1.0 - bare);
	}
	n = normalize(n + bump);

	vec4 fog;
	vec3 lost = veil_air(eye, at, fog);
	FOG = fog;
	ALBEDO = albedo * mix(1.0, 0.62, veil_wet) * lost;
	ROUGHNESS = 0.95;
	SPECULAR = 0.12;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	AO = a.b * mix(1.0, 0.72, clump);
	AO_LIGHT_AFFECT = 0.0;
}

void light() {
	float open = 1.0;
	if (LIGHT_IS_DIRECTIONAL) {
		open = dusk_open((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz, east, west);
	}
	float facing_ = dot(NORMAL, LIGHT);
	// Rough ground with grass on it keeps its brightness to the edge.
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * open * mix(max(facing_, 0.0), sqrt(max(facing_, 0.0)) * 0.72, 0.35) / PI;
}
