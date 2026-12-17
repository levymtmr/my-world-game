extends Camera3D

var game
const MAP_BUTTON=Rect2(0,0,76,68)

func map_button():
	return Rect2(Vector2(game.hud.s.x-381,26),MAP_BUTTON.size)

var town
var active=false
var title=""
var cell=Vector2i.ZERO
var site=Vector3i.ZERO
var reason=""
var repair_id=""
var upgrade_id=""
var valid=false
var controls=[]
var sky=Environment.new()

func _ready():
	game=get_parent()
	town=game.village
	projection=Camera3D.PROJECTION_ORTHOGONAL
	rotation_degrees=Vector3(-90,0,0)
	sky.background_mode=Environment.BG_COLOR
	sky.background_color=Color("132b38")
	sky.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color=Color.WHITE
	sky.ambient_light_energy=.82
	environment=sky

func open(kind):
	game.hud.chat.close()
	title=kind
	active=true
	game.clear_actions()
	game.pick.hide()
	game.combat.hand.hide()
	game.outline.hide()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	make_current()
	full_view()
	var lot=town.find_lot() if kind!="" else Vector3i.ZERO
	var pos=Vector3i(game.player.position.floor()) if lot==Vector3i.ZERO else lot
	select(Vector2i(pos.x,pos.z))

func full_view():
	size=65
	position=Vector3(24,65,24)

func close():
	active=false
	game.jobs.opened=false
	game.cam.make_current()
	game.combat.sync()
	if !OS.has_feature("mobile"): Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func select(value):
	cell=value.clamp(Vector2i.ZERO,Vector2i(47,47))
	if size<60:
		position.x=clampf(cell.x+.5,6,42)
		position.z=clampf(cell.y+.5,6,42)
	repair_id=""
	upgrade_id=""
	valid=false
	for id in town.data.lots:
		var p=town.data.lots[id]
		if abs(p.x-cell.x)<=2 and abs(p.z-cell.y)<=2:
			if town.data.life[id]<town.max_life(id):
				repair_id=id
				valid=game.bag[2]>=1 and game.bag[3]>=1
				reason="%s  •  %d/%d PV"%[id,town.data.life[id],town.max_life(id)]
			elif title=="" and !town.data.levels.has(id):
				upgrade_id=id
				valid=town.data.boards>=3
				reason=id+"  •  Reforçar  +100 PV"
			elif title=="": reason=id+" II  •  300 PV"
			else: reason="Ocupado por "+id
			return
	if title=="":
		reason="Toque na obra para reparar ou reforçar"
		return
	site=town.ground_at(cell)
	reason=town.problem
	if site==Vector3i.ZERO: return
	var price=town.CATALOG[title]
	if game.bag[3]<price[0] or game.bag[2]<price[1]:
		reason="Materiais insuficientes"
		return
	valid=true
	reason="Terreno livre"

func confirm():
	select(cell)
	if !valid: return
	var result=""
	if upgrade_id!="":
		if !town.improve(upgrade_id): return
		result=upgrade_id+" • Nível II"
	elif repair_id!="":
		if !town.repair(repair_id): return
		result=repair_id+" reparado"
	else:
		result=town.purchase(title,site)
		if result=="": return
		result+=" • Obra concluída"
	close()
	game.tell(result)
	game.save()

func layout():
	var s=game.hud.s
	controls=[Rect2(54,s.y-90,214,66),Rect2(s.x-324,s.y-90,270,66),Rect2(54,122,214,60),Rect2(54,194,214,60)]

