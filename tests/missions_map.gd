extends SceneTree

const Game:=preload("res://src/core/game.gd")
const Atlas:=preload("res://src/world/map_atlas.gd")
const WorldMap:=preload("res://src/ui/world_map.gd")
const Solar:=preload("res://src/world/solar_system.gd")
const Terrain:=preload("res://src/world/terrain.gd")
const Missions:=preload("res://src/core/missions.gd")
const Profile:=preload("res://foundry/studio_profile.gd")
const Port:=preload("res://src/world/port.gd")
const Pilot:=preload("res://src/player/pilot.gd")
var checks:=0
var failures:=0

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func _initialize()->void:
	_run.call_deferred()

func _run()->void:
	var pilot:=Pilot.new()
	check(pilot._read_outfit("res://Builder") and pilot.outfit.size()==10,"Bundled outfit")
	for part:Mesh in pilot.outfit.values():check(part.get_surface_count()>0,"Mesh surface")
	pilot.free()
	var game:=preload("res://main.tscn").instantiate() as Game
	root.add_child(game)
	game.world.configure(2,12)
	var atlas:Atlas=game.atlas
	for n in 4:
		var revision:=atlas.revision
		atlas.step([0.0,70.0,150.0,240.0][n],Vector3.ZERO)
		check(atlas.tier==n+1,"Survey tier %d"%(n+1))
		check(atlas.revision>revision and atlas.revision<=revision+2,"Tile budget")
	var target:=Vector2(12,8)
	atlas.mark_edit(target,Color.MAGENTA)
	for i in 16:atlas.step(0,Vector3.ZERO)
	check(atlas.image.get_pixelv(Vector2i((target-Atlas.ORIGIN)/Atlas.PIXEL))==Color.MAGENTA,"Live map edit")
	var map:=WorldMap.new()
	map.atlas=atlas
	map.set_waypoint(target)
	check(atlas.waypoint==target,"Wayfinding")
	map.free()
	var solar:=Solar.new()
	root.add_child(solar)
	solar.select(3)
	check(solar.selected==3 and solar.planets.size()==4,"Four selectable worlds")
	solar.free()
	var missions:Missions=game.missions
	check(missions.get_cards().size()==4 and missions.search_rings().size()==6,"Six search zones")
	var pos:=Missions.part_position(0)
	var initial:float=missions.search_rings()[0].radius
	check(missions.scan_at(pos,false).contains("hot") and missions.search_rings()[0].radius<initial,"Narrow hot signal")
	for i in 6:missions.step(0,Missions.part_position(i),null)
	check(missions.parts.size()==6 and missions.search_rings().is_empty(),"All parts acquired")
	var sites:=Terrain.fuel_sites(0)
	check(not sites.is_empty(),"Fuel available")
	if not sites.is_empty():
		var site:=sites[0]
		var terrain:=Terrain.new(Terrain.Grid.page_at(site))
		terrain.generate({})
		var cell:=Vector3i(site.x,Terrain.GROUND,site.y)
		for y in range(Terrain.Grid.LAYERS-1,Terrain.GROUND-1,-1):
			cell.y=y
			if terrain.sample(cell)==Terrain.FUEL:break
		missions.on_mine(terrain.sample(cell),false,cell)
		check(missions.fuel_raw==1,"Mine Cryo-Azurite")
		var console:=game.port.position+Port.REFINERY+Vector3.BACK*2.15
		check(not game.port.foundation(Vector3i(-19,Terrain.GROUND-1,-8)),"Refinery outside port foundation")
		check(missions.use_at(console,game.port).contains("Refining"),"Start refinery")
		missions.step(1,console,null)
		check(missions.refinery_pct>0 and missions.refinery_pct<1,"Refinery progress")
		missions.step(3,console,null)
		check(missions.get_cards()[0].completed and missions.fuel_refined==1,"Refuel skiff")
		check(missions.consume_fuel(1) and not missions.consume_fuel(1),"No negative fuel")
	missions.set_active(2)
	for i:int in Missions.SECTORS:
		missions.on_mine(255,true,Vector3i.ZERO)
		missions.use_at(Missions.part_position(i),game.port)
	check(missions.get_cards()[1].completed,"Salvage deliveries")
	missions.set_active(3)
	game.expedition.talk(game.port,game.port.people[0].global_position,game.hud)
	for cell:Node3D in game.expedition.pickups:game.expedition.update(game.port,game.hud,cell.global_position)
	var gold:=game.hud.gold
	for id in 4:
		game.world.planet=id
		game.expedition.scan(game.port,game.port.position+Vector3(8,0,10))
		for repeat in 2:game.expedition.talk(game.port,game.port.position+game.port.beacon,game.hud)
		check(game.hud.gold==gold+(id+1)*25,"Single reward per surveyed relay")
	game.world.planet=0
	check(missions.get_cards()[2].completed,"All relay worlds")
	missions.set_active(2)
	for i in 3:missions.on_launch(i,{"mass":35,"thrust":130},true)
	check(missions.get_cards()[3].completed,"Workshop certification")
	game.hud.hearts=4
	game.hud.gold=5
	missions.use_at(game.port.position+Port.MED_POD+Vector3.LEFT*1.6,game.port)
	check(game.hud.hearts==5 and game.hud.gold==2,"Repair hearts for studs")
	var had_settings:=FileAccess.file_exists(Profile.FILE)
	var original:=FileAccess.get_file_as_bytes(Profile.FILE) if had_settings else PackedByteArray()
	var settings:=Profile.export_settings(game)
	settings.sensitivity=1.75
	settings.invert_y=true
	settings.sfx=0.4
	settings.master=0.8
	settings.fov=75.0
	Profile.apply_settings(game,settings)
	check(Profile.persist(game)==OK,"Save settings.cfg")
	Profile.apply_settings(game,{"sensitivity":0.5,"invert_y":false,"sfx":1.0,"master":1.0,"fov":60.0})
	Profile.restore(game)
	var cfg:=Profile.export_settings(game)
	for key:String in ["sensitivity","invert_y","sfx","master","fov"]:check(cfg[key]==settings[key],"Settings file "+key)
	var slot:="mission_test_%d"%Time.get_ticks_usec()
	check(game.save_world(slot),"Save missions, map and settings")
	missions.restore({})
	atlas.set_waypoint(Vector2.INF)
	Profile.apply_settings(game,{"sensitivity":0.5,"invert_y":false,"sfx":1.0,"master":1.0,"fov":60.0})
	check(game.load_world(slot),"Reload missions, map and settings")
	var restored:=Profile.export_settings(game)
	for key:String in ["sensitivity","invert_y","sfx","master","fov"]:check(restored[key]==settings[key],"Preference "+key)
	check(game.missions.active==2 and game.missions.parts.size()==6 and game.missions.delivered.size()==3,"Mission persistence")
	check(game.atlas.waypoint==target and game.atlas.tier==4,"Survey and waypoint persistence")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://saves/"+slot+".sav"))
	check(game.missions.get_cards()[2].completed,"Relay persistence")
	game.free()
	if had_settings:
		var file:=FileAccess.open(Profile.FILE,FileAccess.WRITE)
		file.store_buffer(original)
		file.close()
	else:DirAccess.remove_absolute(ProjectSettings.globalize_path(Profile.FILE))
	await create_timer(0.25).timeout
	print("Missions & map: %d checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
