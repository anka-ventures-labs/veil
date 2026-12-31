shader_type spatial;
render_mode cull_disabled,unshaded,fog_disabled,shadows_disabled;
// Slightly blue stone under the warm air on the far side of the wall.
uniform float heat = 0.;
uniform sampler2DArray surface_albedo : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2DArray surface_relief : hint_default_white, repeat_enable, filter_linear_mipmap;
varying vec3 local;
varying vec3 normal;

void vertex() {
	local = VERTEX;
	normal = NORMAL;
}

float grain(vec3 v) {
	vec3 u = fract(floor(v) * vec3(.3127,.2381,.3979));
	u += dot(u,u.zxy+41.71);
	return fract((u.x+u.y)*u.z);
}

void fragment() {
	vec3 n = normalize(normal);
	vec3 c = COLOR.rgb;
	// Weather, from the scans of plaster and rock, laid on from three sides.
	vec3 w = abs(n);
	w /= w.x + w.y + w.z;
	vec4 r = vec4(0.);
	float tone = 0.;
	for (int i = 0; i < 2; i++) {
		float size = i == 0 ? 2.6 : .62;
		vec3 q = local / size;
		float layer = i == 0 ? 19. : 1.;
		vec4 one = texture(surface_relief, vec3(q.zy, layer)) * w.x + texture(surface_relief, vec3(q.xz, layer)) * w.y + texture(surface_relief, vec3(q.xy, layer)) * w.z;
		vec3 dye = texture(surface_albedo, vec3(q.zy, layer)).rgb * w.x + texture(surface_albedo, vec3(q.xz, layer)).rgb * w.y + texture(surface_albedo, vec3(q.xy, layer)).rgb * w.z;
		tone += dot(dye, vec3(.33)) / dot(textureLod(surface_albedo, vec3(.5, .5, layer), 9.).rgb, vec3(.33)) * .5;
		r += one * .5;
	}
	n = normalize(n + vec3((r.x * 2. - 1.) * .9, (r.y * 2. - 1.) * .9, (r.x - r.y) * .7));
	c *= mix(.62, 1.2, clamp(tone * .7, 0., 1.)) * mix(.7, 1.05, r.w);
	float side = max(.0,dot(n,vec3(-.667,.341,-.663)));
	float rim = .7+.3*smoothstep(.0,2.,local.y);
	float mortar = .0;
	float brick = .0;
	if (local.y<=10.65 && abs(n.y)<.05 && abs(local.x)>7.){
		vec2 p=vec2(local.x*.62, local.y*1.39);
		p.x+=.52*mod(floor(p.y),2.);
		vec2 q=abs(fract(p)-.5);
		mortar=(1.-smoothstep(.013,.07,.5-max(q.x,q.y)))*(1.-smoothstep(37.,123.,-VERTEX.z));
		brick=grain(vec3(floor(p),.4))-.5;
	}
	float stone=grain(local*1.116)*.091+.081*grain(local*3.41);
	float shade=.19+.18*max(n.y,.0)+.64*side;
	c*=shade*rim*(.84+stone+.36*brick)*(1.-mortar*.57);
	c+=vec3(.040,.041,.046)*(.55+.23*n.y);
	float haze = (.30+.35*heat)*(1.-exp(.0-.0066*length(VERTEX)));
	haze+=.17*(1.-smoothstep(.0,7.,local.y));
	c=mix(c,vec3(.73,.523,.331),haze);
	ALBEDO=c;
}
