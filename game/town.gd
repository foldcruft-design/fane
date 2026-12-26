extends Node3D
const Batch=preload("res://geometry.gd")
var game
var cars=[]
var people=[]
var signals=[]
var routes=[]
var lane_lights=[]
var time=0.
var junction:Vector3
var walk_width=9.
var quality=2
var crossings=0
var stopped=0
var obstacles=[]
var steps=0
func road_height(point):
	var r=game.district.avenue()
	var dz=minf(absf(point.z-r.position.y),absf(point.z-r.end.y))
	var y=[.085,.11,.203,.16,.16,.16][game.site]
	if game.site==2: y=lerpf(y,.33,smoothstep(42.,47.,point.x))
	var cross=[.15,.27,.32,.34,.34,.34][game.site]
	var half=[6.5,9.5,4.5,7.5,7.5,7.5][game.site]
	return lerpf(y,cross,1.-smoothstep(half-1.,half+1.,dz))

func build(root):
	game=root
	var r=game.district.avenue()
	junction=Vector3(r.position.x,0,r.position.y+46)
	walk_width=14. if game.site==1 else (7.4 if game.site==2 else 9.)
	for sign_x in [-1,1]:
		var p=junction+Vector3(walk_width*sign_x,0,-sign_x*3.8)
		var pole=Batch.new()
		add_child(pole)
		pole.box(p+Vector3.UP*2.45,Vector3(.18,4.9,.18),"283538")
		pole.box(p+Vector3.UP*4.32,Vector3(.81,2.15,.51),"132124")
		for j in 3:
			pole.piece("ball+",p+Vector3.UP*(4.98-j*.66),Vector3(.44,.44,.62),"253330")
		pole.bake()
		signals.append(pole)
		obstacles.append(p)
		obstacles.append(junction+Vector3(walk_width*sign_x,0,14*sign_x))
		var path=Curve3D.new()
		var lo=Vector3(r.position.x,0,r.position.y)+Vector3.ONE*sign_x*2.58
		var hi=Vector3(r.end.x,0,r.end.y)-Vector3.ONE*sign_x*2.58
		lo.y=.43
		hi.y=.43
		var corners=[lo,Vector3(lo.x,.43,hi.z),hi,Vector3(hi.x,.43,lo.z)]
		if sign_x<0: corners=[corners[1],corners[0],corners[3],corners[2]]
		for i in 4:
			var cur=corners[i]
			var arrive=(cur-corners[(i+3)%4]).normalized()
			var depart=(corners[(i+1)%4]-cur).normalized()
			path.add_point(cur-arrive*10,Vector3.ZERO,arrive*5.52)
			path.add_point(cur+depart*10,-depart*5.52)
		path.add_point(path.get_point_position(0))
		path.bake_interval=.6
		routes.append(path)
		var count=clampi(int(path.get_baked_length()/48),6,10)
		for i in count:
			var vehicle=_car(i%3,(i+sign_x+2)%5)
			vehicle.path=path
			vehicle.sign_x=sign_x
			vehicle.offset=fposmod((i+.47)*path.get_baked_length()/count,path.get_baked_length())
			vehicle.speed=7.8
			vehicle.next=sign_x
			vehicle.dwell=0.
			vehicle.boarded=false
			vehicle.pitch=0.
			vehicle.suspension=0.
			vehicle.prev_dir=Vector3.ZERO
			cars.append(vehicle)
		for i in count: cars[cars.size()-count+i].next=cars.size()-count+(i+1)%count
	for i in 20:
		var actor=_person(i)
		actor.side=1 if i%2 else -1
		actor.wait=(i%5)*1.37
		actor.state=0
		actor.walk=1.94+.12*(i%5)
		actor.phase=i
		actor.node.position=junction+Vector3(actor.side*(walk_width+(i%3-1)*.68),.43,actor.side*(i+5))
		actor.pos=actor.node.position
		people.append(actor)
	update(.016)

