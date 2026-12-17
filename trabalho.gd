extends Node3D

const ROLES=["Livre","Caça","Serraria","Cozinha","Oficina"]
const PERIOD=[0,24,12,18,60]
var game
var town
var data
var paths={}
var targets={}
var status={}
var pause={}
var animals=[]
var respawn=0.0
var opened=false
var row=0
var column=0
var note=""

func _ready():
	game=get_parent()
	town=game.village
	data=town.data

func rabbit(pos):
	var animal=Node3D.new()
	add_child(animal)
	animal.position=pos
	game.box(animal,Vector3(0,.25,0),Vector3(.4,.37,.56),"bf9574")
	game.box(animal,Vector3(0,.46,.21),Vector3(.36,.33,.34),"dab18c")
	game.box(animal,Vector3(0,.29,-.32),Vector3.ONE*.18,"fff1cd")
	for side in [-1,1]:
		game.box(animal,Vector3(.11*side,.74,.2),Vector3(.1,.32,.1),"bb7958")
		game.box(animal,Vector3(.11*side,.49,.39),Vector3.ONE*.05,"201728")
		game.box(animal,Vector3(.14*side,.08,.02),Vector3(.13,.16,.5),"996344")
	animals.append(animal)

func tick(dt):
	respawn-=dt
	if animals.size()<4 and respawn<=0 and !game.cycle.dark:
		respawn=12 if animals.size()>=2 else 1
		for attempt in 32:
			var p=Vector3i(randi_range(10,38),31,randi_range(10,38))
			while p.y>0 and !game.world.blocks.has(p): p.y-=1
			if game.world.blocks.get(p) not in [1,6] or game.guide_cell(p): continue
			if Vector2(p.x-24,p.z-28).length()<6: continue
			rabbit(Vector3(p)+Vector3(.5,1,.5))
			break
	for animal in animals.duplicate():
		var p=Vector3i(animal.position.floor())
		if !game.residents.clear_cell(p) or town.reserved.has(p):
			remove_animal(animal)
			continue
		var phase=game.time+animal.get_index()*1.6
		animal.rotation.y=sin(phase*.65)*2.7
		animal.position.y=p.y+maxf(0,sin(phase*3))*.14

func remove_animal(animal):
	animals.erase(animal)
	for key in targets.keys():
		if targets[key] is Node3D and targets[key]==animal: reset(key)
	animal.queue_free()

func reset(key):
	paths.erase(key)
	targets.erase(key)
	pause.erase(key)
	status.erase(key)

func assign(key,job):
	if job==4 and data.tech>=2:
		note="Todas as pesquisas foram concluídas."
		return
	if job>=2 and !town.count_active(ROLES[job]):
		note="Peça a Marck uma obra ativa • "+ROLES[job]
		return
	if job==data.jobs.get(key,0): return
	reset(key)
	game.residents.stroll.erase(key)
	if !job and !game.cycle.dark:
		for person in game.people:
			if person.who==key:
				paths[key]=game.residents.route(person.position,Vector3i(game.residents.posts[key].floor()))
	data.jobs[key]=job
	data.work[key]=0.0
	note=key+"  •  "+ROLES[job]
	game.save()

func find_target(person,job):
	var key=person.who
	var options=animals.duplicate() if job==1 else data.lots.keys()
	for target in options:
		if targets.values().has(target): continue
		if job!=1 and (target.get_slice(" ",0)!=ROLES[job] or data.life[target]<=0): continue
		var cell=Vector3i(target.position.floor()) if job==1 else data.lots[target]+Vector3i(0,0,3)
		var path=game.residents.route(person.position,cell)
		if path.is_empty(): continue
		if job==2:
			# Stand by the wheel so the blade and its feed remain visible.
			var end=Vector3i(path.back().floor())
			for x in range(end.x+1,cell.x+2):
				var step=Vector3i(x,end.y,end.z)
				if !game.residents.clear_cell(step) or town.reserved.has(step): break
				path.append(Vector3(step)+Vector3(.5,0,.5))
		targets[key]=target
		paths[key]=path
		return
	status[key]="Sem caça ou rota" if job==1 else "Sem vaga ou rota"
	pause[key]=5.0

