extends Node3D

const ITEMS=["Porta","Cama","Tocha"]
const COST=[[2,0],[2,2],[1,0]]
const DESCRIPTIONS=["Abre e fecha uma passagem.","Durma à noite até as 6h.","Ilumina o chão e as cavernas."]
var game
var data={"items":[],"open":{}}
var occupied={}
var doors={}
var focus=null
var floor_hit=false

func setup(g):
	game=g
	for item in data.items: install(item)

func body(p,angle,kind):
	var root=StaticBody3D.new()
	add_child(root)
	root.position=p
	root.rotation.y=angle
	root.collision_layer=2
	root.set_meta("kind",kind)
	return root

func door(p,angle,width,id):
	var axis=Vector3.RIGHT.rotated(Vector3.UP,angle)
	var root=body(p+axis*width*.5,angle,"Porta")
	root.set_meta("id",id)
	root.set_meta("angle",angle)
	root.set_meta("center",p)
	doors[id]=root
	game.village.piece(root,Vector3(-width*.5,1,0),Vector3(width,2,.12),"77402b")
	for side in [-1,1]:
		for i in 5:
			game.box(root,Vector3(-width*(i+.5)/5,1,side*.067),Vector3(width*.19,1.94,.025),"b66a3e" if i%2 else "a85e36")
		for y in [.26,1.74]:
			game.box(root,Vector3(-width*.5,y,side*.091),Vector3(width,.13,.04),"633723")
		game.box(root,Vector3(-width*.81,.97,side*.126),Vector3(.12,.13,.09),"ffcb56")
	if data.open.get(id,false): root.rotation.y-=PI/2

func bed(p,angle):
	var root=body(p,angle,"Cama")
	game.village.piece(root,Vector3(0,.24,0),Vector3(.87,.48,1.86),"784632")
	game.village.piece(root,Vector3(0,.54,0),Vector3(.9,.17,1.88),"fce4b7")
	game.box(root,Vector3(0,.65,.25),Vector3(.91,.12,1.36),"238d90")
	game.box(root,Vector3(0,.69,-.63),Vector3(.72,.16,.39),"fff5db")
	game.box(root,Vector3(0,.72,.73),Vector3(.92,.025,.12),"ffbc52")

func torch(p):
	var root=body(p,0,"Tocha")
	game.village.piece(root,Vector3(0,.39,0),Vector3(.14,.78,.14),"703823")
	game.box(root,Vector3(0,.75,0),Vector3(.24,.19,.24),"433845")
	game.box(root,Vector3(0,.97,0),Vector3(.19,.33,.19),"ffac39")
	var mat=root.get_child(-1).material_override
	mat.emission_enabled=true
	mat.emission=Color("ff972c")
	mat.emission_energy_multiplier=2.6
	var light=OmniLight3D.new()
	root.add_child(light)
	light.position.y=1.14
	light.light_color=Color("ffbd72")
	light.light_energy=2.1
	light.omni_range=5
	light.distance_fade_enabled=true
	light.distance_fade_begin=12
	light.distance_fade_length=5

func furnish(title,p):
	var entry=p+Vector3(0,0,1.65)
	door(entry,0,1.28,title)
	var frame=body(entry,0,"")
	game.village.piece(frame,Vector3(0,2.3,0),Vector3(1.32,.6,.23),"663520")
	if title.get_slice(" ",0)=="Casa":
		bed(p+Vector3(-.97,0,-.42),0)
		get_child(-1).set_meta("house",title)
		torch(p+Vector3(1.2,0,-1.14))

func cells(id,cell,step):
	var area=[cell]
	if id==1: area.append(cell+step)
	if id==0: area.append(cell+Vector3i.UP)
	return area

func craft(id):
	var cost=COST[id]
	if game.bag[3]<cost[0] or game.bag[4]<cost[1]: return "Faltam materiais na mochila."
	if !floor_hit: return "Mire no topo de um bloco de chão."
	var cell=game.adjacent
	var angle=roundf(game.player.rotation.y/(PI/2))*PI/2
	var step=Vector3i(Vector3.FORWARD.rotated(Vector3.UP,angle).round())
	for p in cells(id,cell,step):
		if p.x<0 or p.z<0 or p.x>=48 or p.z>=48 or p.y>=32 or game.world.blocks.has(p) or game.guide_cell(p):
			return "Escolha um espaço livre."
		if (id!=0 or p==cell) and !game.world.blocks.has(p+Vector3i.DOWN): return "Falta apoio no chão."
		if AABB(game.player.position-Vector3(.3,0,.3),Vector3(.6,1.8,.6)).intersects(AABB(Vector3(p),Vector3.ONE)): return "Afaste-se um pouco."
	game.bag[3]-=cost[0]
	game.bag[4]-=cost[1]
	var item={"id":id,"cell":cell,"angle":angle,"step":step}
	data.items.append(item)
	install(item)
	game.chime(430)
	return ""

func install(item):
	for p in cells(item.id,item.cell,item.step):
		occupied[p]=true
		occupied[p+Vector3i.DOWN]=true
	var p=Vector3(item.cell)+Vector3(.5,0,.5)
	match item.id:
		0: door(p-Vector3(item.step)*.42,item.angle,.98,str(item.cell))
		1: bed(p+Vector3(item.step)*.5,item.angle)
		2: torch(p)

func aim(hit):
	focus=null
	floor_hit=!hit.is_empty() and hit.collider.collision_layer==1 and hit.normal.y>.9
	if hit.is_empty() or game.cam.global_position.distance_to(hit.position)>3.4: return
	if hit.collider.get_meta("kind","") in ["Porta","Cama","Baú"]: focus=hit.collider

func prompt():
	if focus.get_meta("kind")=="Baú": return "Abrir baú"
	if focus.get_meta("kind")=="Cama": return "Dormir"
	return "Fechar porta" if data.open.get(focus.get_meta("id"),false) else "Abrir porta"

func use():
	if !focus: return
	if focus.get_meta("kind")=="Baú":
		game.combat.loot()
		return
	if focus.get_meta("kind")=="Cama":
		if game.village.data.life.get(focus.get_meta("house",""),200)==0:
			game.tell("Repare a casa antes de dormir.")
			return
		if !game.cycle.dark:
			game.tell("Você pode dormir das 19h às 5h.")
			return
		var h=fmod(game.time*24/300.0+8,24)
		game.time+=fposmod(6-h,24)*300/24
		game.cycle.tick(0)
		game.hp=minf(game.combat.max_hp(),game.hp+30)
		game.tell("Você descansou até as 6h.")
	else:
		var id=focus.get_meta("id")
		var open=!data.open.get(id,false)
		var delta=game.player.position-focus.get_meta("center")
		var local=delta.rotated(Vector3.UP,-focus.get_meta("angle"))
		if absf(local.y)<1.9 and absf(local.x)<.94 and local.z<.35 and local.z> -1.5:
			game.tell("Dê um passo para trás.")
			return
		data.open[id]=open
		var angle=focus.get_meta("angle")- (PI/2 if open else 0)
		focus.rotation.y=angle
		game.chime(190 if open else 140)
	game.save()
