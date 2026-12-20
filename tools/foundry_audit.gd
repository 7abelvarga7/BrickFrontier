extends SceneTree
const Regression:=preload("res://tests/foundry_regression.gd")
const Plan:=preload("res://world/bricksburg_plan.gd")
const Parcel:=preload("res://src/world/parcel.gd")
const Game:=preload("res://src/core/game.gd")
const PROOFS:=["old_west_canyon_town","middle_zealand_village","luna_moon_base","alien_crystal_marsh"]
const EXCLUSIONS:=[["sign","awning"],["sign","balcony"],["lamp","bench"],["lamp","curb"],["lamp","stairs"],["lamp","wall"],["bench","wall"],["bench","stairs"]]
var failures:Array[String]=[]
var report:Dictionary={}
var height_max:=0.0
var step_max:=0.0
var tags:=0
var overlaps:=0
var repeats:=0
var floating:=0
var empty:=0
var duplicate_meshes:=0
var built:Dictionary={}
var saturation:=1.0
var identities:Dictionary={}
var bands_seen:Dictionary={}

func check(ok:bool,label:String)->void:
	if not ok and label not in failures: failures.append(label)

func _initialize()->void:
	_run.call_deferred()

func _geometry(p:Parcel)->void:
	var origin:=Parcel.C.origin(p.index)
	if p.batches.is_empty(): empty+=1
	for key:String in p.batches:
		var data:Array=p.batches[key]
		var records:Array=p.tags.get(key,[])
		check(data.size()==records.size()*2,"missing structural records")
		var seen:Dictionary={}
		for j in records.size():
			var t:Transform3D=data[2*j]
			check(t.is_finite() and not records[j][0].is_empty(),"invalid instance")
			if seen.has(t): duplicate_meshes+=1
			seen[t]=true
			tags+=1
	var bands:Dictionary=p.nav.bands
	for name:String in bands: bands_seen[name]=true
	for b:AABB in bands.get("wall",[]): height_max=maxf(height_max,b.size.y)
	for pair:Array in EXCLUSIONS:
		for a:AABB in bands.get(pair[0],[]):
			for b:AABB in bands.get(pair[1],[]):
				if a.intersects(b): overlaps+=1
	var signatures:Dictionary={}
	for h:Dictionary in p.meta.heroes:
		var at:Vector3=origin+h.center
		var ground:=Plan.sample_height(at.x,at.z)
		if absf(ground-Plan.terrace(p.index)*1.2-h.center.y)>.15: floating+=1
		built[h.id]=true
		var signature:=str(h.id)+str(h.palette)
		if signatures.has(signature): repeats+=1
		signatures[signature]=true
		for i:Vector2i in p.meta.neighbors:
			if identities.get(i,{}).has(signature): repeats+=1
		var vivid:=0.0
		for swatch:String in h.palette: vivid=maxf(vivid,Color(swatch).s)
		saturation=minf(saturation,vivid)
	identities[p.index]=signatures
	for axis:Vector2 in [Vector2.RIGHT,Vector2.DOWN]:
		var start:=Vector2(origin.x,origin.z)
		var prev:=Plan.offset(start.x,start.y)
		for n in range(1,481):
			var q:=start+axis*(n*.25)
			var y:=Plan.offset(q.x,q.y)
			step_max=maxf(step_max,absf(y-prev))
			prev=y
	for x in range(1,120,4):
		for z in range(1,120,4):
			if Plan.classify(origin.x+x,origin.z+z).is_empty(): empty+=1

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var recipe:String=args[0] if args.size() else "brick_city"
	report={"recipe":recipe,"draw_calls":null,"render_primitives":null}
	Regression.run(check)
	report.regressions=failures.is_empty()
	check(recipe=="brick_city" or recipe in PROOFS,"unknown recipe")
	for id:String in PROOFS:
		var data:=Regression.Recipe.read("res://data/foundry/recipes/"+id+".json")
		check(data.get("id","")==id,id)
		if not data.is_empty(): _proof(data)
	check(ProjectSettings.get_setting("debug/gdscript/warnings/untyped_declaration")==2,"typing")
	for x in 15:
		for z in 14:
			var p:=Parcel.new(Vector2i(x,z),0)
			p.build()
			_geometry(p)
	check(empty==0,"void")
	check(repeats==0,"adjacent match")
	check(floating==0,"foundation mismatch")
	check(overlaps==0,"clearance")
	check(duplicate_meshes==0,"coincident instances")
	check(height_max<=4.5 and height_max>0,"retaining wall")
	check(step_max<=.08,"street step")
	check(saturation>=.15,"palette")
	check(is_equal_approx(13.2+Plan.WATER,Game.Terrain.WATER),"river seam")
	report.merge({"heroes":built.size(),"voids":empty,"floating":floating,"overlaps":overlaps,"duplicates":repeats,"coincident":duplicate_meshes,"tagged":tags,"wall_m":snappedf(height_max,.001),"grade_25cm":snappedf(step_max,.0001)})
	await _live()
	report.static_peak_bytes=OS.get_static_memory_peak_usage()
	check(report.static_peak_bytes<3000000000,"static memory")
	report.failures=failures
	print(JSON.stringify(report))
	quit(int(not failures.is_empty()))

