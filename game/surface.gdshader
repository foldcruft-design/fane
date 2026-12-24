shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool tower = false;
uniform bool brick = false;
uniform bool glass = false;
uniform bool water = false;
uniform bool ground = false;
uniform float lamps = 0.0;
varying vec3 world;
varying vec3 local;
varying vec3 dimensions;
varying flat float cell;
void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	local = VERTEX;
	dimensions = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	cell = float(INSTANCE_ID);
}
float rand1(vec2 p) {return fract(sin(dot(p,vec2(17.37,61.73)))*4375.29);}
void fragment(){
	vec2 p = world.xz+world.y*vec2(.73,.27);
	vec3 albedo = COLOR.rgb;
	float gr = texture(grain,p*.14).r;
	float large = texture(grain,p*.014).r;
	float shade = .8+.26*gr+.17*large;
	ROUGHNESS=.79;
	if (water) {
		vec2 uv = world.xz*.015;
		float wave = texture(grain,uv*vec2(.77,3.)+TIME*.024).r+texture(grain,uv*vec2(1.7,9.)-TIME*.015).r;
		float fresnel = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		albedo=mix(vec3(.042,.18,.22),vec3(.39,.61,.66),fresnel)+vec3(.21,.32,.34)*(wave-.63);
		albedo+=smoothstep(1.24,1.53,wave)*.27;
		ROUGHNESS=.33;
	} else if (tower || brick) {
		bool front = abs(local.z)>.4999;
		bool side = abs(local.x)>.4999;
		if (front || side) {
			float span = front ? dimensions.x : dimensions.z;
			float count = max(2.,round(span/3.65));
			float x = (front ? local.x : local.z)+.5;
			float y = local.y+.5;
			vec2 coords = vec2(x*count,y);
			vec2 tile = fract(coords);
			float seed = rand1(vec2(floor(coords.x),floor(cell+.5)));
			vec2 rect = abs(tile-.5);
			float glassx = brick ? .289 : .437;
			float glassy = brick ? .311 : .389;
			bool pane = rect.x<glassx && rect.y<glassy;
			if (pane){
				float edge = min(glassx-rect.x,glassy-rect.y);
				vec3 tint = mix(vec3(.065,.13,.166),vec3(.29,.434,.5),seed*.71+tile.y*.28);
				if(!brick) tint+=vec3(.02,.056,.076)*sin(x*14.+world.y*.08);
				albedo=tint;
				float glow = (seed>.62 ? 1.0 : .0)*lamps;
				if (edge<.02 || rect.x<.012) {
					albedo*=.34;
				} else {
					EMISSION=vec3(.89,.59,.274)*glow*(.48+.38*seed);
				}
				ROUGHNESS=.32;
			} else {
				if(rect.x<glassx+.018 && rect.y<glassy+.035) albedo*=.62;
				if (y>.93 || y<.026) albedo*=.61;
				if (brick) {
					float row=floor(y*22.);
					vec2 grout=fract(vec2(x*span*1.6+mod(row,2.)*.5,y*22.));
					if(min(grout.x,grout.y)<.06) albedo*=.89;
				}
			}
			shade*=mix(.59,.97,smoothstep(.0,19.,world.y));
		}
	} else if (glass) {
		albedo *= .82+.21*large+.18*gr;
		ROUGHNESS=.36;
	} else if (ground) {
		shade = .50+gr*.19+large*.30+texture(grain,p*.51).r*.12;
		if(albedo.g>albedo.r*1.04){
			shade*=.92;
		}
	} else {
		shade*= .82+.18*smoothstep(-.5,-.34,local.y);
	}
	ALBEDO=albedo*shade;
}
