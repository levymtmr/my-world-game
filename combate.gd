extends Node3D

const NAMES=["Picareta","Espada solar","Arco lunar","Cajado de fogo"]
const COLORS=["60dfce","ffce62","76efff","ff793b"]
const DELAY=[0,.43,.52,.94]
var stats={"level":1,"xp":0,"points":0,"skills":[0,0,0,0],"loot":false,"gear":0,"kills":0,"chest":Vector3i.ZERO}
var game
var chest
var chest_label: Label3D
var lid
var hand=Node3D.new()
var models=[]
var shots=[]
var effects=[]
var cooldown=0.0
var hurt=0.0
var hit=0.0
var requested=false
var buffered=0.0
var casting=false
var lost=0
var chest_cell=Vector3i.ZERO

func max_hp():
	return 100+stats.skills[0]*15

func power(id):
	return [0,28,21,39][id]+stats.skills[id]*[0,5,4,7][id]

func threshold():
	return 60+(stats.level-1)*30

func earn(xp):
	stats.xp+=xp
	while stats.xp>=threshold():
		stats.xp-=threshold()
		stats.level+=1
		stats.points+=3
		game.tell("Nível %d!  +3 pontos na ficha"%stats.level)
		game.chime(970)

func spend(index):
	if stats.points<=0: return
	stats.points-=1
	stats.skills[index]+=1
	if index==0: game.hp+=15
	game.chime(670)
	game.save()

func _ready():
	game=get_parent()
	game.cam.add_child(hand)
	for id in 4:
		var model=Node3D.new()
		hand.add_child(model)
		models.append(model)
	make_models()
	make_chest()
	equip(stats.gear,game.tool_focus or stats.gear!=0)

func make_chest():
	chest_cell=stats.chest
	for r in range(1,13):
		if chest_cell!=Vector3i.ZERO: break
		for x in range(r,-r-1,-1):
			for z in [0]+range(-r,r+1):
				if maxi(abs(x),abs(z))!=r or x==0: continue
				var p=Vector3i(24+x,9,28+z)
				if game.guide_cell(p) or game.world.blocks.has(p) or game.world.blocks.has(p+Vector3i.UP): continue
				if !game.world.blocks.has(p+Vector3i.DOWN): continue
				if game.player.position.distance_to(Vector3(p)+Vector3(.5,0,.5))<.92: continue
				chest_cell=p
				break
			if chest_cell!=Vector3i.ZERO: break
		if chest_cell!=Vector3i.ZERO: break
	if chest_cell==Vector3i.ZERO: return
	stats.chest=chest_cell
	game.shelter.occupied[chest_cell]=true
	game.shelter.occupied[chest_cell+Vector3i.DOWN]=true
	game.shelter.occupied[chest_cell+Vector3i.UP]=true
	chest=game.shelter.body(Vector3(chest_cell)+Vector3(.5,0,.5),0,"Baú")
	game.village.piece(chest,Vector3(0,.31,0),Vector3(.92,.62,.72),"98542c")
	lid=Node3D.new()
	chest.add_child(lid)
	lid.position=Vector3(0,.62,-.36)
	game.box(lid,Vector3(0,.105,.36),Vector3(.96,.21,.77),"c07836")
	for x in [-.34,.34]:
		game.box(chest,Vector3(x,.32,0),Vector3(.09,.64,.76),"344355")
		game.box(lid,Vector3(x,.11,.36),Vector3(.10,.24,.8),"ffbe46")
	game.box(chest,Vector3(0,.51,.39),Vector3(.17,.19,.06),"ffcd4f")
	var label=Label3D.new()
	chest_label=label
	label.text="Baú inicial"
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size=35
	label.pixel_size=.004
	label.outline_size=10
	label.position.y=1.17
	label.visibility_range_end=7
	chest.add_child(label)
	if stats.loot: lid.rotation.x=-1.38

func loot():
	if !stats.loot:
		stats.loot=true
		game.hud.layout_slots()
		equip(1)
		game.chime(810)
		game.save()
	game.pack.toggle(game)
	game.pack.sheet=true
	game.pack.cursor=stats.gear

