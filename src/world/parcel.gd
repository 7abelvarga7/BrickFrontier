extends RefCounted

const Elevation := preload("res://src/world/elevation_map.gd")
const Plan:=preload("res://world/bricksburg_plan.gd")
const Runner:=preload("res://world/infrastructure_runner.gd")
const Sockets:=preload("res://foundry/socket_system.gd")
const CityStyle:=preload("res://data/themes/bricksburg_theme.tres")
var meta:Dictionary
var rise:=0.0
const C := preload("res://src/core/city_contract.gd")
var index:Vector2i
var lod:int
var district:int
var batches:Dictionary={}
var bounds:Array[AABB]=[]
var lights:Array=[]
var signs:Array=[]

func _init(i:Vector2i,l:int) -> void:
	index=i
	lod=l
	meta=Plan.parcel(i)
	district=meta.district

func build() -> void:
	_emit()
	if lod==0:
		_merge_bounds(0)
		_merge_bounds(2)

# Merge only touching boxes of identical cross section. Preserve stair heights.
func _merge_bounds(axis:int)->void:
	var rows:Dictionary={}
	for box_bounds:AABB in bounds:
		var key:=box_bounds
		key.position[axis]=0
		key.size[axis]=0
		if not rows.has(key): rows[key]=[]
		rows[key].append(box_bounds)
	bounds.clear()
	for row:Array in rows.values():
		if row.size()>1:
			row.sort_custom(func(a:AABB,b:AABB)->bool: return a.position[axis]<b.position[axis])
		var prev:AABB=row[0]
		for k in range(1,row.size()):
			var next:AABB=row[k]
			if next.position[axis]<=prev.end[axis]+0.0001:
				prev=prev.merge(next)
			else:
				bounds.append(prev)
				prev=next
		bounds.append(prev)

func _emit()->void:
	if Elevation.pass_road(index):
		Runner.build(self)
		return
	if index.x!=9:
		var h:=Elevation.terrace(index)*1.2
		var stairs:=Elevation.flights(index)
		if index.y==6 and index.x in [0,4,10,14]:
			_pad(8,8,104,32,h)
			_pad(8,80,104,32,h)
			_pad(8,48,104,8,h)
			_pad(8,64,104,8,h)
			_pad(8+2*stairs,56,104-2*stairs,8,h)
		elif stairs==0:
			_pad(8,8,104,104,h)
		else:
			_pad(8,8,104,48,h)
			_pad(8,64,104,48,h)
			_pad(8+2*stairs,56,104-2*stairs,8,h)
	else:
		box(Vector3(60,-12.18,60),Vector3(120,0.2,120),"254752","trim")
	Runner.build(self)
	if index.x!=9:
		rise=Elevation.terrace(index)*1.2
		var first:=lights.size()
		preload("res://world/civic_spaces.gd").build(self)
		if meta.use not in ["bluff","market","fountain"]:
			preload("res://src/world/architecture.gd").build(self)
		for j in range(first,lights.size()):
			lights[j].y+=rise

func box(center:Vector3,size:Vector3,color:String,kind:String="solid",angle:float=0.0) -> void:
	center.y+=rise
	var basis:=Basis(Vector3.UP,angle)
	var t:=Transform3D(basis*Basis.from_scale(size),center)
	if kind in ["solid","stone","road"] and lod==0:
		bounds.append(t*AABB(-Vector3.ONE*0.5,Vector3.ONE))
	var key:="brick" if kind in ["solid","trim"] else kind
	if lod==2: key="facade"
	if not batches.has(key): batches[key]=[]
	batches[key].append(t)
	var swatch:=color
	if color=="3d444e": swatch=CityStyle.road_finishes.asphalt
	elif color=="a6a9a2": swatch=CityStyle.road_finishes.sidewalk
	elif color=="fff1cf": swatch=CityStyle.road_finishes.paint
	elif color=="ffbd29": swatch=CityStyle.road_finishes.divider
	batches[key].append(Color(Color(swatch),0.0 if lod==2 and kind!="facade" else 1.0))

func sign(center:Vector3,caption:String,width:float,yaw:float) -> void:
	if lod==0 or width>=20 or caption.begins_with("DAILY NEWS") or caption.begins_with("PANTS?"):
		var kind:=Sockets.Kind.BILLBOARD_SLOT if width>=20 else Sockets.Kind.SIGN_SLOT
		var slot:=Sockets.socket(kind,Transform3D(Basis(Vector3.UP,yaw),center),Vector3(width,13,0.2))
		var pose:=Sockets.snap(Transform3D(Basis.IDENTITY,Vector3.UP*rise),slot.local)
		signs.append([pose.origin,caption,width,yaw])

func beam(a:Vector3,b:Vector3,r:float,color:String) -> void:
	var j:=(b-a).normalized()
	var k:=Vector3.FORWARD if absf(j.z)<0.9 else Vector3.RIGHT
	var u:=j.cross(k).normalized()
	var key:="facade" if lod==2 else "brick"
	if not batches.has(key): batches[key]=[]
	batches[key].append(Transform3D(Basis(u*r,j*(a.distance_to(b)+0.04),u.cross(j)*r),(a+b)*0.5))
	batches[key].append(Color(Color(color),0.0 if lod==2 else 1.0))


func _pad(x:int,z:int,w:int,d:int,h:float) -> void:
	var tint:String=["615852","98674a","85684d","9c875b","505965","426437","545765","716256"][district]
	box(Vector3(x+w*0.5,h+0.02,z+d*0.5),Vector3(w-0.012,0.04,d-0.012),tint,"trim")
