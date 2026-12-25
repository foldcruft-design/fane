shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform sampler2D turbulence : filter_linear_mipmap,repeat_enable;
uniform vec3 tint : source_color;
uniform float clock;
void fragment(){
	float noise=texture(turbulence,UV*.63+vec2(.07,clock*2.4)).r;
	float jet=clamp(1.-UV.y*.95+.34*(noise-.5),0.,1.);
	ALBEDO=mix(tint,vec3(1.,.98,.83),jet*jet)*1.32;
	ALPHA=.76*jet;
}
