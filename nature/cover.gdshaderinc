#ifndef VEIL_COVER
#define VEIL_COVER
// True partial coverage for cards. Cutting alpha at a fixed level makes a
// twig thinner than a pixel either all there or gone, so far crowns go solid
// or bald. Here a pixel that is a third covered is drawn a third of the
// time, by noise that differs from card to card, and crowns thin out with
// distance as real ones do.
//
// Bare twigs are nothing but such pixels, and the noise shows. They use
// COVER_SAMPLES in a material of their own with alpha_to_coverage, which the
// engine draws after the solid things, with no depth and no shadow.

float cover_noise(vec2 pixel, float card) {
	vec2 p = floor(pixel) + floor(card * 255.0) * 5.588238;
	return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}

// alpha: as sampled, and the mip it came from. Close up it is a clean edge.
float cover_share(float alpha, float level, float gain) {
	float edge = (alpha - 0.45) / max(fwidth(alpha), 0.05) + 0.5;
	return clamp(mix(edge, alpha * gain, smoothstep(-0.2, 1.4, level)), 0.0, 1.0);
}

// Fills a share of the pixel's samples. The engine sharpens alpha about
// scissor + edge and divides by at least 1e-4, in half floats
// (scene_forward_aa_inc.glsl): so these differences come out as the share.
#define COVER_SAMPLES(share) \
	ALPHA = 0.001; ALPHA_SCISSOR_THRESHOLD = 0.0; ALPHA_TEXTURE_COORDINATE = vec2(0.0); \
	ALPHA_ANTIALIASING_EDGE = 0.001 - ((share) - 0.5) * 0.0001;
#endif
