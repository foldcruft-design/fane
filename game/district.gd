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

func _start(p: Vector3, size: Vector3, column: int = -1):
	_finish()
	active = sections.size()
	sections.append({"bounds":AABB(p-size*.5,size), "center":p, "column":column,
		"pieces":[], "intact":true})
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

func _hangar(x: float,z: float,num: int,accent: String):
	# A stepped arch over six bays, including skylights and diagonal braces.
	for b in 6:
		var p = Vector3(x,0,z+(b-2.5)*9)
		var h = 16.0 + min(b,5-b)*2.6
		_start(p+Vector3.UP*h*.5,Vector3(47,h,9))
		box(p+Vector3.UP*h*.5,Vector3(45.8,h,8.94),"8096a6" if b%2 else "91a3ad")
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
		_start(p,Vector3(w,6.5,w),column)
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

func fracture(p: Vector3):
	# Floor columns lose support; adjacent bays can remain standing.
	var lost_support = {}
	for sec in sections:
		if not sec.intact: continue
		var bounds: AABB = sec.bounds
		var dist = p.distance_to(p.clamp(bounds.position,bounds.end))
		var direct = dist < 12.0
		if not direct and not lost_support.has(sec.column): continue
		if sec.column >= 0: lost_support[sec.column] = true
		sec.intact = false
		broken += 1
		var push = (sec.center-p).normalized()
		var v = (push*9.0+Vector3.UP*10.0) if direct else Vector3(push.x*2,0,push.z*2)
		falling.append({"sec":sec,"vel":v, "p":sec.center,"age":-dist*.012,"spin":Vector3(rng.randf_range(-.9,.9),rng.randf_range(-.6,.6),rng.randf_range(-.7,.7)),"angle":Vector3.ZERO,"direct":direct})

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

func tick(dt: float):
	for i in range(falling.size()-1,-1,-1):
		var f = falling[i]
		f.age += dt
		if f.age < 0: continue
		f.vel.y -= 34.0*dt
		f.p += f.vel*dt
		f.angle += f.spin*dt
		if f.age>(.37 if f.direct else .70) or f.p.y<1.6:
			_split(f)
			falling.remove_at(i)
		else:
			_move(f.sec,f.p,Basis.from_euler(f.angle),1.)
	for i in range(fragments.size()-1,-1,-1):
		var r = fragments[i]
		r.age += dt
		r.v.y -= 44.*dt
		r.p += r.v*dt
		r.angle += r.spin*dt
		if r.p.y<r.floor:
			r.p.y = r.floor
			r.v *= Vector3(.65,-.19,.65)
			r.spin *= .25
			r.angle.x = wrapf(r.angle.x,-PI*.5,PI*.5)*.24
			r.angle.z = wrapf(r.angle.z,-PI*.5,PI*.5)*.24
			if absf(r.v.y)<1.9 or r.age>3:
				fragments.remove_at(i)
		r.node.batches.box.set_instance_transform(r.i,Transform3D(Basis.from_euler(r.angle)*Basis.from_scale(r.dim),r.p))

func restore():
	falling.clear()
	fragments.clear()
	for node in wrecks: node.free()
	wrecks.clear()
	for sec in sections:
		if not sec.intact:
			sec.intact = true
			_move(sec,sec.center,Basis.IDENTITY,1.0)
	broken = 0
