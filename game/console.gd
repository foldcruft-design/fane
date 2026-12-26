extends Control
## Canvas units are independent of device resolution. All hit regions come from the drawing.
const INK = Color("11181c")
const PANEL = Color("263036")
const EDGE = Color("455057")
const PAPER = Color("eff6f6")
const MUTED = Color("a6c1ca")
const AQUA = Color("ffba50")
const ORANGE = Color("ffc052")
const SUN = Color("ffc772")
const NAMES = preload("res://craft.gd").NAMES
const TIMES = ["День","Закат","Ночь","Утро"]
const CLIMATE=["Ясно","Облачно","Дождь"]
const SETTINGS=["Низкая","Средняя","Высокая","Ультра"]
const TAGS=["Аэродром","Город","Пригород","Промзона","Горы","Порт"]
const NAMES_MAP=["Взлётная полоса","Новый Север","Берёзовый лог","Литейная","Высокий перевал","Мыс Сосновый"]
const INFORMATION=["Арочные ангары  /  Диспетчерская","Деловой центр  /  Речной парк","Сады  /  Ветряные мельницы","Железная дорога  /  Цеха","Серпантин  /  Сосновая долина","Контейнерный порт  /  Набережная"]
const Frontier=preload("res://frontier.gd")
var choosing=false
var joy_travel=0.
var look_travel=0.
var page=0
var press=Vector2.ZERO
var moved=.0
var reset_until=0
var game
var held := {}
var buttons := {}
var contacts := {}
var stick = Vector2.ZERO
var touch_origin := Vector2.ZERO
var joy_id := -99
var orbit_id := -99
var look_id := -99
var left := 0.0
var right := 0.0
var h := 720.0
var w := 1280.0
var font: Font
var bold: FontVariation

func _ready():
	font = ThemeDB.fallback_font
	bold = FontVariation.new()
	bold.base_font = font
	bold.variation_embolden = .72
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func release_all():
	held.clear()
	contacts.clear()
	joy_id = -99
	orbit_id = -99
	look_id = -99
	game.look_goal = Vector2.ZERO
	game.aim = Vector2.ZERO
	game.fast = false
	game.slow = false

func _gesture(id: int,p: Vector2, down: bool):
	if not down:
		if id==joy_id:
			if joy_travel<11. and game.arcade.flying: game.arcade.tap(p)
			joy_id = -99
			game.aim = Vector2.ZERO
		if id==orbit_id:
			if game.clean_view and moved<9: game.clean_view=false
			if game.phase==game.Phase.LAB and moved<9: game.lab.pick(p)
			if game.phase==game.Phase.ATLAS and absf(p.x-press.x)>88:
				_action("region"+str(posmod(game.site+int(signf(press.x-p.x)),6)))
			orbit_id=-99
		if id==look_id:
			if look_travel<11. and game.arcade.flying: game.arcade.tap(p)
			look_id = -99
			game.look_goal = Vector2.ZERO
		if contacts.has(id):
			var k = contacts[id]
			contacts.erase(id)
			if held.get(k)==id: held.erase(k)
			if buttons.has(k) and buttons[k].has_point(p):
				_action(k)
		queue_redraw()
		return
	for k in buttons:
		if buttons[k].has_point(p):
			contacts[id]=k
			held[k]=id
			queue_redraw()
			return
	if choosing: return
	if game.phase==game.Phase.ARCADE:
		game.arcade.tap(p)
		queue_redraw()
		return
	if game.phase in [game.Phase.FLIGHT,game.Phase.TOUR] and (w-p.x if game.left_hand else p.x)<w*.51 and p.y>h*.25 and joy_id == -99:
		joy_id = id
		joy_travel=0.
		touch_origin=p
		stick = p.clamp(Vector2(left+76,h*.32),Vector2(right-76,h-85))
		game.aim = Vector2.ZERO
	elif game.phase in [game.Phase.LAB,game.Phase.ATLAS] and orbit_id==-99:
		orbit_id=id
		press=p
		moved=0.
	elif game.phase==game.Phase.DECK or (game.phase==game.Phase.IMPACT and not game.replay):
		orbit_id = id
		moved=0.
	elif game.phase in [game.Phase.FLIGHT,game.Phase.TOUR] and look_id==-99:
		look_id = id
		look_travel=0.

func _drag(id: int,p: Vector2,relative: Vector2):
	if id==look_id: look_travel+=relative.length()
	if id==joy_id:
		joy_travel+=relative.length()
		# Let the base follow a long swipe so a short reverse movement releases the turn.
		touch_origin = p-(p-touch_origin).limit_length(94)
		stick=touch_origin.clamp(Vector2(left+76,h*.32),Vector2(right-76,h-85))
		game.aim = ((p-touch_origin)/94).limit_length()
	if id==look_id and game.phase==game.Phase.TOUR:
		game.gaze-=relative*[.0021,.0034,.005][game.sensitivity]
		game.gaze.y=clampf(game.gaze.y,-1.35,1.22)
	elif id==look_id:
		game.look_goal = (game.look_goal-relative*.0055).clamp(Vector2(-2.2,-.54),Vector2(2.2,.65))
	if id==orbit_id and game.phase in [game.Phase.ATLAS,game.Phase.LAB]:
		moved+=relative.length()
		if game.phase==game.Phase.LAB:
			game.lab.angle-=relative.x*.006
			game.lab.tilt=clampf(game.lab.tilt+relative.y*.005,.05,1.47)
	elif id==orbit_id and game.phase==game.Phase.IMPACT:
		moved+=relative.length()
		game.inspected=true
		game.inspect.x-=relative.x*.008
		game.inspect.y=clampf(game.inspect.y+relative.y*.004,-.68,1.1)
	elif id==orbit_id:
		game.orbit += relative.x*.009
		game.elevation = clampf(game.elevation+relative.y*.005,-.14,.55)

