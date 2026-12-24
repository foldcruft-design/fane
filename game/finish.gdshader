shader_type spatial;
render_mode cull_disabled;
uniform sampler2D brushed : repeat_enable, filter_linear_mipmap;
varying vec3 model_pos;
void vertex(){ model_pos=VERTEX; }
void fragment(){
	vec2 uv=vec2(model_pos.x+model_pos.y,model_pos.z);
	vec3 grain=texture(brushed,uv*vec2(1.7,.68)).xyz;
	float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	ALBEDO=COLOR.rgb*(.85+.24*grain.z)+vec3(.115,.16,.19)*edge;
	ROUGHNESS=.31+.42*grain.z;
	METALLIC=.21;
}
