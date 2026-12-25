extends Node3D
## Static pieces use one hardware-instanced draw per primitive in this batch.
const STEEL = "334559"
const BONE = "edf3ee"
const DARK = "172737"
const HOT = "ff5125"
const CYAN = "51f9ed"
var parts := {}
var batches := {}
var meshes := {}

func _mesh(kind: String) -> Mesh:
	var m: Mesh
	match kind.trim_suffix("+"):
		"province","shade","lamp","box","tower","brick","ground","stone","glass","water","sward","zinc","bark","slate": m = BoxMesh.new()
		"leaf","pine","gable","saloon","canopy","chip":
			m = preload("res://forms.gd").make(kind)
		"dust","fire","flash": m = QuadMesh.new()
		"ball":
			m = SphereMesh.new()
			m.radial_segments = 24
			m.rings = 12
		"tube", "cone", "rock":
			m = CylinderMesh.new()
			m.height = 1.0
			m.radial_segments = 6 if kind == "rock" else 24
			if kind == "cone" or kind == "rock":
				m.top_radius = 0.06
		"ring":
			m = TorusMesh.new()
			m.inner_radius = 0.42
			m.outer_radius = 0.5
			m.rings = 32
			m.ring_segments = 8
	var mat = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.85
	mat.metallic = 0.02
	if kind.ends_with("+"):
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if m is ArrayMesh:
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		m.surface_set_material(0,mat)
	else: m.material = mat
	if kind in ["saloon","canopy"]:
		var car_paint=ShaderMaterial.new()
		car_paint.shader=preload("res://coach.gdshader")
		car_paint.set_shader_parameter("window",kind=="canopy")
		m.surface_set_material(0,car_paint)
	if kind=="province": m.material=preload("res://relief.gd").outer
	if kind=="shade":
		var contact=ShaderMaterial.new()
		contact.shader=preload("res://contact.gdshader")
		m.material=contact
	if kind=="lamp":
		var light=ShaderMaterial.new()
		light.shader=preload("res://lamp.gdshader")
		m.material=light
	if kind in ["leaf","pine"]:
		var green=ShaderMaterial.new()
		green.shader=preload("res://foliage.gdshader")
		green.set_shader_parameter("leaves",noise_map())
		m.surface_set_material(0,green)
	if kind in ["dust","fire","flash"]:
		var dust = ShaderMaterial.new()
		dust.shader = preload("res://smoke.gdshader") if kind=="dust" else preload("res://fire.gdshader")
		if kind=="flash": dust.shader=preload("res://flash.gdshader")
		dust.set_shader_parameter("grain",noise_map())
		m.material = dust
	if kind in ["tower","brick","stone","glass","ground","water","sward","zinc","bark","slate"]: _finish_surface(m,kind)
	return m

func piece(kind: String, p: Vector3, size: Vector3, color: String, rot = Vector3.ZERO) -> int:
	if not parts.has(kind):
		parts[kind] = []
	var list: Array = parts[kind]
	list.append([Transform3D(Basis.from_euler(rot) * Basis.from_scale(size), p), Color(color)])
	return list.size() - 1

func box(p: Vector3, size: Vector3, color: String, rot = Vector3.ZERO) -> int:
	return piece("box", p, size, color, rot)

func beam(a: Vector3, b: Vector3, w: float, color: String):
	var i = box((a+b)*0.5, Vector3.ONE, color)
	var basis = Basis(Quaternion(Vector3.UP, (b-a).normalized()))
	parts.box[i][0] = Transform3D(basis * Basis.from_scale(Vector3(w,a.distance_to(b),w)), (a+b)*0.5)

func bake(shadows = true):
	for kind in parts:
		if not meshes.has(kind):
			meshes[kind] = _mesh(kind)
		var multi = MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.mesh = meshes[kind]
		multi.instance_count = parts[kind].size()
		for i in multi.instance_count:
			multi.set_instance_transform(i, parts[kind][i][0])
			multi.set_instance_color(i, parts[kind][i][1])
		var draw = MultiMeshInstance3D.new()
		draw.multimesh = multi
		if not shadows or kind.ends_with("+") or kind in ["ground","sward","water","shade","province"]:
			draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(draw)
		batches[kind] = multi

static var grain: ImageTexture
static func noise_map():
	if grain==null:
		var noise = FastNoiseLite.new()
		noise.seed = 751
		noise.frequency = .054
		noise.fractal_octaves = 5
		var img = noise.get_seamless_image(256,256)
		img.generate_mipmaps()
		grain = ImageTexture.create_from_image(img)
	return grain

func _finish_surface(m: Mesh, kind: String):
	noise_map()
	var shader = ShaderMaterial.new()
	shader.shader = preload("res://surface.gdshader")
	shader.set_shader_parameter("grain",noise_map())
	var id = {"ground":"paving","sward":"sward","zinc":"zinc","bark":"bark","slate":"slate"}.get(kind,"masonry")
	shader.set_shader_parameter("relief",preload("res://relief.gd").tile(id))
	if kind in ["tower","brick","glass","ground","water","sward","zinc","bark","slate"]:
		shader.set_shader_parameter(kind,true)
	m.material = shader

func set_lamps(level: float):
	for kind in ["tower","brick"]:
		if meshes.has(kind):
			meshes[kind].material.set_shader_parameter("lamps",level)
