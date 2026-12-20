extends RefCounted
const Site := preload("res://src/world/settlements/site.gd")
const Pads := preload("res://src/world/settlements/foundations.gd")
const Roads := preload("res://src/world/settlements/roads.gd")
const Plinth := preload("plinth_and_stairs.gd")
const Hall := preload("grand_hall_and_wings.gd")
const Dome := preload("dome_and_spires.gd")
const Interior := preload("interior_hall.gd")
const Water := preload("garden_grounds_and_water.gd")
const Gardens := preload("garden_structures_and_flora.gd")

static func build(world_seed: int) -> Dictionary:
	var b := Site.new("Grand Starlight Observatory",0,Vector2i.ZERO,Pads.TERRACE,true)
	Roads.promenade(b)
	Plinth.build(b)
	Hall.build(b)
	Interior.build(b)
	Dome.build(b)
	Water.build(b)
	Gardens.build(b,world_seed)
	b.marker("Starlight",0,4,84)
	return b.doc
