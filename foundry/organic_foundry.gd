class_name OrganicFoundry
extends RefCounted

const Rng:=preload("res://foundry/contracts/det_rng.gd")
# Wood, leaf, trunk fraction, lateral growth, whorl size.
const SPECIES:={
	"oak":["724734","528733",0.48,0.28,5],
	"maple":["634132","ec7425",0.53,0.25,5],
	"cherry":["623442","ff91b6",0.47,0.32,6],
	"pine":["74503a","17684e",0.7,0.22,4],
	"willow":["695036","83b743",0.60,0.31,7],
	"palm":["946344","66b632",0.84,0.32,6],
	"jungle":["714431","1f995a",0.68,0.26,6],
	"fantasy":["75448b","58dfec",0.54,0.23,5],
	"cactus":["48944e","ff7154",0.82,0.25,2],
	"coral":["ff8058","ffa272",0.3,0.25,5],
	"fungi":["a3dcf2","ae54eb",0.64,0.25,3],
	"vine":["347133","7eda41",0.32,0.14,3]
}

static func build(p:RefCounted,species:String,base:Vector3,height:float,seed_value:int=0)->void:
	var name_id:=species+":"+str(base)+"/"
	var rng:=Rng.stream(seed_value,0,name_id,"organic")
	var h:=maxf(0.25,height)
	if species in ["boulder","stalactite","crystal","hedge"]:
		p.tag(name_id+"root","wood" if species=="hedge" else "stone",true,true)
		match species:
			"hedge":
				p.box(base+Vector3.UP*h/2,Vector3(2,1,0.68)*h,"498139")
				p.shape("dome",base+Vector3.UP*h,Vector3(2.1,0.27,0.78)*h,"79ab3e","trim")
			"boulder":
				p.shape("dome",base+Vector3.UP*h*0.5,Vector3(1.7,1,1.3)*h,"889198","solid",rng.randf()*PI)
			"stalactite":
				var basis:=Basis(Vector3.RIGHT,PI).scaled(Vector3(0.36,1,0.36)*h)
				p.slope(Transform3D(basis,base+Vector3.DOWN*h*0.5),"a69587","solid","cone")
			"crystal":
				for j in (3 if p.lod==0 else 1):
					var foot:=base+Vector3((j%2)*0.27,0,(j>>1)*0.25)*h
					var span:=h*(1.0-0.21*j)
					p.shape("cylinder",foot+Vector3.UP*span*0.34,Vector3(0.29,0.68,0.29)*span,"5773ce")
					p.shape("cone",foot+Vector3.UP*span*0.84,Vector3(0.29,0.32,0.29)*span,"79ebff","glow")
		p.tag("")
		return
	var spec:Array=SPECIES.get(species,SPECIES.oak)
	var trunk:float=h*spec[2]
	var tip:=base+Vector3.UP*trunk
	p.tag(name_id+"trunk_root","wood",true,true)
	p.shape("cylinder",base+Vector3.UP*trunk/2,Vector3(h*0.13,trunk,h*0.13),spec[0])
	if p.lod>0 or species in ["pine","fungi"]:
		p.tag(name_id+"branch","wood",false,true)
		p.box(tip,Vector3.ONE*h*0.14,spec[0],"trim")
		p.tag(name_id+"canopy","leaf")
		if species=="pine":
			for j in (3 if p.lod==0 else 1):
				p.shape("cone",base+Vector3.UP*h*(0.5+j*0.15),Vector3(0.73-j*0.14,0.62,0.73-j*0.14)*h,spec[1],"trim")
		else:
			p.shape("dome",tip+Vector3.UP*h*0.16,Vector3(0.76,0.36,0.76)*h,spec[1],"glow" if species=="fungi" else "trim")
	else:
		var turn:=rng.randf()*TAU
		for i in int(spec[4]):
			var radial:=Vector3.RIGHT.rotated(Vector3.UP,turn+i*TAU/spec[4])
			var start:=tip-Vector3.UP*h*rng.randf_range(0.02,0.17)
			var end:Vector3=tip+(radial*spec[3]+Vector3.UP*rng.randf_range(0.06,0.22))*h
			if species=="cactus": end=start+radial*h*0.23
			var key:=name_id+"branch_%d"%i
			p.tag(key,"wood",false,true)
			p.beam(start,end,h*0.07,spec[0])
			# Rewrite each shoot as a fork. Both terminals share the parent branch.
			for side:int in [-1,1]:
				var direction:=radial.rotated(Vector3.UP,side*0.65)
				var shoot:Vector3=end+(direction+Vector3.UP)*h*0.12
				if species in ["willow","vine","palm"]: shoot=end+(direction*0.4+Vector3.DOWN)*h*(0.42 if species!="palm" else 0.14)
				if species=="cactus": shoot=end+Vector3.UP*0.19*h
				p.tag(key,"wood",false,true)
				p.beam(end,shoot,h*0.045,spec[1] if species in ["willow","palm","vine"] else spec[0])
				p.tag(key+"/canopy","leaf")
				var scale:=0.09 if species in ["coral","cactus","vine"] else 0.30
				p.box(shoot,Vector3(1,0.64,1)*scale*h,spec[1],"glow" if species=="fantasy" else "trim",side*0.5)
				if species=="cactus": break
	p.tag("")
