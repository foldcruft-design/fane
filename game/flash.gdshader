shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float age;
varying float delay;
varying float seed;
void vertex() {
	seed=float(INSTANCE_ID)*.729;
	delay=.13*fract(seed);
	vec2 sc=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*sc.x,0.),vec4(INV_VIEW_MATRIX[1].xyz*sc.y,0.),vec4(INV_VIEW_MATRIX[2].xyz,0.),MODEL_MATRIX[3]);
}
void fragment(){
	float t=max(age-delay,0.);
	vec2 uv=UV-.5;
	float n=texture(grain,uv*.8+vec2(seed,t*.41)).r*.7+texture(grain,uv*2.7+vec2(t*.31,seed)).r*.3;
	float r=length(uv)*2.;
	float body=1.-smoothstep(.42,.91,r+(n-.45)*.7);
	float heat=clamp(1.2-t*1.23+n*.88-r*.84,0.,1.);
	vec3 col=mix(vec3(.71,.047,.003),vec3(1.,.46,.05),smoothstep(.14,.83,heat));
	col=mix(col,vec3(1.6,1.3,.73),smoothstep(.75,1.,heat));
	ALBEDO=col;
	ALPHA=body*(1.-smoothstep(.13,.88,t))*smoothstep(0.,.062,t);
}
