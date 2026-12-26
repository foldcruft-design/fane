extends Node3D
## Three fictional racers. +X nose, +Y dorsal, +Z starboard.
## One shared vertex-colour airframe mesh and one paired exhaust per jet.
static var hulls={}
static var plumes: Mesh
var outlet: MeshInstance3D
var builder: SurfaceTool

func tri(a,b,c,hue,normal):
	builder.set_color(Color(hue))
	builder.set_normal(normal)
	for point in [a,b,c]: builder.add_vertex(point)

func skin(a,b,c,d,hue):
	var normal=(b-a).cross(c-a).normalized()
	tri(a,b,c,hue,normal)
	tri(a,c,d,hue,normal)

func loft(profile,z,count):
	var last=[]
	for row in profile:
		var ring=[]
		for j in count:
			var angle=j*TAU/count
			var normal=Vector3(0,cos(angle)/row[2],sin(angle)/row[3]).normalized()
			ring.append([Vector3(row[0],row[1]+row[2]*cos(angle),z+row[3]*sin(angle)),normal])
		if not last.is_empty():
			for j in count:
				var k=(j+1)%count
				builder.set_color(Color(row[4]))
				for v in [last[j],last[k],ring[k],last[j],ring[k],ring[j]]:
					builder.set_normal(v[1])
					builder.add_vertex(v[0])
		last=ring

func foil(points,t,hue,edge="354459"):
	var n=(points[1]-points[0]).cross(points[2]-points[0]).normalized()
	if n.y<0.: n=-n
	for face in [-1,1]:
		var shift=n*(face*t*.5)
		for j in range(1,points.size()-1):
			tri(points[0]+shift,points[j]+shift,points[j+1]+shift,hue,n*face)
	for j in points.size():
		var a=points[j-1]
		var b=points[j]
		skin(a-n*t*.5,b-n*t*.5,b+n*t*.5,a+n*t*.5,edge)

func finish(glow=false):
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.38
	mat.metallic=.27
	if glow: mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	if glow: builder.set_material(mat)
	else:
		var enamel=ShaderMaterial.new()
		enamel.shader=preload("res://enamel.gdshader")
		builder.set_material(enamel)
	return builder.commit()

