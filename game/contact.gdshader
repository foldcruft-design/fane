shader_type spatial;
render_mode unshaded,depth_draw_never;
void fragment(){
	ALBEDO=vec3(.018,.025,.02);
	ALPHA=.33*(1.-smoothstep(.08,.5,length(UV-.5)));
}
