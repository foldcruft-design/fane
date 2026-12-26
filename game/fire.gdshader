shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float age;
uniform float strength;
varying float seed;
void vertex(){
	seed=float(INSTANCE_ID)*.735;
	vec2 s=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*s.x,0.),vec4(INV_VIEW_MATRIX[1].xyz*s.y,0.),vec4(INV_VIEW_MATRIX[2].xyz,0.),MODEL_MATRIX[3]);
}
void fragment(){
	float y=1.-UV.y;
	vec2 v=vec2(UV.x,UV.y+age*.66)+seed;
	float n=texture(grain,v*vec2(.65,.39)).r*.65+texture(grain,v*vec2(1.34,.83)+age*.22).r*.35;
	float curl=y*(.13*sin(seed*22.+age*4.8-y*5.)+.069*cos(age*7.+y*4.));
	float x=abs(UV.x-.5+curl+(n-.5)*y*.74);
	float shape=1.-y*.85-2.25*x+.98*(n-.58);
	float a=smoothstep(.15,.43,shape)*smoothstep(0.,.21,y)*(1.-smoothstep(.72,1.,y));
	ALBEDO=mix(vec3(1.,.049,.003),vec3(1.35,.49,.015),smoothstep(.23,.66,shape));
	ALBEDO=mix(ALBEDO,vec3(1.6,1.26,.59),smoothstep(.61,.91,shape));
	ALPHA=(a*.92+.08*smoothstep(.38,.99,shape))*strength*(1.-smoothstep(.33,.51,x))*smoothstep(.0,.13,y);
}
