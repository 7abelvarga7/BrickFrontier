extends RefCounted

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
const STEEL := "364652"
const GLASS := "97c6d3"
const GREEN := "325c46"
const SIDES := [-1,1]

static func build(p: RefCounted) -> void:
	if p.index in [Vector2i(3,10),Vector2i(4,10)]: return
	var seed_id: int = p.index.x*31+p.index.y*53+int(p.meta.variant)*8
	if p.district==5:
		preload("res://src/world/parks/garden.gd").build(p)
		return
	var catalog:Script=CATALOGS[p.district]
	var entries:Array=catalog.entries()
	var count:=4 if p.district==7 else entries.size()
	var n:=4 if p.district in [1,2] else 2
	var highway:bool=p.index.y==6
	for row in 2:
		var z:float=(28 if row==0 else 92) if highway else (36 if row==0 else 84)
		for i in n:
			var slot:=row*n+i
			var index:int=(p.index.x*3+p.index.y*7+slot)%count
			if catalog==Industry and index==6 and slot!=0: index=(index+1+slot)%6
			var hero:=Mutator.mutate(entries[index],p.index,slot)
			var at:=Vector3(14+(i+0.5)*92.0/n,0.04,z)
			var width:=29 if p.district==3 else (40 if n==2 else 19)
			var size:=Vector3(width,hero.floors*5,18 if highway else 30)
			p.meta.heroes.append({"id":hero.id,"palette":hero.palette,"center":at,"size":size})
			p.nav.reserve("building",AABB(at-Vector3(size.x,0,size.z)*0.5,size))
			Kit.build(p,hero,at,size)
			catalog.detail(p,hero,at,size)
			p.tag("")
	if p.lod==0 and not highway:
		for i in 6:
			var curb := Vector3(16+i*15,0.04,16)
			Organic.build(p,"maple",curb,6.6,seed_id+i)
			_bench(p,curb+Vector3.RIGHT*5)
			p.box(curb+Vector3(10,0.65,0),Vector3(1,1.3,1),GREEN,"trim")
			p.box(curb+Vector3(10,1.35,0),Vector3(1.2,0.2,1.2),STEEL,"trim")
			p.box(curb+Vector3(13,0.6,0),Vector3(0.6,1.2,0.6),"ad3629","trim")
			p.box(curb+Vector3(13,0.85,0),Vector3(1.2,0.4,0.4),"af4532","trim")
		if p.district==2:
			p.box(Vector3(53,2,103),Vector3(10,4,0.2),GLASS,"glass")
			p.box(Vector3(53,4,103),Vector3(11,0.5,4),STEEL,"trim")
			_bench(p,Vector3(53,0,104))
			p.sign(Vector3(53,3.8,105.1),"BUS  /  08",6,0)

static func _bench(p: RefCounted,a: Vector3) -> void:
	for edge: int in SIDES:
		p.box(a+Vector3(edge,0.42,0),Vector3(0.35,0.84,1),STEEL,"trim")
	for k in 3:
		p.box(a+Vector3(0,0.9,k*0.41-0.4),Vector3(3.2,0.16,0.38),"926040","trim")
	p.box(a+Vector3(0,1.3,0.55),Vector3(3.2,0.9,0.2),"966741","trim")
