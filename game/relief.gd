extends RefCounted
# Build-time baked RGB slope + height tiles. Generate mipmaps locally for mobile GPUs.
static var tiles := {}
static func tile(id: String) -> Texture2D:
	if not tiles.has(id):
		var path = "res://materials/"+id+".matmap"
		var img = Image.new()
		if FileAccess.file_exists(path) and img.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK:
			img.generate_mipmaps()
		else:
			push_warning("Run the materials bake to enable relief on "+id)
			img = Image.create(2,2,false,Image.FORMAT_RGB8)
			img.fill(Color(.5,.5,.5))
		tiles[id] = ImageTexture.create_from_image(img)
	return tiles[id]

# Keep only the three additional relief maps for the current landscape.
const SETS=[
	["runway_concrete","runway_shingle","runway_verge","716f5d","8b886f","758354"],
	["city_pavers","city_stone","city_garden","656d58","998c78","566e44"],
	["farm_clay","farm_stubble","farm_grass","83643f","b69852","648546"],
	["mill_cinder","mill_scrap","mill_gravel","544b44","916c52","878373"],
	["pass_granite","pass_scree","pass_moss","665e56","88877d","425c39"],
	["coast_sand","coast_pebbles","coast_dunes","d5b57c","a89675","82914e"]]
static var current=-1
static var outer:ShaderMaterial
static func region(index:int):
	if current==index: return
	if current>=0:
		for j in 3: tiles.erase(SETS[current][j])
	current=index
	outer=ShaderMaterial.new()
	outer.shader=preload("res://perimeter.gdshader")
	var row=SETS[index]
	outer.set_shader_parameter("clouds",tile("vapor"))
	outer.set_shader_parameter("site",index)
	for i in 3:
		outer.set_shader_parameter(["substrate","aggregate","cover"][i],tile(row[i]))
		outer.set_shader_parameter(["deep","trace","moss"][i],Color(row[i+3]))
