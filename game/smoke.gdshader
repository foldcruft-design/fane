shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float age;
varying float seed;
void vertex(){
	seed=float(INSTANCE_ID)*.735;
	vec3 dims=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),1.);
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*dims.x,0.),vec4(INV_VIEW_MATRIX[1].xyz*dims.y,0.),vec4(INV_VIEW_MATRIX[2].xyz,0.),MODEL_MATRIX[3]);
}
void fragment(){
	vec2 uv=UV-.5;
	float n=texture(grain,UV*.63+vec2(seed,age*.07)).r*.75+texture(grain,UV*1.52-seed).r*.25;
	float f = clamp((.46-length(uv)) *3.3 + n*1.93 - 1.01,0.,1.);
	float flash=1.-smoothstep(.18,.93,age+seed*.009);
	vec3 soot=mix(vec3(.112,.101,.097),vec3(.69,.64,.584),n*1.46-uv.y*.39);
	ALBEDO=mix(soot,mix(vec3(1.,.207,.035),vec3(1.,.947,.59),smoothstep(.27,.75,n)),flash);
	ALPHA = f*(1.-smoothstep(1.05,3.8,age))*.83;
}
