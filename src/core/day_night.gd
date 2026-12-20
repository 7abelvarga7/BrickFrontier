extends RefCounted

const ORBIT := 800.0
const CEILING := ORBIT+100.0

static func space_mix(altitude:float) -> float:
	return smoothstep(ORBIT*0.56,ORBIT,altitude)
