extends RefCounted

const Grid := preload("res://src/core/grid.gd")
const Ink := preload("res://src/world/palette.gd")
const WIDTH := Grid.PAGE + 2
const AREA := WIDTH * WIDTH
const GROUND := 5
const SPAWN := Vector3(0.5, GROUND * Grid.HEIGHT, 17.5)
const GATE_Z := -21

# Each worker owns a padded page. The one-cell border is sampled in world
# coordinates, including edits, so a worker never has to read a neighbor.
var start: Vector2i
var cells := PackedByteArray()
var top := 0
var _noise := FastNoiseLite.new()

func _init(page: Vector2i) -> void:
	start = Grid.origin(page)
	cells.resize(AREA * Grid.LAYERS)
	_noise.seed = 91371
	_noise.frequency = 0.018
	_noise.fractal_octaves = 3

static func index(x: int, y: int, z: int) -> int:
	return x + 1 + (z + 1) * WIDTH + y * AREA

func sample(cell: Vector3i) -> int:
	return cells[index(cell.x - start.x, cell.y, cell.z - start.y)]

func _height(x: int, z: int) -> int:
	var rim := smoothstep(25.0, 66.0, Vector2(x, z).length())
	var hills := _noise.get_noise_2d(x, z)
	var ridge := maxf(0.0, _noise.get_noise_2d(0.45 * x + 90, 0.45 * z) + 0.05)
	return GROUND + roundi(rim * (2.0 + 6.0 * hills + 24.0 * ridge * ridge))

func _write(x: int, y: int, z: int, color: int) -> void:
	var dx := x - start.x
	var dz := z - start.y
	if dx < -1 or dz < -1 or dx > Grid.PAGE or dz > Grid.PAGE or y < 0 or y >= Grid.LAYERS:
		return
	cells[index(dx, y, dz)] = color
	top = maxi(top, y + 1)

func generate(edits: Dictionary) -> void:
	for z in range(start.y - 1, start.y + Grid.PAGE + 1):
		for x in range(start.x - 1, start.x + Grid.PAGE + 1):
			var height := clampi(_height(x, z), 2, Grid.LAYERS - 12)
			var i := index(x - start.x, 0, z - start.y)
			top = maxi(top, height)
			for y in height - 1:
				cells[i + y * AREA] = Ink.SOIL if y < height - 2 else Ink.CLAY
			var shade := _noise.get_noise_2d(x * 5.0, z * 5.0)
			var turf := Ink.FERN if shade < -0.19 else (Ink.MOSS if shade > 0.28 else Ink.GRASS)
			var path := x - roundi(2.0 * sin(z * 0.15) * smoothstep(5.0, 23.0, absf(z)))
			if absi(z) < 35 and absi(path) <= 2:
				turf = Ink.CREAM if shade > 0.31 else Ink.SAND
			cells[i + (height - 1) * AREA] = turf
	_grove()
	if start.x == -Grid.HALF and start.y - 1 <= GATE_Z + 3 and start.y + Grid.PAGE >= GATE_Z - 3:
		_gate()
	if start == Vector2i(-Grid.HALF, -Grid.HALF):
		for point: Vector2i in [Vector2i(-10, 3), Vector2i(11, 6), Vector2i(-14, -7), Vector2i(13, -11)]:
			_tree(point.x, GROUND, point.y, 5)
		for side: int in [-1, 1]:
			for step in 5:
				_write(4 * side, GROUND, 9 - 5 * step, Ink.WHITE)
				_write(4 * side, GROUND + 1, 9 - 5 * step, Ink.GOLD if step % 2 else Ink.AZURE)
	for cell: Vector3i in edits:
		_write(cell.x, cell.y, cell.z, edits[cell])

func _grove() -> void:
	# The same jittered lattice covers both sides of every page seam.
	for gz in range(floori((start.y - 12) / 11.0), floori((start.y + Grid.PAGE + 3) / 11.0) + 1):
		for gx in range(floori((start.x - 12) / 11.0), floori((start.x + Grid.PAGE + 3) / 11.0) + 1):
			var bits := hash(Vector2i(gx, gz))
			var x := gx * 11 + 2 + (bits & 7)
			var z := gz * 11 + 2 + ((bits >> 3) & 7)
			if (absi(x) < 18 and absi(z) < 27) or (absi(x) < 9 and absi(z) < 38):
				continue
			var y := clampi(_height(x, z), 2, Grid.LAYERS - 12)
			if bits % 5 == 0:
				_tree(x, y, z, 4 + ((bits >> 7) & 1))
			elif bits % 3 == 0:
				_write(x, y, z, Ink.GOLD if (bits & 1) else Ink.RED)

func _tree(x: int, y: int, z: int, crown: int) -> void:
	for h in 3:
		_write(x, y + h, z, Ink.BARK)
	for h in crown:
		var r := mini(2, crown - h - 1)
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) + absi(dz) <= r + 1:
					_write(x + dx, y + 3 + h, z + dz, Ink.PINE if h < 2 else Ink.GREEN)

func _gate() -> void:
	# A small landmark built from the very same editable bricks as the ground.
	for side: int in [-1, 1]:
		var axis := side * 6
		for h in 13:
			var radius := 2 if h <= 8 else 12 - h
			for dx in range(-radius, radius + 1):
				for dz in range(-radius, radius + 1):
					if h < 8 and maxi(absi(dx), absi(dz)) < 2:
						continue
					var color := Ink.WHITE
					if h == 0 or h == 7:
						color = Ink.STONE
					if h >= 8:
						color = Ink.CRIMSON if h == 8 else Ink.RED
					elif absi(dx) == 2 and absi(dz) == 2:
						color = Ink.CREAM
					elif dx == 0 and dz == 2 and h in [4, 5, 6]:
						color = Ink.BLUE
					_write(axis + dx, GROUND + h, GATE_Z + dz, color)
		for h in range(13, 16):
			_write(axis, GROUND + h, GATE_Z, Ink.GOLD)
		for length in range(1, 4):
			_write(axis + length, GROUND + 14, GATE_Z, Ink.AZURE)
			_write(axis + length, GROUND + 15, GATE_Z, Ink.BLUE)
	for x in range(-3, 4):
		for h in range(6 - maxi(0, absi(x) - 1), 9):
			if h == 8 and x % 2 == 0:
				continue
			for z in range(GATE_Z - 1, GATE_Z + 2):
				_write(x, GROUND + h, z, Ink.STONE if h == 7 else Ink.WHITE)
	_write(0, GROUND + 6, GATE_Z + 2, Ink.GOLD)
