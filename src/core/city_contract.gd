extends RefCounted

const Grid := preload("res://src/core/grid.gd")
const PITCH := Grid.UNIT.x
const START := Vector3(60,13.2,-840)
const SIZE := Vector2i(1800,1680)
const EDGE := int(120/PITCH)
const COUNT := Vector2i(ceili(float(SIZE.x)/EDGE),ceili(float(SIZE.y)/EDGE))
const NAMES := ["City Center","Café Row","Old Quarter","Upper Terrace","Shipyards","River Park","Expressway","Cape Space"]
const PALETTE := ["536979","cbb58e","87473b","e7dfc7","71858b","527959","738188","345169"]
const MONORAIL := [Vector3(180,21.2,0),Vector3(1620,21.2,0),Vector3(1620,21.2,240),Vector3(180,21.2,240)]
const RETIRED := ["Meridian City","Grand Starlight Observatory"]

static func district(i:Vector2i) -> int:
	if i.x==9 or (i.x in [8,10] and i.y in [7,8,9]): return 5
	if i.y==6: return 6
	if i.x<2 and i.y in range(4,10): return 7
	if i.y<2 or (i.y==2 and i.x<6): return 3
	if i.y>=11: return 4
	if i.x in range(5,12) and i.y in range(3,10): return 0
	if i.x<5 or i.y==10: return 1
	return 2

static func origin(i:Vector2i) -> Vector3:
	return START+Vector3(i.x*EDGE,0,i.y*EDGE)
