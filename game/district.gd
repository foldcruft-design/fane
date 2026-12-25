extends "res://geometry.gd"
## Buildings are grouped into independently breakable bays/floors. Detail follows its owner.
const GLASS = "26526e"
const TIN = "a0b3bc"
const GOLD = "ffb129"
const MINT = "9ed4dc"
var rng := RandomNumberGenerator.new()
var sections: Array[Dictionary] = []
var falling: Array[Dictionary] = []
var active := -1
var broken := 0
var site := 0
var landscape: Node3D
var saved_offsets := {}

func _start(p: Vector3, size: Vector3, column: int = -1,group: int = -1):
	_finish()
	active = sections.size()
	sections.append({"bounds":AABB(p-size*.5,size), "center":p, "column":column,
		"pieces":[], "panels":[], "intact":true, "group":group,"holes":[], "solid":[AABB(p-size*.5,size)]})
	saved_offsets = {}
	for kind in parts:
		saved_offsets[kind] = parts[kind].size()

func _finish():
	if active < 0: return
	for kind in parts:
		var first = saved_offsets.get(kind,0)
		for index in range(first,parts[kind].size()):
			sections[active].pieces.append([kind,index])
	active = -1

func _roof_part(p: Vector3,size: Vector3,tint: String,a: float):
	var i=piece("zinc",p,size,tint,Vector3(0,0,a))
	var shape = parts.zinc[i][0]*AABB(-Vector3.ONE*.5,Vector3.ONE)
	var sec = sections[active]
	sec.solid.append(shape)
	sec.panels.append(shape)
	sec.bounds=sec.bounds.merge(shape)

func _hangar(x: float,z: float,num: int,accent: String):
	# A stepped arch over six bays, including skylights and diagonal braces.
	var group = sections.size()
	for b in 6:
		var p = Vector3(x,0,z+(b-2.5)*9)
		var shape = posmod(num+int(x>0),3)
		var h = [16.0 + min(b,5-b)*2.6,14.4,18.3][shape]
		_start(p+Vector3.UP*h*.5,Vector3(47,h,9),-1,group)
		piece("zinc",p+Vector3.UP*h*.5,Vector3(45.8,h,8.99),["758693","586452","80644e"][shape])
		if shape==1:
			for j in range(-6,7):
				var a = j*.159
				var x1 = 26*sin(a)
				var y1 = 26*cos(a)-13
				_roof_part(p+Vector3(x1,h+y1,0),Vector3(4.44,.62,9.26),"57634e" if j%3 else "374f43",-a)
				if b==0 or b==5:
					var wall = p+Vector3(x1,h+y1*.5,0)
					var dim = Vector3(4.24,y1,8.96)
					box(wall,dim,"57634e")
					sections[active].solid.append(AABB(wall-dim*.5,dim))
		if shape==2:
			for k in range(-1,2):
				var roof_p = p+Vector3(k*15.3,h+2.7,0)
				_roof_part(roof_p,Vector3(16.13,.53,9.29),"a39074",.27)
				box(roof_p+Vector3(7.5,-.4,0),Vector3(.51,4.78,8.91),GLASS)
				for s in [-1,1]:
					beam(roof_p+Vector3(-7.5,-2.36,s*4.44),roof_p+Vector3(7.5,2.1,s*4.44),.33,STEEL)
		box(p+Vector3.UP*(h+.2),Vector3(48,.62,9.3),BONE)
		box(p+Vector3.UP*(h+.58),Vector3(34,.22,4),GLASS)
		for s in [-1,1]:
			var q = p+Vector3.RIGHT*23*s
			box(q+Vector3.UP*6,Vector3(.43,11.8,8.2),DARK)
			for k in 5:
				box(q+Vector3(.26*s,1.4+k*2,0),Vector3(.25,1.8,7.85),STEEL)
			box(q+Vector3(0,13,0),Vector3(.75,1.8,9),accent)
			box(q+Vector3(.36*s,h*.5,4.24),Vector3(.77,h,.56),BONE)
			piece("box+",q+Vector3(.42*s,11.7,0),Vector3(.23,.25,5.8),"fff0ba")
			box(p+Vector3(s*21,h+.86,0),Vector3(1.5,.9,9),accent)
		for k in range(-3,4):
			box(p+Vector3(k*5,h+.78,0),Vector3(.32,.23,5.5),TIN)
		if b>0 and b<5:
			# Reinforcement visible when the front bays have broken away.
			for s in [-1,1]:
				var skin = p+Vector3.BACK*4.47*s
				box(skin+Vector3.UP*(h*.5),Vector3(32,h-.48,.16),STEEL)
				for k in range(-2,3):
					box(skin+Vector3(k*7.65,h*.5,.1*s),Vector3(.34,h-.38,.36),TIN)
					box(skin+Vector3(k*7.65,h-4,.1*s),Vector3(6.7,1.56,.36),GLASS)
				for sign_x in [-1,1]:
					beam(skin+Vector3(sign_x*15,1,.29*s),skin+Vector3(0,h-2,.29*s),.62,DARK)
		if b==0 or b==5:
			var sign_z = 1 if b==5 else -1
			var f = p+Vector3.BACK*sign_z*4.55
			box(f+Vector3.UP*7.4,Vector3(28,14.7,.34),DARK)
			for k in 8:
				box(f+Vector3((k-3.5)*3.35,6.53,sign_z*.23),Vector3(3.21,12.6,.24),STEEL if k%2 else "405567")
				box(f+Vector3((k-3.5)*3.35,9.6,sign_z*.39),Vector3(2.94,1.24,.18),MINT)
			box(f+Vector3.UP*14.75,Vector3(45.8,1.4,.74),accent)
			for s in [-1,1]:
				for k in 3:
					box(f+Vector3(18*s,(k+.5)*4,0),Vector3(5,2.26,.5),GLASS)
				box(f+Vector3(s*14.3,7,.35*sign_z),Vector3(.6,14,.62),GOLD)
			_digit(f+Vector3(-19,11,sign_z*.6),num)

