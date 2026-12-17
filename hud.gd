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
var pulses={}
var loot_time=0.0
var loot_item=0
var loot_count=0

func pulse(key):
	pulses[key]=.18

func pickup(id):
	loot_count=loot_count+1 if loot_time>0 and loot_item==id else 1
	loot_item=id
	loot_time=1.1

var menu_rects = []
var screen="home"
var rows=[]
var page=0
var choices=[]
var edit_id=0
var name_box=LineEdit.new()
var slots = []
var history=preload("res://historico.gd").history()
var issue=0
var changelog=RichTextLabel.new()

func show_notes(version,notes):
	if history[0][0]!=version:
		history.push_front([version,notes.get_slice("\n",0).trim_prefix("## "),notes.substr(notes.find("\n")+1).strip_edges()])
	issue=0
	read_notes()

func read_notes():
	changelog.text=history[issue][2]
	changelog.scroll_to_line(0)

func flip(delta):
	issue=posmod(issue+delta,history.size())
	read_notes()


func _ready():
	add_child(changelog)
	changelog.add_theme_font_size_override("normal_font_size",20)
	changelog.add_theme_constant_override("line_separation",3)
	changelog.mouse_filter=Control.MOUSE_FILTER_IGNORE
	changelog.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	updater.release.connect(show_notes)
	read_notes()
	add_child(name_box)
	name_box.max_length=24
	name_box.focus_mode=Control.FOCUS_CLICK
	name_box.add_theme_font_size_override("font_size",24)
	name_box.text_submitted.connect(func(_t): submit())
	name_box.hide()
	add_child(chat)
	add_child(updater)
	updater.report.connect(func(t): status = t)
	get_viewport().size_changed.connect(layout)
	layout()

func layout():
	s = get_viewport_rect().size
	joy = Vector2(174,s.y-160)
	buttons = {"Clarão":Vector2(s.x-260,s.y-386),"Minerar":Vector2(s.x-138,s.y-147),"Pular":Vector2(s.x-118,s.y-298),"Colocar":Vector2(s.x-280,s.y-108),"Comer":Vector2(s.x-270,s.y-247)}
	layout_menu()
	slots.clear()
	for i in 5: slots.append(Rect2(s.x*.5-205+i*84,s.y-102,76,76))

func reset():
	fingers.clear()
	motion = Vector2.ZERO
	mining = false
	selected = 0

func home():
	screen="home"
	selected=0
	page=0
	name_box.hide()
	name_box.release_focus()
	if OS.has_feature("mobile"): DisplayServer.virtual_keyboard_hide()
	layout_menu()

func layout_menu():
	menu_rects.clear()
	var y=s.y*.5
	if screen=="home":
		choices=["Nova campanha","Minhas campanhas","Atualizar","Sair"]
		if game.started: choices.push_front("Continuar")
		for i in choices.size(): menu_rects.append(Rect2(96,y-86+i*69,400,58))
		changelog.position=Vector2(596,y-181)
		changelog.size=Vector2(s.x-688,329)
		for i in 2: menu_rects.append(Rect2(594+i*178,y+219,166,58))
	elif screen=="list":
		for i in mini(4,rows.size()-page*4):
			menu_rects.append(Rect2(s.x*.5-372,y-196+i*99,572,88))
			menu_rects.append(Rect2(s.x*.5+214,y-196+i*99,158,88))
		for i in 3: menu_rects.append(Rect2(s.x*.5-372+i*254,y+219,236,58))
	else:
		var offset=form_origin()
		name_box.position=offset+Vector2(30,86)
		name_box.size=Vector2(620,62)
		for i in 2: menu_rects.append(Rect2(offset+Vector2(30+i*316,205),Vector2(304,62)))

func form_origin():
	var keyboard=DisplayServer.virtual_keyboard_get_height()/get_viewport().get_final_transform().get_scale().y if OS.has_feature("mobile") else 0
	return Vector2(s.x*.5-340,maxf(4,(s.y-keyboard-300)*.5))

func show_list():
	screen="list"
	rows=game.Campaigns.list_all()
	page=clampi(page,0,maxi(0,(rows.size()-1)/4))
	selected=0 if rows.size() else 1
	name_box.hide()
	name_box.release_focus()
	if OS.has_feature("mobile"): DisplayServer.virtual_keyboard_hide()
	layout_menu()

