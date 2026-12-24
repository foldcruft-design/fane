extends "res://geometry.gd"
## Fixed particle pool. Each piece bounces without spawning physics bodies.
var sparks: Array[Dictionary] = []
var age := 0.0
var light = OmniLight3D.new()

func start(at: Vector3):
	position = at
	var rng = RandomNumberGenerator.new()
	rng.seed = 183
	add_child(light)
	light.light_color = Color("ff9c40")
	light.omni_range = 42.0
	for i in 145:
		var v = Vector3(rng.randf_range(-1,1),rng.randf_range(-.15,1.1),rng.randf_range(-1,1)).normalized()
		var kind = "box" if i<62 else ("box+" if i<118 else "dust")
		var speed = rng.randf_range(14,48)
		var col = [DARK,STEEL,"938781","d5c6a9",HOT][i%5]
		var w = rng.randf_range(.33,1.6)
		var size = Vector3(w,w*rng.randf_range(.32,.95),w*.61)
		if kind=="box+":
			size = Vector3(.16,.18,2.4)
			col = ["ff9633","fff0b6","ff5023"][i%3]
			speed *= 1.65
		if kind=="dust":
			size = Vector3.ONE*rng.randf_range(11,19)
			col = ["998780","8c8580","535361"][i%3]
			speed *= .38
		var idx = piece(kind,Vector3.ZERO,size,col)
		sparks.append({"pos":Vector3.ZERO,"v":v*speed,"kind":kind,"idx":idx,"size":size,"spin":v*5,"basis":Basis.looking_at(v)})
	piece("ball+",Vector3.ZERO,Vector3.ONE,"ffe69d")
	bake(false)
	update_burst(0)

func update_burst(dt: float):
	age += dt
	meshes.dust.material.set_shader_parameter("age",age)
	light.light_energy = 14*maxf(0,1-age*2.7)
	var flash = maxf(.001, 10*sin(PI*clampf(age/.22,0,1)))
	batches["ball+"].set_instance_transform(0,Transform3D(Basis.from_scale(Vector3.ONE*flash),Vector3.ZERO))
	for a in sparks:
		var smoke = a.kind=="dust"
		a.v.y += (4 if smoke else -40)*dt
		a.pos += a.v*dt
		if a.pos.y+position.y<.35:
			a.pos.y = .35-position.y
			a.v *= Vector3(.8,-.4,.8)
		var scale_by = 1.0-smoothstep(1.7,3.8,age)
		var b = Basis.from_euler(a.spin*age)
		if smoke: scale_by *= smoothstep(.01,.56,age)
		if a.kind=="box+":
			b = a.basis
			scale_by = 1.0-smoothstep(.23,.82,age)
		batches[a.kind].set_instance_transform(a.idx,Transform3D(b*Basis.from_scale(a.size*maxf(.001,scale_by)),a.pos))
	if age>3.8: queue_free()
