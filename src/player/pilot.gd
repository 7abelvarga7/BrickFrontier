extends Node3D
const K := preload("res://src/world/kit.gd")
const Print := preload("res://src/world/prints.gd")
var limbs: Array[Node3D] = []
var phase := 0.0
var pack: Node3D
var jets: Node3D

func dress(tint := K.WHITE, helmet := true, visor := true, badge := true, backpack := true) -> void:
	scale = Vector3.ONE * 0.62
	for child in get_children():
		child.free()
	limbs.clear()
	var k := K.new()
	k.box(Vector3(0,1.58,0),Vector3(1.27,1.06,0.82),tint)
	k.box(Vector3(0,1.12,0),Vector3(1.3,0.21,0.85),K.INK)
	k.drum(Vector3(0,2.14,0),0.51,0.2,K.ORANGE)
	k.drum(Vector3(0,2.66,0),0.56,0.93,K.GOLD)
	Print.add(self,"face",Vector3(0,2.66,-0.57),Vector2(0.85,0.63),Vector3(0,PI,0))
	if helmet:
		k.orb(Vector3(0,2.76,0),Vector3(1.57,1.48,1.51),K.WHITE)
		k.drum(Vector3(0,2.76,0),0.76,0.19,K.BLUE,K.Z)
		k.drum(Vector3(0,2.76,0),0.766,0.12,K.ORANGE,K.Z)
		for i: int in [-1,1]:
			k.drum(Vector3(i*0.74,2.72,0),0.27,0.17,K.INK,K.Z)
			k.drum(Vector3(i*0.8,2.72,0),0.21,0.12,K.SILVER,K.Z)
		if not visor:
			Print.add(self,"face",Vector3(0,2.7,-0.78),Vector2(0.98,0.64),Vector3(0,PI,0))
	else:
		k.orb(Vector3(0,3.10,0.06),Vector3(1.37,0.6,1.35),K.INK)
		k.orb(Vector3(0,2.9,0.37),Vector3(1.28,0.8,0.72),K.INK)
	if visor:
		k.orb(Vector3(0,2.72,-0.49),Vector3(1.45,0.95,0.94),K.INK)
		k.box(Vector3(-0.24,2.87,-0.94),Vector3(0.43,0.055,0.05),K.CYAN)
	k.bake(self)
	pack = Node3D.new()
	add_child(pack)
	pack.visible = backpack
	k = K.new()
	k.box(Vector3(0,1.64,0.56),Vector3(1.12,1.14,0.46),K.INK)
	for i: int in [-1,1]:
		k.drum(Vector3(i*0.61,1.65,0.52),0.205,0.97,K.ORANGE)
		k.orb(Vector3(i*0.61,2.12,0.52),Vector3.ONE*0.41,K.ORANGE)
		k.drum(Vector3(i*0.61,1.91,0.52),0.21,0.16,K.WHITE)
		k.drum(Vector3(i*0.61,1.13,0.52),0.225,0.24,K.INK)
	for i in 3:
		k.box(Vector3((i-1)*0.18,1.27,0.805),Vector3(0.113,0.112,0.05),K.CYAN,Vector3.ZERO,true)
	if badge:
		Print.add(pack,"pad",Vector3(0,1.76,0.805),Vector2.ONE*0.74)
	k.bake(pack)
	jets = Node3D.new()
	pack.add_child(jets)
	k = K.new()
	for i: int in [-1,1]:
		k.drum(Vector3(i*0.61,0.71,0.52),0.01,0.62,K.CYAN,Vector3.ZERO,true,0.17)
	k.bake(jets)
	jets.visible = false
	for side: int in [-1,1]:
		for arm: bool in [false,true]:
			var joint := Node3D.new()
			add_child(joint)
			limbs.append(joint)
			k = K.new()
			if arm:
				joint.position = Vector3(0.81*side,1.94,0)
				k.orb(Vector3.ZERO,Vector3.ONE*0.54,tint)
				k.drum(Vector3(0,-0.34,0),0.25,0.7,tint)
				k.drum(Vector3(0,-0.51,0),0.26,0.14,K.BLUE)
				k.orb(Vector3(0,-0.88,-0.06),Vector3.ONE*0.46,K.GOLD)
			else:
				joint.position = Vector3(0.32*side,1.08,0)
				k.box(Vector3(0,-0.52,0),Vector3(0.59,1.04,0.68),tint)
				k.box(Vector3(0,-0.93,-0.11),Vector3(0.61,0.3,0.92),K.INK)
				k.box(Vector3(0,-0.91,0.36),Vector3(0.44,0.085,0.04),K.ORANGE)
			k.bake(joint)

func walk(dt: float, speed: float, fly: bool) -> void:
	phase += dt*minf(speed*1.5,14)
	jets.visible = fly
	for i in limbs.size():
		var swing := sin(phase)*minf(0.62,speed*0.1)*(1 if i in [0,3] else -1)
		limbs[i].rotation.x = (0.42 if i%2 else -0.33) if fly else swing

static func bot(parent: Node3D) -> Node3D:
	var pet := Node3D.new()
	parent.add_child(pet)
	pet.scale = Vector3.ONE * 0.68
	var k := K.new()
	k.orb(Vector3.ZERO,Vector3(1.47,1,1),K.WHITE)
	k.drum(Vector3(0,-0.49,0),0.32,0.23,K.BLUE)
	k.drum(Vector3(0,-0.63,0),0.19,0.09,K.CYAN,Vector3.ZERO,true)
	k.drum(Vector3(0,0.56,0),0.043,0.28,K.INK)
	k.orb(Vector3(0,0.75,0),Vector3.ONE*0.19,K.ORANGE)
	for side: int in [-1,1]:
		k.drum(Vector3(0.68*side,0,0),0.25,0.15,K.BLUE,K.Z)
	Print.add(pet,"bot",Vector3(0,0,0.51),Vector2(0.84,0.42))
	k.bake(pet)
	return pet
