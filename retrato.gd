extends SubViewport

# This viewport renders only on equipment changes, independent of world lighting.
var tools=[]
var equipped=-1
var model=Node3D.new()
var materials={}

func box(parent,x,y,z,w,height,d,tint,roll=0.0):
	var obj=MeshInstance3D.new()
	obj.mesh=BoxMesh.new()
	obj.mesh.size=Vector3(w,height,d)
	if !materials.has(tint):
		var material=StandardMaterial3D.new()
		material.albedo_color=Color(tint)
		material.roughness=.76
		materials[tint]=material
	obj.material_override=materials[tint]
	parent.add_child(obj)
	obj.position=Vector3(x,y,z)
	obj.rotation.z=roll
	return obj

func _ready():
	size=Vector2i(720,960)
	transparent_bg=true
	own_world_3d=true
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	msaa_3d=Viewport.MSAA_2X
	var cam=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=4.9
	cam.environment=Environment.new()
	cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color=Color("d5e5ff")
	cam.environment.ambient_light_energy=.56
	add_child(cam)
	cam.position=Vector3(.4,2.87,9)
	cam.look_at(Vector3(.4,2.18,0))
	for source in [[Vector3(-38,-32,0),"fff0d8",1.25],[Vector3(-24,130,0),"86dcff",1.65]]:
		var light=DirectionalLight3D.new()
		add_child(light)
		light.rotation_degrees=source[0]
		light.light_color=Color(source[1])
		light.light_energy=source[2]
	add_child(model)
	model.rotation.y=-.16
	body()
	for i in 4:
		var grip=Node3D.new()
		model.add_child(grip)
		grip.position=Vector3(1.19,2.04,.51)
		grip.hide()
		tools.append(grip)
	equipment()

func body():
	# Split cloak, trousers, boots and brass straps.
	for side in [-1,1]:
		var x=side*.335
		box(model,side*.43,1.85,-.45,.86,2.46,.15,"8f2933",side*.075)
		box(model,side*.51,.62,-.45,.84,.09,.16,"ef9c46")
		box(model,x,1.13,0,.54,1.38,.62,"2a4058")
		box(model,x,.92,.325,.42,.28,.09,"4f687e")
		box(model,x,.45,0,.58,.77,.68,"69382c")
		box(model,x,.24,.13,.59,.37,.9,"88482f")
		box(model,x,.085,.13,.62,.16,.94,"30232b")
		box(model,x,.72,0,.62,.15,.72,"b46532")
		box(model,x,.72,.38,.14,.13,.04,"ffca58")
	# Tunic, collar, sash and belt.
	box(model,0,2.29,0,1.26,1.52,.78,"136a72")
	box(model,0,2.46,.398,1.02,1.03,.055,"169591")
	box(model,0,1.56,0,1.29,.13,.81,"e8a84d")
	box(model,0,2.42,.45,.17,1.4,.08,"683721",-.81)
	box(model,0,1.91,0,1.38,.24,.94,"482836")
	box(model,0,1.91,.5,.34,.29,.09,"ffca57")
	box(model,0,1.91,.55,.18,.14,.025,"7c4627")
	box(model,-.52,1.81,.51,.33,.38,.18,"a05931")
	box(model,-.52,1.88,.62,.34,.12,.04,"c8813d")
	box(model,-.52,1.82,.66,.085,.08,.04,"ffcd70")
	for side in [-1,1]:
		var arm=Node3D.new()
		model.add_child(arm)
		arm.position=Vector3(side*.83,2.88,0)
		arm.rotation.z=.39 if side==1 else -.08
		arm.rotation.x=-.48 if side==1 else -.12
		box(arm,0,-.48,0,.38,.98,.49,"17505b")
		box(arm,0,-.61,0,.45,.42,.55,"884027")
		for y in [-.43,-.79]: box(arm,0,y,0,.47,.08,.58,"efab4e")
		box(arm,0,-1.0,0,.38,.36,.46,"edac73")
		if side==1:
			box(arm,0,-1.0,.23,.34,.2,.12,"bc6d44")
			box(arm,0,-.99,.29,.29,.15,.08,"ffbb7b")
		box(arm,0,0,0,.58,.38,.77,"476681")
		box(arm,0,.2,0,.48,.12,.65,"9cc0ca")
		box(arm,0,-.14,0,.61,.11,.79,"f3be5a")
		box(arm,0,.025,.4,.12,.12,.04,"ffdc81",PI/4)
	box(model,0,3.07,0,1.4,.3,.98,"b63b31")
	box(model,-.06,3.16,.02,1.38,.15,1.04,"ec6140")
	box(model,-.37,2.84,.51,.32,.51,.12,"c44233",-.2)
	box(model,.38,3.03,.535,.24,.24,.08,"ffcc50",PI/4)
	box(model,.38,3.03,.59,.12,.12,.05,"1dd6bc",PI/4)
	# Layered hair and a face with a clear silhouette.
	box(model,0,3.73,0,1.09,1.02,.95,"e9a168")
	box(model,0,3.88,-.19,1.18,1.04,.76,"3b2430")
	box(model,0,4.23,0,1.24,.35,1.09,"472633")
	box(model,.15,4.41,.04,.83,.13,.83,"5b3133")
	for side in [-1,1]:
		box(model,side*.56,3.65,0,.14,.29,.36,"c87d59")
		box(model,side*.51,3.95,.37,.16,.46,.28,"4a2532")
		box(model,side*.255,3.72,.486,.18,.151,.035,"fff5da")
		box(model,side*.237,3.72,.51,.106,.153,.033,"242133")
		box(model,side*.25,3.88,.49,.231,.059,.04,"532939",side*.07)
	box(model,-.19,4.08,.5,.67,.22,.14,"57303a")
	box(model,-.31,3.98,.51,.19,.22,.14,"57303a")
	box(model,0,3.57,.5,.12,.09,.08,"cd7951")
	box(model,.01,3.42,.483,.27,.045,.035,"8f4838")

