extends Node3D
var sun = DirectionalLight3D.new()
var weather = Environment.new()
var sky_mat = ShaderMaterial.new()
var style := 0

func build():
	var env = WorldEnvironment.new()
	add_child(env)
	env.environment = weather
	weather.background_mode = Environment.BG_SKY
	weather.sky = Sky.new()
	sky_mat.shader = preload("res://sky.gdshader")
	weather.sky.sky_material = sky_mat
	weather.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	weather.ambient_light_sky_contribution = 0.0
	weather.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	weather.ambient_light_energy = .55
	weather.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	weather.tonemap_exposure = .96
	weather.fog_enabled = true
	weather.fog_density = .00108
	weather.fog_sky_affect = .08
	weather.fog_light_energy = .66
	add_child(sun)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 195
	sun.shadow_bias = .08
	sun.shadow_normal_bias = 1.28
	sun.light_angular_distance = 1.2
	arrange(0)

func arrange(id: int):
	style = id
	var horizon = Color(["a7cee0","fcd095","475779"][id])
	sky_mat.set_shader_parameter("zenith",Color(["144989","293468","091632"][id]))
	sky_mat.set_shader_parameter("horizon",horizon)
	sky_mat.set_shader_parameter("vapor",Color(["fcf6ef","ffe9bf","537392"][id]))
	sky_mat.set_shader_parameter("daylight",0.0 if id==2 else 1.0)
	weather.fog_light_color = horizon
	weather.ambient_light_color = Color(["adc7e2","adafe3","7286b2"][id])
	sun.light_energy = [.63,.67,.29][id]
	sun.light_color = Color(["fff0dc","ffb675","a7c7ff"][id])
	sun.rotation_degrees = [Vector3(-34,-43,0),Vector3(-16,146,0),Vector3(-50,-45,0)][id]