func _input(e):
	if e is InputEventScreenTouch:
		if e.canceled:
			release_all()
			queue_redraw()
		else: _gesture(e.index,e.position,e.pressed)
	elif e is InputEventScreenDrag:
		_drag(e.index,e.position,e.relative)
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		_gesture(-1,e.position,e.pressed)
	elif e is InputEventMouseMotion:
		_drag(-1,e.position,e.relative)

func _action(k: String):
	game.sound.click.play()
	if k.begins_with("zone"):
		game.zone(k.right(1).to_int())
		return
	if k.begins_with("region"):
		var id=k.trim_prefix("region").to_int()
		if game.site!=id:
			game.load_site(id)
			game.atlas()
		game.save_options()
		return
	if k.begins_with("vol"):
		var id=int(k[3])
		game.sound.volumes[id]=clampi(game.sound.volumes[id]+(10 if k.ends_with("+") else -10),0,100)
		game.sound.set_mix()
		game.save_options()
		queue_redraw()
		return
	match k:
		"arena": game.arena()
		"sectors":
			release_all()
			choosing=not choosing
		"fighters": game.fighters=not game.fighters
		"sim": game.cockpit()
		"cabmap","cabprev":
			game.load_site(posmod(game.site+(1 if k=="cabmap" else -1),6))
			game.director.focus()
		"craft":
			game.select((game.model+1)%4)
			game.director.focus()
		"pin0","pin1":
			game.director.target=int(k.right(1))
			game.director.focus()
		"target":
			game.director.target=1-game.director.target
			game.director.overview=true
			game.director.focus()
		"preview":
			game.director.overview=not game.director.overview
			game.director.focus()
		"go": game.director.start()
		"repeat": game.director.start(true)
		"shot": game.director.shot=(game.director.shot+1)%5
		"post":
			game.director.after=(game.director.after+1)%4
			game.inspected=false
			game.inspect=Vector2.ZERO
			game.director.impact_view()
		"atlas": game.atlas()
		"tour": game.tour()
		"lab": game.workshop()
		"remove": game.lab.dismantle()
		"undo": game.lab.restore(false)
		"reset":
			if Time.get_ticks_msec()<reset_until:
				game.lab.restore(true)
				reset_until=0
			else: reset_until=Time.get_ticks_msec()+2500
		"zoom+": game.lab.distance=maxf(11.,game.lab.distance-2.5)
		"zoom-": game.lab.distance=minf(29.,game.lab.distance+2.5)
		"level":
			game.horizon=(game.horizon+1)%3
			game.gaze.y=[-.1,-.38,-.78][game.horizon]
		"stats": game.stats=not game.stats
		"general": page=0
		"audio": page=1
		"weather": game.lighting.mode=(game.lighting.mode+1)%3
		"cycle": game.lighting.cycle=not game.lighting.cycle
		"launch": game.launch()
		"pause": game.toggle_pause()
		"deck": game.deck()
		"setup": game.pause_menu()
		"restore":
			game.district.restore()
			game.toggle_pause()
		"replay": game.start_review()
		"freeze": game.rate=1. if game.rate==0. else .0
		"quarter": game.rate=1. if game.rate==.25 else .25
		"lens": game.lens=1. if game.lens>1.8 else (2. if game.lens>1.1 else 1.5)
		"clean": game.clean_view=true
		"time": game.set_light((game.lighting.style+1)%4)
		"map": game.atlas()
		"left": game.left_hand = not game.left_hand
		"shake": game.shake = not game.shake
		"assist": game.assist = not game.assist
		"cam": game.view = (game.view+1)%3
		"sense": game.sensitivity = (game.sensitivity+1)%3
		"invert": game.invert = not game.invert
		"quality":
			game.quality=(game.quality+1)%4
			game.apply_quality()
		"0","1","2","3":
			game.select(int(k))
			game.orbit = 0
			game.elevation = 0
		_: return
	game.save_options()
	queue_redraw()

func panel(r: Rect2,c: Color,edge: Color = Color.TRANSPARENT,radius: int = 12):
	var s = StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radius)
	if edge.a>0:
		s.set_border_width_all(2)
		s.border_color = edge
	draw_style_box(s,r)

