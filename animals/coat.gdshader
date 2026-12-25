shader_type spatial;
render_mode cull_back;
// The hide. The mesh carries where a point is on the standing animal
// (UV, UV2.x), how far it is from the middle of the face (UV2.y), and in COLOR
// how dark its points are, which part it is, how much sky it sees, bare skin.
#include "res://people/per_mesh.gdshaderinc"
PER_MESH vec4 dye = vec4(0.16, 0.065, 0.025, 1.0);
PER_MESH vec4 points = vec4(0.012, 0.01, 0.009, 1.0);
PER_MESH vec4 belly = vec4(0.30, 0.17, 0.08, 1.0);
// White on the legs, as heights in metres: right fore, left fore, right hind, left hind.
PER_MESH vec4 socks = vec4(0.0);
// x width of the white on the face, y how far down it goes, 0 to 1, z dapples, w stripe along the back.
PER_MESH vec4 marks = vec4(0.0);
// x withers height, y head line, z number, w dirt.
PER_MESH vec4 body = vec4(1.25, 1.0, 0.0, 0.0);
varying vec3 at;
varying float face;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	at = vec3(UV, UV2.x);
	face = UV2.y;
}

void fragment() {
	float part = COLOR.g * 5.0;
	float tall = at.y / body.x;
	float wide = noise(at * 9.0 + body.z) - 0.5;
	// Hair lies back along the trunk and down the legs.
	bool leg = tall < 0.52;
	vec3 lie = leg ? vec3(480.0, 70.0, 480.0) : vec3(480.0, 480.0, 70.0);
	float close = 1.0 - smoothstep(0.0015, 0.006, length(fwidth(at)));
	float hair = close > 0.0 ? (noise(at * lie) + 0.5 * noise(at * lie * 2.1) - 0.75) * close : 0.0;
	vec3 c = dye.rgb * (1.0 + wide * 0.30);
	// Lighter below: the belly, the flanks behind the elbow, inside the legs.
	float under = smoothstep(0.62, 0.50, tall + wide * 0.04) * (1.0 - smoothstep(0.50, 0.40, tall)) * smoothstep(0.48, 0.30, abs(at.z) / body.x);
	c = mix(c, belly.rgb, 0.55 * under + 0.30 * COLOR.a);
	// Dapples: soft pale rounds a thumb wide in a darker net, on the rump and barrel of a grey.
	if (marks.z > 0.0 && tall > 0.42) {
		vec3 q = (at + 0.03 * vec3(noise(at * 14.0), noise(at * 14.0 + 9.0), noise(at * 14.0 + 17.0))) * 21.0 + body.z;
		vec3 cell = floor(q) - step(fract(q), vec3(0.5));
		float near = 1.0;
		for (int k = 0; k < 8; k++) {
			vec3 w = cell + vec3(float(k & 1), float((k >> 1) & 1), float(k >> 2));
			near = min(near, length(q - w - 0.5 - 0.62 * (vec3(hash(w), hash(w + 7.0), hash(w + 13.0)) - 0.5)));
		}
		float where = marks.z * smoothstep(0.44, 0.64, tall) * smoothstep(-0.35, 0.45, wide + 0.1 + at.z * 0.3);
		c = mix(c, mix(mix(c, belly.rgb, 0.75), c * 0.66, smoothstep(0.12, 0.62, near)), where);
	}
	float dark = clamp(COLOR.r + (COLOR.r > 0.02 ? wide * 0.35 * (1.0 - COLOR.r) : 0.0), 0.0, 1.0);
	c = mix(c, points.rgb, dark);
	if (marks.w > 0.0 && tall > 0.75) c = mix(c, points.rgb, marks.w * smoothstep(0.022, 0.012, abs(at.x) / body.x + wide * 0.006) * step(-0.20 * body.x, at.z));
	// White: legs to a height with a ragged edge, and the face.
	int foot = (at.x > 0.0 ? 0 : 1) + (at.z > 0.0 ? 2 : 0);
	float edge = noise(at * vec3(60.0, 22.0, 60.0) + body.z) * 0.032;
	float white = smoothstep(0.012, -0.012, at.y + edge - socks[foot]) * step(0.001, socks[foot]);
	float down = clamp((body.y - at.y) / (0.40 * body.x), 0.0, 1.2);
	float broad = marks.x * (1.0 - 0.45 * smoothstep(0.15, 0.6, down)) * smoothstep(marks.y + 0.03, marks.y - 0.06, down + edge * 0.8) * smoothstep(0.08, 0.20, down - edge);
	white = max(white, smoothstep(0.03, -0.03, face + edge * 0.5 - broad) * step(0.001, broad) * step(face, 0.98));
	c = mix(c, vec3(0.52, 0.49, 0.45), white);
	vec3 skin = mix(vec3(0.045, 0.036, 0.034), vec3(0.42, 0.24, 0.20), white * 0.8);
	c = mix(c, skin, COLOR.a * 0.75 * (1.0 - 0.7 * smoothstep(0.03, 0.0, face)));
	c *= 1.0 + hair * 0.55;
	c = mix(c, vec3(0.115, 0.088, 0.060), body.w * smoothstep(0.42, 0.05, tall + wide * 0.2) * 0.8);
	float rough = 0.66 + hair * 0.25 + 0.18 * body.w;
	float shine = 0.26;
	if (part > 0.5) {
		if (part < 1.5) { // hoof: horn that grows in rings
			c = mix(vec3(0.045, 0.038, 0.032), vec3(0.19, 0.15, 0.11), white * 0.7 + 0.25 * noise(vec3(at.x * 90.0, at.y * 8.0, at.z * 90.0)));
			c *= 0.85 + 0.25 * noise(vec3(0.0, at.y * 210.0, 0.0));
			c = mix(c, vec3(0.115, 0.088, 0.060), body.w * 0.6);
			rough = 0.5;
		} else if (part < 2.5) { c = vec3(0.23, 0.085, 0.08); rough = 0.35; }
		else if (part < 3.5) { c = vec3(0.50, 0.44, 0.30); rough = 0.35; }
		else if (part < 4.5) { c = vec3(0.012, 0.006, 0.004); rough = 0.14; shine = 0.30; }
		else { c = mix(vec3(0.16, 0.13, 0.10), vec3(0.03), smoothstep(1.32, 1.46, at.y / body.x * 1.28)); rough = 0.4; }
	} else {
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(hair, hair * 0.5, -hair, 0.0)).xyz * 0.16);
	}
	ALBEDO = c * mix(0.45, 1.0, COLOR.b);
	ROUGHNESS = rough;
	SPECULAR = shine;
	AO = COLOR.b;
	AO_LIGHT_AFFECT = 0.25;
}
