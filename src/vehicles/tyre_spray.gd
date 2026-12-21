extends MultiMeshInstance3D

# World-space chips share one draw and a bounded pool, even on a long skid.
const LIMIT:=64
var origins:=PackedVector3Array()
var speeds:=PackedVector3Array()
var life:=PackedFloat32Array()
var tint:=PackedColorArray()
var rng:=RandomNumberGenerator.new()
var used:=0
var credit:=0.0

func _ready()->void:
	top_level=true
	global_transform=Transform3D.IDENTITY
	rng.seed=417
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=0.76
	material_override=mat
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_colors=true
	multimesh.mesh=BoxMesh.new()
	multimesh.instance_count=LIMIT
	multimesh.visible_instance_count=0
	origins.resize(LIMIT)
	speeds.resize(LIMIT)
	life.resize(LIMIT)
	tint.resize(LIMIT)

func step(dt:float,wheel_points:PackedVector3Array,velocity:Vector3,strength:float,ink:Color)->void:
	if strength>0 and not wheel_points.is_empty():
		credit=minf(4.0,credit+dt*strength*92.0)
		while credit>=1 and used<LIMIT:
			credit-=1
			var point:=wheel_points[rng.randi_range(0,wheel_points.size()-1)]
			origins[used]=point+Vector3.UP*0.08
			speeds[used]=Vector3(rng.randf_range(-1.3,1.3),rng.randf_range(1.7,3.8),rng.randf_range(-1.3,1.3))-velocity*0.07
			life[used]=rng.randf_range(0.2,0.38)
			tint[used]=ink.darkened(rng.randf_range(0,0.22))
			used+=1
	if used==0:return
	for i in range(used-1,-1,-1):
		life[i]-=dt
		if life[i]<=0:
			used-=1
			origins[i]=origins[used]
			speeds[i]=speeds[used]
			tint[i]=tint[used]
			life[i]=life[used]
	for i in used:
		speeds[i]+=Vector3.DOWN*dt*9.8
		origins[i]+=speeds[i]*dt
		var size:=minf(0.105,life[i]*0.55)
		var rot:=Basis(Vector3.RIGHT,life[i]*15.0+i)
		multimesh.set_instance_transform(i,Transform3D(rot.scaled_local(Vector3(size,size*0.62,size)),origins[i]))
		multimesh.set_instance_color(i,tint[i])
	multimesh.visible_instance_count=used
