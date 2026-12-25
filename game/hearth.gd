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
	for i in 14:
		var at = side*rng.randf_range(-3.9,2.1)+Vector3.UP*rng.randf_range(-.17,.54)+side.cross(Vector3.UP)*rng.randf_range(-1.88,1.94)
		var h = rng.randf_range(2.1,7.8)
		piece("fire",at+Vector3.UP*h*.36,Vector3(h*.83,h,1),BONE)
	for i in 15:
		wisps.append(Vector3(rng.randf_range(-2,2),rng.randf_range(-.6,.6),rng.randf_range(-1,1)))
		piece("dust",Vector3.ZERO,Vector3.ONE,BONE)
	for i in 30: piece("box+",Vector3.ZERO,Vector3.ONE*.001,["ffcb72","ff8730","ffae55"][i%3])
	bake(false)
	meshes.dust.material.set_shader_parameter("chimney",true)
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
	meshes.dust.material.set_shader_parameter("age",age)
	for j in 30:
		var u=fposmod(age*(.44+.17*sin(j))+j*.238,1.)
		var t=u*11.
		var q=wind*(sin(j*3.71)*3.+t*.32+.4*cos(t+j))+Vector3.UP*(.2+t)+wind.cross(Vector3.UP)*sin(j+t*.75)
		var dim=Vector3(.049,.136,.049)*maxf(.001,sin(u*PI)*strength)
		batches["box+"].set_instance_transform(j,Transform3D(Basis(Vector3.BACK,sin(j+t)*.55)*Basis.from_scale(dim),q))
	for i in wisps.size():
		var a = fmod(age*.19+i/15.,1.)
		var pos = wisps[i]*(.67+a*1.35)+Vector3(0.,a*29.+2.3,sin(a*9.))+wind*(1.25+9.1*a*a+sin(age*2.+a*9.)*.58)
		var size = (5.8+a*13.)*(1.-smoothstep(.68,1.,a))*smoothstep(0.,.15,a)
		if a>age*.19 or age-a/.19>47.: size=0.
		batches.dust.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*maxf(.001,size)),pos))
