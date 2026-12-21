extends RefCounted

# Worker-safe shared survey. Each pad is cut and filled by terrain generation
# to layer 11, including beneath station tracks and the connecting road.
const CENTERS := [[Vector2i(-112,0), Vector2i(0,-112)], [Vector2i(-112,0)], [Vector2i(0,-112)], [Vector2i(112,0)]]
const TERRACE := Rect2i(-48,48,96,96)
const APPROACH := Rect2i(-12,18,16,30)
const HALF := 24

static func block(p: Vector2i) -> Rect2i:
	return Rect2i(p.x-HALF,p.y-HALF,2*HALF,2*HALF)

static func pads(planet: int) -> Array[Rect2i]:
	var result: Array[Rect2i] = []
	if planet==2: result.append(Rect2i(-100,-164,200,130))
	if planet==1: result.append(Rect2i(-88,-98,62,196))
	if planet==3: result.append(Rect2i(26,-132,62,264))
	if planet==0:
		result.append(Rect2i(48,-852,1824,1704))
		result.append(Rect2i(22,-6,42,12))
	for p: Vector2i in CENTERS[planet]:
		result.append(block(p))
		if p.x==0:
			result.append(Rect2i(-4,-88,8,66))
		else:
			result.append(Rect2i(-88 if p.x<0 else 22,-4,66,8))
	return result