func txt(p: Vector2,t: String,sz: int,c = PAPER,heavy = false,center = false):
	var f = bold if heavy else font
	if center: p.x -= f.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*.5
	draw_string(f,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func polygon(points: Array,c: Color):
	var a = PackedVector2Array()
	for p in points: a.append(Vector2(p[0],p[1]))
	draw_colored_polygon(a,c)

func btn(k: String,r: Rect2,t: String,hi = false,sz = 24):
	buttons[k] = r
	var c = ORANGE if hi else PANEL
	if held.has(k): c = c.lightened(.23)
	panel(r,c,Color("ffda95") if hi else EDGE,14)
	txt(r.get_center()+Vector2(0,sz*.34),t,sz,INK if hi else PAPER,true,true)

func _draw():
	if not game or not game.plane: return
	buttons.clear()
	w = size.x
	h = size.y
	var safe = DisplayServer.get_display_safe_area()
	var screen = DisplayServer.screen_get_size()
	var inset := 0.0
	if OS.get_name()=="Android" and screen.x>0:
		inset = maxf(safe.position.x,screen.x-safe.end.x)*w/screen.x
	left = maxf(inset,22)+12
	right = w-left
	if choosing:
		_sectors()
		return
	match game.phase:
		game.Phase.ARCADE: _arcade()
		game.Phase.CAB: _cabin()
		game.Phase.CINEMA: _cinema()
		game.Phase.ATLAS: _atlas()
		game.Phase.TOUR: _tour()
		game.Phase.LAB: _lab()
		game.Phase.DECK: _deck()
		game.Phase.FLIGHT: _flight()
		game.Phase.PAUSED,game.Phase.SETUP: _options()
		game.Phase.IMPACT:
			if game.clean_view: return
			if not game.replay: _review_tools()
			if game.director.active: _aftermath()
			elif game.replay:
				btn("pause",Rect2(right-213,33,213,74),"Закрыть повтор",false,21)
			else: _results()

	if game.stats and game.phase!=game.Phase.IMPACT and not game.director.active and game.phase not in [game.Phase.SETUP,game.Phase.PAUSED,game.Phase.ATLAS,game.Phase.DECK,game.Phase.ARCADE]:
		panel(Rect2(w*.5-156,15,312,41),Color("0b1720da"))
		txt(Vector2(w*.5,42),game.frame_stats,17,PAPER,false,true)
	if game.fade>0. and not game.testing: draw_rect(Rect2(0,0,w,h),Color(.045,.082,.098,game.fade*1.91))

func _deck():
	var margin = left+7
	var span = w-2*margin
	var y = h-153
	# A dark lip around the viewport with slim illuminated rails.
	polygon([[0,0],[w,0],[w,86],[w-24,111],[w-41,84],[36,84],[21,109],[0,85]],INK)
	polygon([[0,76],[58,76],[20,h*.39],[20,y],[0,y]],INK)
	polygon([[w,76],[w-58,76],[w-20,h*.39],[w-20,y],[w,y]],INK)
	for side in [0,1]:
		var sign_x = 1-side*2
		draw_line(Vector2(w*side+sign_x*43,90),Vector2(w*side+sign_x*22,187),EDGE,5,true)
		draw_line(Vector2(w*side+sign_x*42,90),Vector2(w*side+sign_x*38,110),AQUA,3,true)
	polygon([[margin+4,58],[margin+23,20],[margin+43,58],[margin+23,47]],ORANGE)
	txt(Vector2(margin+60,56),"IMPACT",36,PAPER,true)
	txt(Vector2(margin+223,53),"С Е В Е Р   /   09",16,MUTED,true)
	btn("time",Rect2(w-margin-374,10,153,64),TIMES[game.lighting.style],false,22)
	btn("setup",Rect2(w-margin-207,10,207,64),"Настройки",false,22)
	panel(Rect2(margin+30,128,321,135),Color("0e171cec"),Color("838a8550"),9)
	draw_rect(Rect2(margin+30,145,4,50),ORANGE)
	txt(Vector2(margin+55,165),"%02d   /   %s"%[game.model+1,game.plane.TYPES[game.model]],17,AQUA,true)
	txt(Vector2(margin+53,226),NAMES[game.model],39,PAPER,true)
	draw_rect(Rect2(0,y-3,w,3),EDGE)
	draw_rect(Rect2(0,y,w,h-y),INK)
	var slot = (span*.523-30)*.25
	for i in 4:
		var r = Rect2(margin+i*(slot+10),y+17,slot,114)
		buttons[str(i)] = r
		var selected = i==game.model
		panel(r,Color("3c3628") if selected else PANEL,AQUA if selected else EDGE,11)
		var c = r.get_center()
		_glyph(c+Vector2(0,-16),i,AQUA if selected else MUTED)
		txt(c+Vector2(0,37),NAMES[i],19 if slot>=134 else 16,AQUA if selected else PAPER,true,true)
	btn("sectors",Rect2(margin+30,273,321,57),_district_title(),false,19)
	_switch(margin+30,340,321)
	panel(Rect2(margin+30,409,321,58),Color("0e171cdb"),Color("838a8550"),9)
	txt(Vector2(margin+49,446),"Форсаж   ·   %d м/с"%game.plane.BOOST[game.model],20,SUN,true)
	var area = Rect2(margin+span*.523+15,y+17,span*.255-24,114)
	buttons["map"] = area
	panel(area,PANEL.lightened(.07 if held.has("map") else .0),EDGE,11)
	txt(area.position+Vector2(20,40),"КАРТА   /   0"+str(game.site+1),17,MUTED,true)
	txt(area.position+Vector2(19,81),game.district.LOCATIONS[game.site],27,PAPER,true)
	var m = area.end-Vector2(32,55)
	draw_polyline(PackedVector2Array([m+Vector2(-7,-12),m+Vector2(5,0),m+Vector2(-7,12)]),AQUA,4,true)
	var launch = Rect2(margin+span*.784,y+17,span*.216,114)
	btn("launch",launch,"ПУСК",true,33)
	var v = launch.end-Vector2(36,57)
	polygon([[v.x-7,v.y-12],[v.x-7,v.y+12],[v.x+9,v.y]],INK)

func _glyph(c: Vector2,i: int,color: Color):
	if i==3:
		polygon([[c.x,c.y-26],[c.x+33,c.y+19],[c.x+32,c.y+24],[c.x,c.y+13],[c.x-32,c.y+24],[c.x-33,c.y+19]],color)
	else:
		var q = 6 if i==0 else 4
		polygon([[c.x,c.y-28],[c.x+q,c.y-14],[c.x+q,c.y+10],[c.x+11,c.y+19],[c.x+11,c.y+23],[c.x-q,c.y+23],[c.x-11,c.y+23],[c.x-11,c.y+19],[c.x-q,c.y+10],[c.x-q,c.y-14]],color)
		if i==1: draw_rect(Rect2(c.x-19,c.y-3,38,5),color)
		if i==2: draw_rect(Rect2(c.x-6,c.y+2,12,16),color)

func _flight():
	_map_cell(game.plane.position)
	if game.arcade.running:
		_mark_actors()
		_score(w*.5-140,67)
	panel(Rect2(left,23,289,74),Color("0d1925ec"),EDGE)
	txt(Vector2(left+16,53),NAMES[game.model]+"   ·   %d м"%game.distance,18,AQUA,true)
	txt(Vector2(left+16,80),"%.0f м/с    %.0f км/ч"%[game.speed,game.speed*3.6],19,SUN if game.fast else PAPER,true)
	btn("cam",Rect2(right-259,23,159,74),["Сзади","От 1-го лица","Обзор"][game.view],false,21)
	var pause = Rect2(right-86,23,86,74)
	btn("pause",pause,"")
	for i in [-1,1]:
		draw_rect(Rect2(pause.get_center()+Vector2(i*8-4,-14),Vector2(8,28)),PAPER)
	var mid = Vector2(w*.5,h*.5)
	var tick = Vector2(1,0).rotated(game.roll*.23)
	for s in [-1,1]:
		draw_line(mid+tick*74*s,mid+tick*103*s,Color("d4fff2c0"),2,true)
	if joy_id==-99: stick = Vector2(right-151 if game.left_hand else left+151,h-151)
	draw_circle(stick,104,Color("091b2b87"))
	draw_arc(stick,104,0,TAU,64,Color("e4ffffa0"),3,true)
	for j in 4:
		var v = Vector2.RIGHT.rotated(j*PI*.5)
		draw_line(stick+v*80,stick+v*95,AQUA,4,true)
	draw_circle(stick+game.aim*86,44,Color("b8e3edcc"))
	draw_arc(stick+game.aim*86,44,0,TAU,36,PAPER,2,true)
	btn("slow",Rect2(left+194 if game.left_hand else right-344,h-148,150,106),"Слоу-мо",game.slow,21)
	btn("boost",Rect2(left if game.left_hand else right-180,h-177,180,135),"ФОРСАЖ",true,24)
	panel(Rect2(w*.5-108,h-78,216,54),Color("0d1925cb"))
	txt(Vector2(w*.5,h-42),"ВЫСОТА   %03d м"%game.plane.position.y,20,PAPER,true,true)
	if (maxf(absf(game.plane.position.x),absf(game.plane.position.z))>1700 and (not game.fighters or game.plane.position.y<120.)) or game.plane.position.y>305:
		panel(Rect2(w*.5-208,110,416,58),INK)
		txt(Vector2(w*.5,148),"Край карты. Поверни обратно",22,SUN,true,true)

func _review_tools():
	var x=w*.5-257
	btn("freeze",Rect2(x,24,148,66),"Продолжить" if game.rate==0. else "Стоп-кадр",game.rate==0.,19)
	btn("quarter",Rect2(x+158,24,94,66),"×0,25",game.rate==.25,20)
	btn("lens",Rect2(x+262,24,94,66),"×%s"%str(game.lens),game.lens>1.,20)
	btn("clean",Rect2(x+366,24,148,66),"Скрыть UI",false,19)

func _results():
	var y = h-136
	panel(Rect2(left,y,right-left,112),Color("0d1925f5"),EDGE,16)
	txt(Vector2(left+26,y+44),game.district.last_event.to_upper()+"    /    %d м"%game.distance,21,AQUA,true)
	txt(Vector2(left+26,y+84),"Проведи для осмотра",22,PAPER,true)
	btn("replay",Rect2(right-633,y+16,182,80),"Повтор")
	btn("deck",Rect2(right-437,y+16,182,80),"В кабину")
	btn("launch",Rect2(right-241,y+16,224,80),"Ещё полёт",true)

func _atlas():
	var x=left+14.
	var width=w-2*x
	var y=h-147
	var ink=Color(.013,.031,.055,.86)
	var clear=Color(.013,.031,.055,0.)
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(w,0),Vector2(w,155),Vector2(0,155)]),PackedColorArray([ink,ink,clear,clear]))
	draw_polygon(PackedVector2Array([Vector2(0,h*.29),Vector2(w,h*.29),Vector2(w,h),Vector2(0,h)]),PackedColorArray([clear,clear,ink,ink]))
	var logo=Vector2(x,28)
	for i in 3:
		var p=logo+Vector2(i*13,10 if i==1 else 0)
		draw_colored_polygon(PackedVector2Array([p+Vector2(0,11),p+Vector2(11,0),p+Vector2(11,32),p+Vector2(0,43)]),ORANGE)
	txt(logo+Vector2(58,32),"IMPACT",34,PAPER,true)
	txt(logo+Vector2(218,30),"С Е В Е Р   /   09",17,PAPER,true)
	btn("time",Rect2(w-x-452,23,132,59),TIMES[game.lighting.style],false,20)
	btn("weather",Rect2(w-x-309,23,133,59),CLIMATE[game.lighting.mode],false,20)
	btn("setup",Rect2(w-x-165,23,165,59),"Настройки",false,20)
	panel(Rect2(x,y-204,192,42),Color("152633ed"),EDGE,8)
	txt(Vector2(x+19,y-175),"ЛОКАЦИЯ   0%d   /   06"%(game.site+1),17,ORANGE,true)
	btn("sectors",Rect2(x+206,y-213,341,59),_district_title(),false,20)
	_switch(w-x-308,y-188,308)
	btn("arena",Rect2(w-x-308,y-120,308,74),"Аркада   /   75 с",true,24)
	var name=NAMES_MAP[game.site]
	txt(Vector2(x,y-94)+Vector2(1,3),name,52,Color(.01,.04,.07,.54),true)
	txt(Vector2(x,y-94),name,52,PAPER,true)
	txt(Vector2(x+2,y-48),INFORMATION[game.site],21,PAPER)
	var step=(width-45.)/6.
	panel(Rect2(x-12,y-22,width+24,145),Color("0c1723ec"),Color("7b96995e"),20)
	for i in 6:
		var r=Rect2(x+i*(step+9),y-9,step,49)
		buttons["region"+str(i)]=r
		var selected=game.site==i
		if selected: panel(r,Color("394039"),Color("e4b364"),10)
		txt(r.get_center()+Vector2(0,7),TAGS[i],19,ORANGE if selected else MUTED,true,true)
	var slot=(width-36.)/4.
	for i in 4:
		btn(["tour","lab","deck","sim"][i],Rect2(x+i*(slot+12),y+52,slot,61),["Прогулка","Мастерская","К полёту","Симулятор"][i],i==3,22)

