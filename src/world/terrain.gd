extends RefCounted

const Elevation := preload("res://src/world/elevation_map.gd")
const Grid := preload("res://src/core/grid.gd")
const Ink := preload("res://src/world/palette.gd")
const Profiles := preload("res://src/assets/bricks/profiles.gd")
var profiles:Dictionary = {}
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
const NAMES := ["Terra Port","Luna Outpost","Pyros","Aurelia"]
const GRAVITY := [1.0,0.25,0.45,0.6]
const VEINS := [Ink.AZURE,Ink.BLUE,Ink.GOLD,Ink.VIOLET]
const Foundations := preload("res://src/world/settlements/foundations.gd")
const Biomes := preload("res://src/world/biome_defs/biomes.gd")
const Field:=preload("res://foundry/terrain_field.gd")
const Watershed:=preload("res://foundry/terra_watershed.gd")
var _land:Watershed
var field:Field
var planet := 0
var generation := 2
var _pads: Array[Rect2i] = []

func set_seed(value: int) -> void:
	_noise.seed = value
	_land = null

func _grade(x: int, z: int) -> float:
	var distance := 16
	for pad in _pads:
		var dx := maxi(pad.position.x-x,x-pad.end.x+2)
		var dz := maxi(pad.position.y-z,z-pad.end.y+2)
		distance = mini(distance,maxi(dx,dz))
	return smoothstep(0,16,distance)

func _clearance(x: int, z: int) -> bool:
	for pad in _pads:
		if pad.grow(4).has_point(Vector2i(x,z)):
			return true
	return false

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
	var mask := ~3 if generation==1 else ~1
	x &= mask
	z &= mask
	if field!=null: return GROUND+floori(field.height(x,z)/Grid.HEIGHT)
	if generation>=2 and planet==0 and absi(z)>=840 and absi(z)<=852 and absi(x-1200)<64:
		var distance:=absf(x+1-Elevation.channel_center(z+1))
		if distance<25: return GROUND+floori(Elevation.BED*(1-smoothstep(15,25,distance))/Grid.HEIGHT)
	if generation>=2 and planet==0 and x>=48 and x<1872 and absi(z)<=852:
		var i:=Elevation.index_at(x,z)
		if not Elevation.GRID.has_point(i): return GROUND
		var amount:=Elevation.sample_height(x+1,z+1)
		var clear:=0.0
		var cell:=Vector2i(x,z)-Elevation.CITY.position-i*120
		if cell.y>=56 and cell.y<64 and cell.x>=8 and cell.x<8+2*Elevation.flights(i):
			amount=Elevation.sample_height(x+0.5,z+1)-0.05
		if i.x!=9 and not Rect2i(68+i.x*120,-832+i.y*120,104,104).has_point(Vector2i(x,z)):
			clear=minf(0.25,maxf(0.0,amount))
		return GROUND+floori((amount-clear)/1.2+0.0001)
	var rim := smoothstep(39.0,74.0,Vector2(x,z).length())
	if planet==0 and generation>=2:
		if _land==null: _land=Watershed.new(_noise.seed)
		var relief:=_land.courses(x,z)*_grade(x,z)*rim
		if z< -852 and z>= -1010:
			for exit_x:int in [600,1560]:
				var road_x:=exit_x+12.0*(1.0-cos(clampf((-z-13-840)/96.0,0,1)*PI))
				relief*=smoothstep(10,32,maxf(absf(x-road_x),-z-970))
		if absi(z)>852 and absi(x-1200)<128:
			relief=_land.river(x,z,relief)
		return GROUND+clampi(roundi(relief),2-GROUND,Grid.LAYERS-12-GROUND)
	var hills := _noise.get_noise_2d(x,z)
	var level := 2.0+6.0*hills
	match biome(x,z):
		COAST: level = -6.0+2*hills
		ALPINE: level = 9+24*absf(hills)+9*absf(_noise.get_noise_2d(x*0.45,z*0.45))
		DUNES: level = 1+floor(12*smoothstep(-0.3,0.17,hills))
	match planet:
		1:
			var crater := Vector2(posmod(x,56)-28,posmod(z,56)-28).length()
			level = hills*3 + (3.0 if crater>=16 and crater<20 else ( -6.0 if crater<16 else 0.0))
		2: level = 2+floorf(16*smoothstep(-0.1,0.2,hills))
		3: level = 3+absf(hills)*17
	if generation>=2:
		level = Biomes.relief(planet,x,z,level,_noise)*_grade(x,z)
	return GROUND+roundi(rim*level)

