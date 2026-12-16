extends Node3D

const SIZE = 48
const WIDTH = 12
const DIRS = [Vector3i.UP,Vector3i.DOWN,Vector3i.RIGHT,Vector3i.LEFT,Vector3i.FORWARD,Vector3i.BACK]
const COLORS = ["000000","b7744b","778395","aa6339","258563","ff9e26","a1cf52","393949","ff5650"]
var world_seed = 731
var blocks = {}
var changes = {}
var chunks = {}
var mat = ShaderMaterial.new()

func generate():
	var noise = FastNoiseLite.new()
	noise.seed = world_seed
	noise.frequency = 0.043
	noise.fractal_octaves = 3
	var rng = RandomNumberGenerator.new()
	rng.seed = 154 if world_seed==731 else world_seed
	for x in SIZE:
		for z in SIZE:
			var d = Vector2(x-24,z-28).length()
			var h = 8 + roundi(smoothstep(3,14,d)*(noise.get_noise_2d(x,z)*5+maxf(0,14-z)*0.35))
			for y in range(h+1):
				if y > 1 and y < h-2 and noise.get_noise_3d(x,y*2,z)>0.42:
					continue
				var id = 7 if y==0 else (6 if y==h else (1 if y>=h-2 else (5 if rng.randf()<0.085 else 2)))
				blocks[Vector3i(x,y,z)] = id
			if d>4 and x%5==2 and z%5==2 and rng.randf()<0.36:
				tree(Vector3i(x,h+1,z))
	tree(Vector3i(20,9,26))
	tree(Vector3i(28,9,25))
	blocks[Vector3i(24,9,24)] = 5
	for p in changes:
		set_block(p,changes[p])
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type spatial;
varying vec3 pos;
void vertex(){pos = VERTEX-NORMAL*0.001;}
void fragment(){
	vec3 tile = floor(pos*10.0);
	float n = fract(dot(fract(tile*vec3(.1031,.11369,.13787)),vec3(17.37,29.29,51.77)));
	vec3 c = COLOR.rgb*(0.88+floor(n*4.0)*0.07);
	if(COLOR.a<0.5){
		c *= n>.53 ? vec3(1.1,1.5,1.1) : vec3(.42,.28,.36);
		EMISSION = c*.55;
	}
	ALBEDO=c;
}"""
	for x in SIZE/WIDTH:
		for z in SIZE/WIDTH:
			rebuild(Vector2i(x,z))

func tree(p):
	for y in 5:
		blocks[p+Vector3i(0,y,0)] = 3
	for x in range(-2,3):
		for z in range(-2,3):
			for y in range(4,7):
				if abs(x)+abs(z)+y<=8 and (x!=0 or z!=0 or y>4):
					blocks[p+Vector3i(x,y,z)] = 4
	blocks[p+Vector3i(1,2,0)] = 8
	blocks[p+Vector3i(0,2,1)] = 8

func set_block(p,id):
	if id: blocks[p] = id
	else: blocks.erase(p)

func edit(p,id):
	changes[p] = id
	set_block(p,id)
	var dirty = {}
	for n in DIRS:
		var v = p+n
		dirty[Vector2i(v.x/WIDTH,v.z/WIDTH)] = true
	for k in dirty:
		if chunks.has(k): rebuild(k)

func rebuild(k):
	if chunks.has(k):
		remove_child(chunks[k])
		chunks[k].queue_free()
	var surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(k.x*WIDTH,(k.x+1)*WIDTH):
		for z in range(k.y*WIDTH,(k.y+1)*WIDTH):
			for y in 32:
				var p = Vector3i(x,y,z)
				var id = blocks.get(p,0)
				if !id: continue
				for n in DIRS:
					if blocks.has(p+n): continue
					var c = Color(COLORS[id])
					if id==6 and n!=Vector3i.UP: c = Color("976244")
					if id==5: c.a = 0.2
					var normal = Vector3(n)
					var u = Vector3.RIGHT if n.y else Vector3.UP
					var v = normal.cross(u)
					var center = Vector3(p)+Vector3.ONE*0.5+normal*0.5
					surface.set_normal(normal)
					surface.set_color(c)
					for uv in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(-1,-1),Vector2(1,1),Vector2(1,-1)]:
						surface.add_vertex(center+(u*uv.x+v*uv.y)*0.5)
	var mesh = MeshInstance3D.new()
	mesh.mesh = surface.commit()
	mesh.material_override = mat
	add_child(mesh)
	mesh.create_trimesh_collision()
	chunks[k] = mesh
