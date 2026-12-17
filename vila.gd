extends Node3D

const CATALOG = {
	"Casa":[4,2,"Abriga 2 moradores à noite","b94e37"],
	"Serraria":[6,2,"Produz 1 tronco por minuto ativo","267e75"],
	"Mercado":[5,3,"Maria troca 1 pedra por 2 frutos","eaac35"],
	"Quartel":[6,5,"Permite recrutar pela orácula Lia","5064a2"],
	"Cozinha":[5,4,"Transforma carne em refeições","bd5936"],
	"Cabana":[5,2,"Cada caça rende 2 carnes","79513b"],
	"Enfermaria":[6,4,"1 refeição socorre 1 morador caído","369797"],
	"Oficina":[7,5,"Pesquisa melhorias de produção","63589c"]
}
const MAX_LIFE=200
var problem=""
var labels={}
var details={}
var game
var data = {"tech":0,"study":0.0,"aid":0.0,"jobs":{},"work":{},"boards":0,"meat":0,"meals":0,"levels":{},"life":{},"health":{},"family":false,"lots":{}, "logs":0, "clock":0.0, "guards":0, "chats":{}}
var reserved = {}
var soldiers = []
var offer = ""

func setup(g):
	game = g
	for title in data.lots:
		build(title,data.lots[title])
	for i in data.guards: soldier(i)

func treat(dt):
	if !game.cycle.dark or data.meals<=0 or !data.health.values().has(0):
		data.aid=0.0
		return
	var clinics=count_active("Enfermaria")
	if !clinics: return
	data.aid+=dt*clinics
	if data.aid<12: return
	for person in game.people:
		if data.health[person.who]>0: continue
		data.meals-=1
		data.aid=0.0
		data.health[person.who]=50
		person.marker.text=person.who+" • 50 PV"
		game.residents.retry=0
		game.tell("Enfermaria • "+person.who+" voltou com 50 PV")
		return

func animate(dt):
	var staffed={}
	var jobs=game.jobs
	for worker in jobs.targets:
		var dest=jobs.targets[worker]
		if dest is String and jobs.paths[worker].is_empty() and data.health[worker]>0 and !game.cycle.dark:
			staffed[dest]=true
	for id in details:
		var fx=details[id]
		var distance=game.player.position.distance_squared_to(fx.global_position)
		if distance<900: fx.animate(dt,staffed.has(id))

func tick(dt):
	treat(dt)
	var mills=count_active("Serraria")
	if mills==0 or data.logs>=10*mills: return
	data.clock+=dt
	while data.clock>=60 and data.logs<10*mills:
		data.clock-=60
		data.logs=mini(10*mills,data.logs+mills)

func catalog():
	var lines = PackedStringArray(["Preços em troncos + pedras. Diga o nome da obra para pedir um orçamento."])
	for title in CATALOG:
		var spec = CATALOG[title]
		var price = "%d + %d"%[spec[0],spec[1]]
		if data.lots.has(title): price+=" • %d em funcionamento"%count_active(title)
		lines.append("%s  •  %s  •  %s"%[title,price,spec[2]])
	return "\n".join(lines)

func identify(t):
	for title in CATALOG:
		if game.guide.mentions(t,title.to_lower()+"|"+title.to_lower()+"s"): return title
	if game.guide.mentions(t,"barraca|barracas|barraco|barracos|quarteis"): return "Quartel"
	return ""

func info(title):
	var spec = CATALOG[title]
	return "%s • %d troncos e %d pedras. %s. Você tem %d troncos e %d pedras."%[title,spec[0],spec[1],spec[2],game.bag[3],game.bag[2]]

func location(title):
	var d = Vector3(data.lots[title])-game.player.position
	return "%s a %d m de você, em X %d, Z %d."%[title,roundi(d.length()),data.lots[title].x,data.lots[title].z]

