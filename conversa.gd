extends Node2D
var hud
var entry = LineEdit.new()
var reply = Label.new()
var selected = 0
var options = []
var saved_angles = Vector2.ZERO
var prompt = Rect2()

func _ready():
	hud = get_parent()
	hide()
	add_child(reply)
	reply.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reply.add_theme_font_size_override("font_size",21)
	reply.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(entry)
	entry.placeholder_text = "Digite uma palavra…"
	entry.max_length = 50
	entry.add_theme_font_size_override("font_size",21)
	entry.text_submitted.connect(send)
	entry.focus_mode = Control.FOCUS_CLICK
	entry.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT

func _process(_dt):
	prompt = Rect2(hud.s.x*.5-145, hud.s.y-219,290,65)
	if !visible: return
	var keyboard = DisplayServer.virtual_keyboard_get_height()/get_viewport().get_final_transform().get_scale().y if OS.has_feature("mobile") else 0.0
	position = Vector2(hud.s.x*.5-415,maxf(6,hud.s.y-294-keyboard))
	reply.position = Vector2(26,48)
	reply.size = Vector2(780,67)
	entry.position = Vector2(24,192)
	entry.size = Vector2(633,56)
	queue_redraw()

func open():
	var g = hud.game
	if !g.guide.nearby: return
	saved_angles = Vector2(g.player.rotation.y,g.cam.rotation.x)
	var dir = g.guide.position+Vector3.UP*1.1-g.cam.global_position
	g.player.rotation.y = atan2(-dir.x,-dir.z)
	g.cam.rotation.x = asin(dir.normalized().y)-.17
	g.clear_actions()
	g.pick.hide()
	g.outline.hide()
	g.guide.marker.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	selected = 0
	show()
	send("oi")

func close():
	if !visible: return
	hide()
	entry.release_focus()
	if OS.has_feature("mobile"): DisplayServer.virtual_keyboard_hide()
	var g = hud.game
	g.player.rotation.y = saved_angles.x
	g.cam.rotation.x = saved_angles.y
	g.pick.show()
	g.clear_actions()
	if !OS.has_feature("mobile"): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func send(word):
	entry.clear()
	entry.release_focus()
	if OS.has_feature("mobile"): DisplayServer.virtual_keyboard_hide()
	if word.strip_edges().to_lower() in ["tchau","bye","/bye","sair"]:
		close()
		return
	reply.text = hud.game.guide.respond(word)
	options = ["Entregar" if hud.game.guide.quest==1 else "Missão","Âmbar","Comida","Nome","Tchau"]
	if options[0]=="Entregar" and word.to_lower() in ["missão","missao","job","quest","/missao"]:
		selected = 1

func handle(e):
	if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed:
		var p = e.position-position
		if e is InputEventScreenTouch and entry.get_rect().has_point(p):
			entry.grab_focus()
			entry.edit()
			if OS.has_feature("mobile"): DisplayServer.virtual_keyboard_show(entry.text,entry.get_global_rect(),DisplayServer.KEYBOARD_TYPE_DEFAULT,50)
			return
		for i in options.size():
			if chip(i).has_point(p): send(options[i])
		if Rect2(670,192,136,56).has_point(p): send(entry.text)
	if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
		close()
		return
	if e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_B,JOY_BUTTON_START]:
		close()
		return
	if e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_LEFT: selected = posmod(selected-1,5)
			JOY_BUTTON_DPAD_RIGHT: selected = (selected+1)%5
			JOY_BUTTON_A: send(options[selected])
		return
	if entry.has_focus() and e is InputEventKey: return
	if e.is_action_pressed("ui_left"): selected = posmod(selected-1,5)
	if e.is_action_pressed("ui_right"): selected = (selected+1)%5
	if e.is_action_pressed("ui_accept"): send(options[selected])

func chip(i):
	return Rect2(24+158*i,124,150,55)

func _draw():
	hud_panel(Rect2(0,0,830,268),Color("102635fa"))
	text_at(Vector2(26,36),"LIA   •   GUIA DO VALE",20,hud.MINT,false)
	for i in options.size():
		var r = chip(i)
		hud_panel(r,hud.GOLD if selected==i else Color("294757"))
		text_at(r.get_center()+Vector2(0,7),options[i],20,hud.INK if selected==i else Color.WHITE,true)
	hud_panel(Rect2(670,192,136,56),hud.MINT)
	text_at(Vector2(738,227),"Enviar",20,hud.INK,true)

func hud_panel(r,c):
	var style = StyleBoxFlat.new()
	style.bg_color = c
	style.set_corner_radius_all(14)
	draw_style_box(style,r)

func text_at(p,t,size,c,center):
	var f = ThemeDB.fallback_font
	if center: p.x -= f.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5
	draw_string(f,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)
