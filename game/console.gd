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
			joy_id = -99
			game.aim = Vector2.ZERO
		if id==orbit_id:
			if game.phase==game.Phase.LAB and moved<9: game.lab.pick(p)
			if game.phase==game.Phase.ATLAS and absf(p.x-press.x)>88:
				_action("region"+str(posmod(game.site+int(signf(press.x-p.x)),6)))
			orbit_id=-99
		if id==look_id:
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
	if game.phase in [game.Phase.FLIGHT,game.Phase.TOUR] and (w-p.x if game.left_hand else p.x)<w*.51 and p.y>h*.25 and joy_id == -99:
		joy_id = id
		touch_origin=p
		stick = p.clamp(Vector2(left+76,h*.32),Vector2(right-76,h-85))
		game.aim = Vector2.ZERO
	elif game.phase in [game.Phase.LAB,game.Phase.ATLAS] and orbit_id==-99:
		orbit_id=id
		press=p
		moved=0.
	elif game.phase==game.Phase.DECK or (game.phase==game.Phase.IMPACT and not game.replay):
		orbit_id = id
	elif game.phase in [game.Phase.FLIGHT,game.Phase.TOUR] and look_id==-99:
		look_id = id

func _drag(id: int,p: Vector2,relative: Vector2):
	if id==joy_id:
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
		"replay":
			game.replay = true
			game.playback = 0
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
	match game.phase:
		game.Phase.ATLAS: _atlas()
		game.Phase.TOUR: _tour()
		game.Phase.LAB: _lab()
		game.Phase.DECK: _deck()
		game.Phase.FLIGHT: _flight()
		game.Phase.PAUSED,game.Phase.SETUP: _options()
		game.Phase.IMPACT:
			if game.replay:
				btn("pause",Rect2(right-213,33,213,74),"Закрыть повтор",false,21)
			else: _results()

	if game.stats and game.phase not in [game.Phase.SETUP,game.Phase.PAUSED,game.Phase.ATLAS,game.Phase.DECK]:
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
	txt(Vector2(margin+223,53),"С Е В Е Р   /   05",16,MUTED,true)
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
	panel(Rect2(left,23,262,74),Color("0d1925ec"),EDGE)
	txt(Vector2(left+22,53),NAMES[game.model],20,AQUA,true)
	txt(Vector2(left+22,80),"%04d м     %03d км/ч"%[game.distance,game.speed*3.6],19,PAPER,true)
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
	if maxf(absf(game.plane.position.x),absf(game.plane.position.z))>525 or game.plane.position.y>305:
		panel(Rect2(w*.5-208,110,416,58),INK)
		txt(Vector2(w*.5,148),"Край карты. Поверни обратно",22,SUN,true,true)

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
	txt(logo+Vector2(218,30),"С Е В Е Р   /   05",17,PAPER,true)
	btn("time",Rect2(w-x-452,23,132,59),TIMES[game.lighting.style],false,20)
	btn("weather",Rect2(w-x-309,23,133,59),CLIMATE[game.lighting.mode],false,20)
	btn("setup",Rect2(w-x-165,23,165,59),"Настройки",false,20)
	panel(Rect2(x,y-204,192,42),Color("152633ed"),EDGE,8)
	txt(Vector2(x+19,y-175),"ЛОКАЦИЯ   0%d   /   06"%(game.site+1),17,ORANGE,true)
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
	btn("tour",Rect2(x,y+52,width*.31,60),"Прогулка",false,22)
	btn("lab",Rect2(x+width*.31+12,y+52,width*.34-24,60),"Мастерская",false,22)
	btn("deck",Rect2(x+width*.65,y+52,width*.35,60),"К полёту",true,22)

func _tour():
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