func form(id):
	screen="form"
	edit_id=id
	selected=0
	status=""
	name_box.text="Campanha %d"%game.Campaigns.free_id() if !id else game.Campaigns.read(id).get("title","Campanha %d"%id)
	name_box.show()
	layout_menu()

func back():
	status=""
	if screen=="form" and edit_id: show_list()
	elif screen!="home": home()
	elif game.started: game.menu(false)

func submit():
	var title=name_box.text.strip_edges()
	if title.is_empty():
		status="Digite um nome para a campanha."
		return
	if !edit_id:
		name_box.release_focus()
		if OS.has_feature("mobile"): DisplayServer.virtual_keyboard_hide()
		game.switch_campaign(game.Campaigns.free_id(),title)
		return
	var data=game.Campaigns.read(edit_id)
	if data==null:
		status="Não foi possível ler a campanha."
		return
	data.title=title
	if !data.has("saved_at"): data.saved_at=FileAccess.get_modified_time(game.Campaigns.path(edit_id))
	if !game.Campaigns.write(edit_id,data):
		status="Não foi possível salvar o nome."
		return
	if edit_id==game.campaign_id: game.campaign_title=title
	status=""
	show_list()

func video_button():
	return Rect2(275,s.y*.5-296,221,53)

func music_button():
	return Rect2(226,s.y*.5+255,270,48)

func menu_input(e):
	if screen=="home":
		if ((e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed and video_button().has_point(e.position)) or (e is InputEventKey and e.pressed and e.keycode==KEY_V) or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_Y):
			game.set_quality(game.quality+1)
			return
		if ((e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed and music_button().has_point(e.position)) or (e is InputEventKey and e.pressed and e.keycode==KEY_M) or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_X):
			game.toggle_music()
			return
		if e is InputEventScreenDrag and changelog.get_rect().has_point(e.position):
			changelog.get_v_scroll_bar().value-=e.relative.y
			return
		if e is InputEventMouseButton and e.pressed and e.button_index in [4,5]:
			changelog.get_v_scroll_bar().value+=65 if e.button_index==5 else -65
			return
		if e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
			flip(1 if e.button_index==JOY_BUTTON_RIGHT_SHOULDER else -1)
			return
	if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed and e.button_index==1:
		if screen=="form" and name_box.get_rect().has_point(e.position):
			name_box.grab_focus()
			name_box.edit()
			name_box.select_all()
			if OS.has_feature("mobile"):
				DisplayServer.virtual_keyboard_show(name_box.text,name_box.get_global_rect(),DisplayServer.KEYBOARD_TYPE_DEFAULT,24,0,name_box.text.length())
			return
		for i in menu_rects.size():
			if menu_rects[i].has_point(e.position):
				activate(i)
				return
	var btn=-1
	if e is InputEventJoypadButton and e.pressed: btn=e.button_index
	elif !(e is InputEventKey and e.pressed): return
	if btn==JOY_BUTTON_B or e.is_action_pressed("ui_cancel"):
		back()
		return
	if screen=="form" and name_box.has_focus() and e is InputEventKey: return
	if btn==JOY_BUTTON_START and screen=="home" and game.started:
		game.menu(false)
		return
	if btn==JOY_BUTTON_X and screen=="form":
		name_box.grab_focus()
		name_box.edit()
		name_box.select_all()
		return
	var count=menu_rects.size()
	var stride=2 if screen=="list" and count>3 else 1
	if btn==JOY_BUTTON_DPAD_DOWN or e.is_action_pressed("ui_down"): selected=posmod(selected+stride,count)
	if btn==JOY_BUTTON_DPAD_UP or e.is_action_pressed("ui_up"): selected=posmod(selected-stride,count)
	if btn==JOY_BUTTON_DPAD_LEFT or e.is_action_pressed("ui_left"): selected=posmod(selected-1,count)
	if btn==JOY_BUTTON_DPAD_RIGHT or e.is_action_pressed("ui_right"): selected=(selected+1)%count
	if btn==JOY_BUTTON_A or e.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		activate(selected)

func activate(i):
	if screen=="home" and i>=choices.size():
		flip(1 if i==choices.size()+1 else -1)
		return
	status=""
	if screen=="form":
		if i==0: submit()
		else: back()
	elif screen=="list":
		var footer=menu_rects.size()-3
		if i>=footer:
			match i-footer:
				0: page=maxi(0,page-1)
				1: home(); return
				2: page=mini(maxi(0,(rows.size()-1)/4),page+1)
			selected=0 if rows.size() else 1
			layout_menu()
			return
		var id=rows[page*4+i/2].id
		if i%2: form(id)
		elif id==game.campaign_id: game.menu(false)
		else: game.switch_campaign(id)
	else:
		match choices[i]:
			"Continuar": game.menu(false)
			"Nova campanha": form(0)
			"Minhas campanhas": show_list()
			"Atualizar": updater.check()
			"Sair": get_tree().quit()

