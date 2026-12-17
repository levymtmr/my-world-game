extends RefCounted

const GLASS=Color("0b1a26d9")
const LINE=Color("e5f4ff40")
const MILK=Color("f6faf9")
const RED=Color("ff8074")
const SOFT=Color("c4d7df")
const RADIUS={"Minerar":59,"Pular":45,"Comer":43,"Colocar":45,"Clarão":43}
var h

func stroke(p,points,c,w=3.0):
	var path=PackedVector2Array()
	for point in points: path.append(p+Vector2(point[0],point[1]))
	h.draw_polyline(path,c,w,true)

func symbol(key,p,c):
	match key:
		"Vida":
			for x in [-4,4]: h.draw_circle(p+Vector2(x,-3),5.5,c)
			h.draw_colored_polygon([p+Vector2(-9,-2),p+Vector2(9,-2),p+Vector2(0,9)],c)
		"Fome":
			h.draw_circle(p+Vector2(3,-3),6.5,c)
			stroke(p,[[-1,1],[-7,7]],c)
			for v in [Vector2(-8,5),Vector2(-5,8)]: h.draw_circle(p+v,2.3,c)
		"Mochila":
			h.draw_arc(p+Vector2(0,-8),6,PI,TAU,12,c,3,true)
			stroke(p,[[-12,12],[-12,-4],[-8,-9],[8,-9],[12,-4],[12,12],[-13,12]],c)
			stroke(p,[[-7,9],[-7,2],[7,2],[7,9]],c,2)
		"Vila":
			stroke(p,[[-15,0],[0,-13],[15,0]],c)
			stroke(p,[[-10,-3],[-10,11],[-3,11],[-3,3],[3,3],[3,11],[10,11],[10,-3]],c)
		"Pular":
			stroke(p,[[-14,0],[0,-14],[14,0]],c,4)
			stroke(p,[[0,-14],[0,9]],c,4)
			stroke(p,[[-12,15],[12,15]],c)
		"Colocar":
			stroke(p,[[0,-15],[14,-8],[14,8],[0,15],[-14,8],[-14,-8],[0,-15]],c)
			stroke(p,[[-14,-8],[0,-1],[14,-8]],c)
			stroke(p,[[0,-1],[0,14]],c)
		"Clarão":
			for i in 8:
				var d=Vector2.from_angle(i*PI/4)
				h.draw_line(p+d*10,p+d*(19 if i%2==0 else 14),c,3,true)
			h.draw_circle(p,6,c)
		"Sol":
			h.draw_circle(p,6,c)
			for i in 8:
				var d=Vector2.from_angle(i*PI/4)
				h.draw_line(p+d*9,p+d*13,c,2,true)
		"Lua":
			h.draw_arc(p,11,-1.85,1.85,24,c,3,true)
			h.draw_arc(p+Vector2(-9,0),12,-1.05,1.05,24,c,3,true)
		"Pausa":
			for x in [-6,6]: h.panel(Rect2(p+Vector2(x-2.5,-10),Vector2(5,20)),c,2)

func plate(r):
	h.panel(r,GLASS,18)

func status(g,c):
	var r=g.pack.profile.OPEN
	var p=r.position
	plate(r)
	var center=p+Vector2(38,38)
	h.draw_arc(center,24,0,TAU,48,LINE,3,true)
	if c.stats.xp: h.draw_arc(center,24,-PI/2,-PI/2+TAU*c.stats.xp/float(c.threshold()),48,h.GOLD,3,true)
	h.label_at(center+Vector2(0,7),str(c.stats.level),21,h.GOLD,true)
	if c.stats.points:
		h.draw_circle(center+Vector2(18,-17),10,h.GOLD)
		h.label_at(center+Vector2(18,-12),"+",16,h.INK,true)
	for i in 2:
		var origin=p+Vector2(93,25+i*26)
		var color=h.GOLD if i else RED
		var amount=g.food if i else g.hp
		var ratio=clampf(amount/(100.0 if i else c.max_hp()),0,1)
		symbol("Fome" if i else "Vida",origin-Vector2(14,0),color)
		var bar=Rect2(origin+Vector2(6,-4),Vector2(118,8))
		h.panel(bar,Color("40515c"),4)
		if ratio>0: h.panel(Rect2(bar.position,Vector2(maxf(6,118*ratio),8)),color,4)
		h.label_at(origin+Vector2(151,6),str(ceili(amount)),16,MILK,true)
	plate(g.pack.OPEN)
	symbol("Mochila",g.pack.OPEN.get_center()-Vector2(0,10),h.MINT)
	h.label_at(g.pack.OPEN.get_center()+Vector2(0,23),"Mochila",15,MILK,true)
	var pause=h.pause_rect()
	plate(pause)
	symbol("Pausa",pause.get_center(),MILK)
	var clock=Rect2(h.s.x-338,26,201,68)
	plate(clock)
	var night=g.cycle.dark
	symbol("Lua" if night else "Sol",clock.position+Vector2(28,34),h.MINT if night else h.GOLD)
	var clock_text=g.cycle.clock_text.split("  •  ")
	if clock_text.size()>=3:
		h.label_at(clock.position+Vector2(55,30),clock_text[1],24,MILK)
		var phase="Manhã" if clock_text[2]=="Dia" and int(clock_text[1].left(2))<12 else ("Tarde" if clock_text[2]=="Dia" else clock_text[2])
		h.label_at(clock.position+Vector2(55,52),"Dia "+clock_text[0].trim_prefix("D")+"  ·  "+phase,16,SOFT)
	var realm=g.guide.state
	if realm.village!="":
		var button=g.plan.map_button()
		plate(button)
		symbol("Vila",button.get_center()-Vector2(0,10),h.MINT)
		h.label_at(button.get_center()+Vector2(0,22),"Vila",16,MILK,true)
		var box=Rect2(h.s.x-414,104,188,40)
		plate(box)
		h.label_at(box.get_center()+Vector2(0,6),"%d frutos  ·  %d pratos"%[realm.stock,g.village.data.meals],16,MILK,true)
	if night:
		var info=str(g.residents.unprotected())+" ao relento"
		if g.cycle.protected_here(): info+="  ·  Luz de Lia"
		var box=Rect2(h.s.x-304,154,252,39)
		plate(box)
		h.label_at(box.get_center()+Vector2(0,6),info,17,h.GOLD,true)
	if g.shelter.focus or g.speaker!=null:
		var action=g.shelter.prompt() if g.shelter.focus else "Falar com "+g.speaker.who
		h.panel(h.chat.prompt,h.MINT,30)
		h.label_at(h.chat.prompt.get_center()+Vector2(0,7),h.hint(action,"Y","F"),21,h.INK,true)

