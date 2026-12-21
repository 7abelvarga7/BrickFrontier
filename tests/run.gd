extends SceneTree

const Grid := preload("res://src/core/grid.gd")
const Terrain := preload("res://src/world/terrain.gd")
const Job := preload("res://src/world/mesh_job.gd")
const Ink := preload("res://src/world/palette.gd")
const Stream := preload("res://src/world/stream.gd")
const Ray := preload("res://src/building/ray.gd")
const Game := preload("res://src/core/game.gd")
const Main := preload("res://main.tscn")

var _count := 0
var _failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(1920,1080)
	preload("res://tests/foundry_regression.gd").run(check)
	_pad_tests()
	_grid_tests()
	_ray_tests()
	_mesh_tests()
	_seam_tests()
	await _stream_tests()
	await _scene_tests()
	await _persistence()
	await _flight()
	await _rail_and_quests()
	await _polish()
	await _handling()
	# Let the audio mixer release deferred playback handles on its next buffers.
	await create_timer(0.25).timeout
	print("BrickFrontier: %d checks, %d failures" % [_count, _failures])
	quit(1 if _failures else 0)

func check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures += 1
		push_error("FAIL: " + label)

func _pad_tests() -> void:
	const Pad := preload("res://src/core/pad.gd")
	check(Pad.radial(Vector2(0.08,-0.1),0.19)==Vector2.ZERO,"controller drift filtered")
	check(Pad.radial(Vector2(0.55,0),0.16).length()<0.6,"partial analog steering")
	check(Pad.pressure(0.02)==0.0 and Pad.pressure(1.0)==1.0,"analog pedal range")
	check(Pad.edge(0,0.8) and not Pad.edge(0,0.99) and not Pad.edge(0,0.3),"one edit per press")
	Pad.edge(0,0.0)
	check(Pad.edge(0,1.0),"pedal release rearms edit")
	Pad.edge(0,0.0)

func _grid_tests() -> void:
	check(is_equal_approx(Grid.HEIGHT, 1.2) and Grid.BRICK_PLATES == 3, "three plates per brick")
	for y in range(-Grid.LAYERS, Grid.LAYERS + 1):
		var point := Vector3(-0.1, y * Grid.HEIGHT, 0)
		check(Grid.brick_at(point) == Vector3i(-1, y, 0), "brick boundary %d" % y)
		check(Grid.plate_at(point).y == 3 * y, "plate boundary %d" % y)
		check(Grid.brick_at(point - Vector3.UP * 0.0001).y == y - 1, "below boundary %d" % y)
		var cell := Vector3i(y, y, -y)
		check(Grid.brick_at(Grid.center(cell)) == cell, "center roundtrip")
	check(Grid.chunk_at(Vector2i(-1, -13)) == Vector2i(-1, -2), "signed chunks")
	check(Grid.chunk_at(Vector2i(-12, 12)) == Vector2i(-1, 1), "exact chunk border")
	for x in range(-100, 101):
		var p := Vector2i(x, -x)
		var local := p - Grid.origin(Grid.page_at(p))
		check(local.x >= 0 and local.y >= 0 and local.x < Grid.PAGE and local.y < Grid.PAGE, "local page coordinates")
	check(Grid.dirty_pages(Vector3i.ZERO).size() == 1, "interior edit")
	check(Grid.dirty_pages(Vector3i(-24, 1, -24)).size() == 3, "corner edits dirty only face neighbors")
	var pages := Grid.pages_in_view(Vector2i.ZERO, 16)
	check(pages.front() == Vector2i.ZERO and pages.size() < 100, "nearest page first and bounded batch count")
	for offset: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		check(pages.has(Grid.page_at(offset * 16 * Grid.CHUNK)), "16-chunk coverage")