func _tour():
	_map_cell(game.tourist)
	btn("sectors",Rect2(left+151,24,314,66),_district_title(),false,19)
	btn("atlas",Rect2(left,24,139,66),"Карты",false,22)
	btn("level",Rect2(right-301,24,175,66),["Улица","С высоты","Панорама"][game.horizon],false,21)
	btn("pause",Rect2(right-114,24,114,66),"Пауза",false,21)
	if joy_id==-99: stick=Vector2(right-137 if game.left_hand else left+137,h-138)
	draw_circle(stick,93,Color("0d1b2890"))
	draw_arc(stick,93,0,TAU,64,Color("d5e6e888"),2,true)
	draw_circle(stick+game.aim*77,37,Color("fece84d1"))
	if game.elapsed<5.:
		panel(Rect2(w*.5-202,h-85,404,51),Color("12232cdd"))
		txt(Vector2(w*.5,h-52),"Стик — движение, свайп — обзор",20,PAPER,false,true)

func _lab():
	var lab=game.lab
	btn("atlas",Rect2(left,23,132,64),"Карты",false,21)
	btn("pause",Rect2(right-122,23,122,64),"Пауза",false,21)
	panel(Rect2(left+146,23,226,64),Color("132332e1"))
	txt(Vector2(left+164,63),"Снято   %02d  /  %02d"%[lab.removed.size(),lab.modules.size()],21,AQUA,true)
	btn("zoom+",Rect2(right-74,h*.41,74,72),"+",false,32)
	btn("zoom-",Rect2(right-74,h*.41+83,74,72),"−",false,32)
	panel(Rect2(left,h-115,right-left,93),Color("101d2af3"),EDGE,16)
	if not lab.removed.is_empty():
		btn("reset",Rect2(left+12,h-101,191,64),"Подтвердить" if reset_until>Time.get_ticks_msec() else "Собрать всё",false,20)
		btn("undo",Rect2(left+216,h-101,153,64),"Отменить",false,20)
	if lab.selected>=0:
		txt(Vector2(right-407,h-62),lab.modules[lab.selected].title.capitalize(),21,PAPER,true)
		btn("remove",Rect2(right-226,h-101,211,64),"Снять",true,22)
	else:
		var help="Коснись секции  ·  Свайп для поворота" if lab.removed.size()<lab.modules.size() else "Разборка завершена"
		txt(Vector2(right-255,h-62),help,20,MUTED,false,true)

