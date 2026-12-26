extends "res://district.gd"
## Separate street, airfield and farmland layouts. No real locations or navigation data.
const LOCATIONS = ["Аэродром","Город","Пригород","Промзона","Горы","Порт"]
const WALL = ["a6a8a2","c0b9a2","777d82","b1886c","828f94"]
const SHINGLE = ["763932","454e51","60443c","667271","80382e"]
const BARK = "554636"
var buckets = {}
var top_of_world=0.
var frontier=preload("res://frontier.gd").new()

func build(id: int):
	site = id
	rng.seed = 817+id
	landscape = preload("res://geometry.gd").new()
	add_child(landscape)
	landscape.piece("water",Vector3(0,-5,0),Vector3(7450,7,7450),"366e86")
	var hills = preload("res://ridges.gd").new()
	add_child(hills)
	hills.build(site)
	match site:
		0: _airbase()
		1: _avenues()
		2: _meadow()
		3: _works()
		4: _valley()
		5: _port()
	_city_detail()
	_finish()
	_landmarks()
	_finish()
	frontier.build(self)
	_finish()
	bake_world()
	landscape.bake_world()
	for i in sections.size():
		sections[i].initial=sections[i].solid.duplicate()
		var bounds: AABB = sections[i].bounds.grow(1)
		top_of_world=maxf(top_of_world,bounds.end.y)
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
	if site==4:
		if b.y<hill_height(b.x,b.z)+.6: return b
		var bridge=AABB(Vector3(-221,40.3,57),Vector3(408,1.6,12)).intersects_segment(a,b)
		if bridge!=null:
			nearest=bridge
			d=a.distance_squared_to(bridge)
	if minf(a.y,b.y)>top_of_world: return nearest
	var lo = _cell(a.min(b))
	var hi = _cell(a.max(b))
	for x in range(lo.x,hi.x+1):
		for z in range(lo.y,hi.y+1):
			for i in buckets.get(Vector2i(x,z),[]):
				var sec = sections[i]
				if not sec.intact or minf(a.y,b.y)>sec.bounds.end.y+.46 or maxf(a.y,b.y)<sec.bounds.position.y-.46: continue
				for solid in sec.solid:
					var point = solid.grow(.45).intersects_segment(a,b)
					if point!=null and a.distance_squared_to(point)<d:
						nearest = point
						d = a.distance_squared_to(point)
	return nearest

func ground(x: float,z: float,width: float,length: float,tint: String,level = .0):
	var grassy = Color(tint).g>Color(tint).b*1.23 and width>65
	landscape.piece("sward" if grassy else "ground",Vector3(x,level-1.6,z),Vector3(width,3.2,length),tint)

func _trees(x: float,z: float,r: float=1.0,pine=false):
	var p = Vector3(x,0,z)
	var g = landscape
	g.piece("bark",p+Vector3.UP*2.7*r,Vector3(.45,5.4,.45)*r,BARK,Vector3(.022*cos(x),z,.024*sin(z)))
	if pine:
		for j in 3:
			g.piece("pine",p+Vector3.UP*(4+j*2.35)*r,Vector3(6.-j,6.45,6.-j)*r,["273c2c","364f35","4c653d"][j],Vector3(0,j+x,0))
	else:
		var palette = ["46623b","344f32","617239","77763a","907138"]
		var k = rng.randi_range(0,4)
		for j in 7:
			var u = Vector3(1.41+.82*sin(x+j*13.),4.6+rng.randf()*2.9,.33).rotated(Vector3.UP,j*2.41+x)
			if j%2==0: g.beam(p+Vector3.UP*(2.45+.53*sin(x))*r,p+u*r,.18,BARK)
			if j==3: u=Vector3.UP*7.9
			g.piece("leaf",p+u*r,Vector3(4.1,4.4+.68*sin(j+x),3.93)*r,palette[k] if j!=3 else palette[mini(k+1,4)],Vector3(.15,j,.28))

func _post(x: float,z: float,s: int):
	var g = landscape
	var p = Vector3(x,0,z)
	g.box(p+Vector3.UP*3.4,Vector3(.21,6.8,.21),"484e4c")
	g.beam(p+Vector3.UP*6.8,p+Vector3(s*1.8,7.4,0),.17,"484e4c")
	g.box(p+Vector3(s*2.2,7.4,0),Vector3(1.6,.24,.68),DARK)
	g.piece("lamp",p+Vector3(s*2.2,7.23,0),Vector3(1.4,.16,.53),"ffda96")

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
		if k%2==0:
			ground(0,z,954,19,"404249",.27)
		else:
			ground(-95,z,764,19,"404249",.27)
			ground(407,z,140,19,"404249",.27)
		for j in range(-46,47):
			if k%2 and 28<=j and j<=34: continue
			landscape.box(Vector3(j*10,.301,z),Vector3(5,.038,.23),BONE)
		if k%2==0:
			for s in [-1,1]:
				landscape.box(Vector3(312,1.14,z+s*9),Vector3(51,1.74,.56),"878982")
	for i in range(-4,3):
		for j in range(-5,5):
			var x = i*100 + 50
			var z = j*100 + 50
			ground(x,z,68,76,"8d8c88",.12)
			var park = (i*3+j)%7==0 or (i==-1 and j==1)
			if i==-1 and j==0:
				ground(x,z,67,75,"53734a",.28)
				# Keep generation of all subsequent blocks stable.
				rng.randi_range(4,11)
				for j1 in 4: rng.randf()
			elif park:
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
			if (i+j)%3!=0:
				_car(x-39,z+13,["944534","aea789","2c505a","5c6e80"][posmod(i+j*3,4)])
				_car(x-39,z+21,"cbc6b1")
			if i==2 or i==-4:
				_block(x+165 if i==2 else x-103,z,42,40,rng.randi_range(5,15),false)
	_block(0,-153,45,38,12,false)