func _digit(p: Vector3,n: int):
	box(p,Vector3(5.3,5.9,.26),DARK)
	for c in ["abcdef","bc","abged","abgcd","fgbc","afgcd","afgecd","abc","abcdefg","abcdfg"][n%10]:
		var index = "abcdefg".find(c)
		var d: Vector2 = [Vector2(0,2),Vector2(1,1),Vector2(1,-1),Vector2(0,-2),Vector2(-1,-1),Vector2(-1,1),Vector2.ZERO][index]
		box(p+Vector3(d.x,d.y,0),Vector3(2.35,.42,.42) if d.x==0 else Vector3(.42,2.35,.42),BONE)

func _tower(x: float,z: float,height: int):
	var column = sections.size()
	for n in height:
		var cap = n >= height-2
		var p = Vector3(x,3.25+n*6.5,z)
		var w = 27.0 if cap else 17.0
		_start(p,Vector3(w,6.5,w),column,column)
		box(p,Vector3(w-.4,6.48,w-.4),"567181" if cap else "b3c2c7")
		box(p+Vector3.UP*2.85,Vector3(w+1.4,.77,w+1.4),BONE)
		box(p-Vector3.UP*2.95,Vector3(w+.6,.57,w+.6),HOT if cap else DARK)
		for j in 4:
			var a = j*PI*.5
			var right = Vector3.RIGHT.rotated(Vector3.UP,a)
			var front = Vector3.BACK.rotated(Vector3.UP,a)
			var q = p+front*(w*.5)
			for k in 6:
				var u = q+right*(k-2.5)*w/6
				box(u,Vector3(w/6-.22,4.76,.46),GLASS if (n+j+k)%5 else "57819a",Vector3(0,a,0))
				box(u+Vector3.UP*1.72+front*.23,Vector3(w/6-.23,.16,.17),MINT,Vector3(0,a,0))
				if (k+j+n)%4==0:
					piece("box+",u+Vector3.DOWN*1.8+front*.24,Vector3(w/6-.35,.4,.13),"ffcd88",Vector3(0,a,0))
			box(q+right*w*.5,Vector3(1.0,6.5,1.0),STEEL)
			if not cap:
				box(q-right*w*.34+front*.51,Vector3(1.8,6.5,1.1),HOT,Vector3(0,a,0))
		if n==height-1:
			box(p+Vector3.UP*4,Vector3(13,2.4,11),STEEL)
			piece("ball",p+Vector3.UP*8.4,Vector3(10,10,10),BONE)
			for s in [-1,1]:
				box(p+Vector3(s*10,8,7),Vector3(.32,12,.32),HOT)
				piece("box+",p+Vector3(s*10,14,7),Vector3(.62,.84,.62),RED_LIGHT)
