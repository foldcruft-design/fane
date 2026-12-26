extends Node3D
## Screen-space arcade challenge with unoccupied props and fictional AI planes.
const Batch=preload("res://geometry.gd")
const Burst=preload("res://burst.gd")
const Wreck=preload("res://wreck.gd")
const Frontier=preload("res://frontier.gd")
const HUES=["efa538","28afb5","e46539","3991cf","df5146"]
const LENGTH=75.
var game
var actors=[]
var vfx=[]
var remains=[]
var tracks=[]
var fire=[]
var engine=AudioStreamPlayer3D.new()
var rush=AudioStreamPlayer3D.new()
var elapsed=0.
var origin=Vector3.ZERO
var running=false
var flying=false
var over=false
var wave=1
var score=0
var chain=0
var peak=0
var last_hit=-9.
var jets=0
var buses=0
var misses=0
var best=0
var broken_record=false
var refill=0.
var charge=6.
var switch_time=-5.
var points=0
var score_point=Vector2.ZERO
var stage=0
var effects=0
var notice=""
var next_id=0

func init(g):
	game=g
	for player in [engine,rush]:
		add_child(player)
		player.unit_size=43.
		player.max_distance=225.
		player.bus="Effects"
		player.volume_db=-12.
	engine.stream=game.sound.library.engine
	rush.stream=game.sound.library.howl
	rush.pitch_scale=1.38

func clear():
	engine.stop()
	rush.stop()
	for a in actors: a.node.free()
	actors.clear()
	for arr in [vfx,remains,fire]:
		for n in arr:
			if is_instance_valid(n): n.free()
		arr.clear()
	tracks.clear()
	running=false
	flying=false
	over=false
	chain=0
	score=0
	last_hit=-9.
	wave=1
	peak=0
	jets=0
	buses=0
	misses=0
	refill=0.
	elapsed=0.
	switch_time=-5.
	charge=6.
	broken_record=false
	notice=""
	next_id=0
	effects=0

func start(free=false):
	clear()
	flying=free
	running=true
	stage=game.sector if game.sector!=0 else 1
	origin=game.district.frontier.stops[stage-1]
	if free:
		if game.fighters: spawn_wave()
		elif game.sector!=0: spawn(false,0)
	else:
		best=game.records[game.site*2+int(game.fighters)]
		spawn_wave()
		frame()
	move_all()

func spawn_wave():
	if game.fighters:
		for j in (2+mini(3,wave-1)): spawn(true,j)
	if not flying:
		for j in (2 if game.fighters else mini(5,2+wave)): spawn(false,j)
	switch_time=elapsed
	notice="ВОЛНА  %02d"%wave

func spawn(air,i):
	var n=preload("res://falcon.gd").new() if air else Batch.new()
	add_child(n)
	var color=HUES[(next_id+wave)%HUES.size()]
	if air:
		n.build(color,next_id%3)
	else:
		coach(n,color)
		n.bake()
	var count=1 if not air or wave<3 else 2
	var a={"node":n,"air":air,"slot":i,"life":count,"color":color,"id":next_id,"blink":.0}
	if flying and air:
		# Take a single snapshot. After this only the game clock moves the racer.
		var dir=-game.plane.basis.z
		dir.y=0.
		dir=dir.normalized()
		a.along=dir
		a.side=dir.cross(Vector3.UP)
		a.born=elapsed
		a.pace=(43.+3.*i if game.model==3 else 98.+9.*i)+mini(wave-1,4)*2.
		var lateral=[0.,-23.,42.,-57.,31.][i]+(0. if wave==1 else 18.*sin(2.1*wave+i))
		a.base=game.plane.position+dir*(124.+64.*i)+a.side*lateral+Vector3.UP*(2.+6.*i)
		a.base.y=clampf(a.base.y,40.,342.)
		n.position=a.base
		a.prev=n.position
	actors.append(a)
	next_id+=1

func shift_routes(offset):
	for a in actors:
		if a.air:
			a.base+=offset
			a.node.position+=offset
			a.prev+=offset

func crossing(begin,end):
	if not flying or not running: return
	for i in range(actors.size()-1,-1,-1):
		var a=actors[i]
		if not a.air: continue
		var p=a.node.position
		var rel0=begin-a.prev
		var rel1=end-p
		var near=Geometry3D.get_closest_point_to_segment(Vector3.ZERO,rel0,rel1)
		if near.length_squared()<7.6*7.6:
			smash(a)
		elif rel1.length_squared()>740.*740. or (rel1.dot(a.along)>235. and rel1.dot(-game.plane.basis.z)>0.):
			actors.remove_at(i)
			a.node.free()
			if actors.is_empty(): refill=.28

