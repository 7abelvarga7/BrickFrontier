extends Node3D
const Design := preload("res://src/vehicles/design.gd")
const Parts := preload("res://src/building/parts.gd")
const Builder := preload("res://src/building/builder.gd")
const Grid := preload("res://src/core/grid.gd")
const LIMIT := 256
const BAYS := 3
const K := preload("res://src/world/kit.gd")
const Tray := preload("res://src/workshop/tray.gd")
const Catalog := preload("res://src/core/brick_catalog.gd")
const Coords := preload("res://src/core/grid_coords.gd")
const Assembler := preload("res://src/vehicles/vehicle_assembler.gd")
const Pick := preload("res://src/workshop/picking.gd")
const Workshop := preload("res://src/workshop/workshop.gd")
var overlay := preload("res://src/workshop/overlays.gd").new()
var orbit := preload("res://src/workshop/orbit.gd").new()
var tray := Tray.new()
var builder_ref: Builder
var spec: Dictionary = {}
var mouse_snap := false
var module_turn := Basis.IDENTITY
var bays: Array = []
var parked: Dictionary = {}
var redo: Array = []
var zoom := 1.0
var inspect := false
var balance := MeshInstance3D.new()
var platform: MeshInstance3D
var plans: Array = []:
	set(value):
		plans = value
		for stack: Array in history:
			stack.clear()
		message = ""
var choice := 0
var cursor := Vector3i(0,5,0)
var component := -1
var preview: Node3D
var ghost: Node3D
var camera := Camera3D.new()
var yaw := 0.47
var caption := ""
var paired := false
var history: Array = []
var cached: Array = []
var message := ""
var sampled:Dictionary={}
var ghost_items:Array=[]
var ghost_material:=StandardMaterial3D.new()

func _recipe() -> Array:
	for item:Dictionary in plans[choice]:
		if item.has("fleet"):return Design.RoadPlan.new().plan(item.fleet)
		if item.has("style"):
			return Design.Coach.plan(item.style)
	return Design.starter(choice)

func _load_model(index:int) -> void:
	choice=0
	if index>=10:
		apply_plan(Design.RoadPlan.new().plan(index-10))
		message=Design.RoadPlan.Road.NAMES[index-10]
	else:
		apply_plan(Design.starter(0) if index==0 else Design.Coach.plan(index-1))
		message="Rover" if index==0 else Design.Coach.TITLES[index-1]
	sampled.clear()
	_refresh()

func _ready() -> void:
	for i in Design.NAMES.size():
		plans.append(Design.starter(i))
		for slot in BAYS:
			history.append([])
			redo.append([])
		bays.append(0)
	_setup_garage()
	add_child(camera)
	add_child(overlay)
	add_child(tray)
	tray.action.connect(_action)
	tray.recipe.connect(_load_model)
	tray.select.connect(_choose)
	tray.bay_selected.connect(func(index:int)->void:
		if index==bays[choice]:return
		message=""
		_switch_bay(index-bays[choice])
		_refresh())
	visibility_changed.connect(_visibility)
	hide()

