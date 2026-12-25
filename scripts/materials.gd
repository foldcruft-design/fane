extends SceneTree
# PNG data stored outside of import conversion, two normal components + height.
const BASE={"paving":.187,"sward":.083,"masonry":.131,"zinc":.067,"bark":.126,"granite":.036,"slate":.092,"enamel":.15,"vapor":.0081}
# Three independent surfaces per biome. A ground patch blends between all three.
const REGIONS=[
	["runway_concrete","runway_shingle","runway_verge"],
	["city_pavers","city_stone","city_garden"],
	["farm_clay","farm_stubble","farm_grass"],
	["mill_cinder","mill_scrap","mill_gravel"],
	["pass_granite","pass_scree","pass_moss"],
	["coast_sand","coast_pebbles","coast_dunes"]]
func _init():
	DirAccess.make_dir_recursive_absolute("res://materials")
	if not "--outer" in OS.get_cmdline_user_args():
		for k in BASE: bake(k,BASE[k])
	for i in REGIONS.size():
		for j in 3:
			bake(REGIONS[i][j],[.124,.172,.089][j]+.0061*i,i,j)
	quit()

func bake(k,frequency,region=-1,layer=-1):
	var size = 2048
	var field = FastNoiseLite.new()
	field.seed = 932+k.hash()%30153
	field.frequency = frequency
	field.fractal_octaves = 5
	field.fractal_gain = .6
	if k=="sward": field.noise_type = FastNoiseLite.TYPE_CELLULAR
	if k=="vapor":
		field.fractal_octaves=7
		field.domain_warp_enabled=true
		field.domain_warp_frequency=.005
		field.domain_warp_amplitude=44.
	if k in ["bark","granite"]: field.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	if region>=0:
		if layer==1: field.fractal_type=FastNoiseLite.FRACTAL_RIDGED
		if region in [1,3,4] and layer==0: field.noise_type=FastNoiseLite.TYPE_PERLIN
		if layer==2:
			field.domain_warp_enabled=true
			field.domain_warp_frequency=.026
			field.domain_warp_amplitude=12.+region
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