func _block(x: float,z: float,wid: float,dep: float,n: int,stone: bool):
	# A stepped glazed spire, courtyards with loggias, a red brick mill,
	# terraced gardens, an exoskeleton tower and a horizontal arcade.
	var style = posmod(roundi(x/100.)*3+roundi(z/100.)*5+floori(x/100.),6)
	if n<=2: style=5
	if n>=12 and style==5: style=0
	if x==0: style=4
	var color = ["64919c","c3ae93","934e38","d4cfc2","40505f","7c867c"][style]
	var trim = ["a2bfbe","995e42","54372b","5a6c58","e1d3b9","ac7138"][style]
	if style==0 and stone: color="739598"
	if style==1 and x<0: color="e2d6c6"
	if style==2 and z<0: color="ac694e"
	var column = sections.size()
	for f in n:
		var y = f*5.1+2.55
		var point = Vector3(x,y,z)
		var w0 = wid
		var d0 = dep
		match style:
			0:
				var level = floorf(3.3*f/n)
				w0 *= 1.-level*.15
				d0 *= 1.-level*.11
			1:
				if f==n-1:
					w0*=.79
					d0*=.81
			2:
				if f>=n-2: d0*=.71
			3:
				var step = floorf(f/2.)
				w0 *= 1.-step*.064
				point.x+=step*wid*.026
			4:
				if f>1:
					d0*=.79
					w0*=.81
		_start(point,Vector3(w0,5.1,d0),column,column)
		var masonry = style in [1,2,3] or (stone and style==5)
		piece("brick" if masonry else "tower",point,Vector3(w0,5.09,d0),color if f>0 else "484743")
		var cap = Vector3(w0+.68,.33,d0+.65)
		if style in [1,3,5]: cap+=Vector3(2,.12,2.1)
		box(point+Vector3.UP*2.39,cap,trim if style!=2 or f%3==0 else color)
		for s in [-1,1]:
			var q = point+Vector3.BACK*s*d0*.5
			if f==0:
				piece("glass",q,Vector3(7,4.86,.19),"1c2933")
				for j in [-1,0,1]:
					box(q+Vector3(j*1.76,-.28,s*.12),Vector3(.116,4.16,.19),TIN)
				for k in [-1,1]:
					piece("lamp",q+Vector3(k*2.7,.74,s*.21),Vector3(.2,1.76,.18),"fee0a1")
				box(q+Vector3(0,1.74,s*1.23),Vector3(12,.32,3.8),trim)
				for k in [-1,1]:
					box(q+Vector3(k*4.8,-.4,2.6*s),Vector3(.32,4.2,.32),STEEL)
			match style:
				0:
					for k in [-2,-1,0,1,2]:
						box(q+Vector3.RIGHT*w0*k*.223,Vector3(.33,5.1,1.35),trim)
						box(point+Vector3(s*w0*.5,0,d0*k*.223),Vector3(1.35,5.1,.33),trim)
				1,3:
					for k in [-1,1]:
						var balc = q+Vector3(w0*.29*k,-2.16,s*1.18)
						box(balc,Vector3(w0*.32,.32,2.7),BONE)
						piece("glass",balc+Vector3(0,.82,1.14*s),Vector3(w0*.32,1.37,.18),"597481")
						box(balc+Vector3(0,1.54,1.14*s),Vector3(w0*.32,.12,.19),trim)
						for rail in [-1,0,1]:
							box(balc+Vector3(rail*w0*.155,.81,1.25*s),Vector3(.1,1.46,.1),trim)
						if style==3:
							piece("leaf",balc+Vector3(1,1.57,.49*s),Vector3(4,1.9,1.35),"62783a")
					box(point+Vector3(s*w0*.5,0,0),Vector3(1.2,5.1,d0*.29),trim)
				2:
					for k in range(-2,3):
						piece("stone",q+Vector3.RIGHT*w0*k*.235,Vector3(.92,5.1,.97),"b88568")
					box(point+Vector3(s*w0*.5,0,-.16*d0),Vector3(2.6,5.1,4.8),"864b3b")
				4:
					for k in [-1,1]:
						var t = 1 if f%2 else -1
						var center = q+Vector3(w0*.25*k,0,.58*s)
						beam(center+Vector3(-w0*.25,2.55*t*k,0),center+Vector3(w0*.25,-2.55*t*k,0),.56,trim)
						box(point+Vector3(s*w0*.5,0,k*d0*.48),Vector3(1.36,5.1,1.36),trim)
				5:
					for k in 6:
						box(q+Vector3((k-2.5)*w0/6.,1.61,s*1.73),Vector3(w0/6.,.41,3.6),trim if k%2 else BONE,Vector3(.13*s,0,0))
		if f==n-1:
			var roof = point+Vector3.UP*2.66
			piece("zinc",roof,Vector3(w0-.6,.33,d0-.6),"4c5150")
			match style:
				0,4:
					box(roof+Vector3.UP*1.8,Vector3(w0*.62,3.4,d0*.64),STEEL)
					for k in [-1,1]:
						box(roof+Vector3(k*2,8,0),Vector3(.39,15,.39),TIN)
						piece("box+",roof+Vector3(k*2,15.6,0),Vector3(.64,.83,.64),RED_LIGHT)
				1:
					for k in [-1,1]:
						var a = atan(8./d0)
						piece("zinc",roof+Vector3(0,2,d0*.25*k),Vector3(w0+1,.6,d0*.5/cos(a)+1),"574742",Vector3(a*k,0,0))
				2:
					for k in [-1,1]:
						var chimney = roof+Vector3(k*w0*.37,7,0)
						piece("tube",chimney,Vector3(3.2,14,3.2),"783e35")
						piece("tube",chimney+Vector3.UP*5,Vector3(3.23,1.66,3.23),"d4b69c")
				3:
					for k in 6:
						piece("leaf",roof+Vector3((k-2.5)*3.,1,1),Vector3(4,3.2,3.7),"475d34")
				5:
					for k in [-1,1]:
						box(roof+Vector3(k*8,.75,0),Vector3(7,1.5,4.2),TIN)
						piece("tube",roof+Vector3(k*8,1.62,0),Vector3(3,.25,3),DARK)

