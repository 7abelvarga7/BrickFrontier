extends Node3D
const Terrain := preload("res://src/world/terrain.gd")
const Grid := preload("res://src/core/grid.gd")
const STREET_Y := Terrain.GROUND * Grid.HEIGHT
const REAL_LIMIT := 8
const MAX_POOLS := 4096
const REACH := 350.0
var bulbs: Array[OmniLight3D] = []
var pools := MultiMesh.new()
var material := ShaderMaterial.new()
var distances := PackedFloat32Array()

func _ready() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	pools.transform_format = MultiMesh.TRANSFORM_3D
	pools.mesh = plane
	pools.instance_count = MAX_POOLS
	pools.visible_instance_count = 0
	var ground := MultiMeshInstance3D.new()
	ground.multimesh = pools
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material.shader = preload("res://src/world/light_pool.gdshader")
	ground.material_override = material
	add_child(ground)
	for i in REAL_LIMIT:
		var light := OmniLight3D.new()
		light.omni_range = 12.5
		light.omni_attenuation = 0.9
		light.light_color = Color("ffce88")
		light.shadow_enabled = false
		light.hide()
		add_child(light)
		bulbs.append(light)
	distances.resize(REAL_LIMIT)

# World-space sources. A Vector4 supplies an explicit road height in w
# for a bridge, an elevated rail or a projected headlight.
func step(camera: Vector3, night: float, lights: Array) -> void:
	visible = night > 0.001 and not lights.is_empty()
	if not visible:
		return
	material.set_shader_parameter("night",night)
	var count := 0
	distances.fill(70.0*70.0)
	var farthest := 0
	for entry: Variant in lights:
		var source := Vector3(entry.x,entry.y,entry.z)
		var d := camera.distance_squared_to(source)
		if d >= REACH*REACH:
			continue
		var floor_y: float = entry.w if entry is Vector4 else STREET_Y + (0.25 if source.x>=26.0 else 0.0)
		var span := clampf((source.y-floor_y)*2.1,3.8,13.0)
		if count < MAX_POOLS:
			var spot := Vector3(source.x,floor_y+0.045,source.z)
			pools.set_instance_transform(count,Transform3D(Basis.from_scale(Vector3(span,1.0,span)),spot))
			count += 1
		if d < distances[farthest]:
			distances[farthest] = d
			bulbs[farthest].global_position = source
			farthest = 0
			for i in range(1,REAL_LIMIT):
				if distances[i]>distances[farthest]:
					farthest = i
	pools.visible_instance_count = count
	for i in REAL_LIMIT:
		bulbs[i].visible = distances[i] < 70.0*70.0
		bulbs[i].light_energy = night * 4.1 * (1.0 - smoothstep(44.0,70.0,sqrt(distances[i])))
