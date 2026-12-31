shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Armoured glass after a day of road: a film of dust that thickens in the
// corners, hair scratches, and the sky lying on it at a flat angle.
uniform sampler2D stain : repeat_enable, filter_linear_mipmap;
uniform vec3 air : source_color = vec3(.86, .66, .46);
uniform vec3 above : source_color = vec3(.50, .58, .66);
// The arc a wiper keeps clean, on the windscreen only.
uniform float wiped = 0.;
uniform float amount = 1.;

void fragment() {
	vec2 e = abs(UV - .5) * 2.;
	float frame = max(e.x, e.y);
	float corner = smoothstep(.45, 1.05, length(pow(e, vec2(2.4))));
	float film = texture(stain, UV * .11).r * .7 + texture(stain, UV * .9 + .3).r * .5;
	float d = .10 + .34 * smoothstep(.42, .86, film) + .55 * corner;
	vec2 arm = (UV - vec2(.5, 1.12)) * vec2(1.6, 1.);
	float arc = smoothstep(.98, .95, length(arm)) * smoothstep(.28, .31, length(arm));
	d *= mix(1., mix(1., .22, arc), wiped);
	float scratch = smoothstep(.985, 1., sin(UV.x * 190. + texture(stain, UV * .2).r * 41. + UV.y * 23.)) * smoothstep(.56, .66, texture(stain, UV * vec2(.8, .05)).r);
	// A lens this near does not see the scratches, only that the glass is there.
	float off = smoothstep(.25, 1.3, length(VERTEX));
	scratch *= off * off;
	d *= mix(.35, 1., off);
	float flat_ = pow(1. - abs(dot(normalize(NORMAL), normalize(VIEW))), 3.);
	// The black seal round it.
	float seal = smoothstep(.955, .965, frame);
	ALBEDO = mix(mix(air, above, flat_ * .7) * (1. + scratch * .5), vec3(.02), seal);
	ALPHA = max(seal * .96, clamp((d * .42 + scratch * .16 + flat_ * .30) * amount, 0., .8) * mix(.6, 1., off));
}
