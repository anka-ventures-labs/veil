shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;
// A fast portrait lens and the print of it. The focus distance is driven by
// the camera marks. The letterbox and subtitles are drawn later by the page.
uniform sampler2D plate : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D field : hint_depth_texture, repeat_disable, filter_nearest;
uniform float focal = 1.0;
uniform float aperture = .8;
uniform float grade = 0.0;
uniform float shear = 0.0;
uniform float after_light = 0.0;
uniform float clock = 0.0;
uniform vec2 hand = vec2(.5,.5);
// Rays through the iris, and the largest circle in pixels of a 1080 picture.
uniform int rays = 28;
uniform float circle = 11.0;
// The print. Contrast turns about middle grey, so faces stay where they were lit.
uniform float contrast = 1.14;
uniform float saturation = 1.0;
uniform float halation = .16;
uniform float vignette = .62;
uniform float fringe = 1.0;
uniform float bite = .32;
uniform float gain = 1.0;
uniform vec3 shade_tint = vec3(.98,1.0,1.03);
uniform vec3 light_tint = vec3(1.05,1.005,.94);

void vertex(){
	POSITION=vec4(VERTEX.xy,1.0,1.0);
}

float noise(vec2 p){
	vec3 v=fract(vec3(p.xyx)*.1031);
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}

float depth_at(vec2 uv, vec2 inv2_zw, vec2 inv3_zw){
	float raw = textureLod(field,uv,0.).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		raw = raw * 2. - 1.;
	#endif
	vec2 zw = inv2_zw * raw + inv3_zw;
	return -zw.x/max(.00001,zw.y);
}

// The circle a point is spread to, 0 to 1. Faces have depth: what lies
// a hand before or behind the eyes is still sharp.
float spread(float z){
	float near=smoothstep(.20,1.05,(focal-z)/max(.36,focal));
	float far=smoothstep(.16,1.75,(z-focal)/max(.42,focal));
	return aperture*max(near*.8,far);
}

