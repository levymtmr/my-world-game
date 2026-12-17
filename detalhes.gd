extends Node3D

# Decorative parts stay separate from the collision shapes and the saved lot.
var town
var id
var kind
var moving=Node3D.new()
var second=Node3D.new()
var sparks=[]
var lights=[]
var phase=0.0
var previous=-1
var rate=0.0
var working=false
var upgrade
var broken
var trim=SurfaceTool.new()

func part(parent,p,dimensions,color):
	town.game.box(parent,p,dimensions,color)
	var obj=parent.get_child(-1)
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.visibility_range_end=32
	return obj

func beam(pos,dimensions,color):
	# Batch the nonmoving details of an entire building in one draw.
	var cube=BoxMesh.new()
	cube.size=dimensions
	var arrays=cube.get_mesh_arrays()
	var vertices=arrays[Mesh.ARRAY_VERTEX]
	var normals=arrays[Mesh.ARRAY_NORMAL]
	var tint=Color(color)
	for i in arrays[Mesh.ARRAY_INDEX]:
		trim.set_normal(normals[i])
		trim.set_color(tint)
		trim.add_vertex(pos+vertices[i])

func light_panel(pos,size):
	var obj=part(self,pos,size,"ffbf57")
	var mat=obj.material_override
	mat.emission_enabled=true
	mat.emission=Color("ffac44")
	lights.append(mat)
	return obj

func wheel(parent,radius,color):
	for i in 8:
		var a=i*PI/4
		var rim=part(parent,Vector3(cos(a),sin(a),0)*radius,Vector3(radius*.18,radius*.86,.15),color)
		rim.rotation.z=a
		if i%2==0:
			var spoke=part(parent,Vector3.ZERO,Vector3(radius*1.92,radius*.16,.1),"9b5830")
			spoke.rotation.z=a*.5
	part(parent,Vector3.ZERO,Vector3(.26,.26,.3),"ffcc69")

func setup(v,key):
	town=v
	id=key
	kind=id.get_slice(" ",0)
	add_child(moving)
	add_child(second)
	trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1,1]:
		for z in [-1.65,1.65]:
			beam(Vector3(side*1.65,.18,z),Vector3(.43,.36,.43),"635452")
			beam(Vector3(side*1.65,2.42,z),Vector3(.38,.18,.38),"e19c55")
		if kind!="Quartel":
			for i in 5:
				beam(Vector3(side*(2.11-.41*i),2.65+i*.34,0),Vector3(.13,.12,4.32),"6c3c30")
				beam(Vector3(side*(1.93-.41*i),2.82+i*.34,2.14),Vector3(.46,.35,.09),"ecad60")
			beam(Vector3(0,2.54,side*1.65),Vector3(3.8,.18,.36),"754332")
	upgrade=part(self,Vector3(0,2.54,1.89),Vector3(.22,.22,.07),"ffca52")
	upgrade.rotation.z=PI/4
	upgrade.visible=town.data.levels.has(id)
	broken=part(self,Vector3(0,2.15,1.92),Vector3(2.7,.16,.07),"9e3729")
	broken.rotation.z=.27
	broken.visible=town.data.life[id]<=0
	match kind:
		"Serraria":
			moving.position=Vector3(.95,1.39,1.36)
			wheel(moving,.82,"e69d50")
			second.position=Vector3(-.61,1.1,1.05)
			part(second,Vector3.ZERO,Vector3(1.37,.17,.08),"b4d1df")
			for i in 6:
				var tooth=part(second,Vector3(-.55+i*.22,-.092,0),Vector3(.14,.14,.08),"dbedf4")
				tooth.rotation.z=PI/4
			for x in [-1.36,.12]:
				beam(Vector3(x,1,1.02),Vector3(.13,1.96,.14),"683d2c")
			beam(Vector3(-.61,1.91,1.02),Vector3(1.72,.16,.2),"dc9144")
			beam(Vector3(-.63,.58,.15),Vector3(.56,.56,2.65),"804126")
			beam(Vector3(-.63,.58,1.49),Vector3(.49,.49,.04),"eda75e")
			beam(Vector3(-.63,.58,1.52),Vector3(.24,.24,.03),"be7036")
			for i in 5: sparks.append(part(self,Vector3.ZERO,Vector3.ONE*.07,"ffc875"))
		"Cozinha":
			light_panel(Vector3(-1,.7,-.42),Vector3(.57,.48,.04))
			for i in 5:
				var steam=part(self,Vector3.ZERO,Vector3.ONE*.18,"fff1d9")
				steam.material_override.emission_enabled=true
				steam.material_override.emission=Color("b7a698")
				sparks.append(steam)
			moving.position=Vector3(.6,1.28,.85)
			part(moving,Vector3(.13,.19,0),Vector3(.065,.54,.065),"bb7c50")
		"Casa":
			for side in [-1,1]:
				light_panel(Vector3(side*1.15,1.5,1.807),Vector3(.56,.63,.012))
				beam(Vector3(side*1.15,1.5,1.83),Vector3(.66,.065,.06),"724433")
				beam(Vector3(side*1.15,1.11,1.83),Vector3(.75,.12,.18),"774732")
			beam(Vector3(-1.22,3.66,-.76),Vector3(.47,1.72,.51),"81574e")
			beam(Vector3(-1.22,4.54,-.76),Vector3(.6,.18,.63),"544549")
			for i in 4: sparks.append(part(self,Vector3.ZERO,Vector3.ONE*.28,"c8bfd0"))
		"Mercado":
			moving.position=Vector3(0,1.87,1.68)
			part(moving,Vector3.ZERO,Vector3(1.27,.06,.07),"efb34c")
			for side in [-1,1]:
				part(moving,Vector3(side*.54,-.18,0),Vector3(.028,.34,.03),"c68d49")
				part(moving,Vector3(side*.54,-.36,0),Vector3(.38,.07,.38),"f1bd62")
		"Quartel","Cabana":
			var base=Vector3(-1.49,4.78,1.38)
			beam(base-Vector3.UP*.81,Vector3(.075,2.08,.075),"865032")
			for i in 5:
				var strip=part(self,base+Vector3(.12+i*.21,0,0),Vector3(.23,.69,.06),"f5bd56" if i==1 else ("3464aa" if kind=="Quartel" else "36836d"))
				sparks.append(strip)
		"Oficina":
			moving.position=Vector3(-.69,1.81,1.07)
			second.position=Vector3(.23,1.67,1.07)
			wheel(moving,.54,"eeae56")
			wheel(second,.35,"8cc4c2")
			light_panel(Vector3(.98,1.48,.78),Vector3(.24,.59,.25))
		"Enfermaria":
			light_panel(Vector3(0,1.67,-1.31),Vector3(.24,.96,.04))
			light_panel(Vector3(0,1.67,-1.3),Vector3(.96,.24,.04))
			for i in 3:
				var cross=Node3D.new()
				add_child(cross)
				part(cross,Vector3.ZERO,Vector3(.21,.07,.05),"80ffd1")
				part(cross,Vector3.ZERO,Vector3(.07,.21,.05),"80ffd1")
				sparks.append(cross)
	var decor=MeshInstance3D.new()
	decor.mesh=trim.commit()
	trim=null
	decor.material_override=StandardMaterial3D.new()
	decor.material_override.vertex_color_use_as_albedo=true
	decor.visibility_range_end=35
	add_child(decor)
	for obj in sparks: obj.hide()

