extends Node3D
var sun = DirectionalLight3D.new()
var weather = Environment.new()
var sky_mat = ProceduralSkyMaterial.new()
var style := 0

func build():
	var env = WorldEnvironment.new()
	add_child(env)
	env.environment = weather
	weather.background_mode = Environment.BG_SKY
	weather.sky = Sky.new()
	weather.sky.sky_material = sky_mat
	weather.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	weather.ambient_light_energy = .66
	weather.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	weather.tonemap_exposure = 1.16
	weather.fog_enabled = true
	weather.fog_density = .00135
	weather.fog_sky_affect = .08
	sky_mat.sun_angle_max = 18
	sky_mat.sun_curve = .12
	add_child(sun)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 195
	sun.shadow_bias = .035
	sun.light_angular_distance = 1.2
	arrange(0)

func arrange(id: int):
	style = id
	sky_mat.sky_top_color = Color(["2369b4","303968","0c1730"][id])
	sky_mat.sky_horizon_color = Color(["c7e9f4","ffad64","3c7895"][id])
	sky_mat.ground_horizon_color = sky_mat.sky_horizon_color
	sky_mat.ground_bottom_color = Color("243545")
	weather.fog_light_color = sky_mat.sky_horizon_color
	weather.ambient_light_color = Color(["adc7e2","adafe3","7286b2"][id])
	sun.light_energy = [1.32,1.22,.47][id]
	sun.light_color = Color(["fff0dc","ffb675","a7c7ff"][id])
	sun.rotation_degrees = [Vector3(-41,-38,0),Vector3(-16,146,0),Vector3(-50,-45,0)][id]
