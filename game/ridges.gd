extends MeshInstance3D
## Two irregular mountain ranges. The seam samples the same location at both ends.
func build(site: int):
	var noise = FastNoiseLite.new()
	noise.seed = 827+site
	noise.frequency = .0028
	noise.fractal_octaves = 3
	var surf = SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var palette = ["253a50","374e61","496276","a8c6d6","d2e2e8"] if site==0 else ["523f42","805f54","a97756","bc8862","e7b07c"]
	if site in [2,4]: palette = ["253f35","3e5637","506843","62784a","74804c"]
	const COUNT = 384
	for row in 2:
		var prev = PackedVector3Array()
		for ring in 13:
			var current = PackedVector3Array()
			for i in COUNT+1:
				var angle = TAU*(i%COUNT)/COUNT
				var radius = 718+row*284+ring*21
				var x = cos(angle)*radius
				var z = sin(angle)*radius
				var offset = noise.get_noise_2d(x*.7,z*.7)
				var rough = noise.get_noise_2d(x*3,z*3)
				var y = -34+minf(1,ring/8.0)*(146+row*79+offset*171+rough*29)
				if site in [2,4]: y *= .5
				current.append(Vector3(x,y,z))
				if ring==0 or i==0: continue
				for tri in [[prev[i-1],prev[i],current[i]],[prev[i-1],current[i],current[i-1]]]:
					var normal: Vector3 = (tri[1]-tri[0]).cross(tri[2]-tri[0]).normalized()
					if normal.y<0: normal = -normal
					var k = clampi(int((y+rough*46+normal.y*42-50)/53),0,4)
					surf.set_color(Color(palette[k]))
					surf.set_normal(normal)
					for vertex in tri: surf.add_vertex(vertex)
			prev = current
	mesh = surf.commit()
	var material = StandardMaterial3D.new()
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
