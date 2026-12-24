extends "res://geometry.gd"
var age := .0
var light = OmniLight3D.new()
var wisps := []
var wind := Vector3.RIGHT

func ignite(p: Vector3,side: Vector3):
	position = p
	wind=side
	var rng = RandomNumberGenerator.new()
	rng.seed = 812
	for i in 10:
		var at = side*rng.randf_range(-3.9,2.1)+Vector3.UP*rng.randf_range(-.3,.55)
		var h = rng.randf_range(2.6,6.1)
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
	meshes.dust.material.set_shader_parameter("age",2.37+.21*sin(age))
	for i in wisps.size():
		var a = fmod(age*.19+i/15.,1.)
		var pos = wisps[i]*(.67+a*1.35)+Vector3(0.,a*26.+2.,sin(a*9.))+wind*(1.9+12.*a+sin(age*2.+a*9.)*.58)
		var size = (3.2+a*11.)*(1.-smoothstep(.68,1.,a))*smoothstep(0.,.15,a)
		if a>age*.19 or age-a/.19>47.: size=0.
		batches.dust.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*maxf(.001,size)),pos))
