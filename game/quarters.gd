extends RefCounted
## Low streets, shop courts, tall terraces and village lanes. Each storey owns its trim.
const OPTIONS=[
	[2,3,4,4,6,7], [0,1,2,2,3,5,6,7], [0,0,1,3,5,5],
	[1,2,3,4,4,6,7], [0,0,1,1,5,5,6], [0,1,2,3,5,6,7]]
const FACES=["eadabe","c47855","ddaf73","859694","b5c5b9","f2e7d2","b9a694","a36347","d1a88a"]
const ROOFS=["924933","473f3e","475664","346164","ab5b44","515854","7a4538"]
const SHOP=["277678","b9533c","ce9237","426892","505d45"]
var level
var land
var rng=RandomNumberGenerator.new()
var scene
var last=-1
var lots=[]
var counts=[0,0,0,0,0,0,0,0]
var duplexes=0

func populate(plan):
	level=plan.d
	land=plan.g
	scene=plan.site
	for district in range(1,9):
		var origin=plan.anchor(district)
		rng.seed=43187+9821*scene+district*113
		var coast=scene==5 and plan.DIRS[district].x>=0
		# The eastern port follows real shore geometry and leaves the quays open.
		for s in [-1,1]:
			var road=457. if coast else 484.
			if coast and plan.DIRS[district].x==0:
				plan.lane(origin+Vector3(-182,0,road*s),593,0,10.)
			else:
				plan.lane(origin+Vector3(0,0,road*s),947,0,10.)
			var offset=-182. if coast and plan.DIRS[district].x==0 else .0
			promenade(plan,origin+Vector3(offset,0,s*road),551. if offset!=0 else 905.,false,10.,district*103+s)
			for k in [-1,1]:
				if coast and plan.DIRS[district].x==0 and k>0: continue
				promenade(plan,origin+Vector3(184.*k,0,s*292),181.,false,16.,district*21+s+3*k)
				promenade(plan,origin+Vector3(292.*k,0,s*132),222.,true,16.,district*57+s+3*k)
				for x in [46,101,154,207,257,334,390,449]:
					if (scene==0 and k>0 and x==46) or (coast and x in [390,449]): continue
					var p=origin+Vector3(k*x,0,s*(road+24.+rng.randf_range(-3.,4.)))
					if rng.randf()<.12: garden(plan,p)
					else: build(plan,p,-s)
				# Houses facing the cross streets, with a large opening for the arcade plaza.
				for x in [52,112,166,224,261]:
					if (s>0 and x==52) or (scene==0 and k>0 and x==52): continue
					var p=origin+Vector3(k*x,0,s*(323.+rng.randf_range(-2.,3.)))
					if scene==4 and k==s and x==166: garden(plan,p)
					else: build(plan,p,-s)
				if not coast:
					plan.lane(origin+Vector3(482*k,0,242*s),483,1,10.)
					for z in [46,104,161,219,341,405]:
						var p=origin+Vector3(k*509,0,s*z)
						if (district+z)%6==0: garden(plan,p)
						else: build(plan,p,-k,true)
				# Infill runs along the inner edges of each district.
				for z in [46,100,159,192]:
					if scene==4 and z==192 and s>0: continue
					if scene==2 and z==192: continue
					var p=origin+Vector3(k*255,0,s*z)
					build(plan,p,k,true)
				if scene in [2,4,5] and not (scene==5 and district in [2,3,4]):
					for z in [51,115,171]:
						if (z==51 and k<0 and s<0) or (scene==4 and s==1 and z==171): continue
						build(plan,origin+Vector3(k*56,0,s*z),-k,true)
	# Fill gaps beside the original city, without encroaching on its canal.
	if scene==1:
		for s in [-1,1]:
			plan.lane(Vector3(-108,0,s*542),624,0,12.)
			for x in range(-382,201,49):
				build(plan,Vector3(x,0,s*570),-s)
				build(plan,Vector3(x,0,s*518),s)
	if scene==2:
		for s in [-1,1]:
			# Curve the row around the glasshouses between z=208 and 258.
			plan.lane(Vector3(241*s,0,0),976,1,10.)
			for z in [-456,-411,-365,-318,-272,-226,-181,-135,-90,-44,2,47,94,141,184,288,343,399,451]:
				build(plan,Vector3(275*s,0,z),-s,true)
	level._finish()
	level=null
	land=null

