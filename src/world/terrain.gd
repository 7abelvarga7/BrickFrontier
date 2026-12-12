extends RefCounted

const Grid := preload("res://src/core/grid.gd")
const Ink := preload("res://src/world/palette.gd")
const WIDTH := Grid.PAGE + 2
const AREA := WIDTH * WIDTH
const GROUND := 11
const SPAWN := Vector3(0.0, GROUND * Grid.HEIGHT, 15.5)
const SEA := 9.45
const WATER := SEA * Grid.HEIGHT
const MEADOW := 0
const WOOD := 1
const ALPINE := 2
const DUNES := 3
const COAST := 4
var planet := 0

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

static func biome(x: int, z: int) -> int:
	if Vector2(x,z).length()<48:
		return MEADOW
	if x>55 and absf(sin(x*0.007)*26+z)<14 or x > 157+45*sin(z*0.027):
		return COAST
	if z < -76+sin(x*0.042)*23:
		return ALPINE
	if x < -80 + 19*cos(z*0.02):
		return DUNES
	return WOOD if z>46 or x>39 or x < -40 else MEADOW

func _height(x: int, z: int) -> int:
	x = x & ~3
	z = z & ~3
	var rim := smoothstep(39.0,74.0,Vector2(x,z).length())
	var hills := _noise.get_noise_2d(x,z)
	var level := 2.0+6.0*hills
	match biome(x,z):
		COAST: level = -6.0+2*hills
		ALPINE: level = 9+24*absf(hills)+9*absf(_noise.get_noise_2d(x*0.45,z*0.45))
		DUNES: level = 1+floor(12*smoothstep(-0.3,0.17,hills))
	return GROUND+roundi(rim*level)

func _write(x: int, y: int, z: int, color: int) -> void:
	var dx := x - start.x
	var dz := z - start.y
	if dx < -1 or dz < -1 or dx > Grid.PAGE or dz > Grid.PAGE or y < 0 or y >= Grid.LAYERS:
		return
	cells[index(dx, y, dz)] = color
	top = maxi(top, y + 1)

func generate(edits: Dictionary) -> void:
	# Generate a column once per 4×4 block, clipping its padded halo.
	for mz in range(start.y-4,start.y+Grid.PAGE+4,4):
		for mx in range(start.x-4,start.x+Grid.PAGE+4,4):
			var height := clampi(_height(mx,mz),2,Grid.LAYERS-12)
			top = maxi(top,height)
			var region := biome(mx,mz)
			var shade := _noise.get_noise_2d(mx*5,mz*5)
			var turf := Ink.FERN if shade < -0.19 else (Ink.MOSS if shade > 0.28 else Ink.GRASS)
			if region==DUNES or height<=10:
				turf = Ink.SAND
			elif region==ALPINE:
				turf = Ink.WHITE if height>27 else Ink.STONE
			var tunnel := absi(mz+100+roundi(sin(mx*0.046)*8))<6 or absf(_noise.get_noise_2d(mx*1.7+84,mz*1.7))<0.115
			for y in height:
				var value := turf if y==height-1 else (Ink.CLAY if region==DUNES else Ink.SOIL)
				if height>15 and tunnel:
					if y>=11 and y<15:
						continue
					if y==10 or y==15:
						value = Ink.AZURE if shade>0.17 else Ink.SLATE
				for dz in range(maxi(-1,mz-start.y),mini(Grid.PAGE+1,mz-start.y+4)):
					var row := index(0,y,dz)
					for dx in range(maxi(-1,mx-start.x),mini(Grid.PAGE+1,mx-start.x+4)):
						cells[row+dx] = value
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
			if y<=10 or biome(x & ~3,z & ~3) in [DUNES,ALPINE]:
				continue
			if bits % (2 if biome(x,z)==WOOD else 5) == 0:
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
