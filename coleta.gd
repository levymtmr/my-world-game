extends Node3D

var game
var items=[]
var saved=[]

func _ready():
	game=get_parent()
	for entry in saved: drop(entry[0],entry[1],false)
	saved.clear()

func snapshot():
	var result=[]
	for entry in items: result.append([entry.id,entry.node.position])
	return result

func drop(id,pos,fresh=true):
	var node=Node3D.new()
	add_child(node)
	node.position=pos
	var color=game.world.COLORS[8 if id==6 else id]
	game.box(node,Vector3.ZERO,Vector3.ONE*.27,color)
	game.box(node,Vector3.UP*.14,Vector3(.27,.03,.27),Color(color).lightened(.35))
	items.append({"node":node,"id":id,"age":0.0,"speed":1.9 if fresh else 0.0,"pull":false})

func tick(dt):
	var target=game.player.position+Vector3.UP*.85
	for i in range(items.size()-1,-1,-1):
		var entry=items[i]
		var node=entry.node
		entry.age+=dt
		var dist=node.position.distance_to(target)
		if entry.age>.32 and dist<2.85: entry.pull=true
		if entry.pull:
			node.position=node.position.move_toward(target,dt*11)
			if node.position.distance_to(target)<.3:
				game.bag[entry.id]+=1
				game.hud.pickup(entry.id)
				if entry.id==5 and game.bag[5]==1: game.tell("Âmbar encontrado • Converse com Lia")
				game.chime(730)
				items.remove_at(i)
				node.queue_free()
				continue
		else:
			entry.speed=maxf(-14,entry.speed-13*dt)
			var y=node.position.y+entry.speed*dt
			var edge=.18 if entry.speed>0 else -.22
			var probe=Vector3i(Vector3(node.position.x,y+edge,node.position.z).floor())
			if game.world.blocks.has(probe):
				y=probe.y-.18 if entry.speed>0 else probe.y+1.22
				entry.speed=0.0
			node.position.y=maxf(.2,y)
		if dist<16:
			node.rotation.y+=dt*2.4
			node.rotation.z=.18*sin(entry.age*4)
