extends SceneTree
const Traffic:=preload("res://src/world/traffic.gd")
const Loader:=preload("res://foundry/foundry_loader.gd")
const Parcel:=preload("res://src/world/parcel.gd")
const Game:=preload("res://src/core/game.gd")
const Modules:=preload("res://foundry/shop_modules.gd")
var failures:=0

func check(result:bool,label:String)->void:
	if not result:
		push_error(label)
		failures+=1

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var cells:=0
	var rects:=0
	for key:Variant in Modules.patterns:
		var rows:Array=Modules.DISPLAYS[key] if key is int else Modules.DETAILS[key]
		var count:=0
		for row:String in rows:count+=row.replace(".","").length()
		var area:=0
		for rect:Array in Modules.patterns[key]:area+=rect[2]*rect[3]
		check(area==count,"lost tiles in "+str(key))
		cells+=count
		rects+=Modules.patterns[key].size()
	print("Facade cells ",cells," normalized rectangles ",rects)
	for file:String in ["old_west_canyon_town","middle_zealand_village","luna_moon_base","alien_crystal_marsh"]:
		var loader:=Loader.read("res://data/foundry/recipes/"+file+".json")
		var pack:=load("res://data/themes/"+str(loader.recipe.theme)+"_theme.tres") as Loader.Pack
		var emitted:=0
		for stamp:Dictionary in loader.recipe.stamps:
			if stamp.kind!="flatten_pad":continue
			var block:=Vector2i(floori(stamp.x/12.0),floori(stamp.z/12.0))
			var parcel:=Parcel.new(Vector2i.ZERO,0)
			for lot:Dictionary in loader.chunk(block).lots:
				check(loader.emit_lot(parcel,lot,pack) and not parcel.batches.is_empty(),file+" geometry")
				check(not loader.emit_lot(parcel,lot,pack),file+" duplicate")
				emitted+=1
		check(emitted>0,file+" no lot")
	var traffic:=Traffic.new()
	root.add_child(traffic)
	var phases:Dictionary={}
	for tick in 78:
		traffic.step(0.1,Vector3(942,16,7),0.0)
		for ride:Array in traffic.drivers:
			if ride[0]!=1735:continue
			if ride[3]>=0:phases[ride[4]]=true
			elif ride[4]==1736 and traffic.speeds.get(1735,0.0)>0:phases["departed"]=true
	check(phases.has_all([1735,1736,"departed"]),"driver transition "+str(phases))
	traffic.free()
	var game:=Game.new()
	root.add_child(game)
	for style in 4:
		game.bench.plans[0]=Game.Design.Coach.plan(style)
		game.launch(0,Vector3(0,15,-14))
		check(is_instance_valid(game.driver) and game.driver.limbs.size()==4,"seat "+str(style))
		game.craft.steer_angle=0.35
		game._follow(0.2)
		check(game.driver.limbs[1].rotation.x!=game.driver.limbs[3].rotation.x,"driver steering")
		game.dismount()
		check(not is_instance_valid(game.driver),"seat cleared")
	game.free()
	await process_frame
	print("City motion failures ",failures)
	quit(int(failures>0))