func _car(x,z,tint):
	var q = Vector3(x,.96,z)
	var g = landscape
	g.box(q,Vector3(2.51,.94,5.41),tint)
	g.box(q+Vector3.UP*.74,Vector3(2.35,.86,3.22),"263843")
	g.box(q+Vector3.UP*1.2,Vector3(2.41,.2,3.12),tint)
	for s in [-1,1]:
		for t in [-1,1]:
			g.piece("tube",q+Vector3(s*1.22,-.28,t*1.69),Vector3(.96,.29,.96),DARK,Vector3(0,0,PI*.5))
			g.box(q+Vector3(s*.82,.13,2.71*t),Vector3(.59,.29,.08),BONE if t>0 else "cd3324")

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
		for pz in [-265,42,274]:
			_windmill(s*74,pz)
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
	var style = posmod(roundi(z/55.)+signi(int(x)),4)
	var width = 21 if barn else [15,18,16,19][style]
	var depth = 22 if barn else [12,16,19,15][style]
	var peak = 12.6 if barn else [7.7,5.1,8.4,6.6][style]
	var base = Vector3(x,peak*.5,z)
	var wall = "824638" if barn else ["c6b190","aea391","987557","c9c4ac"][rng.randi()%4]
	var roof = SHINGLE[rng.randi()%SHINGLE.size()]
	_start(base,Vector3(width,peak,depth),col,col if barn else -1)
	if barn: sections[active].barn=true
	piece("bark",base,Vector3(width,peak,depth),wall)
	var frame = "d9c9b0" if barn else "eddfc5"
	for t in [-1,1]:
		var sill=Vector3(x,peak-.19,z+t*(depth*.5+.09))
		box(sill,Vector3(width+.22,.31,.32),frame)
		for j in [-1,1]:
			var gutter=Vector3(x+j*(width*.5+.2),peak*.5,z+t*(depth*.5-1.))
			piece("tube",gutter,Vector3(.21,peak,.21),"635e54")
			if barn:
				for k in (5 if t>0 else 0):
					var pos=Vector3(x+j*(width*.5+.08),peak*.5,z+(k-2)*4.48)
					box(pos,Vector3(.19,peak,.21),"b68362")
					var window=pos+Vector3(j*.12,2.4,1.93)
					box(window,Vector3(.22,2.58,2.45),frame)
					piece("glass",window+Vector3.RIGHT*j*.12,Vector3(.1,2.24,2.13),"364552")
					box(window+Vector3.RIGHT*j*.19,Vector3(.08,2.21,.097),frame)
					box(window+Vector3.RIGHT*j*.19,Vector3(.08,.123,2.12),frame)
				var door=Vector3(x+j*2.56,5.47,z+t*(depth*.5+.21))
				piece("bark",door,Vector3(5.03,9.23,.14),"583127")
				for k in [-1,1]:
					box(door+Vector3(2.46*k,0,.1*t),Vector3(.18,9.38,.22),frame)
					box(door+Vector3(0,4.52*k,.1*t),Vector3(5.11,.22,.21),frame)
					box(door+Vector3(2.04*j,k*3.81,.28*t),Vector3(.92,.19,.15),DARK)
				beam(door+Vector3(j*2.41,4.44,.14*t),door+Vector3(-j*2.41,-4.44,.14*t),.21,frame)
			else:
				for y in ([2.78,5.86] if peak>7. else [2.73]):
					var q=Vector3(x+j*4.8,y,z+t*(depth*.5+.18))
					piece("glass",q,Vector3(2.55,2.14,.09),"3c6170")
					for m in [-1,1]:
						box(q+Vector3(0,m*1.14,0),Vector3(3.21,.17,.48),frame)
						box(q+Vector3(1.59*m,0,0),Vector3(.53,2.14,.18),roof)
					box(q+Vector3(0,0,t*.08),Vector3(.11,2.14,.11),frame)
					box(q+Vector3(0,.18,t*.08),Vector3(2.6,.096,.11),frame)
	box(Vector3(x,.51,z),Vector3(width+.6,.98,depth+1),"666456")
	for s in [-1,1]:
		for t in [-1,1]:
			box(base+Vector3(s*width*.5,0,t*depth*.5),Vector3(.45,peak,.45),"d5c6a9")
		if not barn:
			box(Vector3(x,1.94,z+s*depth*.5),Vector3(2.46,3.84,.32),"463b31")
			for q in [-1,1]:
				for y in ([2.78,5.86] if peak>7. else [2.73]):
					var win = Vector3(x+s*width*.5,y,z+q*3.55)
					box(win,Vector3(.48,2.55,2.76),"ddd3b7")
					box(win,Vector3(.56,2.14,2.36),GLASS)
					box(win,Vector3(.59,2.14,.12),BONE)
					box(Vector3(x+q*4.8,y,z+s*depth*.5),Vector3(2.65,2.24,.32),"354651")
			box(Vector3(x,4.39,z+s*(depth*.5+1)),Vector3(5.52,.34,3),roof,Vector3(.18*s,0,0))
	if not barn:
		for k in [-1,1]:
			var porch = Vector3(x+k*width*.5,0,z)
			if style==1:
				piece("bark",porch+Vector3(k*1.3,.42,0),Vector3(3.3,.8,depth*.85),"a37855")
				for j in [-1,0,1]:
					box(porch+Vector3(k*2.68,2.21,j*5),Vector3(.34,4.2,.34),BONE)
				piece("zinc",porch+Vector3(k*1.4,4.44,0),Vector3(3.96,.28,depth*.91),roof,Vector3(0,0,-k*.21))
			elif style==2:
				box(porch+Vector3(k*.43,5.51,0),Vector3(1.63,.24,10.02),BONE)
				for j in range(-4,5): box(porch+Vector3(k*1.12,6.14,j),Vector3(.09,1.24,.11),BONE)
				box(porch+Vector3(k*1.12,6.71,0),Vector3(.12,.15,9),BONE)
			elif style==3:
				piece("stone",porch+Vector3(0,2.72,0),Vector3(2.28,5.44,3.3),"995540")
	_start(Vector3(x,peak+1.92,z),Vector3(width+.8,4.45,depth+1),col,col if barn else -1)
	if barn: sections[active].barn=true
	piece("gable",Vector3(x,peak+2.5,z),Vector3(width,5.,depth),wall)
	for s in [-1,1]:
		var rot = Vector3(0,0,-s*atan(10./width))
		var length=sqrt(width*width*.25+25)+1.4
		var mid=Vector3(x+s*width*.25,peak+2.47,z)
		piece("slate",mid,Vector3(length,.39,depth+1.74),roof,rot)
		for k in [-1,1]:
			box(mid+Vector3(0,-.08,k*(depth*.5+.89)),Vector3(length,.41,.19),frame,rot)
		box(Vector3(x+s*(width*.5+.56),peak-.28,z),Vector3(.31,.38,depth+1.75),"50483d")
		var loft=Vector3(x,peak+1.83,z+s*(depth*.5+.08))
		box(loft,Vector3(2.32,2.4,.22),frame)
		piece("glass",loft+Vector3(0,0,.14*s),Vector3(2.,2.,.13),"344350")
		for j in 5:
			box(loft+Vector3(0,(j-2)*.37,s*.22),Vector3(2.12,.13,.09),frame if barn else roof)
	box(Vector3(x,peak+5,z),Vector3(.4,.43,depth+1.8),"483832")
	box(Vector3(x+3.55,peak+4,z-3),Vector3(1.2,5,1.4),"735245")