func _setup_garage() -> void:
	var kit := K.new()
	var steel := Color("38485e")
	var dark := Color("212e41")
	kit.box(Vector3(0,-0.65,0),Vector3(88,0.2,88),dark)
	kit.drum(Vector3(0,-0.35,0),9.35,0.42,steel,Vector3.ZERO,false,-1,64)
	kit.drum(Vector3(0,-0.13,0),9.15,0.08,K.SILVER,Vector3.ZERO,false,-1,64)
	kit.drum(Vector3(0,-0.08,0),9.06,0.16,dark,Vector3.ZERO,false,-1,64)
	for line in range(-8,9):
		var length := 2.0*sqrt(81.0-line*line)
		var ink := Color("80b4c9") if line==0 else steel
		kit.box(Vector3(line,0.006,0),Vector3(0.025,0.015,length),ink)
		kit.box(Vector3(0,0.008,line),Vector3(length,0.018,0.025),ink)
	for side: int in [-1,1]:
		for i in 12:
			kit.drum(Vector3(side*6,0.08,i-5.5),0.29,0.16,steel)
		kit.box(Vector3(side*0.39,0.04,-5),Vector3(0.25,0.04,1.34),K.GOLD,Vector3(0,side*0.71,0))
	for i in 32:
		var angle := TAU*i/32
		kit.box(Vector3.BACK.rotated(Vector3.UP,angle)*8.71+Vector3.UP*0.032,Vector3(0.72,0.05,0.18),K.GOLD if i%4==0 else K.SILVER,Vector3(0,angle,0))
	# A complete service hangar behind the turntable in every orbit direction.
	for i in 32:
		var angle := TAU*i/32
		var axis := Vector3.BACK.rotated(Vector3.UP,angle)
		var rot := Vector3(0,angle,0)
		kit.box(axis*29+Vector3.UP*10,Vector3(5.78,22,0.5),steel,rot)
		kit.box(axis*28.6+Vector3.UP*6,Vector3(5.35,8,0.24),dark,rot)
		for y: float in [1.0,10.6]:
			kit.box(axis*28.4+Vector3.UP*y,Vector3(5.48,0.12,0.18),K.CYAN if i%4 else K.GOLD,rot,true)
		if i%2==0:
			kit.box(axis*28+Vector3.UP*6,Vector3(0.65,14,0.9),K.INK,rot)
			for y in 5:
				kit.drum(axis*27.5+Vector3.UP*(y+1),0.19,0.12,K.SILVER,Vector3(PI/2,angle,0))
	platform = kit.bake(self)
	platform.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dot := SphereMesh.new()
	dot.radius = 0.18
	dot.height = 0.36
	balance.mesh = dot
	var marker := StandardMaterial3D.new()
	marker.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.no_depth_test = true
	marker.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	marker.render_priority = 4
	marker.albedo_color = K.GOLD
	balance.material_override = marker
	balance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(balance)
	balance.hide()

func save_garage() -> Dictionary:
	return {"bays":bays.duplicate(),"parked":parked.duplicate(true),"choice":choice}

func load_garage(data: Dictionary) -> void:
	parked = data.get("parked",{}).duplicate(true)
	choice = clampi(data.get("choice",0),0,Design.NAMES.size()-1)
	for i in bays.size():
		bays[i] = clampi(data.bays[i],0,BAYS-1) if data.get("bays",[]).size()==bays.size() else 0
	for stack: Array in redo:
		stack.clear()
	for stack: Array in history:
		stack.clear()
	message = ""

func _index() -> int:
	return choice*BAYS+bays[choice]

func _switch_bay(direction: int) -> void:
	parked[_index()] = plans[choice]
	bays[choice] = wrapi(bays[choice]+direction,0,BAYS)
	if parked.has(_index()):
		plans[choice] = parked[_index()]
		parked.erase(_index())
	else:
		plans[choice] = Design.starter(choice)
		message = "New bay"

func candidates(builder: Builder) -> Array:
	var pos := Vector3(cursor)*Grid.UNIT
	var items: Array = []
	if component>=0:
		var mod := Design.module(Design.MODULES[component],pos)
		mod.turn = module_turn
		mod.rotation = Coords.rotation(module_turn)
		items.append(mod)
	else:
		var part := Parts.make(Vector3i.ZERO,builder.kind,builder.size_id,builder.turn,builder.slot)
		items.append({"brick":part,"pos":pos})
	for key:String in sampled:
		items[0][key]=sampled[key]
	if mouse_snap:
		Workshop.mount(items[0],cursor)
	if paired and absf(items[0].pos.x)>0.001:
		items.append(Workshop.mirrored(items[0]))
	return items

func occupied(plan: Array, item: Dictionary) -> bool:
	for existing: Dictionary in plan:
		if existing.pos.distance_squared_to(item.pos)<0.0001 and existing.get("type","")==item.get("type",""):
			return true
	return false

func _position_camera() -> void:
	var focus := Vector3.UP*0.65
	camera.far = 72.0
	camera.position = focus+orbit.arm(yaw)*zoom
	camera.look_at(global_position+focus)

