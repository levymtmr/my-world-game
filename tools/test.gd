extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var render = DisplayServer.get_name()!="headless"
	if render:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://dist/menu.png")
	game.menu(false)
	for i in 15: await physics_frame
	assert(game.player.is_on_floor())
	game.cam.rotation.x = -.39
	await physics_frame
	await physics_frame
	print("target ",game.target)
	if render:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://dist/game.png")
	assert(game.target==Vector3i(24,9,24))
	game.interact(1,true,false)
	assert(game.bag[5]==1)
	game.slot = 5
	game.cam.rotation.x = -1.1
	await physics_frame
	game.interact(.01,false,true)
	assert(game.bag[5]==0)
	game.bag[6] = 1
	game.eat()
	assert(game.food==100)
	for i in 3:
		var e = InputEventScreenTouch.new()
		e.index = i
		e.pressed = true
		e.position = [game.hud.joy-Vector2(0,72),game.hud.s*.5,game.hud.buttons.Minerar][i]
		game._input(e)
	assert(game.hud.mining and game.hud.motion.y<-.9)
	var drag = InputEventScreenDrag.new()
	drag.index = 1
	drag.relative = Vector2(45,0)
	game._input(drag)
	assert(game.player.rotation.y<0)
	var b = InputEventJoypadButton.new()
	b.button_index = JOY_BUTTON_RIGHT_SHOULDER
	b.pressed = true
	game._input(b)
	assert(game.slot==1)
	game.menu(true)
	var next = load("res://main.tscn").instantiate()
	root.add_child(next)
	assert(next.world.changes==game.world.changes and next.started)
	print("PASS")
	quit()
