shader_type sky;
uniform vec3 zenith : source_color;
uniform vec3 horizon : source_color;
uniform vec3 vapor : source_color;
uniform float daylight;
float hash(vec2 p) {
	vec3 v = fract(vec3(p.xyx)*0.1031);
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float noise2(vec2 uv) {
	vec2 cell = floor(uv);
	vec2 f = fract(uv);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash(cell),hash(cell+vec2(1.,0.)),f.x),
	           mix(hash(cell+vec2(0.,1.)),hash(cell+vec2(1.)),f.x),f.y);
}
void sky(){
	vec3 dir=EYEDIR;
	vec3 c = mix(horizon,zenith,smoothstep(0.,.66,max(dir.y,0.)));
	if (dir.y>.035){
		vec2 uv = dir.xz/max(dir.y,.035)*1.42;
		float n = noise2(uv)*.54 + noise2(uv*2.15)*.27 + noise2(uv*4.52)*.13 + noise2(uv*9.13)*.06;
		float clouds = smoothstep(.49,.8,n)*smoothstep(.05,.24,dir.y);
		c = mix(c,vapor,clouds*.82);
	}
	float sun = max(dot(dir,LIGHT0_DIRECTION),0.0);
	c += vec3(1.,.79,.49)*(pow(sun,350.)*.5+smoothstep(.9994,.9997,sun))*daylight;
	COLOR = c;
}
