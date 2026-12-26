extends "res://geometry.gd"
## Stylised exterior meshes in arbitrary scene units. Flight uses arcade controls only.
const NAMES = ["Искандер-М", "Калибр", "Гиперзвук", "Герань"]
const TYPES = ["РАКЕТА", "КРЫЛАТАЯ РАКЕТА", "РАКЕТА", "БЕСПИЛОТНИК"]
# Arcade world units per game second. The film timeline has its own pacing.
const PACE = [230.,195.,280.,78.]
const BOOST = [1200.,1200.,1200.,138.]
const CINEMA_PACE = [86.,69.,108.,43.]
const TURN = [1.50,1.64,1.33,2.1]
const AXIS = Vector3(PI / 2,0,0)
const METAL = "484c4e"
var model := 0
var prop: Node3D
var plume: Node3D
var skin = SurfaceTool.new()

func build(id: int):
	model = id
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	match id:
		0: _olive()
		1: _pearl()
		2: _silver()
		3: _delta()
	var shell = MeshInstance3D.new()
	shell.mesh = skin.commit()
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://finish.gdshader")
	mat.set_shader_parameter("brushed",preload("res://relief.gd").tile("enamel"))
	shell.material_override = mat
	add_child(shell)
	bake()
	if model!=3: _jet()

func _surface(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: String,na: Vector3,nb: Vector3):
	skin.set_color(Color(col))
	var inward = (b-a).cross(c-a).dot(na)>0
	for i in ([0,2,1,2,0,3] if inward else [0,1,2,2,3,0]):
		skin.set_normal(na if i in [0,3] else nb)
		skin.add_vertex([a,b,c,d][i])

func _body(profile: Array):
	for j in range(1,profile.size()):
		var f = profile[j-1]
		var t = profile[j]
		for k in 48:
			var a = Vector3.RIGHT.rotated(Vector3.BACK,TAU*k/48.0)
			var b = Vector3.RIGHT.rotated(Vector3.BACK,TAU*(k+1)/48.0)
			var dz = t[0]-f[0]
			var taper = Vector3.FORWARD*(t[1]-f[1])
			_surface(a*f[1]+Vector3.BACK*f[0],b*f[1]+Vector3.BACK*f[0],
				b*t[1]+Vector3.BACK*t[0],a*t[1]+Vector3.BACK*t[0],t[2],
				(a*dz+taper).normalized(),(b*dz+taper).normalized())

func _stripe(z: float,rad: float,width: float,col: String):
	piece("tube",Vector3.BACK*z,Vector3(rad*2,width,rad*2),col,AXIS)

func _panel(angle: float,points: Array,depth: float,color: String):
	var basis = Basis(Vector3.BACK,angle)
	var dy = basis.y*depth*.5
	var v: Array[Vector3] = []
	for pt in points: v.append(basis*Vector3(pt[0],0,pt[1]))
	for s in [-1,1]:
		skin.set_color(Color(color))
		skin.set_normal(basis.y*s)
		for j in range(1,v.size()-1):
			var inward = (v[j]-v[0]).cross(v[j+1]-v[0]).dot(basis.y)*s>0
			for i in ([0,j+1,j] if inward else [0,j,j+1]): skin.add_vertex(v[i]+dy*s)
	for i in v.size():
		var a = v[i-1]
		var b = v[i]
		var n = dy.cross(b-a).normalized()
		_surface(a+dy,b+dy,b-dy,a-dy,color,n,n)

func _detail(tint: String):
	for k in 4:
		var r = TAU*(k+.5)/4
		var b = Basis(Vector3.BACK,r)
		var side = b.x
		for z in ([-1.17] if model==2 else [-1.17,.54,1.84]):
			box(side*.346+Vector3.BACK*z,Vector3(.013,.085,.29),tint,Vector3(0,0,r))
		for z in ([-1.14] if model==2 else [-1.14,1.83]):
			for i in 4:
				box(side*.353+Vector3.BACK*(z+i*.042),Vector3(.01,.058,.015),METAL,Vector3(0,0,r))
	for j in 28:
		var axis = Vector3.RIGHT.rotated(Vector3.BACK,TAU*j/28.)
		piece("ball",axis*[.358,.334,.31][model]+Vector3.BACK*2.08,Vector3.ONE*.022,"aaac9e")

