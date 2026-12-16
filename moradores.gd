extends Node

var game
var night=false
var posts={}
var homes={}
var routes={}
var indoors={}
var retry=0.0

func _ready():
	game=get_parent()

func register(person):
	posts[person.who]=person.position
	if !game.village.data.health.has(person.who): game.village.data.health[person.who]=100

func safe(person):
	return indoors.has(person.who)

func unprotected():
	return game.people.size()-indoors.size()

func move_out(person):
	var name_id=person.who
	indoors.erase(name_id)
	routes.erase(name_id)
	homes.erase(name_id)
	person.show()
	person.body.collision_layer=2
	person.position=posts[name_id]

func evacuate(id):
	for person in game.people:
		if homes.get(person.who)==id: move_out(person)
	retry=0

func tick(dt):
	var town=game.village
	if !game.cycle.dark:
		for person in game.people:
			if town.data.health[person.who]<=0:
				town.data.health[person.who]=100
				person.marker.text=person.who
	if night!=game.cycle.dark:
		night=game.cycle.dark
		retry=0
		if !night:
			for person in game.people:
				move_out(person)
				town.data.health[person.who]=100
				person.marker.text=person.who
	if !town.soldiers.is_empty():
		var on_duty=!night or !town.count_active("Quartel")
		for unit in town.soldiers: unit.visible=on_duty
	if !night: return
	retry-=dt
	if retry<=0:
		retry=8
		assign()
	for person in game.people:
		var key=person.who
		if !routes.has(key) or town.data.health[key]<=0: continue
		var path=routes[key]
		if path.is_empty():
			person.position=Vector3(town.data.lots[homes[key]])+Vector3(.5,0,.5)
			indoors[key]=true
			routes.erase(key)
			person.nearby=false
			person.body.collision_layer=0
			person.hide()
			continue
		var dest=path.front()
		var next=Vector3i(dest.floor())
		if game.world.blocks.has(next) or game.world.blocks.has(next+Vector3i.UP) or !game.world.blocks.has(next+Vector3i.DOWN):
			routes.erase(key)
			homes.erase(key)
			continue
		person.position=person.position.move_toward(dest,dt*3.2)
		if person.position.is_equal_approx(dest): path.pop_front()

func assign():
	var slots={}
	for id in game.village.data.lots:
		if id.get_slice(" ",0)=="Casa" and game.village.data.life[id]>0: slots[id]=2
	for id in homes.values():
		if slots.has(id): slots[id]-=1
	for person in game.people:
		if homes.has(person.who) or game.village.data.health[person.who]<=0: continue
		for id in slots:
			if slots[id]<=0: continue
			var base=game.village.data.lots[id]
			var path=route(person.position,base+Vector3i(0,0,2))
			if path.is_empty(): continue
			homes[person.who]=id
			routes[person.who]=path
			slots[id]-=1
			break

func route(origin,goal):
	# Walk only on supported cells with two blocks of clearance.
	var start=Vector3i(origin.floor())
	var queue=[start]
	var prev={start:start}
	var i=0
	while i<queue.size() and i<2500:
		var p=queue[i]
		i+=1
		if p.x==goal.x and p.z==goal.z and abs(p.y-goal.y)<=1:
			var path=[]
			while p!=start:
				path.push_front(Vector3(p)+Vector3(.5,0,.5))
				p=prev[p]
			if path.is_empty(): path.append(origin)
			return path
		for d in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
			for height in [0,1,-1]:
				var q=p+d+Vector3i.UP*height
				if prev.has(q): break
				if !game.world.blocks.has(q+Vector3i.DOWN): continue
				if game.world.blocks.has(q) or game.world.blocks.has(q+Vector3i.UP): continue
				if game.shelter.occupied.has(q): continue
				if game.village.reserved.has(q) and (q.x!=goal.x or q.z!=goal.z): continue
				prev[q]=p
				queue.append(q)
				break
	return []

func hurt(person,amount):
	var key=person.who
	var hp=maxi(0,game.village.data.health[key]-amount)
	game.village.data.health[key]=hp
	person.marker.text=key+" • "+(str(hp)+" PV" if hp else "Ferido")
	game.tell(key+" perdeu %d de vida"%amount)

func target(mob):
	var role=mob.get_meta("role")
	if role==0: return null
	var best=INF
	var result=null
	if role==1:
		for person in game.people:
			if safe(person) or game.village.data.health[person.who]<=0: continue
			var dist=person.position.distance_squared_to(mob.position)
			if dist<best:
				best=dist
				result=person
	if result==null:
		for id in game.village.data.lots:
			if game.village.data.life[id]<=0: continue
			var dist=Vector3(game.village.data.lots[id]).distance_squared_to(mob.position)
			if dist<best:
				best=dist
				result=id
	return result

func pursue(mob,dt):
	var target_id=target(mob)
	if target_id==null: return false
	var lot=target_id is String
	var point=Vector3(game.village.data.lots[target_id])+Vector3(.5,1.5,.5) if lot else target_id.position+Vector3.UP
	var delta=point-mob.position
	var dir=delta.normalized()
	var distance=delta.length()
	var contact=distance<1.4
	if lot:
		var barrier=game.combat.line(mob.position,point)
		contact=distance<2.8 or (!barrier.is_empty() and barrier.collider.get_meta("lot","")==target_id and barrier.position.distance_to(mob.position)<.85)
	elif contact:
		var obstacle=game.combat.line(mob.position,point)
		contact=obstacle.is_empty() or obstacle.collider==target_id.body
	var cd=maxf(0,mob.get_meta("raid_delay")-dt)
	if contact:
		mob.velocity=Vector3.ZERO
		if cd<=0:
			cd=3.5
			mob.set_meta("lunge",.34)
			if lot:
				game.village.damage(target_id,12)
				if game.village.data.life[target_id]>0: game.tell(target_id+" sob ataque • %d PV"%game.village.data.life[target_id])
			else: hurt(target_id,12)
	else:
		mob.velocity=dir*mob.get_meta("speed")
		if mob.test_move(mob.transform,dir*.52): mob.velocity.y=2.6
		mob.move_and_slide()
	mob.set_meta("raid_delay",cd)
	mob.rotation.y=atan2(delta.x,delta.z)
	return true
