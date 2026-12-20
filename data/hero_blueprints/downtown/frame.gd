extends RefCounted

# BuildingKit supplies the occupied street level under these open silhouettes.
const BASE := 7.2
const IRON := "37465f"
const GOLD := "ffbf09"
const ICE := "8cdbee"

static func twins(p:RefCounted,key:String,c:Vector3,s:Vector3,accent:String) -> void:
	var width:=s.x*0.35
	var rise:=s.y-BASE
	for side:int in [-1,1]:
		var foot:=c+Vector3(side*s.x*0.31,BASE,0)
		var shaft:=foot+Vector3.UP*rise*0.5
		p.tag(key+"core"+str(side),"concrete",false,true)
		p.box(shaft,Vector3(width-0.4,rise,s.z-1),"28518a","facade" if p.lod==2 else "solid")
		p.box(foot+Vector3.UP*(rise+1),Vector3(width,2,s.z),IRON,"trim")
		if p.lod==2: continue
		for edge:int in [-1,1]:
			p.tag(key+"pier"+str(Vector2i(side,edge)),"steel",false,true)
			p.box(shaft+Vector3(edge*(width-1)*0.5,0,0),Vector3(1,rise,s.z),"cbdff6")
			p.box(shaft+Vector3.BACK*edge*(s.z*0.5-0.36),Vector3(width-2,rise,0.2),ICE,"window")
		for y in range(5,int(rise),5):
			p.tag(key+"slab"+str(Vector2i(side,y)),"concrete",false,true)
			p.box(foot+Vector3.UP*y,Vector3(width,0.5,s.z+0.3),IRON)
	for level:float in [0.34,0.72]:
		_bridge(p,key+str(level),c+Vector3.UP*(BASE+rise*level),s,accent)

static func _bridge(p:RefCounted,key:String,bridge:Vector3,s:Vector3,accent:String)->void:
	var gap:=s.x*0.27
	p.tag(key+"skybridge","steel",false,true)
	p.box(bridge,Vector3(gap,6,9),ICE,"window")
	for side:int in [-1,1]:
		p.box(bridge+Vector3.UP*side*3,Vector3(gap+0.4,0.7,10),accent)
		if p.lod<2:
			for i in 4:
				var start:=bridge+Vector3((i-2)*gap/4,3 if i%2 else -3,side*4.65)
				p.beam(start,start+Vector3(gap/4,-6 if i%2 else 6,0),0.38,IRON)

static func octagon(p:RefCounted,key:String,c:Vector3,s:Vector3,accent:String) -> void:
	var r:=s.z*0.49
	var h:=s.y-BASE
	var shaft:=c+Vector3.UP*(BASE+h*0.5)
	p.tag(key+"core","concrete",false,true)
	p.box(shaft,Vector3(r,h,r),IRON)
	# Tangent panels meet at half the interior turn.
	var width:=2*r*tan(PI/8)
	for i in 8:
		var yaw:=i*PI/4
		var normal:=Vector3.BACK.rotated(Vector3.UP,yaw)
		p.tag(key+"pier"+str(i),"steel",false,true)
		p.box(shaft+normal*(r*0.75),Vector3(width,h,r*0.5),"233962","facade" if p.lod==2 else "solid",yaw)
		p.box(c+Vector3.UP*(s.y+2)+normal*r*0.94,Vector3(width,4,0.9),IRON,"trim",yaw)
		if p.lod==2: continue
		p.box(c+Vector3.UP*(s.y+3.4)+normal*r*0.94,Vector3(width,0.32,1),accent,"glow",yaw)
		p.box(shaft+normal*(r+0.1),Vector3(width-1,h,0.18),"387dac","window",yaw)
		p.box(shaft+normal*(r+0.28),Vector3(0.42,h,0.3),"98bfdf","trim",yaw)
	p.tag(key+"lantern","steel",false,true)
	var roof:=c+Vector3.UP*s.y
	p.shape("cylinder",roof+Vector3.UP*2,Vector3(r*1.65,5,r*1.65),IRON)
	p.shape("cone",roof+Vector3.UP*14,Vector3(6,23,6),IRON)
	p.box(roof+Vector3.UP*26,Vector3.ONE,"ff2730","glow")

