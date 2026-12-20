extends RefCounted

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
	if index.x!=9:
		box(Vector3(60,-0.6,60),Vector3(120,1,120),"878a83","trim")
	else:
		box(Vector3(60,-2.36,60),Vector3(120,0.6,120),"337994","trim")
	preload("res://src/world/roads_city.gd").build(self)
	if index.x!=9:
		preload("res://src/world/architecture.gd").build(self)

func box(center:Vector3,size:Vector3,color:String,kind:String="solid",angle:float=0.0) -> void:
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
	if lod==0: signs.append([center,caption,width,yaw])
