extends Node3D

var who = "Lia"
const ROLES = {"Lia":"Orácula","Marck":"Construtor","Maria":"Mercadora","Sara":"Capitã"}
const HELLO = {
	"Lia":"Sou Lia, orácula e estudiosa de Âmbar. Somos os dois primeiros. Funde uma vila e pergunte como receber a família de Marck.",
	"Marck":"Sou Marck, o construtor. Diga catálogo para ver as oito obras. Na segunda página há cozinha, cabana de caça, enfermaria e oficina. Trabalho com troncos e pedras.",
	"Maria":"Bem-vindo! Sou Maria, esposa de Marck e mãe de Sara. Quando tivermos um mercado, farei trocas com você.",
	"Sara":"Sou Sara, filha de Marck e Maria. Já sou adulta e coordeno a guarda. Quer saber como recrutar?"
}
var game
var body = StaticBody3D.new()
var nearby = false
var quest = 0
var marker = Label3D.new()

var model=Node3D.new()
var limbs=[]
var phase=0.0
var impact=0.0
var facing=0.0

func animate(dt,step):
	impact=maxf(0,impact-dt)
	var walking=step.length_squared()>.000001
	if walking:
		facing=atan2(step.x,step.z)
		phase+=step.length()*5
	rotation.y=lerp_angle(rotation.y,facing,minf(1,dt*12))
	var swing=sin(phase)*.55 if walking else 0.0
	for i in limbs.size():
		var arm=i%2==1
		var angle=swing*(-1 if i<2 else 1)*(-1 if arm else 1)
		limbs[i].rotation.z=move_toward(limbs[i].rotation.z,0,dt*5)
		limbs[i].rotation.x=lerpf(limbs[i].rotation.x,angle,minf(1,dt*20))
	var recoil=sin(PI*impact/.36)
	model.position.y=absf(swing)*.14+sin(game.time*3+who.length())*.016
	model.position.z=-recoil*.23
	model.rotation.x=-recoil*.26
	model.rotation.z=recoil*.12
	if impact==0 and model.has_meta("hit"):
		model.remove_meta("hit")
		for mesh in model.find_children("*","MeshInstance3D",true,false):
			mesh.material_override.emission_enabled=false

func react():
	impact=.36
	model.set_meta("hit",true)
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		mesh.material_override.emission_enabled=true
		mesh.material_override.emission=Color("da3828")

