shader_type spatial;
render_mode cull_disabled,unshaded,shadows_disabled,fog_disabled;
#include "res://game/sets/storm.gdshaderinc"
uniform float layer;
uniform float veil;
varying vec3 site;
varying vec3 surface;

void vertex(){
	site=VERTEX;
	surface=NORMAL;
}

void fragment(){
	float cut = puffs(site.xz*.036+site.y*.01);
	float rock = puffs(site.xz*.33+site.y*.147);
	float stone = puff(vec2(site.y*.45+cut,site.x*.004));
	float face=max(dot(normalize(surface),vec3(-.558,.25,-.78)),.0);
	float light=smoothstep(.0,.9,face+.17*cut);
	vec3 tone=mix(vec3(.088,.079,.089),vec3(.61,.344,.191),light);
	tone*=.57+.58*stone+.22*rock+cut*.11;
	float mist=.31+.162*layer+.19*(1.-smoothstep(1.,21.,site.y));
	float sun = pow(max(.0,dot(normalize(site),vec3(-.584,.163,-.791))),8.);
	tone=mix(tone,vec3(.781,.521,.363)+vec3(.719,.206,.057)*sun,mist);
	tone=mix(tone,vec3(.46,.259,.136),veil);
	ALBEDO=tone;
}
