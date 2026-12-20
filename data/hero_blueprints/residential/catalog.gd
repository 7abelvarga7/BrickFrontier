extends RefCounted

const IRON := "303f4b"

static func entries() -> Array:
	return [
		{"id":"brick_apartments","title":"Railway Brick Apartments","style":"apartment","roof":"flat","floors":5,"palette":["a74630","f0d7b1","334957"],"storefront":false},
		{"id":"victorian_bay","title":"Victorian Bay Townhouse","style":"victorian","roof":"gable","floors":3,"palette":["507962","fff2d6","ae543a"],"storefront":false},
		{"id":"porch_duplex","title":"Picket Lane Duplex","style":"duplex","roof":"hip","floors":2,"palette":["4a6886","ffebc9","9c5037"],"storefront":false},
		{"id":"corner_laundry","title":"Corner Laundromat and Bodega","style":"shop","roof":"flat","floors":3,"palette":["cab582","f9f0cf","366b68"],"sign":"WASH + MART","fixed_sign":true},
		{"id":"mansard_row","title":"Chestnut Row","style":"rowhouse","roof":"mansard","floors":4,"palette":["733529","e2ccb3","435168"],"storefront":false}
	]

static func detail(p:RefCounted, hero:Dictionary, center:Vector3, size:Vector3) -> void:
	if p.lod == 2: return
	var front := center + Vector3.FORWARD * size.z * 0.5
	var roof := center + Vector3.UP * size.y
	var trim:String = hero.palette[1]
	var accent:String = hero.palette[2]
	var key:String = hero.id + ":" + str(center) + "/"
	match hero.id:
		"brick_apartments":
			if hero.roof=="flat":
				p.tag(key+"garden","wood")
				for i in 3:
					var bed:=roof+Vector3(i*5-5,0.62,-8)
					p.box(bed,Vector3(4.5,1.36,6),"865337","trim")
					p.box(bed+Vector3.UP,Vector3(4,0.84,5.6),"43874d","studded")
					if p.lod==0:
						for j in 4:
							p.box(bed+Vector3(0,1.55,j*1.24-1.86),Vector3(3.2,0.52,0.73),"ffc149" if j%2 else "c73339","studded")
			# Shared water tower with four legs and a copper rain cap.
			var base := roof + Vector3(size.x*0.23,0,size.z*0.24)
			p.tag(key+"trestle","steel",false,true)
			for i:int in [-1,1]:
				for j:int in [-1,1]:
					p.box(base+Vector3(i*1.35,1,j*1.35),Vector3(0.32,2,0.32),IRON)
			p.box(base+Vector3.UP*2,Vector3(4.5,0.28,4.5),IRON)
			p.tag(key+"cistern","wood")
			p.shape("cylinder",base+Vector3.UP*4,Vector3(4,4,4),"a56842")
			for y:float in [2.4,5.6]:
				p.shape("cylinder",base+Vector3.UP*y,Vector3(4.12,0.22,4.12),IRON,"trim")
			p.shape("cone",base+Vector3.UP*6.6,Vector3(4.5,1.2,4.5),"548884")
		"victorian_bay":
			for side:int in [-1,1]:
				var bay := front+Vector3(side*size.x*0.31,0,-0.75)
				for level in int(hero.floors):
					var h := size.y / float(hero.floors)
					var at := bay+Vector3.UP*level*h
					p.tag(key+"bay%d/%d" % [side,level],"brick",level==0,true)
					p.box(at+Vector3.UP*h*0.5,Vector3(3.7,h,1.6),trim)
					p.box(at+Vector3.UP*(h-0.18),Vector3(4.2,0.36,2.1),accent)
					p.tag(key+"sash%d/%d" % [side,level],"glass")
					for j in range(-1,2):
						p.box(at+Vector3(1.13*j,h*0.52,-0.84),Vector3(1,h*0.63,0.1),"699ca8","glass")
				p.shape("cone",bay+Vector3.UP*(size.y+1),Vector3(5,2,4),accent,"trim")
		"porch_duplex":
			p.tag(key+"porch","wood",true,true)
			p.box(front+Vector3(0,0.16,-1),Vector3(size.x*0.87,0.32,2),trim)
			for i in range(-2,3):
				p.box(front+Vector3(size.x*0.2*i,1.98,-1.7),Vector3(0.24,3.4,0.24),trim)
			p.tag(key+"canopy","wood")
			p.shape("wedge",front+Vector3(0,3.98,-1.04),Vector3(size.x*0.91,0.74,2.26),accent)
			for side:int in [-1,1]:
				p.tag(key+"picket%d"%side,"wood",true)
				var rail := front+Vector3(side*size.x*0.31,0,-2.86)
				p.box(rail+Vector3.UP*0.72,Vector3(size.x*0.36,0.16,0.12),trim)
				for i in range(-5,6):
					var post := rail+Vector3(size.x*0.034*i,0.59,0)
					p.box(post,Vector3(0.24,1.18,0.16),trim,"trim")
					p.shape("cone",post+Vector3.UP*0.69,Vector3(0.27,0.2,0.21),accent,"trim")
		"corner_laundry":
			for i in 3:
				p.tag(key+"washer%d"%i,"steel",true)
				var unit := front+Vector3(-size.x*0.40+i*1.65,0.89,-0.63)
				p.box(unit,Vector3(1.58,1.78,1.3),trim)
				p.box(unit+Vector3(0,0.6,-0.69),Vector3(1.5,0.32,0.1),accent,"trim")
				for j in 10:
					var phase := TAU*j/10.0
					p.box(unit+Vector3(cos(phase)*0.46,sin(phase)*0.46-0.12,-0.7),Vector3(0.26,0.26,0.11),IRON,"trim")
		"mansard_row":
			for side:int in [-1,1]:
				var edge := front+Vector3(size.x*0.3*side,size.y*0.72,-0.82)
				p.tag(key+"balustrade%d"%side,"steel")
				p.box(edge,Vector3(5,0.25,1.8),trim)
				p.box(edge+Vector3(0,1.12,-0.8),Vector3(5,0.1,0.1),IRON,"trim")
				for i in range(-5,6):
					p.box(edge+Vector3(0.48*i,0.56,-0.8),Vector3(0.09,1.12,0.09),IRON,"trim")
	p.tag("","")