func handle(e):
	if game.jobs.opened:
		game.jobs.handle(e)
		return
	layout()
	if title=="" and ((e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed and team_button().has_point(e.position) or e is InputEventKey and e.pressed and e.keycode==KEY_T or e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_RIGHT_SHOULDER):
		game.jobs.show_team()
		return
	if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed and e.button_index==1:
		for i in controls.size():
			if controls[i].has_point(e.position):
				match i:
					0: close()
					1: confirm()
					2: zoom_map()
					3: suggest()
				return
		var point=project_position(e.position,20)
		select(Vector2i(floori(point.x),floori(point.z)))
		return
	var k=-1
	var b=-1
	if e is InputEventKey and e.pressed: k=e.keycode
	elif e is InputEventJoypadButton and e.pressed: b=e.button_index
	else: return
	if k==KEY_ESCAPE or b==JOY_BUTTON_B: close()
	elif k==KEY_ENTER or b==JOY_BUTTON_A: confirm()
	elif k==KEY_Z or b==JOY_BUTTON_X: zoom_map()
	elif k==KEY_G or b==JOY_BUTTON_Y: suggest()
	elif k in [KEY_LEFT,KEY_A] or b==JOY_BUTTON_DPAD_LEFT: select(cell+Vector2i.LEFT)
	elif k in [KEY_RIGHT,KEY_D] or b==JOY_BUTTON_DPAD_RIGHT: select(cell+Vector2i.RIGHT)
	elif k in [KEY_UP,KEY_W] or b==JOY_BUTTON_DPAD_UP: select(cell+Vector2i.UP)
	elif k in [KEY_DOWN,KEY_S] or b==JOY_BUTTON_DPAD_DOWN: select(cell+Vector2i.DOWN)

func suggest():
	if !title:
		var keys=town.data.lots.keys()
		for i in range(1,keys.size()+1):
			var id=keys[(keys.find(repair_id)+i)%keys.size()]
			if town.data.life[id]<town.max_life(id):
				var p=town.data.lots[id]
				select(Vector2i(p.x,p.z))
				return
		reason="Todas as obras estão intactas"
		return
	var lot=town.find_lot(cell)
	if lot!=Vector3i.ZERO: select(Vector2i(lot.x,lot.z))
	else:
		valid=false
		reason="Nenhum terreno livre"

func zoom_map():
	if size<60: full_view()
	else: size=26
	select(cell)

func team_button():
	return Rect2(54,266,214,64)

func draw(h):
	if game.jobs.opened:
		game.jobs.draw(h)
		return
	layout()
	if title=="":
		h.panel(team_button(),h.GOLD)
		h.label_at(team_button().get_center()+Vector2(0,7),h.hint("Equipe","RB","T"),21,h.INK,true)
	var s=h.s
	var scale_px=s.y/size
	var mid=unproject_position(Vector3(cell.x+.5,0,cell.y+.5))
	var color=h.MINT if valid else Color("ff776a")
	var rect=Rect2(mid-Vector2.ONE*2.5*scale_px,Vector2.ONE*5*scale_px)
	h.draw_rect(rect,Color(color,.34))
	h.draw_rect(rect,h.INK,false,7)
	h.draw_rect(rect,color,false,3)
	h.draw_circle(mid,8,h.INK)
	h.draw_circle(mid,5,color)
	for id in town.data.lots:
		var p=unproject_position(Vector3(town.data.lots[id])+Vector3(.5,0,.5))
		var life=town.data.life[id]
		h.panel(Rect2(p-Vector2(35,12),Vector2(70,24)),h.INK,6)
		h.label_at(p+Vector2(0,5),("Cz" if id.begins_with("Cozinha") else id.left(1))+" "+str(life),14,h.MINT if life==town.max_life(id) else h.GOLD,true)
	if title=="":
		for person in game.people:
			if !town.data.jobs.get(person.who,0) or game.residents.safe(person): continue
			var spot=unproject_position(person.position)
			h.draw_circle(spot,7,h.INK)
			h.draw_circle(spot,5,h.MINT)
			h.panel(Rect2(spot+Vector2(-35,9),Vector2(70,23)),h.INK,6)
			h.label_at(spot+Vector2(0,26),person.who,15,h.MINT,true)
	var player_pos=unproject_position(game.player.position)
	h.draw_circle(player_pos,10,h.INK)
	h.draw_circle(player_pos,7,h.GOLD)
	h.label_at(player_pos-Vector2(0,16),"Você",16,Color.WHITE,true)
	h.panel(Rect2(40,18,s.x-80,76),h.INK)
	var price=town.CATALOG.get(title,[1,1])
	var header=title+"   •   %d troncos + %d pedras"%[price[0],price[1]] if title else "Gestão da vila"
	h.label_at(Vector2(65,65),header,23,h.GOLD)
	h.label_at(Vector2(s.x*.5,65),"Vagas nas casas   %d / %d"%[town.capacity(),game.people.size()],20,h.MINT,true)
	h.label_at(Vector2(s.x-388,65),"Mochila   %d troncos   %d pedras"%[game.bag[3],game.bag[2]],19)
	var text=["Cancelar","Construir" if !repair_id and title!="" else "Reparar","Ampliar" if size>60 else "Mapa todo","Sugerir" if title else "Danos"]
	if upgrade_id!="": text[1]="Reforçar"
	for i in controls.size():
		var r=controls[i]
		h.panel(r,h.MINT if i==1 and valid else h.INK)
		h.label_at(r.get_center()+Vector2(0,8),h.hint(text[i],["B","A","X","Y"][i],["Esc","Enter","Z","G"][i]),21,h.INK if i==1 and valid else Color.WHITE,true)
	h.panel(Rect2(284,s.y-90,s.x-624,66),h.INK)
	h.label_at(Vector2(s.x*.5-28,s.y-61),reason,21,color,true)
	var help="Toque no terreno para selecionar" if h.touch_mode else "Use o direcional para selecionar"
	if repair_id: help="Reparo completo • 1 tronco + 1 pedra"
	if upgrade_id!="": help="Tábuas   %d / 3"%town.data.boards
	if repair_id and !valid: help="Faltam materiais • 1 tronco + 1 pedra"
	h.label_at(Vector2(s.x*.5-28,s.y-36),help,16,Color.WHITE,true)
