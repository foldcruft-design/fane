extends "res://district.gd"
## Separate street, airfield and farmland layouts. No real locations or navigation data.
const LOCATIONS = ["Аэродром","Город","Деревня"]
const WALL = ["a6a8a2","c0b9a2","777d82","b1886c","828f94"]
const SHINGLE = ["763932","454e51","60443c","667271","80382e"]
const BARK = "554636"
var buckets = {}

func build(id: int):
	site = id
	rng.seed = 817+id
	landscape = preload("res://geometry.gd").new()
	add_child(landscape)
	landscape.piece("water",Vector3(0,-5,0),Vector3(2500,7,2500),"366e86")
	var hills = preload("res://ridges.gd").new()
	add_child(hills)
	hills.build(site)
	match site:
		0: _airbase()
		1: _avenues()
		2: _meadow()
	_finish()
	bake()
	landscape.bake()
	for i in sections.size():
		var bounds: AABB = sections[i].bounds.grow(1)
		var lo = _cell(bounds.position)
		var hi = _cell(bounds.end)
		for x in range(lo.x,hi.x+1):
			for z in range(lo.y,hi.y+1):
				var key = Vector2i(x,z)
				if not buckets.has(key): buckets[key] = []
				buckets[key].append(i)

func _cell(p: Vector3):
	return Vector2i(floori(p.x/42),floori(p.z/42))

func sweep(a: Vector3,b: Vector3) -> Vector3:
	var nearest := Vector3.INF
	var d := INF
	var lo = _cell(a.min(b))
	var hi = _cell(a.max(b))
	for x in range(lo.x,hi.x+1):
		for z in range(lo.y,hi.y+1):
			for i in buckets.get(Vector2i(x,z),[]):
				var sec = sections[i]
				if not sec.intact: continue
				var point = sec.bounds.grow(.45).intersects_segment(a,b)
				if point!=null and a.distance_squared_to(point)<d:
					nearest = point
					d = a.distance_squared_to(point)
	return nearest

func ground(x: float,z: float,width: float,length: float,tint: String,level = .0):
	landscape.piece("ground",Vector3(x,level-1.6,z),Vector3(width,3.2,length),tint)

func _trees(x: float,z: float,r: float=1.0,pine=false):
	var p = Vector3(x,0,z)
	var g = landscape
	g.box(p+Vector3.UP*2.7*r,Vector3(.53,5.4,.53)*r,BARK)
	if pine:
		for j in 3:
			g.piece("pine",p+Vector3.UP*(4+j*2.35)*r,Vector3(5.5-j,6.45,5.5-j)*r,["263f34","354f3e","476145"][j])
	else:
		var palette = ["476534","345636","6b7939","858139","9f7735"]
		var k = rng.randi_range(0,4)
		for j in 4:
			var u = Vector3(1.43,5.2+rng.randf()*1.7,.3).rotated(Vector3.UP,j*2.1)
			if j==3: u=Vector3.UP*7.9
			g.piece("leaf",p+u*r,Vector3(4.44,4.52,4.68)*r,palette[k] if j!=3 else palette[mini(k+1,4)],Vector3(.15,j,.28))

func _post(x: float,z: float,s: int):
	var g = landscape
	var p = Vector3(x,0,z)
	g.box(p+Vector3.UP*3.4,Vector3(.21,6.8,.21),"484e4c")
	g.beam(p+Vector3.UP*6.8,p+Vector3(s*1.8,7.4,0),.17,"484e4c")
	g.box(p+Vector3(s*2.2,7.4,0),Vector3(1.6,.24,.68),DARK)
	g.piece("box+",p+Vector3(s*2.2,7.23,0),Vector3(1.4,.16,.53),"ffda96")

