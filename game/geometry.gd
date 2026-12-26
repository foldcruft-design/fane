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

# Retain logical part indices through damage/repair while storing local GPU batches.
class Chunks:
	var blocks:Array[MultiMesh]=[]
	var owner=PackedInt32Array()
	var slot=PackedInt32Array()
	func set_instance_transform(i,tr):
		blocks[owner[i]].set_instance_transform(slot[i],tr)

var world_ranges=[]
var active_detail=-1
func set_ranges(level):
	if level==active_detail: return
	active_detail=level
	for entry in world_ranges:
		entry[0].visibility_range_end=entry[2]+entry[1]*[.63,.8,1.,1.24][level]

func bake_world():
	var unit=AABB(-Vector3.ONE*.5,Vector3.ONE)
	for kind in parts:
		var mesh=_mesh(kind)
		meshes[kind]=mesh
		if mesh is CylinderMesh: mesh.radial_segments=6 if kind=="rock" else 10
		if mesh is SphereMesh:
			mesh.radial_segments=12
			mesh.rings=6
		if mesh is TorusMesh:
			mesh.rings=16
			mesh.ring_segments=6
		var records=parts[kind]
		var chunks=Chunks.new()
		chunks.owner.resize(records.size())
		chunks.slot.resize(records.size())
		batches[kind]=chunks
		var groups={}
		for i in records.size():
			var tr:Transform3D=records[i][0]
			var dim=tr.basis.get_scale().abs()
			var length=dim[dim.max_axis_index()]
			var tier=1
			if length>180. or kind in ["province","water"]: tier=4
			elif kind in ["tower","brick","gable"] or length>30.: tier=3
			elif length>14. or kind in ["ground","slate","sward"]: tier=2
			elif length<3. or kind in ["shade","lamp","ball+","box+"]: tier=0
			var width=[355.,410.,505.,660.,1320.][tier]
			var key=Vector3i(roundi(tr.origin.x/width),tier,roundi(tr.origin.z/width))
			if not groups.has(key): groups[key]=[]
			groups[key].append(i)
		for key in groups:
			var group=groups[key]
			var multi=MultiMesh.new()
			multi.transform_format=MultiMesh.TRANSFORM_3D
			multi.use_colors=true
			multi.mesh=mesh
			multi.instance_count=group.size()
			var bounds:AABB=records[group[0]][0]*unit
			for j in group.size():
				var i=group[j]
				var tr:Transform3D=records[i][0]
				chunks.owner[i]=chunks.blocks.size()
				chunks.slot[i]=j
				multi.set_instance_transform(j,tr)
				multi.set_instance_color(j,records[i][1])
				bounds=bounds.merge(tr*unit)
			chunks.blocks.append(multi)
			# Hide removed instances without stretching the bounds back to map origin.
			multi.custom_aabb=bounds.grow(6.)
			var draw=MultiMeshInstance3D.new()
			draw.multimesh=multi
			if key.y==0 or kind.ends_with("+") or kind in ["ground","sward","water","shade","province","lamp"]:
				draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if key.y<4:
				world_ranges.append([draw,[205.,476.,842.,1620.][key.y],bounds.size.length()*.5])
				draw.visibility_range_end_margin=19.
			add_child(draw)
	set_ranges(2)
