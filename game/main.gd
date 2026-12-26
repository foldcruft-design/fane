extends Node3D
const Craft = preload("res://craft.gd")
const District = preload("res://places.gd")
const Burst = preload("res://burst.gd")
const Console = preload("res://console.gd")
enum Phase { DECK, FLIGHT, IMPACT, PAUSED, SETUP, ATLAS, TOUR, LAB, CAB, CINEMA, ARCADE }
const Frontier=preload("res://frontier.gd")
var arcade=preload("res://arcade.gd").new()
var fighters=false
var records=[0,0,0,0,0,0,0,0,0,0,0,0]
var sector=0
var visits=[0,0,0,0,0,0]
var discovered=-1
var badge_time=.0
var director=preload("res://director.gd").new()
const START = Vector3(0,12,215)
var phase := Phase.DECK
var sound=preload("res://soundscape.gd").new()
var town
var detail
var lab
var quality=2
var resume=Phase.DECK
var stats=false
var frame_stats=""
var measured=.0
var frames=0
var tourist=Vector3.ZERO
var gaze=Vector2.ZERO
var vision=Vector2.ZERO
var horizon=0
var fade=.0
var auto_day=false
var last_lamps=-1.
var last_atlas=-1
var sky_frame=.0
var lighting = preload("res://showroom.gd").new()
var camera = Camera3D.new()
var plane: Craft
var silhouette := PackedVector3Array()
var district: District
var burst: Burst
var ui: Console
var wake = preload("res://wake.gd").new()
var shadow: MeshInstance3D
var clock := 0.0
var elapsed := 0.0
var yaw := 0.0
var pitch := 0.0
var roll := 0.0
var speed := 0.0
var distance := 0.0
var model := 0
var site := 1
var view := 0
var aim := Vector2.ZERO
var fast := false
var slow := false
var impact := Vector3.ZERO
var last_break := 0
var sensitivity := 1
var invert := false
var high := true
var orbit := 0.0
var elevation := .0
var look_offset := Vector2.ZERO
var look_goal := Vector2.ZERO
var input_axis := Vector2.ZERO
var turn_rate := .0
var inspect := Vector2.ZERO
var inspected := false
var cruise_roll := .0
var bank_velocity=.0
var chase_offset=Vector3.ZERO
var left_hand := false
var shake := true
var assist := true
var deck_platform = preload("res://geometry.gd").new()
var testing := false
var course := []
var replay := false
var fresh_scene=false
var rewind_damage=false
var rate=1.
var lens=1.
var clean_view=false

func reset_view():
	rate=1.
	lens=1.
	clean_view=false

func start_review():
	reset_view()
	if burst: burst.free()
	rewind_damage=fresh_scene
	if rewind_damage: district.restore()
	sound.clear_street()
	sound.enter_flight()
	replay=true
	playback=0
	plane.transform=course.front()
	follow(0,true)

var playback := 0.0
var record_step := 0.0

func _ready():
	testing = "--smoke" in OS.get_cmdline_user_args() or "--snapshot" in OS.get_cmdline_user_args()
	get_tree().quit_on_go_back = false
	add_child(lighting)
	lighting.build()
	add_child(camera)
	director.create(self)
	add_child(sound)
	sound.init(self)
	add_child(arcade)
	arcade.init(self)
	add_child(wake)
	add_child(deck_platform)
	_make_display()
	camera.near = .115
	camera.far = 4440
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	shadow = MeshInstance3D.new()
	shadow.mesh = PlaneMesh.new()
	shadow.mesh.size = Vector2(3.2,5.3)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shadow_mat = StandardMaterial3D.new()
	shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow_mat.albedo_color = Color(.02,.08,.14,.29)
	shadow.mesh.material = shadow_mat
	add_child(shadow)
	var display = CanvasLayer.new()
	add_child(display)
	ui = Console.new()
	ui.game = self
	display.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not testing:
		_load_options()
	else: site=0
	apply_quality()
	load_site(site)
	select(model)
	deck()
	if not testing: atlas()
	if testing:
		await get_tree().process_frame
		await preload("res://flight_test.gd").new().run(self,"--snapshot" in OS.get_cmdline_user_args())

