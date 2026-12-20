extends RefCounted

const Kit := preload("res://foundry/building_kit.gd")
const STEEL := "36495a"
const GOLD := "ffb42c"

static func entries() -> Array:
	return [
		{"id":"foundry_mill","title":"Red Brick Foundry Mill","style":"mill","roof":"flat","floors":3,"palette":["893f30","d9b393","4a5461"],"sign":"IRONWORKS"},
		{"id":"container_terminal","title":"Steel Gantry Container Terminal","style":"gantry","roof":"flat","floors":3,"palette":["2b4964","eccaa4","ef6926"],"sign":"TIDE CARGO","open_site":true},
		{"id":"fuel_spheres","title":"Fuel Sphere Tank Farm","style":"tank","roof":"dome","floors":3,"palette":["525364","d2dfdb","cc452e"],"sign":"GULF FUEL","open_site":true},
		{"id":"substation","title":"Power Substation","style":"utility","roof":"flat","floors":2,"palette":["646b3d","c3d6c6","ffcb32"],"sign":"GRID POWER","open_site":true},
		{"id":"harbor_warehouse","title":"Timber and Brick Harbor Warehouse","style":"warehouse","roof":"gable","floors":2,"palette":["703f33","dcba84","337574"],"sign":"OAK WHARF"},
		{"id":"active_yard","title":"Ground Construction Yard","style":"construction","roof":"flat","floors":3,"palette":["ac5023","c3baa8","ffb42c"],"sign":"PILE DRIVER","open_site":true},
		{"id":"sawtooth_workshop","title":"Sawtooth Workshop","style":"workshop","roof":"sawtooth","floors":2,"palette":["305675","e8d7af","395d5f"],"sign":"RIVET LAB","max_per_block":1}
	]

