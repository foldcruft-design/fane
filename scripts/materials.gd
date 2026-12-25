extends SceneTree
# Bake tileable height and tangent slopes once on the build machine.
# RGB = X slope, Y slope, height. Data textures are sampled without sRGB conversion.
func _init():
	DirAccess.make_dir_recursive_absolute("res://materials")
	for k in ["paving","sward","masonry","zinc","bark","granite","slate","enamel","vapor"]:
		var size = 2048
		var field = FastNoiseLite.new()
		field.seed = 932+k.hash()%30153
		field.frequency = {"paving":.187,"sward":.083,"masonry":.131,"zinc":.067,"bark":.126,"granite":.036,"slate":.092,"enamel":.15,"vapor":.0081}[k]
		field.fractal_octaves = 5
		field.fractal_gain = .6
		if k=="sward": field.noise_type = FastNoiseLite.TYPE_CELLULAR
		if k=="vapor":
			field.fractal_octaves=7
			field.domain_warp_enabled=true
			field.domain_warp_frequency=.005
			field.domain_warp_amplitude=44.
		if k in ["bark","granite"]: field.fractal_type = FastNoiseLite.FRACTAL_RIDGED
		var height = field.get_seamless_image(size,size,false,false,.11)
		var data = height.get_data()
		height.bump_map_to_normal_map(4.)
		height.convert(Image.FORMAT_RGB8)
		var maps = height.get_data()
		for i in data.size(): maps[i*3+2] = data[i]
		var img = Image.create_from_data(size,size,false,Image.FORMAT_RGB8,maps)
		var file = FileAccess.open("res://materials/"+k+".matmap",FileAccess.WRITE)
		if not file or not file.store_buffer(img.save_png_to_buffer()):
			quit(1)
			return
		print("Baked ",k," ",size)
	quit()
