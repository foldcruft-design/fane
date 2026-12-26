extends RefCounted

func run(game,render: bool):
	if render:
		await _capture(game,"01-deck")
		game.launch()
		for i in 34: game.step(1./60)
		await _capture(game,"02-base")
		for i in 290:
			game.step(1./60)
			if game.phase==game.Phase.IMPACT: break
		for i in 32: game.step(1./60)
		await _capture(game,"03-impact")
		for i in 235: game.step(1./60)
		await _capture(game,"11-breach")
		game.launch()
		game.aim=Vector2(0,.61)
		for i in 360: game.step(1./60)
		await _capture(game,"12-crater")
		game.deck()
		game.select(1)
		game.set_light(1)
		await _capture(game,"04-wing")
		game.load_site(1)
		game.launch()
		game.aim = Vector2(.055,-.5)
		for i in 51: game.step(1./60)
		await _capture(game,"05-city")
		game.set_light(2)
		await _capture(game,"06-night")
		game.set_light(0)
		game.launch()
		for i in 1450:
			game.step(1./60)
			if game.phase==game.Phase.IMPACT: break
		for i in 310: game.step(1./60)
		await _capture(game,"13-city-fire")
		game.inspected=true
		game.inspect=Vector2(.01,-.24)
		game.step(.016)
		await _capture(game,"14-opening")
		game.deck()
		game.select(3)
		game.set_light(0)
		game.load_site(2)
		game.elevation=.22
		game._deck_pose()
		await _capture(game,"07-delta")
		game.launch()
		game.aim = Vector2(-.071,-.33)
		for i in 99: game.step(1./60)
		await _capture(game,"08-village")
		game.toggle_pause()
		await _capture(game,"09-options")
		game.deck()
		game.select(2)
		await _capture(game,"10-silver")
		for site in 6:
			game.load_site(site)
			game.set_light([0,1,0,3,0,1][site])
			game.atlas()
			for i in 48: game.step(.036)
			await _capture(game,"%02d-%s"%[15+site,["base","centre","fields","works","ridge","docks"][site]])
		game.load_site(1)
		game.set_light(0)
		game.tour()
		for i in 602: game.step(.031)
		await _capture(game,"21-street")
		game.set_light(2)
		game.lighting.mode=2
		for i in 95: game.step(.033)
		await _capture(game,"22-rain")
		game.pause_menu()
		game.ui._action("audio")
		await _capture(game,"23-mixer")
		game.toggle_pause()
		game.lighting.mode=0
		game.set_light(0)
		game.workshop()
		game.lab.restore(true)
		game.lab.pick(game.get_viewport().get_visible_rect().size*.5)
		await _capture(game,"24-workshop")
		game.lab.dismantle()
		for i in 32: game.step(.032)
		await _capture(game,"25-strip")
		game.atlas()
		game.load_site(1)
		game.set_light(1)
		game.select(1)
		game.ui._action("sim")
		await _capture(game,"26-cabin")
		game.ui._action("preview")
		await _capture(game,"27-marker")
		game.ui._action("go")
		for i in 38: game.step(.03)
		await _capture(game,"28-count")
		var d=game.director
		for i in 4:
			for j in 400:
				game.step(.025)
				if d.progress>=[.24,.47,.68,.982][i]: break
			await _capture(game,["29-chase","30-track","31-top","32-close"][i])
		for j in 80:
			game.step(.017)
			if game.phase==game.Phase.IMPACT: break
		for j in 13: game.step(.019)
		await _capture(game,"33-flash")
		for j in 109: game.step(.036)
		game.ui._action("post")
		await _capture(game,"34-end")
		game.deck()
		game.load_site(2)
		game.set_light(0)
		game.select(0)
		game.launch()
		var taken=false
		for j in 800:
			game.step(.016)
			if game.phase==game.Phase.IMPACT: break
			if not taken and game.plane.position.z< -32.:
				taken=true
				await _capture(game,"35-approach")
		game.inspected=true
		game.inspect=Vector2(.16,-.13)
		for j in 25: game.step(.02)
		await _capture(game,"36-fracture")
		for j in 42: game.step(.02)
		await _capture(game,"37-falling")
		for j in 220: game.step(.025)
		await _capture(game,"38-village")
		game.ui._action("clean")
		game.inspect=Vector2(-.66,.25)
		game.step(.03)
		await _capture(game,"39-ruins")
		game.deck()
		game.load_site(1)
		game.tour()
		for j in 140: game.step(.026)
		var hero=game.town.cars[0].node
		game.camera.position=hero.global_transform*Vector3(5.2,2.21,-5.3)
		game.camera.look_at(hero.position+Vector3.UP)
		game.ui.hide()
		await _capture(game,"40-cars")
		game.load_site(4)
		game.set_light(3)
		game.camera.position=Vector3(19,81,226)
		game.camera.look_at(Vector3(-148,54,-109))
		await _capture(game,"41-summit")
		game.load_site(2)
		game.set_light(0)
		game.camera.position=Vector3(14,9,-51)
		game.camera.look_at(Vector3(0,8,-90))
		await _capture(game,"42-barn")
		game.set_light(2)
		game.camera.position=Vector3(5.356,17.08,-44.86)
		game.camera.look_at(Vector3(0,6.41,-78.55))
		game.camera.fov=62.
		await _capture(game,"43-before")
		game.district.fracture(Vector3(0,12,-78.55))
		for j in 290: game.district.tick(.022)
		await _capture(game,"44-after")
		game.ui.show()
		game.load_site(1)
		game.set_light(0)
		game.lighting.mode=0
		game.fighters=true
		game.zone(1)
		game.atlas()
		await _capture(game,"45-district")
		game.ui._action("sectors")
		await _capture(game,"46-map")
		game.ui._action("zone1")
		game.arena()
		for j in 35: game.step(.016)
		await _capture(game,"47-arcade")
		var a=game.arcade
		a.tap(game.camera.unproject_position(a.actors[2].node.position))
		for j in 22: game.step(.016)
		await _capture(game,"48-coach")
		a.tap(game.camera.unproject_position(a.actors[1].node.position))
		for j in 27: game.step(.016)
		await _capture(game,"49-sky")
		a.elapsed=74.99
		game.step(.02)
		await _capture(game,"50-record")
		game.deck()
		game.select(0)
		game.launch()
		for j in 42: game.step(.016)
		await _capture(game,"51-sortie")
		game.ui.hide()
		var jet=a.actors[0].node
		game.camera.position=jet.global_transform*Vector3(14.,6.1,14.4)
		game.camera.look_at(jet.position)
		game.camera.fov=31.
		await _capture(game,"53-racer")
		game.camera.position=jet.global_transform*Vector3(-14.,6.7,-13.1)
		game.camera.look_at(jet.position)
		await _capture(game,"54-afterburner")
		game.ui.show()
		game.ui.held["boost"]=1
		for j in 28: game.step(1./60.)
		await _capture(game,"57-boost")
		game.ui.hide()
		game.atlas()
		game.camera.position=game.district.frontier.anchor(1)+Vector3(-173,21.,-275)
		game.camera.look_at(game.district.frontier.anchor(1)+Vector3(-126,5.,-325))
		game.camera.fov=52.
		await _capture(game,"55-boulevard")
		game.ui.show()
		game.load_site(5)
		game.zone(2)
		game.atlas()
		await _capture(game,"52-island")
		game.ui.hide()
		game.load_site(2)
		game.set_light(1)
		game.zone(3)
		var center=game.district.frontier.anchor(3)
		game.camera.position=center+Vector3(-188.,14.,278.)
		game.camera.look_at(center+Vector3(-152,5.,321.))
		game.camera.fov=43.
		await _capture(game,"56-villas")
		game.sound.quiet()
		await game.get_tree().create_timer(.22).timeout
		game.get_tree().quit()
		return
	# Spin each display through three elevations and check its projected vertical margins.
	for id in 4:
		game.select(id)
		for height in [-.14,.22,.55]:
			game.elevation=height
			for turn in 24:
				game.orbit = TAU*turn/24.
				game._deck_pose()
				var to_view = game.camera.transform.affine_inverse()*game.plane.transform
				for vertex in game.silhouette:
					var v = to_view*vertex
					var normalized_y = v.y/(-v.z*tan(deg_to_rad(game.camera.fov)*.5))
					assert(normalized_y>-.481 and normalized_y<.691)
	game.deck()
	print("288 HANGAR ANGLES PASSED")
	for site in 6:
		if game.site!=site: game.load_site(site)
		print("stats map ",site," sections ",game.district.sections.size())
		for model in 4:
			game.select(model)
			game.launch()
			assert(game.town.visible)
			assert(game.sound.motor.stream==game.sound.library[game.sound.MOTORS[model]])
			var car=game.town.cars[1]
			var origin=car.node.position
			game.toggle_pause()
			game.step(.2)
			assert(game.elapsed==0)
			game.toggle_pause()
			for i in 1450:
				game.step(1./60)
				if game.phase==game.Phase.IMPACT: break
			assert(game.phase==game.Phase.IMPACT and game.last_break>=2)
			assert(game.town.visible and car.node.position!=origin)
			assert(game.district.last_event=="Пролом")
			assert(game.district.sweep(game.impact+Vector3.BACK*3.,game.impact+Vector3.FORWARD*57.)==Vector3.INF)
			if site==1:
				var intact_top = game.impact+Vector3.UP*24.
				assert(game.district.sweep(intact_top+Vector3.BACK*8,intact_top+Vector3.FORWARD*32)!=Vector3.INF)
			print("map ",site," craft ",model," segments ",game.last_break)
			for i in 170: game.step(1./30)
			assert(game.district.falling.is_empty() and not game.district.wrecks.is_empty())
			assert(is_instance_valid(game.district.fires[0]))
			if site in [2,4] and model==0:
				var ruin=game.district.collapses.front()
				assert(ruin.loose.is_empty() and ruin.rest_count==112)
				assert(not ruin.solids.is_empty())
				game.sound.crackle(1.)
				assert(game.sound.fire_loop.playing and game.sound.last.has("timber"))
				await _controls(game)
				game.ui._action("freeze")
				var then=game.elapsed
				game.step(.2)
				assert(then==game.elapsed)
				game.ui._action("quarter")
				game.ui._action("lens")
				game.step(.2)
				assert(is_equal_approx(game.elapsed-then,.05) and game.camera.fov<50)
				game.ui._action("clean")
				await _controls(game)
				assert(game.ui.buttons.is_empty())
				game.ui._gesture(0,Vector2(440,360),true)
				game.ui._gesture(0,Vector2(440,360),false)
				assert(not game.clean_view)
				print("TIMBER AND REVIEW PASSED ",ruin.rest_count)
			game.ui._action("replay")
			assert(game.district.broken==0)
			for i in 1100:
				if not game.replay: break
				game.step(1./60)
			assert(not game.replay and game.district.broken>=2)
			game.ui._action("restore")
			assert(game.district.sweep(game.impact+Vector3.BACK*3.,game.impact+Vector3.FORWARD*15.)!=Vector3.INF)
			assert(game.district.fires.is_empty() and game.district.repairs.is_empty())
			assert(game.district.broken==0 and game.phase==game.Phase.DECK)
			assert(game.district.wrecks.is_empty() and game.district.fragments.is_empty())
			await game.get_tree().process_frame
		game.launch()
		game.aim=Vector2(0,.61)
		for frame in 360: game.step(1./60)
		assert(game.phase==game.Phase.IMPACT and game.district.craters.size()==1)
		assert(game.district.last_event=="Воронка" and not game.district.ash.is_empty())
		game.ui._gesture(0,Vector2(437,250),true)
		game.ui._drag(0,Vector2(471,250),Vector2(34,0))
		assert(game.inspected and game.inspect.x<0.)
		game.ui.release_all()
		game.launch()
		assert(game.district.craters.size()==1)
		game.ui._action("restore")
		assert(game.district.craters.is_empty() and game.district.ash.is_empty())
	print("PERSISTENT DAMAGE PASSED")
	for mirror in [false,true]:
		game.left_hand = mirror
		game.launch()
		await game.get_tree().process_frame
		await game.get_tree().process_frame
		var point = game.ui.buttons.boost.get_center()
		var stick = game.ui.stick
		game.ui._gesture(0,stick,true)
		game.ui._drag(0,stick+Vector2(60,-40),Vector2(60,-40))
		game.ui._gesture(1,point,true)
		for i in 25: game.step(.016)
		assert(game.yaw<0 and game.pitch>0 and game.fast)
		game.ui._gesture(2,Vector2(game.ui.w*.5,80),true)
		game.ui._drag(2,Vector2(400,200),Vector2(103,19))
		game.step(.02)
		assert(not game.look_offset.is_zero_approx())
		game.ui._gesture(2,Vector2(400,200),false)
		assert(game.look_goal.is_zero_approx())
		game.toggle_pause()
		assert(game.aim.is_zero_approx() and not game.fast)
	await _world(game)
	await _cinema(game)
	await _audio(game)
	await _arcade(game)
	_pursuit(game)
	game.sound.quiet()
	await game.get_tree().create_timer(.31).timeout
	print("FLIGHT TEST PASSED")
	game.get_tree().quit()