func _make_display():
	deck_platform.position = START+Vector3.DOWN*1.07
	deck_platform.piece("tube",Vector3.DOWN*.43,Vector3(10.2,.82,10.2),"191f23")
	deck_platform.piece("tube",Vector3.ZERO,Vector3(9.86,.11,9.86),"333b41")
	deck_platform.piece("tube",Vector3.UP*.067,Vector3(8.83,.07,8.83),"252d35")
	for i in 96:
		var r = TAU*i/96
		var point = Vector3(sin(r)*4.67,.077,cos(r)*4.67)
		deck_platform.piece("box+" if i%12==0 else "box",point,Vector3(.094,.036,.34 if i%4==0 else .19),"ffe0a2" if i%12==0 else "849293",Vector3(0,r,0))
	for s in [-1,1]:
		deck_platform.box(Vector3(.0,.32,s*1.55),Vector3(1.37,.43,.48),"171e23")
		deck_platform.box(Vector3(.0,.594,s*1.55),Vector3(.61,.13,.43),"667178")
	deck_platform.bake()
	for child in deck_platform.get_children(): child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _load_options(path="user://hangar.cfg"):
	var config = ConfigFile.new()
	if config.load(path) != OK: return
	var found=config.get_value("game","visits",[])
	if found is Array and found.size()==6:
		for i in 6:
			if found[i] is int: visits[i]=found[i]&511
	fighters=config.get_value("game","fighters",false)
	var saved=config.get_value("game","records",[])
	if saved is Array and saved.size()==records.size():
		for i in saved.size():
			if saved[i] is int: records[i]=maxi(0,saved[i])
	model = clampi(config.get_value("game","craft",0),0,3)
	site = clampi(config.get_value("game","site",1),0,5)
	quality=clampi(config.get_value("game","detail",2),0,3)
	stats=config.get_value("game","stats",false)
	lighting.mode=clampi(config.get_value("game","weather",0),0,2)
	lighting.cycle=config.get_value("game","cycle",false)
	sound.volumes=config.get_value("game","volume",sound.volumes)
	sound.set_mix()
	sensitivity = clampi(config.get_value("game","sense",1),0,2)
	view = clampi(config.get_value("game","view",0),0,2)
	high = config.get_value("game","high",true)
	invert = config.get_value("game","invert",false)
	left_hand = config.get_value("game","left",false)
	shake = config.get_value("game","shake",true)
	assist = config.get_value("game","assist",true)
	lighting.arrange(clampi(config.get_value("game","light",0),0,3),true)

func save_options(path="user://hangar.cfg"):
	if testing and path=="user://hangar.cfg": return
	var config = ConfigFile.new()
	for item in [["visits",visits],["fighters",fighters],["records",records],["volume",sound.volumes],["stats",stats],["detail",quality],["weather",lighting.mode],["cycle",lighting.cycle],["assist",assist],["left",left_hand],["shake",shake],["craft",model],["site",site],["sense",sensitivity],["view",view],["high",high],["invert",invert],["light",lighting.style]]:
		config.set_value("game",item[0],item[1])
	config.save(path)

func apply_quality():
	high=quality>=2
	lighting.detail=quality
	lighting.sun.shadow_enabled=quality>0
	get_viewport().msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_DISABLED,Viewport.MSAA_DISABLED,Viewport.MSAA_2X][quality]
	get_viewport().scaling_3d_scale=[.63,.76,.87,1.][quality]
	if detail: detail.detail=quality
	if town: town.quality=quality
	if district:
		district.detail_level=quality
		district.set_ranges(quality)
		if district.landscape: district.landscape.set_ranges(quality)
	lighting.sun.directional_shadow_max_distance=[50,94,168,230][quality]

func load_site(id: int):
	arcade.clear()
	sector=0
	ui.choosing=false
	sound.clear_street()
	for node in [town,detail,district]:
		if is_instance_valid(node): node.free()
	site = id
	district = District.new()
	add_child(district)
	district.build(site)
	detail=preload("res://scenery.gd").new()
	add_child(detail)
	detail.build(self)
	town=preload("res://town.gd").new()
	add_child(town)
	town.build(self)
	town.visible=phase in [Phase.ATLAS,Phase.TOUR,Phase.FLIGHT,Phase.IMPACT,Phase.CAB,Phase.CINEMA]
	last_lamps=-1.
	district.set_lamps(lighting.lamps)
	apply_quality()
	fade=.27

