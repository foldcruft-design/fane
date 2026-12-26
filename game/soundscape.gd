extends Node
# All gain changes use a short ramp. Spatial emitters are reused across map switches.
const CHANNELS = ["Ambience","Street","Effects","Controls"]
const LOOPS = ["wind","grove","surf","rain","city","mill","rush","engine"]
var volumes = [75,75,80,70]
var library = {}
var beds = {}
var pool = []
var traffic = []
var click = AudioStreamPlayer.new()
var last = {}
var fire_loop=AudioStreamPlayer3D.new()
var queue=[]
var game
var t := 0.
var surface := -1

func init(g):
	game=g
	for bus in CHANNELS:
		if AudioServer.get_bus_index(bus)<0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,bus)
	if not AudioServer.get_bus_effect_count(0):
		AudioServer.add_bus_effect(0,AudioEffectLimiter.new())
	for key in LOOPS+MOTORS+["blast","steps","door","tap","wood","fall","shatter","clatter","timber","lift","embers"]:
		var stream = load("res://audio/"+key+".ogg")
		assert(stream and stream.get_length()>.1)
		stream.loop = key in LOOPS or key in MOTORS or key=="embers"
		library[key]=stream
		if key in LOOPS and key!="engine":
			var a=AudioStreamPlayer.new()
			a.stream=stream
			a.bus="Ambience" if key!="rush" else "Effects"
			a.volume_db=-74
			add_child(a)
			beds[key]=a
	for channel in [motor,blast]:
		channel.bus="Effects"
		add_child(channel)
	blast.stream=library.blast
	fire_loop.bus="Effects"
	fire_loop.stream=library.embers
	fire_loop.unit_size=28.
	fire_loop.max_distance=126.
	fire_loop.volume_db=-50.
	add_child(fire_loop)
	click.bus="Controls"
	click.stream=library.tap
	click.volume_db=-9
	add_child(click)
	for i in 12:
		var a=AudioStreamPlayer3D.new()
		a.max_distance=105 if i<4 else 140
		a.unit_size=9.
		add_child(a)
		if i<4:
			a.stream=library.engine
			a.volume_db=-70
			a.bus="Street"
			traffic.append(a)
		else: pool.append(a)
	set_mix()

func set_mix():
	for i in CHANNELS.size():
		var bus=AudioServer.get_bus_index(CHANNELS[i])
		AudioServer.set_bus_volume_db(bus,linear_to_db(maxf(.0001,float(volumes[i])*.01)))
		AudioServer.set_bus_mute(bus,volumes[i]==0)

func cue(key:String,p:Vector3):
	if t-last.get(key,-10.)<(.24 if key!="steps" else 2.6): return
	last[key]=t
	for a in pool:
		if a.playing: continue
		a.position=p
		a.unit_size=24. if key in ["shatter","clatter","timber","lift"] else 9.
		a.bus="Street" if key in ["door","steps"] else "Effects"
		a.stream=library[key]
		a.volume_db=-9 if a.bus=="Street" else -3
		a.pitch_scale=randf_range(.93,1.06)
		a.play()
		break

func clear_street():
	queue.clear()
	fire_loop.stop()
	for a in traffic+pool: a.stop()
	last.clear()

func update(dt:float,paused:bool):
	t+=dt
	power(dt,paused)
	for a in pool: a.stream_paused=paused
	fire_loop.stream_paused=paused
	if not paused: crackle(dt)
	var site=game.site
	var flying=game.phase==game.Phase.FLIGHT or game.replay or (game.director.running and game.director.fired)
	var wet=game.lighting.wet
	var wanted={"wind":.22 if site==4 else .11,"grove":.23 if site in [2,4] else .055,
		"surf":.39 if site==5 else 0.,"mill":.27 if site in [0,3] else .0,
		"city":.23 if site in [1,5] else .0,"rain":wet*.45,"rush":(.48 if game.fast else .3) if flying else .0}
	for k in wanted: wanted[k]*=1.-.74*smoothstep(.0,.75,duck)
	wanted.grove*=1.-game.lighting.lamps
	for key in beds:
		var a=beds[key]
		var level=lerpf(db_to_linear(a.volume_db),wanted[key]*(.25 if paused else 1.),1.-exp(-dt*4.))
		if level<.001:
			a.stop()
			a.volume_db=-74
		else:
			a.volume_db=linear_to_db(level)
			if not a.playing: a.play()
	beds.rush.pitch_scale=lerpf(beds.rush.pitch_scale,1.19 if game.fast else .91,1.-exp(-dt*3.))
	var near=[]
	if game.town and game.town.visible and not paused:
		for car in game.town.cars:
			if game.camera.position.distance_squared_to(car.node.position)<9409: near.append(car)
		near.sort_custom(func(a,b):return a.node.position.distance_squared_to(game.camera.position)<b.node.position.distance_squared_to(game.camera.position))
	for i in traffic.size():
		var a=traffic[i]
		var gain=0.
		if i<near.size():
			var car=near[i]
			gain=.17+car.speed*.013
			a.position=car.node.position
			a.pitch_scale=lerpf(a.pitch_scale,.66+car.speed*.046,1.-exp(-dt*6.))
			if not a.playing: a.play(.8*i)
		a.volume_db=linear_to_db(maxf(.0001,lerpf(db_to_linear(a.volume_db),gain,1.-exp(-dt*6.))))
		if a.volume_db< -58 and gain==0: a.stop()

