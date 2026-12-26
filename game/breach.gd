extends RefCounted
# Discrete strips allow the same missing volume in the draw batches and collision tests.
static func channel(center: Vector3,axis: int,length: float,radius: float, chipped=false) -> Array:
	var u = 0 if axis!=0 else 2
	var v = 1 if axis!=1 else 2
	var holes = []
	var steps=5 if chipped else 3
	for row in range(-steps,steps+1):
		var dim = Vector3.ZERO
		dim[axis] = length
		dim[u] = 2.*radius*sqrt(1.-pow(row/(steps+.6),2))
		dim[v] = radius*2/(steps*2+1.)
		var p = center
		p[v] += row*dim[v]
		if chipped:
			var key=center.x*.26+center.z*.712+center.y+row*2.15
			dim[u]*=.98+.11*sin(key)+.058*cos(row*5.7)
			p[u]+=radius*.105*cos(key*3.1)
		holes.append(AABB(p-dim*.5,dim))
	return holes

static func cut(src: Array,cuts: Array) -> Array:
	for c in cuts:
		var rest = []
		for b: AABB in src:
			if not b.intersects(c):
				rest.append(b)
				continue
			var inside = b.intersection(c)
			var low = b.position
			var high = b.end
			for i in [1,0,2]:
				if inside.position[i]-low[i]>.014:
					var bound = high
					bound[i] = inside.position[i]
					rest.append(AABB(low,bound-low))
				low[i] = inside.position[i]
				if high[i]-inside.end[i]>.014:
					var bound = low
					bound[i] = inside.end[i]
					rest.append(AABB(bound,high-bound))
				high[i] = inside.end[i]
		src = rest
	return src

static func damage_batch(src,part: Array,cuts: Array,dst):
	var kind = part[0]
	var idx = part[1]
	var original = src.parts[kind][idx]
	var t: Transform3D = original[0]
	var bounds = t*AABB(-Vector3.ONE*.5,Vector3.ONE)
	var touched = false
	for c in cuts:
		if bounds.intersects(c):
			touched=true
			break
	if not touched: return false
	src.batches[kind].set_instance_transform(idx,Transform3D(Basis.from_scale(Vector3.ONE*.0001),Vector3.DOWN*20))
	# Free-standing trim and rotated braces snap off rather than stretching into a box.
	if not t.basis.orthonormalized().is_equal_approx(Basis.IDENTITY) or kind.trim_suffix("+") in ["ball","tube","ring","pine","cone"]: return true
	for b in cut([bounds],cuts):
		var material=kind
		# Do not wrap a whole storey of windows over a freshly exposed ledge.
		if kind in ["tower","brick"] and (b.size.y<3.2 or minf(b.size.x,b.size.z)<1.9): material="stone"
		var tint=original[1].darkened(.39) if material!=kind else original[1]
		dst.piece(material,b.get_center(),b.size,tint.to_html(false))
	return true

static func bowl(at: Vector3,r: float):
	var surf = SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev = []
	var rng = RandomNumberGenerator.new()
	rng.seed = 734
	for ring in 6:
		var points = []
		for i in 48:
			var a = TAU*i/48.
			var dist = r*[.0,.38,.73,.96,1.19,1.55][ring]*(1.+.046*sin(a*7)+.042*cos(a*11))
			var y = [-1.23,-.94,.04,1.04,.64,-.28][ring]
			points.append(at+Vector3(cos(a)*dist,y+rng.randf_range(-.23,.23)*min(1,ring),sin(a)*dist))
		if ring>0:
			for i in 48:
				var col = Color(["271e1c","241e1b","3a2f28","564239","6b5543","504239"][ring]).darkened(rng.randf()*.45)
				surf.set_color(col)
				for k in [prev[i-1],prev[i],points[i],points[i],points[i-1],prev[i-1]]:
					surf.set_normal(Vector3.UP)
					surf.add_vertex(k)
		prev = points
	var mesh = MeshInstance3D.new()
	mesh.mesh = surf.commit()
	var mat = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material_override = mat
	return mesh