func _live()->void:
	var game:=preload("res://main.tscn").instantiate() as Game
	root.add_child(game)
	game._city_shuttle()
	var deadline:=Time.get_ticks_msec()+90000
	while Time.get_ticks_msec()<deadline:
		await process_frame
		if game._loaded and game.city.active.size()==210 and game.world.is_settled(): break
	report.radius=game.world.radius
	check(game.world.radius==16 and game.city.active.size()==210,"stream")
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		report.draw_calls=int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		report.render_primitives=int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		check(report.draw_calls<500,"draw calls")
	_measure_city(game)
	await _edit(game)
	game.free()
	await process_frame

func _measure_city(game:Game)->void:
	# Count resident city MultiMesh geometry, independent of display, culling or shadow passes.
	var triangles:=0
	var batches:=0
	var counts:Dictionary={}
	for node:MultiMeshInstance3D in game.city.find_children("*","MultiMeshInstance3D",true,false):
		var mm:=node.multimesh
		if not mm or not mm.mesh or not node.is_visible_in_tree(): continue
		var n:=mm.instance_count if mm.visible_instance_count<0 else mm.visible_instance_count
		if n<=0: continue
		if not counts.has(mm.mesh):
			var faces:=0
			for surface in mm.mesh.get_surface_count():
				var arrays:=mm.mesh.surface_get_arrays(surface)
				if arrays.is_empty(): continue
				var indices:Variant=arrays[Mesh.ARRAY_INDEX]
				var vertices:Variant=arrays[Mesh.ARRAY_VERTEX]
				if indices!=null: faces+=int(indices.size()/3.0)
				elif vertices!=null: faces+=int(vertices.size()/3.0)
			counts[mm.mesh]=faces
		triangles+=n*int(counts[mm.mesh])
		batches+=mm.mesh.get_surface_count()
	report.city_resident_tris=triangles
	report.city_resident_batches=batches

func _edit(game:Game)->void:
	Regression.snap(game.builder,check)
	var pos:=Vector3(937,13.2+Plan.offset(937,2)+2,2)
	var hit:=game.city.pick_ray(pos,Vector3.DOWN,4)
	check(not hit.is_empty(),"live road ray")
	if hit.is_empty(): return
	var editor:=game.city.editor
	check(editor.paint_at(hit,Color.RED) and editor.sample_at(hit)==Color.RED,"paint and sample")
	check(editor.break_at(hit) and editor.sample_at(hit)==Color.TRANSPARENT,"break")
	check(editor.nav.blocked(hit.position),"close route")
	for frame in 3: await process_frame
	check(game.city.pick_ray(pos,Vector3.DOWN,4).get("structural_id","")!=hit.structural_id,"deleted pick index")
	check(editor.undo() and editor.sample_at(hit)==Color.RED and editor.redo(),"edit history")
	var slot:="foundry_audit_%d"%Time.get_ticks_usec()
	check(game.save_world(slot),"save")
	check(editor.restore_block(hit.parcel) and not editor.nav.blocked(hit.position),"restore")
	check(game.load_world(slot),"reload")
	check(game.city.editor.nav.blocked(hit.position),"broken route persisted")
	DirAccess.remove_absolute(Game.Archive.ROOT+slot+".sav")
	await process_frame

func _proof(data:Dictionary)->void:
	var loader:=preload("res://foundry/foundry_loader.gd").new(data)
	var a:=loader.chunk(Vector2i.ZERO)
	var b:=loader.chunk(Vector2i.ZERO)
	check(not a.heights.is_empty() and a.heights==b.heights and a.tiles==b.tiles and not a.tiles.is_empty(),"repeatable "+str(data.id))
	for v:float in a.heights: check(is_finite(v),"finite height")
	for s:Dictionary in data.stamps:
		check(is_finite(loader.field.sdf(Vector3(s.x,0,s.z))),"finite SDF")