func _ray_tests() -> void:
	var sample := func(c: Vector3i) -> int: return Ink.RED if c == Vector3i.ZERO else 0
	var down := Ray.cast(Vector3(0.5, 4.0, 0.5), Vector3.DOWN, 3.0, sample)
	check(down != null and down.normal == Vector3i.UP and down.id == Ink.RED, "cast through plates")
	var side := Ray.cast(Vector3(-2, 0.5, 0.2), Vector3.RIGHT, 2.0, sample)
	check(side != null and side.normal == Vector3i.LEFT, "side snap from negative x")
	check(Ray.cast(Vector3(-2, 0.5, 0.2), Vector3.RIGHT, 1.99, sample) == null, "finite reach")
	check(Ray.cast(Vector3.ONE, Vector3.ZERO, 10.0, sample) == null, "zero ray")

func _mesh_tests() -> void:
	var job := Job.new(Vector2i.ZERO)
	job.terrain = Terrain.new(Vector2i.ZERO)
	job.terrain.cells[Terrain.index(5, 1, 5)] = Ink.BLUE
	job.terrain.cells[Terrain.index(6, 1, 5)] = Ink.BLUE
	job.terrain.top = 2
	job.mesh_cells()
	check(job.indices.size() == 9 * 6, "two bricks share a culled face and one merged lid")
	check(job.vertices.size() == job.colors.size() and job.vertices.size() == job.normals.size(), "channel lengths")
	check(job.studs.size() == 1 and job.studs.values()[0].size() == 32, "two stud transforms")
	var winding := true
	for i in range(0, job.indices.size(), 3):
		var a := job.vertices[job.indices[i]]
		var b := job.vertices[job.indices[i+1]]
		var c := job.vertices[job.indices[i+2]]
		winding = winding and (b - a).cross(c - a).dot(job.normals[job.indices[i]]) < 0.0
	check(winding, "clockwise triangles on all six sides")
	check(job.make_mesh().get_surface_count() == 1, "single mesh surface per page")
	var boundary := Job.new(Vector2i.ZERO)
	boundary.terrain = Terrain.new(Vector2i.ZERO)
	boundary.terrain.cells[Terrain.index(0, 1, 1)] = Ink.RED
	boundary.terrain.cells[Terrain.index(-1, 1, 1)] = Ink.GOLD
	boundary.terrain.top = 2
	boundary.mesh_cells()
	check(boundary.indices.size() == 5 * 6, "border face culled against padded neighbor")

func _seam_tests() -> void:
	var center := Terrain.new(Vector2i.ZERO)
	var right := Terrain.new(Vector2i.RIGHT)
	var same := Terrain.new(Vector2i.ZERO)
	center.generate({})
	right.generate({})
	same.generate({})
	check(center.cells == same.cells, "deterministic terrain")
	var matches := true
	for y in Grid.LAYERS:
		for z in Grid.PAGE:
			for x: int in [Grid.PAGE - 1, Grid.PAGE]:
				if center.cells[Terrain.index(x, y, z)] != right.cells[Terrain.index(x - Grid.PAGE, y, z)]:
					matches = false
	check(matches, "neighbor storage agrees on both sides of the seam")
	var north := Terrain.new(Vector2i.UP)
	north.generate({})
	for x in Grid.MACRO:
		for z in Grid.MACRO:
			check(center.sample(Vector3i(x,Terrain.GROUND-1,z))==center.sample(Vector3i(0,Terrain.GROUND-1,0)),"uniform 2×2 terrain")

func _settle(world: Stream, point: Vector3) -> bool:
	var deadline := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < deadline:
		world.advance(point)
		if world.is_settled():
			return true
		await process_frame
	return false

func _stream_tests() -> void:
	var world := Stream.new()
	root.add_child(world)
	var near := Vector3(23.5, 8, 0.5)
	world.configure(2, 12.0)
	check(await _settle(world, near), "threaded near pages ready")
	var cell := Vector3i(23, Grid.LAYERS - 1, 0)
	check(world.edit(cell, Ink.RED), "place at top layer")
	check(world.block(cell) == Ink.RED, "edit visible immediately")
	world.advance(near)
	check(world.edit(cell, Ink.BLUE), "edit during pending job")
	check(await _settle(world, near) and world.block(cell) == Ink.BLUE, "latest revision wins")
	check(world._pages[Vector2i.RIGHT].terrain.sample(cell) == Ink.BLUE, "neighbor halo refreshed")
	check(not world.edit(Vector3i(0, 0, 0), 0) and not world.edit(cell + Vector3i.UP, Ink.RED), "protected floor and ceiling")
	check(await _settle(world, Vector3(770, 10, -300)) and world.block(cell) == Grid.UNKNOWN, "far pages evicted")
	check(await _settle(world, near) and world.block(cell) == Ink.BLUE, "edits survive streaming")
	world.advance(Vector3(-400, 10, 400))
	world.free()
	await process_frame

