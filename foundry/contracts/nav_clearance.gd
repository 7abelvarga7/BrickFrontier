class_name NavClearance
extends RefCounted

var bands:Dictionary={}
var broken:Dictionary={}
var splines:Dictionary={}
func reserve(kind:String, box:AABB)->void:
	if not bands.has(kind): bands[kind]=[]
	bands[kind].append(box)

func clear(box:AABB, exclude:Array=[])->bool:
	for kind:String in bands:
		if kind in exclude: continue
		for other:AABB in bands[kind]:
			if other.intersects(box): return false
	return true

func route(id:String, points:PackedVector3Array, stop_lines:PackedFloat32Array)->void:
	splines[id]={"points":points,"stops":stop_lines}

func break_road(pos:Vector3)->void:
	var key:=Vector3i((pos/8.0).floor())
	broken[key]=pos.y

func blocked(pos:Vector3)->bool:
	var cell:=Vector3i((pos/8.0).floor())
	for x in range(-1,2):
		for z in range(-1,2):
			for y in range(-1,2):
				var key:=cell+Vector3i(x,y,z)
				if broken.has(key) and absf(pos.y-broken[key])<4.0: return true
	return false
