extends RefCounted

const Plan:=preload("res://world/bricksburg_plan.gd")
const Port:=preload("res://src/world/port.gd")
const Terrain:=preload("res://src/world/terrain.gd")
const K:=preload("res://src/world/kit.gd")
const TITLES:=["Rebuild & Fuel the Star Skiff","Grid & Transit Rescue","Constellation Relay Network","Chief Engineer"]
const SUMMARIES:=["Recover six lost components and refine Cryo-Azurite at Repairs.","Deliver city salvage to the plaza, crane yard and monorail.","Survey crystals and switch on the four planetary relays.","Launch three custom designs with a positive thrust margin."]
const LANDMARKS:=["Downtown Plaza","River Park Bridge","Industrial Crane Yard","Midtown Market","Monorail Station","Hillside Bluff"]
const POINTS:=[Vector2(697,40),Vector2(1133,127),Vector2(360,547),Vector2(566,383),Vector2(840,7),Vector2(842,-546)]
const COMPONENTS:=["Guidance gyro","Heat shield","Drive nozzle","Power coupler","Navigation array","Signal dish"]
const SECTORS:=[0,2,4]
const CRAFT:=["Rover","Aircraft","Boat"]
const SECONDS:=3.5
var active:=1
var parts:Array[int]=[]
var delivered:Array[int]=[]
var launched:Array[int]=[]
var salvage:=0
var fuel_raw:=0
var fuel_refined:=0
var refinery_pct:=0.0
var processing:=false
var ever_refined:=false
var _accuracy:=[0,0,0,0,0,0]
var _port:Node3D
var _world:Node
var _game:Node
var _models:Array[Node3D]=[]
var _glints:Array[Node3D]=[]
var _sites:Array[Vector2i]=[]
var _pulse:=0.0

func setup(port:Node3D,world:Node)->void:
	for item:Node3D in _models+_glints:
		if is_instance_valid(item):item.free()
	_models.clear()
	_glints.clear()
	_port=port
	_world=world
	_game=port.get_parent()
	if not _game or not _game.has_method("tell"):_game=null
	_sites=Terrain.fuel_sites(world.planet)
	var gem:=K.new()
	gem.drum(Vector3.ZERO,0.44,0.88,K.CYAN,Vector3.ZERO,true,0.05,6)
	for n in 3:
		var glint:=gem.bake(port) if n==0 else _glints[0].duplicate() as Node3D
		if n>0:port.add_child(glint)
		glint.hide()
		_glints.append(glint)
	if world.planet!=0:return
	for i in POINTS.size():
		var k:=K.new()
		k.drum(Vector3.UP*0.1,0.89,0.2,K.INK)
		k.drum(Vector3.UP*0.24,0.76,0.11,K.CYAN,Vector3.ZERO,true)
		var core:=Vector3.UP*1.03
		k.box(core,Vector3(0.82,0.68,0.8),K.ORANGE)
		for s:int in [-1,1]:
			k.box(core+Vector3.RIGHT*s*0.5,Vector3(0.18,0.84,0.92),K.SILVER)
			k.drum(core+Vector3.FORWARD*s*0.46,0.27,0.21,K.CYAN,K.X,true)
		k.drum(core+Vector3.UP*0.5,0.2+0.05*i,0.3,K.GOLD,Vector3.ZERO,false,0.28,5+i)
		var item:=k.bake(port)
		item.position=part_position(i)-port.position
		_models.append(item)
	_refresh()

static func part_position(index:int)->Vector3:
	var p:Vector2=POINTS[index]
	var surface:=0.38 if Plan.classify(p.x,p.y) in ["sidewalk","rail"] else 0.04
	return Vector3(p.x,Terrain.SPAWN.y+Plan.sample_height(p.x,p.y)+surface,p.y)

func _refresh()->void:
	for i in _models.size():
		_models[i].visible=i not in parts or (active==2 and i in SECTORS and i not in delivered)

func _notify(message:String)->void:
	if is_instance_valid(_game):
		_game.sound.play("chime")
		_game.tell(message)

