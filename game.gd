extends Node3D

const Campaigns = preload("res://campanhas.gd")
var campaign_id=0
var campaign_title=""
var launch=false
var switching=false
var save_failed=false
const SPAWN = Vector3(24.5,9.1,28.5)
var world = preload("res://valley.gd").new()
var hud = preload("res://hud.gd").new()
var player = CharacterBody3D.new()
var cam = Camera3D.new()
var vista = Camera3D.new()
var pick = Node3D.new()
var outline = Node3D.new()
var sun = DirectionalLight3D.new()
var bag = [0,0,0,0,0,0,0]
var slot = 1
var tool_focus=true
var bar = [1,2,3,4,5]
var reserve = [0,0,0,0,0,0,0]
var pack = preload("res://mochila.gd").new()
var hp = 100.0
var food = 90.0
var time = 0.0
var autosave = 0.0
var playing = false
var target = Vector3i.ZERO
var adjacent = Vector3i.ZERO
var progress = 0.0
var jump = false
var jump_buffer=0.0
var grace=0.0
var quality=0
const SCALES=[1.0,.9,.75]

func set_quality(index):
	quality=posmod(index,SCALES.size())
	get_viewport().scaling_3d_scale=SCALES[quality]
	get_viewport().msaa_3d=Viewport.MSAA_2X if quality==0 else Viewport.MSAA_DISABLED
	if settings.get_value("video","quality",0)!=quality:
		settings.set_value("video","quality",quality)
		settings.save("user://audio.cfg")

var place = false
var held = false
var message = ""
var timer = 0.0
var started = false
var combat=preload("res://combate.gd").new()
var jobs=preload("res://trabalho.gd").new()
var cycle = preload("res://noite.gd").new()
var guide = preload("res://guia.gd").new()
var shelter=preload("res://abrigo.gd").new()
var drops=preload("res://coleta.gd").new()
var residents=preload("res://moradores.gd").new()
var plan=preload("res://planta.gd").new()
var village = preload("res://vila.gd").new()
var bonds = preload("res://relacoes.gd").new()
var people = []
var speaker = null
var trigger_down = false
var rt_window = 0.0
var mouse_mine = false
var swing = 0.0
var device = 0
var music=AudioStreamPlayer.new()
var settings=ConfigFile.new()
var sleeping=preload("res://sono.gd").new()
var death_time=0.0
var sound = AudioStreamPlayer.new()

func box(parent,pos,dimensions,color):
	var obj = MeshInstance3D.new()
	obj.mesh = BoxMesh.new()
	obj.mesh.size = dimensions
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(color)
	obj.material_override = material
	parent.add_child(obj)
	obj.position = pos

