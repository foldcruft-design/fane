shader_type sky;
uniform vec3 zenith : source_color;
uniform vec3 horizon : source_color;
uniform vec3 vapor : source_color;
uniform sampler2D field : repeat_enable,filter_linear_mipmap;
uniform float overcast;
uniform float daylight;
uniform int layers=4;
float stars(vec2 p){
	vec2 id=floor(p);
	float n=fract(sin(dot(id,vec2(144.7,62.9)))*14215.);
	return smoothstep(.991,1.,n)*(1.-smoothstep(.0,.23,length(fract(p)-.5)));
}
void sky(){
	vec3 dir=EYEDIR;
	float alt=max(dir.y,0.);
	vec3 c=mix(horizon,zenith,smoothstep(0.,.72,pow(alt,.73)));
	float sun=max(dot(dir,LIGHT0_DIRECTION),0.);
	c+=vec3(1.,.79,.51)*(pow(sun,12.)*.22+pow(sun,178.)*.72+smoothstep(.99951,.99988,sun)*1.6)*daylight;
	if(alt>.003){
		c+=vec3(.85,.91,1.)*(stars(dir.xz*210./(.58+alt))*.69+smoothstep(.9995,.9998,sun))*(1.-daylight)*smoothstep(.07,.34,alt);
		vec2 ray=dir.xz/(alt+.22);
		vec2 drift=vec2(TIME*.00106,.00026*TIME);
		float lod=mix(3.4,.62,smoothstep(.01,.45,alt));
		float opacity=0.;
		float light=0.;
		for(int i=0;i<6;i++){
			if(i>=layers)break;
			float z=(float(i)+.5)/float(layers);
			vec2 uv=ray*(.064+z*.006)+drift;
			float n=textureLod(field,uv,lod).b*.68+.32*textureLod(field,uv*2.51+drift+z*.007,lod+1.).b;
			float shade=textureLod(field,uv+.009*LIGHT0_DIRECTION.xz,lod+.7).b;
			float d=smoothstep(.414,.65,n+overcast*.24-.1*abs(z-.5))*2.15/float(layers);
			float weight=clamp(d,0.,1.)*(1.-opacity);
			light+=weight*clamp(.84+(n-shade)*1.85-z*.52,.1,1.);
			opacity+=weight;
		}
		vec3 tint=mix(zenith*.67,vapor,clamp(light/max(.001,opacity)+.21*sun,0.,1.))*(1.-overcast*.43);
		c=mix(c,tint,opacity*smoothstep(.01,.17,alt));
	}
	COLOR=c;
}