func _airbase():
	ground(0,-28,850,1020,"6c7450")
	ground(0,-30,274,932,"747670",.035)
	for x in [-254,-144,0,144,254]:
		var w = 42 if x==0 else 13
		ground(x,-31,w,930,"363c42",.085)
		for s in [-1,1]:
			landscape.box(Vector3(x+s*(w*.5-.4),.112,-31),Vector3(.38,.035,927),"d8d3b6")
		for n in 47:
			landscape.box(Vector3(x,.119,427-n*20),Vector3(.55,.05,9.5),BONE)
	for z in [-433,-327,-222,-115,-9,94,208,262,390]:
		ground(0,z,792,13,"444749",.15)
		for n in 51:
			landscape.box(Vector3(-375+n*15,.19,z),Vector3(8,.04,.32),"daba73")
	for z in range(-400,325,24):
		for s in [-1,1]:
			landscape.piece("box+",Vector3(s*20,.34,z),Vector3(.53,.26,1.6),"ffe2a2")
	for i in 8:
		landscape.box(Vector3((i-3.5)*3,.21,180),Vector3(1.7,.1,17),BONE)
	for s in [-1,1]:
		for i in 6:
			var z = 148-i*106
			var x = s*(90 if i%2 else 78)
			if i==1 and s<0 or i==3 and s>0:
				_tower(x,z, 7+i)
			else:
				_hangar(x,z,i+3,["746b48","4b6252","854d36"][i%3])
			if i%2: _station(s*203,z)
			else: _yard(s*205,z)
			_post(44*s,z+29,-s)
			_truck(s*43,z-14)
			if i%3==0: _radar(s*300,z)
			else: _shelter(s*298,z)
		for i in 86:
			_trees(rng.randf_range(339,410)*s,rng.randf_range(-481,432),rng.randf_range(.85,1.85),true)
		for z in range(-356,338,10):
			landscape.box(Vector3(s*321,1.05,z),Vector3(.22,2.1,10),"737767")
			landscape.box(Vector3(s*321,1.39,z+4.8),Vector3(.38,2.78,.42),"4e5649")
		_hangar(s*93,310,2,"616b52")
		_station(s*190,342)
	_hangar(0,-63,1,"997e4d")
	_radar(-20,-167)
	_tower(37,-303,8)
	_hangar(-21,-380,9,"546352")

func _truck(x,z):
	var p = Vector3(x,0,z)
	_start(p+Vector3.UP*1.75,Vector3(3.75,3.5,9.2))
	box(p+Vector3.UP*1.1,Vector3(3.3,.52,8.94),DARK)
	box(p+Vector3(0,2.45,-1.49),Vector3(3.36,2.4,5.8),"4d533b")
	box(p+Vector3(0,2.25,3),Vector3(3.4,2.28,2.81),"797751")
	box(p+Vector3(0,2.72,4.42),Vector3(3.06,1.01,.12),"273739")
	for s in [-1,1]:
		for z1 in [-2.94,-1.06,2.63]:
			piece("tube",p+Vector3(s*1.55,.72,z1),Vector3(1.44,.55,1.44),"212322",Vector3(0,0,PI*.5))
		for j in 6: box(p+Vector3(s*1.7,2.28,-4+j*.96),Vector3(.08,1.85,.074),"343d2d")

func _radar(x,z):
	var p = Vector3(x,0,z)
	var col = sections.size()
	_start(p+Vector3.UP*7,Vector3(21,14,21),col)
	piece("tube",p+Vector3.UP*7,Vector3(20,14,20),"797d77")
	for j in [1,11,13]: piece("tube",p+Vector3.UP*j,Vector3(21.3,.6,21.3),"404a40")
	_start(p+Vector3.UP*25,Vector3(24,22,24),col)
	piece("ball",p+Vector3.UP*23,Vector3.ONE*24,"b7b9ac")
	piece("ring",p+Vector3.UP*23,Vector3(24.1,1,24.1),"858f85")
	piece("box+",p+Vector3.UP*35,Vector3.ONE*.8,RED_LIGHT)

func _shelter(x,z):
	var p = Vector3(x,0,z)
	for j in 3:
		var q = p+Vector3.BACK*(j-1)*15
		_start(q+Vector3.UP*6,Vector3(39,12,15))
		box(q+Vector3.UP*5,Vector3(29,10,15),"636851")
		for s in [-1,1]:
			box(q+Vector3(15*s,5,0),Vector3(7,15,14.9),"5b633e",Vector3(0,0,s*.64))
		box(q+Vector3.UP*11,Vector3(25,2.1,15),"6b7344")
		if j==2:
			box(q+Vector3(0,4.7,7.5),Vector3(20,9,.2),"313735")
			for i in 8: box(q+Vector3(0,i+1,7.61),Vector3(19.8,.14,.15),"595e5a")