func _write(x: int, y: int, z: int, color: int, profile:int = -1) -> void:
	var dx := x - start.x
	var dz := z - start.y
	if dx < -1 or dz < -1 or dx > Grid.PAGE or dz > Grid.PAGE or y < 0 or y >= Grid.LAYERS:
		return
	var i:=index(dx,y,dz)
	cells[i] = color
	if profile>=0 and generation>=2:
		profiles[i]=profile
	elif not profiles.is_empty():
		profiles.erase(i)
	top = maxi(top, y + 1)

func generate(edits: Dictionary) -> void:
	# Keep legacy heights and material samples on the 4-stud lattice.
	var span := 4 if generation==1 else 2
	if generation>=2:
		_pads = Foundations.pads(planet)
	for mz in range(start.y-span,start.y+Grid.PAGE+span,span):
		for mx in range(start.x-span,start.x+Grid.PAGE+span,span):
			var urban:=generation>=2 and planet==0 and mx>=48 and mx<1872 and absi(mz)<=852
			var height := clampi(_height(mx,mz),1 if urban else 2,Grid.LAYERS-2 if urban else Grid.LAYERS-12)
			top = maxi(top,height)
			var region := biome(mx,mz)
			if urban:
				region = MEADOW
			elif planet==0 and generation>=2 and _land!=null:
				region = _land.habitat(mx,mz,height)
			var shade := _noise.get_noise_2d(mx*5,mz*5)
			var turf := Ink.FERN if shade < -0.19 else (Ink.MOSS if shade > 0.28 else Ink.GRASS)
			if region==DUNES or height<=10:
				turf = Ink.SAND
			elif region==ALPINE:
				turf = Ink.WHITE if height>27 else Ink.STONE
			match planet:
				1: turf = Ink.SLATE if shade<0.18 else Ink.STONE
				2: turf = Ink.CLAY if shade<0.3 else Ink.CRIMSON
				3: turf = Ink.PINE if shade<0.23 else Ink.VIOLET
			if generation>=2:
				var family := Biomes.family(planet,region,mx,mz)
				if family==Biomes.LAVA and height<9:
					turf = Ink.ORANGE if shade<0 else Ink.GOLD
				elif family in [Biomes.SWAMP,Biomes.ARCHIPELAGO] and height<=10:
					turf = Ink.AZURE if height==10 else Ink.BLUE
				elif region==DUNES and height>20 and planet==0:
					turf = Ink.CLAY
				if planet==0 and not urban and _land!=null:
					turf=Watershed.surface(region,height,_noise.get_noise_2d(mx*0.79,mz*0.79)+shade*0.27)
				if planet==0 and absi(mx)<5 and absi(mz)<5:
					turf = Ink.GRASS
			if urban:
				var i:=Elevation.index_at(mx,mz)
				if i.x==9 or height<GROUND:
					turf=Ink.STONE
				elif Elevation.district(i) not in [Elevation.District.HILLS,Elevation.District.PARK] and height==GROUND:
					turf=Ink.SLATE
			var tunnel := absi(mz+100+roundi(sin(mx*0.046)*8))<6 or absf(_noise.get_noise_2d(mx*1.7+84,mz*1.7))<0.115
			for y in height:
				var value := turf if y==height-1 else (Ink.CLAY if region==DUNES else Ink.SOIL)
				# Exposed cliffs show continuous courses across neighboring blocks.
				if planet == 0 and y < height - 1:
					if urban:
						value = Ink.SLATE if y%5<4 else Ink.STONE
					elif region == ALPINE:
						value = Ink.SLATE if y % 6 < 4 else Ink.STONE
					elif region == DUNES and y % 5 == 0:
						value = Ink.SAND
					elif region == COAST:
						value = Ink.SAND if y >= height - 3 else Ink.SLATE
				if planet!=0 and y<height-1:
					value = [Ink.SOIL,Ink.SLATE,Ink.CRIMSON,Ink.BLUE][planet]
				if height>15 and tunnel and not (generation>=2 and planet==0 and mx>=48 and mx<1872 and absi(mz)<=852):
					if y>=11 and y<15:
						continue
					if y==10 or y==15:
						value = VEINS[planet] if shade>0.17 else Ink.SLATE
				for dz in range(maxi(-1,mz-start.y),mini(Grid.PAGE+1,mz-start.y+span)):
					var row := index(0,y,dz)
					for dx in range(maxi(-1,mx-start.x),mini(Grid.PAGE+1,mx-start.x+span)):
						cells[row+dx] = value
	_grove()
	if planet == 0 and generation==1:
		# Two navigation beacons off the eastern shore, outside the river course.
		for point: Vector2i in [Vector2i(154,-64), Vector2i(184,132)]:
			if absi(point.x-start.x-Grid.HALF) <= Grid.HALF+5 and absi(point.y-start.y-Grid.HALF) <= Grid.HALF+5:
				_lighthouse(point.x,point.y)
	# Small ore-bearing islands above the atmosphere, on the same edit grid.
	for center: Vector3i in [Vector3i(30,54,-23),Vector3i(-37,56,-42),Vector3i(7,52,-67)]:
		if absf(center.x-start.x-24)>33 or absf(center.z-start.y-24)>33:
			continue
		for x in range(-7,8):
			for z in range(-7,8):
				var r := 6.5-Vector2(x,z).length()
				if r<0:
					continue
				for h in range(-ceili(r*0.72),1):
					_write(center.x+x,center.y+h,center.z+z,VEINS[planet] if h==0 and (x+z)%5==0 else Ink.SLATE)
	for cell: Vector3i in edits:
		_write(cell.x, cell.y, cell.z, edits[cell])

