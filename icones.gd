extends RefCounted

static func gear(h,i,p,k):
	var c=Color(h.game.combat.COLORS[i])
	var a=Vector2(-.63,.78)*k
	var b=Vector2(.65,-.8)*k
	var n=Vector2(.7,.7)*k
	if i==2:
		var center=p-n*.46
		h.draw_line(center+a,center+b,Color.WHITE,2)
		h.draw_arc(center,k, -2.46,.69,20,c,k*.16,true)
		h.draw_line(p-n*.65,p+n*.85,h.GOLD,k*.08)
		h.draw_circle(p+n*.85,k*.12,Color.WHITE)
		return
	h.draw_line(p+a,p+b,Color("b87c46"),k*.2)
	if i==0:
		h.draw_arc(p+a*.24,k,-1.57,.13,12,c,k*.25,true)
	elif i==1:
		h.draw_line(p+a*.35,p+b,c,k*.32)
		h.draw_line(p+a*.35,p+b,Color.WHITE,k*.09)
		h.draw_line(p+a*.35-n*.46,p+a*.35+n*.46,h.GOLD,k*.18)
		h.draw_circle(p+a,k*.15,c)
	else:
		h.draw_circle(p+b*.73,k*.43,Color("a2352a"))
		h.draw_circle(p+b*.73,k*.32,c)
		h.draw_circle(p+b*.73,k*.17,h.GOLD)

static func hero(h,p,i):
	var palette={"h":"352331","s":"e1a168","e":"142436","t":"1b8d93","l":"67e3c3","b":"294457","g":"ffcb63","w":"fff2b1","r":"ab4736","d":"663d30"}
	var rows=[
		"    hhhhh   ","   hhhhhhh  ","   hhsssshh ","   hsesesh  ",
		"    sssss   ","   rrrrrrr  ","  gltttttlg ","  bttlltttb ",
		"  btltgtttb ","  dtttttttd ","  ssddggdss ","  ssbbbbbss ",
		"   rbb bb r ","   rbb bb r ","   ddd ddd  ","  dddd dddd "]
	h.draw_circle(p,104,Color("153949"))
	h.draw_arc(p,105,0,TAU,64,Color("527480"),2,true)
	for y in rows.size():
		for x in rows[y].length():
			var code=rows[y][x].to_lower()
			if palette.has(code):
				h.draw_rect(Rect2(p+Vector2(x-6,y-8)*11,Vector2.ONE*11),Color(palette[code]))
	gear(h,i,p+Vector2(66,3),43)
