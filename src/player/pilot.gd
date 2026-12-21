extends Node3D
const K := preload("res://src/world/kit.gd")
const Print := preload("res://src/world/prints.gd")
var limbs: Array[Node3D] = []
var phase := 0.0
var pack: Node3D
var jets: Node3D
var wear_pack := false
var neck:Node3D
var _time:=0.0
var _impact:=0.0
var _stroke:=1.0
var _placing:=true
var _hip_height:=1.08
var _pace:=0.0
var _balance:=0.0

func reset_pose()->void:
	rotation=Vector3.ZERO
	position=Vector3.ZERO
	phase=0.0
	_time=0.0
	_pace=0.0
	_impact=0.0
	_stroke=1.0
	_balance=0.0
	for limb:Node3D in limbs:limb.rotation=Vector3.ZERO
	if neck:neck.rotation=Vector3.ZERO

func reach(placed:bool)->void:
	_placing=placed
	_stroke=0.0

func touch_down(speed:float)->void:
	_impact=smoothstep(4.0,23.0,speed)


func dress(tint := Color.TRANSPARENT, helmet := false, visor := false, badge := false, backpack := false, force_outfit := false, accent := Color.TRANSPARENT, hair_tint := Color.TRANSPARENT) -> void:
	scale = Vector3.ONE * 0.62
	# Preserve authored world positions when dressing a newly spawned guide.
	if not limbs.is_empty():reset_pose()
	neck=null
	for child in get_children():
		child.free()
	limbs.clear()
	wear_pack = backpack
	var worker := tint == Color.TRANSPARENT
	var construction := (worker or force_outfit) and _load_outfit()
	_hip_height=11.2*0.084 if construction else 1.08
	if worker: tint=Color("147f83")
	var k := K.new()
	if construction:
		_construction_worker(helmet,accent if force_outfit else Color.TRANSPARENT,hair_tint if force_outfit else Color.TRANSPARENT)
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
		if construction:
			# Helmet and visor share the same pivot as the printed face.
			k.bake(neck).position=-neck.position
		else:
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
func _part(parent: Node3D, surface: ArrayMesh, tint:=Color.TRANSPARENT) -> void:
	var model := MeshInstance3D.new()
	model.mesh = surface
	if tint.a>0:
		for i in surface.get_surface_count():
			var source:=surface.surface_get_material(i) as BaseMaterial3D
			var mat:=source.duplicate() as BaseMaterial3D if source else StandardMaterial3D.new()
			mat.albedo_color=tint
			mat.vertex_color_use_as_albedo=false
			model.set_surface_override_material(i,mat)
	parent.add_child(model)
	if parent != self:
		model.position = -parent.position

var outfit:Dictionary={}

func _load_outfit()->bool:
	if outfit.size()==10:return true
	# Use the directory containing the executable even when launched via a shortcut.
	var local:=OS.get_executable_path().get_base_dir().path_join("Builder")
	return _read_outfit(local) or _read_outfit("user://Builder") or _read_outfit("res://Builder")

func _read_outfit(folder:String)->bool:
	var loaded:Dictionary={}
	for piece:String in ["torso","hips","head","hair","leg_r","leg_l","arm_r","arm_l","hand_l","hand_r"]:
		var path:=folder.path_join(piece+".tres")
		if not ResourceLoader.exists(path):return false
		var mesh:=ResourceLoader.load(path,"ArrayMesh") as ArrayMesh
		if not mesh or mesh.get_surface_count()==0:return false
		loaded[piece]=mesh
	outfit=loaded
	return true

func _construction_worker(helmet: bool,accent:Color,hair_tint:Color) -> void:
	_part(self,outfit.torso,accent)
	_part(self,outfit.hips,accent)
	neck=Node3D.new()
	neck.position=Vector3.UP*2.43
	add_child(neck)
	_part(neck,outfit.head)
	if not helmet:
		_part(neck,outfit.hair,hair_tint)
	for side: int in [-1,1]:
		var leg := Node3D.new()
		leg.position = Vector3(side*4*0.084,_hip_height,0)
		add_child(leg)
		limbs.append(leg)
		var arm := Node3D.new()
		arm.position = Vector3(side*6.265,24.99,0)*0.084
		add_child(arm)
		limbs.append(arm)
		# Source X and Z were reversed to face Godot's -Z.
		if side < 0:
			_part(leg,outfit.leg_r,accent)
			_part(arm,outfit.arm_r,accent)
			_part(arm,outfit.hand_r)
		else:
			_part(leg,outfit.leg_l,accent)
			_part(arm,outfit.arm_l,accent)
			_part(arm,outfit.hand_l)

