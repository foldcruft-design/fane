extends "res://geometry.gd"
## Arcade airframes. Local forward is -Z.
const NAMES = ["ИСКРА", "ПОЛЮС", "ШМЕЛЬ"]
const TYPES = ["РАКЕТА   /   СПРИНТ", "РАКЕТА   /   ПЛАНЕР", "ДРОН   /   КВАДРО"]
const PACE = [56.0, 43.0, 29.0]
const TURN = [1.32, 1.61, 2.45]
const BLUE = "1657cb"
const RED = "e53236"
const AXIS = Vector3(PI / 2, 0, 0)
var model = 0
var propellers: Array[Node3D] = []
var plumes: Array[Node3D] = []

func build(id: int):
	model = id
	if id == 2:
		_quad()
	else:
		_racer(id == 1)
	bake()

func _racer(glider: bool):
	var trim = BLUE if glider else RED
	var base = "dbe6ed" if not glider else "243d61"
	piece("tube", Vector3.ZERO, Vector3(1.02,3.55,1.02),base,AXIS)
	piece("ball",Vector3(0,0,-1.7),Vector3(1.02,1.02,2.4),BONE)
	piece("ball",Vector3(0,0,-2.36),Vector3(0.61,0.61,1.28),trim)
	piece("ball",Vector3(0,.35,-.73),Vector3(.66,.5,1.49),DARK)
	piece("ball",Vector3(0,.395,-.76),Vector3(.6,.47,1.35),"26859d")
	for i in 3:
		piece("tube",Vector3(0,0,.37+.17*i),Vector3(1.044,.172,1.044),[BONE,BLUE,RED][i],AXIS)
	for z in [-1.77,-1.65,1.47,1.7]:
		piece("tube",Vector3(0,0,z),Vector3(1.045,.056,1.045),STEEL,AXIS)
	for s in [-1,1]:
		var span = 2.18 if glider else 1.15
		for i in 9:
			var u = i/8.0
			var x = (.38 + span*u) * s
			var z = (.13 if glider else .8) + u*(1.12 if glider else .82)
			var chord = lerpf(1.59, .54, u)
			box(Vector3(x,0,z),Vector3(span*.135,.107,chord), trim if i>=7 else base,Vector3(0,-s*.16,0))
			box(Vector3(x,.007,z-chord*.47),Vector3(span*.14,.12,.08),STEEL)
		box(Vector3((span+.38)*s,.135,1.24 if glider else 1.61),Vector3(.072,.42,.65),BONE,Vector3(-.39,0,-s*.24))
		piece("box+",Vector3((span+.39)*s,.32,1.31 if glider else 1.7),Vector3(.11,.055,.31),RED if s<0 else CYAN)
		box(Vector3(.5*s,0,-.55),Vector3(.06,.099,1.5),trim)
		for j in 5:
			box(Vector3(.353*s,.355,1.02+j*.084),Vector3(.204,.032,.044),DARK,Vector3(0,0,-s*.79))
		box(Vector3(s*.23,.57,1.45),Vector3(.09,.85,.67),trim,Vector3(-.49,0,-s*.28))
		box(Vector3(s*.318,.88,1.61),Vector3(.092,.087,.68),BONE,Vector3(-.49,0,-s*.28))
		if glider:
			_motor(Vector3(s*.94,0,1.23),.63)
	_motor(Vector3(0,0,1.73),1.0)
	for s in [-1,1]:
		var decal = Label3D.new()
		decal.text = "СЕВЕР   /   0"+str(model+1)
		decal.font_size = 60
		decal.pixel_size = .0024
		decal.outline_size = 0
		decal.modulate = Color(BONE if glider else DARK)
		decal.position = Vector3(.507*s,.115,-.61)
		decal.rotation.y = PI*.5*s
		add_child(decal)

func _motor(pos: Vector3, k: float):
	piece("tube",pos,Vector3(1.025,1.0,1.025)*k,STEEL,AXIS)
	for i in 4:
		piece("tube",pos+Vector3.BACK*(.18+i*.105)*k,Vector3(1.06,.051,1.06)*k,DARK,AXIS)
	piece("tube+",pos+Vector3.BACK*.519*k,Vector3(.83,.045,.83)*k,"ff783a",AXIS)
	var fire = preload("res://geometry.gd").new()
	add_child(fire)
	fire.position = pos + Vector3.BACK*.54*k
	fire.piece("ball+",Vector3.BACK*.54*k,Vector3(.68,.68,1.4)*k,"fff4b1")
	fire.piece("cone+",Vector3.BACK*1.28*k,Vector3(.71,2.4,.71)*k,"ff7638",AXIS)
	fire.bake(false)
	plumes.append(fire)

func _quad():
	piece("ball",Vector3.ZERO,Vector3(1.68,.78,2.24),BONE)
	piece("ball",Vector3(0,-.15,0),Vector3(1.72,.66,2.28),DARK)
	piece("ball",Vector3(0,.18,0),Vector3(1.47,.56,1.69),BLUE)
	box(Vector3(0,.46,0),Vector3(.25,.04,1.03),BONE)
	box(Vector3(0,.1,1.06),Vector3(.83,.16,.17),RED)
	piece("box+",Vector3(0,.12,1.156),Vector3(.55,.05,.02),CYAN)
	for s in [-1,1]:
		for t in [-1,1]:
			var p = Vector3(1.54*s, .08, 1.26*t)
			beam(Vector3.ZERO,p,.27,STEEL)
			beam(Vector3(.41*s,-.17,.41*t),Vector3(.79*s,-.73,.63*t),.1,STEEL)
			piece("ring",p,Vector3(1.95,2.8,1.95),DARK)
			piece("ring",p+Vector3.UP*.1,Vector3(1.93,1.12,1.93),RED if t>0 else BONE)
			piece("tube",p,Vector3(.39,.46,.39),BONE)
			var fan = preload("res://geometry.gd").new()
			add_child(fan)
			fan.position = p+Vector3.UP*.13
			for i in 3:
				fan.box(Vector3.ZERO,Vector3(1.53,.042,.113),STEEL,Vector3(0,PI*i/3.0,.13))
			fan.bake(false)
			propellers.append(fan)
		box(Vector3(.79*s,-.74,0),Vector3(.12,.12,1.74),DARK)

func animate(t: float, flying: bool, boost: bool):
	for i in propellers.size():
		propellers[i].rotation.y = t*(32 if flying else 4)*(1 if i%2 else -1)
	for fire in plumes:
		fire.visible = flying
		fire.scale.z = (1.7 if boost else .84) + sin(t*47)*.14
