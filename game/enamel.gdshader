shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
global uniform float night_glow;
varying vec3 local;
varying vec3 normal_world;
void vertex(){
	local=VERTEX;
	normal_world=mat3(MODEL_MATRIX)*NORMAL;
}
void fragment(){
	vec3 p=local;
	vec3 n=normalize(normal_world);
	vec3 dir=normalize(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL));
	float elev=smoothstep(-.26,.37,dir.y);
	vec3 sky=mix(vec3(.045,.065,.09),vec3(.39,.62,.82),elev);
	float rim=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);
	float cockpit=step(.94,p.y)*step(abs(p.z),.66)*step(-1.3,p.x)*step(p.x,3.8);
	vec2 uv=vec2(p.x-abs(p.z)*.38,abs(p.z)+p.y*.6);
	vec2 lines=abs(fract(uv*vec2(.55,.67))-.5);
	float gap=min(lines.x,lines.y);
	float line=1.-smoothstep(.006,.019,gap);
	float fine=1.-smoothstep(20.,88.,length(VERTEX));
	float rivet=(1.-smoothstep(.007,.016,abs(gap-.031)))*step(.83,fract((uv.x+uv.y)*6.));
	float mask=clamp(smoothstep(.5,.8,abs(p.z))+.22,0.,1.)*(1.-cockpit);
	float tone=0.93+.055*cos(floor(uv.x*.55)+floor(uv.y*.67)*5.5);
	vec3 paint=COLOR.rgb*tone*(1.-mask*fine*(.48*line+.25*rivet));
	paint*=.86+.14*n.y;
	ALBEDO=paint;
	ROUGHNESS=mix(.54,.18,cockpit);
	METALLIC=.19;
	EMISSION=sky*(.05+.19*rim+cockpit*.38)*(1.-.77*night_glow);
}
