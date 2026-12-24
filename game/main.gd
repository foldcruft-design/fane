extends Node3D
const Craft = preload("res://craft.gd")
const District = preload("res://district.gd")
const Burst = preload("res://burst.gd")
const Console = preload("res://console.gd")
enum Phase { DECK, FLIGHT, IMPACT, PAUSED, SETUP }
const START = Vector3(0,12,215)
var phase := Phase.DECK
var lighting = preload("res://showroom.gd").new()
var camera = Camera3D.new()
var plane: Craft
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
var site := 0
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
var testing := false
var course := []
var replay := false
var playback := 0.0
var record_step := 0.0

func _ready():
	testing = "--smoke" in OS.get_cmdline_user_args() or "--snapshot" in OS.get_cmdline_user_args()
	get_tree().quit_on_go_back = false
	add_child(lighting)
	lighting.build()
	add_child(camera)
	add_child(wake)
	camera.near = .115
	camera.far = 1650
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
	apply_quality()
	load_site(site)
	select(model)
	deck()
	if testing:
		await get_tree().process_frame
		await preload("res://flight_test.gd").new().run(self,"--snapshot" in OS.get_cmdline_user_args())

func _load_options():
	var config = ConfigFile.new()
	if config.load("user://hangar.cfg") != OK: return
	model = clampi(config.get_value("game","craft",0),0,2)
	site = clampi(config.get_value("game","site",0),0,1)
	sensitivity = clampi(config.get_value("game","sense",1),0,2)
	view = clampi(config.get_value("game","view",0),0,2)
	high = config.get_value("game","high",true)
	invert = config.get_value("game","invert",false)
	lighting.arrange(clampi(config.get_value("game","light",0),0,2))

func save_options():
	if testing: return
	var config = ConfigFile.new()
	for item in [["craft",model],["site",site],["sense",sensitivity],["view",view],["high",high],["invert",invert],["light",lighting.style]]:
		config.set_value("game",item[0],item[1])
	config.save("user://hangar.cfg")

func apply_quality():
	lighting.sun.shadow_enabled = high
	get_viewport().msaa_3d = Viewport.MSAA_2X if high else Viewport.MSAA_DISABLED
	get_viewport().scaling_3d_scale = 1.0 if high else .72

func load_site(id: int):
	if district: district.free()
	site = id
	district = District.new()
	add_child(district)
	district.build(site)

func select(id: int):
	if plane: plane.free()
	model = id
	plane = Craft.new()
	add_child(plane)
	plane.build(id)
	_deck_pose()

func _deck_pose():
	plane.position = START + Vector3.UP*sin(clock*1.6)*.095
	plane.rotation = Vector3(0,orbit+sin(clock*.48)*.055,0)
	plane.animate(clock,false,false)
	camera.fov = 43
	camera.position = START+Vector3(6.6,2.18,4.35)
	camera.look_at(START+Vector3(-.72,-.44,1.08))
	shadow.visible = false

func deck():
	wake.clear()
	phase = Phase.DECK
	elapsed = 0
	replay = false
	ui.release_all()
	plane.visible = true
	orbit = 0
	_deck_pose()
	ui.queue_redraw()

func launch():
	wake.clear()
	phase = Phase.FLIGHT
	ui.release_all()
	if burst: burst.free()
	camera.fov = 64
	yaw = 0
	roll = 0
	pitch = 0
	distance = 0
	elapsed = 0
	speed = plane.PACE[model]*.53
	replay = false
	course = [Transform3D(Basis.IDENTITY,START)]
	record_step = 0
	plane.transform = course[0]
	plane.visible = true
	follow(0,true)
	ui.queue_redraw()

func follow(dt: float, snap = false):
	var forward = -plane.basis.z
	var up = plane.basis.y
	plane.visible = view!=1 or replay
	var dist = 16.8 if view==2 or replay else 8.5
	if view==1 and not replay:
		camera.position = plane.position+forward*.9
		camera.look_at(camera.position+forward,up)
	else:
		var y = 4.8 if view==2 or replay else 2.45
		var point = plane.position-forward*dist+Vector3.UP*y
		point.y = maxf(1.45,point.y)
		camera.position = point if snap else camera.position.lerp(point,1-exp(-dt*11))
		camera.look_at(plane.position+forward*7.0,Vector3.UP.lerp(up,.24))
	camera.fov = lerpf(camera.fov,78.0 if fast else 64.0,1-exp(-dt*5))
	shadow.visible = not high and plane.position.y<42
	shadow.position = Vector3(plane.position.x,.35,plane.position.z)
	shadow.rotation.y = yaw