func _windmill(x,z):
	var p=Vector3(x,0,z)
	_start(p+Vector3.UP*12,Vector3(11,24,11))
	piece("tube",p+Vector3.UP*10,Vector3(10,20,10),"dfcdb2")
	piece("cone",p+Vector3.UP*22,Vector3(13,6,13),"773836")
	for k in [3,11,18]:
		piece("tube",p+Vector3.UP*k,Vector3(10.47,.65,10.47),"563e32")
	var hub=p+Vector3(0,17,6.4)
	piece("ball",hub,Vector3.ONE*2.42,"573e32")
	var rotor=Batch.new()
	rotor.position=hub
	add_child(rotor)
	rotors.append([rotor,active])
	for k in 4:
		var a = k*PI*.5+.64
		var d = Vector3.UP.rotated(Vector3.BACK,a)
		var n = Vector3.RIGHT.rotated(Vector3.BACK,a)
		rotor.beam(Vector3.ZERO,d*13,.51,"49362a")
		rotor.box(d*8.15+n*1.1,Vector3(2.19,9.42,.23),"d7bb93",Vector3(0,0,a))
		for t in range(4,14,2): rotor.beam(d*t,d*t+n*2.24,.25,"694939")
	rotor.bake()

# A loop in map coordinates. The bus and pedestrian routes share this plan.
func avenue():
	match site:
		0: return Rect2(144,94,110,114)
		1: return Rect2(0,100,100,100)
		2: return Rect2(0,94,51,273)
		_: return Rect2(0,20,96,200)

func _city_detail():
	var g=landscape
	var rect=avenue()
	if site>=3:
		for x in [-96,0,96]:
			ground(x,0,15,916,"3b4147",.16)
			for s in [-1,1]:
				ground(x+s*9.1,0,3.2,916,"a79e8d",.27)
				g.box(Vector3(x+7.63*s,.32,0),Vector3(.32,.27,916),"b6b1a3")
				for z in range(-426,455,42):
					_post(x+10*s,z,-s)
			for z in range(-450,455,13):
				g.box(Vector3(x,.214,z),Vector3(.16,.05,7.1),"e1d4b8")
		for z in [-380,-180,20,220,420]:
			ground(0,z,225,15,"393f45",.34)
			for x in range(-109,109,13):
				g.box(Vector3(x,.38,z),Vector3(5.5,.05,.2),"e4daba")
	if site==1:
		for k in [-1,1]:
			for j in range(-4,4):
				g.box(Vector3(k*12.25,.21,50+j*100),Vector3(.57,.26,79),"bcae95")
		# A two-storey shopping gallery and a covered entrance facing the park.
		_block(-29,151,18,44,2,true)
		for i in range(6):
			_car(-78,130+i*7,"8e4a37" if i%2 else "c4c9c4")
			g.box(Vector3(-78,.38,126+i*7),Vector3(9,.1,.18),BONE)
	if site==2:
		ground(0,367,111,9,"726454",.32)
		ground(51,229,9,290,"635b50",.33)
		for i in 4:
			_cottage(-155+i*32,479,false)
		_ribbon([Vector3(-2,.35,418),Vector3(-48,.34,448),Vector3(-82,.36,457),Vector3(-157,.35,452),Vector3(-230,.36,480),Vector3(-300,.34,483)],7,false)
	# The bus stop, shop, curb and crosswalk are on the same stretch of road.
	var w = 14. if site==1 else (7.4 if site==2 else 9.)
	var center = Vector3(rect.position.x,0,rect.position.y+46.)
	for s in [-1,1]:
		var path = center+Vector3(s*w,0,0)
		ground(path.x,path.z,3.91,60,"a19b8f",.395)
		g.box(path+Vector3(-s*1.84,.46,0),Vector3(.19,.23,60),BONE)
		var stop=path+Vector3(s*1.39,0,s*14)
		g.box(stop+Vector3.UP*3.89,Vector3(3.32,.18,8.8),"263533")
		for j in [-1,1]:
			g.box(stop+Vector3(.91*s,2.14,j*4),Vector3(.18,3.51,.21),STEEL)
		g.piece("glass",stop+Vector3(s,2.,0),Vector3(.11,2.56,7.9),"456074")
		g.box(stop+Vector3.UP*.98,Vector3(.75,.26,5.3),"af6839")
		g.piece("lamp",stop+Vector3(-1.61*s,3.76,0),Vector3(.17,.37,8.65),"fbac42")
		_post(path.x,center.z-s*6,-s)
	for i in range(-floori(w)+2,floori(w)-1):
		var surface=[.085,.11,.203,.16,.16,.16][site]
		g.box(center+Vector3(i,surface+.014,0),Vector3(.54,.015,4.2),"d7d1bd")
	if site!=1 and site!=0:
		_shop(center+Vector3(-17.2,0,0))
	# Narrow-band contact shadows under trees and shrub clusters.
	for p in g.parts.get("bark",[]):
		var a=p[0].origin
		g.piece("shade",Vector3(a.x,.245,a.z),Vector3(6.8,.02,6.8),"191d1c")