func equipment():
	var pick=tools[0]
	pick.rotation.z=-.22
	box(pick,0,.46,0,.11,2.26,.13,"99592d")
	box(pick,0,1.44,0,.35,.36,.28,"ffc857")
	for side in [-1,1]:
		box(pick,side*.33,1.44,0,.43,.2,.19,"5be0d1",-side*.19)
		box(pick,side*.63,1.29,0,.33,.15,.16,"a0fff3",-side*.68)
	var sword=tools[1]
	sword.rotation.z=-.2
	box(sword,0,-.12,0,.105,.73,.14,"683529")
	box(sword,0,-.51,0,.2,.2,.18,"fbb341",PI/4)
	box(sword,0,1.07,0,.29,1.59,.115,"b5daed")
	box(sword,-.084,1.07,.066,.125,1.59,.03,"f5ffff")
	box(sword,0,1.88,0,.21,.21,.115,"d6efff",PI/4)
	box(sword,0,1.04,.089,.047,1.46,.033,"ffc740")
	box(sword,0,.32,0,.86,.14,.19,"ffc458")
	box(sword,0,.32,.1,.225,.225,.125,"f38b28",PI/4)
	var bow=tools[2]
	bow.rotation.z=-.055
	box(bow,0,0,0,.13,.6,.14,"8d492e")
	for side in [-1,1]:
		for j in 7:
			var a=(j+.5)*.19
			box(bow,.71*(1-cos(a)),side*1.58*sin(a),0,.108,.31-.018*j,.13,"49e7f1" if j>=5 else "d2843d",-side*atan(.45*tan(a)))
		box(bow,0,side*.32,0,.18,.105,.17,"ffce64")
	box(bow,.56,0,0,.024,3.1,.032,"ccfcff")
	var staff=tools[3]
	box(staff,0,-.16,0,.132,3.42,.14,"a36139")
	for y in [-1.8,-.44,.42,1.43]: box(staff,0,y,0,.21,.14,.22,"ffc24b")
	for side in [-1,1]:
		box(staff,side*.19,1.64,0,.13,.54,.14,"ffa433",-side*.8)
		box(staff,side*.37,1.97,0,.1,.41,.14,"ffcd5a",-side*.1)
	box(staff,0,2.04,0,.42,.42,.3,"f04a25",PI/4)
	box(staff,0,2.04,.165,.23,.23,.08,"ffe378",PI/4)

func show_item(id):
	if equipped==id: return
	equipped=id
	for i in 4: tools[i].visible=i==id
	render_target_update_mode=SubViewport.UPDATE_ONCE