func _car(kind:int,c:int):
	var node=Node3D.new()
	var chassis=Batch.new()
	add_child(node)
	node.add_child(chassis)
	var color=["a95036","2d627c","e4dabd","a47940","35514e"][c]
	var length=[4.67,5.81,9.47][kind]
	var height=[1.6,2.3,2.86][kind]
	if kind==2: color="d69536"
	chassis.piece("saloon" if kind==0 else "box",Vector3(0,.78,0),Vector3(2.14,.86,length),color)
	chassis.box(Vector3(0,.42,0),Vector3(2.16,.14,length+.12),"1e2b32")
	var upper=length-(1.87 if kind==0 else .36)
	if kind==0:
		chassis.piece("canopy",Vector3(0,1.416,.08),Vector3(2.06,.661,3.54),"203444")
		chassis.box(Vector3(0,1.74,.116),Vector3(1.31,.064,1.25),color)
		for s in [-1,1]:
			chassis.beam(Vector3(s*.7,1.66,-.49),Vector3(s*.94,1.1,-1.59),.075,color)
			chassis.beam(Vector3(s*.7,1.66,.72),Vector3(s*.94,1.11,1.79),.14,color)
			chassis.box(Vector3(.86*s,1.39,.14),Vector3(.07,.53,.108),"15202a")
			for k in [-1,1]:
				chassis.box(Vector3(1.018*s,1.01,k*.68+.21),Vector3(.06,.054,.21),"a1acb1")
	else:
		chassis.piece("glass",Vector3(0,(height+1.04)*.5,.06),Vector3(1.99,height-1.,upper),"213441")
		chassis.box(Vector3(0,height,.06),Vector3(2.09,.15,upper),color)
	chassis.box(Vector3(0,.78,-length*.5),Vector3(.94,.31,.069),"1e2831")
	for k in [-1,1]:
		chassis.box(Vector3(0,.78+k*.09,-length*.5-.035),Vector3(.92,.032,.02),"a4b3b6")
		chassis.box(Vector3(0,.61,k*(length*.5+.052)),Vector3(.56,.17,.028),"e0dbca")
		chassis.box(Vector3(k*.72,.51,-length*.5),Vector3(.26,.08,.08),"a6b0ba")
	if kind==1: chassis.box(Vector3(0,1.69,1.04),Vector3(2.03,1.29,3.6),color)
	var lights=Batch.new()
	var rolling=[]
	chassis.add_child(lights)
	for s in [-1,1]:
		for j in (6 if kind==2 else 2 if kind==1 else 0):
			chassis.box(Vector3(s,(height+1.04)*.5,upper*(float(j)/(5 if kind==2 else 1)-.5)),Vector3(.11,height-1.,.14),color)
		for k in [-1,1]:
			var wheel=Vector3(1.*s,.43,length*.31*k)
			chassis.piece("tube",wheel,Vector3(.86,.34,.86),"171d21",Vector3(0,0,PI*.5))
			chassis.piece("tube",wheel+Vector3(.19*s,0,0),Vector3(.49,.05,.49),"9da3a4",Vector3(0,0,PI*.5))
			chassis.piece("tube",wheel+Vector3(.22*s,0,0),Vector3(.22,.05,.22),"414e57",Vector3(0,0,PI*.5))
			for spoke in 5:
				var a=spoke*TAU/5
				var i=chassis.box(wheel+Vector3(s*.23,.157*cos(a),.157*sin(a)),Vector3(.026,.139,.058),"475664",Vector3(a,0,0))
				rolling.append([i,wheel+Vector3(s*.23,0,0),a])
			chassis.box(Vector3(.69*s,.93,length*.5*k),Vector3(.41,.148,.06),"e5d7bc" if k<0 else "99322b")
		lights.piece("ball+",Vector3(s*.69,.93,-length*.5-.05),Vector3(.43,.146,.094),"fff1bf")
		lights.box(Vector3(s*.77,.94,length*.5+.05),Vector3(.34,.21,.12),"ff4128")
		chassis.box(Vector3(1.11*s,1.27,-upper*.37),Vector3(.28,.17,.19),color)
	chassis.piece("shade",Vector3(0,.045,0),Vector3(3.17,.02,length*1.23),"212626")
	lights.bake(false)
	chassis.bake()
	for part in chassis.get_children():
		if part is MultiMeshInstance3D: part.visibility_range_end=330
	return {"node":node,"body":chassis,"glow":lights,"length":length,"kind":kind,"rolling":rolling}

