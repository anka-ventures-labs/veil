shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;
// A portrait lens with the focus distance driven by the camera marks.
// The letterbox and subtitles are drawn later by the page.
uniform sampler2D plate : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D field : hint_depth_texture, repeat_disable, filter_nearest;
uniform float focal = 1.0;
uniform float aperture = .8;
uniform float grade = 0.0;
uniform float shear = 0.0;
uniform float after_light = 0.0;
uniform float clock = 0.0;
uniform vec2 hand = vec2(.5,.5);

void vertex(){
	POSITION=vec4(VERTEX.xy,1.0,1.0);
}

float noise(vec2 p){
	vec3 v=fract(vec3(p.xyx)*.1031);
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}

void fragment(){
	vec2 uv = SCREEN_UV;
	vec2 ray = (uv-hand)*vec2(VIEWPORT_SIZE.x/VIEWPORT_SIZE.y,1.);
	float dist = length(ray);
	float raw = textureLod(field,uv,0.).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		vec3 ndc=vec3(uv,raw)*2.-1.;
	#else
		vec3 ndc=vec3(uv*2.-1.,raw);
	#endif
	vec4 view=INV_PROJECTION_MATRIX*vec4(ndc,1.);
	float z=-view.z/max(.00001,view.w);
	float slip=smoothstep(.0,.49,shear)*(1.-smoothstep(.57,1.16,shear));
	float b=smoothstep(.28,1.55,abs(z-focal)/max(.41,focal));
	float blur=aperture*b;
	float q=dist-.016-.845*shear;
	float rift=exp(-48.*abs(q))*.88*slip;
	vec2 src=uv+ray*(.047*rift+.024*slip);
	vec3 c=textureLod(plate,src,0.).rgb;
	if(blur>.006) {
		vec2 rad=vec2(.84+blur*2.8)/VIEWPORT_SIZE*clamp(VIEWPORT_SIZE.y/765.,.71,2.68);
		vec2 a=vec2(.73,.34)*rad;
		vec2 b1=vec2(.34,-.73)*rad;
		vec2 e=vec2(.965,.12)*rad;
		vec2 f=vec2(.12,-.965)*rad;
		vec3 ac=textureLod(plate,src+a,0.).rgb+textureLod(plate,src-a,0.).rgb;
		ac+=textureLod(plate,src+b1,0.).rgb+textureLod(plate,src-b1,0.).rgb;
		ac+=textureLod(plate,src+e,0.).rgb+textureLod(plate,src-e,0.).rgb;
		ac+=textureLod(plate,src+f,0.).rgb+textureLod(plate,src-f,0.).rgb;
		c=mix(c,ac*.125,.86*blur);
	}
	if(!OUTPUT_IS_SRGB)c=pow(max(c,vec3(.0)),vec3(.4545));
	float y=dot(c,vec3(.2126,.7152,.0722));
	float cold=1.-smoothstep(.04,.38,y);
	float hot=smoothstep(.13,.83,y);
	vec3 warm=mix(vec3(1.044,1.013,.972),vec3(1.015,1.0,.968),grade);
	c=mix(vec3(y),c,.913);
	c+=cold*vec3(.011,.037,.051);
	c=mix(c,c*warm,hot);
	float vignette=dot(uv-.5,uv-.5);
	c*=1.-.44*vignette;
	float skin=exp(-17.*dist)*smoothstep(.01,.43,shear);
	float arc=rift*.47+skin*.95;
	c+=vec3(.38,.733,.857)*arc;
	c+=.089*slip*vec3(.35,.76,.96);
	float bleach=max(after_light,smoothstep(.74,1.03,shear));
	c=mix(c,vec3(.91,.958,.986),bleach);
	c+=(noise(floor(uv*VIEWPORT_SIZE)+floor(clock*24.)*.0567)-.5)*.0097;
	if(!OUTPUT_IS_SRGB)c=pow(max(c,vec3(.0)),vec3(2.2));
	ALBEDO=c;
	ALPHA=1.;
}