func _avenues():
	ground(-104,0,782,1016,"5d694d")
	ground(426,0,178,1016,"626d4c")
	for i in range(-4,3):
		var x = i*100
		ground(x,0,24,1010,"393e43",.11)
		for s in [-1,1]:
			ground(x+s*14,0,4,1010,"8d8a80",.2)
			for k in range(-25,25):
				var z = 20*k+9
				landscape.box(Vector3(x+s*.29,.16,z),Vector3(.19,.035,17),"e2c99a")
				landscape.box(Vector3(x+s*5.87,.16,z),Vector3(.18,.036,7),BONE)
	for k in range(-4,5):
		var z = k*100
		ground(0,z,954,19,"404249",.27)
		for j in range(-46,47):
			landscape.box(Vector3(j*10,.301,z),Vector3(5,.038,.23),BONE)
		if k%2==0:
			for s in [-1,1]:
				landscape.box(Vector3(312,1.14,z+s*9),Vector3(51,1.74,.56),"878982")
	for i in range(-4,3):
		for j in range(-5,5):
			var x = i*100 + 50
			var z = j*100 + 50
			ground(x,z,68,76,"8d8c88",.12)
			var park = (i*3+j)%7==0
			if park:
				ground(x,z,67,75,"53734a",.28)
				for k in 12:
					_trees(x+rng.randf_range(-27,27),z+rng.randf_range(-28,28),1.26)
			else:
				var floors = rng.randi_range(4,11) if absi(i)<=2 else rng.randi_range(3,6)
				if (i+j*3)%6==0: floors+=7
				if i==0 and j==2: floors=6
				_block(x+rng.randf_range(-5,6),z-8, rng.randf_range(31,53),rng.randf_range(32,46),floors, (i+j)%3==0)
				if (i-j)%3==0: _block(x,z+27,49,12,2,true)
			for s in [-1,1]:
				_post(x+s*36,z-27,-s)
				for k in 3: _trees(x+s*32,z-21+20*k,.87)
				for k in 6:
					landscape.box(Vector3(x+s*50-8.5+k*3.25,.285,z-34),Vector3(1.59,.18,4.2),"d8d1bd")
			if i==2 or i==-4:
				_block(x+165 if i==2 else x-103,z,42,40,rng.randi_range(5,15),false)
	_block(0,-153,45,38,12,false)

func _block(x: float,z: float,wid: float,dep: float,n: int,stone: bool):
	var color = WALL[rng.randi()%5]
	var column = sections.size()
	for f in n:
		var y = f*5.1+2.55
		var point = Vector3(x,y,z)
		var w0 = wid*.81 if f>=n-2 and n>=10 else wid
		var d0 = dep*.86 if f>=n-2 and n>=10 else dep
		_start(point,Vector3(w0,5.1,d0),column)
		piece("brick" if stone else "tower",point,Vector3(w0,5.03,d0),color if f>0 else "535754")
		box(point+Vector3.UP*2.39,Vector3(w0+.7,.325,d0+.62),"888c89" if f%4 else "414745")
		for s in [-1,1]:
			for t in [-1,1]:
				box(point+Vector3((w0*.5-.4)*s,0,(d0*.5-.4)*t),Vector3(1.06,5.09,1.03),"a6a496")
			if f==0:
				box(point+Vector3(0,0,s*d0*.5),Vector3(7,4.86,.19),"1c2933")
				box(point+Vector3(0,1.74,s*(d0*.5+1.23)),Vector3(12,.32,3.8),"564d48")
			elif stone:
				box(point+Vector3(0,-1.84,s*(d0*.5+.71)),Vector3(w0*.61,.32,2.4),"9d9990")
				box(point+Vector3(0,-1.04,s*(d0*.5+1.75)),Vector3(w0*.61,1.32,.19),"4b5e60")
			else:
				box(point+Vector3(s*(w0*.5+.05),0,0),Vector3(.51,5.11,2.25),"495052")
		if f==n-1:
			box(point+Vector3.UP*2.63,Vector3(w0-1,.35,d0-1),"525757")
			for s in [-1,1]:
				box(point+Vector3(5*s,4,-3),Vector3(7,3,7),"777769")
				piece("tube",point+Vector3(5*s,5.5,-3),Vector3(5,.48,5),DARK)
			if n>=10:
				box(point+Vector3(0,10,6),Vector3(.36,15,.36),TIN)
				piece("box+",point+Vector3(0,17.6,6),Vector3(.6,.81,.6),RED_LIGHT)

