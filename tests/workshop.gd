extends SceneTree
const Game := preload("res://src/core/game.gd")
const Assembly := preload("res://src/vehicles/vehicle_assembler.gd")
const Design := preload("res://src/vehicles/design.gd")
const Pick := preload("res://src/workshop/picking.gd")
const Pool := preload("res://src/workshop/debris_pool.gd")
const Main := preload("res://main.tscn")
var failed := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failed += 1

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var game := Main.instantiate() as Game
	root.add_child(game)
	game.world.configure(2,12)
	var bench := game.bench
	for i in 4:
		var road:=Design.Coach.plan(i)
		var compiled:=Assembly.compile({"parts":road})
		check(compiled.loose.is_empty(),"road model %d loose %s"%[i,compiled.loose])
	check(not bench.tray.visible,"tray hidden on spawn")
	game.workshop(true)
	check(bench.tray.visible,"tray visible")
	for i in 5:
		var plan := Design.starter(i)
		var data := Assembly.compile({"parts":plan})
		check(data.loose.is_empty(),"factory disconnected %d %s"%[i,data.loose])
		check(data.inertia.is_finite() and data.inertia.x>0 and data.cot.is_finite() and data.col.is_finite(),"mass properties")
		var body := RigidBody3D.new()
		Assembly.install(body,data)
		check(body.get_child_count()==plan.size(),"compound")
		body.free()
	var plan: Array = bench.plans[0]
	var hit := Pick.cast(plan,Vector3(0,8,0),Vector3.DOWN)
	check(hit.index==1,"seat hits first")
	bench._choose(1)
	bench._click(MOUSE_BUTTON_LEFT,hit)
	check(bench.plans[0].size()==plan.size()+1,"mouse place")
	var top := Pick.cast(bench.plans[0],bench.plans[0].back().pos+Vector3.UP*8,Vector3.DOWN)
	bench._click(MOUSE_BUTTON_MIDDLE,top)
	bench._click(MOUSE_BUTTON_RIGHT,top)
	check(bench.plans[0].size()==plan.size(),"mouse removal")
	bench.paired = true
	bench._choose(62)
	bench.cursor = Vector3i(6,0,3)
	bench.install(bench.candidates(game.builder))
	bench._refresh()
	check(bench.plans[0].size()==plan.size()+2 and bench.spec.loose.size()==2,"mirrored floating warning")
	for id in range(60,85):
		bench._choose(id)
		check(bench.component==id-60,"select module")
	game.workshop(false)
	var pool := Pool.new()
	root.add_child(pool)
	pool.eject(plan,Transform3D.IDENTITY,Vector3.ZERO)
	pool._physics_process(3.1)
	check(pool.pool[0].freeze and not pool.pool[0].visible,"debris recycled")
	var chunk := pool.pool[0]
	pool.eject(plan,Transform3D.IDENTITY,Vector3.ZERO)
	check(pool.pool[0]==chunk and chunk.visible,"debris reused")
	pool.free()
	for i in Design.RoadPlan.Road.FLEET.size():
		var fleet:=Design.RoadPlan.new().plan(i)
		var data:=Assembly.compile({"parts":fleet})
		check(fleet.size()<=bench.LIMIT and data.loose.is_empty(),"street connections %d"%i)
		check(Design.diagnosis(data)=="" and data.axles.size()>=2,"street drivetrain %d"%i)
		var preview:=Node3D.new()
		Design.model(fleet,preview)
		check(preview.get_child_count()==data.axles.size()+1,"batched fixed pieces %d"%i)
		preview.free()
	game.free()
	await process_frame
	print("Workshop failures: ",failed)
	quit(failed)