void fragment(){
	vec2 uv = SCREEN_UV;
	vec2 inv2_zw = INV_PROJECTION_MATRIX[2].zw;
	vec2 inv3_zw = INV_PROJECTION_MATRIX[3].zw;
	float dist = 0.;
	float slip = 0.;
	float crack = 0.;
	float rift = 0.;
	vec2 src = uv;
	if(shear > .0001){
		vec2 ray = (uv-hand)*vec2(VIEWPORT_SIZE.x/VIEWPORT_SIZE.y,1.);
		dist = length(ray);
		slip = smoothstep(.0,.49,shear)*(1.-smoothstep(.57,1.16,shear));
		float q = dist-.016-.845*shear;
		// Torn along its length: the ring is not a circle but a crack that runs round.
		float ang = atan(ray.y,ray.x);
		crack = .5*noise(floor(vec2(ang*23.,clock*19.)))+.5*noise(floor(vec2(ang*71.,clock*31.)));
		rift = exp(-48.*abs(q+(crack-.5)*.035*slip))*.88*slip;
		src = uv+ray*(.047*rift+.024*slip);
	}
	float z=depth_at(uv,inv2_zw,inv3_zw);
	float blur=spread(z);
	vec3 c=textureLod(plate,src,0.).rgb;
	vec2 px=1./VIEWPORT_SIZE;
	float unit=VIEWPORT_SIZE.y/1080.;
	float reach=circle*unit*aperture;
	if(reach>.4) {
		vec3 sum=c;
		float all=1.;
		float turn=noise(FRAGCOORD.xy)*6.2831;
		float widest=0.;
		float inv_rays=1./float(rays);
		float inv_ap=1./max(aperture,.001);
		vec2 tap_scale=vec2(.90,1.06)*reach*px;
		float a0=turn*.18;
		vec2 dir=vec2(cos(a0),sin(a0));
		const mat2 GOLDEN_ROT=mat2(vec2(-.73736667,.67549270),vec2(-.67549270,-.73736667));
		float z_near=z-.06*z;
		for(int i=0;i<rays;i++){
			float r=sqrt((float(i)+.5)*inv_rays);
			vec2 at=src+dir*r*tap_scale;
			dir=GOLDEN_ROT*dir;
			float zz=depth_at(at,inv2_zw,inv3_zw);
			float s=spread(zz);
			// A sharp face does not bleed into what lies behind it. Whatever is
			// soft and nearer is spread over what is behind.
			float own=zz>z_near ? min(s,blur) : s;
			float covers=smoothstep(r-.16,r+.02,own*inv_ap);
			if(covers>.0001){
				vec3 t=min(textureLod(plate,at,0.).rgb,vec3(2.2));
				covers*=1.+.5*smoothstep(1.,2.2,dot(t,vec3(.33)));
				sum+=t*covers;
				all+=covers;
				widest=max(widest,covers);
			}
			// Sharp here, and nothing soft in any quadrant round it: the rest would add nothing.
			if(i==3&&blur<.015&&widest<.02){break;}
		}
		if(widest>.0001||blur>.0001){
			c=mix(c,sum/all,clamp(max(blur*3.,widest*.9),0.,1.));
		}
	}
	float sharp=1.-smoothstep(.02,.16,blur);
	vec2 edge=uv-.5;
	float rr=dot(edge,edge);
	if(sharp>.001){
		if(fringe>0.){
			// Red and blue part a little toward the corners.
			vec2 split=edge*rr*.0075*fringe*(1.+slip*9.);
			c.r=mix(c.r,textureLod(plate,src+split,0.).r,sharp);
			c.b=mix(c.b,textureLod(plate,src-split,0.).b,sharp);
		}
		if(bite>0.){
			// The eyes and the pores of whoever is in focus.
			vec3 around=textureLod(plate,src+vec2(px.x,0.),0.).rgb+textureLod(plate,src-vec2(px.x,0.),0.).rgb+textureLod(plate,src+vec2(0.,px.y),0.).rgb+textureLod(plate,src-vec2(0.,px.y),0.).rgb;
			vec3 more=clamp((c*4.-around)*bite,-c*.22,c*.22);
			c+=more*sharp;
		}
	}
	if(halation>0.){
		// Light that goes through the film, off its back, and comes again red.
		vec3 h=vec3(0.);
		h+=max(textureLod(plate,src,4.).rgb-.85,vec3(0.));
		h+=max(textureLod(plate,src,5.).rgb-.75,vec3(0.))*.8;
		h=min(h,vec3(2.5));
		c+=vec3(1.,.40,.17)*dot(h,vec3(.4,.4,.2))*halation;
	}
	if(OUTPUT_IS_SRGB)c=pow(max(c,vec3(.0)),vec3(2.2));
	c*=gain;
	// The curve of the print, in light and not in code values (fused gamma + contrast).
	c=.45864604*pow(max(c,vec3(1e-5))*5.5555556,vec3(contrast*.4545));
	float y=dot(c,vec3(.2126,.7152,.0722));
	c=mix(vec3(y),c,.94*saturation);
	float cold=1.-smoothstep(.03,.42,y);
	float hot=smoothstep(.22,.90,y);
	c*=mix(vec3(1.),shade_tint,cold*.75);
	c+=cold*vec3(.006,.007,.009);
	c*=mix(vec3(1.),light_tint,hot*mix(1.,.6,grade));
	c*=1.-vignette*smoothstep(.02,.62,rr*1.25);
	if(shear>.0001||after_light>.0001){
		float skin=exp(-17.*dist)*smoothstep(.01,.43,shear);
		float arc=rift*(.42+.5*crack)+skin*.95;
		c+=vec3(.30,.70,.95)*arc;
		c+=.089*slip*vec3(.30,.70,1.0);
		float bleach=max(after_light,smoothstep(.74,1.03,shear));
		c=mix(c,vec3(.91,.958,.986),bleach);
	}
	// Grain sits in the middle tones, two pixels wide on a large screen.
	float g=noise(floor(uv*VIEWPORT_SIZE/max(1.,unit*1.2))+floor(clock*24.)*7.31)-.5;
	c+=g*.022*(1.-smoothstep(.45,1.,y))*smoothstep(.0,.12,y);
	if(!OUTPUT_IS_SRGB)c=pow(max(c,vec3(.0)),vec3(2.2));
	ALBEDO=c;
	ALPHA=1.;
}
