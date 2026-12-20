extends MultiMeshInstance3D

const MAX_DEBRIS_BRICKS:=160
var _cursor:=0
var _live:Dictionary={}
var _rng:=RandomNumberGenerator.new()

func _init()->void:
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_colors=true
	multimesh.mesh=BoxMesh.new()
	multimesh.instance_count=MAX_DEBRIS_BRICKS
	multimesh.visible_instance_count=0
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	material_override=mat
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_process(false)

func burst(at:Vector3,tint:Color,count:int=8)->void:
	for j in mini(count,MAX_DEBRIS_BRICKS):
		var k:=_cursor
		_cursor=(k+1)%MAX_DEBRIS_BRICKS
		var v:=Vector3(_rng.randf_range(-3,3),_rng.randf_range(1,5),_rng.randf_range(-3,3))
		_live[k]={"p":at,"v":v,"life":_rng.randf_range(0.25,0.85)}
		multimesh.set_instance_color(k,Color("ffb747") if j%6==0 else tint)
		multimesh.set_instance_transform(k,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*0.12),at))
		multimesh.visible_instance_count=maxi(multimesh.visible_instance_count,k+1)
	set_process(true)

func _process(dt:float)->void:
	for k:int in _live.keys():
		var d:Dictionary=_live[k]
		d.life-=dt
		d.v.y-=12.0*dt
		d.p+=d.v*dt
		var basis:=Basis(Vector3.RIGHT,d.life*9.0).scaled(Vector3(0.22,0.09,0.18)*clampf(d.life*5.0,0,1))
		multimesh.set_instance_transform(k,Transform3D(basis,d.p))
		if d.life<=0: _live.erase(k)
	if _live.is_empty():
		multimesh.visible_instance_count=0
		set_process(false)
