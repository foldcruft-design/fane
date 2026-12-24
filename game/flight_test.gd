extends RefCounted

func run(game,render: bool):
	if render:
		await _capture(game,"01-deck")
		game.launch()
		for i in 156: game.step(1./60)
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
		for i in 165: game.step(1./60)
		await _capture(game,"05-city")
		game.set_light(2)
		await _capture(game,"06-night")
		game.set_light(0)
		game.launch()
		for i in 850:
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
		for i in 154: game.step(1./60)
		await _capture(game,"08-village")
		game.toggle_pause()
		await _capture(game,"09-options")
		game.deck()
		game.select(2)
		await _capture(game,"10-silver")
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
	for site in 3:
		if game.site!=site: game.load_site(site)
		print("stats map ",site," sections ",game.district.sections.size())
		for model in 4:
			game.select(model)
			game.launch()
			game.toggle_pause()
			game.step(.2)
			assert(game.elapsed==0)
			game.toggle_pause()
			for i in 850:
				game.step(1./60)
				if game.phase==game.Phase.IMPACT: break
			assert(game.phase==game.Phase.IMPACT and game.last_break>=2)
			assert(game.district.last_event=="Пролом")
			assert(game.district.sweep(game.impact+Vector3.BACK*3.,game.impact+Vector3.FORWARD*57.)==Vector3.INF)
			if site==1:
				var intact_top = game.impact+Vector3.UP*24.
				assert(game.district.sweep(intact_top+Vector3.BACK*8,intact_top+Vector3.FORWARD*32)!=Vector3.INF)
			print("map ",site," craft ",model," segments ",game.last_break)
			for i in 170: game.step(1./30)
			assert(game.district.falling.is_empty() and not game.district.wrecks.is_empty())
			assert(is_instance_valid(game.district.fires[0]))
			game.ui._action("replay")
			for i in 1100:
				if not game.replay: break
				game.step(1./60)
			assert(not game.replay)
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
	print("FLIGHT TEST PASSED")
	game.get_tree().quit()

func _capture(game,name: String):
	game.ui.queue_redraw()
	await game.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image = game.get_viewport().get_texture().get_image()
	var result = image.save_png(OS.get_environment("PREVIEW_DIR")+"/"+name+".png")
	assert(result==OK)
