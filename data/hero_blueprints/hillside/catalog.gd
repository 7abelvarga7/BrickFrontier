extends RefCounted

static func entries() -> Array:
	return [
		{"id":"columned_villa","title":"Cypress Hill Villa","style":"neoclassical","roof":"hip","floors":2,"palette":["d8bf91","fff3d4","935035"],"storefront":false},
		{"id":"glass_mansion","title":"Infinity Terrace","style":"modernist","roof":"flat","floors":3,"palette":["73938b","e9e5d7","294960"],"storefront":false},
		{"id":"tudor_manor","title":"Briarwall Manor","style":"tudor","roof":"gable","floors":3,"palette":["decfb1","56392e","435568"],"storefront":false}
	]

static func detail(p:RefCounted, hero:Dictionary, center:Vector3, size:Vector3) -> void:
	if p.lod == 2: return
	var front := center + Vector3.FORWARD*size.z*0.5
	var key:String = hero.id + ":" + str(center) + "/"
	var trim:String = hero.palette[1]
	var accent:String = hero.palette[2]
	match hero.id:
		"columned_villa":
			var w := size.x*0.76
			p.tag(key+"steps","stone",true,true)
			for i in 3:
				p.box(front+Vector3(0,0.12+i*0.24,-1.62+i*0.16),Vector3(w-i*0.5,0.24,3.3-i*0.32),trim)
			for i in 6:
				var col := front+Vector3((i-2.5)*(w-3)/5.0,0,-1.88)
				p.tag(key+"shaft%d"%i,"stone",false,true)
				p.shape("cylinder",col+Vector3.UP*(size.y*0.5+0.12),Vector3(1,size.y-1.2,1),trim)
				for y:float in [0.92,size.y-0.7]:
					p.box(col+Vector3.UP*y,Vector3(1.48,0.47,1.48),trim)
			p.tag(key+"portico","stone")
			p.box(front+Vector3(0,size.y-0.25,-1.36),Vector3(w,0.5,2.88),trim)
			p.box(front+Vector3(0,size.y+0.12,-1.36),Vector3(w+0.5,0.24,3),accent)
		"glass_mansion":
			# The pool's transparent downhill edge sits on the low garden terrace.
			var deck := center+Vector3(size.x*0.5,0,0)
			for i in 3:
				p.tag(key+"terrace%d"%i,"stone",true,true)
				var h := 1.65-i*0.5
				p.box(deck+Vector3(4.95+i*0.77,h*0.5,0),Vector3(0.78,h,size.z),trim)
			p.tag(key+"basin","stone",true,true)
			p.box(deck+Vector3(2.28,0.74,0),Vector3(4.56,1.48,size.z),accent)
			p.tag(key+"overflow","glass")
			p.box(deck+Vector3(2.28,1.63,0),Vector3(4.56,0.3,size.z-0.32),"30c2cb","glass")
			p.box(deck+Vector3(4.58,1.41,0),Vector3(0.13,0.77,size.z),"8ae0e2","glass")
			for i in int(hero.floors):
				var h := size.y / float(hero.floors)
				var at := front+Vector3(0,h*i,0)
				p.tag(key+"ribbon%d"%i,"glass")
				p.box(at+Vector3(0,h*0.55,-0.41),Vector3(size.x*0.94,h*0.77,0.2),"548699","glass")
				p.tag(key+"overhang%d"%i,"stone")
				p.box(at+Vector3(0,h,-1.12),Vector3(size.x+1,0.42,2.4),trim)
		"tudor_manor":
			var tower := front+Vector3(size.x*0.5,0,1.9)
			p.tag(key+"turret","stone",true,true)
			p.shape("cylinder",tower+Vector3.UP*(size.y*0.5+1),Vector3(6,size.y+2,6),"a18b72")
			p.tag(key+"spire","wood")
			p.shape("cone",tower+Vector3.UP*(size.y+5),Vector3(7,6,7),accent)
			for i in 8:
				var angle := TAU*i/8.0
				p.box(tower+Vector3(sin(angle)*2.97,size.y,cos(angle)*2.97),Vector3(0.78,1.63,0.15),"345168","glass",angle)
			p.tag(key+"timbers","wood")
			for i in range(-3,3):
				var at := front+Vector3(i*size.x*0.13,size.y-4,-0.45)
				p.beam(at,at+Vector3(size.x*0.065,3.8,0),0.29,trim)
				p.beam(at+Vector3(size.x*0.065,3.8,0),at+Vector3(size.x*0.13,0,0),0.29,trim)
			var garden := center-Vector3.RIGHT*(size.x*0.5+3)
			p.tag(key+"wall","stone",true,true)
			p.box(garden+Vector3(-2.8,0.81,0),Vector3(0.4,1.62,size.z),"9c7961")
			for side:int in [-1,1]:
				p.box(garden+Vector3(0,0.81,side*(size.z*0.5-0.2)),Vector3(6,1.62,0.4),"9c7961")
			for i in 5:
				p.tag(key+"topiary%d"%i,"wood",true)
				var at := garden+Vector3(0,0,(i-2)*size.z*0.17)
				p.shape("cylinder",at+Vector3.UP*0.68,Vector3(0.39,1.36,0.39),trim)
				p.shape("dome",at+Vector3.UP*1.98,Vector3(2.45,1.8,2.45),"436736","trim")
	p.tag("","")
