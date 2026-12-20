extends SceneTree

const Game:=preload("res://src/core/game.gd")
const Pad:=preload("res://src/core/pad.gd")
const Mesher:=preload("res://src/world/chunk_mesher.gd")
var game:Game
var failures:=0

func _initialize()->void:
	_run.call_deferred()

func check(ok:bool,label:String)->void:
	if not ok:
		failures+=1
		push_error(label)

func button(id:JoyButton)->void:
	var event:=InputEventJoypadButton.new()
	event.device=2
	event.button_index=id
	event.pressed=true
	game._input(event)

func trigger(value:float)->void:
	var event:=InputEventJoypadMotion.new()
	event.device=2
	event.axis=JOY_AXIS_TRIGGER_RIGHT
	event.axis_value=value
	game._input(event)

# Strike near the northwest corner, not the centre. A centred crater would
# damage two neighbours and leave part of the selected tile behind.
func check_tile(corner:Vector3,id:String)->void:
	for sample:Vector2 in [Vector2(0.25,0.25),Vector2(1.95,1.95),Vector2(-0.05,1),Vector2(1,-0.05),Vector2(2.05,1),Vector2(1,2.05)]:
		var ray:=corner+Vector3(sample.x,0,sample.y)
		var present:bool=game.city.pick_ray(ray,Vector3.DOWN,20).get("structural_id","")==id
		var inside:=Rect2(0,0,2,2).has_point(sample)
		check(present!=inside,"tile boundary %s at %s"%[id,ray])

func _run()->void:
	game=preload("res://main.tscn").instantiate() as Game
	root.add_child(game)
	game._city_shuttle()
	game.set_physics_process(false)
	for i in 600:
		await process_frame
		if game._loaded and game.city.active.has(Vector2i(7,7)) and game.city.active.has(Vector2i(8,7)) and i>40: break
	var b:=game.builder
	var editor:=game.city.editor
	Pad.select_device(1)
	button(JOY_BUTTON_RIGHT_SHOULDER)
	check(Pad.device==2 and b.active_slot==1,"controller selection and shoulder")
	Pad.triggers[1]=true
	button(JOY_BUTTON_DPAD_UP)
	check(game.hud.inventory.visible,"open inventory")
	trigger(0)
	button(JOY_BUTTON_B)
	check(not game.hud.inventory.visible and not Pad.triggers[1],"rearm trigger in inventory")
	var pos:=Vector3(905.5,30,3.5)
	var cam:=game.player.camera
	cam.global_position=pos
	cam.look_at(pos+Vector3.DOWN,Vector3.FORWARD)
	b.kind=1
	b.size_id=4
	b.aim()
	check(b.valid and b.target and not b.target.city.is_empty(),"flat road plate")
	if b.valid and b.target and not b.target.city.is_empty():
		var y:float=b.target.city.position.y
		var part:=b.candidate.duplicate()
		var at:Vector3i=part.at
		var page:=Game.Grid.page_at(Vector2i(at.x,at.z))
		var result:=Mesher.compile({"page":page,"parts":[part]})
		var box:AABB=result.boxes[0]
		check(absf(box.position.y-y)<0.012,"collision rests on road")
		check(absf(b.Parts.center(part).y-part.dims.y/2-y)<0.012,"mesh rests on road")
		trigger(1)
		trigger(0.9)
		check(game.world.occupied.has(at) and not game.world.occupied.has(at+Vector3i.UP),"one build per press")
		trigger(0)
		check(b.build(false),"remove placed plate")
		var hit:=game.city.pick_ray(pos,Vector3.DOWN,8)
		var d:=editor.delta.chunk(hit.parcel)
		d.removed_cells[hit.structural_id]=true
		d.broken_props[hit.structural_id]=[hit.position.x,hit.position.y,hit.position.z]
		editor.load_data(editor.save_data())
		await process_frame
		await process_frame
		check(game.city.pick_ray(pos,Vector3.DOWN,8).get("structural_id","")!=hit.structural_id,"legacy hole")
		check(game.city.pick_ray(pos+Vector3.BACK*-6,Vector3.DOWN,8).get("structural_id","")==hit.structural_id,"legacy road survives outside hole")
		editor.restore_block(hit.parcel)
		await process_frame
		await process_frame
	var corner:=Vector3(938,30,0)
	var dash:=corner+Vector3(0.25,0,0.25)
	var road:=game.city.pick_ray(dash,Vector3.DOWN,12)
	check(str(road.get("structural_id","")).begins_with("road/road_"),"lane paint targets deck")
	if not road.is_empty():
		check(editor.break_at(road),"local cut at lane stripe")
		await process_frame
		await process_frame
		check_tile(corner,road.structural_id)
		check(game.city.pick_ray(dash+Vector3.RIGHT*6,Vector3.DOWN,12).get("structural_id","")==road.structural_id,"nearby deck intact")
		check(editor.undo(),"restore deck")
		await process_frame
		await process_frame
		check(game.city.pick_ray(dash,Vector3.DOWN,12).get("structural_id","")==road.structural_id,"restored stripe")
	var lawn:=Vector3(1076,30,42)
	var grass:=game.city.pick_ray(lawn+Vector3(0.25,0,0.25),Vector3.DOWN,20)
	check(str(grass.get("structural_id","")).begins_with("grass/"),"park surface")
	if not grass.is_empty() and not road.is_empty():
		check(editor.break_at(road) and editor.break_at(grass),"cut road and park tiles")
		await process_frame
		await process_frame
		check_tile(lawn,grass.structural_id)
		var saved:=editor.save_data()
		editor.load_data({})
		await process_frame
		await process_frame
		check(game.city.pick_ray(dash,Vector3.DOWN,12).get("structural_id","")==road.structural_id,"clear before reload")
		editor.load_data(saved)
		await process_frame
		await process_frame
		check_tile(corner,road.structural_id)
		check_tile(lawn,grass.structural_id)
		editor.restore_block(road.parcel)
		editor.restore_block(grass.parcel)
	var traffic:=game.city.traffic
	var road_box:=AABB(Vector3(905,26,2),Vector3(2,2,4))
	traffic.nearby.append(road_box)
	check(game.world.vehicle_overlap(road_box),"vehicle exclusion")
	traffic.nearby.erase(road_box)
	game._starter(0,Vector3(905,30,3))
	button(JOY_BUTTON_Y)
	check(not game.aboard and not game.world.vehicle_overlap(AABB(game.player.position+game.player.OFFSET,game.player.BODY)),"Y exits clear of hull")
	game.free()
	await process_frame
	print("City interaction failures ",failures)
	quit(int(failures>0))
