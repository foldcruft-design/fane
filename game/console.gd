extends Control
## Canvas units are independent of device resolution. All hit regions come from the drawing.
const INK = Color("0d1925")
const PANEL = Color("152839")
const EDGE = Color("375064")
const PAPER = Color("eff6f6")
const MUTED = Color("a6c1ca")
const AQUA = Color("62edda")
const ORANGE = Color("ff602f")
const SUN = Color("ffc772")
const NAMES = ["ИСКРА","ПОЛЮС","ШМЕЛЬ"]
const TIMES = ["День","Закат","Ночь"]
var game
var held := {}
var buttons := {}
var contacts := {}
var stick = Vector2.ZERO
var joy_id := -99
var orbit_id := -99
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
	game.aim = Vector2.ZERO
	game.fast = false
	game.slow = false

func _gesture(id: int,p: Vector2, down: bool):
	if not down:
		if id==joy_id:
			joy_id = -99
			game.aim = Vector2.ZERO
		if id==orbit_id: orbit_id = -99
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
	if game.phase==game.Phase.FLIGHT and p.x<w*.51 and p.y>h*.25 and joy_id == -99:
		joy_id = id
		stick = p.clamp(Vector2(left+83,h*.36),Vector2(w*.48,h-95))
		game.aim = ((p-stick)/88).limit_length()
	elif game.phase==game.Phase.DECK:
		orbit_id = id

func _drag(id: int,p: Vector2,relative: Vector2):
	if id==joy_id: game.aim = ((p-stick)/88).limit_length()
	if id==orbit_id: game.orbit += relative.x*.009

func _input(e):
	if e is InputEventScreenTouch:
		_gesture(e.index,e.position,e.pressed and not e.canceled)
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
		"time": game.lighting.arrange((game.lighting.style+1)%3)
		"map": game.load_site(1-game.site)
		"cam": game.view = (game.view+1)%3
		"sense": game.sensitivity = (game.sensitivity+1)%3
		"invert": game.invert = not game.invert
		"quality":
			game.high = not game.high
			game.apply_quality()
		"0","1","2": game.select(int(k))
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
	panel(r,c,Color("ff9460") if hi else EDGE,14)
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
	# Dark windshield uprights, lit edge, rivets and a stepped instrument console.
	for side in [0,1]:
		var edge = 0 if side==0 else w
		var s = 1 if side==0 else -1
		polygon([[edge,0],[edge+s*155,0],[edge+s*105,86],[edge+s*23,h*.6],[edge+s*52,h],[edge,h]],INK)
		draw_line(Vector2(edge+s*109,82),Vector2(edge+s*24,h*.6),EDGE,8,true)
		draw_line(Vector2(edge+s*110,85),Vector2(edge+s*84,186),SUN,3,true)
		for y in [118,147,176]:
			draw_circle(Vector2(edge+s*(102-y*.24),y),4,EDGE)
	polygon([[0,0],[w,0],[w,47],[w-115,92],[w-410,92],[w-445,66],[429,66],[395,92],[63,92],[0,59]],INK)
	draw_line(Vector2(433,66),Vector2(w-448,66),EDGE,3)
	var l = left+29
	polygon([[l,62],[l+20,19],[l+40,62],[l+20,50]],ORANGE)
	txt(Vector2(l+55,58),"IMPACT",39,PAPER,true)
	txt(Vector2(l+215,56),"С Е В Е Р",17,AQUA,true)
	for j in range(-9,10):
		var x = w*.5+j*18
		draw_line(Vector2(x,21),Vector2(x,37 if j%3==0 else 29),MUTED,2)
	polygon([[w*.5,37],[w*.5-7,50],[w*.5+7,50]],ORANGE)
	btn("time",Rect2(right-350,12,135,63),TIMES[game.lighting.style],false,22)
	btn("setup",Rect2(right-203,12,187,63),"Настройки",false,22)
	panel(Rect2(left+60,135,320,170),Color("0c1a29ea"),Color("54829899"),13)
	draw_rect(Rect2(left+60,158,5,75),ORANGE)
	txt(Vector2(left+85,174),"СЕРИЯ   /   0"+str(game.model+1),19,AQUA,true)
	txt(Vector2(left+82,240),NAMES[game.model],55,PAPER,true)
	txt(Vector2(left+86,280),game.plane.TYPES[game.model],19,MUTED,true)
	var y = h-159
	polygon([[0,y-54],[w*.21,y-54],[w*.26,y-11],[w*.74,y-11],[w*.79,y-54],[w,y-54],[w,h],[0,h]],INK)
	draw_line(Vector2(w*.26,y-11),Vector2(w*.74,y-11),EDGE,3)
	draw_circle(Vector2(left+20,y-25),6,AQUA)
	txt(Vector2(left+39,y-18),"СВОБОДНЫЙ ПОЛЁТ",17,PAPER,true)
	txt(Vector2(right-220,y-18),"СЕКЦИИ    %03d / %03d"%[game.district.broken,game.district.sections.size()],17,MUTED,true)
	var space = right-left
	var slot = (space*.47-20)/3
	for i in 3:
		var r = Rect2(left+i*(slot+10),y+11,slot,113)
		buttons[str(i)] = r
		var selected = i==game.model
		panel(r,Color("173c47") if selected else PANEL,AQUA if selected else EDGE,14)
		var c = r.get_center()
		_glyph(c+Vector2(0,-17),i,AQUA if selected else MUTED)
		txt(c+Vector2(0,35),NAMES[i],20,AQUA if selected else PAPER,true,true)
	var area = Rect2(left+space*.47+15,y+11,space*.262-25,113)
	buttons["map"] = area
	panel(area,PANEL.lightened(.07 if held.has("map") else .0),EDGE,14)
	txt(area.position+Vector2(23,39),"СМЕНИТЬ КАРТУ",16,MUTED,true)
	txt(area.position+Vector2(22,81),["Фьорд","Верфь"][game.site],30,PAPER,true)
	var m = area.end-Vector2(34,54)
	draw_polyline(PackedVector2Array([m+Vector2(-7,-12),m+Vector2(5,0),m+Vector2(-7,12)]),AQUA,4,true)
	var launch = Rect2(left+space*.74,y+11,space*.26,113)
	btn("launch",launch,"ПУСК",true,36)
	var a = launch.end-Vector2(39,46)
	for j in 2:
		var x = a.x+j*10
		draw_polyline(PackedVector2Array([Vector2(x-8,a.y-23),Vector2(x+2,a.y-11),Vector2(x-8,a.y+1)]),INK,4,true)

