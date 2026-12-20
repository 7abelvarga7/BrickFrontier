extends Node3D
const Design := preload("res://src/vehicles/design.gd")
const Parts := preload("res://src/building/parts.gd")
const Builder := preload("res://src/building/builder.gd")
const Grid := preload("res://src/core/grid.gd")
const LIMIT := 128
const BAYS := 3
const K := preload("res://src/world/kit.gd")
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

func _ready() -> void:
	for i in Design.NAMES.size():
		plans.append(Design.starter(i))
		for slot in BAYS:
			history.append([])
			redo.append([])
		bays.append(0)
	_setup_garage()
	add_child(camera)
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
		items.append(Design.module(Design.MODULES[component],pos))
		if paired and cursor.x!=0:
			items.append(Design.module(Design.MODULES[component],Vector3(-pos.x,pos.y,pos.z)))
	else:
		var part := Parts.make(Vector3i.ZERO,builder.kind,builder.size_id,builder.turn,builder.slot)
		items.append({"brick":part,"pos":pos})
	return items

func occupied(plan: Array, item: Dictionary) -> bool:
	for existing: Dictionary in plan:
		if existing.pos.distance_squared_to(item.pos)<0.0001 and existing.get("type","")==item.get("type",""):
			return true
	return false

func show_plan(builder: Builder) -> void:
	show()
	camera.current = true
	var focus := Vector3(cursor)*Grid.UNIT*clampf(1.0-0.64*zoom,0.08,0.8)
	platform.position.y = minf(-1.85,cursor.y*Grid.UNIT.y-0.78)
	camera.position = focus+Vector3(0,6,11).rotated(Vector3.UP,yaw)*zoom
	camera.look_at(global_position+focus)
	var plan: Array = plans[choice]
	if not preview or cached!=plan:
		if preview:
			preview.free()
		preview = Node3D.new()
		add_child(preview)
		Design.model(plan,preview)
		cached = plan.duplicate()
	if ghost:
		ghost.free()
	ghost = Node3D.new()
	add_child(ghost)
	var additions := candidates(builder)
	Design.model(additions,ghost)
	var material := StandardMaterial3D.new()
	var blocked := additions.size()+plan.size()>LIMIT
	for item: Dictionary in additions:
		blocked = blocked or occupied(plan,item)
	material.albedo_color = Color(1,0.22,0.09,0.6) if blocked else Color(0.2,1,1,0.54)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test = true
	for node: Node in ghost.find_children("*","MeshInstance3D",true,false):
		(node as MeshInstance3D).material_override = material
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for node: Node in ghost.find_children("*","Light3D",true,false):
		node.hide()
	var name_text: String = builder.label() if component<0 else Design.MODULES[component]+(" ±X" if paired else "")
	var cfg := Design.stats(plan)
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
	caption = "Bay %d   /   %s  ·  %.1f kg  ·  %d N  ·  %d/128  ·  %s" % [bays[choice]+1,name_text,cfg.mass,cfg.thrust,plan.size(),status]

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
		message = "128 piece limit"
		return
	var next := plan.duplicate()
	var finish := Design.paint_index(plan)
	for source: Dictionary in items:
		var item := source.duplicate()
		if finish:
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
	for item: Dictionary in Design.starter(choice):
		if occupied(plan,item):
			continue
		if additions.is_empty() or item.type==additions[0].type:
			additions.append(item)
	if additions.is_empty():
		message = "All factory parts fitted"
	else:
		install(additions)
		if message.is_empty():
			message = "+ %s ×%d" % [additions[0].type,additions.size()]

# Measure in model coordinates to preserve stud pitch even on half-plate mounts.
func _stack(builder: Builder) -> void:
	component = -1
	var item: Dictionary = candidates(builder)[0]
	var half := (item.brick.turn*item.brick.dims as Vector3).abs()*0.5
	var mount := -INF
	for piece: Dictionary in plans[choice]:
		var radius := Vector3.ONE*0.39
		if piece.has("brick"):
			radius = (piece.brick.turn*piece.brick.dims as Vector3).abs()*0.5
		else:
			match piece.type:
				"Frame": radius = Vector3(1.43,0.38,2.25)
				"Seat": radius = Vector3(1.13,0.695,1.23)
				"Wing": radius = Vector3(2.185,0.115,0.895)
				"Hull": radius = Vector3(0.64,0.49,2.725)
				"Drive","Steer": radius = Vector3(0.37,0.86,0.86)
				"Rotor": radius = Vector3(4.5,0.515,4.5)
				"Jet","Boost": radius = Vector3(0.56,0.56,0.75)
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
	if event.keycode not in [KEY_A,KEY_D,KEY_W,KEY_S,KEY_I]:
		inspect = false
	match event.keycode:
		KEY_V: _switch_bay(-1 if event.shift_pressed else 1)
		KEY_I: inspect = not inspect
		KEY_W: zoom = maxf(0.42,zoom-0.1)
		KEY_S: zoom = minf(1.72,zoom+0.1)
		KEY_HOME:
			cursor = Vector3i(0,5,0)
			yaw = 0.47
			zoom = 1.0
		KEY_L:
			var finish := wrapi(Design.paint_index(plan)+(-1 if event.shift_pressed else 1),0,Design.FINISH.size())
			var painted := plan.duplicate(true)
			for item: Dictionary in painted:
				item.paint = finish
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
		KEY_R: builder.rotate_part(Vector3.UP)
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
	cursor = cursor.clamp(Vector3i(-8,-6,-8),Vector3i(8,18,8))
	show_plan(builder)
