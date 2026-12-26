shader_type spatial;
global uniform float rain_wet;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool sward = false;
uniform bool slate = false;
uniform bool zinc = false;
uniform bool bark = false;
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
	cell = floor(MODEL_MATRIX[3].x*1.3)+floor(MODEL_MATRIX[3].z*2.7)+floor(MODEL_MATRIX[3].y*.7);
}
float rand1(vec2 p) {return fract(sin(dot(p,vec2(17.37,61.73)))*4375.29);}
void fragment(){
	vec2 p = world.xz+world.y*vec2(.73,.27);
	vec3 albedo = COLOR.rgb;
	vec2 uv0=UV*(abs(local.y)>.4999 ? dimensions.xz : vec2(abs(local.x)>.4999 ? dimensions.z : dimensions.x,dimensions.y));
	if(ground||sward) uv0=world.xz;
	vec2 uv1=uv0*(sward?.082:ground?.069:zinc?.21:.12);
	if(bark) uv1*=vec2(.65,3.);
	vec3 tiledata=texture(relief,uv1).rgb;
	float relief_value=tiledata.b-.5;
	NORMAL_MAP=vec3(tiledata.rg,1.);
	NORMAL_MAP_DEPTH=water?0.:(ground?.34:sward?.68:.27);
	float gr = texture(grain,p*.14).r;
	float large = texture(grain,p*.014).r;
	float shade = .74+.26*gr+.17*large+relief_value*.43;
	ROUGHNESS=.79;
	if (water) {
		vec2 uv = world.xz*.015;
		float wave = texture(grain,uv*vec2(.77,3.)+TIME*.024).r+texture(grain,uv*vec2(1.7,9.)-TIME*.015).r;
		float fresnel = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		albedo=mix(vec3(.042,.18,.22),vec3(.39,.61,.66),fresnel)+vec3(.21,.32,.34)*(wave-.63);
		albedo+=smoothstep(1.24,1.53,wave)*.27;
		ROUGHNESS=.33;
	} else if (tower || brick) {
		bool front = abs(local.z)>.4995;
		bool side = abs(local.x)>.4995;
		if (front || side) {
			float span = front ? dimensions.x : dimensions.z;
			float bays = fract(dot(floor(dimensions.xz),vec2(.073,.329)));
			float count = max(2.,round(span/(3.1+bays*1.38)));
			float x = (front ? local.x : local.z)+.5;
			float y = local.y+.5;
			vec2 coords = vec2(x*count,y);
			vec2 tile = fract(coords);
			float seed = rand1(vec2(floor(coords.x),floor(cell+.5)));
			vec2 rect = abs(tile-.5);
			float glassx = brick ? .237+.105*bays : .398+.065*bays;
			float glassy = brick ? .245+.105*bays : .32+.118*bays;
			bool pane = rect.x<glassx && rect.y<glassy;
			if (pane){
				float edge = min(glassx-rect.x,glassy-rect.y);
				vec3 tint = mix(vec3(.065,.13,.166),vec3(.29,.434,.5),seed*.71+tile.y*.28);
				if(!brick) tint+=vec3(.02,.056,.076)*sin(x*14.+world.y*.08);
				vec3 reflected = normalize(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL));
				float sky=smoothstep(-.08,.41,reflected.y);
				tint=mix(tint,vec3(.22,.38,.53),.38*sky);
				tint*=.56+.31*sky+.13*seed;
				albedo=tint;
				float blind = smoothstep(.47,.49,seed-tile.y*.37);
				albedo = mix(albedo,vec3(.39,.34,.29)*(.8+.15*cos(tile.y*87.)),blind*.68);
				albedo += vec3(.07,.10,.135)*smoothstep(.42,.89,large+tile.y*.21);
				NORMAL_MAP_DEPTH=.012;
				float glow = (seed>.62 ? 1.0 : .0)*lamps;
				if (edge<.02 || rect.x<.012 || (bays>.51 && abs(tile.y-.65)<.011)) {
					albedo*=.34;
				} else {
					EMISSION=vec3(.89,.59,.274)*glow*(.48+.38*seed);
				}
				ROUGHNESS=.47;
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
		float rim=pow(1.-abs(dot(NORMAL,VIEW)),3.);
		albedo=mix(albedo,vec3(.59,.71,.76),.2*large+.48*rim)+.13*smoothstep(.42,.82,local.y+.35);
		albedo*=.74+.17*large+.16*gr;
		ROUGHNESS=.36;
	} else if (slate) {
		vec2 roof = uv0 * vec2(2.05,1.43);
		roof.x+=mod(floor(roof.y),2.)*.5;
		vec2 f=fract(roof);
		float joint=min(f.x,1.-f.x);
		float fade=1.-smoothstep(.15,.83,length(fwidth(uv0)));
		float variation=rand1(floor(roof));
		shade*=mix(.96,(.81+variation*.29)*(.64+.36*smoothstep(.02,.14,f.y))*(.74+.26*smoothstep(.0,.08,joint)),fade);
		shade+=relief_value*.21;
		ROUGHNESS=.57+.18*gr;
	} else if (zinc) {
		float seam = fract(uv0.x*1.5);
		shade*=.75+.21*smoothstep(.03,.13,seam)+.12*smoothstep(.9,.94,seam);
		ROUGHNESS=.42+.23*gr;
		METALLIC=.19;
	} else if(bark) {
		float plank = fract(uv0.y*2.7);
		float band = floor(uv0.y*2.7);
		shade *= .87+.2*rand1(vec2(band,cell));
		shade *= mix(.69,1.,smoothstep(.2,2.,world.y));
		shade *= (.71+.31*smoothstep(.0,.11,plank))*(.96+relief_value*.38);
	} else if (sward) {
		float patch=texture(grain,p*.032).r;
		shade=.46+patch*.52+large*.25+relief_value*.51;
		albedo=mix(albedo,vec3(.32,.23,.09),smoothstep(.56,.85,patch)*.39);
	} else if (ground) {
		shade = .50+gr*.19+large*.30+texture(grain,p*.51).r*.12+relief_value*.61;
		if(albedo.g>albedo.r*1.04){
			shade*=.92;
		}
	} else {
		shade*= .82+.18*smoothstep(-.5,-.34,local.y);
	}
	if(!water){
		float wet=rain_wet*(ground?smoothstep(.29,.63,large):.31);
		ROUGHNESS=clamp(ROUGHNESS+.23*relief_value-wet*.56,.08,1.);
		albedo*=1.-wet*.32;
		if(ground)albedo+=vec3(.14,.19,.23)*wet*pow(1.-max(.0,dot(NORMAL,VIEW)),3.);
		AO=clamp(.82+.17*gr+relief_value*.19,.45,1.);
	}
	ALBEDO=albedo*shade;
}
