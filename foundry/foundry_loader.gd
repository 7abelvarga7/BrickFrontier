class_name FoundryLoader
extends RefCounted

const Recipe:=preload("res://foundry/contracts/world_recipe.gd")
const Field:=preload("res://foundry/terrain_field.gd")
const Edges:=preload("res://foundry/edge_builder.gd")
const Solver:=preload("res://foundry/wfc_solver.gd")
const Random:=preload("res://foundry/contracts/det_rng.gd")

var recipe:Dictionary
var field:Field

func _init(data:Dictionary={})->void:
	recipe=data.duplicate(true)
	field=Field.new(int(recipe.get("seed",0)),recipe.get("stamps",[]))

static func read(path:String)->FoundryLoader:
	var data:=Recipe.read(path)
	return null if data.is_empty() else new(data)

# The shared last row and column make edges identical in adjacent chunks.
func chunk(index:Vector2i,size:int=12)->Dictionary:
	if recipe.is_empty() or size<1: return {}
	var origin:=index*size
	var heights:=PackedFloat32Array()
	var flora:Array=[]
	var lots:Array=[]
	var edges:Array=[]
	var rng:=Random.stream(int(recipe.seed),index.x,recipe.id,str(index.y))
	var plants:Array=recipe.get("flora",[])
	var buildings:Array=recipe.get("lots",[])
	for z in size+1:
		for x in size+1:
			var point:=origin+Vector2i(x,z)
			var y:=field.height(point.x,point.y)
			heights.append(y)
			if x<size and z<size and not plants.is_empty() and rng.randf()<0.035:
				flora.append({"id":plants[rng.randi_range(0,plants.size()-1)],"at":Vector3(point.x,y,point.y)})
	for stamp:Dictionary in recipe.stamps:
		if stamp.kind!="flatten_pad" or buildings.is_empty(): continue
		var point:=Vector2(stamp.x,stamp.z)
		if not Rect2(Vector2(origin),Vector2.ONE*size).has_point(point): continue
		lots.append({"id":buildings[rng.randi_range(0,buildings.size()-1)],"at":Vector3(point.x,stamp.height,point.y)})
		var ring:=PackedVector3Array()
		for j in 17:
			var v:Vector2=point+Vector2.from_angle(TAU*j/16)*stamp.radius*0.7
			ring.append(Vector3(v.x,stamp.height,v.y))
		edges.append_array(Edges.segments(ring,0.3,0.18))
	var side:=maxi(1,ceili(size/4.0))
	var tiles:=Solver.new().solve(Vector2i.ONE*side,recipe.get("tiles",[]),rng.randi())
	return {"origin":origin,"theme":recipe.theme,"biome":recipe.biome,"heights":heights,"flora":flora,"lots":lots,"edges":edges,"tiles":tiles,"tile_side":side}