func _shop(p):
	_start(p+Vector3.UP*2.95,Vector3(10.8,5.9,15))
	piece("brick",p+Vector3.UP*2.95,Vector3(10.8,5.9,15),"a46d47")
	piece("zinc",p+Vector3.UP*6.,Vector3(11.5,.49,15.4),"43525c")
	for i in 9:
		box(p+Vector3(6,4.2,(i-4)*1.58),Vector3(2.2,.24,1.58),BONE if i%2 else "da6935",Vector3(0,0,-.27))
	box(p+Vector3(5.5,2,0),Vector3(.31,4,3),DARK)
	_sign(p+Vector3(5.53,5.31,0),"МАРКЕТ",PI*.5)

func _sign(p,t,a):
	var label=Label3D.new()
	label.text=t
	label.font_size=56
	label.pixel_size=.024
	label.outline_size=9
	label.outline_modulate=Color("203340")
	label.position=p
	label.rotation.y=a
	label.visibility_range_end=128
	landscape.add_child(label)

func _ribbon(path,width,bridge):
	var g=landscape
	for i in range(1,path.size()):
		var a=path[i-1]
		var b=path[i]
		var center=(a+b)*.5
		var d=(b-a).normalized()
		var right=d.cross(Vector3.UP).normalized()
		var rot=Basis.looking_at(d,Vector3.UP).get_euler()
		g.piece("ground",center-Vector3.UP*.33,Vector3(width,.62,a.distance_to(b)+1.),"585658",rot)
		g.beam(a+Vector3.UP*.05,b+Vector3.UP*.05,.13,"e6c689")
		for s in [-1,1]:
			var rail=right*(width*.5-.21)*s
			g.beam(a+rail+Vector3.UP*.82,b+rail+Vector3.UP*.82,.26,"b6bcb8")
			g.box(a+rail+Vector3.UP*.38,Vector3(.32,1,.31),STEEL)
		if bridge and i%3==1:
			g.piece("stone",center-Vector3.UP*15.6,Vector3(2.7,31,2.7),"888a81")

func _works():
	ground(0,0,1020,1020,"766f5c")
	for i in range(-2,3):
		var z=119+i*200
		for s in [-1,1]:
			_hangar(51*s,z,i+4,"c39246")
			_yard(279*s,z-63)
			_station(186*s,z+55)
			for j in 3:
				var p=Vector3(s*(161+24*j),0,z-21)
				var height=42+(j%2)*19
				_start(p+Vector3.UP*height*.5,Vector3(12,height,12))
				piece("tube",p+Vector3.UP*height*.5,Vector3(10,height,10),"985141")
				for f in 4: piece("tube",p+Vector3.UP*(height-f*7-3),Vector3(10.17,3.36,10.17),"d1cabe")
				piece("ring",p+Vector3.UP*height,Vector3(11.8,4,11.8),DARK)
				piece("lamp",p+Vector3(4.7,height+1,0),Vector3.ONE,"ff522a")
			for j in range(-45,52,6):
				landscape.box(Vector3(s*131,.31,z+j),Vector3(6,.41,1.2),"59483d")
		for x in [-1.5,1.5]:
			for s in [-1,1]: landscape.box(Vector3(s*131+x,.63,z),Vector3(.24,.32,200),STEEL)

	_hangar(0,-235,7,"cc6c38")
	for s in [-1,1]:
		for j in range(-385,415,26):
			landscape.piece("tube",Vector3(s*231,9,j),Vector3(1.5,26,1.5),"9c8359",Vector3(PI/2,0,0))
			landscape.box(Vector3(s*231,4.2,j),Vector3(1.21,8.4,1.21),STEEL)

func _port():
	var g=landscape
	ground(-156,0,594,1010,"8c8878")
	for j in range(-4,5):
		var z=j*100+59
		_block(-51,z,46,38,rng.randi_range(4,12),false)
		_block(-161,z+22,57,44,rng.randi_range(4,9),true)
		if j%2==0:
			_block(48,z,49,43,4,true)
		else:
			_yard(48,z)
		for t in range(6): _trees(118,z+t*14,.84)
		ground(128,z,14,101,"bcaa93",.24)
		g.box(Vector3(140,.81,z),Vector3(.41,1.61,101),"636464")
		if j%2:
			ground(204,z,132,28,"888780",.47)
			_crane(Vector3(177,0,z))
			_ship(Vector3(228,-.2,z+29))
		else:
			for i in 4: g.box(Vector3(154,.28,z+i*11),Vector3(29,.68,4.7),"836b4f")
	_hangar(0,-290,4,"388694")


