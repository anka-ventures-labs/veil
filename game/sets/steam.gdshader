shader_type spatial;
render_mode cull_disabled,depth_draw_never,unshaded,fog_disabled,shadows_disabled;
// Follow the bowl with two curls of vapour. The still air near the
// surface moves slowly; the column fans out as it cools.
uniform float clock;
void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	float h=1.-UV.y;
	float t=h*7.1-clock*2.18;
	float a=.083*sin(t*1.18)+.068*cos(t*.76+clock);
	float b=.056*cos(t*.96+.77)+.069*sin(t*.64-clock);
	float u=(UV.x-.433+a*sqrt(h))/(.021+h*.105);
	float v=(UV.x-.577+b*sqrt(h))/(.017+h*.094);
	float streak=exp(-u*u)*(.72-.3*sin(t*1.633))+.6*exp(-v*v)*(.74+.24*sin(t*1.87));
	float strength=smoothstep(.01,.13,h)*(1.-smoothstep(.16,.92,h));
	ALBEDO=vec3(.97,.902,.736);
	ALPHA=.135*strength*streak;
}
