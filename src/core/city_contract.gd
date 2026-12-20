extends RefCounted

const Grid := preload("res://src/core/grid.gd")
const Plan:=preload("res://world/bricksburg_plan.gd")
const PITCH := Grid.UNIT.x
const START := Vector3(60,13.2,-840)
const SIZE := Vector2i(1800,1680)
const EDGE := int(120/PITCH)
const COUNT := Vector2i(ceili(float(SIZE.x)/EDGE),ceili(float(SIZE.y)/EDGE))
const NAMES := ["City Center","Café Row","Old Quarter","Upper Terrace","Shipyards","River Park","Expressway","Cape Space"]
const PALETTE := ["536979","cbb58e","87473b","e7dfc7","71858b","527959","738188","345169"]
const MONORAIL := [Vector3(180,39.2,0),Vector3(1620,39.2,0),Vector3(1620,39.2,240),Vector3(180,39.2,240)]
const RETIRED := ["Meridian City","Grand Starlight Observatory"]

static func district(i:Vector2i) -> int:
	return Plan.district(i)

static func origin(i:Vector2i) -> Vector3:
	return START+Vector3(i.x*EDGE,0,i.y*EDGE)
