extends RefCounted

# IDs are stable across save versions. Terra's original biome function is
# still used by the expedition, irrespective of optional terrain features.
const CRATER := 5
const LAVA := 6
const SWAMP := 7
const ARCHIPELAGO := 8

static func family(planet: int, terra_region: int, x: int, z: int) -> int:
	match planet:
		1: return CRATER
		2: return LAVA
		3: return SWAMP if sin(x*0.017)+sin(z*0.021)>0.0 else ARCHIPELAGO
	return terra_region

static func relief(planet: int, x: int, z: int, old: float, noise: FastNoiseLite) -> float:
	var p := Vector2(x,z)
	match planet:
		0:
			# Nested lake and sandy rim on the southern upland.
			var shore := (p-Vector2(97,112)).length()+noise.get_noise_2d(x*3,z*3)*6
			if shore<30.0:
				return lerpf(-5.0,old,smoothstep(17.0,30.0,shore))
			if x < -90:
				var riser := sin(x*0.049+sin(z*0.035)*3)
				return old+floorf(smoothstep(0.23,0.68,riser)*3)*2.0
		1:
			var bowl := Vector2(posmod(x,94)-47,posmod(z,94)-47).length()
			return old+sin(x*0.07)*0.8-4.0*(1.0-smoothstep(6.0,14.0,bowl))
		2:
			var scar := absf(sin(z*0.046+sin(x*0.025)*2.0))
			return lerpf(-6.0,old+4.0*smoothstep(0.8,1.0,scar),smoothstep(0.10,0.32,scar))
		3:
			var waterway := noise.get_noise_2d(z*0.8+182,x*0.88-818)
			return lerpf(-5.0,old,smoothstep(-0.15,0.15,waterway))
	return old
