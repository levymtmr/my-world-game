extends Node2D

const INK = Color("102635ed")
const GOLD = Color("ffcc65")
const MINT = Color("75f1cc")
const NAMES = ["","Terra","Pedra","Tronco","Folhas","Âmbar","Fruto"]
var chat = preload("res://conversa.gd").new()
var game
var motion = Vector2.ZERO
var mining = false
var fingers = {}
var selected = 0
var status = ""
var updater = preload("res://update.gd").new()
var s: Vector2
var joy: Vector2
var buttons = {}
var menu_rects = []
var slots = []

func _ready():
	add_child(chat)
	add_child(updater)
	updater.report.connect(func(t): status = t)
	get_viewport().size_changed.connect(layout)
	layout()

func layout():
	s = get_viewport_rect().size
	joy = Vector2(174,s.y-160)
	buttons = {"Clarão":Vector2(s.x-260,s.y-386),"Minerar":Vector2(s.x-138,s.y-147),"Pular":Vector2(s.x-118,s.y-298),"Colocar":Vector2(s.x-280,s.y-108),"Comer":Vector2(s.x-270,s.y-247)}
	menu_rects.clear()
	for i in 3: menu_rects.append(Rect2(96,s.y*.5-50+i*86,384,72))
	slots.clear()
	for i in 5: slots.append(Rect2(s.x*.5-205+i*84,s.y-102,76,76))

func reset():
	fingers.clear()
	motion = Vector2.ZERO
	mining = false
	selected = 0

func menu_input(e):
	if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed:
		for i in 3:
			if menu_rects[i].has_point(e.position): activate(i)
	if e is InputEventJoypadButton or e is InputEventKey:
		if e.is_action_pressed("ui_down"): selected = (selected+1)%3
		if e.is_action_pressed("ui_up"): selected = (selected+2)%3
		if e.is_action_pressed("ui_accept"): activate(selected)

func activate(i):
	match i:
		0: game.menu(false)
		1: updater.check()
		2: get_tree().quit()

func touch(e):
	if e is InputEventScreenDrag:
		match fingers.get(e.index):
			"move": motion = ((e.position-joy)/74).limit_length()
			"look": game.look(e.relative*.004)
		return
	if !e.pressed:
		if fingers.get(e.index)=="move": motion = Vector2.ZERO
		fingers.erase(e.index)
		mining = fingers.values().has("mine")
		return
	if e.position.x>s.x-150 and e.position.y<120:
		game.menu(true)
		return
	for i in 5:
		if slots[i].has_point(e.position):
			game.slot = game.bar[i]
			return
	for key in buttons:
		if key=="Clarão" and !game.cycle.dark: continue
		if e.position.distance_to(buttons[key])<65:
			match key:
				"Minerar":
					fingers[e.index] = "mine"
					mining = true
				"Pular": game.jump = true
				"Colocar": game.place = true
				"Comer": game.eat()
				"Clarão": game.cycle.pending=true
			return
	if e.position.x<s.x*.36 and e.position.y>s.y*.45:
		fingers[e.index] = "move"
		motion = ((e.position-joy)/74).limit_length()
	else: fingers[e.index] = "look"

func _process(_dt):
	queue_redraw()

