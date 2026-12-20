extends RefCounted

const Catalog := preload("res://src/core/brick_catalog.gd")
const Ink := preload("res://src/world/palette.gd")
const PICKS := [5,13,21,25,27,28,30,32,33,39]
const COLORS := [1,9,10,7,3,9,10,6,3,8]

static func valid(entry: Variant) -> bool:
	if not entry is Dictionary:
		return false
	for key: String in ["part_id","rotation","color_id"]:
		if not entry.get(key) is int:
			return false
	return entry.rotation>=0 and entry.rotation<24 and entry.color_id>0 and entry.color_id<Ink.COLORS.size() and not Catalog.get_part(entry.part_id).is_empty()

static func load_slots(saved: Array) -> Array[Dictionary]:
	var slots: Array[Dictionary] = []
	for i in 10:
		if i<saved.size() and valid(saved[i]):
			slots.append(saved[i].duplicate())
		else:
			slots.append({"part_id":PICKS[i],"color_id":COLORS[i],"rotation":0})
	return slots