func work(person,dt):
	var key=person.who
	var job=data.jobs.get(key,0)
	if job==0:
		if !paths.has(key): return false
		if paths[key].is_empty():
			reset(key)
			return false
		var step=paths[key].front()
		var cell=Vector3i(step.floor())
		if !game.residents.clear_cell(cell) or town.reserved.has(cell):
			reset(key)
			return false
		status[key]="Voltando"
		person.position=person.position.move_toward(step,dt*2.5)
		if person.position.is_equal_approx(step): paths[key].pop_front()
		return true
	if data.health[key]<=0: return true
	if pause.get(key,0)>0:
		pause[key]-=dt
		return true
	if !targets.has(key): find_target(person,job)
	if !targets.has(key): return true
	var dest=targets[key]
	if job!=1 and data.life[dest]<=0:
		reset(key)
		return true
	var path=paths[key]
	if !path.is_empty():
		var next=path.front()
		if !game.residents.clear_cell(Vector3i(next.floor())) or town.reserved.has(Vector3i(next.floor())):
			reset(key)
			return true
		status[key]="A caminho"
		person.position=person.position.move_toward(next,dt*2.5)
		if person.position.is_equal_approx(next): path.pop_front()
		return true
	if job==2 and data.logs==0:
		status[key]="Espera tronco"
		return true
	if job==3 and data.meat==0:
		status[key]="Espera carne"
		return true
	var offset=(dest.position if job==1 else Vector3(data.lots[dest]))-person.position
	person.facing=atan2(offset.x,offset.z)
	var swing=sin(game.time*5)
	person.limbs[1].rotation.x=-.85+.45*swing
	if job==2:
		person.limbs[3].rotation.x=-.85-.45*swing
	elif job==3:
		person.limbs[1].rotation.z=.32*swing
	if job==4:
		data.study+=dt
		status[key]="Pesquisa %d%%"%int(data.study*100/60)
		if data.study>=60:
			data.tech+=1
			data.study=0.0
			game.tell("Pesquisa • "+("Corte preciso • 2 tábuas por tronco" if data.tech==1 else "Conservas • 3 refeições por carne"))
			if data.tech==2:
				for worker in data.jobs.keys():
					if data.jobs[worker]==4: assign(worker,0)
			game.save()
		return true
	data.work[key]=data.work.get(key,0.0)+dt
	status[key]="%d%%"%int(100*data.work[key]/PERIOD[job])
	if data.work[key]>=PERIOD[job]:
		data.work[key]=0.0
		var meat=2 if town.count_active("Cabana") else 1
		var boards=2 if data.tech>=1 else 1
		var meals=3 if data.tech>=2 else 2
		match job:
			1:
				remove_animal(dest)
				data.meat+=meat
			2:
				data.logs-=1
				data.boards+=boards
			3:
				data.meat-=1
				data.meals+=meals
		game.tell(key+" • "+["","Carne +%d"%meat,"Tábuas +%d"%boards,"Refeições +%d"%meals][job])
	return true

func card(i,j):
	return Rect2(232+j*152,155+i*77,143,64)

const BACK=Rect2(799,23,181,54)

func show_team():
	opened=true
	row=0
	column=data.jobs.get(game.people[0].who,0)
	note=""

func handle(e):
	if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed:
		var p=e.position-(game.hud.s-Vector2(1020,610))*.5
		if BACK.has_point(p): opened=false
		for i in game.people.size():
			for j in ROLES.size():
				if card(i,j).has_point(p):
					row=i
					column=j
					assign(game.people[i].who,j)
		return
	var k=-1
	var b=-1
	if e is InputEventKey and e.pressed: k=e.keycode
	elif e is InputEventJoypadButton and e.pressed: b=e.button_index
	else: return
	if k==KEY_ESCAPE or b==JOY_BUTTON_B: opened=false
	elif k==KEY_LEFT or b==JOY_BUTTON_DPAD_LEFT: column=posmod(column-1,ROLES.size())
	elif k==KEY_RIGHT or b==JOY_BUTTON_DPAD_RIGHT: column=(column+1)%ROLES.size()
	elif k==KEY_UP or b==JOY_BUTTON_DPAD_UP: row=posmod(row-1,game.people.size())
	elif k==KEY_DOWN or b==JOY_BUTTON_DPAD_DOWN: row=(row+1)%game.people.size()
	elif k==KEY_ENTER or b==JOY_BUTTON_A: assign(game.people[row].who,column)

func draw(h):
	h.draw_rect(Rect2(Vector2.ZERO,h.s),Color("05141eca"))
	h.draw_set_transform((h.s-Vector2(1020,610))*.5)
	h.panel(Rect2(0,0,1020,610),Color("0d2432"),22)
	h.label_at(Vector2(34,63),"Equipe da vila",34,h.GOLD)
	h.panel(BACK,Color("294656"))
	h.label_at(BACK.get_center()+Vector2(0,7),h.hint("Voltar","B","Esc"),20,Color.WHITE,true)
	h.panel(Rect2(34,91,946,46),Color("18394a"))
	h.label_at(Vector2(56,122),"Troncos  %d          Tábuas  %d          Carne  %d          Refeições  %d          Frutos  %d"%[data.logs,data.boards,data.meat,data.meals,game.guide.state.stock],20,h.MINT)
	for i in game.people.size():
		var key=game.people[i].who
		h.label_at(Vector2(34,182+i*77),key,23)
		var info="Descanso" if game.cycle.dark else status.get(key,"Livre" if !data.jobs.get(key,0) else "Designado")
		h.label_at(Vector2(34,207+i*77),info,16,h.MINT)
		for j in ROLES.size():
			var r=card(i,j)
			var active=data.jobs.get(key,0)==j
			h.panel(r,h.GOLD if row==i and column==j else Color("294656"),10)
			h.panel(r.grow(-3),h.MINT if active else Color("193747"),8)
			h.label_at(r.get_center()+Vector2(0,7),ROLES[j],20,h.INK if active else Color.WHITE,true)
	h.label_at(Vector2(34,489),"Por ciclo    •    Carne  +%d    •    Tábuas  +%d    •    Refeições  +%d"%[2 if town.count_active("Cabana") else 1,2 if data.tech>=1 else 1,3 if data.tech>=2 else 2],19)
	var study=["Corte preciso • 2 tábuas por tronco","Conservas • 3 refeições por carne","Corte preciso e Conservas concluídos"][data.tech]
	h.label_at(Vector2(34,528),"Oficina   •   "+study+("   (%d / 60 s)"%int(data.study) if data.tech<2 else ""),19,h.MINT)
	h.label_at(Vector2(34,576),note if note else h.hint("Escolha uma função. O trabalho pausa à noite.","A","Enter"),19,h.GOLD)
	h.draw_set_transform(Vector2.ZERO)