func _ready():
	add_child(model)
	for side in [-1,1]:
		for joint in [Vector3(side*.15,.5,0),Vector3(side*.38,1.09,0)]:
			var limb=Node3D.new()
			model.add_child(limb)
			limb.position=joint
			limbs.append(limb)
	# Find an open spot even in a previously edited world.
	var center = {"Lia":Vector2i(26,26),"Marck":Vector2i(22,26),"Maria":Vector2i(21,30),"Sara":Vector2i(27,30)}[who]
	for r in 12:
		for x in range(-r,r+1):
			for z in range(-r,r+1):
				if maxi(abs(x),abs(z))!=r: continue
				for y in [9,10,8,11,7,12]:
					var feet = Vector3i(center.x+x,y,center.y+z)
					if game.world.blocks.get(feet+Vector3i.DOWN,0) not in [1,2,6]: continue
					if Vector3(feet).distance_to(game.player.position-Vector3(.5,0,.5))<.9: continue
					if game.world.blocks.has(feet) or game.world.blocks.has(feet+Vector3i.UP) or game.guide_cell(feet): continue
					if feet.x==24 and feet.z==28: continue
					position = Vector3(feet)+Vector3(.5,0,.5)
					break
				if position!=Vector3.ZERO: break
			if position!=Vector3.ZERO: break
		if position!=Vector3.ZERO: break
	add_child(body)
	body.collision_layer = 2
	var shape = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(.7,1.95,.65)
	body.add_child(shape)
	shape.position.y = .975
	game.player.collision_mask = 3
	for side in [-1,1]:
		part(side*.15,.25,0,.24,.5,.27,"32455c")
		part(side*.15,.10,.04,.255,.2,.36,"593734")
		part(side*.38,.86,0,.19,.46,.29,"197e86")
		part(side*.38,.57,0,.17,.18,.24,"d78b58")
	part(0,.81,0,.59,.73,.38,"22aaa1")
	part(0,.65,0,.61,.12,.4,"733f31")
	part(0,.65,.22,.13,.1,.05,"ffcb55")
	part(0,1.15,0,.66,.16,.48,"f06939")
	part(.16,1,.22,.15,.28,.05,"f06939")
	part(0,1.49,0,.58,.54,.51,"edaa71")
	part(0,1.56,-.18,.64,.54,.29,"512e32")
	for side in [-1,1]:
		part(side*.13,1.49,.26,.065,.091,.028,"282336")
		part(side*.29,1.52,.1,.07,.32,.26,"512e32")
	part(0,1.37,.26,.11,.025,.018,"934433")
	part(0,1.79,0,.78,.09,.72,"cf782e")
	part(0,1.9,0,.59,.16,.55,"ffbe46")
	part(0,1.87,.31,.19,.18,.12,"38465b")
	part(0,1.87,.38,.125,.12,.03,"fff7b1")
	add_child(marker)
	marker.position.y = 2.23
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.font_size = 40
	marker.pixel_size = .004
	marker.outline_size = 10
	marker.text = who
	if who=="Marck":
		part(0,1.32,.27,.49,.21,.09,"653425")
		part(0,.91,.215,.44,.44,.055,"7c462b")
	elif who=="Maria":
		part(0,.52,0,.7,.66,.48,"963751")
		part(0,1.61,-.32,.68,.57,.34,"ac543c")
	elif who=="Sara":
		part(0,1.55,-.38,.25,.66,.26,"4d2a25")
		part(0,.89,.22,.43,.36,.065,"9aafcd")
	else:
		part(0,.43,0,.69,.77,.49,"443681")
		part(0,1.04,.26,.12,.14,.04,"ffe085")

func part(x,y,z,w,h,d,c):
	if c=="22aaa1" or c=="197e86": c={"Lia":"7855bd","Marck":"c66c2f","Maria":"c44460","Sara":"315584"}[who]
	if y>=1.79 and who!="Marck":
		if y==1.87 and who!="Lia": return
		c={"Lia":"513998","Maria":"f9d68d","Sara":"60799c"}[who]
	var parent=model
	if absf(x)==.15 or absf(x)==.38:
		parent=limbs[(2 if x>0 else 0)+(1 if y>.5 else 0)]
	game.box(parent,Vector3(x,y,z)- (parent.position if parent!=model else Vector3.ZERO),Vector3(w,h,d),c)

func update_range():
	var diff = game.player.position-position
	if diff.length()<3 and !game.cycle.dark: facing=atan2(diff.x,diff.z)
	marker.visible = diff.length()<12
	nearby = diff.length()<=3.9 and game.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(game.cam.global_position,position+Vector3.UP*1.5,1,[game.player.get_rid()])).is_empty()

var state = {
	"leader":"","village":"","history":[],"topic":"","pending":"",
	"stock":0,"elapsed":0.0,"days":0,"mined":0,"built":0,"pact":""
}

func tick(dt):
	if state.village=="": return
	state.elapsed += dt
	if state.elapsed<180: return
	state.elapsed -= 180
	var supplies=game.village.data
	if supplies.meals>0:
		supplies.meals-=1
		state.days+=1
		game.food=minf(100,game.food+40)
		for key in supplies.health:
			if supplies.health[key]>0:
				supplies.health[key]=mini(100,supplies.health[key]+20)
		for person in game.people:
			var life=supplies.health[person.who]
			if life>0: person.marker.text=person.who if life==100 else person.who+" • %d PV"%life
		game.tell("Refeição da cozinha • %d restantes"%supplies.meals)
	elif state.stock>0:
		state.stock-=1
		state.days+=1
		game.food=minf(100,game.food+22)
		game.tell("Refeição partilhada • %d na despensa"%state.stock)
	else:
		state.days=0
		game.food=maxf(0,game.food-12)
		game.tell("A vila está sem comida. Leve frutos à Lia.")
	game.save()