func fuselage(c,style):
	var base=["bacadb","536681","d8dad2"][style]
	var panel=["718aa4","2c394f","78828d"][style]
	var ink="202c41"
	builder=SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	loft([[-6.,0.,.09,.1,ink],[-4.8,0.,.52,.68,panel],[-2.8,.13,.81,1.02,base],
		[.6,.02,1.03,1.09,base],[2.5,-.05,.86,.88,base],[4.3,-.08,.64,.65,panel],
		[4.47,-.08,.61,.62,c],[5.41,-.1,.43,.45,base],[7.95,-.2,.018,.02,ink]],0.,16)
	loft([[-2.,.84,.06,.12,ink],[1.35,.93,.69,.65,ink],[2.56,.84,.69,.57,"315b78"],
		[2.65,.83,.68,.57,ink],[3.1,.77,.53,.52,"5c94b0"],[4.13,.45,.06,.16,"183548"]],0.,14)
	for s in [-1.,1.]:
		var wing=[7.28,6.41,7.88][style]*s
		var tip=[-3.54,-4.58,-2.62][style]
		var start=Vector3(3.84,.0,s*.57)
		var rear=Vector3(-3.9,.05,s*1.07)
		var outer=Vector3(tip,.21,wing)
		var inner=Vector3(tip+1.39,.21,wing)
		foil([start,inner,outer,rear],.18,base)
		foil([start.lerp(inner,.74),inner,outer,rear.lerp(outer,.74)],.205,c)
		foil([start.lerp(inner,.66),start.lerp(inner,.70),rear.lerp(outer,.7),rear.lerp(outer,.66)],.211,ink)
		# Contrasting elevator tabs, squadron chevrons, wing-tip lights and dorsal fairings.
		var v=start.lerp(inner,.5)
		var b=rear.lerp(outer,.5)
		for j in 2:
			var m=v.lerp(b,.55+j*.14)+Vector3.UP*.15
			foil([m+Vector3(.34,0,0),m+Vector3(-.23,0,.49*s),m+Vector3(-.47,0,.49*s),m],.016,"e9e9da" if j else c)
			foil([m+Vector3(.34,0,0),m+Vector3(-.23,0,-.49*s),m+Vector3(-.47,0,-.49*s),m],.016,"e9e9da" if j else c)
		var spine=rear.lerp(outer,.30)
		loft([[spine.x-.83,.11,.016,.02,ink],[spine.x,.13,.115,.1,panel],[spine.x+1.57,.14,.026,.018,base]],spine.z,7)
		loft([[tip-.11,.27,.055,.052,ink],[tip+.21,.25,.081,.087,"ec543a" if s<0. else "43ffee"],[tip+1.42,.24,.05,.06,ink]],wing,7)
		foil([rear,outer,outer-Vector3(.34,.08,0),rear-Vector3(.55,.08,0)],.115,panel)
		foil([start,start.lerp(inner,.85),start.lerp(inner,.85)-Vector3(.105,0,0),start-Vector3(.25,0,0)],.197,"edf2eb")
		foil([Vector3(-3.92,.1,s),Vector3(-5.43,.2,3.54*s),Vector3(-6.48,.2,3.64*s),Vector3(-6.27,.1,s)],.138,panel)
		var f0=Vector3(-2.51,.37,s*1.21)
		var f1=Vector3(-5.01,3.14,s*(2.25+style*.34))
		var f2=f1-Vector3(1.33,0,0)
		var f3=Vector3(-5.72,.35,1.33*s)
		foil([f0,f1,f2,f3],.159,panel)
		foil([f0.lerp(f1,.57),f1,f2,f3.lerp(f2,.57)],.171,c)
		foil([f0.lerp(f1,.66),f0.lerp(f1,.74),f3.lerp(f2,.74),f3.lerp(f2,.66)],.181,"f5efe2")
		loft([[-5.96,-.22,.05,.04,ink],[-5.93,-.22,.44,.44,"ff964d"],[-5.92,-.22,.55,.55,ink],
			[-5.28,-.22,.69,.69,"435166"],[-5.13,-.22,.7,.7,ink],[-4.81,-.22,.72,.72,panel],
			[-1.71,-.21,.84,.8,base],[1.62,-.23,.67,.67,panel],[1.83,-.2,.65,.64,base],
			[1.87,-.2,.55,.53,c],[1.66,-.2,.02,.02,"101a24"]],1.09*s,14)
		foil([Vector3(2.86,0,1.02*s),Vector3(.23,.18,2.52*s),Vector3(-4.52,.23,1.92*s),Vector3(-2.2,.32,s)],.17,panel)
		foil([outer,inner,outer+Vector3(.17,.13,.13*s)],.09,"f4e3ba")
	if style==1:
		for s in [-1.,1.]:
			foil([Vector3(4.,.23,.47*s),Vector3(2.43,.21,2.42*s),Vector3(2.04,.21,2.36*s),Vector3(2.11,.22,.46*s)],.11,c)
	return finish()

func build(c,style):
	var key=c+str(style)
	if not hulls.has(key): hulls[key]=fuselage(c,style)
	var body=MeshInstance3D.new()
	body.mesh=hulls[key]
	add_child(body)
	if plumes==null:
		builder=SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		for s in [-1.,1.]:
			loft([[-2.6,0.,.015,.015,"da5739"],[-.72,0.,.26,.26,"ff9c36"],[-.21,0.,.37,.37,"ffe88c"],[.03,0.,.42,.42,"fffadc"]],s*1.09,12)
		plumes=finish(true)
	builder=null
	outlet=MeshInstance3D.new()
	outlet.mesh=plumes
	outlet.position=Vector3(-5.96,-.22,0)
	outlet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(outlet)

func burn(t):
	outlet.scale.x=.89+.16*sin(47.*t)+.09*sin(71.*t)
