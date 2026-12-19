shader_type sky;
uniform float night = 0.;
uniform vec3 sun_dir = vec3(0.305,0.155,-0.94);
float hash(vec2 p) {
	return fract(sin(dot(p,vec2(41.13,78.63)))*4385.135);
}
float noise(vec2 p){
	vec2 a=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(a),hash(a+vec2(1.,0.)),f.x),mix(hash(a+vec2(0.,1.)),hash(a+1.),f.x),f.y);
}
void sky() {
	vec3 d=EYEDIR;
	float h=max(d.y,0.0);
	float s=distance(d,normalize(sun_dir));
	vec3 c=mix(vec3(1.,.65,.435),vec3(.235,.385,.54),smoothstep(.0,.36,h));
	c=mix(c,vec3(.083,.175,.288),smoothstep(.26,.90,h));
	vec2 p=d.xz/(h+.09)*vec2(4.,9.);
	float n=noise(p)*.6+noise(p*2.2)*.3+noise(p*5.2)*.1;
	c=mix(c,vec3(.95,.69,.56),smoothstep(.51,.76,n)*.64*(1.-smoothstep(.2,.61,h)));
	c+=vec3(.42,.21,.05)*exp(-s*4.);
	c+=vec3(.36,.27,.15)*exp(-s*13.);
	c=mix(c,vec3(1.,.99,.85),1.-smoothstep(.054,.056,s));
	vec3 blue=mix(vec3(.25,.354,.459),vec3(.03,.061,.134),smoothstep(.0,.52,h));
	blue+=vec3(.096,.142,.195)*smoothstep(.5,.8,n);
	vec2 cell=p*vec2(45.,20.);
	blue+=smoothstep(.985,1.,hash(floor(cell)))*(1.-smoothstep(.0,.14,distance(fract(cell),vec2(.5))))*smoothstep(.09,.31,h);
	float moon=distance(d,normalize(vec3(.28,.228,-1.)));
	blue+=vec3(.54,.72,.84)*exp(-moon*11.);
	blue=mix(blue,vec3(.89,.99,1.),1.-smoothstep(.04,.042,moon));
	COLOR=mix(c,blue,night);
}
