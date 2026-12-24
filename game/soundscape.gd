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
	for key in LOOPS+["steps","door","tap","wood","fall"]:
		var stream = load("res://audio/"+key+".ogg")
		assert(stream and stream.get_length()>.1)
		stream.loop = key in LOOPS
		library[key]=stream
		if stream.loop and key!="engine":
			var a=AudioStreamPlayer.new()
			a.stream=stream
			a.bus="Ambience" if key!="rush" else "Effects"
			a.volume_db=-74
			add_child(a)
			beds[key]=a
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
		a.bus="Street" if key in ["door","steps"] else "Effects"
		a.stream=library[key]
		a.volume_db=-9 if a.bus=="Street" else -3
		a.pitch_scale=randf_range(.93,1.06)
		a.play()
		break

func clear_street():
	for a in traffic+pool: a.stop()
	last.clear()

func update(dt:float,paused:bool):
	t+=dt
	var site=game.site
	var flying=game.phase==game.Phase.FLIGHT or game.replay
	var wet=game.lighting.wet
	var wanted={"wind":.22 if site==4 else .11,"grove":.23 if site in [2,4] else .055,
		"surf":.39 if site==5 else 0.,"mill":.27 if site in [0,3] else .0,
		"city":.23 if site in [1,5] else .0,"rain":wet*.45,"rush":(.48 if game.fast else .3) if flying else .0}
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
	clear_street()
	click.stop()
	for a in beds.values(): a.stop()
