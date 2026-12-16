extends Node3D

var game
var body = StaticBody3D.new()
var nearby = false
var quest = 0
var marker = Label3D.new()

func _ready():
	# Find an open spot even in a previously edited world.
	var spots = [Vector2i(26,26),Vector2i(22,26),Vector2i(25,25),Vector2i(23,25)]
	for cell in spots:
		var feet = Vector3i(cell.x,9,cell.y)
		if game.world.blocks.has(feet+Vector3i.DOWN) and !game.world.blocks.has(feet) and !game.world.blocks.has(feet+Vector3i.UP):
			position = Vector3(feet)+Vector3(.5,0,.5)
			break
	if position==Vector3.ZERO:
		var y = 31
		while y>0 and !game.world.blocks.has(Vector3i(26,y,26)):
			y-=1
		position = Vector3(26.5,y+1,26.5)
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
	marker.text = "Lia"

func part(x,y,z,w,h,d,c):
	game.box(self,Vector3(x,y,z),Vector3(w,h,d),c)

func update_range():
	var diff = game.player.position-position
	rotation.y = atan2(diff.x,diff.z)
	marker.visible = diff.length()<12
	nearby = diff.length()<=3.6 and game.get_world_3d().direct_space_state.intersect_ray(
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
	if state.stock>0:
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
	if state.stock==0: return "Nossa despensa está vazia. Colha frutos e me peça para guardar comida."
	if quest<2:
		state.topic="missao"
		return "A trilha está escura. Pergunte sobre a missão da lanterna."
	if state.pact=="": return "Vi velas no rio. Precisamos decidir como lidar com os barqueiros de Nara."
	return "Temos %d frutos guardados. Eu levantaria uma casa de madeira perto da trilha."%state.stock

func propose(action,question):
	state.pending=action
	return question+" (sim ou não)"

func confirm(action):
	match action:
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
		if state.village!="" and state.stock==0: return "Estou preocupada com a despensa vazia. E você, já comeu?"
		return "Estou bem. Ainda estranho tanto silêncio. Um dia quero ouvir gente conversando na praça. E você?"
	if mentions(t,"nome da vila|nome do reino|nome do povoado") and state.village!="":
		return "Chamamos nossas terras de %s. Foi você quem escolheu."%state.village
	if mentions(t,"quem e voce|seu nome|sua historia|sobre voce") or t in ["nome","name"]:
		return "Sou Lia. Sei ler as pedras e cuidar de uma horta. Você lidera, mas se faltar comida vou cobrar até do rei."
	if mentions(t,"qual e o meu papel|meu papel|responsavel|meu dever"):
		return "Você governa estas terras. Eu cuido da despensa. Se partilharmos um fruto a cada três minutos, recuperamos energia. Se faltar, a fome aumenta."
	if mentions(t,"quem somos|so nos|sozinhos|populacao|habitantes|quantos|filhos|familia|moradores"):
		return "Somos dois, você e eu. Somos os fundadores. Antes de receber mais gente, quero ter certeza de que há comida e abrigo."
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
		return "Temos %d frutos na despensa e %d na sua mochila. A vila consome um a cada 3 minutos de jogo. Quer saber onde colher?"%[state.stock,game.bag[6]]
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
	if mentions(t,"atributos|atributo|habilidades|profissao|classe|nivel|experiencia"):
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
	return "%s! Vou gravar esse nome na primeira pedra. Somos dois e precisamos comer. Pergunte sobre a despensa."%title

func mining_level():
	return mini(5,int(state.mined/10))

func building_level():
	return mini(5,int(state.built/10))