func normalize(raw):
	var t = raw.to_lower()
	for pair in ["áa","àa","ãa","âa","ée","êe","íi","óo","ôo","õo","úu","çc"]:
		t = t.replace(pair[0],pair[1])
	for c in ".,;:!?-/()":
		t = t.replace(c," ")
	return " ".join(t.split(" ",false))

func mentions(t,terms):
	for term in terms.split("|"):
		if (" "+t+" ").contains(" "+term+" "): return true
	return false

func step():
	if state.village=="":
		state.pending="found"
		return "Vamos fundar uma vila?"
	if !game.village.data.family: return "Diga ‘receber família’ para conferir os recursos que faltam."
	if state.stock==0 and game.village.data.meals==0: return "Nossa despensa está vazia. Colha frutos e me peça para guardar comida."
	if quest<2:
		state.topic="missao"
		return "A trilha está escura. Pergunte sobre a missão da lanterna."
	if state.pact=="": return "Vi velas no rio. Precisamos decidir como lidar com os barqueiros de Nara."
	return "Temos %d frutos guardados. Eu levantaria uma casa de madeira perto da trilha."%state.stock

func propose(action,question):
	state.pending=action
	return question+" (sim ou não)"

func arrivals(guard,approved=false):
	var town=game.village
	if state.village=="": return "Primeiro precisamos fundar a vila. Diga ‘vamos fundar uma vila’ e escolha o nome."
	if guard:
		if !town.data.family: return "Antes da guarda precisamos receber a família de Marck. "+arrivals(false)
		if town.data.guards>=4: return "Já temos quatro guardas na vila."
		var missing=[]
		for title in ["Casa","Quartel"]:
			if !town.count_active(title): missing.append(title)
		if state.stock<1: missing.append("1 fruto na despensa")
		if !missing.is_empty(): return "Para trazer um guarda ainda falta: "+", ".join(missing)+". Peça as obras a Marck e me diga ‘guardar fruto’ para abastecer a despensa."
		if !approved: return propose("guard","Casa e quartel prontos. Há %d frutos na despensa. Usar 1 para receber um guarda sob o comando de Sara?"%state.stock)
		state.stock-=1
		town.soldier(town.data.guards)
		town.data.guards+=1
		return "Chegou um guarda. Temos %d de 4 postos ocupados."%town.data.guards
	if town.data.family: return "Marck, Maria e Sara já estão aqui. Para receber um guarda, diga ‘recrutar’."
	var fruit=state.stock+game.bag[6]
	var summary="Marck, Maria e Sara precisam de 4 troncos, 2 pedras e 3 frutos. "
	if game.bag[3]<4 or game.bag[2]<2 or fruit<3:
		return summary+"Faltam %d troncos, %d pedras e %d frutos. Conto a mochila e a despensa. Volte e diga ‘receber família’."%[maxi(0,4-game.bag[3]),maxi(0,2-game.bag[2]),maxi(0,3-fruit)]
	var from_bag=mini(3,game.bag[6])
	if !approved: return propose("family",summary+"Usar os materiais e %d frutos da mochila mais %d da despensa para trazê-los agora?"%[from_bag,3-from_bag])
	game.bag[3]-=4
	game.bag[2]-=2
	game.bag[6]-=from_bag
	state.stock-=3-from_bag
	game.welcome()
	game.chime(670)
	return "Somos cinco! Marck está à esquerda do ponto inicial. Maria e Sara estão do outro lado da clareira. Pergunte a Marck pelo catálogo."

