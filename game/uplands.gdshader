shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
uniform sampler2D relief : repeat_enable,filter_linear_mipmap;
uniform sampler2D rock : repeat_enable,filter_linear_mipmap;
varying vec3 loc;
varying vec3 slope;
void vertex(){
	loc=VERTEX;
	slope=NORMAL;
}
void fragment(){
	vec2 coord=loc.xz+loc.y*vec2(.54,.23);
	float mass=texture(relief,coord*.0036).r;
	float sand=texture(relief,coord*.04).r;
	float grit=texture(rock,vec2(loc.z+loc.x,loc.y)*.037).b;
	float cliff=smoothstep(.22,.65,1.-slope.y+mass*.38);
	vec3 meadow=mix(vec3(.094,.149,.062),vec3(.33,.376,.15),mass);
	vec3 stone=mix(vec3(.105,.113,.127),vec3(.37,.33,.282),sand);
	vec3 tint=mix(meadow,stone,cliff);
	float snow=smoothstep(108.,142.,loc.y+mass*35.-cliff*34.);
	ALBEDO=mix(tint,vec3(.78,.81,.84),snow)*(.51+.51*grit+.27*sand);
	ROUGHNESS=.93;
	if(!FRONT_FACING) NORMAL=-NORMAL;
}
