extends RefCounted

const Grid := preload("res://src/core/grid.gd")
const Ink := preload("res://src/world/palette.gd")
const WIDTH := Grid.PAGE + 2
const AREA := WIDTH * WIDTH
const GROUND := 5
const SPAWN := Vector3(0.0, GROUND * Grid.HEIGHT, 15.5)
const GATE_Z := -45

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
	x = x & ~3
	z = z & ~3
	var rim := smoothstep(37.0, 75.0, Vector2(x, z).length())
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
			var shade := _noise.get_noise_2d((x & ~3) * 5.0, (z & ~3) * 5.0)
			var turf := Ink.FERN if shade < -0.19 else (Ink.MOSS if shade > 0.28 else Ink.GRASS)
			cells[i + (height - 1) * AREA] = turf
	_grove()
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
		var r := mini(2, crown - h - 1) if (x & 1) else (2 if h in [0,2] else 1)
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) + absi(dz) <= r + 1:
					_write(x + dx, y + 3 + h, z + dz, Ink.PINE if h < 2 else Ink.GREEN)
