shader_type sky;
uniform vec3 zenith : source_color;
uniform vec3 horizon : source_color;
uniform vec3 vapor : source_color;
uniform sampler2D field : repeat_enable,filter_linear_mipmap;
uniform float overcast;
uniform float daylight;
uniform int layers=4;
void sky(){
	vec3 dir=EYEDIR;
	vec3 c=mix(horizon,zenith,smoothstep(0.,.70,max(dir.y,0.)));
	float sun=max(dot(dir,LIGHT0_DIRECTION),0.);
	c+=vec3(1.,.76,.43)*(pow(sun,170.)*.63+smoothstep(.9988,.9998,sun))*daylight;
	if(dir.y>.018){
		vec2 ray=dir.xz/max(.045,dir.y);
		vec2 drift=vec2(TIME*.00092,.00022*TIME);
		float density=0.;
		float lit=0.;
		for(int i=0;i<6;i++){
			if(i>=layers)break;
			float z=(float(i)+.5)/float(layers);
			vec2 uv=ray*(.098+z*.021)+drift;
			float n=textureLod(field,uv,0.).r*.76+.24*textureLod(field,uv*4.31+drift*2.+z*.02,0.).r;
			float shade=textureLod(field,uv+vec2(.008,.006),0.).r;
			float d=smoothstep(.46,.65,n+overcast*.27-.11*abs(z-.5))*2.1/float(layers);
			lit+=max(0.,1.-density)*d*clamp(.76+(n-shade)*1.47-z*.24,.25,1.);
			density+=max(0.,1.-density)*d;
		}
		vec3 tint=mix(zenith*.7,vapor,clamp(lit/max(.001,density)+.28*sun,.0,1.))*(1.-overcast*.37);
		c=mix(c,tint,clamp(density,0.,1.)*smoothstep(.02,.17,dir.y));
	}
	COLOR=c;
}
