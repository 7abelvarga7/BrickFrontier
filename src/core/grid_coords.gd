extends RefCounted
const Grid := preload("res://src/core/grid.gd")
const UNIT := Grid.UNIT
const BRICK_PLATES := Grid.BRICK_PLATES
const DEFAULT_SPAN := 2
const DEFAULT_SIZE := 4
const AXES := [Vector3.RIGHT,Vector3.UP,Vector3.BACK,Vector3.LEFT,Vector3.DOWN,Vector3.FORWARD]

static func to_world(at:Vector3i) -> Vector3:
	return Vector3(at)*UNIT

static func to_cell(p:Vector3) -> Vector3i:
	return Grid.plate_at(p)

static func terrain_origin(at:Vector3i) -> Vector3i:
	return Vector3i(at.x & ~1,at.y,at.z & ~1)

static func basis(index:int) -> Basis:
	if index<0 or index>=24: return Basis.IDENTITY
	var x:Vector3 = AXES[index>>2]
	var n := index%4
	for y:Vector3 in AXES:
		if x.dot(y)!=0: continue
		if n==0: return Basis(x,y,x.cross(y))
		n -= 1
	return Basis.IDENTITY

static func rotation(turn:Basis) -> int:
	var snapped := Basis(turn.x.round(),turn.y.round(),turn.z.round())
	for i in 24:
		if basis(i)==snapped: return i
	return -1

static func rotated_extent(extent:Vector3i,index:int) -> Vector3i:
	var physical := (basis(index)*to_world(extent)).abs()
	return Vector3i((physical/UNIT-Vector3.ONE*0.0001).ceil())