func confirm(action):
	match action:
		"family","guard": return arrivals(action=="guard",true)
		"stock":
			if game.bag[6]<1: return "Você não tem frutos na mochila. Vamos colher primeiro."
			game.bag[6]-=1
			state.stock+=1
			return "Guardei um fruto. Agora temos %d na despensa."%state.stock
		"pact","watch":
			if state.pact!="": return "Já decidimos o destino da trilha."
			state.pact = "Aliança com Nara" if action=="pact" else "Vigília do vale"
			if action=="pact":
				state.stock+=3
				return "Os barqueiros aceitaram nossa aliança. Trouxeram três frutos e um aviso sobre Vargo."
			game.bag[3]+=4
			return "Vamos vigiar a passagem por conta própria. Separei quatro troncos para você construir."
		"trade":
			if quest!=1 or !game.bag[5]: return "Ainda precisamos de um âmbar."
			game.bag[5]-=1
			game.bag[6]+=3
			quest=2
			game.chime(740)
			return "Veja a luz na trilha! Aqui estão seus três frutos. Podemos guardar um para a vila."
	return step()

func respond(raw):
	var social = game.bonds.talk(game,who,normalize(raw))
	if social!="":
		state.pending=""
		game.village.offer=""
		return social
	if who!="Lia": return game.village.talk(who,raw)
	var t = normalize(raw)
	var pending = state.pending
	state.pending=""
	if t in ["nao","agora nao","cancelar","deixa","melhor nao"]:
		return "Tudo bem. O que você tem em mente?"
	if t in ["sim","claro","aceito","pode","vamos","isso","confirmo","ok","quero"]:
		if pending in ["name","found"]:
			state.pending="name"
			return "Qual nome você escolheu para a vila?"
		if pending!="": return confirm(pending)
		if state.topic in ["comida","missao","ambar"]: t="onde"
		else: t=state.topic
	var cleaned = raw.strip_edges().trim_suffix(".").trim_suffix("!").trim_suffix("?")
	for intro in ["oi, ","olá, ","lia, ","oi lia, ","oi ","olá "]:
		if cleaned.to_lower().begins_with(intro): cleaned=cleaned.substr(intro.length())
	for prefix in ["meu nome é ","meu nome e ","me chamo ","pode me chamar de ","eu me chamo ","eu sou o rei ","eu sou o ","eu sou a "]:
		if cleaned.to_lower().begins_with(prefix):
			state.leader=cleaned.substr(prefix.length()).split(",")[0].left(24).strip_edges()
			return "Prazer, %s. Eu sou Lia. Somos os dois primeiros aqui. "%state.leader+step()
	if t=="noite" or (mentions(t,"noite") and !mentions(t,"boa noite")) or mentions(t,"sombras|sombra|ciclo|noites|anoitecer|horas|clarao|monstros|criaturas"):
		return "Das 19h às 5h, duas sombras aladas e um vulto perseguem viajantes. Clarão afasta as próximas por magia. Use B ou Q. Acenda minha lanterna para proteger a praça."
	if mentions(t,"abrigo|abrigos|vagas|moradia|moradias|casas"):
		return "Cada casa ativa acolhe dois moradores. Temos %d vagas para %d pessoas. Deixe um caminho livre até a entrada. Os guardas dormem no quartel."%[game.village.capacity(),game.people.size()]
	if mentions(t,"recrutar|recrutamento|receber guarda|receber um guarda|trazer guarda|novo guarda|novo soldado"):
		return arrivals(true)
	if mentions(t,"receber familia|receber a familia|convidar|chegada|novos moradores|novos habitantes|novos npcs|trazer a familia|acolher|condicoes"):
		return arrivals(game.village.data.family and !mentions(t,"familia|marck|maria|sara"))
	if !game.village.data.family and mentions(t,"marck|mack|construtor|maria|sara|familia|mercado|serraria|quartel|catalogo|comprar casa"):
		return arrivals(false)
	if mentions(t,"marck|mack|construtor|catalogo|obras|construcoes"):
		return "Marck está à esquerda da praça inicial. Fale com ele para comprar. "+game.village.catalog()
	if mentions(t,"maria|mercadora"):
		return "Maria é esposa de Marck e mãe de Sara. Ela troca pedra por frutos depois que o mercado fica pronto."
	if mentions(t,"sara|recrutar|guardas|exercito|soldados"):
		return "Sara, filha adulta de Marck e Maria, dirige a guarda. Diga recrutar para eu conferir casa, quartel e 1 fruto da despensa. Temos %d de 4."%game.village.data.guards
	if mentions(t,"oracula|saber|conhecimento|estudiosa|biblioteca"):
		return "Estudo a história de Âmbar. Posso explicar os povos, construções, recursos, atributos, missões e a guarda. Sobre o que quer aprender?"
	if mentions(t,"recursos|inventario|materiais"):
		return "Na mochila há %d troncos, %d pedras, %d âmbares e %d frutos. Extraia troncos das árvores e pedra abaixo da terra."%[game.bag[3],game.bag[2],game.bag[5],game.bag[6]]
	if mentions(t,"oficina|pesquisa|pesquisar|conservas|corte preciso"):
		return "Peça uma oficina a Marck. Em Vila, abra Equipe e escolha Oficina. Cada pesquisa leva 60 segundos de trabalho. Corte preciso dobra as tábuas por tronco. Conservas rende três refeições por carne."
	if mentions(t,"enfermaria|socorro"):
		return "À noite, a enfermaria gasta uma refeição para levantar um morador caído com 50 PV. Leva 12 segundos com uma enfermaria ativa."
	if mentions(t,"cabana|cabana de caca"):
		return "Uma cabana de caça ativa dobra a carne por coelho. O bônus não se acumula. Escolha Caça em Vila, na tela Equipe."
	if mentions(t,"trabalho|trabalhar|delegar|tarefas|cacador|caca|cozinhar|tabuas|melhorar"):
		return "Abra Vila e escolha Equipe. Designe alguém para caçar e outra pessoa para cozinhar. Na serraria, troncos viram tábuas. Com três tábuas, selecione uma obra intacta no mapa para reforçá-la."
	var building = game.village.identify(t)
	if building!="" and !mentions(t,"fundar|chamada|chamado"):
		if game.village.data.lots.has(building): return game.village.location(building)+" "+game.village.CATALOG[building][2]+"."
		return "Marck pode construir. "+game.village.info(building)
	if mentions(t,"meu nome|quem sou eu"):
		return "Você é %s, quem governa estas terras."%state.leader if state.leader!="" else "Ainda não me disse. Pode escrever ‘me chamo…’."
	if state.village=="":
		for pattern in ["vila chamada ","reino chamado ","vila de nome ","cidade chamada ","aldeia chamada ","reino vai se chamar "]:
			var idx = cleaned.to_lower().find(pattern)
			if idx>=0: return found(cleaned.substr(idx+pattern.length()))
		for prefix in ["vamos chamar de ","vamos chamar a vila de ","o nome da vila é ","fundar ","chamar de ","a vila vai se chamar ","nossa vila se chama "]:
			if cleaned.to_lower().begins_with(prefix) and !mentions(t,"fundar uma vila|fundar um reino|fundar a vila"):
				return found(cleaned.substr(prefix.length()))
		if pending=="name" and !raw.contains("?") and t.split(" ").size()<=4 and !mentions(t,"missao|ajuda|oi|comida|como|quero|sim|nao|tudo bem|quem|onde|voce|porque"):
			return found(cleaned)
	if t in ["por que","porque","onde","onde fica","onde encontro","onde consigo","como assim","me conte mais","e depois","mais","como","e agora","e ele","e eles","e ela"]:
		match state.topic:
			"nara": return "Nara fica depois da curva do rio. Vargo cobra pedágio dos barcos. Se abrirmos a trilha, eles podem fugir por aqui."
			"comida": return "Procure os cubos vermelhos sob as folhas. Segure Minerar. Depois use Comer ou me peça para guardar um fruto."
			"ambar","missao": return "Logo abaixo da terra há pedra com pontos dourados. Abra degraus na encosta para poder subir de volta."
			"vila": return step()
	if mentions(t,"como vai|tudo bem|como voce esta|como esta voce|como se sente|ta bem"):
		if state.village!="" and state.stock==0 and game.village.data.meals==0: return "Estou preocupada com a despensa vazia. E você, já comeu?"
		return "Estou bem. Ainda estranho tanto silêncio. Um dia quero ouvir gente conversando na praça. E você?"
	if mentions(t,"nome da vila|nome do reino|nome do povoado") and state.village!="":
		return "Chamamos nossas terras de %s. Foi você quem escolheu."%state.village
	if mentions(t,"quem e voce|seu nome|sua historia|sobre voce") or t in ["nome","name"]:
		return "Sou Lia, orácula de Âmbar. Estudo as pedras, os povos e as artes do vale. Você lidera, mas se faltar comida vou cobrar até do rei."
	if mentions(t,"qual e o meu papel|meu papel|responsavel|meu dever"):
		return "Você governa estas terras. Eu cuido da despensa. Se partilharmos um fruto a cada três minutos, recuperamos energia. Se faltar, a fome aumenta."
	if mentions(t,"quem somos|so nos|sozinhos|populacao|habitantes|quantos|filhos|familia|moradores"):
		if !game.village.data.family: return "Somos dois, você e eu. Pergunte como receber a família."
		return "Somos %d. Você e eu fundamos o vale, depois chegaram Marck, Maria e Sara. Temos %d guardas."%[5+game.village.data.guards,game.village.data.guards]
	if mentions(t,"estou bem|to bem|estou feliz|tambem estou bem"):
		return "Que bom! Então vamos aproveitar o dia. "+step()
	if mentions(t,"medo|preocupado|preocupada|triste|cansado|cansada"):
		return "Não precisamos resolver tudo hoje. Podemos começar com uma coisa pequena. "+step()
	if mentions(t,"nao") and mentions(t,"guardar|guarde|estocar|depositar|doar|entregar|trocar|alianca|vigiar"):
		return "Tudo bem. Não vou mexer em nada."
	if mentions(t,"guardar|guarde|estocar|depositar|doar|doe|abastecer|reserve|reservar"):
		state.topic="comida"
		if state.village=="": return step()
		if game.bag[6]==0: return "Sua mochila está sem frutos. Quer saber onde colher?"
		return propose("stock","Tem %d frutos na mochila. Posso guardar um para nossa próxima refeição?"%game.bag[6])
	if mentions(t,"onde colher|onde acho comida|onde encontro comida|como comer|como colher"):
		state.topic="comida"
		return "Sob as folhas há frutos vermelhos. Use Minerar para colher. Pode comer agora ou reservar um para o povoado."
	if mentions(t,"comida|fruto|frutos|comer|despensa|fome|alimento|alimentos|comemos"):
		state.topic="comida"
		return "Temos %d refeições e %d frutos na despensa. A cada 3 minutos usamos uma refeição ou, na falta dela, um fruto."%[game.village.data.meals,state.stock]
	if mentions(t,"missao|tarefa|trabalho|job|quest|lanterna|entregar|entrego|trouxe|trocar"):
		state.topic="missao"
		if quest==2: return "A trilha continua iluminada graças a você. "+step()
		if quest==0:
			quest=1
			return "Preciso acender a lanterna da trilha. Traga um âmbar e eu te dou três frutos. Quer saber onde procurar?"
		if game.bag[5]==0: return "Ainda falta um âmbar. Quer uma dica de onde procurar?"
		return propose("trade","Posso usar um âmbar da sua mochila para acender a lanterna em troca de três frutos?")
	if mentions(t,"ambar|mina|minerar|pedra|pedras|minerio|cristal|escavar"):
		state.topic="ambar"
		return "O âmbar brilha em veios dourados sob a terra. Você tem %d. Preciso de um para a lanterna."%game.bag[5] if quest<2 else "Já acendemos a lanterna. Há mais âmbar nas pedras abaixo da terra."
	if mentions(t,"bau|equipamentos|espada|arco|cajado|bola de fogo"):
		return "Procure o baú ao lado do ponto inicial. Abra com Y ou F. A ficha permite escolher a picareta, espada, arco ou cajado."
	if mentions(t,"nivel|experiencia|pontos|xp|status|ficha"):
		var hero=game.combat.stats
		return "Nível %d, %d de %d XP e %d pontos livres. Derrote sombras para ganhar XP. Abra a ficha e escolha os atributos."%[hero.level,hero.xp,game.combat.threshold(),hero.points]
	if mentions(t,"atributos|atributo|habilidades|profissao|classe"):
		return "Mineração %d • Construção %d. Cada dez blocos dão um nível. Você extrai mais rápido e gasta menos energia andando conforme aprende."%[mining_level(),building_level()]
	if mentions(t,"quem e vargo|quem e o vargo|sobre vargo"):
		state.topic="nara"
		return "Vargo é o senhor das Cinzas. Ele fechou o rio para cobrar dos barcos de Nara. Se eles vierem pedir ajuda, o que faremos?"
	if mentions(t,"nara|vargo|barqueiros|inimigos|inimigo|vilao|viloes|povos|alianca|aliados|vigiar|vigilia|guerra|perigos"):
		state.topic="nara"
		if state.pact!="": return "Nosso conselho decidiu pela opção ‘%s’. Vargo continua rondando as margens do rio."%state.pact
		if state.village!="" and quest==2:
			if !raw.contains("?") and !mentions(t,"nao") and mentions(t,"alianca|aliar|aceitar|aliados"): return propose("pact","Abrimos a trilha para Nara em troca de três frutos? Essa escolha é definitiva.")
			if !raw.contains("?") and mentions(t,"vigiar|vigilia"): return propose("watch","Recusamos a aliança e ficamos com quatro troncos para construir? Essa escolha é definitiva.")
			return "Vargo persegue os barqueiros de Nara. Podemos fazer uma aliança ou vigiar a trilha sozinhos. O que prefere?"
		return "Os barqueiros de Nara fogem de Vargo, senhor das Cinzas. Para negociar, precisamos fundar a vila e acender a lanterna."
	if mentions(t,"idade media|tecnologia|epoca|era|futuro|evoluir"):
		return "Vivemos em tempos de castelos e pequenas aldeias. Sonho com um moinho que use a corrente do rio para moer grãos. Por enquanto temos só as mãos."
	if mentions(t,"magia|magias|feitico|mago"):
		return "Os barqueiros contam que o âmbar guarda a memória da terra. Nunca vi ninguém lançar um feitiço aqui."
	if mentions(t,"casa|construir|madeira|troncos|abrigo|castelo|muralha"):
		return "Eu começaria por uma casa na clareira. Extraia troncos, selecione a madeira e use Colocar. Você tem %d troncos."%game.bag[3]
	if mentions(t,"vila|aldeia|povoado|cidade|civilizacao|reino|povo|rei|fundar|terras|lider|governar|sobreviver"):
		state.topic="vila"
		if state.village=="":
			state.pending="name"
			return "Eu cuido das provisões e você governa. Como vamos chamar nossa vila? Escreva só o nome."
		return "%s tem dois fundadores e %d refeições seguidas. "%[state.village,state.days]+step()
	if mentions(t,"oi|ola|hi|bom dia|boa tarde|boa noite|opa|e ai|oie"):
		return "Oi, %s! "%(state.leader if state.leader!="" else "viajante")+step()
	if mentions(t,"obrigado|obrigada|valeu"): return "Por nada. É bom dividir esse começo com você."
	if mentions(t,"ajuda|fazer|agora|precisamos|plano|objetivo|proximo|conselho|sugere"): return step()
	return "Não sei bem o que você quis dizer. Pode reformular? "+step()

func found(value):
	var title = value.strip_edges()
	if title.length()<2 or title.length()>24:
		state.pending="name"
		return "Escolha um nome de 2 a 24 letras."
	state.village=title
	state.topic="vila"
	game.chime(520)
	return "%s! Vou gravar esse nome na primeira pedra. Pergunte como receber a família de Marck."%title

func mining_level():
	return mini(5,int(state.mined/10))

func building_level():
	return mini(5,int(state.built/10))