func menu_button(i,title,enabled=true):
	var r=menu_rects[i]
	panel(r,GOLD if selected==i and enabled else Color("284655"))
	var color=INK if selected==i else Color.WHITE
	label_at(r.get_center()+Vector2(0,8),title,22,color if enabled else Color("8ca3ad"),true)

func fit_title(value,width):
	var t=value
	while t.length()>0 and ThemeDB.fallback_font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x>width-24:
		t=t.left(-1)
	return t+"…" if t!=value else t

func draw_menu():
	var y=s.y*.5
	var x=s.x*.5
	draw_rect(Rect2(Vector2.ZERO,s),Color("05193066"))
	if screen=="form":
		layout_menu()
		var origin=form_origin()
		panel(Rect2(origin,Vector2(680,300)),INK,24)
		label_at(origin+Vector2(30,55),"Renomear campanha" if edit_id else "Nova campanha",32,MINT)
		label_at(origin+Vector2(30,181),status if status else ("O progresso será mantido." if edit_id else "Um novo mundo será criado sem alterar as outras partidas."),18)
		menu_button(0,"Salvar nome" if edit_id else "Criar e jogar")
		menu_button(1,"Cancelar")
	elif screen=="list":
		panel(Rect2(x-406,y-310,812,620),INK,28)
		label_at(Vector2(x-372,y-249),"Minhas campanhas",34,MINT)
		label_at(Vector2(x+227,y-249),"Página %d / %d"%[page+1,maxi(1,ceili(rows.size()/4.0))],18)
		if !rows.size(): label_at(Vector2(x,y),"Crie sua primeira campanha no menu inicial.",22,Color.WHITE,true)
		for i in (menu_rects.size()-3)/2:
			var r=menu_rects[i*2]
			var row=rows[page*4+i]
			var active=selected==i*2
			panel(r,GOLD if active else Color("284655"))
			label_at(r.position+Vector2(20,36),fit_title(row.title,407),24,INK if active else Color.WHITE)
			label_at(r.position+Vector2(20,66),row.summary,18,INK if active else MINT)
			label_at(r.position+Vector2(493,51),"Continuar" if row.id==game.campaign_id else "Abrir",20,INK if active else GOLD,true)
			menu_button(i*2+1,"Renomear")
		var footer=menu_rects.size()-3
		menu_button(footer,"Anterior",page>0)
		menu_button(footer+1,"Voltar")
		menu_button(footer+2,"Próxima",(page+1)*4<rows.size())
		if status: label_at(Vector2(x,y-207),status,17,GOLD,true)
	else:
		panel(Rect2(56,y-310,480,620),INK,28)
		label_at(Vector2(96,y-251),"VALE  DE",26,MINT)
		label_at(Vector2(91,y-173),"ÂMBAR",78,GOLD)
		label_at(Vector2(96,y-119),fit_title(game.campaign_title,395) if game.started else "Funde seu povoado com Lia",22)
		for i in choices.size(): menu_button(i,choices[i])
		label_at(Vector2(96,y+286),"v"+ProjectSettings.get_setting("application/config/version"),17,MINT)
		panel(video_button(),Color("284655"))
		label_at(video_button().get_center()+Vector2(0,7),"3D  %d%%   •   Y / V"%roundi(game.SCALES[game.quality]*100),19,MINT,true)
		panel(music_button(),Color("284655"))
		label_at(music_button().get_center()+Vector2(0,7),("Música ligada" if game.music.playing else "Música desligada")+"  •  X / M",18,MINT,true)
		panel(Rect2(560,y-310,s.x-616,620),INK,28)
		label_at(Vector2(596,y-256),"NOVIDADES    •    v"+history[issue][0],21,MINT)
		label_at(Vector2(596,y-207),fit_title(history[issue][1],s.x-700),24,GOLD)
		label_at(Vector2(596,y+188),status if status else "LB / RB    •    Histórico de versões",18,MINT)
		menu_button(choices.size(),"Mais nova")
		menu_button(choices.size()+1,"Mais antiga")
		label_at(Vector2(s.x-164,y+256),"%d / %d"%[issue+1,history.size()],18)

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
			pulse(key)
			match key:
				"Minerar":
					if game.combat.stats.gear:
						game.combat.requested=true
						return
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

