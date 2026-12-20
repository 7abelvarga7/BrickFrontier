extends RefCounted

enum { MEADOW, WOOD, ALPINE, DUNES, COAST, CRATER, LAVA, SWAMP, ARCHIPELAGO }
const NAMES := ["Terra Port","Luna Outpost","Pyros","Aurelia"]
const GRAVITY := [1.0,0.25,0.45,0.6]
const VEINS := [6,7,3,8]
const BIOMES := [[MEADOW,WOOD,ALPINE,DUNES,COAST],[CRATER,ALPINE],[DUNES,LAVA],[SWAMP,ARCHIPELAGO]]
const SITES := [["Terra Port","Canyon Outpost","Alpine Lodge","Grand Starlight Observatory","Meridian City"],["Kepler Station"],["Crystal Citadel"],["Orchid Harbor"]]
const TERRACE := Rect2i(-48,48,96,96)
const HUB := Vector3i(0,33,0)
const SEED := 91371

static func planet(id:int) -> Dictionary:
	if id<0 or id>=NAMES.size(): return {}
	var regions:Array[int] = []
	var sites:Array[String] = []
	regions.assign(BIOMES[id])
	sites.assign(SITES[id])
	return {"id":id,"name":NAMES[id],"gravity":GRAVITY[id],"vein":VEINS[id],"biomes":regions,"sites":sites,"seed":SEED,"generation":2,"hub":HUB}
