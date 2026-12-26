extends RefCounted
## Eight satellite sectors surrounding the original level. Roads and lots share the same grid.
const LIMIT=2010.
const GAP=1320.
const DIRS=[Vector2i.ZERO,Vector2i(0,-1),Vector2i(1,-1),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1),Vector2i(-1,1),Vector2i(-1,0),Vector2i(-1,-1)]
const NAMES=[
	["Центр","Терминал","Северные ангары","Восточная ВПП","Вышки","Южный парк","Метеостанция","Дальний перрон","Западные ангары"],
	["Центр","Высотки","Северный сад","Деловой квартал","Технопарк","Южные террасы","Кирпичные дворы","Площадь","Университет"],
	["Центр","Овсяные поля","Вишнёвый сад","Хутора","Луговая","Теплицы","Старые амбары","Яблоневый сад","Лесная опушка"],
	["Центр","Элеватор","Бетонный узел","Вагоны","Лесопилка","Депо","Южные цеха","Трубный завод","Логистика"],
	["Центр","Северный склон","Мачты","Лесная база","Каменная гряда","Зелёный перевал","Приют","Шале","Кедровый лес"],
	["Центр","Северная пристань","Остров маяка","Судоверфь","Тихая бухта","Южные доки","Новый город","Рыбный рынок","Старый порт"]]
const COLORS=["8094a1","c2b49d","9c6344","926244","9d927d","c68e69"]
const CAPS=["364556","547487","8e412e","564937","494f52","326670"]
static func anchor(i):
	var u=DIRS[i]
	return Vector3(u.x*GAP,.0,u.y*GAP)

static func sector(p):
	var cell=Vector2i(clampi(roundi(p.x/GAP),-1,1),clampi(roundi(p.z/GAP),-1,1))
	return DIRS.find(cell)

var d
var g
var site
var dice=RandomNumberGenerator.new()
var terrain=[]
var plots=[]
var stops=[]
var spans=[]
var quarters=preload("res://quarters.gd").new()
func build(level):
	d=level
	g=d.landscape
	site=d.site
	dice.seed=3971+site*281
	preload("res://relief.gd").region(site)
	# The harbour opens onto water in the east. Satellite islands carry the eastern routes.
	if site==5:
		island(Vector3(-1044,0,0),2392,4260)
		for j in [-1,0,1]:
			island(Vector3(GAP,0,GAP*j),994,1010)
			bridge(Vector3(488,0,GAP*j+292),727,0)
			lane(Vector3(942,0,GAP*j+292),206,0,19.)
		for j in [-1,1]: bridge(Vector3(GAP,0,660*j),348,1)
	else:
		island(Vector3.ZERO,4270,4270)
	for id in range(1,9):
		var origin=anchor(id)
		var stage=Vector3(origin.x,0,origin.z+318)
		stops.append(stage)
		plaza(stage)
		for i in [-1,1]:
			lane(origin+Vector3(i*292,0,0),1044,1,16.)
			lane(origin+Vector3(0,0,i*292),956,0,16.)
		lane(origin,980,0,23.)
		lane(origin,982,1,17.)
		for x in [-2,-1,1,2]:
			for z in [-2,-1,1,2]:
				var p=origin+Vector3(signi(x)*(144 if absi(x)==1 else 395),0,signi(z)*(137 if absi(z)==1 else 397))
				p+=Vector3(dice.randf_range(-18,18),0,dice.randf_range(-14,14))
				build_lot(p,id,x,z)
		signature(origin,id)
		streets(origin,id)
		if site!=5 or DIRS[id].x<0:
			for n in 4:
				var p=origin+Vector3(545*(1 if n%2 else -1),0,418*(1 if n<2 else -1))
				thicket(p,7,site==4)
	for k in [-1,0,1]:
		for s in [-1,1]:
			# Connect districts at their edges. Keep the original canal and harbour clear.
			if site!=5 or k!=1:
				lane(Vector3(k*GAP,0,661*s),442,1,17.)
			if site!=5 or s<0:
				if k!=0 or site!=4: lane(Vector3(661*s,0,k*GAP),441,0,18.)
			if site!=5:
				thicket(Vector3(s*722,0,k*GAP+186),11,site==4)
	if site==4:
		for s in [-1,1]:
			var path=[]
			for i in 63:
				var x=s*(196+i*12.)
				var z=63.+sin(i*.125)*42.
				path.append(Vector3(x,d.hill_height(x,z)+3.,z))
			d._ribbon(path,10,true)
	quarters.populate(self)
	# No reference cycle between level and generator.
	d=null
	g=null