func talk(who,raw):
	var t = game.guide.normalize(raw)
	var last = offer
	offer=""
	var yes = t in ["sim","confirmo","pode","ok","aceito"]
	if t in ["nao","cancelar","agora nao"]: return "Combinado. Nada foi gasto."
	if game.guide.mentions(t,"familia|esposa|filha|marido|pais"):
		return "Marck e Maria são casados. Sara, a filha adulta deles, organiza a guarda do vale."
	if who=="Maria":
		if game.guide.mentions(t,"troca|trocar|comprar|frutos|comida|mercado") or (yes and last=="trade"):
			if !count_active("Mercado"): return "Peça um mercado ao meu marido, Marck. Lá vou trocar uma pedra por dois frutos."
			if game.bag[2]<1: return "Traga uma pedra para a troca."
			if yes:
				game.bag[2]-=1
				game.bag[6]+=2
				return "Dois frutos na mochila! Fale com Lia para guardar um na despensa."
			offer="trade"
			return "Uma pedra por dois frutos. Confirma a troca? (sim ou não)"
		return "Sou Maria, esposa de Marck. Cuido das trocas. Pergunte sobre o mercado ou minha família."
	if who=="Sara":
		if game.guide.mentions(t,"recrutar|recrutamento|guarda|guardas|quartel|exercito|soldado|soldados") or (yes and last=="guard"):
			return "Eu coordeno a guarda. Lia confere casa, quartel e provisões. Diga ‘recrutar’ a ela e confirme a chegada."
		return "Sou Sara, filha de Maria e Marck. Coordeno a guarda. Pergunte como recrutar ou sobre minha família."
	if game.guide.mentions(t,"coletar|retirar|recolher|buscar"):
		if !count_active("Serraria"): return "Primeiro precisamos construir uma serraria."
		var amount = data.logs
		game.bag[3]+=amount
		data.logs=0
		return "Retirou %d troncos. Cada serraria armazena até 10."%amount
	var title = last if yes else identify(t)
	if !CATALOG.has(title): return catalog()
	if game.guide.state.village=="": return "Funde a vila com Lia antes da primeira obra. "+info(title)
	var spec = CATALOG[title]
	if game.bag[3]<spec[0] or game.bag[2]<spec[1]: return info(title)+" Faltam materiais."
	if !yes:
		offer=title
		return info(title)+" Abrir o mapa para escolher o terreno? (sim ou não)"
	game.plan.open(title)
	return "Escolha o terreno no mapa."

func count_active(kind):
	var n=0
	for id in data.lots:
		if id.get_slice(" ",0)==kind and data.life.get(id,MAX_LIFE)>0: n+=1
	return n

func capacity():
	return count_active("Casa")*2

func purchase(title,lot):
	if !CATALOG.has(title) or game.guide.state.village=="" or lot==Vector3i.ZERO: return ""
	var spec=CATALOG[title]
	if game.bag[3]<spec[0] or game.bag[2]<spec[1] or ground_at(Vector2i(lot.x,lot.z))!=lot: return ""
	var id=title
	var n=1
	while data.lots.has(id):
		n+=1
		id=title+" "+str(n)
	game.bag[3]-=spec[0]
	game.bag[2]-=spec[1]
	data.lots[id]=lot
	build(id,lot)
	game.chime(610)
	return id

func max_life(id):
	return MAX_LIFE+100*data.levels.get(id,0)

func improve(id):
	if !data.lots.has(id) or data.life[id]<=0 or data.boards<3 or data.levels.has(id): return false
	data.boards-=3
	data.levels[id]=1
	data.life[id]+=100
	refresh(id)
	return true

func refresh(id):
	var hp=data.life[id]
	labels[id].text=id+(" II" if data.levels.has(id) else "")+"  •  "+(str(hp)+" PV" if hp>0 else "Inativo")
	labels[id].modulate=Color.WHITE if hp>100 else Color("ff895f")

func damage(id,amount):
	if data.life.get(id,0)<=0: return
	data.life[id]=maxi(0,data.life[id]-amount)
	refresh(id)
	if data.life[id]==0:
		game.tell(id+" inativo • Repare no mapa")
		game.residents.evacuate(id)

func repair(id):
	if !data.life.has(id) or data.life[id]>=max_life(id) or !game.bag[3] or !game.bag[2]: return false
	game.bag[3]-=1
	game.bag[2]-=1
	data.life[id]=max_life(id)
	refresh(id)
	return true

func find_lot(skip=Vector2i(-1,-1)):
	var center=Vector2i(int(game.player.position.x),int(game.player.position.z))
	for r in range(1,48):
		for i in range(-r,r+1):
			for edge in [Vector2i(i,r),Vector2i(r,i),Vector2i(-r,i),Vector2i(i,-r)]:
				var cell=center+edge
				if cell==skip: continue
				var base=ground_at(cell)
				if base!=Vector3i.ZERO: return base
	return Vector3i.ZERO

