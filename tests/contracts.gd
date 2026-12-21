extends SceneTree

const Catalog := preload("res://src/core/brick_catalog.gd")
const Schema := preload("res://src/core/blueprint_schema.gd")
const Coords := preload("res://src/core/grid_coords.gd")
const Migration := preload("res://src/core/migrate_v1.gd")
const Manifest := preload("res://src/core/planet_manifest.gd")
const Bus := preload("res://src/core/event_bus.gd")

const Sites := preload("res://src/world/settlements/generator.gd")
const Design := preload("res://src/vehicles/design.gd")
const Parts := preload("res://src/building/parts.gd")

var checked := 0
var failures := 0

func check(result:bool,label:String) -> void:
	checked += 1
	if not result:
		failures += 1
		push_error(label)

func _initialize() -> void:
	var all := Catalog.ids()
	check(all.size()==276,"276 stable IDs")
	for id:int in all:
		var record := Catalog.get_part(id)
		check(record.id==id and record.extent.x>0 and record.extent.y>0 and record.extent.z>0 and record.mass>0 and record.is_read_only(),"immutable part %d"%id)
		check(id in Catalog.ids(record.category),"category %d"%id)
	for kind in 20:
		for size in 8:
			var p := Catalog.get_part(Catalog.legacy_id(kind,size))
			check(p.kind==kind and p.size==size,"legacy shape %d / %d"%[kind,size])
	for i in 24:
		var turn := Coords.basis(i)
		check(turn.determinant()==1.0 and Coords.rotation(turn)==i,"orientation %d"%i)
	check(Coords.terrain_origin(Vector3i(-3,-1,5))==Vector3i(-4,-1,4),"negative terrain alignment")
	check(Coords.to_cell(Coords.to_world(Vector3i(-1,33,-7)))==Vector3i(-1,33,-7),"surface round trip")
	for i in 4:
		check(Manifest.planet(i).hub.y==33,"port anchor")
	var doc := {"version":2,"kind":"structure","id":"port.step","planet":0,"origin":[-8,33,40],"parts":[{"uid":1,"part_id":5,"color_id":9,"at":[0,0,0],"rotation":0,"state":{}}],"sockets":[{"name":"path","at":[0,0,2],"normal":[0,0,1]}],"landmark_protected":false}
	check(Schema.decode(Schema.encode(doc))==doc,"JSON round trip")
	doc.parts.append(doc.parts.front())
	check(not Schema.validate(doc).is_empty(),"reject duplicate UIDs")
	doc.parts.pop_back()
	doc.parts[0].at[2] = 0.1
	check(Schema.encode(doc)=="","reject fractional anchors")
	var pos := Vector3(1.55,-0.37,1.45)
	var block := {"kind":0,"size":7,"at":Vector3i.ZERO,"turn":Basis.IDENTITY,"color":1,"dims":Vector3(4,1.2,4)}
	var plan := [{"type":"Drive","pos":pos},{"brick":block,"pos":Vector3(2,0.6,2)}]
	var legacy := {"worlds":{0:{"edits":{Vector3i(-3,4,0):0},"parts":{Vector3i.ZERO:block}}},"plans":[plan],"garage":{"parked":{1:plan}},"vehicle":{"design":plan},"blueprint":[block]}
	var current := Migration.upgrade(legacy)
	check(current.schema_version==2 and Migration.upgrade(current)==current,"idempotent save conversion")
	check(not legacy.has("schema_version") and not block.has("part_id"),"input preserved")
	check(current.worlds[0].generation==1 and current.worlds[0].plate_edits.size()==3 and current.worlds[0].plate_edits[Vector3i(-3,14,0)]==0,"legacy air edit")
	check(current.vehicle.design[1].part_id==8 and current.blueprint[0].part_id==8,"retain authored 4×4")
	var mount:Dictionary = current.garage.parked[1][0]
	var offset:Array = mount.state.legacy_offset
	var exact := Coords.to_world(mount.at)+Coords.to_world(Catalog.get_part(mount.part_id).extent)*0.5+Vector3(offset[0],offset[1],offset[2])
	check(exact.is_equal_approx(pos) and mount.pos==pos,"legacy vehicle anchors")
	check(Migration.pack(legacy).worlds[0].generation==2,"new profile")
	check(Migration.upgrade({"schema_version":3}).is_empty(),"reject future saves")
	_site_contracts()
	_full_archive()
	print("Core contracts: %d checks, %d failures"%[checked,failures])
	quit(1 if failures else 0)

func _site_contracts() -> void:
	var landmarks := 0
	var towns := 0
	for planet in 4:
		var manifest := Manifest.planet(planet)
		for site:Dictionary in Sites.plan(planet,manifest.seed):
			check(site.id in manifest.sites,"manifest contains "+site.id)
			var issues := Schema.validate(site)
			check(issues.is_empty(),"%s %s"%[site.id,issues.slice(0,3)])
			var wire := Schema.encode(site)
			var loaded := Schema.decode(wire)
			check(not loaded.is_empty() and Schema.encode(loaded)==wire,"canonical JSON round trip "+site.id)
			if site.kind=="landmark":
				landmarks += 1
				var ids := {}
				for entry:Dictionary in site.parts:
					var item := Catalog.get_part(entry.part_id)
					var canonical:int = item.kind+22 if item.kind>=3 else item.id
					ids[canonical] = true
				check(site.landmark_protected and site.planet==0,"default protected Terra site")
				check(Rect2i(site.pad[0],site.pad[1],site.pad[2],site.pad[3])==Manifest.TERRACE,"reserved footprint")
				check(ids.size()>=40,"40 canonical IDs")
				print("%s schema: %d parts, %d canonical IDs"%[site.id,site.parts.size(),ids.size()])
			else:
				towns += 1
	check(landmarks==0 and towns>=5,"legacy flagship retired, towns retained")

func _full_archive() -> void:
	var plans:Array = []
	var parked:Dictionary = {}
	for i in 5:
		plans.append(Design.starter(i))
		for k in 2:
			parked[i*3+k] = Design.starter(i)
	var builds := {}
	for kind in 20:
		for size in 8:
			var at := Vector3i(kind*10,33,size*10)
			var old_part := Parts.make(at,kind,size,Basis.IDENTITY,1)
			old_part.erase("part_id")
			builds[at] = old_part
	var old := {"worlds":{0:{"parts":builds},1:{"parts":builds},2:{"parts":builds},3:{"parts":builds}},"garage":{"parked":parked},"plans":plans,"vehicle":{"design":plans[0]}}
	var current := Migration.upgrade(old)
	var restored:Dictionary = bytes_to_var(var_to_bytes(Migration.pack(current)))
	check(Migration.upgrade(restored)==current,"four worlds and fifteen bays survive binary round trip")
	for i in 5:
		check(Design.stats(plans[i])==Design.stats(restored.plans[i]),"vehicle physics retained %d"%i)
	for world:Dictionary in restored.worlds.values():
		var seen := {}
		for key:Vector3i in world.parts:
			var block:Dictionary = world.parts[key]
			seen[block.uid] = true
			check(block.at==key and block.part_id==Catalog.legacy_id(block.kind,block.size),"preserved orientation and ID at %s"%key)
		check(seen.size()==160,"stable unique old part IDs")