func _capture(game,name: String):
	game.ui.queue_redraw()
	await game.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image = game.get_viewport().get_texture().get_image()
	var result = image.save_png(OS.get_environment("PREVIEW_DIR")+"/"+name+".png")
	assert(result==OK)

func _world(g):
	var capture=AudioEffectCapture.new()
	capture.buffer_length=.5
	AudioServer.add_bus_effect(0,capture)
	g.sound.update(.12,false)
	g.sound.click.play()
	await g.get_tree().create_timer(.32).timeout
	var signal_peak=.0
	var samples=capture.get_frames_available()
	for frame in capture.get_buffer(samples): signal_peak=maxf(signal_peak,frame.length())
	print("MIX ",samples," peak ",signal_peak)
	assert(signal_peak>.00001)
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	assert(g.sound.library.size()==23)
	for k in g.sound.library:
		assert(g.sound.library[k].get_length()>.19)
		assert(g.sound.library[k].instantiate_playback())
	for i in 6:
		g.load_site(i)
		g.atlas()
		g.step(.04)
		assert(g.town.visible and not g.plane.visible)
		g.tour()
		var car=g.town.cars[0]
		var start=car.node.position
		for j in 682:
			g.step(.05)
		print("street ",i," passes ",g.town.crossings," waits ",g.town.stopped," cars ",g.town.cars.size())
		assert(g.town.crossings>0 and g.town.stopped>0)
		assert(car.node.position.distance_to(start)>2)
		g.ui._action("pause")
		assert(g.phase==g.Phase.PAUSED)
		g.ui._action("pause")
		g.workshop()
		g.lab.restore(true)
		g.lab.pick(g.get_viewport().get_visible_rect().size*.5)
		var chosen=g.lab.selected
		assert(chosen>=0)
		g.lab.dismantle()
		g.lab.update(.56)
		assert(not g.lab.modules[chosen].node.visible)
		assert(g.lab.modules[chosen].body.collision_layer==0)
		g.atlas()
		g.workshop()
		assert(g.lab.removed.has(chosen))
		g.lab.restore(false)
		assert(g.lab.modules[chosen].body.collision_layer==1)
		g.atlas()
		g.sound.clear_street()
		await g.get_tree().process_frame
	for q in 4:
		g.quality=q
		g.apply_quality()
		assert(g.detail.detail==q and g.town.quality==q)
	g.lighting.mode=2
	for i in 90: g.step(.04)
	assert(g.lighting.wet>.95)
	g.lighting.cycle=true
	g.lighting.cycle_time=47.
	var old=g.lighting.style
	g.step(.08)
	assert(g.lighting.style!=old)
	print("WORLD TEST PASSED")