func ground_at(cell):
	problem="Fora dos limites"
	if cell.x<2 or cell.y<2 or cell.x>45 or cell.y>44: return Vector3i.ZERO
	problem="Muito perto de outra obra"
	for lot in data.lots.values():
		if abs(lot.x-cell.x)<5 and abs(lot.z-cell.y)<7: return Vector3i.ZERO
	problem="Área inicial reservada"
	if abs(cell.x-24)<=4 and abs(cell.y-28)<=4: return Vector3i.ZERO
	problem="Área ocupada pelo jogador"
	if abs(cell.x+.5-game.player.position.x)<3 and abs(cell.y+.5-game.player.position.z)<3: return Vector3i.ZERO
	var high=0
	var low=32
	for x in range(-2,3):
		for z in range(-2,3):
			var p=Vector3i(cell.x+x,31,cell.y+z)
			while p.y>0 and !game.world.blocks.has(p): p.y-=1
			problem="Limpe a vegetação e os obstáculos"
			if game.world.blocks.get(p,0) not in [1,2,6]: return Vector3i.ZERO
			high=maxi(high,p.y)
			low=mini(low,p.y)
			problem="Nivele o terreno de 5 × 5"
			if high-low>1 or high>24: return Vector3i.ZERO
			problem="Há objetos ou moradores aqui"
			for y in range(-1,7):
				if game.guide_cell(p+Vector3i.UP*y): return Vector3i.ZERO
	var base=Vector3i(cell.x,high+1,cell.y)
	problem="Entrada bloqueada"
	for y in 2:
		var front=base+Vector3i(0,y,3)
		if game.world.blocks.has(front) or game.guide_cell(front): return Vector3i.ZERO
	problem=""
	return base

func piece(root,p,size,color,solid=true):
	game.box(root,p,size,color)
	if solid:
		var shape = CollisionShape3D.new()
		shape.shape=BoxShape3D.new()
		shape.shape.size=size
		root.add_child(shape)
		shape.position=p

