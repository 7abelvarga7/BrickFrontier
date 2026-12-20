class_name TerrainField
extends RefCounted

var noise:=FastNoiseLite.new()
var stamps:Array=[]
var erosion:=0.22

func _init(world_seed:int=0,features:Array=[])->void:
	noise.seed=world_seed
	noise.frequency=0.018
	noise.fractal_octaves=4
	stamps=features.duplicate(true)

func _ridge(x:float,z:float)->float:
	var n:=noise.get_noise_2d(x,z)
	return 7*n+4*pow(1-absf(noise.get_noise_2d(x*0.52,z*0.52)),3)

# A local downhill erosion stencil keeps the hydraulic pass page independent.
func height(x:float,z:float)->float:
	var raw:=_ridge(x,z)
	var low:=raw
	var high:=raw
	for d:Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var neighbor:=_ridge(x+d.x*3,z+d.y*3)
		low=minf(low,neighbor)
		high=maxf(high,neighbor)
	var y:=raw+erosion*((high-raw)*0.45-(raw-low))
	for s:Dictionary in stamps:
		var p:=Vector2(x-s.x,z-s.z)
		var radius:float=s.radius
		var r:=p.length()/radius
		var h:float=s.height
		var mask:=1.0-smoothstep(0,1,r)
		match s.kind:
			"flatten_pad": y=lerpf(y,h,1-smoothstep(0.76,1,r))
			"river_canyon":
				var bank:=absf(p.x-0.42*radius*sin(p.y/radius))/radius
				y-=absf(h)*(1-smoothstep(0.24,1,bank))
			"lake_basin": y=lerpf(y,minf(y,-absf(h)),1-smoothstep(0.3,1,r))
			"impact_crater": y+=absf(h)*(0.32*(1-smoothstep(0,0.2,absf(r-0.8)))-mask)
			"mesa_plateau": y=lerpf(y,maxf(y,h),1-smoothstep(0.68,1,r))
			"volcano_caldera": y+=h*(1-smoothstep(0,0.72,absf(r-0.28)))*(0.25+0.75*smoothstep(0,0.27,r))
			"coast_beach": y=lerpf(y,h*(r-0.6),1-smoothstep(0.7,1,r))
			"rolling_hills": y+=h*mask*(0.6+0.4*sin(x*0.13)*cos(z*0.14))
	return y

# Negative is solid. Caves subtract a horizontal capsule, arches add a
# clipped vertical ring. Stamp dimensions are metres in recipe coordinates.
func sdf(point:Vector3)->float:
	var distance:=point.y-height(point.x,point.z)
	for s:Dictionary in stamps:
		if s.kind not in ["arch_rock","cave_tunnel"]: continue
		var r:float=s.radius
		var p:=point-Vector3(s.x,s.height,s.z)
		if s.kind=="cave_tunnel":
			p.z-=clampf(p.z,-3*r,3*r)
			distance=maxf(distance,r-p.length())
		else:
			var ring:=Vector2(Vector2(p.x,maxf(p.y+r,0)).length()-r*0.8,p.z).length()-r*0.22
			distance=minf(distance,maxf(ring,-p.y-absf(s.height)-r))
	return distance
