extends Node3D
var sun = DirectionalLight3D.new()
var weather = Environment.new()
var sky_mat = ShaderMaterial.new()
var style := 0
var mode := 0
var wet := .0
var cloud := .0
var lamps := .0
var cycle := false
var cycle_time := .0
var detail := 2
var drops = GPUParticles3D.new()
var zenith=Color("306093")
var horizon=Color("d4e1e6")
var vapor=Color("fffbee")
var angle=Vector3(-40,-32,0)
const STYLES=["День","Закат","Ночь","Утро"]
const SKY=["315882","505780","111c37","749cbd"]
const HAZE=["c3d4dd","edb089","354264","ffdab2"]
const LIGHT=["ffefd7","ffac73","9db5ea","ffdeac"]
const CLOUD=["f3f1e8","ffcc9b","606c86","ffead5"]
const AMBIENT=["abc6da","a99da8","7383a9","bdc9d0"]
const ANGLES=[Vector3(-41,-32,0),Vector3(-13,-69,0),Vector3(-27,39,0),Vector3(-18,59,0)]
func build():
	var env=WorldEnvironment.new()
	add_child(env)
	env.environment=weather
	weather.background_mode=Environment.BG_SKY
	weather.sky=Sky.new()
	weather.sky.radiance_size=Sky.RADIANCE_SIZE_64
	sky_mat.shader=preload("res://sky.gdshader")
	var noise=FastNoiseLite.new()
	noise.seed=388
	noise.frequency=.012
	noise.fractal_octaves=6
	var img=noise.get_seamless_image(512,512)
	img.generate_mipmaps()
	sky_mat.set_shader_parameter("field",ImageTexture.create_from_image(img))
	weather.sky.sky_material=sky_mat
	weather.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	weather.ambient_light_sky_contribution=.0
	weather.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	weather.ambient_light_energy=.63
	weather.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	weather.tonemap_exposure=.91
	weather.fog_enabled=true
	weather.fog_sky_affect=.06
	weather.fog_light_energy=.57
	add_child(sun)
	sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_bias=.07
	sun.shadow_normal_bias=1.25
	sun.light_angular_distance=1.45
	add_child(drops)
	drops.emitting=false
	drops.amount=1250
	drops.lifetime=1.15
	drops.visibility_aabb=AABB(Vector3(-20,-26,-20),Vector3(40,49,40))
	var proc=ParticleProcessMaterial.new()
	proc.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents=Vector3(15,5,15)
	proc.direction=Vector3(.12,-1.,0)
	proc.spread=3.
	proc.initial_velocity_min=21.
	proc.initial_velocity_max=27.
	drops.process_material=proc
	var mesh=BoxMesh.new()
	mesh.size=Vector3(.013,.32,.013)
	var mat=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color(.7,.84,.97,.45)
	mesh.material=mat
	drops.draw_pass_1=mesh
	drops.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arrange(0,true)

func arrange(id:int,instant=false):
	style=id
	cycle_time=0
	if instant: update(0.,Vector3.ZERO,true)

func update(dt:float,pos:Vector3,instant=false):
	if cycle:
		cycle_time+=dt
		if cycle_time>47: arrange((style+1)%4)
	var blend=1. if instant else 1.-exp(-dt*(.28 if cycle else 1.65))
	wet=lerpf(wet,1. if mode==2 else .0,blend)
	cloud=lerpf(cloud,[.07,.72,1.][mode],blend)
	lamps=lerpf(lamps,[.025,.54,1.,.19][style],blend)
	zenith=zenith.lerp(Color(SKY[style]),blend)
	horizon=horizon.lerp(Color(HAZE[style]),blend)
	vapor=vapor.lerp(Color(CLOUD[style]),blend)
	var haze=horizon.lerp(Color("818f9a").darkened(.53*lamps),cloud*.72)
	sky_mat.set_shader_parameter("zenith",zenith)
	sky_mat.set_shader_parameter("horizon",haze)
	sky_mat.set_shader_parameter("vapor",vapor)
	sky_mat.set_shader_parameter("overcast",cloud)
	sky_mat.set_shader_parameter("layers",[1,2,4,6][detail])
	sky_mat.set_shader_parameter("daylight",1.-smoothstep(.57,.96,lamps))
	weather.fog_light_color=haze
	weather.fog_density=.00083+.00221*cloud
	weather.ambient_light_color=weather.ambient_light_color.lerp(Color(AMBIENT[style]),blend)
	sun.light_energy=lerpf(sun.light_energy,[.62,.57,.215,.49][style]*(1.-cloud*.78),blend)
	sun.light_color=sun.light_color.lerp(Color(LIGHT[style]),blend)
	angle=angle.lerp(ANGLES[style],blend)
	sun.rotation_degrees=angle
	drops.position=pos+Vector3(-2,14,0)
	drops.emitting=wet>.07 and detail>0
	drops.amount_ratio=wet*detail/3.
	RenderingServer.global_shader_parameter_set("rain_wet",wet)
	RenderingServer.global_shader_parameter_set("night_glow",lamps)
