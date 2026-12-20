extends SceneTree

const Parcel:=preload("res://src/world/parcel.gd")
const Street:=preload("res://world/street_collection.gd")
var failures:=0

func check(ok:bool,label:String)->void:
	if not ok:
		failures+=1
		push_error(label)

func _initialize()->void:
	var seen:Dictionary={}
	for id:String in Street.MODELS:
		var probe:=Parcel.new(Vector2i.ZERO,0)
		Street._assemble(probe,id,Vector3.ZERO,Basis.IDENTITY)
		var geometry:Array=[]
		var anchored:Array[AABB]=[]
		var pending:Array[AABB]=[]
		var bricks:Array=probe.batches.brick
		for i in range(0,bricks.size(),2):
			var t:Transform3D=bricks[i]
			var box:=t*AABB(-Vector3.ONE/2,Vector3.ONE)
			geometry.append(box)
			if absf(box.position.y)<0.001: anchored.append(box)
			else: pending.append(box)
		# Compare geometry independent of finish and declaration order.
		geometry.sort_custom(func(a:AABB,b:AABB)->bool:return str(a)<str(b))
		check(not seen.has(geometry),"Repeated geometry "+id)
		seen[geometry]=id
		for root:AABB in anchored:
			for j in range(pending.size()-1,-1,-1):
				if root.grow(0.001).intersects(pending[j]):
					anchored.append(pending.pop_at(j))
		check(pending.is_empty(),"Disconnected assembly "+id)
	check(seen.size()>=100,"Collection size")
	var buildings:Dictionary={}
	var lakes:=0
	var counts:Dictionary={}
	var total:=0
	for x in 15:
		for z in 14:
			var p:=Parcel.new(Vector2i(x,z),0)
			if p.meta.use not in ["lot","park"]: continue
			p.build()
			for hero:Dictionary in p.meta.heroes: buildings[hero.id]=true
			if p.nav.bands.has("lake"): lakes+=1
			var groups:Dictionary={}
			for tag:Array in p.tags.get("brick",[]):
				var key:String=tag[0]
				if not key.begins_with("street/") or groups.has(key): continue
				groups[key]=true
				var name_id:=key.get_slice("/",1)
				counts[name_id]=counts.get(name_id,0)+1
				total+=1
	check(lakes>=3,"Park lakes")
	for id:String in ["town_hall","octan_headquarters","octan_east","octan_west"]:
		check(buildings.has(id),"Missing landmark "+id)
	for district:int in [2,3]:
		for spec:Dictionary in preload("res://data/hero_blueprints/neighborhood.gd").houses(district):
			check(buildings.has(spec.id),"Missing house "+spec.id)
	for id:String in Street.MODELS:check(counts.has(id),"Absent "+id)
	print("Street models ",counts.size()," placements ",total," park lakes ",lakes," failures ",failures)
	quit(int(failures>0))
