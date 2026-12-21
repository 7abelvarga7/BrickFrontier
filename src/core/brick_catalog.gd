extends RefCounted

# Stable wire IDs. Asset and legacy adapters depend on this data, never vice versa.
const WORLD := 1
const VEHICLE := 2
const STUDS := 4
const CLEAR := 8
const EMISSIVE := 16
const MOVING := 32
const DEFAULT_ID := 5
const CATEGORIES := ["Basic", "Shaped", "Architecture", "Nature", "Detail", "Mechanics", "Flight", "Marine"]
const SIZES := [Vector2i(1,1),Vector2i(1,2),Vector2i(1,3),Vector2i(1,4),Vector2i(2,2),Vector2i(2,3),Vector2i(2,4),Vector2i(4,4)]
const KINDS := [
	"Brick","Plate","Tile","Slope","Inverted slope","Wedge","Arch","Pillar","Fence","Door","Window","Light","Glass","Crystal","Masonry","Grille","Fluted post","Bloom","Ribbed panel","Axle brick",
	"Corner","Stairs","Cylinder","Cone","Ladder","Pipe","Elbow","Vent","Grass tuft","Rock","Leaf spray","Blossom branch","Crate","Rail","Cargo pallet","Banner","Baluster","Nozzle"
]
const MODULES := ["Frame","Seat","Drive","Steer","Spring","Lamp","Boost","Wing","Tail","Prop","Jet","Gear","Hull","Rudder","Screw","Lift","Gyro","Core","Leg","Rotor","Cockpit","Wheel","Cargo","Coupler","Pontoon"]
const MASS := [9,3,4,3,2,1,2,3,2,3,5,2,6,2,3,6,2,4,3,5,4,3,12,2,4]
const HEIGHTS := [3,1,1,3,3,3,12,9,5,10,6,2,3,6,3,1,6,3,3,3]
const SPECIAL := [
	Vector3i(2,3,2),Vector3i(2,3,3),Vector3i(1,3,1),Vector3i(1,3,1),
	Vector3i(2,9,1),Vector3i(1,3,1),Vector3i(2,3,2),Vector3i(2,1,2),
	Vector3i(1,2,1),Vector3i(2,3,2),Vector3i(2,1,2),Vector3i(3,3,1),
	Vector3i(2,5,2),Vector3i(2,1,4),Vector3i(4,1,2),Vector3i(2,6,1),Vector3i(1,3,1),Vector3i(1,1,1),
	# Mechanical envelopes include moving wheel and rotor sweeps.
	Vector3i(3,3,5),Vector3i(3,4,3),Vector3i(1,5,2),Vector3i(1,5,2),Vector3i(1,2,1),
	Vector3i(3,2,1),Vector3i(2,3,2),Vector3i(5,2,2),Vector3i(1,5,2),Vector3i(4,9,2),
	Vector3i(2,3,2),Vector3i(1,3,2),Vector3i(2,4,7),Vector3i(1,5,2),Vector3i(2,4,2),
	Vector3i(2,4,2),Vector3i(2,3,2),Vector3i(2,3,2),Vector3i(1,3,2),Vector3i(9,3,9),
	Vector3i(3,4,3),Vector3i(1,5,2),Vector3i(2,5,2),Vector3i(1,1,2),Vector3i(2,3,6)
]

# Keep the old 1–84 and 1024–1159 IDs intact. New profiles use eight
# consecutive footprints; append only, since saves reference these indices.
const FAMILY_BASE := 2000
const FAMILY_KIND := 63
const FAMILIES := [
	"Cornice","Dentil","Pilaster","Quoin","Shutter","Fanlight","Balcony","Canopy",
	"Reeds","Fern","Daisy","Poppy","Fungus","Shale","Quartz","Succulent",
	"Intake","Tread","Radiator","Bumper","Skylight","Heat sink","Tool rack","Crate lid"
]
const COURSES := [3,3,6,6,6,3,3,3,3,3,3,3,3,3,3,3,2,1,3,2,2,2,3,1]
const STUDDED := [0,1,2,3,5,16,18,22]

