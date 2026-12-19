shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, fog_disabled;
void vertex(){
	MODELVIEW_MATRIX=mat4(vec4(1.,0.,0.,0.),vec4(0.,1.,0.,0.),vec4(0.,0.,1.,0.),MODELVIEW_MATRIX[3]);
}
void fragment(){
	float a=max(0.,1.-distance(UV,vec2(.5))*2.);
	ALBEDO=vec3(1.,.31,.055);
	ALPHA=a*a*.51;
}