func set_light(id: int):
	lighting.arrange(id,testing)
	district.set_lamps(lighting.lamps)

func cockpit():
	_clear_mode()
	director.prepare()

func arena():
	_clear_mode()
	phase=Phase.ARCADE
	elapsed=0.
	arcade.start()
	ui.queue_redraw()

func takeoff():
	var p=START if sector==0 else Frontier.anchor(sector)+Vector3(0,18,438)
	if fighters:
		p.y=170. if site!=4 else 232.
		if sector==0: p.z=610.
	return p

func found_count():
	var n=0
	for i in 9:
		if visits[site] & (1<<i): n+=1
	return n

func explore_district(p,dt):
	badge_time=maxf(.0,badge_time-dt)
	var id=Frontier.sector(p)
	var bit=1<<id
	if visits[site]&bit: return
	var offset=p-Frontier.anchor(id)
	if Vector2(offset.x,offset.z).length_squared()>139.*139.: return
	visits[site]|=bit
	discovered=id
	badge_time=2.3
	sound.click.play()
	save_options()

func zone(id):
	sector=clampi(id,0,8)
	ui.choosing=false
	if phase==Phase.DECK: _deck_pose()
	elif phase==Phase.ATLAS: _panorama()
	elif phase==Phase.TOUR: tour()
	ui.queue_redraw()

func _clear_mode():
	ui.choosing=false
	badge_time=.0
	arcade.clear()
	reset_view()
	director.leave()
	sound.reset_engine()
	wake.clear()
	ui.release_all()
	plane.hide()
	shadow.hide()
	deck_platform.hide()
	replay=false
	if burst: burst.free()
	if lab:
		lab.free()
		lab=null
	sound.clear_street()
	town.hide()
	apply_quality()
	fade=.22

func atlas():
	_clear_mode()
	phase=Phase.ATLAS
	town.show()
	elapsed=0.
	_panorama()
	ui.queue_redraw()

func _panorama():
	if sector!=0:
		var centre=Frontier.anchor(sector)
		camera.position=centre+Vector3(94+sin(elapsed*.14)*12.,82.,212.)
		camera.look_at(centre+Vector3(-42,14,-38))
		camera.fov=55.
		return
	var corners=[Vector3(-37,33,258),Vector3(-6,43,219),Vector3(-12,26,256),Vector3(-98,36,202),Vector3(7,56,211),Vector3(199,46,235)]
	var targets=[Vector3(57,6,59),Vector3(64,26,-51),Vector3(27,8,120),Vector3(-105,18,18),Vector3(98,41,30),Vector3(115,13,13)]
	camera.position=corners[site]+Vector3(sin(elapsed*.12)*4.,cos(elapsed*.1),0.)
	camera.look_at(targets[site])
	camera.fov=55.

func tour():
	elapsed=0.
	_clear_mode()
	phase=Phase.TOUR
	town.show()
	tourist=town.junction+Vector3(-town.walk_width+1.,2.74,22)
	gaze=Vector2(-.34,-.075)
	vision=gaze
	horizon=0
	if sector!=0:
		tourist=Frontier.anchor(sector)+Vector3(29,94,226)
		horizon=2
		gaze=Vector2(.1,-.44)
		vision=gaze
	_explore(0.)
	ui.queue_redraw()

func _explore(dt):
	vision=vision.lerp(gaze,1.-exp(-dt*13.))
	var keys=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
	var axis=(keys+aim).limit_length()
	var move=Vector3(axis.x,0,axis.y).rotated(Vector3.UP,vision.x)
	var dest=tourist+move*dt*[7.,32.,112.][horizon]
	dest.x=clampf(dest.x,-2009,2009)
	dest.z=clampf(dest.z,-2009,2009)
	var surface=district.hill_height(dest.x,dest.z) if site==4 else .0
	dest.y=lerpf(tourist.y,surface+[2.74,20.,94.][horizon],1.-exp(-dt*4.))
	if district.sweep(tourist,dest)==Vector3.INF:
		tourist=dest
	else:
		var flat=Vector3(dest.x,tourist.y,dest.z)
		if district.sweep(tourist,flat)==Vector3.INF: tourist=flat
		if dest.y>tourist.y: tourist.y=dest.y
	explore_district(tourist,dt)
	camera.position=tourist
	camera.rotation=Vector3(vision.y,vision.x,0.)
	camera.fov=67.