func island(p,w,h):
	g.piece("province",p+Vector3.DOWN*1.618,Vector3(w,3.2,h),"ffffff")
	terrain.append(Rect2(p.x-w*.5,p.z-h*.5,w,h))

func lane(p,length,axis,width):
	var size=Vector3(length,.32,width) if axis==0 else Vector3(width,.29,length)
	var along=Vector3.RIGHT if axis==0 else Vector3.BACK
	var off=Vector3.BACK if axis==0 else Vector3.RIGHT
	var surface=.153 if axis==0 else .094
	g.piece("ground",p+Vector3.UP*(surface-size.y*.5),size,"464749" if site!=2 else "80654b")
	for j in range(-int(length/44.),int(length/44.)):
		g.box(p+along*(j*22.+11.)+Vector3.UP*(surface+.018),along*9.+off*.28+Vector3.UP*.021,"e4d7b5")
		if j%4==0 and site in [1,3,5]:
			var foot=p+along*j*22.+off*(width*.5+1.1)
			g.box(foot+Vector3.UP*4.,Vector3(.28,8.,.28),"3a444c")
			g.piece("lamp",foot+Vector3.UP*8.,Vector3(1.7,.32,1.3),"ffd691")
	for s in [-1,1]:
		g.box(p+off*s*(width*.5-.55)+Vector3.UP*(surface+.018),along*length+off*.21+Vector3.UP*.025,"c5c6be")

func bridge(p,l,axis):
	lane(p,l,axis,19.)
	var along=Vector3.RIGHT if axis==0 else Vector3.BACK
	var side=Vector3.RIGHT if axis==1 else Vector3.BACK
	for s in [-1,1]:
		g.box(p+side*9.38*s+Vector3.UP*.74,along*l+side*.38+Vector3.UP*1.54,"b6ad98")
		for n in range(-int(l/116.),int(l/116.)+1):
			var q=p+side*9.2*s+along*n*58.
			g.piece("stone",q-Vector3.UP*2.,Vector3(2.,7.,2.),"8a8882")
			if n%3==0:
				g.box(q+Vector3.UP*15.,Vector3(2.,30.,2.),"d9cdb7")
				for k in [-2,-1,1,2]: g.beam(q+Vector3.UP*29.,q+along*k*12.+Vector3.UP, .31,"cec0a3")

func plaza(p):
	g.piece("ground",p+Vector3.DOWN*.18,Vector3(179,.88,40),"494e50")
	for j in [-1,1]:
		g.box(p+Vector3(0,.29,j*13.4),Vector3(176,.04,.32),"f0b354")
		for k in range(-8,9):
			g.box(p+Vector3(k*10,.29,16*j),Vector3(5,.04,.84),"ded9c8")
		for k in [-1,1]:
			var a=p+Vector3(k*84,.0,j*15)
			g.box(a+Vector3.UP*5.,Vector3(.47,10.,.47),"49535e")
			g.piece("lamp",a+Vector3.UP*10.,Vector3(3.2,1.11,1.),"ffd48a")

func thicket(p,n,conifer):
	for i in n:
		var q=p+Vector3(dice.randf_range(-56,56),0,dice.randf_range(-51,51))
		var h=dice.randf_range(6.,17.)
		g.piece("bark",q+Vector3.UP*h*.27,Vector3(.5,h*.6,.5),"564532")
		for t in 2:
			var s=h*(.52-.095*t)
			var crown=Vector3(s,h*.73 if conifer else s,s)
			g.piece("pine" if conifer else "leaf",q+Vector3(t*.97,h*(.56+.25*t),0),crown,["324e39","587044","787735"][i%3],Vector3(.06,i,.03))

