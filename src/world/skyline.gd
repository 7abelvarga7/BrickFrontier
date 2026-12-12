extends Node3D
const K := preload("res://src/world/kit.gd")
var clouds := Node3D.new()
var night := Node3D.new()
var ring := Node3D.new()

func _ready() -> void:
	add_child(clouds)
	add_child(night)
	add_child(ring)
	var random := RandomNumberGenerator.new()
	random.seed = 32410
	var k := K.new()
	for i in 19:
		var p := Vector3(135,random.randf_range(23,59),0).rotated(Vector3.UP,i*TAU/19)
		for j in 7:
			k.orb(p+Vector3(random.randf_range(-12,12),random.randf_range(-3,3),random.randf_range(-8,8)),Vector3(11,7,12),K.WHITE)
	k.bake(clouds).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k = K.new()
	for i in 540:
		var dir := Vector3(random.randfn(),absf(random.randfn()),random.randfn()).normalized()
		k.box(dir*174,Vector3.ONE*random.randf_range(0.12,0.53),K.WHITE,Vector3.ZERO,true)
	k.bake(night).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	night.visible = false
	k = K.new()
	k.orb(Vector3.ZERO,Vector3.ONE*42,Color("47cce9"))
	for i in 3:
		var torus := TorusMesh.new()
		torus.outer_radius = 35+i*3
		torus.inner_radius = 32+i*3
		k.shape(torus,Vector3.ZERO,Vector3(1,0.45,1),[K.WHITE,K.GOLD,K.SILVER][i],Vector3(0.22,0,0.31))
	k.bake(ring).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = Vector3(54,29,-126)
	ring.scale = Vector3.ONE*0.69