func _ready():
	Engine.max_fps = 60
	var env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky = ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("2684cc")
	sky.sky_horizon_color = Color("99def8")
	sky.ground_horizon_color = sky.sky_horizon_color
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e6eeff")
	env.ambient_light_energy = 0.53
	env.fog_enabled = true
	env.fog_sky_affect = 0.12
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_density = 0.004
	env.fog_light_color = Color("ffe8c3")
	cam.environment = env
	add_child(sun)
	sun.rotation_degrees = Vector3(-48,-32,0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 32
	sun.light_color = Color("ffedca")
	add_child(sound)
	add_child(music)
	settings.load("user://audio.cfg")
	set_quality(settings.get_value("video","quality",0))
	music.stream=preload("res://vale.wav")
	music.volume_db=-17
	if settings.get_value("audio","music",true): music.play()
	add_child(player)
	var collider = CollisionShape3D.new()
	collider.shape = BoxShape3D.new()
	collider.shape.size = Vector3(0.6,1.8,0.6)
	collider.position.y = 0.9
	player.add_child(collider)
	player.add_child(cam)
	cam.position.y = 1.6
	cam.rotation.x = -0.29
	cam.near = 0.04
	player.position = SPAWN
	cam.add_child(pick)
	pick.position = Vector3(0.28,-0.36,-0.53)
	pick.rotation_degrees = Vector3(-25,-27,-20)
	box(pick,Vector3.ZERO,Vector3(.045,.5,.045),"8c4931")
	box(pick,Vector3(0,.19,0),Vector3(.32,.07,.07),"58e2cc")
	for sign_x in [-1,1]:
		box(pick,Vector3(sign_x*.17,.15,0),Vector3(.06,.09,.07),"278ca1")
	box(pick,Vector3(0,.19,0),Vector3(.078,.09,.09),"ffd15c")
	add_child(outline)
	for i in 3:
		for a in [-.5,.5]:
			for b in [-.5,.5]:
				var p = Vector3.ZERO
				p[(i+1)%3] = a
				p[(i+2)%3] = b
				var size = Vector3.ONE*.014
				size[i] = 1.014
				box(outline,p,size,"fff4bd")
	if campaign_id==0:
		var rows=Campaigns.list_all()
		campaign_id=rows[0].id if !rows.is_empty() else Campaigns.free_id()
	if campaign_title=="": campaign_title="Campanha %d"%campaign_id
	if FileAccess.file_exists(Campaigns.path(campaign_id)):
		var data=Campaigns.read(campaign_id)
		if data!=null:
			campaign_title=data.get("title",campaign_title)
			world.world_seed=data.get("world_seed",731)
			world.changes = data.changes
			player.position = data.pos
			player.rotation.y = data.yaw
			cam.rotation.x = data.pitch
			bag = data.bag
			drops.saved=data.get("drops",[])
			bar = data.get("bar",bar)
			pack.restore_layout(data.get("inventory_order",[]))
			reserve = data.get("reserve",reserve)
			slot = data.get("slot",1)
			tool_focus=data.get("tool_focus",true)
			hp = data.hp
			food = data.food
			time = data.time
			started = true
			guide.quest = data.get("lia",0)
			bonds.state.merge(data.get("relationships",{}),true)
			combat.stats.merge(data.get("hero",{}),true)
			shelter.data.merge(data.get("shelter",{}),true)
			village.data.merge(data.get("town",{}),true)
			guide.state.merge(data.get("realm",{}),true)
	add_child(world)
	world.generate()
	village.game=self
	add_child(shelter)
	shelter.setup(self)
	add_child(village)
	village.setup(self)
	add_child(drops)
	add_child(residents)
	add_child(plan)
	guide.game=self
	add_child(guide)
	people.append(guide)
	residents.register(guide)
	if village.data.family: welcome()
	Input.joy_connection_changed.connect(controller_changed)
	add_child(vista)
	vista.environment = env
	vista.position = Vector3(10,21,42)
	vista.look_at(Vector3(28,14,19))
	add_child(jobs)
	add_child(cycle)
	hud.game = self
	add_child(hud)
	add_child(combat)
	menu(!launch)
	if launch: save()

func switch_campaign(id,title=""):
	if switching: return
	if started and save_failed and !save(): return
	if title=="" and Campaigns.read(id)==null:
		hud.status="Não foi possível carregar essa campanha."
		return
	if title!="" and FileAccess.file_exists(Campaigns.path(id)):
		hud.status="Esse mundo já existe."
		return
	switching=true
	_replace_world.call_deferred(id,title)

func _replace_world(id,title):
	var next=load("res://main.tscn").instantiate()
	next.campaign_id=id
	next.campaign_title=title
	next.launch=true
	if title!="": next.world.world_seed=randi_range(1000,2000000000)
	var tree=get_tree()
	var parent=get_parent()
	var current=tree.current_scene==self
	parent.remove_child(self)
	parent.add_child(next)
	if current: tree.current_scene=next
	queue_free()

func save():
	if !started: return true
	var angles = hud.chat.saved_angles if hud.chat.visible else Vector2(player.rotation.y,cam.rotation.x)
	var data={"drops":drops.snapshot(),"hero":combat.stats,"shelter":shelter.data,"relationships":bonds.state,"town":village.data,"realm":guide.state,"lia":guide.quest,"changes":world.changes,"pos":player.position,"yaw":angles.x,"pitch":angles.y,"bag":bag,"reserve":reserve,"bar":bar,"inventory_order":pack.order,"slot":slot,"tool_focus":tool_focus,"hp":hp,"food":food,"time":time}
	data.title=campaign_title
	data.world_seed=world.world_seed
	data.saved_at=Time.get_unix_time_from_system()
	save_failed=!Campaigns.write(campaign_id,data)
	if save_failed:
		hud.status="Falha ao salvar. Verifique o espaço disponível."
		tell(hud.status)
	return !save_failed

func controller_changed(id,connected):
	if id==device or connected:
		clear_actions()
		trigger_down = false

func quick_index():
	return bar.size()+combat.stats.gear if tool_focus else bar.find(slot)

func select_quick(index):
	if index<0 or index>=hud.slots.size() or index==quick_index(): return
	if index<bar.size():
		slot=bar[index]
		if combat.stats.gear: combat.equip(0)
		tool_focus=false
	else:
		combat.equip(index-bar.size())

func scroll_quick(step):
	select_quick(posmod(quick_index()+step,hud.slots.size()))

func clear_actions():
	combat.requested=false
	combat.buffered=0.0
	jump_buffer=0.0
	grace=0.0
	rt_window = 0
	mouse_mine = false
	jump = false
	place = false
	progress = 0
	swing = 0
	animate_pick(1,false)
	hud.reset()

func menu(open):
	if open and sleeping.active: sleeping.finish(self)
	if plan.active: plan.close()
	var was_playing=playing
	hud.chat.close()
	pack.active=false
	playing = !open
	if !open and !combat.stats.loot and time<15: tell(hud.hint("Baú à direita · Mire para abrir","Y","F"))
	if open: vista.make_current()
	else: cam.make_current()
	if open:
		if was_playing: save()
		hud.home()
	else: started=true
	clear_actions()
	pick.visible = playing
	combat.sync()
	if death_time>0:
		pick.hide()
		combat.hand.hide()
	outline.hide()
	if !OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open or death_time>0 else Input.MOUSE_MODE_CAPTURED

func _notification(what):
	if is_node_ready() and what==NOTIFICATION_WM_GO_BACK_REQUEST and plan.active:
		if jobs.opened: jobs.opened=false
		else: plan.close()
		return
	if is_node_ready() and !playing and what==NOTIFICATION_WM_GO_BACK_REQUEST:
		hud.back()
		return
	if is_node_ready() and what==NOTIFICATION_WM_GO_BACK_REQUEST and pack.active:
		pack.toggle(self)
		return
	if is_node_ready() and what==NOTIFICATION_WM_GO_BACK_REQUEST and hud.chat.visible:
		hud.chat.close()
		return
	if is_node_ready() and is_processing_input() and what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_GO_BACK_REQUEST,NOTIFICATION_WM_CLOSE_REQUEST]:
		menu(true)