func build_lot(p,id,x,z):
	var choice=posmod(id+x*3+z*2+site,5)
	plots.append(p)
	match site:
		0:
			if choice==0: d._tower(p.x,p.z,5)
			elif choice==1: d._hangar(p.x,p.z,id,"da9549")
			else: hall(p,choice)
			g.piece("ground",p-Vector3.UP*.24,Vector3(151,.53,136),"7b7f7e")
		1:
			for j in [-1,1]:
				var scale_y=dice.randi_range(3,8)+int(id==1 or id==3)*5
				tower(p+Vector3(35*j,0,0),scale_y,choice)
			if choice%2==0: thicket(p+Vector3(0,0,-66),7,false)
		2:
			if choice==0: d._cottage(p.x,p.z,true)
			else: d._cottage(p.x,p.z,false)
			if choice==2: d._silo(p.x+21,p.z)
			for k in 6:
				g.piece("sward",p+Vector3(-70.+k*28.,-.15,-62.),Vector3(25,.44,52),["a3a146","878544","928342","c2a15c"][(id+k)%4])
			thicket(p+Vector3(32,0,45),6,false)
		3:
			hall(p,choice)
			if choice%2==0: d._station(p.x-signi(x)*58,p.z)
			else:
				for h in 4:
					g.piece("zinc",p+Vector3(50,2.,-19.+h*9.),Vector3(19,4,7),["a55232","337580","526449","b88037"][h])
		4:
			d._cottage(p.x,p.z,choice==1)
			thicket(p+Vector3(-42,0,-22),16,true)
			for j in 6:
				var q=p+Vector3(58.+j*7.,0,-53.+j*12.)
				var h=dice.randf_range(26.,76.)
				g.piece("chip",q,Vector3(38.,h,44.),"6e695d",Vector3(.2,j,.31))
		5:
			if id in [2,3,4]:
				hall(p,choice)
				if choice==0: d._crane(p+Vector3(52,0,-45))
			else:
				tower(p,dice.randi_range(3,8),choice)
				thicket(p+Vector3(46,0,24),6,false)

func tower(p,floors,style):
	var group=d.sections.size()
	var w=34.+style*4.
	var hue=["55869a","cb8f69","a55b40","587980","b09877"][style]
	var trim=["334866","e7cd99","70372b","395a65","756655"][style]
	g.piece("ground",p+Vector3.DOWN*.16,Vector3(w+9.,.52,53.),"a6a393")
	g.piece("shade",p+Vector3.UP*.21,Vector3(w+26.,.02,66.),"000000")
	for j in floors:
		var q=p+Vector3.UP*(j*5.25+2.625)
		var span=w-(5. if j>floors-3 and style!=2 else 0.)
		var depth=40.
		if style==0:
			span-=floorf(3.*j/floors)*5.
			depth-=floorf(3.*j/floors)*7.
		if style==3:
			q.x+=sin(j*.8)*3.9
			depth=27.+4.*cos(j*.8)
		if style==4:
			depth-=floorf(4.*j/floors)*5.
			q.z+=.5*(40.-depth)
		d._start(q,Vector3(span,5.25,depth),group,group)
		d.piece("tower" if style%2==0 else "brick",q,Vector3(span,5.24,depth),hue)
		d.box(q+Vector3.UP*2.47,Vector3(span+.84,.32,depth+1.2),trim if style in [2,3] or j%4 else "d7cdb5")
		if style in [1,2,4]:
			var spaced=span/4.
			for k in [-1,1]:
				d.piece("stone",q+Vector3(spaced*k,0,0),Vector3(1.63,5.25,depth+1.44),trim)
		if j==0:
			d.piece("glass",q,Vector3(span+.44,4.87,depth+.46),"203b4d")
			d.box(q+Vector3.UP*2.1,Vector3(span+4.,.66,depth+4.),trim)
		for s in [-1,1]:
			if style%2:
				d.box(q+Vector3(0,-1.34,s*(depth*.5+1.)),Vector3(span*.74,1.1,2.4),"e0d3bd")
			else:
				d.box(q+Vector3(s*span*.48,0,0),Vector3(1.3,5.25,depth+1.6),"354351")
		if j==floors-1:
			if style==0:
				d.piece("glass",q+Vector3.UP*5.,Vector3(span*.74,5.,depth*.67),"315267")
				d.piece("tube",q+Vector3.UP*10.,Vector3(.49,12.,.49),"52616b")
			elif style==2:
				for s in [-1,1]:
					d.piece("slate",q+Vector3(0,5.,s*depth*.25),Vector3(span+2.,.84,depth*.585),"824331",Vector3(.48*s,0,0))
			else:
				d.piece("zinc",q+Vector3.UP*4.,Vector3(12,3,17),"717676")
			d.piece("lamp",q+Vector3.UP*6.,Vector3(.72,1.07,.72),"ff5327")