func _ship(p,g=null):
	if not g: g=landscape
	for j in 6:
		g.box(p+Vector3(j*5-10,2.1,0),Vector3(63-j*6,6,18-j*1.39),"2b3943")
	g.box(p+Vector3.UP*5.18,Vector3(63,.37,17),"9c6945")
	g.box(p+Vector3(-21,10,0),Vector3(12,10,15),BONE)
	g.box(p+Vector3(-21,13,0),Vector3(13,2.5,16),GLASS)
	g.box(p+Vector3(-19,19,0),Vector3(.43,10,.43),STEEL)
	for j in 4:
		for k in 3:
			g.box(p+Vector3(-9+j*11,7.51,k*5-5),Vector3(10.46,4.4,4.78),["4e747b","9a4534","d5a044","5f6548"][(j+k)%4])

func _crane(p):
	_start(p+Vector3(4,22,0),Vector3(15,44,14))
	for s in [-1,1]:
		for t in [-1,1]: beam(p+Vector3(s*7,0,t*6),p+Vector3(s*2.2,37,t*2),1.32,"da8141")
		beam(p+Vector3(-17,35,0),p+Vector3(0,51,s*2),.31,DARK)
		beam(p+Vector3(0,51,s*2),p+Vector3(44,35,0),.26,DARK)
	box(p+Vector3(15,35,0),Vector3(69,2.7,4.8),"e6a143")
	box(p+Vector3(0,43,0),Vector3(2.8,17,2.8),"b46544")
	box(p+Vector3(4,32,0),Vector3(6,5,6),GLASS)
	box(p+Vector3(-16,36,0),Vector3(8,6,7),STEEL)
	beam(p+Vector3(36,34,0),p+Vector3(36,17,0),.26,DARK)
	box(p+Vector3(36,17,0),Vector3(3,.88,2),"efb341")

func hill_height(x,z):
	var r=maxf(absf(x)-114.,0.)
	var falloff=(1.-smoothstep(530.,680.,absf(x)))*(1.-smoothstep(553.,650.,absf(z)))
	return (smoothstep(0,165,r)*(65.+34.*sin(z*.019+x*.011)+26.*sin(x*.046+z*.011))+r*.16)*falloff

func _valley():
	ground(0,0,1310,1320,"596840")
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1,1]:
		for i in range(57):
			var x=(114.+i*10)*s
			for j in range(-65,65):
				var z=j*10.
				for a in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
					var u=x+a.x*10*s
					var v=z+a.y*10
					var h=hill_height(u,v)
					var n=Vector3(hill_height(u-1,v)-hill_height(u+1,v),2.,hill_height(u,v-1)-hill_height(u,v+1)).normalized()
					var c=Color("506140").lerp(Color("706d64"),clampf((.91-n.y)*3.+h*.003,0.,1.))
					tool.set_color(c.lerp(Color("d3d8cf"),smoothstep(132,184,h)))
					tool.set_normal(n)
					tool.add_vertex(Vector3(u,h,v))
		var road=[]
		for j in range(-50,51):
			var z=j*10.
			var x=(190+sin(z*.023)*49.)*s
			road.append(Vector3(x,hill_height(x,z)+3.4,z))
		_ribbon(road,11,true)
		for j in 725:
			var z=rng.randf_range(-486,490)
			var x=rng.randf_range(122,442)*s
			if absf(x-road[clampi(roundi(z/10.)+50,0,100)].x)<10: continue
			var p=Vector3(x,hill_height(x,z)-1,z)
			var r=rng.randf_range(.8,1.72)
			if j%5==0:
				for l in 3:
					landscape.piece("leaf",p+Vector3(3.3*l,l,1.27*l),Vector3(10.,12.-l,12.7)*r,"5a544e",Vector3(.46,z,.28))
			else:
				landscape.box(p+Vector3.UP*3,Vector3(.7,8,.65),BARK)
				for k in 3: landscape.piece("pine",p+Vector3.UP*(4.+k*2.4)*r,Vector3(6.-k,7,6.-k)*r,["233f35","375645","52694c"][k])
		for j in range(-4,5):
			_cottage(55*s,63+j*100,j%3==0)
			for k in 12: _trees(s*rng.randf_range(26,78),j*100+93+k,.95,true)
	var mountain=MeshInstance3D.new()
	mountain.mesh=tool.commit()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://uplands.gdshader")
	mat.set_shader_parameter("relief",noise_map())
	mat.set_shader_parameter("rock",preload("res://relief.gd").tile("granite"))
	mountain.material_override=mat
	add_child(mountain)
	_cottage(0,-216,true)
	_viaduct()

func _viaduct():
	var g=landscape
	var z=63.
	for i in range(-6,6):
		var x=34.*i
		g.piece("stone",Vector3(x,41,z),Vector3(34,.93,11),"776e62")
		g.piece("stone",Vector3(x-17,19,z),Vector3(3.6,39.,8.6),"7b7569")
		for s in [-1,1]:
			for j in 8:
				var a=PI*j/8.
				var b=PI*(j+1)/8.
				var q=Vector3(x+cos(a)*17,25.+sin(a)*14,z+3.7*s)
				g.beam(q,Vector3(x+cos(b)*17,25.+sin(b)*14,z+3.7*s),1.8,"8c6d54")
				g.beam(q,Vector3(q.x,40.65,q.z),.63,"6a635b")
			g.box(Vector3(x,42.6,z+5.1*s),Vector3(34,.21,.25),STEEL)
			for j in 6: g.box(Vector3(x-16+j*5.6,42,z+5.1*s),Vector3(.18,1.38,.19),STEEL)
		for j in [-2,2]:
			g.box(Vector3(x,41.57,z+j),Vector3(34,.16,.23),"343633")

# Moving landmarks are small instanced meshes. The landscape is never rebaked per frame.
var rotors=[]
var wheel
var gondolas=[]
var traffic_prop
var time_map=0.
var signal_head
var train_width=0.



