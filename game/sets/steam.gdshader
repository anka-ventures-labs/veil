shader_type spatial;
render_mode cull_disabled,depth_draw_never,unshaded,fog_disabled,shadows_disabled;
// Vapour off the bowl, lit from behind by the window. It lies on the surface
// first, then goes up in sheets that fold over one another and thin out.
uniform float clock;
// Share of the usual density, and of the height it climbs to.
uniform float thick = 1.;
uniform float rise = 1.;

float chance(vec2 p){
	vec3 v=fract(vec3(p.xyx)*.1031);
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float puff(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*f*(f*(f*6.-15.)+10.);
	return mix(mix(chance(i),chance(i+vec2(1.,0.)),f.x),mix(chance(i+vec2(0.,1.)),chance(i+1.),f.x),f.y);
}
float folds(vec2 p){
	return puff(p)*.5+puff(p*2.07+vec2(3.1,7.7))*.29+puff(p*4.3+vec2(9.2,1.4))*.14+puff(p*8.9)*.07;
}
void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],vec4(0.,1.,0.,0.),INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	float h=1.-UV.y;
	float x=(UV.x-.5)*.46;
	vec2 p=vec2(x*13.,h*2.9-clock*.42);
	vec2 bend=vec2(folds(p*.8+vec2(clock*.13,0.)),folds(p*.8+vec2(5.2,-clock*.2)))-.5;
	float d=folds(p+bend*2.0*(.3+h));
	// Sheets are bright where they turn their edge to the eye.
	float sheet=1.-abs(d*2.-1.02);
	sheet=smoothstep(.45,1.,sheet)*.55+smoothstep(.25,.85,d)*.45;
	float wide=.052+.10*h;
	float sway=.035*h*sin(clock*.7+h*4.);
	float body=exp(-pow((x-sway)/wide,2.));
	float strength=smoothstep(.0,.09,h)*pow(1.-smoothstep(.1,1.,h/rise),1.35)*thick;
	ALBEDO=mix(vec3(1.,.90,.76),vec3(.95,.93,.90),h);
	ALPHA=clamp(.24*strength*body*sheet,0.,.5);
}
