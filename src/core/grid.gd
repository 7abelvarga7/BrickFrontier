extends RefCounted

const UNIT := Vector3(1, 0.4, 1)
const MACRO := 2
const PLATE_HEIGHT := 0.4
const BRICK_PLATES := 3
const HEIGHT := BRICK_PLATES * PLATE_HEIGHT
const SIZE := Vector3(1.0, HEIGHT, 1.0)
const CHUNK := 12
const GROUP := 4
const PAGE := GROUP * CHUNK
const HALF := PAGE >> 1
const LAYERS := 80
const RADIUS := 16
const EMPTY := 0
const UNKNOWN := -1

# Vector3 stores 32-bit positions. Reconstruct a candidate boundary in
# the same precision so 3.6 m maps to layer 3 on both sides of zero.
static func _layer(y: float, unit: float) -> int:
	var below := floori(y / unit)
	return below + 1 if Vector3(0.0, (below + 1) * unit, 0.0).y == y else below

static func plate_at(point: Vector3) -> Vector3i:
	return Vector3i(floori(point.x), _layer(point.y, PLATE_HEIGHT), floori(point.z))

static func brick_at(point: Vector3) -> Vector3i:
	return Vector3i(floori(point.x), _layer(point.y, HEIGHT), floori(point.z))

static func center(cell: Vector3i) -> Vector3:
	return (Vector3(cell) + Vector3.ONE * 0.5) * SIZE

static func chunk_at(xz: Vector2i) -> Vector2i:
	return Vector2i(floori(float(xz.x) / CHUNK), floori(float(xz.y) / CHUNK))

# Pages are centered on the origin so the first upload surrounds the player.
static func page_at(xz: Vector2i) -> Vector2i:
	var offset := xz + Vector2i.ONE * HALF
	return Vector2i(floori(float(offset.x) / PAGE), floori(float(offset.y) / PAGE))

static func origin(page: Vector2i) -> Vector2i:
	return page * PAGE - Vector2i.ONE * HALF

static func dirty_pages(cell: Vector3i) -> Array[Vector2i]:
	var xz := Vector2i(cell.x, cell.z)
	var pages: Array[Vector2i] = [page_at(xz)]
	for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var neighbor := page_at(xz + direction)
		if neighbor != pages[0]:
			pages.append(neighbor)
	return pages

static func pages_in_view(chunk: Vector2i, radius: int) -> Array[Vector2i]:
	var focus := chunk * CHUNK + Vector2i.ONE * (CHUNK >> 1)
	var middle := page_at(focus)
	var reach := ceili(float(radius) / GROUP) + 1
	var result: Array[Vector2i] = []
	for z in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			var page := middle + Vector2i(x, z)
			var gap := (page * PAGE - focus).abs() - Vector2i.ONE * HALF
			var nearest := Vector2i(maxi(0, gap.x), maxi(0, gap.y))
			if nearest.length_squared() <= (radius * CHUNK) ** 2:
				result.append(page)
	result.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return (a * PAGE - focus).length_squared() < (b * PAGE - focus).length_squared())
	return result

static func base(plate: Vector3i) -> Vector3i:
	return Vector3i(plate.x, floori(plate.y / 3.0), plate.z)

static func macro(cell: Vector3i) -> Vector3i:
	return Vector3i(cell.x & ~1, cell.y, cell.z & ~1)