func garden(plan,p):
	land.piece("sward",p-Vector3.UP*.1,Vector3(35,.46,28),"75884b")
	for j in 5: plan.avenue_tree(p+Vector3(rng.randf_range(-14,14),0,rng.randf_range(-11,11)),rng,1.18)

func build(plan,p,face,side=false):
	var series=OPTIONS[scene]
	var style=series[rng.randi()%series.size()]
	if style==last: style=series[(series.find(style)+2)%series.size()]
	last=style
	counts[style]+=1
	var stories=[2,2,3,1,1,1,2,4][style]
	if style==7: stories=rng.randi_range(3,6)
	if style==5 and rng.randf()<.4: stories=2
	if stories==2: duplexes+=1
	var roof=ROOFS[rng.randi()%ROOFS.size()]
	var face_tint=FACES[rng.randi()%FACES.size()]
	var accent=SHOP[rng.randi()%SHOP.size()]
	var step=4.18 if style!=4 else 7.4
	var width=rng.randf_range(14.1,20.5) if style in [0,1,5] else rng.randf_range(21.,27.1)
	var depth=rng.randf_range(12.1,18.3)
	var flat=style in [1,2,3,6,7]
	var along=Vector3.BACK if side else Vector3.RIGHT
	var front=(Vector3.RIGHT if side else Vector3.BACK)*face
	var up=Vector3.UP
	var lot_size=along*(width+6.6)+up*.32+front.abs()*(depth+12.)
	land.piece("sward" if style in [0,5] else "ground",p+front*2.7-up*.045,lot_size,"77834c" if style in [0,5] else "aeab9c")
	land.piece("shade",p+up*.143,along*(width+5.)+up*.01+front.abs()*(depth+5.),"000000")
	var path_length=19. if side and absf(absf(p.x-roundf(p.x/1320.)*1320.)-255.)<.1 else 13.
	land.piece("ground",p+front*(9.+path_length*.5)+up*.041,along*3.47+up*.21+front.abs()*path_length,"b6ad98")
	if style in [0,1,5]:
		for s in [-1,1]:
			land.box(p+along*s*(width*.5+2.)+up*.69,front.abs()*(depth+9.)+up*1.35+along*.53,"485939")
	if rng.randf()<.7: plan.avenue_tree(p+front*(depth*.5+5.)-along*width*.54,rng,.89)
	if rng.randf()<.22:
		var parking=p+front*(depth*.5+4.)+along*width*.35
		level._car(parking.x,parking.z,["bd5337","c7cabd","395466","47474f"][rng.randi()%4])
	if style in [0,5,1]:
		land.box(p+front*11.+along*(width*.31)+up*.64,along*width*.43+up*1.17+front.abs()*.35,"9f8765")
	var group=level.sections.size()
	lots.append([p,group,stories,style])
	for j in stories:
		var retreat=(3.9 if style==1 and j>0 else (3.4*j if style==6 else (2.1 if style==7 and j==stories-1 else .0)))
		var w=width-retreat
		var deep=depth-retreat*.68
		var foot=p+up*(j*step)-along*(retreat*.45)-front*(retreat*.27)
		var q=foot+up*step*.5
		var size=along*w+up*step+front.abs()*deep
		level._start(q,size,group,group)
		var surface="tower" if style in [1,6,7] or (j==0 and style in [2,3]) else "brick"
		if style==4: surface="zinc"
		level.piece(surface,q,size,face_tint if style!=6 or j>0 else "704838")
		var rim=foot+up*(step-.19)
		level.box(rim,along*(w+.87)+up*.4+front.abs()*(deep+.83),"eee4cf" if style!=5 else "513928")
		var facade=foot+front*(deep*.5+.14)
		if j==0:
			var opening=6.9 if style==4 else (3.5 if style in [2,3] else 2.26)
			var height=4.92 if style==4 else 3.04
			level.box(facade+up*(height*.5),along*(opening+.61)+up*(height+.46)+front.abs()*.41,"433e39")
			level.piece("glass" if style!=4 else "zinc",facade+up*(height*.5)+front*.233,along*opening+up*height+front.abs()*.16,"365065" if style!=4 else "647787")
			level.box(facade+up*(height+.38)+front*1.14,along*(w*.88 if style in [2,3,4] else opening+2.)+up*.52+front.abs()*2.9,accent if style in [2,3,4] else roof)
			if style in [2,3]:
				for s in [-1,1]:
					level.box(facade+up*1.74+along*s*w*.4+front*2.21,Vector3(.34,3.54,.34),"e9dec4")
				level.piece("lamp",facade+up*(height+.38)+front*2.613,along*(w*.76)+up*.15+front.abs()*.1,"ffe5ac")
		elif style in [0,1,2,7]:
			var balcony=facade+along*(w*.18*(1 if j%2 else -1))
			var span=w*(.60 if style!=7 else .37)
			level.box(balcony+front*1.06,along*span+up*.42+front.abs()*2.68,"e4dcc8")
			level.piece("glass",balcony+front*2.34+up*.77,along*span+up*1.25+front.abs()*.15,"406578")
			level.box(balcony+front*2.34+up*1.41,along*(span+.11)+up*.13+front.abs()*.22,"273f49")
		if style in [5,6,7]:
			for s in [-1,1]:
				level.piece("bark" if style==5 else "stone",facade+along*(w*.45*s)+up*step*.5,along*.78+up*step+front.abs()*.84,"654837" if style==5 else "d6c6ab")
		if j<stories-1: continue
		var crown=foot+up*step
		if flat:
			level.piece("zinc",crown+up*.36-along*w*.21,along*(w*.36)+up*.86+front.abs()*(deep*.42),"61717a")
			if style in [1,6]:
				for s in [-1,1]: level.box(crown+up*.67+front*s*deep*.44,along*(w*.93)+up*1.32+front.abs()*.42,"d1b392")
			elif style==3:
				level.box(crown+front*deep*.51+up*.69,along*w*.62+up*1.36+front.abs()*.38,accent)
			else:
				level.piece("zinc",crown+along*w*.26+up*1.22,along*4.3+up*2.48+front.abs()*4.2,"818789")
		else:
			var peak=3.38 if style==4 else (6.45 if scene==4 else 4.65)
			var base_x=size.x
			var slope=atan(2.*peak/base_x)
			level.piece("gable",crown+up*peak*.5,Vector3(base_x,peak,size.z),face_tint)
			for s in [-1,1]:
				var pos=crown+Vector3(s*base_x*.25,peak*.5,0)
				level.piece("slate" if style!=4 else "zinc",pos,Vector3(base_x*.5/cos(slope)+1.42,.51,size.z+1.81),roof,Vector3(0,0,-s*slope))
			# Narrow ascending solids give the pitched roof a walkable silhouette.
			for n in 3:
				var bound=AABB(crown+Vector3(-base_x*.5*(1.-n*.33),n*peak*.333,-size.z*.5),Vector3(base_x*(1.-n*.33),peak*.333,size.z))
				level.sections[level.active].solid.append(bound)
				level.sections[level.active].bounds=level.sections[level.active].bounds.merge(bound)
			level.piece("brick" if style==4 else "stone",crown+Vector3(base_x*.26,peak*.58,-size.z*.21),Vector3(1.48,peak*1.15,1.57),"8a5745")

