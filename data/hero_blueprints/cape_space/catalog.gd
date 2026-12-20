extends RefCounted

const Plan := preload("res://world/bricksburg_plan.gd")
const Kit := preload("res://foundry/building_kit.gd")
const INK := "21354b"

static func entries() -> Array:
	return [
		{"id":"repairs","title":"Retro Orbital Repairs","style":"service","roof":"airlock","floors":2,"palette":["2b5872","f6e5cb","ff7628"],"sign":"REPAIRS","fixed_sign":true},
		{"id":"supply","title":"Starport Supply","style":"supply","roof":"flat","floors":2,"palette":["306963","e2dcc8","5fe0e5"],"sign":"SUPPLY","fixed_sign":true},
		{"id":"rocket_launchpad","title":"Rocket Launchpad","style":"launch","roof":"cone","floors":5,"palette":["485879","ebe8dc","e86023"],"sign":"LAUNCH","open_site":true,"fixed_sign":true},
		{"id":"workshop_gate","title":"Five Bay Workshop Gate","style":"hangar","roof":"flat","floors":2,"palette":["904d29","f8ecd5","f2b138"],"sign":"WORKSHOP","fixed_sign":true},
		{"id":"nova_anchor","title":"Nova","style":"quest","roof":"flat","floors":1,"palette":["2b5872","ecf4ef","5fe0e5"],"open_site":true,"anchor":Plan.NOVA,"soft_protected":true,"restorable":true}
	]

static func detail(p:RefCounted, hero:Dictionary, center:Vector3, size:Vector3) -> void:
	var key:String = hero.id + ":" + str(center) + "/"
	var trim:String = hero.palette[1]
	var accent:String = hero.palette[2]
	var front := center + Vector3.FORWARD*size.z*0.5
	if p.lod == 2 and not hero.get("open_site",false): return
	match hero.id:
		"repairs":
			for side:int in [-1,1]:
				var pod := front+Vector3(size.x*0.39*side,0,-0.87)
				p.tag(key+"compressor%d"%side,"steel",true,true)
				p.shape("cylinder",pod+Vector3.UP*3.4,Vector3(2.4,6.8,2.4),trim)
				for i in 4:
					p.shape("cylinder",pod+Vector3.UP*(1.2+i*1.5),Vector3(2.56,0.28,2.56),accent,"trim")
				p.shape("dome",pod+Vector3.UP*7.35,Vector3(2.4,1.1,2.4),INK)
		"supply":
			for side:int in [-1,1]:
				for i in 3:
					var crate := front+Vector3((size.x*0.31+i*1.94)*side,0.96,-1.13)
					p.tag(key+"pod%d/%d"%[side,i],"steel",true)
					p.box(crate,Vector3(1.86,1.92,2.2),trim)
					p.box(crate+Vector3.FORWARD*1.14,Vector3(1.46,1.46,0.12),INK,"trim")
					p.box(crate+Vector3.FORWARD*1.23,Vector3(1,0.17,0.08),accent,"glow")
		"rocket_launchpad":
			p.tag(key+"pad","stone",true,true)
			p.shape("cylinder",center+Vector3.UP*0.37,Vector3(22,0.74,22),hero.palette[0])
			p.shape("cylinder",center+Vector3.UP*0.85,Vector3(13,0.24,13),accent)
			p.tag(key+"engine","steel",false,true)
			p.shape("cylinder",center+Vector3.UP*2,Vector3(4.5,2.1,4.5),INK)
			p.tag(key+"stage","steel",false,true)
			p.shape("cylinder",center+Vector3.UP*10,Vector3(5,14,5),trim)
			p.shape("cylinder",center+Vector3.UP*14,Vector3(5.1,1.62,5.1),INK,"trim")
			p.tag(key+"nose","steel")
			p.shape("cone",center+Vector3.UP*20,Vector3(5,6,5),accent)
			for side:int in [-1,1]:
				var at := center+Vector3.RIGHT*3.4*side
				p.tag(key+"booster%d"%side,"steel")
				p.shape("cylinder",at+Vector3.UP*5.5,Vector3(2,9,2),accent)
				p.shape("cone",at+Vector3.UP*11,Vector3(2,2,2),trim)
			p.tag(key+"tower","steel",true,true)
			p.box(center+Vector3(8,9,0),Vector3(2,18,3),INK)
			for i in 4:
				p.box(center+Vector3(5.82,5+i*4,0),Vector3(6.6,0.48,2),accent)
			if p.lod < 2:
				var entry := front+Vector3.RIGHT*10
				p.tag(key+"pylon","steel",true,true)
				p.box(entry+Vector3.UP*3,Vector3(1,6,1),INK)
				Kit.proud_sign_frame(p,entry+Vector3.FORWARD*0.5,hero.sign,9,accent)
		"workshop_gate":
			var pitch := size.x*0.18
			for i in 5:
				var at := front+Vector3((i-2)*pitch,0,-0.72)
				p.tag(key+"shutter%d"%i,"steel",true)
				p.box(at+Vector3.UP*1.75,Vector3(pitch-0.2,3.5,1.5),INK)
				for j in 6:
					p.box(at+Vector3(0,j*0.48+0.29,-0.79),Vector3(pitch-0.72,0.42,0.14),trim,"trim")
				p.box(at+Vector3(0,3.19,-0.8),Vector3(pitch-0.53,0.36,0.16),accent,"glow")
		"nova_anchor":
			# The quest actor belongs to Port. A rebuild restores its marker only.
			p.tag(key+"beacon","steel",true)
			p.shape("cylinder",center+Vector3.DOWN*0.09,Vector3(1.8,0.18,1.8),trim)
			p.shape("cylinder",center,Vector3(1.42,0.02,1.42),accent,"glow")
	p.tag("","")
