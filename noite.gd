extends Node3D

const PERIOD = 300.0
var game
var enemies = []
var dark = false
var phase = "Dia"
var clock_text = ""
var cooldown = 0.0
var damage_delay = 0.0
var next_wave = 0.0
var flash = OmniLight3D.new()
var lantern = OmniLight3D.new()
var pending = false

func _ready():
	game=get_parent()
	game.cam.add_child(flash)
	flash.omni_range=8
	flash.light_color=Color("85efff")
	flash.light_energy=0
	add_child(lantern)
	lantern.position=game.residents.posts["Lia"]+Vector3.UP*2.4
	lantern.light_color=Color("ffb554")
	lantern.omni_range=10
	lantern.visible=false

func protected_here():
	return game.guide.quest==2 and game.player.position.distance_to(game.residents.posts["Lia"])<5+(game.village.data.guards*.5 if game.village.count_active("Quartel") else 0)

func tick(dt):
	var hours=game.time*24/PERIOD+8
	var h=fmod(hours,24)
	var day=1+floori(hours/24)
	var night=h>=19 or h<5
	phase="Noite" if night else ("Aurora" if h<7 else ("Poente" if h>=17 else "Dia"))
	clock_text="D%d  •  %02d:%02d  •  %s"%[day,int(h),int(fmod(h,1)*60),phase]
	var light=smoothstep(5,7,h)*(1-smoothstep(17,19,h))
	var sunset=4*light*(1-light)
	var env=game.cam.environment
	var sky=env.sky.sky_material
	sky.sky_top_color=Color("10153b").lerp(Color("2684cc"),light)
	sky.sky_horizon_color=Color("32335c").lerp(Color("99def8"),light).lerp(Color("ff9865"),sunset)
	sky.ground_horizon_color=sky.sky_horizon_color
	env.fog_light_color=sky.sky_horizon_color
	env.background_energy_multiplier=.55+.45*light
	env.ambient_light_color=Color("899aec").lerp(Color("e6eeff"),light)
	env.ambient_light_energy=.26+.27*light
	game.sun.light_energy=.18+.82*light
	game.sun.light_color=Color("929aff").lerp(Color("ffedca"),light).lerp(Color("ffb47c"),sunset)
	game.sun.rotation_degrees=Vector3(-15-52*absf(sin((h-6)*PI/12)),-32+(h-8)*10,0)
	lantern.visible=game.guide.quest==2 and light<.9
	lantern.light_energy=2.5+.17*sin(game.time*4)
	cooldown=maxf(0,cooldown-dt)
	damage_delay=maxf(0,damage_delay-dt)
	flash.light_energy=maxf(0,flash.light_energy-dt*16)
	if dark!=night:
		dark=night
		next_wave=0
		if dark:
			game.tell(game.hud.hint("Anoiteceu · Use Clarão","B","Q"))
		else:
			disperse(true)
			game.tell("Amanheceu • As sombras se foram")
	game.residents.tick(dt)
	if !dark:
		pending=false
		return
	next_wave-=dt
	if next_wave<=0:
		next_wave=22
		for i in range(enemies.size(),3): spawn(i)
	if pending and cooldown<=0:
		flash.light_energy=6
		game.hud.pulse("Clarão")
		game.chime(820)
		cooldown=5
		disperse(false)
	pending=false
	for mob in enemies:
		var delta=game.player.position+Vector3.UP*1.12-mob.position
		var speed=mob.get_meta("speed")
		var safe=protected_here()
		var dir=delta.normalized()
		if safe and mob.position.distance_to(game.residents.posts["Lia"])<6+(game.village.data.guards*.5 if game.village.count_active("Quartel") else 0):
			dir=(mob.position-game.residents.posts["Lia"]-Vector3.UP).normalized()
		var stun=maxf(0,mob.get_meta("stun")-dt)
		mob.set_meta("stun",stun)
		var model=mob.get_child(1)
		var lunge=maxf(0,mob.get_meta("lunge")-dt)
		mob.set_meta("lunge",lunge)
		model.position.z=sin(PI*lunge/.34)*.28
		model.rotation.x=-sin(PI*lunge/.34)*.45
		model.rotation.z=sin(stun*24)*stun*2
		if model.get_child_count()==8:
			for wing in [4,7]:
				model.get_child(wing).rotation.z=sin(game.time*12)*.5*(1 if wing==4 else -1)
		model.get_child(0).material_override.emission_enabled=stun>.09
		model.get_child(0).material_override.emission=Color("ff5142")
		if stun<=0 and game.residents.pursue(mob,dt): continue
		mob.velocity=mob.get_meta("push") if stun>0 else dir*speed
		if mob.test_move(mob.transform,dir*.55): mob.velocity.y=2.4
		mob.move_and_slide()
		mob.rotation.y=atan2(delta.x,delta.z)
		mob.get_child(1).position.y=.09*sin(game.time*4+speed)
		if stun<=0 and !safe and delta.length()<1.22 and damage_delay<=0:
			var ray=PhysicsRayQueryParameters3D.create(mob.position,game.player.position+Vector3.UP,3,[game.player.get_rid()])
			if game.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				mob.set_meta("lunge",.34)
				game.combat.wound(mob.get_meta("damage"))
				damage_delay=1.5
				game.chime(95)
				game.tell("Sombra por perto • Use Clarão!")