const FUEL:=Ink.AZURE
const FUEL_X:=[-156,-112,-72,-40,36]
const FUEL_Z:=[-148,-96,-56,-36,36,68,124,164]

static func fuel_sites(id:int)->Array[Vector2i]:
	var sites:Array[Vector2i]=[]
	var pads:=Foundations.pads(id)
	for x:int in FUEL_X:
		for z:int in FUEL_Z:
			var site:=Vector2i(x,z)
			var clear:=true
			for pad:Rect2i in pads:
				if pad.grow(5).has_point(site):
					clear=false
					break
			if clear:sites.append(site)
	return sites

static func is_fuel(cell:Vector3i,id:int)->bool:
	var point:=Vector2i(cell.x & ~3,cell.z & ~3)
	return point.x in FUEL_X and point.y in FUEL_Z and fuel_sites(id).has(point)

func _fuel_outcrops()->void:
	for x:int in FUEL_X:
		if x<start.x-4 or x>start.x+Grid.PAGE:continue
		for z:int in FUEL_Z:
			if z<start.y-4 or z>start.y+Grid.PAGE:continue
			var clear:=true
			for pad:Rect2i in _pads:
				if pad.grow(5).has_point(Vector2i(x,z)):
					clear=false
					break
			if not clear:continue
			for dx in 4:
				for dz in 4:
					var base:=clampi(_height(x+dx,z+dz),2,Grid.LAYERS-12)
					var steps:=3-(dx>>1)-(dz>>1)
					var top_y:=maxi(base,GROUND)+steps
					for y in range(base,top_y):
						_write(x+dx,y,z+dz,FUEL if y>=top_y-steps else Ink.SLATE,Profiles.QUARTZ if y==top_y-1 else -1)