func _olive():
	_body([[-3.72,.002],[-3.49,.088,"797954"],[-3.09,.19,"808261"],[-2.63,.282,"787b53"],
		[-2.25,.329,"777c55"],[-1.95,.34,"747955"],[-1.25,.34,"727651"],[-1.19,.347,"474e37"],
		[.73,.347,"777c52"],[.79,.357,"555e41"],[2.58,.357,"626a4a"],[2.64,.39,"393e35"],[3.01,.39,"727456"],[3.02,0.0,METAL]])
	for z in [-2.26,-1.89,-1.28,-1.21,.71,.79,1.95,2.09,2.58]:
		_stripe(z,.344 if z< -1.2 else (.351 if z<.79 else .361),.022,"343e32")
	for j in 4:
		var a = PI*j*.5+PI*.25
		_panel(a,[[.31,1.97],[.75,2.66],[.74,2.99],[.32,2.98]],.056,"676d4b")
		box(Vector3.RIGHT.rotated(Vector3.BACK,a)*.347+Vector3.BACK*.73,Vector3(.05,.074,2.63),"62694a",Vector3(0,0,a))
	_detail("a7a881")

func _pearl():
	_body([[-3.65,0],[-3.57,.108,"343f4c"],[-3.42,.206,"404e5d"],[-3.18,.296,"4c5965"],
		[-2.93,.334,"475560"],[-2.84,.342,"303e49"],[-2.81,.346,"899098"],[-2.5,.346,"d1d1cb"],
		[1.82,.346,"e3e1d7"],[1.94,.34,"b6b9b8"],[2.59,.334,"e0dfd5"],[2.65,.29,METAL],[3.04,.29,"afb3b1"],[3.05,0,METAL]])
	for z in [-2.77,-2.64,-1.28,-1.21,.98,1.063,1.93,2.42,2.53]:
		_stripe(z,.35 if z<1.9 else .341,.025,"37404b")
	for j in 2:
		_panel(PI*j,[[.30,-.34],[1.68,-.13],[1.7,.34],[.32,.42]],.041,"d2d3cb")
	for j in 4:
		_panel(PI*j,[[.28,1.96],[.8,2.39],[.78,2.68],[.28,2.61]],.046,"a8b1b5")
	_detail("b1b3b0")

func _silver():
	_body([[-3.68,0],[-2.89,.145,"384049"],[-2.84,.16,"676e79"],[-1.19,.347,"eceee9"],
		[.46,.347,"d8dde0"],[.5,.36,"90999f"],[.6,.36,"d4d8da"],[.64,.31,"4a5359"],
		[2.51,.31,"384450"],[2.63,.36,"8b908e"],[2.99,.36,"a4aaad"],[3.01,0,"656769"]])
	for z in [-1.18,.35,.475,.58,2.71,2.93]: _stripe(z,.364 if z>.4 else .35,.028,METAL)
	for j in 4:
		_panel(PI*j+.785,[[.281,1.85],[.706,2.43],[.718,2.76],[.276,2.69]],.04,"c1c9cd")
		_panel(PI*j,[[.31,-.85],[.46,-.45],[.46,.40],[.31,.41]],.037,"9da9b4")
	_detail("798391")