func _scene_tests() -> void:
	var game := Main.instantiate() as Game
	root.add_child(game)
	check(ProjectSettings.get_setting("rendering/renderer/rendering_method") == "forward_plus", "Beauty project")
	check(game.world.radius == 16 and game.hud.preset == 1, "Balanced default")
	check(await _settle(game.world, game.player.position), "default view loaded")
	await process_frame
	var world := game.world
	print("Balanced: %d chunks, %d page meshes, %d near stud batches" % [world.active_chunks(), world._pages.size(), world._near.size()])
	check(game.builder.size_id==4 and game.builder.slots.size()==10,"2x2 default and ten hotbar slots")
	check(not world.site_audit.has("Grand Starlight Observatory") and not world.site_audit.has("Meridian City"),"legacy sites retired")
	var anchor := Vector3i(-126,33,-2)
	var part: Dictionary = world.parts[anchor]
	check(not world.is_landmark(anchor),"generated village road remains editable")
	check(game.builder._apply({"placed":false,"part":part},true),"creative road removal")
	var snapshot := world.snapshot()
	check(snapshot.removed.has(part.source_uid),"saved site deletion")
	check(game.builder._apply({"placed":false,"part":part},false),"restore generated piece")
	check(world._near.size() > 0 and world._near.size() <= 49, "stud LOD bounded")
	check(world.active_chunks() >= 800 and world._pages.size() < 100, "full view batching")
	check(game._loaded and game.player.position.is_equal_approx(Terrain.SPAWN), "safe spawn")
	var flag := game.port.rocket.global_position
	check(game.player.camera.is_position_in_frustum(flag), "spawn frames the landmark")
	check(not game.sky_env.sdfgi_enabled and not game.sky_env.volumetric_fog_enabled, "studio lighting")
	check(Stream.Plastic.get_shader_uniform_list().size() >= 3, "plastic shader compiles")
	check(game.builder.preview.material_override.shader.get_shader_uniform_list().size() > 0, "ghost shader compiles")
	var builder := game.builder
	builder.aim()
	check(builder.target != null and builder.preview.visible, "spawn looks at a buildable face")
	if builder.target:
		var spot := builder.target.cell + builder.target.normal
		check(builder.build(true) and world.plate(spot) == Ink.RED, "placement through live camera")
		check(builder.build(false) and world.plate(spot) == 0, "break new brick")
		check(builder.history(false) and world.plate(spot) == Ink.RED, "undo break")
		check(builder.history(true) and world.plate(spot) == 0, "redo break")
		builder.select(0)
		check(builder.slot == 10, "hotbar wraps")
	var player := game.player
	check(player.occupies(Grid.brick_at(player.position)), "player footprint")
	var wall := Grid.brick_at(player.position) + Vector3i.RIGHT * 2
	world.edit(wall, Ink.GOLD)
	player.move_body(Vector3.RIGHT * 6)
	check(is_equal_approx(player.position.x, wall.x - player.HALF_WIDTH), "swept wall collision")
	player.reset()
	world.edit(wall, Grid.EMPTY)
	player.move_body(Vector3.DOWN * 8)
	check(player.grounded and player.position.is_equal_approx(Terrain.SPAWN), "no tunnelling through floor")
	player.jump()
	player.step(1.0 / 60)
	check(player.position.y > Terrain.SPAWN.y, "ground jump")
	player.toggle_flight()
	player.step(1.0 / 60)
	check(player.flying and is_zero_approx(player.velocity.y), "flight hovers")
	game._menu(true)
	check(game.hud.menu and not builder.visible, "settings pause building")
	game.hud._buttons[0].pressed.emit()
	check(world.radius == 10 and not game.sun.shadow_enabled, "low preset via UI")
	game.hud._buttons[2].pressed.emit()
	check(world.radius == 16 and world.stud_end == 36.0 and game.sun.shadow_enabled, "high preset via UI")
	game.hud.resume_requested.emit()
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_F3
	game._unhandled_input(key)
	check(game.hud.profiler and not game.hud.menu, "F3 and resume")
	game.free()
	await process_frame

