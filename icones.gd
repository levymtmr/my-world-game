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
