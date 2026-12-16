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

func respond(raw):
	var word = raw.strip_edges().to_lower().replace("/","").replace("ã","a").replace("â","a").replace("á","a").replace("é","e")
	match word:
		"oi","ola","hi","ajuda":
			return "Oi! Sou Lia, a guia deste vale. Quer saber do âmbar ou ouvir sobre uma missão?"
		"nome","name","lia":
			return "Me chamo Lia. Minha avó me ensinou a ler as camadas de pedra do vale."
		"ambar","minerar":
			return "Procure manchas douradas na pedra, abaixo da terra. Cave em escada para conseguir voltar."
		"comida","frutos":
			return "Viu os frutos vermelhos nas árvores? Colha um como se fosse um bloco. Depois use Comer."
		"missao","job","quest","sim","entregar":
			if quest==2: return "A lanterna já está acesa. Obrigada! Guarde os próximos cristais para sua coleção."
			if quest==0:
				quest = 1
				game.save()
				return "A lanterna da trilha apagou. Traga 1 âmbar e diga Entregar. Dou 3 frutos em troca."
			if game.bag[5]<1: return "Ainda falta 1 âmbar. Procure os veios dourados abaixo da terra."
			if word!="entregar": return "Você encontrou o âmbar! Diga Entregar para trocar 1 âmbar por 3 frutos."
			game.bag[5]-=1
			game.bag[6]+=3
			quest = 2
			game.save()
			game.chime(740)
			return "A trilha tem luz outra vez! Aqui estão seus 3 frutos. Boa viagem!"
	return "Não conheço essa palavra. Tente nome, missão, âmbar ou comida."
