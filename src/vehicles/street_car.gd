extends RefCounted

const Craft := preload("res://src/vehicles/craft.gd")

# Reuse the rover drivetrain and suspension, with an envelope and axle
# spacing measured from the selected street model.
static func fit(body:Craft, id:int, mesh:Mesh) -> void:
	var box:=mesh.get_aabb()
	body.set_meta("street_model",id)
	body.set_meta("eye",maxf(1.1,box.size.y-body.clearance+0.2))
	for child in body.chassis.get_children():
		if child is Node3D: child.hide()
	for child in body.get_children():
		if child is CollisionShape3D: child.free()
	var skin:=MeshInstance3D.new()
	skin.mesh=mesh
	body.chassis.add_child(skin)
	skin.position.y=-body.clearance-box.position.y
	var hull:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(box.size.x*0.93,maxf(0.55,box.size.y-0.58),box.size.z*0.93)
	hull.position=box.get_center()+skin.position+Vector3.UP*0.29
	hull.shape=shape
	body.envelope=AABB(hull.position-shape.size*0.5,shape.size)
	body.add_child(hull)
	body.wheelbase=box.size.z*0.65
	for j in body.mounts.size():
		var mount:=body.mounts[j]
		mount.z=signf(mount.z)*body.wheelbase*0.5
		mount.x=signf(mount.x)*box.size.x*0.39
		body.mounts[j]=mount
