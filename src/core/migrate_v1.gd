extends RefCounted

# The binary envelope and runtime fields stay readable by existing adapters.
# Canonical metadata is derived on a private copy, never by mutating a live build.
const Catalog := preload("res://src/core/brick_catalog.gd")
const Coords := preload("res://src/core/grid_coords.gd")
const VERSION := 2

static func _part(item:Dictionary) -> bool:
	if not item.has("kind"):
		return not Catalog.get_part(item.get("part_id",-1)).is_empty()
	var id := Catalog.legacy_id(item.kind,item.size)
	if id<1: return false
	var orientation := Coords.rotation(item.get("turn",Basis.IDENTITY))
	if orientation<0: return false
	item.part_id = id
	item.rotation = orientation
	item.color_id = item.get("color",1)
	return true

static func _uids(items:Array) -> bool:
	var reserved := {}
	for item:Variant in items:
		if not item is Dictionary: return false
		if item.get("uid",0)>0:
			reserved[item.uid] = true
	var next := 1
	var seen := {}
	for item:Dictionary in items:
		var uid:int = item.get("uid",0)
		if uid<=0 or seen.has(uid):
			while reserved.has(next):
				next += 1
			uid = next
			item.uid = uid
			next += 1
		seen[uid] = true
	return true

static func _plan(items:Array) -> bool:
	if not _uids(items): return false
	for item:Dictionary in items:
		if not item.has("pos"):
			if Catalog.get_part(item.get("part_id",-1)).is_empty(): return false
			continue
		var dims:Vector3
		if item.has("brick"):
			var brick:Dictionary = item.brick
			if not _part(brick): return false
			item.part_id = brick.part_id
			item.color_id = brick.color_id
			item.rotation = brick.rotation
			dims = brick.dims
		else:
			var id := Catalog.module_id(item.get("type",""))
			if id<1: return false
			item.part_id = id
			item.color_id = item.get("color_id",9)
			item.rotation = Coords.rotation(item.turn) if item.has("turn") else item.get("rotation",0)
			if item.rotation<0 or item.rotation>=24: return false
			dims = Coords.to_world(Catalog.get_part(id).extent)
		var lower:Vector3 = item.pos-(Coords.basis(item.rotation)*dims).abs()*0.5
		if not lower.is_finite(): return false
		item.at = Vector3i((lower/Coords.UNIT).round())
		var offset := lower-Coords.to_world(item.at)
		var properties:Dictionary = item.get("state",{})
		if offset.is_zero_approx():
			properties.erase("legacy_offset")
		else:
			properties.legacy_offset = [offset.x,offset.y,offset.z]
		item.state = properties
	return true

static func _convert(state:Dictionary, profile:int) -> Dictionary:
	if not state.get("worlds") is Dictionary: return {}
	var copy := state.duplicate(true)
	for world:Dictionary in copy.worlds.values():
		world.generation = world.get("generation",profile)
		var plates:Dictionary = {}
		var edits:Dictionary = world.get("edits",{})
		for key:Vector3i in edits:
			for layer in 3:
				plates[Vector3i(key.x,key.y*3+layer,key.z)] = edits[key]
		# Explicit individual plate edits win over old column data.
		plates.merge(world.get("plate_edits",{}),true)
		world.plate_edits = plates
		var parts:Dictionary = world.get("parts",{})
		var keys := parts.keys()
		keys.sort()
		var items:Array = []
		for key:Vector3i in keys:
			var part:Dictionary = parts[key]
			if not _part(part): return {}
			items.append(part)
		if not _uids(items): return {}
	var clip:Array = copy.get("blueprint",[])
	if not _uids(clip): return {}
	for part:Dictionary in clip:
		if not _part(part): return {}
	for plan:Array in copy.get("plans",[]):
		if not _plan(plan): return {}
	var parked:Dictionary = copy.get("garage",{}).get("parked",{})
	for plan:Array in parked.values():
		if not _plan(plan): return {}
	if copy.has("vehicle") and not _plan(copy.vehicle.design): return {}
	copy.schema_version = VERSION
	return copy

static func upgrade(state:Dictionary) -> Dictionary:
	match state.get("schema_version",1):
		1: return _convert(state,1)
		VERSION: return state
	return {}

static func pack(state:Dictionary) -> Dictionary:
	if state.get("schema_version",VERSION)!=VERSION: return {}
	return _convert(state,2)