const RED_LIGHT = "ff4032"

func _station(x: float,z: float):
	for i in 4:
		var p = Vector3(x-14+(i%2)*28,0,z-14+floori(i/2.0)*28)
		_start(p+Vector3.UP*9.5,Vector3(22,19,22))
		piece("tube",p+Vector3.UP*9,Vector3(22,18,22),BONE)
		for j in [1,3,7,13,16,18]:
			piece("tube",p+Vector3.UP*j,Vector3(22.5,1.36 if j==13 else .39,22.5),HOT if j==13 else STEEL)
		piece("ball",p+Vector3.UP*17.98,Vector3(21.86,3.6,21.86),TIN)
		piece("ring",p+Vector3.UP*19.3,Vector3(16,3,16),GOLD)
		for s in [-1,1]:
			box(p+Vector3(s*.95,9.5,11.38),Vector3(.27,18.9,.26),GOLD)
		for j in 16:
			box(p+Vector3(0,1.14*j+1,11.38),Vector3(2,.14,.23),GOLD)

func _yard(x: float,z: float):
	for i in 4:
		for j in 3:
			var column = sections.size()
			for k in rng.randi_range(1,3):
				var p = Vector3(x-16+i*10,2.3+k*4.6,z-22+j*20)
				var col = [HOT,"355267","d99c29","378e83"][rng.randi()%4]
				_start(p,Vector3(7,4.6,18),column)
				box(p,Vector3(6.78,4.6,17.8),col)
				for s in [-1,1]:
					for r in 11:
						box(p+Vector3(3.42*s,0,-8+r*1.6),Vector3(.19,4.43,.2),col)
					box(p+Vector3(s*1.67,0,8.94),Vector3(3.2,4.24,.15),STEEL)
					box(p+Vector3(s*.89,0,9.11),Vector3(.16,4.13,.14),TIN)

const Breach = preload("res://breach.gd")
const Batch = preload("res://geometry.gd")
var repairs := {}
var craters := []
var ash := []
var fires := []
var last_event := ""
var face := Vector3.ZERO
var lamp_level := .0
var skin="stone"
var opening=5.65
var hit_tint="898379"
var loosened=[]
var shock_at=Vector3.ZERO
var fallout=0
var detail_level=2
var collapses=[]

func _timber(hit,p):
	var bottom=sections[hit.group]
	var upper=sections[hit.group+1]
	var origin=Vector3(bottom.center.x,0,bottom.center.z)
	var rel=p-origin
	face=Vector3.BACK*signf(rel.z) if absf(rel.z)>absf(rel.x) else Vector3.RIGHT*signf(rel.x)
	if face.is_zero_approx(): face=Vector3.BACK
	var timber=preload("res://collapse.gd").new()
	add_child(timber)
	wrecks.append(timber)
	collapses.append(timber)
	var wall=parts.bark[bottom.pieces.front()[1]][1]
	var roof=Color("53433a")
	for piece_id in upper.pieces:
		if piece_id[0]=="slate": roof=parts.slate[piece_id[1]][1]
	timber.build(origin,p,wall.to_html(false),roof.to_html(false),detail_level)
	for sec in [bottom,upper]:
		_move(sec,Vector3.DOWN*24.,Basis.IDENTITY,.0001)
		sec.holes.append(sec.bounds)
		sec.intact=sec==bottom
		sec.solid=timber.solids if sec.intact else []
		broken+=1
	skin="bark"
	hit_tint=wall.to_html(false)
	last_event="Пролом"
	var side=face.cross(Vector3.UP)
	_debris(p,side)
	_burn(origin+face*5.6+side*2.7+Vector3.UP*1.08,side)
	_burn(origin-side*5.2+Vector3.UP*.93,face)


func set_lamps(level: float):
	lamp_level = level
	super.set_lamps(level)
	for patch in repairs.values(): patch.set_lamps(level)