func _sparkle(pos:Vector3)->void:
	var used:=0
	for site:Vector2i in _sites:
		if Vector2(pos.x,pos.z).distance_squared_to(Vector2(site))>58*58:continue
		for h in range(Terrain.Grid.LAYERS-1,Terrain.GROUND-1,-1):
			var value:int=_world.block(Vector3i(site.x,h,site.y))
			if value==Terrain.Grid.UNKNOWN:break
			if value==Terrain.FUEL:
				var glint:=_glints[used]
				glint.position=Vector3(site.x+0.5,(h+1)*Terrain.Grid.HEIGHT+0.22,site.y+0.5)-_port.position
				glint.show()
				used+=1
				break
		if used==_glints.size():break
	for i in range(used,_glints.size()):_glints[i].hide()

func step(dt:float,pos:Vector3,_city_delta:Variant)->void:
	if not is_instance_valid(_port):return
	_pulse-=dt
	if _pulse<=0:
		_pulse=0.4
		_sparkle(pos)
	if processing:
		refinery_pct=minf(1.0,refinery_pct+dt/SECONDS)
		if refinery_pct>=1:
			fuel_refined+=1
			ever_refined=true
			refinery_pct=0.0
			processing=false
			_notify("Star-Fuel ready   ·   +1")
		_port.refining(refinery_pct,processing)
	if _world.planet!=0:return
	for i in _models.size():
		if i in parts or pos.distance_squared_to(_models[i].position+_port.position)>8.41:continue
		parts.append(i)
		_refresh()
		_notify("%s recovered   ·   %d / 6" % [COMPONENTS[i],parts.size()])

func use_at(pos:Vector3,port:Node3D)->String:
	var local:=pos-port.position
	if local.distance_to(Port.REFINERY)<3.8:
		if processing:return "Refining Cryo-Azurite   ·   %d%%" % roundi(refinery_pct*100)
		if fuel_raw<1:return "Mine blue crystals outside the port for Cryo-Azurite"
		fuel_raw-=1
		processing=true
		refinery_pct=0.0
		port.refining(0.0,true)
		return "Refining Cryo-Azurite   ·   3.5 seconds"
	if local.distance_to(Port.MED_POD)<2.6 and is_instance_valid(_game):
		if _game.hud.hearts>=5:return "Med-pod   ·   Hearts full"
		if _game.hud.gold<3:return "Med-pod   ·   3 studs per heart"
		_game.hud.gold-=3
		_game.hud.hearts+=1
		return "Med-pod   ·   +1 heart"
	if active==2 and _world.planet==0:
		for i:int in SECTORS:
			if pos.distance_to(part_position(i))>5:continue
			if i in delivered:return "Grid online here"
			if salvage<1:return "Recover a salvage drop from a damaged city block"
			salvage-=1
			delivered.append(i)
			_refresh()
			return "%s   ·   Grid restored   %d / 3" % [LANDMARKS[i],delivered.size()]
	return ""

func scan_at(pos:Vector3,is_fuel_vein:bool)->String:
	if is_fuel_vein:return "Cryo-Azurite   ·   Mine the blue crystal and take it to Repairs"
	if _world.planet!=0:return "Skiff components are on Terra"
	var distance:=INF
	var closest:=-1
	for i in POINTS.size():
		if i in parts:continue
		var d:=pos.distance_to(part_position(i))
		if d<distance:
			distance=d
			closest=i
	if closest<0:return "Skiff assembled   ·   Refine blue crystals west of Repairs"
	var strength:=2 if distance<40 else 1 if distance<180 else 0
	_accuracy[closest]=mini(5,mini(strength*2+1,_accuracy[closest]+1))
	return "Signal %s   ·   %s   ·   %d m" % [["cold","warm","hot"][strength],LANDMARKS[closest],roundi(distance)]

func search_rings(tier:=1)->Array[Dictionary]:
	var rings:Array[Dictionary]=[]
	if not is_instance_valid(_world) or _world.planet!=0:return rings
	for i in POINTS.size():
		if active==1 and i not in parts:
			var r:=maxf(5.0,96.0*pow(0.57,_accuracy[i])*(0.5 if tier>=4 else 1.0))
			var center:Vector2=POINTS[i]+Vector2.RIGHT.rotated(i*2.37)*r*0.39
			rings.append({"center":center,"radius":r})
		elif active==2 and i in SECTORS and i not in delivered:
			rings.append({"center":POINTS[i],"radius":5.0})
	return rings

