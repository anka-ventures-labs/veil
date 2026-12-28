shader_type spatial;
render_mode cull_disabled,unshaded,fog_disabled,shadows_disabled;
uniform float beat;
uniform float different;
varying float shade;
void vertex(){
	float wave = UV.x;
	float a=wave*12.1+different-beat*5.7+.85*UV.y;
	VERTEX.z+=wave*(.285*sin(a)+.091*cos(a*1.75+beat*2.79)+.53);
	VERTEX.y+=wave*(.72+.11*cos(a)-.28*wave)+wave*wave*.142*sin(beat*2.1);
	VERTEX.x-=(.154+.071*sin(a))*wave;
	shade=.71+.165*cos(a)+.086*sin(a*1.75+beat*2.79);
}
void fragment(){
	vec2 d=abs(UV-.5);
	float border=max(d.x,d.y);
	if(UV.x>.84+(.28*abs(UV.y-.5)))discard;
	vec3 c=vec3(.348,.028,.021);
	if((border>.42&&border<.435)||border>.478)c=vec3(.083,.062,.039);
	vec2 emblem=abs((UV-vec2(.397,.501))*vec2(1.,1.12));
	float edge=max(emblem.x,emblem.y);
	if((edge>.173&&edge<.19)||(edge<.142&&min(emblem.x,emblem.y)<.036))c=vec3(.816,.492,.229);
	ALBEDO=mix(c*shade,vec3(.65,.441,.273),.038+.26*(1.-exp(.0-.0065*length(VERTEX))));
}
