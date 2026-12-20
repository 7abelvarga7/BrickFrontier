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
	ring.position = Vector3(43,24,-126)
	ring.scale = Vector3.ONE*0.69
