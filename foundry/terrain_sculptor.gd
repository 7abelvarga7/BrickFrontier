class_name TerrainSculptor
extends RefCounted

# Pure grading kernels. All lengths in metres, all inputs in the caller's datum.
static func channel(x:float,center:float,radius:float,depth:float,bank_run:float) -> float:
	var distance:=absf(x-center)-radius
	return -depth*(1.0-smoothstep(-bank_run,0.0,distance))

static func street(local:Vector2,corners:Vector4,edge:float,landing:float,step:float=0.0) -> float:
	var u:=((local-Vector2.ONE*landing)/(edge-2.0*landing)).clamp(Vector2.ZERO,Vector2.ONE)
	var grade:=lerpf(lerpf(corners.x,corners.y,u.x),lerpf(corners.z,corners.w,u.x),u.y)
	return snappedf(grade,step) if step>0.0 else grade

static func course(surface:float,cell:float,clearance:float=0.0) -> int:
	return floori((surface-clearance)/cell+0.0001)