func disperse(all):
	for mob in enemies.duplicate():
		if all or mob.position.distance_to(game.player.position)<6:
			enemies.erase(mob)
			mob.queue_free()

func spawn(index):
	var target=game.player.position
	var angle=game.player.rotation.y+index*TAU/3
	var pos=target+Vector3(-sin(angle)*8,2,-cos(angle)*8)
	pos.x=clampf(pos.x,1,47)
	pos.z=clampf(pos.z,1,47)
	while pos.y<33 and (game.world.blocks.has(Vector3i(pos.floor())) or game.village.reserved.has(Vector3i(pos.floor()))):
		pos.y+=1
	var mob=CharacterBody3D.new()
	mob.collision_layer=0
	mob.collision_mask=3
	mob.motion_mode=CharacterBody3D.MOTION_MODE_FLOATING
	var shape=CollisionShape3D.new()
	shape.shape=SphereShape3D.new()
	shape.shape.radius=.33
	mob.add_child(shape)
	var model=Node3D.new()
	mob.add_child(model)
	var brute=index==2
	mob.set_meta("role",index)
	mob.set_meta("raid_delay",0.0)
	mob.set_meta("hp",84 if brute else 48)
	mob.set_meta("max_hp",mob.get_meta("hp"))
	mob.set_meta("stun",0.0)
	mob.set_meta("lunge",0.0)
	mob.set_meta("push",Vector3.ZERO)
	mob.set_meta("speed",1.05 if brute else 1.85)
	mob.set_meta("damage",18 if brute else 10)
	game.box(model,Vector3.ZERO,Vector3(.76,.76,.64),"361450" if brute else "1d3151")
	game.box(model,Vector3(0,-.44,0),Vector3(.5,.24,.44),"501c76")
	for side in [-1,1]:
		game.box(model,Vector3(.31*side,.46,0),Vector3(.16,.3,.21),"794394")
		game.box(model,Vector3(.18*side,.03,.33),Vector3(.19,.105,.05),"ff596a" if brute else "71f9ff")
		var eye=model.get_child(-1).material_override
		eye.emission_enabled=true
		eye.emission=eye.albedo_color
		eye.emission_energy_multiplier=3
		if !brute:
			game.box(model,Vector3(.61*side,.1,0),Vector3(.52,.14,.38),"49408a")
	if brute: model.scale=Vector3.ONE*1.35
	add_child(mob)
	mob.position=pos
	enemies.append(mob)