func _landmarks():
	var g=landscape
	match site:
		0:
			for s in [-1,1]:
				for i in range(-19,20):
					var p=Vector3(s*26,.35,i*21.5)
					g.box(p,Vector3(.34,.72,.34),DARK)
					g.piece("ball+",p+Vector3.UP*.43,Vector3(.5,.31,.5),"8bdcfc" if i%5 else "ffb942")
				for i in 4:
					var p=Vector3(s*32,0,-291+i*173)
					g.piece("tube",p+Vector3.UP*5.,Vector3(.21,10,.21),"e1dfd1")
					g.piece("ring",p+Vector3.UP*9.5,Vector3(1.69,.98,1.69),"b93929",Vector3(0,0,PI*.5))
					for b in 6:
						g.piece("tube",p+Vector3(.42+b*.83,9.5-b*.18,0),Vector3(1.6-.15*b,.86,1.6-.15*b),BONE if b%2 else "e35632",Vector3(0,0,1.35))
			# Covered, glazed terminal with a cantilevered roof and two boarding galleries.
			var p=Vector3(298,0,314)
			_start(p+Vector3.UP*9,Vector3(100,18,42))
			piece("glass",p+Vector3.UP*9,Vector3(99,18,41),"346078")
			for i in range(-6,7):
				for s in [-1,1]:
					var leg=p+Vector3(i*8,0,s*21)
					beam(leg,leg+Vector3(0,20,s*6),.75,"eae8d9")
				box(p+Vector3(i*8,19,0),Vector3(8.13,1.32,61),"c8c9bc",Vector3(.0,.0,.13 if i%2 else -.13))
			for j in [5,11,16]:
				box(p+Vector3.UP*j,Vector3(101,.41,42.7),BONE)
			_finish()
		1:
			_fairground(Vector3(-49,0,50))
			for z in [-400,-200,0,200,400]:
				for s in [-1,1]:
					var post=Vector3(312,0,z+s*8.6)
					g.box(post,Vector3(1.,25.,1.),BONE)
					for i in range(-5,6):
						if i: g.beam(post+Vector3.UP*12.3,post+Vector3(i*4.9,1,0),.134,"d8ddd6")
					g.piece("lamp",post+Vector3.UP*12.5,Vector3(.9,.6,.9),GOLD)
			# Curved roofs and diagonal trusses over a glass riverside arcade.
			for i in range(-4,5):
				var z=i*98.
				for s in [-1,1]:
					var p=Vector3(349,0,z+17*s)
					g.piece("stone",p+Vector3.UP*3.1,Vector3(16,6.2,15),"ac8865")
					g.piece("glass",p+Vector3(-8,3.8,0),Vector3(.45,3.,13.5),"365976")
					g.box(p+Vector3.UP*6.4,Vector3(18,.76,17),BONE,Vector3(.0,.0,s*.14))
			_ship_route(312)
		2:
			for s in [-1,1]:
				for z in [-340,-152,155,338]:
					for i in 7:
						var p=Vector3(s*(123+i*11),1.85,z+8.*sin(i*4.1))
						g.piece("tube",p,Vector3(4.,4.7,4.),"c6a262",Vector3(PI*.5,0,.4))
						for k in [-1,1]:
							g.piece("tube",p+Vector3.UP.rotated(Vector3.RIGHT,PI*.5)*k*1.35,Vector3(4.05,.14,4.05),"79583f",Vector3(PI*.5,0,.4))
				# Glazed nursery runs and an orchard.
				for j in 3:
					var p=Vector3(267*s,0,215+18*j)
					_start(p+Vector3.UP*3.2,Vector3(36,6.4,13))
					piece("glass",p+Vector3.UP*2.35,Vector3(36,4.7,13),"7aa399")
					for a in [-1,1]:
						piece("glass",p+Vector3(0,5.87,a*3.23),Vector3(36, .44,7.05),"a7c7b9",Vector3(a*.36,0,0))
						for b in range(-18,19,3):
							beam(p+Vector3(b,4.65,a*6.64),p+Vector3(b,7.3,0),.19,BONE)
					_finish()
		3:
			_train(false)
			for s in [-1,1]:
				for z in [-296,-80,123,310]:
					var p=Vector3(115*s,0,z)
					for j in [-1,1]:
						g.box(p+Vector3(j*17,8,0),Vector3(1.6,16,2),STEEL)
						g.beam(p+Vector3(j*17,10,0),p+Vector3(j*11,16,0),1.08,"b47332")
					g.box(p+Vector3.UP*16.4,Vector3(48,2.1,3.1),"cb8b38")
					for j in range(-10,11,2):
						g.box(p+Vector3(j*2,16.5,1.6),Vector3(1.,1.8,.12),DARK,Vector3(0,0,.39))
			# Slender service walkways visually break up the repeating factory roofline.
			for z in [-281,-81,119,319]:
				var p=Vector3(0,23,z)
				for s in [-1,1]:
					g.piece("tube",p+Vector3(0.,-.4,s*1.31),Vector3(1.2,75.,1.2),"94887b",Vector3(0.,0.,PI*.5))
					for i in range(-7,8):
						g.box(p+Vector3(i*5,1,s*2.2),Vector3(.16,2.4,.16),"dd912a")
					g.box(p+Vector3(0,2.16,s*2.2),Vector3(74,.13,.14),"dd912a")
				g.box(p,Vector3(74,.39,4.6),STEEL)
		4:
			_train(true)
			for s in [-1,1]:
				var cliff=Vector3(s*179-17,0,63)
				for j in range(-4,5):
					var angle=j*PI*.11
					var ledge=cliff+Vector3(0,44+cos(angle)*9,sin(angle)*9)
					g.piece("stone",ledge,Vector3(26,3.81,3.65),"756655",Vector3(angle,0,0))
				for i in range(-2,3):
					var at=cliff+Vector3(s*(i*6+19),41,0)
					g.piece("leaf",at+Vector3(0,16,0),Vector3(30,18,44),"665e53")
		5:
			_ship_route(340.)
			var p=Vector3(193,0,260)
			g.piece("tube",p,Vector3(35,3,35),"645f52")
			_start(p+Vector3.UP*19,Vector3(12,38,12))
			for j in 6:
				piece("tube",p+Vector3.UP*(4.3+j*5.7),Vector3(14.-j,5.75,14.-j),BONE if j%2==0 else "ac3d29")
			piece("tube",p+Vector3.UP*36,Vector3(14.,1,14.),DARK)
			piece("tube",p+Vector3.UP*39,Vector3(8.,6,8.),"345570")
			piece("cone",p+Vector3.UP*43.6,Vector3(12.,4.,12.),"903827")
			for i in 24:
				var pos=p+Vector3(6.6,37,0).rotated(Vector3.UP,i*TAU/24.)
				box(pos,Vector3(.15,2,.15),BONE)
			piece("ring",p+Vector3.UP*38,Vector3(13.45,1.8,13.45),BONE)
			signal_head=Batch.new()
			signal_head.position=p+Vector3.UP*39
			add_child(signal_head)
			signal_head.piece("ball+",Vector3(4.,0,0),Vector3(2.,2.8,2.8),"fff3ab")
			signal_head.bake(false)
			_finish()
			for i in range(-18,19):
				var v=Vector3(295,.18,i*24.)
				g.piece("cone",v,Vector3(2.4,3.8,2.4),"d84a26")
				g.piece("lamp",v+Vector3.UP*2.2,Vector3(.42,.64,.42),"ff8917")

