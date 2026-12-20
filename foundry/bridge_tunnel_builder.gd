class_name BridgeTunnelBuilder
extends RefCounted

const Elevation:=preload("res://src/world/elevation_map.gd")
const STONE := "a6a9a2"
const STEEL := "384757"
const PAINT := "fff1cf"
const ROAD := "3d444e"

static func build(p:RefCounted)->void:
	if p.index.x==9: _waterfront(p)
	if Elevation.pass_road(p.index): _tunnel(p)

# Terrace tunnel spans the first level section and is shouldered on both banks.
static func _tunnel(p:RefCounted)->void:
	var h:=Elevation.junction(p.index)*1.2+(Elevation.junction(p.index+Vector2i.ONE)-Elevation.junction(p.index))*0.2
	for s:int in [-1,1]:
		var sill:=Vector3(60,h,24+s*8.5)
		p.box(sill+Vector3.UP*4,Vector3(24,8,2.5),STONE,"stone")
		for j in 5:
			p.box(sill+Vector3(0,8.5+j,-s*(j+1)*1.38),Vector3(24,1,2.5),"947457","trim")
		p.box(sill+Vector3(0,5,s*2.6),Vector3(22,10,3),"645848","trim")
		p.box(sill+Vector3(0,10.3,s*2.6),Vector3(22,0.6,3),"4d7741","trim")
	p.box(Vector3(60,h+13.5,24),Vector3(24,1,18),STONE)
	p.box(Vector3(60,h+14.25,24),Vector3(24,0.5,18),"34764f","trim")

static func _waterfront(p:RefCounted) -> void:
	for s:int in [-1,1]:
		for t in range(8,112,4):
			var z:float=p.index.y*120-840+t+2
			var left:=_bank(z-2,s)
			var right:=_bank(z+2,s)
			var dx:=right-left
			var x:=(right+left)/2
			_quay(p,Vector3(x,0.19,t+2),Vector3(6,0.38,4),dx,STONE,"solid","sidewalk")
			_quay(p,Vector3(x+s*6,0.02,t+2),Vector3(6,0.4,4),dx,ROAD,"road","road")
			for tier in 3:
				var depth:=-Elevation.BED/3
				_quay(p,Vector3(x-s*(2-tier*0.1),-(tier+0.5)*depth,t+2),Vector3(1+0.2*tier,depth,4),dx,STONE,"stone","wall")
			_quay(p,Vector3(x+s*2.9,0.38,t+2),Vector3(0.2,0.16,4),dx,STONE,"trim","curb")
			var width:=absf(x-60.0)
			var garden:=43.0-width
			if garden>0.05:
				var patch:=x+s*(9+garden*0.5)
				p.box(Vector3(patch,-0.46,t+2),Vector3(garden,1.04,4),"426738","trim")
				if garden>6 and t%20==8 and p.lod<2 and p.index.y!=6:
					preload("res://src/world/flora_library.gd").tree(p,Vector3(patch,0.06,t+2),t+p.index.y)
			if p.lod==0 and t%8==0:
				_quay(p,Vector3(x+s*6,0.24,t+2),Vector3(0.17,0.02,3),dx*0.75,PAINT,"trim","")
		if p.lod==2:continue
		p.tag("bridge/arch_%d"%s,"bridge",false,true)
		var at:=Vector3(39,0.38,s*7.7)
		if p.index.y%2==1:
			for x:int in [39,81]:
				p.box(Vector3(x,4.4,s*7.7),Vector3(1.2,8.8,1.2),STEEL)
			at.y+=8.0
		var prev:=at
		for j in range(1,15):
			var t:=j/14.0
			var nxt:=at+Vector3(42*t,(25*t*(1-t) if p.index.y%2==0 else -20.0*t*(1-t)),0)
			p.beam(prev,nxt,1.2 if p.index.y%2==0 else 0.6,STONE)
			if j%2==1:
				p.box(Vector3(nxt.x,nxt.y/2,nxt.z),Vector3(0.18,nxt.y,0.18),STEEL,"trim")
			prev=nxt
		p.box(Vector3(60,-0.36,s*7.7),Vector3(104,0.8,0.6),STONE,"trim")
		for x:int in [39,81]:
			p.tag("bridge/pier_%d_%d"%[x,s],"bridge",true,true)
			p.nav.reserve("pier",AABB(Vector3(x-1.5,-12.45,s*7.25-1.5),Vector3(3,12.5,3)))
			p.box(Vector3(x,-6.2,s*7.25),Vector3(3,12.5,3),STONE)
		p.tag("","")
		if p.index.y in [7,8]:
			p.box(Vector3(60+s*33,0.07,65),Vector3(22,0.3,4),"907560")
	p.tag("","")

static func _bank(z:float,side:int)->float:
	return clampf(Elevation.channel_center(z)-1140+side*(Elevation.channel_radius(z)+1),17,103)

static func _quay(p:RefCounted,at:Vector3,size:Vector3,dx:float,color:String,kind:String,band:String)->void:
	var basis:=Basis.from_scale(size)
	basis.z.x=dx
	var t:=Transform3D(basis,at)
	p.tag("quay/%s"%at,"road" if kind=="road" else "stone",true,true)
	if not band.is_empty(): p.nav.reserve(band,t*AABB(-Vector3.ONE*0.5,Vector3.ONE))
	p.slope(t,color,kind)
	p.tag("","")
