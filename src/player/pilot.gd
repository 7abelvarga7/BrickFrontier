extends Node3D
const K := preload("res://src/world/kit.gd")
const Print := preload("res://src/world/prints.gd")
var limbs: Array[Node3D] = []
var phase := 0.0
var pack: Node3D
var jets: Node3D
var wear_pack := false

func dress(tint := Color.TRANSPARENT, helmet := false, visor := false, badge := false, backpack := false) -> void:
	scale = Vector3.ONE * 0.62
	for child in get_children():
		child.free()
	if not limbs.is_empty():
		rotation = Vector3.ZERO
		position = Vector3.ZERO
	limbs.clear()
	wear_pack = backpack
	var worker := tint == Color.TRANSPARENT
	var construction := worker and _load_outfit()
	if worker: tint=Color("147f83")
	var k := K.new()
	if construction:
		_construction_worker(helmet)
	else:
		k.box(Vector3(0,1.58,0),Vector3(1.27,1.06,0.82),tint)
		k.box(Vector3(0,1.12,0),Vector3(1.3,0.21,0.85),K.INK)
		k.drum(Vector3(0,2.14,0),0.51,0.2,K.ORANGE)
		k.drum(Vector3(0,2.66,0),0.56,0.93,K.GOLD)
		Print.add(self,"face",Vector3(0,2.66,-0.57),Vector2(0.85,0.63),Vector3(0,PI,0))
	if worker and not construction:
		# Utility vest, double reflective tape, brass buckle and work pockets.
		for side:int in [-1,1]:
			k.box(Vector3(side*0.41,1.66,0),Vector3(0.39,0.91,0.87),K.ORANGE)
			k.box(Vector3(side*0.41,1.8,0),Vector3(0.4,0.13,0.89),K.WHITE)
			k.box(Vector3(side*0.41,1.44,-0.46),Vector3(0.34,0.25,0.09),K.INK)
		k.box(Vector3(0,1.12,-0.45),Vector3(0.24,0.18,0.08),K.GOLD)
	if helmet:
		k.orb(Vector3(0,2.76,0),Vector3(1.57,1.48,1.51),K.WHITE)
		k.drum(Vector3(0,2.76,0),0.76,0.19,K.BLUE,K.Z)
		k.drum(Vector3(0,2.76,0),0.766,0.12,K.ORANGE,K.Z)
		for i: int in [-1,1]:
			k.drum(Vector3(i*0.74,2.72,0),0.27,0.17,K.INK,K.Z)
			k.drum(Vector3(i*0.8,2.72,0),0.21,0.12,K.SILVER,K.Z)
		if not visor:
			Print.add(self,"face",Vector3(0,2.7,-0.78),Vector2(0.98,0.64),Vector3(0,PI,0))
	elif not construction:
		k.orb(Vector3(0,3.10,0.06),Vector3(1.37,0.6,1.35),K.INK)
		k.orb(Vector3(0,2.9,0.37),Vector3(1.28,0.8,0.72),K.INK)
	if visor:
		k.orb(Vector3(0,2.72,-0.49),Vector3(1.45,0.95,0.94),K.INK)
		k.box(Vector3(-0.24,2.87,-0.94),Vector3(0.43,0.055,0.05),K.CYAN)
	if not construction or helmet or visor:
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
	if construction:
		return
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

# The source parts share a common origin. Offset each mesh beneath its
# anatomical hinge to preserve the assembled pose while rotating the limb.
func _part(parent: Node3D, surface: ArrayMesh) -> void:
	var model := MeshInstance3D.new()
	model.mesh = surface
	parent.add_child(model)
	if parent != self:
		model.position = -parent.position

var outfit:Dictionary={}

func _load_outfit()->bool:
	if outfit.size()==10:return true
	var folder:="user://Builder"
	if not OS.has_feature("editor"):
		var local:=OS.get_executable_path().get_base_dir().path_join("Builder")
		if DirAccess.dir_exists_absolute(local):folder=local
	for piece:String in ["torso","hips","head","hair","leg_r","leg_l","arm_r","arm_l","hand_l","hand_r"]:
		var path:=folder.path_join(piece+".tres")
		if not FileAccess.file_exists(path):return false
		var mesh:=ResourceLoader.load(path,"ArrayMesh") as ArrayMesh
		if not mesh:return false
		outfit[piece]=mesh
	return true

func _construction_worker(helmet: bool) -> void:
	_part(self,outfit.torso)
	_part(self,outfit.hips)
	_part(self,outfit.head)
	if not helmet:
		_part(self,outfit.hair)
	for side: int in [-1,1]:
		var leg := Node3D.new()
		leg.position = Vector3(side*4,11.2,0)*0.084
		add_child(leg)
		limbs.append(leg)
		var arm := Node3D.new()
		arm.position = Vector3(side*6.265,24.99,0)*0.084
		add_child(arm)
		limbs.append(arm)
		# Source X and Z were reversed to face Godot's -Z.
		if side < 0:
			_part(leg,outfit.leg_r)
			_part(arm,outfit.arm_r)
			_part(arm,outfit.hand_r)
		else:
			_part(leg,outfit.leg_l)
			_part(arm,outfit.arm_l)
			_part(arm,outfit.hand_l)

func walk(dt: float, speed: float, fly: bool, on_floor := true, rise := 0.0) -> void:
	var blend := 1.0-exp(-18.0*dt)
	var stride := minf(1.0,speed/7.8)
	if on_floor:
		phase = fmod(phase+dt*minf(speed*1.95,21.0),TAU)
	pack.visible = wear_pack or fly
	jets.visible = fly
	var lift := absf(sin(phase))*0.065*stride if on_floor else 0.0
	position.y = lerpf(position.y,lift,blend)
	var lean := -0.18 if fly else -minf(0.13,speed*0.009)
	rotation.x = lerpf(rotation.x,lean,blend)
	for i in limbs.size():
		var arm := i%2 == 1
		var sign_x := 1.0 if i in [0,3] else -1.0
		var pose := sin(phase)*minf(0.83,speed*0.095)*sign_x
		if fly:
			pose = 0.42 if arm else -0.33
		elif not on_floor:
			var spring := clampf(rise/12.0,-1.0,1.0)
			pose = 0.86-0.38*spring if arm else 0.16+sign_x*0.45*spring
		limbs[i].rotation.x = lerpf(limbs[i].rotation.x,pose,blend)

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
