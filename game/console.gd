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
const TIMES = ["День","Закат","Ночь"]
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
		if id==orbit_id: orbit_id = -99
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
	if game.phase==game.Phase.FLIGHT and (w-p.x if game.left_hand else p.x)<w*.51 and p.y>h*.25 and joy_id == -99:
		joy_id = id
		touch_origin=p
		stick = p.clamp(Vector2(left+76,h*.32),Vector2(right-76,h-85))
		game.aim = Vector2.ZERO
	elif game.phase==game.Phase.DECK or (game.phase==game.Phase.IMPACT and not game.replay):
		orbit_id = id
	elif game.phase==game.Phase.FLIGHT and look_id==-99:
		look_id = id

func _drag(id: int,p: Vector2,relative: Vector2):
	if id==joy_id:
		# Let the base follow a long swipe so a short reverse movement releases the turn.
		touch_origin = p-(p-touch_origin).limit_length(94)
		stick=touch_origin.clamp(Vector2(left+76,h*.32),Vector2(right-76,h-85))
		game.aim = ((p-touch_origin)/94).limit_length()
	if id==look_id:
		game.look_goal = (game.look_goal-relative*.0055).clamp(Vector2(-2.2,-.54),Vector2(2.2,.65))
	if id==orbit_id and game.phase==game.Phase.IMPACT:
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
	match k:
		"launch": game.launch()
		"pause": game.toggle_pause()
		"deck": game.deck()
		"setup":
			game.phase = game.Phase.SETUP
			release_all()
		"restore":
			game.district.restore()
			game.deck()
		"replay":
			game.replay = true
			game.playback = 0
		"time": game.set_light((game.lighting.style+1)%3)
		"map": game.load_site((game.site+1)%3)
		"left": game.left_hand = not game.left_hand
		"shake": game.shake = not game.shake
		"assist": game.assist = not game.assist
		"cam": game.view = (game.view+1)%3
		"sense": game.sensitivity = (game.sensitivity+1)%3
		"invert": game.invert = not game.invert
		"quality":
			game.high = not game.high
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
		game.Phase.DECK: _deck()
		game.Phase.FLIGHT: _flight()
		game.Phase.PAUSED,game.Phase.SETUP: _options()
		game.Phase.IMPACT:
			if game.replay:
				btn("pause",Rect2(right-213,33,213,74),"Закрыть повтор",false,21)
			else: _results()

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
	txt(Vector2(margin+223,53),"С Е В Е Р   /   04",16,MUTED,true)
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

func _options():
	var pause = game.phase==game.Phase.PAUSED
	var x = w*.5 - 485
	var y = h*.5 - 295
	draw_rect(Rect2(0,0,w,h),Color("04111dcc"))
	panel(Rect2(x,y,970,590),INK,EDGE,20)
	txt(Vector2(x+34,y+65),"Пауза" if pause else "Настройки",36,PAPER,true)
	var options = [["sense","Чувствительность",["Мягкая","Обычная","Высокая"][game.sensitivity]],["invert","Инверсия","Да" if game.invert else "Нет"],["assist","Выравнивание","Авто" if game.assist else "Ручное"],["left","Джойстик","Справа" if game.left_hand else "Слева"],["quality","Графика","Высокая" if game.high else "Экономная"],["cam","Камера",["Сзади","От 1-го лица","Обзор"][game.view]],["shake","Тряска камеры","Да" if game.shake else "Нет"],["time","Освещение",TIMES[game.lighting.style]]]
	for i in options.size():
		var a = options[i]
		var t = y+96+(i%4)*87
		var u = x+30+floori(i/4.)*470
		txt(Vector2(u,t+43),a[1],21,PAPER)
		btn(a[0],Rect2(u+230,t,205,70),a[2],false,21)
	btn("deck" if pause else "restore",Rect2(x+30,y+478,438,83),"В кабину" if pause else "Восстановить карту",false,23)
	btn("pause",Rect2(x+499,y+478,441,83),"Продолжить" if pause else "Готово",true,24)