func _options():
	var pause=game.phase==game.Phase.PAUSED
	var x=w*.5-477
	var y=h*.5-316
	draw_rect(Rect2(0,0,w,h),Color("040d17a9"))
	panel(Rect2(x,y,954,632),Color("101e28fa"),EDGE,20)
	txt(Vector2(x+32,y+61),"Пауза" if pause else "Настройки",33,PAPER,true)
	btn("general",Rect2(x+480,y+20,206,60),"Управление",page==0,20)
	btn("audio",Rect2(x+699,y+20,224,60),"Звук и мир",page==1,20)
	if page==0:
		var opts=[["sense","Чувствительность",["Мягкая","Обычная","Высокая"][game.sensitivity]],["invert","Инверсия","Вкл" if game.invert else "Выкл"],["assist","Выравнивание","Авто" if game.assist else "Ручное"],["left","Джойстик","Справа" if game.left_hand else "Слева"],["quality","Графика",SETTINGS[game.quality]],["cam","Камера",["Сзади","От 1-го лица","Обзор"][game.view]],["shake","Тряска","Вкл" if game.shake else "Выкл"],["stats","Статистика","Вкл" if game.stats else "Выкл"]]
		for i in opts.size():
			var u=x+30+floori(i/4.)*460
			var t=y+112+i%4*94
			txt(Vector2(u,t+41),opts[i][1],20,PAPER)
			btn(opts[i][0],Rect2(u+220,t,197,66),opts[i][2],false,21)
	else:
		for i in 4:
			var t=y+109+i*94
			txt(Vector2(x+32,t+41),["Окружение","Улица","Эффекты","Интерфейс"][i],21)
			btn("vol"+str(i)+"-",Rect2(x+208,t,65,66),"−",false,27)
			txt(Vector2(x+327,t+42),str(game.sound.volumes[i])+"%",22,AQUA,true,true)
			btn("vol"+str(i)+"+",Rect2(x+382,t,65,66),"+",false,27)
		for i in 3:
			txt(Vector2(x+501,y+150+i*94),["Время","Смена суток","Погода"][i],20)
			btn(["time","cycle","weather"][i],Rect2(x+720,y+109+i*94,199,66),[TIMES[game.lighting.style],"Авто" if game.lighting.cycle else "Вручную",CLIMATE[game.lighting.mode]][i],false,20)
		txt(Vector2(x+501,y+432),"Низкая графика отключает частицы дождя",17,MUTED)
	draw_line(Vector2(x+30,y+504),Vector2(x+924,y+504),EDGE,1)
	btn("atlas" if pause else "restore",Rect2(x+30,y+528,433,76),"К картам" if pause else "Восстановить карту",false,22)
	btn("pause",Rect2(x+485,y+528,435,76),"Продолжить" if pause else "Готово",true,22)