func _persistence() -> void:
	var game := Main.instantiate() as Game
	root.add_child(game)
	game.world.configure(2,12)
	var world := game.world
	check(await _settle(world,game.player.position),"small home zone")
	var at := Vector3i(23,40,5)
	var piece := game.builder.Parts.make(at,1,7,Basis.IDENTITY,2)
	check(world.insert(piece),"4×4 plate across page")
	check(not world.insert(piece),"occupied footprint rejected")
	check(world.plate(at+Vector3i(3,0,3))==2 and world.plate(at+Vector3i.UP)==0,"one plate high")
	check(world.edit(Vector3i(23,8,1),0),"edge mine")
	game.builder.clipboard = [piece]
	game.survival = true
	game.ore = 2
	game.craft_parts()
	check(game.stock==18 and game.ore==0,"craft from mined material")
	game.workshop(true)
	press(game,KEY_L)
	var paint := game.Design.paint_index(game.bench.plans[0])
	press(game,KEY_V)
	check(paint>0 and game.bench.bays[0]==1,"independent garage bays")
	game.workshop(false)
	var slot := "test_%d" % Time.get_ticks_usec()
	check(game.save_world(slot),"save archive")
	world.remove_part(at)
	game.stock = 0
	check(game.load_world(slot) and game.stock==18,"restore economy")
	check(await _settle(world,game.player.position),"restore pages")
	check(world.plate(at)==2 and world.block(Vector3i(23,8,1))==0,"chunk and plate round trip")
	check(world._pages[Vector2i.RIGHT].terrain.sample(Vector3i(23,8,1))==0,"restored halo")
	check(game.builder.clipboard.size()==1,"blueprint restored")
	check(game.bench.bays[0]==1,"active garage bay restored")
	game.workshop(true)
	press(game,KEY_V)
	press(game,KEY_V)
	check(game.Design.paint_index(game.bench.plans[0])==paint,"parked chassis finish restored")
	game.workshop(false)
	DirAccess.open("user://saves").remove(slot+".sav")
	game.free()
	await process_frame