func toolbar(g):
	var first_tool=g.bar.size()
	var active=g.quick_index()
	for group in [[0,first_tool-1],[first_tool,h.slots.size()-1]]:
		var frame=h.slots[group[0]].merge(h.slots[group[1]])
		h.panel(frame.grow(3),GLASS,21)
	for i in h.slots.size():
		var r=h.slots[i].grow(-3)
		var center=r.get_center()
		if active==i: h.panel(r,h.GOLD,16)
		h.panel(r.grow(-3),Color("354c5a") if active==i else Color("203341"),13)
		if i<first_tool:
			var id=g.bar[i]
			g.pack.icon(h,id,center-Vector2(3,5),18)
			h.label_at(r.end-Vector2(17,10),str(g.bag[id]),16,MILK,true)
			if g.tool_focus and id==g.slot:
				h.panel(Rect2(center.x-11,r.end.y-7,22,4),h.MINT,2)
		else:
			g.pack.Art.gear(h,i-first_tool,center,22)
		if !h.touch_mode and !h.pad_mode:
			h.label_at(r.position+Vector2(8,18),str(i+1),14,SOFT)
	var title=g.combat.NAMES[g.combat.stats.gear] if g.tool_focus else h.NAMES[g.slot]
	h.panel(Rect2(h.s.x*.5-89,h.s.y-144,178,36),GLASS,15)
	h.label_at(Vector2(h.s.x*.5,h.s.y-120),title,17,MILK,true)

func controls(g,c):
	if !h.touch_mode: return
	var base=h.joy
	h.draw_circle(base,88,Color("08192566"))
	h.draw_arc(base,88,0,TAU,64,Color("ffffff70"),2,true)
	for i in 4:
		var a=PI*i*.5
		h.draw_arc(base,80,a-.13,a+.13,12,Color("ffffffbd"),4,true)
	var knob=base+h.motion*61
	h.draw_circle(knob,35,Color("e3f6f6b0"))
	h.draw_arc(knob,34,0,TAU,48,MILK,2,true)
	for key in h.buttons:
		if key=="Clarão" and !g.cycle.dark: continue
		var p=h.buttons[key]
		var strength=h.pulses.get(key,0.0)/.18
		var radius=RADIUS[key]-strength*5
		var color=h.GOLD if key=="Minerar" else MILK
		h.draw_circle(p,radius,Color("0a1d2cc4").lerp(Color("26685d"),strength))
		h.draw_arc(p,radius,0,TAU,64,h.GOLD if key=="Minerar" else Color("ffffff88"),2.5,true)
		if strength>0: h.draw_arc(p,radius+10*(1-strength),0,TAU,48,Color(h.MINT,strength),3)
		var icon=p-Vector2(0,9)
		var caption=key
		if key=="Minerar":
			if c.stats.gear: caption="Atacar"
			g.pack.Art.gear(h,c.stats.gear,icon-Vector2(0,3),24)
		elif key=="Comer":
			g.pack.icon(h,6,icon,14)
			caption="Comer"
			h.label_at(p+Vector2(23,-12),str(g.bag[6]),15,MILK,true)
		elif key=="Clarão" and g.cycle.cooldown>0:
			h.label_at(icon+Vector2(0,7),str(ceili(g.cycle.cooldown))+" s",20,h.GOLD,true)
		else: symbol(key,icon,color)
		h.label_at(p+Vector2(0,30 if key=="Minerar" else 24),caption,18 if key=="Minerar" else 16,color,true)
