extends RefCounted

const Art=preload("res://icones.gd")
const OPEN = Rect2(342,22,82,76)
const CLOSE = Rect2(862,26,126,54)
const USE = Rect2(786,460,202,54)
const STORE = Rect2(412,530,141,54)
const TAKE = Rect2(562,530,141,54)
const PREV = Rect2(714,530,64,54)
const NEXT = Rect2(924,530,64,54)
const COUNT=20
const COLUMNS=5
const CONTENTS=10
const NOTES = ["","Base para caminhos e aterros.","Usada nas obras e nas trocas com Maria.","Material para a vila e as obras de Marck.","Blocos de folhagem para decorar.","Acende a lanterna na missão de Lia.","Recupera até 38 pontos de alimentação."]
var sheet=false
var cursor=0
var profile=preload("res://ficha.gd").new()
var active = false
var item = 1
var message = ""

var inspecting=false

var order=range(1,COUNT+1)
var portrait
var moving=0
var pointer=-1
var down_id=0
var drag_pos=Vector2.ZERO

func restore_layout(saved):
	if !(saved is Array) or saved.size()!=COUNT: return
	for id in range(1,COUNT+1):
		if !saved.has(id): return
	order=saved.duplicate()

func cell(i):
	return Rect2(412+(i%COLUMNS)*117,100+floori(i/float(COLUMNS))*81,108,73)

func card(id):
	return cell(order.find(id))

func gear_slot(i):
	return card(7+i)

func inspect(id):
	inspecting=id<=CONTENTS and (!inspecting or item!=id)
	item=id
	message=""

func swap_slots(g,source,dest):
	if source<=0 or source>CONTENTS or dest<=0 or source==dest: return
	var a=order.find(source)
	var b=order.find(dest)
	order[a]=dest
	order[b]=source
	item=source
	inspecting=false
	g.save()

func cancel_move():
	moving=0
	down_id=0
	pointer=-1

func drag(g,e):
	var touch=e is InputEventScreenDrag or e is InputEventScreenTouch
	if pointer!=(e.index if touch else 0): return
	drag_pos=e.position-origin(g.hud)
	if e is InputEventScreenDrag or e is InputEventMouseMotion:
		if !card(down_id).has_point(drag_pos):
			moving=down_id
			inspecting=false
	elif !e.pressed:
		if moving:
			for id in order:
				if card(id).has_point(drag_pos):
					swap_slots(g,moving,id)
					break
		cancel_move()

func origin(h):
	return (h.s-Vector2(1020,608))*.5

func toggle(g):
	active = !active
	cancel_move()
	if active and !portrait:
		portrait=preload("res://retrato.gd").new()
		g.add_child(portrait)
	sheet=false
	g.combat.hand.hide()
	workshop=false
	g.clear_actions()
	g.cycle.pending=false
	g.outline.hide()
	g.pick.visible=!active and g.combat.stats.gear==0
	inspecting=false
	item=7+g.combat.stats.gear if g.tool_focus else g.slot
	message=""
	if !OS.has_feature("mobile"):
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if active else Input.MOUSE_MODE_CAPTURED
	if !active: g.save()

func move_item(g,step):
	if item>=6: return
	var a=g.bar.find(item)
	var b=posmod(a+step,5)
	g.bar[a]=g.bar[b]
	g.bar[b]=item
	message="Barra rápida atualizada"

func transfer(g,amount):
	if item>6: return
	if amount>0 and g.bag[item]==0:
		message="Nenhuma unidade disponível"
		return
	if amount<0 and g.reserve[item]==0:
		message="Nenhuma unidade reservada"
		return
	g.bag[item]-=amount
	g.reserve[item]+=amount
	message="Uma unidade reservada" if amount>0 else "Uma unidade liberada"

func use(g):
	if item>6:
		if item==7 or g.combat.stats.loot:
			g.combat.equip(0 if g.combat.stats.gear==item-7 else item-7)
		return
	if !g.bag[item]:
		message="Libere ou colete este item primeiro"
	elif item==6:
		if g.food>=100:
			message="Você já está satisfeito"
			return
		g.eat()
		message="Alimentação em %d/100"%roundi(g.food)
	else:
		g.select_quick(g.bar.find(item))
		toggle(g)

