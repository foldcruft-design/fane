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
