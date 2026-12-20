extends RefCounted

const Elevation := preload("res://src/world/elevation_map.gd")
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
	district=C.district(i)

func build() -> void:
	if Elevation.pass_road(index):
		preload("res://src/world/roads_city.gd").build(self)
		return
	if index.x!=9:
		var h:=Elevation.terrace(index)*1.2
		var stairs:=Elevation.flights(index)
		if stairs==0 or lod==2:
			_pad(8,8,104,104,h)
		else:
			_pad(8,8,104,48,h)
			_pad(8,64,104,48,h)
			_pad(8+2*stairs,56,104-2*stairs,8,h)
			for k in stairs:
				var top:=h-(stairs-k-1)*0.4+0.042
				box(Vector3(9+2*k,top-0.8,60),Vector3(2,1.6,8),"c6ae88","solid")
				for s:int in [-1,1]:
					box(Vector3(9+2*k,top+0.33,60+s*3.8),Vector3(2,0.66,0.4),"877464","trim")
	else:
		box(Vector3(60,-2.36,60),Vector3(120,0.6,120),"337994","trim")
	preload("res://src/world/roads_city.gd").build(self)
	if index.x!=9:
		rise=Elevation.terrace(index)*1.2
		var first:=lights.size()
		preload("res://src/world/architecture.gd").build(self)
		for j in range(first,lights.size()):
			lights[j].y+=rise

func box(center:Vector3,size:Vector3,color:String,kind:String="solid",angle:float=0.0) -> void:
	center.y+=rise
	var basis:=Basis(Vector3.UP,angle)
	var t:=Transform3D(basis*Basis.from_scale(size),center)
	if kind=="solid" and lod==0:
		bounds.append(t*AABB(-Vector3.ONE*0.5,Vector3.ONE))
	var key:="brick" if kind in ["solid","trim"] else kind
	if lod==2: key="facade"
	if not batches.has(key): batches[key]=[]
	batches[key].append(t)
	batches[key].append(Color(color))

func sign(center:Vector3,caption:String,width:float,yaw:float) -> void:
	if lod==0 or width>=20 or caption.begins_with("DAILY NEWS") or caption.begins_with("PANTS?"):
		signs.append([center+Vector3.UP*rise,caption,width,yaw])

func beam(a:Vector3,b:Vector3,r:float,color:String) -> void:
	var j:=(b-a).normalized()
	var k:=Vector3.FORWARD if absf(j.z)<0.9 else Vector3.RIGHT
	var u:=j.cross(k).normalized()
	var key:="facade" if lod==2 else "brick"
	if not batches.has(key): batches[key]=[]
	batches[key].append(Transform3D(Basis(u*r,j*(a.distance_to(b)+0.04),u.cross(j)*r),(a+b)*0.5))
	batches[key].append(Color(color))


func _pad(x:int,z:int,w:int,d:int,h:float) -> void:
	box(Vector3(x+w*0.5,h*0.5-0.58,z+d*0.5),Vector3(w,h+1,d),"877464","trim")
	box(Vector3(x+w*0.5,h+0.028,z+d*0.5),Vector3(w,0.056,d),"b3a78e","trim")