func make_models():
	var sword=models[1]
	game.box(sword,Vector3(0,.18,0),Vector3(.072,.46,.033),"e8faff")
	game.box(sword,Vector3(0,.18,.018),Vector3(.015,.44,.009),"ffc645")
	game.box(sword,Vector3(0,.42,0),Vector3(.05,.05,.035),"fff7c9")
	game.box(sword,Vector3(0,-.065,0),Vector3(.27,.045,.065),"ffb834")
	game.box(sword,Vector3(0,-.17,0),Vector3(.042,.18,.042),"70443d")
	var bow=models[2]
	for side in [-1,1]:
		for i in 5:
			var a=(i+.5)*.25
			game.box(bow,Vector3(0,side*sin(a)*.38,-cos(a)*.26+.19),Vector3(.035,.107,.053),"42ebed" if i==4 else "b16a38")
			bow.get_child(-1).rotation.x=side*a*.75
	game.box(bow,Vector3(0,0,.11),Vector3(.006,.72,.006),"f6f4d9")
	game.box(bow,Vector3(0,0,-.1),Vector3(.015,.015,.42),"9df8ff")
	var staff=models[3]
	game.box(staff,Vector3.ZERO,Vector3(.045,.57,.045),"79443d")
	for side in [-1,1]:
		game.box(staff,Vector3(side*.06,.27,0),Vector3(.034,.16,.04),"ffb641")
		staff.get_child(-1).rotation.z=-side*.65
	glow(staff,Vector3(0,.37,0),.105,"ff6628")

func glow(parent,p,size,color):
	game.box(parent,p,Vector3.ONE*size,color)
	var obj=parent.get_child(-1)
	obj.rotation.z=PI/4
	var mat=obj.material_override
	mat.emission_enabled=true
	mat.emission=Color(color)
	mat.emission_energy_multiplier=2
	return obj

func equip(id,focus=true):
	if id!=0 and !stats.loot: return
	game.tool_focus=focus
	stats.gear=id
	for i in 4: models[i].visible=i==id
	casting=false
	requested=false
	buffered=0.0
	game.rt_window=0
	game.mouse_mine=false
	game.progress=0
	game.swing=0
	game.hud.mining=false
	for finger in game.hud.fingers.keys():
		if game.hud.fingers[finger]=="mine": game.hud.fingers.erase(finger)
	sync()

func sync():
	var visible_now=game.playing and !game.hud.chat.visible and !game.pack.active
	hand.visible=visible_now and stats.gear!=0
	game.pick.visible=visible_now and stats.gear==0

func line(a,b):
	return game.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,3,[game.player.get_rid()]))

func strike():
	var origin=game.cam.global_position
	var dir=-game.cam.global_basis.z
	var id=stats.gear
	if id==1:
		for mob in game.cycle.enemies.duplicate():
			var d=mob.position-origin
			if d.length()<3.3 and dir.dot(d.normalized())>.54 and line(origin,mob.position).is_empty():
				damage(mob,id)
		return
	var obj=Node3D.new()
	add_child(obj)
	obj.position=origin
	obj.look_at(origin+dir)
	if id==2:
		game.box(obj,Vector3.ZERO,Vector3(.036,.036,.51),"bafaff")
		glow(obj,Vector3(0,0,-.26),.07,"47e4fa")
	else:
		glow(obj,Vector3.ZERO,.32,"ff5017")
		glow(obj,Vector3.ZERO,.25,"ffbc24").rotation.x=.9
		var light=OmniLight3D.new()
		obj.add_child(light)
		light.light_color=Color("ff8130")
		light.omni_range=3.5
		light.light_energy=3
	shots.append({"node":obj,"dir":dir,"id":id,"life":1.6})

func travel(s,dt):
	s.life-=dt
	var a=s.node.position
	var b=a+s.dir*dt*(23 if s.id==2 else 13)
	var wall=line(a,b)
	if !wall.is_empty(): b=wall.position
	var target=null
	var nearest=INF
	for mob in game.cycle.enemies:
		var p=Geometry3D.get_closest_point_to_segment(mob.position,a,b)
		if p.distance_to(mob.position)<.65 and a.distance_to(p)<nearest and line(a,mob.position).is_empty():
			nearest=a.distance_to(p)
			target=mob
	s.node.position=b
	if s.id==3:
		s.node.rotate_object_local(Vector3.UP,dt*9)
		if int(s.life*30)%3==0: burst(b,3,1)
	if target or !wall.is_empty() or s.life<=0:
		if s.id==3:
			var center=target.position if target else b-s.dir*.04
			burst(center,3,15)
			for mob in game.cycle.enemies.duplicate():
				if center.distance_to(mob.position)<2.7 and (mob==target or line(center,mob.position).is_empty()): damage(mob,3)
		elif target: damage(target,2)
		else: burst(b,2,3)
		s.node.queue_free()
		shots.erase(s)