func fly(dt: float, axis: Vector2):
	var sensitivity_factor: float = [.67,1.0,1.42][sensitivity]
	yaw -= axis.x*plane.TURN[model]*dt*sensitivity_factor
	var target_pitch = clampf(axis.y*(1 if invert else -1)*sensitivity_factor,-1.1,1.1)
	pitch = lerpf(pitch,target_pitch,1-exp(-dt*6))
	roll = lerpf(roll,-axis.x*.81,1-exp(-dt*7))
	speed = lerpf(speed,plane.PACE[model]*(1.72 if fast else 1.0),1-exp(-dt*2.35))
	plane.rotation = Vector3(pitch,yaw,roll)
	var old = plane.position
	var next = old-plane.basis.z*speed*dt
	var point = district.sweep(old,next)
	if point==Vector3.INF and next.y<.64:
		point = next
		point.y = .64
	plane.position = next if point==Vector3.INF else point
	distance += old.distance_to(plane.position)
	record_step += dt
	if record_step>=.05 or point!=Vector3.INF:
		course.append(plane.transform)
		if course.size()>245: course.pop_front()
		record_step = 0
	plane.animate(clock,true,fast)
	if view!=1: wake.tick(plane,dt,fast)
	else: wake.clear()
	follow(dt)
	if point!=Vector3.INF:
		crash(point)
	elif absf(next.x)>670 or absf(next.z)>670 or next.y>380:
		deck()

func crash(point: Vector3):
	wake.clear()
	phase = Phase.IMPACT
	elapsed = 0
	impact = point
	plane.hide()
	shadow.hide()
	ui.release_all()
	var before = district.broken
	district.fracture(point)
	last_break = district.broken - before
	burst = Burst.new()
	add_child(burst)
	burst.start(point)
	_impact_camera()

func _impact_camera():
	var angle = yaw+.38+.34*sin(elapsed*.49)
	var offset = Vector3(sin(angle),.47,cos(angle))*(21+27*smoothstep(0,2.1,elapsed))
	camera.position = impact+offset+Vector3(.32*cos(elapsed*41),.29*sin(elapsed*46),0)*maxf(0,1-elapsed*1.7)
	camera.look_at(impact+Vector3.UP*2.4)
	camera.fov = 62

func toggle_pause():
	if replay:
		replay = false
		plane.hide()
		shadow.hide()
		_impact_camera()
	elif phase==Phase.FLIGHT: phase = Phase.PAUSED
	elif phase==Phase.PAUSED: phase = Phase.FLIGHT
	elif phase==Phase.SETUP: phase = Phase.DECK
	elif phase==Phase.IMPACT: deck()
	ui.release_all()
	ui.queue_redraw()

func _notification(what):
	if not is_node_ready(): return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if phase==Phase.DECK: get_tree().quit()
		else: toggle_pause()
	elif what==NOTIFICATION_APPLICATION_FOCUS_OUT and phase==Phase.FLIGHT:
		toggle_pause()

func _unhandled_key_input(ev):
	if not ev.pressed or ev.echo: return
	match ev.keycode:
		KEY_ESCAPE,KEY_P: toggle_pause()
		KEY_R: deck()
		KEY_SPACE:
			if phase in [Phase.DECK,Phase.IMPACT]: launch()
		KEY_C:
			view = (view+1)%3
			save_options()
		KEY_1,KEY_2,KEY_3:
			if phase==Phase.DECK:
				select(ev.keycode-KEY_1)
				save_options()

func _process(delta):
	if testing: return
	step(minf(delta,.08))

func step(dt: float):
	if phase in [Phase.PAUSED,Phase.SETUP]: return
	if phase==Phase.FLIGHT:
		slow = ui.held.has("slow") or Input.is_key_pressed(KEY_F)
		fast = ui.held.has("boost") or Input.is_key_pressed(KEY_SHIFT)
		if slow: dt *= .38
	clock += dt
	elapsed += dt
	district.tick(dt)
	if burst: burst.update_burst(dt)
	if phase==Phase.DECK:
		_deck_pose()
	elif phase==Phase.FLIGHT:
		var keys = Vector2(float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
		fly(dt,(aim+keys).limit_length())
	elif replay:
		playback += dt*16
		var idx = int(playback)
		if idx>=course.size()-1:
			toggle_pause()
		else:
			plane.transform = course[idx].interpolate_with(course[idx+1],playback-idx)
			plane.animate(clock,true,false)
			follow(dt,idx==0)
	else:
		_impact_camera()
	ui.queue_redraw()