func label_at(p,t,size=22,c=Color.WHITE,center=false):
	var f = ThemeDB.fallback_font
	if center: p.x -= f.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5
	draw_string_outline(f,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color("10263599"))
	draw_string(f,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func panel(r,c,radius=14):
	var style = StyleBoxFlat.new()
	style.bg_color = c
	style.set_corner_radius_all(radius)
	draw_style_box(style,r)

func _draw():
	if !game.playing:
		draw_rect(Rect2(Vector2.ZERO,s),Color("05193055"))
		panel(Rect2(56,s.y*.5-276,464,556),INK,28)
		var y = s.y*.5
		label_at(Vector2(96,y-209),"VALE  DE",26,MINT)
		label_at(Vector2(91,y-130),"ÂMBAR",78,GOLD)
		label_at(Vector2(96,y-88),"Funde seu povoado com Lia",20)
		for i in 3:
			var r = menu_rects[i]
			panel(r,GOLD if selected==i else Color("284655"))
			label_at(r.get_center()+Vector2(0,9),["Continuar" if game.started else "Jogar","Atualizar","Sair"][i],25,INK if selected==i else Color.WHITE,true)
		label_at(Vector2(96,y+243),"v"+ProjectSettings.get_setting("application/config/version"),17,MINT)
		if status:
			panel(Rect2(546,y-44,s.x-596,88),INK)
			label_at(Vector2((s.x+496)*.5,y+7),status,19,MINT,true)
		else:
			var x = s.x-516
			panel(Rect2(x,s.y-205,448,157),INK)
			label_at(Vector2(x+26,s.y-166),"CONTROLES",17,MINT)
			label_at(Vector2(x+26,s.y-132),"Analógicos para andar e olhar",19)
			label_at(Vector2(x+26,s.y-102),"RT minerar    LT colocar    A pular    X comer",17)
			label_at(Vector2(x+26,s.y-72),"LB / RB trocar bloco    Start pausar",17)
		return
	if chat.visible: return
	if game.pack.active:
		game.pack.draw(self)
		return
	panel(game.pack.OPEN,INK)
	label_at(game.pack.OPEN.get_center()+Vector2(0,7),"Mochila  •  I / View",20,MINT,true)
	if game.bonds.remaining>0:
		panel(Rect2(s.x*.5-440,150,880,50),INK)
		label_at(Vector2(s.x*.5,183),game.bonds.caption,19,MINT,true)
	if game.speaker!=null:
		panel(chat.prompt,INK)
		label_at(chat.prompt.get_center()+Vector2(0,8),"Falar com "+game.speaker.who+"   •   Y / F",22,MINT,true)
	panel(Rect2(62,34,298,90),INK)
	for i in 2:
		var y = 57+i*40
		label_at(Vector2(80,y+6),["Vida","Fome"][i],18)
		panel(Rect2(150,y-7,188,14),Color("385262"),6)
		var value = game.food if i else game.hp
		if value>0: panel(Rect2(150,y-7,1.88*value,14),GOLD if i else Color("ff7869"),6)
	panel(Rect2(s.x*.5-98,34,196,48),INK)
	var realm = game.guide.state
	label_at(Vector2(s.x*.5,66),"Despensa   %d"%realm.stock if realm.village!="" else "Fale com Lia",21,GOLD,true)
	panel(Rect2(s.x-404,34,248,48),INK)
	label_at(Vector2(s.x-280,66),game.cycle.clock_text,19,MINT,true)
	if game.cycle.dark and game.cycle.protected_here():
		label_at(Vector2(s.x-280,111),"Luz de Lia",18,GOLD,true)
	panel(Rect2(s.x-132,32,72,72),INK)
	for x in [s.x-108,s.x-91]: draw_rect(Rect2(x,53,8,30),Color.WHITE)
	var mid = s*.5
	for axis in [Vector2.RIGHT,Vector2.UP]:
		draw_line(mid-axis*10,mid+axis*10,INK,5)
		draw_line(mid-axis*10,mid+axis*10,Color.WHITE,2)
	if game.progress>0: draw_arc(mid,24,-PI/2,TAU*game.progress-PI/2,48,GOLD,5)
	if realm.village!="" and !game.village.data.family and game.timer<=0:
		var ready = game.bag[3]>=4 and game.bag[2]>=2 and game.bag[6]+realm.stock>=3
		var note = "Família • Troncos %d/4   Pedra %d/2   Frutos %d/3"%[mini(4,game.bag[3]),mini(2,game.bag[2]),mini(3,game.bag[6]+realm.stock)]
		panel(Rect2(mid.x-238,88,476,40),INK)
		label_at(Vector2(mid.x,115),"Fale com Lia • receber família" if ready else note,19,MINT,true)
	if game.timer>0: label_at(Vector2(mid.x,131),game.message,24,GOLD,true)
	for i in 5:
		var r = slots[i]
		panel(r,GOLD if game.slot==game.bar[i] else INK)
		panel(r.grow(-5),INK,10)
		game.pack.icon(self,game.bar[i],r.position+Vector2(32,29),20)
		label_at(r.position+Vector2(49,63),str(game.bag[game.bar[i]]),19,Color.WHITE,true)
	label_at(Vector2(mid.x,s.y-118),NAMES[game.slot],19,Color.WHITE,true)
	if OS.has_feature("mobile") or !fingers.is_empty() or OS.has_feature("editor"):
		draw_circle(joy,101,Color("10263577"))
		draw_arc(joy,100,0,TAU,64,Color("ffffff88"),3)
		draw_circle(joy+motion*64,41,Color("e6fffccd"))
		for key in buttons:
			if key=="Clarão" and !game.cycle.dark: continue
			var pos = buttons[key]
			var radius = 63 if key=="Minerar" else 55
			draw_circle(pos,radius,Color("102635b0"))
			draw_arc(pos,radius,0,TAU,64,GOLD if key=="Minerar" else Color("ffffff99"),3)
			var caption=str(ceili(game.cycle.cooldown))+" s" if key=="Clarão" and game.cycle.cooldown>0 else key
			label_at(pos+Vector2(0,6),caption+(" %d"%game.bag[6] if key=="Comer" else ""),19,Color.WHITE,true)