func _mark(point):
	var c=game.camera
	if c.is_position_behind(point): return
	var p=c.unproject_position(point)
	if p.x<left+45 or p.x>right-45 or p.y<110 or p.y>h-145: return
	for i in 4:
		var v=Vector2.RIGHT.rotated(PI*.5*i)
		var u=v.rotated(PI*.5)
		var a=p+(v+u)*34.
		var pts=PackedVector2Array([a-v*16,a,a-u*16])
		draw_polyline(pts,Color("141a23c8"),6,true)
		draw_polyline(pts,AQUA,3,true)
	draw_circle(p,4,AQUA)

func _target_strip():
	var d=game.director
	var wide=clampf(w*.29,294,436)
	panel(Rect2((w-wide)*.5,23,wide,73),Color("0a141bf2"),Color("738491"),9)
	txt(Vector2(w*.5,49),"Ц Е Л Ь    /    0"+str(d.target+1),15,AQUA,true,true)
	txt(Vector2(w*.5,79),d.SETS[game.site][d.target],23,PAPER,true,true)

func _overview():
	var d=game.director
	draw_rect(Rect2(0,0,w,h),Color("08151d4c"))
	for i in 2:
		var position_on_map=game.camera.unproject_position(d.map_pin(i))
		var active=d.target==i
		var hue=ORANGE if active else PAPER
		var label=d.SETS[game.site][i]
		var width=maxf(158.,bold.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+38.)
		var box=Rect2(position_on_map-Vector2(width*.5,89.),Vector2(width,46.))
		buttons["pin"+str(i)]=Rect2(box.position,Vector2(width,129.))
		draw_line(position_on_map-Vector2(0,44),position_on_map,hue,3,true)
		draw_circle(position_on_map,34,Color("071420ed"),true,-1.,true)
		draw_arc(position_on_map,32,0.,TAU,52,hue,3,true)
		if active:
			draw_circle(position_on_map,25,hue,true,-1.,true)
			draw_arc(position_on_map,38+sin(game.elapsed*4.)*2.,0.,TAU,50,Color("ffc052a8"),2,true)
		txt(position_on_map+Vector2(0,8),"0"+str(i+1),22,INK if active else hue,true,true)
		panel(box,hue if active else Color("101e29f5"),hue,10)
		txt(box.get_center()+Vector2(0,7),label,20,INK if active else hue,true,true)
	panel(Rect2(w*.5-195,h-262,390,51),Color("101c28ee"),EDGE,12)
	txt(Vector2(w*.5,h-229),"Коснись метки, чтобы выбрать цель",19,PAPER,true,true)

func _cabin():
	var d=game.director
	var y=h-156.
	var x=left+2
	var span=right-left-4.
	if not d.overview:
		polygon([[0,0],[w,0],[w,39],[w-148,88],[w*.67,79],[w*.63,55],[w*.37,55],[w*.33,79],[148,88],[0,39]],INK)
		for s in [-1,1]:
			var edge=0 if s==1 else w
			polygon([[edge,0],[edge+116*s,0],[edge+27*s,h*.54],[edge+118*s,y],[edge,y]],Color("0e1821"))
			draw_line(Vector2(edge+99*s,95),Vector2(edge+35*s,h*.53),Color("819393"),3,true)
			for j in 3:
				draw_line(Vector2(edge+(26+9*j)*s,y-41),Vector2(edge+(36+9*j)*s,y-22),ORANGE,4)
	else: _overview()
	_target_strip()
	btn("atlas",Rect2(x,26,142,65),"К картам",false,21)
	btn("preview",Rect2(right-206,26,204,65),"В кабину" if d.overview else "Карта целей",false,20)
	polygon([[0,h],[0,y+25],[x+10,y-2],[x+span*.23,y-2],[x+span*.26,y-27],[x+span*.74,y-27],[x+span*.77,y-2],[right-12,y-2],[w,y+25],[w,h]],Color("101b25"))
	draw_circle(Vector2(w*.5-122,y-5),5,Color("78e1be"))
	txt(Vector2(w*.5+7,y),"СИМУЛЯТОР    /    ГОТОВО",16,Color("a7dccc"),true,true)
	var map_w=span*.325
	var m=span*.228
	panel(Rect2(x,y+14,map_w,118),Color("192936"),EDGE,12)
	btn("cabprev",Rect2(x+8,y+28,49,89),"‹",false,35)
	btn("cabmap",Rect2(x+map_w-57,y+28,49,89),"›",false,35)
	txt(Vector2(x+map_w*.5,y+59),"КАРТА   /   0"+str(game.site+1),16,MUTED,true,true)
	txt(Vector2(x+map_w*.5,y+95),TAGS[game.site],23,PAPER,true,true)
	for j in 2:
		var r=Rect2(x+map_w+10+j*m,y+14,m-10,118)
		var key=["craft","target"][j]
		buttons[key]=r
		panel(r,Color("33485a") if held.has(key) else Color("20303e"),EDGE)
		txt(r.position+Vector2(16,39),["МОДЕЛЬ","ЦЕЛЬ"][j],16,MUTED,true)
		txt(r.end-Vector2(25,75),"›",28,ORANGE,true,true)
		txt(r.get_center()+Vector2(0,27),NAMES[game.model] if j==0 else "Объект 0"+str(d.target+1),22,AQUA,true,true)
	var end_x=x+map_w+2*m+10
	var trigger=Rect2(end_x,y+14,right-end_x-2,118)
	btn("go",trigger,"ПУСК",true,31)
	for j in range(5): draw_line(trigger.position+Vector2(13+j*10,12),trigger.position+Vector2(7+j*10,22),INK,4)