func quiet():
	reset_engine()
	clear_street()
	click.stop()
	for a in beds.values(): a.stop()

const MOTORS=["pulse","whine","howl","prop"]
var motor=AudioStreamPlayer.new()
var blast=AudioStreamPlayer.new()
var engine_level=.0
var duck=.0
var detonations=0

func enter_flight():
	reset_engine()
	motor.stream=library[MOTORS[game.model]]
	motor.pitch_scale=.72
	motor.volume_db=-28.
	motor.play()
	cue("lift",game.START if game.director.active else game.takeoff())

func reset_engine():
	queue.clear()
	motor.stop()
	blast.stop()
	duck=.0
	engine_level=.0

func detonate(where:Vector3):
	# A dedicated centered transient keeps the boom clear on phones even from a wide shot.
	motor.stop()
	engine_level=.0
	detonations+=1
	duck=1.25
	blast.pitch_scale=[.87,1.04,.94,1.12][game.model]
	blast.volume_db=-.9
	blast.play()
	cue("fall",where)
	if game.district.last_event in ["Пролом","Обрушение"]:
		var id=game.district.skin
		var effect="timber" if id=="bark" else ("clatter" if id=="zinc" else "shatter")
		queue.append([{"timber":.61,"clatter":.31,"shatter":.15}[effect],effect,where])

func crackle(dt):
	for i in range(queue.size()-1,-1,-1):
		queue[i][0]-=dt
		if queue[i][0]<=0.:
			cue(queue[i][1],queue[i][2])
			queue.remove_at(i)
	var near=null
	var limit=126.*126.
	if game.arcade.running or (game.town and game.town.visible and game.district):
		var sources=game.arcade.fire if game.phase==game.Phase.ARCADE else game.district.fires
		if game.phase==game.Phase.FLIGHT and game.arcade.running: sources=sources+game.arcade.fire
		for fire in sources:
			if not is_instance_valid(fire): continue
			var d=fire.global_position.distance_squared_to(game.camera.position)
			if d<limit:
				limit=d
				near=fire
	if near:
		fire_loop.position=near.global_position
		if not fire_loop.playing: fire_loop.play()
	var volume=.63*(1.-smoothstep(33.,47.,near.age)) if near else .0
	fire_loop.volume_db=linear_to_db(maxf(.0001,lerpf(db_to_linear(fire_loop.volume_db),volume,1.-exp(-dt*5.))))
	if not near and fire_loop.volume_db< -52: fire_loop.stop()

func power(dt,paused):
	duck=maxf(.0,duck-dt)
	motor.stream_paused=paused
	blast.stream_paused=paused
	if paused: return
	if not motor.playing: return
	var ratio=clampf(game.speed/game.plane.PACE[game.model],0.,1.72)
	var rate=.69+ratio*.34
	var strength=.51+ratio*.22
	if game.director.active:
		var separation=game.camera.position.distance_to(game.plane.position)
		strength*=clampf(24./maxf(24.,separation),.22,1.)
		if game.director.progress>.86: rate*=.81
	if game.slow: rate*=.76
	motor.pitch_scale=lerpf(motor.pitch_scale,rate,1.-exp(-dt*9.))
	engine_level=lerpf(engine_level,strength,1.-exp(-dt*12.))
	motor.volume_db=linear_to_db(maxf(.001,engine_level))

func arcade_hit(p,air):
	blast.pitch_scale=1.23 if air else .92
	blast.volume_db=-4.
	blast.play()
	duck=.81
	cue("clatter" if air else "shatter",p)
