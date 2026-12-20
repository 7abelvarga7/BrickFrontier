class_name RetainingWallBuilder
extends RefCounted

const Elevation:=preload("res://src/world/elevation_map.gd")
const CAP:="bda16e"
const ASHLAR:="796856"

static func build(p:RefCounted)->void:
	var i:Vector2i=p.index
	if i.x==9 or Elevation.pass_road(i) or i==Elevation.BLUFF: return
	var h:=Elevation.terrace(i)*1.2
	var stairs:=Elevation.flights(i)
	for side:int in [-1,1]:
		for vertical:bool in [false,true]:
			var normal:Vector3=(Vector3.RIGHT if vertical else Vector3.BACK)*side
			var axis:=Vector3.BACK if vertical else Vector3.RIGHT
			var origin:=Vector3(60,0,60)+normal*51.80
			for j in range(-48,48,8):
				if vertical and side==-1 and stairs>0 and absi(j+4)<=4: continue
				if vertical and i.y==6 and i.x in [0,4,10,14] and absi(j+4)<=20: continue
				var at:=origin+axis*(j+4)
				var street:=_road(i,at)
				var delta:=h-street
				if delta<1: continue
				var tiers:=ceili(delta/3.6)
				var rise:=delta/tiers
				var run:=6.0/tiers
				for tier in tiers:
					var foot:=at-normal*tier*run+Vector3.UP*(street+tier*rise)
					var size:=axis*8+normal.abs()*0.38+Vector3.UP*(rise+0.38)
					var center:=foot+Vector3.UP*(rise-0.38)*0.5
					p.tag("wall_%d_%s_%d/%d"%[side,vertical,j,tier],"stone",tier==0,true)
					p.nav.reserve("wall",AABB(center-size/2,size))
					p.box(center,size,ASHLAR,"stone")
					var lip:=foot+Vector3.UP*rise
					p.box(lip+Vector3.UP*0.09,axis*8+normal.abs()*0.48+Vector3.UP*0.18,CAP,"trim")
					if p.lod!=0 or rise<2.4: continue
					p.shape("arch",lip-Vector3.UP*(rise/2)+normal*0.20,Vector3(4,rise-0.28,0.12),"58493e","trim",PI/2 if vertical else 0)
					p.box(lip-normal*0.7+Vector3.UP*0.38,axis*6.8+normal.abs()*0.85+Vector3.UP*0.78,"417039","trim")
					for post in 4:
						p.box(lip+axis*(2*post-3)+Vector3.UP*0.45,axis*0.2+normal.abs()*0.2+Vector3.UP*0.9,CAP,"trim")
					p.box(lip+Vector3.UP*0.94,axis*8+normal.abs()*0.22+Vector3.UP*0.12,CAP,"trim")
	if stairs>0:
		p.tag("wall_west/stairs","stone",true,true)
		var west:=_road(i,Vector3(0,0,60))
		var count:=96 if stairs==48 else stairs
		var run:=2.0*stairs/count
		p.nav.reserve("stairs",AABB(Vector3(8,west,56),Vector3(run*count,h-west+1,8)))
		for k in count:
			var top:=lerpf(west+0.38,h+0.042,float(k+1)/count)
			var x:=8+(k+0.5)*run
			p.box(Vector3(x,top-0.8,60),Vector3(run,1.6,8),"c6ae88","solid")
			for s:int in [-1,1]:
				p.box(Vector3(x,top+0.33,60+s*3.8),Vector3(run,0.66,0.4),"877464","trim")
	p.tag("","")

static func _road(i:Vector2i,local:Vector3)->float:
	return Elevation.offset(60+i.x*120+local.x,-840+i.y*120+local.z)