func _flight() -> void:
	var game := Main.instantiate() as Game
	root.add_child(game)
	game.world.configure(3,16)
	check(await _settle(game.world,game.player.position),"flight deck loaded")
	game.workshop(true)
	var clear := InputEventKey.new()
	clear.keycode = KEY_BACKSPACE
	clear.shift_pressed = true
	clear.pressed = true
	for index in 5:
		press(game,(KEY_1+index) as Key)
		game._unhandled_input(clear)
		press(game,KEY_ENTER)
		check(game.bench.visible and not game.aboard and game.bench.plans[index].size()==1,"bare frame stays in workshop")
		press(game,KEY_F)
		press(game,KEY_Z)
		check(game.bench.plans[index].size()==1,"undo module group")
		var expected := game.Design.starter(index).size()
		for step in expected:
			press(game,KEY_F)
			if game.bench.plans[index].size()==expected:
				break
		check(game.bench.plans[index].size()==expected and game._workshop_info(),"assemble working vehicle %d"%index)
	game.workshop(false)
	var design := game.Design.stats([game.Design.module("Seat",Vector3.ZERO),game.Design.module("Drive",Vector3(7,0,0))])
	check(design.mass==7 and design.com==Vector3(4,0,0),"weighted mass and center")
	for i in 5:
		var cfg := game.Design.stats(game.bench.plans[i])
		check(cfg.mass>0 and cfg.thrust>0,"starter engine %d"%i)
		if i==1:
			check(game.Design.lift(cfg,30)>cfg.mass*25 and game.Design.lift(cfg,0)==0,"takeoff lift")
		game.workshop(true)
		game.workshop(false)
		check(game.launch(i,Vector3(1,17,-14)),"starter %d launches"%i)
		for j in 15:
			await physics_frame
		check(game.craft.transform.is_finite() and game.craft.linear_velocity.length()<40,"finite starter %d"%i)
		game.dismount()
	var home := Vector3i(1,10,1)
	check(game.world.edit(home,0),"mine at home")
	game.launch(3,Vector3(0,210,-14))
	for j in 4:
		await physics_frame
	check(not game.craft.orbit and not game.travel(1),"tower height stays inside atmosphere")
	game.craft.position=Vector3(0,810,-14)
	for i in 4:
		await physics_frame
	check(game.travel(1),"orbital transfer")
	check(await _settle(game.world,game.player.position),"Luna streamed")
	check(game.world.block(home)==Ink.SLATE or game.world.block(home)==Ink.STONE,"lunar palette")
	check(game.player.gravity==0.25 and game.world.block(home)!=0,"Luna independent edits")
	game.capture()
	game.dismount()
	game.visit(0)
	check(await _settle(game.world,game.player.position) and game.world.block(home)==0,"return to Terra")
	game.free()
	await process_frame