func show_plan(builder: Builder) -> void:
	builder_ref = builder
	show()
	camera.current = true
	_position_camera()
	var plan: Array = plans[choice]
	if not preview or cached!=plan:
		if preview:
			preview.free()
		preview = Node3D.new()
		add_child(preview)
		Design.model(plan,preview)
		cached = plan.duplicate()
		spec = Assembler.compile({"parts":plan})
	var floor_y := 0.0
	for bounds: AABB in spec.boxes:
		floor_y = minf(floor_y,bounds.position.y)
	platform.position.y = floor_y-0.02
	var additions := candidates(builder)
	if not ghost or ghost_items!=additions:
		if ghost:
			ghost.free()
		ghost_items=additions
		ghost = Node3D.new()
		add_child(ghost)
		Design.model(additions,ghost)
		ghost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ghost_material.no_depth_test = true
		for node: Node in ghost.find_children("*","MeshInstance3D",true,false):
			(node as MeshInstance3D).material_override = ghost_material
			(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for node: Node in ghost.find_children("*","Light3D",true,false):
			node.hide()
	var blocked := additions.size()+plan.size()>LIMIT
	for item: Dictionary in additions:
		blocked = blocked or occupied(plan,item)
	ghost_material.albedo_color = Color(1,0.22,0.09,0.6) if blocked else Color(0.2,1,1,0.54)
	var name_text: String = builder.label() if component<0 else Design.MODULES[component]+(" ±X" if paired else "")
	var cfg := spec
	overlay.refresh(plan,cfg,paired,inspect)
	tray.bay_info(bays[choice],plan.size(),not history[_index()].is_empty(),not redo[_index()].is_empty())
	tray.update_info(choice,bays[choice],Workshop.id_for(additions[0]),builder.slot,paired,inspect,cfg.loose.size())
	balance.visible = inspect
	balance.position = cfg.com
	ghost.visible = not inspect
	var status := message if message else Design.diagnosis(cfg)
	if inspect:
		var com: Vector3 = cfg.com
		caption = "Balance  %.1f, %.1f, %.1f   ·   %.1f kg   ·   %.1f N/kg drive   ·   %.1f N/kg lift   ·   I   Return" % [com.x,com.y,com.z,cfg.mass,cfg.thrust/maxf(cfg.mass,1),cfg.vertical/maxf(cfg.mass,1)]
		return
	if status.is_empty():
		status = "Ready"
	caption = "Bay %d   /   %s  ·  %.1f kg  ·  %d N  ·  %d/256  ·  %s" % [bays[choice]+1,name_text,cfg.mass,cfg.thrust,plan.size(),status]

func apply_plan(next: Array) -> void:
	if next==plans[choice]:
		return
	var stack: Array = history[_index()]
	redo[_index()].clear()
	stack.append(plans[choice])
	if stack.size()>32:
		stack.pop_front()
	plans[choice] = next

func install(items: Array) -> void:
	var plan: Array = plans[choice]
	if plan.size()+items.size()>LIMIT:
		message = "256 piece limit"
		return
	var next := plan.duplicate()
	var finish := Design.paint_index(plan)
	for source: Dictionary in items:
		var item := source.duplicate()
		if finish or source.has("paint"):
			item.paint = finish
		if occupied(next,item):
			message = "Mount occupied"
			return
		next.append(item)
	apply_plan(next)

# Reuse the factory hardpoints to fit a functional pair in a single action.
func fit_next() -> void:
	var plan: Array = plans[choice]
	var additions: Array = []
	for item: Dictionary in _recipe():
		if occupied(plan,item):
			continue
		if additions.is_empty() or Workshop.id_for(item)==Workshop.id_for(additions[0]):
			additions.append(item)
	if additions.is_empty():
		message = "All factory parts fitted"
	else:
		install(additions)
		if message.is_empty():
			message = "+ %s ×%d" % [Catalog.get_part(Workshop.id_for(additions[0])).label,additions.size()]

# Measure in model coordinates to preserve stud pitch even on half-plate mounts.
func _stack(builder: Builder) -> void:
	mouse_snap = false
	sampled.clear()
	component = -1
	var item: Dictionary = candidates(builder)[0]
	var half := (item.brick.turn*item.brick.dims as Vector3).abs()*0.5
	var mount := -INF
	for piece: Dictionary in plans[choice]:
		var radius := Pick.size(piece)*0.5
		var offset := (piece.pos-item.pos as Vector3).abs()
		if offset.x<radius.x+half.x-0.001 and offset.z<radius.z+half.z-0.001:
			mount = maxf(mount,piece.pos.y+radius.y)
	if not is_finite(mount):
		message = "No support here"
		return
	if mount+half.y>18*Grid.UNIT.y:
		message = "Above build limit"
		return
	item.pos.y = mount+half.y
	install([item])
	if not message:
		cursor.y = ceili((mount+half.y*3)/Grid.UNIT.y)
		message = "Stacked"

func edit(event: InputEventKey, builder: Builder) -> void:
	var pos := Vector3(cursor)*Grid.UNIT
	var plan: Array = plans[choice]
	message = ""
	if event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_PAGEUP,KEY_PAGEDOWN,KEY_HOME]:
		mouse_snap = false
	if event.keycode not in [KEY_A,KEY_D,KEY_W,KEY_S,KEY_I]:
		inspect = false
	if event.keycode in [KEY_J,KEY_Q,KEY_TAB]: sampled.clear()
	match event.keycode:
		KEY_V: _switch_bay(-1 if event.shift_pressed else 1)
		KEY_I: inspect = not inspect
		KEY_W: zoom = maxf(0.42,zoom-0.1)
		KEY_S: zoom = minf(1.72,zoom+0.1)
		KEY_HOME:
			orbit.pitch = 0.499
			cursor = Vector3i(0,5,0)
			yaw = 0.47
			zoom = 1.0
		KEY_L:
			var finish := wrapi(Design.paint_index(plan)+(-1 if event.shift_pressed else 1),0,Design.FINISH.size())
			var painted := plan.duplicate(true)
			for item: Dictionary in painted:
				item.paint = finish
				item.erase("dye")
				if item.has("mould") and item.has("fleet"):
					var fleet_id:int=Design.RoadPlan.Road.FLEET[item.fleet]
					var enamel:=Color(Design.RoadPlan.Road.PAINT[fleet_id])
					if fleet_id in [7,8]:enamel=Color("137976") if fleet_id==7 else Color("ba202d")
					if item.mould.color==enamel or item.mould.color==K.WHITE:
						item.dye=Design.Coach.PAINT[finish]
			apply_plan(painted)
			message = Design.FINISH_NAMES[finish] if not painted.is_empty() else "Fit a frame first"
		KEY_1,KEY_2,KEY_3,KEY_4,KEY_5: choice = event.keycode-KEY_1
		KEY_LEFT: cursor.x -= 1
		KEY_RIGHT: cursor.x += 1
		KEY_UP: cursor.z -= 1
		KEY_DOWN: cursor.z += 1
		KEY_PAGEUP: cursor.y += 1
		KEY_PAGEDOWN: cursor.y -= 1
		KEY_A: yaw -= PI/8
		KEY_D: yaw += PI/8
		KEY_M:
			paired = not paired
			message = "Mirror modules ON" if paired else "Mirror modules OFF"
		KEY_X: _stack(builder)
		KEY_F: fit_next()
		KEY_Z:
			if not history[_index()].is_empty():
				redo[_index()].append(plan)
				plans[choice] = history[_index()].pop_back()
		KEY_Y:
			if not redo[_index()].is_empty():
				history[_index()].append(plan)
				plans[choice] = redo[_index()].pop_back()
		KEY_J: component = wrapi(component+(-1 if event.shift_pressed else 1),-1,Design.MODULES.size())
		KEY_Q:
			component = -1
			builder.kind = (builder.kind+1)%Parts.KINDS.size()
		KEY_TAB: builder.size_id = (builder.size_id+1)%Parts.SIZES.size()
		KEY_R:
			if component>=0:
				module_turn = Coords.basis(Coords.rotation(module_turn.rotated(Vector3.UP,PI/2)))
			else:
				builder.rotate_part(Vector3.UP)
		KEY_T: builder.rotate_part(Vector3.RIGHT)
		KEY_G: builder.rotate_part(Vector3.BACK)
		KEY_C: builder.select(builder.slot+1)
		KEY_BACKSPACE:
			if event.shift_pressed:
				apply_plan([Design.module("Frame",Vector3.ZERO)])
				message = "F fits next module"
			else:
				apply_plan(Design.starter(choice))
		KEY_DELETE:
			var best := -1
			var distance := 0.9
			for i in plan.size():
				var d := pos.distance_to(plan[i].pos)
				if d<distance:
					distance = d
					best = i
			if best>=0:
				var next := plan.duplicate()
				next.remove_at(best)
				apply_plan(next)
		KEY_P:
			var additions: Array = []
			for p: Dictionary in builder.clipboard:
				additions.append({"brick":p,"pos":pos+Parts.center(p)})
			install(additions)
		KEY_SPACE: install(candidates(builder))
	if not mouse_snap:
		cursor = cursor.clamp(Vector3i(-8,-6,-8),Vector3i(8,18,8))
	show_plan(builder)

