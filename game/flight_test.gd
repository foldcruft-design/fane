extends RefCounted

func run(game,render: bool):
	if render:
		await _capture(game,"01-deck")
		game.launch()
		for i in 98: game.step(1./60)
		await _capture(game,"02-flight")
		for i in 120: game.step(1./60)
		await _capture(game,"03-break")
		game.deck()
		game.select(2)
		game.lighting.arrange(1)
		await _capture(game,"04-drone")
		game.launch()
		for i in 130: game.step(1./60)
		await _capture(game,"05-dusk")
		game.deck()
		game.load_site(1)
		game.lighting.arrange(2)
		game.select(1)
		await _capture(game,"06-polar")
		game.launch()
		game.aim = Vector2(.16,-.26)
		for i in 168: game.step(1./60)
		await _capture(game,"07-night")
		game.toggle_pause()
		await _capture(game,"08-pause")
		game.get_tree().quit()
		return
	for site in 2:
		if game.site!=site: game.load_site(site)
		for model in 3:
			game.select(model)
			game.launch()
			game.toggle_pause()
			game.step(.2)
			assert(game.elapsed==0)
			game.toggle_pause()
			for i in 490:
				game.step(1./60)
				if game.phase==game.Phase.IMPACT: break
			assert(game.phase==game.Phase.IMPACT and game.last_break>=2)
			print("map ",site," craft ",model," segments ",game.last_break," impact ",game.impact)
			for i in 250: game.step(1./60)
			assert(game.district.falling.is_empty())
			game.ui._action("replay")
			for i in 1000:
				if not game.replay: break
				game.step(1./60)
			assert(not game.replay)
			game.ui._action("restore")
			assert(game.district.broken==0 and game.phase==game.Phase.DECK)
			await game.get_tree().process_frame
	game.launch()
	game.ui._gesture(0,Vector2(160,520),true)
	game.ui._drag(0,Vector2(220,480),Vector2(60,-40))
	game.ui.held["boost"]=1
	for i in 25: game.step(.016)
	assert(game.yaw<0 and game.pitch>0 and game.fast)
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
