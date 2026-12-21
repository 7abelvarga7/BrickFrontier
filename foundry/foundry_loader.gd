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
		lots.append({"id":buildings[rng.randi_range(0,buildings.size()-1)],"radius":stamp.radius,"at":Vector3(point.x,stamp.height,point.y)})
		var ring:=PackedVector3Array()
		for j in 17:
			var v:Vector2=point+Vector2.from_angle(TAU*j/16)*stamp.radius*0.7
			ring.append(Vector3(v.x,stamp.height,v.y))
		edges.append_array(Edges.segments(ring,0.3,0.18))
	var side:=maxi(1,ceili(size/4.0))
	var tiles:=Solver.new().solve(Vector2i.ONE*side,recipe.get("tiles",[]),rng.randi())
	return {"origin":origin,"theme":recipe.theme,"biome":recipe.biome,"heights":heights,"flora":flora,"lots":lots,"edges":edges,"tiles":tiles,"tile_side":side}

# Convert a reserved recipe pad to a catalog-compatible hero. Pass a preloaded
# ThemePack so a worker never needs to touch the resource loader or scene tree.
const Kit:=preload("res://foundry/building_kit.gd")
const Pack:=preload("res://foundry/theme_pack.gd")
const Mutator:=preload("res://foundry/variant_mutator.gd")
const ROOF_ALIAS:={"slate":"mansard","lookout":"crenellated","parapet":"flat",
	"hangar":"sawtooth","beacon":"airlock","terrace":"flat","setback":"flat",
	"lantern":"dome","helipad":"flat"}

func lot_spec(lot:Dictionary,theme:Pack)->Dictionary:
	if theme==null or str(theme.id)!=recipe.get("theme","") or not theme.complete():return {}
	if not lot.get("at") is Vector3 or not lot.get("id") is String:return {}
	var point:Vector3=lot.at
	var radius:=float(lot.get("radius",0))
	if not point.is_finite() or not is_finite(radius) or radius<10:return {}
	var site:=Vector2i(floori(point.x),floori(point.z))
	var token:=Random.seed_for(int(recipe.seed),site.x,lot.id,str(site.y))
	var kind:String=lot.id
	var rule:String=theme.roof_rules[posmod(token,theme.roof_rules.size())]
	var roof:String=ROOF_ALIAS.get(rule,rule)
	var housing:=kind in ["cottage","inn","keep","habitat","research_post","ruin"]
	if kind=="keep":roof="crenellated"
	if kind=="research_post":roof="dome"
	var colors:=[theme.wall(0,token),"ffe7bf",theme.wall(0,token+1)]
	var hero:=Mutator.mutate({"id":kind,"title":kind.capitalize(),"style":kind,
		"floors":2+posmod(token,3),"roof":roof,"palette":colors,
		"storefront":not housing,"sign":kind.replace("_"," ").to_upper()},site,0)
	hero.roof=roof
	hero.wing=false
	hero.attachment=0
	# Leave room inside the circular site for steps and roof overhangs.
	var span:=minf(32.0,floorf(radius*1.35)-3.0)
	hero.size=Vector3(span,5*hero.floors,span)
	return hero

func emit_lot(p:RefCounted,lot:Dictionary,theme:Pack,origin:=Vector3.ZERO)->bool:
	var hero:=lot_spec(lot,theme)
	if hero.is_empty():return false
	var center:Vector3=lot.at-origin-Vector3.UP*p.rise
	var size:Vector3=hero.size
	var footprint:=AABB(center-Vector3(size.x*0.5,0,size.z*0.5),size).grow(2.4)
	if not p.nav.clear(footprint):return false
	p.nav.reserve("building",footprint)
	hero.center=center
	p.meta.heroes.append(hero)
	var first:int=p.lights.size()
	Kit.build(p,hero,center,size)
	for i in range(first,p.lights.size()):p.lights[i].y+=p.rise
	return true
