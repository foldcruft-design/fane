extends Node3D
const Batch=preload("res://geometry.gd")
var game
var modules=[]
var removed=[]
var changes=[]
var debris=[]
var clouds=[]
var index=0
var life=[]
var path=""
var selected=-1
var distance=20.
var angle=.52
var tilt=.43
var elapsed=.0
var cursor=Batch.new()
var focus=Vector3(0,3.4,0)

func build(g):
	game=g
	path="user://workshop_"+str(g.site)+(".test" if g.testing else ".cfg")
	position=Vector3(0,.54,169)
	var config=ConfigFile.new()
	if config.load(path)==OK: removed=config.get_value("build","removed",[])
	var deck=Batch.new()
	add_child(deck)
	deck.piece("stone",Vector3.DOWN*.21,Vector3(27,.42,24),"777877")
	for i in range(-10,11,2):
		deck.box(Vector3(i,.01,0),Vector3(.026,.018,20),"c9c2ad")
		deck.box(Vector3(0,.01,i),Vector3(20,.018,.026),"c9c2ad")
	for s in [-1,1]:
		for j in range(-9,10):
			deck.box(Vector3(11*s,.05,j),Vector3(.49,.08,.96),"f6b230" if j%2 else "263134")
	deck.bake()
	_static(Vector3.DOWN*.24,Vector3(27,.46,24))
	for row in 2:
		for s in [-1,1]:
			for j in range(-1,2):
				_part(Vector3(j*3,1.63+row*3.4,s*3.8),Vector3(2.96,3.16,.35),"стена",row)
			for j in range(-1,2):
				_part(Vector3(s*4.36,1.63+row*3.4,j*2.4),Vector3(.35,3.16,2.36),"панель",row)
		for j in range(-1,2):
			_part(Vector3(j*3,3.31+row*3.4,0),Vector3(2.99,.2,8.08),"перекрытие",row)
	for i in 3:
		_part(Vector3(-3+i*3,6.99,0),Vector3(2.96,.31,8.27),"кровля",2)
	add_child(cursor)
	for s in [-1,1]:
		for t in [-1,1]:
			cursor.piece("box+",Vector3(.5*s,.5*t,0),Vector3(.02,.02,1),"ffb949")
			cursor.piece("box+",Vector3(.5*s,0,.5*t),Vector3(.02,1,.02),"ffb949")
			cursor.piece("box+",Vector3(0,.5*s,.5*t),Vector3(1,.02,.02),"ffb949")
	cursor.bake(false)
	cursor.hide()
	_pool()
	update(0)

func _shape(dim):
	var c=CollisionShape3D.new()
	c.shape=BoxShape3D.new()
	c.shape.size=dim
	return c

func _static(p,dim):
	var b=StaticBody3D.new()
	b.position=p
	add_child(b)
	b.add_child(_shape(dim))
	b.physics_material_override=PhysicsMaterial.new()
	b.physics_material_override.friction=.88
	return b

func _part(p,d,title,row):
	var node=Batch.new()
	add_child(node)
	node.position=p
	var wall=d.y>1.
	var color=["9b5137","bfc6bd","35576c"][row]
	if wall:
		node.piece("brick" if row==0 else "tower",Vector3.ZERO,d,color)
		node.box(Vector3.DOWN*1.45,Vector3(d.x+.13,.18,d.z+.13),"777673")
		node.box(Vector3.UP*1.41,Vector3(d.x+.12,.28,d.z+.12),"d3c6ac")
	else:
		node.piece("zinc" if row==2 else "stone",Vector3.ZERO,d,color)
		if row==2:
			for i in range(-3,4): node.box(Vector3(i*.41,.16,0),Vector3(.049,.083,8.26),"617479")
	node.bake()
	modules.append({"node":node,"bounds":AABB(p-d*.5,d),"title":title,"row":row,"body":_static(p,d)})
	_show(modules.size()-1,not removed.has(modules.size()-1))

func _show(i,value):
	var m=modules[i]
	m.node.visible=value
	m.node.scale=Vector3.ONE
	m.body.collision_layer=1 if value else 0