func _visibility() -> void:
	tray.visible = visible
	orbit.pressed = false
	mouse_snap = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if visible else Input.MOUSE_MODE_CAPTURED

func _action(key: int, shift: bool) -> void:
	get_parent().call("_pad_key",key,shift)

func _refresh() -> void:
	show_plan(builder_ref)
	if get_parent().has_method("_workshop_info"):
		get_parent().call("_workshop_info")

func _choose(id: int) -> void:
	var record := Catalog.get_part(id)
	if record.is_empty():
		return
	sampled.clear()
	module_turn = Basis.IDENTITY
	component = Design.MODULES.find(record.module)
	if component<0:
		builder_ref.kind = record.kind
		builder_ref.size_id = record.size
	message = ""
	inspect = false
	_refresh()

func _pick(screen: Vector2) -> Dictionary:
	var origin := to_local(camera.project_ray_origin(screen))
	var direction := global_basis.inverse()*camera.project_ray_normal(screen)
	var hit := Pick.cast(plans[choice],origin,direction)
	if hit.is_empty() and direction.y < -0.001:
		var floor_point := origin+direction*(-origin.y/direction.y)
		if floor_point.length()<10:
			hit = {"point":floor_point,"normal":Vector3.UP,"index":-1}
	return hit

func _snap(hit: Dictionary) -> bool:
	if hit.is_empty():
		return false
	var at := Pick.snap(hit,candidates(builder_ref)[0])
	if (absi(at.x)>12 or absi(at.z)>12 or at.y>24 or at.y< -8):
		return false
	if at!=cursor or not mouse_snap:
		mouse_snap = true
		cursor = at
		_refresh()
	return true

