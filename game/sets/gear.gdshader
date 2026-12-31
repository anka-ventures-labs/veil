shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Everything the squad carries, drives and lies on. The colour of a part is
// in its vertices, and what it is made of in their alpha: see Props.STUFF.
// The scans are the ones the town is built from, laid on from three sides.
//
// UV, UV2   on a box: metres from the middle of its face, and half its size.
//           Edges are rounded and worn by these. Nothing else has a UV2.
uniform sampler2DArray surface_albedo : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2DArray surface_relief : hint_default_white, repeat_enable, filter_linear_mipmap;
uniform sampler2D surface_stain : hint_default_white, repeat_enable, filter_linear_mipmap;
uniform vec3 dust : source_color = vec3(.62, .47, .32);
uniform float dusty = .35;
uniform float age = 1.;
// For meshes without colours of their own.
uniform vec4 tint : source_color = vec4(1., 1., 1., 0.);
uniform float stuff = 0.;

varying vec3 spot;
varying vec3 out_;
varying vec3 up_;
varying flat float kind;

void vertex() {
	spot = VERTEX;
	out_ = NORMAL;
	up_ = vec3(MODEL_MATRIX[0].y, MODEL_MATRIX[1].y, MODEL_MATRIX[2].y);
	kind = tint.a > .5 ? stuff : floor(COLOR.a * 16. + .5);
}

float cloud(vec2 p) { return texture(surface_stain, p / 32.).r; }