func _nearest(p: Vector3):
	var best = 1.0
	var result = null
	for sec in sections:
		if not sec.intact: continue
		for b: AABB in sec.solid:
			var dist = p.distance_squared_to(p.clamp(b.position,b.end))
			if dist<best:
				best=dist
				result=sec
	return result

func _breach(hit: Dictionary,p: Vector3):
	var extent: AABB = hit.bounds
	for sec in sections:
		if sec.group==hit.group: extent=extent.merge(sec.bounds)
	var local = p-extent.get_center()
	var normal = (local/(extent.size*.5)).abs().max_axis_index()
	face = Vector3.ZERO
	face[normal] = signf(local[normal])
	var center = p
	center[normal] = extent.get_center()[normal]
	var length = extent.size[normal]+12.
	if normal==1 and length>26.:
		center.y=p.y
		length=25.
	var holes = Breach.channel(center,normal,length,opening,true)
	var chipped_bays=[]
	for section in sections:
		if section.group!=hit.group: continue
		var pierced=false
		for h in holes:
			if section.bounds.intersects(h):
				pierced=true
				break
		if not pierced: continue
		# Release individual panels and trim progressively, leaving the rest of the shell.
		for part in section.pieces:
			if part[0] not in ["box","glass","stone","box+"]: continue
			var piece_data=parts[part[0]][part[1]]
			var tr=piece_data[0]
			var relative=tr.origin-p
			var depth=relative.dot(face)
			var radial=(relative-face*depth).length()
			if absf(depth)>3.4 or radial<opening*.72 or radial>opening*1.72: continue
			if tr.basis.get_scale().length()>13. or rng.randf()>.55: continue
			if section.get("shed",[]).has(part): continue
			if not section.has("shed"): section.shed=[]
			section.shed.append(part)
			chipped_bays.append(part)
			if chipped_bays.size()>=10: break
	for part in chipped_bays:
		var old_tr=parts[part[0]][part[1]][0]
		loosened.append({"k":part[0],"id":part[1],"tr":old_tr,"age":-rng.randf_range(.13,.74),"axis":side_axis(normal),"sign":1 if rng.randf()<.5 else -1,"dir":face})

	var patch = Batch.new()
	var old = repairs.get(hit.group)
	if old: old.free()
	add_child(patch)
	repairs[hit.group]=patch
	for sec in sections:
		if sec.group!=hit.group: continue
		var changed = false
		for b in sec.solid:
			for cut in holes:
				if b.intersects(cut):
					changed=true
					break
			if changed: break
		if changed:
			broken+=1
			var remaining = []
			for b in sec.solid:
				if sec.panels.has(b):
					var shed=false
					for cut in holes:
						if b.intersects(cut): shed=true
					if shed: continue
				remaining.append(b)
			sec.solid=Breach.cut(remaining,holes)
			sec.intact=not sec.solid.is_empty()
		sec.holes.append_array(holes)
		for part in sec.pieces:
			if not sec.get("shed",[]).has(part): Breach.damage_batch(self,part,sec.holes,patch)
	patch.bake()
	patch.set_lamps(lamp_level)
	var side = Vector3.RIGHT if normal!=0 else Vector3.BACK
	var up = Vector3.UP if normal!=1 else Vector3.BACK
	# Blackened concrete, bent strips and fractured ledges around both openings.
	var edge = Batch.new()
	add_child(edge)
	wrecks.append(edge)
	for s in [-1,1]:
		if normal==1 and s<0: continue
		var mouth = p
		mouth[normal] = extent.get_center()[normal]+face[normal]*s*(extent.size[normal]*.5+.09)
		if normal==1: mouth=p
		# Line the exposed edges so the inside of a cut does not show wall windows.
		if normal!=1 and s==1:
			for cut in holes:
				var across = cut.size.dot(side)
				var depth = extent.size[normal]
				for sign_u in [-1,1]:
					var lining = cut.get_center()+side*sign_u*(across*.5-.08)
					lining[normal]=extent.get_center()[normal]
					edge.box(lining,face.abs()*depth+Vector3.UP*cut.size.y+side*.22,"342a26")
				for sign_v in [-1,1]:
					var ledge = cut.get_center()+Vector3.UP*sign_v*cut.size.y*.5
					ledge[normal]=extent.get_center()[normal]
					if cut==holes.front() and sign_v<0 or cut==holes.back() and sign_v>0:
						edge.box(ledge,face.abs()*depth+side*across+Vector3.UP*.19,"2a2423")
		# Match the chipped cross section. Broken aggregate stays close to the torn wall.
		for cut in holes:
			for side_sign in [-1,1]:
				var q=cut.get_center()+side*side_sign*(cut.size.dot(side)*.5)
				q[normal]=mouth[normal]
				if not extent.grow(.42).has_point(q) or q.y<.3: continue
				for j in 3:
					var v=q+up*rng.randf_range(-.48,.48)+side*rng.randf_range(-.24,.24)
					var tint=["433d37","5a4d45","362f2b",hit_tint][rng.randi()%4]
					edge.piece("chip",v,Vector3(.64,.86,.51)*rng.randf_range(.61,1.51),tint,Vector3(.47,j,.23))
				if rng.randf()<.42:
					var mid=q-side*side_sign*.53+face*s*.44
					edge.beam(q,mid,.074,"513b33")
					edge.beam(mid,mid-up*.63-side*side_sign*.27,.062,"45332f")
	edge.bake()
	_debris(p,side)
	var base = p+face*.91+side*1.6
	if normal!=1: base.y=maxf(.51,p.y-opening*.87)
	_burn(base,side)
	last_event = "Пролом"

