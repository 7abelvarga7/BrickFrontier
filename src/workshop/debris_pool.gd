extends Node3D
const Pick := preload("res://src/workshop/picking.gd")
const Design := preload("res://src/vehicles/design.gd")
const LIMIT := 18
var pool: Array[RigidBody3D] = []
var ages: Array[float] = []

func eject(items: Array, pose: Transform3D, velocity: Vector3) -> void:
	for i in mini(items.size(),LIMIT):
		if i>=pool.size():
			var chunk := RigidBody3D.new()
			chunk.collision_layer = 0
			chunk.collision_mask = 1
			chunk.add_child(CollisionShape3D.new())
			add_child(chunk)
			pool.append(chunk)
			ages.append(0.0)
		var body := pool[i]
		var item: Dictionary = items[i].duplicate()
		var local: Vector3 = item.pos
		item.pos = Vector3.ZERO
		for j in range(body.get_child_count()-1,0,-1):
			body.get_child(j).free()
		Design.model([item],body)
		for lamp in body.find_children("*","Light3D",true,false):
			lamp.hide()
		var shape := BoxShape3D.new()
		shape.size = Pick.size(item)
		var collider := body.get_child(0) as CollisionShape3D
		collider.shape = shape
		collider.disabled = false
		body.global_transform = pose.translated_local(local)
		body.mass = maxf(0.1,Design.weight(item))
		body.freeze = false
		body.sleeping = false
		body.linear_velocity = velocity*0.4+pose.basis*local.normalized()*5.0+Vector3.UP*5
		body.angular_velocity = Vector3(i%4+1,2.5,-1.7)
		ages[i] = 3.0
		body.show()

func _physics_process(dt: float) -> void:
	for i in pool.size():
		if ages[i]<=0:
			continue
		ages[i] -= dt
		if ages[i]<=0:
			pool[i].freeze = true
			(pool[i].get_child(0) as CollisionShape3D).disabled = true
			pool[i].hide()