func workshop():
	_clear_mode()
	phase=Phase.LAB
	lab=preload("res://workshop.gd").new()
	add_child(lab)
	lab.build(self)
	ui.queue_redraw()

func pause_menu():
	resume=phase
	phase=Phase.PAUSED if resume in [Phase.TOUR,Phase.FLIGHT,Phase.LAB,Phase.CINEMA,Phase.CAB,Phase.ARCADE] else Phase.SETUP
	if lab: lab.process_mode=Node.PROCESS_MODE_DISABLED
	ui.release_all()
	ui.queue_redraw()

func select(id: int):
	if plane: plane.free()
	model = id
	plane = Craft.new()
	add_child(plane)
	plane.build(id)
	silhouette = plane.display_points()
	_deck_pose()

func _deck_pose():
	deck_platform.position=takeoff()+Vector3.DOWN*1.07
	plane.position = takeoff()
	plane.rotation = Vector3(0,orbit,0)
	plane.animate(clock,false,false)
	camera.fov = 40
	var a = (.41 if model==3 else .22)+elevation
	var d = (9.6 if model==3 else 9.0)+maxf(0,elevation)*2.1
	var b = .42 if model==3 else -1.12
	var radial = Vector3(sin(b)*cos(a),sin(a),cos(b)*cos(a))
	camera.position = takeoff()+radial*d
	camera.look_at(takeoff()+Vector3(-cos(b),-.54,sin(b))*1.32)
	# Keep the entire airframe inside the window even during manual rotation.
	var to_view = camera.transform.affine_inverse()*plane.transform
	var more = 0.0
	var half_height = tan(deg_to_rad(camera.fov)*.5)
	var size = get_viewport().get_visible_rect().size
	var aspect = maxf(1.3,size.x/maxf(1,size.y))
	for sample in silhouette:
		var v = to_view*sample
		var vertical = maxf(v.y/.69,-v.y/.48)
		var horizontal = maxf(v.x/.88,-v.x/.39)/aspect
		more = maxf(more,v.z+maxf(horizontal,vertical)/half_height)
	camera.position += camera.basis.z*more
	shadow.visible = false

func deck():
	_clear_mode()
	phase = Phase.DECK
	if burst: burst.free()
	deck_platform.show()
	lighting.sun.directional_shadow_max_distance = 42.
	elevation = 0
	elapsed = 0
	replay = false
	ui.release_all()
	plane.visible = true
	orbit = 0
	_deck_pose()
	ui.queue_redraw()

func launch():
	reset_view()
	fresh_scene=district.broken==0 and district.craters.is_empty()
	rewind_damage=false
	town.show()
	director.leave()
	sound.enter_flight()
	wake.clear()
	phase = Phase.FLIGHT
	turn_rate=0.
	cruise_roll=0.
	bank_velocity=0.
	chase_offset=Vector3.ZERO
	input_axis = Vector2.ZERO
	look_offset = Vector2.ZERO
	deck_platform.hide()
	apply_quality()
	ui.release_all()
	if burst: burst.free()
	camera.fov = 64
	yaw = 0
	roll = 0
	pitch = 0
	distance = 0
	elapsed = 0
	speed = plane.PACE[model]*(.84 if fighters else .46)
	replay = false
	course = [Transform3D(Basis.IDENTITY,takeoff())]
	record_step = 0
	plane.transform = course[0]
	plane.visible = true
	follow(0,true)
	if fighters or sector!=0: arcade.start(true)
	ui.queue_redraw()