func side_axis(axis):
	return Vector3.RIGHT if axis!=0 else Vector3.BACK

func _burn(at: Vector3,side: Vector3):
	var fire = preload("res://hearth.gd").new()
	add_child(fire)
	fire.ignite(at,side)
	fires.append(fire)
	if fires.size()>6:
		var old = fires.pop_front()
		if is_instance_valid(old): old.free()

func _debris(p: Vector3,side: Vector3):
	var rubble = Batch.new()
	add_child(rubble)
	wrecks.append(rubble)
	var pit = face.is_zero_approx()
	for i in [24,36,52,68][detail_level]:
		var dim = Vector3(rng.randf_range(.32,1.88),rng.randf_range(.17,.79),rng.randf_range(.45,1.45))
		var at = p+side*rng.randf_range(-4,4)+Vector3.UP*rng.randf_range(-2,3)
		if pit:
			dim *= .51
			at = p+Vector3.RIGHT.rotated(Vector3.UP,i*2.39)*2.5
		var hue=["584e45","393434","766357",hit_tint][i%4]
		var mass=1.
		if not pit:
			at+=face*rng.randf_range(.86,1.9)
			match skin:
				"bark":
					dim=Vector3(rng.randf_range(.77,3.54),.17,.29)
					hue=["6f4936","a37c58","503728"][i%3]
					mass=.67
				"zinc":
					dim=Vector3(rng.randf_range(.57,2.77),.08,rng.randf_range(.76,2.3))
					hue=["6e828c","56636b","44484c"][i%3]
					mass=.81
				"tower","glass":
					if i%2==0:
						hue=["82b2c1","bad4dc","46647a"][i%3]
						dim*=Vector3(.88,.09,.69)
						mass=.36
				"brick":
					if i%3: dim=Vector3(.67,.31,.4)
					hue=["904d3b","854d3c","bda08a"][i%3]
		var shape="chip" if pit or skin=="stone" or (skin=="brick" and i%3==0) else "box"
		var idx = rubble.piece(shape,at,dim,hue)
		var vel = Vector3(rng.randf_range(-7,7),rng.randf_range(2,12),rng.randf_range(-7,7))+face*5.
		vel=(vel+face*4.)/sqrt(mass)
		if pit: vel = (at-p)*rng.randf_range(1.7,4.7)+Vector3.UP*rng.randf_range(7,14)
		fragments.append({"node":rubble,"i":idx,"shape":shape,"dim":dim,"p":at,"v":vel,"angle":Vector3.ZERO,"spin":vel*.39,"mass":mass,"age":.0,"floor":dim.y*.5+rng.randf_range(.19,.62)})
	rubble.bake()

