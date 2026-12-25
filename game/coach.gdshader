shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
uniform bool window;
global uniform float night_glow;
global uniform float rain_wet;
varying vec3 local;
varying vec3 up;
void vertex(){
	local=VERTEX;
	up=normalize(mat3(MODEL_MATRIX)*NORMAL);
}
void fragment(){
	vec3 dir=normalize(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL));
	float horizon=smoothstep(-.23,.38,dir.y);
	float fresnel=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);
	float city=step(.49,fract(dir.x*7.+dir.z*4.))*smoothstep(-.1,.04,dir.y)*(1.-smoothstep(.07,.22,dir.y));
	vec3 sky=mix(vec3(.12,.115,.09),vec3(.36,.57,.71),horizon);
	sky*=1.-city*.53;
	sky+=vec3(.45,.32,.17)*pow(max(0.,dir.x*.65+dir.y*.76),12.);
	float crease=1.-smoothstep(.0,.018,abs(local.y-.13));
	float doors=1.-smoothstep(.0,.006,min(abs(local.z-.02),abs(local.z-.28)));
	float seam=max(doors,crease)*smoothstep(.45,.48,abs(local.x));
	vec3 paint=COLOR.rgb*(.82+.19*local.y+.23*up.y);
	ALBEDO=paint*(1.-seam*.53);
	METALLIC=window?.18:.36;
	ROUGHNESS=(window?.13:.24)-.08*rain_wet;
	EMISSION=sky*(.83-.64*night_glow)*(window?.81:(.12+fresnel*.37))*(1.-.6*seam);
	if(!FRONT_FACING) NORMAL=-NORMAL;
}