func handle(g,e):
	if down_id and (e is InputEventScreenDrag or e is InputEventMouseMotion or ((e is InputEventScreenTouch or e is InputEventMouseButton) and !e.pressed)):
		drag(g,e)
		return
	if (e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventKey or e is InputEventJoypadButton) and e.pressed:
		if down_id: cancel_move()
	if sheet:
		cancel_move()
		profile.handle(g,e)
		return
	if e is InputEventKey and e.pressed and e.keycode==KEY_P:
		sheet=true
		workshop=false
		return
	if (e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed) and profile.TAB.has_point(e.position-origin(g.hud)):
		sheet=true
		workshop=false
		return
	if workshop:
		cancel_move()
		craft_input(g,e)
		return
	if e is InputEventKey and e.pressed and e.keycode==KEY_C or e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_START:
		workshop=true
		message=""
		return
	if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		var p=e.position-origin(g.hud)
		for id in order:
			if card(id).has_point(p):
				if moving:
					swap_slots(g,moving,id)
					cancel_move()
				else:
					inspect(id)
					if id<=CONTENTS:
						down_id=id
						pointer=e.index if e is InputEventScreenTouch else 0
				return
		if MAKE.has_point(p):
			workshop=true
			message=""
		elif CLOSE.has_point(p): toggle(g)
		elif !inspecting: return
		elif USE.has_point(p): use(g)
		elif item<=6 and STORE.has_point(p): transfer(g,1)
		elif item<=6 and TAKE.has_point(p): transfer(g,-1)
		elif item<6 and PREV.has_point(p): move_item(g,-1)
		elif item<6 and NEXT.has_point(p): move_item(g,1)
		else: inspecting=false
		return
	var key=-1
	var button=-1
	if e is InputEventKey and e.pressed: key=e.keycode
	elif e is InputEventJoypadButton and e.pressed: button=e.button_index
	else: return
	message=""
	if moving and (key==KEY_ESCAPE or button==JOY_BUTTON_B):
		item=moving
		cancel_move()
	elif inspecting and (key==KEY_ESCAPE or button==JOY_BUTTON_B): inspecting=false
	elif key in [KEY_ESCAPE,KEY_I,KEY_TAB] or button in [JOY_BUTTON_BACK,JOY_BUTTON_B]: toggle(g)
	elif key in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN] or button in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]:
		inspecting=false
		var delta=COLUMNS
		if key==KEY_LEFT or button==JOY_BUTTON_DPAD_LEFT: delta=-1
		elif key==KEY_RIGHT or button==JOY_BUTTON_DPAD_RIGHT: delta=1
		elif key==KEY_UP or button==JOY_BUTTON_DPAD_UP: delta=-COLUMNS
		item=order[posmod(order.find(item)+delta,COUNT)]
	elif moving:
		if key in [KEY_ENTER,KEY_KP_ENTER] or button==JOY_BUTTON_A:
			swap_slots(g,moving,item)
			cancel_move()
	elif key in [KEY_ENTER,KEY_KP_ENTER] or button==JOY_BUTTON_A:
		if inspecting: use(g)
		else: inspect(item)
	elif !inspecting:
		if item<=CONTENTS and (key==KEY_M or button==JOY_BUTTON_Y): moving=item
	elif key==KEY_R or button==JOY_BUTTON_X: transfer(g,1)
	elif key==KEY_L or button==JOY_BUTTON_Y: transfer(g,-1)
	elif key==KEY_Q or button==JOY_BUTTON_LEFT_SHOULDER: move_item(g,-1)
	elif key==KEY_E or button==JOY_BUTTON_RIGHT_SHOULDER: move_item(g,1)

func icon(h,id,p,k):
	var color = Color(h.game.world.COLORS[8 if id==6 else id])
	var u=Vector2(k,k*.48)
	var v=Vector2(-k,k*.48)
	var down=Vector2(0,k)
	var top=p-down
	h.draw_colored_polygon([top,top+u,top+u+v,top+v],color.lightened(.24))
	h.draw_colored_polygon([top+v,top+u+v,p+u+v,p+v],color)
	h.draw_colored_polygon([top+u,top+u+v,p+u+v,p+u],color.darkened(.3))
	match id:
		1: h.draw_line(top+v,top+u+v,Color("93cb65"),k*.24)
		2: h.draw_polyline([top+u*.52,p+v*.13,p+v*.45+down*.4],Color("415267"),k*.12)
		3:
			for radius in [.46,.22]: h.draw_arc(p-down*.5,k*radius,0,TAU,18,Color("75412c"),2)
			for t in [.2,.6]: h.draw_line(top+v+u*t,p+v+u*t,Color("75412c"),2)
		4:
			for offset in [v,u,-down*.6]: h.draw_circle(p+offset*.6,k*.51,Color("64c875"))
		5:
			h.draw_colored_polygon([top,p+u*.75,p+down,p+v*.75],Color("ffcb45"))
			h.draw_line(top,p+v*.75,Color.WHITE,k*.15)
		6:
			h.draw_circle(p,k,Color("ed4649"))
			h.draw_circle(p-down*.36+v*.36,k*.16,Color.WHITE)
			h.draw_line(top,top+Vector2(.64,-.32)*k,Color("82d469"),k*.32)

