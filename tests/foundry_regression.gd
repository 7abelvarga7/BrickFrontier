extends RefCounted

const Delta:=preload("res://foundry/contracts/world_delta.gd")
const Graph:=preload("res://foundry/contracts/structural_graph.gd")
const Nav:=preload("res://foundry/contracts/nav_clearance.gd")
const Rng:=preload("res://foundry/contracts/det_rng.gd")
const Ray:=preload("res://src/building/ray.gd")
const Events:=preload("res://foundry/contracts/world_events.gd")
const Recipe:=preload("res://foundry/contracts/world_recipe.gd")

static func run(check:Callable)->void:
	var d:=Delta.new()
	d.chunk(Vector2i.ONE).removed_cells["arch"]=true
	var copy:=Delta.new()
	copy.load_data(JSON.parse_string(JSON.stringify(d.save_data())))
	check.call(copy.chunk(Vector2i.ONE).removed_cells.has("arch"),"delta roundtrip")
	copy.load_data({})
	check.call(copy.chunks.is_empty(),"legacy delta")
	var graph:=Graph.new()
	for id:String in ["a","b"]: graph.add(id,AABB(Vector3.ZERO,Vector3.ONE),1,id=="a",true,4,"brick")
	graph.link("a","b")
	graph.remove("a")
	check.call(graph.nodes.b.neighbors.is_empty(),"detach graph")
	var nav:=Nav.new()
	nav.reserve("curb",AABB(Vector3.ZERO,Vector3.ONE))
	check.call(not nav.clear(AABB(Vector3.ONE*0.5,Vector3.ONE)),"exclude curb")
	check.call(Rng.stream(3,4,"lot","roof").randi()==Rng.stream(3,4,"lot","roof").randi(),"stable stream")
	var hit:=Ray.cast(Vector3(1,.2,.3),Vector3.RIGHT,2,func(_cell:Vector3i)->int: return 255,true)
	check.call(hit!=null and hit.normal==Vector3i.LEFT,"boundary normal")
	for axis in 3:
		for sign_value:int in [-1,1]:
			var dir:=Vector3.ZERO
			dir[axis]=sign_value
			var start:=Vector3(.3,.2,.3)
			start[axis]=0.0
			var contact:=Ray.cast(start,dir,2,func(_cell:Vector3i)->int: return 255,true)
			check.call(contact!=null and contact.normal==-Vector3i(dir),"flush placement axis %d/%d"%[axis,sign_value])
	_collapse(check)
	_archive(check)

static func _collapse(check:Callable)->void:
	var g:=Graph.new()
	for i in 4099:
		g.add(str(i),AABB(Vector3.UP*i,Vector3.ONE),1,i==0,true,5000,"brick")
		if i>0: g.link(str(i-1),str(i))
	var solver:=preload("res://foundry/collapse_solver.gd").new()
	solver.begin(g,"1")
	var frames:=1
	while not solver.advance() and frames<8:
		check.call(solver.visits<=2048,"bounded BFS")
		frames+=1
	check.call(frames==3 and solver.islands.size()==1 and solver.islands[0].size()==4097,"collapse flood")
	var columns:=Graph.new()
	for id:String in ["root","roof","side"]:
		columns.add(id,AABB(Vector3.ZERO,Vector3.ONE),3,id=="root",id=="root",5,"brick")
	columns.link("root","roof")
	columns.link("roof","side")
	solver.begin(columns,"side")
	check.call(solver.advance() and solver.islands.is_empty() and solver.stress.get("root",0)>1,"column overload")

static func _archive(check:Callable)->void:
	const Archive:=preload("res://src/core/archive.gd")
	var slot:="delta_test_%s"%Time.get_ticks_usec()
	var d:=Delta.new()
	d.chunk(Vector2i(-1,4)).painted_cells["shop"]=Color.RED
	var state:={"schema_version":2,"city_delta":d.save_data()}
	check.call(Archive.write(state,slot) and Archive.write({},slot),"archive rotate")
	var copy:=Delta.new()
	copy.load_data(Archive.read(slot).get("city_delta",{}))
	check.call(copy.chunk(Vector2i(-1,4)).painted_cells.get("shop")==Color.RED,"recover painted backup")
	for suffix:String in [".sav",".bak"]: DirAccess.remove_absolute(Archive.ROOT+slot+suffix)

static func snap(builder:Node,check:Callable)->void:
	var previous:Array=[builder.target,builder.kind,builder.size_id]
	builder.target=Ray.Hit.new()
	builder.target.cell=Vector3i(0,35,0)
	builder.kind=0
	builder.size_id=4
	var extent:=Vector3i(2,3,2)
	for axis in 3:
		for direction:int in [-1,1]:
			var normal:=Vector3i.ZERO
			normal[axis]=direction
			builder.target.normal=normal
			var anchor:Vector3i=builder._anchor(extent)
			var flush:int=anchor[axis]+extent[axis] if direction<0 else anchor[axis]-1
			check.call(flush==builder.target.cell[axis],"flush brick "+str(normal))
	builder.kind=17
	builder.target.normal=Vector3i.UP
	check.call(builder._anchor(Vector3i(2,1,2)).y==36,"bloom on top")
	builder.target=previous[0]
	builder.kind=previous[1]
	builder.size_id=previous[2]