func on_mine(id:int,is_city:bool,cell:Vector3i)->void:
	if is_city:
		salvage+=1
	elif id==Terrain.FUEL and Terrain.is_fuel(cell,_world.planet):
		fuel_raw+=1
		_notify("Cryo-Azurite   ·   %d raw" % fuel_raw)

func on_launch(index:int,stats:Dictionary,custom:=true)->void:
	if not custom or index<0 or index>2 or index in launched:return
	if stats.mass>0 and stats.mass<=250 and stats.thrust>=stats.mass:
		launched.append(index)
		_notify("Chief Engineer   ·   %s certified" % CRAFT[index])

func consume_fuel(cost:int)->bool:
	if cost<0 or fuel_refined<cost:return false
	fuel_refined-=cost
	return true

func set_active(id:int)->void:
	if id in [1,2,3,4]:
		active=id
		_refresh()

func get_cards()->Array[Dictionary]:
	var cards:Array[Dictionary]=[]
	var relays:int=_game.expedition.beacons.size() if is_instance_valid(_game) else 0
	var done:=[parts.size()==6 and ever_refined,delivered.size()==3,relays==4,launched.size()==3]
	var hint:="Refinery   ·   West of Repairs (-18, -8)"
	for i in POINTS.size():
		if i not in parts:
			hint="X   Scan around "+LANDMARKS[i]
			break
	var hints:=[hint,"E   Deliver at marked sites   ·   Salvage %d"%salvage,"Meet Nova, recover 3 cells, X at flags, E at relay","B   Edit each plan   ·   mass ≤ 250, thrust ≥ mass"]
	for index in 4:
		var steps:Array[String]=[]
		match index:
			0:
				for i in COMPONENTS.size():steps.append(("✓ " if i in parts else "○ ")+COMPONENTS[i])
				steps.append(("✓ " if ever_refined else "○ ")+"Refine one Star-Fuel")
			1:
				for i:int in SECTORS:steps.append(("✓ " if i in delivered else "○ ")+LANDMARKS[i])
			2:
				if is_instance_valid(_game):steps=_game.expedition.relay_progress()
			3:
				for i in CRAFT.size():steps.append(("✓ " if i in launched else "○ ")+CRAFT[i])
		cards.append({"id":index+1,"title":TITLES[index],"summary":SUMMARIES[index],"active":active==index+1,
			"completed":done[index],"steps":steps,"hint":hints[index],"search_rings":search_rings() if active==index+1 else [],
			"fuel_raw":fuel_raw,"fuel_refined":fuel_refined,"refinery_pct":refinery_pct})
	return cards

func save()->Dictionary:
	return {"active":active,"parts":parts.duplicate(),"delivered":delivered.duplicate(),"launched":launched.duplicate(),
		"salvage":salvage,"fuel_raw":fuel_raw,"fuel_refined":fuel_refined,"processing":processing,
		"refinery_pct":refinery_pct,"ever_refined":ever_refined,"accuracy":_accuracy.duplicate()}

func restore(data:Dictionary)->void:
	active=clampi(data.get("active",1),1,4)
	parts.assign(data.get("parts",[]))
	delivered.assign(data.get("delivered",[]))
	launched.assign(data.get("launched",[]))
	salvage=maxi(0,data.get("salvage",0))
	fuel_raw=maxi(0,data.get("fuel_raw",0))
	fuel_refined=maxi(0,data.get("fuel_refined",0))
	processing=data.get("processing",false)
	refinery_pct=clampf(data.get("refinery_pct",0.0),0,1)
	ever_refined=data.get("ever_refined",fuel_refined>0)
	_accuracy=data.get("accuracy",[0,0,0,0,0,0]).duplicate()
	_refresh()
	if is_instance_valid(_port):_port.refining(refinery_pct,processing)
