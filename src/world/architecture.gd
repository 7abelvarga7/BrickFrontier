extends RefCounted

const Profiles := preload("res://src/assets/bricks/profiles.gd")
const Flora:=preload("res://src/world/flora_library.gd")
const Kit:=preload("res://foundry/building_kit.gd")
const Mutator:=preload("res://foundry/variant_mutator.gd")
const Organic:=preload("res://foundry/organic_foundry.gd")
const Industry:=preload("res://data/hero_blueprints/industrial/catalog.gd")
const CATALOGS:=[
	preload("res://data/hero_blueprints/downtown/catalog.gd"),
	preload("res://data/hero_blueprints/midtown/catalog.gd"),
	preload("res://data/hero_blueprints/residential/catalog.gd"),
	preload("res://data/hero_blueprints/hillside/catalog.gd"),
	Industry,null,Industry,preload("res://data/hero_blueprints/cape_space/catalog.gd")]
const Facades:=preload("res://data/hero_blueprints/neighborhood.gd")
const STEEL := "364652"
const GLASS := "97c6d3"
const GREEN := "325c46"
const SIDES := [-1,1]

static func build(p: RefCounted) -> void:
	if p.index in [p.Plan.MAIN_SQUARE,p.Plan.OCTAN_HQ]:
		preload("res://world/civic_landmarks.gd").build(p)
		if p.lod<2:
			var seat:int=(p.index.x*347+p.index.y*109)%6
			_bench(p,Vector3(24+14*seat,0.04,16))
		return
	if p.index in [Vector2i(3,10),Vector2i(4,10)]: return
	var seed_id: int = p.index.x*31+p.index.y*53+int(p.meta.variant)*8
	if p.district==5:
		preload("res://src/world/parks/garden.gd").build(p)
		return
	var catalog:Script=CATALOGS[p.district]
	var entries:Array=catalog.entries()
	# Preserve the legacy rotation in unmodified slots so saved damage still matches.
	var count:=4 if p.district==7 else entries.size()
	var additions:=Facades.houses(p.district)
	var n:=4 if p.district in [1,2] else 2
	var highway:bool=p.index.y==6
	for row in 2:
		var z:float=(28 if row==0 else 92) if highway else (36 if row==0 else 84)
		for i in n:
			var slot:=row*n+i
			var index:int=(p.index.x*3+p.index.y*7+slot)%count
			if catalog==Industry and index==6 and slot!=0: index=(index+1+slot)%6
			var source:Dictionary=entries[index]
			if not additions.is_empty() and posmod(slot+seed_id,3)==0:
				source=additions[posmod(p.index.x+2*p.index.y+floori(slot/3.0),additions.size())]
			var hero:=Mutator.mutate(source,p.index,slot)
			if hero.get("bespoke",false):
				hero.wing=false
				hero.attachment=0
				hero.roof=source.roof
			var at:=Vector3(14+(i+0.5)*92.0/n,0.04,z)
			var width:=29 if p.district==3 else (40 if n==2 else 19)
			# Keep the surveyed centres and side alleys. Corners carry the taller street wall.
			if p.district in [0,1,2]:
				var corner:bool=i==0 or i==n-1
				var rhythm:int=posmod(seed_id+slot*5+p.index.x,7)
				hero.corner=(-1 if i==0 else 1) if corner else 0
				width+=1+rhythm%2
				if p.district==1:
					hero.floors+=1+rhythm%3+int(corner)
				elif p.district==0 and hero.style not in ["construction","clock"]:
					hero.floors+=rhythm
				elif p.district==2 and hero.style in ["apartment","shop","rowhouse"]:
					hero.floors+=rhythm%3
			var size:=Vector3(width,hero.floors*5,18 if highway else 30)
			p.meta.heroes.append({"id":hero.id,"palette":hero.palette,"center":at,"size":size})
			p.nav.reserve("building",AABB(at-Vector3(size.x,0,size.z)*0.5,size))
			var first_sign:int=p.signs.size()
			Kit.build(p,hero,at,size)
			if hero.get("bespoke",false):
				Facades.house_detail(p,hero,at,size)
			else:
				catalog.detail(p,hero,at,size)
			if p.lod==0 and row==1 and not highway:
				Facades.south(p,hero,at,size)
			for j in range(first_sign,p.signs.size()):
				Mutator.fit_sign(p.signs[j])
			p.tag("")
	if p.lod<2 and not highway:
		_street(p,seed_id)

static func _reserve(p:RefCounted,kind:String,at:Vector3,size:Vector3)->bool:
	var band:=AABB(at-Vector3(size.x,0,size.z)*0.5,size)
	if not p.nav.clear(band): return false
	p.nav.reserve(kind,band)
	return true