func animate(dt,staffed):
	var g=town.game
	var d=town.data
	var ok=d.life[id]>0
	broken.visible=!ok
	upgrade.visible=d.levels.has(id)
	working=false
	var speed=0.0
	match kind:
		"Serraria":
			working=ok and staffed and d.logs>0
			if ok and d.logs<10*town.count_active(kind): speed=.34
		"Cozinha": working=ok and staffed and d.meat>0
		"Oficina": working=ok and staffed and d.tech<2
		"Enfermaria": working=ok and d.aid>0 and d.meals>0
		"Casa":
			for person in g.residents.indoors:
				if g.residents.homes.get(person)==id: working=ok
		"Mercado": working=ok and !g.cycle.dark
		"Quartel": working=ok and d.guards>0
		"Cabana": working=ok and !g.cycle.dark and d.jobs.values().has(1)
	if working: speed=1.0
	rate=move_toward(rate,speed,dt*4) if ok else 0.0
	phase+=dt*rate
	if previous!=int(working):
		previous=int(working)
		for mat in lights:
			mat.albedo_color=Color("ffcb78") if working else Color("294254")
			mat.emission_energy_multiplier=1.15 if working else 0.0
	if working:
		for mat in lights: mat.emission_energy_multiplier=1.15+.38*sin(phase*6)
	match kind:
		"Serraria":
			moving.rotation.z=-phase*2
			second.position.y=1.1+.22*sin(phase*12)
		"Oficina":
			moving.rotation.z=phase*2
			second.rotation.z=-phase*3
		"Mercado": moving.rotation.z=sin(phase*2)*.14
		"Cozinha": moving.rotation.y=phase*3
	for i in sparks.size():
		var obj=sparks[i]
		obj.visible=working or (ok and (kind=="Quartel" or kind=="Cabana"))
		if !obj.visible: continue
		var t=fposmod(phase*(2.7 if kind=="Serraria" else .6)+float(i)/sparks.size(),1.0)
		var wave=sin(phase*4+i*1.2)
		match kind:
			"Serraria": obj.position=Vector3(-.62+t*(i-2)*.27,.86+.39*sin(t*PI)-t*.58,1.16+t*.52)
			"Cozinha": obj.position=Vector3(.59+.15*wave,1.34+t*.95,.83+.07*i)
			"Casa": obj.position=Vector3(-1.2+t*.63,4.72+t*1.36,-.76+.16*wave)
			"Enfermaria": obj.position=Vector3(.8*wave,.88+t*1.22,.96)
			"Quartel","Cabana":
				obj.position.z=1.38+wave*.033*i
				obj.position.y=4.78+.016*i*cos(phase*3+i)
				continue
		obj.scale=Vector3.ONE*maxf(.02,sin(PI*t))
		obj.rotation.y=phase+i
