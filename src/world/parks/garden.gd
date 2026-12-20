extends RefCounted
const Flora:=preload("res://src/world/flora_library.gd")
const CREAM:="eeddbc"
const BRASS:="c9913d"
const SLATE:="46576a"
const COPPER:="16635a"
const WATER:="49acbc"
const SIDES:=[-1,1]

static func build(p:RefCounted) -> void:
	var id:int=p.index.x*7+p.index.y*13
	var x:=48+(id%3)*12
	p.box(Vector3(60,0.12,60),Vector3(102,0.12,102),"659440","trim")
	p.box(Vector3(60,0.21,60),Vector3(66,0.1,34),"277b9b","trim")
	var hub:=Vector3(18,0,60)
	_gazebo(p,hub,id)
	var basin:=Vector3(101,0,60)
	for k in 4:
		var r:=12-k*3
		p.box(basin+Vector3.UP*(k*1.35+0.44),Vector3(r,0.5,r),CREAM if k%2==0 else BRASS,"trim")
		p.box(basin+Vector3.UP*(k*1.35+0.76),Vector3(r-1,0.14,r-1),WATER,"trim")
	p.box(basin+Vector3.UP*2.7,Vector3(1,5.4,1),COPPER)
	p.box(basin+Vector3.UP*5.7,Vector3.ONE,BRASS,"glow")
	if p.lod==2:return
	for side:int in SIDES:
		var z:=60+side*26
		p.box(Vector3(60,0.25,z),Vector3(102,0.14,6),"caa36c","trim")
		for i in 12:
			Flora.tree(p,Vector3(15+i*8,0.15,60+side*(35+(i*5+id)%11)),id+i+side)
		if p.lod==1:continue
		for i in 50:
			var u:=11+i*2
			p.box(Vector3(u,0.33,z+side*2.5),Vector3(1.95,0.05,0.8),CREAM if i%2 else SLATE,"trim")
			var curve:=z+side*(8+5*sin(i*0.19+id))
			p.box(Vector3(u,0.25+(i%2)*0.012,curve),Vector3(2,0.15,3.8),"c08858","trim")
		for j in 6:
			var base:=Vector3(19+16*j,0,z-side*3.7)
			if absf(base.x-x)<7:continue
			Flora.flowers(p,base+Vector3(0,0,-side*3),id+j)
			p.box(base+Vector3.UP*2.3,Vector3(0.3,4.6,0.3),SLATE,"trim")
			p.box(base+Vector3.UP*4.9,Vector3(0.95,1.3,0.95),"ffdda4","glow")
			p.box(base+Vector3.UP*5.66,Vector3(1.3,0.28,1.3),COPPER,"trim")
			p.lights.append(base+Vector3.UP*4.9)
		var seat:=Vector3(60+24*side,1.1,60+22*side)
		p.box(seat,Vector3(5,0.32,1.7),"965932","trim")
		p.box(seat+Vector3(0,0.77,-side*0.78),Vector3(5,1.4,0.28),"965932","trim")
		for leg:int in SIDES:
			p.box(seat+Vector3(leg*2,-0.5,0),Vector3(0.35,1,1.4),SLATE,"trim")
	for i in 23:
		var y:=0.4+sin(i*PI/22)*2.65
		p.box(Vector3(x,y*0.5,38+i*2),Vector3(6,y,2),"af8253")
		for side:int in SIDES:
			p.box(Vector3(x+3*side,y+0.7,38+i*2),Vector3(0.32,1.4,0.32),CREAM,"trim")
			p.box(Vector3(x+3*side,y+1.4,38+i*2),Vector3(0.48,0.43,2),COPPER,"trim")
	if p.lod!=0:return
	p.lights.append(basin+Vector3.UP*5.7)
	for j in 8:
		var u:=Vector3.RIGHT.rotated(Vector3.UP,j*PI/4)
		for k in 3:
			p.box(basin+u*(0.8+1.45*k)+Vector3.UP*(4.1-1.35*k),Vector3(0.34,1.8,0.34),WATER,"glass")
		var duck:=Vector3(34+j*7,0.62,48+posmod(j*7+id,24))
		if absf(duck.x-x)<5:continue
		p.box(duck,Vector3(1.3,0.62,0.8),CREAM,"trim")
		p.box(duck+Vector3(0.46,0.56,0),Vector3.ONE*0.64,COPPER,"trim")
		p.box(duck+Vector3(0.94,0.51,0),Vector3(0.52,0.17,0.43),"fea326","trim")
		p.box(duck+Vector3(1.4,-0.29,1.2),Vector3(2.5,0.8,2.5),"739936","stud")
	for k in 6:
		p.box(Vector3(27+k*0.3,0.75+k*1.2,60),Vector3(9-k,1.2,14-k),SLATE if k%2 else "596961","trim")
		p.box(Vector3(31.67-k*0.2,0.9+k*1.2,60),Vector3(0.54,1.22,7-k*0.5),WATER,"trim")
	for j in 16:
		var reed:=Vector3(29+j*4,1,44+posmod(id+j,2)*32)
		if absf(reed.x-x)>4:
			p.box(reed,Vector3(0.23,1.7,0.23),"779441","trim")
			p.box(reed+Vector3.UP,Vector3(0.4,0.69,0.4),"844628","trim")

static func _gazebo(p:RefCounted,a:Vector3,id:int) -> void:
	var shade:String=[COPPER,"a73c36","355e89"][id%3]
	p.box(a+Vector3.UP*0.25,Vector3(14,0.29,14),CREAM,"trim")
	for j in 8:
		var base:=a+Vector3.RIGHT.rotated(Vector3.UP,j*PI/4)*6.15
		p.box(base+Vector3.UP*3.45,Vector3(0.7,6.9,0.7),CREAM)
		if p.lod==0:
			p.box(base+Vector3.UP*6.28,Vector3(1.4,0.46,1.4),BRASS,"trim")
	for k in 6:
		p.box(a+Vector3.UP*(7+k*0.71),Vector3(16-k*2,0.71,16-k*2),shade if k%3 else BRASS,"trim")
	if p.lod!=0:return
	for side:int in SIDES:
		var pole:=a+Vector3(0,0,9*side)
		p.box(pole+Vector3.UP*4,Vector3(0.25,8,0.25),SLATE,"trim")
		p.box(pole+Vector3(1.25,7.8,0),Vector3(2.6,0.18,0.2),BRASS,"trim")
		p.box(pole+Vector3(1.25,5.1,0),Vector3(2.2,5.3,0.14),shade,"trim")
		for j in 3:
			p.box(pole+Vector3(1.25,3.8+j*1.3,0),Vector3(0.84,0.84,0.21),CREAM if j%2 else BRASS,"trim",PI/4)
	p.box(a+Vector3.UP*5.97,Vector3(1.3,1.46,1.3),"ffdda4","glow")
	p.lights.append(a+Vector3.UP*5.97)
	p.box(a+Vector3.UP*1.13,Vector3(0.84,2,0.84),SLATE)
	p.box(a+Vector3.UP*2.1,Vector3(5,0.28,3),"955934","trim")
	for side:int in SIDES:
		p.box(a+Vector3(0,1.11,side*2.3),Vector3(5,0.25,1.2),"955934","trim")
		for leg:int in SIDES:
			p.box(a+Vector3(leg*2,0.73,side*2.3),Vector3(0.36,0.73,0.86),SLATE,"trim")