# Rigid miniature hinges. Keep a planted foot under the weight-bearing hip
# and rotate the flying/swimming pose around its centre, not around the feet.
func walk(dt:float,speed:float,fly:bool,on_floor:=true,rise:=0.0,swim:=false,turn:=0.0,pitch:=0.0)->void:
	var blend:=1.0-exp(-22.0*dt)
	_time=fmod(_time+dt,TAU*20)
	_stroke=minf(1.0,_stroke+dt/(0.31 if _placing else 0.41))
	var reach_weight:=sin(PI*smoothstep(0.0,1.0,_stroke))
	var breath:=sin(_time*2.1)
	_balance=lerpf(_balance,clampf(turn,-1.0,1.0),1.0-exp(-9.0*dt))
	_pace=lerpf(_pace,speed,blend)
	var stride:=smoothstep(0.0,8.0,_pace)
	var run:=smoothstep(7.5,14.4,_pace)
	if swim:
		phase=fposmod(phase+dt*(3.0+_pace),TAU)
	elif on_floor:
		phase=fposmod(phase+dt*minf(22.0,_pace*1.35+5.0*smoothstep(0,1,_pace)),TAU)
	var cycle:=sin(phase)
	var sway:=cos(phase)*stride
	var lean:=-0.095*stride-0.123*run-0.24*_impact+0.013*breath
	var roll:=0.043*sway+0.105*_balance*stride
	if swim:
		lean=-0.14-0.8*smoothstep(0,5,_pace)
		roll=cycle*0.14
	elif fly:
		lean=-0.09-0.65*smoothstep(0,17,_pace)+clampf(rise*0.012,-0.23,0.12)
		roll=0.32*_balance
	elif not on_floor:
		lean-=0.12*clampf(rise/12.0,-1.0,1.0)
		roll=0.075*_balance
	rotation.x=lerpf(rotation.x,lean-0.065*reach_weight,blend)
	rotation.z=lerpf(rotation.z,roll,blend)
	if neck:
		var glance:=sin(_time*1.2)*0.085*(1.0-stride)
		neck.rotation.y=lerpf(neck.rotation.y,0.39*_balance+glance-0.12*reach_weight,blend)
		neck.rotation.x=lerpf(neck.rotation.x,clampf(pitch*0.26-rotation.x*0.65,-0.28,0.46),blend)
	pack.visible=wear_pack or fly
	jets.visible=fly
	if fly:jets.scale.y=1.0+0.045*sin(31.0*_time)+0.13*stride
	for i in limbs.size():
		var arm:=i%2==1
		var opposite:=1.0 if i in [0,3] else -1.0
		var swing:=opposite*cycle
		var pose:=swing*(0.66*stride+0.33*run)+0.14*run
		if arm:
			pose+=0.08+breath*0.034+0.32*_impact
		else:
			pose-=rotation.x+0.19*_impact
		if swim:
			pose=1.12+0.88*swing if arm else -0.28+0.41*swing
		elif fly:
			pose=0.35+stride*1.56 if arm else -0.28+0.16*opposite
		elif not on_floor:
			var spring:=clampf(rise/12.0,-1.0,1.0)
			pose=1.19-0.55*spring+0.24*opposite if arm else 0.11+opposite*(0.44+0.26*spring)
		if i==1:
			var work:=1.42 if _placing else lerpf(2.42,0.35,smoothstep(0.32,0.77,_stroke))
			pose=lerpf(pose,work,reach_weight)
		limbs[i].rotation.x=lerpf(limbs[i].rotation.x,pose,blend)
	var lift:=0.0
	if fly or swim:
		lift=(1.0-cos(rotation.x))*1.02+0.035*breath
	elif on_floor:
		lift=absf(sway)*(0.02+0.065*run)-0.043*_impact-0.045*stride*cycle*cycle
	position.y=lerpf(position.y,lift,blend)
	_impact*=exp(-10.0*dt)

# The caller owns the seat transform and scale. The lap sits 0.39 m above
# the unscaled standing origin. Positive steering turns towards local -X.
func seated(steering:float,dt:=0.016667)->void:
	var lock:=clampf(steering,-1.0,1.0)
	_balance=lerpf(_balance,lock,1.0-exp(-14.0*dt))
	jets.visible=false
	pack.visible=false
	if neck:
		neck.rotation.y=0.36*_balance
		neck.rotation.x=-0.065
	for i in limbs.size():
		if i%2==0:
			limbs[i].rotation.x=1.48
		else:
			var side:=1.0 if i==1 else -1.0
			limbs[i].rotation.x=1.0+side*0.39*_balance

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