static func site(p:RefCounted,key:String,c:Vector3,s:Vector3) -> void:
	var base:=c+Vector3.UP*BASE
	var h:=s.y-BASE
	var dx:=s.x*0.45
	var dz:=s.z*0.41
	p.tag(key+"core","concrete",false,true)
	p.box(base+Vector3.UP*h*0.5,Vector3(7,h,7),"9296a0")
	for i in range(-2,3):
		for side:int in [-1,1]:
			p.tag(key+"column"+str(Vector2i(i,side)),"steel",false,true)
			p.box(base+Vector3(i*dx*0.5,h*0.5,side*dz),Vector3(0.85,h,0.85),IRON)
	for level in range(5,int(h),5):
		var deck:=base+Vector3.UP*level
		p.tag(key+"slab"+str(level),"concrete",false,true)
		if level<h*0.75:
			p.box(deck,Vector3(s.x,0.62,s.z),"c1bbc1")
		else:
			for i in range(-2,3):
				p.box(deck+Vector3.RIGHT*i*dx*0.5,Vector3(0.65,0.8,dz*2),IRON)
		for side:int in [-1,1]:
			p.box(deck+Vector3.BACK*side*dz,Vector3(dx*2+1,0.95,0.8),"be512d")
		if p.lod==0:
			var scaffold:=deck+Vector3(dx-4,0,-s.z*0.5-0.75)
			p.box(scaffold,Vector3(8,0.32,1.8),"bc8350")
			for side:int in [-1,1]:
				var bolt:=scaffold+Vector3(side*4,0,-0.8)
				p.beam(bolt,bolt+Vector3.DOWN*5,0.21,ICE)
				p.beam(bolt,bolt+Vector3(-side*8,-5,0),0.16,ICE)
	p.tag(key+"crane","steel",false,true)
	var mast:=base+Vector3(-dx*0.5,h+9,dz)
	var start:=mast-Vector3.UP*18
	for side:int in [-1,1]:
		p.box(start+Vector3(side*1,12,0),Vector3(0.5,24,1),GOLD)
		p.box(mast+Vector3(6,side*0.8,0),Vector3(30,0.45,1.1),GOLD)
	if p.lod<2:
		for i in 12:
			var bolt:=start+Vector3(1 if i%2 else -1,i*2,0)
			p.beam(bolt,bolt+Vector3(-2 if i%2 else 2,2,0),0.36,GOLD)
		for i in 15:
			var bolt:=mast+Vector3(i*2-9,0.8 if i%2 else -0.8,0)
			p.beam(bolt,bolt+Vector3(2,-1.6 if i%2 else 1.6,0),0.28,GOLD)
		p.beam(mast+Vector3.UP*6,mast+Vector3.RIGHT*20,0.18,IRON)
		p.beam(mast+Vector3.UP*6,mast+Vector3.LEFT*8,0.18,IRON)
	p.box(mast+Vector3(-7,-2,0),Vector3(4,2,3),IRON)
	p.box(mast+Vector3(2,2,0),Vector3(3,2,2),ICE,"glass")
	p.box(mast+Vector3.UP*6,Vector3.ONE,"ff870c","glow")
	var hook:=mast+Vector3(18,-4,0)
	p.beam(hook,hook+Vector3.UP*4,0.17,IRON)
	for side:int in [-1,1]:
		p.beam(hook,hook+Vector3(side*3,-2,0),0.16,IRON)
		p.box(c+Vector3(side*dx,s.y,-dz),Vector3.ONE,"ff9b0f","glow")
	p.box(hook+Vector3.DOWN*2.5,Vector3(8,1,2),"cd4423")