func coach(g,c):
	# A crash-test shell with no seats or passengers.
	g.piece("zinc",Vector3(0,-.52,0),Vector3(10.84,1.55,2.68),c)
	g.box(Vector3(0,-1.,0),Vector3(10.98,.24,2.79),"243345")
	g.piece("glass",Vector3(0,.78,0),Vector3(10.7,1.24,2.59),"254053")
	g.box(Vector3(0,1.49,0),Vector3(10.85,.33,2.7),c)
	g.piece("zinc",Vector3(-1.,1.78,0),Vector3(3.43,.31,1.91),"d7d4be")
	for s in [-1,1]:
		for j in 8:
			g.box(Vector3(1.51*(j-3.5),.78,s*1.297),Vector3(.095,1.29,.125),"26313f")
		for k in [-1,1]:
			var q=Vector3(k*3.15,-1.23,s*1.32)
			g.piece("tube",q,Vector3(1.24,.35,1.24),"202630",Vector3(PI*.5,0,0))
			g.piece("tube",q+Vector3(0,0,s*.175),Vector3(.68,.056,.68),"acb6b9",Vector3(PI*.5,0,0))
			g.piece("box+",Vector3(k*5.45,-.5,s*.92),Vector3(.09,.22,.46),"fff3bc" if k>0 else "ff4223")
		for j in 6:
			g.box(Vector3((j-2.5)*.51,-.39,s*1.36),Vector3(.28,.92,.035),"1a2934",Vector3(0,0,-.43))
	g.piece("shade",Vector3(0,-1.82,0),Vector3(14,.012,4.7),"000000")

func frame():
	var cam=game.camera
	var x=3.5*sin(elapsed*.21)
	cam.fov=55.
	cam.position=origin+Vector3(x,10.6,43.8)
	cam.look_at(origin+Vector3(x*.25,16.,-12.))
	if game.shake and elapsed-last_hit<.28:
		cam.position+=Vector3(.19*cos(elapsed*62.),.13*sin(elapsed*71.),0)*(1.-(elapsed-last_hit)/.28)

func move_all():
	for a in actors:
		var n=a.node
		var j=a.slot
		var t=elapsed
		var speed=1.+minf(.86,.087*(wave-1))
		if a.air:
			n.burn(t+j)
			if flying:
				var age=t-a.born
				var angle=age*(.91+.08*j)+2.1*j
				var bend=(5. if j==0 and wave==1 else 23.)*sin(angle)
				a.prev=n.position
				n.position=a.base+a.along*(age*a.pace)+a.side*bend+Vector3.UP*(2.9*sin(angle*.79))
				if game.site==4: n.position.y=maxf(n.position.y,game.district.hill_height(n.position.x,n.position.z)+17.)
				var drift=n.position-a.prev
				var along=drift.normalized() if drift.length_squared()>.0001 and absf(drift.dot(a.along))>.001 else a.along
				n.basis=Basis.looking_at(along)*Basis(Vector3.UP,PI*.5)*Basis(Vector3.RIGHT,.46*sin(angle+.47))
			else:
				var sign_x=-1. if j%2 else 1.
				var u=fposmod(t*speed*(23.+j*1.74)+j*9.+77.+floori(j/2.)*79.,227.)-113.5
				n.position=origin+Vector3(sign_x*u,25.+j*4.+6.*sin(t*1.6+j*2.2),-31.-j*9.+8.*cos(t+j))
				n.rotation=Vector3(.56*cos(t*1.2+j),PI if sign_x<0 else 0.,.21*cos(t*1.6+j))
		else:
			var turn=-1. if j%2 else 1.
			var extent=66. if flying else minf(59.,(31.+5.*j)*.48*game.ui.w/game.ui.h-5.)
			var x=turn*extent*sin(t*speed*.35+j*1.22-.18)
			n.position=origin+Vector3(x,2.13+(sin(t*11.+j)*.021),7.-j*4.35)
			n.rotation=Vector3(.0,PI if turn*cos(t*speed*.35+j*1.22-.18)<0 else 0.,.01*cos(t*4.))
		a.blink=maxf(0.,a.blink)
		if a.blink>0.: n.scale=Vector3.ONE*(1.+a.blink*.89)
		else: n.scale=Vector3.ONE

