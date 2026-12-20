extends RefCounted
const Pick := preload("res://src/workshop/picking.gd")
const Design := preload("res://src/vehicles/design.gd")
const Connectivity := preload("res://src/workshop/connectivity.gd")
const THRUST := {"Drive":530,"Prop":1850,"Jet":2200,"Screw":1400,"Rotor":1050}
const LIFT := {"Lift":1700,"Rotor":1960,"Wing":1305}

static func compile(plan: Dictionary) -> Dictionary:
	var items: Array = plan.parts
	var spec := Design.stats(items)
	var inertia := Vector3.ZERO
	var drive := Vector3.ZERO
	var lift := Vector3.ZERO
	var upward := 0.0
	var boxes: Array[AABB] = []
	var wheels: Array[Vector3] = []
	var axles: Array[int] = []
	var water := 0.0
	for item: Dictionary in items:
		var box := Pick.bounds(item)
		boxes.append(box)
		var mass := Design.weight(item)
		var r: Vector3 = item.pos-spec.com
		# Diagonal of the compound inertia tensor in body coordinates.
		var q := box.size*box.size/12.0+r*r
		inertia += mass*(Vector3.ONE*(q.x+q.y+q.z)-q)
		var key: String = item.get("type","")
		drive += item.pos*float(THRUST.get(key,0))
		var force := float(LIFT.get(key,0))
		lift += item.pos*force
		upward += force
		if key in ["Drive","Steer","Gear","Wheel"]:
			wheels.append(item.pos)
			axles.append(boxes.size()-1)
		if key in ["Hull","Pontoon"]:
			water += box.get_volume()
	spec.inertia = inertia.max(Vector3.ONE*0.001)
	spec.cot = drive/maxf(spec.thrust,1) if spec.thrust>0 else spec.com
	spec.col = lift/upward if upward>0 else spec.com
	spec.has_lift = upward>0
	spec.boxes = boxes
	spec.wheels = wheels
	spec.axles = axles
	spec.displacement = water
	spec.loose = Connectivity.loose(items)
	return spec

static func install(body: RigidBody3D, spec: Dictionary) -> void:
	body.mass = maxf(1,spec.mass)
	body.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	body.center_of_mass = spec.com
	body.inertia = spec.inertia
	for i: int in spec.boxes.size():
		var box: AABB = spec.boxes[i]
		# The suspension probes resolve wheel contact. Keep one plate of
		# bump travel below the physical axle so road edges cannot snag it.
		if spec.axles.has(i):
			var travel := minf(0.47, box.size.y*0.49)
			box.position.y += travel
			box.size.y -= travel
		var node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = box.size
		node.shape = shape
		node.position = box.get_center()
		body.add_child(node)
