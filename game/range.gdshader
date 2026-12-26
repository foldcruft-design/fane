shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D strata:repeat_enable, filter_linear_mipmap;
uniform bool alpine;
uniform bool coast;
varying vec3 world;
varying vec3 norm;
void vertex(){
	world=VERTEX;
	norm=NORMAL;
}
void fragment(){
	vec2 st=vec2(world.x*.81+world.z*.64,world.y+world.x*.18-world.z*.22);
	vec3 grain=texture(strata,st*.006).rgb;
	float veins=texture(strata,st*vec2(.002,.003)).b;
	float slope=clamp(abs(norm.y)+.41*(veins-.5),0.,1.);
	float h=world.y+grain.b*35.-veins*41.;
	vec3 cliff=mix(vec3(.16,.18,.21),vec3(.52,.46,.39),clamp(.24+veins*.69,0.,1.));
	vec3 tree=coast?vec3(.25,.28,.18):vec3(.13,.21,.17);
	vec3 hill=mix(cliff,tree,smoothstep(.44,.9,slope)*(1.-smoothstep(70.,176.,h)));
	float snow=smoothstep(alpine?146.:188.,alpine?190.:229.,h+slope*44.-23.);
	hill=mix(hill,vec3(.91,.93,.93),snow*smoothstep(.23,.71,slope));
	NORMAL=normalize(NORMAL + vec3(grain.xy-.5,0.)*.29);
	ALBEDO=hill*(.66+.6*grain.b);
	ROUGHNESS=.94;
}