func update(dt):
	if not running: return
	for list in [vfx,fire,remains]:
		for i in range(list.size()-1,-1,-1):
			var item=list[i]
			if not is_instance_valid(item) or item.is_queued_for_deletion(): list.remove_at(i)
			elif list==vfx: item.update_burst(dt)
			else: item.tick(dt)
	for i in range(tracks.size()-1,-1,-1):
		tracks[i].age+=dt
		if tracks[i].age>.23: tracks.remove_at(i)
	if over: return
	elapsed+=dt
	if not flying:
		frame()
		if elapsed>=LENGTH:
			over=true
			engine.stop()
			rush.stop()
			if score>best:
				best=score
				broken_record=true
				game.records[game.site*2+int(game.fighters)]=score
				game.save_options()
			return
	if elapsed-last_hit>3.5: chain=0
	charge=minf(6.,charge+dt*1.73)
	if refill>0.:
		refill-=dt
		if refill<=0.:
			wave+=1
			spawn_wave()
	for a in actors: a.blink-=dt
	move_all()
	for player in [engine,rush]:
		var best_distance=INF
		for a in actors:
			if a.air!=(player==rush): continue
			var dist=a.node.position.distance_squared_to(game.camera.position)
			if dist<best_distance:
				best_distance=dist
				player.position=a.node.position
		if best_distance<40000.:
			if not player.playing: player.play()
			player.pitch_scale=1.04+.29*cos(elapsed*1.22) if player==rush else .79+.14*sin(elapsed)
		else: player.stop()

func can_play(a):
	if game.camera.is_position_behind(a.node.position): return false
	if flying:
		if game.camera.position.distance_squared_to(a.node.position)>250000.: return false
		var start=game.camera.position
		if game.district.sweep(start,a.node.position)!=Vector3.INF: return false
	return true

func tap(p):
	if not running or over or charge<1. or (flying and actors.is_empty()): return
	charge-=1.
	var choice=null
	var closest=INF
	for a in actors:
		if not can_play(a): continue
		var point=game.camera.unproject_position(a.node.position)
		var half_size=game.ui.h*.5/(tan(deg_to_rad(game.camera.fov)*.5)*maxf(1.,game.camera.position.distance_to(a.node.position)))
		var dims=Vector2(6.7,3.1 if a.air else 2.4)*half_size
		var gap=(point-p).abs()/Vector2(maxf(39.,dims.x),maxf(37.,dims.y))
		var dist=gap.length_squared()
		if dist<=1.23 and dist<closest:
			choice=a
			closest=dist
	tracks.append({"point":p,"age":.0,"hit":choice!=null})
	if choice==null:
		chain=0
		misses+=1
		game.sound.click.play()
		return
	if choice.life>1:
		choice.life-=1
		choice.blink=.18
		game.sound.cue("clatter",choice.node.position)
		return
	smash(choice)

func smash(a):
	var p=a.node.position
	var air=a.air
	var tier=game.quality
	var f=Burst.new()
	add_child(f)
	f.start(p,Vector3.UP,mini(1,tier))
	f.scale=Vector3.ONE*(.64 if air else .51)
	keep(vfx,f,4)
	var wreck=Wreck.new()
	add_child(wreck)
	wreck.build(p,air,a.color,a.id)
	keep(remains,wreck,7)
	if not air:
		var flames=preload("res://hearth.gd").new()
		add_child(flames)
		flames.ignite(p+Vector3.DOWN*1.11,Vector3.RIGHT)
		flames.scale=Vector3.ONE*.65
		keep(fire,flames,3)
		buses+=1
	else: jets+=1
	game.sound.arcade_hit(p,air)
	effects+=1
	chain=mini(5,chain+1) if elapsed-last_hit<3.5 else 1
	last_hit=elapsed
	points=(150 if air else 100)*chain
	score+=points
	peak=maxi(chain,peak)
	score_point=Vector2(game.ui.w*.5,game.ui.h*.41) if game.camera.is_position_behind(p) else game.camera.unproject_position(p)
	actors.erase(a)
	a.node.free()
	if actors.is_empty() and (not flying or game.fighters):
		refill=1.29
		score+=250
		notice="ВОЛНА ПРОЙДЕНА   +250"
		switch_time=elapsed

func keep(list,item,cap):
	list.append(item)
	if list.size()>cap:
		var old=list.pop_front()
		if is_instance_valid(old): old.free()

func freeze(value):
	engine.stream_paused=value
	rush.stream_paused=value
