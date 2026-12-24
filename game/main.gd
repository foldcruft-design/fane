extends Node3D
const Craft = preload("res://craft.gd")
var lighting = preload("res://showroom.gd").new()
var camera = Camera3D.new()
var plane: Craft
var clock := 0.0

func _ready():
	add_child(lighting)
	lighting.build()
	add_child(camera)
	camera.position = Vector3(6,3,-4)
	camera.look_at(Vector3.ZERO)
	select(0)
	if "--smoke" in OS.get_cmdline_user_args():
		for i in 3:
			select(i)
			plane.animate(.2,true,true)
			assert(plane.batches.size()>2)
		print("FLIGHT TEST PASSED")
		get_tree().quit()
	elif "--snapshot" in OS.get_cmdline_user_args():
		for i in 3:
			select(i)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_environment("PREVIEW_DIR")+"/model-"+str(i)+".png")
		get_tree().quit()

func select(id: int):
	if plane:
		plane.queue_free()
	plane = Craft.new()
	add_child(plane)
	plane.build(id)

func _process(dt):
	clock += dt
	plane.rotation.y = clock*.32
	plane.animate(clock,false,false)

func _unhandled_input(event):
	if event is InputEventScreenTouch and event.pressed or event.is_action_pressed("ui_accept"):
		select((plane.model+1)%3)