func _controls(g):
	g.ui.queue_redraw()
	await g.get_tree().process_frame
	await g.get_tree().process_frame
	var v=g.ui
	var screen=Rect2(Vector2.ZERO,v.size).grow(1.)
	for k in v.buttons:
		assert(screen.encloses(v.buttons[k]),"outside screen "+k)
		for other in v.buttons:
			if other!=k: assert(not v.buttons[k].intersects(v.buttons[other]),"overlap "+k+" "+other)

func _cinema(g):
	g.lighting.cycle=false
	g.lighting.mode=0
	g.quality=2
	g.apply_quality()
	g.atlas()
	await _controls(g)
	assert(g.ui.buttons.has("sim"))
	var center=g.ui.buttons.sim.get_center()
	g.ui._gesture(0,center,true)
	g.ui._gesture(0,center,false)
	assert(g.phase==g.Phase.CAB and g.town.visible and g.director.cabin.visible)
	await _controls(g)
	var d=g.director
	g.ui._action("cabmap")
	assert(g.site==0)
	g.ui._action("preview")
	assert(d.overview)
	g.ui._action("preview")
	assert(not d.overview)
	var shots=0
	for site in 6:
		if g.site!=site: g.ui._action("cabmap")
		assert(site==g.site)
		g.ui._action("preview")
		assert(d.overview and g.camera.projection==Camera3D.PROJECTION_ORTHOGONAL)
		await _controls(g)
		for index in [1,0]:
			var pin=g.camera.unproject_position(d.map_pin(index))
			assert(g.ui.buttons["pin"+str(index)].has_point(pin))
			g.ui._gesture(0,pin,true)
			g.ui._gesture(0,pin,false)
			assert(d.target==index and d.marker==d.MARKERS[site][index])
		for choice in 2:
			if choice!=d.target: g.ui._action("target")
			for model in 4:
				if model!=g.model:
					g.select(model)
					d.focus()
				var prior=g.sound.detonations
				g.ui._action("go")
				assert(g.camera.projection==Camera3D.PROJECTION_PERSPECTIVE)
				g.step(.5)
				assert(not d.fired and g.town.visible)
				g.toggle_pause()
				var t=d.timed
				g.step(.2)
				assert(t==d.timed)
				g.toggle_pause()
				if model==0:
					var last=g.START
					for j in 127:
						var at=d.path.sample_baked((j+1.)*d.path.get_baked_length()/128,true)
						assert(g.district.sweep(last,at)==Vector3.INF)
						last=at
				var seen={}
				for i in 500:
					g.step(.06)
					if d.fired:
						seen[d.actual]=true
						assert(g.camera.position.is_finite() and g.camera.basis.is_finite())
					if g.phase==g.Phase.IMPACT: break
				assert(seen.size()==5 and g.phase==g.Phase.IMPACT)
				assert(g.sound.detonations==prior+1 and g.last_break>=1)
				assert(g.impact.is_equal_approx(d.marker) and g.district.last_event=="Пролом")
				assert(g.district._nearest(d.marker)==null)
				if not site and not model and not choice:
					await _controls(g)
					for i in 4:
						g.ui._action("post")
						g.step(.05)
						assert(d.after==(i+1)%4)
					g.ui._action("repeat")
					assert(d.fired and g.district.broken==0)
					await _controls(g)
					for i in 5:
						g.ui._action("shot")
						g.step(.03)
						assert(d.shot==(i+1)%5)
					g.ui.held.slow=1
					g.step(.05)
					assert(g.slow)
					g.ui.release_all()
					for j in 360:
						if not d.running: break
						g.step(.05)
					assert(g.phase==g.Phase.IMPACT and g.sound.detonations==prior+2)
				shots+=1
				g.ui._action("sim")
				await g.get_tree().process_frame
		print("Film set ",site," complete")
	g.atlas()
	assert(not d.active and not d.cabin.visible)
	print(shots," CINEMA TESTS PASSED")