func look(delta):
	player.rotation.y -= delta.x
	cam.rotation.x = clampf(cam.rotation.x-delta.y,-1.54,1.54)

func tell(s):
	message = s
	timer = 2.4

func chime(freq):
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = 22050
	var bytes = PackedByteArray()
	for i in 3300:
		bytes.append(int(55*sin(i*freq*TAU/22050)*exp(-i/680.0)) & 255)
	stream.data = bytes
	sound.stream = stream
	sound.play()

func toggle_music():
	if music.playing: music.stop()
	else: music.play()
	settings.set_value("audio","music",music.playing)
	settings.save("user://audio.cfg")

func fall_down():
	death_time=.001
	hp=0
	clear_actions()
	cycle.pending=false
	pick.hide()
	combat.hand.hide()
	outline.hide()
	music.volume_db=-34
	sound.stream=preload("res://queda.wav")
	sound.play()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func revive():
	death_time=0
	cam.position.y=1.6
	cam.rotation=Vector3.ZERO
	music.volume_db=-17
	combat.hurt=0
	player.position=Vector3(24.5,32,28.5)
	for y in range(31,-1,-1):
		if world.blocks.has(Vector3i(24,y,28)):
			player.position.y=y+1.01
			break
	player.velocity=Vector3.ZERO
	cycle.disperse(false)
	cycle.next_wave=8
	cycle.damage_delay=5
	hp=combat.max_hp()
	food=75
	combat.sync()
	if !OS.has_feature("mobile"): Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	tell("Você voltou ao vale com seus itens")
	save()

func eat():
	if bag[6]>0 and food<100:
		bag[6]-=1
		food = minf(100,food+38)
		hud.pulse("Comer")
		chime(560)
	else: tell("Colha os frutos vermelhos" if !bag[6] else "Você já está satisfeito")

func stick(axis):
	var v = Vector2(Input.get_joy_axis(device,axis),Input.get_joy_axis(device,axis+1))
	return v.normalized()*clampf((v.length()-.18)/.82,0,1)