func _ground_hit(p: Vector3):
	var at = Vector3(p.x,0,p.z)
	if site==4 and p.y>1.:
		last_event="Склон"
		return
	var solid = false
	for k in ["ground","sward","province"]:
		for item in landscape.parts.get(k,[]):
			if (item[0]*AABB(-Vector3.ONE*.5,Vector3.ONE)).grow(.04).has_point(at):
				solid=true
				break
	if not solid:
		last_event="Вода"
		return
	last_event="Воронка"
	for pit in craters:
		if pit.at.distance_to(at)<10.: return
	var bowl = Breach.bowl(at,5.)
	add_child(bowl)
	craters.append({"at":at,"rim":bowl})
	if craters.size()>16: craters.pop_front().rim.free()
	_cut_terrain()
	_debris(at+Vector3.UP*2.,Vector3.RIGHT)

func _cut_terrain():
	for part in ash:
		landscape.batches[part[0]].set_instance_transform(part[1],landscape.parts[part[0]][part[1]][0])
	ash.clear()
	if repairs.has(-1): repairs[-1].free()
	repairs.erase(-1)
	if craters.is_empty(): return
	var patch = Batch.new()
	add_child(patch)
	repairs[-1]=patch
	var cuts = []
	for pit in craters:
		cuts.append_array(Breach.channel(pit.at,1,10.,4.47))
	for k in ["ground","sward","province","box","box+"]:
		var list = landscape.parts.get(k,[])
		for i in list.size():
			if list[i][0].origin.y>1.3: continue
			if Breach.damage_batch(landscape,[k,i],cuts,patch): ash.append([k,i])
	patch.bake()

func fracture(p: Vector3):
	shock_at=p
	fallout=0
	skin="stone"
	hit_tint="74685b"
	face = Vector3.ZERO
	var hit = _nearest(p)
	if hit==null:
		_ground_hit(p)
		return
	var first=hit.pieces.front()
	if first:
		skin=first[0]
		hit_tint=parts[skin][first[1]][1].to_html(false)
	opening={"bark":6.2,"brick":5.06,"zinc":5.76,"tower":5.46}.get(skin,5.38)
	if hit.has("barn") and hit.holes.is_empty():
		_timber(hit,p)
		return
	if hit.has("barn"):
		# A second hit can remove surviving posts without rebuilding the original loft.
		for ruin in collapses:
			if ruin.solids!=hit.solid: continue
			for i in range(hit.solid.size()-1,-1,-1):
				var b=hit.solid[i]
				if b.grow(2.6).has_point(p):
					for j in ruin.parts.bark.size():
						if ruin.parts.bark[j][0].origin.is_equal_approx(b.get_center()):
							ruin.batches.bark.set_instance_transform(j,Transform3D(Basis.IDENTITY,Vector3.DOWN*50))
					hit.solid.remove_at(i)
					broken+=1
			break
		face=Vector3.BACK
		_debris(p,Vector3.RIGHT)
		last_event="Обрушение"
		return
	if hit.group>=0:
		_breach(hit,p)
		return
	last_event="Обрушение"
	for sec in sections:
		if not sec.intact: continue
		if sec!=hit and (hit.column<0 or sec.column!=hit.column or sec.center.y<hit.center.y): continue
		sec.intact=false
		broken+=1
		var v = (sec.center-p).normalized()*2.+Vector3.UP*1.2
		var delay=maxf(.0,sec.center.y-hit.center.y)*.035
		falling.append({"sec":sec,"vel":v,"p":sec.center,"age":-.08-delay,"spin":Vector3(.51,-.47,.65),"angle":Vector3.ZERO,"direct":sec==hit})
	_burn(Vector3(p.x,.46,p.z),Vector3.RIGHT)

func _move(sec: Dictionary,pos: Vector3,rot: Basis,scale_factor: float):
	var delta = Transform3D(rot.scaled(Vector3.ONE*scale_factor),pos)
	delta.origin -= delta.basis*sec.center
	for part in sec.pieces:
		var original: Transform3D = parts[part[0]][part[1]][0]
		batches[part[0]].set_instance_transform(part[1],delta*original)

var wrecks: Array[Node3D] = []
var fragments: Array[Dictionary] = []

