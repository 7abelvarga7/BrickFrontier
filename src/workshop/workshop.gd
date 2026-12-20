extends RefCounted
const Catalog := preload("res://src/core/brick_catalog.gd")
const Coords := preload("res://src/core/grid_coords.gd")
const Pick := preload("res://src/workshop/picking.gd")
const Parts := preload("res://src/building/parts.gd")

static func mirrored(item: Dictionary) -> Dictionary:
	var other := item.duplicate(true)
	other.pos.x *= -1
	var reflection := Basis.from_scale(Vector3(-1,1,1))
	if other.has("brick"):
		var part: Dictionary = other.brick
		other.brick = Parts.make(Vector3i.ZERO,part.kind,part.size,reflection*part.turn*reflection,part.color)
	else:
		other.turn = reflection*other.get("turn",Basis.IDENTITY)*reflection
		other.rotation = Coords.rotation(other.turn)
	return other

static func id_for(item: Dictionary) -> int:
	if item.has("brick"):
		return Catalog.legacy_id(item.brick.kind,item.brick.size)
	return Catalog.module_id(item.type)

static func mount(item: Dictionary, at: Vector3i) -> void:
	item.part_id = id_for(item)
	item.at = at
	item.pos = Coords.to_world(at)+Pick.size(item)*0.5