func _meadow():
	var g = landscape
	ground(-93,0,628,1100,"738341")
	ground(448,0,328,1100,"697e43")
	for s in [-1,1]:
		for i in range(-5,6):
			var x = s*158
			var z = i*92
			var col = ["91873e","82924c","aa8d4a","7d703e","627b3b"][rng.randi()%5]
			ground(x,z,112,81,col,.13)
			for j in 17:
				g.box(Vector3(x-52+j*6.4,.27,z),Vector3(1.44,.24,80.4),Color(col).darkened(.13).to_html(false))
			for j in 7: _trees(x-46+15*j,z+43,rng.randf_range(.68,1.12))
			if i%2==0:
				_cottage(s*68,z+10,true)
				_silo(s*86,z+16)
		for i in 145:
			var x = rng.randf_range(300,408)*s
			_trees(x,rng.randf_range(-524,526),rng.randf_range(.98,2.23),true)
		for i in 70:
			var z = -530+i*15
			_trees(s*rng.randf_range(91,100),z,rng.randf_range(.82,1.42),i%4==1)
		for z in range(-427,492,55):
			var x = s*rng.randf_range(26,39)
			_cottage(x,z,false)
			for j in 5:
				_trees(x-.6*s+rng.randf_range(-10,10),z+18+rng.randf_range(-2,3),rng.randf_range(.78,1.3))
			for k in range(-6,7):
				if absi(k)<2: continue
				g.box(Vector3(13*s,.95,z+k*3),Vector3(.24,1.92,.28),"79624a")
				for y in [.6,1.5]:
					g.box(Vector3(13*s,y,z+k*3),Vector3(.18,.23,3.03),"ae9160")
			_post(8*s,z+1,-s)
	ground(0,42,12,938,"6e6252",.18)
	for s in [-1,1]:
		ground(3.9*s,42,1.65,937,"8d7e61",.204)
		ground(s*51,0,6,1044,"83765e",.21)
	for z in [-288,94,367]:
		ground(0,z,762,7,"93816a",.315)
		for s in [-1,1]:
			g.box(Vector3(253,.95,z+s*3.45),Vector3(65,1.29,.35),"795e44")
	_cottage(0,-90,true)
	_silo(14,-95)

func _silo(x,z):
	var col = sections.size()
	for i in 3:
		var q = Vector3(x,3+i*6,z)
		_start(q,Vector3(10,6,10),col)
		piece("tube",q,Vector3(10,6,10),"a29e8d")
		for s in [-2,0,2]:
			piece("tube",q+Vector3.UP*s,Vector3(10.27,.14,10.27),"615e55")
		if i==2: piece("cone",q+Vector3.UP*4,Vector3(10.8,3,10.8),"655049")

func _cottage(x,z,barn):
	var col = sections.size()
	var width = 21 if barn else 16
	var depth = 22 if barn else 14
	var peak = 12.6 if barn else 7.7
	var base = Vector3(x,peak*.5,z)
	var wall = "824638" if barn else ["c6b190","aea391","987557","c9c4ac"][rng.randi()%4]
	var roof = SHINGLE[rng.randi()%SHINGLE.size()]
	_start(base,Vector3(width,peak,depth),col)
	piece("stone",base,Vector3(width,peak,depth),wall)
	box(Vector3(x,.51,z),Vector3(width+.6,.98,depth+1),"666456")
	for s in [-1,1]:
		for t in [-1,1]:
			box(base+Vector3(s*width*.5,0,t*depth*.5),Vector3(.45,peak,.45),"d5c6a9")
		if barn:
			box(base+Vector3(0,-1,s*depth*.5),Vector3(10,10,.26),"4e3931")
			for k in [-1,1]:
				beam(Vector3(x+k*4.86,1,z+s*(depth*.5+.19)),Vector3(x-k*4.86,10,z+s*(depth*.5+.19)),.29,"ae9c80")
		else:
			box(Vector3(x,1.94,z+s*depth*.5),Vector3(2.46,3.84,.32),"463b31")
			for q in [-1,1]:
				for y in [2.78,5.86]:
					var win = Vector3(x+s*width*.5,y,z+q*3.55)
					box(win,Vector3(.48,2.55,2.76),"ddd3b7")
					box(win,Vector3(.56,2.14,2.36),GLASS)
					box(win,Vector3(.59,2.14,.12),BONE)
					box(Vector3(x+q*4.8,y,z+s*depth*.5),Vector3(2.65,2.24,.32),"354651")
			box(Vector3(x,4.39,z+s*(depth*.5+1)),Vector3(5.52,.34,3),roof,Vector3(.18*s,0,0))
	_start(Vector3(x,peak+1.92,z),Vector3(width+.8,4.45,depth+1),col)
	for i in 9:
		box(Vector3(x,peak+.25+.56*i,z),Vector3(width*(1-i*.111),.57,depth-.08),wall)
	for s in [-1,1]:
		var rot = Vector3(0,0,-s*atan(10./width))
		box(Vector3(x+s*width*.25,peak+2.42,z),Vector3(sqrt(width*width*.25+25)+1.4,.47,depth+1.74),roof,rot)
		for j in 6:
			box(Vector3(x+s*width*.25,peak+2.61,z+(j-2.5)*depth*.18),Vector3(sqrt(width*width*.25+25)+1.3,.22,.11),"63534a",rot)
	box(Vector3(x,peak+5,z),Vector3(.4,.43,depth+1.8),"483832")
	box(Vector3(x+3.55,peak+4,z-3),Vector3(1.2,5,1.4),"735245")
