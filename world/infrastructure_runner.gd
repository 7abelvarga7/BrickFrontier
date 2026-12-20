class_name InfrastructureRunner
extends RefCounted

const Surface:=preload("res://src/world/roads_city.gd")
const Walls:=preload("res://foundry/retaining_wall_builder.gd")
const Bridges:=preload("res://foundry/bridge_tunnel_builder.gd")
const Transit:=preload("res://foundry/transit_builder.gd")

static func build(p:RefCounted)->void:
	Surface.build(p)
	Walls.build(p)
	Bridges.build(p)
	Transit.build(p)
