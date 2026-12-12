extends Node3D
const Design := preload("res://src/vehicles/design.gd")
const Parts := preload("res://src/building/parts.gd")
const Builder := preload("res://src/building/builder.gd")
const Grid := preload("res://src/core/grid.gd")
var plans: Array = []
var choice := 0
var cursor := Vector3i(0,5,0)
var component := -1
var preview: Node3D
var camera := Camera3D.new()
var yaw := 0.47
var caption := ""

func _ready() -> void:
	for i in Design.NAMES.size():
		plans.append(Design.starter(i))
	add_child(camera)
	hide()

func show_plan(builder: Builder) -> void:
	show()
	camera.current = true
	camera.position = Vector3(0,6,11).rotated(Vector3.UP,yaw)
	camera.look_at(global_position)
	if preview:
		preview.free()
	preview = Node3D.new()
	add_child(preview)
	Design.model(plans[choice],preview)
	var ghost := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.2,1,1,0.52)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var box := BoxMesh.new()
	ghost.position = Vector3(cursor)*Grid.UNIT
	var name_text := builder.label()
	if component>=0:
		name_text = Design.MODULES[component]
	else:
		var p := Parts.make(Vector3i.ZERO,builder.kind,builder.size_id,builder.turn,builder.slot)
		box.size = (builder.turn*p.dims as Vector3).abs()
	ghost.mesh = box
	ghost.material_override = material
	preview.add_child(ghost)
	var cfg := Design.stats(plans[choice])
	caption = "%s   /   %s   ·   %.1f kg   ·   %d N   ·   %d pieces" % [Design.NAMES[choice],name_text,cfg.mass,cfg.thrust,plans[choice].size()]

func edit(event: InputEventKey, builder: Builder) -> void:
	var pos := Vector3(cursor)*Grid.UNIT
	var plan: Array = plans[choice]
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
		KEY_J: component = wrapi(component+( -1 if event.shift_pressed else 1),-1,Design.MODULES.size())
		KEY_Q:
			component = -1
			builder.kind = (builder.kind+1)%Parts.KINDS.size()
		KEY_TAB: builder.size_id = (builder.size_id+1)%8
		KEY_R: builder.rotate_part(Vector3.UP)
		KEY_T: builder.rotate_part(Vector3.RIGHT)
		KEY_G: builder.rotate_part(Vector3.BACK)
		KEY_C: builder.select(builder.slot+1)
		KEY_BACKSPACE: plans[choice] = Design.starter(choice)
		KEY_DELETE:
			var best := -1
			var distance := 0.9
			for i in plan.size():
				var d := pos.distance_to(plan[i].pos)
				if d<distance:
					distance = d
					best = i
			if best>=0:
				plan.remove_at(best)
		KEY_P:
			for p: Dictionary in builder.clipboard:
				if plan.size()<128:
					plan.append({"brick":p,"pos":pos+Parts.center(p)})
		KEY_SPACE:
			if plan.size()<128:
				if component>=0:
					plan.append(Design.module(Design.MODULES[component],pos))
				else:
					plan.append({"brick":Parts.make(Vector3i.ZERO,builder.kind,builder.size_id,builder.turn,builder.slot),"pos":pos})
	cursor = cursor.clamp(Vector3i(-8,-6,-8),Vector3i(8,18,8))
	show_plan(builder)