func follow(dt: float, snap = false):
	look_offset = look_offset.lerp(look_goal,1-exp(-dt*9))
	if replay: look_offset = Vector2.ZERO
	var forward = -plane.basis.z
	var up = plane.basis.y
	plane.visible = view!=1 or replay
	var dist = 16.8 if view==2 or replay else 9.0
	if view==1 and not replay:
		camera.position = plane.position+forward*.9
		camera.look_at(camera.position+forward.rotated(plane.basis.x,-look_offset.y).rotated(Vector3.UP,look_offset.x),up)
	else:
		var y = 4.8 if view==2 or replay else 2.85
		var offset = -forward*dist+Vector3.UP*y
		offset = offset.rotated(plane.basis.x,look_offset.y).rotated(Vector3.UP,look_offset.x)
		# Filter the relative arm, not the world position, so boost never doubles its length.
		if snap or chase_offset.is_zero_approx(): chase_offset=offset
		else: chase_offset=chase_offset.lerp(offset,1.-exp(-dt*11.))
		camera.position=plane.position+chase_offset
		var minimum=1.45+(district.hill_height(camera.position.x,camera.position.z) if site==4 else .0)
		camera.position.y=maxf(minimum,camera.position.y)
		var obstruct = district.sweep(plane.position,camera.position)
		if obstruct!=Vector3.INF: camera.position = obstruct.lerp(plane.position,.18)
		var focus = plane.position+forward*7.0*clampf(1.-look_offset.length()*1.8,0,1)
		if camera.position.distance_squared_to(focus)>.001:
			camera.look_at(focus,Vector3.UP.lerp(up,.24))
	var rush=clampf(speed/plane.PACE[model],.0,1.72)
	camera.fov=lerpf(camera.fov,56.+rush*10.+(4. if fast else .0),1.-exp(-dt*5.2))
	shadow.visible = not high and plane.position.y<42
	shadow.position = Vector3(plane.position.x,.35,plane.position.z)
	shadow.rotation.y = yaw

func fly(dt: float, axis: Vector2):
	var length01 = clampf((axis.length()-.048)/.952,0,1)
	var desired = axis.normalized()*lerpf(length01*length01,length01,.43)
	var stopping = desired.length_squared()<input_axis.length_squared() or desired.dot(input_axis)<0
	input_axis = input_axis.lerp(desired,1-exp(-dt*(24. if stopping else 14.)))
	axis = input_axis
	var sensitivity_factor: float = [.67,1.0,1.42][sensitivity]
	var turn = -axis.x*plane.TURN[model]*sensitivity_factor*(.93+clampf(speed/plane.PACE[model],.0,1.)*.22)
	turn*=lerpf(1.,1.43,smoothstep(plane.PACE[model],plane.BOOST[model],speed))
	turn_rate = lerpf(turn_rate,turn,1.-exp(-dt*(24. if stopping else 14.)))
	yaw += turn_rate*dt
	var target_pitch = clampf(axis.y*(1 if invert else -1)*sensitivity_factor,-1.1,1.1)
	if assist:
		pitch = lerpf(pitch,target_pitch,1-exp(-dt*6.7))
	else:
		pitch = clampf(pitch+target_pitch*dt*1.23,-1.13,1.13)
	var bank_limit=[.69,.88,.57,.97][model]
	bank_velocity+=dt*((-axis.x*bank_limit-cruise_roll)*104.-bank_velocity*16.8)
	cruise_roll+=bank_velocity*dt
	roll = cruise_roll+.045*sin(clock*2.7)*absf(axis.x)
	var cruise=plane.PACE[model]*(1.-.08*absf(cruise_roll)-.06*sin(pitch))
	var goal=plane.BOOST[model] if fast else cruise
	var rate=plane.BOOST[model]*(2.2 if fast else (2.9 if speed>cruise else .65))
	speed=move_toward(speed,goal,rate*dt)
	plane.rotation = Vector3(pitch,yaw,roll)
	var old = plane.position
	var next = old-plane.basis.z*speed*dt
	var point = district.sweep(old,next)
	if point==Vector3.INF and next.y<.64:
		point=old.lerp(next,clampf((old.y-.64)/maxf(.0001,old.y-next.y),0.,1.))
	plane.position = next if point==Vector3.INF else point
	distance += old.distance_to(plane.position)
	record_step += dt
	if record_step>=.05 or point!=Vector3.INF:
		course.append(plane.transform)
		if course.size()>2240: course.pop_front()
		record_step = 0
	if point!=Vector3.INF:
		follow(dt)
		crash(point)
	elif next.y>380. or (not fighters and maxf(absf(next.x),absf(next.z))>Frontier.LIMIT):
		deck()

