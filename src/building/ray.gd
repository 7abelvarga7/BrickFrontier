extends RefCounted
const Grid := preload("res://src/core/grid.gd")

class Hit:
	var cell: Vector3i
	var normal: Vector3i
	var id: int

# Traverse one brick boundary at a time. Time is in world units even though
# a brick is taller than it is wide. Zero components never cross a plane.
static func cast(origin: Vector3, direction: Vector3, reach: float, sample: Callable, fine := false) -> Hit:
	if direction.is_zero_approx():
		return null
	var unit := Grid.UNIT if fine else Grid.SIZE
	var cell := Grid.plate_at(origin) if fine else Grid.brick_at(origin)
	var step := Vector3i(direction.sign())
	var rate := direction.normalized() / unit
	var stride := Vector3(INF, INF, INF)
	var entering := stride
	var normal := Vector3i.ZERO
	for axis in 3:
		if rate[axis] != 0.0:
			stride[axis] = absf(1.0 / rate[axis])
			var border := cell[axis] + (1 if step[axis] > 0 else 0)
			entering[axis] = (border - origin[axis] / unit[axis]) / rate[axis]
	while true:
		var id: int = sample.call(cell)
		if id == Grid.UNKNOWN:
			return null
		if id != Grid.EMPTY:
			var result := Hit.new()
			result.cell = cell
			result.normal = normal
			result.id = id
			return result
		var axis := entering.min_axis_index()
		if entering[axis] > reach:
			return null
		cell[axis] += step[axis]
		entering[axis] += stride[axis]
		normal = Vector3i.ZERO
		normal[axis] = -step[axis]
	return null
