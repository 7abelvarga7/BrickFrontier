class_name RetainingWallBuilder
extends RefCounted

const Elevation:=preload("res://src/world/elevation_map.gd")
const Sockets:=preload("res://foundry/socket_system.gd")
const CAP:="bda16e"
const ASHLAR:="796856"

static func build(p:RefCounted)->void:
	var i:Vector2i=p.index
	if i.x==9 or Elevation.pass_road(i): return
	var h:=Elevation.terrace(i)*1.2
	var stairs:=Elevation.flights(i)
	# Outset faces project past the actual 8/112 terrain cut. No face
	# shares the terrain grid or a road tread plane.
	for side:int in [-1,1]:
		for vertical:bool in [false,true]:
			var normal:Vector3=(Vector3.RIGHT if vertical else Vector3.BACK)*side
			var axis:=Vector3.BACK if vertical else Vector3.RIGHT
			var origin:=Vector3(60,0,60)+normal*52.17
			var notch:=vertical and side==-1 and stairs>0
			var cut:=4 if notch else 0
			var pieces:Array[Vector2i]=[Vector2i(-52,-cut),Vector2i(cut,52)]
			if vertical and i.y==6 and i.x in [0,4,10,14]:
				pieces=[Vector2i(-52,-20),Vector2i(-12,-cut),Vector2i(cut,12),Vector2i(20,52)]
			for piece:Vector2i in pieces:
				var start:=origin+axis*piece.x
				var end:=origin+axis*piece.y
				var a:=(start+end)/2
				var base:=minf(_road(i,start),_road(i,end))
				if h-base<1.0: continue
				var height:=h-base+0.9
				var span:=piece.y-piece.x
				var size:=axis*span+normal.abs()*0.54
				p.box(a+Vector3.UP*(h-height/2),size+Vector3.UP*height,ASHLAR,"stone")
				p.box(a+normal*0.12+Vector3.UP*(h+0.19),size+normal.abs()*0.29+Vector3.UP*0.36,CAP,"trim")
				if p.lod!=0:continue
				for j in 3:
					if 11+j*16>=span:break
					var f:=start+axis*(6+j*16)
					var low:=_road(i,f)
					var depth:=h-low
					if depth<1:continue
					p.box(f+normal*0.27+Vector3.UP*(h-depth/2),axis*1.35+normal.abs()*0.73+Vector3.UP*depth,"614f45","trim")
					var vent:=f+axis*2+normal*0.3+Vector3.UP*(low+0.88)
					p.box(vent,axis*1.2+normal.abs()*0.18+Vector3.UP*0.51,"272d33","trim")
					for k in 3:
						p.box(vent+axis*(k-1)*0.32+normal*0.11,axis*0.065+normal.abs()*0.09+Vector3.UP*0.5,"7c8984","trim")
					if depth>3:
						var slot:=Sockets.socket(Sockets.Kind.FLOWERBOX_SLOT,Transform3D(Basis.IDENTITY,f+axis*4+normal*0.42+Vector3.UP*h),Vector3(2,3,2))
						var pose:=Sockets.snap(Transform3D.IDENTITY,slot.local)
						for k in 4:
							p.box(pose.origin+axis*(k%2)*0.5-Vector3.UP*(0.6*k+0.27),axis*1.6+normal.abs()*0.34+Vector3.UP*0.61,"25553d" if k%2 else "3b7241","trim")
	if stairs>0:
		var west:=_road(i,Vector3(0,0,60))
		var count:=96 if stairs==48 else stairs
		var run:=2.0*stairs/count
		for k in count:
			var top:=lerpf(west+0.38,h+0.042,float(k+1)/count)
			var x:=8+(k+0.5)*run
			p.box(Vector3(x,top-0.8,60),Vector3(run,1.6,8),"c6ae88","solid")
			for s:int in [-1,1]:
				p.box(Vector3(x,top+0.33,60+s*3.8),Vector3(run,0.66,0.4),"877464","trim")

static func _road(i:Vector2i,local:Vector3)->float:
	return Elevation.offset(60+i.x*120+local.x,-840+i.y*120+local.z)