func chips(p,color,count):
	for i in count:
		game.box(self,p,Vector3.ONE*randf_range(.04,.085),color)
		var obj=get_child(-1)
		obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		obj.rotation=Vector3(randf(),randf(),randf())
		effects.append({"node":obj,"v":Vector3(randf_range(-1,1),randf_range(.6,1.8),randf_range(-1,1)),"life":.26,"chip":true})

func burst(p,id,count):
	for i in count:
		var obj=glow(self,p,randf_range(.045,.12),COLORS[id])
		effects.append({"node":obj,"v":Vector3(randf_range(-1,1),randf_range(-.4,1.5),randf_range(-1,1))*2,"life":.33})

func damage(mob,id):
	var amount=power(id)
	mob.set_meta("hp",mob.get_meta("hp")-amount)
	mob.set_meta("stun",.19)
	mob.set_meta("push",(mob.position-game.player.position-Vector3.UP).normalized()*4)
	hit=.18
	var number=Label3D.new()
	add_child(number)
	number.position=mob.position+Vector3.UP*.43
	number.text="−%d"%amount
	number.modulate=Color(COLORS[id])
	number.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	number.font_size=48
	number.outline_size=12
	number.pixel_size=.006*clampf(mob.position.distance_to(game.player.position)/3,1,5)
	effects.append({"node":number,"v":Vector3.UP*1.25,"life":.59})
	burst(mob.position,id,6)
	game.chime(320)
	if mob.get_meta("hp")<=0:
		game.cycle.enemies.erase(mob)
		burst(mob.position,id,12)
		stats.kills+=1
		earn(40 if mob.get_meta("max_hp")>50 else 25)
		mob.queue_free()

func wound(amount):
	game.hp-=amount
	lost=ceili(amount)
	hurt=.38

func tick(dt):
	sync()
	if lid: lid.rotation.x=move_toward(lid.rotation.x,-1.38 if stats.loot else 0,dt*5)
	hurt=maxf(0,hurt-dt)
	hit=maxf(0,hit-dt)
	game.cam.rotation.z=sin(hurt*48)*hurt*.09
	cooldown=maxf(0,cooldown-dt)
	var id=stats.gear
	buffered=.135 if requested and id and cooldown<=.13 else maxf(0,buffered-dt)
	if buffered>0 and id and cooldown<=0:
		buffered=0
		game.hud.pulse("Minerar")
		cooldown=DELAY[id]
		casting=true
		game.chime([0,160,440,225][id])
	requested=false
	var t=clampf(1-cooldown/DELAY[id],0,1) if id else 1.0
	if casting and t>=.27:
		casting=false
		strike()
	var sweep=sin(PI*t)
	hand.position=Vector3(.29,-.2,-.56)
	hand.rotation=Vector3(-.21,-.18,-.33)
	if id==1:
		hand.rotation.z+=sweep*1.94
		hand.position.x-=.36*sweep
		hand.position.y+=.19*sweep
	elif id==2:
		hand.position.x-=.15
		hand.position.z+=.11*sweep
		models[2].get_child(-1).position.z=-.1+.09*minf(1,t/.27) if t<.27 else -.1
		hand.rotation.z+=.25*sweep
		models[2].get_child(-1).visible=t<.27 or t>.82
	elif id==3:
		hand.rotation.x-=sweep*1.29
		hand.position+=Vector3(-.17,.12,-.17)*sweep
	for s in shots.duplicate(): travel(s,dt)
	for fx in effects.duplicate():
		fx.life-=dt
		if fx.has("chip"):
			fx.v.y-=12*dt
			fx.node.rotation.x+=dt*8
		fx.node.position+=fx.v*dt
		fx.node.scale=Vector3.ONE*clampf(fx.life*5,.01,1)
		if fx.life<=0:
			fx.node.queue_free()
			effects.erase(fx)