func _grove() -> void:
	if generation>=2:_fuel_outcrops()
	# The same jittered lattice covers both sides of every page seam.
	for gz in range(floori((start.y - 13) / 11.0), floori((start.y + Grid.PAGE + 4) / 11.0) + 1):
		for gx in range(floori((start.x - 13) / 11.0), floori((start.x + Grid.PAGE + 4) / 11.0) + 1):
			var bits := hash(Vector2i(gx, gz))
			var x := gx * 11 + 2 + (bits & 7)
			var z := gz * 11 + 2 + ((bits >> 3) & 7)
			if (absi(x) < 27 and absi(z) < 27) or (absi(x) < 10 and z > -78 and z < 38):
				continue
			if generation>=2 and planet==0 and z< -852 and z>= -980 and (absi(x-612)<28 or absi(x-1572)<28):
				continue
			if generation>=2 and is_fuel(Vector3i(x,0,z),planet):continue
			if _clearance(x,z):
				continue
			var y := clampi(_height(x, z), 2, Grid.LAYERS - 12)
			var mask := ~3 if generation==1 else ~1
			var region := biome(x & mask,z & mask)
			if planet==0 and generation>=2 and _land!=null:
				region=_land.habitat(x & mask,z & mask,y)
				if region!=DUNES:
					_wild(x,y,z,bits,region)
					continue
			if planet > 0:
				if generation>=2 and planet==3 and y<=10:
					if bits%3==0:
						_write(x,y,z,Ink.LIME)
						_write(x,y+1,z,Ink.AZURE,Profiles.FUNGUS)
					elif bits%5==1:
						_cluster(x,y,z,bits,Biomes.SWAMP)
				elif planet == 3 and bits % (8 if generation==1 else 3) == 0:
					_mushroom(x,y,z)
				elif bits % 4 == 0:
					_crystal(x,y,z,bits)
				elif generation>=2 and bits%5 in [1,2]:
					_cluster(x,y,z,bits,Biomes.family(planet,region,x,z))
				continue
			if y <= 10:
				continue
			if region == DUNES:
				if bits % 9 == 0:
					var ax := x & ~3
					var az := z & ~3
					if generation>=2:
						y = maxi(_height(ax,az),_height(ax+2,az))
						for dx: int in [0,3]:
							for dz: int in [1,2]:
								for level in range(_height(ax+dx,az+dz),y):
									_write(ax+dx,level,az+dz,Ink.CLAY)
					_arch(ax,y,az)
				elif bits % 3 == 0:
					_cactus(x,y,z,bits)
				elif generation>=2 and bits%5==1:
					_cluster(x,y,z,bits,DUNES)
			elif region == ALPINE:
				if bits % 3 == 0 and y < 36:
					_fir(x,y,z,y > 25)
			elif bits % (2 if region == WOOD else 5) == 0:
				if (bits >> 8) % 4 == 0:
					_fir(x,y,z,false)
				else:
					_tree(x,y,z,bits)
			elif bits % 3 == 0:
				var petal: int = [Ink.GOLD,Ink.WHITE,Ink.RED,Ink.VIOLET][(bits >> 6) & 3]
				_write(x,y,z,Ink.GREEN)
				_write(x,y+1,z,petal)

# Each habitat uses a dominant pair, an accent and a sparse edge. The xor
# offsets stay on the same surveyed 2x2 terrace, including negative axes.
const PATCHES:={
	MEADOW:[Profiles.DAISY,Ink.CREAM,Profiles.POPPY,Ink.CRIMSON,Profiles.FERN,Ink.GRASS],
	WOOD:[Profiles.FERN,Ink.FERN,Profiles.FUNGUS,Ink.RED,Profiles.FUNGUS,Ink.CREAM],
	ALPINE:[Profiles.SHALE,Ink.SLATE,Profiles.QUARTZ,Ink.WHITE,Profiles.SHALE,Ink.STONE],
	DUNES:[Profiles.SUCCULENT,Ink.PINE,Profiles.POPPY,Ink.ORANGE,Profiles.SHALE,Ink.CLAY],
	COAST:[Profiles.REEDS,Ink.MOSS,Profiles.DAISY,Ink.WHITE,Profiles.SHALE,Ink.SAND],
	Biomes.CRATER:[Profiles.SHALE,Ink.SLATE,Profiles.QUARTZ,Ink.AZURE,Profiles.SHALE,Ink.STONE],
	Biomes.LAVA:[Profiles.SHALE,Ink.CRIMSON,Profiles.QUARTZ,Ink.ORANGE,Profiles.QUARTZ,Ink.GOLD],
	Biomes.SWAMP:[Profiles.REEDS,Ink.AZURE,Profiles.FUNGUS,Ink.LIME,Profiles.FERN,Ink.PINE],
	Biomes.ARCHIPELAGO:[Profiles.FUNGUS,Ink.VIOLET,Profiles.FUNGUS,Ink.AZURE,Profiles.SUCCULENT,Ink.LIME]
}