static func _street(p:RefCounted,seed_id:int)->void:
	if p.lod==0: Facades.promenade(p,seed_id)
	var seat_index:int=(p.index.x*347+p.index.y*109)%6
	for i in 6:
		var curb:=Vector3(24+i*14,0.04,16)
		if i==seat_index or (p.lod==0 and (i+seed_id)%3==0):
			if _reserve(p,"bench",curb,Vector3(3.4,2,1.6)): _bench(p,curb)
		elif p.lod==0 and _reserve(p,"flowers",curb,Vector3(4,2,1.8)):
			p.box(curb+Vector3.UP*0.39,Vector3(3.8,0.78,1.6),"a85b34","trim")
			p.box(curb+Vector3.UP*0.9,Vector3(3.6,0.31,1.4),GREEN,"studded")
			for j in 3:
				var profile:int=[Profiles.DAISY,Profiles.POPPY,Profiles.FERN,Profiles.SUCCULENT][(j+i+seed_id)%4]
				var tone:String=["fece37","ea5154","fff2c2"][(j+i)%3] if profile in [Profiles.DAISY,Profiles.POPPY] else "66a347"
				Flora.accent(p,curb+Vector3(j*1.1-1.1,1.49,j%2*0.3-0.15),profile,Vector3(1,1.2,1),tone)
		if p.lod>0:continue
		var bin_pos:=curb+Vector3.RIGHT*2.9
		if _reserve(p,"bin",bin_pos,Vector3(1.3,1.6,1.3)):
			p.box(bin_pos+Vector3.UP*0.65,Vector3(1,1.3,1),GREEN,"trim")
			Flora.accent(p,bin_pos+Vector3.UP*1.41,Profiles.CRATE_LID,Vector3(1,0.4,1),STEEL)
		var post:=curb-Vector3.RIGHT*2.9
		if _reserve(p,"bollard",post,Vector3(1.3,1.3,1)):
			p.box(post+Vector3.UP*0.6,Vector3(0.6,1.2,0.6),"ad3629" if i%2 else STEEL,"trim")
			p.box(post+Vector3.UP*0.85,Vector3(1.2 if i%2 else 0.62,0.26,0.62),"af4532" if i%2 else "ffd145","trim")
	# Lamp bays sit at 19, 60 and 101. Keep the entire crown clear on both sides.
	for side:int in SIDES:
		for x:int in [31,45,73,87]:
			var tree:=Vector3(x,0.04,60+44*side)
			if not _reserve(p,"tree",tree,Vector3(7,8,7)):continue
			var species:String=["oak","cherry","oak","pine","maple","oak"][posmod(seed_id+x+side,6)]
			Organic.build(p,species,tree,6.3,seed_id+x)
	if p.lod!=0:return
	var stop:=Vector3(59,0.04,104)
	if _reserve(p,"shelter",stop,Vector3(11,4.4,4)):
		p.box(stop+Vector3(0,2,1.5),Vector3(10,4,0.2),GLASS,"glass")
		for side:int in SIDES:
			p.box(stop+Vector3(side*4.85,2,0),Vector3(0.3,4,3),STEEL,"trim")
		p.box(stop+Vector3.UP*4,Vector3(11,0.5,4),STEEL,"trim")
		_bench(p,stop)
		p.sign(stop+Vector3(0,4,-2.01),"CITY BUS",5,PI)
	for x:int in [22,97]:
		var kiosk:=Vector3(x,0.04,104)
		if not _reserve(p,"kiosk",kiosk,Vector3(6,4.6,4)): continue
		p.box(kiosk+Vector3.UP*1.7,Vector3(5,3.4,3),GREEN)
		p.box(kiosk+Vector3(0,2.1,-1.55),Vector3(4,1.85,0.2),GLASS,"glass")
		p.box(kiosk+Vector3.UP*3.65,Vector3(6,0.6,4),STEEL,"trim")
		Flora.accent(p,kiosk+Vector3(0,3.22,-1.97),Profiles.CANOPY,Vector3(4,1.2,1),"bd413b" if seed_id%2 else "1b836d")
		Flora.accent(p,kiosk+Vector3(1.2,4.24,0),Profiles.INTAKE,Vector3(2,0.8,1),STEEL)
		p.sign(kiosk+Vector3(0,3.65,-2.01),"NEWS",3.6,PI)
		for j in 6:
			p.box(kiosk+Vector3(j*0.68-1.7,1.4,-1.78),Vector3(0.61,0.81,0.22),"ffbf44" if j%2 else "ffe8bd","trim")

static func _bench(p: RefCounted,a: Vector3) -> void:
	for edge: int in SIDES:
		p.box(a+Vector3(edge,0.38,0),Vector3(0.35,0.76,1),STEEL,"trim")
	for k in 3:
		p.box(a+Vector3(0,0.76,k*0.41-0.4),Vector3(3.2,0.16,0.38),"926040","trim")
	p.box(a+Vector3(0,1.27,0.63),Vector3(3.2,0.9,0.2),"966741","trim")