func promenade(plan,center,extent,vertical,wide,seed_value):
	var side=Vector3.RIGHT if vertical else Vector3.BACK
	var along=Vector3.BACK if vertical else Vector3.RIGHT
	var r=RandomNumberGenerator.new()
	r.seed=seed_value
	var garden=scene in [2,4]
	for s in [-1,1]:
		var curb=center+side*s*(wide*.5+2.25)
		var walk=along*extent+Vector3.UP*.28+side*4.45
		land.piece("sward" if garden else "ground",curb+Vector3.UP*.048,walk,"76804b" if garden else "998e79")
		land.box(curb+Vector3.UP*.16-side*s*2.08,along*extent+Vector3.UP*.24+side*.36,"d4c6af")
		var n=floori(extent/47.)
		for i in n:
			var spot=curb+along*((i+.5)/n-.5)*extent
			if i%4==0 and not garden:
				land.box(spot+Vector3.UP*3.1,Vector3(.19,6.2,.19),"314052")
				land.piece("lamp",spot+Vector3.UP*6.28,Vector3(.53,.87,.53),"ffdc90")
			else:
				var patch=spot+side*s*4.7
				plan.avenue_tree(patch,r,r.randf_range(.83,1.43))
				land.piece("shade",patch+Vector3.UP*.252,Vector3(10.,.02,10.),"000000")
				if i%3==1:
					land.box(patch+Vector3.UP*.81,along*11.6+Vector3.UP*1.6+side*2.9,"485c3e")
