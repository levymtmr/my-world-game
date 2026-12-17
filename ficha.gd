extends RefCounted

const OPEN=Rect2(54,22,278,76)
const TAB=Rect2(402,26,174,54)
const SWAP=Rect2(434,22,82,76)
const ATTR=["Vitalidade","Força","Destreza","Magia"]
const BONUS=["+15 vida","+5 espada","+4 arco","+7 fogo"]
const DESC=["Mineração","Corte em arco","Flechas infinitas","Bola de fogo"]

func row(i):
	return Rect2(32+(i/4)*488,224+(i%4)*83,468,73)

func activate(g):
	var i=g.pack.cursor
	if i>=4:
		g.combat.spend(i-4)
	elif i==0 or g.combat.stats.loot:
		g.combat.equip(0 if i==g.combat.stats.gear else i)
		g.pack.toggle(g)

func handle(g,e):
	if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed and e.button_index==1:
		var p=e.position-g.pack.origin(g.hud)
		if g.pack.CLOSE.has_point(p): g.pack.toggle(g)
		elif TAB.has_point(p): g.pack.sheet=false
		elif g.pack.MAKE.has_point(p):
			g.pack.sheet=false
			g.pack.workshop=true
		else:
			for i in 8:
				if row(i).has_point(p):
					g.pack.cursor=i
					activate(g)
					return
		return
	var k=-1
	var b=-1
	if e is InputEventKey and e.pressed: k=e.keycode
	elif e is InputEventJoypadButton and e.pressed: b=e.button_index
	else: return
	if k in [KEY_ESCAPE,KEY_P,KEY_TAB,KEY_I] or b in [JOY_BUTTON_BACK,JOY_BUTTON_B]: g.pack.toggle(g)
	elif k==KEY_T: g.pack.sheet=false
	elif k==KEY_UP or b==JOY_BUTTON_DPAD_UP: g.pack.cursor=posmod(g.pack.cursor-1,8)
	elif k==KEY_DOWN or b==JOY_BUTTON_DPAD_DOWN: g.pack.cursor=(g.pack.cursor+1)%8
	elif k in [KEY_LEFT,KEY_RIGHT] or b in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]: g.pack.cursor=g.pack.cursor^4
	elif k==KEY_ENTER or b==JOY_BUTTON_A: activate(g)

func draw(h):
	var g=h.game
	var c=g.combat
	var s=c.stats
	h.label_at(Vector2(34,61),"Nível %d"%s.level,34,h.GOLD)
	h.label_at(Vector2(206,56),"%d / %d XP"%[s.xp,c.threshold()],19)
	h.panel(Rect2(206,68,156,8),Color("365266"))
	if s.xp: h.panel(Rect2(206,68,156*s.xp/float(c.threshold()),8),h.MINT)
	h.label_at(Vector2(34,130),"Vida  %d / %d     •     Vitórias  %d     •     Mineração  %d     •     Construção  %d"%[ceili(g.hp),c.max_hp(),s.kills,g.guide.mining_level(),g.guide.building_level()],21)
	h.label_at(Vector2(34,196),"EQUIPAMENTOS",20,h.MINT)
	h.label_at(Vector2(522,196),"ATRIBUTOS     •     %d pontos"%s.points,20,h.GOLD)
	for i in 8:
		var r=row(i)
		var p=r.position
		h.panel(r,h.GOLD if i==g.pack.cursor else Color("193647"))
		h.panel(r.grow(-3),Color("244454") if i==g.pack.cursor else Color("132e3e"))
		if i<4:
			var locked=i>0 and !s.loot
			g.pack.Art.gear(h,i,p+Vector2(36,36),22)
			h.label_at(p+Vector2(76,32),c.NAMES[i],22)
			h.label_at(p+Vector2(76,56),DESC[i]+("   •   %d dano"%c.power(i) if i else ""),17,h.MINT)
			h.label_at(p+Vector2(393,44),"No baú" if locked else (("Retirar" if i else "Em uso") if s.gear==i else "Equipar"),18,h.GOLD,true)
		else:
			var a=i-4
			h.label_at(p+Vector2(20,45),ATTR[a]+"   %d"%s.skills[a],22)
			h.label_at(p+Vector2(210,45),BONUS[a],18,h.MINT)
			h.draw_circle(p+Vector2(421,37),22,h.GOLD if s.points else Color("254453"))
			h.label_at(p+Vector2(421,46),"+",28,h.INK if s.points else Color("78949e"),true)
	h.label_at(Vector2(510,581),"Abra o baú junto ao ponto inicial para liberar os equipamentos." if !s.loot else "Selecione um equipamento ou aplique 1 ponto no atributo escolhido.",19,h.MINT,true)
	h.draw_set_transform(Vector2.ZERO)