func _fairground(p):
	var g=landscape
	var center=p+Vector3.UP*27
	_start(center,Vector3(8.,8.,5.))
	for k in [-1,1]:
		for s in [-1,1]:
			beam(p+Vector3(s*14,0,k*5),center+Vector3(0,0,k*2),1.21,BONE)
	piece("tube",center,Vector3(6.,8,6.),HOT,Vector3(PI*.5,0,0))
	_finish()
	wheel=Batch.new()
	add_child(wheel)
	wheel.position=center
	for i in 20:
		var a=Vector3(0,23,0).rotated(Vector3.BACK,TAU*i/20.)
		var b=a.rotated(Vector3.BACK,TAU/20.)
		for s in [-1,1]:
			var offset=Vector3(0,0,s*1.78)
			wheel.beam(offset,a+offset,.23,"ddcabc")
			wheel.beam(a+offset,b+offset,.44,BONE)
			wheel.piece("lamp",a+offset,Vector3.ONE*.99,"ffd997")
		var car=Batch.new()
		wheel.add_child(car)
		car.position=a
		car.box(Vector3.DOWN*2,Vector3(3.2,2.,2.77),"28404c")
		var col=["b8482e","f8b640","387581"][i%3]
		car.box(Vector3.DOWN*3,Vector3(3.3,1.,2.83),col)
		car.box(Vector3.DOWN*.5,Vector3(3.41,.4,2.91),col)
		car.bake(false)
		gondolas.append(car)
	wheel.bake()
	g.box(p+Vector3.UP*.42,Vector3(38,.92,14),"907868")

func _ship_route(x):
	traffic_prop=Batch.new()
	add_child(traffic_prop)
	_ship(Vector3.ZERO,traffic_prop)
	traffic_prop.rotation.y=PI*.5
	traffic_prop.position.x=x
	traffic_prop.scale=Vector3.ONE*(.53 if site==1 else 1.)
	traffic_prop.bake()

func _train(mountain):
	traffic_prop=Batch.new()
	add_child(traffic_prop)
	train_width=22. if mountain else 16.
	for i in (4 if mountain else 7):
		var p=Vector3(-i*train_width,2.53,0)
		var g=traffic_prop
		g.box(p,Vector3(train_width-.64,3.48,4.3),"bb4829" if mountain else ["b75b35","3f7371","ad8948","51677d"][i%4])
		g.box(p+Vector3.UP*1.78,Vector3(train_width-.6,.25,4.31),BONE)
		if mountain or i==0:
			for j in range(-3,4):
				g.piece("glass",p+Vector3(j*train_width/7.,.5,0),Vector3(train_width/7.-.35,1.31,4.38),"274251")
			g.piece("lamp",p+Vector3(train_width*.5-.28,-.38,0),Vector3(.33,.51,3.1),"ffde94")
		else:
			for j in range(-6,7): g.box(p+Vector3(j,0,0),Vector3(.21,3.45,4.49),"473e32")
		for s in [-1,1]:
			g.box(p+Vector3(s*train_width*.32,-1.85,0),Vector3(3.1,1.25,4.),DARK)
	traffic_prop.bake()
	if not mountain: traffic_prop.rotation.y=PI*.5

func tick(dt:float):
	super.tick(dt)
	time_map+=dt
	for rotor in rotors:
		rotor[0].visible=sections[rotor[1]].intact
		rotor[0].rotation.z+=dt*.32
	if wheel:
		wheel.rotation.z=.061*time_map
		for basket in gondolas: basket.rotation.z=-wheel.rotation.z
	if traffic_prop:
		match site:
			1,5:
				traffic_prop.position.z=473.-fposmod(time_map*7.+(380. if site==5 else 560.),950.)
				traffic_prop.position.y=.12*sin(time_map*1.32)-.45
				traffic_prop.rotation.x=.021*sin(time_map*.87)
			3: traffic_prop.position=Vector3(131,.6,556.-fposmod(434.+time_map*20.,1220.))
			4: traffic_prop.position=Vector3(-195.+fposmod(220.+time_map*17.,470.),41.62,63)
	if signal_head: signal_head.rotation.y=time_map*1.73
