shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;

// Run after the opaque street and fighters. Use real view depth. Keep
// the exchanging fighters and all defence prompts in focus.
uniform sampler2D plate : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D field : hint_depth_texture, repeat_disable, filter_nearest;
uniform float distance_m = 4.0;
uniform float sharp = 3.4;
uniform float amount = 1.0;
uniform float beat = 0.0;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	#include "res://ui/fight_light.gdshaderinc"
	uniform bool grade = false;
#endif
void vertex(){
	POSITION=vec4(VERTEX.xy,1.0,1.0);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		vec2 aspect = vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0);
		float crest = 0.0;
		if (grade) uv = wave_source(uv, aspect, crest);
	#endif
	float raw = textureLod(field,uv,0.0).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		vec3 ndc = vec3(uv,raw)*2.0-1.0;
	#else
		vec3 ndc = vec3(uv*2.0-1.0,raw);
	#endif
	vec4 view = INV_PROJECTION_MATRIX*vec4(ndc,1.0);
	float behind = -view.z / max(.00001,view.w) - distance_m;
	float faraway = smoothstep(1.74,8.71,behind) * amount;
	float nearer = smoothstep(.68,1.861,sharp-distance_m-behind) * amount;
	float soft = max(nearer, smoothstep(1.34,6.56,behind) * amount);
	vec3 c = textureLod(plate,uv,0.0).rgb;
	if (soft > .006) {
		vec2 texel = vec2(1.0/VIEWPORT_SIZE.x,1.0/VIEWPORT_SIZE.y);
		vec2 radius = texel * clamp(VIEWPORT_SIZE.y / 720.0,.75,2.35) * (1.043 + beat*.491 + .685*faraway + 1.138*nearer);
		vec2 a = vec2(.94,.36)*radius;
		vec2 b = vec2(.36,-.94)*radius;
		vec3 toward = textureLod(plate,uv+a,0.0).rgb+textureLod(plate,uv-a,0.0).rgb;
		toward += textureLod(plate,uv+b,0.0).rgb + textureLod(plate,uv-b,0.0).rgb;
		c=mix(c,toward*.25,.758*soft);
		float luma = dot(c,vec3(.213,.715,.072));
		c=mix(c,vec3(luma),.192*faraway + .154*nearer);
		c*=1.0-(OUTPUT_IS_SRGB ? .29 : .495)*nearer;
		vec3 haze=OUTPUT_IS_SRGB ? vec3(.48,.528,.581) : vec3(.202,.239,.294);
		c=mix(c,haze,faraway*(.129+.063*beat)*smoothstep(.0, .079, luma));
	}
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		if (grade) c = fight_colour(c, SCREEN_UV, aspect, crest);
	#endif
	ALBEDO=c;
	ALPHA=1.0;
}
