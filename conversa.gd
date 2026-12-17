extends Node2D
var shop=preload("res://loja.gd").new()
var npc
var hud
var entry = LineEdit.new()
var reply = RichTextLabel.new()
var height = 322.0
var saved_angles = Vector2.ZERO
var prompt = Rect2()

func _ready():
	hud = get_parent()
	hide()
	add_child(reply)
	reply.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reply.add_theme_font_size_override("normal_font_size",21)
	reply.scroll_following = true
	reply.add_theme_constant_override("paragraph_separation",5)
	reply.add_theme_constant_override("line_separation",4)
	reply.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(entry)
	entry.placeholder_text = "Escreva para Lia…"
	for state in ["normal","focus"]:
		var field=StyleBoxFlat.new()
		field.bg_color=Color("182f40")
		field.border_color=Color("74dac6") if state=="focus" else Color("355260")
		field.set_border_width_all(2)
		field.set_corner_radius_all(15)
		field.content_margin_left=16
		field.content_margin_right=16
		entry.add_theme_stylebox_override(state,field)
	entry.max_length = 180
	entry.add_theme_font_size_override("font_size",21)
	entry.text_submitted.connect(send)
	entry.focus_mode = Control.FOCUS_CLICK
	entry.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT

func _process(_dt):
	prompt = Rect2(hud.s.x*.5-131, hud.s.y-211,262,62)
	if !visible: return
	if shop.active:
		position=(hud.s-Vector2(1000,602))*.5
		queue_redraw()
		return
	var keyboard = DisplayServer.virtual_keyboard_get_height()/get_viewport().get_final_transform().get_scale().y if OS.has_feature("mobile") else 0.0
	height = clampf(hud.s.y-keyboard-22,155,322)
	position = Vector2(hud.s.x*.5-450,maxf(4,hud.s.y-height-24-keyboard))
	reply.position = Vector2(24,55)
	reply.size = Vector2(852,height-145)
	entry.position = Vector2(24,height-72)
	entry.size = Vector2(700,56)
	queue_redraw()

func open():
	var g = hud.game
	npc=g.speaker
	if npc==null or !npc.nearby: return
	g.village.offer=""
	entry.placeholder_text="Escreva para "+npc.who+"…"
	saved_angles = Vector2(g.player.rotation.y,g.cam.rotation.x)
	var dir = npc.position+Vector3.UP*1.1-g.cam.global_position
	g.player.rotation.y = atan2(-dir.x,-dir.z)
	g.cam.rotation.x = asin(dir.normalized().y)-.17
	g.clear_actions()
	g.pick.hide()
	g.combat.hand.hide()
	g.outline.hide()
	for person in g.people: person.marker.hide()
	if g.combat.chest_label: g.combat.chest_label.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()
	if npc.state.history.is_empty():
		npc.state.history.append([npc.who,npc.HELLO[npc.who]])
	if npc.who in ["Marck","Maria"]:
		shop.open(self)
	else:
		shop.chat(self)

func close():
	if !visible: return
	hide()
	shop.active=false
	entry.clear()
	entry.release_focus()
	if OS.has_feature("mobile"): DisplayServer.virtual_keyboard_hide()
	var g = hud.game
	if g.combat.chest_label: g.combat.chest_label.show()
	g.player.rotation.y = saved_angles.x
	g.cam.rotation.x = saved_angles.y
	g.pick.show()
	g.clear_actions()
	if !OS.has_feature("mobile"): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func focus_chat():
	entry.grab_focus()
	entry.edit()
	if OS.has_feature("mobile"):
		DisplayServer.virtual_keyboard_show(entry.text,entry.get_global_rect(),DisplayServer.KEYBOARD_TYPE_DEFAULT,180)

func refresh():
	reply.clear()
	for line in npc.state.history:
		reply.push_color(hud.MINT if line[0]==npc.who else hud.GOLD)
		reply.add_text(line[0]+"   ")
		reply.pop()
		reply.add_text(line[1]+"\n")
	call_deferred("bottom")

func bottom():
	reply.get_v_scroll_bar().value = reply.get_v_scroll_bar().max_value

func send(raw):
	var word = raw.strip_edges().left(180)
	if word=="": return
	entry.clear()
	if word.to_lower() in ["tchau","bye","/bye","sair"]:
		close()
		return
	var guide = npc
	var history = guide.state.history
	history.append(["Você",word])
	history.append([npc.who,guide.respond(word)])
	while history.size()>60: history.pop_front()
	refresh()
	hud.game.save()
	if !visible: return
	if !OS.has_feature("mobile"): focus_chat()
	else:
		entry.release_focus()
		DisplayServer.virtual_keyboard_hide()

func handle(e):
	if shop.active:
		shop.handle(self,e)
		return
	if npc.who in ["Marck","Maria"]:
		if (e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed) and shop.TAB.has_point(e.position-position) or e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_Y or e is InputEventKey and e.pressed and e.keycode==KEY_TAB:
			shop.open(self)
			return
	var scroll = reply.get_v_scroll_bar()
	if e is InputEventScreenDrag and reply.get_rect().has_point(e.position-position):
		scroll.value-=e.relative.y
	if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed:
		if e is InputEventMouseButton:
			if e.button_index==4: scroll.value-=65
			if e.button_index==5: scroll.value+=65
			if e.button_index!=1: return
		var p = e.position-position
		if entry.get_rect().has_point(p): focus_chat()
		elif Rect2(738,height-72,138,56).has_point(p): send(entry.text)
		elif Rect2(790,0,110,54).has_point(p): close()
	if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
		close()
	if e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_B,JOY_BUTTON_START: close()
			JOY_BUTTON_A: focus_chat()
			JOY_BUTTON_X: send(entry.text)
			JOY_BUTTON_DPAD_UP: scroll.value-=70
			JOY_BUTTON_DPAD_DOWN: scroll.value+=70

func _draw():
	if shop.active:
		shop.draw(self)
		return
	hud_panel(Rect2(0,0,900,height),Color("0c2131f7"))
	text_at(Vector2(24,34),npc.who+"   •   "+npc.ROLES[npc.who],21,hud.MINT,false)
	var state = hud.game.guide.state
	var title = state.village if state.village!="" else "Vale sem nome"
	if npc.who in ["Marck","Maria"]:
		text_at(Vector2(716,34),hud.hint("Loja","Y","Tab"),19,hud.MINT,true)
	else: text_at(Vector2(500,34),hud.fit_title(title,225)+"   /   %d habitantes"%(hud.game.people.size()+1+hud.game.village.data.guards),17,Color("c2d4df"),true)
	hud_panel(Rect2(794,6,96,36),Color("233c4e"))
	text_at(Vector2(842,31),"Fechar",19,hud.GOLD,true)
	draw_line(Vector2(24,46),Vector2(876,46),Color("355260"),1)
	hud_panel(Rect2(738,height-72,138,56),hud.MINT)
	text_at(Vector2(807,height-37),"Enviar",20,hud.INK,true)

func hud_panel(r,c):
	var style = StyleBoxFlat.new()
	style.bg_color = c
	style.set_corner_radius_all(14)
	draw_style_box(style,r)

func text_at(p,t,size,c,center):
	var f = ThemeDB.fallback_font
	if center: p.x -= f.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5
	draw_string(f,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)