func action(h,r,t,c):
	h.panel(r,c,12)
	h.label_at(r.get_center()+Vector2(0,7),t,20,h.INK if c==h.MINT else Color.WHITE,true)

func draw(h):
	var g=h.game
	var slate=Color("284656")
	h.draw_rect(Rect2(Vector2.ZERO,h.s),Color("041425ac"))
	h.draw_set_transform(origin(h))
	h.panel(Rect2(0,0,1020,608),Color("0d2432fc"),25)
	action(h,profile.TAB,"Itens" if sheet else "Ficha",slate)
	if sheet:
		action(h,CLOSE,"Fechar",slate)
		action(h,MAKE,"Fabricar",slate)
		profile.draw(h)
		return
	h.label_at(Vector2(32,62),"Mochila",37)
	h.label_at(Vector2(228,60),"Jogo pausado",19,h.MINT)
	action(h,CLOSE,"Fechar",slate)
	action(h,MAKE,"Itens" if workshop else h.hint("Fabricar","Start","C"),slate)
	if workshop:
		draw_recipes(h)
		return
	var gear=g.combat.stats.gear
	h.panel(Rect2(30,100,357,484),Color("152f40"),23)
	h.draw_circle(Vector2(208,308),157,Color("1b4050"))
	h.draw_arc(Vector2(208,308),157,0,TAU,96,Color("396071"),2,true)
	h.panel(Rect2(86,543,196,17),Color("0a2332"),9)
	portrait.show_item(gear)
	h.draw_texture_rect(portrait.get_texture(),Rect2(30,102,357,476),false)
	for i in COUNT:
		var id=order[i]
		var r=cell(i)
		var focused=item==id and (inspecting or !h.touch_mode)
		var border=h.GOLD if focused or id==moving else (h.MINT if id==7+gear else slate)
		h.panel(r,border if id<=CONTENTS or focused else Color("1c3646"),13)
		h.panel(r.grow(-3),Color("244655") if focused else h.INK,11)
		if id>CONTENTS: continue
		draw_icon(h,id,r.get_center())
		if (id<=6 and g.bag[id]+g.reserve[id]==0) or id==moving:
			h.panel(r.grow(-3),Color("0c223288"),11)
		if id>7 and !g.combat.stats.loot:
			h.panel(r.grow(-3),Color("0c2232bc"),11)
			var lock_pos=r.end-Vector2(18,18)
			h.draw_arc(lock_pos-Vector2(0,4),5,PI,TAU,12,h.GOLD,3,true)
			h.panel(Rect2(lock_pos-Vector2(8,4),Vector2(16,12)),h.GOLD,4)
	if inspecting:
		draw_details(h,slate)
	else:
		var tip="Toque para ver detalhes" if h.touch_mode else h.hint("Ver detalhes","A","Enter")
		var sub="Arraste um ícone para mudar de lugar" if h.touch_mode else h.hint("Mover item","Y","M")
		if moving:
			tip="Escolha o destino"
			sub="Solte o ícone na grade" if down_id else h.hint("Confirmar","A","Enter")
		h.label_at(Vector2(700,485),tip,21,h.MINT,true)
		h.label_at(Vector2(700,524),sub,18,Color("b2c9d5"),true)
	if moving and down_id: draw_icon(h,moving,drag_pos)
	h.draw_set_transform(Vector2.ZERO)
	if !h.touch_mode and inspecting:
		var hint=h.hint("Usar","A","Enter")+"      "+h.hint("Voltar","B","Esc")
		if item<=6: hint+="      "+h.hint("Reservar","X","R")+"      "+h.hint("Liberar","Y","L")
		if item<6: hint+="      "+h.hint("Barra","LB / RB","Q / E")
		h.label_at(Vector2(h.s.x*.5,origin(h).y+641),hint,18,Color.WHITE,true)

