extends MeshInstance3D
## Short tapered wingtip ribbons in world space.
var ribbon = ImmediateMesh.new()
var sample_list: Array[Transform3D] = []
var ages: Array[float] = []

func _ready():
	mesh = ribbon
	var mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func clear():
	sample_list.clear()
	ages.clear()
	ribbon.clear_surfaces()

func tick(craft,dt: float,boost: bool):
	ribbon.clear_surfaces()
	if craft.model==2: return
	var life = .74 if boost else .47
	for i in ages.size(): ages[i] += dt
	while ages.size()>=48 or (ages.size()>0 and ages[0]>life):
		ages.pop_front()
		sample_list.pop_front()
	ages.append(0.)
	sample_list.append(craft.transform)
	if ages.size()<2: return
	for s in [-1,1]:
		ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in ages.size():
			var f = clampf(1-ages[i]/life,0,1)
			var width = (1.53 if craft.model==0 else 2.56)*s
			ribbon.surface_set_color(Color(.63,.91,1,f*.54 if boost else f*.31))
			for j in [-1,1]:
				ribbon.surface_add_vertex(sample_list[i]*Vector3(width+j*f*.097,.14+j*f*.06,1.62 if craft.model==0 else 1.25))
		ribbon.surface_end()