func _cluster(x:int,y:int,z:int,bits:int,family:int)->void:
	var patch:Array=PATCHES[family]
	var count:=2+((bits>>14)%3)
	var flip:=(bits&1024)!=0
	for i in count:
		var dx:=(i>>1) if flip else (i&1)
		var dz:=(i&1) if flip else (i>>1)
		var j:int=[0,2,0,4][i]
		_write(x^dx,y,z^dz,patch[j+1],patch[j])

# Vegetation shares the packed page, shader, studs, occlusion and collision.
# Test the whole root site from world samples so a tree crossing a page seam
# takes exactly the same branch on both workers.
func _wild(x:int,y:int,z:int,bits:int,region:int) -> void:
	if y<9: return
	var roll:=(bits>>12)%100
	var patch:=_noise.get_noise_2d(x*0.49+128,z*0.49)
	if region==COAST:
		if roll<34 and patch>0.0:
			_write(x,y,z,Ink.FERN,Profiles.REEDS)
			_write(x,y+1,z,Ink.BARK if roll%2==0 else Ink.MOSS)
			_write(x^1,y,z,Ink.MOSS,Profiles.FERN)
		elif y==10 and roll%4==0:
			_cluster(x,y,z,bits,COAST)
		return
	if region==ALPINE and y>29:
		if roll<23:
			_write(x,y,z,Ink.STONE,Profiles.SHALE)
			_write(x^1,y,z,Ink.SLATE,Profiles.SHALE)
			_write(x,y+1,z,Ink.WHITE,Profiles.QUARTZ)
		elif roll%7==1:
			_cluster(x,y,z,bits,ALPINE)
		return
	var density:= (68 if region==WOOD else (36 if region==ALPINE else 15))+roundi(patch*44)
	if roll>=density:
		if roll%3==0:
			_write(x,y,z,Ink.FERN,Profiles.REEDS)
			_write(x^1,y,z,Ink.GREEN,Profiles.FERN)
			_write(x,y,z^1,Ink.MOSS,Profiles.SUCCULENT)
			if patch>0:
				var petal:int=[Ink.GOLD,Ink.WHITE,Ink.VIOLET,Ink.RED][(bits>>8)&3]
				_write(x,y+1,z,petal,Profiles.DAISY if bits%2 else Profiles.POPPY)
				_write(x^1,y+1,z,petal,Profiles.DAISY if bits%2 else Profiles.POPPY)
		elif roll%7==0:
			_write(x,y,z,Ink.STONE,Profiles.SHALE)
			_write(x^1,y,z,Ink.SLATE,Profiles.SHALE)
		elif roll%4==1:
			_cluster(x,y,z,bits,region)
		return
	for axis:Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.UP]:
		if absi(_height(x+axis.x*2,z+axis.y*2)-y)>2: return
	if region==ALPINE or (z< -850 and roll%3!=0) or roll%5==1:
		_fir(x,y,z,y>=25)
		return
	var willow:=y==11 and roll%2==0
	var birch:=not willow and roll%4==0
	var amber:=not willow and not birch and patch< -0.17
	var trunk:=3+((bits>>9)%3)
	var shade:=Ink.CRIMSON if amber else Ink.PINE
	var leaf:=Ink.ORANGE if amber else (Ink.GRASS if birch else Ink.FERN)
	var light:=Ink.GOLD if amber else (Ink.MOSS if roll%2==0 else Ink.GREEN)
	for h in trunk:
		_write(x,y+h,z,Ink.WHITE if birch and h%3!=0 else Ink.BARK)
	var crown:=y+trunk
	_disc(x,crown,z,1,shade)
	_disc(x,crown+1,z,2,leaf)
	_disc(x,crown+2,z,1,light)
	for side:int in [-1,1]:
		var dx:=2*side if bits&128 else 0
		var dz:=0 if bits&128 else 2*side
		_disc(x+dx,crown+int(side>0),z+dz,1,leaf if side<0 else light)
		if willow:
			for h in range(1,3):
				_write(x+dx,crown-h,z+dz,Ink.MOSS)
		elif roll%7==0:
			_write(x+dx,crown-1,z+dz,Ink.RED)
	if birch: _disc(x,crown+3,z,0,light)

