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
	var rt = InputEventJoypadMotion.new()
	rt.axis = JOY_AXIS_TRIGGER_RIGHT
	rt.axis_value = .95
	game._input(rt)
	for i in 7: await physics_frame
	assert(game.progress>0 and game.pick.position.x<.28)
	rt.axis_value = .5
	game._input(rt)
	for i in 15: await physics_frame
	assert(game.progress==0 and game.rt_window==0 and game.pick.position.distance_to(Vector3(.28,-.36,-.53))<.005)
	rt.axis_value = 1
	game._input(rt)
	for i in 70:
		game._input(rt)
		await physics_frame
	assert(game.rt_window==0 and game.progress==0)
	assert(game.guide.nearby)
	var talk = InputEventJoypadButton.new()
	talk.button_index = JOY_BUTTON_Y
	talk.pressed = true
	game._input(talk)
	var chat = game.hud.chat
	assert(chat.visible)
	var realm = game.guide.state
	chat.entry.text="Oi Lia, me chamo Sol"
	chat.entry.text_submitted.emit(chat.entry.text)
	assert(realm.leader=="Sol")
	chat.send("sim")
	assert(realm.pending=="name")
	chat.send("Pedra Azul")
	assert(realm.village=="Pedra Azul")
	chat.send("Lia, tem alguma missão para mim?")
	assert(game.guide.quest==1)
	chat.send("Onde?")
	assert(realm.history.back()[1].contains("dourados"))
	chat.send("Trouxe o âmbar para a lanterna")
	chat.send("não")
	assert(game.bag[5]==1)
	chat.send("Quero entregar o âmbar")
	chat.send("sim")
	chat.send("entregar")
	assert(game.guide.quest==2 and game.bag[6]==3 and game.bag[5]==0)
	chat.send("Podemos guardar um fruto?")
	chat.send("sim")
	assert(realm.stock==1 and game.bag[6]==2)
	game.guide.tick(180)
	assert(realm.stock==0 and realm.days==1)
	chat.send("Quem é Vargo?")
	chat.send("E os barqueiros de Nara?")
	if render:
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://dist/chat.png")
	chat.send("Vamos fazer uma aliança com Nara")
	chat.send("sim")
	assert(realm.stock==3 and realm.pact!="")
	chat.send("aliança")
	chat.send("sim")
	assert(realm.stock==3)
	chat.send("bye")
	assert(!chat.visible)
	game.bag[5]=1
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
	assert(next.world.changes==game.world.changes and next.started and next.guide.quest==2)
	assert(next.guide.state==realm)
	print("PASS")
	quit()