func _process(dt):
	loot_time=maxf(0,loot_time-dt)
	for key in pulses:
		pulses[key]=maxf(0,pulses[key]-dt)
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

func revive_button():
	return Rect2(s*.5+Vector2(-190,88),Vector2(380,70))

func _draw():
	changelog.visible=!game.playing and screen=="home"
	if !game.playing:
		draw_menu()
		return
	if game.sleeping.active:
		game.sleeping.draw(self)
		return
	if game.death_time>0:
		var t=smoothstep(0,1.4,game.death_time)
		draw_rect(Rect2(Vector2.ZERO,s),Color(.12,.025,.05,.22+.66*t))
		label_at(s*.5-Vector2(0,32+40*(1-t)),"Você morreu",64,Color(1,.6,.46,t),true)
		if game.death_time>=1.4:
			label_at(s*.5+Vector2(0,28),"Seus itens e sua experiência estão a salvo.",23,Color.WHITE,true)
			panel(revive_button(),GOLD)
			label_at(revive_button().get_center()+Vector2(0,8),"Voltar ao vale  •  A / Enter",24,INK,true)
		return
	if game.plan.active:
		game.plan.draw(self)
		return
	if chat.visible: return
	if game.pack.active:
		game.pack.draw(self)
		return
	var c=game.combat
	if c.hurt>0:
		draw_rect(Rect2(Vector2.ZERO,s),Color(1,.08,.04,c.hurt*.42))
		draw_rect(Rect2(Vector2.ZERO,s),Color(.95,.1,.08,c.hurt*1.6),false,28)
		label_at(s*.5+Vector2(0,62),"−%d"%c.lost,30,Color("ff8178"),true)
	if c.hit>0:
		for a in [Vector2(1,1),Vector2(1,-1),Vector2(-1,-1),Vector2(-1,1)]:
			draw_line(s*.5+a*10,s*.5+a*20,GOLD,4)
	if c.cooldown>0 and c.stats.gear:
		draw_arc(s*.5,29,-PI/2,TAU*(1-c.cooldown/c.DELAY[c.stats.gear])-PI/2,42,MINT,4)
	for mob in game.cycle.enemies:
		var pos=mob.position+Vector3.UP*.85
		if game.cam.is_position_behind(pos) or game.player.position.distance_to(pos)>12: continue
		if mob.get_meta("hp")==mob.get_meta("max_hp"): continue
		var point=game.cam.unproject_position(pos)-Vector2(43,0)
		panel(Rect2(point,Vector2(86,9)),INK,4)
		panel(Rect2(point,Vector2(86.0*mob.get_meta("hp")/mob.get_meta("max_hp"),9)),Color("ff7669"),4)
	panel(game.pack.profile.OPEN,INK)
	label_at(game.pack.profile.OPEN.get_center()+Vector2(0,7),"Ficha • Nv. %d  +%d"%[c.stats.level,c.stats.points],20,GOLD,true)
	if c.stats.loot:
		panel(game.pack.profile.SWAP,INK)
		label_at(game.pack.profile.SWAP.get_center()+Vector2(0,7),c.NAMES[c.stats.gear]+"  ↻",19,MINT,true)
	panel(game.pack.OPEN,INK)
	label_at(game.pack.OPEN.get_center()+Vector2(0,7),"Mochila  •  I / View",20,MINT,true)
	if game.shelter.focus or game.speaker!=null:
		panel(chat.prompt,INK)
		label_at(chat.prompt.get_center()+Vector2(0,8),(game.shelter.prompt() if game.shelter.focus else "Falar com "+game.speaker.who)+"   •   Y / F",22,MINT,true)
	panel(Rect2(62,34,298,90),INK)
	for i in 2:
		var y = 57+i*40
		label_at(Vector2(80,y+6),["Vida","Fome"][i],18)
		panel(Rect2(150,y-7,188,14),Color("385262"),6)
		var value = game.food if i else game.hp*100.0/c.max_hp()
		if value>0: panel(Rect2(150,y-7,1.88*value,14),GOLD if i else Color("ff7869"),6)
	panel(Rect2(s.x*.5-98,34,196,48),INK)
	var realm = game.guide.state
	label_at(Vector2(s.x*.5,66),"Frutos %d  •  Pratos %d"%[realm.stock,game.village.data.meals] if realm.village!="" else "Fale com Lia",17,GOLD,true)
	panel(Rect2(s.x-404,34,248,48),INK)
	label_at(Vector2(s.x-280,66),game.cycle.clock_text,19,MINT,true)
	if game.cycle.dark:
		label_at(Vector2(s.x-280,139),"Ao relento   %d"%game.residents.unprotected(),18,GOLD,true)
	if game.cycle.dark and game.cycle.protected_here():
		label_at(Vector2(s.x-280,111),"Luz de Lia",18,GOLD,true)
	if realm.village!="":
		var button=game.plan.map_button()
		panel(button,INK)
		label_at(button.get_center()+Vector2(0,7),"Vila  •  M / ←",20,MINT,true)
	panel(Rect2(s.x-132,32,72,72),INK)
	for x in [s.x-108,s.x-91]: draw_rect(Rect2(x,53,8,30),Color.WHITE)
	var mid = s*.5
	for axis in [Vector2.RIGHT,Vector2.UP]:
		draw_line(mid-axis*10,mid+axis*10,INK,5)
		draw_line(mid-axis*10,mid+axis*10,Color.WHITE,2)
	if loot_time>0:
		var p=mid+Vector2(0,74-14*(1-loot_time/1.1))
		panel(Rect2(p-Vector2(86,22),Vector2(172,44)),INK)
		game.pack.icon(self,loot_item,p-Vector2(62,0),14)
		label_at(p+Vector2(11,7),"+%d  %s"%[loot_count,NAMES[loot_item]],19,MINT,true)
	if game.progress>0: draw_arc(mid,24,-PI/2,TAU*game.progress-PI/2,48,GOLD,5)
	if realm.village!="" and !game.village.data.family and game.timer<=0:
		var ready = game.bag[3]>=4 and game.bag[2]>=2 and game.bag[6]+realm.stock>=3
		var note = "Família • Troncos %d/4   Pedra %d/2   Frutos %d/3"%[mini(4,game.bag[3]),mini(2,game.bag[2]),mini(3,game.bag[6]+realm.stock)]
		panel(Rect2(mid.x-238,88,476,40),INK)
		label_at(Vector2(mid.x,115),"Fale com Lia • receber família" if ready else note,19,MINT,true)
	if game.timer>0:
		var width=ThemeDB.fallback_font.get_string_size(game.message,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+40
		panel(Rect2(mid.x-width*.5,90,width,46),INK,15)
		label_at(Vector2(mid.x,121),game.message,21,GOLD,true)
	for i in 5:
		var r = slots[i]
		panel(r,GOLD if game.slot==game.bar[i] else INK)
		panel(r.grow(-5),INK,10)
		game.pack.icon(self,game.bar[i],r.position+Vector2(32,29),20)
		label_at(r.position+Vector2(49,63),str(game.bag[game.bar[i]]),19,Color.WHITE,true)
	panel(Rect2(mid.x-65,s.y-143,130,35),INK,10)
	label_at(Vector2(mid.x,s.y-118),NAMES[game.slot],19,Color.WHITE,true)
	if OS.has_feature("mobile") or !fingers.is_empty() or OS.has_feature("editor"):
		draw_circle(joy,101,Color("10263577"))
		draw_arc(joy,100,0,TAU,64,Color("ffffff88"),3)
		draw_circle(joy+motion*64,41,Color("e6fffccd"))
		for key in buttons:
			if key=="Clarão" and !game.cycle.dark: continue
			var pos = buttons[key]
			var radius = 63 if key=="Minerar" else 55
			var strength=pulses.get(key,0.0)/.18
			radius-=int(strength*6)
			draw_circle(pos,radius,Color("102635b0").lerp(Color("267c79ed"),strength))
			if strength>0: draw_arc(pos,radius+12*(1-strength),0,TAU,48,Color(MINT,strength),3)
			draw_arc(pos,radius,0,TAU,64,GOLD if key=="Minerar" else Color("ffffff99"),3)
			var caption=str(ceili(game.cycle.cooldown))+" s" if key=="Clarão" and game.cycle.cooldown>0 else key
			if key=="Minerar" and c.stats.gear: caption="Atacar"
			label_at(pos+Vector2(0,6),caption+(" %d"%game.bag[6] if key=="Comer" else ""),19,Color.WHITE,true)
