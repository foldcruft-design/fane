extends RefCounted
## Arcade cutscene. Two authored tracks per level, no live target selection.
const MARKERS = [
	[Vector3(0,12,-35.55),Vector3(-78,10,-36.55)],
	[Vector3(0,23,-137.54),Vector3(48.88,11,-36.7734)],
	[Vector3(0,9,-78.05),Vector3(68,9,-162.05)],
	[Vector3(0,12,-207.55),Vector3(51,11,-53.55)],
	[Vector3(0,10,-204.05),Vector3(-55,9,-225.05)],
	[Vector3(0,12,-262.55),Vector3(48,13,-119.05)]
]
const SETS = [
	["Ангар 01","Цех 04"],["Башня","Северный корпус"],["Красный амбар","Дальний амбар"],
	["Сборочный цех","Корпус 04"],["Склад в долине","Горный склад"],["Док 04","Портовый склад"]
]
const SHOTS = ["Авто","Следом","С борта","Сверху","У объекта"]
const CUTS = ["Облёт","Сбоку","Сверху","Общий план"]
const COUNT = 2.45
var game
var target=0
var shot=0
var after=0
var active=false
var overview=false
var running=false
var progress=0.
var marker:Vector3
var path:Curve3D
var cabin
var repeats=false
var fired=false
var kinetic_time=0.
var actual=0
var timed=.0

func create(g):
	game=g
	cabin=preload("res://geometry.gd").new()
	game.camera.add_child(cabin)
	# Recessed brow, padded window frame, headliner and glass rails.
	for s in [-1,1]:
		var bottom=Vector3(s*1.04,-.53,-1.69)
		var top=Vector3(s*1.4,.85,-1.52)
		cabin.beam(bottom,top,.114,"192431")
		cabin.beam(bottom+Vector3(s*.089,0,0),top+Vector3(s*.089,0,0),.044,"5b6971")
		for i in 5:
			var p=bottom.lerp(top,.22+.105*i)
			cabin.piece("box+",p+Vector3(0,0,.069),Vector3(.059,.013,.024),"eeb45a" if i<2 else "91acb3",Vector3(0,0,-s*.245))
		cabin.box(Vector3(s*1.42,-.45,-1.71),Vector3(.94,.26,.4),"314354",Vector3(-.2,.1*s,.18*s))
		cabin.box(Vector3(s*.83,-.44,-1.59),Vector3(.3,.18,.28),"141e28",Vector3(-.19,0,0))
		for j in 4:
			cabin.piece("box+",Vector3(s*.83+(j-1.5)*.056,-.389,-1.438),Vector3(.041,.015,.007),"85f3cb" if j<3 else "ffb342")
	cabin.box(Vector3(0,.82,-1.59),Vector3(4.5,.24,.35),"19212b")
	cabin.box(Vector3(0,-.565,-1.5),Vector3(4,.3,.66),"182330")
	cabin.box(Vector3(0,-.393,-1.53),Vector3(1.46,.079,.26),"283847")
	cabin.piece("box+",Vector3(0,-.372,-1.387),Vector3(1.36,.009,.025),"94d5e0")
	cabin.bake(false)
	cabin.hide()

func leave():
	game.camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	active=false
	running=false
	fired=false
	cabin.hide()

func prepare():
	active=true
	running=false
	progress=0.
	shot=0
	after=0
	actual=0
	overview=false
	repeats=false
	game.town.show()
	game.phase=game.Phase.CAB
	game.elapsed=0.
	game.plane.visible=true
	focus()
	game.ui.queue_redraw()

func focus():
	marker=MARKERS[game.site][target]
	game.plane.transform=Transform3D(Basis.IDENTITY,game.START)
	cabin.visible=not overview
	game.camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	if overview:
		# Frame the two authored sets across the screen. Keep the bottom clear for the dashboard.
		var a=map_pin(0)
		var b=map_pin(1)
		var right=(b-a).normalized()
		var up=Vector3.UP.cross(right)
		var height=maxf(148.,a.distance_to(b)*1.32)
		var middle=(a+b)*.5-up*height*.07
		game.camera.set_orthogonal(height,.115,1650.)
		game.camera.position=middle+Vector3.UP*310.
		game.camera.look_at(middle,up)
		game.plane.hide()
	else:
		game.plane.show()
		_inside(0.)
	game.plane.animate(game.clock,false,false)

func map_pin(index):
	var p=MARKERS[game.site][index]
	p.y=0.
	p.z-=[[27.,27.],[15.,21.],[11.,11.],[27.,27.],[11.,11.],[27.,21.]][game.site][index]
	return p

