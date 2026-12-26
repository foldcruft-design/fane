extends "res://geometry.gd"
# Instanced burst with separate hot core, dust billows, sparks and surface rush.
var sparks: Array[Dictionary] = []
var age := 0.0
var light = OmniLight3D.new()

func start(at:Vector3,face=Vector3.UP,tier=2):
	position=at
	var rng=RandomNumberGenerator.new()
	rng.seed=absi(roundi(at.x*617+at.y*531+at.z*61))+1341
	add_child(light)
	light.light_color=Color("ffb55d")
	light.omni_range=43.
	if face.is_zero_approx(): face=Vector3.UP
	var cross=Vector3.RIGHT if absf(face.x)<.5 else Vector3.BACK
	for kind in ["flash","dust","box+","rock"]:
		var count={"flash":6+2*tier,"dust":14+5*tier,"box+":32+13*tier,"rock":18+5*tier}[kind]
		for i in count:
			var v=Vector3(rng.randf_range(-1.,1.),rng.randf_range(-.7,1.),rng.randf_range(-1.,1.)).normalized()
			if v.dot(face)<0: v=v.bounce(face)
			var col="fff6ba"
			var w=rng.randf_range(.15,.83)
			var dim=Vector3(w,w*rng.randf_range(.3,.84),w*.81)
			var speed=rng.randf_range(6.,24.)
			var drag=.41
			var gravity=18.
			var lifespan=rng.randf_range(1.3,2.4)
			var offset=Vector3.ZERO
			match kind:
				"flash":
					dim=Vector3.ONE*rng.randf_range(8.,16.)
					gravity=-5.
					speed=rng.randf_range(5.,21.)
					drag=2.16
					lifespan=.98
				"dust":
					dim=Vector3.ONE*rng.randf_range(9.,19.)
					gravity=-3.6
					speed=rng.randf_range(6.,16.)
					drag=1.27
					lifespan=rng.randf_range(3.,4.4)
					if i%2==0:
						v=cross.rotated(face,TAU*i/count)
						offset=face*1.32
						speed=29.
						drag=1.6
						gravity=-1.9
						dim*=.75
				"box+":
					dim=Vector3(.059,.069,rng.randf_range(.6,2.05))
					col=["ffa122","fff5b3","ff5a14"][i%3]
					speed=rng.randf_range(19.,76.)
					drag=1.32
					lifespan=rng.randf_range(.41,1.26)
				"rock": col=["463831","6b6864","987e67","3b3432"][i%4]
			var idx=piece(kind,offset,dim,col)
			sparks.append({"pos":offset,"v":v*speed,"kind":kind,"idx":idx,"dim":dim,"spin":v*6,"drag":drag,"g":gravity,"life":lifespan})
	bake(false)
	update_burst(0.)

func update_burst(dt:float):
	age+=dt
	meshes.dust.material.set_shader_parameter("age",age)
	meshes.flash.material.set_shader_parameter("age",age)
	light.light_energy=16.*exp(-age*5.)*(1.+.14*sin(age*45))
	for a in sparks:
		if age-dt>a.life: continue
		var smoke=a.kind=="dust"
		a.v*=exp(-dt*a.drag)
		a.v.y-=a.g*dt
		a.pos+=a.v*dt
		if a.pos.y+position.y<.35:
			a.pos.y=.35-position.y
			a.v*=Vector3(.63,-.31,.63)
		var k=1.-smoothstep(a.life*.64,a.life,age)
		var b=Basis.from_euler(a.spin*age)
		if smoke or a.kind=="flash":
			b=Basis.IDENTITY
			k*=smoothstep(.0,.56 if smoke else .18,age)
			if smoke: k*=1.+age*.13
		elif a.kind=="box+" and a.v.length_squared()>.01:
			b=Basis.looking_at(a.v.normalized(),Vector3.RIGHT if absf(a.v.normalized().y)>.99 else Vector3.UP)
		batches[a.kind].set_instance_transform(a.idx,Transform3D(b*Basis.from_scale(a.dim*maxf(.001,k)),a.pos))
	if age>4.5: queue_free()