static func legacy_id(kind:int,size:int) -> int:
	if kind<0 or kind>=FAMILY_KIND+FAMILIES.size() or size<0 or size>7:
		return -1
	if kind>=FAMILY_KIND:
		return FAMILY_BASE+(kind-FAMILY_KIND)*8+size
	if kind<3:
		return 1+8*kind+size
	return 22+kind if kind>=20 or size==4 else 1000+8*kind+size

static func module_id(key:String) -> int:
	var i := MODULES.find(key)
	return 60+i if i>=0 else -1

static func _category(id:int) -> int:
	if id>=FAMILY_BASE: return 2+((id-FAMILY_BASE)>>6)
	if id<=24: return 0
	if id<=27 or (id>=42 and id<=45): return 1
	if id==35 or id==39 or (id>=50 and id<=53): return 3
	if id<=38: return 2
	if id<60: return 4
	if id<67 or (id>=80 and id<=83): return 5
	if id in [72,73,74,84]: return 7
	return 6

static func ids(category:int=-1) -> PackedInt32Array:
	var result := PackedInt32Array()
	for id in range(1,85):
		if category==-1 or _category(id)==category:
			result.append(id)
	for id in range(FAMILY_BASE,FAMILY_BASE+FAMILIES.size()*8):
		if category==-1 or _category(id)==category:
			result.append(id)
	return result

static func get_part(part_id:int) -> Dictionary:
	var kind := part_id-22
	var size := 4
	if part_id>=FAMILY_BASE and part_id<FAMILY_BASE+FAMILIES.size()*8:
		var profile := (part_id-FAMILY_BASE)>>3
		size = (part_id-FAMILY_BASE)&7
		var base:Vector2i = SIZES[size]
		var volume := base.x*base.y*int(COURSES[profile])
		var item := {"id":part_id,"label":"%s %d×%d"%[FAMILIES[profile],base.x,base.y],
			"category":_category(part_id),"extent":Vector3i(base.x,COURSES[profile],base.y),
			"kind":FAMILY_KIND+profile,"size":size,"module":"","mass":volume*0.144,
			"flags":WORLD|VEHICLE|(STUDS if profile in STUDDED else 0)}
		item.make_read_only()
		return item
	if part_id>=1024 and part_id<1160:
		kind = (part_id-1000)>>3
		size = (part_id-1000)%8
		if size==4: part_id = kind+22
	elif part_id<1 or part_id>84:
		return {}
	elif part_id<=24:
		kind = (part_id-1)>>3
		size = (part_id-1)%8
	var id := part_id if part_id<=84 else kind+22
	var module: String = MODULES[id-60] if id>=60 else ""
	var label: String = module if id>=60 else KINDS[kind]
	var extent: Vector3i
	if id>=42:
		extent = SPECIAL[id-42]
	else:
		var span: Vector2i = SIZES[size]
		extent = Vector3i(span.x,HEIGHTS[kind],span.y)
		if kind in [6,8,9,10]:
			extent.x = maxi(3 if kind==6 else 2,extent.x)
			extent.z = 1
		if id<=24 or size!=4:
			label += " %d×%d"%[span.x,span.y]
	var flags := WORLD|VEHICLE
	if id<=16 or id in [28,29,30,31,32,36,38,40,41,42,44,54,56,60,67,72,82]:
		flags |= STUDS
	if id in [32,34,80]: flags |= CLEAR
	if id in [33,35,65,66,70,75,77]: flags |= EMISSIVE
	if id in [31,62,63,64,69,71,73,74,79,81]: flags |= MOVING
	var mass := float(MASS[id-60]) if id>=60 else extent.x*extent.y*extent.z*0.216
	var record := {"id":part_id,"label":label,"category":_category(id),"extent":extent,"kind":kind,"size":size,"module":module,"mass":mass,"flags":flags}
	record.make_read_only()
	return record
