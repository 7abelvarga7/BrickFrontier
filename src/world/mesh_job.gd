extends RefCounted

const Profiles := preload("res://src/assets/bricks/profiles.gd")
const Grid := preload("res://src/core/grid.gd")
const Terrain := preload("res://src/world/terrain.gd")
const Ink := preload("res://src/world/palette.gd")

const Collider := preload("res://src/world/chunk_collider.gd")
const Generator := preload("res://src/world/planet_generator.gd")
var boxes: Array[AABB] = []
var page: Vector2i
var task_id := -1
var terrain: Terrain
var studs: Dictionary = {}
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
var _palette := Ink.linear()

func _init(key: Vector2i) -> void:
	page = key

# Called only by the owning worker. No nodes, rendering APIs or shared edits.
func run(snapshot: Dictionary, planet := 0, generation := 2) -> void:
	terrain = Generator.generate(planet,page,91371,snapshot,generation).terrain
	mesh_cells()
	boxes = Collider.dense(terrain)

func install_collision(parent: Node3D) -> void:
	parent.set_meta("boxes",boxes.size())
	Collider.install(parent,boxes)

func mesh_cells() -> void:
	var data := terrain.cells
	# Omit shaped cells from the greedy opaque pass, including the halo.
	# Restore their logical occupancy before collision and editing use it.
	var restore:=PackedByteArray()
	for i:int in terrain.profiles:
		restore.append(data[i])
		data[i]=0
	for y in terrain.top:
		for z in Grid.PAGE:
			var run := 0
			var top_color := 0
			var row := Terrain.index(0, y, z)
			for x in Grid.PAGE:
				var i := row + x
				var id := data[i]
				var lid := id if id and (y + 1 == terrain.top or data[i + Terrain.AREA] == 0) else 0
				if lid != top_color:
					if top_color:
						_top(run, x, y, z, top_color)
					run = x
					top_color = lid
				if not id:
					continue
				if data[i-1] and data[i+1] and data[i-Terrain.WIDTH] and data[i+Terrain.WIDTH] and (y==0 or data[i-Terrain.AREA]):
					continue
				# Do not emit any buried faces, including those across page borders.
				var p := Vector3(x, y * Grid.HEIGHT, z)
				var tint := _palette[id]
				if not data[i - 1]:
					_quad(p, Vector3.UP * Grid.HEIGHT, Vector3.BACK, Vector3.LEFT, tint)
				if not data[i + 1]:
					_quad(p + Vector3.RIGHT, Vector3.BACK, Vector3.UP * Grid.HEIGHT, Vector3.RIGHT, tint)
				if not data[i - Terrain.WIDTH]:
					_quad(p, Vector3.RIGHT, Vector3.UP * Grid.HEIGHT, Vector3.FORWARD, tint)
				if not data[i + Terrain.WIDTH]:
					_quad(p + Vector3.BACK, Vector3.UP * Grid.HEIGHT, Vector3.RIGHT, Vector3.BACK, tint)
				if y > 0 and not data[i - Terrain.AREA]:
					_quad(p, Vector3.BACK, Vector3.RIGHT, Vector3.DOWN, tint)
			if top_color:
				_top(run, Grid.PAGE, y, z, top_color)

	# Worker-local recipes avoid running the profile generator and sRGB
	# conversion for every identical blossom, reed or stone in a patch.
	var templates:Dictionary={}
	var cursor:=0
	for i:int in terrain.profiles:
		data[i]=restore[cursor]
		cursor+=1
		var x:=i%Terrain.WIDTH-1
		var z:=floori(float(i%Terrain.AREA)/Terrain.WIDTH)-1
		if x<0 or x>=Grid.PAGE or z<0 or z>=Grid.PAGE: continue
		var y:=floori(float(i)/Terrain.AREA)
		var center:=Vector3(x+0.5,(y+0.5)*Grid.HEIGHT,z+0.5)
		var key:=Vector2i(terrain.profiles[i],data[i])
		if not templates.has(key):
			var parts:Array=[]
			Profiles.emit(key.x,Vector3(1,Grid.HEIGHT,1),Ink.COLORS[key.y],0,
				func(local:Vector3,d:Vector3,c:Color)->void:parts.append([local,d,c.srgb_to_linear()]))
			templates[key]=parts
		var crosswise:=(hash(terrain.start+Vector2i(x,z))&1)==1
		for part:Array in templates[key]:
			var pos:Vector3=part[0]
			var size:Vector3=part[1]
			if crosswise:
				pos=Vector3(pos.z,pos.y,-pos.x)
				size=Vector3(size.z,size.y,size.x)
			_profile_box(center+pos-size*0.5,size,part[2])

func _profile_box(p:Vector3,d:Vector3,tint:Color)->void:
	var x:=Vector3.RIGHT*d.x
	var y:=Vector3.UP*d.y
	var z:=Vector3.BACK*d.z
	_quad(p,y,z,Vector3.LEFT,tint)
	_quad(p+x,z,y,Vector3.RIGHT,tint)
	_quad(p,x,y,Vector3.FORWARD,tint)
	_quad(p+z,y,x,Vector3.BACK,tint)
	_quad(p,z,x,Vector3.DOWN,tint)
	_quad(p+y,x,z,Vector3.UP,tint)

func _top(first: int, end: int, y: int, z: int, id: int) -> void:
	var level := (y + 1) * Grid.HEIGHT
	var tint := _palette[id]
	_quad(Vector3(first, level, z), Vector3.RIGHT * (end - first), Vector3.BACK, Vector3.UP, tint)
	for x in range(first, end):
		if not terrain.profiles.is_empty() and terrain.profiles.has(Terrain.index(x,y+1,z)): continue
		var global := terrain.start + Vector2i(x,z)
		if terrain.planet==0 and terrain.generation>=2 and global.y< -852 and global.y>= -980 and (absi(global.x-612)<28 or absi(global.x-1572)<28):
			continue
		if terrain.planet==0 and terrain.generation>=2 and ((global.x>=48 and global.x<1872 and absi(global.y)<852) or (global.x>=26 and global.x<48 and absi(global.y)<6)):
			continue
		if y == Terrain.GROUND-1 and global.x >= -5 and global.x < 5 and global.y >= -21 and global.y < 23:
			continue
		var key := Grid.chunk_at(terrain.start + Vector2i(x, z))
		if not studs.has(key):
			studs[key] = PackedFloat32Array()
		# MultiMesh's 3x4 row-major transform followed by linear RGBA.
		var buffer: PackedFloat32Array = studs[key]
		buffer.append_array(PackedFloat32Array([
			1, 0, 0, x + 0.5, 0, 1, 0, level, 0, 0, 1, z + 0.5,
			tint.r, tint.g, tint.b, 1
		]))

func _quad(p: Vector3, u: Vector3, v: Vector3, normal: Vector3, color: Color) -> void:
	var base := vertices.size()
	vertices.append(p)
	vertices.append(p + u)
	vertices.append(p + u + v)
	vertices.append(p + v)
	for j in 4:
		normals.append(normal)
		colors.append(color)
	indices.append(base)
	indices.append(base + 1)
	indices.append(base + 2)
	indices.append(base)
	indices.append(base + 2)
	indices.append(base + 3)

func make_mesh() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if not indices.is_empty():
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
