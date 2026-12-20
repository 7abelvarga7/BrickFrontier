extends Node3D
const Design := preload("res://src/vehicles/design.gd")
const Parts := preload("res://src/building/parts.gd")
const Builder := preload("res://src/building/builder.gd")
const Grid := preload("res://src/core/grid.gd")
const LIMIT := 128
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
		history.append([])
	add_child(camera)
	hide()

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
	var focus := Vector3(cursor)*Grid.UNIT*0.36
	camera.position = focus+Vector3(0,6,11).rotated(Vector3.UP,yaw)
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
	for node: Node in ghost.find_children("*","Light3D",true,false):
		node.hide()
	var name_text: String = builder.label() if component<0 else Design.MODULES[component]+(" ±X" if paired else "")
	var cfg := Design.stats(plan)
	var status := message if message else Design.diagnosis(cfg)
	if status.is_empty():
		status = "Ready"
	caption = "%s  /  %s  ·  %.1f kg  ·  %d N  ·  %d/128  ·  %s" % [Design.NAMES[choice],name_text,cfg.mass,cfg.thrust,plan.size(),status]

func apply_plan(next: Array) -> void:
	if next==plans[choice]:
		return
	var stack: Array = history[choice]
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
	for item: Dictionary in items:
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

func edit(event: InputEventKey, builder: Builder) -> void:
	var pos := Vector3(cursor)*Grid.UNIT
	var plan: Array = plans[choice]
	message = ""
	match event.keycode:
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
		KEY_F: fit_next()
		KEY_Z:
			if not history[choice].is_empty():
				plans[choice] = history[choice].pop_back()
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
