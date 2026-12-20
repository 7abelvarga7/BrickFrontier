extends SceneTree

const Mesher := preload("res://src/world/chunk_mesher.gd")
const Parts := preload("res://src/building/parts.gd")
const Grid := preload("res://src/core/grid.gd")
const Job := preload("res://src/world/mesh_job.gd")
const Terrain := preload("res://src/world/terrain.gd")
const Generator := preload("res://src/world/planet_generator.gd")
const Collider := preload("res://src/world/chunk_collider.gd")
const Foundations := preload("res://src/world/settlements/foundations.gd")

var checked := 0
var failed := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(value: bool, label: String) -> void:
	checked += 1
	if not value:
		push_error(label)
		failed += 1

func _sample(planet: int, page: Vector2i, generation: int = 2) -> Terrain:
	return Generator.generate(planet,page,91371,{},generation).terrain

func _run() -> void:
	for planet in 4:
		for pad in Foundations.pads(planet):
			for point: Vector2i in [pad.position,pad.get_center(),pad.end-Vector2i.ONE]:
				var area := _sample(planet,Grid.page_at(point))
				var ground := Vector3i(point.x,Terrain.GROUND-1,point.y)
				if planet==0 and point.x>=60: ground.y=area._height(point.x,point.y)-1
				_check(area.sample(ground)>0 and area.sample(ground+Vector3i.UP)==0,"level pad %s"%point)
		for p: Vector2i in [Vector2i(1,-2),Vector2i(-3,0),Vector2i(0,1),Vector2i(0,3)]:
			var page := _sample(planet,p)
			for delta: Vector2i in [Vector2i.RIGHT,Vector2i.DOWN]:
				var neighbor := _sample(planet,p+delta)
				var matches := true
				for y in maxi(page.top,neighbor.top):
					for i in Grid.PAGE:
						for edge: int in [Grid.PAGE-1,Grid.PAGE]:
							var offset := delta*edge+Vector2i(delta.y,delta.x)*i
							var c := Vector3i(page.start.x+offset.x,y,page.start.y+offset.y)
							if page.sample(c)!=neighbor.sample(c):
								matches = false
				_check(matches,"halo mismatch %d %s %s"%[planet,p,delta])
	var legacy := _sample(0,Vector2i(0,2),1)
	var fresh := _sample(0,Vector2i(0,2))
	_check(legacy.cells!=fresh.cells,"legacy generator retains original hill")
	var varied := false
	var plain := _sample(0,Vector2i(0,2))
	for row in range(0,Grid.PAGE-4,4):
		if plain.cells[Terrain.index(0,Terrain.GROUND,row)]!=plain.cells[Terrain.index(2,Terrain.GROUND,row)]:
			varied = true
	_check(varied,"two-stud relief")
	var occupied: Dictionary = {}
	for y in 12:
		for z in 6:
			for x in 9:
				occupied[Vector3i(x,y,z)] = true
	var boxes := Collider.merge(occupied)
	_check(boxes.size()==1 and boxes[0].size.is_equal_approx(Vector3(9,4.8,6)),"six hundred cells merge into one slab")
	var gap := Vector3i(3,3,3)
	occupied.erase(gap)
	boxes = Collider.merge(occupied)
	var volume := 0.0
	for box in boxes:
		volume += box.get_volume()
		_check(not box.has_point((Vector3(gap)+Vector3.ONE*0.5)*Grid.UNIT),"cavity preserved")
	_check(is_equal_approx(volume,occupied.size()*0.4),"merged volume")
	var job := Job.new(Vector2i.ZERO)
	job.run({},0,2)
	var group := Node3D.new()
	root.add_child(group)
	job.install_collision(group)
	var body := group.get_child(0) as StaticBody3D
	_check(body.get_shape_owners().size()==job.boxes.size(),"installed greedy body")
	var blocks: Array[Dictionary] = []
	for x in 3:
		for y in 3:
			for z in 3:
				blocks.append(Parts.make(Vector3i(x,33+y*3,z),0,0,Basis.IDENTITY,1))
	var batch := Mesher.compile({"page":Vector2i.ZERO,"parts":blocks})
	_check(batch.hidden==1 and batch.boxes.size()==1,"only the center brick is buried, full solid retained")
	var region := Mesher.install(batch,group)
	_check(region.get_meta("batches")==1 and region.get_meta("boxes")==1,"one repeated-ID batch")
	region.free()
	var arch := Parts.make(Vector3i(-26,33,23),6,7,Basis.IDENTITY,8)
	var door := Parts.make(Vector3i(-30,33,18),9,7,Basis.IDENTITY,4)
	door.open = true
	var entrance := Mesher.compile({"page":Vector2i.LEFT,"parts":[arch,door]})
	_check(entrance.boxes.size()==3,"open door and vaulted passage keep walkable air")
	region = Mesher.install(entrance,group)
	_check(region.get_meta("batches")==2,"arch and swinging door have distinct meshes")
	region.free()
	group.free()
	print("Planet survey: %d checks, %d failed, %d terrain boxes in spawn page"%[checked,failed,job.boxes.size()])
	quit(int(failed!=0))