func _click(button: int, hit: Dictionary, dye:=false) -> void:
	if hit.is_empty():
		return
	var index: int = hit.index
	var plan: Array = plans[choice]
	message = ""
	inspect = false
	if dye and button==MOUSE_BUTTON_LEFT and index>=0 and (plan[index].has("brick") or plan[index].has("mould")):
		var tinted:=plan.duplicate()
		tinted[index]=plan[index].duplicate(true)
		if tinted[index].has("brick"):tinted[index].brick.color=builder_ref.slot
		tinted[index].dye=builder_ref.slot
		apply_plan(tinted)
		message="Painted piece"
	elif button==MOUSE_BUTTON_LEFT and _snap(hit):
		install(candidates(builder_ref))
	elif index>=0 and button==MOUSE_BUTTON_RIGHT:
		var next := plan.duplicate()
		var item: Dictionary = next.pop_at(index)
		if paired:
			var partner := Workshop.mirrored(item)
			for i in next.size():
				if Workshop.id_for(next[i])==Workshop.id_for(partner) and partner.pos.is_equal_approx(next[i].pos):
					next.remove_at(i)
					break
		apply_plan(next)
	elif index>=0 and button==MOUSE_BUTTON_MIDDLE:
		var item: Dictionary = plan[index]
		if item.has("brick"):
			builder_ref.turn = item.brick.turn
			builder_ref.select(item.brick.color)
		_choose(Workshop.id_for(item))
		for key:String in ["deck","bucket","detail","paint","dye","mould"]:
			if item.has(key): sampled[key]=item[key]
		module_turn = item.get("turn",Basis.IDENTITY)
	_refresh()

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not builder_ref:
		return
	if event is InputEventMouseMotion:
		if orbit.pressed:
			yaw += orbit.drag(event.position,event.relative)
			_position_camera()
		elif not inspect:
			_snap(_pick(event.position))
	elif event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_MIDDLE:
			orbit.pressed = event.pressed
			if event.pressed:
				orbit.down = event.position
				orbit.dragged = false
			elif not orbit.dragged:
				_click(event.button_index,_pick(event.position))
		elif event.pressed:
			if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				_action(KEY_W if event.button_index==MOUSE_BUTTON_WHEEL_UP else KEY_S,false)
			else:
				_click(event.button_index,_pick(event.position),event.shift_pressed)
	else:
		return
	get_viewport().set_input_as_handled()