func build(id,base):
	var title=id.get_slice(" ",0)
	if !data.life.has(id): data.life[id]=MAX_LIFE
	var root = StaticBody3D.new()
	root.collision_layer=2
	root.set_meta("lot",id)
	add_child(root)
	root.position=Vector3(base)+Vector3(.5,0,.5)
	for x in range(-2,3):
		for z in range(-2,3):
			if !game.world.blocks.has(base+Vector3i(x,-1,z)):
				piece(root,Vector3(x,-.5,z),Vector3.ONE,"766d62")
			for y in range(-2,5): reserved[base+Vector3i(x,y,z)]=true
	var roof = CATALOG[title][3]
	var wood = "804632"
	for side in [-1,1]:
		for end in [-1,1]:
			piece(root,Vector3(side*1.65,1.4,end*1.65),Vector3(.29,2.8,.29),wood)
		if title in ["Casa","Quartel"]:
			var wall = "e6be87" if title=="Casa" else "778398"
			piece(root,Vector3(side*1.65,1.3,0),Vector3(.2,2.6,3.25),wall)
			piece(root,Vector3(side*1.15,1.3,1.65),Vector3(1,2.6,.2),wall)
			piece(root,Vector3(side*1.15,1.5,1.77),Vector3(.62,.7,.06),"27485b",false)
			piece(root,Vector3(side*1.15,1.5,1.82),Vector3(.07,.7,.05),wood,false)
	if title in ["Casa","Quartel"]:
		game.shelter.furnish(id,root.position)
		piece(root,Vector3(0,1.3,-1.65),Vector3(3.3,2.6,.2),"b29878")
	if title=="Mercado":
		piece(root,Vector3(0,.48,1.35),Vector3(3.2,.96,.7),wood)
		for i in 7:
			piece(root,Vector3((i-3)*.42,1.12,1.35),Vector3.ONE*.32,["f34a39","9cc94c","ffb747"][i%3],false)
	if title=="Enfermaria":
		for side in [-1,1]:
			piece(root,Vector3(side, .34,0),Vector3(.88,.68,2.4),"986844")
			piece(root,Vector3(side,.74,0),Vector3(.93,.15,2.4),"f2f1ce")
			piece(root,Vector3(side,.86,-.78),Vector3(.84,.16,.47),"fffbe8")
		piece(root,Vector3(0,1.45,-1.56),Vector3(3.3,2.8,.18),"f2e9b5")
		for shape in [Vector3(.28,1,.1),Vector3(1,.28,.1)]: piece(root,Vector3(0,1.68,-1.42),shape,roof,false)
	if title=="Cabana":
		for i in 5: piece(root,Vector3(0,.24+.49*i,-1.6),Vector3(3.4,.46,.28),wood)
		for side in [-1,1]:
			piece(root,Vector3(side, .53,.65),Vector3(.9,1.06,.86),"bd8444")
			for y in [.2,.82]: piece(root,Vector3(side,y,.65),Vector3(.95,.12,.92),wood)
		piece(root,Vector3(0,1.65,-1.4),Vector3(.58,.55,.19),"f4d4ac",false)
		for side in [-1,1]: piece(root,Vector3(side*.18,2.1,-1.4),Vector3(.14,.5,.16),"f4d4ac",false)
	if title=="Oficina":
		piece(root,Vector3(0,.55,.6),Vector3(2.7,1.1,.95),wood)
		piece(root,Vector3(0,1.13,.6),Vector3(1.5,.05,.8),"ffe4a0",false)
		for i in 4:
			piece(root,Vector3(0,.22+i*.64,-1.28),Vector3(3,.12,.42),wood)
			for j in 7:
				piece(root,Vector3(-1.22+j*.4,.51+i*.64,-1.28),Vector3(.31,.46,.33),["2a8782","9e4644","d79842"][(i+j)%3],false)
	if title=="Cozinha":
		piece(root,Vector3(-1,1,-1),Vector3(1,2,1),"6e5652")
		piece(root,Vector3(-1,3,-1),Vector3(.6,2.6,.6),"8f6754")
		piece(root,Vector3(-1,.7,-.48),Vector3(.65,.6,.08),"ff912d",false)
		piece(root,Vector3(.6,.43,.85),Vector3(1.8,.86,.65),"aa6740")
		piece(root,Vector3(.6,1.06,.85),Vector3(.6,.42,.55),"303c48")
		piece(root,Vector3(.6,1.28,.85),Vector3(.51,.04,.47),"f7a444",false)
	if title=="Serraria":
		for i in 3:
			piece(root,Vector3(-1+i*.6,.28,-.5),Vector3(.54,.56,2.5),"a7673d")
			piece(root,Vector3(-1+i*.6,.28,.76),Vector3(.4,.4,.04),"edbf82",false)
	if title=="Quartel":
		piece(root,Vector3(0,2.75,0),Vector3(4,.35,4),roof)
		for i in 5:
			for side in [-1,1]:
				piece(root,Vector3((i-2)*.82,3.16,side*1.77),Vector3(.48,.52,.48),"929aaa")
	else:
		for i in 5:
			piece(root,Vector3(0,2.78+i*.34,0),Vector3(4.35-i*.82,.36,4.25),roof)
		if title=="Mercado":
			for i in 7:
				piece(root,Vector3((i-3)*.59,2.5,2.05),Vector3(.59,.38,.15),"fff0ce" if i%2 else roof,false)
	var label = Label3D.new()
	root.add_child(label)
	labels[id]=label
	refresh(id)
	label.position=Vector3(0,2.28,2.17)
	label.pixel_size=.008
	label.outline_size=10
	label.visibility_range_end=16
	var fx=preload("res://detalhes.gd").new()
	root.add_child(fx)
	details[id]=fx
	fx.setup(self,id)

func soldier(i):
	var root = Node3D.new()
	add_child(root)
	root.position=Vector3(data.lots.Quartel)+Vector3(-.85+i*.9,2.93,.5)
	soldiers.append(root)
	for side in [-1,1]:
		game.box(root,Vector3(.12*side,.23,0),Vector3(.19,.46,.22),"283748")
	game.box(root,Vector3(0,.75,0),Vector3(.57,.65,.36),"426cb3")
	game.box(root,Vector3(0,1.28,0),Vector3(.46,.45,.42),"d49564")
	game.box(root,Vector3(0,1.51,0),Vector3(.53,.2,.5),"b8c6d7")
	game.box(root,Vector3(0,1.32,.22),Vector3(.36,.06,.03),"253040")
