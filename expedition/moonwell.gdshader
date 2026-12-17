shader_type spatial;
render_mode cull_disabled, unshaded;
uniform sampler2D valley : source_color, filter_linear_mipmap;
uniform float time_s;
uniform float nightmare;

float pool(vec2 q, vec2 radius) {
	vec2 d = q/radius;
	return exp(-dot(d,d));
}
float falls(vec2 p, vec2 start, vec2 end, float spread) {
	vec2 axis=end-start;
	float t=clamp(dot(p-start,axis)/dot(axis,axis),0.,1.);
	float x=length(p-start-axis*t)/spread;
	float shaft=1.-smoothstep(.36,1.,x);
	return shaft*(.46+.29*sin(t*14.-time_s*5.+x*2.)+.25*sin(t*28.-time_s*8.-x*4.));
}
void fragment() {
	vec2 p=UV;
	vec3 base=texture(valley,p).rgb;
	float flow=falls(p,vec2(.274,.087),vec2(.289,.225),.014)
		+falls(p,vec2(.19,.179),vec2(.201,.307),.012)
		+falls(p,vec2(.764,.079),vec2(.747,.225),.018)
		+falls(p,vec2(.933,.326),vec2(.918,.421),.012);
	base+=vec3(.10,.28,.37)*flow;
	vec2 edge=vec2(min(p.x,1.-p.x),p.y);
	float flame=pool(edge-vec2(.113,.365),vec2(.03,.102));
	float pulse=.75+.12*sin(time_s*5.1+p.x*7.)+.09*sin(time_s*10.);
	base+=vec3(.39,.15,.015)*flame*pulse;
	base+=vec3(.04,.16,.32)*pool(edge-vec2(.046,.61),vec2(.033,.105))*(.74+.25*sin(time_s*2.));
	base+=vec3(.04,.14,.25)*pool(p-vec2(.5,.865),vec2(.021,.048))*pulse;
	float disc=pool(p-vec2(.499,.079),vec2(.045,.121));
	base=mix(base,base*vec3(.98,.55,.89)+disc*vec3(.65,.01,.04),nightmare);
	ALBEDO=base;
}