static func detail(p:RefCounted, hero:Dictionary, center:Vector3, size:Vector3) -> void:
	var key:String = hero.id + ":" + str(center) + "/"
	var trim:String = hero.palette[1]
	var accent:String = hero.palette[2]
	var front := center + Vector3.FORWARD*size.z*0.5
	if hero.get("open_site",false):
		p.tag(key+"yard","stone",true,true)
		p.box(center+Vector3.UP*0.06,Vector3(size.x,0.12,size.z),"777d7a")
		if p.lod < 2:
			for side:int in [-1,1]:
				p.tag(key+"gate%d"%side,"steel",true,true)
				p.box(front+Vector3(7*side,3.2,0),Vector3(0.5,6.4,0.5),STEEL)
			p.tag(key+"header","steel")
			Kit.proud_sign_frame(p,front,hero.sign,15,accent)
	elif p.lod == 2: return
	match hero.id:
		"foundry_mill":
			if p.lod<2:
				p.tag(key+"monitor","steel")
				for i in 4:
					var light:=center+Vector3(i*8-12,size.y+0.88,-4)
					p.box(light,Vector3(7,1.9,5),STEEL,"trim")
					p.box(light+Vector3.UP,Vector3(6.6,0.34,4.6),"9cc4cd","glass")
					p.box(light+Vector3.UP*1.18,Vector3(0.21,0.12,4.8),trim,"trim")
			for i in 2:
				var base := center+Vector3((i-0.5)*12,size.y,size.z*0.22)
				p.tag(key+"stack%d"%i,"brick")
				p.shape("cylinder",base+Vector3.UP*7,Vector3(3.3,14,3.3),hero.palette[0])
				for j in 3:
					p.shape("cylinder",base+Vector3.UP*(13.5-j*1.6),Vector3(3.46,0.58,3.46),trim,"trim")
				p.shape("cylinder",base+Vector3.UP*14.1,Vector3(2.84,0.22,2.84),STEEL,"trim")
		"container_terminal":
			for side:int in [-1,1]:
				p.tag(key+"leg%d"%side,"steel",true,true)
				var leg := center+Vector3.RIGHT*side*15
				p.box(leg+Vector3.UP*0.46,Vector3(3,0.92,12),STEEL)
				p.box(leg+Vector3.UP*8,Vector3(1.6,15,2),accent)
				for k:int in [-1,1]:
					p.beam(leg+Vector3(0,0.92,k*5),leg+Vector3.UP*10,0.72,accent)
			p.tag(key+"hoist","steel")
			p.box(center+Vector3.UP*15.8,Vector3(37,1.56,2.4),accent)
			p.box(center+Vector3(-6,14,0),Vector3(4,2,3),STEEL)
			for i in 3:
				for j in i+1:
					p.tag(key+"cargo%d/%d"%[i,j],"steel",j==0,true)
					var crate := center+Vector3(9*(i-1),1.62+3*j,0)
					p.box(crate,Vector3(8.7,3,4),[accent,trim,"287978"][(i+j)%3])
					if p.lod == 0:
						for k in 8:
							p.box(crate+Vector3(k-3.5,0,-2.05),Vector3(0.12,2.8,0.13),STEEL,"trim")
		"fuel_spheres":
			for i in 3:
				var at := center+Vector3.RIGHT*(i-1)*12
				p.tag(key+"cradle%d"%i,"steel",true,true)
				for side:int in [-1,1]:
					p.box(at+Vector3(side*3,2.5,0),Vector3(0.84,5,1.5),STEEL)
				p.tag(key+"vessel%d"%i,"steel")
				var shell := Vector3(10,5,10)
				p.shape("dome",at+Vector3.UP*10.5,shell,trim)
				var lower := Basis(Vector3.RIGHT,PI)*Basis.from_scale(shell)
				p.slope(Transform3D(lower,at+Vector3.UP*5.5),trim,"solid","dome")
				p.shape("cylinder",at+Vector3.UP*8,Vector3(10.2,0.78,10.2),accent,"trim")
				p.shape("cylinder",at+Vector3.UP*13.25,Vector3(1.8,0.6,1.8),STEEL)
		"substation":
			for i in 4:
				var at := center+Vector3.RIGHT*(i-1.5)*8
				p.tag(key+"transformer%d"%i,"steel",true,true)
				p.box(at+Vector3.UP*2.15,Vector3(6,4.2,7),hero.palette[0])
				for j in 7:
					p.box(at+Vector3(0,0.65+j*0.48,-3.6),Vector3(5,0.23,0.32),trim,"trim")
				for j in range(-1,2):
					var post := at+Vector3.BACK*2*j
					p.tag(key+"insulator%d/%d"%[i,j],"steel")
					p.shape("cylinder",post+Vector3.UP*6,Vector3(0.5,3.6,0.5),STEEL)
					for k in 4:
						p.shape("cylinder",post+Vector3.UP*(5.2+k*0.6),Vector3(1.2,0.25,1.2),trim,"trim")
					if i>0: p.beam(post+Vector3.UP*7.8,post+Vector3(-8,7.8,0),0.18,accent)
		"harbor_warehouse":
			for side:int in [-1,1]:
				var door := front+Vector3.RIGHT*size.x*0.33*side
				p.tag(key+"doors%d"%side,"wood",true)
				for i in 8:
					p.box(door+Vector3(i-3.5,1.75,-0.5),Vector3(0.96,3.5,0.4),"975637")
				for k:int in [-1,1]:
					p.beam(door+Vector3(-3.9*k,0.12,-0.78),door+Vector3(3.9*k,3.38,-0.78),0.26,trim)
		"active_yard":
			for i in 3:
				for j in 2:
					p.tag(key+"pier%d/%d"%[i,j],"stone",true,true)
					p.box(center+Vector3(7*i-13,2.6,8*j-4),Vector3(1.2,5.2,1.2),trim)
			p.tag(key+"slab","stone",false,true)
			p.box(center+Vector3(-6,5.42,0),Vector3(16,0.52,10),trim)
			var mast := center+Vector3.RIGHT*10
			p.tag(key+"mast","steel",true,true)
			p.box(mast+Vector3.UP*9,Vector3(1.7,18,1.7),GOLD)
			p.box(mast+Vector3.UP*16,Vector3(3.6,2.2,3.6),STEEL)
			p.tag(key+"jib","steel")
			p.box(mast+Vector3(-9,18,0),Vector3(33,1.25,1.8),GOLD)
			p.box(mast+Vector3(5.5,16.3,0),Vector3(3,2.3,3),trim)
			p.beam(mast+Vector3(-19,18,0),mast+Vector3(-19,9,0),0.18,STEEL)
			p.box(mast+Vector3(-19,9,0),Vector3(1.5,1.1,1),accent)
		"sawtooth_workshop":
			for i in 5:
				p.tag(key+"vent%d"%i,"steel")
				var vent := front+Vector3((i-2)*7,size.y-1.48,-0.5)
				p.box(vent,Vector3(5,1.8,1),STEEL)
				for j in 4:
					p.box(vent+Vector3(0,j*0.4-0.6,-0.55),Vector3(4.7,0.15,0.18),trim,"trim")
	p.tag("","")