func _pool():
	for i in 24:
		var obj=RigidBody3D.new()
		var d=Vector3(.14+.072*(i%4),.14,.24)
		obj.add_child(_shape(d))
		var gfx=Batch.new()
		obj.add_child(gfx)
		gfx.box(Vector3.ZERO,d,["865034","645b4d","9d9186"][i%3])
		gfx.bake(false)
		obj.mass=.8+float(i%4)*.51
		obj.physics_material_override=PhysicsMaterial.new()
		obj.physics_material_override.friction=.81
		obj.physics_material_override.bounce=.14
		obj.continuous_cd=true
		obj.freeze=true
		obj.collision_layer=0
		obj.hide()
		add_child(obj)
		debris.append(obj)
		life.append(0.)
	for i in 3:
		var dust=CPUParticles3D.new()
		dust.emitting=false
		dust.one_shot=true
		dust.amount=46
		dust.explosiveness=.81
		dust.lifetime=1.38
		dust.direction=Vector3.UP
		dust.spread=85
		dust.gravity=Vector3.UP*.3
		dust.initial_velocity_min=.5
		dust.initial_velocity_max=1.8
		dust.scale_amount_min=.17
		dust.scale_amount_max=.67
		dust.mesh=QuadMesh.new()
		var m=StandardMaterial3D.new()
		m.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color=Color(.76,.64,.53,.21)
		var grad=GradientTexture2D.new()
		grad.fill=GradientTexture2D.FILL_RADIAL
		grad.fill_from=Vector2(.5,.5)
		grad.fill_to=Vector2(.5,1)
		grad.gradient=Gradient.new()
		grad.gradient.colors=PackedColorArray([Color.WHITE,Color.TRANSPARENT])
		m.albedo_texture=grad
		dust.mesh.material=m
		add_child(dust)
		clouds.append(dust)

func pick(screen:Vector2):
	var start=game.camera.project_ray_origin(screen)-position
	var end=start+game.camera.project_ray_normal(screen)*120
	var nearest=INF
	selected=-1
	for i in modules.size():
		if removed.has(i): continue
		var m=modules[i]
		var p=m.bounds.intersects_segment(start,end)
		if p!=null and p.distance_to(start)<nearest:
			selected=i
			nearest=p.distance_to(start)
	cursor.visible=selected>=0
	if selected>=0:
		cursor.position=modules[selected].node.position
		cursor.scale=modules[selected].bounds.size+Vector3.ONE*.19

func dismantle():
	if selected<0: return
	var m=modules[selected]
	removed.append(selected)
	m.body.collision_layer=0
	changes.append([selected,.0])
	var p=m.node.position
	var dust=clouds[removed.size()%3]
	dust.position=p
	dust.restart()
	dust.emitting=true
	for k in 8:
		var obj=debris[index]
		obj.position=p+Vector3(randf_range(-.75,.75),.14,randf_range(-.65,.65))
		obj.freeze=false
		obj.collision_layer=1
		obj.sleeping=false
		obj.linear_velocity=Vector3(randf_range(-3,3),randf_range(.5,2.4),randf_range(-3,3))
		obj.angular_velocity=obj.linear_velocity*2.
		obj.show()
		life[index]=5.
		index=(index+1)%debris.size()
	game.sound.cue("wood",global_position+p)
	selected=-1
	cursor.hide()
	save()

func restore(all):
	if removed.is_empty(): return
	while not removed.is_empty():
		_show(removed.pop_back(),true)
		if not all: break
	changes.clear()
	for i in removed: _show(i,false)
	cursor.hide()
	selected=-1
	save()

func save():
	var cfg=ConfigFile.new()
	cfg.set_value("build","removed",removed)
	if cfg.save(path)!=OK: push_error("Cannot save workshop")

func update(dt):
	elapsed+=dt
	for i in range(changes.size()-1,-1,-1):
		var entry=changes[i]
		entry[1]+=dt
		var m=modules[entry[0]]
		m.node.scale=Vector3.ONE*(1.-.76*smoothstep(.11,.42,entry[1]))
		if entry[1]>.43:
			m.node.hide()
			changes.remove_at(i)
	for i in life.size():
		if life[i]<=0: continue
		life[i]-=dt
		if life[i]<=0:
			debris[i].hide()
			debris[i].freeze=true
			debris[i].collision_layer=0
	game.camera.position=position+focus+Vector3(sin(angle)*cos(tilt),sin(tilt),cos(angle)*cos(tilt))*distance
	game.camera.look_at(position+focus)
	game.camera.fov=52
