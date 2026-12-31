shader_type spatial;
render_mode cull_disabled,unshaded,shadows_disabled,fog_disabled;
#include "res://game/sets/storm.gdshaderinc"
uniform sampler2DArray surface_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray surface_relief : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float layer;
uniform float veil;
uniform vec3 air : source_color = vec3(.70,.50,.36);
varying vec3 site;
varying vec3 surface;

void vertex(){
	site=VERTEX;
	surface=NORMAL;
}

void fragment(){
	vec3 n=normalize(surface);
	float cut = puffs(site.xz*.036+site.y*.01);
	float size=11.+9.*layer;
	vec3 w=pow(abs(n),vec3(4.));
	w/=w.x+w.y+w.z;
	vec4 r=texture(surface_relief,vec3(site.zy/size,19.))*w.x+texture(surface_relief,vec3(site.xz/size,19.))*w.y+texture(surface_relief,vec3(site.xy/size,19.))*w.z;
	vec3 scan=texture(surface_albedo,vec3(site.zy/size,19.)).rgb*w.x+texture(surface_albedo,vec3(site.xz/size,19.)).rgb*w.y+texture(surface_albedo,vec3(site.xy/size,19.)).rgb*w.z;
	scan/=max(textureLod(surface_albedo,vec3(.5,.5,19.),9.).rgb,vec3(.02));
	// Gullies that rain cut down through the beds, and the beds themselves:
	// hard ones stand out and throw a line of shade on the soft one below.
	float round_=atan(site.x,site.z)*length(site.xz);
	float gully=abs(puff(vec2(round_*.11+cut*3.,site.y*.03))-.5)*2.;
	float bed=site.y*(.62-.12*layer)+cut*3.1+puff(site.xz*.06)*.8;
	float hard=smoothstep(.34,.5,fract(bed))*(1.-smoothstep(.9,1.,fract(bed)));
	float kind=chance(vec2(floor(bed),layer));
	vec3 bump=vec3((r.x-.5)*1.7,(r.y-.5)*1.7,(gully-.5)*.8);
	vec3 side=normalize(vec3(n.z,0.,-n.x)+1e-4);
	n=normalize(n+side*(bump.x+bump.z)+vec3(0.,bump.y+(hard-.5)*.34,0.));
	float face=max(dot(n,normalize(vec3(-.558,.25,-.78))),.0);
	float light=smoothstep(.0,.82,face);
	vec3 rock=mix(vec3(.46,.27,.17),vec3(.66,.47,.32),kind);
	rock=mix(rock,vec3(.50,.32,.26),step(.8,kind)*.7)*mix(vec3(1.),scan,.55);
	vec3 tone=rock*(vec3(.155,.165,.235)+vec3(1.22,.86,.55)*light);
	tone*=mix(.62,1.05,gully)*mix(.80,1.06,hard)*mix(1.,r.w,.6);
	// Scree at the foot of it, without beds.
	float foot=1.-smoothstep(-1.,5.,site.y);
	tone=mix(tone,vec3(.40,.262,.158)*(.45+.75*light),foot*.8);
	float mist=.20+.185*layer+.22*(1.-smoothstep(1.,18.,site.y));
	float sun = pow(max(.0,dot(normalize(site),vec3(-.584,.163,-.791))),8.);
	tone=mix(tone,vec3(.735,.515,.385)+vec3(.75,.26,.09)*sun,mist);
	tone=mix(tone,air,veil);
	ALBEDO=tone;
}
