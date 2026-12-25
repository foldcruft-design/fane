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
uniform bool chimney=false;
uniform bool sediment=false;
global uniform float night_glow;
void fragment(){
	vec2 p=UV-.5;
	float time=age*(chimney?.093:.062);
	vec2 scroll=vec2(seed*.79+time*.22,seed+time);
	vec2 a=texture(grain,p*.14+scroll).rg;
	vec2 warp=p+(a-.5)*.24;
	float n=texture(grain,warp*.21+scroll).r;
	float d=texture(grain,warp*.49+scroll*1.58).r;
	float volume=smoothstep(.02,.38,.45-length(warp)+(n-.5)*.41+.09*(d-.5));
	float rim=clamp(.19+.79*n-.5*p.y+.15*d,.0,1.);
	vec3 base=chimney?vec3(.052,.049,.048):vec3(.238,.193,.151);
	vec3 lit=chimney?vec3(.34,.345,.36):vec3(.73,.65,.53);
	vec3 soot=mix(base,lit,rim*rim)*(1.-.52*night_glow);
	float flash=chimney||sediment?0.:1.-smoothstep(.08,.81,age+seed*.009);
	ALBEDO=mix(soot,mix(vec3(1.,.19,.035),vec3(1.,.78,.44),smoothstep(.27,.75,n)),flash);
	ALPHA=volume*(chimney?.43:sediment?.31:.62)*(chimney?1.:1.-smoothstep(1.39,4.36,age))*(1.-smoothstep(.41,.5,length(p)));
}