func draw_icon(h,id,p):
	if id<=6: icon(h,id,p,23)
	else: Art.gear(h,id-7,p,25)

func draw_details(h,slate):
	var g=h.game
	if item<=6:
		h.label_at(Vector2(412,452),h.NAMES[item],25,h.GOLD)
		h.label_at(Vector2(412,481),NOTES[item],16)
		h.label_at(Vector2(412,511),"Livres   %d     Reservados   %d"%[g.bag[item],g.reserve[item]],18,h.MINT)
		action(h,USE,"Comer fruto" if item==6 else "Equipar bloco",h.MINT if g.bag[item] else slate)
		action(h,STORE,"Reservar 1",slate)
		action(h,TAKE,"Liberar 1",slate)
		if item<6:
			action(h,PREV,"‹",slate)
			action(h,NEXT,"›",slate)
			h.label_at(Vector2(851,563),"Barra   %d / 5"%(g.bar.find(item)+1),18,Color.WHITE,true)
		else:
			h.label_at(Vector2(848,563),"Alimentação   %d / 100"%roundi(g.food),17,h.MINT,true)
		if message: h.label_at(Vector2(980-ThemeDB.fallback_font.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x,449),message,16,h.GOLD)
	else:
		var i=item-7
		var locked=i>0 and !g.combat.stats.loot
		h.label_at(Vector2(412,462),g.combat.NAMES[i],26,h.GOLD)
		h.label_at(Vector2(412,505),profile.DESC[i],20)
		h.label_at(Vector2(412,543),"Dano   %d"%g.combat.power(i) if i else "Ferramenta padrão",19,h.MINT)
		var label="Equipar" if g.combat.stats.gear!=i else ("Desequipar" if i else "Em uso")
		action(h,USE,"No baú inicial" if locked else label,slate if locked else h.MINT)

const MAKE=Rect2(588,26,254,54)
var workshop=false
var recipe=0

func recipe_rect(i):
	return Rect2(34,156+i*103,952,90)

func make(g):
	message=g.shelter.craft(recipe)
	if message=="":
		toggle(g)
		g.tell(g.shelter.ITEMS[recipe]+" instalada")

func craft_input(g,e):
	if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed and e.button_index==1:
		var p=e.position-origin(g.hud)
		if CLOSE.has_point(p): toggle(g)
		elif MAKE.has_point(p): workshop=false
		elif Rect2(588,510,398,64).has_point(p): make(g)
		else:
			for i in 3:
				if recipe_rect(i).has_point(p):
					recipe=i
					message=""
		return
	if e is InputEventKey and e.pressed or e is InputEventJoypadButton and e.pressed:
		var key=e.keycode if e is InputEventKey else -1
		var btn=e.button_index if e is InputEventJoypadButton else -1
		message=""
		if key in [KEY_ESCAPE,KEY_C] or btn in [JOY_BUTTON_B,JOY_BUTTON_START]: workshop=false
		elif key in [KEY_TAB,KEY_I] or btn==JOY_BUTTON_BACK: toggle(g)
		elif key==KEY_UP or btn==JOY_BUTTON_DPAD_UP: recipe=posmod(recipe-1,3)
		elif key==KEY_DOWN or btn==JOY_BUTTON_DPAD_DOWN: recipe=(recipe+1)%3
		elif key==KEY_ENTER or btn==JOY_BUTTON_A: make(g)

func draw_recipes(h):
	var g=h.game
	h.label_at(Vector2(36,126),"Mire no chão antes de abrir a mochila. A instalação é permanente.",21,h.GOLD)
	for i in 3:
		var r=recipe_rect(i)
		h.panel(r,h.GOLD if recipe==i else Color("284656"))
		h.panel(r.grow(-3),Color("1d3949"))
		var p=r.position
		h.label_at(p+Vector2(24,54),g.shelter.ITEMS[i],25,h.MINT)
		h.label_at(p+Vector2(162,53),g.shelter.DESCRIPTIONS[i],19)
		h.label_at(p+Vector2(666,53),["2 troncos","2 troncos + 2 folhas","1 tronco"][i],19,h.GOLD)
	h.label_at(Vector2(38,492),"Na mochila    %d troncos    •    %d folhas"%[g.bag[3],g.bag[4]],19)
	h.label_at(Vector2(38,548),message,20,h.GOLD)
	action(h,Rect2(588,510,398,64),"Fabricar e instalar",h.MINT)
	h.draw_set_transform(Vector2.ZERO)
