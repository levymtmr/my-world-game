extends RefCounted

const PAGE=Rect2(514,21,319,58)
const CHAT = Rect2(32,512,222,62)
const BUY = Rect2(594,512,374,62)
const CLOSE = Rect2(856,21,112,58)
const TAB = Rect2(656,0,120,53)
const SLATE = Color("28485b")
var active=false
var selected=0
var confirming=false
var note=""
var offers=[]

func open(c):
	active=true
	selected=0
	note=""
	confirming=false
	c.hud.game.village.offer=""
	offers=c.hud.game.village.CATALOG.keys() if c.npc.who=="Marck" else ["Frutos"]
	c.entry.release_focus()
	c.entry.hide()
	c.reply.hide()
	if OS.has_feature("mobile"): DisplayServer.virtual_keyboard_hide()
	c.queue_redraw()

func chat(c):
	active=false
	c.hud.game.village.offer=""
	c.entry.show()
	c.reply.show()
	c.refresh()
	c.queue_redraw()
	if !OS.has_feature("mobile"): c.focus_chat()

func cancel(c):
	if confirming:
		confirming=false
		c.hud.game.village.offer=""
		note="Compra cancelada. Nenhum material foi gasto."
	else: c.close()

func flip():
	selected=(selected+4)%8
	note=""

func card(i):
	return Rect2(32+(i%2)*474,118+floori((i%4)/2.0)*156,462,144)

func action(g):
	var title=offers[selected]
	if confirming: return "Confirmar compra"
	if title=="Frutos":
		if !g.village.count_active("Mercado"): return "Mercado necessário"
		return "Trocar 1 pedra" if g.bag[2]>0 else "Falta pedra"
	return "Posicionar "+title

func buy(c):
	var g=c.hud.game
	var title=offers[selected]
	if title!="Frutos":
		g.plan.open(title)
		return
	if confirming:
		confirming=false
		note=c.npc.respond("sim")
		g.save()
	else:
		note=c.npc.respond("trocar")
		confirming=g.village.offer!=""

func collect(c):
	note=c.npc.respond("retirar")
	c.hud.game.save()

func handle(c,e):
	if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed and e.button_index==1:
		var p=e.position-c.position
		if CLOSE.has_point(p): c.close()
		elif offers.size()>4 and PAGE.has_point(p): flip()
		elif CHAT.has_point(p):
			if confirming: cancel(c)
			else: chat(c)
		elif BUY.has_point(p): buy(c)
		elif offers.size()>1 and Rect2(270,512,300,62).has_point(p): collect(c)
		elif !confirming:
			for i in range(selected/4*4,mini(offers.size(),selected/4*4+4)):
				if card(i).has_point(p):
					selected=i
					note=""
		return
	var key=-1
	var btn=-1
	if e is InputEventKey and e.pressed and !e.echo: key=e.keycode
	elif e is InputEventJoypadButton and e.pressed: btn=e.button_index
	else: return
	if key==KEY_ESCAPE or btn in [JOY_BUTTON_B,JOY_BUTTON_START]: cancel(c)
	elif key==KEY_ENTER or btn==JOY_BUTTON_A: buy(c)
	elif !confirming:
		if offers.size()>4 and (key==KEY_TAB or btn in [JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_LEFT_SHOULDER]): flip()
		elif offers.size()>1 and (key==KEY_R or btn==JOY_BUTTON_Y): collect(c)
		elif key==KEY_C or btn==JOY_BUTTON_X: chat(c)
		elif offers.size()>1:
			if key in [KEY_LEFT,KEY_RIGHT] or btn in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]: selected=posmod(selected+(-1 if key==KEY_LEFT or btn==JOY_BUTTON_DPAD_LEFT else 1),offers.size())
			if key in [KEY_UP,KEY_DOWN] or btn in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]: selected=posmod(selected+(-2 if key==KEY_UP or btn==JOY_BUTTON_DPAD_UP else 2),offers.size())
			note=""

