shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;

// A wind rolls sideways through three shelves of dust. They wrap around
// the bend. The lights stay on the road when the player walks around it.
uniform float layer = 0.0;
uniform float daylight = 0.0;
uniform vec2 metres = vec2(54.0, 25.0);

float lattice(vec2 q){
	vec3 x = fract(q.xyx * vec3(0.1031, 0.1030, 0.0973));
	x += dot(x, x.yzx + 33.33);
	return fract((x.x + x.y)*x.z);
}
float cloud(vec2 p){
	vec2 f = fract(p);
	f = f*f*(3.0 - 2.0*f);
	vec2 i = floor(p);
	return mix(mix(lattice(i), lattice(i+vec2(1.,0.)), f.x),
		mix(lattice(i+vec2(0.,1.)), lattice(i+1.), f.x), f.y);
}
void fragment(){
	float t = TIME * .51;
	vec2 uv = (UV-.5)*vec2(1.,-1.);
	vec2 p = uv * metres;
	p.y += metres.y * .315;
	vec2 air = vec2(p.x*.133-t*(1.36+layer*.29),p.y*.204-t*.13+layer*13.6);
	float low = cloud(air*.59);
	vec2 curl = vec2(.86*low,1.03*cloud(air*1.41-.36*t));
	float swell = cloud(air+curl);
	float grit = cloud(air*vec2(3.21,4.41)+curl*3.+vec2(0.,t*.41));
	float streaks = cloud(air*vec2(5.31,11.41)+curl*5.3);
	float density = clamp(.46*low+.35*swell+.13*grit+.06*streaks,0.,1.);
	float height = uv.y + .315;
	float edge = 1.-smoothstep(.12,.49,abs(uv.x)+.12*(swell-.48));
	edge *= 1.-smoothstep(.07,.66,height+.22*(.54-density));
	edge *= smoothstep(-.182,-.026,height);
	edge *= smoothstep(.015,.14,min(UV.x,1.-UV.x)) * smoothstep(.012,.10,UV.y);
	vec3 base = mix(vec3(.097,.043,.028),vec3(.98,.62,.23),density);
	base *= mix(.44,1.26,daylight);
	float strength = edge * clamp((density-.13)*1.87,0.,1.) * (1.0-.33*layer);
	vec3 col = base;
	if(layer<.5){
		vec2 axle = vec2(abs(p.x)-.77, p.y-1.16);
		float range = length(axle*vec2(1.,1.16));
		float core = 1.-smoothstep(.075,.209,range);
		float halo = exp(-1.76*range);
		float shine = exp(-.43*length(vec2(p.x,(p.y-1.13)*1.36)));
		col += vec3(1.,.72,.28)*(.8*shine+halo*2.93)+vec3(3.5,3.4,3.1)*core;
		strength = max(strength,.8*halo+core);
	}
	ALBEDO = col;
	ALPHA = clamp(strength,0.,1.);
}
