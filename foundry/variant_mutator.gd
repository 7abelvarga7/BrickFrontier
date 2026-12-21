class_name VariantMutator
extends RefCounted

const Rng:=preload("res://foundry/contracts/det_rng.gd")
const PROGRAMS:=["TEA","PRINT","RECORDS","BIKES","DELI","PHOTOS","RADIO","CAFE"]

static func mutate(hero:Dictionary,index:Vector2i,slot:int)->Dictionary:
	var h:=hero.duplicate(true)
	var serial:=(index.y*15+index.x)*16+slot
	var rng:=Rng.stream(3,serial,hero.id,"architecture")
	# Preserve a distinct palette class across both parcel axes and consecutive lots.
	var key:=(posmod(index.x,2)<<2)|(posmod(index.y,2)<<1)|posmod(slot,2)
	h.archetype_id=h.id
	h.palette_id=key
	var palette:Array=h.palette
	for j in palette.size():
		var c:=Color(palette[j])
		c.h=fposmod(c.h+rng.randf_range(-0.012,0.012),1.0)
		c.v=clampf(c.v*(0.89+0.026*key),0.0,1.0)
		palette[j]=c.to_html(false)
	h.floors=maxi(2,int(h.floors)+rng.randi_range(-1,1))
	h.shop=PROGRAMS[posmod(index.x*3+index.y*5+slot,PROGRAMS.size())]
	if not h.get("fixed_sign",false):
		h.sign=h.get("sign",h.shop)
	h.crown=rng.randi_range(0,2)
	if h.roof=="sawtooth" and slot!=0: h.roof="gable"
	elif h.roof=="flat" and h.floors<=4 and rng.randf_range(0,1)<0.2: h.roof="hip"
	h.mullions=rng.randi_range(1,3)
	h.attachment=rng.randi_range(0,3)
	h.flip=1 if rng.randi_range(0,1) else -1
	h.wing=rng.randi_range(0,3)==0 and h.floors>3
	h.clutter=rng.randi_range(1,3)
	h.window_seed=Rng.seed_for(3,serial,h.id,"lamps")
	return h

# Keep text inside the socket frame without shifting the backing or its anchor.
static func fit_sign(sign_data:Array)->void:
	var words:String=sign_data[1]
	var width:float=sign_data[2]
	if width>16.0:return # Billboard slots supply their own margins.
	var inset:=clampf(0.05*words.length(),0.42,width*0.1)
	sign_data[2]=width-2.0*inset