func hall(p,style):
	var group=d.sections.size()
	var w=37.+style*4.
	var rise=12.+style*2.
	for j in 3:
		var v=p+Vector3(0,rise*.5,(j-1)*15.)
		d._start(v,Vector3(w,rise,15),-1,group)
		d.piece("zinc",v,Vector3(w,rise,15),COLORS[site])
		d.piece("slate",v+Vector3.UP*rise*.5,Vector3(w+1.7,.62,15.2),CAPS[site])
		for s in [-1,1]:
			d.piece("glass",v+Vector3(s*w*.5,rise*.29,0),Vector3(.37,2.41,13.8),"385267")
			d.box(v+Vector3(s*w*.5,0,7.),Vector3(.74,rise,.64),"c9bba5")
			if j==1+s:
				d.box(v+Vector3(0,-rise*.19,7.53*s),Vector3(w*.5,rise*.62,.34),"37434b")
				d.box(v+Vector3(0,rise*.18,7.57*s),Vector3(w,.96,.29),"f2b251")

func signature(o,id):
	var p=o+Vector3(-65,0,-63)
	match site:
		0:
			lane(o+Vector3.RIGHT*58.,910,1,31.)
			d._tower(p.x,p.z,7+id%3)
		1: tower(p,14+id,id%5)
		2: d._windmill(p.x,p.z)
		3:
			for j in 3:
				var q=p+Vector3.RIGHT*j*18
				d._start(q+Vector3.UP*33.,Vector3(10,66,10))
				d.piece("tube",q+Vector3.UP*33.,Vector3(10,66,10),"a04a37")
				for k in 4: d.piece("tube",q+Vector3.UP*(63.-k*8),Vector3(10.3,2.,10.3),"e4ded2")
		4:
			d._tower(p.x,p.z,6)
			for j in [-1,1]: thicket(o+Vector3(j*41.,0,172),14,true)
		5:
			if id in [2,3,4]:
				d._ship(o+Vector3(558,0,87))
				d._crane(o+Vector3(474,0,88))
			if id==2: beacon(p)
			else: d._tower(p.x,p.z,7)

# Dress the space between trunk roads and individual blocks without changing lot seeds.
func streets(o,id):
	var gardens=RandomNumberGenerator.new()
	gardens.seed=site*8099+id
	for s in [-1,1]:
		var north=o+Vector3(0,0,s*228)
		if site in [1,3,5]:
			lane(north,585,0,10.)
			for k in [-1,1]:
				var q=o+Vector3(s*221,0,139*k)
				lane(q,275,1,10.)
				g.piece("ground",o+Vector3(130*s,0,138*k),Vector3(218,.14,217),"88887a" if site==1 else "727475")
				g.piece("ground",o+Vector3(137*s,.1,203*k),Vector3(165,.05,28),"505255")
				for j in 17:
					var v=o+Vector3(s*(66+j*9),.139,k*203)
					g.box(v,Vector3(.28,.023,12),"d6ccad")
					if (j+id)%4==0:
						d._car(v.x+s*3.,v.z,["8b4534","2c5059","d5c7ac","3f4659"][gardens.randi_range(0,3)])
				if site==1:
					tower(o+Vector3(s*167,0,k*63),2+(id+(1 if s==k else 3))%5,(id+3+k)%5)
					if s<0 and k<0: continue
					if (s+k+id)%3==0: d._shop(o+Vector3(s*74,0,66*k))
					else: tower(o+Vector3(s*74,0,k*64),3+id%4,(id+2+s)%5)
				if site==3 or (site==5 and id in [2,3,4]):
					for j in 6:
						for level in (1+(id+j)%3):
							var q2=o+Vector3(s*(94+17*j),2.1+4.1*level,k*57)
							g.piece("zinc",q2,Vector3(15.7,4.05,7.3),["884631","375555","406886","b98c4c"][(j+id+level)%4])
					d._truck(o.x+s*44,o.z+72*k)
				for j in 5:
					var pos=o+Vector3(s*(43.+j*36.),0,k*258.)
					avenue_tree(pos,gardens)
		elif site==2:
			for k in [-1,1]:
				g.piece("sward",o+Vector3(s*148,0,k*217),Vector3(252,.17,100),"a89a4c" if k==s else "8b943e")
				for j in 22:
					g.box(o+Vector3(s*(28+j*11.4),.15,k*217),Vector3(2.4,.15,98),"827d41")
				for j in 10: avenue_tree(o+Vector3(s*29,0,k*(48+j*22)),gardens)
		elif site==4:
			for j in 11:
				var p=o+Vector3(s*(62.+j*13),0,229.+gardens.randf_range(-18,17))
				g.piece("chip",p,Vector3(37.,gardens.randf_range(12.,69.),38.),"786f60",Vector3(.03,j,.15))
				avenue_tree(p+Vector3.BACK*29.,gardens)
		elif site==0:
			d._truck(o.x+111*s,o.z+212)
			d._shelter(o.x+185*s,o.z+224)
			for j in (6 if s==1 else 0):
				g.box(o+Vector3(58,.21,j*32+53),Vector3(1.35,.04,13.7),"e8dfb2")
		if site!=0:
			for j in range(-9,10):
				if absi(j) in [0,8]: continue
				var p=o+Vector3(s*21,0,j*28)
				var h=1.27 if site==1 else .94
				avenue_tree(p,gardens,h)
				g.piece("shade",p+Vector3.UP*.172,Vector3(15,.012,16),"000000")
			g.piece("ground",o+Vector3(s*14,0,0),Vector3(5,.275,539),"b8b4a1")
		if site in [1,5,3]:
			# Shopfronts and small low-rise corners along the boulevard.
			for j in [-1,1]:
				var q=o+Vector3(s*58,0,j*253)
				kiosk(q,id+s+j)
				for stripe in 11:
					g.box(o+Vector3(s*(49+stripe*.86),.197,j*292),Vector3(.48,.02,16),"e6dfc9")

