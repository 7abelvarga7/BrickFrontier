extends "res://src/world/kit.gd"

# Record exactly the same mould calls that feed the traffic MultiMeshes.
# No mesh or scene references enter the save. Each item retains a local pivot.
const Road:=preload("res://src/vehicles/fleet/road.gd")
const Parts:=preload("res://src/building/parts.gd")
var pieces:Array=[]
var model_id:=0
var ratio:=1.0
var has_frame:=false
var has_seat:=false

func plan(index:int)->Array:
	model_id=Road.FLEET[index]
	ratio=1.0 if model_id==2 else Road.VEHICLE_SCALE
	Road.assemble(model_id,self,self)
	return pieces

func box(pos:Vector3,size:Vector3,color:Color,rot:=Vector3.ZERO,glow:=false)->void:
	var module:=""
	if not has_frame and size.z>1.4 and size.y>0.38:
		module="Frame"
		has_frame=true
	elif not has_seat and pos.y>=1.22 and size.x>=0.6 and size.z>0.35:
		module="Seat"
		has_seat=true
	_record(pos,size,color,rot,glow,module,[])

func drum(pos:Vector3,radius:float,height:float,color:Color,rot:=Vector3.ZERO,glow:=false,top:=-1.0,sides:=16)->void:
	var module:=""
	if pos.y<0.7 and rot==Z:
		if radius<0.5:return # wheel modules include their own spinning hubs
		module="Steer" if pos.z<0 else "Drive"
	_record(pos,Vector3(radius*2,height,radius*2),color,rot,glow,module,[radius*ratio,height*ratio,top*ratio,sides])

func _record(pos:Vector3,size:Vector3,color:Color,rot:Vector3,glow:bool,module:String,drum_data:Array)->void:
	var orient:=Basis.from_euler(rot)
	var bounds:=(Transform3D(orient,Vector3.ZERO)*AABB(-size*0.5,size)).size*ratio
	var item:={"fleet":Road.FLEET.find(model_id),"pos":(pos-Vector3.UP)*ratio,
		"mould":{"dims":bounds,"size":size*ratio,"color":color,"rot":rot,"glow":glow,"drum":drum_data}}
	if module.is_empty():
		item.brick=Parts.make(Vector3i.ZERO,2 if drum_data.is_empty() else 11,0,Basis.IDENTITY,9)
	else:item.type=module
	pieces.append(item)