func crash(point: Vector3):
	arcade.clear()
	reset_view()
	wake.clear()
	phase = Phase.IMPACT
	town.show()
	elapsed = 0
	impact = point
	plane.hide()
	shadow.hide()
	ui.release_all()
	var before = district.broken
	district.fracture(point)
	inspect=Vector2.ZERO
	inspected=false
	last_break = district.broken - before
	burst = Burst.new()
	add_child(burst)
	burst.start(point,district.face,quality)
	sound.detonate(point)
	_impact_camera()

func _impact_camera():
	if director.active:
		director.impact_view()
		return
	var heading = yaw
	var wall = district.face
	if absf(wall.x)+absf(wall.z)>.5:
		heading=atan2(wall.x,wall.z)
	var sweep = .33*cos(elapsed*.49) if not inspected else 0.
	var angle = heading+sweep+inspect.x
	var height = .84 if district.last_event=="Воронка" else .28
	var elevation_angle = clampf(height+inspect.y,.05,1.42)
	var offset = Vector3(sin(angle)*cos(elevation_angle),sin(elevation_angle),cos(angle)*cos(elevation_angle))
	var pull_back = 6. if district.last_event=="Воронка" else 17.
	camera.position = impact+offset*(17+pull_back*smoothstep(.22,2.4,elapsed))
	var barrier = district.sweep(impact,camera.position)
	if barrier!=Vector3.INF and barrier.distance_to(impact)>3:
		camera.position = barrier.lerp(impact,.11)
	if shake: camera.position += Vector3(.26*cos(elapsed*41),.21*sin(elapsed*46),0)*maxf(0,1-elapsed*1.7)
	var sink=4.75*smoothstep(.15,2.2,elapsed) if district.skin=="bark" else .0
	camera.look_at(impact-Vector3.UP*(.84+sink))
	camera.fov = 62./lens

func toggle_pause():
	if ui.choosing:
		ui.choosing=false
		ui.queue_redraw()
		return
	if phase==Phase.ARCADE and arcade.over:
		atlas()
		return
	if replay:
		sound.reset_engine()
		replay = false
		if rewind_damage:
			district.fracture(impact)
			rewind_damage=false
		plane.hide()
		shadow.hide()
		_impact_camera()
	elif phase in [Phase.FLIGHT,Phase.TOUR,Phase.LAB,Phase.CINEMA,Phase.CAB,Phase.ARCADE]: pause_menu()
	elif phase in [Phase.PAUSED,Phase.SETUP]:
		phase=resume
		if lab: lab.process_mode=Node.PROCESS_MODE_INHERIT
		input_axis=Vector2.ZERO
	elif phase==Phase.IMPACT:
		if clean_view: clean_view=false
		elif director.active: cockpit()
		else: deck()
	elif phase==Phase.DECK: atlas()
	ui.release_all()
	ui.queue_redraw()

func _notification(what):
	if not is_node_ready(): return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if phase==Phase.ATLAS: get_tree().quit()
		else: toggle_pause()
	elif what==NOTIFICATION_APPLICATION_FOCUS_OUT and phase in [Phase.TOUR,Phase.FLIGHT,Phase.LAB,Phase.CINEMA,Phase.CAB,Phase.ARCADE]:
		toggle_pause()

func _unhandled_key_input(ev):
	if not ev.pressed or ev.echo: return
	match ev.keycode:
		KEY_ESCAPE,KEY_P: toggle_pause()
		KEY_R: deck()
		KEY_SPACE:
			if director.active and phase in [Phase.CAB,Phase.IMPACT]: director.start()
			elif phase in [Phase.DECK,Phase.IMPACT]: launch()
		KEY_C:
			if phase==Phase.CINEMA: director.shot=(director.shot+1)%5
			elif phase==Phase.IMPACT and director.active: director.after=(director.after+1)%4
			else: view = (view+1)%3
			save_options()
		KEY_1,KEY_2,KEY_3,KEY_4:
			if phase in [Phase.DECK,Phase.CAB]:
				select(ev.keycode-KEY_1)
				if director.active: director.focus()
				save_options()

