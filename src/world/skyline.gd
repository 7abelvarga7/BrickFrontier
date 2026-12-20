extends Node3D
const K := preload("res://src/world/kit.gd")
var clouds := Node3D.new()
var airliner:MeshInstance3D
var flock:Node3D
var wings:Array[MeshInstance3D]=[]

func _ready() -> void:
	add_child(clouds)
	clouds.scale = Vector3.ONE*7.0
	var random := RandomNumberGenerator.new()
	random.seed = 32410
	var k := K.new()
	# One batch of stepped cloud banks, each assembled from horizontal pieces.
	for i in 19:
		var yaw := i * TAU / 19
		var anchor := Vector3(144, random.randf_range(24, 72), 0).rotated(Vector3.UP, yaw)
		k.pose = Transform3D(Basis(Vector3.UP, yaw), anchor)
		var width := random.randi_range(5, 9)
		var offset := 0.0
		var layers := random.randi_range(2, 4)
		for layer in layers:
			var shade := Color("c2d9f4") if layer == 0 else K.WHITE
			var center := Vector3(0, layer * 3.2, offset)
			k.box(center, Vector3(7.9, 3.13, width * 4.0 - 0.1), shade)
			if width <= 3 or layer == layers - 1:
				for stud in width:
					var z := (stud - (width - 1) * 0.5) * 4.0
					k.drum(center + Vector3(-2, 2.05, z), 1.2, 0.9, shade, Vector3.ZERO, false, -1.0, 8)
				break
			width -= 2
			offset += random.randi_range(-1, 1) * 4.0
	k.bake(clouds).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k = K.new()
	k.drum(Vector3.ZERO,2.1,22,K.WHITE,K.X)
	k.drum(Vector3(0,0,-12.5),1.3,3,K.WHITE,K.X,false,2.1)
	k.drum(Vector3(0,0,13),2.1,4,K.BLUE,K.X,false,0.9)
	k.box(Vector3(0,0.7,-13.5),Vector3(2.7,0.8,1.3),K.INK)
	k.box(Vector3(0,2.6,12),Vector3(0.8,5.6,4.2),K.BLUE,Vector3(-0.3,0,0))
	k.box(Vector3(0,0.6,12),Vector3(11,0.48,2.6),K.WHITE)
	for side:int in [-1,1]:
		var turn:=Vector3(0,-side*0.28,side*0.07)
		k.box(Vector3(side*8,0,1.2),Vector3(16,0.8,5.2),K.WHITE,turn)
		k.box(Vector3(side*15.7,0.58,3.4),Vector3(1,1,5.2),K.RED if side<0 else K.CYAN,turn,true)
		k.drum(Vector3(side*6,-1.3,-1),1.28,5,K.BLUE,K.X)
		k.drum(Vector3(side*6,-1.3,-3.5),0.95,0.18,K.INK,K.X)
		for j in 13:
			k.box(Vector3(side*2.03,0.49,j*1.35-9),Vector3(0.2,0.6,0.77),K.GOLD,Vector3.ZERO,true)
	airliner=k.bake(self)
	airliner.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# All birds in the V share one body mesh and two animated wing batches.
	flock=Node3D.new()
	add_child(flock)
	for side:int in [0,-1,1]:
		k=K.new()
		for j in 13:
			var row:=float((j+1)>>1)
			var anchor:=Vector3(row*(4 if j%2 else -4),sin(j*3.7)*1.8,row*4+cos(j*8.6))
			if side==0:
				k.box(anchor,Vector3(0.52,0.55,1.55),K.WHITE)
				k.box(anchor+Vector3(0,0,-0.87),Vector3(0.33,0.25,0.48),K.GOLD)
			else:
				k.box(anchor+Vector3(side*0.77,0,0),Vector3(1.3,0.16,0.7),K.WHITE)
				k.box(anchor+Vector3(side*1.6,0,0.14),Vector3(0.52,0.16,0.44),K.INK)
		var mesh:=k.bake(flock)
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if side!=0:wings.append(mesh)

func flight(clock:float,home:bool,clear:bool)->void:
	airliner.visible=home
	flock.visible=home and clear
	if not home:return
	var a:=clock*0.049
	airliner.global_position=Vector3(870+cos(a)*842,328+sin(a*2)*24,sin(a)*725)
	airliner.global_rotation=Vector3(0,atan2(sin(a)*842,-cos(a)*725),-0.09)
	if not clear:return
	var b:=clock*0.081
	flock.global_position=Vector3(1200+sin(b)*66,102+cos(b*3)*11,70+cos(b)*320)
	flock.global_rotation=Vector3(0,atan2(-cos(b)*66,sin(b)*320),0)
	var beat:=sin(clock*7.8)*0.33
	wings[0].position.y=beat
	wings[1].position.y=beat