func _person(i):
	var node=Node3D.new()
	add_child(node)
	var trunk=Batch.new()
	node.add_child(trunk)
	var skin=["855740","dca780","bf875a"][i%3]
	var coat=["b76c45","334458","d9b876","556942","708093","863e39"][i%6]
	trunk.box(Vector3(0,1.14,0),Vector3(.48,.73,.31),coat)
	trunk.piece("ball",Vector3(0,1.68,0),Vector3(.35,.42,.34),skin)
	trunk.piece("ball",Vector3(0,1.8,.025),Vector3(.38,.22,.39),"3f3128" if i%3 else coat)
	if i%2: trunk.box(Vector3(0,1.22,.21),Vector3(.39,.45,.23),"473f33")
	trunk.piece("shade",Vector3(0,.02,0),Vector3(1.5,.01,.94),"20241e")
	trunk.bake(false)
	var limbs=[]
	for j in 4:
		var leg=j<2
		var bone=Batch.new()
		node.add_child(bone)
		bone.position=Vector3((.13 if leg else .31)*(1 if j%2 else -1),.84 if leg else 1.42,0)
		bone.box(Vector3(0,-.36,0),Vector3(.157,.68,.17),"28333c" if leg else coat)
		bone.box(Vector3(0,-.73,-.035),Vector3(.17,.14,.26 if leg else .14),"20262b" if leg else skin)
		bone.bake(false)
		limbs.append(bone)
	node.scale=Vector3.ONE*(.92+.059*(i%4))
	return {"node":node,"limbs":limbs}

