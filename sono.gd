extends RefCounted

const LENGTH=3.6
var active=false
var elapsed=0.0
var start_hour=0.0
var duration=0.0
var initial=Transform3D.IDENTITY
var bed_view=Transform3D.IDENTITY

func begin(g,bed):
	if active: return
	active=true
	elapsed=0
	initial=g.cam.transform
	start_hour=fmod(g.time*24/g.cycle.PERIOD+8,24)
	duration=fposmod(6-start_hour,24)
	var pillow=bed.global_transform*Vector3(0,1.04,-.55)
	var foot=bed.global_transform*Vector3(0,1.6,.7)
	bed_view=g.player.global_transform.affine_inverse()*Transform3D(Basis.IDENTITY,pillow).looking_at(foot,Vector3.UP)
	g.clear_actions()
	g.cycle.pending=false
	g.pick.hide()
	g.combat.hand.hide()
	g.outline.hide()
	g.chime(392)

func tick(g,dt):
	elapsed+=dt
	var lay=smoothstep(0,.9,elapsed)*(1-smoothstep(2.7,LENGTH,elapsed))
	g.cam.transform=initial.interpolate_with(bed_view,lay)
	g.cam.rotate_object_local(Vector3.BACK,-.18*lay)
	if elapsed>=LENGTH: finish(g)

func finish(g):
	if !active: return
	active=false
	g.cam.transform=initial
	g.time+=duration*g.cycle.PERIOD/24
	g.cycle.tick(0)
	var before=g.hp
	g.hp=minf(g.combat.max_hp(),g.hp+30)
	g.combat.sync()
	g.chime(660)
	g.tell("Amanheceu às 6h  •  +%d PV"%roundi(g.hp-before))
	g.save()

func draw(h):
	var s=h.s
	var t=smoothstep(.85,2.75,elapsed)
	var shade=smoothstep(.1,.81,elapsed)*(1-smoothstep(2.85,LENGTH,elapsed))
	var ink=Color("08152b").lerp(Color("663839"),t)
	ink.a=.96*shade
	h.draw_rect(Rect2(Vector2.ZERO,s),ink)
	if shade<.9: return
	var mid=s*.5
	for i in 46:
		var pos=Vector2(fposmod(i*391.6,s.x),fposmod(i*i*79.3,s.y))
		if absf(pos.x-mid.x)>300 or absf(pos.y-mid.y)>200:
			h.draw_circle(pos,1+i%3,Color(1,.94,.74,(1-t)*.64))
	var gold=Color("ffd187")
	var arc=mid+Vector2(0,42)
	h.draw_arc(arc,184,PI,TAU,64,Color("b08068"),2,true)
	var orb=arc+Vector2.from_angle(PI+t*PI)*184
	h.draw_circle(orb,23,gold)
	if t<.55: h.draw_circle(orb+Vector2(11,-8),19,Color(ink,1))
	else:
		for i in 12:
			var ray=Vector2.from_angle(i*TAU/12)
			h.draw_line(orb+ray*28,orb+ray*35,gold,3)
	var minute=roundi((start_hour+duration*t)*60)%1440
	h.label_at(mid+Vector2(0,6),"%02d:%02d"%[minute/60,minute%60],51,Color.WHITE,true)
	h.label_at(mid+Vector2(0,101),"Descansando" if t<.87 else "O vale desperta",26,gold,true)
