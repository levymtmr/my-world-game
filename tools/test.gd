extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false) # Only inject the scripted inputs, never the desktop mouse.
	await process_frame
	await process_frame
	var render = DisplayServer.get_name()!="headless"
	game.hud.touch_mode=true
	if render:
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://dist/menu.png")
	var video=InputEventJoypadButton.new()
	video.pressed=true
	video.button_index=JOY_BUTTON_Y
	for mode in [1,2,0]:
		game._input(video)
		assert(game.quality==mode and is_equal_approx(root.scaling_3d_scale,game.SCALES[mode]))
	assert(game.hud.pad_mode and !game.hud.touch_mode)
	var finger=InputEventScreenTouch.new()
	finger.pressed=true
	game.hud.device_input(finger)
	assert(game.hud.touch_mode and !game.hud.pad_mode)
	for a in game.hud.buttons:
		for other in game.hud.buttons:
			if a!=other:
				assert(game.hud.buttons[a].distance_to(game.hud.buttons[other])>game.hud.overlay.RADIUS[a]+game.hud.overlay.RADIUS[other]+12)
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
	assert(game.bag[5]==0 and game.drops.items.size()==1)
	var start_pos=game.player.position
	game.player.position.z-=2
	for i in 45: game.drops.tick(1.0/60)
	assert(game.bag[5]==1 and game.drops.items.is_empty())
	assert(game.hud.loot_item==5 and game.hud.loot_time>0)
	game.player.position=start_pos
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
	game.select_quick(4)
	game.cam.rotation.x = -1.1
	await physics_frame
	game.interact(.01,false,true)
	assert(game.bag[5]==0)
	game.bag[6] = 1
	game.food = 70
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
	assert(game.quick_index()==5 and game.hud.slots.size()==6)
	game._input(b)
	assert(game.slot==1 and game.quick_index()==0)
	assert(game.people.size()==1)
	assert(game.guide.respond("receber família").contains("Faltam"))
	game.bag[3]=4
	game.bag[2]=2
	game.bag[6]=3
	assert(game.guide.respond("receber família").contains("sim ou não"))
	game.guide.respond("não")
	assert(game.bag[3]==4 and game.people.size()==1)
	game.guide.respond("receber família")
	game.bag[3]=3
	game.guide.respond("sim")
	assert(game.people.size()==1 and game.bag[2]==2)
	game.bag[3]=4
	game.hud.reset()
	game.player.position=game.SPAWN
	game.player.rotation.y=-PI/4
	game.cam.rotation.x=-.1
	await physics_frame
	await physics_frame
	game._input(talk)
	assert(chat.npc==game.guide and chat.visible)
	chat.send("Lia, podemos receber a família de Marck?")
	if render:
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://dist/chegada.png")
	chat.send("sim")
	chat.close()
	assert(game.people.size()==4 and game.bag[3]==0 and game.bag[6]==0)
	game.guide.respond("receber família")
	game.guide.respond("sim")
	assert(game.people.size()==4 and realm.stock==3)
	assert(game.guide.respond("recrutar").contains("Quartel"))
	var marck = game.people[1]
	var maria = game.people[2]
	var sara = game.people[3]
	game.hud.reset()
	game.player.position=game.SPAWN
	assert(marck.respond("casa").contains("Faltam"))
	for person in [marck,maria,sara]:
		var dir = person.position-game.player.position
		game.player.rotation.y=atan2(-dir.x,-dir.z)
		game.cam.rotation.x=-.12
		await physics_frame
		await physics_frame
		assert(game.speaker==person)
		game._input(talk)
		assert(chat.visible and chat.npc==person)
		if person==marck:
			assert(chat.shop.active)
			chat.shop.buy(chat)
			assert(game.plan.active and !game.plan.valid)
			game.plan.confirm()
			assert(game.village.data.lots.is_empty())
			game.plan.close()
			game.bag[2]=50
			game.bag[3]=50
			var touch=InputEventScreenTouch.new()
			touch.pressed=true
			for i in 5:
				game.speaker=marck
				chat.open()
				assert(chat.shop.active)
				if render and i==0:
					await RenderingServer.frame_post_draw
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png("res://dist/marck.png")
				if i==0:
					touch.position=chat.position+chat.shop.PAGE.get_center()
					game._input(touch)
					assert(chat.shop.selected==4)
					if render:
						await RenderingServer.frame_post_draw
						await RenderingServer.frame_post_draw
						root.get_texture().get_image().save_png("res://dist/obras.png")
					var shoulder=InputEventJoypadButton.new()
					shoulder.button_index=JOY_BUTTON_LEFT_SHOULDER
					shoulder.pressed=true
					game._input(shoulder)
					assert(chat.shop.selected==0)
				touch.position=chat.position+chat.shop.card(i%4).get_center()
				game._input(touch)
				touch.position=chat.position+chat.shop.BUY.get_center()
				game._input(touch)
				assert(game.plan.active)
				print("plan ",i," ",game.plan.site," ",game.plan.reason)
				assert(game.plan.valid)
				if i==4:
					var old=game.village.data.lots.Casa
					game.plan.select(Vector2i(old.x,old.z))
					assert(!game.plan.valid)
					game.plan.confirm()
					assert(game.village.data.lots.size()==4)
					game.plan.suggest()
				if render and i==4:
					await RenderingServer.frame_post_draw
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png("res://dist/planta.png")
				game.plan.layout()
				touch.position=game.plan.controls[1].get_center()
				game._input(touch)
				assert(!game.plan.active and game.cam.current)
				assert(game.village.data.lots.size()==i+1)
			assert(game.village.capacity()==4 and game.shelter.doors.has("Casa 2"))
			assert(game.bag[3]==25 and game.bag[2]==36)
			game.village.tick(60)
			game.speaker=marck
			chat.open()
			chat.shop.collect(chat)
			assert(game.bag[3]==26)
		elif person==maria:
			assert(chat.shop.active)
			chat.shop.buy(chat)
			assert(chat.shop.confirming)
			chat.shop.buy(chat)
		if chat.shop.active: chat.shop.chat(chat)
		chat.send("família")
		assert(person.state.history.back()[0]==person.who)
		chat.close()
	assert(game.bag[2]==35 and game.bag[6]==2)
	sara.respond("recrutar")
	sara.respond("sim")
	assert(game.village.data.guards==0)
	game.guide.respond("recrutar")
	game.guide.respond("não")
	assert(game.village.data.guards==0)
	game.guide.respond("recrutar")
	game.guide.respond("sim")
	assert(game.village.data.guards==1 and realm.stock==2)
	assert(game.bonds.status()=="Solteiro")
	game.bonds.tick(game,51)
	assert(game.bonds.state.marriage==1)
	assert(game.bonds.caption.contains("Marck"))
	maria.respond("paquerar")
	assert(game.bonds.state.interest=="")
	sara.respond("vamos conversar")
	sara.respond("vamos conversar")
	assert(game.bonds.state.friends.Sara==1)
	for i in 2:
		game.time+=61
		sara.respond("vamos conversar")
	sara.respond("paquerar")
	sara.respond("quero namorar")
	assert(game.bonds.state.partner=="Sara")
	game.time=200
	game.player.position=game.SPAWN
	game.player.rotation=Vector3.ZERO
	game.cam.rotation.x=-.1
	await physics_frame
	await physics_frame
	var cycle=game.cycle
	assert(game.residents.homes.size()==4)
	assert(cycle.enemies.size()==3 and cycle.dark and cycle.protected_here())
	var hp=game.hp
	cycle.enemies[0].position=game.player.position+Vector3(0,1,-.95)
	await physics_frame
	await physics_frame
	assert(game.hp>=hp)
	game.guide.quest=1
	cycle.enemies[0].position=game.player.position+Vector3(0,1,-.95)
	await physics_frame
	await physics_frame
	assert(game.hp<hp)
	game.guide.quest=2
	if render:
		game.hud.device_input(finger)
		cycle.enemies[0].position=game.player.position+Vector3(0,1.45,-3.1)
		cycle.enemies[2].position=game.player.position+Vector3(-1.8,1.35,-3.2)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://dist/noite.png")
	var light_button = InputEventJoypadButton.new()
	light_button.button_index=JOY_BUTTON_B
	light_button.pressed=true
	game._input(light_button)
	await physics_frame
	await physics_frame
	assert(cycle.enemies.size()<3 and cycle.cooldown>4)
	game.time=280
	await physics_frame
	await physics_frame
	assert(!cycle.dark and cycle.enemies.is_empty())
	var inv = game.pack
	var btn = InputEventJoypadButton.new()
	btn.pressed=true
	btn.button_index=JOY_BUTTON_BACK
	game._input(btn)
	assert(inv.active)
	var before=game.time
	await physics_frame
	await physics_frame
	assert(game.time==before and !inv.inspecting)
	var old_food=game.food
	btn.button_index=JOY_BUTTON_A
	game._input(btn)
	assert(inv.inspecting and inv.active and old_food==game.food)
	btn.button_index=JOY_BUTTON_B
	game._input(btn)
	assert(inv.active and !inv.inspecting)
	var tap=InputEventScreenTouch.new()
	tap.pressed=true
	assert(inv.order.size()==20)
	var inventory_before=game.bag.duplicate()
	tap.position=inv.origin(game.hud)+inv.card(5).get_center()
	game._input(tap)
	var slide=InputEventScreenDrag.new()
	slide.position=inv.origin(game.hud)+inv.cell(19).get_center()
	game._input(slide)
	tap.pressed=false
	tap.position=slide.position
	game._input(tap)
	assert(inv.order[19]==5 and inv.order[4]==20 and !inv.inspecting)
	for button in [JOY_BUTTON_Y,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_A]:
		btn.button_index=button
		game._input(btn)
	assert(inv.order[18]==5 and inv.order[19]==19 and game.bag==inventory_before)
	assert(game.Campaigns.read(1).inventory_order==inv.order)
	tap.pressed=true
	tap.position=inv.origin(game.hud)+inv.card(3).get_center()
	game._input(tap)
	assert(inv.item==3 and inv.inspecting)
	game._input(tap)
	assert(!inv.inspecting)
	if render:
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://dist/grade.png")
	game._input(tap)
	assert(inv.inspecting)
	var logs=game.bag[3]
	btn.button_index=JOY_BUTTON_X
	game._input(btn)
	assert(game.reserve[3]==1 and game.bag[3]==logs-1)
	btn.button_index=JOY_BUTTON_Y
	game._input(btn)
	game._input(btn)
	assert(game.reserve[3]==0 and game.bag[3]==logs)
	tap.position=inv.origin(game.hud)+inv.STORE.get_center()
	game._input(tap)
	btn.button_index=JOY_BUTTON_LEFT_SHOULDER
	game._input(btn)
	assert(game.bar==[1,3,2,4,5])
	if render:
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://dist/mochila.png")
	btn.button_index=JOY_BUTTON_A
	game._input(btn)
	assert(!inv.active and game.slot==3)
	tap.position=inv.OPEN.get_center()
	game._input(tap)
	assert(inv.active)
	tap.position=inv.origin(game.hud)+inv.card(6).get_center()
	game._input(tap)
	game.food=45
	tap.position=inv.origin(game.hud)+inv.USE.get_center()
	game._input(tap)
	assert(game.food==83 and game.bag[6]==1)
	var key=InputEventKey.new()
	key.keycode=KEY_I
	key.pressed=true
	game._input(key)
	assert(!inv.active)
	if render:
		game.vista.make_current()
		game.vista.position=Vector3(24,26,49)
		game.vista.look_at(Vector3(24,9,28))
		game.hud.hide()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://dist/vila.png")
	game.hud.show()
	game.cam.make_current()
	var house=Vector3(game.village.data.lots.Casa)+Vector3(.5,0,.5)
	game.player.position=house+Vector3(0,.05,3.1)
	game.player.rotation=Vector3.ZERO
	game.cam.rotation.x=-.21
	await physics_frame
	await physics_frame
	assert(game.shelter.focus==game.shelter.doors.Casa)
	if render:
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://dist/porta.png")
	game._input(talk)
	assert(game.shelter.data.open.Casa)
	game.player.position=house+Vector3(0,.05,.95)
	game.player.rotation.y=.64
	game.cam.rotation.x=-.55
	game.time=210
	await physics_frame
	await physics_frame
	assert(game.shelter.focus!=null and game.shelter.prompt()=="Dormir")
	if render:
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://dist/cama.png")
	var camera_before=game.cam.transform
	game.hp=55
	game._input(talk)
	assert(game.sleeping.active and game.cycle.dark)
	game._input(talk)
	game.sleeping.tick(game,1.5)
	assert(!game.cam.transform.is_equal_approx(camera_before))
	if render:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://dist/sono.png")
	game.sleeping.tick(game,2.2)
	assert(!game.sleeping.active and game.cam.transform.is_equal_approx(camera_before))
	assert(game.hp==85 and !game.cycle.dark and game.cycle.phase=="Aurora" and is_equal_approx(fmod(game.time*24/game.cycle.PERIOD+8,24),6.0))
	game.player.position=game.SPAWN
	game.player.rotation=Vector3.ZERO
	game.cam.rotation.x=-.72
	await physics_frame
	await physics_frame
	var wood=game.bag[3]
	game.pack.toggle(game)
	game.pack.workshop=true
	game.pack.recipe=2
	game.pack.make(game)
	assert(game.bag[3]==wood-1 and game.shelter.data.items.size()==1)
	game.menu(true)
	var next = load("res://main.tscn").instantiate()
	root.add_child(next)
	assert(next.world.changes==game.world.changes and next.started and next.guide.quest==2)
	assert(next.guide.state==realm)
	assert(next.shelter.data==game.shelter.data and next.shelter.doors.has("Casa"))
	assert(next.pack.order==game.pack.order)
	assert(next.bar==game.bar and next.bag==game.bag and next.reserve[3]==1 and next.slot==3)
	assert(next.people.size()==4)
	assert(next.bonds.state.partner=="Sara")
	next.people[3].respond("terminar namoro")
	assert(next.bonds.status()=="Solteiro")
	assert(next.village.data==game.village.data and next.village.soldiers.size()==1)
	# Simulate the previous version's single save, without campaign metadata.
	var legacy=game.Campaigns.read(1)
	for field in ["title","world_seed","saved_at"]: legacy.erase(field)
	assert(game.Campaigns.write(1,legacy))
	var old_seed=game.world.world_seed
	var old_bag=game.bag.duplicate()
	var old_changes=game.world.changes.duplicate()
	game.queue_free()
	next.queue_free()
	await process_frame
	var old=load("res://main.tscn").instantiate()
	root.add_child(old)
	old.set_process_input(false)
	assert(old.started and old.campaign_title=="Campanha 1" and old.world.world_seed==731)
	assert(old.bag==old_bag and old.world.changes==old_changes)
	old.hud.activate(1)
	assert(old.hud.screen=="form")
	old.hud.name_box.text="Vale da Lua"
	old.hud.activate(0)
	await process_frame
	await process_frame
	var fresh=root.get_child(-1)
	fresh.set_process_input(false)
	assert(fresh.playing and fresh.campaign_id==2 and fresh.world.world_seed!=old_seed)
	assert(fresh.bag==[0,0,0,0,0,0,0] and fresh.people.size()==1 and fresh.world.changes.is_empty())
	fresh.bag[1]=23
	fresh.menu(true)
	fresh.hud.show_list()
	assert(fresh.hud.rows.size()==2 and fresh.hud.rows[0].title=="Vale da Lua")
	fresh.hud.activate(3)
	fresh.hud.name_box.text="Primeiro reino"
	fresh.hud.submit()
	assert(fresh.hud.rows[1].title=="Primeiro reino")
	if render:
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://dist/campanhas.png")
	fresh.hud.activate(2)
	await process_frame
	await process_frame
	var restored=root.get_child(-1)
	assert(restored.playing and restored.campaign_id==1 and restored.campaign_title=="Primeiro reino")
	assert(restored.bag==old_bag and restored.people.size()==4 and restored.world.changes==old_changes)
	assert(restored.Campaigns.read(2).bag[1]==23)
	restored.menu(true)
	assert(restored.Campaigns.list_all()[0].id==1)
	assert(!restored.combat.stats.loot)
	restored.set_process_input(false)
	restored.menu(false)
	var c=restored.combat
	var s=c.stats
	restored.player.position=restored.SPAWN
	restored.player.velocity=Vector3.ZERO
	var aim=c.chest.position+Vector3.UP*.45-restored.cam.global_position
	restored.player.rotation.y=atan2(-aim.x,-aim.z)
	restored.cam.rotation.x=asin(aim.normalized().y)
	await physics_frame
	await physics_frame
	assert(restored.shelter.focus==c.chest)
	if render:
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://dist/bau.png")
	restored._input(talk)
	assert(s.loot and restored.pack.sheet and s.gear==1)
	btn.button_index=JOY_BUTTON_A
	restored._input(btn)
	assert(!restored.pack.active and s.gear==0)
	assert(restored.hud.slots.size()==9)
	var motion_touch=InputEventScreenTouch.new()
	motion_touch.index=5
	motion_touch.pressed=true
	motion_touch.position=restored.hud.joy+Vector2.UP*70
	restored._input(motion_touch)
	for i in [1,2,0,3]:
		tap.position=restored.hud.slots[i+5].get_center()
		restored._input(tap)
		assert(s.gear==i and restored.quick_index()==5+i and restored.hud.motion.y<-.9)
	motion_touch.pressed=false
	restored._input(motion_touch)
	assert(restored.hud.slots.back().end.x<restored.hud.buttons.Colocar.x-51)
	if render:
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://dist/barra.png")
	btn.button_index=JOY_BUTTON_RIGHT_SHOULDER
	restored._input(btn)
	assert(restored.quick_index()==0 and s.gear==0)
	btn.button_index=JOY_BUTTON_LEFT_SHOULDER
	restored._input(btn)
	assert(restored.quick_index()==8 and s.gear==3)
	key.keycode=KEY_6
	restored._input(key)
	assert(s.gear==0 and restored.tool_focus)
	restored.select_quick(restored.bar.find(3))
	assert(!restored.tool_focus and restored.slot==3)
	btn.button_index=JOY_BUTTON_A
	restored.pack.toggle(restored)
	tap.position=restored.pack.origin(restored.hud)+restored.pack.gear_slot(2).get_center()
	restored._input(tap)
	tap.position=restored.pack.origin(restored.hud)+restored.pack.USE.get_center()
	restored._input(tap)
	assert(s.gear==2)
	if render:
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://dist/equipar.png")
	restored._input(tap)
	assert(s.gear==0)
	if render:
		for id in [1,3,0]:
			tap.position=restored.pack.origin(restored.hud)+restored.pack.gear_slot(id).get_center()
			restored._input(tap)
			tap.position=restored.pack.origin(restored.hud)+restored.pack.USE.get_center()
			restored._input(tap)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			assert(s.gear==id and restored.pack.portrait.equipped==id)
			root.get_texture().get_image().save_png("res://dist/personagem%d.png"%id)
	restored.pack.toggle(restored)
	restored.time=200
	restored.player.rotation.y=PI
	restored.cam.rotation.x=0
	await physics_frame
	await physics_frame
	restored.cycle.disperse(true)
	restored.cycle.next_wave=100
	restored.guide.quest=1
	# A wall must block all three attacks.
	var wall=Vector3i(24,10,29)
	restored.world.edit(wall,2)
	await physics_frame
	await physics_frame
	restored.cycle.spawn(0)
	var shielded=restored.cycle.enemies[0]
	shielded.position=Vector3(24.5,10.6,30.5)
	for gear in [1,2,3]:
		c.equip(gear)
		c.strike()
		for projectile in c.shots.duplicate(): c.travel(projectile,.18)
		assert(shielded.get_meta("hp")==48)
	restored.cycle.disperse(true)
	restored.world.edit(wall,0)
	await physics_frame
	await physics_frame
	for id in [1,2,3]:
		c.equip(id)
		restored.cycle.spawn(0)
		var foe=restored.cycle.enemies.back()
		foe.position=restored.cam.position+restored.player.position+Vector3.BACK*2
		c.cooldown=0
		rt.axis_value=0
		restored._input(rt)
		rt.axis_value=1
		restored._input(rt)
		for n in 30:
			await physics_frame
			if foe.get_meta("hp")<48: break
		assert(foe.get_meta("hp")==48-c.power(id) and c.hit>0)
		if render and id==1:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://dist/espada.png")
		while restored.cycle.enemies.has(foe): c.damage(foe,id)
	assert(s.level==2 and s.points==3 and s.kills==3)
	btn.button_index=JOY_BUTTON_DPAD_DOWN
	restored._input(btn)
	assert(restored.pack.sheet)
	if render:
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://dist/ficha.png")
	restored.pack.cursor=4
	btn.button_index=JOY_BUTTON_A
	restored._input(btn)
	assert(c.max_hp()==115 and s.points==2)
	c.spend(3)
	c.spend(3)
	c.spend(3)
	assert(c.power(3)==53 and s.points==0)
	restored.menu(true)
	assert(restored.Campaigns.read(1).hero==s and !restored.Campaigns.read(2).hero.loot)
	var town=restored.village
	var ai=restored.residents
	restored.cycle.disperse(true)
	restored.cycle.dark=true
	var front=town.data.lots.Casa+Vector3i(0,0,3)
	restored.world.edit(front,2)
	restored.world.edit(front+Vector3i.UP,2)
	for n in 500: ai.tick(.05)
	assert(ai.indoors.size()==4)
	for person in restored.people:
		assert(person.visible and person.position.distance_to(Vector3(town.data.lots[ai.homes[person.who]]))<2)
	assert(restored.people[0].position!=restored.people[1].position)
	var home=town.data.lots.Casa
	restored.cycle.spawn(2)
	var raider=restored.cycle.enemies.back()
	raider.position=Vector3(home)+Vector3(.5,1.5,2.7)
	ai.pursue(raider,.1)
	assert(town.data.life.Casa==188)
	town.damage("Casa",200)
	assert(town.capacity()==2 and ai.unprotected()==2)
	restored.cycle.spawn(1)
	raider=restored.cycle.enemies.back()
	raider.position=restored.guide.position+Vector3(.7,1,0)
	ai.pursue(raider,.1)
	assert(town.data.health.Lia==88 and restored.guide.impact>0)
	ai.tick(.09)
	assert(abs(restored.guide.model.rotation.x)>.1)
	restored.bag[3]=0
	restored.bag[2]=1
	assert(!town.repair("Casa") and restored.bag[2]==1)
	restored.bag[3]=1
	assert(town.repair("Casa") and restored.bag[3]==0 and restored.bag[2]==0)
	for n in 500: ai.tick(.05)
	assert(ai.unprotected()==0)
	restored.cycle.dark=false
	ai.tick(.01)
	assert(ai.indoors.is_empty() and town.data.health.Lia==100)
	for person in restored.people: person.nearby=false
	for n in 140: ai.tick(.05)
	assert(restored.people.any(func(person): return person.position!=ai.posts[person.who]))
	restored.drops.drop(2,Vector3(5,20,5))
	restored.save()
	assert(restored.Campaigns.read(1).drops==restored.drops.snapshot())
	assert(restored.music.playing and restored.music.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD)
	restored.toggle_music()
	assert(!restored.music.playing)
	restored.toggle_music()
	restored.time=20
	restored.cycle.disperse(true)
	restored.menu(false)
	restored.bag[3]=5
	restored.bag[2]=4
	var kitchen=town.find_lot()
	assert(town.purchase("Cozinha",kitchen)=="Cozinha")
	var staff=restored.jobs
	restored.plan.open("")
	btn.button_index=JOY_BUTTON_RIGHT_SHOULDER
	restored._input(btn)
	assert(staff.opened)
	for pair in [[1,2],[2,3],[3,1]]:
		tap.position=(restored.hud.s-Vector2(1020,610))*.5+staff.card(pair[0],pair[1]).get_center()
		restored._input(tap)
	assert(town.data.jobs.Marck==2 and town.data.jobs.Maria==3 and town.data.jobs.Sara==1)
	town.data.logs=3
	for n in 1500:
		staff.tick(.05)
		ai.tick(.05)
	print("Work ",staff.status," ",town.data.boards," ",town.data.meals)
	assert(town.data.boards==3 and town.data.logs==0 and town.data.meals>=2)
	if render:
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://dist/equipe.png")
	var meals=town.data.meals
	var fruits=restored.guide.state.stock
	restored.guide.tick(180)
	assert(town.data.meals==meals-1 and restored.guide.state.stock==fruits)
	btn.button_index=JOY_BUTTON_B
	restored._input(btn)
	restored.plan.select(Vector2i(home.x,home.z))
	assert(restored.plan.valid and restored.plan.upgrade_id=="Casa")
	restored.plan.confirm()
	assert(town.data.life.Casa==300 and town.data.boards==0)
	assert(!town.improve("Casa"))
	var loaded=restored.Campaigns.read(1).town
	assert(loaded.jobs==town.data.jobs and loaded.levels.Casa==1 and loaded.meals==meals-1)
	restored.bag[3]=40
	restored.bag[2]=40
	for kind in ["Oficina","Enfermaria","Cabana"]:
		var plot=town.find_lot()
		assert(town.purchase(kind,plot)==kind)
	staff.assign("Maria",0)
	var meat_before=town.data.meat
	for n in 1200:
		staff.tick(.05)
		ai.tick(.05)
		if town.data.meat>meat_before: break
	assert(town.data.meat==meat_before+2)
	staff.assign("Maria",3)
	staff.assign("Lia",4)
	for n in 450: ai.tick(.05)
	assert(town.data.study>0 and town.data.tech==0)
	town.damage("Oficina",200)
	var research=town.data.study
	for n in 50: ai.tick(.05)
	assert(town.data.study==research)
	restored.save()
	assert(restored.Campaigns.read(1).town.study==research)
	assert(town.repair("Oficina"))
	for n in 2500: ai.tick(.05)
	assert(town.data.tech==2 and town.data.jobs.Lia==0)
	town.data.logs=1
	town.data.boards=0
	town.data.meat=1
	town.data.meals=0
	staff.assign("Sara",0)
	town.animate(.2)
	var mill=town.details.Serraria
	assert(mill.working and mill.sparks[0].visible and town.details.Cozinha.working)
	var angle=mill.moving.rotation.z
	town.animate(.1)
	assert(mill.moving.rotation.z!=angle)
	if render:
		restored.cycle.tick(0)
		restored.hud.hide()
		restored.vista.make_current()
		restored.set_physics_process(false)
		for lot_name in ["Serraria","Cozinha"]:
			var center=town.details[lot_name].global_position+Vector3.UP*1.79
			restored.vista.position=center+Vector3(-.35,.28,5.1)
			restored.vista.look_at(center)
			for frame in 4:
				town.animate(.055)
				await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://dist/"+lot_name+".png")
		restored.hud.show()
		restored.cam.make_current()
		restored.set_physics_process(true)
	for n in 400: ai.tick(.05)
	town.animate(.2)
	assert(!mill.working and !mill.sparks[0].visible and !town.details.Cozinha.working)
	town.damage("Serraria",300)
	town.animate(.2)
	assert(mill.broken.visible and mill.rate==0)
	assert(town.repair("Serraria"))
	assert(town.data.boards==2 and town.data.meals==3)
	restored.cycle.dark=true
	town.data.health.Sara=0
	town.treat(11)
	assert(town.data.health.Sara==0)
	town.treat(1)
	assert(town.data.health.Sara==50 and town.data.meals==2)
	restored.cycle.dark=false
	restored.hp=0
	await physics_frame
	await physics_frame
	assert(restored.death_time>0 and restored.hp==0)
	btn.button_index=JOY_BUTTON_A
	restored._input(btn)
	assert(restored.death_time>0)
	restored._physics_process(1.5)
	assert(restored.cam.position.y<.5)
	if render:
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://dist/queda.png")
	restored._input(btn)
	assert(restored.death_time==0 and restored.hp==c.max_hp() and is_equal_approx(restored.cam.position.y,1.6))
	c.equip(1)
	c.cooldown=.09
	c.requested=true
	c.tick(.01)
	assert(c.buffered>0 and !c.casting)
	c.tick(.09)
	assert(c.casting and c.buffered==0)
	restored.cycle.dark=false
	restored.time=20
	restored.clear_actions()
	restored.player.position=Vector3(24.5,9.055,28.5)
	restored.player.velocity=Vector3.DOWN*3
	restored.jump=true
	for n in 6: restored._physics_process(1.0/60)
	assert(restored.player.velocity.y>5 and restored.jump_buffer==0)
	restored.jump=true
	restored._physics_process(1.0/60)
	assert(restored.player.velocity.y<7)
	restored.queue_free()
	await process_frame
	await create_timer(.35).timeout
	print("PASS")
	quit()
