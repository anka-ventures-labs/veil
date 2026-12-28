shader_type spatial;
render_mode cull_disabled,unshaded,fog_disabled,shadows_disabled;
// Slightly blue stone under the warm air on the far side of the wall.
uniform float heat = 0.;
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
	c+=vec3(.043,.051,.069)*(.55+.23*n.y);
	float haze = (.38+.35*heat)*(1.-exp(.0-.0066*length(VERTEX)));
	haze+=.17*(1.-smoothstep(.0,7.,local.y));
	c=mix(c,vec3(.73,.523,.331),haze);
	ALBEDO=c;
}