func _input(e):
	if switching or sleeping.active: return
	hud.device_input(e)
	if playing and death_time>0:
		if death_time>=1.4 and ((e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed and hud.revive_button().has_point(e.position) or e is InputEventKey and e.pressed and e.keycode==KEY_ENTER or e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_A): revive()
		return
	if plan.active:
		plan.handle(e)
		return
	if e is InputEventJoypadButton or e is InputEventJoypadMotion:
		if device!=e.device:
			rt_window = 0
			trigger_down = false
			device = e.device
	if e is InputEventJoypadMotion and e.axis==JOY_AXIS_TRIGGER_RIGHT:
		# Some Android mappings rest at half scale. Require a fresh press.
		if e.axis_value<=.55:
			trigger_down = false
			rt_window = 0
		elif e.axis_value>=.7 and !trigger_down:
			trigger_down = true
			if playing and !hud.chat.visible and !pack.active:
				if combat.stats.gear: combat.requested=true
				else: rt_window = 1.1
		return
	if hud.chat.visible:
		hud.chat.handle(e)
		return
	if e is InputEventKey and e.echo: return
	if pack.active:
		pack.handle(self,e)
		return
	if playing and ((e is InputEventKey and e.pressed and e.keycode in [KEY_I,KEY_TAB]) or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_BACK) or (e is InputEventScreenTouch and e.pressed and pack.OPEN.has_point(e.position))):
		pack.toggle(self)
		return
	if !playing:
		hud.menu_input(e)
		return
	if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE or e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_START:
		menu(true)
		return
	if (e is InputEventKey and e.pressed and e.keycode==KEY_P) or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_DPAD_DOWN) or (e is InputEventScreenTouch and e.pressed and pack.profile.OPEN.has_point(e.position)):
		pack.toggle(self)
		pack.sheet=true
		pack.cursor=combat.stats.gear
		return
	if guide.state.village!="" and ((e is InputEventScreenTouch and e.pressed and plan.map_button().has_point(e.position)) or (e is InputEventKey and e.pressed and e.keycode==KEY_M) or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_DPAD_LEFT)):
		plan.open("")
		return
	if shelter.focus or speaker!=null:
		if (e is InputEventScreenTouch and e.pressed and hud.chat.prompt.has_point(e.position)) or (e is InputEventKey and e.pressed and e.keycode==KEY_F) or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_Y):
			get_viewport().set_input_as_handled()
			if shelter.focus: shelter.use()
			else: hud.chat.open()
			return
	if e is InputEventScreenTouch or e is InputEventScreenDrag: hud.touch(e)
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and !OS.has_feature("mobile"):
		if combat.stats.gear: combat.requested=e.pressed or combat.requested
		else: mouse_mine = e.pressed
	if e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED: look(e.relative*.003)
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==2: place = true
		if e.button_index==4: scroll_quick(-1)
		if e.button_index==5: scroll_quick(1)
	if e is InputEventKey and e.pressed:
		if e.keycode==KEY_SPACE: jump = true
		if e.keycode==KEY_E: eat()
		if e.keycode==KEY_Q: cycle.pending=true
		if e.keycode>=KEY_1 and e.keycode<=KEY_9: select_quick(e.keycode-KEY_1)
	if e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_A: jump = true
			JOY_BUTTON_X: eat()
			JOY_BUTTON_B: cycle.pending=true
			JOY_BUTTON_LEFT_SHOULDER: scroll_quick(-1)
			JOY_BUTTON_RIGHT_SHOULDER: scroll_quick(1)

func _physics_process(dt):
	if !playing or hud.chat.visible or pack.active or plan.active: return
	if sleeping.active:
		sleeping.tick(self,dt)
		return
	if death_time>0:
		death_time+=dt
		var t=smoothstep(0,1.15,death_time)
		cam.rotation.z=t*1.24
		cam.position.y=1.6-1.29*t
		return
	if hp<=0:
		fall_down()
		return
	time += dt
	guide.tick(dt)
	village.tick(dt)
	bonds.tick(self,dt)
	timer -= dt
	autosave += dt
	if autosave>15:
		save()
		autosave = 0
	combat.tick(dt)
	jobs.tick(dt)
	cycle.tick(dt)
	village.animate(dt)
	drops.tick(dt)
	look(stick(2)*dt*2.7)
	var keys = Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	var move = (keys+stick(0)+hud.motion).limit_length()
	var v = player.basis*Vector3(move.x,0,move.y)*4.8
	player.velocity.x = v.x
	player.velocity.z = v.z
	player.velocity.y -= 22*dt
	grace=.085 if player.is_on_floor() else maxf(0,grace-dt)
	jump_buffer=.12 if jump else maxf(0,jump_buffer-dt)
	if jump_buffer>0 and grace>0:
		player.velocity.y=7.8
		jump_buffer=0.0
		grace=0.0
		hud.pulse("Pular")
		chime(315)
	jump = false
	var fall = player.velocity.y
	player.move_and_slide()
	player.position.x = clampf(player.position.x,.35,47.65)
	player.position.z = clampf(player.position.z,.35,47.65)
	if player.is_on_floor() and fall < -13: combat.wound((-fall-13)*6)
	food = maxf(0,food-dt*(.22+.18*move.length()*(1-.1*guide.building_level())))
	if food<=0: hp -= dt*3
	elif hp>0 and food>65: hp = minf(combat.max_hp(),hp+dt*2)
	if hp<=0 or player.position.y< -4:
		fall_down()
		return
	speaker=null
	var best = .05
	for person in people:
		if residents.safe(person) or village.data.health[person.who]<=0: continue
		person.update_range()
		if person.nearby:
			var delta = person.position+Vector3.UP*1.4-cam.global_position
			var score = -cam.global_basis.z.dot(delta.normalized())-.12*delta.length()
			if score>best:
				best=score
				speaker=person
	var lt = Input.get_joy_axis(device,JOY_AXIS_TRIGGER_LEFT)>.6
	interact(dt,hud.mining or mouse_mine or rt_window>0,place or (lt and !held))
	rt_window = maxf(0,rt_window-dt)
	held = lt
	place = false

