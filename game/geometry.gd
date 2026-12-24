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
		"box": m = BoxMesh.new()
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
	m.material = mat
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
		if not shadows or kind.ends_with("+"):
			draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(draw)
		batches[kind] = multi