func building(c,title,p):
	var color=Color(c.hud.game.village.CATALOG[title][3])
	c.draw_rect(Rect2(p+Vector2(-32,-8),Vector2(64,41)),Color("e5ad71"))
	c.draw_rect(Rect2(p+Vector2(-10,8),Vector2(20,25)),Color("74412e"))
	for side in [-1,1]:
		c.draw_rect(Rect2(p+Vector2(side*21-5,3),Vector2(10,13)),Color("39556c"))
	if title=="Cozinha": c.draw_rect(Rect2(p+Vector2(15,-44),Vector2(12,32)),Color("8f6754"))
	if title=="Quartel":
		c.draw_rect(Rect2(p+Vector2(-37,-22),Vector2(74,17)),color)
		for i in 4: c.draw_rect(Rect2(p+Vector2(-37+i*21,-33),Vector2(12,12)),color)
	elif title=="Mercado":
		for i in 6: c.draw_rect(Rect2(p+Vector2(-39+i*13,-26),Vector2(13,25)),color if i%2 else Color("fff3dc"))
	else:
		for i in 5: c.draw_rect(Rect2(p+Vector2(-39+7*i,-13-7*i),Vector2(78-14*i,8)),color)
		if title=="Serraria":
			for i in 3: c.draw_circle(p+Vector2(-32+i*15,28),8,Color("a05730"))

func draw(c):
	var h=c.hud
	var g=h.game
	c.draw_rect(Rect2(-c.position,h.s),Color("05142599"))
	c.hud_panel(Rect2(0,0,1000,602),Color("0b2131fa"))
	c.text_at(Vector2(32,55),"Oficina de Marck" if offers.size()>1 else "Mercado de Maria",33,h.MINT,false)
	c.text_at(Vector2(32,94),"Na mochila     %d troncos     •     %d pedras     •     %d frutos"%[g.bag[3],g.bag[2],g.bag[6]],19,Color.WHITE,false)
	button(c,CLOSE,"Fechar",SLATE)
	if offers.size()>4: button(c,PAGE,h.hint("Obras  %d / 2   ·   Trocar"%(1+selected/4),"RB","Tab"),SLATE)
	for i in range(selected/4*4,mini(offers.size(),selected/4*4+4)):
		var title=offers[i]
		var r=card(i)
		c.hud_panel(r,h.GOLD if selected==i else SLATE)
		c.hud_panel(r.grow(-3),Color("244454") if selected==i else Color("142f41"))
		var p=r.position
		var desc="Receba 2 frutos para sua mochila"
		var cost="1 pedra"
		if title!="Frutos":
			var spec=g.village.CATALOG[title]
			building(c,title,p+Vector2(59,72))
			if title=="Enfermaria":
				for size in [Vector2(6,22),Vector2(22,6)]: c.draw_rect(Rect2(p+Vector2(59,68)-size*.5,size),h.MINT)
			if title=="Oficina": c.draw_circle(p+Vector2(59,70),10,h.GOLD)
			desc=spec[2]
			cost="%d troncos   +   %d pedras"%[spec[0],spec[1]]
			if g.village.data.lots.has(title): cost+="   •   %d ativas"%g.village.count_active(title)
		else:
			c.draw_circle(p+Vector2(60,78),28,Color("f56551"))
			c.draw_rect(Rect2(p+Vector2(59,38),Vector2(22,13)),h.MINT)
		c.text_at(p+Vector2(113,41),"Cabana de caça" if title=="Cabana" else title,25,Color.WHITE,false)
		c.text_at(p+Vector2(113,76),desc,17,Color("d9ebf3"),false)
		c.text_at(p+Vector2(113,115),cost,20,h.GOLD,false)
	if offers.size()==1:
		c.text_at(Vector2(40,325),"Cada troca usa uma pedra disponível. Os itens reservados ficam protegidos.",20,Color.WHITE,false)
		if !g.village.count_active("Mercado"): c.text_at(Vector2(40,371),"Peça a Marck para construir o mercado primeiro.",20,h.GOLD,false)
	var text=note if note!="" else "Escolha uma oferta. Os materiais só serão descontados após a confirmação."
	c.text_at(Vector2(32,474),text,18,h.GOLD if confirming else h.MINT,false)
	button(c,CHAT,"Cancelar" if confirming else "Conversar",SLATE)
	if offers.size()>1: button(c,Rect2(270,512,300,62),h.hint("Retirar madeira (%d)"%g.village.data.logs,"Y","R"),SLATE)
	button(c,BUY,action(g),h.GOLD if confirming else h.MINT)
	if !h.touch_mode: c.text_at(Vector2(500,635),"Direcional   escolher     A   selecionar     X   conversar     B   voltar" if h.pad_mode else "Setas   escolher     Enter   selecionar     C   conversar     Esc   voltar",17,Color.WHITE,true)

func button(c,r,t,col):
	c.hud_panel(r,col)
	c.text_at(r.get_center()+Vector2(0,7),t,20,Color.WHITE if col==SLATE else c.hud.INK,true)