func _audio(g):
	g.sound.quiet()
	await g.get_tree().create_timer(.25).timeout
	var capture=AudioEffectCapture.new()
	capture.buffer_length=.7
	var bus=AudioServer.get_bus_index("Effects")
	AudioServer.add_bus_effect(bus,capture)
	var motor_set=[]
	for i in 4:
		g.select(i)
		g.launch()
		capture.clear_buffer()
		await g.get_tree().create_timer(.25).timeout
		var peak=0.
		for frame in capture.get_buffer(capture.get_frames_available()): peak=maxf(peak,frame.length())
		print("MOTOR ",i," peak ",peak)
		assert(peak>.0001 and not motor_set.has(g.sound.motor.stream))
		motor_set.append(g.sound.motor.stream)
		g.sound.quiet()
		await g.get_tree().create_timer(.1).timeout
	capture.clear_buffer()
	g.sound.detonate(Vector3(0,22,-560))
	await g.get_tree().create_timer(.39).timeout
	var peak=0.
	for frame in capture.get_buffer(capture.get_frames_available()): peak=maxf(peak,frame.length())
	print("BLAST peak ",peak)
	assert(peak>.05)
	AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
	g.sound.quiet()
	print("AUDIO TEST PASSED")

func _arcade(g):
	var ui=g.ui
	var a=g.arcade
	var ft=preload("res://frontier.gd")
	for i in 6:
		g.load_site(i)
		g.atlas()
		assert(g.district.frontier.plots.size()==128)
		var q=g.district.frontier.quarters
		assert(q.lots.size()>360 and q.duplexes>65)
		print("Streets ",i," buildings ",q.lots.size()," two-storey ",q.duplexes," variants ",q.counts)
		for lot in q.lots:
			var sec=g.district.sections[lot[1]]
			assert(sec.intact and sec.pieces.size()>=4)
			var extent=sec.bounds.grow(.5)
			var lo=g.district._cell(extent.position)
			var hi=g.district._cell(extent.end)
			for x in range(lo.x,hi.x+1):
				for z in range(lo.y,hi.y+1):
					for index in g.district.buckets.get(Vector2i(x,z),[]):
						if index>=lot[1]: continue
						var other=g.district.sections[index].bounds
						assert(other.size.y<=1.8 or not extent.intersects(other))
			assert(g.district.sweep(lot[0]+Vector3.UP*16.,lot[0]+Vector3.UP*1.)!=Vector3.INF)
		assert(g.district.batches.box.blocks.size()>3)
		assert(g.district.frontier.stops.size()==8)
		for j in range(1,9):
			g.zone(j)
			assert(ft.sector(g.takeoff())==j and ft.sector(g.camera.position)==j)
			assert(g.district.sweep(g.takeoff(),g.takeoff()+Vector3.FORWARD*23.)==Vector3.INF)
			g.arena()
			assert(ft.sector(g.camera.position)==j)
			g.step(.03)
			g.atlas()
		g.district.fracture(ft.anchor(1)+Vector3(-244,.64,339))
		assert(g.district.craters.size()==1)
		# Force a reproducible head-on contact in a normally diverging debris ring.
		var left=g.district.fragments[0]
		var right=g.district.fragments[1]
		left.p=ft.anchor(1)+Vector3(-244,8,339)
		right.p=left.p+Vector3.RIGHT*.16
		left.v=Vector3.RIGHT*2.
		right.v=Vector3.LEFT*2.
		g.step(.01)
		assert(left.v.x<right.v.x)
		for j in 50: g.step(.02)
		print("Outer map ",i," contacts ",g.district.debris_impacts)
		assert(g.district.debris_impacts>0)
		g.district.restore()
	await _controls(g)
	ui._action("sectors")
	await _controls(g)
	assert(ui.buttons.has("zone8"))
	# The preceding free-flight tests already discovered the centre of this map.
	# Start the collection check with an empty slot, as on first installation.
	g.visits[g.site]=0
	ui._action("zone2")
	g.tour()
	assert(ft.sector(g.tourist)==2 and g.found_count()==0)
	g.explore_district(ft.anchor(2)+Vector3.UP*31.,.01)
	g.explore_district(ft.anchor(2)+Vector3.UP*29.,.02)
	assert(g.found_count()==1 and g.discovered==2)
	for id in 9: g.explore_district(ft.anchor(id),.01)
	assert(g.found_count()==9)
	await _controls(g)
	g.deck()
	await _controls(g)
	g.launch()
	assert(g.plane.position==g.takeoff() and a.actors.size()==1)
	g.atlas()
	ui._action("arena")
	await _controls(g)
	assert(a.actors.size()==3 and not g.fighters)
	for actor in a.actors: assert(not actor.air)
	var at=g.camera.unproject_position(a.actors[0].node.position)
	assert(Rect2(Vector2.ZERO,ui.size).has_point(at))
	ui._gesture(11,at,true)
	ui._gesture(11,at,false)
	assert(a.buses==1 and a.score==100 and a.effects==1)
	assert(a.remains[0].bodies.size()==32)
	a.tap(at)
	assert(a.buses==1 and a.misses==1)
	for i in 145: g.step(.025)
	assert(a.remains[0].hits>0)
	for body in a.remains[0].bodies: assert(body.p.is_finite() and body.v.is_finite())
	print("Coach ground contacts ",a.remains[0].hits," pairs ",a.remains[0].contact_pairs)
	ui._action("atlas")
	assert(not a.running and a.remains.is_empty() and not a.rush.playing)
	ui._action("fighters")
	ui._action("arena")
	await _controls(g)
	assert(a.actors.size()==4 and a.actors[0].air)
	ui._action("pause")
	g.step(.15)
	assert(a.elapsed==0.)
	ui._action("pause")
	# Drive the round exclusively through visible gameplay touch points.
	for frame in 940:
		g.step(.035)
		if a.wave>=3: break
		for actor in a.actors:
			var p=g.camera.unproject_position(actor.node.position)
			if not Rect2(40,100,ui.w-80,ui.h-110).has_point(p): continue
			if a.charge>=1.:
				ui._gesture(12,p,true)
				ui._gesture(12,p,false)
				break
	assert(a.wave>=3 and a.jets>=5 and a.buses>=4 and a.peak>=2)
	assert(a.actors[0].life==2 and a.remains.size()<=7)
	a.elapsed=74.99
	g.step(.02)
	await _controls(g)
	assert(a.over and a.best==a.score and g.records[11]==a.score and g.records[10]==0)
	var temp="user://smoke-%d.cfg"%Time.get_ticks_usec()
	g.save_options(temp)
	g.records[11]=0
	g.visits[5]=0
	g.fighters=false
	g._load_options(temp)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
	assert(g.fighters and g.records[11]==a.score and g.found_count()==9)
	ui._action("arena")
	assert(a.score==0 and a.best>0 and not a.over)
	g.deck()
	g.launch()
	g.step(.025)
	assert(a.flying and a.actors.size()==2)
	g.atlas()
	assert(not a.running and a.actors.is_empty())
	print("48 OUTER DISTRICTS AND ARCADE PASSED")

