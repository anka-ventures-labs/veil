shader_type sky;
#include "res://game/sets/storm.gdshaderinc"
uniform vec3 sunward = vec3(-0.584,0.163,-0.795);
uniform float veil = 0.0;
uniform vec3 air : source_color = vec3(.64,.46,.33);
void sky() {
	vec3 d = EYEDIR;
	float s = max(dot(d,sunward),0.);
	float h = max(.0,d.y);
	float edge = exp(-h*5.);
	vec3 sky = mix(vec3(.023,.11,.218), vec3(.25,.49,.6), exp(-h*1.88));
	vec2 uv = vec2(d.x,d.z)/max(.01,d.y+.09);
	float feather=puffs(uv*vec2(1.4,4.)+3.);
	float cloud=smoothstep(.4,.82,feather)*smoothstep(.006,.18,h);
	sky = mix(sky,vec3(.89,.76,.60),cloud*.64);
	sky = mix(sky, mix(vec3(.81,.53,.326),vec3(1.9,.83,.32),s),edge);
	vec3 gold = vec3(1.,.66,.30);
	sky += gold*(pow(s,12.)*.52 + pow(s,190.)*2.3 + 8.*pow(s,2000.));
	sky += vec3(12.,9.,4.)*smoothstep(.99965,.99976,s);
	sky = mix(sky,vec3(.43,.235,.098), 1.-smoothstep(-.08,.0,d.y));
	COLOR=mix(sky,air,veil);
}
