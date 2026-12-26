extends "res://geometry.gd"
## Short-lived, deterministic rigid fragments with a fixed clock. Coordinates are local to the wreck.
var bodies=[]
var age=0.
var accumulator=0.
var hits=0
var random=RandomNumberGenerator.new()
var ground=0.
var airplane=false
var settled=false
var contact_pairs=0
const STEP=1./90.

func fragment(kind,pos,size,tint,vel,weight,rot=Vector3.ZERO,round_part=false):
	var k=piece(kind,pos,size,tint,rot)
	var spin=Vector3(random.randf_range(-4.,4.),random.randf_range(-2.,2.),random.randf_range(-3.,3.))
	bodies.append({"kind":kind,"id":k,"p":pos,"dim":size,"v":vel,"w":spin,"basis":Basis.from_euler(rot),"inv":1./weight,"round":round_part,"radius":minf(1.,size.length()*.28),"rest":0.})

func build(p:Vector3,air:bool,tint:String,seed_id:int):
	position=p
	airplane=air
	ground=.28-p.y
	random.seed=seed_id+333
	var body=Color(tint).darkened(.36).to_html(false)
	if air:
		for i in 16:
			var size=Vector3(random.randf_range(.4,2.1),random.randf_range(.22,1.),random.randf_range(.51,1.9))
			var v=Vector3(random.randf_range(-14,14),random.randf_range(-2.,10.),random.randf_range(-9.,9.))
			fragment("chip",v*.21,size,body if i%2 else STEEL,v,1.4)
	else:
		var under=Vector3(0,ground+.59,0)
		piece("zinc",under,Vector3(10.3,.55,2.37),"312f2c",Vector3(.09,.0,.036))
		for s in [-1,1]:
			box(under+Vector3(0,.41,1.15*s),Vector3(10.4,.51,.16),"493b38")
			for j in 6:
				var x=(j-2.5)*1.78
				var vy=random.randf_range(3.,10.)
				var drift=random.randf_range(-2.,2.)
				var q=Vector3(x,.0,1.32*s)
				fragment("zinc",q,Vector3(1.73,1.46,.13),body,Vector3(x*1.14,vy,drift+4.*s),2.6)
				fragment("chip",q+Vector3.UP*1.22,Vector3(1.17,.71,.12),"7394a1",Vector3(x,vy*1.17,drift+7.*s),.67)
				if j%2==0:
					box(under+Vector3(x,.9,s*1.11),Vector3(.15,2.26,.14),"3c3128",Vector3(.21*s,0,x*.056))
			for k in [-1,1]:
				fragment("tube",Vector3(k*3.1,-.82,s*1.28),Vector3(1.22,.44,1.22),"202326",Vector3(7.*k,5.6,s*3.8),3.7,Vector3(PI*.5,0,0),true)
		for j in 4:
			var x=(j-1.5)*2.65
			fragment("zinc",Vector3(x,1.85,0),Vector3(2.62,.24,2.61),body,Vector3(x*1.09,random.randf_range(6.,12.),random.randf_range(-3.,3.)),5.)
	bake()

func tick(dt):
	if settled: return
	accumulator+=dt
	while accumulator>=STEP and not settled:
		accumulator-=STEP
		advance()
	for b in bodies:
		batches[b.kind].set_instance_transform(b.id,Transform3D(b.basis*Basis.from_scale(b.dim),b.p))

func advance():
	age+=STEP
	var live=0
	for i in bodies.size():
		var b=bodies[i]
		if b.rest>.33: continue
		live+=1
		b.v.y-=17.6*STEP
		b.v*=exp(-STEP*.29*b.inv)
		b.p+=b.v*STEP
		if b.w.length_squared()>.0001:
			b.basis=(Basis(b.w.normalized(),b.w.length()*STEP)*b.basis).orthonormalized()
		if age<2.1:
			for j in range(i):
				var a=bodies[j]
				var delta=b.p-a.p
				var radius=b.radius+a.radius
				if delta.length_squared()>=radius*radius: continue
				var n=delta.normalized()
				var speed=(b.v-a.v).dot(n)
				if speed>=0.: continue
				var impulse=-1.24*speed/(a.inv+b.inv)
				b.v+=n*impulse*b.inv
				a.v-=n*impulse*a.inv
				b.w+=n.cross(b.v)*.05
				a.rest=0.
				contact_pairs+=1
		var m=b.basis*Basis.from_scale(b.dim*.5)
		var corner=-(m*m.transposed().y.sign())
		var floor_y=ground
		if not airplane and absf(b.p.x)<5.1 and absf(b.p.z)<1.16: floor_y+=1.02
		var radius_y=.61 if b.round else -corner.y
		if b.p.y-radius_y>floor_y: continue
		b.p.y=floor_y+radius_y
		var prev=b.v.y
		if prev< -3.: hits+=1
		if b.round:
			b.v.y=maxf(.0,-prev*.39)
			b.v*=Vector3(.987,1.,.987)
			b.w=Vector3(b.v.z,0,-b.v.x)/.61
		else:
			var arm=corner.cross(Vector3.UP)
			var angular=3.3*b.inv/maxf(.25,b.dim.length_squared())
			var speed=b.v.y+b.w.cross(corner).y
			var impulse=maxf(0.,-speed*1.17/(b.inv+arm.length_squared()*angular))
			b.v.y+=impulse*b.inv
			b.w+=arm*impulse*angular
			b.v*=Vector3(.887,.83,.887)
			b.w*=.83
		if b.v.length_squared()+b.w.length_squared()<.46: b.rest+=STEP
		else: b.rest=0.
	settled=live==0 or age>=6.
