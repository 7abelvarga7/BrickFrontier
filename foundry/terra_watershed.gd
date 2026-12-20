extends "res://foundry/terrain_field.gd"

# World coordinates only. The inherited erosion stencil runs on the mountain
# belt. Lowland pages sample the much cheaper broad noise field directly.
const Plan := preload("res://world/bricksburg_plan.gd")
const Ink := preload("res://src/world/palette.gd")
const Regions := preload("res://src/core/planet_manifest.gd")
const ISLANDS := [Vector2(-280,-230),Vector2(-410,-60),Vector2(-180,240),Vector2(-480,410)]
const LAKES := [Vector2(350,-996),Vector2(1956,282),Vector2(862,955)]

func courses(x:int,z:int) -> float:
	var p := Vector2(x,z)
	var warp := noise.get_noise_2d(x*0.24+74,z*0.24-913)
	var hill := noise.get_noise_2d(x*0.68,z*0.68)
	var low := 2.2+hill*5.2+warp*3.4
	var west := 1.0-smoothstep(-135,-18,x+warp*34)
	if west>0:
		# Sheltered harbour, sandbars and rocky islands off the western shore.
		var shoal := -6.8+hill*3.0+warp*6.0
		for center:Vector2 in ISLANDS:
			var r := p.distance_to(center)+warp*22+hill*5
			shoal+= (18.0+hill*4)*(1.0-smoothstep(18,92,r))
		low=lerpf(low,shoal,west)
		var dock := maxf(absf(x+76)-15,absf(z+72)-42)
		low=lerpf(-6.0,low,smoothstep(0,20,dock))
	var north := smoothstep(855,1010,-z+warp*53)
	var east := smoothstep(1910,2170,x+warp*68)
	var south := smoothstep(863,995,z+warp*37)*smoothstep(-12,135,x)
	var snow := maxf(north,east*smoothstep(740,1090,z))
	if east>0:
		var marsh := absf(noise.get_noise_2d(x*0.27+112,z*0.39))
		low=lerpf(low,-4+smoothstep(0.02,0.21,marsh)*(9+hill*6),east)
	if south>0:
		# Wind-etched sandstone shelves taper to a dry braided valley.
		var fold := sin(x*0.046+z*0.021+warp*4)
		var mesa := smoothstep(-0.15,0.25,warp+hill*0.58)
		low=lerpf(low,1.0+fold*1.9+floorf(mesa*5)*3+hill*2,south)
	if snow>0:
		var eroded := height(x*0.54,z*0.54)
		var spine := 1.0-absf(noise.get_noise_2d(x*0.31+warp*12,z*0.26))
		low=lerpf(low,3.0+22.0*spine*spine+eroded*1.5+warp*9,snow)
	for center:Vector2 in LAKES:
		var delta := p-center
		if absf(delta.x)>120 or absf(delta.y)>88: continue
		var shore := Vector2(delta.x*0.67,delta.y).length()+warp*22+hill*7
		low=lerpf(-5.0,low,smoothstep(23,58,shore))
	var margin := maxi(maxi(48-x,x-1872),absi(z)-852)
	return low*smoothstep(0,56,margin)

# Blend after grading to prevent the city shoulder from damming either end
# of the river. Keep the existing channel cross-section at the boundary.
func river(x:int,z:int,ground:float) -> float:
	var t := smoothstep(852,1010,absi(z))
	var bend := noise.get_noise_2d(155,z*0.28)
	var bank := absf(x+1-Plan.channel_center(z+1)-bend*64*t)
	var radius := 25.0+t*(10+20*bend)
	return lerpf(ground,lerpf(Plan.BED/Plan.COURSE,-5.0,t),1-smoothstep(radius-10,radius,bank))

func habitat(x:int,z:int,y:int) -> int:
	if y<=10: return Regions.COAST
	var moisture := noise.get_noise_2d(x*0.34+318,z*0.34)
	if z>904 and x<1960 and x>50 and absf(x-1200)>90 and moisture<0.44:
		return Regions.DUNES
	if y>=22 and (z< -850 or x>1920): return Regions.ALPINE
	return Regions.WOOD if moisture> -0.07 or y>16 else Regions.MEADOW

static func surface(region:int,y:int,shade:float) -> int:
	match region:
		Regions.COAST:
			return Ink.SAND if y>=9 else (Ink.STONE if y>=7 else Ink.SLATE)
		Regions.ALPINE:
			return Ink.WHITE if y>29+shade*5 else (Ink.STONE if shade>0 else Ink.SLATE)
		Regions.DUNES:
			return Ink.CLAY if y>18+shade*4 else Ink.SAND
		Regions.WOOD:
			return Ink.PINE if shade< -0.26 else (Ink.FERN if shade<0.16 else Ink.GRASS)
	return Ink.MOSS if shade>0.15 else (Ink.FERN if shade< -0.36 else Ink.GRASS)