# After a short tilt, replace each slab with pieces that separate and settle.
func _split(f: Dictionary):
	var rubble = preload("res://geometry.gd").new()
	add_child(rubble)
	wrecks.append(rubble)
	var half = f.sec.bounds.size*.5
	var n = clampi(int((half.x+half.z)*.64),7,25)
	for i in n:
		var dim = Vector3(rng.randf_range(.15,.55)*half.x, rng.randf_range(.24,1.12), rng.randf_range(.16,.71)*half.z)
		var src = f.sec.pieces[i%f.sec.pieces.size()]
		var color: Color = parts[src[0]][src[1]][1]
		var offset = Vector3(rng.randf_range(-.79,.79)*half.x,rng.randf_range(-.4,.4)*half.y,rng.randf_range(-.79,.79)*half.z)
		var p = f.p+offset
		var idx = rubble.box(p, dim,color.darkened(rng.randf_range(.12,.43)).to_html(false))
		var vel = f.vel*.29+offset*.53+Vector3(rng.randf_range(-6,6),rng.randf_range(3,10),rng.randf_range(-6,6))
		fragments.append({"node":rubble,"i":idx,"dim":dim,"p":p,"v":vel,"angle":f.angle,"spin":Vector3(rng.randf_range(-2,2),rng.randf_range(-1,1),rng.randf_range(-2,2)),"age":.0,"floor":dim.y*.5+rng.randf_range(.15,.93)})
	rubble.bake()
	for part in f.sec.pieces:
		batches[part[0]].set_instance_transform(part[1],Transform3D(Basis.from_scale(Vector3.ONE*.0001),Vector3(0,-12,0)))

func _floor_height(p: Vector3):
	for pit in craters:
		var r = Vector2(p.x-pit.at.x,p.z-pit.at.z).length()*.2
		if r<.38: return lerpf(-1.23,-.94,r/.38)
		if r<.73: return lerpf(-.94,.04,(r-.38)/.35)
		if r<.96: return lerpf(.04,1.04,(r-.73)/.23)
		if r<1.19: return lerpf(1.04,.64,(r-.96)/.23)
		if r<1.55: return maxf(.2,lerpf(.64,-.28,(r-1.19)/.36))
	return .2

# Animate broken rails in place until the last attachment lets go.
func _panels(dt):
	for i in range(loosened.size()-1,-1,-1):
		var a=loosened[i]
		a.age+=dt
		if a.age<0: continue
		var t=maxf(0,a.age-.31)
		var rot=Basis(a.axis,a.sign*(smoothstep(.0,.32,a.age)*.77+t*2.45))
		var pos=a.tr.origin+a.dir*(minf(a.age,.35)*2.5+t*2.8)-Vector3.UP*(7.*t*t)
		var limit=_floor_height(pos)+.19
		if pos.y<=limit:
			pos.y=limit
			loosened.remove_at(i)
			fallout+=1
			rot=Basis(a.axis,PI*.5)
		batches[a.k].set_instance_transform(a.id,Transform3D(rot*a.tr.basis,pos))

var debris_impacts=0

# Local broad phase. Each pair is resolved once, even on a dense facade break.
func _debris_contacts():
	var cells={}
	for r in fragments:
		if r.age>2.65: continue
		var cell=Vector3i((r.p/2.).floor())
		var rad=clampf(r.dim.length()*.235,.13,.98)
		var inv=1./maxf(.23,r.get("mass",1.))
		var possible=[]
		# Only neighbour cells touched by the bounding sphere can contribute.
		var lo=Vector3i(((r.p-Vector3.ONE*(rad+.98))*.5).floor())
		var hi=Vector3i(((r.p+Vector3.ONE*(rad+.98))*.5).floor())
		for x in range(lo.x,hi.x+1):
			for y in range(lo.y,hi.y+1):
				for z in range(lo.z,hi.z+1):
					var key=Vector3i(x,y,z)
					if cells.has(key): possible.append_array(cells[key])
		for other in possible:
			var diff=r.p-other.p
			var reach=rad+other.radius
			if diff.length_squared()>=reach*reach: continue
			var n=diff.normalized() if diff.length_squared()>.00001 else Vector3.UP
			var gap=reach-diff.length()
			var relative=r.v-other.v
			var approach=relative.dot(n)
			var total=inv+other.inv
			var correction=n*minf(gap*.42,.16)/total
			r.p+=correction*inv
			other.p-=correction*other.inv
			if approach>=0.: continue
			var tangent=(relative-n*approach).limit_length(-approach*.48)
			var impulse=(-1.21*approach*n-tangent*.6)/total
			r.v+=impulse*inv
			other.v-=impulse*other.inv
			var torque=n.cross(tangent)*.18
			r.spin+=torque
			other.spin+=torque
			debris_impacts+=1
		r.inv=inv
		r.radius=rad
		if not cells.has(cell): cells[cell]=[]
		cells[cell].append(r)

