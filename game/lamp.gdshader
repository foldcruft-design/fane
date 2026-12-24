shader_type spatial;
global uniform float night_glow;
void fragment(){
	ALBEDO=COLOR.rgb*.42;
	EMISSION=COLOR.rgb*smoothstep(.2,.7,night_glow)*2.;
}