void fragment() {
	vec3 n = normalize(out_);
	if (!FRONT_FACING) { n = -n; }
	vec3 base = tint.a > .5 ? tint.rgb : COLOR.rgb;
	int k = int(kind + .5);
	// Scan, metres it covers, how much of its light and shade, relief, roughness, gloss of the bare thing.
	float layer = 15.; float metres = .16; float grain = .35; float relief = .55; float rough = .86; float metal = 0.; float shine = .28;
	if (k == 0) { layer = 1.; metres = .7; grain = .18; relief = .2; rough = .66; }        // moulded polymer
	else if (k == 2) { layer = 16.; metres = 1.1; grain = .26; relief = .34; rough = .6; shine = .42; } // painted steel
	else if (k == 3) { layer = 16.; metres = .6; grain = .5; relief = .4; rough = .38; metal = .85; shine = .5; } // bare metal
	else if (k == 4) { layer = 6.; metres = .5; grain = .4; relief = .55; rough = .9; shine = .16; } // rubber
	else if (k == 5) { layer = 4.; metres = .5; grain = .95; relief = 1.; rough = .82; }   // timber
	else if (k == 6) { metres = .062; grain = .6; relief = .9; rough = .9; }                // webbing
	else if (k == 7) { layer = 1.; metres = .5; grain = .3; relief = .22; rough = .3; shine = .5; } // glazed clay
	else if (k == 8) { layer = 14.; metres = .4; grain = .85; relief = 1.; rough = .9; }   // straw
	else if (k == 9) { layer = 1.; metres = .42; grain = .16; relief = .12; rough = .93; shine = .15; } // paper
	else if (k == 10) { metres = .1; grain = .4; relief = .7; rough = .9; }                 // cover in the desert pattern
	else if (k == 11) { layer = 16.; metres = 1.6; grain = .2; relief = .26; rough = .68; shine = .3; } // paint of a truck
	else if (k == 13) { layer = 10.; metres = .5; grain = 1.; relief = 1.; rough = .95; shine = .1; } // clods
	else if (k == 12) { grain = 0.; relief = 0.; rough = .34; shine = .5; }                 // screens and lenses

	vec3 an = abs(n);
	vec3 an2 = an * an;
	vec3 w = an2 * an2 * an;
	w /= w.x + w.y + w.z;
	vec3 q = spot / metres;
	vec3 c = vec3(0.);
	vec4 r = vec4(0.);
	vec3 bump = vec3(0.);
	float broad = 0.;
	float fine = 0.;
	if (w.x > .005) {
		if (grain > 0.) { c += texture(surface_albedo, vec3(q.zy, layer)).rgb * w.x; }
		vec4 rx = texture(surface_relief, vec3(q.zy, layer));
		r += rx * w.x;
		bump += vec3(0., rx.y * 2. - 1., rx.x * 2. - 1.) * w.x;
		broad += cloud(spot.zy * 5.1 + 9.) * w.x;
		fine += cloud(spot.zy * 41. + 9.) * w.x;
	}
	if (w.y > .005) {
		if (grain > 0.) { c += texture(surface_albedo, vec3(q.xz, layer)).rgb * w.y; }
		vec4 ry = texture(surface_relief, vec3(q.xz, layer));
		r += ry * w.y;
		bump += vec3(ry.x * 2. - 1., 0., ry.y * 2. - 1.) * w.y;
		broad += cloud(spot.xz * 5.1 + 4.) * w.y;
		fine += cloud(spot.xz * 41. + 4.) * w.y;
	}
	if (w.z > .005) {
		if (grain > 0.) { c += texture(surface_albedo, vec3(q.xy, layer)).rgb * w.z; }
		vec4 rz = texture(surface_relief, vec3(q.xy, layer));
		r += rz * w.z;
		bump += vec3(rz.x * 2. - 1., rz.y * 2. - 1., 0.) * w.z;
		broad += cloud(spot.xy * 5.1 + spot.z * 3.3) * w.z;
		fine += cloud(spot.xy * 41. + spot.z * 13.) * w.z;
	}
	vec3 hue = vec3(1.);
	if (grain > 0.) {
		vec3 mean = textureLod(surface_albedo, vec3(.5, .5, layer), 9.).rgb;
		float lum = dot(c, vec3(.3, .59, .11)) / max(.02, dot(mean, vec3(.3, .59, .11)));
		hue = mix(vec3(lum), c / max(mean, vec3(.02)), .5);
	}

	if (k == 10) {
		// Four earth colours over one another, blurred where they were printed.
		float a = cloud(spot.xy * vec2(17., 31.) + spot.z * 21.);
		float b = cloud(spot.zy * vec2(23., 37.) + spot.x * 17. + 40.);
		base = mix(base, base * vec3(.62, .58, .48), smoothstep(.50, .56, a) * .85);
		base = mix(base, base * vec3(.76, .92, .70), smoothstep(.53, .59, b) * .8);
		base = mix(base, base * 1.34 + .012, smoothstep(.55, .60, 1. - a) * smoothstep(.45, .5, b) * .7);
	}
	vec3 colour = base * mix(vec3(1.), hue, grain) * (1. + (broad - .5) * .42 * age);

	// How near the edge of a box this is, and a rounding of that edge.
	float rubbed = 0.;
	if (UV2.x > 0.) {
		vec3 px = dFdx(VERTEX);
		vec3 py = dFdy(VERTEX);
		vec2 ux = dFdx(UV);
		vec2 uy = dFdy(UV);
		vec2 fw = fwidth(UV);
		vec2 gap = UV2 - abs(UV);
		float small = min(UV2.x, UV2.y);
		float width = clamp(small * .22, .0006, .012);
		vec2 near = 1. - smoothstep(vec2(0.), vec2(width), gap);
		float edge = max(near.x, near.y);
		if (edge > .001) {
			vec3 across = cross(py, NORMAL);
			vec3 along = cross(NORMAL, px);
			float hand = sign(dot(px, across));
			vec3 t = (across * ux.x + along * uy.x) * hand;
			vec3 b = (across * ux.y + along * uy.y) * hand;
			// Seen from far off an edge is finer than a pixel. Leave it alone there.
			float seen = 1. - smoothstep(.35, 1.2, length(fw) / width);
			vec3 lean = normalize(t + 1e-9) * sign(UV.x) * near.x + normalize(b + 1e-9) * sign(UV.y) * near.y;
			NORMAL = normalize(NORMAL + lean * .75 * seen);
			rubbed = edge * smoothstep(.40, .66, fine * .6 + broad * .5) * age;
		}
	}
	if (relief > 0.) {
		vec3 local = normalize(n + bump * relief * .8);
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * (MODEL_MATRIX * vec4(local - n, 0.))).xyz);
	}

	float roughness = clamp(rough + (r.z - .6) * .5 + (fine - .5) * .3, .12, 1.);
	float metallic = metal;
	if (k == 2 || k == 11) {
		// The paint goes at the corners first, then where boots and hands go.
		float chip = max(rubbed, smoothstep(.70, .76, fine * .55 + broad * .5) * age);
		colour = mix(colour, colour * 1.5 + .03, chip * .4);
		colour = mix(colour, vec3(.075, .066, .058), smoothstep(.72, .98, chip));
		metallic = smoothstep(.72, .98, chip) * .5;
		roughness = mix(roughness, .42, chip);
	} else { colour = mix(colour, colour * 1.45 + .012, rubbed * .5); }
	// A day of road on whatever faces the sky, and in the corners.
	float lies = clamp(dot(n, normalize(up_)) * .7 + .38, 0., 1.) * smoothstep(.28, .72, broad * .6 + fine * .5);
	float d = clamp(dusty * (.25 + lies * 1.25) + dusty * (1. - r.w) * .5, 0., .9) * (k == 12 ? .25 : 1.);
	colour = mix(colour, dust * (.72 + .5 * fine), d * .7);
	ALBEDO = colour;
	ROUGHNESS = mix(roughness, .95, d);
	METALLIC = metallic * (1. - d);
	SPECULAR = mix(shine, .16, d);
	AO = mix(1., r.w, .7);
	AO_LIGHT_AFFECT = .25;
}
