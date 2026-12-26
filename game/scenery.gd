extends Node3D
# Load detail in cells close to the camera. Distant landscape is maintained separately.
const Batch=preload("res://geometry.gd")
var game
var cells={}
var delay=.0
var detail=2
var trees={}
var completed=Vector3i(0,0,-1)
func build(g):
	game=g
	for item in g.district.landscape.parts.get("bark",[]):
		var p=item[0].origin
		var key=Vector2i(floori(p.x/68.),floori(p.z/68.))
		if not trees.has(key): trees[key]=[]
		trees[key].append(Vector3(p.x,.19,p.z))
func refresh(dt):
	delay-=dt
	if delay>0:return
	delay=.094
	var pos=game.camera.position
	var center=Vector2i(floori(pos.x/68.),floori(pos.z/68.))
	var radius=1 if detail<2 else 2
	var key3=Vector3i(center.x,center.y,detail)
	if pos.y>110. or (game.phase==game.Phase.FLIGHT and game.fast):
		delay=.22
		return
	if completed==key3: return
	for key in cells.keys():
		if (key-center).length()>radius+1.14 or detail==0:
			cells[key].queue_free()
			cells.erase(key)
	if detail==0:
		completed=key3
		return
	for r in range(radius+1):
		for x in range(-r,r+1):
			for z in range(-r,r+1):
				var key=center+Vector2i(x,z)
				if cells.has(key) or not trees.has(key): continue
				var cell=Batch.new()
				add_child(cell)
				cells[key]=cell
				var rng=RandomNumberGenerator.new()
				rng.seed=abs(key.x*3817+key.y*97457)
				for p in trees[key]:
					for k in 3:
						var q=p+Vector3(rng.randf_range(-2,2),.46,rng.randf_range(-2,2))
						cell.piece("leaf",q,Vector3(1.63,1.28,1.77),"495c2b")
					for k in 14:
						var q=p+Vector3(rng.randf_range(-3,3),.32,rng.randf_range(-3,3))
						cell.piece("pine",q,Vector3(.17,.75,.16),"697d38",Vector3(.17,k,.18))
				cell.bake(false)
				for batch in cell.get_children(): batch.visibility_range_end=[0,72,125,165][detail]
				return
	completed=key3
