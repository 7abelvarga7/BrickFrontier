extends RefCounted
const Grid := preload("res://src/core/grid.gd")
# Module bounds exclude decorative studs, suspension travel and exhaust.
const BOUNDS := {
	"Frame":Vector3(2.9,1.02,4.6),"Seat":Vector3(2.26,1.39,2.46),
	"Spring":Vector3(0.48,0.75,0.48),"Lamp":Vector3(2.54,0.54,0.23),
	"Drive":Vector3(0.72,1.72,1.72),"Steer":Vector3(0.72,1.72,1.72),
	"Wheel":Vector3(0.72,1.72,1.72),"Gear":Vector3(0.72,0.94,0.94),
	"Wing":Vector3(4.37,0.23,1.79),"Hull":Vector3(1.28,0.98,5.45),
	"Pontoon":Vector3(1.28,0.98,5.45),"Leg":Vector3(0.51,1.12,1.1),
	"Rotor":Vector3(9,1.03,9),"Prop":Vector3(3.5,3.5,1.03),
	"Screw":Vector3(1.53,1.53,1.03),"Jet":Vector3(1.04,1.04,1.42),
	"Boost":Vector3(1.04,1.04,1.42),"Lift":Vector3(1.04,1.42,1.04),
	"Tail":Vector3(0.26,1.76,1.1),"Rudder":Vector3(0.26,1.76,1.1),
	"Core":Vector3(1.02,0.87,1.02),"Gyro":Vector3(1.02,0.87,1.02),
	"Cockpit":Vector3(2.26,1.39,2.46),"Cargo":Vector3(2,2,2),
	"Coupler":Vector3(0.8,0.4,1.3)}

static func size(item: Dictionary) -> Vector3:
	if item.has("mould"):
		var orientation:Basis=item.brick.turn if item.has("brick") else item.get("turn",Basis.IDENTITY)
		return (orientation*(item.mould.dims as Vector3)).abs()
	if item.has("brick"):
		return (item.brick.turn*item.brick.dims as Vector3).abs()
	var turn: Basis = item.get("turn",Basis.IDENTITY)
	var dims:Vector3=BOUNDS[item.type]
	if item.get("deck",false): dims=Vector3(2,0.4,6)
	if item.get("bucket",false): dims=Vector3(2,1.6,2)
	return (turn*dims).abs()

static func bounds(item: Dictionary) -> AABB:
	var dims := size(item)
	return AABB(item.pos-dims*0.5,dims)

static func cast(items: Array, origin: Vector3, direction: Vector3) -> Dictionary:
	var best := INF
	var hit: Dictionary = {}
	for i in items.size():
		var box := bounds(items[i])
		var point: Variant = box.intersects_ray(origin,direction)
		if point==null:
			continue
		var distance := origin.distance_squared_to(point)
		if distance>=best:
			continue
		best = distance
		var fraction: Vector3 = (point-box.get_center())/box.size
		var axis := fraction.abs().max_axis_index()
		var normal := Vector3.ZERO
		normal[axis] = signf(fraction[axis])
		hit = {"index":i,"point":point,"normal":normal}
	return hit

static func snap(hit: Dictionary, item: Dictionary) -> Vector3i:
	var half := size(item)*0.5
	var at: Vector3 = (hit.point+hit.normal*half-half)/Grid.UNIT
	var axis := (hit.normal as Vector3).abs().max_axis_index()
	at[axis] = ceilf(at[axis]-0.0001) if hit.normal[axis]>0 else floorf(at[axis]+0.0001)
	return Vector3i(at.round())