func _cinema():
	var d=game.director
	_target_strip()
	btn("pause",Rect2(right-130,24,130,68),"Пауза",false,21)
	panel(Rect2(left,23,201,72),Color("0b1821ed"))
	txt(Vector2(left+18,51),"ПОВТОР" if d.repeats else "СИМУЛЯТОР",16,AQUA,true)
	txt(Vector2(left+18,79),NAMES[game.model],21,PAPER,true)
	if not d.fired:
		var t=d.COUNT-d.timed
		var p=Vector2(w*.5,h*.45)
		draw_circle(p,57,Color("112130e1"))
		draw_arc(p,55,-PI/2,-PI/2+TAU*t/d.COUNT,64,ORANGE,6,true)
		txt(p+Vector2(0,18),str(ceili(t)),51,PAPER,true,true)
		txt(Vector2(w*.5,h-78),"АВТОМАТИЧЕСКИЙ ПУСК",23,PAPER,true,true)
		return
	if d.actual==4 and d.progress<.94: _mark(d.marker)
	var shot=d.SHOTS[d.shot]
	btn("shot",Rect2(left,h-110,250,81),"Камера   /   "+shot,false,21)
	btn("slow",Rect2(right-191,h-110,191,81),"Слоу-мо",game.slow,22)
	var bar=Rect2(left+285,h-60,w-left*2-509,6)
	draw_rect(bar,Color("152330df"))
	draw_rect(Rect2(bar.position,Vector2(bar.size.x*d.progress,6)),AQUA)
	panel(Rect2(bar.get_center().x-122,h-113,244,42),Color("101923dd"),Color.TRANSPARENT,8)
	txt(Vector2(bar.get_center().x,h-85),"ЗАМЕДЛЕНИЕ" if d.progress>.86 else "%03d км/ч   ·   %02d%%"%[game.speed*3.6,d.progress*100],19,PAPER,true,true)

func _aftermath():
	var d=game.director
	panel(Rect2(left,24,266,70),Color("0a1620e4"),EDGE)
	txt(Vector2(left+18,53),game.district.last_event.to_upper()+"    /    0"+str(d.target+1),17,AQUA,true)
	txt(Vector2(left+18,80),d.SETS[game.site][d.target],20,PAPER,true)
	btn("post",Rect2(right-224,24,224,70),"Вид   /   "+d.CUTS[d.after],false,21)
	var slot=(right-left-30.)/4.
	for i in 4:
		btn(["atlas","sim","repeat","go"][i],Rect2(left+i*(slot+10),h-100,slot,74),["Карты","В кабину","Повтор","Ещё пуск"][i],i==3,21)

func _switch(x,y,width):
	btn("fighters",Rect2(x,y,width,58),"")
	var col=Color("69e5cf") if game.fighters else MUTED
	txt(Vector2(x+19,y+36),"Истребители",21,PAPER,true)
	panel(Rect2(x+width-77,y+14,58,30),col,Color.TRANSPARENT,15)
	draw_circle(Vector2(x+width-(34 if game.fighters else 62),y+29),11,INK,true,-1.,true)

func _district_title():
	return "Район   /   "+Frontier.NAMES[game.site][game.sector]+"   ›"

func _sectors():
	draw_rect(Rect2(0,0,w,h),Color("061422b7"))
	var x=w*.5-437.
	var y=h*.5-247.
	panel(Rect2(x,y,874,494),Color("10202bf8"),EDGE,22)
	txt(Vector2(x+29,y+55),TAGS[game.site]+"   /   Районы",31,PAPER,true)
	btn("sectors",Rect2(x+696,y+18,148,55),"Назад",false,20)
	txt(Vector2(x+525,y+50),"Открыто   %d / 9"%game.found_count(),21,Color("79edd4"),true,true)
	var headings=["Центр","Север","Северо-восток","Восток","Юго-восток","Юг","Юго-запад","Запад","Северо-запад"]
	for i in 9:
		var offset=Vector2(Frontier.DIRS[i])
		var p=Vector2(x+437,y+256)+offset*Vector2(276,112)
		var r=Rect2(p-Vector2(132,50),Vector2(264,100))
		buttons["zone"+str(i)]=r
		var sel=game.sector==i
		panel(r,Color("3c3628") if sel else PANEL,ORANGE if sel else EDGE,12)
		if game.visits[game.site]&(1<<i): draw_circle(p+Vector2(111,-29),6.,Color("79edd4"),true,-1.,true)
		txt(p+Vector2(0,-12),headings[i].to_upper(),15,ORANGE if sel else MUTED,true,true)
		txt(p+Vector2(0,22),Frontier.NAMES[game.site][i],21,PAPER,true,true)
	txt(Vector2(x+437,y+462),"Подлети или подойди к центру каждого района, чтобы открыть все девять",18,MUTED,false,true)

