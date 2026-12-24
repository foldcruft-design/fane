shader_type spatial;
render_mode cull_disabled,diffuse_lambert;
uniform sampler2D leaves: repeat_enable,filter_linear_mipmap;
global uniform float rain_wet;
varying vec3 p;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float wind=sin(p.x*.59+p.y*1.16+p.z*.32+TIME*1.86)+.38*cos(p.z*1.9+TIME*3.);
	float n=textureLod(leaves,vec2(p.x+p.z,p.y)*.34,2.).r;
	VERTEX*=.79+n*.44;
	VERTEX.x+=wind*(VERTEX.y+.55)*(.024+.022*rain_wet);
}
void fragment(){
	vec2 uv=vec2(p.x+p.z,p.y+p.z*.37);
	float n=texture(leaves,uv*.42).r;
	float edge=1.-abs(dot(NORMAL,VIEW));
	if(n<.23+edge*.19 && length(VERTEX)<85.) discard;
	ALBEDO=COLOR.rgb*(.46+.8*n+.25*NORMAL.y)*(1.-.18*rain_wet);
	ROUGHNESS=.86-rain_wet*.2;
}