func _inside(t):
	var c=game.camera
	c.position=game.START+Vector3(-5.3,2.52,7.2)
	c.look_at(game.START+Vector3(-.64,.77,-.7-t*20))
	c.fov=57.

func start(again=false):
	game.reset_view()
	game.camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	game.ui.release_all()
	game.district.restore()
	game.plane.visible=true
	game.plane.transform=Transform3D(Basis.IDENTITY,game.START)
	if game.burst: game.burst.free()
	game.phase=game.Phase.CINEMA
	running=true
	overview=false
	repeats=again
	cabin.visible=not again
	game.distance=0.
	game.elapsed=0.
	game.speed=0.
	timed=COUNT if again else .0
	fired=false
	progress=0.
	kinetic_time=0.
	actual=0
	after=0
	game.roll=0.
	game.yaw=0.
	game.wake.clear()
	game.sound.reset_engine()
	path=Curve3D.new()
	path.bake_interval=.75
	var arc=17. if game.site==4 else [41.,77.,38.,55.,17.,52.][game.site]
	var bend=[-9.,2.,-3.,-4.,-7.,5.][game.site]
	var dz=game.START.z-marker.z
	var front=game.START+Vector3(bend,arc,-dz*.36)
	var back=marker+Vector3(.0,arc*.42,dz*.32)
	path.add_point(game.START,Vector3.ZERO,front-game.START)
	path.add_point(marker,back-marker,Vector3.ZERO)
	tick(0.)
	game.ui.queue_redraw()

func tick(dt):
	var c=game.camera
	var p=game.plane
	timed+=dt
	if timed<COUNT:
		_inside(0.)
		p.animate(game.clock,false,false)
		return
	if not fired:
		fired=true
		game.sound.enter_flight()
	var length=path.get_baked_length()
	var pace=game.plane.CINEMA_PACE[game.model]
	var tempo=.32 if progress>.86 else 1.
	if game.slow: tempo*=.41
	kinetic_time+=dt*tempo
	game.speed=pace*lerpf(.18,1.,smoothstep(.0,1.08,kinetic_time))
	game.distance=minf(length,game.distance+game.speed*dt*tempo)
	progress=game.distance/length
	var pos=path.sample_baked(game.distance,true)
	var before=path.sample_baked(maxf(0,game.distance-1.8),true)
	var ahead=path.sample_baked(minf(length,game.distance+1.8),true)
	var forward=(ahead-before).normalized()
	p.position=pos
	p.basis=Basis.looking_at(forward)
	p.rotate_object_local(Vector3.FORWARD,.13*sin(progress*TAU))
	p.animate(game.clock,true,false)
	game.wake.tick(p,dt*tempo,false)
	actual=shot
	if shot==0:
		if kinetic_time<.56 and not repeats: actual=0
		elif progress<.34: actual=1
		elif progress<.59: actual=2
		elif progress<.77: actual=3
		else: actual=4
	cabin.visible=actual==0
	p.visible=true
	match actual:
		0: _inside(smoothstep(0.,.61,kinetic_time))
		1:
			c.position=pos-forward*10.4+Vector3(1.9,3.8,0)
			c.look_at(pos+forward*4.8)
			c.fov=65
		2:
			c.position=pos+p.basis.x*10.8+Vector3.UP*3.1-forward*3.7
			c.look_at(pos+forward*1.8)
			c.fov=43
		3:
			c.position=pos+Vector3(-5.,37.,11.)
			c.look_at(pos+forward*6.)
			c.fov=64
		4:
			c.position=marker+Vector3(13.5,5.4,22.5)
			c.look_at(marker+Vector3.UP*.1)
			c.fov=60.
	if progress>=1.:
		running=false
		cabin.hide()
		game.crash(marker)
		game.ui.queue_redraw()

func impact_view():
	var c=game.camera
	var a=game.elapsed
	var off=Vector3(13.5,5.4,22.5)
	match after:
		0: off=off.rotated(Vector3.UP,-.99*smoothstep(.15,5.6,a))+Vector3.UP*4.*smoothstep(.5,4.,a)
		1: off=Vector3(-20.,.8,13.)
		2: off=Vector3(0.,43.,14.)
		3: off=Vector3(11.,16.,43.)
	if game.inspected:
		off=off.rotated(Vector3.RIGHT,-game.inspect.y).rotated(Vector3.UP,game.inspect.x)
	off.y=maxf(2.-marker.y,off.y)
	c.position=marker+off
	if game.shake: c.position+=Vector3(.24*cos(a*43),.2*sin(a*37),0)*maxf(0,1.-a*1.95)
	var sink=3.55*smoothstep(.29,2.2,a) if game.district.skin=="bark" else .0
	c.look_at(marker-Vector3.UP*(.7+sink))
	c.fov=60./game.lens