func _pursuit(g):
	g.fighters=true
	g.zone(5)
	var a=g.arcade
	for i in 4:
		g.deck()
		g.select(i)
		g.launch()
		var start=g.plane.position
		var first=a.actors[0]
		var at=first.node.position
		g.plane.position+=Vector3.RIGHT*42.
		a.move_all()
		assert(first.node.position.is_equal_approx(at))
		g.plane.position=start
		g.step(.05)
		assert(at.distance_to(first.node.position)<6.)
		g.ui.held["boost"]=1
		for j in 30: g.step(1./60.)
		var p=g.plane.position
		for j in 12: g.step(1./60.)
		var measured=p.distance_to(g.plane.position)/.2
		print("Boost ",i," measured ",measured," m/s")
		assert(absf(measured-g.plane.BOOST[i])<.2)
		g.ui.held.erase("boost")
		g.step(.06)
		assert(g.speed<g.plane.BOOST[i])
		if i<3: assert(a.jets==1 and a.score>=150)
		g.ui.held["boost"]=1
		for j in 42: g.step(.04)
		assert(a.jets>=1)
		if i==0:
			for j in 60: g.step(.04)
			assert(g.phase==g.Phase.FLIGHT and a.wave>=2 and g.plane.position.z> -2000.)
		g.ui.release_all()
	g.atlas()
	print("PURSUIT TEST PASSED")
