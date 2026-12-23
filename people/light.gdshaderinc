// How people take light: skin, hair, eyes, cloth and metal in one light().
// The skin and hair lobes are Atum World's (addons/anka_world/people/
// person.gdshaderinc, see there for the papers); cloth fuzz and metal are new.
//   part    skin, hair, eye, cloth. Metal is METALLIC on the cloth part.
//   flat_n  the surface without its fine relief
//   strand  direction of the hair, view space
//   wrap    how far light spreads round a curve, by colour
//   misc    open sky, how this strand differs, fuzz of the cloth, light that
//           comes through thin cloth
#include "res://addons/anka_world/environment/field.gdshaderinc"
#include "res://addons/anka_world/environment/bounce.gdshaderinc"

const vec3 FREE_PATH = vec3(0.00367, 0.00137, 0.00068);
global uniform float veil_wet;

varying vec3 place;
varying vec4 part;
varying vec3 flat_n;
varying vec3 strand;
varying vec3 wrap;
varying vec4 misc;

float anka_ggx(float nh, float nv, float nl, float rough) {
	float a = rough * rough;
	float a2 = a * a;
	float d = (nh * a2 - nh) * nh + 1.0;
	float v = 0.5 / max(mix(2.0 * nl * nv, nl + nv, a), 1e-4);
	return a2 / (PI * d * d) * v;
}

float anka_schlick(float f0, float c) {
	float m = clamp(1.0 - c, 0.0, 1.0);
	float m2 = m * m;
	return f0 + (1.0 - f0) * m2 * m2 * m;
}

float anka_gauss(float b, float x) {
	return exp(-0.5 * x * x / (b * b)) / (sqrt(TAU) * b);
}

float person_hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// Chance values on a grid of 256 (Stock.open): one look-up for four hashes.
uniform sampler2D dots : filter_linear, repeat_enable;

float person_noise(vec2 p) {
	vec2 f = fract(p);
	return textureLod(dots, (floor(p) + f * f * (3.0 - 2.0 * f) + 0.5) / 256.0, 0.0).r;
}

void light() {
	vec3 h = LIGHT + VIEW;
	h *= inversesqrt(max(dot(h, h), 1e-12));
	float vh = clamp(dot(VIEW, h), 0.0, 1.0);
	float nv = max(dot(NORMAL, VIEW), 1e-3);
	float nl = dot(NORMAL, LIGHT);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float c0 = max(nl, 0.0);
	float soft_nl = dot(flat_n, LIGHT);
	vec3 energy = LIGHT_COLOR * ATTENUATION;
	vec3 diffuse = vec3(0.0);
	vec3 shine = vec3(0.0);

	if (part.x > 0.01) {
		vec3 c = mix(vec3(nl), vec3(soft_nl), vec3(0.65, 0.35, 0.15));
		vec3 lit = max((c + wrap) / ((1.0 + wrap) * (1.0 + wrap)), 0.0);
		vec3 shade = LIGHT_IS_DIRECTIONAL ? pow(vec3(clamp(ATTENUATION, 0.0, 1.0)), vec3(0.86, 1.0, 1.04)) * LIGHT_COLOR : energy;
		diffuse += part.x * lit * shade / PI;
		float film = anka_ggx(nh, nv, c0, ROUGHNESS * 0.72);
		float under = anka_ggx(nh, nv, c0, min(ROUGHNESS * 1.25, 1.0));
		shine += part.x * mix(under, film, 0.35) * anka_schlick(0.028, vh) * c0 * energy;
	}
	if (part.y > 0.01) {
		vec3 t = strand;
		float sl = clamp(dot(t, LIGHT), -1.0, 1.0);
		float sv = clamp(dot(t, VIEW), -1.0, 1.0);
		float cl = sqrt(1.0 - sl * sl);
		float cv = sqrt(1.0 - sv * sv);
		float cd = max(cos(0.5 * abs(asin(sv) - asin(sl))), 1e-4);
		float cos_phi = clamp(dot(LIGHT - sl * t, VIEW - sv * t) / max(cl * cv, 1e-3), -1.0, 1.0);
		float half_phi = sqrt(clamp(0.5 + 0.5 * cos_phi, 0.0, 1.0));
		float vl = dot(VIEW, LIGHT);
		vec3 pigment = clamp(ALBEDO, vec3(0.004), vec3(0.95));
		// The first lobe has nearly twice one hair's strength: in a mass of hair the
		// neighbours send on what one lets by.
		float b = 0.11;
		float tilt = 0.16 * misc.y;
		float first = anka_gauss(b, sl + sv + 0.07 + tilt) * 0.22 * half_phi * anka_schlick(0.046, sqrt(clamp(0.5 + 0.5 * vl, 0.0, 1.0)));
		float f = anka_schlick(0.046, cd * 0.5);
		vec3 second = anka_gauss(b * 2.0, sl + sv - 0.14 + tilt) * exp(17.0 * cos_phi - 16.78) * (1.0 - f) * (1.0 - f) * f * pow(pigment, vec3(0.8 / cd));
		vec3 through = anka_gauss(b * 0.5 + 0.06, sl + sv - 0.035) * exp(-3.65 * cos_phi - 3.98) * (1.0 - f) * (1.0 - f) * pow(pigment, vec3(0.5 / cd));
		float body = clamp((soft_nl + 0.35) / 1.35, 0.0, 1.0);
		float sure = misc.x * clamp(1.0 + 0.9 * misc.y, 0.15, 2.0);
		shine += part.y * sure * ((first + second) * body + through * 0.6) * energy;
		diffuse += part.y * clamp((mix(soft_nl, nl, 0.5) + 0.3) / 1.69, 0.0, 1.0) * mix(1.0, cl, 0.5) * energy / PI;
	}
	float rest = part.z + part.w;
	if (rest > 0.01) {
		float lit = mix(c0, max((soft_nl + 0.2) / 1.44, 0.0), part.z);
		diffuse += rest * lit * energy / PI;
		// Thin cloth passes some light on.
		diffuse += misc.w * max(-soft_nl, 0.0) * energy / PI;
		vec3 f0 = mix(vec3(mix(0.036, 0.025, part.z)), ALBEDO, METALLIC);
		float m = 1.0 - vh;
		float m5 = m * m; m5 *= m5 * m;
		shine += rest * anka_ggx(nh, nv, c0, ROUGHNESS) * (f0 + (1.0 - f0) * m5) * c0 * energy;
		// Loose fibres standing off wool, hemp and fur catch light at the rim
		// (the inverted Gaussian of Ashikhmin and Premoze 2007).
		if (misc.z > 0.01) {
			float s2 = max(1.0 - nh * nh, 1e-3);
			float d = 1.0 + 4.0 * exp(-nh * nh / (s2 * 0.25)) / (s2 * s2);
			shine += misc.z * d / (PI * 5.0) / (4.0 * (c0 + nv - c0 * nv) + 1e-3) * c0 * energy * sqrt(clamp(ALBEDO, vec3(0.0), vec3(1.0))) * 0.35;
		}
	}
	DIFFUSE_LIGHT += diffuse;
	SPECULAR_LIGHT += shine * SPECULAR_AMOUNT;
}
