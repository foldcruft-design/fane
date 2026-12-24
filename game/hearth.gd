extends "res://geometry.gd"
var age := .0
var light = OmniLight3D.new()
var wisps := []

func ignite(p: Vector3,side: Vector3):
	position = p
	var rng = RandomNumberGenerator.new()
	rng.seed = 812
	for i in 10:
		var at = side*rng.randf_range(-3.9,3.9)+Vector3.UP*rng.randf_range(-.3,.55)
		var h = rng.randf_range(3.2,8.4)
		piece("fire",at+Vector3.UP*h*.36,Vector3(h*.71,h,1),BONE)
	for i in 15:
		wisps.append(Vector3(rng.randf_range(-2,2),rng.randf_range(-.6,.6),rng.randf_range(-1,1)))
		piece("dust",Vector3.ZERO,Vector3.ONE,BONE)
	bake(false)
	add_child(light)
	light.light_color=Color("ff7824")
	light.omni_range=15
	light.position.y=3.1
	tick(0)

func tick(dt: float):
	age+=dt
	var strength = 1.-smoothstep(33.,47.,age)
	if age>=54.:
		queue_free()
		return
	light.light_energy = (4.+sin(age*19.)+.64*cos(age*42.))*strength
	meshes.fire.material.set_shader_parameter("strength",strength)
	meshes.fire.material.set_shader_parameter("age",age)
	meshes.dust.material.set_shader_parameter("age",1.58+.21*sin(age))
	for i in wisps.size():
		var a = fmod(age*.19+i/15.,1.)
		var pos = wisps[i]*(1.+a*1.35)+Vector3(a*a*10.,a*26.+2.,sin(a*9.))
		var size = (5.+a*12.)*(1.-smoothstep(.68,1.,a))*smoothstep(0.,.15,a)
		if a>age*.19 or age-a/.19>47.: size=0.
		batches.dust.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*maxf(.001,size)),pos))