func avenue_tree(p,r,h=1.):
	var rise=r.randf_range(6.,12.)*h
	g.piece("bark",p+Vector3.UP*rise*.36,Vector3(.51,rise*.71,.51),"554337")
	for i in 2:
		var col=["405538","5e723a","788246","947844","406142"][r.randi_range(0,4)]
		g.piece("pine" if site==4 else "leaf",p+Vector3(i*1.5,rise*(.63+i*.27),.0),Vector3(rise*.59,rise*.84,rise*.66),col,Vector3(.03,r.randf_range(-3,3),.12))

func kiosk(p,id):
	var c=["177d81","bf5a38","c48b37","393f53"][posmod(id,4)]
	var group=d.sections.size()
	d._start(p+Vector3.UP*4.,Vector3(48,8,19),-1,group)
	d.piece("brick",p+Vector3.UP*3.86,Vector3(48,7.68,19),"9a8b73")
	d.piece("zinc",p+Vector3.UP*8.15,Vector3(50,.85,20.2),c)
	for s in [-1,1]:
		d.piece("glass",p+Vector3(0,3.,9.57*s),Vector3(46,4.5,.18),"274758")
		d.box(p+Vector3(0,6.12,10.39*s),Vector3(49,.89,2.7),c)
		for j in 10:
			d.box(p+Vector3((j-4.5)*5.,2.85,9.81*s),Vector3(.54,5.7,.58),"e4d7ba")

func beacon(p):
	var group=d.sections.size()
	for j in 7:
		var q=p+Vector3.UP*(4.+8.*j)
		var r=16.-j
		d._start(q,Vector3(r,8.,r),group)
		d.piece("tube",q,Vector3(r,8.,r),"af4339" if j%2 else "eee8d2")
		d.box(q+Vector3(0,0,r*.5),Vector3(1.48,2.7,.52),"314451")
	d._start(p+Vector3.UP*62.,Vector3(15,13,15),group)
	d.piece("tube",p+Vector3.UP*56.,Vector3(15.,1.4,15.),"313f43")
	d.piece("tube+",p+Vector3.UP*60.,Vector3(9.,6.5,9.),"ffdf81")
	for i in 8:
		d.box(p+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/8.)*4.47+Vector3.UP*60.,Vector3(.5,7.4,.5),"324453")
	d.piece("cone",p+Vector3.UP*66.,Vector3(14.,6.,14.),"9c3c2a")