func animate_pick(dt,active):
	var strike = 0.0
	var lift = 0.0
	if active:
		swing = fmod(swing+dt,.32)
		lift = sin(PI*minf(1,swing/.1))
		strike = smoothstep(.07,.17,swing)*(1-smoothstep(.17,.32,swing))
	else:
		swing = 0
	var weight = 1.0 if active else 1-exp(-dt*26)
	pick.position = pick.position.lerp(Vector3(.28,-.36,-.53)+Vector3(-.19,.095,-.23)*strike+Vector3(.03,.06,.045)*lift,weight)
	pick.rotation = pick.rotation.lerp(Vector3(-.44+.38*lift-1.14*strike,-.47+.28*strike,-.35-.43*strike),weight)

func interact(dt,mining,building):
	animate_pick(dt,mining)
	var origin = cam.global_position
	var hit = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(origin,origin-cam.global_basis.z*5,3,[player.get_rid()]))
	shelter.aim(hit)
	outline.visible = !hit.is_empty() and hit.collider.collision_layer==1
	if !outline.visible:
		progress = 0
		return
	var p = Vector3i((hit.position-hit.normal*.01).floor())
	adjacent = Vector3i((hit.position+hit.normal*.01).floor())
	if target!=p or !mining: progress = 0
	target = p
	outline.position = Vector3(p)+Vector3.ONE*.5
	var id = world.blocks.get(p,0)
	if building:
		if !bag[slot]:
			tell("Minere para obter blocos")
		elif adjacent.x>=0 and adjacent.z>=0 and adjacent.x<48 and adjacent.z<48 and adjacent.y<32 and adjacent.y>0 and !guide_cell(adjacent) and !world.blocks.has(adjacent) and !AABB(player.position-Vector3(.3,0,.3),Vector3(.6,1.8,.6)).intersects(AABB(Vector3(adjacent),Vector3.ONE)):
			world.edit(adjacent,slot)
			hud.pulse("Colocar")
			combat.chips(hit.position,world.COLORS[slot],4)
			bag[slot]-=1
			guide.state.built+=1
			chime(175)
		else: tell("Espaço ocupado ou protegido")
	elif mining and id and id!=7 and !guide_cell(p):
		var before=progress
		progress += dt*(1+.08*guide.mining_level())/[1,.35,.72,.55,.22,.9,.35,1,.18][id]
		if before==0 or int(progress*4)>int(before*4):
			combat.chips(hit.position+hit.normal*.06,world.COLORS[id],6 if progress>=1 else 2)
			hud.pulse("Minerar")
		if progress>=1:
			rt_window = 0
			world.edit(p,0)
			var item = 1 if id==6 else (6 if id==8 else id)
			drops.drop(item,Vector3(p)+Vector3.ONE*.5)
			guide.state.mined+=1
			chime(880 if id==5 else 260)
			progress = 0

func guide_cell(p):
	if shelter.occupied.has(p) or village.reserved.has(p): return true
	for post in residents.posts.values():
		var fixed=Vector3i(post.floor())
		if fixed.x==p.x and fixed.z==p.z and abs(fixed.y-p.y)<=1: return true
	for person in people:
		var feet = Vector3i(person.position.floor())
		if p==feet or p==feet+Vector3i.UP or p==feet+Vector3i.DOWN: return true
	return false

func welcome():
	if people.size()>1: return
	village.data.family=true
	for who in ["Marck","Maria","Sara"]:
		var person=preload("res://guia.gd").new()
		person.who=who
		person.game=self
		if !village.data.chats.has(who): village.data.chats[who]=[]
		person.state.history=village.data.chats[who]
		add_child(person)
		people.append(person)
		residents.register(person)

func _exit_tree():
	music.stop()
	sound.stop()
