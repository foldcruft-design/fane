extends MeshInstance3D
## Two irregular mountain ranges. The seam samples the same location at both ends.
func build(site: int):
	var noise = FastNoiseLite.new()
	noise.seed = 827+site
	noise.frequency = .00135
	noise.fractal_octaves = 3
	var surf = SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var palette = ["253a50","374e61","496276","a8c6d6","d2e2e8"] if site==0 else ["523f42","805f54","a97756","bc8862","e7b07c"]
	if site in [2,4]: palette = ["253f35","3e5637","506843","62784a","74804c"]
	const COUNT = 448
	for row in 2:
		var prev = PackedVector3Array()
		for ring in 18:
			var current = PackedVector3Array()
			for i in COUNT+1:
				var angle = TAU*(i%COUNT)/COUNT
				var radius = (2140+row*336+ring*19)/maxf(absf(sin(angle)),absf(cos(angle)))
				var x = cos(angle)*radius
				var z = sin(angle)*radius
				var offset = noise.get_noise_2d(x*.7,z*.7)
				var rough = noise.get_noise_2d(x*2.15,z*2.15)
				var spine = 12.+offset*5.
				var fold = 1.-absf(noise.get_noise_2d(x*1.6,z*1.6))
				var y = -34+smoothstep(.0,spine,ring)*(94+row*109+offset*146+rough*39+fold*68)
				y-=maxf(.0,ring-spine)*13.
				y*=2.16 if site==4 else 1.26
				if site==2: y *= .54
				if site==4: y *= 1.24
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
	var material = ShaderMaterial.new()
	material.shader=preload("res://range.gdshader")
	material.set_shader_parameter("strata",preload("res://relief.gd").tile("granite"))
	material.set_shader_parameter("alpine",site==4)
	material.set_shader_parameter("coast",site in [1,5])
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
