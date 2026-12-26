shader_type spatial;
render_mode cull_disabled;
uniform sampler2D brushed : repeat_enable, filter_linear_mipmap;
varying vec3 model_pos;
void vertex(){ model_pos=VERTEX; }
void fragment(){
	vec2 uv=vec2(model_pos.x+model_pos.y,model_pos.z);
	vec3 grain=texture(brushed,uv*vec2(1.7,.68)).xyz;
	float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	vec2 seam=fract(vec2(model_pos.z*1.18,atan(model_pos.y,model_pos.x)*1.91));
	float mask=1.-smoothstep(.024,.131,length(fwidth(model_pos)));
	float s=1.-smoothstep(.001,.012,min(seam.x,seam.y));
	float light=pow(clamp(dot(NORMAL,normalize(vec3(.11,.76,.53))),.0,1.),9.);
	ALBEDO=COLOR.rgb*(.78+.29*grain.z-.28*mask*s)+vec3(.18,.22,.27)*edge+light*vec3(.11,.12,.14);
	NORMAL=normalize(NORMAL+vec3(grain.xy-.5,.0)*.087);
	ROUGHNESS= .23+.34*grain.z;
	METALLIC=.21;
}
