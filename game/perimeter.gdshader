shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
global uniform float rain_wet;
uniform sampler2D substrate: repeat_enable, filter_linear_mipmap;
uniform sampler2D aggregate: repeat_enable, filter_linear_mipmap;
uniform sampler2D cover: repeat_enable, filter_linear_mipmap;
uniform sampler2D clouds: repeat_enable, filter_linear_mipmap;
uniform vec3 deep:source_color;
uniform vec3 trace:source_color;
uniform vec3 moss:source_color;
uniform int site;
varying vec3 loc;
void vertex(){
	loc=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 p=loc.xz;
	vec2 drift=texture(clouds,p*.00081).rg-.5;
	float w=texture(clouds,p*.00172+drift*.039).b;
	float t=texture(clouds,p*.0045).b;
	vec2 uv=(p+drift*.215)*.037;
	vec3 a=texture(substrate,uv).rgb;
	vec3 b=texture(aggregate,uv.yx*1.63).rgb;
	vec3 c=texture(cover,uv*.86).rgb;
	float blend=smoothstep(.34,.66,t+.29*(b.z-.5));
	float mask=smoothstep(.32,.68,w+.27*(c.z-.5));
	if(site==2) mask=mix(mask,.82+.18*cos(p.x*.9),.29);
	if(site==5) mask*=smoothstep(.0,140.,abs(p.x)-130.);
	vec3 tile=mix(mix(a,b,blend),c,mask);
	vec3 tint=mix(mix(deep,trace,blend),moss,mask);
	float wet=rain_wet*smoothstep(.2,.8,t);
	ALBEDO=tint*(.64+.41*w+.37*tile.b)*(1.-wet*.24);
	NORMAL_MAP=vec3(tile.rg,1.);
	NORMAL_MAP_DEPTH=.55;
	ROUGHNESS=.79+.16*tile.b-.43*wet;
	AO=.7+.3*tile.b;
}