var deferred=.0
var previous_signal=-1
func update(dt):
	deferred+=dt
	if game.camera.position.distance_squared_to(junction)>650.*650. and deferred<.135: return
	dt=deferred
	deferred=0.
	time+=dt
	var phase=fmod(time,32.)
	var open=phase>=15. and phase<18.
	var light=2 if phase<11.5 else (1 if phase<14. else 0)
	if previous_signal!=light:
		previous_signal=light
		for pole in signals:
			for j in 3: pole.batches["ball+"].set_instance_color(j,Color(["fc4a31","ffc54a","67ed99"][j]) if j==light else Color("283836"))
	var eye=game.camera.position
	for car in cars:
		var path=car.path
		var node=car.node
		var close=eye.distance_squared_to(node.position)<16000
		node.visible=eye.distance_squared_to(node.position)<pow(170+quality*65,2)
		var rel=(path.sample_baked(car.offset)-junction)
		var stop=-rel.z*car.sign_x
		var in_lane=absf(rel.x)<6.
		var target=9.4 if car.kind!=2 else 7.9
		var ahead=cars[car.next]
		var distance=fposmod(ahead.offset-car.offset,path.get_baked_length())-(car.length+ahead.length)*.5-2.1
		target=minf(target,maxf(0,distance*.84))
		if in_lane and light!=2 and stop>3.6+car.length*.5:
			target=minf(target,maxf(0.,stop-5.-car.length*.5)*1.48)
			if car.speed<.4: stopped+=1
		if car.kind==2 and in_lane and not car.boarded and stop>13.:
			target=minf(target,maxf(0.,stop-14)*1.36)
			if stop<14.7:
				car.boarded=true
				car.dwell=2.8
				if close: game.sound.cue("door",node.position)
		if not in_lane: car.boarded=false
		car.dwell=maxf(.0,car.dwell-dt)
		if car.dwell>0: target=0.
		var v=move_toward(car.speed,target,dt*(3.8 if target>car.speed else 7.8))
		car.offset=fposmod(car.offset+v*dt,path.get_baked_length())
		var pos=path.sample_baked(car.offset)
		var dir=(path.sample_baked(fposmod(car.offset+1.4,path.get_baked_length()))-pos).normalized()
		pos.y=road_height(pos)
		node.position=pos
		node.basis=Basis.looking_at(dir)
		if close:
			var pitch=clampf((v-car.speed)/maxf(.001,dt)*.006,-.04,.04)
			car.suspension+=(78.*(pitch-car.pitch)-12.*car.suspension)*dt
			car.pitch+=car.suspension*dt
			car.body.rotation=Vector3(car.pitch,0,clampf(dir.cross(car.prev_dir).y*2.,-.045,.045))
			car.body.position.y=sin(car.offset*1.6)*v*.0013
			if eye.distance_squared_to(pos)<2100.:
				for info in car.rolling:
					var spin=Basis(Vector3.RIGHT,info[2]-car.offset/.43)
					car.body.batches.box.set_instance_transform(info[0],Transform3D(spin*Basis.from_scale(Vector3(.026,.139,.058)),info[1]+spin.y*.157))
		car.prev_dir=dir
		car.speed=v
		car.glow.visible=game.lighting.lamps>.32
	for i in people.size():
		var a=people[i]
		var near=eye.distance_squared_to(a.pos)<pow(108.+quality*25.,2)
		a.node.visible=i<8+quality*4 and near
		if i>=8+quality*4: continue
		if not near and (steps+i)%6: continue
		var delta=dt if near else dt*6.
		var side=a.side
		var margin=walk_width+((i/2)%4-1.5)*.52
		var lane=(.29+.62*((i/2)%3))*side
		var along=(i/6)*1.33
		var route=[Vector3(margin*side,0,lane+side*along),Vector3(-margin*side,0,lane),Vector3(-margin*side,0,-side*(13+i%6)),Vector3(-margin*side,0,-side*(24+i%7))]
		if a.wait>0:
			a.wait-=delta
			continue
		if a.state==1 and not a.get("admitted",false):
			if i%4==3:
				a.side*=-1
				a.state=2
				a.wait=2.5
				continue
			if not open or phase<15.+(i/6)*.77:
				for limb in a.limbs: limb.rotation.x=.0
				continue
		a.admitted=a.state==1
		var target=junction+route[a.state]+Vector3.UP*.43
		var walk=target-a.pos
		if walk.length()<.22:
			a.state+=1
			if a.state==2: crossings+=1
			if a.state==3:
				a.wait=2.+i%4
				for limb in a.limbs: limb.rotation.x=.0
			if a.state==4:
				a.wait=1.37
				a.state=0
				a.side*=-1
			continue
		var velocity=walk.normalized()
		if a.state!=1:
			for obstacle in obstacles:
				if a.pos.distance_squared_to(obstacle)<3.3 and walk.length()>2.:
					velocity.x-=.62*signf(a.pos.x-junction.x)
		if near:
			for other in people:
				if other==a or not other.node.visible: continue
				var sep=a.pos-other.pos
				var dist=sep.length_squared()
				if dist>.002 and dist<.86: velocity+=sep.normalized()*(.86-dist)*.71
		a.pos=a.pos.move_toward(target,delta*a.walk) if walk.length()<2. else a.pos+velocity.normalized()*delta*a.walk
		a.node.position=a.pos
		a.node.position.y=lerpf(road_height(a.pos)+.024,.395,smoothstep(walk_width-2.,walk_width-1.6,absf(a.pos.x-junction.x)))
		if not a.node.visible: continue
		a.node.rotation.y=atan2(-velocity.x,-velocity.z)
		a.phase+=delta*a.walk*4.4
		for j in 4: a.limbs[j].rotation.x=sin(a.phase)*(.43 if j in [0,3] else -.43)
		if eye.distance_squared_to(a.pos)<125: game.sound.cue("steps",a.pos)
	steps+=1