func _glyph(c: Vector2,i: int,color: Color):
	if i==2:
		for s in [-1,1]:
			for t in [-1,1]:
				var p = c+Vector2(19*s,13*t)
				draw_line(c,p,color,5,true)
				draw_arc(p,10,0,TAU,24,color,3,true)
		draw_circle(c,9,color)
	else:
		var d = 31 if i==1 else 18
		polygon([[c.x,c.y-28],[c.x+6,c.y-15],[c.x+7,c.y-6],[c.x+d,c.y+11],[c.x+d,c.y+16],[c.x+6,c.y+9],[c.x+8,c.y+23],[c.x-8,c.y+23],[c.x-6,c.y+9],[c.x-d,c.y+16],[c.x-d,c.y+11],[c.x-7,c.y-6],[c.x-6,c.y-15]],color)

func _flight():
	panel(Rect2(left,23,262,74),Color("0d1925ec"),EDGE)
	txt(Vector2(left+22,53),NAMES[game.model],20,AQUA,true)
	txt(Vector2(left+22,80),"%04d м     %03d км/ч"%[game.distance,game.speed*3.6],19,PAPER,true)
	btn("cam",Rect2(right-259,23,159,74),["Сзади","От кабины","Обзор"][game.view],false,21)
	var pause = Rect2(right-86,23,86,74)
	btn("pause",pause,"")
	for i in [-1,1]:
		draw_rect(Rect2(pause.get_center()+Vector2(i*8-4,-14),Vector2(8,28)),PAPER)
	var mid = Vector2(w*.5,h*.5)
	var tick = Vector2(1,0).rotated(game.roll*.23)
	for s in [-1,1]:
		draw_line(mid+tick*74*s,mid+tick*103*s,Color("d4fff2c0"),2,true)
	if joy_id==-99: stick = Vector2(left+151,h-151)
	draw_circle(stick,104,Color("091b2b87"))
	draw_arc(stick,104,0,TAU,64,Color("e4ffffa0"),3,true)
	for j in 4:
		var v = Vector2.RIGHT.rotated(j*PI*.5)
		draw_line(stick+v*80,stick+v*95,AQUA,4,true)
	draw_circle(stick+game.aim*86,44,Color("b8e3edcc"))
	draw_arc(stick+game.aim*86,44,0,TAU,36,PAPER,2,true)
	btn("slow",Rect2(right-344,h-148,150,106),"Время ×0,38",game.slow,20)
	btn("boost",Rect2(right-180,h-177,180,135),"ФОРСАЖ",true,24)
	panel(Rect2(w*.5-108,h-78,216,54),Color("0d1925cb"))
	txt(Vector2(w*.5,h-42),"ВЫСОТА   %03d м"%game.plane.position.y,20,PAPER,true,true)
	if maxf(absf(game.plane.position.x),absf(game.plane.position.z))>525 or game.plane.position.y>305:
		panel(Rect2(w*.5-208,110,416,58),INK)
		txt(Vector2(w*.5,148),"Край карты. Поверни обратно",22,SUN,true,true)

func _results():
	var y = h-136
	panel(Rect2(left,y,right-left,112),Color("0d1925f5"),EDGE,16)
	txt(Vector2(left+26,y+44),"ПРОЛЁТ   %d м"%game.distance,21,AQUA,true)
	txt(Vector2(left+26,y+84),"Секций разрушено   %d"%game.last_break,25,PAPER,true)
	btn("replay",Rect2(right-633,y+16,182,80),"Повтор")
	btn("deck",Rect2(right-437,y+16,182,80),"В кабину")
	btn("launch",Rect2(right-241,y+16,224,80),"Ещё полёт",true)

func _options():
	var pause = game.phase==game.Phase.PAUSED
	var x = w*.5 - 317
	var y = h*.5 - 313
	draw_rect(Rect2(0,0,w,h),Color("04111dcc"))
	panel(Rect2(x,y,634,626),INK,EDGE,20)
	txt(Vector2(x+34,y+65),"Пауза" if pause else "Настройки",36,PAPER,true)
	var options = [["sense","Чувствительность",["Мягкая","Обычная","Высокая"][game.sensitivity]],["invert","Инверсия по вертикали","Да" if game.invert else "Нет"],["quality","Графика","Высокая" if game.high else "Экономная"],["cam","Камера",["Сзади","От кабины","Обзор"][game.view]]]
	for i in options.size():
		var a = options[i]
		var t = y+94+i*88
		txt(Vector2(x+34,t+43),a[1],23,PAPER)
		btn(a[0],Rect2(x+362,t,242,70),a[2],false,22)
	txt(Vector2(x+34,y+472),"Слева — поворот и высота. Справа — ускорение.",20,MUTED)
	btn("deck" if pause else "restore",Rect2(x+32,y+510,275,84),"В кабину" if pause else "Восстановить карту",false,21)
	btn("pause",Rect2(x+324,y+510,280,84),"Продолжить" if pause else "Готово",true,24)
