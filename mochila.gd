extends RefCounted

const Art=preload("res://icones.gd")
const OPEN = Rect2(342,22,82,76)
const CLOSE = Rect2(862,26,126,54)
const USE = Rect2(648,297,340,62)
const STORE = Rect2(648,372,164,58)
const TAKE = Rect2(824,372,164,58)
const PREV = Rect2(602,510,84,60)
const NEXT = Rect2(904,510,84,60)
const NOTES = ["","Base para caminhos e aterros.","Usada nas obras e nas trocas com Maria.","Material para a vila e as obras de Marck.","Blocos de folhagem para decorar.","Acende a lanterna na missão de Lia.","Recupera até 38 pontos de alimentação."]
var sheet=false
var cursor=0
var profile=preload("res://ficha.gd").new()
var active = false
var item = 1
var message = ""

func card(id):
	var i = id-1
	return Rect2(338+(i%3)*96,165+floori(i/3.0)*117,89,110)

func gear_slot(i):
	return Rect2(32+i*72,358,65,71)

func origin(h):
	return (h.s-Vector2(1020,608))*.5

func toggle(g):
	active = !active
	sheet=false
	g.combat.hand.hide()
	workshop=false
	g.clear_actions()
	g.cycle.pending=false
	g.outline.hide()
	g.pick.visible=!active and g.combat.stats.gear==0
	item=g.slot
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
	if sheet:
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
		craft_input(g,e)
		return
	if e is InputEventKey and e.pressed and e.keycode==KEY_C or e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_START:
		workshop=true
		message=""
		return
	if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		var p=e.position-origin(g.hud)
		for id in range(1,7):
			if card(id).has_point(p):
				item=id
				message=""
				return
		for i in 4:
			if gear_slot(i).has_point(p):
				item=7+i
				message=""
				return
		if MAKE.has_point(p):
			workshop=true
			message=""
		elif CLOSE.has_point(p): toggle(g)
		elif STORE.has_point(p): transfer(g,1)
		elif TAKE.has_point(p): transfer(g,-1)
		elif USE.has_point(p): use(g)
		elif PREV.has_point(p): move_item(g,-1)
		elif NEXT.has_point(p): move_item(g,1)
		return
	var key=-1
	var button=-1
	if e is InputEventKey and e.pressed: key=e.keycode
	elif e is InputEventJoypadButton and e.pressed: button=e.button_index
	else: return
	message=""
	if key in [KEY_ESCAPE,KEY_I,KEY_TAB] or button in [JOY_BUTTON_BACK,JOY_BUTTON_B,JOY_BUTTON_START]: toggle(g)
	elif key==KEY_LEFT or button==JOY_BUTTON_DPAD_LEFT: item=posmod(item-2,10)+1
	elif key==KEY_RIGHT or button==JOY_BUTTON_DPAD_RIGHT: item=item%10+1
	elif key in [KEY_UP,KEY_DOWN] or button in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]:
		var up=key==KEY_UP or button==JOY_BUTTON_DPAD_UP
		var column=mini(2,(item-1)%6) if item>6 else (item-1)%3
		if item>6: item=column+(4 if up else 1)
		elif up and item>3: item-=3
		elif !up and item<=3: item+=3
		else: item=7+column
	elif key==KEY_ENTER or button==JOY_BUTTON_A: use(g)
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
	Art.hero(h,Vector2(168,205),gear)
	h.label_at(Vector2(170,339),g.combat.NAMES[gear],20,h.GOLD,true)
	for i in 4:
		var r=gear_slot(i)
		h.panel(r,h.GOLD if item==7+i else (h.MINT if i==gear else slate),9)
		h.panel(r.grow(-3),h.INK,7)
		Art.gear(h,i,r.get_center(),21)
		if i>0 and !g.combat.stats.loot:
			h.panel(r.grow(-3),Color("0c2232bb"),7)
			h.label_at(r.get_center()+Vector2(0,6),"Baú",16,Color.WHITE,true)
	h.label_at(Vector2(338,140),"MATERIAIS",20,h.MINT)
	for id in range(1,7):
		var r=card(id)
		h.panel(r,h.GOLD if item==id else slate,10)
		h.panel(r.grow(-3),Color("244655") if item==id else h.INK,8)
		icon(h,id,r.get_center()-Vector2(0,12),21)
		h.label_at(r.position+Vector2(45,96),h.NAMES[id],16,Color.WHITE,true)
		h.label_at(r.position+Vector2(9,23),str(g.bag[id]),16,h.MINT)
	if item<=6:
		h.label_at(Vector2(648,141),h.NAMES[item],29,h.GOLD)
		h.label_at(Vector2(648,181),NOTES[item],16)
		h.label_at(Vector2(648,224),"Livres   %d     Reservados   %d"%[g.bag[item],g.reserve[item]],19,h.MINT)
		h.label_at(Vector2(648,265),message,17,h.GOLD)
		action(h,USE,"Comer fruto" if item==6 else "Equipar bloco",h.MINT if g.bag[item] else slate)
		action(h,STORE,"Reservar 1",slate)
		action(h,TAKE,"Liberar 1",slate)
	else:
		var i=item-7
		var locked=i>0 and !g.combat.stats.loot
		h.label_at(Vector2(648,141),g.combat.NAMES[i],29,h.GOLD)
		h.label_at(Vector2(648,181),profile.DESC[i],20)
		h.label_at(Vector2(648,224),"Dano   %d"%g.combat.power(i) if i else "Ferramenta padrão",19,h.MINT)
		var label="Equipar" if gear!=i else ("Desequipar" if i else "Em uso")
		action(h,USE,"No baú inicial" if locked else label,slate if locked else h.MINT)
	h.label_at(Vector2(32,480),"Barra rápida",21,h.MINT)
	for i in 5:
		var r=Rect2(32+i*106,498,94,82)
		h.panel(r,h.GOLD if g.bar[i]==item else slate)
		h.panel(r.grow(-3),h.INK)
		icon(h,g.bar[i],r.get_center(),22)
		h.label_at(r.position+Vector2(8,22),str(i+1),15)
	if item<6:
		action(h,PREV,"‹",slate)
		action(h,NEXT,"›",slate)
		h.label_at(Vector2(795,547),"Mover na barra",20,Color.WHITE,true)
	elif item==6:
		h.label_at(Vector2(602,545),"Alimentação   %d / 100"%roundi(g.food),21,h.MINT)
	h.draw_set_transform(Vector2.ZERO)
	var hint="Reservados ficam protegidos de trocas, obras e consumo."
	if h.pad_mode and !h.touch_mode: hint="Direcional  escolher     A  usar     X  reservar     Y  liberar     LB / RB  mover     B  fechar"
	elif !h.touch_mode: hint="Setas  escolher     Enter  usar     R  reservar     L  liberar     Q / E  mover     Esc  fechar"
	h.label_at(Vector2(h.s.x*.5,h.s.y*.5+338),hint,18,Color.WHITE,true)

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