# All details go into the ordinary editable page mesh. Keep the lattice
# decorations within three cells of their seed so the page halos agree.
func _disc(x: int, y: int, z: int, radius: int, color: int) -> void:
	for dz in range(-radius,radius+1):
		for dx in range(-radius,radius+1):
			if absi(dx)+absi(dz) <= radius+1:
				_write(x+dx,y,z+dz,color)

func _tree(x: int, y: int, z: int, bits: int) -> void:
	var trunk := 3 + ((bits >> 7) & 1)
	var autumn := ((bits >> 10) & 7) == 0
	var leaf := Ink.ORANGE if autumn else Ink.GREEN
	for h in trunk:
		_write(x,y+h,z,Ink.BARK)
	_disc(x,y+trunk,z,2,Ink.CRIMSON if autumn else Ink.PINE)
	_disc(x,y+trunk+1,z,2,leaf)
	_disc(x,y+trunk+2,z,1,Ink.GOLD if autumn else Ink.MOSS)
	if bits & 64:
		_disc(x+2,y+trunk+1,z,1,leaf)
		_write(x+2,y+trunk,z,Ink.RED)

func _fir(x: int, y: int, z: int, snow: bool) -> void:
	for h in 3:
		_write(x,y+h,z,Ink.BARK)
	for h in 7:
		var radius: int = [2,1,2,1,1,0,0][h]
		var color := Ink.PINE if h % 2 == 0 else Ink.FERN
		_disc(x,y+3+h,z,radius,Ink.WHITE if snow and h in [1,4,6] else color)

func _cactus(x: int, y: int, z: int, bits: int) -> void:
	var height := 4 + ((bits >> 5) & 1)
	for h in height:
		_write(x,y+h,z,Ink.GREEN)
	for side: int in [-1,1]:
		var arm := y + (1 if side < 0 else 2)
		_write(x+side,arm,z,Ink.GREEN)
		_write(x+side*2,arm,z,Ink.GREEN)
		_write(x+side*2,arm+1,z,Ink.MOSS)
	_write(x,y+height,z,Ink.RED,Profiles.POPPY)

func _arch(x: int, y: int, z: int) -> void:
	# A four-stud span stays anchored on a single level block.
	for h in 6:
		for dz: int in [1,2]:
			for dx in 4:
				if dx in [0,3] or h >= 4:
					_write(x+dx,y+h,z+dz,Ink.SAND if h in [2,5] else Ink.CLAY)
	_write(x+1,y+6,z+1,Ink.GOLD)

func _crystal(x: int, y: int, z: int, bits: int) -> void:
	var height := 2 + bits % 6
	for h in height:
		_write(x,y+h,z,VEINS[planet])
		if h < height - 1:
			_write(x+1,y+h,z,Ink.SLATE if planet == 1 else Ink.CRIMSON if planet == 2 else Ink.BLUE)
	_write(x,y+height,z,Ink.WHITE if planet == 1 else Ink.GOLD,Profiles.QUARTZ)

func _mushroom(x: int, y: int, z: int) -> void:
	for h in 5:
		_write(x,y+h,z,Ink.CREAM)
	_disc(x,y+5,z,2,Ink.VIOLET)
	_disc(x,y+6,z,1,Ink.AZURE)
	_write(x,y+7,z,Ink.WHITE,Profiles.FUNGUS)

func _lighthouse(x: int, z: int) -> void:
	for y in range(2,26):
		var radius := 3 if y <= 10 else (2 if y <= 14 or y == 20 else 1)
		var color := Ink.SLATE
		if y > 10:
			color = Ink.RED if y in [13,14,17,18,24,25] else Ink.WHITE
		if y == 20:
			color = Ink.BLACK
		if y in [21,22,23]:
			color = Ink.GOLD
		_disc(x,y,z,0 if y == 25 else radius,color)
	for y: int in [12,16,19]:
		_write(x-(2 if y == 12 else 1),y,z,Ink.BLUE)
