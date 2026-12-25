extends RefCounted
# Small instanced meshes. Unit bounds are scaled by Geometry, including the debris hull.
static func facet(st,a,b,c):
	var normal=(c-a).cross(b-a).normalized()
	if normal.length_squared()<.2: return
	st.set_normal(normal)
	for v in [a,b,c]: st.add_vertex(v)

static func bridge(st,prev,row):
	for i in row.size():
		var j=(i+1)%row.size()
		facet(st,prev[i],row[i],row[j])
		facet(st,prev[i],row[j],prev[j])

static func loft(st,rings):
	var last=[]
	for ring in rings:
		# Width, vertical centre, height and position along the chassis
		var row=[]
		var w=ring[0]
		var y=ring[1]
		var h=ring[2]
		for v in [Vector2(-1,-.28),Vector2(-.87,-.5),Vector2(.87,-.5),Vector2(1,-.28),Vector2(1,.17),Vector2(.86,.43),Vector2(.65,.5),Vector2(-.65,.5),Vector2(-.86,.43),Vector2(-1,.17)]:
			row.append(Vector3(v.x*w,y+v.y*h,ring[3]))
		if not last.is_empty(): bridge(st,last,row)
		if ring==rings.front() or ring==rings.back():
			for i in range(1,row.size()-1): facet(st,row[0],row[i],row[i+1])
		last=row

static func make(kind):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		"saloon":
			loft(st,[[.418,-.08,.61,-.50],[.485,-.02,.76,-.44],[.50,.0,.98,-.25],[.5,.0,1.,.26],[.47,.01,.89,.45],[.426,.0,.72,.5]])
		"canopy":
			loft(st,[[.46,-.46,.06,-.50],[.41,.0,1.,-.17],[.402,.0,1.,.19],[.465,-.43,.15,.50]])
		"gable":
			var front=[Vector3(-.5,-.5,.5),Vector3(.5,-.5,.5),Vector3(0,.5,.5)]
			var rear=[front[0]+Vector3.FORWARD,front[1]+Vector3.FORWARD,front[2]+Vector3.FORWARD]
			facet(st,front[0],front[2],front[1])
			facet(st,rear[0],rear[1],rear[2])
			bridge(st,front,rear)
		"leaf","chip":
			var prev=[]
			var count=11 if kind=="leaf" else 5
			for r in 5:
				var row=[]
				for i in count:
					var a=TAU*i/count+.17*r
					var radius=[0.,.39,.48,.366,0.][r]*(1.+.13*sin(i*31.7+r*2.))
					var h=(r-2)*.25+(.088*sin(a*7.+r) if r>0 and r<4 else .0)
					row.append(Vector3(cos(a)*radius,h,sin(a)*radius))
				if r and kind=="leaf":
					for i in count:
						var j=(i+1)%count
						for v in [prev[i],row[i],row[j],prev[i],row[j],prev[j]]:
							st.set_normal(v.normalized())
							st.add_vertex(v)
				elif r: bridge(st,prev,row)
				prev=row
		"pine":
			for j in 3:
				var start=Vector3.UP*(.1+j*.20)
				for k in 13:
					var a=k*TAU/13.+j
					var v=Vector3.RIGHT.rotated(Vector3.UP,a)
					var w=v.cross(Vector3.UP)
					var end=start+v*(.47-.108*j)*(.91+.14*sin(k*2.+j))-Vector3.UP*(.47+.099*cos(k*8.))
					var tip=end.lerp(start,.32)+Vector3.DOWN*.1
					var side=w*(.175-.035*j)
					facet(st,start,tip-side,end)
					facet(st,start,end,tip+side)
					facet(st,tip+side,end,tip-side)
	return st.commit()