func _map_cell(pos):
	var base=Vector2(left+42,148)
	panel(Rect2(base-Vector2(42,42),Vector2(84,84)),Color("0d1925ce"),EDGE,12)
	for i in 9:
		var p=base+Vector2(Frontier.DIRS[i])*23.
		draw_rect(Rect2(p-Vector2(10,10),Vector2(20,20)),Color("865d32") if i==Frontier.sector(pos) else Color("374653"))
		if game.visits[game.site]&(1<<i): draw_circle(p,3.,Color("79edd4"),true,-1.,true)
	if game.badge_time>0.:
		var count=game.found_count()
		var title="Карта исследована!" if count==9 else Frontier.NAMES[game.site][game.discovered]
		panel(Rect2(left+93,116,302,63),Color("0a1a28e6"),EDGE)
		txt(Vector2(left+112,156),title+"   ·   %d / 9"%count,20,Color("79edd4"),true)
	var centre=base+Vector2(pos.x,pos.z)*23./Frontier.GAP
	var heading=-game.camera.basis.z
	var f=Vector2(heading.x,heading.z).normalized()
	draw_colored_polygon(PackedVector2Array([centre+f*10.,centre-f*6.+f.orthogonal()*5.,centre-f*6.-f.orthogonal()*5.]),PAPER)

func _mark_actors():
	var a=game.arcade
	for actor in a.actors:
		if not a.can_play(actor): continue
		var p=game.camera.unproject_position(actor.node.position)
		if not Rect2(-20,-20,w+40,h+40).has_point(p): continue
		var tint=Color("ff765c") if actor.air else Color("ffe292")
		var d=game.camera.position.distance_to(actor.node.position)
		var radius=clampf(h*3.75/maxf(1.,d)/tan(deg_to_rad(game.camera.fov)*.5),39.,w*.19)
		var height=radius*(.47 if actor.air else .32)
		for s in [-1,1]:
			for t in [-1,1]:
				var c=p+Vector2(radius*s,height*t)
				var line=PackedVector2Array([c-Vector2(12*s,0),c,c-Vector2(0,10*t)])
				draw_polyline(line,Color("101c29aa"),5,true)
				draw_polyline(line,tint,2.4,true)
		if a.flying and actor.air and p.y-height>120.:
			var gap=game.plane.position.distance_to(actor.node.position)
			panel(Rect2(p.x-43,p.y-height-40,86,27),Color("0c1926db"))
			txt(Vector2(p.x,p.y-height-20),"%d м"%roundi(gap),17,PAPER,true,true)
		if actor.life>1:
			for s in [-1,1]: draw_rect(Rect2(p+Vector2(s*10-8,-height-9),Vector2(16,5)),tint)
	for shot in a.tracks:
		var f=shot.age/.23
		var col=Color("fce492") if shot.hit else Color("f76348")
		col.a=1.-f
		draw_arc(shot.point,18.+f*49.,.0,TAU,36,col,4.,true)
		if not shot.hit:
			for s in [-1,1]:
				var v=Vector2(s*9,9)
				draw_line(shot.point-v,shot.point+v,col,3.,true)
	if a.elapsed-a.last_hit<.82:
		var p=a.score_point-Vector2(0,44+78*(a.elapsed-a.last_hit))
		txt(p+Vector2(2,3),"+"+str(a.points),34,INK,true,true)
		txt(p,"+"+str(a.points),34,ORANGE,true,true)

func _score(x,y):
	var a=game.arcade
	panel(Rect2(x,y,280,71),Color("0a1a28e6"),EDGE,12)
	txt(Vector2(x+19,y+36),"%06d"%a.score,29,PAPER,true)
	txt(Vector2(x+248,y+34),"×%d"%maxi(a.chain,1),24,AQUA,true,true)
	for j in 6:
		var r=Rect2(x+18+j*41,y+50,37,8)
		draw_rect(r,EDGE)
		r.size.x*=clampf(a.charge-j,0.,1.)
		draw_rect(r,Color("6fe8ce"))

func _arcade():
	var a=game.arcade
	if a.over:
		draw_rect(Rect2(0,0,w,h),Color("08131f87"))
		var p=Vector2(w*.5,h*.5)
		panel(Rect2(p-Vector2(375,216),Vector2(750,432)),Color("0c1a26f6"),EDGE,25)
		txt(p+Vector2(0,-157),"НОВЫЙ РЕКОРД" if a.broken_record else "РАУНД ЗАВЕРШЁН",24,ORANGE,true,true)
		txt(p+Vector2(0,-66),"%06d"%a.score,73,PAPER,true,true)
		txt(p+Vector2(0,-17),"Рекорд карты   %d    /    Волна  %02d    /    Серия  ×%d"%[a.best,a.wave,a.peak],20,MUTED,true,true)
		txt(p+Vector2(0,55),"Истребители   %d      Автобусы   %d      Промахи   %d"%[a.jets,a.buses,a.misses],22,PAPER,true,true)
		btn("atlas",Rect2(p+Vector2(-342,104),Vector2(333,80)),"К картам",false,23)
		btn("arena",Rect2(p+Vector2(9,104),Vector2(333,80)),"Ещё раунд",true,23)
		return
	_mark_actors()
	_score(left,22)
	panel(Rect2(w*.5-147,22,294,71),Color("0a1a28e6"),EDGE)
	var remain=ceili(a.LENGTH-a.elapsed)
	txt(Vector2(w*.5-124,66),"ВОЛНА  %02d"%a.wave,20,MUTED,true)
	txt(Vector2(w*.5+63,68),"%02d:%02d"%[int(remain/60.),remain%60],29,ORANGE if remain<10 else PAPER,true,true)
	btn("atlas",Rect2(right-288,22,137,71),"Карты",false,21)
	btn("pause",Rect2(right-138,22,138,71),"Пауза",false,21)
	if a.elapsed-a.switch_time<1.24 or a.elapsed<4.2:
		var help=a.notice if a.wave>1 or a.refill>0. else ("Касайся истребителей и пустых автобусов" if game.fighters else "Касайся пустых автобусов на площадке")
		panel(Rect2(w*.5-286,h-61,572,45),Color("0b182ae3"))
		txt(Vector2(w*.5,h-33),help,20,PAPER,true,true)