func press(game: Game, key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	game._unhandled_input(event)

func _rail_and_quests() -> void:
	var game := Main.instantiate() as Game
	root.add_child(game)
	game.world.configure(3,16)
	check(await _settle(game.world,game.player.position),"station loaded")
	var train := game.rail
	var start := train.START
	var route_count := 46+game.world.routes.size()
	check(train.links.size()==route_count and train.vehicles.size()==3,"loop plus siding and starter train")
	check(train.bogies.size()==6 and train.vehicles[0].transform.is_finite(),"coupled bogies")
	press(game,KEY_N)
	press(game,KEY_3)
	press(game,KEY_4)
	check(train.consist.size()==5 and train.consist.back()==4,"tanker and lumber attached")
	press(game,KEY_C)
	check(train.paint==1,"train paint")
	press(game,KEY_DELETE)
	press(game,KEY_DELETE)
	train.cursor = Vector3i(80,30,80)
	press(game,KEY_SPACE)
	press(game,KEY_Z)
	check(train.links.size()==route_count and train.consist.size()==3,"track and car removal")
	press(game,KEY_N)
	var bend := train.spline(train.link(start,Vector3i.RIGHT,train.LEFT))
	check(absf(bend.get_baked_length()-TAU)<0.02,"quarter-circle radius four")
	var ramp := train.spline(train.link(start,Vector3i.RIGHT,train.UP))
	check(is_equal_approx(ramp.sample_baked(ramp.get_baked_length()).y,Terrain.SPAWN.y+1.2),"sloped track rises one brick")
	train.driving = true
	var smooth := true
	for tick in 1000:
		var prev := train.vehicles[1].position
		train.step(1.0/60.0,1)
		smooth = smooth and train.vehicles[1].position.distance_to(prev)<0.4 and train.vehicles[0].transform.is_finite()
	check(smooth and train.speed>10,"whole lap without a gap")
	var branch := start+Vector3i.RIGHT*20
	check(train.switch_near(Vector3(branch)*Grid.UNIT),"switch throws")
	train.deploy(branch)
	for i in 360:
		train.step(1.0/60,1)
	check(train.speed==0 and train.vehicles[0].position.z>32,"stops at siding buffer")
	train.driving = false
	var snapshot := train.save()
	train.starter()
	train.restore(snapshot)
	check(train.select_edge(branch).piece==train.RIGHT and train.vehicles[0].position.z>32,"train checkpoint")
	game.player.position = game.port.people[0].global_position
	press(game,KEY_E)
	check(game.expedition.met,"Nova dialogue")
	for cell in game.expedition.pickups:
		game.expedition.update(game.port,game.hud,cell.global_position)
	check(game.expedition.cells.size()==3,"three power cells")
	game.player.position = game.port.position+Vector3(8,0,10)
	press(game,KEY_X)
	game.player.position = game.port.position+game.port.beacon
	press(game,KEY_E)
	press(game,KEY_E)
	check(game.hud.flags==1 and game.hud.gold==31,"beacon rewards only once")
	var initial_helmet:bool=game.expedition.suit[1]
	press(game,KEY_U)
	press(game,KEY_2)
	press(game,KEY_U)
	check(game.expedition.suit[1]!=initial_helmet and game.player.camera.current,"customize and resume")
	press(game,KEY_M)
	check(game.hud.book,"guide opens")
	press(game,KEY_ESCAPE)
	check(not game.hud.book and not game.hud.menu,"guide closes")
	press(game,KEY_N)
	press(game,KEY_2)
	check(train.consist.size()==4 and train.vehicles.size()==4,"couple passenger wagon")
	press(game,KEY_N)
	check(game.sound.bank.size()==10 and game.sound.bank.jet.loop_end==22050,"generated PCM loop and sound bank")
	game.free()
	await process_frame

func _polish() -> void:
	var game := Main.instantiate() as Game
	root.add_child(game)
	game.world.configure(3,30)
	check(await _settle(game.world,game.player.position),"audit port loaded")
	await process_frame
	var world := game.world
	var parts := game.builder.Parts
	var plate := Vector3i(6,70,17)
	for kind in parts.KINDS.size():
		var turn := Basis.IDENTITY
		for axis: Vector3 in [Vector3.UP,Vector3.RIGHT,Vector3.BACK]:
			turn = turn.rotated(axis,PI/2)
			var item := parts.make(plate,kind,6,turn,1)
			var filled: Vector3i = parts.footprint_cells(item)[0]
			check(world.insert(item) and world.plate(filled)>0,"place %s rotated"%parts.KINDS[kind])
			world.upload_parts()
			check(world.remove_part(plate) and world.plate(filled)==0,"remove rotated part")
	for i in parts.SIZES.size():
		var shape := parts.make(plate,1,i,Basis.IDENTITY,1)
		var span: Vector2i = parts.SIZES[i]
		check(parts.footprint_cells(shape).size()==span.x*span.y,"footprint %d"%i)
	check(world.insert(parts.make(Vector3i(1,33,15),9,4,Basis.IDENTITY,2)),"door fits")
	var door := Vector3i(1,33,15)
	check(world.toggle_door(door,game.player) and world.solid(door)==0 and world.plate(door)==2,"open door still targetable")
	check(world.toggle_door(door,game.player) and world.solid(door)==2,"close door")
	check(world.remove_part(door),"remove door")
	check(Engine.max_fps==60 and ProjectSettings.get_setting("display/window/vsync/vsync_mode")==1,"60 cap and VSync by default")
	check(game.sky_env.fog_density<0.002 and game.sky_env.tonemap_mode==Environment.TONE_MAPPER_ACES,"light distance haze and ACES")
	check(preload("res://src/shaders/toy.gdshader").get_shader_uniform_list().size()>0,"prop shader interface")
	check((game.sky_env.sky.sky_material as ShaderMaterial).shader==preload("res://src/shaders/firmament.gdshader"),"ring uses sky layer")
	var camera := game.player.camera
	for p: Vector3 in [game.player.position,game.port.rocket.global_position+Vector3.UP*11.6,game.port.position+Vector3(10.5,7.22,1.57),game.port.position+Vector3(-10.5,7.22,1.57)]:
		check(camera.is_position_in_frustum(p),"1080p composition %s"%p)
	game.builder.aim()
	var spot := game.builder.candidate.at as Vector3i
	game.builder.clipboard = [parts.make(Vector3i.ZERO,1,0,Basis.IDENTITY,1),parts.make(Vector3i.RIGHT,1,0,Basis.IDENTITY,2)]
	world.insert(parts.make(spot+Vector3i.RIGHT,1,0,Basis.IDENTITY,3))
	check(not game.builder.paste() and world.plate(spot)==0,"overlap aborts whole paste")
	world.remove_part(spot+Vector3i.RIGHT)
	check(game.builder.paste() and game.builder.history(false) and world.plate(spot)==0,"paste and undo as group")
	game.workshop(true)
	press(game,KEY_4)
	press(game,KEY_SPACE)
	press(game,KEY_ENTER)
	check(game.aboard and game.craft.design.size()==game.Design.starter(3).size()+1,"custom skiff assembled")
	var slot := "audit_%d" % Time.get_ticks_usec()
	check(game.save_world(slot),"in-vehicle save")
	game.dismount()
	check(game.load_world(slot) and game.aboard and game.craft.spaceworthy(),"restore pilot into ship")
	check(await _settle(world,game.player.position),"vehicle restore ready")
	for planet: int in [1,2,3,0]:
		game.craft.position = Vector3(0,810,-14)
		game.craft.landing = false
		for i in 4:
			await physics_frame
		check(game.craft.orbit and game.travel(planet),"approach planet %d"%planet)
		check(await _settle(world,game.player.position),"stream planet %d"%planet)
		check(game.player.gravity==Terrain.GRAVITY[planet] and world.planet==planet,"local gravity and terrain")
		check(not game.port.skiff.visible and game.craft.transform.is_finite(),"single skiff on approach")
		check(world.edit(Vector3i(12,35,12),planet+1),"edit planet %d"%planet)
	check(game.save_world(slot),"archive all planets")
	check(game.load_world(slot) and game.planets.size()==4,"restore all planets")
	for i in 4:
		check(game.planets[i].edits[Vector3i(12,35,12)]==i+1,"distinct edits for planet %d"%i)
	var dir := DirAccess.open("user://saves")
	var corrupt := FileAccess.open("user://saves/"+slot+".sav",FileAccess.WRITE)
	corrupt.store_32(0)
	corrupt.close()
	check(game.load_world(slot) and game.planets.size()==1,"recover backup if primary truncated")
	dir.remove(slot+".sav")
	dir.remove(slot+".bak")
	game.free()
	await process_frame

func hold(key: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = key
	e.physical_keycode = key
	e.pressed = down
	Input.parse_input_event(e)

func _handling() -> void:
	var game := Main.instantiate() as Game
	root.add_child(game)
	check(await _settle(game.world,game.player.position),"handling course streamed")
	for index in 5:
		var launch_at := Vector3(-76,14,-44) if index==2 else Vector3(0,15,-14)
		game.launch(index,launch_at)
		var yaw := game.craft.rotation.y
		hold(KEY_W,true)
		if index in [3,4]:
			hold(KEY_SPACE,true)
		for i in 110:
			await physics_frame
			if i==50:
				hold(KEY_A,true)
		var ship := game.craft
		check(ship.transform.is_finite() and ship.position.distance_to(launch_at)>8,"powered motion %d"%index)
		check(absf(ship.rotation.y-yaw)>0.2,"steering %d"%index)
		if index==2:
			check(absf(ship.position.y-Terrain.WATER)<1.0,"speedboat stays afloat on river")
		elif index in [1,3,4]:
			check(ship.position.y>launch_at.y+4,"airborne %d"%index)
		hold(KEY_A,false)
		hold(KEY_SPACE,false)
		hold(KEY_W,false)
		game.dismount()
		await process_frame
	game.launch(3,Vector3(0,15,-14))
	hold(KEY_SPACE,true)
	for i in 1900:
		await physics_frame
		if game.craft.orbit: break
	hold(KEY_SPACE,false)
	check(game.craft.orbit and game.travel(1),"rise through atmosphere with flight controls")
	check(await _settle(game.world,game.player.position),"automatic approach streams destination")
	for i in 380:
		await physics_frame
	check(absf(game.craft.position.y-game.craft.ride_height)<0.25 and absf(game.craft.linear_velocity.y)<0.5,"soft touchdown on Luna")
	game.free()
	await process_frame
