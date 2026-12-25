extends "res://geometry.gd"
## Staged timber failure. The near truss gives way first, the far one sheds later.
## Units, gravity and timings are tuned for arcade playback.
var loose=[]
var rng=RandomNumberGenerator.new()
var clock=.0
var solids=[]
var contacts=0
var spine
var stack={}
var puffs=[]
var rest_count=0

func fixed(p,dim,hue):
	piece("bark",p,dim,hue)
	solids.append(AABB(p-dim*.5,dim))

func drop(kind,p,dim,hue,ang,delay,spin,vel):
	var twist=rng.randf_range(-.94,.94)
	spin.y+=twist
	vel+=Vector3(twist*2.4,rng.randf_range(-.25,1.3),rng.randf_range(-1.6,1.75))
	var k=piece(kind,p,dim,Color(hue).darkened(rng.randf_range(.13,.41)).to_html(false),ang)
	loose.append({"i":k,"kind":kind,"start":delay,"p":p,"d":dim,"a":ang,"w":spin,"v":vel,"floor":.21,"bounces":0})

func build(origin:Vector3,hit:Vector3,wall,roof,tier):
	rng.seed=absi(roundi(hit.x*137.+hit.z*231.+hit.y*121.))
	spine=origin
	var charred=Color(wall).darkened(.39).to_html(false)
	var brown=["503427","704b36","946b49","b38b62"]
	piece("shade",origin+Vector3.UP*.29,Vector3(32.,.018,32.),DARK)
	for s in [-1,1]:
		# Surviving wall pieces have corresponding colliders, including the corner posts.
		for bay in 6:
			var z=bay*3.65-9.14
			var foot=origin+Vector3(s*10.36,0,z)
			var dist=foot.distance_to(Vector3(hit.x,0,hit.z))
			var h=clampf(.23*dist+rng.randf_range(-2.,3.2),.36,9.5)
			if dist<5.: h=.24
			fixed(foot+Vector3.UP*h*.5,Vector3(.32,h,3.64),charred if bay%2 else wall)
			if dist>6.:
				var stud=h+rng.randf_range(.27,2.4)
				fixed(foot+Vector3(.19*s,stud*.5,1.66),Vector3(.35,stud,.41),brown[bay%4])
				if h>4.:
					beam(foot+Vector3(-.25*s,.2,-1.69),foot+Vector3(-.24*s,h,1.71),.24,brown[2])
			var delay=.023*dist
			var height=12.58-h
			drop("bark",foot+Vector3.UP*(h+height*.5),Vector3(.24,height,3.63),wall,Vector3.ZERO,delay,Vector3(.24,.17*s,s*1.14),Vector3(-s*2.7,.16,rng.randf_range(-1.,1.)))
			var centre=origin+Vector3(s*5.25,15.07,z)
			var roll=Vector3(0,0,-s*.4444)
			var tilt=Vector3(.32*sin(bay),.28*s,s*(.77+.07*bay))
			var sweep=Vector3(-s*(1.4+sin(bay)),.1,cos(bay))
			# Whole roof strips tilt in sequence. Independent rafters slide underneath.
			drop("slate",centre,Vector3(12.81,.38,3.62),roof,roll,delay+.09,tilt,sweep)
			drop("bark",centre+Vector3(0,-.43,1.44),Vector3(11.62,.39,.38),brown[1],roll,delay+.015,tilt*.91,sweep*1.21)
		for j in 17:
			var x=(j-8)*1.21
			var q=origin+Vector3(x,0,10.94*s)
			var gap=absf(q.x-hit.x)
			var base=clampf(gap*.68-3.6+sin(j*3.2),.15,5.)
			if base>.41: fixed(q+Vector3.UP*base*.5,Vector3(1.19,base,.31),charred)
			var total=17.6-absf(x)*.477
			for i in 2:
				var h=(total-base)*.5
				var at=q+Vector3.UP*(base+h*(.5+i))
				var r=at.distance_to(hit)
				var impulse=(at-hit).normalized()*minf(8.,29./(1.+r))
				impulse.z+=s*rng.randf_range(-3.2,3.4)
				drop("bark",at,Vector3(1.18,h,.22),brown[(j+i)%4] if gap<5. else wall,Vector3.ZERO,r*.021,Vector3(s*rng.randf_range(.76,2.51),rng.randf_range(-.53,.61),sin(j)*.82),impulse)
		for j in 4:
			var q=origin+Vector3(s*5.,12.32,j*6.66-10)
			drop("bark",q,Vector3(9.98,.49,.42),brown[j],Vector3.ZERO,q.distance_to(hit)*.021,Vector3(.12,.22,.77*s),Vector3(s,.7,1.))
	for i in 6+2*tier:
		var q=origin+Vector3(rng.randf_range(-10,10),1.,rng.randf_range(-10,10))
		puffs.append([q,.94+q.distance_to(hit)*.025+rng.randf()*.65])
		piece("dust",q,Vector3.ONE*.001,BONE)
	bake()
	meshes.dust.material.set_shader_parameter("sediment",true)

func tick(dt):
	if clock>5. and loose.is_empty(): return
	clock+=dt
	meshes.dust.material.set_shader_parameter("age",clock)
	for i in puffs.size():
		var a=clampf((clock-puffs[i][1])*.48,.0,1.)
		var q=puffs[i][0]+Vector3(1.4,4.,1.)*a
		batches.dust.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*maxf(.001,13.*sin(PI*a))),q))
	var n=ceili(dt*60.)
	for i in range(loose.size()-1,-1,-1):
		var f=loose[i]
		if f.start>clock: continue
		var thick_axis=f.d.min_axis_index()
		for sub in n:
			var t=dt/n
			f.v.y-=15.9*t
			f.v*=exp(-t*.16)
			f.p+=f.v*t
			f.a+=f.w*t
			# Project oriented half axes onto the floor. Flatten along the thin axis on impact.
			var rot=Basis.from_euler(f.a)
			var reach=(rot*Basis.from_scale(f.d)).transposed().y.abs()
			var radius=(reach.x+reach.y+reach.z)*.5
			var cell=Vector2i(floori(f.p.x/3.5),floori(f.p.z/3.5))
			var level=maxf(f.floor,stack.get(cell,.21))
			if f.p.y-radius>level: continue
			if f.bounces==0: contacts+=1
			f.bounces+=1
			f.floor=level
			f.v*=Vector3(.54,-.17,.54)
			f.w*=.26
			var x0=PI*.5 if thick_axis==2 else .0
			var z0=PI*.5 if thick_axis==0 else .0
			f.a.x=x0+wrapf(f.a.x-x0,-PI*.5,PI*.5)*.24
			f.a.z=z0+wrapf(f.a.z-z0,-PI*.5,PI*.5)*.24
			var settle=f.bounces>=3 or absf(f.v.y)<1.17
			if settle:
				f.a.x=x0+rng.randf_range(-.132,.132)
				f.a.z=z0+rng.randf_range(-.22,.22)
				stack[cell]=minf(2.15,level+f.d[thick_axis]*1.17)
				rest_count+=1
				loose.remove_at(i)
			rot=Basis.from_euler(f.a)*Basis.from_scale(f.d)
			var axes=rot.transposed().y.abs()
			f.p.y=level+.5*(axes.x+axes.y+axes.z)
			if settle: break
		batches[f.kind].set_instance_transform(f.i,Transform3D(Basis.from_euler(f.a)*Basis.from_scale(f.d),f.p))