func _process(delta):
	if testing: return
	measured+=delta
	frames+=1
	if measured>.56:
		frame_stats="%.1f мс  ·  %d FPS  ·  %d МБ"%[measured*1000/frames,frames/measured,Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.]
		measured=0.
		frames=0
	step(minf(delta,.08))

func step(dt: float):
	var review=phase==Phase.IMPACT and not replay
	var paused=phase in [Phase.PAUSED,Phase.SETUP] or (review and rate==0.)
	if review and paused:
		_impact_camera()
		ui.queue_redraw()
	if review and not paused: dt*=rate
	if arcade.running: arcade.freeze(paused)
	if not testing: sound.update(dt,paused)
	if not paused: lighting.drops.position=camera.position+Vector3(-2,14,0)
	if paused: return
	fade=maxf(.0,fade-dt)
	sky_frame+=dt
	if sky_frame>=.045:
		lighting.update(sky_frame,camera.position)
		if absf(lighting.lamps-last_lamps)>.009:
			last_lamps=lighting.lamps
			district.set_lamps(last_lamps)
		sky_frame=.0
	detail.refresh(dt)
	if town.visible:
		town.update(dt)
	if phase==Phase.FLIGHT:
		slow = ui.held.has("slow") or Input.is_key_pressed(KEY_F)
		fast = ui.held.has("boost") or Input.is_key_pressed(KEY_SHIFT)
		if slow: dt *= .38
	clock += dt
	elapsed += dt
	district.tick(dt)
	if district.fallout>3:
		if phase==Phase.IMPACT and elapsed>.33: sound.cue("fall",district.shock_at)
		district.fallout=0
	if burst: burst.update_burst(dt)
	if phase==Phase.ARCADE:
		arcade.update(dt)
	elif phase==Phase.CAB:
		plane.animate(clock,false,false)
	elif phase==Phase.CINEMA:
		slow=ui.held.has("slow") or Input.is_key_pressed(KEY_F)
		director.tick(dt)
	elif phase==Phase.ATLAS:
		_panorama()
	elif phase==Phase.LAB:
		lab.update(dt)
	elif phase==Phase.TOUR:
		_explore(dt)
	elif phase==Phase.DECK:
		_deck_pose()
	elif phase==Phase.FLIGHT:
		arcade.update(dt)
		var keys = Vector2(float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
		var begin=plane.position
		# Bound the step for reproducible turns across different refresh rates.
		var count = maxi(1,ceili(dt*119.9))
		for i in count:
			fly(dt/count,(aim+keys).limit_length())
			if phase!=Phase.FLIGHT: break
		if phase==Phase.FLIGHT:
			if fighters:
				arcade.crossing(begin,plane.position)
				# Loop the chase at altitude. Keep relative positions across the seam.
				if maxf(absf(plane.position.x),absf(plane.position.z))>Frontier.LIMIT:
					if plane.position.y<120.:
						deck()
						return
					var shift=Vector3.ZERO
					for dim in [0,2]:
						if absf(plane.position[dim])>Frontier.LIMIT:
							shift[dim]=-signf(plane.position[dim])*2.*Frontier.LIMIT
					plane.position+=shift
					arcade.shift_routes(shift)
					wake.clear()
					course=[plane.transform]
					record_step=0.
			plane.animate(clock,true,fast)
			if view!=1: wake.tick(plane,dt,fast)
			else: wake.clear()
			follow(dt)
			explore_district(plane.position,dt)
	elif replay:
		playback += dt*17
		var idx = int(playback)
		if idx>=course.size()-1:
			toggle_pause()
			elapsed=0.
			if burst: burst.free()
			burst=Burst.new()
			add_child(burst)
			burst.start(impact,district.face,quality)
			sound.detonate(impact)
		else:
			plane.transform = course[idx].interpolate_with(course[idx+1],playback-idx)
			plane.animate(clock,true,false)
			follow(dt,idx==0)
	else:
		_impact_camera()
	ui.queue_redraw()
