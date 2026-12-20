extends RefCounted

const Terrain := preload("res://src/world/terrain.gd")
const Grid := preload("res://src/core/grid.gd")

# Grid.base is the sole boundary between integer plate edits and the packed
# three-plate layer representation. Preserve complete cavities (including air).
static func generate(planet: int, page: Vector2i, seed: int, edits: Dictionary, generation := 2) -> Dictionary:
	var terrain := Terrain.new(page)
	terrain.planet = planet
	terrain.generation = generation
	terrain.set_seed(seed)
	terrain.generate(edits)
	return {"planet":planet,"page":page,"generation":generation,"terrain":terrain,"revision":0}