func _delta():
	var shell = "afaea1"
	_body([[-2.54,0],[-2.46,.14,"868780"],[-2.23,.246,"aaa99d"],[-1.67,.303,shell],[-.61,.326,"c1beb1"],
		[.59,.292,"a9a99f"],[1.19,.174,"7a7d7a"],[1.62,.157,METAL],[1.64,0,METAL]])
	for s in [-1,1]:
		var a = PI if s<0 else 0.0
		_panel(a,[[.09,-2.22],[2.94,1.52],[2.94,1.96],[.12,1.12]],.129,"9c9b8e")
		_panel(a,[[.12,-2.13],[2.85,1.59],[.12,1.08]],.173,"a8a99e")
		_panel(a,[[.63,1.29],[2.83,1.945],[2.84,2.07],[.63,1.46]],.073,"828784")
		beam(Vector3(s*.43,.092,-1.74),Vector3(s*2.81,.09,1.46),.018,"73797d")
		beam(Vector3(s*.49,.092,.89),Vector3(s*2.87,.09,1.66),.018,"7a7c77")
		for y in [-1,1]:
			var x0 = 2.92*s
			var v = [Vector3(x0,0,1.20),Vector3(x0,.62*y,1.88),Vector3(x0,.63*y,2.08),Vector3(x0,0,2.08)]
			_surface(v[0],v[1],v[2],v[3],"9b9e97",Vector3.RIGHT*s,Vector3.RIGHT*s)
		for i in 6:
			box(Vector3(s*.225,.04,.48+.065*i),Vector3(.176,.068,.035),METAL)
	for z in [-2.18,-.44,1.15]: _stripe(z,.258 if z< -2 else (.327 if z<0 else .19),.018,"706e6b")
	prop = preload("res://geometry.gd").new()
	add_child(prop)
	prop.position = Vector3.BACK*1.72
	for s in [-1,1]:
		prop.piece("ball",Vector3(s*.412,0,0),Vector3(.82,.113,.048),"322e29",Vector3(.4,0,.057))
	prop.piece("tube",Vector3.ZERO,Vector3(.18,.22,.18),"878476",AXIS)
	prop.bake(false)

func _jet():
	for j in 4:
		_stripe(3.045+j*.055,.302-j*.014,.063,"373e43" if j%2==0 else "565e62")
	_stripe(3.26,.224,.018,"171a1c")
	plume = preload("res://geometry.gd").new()
	add_child(plume)
	plume.position = Vector3.BACK*3.27
	plume.piece("tube+",Vector3.ZERO,Vector3(.417,.05,.417),"ff8130",AXIS)
	plume.piece("cone+",Vector3.BACK*.44,Vector3(.455,.88,.455),"ffd687",AXIS)
	plume.piece("cone+",Vector3.BACK*.718,Vector3(.302,1.43,.302),"fff6d8",AXIS)
	plume.bake(false)
	for kind in ["tube+","cone+"]:
		var glow=ShaderMaterial.new()
		glow.shader=preload("res://plume.gdshader")
		glow.set_shader_parameter("turbulence",noise_map())
		glow.set_shader_parameter("tint",Color(["ff8a43","8acaff","b3cfff"][model]))
		plume.meshes[kind].material=glow

func animate(t: float, flying: bool, boost: bool):
	if prop: prop.rotation.z = t*(65.0 if flying else 1.38)
	if plume:
		plume.visible = flying
		for m in plume.meshes.values(): m.material.set_shader_parameter("clock",t)
		plume.scale.z = (1.72 if boost else .89)+sin(t*57)*.095

# Sample the visual envelope only. These points are used by the hangar camera.
func display_points() -> PackedVector3Array:
	var pts = PackedVector3Array()
	if model==3:
		pts.append(Vector3(0,0,-2.58))
		for s in [-1,1]:
			for y in [-.68,.68]:
				pts.append(Vector3(2.94*s,y,2.1))
				pts.append(Vector3(2.94*s,y,1.63))
				pts.append(Vector3(.5*s,y,1.74))
	else:
		pts.append(Vector3(0,0,-3.76))
		for s in [-1,1]:
			for y in [-1,1]:
				pts.append(Vector3(.59*s,.59*y,3.04))
				pts.append(Vector3(.32*s,.32*y,-2.59))
				if model==1:
					pts.append(Vector3(1.7*s,0.,.39*y))
					pts.append(Vector3(.8*s,0,2.64))
					pts.append(Vector3(0,.8*y,2.64))
	return pts