func tick(dt: float):
	for ruin in collapses:
		ruin.tick(dt)
		fallout+=ruin.contacts
		ruin.contacts=0
	_panels(dt)
	for fire in fires:
		if is_instance_valid(fire): fire.tick(dt)
	for i in range(falling.size()-1,-1,-1):
		var f = falling[i]
		f.age += dt
		if f.age < 0: continue
		f.vel.y -= 15.0*dt
		f.p += f.vel*dt
		f.angle += f.spin*dt
		if f.age>(.37 if f.direct else .70) or f.p.y<1.6:
			_split(f)
			falling.remove_at(i)
		else:
			_move(f.sec,f.p,Basis.from_euler(f.angle),1.)
	if fragments.size()>1: _debris_contacts()
	for i in range(fragments.size()-1,-1,-1):
		var r = fragments[i]
		r.age += dt
		var mass=r.get("mass",1.)
		var sub=ceili(dt*60.)
		for frame in sub:
			var step=dt/sub
			r.v.y-=15.5*step
			r.v*=exp(-step*.26/mass)
			var next=r.p+r.v*step
			# Test moving debris against neighbouring collision hulls, including earlier holes.
			if r.age<2.8 and r.v.length_squared()>5. and r.age>.06:
				var contact=sweep(r.p,next)
				if contact.is_finite() and contact.distance_squared_to(r.p)>.000001:
					var direction=Vector3.ZERO
					var major=r.v.abs().max_axis_index()
					direction[major]=-signf(r.v[major])
					next=contact+direction*.05
					r.v=r.v.bounce(direction)*.29
					r.spin*=.52
			r.p=next
			r.angle+=r.spin*step
			var span=(Basis.from_euler(r.angle)*Basis.from_scale(r.dim)).transposed().y.abs()
			var surface=_floor_height(r.p)+(span.x+span.y+span.z)*.5
			if site==4: surface+=hill_height(r.p.x,r.p.z)
			if r.p.y<=surface:
				r.p.y=surface
				if -r.v.y>5. and r.dim.x>.7: fallout+=1
				r.v*=Vector3(.59,-.19/mass**.31,.59)
				r.spin*=.25
				r.angle.x=wrapf(r.angle.x,-PI*.5,PI*.5)*.24
				r.angle.z=wrapf(r.angle.z,-PI*.5,PI*.5)*.24
				var flat=(Basis.from_euler(r.angle)*Basis.from_scale(r.dim)).transposed().y.abs()
				r.p.y+=(flat.x+flat.y+flat.z-span.x-span.y-span.z)*.5
				if absf(r.v.y)<1.65 or r.age>5.:
					fragments.remove_at(i)
					break
		r.node.batches[r.get("shape","box")].set_instance_transform(r.i,Transform3D(Basis.from_euler(r.angle)*Basis.from_scale(r.dim),r.p))

func restore():
	debris_impacts=0
	collapses.clear()
	loosened.clear()
	fallout=0
	for pit in craters: pit.rim.free()
	craters.clear()
	_cut_terrain()
	for patch in repairs.values(): patch.free()
	repairs.clear()
	for fire in fires:
		if is_instance_valid(fire): fire.free()
	fires.clear()
	falling.clear()
	fragments.clear()
	for node in wrecks: node.free()
	wrecks.clear()
	for sec in sections:
		if not sec.intact or not sec.holes.is_empty() or sec.has("shed"):
			sec.solid=sec.initial.duplicate()
			sec.holes.clear()
			sec.erase("shed")
			sec.intact = true
			_move(sec,sec.center,Basis.IDENTITY,1.0)
	broken = 0

# Overridden by the individual level's broad-phase index and topography.
func sweep(_a:Vector3,_b:Vector3) -> Vector3:
	return Vector3.INF

func hill_height(_x,_z):
	return .0
