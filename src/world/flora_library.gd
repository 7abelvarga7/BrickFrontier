extends RefCounted

# Oak, maple, cypress, willow, cherry, amber, pine, cedar, apple, beech, holly, juniper.
const FOLIAGE := ["367148","a83c25","1e523d","589148","ec8391","eba020","164937","30756a","5b8c2f","837931","19563a","557b63"]
const WIDTH := [3.4,2.7,1.3,3.8,3.4,2.6,3.0,2.8,2.5,2.1,1.8,1.25]
const HEIGHT := [4.6,4.0,2.2,5.7,3.8,4.9,2.1,3.1,3.4,5.2,1.9,1.4]

static func tree(p:RefCounted,a:Vector3,id:int) -> void:
	var kind:=posmod(id,12)
	var h:float=HEIGHT[kind]
	var w:float=WIDTH[kind]
	var layers:=6 if kind in [2,6,9] else 4
	var tone:=Color(FOLIAGE[kind])
	p.box(a+Vector3.UP*h*0.5,Vector3(1,h,1),"71402d")
	for i in layers:
		var r:=w*(1.0-i*0.12 if kind in [2,6,7,9,11] else [0.72,1.0,0.84,0.51][i] as float)
		var b:=a+Vector3(0,h+0.6+i*1.2,0)
		var c:=tone.lightened(i*0.036).to_html(false)
		p.box(b,Vector3(2*r,1.2,r),c,"trim")
		if p.lod!=0: continue
		for side:int in [-1,1]:
			p.box(b+Vector3(0,0,side*r*0.75),Vector3(r,1.2,r*0.5),c,"trim")
			p.box(b+Vector3(side*r*0.75,0.68,0),Vector3.ONE,c,"stud")
			if i==1 and kind in [4,8,10]:
				p.box(b+Vector3(side*r,-0.27,0.2),Vector3(0.65,0.55,0.62),"fff0de" if kind==4 else "ca2c26","trim")
	if kind==3 and p.lod==0:
		for j in 12:
			var length:=3.6+0.8*(j%3)
			var pos:=Vector3(0,h+1.6-length*0.5,0)
			pos+=Vector3.RIGHT.rotated(Vector3.UP,j*PI/6)*3.25
			p.box(a+pos,Vector3(0.55,length,0.55),"6a9631","trim")

static func flowers(p:RefCounted,a:Vector3,id:int) -> void:
	p.box(a+Vector3.UP*0.5,Vector3(6,1,1.8),"22563e","trim")
	for i in 6:
		var stem:=a+Vector3(i-2.5,1.34,sin(i*2.7)*0.43)
		p.box(stem,Vector3(0.15,0.75,0.15),"559636","trim")
		p.box(stem+Vector3.UP*0.42,Vector3(1.25,1.8,1.25),["f1b540","ed5b83","bc3b30","f8ecd0","8461ac"][posmod(id+(i>>1),5)],"stud")
